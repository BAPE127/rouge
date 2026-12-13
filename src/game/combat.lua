-- Damage pipeline, zones (telegraphs/AoE/DoT fields), projectiles, pickups, kills.
local U = require("src.core.util")
local A = require("src.core.assets")
local FX = require("src.core.fx")
local AU = require("src.core.audio")
local lg = love.graphics

local C = {}
local ELEM = {
  fire = {1, 0.5, 0.15}, ice = {0.5, 0.9, 1}, lightning = {1, 0.95, 0.4}, blood = {0.95, 0.15, 0.3}, shadow = {0.7, 0.35, 1},
  arcane = {0.5, 0.55, 1}, celestial = {1, 0.9, 0.5}, nature = {0.5, 0.9, 0.4}, phys = {1, 0.95, 0.85}, poison = {0.5, 0.9, 0.3},
}
C.ELEM = ELEM

-- ============ player -> enemy damage ============
-- info: dmg, kind (melee|proj|spell|ult|special|dot|zone), ang, kb, hs, shake, stagger, armor, critAdd, noCrit, element, noGain, finisher, ultId
function C.hit(world, e, info)
  local p = world.player
  if not p or e.dead or e.invuln or e.spawning then return 0 end
  local st = p.st
  local dmg = info.dmg
  local kind = info.kind or "melee"
  -- shield block
  if e.shield and not info.pierceShield and e.shieldUp then
    local fromAng = U.angle(e.x, e.y, p.x, p.y)
    if math.abs(U.angdiff(e.faceAng or 0, fromAng)) < (e.def.shieldArc or 2.2) / 2 then
      AU.sfxv("hit_block", 0.8)
      FX.sparks(e.x + math.cos(fromAng) * e.r, e.y + math.sin(fromAng) * e.r, {0.8, 0.9, 1}, 6, fromAng)
      e.kx, e.ky = e.kx - math.cos(fromAng) * 40, e.ky - math.sin(fromAng) * 40
      FX.number(e.x, e.y - e.r - 20, "BLOCK", {0.7, 0.8, 1})
      if info.armor and info.armor > 60 then e.shieldBroken = 1.5 FX.shake(4, 0.15) AU.sfx("armor_break", 0.8) end
      p:addUlt(0.4)
      return 0
    end
  end
  -- multipliers
  local mul = 1 + st.dmg
  if (p.momentumT or 0) > 0 then mul = mul * 1.3 end
  if kind == "spell" or info.magic or p.weapon.magic then mul = mul + st.magic * ((kind == "spell" or info.magic) and 1 or 0.5) end
  if kind == "ult" then mul = mul * (1 + st.ultDmg) * (info.ultMul or 1) end
  if kind == "special" or kind == "melee" or kind == "proj" then mul = mul * (info.mulBonus or 1) end
  local ctx = {dmg = dmg * mul, target = e, info = info, crit = false, kind = kind}
  -- crit
  local cc = st.crit + (info.critAdd or 0) + (p.weapon.critBonus or 0)
  local force = p.nextCrit
  if not info.noCrit and kind ~= "dot" and (force or math.random() < cc) then
    ctx.crit = true
    p.nextCrit = nil
    ctx.dmg = ctx.dmg * (1.5 + st.critdmg)
  end
  p:fire("modDamage", ctx)
  dmg = ctx.dmg
  -- armor
  if (e.armor or 0) > 0 then
    if info.armor then
      e.armor = math.max(0, e.armor - info.armor)
      if e.armor == 0 and not e.armorBroke then e.armorBroke = true FX.number(e.x, e.y - e.r - 26, "ARMOR BREAK", {1, 0.8, 0.3}) AU.sfx("armor_break", 0.9) FX.shake(5, 0.2) end
      p:fire("onArmorBreak", {target = e})
    end
    dmg = dmg * (1 - (e.armor / (e.armor + 140)))
  end
  if e.dmgTaken then dmg = dmg * e.dmgTaken end
  if e.boss or e.elite then if st.f.bossBane then dmg = dmg * 1.25 end end
  dmg = math.max(1, dmg)
  ctx.final = dmg
  -- apply
  local was = e.hp
  e.hp = e.hp - dmg
  e.hitFlash = 0.12
  e.lastHit = world.t
  if e.onDamaged then e:onDamaged(dmg, info) end
  -- feedback
  local ec = ELEM[info.element or "phys"] or ELEM.phys
  local hx, hy = e.x, e.y - e.r * 0.6
  local ang = info.ang or U.angle(p.x, p.y, e.x, e.y)
  local big = ctx.crit or dmg > 60
  if ctx.crit then
    AU.sfxv("hit_crit", 0.9) FX.number(hx, hy - 10, tostring(math.floor(dmg)) .. "!", {1, 0.85, 0.2}, true)
    FX.sparks(hx, hy, {1, 0.9, 0.3}, 9, ang) FX.burst(hx, hy, 4, {color = {1, 1, 1}, s0 = 40, s1 = 4, spr = "star8", lmin = 0.15, lmax = 0.25, smin = 0, smax = 30})
  else
    AU.sfxv(dmg > 45 and "hit_heavy" or "hit_light", 0.8)
    FX.number(hx, hy - 10, tostring(math.floor(dmg)), kind == "ult" and {0.9, 0.7, 1} or {1, 1, 1}, dmg > 60)
    FX.sparks(hx, hy, ec, 4 + math.min(6, math.floor(dmg / 20)), ang)
  end
  if e.bloodColor then FX.burst(hx, hy, 3, {color = e.bloodColor, spr = "drop", s0 = 12, s1 = 5, smin = 60, smax = 200, gy = 400, drag = 1, add = false, angle = ang, spread = 1.5}) end
  -- impact hit-stop / shake
  local hs = info.hs or 0.03
  if ctx.crit then hs = hs + 0.025 end
  if kind ~= "dot" then
    FX.hitstopFor(hs)
    FX.shake((info.shake or 2) + (ctx.crit and 1.5 or 0), 0.12 + (info.shake or 2) * 0.01)
  end
  -- knockback & stagger
  local kb = (info.kb or 0)
  if kb ~= 0 and not e.noKnock then
    local m = e.mass or 1
    e.kx = e.kx + math.cos(ang) * kb / m * 3.4 e.ky = e.ky + math.sin(ang) * kb / m * 3.4
  end
  local stag = ((info.stagger or 0) + dmg * 0.25) * (1 + (st.stagger or 0))
  if e.poise then
    e.poise = e.poise - stag
    if e.poise <= 0 and not e.staggered then e:stagger(1.2) FX.number(e.x, e.y - e.r - 26, "STAGGER", {1, 0.9, 0.5}) end
  elseif not e.superArmor and kind ~= "dot" and not e.boss then
    e:flinch(0.28 + (info.stagger or 0) * 0.004)
  end
  -- gains
  if kind ~= "dot" then
    if not info.noGain then p:addUlt((ctx.crit and 2.2 or 1.2) * (info.gain or 1)) end
    local ls = st.lifesteal
    if ls > 0 and kind ~= "ult" then p:heal(dmg * ls, true) end
    if not info.noProc then
      p.hitCount = (p.hitCount or 0) + 1
      p:fire("onHit", ctx)
      if ctx.crit then p:fire("onCrit", ctx) end
    end
  end
  if e.hp <= 0 then
    ctx.killed = true
    C.kill(world, e, info)
  end
  return dmg
