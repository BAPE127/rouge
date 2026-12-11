-- The player: movement, combo attacks, charge, dodge, special, ultimate trigger, status, drawing.
local U = require("src.core.util")
local A = require("src.core.assets")
local FX = require("src.core.fx")
local AU = require("src.core.audio")
local input = require("src.core.input")
local Weapons = require("src.data.weapons")
local Classes = require("src.data.classes")
local Stats = require("src.game.stats")
local Effects = require("src.game.effects")
local Puppet = require("src.game.puppet")
local Combat = require("src.game.combat")
local Skills = require("src.game.skills")
local lg = love.graphics

local P = {}
P.__index = P

function P.new(world, run)
  local self = setmetatable({}, P)
  self.world, self.run = world, run
  self.cls = Classes[run.class]
  self.x, self.y = 640, 520
  self.r = 13
  self.face = 1
  self.aim = 0
  self.vx, self.vy = 0, 0
  self.vxs, self.vys = 0, 0
  self.kx, self.ky = 0, 0
  self.state = "idle"
  self.t = 0
  self.inv = 0
  self.hurtT = 0
  self.comboIdx = 0
  self.comboT = 0
  self.atkT = 0
  self.status_ = {}
  self.trail = {}
  self.ultMeter = 0
  world.player = self
  run.player = self
  self:refresh(true)
  self.hp = run.hp or self.maxhp
  return self
end

function P:refresh(first)
  local run = self.run
  self.st = Stats.compute(run)
  local st = self.st
  local oldMax = self.maxhp
  self.maxhp = st.maxHp
  if not first and oldMax and self.maxhp > oldMax then self.hp = self.hp + (self.maxhp - oldMax) end
  if self.hp then self.hp = math.min(self.hp, self.maxhp) end
  self.handlers = Effects.build(st)
  local kind = run.weaponKind
  local W = Weapons[kind]
  local item = run.equipped.weapon
  local power = item and item.power or 1
  self.weapon = {id = kind, def = W, power = power, dmg = W.dmg * power, magic = W.magic, critBonus = W.critBonus, aspd = W.aspd, lifesteal = W.lifesteal}
  if item and item.unique then self.weapon.unique = item.unique end
  if W.lifesteal then st.lifesteal = st.lifesteal + W.lifesteal end
  if st.f.scytheSiphon and kind == "scythe" then st.lifesteal = st.lifesteal * 2 end
  local dd = W.dodge
  self.dodgeMax = dd.charges + (self.cls.extraDodge or 0)
  if self.dodgeCharges == nil then self.dodgeCharges = self.dodgeMax end
  if self.ultMeter == nil then self.ultMeter = 0 end
end

function P:fire(event, ctx)
  local hs = self.handlers
  for i = 1, #hs do
    local h = hs[i]
    local f = h.h[event]
    if f then f(self, ctx, h.n) end
  end
end

function P:aspdMul() return (self.weapon.aspd) * (1 + self.st.aspd + ((self.frenzy or 0) * 0.03)) * (self.status_.haste and 1.25 or 1) end

function P:heal(n, quiet)
  n = n * (1 + (self.st.healing or 0))
  if self.hp >= self.maxhp then
    if self.st.f["combo_blood+nature"] and n >= 1 then self.shield = math.min(self.maxhp * 0.2, (self.shield or 0) + n * 0.5) end
    return
  end
  local before = self.hp
  self.hp = math.min(self.maxhp, self.hp + n)
  local got = self.hp - before
  if not quiet or got >= 3 then FX.number(self.x, self.y - 56, "+" .. math.max(1, math.floor(got)), {0.4, 1, 0.5}) end
end

function P:addUlt(n, kill)
  if n <= 0 then return end
  local before = self.ultMeter
  local gain = n * (1 + self.st.ultRegen) * (self.st.ultGain or 1)
  self.ultMeter = math.min(100, self.ultMeter + gain)
  if before < self.st.ultCost and self.ultMeter >= self.st.ultCost then
    AU.sfx("ult_ready", 0.9)
    FX.flash({0.7, 0.5, 1}, 0.2, 2)
    FX.burst(self.x, self.y - 30, 14, {color = {0.8, 0.6, 1}, s0 = 24, s1 = 3, smin = 100, smax = 260})
  end
end

function P:status(kind, dur) self.status_[kind] = math.max(self.status_[kind] or 0, dur) end

