"""Builds the release zip and its release notes.

    python tools/package.py

Writes dist/CooldownTracker-<version>.zip and dist/release-notes.md, and prints `version=<version>`
(the GitHub workflow reads it). The version comes from CooldownTracker/Scripts/version.lua, the
notes from that version's section of CHANGELOG.md.
"""
import pathlib
import re
import sys
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
MOD = ROOT / "CooldownTracker"
DIST = ROOT / "dist"


def read_version() -> str:
    text = (MOD / "Scripts" / "version.lua").read_text(encoding="utf-8")
    match = re.search(r'return\s+"(\d+\.\d+\.\d+)"', text)
    if not match:
        sys.exit('version.lua must contain: return "X.Y.Z"')
    return match.group(1)


def release_notes(version: str) -> str:
    changelog = (ROOT / "CHANGELOG.md").read_text(encoding="utf-8")
    match = re.search(rf"^## {re.escape(version)}\b.*?$(.*?)(?=^## |\Z)", changelog, re.M | re.S)
    if not match:
        sys.exit(f"CHANGELOG.md has no '## {version}' section - add one before releasing")
    install = ("**Install:** needs UE4SS 4.0.0. Unzip, then copy the `CooldownTracker` folder into "
               "`Crab Champions/CrabChampions/Binaries/Win64/ue4ss/Mods/`.")
    return f"{match.group(1).strip()}\n\n{install}\n"


def main() -> None:
    version = read_version()
    notes = release_notes(version)
    DIST.mkdir(exist_ok=True)
    with zipfile.ZipFile(DIST / f"CooldownTracker-{version}.zip", "w", zipfile.ZIP_DEFLATED) as zf:
        for path in sorted(p for p in MOD.rglob("*") if p.is_file()):
            zf.write(path, path.relative_to(ROOT).as_posix())
        for name in ("README.md", "CHANGELOG.md"):
            zf.write(ROOT / name, name)
    (DIST / "release-notes.md").write_text(notes, encoding="utf-8")
    print(f"version={version}")


if __name__ == "__main__":
    main()