end

-- damage without full pipeline (burn/bleed etc.)
function C.dot(world, e, dmg, element)
  if e.dead then return end
  local p = world.player
  e.hp = e.hp - dmg
  e.hitFlash = math.max(e.hitFlash or 0, 0.05)
  local c = ELEM[element or "fire"]
  FX.number(e.x + U.rand(-10, 10), e.y - e.r - 8, tostring(math.max(1, math.floor(dmg))), c)
  if e.hp <= 0 then C.kill(world, e, {kind = "dot"}) end
end

function C.kill(world, e, info)
  if e.dead then return end
  e.dead = true
  e.deadT = 0
  local p = world.player
  AU.sfxv("kill", 0.7)
  FX.burst(e.x, e.y - e.r * 0.5, 10, {color = e.bloodColor or {1, 0.9, 0.7}, s0 = 22, s1 = 3, smin = 60, smax = 240, lmin = 0.3, lmax = 0.6})
  FX.ring(e.x, e.y, 10, e.r * 3, 0.3, {1, 1, 1})
  if e.boss then FX.slowmo(0.25, 1.2) FX.shake(12, 0.8) FX.flash({1, 1, 1}, 0.6, 1.5) end
  if p then
    p.run.kills = p.run.kills + 1
    p:addUlt((e.boss and 30 or (e.elite and 8 or 3.5)) + (p.cls.killUlt or 0), true)
    p:fire("onKill", {target = e, info = info})
    local save = require("src.core.save")
    save.data.stats.kills = save.data.stats.kills + 1
  end
  if e.onDeath then e:onDeath(info) end
  -- drops
  local Loot = require("src.game.loot")
  Loot.dropFromEnemy(world, e)
