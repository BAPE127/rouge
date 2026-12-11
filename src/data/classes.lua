local C = {}
C.order = {"reaper", "runeblade", "shadowstalker", "warden", "tempest", "vanguard"}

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

C.tempest = {
  name = "The Tempest", rig = "p_tempest", weapon = "staff", ult = "storm", color = {1.0, 0.9, 0.4},
  desc = "Owl stormcaller. Fragile, but every spell hits harder and recovers sooner.",
  passive = "Arcane Surge: +25% magic damage; weapon specials recharge 40% faster; kills restore a little ultimate energy.",
  base = {hp = 80, magic = 0.25}, ultGain = 1.15, speed = 250, specialHaste = 0.4, killUlt = 1.5,
  unlockHint = "Defeat Mother Seraphine in the Hollow Cathedral.",
}
C.vanguard = {
  name = "The Vanguard", rig = "p_vanguard", weapon = "spear", ult = "spear", color = {1.0, 0.45, 0.35},
  desc = "Boar lancer. Fights in motion: every dodge fuels a devastating counter-charge.",
  passive = "Momentum: dodging grants +30% damage for 2.5 seconds; +20% stagger.",
  base = {hp = 115, dmg = 0.08, stagger = 0.2, move = 0.04}, ultGain = 1.0, speed = 255, momentum = 2.5,
  unlockHint = "Defeat Vulkar in the Ashen Depths.",
}

return C
