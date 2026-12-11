-- Run state: everything that lives for one dungeon run (and helpers that bridge to persistent save data).
local U = require("src.core.util")
local FX = require("src.core.fx")
local AU = require("src.core.audio")
local save = require("src.core.save")
local Items = require("src.data.items")
local Boons = require("src.data.boons")
local Classes = require("src.data.classes")
local Enemies = require("src.data.enemies")
local Loot = require("src.game.loot")

local Run = {}
Run.__index = Run

-- persistent loadout helpers ------------------------------------------------------
function Run.findItem(id)
  for _, it in ipairs(save.data.stash) do if it.id == id then return it end end
end
-- the hero keeps one loadout across every form
local HERO = "hero"
function Run.loadout(classId)
  local eq = save.data.equipped[HERO]
  if not eq then eq = {} save.data.equipped[HERO] = eq end
  local out = {}
  for slot, id in pairs(eq) do
    local it = Run.findItem(id)
    if it then out[slot] = it else eq[slot] = nil end
  end
  return out
end
function Run.equip(classId, item)
  local eq = save.data.equipped[HERO] or {}
  save.data.equipped[HERO] = eq
  eq[item.slot] = item.id
end
function Run.unequip(classId, slot) if save.data.equipped[HERO] then save.data.equipped[HERO][slot] = nil end end
function Run.isEquipped(it)
  for _, eq in pairs(save.data.equipped) do if eq[it.slot] == it.id then return true end end
  return false
end
function Run.ensureStarterWeapon(classId)
  local cls = Classes[classId]
  local eq = Run.loadout(classId)
  if not eq.weapon then
    local it = Loot.newItem(nil, {slot = "weapon", kind = save.data.weaponChoice[classId] or cls.weapon, rarity = 1, ilvl = 1})
    it.name = "Starter " .. require("src.data.weapons")[it.kind].short
    table.insert(save.data.stash, it)
    Run.equip(classId, it)
  end
end

