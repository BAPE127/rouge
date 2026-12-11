-- Run boons (temporary upgrades), relics, and permanent (meta) upgrades.
local B = {}
-- boon: id, name, desc, kind ("stat"|"weapon"|"ability"), rarity 1-3 scaling, stats per stack or flag
B.boons = {
  {id = "b_might", name = "Might of the Fallen", kind = "stat", desc = "+12% attack damage", stats = {dmg = 0.12}},
  {id = "b_haste", name = "Quickened Pulse", kind = "stat", desc = "+10% attack speed", stats = {aspd = 0.10}},
  {id = "b_keen", name = "Keen Eye", kind = "stat", desc = "+8% crit chance", stats = {crit = 0.08}},
  {id = "b_ruin", name = "Ruinous Strikes", kind = "stat", desc = "+25% crit damage", stats = {critdmg = 0.25}},
  {id = "b_vigor", name = "Vigor", kind = "stat", desc = "+30 max health (and heal 30)", stats = {hp = 30}, heal = 30},
  {id = "b_ward", name = "Bone Ward", kind = "stat", desc = "+10 defense", stats = {def = 10}},
  {id = "b_fleet", name = "Fleetfoot", kind = "stat", desc = "+10% movement speed", stats = {move = 0.10}},
  {id = "b_slip", name = "Slipstream", kind = "stat", desc = "+20% dodge distance, -10% dodge cooldown", stats = {dodgeDist = 0.2, dodgeCd = 0.1}},
  {id = "b_leech", name = "Crimson Thirst", kind = "stat", desc = "+4% lifesteal", stats = {lifesteal = 0.04}},
  {id = "b_arcana", name = "Surging Arcana", kind = "stat", desc = "+20% magic damage", stats = {magic = 0.20}},
  {id = "b_rune", name = "Runic Resonance", kind = "stat", desc = "+25% ultimate energy gain", stats = {ultRegen = 0.25}},
  {id = "b_wrath", name = "Ultimate Wrath", kind = "stat", desc = "+25% ultimate damage", stats = {ultDmg = 0.25}},
  {id = "b_break", name = "Stagger Break", kind = "stat", desc = "+40% stagger", stats = {stagger = 0.4}},
  {id = "a_perfect", name = "Perfect Rhythm", kind = "ability", flag = "perfectUlt", desc = "Perfect dodges grant ultimate energy and brief slow-motion"},
  {id = "a_dodgeboom", name = "Blast Step", kind = "ability", flag = "dodgeBoom", desc = "Dodging detonates a small explosion at your start point"},
  {id = "a_special", name = "Overflowing Power", kind = "ability", flag = "specialCd", desc = "Special attack cooldown -30%"},
  {id = "a_thirdhit", name = "Thunderclap", kind = "ability", flag = "thirdShock", desc = "Every third hit releases a shock that zaps nearby enemies"},
  {id = "a_killheal", name = "Feast of Victors", kind = "ability", flag = "killHeal", desc = "Kills restore 2 health"},
  {id = "a_coins", name = "Gilded Blade", kind = "ability", flag = "goldRush", desc = "+50% coin drops"},
  {id = "a_combat", name = "Battle Trance", kind = "ability", flag = "trance", desc = "+3% damage per enemy alive (max +24%)"},
  {id = "a_ultstart", name = "Primed Rune", kind = "ability", flag = "ultStart", desc = "Start each room with 25% ultimate energy"},
  -- weapon-specific enhancements (unique upgrade paths per weapon class)
  {id = "w_sword1", name = "Edge Wave", kind = "weapon", weapon = "sword", flag = "swordWave", desc = "Sword finisher launches a piercing wave"},
  {id = "w_sword2", name = "Whirling Edge", kind = "weapon", weapon = "sword", flag = "swordSpin", desc = "Charged spin strikes twice and is 25% larger"},
  {id = "w_gs1", name = "Aftershock", kind = "weapon", weapon = "greatsword", flag = "gsAfter", desc = "Seismic Slam and overhead strike trigger a second quake"},
  {id = "w_gs2", name = "Bulwark Stance", kind = "weapon", weapon = "greatsword", flag = "gsBlock", desc = "Take 40% less damage while charging or attacking"},
  {id = "w_dg1", name = "Venom Edge", kind = "weapon", weapon = "dagger", flag = "dgVenom", desc = "Daggers and knives poison enemies"},
  {id = "w_dg2", name = "Blink Strike", kind = "weapon", weapon = "dagger", flag = "dgBlink", desc = "Dodging through enemies damages them and grants a free crit"},
  {id = "w_axe1", name = "Rend", kind = "weapon", weapon = "axe", flag = "axeRend", desc = "Armor-breaking hits cause bleeding"},
  {id = "w_axe2", name = "Executioner's Edge", kind = "weapon", weapon = "axe", flag = "axeExec", desc = "Axe finisher deals triple damage to enemies below 40% health"},
  {id = "w_sp1", name = "Stormtip", kind = "weapon", weapon = "spear", flag = "spearStorm", desc = "Thrusts crackle with chain lightning"},
  {id = "w_sp2", name = "Impale", kind = "weapon", weapon = "spear", flag = "spearImpale", desc = "Spear rush pins enemies for bonus damage; +20% spear damage"},
  {id = "w_sc1", name = "Soul Siphon", kind = "weapon", weapon = "scythe", flag = "scytheSiphon", desc = "Scythe hits heal for double lifesteal"},
  {id = "w_sc2", name = "Deathbloom", kind = "weapon", weapon = "scythe", flag = "scytheBloom", desc = "Enemies slain by the scythe explode in dark energy"},
  {id = "w_st1", name = "Overcharge", kind = "weapon", weapon = "staff", flag = "staffChain", desc = "Charged orbs chain lightning to nearby enemies"},
  {id = "w_st2", name = "Prismatic Bolts", kind = "weapon", weapon = "staff", flag = "staffPrism", desc = "Bolts pierce one enemy and gain +25% damage"},
}

