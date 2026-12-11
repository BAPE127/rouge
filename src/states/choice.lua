-- Card choice overlay: boons, relics, runes.
local A = require("src.core.assets")
local AU = require("src.core.audio")
local I = require("src.core.input")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local Boons = require("src.data.boons")
local Runes = require("src.data.runes")
local lg = love.graphics

local C = {name = "choice", overlay = true}

function C:enter(run, o)
  self.run, self.o = run, o
  self.choices = o.choices
  self.menu = UI.menu(#self.choices, #self.choices)
  self.t = 0
  AU.sfx("shrine", 0.7)
end

function C:update(dt)
  self.t = self.t + dt
  local r = self.menu:update(dt)
  if r == "confirm" then
    local c = self.choices[self.menu.sel]
    local run = self.run
    if self.o.mode == "boon" then run:addBoon(c.id)
    elseif self.o.mode == "relic" then run:addRelic(c.id)
    elseif self.o.mode == "rune" then run:addRune(c) end
    State.pop()
  end
end

function C:draw()
  UI.dim_(0.9)
  local mode = self.o.mode
  local head = mode == "boon" and "Choose a Boon" or (mode == "relic" and "Choose a Relic" or "Choose a Rune")
  UI.title(head, 0, 70, 54)
  local n = #self.choices
  local cw, ch, gap = 320, 420, 30
  local x0 = (1280 - (n * cw + (n - 1) * gap)) / 2
  for i, c in ipairs(self.choices) do
    local x, y = x0 + (i - 1) * (cw + gap), 160
    local sel = i == self.menu.sel
    local name, desc, col, icon
    if mode == "rune" then
      local d = Runes.def[c]
      name, col, icon = d.name, d.color, "ricon." .. c
      local cur = self.run.runes[c] or 0
      desc = d.desc(cur + 1) .. "\n\nRank " .. cur .. " -> " .. (cur + 1)
    else
      name, desc = c.name, c.desc
      col = mode == "relic" and {1, 0.8, 0.4} or ((c.kind == "weapon") and {1, 0.6, 0.4} or ((c.kind == "ability") and {0.6, 1, 0.8} or {0.6, 0.8, 1}))
      icon = mode == "relic" and "icon.relic" or ((c.kind == "weapon") and ("icon.w_" .. self.run.weaponKind) or "ricon.arcane")
    end
    local yy = y - (sel and 12 or 0)
    UI.panel(x, yy, cw, ch, {color = col, alpha = sel and 0.98 or 0.85})
    if sel then lg.setBlendMode("add") lg.setColor(col[1], col[2], col[3], 0.25) lg.rectangle("fill", x, yy, cw, ch, 10, 10) lg.setBlendMode("alpha") end
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("add") lg.setColor(col[1], col[2], col[3], 0.5) A.drawC("glow", x + cw / 2, yy + 100, 0, 1.6, 1.6) lg.setBlendMode("alpha") lg.setColor(1, 1, 1, 1)
    A.drawC(icon, x + cw / 2, yy + 100, 0, 1.2, 1.2)
    UI.text(name, x + 12, yy + 170, 28, col, "center", cw - 24, "fancy")
    if c.kind then UI.text(c.kind == "weapon" and "WEAPON ENHANCEMENT" or (c.kind == "ability" and "ABILITY" or "STAT BOON"), x + 12, yy + 212, 15, UI.dim, "center", cw - 24) end
    UI.text(desc, x + 20, yy + 245, 22, UI.white, "center", cw - 40)
  end
  UI.prompts({{"A", "Take"}})
end

return C
