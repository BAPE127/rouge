-- Enemy entity + AI archetypes (melee, fast, ranged, shield, exploder, summoner, heavy, flyer, caster) + elites.
local U = require("src.core.util")
local A = require("src.core.assets")
local FX = require("src.core.fx")
local AU = require("src.core.audio")
local Data = require("src.data.enemies")
local Puppet = require("src.game.puppet")
local Combat = require("src.game.combat")
local lg = love.graphics

local Enemy = {}
Enemy.__index = Enemy

local BLOOD = {grove = {0.3, 0.6, 0.2}, cathedral = {0.9, 0.85, 0.5}, ashen = {1, 0.5, 0.1}, frozen = {0.7, 0.9, 1}, abyss = {0.7, 0.2, 0.9}}

function Enemy.new(world, id, x, y, opts)
  opts = opts or {}
  local d = Data.def[id]
  assert(d, "unknown enemy " .. tostring(id))
  local self = setmetatable({}, Enemy)
  local df = opts.diff or {hp = 1, dmg = 1}
  self.id, self.def = id, d
  self.world = world
  self.x, self.y = x, y
  self.r = d.r
  self.hp = d.hp * df.hp
  self.dmg = d.dmg * df.dmg
  self.speed = d.speed
  self.arch = d.arch
  self.kx, self.ky = 0, 0
  self.status = {}
  self.face = 1
  self.faceAng = 0
  self.t = math.random() * 5
  self.state, self.stateT = "move", 0
  self.cd = U.rand(0.5, 1.5)
  self.hitFlash = 0
  self.armor = d.armor or 0
  self.poise = d.poise
  self.maxPoise = d.poise
  self.mass = (d.arch == "heavy") and 3 or (d.arch == "shield" and 1.6 or 1)
  self.spawnT = opts.spawnDelay or 0.7
  self.spawning = self.spawnT > 0
  self.spawnMax = math.max(0.01, self.spawnT)
  self.fly = d.arch == "flyer"
  self.hover = self.fly and 26 or 0
  self.shield = d.arch == "shield"
  self.shieldUp = self.shield
  self.minions = {}
  self.bloodColor = BLOOD[world.region]
  self.sc = 1
  self.shardsVal = d.shards or 1
  self.elite = nil
  if opts.elite then self:makeElite(opts.elite) end
  self.maxhp = self.hp
  self.dmgScale = df.dmg
  return self
end

function Enemy:makeElite(m)
  self.elite = m
  self.hp = self.hp * (m.hp or 1.5)
  self.dmg = self.dmg * (m.dmg or 1)
  self.speed = self.speed * (m.speed or 1)
  self.armor = self.armor + (m.armor or 0)
  if m.size then self.sc = m.size self.r = self.r * m.size end
  self.atkSpeed = m.atk or 1
  self.shardsVal = self.shardsVal * 3
  self.superArmor = true
end

function Enemy:addStatus(kind, dur, power)
  if self.boss and (kind == "freeze" or kind == "shock") then dur = dur * 0.3 end
  if self.dead then return end
  local s = self.status
  if kind == "burn" or kind == "poison" or kind == "bleed" then
    local cur = s[kind]
    if cur then cur.t = math.max(cur.t, dur) cur.dps = math.max(cur.dps, power) else s[kind] = {t = dur, dps = power, acc = 0} end
  elseif kind == "slow" then
    local cur = s.slow
    if cur then cur.t = math.max(cur.t, dur) cur.f = math.max(cur.f, power) else s.slow = {t = dur, f = power} end
  else
    s[kind] = {t = math.max(dur, s[kind] and s[kind].t or 0)}
  end
end

function Enemy:flinch(t) if self.state == "windup" or self.state == "move" or self.state == "recover" then self.state, self.stateT = "flinch", t self.zoneCancel = true end end
function Enemy:stagger(t) self.staggered = true self.state, self.stateT = "stagger", t self.poise = self.maxPoise end
function Enemy:damaged(d) self.hp = self.hp - d if self.hp <= 0 then Combat.kill(self.world, self, {}) end end

function Enemy:dist(p) return U.dist(self.x, self.y, p.x, p.y) end
function Enemy:setState(s, t) self.state, self.stateT = s, t or 0 end
function Enemy:faceTo(p) self.faceAng = U.angle(self.x, self.y, p.x, p.y) self.face = (p.x >= self.x) and 1 or -1 end

