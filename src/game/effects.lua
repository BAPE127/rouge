-- Hook handlers keyed by stat flags (runes, affixes, uniques, sets, boons). p:fire(event, ctx) runs the active ones.
local U = require("src.core.util")
local FX = require("src.core.fx")
local AU = require("src.core.audio")
local Combat = require("src.game.combat")

local E = {H = {}}
local H = E.H
local E_ = Combat.ELEM

-- helpers -------------------------------------------------
local function world(p) return p.world end
local function chain(p, from, n, dmg, element)
  local w = p.world
  local seen = {[from] = true}
  local cur = from
  for _ = 1, n do
    local best, bd = nil, 230
    for _, e in ipairs(w.enemies) do
      if not e.dead and not seen[e] and not e.spawning then
        local d = U.dist(cur.x, cur.y, e.x, e.y)
        if d < bd then best, bd = e, d end
      end
    end
    if not best then break end
    seen[best] = true
    FX.lightning(cur.x, cur.y - 16, best.x, best.y - 16, {1, 0.95, 0.5}, 0.22)
    AU.sfxv("shock", 0.5)
    Combat.hit(w, best, {dmg = dmg, kind = "spell", element = "lightning", hs = 0, shake = 0, noCrit = true, noProc = true, noGain = true, kb = 0})
    best:addStatus("shock", 0.3, 1)
    cur = best
  end
end
E.chain = chain
local function strike(p, x, y, dmg, r)
  local w = p.world
  FX.lightning(x + U.rand(-30, 30), y - 340, x, y, {1, 0.95, 0.5}, 0.25, 6)
  FX.ring(x, y, 8, r or 60, 0.25, {1, 0.95, 0.5})
  FX.shake(3, 0.12) AU.sfxv("shock", 0.8)
  for _, e in ipairs(w:enemiesInCircle(x, y, r or 60)) do
    Combat.hit(w, e, {dmg = dmg, kind = "spell", element = "lightning", hs = 0.01, shake = 0, noCrit = true, noProc = true, noGain = true, kb = 40})
  end
end
E.strike = strike
local function ignite(e, dur, dps) e:addStatus("burn", dur or 3, dps or 6) end
local function burst(p, x, y, r, dmg, element, color)
  Combat.explode(p.world, x, y, r, {dmg = dmg, kind = "spell", element = element, noCrit = true, noProc = true, noGain = true, hs = 0.02, shake = 2, kb = 120}, "player", color or E_[element])
end
E.burst = burst
local function rnd() return math.random() end

-- RUNES ---------------------------------------------------
H.rune_fire = {onHit = function(p, c, rank) if rnd() < 0.1 + 0.1 * rank then ignite(c.target, 3, 4 + 3 * rank) AU.sfx("ignite", 0.4) end end}
H.rune_ice = {onHit = function(p, c, rank)
  c.target:addStatus("slow", 2, 0.2 + 0.1 * rank)
  if rnd() < 0.02 + 0.03 * rank then c.target:addStatus("freeze", 1.2, 1) AU.sfx("freeze", 0.5) end
end}
H.rune_lightning = {onCrit = function(p, c, rank) chain(p, c.target, 1 + rank, c.final * 0.6) end}
H.rune_shadow = {onDodge = function(p, c, rank) burst(p, c.x, c.y, 90, 18 + 14 * rank, "shadow", {0.7, 0.3, 1}) p:fire("onShadow", c) end}
H.rune_nature = {onTick = function(p, dt, rank)
  p.natureT = (p.natureT or 0) + dt
  if p.natureT >= 3 then p.natureT = 0 p:heal(2 * rank) FX.burst(p.x, p.y - 20, 6, {color = {0.5, 0.9, 0.4}, spr = "leaf", s0 = 16, s1 = 6, add = false}) end
end}
-- combos
H["combo_fire+ice"] = {onHit = function(p, c)
  p.steamT = (p.steamT or 0) + 1
  if p.steamT >= 4 and (c.target.status.burn or c.target.status.slow) then
    p.steamT = 0
    burst(p, c.target.x, c.target.y, 90, c.final * 0.6, "ice", {0.9, 0.95, 1})
  end
end}
H["combo_ice+lightning"] = {onHit = function(p, c)
  if c.crit and c.target.status.freeze then
    c.target.status.freeze = nil
    burst(p, c.target.x, c.target.y, 110, c.final * 0.9, "ice", {0.7, 0.95, 1})
    chain(p, c.target, 2, c.final * 0.5)
  end
end}
H["combo_blood+shadow"] = {onShadow = function(p) p:heal(3) end, onDodge = function(p) p:heal(2) end}
H["combo_fire+nature"] = {onTick = function(p, dt)
  p.wildT = (p.wildT or 0) + dt
  if p.wildT > 1 then
    p.wildT = 0
    for _, e in ipairs(p.world.enemies) do
      if not e.dead and e.status.burn then
        for _, o in ipairs(p.world:enemiesInCircle(e.x, e.y, 110)) do if o ~= e and not o.status.burn then o:addStatus("burn", 3, e.status.burn.dps) end end
      end
    end
    p:heal(1)
  end
end}
H["combo_fire+lightning"] = {onTick = function(p, dt)
  p.tfT = (p.tfT or 0) + dt
  if p.tfT > 2 then
    p.tfT = 0
    for _, e in ipairs(p.world.enemies) do if not e.dead and e.status.burn then strike(p, e.x, e.y, 22 + p.run.depth * 2, 70) break end end
  end
end}
H["combo_blood+nature"] = {onKill = function(p) p:heal(3) end}
H["combo_celestial+lightning"] = {onCrit = function(p, c) strike(p, c.target.x, c.target.y, c.final * 0.8, 70) end}
H["combo_arcane+celestial"] = {}

