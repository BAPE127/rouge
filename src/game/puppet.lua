-- Cut-out puppet renderer: animates generated creature parts (body/head/arms/feet/tail/extra) procedurally.
local A = require("src.core.assets")
local lg = love.graphics
local sin, cos, abs = math.sin, math.cos, math.abs

local P = {}
local BASE = 0.62  -- world scale of a size-1.0 creature


-- Pixel-art mode (rig.px): crisp integer positions, no squash / lean (pixel art must not be resampled), baked wing + wheel frames.
local floor = math.floor
local function drawPx(id, x, y, o, rig)
  local s = o.sc or 1
  local K = 2 * s                       -- world units per atlas pixel
  local function snap(v) return floor(v / K + 0.5) * K end
  local face = o.face or 1
  local t = o.t or 0
  local st = o.state or "idle"
  local spd = o.speed or 0
  local alpha = o.alpha or 1
  local dthk = o.death or 0
  local hover = o.hover or 0

  local bob, lunge, headOff = 0, 0, 0
  local armA, armB = 0.12, -0.12
  local footA, footB = 0, 0
  local ph = floor(t * 3) % 2           -- 2-frame idle breath
  if st == "idle" or (st == "walk" and spd < 0.05) then
    bob = -ph armA = 0.12 + 0.06 * ph armB = -0.12 - 0.06 * (1 - ph)
  elseif st == "walk" then
    local sw = sin(t * 11)
    bob = (abs(sw) > 0.6) and -1 or 0
    armA = 0.15 + sw * 0.6 * spd armB = -0.15 - sw * 0.6 * spd
    footA = floor(sw * 3 * spd + 0.5) footB = -footA
  elseif st == "attack" then
    local a = o.atk or 0
    lunge = (a < 0.5 and a * 2 or 1 - (a - 0.5)) * 3
    headOff = 1
    armB = -1.5 + 2.2 * (a < 0.4 and a / 0.4 or 1) armA = 0.7
  elseif st == "cast" then
    armA, armB = 2.4 + 0.15 * sin(t * 12), -2.4 - 0.15 * sin(t * 12)
    bob = -2 - floor(1.5 + 1.5 * sin(t * 8))
  elseif st == "hurt" then
    lunge = -3 armA = 1.1 armB = -1.1 headOff = -1
  elseif st == "dodge" then
    bob = 3 lunge = 3 armA = 1.4 armB = 0.9 footA = 3 footB = -3
  elseif st == "windup" then
    local a = o.atk or 0
    armB = -2.2 * a armA = 0.5 lunge = -2 * a headOff = -1
  elseif st == "victory" then
    bob = -floor(abs(sin(t * 6)) * 5) armA = 2.8 armB = -2.8
  elseif st == "stagger" then
    lunge = (floor(t * 30) % 2 == 0) and 2 or -2
  end
  local sink = 0
  if dthk > 0 then sink = floor(dthk * 12) alpha = alpha * (1 - dthk * dthk) armA, armB = 1.2, -1.2 end

  local bx = snap(x + lunge * face * K) 
  local by = snap(y - hover) + (bob + sink) * K
  local tr, tg, tb = 1, 1, 1
  if o.tint then tr, tg, tb = o.tint[1], o.tint[2], o.tint[3] end

  lg.setColor(1, 1, 1, alpha * (hover > 0 and 0.55 or 1))
  A.draw("shadow", snap(x), snap(y) + 2, 0, s * 0.62, s * 0.5)

  if o.glow and o.glow[4] and o.glow[4] > 0 then
    local g = o.glow
    lg.setBlendMode("add")
    lg.setColor(g[1], g[2], g[3], (g[4] or 0.5) * alpha * (0.85 + 0.15 * sin(t * 2.5)))
    A.drawC("pglow", bx, by - rig.sy * K, 0, s * 1.55, s * 1.55)
    lg.setBlendMode("alpha")
  end

  local function sx(px) return px * face end
  local function put(name, px, py, flip, r)
    lg.push() lg.translate(sx(px) * K + bx, py * K + by) lg.scale(face * (flip and -1 or 1), 1)
    if r and r ~= 0 then lg.rotate(r) end
    A.draw(id .. "." .. name, 0, 0, 0, s, s) lg.pop()
  end
  local function parts(flashPass)
    if flashPass then lg.setBlendMode("add") lg.setColor(1, 1, 1, o.flash * 0.9 * alpha) else lg.setColor(tr, tg, tb, alpha) end
    if not flashPass then
      -- wheels turn behind the wings (4 baked rotation frames)
      for w = 1, rig.wheels do
        local fr = floor(t * (w == 1 and 3.5 or 5)) % 4
        if w == 2 then fr = 3 - fr end
        lg.setBlendMode("add") lg.setColor(1, 0.95, 0.8, 0.55 * alpha)
        lg.push() lg.translate(bx, by - (rig.sy + 4) * K) A.draw(id .. ".wheel" .. w .. "_" .. fr, 0, 0, 0, s, s) lg.pop()
        lg.setBlendMode("alpha") lg.setColor(tr, tg, tb, alpha)
        lg.push() lg.translate(bx, by - (rig.sy + 4) * K) A.draw(id .. ".wheel" .. w .. "_" .. fr, 0, 0, 0, s, s) lg.pop()
      end
      local wf = (hover > 0 and floor(t * 5) or floor(t * 1.6)) % 2
      for i = rig.wings, 1, -1 do
        for sd = -1, 1, 2 do
          lg.setColor(tr, tg, tb, alpha)
          lg.push() lg.translate(bx + sd * 3 * K, by - ((rig.wy and rig.wy > 0) and rig.wy or (rig.sy + 1)) * K) lg.scale(-sd, 1)
          A.draw(id .. ".wing" .. i .. "_" .. wf, 0, 0, 0, s, s) lg.pop()
        end
      end
    end
    local fa, fb = footA, footB
    local aA, aB = armA, armB
    if rig.hound then aA, aB = armA * 0.35, armB * 0.35 end
    if rig.tail and not flashPass then
      put("tail_" .. (floor(t * 3.2) % 2), -(rig.tx or 6), -(rig.ty or 14), false)
    end
    put("foot", -rig.hip + fa, 0, false) put("foot", rig.hip + fb, 0, false)
    put("arm", -rig.sx, -rig.sy, false, aA)
    put("body", 0, 0, false)
    if not rig.nohead then put("head", headOff + (rig.hx or 0), -rig.neck, false) end
    if not flashPass then
      if rig.halo then
        local hy = (rig.hy and -rig.hy or -(rig.neck + 35)) + (ph == 1 and -1 or 0)
        lg.setColor(1, 0.95, 0.75, alpha) put("halo", 0, hy, false)
        lg.setBlendMode("add") lg.setColor(1, 0.9, 0.5, 0.35 * alpha) put("halo", 0, hy, false) lg.setBlendMode("alpha") lg.setColor(tr, tg, tb, alpha)
      end
    end
    put("arm", rig.sx, -rig.sy, false, aB)
    if rig.shield and not flashPass then put("shield", rig.sx + (rig.sdx or 4), -rig.sy + (rig.sdy or 9), false) end
    if flashPass then lg.setBlendMode("alpha") end
  end
  parts(false)
  if (o.flash or 0) > 0.02 then parts(true) end

  local w = o.weapon
  if w then
    local hx = bx + face * rig.sx * K * 0.9
    local hy = by - rig.sy * K * 0.45
    local ang = floor(w.angle / (math.pi / 12) + 0.5) * (math.pi / 12)   -- quantise to 15deg so rotated pixels stay tidy
    lg.setColor(tr, tg, tb, alpha)
    local sy = cos(ang) < 0 and -1 or 1
    A.draw(w.spr, snap(hx + (w.dx or 0)), snap(hy + (w.dy or 0)), ang, s, s * sy)
  end
  lg.setColor(1, 1, 1, 1)
  return bx, by - rig.sy * K
