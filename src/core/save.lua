-- Persistent save + settings (love.filesystem; honours XDG_DATA_HOME set by the PortMaster launcher)
local U = require("src.core.util")
local S = {}
S.VERSION = 2

local function defaults()
  return {
    version = S.VERSION,
    shards = 0, embers = 0, dust = 0,
    stash = {},             -- items
    nextId = 1,
    equipped = {},          -- slot -> item id
    classUnlocked = {prophet = true},
    class = "prophet",
    xp = 0, skills = {},
    weaponUnlocked = {sword = true, greatsword = true, dagger = true, scythe = true},
    weaponChoice = {},      -- class -> weapon kind override
    ultUnlocked = {inferno = true},
    ultLevel = {},          -- id -> level
    ultChoice = {},         -- class -> ult id
    runeUnlocked = {fire = true, ice = true, lightning = true, blood = true},
    runeStart = {},         -- list of rune ids to start runs with
    regionUnlocked = {grove = true},
    bossesKilled = {},
    upgrades = {},          -- meta id -> level
    codex = {},             -- seen things
    stats = {runs = 0, wins = 0, kills = 0, deaths = 0, bestRegion = 0, bossKills = 0, playtime = 0, legendaries = 0},
    tutorial = {},
  }
end
S.defaults = defaults

local function defaultSettings()
  return {
    master = 0.8, music = 0.6, sfx = 0.9, damageNumbers = true, screenShake = 1.0, hitstop = true, particles = 2, -- 1 low 2 med 3 high
    showFps = false, binds = {}, flash = true, swapAB = false,
  }
end
S.defaultSettings = defaultSettings

S.data = defaults()
S.settings = defaultSettings()

local function read(path)
  if love.filesystem.getInfo(path) then
    local s = love.filesystem.read(path)
    if s then return U.deserialize(s) end
  end
end

local function fill(dst, src)
  for k, v in pairs(src) do
    if dst[k] == nil then dst[k] = U.copy(v)
    elseif type(v) == "table" and type(dst[k]) == "table" and not v[1] then fill(dst[k], v) end
  end
end

-- v1 (Runeborn classes) -> v2 (angelic forms): the hero keeps their gear, progression currencies and unlocks;
-- the old class roster is replaced by the evolution chain, which restarts at Prophet.
function S.migrate(d)
  if (d.version or 1) >= 2 then return end
  local old = d.equipped or {}
  local keep = old[d.class or ""]
  if not keep then for _, v in pairs(old) do if next(v) then keep = v break end end end
  d.equipped = {hero = keep or {}}
  d.classUnlocked = {prophet = true}
  d.class = "prophet"
  d.weaponChoice, d.ultChoice = {}, {}
  d.ultUnlocked = d.ultUnlocked or {}
  d.ultUnlocked.inferno = true
  d.xp, d.skills = d.xp or 0, d.skills or {}
  d.version = 2
end

function S.load()
  local d = read("save.dat") or read("save.bak")
  if d then S.data = d; S.migrate(S.data); fill(S.data, defaults()) else S.data = defaults() end
  local st = read("settings.dat")
  if st then S.settings = st; fill(S.settings, defaultSettings()) else S.settings = defaultSettings() end
  return d ~= nil
end

local function write(path, tbl)
  local s = U.serialize(tbl)
  local ok, err = love.filesystem.write(path .. ".tmp", s)
  if not ok then print("[save] write failed: " .. tostring(err)) return false end
  -- keep backup of last good file, then commit
  if love.filesystem.getInfo(path) then
    local old = love.filesystem.read(path)
    if old then love.filesystem.write(path:gsub("%.dat$", ".bak"), old) end
  end
  love.filesystem.write(path, s)
  love.filesystem.remove(path .. ".tmp")
  return true
end

function S.save() return write("save.dat", S.data) end
function S.saveSettings() return write("settings.dat", S.settings) end
function S.reset() S.data = defaults() S.save() end
function S.tick(dt) S.data.stats.playtime = (S.data.stats.playtime or 0) + dt end
function S.hasSave() return love.filesystem.getInfo("save.dat") ~= nil end

return S
