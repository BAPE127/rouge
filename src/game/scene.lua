-- A Scene bundles a World, the Player and interactable stations; shared by hub and dungeon rooms.
local U = require("src.core.util")
local A = require("src.core.assets")
local FX = require("src.core.fx")
local AU = require("src.core.audio")
local input = require("src.core.input")
local World = require("src.game.world")
local Player = require("src.game.player")
local Skills = require("src.game.skills")
local lg = love.graphics

local S = {}
S.__index = S

function S.new(run, o)
  local self = setmetatable({}, S)
  self.run = run
  FX.reset()
  Skills.reset()
  self.world = World.new({region = o.region, tileset = o.tileset, layout = o.layout, seed = o.seed, hub = o.hub})
  self.world.run = run
  self.player = Player.new(self.world, run)
  self.player.x, self.player.y = o.px or 640, o.py or 540
  if run.ultMeter then self.player.ultMeter = run.ultMeter end
  self.stations = {}
  self.t = 0
  self.hub = o.hub
  return self
end

-- station: {x, y, spr, label, range, use=function(self, scene), enabled=function, draw extras}
function S:addStation(st)
  st.range = st.range or 70
  st.t = 0
  st.draw = st.draw or function(s)
    lg.setColor(1, 1, 1, 1)
    A.drawC("shadow", s.x, s.y, 0, (s.sw or 1.0) * 0.9, 0.4)
    local spr = type(s.spr) == "function" and s.spr(s) or s.spr
    if s.glow then lg.setBlendMode("add") lg.setColor(s.glow[1], s.glow[2], s.glow[3], 0.35 + 0.15 * math.sin(self.t * 3)) A.drawC("glow", s.x, s.y - 30, 0, 1.4, 1.4) lg.setBlendMode("alpha") lg.setColor(1, 1, 1, 1) end
    if spr then A.draw(spr, s.x, s.y, 0, s.scale or 1, s.scale or 1) end
  end
  self.world:addStruct(st)
  self.stations[#self.stations + 1] = st
  -- solid footprint
  return st
end

function S:nearestStation()
  local p = self.player
  local best, bd
  for _, s in ipairs(self.stations) do
    if not s.hidden and (not s.enabled or s.enabled(s, self)) then
      local d = U.dist(p.x, p.y, s.x, s.y + (s.py or -20))
      if d < s.range and (not bd or d < bd) then best, bd = s, d end
    end
  end
  return best
end

-- advances the simulation; returns game dt
function S:update(dt)
  local gdt = FX.update(dt)
  self.t = self.t + dt
  self.realT = (self.realT or 0) + dt
  local p, w = self.player, self.world
  if gdt > 0 then
    Skills.update(gdt)
    p:update(gdt)
    w:update(gdt)
    FX.simulate(gdt)
  end
  self.near = (not p.dead) and self:nearestStation() or nil
  if self.near and input.pressed("interact") and gdt > 0 then
    input.consume("interact")
    if self.near.use then self.near.use(self.near, self) end
  end
  return gdt
end

-- ---------------------------------------------------------------------------------------------------------------------
-- lighting: a 640x360 light map (ambient + additive glows) multiplied over the world canvas. Dark, gritty, with the hero as a torch.
local AMBIENT = {grove = {0.34, 0.22, 0.22}, cathedral = {0.30, 0.25, 0.40}, ashen = {0.42, 0.24, 0.17}, frozen = {0.28, 0.38, 0.55},
  abyss = {0.22, 0.15, 0.36}, hub = {0.66, 0.55, 0.46}}
local SLIGHT = {
  ["s.gate"] = {1, 0.28, 0.12, 3.0}, ["s.brazier"] = {1, 0.5, 0.15, 2.2}, ["s.crystal"] = {1, 0.9, 0.5, 2.4}, ["s.altar"] = {1, 0.8, 0.4, 1.8},
  ["s.shrine"] = {1, 0.85, 0.45, 2.0}, ["s.anvil"] = {1, 0.5, 0.15, 1.5}, ["s.stall"] = {1, 0.6, 0.25, 1.7}, ["s.door_open"] = {1, 0.8, 0.4, 1.6},
  ["s.door_closed"] = {1, 0.2, 0.15, 1.1}, ["s.chest_open"] = {1, 0.85, 0.4, 1.2}, ["s.chest"] = {0.8, 0.2, 0.15, 0.8}, ["s.mirror"] = {0.5, 0.7, 1, 1.5}, ["s.book"] = {1, 0.85, 0.5, 1.1},
}
local PLIGHT = {
  ["prop.ashen.1"] = {1, 0.45, 0.12, 1.5}, ["prop.ashen.2"] = {1, 0.5, 0.14, 2.2}, ["prop.ashen.3"] = {1, 0.45, 0.12, 1.0},
  ["prop.grove.1"] = {1, 0.15, 0.1, 0.9}, ["prop.grove.2"] = {1, 0.2, 0.1, 0.8}, ["prop.cathedral.1"] = {1, 0.2, 0.3, 0.9}, ["prop.cathedral.2"] = {1, 0.2, 0.25, 0.8},
  ["prop.cathedral.3"] = {1, 0.2, 0.2, 0.7}, ["prop.frozen.1"] = {0.5, 0.85, 1, 1.5}, ["prop.frozen.2"] = {0.5, 0.8, 1, 1.2}, ["prop.frozen.3"] = {0.5, 0.8, 1, 0.9},
  ["prop.abyss.1"] = {0.8, 0.25, 1, 1.5}, ["prop.abyss.2"] = {0.9, 0.3, 0.8, 1.6}, ["prop.abyss.3"] = {0.8, 0.25, 1, 1.0},
  ["prop.hub.1"] = {1, 0.8, 0.4, 2.2}, ["prop.hub.2"] = {1, 0.75, 0.35, 1.4}, ["prop.hub.3"] = {1, 0.9, 0.55, 1.6},
}
local lightCanvas
function S:drawLight(w)
  if not lightCanvas then lightCanvas = lg.newCanvas(640, 360) lightCanvas:setFilter("nearest", "nearest") end
  local amb = AMBIENT[w.tileset] or AMBIENT.grove
  local B = 1.45
  amb = {math.min(1, amb[1] * B), math.min(1, amb[2] * B), math.min(1, amb[3] * B)}
  lg.setCanvas(lightCanvas)
  lg.clear(amb[1], amb[2], amb[3], 1)
  lg.push()
  lg.scale(0.5)
  lg.translate(FX.ox or 0, FX.oy or 0)
  lg.setBlendMode("add")
  local t = self.t or 0
  local function light(x, y, c, sc, a)
    lg.setColor(c[1], c[2], c[3], a or 1)
    A.drawC("pglow", x, y, 0, sc, sc)
  end
  for i = 1, #w.structs do
    local st = w.structs[i]
    local sp = type(st.spr) == "function" and st.spr(st) or st.spr
    local L = sp and SLIGHT[sp]
    if L then light(st.x, st.y - 24, L, L[4] * (1 + 0.04 * math.sin(t * 7 + st.x)), 0.9) end
  end
  for i = 1, #w.props do
    local pr = w.props[i]
    local L = PLIGHT[pr.spr]
    if L then light(pr.x, pr.y - 20, L, L[4] * (1 + 0.05 * math.sin(t * 5 + pr.x)), 0.8) end
  end
  for i = 1, #w.projectiles do
    local pj = w.projectiles[i]
    local c = pj.color or {1, 0.7, 0.4}
    light(pj.x, pj.y, c, 1.1, 0.9)
  end
  for i = 1, #w.enemies do
    local e = w.enemies[i]
    local ec = (e.bdef and e.bdef.color) or (e.def and e.def.color)
    if ec then light(e.x, e.y - 14, ec, e.boss and 2.4 or 1.0, e.boss and 0.85 or 0.6) end
  end
  local pl = w.player
  if pl then
    local g = pl.cls and pl.cls.glow or {1, 0.9, 0.6}
    light(pl.x, pl.y - 26, {1, 0.92, 0.7}, 3.4 + 0.1 * math.sin(t * 4), 1.0)
    light(pl.x, pl.y - 26, {g[1], g[2], g[3]}, 1.4, 0.6)
  end
  lg.setBlendMode("alpha")
  lg.pop()
  lg.setCanvas()
  return lightCanvas
end

function S:draw()
  local RB = _G.RB
  local w = self.world
  local prev = RB.screen
  lg.setCanvas(RB.worldCanvas)
  lg.clear(0.02, 0.01, 0.04, 1)
  lg.push()
  lg.scale(0.5)
  lg.translate(FX.ox or 0, FX.oy or 0)
  w:draw(nil, nil, true)
  lg.pop()
  lg.setCanvas(prev)
  local lc = self:drawLight(w)
  lg.setCanvas(RB.worldCanvas)
  lg.setBlendMode("multiply", "premultiplied")
  lg.setColor(1, 1, 1, 1)
  lg.draw(lc, 0, 0)
  lg.setBlendMode("alpha")
  lg.push()
  lg.scale(0.5)
  lg.translate(FX.ox or 0, FX.oy or 0)
  w:drawTop()
  lg.pop()
  lg.setCanvas(prev)
  lg.setColor(1, 1, 1, 1)
  lg.draw(RB.worldCanvas, 0, 0, 0, 2, 2)
  lg.push()
  lg.translate(FX.ox or 0, FX.oy or 0)
  FX.drawNumbers()
  lg.pop()
  -- world-space vignette
  lg.setColor(0, 0, 0, 1)
  lg.setColor(1, 1, 1, 1)
  FX.drawOverlays(1280, 720)
end

return S
