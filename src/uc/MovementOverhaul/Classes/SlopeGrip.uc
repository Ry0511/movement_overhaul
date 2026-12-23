class SlopeGrip extends Object
	within MovementPlayerController;

////////////////////////////////////////////////////////////////////////////////
// | SETTINGS |
////////////////////////////////////////////////////////////////////////////////

const UPHILL_TOLERANCE = 0.1;
const MAX_RISING_SPEED = 50.0;
const GAP_ABOVE_FLOOR = 2.0;
const SWEEP_WIDTH_FRACTION = 0.75;

var float SteepestDegrees;
var float SnapDistance;

////////////////////////////////////////////////////////////////////////////////
// | CURRENT GRIP |
////////////////////////////////////////////////////////////////////////////////

var Pawn GrippingPawn;
var float OriginalFloorZ;

////////////////////////////////////////////////////////////////////////////////
// | PUBLIC API |
////////////////////////////////////////////////////////////////////////////////

function Begin() {
	GrippingPawn = Outer.Pawn;
	OriginalFloorZ = GrippingPawn.WalkableFloorZ;
}

function LetGo() {
	if (GrippingPawn != none) {
		LimitFloorZ(OriginalFloorZ);
		GrippingPawn = none;
	}
}

function bool KeepOnGround(Vector Direction) {
	if (GrippingPawn.Physics == PHYS_Falling && GrippingPawn.Velocity.Z <= MAX_RISING_SPEED) {
		SnapToFloorBelow(Direction);
	}
	LimitFloorZ(LowestFloorZ(GrippingPawn.Floor, Direction));
	return GrippingPawn.Physics == PHYS_Walking;
}

function MoveEyesWithSlope(Vector SlideVelocity, float DeltaTime) {
	local Vector SlopeNormal;
	local float ClimbSpeed;

	SlopeNormal = GrippingPawn.Floor;
	ClimbSpeed = -(SlideVelocity Dot SlopeNormal) / SlopeNormal.Z;
	GrippingPawn.EyeHeight += ClimbSpeed * DeltaTime;
}

////////////////////////////////////////////////////////////////////////////////
// | HELPERS |
////////////////////////////////////////////////////////////////////////////////

function float LowestFloorZ(Vector FloorNormal, Vector Direction) {
	local bool bUphill;

	bUphill = (FloorNormal Dot Direction) < -UPHILL_TOLERANCE;
	return bUphill ? OriginalFloorZ : Cos(SteepestDegrees * DegToRad);
}

function SnapToFloorBelow(Vector Direction) {
	local Vector Sweep;
	local Vector LowestLocation;
	local Vector HitLocation;
	local Vector HitNormal;
	local Actor HitActor;
	local float Drop;

	Sweep = GrippingPawn.GetCollisionRadius() * SWEEP_WIDTH_FRACTION * vect(1.0, 1.0, 0.0);
	Sweep.Z = GrippingPawn.GetCollisionHeight();
	LowestLocation = GrippingPawn.Location;
	LowestLocation.Z -= SnapDistance;
	HitActor = GrippingPawn.Trace(
		HitLocation,
		HitNormal,
		LowestLocation,
		GrippingPawn.Location,
		true,
		Sweep
	);
	if (HitActor == none
	  || Pawn(HitActor) != none
	  || HitNormal.Z < LowestFloorZ(HitNormal, Direction)
	) {
		return;
	}

	Drop = FMax((GrippingPawn.Location.Z - HitLocation.Z) - GAP_ABOVE_FLOOR, 0.0);
	GrippingPawn.Move(vect(0.0, 0.0, -1.0) * Drop);
	GrippingPawn.SetPhysics(PHYS_Walking);
	GrippingPawn.Velocity.Z = 0.0;
	GrippingPawn.Floor = HitNormal;
	GrippingPawn.EyeHeight += Drop;
}

function LimitFloorZ(float NewFloorZ) {
	if (GrippingPawn.WalkableFloorZ != NewFloorZ) {
		SetWalkableFloorZ(GrippingPawn, NewFloorZ);
	}
}

function SetWalkableFloorZ(Pawn Walker, float NewFloorZ) {
	// implemented on python side since const is compiler enforced
	// Walker.WalkableFloorZ = NewFloorZ;
}

////////////////////////////////////////////////////////////////////////////////
// | DEFAULTS |
////////////////////////////////////////////////////////////////////////////////

defaultproperties
{
	SteepestDegrees=55.0
	SnapDistance=48.0
}