function P:perfectDodge(info)
  AU.sfx("perfect_dodge", 1)
  FX.number(self.x, self.y - 70, "PERFECT!", {0.6, 1, 1}, true)
  FX.ring(self.x, self.y, 10, 90, 0.35, {0.6, 1, 1})
  local lv = self.st.f.perfectDodge or 0
  if lv > 0 or self.st.f.perfectUlt then
    self:addUlt(6 + lv * 3, true)
    FX.slowmo(0.35, 0.5)
    self.perfectBuff = 3 self.nextCrit = true
  else
    FX.slowmo(0.6, 0.25)
  end
  self:fire("onPerfect", {})
end

function P:tryDie()
  local st = self.st
  if st.f.phoenix and not self.run.phoenixUsed then
    self.run.phoenixUsed = true self.hp = self.maxhp * 0.4
    FX.flash({1, 0.6, 0.2}, 0.7, 1.2) FX.ring(self.x, self.y, 20, 300, 0.6, {1, 0.6, 0.2}, true) AU.sfx("heal", 1)
    FX.number(self.x, self.y - 70, "REBORN", {1, 0.7, 0.3}, true) self.inv = 2 return
  end
  if st.f.u_lifeshard and not self.run.lifeshardUsed then
    self.run.lifeshardUsed = true self.hp = self.maxhp * 0.5 self.inv = 2
    FX.flash({0.6, 1, 0.8}, 0.6, 1.2) FX.number(self.x, self.y - 70, "AEGIS", {0.6, 1, 0.8}, true) return
  end
  self.dead = true
  self.state = "dead"
  self.deadT = 0
  AU.sfx("player_die", 1)
  FX.slowmo(0.3, 1.5) FX.shake(10, 0.6) FX.flash({1, 0.1, 0.1}, 0.5, 1.2)
end

-- ===== aiming =====
function P:computeAim()
  local ax, ay = input.aim()
  local mx, my = input.move()
  local a
  if ax ~= 0 or ay ~= 0 then a = math.atan2(ay, ax)
  elseif mx ~= 0 or my ~= 0 then a = math.atan2(my, mx)
  else a = self.aim end
  -- soft auto-aim
  local best, bd = nil, 1e9
  for _, e in ipairs(self.world.enemies) do
    if not e.dead and not e.spawning then
      local d = U.dist(self.x, self.y, e.x, e.y)
      if d < 300 then
        local ea = U.angle(self.x, self.y, e.x, e.y)
        local diff = math.abs(U.angdiff(a, ea))
        if diff < 0.95 and d + diff * 120 < bd then best, bd = ea, d + diff * 120 end
      end
    end
  end
  if best and not (ax ~= 0 or ay ~= 0) then a = a + U.angdiff(a, best) * 0.85 end
  return a
end

-- ===== attacks =====
function P:startAttack(step)
  local W = self.weapon.def
  local def = W.combo[step]
  self.comboIdx = step
  self.atkDef = def
  self.state = "attack"
  self.atkT = 0
  self.fired = false
  local sp = self:aspdMul()
  self.atkSp = sp
  self.atkDur = def.dur / sp
  self.atkHit = def.hit / sp
  self.atkCancel = def.cancel / sp
  self.aim = self:computeAim()
  self.face = math.cos(self.aim) >= 0 and 1 or -1
  AU.sfxv(def.sfx, 0.7, 0.06)
  if def.lunge and def.lunge > 0 then
    self.kx, self.ky = self.kx + math.cos(self.aim) * def.lunge * 3.0 * math.min(1.3, sp), self.ky + math.sin(self.aim) * def.lunge * 3.0 * math.min(1.3, sp)
  end
  input.consume("attack")
end

function P:fireAttack()
  self.fired = true
  Skills.meleeStep(self, self.atkDef)
end

