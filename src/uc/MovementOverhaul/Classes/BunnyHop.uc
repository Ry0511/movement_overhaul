class BunnyHop extends Object
	within MovementPlayerController;

////////////////////////////////////////////////////////////////////////////////
// | SETTINGS |
////////////////////////////////////////////////////////////////////////////////

const LEAST_EXTRA_SPEED = 10.0;
const UNTOUCHED_FRACTION = 0.95;
const GLANCING_FRACTION = 0.7;
const HEAD_ON_FRACTION = 0.3;

var bool bAllowed;
var float EarlyPressTime;
var float LatePressTime;
var float FullyKeptSpeed;
var float LostAboveOnLanding;
var float Steering;
var float FullHeightSpeed;
var float FlatHopSpeed;
var float FlatHopRise;

////////////////////////////////////////////////////////////////////////////////
// | IN THE AIR |
////////////////////////////////////////////////////////////////////////////////

var float LastPressTime;
var float AirSpeed;

////////////////////////////////////////////////////////////////////////////////
// | LAST LANDING |
////////////////////////////////////////////////////////////////////////////////

var bool bLanded;
var bool bFirstTickOnGround;
var float LandingTime;
var float Speed;
var Vector Direction;

////////////////////////////////////////////////////////////////////////////////
// | PUBLIC API |
////////////////////////////////////////////////////////////////////////////////

function JumpIfPressedEarly() {
	if (!CanHop()) {
		return;
	}
	if (Outer.Pawn.Physics == PHYS_Falling) {
		if (Outer.bPressedJump) {
			LastPressTime = Outer.WorldInfo.TimeSeconds;
		}
	} else if (Outer.Pawn.Physics == PHYS_Walking) {
		if (WasPressedEarly()) {
			Outer.bPressedJump = true;
		}
		LastPressTime = 0.0;
	}
}

function RememberLanding() {
	if (!CanHop()) {
		return;
	}
	bLanded = true;
	bFirstTickOnGround = true;
	LandingTime = Outer.WorldInfo.TimeSeconds;
	Speed = SpeedPastWall();
	Speed -= FMax(Speed - FullyKeptSpeed, 0.0) * LostAboveOnLanding;
	Direction = class'SlideMove'.static.HorizontalDirection(Outer.Pawn.Velocity);
}

function Update(float DeltaTime, Vector NewAccel) {
	if (!CanHop()) {
		Forget();
		return;
	}
	if (Outer.Pawn.Physics == PHYS_Falling) {
		bLanded = false;
		KeepSpeedPastWall();
		return;
	}
	AirSpeed = 0.0;
	if (bLanded) {
		KeepLandingSpeed(DeltaTime, NewAccel);
	}
}

function RememberAirSpeed() {
	AirSpeed = VSize2D(Outer.Pawn.Velocity);
}

function Forget() {
	bLanded = false;
	AirSpeed = 0.0;
	LastPressTime = 0.0;
}

////////////////////////////////////////////////////////////////////////////////
// | CHECKS |
////////////////////////////////////////////////////////////////////////////////

function bool CanHop() {
	return bAllowed && Outer.CanUseMoves();
}

function bool WasPressedEarly() {
	return LastPressTime > 0.0
	  && (Outer.WorldInfo.TimeSeconds - LastPressTime) <= EarlyPressTime;
}

function bool IsTooLateToHop() {
	return !bFirstTickOnGround
	  && (Outer.WorldInfo.TimeSeconds - LandingTime) > LatePressTime;
}

function bool HasExtraSpeed() {
	return (Speed - Outer.Pawn.GroundSpeed) >= LEAST_EXTRA_SPEED;
}

////////////////////////////////////////////////////////////////////////////////
// | ON THE GROUND |
////////////////////////////////////////////////////////////////////////////////

function KeepLandingSpeed(float DeltaTime, Vector NewAccel) {
	if (Outer.Pawn.Physics != PHYS_Walking || !HasExtraSpeed()) {
		bLanded = false;
		return;
	}
	if (IsTooLateToHop()) {
		bLanded = false;
		Outer.Pawn.Velocity = Direction * Outer.Pawn.GroundSpeed;
		return;
	}

	bFirstTickOnGround = false;
	if (!Outer.Strafing.AppliesAt(Speed)) {
		Direction = Normal(Direction + (Normal(NewAccel) * FMin(Steering * DeltaTime, 1.0)));
	}
	if (!Outer.bPressedJump || !TryHop()) {
		Outer.ForceVelocity(Direction * Speed);
	}
}

function bool TryHop() {
	local float Flatness;

	if (!Outer.Pawn.DoJump(false)) {
		return false;
	}

	Flatness = FClamp((Speed - FullHeightSpeed) / (FlatHopSpeed - FullHeightSpeed), 0.0, 1.0);
	Outer.Pawn.Velocity = Direction * Speed;
	Outer.Pawn.Velocity.Z = Lerp(Outer.Pawn.JumpZ, FlatHopRise, Flatness);
	Outer.bPressedJump = false;
	bLanded = false;
	AirSpeed = Speed;
	return true;
}

////////////////////////////////////////////////////////////////////////////////
// | GLANCING WALL HITS |
////////////////////////////////////////////////////////////////////////////////

function KeepSpeedPastWall() {
	local float KeptSpeed;
	local Vector NewVelocity;

	KeptSpeed = SpeedPastWall();
	if (KeptSpeed > VSize2D(Outer.Pawn.Velocity)) {
		NewVelocity = class'SlideMove'.static.HorizontalDirection(Outer.Pawn.Velocity);
		NewVelocity *= KeptSpeed;
		NewVelocity.Z = Outer.Pawn.Velocity.Z;
		Outer.Pawn.Velocity = NewVelocity;
	}
	AirSpeed = KeptSpeed;
}

function float SpeedPastWall() {
	local float SpeedNow;
	local float FractionLeft;
	local float Glancing;

	SpeedNow = VSize2D(Outer.Pawn.Velocity);
	if (AirSpeed <= Outer.Pawn.GroundSpeed
	  || SpeedNow >= (UNTOUCHED_FRACTION * AirSpeed)
	  || !Outer.Walls.IsBesideWall()
	) {
		return SpeedNow;
	}

	FractionLeft = SpeedNow / AirSpeed;
	Glancing = (FractionLeft - HEAD_ON_FRACTION) / (GLANCING_FRACTION - HEAD_ON_FRACTION);
	return Lerp(SpeedNow, AirSpeed, FClamp(Glancing, 0.0, 1.0));
}

////////////////////////////////////////////////////////////////////////////////
// | DEFAULTS |
////////////////////////////////////////////////////////////////////////////////

defaultproperties
{
	bAllowed=true
	EarlyPressTime=0.15
	LatePressTime=0.084
	FullyKeptSpeed=1500.0
	LostAboveOnLanding=0.25
	Steering=8.0
	FullHeightSpeed=600.0
	FlatHopSpeed=750.0
	FlatHopRise=400.0
}
