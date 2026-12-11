-- The ten Forms of the Warrior of Heaven. "Classes" are the forms: the hero begins as a mortal Prophet and
-- evolves through the angelic hierarchy as XP is earned and trials (boss kills / victories) are completed.
-- Each form entry doubles as the class table the rest of the game reads (base stats, weapon, ultimate, rig...).
--   xp     : total XP needed      req : extra gameplay trial {boss=id} | {wins=n} | {runs=n}
--   skills : 3 learnable skills (stats / flags). Skills of every form up to the selected one are active.
local C = {}
C.order = {"prophet", "angel", "archangel", "principality", "power", "virtue", "dominion", "thrones", "cherubim", "seraphim"}

local function F(id, d) d.id = id C[id] = d end

F("prophet", {
  name = "Prophet", title = "The Mortal Vessel", rig = "p_form0", weapon = "sword", ult = "inferno", color = {0.85, 0.7, 0.45},
  glow = {1, 0.85, 0.5, 0.0}, xp = 0,
  desc = "A mortal chosen by Heaven. Ragged, weary, and armed only with faith - but the Light has already begun to answer.",
  passive = "Faith: every kill restores 1 health.",
  base = {hp = 85, dmg = 0, crit = 0.0}, ultGain = 1.0, speed = 235, flags = {killHeal = 1},
  skills = {
    {id = "p_zeal", name = "Zeal", desc = "+8% damage.", cost = 1, stats = {dmg = 0.08}},
    {id = "p_road", name = "Pilgrim's Road", desc = "+15 max health, +4% movement.", cost = 2, stats = {hp = 15, move = 0.04}},
    {id = "p_vision", name = "Vision", desc = "+5% crit chance, +10% ultimate charge.", cost = 3, stats = {crit = 0.05, ultRegen = 0.10}},
  },
})
F("angel", {
  name = "Angel", title = "Messenger of the Light", rig = "p_form1", weapon = "sword", ult = "judgment", color = {1, 0.92, 0.6},
  glow = {1, 0.92, 0.6, 0.18}, xp = 120, req = {runs = 1}, reqText = "Complete a descent into the Depths.",
  desc = "The first wings unfurl. A halo kindles above a brow once wracked with doubt.",
  passive = "Divine Grace: +1 dodge charge and slow health regeneration.",
  base = {hp = 100, dmg = 0.03}, ultGain = 1.05, speed = 245, extraDodge = 1, flags = {h_regen = 1},
  skills = {
    {id = "a_step", name = "Featherstep", desc = "+10% dodge distance, faster dodge recharge.", cost = 1, stats = {dodgeDist = 0.10, dodgeCd = -0.05}},
    {id = "a_lance", name = "Lance of Light", desc = "Critical hits call down a bolt of holy light.", cost = 2, flags = {h_smite = 1}},
    {id = "a_mend", name = "Mending Wings", desc = "+20% healing, regenerate faster.", cost = 3, stats = {healing = 0.2}, flags = {h_regen = 1}},
  },
})
F("archangel", {
  name = "Archangel", title = "Captain of the Host", rig = "p_form2", weapon = "greatsword", ult = "cataclysm", color = {0.8, 0.88, 1},
  glow = {0.85, 0.9, 1, 0.2}, xp = 350, req = {boss = "stag"}, reqText = "Slay the Antlered Guardian of the Grove.",
  desc = "Steel-white plate and great wings. Heaven's generals do not retreat.",
  passive = "Righteous Fury: critical hits smite foes; +25% ultimate charge.",
  base = {hp = 120, dmg = 0.06, crit = 0.03}, ultGain = 1.25, speed = 250, flags = {h_smite = 1},
  skills = {
    {id = "r_valor", name = "Valor", desc = "+12% damage.", cost = 1, stats = {dmg = 0.12}},
    {id = "r_host", name = "Call the Host", desc = "+20% ultimate charge rate.", cost = 2, stats = {ultRegen = 0.20}},
    {id = "r_fervor", name = "Holy Fervor", desc = "Kills stack bonus damage for a few seconds.", cost = 3, flags = {h_fervor = 1}},
  },
})
F("principality", {
  name = "Principality", title = "Guardian of Nations", rig = "p_form3", weapon = "spear", ult = "spear", color = {1, 0.82, 0.3},
  glow = {1, 0.82, 0.3, 0.22}, xp = 700, req = {boss = "seraphine"}, reqText = "Silence the Mother of the Hollow Cathedral.",
  desc = "A golden crown settles on the brow. Mortal kingdoms once knelt to this light.",
  passive = "Sacred Ward: dodging raises a ward of light that absorbs damage.",
  base = {hp = 140, dmg = 0.08, def = 6}, ultGain = 1.0, speed = 250, flags = {h_aegis = 1},
  skills = {
    {id = "pr_aegis", name = "Aegis", desc = "Wards from dodging are stronger.", cost = 1, flags = {h_aegis = 1}},
    {id = "pr_plate", name = "Gilded Plate", desc = "+25 max health, +8 defense.", cost = 2, stats = {hp = 25, def = 8}},
    {id = "pr_oath", name = "Oath of Dawn", desc = "+10% ultimate damage, +10% magic damage.", cost = 3, stats = {ultDmg = 0.10, magic = 0.10}},
  },
})
F("power", {
  name = "Power", title = "Warrior of the Firmament", rig = "p_form4", weapon = "axe", ult = "worldbreaker", color = {0.7, 0.78, 0.95},
  glow = {0.8, 0.85, 1, 0.22}, xp = 1200, req = {boss = "vulkar"}, reqText = "Cast down the Lord of the Ashen Depths.",
  desc = "Armoured in star-forged plate. The Powers hold the line against Hell's hordes.",
  passive = "Bulwark of Heaven: cannot be flinched by heavy hits; every 6th strike releases a holy nova.",
  base = {hp = 170, dmg = 0.10, def = 12, stagger = 0.4}, ultGain = 0.95, speed = 240, superArmor = true, flags = {h_nova = 1},
  skills = {
    {id = "pw_might", name = "Might", desc = "+12% damage, +20% stagger.", cost = 1, stats = {dmg = 0.12, stagger = 0.2}},
    {id = "pw_wrath", name = "Wrathful Nova", desc = "Holy novas burst more often.", cost = 2, flags = {h_nova = 1}},
    {id = "pw_bulwark", name = "Unbroken", desc = "+15 defense, +30 max health.", cost = 3, stats = {def = 15, hp = 30}},
  },
})
F("virtue", {
  name = "Virtue", title = "Bringer of Miracles", rig = "p_form5", weapon = "staff", ult = "bloodmoon", color = {1, 0.97, 0.8},
  glow = {1, 0.97, 0.8, 0.28}, xp = 1900, req = {boss = "rime"}, reqText = "Shatter the Warden of the Frozen Reliquary.",
  desc = "Radiance made flesh. Where Virtue walks, wounds close and the dying rise.",
  passive = "Miracle: each kill heals; +6% lifesteal.",
  base = {hp = 190, dmg = 0.10, lifesteal = 0.06, magic = 0.15}, ultGain = 1.1, speed = 255, flags = {killHeal = 2},
  skills = {
    {id = "v_mercy", name = "Mercy", desc = "+5% lifesteal.", cost = 1, stats = {lifesteal = 0.05}},
    {id = "v_miracle", name = "Second Miracle", desc = "Once per run, rise from death with 40% health.", cost = 2, flags = {phoenix = 1}},
    {id = "v_radiance", name = "Radiance", desc = "+10% magic, +15% ultimate damage.", cost = 3, stats = {magic = 0.10, ultDmg = 0.15}},
  },
})
F("dominion", {
  name = "Dominion", title = "Sovereign of Heaven's Law", rig = "p_form6", weapon = "scythe", ult = "fracture", color = {0.55, 0.65, 1},
  glow = {0.6, 0.7, 1, 0.3}, xp = 2800, req = {boss = "unblinking"}, reqText = "Close the Unblinking Eye in the Abyssal Sanctum.",
  desc = "Robed in sapphire and gold. Dominions command the angelic orders - and the flow of time itself.",
  passive = "Sovereign Authority: +35% damage against foes below 30% health.",
  base = {hp = 210, dmg = 0.12, aspd = 0.08, crit = 0.05}, ultGain = 1.15, speed = 255, flags = {h_judgement = 1},
  skills = {
    {id = "d_command", name = "Command", desc = "+10% attack speed.", cost = 1, stats = {aspd = 0.10}},
    {id = "d_judge", name = "Final Judgement", desc = "Wounded foes take even more damage.", cost = 2, flags = {h_judgement = 1}},
    {id = "d_throne", name = "Crown of Law", desc = "+25% critical damage.", cost = 3, stats = {critdmg = 0.25}},
  },
})
F("thrones", {
  name = "Thrones", title = "Wheels of Judgement", rig = "p_form7", weapon = "greatsword", ult = "eclipse", color = {1, 0.78, 0.35},
  glow = {1, 0.8, 0.4, 0.38}, xp = 4000, req = {wins = 1}, reqText = "Conquer the Abyss and return in glory.",
  desc = "Living wheels of fire turn behind the armoured form. The Thrones are the seat of divine justice.",
  passive = "Consecration: dodging scorches the ground with holy fire.",
  base = {hp = 240, dmg = 0.15, def = 18, stagger = 0.3}, ultGain = 1.0, speed = 250, flags = {h_consecrate = 1},
  skills = {
    {id = "t_sanct", name = "Sanctified Ground", desc = "Consecrated fire burns hotter.", cost = 1, flags = {h_consecrate = 1}},
    {id = "t_weight", name = "Weight of Judgement", desc = "+15% damage, +30% stagger.", cost = 2, stats = {dmg = 0.15, stagger = 0.3}},
    {id = "t_justice", name = "Righteous Hymn", desc = "+15% ultimate charge, +10 defense.", cost = 3, stats = {ultRegen = 0.15, def = 10}},
  },
})
F("cherubim", {
  name = "Cherubim", title = "The All-Seeing", rig = "p_form8", weapon = "dagger", ult = "storm", color = {0.6, 0.7, 1},
  glow = {0.6, 0.75, 1, 0.42}, xp = 5600, req = {wins = 3}, reqText = "Win three descents.",
  desc = "Wings studded with unblinking eyes. Nothing in Hell can hide from the Cherubim.",
  passive = "All-Seeing: +15% crit chance; critical hits arc lightning between foes.",
  base = {hp = 260, dmg = 0.15, crit = 0.15, aspd = 0.1}, ultGain = 1.2, speed = 265, flags = {h_chain = 1},
  skills = {
    {id = "c_eyes", name = "Unblinking", desc = "+10% crit chance, +30% critical damage.", cost = 1, stats = {crit = 0.10, critdmg = 0.30}},
    {id = "c_wheel", name = "Wheel Within Wheel", desc = "Holy lightning chains further.", cost = 2, flags = {h_chain = 1}},
    {id = "c_swift", name = "Swift as Thought", desc = "+8% movement, +10% dodge distance.", cost = 3, stats = {move = 0.08, dodgeDist = 0.10}},
  },
})
F("seraphim", {
  name = "Seraphim", title = "The Burning One", rig = "p_form9", weapon = "sword", ult = "singularity", color = {1, 0.75, 0.25},
  glow = {1, 0.7, 0.3, 0.55}, xp = 7500, req = {wins = 5}, reqText = "Win five descents.",
  desc = "Six wings of white flame. The highest order of Heaven - a living fire that Hell cannot endure.",
  passive = "Burning Ones: every strike sets foes ablaze and releases holy novas.",
  base = {hp = 300, dmg = 0.22, crit = 0.10, aspd = 0.12, magic = 0.2}, ultGain = 1.3, speed = 270, flags = {alwaysBurn = 1, h_nova = 1},
  skills = {
    {id = "s_flame", name = "Cleansing Flame", desc = "Burning foes take 15% more damage from you.", cost = 1, stats = {dmg = 0.15}},
    {id = "s_hymn", name = "Hymn of Ruin", desc = "+25% ultimate damage and charge rate.", cost = 2, stats = {ultDmg = 0.25, ultRegen = 0.25}},
    {id = "s_dawn", name = "Endless Dawn", desc = "+15% damage, +10% attack speed.", cost = 3, stats = {dmg = 0.15, aspd = 0.10}},
  },
})

-- helpers -------------------------------------------------
C.skillById = {}
for i, id in ipairs(C.order) do
  C[id].index = i
  for _, s in ipairs(C[id].skills) do s.form = id C.skillById[s.id] = s end
end

return C
