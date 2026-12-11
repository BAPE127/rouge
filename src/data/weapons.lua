-- Weapon classes. Each has its own combo pattern, charge attack, special, dodge profile and ultimate affinity.
-- step fields: dur (total), hit (time of damage frame), cancel (time after which next input chains), kind: arc|thrust|circle|proj
local W = {}

W.order = {"sword", "greatsword", "dagger", "axe", "spear", "scythe", "staff"}

W.sword = {
  name = "Sword of Dawn", short = "Sword", spr = "w.sword", icon = "icon.w_sword", scale = 0.9, dmg = 15, aspd = 1.0, rune = "arcane",
  desc = "Balanced and reliable. Fast 3-hit combo, charge for a spinning slash.",
  combo = {
    {dur = 0.30, hit = 0.08, cancel = 0.17, kind = "arc", range = 92, arc = 110, mul = 1.0, kb = 150, lunge = 70, hs = 0.03, shake = 2, sfx = "swing_sword", fx = "slash1", swing = 1, pose = "slash"},
    {dur = 0.30, hit = 0.08, cancel = 0.17, kind = "arc", range = 92, arc = 110, mul = 1.0, kb = 150, lunge = 70, hs = 0.03, shake = 2, sfx = "swing_sword", fx = "slash1", swing = -1, pose = "slash"},
    {dur = 0.44, hit = 0.12, cancel = 0.30, kind = "arc", range = 108, arc = 160, mul = 1.7, kb = 300, lunge = 110, hs = 0.07, shake = 4, sfx = "swing_sword", fx = "slash3", swing = 1, pose = "heavy", finisher = true},
  },
  comboReset = 0.55,
  charge = {time = 0.6, kind = "spin", range = 120, mul = 2.4, kb = 420, hs = 0.09, shake = 6, sfx = "swing_great", spins = 1},
  special = {id = "sword_wave", name = "Edge Wave", cd = 4.5, sfx = "special_wave", desc = "Hurl a piercing wave of holy light."},
  dodge = {dist = 190, time = 0.20, inv = 0.24, charges = 2, regen = 1.3, name = "Roll"},
  paths = {"Edge Wave: finisher fires a wave", "Whirling Edge: spin hits twice"},
}
W.greatsword = {
  name = "Archangel's Claymore", short = "Greatsword", spr = "w.greatsword", icon = "icon.w_greatsword", scale = 0.85, dmg = 30, aspd = 0.72, rune = "celestial",
  desc = "Slow, huge sweeps with heavy stagger. Charge for a devastating overhead strike.",
  combo = {
    {dur = 0.62, hit = 0.25, cancel = 0.42, kind = "arc", range = 128, arc = 190, mul = 1.0, kb = 340, lunge = 50, hs = 0.08, shake = 5, stagger = 60, sfx = "swing_great", fx = "slash3", swing = 1, pose = "heavy"},
    {dur = 0.80, hit = 0.32, cancel = 0.55, kind = "arc", range = 138, arc = 220, mul = 1.5, kb = 480, lunge = 60, hs = 0.11, shake = 7, stagger = 90, sfx = "swing_great", fx = "slash3", swing = -1, pose = "heavy", finisher = true},
  },
  comboReset = 0.8,
  charge = {time = 0.85, kind = "overhead", range = 150, mul = 4.2, kb = 650, hs = 0.14, shake = 11, stagger = 200, sfx = "special_slam", delay = 0.18},
  special = {id = "gs_quake", name = "Seismic Slam", cd = 7, sfx = "special_slam", desc = "Slam the ground; a shockwave staggers everything in a line."},
  dodge = {dist = 120, time = 0.26, inv = 0.2, charges = 2, regen = 1.8, name = "Heavy Roll"},
  paths = {"Aftershock: slam leaves a second quake", "Bulwark: block frontal hits while charging"},
}
W.dagger = {
  name = "Mercy Daggers", short = "Daggers", spr = "w.dagger", icon = "icon.w_dagger", scale = 1.0, dmg = 8, aspd = 1.55, rune = "shadow", critBonus = 0.15,
  desc = "Blindingly fast flurries, short reach, bonus critical chance.",
  combo = {
    {dur = 0.17, hit = 0.04, cancel = 0.09, kind = "arc", range = 62, arc = 90, mul = 1.0, kb = 60, lunge = 50, hs = 0.015, shake = 1, sfx = "swing_dagger", fx = "slash2", swing = 1, pose = "stab"},
    {dur = 0.17, hit = 0.04, cancel = 0.09, kind = "arc", range = 62, arc = 90, mul = 1.0, kb = 60, lunge = 50, hs = 0.015, shake = 1, sfx = "swing_dagger", fx = "slash2", swing = -1, pose = "stab"},
    {dur = 0.17, hit = 0.04, cancel = 0.09, kind = "arc", range = 66, arc = 90, mul = 1.1, kb = 60, lunge = 50, hs = 0.015, shake = 1, sfx = "swing_dagger", fx = "slash2", swing = 1, pose = "stab"},
    {dur = 0.17, hit = 0.04, cancel = 0.09, kind = "arc", range = 66, arc = 90, mul = 1.1, kb = 60, lunge = 50, hs = 0.015, shake = 1, sfx = "swing_dagger", fx = "slash2", swing = -1, pose = "stab"},
    {dur = 0.34, hit = 0.1, cancel = 0.24, kind = "arc", range = 78, arc = 140, mul = 2.0, kb = 220, lunge = 80, hs = 0.05, shake = 3, sfx = "swing_dagger", fx = "slash1", swing = 1, pose = "slash", finisher = true, critAdd = 0.3},
  },
  comboReset = 0.4,
  charge = {time = 0.5, kind = "flurry", range = 90, mul = 0.5, hits = 7, dash = 200, kb = 80, hs = 0.02, shake = 2, sfx = "swing_dagger"},
  special = {id = "dg_knives", name = "Knife Fan", cd = 3.5, sfx = "special_throw", desc = "Throw a fan of five piercing knives."},
  dodge = {dist = 260, time = 0.16, inv = 0.3, charges = 3, regen = 1.0, name = "Shadow Step"},
  paths = {"Venom Edge: knives poison", "Blink Strike: dodge-through enemies deals damage"},
}
W.axe = {
  name = "Axe of Judgment", short = "Axe", spr = "w.axe", icon = "icon.w_axe", scale = 0.9, dmg = 26, aspd = 0.85, rune = "fire", armorBreak = 40,
  desc = "Heavy chops with wide arcs that shatter armor. Powerful finishing strike.",
  combo = {
    {dur = 0.46, hit = 0.17, cancel = 0.3, kind = "arc", range = 104, arc = 150, mul = 1.0, kb = 260, lunge = 60, hs = 0.06, shake = 4, stagger = 30, armor = 40, sfx = "swing_axe", fx = "slash3", swing = 1, pose = "heavy"},
    {dur = 0.46, hit = 0.17, cancel = 0.3, kind = "arc", range = 104, arc = 150, mul = 1.0, kb = 260, lunge = 60, hs = 0.06, shake = 4, stagger = 30, armor = 40, sfx = "swing_axe", fx = "slash3", swing = -1, pose = "heavy"},
    {dur = 0.66, hit = 0.28, cancel = 0.5, kind = "arc", range = 120, arc = 180, mul = 2.3, kb = 520, lunge = 90, hs = 0.12, shake = 8, stagger = 90, armor = 120, sfx = "swing_axe", fx = "slash3", swing = 1, pose = "heavy", finisher = true},
  },
  comboReset = 0.7,
  charge = {time = 0.75, kind = "whirl", range = 118, mul = 0.9, ticks = 5, kb = 300, hs = 0.04, shake = 5, armor = 40, sfx = "swing_axe"},
  special = {id = "axe_leap", name = "Skullsplitter Leap", cd = 6, sfx = "special_leap", desc = "Leap and cleave, breaking armor in an area."},
  dodge = {dist = 150, time = 0.22, inv = 0.2, charges = 2, regen = 1.6, name = "Tumble"},
  paths = {"Rend: armor-break causes bleed", "Executioner's Edge: finisher doubles vs low HP"},
}
W.spear = {
  name = "Lance of Light", short = "Spear", spr = "w.spear", icon = "icon.w_spear", scale = 0.85, dmg = 17, aspd = 1.0, rune = "lightning",
  desc = "Long reach thrusts that pierce whole lines of enemies. Superb crowd control.",
  combo = {
    {dur = 0.34, hit = 0.1, cancel = 0.2, kind = "thrust", range = 190, width = 34, mul = 1.0, kb = 200, lunge = 80, hs = 0.035, shake = 2, sfx = "swing_spear", fx = "streak", swing = 1, pose = "thrust"},
    {dur = 0.34, hit = 0.1, cancel = 0.2, kind = "thrust", range = 190, width = 34, mul = 1.0, kb = 200, lunge = 80, hs = 0.035, shake = 2, sfx = "swing_spear", fx = "streak", swing = 1, pose = "thrust"},
    {dur = 0.52, hit = 0.18, cancel = 0.36, kind = "arc", range = 150, arc = 200, mul = 1.5, kb = 420, lunge = 40, hs = 0.07, shake = 5, sfx = "swing_spear", fx = "slash3", swing = 1, pose = "slash", finisher = true},
  },
  comboReset = 0.55,
  charge = {time = 0.7, kind = "lunge", range = 330, width = 50, mul = 3.0, dash = 300, kb = 500, hs = 0.1, shake = 7, sfx = "swing_spear"},
  special = {id = "spear_rush", name = "Skewering Rush", cd = 5, sfx = "special_throw", desc = "Dash forward, impaling and carrying enemies."},
  dodge = {dist = 175, time = 0.2, inv = 0.22, charges = 2, regen = 1.4, name = "Vault"},
  paths = {"Stormtip: thrusts crackle with lightning", "Impale: pinned enemies take bonus damage"},
}
W.scythe = {
  name = "Scythe of Sorrows", short = "Scythe", spr = "w.scythe", icon = "icon.w_scythe", scale = 0.95, dmg = 20, aspd = 0.9, rune = "blood", lifesteal = 0.04,
  desc = "Huge sweeping arcs that reap many enemies and steal life. Dark magic synergies.",
  combo = {
    {dur = 0.42, hit = 0.15, cancel = 0.27, kind = "arc", range = 122, arc = 200, mul = 1.0, kb = 170, lunge = 40, hs = 0.045, shake = 3, sfx = "swing_scythe", fx = "slash3", swing = 1, pose = "slash"},
    {dur = 0.42, hit = 0.15, cancel = 0.27, kind = "arc", range = 122, arc = 200, mul = 1.0, kb = 170, lunge = 40, hs = 0.045, shake = 3, sfx = "swing_scythe", fx = "slash3", swing = -1, pose = "slash"},
    {dur = 0.58, hit = 0.22, cancel = 0.4, kind = "circle", range = 135, mul = 1.8, kb = 340, lunge = 0, hs = 0.08, shake = 6, sfx = "swing_scythe", fx = "slash_full", swing = 1, pose = "heavy", finisher = true},
  },
  comboReset = 0.6,
  charge = {time = 0.7, kind = "harvest", range = 190, mul = 2.2, kb = -260, hs = 0.1, shake = 7, sfx = "special_pull", heal = 0.04},
  special = {id = "scythe_reap", name = "Soul Harvest", cd = 6, sfx = "special_pull", desc = "Drag enemies inward then reap them, healing for each."},
  dodge = {dist = 170, time = 0.2, inv = 0.22, charges = 2, regen = 1.4, name = "Wraith Drift"},
  paths = {"Soul Siphon: kills restore more health", "Deathbloom: killed enemies explode in dark energy"},
}
W.staff = {
  name = "Staff of Testimony", short = "Magic", spr = "w.staff", icon = "icon.w_staff", scale = 0.9, dmg = 13, aspd = 1.0, rune = "arcane", magic = true, manaRegen = 0.12,
  desc = "Ranged elemental bolts. Casting restores ultimate energy; charge for a seeking orb.",
  combo = {
    {dur = 0.30, hit = 0.1, cancel = 0.18, kind = "proj", speed = 760, size = 14, mul = 1.0, kb = 90, hs = 0.02, shake = 1, sfx = "swing_magic", fx = "spark", swing = 1, pose = "cast", count = 1},
    {dur = 0.30, hit = 0.1, cancel = 0.18, kind = "proj", speed = 760, size = 14, mul = 1.0, kb = 90, hs = 0.02, shake = 1, sfx = "swing_magic", fx = "spark", swing = -1, pose = "cast", count = 1},
    {dur = 0.46, hit = 0.14, cancel = 0.32, kind = "proj", speed = 700, size = 14, mul = 0.8, kb = 120, hs = 0.04, shake = 3, sfx = "swing_magic", fx = "spark", swing = 1, pose = "cast", count = 3, spread = 0.32, finisher = true},
  },
  comboReset = 0.5,
  charge = {time = 0.7, kind = "orb", mul = 3.2, size = 34, speed = 360, kb = 300, hs = 0.09, shake = 6, sfx = "special_nova", radius = 150},
  special = {id = "staff_nova", name = "Elemental Nova", cd = 5, sfx = "special_nova", desc = "Burst of elemental energy that damages and slows all nearby."},
  dodge = {dist = 175, time = 0.2, inv = 0.22, charges = 2, regen = 1.3, name = "Blink"},
  paths = {"Overcharge: orbs chain to nearby foes", "Prismatic: bolts take the element of your best rune"},
}

return W
