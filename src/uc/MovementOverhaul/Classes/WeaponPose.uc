class WeaponPose extends Object
	within MovementPlayerController;

////////////////////////////////////////////////////////////////////////////////
// | SETTINGS |
////////////////////////////////////////////////////////////////////////////////

const UNREAL_UNITS_PER_DEGREE = 182.0444;

struct HandsPose {
	var string Hands;
	var float Forward;
	var float Right;
	var float Up;
	var float Pitch;
	var float Yaw;
	var float Roll;
};

var bool bAllowed;
var float BlendTime;
var array<HandsPose> Poses;

////////////////////////////////////////////////////////////////////////////////
// | CURRENT POSE |
////////////////////////////////////////////////////////////////////////////////

var float Blend;
var int CurrentPose;
var SkeletalMesh ArmsMesh;
var Vector OriginalOrigin;
var Rotator OriginalRotation;
var Vector HandLocation;

////////////////////////////////////////////////////////////////////////////////
// | PUBLIC API |
////////////////////////////////////////////////////////////////////////////////

function Update(float DeltaTime, bool bPosed) {
	local float Target;

	if (!Outer.IsLocalPlayerController()) {
		return;
	}

	Target = (bPosed && CanPose()) ? 1.0 : 0.0;
	if (Blend == Target) {
		return;
	}
	if (ArmsMesh == none) {
		RememberArms();
	}

	if (Blend < Target) {
		Blend = FMin(Blend + (DeltaTime / BlendTime), Target);
	} else {
		Blend = FMax(Blend - (DeltaTime / BlendTime), Target);
	}

	if (Blend == 0.0) {
		PutBack();
	} else {
		PoseArms(class'SlideMove'.static.SmoothStep(Blend));
	}
	WillowPlayerPawn(Outer.Pawn).Arms.ForceUpdate(true);
}

function PutBack() {
	if (ArmsMesh != none) {
		PlaceMesh(ArmsMesh, OriginalOrigin, OriginalRotation);
		ArmsMesh = none;
		Blend = 0.0;
	}
}

////////////////////////////////////////////////////////////////////////////////
// | HELPERS |
////////////////////////////////////////////////////////////////////////////////

function bool CanPose() {
	local int HeldPose;

	HeldPose = FindHeldPose();
	return bAllowed
	  && HeldPose != INDEX_NONE
	  && (ArmsMesh == none || HeldPose == CurrentPose)
	  && WillowWeapon(Outer.Pawn.Weapon).ZoomState == ZST_NotZoomed;
}

function int FindHeldPose() {
	local WillowWeapon HeldWeapon;
	local string HeldHands;
	local int Index;

	HeldWeapon = WillowWeapon(Outer.Pawn.Weapon);
	if (HeldWeapon == none) {
		return INDEX_NONE;
	}

	HeldHands = string(HeldWeapon.DefinitionData.WeaponTypeDefinition.FirstPersonAnimSet.Name);
	for (Index = 0; Index < Poses.Length; Index++) {
		if (InStr(HeldHands, Poses[Index].Hands) != INDEX_NONE) {
			return Index;
		}
	}
	return INDEX_NONE;
}

function RememberArms() {
	local GearboxSkeletalMeshComponent Arms;
	local WeaponTypeDefinition HeldType;

	Arms = WillowPlayerPawn(Outer.Pawn).Arms;
	ArmsMesh = Arms.SkeletalMesh;
	CurrentPose = FindHeldPose();
	OriginalOrigin = ArmsMesh.Origin;
	OriginalRotation = ArmsMesh.RotOrigin;

	HeldType = WillowWeapon(Outer.Pawn.Weapon).DefinitionData.WeaponTypeDefinition;
	Arms.GetSocketWorldLocationAndRotation(
		HeldType.AttachmentData.FirstPersonAttachmentSocket,
		HandLocation
	);
	HandLocation = (HandLocation - Arms.Translation) << Arms.Rotation;
}

function PoseArms(float Amount) {
	local HandsPose Hold;
	local Vector Shift;
	local Rotator Tilt;
	local Vector X;
	local Vector Y;
	local Vector Z;
	local Rotator PosedRotation;
	local Vector PosedLocation;

	Hold = Poses[CurrentPose];
	Shift.X = Hold.Forward * Amount;
	Shift.Y = Hold.Right * Amount;
	Shift.Z = Hold.Up * Amount;
	Tilt.Pitch = int(Hold.Pitch * Amount * UNREAL_UNITS_PER_DEGREE);
	Tilt.Yaw = int(Hold.Yaw * Amount * UNREAL_UNITS_PER_DEGREE);
	Tilt.Roll = int(Hold.Roll * Amount * UNREAL_UNITS_PER_DEGREE);

	GetAxes(OriginalRotation, X, Y, Z);
	PosedRotation = OrthoRotation(X >> Tilt, Y >> Tilt, Z >> Tilt);
	PosedLocation = ((OriginalOrigin >> OriginalRotation) - HandLocation) >> Tilt;
	PosedLocation += HandLocation + Shift;
	PlaceMesh(ArmsMesh, PosedLocation << PosedRotation, PosedRotation);
}

function PlaceMesh(SkeletalMesh Mesh, Vector NewOrigin, Rotator NewRotation) {
	// implemented on python side since const is compiler enforced
	// Mesh.Origin = NewOrigin;
	// Mesh.RotOrigin = NewRotation;
}

////////////////////////////////////////////////////////////////////////////////
// | DEFAULTS |
////////////////////////////////////////////////////////////////////////////////

defaultproperties
{
	bAllowed=true
	BlendTime=0.2
	Poses(0)=(Hands="repeater_pistol",Forward=5.0,Right=-1.0,Up=-2.0,Pitch=0.0,Yaw=-1.0,Roll=4.0)
	Poses(1)=(Hands="revolver_pistol",Forward=5.0,Right=-1.0,Up=-2.0,Pitch=0.0,Yaw=-1.0,Roll=4.0)
	Poses(2)=(Hands="patrol_smg",Forward=6.0,Right=-2.0,Up=-3.0,Pitch=1.0,Yaw=0.0,Roll=5.0)
	Poses(3)=(Hands="combat_shotgun",Forward=3.0,Right=-2.0,Up=-3.0,Pitch=0.0,Yaw=1.0,Roll=6.0)
	Poses(4)=(Hands="combat_rifle",Forward=-2.5,Right=-1.5,Up=-2.0,Pitch=0.0,Yaw=0.0,Roll=3.0)
	Poses(5)=(Hands="sniper_rifle",Forward=-3.5,Right=-0.5,Up=-2.0,Pitch=-1.0,Yaw=0.0,Roll=3.0)
	Poses(6)=(Hands="rocket_launcher",Forward=9.0,Right=-15.0,Up=-5.0,Pitch=1.0,Yaw=0.0,Roll=12.0)
}
