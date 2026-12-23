class MovementPlayerController extends WillowPlayerController
	dependson(LedgeFinder);

////////////////////////////////////////////////////////////////////////////////
// | VARIABLES |
////////////////////////////////////////////////////////////////////////////////

var bool bEnabled;
var Pawn ForcedPawn;
var SlideMove Slide;

////////////////////////////////////////////////////////////////////////////////
// | SETUP |
////////////////////////////////////////////////////////////////////////////////

simulated event PostBeginPlay() {
	super.PostBeginPlay();
	Slide = new(self) class'SlideMove';
}

function SetEnabled(bool bEnable) {
	bEnabled = bEnable;
	if (!bEnable) {
		ReleaseVelocity();
	}
}

////////////////////////////////////////////////////////////////////////////////
// | SHARED BY ALL MOVES |
////////////////////////////////////////////////////////////////////////////////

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

////////////////////////////////////////////////////////////////////////////////
// | STATES |
////////////////////////////////////////////////////////////////////////////////

state PlayerWalking {
	function ProcessMove(
		float DeltaTime,
		Vector NewAccel,
		EDoubleClickDir DoubleClickMove,
		Rotator DeltaRot,
		byte AnalogPct
	) {
		ReleaseVelocity();
		if (Slide.TryStart()) {
			ProcessMove(DeltaTime, NewAccel, DoubleClickMove, DeltaRot, AnalogPct);
			return;
		}
		Slide.CarrySpeed(DeltaTime);
		super.ProcessMove(DeltaTime, NewAccel, DoubleClickMove, DeltaRot, AnalogPct);
	}

	function bool NotifyLanded(Vector HitNormal, Actor FloorActor) {
		Slide.RememberLanding();
		return super.NotifyLanded(HitNormal, FloorActor);
	}

	event EndState(name NextStateName) {
		super.EndState(NextStateName);
		ReleaseVelocity();
	}
}

state Sliding extends PlayerWalking {
	function ProcessMove(
		float DeltaTime,
		Vector NewAccel,
		EDoubleClickDir DoubleClickMove,
		Rotator DeltaRot,
		byte AnalogPct
	) {
		Pawn.Acceleration = NewAccel;
		Slide.Update(DeltaTime, NewAccel);
	}
}

state Mantling extends PlayerWalking {
}

////////////////////////////////////////////////////////////////////////////////
// | DEFAULTS |
////////////////////////////////////////////////////////////////////////////////

defaultproperties
{
	bEnabled=true
}