-- AFFIXES -------------------------------------------------
H.aff_flaming = {onHit = function(p, c, n) if rnd() < 0.2 * n then ignite(c.target, 3, 5) end end}
H.aff_frosted = {onHit = function(p, c) c.target:addStatus("slow", 1.5, 0.25) end}
H.aff_stormy = {onCrit = function(p, c) chain(p, c.target, 1, c.final * 0.5) end}
H.aff_vampiric = {onHit = function(p, c, n) p:heal(n, true) end}
H.aff_berserker = {modDamage = function(p, c, n) c.dmg = c.dmg * (1 + 0.3 * math.min(1, n) * (1 - p.hp / p.maxhp)) end}
H.aff_executioner = {modDamage = function(p, c) if c.target.hp < c.target.maxhp * 0.3 then c.dmg = c.dmg * 1.35 end end}

-- UNIQUES -------------------------------------------------
H.u_stormcrown = {onCrit = function(p, c) strike(p, c.target.x, c.target.y, c.final * 0.7, 70) end}
H.u_hollowbulwark = {onHurt = function(p, c)
  if (p.bulwarkCd or 0) <= 0 then
    p.bulwarkCd = 4
    FX.ring(p.x, p.y, 20, 190, 0.4, {1, 0.9, 0.6}, true)
    FX.shake(6, 0.2)
    for _, e in ipairs(p.world:enemiesInCircle(p.x, p.y, 190)) do
      Combat.hit(p.world, e, {dmg = 20 + p.run.depth * 2, kind = "special", kb = 480, hs = 0.03, shake = 0, noProc = true, noGain = true, ang = U.angle(p.x, p.y, e.x, e.y)})
    end
  end
end, onTick = function(p, dt) if (p.bulwarkCd or 0) > 0 then p.bulwarkCd = p.bulwarkCd - dt end end}
H.u_frenzygrips = {onHit = function(p) p.frenzy = math.min(10, (p.frenzy or 0) + 1) p.frenzyT = 3 end,
  onTick = function(p, dt) if (p.frenzyT or 0) > 0 then p.frenzyT = p.frenzyT - dt if p.frenzyT <= 0 then p.frenzy = 0 end end end}