-- steering with simple obstacle sliding
function Enemy:steer(ang, spd, dt)
  local w = self.world
  if self.fly then w:move(self, math.cos(ang) * spd * dt, math.sin(ang) * spd * dt) return end
  for _, off in ipairs({0, 0.6, -0.6, 1.2, -1.2, 1.9, -1.9}) do
    local a = ang + off
    local dx, dy = math.cos(a) * spd * dt, math.sin(a) * spd * dt
    if not w:blocked(self.x + dx * 2, self.y + dy * 2, self.r) then w:move(self, dx, dy) return end
  end
end

function Enemy:speedMul()
  local m = 1
  local s = self.status
  if s.slow then m = m * (1 - s.slow.f) end
  if s.chill then m = m * 0.6 end
  return m
end

-- ===== telegraphs =====
function Enemy:coneZone(range, arc, delay, dmg, kb)
  local zone = self.world:addZone({team = "enemy", shape = "cone", x = self.x, y = self.y, ang = self.faceAng, range = range, arc = arc, delay = delay, life = 0.12, dmg = dmg or self.dmg, kb = kb or 220, color = self.def.color or {1, 0.25, 0.2}, follow = nil, owner = self, sfx = self.def.sfx or "enemy_swing"})
  zone.update = function(z) if self.dead or self.zoneCancel then z.dead = true end z.x, z.y = self.x, self.y end
  self.zoneCancel = false
  return zone
end
function Enemy:circleZone(x, y, r, delay, dmg, color, extra)
  local z = {team = "enemy", shape = "circle", x = x, y = y, r = r, delay = delay, life = 0.15, dmg = dmg or self.dmg, kb = 260, color = color or {1, 0.25, 0.2}, owner = self, sfx = "enemy_explode"}
  if extra then for k, v in pairs(extra) do z[k] = v end end
  z.onFire = function(zz) FX.ring(zz.x, zz.y, 5, zz.r, 0.3, zz.color, true) FX.burst(zz.x, zz.y, 10, {color = zz.color, s0 = 26, s1 = 4, smin = 60, smax = 260}) FX.shake(3, 0.12) if extra and extra.fire then extra.fire(zz) end end
  return self.world:addZone(z)
end

function Enemy:shoot(p, count, spread, speed, color, dmg)
  local base = U.angle(self.x, self.y - 10, p.x, p.y - 14)
  count = count or 1
  for i = 1, count do
    local a = base + (count > 1 and ((i - 1) / (count - 1) - 0.5) * (spread or 0.4) or 0)
    self.world:addProjectile({team = "enemy", x = self.x, y = self.y - 14, vx = math.cos(a) * speed, vy = math.sin(a) * speed, dmg = dmg or self.dmg, color = color or {1, 0.4, 0.3}, size = 14, life = 4, trail = true, r = 8})
  end
  AU.sfxv("enemy_shoot", 0.6)
end

-- ===== archetype AI =====
local AI = {}

function AI.melee(e, dt, p, w)
  local d = e:dist(p)
  e:faceTo(p)
  if e.state == "move" then
    e:steer(e.faceAng, e.speed * e:speedMul(), dt)
    e.cd = e.cd - dt
    if d < e.def.range and e.cd <= 0 then
      e:setState("windup", e.def.windup / (e.atkSpeed or 1))
      e.windupMax = e.stateT
      e:coneZone(e.def.range + 20, 1.6, e.stateT, e.dmg)
      AU.sfx("telegraph", 0.3)
    end
  elseif e.state == "windup" then
    e.faceAng = U.angle(e.x, e.y, p.x, p.y) -- track until late
    if e.stateT <= 0 then e:setState("recover", 0.5) e.cd = e.def.cd / (e.atkSpeed or 1) e.kx, e.ky = e.kx + math.cos(e.faceAng) * 160, e.ky + math.sin(e.faceAng) * 160
      if e.elite and e.elite.vamp then e.hp = math.min(e.maxhp, e.hp + e.maxhp * 0.05) end end
  elseif e.state == "recover" or e.state == "flinch" or e.state == "stagger" then
    if e.stateT <= 0 then e:setState("move") e.staggered = false end
  end
end

