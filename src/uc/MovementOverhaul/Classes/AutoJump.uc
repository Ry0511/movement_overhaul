class AutoJump extends Object
	within MovementPlayerController;

var bool bAllowed;
var float ShortHopTime;
var float RestAfterShortHop;

var float LastHopTime;
var float RestEndTime;

function HopWhileHeld() {
	if (Outer.Hop.CanHop()
	  && IsJumpHeld()
	  && Outer.Pawn.Physics == PHYS_Walking
	  && Outer.WorldInfo.TimeSeconds >= RestEndTime
	) {
		Outer.bPressedJump = true;
		LastHopTime = Outer.WorldInfo.TimeSeconds;
	}
}

function RememberLanding() {
	if ((Outer.WorldInfo.TimeSeconds - LastHopTime) < ShortHopTime) {
		RestEndTime = Outer.WorldInfo.TimeSeconds + RestAfterShortHop;
	}
}

function bool IsJumpHeld() {
	return bAllowed
	  && WillowPlayerInput(Outer.PlayerInput).bJump.State.Button != 0
	  && !WillowPlayerPawn(Outer.Pawn).PhaseWalkInfo.bIsPhaseWalking;
}

defaultproperties
{
	ShortHopTime=0.4
	RestAfterShortHop=0.2
}
