-- Persistent save + settings (love.filesystem; honours XDG_DATA_HOME set by the PortMaster launcher)
local U = require("src.core.util")
local S = {}
S.VERSION = 1

local function defaults()
  return {
    version = S.VERSION,
    shards = 0, embers = 0, dust = 0,
    stash = {},             -- items
    nextId = 1,
    equipped = {},          -- slot -> item id
    classUnlocked = {reaper = true, runeblade = true, shadowstalker = true, warden = true},
    class = "runeblade",
    weaponUnlocked = {sword = true, greatsword = true, dagger = true, scythe = true},
    weaponChoice = {},      -- class -> weapon kind override
    ultUnlocked = {cataclysm = true, bloodmoon = true, singularity = true, worldbreaker = true},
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

function S.load()
  local d = read("save.dat") or read("save.bak")
  if d then S.data = d; fill(S.data, defaults()) else S.data = defaults() end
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
