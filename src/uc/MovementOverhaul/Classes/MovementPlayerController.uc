class MovementPlayerController extends WillowPlayerController
	dependson(LedgeFinder);

var bool bEnabled;
var Pawn ForcedPawn;

function SetEnabled(bool bEnable) {
	bEnabled = bEnable;
	if (!bEnable) {
		ReleaseVelocity();
	}
}

function bool CanUseMoves() {
	if (!bEnabled
	  || WillowPlayerPawn(Pawn) == none
	  || bCinematicMode
	  || bIgnoreMoveInput != 0
	  || Pawn.IsInjured()
	  || !Pawn.IsAliveAndWell()
	  || Pawn.PhysicsVolume.bWaterVolume
	) {
		return false;
	}
	return true;
}

function ForceVelocity(Vector NewVelocity) {
	if (ForcedPawn != Pawn) {
		ReleaseVelocity();
		ForcedPawn = Pawn;
	}
	Pawn.bForceRMVelocity = true;
	Pawn.RMVelocity = NewVelocity;
}

function ReleaseVelocity() {
	if (ForcedPawn != none) {
		ForcedPawn.bForceRMVelocity = false;
		ForcedPawn = none;
	}
}

state Sliding extends PlayerWalking {
}

state Mantling extends PlayerWalking {
}

defaultproperties
{
	bEnabled=true
}