end

-- ============ enemy -> player damage ============
function C.hurtPlayer(world, p, dmg, info)
  info = info or {}
  if p.dead or world.noDamage then return false end
  if p.inv > 0 or p.dodging then
    if p.dodging and not p.perfectDone and info.attack ~= false and p.dodgeT < 0.18 + (p.st.perfectWindow or 0) then
      p.perfectDone = true
      p:perfectDodge(info)
    end
    return false
  end
  if p.ultInv and p.ultInv > 0 then return false end
  local st = p.st
  local d = dmg * (1 - st.def / (st.def + 120))
  if st.f.block and (p.state == "charge" or p.state == "attack") then d = d * 0.6 end
  if st.f.hurtMul then d = d * st.f.hurtMul end
  d = math.max(1, math.floor(d + 0.5))
  local ctx = {dmg = d, info = info}
  p:fire("onHurt", ctx)
  d = ctx.dmg
  p.hp = p.hp - d
  p.inv = 0.7
  p.hurtT = 0.28
  p.lastHurt = world.t
  FX.number(p.x, p.y - 50, tostring(d), {1, 0.3, 0.3}, d > 15)
  FX.sparks(p.x, p.y - 24, {1, 0.3, 0.3}, 8)
  FX.shake(5 + math.min(8, d * 0.2), 0.25)
  FX.hitstopFor(0.07)
  FX.flash({1, 0.1, 0.1}, 0.22, 2.5)
  AU.sfx("hurt", 1)
  local ang = info.ang or (info.sx and U.angle(info.sx, info.sy, p.x, p.y)) or 0
  local kb = info.kb or 180
  if not p.st.superArmor then p.kx, p.ky = math.cos(ang) * kb * 2.2, math.sin(ang) * kb * 2.2 end
  if info.status then p:status(info.status, info.statusT or 1) end
  if p.hp <= 0 then p:tryDie() end
  return true
end

function C.hazardHit(world, p)
  local reg = world.region
  local mul = (world.run and world.run.dmgMul or 1)
  -- each region's hazard has its own flavour
  local dmg, el = 7, "fire"
  if reg == "frozen" then p:status("chill", 1.5) el = "ice"                       -- frost: slows you
  elseif reg == "grove" then p:status("chill", 1.0) dmg = 6 el = "nature"          -- thorns: tangle (slow)
  elseif reg == "cathedral" then dmg = 10 FX.ring(p.x, p.y, 8, 70, 0.3, {1, 0.9, 0.5}, true) el = "light"  -- smiting glyph: bigger hit
  elseif reg == "ashen" then dmg = 9 FX.burst(p.x, p.y - 10, 8, {color = {1, 0.5, 0.1}, s0 = 16, s1 = 3, gy = -80})  -- lava: burns hot
  elseif reg == "abyss" then p.ultMeter = math.max(0, p.ultMeter - 10) dmg = 6 el = "shadow" end -- void: drains ultimate energy
  C.hurtPlayer(world, p, dmg * mul, {attack = false, kb = 0, element = el})
