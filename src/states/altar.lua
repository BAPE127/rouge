-- Rune altar: unlock runes, pick starting runes, review combinations.
local A = require("src.core.assets")
local AU = require("src.core.audio")
local I = require("src.core.input")
local save = require("src.core.save")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local Runes = require("src.data.runes")
local lg = love.graphics

local R = {name = "altar", overlay = true}
local MAXSTART = 2

function R:enter(run)
  self.run = run
  self.menu = UI.menu(#Runes.order, 4)
  self.msg, self.msgT = nil, 0
end

function R:update(dt)
  if self.msgT > 0 then self.msgT = self.msgT - dt end
  local r = self.menu:update(dt)
  if r == "back" then save.save() State.pop() return end
  if r == "confirm" then
    local id = Runes.order[self.menu.sel]
    local d = Runes.def[id]
    if not save.data.runeUnlocked[id] then
      if save.data.shards >= d.unlock then
        save.data.shards = save.data.shards - d.unlock
        save.data.runeUnlocked[id] = true
        AU.sfx("rune_combo", 1) self.msg, self.msgT = d.name .. " attuned to the altar", 2.5
      else AU.sfx("error", 0.6) self.msg, self.msgT = "Not enough soul shards", 2 end
    else
      local list = save.data.runeStart
      local idx
      for i, v in ipairs(list) do if v == id then idx = i end end
      if idx then table.remove(list, idx) AU.sfx("menu_back", 0.6)
      elseif #list < MAXSTART then list[#list + 1] = id AU.sfx("equip", 0.8)
      else AU.sfx("error", 0.5) self.msg, self.msgT = "Only " .. MAXSTART .. " starting runes may be carried", 2 end
    end
  end
end

function R:draw()
  UI.dim_(0.92)
  UI.title("RUNE ALTAR", 0, 20, 52)
  UI.text("Shards: " .. save.data.shards, 40, 30, 26, {0.8, 0.6, 1})
  UI.text("Starting runes carried into each dungeon: " .. #save.data.runeStart .. "/" .. MAXSTART, 0, 84, 22, UI.dim, "center", 1280)
  for i, id in ipairs(Runes.order) do
    local d = Runes.def[id]
    local c, r = (i - 1) % 4, math.floor((i - 1) / 4)
    local x, y = 80 + c * 290, 130 + r * 150
    local un = save.data.runeUnlocked[id]
    local sel = i == self.menu.sel
    UI.panel(x, y, 270, 130, {color = d.color, alpha = sel and 1 or 0.8})
    lg.setColor(1, 1, 1, un and 1 or 0.25)
    A.drawC("ricon." .. id, x + 50, y + 55, 0, 0.9, 0.9)
    UI.text(d.name, x + 96, y + 14, 20, un and d.color or UI.dim, "left", 170)
    local equipped
    for _, v in ipairs(save.data.runeStart) do if v == id then equipped = true end end
    UI.text(un and (equipped and "CARRIED" or "Attuned") or (d.unlock .. " shards"), x + 96, y + 78, 20, un and (equipped and UI.green or UI.dim) or UI.gold, "left", 170)
  end
  local id = Runes.order[self.menu.sel]
  local d = Runes.def[id]
  UI.panel(80, 440, 1120, 90, {alpha = 0.85, color = d.color})
  UI.text(d.desc(1) .. "  (stacks to rank 3 in a run)", 100, 456, 22, UI.white, "left", 1080)
  -- combos
  local y = 545
  UI.text("Rare combinations:", 90, y - 6, 18, UI.gold)
  local x = 90
  local row = 0
  local keys = {}
  for key in pairs(Runes.combos) do keys[#keys + 1] = key end
  table.sort(keys)
  for _, key in ipairs(keys) do
    local c = Runes.combos[key]
    local a, b = key:match("^(%w+)%+(%w+)$")
    local hl = (a == id or b == id)
    local txt = c.name .. " (" .. a .. "+" .. b .. ")"
    UI.text(txt, x, y + 20 + row * 24, 17, hl and UI.gold or UI.dim)
    row = row + 1
    if row >= 4 then row = 0 x = x + 380 end
  end
  if self.msgT > 0 then UI.text(self.msg, 0, 640, 26, UI.gold, "center", 1280) end
  UI.prompts({{"A", "Attune / Carry"}, {"B", "Back"}}, 684)
end

return R
