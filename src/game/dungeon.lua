-- Branching dungeon map generation + enemy wave director.
local U = require("src.core.util")
local Enemies = require("src.data.enemies")
local Rooms = require("src.data.rooms")

local D = {}
D.LAYERS = 6  -- combat layers before the boss (layer 7)

local REWARD = {"boon", "boon", "boon", "gear", "coins", "rune"}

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
      nodes[i] = {layer = l, idx = i, type = t, reward = reward, edges = {}, id = l * 10 + i, seed = rng:random(1, 1e6)}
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

function D.plan(regionId, layer, depth, elite, rng)
  local reg = Enemies.region[regionId]
  local budget = 4 + depth * 1.05 + layer * 0.5
  if elite then budget = budget * 0.8 end
  local nWaves = layer >= 4 and 3 or 2
  if layer <= 1 then nWaves = 2 end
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
        if d.cost <= b + 1.2 and layer >= MIN_LAYER[d.arch] then cands[#cands + 1] = id end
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

function D.layoutFor(kind, rng)
  if kind == "boss" then return Rooms.boss[1] end
  if kind == "safe" then return Rooms.safe[1] end
  return rng:pick(Rooms.combat)
end

return D