function Run.new(classId, regionId, opts)
  opts = opts or {}
  local self = setmetatable({}, Run)
  Run.ensureStarterWeapon(classId)
  self.class = classId
  self.cls = Classes[classId]
  self.equipped = Run.loadout(classId)
  local wi = self.equipped.weapon
  self.weaponKind = wi and wi.kind or self.cls.weapon
  self.ult = save.data.ultChoice[classId] or self.cls.ult
  if not save.data.ultUnlocked[self.ult] then self.ult = self.cls.ult end
  self.region = regionId
  self.regionIdx = 1
  for i, r in ipairs(Enemies.regions) do if r == regionId then self.regionIdx = i end end
  self.startRegionIdx = self.regionIdx
  self.boons, self.relics, self.runes = {}, {}, {}
  self.coins = 0
  for _, m in ipairs(Boons.meta) do if m.startGold then self.coins = self.coins + m.startGold * (save.data.upgrades[m.id] or 0) end end
  self.shards = 0
  self.potions = (save.data.upgrades.m_revive or 0)
  self.kills = 0
  self.layer = 0
  self.depth = (self.regionIdx - 1) * 7
  self.ilvl = 1 + self.depth
  self.stats = {rooms = 0, dmgTaken = 0, ults = 0, items = 0, time = 0}
  self.time = 0
  self.seed = os.time() + math.random(1, 99999)
  self.rng = U.rng(self.seed)
  self.lootRng = U.rng(self.seed + 7)
  for _, id in ipairs(save.data.runeStart or {}) do if save.data.runeUnlocked[id] then self.runes[id] = (self.runes[id] or 0) + 1 end end
  self.hp = nil
  self.dmgMul = 1
  self.found = {}   -- items found this run (for summary)
  -- armory blessing: bonus starting item
  local gl = save.data.upgrades.m_gear or 0
  if gl > 0 and not opts.hub then
    local it = Loot.newItem(self.lootRng, {ilvl = 1, minRarity = 1 + gl, bonus = 0.2})
    table.insert(save.data.stash, it)
    if not self.equipped[it.slot] then Run.equip(classId, it) self.equipped[it.slot] = it end
    self.found[#self.found + 1] = it
  end
  return self
end

function Run:setDepth(layer)
  self.layer = layer
  self.depth = (self.regionIdx - 1) * 7 + layer
  self.ilvl = 1 + self.depth
  self.dmgMul = 1 + self.depth * 0.07
end
function Run:diff()
  local d = self.depth
  return {hp = 1 + d * 0.12 + d * d * 0.0012, dmg = 1 + d * 0.055}
end

function Run:addCoins(n) self.coins = self.coins + n end
function Run:addShards(n) self.shards = self.shards + n end

function Run:giveItem(it)
  local stash = save.data.stash
  if #stash >= 120 then
    -- stash full: salvage the lowest-scored unequipped item
    local worst, wi
    for i, s in ipairs(stash) do if not Run.isEquipped(s) and (not worst or Loot.itemScore(s) < Loot.itemScore(worst)) then worst, wi = s, i end end
    if worst then table.remove(stash, wi) save.data.embers = save.data.embers + Loot.salvageValue(worst) end
  end
  table.insert(stash, it)
  self.found[#self.found + 1] = it
  self.stats.items = self.stats.items + 1
  local rd = Items.rarity[it.rarity]
  FX.number(self.player and self.player.x or 640, (self.player and self.player.y or 360) - 80, it.name, rd.color, it.rarity >= 4)
  AU.sfx(it.rarity >= 5 and "loot_legendary" or (it.rarity >= 3 and "loot_rare" or "coin"), 0.9)
  if it.rarity >= 5 then save.data.stats.legendaries = save.data.stats.legendaries + 1 end
  -- auto-equip into empty slot
  if not self.equipped[it.slot] and not (it.slot == "weapon") then
    Run.equip(self.class, it) self.equipped[it.slot] = it
    if self.player then self.player:refresh() end
  end
  self.lastFound = it
  self.banner = {text = rd.name .. ": " .. it.name, color = rd.color, t = 3}
end

function Run:addRune(id)
  self.runes[id] = math.min(3, (self.runes[id] or 0) + 1)
  AU.sfx("rune_combo", 0.8)
  local Runes = require("src.data.runes")
  FX.number(self.player.x, self.player.y - 90, Runes.def[id].name .. " " .. self.runes[id], Runes.def[id].color, true)
  self.banner = {text = Runes.def[id].name .. " (rank " .. self.runes[id] .. ")", color = Runes.def[id].color, t = 3}
  self.player:refresh()
  -- announce combos
  for key, c in pairs(Runes.combos) do
    local a, b = key:match("^(%w+)%+(%w+)$")
    if self.runes[a] and self.runes[b] and not (self.combosSeen and self.combosSeen[key]) then
      self.combosSeen = self.combosSeen or {}
      self.combosSeen[key] = true
      self.banner = {text = "RUNE COMBINATION: " .. c.name .. "!", color = {1, 0.9, 0.5}, t = 4}
      FX.flash({1, 0.9, 0.5}, 0.4, 2)
      AU.sfx("rune_combo", 1)
    end
  end
end

function Run:addBoon(id)
  self.boons[id] = (self.boons[id] or 0) + 1
  local b = Boons.byId[id]
  self.player:refresh()
  if b and b.heal then self.player:heal(b.heal) end
  AU.sfx("upgrade", 0.8)
  self.banner = {text = b.name, color = {0.7, 0.9, 1}, t = 2.5}
end
function Run:addRelic(id)
  self.relics[id] = true
  self.player:refresh()
  if Boons.relicById[id].stats and Boons.relicById[id].stats.hpMul then self.player.hp = math.min(self.player.hp, self.player.maxhp) end
  AU.sfx("loot_epic", 1)
  self.banner = {text = Boons.relicById[id].name, color = {1, 0.8, 0.4}, t = 3}
end

-- random choices ------------------------------------------------------------------
function Run:boonChoices(n)
  local pool = {}
  for _, b in ipairs(Boons.boons) do
    local ok = true
    if b.kind == "weapon" and b.weapon ~= self.weaponKind then ok = false end
    if (self.boons[b.id] or 0) >= (b.kind == "weapon" and 1 or (b.kind == "ability" and 1 or 4)) then ok = false end
    if ok then pool[#pool + 1] = b end
  end
  self.rng:shuffle(pool)
  local out = {}
  -- guarantee a weapon enhancement option sometimes
  for _, b in ipairs(pool) do if b.kind == "weapon" and self.rng:chance(0.45) and #out < 1 then out[#out + 1] = b end end
  for _, b in ipairs(pool) do if #out < n and not U.contains(out, b) then out[#out + 1] = b end end
  return out
end
function Run:relicChoices(n)
  local pool = {}
  for _, r in ipairs(Boons.relics) do if not self.relics[r.id] then pool[#pool + 1] = r end end
  self.rng:shuffle(pool)
  local out = {}
  for i = 1, math.min(n, #pool) do out[i] = pool[i] end
  return out
end
function Run:runeChoices(n)
  local Runes = require("src.data.runes")
  local pool = {}
  for _, id in ipairs(Runes.order) do if save.data.runeUnlocked[id] and (self.runes[id] or 0) < 3 then pool[#pool + 1] = id end end
  self.rng:shuffle(pool)
  local out = {}
  for i = 1, math.min(n, #pool) do out[i] = pool[i] end
  return out
end

return Run
