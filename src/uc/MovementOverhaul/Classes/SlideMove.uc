class SlideMove extends Object
	within MovementPlayerController;

////////////////////////////////////////////////////////////////////////////////
// | SETTINGS |
////////////////////////////////////////////////////////////////////////////////

const MAX_STALLS = 3;
const STALL_FRACTION = 0.3;
const SCRAPE_FRACTION = 0.85;
const LONG_SLIDE_STEEPNESS = 0.17;

var bool bAllowed;
var float TriggerSpeed;
var float TriggerAlignment;
var float BurstSpeed;
var float MinSpeed;
var float MaxSpeed;
var float HoldTime;
var float FadeTime;
var float DownhillPull;
var float UphillPull;
var float Steering;
var float SprintCancelTime;
var float GraceTime;

////////////////////////////////////////////////////////////////////////////////
// | CURRENT SLIDE |
////////////////////////////////////////////////////////////////////////////////

var byte LastDuck;
var Vector Direction;
var float StartSpeed;
var float SpeedChange;
var float LastSpeed;
var float ElapsedTime;
var int Stalls;

////////////////////////////////////////////////////////////////////////////////
// | CHAINING |
////////////////////////////////////////////////////////////////////////////////

var byte LastSprintButton;
var float LastSprintPressTime;
var float LastSprintTime;
var float CarryTimeLeft;
var bool bJustLanded;
var float LandingTime;
var Vector LandingVelocity;

////////////////////////////////////////////////////////////////////////////////
// | PUBLIC API |
////////////////////////////////////////////////////////////////////////////////

function bool TryStart() {
	local bool bCrouchTapped;
	local bool bLandedCrouching;
	local Vector EntryVelocity;

	bCrouchTapped = WasCrouchTapped();
	bLandedCrouching = bJustLanded && Outer.bDuck != 0;
	bJustLanded = false;
	RememberSprint();
	EntryVelocity = GetEntryVelocity();
	if (!CanStart(EntryVelocity)
	  || (!bLandedCrouching && !(bCrouchTapped && IsMovingForwards(EntryVelocity)))
	) {
		return false;
	}

	Direction = HorizontalDirection(EntryVelocity);
	StartSpeed = FClamp(VSize2D(EntryVelocity), BurstSpeed, MaxSpeed);
	SpeedChange = 0.0;
	LastSpeed = 0.0;
	ElapsedTime = 0.0;
	Stalls = 0;
	CarryTimeLeft = 0.0;
	LandingVelocity = vect(0.0, 0.0, 0.0);
	WasSprintPressed();
	HideCrouchFromPlayer();
	Outer.GotoState('Sliding');
	return true;
}

function Update(float DeltaTime, Vector NewAccel) {
	local float Speed;

	LastDuck = Outer.bDuck;
	if (!Outer.CanUseMoves() || !Outer.Grip.KeepOnGround(Direction)) {
		End();
		return;
	}
	if (Outer.bPressedJump) {
		Jump();
		return;
	}
	if (WasSprintPressed()) {
		End();
		CarryTimeLeft = SprintCancelTime;
		return;
	}

	ApplyCollisions();
	ApplySlope(DeltaTime);
	Speed = CurrentSpeed();
	if (Stalls >= MAX_STALLS || ElapsedTime >= (HoldTime + FadeTime) || Speed < MinSpeed) {
		End();
		return;
	}

	Steer(DeltaTime, NewAccel);
	Outer.Pawn.ShouldCrouch(true);
	Outer.ForceVelocity(Direction * Speed);
	Outer.Grip.MoveEyesWithSlope(Direction * Speed, DeltaTime);
	LastSpeed = Speed;
}

function CarrySpeed(float DeltaTime) {
	local float Fade;

	if (CarryTimeLeft <= 0.0) {
		return;
	}
	if (!Outer.CanUseMoves() || Outer.Pawn.Physics != PHYS_Walking || Outer.bPressedJump) {
		CarryTimeLeft = 0.0;
		return;
	}

	CarryTimeLeft -= DeltaTime;
	Fade = SmoothStep(CarryTimeLeft / SprintCancelTime);
	Outer.ForceVelocity(Direction * Lerp(Outer.Pawn.GroundSpeed, LastSpeed, Fade));
}

function IgnoreCrouch() {
	LastDuck = Outer.bDuck;
}

function RememberLanding() {
	bJustLanded = true;
	LandingTime = Outer.WorldInfo.TimeSeconds;
	LandingVelocity = Outer.Pawn.Velocity;
}

////////////////////////////////////////////////////////////////////////////////
// | STARTING AND ENDING |
////////////////////////////////////////////////////////////////////////////////

function bool WasCrouchTapped() {
	local bool bTapped;

	bTapped = Outer.bDuck != 0 && LastDuck == 0;
	LastDuck = Outer.bDuck;
	return bTapped;
}

function bool WasSprintPressed() {
	local byte SprintButton;
	local float SprintPressTime;
	local bool bPressed;

	SprintButton = WillowPlayerInput(Outer.PlayerInput).bAdvancedButtonAux6.State.Button;
	SprintPressTime = WillowPlayerInput(Outer.PlayerInput).bAdvancedButtonAux6.State.LastPressTime;
	bPressed = (SprintButton != 0 && LastSprintButton == 0)
	  || SprintPressTime != LastSprintPressTime;
	LastSprintButton = SprintButton;
	LastSprintPressTime = SprintPressTime;
	return bPressed;
}

