-- Item generation, drops, rarity rolls, affixes, sets and uniques.
local U = require("src.core.util")
local FX = require("src.core.fx")
local AU = require("src.core.audio")
local save = require("src.core.save")
local Items = require("src.data.items")
local Weapons = require("src.data.weapons")
local Runes = require("src.data.runes")
local Enemies = require("src.data.enemies")

local L = {}
local R = U.rng(os.time() + 17)

function L.rollRarity(rng, ilvl, bonus, minR, maxR)
  local weights = {}
  for i, r in ipairs(Items.rarity) do
    local w = r.weight
    if i >= 3 then w = w * (1 + ilvl * 0.04 + (bonus or 0)) end
    if i >= 5 then w = w * (1 + (bonus or 0) * 2) end
    if i < (minR or 1) or i > (maxR or 6) then w = 0 end
    weights[i] = w
  end
  local total = 0
  for i = 1, #weights do total = total + weights[i] end
  local x = rng:range(0, total)
  for i = 1, #weights do x = x - weights[i] if x <= 0 then return i end end
  return minR or 1
end

local function statValue(rng, key, ilvl, rarityMul)
  local base = Items.stat[key].base
  local v = base * (1 + ilvl * 0.12) * rarityMul * rng:range(0.8, 1.2)
  if key == "hp" or key == "def" then return math.max(1, math.floor(v + 0.5)) end
  return math.floor(v * 1000 + 0.5) / 1000
end

