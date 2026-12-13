-- Room world: tile grid, collision, entity lists, zones, projectiles, pickups, rendering.
local U = require("src.core.util")
local A = require("src.core.assets")
local FX = require("src.core.fx")
local Rooms = require("src.data.rooms")
local lg = love.graphics

local W = {}
W.__index = W
W.TS = 64
W.COLS, W.ROWS = 20, 11
W.OY = 8
W.INNER = {x0 = 64, y0 = 72, x1 = 1216, y1 = 648}

local floorCanvas

function W.new(o)
  local self = setmetatable({}, W)
  self.region = o.region or "grove"
  self.tileset = o.tileset or self.region
  self.rng = U.rng(o.seed or os.time())
  self.layout = o.layout
  self.hub = o.hub
  self.t = 0
  self.enemies, self.projectiles, self.zones, self.pickups, self.allies, self.props, self.structs, self.floaters = {}, {}, {}, {}, {}, {}, {}, {}
  self.solid = {}
  self.haz = {}
  self.wallc = {}
  self.player = nil
  self.hazardTick = 0
  self:build()
  return self
end

function W:build()
  local TS = W.TS
  for r = 0, W.ROWS - 1 do
    self.solid[r] = {} self.haz[r] = {} self.wallc[r] = {}
    for c = 0, W.COLS - 1 do
      local border = (r == 0 or r == W.ROWS - 1 or c == 0 or c == W.COLS - 1)
      self.solid[r][c] = border
    end
  end
  local lay = self.layout
  if lay then
    for rr = 1, 9 do
      local line = lay[rr] or ""
      for cc = 1, 18 do
        local ch = line:sub(cc, cc)
        local r, c = rr, cc
        if ch == "#" or ch == "o" or ch == "P" then
          self.solid[r][c] = true
          self.props[#self.props + 1] = {x = c * TS + TS / 2, y = W.OY + r * TS + TS - 4, spr = "prop." .. self.tileset .. "." .. (ch == "#" and 1 or (ch == "o" and 2 or 3)), c = c, r = r, kind = ch}
        elseif ch == "x" then
          self.solid[r][c] = true self.wallc[r][c] = true                      -- architecture: drawn as a wall block, not a prop
        elseif ch == "h" then
          self.haz[r][c] = true
        end
      end
    end
  end
  self.floorDirty = true
end

function W:tileXY(x, y) return math.floor(x / W.TS), math.floor((y - W.OY) / W.TS) end
function W:isSolidTile(c, r)
  if c < 0 or r < 0 or c >= W.COLS or r >= W.ROWS then return true end
  return self.solid[r][c]
end
function W:inHazard(x, y)
  local c, r = self:tileXY(x, y)
  return self.haz[r] and self.haz[r][c]
end

-- circle vs solid tiles
function W:blocked(x, y, rad)
  local TS = W.TS
  local c0, r0 = self:tileXY(x - rad, y - rad)
  local c1, r1 = self:tileXY(x + rad, y + rad)
  for r = r0, r1 do
    for c = c0, c1 do
      if self:isSolidTile(c, r) then
        local inset = (r > 0 and r < W.ROWS - 1 and c > 0 and c < W.COLS - 1) and 6 or 0
        local rx0, ry0 = c * TS + inset, W.OY + r * TS + inset
        local rx1, ry1 = (c + 1) * TS - inset, W.OY + (r + 1) * TS - inset
        local nx = U.clamp(x, rx0, rx1)
        local ny = U.clamp(y, ry0, ry1)
        local dx, dy = x - nx, y - ny
        if dx * dx + dy * dy < rad * rad then return true end
      end
    end
  end
  return false
end

function W:move(e, dx, dy)
  local rad = e.r or 12
  if e.fly then
    local I = W.INNER
    e.x = U.clamp(e.x + dx, I.x0 - 8, I.x1 + 8) e.y = U.clamp(e.y + dy, I.y0 - 8, I.y1 + 8)
    return
  end
  local steps = math.max(1, math.ceil(math.max(math.abs(dx), math.abs(dy)) / 12))
  local sx, sy = dx / steps, dy / steps
  for _ = 1, steps do
    if sx ~= 0 and not self:blocked(e.x + sx, e.y, rad) then e.x = e.x + sx elseif sx ~= 0 then e.hitWall = true end
    if sy ~= 0 and not self:blocked(e.x, e.y + sy, rad) then e.y = e.y + sy elseif sy ~= 0 then e.hitWall = true end
  end
end

function W:clampInside(e)
  local rad = e.r or 12
  if self:blocked(e.x, e.y, rad) and not e.fly then
    -- push towards centre
    local cx, cy = 640, 360
    for _ = 1, 20 do
      local ax, ay = U.norm(cx - e.x, cy - e.y)
      e.x, e.y = e.x + ax * 6, e.y + ay * 6
      if not self:blocked(e.x, e.y, rad) then break end
    end
  end
end

function W:randomFree(minFromX, minFromY, minDist, rad, tries)
  local I = W.INNER
  for _ = 1, tries or 40 do
    local x, y = self.rng:range(I.x0 + 30, I.x1 - 30), self.rng:range(I.y0 + 30, I.y1 - 30)
    if not self:blocked(x, y, rad or 20) and not self:inHazard(x, y) and (not minFromX or U.dist(x, y, minFromX, minFromY) >= minDist) then return x, y end
  end
  return 640, 360
end

function W:losClear(x1, y1, x2, y2)
  local d = U.dist(x1, y1, x2, y2)
  local n = math.ceil(d / 24)
  for i = 1, n - 1 do
    local t = i / n
    if self:blocked(x1 + (x2 - x1) * t, y1 + (y2 - y1) * t, 4) then return false end
  end
  return true
end

-- ===== entity management =====
function W:addEnemy(e) e.world = self self.enemies[#self.enemies + 1] = e return e end
function W:addPickup(p) p.t = 0 p.vx, p.vy = p.vx or 0, p.vy or 0 self.pickups[#self.pickups + 1] = p return p end
function W:addProjectile(p)
  p.t = 0 p.life = p.life or 3 p.r = p.r or 8 p.world = self
  self.projectiles[#self.projectiles + 1] = p return p
end
function W:addZone(z)
  z.t = 0 z.world = self z.delay = z.delay or 0 z.life = z.life or 0.2 z.hitSet = {} z.tickT = 0
  self.zones[#self.zones + 1] = z return z
end
function W:addAlly(a) a.world = self self.allies[#self.allies + 1] = a return a end
function W:addStruct(s) self.structs[#self.structs + 1] = s return s end

function W:aliveEnemies()
  local n = 0
  for i = 1, #self.enemies do local e = self.enemies[i] if not e.dead and not e.noCount then n = n + 1 end end
  return n
end

-- ===== spatial queries (enemy list) =====
function W:enemiesInCircle(x, y, r, fn)
  local out = {}
  for i = 1, #self.enemies do
    local e = self.enemies[i]
    if not e.dead and not e.spawning then
      local d = U.dist(x, y, e.x, e.y)
      if d <= r + e.r then out[#out + 1] = e end
    end
  end
  return out
end
function W:enemiesInArc(x, y, ang, range, arc)
  local out = {}
  local half = arc / 2
  for i = 1, #self.enemies do
    local e = self.enemies[i]
    if not e.dead and not e.spawning then
      local dx, dy = e.x - x, e.y - y
      local d = math.sqrt(dx * dx + dy * dy)
      if d <= range + e.r then
        local a = math.atan2(dy, dx)
        local diff = math.abs(U.angdiff(ang, a))
        local pad = d > 1 and math.atan2(e.r, d) or 3
        if diff <= half + pad then out[#out + 1] = e end
      end
    end
  end
  return out
end
local function segDist(px, py, x1, y1, x2, y2)
  local dx, dy = x2 - x1, y2 - y1
  local l2 = dx * dx + dy * dy
  local t = l2 > 0 and U.clamp(((px - x1) * dx + (py - y1) * dy) / l2, 0, 1) or 0
  return U.dist(px, py, x1 + dx * t, y1 + dy * t), t
end
W.segDist = segDist
function W:enemiesInLine(x1, y1, x2, y2, w)
  local out = {}
  for i = 1, #self.enemies do
    local e = self.enemies[i]
    if not e.dead and not e.spawning then
      local d = segDist(e.x, e.y, x1, y1, x2, y2)
      if d <= w / 2 + e.r then out[#out + 1] = e end
    end
  end
  return out
end
function W:nearestEnemy(x, y, maxd, filter)
  local best, bd = nil, maxd or 1e9
  for i = 1, #self.enemies do
    local e = self.enemies[i]
    if not e.dead and not e.spawning and (not filter or filter(e)) then
      local d = U.dist(x, y, e.x, e.y) - e.r
      if d < bd then best, bd = e, d end
    end
  end
  return best, bd
end

local function inZone(z, x, y, r)
  local s = z.shape
  if s == "circle" then return U.dist(x, y, z.x, z.y) <= z.r + r
  elseif s == "cone" then
    local dx, dy = x - z.x, y - z.y
    local d = math.sqrt(dx * dx + dy * dy)
    if d > z.range + r then return false end
    return math.abs(U.angdiff(z.ang, math.atan2(dy, dx))) <= z.arc / 2 + (d > 1 and math.atan2(r, d) or 3)
  elseif s == "ring" then
    local d = U.dist(x, y, z.x, z.y)
    return d <= z.r + r and d >= z.r - z.width - r
  elseif s == "line" then
    return segDist(x, y, z.x, z.y, z.x2, z.y2) <= z.w / 2 + r
  end
  return false
end
W.inZone = inZone

-- ===== update =====
function W:update(dt)
  self.t = self.t + dt
  if self.timeStop and self.timeStop > 0 then self.timeStop = self.timeStop - dt end
  local Combat = require("src.game.combat")
  local p = self.player
  -- enemies
  local es = self.enemies
  for i = 1, #es do
    local e = es[i]
    e:update(dt)
  end
  U.remove_if(es, function(e) return e.remove end)
  -- allies
  for i = 1, #self.allies do self.allies[i]:update(dt) end
  U.remove_if(self.allies, function(a) return a.remove end)
  -- projectiles
  local ps = self.projectiles
  for i = 1, #ps do
    local pr = ps[i]
    pr.t = pr.t + dt
    if pr.update then pr:update(dt) end
    local sp = math.sqrt(pr.vx * pr.vx + pr.vy * pr.vy)
    local steps = math.max(1, math.ceil(sp * dt / 14))
    for _ = 1, steps do
      pr.x = pr.x + pr.vx * dt / steps pr.y = pr.y + pr.vy * dt / steps
      if self:blocked(pr.x, pr.y, 3) and not pr.ghost then
        pr.dead = true
        FX.sparks(pr.x, pr.y, pr.color, 4)
        if pr.onWall then pr:onWall() end
        break
      end
      Combat.projectileCheck(self, pr)
      if pr.dead then break end
    end
    if pr.t > pr.life then pr.dead = true if pr.onExpire then pr:onExpire() end end
    if pr.trail and not pr.dead and math.random() < 0.7 then
      FX.emit({x = pr.x, y = pr.y, life = 0.25, s0 = (pr.size or 14) * 0.9, s1 = 2, r = pr.color[1], g = pr.color[2], b = pr.color[3], a0 = 0.6})
    end
  end
  U.remove_if(ps, function(pr) return pr.dead end)
  -- zones
  local zs = self.zones
  for i = 1, #zs do Combat.updateZone(self, zs[i], dt) end
  U.remove_if(zs, function(z) return z.dead end)
  -- pickups
  for i = 1, #self.pickups do Combat.updatePickup(self, self.pickups[i], dt) end
  U.remove_if(self.pickups, function(pk) return pk.dead end)
  -- structs
  for i = 1, #self.structs do local s = self.structs[i] if s.update then s:update(dt) end end
  -- hazards on player
  if p and not p.dead and self:inHazard(p.x, p.y) then
    self.hazardTick = self.hazardTick - dt
    if self.hazardTick <= 0 then
      self.hazardTick = 0.6
      Combat.hazardHit(self, p)
    end
  end
end

-- ===== rendering =====
function W:buildFloor()
  local TS = W.TS
  if not floorCanvas then floorCanvas = lg.newCanvas(640, 360) floorCanvas:setFilter("nearest", "nearest") end
  lg.push("all")
  lg.setCanvas(floorCanvas)
  lg.origin()
  lg.clear(0, 0, 0, 1)
  lg.scale(0.5)
  lg.setColor(1, 1, 1, 1)
  local rr = U.rng(7 + #self.tileset * 13)
  local ts = self.tileset
  for r = 0, W.ROWS - 1 do
    for c = 0, W.COLS - 1 do
      local x, y = c * TS, W.OY + r * TS
      local border = (r == 0 or r == W.ROWS - 1 or c == 0 or c == W.COLS - 1)
      if border then
        A.draw((r == 0) and ("wallface." .. ts) or ("wall." .. ts), x, y, 0, 1, 1, 0, 0)
      else
        if self.wallc[r][c] then A.draw("wallface." .. ts, x, y, 0, 1, 1, 0, 0)
          lg.setBlendMode("add") lg.setColor(0.16, 0.14, 0.16, 1) lg.rectangle("fill", x, y, TS, TS) lg.setBlendMode("alpha")      -- lift the block off the floor
          lg.setColor(0, 0, 0, 0.55) lg.rectangle("fill", x, y + TS, TS, 8) lg.rectangle("fill", x + TS - 4, y, 4, TS) lg.rectangle("fill", x, y, 4, TS)
          lg.setColor(1, 1, 1, 0.35) lg.rectangle("fill", x + 4, y, TS - 8, 2)
          lg.setColor(1, 1, 1, 1)
        elseif self.haz[r][c] then A.draw("haz." .. (ts == "hub" and "grove" or ts), x, y, 0, 1, 1, 0, 0)
        else A.draw("floor." .. ts .. "." .. rr:random(0, 3), x, y, 0, 1, 1, 0, 0) end
      end
    end
  end
  -- inner shadow along walls
  for i = 0, 5 do
    lg.setColor(0, 0, 0, 0.30 - i * 0.05)
    lg.rectangle("fill", TS, W.OY + TS + i * 8, (W.COLS - 2) * TS, 8)
    lg.rectangle("fill", TS + i * 8, W.OY + TS, 8, (W.ROWS - 2) * TS)
    lg.rectangle("fill", W.COLS * TS - TS - (i + 1) * 8, W.OY + TS, 8, (W.ROWS - 2) * TS)
    lg.rectangle("fill", TS, W.OY + (W.ROWS - 1) * TS - (i + 1) * 8, (W.COLS - 2) * TS, 8)
  end
  lg.setCanvas()
  lg.pop()
  self.floorDirty = false
end

local drawList = {}
function W:draw(camx, camy, noTop)
  if self.floorDirty then self:buildFloor() end
  lg.setColor(1, 1, 1, 1)
  lg.push()
  lg.scale(2)  -- floor canvas is 640x360
  lg.draw(floorCanvas, 0, 0)
  lg.pop()
  FX.drawEffects("ground")
  -- zones (ground)
  local Combat = require("src.game.combat")
  for i = 1, #self.zones do Combat.drawZone(self, self.zones[i]) end
  -- y-sorted
  local n = 0
  local function add(y, obj, kind) n = n + 1 local d = drawList[n] if not d then d = {} drawList[n] = d end d.y, d.o, d.k = y, obj, kind end
  for i = 1, #self.props do local p = self.props[i] add(p.y, p, 1) end
  for i = 1, #self.structs do local s = self.structs[i] add(s.y, s, 2) end
  for i = 1, #self.pickups do local pk = self.pickups[i] add(pk.y + 1, pk, 3) end
  for i = 1, #self.enemies do local e = self.enemies[i] add(e.y, e, 4) end
  for i = 1, #self.allies do local a = self.allies[i] add(a.y, a, 4) end
  if self.player then add(self.player.y, self.player, 4) end
  for i = n + 1, #drawList do drawList[i] = nil end
  table.sort(drawList, function(a, b) return a.y < b.y end)
  for i = 1, n do
    local d = drawList[i]
    if d.k == 1 then lg.setColor(1, 1, 1, 1) A.draw(d.o.spr, d.o.x, d.o.y, 0, 1, 1)
    elseif d.k == 2 then d.o:draw()
    elseif d.k == 3 then Combat.drawPickup(self, d.o)
    else d.o:draw() end
  end
  for i = 1, #self.projectiles do Combat.drawProjectile(self.projectiles[i]) end
  if not noTop then self:drawTop() end
  lg.setColor(1, 1, 1, 1)
end

-- unlit layer: spell effects and particles shine over the darkness
function W:drawTop()
  FX.drawEffects("top")
  FX.drawParticles()
  lg.setColor(1, 1, 1, 1)
end

return W