function AI.fast(e, dt, p, w)
  local d = e:dist(p)
  e:faceTo(p)
  if e.state == "move" then
    e.orbit = e.orbit or (math.random() < 0.5 and 1 or -1)
    local ang = e.faceAng + (d > e.def.range * 0.8 and 0.3 or (math.pi / 2 * e.orbit))
    if d < e.def.range * 0.5 then ang = e.faceAng + math.pi * 0.8 end
    e:steer(ang, e.speed * e:speedMul(), dt)
    e.cd = e.cd - dt
    if e.cd <= 0 and d < e.def.range * 1.2 then
      e:setState("windup", e.def.windup / (e.atkSpeed or 1)) e.windupMax = e.stateT
      e.dashAng = e.faceAng
      e.zoneL = w:addZone({team = "enemy", shape = "line", x = e.x, y = e.y, x2 = e.x + math.cos(e.faceAng) * 260, y2 = e.y + math.sin(e.faceAng) * 260, w = e.r * 2.2, delay = e.stateT, life = 0.02, dmg = 0, color = {1, 0.3, 0.2}, owner = e, invisibleHit = true})
      e.zoneL.update = function(z) if e.dead or e.state ~= "windup" then z.dead = true end z.x, z.y = e.x, e.y z.x2, z.y2 = e.x + math.cos(e.dashAng) * 260, e.y + math.sin(e.dashAng) * 260 end
      AU.sfx("telegraph", 0.3)
    end
  elseif e.state == "windup" then
    e.dashAng = U.angle(e.x, e.y, p.x, p.y)
    if e.stateT <= 0 then e:setState("dash", 0.28) AU.sfxv("enemy_swing", 0.6) e.hitDash = false end
  elseif e.state == "dash" then
    w:move(e, math.cos(e.dashAng) * (e.def.dashSpeed or 500) * dt, math.sin(e.dashAng) * (e.def.dashSpeed or 500) * dt)
    FX.emit({x = e.x, y = e.y - 10, life = 0.2, s0 = 24, s1 = 4, r = 1, g = 1, b = 1, a0 = 0.35})
    if not e.hitDash and U.dist(e.x, e.y, p.x, p.y) < e.r + p.r + 6 then
      if Combat.hurtPlayer(w, p, e.dmg, {sx = e.x, sy = e.y, kb = 240}) then e.hitDash = true end
      if p.dodging then e.hitDash = true end
    end
    if e.stateT <= 0 then e:setState("recover", 0.6) e.cd = e.def.cd end
  elseif e.state == "recover" or e.state == "flinch" or e.state == "stagger" then
    if e.stateT <= 0 then e:setState("move") e.orbit = nil e.staggered = false end
  end
end

function AI.ranged(e, dt, p, w)
  local d = e:dist(p)
  e:faceTo(p)
  local R = e.def.range
  if e.state == "move" then
    local ang
    if d < R * 0.45 then ang = e.faceAng + math.pi elseif d > R * 0.9 then ang = e.faceAng else ang = e.faceAng + math.pi / 2 * (e.orbit or 1) end
    if math.random() < 0.004 then e.orbit = -(e.orbit or 1) end
    e:steer(ang, e.speed * e:speedMul(), dt)
    e.cd = e.cd - dt
    if e.cd <= 0 and d < R * 1.1 and w:losClear(e.x, e.y, p.x, p.y) then
      e:setState("windup", e.def.windup / (e.atkSpeed or 1)) e.windupMax = e.stateT
      AU.sfx("telegraph", 0.25)
    end
  elseif e.state == "windup" then
    if e.stateT <= 0 then
      local s = e.def.shot
      e:shoot(p, s.count, s.spread, s.speed, s.color, e.dmg)
      e:setState("recover", 0.35) e.cd = e.def.cd / (e.atkSpeed or 1)
    end
  elseif e.state == "recover" or e.state == "flinch" or e.state == "stagger" then
    if e.stateT <= 0 then e:setState("move") e.staggered = false end
  end
end

