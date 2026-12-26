class BunnyHop extends Object
	within MovementPlayerController;

////////////////////////////////////////////////////////////////////////////////
// | SETTINGS |
////////////////////////////////////////////////////////////////////////////////

const TIMER_TOLERANCE = 0.001;
const LEAST_EXTRA_SPEED = 10.0;
const UNTOUCHED_FRACTION = 0.95;
const GLANCING_FRACTION = 0.7;
const HEAD_ON_FRACTION = 0.3;

var bool bAllowed;
var float TimingWindow;
var float Steering;
var float FullHeightSpeed;
var float FlatHopSpeed;
var float FlatHopRise;
var float WeaponSettleTime;

////////////////////////////////////////////////////////////////////////////////
// | IN THE AIR |
////////////////////////////////////////////////////////////////////////////////

var float LastPressTime;
var bool bPressedOnLastTick;
var float AirSpeed;

////////////////////////////////////////////////////////////////////////////////
// | LAST LANDING |
////////////////////////////////////////////////////////////////////////////////

var bool bLanded;
var bool bFirstChanceToHop;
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
		bPressedOnLastTick = Outer.bPressedJump;
		if (bPressedOnLastTick) {
			LastPressTime = Outer.WorldInfo.TimeSeconds;
		}
	} else if (Outer.Pawn.Physics == PHYS_Walking) {
		if (WasPressedEarly()) {
			Outer.bPressedJump = true;
		}
		ForgetPress();
	}
}

function RememberLanding() {
	if (!CanHop()) {
		return;
	}
	bLanded = true;
	bFirstChanceToHop = true;
	LandingTime = Outer.WorldInfo.TimeSeconds;
	Speed = SpeedPastWall();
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

function bool ShouldHoldWeaponStill() {
	return CanHop()
	  && (Outer.Pawn.Physics == PHYS_Falling
	    || (Outer.WorldInfo.TimeSeconds - LandingTime) < WeaponSettleTime);
}

function RememberAirSpeed() {
	AirSpeed = VSize2D(Outer.Pawn.Velocity);
}

function Forget() {
	bLanded = false;
	AirSpeed = 0.0;
	ForgetPress();
}

function ForgetPress() {
	LastPressTime = 0.0;
	bPressedOnLastTick = false;
}

////////////////////////////////////////////////////////////////////////////////
// | CHECKS |
////////////////////////////////////////////////////////////////////////////////

function bool CanHop() {
	return bAllowed && Outer.CanUseMoves();
}

function bool WasPressedEarly() {
	return bPressedOnLastTick || (LastPressTime > 0.0 && IsInTime(LastPressTime));
}

function bool IsTooLateToHop() {
	return !bFirstChanceToHop && !IsInTime(LandingTime);
}

function bool IsInTime(float SinceTime) {
	return (Outer.WorldInfo.TimeSeconds - SinceTime) <= (TimingWindow + TIMER_TOLERANCE);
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

	bFirstChanceToHop = Outer.HeldJump.IsRestingAtSpeed();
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
	TimingWindow=0.05
	Steering=8.0
	FullHeightSpeed=600.0
	FlatHopSpeed=750.0
	FlatHopRise=400.0
	WeaponSettleTime=0.25
}
