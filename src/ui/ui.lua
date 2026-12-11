-- Shared UI helpers: panels, text, prompts, list navigation. Everything is drawn in logical 1280x720 space.
local A = require("src.core.assets")
local I = require("src.core.input")
local AU = require("src.core.audio")
local lg = love.graphics

local UI = {W = 1280, H = 720}
UI.gold = {1, 0.84, 0.45}
UI.dim = {0.65, 0.6, 0.72}
UI.white = {1, 1, 1}
UI.red = {1, 0.35, 0.4}
UI.green = {0.5, 0.95, 0.5}
UI.bg = {0.06, 0.04, 0.1}

function UI.panel(x, y, w, h, o)
  o = o or {}
  local a = o.alpha or 0.92
  lg.setColor(0, 0, 0, 0.45) lg.rectangle("fill", x + 4, y + 6, w, h, 10, 10)
  lg.setColor(0.07, 0.05, 0.12, a) lg.rectangle("fill", x, y, w, h, 10, 10)
  local c = o.color or {0.55, 0.4, 0.8}
  lg.setColor(c[1] * 0.5, c[2] * 0.5, c[3] * 0.5, 1) lg.setLineWidth(5) lg.rectangle("line", x, y, w, h, 10, 10)
  lg.setColor(c[1], c[2], c[3], 1) lg.setLineWidth(2) lg.rectangle("line", x + 3, y + 3, w - 6, h - 6, 8, 8)
  lg.setLineWidth(1)
  lg.setColor(1, 1, 1, 1)
end

function UI.text(s, x, y, size, color, align, width, kind)
  local f = A.font(size or 24, kind or "ui")
  lg.setFont(f)
  color = color or UI.white
  -- soft shadow
  lg.setColor(0, 0, 0, 0.8)
  if width then lg.printf(s, x + 2, y + 2, width, align or "left") else lg.print(s, x + 2, y + 2) end
  lg.setColor(color[1], color[2], color[3], color[4] or 1)
  if width then lg.printf(s, x, y, width, align or "left") else lg.print(s, x, y) end
  lg.setColor(1, 1, 1, 1)
end
function UI.title(s, x, y, size, color, width, align) UI.text(s, x, y, size or 56, color or UI.gold, align or "center", width or UI.W, "title") end
function UI.textW(s, size, kind) return A.font(size, kind or "ui"):getWidth(s) end

function UI.bar(x, y, w, h, frac, color, bg)
  frac = math.max(0, math.min(1, frac))
  lg.setColor(0, 0, 0, 0.8) lg.rectangle("fill", x - 2, y - 2, w + 4, h + 4, 4, 4)
  lg.setColor(bg and bg[1] or 0.18, bg and bg[2] or 0.1, bg and bg[3] or 0.2, 1) lg.rectangle("fill", x, y, w, h, 3, 3)
  if frac > 0 then
    lg.setColor(color[1], color[2], color[3], 1) lg.rectangle("fill", x, y, w * frac, h, 3, 3)
    lg.setColor(1, 1, 1, 0.22) lg.rectangle("fill", x, y, w * frac, h * 0.4, 3, 3)
  end
  lg.setColor(1, 1, 1, 1)
end