H.u_ghostwind = {onDodge = function(p, c)
  local Ally = require("src.game.ally")
  Ally.phantom(p.world, c.x, c.y, p, 1.6, 0.6)
end}
H.u_everflame = {onUlt = function(p, c)
  p.world:addZone({team = "player", shape = "circle", x = p.x, y = p.y, r = 150, delay = 0.2, life = 4, tick = 0.5, color = {1, 0.5, 0.1}, persistent = true,
    info = {dmg = 12 + p.run.depth * 1.5, kind = "ult", element = "fire", noGain = true, noProc = true, hs = 0, shake = 0, kb = 0}})
end}
H.u_echoring = {onHit = function(p, c)
  if not c.info.echo and rnd() < 0.15 and not c.target.dead then
    local i2 = U.copy(c.info) i2.echo = true i2.noProc = true i2.noGain = true i2.dmg = c.info.dmg * 0.8 i2.hs = 0
    Combat.hit(p.world, c.target, i2)
  end
end}
H.u_hourglass = {onPerfect = function(p) FX.slowmo(0.35, 2.0) p.dodgeCharges = p.dodgeMax end}
H.u_soulrend = {onKill = function(p) p:heal(p.maxhp * 0.03) p:addUlt(8, true) end}
H.u_dawnbreaker = {onHit = function(p, c)
  if c.info.finisher or c.info.charged then
    local ang = U.angle(p.x, p.y, c.target.x, c.target.y)
    if p.dawnCd and p.dawnCd > p.world.t then return end
    p.dawnCd = p.world.t + 0.3
    local x2, y2 = p.x + math.cos(ang) * 520, p.y + math.sin(ang) * 520
    FX.beamFx(p.x, p.y - 20, x2, y2 - 20, 40, {1, 0.95, 0.6}, 0.3)
    for _, e in ipairs(p.world:enemiesInLine(p.x, p.y, x2, y2, 44)) do
      if e ~= c.target then Combat.hit(p.world, e, {dmg = c.info.dmg * 0.7, kind = "special", element = "celestial", noProc = true, noGain = true, kb = 100, hs = 0, shake = 0}) end
    end
  end
end}
H.u_whisperfang = {onHit = function(p, c) p.whisper = (p.whisper or 0) + 1 if p.whisper >= 4 then p.whisper = 0 p.nextCrit = true end end}
H.u_worldeater = {onKill = function(p, c) burst(p, c.target.x, c.target.y, 100, 20 + p.run.depth * 3, "fire", {1, 0.4, 0.2}) end}
H.u_lifeshard = {}
H.u_sovereign = {onTick = function(p, dt)
  p.sovT = (p.sovT or 0) + dt
  if p.sovT >= 10 then p.sovT = 0 p.nextCrit = true p.sovReady = true end
end}

-- SETS ----------------------------------------------------
H.set_embershroud4 = {onHit = function(p, c) if rnd() < 0.3 then ignite(c.target, 3, 6) end end,
  onKill = function(p, c) if c.target.status.burn then burst(p, c.target.x, c.target.y, 90, 25 + p.run.depth * 3, "fire", {1, 0.5, 0.15}) end end}
H.set_rimewarden4 = {onHit = function(p, c) c.target:addStatus("slow", 2, 0.3) end,
  onHurt = function(p) for _, e in ipairs(p.world:enemiesInCircle(p.x, p.y, 160)) do e:addStatus("freeze", 0.9, 1) end FX.ring(p.x, p.y, 10, 160, 0.4, {0.6, 0.9, 1}) end}
H.set_sylvan4 = {onTick = function(p, dt) p.sylT = (p.sylT or 0) + dt if p.sylT > 4 then p.sylT = 0 p:heal(2) end end, onDodge = function(p) p:heal(1) end}
H.set_voidwalker4 = {onDodge = function(p, c) burst(p, c.x, c.y, 100, 24 + p.run.depth * 2, "shadow", {0.7, 0.3, 1}) end}
H.set_seraph4 = {onUlt = function(p) p:heal(p.maxhp * 0.1) end}

