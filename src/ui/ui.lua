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

-- ---- pixel-art widgets: everything is axis-aligned, integer-snapped, 2px "pixels", notched corners instead of rounding -------------
local floor = math.floor
local function R(x, y, w, h) lg.rectangle("fill", floor(x), floor(y), floor(w), floor(h)) end
UI.R = R
-- filled rect with the four corners notched by n px (a chunky pixel-art bevel)
local function notched(x, y, w, h, n)
  R(x + n, y, w - 2 * n, h) R(x, y + n, n, h - 2 * n) R(x + w - n, y + n, n, h - 2 * n)
end
UI.notched = notched

function UI.panel(x, y, w, h, o)
  o = o or {}
  x, y, w, h = floor(x), floor(y), floor(w), floor(h)
  local a = o.alpha or 0.92
  local c = o.color or {0.78, 0.6, 0.32}
  lg.setColor(0, 0, 0, 0.5) notched(x + 4, y + 6, w, h, 6)                                  -- drop shadow
  lg.setColor(c[1] * 0.28, c[2] * 0.28, c[3] * 0.28, 1) notched(x, y, w, h, 6)              -- outer dark frame
  lg.setColor(c[1] * 0.62, c[2] * 0.62, c[3] * 0.62, 1) notched(x + 2, y + 2, w - 4, h - 4, 4)   -- mid frame
  lg.setColor(0.05, 0.03, 0.05, a) notched(x + 4, y + 4, w - 8, h - 8, 4)                   -- body
  -- lit top/left edge, shaded bottom/right edge (bevel)
  lg.setColor(c[1], c[2], c[3], 1) R(x + 8, y + 2, w - 16, 2) R(x + 2, y + 8, 2, h - 16)
  lg.setColor(c[1] * 0.35, c[2] * 0.35, c[3] * 0.35, 1) R(x + 8, y + h - 4, w - 16, 2) R(x + w - 4, y + 8, 2, h - 16)
  -- grit: dithered scanlines inside
  lg.setColor(0, 0, 0, 0.22 * a)
  for yy = y + 8, y + h - 10, 6 do R(x + 6, yy, w - 12, 2) end
  -- corner rivets
  lg.setColor(c[1], c[2], c[3], 1)
  R(x + 6, y + 6, 4, 4) R(x + w - 10, y + 6, 4, 4) R(x + 6, y + h - 10, 4, 4) R(x + w - 10, y + h - 10, 4, 4)
  lg.setColor(1, 1, 1, 0.55) R(x + 6, y + 6, 2, 2) R(x + w - 10, y + 6, 2, 2) R(x + 6, y + h - 10, 2, 2) R(x + w - 10, y + h - 10, 2, 2)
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
  x, y, w, h = floor(x), floor(y), floor(w), floor(h)
  lg.setColor(0, 0, 0, 1) R(x - 4, y - 4, w + 8, h + 8)                                     -- black frame
  lg.setColor(0.42, 0.34, 0.26, 1) R(x - 2, y - 2, w + 4, h + 4)                             -- bone trim
  local b = bg or {0.14, 0.08, 0.1}
  lg.setColor(b[1], b[2], b[3], 1) R(x, y, w, h)
  local fw = floor(w * frac / 4 + 0.5) * 4                                                   -- fills in 4px steps
  if fw > 0 then
    lg.setColor(color[1] * 0.55, color[2] * 0.55, color[3] * 0.55, 1) R(x, y, fw, h)
    lg.setColor(color[1], color[2], color[3], 1) R(x, y + 2, fw, h - 6)
    lg.setColor(math.min(1, color[1] * 1.3 + 0.2), math.min(1, color[2] * 1.3 + 0.2), math.min(1, color[3] * 1.3 + 0.2), 1) R(x, y + 2, fw, 2)
    lg.setColor(0, 0, 0, 0.35) for sx = x + 8, x + fw - 4, 16 do R(sx, y, 2, h) end         -- segment notches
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
  lg.setColor(0, 0, 0, 0.6) notched(x - 12, y - 6, total + 24, 40, 4)
  for _, it in ipairs(items) do
    local kw = f:getWidth(it[1]) + 18
    lg.setColor(0.25, 0.17, 0.08, 1) notched(x, y + 2, kw, 28, 4)                          -- key-cap: shaded base + lit top
    lg.setColor(0.95, 0.78, 0.4, 1) notched(x, y, kw, 26, 4)
    lg.setColor(1, 0.95, 0.75, 1) R(x + 4, y, kw - 8, 2)
    UI.text(it[1], x, y - 3, 22, {0.1, 0.05, 0.05}, "center", kw)
    UI.text(it[2], x + kw + 8, y - 1, 22, UI.white)
    x = x + it[3]
  end
