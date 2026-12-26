class AutoJump extends Object
	within MovementPlayerController;

var bool bAllowed;
var float ShortHopTime;
var float RestAfterShortHop;
var float SteepDegrees;

var float LastHopTime;
var float RestEndTime;
var bool bLandedOnSteepSlope;

function HopWhileHeld() {
	if (Outer.Hop.CanHop()
	  && IsJumpHeld()
	  && Outer.Pawn.Physics == PHYS_Walking
	  && !IsResting()
	) {
		Outer.bPressedJump = true;
		LastHopTime = Outer.WorldInfo.TimeSeconds;
	}
}

function RememberLanding(Vector FloorNormal) {
	bLandedOnSteepSlope = FloorNormal.Z < Cos(SteepDegrees * DegToRad);
	if ((Outer.WorldInfo.TimeSeconds - LastHopTime) < ShortHopTime) {
		RestEndTime = Outer.WorldInfo.TimeSeconds + RestAfterShortHop;
	}
}

function bool IsRestingAtSpeed() {
	return IsResting() && IsJumpHeld() && !bLandedOnSteepSlope;
}

function bool IsResting() {
	return Outer.WorldInfo.TimeSeconds < RestEndTime;
}

function bool IsJumpHeld() {
	return bAllowed
	  && WillowPlayerInput(Outer.PlayerInput).bJump.State.Button != 0
	  && !WillowPlayerPawn(Outer.Pawn).PhaseWalkInfo.bIsPhaseWalking;
}

defaultproperties
{
	ShortHopTime=0.4
	RestAfterShortHop=0.084
	SteepDegrees=30.0
}
