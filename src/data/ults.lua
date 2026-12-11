-- Ultimate abilities: metadata. Behaviour lives in src/game/ultimates.lua
local Ult = {}
Ult.order = {"cataclysm", "judgment", "singularity", "inferno", "frost", "spear", "bloodmoon", "storm", "legion", "fracture", "worldbreaker", "eclipse"}
Ult.def = {
  cataclysm = {name = "Wrath of Heaven", c1 = {1, 0.9, 0.55}, c2 = {1, 1, 1}, cost = 0, unlock = 500, desc = "Heaven's fury detonates in a ring of holy runes around you.", rune = "arcane", cast = "raise"},
  judgment = {name = "Host of Swords", c1 = {1, 0.95, 0.65}, c2 = {1, 1, 1}, unlock = 400, desc = "A legion of radiant blades falls from the firmament onto every demon.", rune = "celestial", cast = "raise"},
  singularity = {name = "Divine Convergence", c1 = {0.65, 0.85, 1}, c2 = {1, 1, 1}, unlock = 500, desc = "A sphere of pure light drags the damned together, then bursts.", rune = "shadow", cast = "crouch"},
  inferno = {name = "Cleansing Fire", c1 = {1, 0.6, 0.15}, c2 = {1, 0.95, 0.5}, unlock = 350, desc = "A vast sigil of holy fire burns everything inside it.", rune = "fire", cast = "slam"},
  frost = {name = "Sacred Frost", c1 = {0.7, 0.92, 1}, c2 = {1, 1, 1}, unlock = 350, desc = "Freezes nearby enemies in blessed ice, then shatters them.", rune = "ice", cast = "raise"},
  spear = {name = "Lance of Dawn", c1 = {1, 0.9, 0.5}, c2 = {1, 1, 0.9}, unlock = 500, desc = "A colossal spear of sunlight impales a line of demons.", rune = "celestial", cast = "thrust"},
  bloodmoon = {name = "Martyr's Communion", c1 = {1, 0.55, 0.5}, c2 = {1, 0.85, 0.7}, unlock = 500, desc = "A circle of sacrifice scorches foes and restores your health.", rune = "blood", cast = "crouch"},
  storm = {name = "Thunder of the Host", c1 = {0.8, 0.9, 1}, c2 = {1, 1, 0.6}, unlock = 450, desc = "Holy lightning leaps from demon to demon.", rune = "lightning", cast = "raise"},
  legion = {name = "Heavenly Host", c1 = {0.85, 0.95, 1}, c2 = {1, 1, 1}, unlock = 600, desc = "Spectral angels charge your enemies.", rune = "shadow", cast = "raise"},
  fracture = {name = "Moment of Grace", c1 = {0.9, 0.95, 1}, c2 = {1, 0.85, 0.45}, unlock = 600, desc = "Time stills for the damned while you keep fighting.", rune = "arcane", cast = "crouch"},
  worldbreaker = {name = "Trumpet of Judgment", c1 = {1, 0.8, 0.4}, c2 = {1, 0.97, 0.8}, unlock = 500, desc = "A world-shaking blast of the last trumpet hurls enemies away.", rune = "nature", cast = "slam"},
  eclipse = {name = "Halo of Ruin", c1 = {1, 0.85, 0.35}, c2 = {1, 1, 0.85}, unlock = 700, desc = "A black sun with a golden corona sears everything inside it.", rune = "shadow", cast = "crouch"},
}
return Ult
