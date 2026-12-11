-- 12 ultimates, each with its own runic ritual, glyph, colours, sound and gameplay effect.
local U = require("src.core.util")
local A = require("src.core.assets")
local FX = require("src.core.fx")
local AU = require("src.core.audio")
local save = require("src.core.save")
local Data = require("src.data.ults")
local Combat = require("src.game.combat")
local Skills = require("src.game.skills")
local Ally = require("src.game.ally")
local lg = love.graphics

local Ult = {}
local after = Skills.after

-- ---------- ritual circle visual ----------
-- opts: R (radius), tc (charge time), hold (post-burst fade), runes (count)
function Ult.runeCircle(x, y, id, c1, c2, R, tc, hold, nRunes, follow)
  local N = nRunes or 14
  local seed = 0
  for i = 1, #id do seed = seed + id:byte(i) end
  local circ
  circ = FX.add({x = x, y = y, life = tc + hold, layer = "ground", burstT = nil, draw = function(s)
    if follow then s.x, s.y = follow.x, follow.y end
    local t = s.t
    local fadeIn = U.smooth(t / 0.35)
    local fadeOut = 1
    local sc = R * (0.55 + 0.45 * U.ease.outBack(math.min(1, t / (tc * 0.75))))
    local rot = t * 0.4
    if t > tc then
      local k = (t - tc) / hold
      fadeOut = (1 - k) ^ 1.5
      sc = sc * (1 + 0.55 * U.ease.outCubic(k))
    end
    local a = fadeIn * fadeOut
    local k = math.min(1, t / tc)
    lg.setBlendMode("add")
    lg.push()
    lg.translate(s.x, s.y)
    lg.scale(1, 0.64)
    -- soft ground glow
    lg.setColor(c1[1], c1[2], c1[3], 0.25 * a * (0.5 + k))
    A.drawC("glow", 0, 0, 0, sc * 2.6 / 128, sc * 2.6 / 128)
    -- outer ring (a) clockwise, geometry (b) counter-clockwise, sigil (c) pulsing
    lg.setColor(c1[1], c1[2], c1[3], 0.85 * a)
    A.drawC("ug." .. id .. ".a", 0, 0, rot, sc * 2 / 384, sc * 2 / 384)
    lg.setColor(c2[1], c2[2], c2[3], 0.8 * a * (0.3 + 0.7 * k))
    A.drawC("ug." .. id .. ".b", 0, 0, -rot * 1.7, sc * 1.55 / 320, sc * 1.55 / 320)
    local pulse = 1 + 0.08 * math.sin(t * 9)
    lg.setColor(1, 1, 1, 0.95 * a * U.smooth(k * 1.4))
    A.drawC("ug." .. id .. ".c", 0, 0, 0, sc * 0.9 / 192 * pulse, sc * 0.9 / 192 * pulse)
    -- runes light up in sequence around the glyph track
    for i = 0, N - 1 do
      local lightAt = (i / N) * tc * 0.85 + 0.15
      local lit = U.clamp((t - lightAt) / 0.18, 0, 1)
      local ang = rot + i / N * math.pi * 2
      local rx, ry = math.cos(ang) * sc * 0.70, math.sin(ang) * sc * 0.70
      local flash = lit > 0 and lit < 1 and 1 or 0
      lg.setColor(c2[1], c2[2], c2[3], (0.15 + 0.85 * lit) * a)
      local cs = sc / 420 * (1 + flash * 0.9)
      A.drawC(string.format("rune_%02d", (seed + i * 5) % 24), rx, ry, ang + math.pi / 2, cs, cs)
      if lit > 0 then
        lg.setColor(c1[1], c1[2], c1[3], 0.5 * lit * a)
        A.drawC("glow", rx, ry, 0, sc / 900, sc / 900)
      end
    end
    lg.pop()
    -- vertical light pillar growing toward release
    if k > 0.2 then
      lg.setColor(c2[1], c2[2], c2[3], 0.35 * a * (k - 0.2))
      A.draw("beam", s.x - 20 - 40 * k, s.y, -math.pi / 2, 4.5, 2.2 * k + 0.3)
      A.draw("beam", s.x + 20 + 40 * k, s.y, -math.pi / 2, 4.5, 2.2 * k + 0.3)
    end
    lg.setBlendMode("alpha")
    lg.setColor(1, 1, 1, 1)
  end, update = function(s, dt)
    if follow then s.x, s.y = follow.x, follow.y end
    if s.t < tc then
      -- energy converging toward the circle centre
      for _ = 1, 2 do
        local a = math.random() * 6.28
        local d = R * U.rand(0.9, 1.3)
        local px, py = s.x + math.cos(a) * d, s.y + math.sin(a) * d * 0.64
        FX.emit({x = px, y = py, vx = (s.x - px) * 2.4, vy = (s.y - 20 - py) * 2.4, life = 0.42, s0 = 20, s1 = 3, r = c1[1], g = c1[2], b = c1[3], a0 = 0.9, spr = "glow_s"})
      end
      if math.random() < 0.3 then
        local a = math.random() * 6.28
        FX.emit({x = s.x + math.cos(a) * R * 0.7, y = s.y + math.sin(a) * R * 0.45, vy = -120, life = 0.7, s0 = 12, s1 = 2, r = c2[1], g = c2[2], b = c2[3], a0 = 0.9, spr = "spark"})
      end
    end
  end})
  return circ
