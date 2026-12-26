from __future__ import annotations

from mods_base import BoolOption, NestedOption, SpinnerOption
from unrealsdk import find_all

type Values = dict[str, float | bool]

ALLOWED: dict[str | bool, Values] = {True: {"bAllowed": True}, False: {"bAllowed": False}}

TUNING: dict[str, tuple[str, dict[str | bool, Values]]] = {
    "Sliding": ("SlideMove", ALLOWED),
    "Slide Speed": (
        "SlideMove",
        {
            "Slow": {"BurstSpeed": 600.0, "MaxSpeed": 900.0},
            "Normal": {"BurstSpeed": 750.0, "MaxSpeed": 1100.0},
            "Fast": {"BurstSpeed": 900.0, "MaxSpeed": 1300.0},
            "Very Fast": {"BurstSpeed": 1050.0, "MaxSpeed": 1500.0},
        },
    ),
    "Slide Length": (
        "SlideMove",
        {
            "Short": {"HoldTime": 0.25, "FadeTime": 0.3},
            "Normal": {"HoldTime": 0.5, "FadeTime": 0.4},
            "Long": {"HoldTime": 0.9, "FadeTime": 0.5},
        },
    ),
    "Tilt Weapon While Sliding": ("WeaponPose", ALLOWED),
    "Mantling": ("MantleMove", ALLOWED),
    "Mantle Height": (
        "MantleMove",
        {
            "Low": {"RisingReach": 100.0, "FallingReach": 150.0},
            "Normal": {"RisingReach": 130.0, "FallingReach": 190.0},
            "High": {"RisingReach": 170.0, "FallingReach": 240.0},
            "Very High": {"RisingReach": 210.0, "FallingReach": 290.0},
        },
    ),
    "Mantle Speed": (
        "MantleMove",
        {
            "Slow": {"ClimbSpeed": 300.0},
            "Normal": {"ClimbSpeed": 450.0},
            "Fast": {"ClimbSpeed": 650.0},
            "Very Fast": {"ClimbSpeed": 900.0},
        },
    ),
    "Bunny Hopping": ("BunnyHop", ALLOWED),
    "Jump Timing": (
        "BunnyHop",
        {
            "Easy": {"TimingWindow": 5 / 60},
            "Normal": {"TimingWindow": 3 / 60},
            "Hard": {"TimingWindow": 1 / 60},
        },
    ),
    "Auto Jump": ("AutoJump", ALLOWED),
    "Source Style Strafing": ("AirStrafe", ALLOWED),
    "Strafe Minimum Speed": (
        "AirStrafe",
        {
            "None": {"LeastSpeed": 0.0},
            "Low": {"LeastSpeed": 700.0},
            "Normal": {"LeastSpeed": 900.0},
            "High": {"LeastSpeed": 1050.0},
        },
    ),
    "Strafe Speed Gain": (
        "AirStrafe",
        {
            "Off": {"GainLimit": 0.0},
            "Low": {"GainLimit": 1000.0},
            "Normal": {"GainLimit": 1250.0},
            "High": {"GainLimit": 1500.0},
            "Very High": {"GainLimit": 3500.0},
        },
    ),
}


def apply_option(option: BoolOption | SpinnerOption, choice: str | bool) -> None:
    move, values_by_choice = TUNING[option.identifier]
    for live_or_default in find_all(f"MovementOverhaul.{move}"):
        for name, value in values_by_choice[choice].items():
            setattr(live_or_default, name, value)


def apply_all_options() -> None:
    for option in SLIDING + MANTLING + JUMPING:
        apply_option(option, option.value)


SLIDING: tuple[BoolOption | SpinnerOption, ...] = (
    BoolOption("Sliding", True, on_change_while_enabled=apply_option),
    SpinnerOption(
        "Slide Speed",
        "Normal",
        ["Slow", "Normal", "Fast", "Very Fast"],
        on_change_while_enabled=apply_option,
    ),
    SpinnerOption(
        "Slide Length",
        "Normal",
        ["Short", "Normal", "Long"],
        on_change_while_enabled=apply_option,
    ),
    BoolOption("Tilt Weapon While Sliding", True, on_change_while_enabled=apply_option),
)

MANTLING: tuple[BoolOption | SpinnerOption, ...] = (
    BoolOption("Mantling", True, on_change_while_enabled=apply_option),
    SpinnerOption(
        "Mantle Height",
        "Normal",
        ["Low", "Normal", "High", "Very High"],
        on_change_while_enabled=apply_option,
    ),
    SpinnerOption(
        "Mantle Speed",
        "Normal",
        ["Slow", "Normal", "Fast", "Very Fast"],
        on_change_while_enabled=apply_option,
    ),
)

JUMPING: tuple[BoolOption | SpinnerOption, ...] = (
    BoolOption("Bunny Hopping", True, on_change_while_enabled=apply_option),
    SpinnerOption(
        "Jump Timing",
        "Normal",
        ["Easy", "Normal", "Hard"],
        on_change_while_enabled=apply_option,
    ),
    BoolOption("Auto Jump", False, on_change_while_enabled=apply_option),
    BoolOption("Source Style Strafing", False, on_change_while_enabled=apply_option),
    SpinnerOption(
        "Strafe Minimum Speed",
        "Normal",
        ["None", "Low", "Normal", "High"],
        description="The speed you need before Source Style Strafing takes effect",
        on_change_while_enabled=apply_option,
    ),
    SpinnerOption(
        "Strafe Speed Gain",
        "Normal",
        ["Off", "Low", "Normal", "High", "Very High"],
        on_change_while_enabled=apply_option,
    ),
)

OPTIONS = (
    NestedOption("Sliding Settings", SLIDING),
    NestedOption("Mantle Settings", MANTLING),
    NestedOption("Jump Settings", JUMPING),
)
