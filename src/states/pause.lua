local AU = require("src.core.audio")
local I = require("src.core.input")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local save = require("src.core.save")

local P = {name = "pause", overlay = true}

function P:enter(run, room)
  self.run, self.room = run, room
  self.opts = {{label = "Resume", id = "resume"}, {label = "Equipment & Runes", id = "gear"}, {label = "Settings & Controls", id = "settings"},
    {label = run and run.hub and "Return to Title" or "Abandon Run", id = "quit"}}
  self.menu = UI.menu(#self.opts, 1)
  self.confirmQuit = false
  AU.sfx("menu_select", 0.6)
end

function P:update(dt)
  if self.confirmQuit then
    local r = self.menu:update(dt)
    return
  end
  local r = self.menu:update(dt)
  if r == "back" or I.pressed("pause") and self.menu.grace <= 0 then State.pop() return end
  if r == "confirm" then
    local id = self.opts[self.menu.sel].id
    if id == "resume" then State.pop()
    elseif id == "gear" then State.push("gear", self.run, {inRun = not self.run.hub, hub = self.run.hub})
    elseif id == "settings" then State.push("settings")
    elseif id == "quit" then
      if self.run.hub then State.switch("title")
      else
        local run = self.run
        run.hp = 0
        State.switch("summary", run, "death")
      end
    end
  end
end

function P:draw()
  UI.dim_(0.65)
  UI.title("PAUSED", 0, 110, 64)
  UI.drawList(self.opts, self.menu, 440, 230, 400, 62, 30)
  if self.run and not self.run.hub then
    UI.text(string.format("Room %d  -  Kills %d  -  Coins %d", self.run.layer or 0, self.run.kills, self.run.coins), 0, 520, 24, UI.dim, "center", 1280)
  end
  UI.prompts({{"A", "Select"}, {"START", "Resume"}})
end

return P
