# RUNEBORN architecture

## Engine choice

**LÖVE 11.5 (LuaJIT)** was chosen over Godot 4.

* PortMaster ships a `love_11.5` runtime for aarch64 handhelds (see `port/Runeborn.sh`, modelled on existing LÖVE ports), so the
  game ships as a single ~4.7 MB `.love` archive and needs no native binaries from us. Lua is architecture-independent, so
  nothing in the game is tied to x86.
* Godot was not available in the build environment and a Godot 4 export for the TrimUI's GLES driver would have
  been unverifiable here. LÖVE 11.5 renders with plain OpenGL ES 2-compatible calls (sprite batches, canvases).
* Desktop success does not prove TrimUI compatibility. The risk areas are called out in `README.md` ("Hardware status").

## Layout

```
main.lua            window/canvas pipeline, state registration, test-harness hook
conf.lua            LÖVE config (unused modules disabled: physics, video, touch, mouse, thread)
src/core/           engine services: util, assets (atlas), audio, input, fx, save, state stack
src/data/           pure data: weapons, classes, ultimates, runes, enemies/bosses/regions, items, boons, rooms
src/game/           gameplay: world, player, enemy, boss, combat, skills, ultimates, effects, stats, loot, run, dungeon, scene
src/states/         screens: title, hub, room, map, choice, shop, summary, pause, settings, gear, altar, upgrades, select, lore, regions
src/ui/             ui.lua (panels, lists, prompts) and hud.lua
src/gen/            GENERATED atlas/rig tables (tools/art/build_art.py)
src/test/           headless bot/smoke harness (not shipped in the .love)
assets/             gfx atlases, sfx (wav), music (ogg), fonts
tools/art/          procedural pixel-art generator (Pillow + numpy)
tools/audio/        procedural SFX/music synthesis (numpy, ffmpeg for ogg)
tools/check.sh      syntax-check all Lua through LÖVE's loader
tools/package.sh    builds dist/runeborn.love and the PortMaster zip
port/               PortMaster launcher, port.json, gptk
```

Rule of thumb: **data → game → states → ui**. `src/data` has no logic, `src/game` has no drawing of menus, `src/ui` never
mutates gameplay state.

## Rendering

1. Every state draws into a logical 1280×720 `screen` canvas which `main.lua` letterboxes into the real window.
2. The world (floor, props, entities, effects) is drawn into a 640×360 **nearest-filtered** canvas with `scale(0.5)` and
   upscaled 2×. Pixel-art sprites are drawn 1 atlas pixel = 1 canvas pixel (raw entries, no resampling); older generated art is halved + posterised.
   This is what gives the chunky pixel-art look.
3. HUD, menus, text and damage numbers are drawn at full logical resolution over the top.
4. Floors are pre-rendered once per room (`World:buildFloor`).
   Lighting: `Scene:drawLight` builds a 640×360 light map (per-region ambient + additive glows from the hero, stations, lava/braziers,
   projectiles, enemies, bosses) and multiplies it over the world canvas; spell effects/particles (`World:drawTop`) are drawn after it.
   Art: `tools/art/pixel_hero.py`, `pixel_demons.py`, `pixel_env.py`, `pixel_weapons.py` draw raw pixel sprites (no resampling); `build_art.py`
   shrinks characters to 70% (`SPRITE_SCALE`) and dithers FX alpha.
5. Particle counts are capped by the Particle Detail setting; effect objects are pooled by simple list compaction.

## Data-driven content

* `weapons.lua` – combo steps (duration, hit time, arc/range/multiplier, knockback, hit-stop, shake, stagger, armour break), charge
  attack, special, dodge profile, enhancement paths.
* `ults.lua` / `src/game/ultimates.lua` – metadata (name, palette, unlock) and one release function per ultimate, driven by
  `Ult.runeCircle` (the shared ritual visual: layered rotating glyph rings, runes lit in sequence, converging particles).
* `runes.lua`, `items.lua`, `boons.lua`, `enemies.lua` (enemies, elites, regions, bosses), `rooms.lua` (handcrafted 18×9 layouts: `R.combat` originals, `R.extra` generic and `R.region` per-region packs authored/validated by `tools/level/gen_rooms.py`; glyphs `. # o P h x`, where `x` is a solid wall block). `D.VARIANTS` (dungeon.lua) selects combat-room variants; `D.layoutFor` picks and mirrors layouts. Music/SFX come from `tools/audio/gen_hell_music.py` and `gen_hell_sfx.py` (driven by `gen_audio.py`).
* Item stats, affixes, sets and uniques are tables; `effects.lua` maps flags (`rune_*`, `aff_*`, `u_*`, `set_*`, boon flags)
  to event handlers.

## Combat model

* `Player:update` is a small state machine (idle/walk/attack/special/charge/dodge/cast/dead) with input buffering.
* `Combat.hit` is the single damage pipeline: shield facing, multipliers, crit, armour, poise/stagger, knockback, lifesteal,
  hit-stop/shake proportional to the hit, and the `modDamage` / `onHit` hook points.
* Zones (circle, cone, line, ring) implement telegraphed enemy attacks and area/DoT effects for both teams.
* `P:fire(event, ctx)` dispatches to handlers collected by `Effects.build(stats)`, so runes, affixes, uniques, set bonuses
  and boons all plug into the same events (`onHit`, `onKill`, `onDodge`, `onCrit`, `onTick`, `onUltimate` …).
* `Stats.compute(run)` aggregates class, meta upgrades, gear (with enhancement), sets, boons, relics and runes.

## Enemies and bosses

* `Enemy` implements AI archetypes (melee, fast, ranged, shield, exploder, summoner, heavy, flyer, caster, dummy) with
  telegraph zones; elites are modifier overlays.
* `Boss` runs a coroutine-scripted attack loop (`Boss:wait` yields); each boss has an attack table with per-phase
  availability. Phase transitions (66 % / 33 %) cancel enemy projectiles, grant a brief invulnerable roar, and the last
  phase enrages.

## Run structure

`dungeon.lua` generates a 7-layer branching map (combat/elite/shop/heal/treasure, boss at the end) and a wave director
(budget based). `states/room.lua` assembles a room from a handcrafted layout, runs the waves, spawns rewards, opens the
exit. Difficulty scales through `Run:diff()` (health and damage per depth); loot `ilvl` follows depth.

## Persistence

`save.lua` serialises plain Lua tables with `util.serialize` to `save.dat` and `settings.dat` (previous version kept as
`.bak`, writes go through a `.tmp` file). The launcher points `XDG_DATA_HOME` at `runeborn/conf`, so LÖVE writes to `runeborn/conf/love/runeborn/`.

## Testing

`RUNEBORN_TEST=smoke RB_SCENARIO=<name> love .` runs `src/test/smoke.lua`: a coroutine-driven bot that injects gamepad
input through `input.inject`, captures screenshots and fails (exit 1) on any Lua error. Scenarios: `boot`, `flow`
(title → hub → gate → map → room using only controller input), `run:<class>:<region>:<type>:<seconds>`, `ult:<id>`,
`menus`, `stress`. Also `assets` (verifies every class/enemy/boss rig, ultimate glyph set and weapon sprite exists) and `classes`. Environment switches: `RB_GOD=1` (player takes no damage; it does NOT boost player damage), `RB_WEAPON=<kind>`, `RB_OUT=<dir>`.
