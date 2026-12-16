#!/usr/bin/env bash
# Tests the mod in the real game: installs it with the test mod from tools/GameTest, lets that play
# the lobby and island 1, takes screenshots into .screenshots/, then puts everything back
# (saves, settings, Crab Trials records, and the mod that was installed before, if any).
#   tools/game_test.sh [headless]     headless: no window, no screenshots
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export CRAB_WIN64="${CRAB_WIN64:-/c/Program Files (x86)/Steam/steamapps/common/Crab Champions/CrabChampions/Binaries/Win64}"
MODS="$CRAB_WIN64/ue4ss/Mods"; LOGFILE="$CRAB_WIN64/ue4ss/UE4SS.log"
SAVED="$LOCALAPPDATA/CrabChampions/Saved"; INI="$SAVED/Config/WindowsNoEditor"
OUT="$ROOT/.screenshots"; B="$OUT/backup_$(date +%Y%m%d_%H%M%S)"
tasklist | grep -qi CrabChampions && { echo "the game is running - not touching it" >&2; exit 2; }
mkdir -p "$B"
cp -a "$SAVED/SaveGames" "$B/SaveGames" && cp -a "$INI" "$B/ini" || { echo "backup failed" >&2; exit 1; }
[ -d "$MODS/CrabTrials/data" ] && cp -a "$MODS/CrabTrials/data" "$B/trials"
[ -d "$MODS/CooldownTracker" ] && cp -a "$MODS/CooldownTracker" "$B/tracker"

restore() {
  taskkill //IM CrabChampions-Win64-Shipping.exe //F >/dev/null 2>&1
  taskkill //IM CrashReportClient.exe //F >/dev/null 2>&1
  sleep 3
  rm -rf "$MODS/CooldownGameTest" "$MODS/CooldownTracker"
  [ -d "$B/tracker" ] && cp -a "$B/tracker" "$MODS/CooldownTracker"
  rm -rf "$SAVED/SaveGames" && cp -a "$B/SaveGames" "$SAVED/SaveGames"
  cp -a "$B/ini/." "$INI/"
  [ -d "$B/trials" ] && { rm -rf "$MODS/CrabTrials/data"; cp -a "$B/trials" "$MODS/CrabTrials/data"; }
  diff -rq "$SAVED/SaveGames" "$B/SaveGames" && echo "saves and settings restored, test mod removed"
}
trap restore EXIT

"$ROOT/tools/deploy.sh"
cp -r "$ROOT/tools/GameTest" "$MODS/CooldownGameTest"; : > "$MODS/CooldownGameTest/enabled.txt"
: > "$LOGFILE"
ARGS=(); [ "${1:-}" = headless ] && ARGS=(-nullrhi -nosound -unattended)
( cd "$CRAB_WIN64" && SteamAppId=774801 SteamGameId=774801 ./CrabChampions-Win64-Shipping.exe "${ARGS[@]}" >/dev/null 2>&1 & )

shots=0; result=timeout
for _ in $(seq 1 600); do
  sleep 0.3
  n=$(grep -ac "\[CooldownGameTest\] SHOT" "$LOGFILE")
  if [ "$n" -gt "$shots" ]; then
    shots=$n
    if [ "${1:-}" != headless ]; then
      name=$(grep -a "\[CooldownGameTest\] SHOT" "$LOGFILE" | tail -1 | tr -d '\r' | awk '{print $NF}')
      powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$ROOT/tools/capture_window.ps1")" -Out "$(cygpath -w "$OUT/$name.png")"
    fi
  fi
  grep -aq "\[CooldownGameTest\] DONE" "$LOGFILE" && { result=finished; break; }
done
echo "result: $result"
grep -a "Cooldown\|Error" "$LOGFILE" | tail -40
[ "$result" = finished ] && ! grep -aq "\[CooldownGameTest\] FAIL\|\[CooldownTracker\] error" "$LOGFILE"
