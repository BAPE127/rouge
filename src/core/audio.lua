-- Sound manager: pooled SFX, layered music (ambient + combat) with crossfades.
local save = require("src.core.save")
local U = require("src.core.util")
local AU = {sfxCache = {}, missing = {}, music = {}, cur = nil, layers = {}, targetCombat = 0, combatMix = 0, enabled = true, lastPlay = {}}

local function vol(kind) local s = save.settings return (s.master or 1) * (s[kind] or 1) end

function AU.init()
  if not (love.audio and love.sound) then AU.enabled = false end
end

local function loadSfx(name)
  local e = AU.sfxCache[name]
  if e ~= nil then return e end
  local path = "assets/sfx/" .. name .. ".wav"
  if not love.filesystem.getInfo(path) then
    if not AU.missing[name] then AU.missing[name] = true print("[audio] MISSING sfx: " .. name) end
    AU.sfxCache[name] = false
    return false
  end
  local ok, src = pcall(love.audio.newSource, path, "static")
  if not ok then AU.sfxCache[name] = false return false end
  e = {src = src, pool = {src}, i = 1}
  for k = 2, 3 do e.pool[k] = src:clone() end
  AU.sfxCache[name] = e
  return e
end

AU.now = 0
function AU.sfx(name, v, pitch)
  if not AU.enabled then return end
  local e = loadSfx(name)
  if not e then return end
  local last = AU.lastPlay[name]
  if last and AU.now - last < 0.035 then return end
  AU.lastPlay[name] = AU.now
  e.i = e.i % #e.pool + 1
  local s = e.pool[e.i]
  s:stop()
  s:setVolume(U.clamp((v or 1) * vol("sfx"), 0, 1))
  s:setPitch(pitch or 1)
  s:play()
end
function AU.sfxv(name, v, pv) AU.sfx(name, v, 1 + (math.random() - 0.5) * 2 * (pv or 0.08)) end

local function loadMusic(name)
  local path = "assets/music/" .. name .. ".ogg"
  if not love.filesystem.getInfo(path) then
    if not AU.missing[name] then AU.missing[name] = true print("[audio] MISSING music: " .. name) end
    return nil
  end
  local ok, src = pcall(love.audio.newSource, path, "stream")
  if not ok then return nil end
  src:setLooping(true)
  return src
end

-- play(a, b): a = base layer, b = optional combat layer (started in sync)
function AU.play(a, b)
  if not AU.enabled then return end
  local key = a .. "|" .. tostring(b)
  if AU.cur == key then return end
  AU.cur = key
  for _, l in ipairs(AU.layers) do l.fadeOut = true end
  AU.old = AU.old or {}
  for _, l in ipairs(AU.layers) do AU.old[#AU.old + 1] = l end
  AU.layers = {}
  local la = loadMusic(a)
  if la then la:setVolume(0) la:play() AU.layers[1] = {src = la, v = 0, kind = "base"} end
  if b then
    local lb = loadMusic(b)
    if lb then lb:setVolume(0) lb:play() AU.layers[2] = {src = lb, v = 0, kind = "combat"} end
  end
  AU.combatMix = 0
end
function AU.stopMusic()
  AU.cur = nil
  AU.old = AU.old or {}
  for _, l in ipairs(AU.layers) do AU.old[#AU.old + 1] = l end
  AU.layers = {}
end
function AU.setCombat(on) AU.targetCombat = on and 1 or 0 end

function AU.update(dt)
  AU.now = AU.now + dt
  if not AU.enabled then return end
  local mv = vol("music")
  AU.combatMix = U.approach(AU.combatMix, AU.targetCombat, dt * 0.8)
  local hasCombat = AU.layers[2] ~= nil
  for _, l in ipairs(AU.layers) do
    local target
    if l.kind == "base" then target = hasCombat and (1 - AU.combatMix * 0.85) or 1 else target = AU.combatMix end
    l.v = U.approach(l.v, target, dt * 0.7)
    l.src:setVolume(l.v * mv)
  end
  if AU.old then
    for i = #AU.old, 1, -1 do
      local l = AU.old[i]
      l.v = l.v - dt * 0.9
      if l.v <= 0 then l.src:stop() table.remove(AU.old, i) else l.src:setVolume(l.v * mv) end
    end
  end
end

return AU