function P:tryDodge()
  if self.dodgeCharges < 1 then return false end
  local dd = self.weapon.def.dodge
  self.dodgeCharges = self.dodgeCharges - 1
  local mx, my = input.move()
  local a
  if mx ~= 0 or my ~= 0 then a = math.atan2(my, mx) else a = self.aim + 0 end
  if mx == 0 and my == 0 then a = self.face > 0 and 0 or math.pi end
  self.dodgeAng = a
  self.dodgeDist = dd.dist * (1 + self.st.dodgeDist)
  self.dodgeDur = dd.time
  self.dodgeT = 0
  self.state = "dodge"
  self.dodging = true
  self.perfectDone = false
  self.inv = math.max(self.inv, 0)
  self.dodgeInv = dd.inv
  self.face = math.cos(a) >= 0 and 1 or -1
  self.dodgeStart = {x = self.x, y = self.y}
  AU.sfx("dodge", 0.7)
  FX.burst(self.x, self.y, 5, {color = {1, 1, 1}, s0 = 16, s1 = 3, smin = 20, smax = 100, lmin = 0.2, lmax = 0.35, a0 = 0.6})
  input.consume("dodge")
  local cls = self.run.class
  if cls == "runeblade" then self:addUlt(2, true) end
  if self.cls.momentum then self.momentumT = self.cls.momentum FX.number(self.x, self.y - 70, "MOMENTUM", {1, 0.6, 0.4}) end
  self:fire("onDodge", {x = self.x, y = self.y, ang = a})
  if self.st.f.dgBlink then self.blinkHit = {} end
  return true
end

function P:tryUlt()
  local Ult = require("src.game.ultimates")
  if self.ultMeter < self.st.ultCost - 0.01 then
    AU.sfx("error", 0.5) FX.number(self.x, self.y - 70, "NOT READY", {0.8, 0.6, 1}) return
  end
  self.ultMeter = self.ultMeter - self.st.ultCost
  self.run.stats.ults = (self.run.stats.ults or 0) + 1
  Ult.cast(self, self.run.ult)
  input.consume("ult")
end

function P:trySpecial()
  if (self.specialCd or 0) > 0 then return false end
  local def = self.weapon.def.special
  local cd = def.cd
  if self.st.f.specialCd then cd = cd * 0.7 end
  if self.st.f.rune_arcane then cd = cd * (1 - 0.05 * self.st.f.rune_arcane) end
  self.specialCd = cd
  self.specialMax = cd
  self.aim = self:computeAim()
  self.face = math.cos(self.aim) >= 0 and 1 or -1
  AU.sfx(def.sfx, 0.9)
  local dur = Skills.special(self, def.id)
  self.state = "special"
  self.atkT = 0
  self.atkDur = dur or 0.4
  self.atkSp = 1
  self.atkDef = {pose = "cast", dur = dur, hit = 0}
  self.fired = true
  self:fire("onSpecial", {})
  input.consume("special")
  return true
end

function P:useItem()
  if self.run.potions <= 0 then AU.sfx("error", 0.5) return end
  if self.hp >= self.maxhp then return end
  self.run.potions = self.run.potions - 1
  self:heal(self.maxhp * 0.4)
  AU.sfx("heal", 0.9)
  FX.burst(self.x, self.y - 20, 12, {color = {0.4, 1, 0.5}, s0 = 20, s1 = 3, smin = 30, smax = 140, gy = -60})
end

