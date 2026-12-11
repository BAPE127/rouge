-- Boss framework: coroutine-scripted attack patterns, phases, invulnerability windows, enrage.
local U = require("src.core.util")
local A = require("src.core.assets")
local FX = require("src.core.fx")
local AU = require("src.core.audio")
local Data = require("src.data.enemies")
local Enemy = require("src.game.enemy")
local Combat = require("src.game.combat")
local Puppet = require("src.game.puppet")
local lg = love.graphics

local Boss = setmetatable({}, {__index = Enemy})
Boss.__index = Boss

local function playerOf(b) return b.world.player end

function Boss.new(world, id, diff)
  local d = Data.boss[id]
  local self = setmetatable({}, Boss)
  self.id, self.bdef = id, d
  self.def = {spr = d.spr, cost = 10, arch = "boss", shards = d.shards}
  self.world = world
  self.x, self.y = 640, 290
  self.r = d.r
  self.hp = d.hp * (0.6 + 0.4 * diff.hp) * 1.0
  self.maxhp = self.hp
  self.dmg = d.dmg * diff.dmg
  self.speed = d.speed
  self.boss = true
  self.superArmor = true
  self.kx, self.ky = 0, 0
  self.status = {}
  self.face = 1
  self.faceAng = math.pi / 2
  self.t = 0
  self.hitFlash = 0
  self.armor = 0
  self.mass = 10
  self.spawning = false
  self.hover = 0
  self.shardsVal = d.shards
  self.sc = 1
  self.minions = {}
  self.phase = 1
  self.state = "move"
  self.stateT = 0
  self.waitT = 0
  self.pose = "walk"
  self.poseK = 0
  self.noKnock = true
  self.bloodColor = d.color
  self.intro = 2.0
  self.dmgTaken = 1
  self.co = coroutine.create(function() self:loop() end)
  return self
end

function Boss:wait(t) self.waitT = t coroutine.yield() end
function Boss:setPose(p, k) self.pose, self.poseK = p, k or 0 end
function Boss:face_(p) self.face = (p.x >= self.x) and 1 or -1 self.faceAng = U.angle(self.x, self.y, p.x, p.y) end
function Boss:flinch() end
function Boss:stagger() end

function Boss:chase(dur, speedMul)
  local t = 0
  while t < dur do
    local p = playerOf(self)
    self:face_(p)
    local d = U.dist(self.x, self.y, p.x, p.y)
    if d > self.r + 40 then self:steer(self.faceAng, self.speed * (speedMul or 1) * self:speedMul() * (self.enraged and 1.35 or 1), 1 / 60) end
    self.pose = "walk"
    self:wait(1 / 60) t = t + 1 / 60
  end
end

function Boss:moveTo(x, y, speed, maxT)
  local t = 0
  while U.dist(self.x, self.y, x, y) > 12 and t < (maxT or 3) do
    local a = U.angle(self.x, self.y, x, y)
    self.world:move(self, math.cos(a) * speed / 60, math.sin(a) * speed / 60)
    self:face_(playerOf(self))
    self.pose = "walk"
    self:wait(1 / 60) t = t + 1 / 60
  end
end

function Boss:dash(ang, dist, speed, dmgMul)
  local p = playerOf(self)
  local moved, hit = 0, false
  self.pose = "attack" self.poseK = 0.5
  while moved < dist do
    local step = speed / 60
    local sx, sy = self.x, self.y
    self.world:move(self, math.cos(ang) * step, math.sin(ang) * step)
    moved = moved + step
    if U.dist(sx, sy, self.x, self.y) < step * 0.3 then break end
    FX.emit({x = self.x, y = self.y - 20, life = 0.3, s0 = 50, s1 = 8, r = 1, g = 1, b = 1, a0 = 0.25})
    if not hit and U.dist(self.x, self.y, p.x, p.y) < self.r + p.r then
      if Combat.hurtPlayer(self.world, p, self.dmg * (dmgMul or 1.2), {sx = self.x, sy = self.y, kb = 380}) then hit = true end
    end
    if self.world:blocked(self.x + math.cos(ang) * self.r, self.y + math.sin(ang) * self.r, 4) then FX.shake(8, 0.25) break end
    self:wait(1 / 60)
  end
  return hit