function AI.shield(e, dt, p, w)
  local d = e:dist(p)
  -- shield turns slowly towards player
  local want = U.angle(e.x, e.y, p.x, p.y)
  local diff = U.angdiff(e.faceAng, want)
  e.faceAng = e.faceAng + U.clamp(diff, -2.4 * dt, 2.4 * dt)
  e.face = math.cos(e.faceAng) >= 0 and 1 or -1
  if (e.shieldBroken or 0) > 0 then e.shieldBroken = e.shieldBroken - dt e.shieldUp = false elseif e.state ~= "windup" and e.state ~= "recover" then e.shieldUp = true end
  if e.state == "move" then
    e:steer(want, e.speed * e:speedMul(), dt)
    e.cd = e.cd - dt
    if d < e.def.range and e.cd <= 0 then
      e:setState("windup", e.def.windup / (e.atkSpeed or 1)) e.windupMax = e.stateT e.shieldUp = false
      e.faceAng = want
      e:coneZone(e.def.range + 26, 1.7, e.stateT, e.dmg, 320)
      AU.sfx("telegraph", 0.3)
    end
  elseif e.state == "windup" then
    if e.stateT <= 0 then e:setState("recover", 0.7) e.cd = e.def.cd e.kx, e.ky = e.kx + math.cos(e.faceAng) * 220, e.ky + math.sin(e.faceAng) * 220 end
  elseif e.state == "recover" or e.state == "flinch" or e.state == "stagger" then
    e.shieldUp = (e.state ~= "stagger")
    if e.state == "recover" then e.shieldUp = false end
    if e.stateT <= 0 then e:setState("move") e.staggered = false e.shieldUp = true end
  end
end

function AI.exploder(e, dt, p, w)
  local d = e:dist(p)
  e:faceTo(p)
  if e.state == "move" then
    e:steer(e.faceAng, e.speed * e:speedMul(), dt)
    if d < 62 then
      e:setState("fuse", e.def.fuse) e.windupMax = e.stateT
      e.fuseZone = e:circleZone(e.x, e.y, e.def.blast, e.def.fuse, e.dmg, e.def.element == "fire" and {1, 0.5, 0.1} or {1, 0.3, 0.3})
      e.fuseZone.update = function(z) if e.dead then z.dead = true end z.x, z.y = e.x, e.y end
      AU.sfx("telegraph", 0.5)
    end
  elseif e.state == "fuse" then
    if e.stateT <= 0 then
      e.exploded = true
      Combat.kill(w, e, {kind = "self"})
    end
  elseif e.state == "flinch" or e.state == "stagger" then
    if e.stateT <= 0 then e:setState("move") end
  end
end