end

-- o: sc, face(+1/-1), t, state(idle|walk|attack|cast|hurt|dodge|windup|victory|stagger), speed(0..1), atk(0..1), flash(0..1),
--    alpha, death(0..1), weapon={spr,scale,angle}, tint, glow={r,g,b,a}, hover(px)
function P.draw(id, x, y, o)
  local rig = A.rigs[id]
  if not rig then return end
  if rig.px then return drawPx(id, x, y, o, rig) end
  local sc = BASE * rig.size * (o.sc or 1)
  local face = o.face or 1
  local t = o.t or 0
  local st = o.state or "idle"
  local spd = o.speed or 0
  local alpha = o.alpha or 1
  local dthk = o.death or 0
  local hover = o.hover or 0
  local K = 2 * sc

  local bob, lean, sqx, sqy, headLag = 0, 0, 1, 1, 0
  local armA, armB = 0.2, -0.2
  local footA, footB = 0, 0
  local lunge = 0
  if st == "idle" or (st == "walk" and spd < 0.05) then
    local b = sin(t * 3.2)
    sqy = 1 + 0.03 * b sqx = 1 - 0.02 * b
    armA = 0.2 + 0.1 * sin(t * 3.2 + 1) armB = -0.2 - 0.1 * sin(t * 3.2)
    headLag = 0.04 * sin(t * 3.2 - 0.6)
  elseif st == "walk" then
    local s = sin(t * 11)
    bob = -abs(s) * 5 * spd
    lean = 0.08 * spd
    armA = 0.2 + s * 0.7 * spd armB = -0.2 - s * 0.7 * spd
    footA = s * 7 * spd footB = -s * 7 * spd
    sqy = 1 + 0.04 * abs(s) * spd sqx = 1 - 0.03 * abs(s) * spd
  elseif st == "attack" then
    local a = o.atk or 0
    local e = a < 0.4 and (a / 0.4) or 1
    lean = 0.25 * (a < 0.5 and a * 2 or (1 - a) * 2)
    lunge = (a < 0.5 and a * 2 or 1 - (a - 0.5)) * 6
    armB = -1.4 + 2.0 * e armA = 0.8
    sqx = 1 + 0.08 * (a < 0.4 and a / 0.4 or 0) sqy = 1 - 0.05 * (a < 0.4 and a / 0.4 or 0)
  elseif st == "cast" then
    armA = -2.6 + 0.2 * sin(t * 12) armB = 2.6 - 0.2 * sin(t * 12)
    armA, armB = 2.4 + 0.2 * sin(t * 12), -2.4 - 0.2 * sin(t * 12)
    bob = -3 - 2 * sin(t * 8)
    sqy = 1.06
  elseif st == "hurt" then
    lean = -0.25 sqx = 1.12 sqy = 0.88 armA = 1.2 armB = -1.2
  elseif st == "dodge" then
    lean = 0.55 sqx = 1.25 sqy = 0.75 armA = 1.5 armB = 1.0
  elseif st == "windup" then
    local a = o.atk or 0
    sqx = 1 + 0.12 * a sqy = 1 - 0.1 * a lean = -0.2 * a armB = -2.2 * a armA = 0.5
  elseif st == "victory" then
    local s = abs(sin(t * 6))
    bob = -s * 14 armA = 2.8 armB = -2.8 sqy = 1 + 0.06 * s
  elseif st == "stagger" then
    lean = 0.3 * sin(t * 30) sqx = 1.1 sqy = 0.92
  end
  if dthk > 0 then
    sqy = sqy * (1 - 0.7 * dthk) sqx = sqx * (1 + 0.3 * dthk) alpha = alpha * (1 - dthk * dthk) lean = lean + 0.8 * dthk
  end

  local bx = x + lunge * face
  local by = y - hover + bob
  local tr, tg, tb = 1, 1, 1
  if o.tint then tr, tg, tb = o.tint[1], o.tint[2], o.tint[3] end

  -- shadow (ground)
  lg.setColor(1, 1, 1, alpha * (hover > 0 and 0.55 or 1))
  A.draw("shadow", x, y + 3, 0, sc * 1.3 * rig.size ^ 0.35, sc * 1.1 * rig.size ^ 0.35)

  if o.glow then
    local g = o.glow
    lg.setBlendMode("add")
    lg.setColor(g[1], g[2], g[3], (g[4] or 0.5) * alpha)
    A.drawC("glow", bx, by - rig.sy * K, 0, sc * 2.2 * rig.size ^ 0.4, sc * 2.2 * rig.size ^ 0.4)
    lg.setBlendMode("alpha")
  end

  local function parts(flashPass)
    if flashPass then lg.setBlendMode("add") lg.setColor(1, 1, 1, o.flash * 0.9 * alpha) else lg.setColor(tr, tg, tb, alpha) end
    local ex = rig.extra
    if rig.angel and not flashPass then
      -- wheels turn behind everything; wings fan out in pairs
      for w = 1, rig.wheels do
        local ws = (w == 1 and 1.6 or 1.1)
        lg.setColor(1, 0.92, 0.7, 0.8 * alpha)
        lg.push() lg.translate(0, -rig.sy * K * 1.15) lg.rotate(t * (w == 1 and 0.7 or -1.1))
        A.draw(id .. ".wheel", 0, 0, 0, sc * ws, sc * ws)
        lg.setBlendMode("add") lg.setColor(1, 0.8, 0.4, 0.25 * alpha) A.draw(id .. ".wheel", 0, 0, 0, sc * ws, sc * ws) lg.setBlendMode("alpha") lg.pop()
      end
      local flap = sin(t * (hover > 0 and 6 or 2.2)) * 0.12
      local base = {0.8, 0.12, -0.6}
      for i = rig.wings, 1, -1 do
        local sw = rig.wsc * (1 - (i - 1) * 0.16)
        for s = -1, 1, 2 do
          lg.setColor(tr, tg, tb, alpha)
          lg.push() lg.translate(s * 5 * sc, -rig.sy * K * 1.02) lg.rotate(s * (flap * i + base[i])) lg.scale(s * sw, sw)
          A.draw(id .. ".wing", 0, 0, 0, sc, sc) lg.pop()
        end
      end
    end
    if ex == "wing" and not flashPass then
      local flap = sin(t * (hover > 0 and 13 or 4)) * 0.45
      for s = -1, 1, 2 do
        lg.push() lg.translate(s * rig.sx * K * 0.5, -rig.sy * K) lg.rotate(s * (flap + 0.2)) lg.scale(s, 1)
        A.draw(id .. ".extra", 0, 0, 0, sc, sc) lg.pop()
      end
    end
    if rig.tail and not flashPass then
      lg.push() lg.translate(-rig.hip * K * 0.6, -rig.sy * K * 0.45) lg.rotate(sin(t * 5) * 0.25 - 0.2)
      A.draw(id .. ".tail", 0, 0, 0, sc, sc) lg.pop()
    end
    -- back arm, feet
    A.draw(id .. ".arm", -rig.sx * K, -rig.sy * K, armA, sc, sc)
    A.draw(id .. ".foot", -rig.hip * K + footA * sc, -1 * K, 0, sc, sc)
    A.draw(id .. ".foot", rig.hip * K + footB * sc, -1 * K, 0, sc, sc)
    A.draw(id .. ".body", 0, 0, 0, sc, sc)
    A.draw(id .. ".head", headLag * K * 6, -rig.neck * K, headLag, sc, sc)
    if not flashPass then
      if ex == "halo" or ex == "crown_spikes" then
        local hy = -(rig.neck + (ex == "halo" and 40 or 30)) * K + sin(t * 2) * 3
        if ex == "halo" then lg.setBlendMode("add") lg.setColor(1, 1, 0.8, alpha) A.draw(id .. ".extra", 0, hy, 0, sc, sc) lg.setBlendMode("alpha") lg.setColor(tr, tg, tb, alpha)
        else A.draw(id .. ".extra", 0, hy, 0, sc, sc) end
      end
      if rig.angel and rig.halo then
        local hy = -(rig.neck + 40) * K + sin(t * 2) * 3
        lg.setColor(1, 0.95, 0.7, alpha) A.draw(id .. ".halo", 0, hy, 0, sc * 0.8, sc * 0.8)
        lg.setBlendMode("add") lg.setColor(1, 0.9, 0.5, 0.5 * alpha) A.draw(id .. ".halo", 0, hy, 0, sc * 0.85, sc * 0.85) lg.setBlendMode("alpha") lg.setColor(tr, tg, tb, alpha)
      end
      if ex == "shield" then
        A.draw(id .. ".extra", (rig.sx + 14) * K, -rig.sy * K * 0.6, 0, sc, sc)
      end
    end
    A.draw(id .. ".arm", rig.sx * K, -rig.sy * K, armB, sc, sc)
    if flashPass then lg.setBlendMode("alpha") end
  end

  lg.push()
  lg.translate(bx, by)
  lg.rotate(lean * face)
  lg.scale(face * sqx, sqy)
  parts(false)
  if (o.flash or 0) > 0.02 then parts(true) end
  lg.pop()

  local w = o.weapon
  if w then
    local hx = bx + face * rig.sx * K * 0.7
    local hy = by - rig.sy * K * 0.55
    local ang = w.angle
    lg.setColor(tr, tg, tb, alpha)
    local sy = cos(ang) < 0 and -1 or 1
    A.draw(w.spr, hx + (w.dx or 0), hy + (w.dy or 0), ang, w.scale * sc / BASE * 0.62, w.scale * sc / BASE * 0.62 * sy)
  end
  lg.setColor(1, 1, 1, 1)
  return bx, by - rig.sy * K  -- body centre
end

function P.height(id, sc) local rig = A.rigs[id] if rig and rig.px then return (rig.top + (rig.halo and 12 or 0)) * 2 * (sc or 1) end return rig and (rig.neck + 30) * 2 * BASE * rig.size * (sc or 1) or 60 end
P.BASE = BASE
return P
