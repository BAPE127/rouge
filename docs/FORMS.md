# The Ten Forms (player progression)

The hero is a mortal **Prophet** chosen by Heaven. Divine Favor (XP) is earned at the end of every run segment
(`Evolution.runXp`: kills + 5/room + 60/region cleared + 200 for a victory). A form is *awakened* when
**both** its XP threshold and its trial are met; the next time the hero enters the hub the ascension cinematic
(`src/states/ascend.lua`) plays, the new form is unlocked and selected.

| # | Form | XP | Trial | Weapon / Ultimate (auto-unlocked) |
|---|------|----|-------|-------------------------------------|
| 0 | Prophet | 0 | - | Sword / Cleansing Fire |
| 1 | Angel | 120 | finish one run | Sword / Host of Swords |
| 2 | Archangel | 350 | defeat Gorehorn, the Antlered Butcher | Greatsword / Wrath of Heaven |
| 3 | Principality | 700 | defeat Seraphine, the Fallen Choir | Spear / Lance of Dawn |
| 4 | Power | 1200 | defeat Vulkar, Warden of the Furnace | Axe / Trumpet of Judgment |
| 5 | Virtue | 1900 | defeat Queen Rime, Mistress of Cocytus | Staff / Martyr's Communion |
| 6 | Dominion | 2800 | defeat The Unblinking, Eye of the Throne | Scythe / Moment of Grace |
| 7 | Thrones | 4000 | win 1 descent | Greatsword / Halo of Ruin |
| 8 | Cherubim | 5600 | win 3 descents | Daggers / Thunder of the Host |
| 9 | Seraphim | 7500 | win 5 descents | Sword / Divine Convergence |

All data lives in `src/data/classes.lua` (the forms *are* the class table the engine reads). The hero keeps one shared loadout
(gear, runes) across forms. Any unlocked form can be selected in the hub (Form tab) - lower forms are a deliberate challenge choice,
and only skills from forms up to the selected one are active.

**Skills.** Each form has 3 skills (30 total). Skill points = 1 per 80 XP + 2 per evolution; costs are 1/2/3. Skills add stats
and/or flags handled in `src/game/effects.lua` (`h_regen`, `h_smite`, `h_aegis`, `h_fervor`, `h_nova`, `h_judgement`,
`h_consecrate`, `h_chain`, plus existing `phoenix`, `killHeal`, `alwaysBurn`).

**Save migration.** `save.VERSION = 2`; v1 saves keep shards/gear/unlocked runes, the old class roster is replaced and the hero restarts at Prophet.

## Art pipeline (`tools/art/pixel_hero.py`)
The hero is *hand-placed pixel art generated procedurally*, deliberately unlike the older soft creature generator:
angular polygons only (no ellipses/rounded rects), 1 atlas pixel = 1 canvas pixel, no blur/anti-aliasing, per-shape bevel
(light top-left, dark bottom-right, dithered lower shadow band), selective outlines. Wings are baked per pair and flap frame
(no arbitrary rotation of pixel art), wheels in 4 rotation frames. `Puppet` has a `px` mode: integer positions, no squash/lean.
`python3 tools/art/pixel_hero.py out.png` renders a contact sheet of all ten forms in a few seconds.
