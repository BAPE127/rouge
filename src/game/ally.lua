-- Spectral allies (Phantom Legion, Ghost Wind boots)
local U = require("src.core.util")
local FX = require("src.core.fx")
local AU = require("src.core.audio")
local Puppet = require("src.game.puppet")
local Combat = require("src.game.combat")
local lg = love.graphics

local Ally = {}
Ally.__index = Ally

function Ally.phantom(world, x, y, owner, life, power)
  local a = setmetatable({}, Ally)
  a.world, a.x, a.y, a.r = world, x, y, 12
  a.life, a.maxLife = life or 6, life or 6
  a.power = power or 1
  a.owner = owner
  a.t = math.random() * 3
  a.face = 1
  a.cd = 0.1
  a.state = "seek"
  a.dead = false
  a.hp = 9999
  world:addAlly(a)
  FX.burst(x, y - 20, 8, {color = {0.5, 0.95, 1}, s0 = 20, s1 = 3, smin = 30, smax = 140})
  return a
end

function Ally:damaged() end

function Ally:update(dt)
  local w = self.world
  self.t = self.t + dt
  self.life = self.life - dt
  if self.life <= 0 then self.remove = true self.dead = true return end
  self.cd = self.cd - dt
  local e = w:nearestEnemy(self.x, self.y, 700)
  if self.state == "seek" then
    if e then
      local a = U.angle(self.x, self.y, e.x, e.y)
      local d = U.dist(self.x, self.y, e.x, e.y)
      self.face = math.cos(a) >= 0 and 1 or -1
      w:move(self, math.cos(a) * 330 * dt, math.sin(a) * 330 * dt)
      if d < e.r + 40 and self.cd <= 0 then
        self.state = "strike" self.sT = 0.18 self.target = e
      end
    else
      local p = self.owner
      local a = U.angle(self.x, self.y, p.x, p.y)
      if U.dist(self.x, self.y, p.x, p.y) > 90 then w:move(self, math.cos(a) * 200 * dt, math.sin(a) * 200 * dt) end
    end
  elseif self.state == "strike" then
    self.sT = self.sT - dt
    if self.sT <= 0 then
      local t = self.target
      if t and not t.dead then
        local p = self.owner
        local info = {dmg = p.weapon.dmg * 0.9 * self.power * 1.0, kind = "ult", noGain = true, noProc = true, hs = 0.02, shake = 1, kb = 160, ang = U.angle(self.x, self.y, t.x, t.y)}
        FX.slashSprite(t.x, t.y - 14, info.ang, 0.8, "slash1", {0.6, 0.95, 1}, 0.15, math.random() < 0.5)
        Combat.hit(w, t, info)
        AU.sfxv("swing_sword", 0.35, 0.2)
      end
      self.cd = 0.45 self.state = "seek"
    end
  end
end

function Ally:draw()
  local k = math.min(1, self.life / 0.5)
  lg.setColor(1, 1, 1, 1)
  Puppet.draw("p_form2", self.x, self.y, {tint = {0.7, 0.9, 1}, face = self.face, t = self.t, state = self.state == "strike" and "attack" or "walk", speed = 0.8, atk = 0.5, alpha = 0.7 * k, glow = {0.4, 0.9, 1, 0.5},
    weapon = {spr = "w.sword", scale = 0.9, angle = self.face > 0 and -0.6 or math.pi + 0.6}})
end

return Ally
