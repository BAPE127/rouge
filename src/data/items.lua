-- Equipment data: rarities, slots, base names, stat table, affixes, sets, uniques.
local I = {}
I.slots = {"weapon", "helm", "chest", "gloves", "boots", "amulet", "ring", "relic"}
I.slotName = {weapon = "Main Weapon", helm = "Helmet", chest = "Chest Armor", gloves = "Gloves", boots = "Boots", amulet = "Amulet", ring = "Ring", relic = "Magical Relic"}
I.slotIcon = {helm = "icon.helm", chest = "icon.chest", gloves = "icon.gloves", boots = "icon.boots", amulet = "icon.amulet", ring = "icon.ring", relic = "icon.relic"}

I.rarity = {
  {name = "Common", color = {0.78, 0.78, 0.82}, mul = 1.0, stats = 1, affixes = 0, weight = 60, glow = 0},
  {name = "Uncommon", color = {0.4, 0.9, 0.45}, mul = 1.25, stats = 2, affixes = 0, weight = 26, glow = 0.3},
  {name = "Rare", color = {0.35, 0.65, 1.0}, mul = 1.55, stats = 2, affixes = 1, weight = 10, glow = 0.5},
  {name = "Epic", color = {0.75, 0.4, 1.0}, mul = 1.9, stats = 3, affixes = 1, weight = 3.2, glow = 0.7},
  {name = "Legendary", color = {1.0, 0.65, 0.15}, mul = 2.4, stats = 3, affixes = 2, weight = 0.7, glow = 1.0, unique = true},
  {name = "Mythic", color = {1.0, 0.25, 0.45}, mul = 3.1, stats = 4, affixes = 2, weight = 0.12, glow = 1.3, unique = true, mythic = true},
}

