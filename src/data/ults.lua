-- Ultimate abilities: metadata. Behaviour lives in src/game/ultimates.lua
local Ult = {}
Ult.order = {"cataclysm", "judgment", "singularity", "inferno", "frost", "spear", "bloodmoon", "storm", "legion", "fracture", "worldbreaker", "eclipse"}
Ult.def = {
  cataclysm = {name = "Arcane Cataclysm", c1 = {0.45, 0.6, 1}, c2 = {0.85, 0.7, 1}, cost = 0, unlock = 0, desc = "A colossal runic explosion detonates around you.", rune = "arcane", cast = "raise"},
  judgment = {name = "Astral Judgment", c1 = {1, 0.9, 0.5}, c2 = {1, 1, 1}, unlock = 400, desc = "Magical swords rain from the sky onto every foe.", rune = "celestial", cast = "raise"},
  singularity = {name = "Void Singularity", c1 = {0.6, 0.2, 1}, c2 = {0.2, 0, 0.4}, unlock = 0, desc = "A gravity well drags enemies together, then collapses.", rune = "shadow", cast = "crouch"},
  inferno = {name = "Runic Inferno", c1 = {1, 0.45, 0.1}, c2 = {1, 0.85, 0.3}, unlock = 350, desc = "A vast fire rune ignites everything inside it.", rune = "fire", cast = "slam"},
  frost = {name = "Frost Dominion", c1 = {0.5, 0.9, 1}, c2 = {1, 1, 1}, unlock = 350, desc = "Freezes all nearby enemies, then shatters them.", rune = "ice", cast = "raise"},
  spear = {name = "Celestial Spear", c1 = {1, 0.85, 0.4}, c2 = {1, 1, 0.9}, unlock = 500, desc = "A gigantic spear of light impales a line of enemies.", rune = "celestial", cast = "thrust"},
  bloodmoon = {name = "Blood Moon", c1 = {0.9, 0.1, 0.25}, c2 = {1, 0.5, 0.5}, unlock = 0, desc = "A crimson circle drains enemies and restores your health.", rune = "blood", cast = "crouch"},
  storm = {name = "Stormcaller", c1 = {0.7, 0.85, 1}, c2 = {1, 1, 0.5}, unlock = 450, desc = "Chain lightning leaps between every enemy.", rune = "lightning", cast = "raise"},
  legion = {name = "Phantom Legion", c1 = {0.5, 0.95, 1}, c2 = {1, 1, 1}, unlock = 600, desc = "Spectral warriors charge at your enemies.", rune = "shadow", cast = "raise"},
  fracture = {name = "Time Fracture", c1 = {0.8, 0.9, 1}, c2 = {1, 0.8, 0.4}, unlock = 600, desc = "Time stops for foes while you keep fighting.", rune = "arcane", cast = "crouch"},
  worldbreaker = {name = "Worldbreaker", c1 = {1, 0.7, 0.3}, c2 = {1, 0.95, 0.7}, unlock = 0, desc = "A world-shaking shockwave hurls enemies away.", rune = "nature", cast = "slam"},
  eclipse = {name = "Eclipse", c1 = {0.7, 0.3, 1}, c2 = {1, 0.8, 1}, unlock = 700, desc = "A dark domain continuously damages all within.", rune = "shadow", cast = "crouch"},
}
return Ult
