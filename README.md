# RUNEBORN

A dark, charming 2D top-down hack-and-slash roguelite for the **TrimUI Smart Pro S** (PortMaster, Linux/aarch64).
Written in Lua for the LÖVE 11.5 runtime that PortMaster already ships.

> **Honesty note:** this build has been developed and tested on a desktop Linux machine with LÖVE 11.5
> (software OpenGL, headless, driven by a bot and screenshot inspection). It has **not** been run on a real
> TrimUI Smart Pro S. See *Hardware status* below.

## Features

* 10 evolving forms (the "classes"): you begin as a mortal **Prophet** and ascend through Angel, Archangel, Principality, Power,
  Virtue, Dominion, Thrones, Cherubim and Seraphim. Each form is unlocked with XP *and* a gameplay trial (a guardian kill or
  victories), changes the hero's look (new wings, halo, armour, wheels of fire), grants a passive, a signature ultimate and three
  learnable skills. See `docs/FORMS.md`.
* 7 weapon classes (sword, greatsword, daggers, axe, spear, scythe, arcane staff), each with its own combo, charge attack,
  special, dodge profile and enhancement paths.
* 12 runic ultimates with ritual casting sequences (rotating glyph circles, runes lighting in sequence, converging energy,
  screen darkening / slow-motion) and distinct gameplay: Arcane Cataclysm, Astral Judgment, Void Singularity, Runic Inferno,
  Frost Dominion, Celestial Spear, Blood Moon, Stormcaller, Phantom Legion, Time Fracture, Worldbreaker, Eclipse.
* 8 elemental runes with ranks and 8 rare combinations; boons, relics, shops, shrines, treasure vaults.
* Procedural loot: 8 equipment slots, 6 rarities, 12 affixes, 5 equipment sets, 17 unique legendary/mythic items,
  blacksmith enhancement.
* 5 regions (Forgotten Grove, Hollow Cathedral, Ashen Depths, Frozen Reliquary, Abyssal Sanctum), 26 enemy types plus elites,
  and 5 scripted multi-phase bosses.
* Branching dungeon map, walkable hub with training dummies, permanent upgrade shrine, rune altar, ultimate sanctum.
* Pixel-art look (assets are generated at low resolution and drawn with nearest-neighbour scaling), fully controller driven.

## Controls (default)

| Button | In dungeon | In menus |
|---|---|---|
| D-pad / Left stick | Move | Navigate |
| A | Attack (hold to charge) | Confirm |
| B | Dodge | Back |
| X | Weapon special | Context action (unequip / salvage / upgrade) |
| Y | Ultimate (when the meter is full) | |
| L1 | Quick potion | Previous tab |
| R1 | Interact | Next tab |
| START | Pause | |
| SELECT | Equipment screen (also on the map) | |
| SELECT + START (hold) | Quit game | |

All gameplay buttons can be remapped in **Settings → Remap Controls**. Menu confirm/back follow A/B; if the face buttons are
swapped on your firmware (SDL reports Nintendo-style layouts differently between CFWs), turn on **Settings → Swap A/B in menus**
and remap the in-game actions.

## Installation (PortMaster, TrimUI Smart Pro S)

1. Install [PortMaster](https://portmaster.games) on the device.
2. Copy `runeborn.zip` to `/mnt/SDCARD/Roms/PORTS/` (or your CFW's ports folder) and unzip it there. You should end up with
   `Runeborn.sh` and a `runeborn/` folder next to it.
3. Restart the front end, open the **Ports** list and launch **Runeborn**.
4. On first launch PortMaster downloads the `love_11.5` runtime if it is missing (needs a network connection once).

Saves and settings are written under `runeborn/conf/love/runeborn/` (`save.dat`, `settings.dat`, with `.bak` copies; LÖVE
places its save directory below `$XDG_DATA_HOME/love/<identity>`). Deleting that folder resets the game.

## Running from source (desktop)

```bash
love .          # needs LÖVE 11.5; keyboard fallback: arrows/WASD, J/K/U/I, Q/E, Enter, Esc, Tab
```

Build the PortMaster package yourself:

```bash
tools/package.sh      # writes dist/runeborn.love and dist/runeborn.zip
tools/check.sh        # syntax-checks all Lua files
```

Regenerate art/audio (optional; requires Python 3 with Pillow and numpy, and ffmpeg for music):

```bash
python3 tools/art/build_art.py
python3 tools/audio/gen_audio.py
```

## Hardware status

| Item | Status |
|---|---|
| Runs under LÖVE 11.5 on desktop Linux (software GL) | Tested |
| Syntax check, scripted bot runs of every class, weapon, region, boss and ultimate | Tested |
| Stress scene (36 enemies + ultimate casts), desktop CPU with software GL | ~13 ms avg frame, ~0.3 ms Lua update, ~150 draw calls (not representative of the handheld) |
| PortMaster launcher modelled on existing LÖVE ports | **Not tested on a device** |
| Performance on the device's own SoC/GPU | **Not measured** (the stress figure above is a desktop CPU with software GL and does not predict the handheld) |
| Controller mapping on real TrimUI firmware | **Not tested** (remap screen provided) |
| Music and sound by ear | **Not listened to** (procedurally synthesised; verified only to load and play) |

See `docs/ARCHITECTURE.md`, `docs/FEATURES.md` and `docs/DEVLOG.md` for details and known gaps.

## Credits and licences

* Game code, art, sound and music: generated for this project (procedural pipelines in `tools/`).
* Fonts: Cinzel Decorative, MedievalSharp, Almendra (SIL Open Font License; texts in `assets/fonts/`).
* Engine: LÖVE 11.5 (zlib licence), provided by PortMaster.
