-- The central hub: walkable, with stations for every meta system.
local U = require("src.core.util")
local A = require("src.core.assets")
local FX = require("src.core.fx")
local AU = require("src.core.audio")
local I = require("src.core.input")
local save = require("src.core.save")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local Hud = require("src.ui.hud")
local Scene = require("src.game.scene")
local Run = require("src.game.run")
local Enemy = require("src.game.enemy")
local Rooms = require("src.data.rooms")
local Classes = require("src.data.classes")
local Evolution = require("src.game.evolution")
local lg = love.graphics

local H = {name = "hub"}

function H:enter()
  self.t = 0
  AU.play("hub", nil)
  AU.setCombat(false)
  if not save.data.classUnlocked[save.data.class] or not Classes[save.data.class] then save.data.class = "prophet" end
  self:build()
  local pend = Evolution.pending()
  if pend and not (os.getenv("RUNEBORN_TEST") and os.getenv("RB_NOASCEND")) then State.push("ascend", pend) end
end

function H:build(px, py)
  local cls = save.data.class
  if not save.data.classUnlocked[cls] or not Classes[cls] then cls = "prophet" save.data.class = cls end
  self.run = Run.new(cls, "grove", {hub = true})
  self.run.hub = true
  self.sc = Scene.new(self.run, {region = "hub", tileset = "hub", layout = Rooms.hub[1], seed = 5, hub = true, px = px or 640, py = py or 520})
  local sc = self.sc
  local w = sc.world
  w.noDamage = true
  local function station(x, y, spr, label, state, glow, extra)
    local st = {x = x, y = y, spr = spr, label = label, glow = glow, range = 80, py = -10,
      use = function() AU.sfx("menu_select", 0.7) State.push(state, self.run, extra or {hub = true}) end}
    return sc:addStation(st)
  end
  station(640, 170, "s.gate", "Descend into the Depths", "regions", {0.7, 0.4, 1}, {hub = true}).scale = 1.2
  station(210, 260, "s.anvil", "Blacksmith", "gear", {1, 0.6, 0.3}, {hub = true, tab = "smith"})
  station(350, 200, "s.chest", "Equipment & Inventory", "gear", {1, 0.85, 0.4}, {hub = true, tab = "equip"})
  station(950, 230, "s.altar", "Rune Altar", "altar", {0.6, 0.5, 1})
  station(1090, 340, "s.mirror", "Form, Skills & Weapon", "select", {0.6, 0.9, 1}, {hub = true, tab = "class"})
  station(190, 490, "s.crystal", "Ultimate Sanctum", "select", {1, 0.6, 0.9}, {hub = true, tab = "ult"})
  station(1080, 540, "s.shrine", "Upgrade Shrine", "upgrades", {0.5, 1, 0.7})
  station(480, 560, "s.book", "Lore & Codex", "lore", {1, 0.9, 0.6})
  sc:addStation({x = 360, y = 560, spr = "s.brazier", glow = {1, 0.6, 0.3}, enabled = function() return false end})
  sc:addStation({x = 800, y = 560, spr = "s.brazier", glow = {1, 0.6, 0.3}, enabled = function() return false end})
  -- training dummies
  for i, pos in ipairs({{760, 470}, {860, 500}}) do
    local d = Enemy.new(w, "dummy", pos[1], pos[2], {spawnDelay = 0})
    d.noLoot = true d.dummy = true
    w:addEnemy(d)
  end
  w.run = self.run
end

function H:resume()
  -- loadout/class may have changed: rebuild the player but keep the position
  local p = self.sc and self.sc.player
  self:build(p and p.x, p and p.y)
  AU.play("hub", nil)
end

function H:update(dt)
  self.t = self.t + dt
  self.sc:update(dt)
  local p = self.sc.player
  -- keep dummies alive
  if I.pressed("pause") then State.push("pause", self.run, nil) return end
  if I.pressed("map") then State.push("gear", self.run, {hub = true, tab = "equip"}) return end
  -- refill ultimate in the hub so abilities can be tried
  if p.ultMeter < p.st.ultCost then p.ultMeter = math.min(100, p.ultMeter + dt * 12) end
  p.hp = math.min(p.maxhp, p.hp + dt * 40)
end

function H:draw()
  self.sc:draw()
  local p = self.sc.player
  Hud.draw(self.sc, {title = "The Hollow Hearth", sub = "Soul Shards: " .. save.data.shards, hint = "Walk to a station and press " .. I.label("interact") .. "   -   Try your build on the dummies"})
  for _, e in ipairs(self.sc.world.enemies) do
    if e.dummy and e.dps and e.hp < e.maxhp then UI.text(string.format("%.0f dps", e.dps), e.x - 50, e.y - 90, 20, UI.gold, "center", 100) end
  end
end

return H