end

local function lvl(id) return save.data.ultLevel[id] or 1 end
local function baseDmg(p, id) return (22 + p.weapon.dmg * 2.0 + p.run.depth * 1.2) * (1 + 0.15 * (lvl(id) - 1)) end

local function burstFx(x, y, c1, c2, R)
  FX.flash(c2, 0.55, 2.2)
  FX.ring(x, y, 10, R, 0.55, c1, true)
  FX.ring(x, y, 10, R * 0.7, 0.4, c2)
  FX.burst(x, y, 40, {color = c1, s0 = 36, s1 = 4, smin = 120, smax = R * 1.4, lmin = 0.4, lmax = 0.9, spr = "glow"})
  FX.burst(x, y, 16, {color = c2, s0 = 40, s1 = 5, smin = 60, smax = 400, lmin = 0.3, lmax = 0.7, spr = "star8"})
end

local function enemiesAll(w) local l = {} for _, e in ipairs(w.enemies) do if not e.dead and not e.spawning then l[#l + 1] = e end end return l end

-- each release(ctx): ctx = {p, w, id, base, c1, c2, x, y, aim, power}
local R = {}

R.cataclysm = {R = 330, tc = 1.25, release = function(c)
  local p, w = c.p, c.w
  burstFx(c.x, c.y, c.c1, c.c2, 380)
  FX.shake(14, 0.7) FX.slowmo(0.3, 0.35)
  for i = 1, 3 do
    after((i - 1) * 0.16, function()
      FX.ring(c.x, c.y, 20, 380 + i * 40, 0.45, i % 2 == 0 and c.c1 or c.c2, true)
      Skills.hitAll(p, w:enemiesInCircle(c.x, c.y, 340 + i * 20), {dmg = c.base * (i == 1 and 2.4 or 1.1) * c.power, kind = "ult", element = "arcane", kb = 700, hs = 0.06, shake = 5, stagger = 200, noProc = i > 1, noGain = true, ultId = c.id}, c.x, c.y)
    end)
  end
end}

R.judgment = {R = 300, tc = 1.2, release = function(c)
  local p, w = c.p, c.w
  FX.flash(c.c2, 0.35, 2) FX.shake(5, 0.3)
  local n = 16
  for i = 1, n do
    after(i * 0.09, function()
      local es = enemiesAll(w)
      local tx, ty
      if #es > 0 then local e = es[(i - 1) % #es + 1] tx, ty = e.x + U.rand(-20, 20), e.y + U.rand(-10, 10) else tx, ty = w:randomFree(nil, nil, 0, 20) end
      AU.sfxv("special_throw", 0.4, 0.2)
      FX.add({life = 0.4, layer = "top", draw = function(s)
        local k = math.min(1, s.t / 0.22)
        lg.setBlendMode("add") lg.setColor(c.c1[1], c.c1[2], c.c1[3], 0.5 * (1 - k * 0.5)) A.drawC("glow", tx, ty - (1 - k) * 420, 0, 1.2, 1.2) lg.setBlendMode("alpha")
        lg.setColor(1, 1, 1, 1 - math.max(0, (s.t - 0.25) / 0.15))
        A.draw("sky_sword", tx, ty - (1 - U.ease.inQuad(k)) * 420, 0, 0.9, 0.9)
      end})
      after(0.22, function()
        FX.ring(tx, ty, 6, 80, 0.3, c.c1, true) FX.burst(tx, ty, 8, {color = c.c2, s0 = 20, s1 = 3, smin = 60, smax = 240}) FX.shake(3, 0.1)
        AU.sfxv("hit_heavy", 0.5, 0.2)
        Skills.hitAll(p, w:enemiesInCircle(tx, ty, 76), {dmg = c.base * 1.5 * c.power, kind = "ult", element = "celestial", kb = 260, hs = 0.03, shake = 2, noGain = true, noProc = true, ultId = c.id}, tx, ty)
      end)
    end)
  end
end}

R.singularity = {R = 280, tc = 1.2, release = function(c)
  local p, w = c.p, c.w
  -- vortex at centroid of enemies (or ahead of player)
  local es = enemiesAll(w)
  local vx, vy = c.x + math.cos(c.aim) * 180, c.y + math.sin(c.aim) * 180
  if #es > 0 then local sx, sy = 0, 0 for _, e in ipairs(es) do sx, sy = sx + e.x, sy + e.y end vx, vy = sx / #es, sy / #es end
  if w:blocked(vx, vy, 10) then vx, vy = c.x, c.y end
  local life = 2.2
  FX.flash(c.c1, 0.3, 2)
  FX.add({life = life, layer = "top", draw = function(s)
    local k = s.t / life
    local r = 30 + 160 * (1 - k) ^ 0.5
    lg.setBlendMode("add")
    lg.setColor(c.c1[1], c.c1[2], c.c1[3], 0.5 * (0.4 + k))
    A.drawC("ring", vx, vy, s.t * 6, r * 2 / 256, r * 2 / 256 * 0.8)
    A.drawC("ring", vx, vy, -s.t * 9, r * 1.4 / 256, r * 1.4 / 256 * 0.8)
    lg.setColor(1, 0.8, 1, 0.9) A.drawC("glow", vx, vy, 0, 0.5 + k * 0.6, 0.5 + k * 0.6)
    lg.setBlendMode("alpha")
    lg.setColor(0, 0, 0, 0.9) lg.circle("fill", vx, vy, 14 + k * 24)
  end, update = function(s)
    local a = math.random() * 6.28
    local d = U.rand(120, 260)
    FX.emit({x = vx + math.cos(a) * d, y = vy + math.sin(a) * d, vx = -math.cos(a) * d * 2.2, vy = -math.sin(a) * d * 2.2, life = 0.45, s0 = 14, s1 = 2, r = 0.8, g = 0.4, b = 1, a0 = 0.8})
  end})
  AU.sfx("special_pull", 1)
  w:addZone({team = "player", shape = "circle", x = vx, y = vy, r = 520, delay = 0, life = life, pull = 1500, invisible = true, info = {dmg = 0, kind = "ult"}})
  after(life, function()
    burstFx(vx, vy, c.c1, c.c2, 300) FX.shake(16, 0.7) FX.slowmo(0.3, 0.4) AU.sfx("ult_release_singularity", 1)
    Skills.hitAll(p, w:enemiesInCircle(vx, vy, 270), {dmg = c.base * 4.2 * c.power, kind = "ult", element = "shadow", kb = 300, hs = 0.08, shake = 6, stagger = 250, noGain = true, ultId = c.id}, vx, vy)
  end)
end}

R.inferno = {R = 300, tc = 1.2, release = function(c)
  local p, w = c.p, c.w
  burstFx(c.x, c.y, c.c1, c.c2, 320) FX.shake(10, 0.5)
  w:addZone({team = "player", shape = "circle", x = c.x, y = c.y, r = 290, delay = 0, life = 4.5, tick = 0.4, color = c.c1, persistent = true,
    info = {dmg = c.base * 0.55 * c.power, kind = "ult", element = "fire", kb = 30, hs = 0, shake = 0, noGain = true, noProc = true, ultId = c.id},
    onHitEnemy = function(z, e) e:addStatus("burn", 3, 8 + p.run.depth) end,
    update = function(z, dt)
      if math.random() < 0.8 then
        local a, d = math.random() * 6.28, math.sqrt(math.random()) * 280
        FX.emit({x = z.x + math.cos(a) * d, y = z.y + math.sin(a) * d * 0.7, vy = -U.rand(60, 160), life = U.rand(0.4, 0.8), s0 = 26, s1 = 4, r = 1, g = U.rand(0.3, 0.7), b = 0.1, a0 = 0.8, spr = "flame"})
      end
    end})
  Skills.hitAll(p, w:enemiesInCircle(c.x, c.y, 290), {dmg = c.base * 1.6 * c.power, kind = "ult", element = "fire", kb = 300, hs = 0.05, shake = 4, noGain = true, ultId = c.id}, c.x, c.y)
end}

R.frost = {R = 310, tc = 1.2, release = function(c)
  local p, w = c.p, c.w
  FX.flash(c.c2, 0.4, 2)
  local list = w:enemiesInCircle(c.x, c.y, 380)
  for _, e in ipairs(list) do e:addStatus("freeze", 1.6, 1) FX.burst(e.x, e.y - 10, 8, {color = {0.7, 0.95, 1}, spr = "shard", s0 = 22, s1 = 8, smin = 20, smax = 100, add = false}) end
  AU.sfx("freeze", 1)
  FX.ring(c.x, c.y, 20, 380, 0.5, c.c1, true)
  after(1.5, function()
    AU.sfx("ult_release_frost", 1) FX.shake(10, 0.5) FX.slowmo(0.4, 0.3)
    burstFx(c.x, c.y, c.c1, c.c2, 400)
    for _, e in ipairs(list) do
      if not e.dead then
        FX.burst(e.x, e.y - 10, 14, {color = {0.8, 1, 1}, spr = "shard", s0 = 26, s1 = 6, smin = 120, smax = 380, add = false, gy = 300})
      end
    end
    Skills.hitAll(p, list, {dmg = c.base * 4.0 * c.power, kind = "ult", element = "ice", kb = 400, hs = 0.08, shake = 5, stagger = 200, noGain = true, ultId = c.id}, c.x, c.y)
  end)
end}

R.spear = {R = 260, tc = 1.1, release = function(c)
  local p, w = c.p, c.w
  local ang = c.aim
  local len = 1000
  local x2, y2 = c.x + math.cos(ang) * len, c.y + math.sin(ang) * len
  FX.flash(c.c2, 0.45, 2) FX.shake(13, 0.6)
  FX.add({life = 0.7, layer = "top", draw = function(s)
    local k = U.ease.outCubic(math.min(1, s.t / 0.2))
    local fade = 1 - U.smooth((s.t - 0.35) / 0.35)
    lg.setBlendMode("add") lg.setColor(c.c1[1], c.c1[2], c.c1[3], 0.5 * fade)
    A.draw("beam", c.x, c.y - 14, ang, len / 256 * k, 3.2 * fade)
    lg.setBlendMode("alpha") lg.setColor(1, 1, 1, fade)
    A.draw("giant_spear", c.x - math.cos(ang) * 400 + math.cos(ang) * (len + 400) * k, c.y - 14 + math.sin(ang) * (len + 400) * k - math.sin(ang) * 400, ang, 1.6, 1.6, 420, 35)
  end})
  Skills.hitAll(p, w:enemiesInLine(c.x, c.y, x2, y2, 150), {dmg = c.base * 5.5 * c.power, kind = "ult", element = "celestial", kb = 700, hs = 0.12, shake = 8, stagger = 300, noGain = true, ultId = c.id, ang = ang}, c.x, c.y)
  for i = 1, 12 do after(i * 0.02, function() local d = i / 12 * len FX.ring(c.x + math.cos(ang) * d, c.y + math.sin(ang) * d, 6, 90, 0.3, c.c1) end) end
end}

R.bloodmoon = {R = 300, tc = 1.2, release = function(c)
  local p, w = c.p, c.w
  burstFx(c.x, c.y, c.c1, c.c2, 320) FX.shake(8, 0.4)
  local healed = 0
  w:addZone({team = "player", shape = "circle", x = c.x, y = c.y, r = 310, delay = 0, life = 5, tick = 0.5, color = c.c1, persistent = true,
    info = {dmg = c.base * 0.65 * c.power, kind = "ult", element = "blood", kb = 0, hs = 0, shake = 0, noGain = true, noProc = true, ultId = c.id},
    onHitEnemy = function(z, e)
      if healed < p.maxhp * 0.6 then p:heal(p.maxhp * 0.012) healed = healed + p.maxhp * 0.012 end
      FX.emit({x = e.x, y = e.y - 10, vx = (p.x - e.x) * 2, vy = (p.y - 30 - e.y) * 2, life = 0.5, s0 = 14, s1 = 3, r = 1, g = 0.1, b = 0.2, a0 = 0.9})
    end,
    update = function(z, dt)
      lg.setBlendMode("alpha")
      if math.random() < 0.6 then
        local a, d = math.random() * 6.28, math.sqrt(math.random()) * 300
        FX.emit({x = z.x + math.cos(a) * d, y = z.y + math.sin(a) * d * 0.7, vy = -U.rand(30, 100), life = U.rand(0.5, 1), s0 = 12, s1 = 3, r = 0.9, g = 0.1, b = 0.2, a0 = 0.7, spr = "drop", add = false})
      end
    end,
    draw = function(z)
      local k = (z.t - z.delay) / z.life
      lg.setBlendMode("add")
      lg.setColor(c.c1[1], c.c1[2], c.c1[3], 0.22 + 0.08 * math.sin(z.t * 4))
      lg.push() lg.translate(z.x, z.y) lg.scale(1, 0.7) lg.circle("fill", 0, 0, 305, 48) lg.pop()
      lg.setBlendMode("alpha")
      -- the blood moon itself
      lg.setColor(0.9, 0.1, 0.2, 0.7 * (1 - k * 0.5)) lg.circle("fill", z.x, z.y - 300, 60) lg.setColor(0.4, 0, 0.1, 0.5) lg.circle("fill", z.x + 18, z.y - 306, 54)
    end})
end}

R.storm = {R = 280, tc = 1.1, release = function(c)
  local p, w = c.p, c.w
  FX.flash(c.c2, 0.4, 2.2) FX.shake(8, 0.5)
  local E = require("src.game.effects")
  for i = 1, 14 do
    after(i * 0.1, function()
      local es = enemiesAll(w)
      if #es == 0 then return end
      local e = es[(i - 1) % #es + 1]
      FX.lightning(e.x + U.rand(-40, 40), e.y - 420, e.x, e.y - 12, c.c2, 0.28, 7)
      FX.ring(e.x, e.y, 6, 70, 0.3, c.c1)
      AU.sfxv("shock", 0.8, 0.2) FX.shake(3, 0.1)
      Combat.hit(w, e, {dmg = c.base * 1.5 * c.power, kind = "ult", element = "lightning", kb = 120, hs = 0.03, shake = 2, noGain = true, noProc = true, noCrit = true, ultId = c.id})
      e:addStatus("shock", 0.4, 1)
      E.chain(p, e, 3, c.base * 0.7 * c.power)
    end)
  end
end}

R.legion = {R = 280, tc = 1.2, release = function(c)
  local p, w = c.p, c.w
  burstFx(c.x, c.y, c.c1, c.c2, 260)
  for i = 1, 6 do
    local a = i / 6 * 6.28
    Ally.phantom(w, c.x + math.cos(a) * 70, c.y + math.sin(a) * 70, p, 8, c.power * (1 + 0.15 * (lvl(c.id) - 1)))
  end
end}

R.fracture = {R = 280, tc = 1.1, release = function(c)
  local p, w = c.p, c.w
  FX.flash({1, 1, 1}, 0.7, 1.4) FX.shake(6, 0.3)
  local dur = 4.5 + 0.5 * lvl(c.id)
  w.timeStop = math.max(w.timeStop or 0, dur)
  p.status_.haste = dur
  for _, e in ipairs(w.enemies) do e.dmgTaken = 1.3 end
  after(dur, function() for _, e in ipairs(w.enemies) do e.dmgTaken = nil end end)
  FX.add({life = dur, layer = "top", draw = function(s)
    lg.setBlendMode("add") lg.setColor(c.c1[1], c.c1[2], c.c1[3], 0.12)
    lg.rectangle("fill", 0, 0, 1280, 720)
    lg.setBlendMode("alpha")
  end})
  FX.ring(c.x, c.y, 10, 600, 0.6, c.c2, true)
  AU.sfx("freeze", 0.8)
end}

R.worldbreaker = {R = 340, tc = 1.2, release = function(c)
  local p, w = c.p, c.w
  burstFx(c.x, c.y, c.c1, c.c2, 520) FX.shake(20, 0.9) FX.slowmo(0.25, 0.45)
  for i = 1, 4 do
    after((i - 1) * 0.14, function()
      FX.ring(c.x, c.y, 20, 300 + i * 120, 0.55, i % 2 == 0 and c.c1 or c.c2, true)
      local r = 140 + i * 100
      local inner = 40 + (i - 1) * 100
      local list = {}
      for _, e in ipairs(w.enemies) do
        if not e.dead and not e.spawning then local d = U.dist(c.x, c.y, e.x, e.y) if d <= r + e.r and d >= inner - e.r then list[#list + 1] = e end end
      end
      Skills.hitAll(p, list, {dmg = c.base * 2.6 * c.power, kind = "ult", element = "nature", kb = 1000, hs = 0.08, shake = 6, stagger = 400, noGain = true, ultId = c.id}, c.x, c.y)
      for k = 1, 8 do
        local a = U.rand(0, 6.28)
        FX.burst(c.x + math.cos(a) * r * 0.9, c.y + math.sin(a) * r * 0.9, 4, {color = {0.7, 0.6, 0.5}, s0 = 40, s1 = 6, add = false, spr = "smoke", gy = -40, lmin = 0.5, lmax = 1})
      end
    end)
  end
end}

R.eclipse = {R = 300, tc = 1.2, release = function(c)
  local p, w = c.p, c.w
  burstFx(c.x, c.y, c.c1, c.c2, 340) FX.shake(8, 0.4)
  FX.darken(0.4)
  after(6.5, function() FX.darken(0) end)
  w:addZone({team = "player", shape = "circle", x = c.x, y = c.y, r = 320, delay = 0, life = 6.5, tick = 0.4, color = c.c1, persistent = true,
    info = {dmg = c.base * 0.55 * c.power, kind = "ult", element = "shadow", kb = 0, hs = 0, shake = 0, noGain = true, noProc = true, ultId = c.id},
    onHitEnemy = function(z, e) e:addStatus("slow", 0.6, 0.5) end,
    update = function(z, dt)
      if math.random() < 0.5 then local a, d = math.random() * 6.28, math.sqrt(math.random()) * 310 FX.emit({x = z.x + math.cos(a) * d, y = z.y + math.sin(a) * d * 0.7, vy = -40, life = 0.8, s0 = 16, s1 = 3, r = 0.6, g = 0.2, b = 0.9, a0 = 0.6}) end
    end,
    draw = function(z)
      local k = (z.t - z.delay) / z.life
      lg.setColor(0.05, 0, 0.12, 0.55 * (1 - k * k))
      lg.push() lg.translate(z.x, z.y) lg.scale(1, 0.7) lg.circle("fill", 0, 0, 320, 48) lg.pop()
      lg.setBlendMode("add") lg.setColor(c.c1[1], c.c1[2], c.c1[3], 0.7 * (1 - k))
      A.drawC("ug.eclipse.c", z.x, z.y - 190, 0, 1.6, 1.6)
      lg.push() lg.translate(z.x, z.y) lg.scale(1, 0.7) lg.setLineWidth(3) lg.circle("line", 0, 0, 320, 48) lg.pop() lg.setLineWidth(1)
      lg.setBlendMode("alpha")
    end})
end}

-- ---------- casting ----------
function Ult.cast(p, id, echo)
  local def = Data.def[id]
  local rdef = R[id]
  local w = p.world
  local power = echo and 0.6 or 1
  local tc = rdef.tc
  local x, y = p.x, p.y
  p.state = "ult"
  p.ultPose = def.cast
  p.ultT = 0
  p.ultDur = tc + 0.55
  p.ultInv = tc + 0.9
  p.aim = p:computeAim()
  p.face = math.cos(p.aim) >= 0 and 1 or -1
  w.timeStop = math.max(w.timeStop or 0, tc + 0.1)
  if not echo then
    AU.sfx("ult_charge_" .. id, 1)
    FX.darken(0.5)
    FX.number(p.x, p.y - 90, def.name:upper(), def.c1, true)
  end
  Ult.runeCircle(x, y, id, def.c1, def.c2, rdef.R, tc, 0.9, 14, id == "bloodmoon" and nil or nil)
  local ctx = {p = p, w = w, id = id, base = baseDmg(p, id), c1 = def.c1, c2 = def.c2, x = x, y = y, aim = p.aim, power = power}
  for i = 1, 5 do after(tc * i / 6, function() AU.sfxv("rune_tick", 0.5, 0.1) end) end
  after(tc, function()
    if p.dead then return end
    FX.darken(0)
    AU.sfx("ult_release_" .. id, 1)
    rdef.release(ctx)
    p:fire("onUlt", {id = id})
  end)
  after(tc + 0.55, function()
    if p.state == "ult" then p.state = "idle" end
    local st = p.st
    if not echo and (st.f.u_eclipseband or st.f["combo_arcane+celestial"]) then
      local pw = st.f.u_eclipseband and 0.6 or 0.4
      after(0.3, function() if not p.dead then Ult.castEcho(p, id, pw) end end)
    end
  end)
  return tc
end

function Ult.castEcho(p, id, power)
  local def, rdef, w = Data.def[id], R[id], p.world
  local ctx = {p = p, w = w, id = id, base = baseDmg(p, id), c1 = def.c1, c2 = def.c2, x = p.x, y = p.y, aim = p.aim, power = power}
  Ult.runeCircle(p.x, p.y, id, def.c1, def.c2, rdef.R * 0.8, 0.5, 0.7, 10)
  after(0.5, function() AU.sfx("ult_release_" .. id, 0.8) rdef.release(ctx) end)
end

Ult.R = R
return Ult
