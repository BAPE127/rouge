-- Branching dungeon map generation + enemy wave director.
local U = require("src.core.util")
local Enemies = require("src.data.enemies")
local Rooms = require("src.data.rooms")

local D = {}
D.LAYERS = 6  -- combat layers before the boss (layer 7)

local REWARD = {"boon", "boon", "boon", "gear", "coins", "rune"}

-- combat encounter variants: each changes who shows up, so the same layout plays differently
D.VARIANTS = {
  skirmish = {name = "Skirmish", desc = "Fight a group of enemies for a reward."},
  horde    = {name = "Horde", desc = "A swarm of weak demons. They die fast, so never let them surround you."},
  siege    = {name = "Siege", desc = "Archers, casters and fliers pelt you from range. Keep moving."},
  bruisers = {name = "Bruisers", desc = "Few enemies, thick armor. Break their guard and stagger them."},
  ambush   = {name = "Ambush", desc = "An extra wave of demons pours in from every side."},
}
local VARIANT_BAG = {"skirmish", "skirmish", "skirmish", "skirmish", "horde", "horde", "siege", "siege", "bruisers", "bruisers", "ambush"}

function D.generate(regionIdx, rng)
  local layers = {}
  for l = 1, D.LAYERS + 1 do
    local n = (l == D.LAYERS + 1) and 1 or (l == 1 and 3 or rng:random(2, 3))
    local nodes = {}
    for i = 1, n do
      local t = "combat"
      if l == D.LAYERS + 1 then t = "boss"
      elseif l == D.LAYERS then t = rng:chance(0.5) and "heal" or "shop"
      else
        local r = rng:range(0, 1)
        if l >= 3 and r < 0.2 then t = "elite"
        elseif r < 0.3 and l >= 2 then t = "shop"
        elseif r < 0.42 and l >= 2 then t = "heal"
        elseif r < 0.55 and l >= 2 then t = "treasure"
        end
      end
      local reward = nil
      if t == "combat" then reward = rng:pick(REWARD) elseif t == "elite" then reward = "elite" end
      local variant = nil
      if t == "combat" then variant = (l <= 1) and "skirmish" or rng:pick(VARIANT_BAG) if variant == "ambush" and l < 3 then variant = "horde" end end
      nodes[i] = {layer = l, idx = i, type = t, reward = reward, variant = variant, edges = {}, id = l * 10 + i, seed = rng:random(1, 1e6)}
    end
    layers[l] = nodes
  end
  -- guarantee at least one combat node on layer 1 and 2
  layers[1][1].type = "combat" layers[1][1].reward = layers[1][1].reward or "boon"
  -- edges
  for l = 1, D.LAYERS do
    local cur, nxt = layers[l], layers[l + 1]
    for i, n in ipairs(cur) do
      local c = math.max(1, math.min(#nxt, math.floor((i - 0.5) / #cur * #nxt + 1)))
      n.edges[#n.edges + 1] = nxt[c]
      if rng:chance(0.55) and #nxt > 1 then
        local o = c + (rng:chance(0.5) and 1 or -1)
        if nxt[o] and nxt[o] ~= nxt[c] then n.edges[#n.edges + 1] = nxt[o] end
      end
    end
    -- make sure every next node has an incoming edge
    for j, m in ipairs(nxt) do
      local has = false
      for _, n in ipairs(cur) do for _, e in ipairs(n.edges) do if e == m then has = true end end end
      if not has then local n = cur[math.max(1, math.min(#cur, j))] n.edges[#n.edges + 1] = m end
    end
  end
  return {layers = layers, regionIdx = regionIdx}
end

-- ===== waves =====
local MIN_LAYER = {heavy = 2, summoner = 3, caster = 2, shield = 1, exploder = 1, flyer = 1, fast = 1, ranged = 1, melee = 1}

function D.plan(regionId, layer, depth, elite, rng, variant)
  local reg = Enemies.region[regionId]
  local budget = 4 + depth * 1.05 + layer * 0.5
  if elite then budget = budget * 0.8 end
  local nWaves = layer >= 4 and 3 or 2
  if layer <= 1 then nWaves = 2 end
  variant = (not elite) and variant or nil
  if variant == "horde" then budget = budget * 1.5 elseif variant == "bruisers" then budget = budget * 0.9 elseif variant == "ambush" then nWaves = nWaves + 1 budget = budget * 1.05 end
  local RANGED = {ranged = true, caster = true, flyer = true, summoner = true}
  local HEAVY = {heavy = true, shield = true, exploder = true}
  local waves = {}
  for w = 1, nWaves do
    local b = budget / nWaves * (w == nWaves and 1.15 or 0.9)
    local list = {}
    local guard = 0
    while b > 0.9 and guard < 40 do
      guard = guard + 1
      local cands = {}
      for _, id in ipairs(reg.pool) do
        local d = Enemies.def[id]
        local ok = d.cost <= b + 1.2 and layer >= MIN_LAYER[d.arch]
        if ok and variant == "horde" and d.cost > 2 then ok = false end
        if ok and variant == "siege" and not RANGED[d.arch] then ok = false end
        if ok and variant == "bruisers" and not (HEAVY[d.arch] or d.cost >= 3) then ok = false end
        if ok then cands[#cands + 1] = id end
      end
      if #cands == 0 and variant then                              -- variant filter too strict for this budget: fall back to anything affordable
        for _, id in ipairs(reg.pool) do local d = Enemies.def[id] if d.cost <= b + 1.2 and layer >= MIN_LAYER[d.arch] then cands[#cands + 1] = id end end
      end
      if #cands == 0 then break end
      local id = rng:pick(cands)
      list[#list + 1] = {id = id}
      b = b - Enemies.def[id].cost
    end
    if #list == 0 then list[1] = {id = reg.pool[1]} end
    waves[w] = list
  end
  if elite then
    local pool = {}
    for _, id in ipairs(reg.pool) do if Enemies.def[id].cost >= 2 then pool[#pool + 1] = id end end
    local id = rng:pick(pool)
    local mod = rng:pick(Enemies.elites)
    table.insert(waves[1], 1, {id = id, elite = mod})
    if depth > 14 then table.insert(waves[#waves], 1, {id = rng:pick(pool), elite = rng:pick(Enemies.elites)}) end
  elseif depth >= 9 and rng:chance(0.12 + depth * 0.004) then
    local id = rng:pick(reg.pool)
    table.insert(waves[#waves], 1, {id = id, elite = rng:pick(Enemies.elites)})
  end
  return waves
end

local function mirror(lay)
  local m = {name = lay.name}
  for i, row in ipairs(lay) do m[i] = row:reverse() end
  return m
end

-- picks a layout: boss/safe are fixed; combat rooms draw from the generic pool plus the region's own set (50/50), and may be mirrored
function D.layoutFor(kind, rng, region)
  if kind == "boss" then return Rooms.boss[1] end
  if kind == "safe" then return Rooms.safe[1] end
  local forced = os.getenv("RB_LAYOUT")          -- test hook: force a layout by name
  if forced then
    local function scan(t) for _, l in ipairs(t or {}) do if l.name == forced then return l end end end
    local hit = scan(Rooms.combat) or scan(Rooms.extra)
    for _, t in pairs(Rooms.region or {}) do hit = hit or scan(t) end
    if hit then return hit end
  end
  local pool = Rooms.combat
  local regional = region and Rooms.region and Rooms.region[region]
  local lay
  if regional and rng:chance(0.5) then lay = rng:pick(regional)
  elseif Rooms.extra and rng:chance(0.4) then lay = rng:pick(Rooms.extra)
  else lay = rng:pick(pool) end
  if rng:chance(0.5) then lay = mirror(lay) end
  return lay
end

return D
