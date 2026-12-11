-- Branching dungeon map: choose the next room.
local U = require("src.core.util")
local A = require("src.core.assets")
local AU = require("src.core.audio")
local I = require("src.core.input")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local D = require("src.game.dungeon")
local Enemies = require("src.data.enemies")
local lg = love.graphics

local M = {name = "map"}
local NODE_ICON = {combat = "icon.n_combat", elite = "icon.n_elite", shop = "icon.n_shop", heal = "icon.n_heal", treasure = "icon.n_treasure", boss = "icon.n_boss"}
local NODE_NAME = {combat = "Skirmish", elite = "Elite Encounter", shop = "Merchant", heal = "Sanctuary", treasure = "Treasure Vault", boss = "BOSS"}
local NODE_DESC = {combat = "Fight a group of enemies for a reward.", elite = "A dangerous elite guards a rare reward and a relic.", shop = "Spend coins on gear, relics and potions.",
  heal = "Rest at a shrine and recover health.", treasure = "An unguarded vault. Free loot.", boss = "The region's guardian awaits."}
local REWARD_NAME = {boon = "Boon", gear = "Equipment", coins = "Coins", rune = "Rune", elite = "Rare Gear + Relic"}

function M:enter(run)
  self.run = run
  if not run.map then run.map = D.generate(run.regionIdx, run.rng) run.cur = nil end
  self.map = run.map
  local layerIdx = run.cur and (run.cur.layer + 1) or 1
  self.layerIdx = layerIdx
  self.options = run.cur and run.cur.edges or self.map.layers[1]
  self.sel = 1
  self.t = 0
  self.grace = 0.25
  local reg = Enemies.region[run.region]
  AU.play(reg.amb, nil)
  run.hp = run.hp or nil
end

function M:update(dt)
  self.t = self.t + dt
  if self.grace > 0 then self.grace = self.grace - dt return end
  local n = #self.options
  if I.menu("dpup") or I.menu("dpleft") then self.sel = (self.sel - 2) % n + 1 AU.sfx("menu_move", 0.5) end
  if I.menu("dpdown") or I.menu("dpright") then self.sel = self.sel % n + 1 AU.sfx("menu_move", 0.5) end
  if I.confirm() then
    local node = self.options[self.sel]
    self.run.cur = node
    AU.sfx("menu_select", 0.8)
    State.switch("room", self.run, node)
  end
  if I.btnPressed("back") or I.pressed("map") then State.push("gear", self.run, {inRun = true}) end
  if I.btnPressed("start") then State.push("pause", self.run, nil) end
end

local function nodePos(l, i, n)
  local x = 150 + (l - 1) * 150
  local span = 440
  local y = 360 + ((i - 0.5) / n - 0.5) * span
  if n == 1 then y = 360 end
  return x, y
end

function M:draw()
  local reg = Enemies.region[self.run.region]
  UI.backdrop(0.016, reg.color)
  UI.title(reg.name, 0, 18, 46, reg.color)
  UI.text("Choose your path", 0, 78, 24, UI.dim, "center", 1280)
  local layers = self.map.layers
  -- edges
  for l = 1, #layers - 1 do
    for i, n in ipairs(layers[l]) do
      local x1, y1 = nodePos(l, i, #layers[l])
      for _, e in ipairs(n.edges) do
        local j = e.idx
        local x2, y2 = nodePos(l + 1, j, #layers[l + 1])
        local lit = (self.run.cur == n and self.options[self.sel] == e)
        local passed = n.visited
        lg.setLineWidth(lit and 5 or 3)
        lg.setColor(lit and 1 or 0.5, lit and 0.85 or 0.4, lit and 0.4 or 0.6, lit and 1 or 0.5)
        lg.line(x1, y1, x2, y2)
      end
    end
  end
  lg.setLineWidth(1)
  local cur = self.run.cur
  for l, nodes in ipairs(layers) do
    for i, n in ipairs(nodes) do
      local x, y = nodePos(l, i, #nodes)
      local isOpt, selIdx
      for k, o in ipairs(self.options) do if o == n then isOpt = true selIdx = k end end
      local sel = isOpt and selIdx == self.sel
      local s = (n.type == "boss") and 1.15 or 0.9
      lg.setColor(1, 1, 1, 1)
      if l < self.layerIdx then lg.setColor(0.4, 0.4, 0.5, 0.6) elseif not isOpt then lg.setColor(0.8, 0.8, 0.9, 0.75) end
      if n == cur then lg.setColor(1, 0.9, 0.5, 1) end
      if sel then
        lg.setBlendMode("add") lg.setColor(1, 0.85, 0.4, 0.5 + 0.2 * math.sin(self.t * 6)) A.drawC("glow", x, y, 0, 1.4, 1.4) lg.setBlendMode("alpha") lg.setColor(1, 1, 1, 1)
      end
      A.drawC(NODE_ICON[n.type], x, y, 0, s * (sel and 1.15 or 1), s * (sel and 1.15 or 1))
    end
  end
  -- info panel
  local node = self.options[self.sel]
  UI.panel(840, 150, 400, 400, {color = reg.color})
  UI.text(NODE_NAME[node.type], 860, 166, 34, UI.gold, "center", 360, "fancy")
  A.drawC(NODE_ICON[node.type], 1040, 270, 0, 1.4, 1.4)
  UI.text(NODE_DESC[node.type], 870, 340, 22, UI.white, "center", 340)
  if node.reward then UI.text("Reward: " .. (REWARD_NAME[node.reward] or node.reward), 860, 450, 24, {0.7, 1, 0.8}, "center", 360) end
  UI.text("Room " .. node.layer .. " of " .. (#layers), 860, 500, 20, UI.dim, "center", 360)
  -- run summary
  UI.text(string.format("Coins %d   Shards %d   Potions %d", self.run.coins, self.run.shards, self.run.potions), 0, 640, 24, UI.gold, "center", 1280)
  UI.prompts({{"A", "Enter"}, {"B", "Equipment"}, {"START", "Pause"}})
end

return M