end

-- ============ projectiles ============
function C.projectileCheck(world, pr)
  local p = world.player
  if pr.team == "enemy" then
    if p and not p.dead then
      local d = U.dist(pr.x, pr.y, p.x, p.y - 14)
      if d < pr.r + p.r then
        local hurt = C.hurtPlayer(world, p, pr.dmg, {sx = pr.x - pr.vx * 0.1, sy = pr.y - pr.vy * 0.1, kb = 120, status = pr.status})
        if hurt or p.dodging then if hurt then pr.dead = true FX.sparks(pr.x, pr.y, pr.color, 6) end end
        if pr.pierce == nil and not hurt and not p.dodging then pr.dead = true end
        if pr.onHit then pr:onHit(p) end
      end
    end
    for i = 1, #world.allies do
      local a = world.allies[i]
      if not a.dead and U.dist(pr.x, pr.y, a.x, a.y) < pr.r + a.r then pr.dead = true a:damaged(pr.dmg) end
    end
  else
    local es = world.enemies
    for i = 1, #es do
      local e = es[i]
      if not e.dead and not e.spawning and not (pr.hitSet and pr.hitSet[e]) then
        if U.dist(pr.x, pr.y, e.x, e.y - e.r * 0.4) < pr.r + e.r then
          pr.hitSet = pr.hitSet or {}
          pr.hitSet[e] = true
          local info = pr.info and U.copy(pr.info) or {dmg = pr.dmg, kind = "proj"}
          info.ang = math.atan2(pr.vy, pr.vx)
          local dealt = C.hit(world, e, info)
          if pr.onHit then pr:onHit(e, dealt) end
          if pr.pierce and pr.pierce > 0 then pr.pierce = pr.pierce - 1 elseif not pr.pierce or pr.pierce <= 0 then pr.dead = true end
          if pr.dead then FX.sparks(pr.x, pr.y, pr.color or {1, 1, 1}, 6) break end
        end
      end
    end
  end
end

function C.drawProjectile(pr)
  local c = pr.color or {1, 1, 1}
  lg.setBlendMode("add")
  local s = (pr.size or 14)
  local ang = math.atan2(pr.vy, pr.vx)
  lg.setColor(c[1], c[2], c[3], 0.9)
  if pr.sprite then
    lg.setColor(1, 1, 1, 1) lg.setBlendMode("alpha")
    A.draw(pr.sprite, pr.x, pr.y, pr.spin and (pr.t * pr.spin) or ang, pr.sc or 1, pr.sc or 1)
    return
  end
  A.drawC("glow", pr.x, pr.y, 0, s * 3.2 / 128 * 2, s * 3.2 / 128 * 2)
  lg.setColor(1, 1, 1, 1)
  A.drawC("glow_s", pr.x, pr.y, 0, s * 1.4 / 48 * 2 * 0.5, s * 1.4 / 48 * 2 * 0.5)
  lg.setBlendMode("alpha")
end

-- ============ zones ============
local function zoneTargets(world, z, fn)
  if z.team == "enemy" then
    local p = world.player
    if p and not p.dead and inZoneP(z, p) then fn(p, true) end
    for i = 1, #world.allies do local a = world.allies[i] if not a.dead and inZoneP(z, a) then fn(a, false) end end
  else
    local es = world.enemies
    for i = 1, #es do local e = es[i] if not e.dead and not e.spawning and inZoneP(z, e) then fn(e, false) end end
  end
