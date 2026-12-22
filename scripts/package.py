import tomllib
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = tomllib.loads((ROOT / "project.local.toml").read_text(encoding="utf-8"))

MOD = ROOT / CONFIG["python"]["mod"]
ARCHIVE = ROOT / "packaged" / f"{MOD.name}.sdkmod"


def main() -> None:
    with zipfile.ZipFile(ARCHIVE, "w", zipfile.ZIP_DEFLATED) as zf:
        for path in sorted(MOD.rglob("*")):
            rel = path.relative_to(MOD.parent)
            if path.is_file() and not any(p.startswith((".", "__pycache__")) for p in rel.parts):
                zf.write(path, rel.as_posix())

    print(f"wrote {ARCHIVE}")


if __name__ == "__main__":
    main()
