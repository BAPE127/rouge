-- Lore & chronicle
local AU = require("src.core.audio")
local save = require("src.core.save")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local Enemies = require("src.data.enemies")
local Classes = require("src.data.classes")
local I = require("src.core.input")

local L = {name = "lore", overlay = true}

function L:enter()
  self.entries = {{title = "The Chronicle", kind = "stats"}}
  for _, id in ipairs(Enemies.regions) do
    local r = Enemies.region[id]
    local un = save.data.regionUnlocked[id]
    self.entries[#self.entries + 1] = {title = un and r.name or "???", body = un and (r.lore .. "\n\nHazard: " .. r.hazardDesc) or "Not yet discovered.", color = r.color}
    local b = Enemies.boss[r.boss]
    local k = save.data.bossesKilled[r.boss]
    self.entries[#self.entries + 1] = {title = k and b.name or "??? (Guardian)", body = k and ("Vanquished. Reward: " .. b.reward .. ".\n\n" .. (b.lore or "A guardian of the deep places, now silenced.")) or "Defeat this guardian to learn its story.", color = k and b.color or UI.dim}
  end
  for _, id in ipairs(Classes.order) do
    local c = Classes[id]
    self.entries[#self.entries + 1] = {title = c.name .. " - " .. c.title, body = c.desc .. "\n\n" .. c.passive, color = c.color}
  end
  self.menu = UI.menu(#self.entries, 1)
end

function L:update(dt)
  local r = self.menu:update(dt)
  if r == "back" then State.pop() end
end

function L:draw()
  UI.dim_(0.93)
  UI.title("LORE & CHRONICLE", 0, 16, 50)
  local items = {}
  local from = math.max(1, math.min(self.menu.sel - 6, #self.entries - 12))
  for i = from, math.min(#self.entries, from + 12) do items[#items + 1] = {label = self.entries[i].title, color = self.entries[i].color} end
  UI.drawList(items, {sel = self.menu.sel - from + 1}, 40, 90, 480, 44, 22)
  local e = self.entries[self.menu.sel]
  UI.panel(550, 90, 680, 540, {color = e.color or {0.6, 0.5, 0.8}})
  UI.text(e.title, 570, 106, 32, e.color or UI.gold, "center", 640, "fancy")
  if e.kind == "stats" then
    local s = save.data.stats
    local lines = {
      {"Expeditions", s.runs}, {"Victories", s.wins}, {"Falls", s.deaths}, {"Enemies slain", s.kills}, {"Guardians slain", s.bossKills},
      {"Legendary finds", s.legendaries}, {"Best region reached", s.bestRegion}, {"Time played", string.format("%dh %02dm", math.floor(s.playtime / 3600), math.floor(s.playtime % 3600 / 60))},
    }
    for i, l in ipairs(lines) do
      UI.text(l[1], 590, 170 + (i - 1) * 44, 26, UI.white)
      UI.text(tostring(l[2]), 590, 170 + (i - 1) * 44, 26, UI.gold, "right", 600)
    end
  else UI.text(e.body, 580, 170, 24, UI.white, "left", 620) end
  UI.prompts({{"B", "Back"}})
end

return L
