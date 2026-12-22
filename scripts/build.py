import re
import shutil
import subprocess
import sys
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = tomllib.loads((ROOT / "project.local.toml").read_text(encoding="utf-8"))

PACKAGE: str = CONFIG["unrealscript"]["package"]
SOURCES = ROOT / CONFIG["unrealscript"]["sources"]
MOD = ROOT / CONFIG["python"]["mod"]
BINARIES = Path(CONFIG["config"]["binaries"])
MY_GAMES = Path(CONFIG["config"]["my_games"])

EDITOR_INI = MY_GAMES / "Config" / "WillowEditor.ini"
LOG = MY_GAMES / "Logs" / "UCC.log"
OUTPUT = MY_GAMES / "Script" / f"{PACKAGE}.u"
MOD_PACKAGES = re.compile(rb"^\[ModPackages\].*?(?=^\[|\Z)", re.S | re.M)


def swap_mod_packages(section: bytes) -> bytes:
    ini = EDITOR_INI.read_bytes()
    previous = MOD_PACKAGES.findall(ini)[0]
    _ = EDITOR_INI.write_bytes(ini.replace(previous, section))
    return previous


def run_make() -> None:
    OUTPUT.parent.mkdir(exist_ok=True)
    OUTPUT.unlink(missing_ok=True)
    LOG.unlink(missing_ok=True)

    section = (
        "[ModPackages]",
        f"ModPackagesInPath={SOURCES}",
        r"ModOutputDir=..\WillowGame\Script",
        f"ModPackages={PACKAGE}",
        "\r\n",
    )
    previous = swap_mod_packages("\r\n".join(section).encode())
    try:
        _ = subprocess.run(
            (
                BINARIES / "Borderlands.exe.unpacked.exe",
                "make",
                "-NoPause",
                "-ForceLogFlush",
                "-NoCompress",
                "-Debug",
                "-Unattended",
                "-NoMovies",
                "-Windowed",
            ),
            cwd=BINARIES,
        )
    finally:
        _ = swap_mod_packages(previous)


def print_log() -> None:
    if not LOG.exists():
        print("make wrote no log: it regenerated WillowEditor.ini, so build again")
        return
    for line in LOG.read_text(encoding="utf-8", errors="replace").splitlines():
        if PACKAGE in line or "Error" in line:
            print(line)


def main() -> int:
    run_make()
    print_log()
    if not OUTPUT.exists():
        print("build failed")
        return 1

    built = shutil.move(OUTPUT, MOD / OUTPUT.name)
    print(f"built {built}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