-- ===== update =====
function P:update(dt)
  local w = self.world
  self.t = self.t + dt
  if self.dead then
    self.deadT = (self.deadT or 0) + dt
    return
  end
  local st = self.st
  if self.inv > 0 then self.inv = self.inv - dt end
  if self.hurtT > 0 then self.hurtT = self.hurtT - dt end
  if (self.ultInv or 0) > 0 then self.ultInv = self.ultInv - dt end
  if (self.specialCd or 0) > 0 then self.specialCd = self.specialCd - dt * (1 + (self.cls.specialHaste or 0)) end
  if (self.momentumT or 0) > 0 then self.momentumT = self.momentumT - dt end
  if (self.victoryT or 0) > 0 then
    self.victoryT = self.victoryT - dt
    local mx_, my_ = input.move()
    if math.abs(mx_) + math.abs(my_) > 0.3 or input.down("attack") or input.down("dodge") then self.victoryT = 0 end
    self.victory = self.victoryT > 0
  end
  if (self.perfectBuff or 0) > 0 then self.perfectBuff = self.perfectBuff - dt end
  for k, v in pairs(self.status_) do self.status_[k] = v - dt if self.status_[k] <= 0 then self.status_[k] = nil end end
  -- dodge charge regen
  if self.dodgeCharges < self.dodgeMax then
    local rt = self.weapon.def.dodge.regen * (1 - st.dodgeCd) * (self.cls.base.dodgeCd and 0.8 or 1)
    self.dodgeRegen = (self.dodgeRegen or 0) + dt
    if st.f.u_chronoboots and (self.perfectBuff or 0) > 0 then self.dodgeRegen = self.dodgeRegen + dt * 20 end
    if self.dodgeRegen >= rt then self.dodgeRegen = 0 self.dodgeCharges = self.dodgeCharges + 1 end
  end
  -- shield decay
  if (self.shield or 0) > 0 then self.shield = math.max(0, self.shield - dt * 0.5) end
  -- class passive / hooks tick
  self:fire("onTick", dt)
  if self.cls == Classes.reaper then
    if (self.run.kills - (self.reapMark or 0)) >= 6 then self.reapMark = self.run.kills self:heal(self.maxhp * 0.04) FX.ring(self.x, self.y, 10, 120, 0.3, {0.8, 0.3, 1}) end
  end
  if self.run.regen and self.run.regen > 0 then self:heal(self.run.regen * dt, true) end

  local mx, my = input.move()
  local spdMul = 1
  if self.status_.chill then spdMul = spdMul * 0.6 end
  local cur = self.state
  local maxsp = st.baseSpeed * (1 + st.move) * spdMul
  local tvx, tvy = 0, 0

  if cur == "idle" or cur == "walk" then
    tvx, tvy = mx * maxsp, my * maxsp
    if mx ~= 0 or my ~= 0 then self.face = mx > 0.1 and 1 or (mx < -0.1 and -1 or self.face) self.state = "walk" else self.state = "idle" end
    self.aim = self:computeAim()
    if input.pressed("dodge") or input.buffered("dodge", 0.12) then self:tryDodge()
    elseif input.buffered("attack", 0.14) then
      local nextStep = 1
      if self.comboT > 0 and self.comboIdx < #self.weapon.def.combo then nextStep = self.comboIdx + 1 end
      self:startAttack(nextStep)
    elseif input.pressed("special") then self:trySpecial()
    elseif input.pressed("ult") then self:tryUlt()
    elseif input.pressed("item") then self:useItem()
    elseif input.down("attack") and (input.chargeable ~= false) and self.weapon.def.charge and (self.holdT or 0) > 0.22 then
      self.state = "charge" self.chargeT = 0 self.chargeFx = 0
    end
    if input.down("attack") then self.holdT = (self.holdT or 0) + dt else self.holdT = 0 end
  elseif cur == "attack" or cur == "special" then
    self.atkT = self.atkT + dt
    local def = self.atkDef
    if cur == "attack" then
      tvx, tvy = mx * maxsp * 0.25, my * maxsp * 0.25
      if not self.fired and self.atkT >= self.atkHit then self:fireAttack() end
      -- chaining / cancelling
      if self.fired then
        if input.pressed("dodge") then self:tryDodge() end
        if self.state == "attack" and self.atkT >= self.atkCancel then
          if input.buffered("attack", 0.2) and self.comboIdx < #self.weapon.def.combo then self:startAttack(self.comboIdx + 1)
          elseif input.buffered("attack", 0.2) then self:startAttack(1) end
        end
        if self.state == "attack" and input.pressed("special") and self.atkT >= self.atkCancel then self:trySpecial() end
        if self.state == "attack" and input.pressed("ult") then self:tryUlt() end
      end
      if self.state == "attack" and self.atkT >= self.atkDur then
        self.state = "idle" self.comboT = self.weapon.def.comboReset
        self.holdT = input.down("attack") and 0.3 or 0
      end
    else
      if self.atkT >= self.atkDur then self.state = "idle" end
      if input.pressed("dodge") and self.atkT > 0.15 then self:tryDodge() end
    end
  elseif cur == "charge" then
    local cd = self.weapon.def.charge
    tvx, tvy = mx * maxsp * 0.35, my * maxsp * 0.35
    self.aim = self:computeAim()
    self.chargeT = self.chargeT + dt * (self:aspdMul() ^ 0.5)
    if input.pressed("dodge") then self:tryDodge() self.chargeT = 0
    elseif not input.down("attack") then
      if self.chargeT >= cd.time then
        Skills.charge(self, cd)
      else
        self.state = "idle"
      end
      self.holdT = 0
    else
      self.chargeFx = self.chargeFx + dt
      if self.chargeT >= cd.time and not self.chargeReady then
        self.chargeReady = true AU.sfx("rune_tick", 0.8) FX.burst(self.x, self.y - 30, 10, {color = Classes[self.run.class].color, s0 = 22, s1 = 3, smin = 60, smax = 200})
      end
      if math.random() < 0.5 then
        local a = math.random() * 6.28
        local col = self.cls.color
        FX.emit({x = self.x + math.cos(a) * 60, y = self.y - 24 + math.sin(a) * 60, vx = -math.cos(a) * 140, vy = -math.sin(a) * 140, life = 0.4, s0 = 14, s1 = 2, r = col[1], g = col[2], b = col[3], a0 = 0.8})
      end
    end
    if self.state ~= "charge" then self.chargeReady = false end
  elseif cur == "dodge" then
    self.dodgeT = self.dodgeT + dt
    local sp = self.dodgeDist / self.dodgeDur
    tvx, tvy = math.cos(self.dodgeAng) * sp, math.sin(self.dodgeAng) * sp
    self.vx, self.vy = tvx, tvy
    if self.dodgeT >= (self.dodgeInv or 0.2) then self.dodging = false end
    if self.dodgeT >= self.dodgeDur then
      self.state = "idle" self.dodging = false
      self.vx, self.vy = tvx * 0.2, tvy * 0.2
    end
    self.trail[#self.trail + 1] = {x = self.x, y = self.y, t = 0}
    if self.blinkHit then
      for _, e in ipairs(w:enemiesInCircle(self.x, self.y, 30)) do
        if not self.blinkHit[e] then self.blinkHit[e] = true
          Combat.hit(w, e, {dmg = self.weapon.dmg * 1.2, kind = "melee", kb = 60, hs = 0.03, shake = 2, noProc = true})
          self.nextCrit = true
        end
      end
    end
  elseif cur == "ult" then
    self.ultT = (self.ultT or 0) + dt
    tvx, tvy = 0, 0
  elseif cur == "dead" then
    return
  end
  if self.comboT > 0 then self.comboT = self.comboT - dt end
  if cur ~= "dodge" then
    local accel = 2600 * dt
    self.vx = U.approach(self.vx, tvx, accel)
    self.vy = U.approach(self.vy, tvy, accel)
  end
  self.vxs, self.vys = self.vx, self.vy
  local dx, dy = self.vx * dt, self.vy * dt
  if math.abs(self.kx) + math.abs(self.ky) > 3 then
    dx, dy = dx + self.kx * dt, dy + self.ky * dt
    local d = math.exp(-10 * dt) self.kx, self.ky = self.kx * d, self.ky * d
  end
  w:move(self, dx, dy)
  w:clampInside(self)
  -- trail decay
  for i = #self.trail, 1, -1 do local tr = self.trail[i] tr.t = tr.t + dt if tr.t > 0.25 then table.remove(self.trail, i) end end
  if self.st.f.u_frenzygrips then end
end

-- ===== drawing =====
function P:weaponPose()
  local W = self.weapon.def
  local face = self.face
  local ang = face > 0 and -0.75 or (math.pi + 0.75)
  local dx, dy = 0, 0
  local state = "idle"
  local atk = 0
  local st = self.state
  if st == "attack" and self.atkDef then
    local d = self.atkDef
    local k = self.atkT / self.atkDur
    atk = k
    local hitK = self.atkHit / self.atkDur
    if d.kind == "thrust" then
      local back = (k < hitK) and -(k / hitK) * 14 or ((1 - (k - hitK) / (1 - hitK)) * 0 + 1) * 20
      ang = self.aim
      dx, dy = math.cos(ang) * back, math.sin(ang) * back
    elseif d.kind == "proj" then
      ang = self.aim - 0.2 * d.swing
      local rec = math.max(0, 1 - k * 2)
      dx, dy = -math.cos(ang) * 10 * rec, -math.sin(ang) * 10 * rec
    else
      local arc = math.rad(d.arc or 120)
      local sw = d.swing or 1
      local e = U.ease.outCubic(math.min(1, k / math.max(0.05, hitK + 0.15)))
      ang = self.aim + sw * arc * (e - 0.5) * 1.0 - sw * 0.3 * (1 - e) * 0
    end
    state = "attack"
  elseif st == "special" then
    state = "cast" atk = self.atkT / math.max(0.01, self.atkDur)
    ang = self.aim - 0.4 + atk * 0.8
  elseif st == "charge" then
    state = "windup" atk = math.min(1, self.chargeT / self.weapon.def.charge.time)
    ang = self.aim + math.pi * 0.9 * (1 - atk) * (self.face > 0 and 1 or -1) * 0.5 + 0.0
    ang = self.aim + 0.9 * (self.face > 0 and -1 or 1)
  elseif st == "dodge" then
    ang = self.aim + 2.4 * (self.face > 0 and -1 or 1) state = "dodge"
  elseif st == "walk" then
    state = "walk"
  end
  return state, atk, ang, dx, dy
end

function P:draw()
  local w = self.world
  -- dodge afterimages
  if #self.trail > 0 then
    lg.setBlendMode("add")
    for _, tr in ipairs(self.trail) do
      local a = (1 - tr.t / 0.25) * 0.35
      lg.setColor(self.cls.color[1], self.cls.color[2], self.cls.color[3], a)
      A.drawC("glow", tr.x, tr.y - 24, 0, 0.9, 1.2)
    end
    lg.setBlendMode("alpha")
  end
  local pstate, atk, wang, wdx, wdy = self:weaponPose()
  local mv = math.min(1, math.sqrt(self.vx * self.vx + self.vy * self.vy) / 160)
  local state = self.state
  if state == "idle" or state == "walk" then pstate = "walk" end
  if state == "attack" then pstate = "attack"
  elseif state == "special" then pstate = "cast"
  elseif state == "ult" then
    local k = (self.ultT or 0) / (self.ultDur or 1)
    local pose = self.ultPose or "raise"
    if pose == "raise" then pstate = "cast"
    elseif pose == "crouch" then pstate = k < 0.7 and "windup" or "victory" atk = math.min(1, k / 0.7)
    elseif pose == "slam" then pstate = k < 0.6 and "victory" or "attack" atk = 0.5
    else pstate = k < 0.7 and "windup" or "attack" atk = math.min(1, k / 0.7) end
  elseif state == "charge" then pstate = "windup"
  elseif state == "dodge" then pstate = "dodge"
  elseif state == "dead" then pstate = "hurt" end
  if self.hurtT > 0 and state ~= "ult" then pstate = "hurt" end
  if self.victory then pstate = "victory" end
  local alpha = 1
  if self.inv > 0 and not self.dodging then alpha = (math.floor(self.t * 24) % 2 == 0) and 0.45 or 1 end
  if self.dodging then alpha = 0.55 end
  if (self.ultInv or 0) > 0 then alpha = 1 end
  local weapon = {spr = self.weapon.def.spr, scale = self.weapon.def.scale, angle = wang, dx = wdx, dy = wdy}
  local glow
  if state == "charge" then
    local k = math.min(1, self.chargeT / self.weapon.def.charge.time)
    local c = self.cls.color
    glow = {c[1], c[2], c[3], 0.2 + 0.6 * k}
  elseif (self.perfectBuff or 0) > 0 then glow = {0.6, 1, 1, 0.5} end
  local hover = (state == "ult" and (self.ultPose == "raise") and (10 + 8 * math.sin(self.t * 5))) or 0
  Puppet.draw(self.cls.rig, self.x, self.y, {hover = hover, face = self.face, t = self.t, state = pstate, speed = mv, atk = atk, alpha = alpha, weapon = weapon, glow = glow,
    flash = self.hurtT > 0 and (self.hurtT / 0.28) or 0, death = self.dead and math.min(1, (self.deadT or 0) / 0.8) or 0})
  -- charge ring
  if state == "charge" then
    local cd = self.weapon.def.charge
    local k = math.min(1, self.chargeT / cd.time)
    lg.setColor(1, 1, 1, 0.9)
    lg.setLineWidth(4)
    lg.arc("line", "open", self.x, self.y - 70, 16, -math.pi / 2, -math.pi / 2 + k * math.pi * 2, 24)
    lg.setLineWidth(1)
    if k >= 1 then lg.setBlendMode("add") lg.setColor(1, 1, 0.6, 0.6 + 0.3 * math.sin(self.t * 20)) A.drawC("glow", self.x, self.y - 70, 0, 0.7, 0.7) lg.setBlendMode("alpha") end
  end
  if (self.shield or 0) > 0 then lg.setColor(0.5, 1, 0.8, 0.5) lg.circle("line", self.x, self.y - 26, 30) end
  lg.setColor(1, 1, 1, 1)
end

return P
