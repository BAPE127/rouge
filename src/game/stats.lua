-- Aggregates every stat source (class, meta upgrades, gear, sets, boons, relics, runes) into one table.
local Items = require("src.data.items")
local Boons = require("src.data.boons")
local Classes = require("src.data.classes")
local Runes = require("src.data.runes")
local save = require("src.core.save")
local Evolution = require("src.game.evolution")

local S = {}
local KEYS = {"dmg", "aspd", "crit", "critdmg", "hp", "def", "dodgeDist", "dodgeCd", "magic", "ultDmg", "ultRegen", "lifesteal", "move", "stagger", "healing"}

local function addStats(st, t, mul) for k, v in pairs(t) do if st[k] ~= nil and type(v) == "number" then st[k] = st[k] + v * (mul or 1) end end end

function S.setCounts(equipped)
  local counts = {}
  for _, it in pairs(equipped) do if it.set then counts[it.set] = (counts[it.set] or 0) + 1 end end
  return counts
end

-- run: {class, equipped={slot=item}, boons={id=stacks}, relics={id=true}, runes={id=rank}}
function S.compute(run)
  local st = {f = {}, hpMul = 1}
  for _, k in ipairs(KEYS) do st[k] = 0 end
  st.crit = 0.05
  local cls = Classes[run.class]
  addStats(st, cls.base)
  st.superArmor = cls.superArmor
  st.ultGain = cls.ultGain
  st.baseSpeed = cls.speed
  for k, v in pairs(cls.flags or {}) do st.f[k] = (st.f[k] or 0) + v end
  -- learned skills of this form and every earlier one
  for _, sk in ipairs(Evolution.active(run.class)) do
    if sk.stats then addStats(st, sk.stats) end
    for k, v in pairs(sk.flags or {}) do st.f[k] = (st.f[k] or 0) + v end
  end
  local baseHp = (cls.base.hp or 100)
  st.hp = st.hp - (cls.base.hp or 0)  -- class hp handled via baseHp
  -- meta upgrades
  for _, m in ipairs(Boons.meta) do
    local lv = save.data.upgrades[m.id] or 0
    if lv > 0 and m.stats then addStats(st, m.stats, lv) end
    if m.perfect and lv > 0 then st.f.perfectDodge = lv end
  end
  -- gear
  local counts = S.setCounts(run.equipped)
  for slot, it in pairs(run.equipped) do
    local enh = 1 + (it.enh or 0) * 0.08
    if it.stats then addStats(st, it.stats, enh) end
    for _, a in ipairs(it.affixes or {}) do
      st.f["aff_" .. a] = (st.f["aff_" .. a] or 0) + 1
      local ad = Items.affix[a]
      if ad.stats then
        for k, v in pairs(ad.stats) do
          if st[k] ~= nil then st[k] = st[k] + (Items.stat[k].base * v * (1 + (it.ilvl or 1) * 0.12)) end
        end
      end
    end
    if it.unique then st.f["u_" .. it.unique] = true end
  end
  for setId, n in pairs(counts) do
    local sd = Items.set[setId]
    if n >= 2 then addStats(st, sd.b2.stats) st.f["set_" .. setId .. "2"] = true end
    if n >= 4 then addStats(st, sd.b4.stats) st.f["set_" .. setId .. "4"] = true end
  end
  -- boons
  for id, n in pairs(run.boons) do
    local b = Boons.byId[id]
    if b then
      if b.stats then addStats(st, b.stats, n) end
      if b.flag then st.f[b.flag] = (st.f[b.flag] or 0) + n end
    end
  end
  for id in pairs(run.relics) do
    local r = Boons.relicById[id]
    if r then
      if r.stats then
        for k, v in pairs(r.stats) do if k == "hpMul" then st.hpMul = st.hpMul + v elseif st[k] ~= nil then st[k] = st[k] + v end end
      end
      if r.flag then st.f[r.flag] = true end
    end
  end
  -- runes
  local bonus = st.f.u_runeborncrown and 1 or 0
  local active = {}
  for id, rank in pairs(run.runes) do
    rank = math.min(5, rank + bonus)
    active[id] = rank
    st.f["rune_" .. id] = rank
  end
  if active.arcane then st.magic = st.magic + 0.12 * active.arcane end
  if active.celestial then st.ultDmg = st.ultDmg + 0.15 * active.celestial st.ultRegen = st.ultRegen + 0.15 * active.celestial end
  if active.blood then st.lifesteal = st.lifesteal + 0.02 * active.blood end
  for key in pairs(Runes.combos) do
    local a, b = key:match("^(%w+)%+(%w+)$")
    if (active[a] and active[b]) or (st.f.u_runeborncrown and (active[a] or active[b])) then st.f["combo_" .. key] = true end
  end
  st.activeRunes = active
  -- uniques that tweak stats
  if st.f.u_worldeater then st.dmg = st.dmg + 0.4 end
  if st.f.u_sovereign then st.dmg = st.dmg + 0.25 end
  if st.f.u_everflame then st.ultDmg = st.ultDmg + 0.2 end
  if st.f.u_heartstars then st.ultRegen = st.ultRegen + 0.3 end
  if st.f.u_ghostwind then st.dodgeDist = st.dodgeDist + 0.3 end
  if st.f.u_chronoboots then st.move = st.move + 0.25 end
  if st.f.set_voidwalker4 then st.ultRegen = st.ultRegen + 0 end
  st.baseHp = baseHp
  st.maxHp = math.floor((baseHp + st.hp) * math.max(0.3, st.hpMul))
  st.ultCost = 100 * (st.f.u_heartstars and 0.5 or 1) * (st.f.set_seraph4 and 0.8 or 1)
  st.ultRegen = math.max(-0.5, st.ultRegen)
  st.dodgeCd = math.min(0.6, st.dodgeCd)
  return st
end

return S
