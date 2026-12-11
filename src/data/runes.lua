-- Elemental runes (ranks 1-3) and rare combinations. Effects are implemented in src/game/runes.lua
local R = {}
R.order = {"fire", "ice", "lightning", "blood", "shadow", "arcane", "celestial", "nature"}
R.def = {
  fire = {name = "Rune of Embers", color = {1, 0.5, 0.15}, unlock = 0, desc = function(r) return string.format("Attacks have %d%% chance to ignite (burn %d dmg/s).", 10 + r * 10, 4 + r * 3) end},
  ice = {name = "Rune of Rime", color = {0.5, 0.9, 1}, unlock = 0, desc = function(r) return string.format("Attacks slow enemies by %d%% (%d%% to freeze).", 20 + r * 10, 2 + r * 3) end},
  lightning = {name = "Rune of Storms", color = {1, 0.95, 0.4}, unlock = 0, desc = function(r) return string.format("Critical hits chain lightning to %d foes.", 1 + r) end},
  blood = {name = "Rune of Blood", color = {0.95, 0.15, 0.3}, unlock = 0, desc = function(r) return string.format("Heal for %d%% of damage dealt.", r * 2) end},
  shadow = {name = "Rune of Umbra", color = {0.7, 0.35, 1}, unlock = 250, desc = function(r) return string.format("Dodging leaves a shadow explosion (%d dmg).", 18 + r * 14) end},
  arcane = {name = "Rune of Arcana", color = {0.5, 0.55, 1}, unlock = 250, desc = function(r) return string.format("+%d%% magic damage; spells and specials recharge faster.", r * 12) end},
  celestial = {name = "Rune of Dawn", color = {1, 0.9, 0.5}, unlock = 400, desc = function(r) return string.format("+%d%% ultimate damage and energy gain.", r * 15) end},
  nature = {name = "Rune of Growth", color = {0.5, 0.9, 0.4}, unlock = 400, desc = function(r) return string.format("Regenerate %d health every 3 seconds.", r * 2) end},
}
-- combos: key "a+b" with a<b alphabetically
R.combos = {
  ["fire+ice"] = {name = "Steam Burst", desc = "Ignited & slowed foes erupt in scalding steam (AoE) every few hits."},
  ["ice+lightning"] = {name = "Shatterstorm", desc = "Frozen enemies shatter when shocked, damaging neighbours."},
  ["blood+shadow"] = {name = "Nightfeast", desc = "Shadow explosions heal you."},
  ["fire+nature"] = {name = "Wildfire", desc = "Burning enemies spread fire to nearby foes and you regenerate faster."},
  ["arcane+celestial"] = {name = "Starforged", desc = "Ultimates cast a second, smaller echo."},
  ["fire+lightning"] = {name = "Thunderfire", desc = "Burning enemies are struck by lightning periodically."},
  ["blood+nature"] = {name = "Lifebloom", desc = "Every kill heals; healing over max health becomes a shield."},
  ["celestial+lightning"] = {name = "Judgement Bolt", desc = "Critical hits call down bolts from above."},
}
return R
