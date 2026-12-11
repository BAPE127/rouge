-- Permanent upgrade shrine.
local A = require("src.core.assets")
local AU = require("src.core.audio")
local save = require("src.core.save")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local Boons = require("src.data.boons")
local lg = love.graphics

local U = {name = "upgrades", overlay = true}

function U:enter(run) self.run = run self.menu = UI.menu(#Boons.meta, 1) self.msg, self.msgT = nil, 0 end

local function cost(m, lv) return m.cost + m.step * lv end

function U:update(dt)
  if self.msgT > 0 then self.msgT = self.msgT - dt end
  local r = self.menu:update(dt)
  if r == "back" then save.save() State.pop() return end
  if r == "confirm" then
    local m = Boons.meta[self.menu.sel]
    local lv = save.data.upgrades[m.id] or 0
    if lv >= m.max then AU.sfx("error", 0.5) return end
    local c = cost(m, lv)
    if save.data.shards >= c then
      save.data.shards = save.data.shards - c
      save.data.upgrades[m.id] = lv + 1
      AU.sfx("upgrade", 1)
      save.save()
    else AU.sfx("error", 0.6) self.msg, self.msgT = "Not enough soul shards", 2 end
  end
end

function U:draw()
  UI.dim_(0.92)
  UI.title("UPGRADE SHRINE", 0, 16, 52)
  A.drawC("icon.shard", 60, 54, 0, 0.6, 0.6)
  UI.text(tostring(save.data.shards), 90, 38, 30, {0.8, 0.6, 1})
  local list = {}
  for i, m in ipairs(Boons.meta) do
    local lv = save.data.upgrades[m.id] or 0
    list[i] = {label = m.name, value = (lv >= m.max) and "MAX" or (lv .. "/" .. m.max .. "  -  " .. cost(m, lv)), vcolor = (lv >= m.max) and UI.green or ((save.data.shards >= cost(m, lv)) and UI.gold or UI.red)}
  end
  UI.drawList(list, self.menu, 120, 96, 780, 50, 24)
  local m = Boons.meta[self.menu.sel]
  UI.panel(920, 96, 300, 330, {alpha = 0.85})
  UI.text(m.name, 930, 106, 26, UI.gold, "center", 280, "fancy")
  UI.text(m.desc, 936, 160, 20, UI.white, "left", 270)
  if self.msgT > 0 then UI.text(self.msg, 0, 650, 26, UI.red, "center", 1280) end
  UI.prompts({{"A", "Purchase"}, {"B", "Back"}})
end

return U
