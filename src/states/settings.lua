-- Settings and controller remapping
local AU = require("src.core.audio")
local I = require("src.core.input")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local save = require("src.core.save")
local lg = love.graphics

local S = {name = "settings", overlay = true}

local function pct(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end
local function onoff(v) return v and "ON" or "OFF" end

function S:enter()
  self.page = "main"
  self.items = {}
  self:build()
  self.menu = UI.menu(#self.items, 1)
  self.listening = nil
end

function S:build()
  local st = save.settings
  local function slider(label, key) return {label = label, get = function() return pct(st[key]) end, adj = function(d) st[key] = math.max(0, math.min(1, st[key] + d * 0.1)) end} end
  self.items = {
    slider("Master Volume", "master"), slider("Music Volume", "music"), slider("Effects Volume", "sfx"),
    {label = "Damage Numbers", get = function() return onoff(st.damageNumbers) end, adj = function(d) st.damageNumbers = not st.damageNumbers end},
    {label = "Screen Shake", get = function() return pct(st.screenShake) end, adj = function(d) st.screenShake = math.max(0, math.min(1, st.screenShake + d * 0.25)) end},
    {label = "Hit-Stop", get = function() return onoff(st.hitstop) end, adj = function(d) st.hitstop = not st.hitstop end},
    {label = "Screen Flashes", get = function() return onoff(st.flash) end, adj = function(d) st.flash = not st.flash end},
    {label = "Particle Detail", get = function() return ({"Low", "Medium", "High"})[st.particles] end, adj = function(d) st.particles = math.max(1, math.min(3, st.particles + d)) end},
    {label = "Show FPS", get = function() return onoff(st.showFps) end, adj = function(d) st.showFps = not st.showFps end},
    {label = "Swap A/B in menus", get = function() return onoff(st.swapAB) end, adj = function(d) st.swapAB = not st.swapAB end},
    {label = "Remap Controls...", act = function() self.page = "binds" self.menu = UI.menu(#I.actionOrder + 1, 1) end},
    {label = "Back", act = function() State.pop() end},
  }
end

function S:update(dt)
  if self.page == "binds" then
    if self.listening then
      local b = I.anyPressed()
      if b and b ~= "dpup" and b ~= "dpdown" and b ~= "dpleft" and b ~= "dpright" and b ~= "start" and b ~= "back" then
        I.setBind(self.listening, b) save.saveSettings() AU.sfx("equip", 0.7) self.listening = nil self.menu.grace = 0.2
      elseif b == "start" or b == "back" then self.listening = nil self.menu.grace = 0.2 end
      return
    end
    local r = self.menu:update(dt)
    if r == "back" then self.page = "main" self:build() self.menu = UI.menu(#self.items, 1) return end
    if r == "confirm" then
      local n = #I.actionOrder
      if self.menu.sel <= n then
        local a = I.actionOrder[self.menu.sel]
        if a == "pause" or a == "map" then AU.sfx("error", 0.5) else self.listening = a end
      else I.resetBinds() save.saveSettings() AU.sfx("upgrade", 0.7) end
    end
    return
  end
  local r = self.menu:update(dt)
  local it = self.items[self.menu.sel]
  if I.menu("dpleft") and it.adj then it.adj(-1) AU.sfx("menu_move", 0.4) end
  if I.menu("dpright") and it.adj then it.adj(1) AU.sfx("menu_move", 0.4) end
  if r == "back" then save.saveSettings() State.pop() return end
  if r == "confirm" then
    if it.act then it.act() elseif it.adj then it.adj(1) end
  end
end

function S:draw()
  UI.dim_(0.92)
  if self.page == "binds" then
    UI.title("CONTROLS", 0, 50, 56)
    UI.panel(300, 130, 680, 520)
    local list = {}
    for _, a in ipairs(I.actionOrder) do
      list[#list + 1] = {label = I.actionLabels[a], value = (self.listening == a) and "press a button..." or I.label(a), disabled = (a == "pause" or a == "map")}
    end
    list[#list + 1] = {label = "Reset to defaults"}
    UI.drawList(list, self.menu, 320, 146, 640, 52, 26)
    UI.prompts({{"A", "Rebind"}, {"B", "Back"}})
    return
  end
  UI.title("SETTINGS", 0, 30, 56)
  UI.panel(300, 110, 680, 560)
  local list = {}
  for _, it in ipairs(self.items) do list[#list + 1] = {label = it.label, value = it.get and ("< " .. it.get() .. " >") or nil} end
  UI.drawList(list, self.menu, 320, 124, 640, 48, 26)
  UI.prompts({{"< >", "Adjust"}, {"A", "Select"}, {"B", "Back"}})
end

return S
