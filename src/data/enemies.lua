-- Enemy roster, bosses and regions (all data-driven; AI archetypes live in src/game/enemy.lua)
local E = {}
-- arch: melee fast ranged shield exploder summoner heavy flyer caster
-- hp/dmg are base values at depth 0; scaled by the director.
E.def = {
    dummy = {name = "Training Dummy", spr = "dummy", arch = "dummy", hp = 100000, dmg = 0, speed = 0, r = 18, cost = 99, shards = 0},
  -- ===== The Charnel Reach =====
  thornling = {name = "Gutter Imp", spr = "thornling", arch = "melee", hp = 38, dmg = 8, speed = 105, r = 15, cost = 1, windup = 0.42, range = 46, cd = 1.1, shards = 1, sfx = "enemy_swing"},
  gnashhare = {name = "Hellhound", spr = "gnashhare", arch = "fast", hp = 26, dmg = 7, speed = 150, r = 14, cost = 2, windup = 0.3, range = 200, cd = 1.6, shards = 1, dashSpeed = 520},
  sporespitter = {name = "Plague Spitter", spr = "sporespitter", arch = "ranged", hp = 30, dmg = 8, speed = 70, r = 15, cost = 2, windup = 0.55, range = 380, cd = 2.1, shards = 2, shot = {speed = 300, color = {0.7, 0.9, 0.2}, count = 1}},
  barkguard = {name = "Bone Warden", spr = "barkguard", arch = "shield", hp = 78, dmg = 11, speed = 70, r = 19, cost = 3, windup = 0.55, range = 56, cd = 1.8, shards = 3, shieldArc = 2.2},
  puffbloom = {name = "Pyre Blister", spr = "puffbloom", arch = "exploder", hp = 20, dmg = 20, speed = 120, r = 14, cost = 2, fuse = 0.75, blast = 90, shards = 1},
  -- ===== Profaned Cathedral =====
  zealot = {name = "Flayed Zealot", spr = "zealot", arch = "fast", hp = 36, dmg = 10, speed = 165, r = 14, cost = 2, windup = 0.28, range = 210, cd = 1.5, shards = 2, dashSpeed = 560},
  acolyte = {name = "Blood Acolyte", spr = "acolyte", arch = "caster", hp = 40, dmg = 13, speed = 70, r = 15, cost = 3, windup = 0.9, range = 360, cd = 3.0, shards = 3, blast = 70, color = {1, 0.85, 0.4}},
  censerbat = {name = "Blood Bat", spr = "censerbat", arch = "flyer", hp = 28, dmg = 9, speed = 150, r = 13, cost = 2, windup = 0.45, range = 260, cd = 2.2, shards = 2},
  stoneward = {name = "Gargoyle Brute", spr = "stoneward", arch = "heavy", hp = 150, dmg = 22, speed = 60, r = 24, cost = 5, windup = 0.85, range = 80, cd = 2.6, armor = 60, poise = 90, blast = 110, shards = 5},
  cantor = {name = "Choir Fiend", spr = "cantor", arch = "summoner", hp = 56, dmg = 8, speed = 62, r = 15, cost = 4, cd = 6.5, minion = "zealot", maxMinions = 3, shards = 4},
  -- ===== Furnace Pits =====
  emberimp = {name = "Cinder Imp", spr = "emberimp", arch = "flyer", hp = 34, dmg = 11, speed = 160, r = 13, cost = 2, windup = 0.4, range = 280, cd = 2.0, shards = 2, element = "fire"},
  magmabrute = {name = "Magma Fiend", spr = "magmabrute", arch = "heavy", hp = 190, dmg = 26, speed = 62, r = 26, cost = 5, windup = 0.8, range = 84, cd = 2.4, armor = 80, poise = 110, blast = 120, shards = 6, element = "fire"},
  cinderbomb = {name = "Hellfire Bloat", spr = "cinderbomb", arch = "exploder", hp = 28, dmg = 26, speed = 135, r = 15, cost = 2, fuse = 0.7, blast = 105, shards = 2, element = "fire"},
  slagarcher = {name = "Slag Archer", spr = "slagarcher", arch = "ranged", hp = 38, dmg = 11, speed = 75, r = 15, cost = 3, windup = 0.5, range = 420, cd = 1.8, shards = 3, shot = {speed = 420, color = {1, 0.5, 0.1}, count = 1}, element = "fire"},
  pyrecaller = {name = "Pyre Warlock", spr = "pyrecaller", arch = "caster", hp = 46, dmg = 15, speed = 72, r = 15, cost = 3, windup = 0.85, range = 340, cd = 2.8, blast = 80, shards = 4, color = {1, 0.5, 0.15}, element = "fire"},
  -- ===== Cocytus =====
  frostwolf = {name = "Cocytus Hound", spr = "frostwolf", arch = "fast", hp = 50, dmg = 13, speed = 175, r = 16, cost = 3, windup = 0.28, range = 220, cd = 1.5, shards = 3, dashSpeed = 600, element = "ice"},
  rimeshield = {name = "Frostbound Knight", spr = "rimeshield", arch = "shield", hp = 105, dmg = 16, speed = 72, r = 19, cost = 4, windup = 0.5, range = 60, cd = 1.7, shards = 4, shieldArc = 2.4, element = "ice"},
  rimemage = {name = "Frost Warlock", spr = "rimemage", arch = "caster", hp = 48, dmg = 16, speed = 70, r = 15, cost = 4, windup = 0.85, range = 360, cd = 2.8, blast = 75, shards = 4, color = {0.5, 0.9, 1}, element = "ice"},
  snowwisp = {name = "Damned Soul", spr = "snowwisp", arch = "flyer", hp = 36, dmg = 12, speed = 165, r = 13, cost = 2, windup = 0.4, range = 280, cd = 2.0, shards = 2, element = "ice"},
  icegolem = {name = "Frozen Titan", spr = "icegolem", arch = "heavy", hp = 230, dmg = 30, speed = 58, r = 28, cost = 6, windup = 0.85, range = 90, cd = 2.5, armor = 90, poise = 130, blast = 130, shards = 7, element = "ice"},
  -- ===== The Void Throne =====
  shadestalker = {name = "Shade Fiend", spr = "shadestalker", arch = "fast", hp = 62, dmg = 17, speed = 185, r = 15, cost = 3, windup = 0.24, range = 230, cd = 1.3, shards = 4, dashSpeed = 640, element = "shadow"},
  voideye = {name = "The Watcher", spr = "voideye", arch = "flyer", hp = 52, dmg = 16, speed = 120, r = 15, cost = 3, windup = 0.5, range = 400, cd = 2.0, shards = 4, element = "shadow", shot = {speed = 340, color = {1, 0.3, 0.9}, count = 3, spread = 0.35}, ranged = true},
  voidcaller = {name = "Void Warlock", spr = "voidcaller", arch = "summoner", hp = 80, dmg = 10, speed = 64, r = 16, cost = 5, cd = 6.0, minion = "shadestalker", maxMinions = 3, shards = 6, element = "shadow"},
  umbralbrute = {name = "Umbral Behemoth", spr = "umbralbrute", arch = "heavy", hp = 280, dmg = 36, speed = 64, r = 28, cost = 6, windup = 0.8, range = 90, cd = 2.3, armor = 100, poise = 150, blast = 140, shards = 8, element = "shadow"},
  maweater = {name = "Maw Bloat", spr = "maweater", arch = "exploder", hp = 44, dmg = 34, speed = 150, r = 16, cost = 3, fuse = 0.65, blast = 120, shards = 3, element = "shadow"},
  gloomguard = {name = "Abyssal Guard", spr = "gloomguard", arch = "shield", hp = 150, dmg = 22, speed = 74, r = 20, cost = 5, windup = 0.5, range = 62, cd = 1.6, shards = 5, shieldArc = 2.4, element = "shadow"},
}