end
function inZoneP(z, e) return require("src.game.world").inZone(z, e.x, e.y, e.r or 12) end

function C.updateZone(world, z, dt)
  z.t = z.t + dt
  if z.follow then local f = z.follow if f.dead then z.dead = true return end z.x, z.y = f.x, f.y end
  if z.update then z:update(dt) end
  if z.t < z.delay then return end
  if not z.fired then
    z.fired = true
    if z.sfx then AU.sfx(z.sfx, 0.9) end
    if z.onFire then z:onFire() end
  end
  local active = z.t - z.delay
  local function apply(tgt, isPlayer)
    if z.team == "enemy" then
      if isPlayer then
        C.hurtPlayer(world, tgt, z.dmg, {sx = z.x, sy = z.y, kb = z.kb or 200, status = z.status, ang = z.kbFromCenter ~= false and U.angle(z.x, z.y, tgt.x, tgt.y) or nil, element = z.element})
      else tgt:damaged(z.dmg) end
    else
      local info = U.copy(z.info or {dmg = z.dmg, kind = "zone"})
      info.ang = info.ang or U.angle(z.x, z.y, tgt.x, tgt.y)
      if z.pull then
        local a = U.angle(tgt.x, tgt.y, z.x, z.y)
        tgt.kx = tgt.kx + math.cos(a) * z.pull tgt.ky = tgt.ky + math.sin(a) * z.pull
      end
      C.hit(world, tgt, info)
      if z.onHitEnemy then z:onHitEnemy(tgt) end
    end
  end
  if z.tick then
    z.tickT = z.tickT - dt
    if z.tickT <= 0 then
      z.tickT = z.tick
      zoneTargets(world, z, apply)
    end
  elseif z.pull and z.team == "player" then
    -- pull field (no damage) applies each frame
    local es = world.enemies
    for i = 1, #es do
      local e = es[i]
      if not e.dead and not e.spawning and not e.boss and U.dist(e.x, e.y, z.x, z.y) < z.r then
        local a = U.angle(e.x, e.y, z.x, z.y)
        local d = U.dist(e.x, e.y, z.x, z.y)
        local f = z.pull * dt * (0.4 + 0.6 * math.min(1, d / z.r))
        e.kx = e.kx + math.cos(a) * f e.ky = e.ky + math.sin(a) * f
      end
    end
  else
    if not z.burstDone then
      z.burstDone = true
      zoneTargets(world, z, function(t, isP) if not z.hitSet[t] then z.hitSet[t] = true apply(t, isP) end end)
    end
  end
  if active >= z.life then z.dead = true if z.onEnd then z:onEnd() end end
end

function C.drawZone(world, z)
  if z.invisible then return end
  local c = z.color or {1, 0.2, 0.2}
  local enemy = z.team == "enemy"
  if z.t < z.delay and (enemy or z.showTelegraph) then
    local k = z.t / z.delay
    local a = 0.18 + 0.22 * math.abs(math.sin(z.t * 14))
    lg.setColor(c[1], c[2], c[3], a)
    local s = z.shape
    if s == "circle" then
      lg.circle("fill", z.x, z.y, z.r * k, 40)
      lg.setColor(c[1], c[2], c[3], 0.8) lg.setLineWidth(3) lg.circle("line", z.x, z.y, z.r, 40)
    elseif s == "cone" then
      lg.arc("fill", "pie", z.x, z.y, z.range * k, z.ang - z.arc / 2, z.ang + z.arc / 2, 24)
      lg.setColor(c[1], c[2], c[3], 0.8) lg.setLineWidth(3) lg.arc("line", "pie", z.x, z.y, z.range, z.ang - z.arc / 2, z.ang + z.arc / 2, 24)
    elseif s == "line" then
      local ang = U.angle(z.x, z.y, z.x2, z.y2)
      local len = U.dist(z.x, z.y, z.x2, z.y2)
      lg.push() lg.translate(z.x, z.y) lg.rotate(ang)
      lg.rectangle("fill", 0, -z.w / 2 * k, len, z.w * k)
      lg.setColor(c[1], c[2], c[3], 0.8) lg.setLineWidth(3) lg.rectangle("line", 0, -z.w / 2, len, z.w)
      lg.pop()
    elseif s == "ring" then
      lg.setLineWidth(z.width) lg.setColor(c[1], c[2], c[3], a + 0.2) lg.circle("line", z.x, z.y, z.r - z.width / 2, 48)
    end
    lg.setLineWidth(1)
  elseif z.draw then
    z:draw()
  elseif z.t >= z.delay and z.persistent then
    local k = (z.t - z.delay) / z.life
    lg.setBlendMode("add")
    lg.setColor(c[1], c[2], c[3], 0.15 + 0.1 * math.sin(z.t * 6))
    if z.shape == "circle" then lg.circle("fill", z.x, z.y, z.r, 40) end
    lg.setBlendMode("alpha")
  end
  lg.setColor(1, 1, 1, 1)