function L.newItem(rng, o)
  rng = rng or R
  local ilvl = math.max(1, o.ilvl or 1)
  local slot = o.slot or rng:pick(Items.slots)
  local rar = o.rarity or L.rollRarity(rng, ilvl, o.bonus, o.minRarity, o.maxRarity)
  local rd = Items.rarity[rar]
  local it = {slot = slot, rarity = rar, ilvl = ilvl, enh = 0, stats = {}, affixes = {}}
  save.data.nextId = save.data.nextId + 1
  it.id = save.data.nextId
  if slot == "weapon" then
    it.kind = o.kind or rng:pick(Weapons.order)
    it.power = math.floor((rng:range(0.9, 1.15) * (1 + ilvl * 0.09) * (rd.mul ^ 0.75)) * 100 + 0.5) / 100
  end
  -- stats
  local pool = U.copy(Items.pool[slot])
  rng:shuffle(pool)
  for i = 1, math.min(rd.stats, #pool) do it.stats[pool[i]] = statValue(rng, pool[i], ilvl, rd.mul) end
  -- affixes
  local ax = U.copy(Items.affixOrder)
  rng:shuffle(ax)
  for i = 1, rd.affixes do it.affixes[#it.affixes + 1] = ax[i] end
  -- name
  local bases = slot == "weapon" and Items.bases.weapon[it.kind] or Items.bases[slot]
  local base = rng:pick(bases)
  it.base = base
  -- set pieces
  local setId
  if (slot == "helm" or slot == "chest" or slot == "gloves" or slot == "boots") and rar >= 3 and rng:chance(o.setChance or (rar >= 4 and 0.4 or 0.15)) then
    setId = o.set or Items.regionSet[o.region or "grove"] or rng:pick(Items.setOrder)
    it.set = setId
  end
  -- uniques
  if rd.unique then
    local cand = {}
    for _, u in ipairs(Items.unique) do if u.slot == slot and u.rarity == rar then cand[#cand + 1] = u end end
    if #cand == 0 then for _, u in ipairs(Items.unique) do if u.slot == slot and u.rarity <= rar then cand[#cand + 1] = u end end end
    if #cand > 0 then
      local u = rng:pick(cand)
      it.unique = u.id
      it.uname = u.name
      it.udesc = u.desc
    end
  end
  if it.unique then it.name = it.uname
  elseif it.set then it.name = Items.set[it.set].pieces[slot]
  else
    local pre = it.affixes[1] and (Items.affix[it.affixes[1]].name .. " ") or ""
    local suf = ""
    if rar >= 3 then suf = " of " .. rng:pick({"Ruin", "Dusk", "Embers", "the Hollow", "Whispers", "Thorns", "the Fallen", "Dawn", "Echoes", "the Deep"}) end
    it.name = pre .. base .. suf
  end
  return it
end

function L.describe(it)
  local lines = {}
  for k, v in pairs(it.stats) do
    local sd = Items.stat[k]
    local val = v * (1 + (it.enh or 0) * 0.08)
    local txt
    if sd.pct then txt = string.format("%s%.1f%% %s", sd.neg and "-" or "+", val * 100, sd.name) else txt = string.format("+%d %s", math.floor(val + 0.5), sd.name) end
    lines[#lines + 1] = txt
  end
  table.sort(lines)
  if it.slot == "weapon" then table.insert(lines, 1, string.format("Weapon power x%.2f", it.power * (1 + (it.enh or 0) * 0.08))) end
  for _, a in ipairs(it.affixes) do lines[#lines + 1] = Items.affix[a].name .. ": " .. Items.affix[a].desc end
  if it.unique then lines[#lines + 1] = it.udesc end
  if it.set then lines[#lines + 1] = "Set: " .. Items.set[it.set].name end
  return lines
end

function L.salvageValue(it) return it.rarity * it.rarity + (it.enh or 0) end
function L.upgradeCost(it) return (it.enh + 1) * (1 + it.rarity), (it.enh + 1) * 40 end
function L.itemScore(it)
  local s = it.rarity * 10 + it.ilvl + (it.power or 0) * 5
  for k, v in pairs(it.stats) do s = s + v * 10 end
  return s
end

-- ===== drops =====
local function scatter(w, x, y, kind, n, value, extra)
  for i = 1, n do
    local a = math.random() * 6.28
    local sp = U.rand(60, 200)
    local pk = {kind = kind, x = x, y = y, vx = math.cos(a) * sp, vy = math.sin(a) * sp, value = value}
    if extra then for k, v in pairs(extra) do pk[k] = v end end
    w:addPickup(pk)
  end
end
L.scatter = scatter

function L.dropFromEnemy(w, e)
  local run = w.run
  if not run then return end
  local p = w.player
  local lucky = (p and p.st.f.aff_lucky) and 0.25 or 0
  local depth = run.depth
  local cost = e.def.cost or 1
  local coinMul = 1 + (p and p.st.f.goldRush and 0.5 or 0) + lucky
  local nCoins = math.random(1, 2) + (e.elite and 4 or 0) + (e.boss and 20 or 0)
  scatter(w, e.x, e.y, "coin", nCoins, math.max(1, math.floor((1 + depth * 0.15) * coinMul * cost * 0.7 + 0.5)), {color = {1, 0.85, 0.3}})
  if (e.shardsVal or 0) > 0 then
    scatter(w, e.x, e.y, "shard", 1, math.max(1, math.floor(e.shardsVal * (1 + lucky))), {color = {0.7, 0.4, 1}})
  end
  local hpFrac = p and (p.hp / p.maxhp) or 1
  if math.random() < 0.05 + (1 - hpFrac) * 0.08 then scatter(w, e.x, e.y, "heart", 1, 12 + depth * 0.5, {color = {1, 0.3, 0.4}}) end
  if math.random() < 0.08 then scatter(w, e.x, e.y, "ult", 1, 20, {color = {0.8, 0.6, 1}}) end
  if math.random() < 0.03 and run.potions < 4 then scatter(w, e.x, e.y, "potion", 1, 1, {color = {1, 0.3, 0.4}}) end
  local itemChance = 0.035 + (e.elite and 0.5 or 0) + (p and p.st.f.lucky and 0.03 or 0)
  if e.minionOf or e.noLoot then itemChance = 0 end
  if math.random() < itemChance then
    local rarityBonus = (e.elite and 0.8 or 0) + (p and p.st.f.lucky and 0.4 or 0) + lucky
    local it = L.newItem(run.lootRng, {ilvl = run.ilvl, bonus = rarityBonus, minRarity = e.elite and 2 or 1, region = w.region})
    w:addPickup({kind = "item", item = it, x = e.x, y = e.y, vx = U.rand(-80, 80), vy = U.rand(-80, 80), noMagnet = false})
    if it.rarity >= 5 then
      AU.sfx(it.rarity == 6 and "loot_mythic" or "loot_legendary", 1)
      FX.flash(Items.rarity[it.rarity].color, 0.4, 1.5)
    elseif it.rarity >= 3 then AU.sfx("loot_" .. string.lower(Items.rarity[it.rarity].name), 0.8) end
  end
  if e.elite and math.random() < 0.35 then
    local pool = {}
    for _, id in ipairs(Runes.order) do if save.data.runeUnlocked[id] then pool[#pool + 1] = id end end
    if #pool > 0 then w:addPickup({kind = "rune", rune = pool[math.random(#pool)], x = e.x, y = e.y, vx = U.rand(-60, 60), vy = U.rand(-60, 60), color = {1, 1, 1}}) end
  end
end

-- guaranteed reward items by context
function L.rewardItem(run, w, x, y, minR, bonus)
  local it = L.newItem(run.lootRng, {ilvl = run.ilvl, bonus = (bonus or 0.5), minRarity = minR or 3, region = w.region})
  w:addPickup({kind = "item", item = it, x = x, y = y, vx = 0, vy = 0})
  if it.rarity >= 5 then AU.sfx(it.rarity == 6 and "loot_mythic" or "loot_legendary", 1) FX.flash(Items.rarity[it.rarity].color, 0.5, 1.4)
  else AU.sfx("loot_" .. string.lower(Items.rarity[it.rarity].name), 0.9) end
  return it
end

function L.randomRune(rng)
  local pool = {}
  for _, id in ipairs(Runes.order) do if save.data.runeUnlocked[id] then pool[#pool + 1] = id end end
  return rng:pick(pool)
end

return L