-- BOON FLAGS ----------------------------------------------
H.thirdShock = {onHit = function(p, c, n)
  if p.hitCount % 3 == 0 then chain(p, c.target, 2 + n, c.final * 0.5) end
end}
H.dodgeBoom = {onDodge = function(p, c, n) burst(p, c.x, c.y, 80, 20 + p.run.depth * 2.5 * n, "fire", {1, 0.6, 0.2}) end}
H.killHeal = {onKill = function(p, c, n) p:heal(2 * n) end}
H.trance = {modDamage = function(p, c, n) local k = math.min(8, p.world:aliveEnemies()) c.dmg = c.dmg * (1 + 0.03 * k * n) end}
H.dgVenom = {onHit = function(p, c) if p.weapon.id == "dagger" then c.target:addStatus("poison", 4, 5 + p.run.depth * 0.5) end end}
H.axeRend = {onArmorBreak = function(p, c) c.target:addStatus("bleed", 5, 8 + p.run.depth) end}
H.spearStorm = {onHit = function(p, c) if p.weapon.id == "spear" and math.random() < 0.35 then chain(p, c.target, 2, c.final * 0.4) end end}
H.scytheBloom = {onKill = function(p, c) if p.weapon.id == "scythe" then burst(p, c.target.x, c.target.y, 95, 22 + p.run.depth * 2.5, "shadow", {0.7, 0.2, 0.9}) end end}
H.alwaysBurn = {onHit = function(p, c) ignite(c.target, 2.5, 5 + p.run.depth * 0.6) end}
H.phoenix = {}
H.ultEcho = {}


-- HOLY (form passives & skills) -----------------------------
local GOLD = {1, 0.88, 0.45}
H.h_regen = {onTick = function(p, dt, n) p.hregT = (p.hregT or 0) + dt if p.hregT >= 1.5 then p.hregT = 0 p:heal(0.6 * n, true) end end}
H.h_smite = {onCrit = function(p, c, n) strike(p, c.target.x, c.target.y, c.final * (0.35 + 0.2 * n), 64) end}
H.h_aegis = {onDodge = function(p, c, n)
  p.shield = math.max(p.shield or 0, p.maxhp * (0.05 + 0.04 * n))
  FX.ring(p.x, p.y, 10, 70, 0.3, GOLD) end}
H.h_fervor = {
  onKill = function(p) p.fervor = math.min(10, (p.fervor or 0) + 1) p.fervorT = 4 end,
  modDamage = function(p, c, n) c.dmg = c.dmg * (1 + 0.025 * (p.fervor or 0) * n) end,
  onTick = function(p, dt) if (p.fervorT or 0) > 0 then p.fervorT = p.fervorT - dt if p.fervorT <= 0 then p.fervor = 0 end end end}
H.h_nova = {onHit = function(p, c, n)
  p.novaC = (p.novaC or 0) + 1
  if p.novaC >= math.max(3, 7 - n) then
    p.novaC = 0
    burst(p, p.x, p.y, 110, 12 + p.run.depth * 2.2, "celestial", GOLD)
    FX.ring(p.x, p.y, 10, 110, 0.3, GOLD, true) AU.sfx("rune_tick", 0.6)
  end end}
H.h_judgement = {modDamage = function(p, c, n) if c.target.hp < c.target.maxhp * 0.3 then c.dmg = c.dmg * (1.25 + 0.1 * n) end end}
H.h_consecrate = {onDodge = function(p, c, n)
  burst(p, c.x, c.y, 85, 16 + p.run.depth * 2 * n, "celestial", GOLD)
  for _, e in ipairs(p.world:enemiesInCircle(c.x, c.y, 85)) do e:addStatus("burn", 2.5, 4 + 2 * n) end end}
H.h_scorch = {modDamage = function(p, c, n) if c.target.status and c.target.status.burn then c.dmg = c.dmg * (1 + 0.25 * n) end end}
H.h_chain = {onCrit = function(p, c, n) chain(p, c.target, 1 + n, c.final * 0.5) end}

-- run a hook event for all active handlers
function E.build(st)
  local list = {}
  for flag, v in pairs(st.f) do
    local h = H[flag]
    if h and v then list[#list + 1] = {h = h, n = type(v) == "number" and v or 1, flag = flag} end
    if not h and flag:match("^rune_") then end
  end
  for _, id in ipairs({"fire", "ice", "lightning", "shadow", "nature"}) do
    local flag = "rune_" .. id
    if st.f[flag] then
      local found = false
      for i = 1, #list do if list[i].flag == flag then found = true end end
      if not found then list[#list + 1] = {h = H[flag], n = st.f[flag], flag = flag} end
    end
  end
  return list
end

return E