function AI.summoner(e, dt, p, w)
  local d = e:dist(p)
  e:faceTo(p)
  U.remove_if(e.minions, function(m) return m.dead or m.remove end)
  if e.state == "move" then
    local ang = e.faceAng + (d < 260 and math.pi or (d > 420 and 0 or math.pi / 2))
    e:steer(ang, e.speed * e:speedMul(), dt)
    e.cd = e.cd - dt
    if e.cd <= 0 and #e.minions < e.def.maxMinions then
      e:setState("windup", 0.9) e.windupMax = 0.9
      FX.ring(e.x, e.y, 10, 80, 0.9, {0.8, 0.4, 1})
      AU.sfx("enemy_summon", 0.7)
    end
  elseif e.state == "windup" then
    if e.stateT <= 0 then
      local Enemy_ = Enemy
      for i = 1, 2 do
        if #e.minions < e.def.maxMinions then
          local a = math.random() * 6.28
          local mx, my = e.x + math.cos(a) * 60, e.y + math.sin(a) * 60
          if w:blocked(mx, my, 14) then mx, my = e.x, e.y end
          local m = Enemy_.new(w, e.def.minion, mx, my, {diff = {hp = 0.7, dmg = 0.8}, spawnDelay = 0.5})
          m.noCount = false m.minionOf = e m.shardsVal = 0
          w:addEnemy(m) e.minions[#e.minions + 1] = m
        end
      end
      e:setState("recover", 0.5) e.cd = e.def.cd
    end
  elseif e.state == "recover" or e.state == "flinch" or e.state == "stagger" then
    if e.stateT <= 0 then e:setState("move") end
  end
end

function AI.heavy(e, dt, p, w)
  local d = e:dist(p)
  e:faceTo(p)
  if e.state == "move" then
    e:steer(e.faceAng, e.speed * e:speedMul(), dt)
    e.cd = e.cd - dt
    if d < e.def.range + 20 and e.cd <= 0 then
      e:setState("windup", e.def.windup / (e.atkSpeed or 1)) e.windupMax = e.stateT
      if math.random() < 0.5 then
        e:circleZone(e.x, e.y, e.def.blast, e.stateT, e.dmg, e.def.element == "fire" and {1, 0.4, 0.1} or {1, 0.25, 0.25}, {kb = 360})
      else
        e:coneZone(e.def.range + 50, 1.5, e.stateT, e.dmg * 1.1, 360)
      end
      AU.sfx("telegraph", 0.4)
    end
  elseif e.state == "windup" then
    e.faceAng = U.angle(e.x, e.y, p.x, p.y)
    if e.stateT <= 0 then e:setState("recover", 0.9) e.cd = e.def.cd FX.shake(3, 0.15) end
  elseif e.state == "recover" or e.state == "flinch" or e.state == "stagger" then
    if e.stateT <= 0 then e:setState("move") e.staggered = false end
  end
end

function AI.flyer(e, dt, p, w)
  local d = e:dist(p)
  e:faceTo(p)
  local R = e.def.range
  if e.state == "move" then
    e.orbitA = (e.orbitA or math.random() * 6.28) + dt * 1.1 * (e.def.shot and 0.5 or 1)
    local tx, ty = p.x + math.cos(e.orbitA) * R * 0.6, p.y + math.sin(e.orbitA) * R * 0.6
    local ang = U.angle(e.x, e.y, tx, ty)
    e:steer(ang, e.speed * e:speedMul() * (U.dist(e.x, e.y, tx, ty) > 40 and 1 or 0.3), dt)
    e.cd = e.cd - dt
    if e.cd <= 0 then
      e:setState("windup", e.def.windup / (e.atkSpeed or 1)) e.windupMax = e.stateT
      e.dashAng = U.angle(e.x, e.y, p.x, p.y)
      if not e.def.shot then
        e.zoneL = w:addZone({team = "enemy", shape = "line", x = e.x, y = e.y, x2 = e.x + math.cos(e.dashAng) * 320, y2 = e.y + math.sin(e.dashAng) * 320, w = e.r * 2, delay = e.stateT, life = 0.02, dmg = 0, color = {1, 0.3, 0.2}})
        e.zoneL.update = function(z) if e.dead or e.state ~= "windup" then z.dead = true end z.x, z.y = e.x, e.y z.x2, z.y2 = e.x + math.cos(e.dashAng) * 320, e.y + math.sin(e.dashAng) * 320 end
      end
      AU.sfx("telegraph", 0.25)
    end
  elseif e.state == "windup" then
    if not e.def.shot then e.dashAng = U.angle(e.x, e.y, p.x, p.y) end
    if e.stateT <= 0 then
      if e.def.shot then local s = e.def.shot e:shoot(p, s.count, s.spread, s.speed, s.color, e.dmg) e:setState("recover", 0.4) e.cd = e.def.cd
      else e:setState("dash", 0.4) e.hitDash = false AU.sfxv("enemy_swing", 0.6) end
    end
  elseif e.state == "dash" then
    local sp = 460
    w:move(e, math.cos(e.dashAng) * sp * dt, math.sin(e.dashAng) * sp * dt)
    if not e.hitDash and U.dist(e.x, e.y, p.x, p.y) < e.r + p.r + 8 then
      if Combat.hurtPlayer(w, p, e.dmg, {sx = e.x, sy = e.y, kb = 200}) then e.hitDash = true end
      if p.dodging then e.hitDash = true end
    end
    if e.stateT <= 0 then e:setState("recover", 0.5) e.cd = e.def.cd end
  elseif e.state == "recover" or e.state == "flinch" or e.state == "stagger" then
    if e.stateT <= 0 then e:setState("move") e.staggered = false end
  end
end

function AI.caster(e, dt, p, w)
  local d = e:dist(p)
  e:faceTo(p)
  local R = e.def.range
  if e.state == "move" then
    local ang = e.faceAng + (d < R * 0.5 and math.pi or (d > R and 0 or math.pi / 2 * (e.orbit or 1)))
    if math.random() < 0.004 then e.orbit = -(e.orbit or 1) end
    e:steer(ang, e.speed * e:speedMul(), dt)
    e.cd = e.cd - dt
    if e.cd <= 0 and d < R * 1.2 then
      e:setState("windup", e.def.windup / (e.atkSpeed or 1)) e.windupMax = e.stateT
      local col = e.def.color or {1, 0.4, 0.3}
      local n = (e.def.element == "ice" or e.def.element == "fire") and 3 or 2
      for i = 1, n do
        local ox = i == 1 and 0 or U.rand(-110, 110)
        local oy = i == 1 and 0 or U.rand(-110, 110)
        local tx, ty = p.x + p.vxs * 0.35 + ox, p.y + p.vys * 0.35 + oy
        e:circleZone(tx, ty, e.def.blast, e.stateT + (i - 1) * 0.18, e.dmg, col)
      end
      AU.sfx("telegraph", 0.35)
    end
  elseif e.state == "windup" then
    if e.stateT <= 0 then e:setState("recover", 0.5) e.cd = e.def.cd end
  elseif e.state == "recover" or e.state == "flinch" or e.state == "stagger" then
    if e.stateT <= 0 then e:setState("move") e.staggered = false end
  end
end
Enemy.AI = AI

-- training dummy: stands still, tracks damage per second, heals when left alone
AI.dummy = function(self, dt, p, w)
  self.idleT = (self.idleT or 0) + dt
  local lost = self.maxhp - self.hp
  if lost > (self.lastLost or 0) + 0.01 then
    self.idleT = 0
    self.combatT = (self.combatT or 0) + dt
    self.lastLost = lost
  end
  if self.idleT > 0.2 and (self.combatT or 0) > 0 then self.combatT = self.combatT + dt end
  if lost > 0 then
    self.dps = lost / math.max(1, (self.combatT or 1))
    if self.idleT > 3 then self.hp = self.maxhp self.lastLost = 0 self.combatT = 0 end
  end
  self.faceAng = 0
end

function Enemy:update(dt)
  local w = self.world
  local p = w.player
  self.t = self.t + dt
  if self.hitFlash > 0 then self.hitFlash = self.hitFlash - dt end
  if self.dead then
    self.deadT = self.deadT + dt
    if self.deadT > 0.6 then self.remove = true end
    return
  end
  if self.spawning then
    self.spawnT = self.spawnT - dt
    if self.spawnT <= 0 then self.spawning = false end
    return
  end
  -- statuses
  local s = self.status
  for k, v in pairs(s) do
    v.t = v.t - dt
    if v.dps then
      v.acc = v.acc + dt
      if v.acc >= 0.5 then v.acc = v.acc - 0.5 Combat.dot(w, self, v.dps * 0.5, k == "burn" and "fire" or (k == "poison" and "poison" or "blood")) if self.dead then return end end
      if k == "burn" and math.random() < 0.3 then FX.emit({x = self.x + U.rand(-8, 8), y = self.y - self.r, vy = -50, life = 0.4, s0 = 14, s1 = 3, r = 1, g = 0.5, b = 0.1, a0 = 0.8}) end
    end
    if v.t <= 0 then s[k] = nil end
  end
  -- knockback
  if math.abs(self.kx) + math.abs(self.ky) > 4 then
    w:move(self, self.kx * dt, self.ky * dt)
    local d = math.exp(-8 * dt) self.kx, self.ky = self.kx * d, self.ky * d
  end
  if self.stateT > 0 then self.stateT = self.stateT - dt end
  if (self.frozenT or 0) > 0 then self.frozenT = self.frozenT - dt return end
  if s.freeze or s.stun or s.shock and not self.boss then
    return
  end
  if w.timeStop and w.timeStop > 0 then return end
  if not p or p.dead then return end
  if self.onUpdate then self:onUpdate(dt) end
  local ai = AI[self.arch]
  if ai then ai(self, dt, p, w) end
  if self.fly == false then w:clampInside(self) end
  -- elite spawner
  if self.elite and self.elite.spawner then
    self.spawnT = (self.spawnT or 6) - dt
    if self.spawnT <= 0 and #self.minions < 3 then
      self.spawnT = 8
      local reg = Data.region[w.region]
      local m = Enemy.new(w, reg.minion, self.x + 30, self.y, {diff = {hp = 0.6, dmg = 0.7}, spawnDelay = 0.4})
      m.shardsVal = 0 w:addEnemy(m) self.minions[#self.minions + 1] = m
      AU.sfx("enemy_summon", 0.5)
    end
  end
end

function Enemy:onDeath(info)
  local w = self.world
  if self.exploded then
    -- fuse completed: the zone already damaged the player
    return
  end
  if self.arch == "exploder" then
    Combat.explode(w, self.x, self.y, self.def.blast * 0.7, {dmg = self.dmg * 0.0, kind = "zone"}, "player", {1, 0.5, 0.2})
    local p = w.player
    if p and U.dist(p.x, p.y, self.x, self.y) < self.def.blast * 0.7 + p.r then Combat.hurtPlayer(w, p, self.dmg * 0.5, {sx = self.x, sy = self.y, kb = 260}) end
  end
  if self.elite and self.elite.explode then
    FX.ring(self.x, self.y, 10, 120, 0.4, {1, 0.7, 0.1}, true)
    local p = w.player
    if p and U.dist(p.x, p.y, self.x, self.y) < 120 + p.r then Combat.hurtPlayer(w, p, self.dmg * 0.8, {sx = self.x, sy = self.y, kb = 300}) end
  end
end

function Enemy:draw()
  local w = self.world
  local d = self.def
  if self.spawning then
    local k = 1 - self.spawnT / self.spawnMax
    lg.setBlendMode("add")
    lg.setColor(0.7, 0.3, 1, 0.5)
    A.drawC("ring", self.x, self.y, 0, (0.4 + k * 0.5) * self.r / 14, (0.4 + k * 0.5) * self.r / 14 * 0.8)
    lg.setColor(1, 0.8, 1, k)
    A.drawC("glow", self.x, self.y - 10, 0, k * self.r / 12, k * self.r / 12)
    lg.setBlendMode("alpha")
    if k > 0.6 then
      lg.setColor(1, 1, 1, (k - 0.6) / 0.4)
      A.draw("shadow", self.x, self.y, 0, 0.5, 0.5)
    end
    return
  end
  local st = "walk"
  local spd = 0.8
  local atk = 0
  if self.state == "windup" or self.state == "fuse" then st = "windup" atk = 1 - (self.stateT / math.max(0.01, self.windupMax or 0.5)) spd = 0
  elseif self.state == "dash" then st = "attack" atk = 0.5
  elseif self.state == "recover" then st = "attack" atk = 0.7 + 0.3 * (1 - self.stateT / 0.5) spd = 0
  elseif self.state == "flinch" then st = "hurt" spd = 0
  elseif self.state == "stagger" then st = "stagger" spd = 0 end
  local tint = nil
  if self.status.freeze then tint = {0.6, 0.85, 1} elseif self.status.burn then tint = {1, 0.75, 0.6} elseif self.status.poison then tint = {0.7, 1, 0.6} end
  if self.state == "fuse" then
    local f = math.floor(self.t * 14) % 2 == 0
    tint = f and {1, 0.5, 0.4} or {1, 1, 1}
  end
  local glow = nil
  if self.elite then glow = {self.elite.color[1], self.elite.color[2], self.elite.color[3], 0.55 + 0.2 * math.sin(self.t * 4)} end
  local frozen = (w.timeStop and w.timeStop > 0) or self.status.freeze
  Puppet.draw(d.spr, self.x, self.y, {sc = self.sc, face = self.face, t = frozen and 0 or self.t, state = st, speed = spd, atk = atk, flash = self.hitFlash > 0 and self.hitFlash / 0.12 or 0,
    death = self.dead and math.min(1, self.deadT / 0.5) or 0, tint = tint, glow = glow, hover = self.hover > 0 and (self.hover + math.sin(self.t * 4) * 4) or 0})
  -- shield
  if self.shield and self.shieldUp and not self.dead then
    lg.setColor(0.7, 0.85, 1, 0.55)
    local a0 = self.faceAng - (d.shieldArc or 2.2) / 2
    lg.setLineWidth(5)
    lg.arc("line", "open", self.x, self.y - 14, self.r + 12, a0, a0 + (d.shieldArc or 2.2), 16)
    lg.setLineWidth(1)
  end
  -- hp bar
  if not self.dead and (self.hp < self.maxhp or self.elite) then
    local bw = self.elite and 48 or 34
    local bx, by = self.x - bw / 2, self.y - Puppet.height(d.spr, self.sc) - 10 - self.hover
    lg.setColor(0, 0, 0, 0.7) lg.rectangle("fill", bx - 1, by - 1, bw + 2, 7)
    local c = self.elite and self.elite.color or {0.9, 0.2, 0.25}
    lg.setColor(c[1], c[2], c[3], 1) lg.rectangle("fill", bx, by, bw * math.max(0, self.hp / self.maxhp), 5)
    if self.poise and self.maxPoise then lg.setColor(1, 0.9, 0.5, 0.9) lg.rectangle("fill", bx, by + 6, bw * math.max(0, self.poise / self.maxPoise), 2) end
    if (self.armor or 0) > 0 then lg.setColor(0.7, 0.75, 0.9, 1) lg.rectangle("fill", bx, by + 8, bw * math.min(1, self.armor / (self.def.armor or 1)), 2) end
  end
  lg.setColor(1, 1, 1, 1)
end

return Enemy
