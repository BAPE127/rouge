# Feature checklist

Legend: ✅ implemented and exercised by the headless bot/screenshots · 🟡 implemented, only lightly tested or simplified ·
❌ not implemented. "Tested" always means desktop/headless; **nothing has been run on real TrimUI hardware.**

## Technical
- ✅ LÖVE 11.5 / PortMaster launcher, port.json, packaging script, 1280×720, controller-only navigation
- ✅ Remappable controls, settings (volumes, shake, hit-stop, flashes, particles, damage numbers, FPS)
- ✅ Local saves (atomic write + backup), settings persistence
- 🟡 Performance: 36-enemy stress scene ≈ 15 ms/frame on a desktop CPU with software GL; the real device is unmeasured
- ❌ On-device testing (launcher, controller mapping, performance, audio output)

## Combat
- ✅ Combo chains, directional attacks (soft aim), charged attacks, crits, knockback, hit-stop, screen shake, damage numbers (toggle)
- ✅ Dodge with i-frames, charges/regeneration, weapon-specific dodge profiles, perfect-dodge reward (permanent upgrade)
- ✅ Weapon specials: wave, quake, knife fan, leap, spear rush, scythe reap, staff nova
- ✅ Telegraphed enemy attacks, elites with visual glow and modifiers
- 🟡 Balance: only checked with a crude bot; numbers will need real play-testing

## Weapons (7) ✅
Sword, greatsword, daggers, axe, spear, scythe, arcane staff – distinct combos, ranges, charge attacks, specials, sounds,
enhancement paths (as weapon boons).
Note: ultimates are bound to the *class/loadout* (selectable in the Ultimate Sanctum), not to each weapon.

## Ultimates (12) ✅
Cataclysm, Astral Judgment, Void Singularity, Runic Inferno, Frost Dominion, Celestial Spear, Blood Moon, Stormcaller,
Phantom Legion, Time Fracture, Worldbreaker, Eclipse – each with its own runic glyph set, casting pose, sounds and effect.
Unlock with shards, upgrade to level 4. Screen darkening / slow-motion on cast.

## Runes ✅
8 elemental runes (ranks 1-3) and 8 rare combinations; found in runs, unlocked at the altar, up to 2 carried into each run.

## Equipment ✅ / 🟡
- ✅ 8 slots, 6 rarities with distinct colours/glow/beams/pickup sounds, 13 stats, 12 affixes, 5 sets, 17 uniques, enhancement and salvage
- 🟡 Mythic/legendary uniques are implemented as flag handlers; not every one has been exercised in play

## Roguelite ✅
Branching map (combat / elite / shop / heal / treasure / boss), boons (22 stat/ability + 14 weapon), 10 relics, shops,
shrines, treasure rooms, elites, 5 bosses, permanent upgrades (11), difficulty scaling by depth, region unlocking.

## Classes
- ✅ 10 evolution forms Prophet -> Seraphim (XP + trial gated, own pixel-art sprite, passive, ultimate, 3 skills each; replaces the old class roster - see docs/FORMS.md)
- ✅ Pixel-art restyle: hero (10 forms), 27 demons + 5 bosses, hell tilesets (floor/wall/hazard), props, stations and holy weapons are hand-built pixel art (`pixel_hero/demons/env/weapons.py`). Effects and rune glyphs are dithered to 4 alpha levels. UI is pixel art too: VT323 + Silkscreen pixel fonts (mono-hinted), notched-corner panels, stepped bars, pixel key-caps, blinking arrow cursor, 4x-upscaled ember backdrop. ⚠️ Not restyled: projectile/pickup/map-node icons keep the earlier look; ultimate rune layers are only pixel-quantised, not redrawn; animation is procedural (pose + bob), not frame-by-frame.
- ✅ Hell theme: Charnel Reach, Profaned Cathedral, Furnace Pits, Cocytus, Void Throne; demon enemy/boss renames; sanctuary hub with a hell-mouth dungeon gate; real-time light map (dark ambient per region, hero + holy effects shine over it)
- ⚠️ Enemy elite size multipliers draw pixel sprites at non-integer scale (slightly uneven pixels); characters are shrunk to 70% (box-filtered, hard alpha) to fit the arena

## Content
- ✅ 5 regions with distinct tilesets, enemy pools, music, boss
- ✅ Region hazards: themed tiles with their own effect (grove: tangle/slow, cathedral: heavy smite, ashen: scorch, frozen: chill, abyss: drains ultimate energy)
- 🟡 Room layouts: 10 handcrafted combat layouts + 1 boss arena + safe room are shared by all regions
- ✅ 26 enemies (all requested archetypes) + dummy, 6 elite modifiers
- ✅ 5 bosses with 3 phases each, telegraphs, minions, invulnerable chants, lasers, enrage, unique rewards/unlocks

## Hub ✅
Blacksmith, equipment/inventory, rune altar, class/weapon selection, ultimate sanctum (unlock + upgrade), upgrade shrine,
dungeon gate, lore/chronicle, training dummies with DPS read-out.

## Art 🟡
- ✅ Original procedurally generated pixel-art puppets with idle/walk/attack/cast/hurt/dodge/windup/victory/stagger/death poses
- 🟡 Animation is skeletal/procedural (squash, swing, lean), not frame-by-frame hand animation
- 🟡 Victory pose plays after clearing a room / boss and on the class screen; no end-of-run cutscene

## Audio 🟡
Procedurally synthesised SFX (~80) and music, re-themed for hell: dark dirge/choir/bell/anvil/war-drum tracks per region (ambient + combat), 5 boss themes,
a warm choir hub and title; demon hits are crunchy/wet, roars growl, holy magic and rare loot get choir + bell layers.
**The audio has not been listened to by a human**; it is verified only to load and play without errors.

## UI ✅
Title, hub HUD, map, boon/relic/rune choice, shop, equipment/blacksmith, rune altar, upgrade shrine, class/weapon/ultimate
selection, lore, pause, settings/remap, death/victory/region-clear summaries.

## Level variety ✅
30 validated room layouts (10 generic + 4 per region) mixed with the original 10, half mirrored; solid `x` wall blocks; combat-room variants
(Skirmish, Horde, Siege, Bruisers, Ambush) changing enemy mix and budget.