end

-- ============ pickups ============
local ICON = {coin = "icon.coin", shard = "icon.shard", heart = "icon.heart", potion = "icon.potion", ember = "icon.ember"}
function C.updatePickup(world, pk, dt)
  pk.t = pk.t + dt
  local p = world.player
  pk.x, pk.y = pk.x + pk.vx * dt, pk.y + pk.vy * dt
  local IN = require("src.game.world").INNER
  pk.x, pk.y = U.clamp(pk.x, IN.x0 + 14, IN.x1 - 14), U.clamp(pk.y, IN.y0 + 30, IN.y1 - 10)
  local dmp = math.max(0, 1 - 4 * dt)
  pk.vx, pk.vy = pk.vx * dmp, pk.vy * dmp
  if not p or p.dead then return end
  if pk.t < 0.4 then return end
  local d = U.dist(pk.x, pk.y, p.x, p.y)
  local mr = (p.st.f.magnet and 700 or 70) + (pk.kind == "item" and 20 or 0)
  if pk.noMagnet then mr = 40 end
  if d < mr then
    local a = U.angle(pk.x, pk.y, p.x, p.y)
    local sp = 260 + (mr - d) * 3
    pk.x = pk.x + math.cos(a) * sp * dt pk.y = pk.y + math.sin(a) * sp * dt
  end
  if d < 24 then C.collect(world, p, pk) end
end

function C.collect(world, p, pk)
  if pk.dead then return end
  pk.dead = true
  local run = p.run
  local k = pk.kind
  if k == "coin" then run:addCoins(pk.value or 1) AU.sfxv("coin", 0.6, 0.15)
  elseif k == "shard" then run:addShards(pk.value or 1) AU.sfxv("coin", 0.4, 0.1)
  elseif k == "heart" then p:heal(pk.value or 15) AU.sfx("heal", 0.8)
  elseif k == "potion" then run.potions = run.potions + 1 AU.sfx("coin", 0.8)
  elseif k == "ult" then p:addUlt(pk.value or 25, true) AU.sfx("rune_tick", 0.8)
  elseif k == "item" then run:giveItem(pk.item) 
  elseif k == "rune" then run:addRune(pk.rune)
  elseif k == "orb" then if pk.onPick then pk.onPick() end end
  FX.burst(pk.x, pk.y, 5, {color = pk.color or {1, 1, 0.6}, s0 = 14, s1 = 2})
end

