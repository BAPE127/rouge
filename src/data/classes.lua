local C = {}
C.order = {"reaper", "runeblade", "shadowstalker", "warden"}

C.reaper = {
  name = "The Reaper", rig = "p_reaper", weapon = "scythe", ult = "bloodmoon", color = {0.7, 0.3, 1.0},
  desc = "Raven-hooded harvester. Heavy damage and lifesteal; thrives against crowds.",
  passive = "Soul Harvest: every 6th kill releases a healing burst. +10% lifesteal.",
  base = {hp = 100, dmg = 0.10, lifesteal = 0.10, move = 0}, ultGain = 1.0, speed = 245,
}
C.runeblade = {
  name = "The Runeblade", rig = "p_runeblade", weapon = "sword", ult = "cataclysm", color = {0.35, 0.85, 1.0},
  desc = "Fox duelist balancing blade and spell. Builds ultimate energy fastest.",
  passive = "Runic Flow: +35% ultimate energy gain; dodging grants a little energy.",
  base = {hp = 100, magic = 0.10}, ultGain = 1.35, speed = 255,
}
C.shadowstalker = {
  name = "The Shadowstalker", rig = "p_shadowstalker", weapon = "dagger", ult = "singularity", color = {0.9, 0.35, 0.9},
  desc = "Cat assassin. Blistering attack speed, deadly crits and superior dodging.",
  passive = "Umbral Step: +3 dodge charges at start, +40% crit damage, 20% faster dodge recharge.",
  base = {hp = 85, crit = 0.10, critdmg = 0.4, aspd = 0.10, dodgeCd = 0.2}, ultGain = 1.0, speed = 275, extraDodge = 1,
}
C.warden = {
  name = "The Warden", rig = "p_warden", weapon = "greatsword", ult = "worldbreaker", color = {1.0, 0.8, 0.4},
  desc = "Armoured bear. Huge health and stagger, slow but crushing swings.",
  passive = "Unyielding: +60 max health, +20 defense, +50% stagger. Heavy hits cannot be flinched.",
  base = {hp = 160, def = 20, stagger = 0.5}, ultGain = 0.9, speed = 225, superArmor = true,
}

return C
