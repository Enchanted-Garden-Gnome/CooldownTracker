# ⚠️ WARNING: THIS PROJECT WAS VIBE CODED ⚠️

> **This mod was built almost entirely by an AI coding assistant, directed by a human.** It has
> automated tests and has been checked in the real game, but nobody has reviewed every line by
> hand. Expect rough edges, and report what breaks: on GitHub or to `@gnome` on the Crab Champions
> Discord.

---

# Cooldown Tracker

A Crab Champions mod that shows how long is left on your perks and mods with a cooldown. The game
has these cooldowns but never shows them.

An item on cooldown gets an icon above your health bar. The icon is shaded, the shade
clears from the bottom up, and the number is the seconds left. The icon disappears when the item is
ready (set `ShowReady = true` to keep it on screen).

**Items it shows** (when you have them):

- Perks: Fire, Ice, Lightning and Poison Aura
- Weapon mods: Fire, Ice, Lightning and Poison Storm; Fire, Ice, Lightning, Poison and Spike Strike;
  Reload Arc; Sonic Boom
- Ability mods: Crystal Barrage, Ultra Mushroom

It reads the game's own cooldown list, so items added in a game update should show up by themselves.

**Not shown:** Potent Claws, because it has a separate cooldown for every enemy.

Tested in single-player on early access v2470. In multiplayer it only shows your own items; as a
guest it's untested.

## Install

1. Install [UE4SS 4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases) into the game's
   `CrabChampions/Binaries/Win64` folder.
2. Download `CooldownTracker-<version>.zip` from the
   [latest release](https://github.com/Enchanted-Garden-Gnome/CooldownTracker/releases/latest), unzip
   it, and copy its `CooldownTracker` folder into `Binaries/Win64/ue4ss/Mods/`.

To uninstall, delete that folder.

## Settings

In `CooldownTracker/Scripts/config.lua`: the corner, distance from the edges, icon size, icons per
row, names on or off, and whether items that are ready are shown. Restart the game after a change.

## Development

- `python tests/run.py`: quick tests of the countdown and layout (needs `pip install -r requirements-dev.txt`).
- `tools/deploy.sh`: installs the mod from this folder into the game.
- `tools/game_test.sh [headless]`: plays the lobby and island 1 in the real game with a test mod,
  checks the predicted ready times, takes screenshots, and puts your saves and settings back.

How the countdown works is explained in `CooldownTracker/Scripts/clock.lua`.

**Releases are automatic.** Every push to `main` runs the tests. If `CooldownTracker/Scripts/version.lua`
has a version that isn't released yet, the zip is built and published too. To release: bump that
version, add a `## <version>` section to `CHANGELOG.md`, and push.
