class LedgeFinder extends Object
	within MovementPlayerController;

////////////////////////////////////////////////////////////////////////////////
// | SETTINGS |
////////////////////////////////////////////////////////////////////////////////

const PROBE_COUNT = 3;
const LOWEST_PROBE_MARGIN = 2.0;
const HIGHEST_PROBE_MARGIN = 6.0;
const OVER_THE_TOP = 2.0;
const WALL_STEEPNESS = 0.6;
const WALL_ALIGNMENT = 0.5;
const INSET_STEP = 8.0;
const INSET_COUNT = 8;
const LIP_DEPTH = 3.0;
const FOOT_OF_WALL_GAP = 4.0;
const FOOT_OF_WALL_DEPTH = 64.0;
const STEP_MARGIN = 8.0;
const FEET_CLEARANCE = 4.0;
const RISE_GAP = 2.0;
const STAND_INSET = 10.0;
const RAISE_STEP = 20.0;
const RAISE_COUNT = 3;
const SWEEP_WIDTH_MARGIN = 1.0;
const SWEEP_HEIGHT_MARGIN = 2.0;

var float Reach;
var float LowestLedge;

////////////////////////////////////////////////////////////////////////////////
// | FOUND LEDGE |
////////////////////////////////////////////////////////////////////////////////

var Vector IntoWall;
var Vector RiseLocation;
var Vector StandLocation;

////////////////////////////////////////////////////////////////////////////////
// | CURRENT SEARCH |
////////////////////////////////////////////////////////////////////////////////

var Pawn Climber;
var float Radius;
var float HalfHeight;
var float FeetZ;
var float SearchTopZ;
var float ProbeZ;
var Vector WallLocation;
var float TopInset;
var float LedgeZ;
var Vector LipLocation;
var Vector HitLocation;
var Vector HitNormal;

////////////////////////////////////////////////////////////////////////////////
// | PUBLIC API |
////////////////////////////////////////////////////////////////////////////////

function bool FindLedge(Vector Direction, float HighestLedge) {
	local int Probe;
	local float LowestProbe;
	local float HighestProbe;

	Climber = Outer.Pawn;
	Radius = Climber.GetCollisionRadius();
	HalfHeight = Climber.GetCollisionHeight();
	FeetZ = Climber.Location.Z - HalfHeight;
	SearchTopZ = FeetZ + HighestLedge + OVER_THE_TOP;
	LowestProbe = LowestLedge - LOWEST_PROBE_MARGIN;
	HighestProbe = HighestLedge - HIGHEST_PROBE_MARGIN;

	for (Probe = 0; Probe < PROBE_COUNT; Probe++) {
		ProbeZ = FeetZ + Lerp(LowestProbe, HighestProbe, float(Probe) / float(PROBE_COUNT - 1));
		if (FindWall(Direction)
		  && FindTop()
		  && IsHeightInReach(HighestLedge)
		  && !IsOnlyAStep()
		) {
			FindLip(Direction);
			if (FindPath()) {
				return true;
			}
		}
	}
	return false;
}

////////////////////////////////////////////////////////////////////////////////
// | CHECKS |
////////////////////////////////////////////////////////////////////////////////

function bool FindWall(Vector Direction) {
	local Vector Start;

	Start = AtHeight(Climber.Location, ProbeZ);
	if (!IsClimbable(TraceLine(Start, Start + (Direction * (Radius + Reach))))
	  || HitNormal.Z >= Climber.WalkableFloorZ
	  || VSize2D(HitNormal) < WALL_STEEPNESS
	) {
		return false;
	}

	IntoWall = -class'SlideMove'.static.HorizontalDirection(HitNormal);
	WallLocation = HitLocation;
	return (IntoWall Dot Direction) >= WALL_ALIGNMENT;
}

function bool FindTop() {
	local int Inset;
	local Vector Above;
	local Vector NextAbove;

	Above = AtHeight(Climber.Location, SearchTopZ);
	for (Inset = 1; Inset <= INSET_COUNT; Inset++) {
		TopInset = float(Inset) * INSET_STEP;
		NextAbove = AtHeight(WallLocation + (IntoWall * TopInset), SearchTopZ);
		if (TraceLine(Above, NextAbove) != none
		  || !IsClimbable(TraceLine(NextAbove, AtHeight(NextAbove, ProbeZ)))
		) {
			return false;
		}
		if (HitNormal.Z >= Climber.WalkableFloorZ) {
			LedgeZ = HitLocation.Z;
			return true;
		}
		Above = NextAbove;
	}
	return false;
}

