from __future__ import annotations

from typing import TYPE_CHECKING, cast
from pathlib import Path
from tempfile import gettempdir

from mods_base import ObjectFlags, build_mod, get_pc, open_in_mod_dir
from unrealsdk import find_all, find_class, find_object, load_package

if TYPE_CHECKING:
    from BL1.WillowGame import WillowGameInfo, WillowPlayerController

    class MovementPlayerController(WillowPlayerController):
        def SetEnabled(self, bEnable: bool) -> None: ...


PACKAGE = "MovementOverhaul"
CONTROLLER = "MovementPlayerController"


def is_package_loaded() -> bool:
    try:
        _ = find_object("Package", PACKAGE)
    except ValueError:
        return False
    return True


def extract_package_from_sdkmod() -> Path:
    extracted = Path(gettempdir()) / f"{PACKAGE}.u"
    with open_in_mod_dir(Path(__file__).parent / extracted.name, binary=True) as packaged:
        _ = extracted.write_bytes(packaged.read())
    return extracted


def set_controller_class_for_next_map(name: str) -> None:
    cls = find_class(name)
    for game_info in ("WillowGame.WillowGameInfo", "WillowGame.WillowCoopGameInfo"):
        defaults = cast("WillowGameInfo", find_class(game_info).ClassDefaultObject)
        defaults.PlayerControllerClass = cls


def set_live_controller_enabled(enabled: bool) -> None:
    pc = get_pc(possibly_loading=True)
    if pc is not None and pc.Class.Name == CONTROLLER:
        cast("MovementPlayerController", pc).SetEnabled(enabled)


def on_enable() -> None:
    if not is_package_loaded():
        package = load_package(extract_package_from_sdkmod().as_posix())
        for cls in find_all("Class"):
            if cls.Outer == package:
                cls.ObjectFlags |= ObjectFlags.KEEP_ALIVE

    set_controller_class_for_next_map(f"{PACKAGE}.{CONTROLLER}")
    set_live_controller_enabled(True)


def on_disable() -> None:
    set_controller_class_for_next_map("WillowGame.WillowPlayerController")
    set_live_controller_enabled(False)


mod = build_mod(on_enable=on_enable, on_disable=on_disable)