end

-- rarity-coloured item name line
function UI.rarityColor(item)
  local Items = require("src.data.items")
  return Items.rarity[item.rarity].color
end

-- animated backdrop for menus: rendered at 320x180 and upscaled 4x (nearest) so glows band into chunky pixels; pixel embers drift up
local bgT = 0
local bdCanvas
local EMB = {}
for i = 1, 40 do EMB[i] = {x = (i * 53) % 320, y = (i * 37) % 180, s = 6 + (i % 5) * 4, p = i * 1.7} end
function UI.backdrop(dt, tint)
  bgT = bgT + (dt or 0)
  if not bdCanvas then bdCanvas = lg.newCanvas(320, 180) bdCanvas:setFilter("nearest", "nearest") end
  local prev = lg.getCanvas()
  lg.setCanvas(bdCanvas)
  lg.clear(0.04, 0.02, 0.04, 1)
  local c = tint or {0.55, 0.2, 0.15}
  lg.setBlendMode("add")
  for i = 1, 5 do
    local a = bgT * 0.05 * i + i * 1.7
    lg.setColor(c[1], c[2], c[3], 0.13)
    A.drawC("glow", 160 + math.cos(a) * 115, 90 + math.sin(a * 1.3) * 60, 0, 1.2, 1.2)
  end
  for _, e in ipairs(EMB) do
    local yy = (e.y - bgT * e.s) % 180
    local xx = e.x + floor(math.sin(bgT * 0.8 + e.p) * 4)
    lg.setColor(1, 0.55, 0.2, 0.55) lg.rectangle("fill", floor(xx), floor(yy), 1, 1)
  end
  lg.setBlendMode("alpha")
  lg.setColor(0, 0, 0, 0.5)                                                                -- stepped vignette
  for k = 0, 5 do lg.rectangle("fill", 0, 0, 320, 4 - k * 0.7) lg.rectangle("fill", 0, 180 - (4 - k * 0.7), 320, 4 - k * 0.7) end
  lg.setCanvas(prev)
  lg.setColor(1, 1, 1, 1)
  lg.draw(bdCanvas, 0, 0, 0, 4, 4)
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
  local t = love.timer.getTime()
  for i, it in ipairs(items) do
    local ry = floor(y + (i - 1) * rowH)
    local sel = (i == menu.sel)
    local rh = rowH - 6
    if sel then
      lg.setColor(0.35, 0.16, 0.08, 0.95) notched(x, ry, w, rh, 4)
      lg.setColor(0.62, 0.34, 0.12, 1) R(x + 4, ry + rh - 6, w - 8, 4)
      lg.setColor(1, 0.85, 0.45, 1) R(x + 4, ry, w - 8, 2) R(x + 4, ry + rh - 2, w - 8, 2) R(x, ry + 4, 2, rh - 8) R(x + w - 2, ry + 4, 2, rh - 8)
      local off = floor(t * 4) % 2 * 2                                                     -- blinking pixel arrow
      lg.setColor(1, 0.85, 0.45, 1) R(x - 14 + off, ry + rh / 2 - 6, 4, 12) R(x - 10 + off, ry + rh / 2 - 4, 4, 8) R(x - 6 + off, ry + rh / 2 - 2, 4, 4)
    else
      lg.setColor(0, 0, 0, 0.45) notched(x, ry, w, rh, 4)
      lg.setColor(0.4, 0.3, 0.24, 0.8) R(x + 4, ry + rh - 2, w - 8, 2)
    end
    local col = it.disabled and {0.5, 0.45, 0.55} or (sel and UI.gold or UI.white)
    UI.text(it.label, x + 16, ry + (rh - size) / 2 - 3, size, it.color or col)
    if it.value then UI.text(it.value, x, ry + (rh - size) / 2 - 3, size, it.vcolor or UI.gold, "right", w - 16) end
  end
  lg.setColor(1, 1, 1, 1)
end

return UI
