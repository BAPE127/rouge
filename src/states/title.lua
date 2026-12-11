local A = require("src.core.assets")
local AU = require("src.core.audio")
local I = require("src.core.input")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local save = require("src.core.save")
local Puppet = require("src.game.puppet")
local Classes = require("src.data.classes")
local lg = love.graphics

local T = {name = "title"}

function T:enter()
  self.t = 0
  AU.play("title", nil)
  self.has = save.hasSave()
  self.opts = {{label = self.has and "Continue" or "Begin Journey", id = "play"}, {label = "Settings & Controls", id = "settings"}, {label = "Quit", id = "quit"}}
  if self.has then table.insert(self.opts, 2, {label = "New Game (erase save)", id = "new"}) end
  self.menu = UI.menu(#self.opts, 1)
  self.confirm = false
end

function T:update(dt)
  self.t = self.t + dt
  local r = self.menu:update(dt)
  if self.confirm then
    if r == "confirm" then save.reset() self.confirm = false State.switch("hub") elseif r == "back" then self.confirm = false end
    return
  end
  if r == "confirm" then
    local id = self.opts[self.menu.sel].id
    if id == "play" then State.switch("hub")
    elseif id == "new" then self.confirm = true
    elseif id == "settings" then State.push("settings")
    elseif id == "quit" then love.event.quit() end
  end
end

function T:draw()
  UI.backdrop(0.016, {0.4, 0.15, 0.5})
  -- heroes
  for i, id in ipairs(Classes.order) do
    local c = Classes[id]
    local x = 150 + (i - 1) * 196
    lg.setBlendMode("add") lg.setColor(c.color[1], c.color[2], c.color[3], 0.25) A.drawC("glow", x, 540, 0, 3, 2) lg.setBlendMode("alpha")
    lg.setColor(1, 1, 1, 1)
    A.drawC("shadow", x, 600, 0, 1.4, 0.6)
    Puppet.draw(c.rig, x, 600, {face = (i % 2 == 0) and -1 or 1, t = self.t + i, state = "idle", speed = 0, sc = 1.3})
  end
  local bob = math.sin(self.t * 1.5) * 4
  UI.title("RUNEBORN", 0, 70 + bob, 120, {1, 0.82, 0.4})
  UI.text("A dark roguelite of blades and runes", 0, 205, 28, UI.dim, "center", 1280, "fancy")
  if self.confirm then
    UI.panel(380, 280, 520, 160)
    UI.text("Erase ALL progress and start over?", 380, 300, 28, UI.red, "center", 520)
    UI.text(I.confirmLabel() .. ": erase     " .. I.backLabel() .. ": cancel", 380, 370, 26, UI.white, "center", 520)
  else
    UI.drawList(self.opts, self.menu, 470, 270, 340, 56, 28)
  end
  UI.text("v0.9", 1180, 690, 18, UI.dim)
  UI.prompts({{"A", "Select"}})
end

return T