E.elites = {
  {id = "frenzied", name = "Frenzied", color = {1, 0.3, 0.2}, speed = 1.35, atk = 1.5, hp = 1.5},
  {id = "bulwark", name = "Bulwark", color = {0.6, 0.7, 1}, armor = 60, hp = 2.0, dmg = 1.1},
  {id = "volatile", name = "Volatile", color = {1, 0.7, 0.1}, hp = 1.6, explode = true},
  {id = "vampiric", name = "Vampiric", color = {0.8, 0.1, 0.4}, hp = 1.7, vamp = true, dmg = 1.2},
  {id = "giant", name = "Colossal", color = {0.5, 1, 0.5}, hp = 2.4, size = 1.35, dmg = 1.3, speed = 0.85},
  {id = "summoning", name = "Hivecaller", color = {0.7, 0.4, 1}, hp = 1.7, spawner = true},
}

E.regions = {"grove", "cathedral", "ashen", "frozen", "abyss"}
E.region = {
  grove = {name = "The Charnel Reach", tile = "grove", boss = "stag", pool = {"thornling", "gnashhare", "sporespitter", "barkguard", "puffbloom"}, minion = "thornling",
    hazard = "thorns", hazardDesc = "Bone-spike pits", amb = "amb_grove", cmb = "cmb_grove", bossMusic = "boss_1", tint = {1, 0.85, 0.82}, color = {0.8, 0.2, 0.15},
    lore = "The outer wastes of Hell: a field of rib-cages and gutter-imps where the first legions of the damned are bred. Heaven's light has never reached this far down."},
  cathedral = {name = "The Profaned Cathedral", tile = "cathedral", boss = "seraphine", pool = {"zealot", "acolyte", "censerbat", "stoneward", "cantor"}, minion = "zealot",
    hazard = "smite", hazardDesc = "Profane smiting sigils", amb = "amb_cathedral", cmb = "cmb_cathedral", bossMusic = "boss_2", tint = {0.95, 0.88, 1}, color = {0.8, 0.15, 0.3},
    lore = "A mockery of a holy house, its altars turned to face downward. The choir never stopped singing; it only learned new hymns."},
  ashen = {name = "The Furnace Pits", tile = "ashen", boss = "vulkar", pool = {"emberimp", "magmabrute", "cinderbomb", "slagarcher", "pyrecaller"}, minion = "emberimp",
    hazard = "lava", hazardDesc = "Boiling magma", amb = "amb_ashen", cmb = "cmb_ashen", bossMusic = "boss_3", tint = {1, 0.85, 0.75}, color = {1, 0.5, 0.2},
    lore = "Hell's forges, where weapons for the war on Heaven are hammered out of screaming iron. Everything here is half slag, and all of it is angry."},
  frozen = {name = "Cocytus, the Frozen Circle", tile = "frozen", boss = "rime", pool = {"frostwolf", "rimeshield", "rimemage", "snowwisp", "icegolem"}, minion = "snowwisp",
    hazard = "frost", hazardDesc = "Glare ice", amb = "amb_frozen", cmb = "cmb_frozen", bossMusic = "boss_4", tint = {0.85, 0.95, 1}, color = {0.6, 0.9, 1},
    lore = "The ninth circle: a lake of black ice where traitors are held fast. The cold keeps them company, and keeps them hungry."},
  abyss = {name = "The Void Throne", tile = "abyss", boss = "unblinking", pool = {"shadestalker", "voideye", "voidcaller", "umbralbrute", "maweater", "gloomguard"}, minion = "shadestalker",
    hazard = "void", hazardDesc = "Void rifts", amb = "amb_abyss", cmb = "cmb_abyss", bossMusic = "boss_5", tint = {0.9, 0.8, 1}, color = {0.8, 0.3, 1},
    lore = "Beneath all of Hell sits a patient, watching dark, and a throne that has been empty since the first rebellion. It has been waiting for a warrior of Heaven."},
}

