-- Visual effects: particles, effect objects, shake, hitstop, slow-motion, damage numbers, screen overlays.
local U = require("src.core.util")
local A = require("src.core.assets")
local save = require("src.core.save")
local lg = love.graphics

local FX = {parts = {}, free = {}, fxs = {}, nums = {}, shakeAmt = 0, shakeTime = 0, shakeMax = 0.001, hitstop = 0, slow = 1, slowT = 0, slowTarget = 1,
  flashC = {1, 1, 1}, flashA = 0, flashDecay = 3, dark = 0, darkTarget = 0, darkRate = 4, ox = 0, oy = 0, stats = {drawn = 0}}

local function cap() local p = save.settings.particles or 2 return p == 1 and 160 or (p == 2 and 360 or 640) end

function FX.reset()
  FX.parts = {} FX.fxs = {} FX.nums = {} FX.shakeAmt = 0 FX.hitstop = 0 FX.slow = 1 FX.slowT = 0 FX.flashA = 0 FX.dark = 0 FX.darkTarget = 0
end

-- p fields: x,y,vx,vy,life,s0,s1(px),a0,a1,r,g,b,spr,add,rot,vr,drag,gy,fade
function FX.emit(p)
  local parts = FX.parts
  if #parts >= cap() then
    if not p.important then return end
    table.remove(parts, 1)
  end
  p.t = 0
  p.life = p.life or 0.5
  p.s0 = p.s0 or 16 p.s1 = p.s1 or p.s0
  p.a0 = p.a0 or 1 p.a1 = p.a1 or 0
  p.r = p.r or 1 p.g = p.g or 1 p.b = p.b or 1
  p.spr = p.spr or "glow"
  p.vx = p.vx or 0 p.vy = p.vy or 0
  p.rot = p.rot or 0 p.vr = p.vr or 0
  p.drag = p.drag or 0 p.gy = p.gy or 0
  if p.add == nil then p.add = true end
  parts[#parts + 1] = p
  return p
end

function FX.burst(x, y, n, o)
  o = o or {}
  local c = o.color or {1, 1, 1}
  for i = 1, n do
    local a = o.angle and (o.angle + (math.random() - 0.5) * (o.spread or 6.28)) or math.random() * 6.28
    local sp = U.rand(o.smin or 60, o.smax or 220)
    FX.emit({x = x + U.rand(-(o.jitter or 0), o.jitter or 0), y = y + U.rand(-(o.jitter or 0), o.jitter or 0), vx = math.cos(a) * sp, vy = math.sin(a) * sp,
      life = U.rand(o.lmin or 0.25, o.lmax or 0.55), s0 = o.s0 or 14, s1 = o.s1 or 2, r = c[1], g = c[2], b = c[3], a0 = o.a0 or 1, a1 = 0,
      spr = o.spr or "glow_s", drag = o.drag or 3, gy = o.gy or 0, add = o.add, rot = math.random() * 6.28, vr = U.rand(-4, 4), important = o.important})
  end
end

function FX.sparks(x, y, c, n, ang)
  FX.burst(x, y, n or 6, {color = c or {1, 0.9, 0.6}, angle = ang, spread = ang and 1.6 or 6.28, smin = 140, smax = 380, lmin = 0.12, lmax = 0.3, s0 = 22, s1 = 3, spr = "spark", drag = 4})
end

-- generic timed effect objects: {t,life, update=fn(self,dt), draw=fn(self), layer="ground"|"top"}
function FX.add(e) e.t = 0 e.layer = e.layer or "top" FX.fxs[#FX.fxs + 1] = e return e end

function FX.ring(x, y, r0, r1, life, c, thick, layer)
  return FX.add({x = x, y = y, life = life, layer = layer or "top", c = c or {1, 1, 1}, draw = function(s)
    local k = s.t / s.life
    local r = U.lerp(r0, r1, U.ease.outCubic(k))
    lg.setColor(s.c[1], s.c[2], s.c[3], (1 - k) * 0.9)
    A.drawC(thick and "ring_thick" or "ring", s.x, s.y, 0, r * 2 / 256, r * 2 / 256 * 0.78)
  end})
end

function FX.slashSprite(x, y, ang, scale, sprite, c, life, flipY)
  return FX.add({x = x, y = y, life = life or 0.18, layer = "top", draw = function(s)
    local k = s.t / s.life
    lg.setColor(c[1], c[2], c[3], (1 - k * k) * 0.95)
    local sc = scale * (0.9 + 0.2 * U.ease.outQuad(k))
    A.draw(sprite, s.x, s.y, ang, sc, flipY and -sc or sc)
  end})
end

function FX.beamFx(x1, y1, x2, y2, w, c, life)
  local ang = U.angle(x1, y1, x2, y2)
  local len = U.dist(x1, y1, x2, y2)
  return FX.add({life = life or 0.25, layer = "top", draw = function(s)
    local k = s.t / s.life
    lg.setColor(c[1], c[2], c[3], (1 - k) * 0.95)
    A.draw("beam", x1, y1, ang, len / 256, w / 48 * (1 - k * 0.6))
    lg.setBlendMode("add")
    lg.setColor(1, 1, 1, (1 - k) * 0.5)
    A.draw("beam", x1, y1, ang, len / 256, w / 48 * 0.4 * (1 - k))
    lg.setBlendMode("alpha")
  end})
end

local zig = {}
function FX.lightning(x1, y1, x2, y2, c, life, w)
  local segs = math.max(4, math.floor(U.dist(x1, y1, x2, y2) / 28))
  local pts = {}
  local dx, dy = (x2 - x1) / segs, (y2 - y1) / segs
  local nx, ny = -dy, dx
  local nl = math.sqrt(nx * nx + ny * ny) + 1e-6
  nx, ny = nx / nl, ny / nl
  for i = 0, segs do
    local off = (i == 0 or i == segs) and 0 or U.rand(-16, 16)
    pts[#pts + 1] = x1 + dx * i + nx * off
    pts[#pts + 1] = y1 + dy * i + ny * off
  end
  c = c or {0.7, 0.9, 1}
  return FX.add({life = life or 0.2, layer = "top", draw = function(s)
    local k = s.t / s.life
    lg.setBlendMode("add")
    lg.setLineWidth((w or 4) * 2 * (1 - k * 0.5))
    lg.setColor(c[1], c[2], c[3], (1 - k) * 0.45)
    lg.line(pts)
    lg.setLineWidth((w or 4) * 0.8)
    lg.setColor(1, 1, 1, (1 - k))
    lg.line(pts)
    lg.setLineWidth(1)
    lg.setBlendMode("alpha")
  end})
end

function FX.shake(amt, dur)
  amt = amt * (save.settings.screenShake or 1)
  if amt > FX.shakeAmt * (FX.shakeTime / FX.shakeMax) then
    FX.shakeAmt = amt FX.shakeTime = dur or 0.2 FX.shakeMax = FX.shakeTime
  end
end
function FX.hitstopFor(sec) if save.settings.hitstop ~= false and sec > FX.hitstop then FX.hitstop = math.min(sec, 0.14) end end
function FX.slowmo(scale, dur) FX.slowTarget = scale FX.slowT = dur end
function FX.flash(c, a, decay) FX.flashC = c or {1, 1, 1} FX.flashA = math.max(FX.flashA, (save.settings.flash == false) and a * 0.3 or a) FX.flashDecay = decay or 3 end
function FX.darken(amount) FX.darkTarget = amount end

function FX.number(x, y, text, c, big)
  if save.settings.damageNumbers == false then return end
  local n = FX.nums
  if #n > 36 then table.remove(n, 1) end
  n[#n + 1] = {x = x + U.rand(-8, 8), y = y, vy = -70 - (big and 30 or 0), t = 0, life = big and 0.9 or 0.65, text = text, c = c or {1, 1, 1}, big = big}
end

-- returns game dt (0 during hitstop, scaled during slow-mo)
function FX.update(dt)
  -- real-time things
  if FX.shakeTime > 0 then
    FX.shakeTime = FX.shakeTime - dt
    local k = math.max(FX.shakeTime, 0) / FX.shakeMax
    local a = FX.shakeAmt * k
    FX.ox, FX.oy = (math.random() - 0.5) * 2 * a, (math.random() - 0.5) * 2 * a
    if FX.shakeTime <= 0 then FX.shakeAmt = 0 FX.ox, FX.oy = 0, 0 end
  end
  if FX.flashA > 0 then FX.flashA = math.max(0, FX.flashA - dt * FX.flashDecay) end
  FX.dark = U.damp(FX.dark, FX.darkTarget, FX.darkRate, dt)
  if FX.slowT > 0 then
    FX.slowT = FX.slowT - dt
    FX.slow = U.damp(FX.slow, FX.slowTarget, 18, dt)
    if FX.slowT <= 0 then FX.slowTarget = 1 end
  else
    FX.slow = U.damp(FX.slow, 1, 8, dt)
    if FX.slow > 0.99 then FX.slow = 1 end
  end
  if FX.hitstop > 0 then
    FX.hitstop = FX.hitstop - dt
    return 0
  end
  return dt * FX.slow
end

-- simulation-time update (particles etc.)
function FX.simulate(dt)
  local parts = FX.parts
  local j = 1
  for i = 1, #parts do
    local p = parts[i]
    p.t = p.t + dt
    if p.t < p.life then
      if p.drag > 0 then local d = math.max(0, 1 - p.drag * dt) p.vx, p.vy = p.vx * d, p.vy * d end
      p.vy = p.vy + p.gy * dt
      p.x = p.x + p.vx * dt p.y = p.y + p.vy * dt
      p.rot = p.rot + p.vr * dt
      parts[j] = p j = j + 1
    end
  end
  for i = #parts, j, -1 do parts[i] = nil end
  local fxs = FX.fxs
  j = 1
  for i = 1, #fxs do
    local e = fxs[i]
    e.t = e.t + dt
    if e.update then e:update(dt) end
    if e.t < e.life and not e.dead then fxs[j] = e j = j + 1 end
  end
  for i = #fxs, j, -1 do fxs[i] = nil end
  local n = FX.nums
  j = 1
  for i = 1, #n do
    local d = n[i]
    d.t = d.t + dt d.y = d.y + d.vy * dt d.vy = d.vy * (1 - 3 * dt)
    if d.t < d.life then n[j] = d j = j + 1 end
  end
  for i = #n, j, -1 do n[i] = nil end
end

function FX.drawEffects(layer)
  local fxs = FX.fxs
  for i = 1, #fxs do
    local e = fxs[i]
    if e.layer == layer then e:draw() end
  end
  lg.setColor(1, 1, 1, 1)
end

function FX.drawParticles()
  local parts = FX.parts
  local mode = nil
  for pass = 1, 2 do
    local wantAdd = pass == 1
    lg.setBlendMode(wantAdd and "add" or "alpha")
    for i = 1, #parts do
      local p = parts[i]
      if (p.add and true or false) == wantAdd then
        local k = p.t / p.life
        local s = U.lerp(p.s0, p.s1, k)
        local a = U.lerp(p.a0, p.a1, k)
        lg.setColor(p.r, p.g, p.b, a)
        local w = A.size(p.spr)
        if w > 0 then A.drawC(p.spr, p.x, p.y, p.rot, s / w, s / w) end
      end
    end
  end
  lg.setBlendMode("alpha")
  lg.setColor(1, 1, 1, 1)
  FX.stats.drawn = #parts
end

function FX.drawNumbers()
  local f1, f2 = A.font(22, "ui"), A.font(34, "ui")
  for i = 1, #FX.nums do
    local d = FX.nums[i]
    local k = d.t / d.life
    local a = k < 0.7 and 1 or (1 - (k - 0.7) / 0.3)
    local f = d.big and f2 or f1
    lg.setFont(f)
    local w = f:getWidth(d.text)
    local sc = d.big and (1 + 0.5 * math.max(0, 1 - k * 5)) or 1
    lg.setColor(0, 0, 0, a * 0.8)
    lg.print(d.text, d.x - w / 2 * sc + 2, d.y + 2, 0, sc, sc)
    lg.setColor(d.c[1], d.c[2], d.c[3], a)
    lg.print(d.text, d.x - w / 2 * sc, d.y, 0, sc, sc)
  end
  lg.setColor(1, 1, 1, 1)
end

function FX.drawOverlays(W, H)
  if FX.dark > 0.01 then lg.setColor(0.02, 0, 0.06, FX.dark) lg.rectangle("fill", 0, 0, W, H) end
  if FX.flashA > 0.01 then lg.setColor(FX.flashC[1], FX.flashC[2], FX.flashC[3], FX.flashA) lg.rectangle("fill", 0, 0, W, H) end
  lg.setColor(1, 1, 1, 1)
end

return FX