function C.drawPickup(world, pk)
  local bob = math.floor(math.sin(pk.t * 4 + pk.x) * 1.6 + 0.5) * 2     -- whole-pixel bob
  local c = pk.color or {1, 1, 1}
  if pk.kind == "item" then
    local rar = pk.item.rarity
    local R = require("src.data.items").rarity[rar]
    local col = R.color
    lg.setBlendMode("add")
    lg.setColor(col[1], col[2], col[3], 0.35 + 0.25 * math.sin(pk.t * 5))
    A.drawC("pglow", pk.x, pk.y - 14 + bob, 0, 1.2 + R.glow * 0.65, 1.2 + R.glow * 0.65)
    if rar >= 4 then
      lg.setColor(col[1], col[2], col[3], 0.5)
      A.draw("beam_mid", pk.x, pk.y, -math.pi / 2, 0.5 + rar * 0.08, 0.5 + rar * 0.12)
    end
    lg.setBlendMode("alpha")
    lg.setColor(1, 1, 1, 1)
    local Items = require("src.data.items")
    local icon = pk.item.slot == "weapon" and ("icon.w_" .. pk.item.kind) or Items.slotIcon[pk.item.slot]
    A.drawC(icon, pk.x, pk.y - 14 + bob, 0, 0.8, 0.8)
  elseif pk.kind == "rune" then
    lg.setBlendMode("add") lg.setColor(c[1], c[2], c[3], 0.5) A.drawC("pglow", pk.x, pk.y - 14 + bob, 0, 1.3, 1.3) lg.setBlendMode("alpha")
    lg.setColor(1, 1, 1, 1) A.drawC("ricon." .. pk.rune, pk.x, pk.y - 14 + bob, 0, 0.8, 0.8)
  elseif pk.kind == "orb" then
    lg.setBlendMode("add") lg.setColor(c[1], c[2], c[3], 0.6) A.drawC("pglow", pk.x, pk.y - 20 + bob, 0, 1.7, 1.7) lg.setBlendMode("alpha")
    lg.setColor(1, 1, 1, 1) if pk.icon then A.drawC(pk.icon, pk.x, pk.y - 20 + bob, 0, 0.9, 0.9) end
  elseif pk.kind == "ult" then
    lg.setBlendMode("add") lg.setColor(c[1], c[2], c[3], 0.8) A.drawC("pglow", pk.x, pk.y - 10 + bob, 0, 1.1, 1.1) lg.setBlendMode("alpha")
  else
    local ic = ICON[pk.kind]
    lg.setColor(1, 1, 1, 1)
    A.drawC("shadow", pk.x, pk.y + 4, 0, 0.3, 0.3)
    if ic then A.drawC(ic, pk.x, pk.y - 8 + bob, 0, 0.5, 0.5) end
  end
  if (pk.kind == "item" and pk.item.rarity >= 3) or pk.kind == "orb" then      -- orbiting sparkle pixels on rare drops
    local n = pk.kind == "orb" and 3 or pk.item.rarity - 1
    lg.setBlendMode("add")
    for k = 1, n do
      local a = pk.t * 2.2 + k * 6.283 / n
      lg.setColor(1, 1, 0.85, 0.9)
      lg.rectangle("fill", math.floor((pk.x + math.cos(a) * 22) / 2) * 2, math.floor((pk.y - 16 + bob + math.sin(a) * 12) / 2) * 2, 2, 2)
    end
    lg.setBlendMode("alpha")
  end
  lg.setColor(1, 1, 1, 1)
end

-- convenience: immediate explosion hurting enemies (player side) or the player (enemy side)
function C.explode(world, x, y, r, info, team, color, sfx)
  FX.ring(x, y, r * 0.2, r, 0.35, color or {1, 0.6, 0.2}, true)
  FX.burst(x, y, 14, {color = color or {1, 0.6, 0.2}, s0 = 30, s1 = 4, smin = 80, smax = 300, lmin = 0.3, lmax = 0.6})
  FX.shake(6, 0.25)
  AU.sfxv(sfx or "enemy_explode", 0.8)
  return world:addZone({team = team or "player", shape = "circle", x = x, y = y, r = r, delay = 0, life = 0.1, info = info, dmg = info and info.dmg, color = color, invisible = true})
end

return C