-- bottom prompt strip: list of {key, label}. key may be an action name ("attack") or a literal button label ("A")
local ACTIONS = {attack = true, dodge = true, special = true, ult = true, item = true, interact = true, pause = true, map = true}
function UI.prompts(list, y)
  y = y or 676
  local total = 0
  local f = A.font(22)
  local items = {}
  for _, p in ipairs(list) do
    local k = ACTIONS[p[1]] and I.label(p[1]) or (p[1] == "A" and I.confirmLabel()) or (p[1] == "B" and I.backLabel()) or p[1]
    local w = 34 + f:getWidth(k) + 10 + f:getWidth(p[2]) + 34
    items[#items + 1] = {k, p[2], w} total = total + w
  end
  local x = (UI.W - total) / 2
  lg.setColor(0, 0, 0, 0.55) lg.rectangle("fill", x - 12, y - 6, total + 24, 40, 10, 10)
  for _, it in ipairs(items) do
    local kw = f:getWidth(it[1]) + 18
    lg.setColor(0.9, 0.75, 0.4, 1) lg.rectangle("fill", x, y, kw, 28, 14, 14)
    UI.text(it[1], x, y - 1, 22, {0.1, 0.05, 0.15}, "center", kw)
    UI.text(it[2], x + kw + 8, y - 1, 22, UI.white)
    x = x + it[3]
  end
end

-- rarity-coloured item name line
function UI.rarityColor(item)
  local Items = require("src.data.items")
  return Items.rarity[item.rarity].color
end

-- animated backdrop for menus
local bgT = 0
function UI.backdrop(dt, tint)
  bgT = bgT + (dt or 0)
  lg.setColor(0.03, 0.02, 0.06, 1) lg.rectangle("fill", 0, 0, UI.W, UI.H)
  lg.setBlendMode("add")
  for i = 1, 6 do
    local a = bgT * 0.05 * i + i * 1.7
    local c = tint or {0.35, 0.2, 0.6}
    lg.setColor(c[1], c[2], c[3], 0.10)
    A.drawC("glow", UI.W / 2 + math.cos(a) * 460, UI.H / 2 + math.sin(a * 1.3) * 240, 0, 5, 5)
  end
  lg.setBlendMode("alpha")
  lg.setColor(1, 1, 1, 1)
end
function UI.dim_(a) lg.setColor(0, 0, 0, a or 0.6) lg.rectangle("fill", 0, 0, UI.W, UI.H) lg.setColor(1, 1, 1, 1) end

-- list/grid selection helper ---------------------------------------------------------------------
local Menu = {}
Menu.__index = Menu
function UI.menu(n, cols) return setmetatable({sel = 1, n = n or 0, cols = cols or 1, grace = 0.18, scroll = 0}, Menu) end
function Menu:setN(n) self.n = n if self.sel > n then self.sel = math.max(1, n) end end
-- returns "confirm" / "back" / nil; plays sounds
function Menu:update(dt)
  if self.grace > 0 then self.grace = self.grace - dt return end
  local moved = false
  if self.n > 0 then
    local c = self.cols
    if I.menu("dpdown") then self.sel = self.sel + c if self.sel > self.n then self.sel = (c == 1) and 1 or math.min(self.n, self.sel - c * math.ceil(self.sel / c)) if self.sel < 1 then self.sel = 1 end end moved = true
    elseif I.menu("dpup") then self.sel = self.sel - c if self.sel < 1 then self.sel = (c == 1) and self.n or self.sel + c * math.ceil((self.n - self.sel) / c) if self.sel > self.n then self.sel = self.n end end moved = true
    elseif c > 1 and I.menu("dpright") then self.sel = self.sel % self.n + 1 moved = true
    elseif c > 1 and I.menu("dpleft") then self.sel = (self.sel - 2) % self.n + 1 moved = true end
  end
  if moved then AU.sfx("menu_move", 0.5) end
  if I.confirm() then AU.sfx("menu_select", 0.7) return "confirm" end
  if I.back() then AU.sfx("menu_back", 0.6) return "back" end
  return nil, moved
end

-- vertical button list: items = {{label=, sub=, disabled=}}
function UI.drawList(items, menu, x, y, w, rowH, size)
  size = size or 30
  for i, it in ipairs(items) do
    local ry = y + (i - 1) * rowH
    local sel = (i == menu.sel)
    if sel then
      lg.setColor(0.5, 0.3, 0.8, 0.45) lg.rectangle("fill", x, ry, w, rowH - 6, 8, 8)
      lg.setColor(1, 0.85, 0.45, 1) lg.setLineWidth(2) lg.rectangle("line", x, ry, w, rowH - 6, 8, 8) lg.setLineWidth(1)
    else
      lg.setColor(0, 0, 0, 0.35) lg.rectangle("fill", x, ry, w, rowH - 6, 8, 8)
    end
    local col = it.disabled and {0.5, 0.45, 0.55} or (sel and UI.gold or UI.white)
    UI.text(it.label, x + 16, ry + (rowH - 6 - size) / 2 - 3, size, it.color or col)
    if it.value then UI.text(it.value, x, ry + (rowH - 6 - size) / 2 - 3, size, it.vcolor or UI.gold, "right", w - 16) end
  end
  lg.setColor(1, 1, 1, 1)
end

return UI