function bool IsHeightInReach(float HighestLedge) {
	local float LedgeHeight;

	LedgeHeight = LedgeZ - FeetZ;
	return LedgeHeight >= LowestLedge && LedgeHeight <= HighestLedge;
}

function bool IsOnlyAStep() {
	local Vector FootOfWall;
	local Actor FloorActor;

	FootOfWall = WallLocation - (IntoWall * FOOT_OF_WALL_GAP);
	FloorActor = TraceLine(
		AtHeight(FootOfWall, ProbeZ),
		AtHeight(FootOfWall, FeetZ - FOOT_OF_WALL_DEPTH)
	);
	return FloorActor != none
	  && (LedgeZ - HitLocation.Z) < (Climber.MaxStepHeight + STEP_MARGIN);
}

function FindLip(Vector Direction) {
	local Vector Start;
	local float Distance;

	Start = AtHeight(Climber.Location, LedgeZ - LIP_DEPTH);
	Distance = VSize2D(WallLocation - Climber.Location) + TopInset + INSET_STEP;
	LipLocation = WallLocation;
	if (TraceLine(Start, Start + (Direction * Distance)) != none) {
		LipLocation = HitLocation;
	}
}

function bool FindPath() {
	local int Raise;
	local float ClearOfLipZ;

	for (Raise = 0; Raise < RAISE_COUNT; Raise++) {
		ClearOfLipZ = LedgeZ + HalfHeight + FEET_CLEARANCE + (float(Raise) * RAISE_STEP);
		if (FindPathAt(ClearOfLipZ)) {
			return true;
		}
	}
	return false;
}

function bool FindPathAt(float ClearOfLipZ) {
	local float Girth;
	local Vector Start;

	Girth = Radius * (Abs(IntoWall.X) + Abs(IntoWall.Y));
	StandLocation = AtHeight(LipLocation + (IntoWall * (Girth + STAND_INSET)), ClearOfLipZ);
	RiseLocation = AtHeight(LipLocation - (IntoWall * (Girth + RISE_GAP)), ClearOfLipZ);
	Start = Climber.Location;
	Start.Z += SWEEP_HEIGHT_MARGIN;

	if (((RiseLocation - Climber.Location) Dot IntoWall) < 0.0
	  || !IsPathClear(Start, RiseLocation)
	) {
		RiseLocation = AtHeight(Climber.Location, ClearOfLipZ);
	}
	return IsPathClear(Start, RiseLocation)
	  && IsPathClear(RiseLocation, StandLocation)
	  && HasFloorToStandOn();
}

function bool HasFloorToStandOn() {
	return TraceLine(
		StandLocation,
		AtHeight(StandLocation, LedgeZ - Climber.MaxStepHeight)
	) != none;
}

////////////////////////////////////////////////////////////////////////////////
// | HELPERS |
////////////////////////////////////////////////////////////////////////////////

function Actor TraceLine(Vector Start, Vector End) {
	return Climber.Trace(HitLocation, HitNormal, End, Start, true);
}

function bool IsPathClear(Vector Start, Vector End) {
	local Vector Sweep;

	Sweep = (Radius - SWEEP_WIDTH_MARGIN) * vect(1.0, 1.0, 0.0);
	Sweep.Z = HalfHeight - SWEEP_HEIGHT_MARGIN;
	return Climber.Trace(HitLocation, HitNormal, End, Start, true, Sweep) == none;
}

static final function bool IsClimbable(Actor Candidate) {
	return Candidate != none && Candidate.bWorldGeometry && Pawn(Candidate) == none;
}

static final function Vector AtHeight(Vector Point, float Z) {
	Point.Z = Z;
	return Point;
}

////////////////////////////////////////////////////////////////////////////////
// | DEFAULTS |
////////////////////////////////////////////////////////////////////////////////

defaultproperties
{
	Reach=30.0
	LowestLedge=45.0
}