B.relics = {
  {id = "r_phoenix", name = "Phoenix Feather", desc = "Revive once with 40% health.", flag = "phoenix"},
  {id = "r_magnet", name = "Magnetic Seal", desc = "Pickups fly to you from across the room.", flag = "magnet"},
  {id = "r_glass", name = "Glass Heart", desc = "+45% damage, -30% max health.", stats = {dmg = 0.45, hpMul = -0.3}},
  {id = "r_ember", name = "Burning Brand", desc = "Your attacks always ignite enemies.", flag = "alwaysBurn"},
  {id = "r_ouro", name = "Ouroboros Ring", desc = "+60% ultimate energy gain.", stats = {ultRegen = 0.6}},
  {id = "r_vampiric", name = "Chalice of Ruin", desc = "+8% lifesteal; max health -10%.", stats = {lifesteal = 0.08, hpMul = -0.1}},
  {id = "r_clover", name = "Four-Leaf Rune", desc = "+15% crit chance, +30% rarer loot.", stats = {crit = 0.15}, flag = "lucky"},
  {id = "r_bell", name = "Dread Bell", desc = "Elites and bosses take +25% damage.", flag = "bossBane"},
  {id = "r_stone", name = "Resonance Stone", desc = "Perfect dodges and kills charge ultimate +50% faster.", stats = {ultRegen = 0.3}},
  {id = "r_ironhide", name = "Ironhide Idol", desc = "+30 defense, -10% move speed.", stats = {def = 30, move = -0.1}},
}

-- Permanent upgrades bought with Soul Shards at the Upgrade Shrine. cost = base + step*level
B.meta = {
  {id = "m_hp", name = "Vital Essence", desc = "+8 starting max health per rank", max = 10, cost = 40, step = 28, stats = {hp = 8}},
  {id = "m_dmg", name = "Warrior's Oath", desc = "+3% damage per rank", max = 10, cost = 50, step = 34, stats = {dmg = 0.03}},
  {id = "m_heal", name = "Mending Light", desc = "+10% healing effectiveness per rank", max = 5, cost = 60, step = 55, stats = {healing = 0.10}},
  {id = "m_gold", name = "Merchant's Favor", desc = "+60 starting coins per rank", max = 5, cost = 45, step = 40, startGold = 60},
  {id = "m_crit", name = "Eagle Sigil", desc = "+1.5% crit chance per rank", max = 8, cost = 55, step = 36, stats = {crit = 0.015}},
  {id = "m_dodge", name = "Windwalker", desc = "-3% dodge cooldown & +3% distance per rank", max = 6, cost = 55, step = 44, stats = {dodgeCd = 0.03, dodgeDist = 0.03}},
  {id = "m_ult", name = "Runic Attunement", desc = "+6% ultimate energy gain per rank", max = 8, cost = 60, step = 40, stats = {ultRegen = 0.06}},
  {id = "m_def", name = "Hardened Hide", desc = "+3 defense per rank", max = 8, cost = 45, step = 32, stats = {def = 3}},
  {id = "m_gear", name = "Armory Blessing", desc = "Starting gear rarity chance up per rank (new runs grant a bonus item)", max = 3, cost = 120, step = 120, gear = true},
  {id = "m_perfect", name = "Perfect Dodge Mastery", desc = "Unlocks perfect-dodge rewards (energy + slow-mo). Rank 2: +damage after.", max = 2, cost = 150, step = 180, perfect = true},
  {id = "m_revive", name = "Spirit Anchor", desc = "Start each run with one potion of healing per rank", max = 3, cost = 100, step = 90, potion = true},
}
B.byId, B.relicById, B.metaById = {}, {}, {}
for _, b in ipairs(B.boons) do B.byId[b.id] = b end
for _, r in ipairs(B.relics) do B.relicById[r.id] = r end
for _, m in ipairs(B.meta) do B.metaById[m.id] = m end
return B
