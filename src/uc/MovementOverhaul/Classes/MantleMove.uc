class MantleMove extends Object
	within MovementPlayerController;

////////////////////////////////////////////////////////////////////////////////
// | SETTINGS |
////////////////////////////////////////////////////////////////////////////////

const MAX_BLOCKED_TIME = 0.08;
const MAX_DRIFT = 16.0;
const MAX_CORRECTION_SPEED = 3000.0;
const SHORTEST_SEGMENT_TIME = 0.06;
const OVERSHOOT_LIMIT = 3.0;
const LIP_UP_FRACTION = 0.25;
const LIP_FORWARD_FRACTION = 0.35;

var bool bAllowed;
var float PushAlignment;
var float RestTime;
var float MaxFallSpeed;
var float RisingReach;
var float FallingReach;
var float ClimbSpeed;
var float ExitSpeed;

////////////////////////////////////////////////////////////////////////////////
// | BETWEEN CLIMBS |
////////////////////////////////////////////////////////////////////////////////

var bool bJumped;
var float LastClimbTime;

////////////////////////////////////////////////////////////////////////////////
// | CURRENT CLIMB |
////////////////////////////////////////////////////////////////////////////////

var Pawn ClimbingPawn;
var Vector StartLocation;
var Vector RiseLocation;
var Vector StandLocation;
var Vector StartVelocity;
var Vector LipVelocity;
var Vector ExitVelocity;
var float RiseTime;
var float PullTime;
var float ElapsedTime;
var Vector ExpectedLocation;
var float BlockedTime;

////////////////////////////////////////////////////////////////////////////////
// | PUBLIC API |
////////////////////////////////////////////////////////////////////////////////

function RememberJump() {
	bJumped = true;
}

function bool TryStart(Vector NewAccel) {
	local Vector ViewDirection;
	local float HighestLedge;

	if (Outer.bPressedJump) {
		RememberJump();
	} else if (Outer.Pawn.Physics == PHYS_Walking) {
		bJumped = false;
	}
	ViewDirection = Outer.FacingDirection();
	if (!CanStart() || (Normal(NewAccel) Dot ViewDirection) < PushAlignment) {
		return false;
	}

	HighestLedge = (Outer.Pawn.Velocity.Z > 0.0) ? RisingReach : FallingReach;
	if (!Outer.Ledges.FindLedge(ViewDirection, HighestLedge)) {
		return false;
	}

	PlanClimb();
	Outer.GotoState('Mantling');
	return true;
}

function Begin() {
	ClimbingPawn = Outer.Pawn;
	ClimbingPawn.SetPhysics(PHYS_Flying);
}

function Update(float DeltaTime) {
	if (!Outer.CanUseMoves()) {
		LetGo();
		return;
	}
	TimeBlockage(DeltaTime);
	if (BlockedTime >= MAX_BLOCKED_TIME) {
		LetGo();
		return;
	}
	if (ElapsedTime >= (RiseTime + PullTime)) {
		if (BlockedTime > 0.0) {
			LetGo();
		} else {
			StandUp();
		}
		return;
	}

	ElapsedTime += DeltaTime;
	ExpectedLocation = LocationAt(ElapsedTime);
	Outer.ForceVelocity(ClampLength(
		(ExpectedLocation - ClimbingPawn.Location) / DeltaTime,
		MAX_CORRECTION_SPEED
	));
}

function End() {
	if (ClimbingPawn.Physics == PHYS_Flying) {
		ClimbingPawn.SetPhysics(PHYS_Falling);
	}
	ClimbingPawn = none;
	LastClimbTime = Outer.WorldInfo.TimeSeconds;
}

////////////////////////////////////////////////////////////////////////////////
// | STARTING AND ENDING |
////////////////////////////////////////////////////////////////////////////////

function bool CanStart() {
	return bAllowed
	  && bJumped
	  && Outer.CanUseMoves()
	  && Outer.Pawn.Physics == PHYS_Falling
	  && !Outer.Pawn.bIsCrouched
	  && Outer.Pawn.Velocity.Z >= -MaxFallSpeed
	  && (Outer.WorldInfo.TimeSeconds - LastClimbTime) >= RestTime;
}

function StandUp() {
	ClimbingPawn.SetPhysics(PHYS_Walking);
	ClimbingPawn.Velocity = ExitVelocity;
	Outer.GotoState('PlayerWalking');
}