-- stat key: base value at ilvl 1 / rarity 1, display
I.stat = {
  dmg = {base = 0.04, name = "Attack Damage", pct = true}, aspd = {base = 0.04, name = "Attack Speed", pct = true},
  crit = {base = 0.03, name = "Crit Chance", pct = true}, critdmg = {base = 0.09, name = "Crit Damage", pct = true},
  hp = {base = 12, name = "Max Health"}, def = {base = 4, name = "Defense"},
  dodgeDist = {base = 0.05, name = "Dodge Distance", pct = true}, dodgeCd = {base = 0.04, name = "Dodge Cooldown", pct = true, neg = true},
  magic = {base = 0.05, name = "Magic Damage", pct = true}, ultDmg = {base = 0.06, name = "Ultimate Damage", pct = true},
  ultRegen = {base = 0.05, name = "Ultimate Regen", pct = true}, lifesteal = {base = 0.008, name = "Lifesteal", pct = true},
  move = {base = 0.03, name = "Move Speed", pct = true}, stagger = {base = 0.05, name = "Stagger", pct = true},
}
I.pool = {
  weapon = {"dmg", "aspd", "crit", "critdmg", "lifesteal", "magic", "stagger"},
  helm = {"hp", "def", "magic", "ultRegen", "crit"},
  chest = {"hp", "def", "stagger", "lifesteal", "dodgeCd"},
  gloves = {"aspd", "crit", "dmg", "critdmg", "stagger"},
  boots = {"move", "dodgeDist", "dodgeCd", "def", "hp"},
  amulet = {"magic", "ultDmg", "ultRegen", "lifesteal", "hp"},
  ring = {"crit", "critdmg", "dmg", "lifesteal", "aspd", "ultRegen"},
  relic = {"ultRegen", "ultDmg", "magic", "dodgeCd", "hp", "move"},
}
I.bases = {
  weapon = {sword = {"Brand", "Longblade", "Runesword", "Falchion"}, greatsword = {"Claymore", "Zweihander", "Doomblade", "Executioner"}, dagger = {"Dirk", "Stiletto", "Fang", "Kris"},
            axe = {"Hatchet", "Cleaver", "Bearded Axe", "Headsman"}, spear = {"Pike", "Lance", "Glaive", "Javelin"}, scythe = {"Sickle", "Reaper", "Harvester", "Grim Scythe"}, staff = {"Wand", "Rod", "Scepter", "Quarterstaff"}},
  helm = {"Hood", "Cowl", "Helm", "Circlet", "Mask"}, chest = {"Jerkin", "Robe", "Cuirass", "Vestment", "Hauberk"}, gloves = {"Gloves", "Gauntlets", "Wraps", "Grips"},
  boots = {"Boots", "Greaves", "Sandals", "Treads"}, amulet = {"Amulet", "Pendant", "Talisman", "Locket"}, ring = {"Ring", "Band", "Signet", "Loop"}, relic = {"Relic", "Idol", "Reliquary", "Orb", "Totem"},
}
I.affix = {
  flaming = {name = "Flaming", desc = "Hits have a 20% chance to ignite", stats = {dmg = 0.5}},
  frosted = {name = "Frosted", desc = "Hits slow enemies by 25%", stats = {def = 0.5}},
  stormy = {name = "Stormy", desc = "Crits chain lightning to a nearby foe", stats = {crit = 0.5}},
  vampiric = {name = "Vampiric", desc = "+1.5% lifesteal, heal 1 HP on hit", stats = {lifesteal = 1.5}},
  runic = {name = "Runic", desc = "+12% ultimate energy regeneration", stats = {ultRegen = 2.4}},
  berserker = {name = "Berserker's", desc = "Up to +30% damage at low health", stats = {dmg = 0.4}},
  phantom = {name = "Phantom", desc = "+12% dodge distance, -8% dodge cooldown", stats = {dodgeDist = 2.4, dodgeCd = 2}},
  executioner = {name = "Executioner's", desc = "+35% damage to enemies below 30% health", stats = {critdmg = 0.5}},
  sturdy = {name = "Sturdy", desc = "+20 health, +6 defense", stats = {hp = 1.5, def = 1.5}},
  arcane = {name = "Arcane", desc = "+12% magic damage", stats = {magic = 2.4}},
  swift = {name = "Swift", desc = "+8% move and attack speed", stats = {move = 2.5, aspd = 1.5}},
  lucky = {name = "Fortunate", desc = "+25% shards and coins found", stats = {}},
}
I.affixOrder = {"flaming", "frosted", "stormy", "vampiric", "runic", "berserker", "phantom", "executioner", "sturdy", "arcane", "swift", "lucky"}

I.set = {
  embershroud = {name = "Embershroud Regalia", color = {1, 0.5, 0.2}, pieces = {helm = "Embershroud Hood", chest = "Embershroud Robe", gloves = "Embershroud Wraps", boots = "Embershroud Treads"},
    b2 = {desc = "+15% damage; fire damage on hit", stats = {dmg = 0.15}}, b4 = {desc = "Hits ignite; burning enemies explode on death", stats = {magic = 0.2}}},
  rimewarden = {name = "Rimewarden Plate", color = {0.5, 0.9, 1}, pieces = {helm = "Rimewarden Helm", chest = "Rimewarden Cuirass", gloves = "Rimewarden Gauntlets", boots = "Rimewarden Greaves"},
    b2 = {desc = "+25 defense", stats = {def = 25}}, b4 = {desc = "Hits slow; taking damage freezes nearby foes briefly", stats = {hp = 40}}},
  sylvan = {name = "Sylvan Stalker's Garb", color = {0.5, 0.9, 0.4}, pieces = {helm = "Sylvan Hood", chest = "Sylvan Jerkin", gloves = "Sylvan Grips", boots = "Sylvan Treads"},
    b2 = {desc = "+12% move speed, +10% crit", stats = {move = 0.12, crit = 0.10}}, b4 = {desc = "Regenerate health; dodge leaves a healing bloom", stats = {dodgeCd = 0.1}}},
  voidwalker = {name = "Voidwalker's Shroud", color = {0.8, 0.3, 1}, pieces = {helm = "Voidwalker Cowl", chest = "Voidwalker Shroud", gloves = "Voidwalker Wraps", boots = "Voidwalker Treads"},
    b2 = {desc = "+30% crit damage", stats = {critdmg = 0.3}}, b4 = {desc = "Dodging detonates shadow; +25% ultimate regen", stats = {ultRegen = 0.25}}},
  seraph = {name = "Seraph's Vestments", color = {1, 0.9, 0.5}, pieces = {helm = "Seraph Circlet", chest = "Seraph Vestment", gloves = "Seraph Gloves", boots = "Seraph Sandals"},
    b2 = {desc = "+25% ultimate damage", stats = {ultDmg = 0.25}}, b4 = {desc = "Ultimates cost 20% less energy; ultimates heal you", stats = {ultRegen = 0.2}}},
}
I.setOrder = {"embershroud", "rimewarden", "sylvan", "voidwalker", "seraph"}
I.regionSet = {grove = "sylvan", cathedral = "seraph", ashen = "embershroud", frozen = "rimewarden", abyss = "voidwalker"}

