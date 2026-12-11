-- Merchant overlay
local A = require("src.core.assets")
local AU = require("src.core.audio")
local I = require("src.core.input")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local Loot = require("src.game.loot")
local Items = require("src.data.items")
local Runes = require("src.data.runes")
local Run = require("src.game.run")
local lg = love.graphics

local S = {name = "shop", overlay = true}

function S:enter(run, node, player)
  self.run, self.node, self.player = run, node, player
  self.stock = node.stock
  self.menu = UI.menu(#self.stock, 4)
end

function S:update(dt)
  local r = self.menu:update(dt)
  if r == "back" then State.pop() return end
  if r == "confirm" then
    local s = self.stock[self.menu.sel]
    local run, p = self.run, self.player
    if s.sold then AU.sfx("error", 0.5) return end
    if run.coins < s.price then AU.sfx("error", 0.7) run.banner = {text = "Not enough coins", color = {1, 0.4, 0.4}, t = 1.5} return end
    run.coins = run.coins - s.price
    s.sold = true
    AU.sfx("buy", 1)
    if s.kind == "item" then run:giveItem(s.item)
    elseif s.kind == "relic" then run:addRelic(s.relic.id)
    elseif s.kind == "potion" then run.potions = run.potions + 1 s.sold = false s.price = math.floor(s.price * 1.35)
    elseif s.kind == "heal" then p:heal(p.maxhp * 0.35) s.sold = false s.price = math.floor(s.price * 1.5)
    elseif s.kind == "rune" then run:addRune(s.rune) end
  end
end

function S:draw()
  UI.dim_(0.7)
  UI.title("Wandering Merchant", 0, 24, 48)
  UI.text("Coins: " .. self.run.coins, 0, 84, 28, UI.gold, "center", 1280)
  local cols = 4
  local cw, ch = 280, 200
  for i, s in ipairs(self.stock) do
    local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
    local x, y = 80 + c * (cw + 20), 130 + r * (ch + 16)
    local sel = i == self.menu.sel
    local name, sub, col, icon = "", "", UI.white, nil
    if s.kind == "item" then
      name = s.item.name col = Items.rarity[s.item.rarity].color sub = Items.rarity[s.item.rarity].name .. " " .. Items.slotName[s.item.slot]
      icon = s.item.slot == "weapon" and ("icon.w_" .. s.item.kind) or Items.slotIcon[s.item.slot]
    elseif s.kind == "relic" then name, sub, col, icon = s.relic.name, "Relic", {1, 0.8, 0.4}, "icon.relic"
    elseif s.kind == "potion" then name, sub, col, icon = "Healing Potion", "Restores 40% health", {1, 0.4, 0.5}, "icon.potion"
    elseif s.kind == "heal" then name, sub, col, icon = "Restorative Draught", "Heal 35% now", {0.5, 1, 0.6}, "icon.heart"
    elseif s.kind == "rune" then name, sub, col, icon = Runes.def[s.rune].name, "Rune", Runes.def[s.rune].color, "ricon." .. s.rune end
    UI.panel(x, y, cw, ch, {color = col, alpha = sel and 1 or 0.8})
    lg.setColor(1, 1, 1, s.sold and 0.3 or 1)
    A.drawC(icon, x + 50, y + 62, 0, 0.9, 0.9)
    UI.text(name, x + 92, y + 16, 22, col, "left", cw - 100)
    UI.text(sub, x + 92, y + 70, 16, UI.dim, "left", cw - 100)
    UI.text(s.sold and "SOLD" or (s.price .. " coins"), x, y + ch - 42, 26, s.sold and UI.dim or (self.run.coins >= s.price and UI.gold or UI.red), "center", cw)
  end
  -- details for the selected item
  local s = self.stock[self.menu.sel]
  UI.panel(80, 560, 1120, 100, {alpha = 0.9})
  local txt = ""
  if s.kind == "item" then txt = table.concat(Loot.describe(s.item), "   |   ")
  elseif s.kind == "relic" then txt = s.relic.desc
  elseif s.kind == "rune" then txt = Runes.def[s.rune].desc((self.run.runes[s.rune] or 0) + 1) end
  UI.text(txt, 100, 576, 20, UI.white, "left", 1080)
  UI.prompts({{"A", "Buy"}, {"B", "Leave"}})
end

return S
