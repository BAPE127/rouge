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
function A.drawC(name, x, y, r, sx, sy)
  local q = get(name)
  if not q then return end
  sx = sx or 1
  lg.draw(q[1], q[2], x, y, r or 0, sx * 2, (sy or sx) * 2, q[5] / 2, q[6] / 2)
end

local FONT_FILES = {title = "assets/fonts/CinzelDecorative-Bold.ttf", fancy = "assets/fonts/MedievalSharp.ttf", ui = "assets/fonts/Almendra-Bold.ttf"}
function A.font(size, kind)
  kind = kind or "ui"
  local key = kind .. size
  local f = A.fonts[key]
  if not f then
    f = lg.newFont(FONT_FILES[kind], size)
    f:setFilter("linear", "linear")
    A.fonts[key] = f
  end
  return f
end

return A
