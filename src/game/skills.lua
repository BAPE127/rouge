-- Weapon attack execution: combo steps, charge attacks and special attacks. All hit shapes live here.
local U = require("src.core.util")
local FX = require("src.core.fx")
local AU = require("src.core.audio")
local Combat = require("src.game.combat")

local S = {timers = {}}

function S.reset() S.timers = {} end
function S.after(delay, fn) S.timers[#S.timers + 1] = {t = delay, fn = fn} end
function S.update(dt)
  local ts = S.timers
  for i = #ts, 1, -1 do
    local t = ts[i]
    t.t = t.t - dt
    if t.t <= 0 then table.remove(ts, i) t.fn() end
  end
end

function S.element(p)
  local best, br = "celestial", 0   -- holy gold-white unless a rune says otherwise
  for id, r in pairs(p.st.activeRunes or {}) do
    if r > br and id ~= "nature" and id ~= "celestial" then best, br = id, r end
  end
  return best
end

local function slashFx(p, def, scaleMul)
  local arc = def.arc or 120
  local spr = arc <= 100 and "slash2" or (arc <= 140 and "slash1" or (arc <= 220 and "slash3" or "slash_full"))
  local c = Combat.ELEM[S.element(p)] or {1, 1, 1}
  local col = {0.9 + c[1] * 0.1, 0.9 + c[2] * 0.1, 0.95}
  if p.st.activeRunes and next(p.st.activeRunes) then col = {(1 + c[1]) / 2, (1 + c[2]) / 2, (1 + c[3]) / 2} end
  local sc = (def.range or 100) / 120 * (scaleMul or 1)
  FX.slashSprite(p.x, p.y - 14, p.aim, sc, spr, col, 0.2, (def.swing or 1) < 0)
end

local function baseInfo(p, def, extra)
  local W = p.weapon
  local info = {dmg = W.dmg * (def.mul or 1), kind = "melee", ang = p.aim, kb = def.kb, hs = def.hs, shake = def.shake, stagger = def.stagger, armor = def.armor, critAdd = def.critAdd, finisher = def.finisher,
    element = S.element(p) == "arcane" and "phys" or S.element(p)}
  if extra then for k, v in pairs(extra) do info[k] = v end end
  return info
end

local function hitAll(p, list, info, fromX, fromY)
  local n = 0
  for _, e in ipairs(list) do
    local i2 = U.copy(info)
    i2.ang = U.angle(fromX or p.x, fromY or p.y, e.x, e.y)
    if info.kb and info.kb < 0 then i2.ang = U.angle(e.x, e.y, fromX or p.x, fromY or p.y) i2.kb = -info.kb end
    if Combat.hit(p.world, e, i2) > 0 then n = n + 1 end
  end
  return n
end
S.hitAll = hitAll

function S.projectile(p, ang, info, speed, size, color, o)
  o = o or {}
  local pr = {team = "player", x = p.x + math.cos(ang) * 26, y = p.y - 16 + math.sin(ang) * 26, vx = math.cos(ang) * speed, vy = math.sin(ang) * speed, size = size, color = color, info = info,
    pierce = o.pierce, life = o.life or 1.2, trail = true, r = o.r or size * 0.6, sprite = o.sprite, sc = o.sc, spin = o.spin, onHit = o.onHit, onExpire = o.onExpire, onWall = o.onWall}
  p.world:addProjectile(pr)
  return pr
end

function S.meleeStep(p, def)
  local w = p.world
  local ox, oy = p.x, p.y - 10
  local info = baseInfo(p, def)
  local W = p.weapon
  local f = p.st.f
  if def.kind == "arc" then
    local list = w:enemiesInArc(ox, oy, p.aim, def.range, math.rad(def.arc))
    slashFx(p, def)
    local n = hitAll(p, list, info, ox, oy)
    if n == 0 then p.missed = true end
    if W.id == "scythe" and n > 0 and n >= 3 then p:heal(n * 0.5, true) end
    if def.finisher then
      if f.swordWave and W.id == "sword" then
        S.projectile(p, p.aim, {dmg = W.dmg * 1.1, kind = "proj", kb = 120, hs = 0.02, shake = 1, element = "arcane", noGain = true}, 620, 30, {0.6, 0.8, 1}, {pierce = 99, life = 0.7, sprite = "slash2", sc = 0.9})
      end
      if f.axeExec and W.id == "axe" then for _, e in ipairs(list) do if e.hp < e.maxhp * 0.4 then Combat.hit(w, e, {dmg = info.dmg * 2, kind = "melee", noProc = true, hs = 0.05}) end end end
    end
  elseif def.kind == "thrust" then
    local x2, y2 = ox + math.cos(p.aim) * def.range, oy + math.sin(p.aim) * def.range
    local list = w:enemiesInLine(ox, oy, x2, y2, def.width)
    local c = {1, 1, 0.9}
    FX.add({life = 0.16, layer = "top", draw = function(s)
      local k = s.t / s.life
      love.graphics.setBlendMode("add") love.graphics.setColor(c[1], c[2], c[3], (1 - k) * 0.9)
      require("src.core.assets").draw("streak", ox, oy, p.aim, def.range / 256, def.width / 48 * 0.9)
      love.graphics.setBlendMode("alpha")
    end})
    hitAll(p, list, info, ox, oy)
    if f.spearStorm and #list > 0 then require("src.game.effects").chain(p, list[1], 2, info.dmg * 0.4) end
  elseif def.kind == "circle" then
    FX.slashSprite(p.x, p.y - 14, p.aim, def.range / 120, "slash_full", {0.9, 0.5, 1}, 0.25)
    FX.ring(p.x, p.y, 20, def.range, 0.25, {0.8, 0.4, 1})
    local list = w:enemiesInCircle(ox, oy, def.range)
    hitAll(p, list, info, ox, oy)
  elseif def.kind == "proj" then
    local el = S.element(p)
    local col = Combat.ELEM[el] or {0.6, 0.7, 1}
    local count = def.count or 1
    local pierce = f.staffPrism and 1 or 0
    local mul = f.staffPrism and 1.25 or 1
    for i = 1, count do
      local a = p.aim + (count > 1 and ((i - 1) / (count - 1) - 0.5) * (def.spread or 0.3) * 2 or 0)
      local i2 = U.copy(info) i2.kind = "spell" i2.element = el i2.dmg = info.dmg * mul i2.ang = a
      S.projectile(p, a, i2, def.speed, def.size, col, {pierce = pierce, life = 0.9})
    end
    p:addUlt(0.6 * (W.def.manaRegen and 3 or 1), true)
    FX.burst(p.x + math.cos(p.aim) * 30, p.y - 16 + math.sin(p.aim) * 30, 5, {color = col, s0 = 18, s1 = 3, smin = 40, smax = 150, lmin = 0.15, lmax = 0.3})
  end
  if def.finisher then FX.shake(def.shake or 3, 0.15) end
end

-- ===== charge attacks =====
function S.charge(p, cd)
  local w = p.world
  local W = p.weapon
  local f = p.st.f
  p.chargeReady = false
  p.state = "special"
  p.atkT = 0
  p.aim = p:computeAim()
  p.face = math.cos(p.aim) >= 0 and 1 or -1
  p.atkDef = {pose = "heavy", dur = 0.5, hit = 0}
  p.atkDur = 0.5 p.atkSp = 1 p.fired = true
  AU.sfxv(cd.sfx, 1, 0.05)
  local base = W.dmg * cd.mul
  local info = {dmg = base, kind = "melee", kb = cd.kb, hs = cd.hs, shake = cd.shake, stagger = cd.stagger, armor = cd.armor, charged = true, finisher = true, critAdd = 0.15}
  local ox, oy = p.x, p.y - 10
  local k = cd.kind
  if k == "spin" then
    local range = cd.range * (f.swordSpin and 1.25 or 1)
    local function spin()
      FX.slashSprite(p.x, p.y - 14, p.t * 8, range / 120, "slash_full", {0.7, 0.9, 1}, 0.28)
      FX.ring(p.x, p.y, 20, range, 0.3, {0.7, 0.9, 1}, true)
      FX.shake(cd.shake, 0.2)
      hitAll(p, w:enemiesInCircle(p.x, p.y - 10, range), info)
    end
    spin()
    if f.swordSpin then S.after(0.18, function() AU.sfx("swing_great", 0.8) spin() end) end
    p.atkDur = f.swordSpin and 0.55 or 0.4
  elseif k == "overhead" then
    p.atkDur = 0.6
    S.after(cd.delay or 0.18, function()
      local cx, cy = ox + math.cos(p.aim) * 90, oy + math.sin(p.aim) * 90
      local function quake(r, mul)
        FX.ring(cx, cy, 10, r, 0.4, {1, 0.9, 0.6}, true)
        FX.burst(cx, cy, 20, {color = {1, 0.9, 0.7}, s0 = 30, s1 = 5, smin = 100, smax = 360, lmin = 0.3, lmax = 0.7})
        FX.shake(cd.shake * mul, 0.35)
        local i2 = U.copy(info) i2.dmg = info.dmg * mul
        hitAll(p, w:enemiesInCircle(cx, cy, r), i2, cx, cy)
      end
      AU.sfx("special_slam", 1)
      quake(cd.range, 1)
      if f.gsAfter then S.after(0.4, function() AU.sfx("special_slam", 0.7) quake(cd.range * 1.4, 0.6) end) end
    end)
  elseif k == "flurry" then
    p.atkDur = 0.5
    p.dodging = true p.inv = 0.5 p.dodgeT = 0.5
    local steps = cd.hits
    for i = 1, steps do
      S.after(i * 0.045, function()
        w:move(p, math.cos(p.aim) * cd.dash / steps, math.sin(p.aim) * cd.dash / steps)
        FX.slashSprite(p.x, p.y - 14, p.aim + U.rand(-1, 1), 0.5, "slash2", {0.9, 0.5, 1}, 0.12, i % 2 == 0)
        AU.sfxv("swing_dagger", 0.5, 0.15)
        hitAll(p, w:enemiesInCircle(p.x, p.y - 10, cd.range), {dmg = base, kind = "melee", kb = cd.kb, hs = 0.01, shake = 1, critAdd = 0.2})
      end)
    end
    S.after(0.4, function() p.dodging = false end)
  elseif k == "whirl" then
    p.atkDur = cd.ticks * 0.14 + 0.1
    p.ultInv = 0.2
    for i = 1, cd.ticks do
      S.after((i - 1) * 0.14, function()
        FX.slashSprite(p.x, p.y - 14, i * 2.2, cd.range / 120, "slash_full", {1, 0.6, 0.3}, 0.2)
        AU.sfxv("swing_axe", 0.6, 0.1)
        FX.shake(2, 0.1)
        hitAll(p, w:enemiesInCircle(p.x, p.y - 10, cd.range), info)
      end)
    end
  elseif k == "lunge" then
    p.atkDur = 0.45
    p.dodging = true p.dodgeT = 0.5
    local x2, y2 = ox + math.cos(p.aim) * cd.range, oy + math.sin(p.aim) * cd.range
    local list = w:enemiesInLine(ox, oy, x2, y2, cd.width)
    FX.beamFx(ox, oy, x2, y2, cd.width, {1, 1, 0.7}, 0.3)
    hitAll(p, list, info, ox, oy)
    local steps = 6
    for i = 1, steps do S.after(i * 0.025, function() w:move(p, math.cos(p.aim) * cd.dash / steps, math.sin(p.aim) * cd.dash / steps) end) end
    S.after(0.25, function() p.dodging = false end)
  elseif k == "harvest" then
    p.atkDur = 0.6
    FX.ring(p.x, p.y, cd.range, 20, 0.3, {0.8, 0.3, 1}, true)
    local list = w:enemiesInCircle(p.x, p.y - 10, cd.range)
    for _, e in ipairs(list) do if not e.boss then local a = U.angle(e.x, e.y, p.x, p.y) e.kx, e.ky = e.kx + math.cos(a) * 700, e.ky + math.sin(a) * 700 end end
    S.after(0.25, function()
      FX.slashSprite(p.x, p.y - 14, p.aim, 1.4, "slash_full", {0.85, 0.3, 1}, 0.3)
      FX.ring(p.x, p.y, 20, 140, 0.3, {0.8, 0.3, 1}, true)
      FX.shake(cd.shake, 0.25)
      local hit = hitAll(p, w:enemiesInCircle(p.x, p.y - 10, 150), U.copy(info))
      p:heal(math.min(5, hit) * p.maxhp * (cd.heal or 0.03))
    end)
  elseif k == "orb" then
    local el = S.element(p)
    local col = Combat.ELEM[el] or {0.6, 0.7, 1}
    local i2 = U.copy(info) i2.kind = "spell" i2.element = el
    local pr = S.projectile(p, p.aim, i2, cd.speed, cd.size, col, {pierce = 99, life = 1.6, r = 26})
    pr.onHit = function(pp, e)
      FX.ring(e.x, e.y, 10, cd.radius, 0.3, col, true)
      for _, o in ipairs(w:enemiesInCircle(e.x, e.y, cd.radius)) do
        if o ~= e then Combat.hit(w, o, {dmg = base * 0.4, kind = "spell", element = el, noProc = true, noGain = true, hs = 0, shake = 1, kb = 100}) end
      end
      if f.staffChain then require("src.game.effects").chain(p, e, 3, base * 0.4) end
    end
    FX.burst(p.x + math.cos(p.aim) * 30, p.y - 16, 12, {color = col, s0 = 28, s1 = 4, smin = 60, smax = 220})
  end
  p.holdT = 0
end

-- ===== specials =====
function S.special(p, id)
  local w = p.world
  local W = p.weapon
  local ox, oy = p.x, p.y - 10
  local el = S.element(p)
  local col = Combat.ELEM[el] or {0.6, 0.8, 1}
  local f = p.st.f
  if id == "sword_wave" then
    for i = -1, 1, 1 do
      local a = p.aim + i * 0.18
      S.projectile(p, a, {dmg = W.dmg * 1.5, kind = "special", kb = 220, hs = 0.04, shake = 3, element = el == "arcane" and "arcane" or el}, 780, 30, {0.6, 0.85, 1}, {pierce = 99, life = 0.75, sprite = "slash2", sc = 1.0})
    end
    return 0.32
  elseif id == "gs_quake" then
    local n = 6
    for i = 1, n do
      S.after(0.1 + i * 0.07, function()
        local cx, cy = ox + math.cos(p.aim) * i * 62, oy + math.sin(p.aim) * i * 62
        FX.ring(cx, cy, 8, 80, 0.3, {1, 0.85, 0.5}, true)
        FX.burst(cx, cy, 6, {color = {0.9, 0.8, 0.6}, s0 = 22, s1 = 4, smin = 60, smax = 220})
        FX.shake(4, 0.15)
        AU.sfxv("special_slam", 0.4, 0.2)
        S.hitAll(p, w:enemiesInCircle(cx, cy, 64), {dmg = W.dmg * 1.5, kind = "special", kb = 360, hs = 0.05, shake = 3, stagger = 120, ang = p.aim}, cx, cy)
      end)
    end
    if f.gsAfter then S.after(0.9, function() FX.shake(6, 0.3) S.hitAll(p, w:enemiesInCircle(ox + math.cos(p.aim) * 200, oy + math.sin(p.aim) * 200, 150), {dmg = W.dmg * 1.2, kind = "special", kb = 300, stagger = 80}) end) end
    return 0.7
  elseif id == "dg_knives" then
    for i = 1, 5 do
      local a = p.aim + (i - 3) * 0.2
      S.projectile(p, a, {dmg = W.dmg * 1.1, kind = "special", kb = 60, hs = 0.015, shake = 1, critAdd = 0.2, element = "phys"}, 760, 18, {1, 0.9, 1}, {pierce = 2, life = 0.7, sprite = "w.dagger", sc = 0.7, spin = 20,
        onHit = function(pr, e) if f.dgVenom then e:addStatus("poison", 4, 5 + p.run.depth * 0.5) end end})
    end
    return 0.28
  elseif id == "axe_leap" then
    p.dodging = true p.dodgeT = 0.5
    local steps = 8
    for i = 1, steps do S.after(i * 0.03, function() w:move(p, math.cos(p.aim) * 230 / steps, math.sin(p.aim) * 230 / steps) end) end
    S.after(0.32, function()
      p.dodging = false
      FX.ring(p.x, p.y, 10, 140, 0.35, {1, 0.7, 0.3}, true)
      FX.burst(p.x, p.y, 16, {color = {1, 0.8, 0.5}, s0 = 28, s1 = 4, smin = 100, smax = 340})
      FX.shake(9, 0.35) AU.sfx("special_slam", 1)
      S.hitAll(p, w:enemiesInCircle(p.x, p.y, 140), {dmg = W.dmg * 2.4, kind = "special", kb = 400, hs = 0.1, shake = 6, armor = 160, stagger = 100})
    end)
    return 0.5
  elseif id == "spear_rush" then
    p.dodging = true p.dodgeT = 0.5
    local carried = {}
    local steps = 8
    for i = 1, steps do
      S.after(i * 0.025, function()
        w:move(p, math.cos(p.aim) * 300 / steps, math.sin(p.aim) * 300 / steps)
        FX.emit({x = p.x, y = p.y - 14, life = 0.25, s0 = 30, s1 = 4, r = 1, g = 1, b = 0.8, a0 = 0.5})
        for _, e in ipairs(w:enemiesInCircle(p.x + math.cos(p.aim) * 30, p.y + math.sin(p.aim) * 30, 34)) do
          if not e.boss then carried[e] = true end
        end
        for e in pairs(carried) do if not e.dead then e.x, e.y = p.x + math.cos(p.aim) * 36 + U.rand(-8, 8), p.y + math.sin(p.aim) * 36 + U.rand(-8, 8) end end
      end)
    end
    S.after(0.25, function()
      p.dodging = false
      local list = {}
      for e in pairs(carried) do if not e.dead then list[#list + 1] = e end end
      local mul = f.spearImpale and 1.4 or 1
      S.hitAll(p, list, {dmg = W.dmg * 2.2 * mul, kind = "special", kb = 520, hs = 0.08, shake = 5, stagger = 80})
      FX.ring(p.x + math.cos(p.aim) * 40, p.y, 10, 100, 0.25, {1, 1, 0.7})
    end)
    return 0.45
  elseif id == "scythe_reap" then
    FX.ring(p.x, p.y, 280, 30, 0.4, {0.8, 0.3, 1}, true)
    for _, e in ipairs(w:enemiesInCircle(p.x, p.y, 280)) do if not e.boss then local a = U.angle(e.x, e.y, p.x, p.y) e.kx, e.ky = e.kx + math.cos(a) * 800, e.ky + math.sin(a) * 800 end end
    S.after(0.35, function()
      FX.slashSprite(p.x, p.y - 14, p.aim, 1.5, "slash_full", {0.85, 0.25, 1}, 0.3)
      FX.ring(p.x, p.y, 20, 160, 0.3, {0.8, 0.3, 1}, true)
      FX.shake(7, 0.25) AU.sfx("swing_scythe", 1)
      local n = S.hitAll(p, w:enemiesInCircle(p.x, p.y - 10, 160), {dmg = W.dmg * 2.0, kind = "special", kb = 300, hs = 0.08, shake = 4})
      p:heal(math.min(8, n) * p.maxhp * 0.025)
    end)
    return 0.6
  elseif id == "staff_nova" then
    FX.ring(p.x, p.y, 10, 190, 0.45, col, true)
    FX.burst(p.x, p.y - 20, 24, {color = col, s0 = 26, s1 = 4, smin = 120, smax = 380, lmin = 0.3, lmax = 0.6})
    FX.shake(5, 0.25)
    local list = w:enemiesInCircle(p.x, p.y - 10, 190)
    S.hitAll(p, list, {dmg = W.dmg * 2.2, kind = "spell", element = el, kb = 280, hs = 0.06, shake = 4})
    for _, e in ipairs(list) do e:addStatus("slow", 2.5, 0.4) end
    p:addUlt(3, true)
    return 0.45
  end
  return 0.3
end

return S
