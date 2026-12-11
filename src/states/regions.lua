-- Dungeon gate: choose a region to enter.
local A = require("src.core.assets")
local AU = require("src.core.audio")
local I = require("src.core.input")
local save = require("src.core.save")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local Run = require("src.game.run")
local Enemies = require("src.data.enemies")
local Classes = require("src.data.classes")
local Ults = require("src.data.ults")
local Weapons = require("src.data.weapons")
local lg = love.graphics

local R = {name = "regions", overlay = true}

function R:enter(run, o)
  self.run = run
  self.menu = UI.menu(#Enemies.regions, 1)
end

function R:update(dt)
  local r = self.menu:update(dt)
  if r == "back" then State.pop() return end
  if r == "confirm" then
    local id = Enemies.regions[self.menu.sel]
    if not save.data.regionUnlocked[id] then AU.sfx("error", 0.6) return end
    local newRun = Run.new(save.data.class, id)
    AU.sfx("door_open", 1)
    State.switch("map", newRun)
  end
end

function R:draw()
  UI.dim_(0.92)
  UI.title("THE DUNGEON GATE", 0, 24, 54)
  local cls = Classes[save.data.class]
  local eq = Run.loadout(save.data.class)
  UI.text(cls.name .. "  -  " .. (eq.weapon and eq.weapon.name or Weapons[cls.weapon].name) .. "  -  " .. Ults.def[save.data.ultChoice[save.data.class] or cls.ult].name, 0, 90, 24, UI.dim, "center", 1280)
  local items = {}
  for i, id in ipairs(Enemies.regions) do
    local d = Enemies.region[id]
    local un = save.data.regionUnlocked[id]
    items[i] = {label = d.name, value = un and (save.data.bossesKilled[d.boss] and "CLEARED" or "") or "LOCKED", disabled = not un, vcolor = un and {0.6, 1, 0.7} or UI.dim}
  end
  UI.drawList(items, self.menu, 120, 150, 560, 70, 28)
  local id = Enemies.regions[self.menu.sel]
  local d = Enemies.region[id]
  UI.panel(720, 150, 440, 460, {color = d.color})
  UI.text(d.name, 740, 166, 30, d.color, "center", 400, "fancy")
  UI.text(d.lore, 750, 230, 22, UI.white, "left", 380)
  UI.text("Hazard: " .. d.hazardDesc, 750, 420, 20, {1, 0.7, 0.5}, "left", 380)
  local bd = Enemies.boss[d.boss]
  UI.text("Guardian: " .. bd.name, 750, 470, 20, bd.color, "left", 380)
  if not save.data.regionUnlocked[id] then UI.text("Defeat the previous guardian to unlock.", 750, 550, 20, UI.red, "left", 380) end
  UI.prompts({{"A", "Enter"}, {"B", "Back"}})
end

return R