end

function Boss:lineZone(x, y, ang, len, w, delay, dmg, color)
  local z = self.world:addZone({team = "enemy", shape = "line", x = x, y = y, x2 = x + math.cos(ang) * len, y2 = y + math.sin(ang) * len, w = w, delay = delay, life = 0.15, dmg = dmg or self.dmg, kb = 240, color = color or {1, 0.3, 0.2}, sfx = "enemy_explode"})
  z.onFire = function(zz) FX.beamFx(zz.x, zz.y, zz.x2, zz.y2, zz.w, zz.color, 0.3) FX.shake(4, 0.15) end
  return z
end

function Boss:fan(n, spread, speed, color, dmgMul, sizeMul)
  local p = playerOf(self)
  local base = U.angle(self.x, self.y - 20, p.x, p.y - 14)
  for i = 1, n do
    local a = base + (n > 1 and ((i - 1) / (n - 1) - 0.5) * spread or 0)
    self.world:addProjectile({team = "enemy", x = self.x, y = self.y - 20, vx = math.cos(a) * speed, vy = math.sin(a) * speed, dmg = self.dmg * (dmgMul or 0.7), color = color or {1, 0.4, 0.3}, size = 18 * (sizeMul or 1), r = 9 * (sizeMul or 1), life = 5, trail = true})
  end
  AU.sfxv("enemy_shoot", 0.7)
end

function Boss:ringShots(n, speed, color, offset, dmgMul)
  for i = 1, n do
    local a = (offset or 0) + i / n * 6.2832
    self.world:addProjectile({team = "enemy", x = self.x, y = self.y - 20, vx = math.cos(a) * speed, vy = math.sin(a) * speed, dmg = self.dmg * (dmgMul or 0.6), color = color or {1, 0.4, 0.3}, size = 16, r = 8, life = 6, trail = true})
  end
  AU.sfxv("enemy_shoot", 0.7)
end

