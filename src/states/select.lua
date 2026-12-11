-- Class, starting weapon and ultimate selection (with unlocks and ultimate upgrades).
local A = require("src.core.assets")
local AU = require("src.core.audio")
local I = require("src.core.input")
local save = require("src.core.save")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local Classes = require("src.data.classes")
local Weapons = require("src.data.weapons")
local Ults = require("src.data.ults")
local Puppet = require("src.game.puppet")
local lg = love.graphics

local S = {name = "select", overlay = true}
local TABS = {"class", "weapon", "ult"}
local TABNAME = {class = "Class", weapon = "Weapon", ult = "Ultimate"}
local WEAPON_COST = {sword = 0, greatsword = 0, dagger = 0, scythe = 0, axe = 250, spear = 250, staff = 350}
local WEAPON_ORDER = {"sword", "greatsword", "dagger", "axe", "spear", "scythe", "staff"}
local ULT_UPGRADE = {200, 360, 600}  -- cost to reach level 2, 3, 4
local MAXULT = 4

function S:enter(run, o)
  self.o = o or {}
  self.tab = self.o.tab or "class"
  self.t = 0
  self.msg, self.msgT = nil, 0
  self:rebuild()
end

function S:rebuild()
  local n = self.tab == "class" and #Classes.order or (self.tab == "weapon" and #WEAPON_ORDER or #Ults.order)
  self.menu = UI.menu(n, self.tab == "ult" and 3 or 1)
end

function S:cls() return save.data.class end

