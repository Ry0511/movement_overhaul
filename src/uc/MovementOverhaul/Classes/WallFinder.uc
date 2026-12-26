class WallFinder extends Object
	within MovementPlayerController;

const PROBE_COUNT = 8;
const PROBE_TURN = 8192;
const MAX_OVERHANG = 0.5;
const SWEEP_WIDTH_MARGIN = 1.0;
const SWEEP_HEIGHT_MARGIN = 2.0;

var float Reach;

function bool IsBesideWall() {
	local int Probe;
	local Rotator Turn;
	local Vector Start;
	local Vector Body;
	local Vector HitLocation;
	local Vector HitNormal;
	local Actor HitActor;

	Start = Outer.Pawn.Location;
	Body = (Outer.Pawn.GetCollisionRadius() - SWEEP_WIDTH_MARGIN) * vect(1.0, 1.0, 0.0);
	Body.Z = Outer.Pawn.GetCollisionHeight() - SWEEP_HEIGHT_MARGIN;
	for (Probe = 0; Probe < PROBE_COUNT; Probe++) {
		Turn.Yaw = Probe * PROBE_TURN;
		HitActor = Outer.Pawn.Trace(
			HitLocation,
			HitNormal,
			Start + (vector(Turn) * Reach),
			Start,
			true,
			Body,,
			class'Actor'.const.TRACEFLAG_Blocking
		);
		if (IsWall(HitActor, HitNormal)) {
			return true;
		}
	}
	return false;
}

function bool IsWall(Actor HitActor, Vector HitNormal) {
	return HitActor != none
	  && Pawn(HitActor) == none
	  && HitNormal.Z < Outer.Pawn.WalkableFloorZ
	  && HitNormal.Z > -MAX_OVERHANG;
}

defaultproperties
{
	Reach=30.0
}
