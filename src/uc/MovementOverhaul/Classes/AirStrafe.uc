class AirStrafe extends Object
	within MovementPlayerController;

const BRAKE_ALIGNMENT = -0.7;

var bool bAllowed;
var float LeastSpeed;
var float GainLimit;
var float StrafeSpeed;
var float TurnAcceleration;
var float BrakeAcceleration;

function bool AppliesAt(float Speed) {
	return bAllowed && Speed > LeastSpeed;
}

function bool TrySteer(float DeltaTime, Vector NewAccel) {
	local Vector KeyDirection;
	local Vector OldDirection;
	local float MissingSpeed;

	if (!CanSteer()) {
		return false;
	}

	KeyDirection = Normal(NewAccel);
	OldDirection = class'SlideMove'.static.HorizontalDirection(Outer.Pawn.Velocity);
	MissingSpeed = StrafeSpeed - (Outer.Pawn.Velocity Dot KeyDirection);
	if (IsZero(KeyDirection) || MissingSpeed <= 0.0) {
		return true;
	}

	if ((OldDirection Dot KeyDirection) < BRAKE_ALIGNMENT) {
		Brake(KeyDirection, FMin(MissingSpeed, BrakeAcceleration * DeltaTime));
	} else {
		Turn(OldDirection, KeyDirection, FMin(MissingSpeed, TurnAcceleration * DeltaTime));
	}
	return true;
}

function bool CanSteer() {
	return AppliesAt(VSize2D(Outer.Pawn.Velocity))
	  && Outer.CanUseMoves()
	  && Outer.Pawn.Physics == PHYS_Falling
	  && Outer.CurrentLunge.Target == none;
}

function Brake(Vector KeyDirection, float Push) {
	Outer.Pawn.Velocity += KeyDirection * Push;
}

function Turn(Vector OldDirection, Vector KeyDirection, float Push) {
	local Vector Pushed;
	local Vector NewDirection;
	local Vector NewVelocity;
	local float OldSpeed;
	local float TurnedRadians;
	local float NewSpeed;

	Pushed = Outer.Pawn.Velocity + (KeyDirection * Push);
	NewDirection = class'SlideMove'.static.HorizontalDirection(Pushed);
	OldSpeed = VSize2D(Outer.Pawn.Velocity);
	TurnedRadians = VSize(NewDirection - OldDirection);
	NewSpeed = FMax(FMin(OldSpeed + (StrafeSpeed * TurnedRadians), GainLimit), OldSpeed);
	NewSpeed = FMax(FMin(VSize2D(Pushed), StrafeSpeed), NewSpeed);

	NewVelocity = NewDirection * NewSpeed;
	NewVelocity.Z = Outer.Pawn.Velocity.Z;
	Outer.Pawn.Velocity = NewVelocity;
}

defaultproperties
{
	LeastSpeed=900.0
	GainLimit=1250.0
	StrafeSpeed=60.0
	TurnAcceleration=12000.0
	BrakeAcceleration=4400.0
}