function S:update(dt)
  self.t = self.t + dt
  if self.msgT > 0 then self.msgT = self.msgT - dt end
  if I.btnPressed("rightshoulder") then local i = 1 for k, v in ipairs(TABS) do if v == self.tab then i = k end end self.tab = TABS[i % #TABS + 1] self:rebuild() AU.sfx("menu_move", 0.5) end
  if I.btnPressed("leftshoulder") then local i = 1 for k, v in ipairs(TABS) do if v == self.tab then i = k end end self.tab = TABS[(i - 2) % #TABS + 1] self:rebuild() AU.sfx("menu_move", 0.5) end
  local r = self.menu:update(dt)
  if r == "back" then save.save() State.pop() return end
  local sel = self.menu.sel
  if self.tab == "class" then
    if r == "confirm" then
      local id = Classes.order[sel]
      if save.data.classUnlocked[id] then save.data.class = id AU.sfx("equip", 0.9) else AU.sfx("error", 0.5) end
    end
  elseif self.tab == "weapon" then
    local id = WEAPON_ORDER[sel]
    if r == "confirm" then
      if not save.data.weaponUnlocked[id] then
        local c = WEAPON_COST[id]
        if save.data.shards >= c then save.data.shards = save.data.shards - c save.data.weaponUnlocked[id] = true AU.sfx("upgrade", 1)
        else AU.sfx("error", 0.5) self.msg, self.msgT = "Not enough shards", 2 end
      else
        save.data.weaponChoice[self:cls()] = id
        -- swap the equipped starter weapon for a fresh one of the chosen kind
        local Run = require("src.game.run")
        local Loot = require("src.game.loot")
        local eq = Run.loadout(self:cls())
        if not eq.weapon or eq.weapon.rarity == 1 then
          local it = Loot.newItem(nil, {slot = "weapon", kind = id, rarity = 1, ilvl = 1})
          it.name = "Starter " .. Weapons[id].short
          table.insert(save.data.stash, it)
          Run.equip(self:cls(), it)
        end
        AU.sfx("equip", 0.9)
      end
    end
  else
    local id = Ults.order[sel]
    local d = Ults.def[id]
    if r == "confirm" then
      if not save.data.ultUnlocked[id] then
        if save.data.shards >= d.unlock then save.data.shards = save.data.shards - d.unlock save.data.ultUnlocked[id] = true save.data.ultLevel[id] = 1 AU.sfx("rune_combo", 1)
        else AU.sfx("error", 0.5) self.msg, self.msgT = "Not enough shards", 2 end
      else save.data.ultChoice[self:cls()] = id AU.sfx("equip", 0.9) end
    end
    if I.btnPressed("x") and save.data.ultUnlocked[id] then
      local lv = save.data.ultLevel[id] or 1
      if lv >= MAXULT then AU.sfx("error", 0.5)
      else
        local c = ULT_UPGRADE[lv]
        if save.data.shards >= c then save.data.shards = save.data.shards - c save.data.ultLevel[id] = lv + 1 AU.sfx("upgrade", 1)
        else AU.sfx("error", 0.5) self.msg, self.msgT = "Not enough shards", 2 end
      end
    end
  end
end

function S:draw()
  UI.dim_(0.93)
  -- tabs
  local x = 340
  for _, t in ipairs(TABS) do
    local on = t == self.tab
    UI.text(TABNAME[t], x, 22, on and 34 or 26, on and UI.gold or UI.dim, "center", 200, "fancy")
    if on then lg.setColor(1, 0.85, 0.4, 1) lg.rectangle("fill", x + 30, 66, 140, 3) end
    x = x + 210
  end
  UI.text("L1 / R1", 340, 30, 18, UI.dim)
  A.drawC("icon.shard", 1090, 44, 0, 0.5, 0.5)
  UI.text(tostring(save.data.shards), 1115, 28, 28, {0.8, 0.6, 1})
  local cur = save.data.class
  if self.tab == "class" then
    local list = {}
    for i, id in ipairs(Classes.order) do list[i] = {label = Classes[id].name, value = (cur == id) and "ACTIVE" or (save.data.classUnlocked[id] and "" or "LOCKED"), vcolor = save.data.classUnlocked[id] and UI.green or UI.red, disabled = not save.data.classUnlocked[id]} end
    UI.drawList(list, self.menu, 60, 100, 440, 66, 28)
    local id = Classes.order[self.menu.sel]
    local c = Classes[id]
    UI.panel(540, 100, 680, 540, {color = c.color})
    lg.setBlendMode("add") lg.setColor(c.color[1], c.color[2], c.color[3], 0.3) A.drawC("glow", 760, 340, 0, 4, 3) lg.setBlendMode("alpha") lg.setColor(1, 1, 1, 1)
    Puppet.draw(c.rig, 760, 390, {t = self.t, state = (math.floor(self.t / 3) % 2 == 0) and "idle" or "victory", sc = 2.6, face = 1, speed = 0})
    UI.text(c.name, 950, 124, 26, c.color, "left", 265, "fancy")
    UI.text(c.desc, 960, 180, 20, UI.white, "left", 250)
    if not save.data.classUnlocked[id] then UI.text("LOCKED - " .. (c.unlockHint or ""), 960, 505, 19, UI.red, "left", 250) end
    UI.text(c.passive, 960, 360, 20, {1, 0.9, 0.6}, "left", 250)
    UI.text("Weapon: " .. Weapons[save.data.weaponChoice[id] or c.weapon].short, 570, 560, 22, UI.dim)
    UI.text("Ultimate: " .. Ults.def[save.data.ultChoice[id] or c.ult].name, 570, 590, 22, UI.dim)
  elseif self.tab == "weapon" then
    local list = {}
    for i, id in ipairs(WEAPON_ORDER) do
      local un = save.data.weaponUnlocked[id]
      list[i] = {label = Weapons[id].name, value = un and ((save.data.weaponChoice[cur] or Classes[cur].weapon) == id and "STARTING" or "") or (WEAPON_COST[id] .. " shards"), vcolor = un and UI.green or UI.gold}
    end
    UI.drawList(list, self.menu, 60, 100, 560, 62, 24)
    local id = WEAPON_ORDER[self.menu.sel]
    local w = Weapons[id]
    UI.panel(660, 100, 560, 540, {color = {1, 0.7, 0.4}})
    A.drawC(w.icon, 940, 220, 0, 2, 2)
    UI.text(w.name, 680, 300, 30, UI.gold, "center", 520, "fancy")
    UI.text(w.desc, 690, 350, 22, UI.white, "left", 500)
    if w.paths then UI.text("Enhancements:\n- " .. table.concat(w.paths, "\n- "), 690, 460, 18, {0.7, 0.9, 1}, "left", 500) end
    UI.text("Starting weapon for " .. Classes[cur].name .. ". Found weapons can be equipped freely.", 690, 580, 16, UI.dim, "left", 500)
  else
    local d = Ults.def[Ults.order[self.menu.sel]]
    local cw, ch = 360, 70
    for i, id in ipairs(Ults.order) do
      local ud = Ults.def[id]
      local c, r = (i - 1) % 3, math.floor((i - 1) / 3)
      local x0, y0 = 50 + c * (cw + 12), 100 + r * (ch + 10)
      local un = save.data.ultUnlocked[id]
      local sel = i == self.menu.sel
      UI.panel(x0, y0, cw, ch, {color = ud.c1, alpha = sel and 1 or 0.75})
      lg.setColor(1, 1, 1, un and 1 or 0.3)
      A.drawC("ug." .. id .. ".a", x0 + 35, y0 + 35, 0, 0.18, 0.18)
      UI.text(ud.name, x0 + 70, y0 + 6, 21, un and ud.c1 or UI.dim, "left", cw - 80)
      local tag = (save.data.ultChoice[cur] or Classes[cur].ult) == id and "EQUIPPED  Lv" .. (save.data.ultLevel[id] or 1) or (un and ("Lv " .. (save.data.ultLevel[id] or 1)) or (ud.unlock .. " shards"))
      UI.text(tag, x0 + 70, y0 + 36, 18, un and UI.green or UI.gold, "left", cw - 80)
    end
    local id = Ults.order[self.menu.sel]
    local ud = Ults.def[id]
    UI.panel(50, 470, 1180, 170, {color = ud.c1})
    UI.text(ud.name, 70, 478, 30, ud.c1, "left", 600, "fancy")
    UI.text(ud.desc, 70, 520, 22, UI.white, "left", 700)
    local lv = save.data.ultLevel[id] or 1
    if save.data.ultUnlocked[id] then
      UI.text("Level " .. lv .. "/" .. MAXULT .. (lv < MAXULT and ("   -   X: upgrade for " .. ULT_UPGRADE[lv] .. " shards") or "   (max)"), 70, 580, 22, UI.gold)
    end
    lg.setColor(1, 1, 1, 1)
    A.drawC("ug." .. id .. ".a", 1080, 555, self.t * 0.4, 0.5, 0.5)
    A.drawC("ug." .. id .. ".b", 1080, 555, -self.t * 0.6, 0.5, 0.5)
  end
  if self.msgT > 0 then UI.text(self.msg, 0, 646, 24, UI.red, "center", 1280) end
  UI.prompts({{"A", "Select / Unlock"}, self.tab == "ult" and {"X", "Upgrade"} or {"L1/R1", "Tab"}, {"B", "Back"}}, 684)
end

return S
