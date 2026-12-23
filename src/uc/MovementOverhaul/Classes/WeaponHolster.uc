class WeaponHolster extends Object
	within MovementPlayerController;

////////////////////////////////////////////////////////////////////////////////
// | SETTINGS |
////////////////////////////////////////////////////////////////////////////////

var float LongestLowerTime;
var float RaiseTime;
var WillowWeapon Lowered;

////////////////////////////////////////////////////////////////////////////////
// | PUBLIC API |
////////////////////////////////////////////////////////////////////////////////

function Lower() {
	Lowered = WillowWeapon(Outer.Pawn.Weapon);
	if (!CanLower()) {
		Lowered = none;
		return;
	}

	Lowered.GotoState('WeaponBusy');
	Lowered.ForceUnzoom();
	Lowered.StopReloading(false);
	PlayLowering();
}

function Raise() {
	if (Lowered != none && Lowered.IsInState('WeaponBusy')) {
		Lowered.StopAnimation(WEAPON_ANIM_Arm, RaiseTime);
		Lowered.FinishedWeaponAction();
		if (Lowered.NeedToReload()) {
			Lowered.BeginReload(0);
		}
	}
	Lowered = none;
}

////////////////////////////////////////////////////////////////////////////////
// | HELPERS |
////////////////////////////////////////////////////////////////////////////////

function bool CanLower() {
	return Lowered != none
	  && (Lowered.IsInState('Active')
	    || Lowered.IsInState('WeaponFiring')
	    || Lowered.IsInState('WeaponReloading'));
}

function PlayLowering() {
	local WeaponTypeDefinition HeldType;

	HeldType = Lowered.DefinitionData.WeaponTypeDefinition;
	Lowered.PlayAnimation(
		WEAPON_ANIM_Arm,
		Lowered.SelectAnimation(HeldType.PutDownAnimations),
		FMin(Lowered.PutDownTime, LongestLowerTime)
	);
	Lowered.GetWeaponAnimNodeSlot(WEAPON_ANIM_Arm).StopCustomAnimationOnLastFrame();
}

////////////////////////////////////////////////////////////////////////////////
// | DEFAULTS |
////////////////////////////////////////////////////////////////////////////////

defaultproperties
{
	LongestLowerTime=0.2
	RaiseTime=0.25
}
