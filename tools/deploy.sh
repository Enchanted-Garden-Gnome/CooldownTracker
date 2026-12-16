#!/usr/bin/env bash
# Installs Cooldown Tracker into the game's UE4SS Mods folder (replaces the installed copy).
# CRAB_WIN64: the game's Binaries/Win64 folder (default: Steam's standard install path).
set -euo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
MODS="${CRAB_WIN64:-/c/Program Files (x86)/Steam/steamapps/common/Crab Champions/CrabChampions/Binaries/Win64}/ue4ss/Mods"
[ -d "$MODS" ] || { echo "game Mods folder not found: $MODS" >&2; exit 1; }
rm -rf "$MODS/CooldownTracker"
cp -r "$REPO/CooldownTracker" "$MODS/CooldownTracker"
echo "installed to $MODS/CooldownTracker"