-- Unique effects (implemented in src/game/effects.lua). minRarity 5 = legendary, 6 = mythic.
I.unique = {
  {id = "stormcrown", slot = "helm", rarity = 5, name = "Stormcaller's Crown", desc = "Critical hits call down a lightning bolt on the target."},
  {id = "hollowbulwark", slot = "chest", rarity = 5, name = "Bulwark of the Hollow King", desc = "Taking damage releases a knockback shockwave (4s cooldown)."},
  {id = "frenzygrips", slot = "gloves", rarity = 5, name = "Gauntlets of Frenzy", desc = "Each hit grants +3% attack speed, stacking to 10 times."},
  {id = "ghostwind", slot = "boots", rarity = 5, name = "Boots of the Ghost Wind", desc = "Dodging leaves a phantom that strikes nearby foes; dodge distance +30%."},
  {id = "everflame", slot = "amulet", rarity = 5, name = "Amulet of Everflame", desc = "Ultimates leave a burning field; +20% ultimate damage."},
  {id = "echoring", slot = "ring", rarity = 5, name = "Ring of Echoes", desc = "15% chance for attacks to strike twice."},
  {id = "hourglass", slot = "relic", rarity = 5, name = "Hourglass of Ages", desc = "Perfect dodges slow time for 2s and refund all dodge charges."},
  {id = "soulrend", slot = "weapon", rarity = 5, name = "Soulrend", desc = "Kills restore 3% health and 8% ultimate energy."},
  {id = "dawnbreaker", slot = "weapon", rarity = 5, name = "Dawnbreaker", desc = "Combo finishers and charge attacks release a beam of dawnlight."},
  {id = "whisperfang", slot = "weapon", rarity = 5, name = "Whisperfang", desc = "Every 5th hit is a guaranteed critical hit."},
  {id = "worldeater", slot = "weapon", rarity = 6, name = "Worldeater", desc = "+40% damage. Slain enemies explode, damaging everything nearby."},
  {id = "runeborncrown", slot = "helm", rarity = 6, name = "Crown of the Runeborn", desc = "All equipped runes gain +1 rank; combos need no second rune."},
  {id = "heartstars", slot = "amulet", rarity = 6, name = "Heart of Stars", desc = "Ultimates cost half the energy. +30% ultimate regeneration."},
  {id = "eclipseband", slot = "ring", rarity = 6, name = "Eclipse Band", desc = "Ultimates are cast twice in a row (second at 60% power)."},
  {id = "lifeshard", slot = "chest", rarity = 6, name = "Lifeshard Aegis", desc = "Lethal damage is prevented once per run, restoring 50% health."},
  {id = "chronoboots", slot = "boots", rarity = 6, name = "Chronostep Greaves", desc = "Dodging has no cooldown for 1.5s after a perfect dodge; +25% move speed."},
  {id = "sovereign", slot = "relic", rarity = 6, name = "Sovereign Sigil", desc = "+25% to all damage; every 10s your next attack is a charged strike."},
}

return I