function Boss:summon(id, n, diffMul)
  local w = self.world
  U.remove_if(self.minions, function(m) return m.dead or m.remove end)
  for i = 1, n do
    if #self.minions < 6 then
      local x, y = w:randomFree(self.x, self.y, 80, 18)
      local m = Enemy.new(w, id, x, y, {diff = {hp = (diffMul or 0.6), dmg = 0.6}, spawnDelay = 0.8})
      m.shardsVal = 0 m.minionOf = self
      w:addEnemy(m) self.minions[#self.minions + 1] = m
    end
  end
  AU.sfx("enemy_summon", 0.9)
end

function Boss:roar(shake)
  AU.sfx("boss_roar", 1)
  FX.shake(shake or 10, 0.7)
  FX.ring(self.x, self.y, 20, 420, 0.7, self.bdef.color, true)
  FX.flash(self.bdef.color, 0.25, 2)
end

-- ---------- attack scripts ----------
local S = {}
Boss.scripts = S

local function rest(b) return (b.phase == 1 and 1.2 or (b.phase == 2 and 0.9 or 0.6)) * (b.enraged and 0.75 or 1) end

-- ===== OLD GNARL, THE HOLLOW STAG =====
S.stag = {
  attacks = {
    {name = "charge", phases = {1, 2, 3}, fn = function(b)
      local p = playerOf(b)
      for i = 1, (b.phase >= 3 and 2 or 1) do
        b:face_(p) b.pose = "windup" b.poseK = 0
        local ang = U.angle(b.x, b.y, p.x, p.y)
        local z = b:lineZone(b.x, b.y, ang, 700, b.r * 1.9, 0.85, 0)
        z.update = function(zz) zz.x, zz.y = b.x, b.y end
        AU.sfx("telegraph", 0.6)
        b:wait(0.85)
        b:dash(ang, 620, 760, 1.4)
        b.pose = "walk"
        b:wait(0.45)
      end
    end},
    {name = "roots", phases = {1, 2, 3}, fn = function(b)
      local p = playerOf(b)
      b.pose = "cast"
      for i = 1, 6 do
        b:circleZone(p.x + U.rand(-30, 30), p.y + U.rand(-30, 30), 78, 0.7, b.dmg, {0.4, 0.9, 0.3})
        b:wait(0.28)
      end
      b:wait(0.5)
    end},
    {name = "swipe", phases = {1, 2, 3}, fn = function(b)
      local p = playerOf(b)
      b:chase(0.8, 1.5)
      b:face_(p) b.pose = "windup" b.poseK = 0
      b:coneZone(240, 2.0, 0.7, b.dmg * 1.1, 380)
      b:wait(0.75) b.pose = "attack" b.poseK = 0.5 FX.shake(5, 0.2)
      b:wait(0.5)
    end},
    {name = "summon", phases = {2, 3}, fn = function(b)
      b.pose = "cast" b:roar(6)
      b:summon("thornling", 3) b:summon("gnashhare", 1)
      b:wait(1.0)
    end},
    {name = "thorns", phases = {2, 3}, fn = function(b)
      b.pose = "cast"
      for i = 1, 5 do
        local x, y = b.world:randomFree(nil, nil, 0, 40)
        b:circleZone(x, y, 70, 0.9, b.dmg * 0.8, {0.5, 0.9, 0.2}, {life = 5, tick = 0.6, persistent = true})
        b:wait(0.2)
      end
      b:wait(0.5)
    end},
    {name = "spores", phases = {3}, fn = function(b)
      b.pose = "cast"
      for i = 1, 3 do b:ringShots(14, 190, {0.6, 0.9, 0.3}, i * 0.2) b:fan(5, 0.8, 280, {0.7, 1, 0.4}) b:wait(0.55) end
    end},
  },
}

-- ===== MOTHER SERAPHINE =====
S.seraphine = {
  attacks = {
    {name = "lightfan", phases = {1, 2, 3}, fn = function(b)
      b.pose = "cast"
      for i = 1, 3 + (b.phase - 1) do b:fan(5 + b.phase, 1.1, 300, {1, 0.9, 0.5}) b:wait(0.5) end
    end},
    {name = "holyring", phases = {1, 2, 3}, fn = function(b)
      b.pose = "cast" b.poseK = 0
      FX.ring(b.x, b.y, 10, 120, 0.8, {1, 0.9, 0.5})
      b:wait(0.5)
      for i = 1, 3 do
        local r = 140 + i * 110
        b.world:addZone({team = "enemy", shape = "ring", x = b.x, y = b.y, r = r, width = 70, delay = 0.7 + i * 0.35, life = 0.15, dmg = b.dmg, kb = 260, color = {1, 0.85, 0.3}, sfx = "enemy_explode",
          onFire = function(z) FX.ring(z.x, z.y, r - 70, r, 0.3, {1, 0.9, 0.4}, true) FX.shake(4, 0.12) end})
      end
      b:wait(2.2)
    end},
    {name = "spiral", phases = {2, 3}, fn = function(b)
      b.pose = "cast"
      local a = 0
      local n = b.phase == 3 and 40 or 28
      for i = 1, n do
        for arm = 0, 2 do
          local ang = a + arm * 2.094
          b.world:addProjectile({team = "enemy", x = b.x, y = b.y - 20, vx = math.cos(ang) * 230, vy = math.sin(ang) * 230, dmg = b.dmg * 0.55, color = {1, 0.9, 0.5}, size = 16, r = 8, life = 6, trail = true})
        end
        a = a + 0.32
        if i % 4 == 0 then AU.sfxv("enemy_shoot", 0.4) end
        b:wait(0.09)
      end
    end},
    {name = "summon", phases = {1, 2, 3}, fn = function(b)
      b.pose = "cast" b:roar(4)
      b:summon("acolyte", 2) if b.phase >= 2 then b:summon("censerbat", 2) end
      b:wait(1.0)
    end},
    {name = "chant", phases = {2, 3}, fn = function(b)
      -- invulnerable shield while rotating beams sweep the room
      b.invuln = true b.pose = "cast"
      AU.sfx("boss_phase", 0.8)
      FX.ring(b.x, b.y, 10, 90, 1.5, {1, 0.9, 0.5})
      local base = math.random() * 6.28
      local n = 3
      for i = 0, n - 1 do
        local ang0 = base + i * 6.2832 / n
        local z = b:lineZone(b.x, b.y, ang0, 1100, 56, 1.0, b.dmg * 1.0)
        z.life = 2.4 z.tick = 0.25
        z.sweep = ang0
        z.update = function(zz, dt)
          if zz.t > zz.delay then zz.sweep = zz.sweep + dt * 0.55 else zz.sweep = zz.sweep + dt * 0.1 end
          zz.x, zz.y = b.x, b.y
          zz.x2, zz.y2 = b.x + math.cos(zz.sweep) * 1100, b.y + math.sin(zz.sweep) * 1100
          if zz.t > zz.delay and math.random() < 0.7 then FX.emit({x = b.x + math.cos(zz.sweep) * math.random() * 900, y = b.y + math.sin(zz.sweep) * math.random() * 900, life = 0.3, s0 = 20, s1 = 4, r = 1, g = 0.9, b = 0.4, a0 = 0.8}) end
        end
        z.draw = function(zz)
          lg.setBlendMode("add") lg.setColor(1, 0.9, 0.4, zz.t < zz.delay and 0.25 or 0.8)
          A.draw("beam", zz.x, zz.y, zz.sweep, 1100 / 256, zz.w / 48 * (zz.t < zz.delay and 0.2 or 1))
          lg.setBlendMode("alpha")
        end
      end
      b:wait(3.6)
      b.invuln = false
    end},
    {name = "blink", phases = {1, 2, 3}, fn = function(b)
      local p = playerOf(b)
      b.pose = "cast" FX.burst(b.x, b.y - 30, 14, {color = {1, 0.9, 0.5}, s0 = 30, s1 = 4}) b.alpha = 0.2
      b:wait(0.4)
      local x, y = b.world:randomFree(p.x, p.y, 200, 30)
      b.x, b.y = x, y b.alpha = 1
      FX.burst(b.x, b.y - 30, 14, {color = {1, 0.9, 0.5}, s0 = 30, s1 = 4})
      b:circleZone(b.x, b.y, 150, 0.7, b.dmg, {1, 0.85, 0.3})
      b:wait(0.9)
    end},
  },
}

-- ===== VULKAR, THE MOLTEN WARDEN =====
S.vulkar = {
  attacks = {
    {name = "slam", phases = {1, 2, 3}, fn = function(b)
      b:chase(1.0, 1.2)
      b.pose = "windup" b.poseK = 0
      b:circleZone(b.x, b.y, 190, 0.9, b.dmg * 1.2, {1, 0.4, 0.1}, {kb = 420})
      b:wait(0.9) b.pose = "attack" b.poseK = 0.5 FX.shake(10, 0.3)
      for i = 1, 3 do b.world:addZone({team = "enemy", shape = "ring", x = b.x, y = b.y, r = 190 + i * 90, width = 50, delay = 0.2 + i * 0.25, life = 0.15, dmg = b.dmg * 0.7, kb = 220, color = {1, 0.5, 0.1}, sfx = "enemy_explode"}) end
      b:wait(1.2)
    end},
    {name = "fireballs", phases = {1, 2, 3}, fn = function(b)
      b.pose = "cast"
      for i = 1, 3 + b.phase do b:fan(3, 0.5, 320, {1, 0.5, 0.15}, 0.8, 1.3) b:wait(0.45) end
    end},
    {name = "meteors", phases = {2, 3}, fn = function(b)
      b.pose = "cast" b:roar(5)
      local p = playerOf(b)
      for i = 1, 9 + b.phase * 3 do
        local x, y
        if i % 3 == 0 then x, y = p.x + U.rand(-40, 40), p.y + U.rand(-40, 40) else x, y = b.world:randomFree(nil, nil, 0, 40) end
        b:circleZone(x, y, 90, 1.0, b.dmg, {1, 0.4, 0.1})
        b:wait(0.22)
      end
      b:wait(0.8)
    end},
    {name = "lava", phases = {1, 2, 3}, fn = function(b)
      b.pose = "cast"
      for i = 1, 4 do
        local x, y = b.world:randomFree(nil, nil, 0, 40)
        b:circleZone(x, y, 80, 0.8, b.dmg * 0.7, {1, 0.35, 0.05}, {life = 6, tick = 0.5, persistent = true})
        b:wait(0.2)
      end
      b:wait(0.6)
    end},
    {name = "sweep", phases = {2, 3}, fn = function(b)
      local p = playerOf(b)
      for i = 1, 2 do
        b:chase(0.5, 1.5) b:face_(p) b.pose = "windup" b.poseK = 0
        b:coneZone(300, 2.4, 0.8, b.dmg * 1.1, 420)
        b:wait(0.85) b.pose = "attack" b.poseK = 0.5 FX.shake(6, 0.2) b:wait(0.35)
      end
    end},
  },
}

-- ===== QUEEN RIME =====
S.rime = {
  attacks = {
    {name = "spikes", phases = {1, 2, 3}, fn = function(b)
      local p = playerOf(b)
      b.pose = "cast"
      local ang = U.angle(b.x, b.y, p.x, p.y)
      for k = -1, (b.phase >= 2 and 1 or -1) do
        for i = 1, 8 do
          local a = ang + k * 0.35
          b:circleZone(b.x + math.cos(a) * i * 85, b.y + math.sin(a) * i * 85, 56, 0.6 + i * 0.09, b.dmg, {0.5, 0.9, 1}, {status = "chill", statusT = 2})
        end
      end
      b:wait(1.9)
    end},
    {name = "nova", phases = {1, 2, 3}, fn = function(b)
      b.pose = "cast"
      FX.ring(b.x, b.y, 10, 120, 0.9, {0.6, 0.9, 1})
      b:wait(0.6)
      b:ringShots(18 + b.phase * 4, 200, {0.6, 0.9, 1}, 0)
      b:wait(0.5)
      b:ringShots(18 + b.phase * 4, 160, {0.8, 1, 1}, 0.16)
      b:wait(0.8)
    end},
    {name = "wisps", phases = {2, 3}, fn = function(b) b.pose = "cast" b:roar(5) b:summon("snowwisp", 3) b:wait(1.0) end},
    {name = "blizzard", phases = {2, 3}, fn = function(b)
      b.pose = "cast" b:roar(6)
      local p = playerOf(b)
      for i = 1, 22 do
        local x, y = b.world:randomFree(nil, nil, 0, 40)
        if i % 4 == 0 then x, y = p.x, p.y end
        b:circleZone(x, y, 70, 0.8, b.dmg * 0.9, {0.7, 0.95, 1}, {status = "chill", statusT = 2})
        b:wait(0.2)
      end
      b:wait(0.6)
    end},
    {name = "blink", phases = {1, 2, 3}, fn = function(b)
      local p = playerOf(b)
      b.pose = "cast" b.alpha = 0.2 FX.burst(b.x, b.y - 30, 14, {color = {0.7, 0.95, 1}, s0 = 30, s1 = 4})
      b:wait(0.35)
      b.x, b.y = b.world:randomFree(p.x, p.y, 220, 30) b.alpha = 1
      b:fan(7, 1.5, 320, {0.7, 0.95, 1})
      b:wait(0.4)
      b:fan(7, 1.5, 320, {0.7, 0.95, 1})
      b:wait(0.7)
    end},
    {name = "shatter", phases = {3}, fn = function(b)
      local p = playerOf(b)
      b.pose = "windup" b.poseK = 0
      b:chase(0.5, 1.5)
      b:circleZone(b.x, b.y, 240, 1.0, b.dmg * 1.3, {0.7, 0.95, 1}, {kb = 420})
      b:wait(1.1) FX.shake(10, 0.3)
      b:ringShots(28, 240, {0.8, 1, 1}, 0)
      b:wait(1.0)
    end},
  },
}

-- ===== THE UNBLINKING =====
S.unblinking = {
  attacks = {
    {name = "lasers", phases = {1, 2, 3}, fn = function(b)
      b.pose = "cast"
      local p = playerOf(b)
      local n = b.phase + 1
      for i = 0, n - 1 do
        local ang0 = U.angle(b.x, b.y, p.x, p.y) + i * 6.2832 / n
        local dirn = (b.phase == 2) and -1 or 1
        local z = b:lineZone(b.x, b.y, ang0, 1200, 60, 1.1, b.dmg)
        z.life = 2.6 z.tick = 0.2 z.sweep = ang0
        z.update = function(zz, dt)
          zz.sweep = zz.sweep + dt * (zz.t > zz.delay and 0.7 or 0.05) * dirn
          zz.x, zz.y = b.x, b.y
          zz.x2, zz.y2 = b.x + math.cos(zz.sweep) * 1200, b.y + math.sin(zz.sweep) * 1200
        end
        z.draw = function(zz)
          lg.setBlendMode("add") lg.setColor(1, 0.3, 0.9, zz.t < zz.delay and 0.25 or 0.85)
          A.draw("beam", zz.x, zz.y, zz.sweep, 1200 / 256, zz.w / 48 * (zz.t < zz.delay and 0.2 or 1))
          lg.setBlendMode("alpha")
        end
      end
      b:wait(3.8)
    end},
    {name = "orbs", phases = {1, 2, 3}, fn = function(b)
      b.pose = "cast"
      local p = playerOf(b)
      for i = 1, 5 + b.phase do
        local a = (i / (5 + b.phase)) * 6.2832
        local pr = b.world:addProjectile({team = "enemy", x = b.x, y = b.y - 20, vx = math.cos(a) * 120, vy = math.sin(a) * 120, dmg = b.dmg * 0.7, color = {1, 0.3, 0.9}, size = 28, r = 14, life = 7, trail = true})
        pr.update = function(s, dt)
          local pl = playerOf(b)
          local ta = U.angle(s.x, s.y, pl.x, pl.y)
          local ca = math.atan2(s.vy, s.vx)
          local na = ca + U.clamp(U.angdiff(ca, ta), -1.4 * dt, 1.4 * dt)
          local sp = math.min(250, math.sqrt(s.vx * s.vx + s.vy * s.vy) + 90 * dt)
          s.vx, s.vy = math.cos(na) * sp, math.sin(na) * sp
        end
      end
      AU.sfx("enemy_summon", 0.7)
      b:wait(1.6)
    end},
    {name = "gravity", phases = {2, 3}, fn = function(b)
      b.pose = "cast" b:roar(6)
      local p = playerOf(b)
      FX.ring(b.x, b.y, 400, 40, 1.2, {0.9, 0.3, 1}, true)
      for i = 1, 40 do
        local a = U.angle(p.x, p.y, b.x, b.y)
        p.kx, p.ky = p.kx + math.cos(a) * 150, p.ky + math.sin(a) * 150
        if i % 10 == 0 then b:circleZone(b.x, b.y, 110, 0.5, b.dmg, {0.9, 0.3, 1}) end
        b:wait(0.05)
      end
      b:wait(0.5)
    end},
    {name = "summon", phases = {2, 3}, fn = function(b) b.pose = "cast" b:roar(5) b:summon("shadestalker", 2) b:summon("voideye", 1) b:wait(1.0) end},
    {name = "barrage", phases = {1, 2, 3}, fn = function(b)
      b.pose = "cast"
      for i = 1, 4 + b.phase do b:fan(5, 0.9 + 0.1 * i, 290, {1, 0.4, 0.95}) b:wait(0.4) end
    end},
    {name = "blink", phases = {1, 2, 3}, fn = function(b)
      local p = playerOf(b)
      b.alpha = 0.15 FX.burst(b.x, b.y - 30, 16, {color = {0.9, 0.3, 1}, s0 = 34, s1 = 4}) b:wait(0.4)
      b.x, b.y = b.world:randomFree(p.x, p.y, 230, 30) b.alpha = 1
      b:circleZone(b.x, b.y, 170, 0.7, b.dmg * 1.1, {0.9, 0.3, 1})
      b:wait(0.9)
    end},
  },
}

function Boss:pickAttack()
  local scr = S[self.id]
  local list = {}
  for _, a in ipairs(scr.attacks) do
    if U.contains(a.phases, self.phase) and a.name ~= self.lastAtk then list[#list + 1] = a end
  end
  local a = list[math.random(#list)]
  self.lastAtk = a.name
  return a
end

function Boss:loop()
  self:wait(self.intro)
  while true do
    local a = self:pickAttack()
    a.fn(self)
    self.pose = "walk"
    self:chase(rest(self), 0.8)
  end
end

function Boss:phaseTransition(newPhase)
  self.phase = newPhase
  self.invuln = true
  self.pose = "cast"
  self.lastAtk = nil
  U.remove_if(self.world.projectiles, function(p) return p.team == "enemy" end)
  self.co = coroutine.create(function()
    self:wait(0.2)
    AU.sfx("boss_phase", 1)
    self:roar(12)
    FX.slowmo(0.4, 0.5)
    if newPhase == 3 then self.enraged = true FX.number(self.x, self.y - 150, "ENRAGED!", {1, 0.3, 0.2}, true) end
    FX.number(self.x, self.y - 120, "PHASE " .. newPhase, self.bdef.color, true)
    self:wait(1.6)
    self.invuln = false
    self:loop()
  end)
  self.waitT = 0
end

function Boss:update(dt)
  local w = self.world
  local p = w.player
  self.t = self.t + dt
  if self.hitFlash > 0 then self.hitFlash = self.hitFlash - dt end
  if self.dead then self.deadT = self.deadT + dt if self.deadT > 2.4 then self.remove = true end
    if math.random() < 0.6 then FX.burst(self.x + U.rand(-50, 50), self.y - U.rand(0, 100), 3, {color = self.bdef.color, s0 = 40, s1 = 6, smin = 40, smax = 200}) end
    return end
  local s = self.status
  for k, v in pairs(s) do
    v.t = v.t - dt
    if v.dps then v.acc = v.acc + dt if v.acc >= 0.5 then v.acc = v.acc - 0.5 Combat.dot(w, self, v.dps * 0.5, k == "burn" and "fire" or "blood") if self.dead then return end end end
    if v.t <= 0 then s[k] = nil end
  end
  if not p or p.dead then return end
  -- phase change
  local frac = self.hp / self.maxhp
  local np = 1 + (frac < 0.66 and 1 or 0) + (frac < 0.33 and 1 or 0)
  if np > self.phase and not self.invuln then self:phaseTransition(np) end
  if self.invuln then self.dmgTaken = 0.0 else self.dmgTaken = (w.timeStop and w.timeStop > 0) and 1.3 or 1 end
  if w.timeStop and w.timeStop > 0 then return end
  if self.waitT > 0 then self.waitT = self.waitT - dt end
  if self.waitT <= 0 and coroutine.status(self.co) == "suspended" then
    local ok, err = coroutine.resume(self.co)
    if not ok then print("[boss] script error: " .. tostring(err)) self.co = coroutine.create(function() self:loop() end) end
  end
  w:clampInside(self)
end

function Boss:draw()
  local d = self.bdef
  local st = "walk"
  local atk = self.poseK
  local spd = 0.7
  if self.pose == "windup" then st = "windup" atk = math.min(1, (self.t * 1.5) % 1.2) spd = 0
  elseif self.pose == "attack" then st = "attack" spd = 0
  elseif self.pose == "cast" then st = "cast" spd = 0 end
  local glow
  if self.invuln then glow = {1, 1, 1, 0.5 + 0.3 * math.sin(self.t * 12)} elseif self.enraged then glow = {1, 0.2, 0.1, 0.5 + 0.2 * math.sin(self.t * 8)} end
  Puppet.draw(d.spr, self.x, self.y, {face = self.face, t = self.t, state = st, speed = spd, atk = atk, flash = self.hitFlash > 0 and self.hitFlash / 0.12 or 0, alpha = self.alpha or 1,
    glow = glow, death = self.dead and math.min(1, self.deadT / 2.0) or 0, hover = (d.spr == "b_seraphine" or d.spr == "b_unblinking") and (20 + math.sin(self.t * 2) * 6) or 0})
  if self.invuln then
    lg.setColor(1, 1, 1, 0.35 + 0.2 * math.sin(self.t * 10)) lg.setLineWidth(4)
    lg.circle("line", self.x, self.y - 70, 100) lg.setLineWidth(1)
  end
  lg.setColor(1, 1, 1, 1)
end

function Boss:onDeath()
  local w = self.world
  AU.sfx("boss_roar", 1)
  U.remove_if(w.projectiles, function(p) return p.team == "enemy" end)
  for _, m in ipairs(w.enemies) do if m ~= self and not m.dead then m.hp = 0 Combat.kill(w, m, {}) end end
  if w.onBossDead then w:onBossDead(self) end
end

return Boss
