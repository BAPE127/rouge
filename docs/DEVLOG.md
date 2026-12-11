# Development log

## Stage 1 – Technical foundation
- Surveyed existing PortMaster LÖVE ports to confirm the runtime (`love_11.5`), launcher structure and `port.json` v4 format.
- Chose LÖVE over Godot (see ARCHITECTURE.md). Installed LÖVE 11.5 locally, verified headless rendering through xvfb.
- Core modules: util, assets (atlas), save (atomic + backup), state stack, polled gamepad input with remapping, audio mixer with
  combat layers, FX system (particles, hit-stop, shake, slow-mo, flashes, damage numbers).
- Asset pipelines written in Python: procedural pixel-art generator (creature rigs, weapons, FX, runes, environment tiles,
  UI icons) and numpy audio synthesis (SFX + layered music).
- Visual direction change mid-build: sprites are now generated at half resolution with hard alpha and a posterised palette and
  drawn 2× nearest-neighbour; the world renders to a 640×360 canvas for a chunkier pixel look.

## Stage 2-3 – Combat and magic
- Player state machine, 7 weapon definitions, hit pipeline, enemy AI archetypes, zones/telegraphs.
- Ultimate framework with a shared ritual visual and 12 distinct release scripts.

## Stage 4-6 – Progression and content
- Loot, rarities, affixes, sets, uniques; runes and combos; boons/relics; classes; dungeon map generation; wave director.
- Boss framework with coroutine-scripted phases, five bosses.
- Hub, menus, shop, blacksmith, altar, upgrade shrine.

## Stage 7 – Verification (this session)
- `tools/check.sh`: all Lua files parse.
- Found and fixed by bot testing:
  - `save.lua` syntax error (missing `end`).
  - Floor canvas rendered at a quarter size because LÖVE inherits the current transform when switching canvases (`lg.origin()` fix).
  - `e.spawning` was a number, so `not e.spawning` was always false: enemies could never be targeted by auto-aim, area attacks or the
    bot. Now a boolean with a separate timer.
  - Pickups could drift outside the arena; now clamped.
  - Map layout was hidden behind the info panel; node spacing tightened.
- Bot scenarios pass without Lua errors: every class, all 7 weapons, all 5 regions (combat, elite, boss), shops/shrines/treasure,
  all 12 ultimates, all menus, a controller-only title → hub → gate → map → room walkthrough, and a 36-enemy stress scene.
- All five bosses were fought through their phases with an invulnerable-player bot (`RB_GOD=1`, which only removes incoming damage; it does not boost player damage). The Grove boss was killed (~70 s with a crude bot) and the region-clear screen reached; later bosses were not killed in testing.
- Review follow-up: added two unlockable classes (Tempest, Vanguard), per-region hazard effects, victory pose, A/B swap setting, softened boss/enemy HP scaling (boss HP now scales at 25 % of the enemy curve), map prompt fix, asset-audit test.

## Stage 8 – Deployment
- Packaging script produces `dist/runeborn.zip` (launcher, port.json, gptk, `runeborn.love`, README, font licences).
- The `.love` boots headless. The launcher passes `bash -n`. **No on-device test was possible.**

## Known issues / not done
- No hardware testing; performance on the A133 unmeasured; PortMaster launcher follows other LÖVE ports but is unverified.
- Audio not auditioned. Balance not play-tested. Boss hit points scale steeply at high depth and need tuning.
- Balance numbers (especially late-region boss HP) are unverified; they were softened after review but never play-tested.
- Ultimates are per-class selections rather than per-weapon.


## Session: Angelic evolution (player redesign)
- Pivot: hero is now a warrior of Heaven who evolves Prophet -> Seraphim (see FORMS.md). Class roster replaced; save v2 migration.
- Art: first attempt reused the soft blob generator and was rejected (too round). Rewrote the hero as true pixel art
  (`pixel_hero.py`, `Puppet` px mode, raw atlas entries that skip the old half-res/posterize pass).
- Added: evolution module, ascension cinematic, Form + Skills tabs, XP on the summary screen, 8 holy effect handlers,
  holy renames of ultimates and weapons, gold-white default slash tint.
- Not yet done: demon enemies, hell regions, darker "Doom" world, holy weapon sprites (weapon sprites are still the old style),
  holy ultimate VFX recolour beyond the palette change, audio. Enemy/boss/tile art is still the earlier soft style.
- Plugins: SpriteCook was installed but needs the user to authorise it; nothing from outside tools is used in the shipped art yet.