function RememberSprint() {
	if (Outer.Pawn.bIsSprinting > 0
	  || CarryTimeLeft > 0.0
	  || (Outer.Pawn.Physics == PHYS_Falling && WasSprintingRecently())
	) {
		LastSprintTime = Outer.WorldInfo.TimeSeconds;
	}
}

function bool WasSprintingRecently() {
	return (Outer.WorldInfo.TimeSeconds - LastSprintTime) <= GraceTime;
}

function Vector GetEntryVelocity() {
	if ((Outer.WorldInfo.TimeSeconds - LandingTime) <= GraceTime
	  && VSize2D(LandingVelocity) > VSize2D(Outer.Pawn.Velocity)
	) {
		return LandingVelocity;
	}
	return Outer.Pawn.Velocity;
}

function bool CanStart(Vector EntryVelocity) {
	return bAllowed
	  && Outer.CanUseMoves()
	  && Outer.Pawn.Physics == PHYS_Walking
	  && WasSprintingRecently()
	  && VSize2D(EntryVelocity) >= TriggerSpeed;
}

function bool IsMovingForwards(Vector EntryVelocity) {
	local Vector MoveDirection;
	local Vector ViewDirection;

	MoveDirection = HorizontalDirection(EntryVelocity);
	ViewDirection = Outer.FacingDirection();
	return (MoveDirection Dot ViewDirection) >= TriggerAlignment;
}

function End() {
	local bool bOnGround;

	bOnGround = Outer.Pawn.Physics == PHYS_Walking;
	if (bOnGround || WillowPlayerInput(Outer.PlayerInput).bHoldDuck) {
		Outer.bDuck = 0;
		LastDuck = 0;
	}
	HideCrouchFromPlayer();
	Outer.GotoState('PlayerWalking');
	if (bOnGround) {
		Outer.ForceVelocity(Direction * LastSpeed);
	} else {
		LastSprintTime = Outer.WorldInfo.TimeSeconds;
	}
}

function Jump() {
	local WillowPlayerPawn Jumper;

	Outer.GotoState('PlayerWalking');
	Jumper = WillowPlayerPawn(Outer.Pawn);
	Jumper.LocationFellFrom = Jumper.Location;
	Jumper.Velocity = Direction * LastSpeed;
	Jumper.Velocity.Z = Jumper.JumpZ;
	Jumper.SetPhysics(PHYS_Falling);
	Outer.Mantle.RememberJump();
	LastSprintTime = Outer.WorldInfo.TimeSeconds;
}

function HideCrouchFromPlayer() {
	WillowPlayerInput(Outer.PlayerInput).bHoldDuck = false;
	Outer.DisplayCrouchingIcon(false);
}

////////////////////////////////////////////////////////////////////////////////
// | MOTION |
////////////////////////////////////////////////////////////////////////////////

function ApplyCollisions() {
	local float AchievedSpeed;

	AchievedSpeed = VSize2D(Outer.Pawn.Velocity);
	if (AchievedSpeed < (STALL_FRACTION * LastSpeed)) {
		Stalls++;
		return;
	}

	Stalls = 0;
	if (AchievedSpeed < (SCRAPE_FRACTION * LastSpeed)) {
		Direction = HorizontalDirection(Outer.Pawn.Velocity);
		SpeedChange -= LastSpeed - AchievedSpeed;
	}
}

function ApplySlope(float DeltaTime) {
	local Vector Floor;
	local Vector Downhill;
	local float Steepness;
	local float Pull;

	Floor = Outer.Pawn.Floor;
	Downhill = Floor;
	Downhill.Z = 0.0;
	Steepness = Floor.Z * (Downhill Dot Direction);
	Pull = (Steepness > 0.0) ? DownhillPull : UphillPull;
	SpeedChange -= Outer.Pawn.GetGravityZ() * Pull * Steepness * DeltaTime;
	SpeedChange = FMin(SpeedChange, MaxSpeed - StartSpeed);
	if (Steepness < LONG_SLIDE_STEEPNESS) {
		ElapsedTime += DeltaTime;
	}
}

function float CurrentSpeed() {
	local float EndSpeed;
	local float Fade;

	EndSpeed = Outer.Pawn.GroundSpeed;
	if (Outer.bDuck != 0) {
		EndSpeed *= Outer.Pawn.CrouchedPct;
	}
	Fade = SmoothStep((ElapsedTime - HoldTime) / FadeTime);
	return FClamp(Lerp(StartSpeed, EndSpeed, Fade) + SpeedChange, 0.0, MaxSpeed);
}

function Steer(float DeltaTime, Vector NewAccel) {
	Direction = Normal(Direction + (Normal(NewAccel) * FMin(Steering * DeltaTime, 1.0)));
}

////////////////////////////////////////////////////////////////////////////////
// | HELPERS |
////////////////////////////////////////////////////////////////////////////////

static final function Vector HorizontalDirection(Vector V) {
	V.Z = 0.0;
	return Normal(V);
}

static final function float SmoothStep(float Alpha) {
	Alpha = FClamp(Alpha, 0.0, 1.0);
	return Alpha * Alpha * (3.0 - (2.0 * Alpha));
}

////////////////////////////////////////////////////////////////////////////////
// | DEFAULTS |
////////////////////////////////////////////////////////////////////////////////

defaultproperties
{
	bAllowed=true
	TriggerSpeed=300.0
	TriggerAlignment=0.25
	BurstSpeed=750.0
	MinSpeed=150.0
	MaxSpeed=1100.0
	HoldTime=0.5
	FadeTime=0.4
	DownhillPull=1.25
	UphillPull=2.5
	Steering=4.0
	SprintCancelTime=0.2
	GraceTime=0.25
}