E.boss = {
  stag = {name = "Gorehorn, the Antlered Butcher", spr = "b_stag", hp = 1500, dmg = 16, speed = 120, r = 46, scale = 1.0, region = "grove", reward = "Gorehorn's Crown", shards = 120, color = {0.5, 0.9, 0.4}},
  seraphine = {name = "Seraphine, the Fallen Choir", spr = "b_seraphine", hp = 1900, dmg = 18, speed = 105, r = 40, scale = 1.0, region = "cathedral", reward = "Seraphine's Broken Halo", shards = 180, color = {1, 0.85, 0.4}},
  vulkar = {name = "Vulkar, Warden of the Furnace", spr = "b_vulkar", hp = 2500, dmg = 24, speed = 100, r = 52, scale = 1.0, region = "ashen", reward = "Heart of the Furnace", shards = 240, color = {1, 0.5, 0.15}},
  rime = {name = "Queen Rime, Mistress of Cocytus", spr = "b_rime", hp = 2900, dmg = 26, speed = 115, r = 42, scale = 1.0, region = "frozen", reward = "Rimeheart Diadem", shards = 300, color = {0.6, 0.9, 1}},
  unblinking = {name = "The Unblinking, Eye of the Throne", spr = "b_unblinking", hp = 3800, dmg = 32, speed = 100, r = 50, scale = 1.0, region = "abyss", reward = "Eye of the Throne", shards = 450, color = {0.9, 0.3, 1}},
}

return E
