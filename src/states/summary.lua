-- Run end screens: death, victory, region cleared.
local A = require("src.core.assets")
local AU = require("src.core.audio")
local I = require("src.core.input")
local save = require("src.core.save")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local Items = require("src.data.items")
local Enemies = require("src.data.enemies")
local Run = require("src.game.run")
local D = require("src.game.dungeon")
local Evolution = require("src.game.evolution")
local Classes = require("src.data.classes")
local lg = love.graphics

local S = {name = "summary"}

function S:enter(run, kind)
  self.run, self.kind = run, kind
  self.t = 0
  self.banked = false
  AU.setCombat(false)
  if kind == "death" then
    AU.sfx("defeat", 1) AU.play("title", nil)
    save.data.stats.deaths = save.data.stats.deaths + 1
  elseif kind == "victory" then
    AU.sfx("victory", 1) AU.play("hub", nil)
    save.data.stats.wins = save.data.stats.wins + 1
  else
    AU.play("hub", nil)
  end
  self.opts = {}
  if kind == "regionclear" then
    self.opts = {{label = "Descend to the next region", id = "next"}, {label = "Return to the Hub (bank rewards)", id = "hub"}}
  else
    self.opts = {{label = "Return to the Hub", id = "hub"}}
  end
  self.menu = UI.menu(#self.opts, 1)
  self.menu.grace = 0.9
  -- bank at once for end states (region clear banks only on leaving)
  if kind ~= "regionclear" then self:bank() end
  save.save()
end

function S:bank()
  if self.banked then return end
  self.banked = true
  local run = self.run
  local bonus = (self.kind == "victory") and 150 or 0
  self.gained = run.shards + bonus + run.regionIdx * 10
  save.data.shards = save.data.shards + self.gained
  run.shards = 0
  save.data.stats.runs = save.data.stats.runs + 1
  self.xpGained = Evolution.award(Evolution.runXp(run, self.kind))
  save.save()
end

function S:update(dt)
  self.t = self.t + dt
  local r = self.menu:update(dt)
  if r == "confirm" then
    local o = self.opts[self.menu.sel]
    if o.id == "next" then
      local run = self.run
      local nextIdx = run.regionIdx + 1
      run.regionIdx = nextIdx
      run.region = Enemies.regions[nextIdx]
      run.map, run.cur = nil, nil
      run.hp = math.min(run.player and run.player.maxhp or 100, (run.hp or 100) + (run.player and run.player.maxhp or 100) * 0.3)
      State.switch("map", run)
    else
      self:bank()
      State.switch("hub")
    end
  end
end

function S:draw()
  local run, kind = self.run, self.kind
  UI.backdrop(0.016, kind == "death" and {0.6, 0.1, 0.2} or {0.6, 0.5, 0.2})
  local head = kind == "death" and "YOU HAVE FALLEN" or (kind == "victory" and "THE ABYSS IS CONQUERED" or "GUARDIAN SLAIN")
  UI.title(head, 0, 40, 64, kind == "death" and {0.9, 0.3, 0.35} or UI.gold)
  local reg = Enemies.region[run.region]
  UI.text(reg.name .. "  -  " .. run.cls.name, 0, 124, 26, UI.dim, "center", 1280)
  UI.panel(240, 180, 800, 400)
  local lines = {
    {"Rooms cleared", run.stats.rooms}, {"Enemies slain", run.kills}, {"Ultimates cast", run.stats.ults or 0},
    {"Items found", run.stats.items}, {"Coins held", run.coins}, {"Run time", string.format("%d:%02d", math.floor(run.time / 60), math.floor(run.time % 60))},
  }
  for i, l in ipairs(lines) do
    UI.text(l[1], 280, 200 + (i - 1) * 40, 26, UI.white)
    UI.text(tostring(l[2]), 280, 200 + (i - 1) * 40, 26, UI.gold, "right", 720)
  end
  if self.gained then
    A.drawC("icon.shard", 300, 478, 0, 0.6, 0.6)
    UI.text("+" .. self.gained .. " Soul Shards banked", 330, 462, 30, {0.8, 0.6, 1})
  else
    UI.text("Shards carried: " .. run.shards .. " (banked when you leave the dungeon)", 280, 462, 24, {0.8, 0.6, 1})
  end
  if self.xpGained then
    UI.text("+" .. self.xpGained .. " Divine Favor (XP)", 280, 496, 24, {1, 0.9, 0.5})
    local frac, nid = Evolution.progress()
    if frac then
      UI.bar(640, 502, 380, 16, frac, {1, 0.85, 0.4})
      UI.text("next: " .. Classes[nid].name, 640, 520, 16, UI.dim)
    else UI.text("fully ascended", 640, 498, 20, UI.gold) end
    if Evolution.pending() then UI.text("THE LIGHT STIRS... return to the hub to ascend", 0, 548, 22, {1, 0.95, 0.6}, "center", 1280) end
  end
  local y = 566
  if run.unlocked then for _, u in ipairs(run.unlocked) do UI.text(u, 280, y, 22, {0.6, 1, 0.7}) y = y + 26 end end
  -- best find
  local best
  for _, it in ipairs(run.found) do if not best or it.rarity > best.rarity then best = it end end
  if best then UI.text("Best find: " .. best.name, 0, 596, 24, Items.rarity[best.rarity].color, "center", 1280) end
  UI.drawList(self.opts, self.menu, 440, 620, 400, 46, 26)
end

return S
