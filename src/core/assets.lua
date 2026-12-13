-- Texture atlas lookup, fonts. Tracks missing names so tests can assert none.
local A = {SCALE = 2, pages = {}, quads = {}, missing = {}, fonts = {}, rigs = {}}
local lg = love.graphics

function A.load()
  local meta = require("src.gen.atlas")
  A.rigs = require("src.gen.rigs")
  for pname, page in pairs(meta) do
    local img = lg.newImage("assets/gfx/" .. pname .. ".png")
    img:setFilter("nearest", "nearest")
    A.pages[pname] = img
    for name, q in pairs(page.q) do
      A.quads[name] = {img, lg.newQuad(q[1], q[2], q[3], q[4], page.w, page.h), q[5], q[6], q[3], q[4]}
    end
  end
end

local function get(name)
  local q = A.quads[name]
  if not q then
    if not A.missing[name] then A.missing[name] = true; print("[assets] MISSING sprite: " .. tostring(name)) end
    return nil
  end
  return q
end
A.get = get
function A.has(name) return A.quads[name] ~= nil end
function A.size(name) local q = get(name) if q then return q[5] * 2, q[6] * 2 end return 0, 0 end

-- draw sprite by name at pivot. sx,sy scale. Optional ox/oy override pivot offsets (in sprite px)
function A.draw(name, x, y, r, sx, sy, ox, oy)
  local q = get(name)
  if not q then return end
  sx = sx or 1
  lg.draw(q[1], q[2], x, y, r or 0, sx * 2, (sy or sx) * 2, ox or q[3], oy or q[4])
end
-- draw centered on sprite box (ignore pivot)
local function iconName(n) return n:sub(1, 5) == "icon." or n:sub(1, 6) == "ricon." end
local function snapIcon(s) return math.max(0.5, math.floor(s / 0.5 + 0.5) * 0.5) end
function A.drawC(name, x, y, r, sx, sy)
  local q = get(name)
  if not q then return end
  sx = sx or 1
  if iconName(name) then sx = snapIcon(sx) sy = sx end   -- pixel icons only ever draw at whole-pixel multiples
  lg.draw(q[1], q[2], x, y, r or 0, sx * 2, (sy or sx) * 2, q[5] / 2, q[6] / 2)
end

-- Pixel fonts (SIL OFL): VT323 for text, Silkscreen for headings. Rendered with "mono" hinting (no anti-aliasing) at multiples of 8
-- so every glyph pixel lands on the pixel grid. Callers keep passing the old "visual" sizes; they are mapped here.
local FONT_FILES = {title = "assets/fonts/Silkscreen-Bold.ttf", fancy = "assets/fonts/Silkscreen-Bold.ttf", ui = "assets/fonts/VT323-Regular.ttf"}
local FONT_MUL = {title = 0.72, fancy = 0.62, ui = 1.3}
local function snap8(v, lo) return math.max(lo, math.floor(v / 8 + 0.5) * 8) end
function A.font(size, kind)
  kind = kind or "ui"
  local px = snap8(size * FONT_MUL[kind], kind == "ui" and 16 or 8)
  local key = kind .. px
  local f = A.fonts[key]
  if not f then
    f = lg.newFont(FONT_FILES[kind], px, "mono")
    f:setFilter("nearest", "nearest")
    A.fonts[key] = f
  end
  return f
end

return A
