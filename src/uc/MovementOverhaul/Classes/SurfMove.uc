class SurfMove extends Object
	within MovementPlayerController;

const GAP_ABOVE_SLOPE = 1.0;

var float SteepestDegrees;

function bool TryRide(float DeltaTime) {
	local Vector NextVelocity;
	local Vector SlopeLocation;
	local Vector SlopeNormal;
	local float Gap;
	local float SpeedIntoSlope;
	local float SpeedToReachSlope;

	if (!CanRide()) {
		return false;
	}

	NextVelocity = Outer.Pawn.Velocity;
	NextVelocity.Z += Outer.Pawn.GetGravityZ() * DeltaTime;
	if (!FindSlopeAhead(NextVelocity * DeltaTime, SlopeLocation, SlopeNormal)) {
		return false;
	}

	Gap = (Outer.Pawn.Location - SlopeLocation) Dot SlopeNormal;
	SpeedIntoSlope = -(NextVelocity Dot SlopeNormal);
	SpeedToReachSlope = FMax(Gap - GAP_ABOVE_SLOPE, 0.0) / DeltaTime;
	Outer.Pawn.Velocity += SlopeNormal * FMax(SpeedIntoSlope - SpeedToReachSlope, 0.0);
	return true;
}

function bool CanRide() {
	return Outer.CanUseMoves()
	  && Outer.Pawn.Physics == PHYS_Falling
	  && Outer.CurrentLunge.Target == none;
}

function bool FindSlopeAhead(Vector Step, out Vector SlopeLocation, out Vector SlopeNormal) {
	local Actor HitActor;

	HitActor = Outer.Pawn.Trace(
		SlopeLocation,
		SlopeNormal,
		Outer.Pawn.Location + Step,
		Outer.Pawn.Location,
		true,
		Outer.Pawn.GetCollisionExtent(),,
		class'Actor'.const.TRACEFLAG_Blocking
	);
	return HitActor != none
	  && Pawn(HitActor) == none
	  && SlopeNormal.Z < Outer.Pawn.WalkableFloorZ
	  && SlopeNormal.Z > Cos(SteepestDegrees * DegToRad);
}

defaultproperties
{
	SteepestDegrees=75.0
}
