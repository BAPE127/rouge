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
  if I.btnPressed("back") then State.push("gear", self.run, {inRun = true}) end
  if I.btnPressed("start") then State.push("pause", self.run, nil) end
end

local function nodePos(l, i, n)
  local x = 90 + (l - 1) * 118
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
  -- edges: dotted pixel trails (2px squares every 12px)
  local function trail(x1, y1, x2, y2, lit, passed)
    local dx, dy = x2 - x1, y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    local n = math.floor(len / 12)
    for k = 1, n - 1 do
      local f = k / n
      local px, py = math.floor((x1 + dx * f) / 2) * 2, math.floor((y1 + dy * f) / 2) * 2
      if lit then lg.setColor(1, 0.85, 0.4, 1) UI.R(px - 2, py - 2, 6, 6)
      else lg.setColor(passed and 0.5 or 0.45, passed and 0.45 or 0.32, passed and 0.4 or 0.3, 0.9) UI.R(px, py, 4, 4) end
    end
  end
  local layers = self.map.layers
  for l = 1, #layers - 1 do
    for i, n in ipairs(layers[l]) do
      local x1, y1 = nodePos(l, i, #layers[l])
      for _, e in ipairs(n.edges) do
        local x2, y2 = nodePos(l + 1, e.idx, #layers[l + 1])
        trail(x1, y1, x2, y2, (self.run.cur == n and self.options[self.sel] == e), n.visited)
      end
    end
  end
  local cur = self.run.cur
  local TILE = {combat = {0.55, 0.2, 0.15}, elite = {0.7, 0.3, 0.1}, shop = {0.5, 0.38, 0.12}, heal = {0.15, 0.45, 0.28}, treasure = {0.5, 0.36, 0.14}, boss = {0.7, 0.1, 0.18}}
  for l, nodes in ipairs(layers) do
    for i, n in ipairs(nodes) do
      local x, y = nodePos(l, i, #nodes)
      x, y = math.floor(x / 2) * 2, math.floor(y / 2) * 2
      local isOpt, selIdx
      for k, o in ipairs(self.options) do if o == n then isOpt = true selIdx = k end end
      local sel = isOpt and selIdx == self.sel
      local done = l < self.layerIdx
      local half = (n.type == "boss") and 36 or 28
      local c = TILE[n.type] or TILE.combat
      local dim = done and 0.35 or (isOpt and 1 or 0.6)
      -- pixel tile behind the icon: shadow, frame, body, lit top edge
      lg.setColor(0, 0, 0, 0.6) UI.notched(x - half + 3, y - half + 5, half * 2, half * 2, 6)
      lg.setColor(c[1] * 0.4 * dim, c[2] * 0.4 * dim, c[3] * 0.4 * dim, 1) UI.notched(x - half, y - half, half * 2, half * 2, 6)
      lg.setColor(c[1] * dim, c[2] * dim, c[3] * dim, 1) UI.notched(x - half + 4, y - half + 4, half * 2 - 8, half * 2 - 8, 4)
      lg.setColor(0.07, 0.04, 0.06, 1) UI.notched(x - half + 8, y - half + 8, half * 2 - 16, half * 2 - 16, 4)
      lg.setColor(math.min(1, c[1] * 1.6) * dim, math.min(1, c[2] * 1.6) * dim, math.min(1, c[3] * 1.6) * dim, 1) UI.R(x - half + 8, y - half + 2, half * 2 - 16, 2)
      if sel then
        local b = math.floor(self.t * 4) % 2 * 2                                          -- blinking corner brackets
        lg.setColor(1, 0.88, 0.45, 1)
        for _, sx in ipairs({-1, 1}) do for _, sy in ipairs({-1, 1}) do
          local cx, cy = x + sx * (half + 6 + b), y + sy * (half + 6 + b)
          UI.R(cx - (sx > 0 and 12 or 0), cy - (sy > 0 and 2 or 0), 12, 2) UI.R(cx - (sx > 0 and 2 or 0), cy - (sy > 0 and 12 or 0), 2, 12)
        end end
      end
      local a = done and 0.45 or (isOpt and 1 or 0.7)
      lg.setColor(a, a, a, 1)
      if n == cur then lg.setColor(1, 0.9, 0.5, 1) end
      A.drawC(NODE_ICON[n.type], x, y, 0, (n.type == "boss") and 1.5 or 1, nil)
      if done then lg.setColor(0.9, 0.85, 0.7, 1) UI.R(x + half - 14, y + half - 14, 10, 10) lg.setColor(0.1, 0.06, 0.06, 1) UI.R(x + half - 12, y + half - 8, 2, 2) UI.R(x + half - 10, y + half - 6, 2, 2) UI.R(x + half - 8, y + half - 10, 2, 2) end
      lg.setColor(1, 1, 1, 1)
    end
  end
  -- info panel
  local node = self.options[self.sel]
  UI.panel(840, 150, 400, 400, {color = reg.color})
  local V = node.variant and D.VARIANTS[node.variant]
  UI.text(V and V.name or NODE_NAME[node.type], 860, 166, 34, UI.gold, "center", 360, "fancy")
  A.drawC(NODE_ICON[node.type], 1040, 270, 0, 2, nil)
  UI.text(V and V.desc or NODE_DESC[node.type], 870, 340, 22, UI.white, "center", 340)
  if node.reward then UI.text("Reward: " .. (REWARD_NAME[node.reward] or node.reward), 860, 450, 24, {0.7, 1, 0.8}, "center", 360) end
  UI.text("Room " .. node.layer .. " of " .. (#layers), 860, 500, 20, UI.dim, "center", 360)
  -- run summary
  UI.text(string.format("Coins %d   Shards %d   Potions %d", self.run.coins, self.run.shards, self.run.potions), 0, 640, 24, UI.gold, "center", 1280)
  UI.prompts({{"A", "Enter"}, {"SELECT", "Equipment"}, {"START", "Pause"}})
end

return M