function LetGo() {
	bJumped = false;
	ClimbingPawn.SetPhysics(PHYS_Falling);
	ClimbingPawn.Velocity = ClampLength(ClimbingPawn.Velocity, ClimbSpeed);
	Outer.GotoState('PlayerWalking');
}

function TimeBlockage(float DeltaTime) {
	if (VSize(ClimbingPawn.Location - ExpectedLocation) > MAX_DRIFT) {
		BlockedTime += DeltaTime;
	} else {
		BlockedTime = 0.0;
	}
}

////////////////////////////////////////////////////////////////////////////////
// | PATH |
////////////////////////////////////////////////////////////////////////////////

function PlanClimb() {
	local Vector Up;
	local Vector Forward;

	Up = vect(0.0, 0.0, 1.0);
	Forward = Outer.Ledges.IntoWall;
	StartLocation = Outer.Pawn.Location;
	RiseLocation = Outer.Ledges.RiseLocation;
	StandLocation = Outer.Ledges.StandLocation;

	StartVelocity = Up * FMax(Outer.Pawn.Velocity.Z, 0.0);
	StartVelocity += Forward * FMax(Outer.Pawn.Velocity Dot Forward, 0.0);
	LipVelocity = ClimbSpeed * ((Up * LIP_UP_FRACTION) + (Forward * LIP_FORWARD_FRACTION));
	ExitVelocity = Forward * ExitSpeed;

	RiseTime = SegmentTime(RiseLocation - StartLocation, StartVelocity, LipVelocity);
	PullTime = SegmentTime(StandLocation - RiseLocation, LipVelocity, ExitVelocity);
	StartVelocity = WithoutOvershoot(StartVelocity, Forward);
	LipVelocity = WithoutOvershoot(LipVelocity, Forward);

	ElapsedTime = 0.0;
	ExpectedLocation = StartLocation;
	BlockedTime = 0.0;
}

function float SegmentTime(Vector Distance, Vector FirstVelocity, Vector LastVelocity) {
	local float AverageSpeed;

	AverageSpeed = (VSize(FirstVelocity) + VSize(LastVelocity)) / 2.0;
	return FMax(VSize(Distance) / FMax(AverageSpeed, ClimbSpeed), SHORTEST_SEGMENT_TIME);
}

function Vector WithoutOvershoot(Vector RiseVelocity, Vector Forward) {
	local Vector Limit;
	local float UpSpeed;
	local float ForwardSpeed;

	Limit = (RiseLocation - StartLocation) * (OVERSHOOT_LIMIT / RiseTime);
	UpSpeed = FMin(RiseVelocity.Z, FMax(Limit.Z, 0.0));
	ForwardSpeed = FMin(RiseVelocity Dot Forward, FMax(Limit Dot Forward, 0.0));
	return (Forward * ForwardSpeed) + (vect(0.0, 0.0, 1.0) * UpSpeed);
}

function Vector LocationAt(float Time) {
	if (Time < RiseTime) {
		return Curve(
			StartLocation,
			StartVelocity * RiseTime,
			RiseLocation,
			LipVelocity * RiseTime,
			Time / RiseTime
		);
	}
	return Curve(
		RiseLocation,
		LipVelocity * PullTime,
		StandLocation,
		ExitVelocity * PullTime,
		FMin((Time - RiseTime) / PullTime, 1.0)
	);
}

static final function Vector Curve(
	Vector From,
	Vector FromTangent,
	Vector To,
	Vector ToTangent,
	float Alpha
) {
	local float Blend;
	local float Remaining;
	local Vector Bend;

	Blend = class'SlideMove'.static.SmoothStep(Alpha);
	Remaining = 1.0 - Alpha;
	Bend = (FromTangent * Remaining) - (ToTangent * Alpha);
	return From + ((To - From) * Blend) + (Bend * (Alpha * Remaining));
}

////////////////////////////////////////////////////////////////////////////////
// | DEFAULTS |
////////////////////////////////////////////////////////////////////////////////

defaultproperties
{
	bAllowed=true
	PushAlignment=0.5
	RestTime=0.2
	MaxFallSpeed=500.0
	RisingReach=130.0
	FallingReach=190.0
	ClimbSpeed=450.0
	ExitSpeed=300.0
}
