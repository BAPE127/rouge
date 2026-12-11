-- Equipment, inventory and blacksmith.
local U = require("src.core.util")
local A = require("src.core.assets")
local AU = require("src.core.audio")
local I = require("src.core.input")
local save = require("src.core.save")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local Items = require("src.data.items")
local Loot = require("src.game.loot")
local Run = require("src.game.run")
local Stats = require("src.game.stats")
local Classes = require("src.data.classes")
local lg = love.graphics

local G = {name = "gear"}
local MAXENH = 10

function G:enter(run, o)
  self.run, self.o = run, o or {}
  self.class = (run and not run.hub and run.class) or save.data.class
  self.tab = self.o.tab or "equip"
  self.focus = "slots"
  self.slotMenu = UI.menu(#Items.slots, 1)
  self.list = {}
  self.itemMenu = UI.menu(0, 1)
  self.smithMenu = UI.menu(0, 1)
  self.msg = nil
  self.msgT = 0
  self:refreshList()
  self.grace = 0.2
  self.overlay = nil
end

function G:slot() return Items.slots[self.slotMenu.sel] end

function G:refreshList()
  local slot = self:slot()
  self.list = {}
  for _, it in ipairs(save.data.stash) do if it.slot == slot then self.list[#self.list + 1] = it end end
  table.sort(self.list, function(a, b) return Loot.itemScore(a) > Loot.itemScore(b) end)
  self.itemMenu:setN(#self.list)
  self.all = {}
  for _, it in ipairs(save.data.stash) do self.all[#self.all + 1] = it end
  table.sort(self.all, function(a, b) if a.rarity ~= b.rarity then return a.rarity > b.rarity end return Loot.itemScore(a) > Loot.itemScore(b) end)
  self.smithMenu:setN(#self.all)
end

function G:equipped(slot)
  local eq = Run.loadout(self.class)
  return eq[slot]
end

function G:say(t) self.msg = t self.msgT = 2 end

function G:applyEquip(it)
  Run.equip(self.class, it)
  local run = self.run
  if run and not run.hub and run.class == self.class then
    run.equipped[it.slot] = it
    if it.slot == "weapon" then run.weaponKind = it.kind if run.player then run.player.comboIdx = 0 end end
    if run.player then run.player:refresh() end
  end
  AU.sfx("equip", 0.9)
end

function G:update(dt)
  if self.msgT > 0 then self.msgT = self.msgT - dt end
  if I.btnPressed("leftshoulder") or I.btnPressed("rightshoulder") then
    if self.o.hub then self.tab = (self.tab == "equip") and "smith" or "equip" AU.sfx("menu_move", 0.5) end
  end
  if self.tab == "equip" then
    if self.focus == "slots" then
      local r, moved = self.slotMenu:update(dt)
      if moved then self:refreshList() self.itemMenu.sel = 1 end
      if r == "back" then State.pop() return end
      if r == "confirm" then if #self.list > 0 then self.focus = "items" self.itemMenu.grace = 0.15 else AU.sfx("error", 0.4) end end
      if I.btnPressed("x") then
        local s = self:slot()
        if self:equipped(s) and s ~= "weapon" then Run.unequip(self.class, s) if self.run and not self.run.hub then self.run.equipped[s] = nil if self.run.player then self.run.player:refresh() end end AU.sfx("menu_back", 0.6) end
      end
    else
      local r = self.itemMenu:update(dt)
      if r == "back" then self.focus = "slots" self.slotMenu.grace = 0.15 return end
      if r == "confirm" then
        local it = self.list[self.itemMenu.sel]
        if it then self:applyEquip(it) self.focus = "slots" self.slotMenu.grace = 0.15 end
      end
    end
  else
    local r = self.smithMenu:update(dt)
    if r == "back" then State.pop() return end
    local it = self.all[self.smithMenu.sel]
    if it then
      if r == "confirm" then
        if (it.enh or 0) >= MAXENH then self:say("Already at maximum enhancement") AU.sfx("error", 0.5)
        else
          local em, sh = Loot.upgradeCost(it)
          if save.data.embers >= em and save.data.shards >= sh then
            save.data.embers = save.data.embers - em save.data.shards = save.data.shards - sh
            it.enh = (it.enh or 0) + 1
            AU.sfx("upgrade", 1) self:say(it.name .. " +" .. it.enh)
            save.save()
          else AU.sfx("error", 0.6) self:say("Not enough embers or shards") end
        end
      end
      if I.btnPressed("x") then
        if Run.isEquipped(it) then self:say("Unequip it first") AU.sfx("error", 0.5)
        else
          local v = Loot.salvageValue(it)
          for i, s in ipairs(save.data.stash) do if s == it then table.remove(save.data.stash, i) break end end
          save.data.embers = save.data.embers + v
          AU.sfx("armor_break", 0.8) self:say("Salvaged for " .. v .. " embers")
          self:refreshList()
        end
      end
    end
  end
end

local function itemPanel(it, x, y, w, cmp)
  local rd = Items.rarity[it.rarity]
  UI.panel(x, y, w, 360, {color = rd.color})
  UI.text(it.name .. ((it.enh or 0) > 0 and (" +" .. it.enh) or ""), x + 12, y + 10, 26, rd.color, "left", w - 24, "fancy")
  UI.text(rd.name .. " " .. Items.slotName[it.slot] .. (it.kind and (" (" .. require("src.data.weapons")[it.kind].short .. ")") or "") .. "  -  ilvl " .. it.ilvl, x + 12, y + 46, 18, UI.dim, "left", w - 24)
  local yy = y + 76
  for _, l in ipairs(Loot.describe(it)) do
    UI.text(l, x + 14, yy, 19, UI.white, "left", w - 28)
    yy = yy + (UI.textW(l, 19) > w - 28 and 48 or 25)
  end
end

function G:draw()
  UI.backdrop(0.016, {0.3, 0.2, 0.5})
  UI.title(self.tab == "equip" and "EQUIPMENT" or "BLACKSMITH", 0, 14, 48)
  UI.text(Classes[self.class].name, 0, 70, 22, UI.dim, "center", 1280)
  UI.text("Embers " .. save.data.embers .. "    Shards " .. save.data.shards, 40, 28, 24, UI.gold)
  if self.o.hub then UI.text("L1/R1: switch tab", 1000, 30, 20, UI.dim, "right", 240) end
  if self.tab == "equip" then
    local list = {}
    for i, s in ipairs(Items.slots) do
      local it = self:equipped(s)
      list[i] = {label = Items.slotName[s], value = it and it.name or "- empty -", color = it and Items.rarity[it.rarity].color or nil, vcolor = it and Items.rarity[it.rarity].color or UI.dim}
    end
    UI.drawList(list, self.slotMenu, 30, 110, 560, 56, 22)
    -- set bonus summary
    local eq = Run.loadout(self.class)
    local counts = Stats.setCounts(eq)
    local y = 570
    for id, n in pairs(counts) do
      local sd = Items.set[id]
      UI.text(sd.name .. " (" .. n .. "/4)", 40, y, 20, sd.color) y = y + 24
    end
    -- right side: item list for slot
    UI.panel(610, 104, 640, 230, {alpha = 0.7})
    UI.text(self.focus == "items" and "Select an item to equip" or ("Owned: " .. #self.list), 620, 108, 20, UI.dim)
    local from = math.max(1, math.min(self.itemMenu.sel - 2, #self.list - 4))
    for i = from, math.min(#self.list, from + 4) do
      local it = self.list[i]
      local ry = 138 + (i - from) * 38
      local sel = self.focus == "items" and i == self.itemMenu.sel
      if sel then lg.setColor(0.5, 0.3, 0.8, 0.5) lg.rectangle("fill", 620, ry, 620, 34, 6, 6) end
      local eqd = Run.isEquipped(it)
      UI.text((eqd and "[E] " or "") .. it.name, 630, ry + 2, 22, Items.rarity[it.rarity].color, "left", 480)
      UI.text(Items.rarity[it.rarity].name, 1080, ry + 2, 18, UI.dim, "right", 150)
    end
    local show = (self.focus == "items" and self.list[self.itemMenu.sel]) or self:equipped(self:slot())
    if show then itemPanel(show, 610, 346, 640) end
    UI.prompts({{"A", self.focus == "slots" and "Browse" or "Equip"}, {"X", "Unequip"}, {"B", "Back"}})
  else
    local list = {}
    local from = math.max(1, math.min(self.smithMenu.sel - 6, #self.all - 11))
    for i = from, math.min(#self.all, from + 11) do
      local it = self.all[i]
      list[#list + 1] = {label = (Run.isEquipped(it) and "[E] " or "") .. it.name, color = Items.rarity[it.rarity].color, value = "+" .. (it.enh or 0), vcolor = UI.gold}
    end
    local m = {sel = self.smithMenu.sel - from + 1}
    UI.drawList(list, m, 30, 110, 560, 46, 22)
    local it = self.all[self.smithMenu.sel]
    if it then
      itemPanel(it, 610, 110, 640)
      local em, sh = Loot.upgradeCost(it)
      local txt = ((it.enh or 0) >= MAXENH) and "Fully enhanced" or string.format("Enhance to +%d: %d embers + %d shards", (it.enh or 0) + 1, em, sh)
      UI.text(txt, 610, 480, 24, (save.data.embers >= em and save.data.shards >= sh) and UI.green or UI.red, "center", 640)
      UI.text("Salvage value: " .. Loot.salvageValue(it) .. " embers", 610, 520, 22, UI.dim, "center", 640)
    else UI.text("Your stash is empty.", 610, 200, 26, UI.dim, "center", 640) end
    UI.prompts({{"A", "Enhance"}, {"X", "Salvage"}, {"B", "Back"}})
  end
  if self.msgT > 0 then UI.text(self.msg, 0, 630, 26, UI.gold, "center", 1280) end
end

return G
