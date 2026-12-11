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

function S:draw()
  local RB = _G.RB
  local w = self.world
  local prev = RB.screen
  lg.setCanvas(RB.worldCanvas)
  lg.clear(0.02, 0.01, 0.04, 1)
  lg.push()
  lg.scale(0.5)
  lg.translate(FX.ox or 0, FX.oy or 0)
  w:draw()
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
