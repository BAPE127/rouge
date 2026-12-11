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
- ⚠️ Pixel-art restyle so far covers the PLAYER only. Enemies, bosses, props and tiles still use the earlier soft-shaded style and the world is still the bright Runeborn palette; the demon/hell re-theme is the next phase.
- ✅ Unlockable: The Tempest (staff; boss unlock: Mother Seraphine; faster specials, ult on kill) and The Vanguard (spear; boss unlock: Vulkar; Momentum damage buff after dodging)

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
Procedurally synthesised SFX (~80), per-region ambient + combat music layers, 5 boss themes, hub and title themes.
**The audio has not been listened to by a human**; it is verified only to load and play without errors.

## UI ✅
Title, hub HUD, map, boon/relic/rune choice, shop, equipment/blacksmith, rune altar, upgrade shrine, class/weapon/ultimate
selection, lore, pause, settings/remap, death/victory/region-clear summaries.
