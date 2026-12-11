-- Ascension cinematic: the hero evolves into the next angelic form (Pokemon-style morph, but made of light and runes).
local A = require("src.core.assets")
local AU = require("src.core.audio")
local I = require("src.core.input")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local Classes = require("src.data.classes")
local Ults = require("src.data.ults")
local Puppet = require("src.game.puppet")
local Evolution = require("src.game.evolution")
local save = require("src.core.save")
local lg = love.graphics
local sin, cos, pi = math.sin, math.cos, math.pi

local S = {name = "ascend"}
local T_FLASH, T_END = 3.6, 5.2      -- seconds: whiteout moment, then reveal settles

function S:enter(newId)
  self.newId = newId
  self.new = Classes[newId]
  self.old = Classes[Classes.order[self.new.index - 1]]
  self.t = 0
  self.swapped = false
  self.parts = {}
  self.fired = {}
  AU.setCombat(false)
  AU.sfx("ult_ready", 0.8)
end

local function once(self, key, tm, fn) if self.t >= tm and not self.fired[key] then self.fired[key] = true fn() end end

function S:update(dt)
  self.t = self.t + dt
  once(self, "a", 0.8, function() AU.sfx("rune_tick", 0.8) end)
  once(self, "b", 1.8, function() AU.sfx("rune_combo", 0.9) end)
  once(self, "c", 2.8, function() AU.sfx("ult_ready", 1) end)
  once(self, "d", T_FLASH, function()
    self.swapped = true
    Evolution.unlock(self.newId)
    AU.sfx("victory", 1) AU.sfx("heal", 1)
    for i = 1, 70 do
      local a = math.random() * pi * 2
      self.parts[#self.parts + 1] = {x = 640, y = 400, vx = cos(a) * (120 + math.random() * 520), vy = sin(a) * (120 + math.random() * 520) - 120, life = 1 + math.random() * 1.2, t = 0, c = self.new.color}
    end
  end)
  -- converging motes before the flash
  if self.t < T_FLASH and math.random() < 0.9 then
    local a = math.random() * pi * 2
    local r = 420 + math.random() * 200
    self.parts[#self.parts + 1] = {x = 640 + cos(a) * r, y = 400 + sin(a) * r * 0.6, tx = 640, ty = 400, conv = true, life = 1.2, t = 0, c = self.old.color}
  end
  for i = #self.parts, 1, -1 do
    local p = self.parts[i]
    p.t = p.t + dt
    if p.conv then
      local k = p.t / p.life
      p.x = p.x + (p.tx - p.x) * math.min(1, dt * 3.2) p.y = p.y + (p.ty - p.y) * math.min(1, dt * 3.2)
    else
      p.vy = p.vy + 220 * dt p.x = p.x + p.vx * dt p.y = p.y + p.vy * dt
    end
    if p.t >= p.life then table.remove(self.parts, i) end
  end
  if self.t >= T_END and (I.confirm() or I.back()) then
    AU.sfx("menu_select", 0.8)
    State.switch("hub")
  end
end

function S:draw()
  local t = self.t
  lg.setColor(0.02, 0.015, 0.03, 1) lg.rectangle("fill", 0, 0, 1280, 720)
  local cx, cy = 640, 500
  local prog = math.min(1, t / T_FLASH)
  -- light pillar
  lg.setBlendMode("add")
  local col = self.swapped and self.new.color or self.old.color
  local pw = 40 + 260 * prog * prog
  lg.setColor(col[1], col[2], col[3], 0.10 + 0.35 * prog)
  lg.rectangle("fill", cx - pw / 2, 0, pw, 720)
  lg.setColor(1, 1, 1, 0.08 + 0.4 * prog)
  lg.rectangle("fill", cx - pw / 6, 0, pw / 3, 720)
  -- rune circle under the hero
  local u = Ults.def[self.new.ult]
  local gs = 0.55 + 0.35 * prog
  lg.setColor(col[1], col[2], col[3], 0.35 + 0.6 * prog)
  A.drawC("ug." .. self.new.ult .. ".a", cx, cy + 6, t * 0.5, gs * 1.4, gs * 0.55)
  lg.setColor(1, 1, 1, 0.25 + 0.55 * prog)
  A.drawC("ug." .. self.new.ult .. ".b", cx, cy + 6, -t * 0.9, gs * 1.4, gs * 0.55)
  lg.setBlendMode("alpha")
  -- hero (silhouette brightens as light builds, then the new form appears)
  local id = (self.swapped and self.new or self.old).rig
  local hover = 14 + 10 * sin(t * 2.2) + (self.swapped and 0 or prog * 40)
  Puppet.draw(id, cx, cy, {sc = 2, t = t, state = (not self.swapped and t > 1) and "cast" or "idle", hover = hover, face = 1,
    glow = {col[1], col[2], col[3], 0.35 + 0.5 * prog}, flash = (not self.swapped) and prog * prog * 0.9 or math.max(0, 1 - (t - T_FLASH) * 1.4)})
  -- particles
  lg.setBlendMode("add")
  for _, p in ipairs(self.parts) do
    local a = 1 - p.t / p.life
    lg.setColor(p.c[1], p.c[2], p.c[3], a)
    A.drawC("spark", math.floor(p.x / 4) * 4, math.floor(p.y / 4) * 4, 0, 0.35, 0.35)
  end
  lg.setBlendMode("alpha")
  -- whiteout
  local fl = 0
  if t < T_FLASH then fl = math.max(0, (t - (T_FLASH - 0.6)) / 0.6) else fl = math.max(0, 1 - (t - T_FLASH) * 1.2) end
  if fl > 0 then lg.setColor(1, 0.97, 0.85, math.min(1, fl)) lg.rectangle("fill", 0, 0, 1280, 720) end
  -- title card
  if t < T_FLASH - 0.3 then
    UI.text("THE LIGHT ANSWERS", 0, 40, 36, {1, 0.9, 0.6, math.min(1, t)}, "center", 1280, "fancy")
  elseif self.swapped then
    local k = math.min(1, (t - T_FLASH) / 1.0)
    lg.setColor(1, 1, 1, k)
    UI.text(self.old.name .. "  >  " .. self.new.name, 0, 10, 24, {0.8, 0.75, 0.9, k}, "center", 1280)
    UI.title(string.upper(self.new.name), 0, 30, 58, {1, 0.9, 0.55, k})
    UI.text(self.new.title, 0, 104, 26, {1, 1, 1, k}, "center", 1280, "fancy")
    if t > T_FLASH + 1.0 then
      local k2 = math.min(1, (t - T_FLASH - 1) / 0.8)
      UI.panel(300, 552, 680, 120, {color = self.new.color, alpha = 0.9})
      UI.text(self.new.passive, 322, 560, 22, {1, 0.92, 0.6, k2}, "left", 620)
      UI.text(self.new.desc, 322, 622, 17, {0.9, 0.9, 1, k2}, "left", 620)
    end
    if t >= T_END then UI.prompts({{"A", "Continue"}}, 686) end
  end
end

return S
