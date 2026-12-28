class MovementPlayerController extends WillowPlayerController;

////////////////////////////////////////////////////////////////////////////////
// | VARIABLES |
////////////////////////////////////////////////////////////////////////////////

var bool bEnabled;
var Pawn ForcedPawn;
var float MoveStartTime;
var SlideMove Slide;
var SlopeGrip Grip;
var MantleMove Mantle;
var LedgeFinder Ledges;
var BunnyHop Hop;
var AutoJump HeldJump;
var WallFinder Walls;
var AirStrafe Strafing;
var SurfMove Surf;
var WeaponHolster Holster;
var WeaponBobFade BobFade;
var WeaponPose Pose;

////////////////////////////////////////////////////////////////////////////////
// | SETUP |
////////////////////////////////////////////////////////////////////////////////

simulated event PostBeginPlay() {
	super.PostBeginPlay();
	Slide = new(self) class'SlideMove';
	Grip = new(self) class'SlopeGrip';
	Mantle = new(self) class'MantleMove';
	Ledges = new(self) class'LedgeFinder';
	Hop = new(self) class'BunnyHop';
	HeldJump = new(self) class'AutoJump';
	Walls = new(self) class'WallFinder';
	Strafing = new(self) class'AirStrafe';
	Surf = new(self) class'SurfMove';
	Holster = new(self) class'WeaponHolster';
	BobFade = new(self) class'WeaponBobFade';
	Pose = new(self) class'WeaponPose';
}

event Destroyed() {
	Pose.PutBack();
	super.Destroyed();
}

function SetEnabled(bool bEnable) {
	bEnabled = bEnable;
	if (!bEnable) {
		ReleaseVelocity();
		Grip.LetGo();
		Pose.PutBack();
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

function Vector FacingDirection() {
	local Rotator Facing;

	Facing.Yaw = Rotation.Yaw;
	return vector(Facing);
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
// | CORRECTIONS FROM THE HOST |
////////////////////////////////////////////////////////////////////////////////

unreliable client function LongClientAdjustPosition(
	float TimeStamp,
	name NewState,
	EPhysics newPhysics,
	float NewLocX,
	float NewLocY,
	float NewLocZ,
	float NewVelX,
	float NewVelY,
	float NewVelZ,
	Actor NewBase,
	float NewFloorX,
	float NewFloorY,
	float NewFloorZ
) {
	if (TimeStamp < MoveStartTime) {
		ClientAckGoodMove(TimeStamp);
		return;
	}
	super.LongClientAdjustPosition(
		TimeStamp,
		NewState,
		newPhysics,
		NewLocX,
		NewLocY,
		NewLocZ,
		NewVelX,
		NewVelY,
		NewVelZ,
		NewBase,
		NewFloorX,
		NewFloorY,
		NewFloorZ
	);
}

////////////////////////////////////////////////////////////////////////////////
// | STATES |
////////////////////////////////////////////////////////////////////////////////

state PlayerWalking {
	function PlayerMove(float DeltaTime) {
		if (GetStateName() == 'PlayerWalking') {
			HeldJump.HopWhileHeld();
		}
		super.PlayerMove(DeltaTime);
	}

	function ProcessMove(
		float DeltaTime,
		Vector NewAccel,
		EDoubleClickDir DoubleClickMove,
		Rotator DeltaRot,
		byte AnalogPct
	) {
		ReleaseVelocity();
		Hop.JumpIfPressedEarly();
		if (Slide.TryStart() || Mantle.TryStart(NewAccel)) {
			ProcessMove(DeltaTime, NewAccel, DoubleClickMove, DeltaRot, AnalogPct);
			return;
		}
		Slide.CarrySpeed(DeltaTime);
		Hop.Update(DeltaTime, NewAccel);
		if (Strafing.TrySteer(DeltaTime, NewAccel)) {
			Hop.RememberAirSpeed();
			NewAccel = vect(0.0, 0.0, 0.0);
		}
		if (Surf.TryRide(DeltaTime)) {
			Hop.RememberAirSpeed();
		}
		BobFade.Update(DeltaTime, Hop.ShouldHoldWeaponStill());
		Pose.Update(DeltaTime, false);
		super.ProcessMove(DeltaTime, NewAccel, DoubleClickMove, DeltaRot, AnalogPct);
	}

	function bool NotifyLanded(Vector HitNormal, Actor FloorActor) {
		Slide.RememberLanding();
		Hop.RememberLanding();
		HeldJump.RememberLanding(HitNormal);
		return super.NotifyLanded(HitNormal, FloorActor);
	}

	event EndState(name NextStateName) {
		super.EndState(NextStateName);
		ReleaseVelocity();
		Hop.Forget();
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
		BobFade.Update(DeltaTime, true);
		Pose.Update(DeltaTime, true);
	}

	event BeginState(name PreviousStateName) {
		super.BeginState(PreviousStateName);
		MoveStartTime = WorldInfo.TimeSeconds;
		StopSkidCameraLurch();
		Grip.Begin();
	}

	event EndState(name NextStateName) {
		super.EndState(NextStateName);
		MoveStartTime = 0.0;
		Grip.LetGo();
	}

	simulated exec function EndSprint() {
		global.EndSprint();
		StopSkidCameraLurch();
	}

	function StopSkidCameraLurch() {
		CurrentLurch.LocMagnitude = 0.0;
		CurrentLurch.RotMagnitude = 0.0;
	}
}

state Mantling extends PlayerWalking {
	function ProcessMove(
		float DeltaTime,
		Vector NewAccel,
		EDoubleClickDir DoubleClickMove,
		Rotator DeltaRot,
		byte AnalogPct
	) {
		Pawn.Acceleration = NewAccel;
		Slide.IgnoreCrouch();
		Mantle.Update(DeltaTime);
		BobFade.Update(DeltaTime, false);
		Pose.Update(DeltaTime, false);
	}

	event BeginState(name PreviousStateName) {
		super.BeginState(PreviousStateName);
		MoveStartTime = WorldInfo.TimeSeconds;
		Mantle.Begin();
		Holster.Lower();
	}

	event EndState(name NextStateName) {
		super.EndState(NextStateName);
		MoveStartTime = 0.0;
		Mantle.End();
		Holster.Raise();
	}

	function bool CanPerformWeaponAction(optional byte FireModeNum) {
		return false;
	}
}

////////////////////////////////////////////////////////////////////////////////
// | DEFAULTS |
////////////////////////////////////////////////////////////////////////////////

defaultproperties
{
	bEnabled=true
}
