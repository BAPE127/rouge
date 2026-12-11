-- General helpers. LuaJIT / Lua 5.1 compatible (no // or bit operators).
local U = {}
local floor, sqrt, atan2, cos, sin, abs, max, min, pi = math.floor, math.sqrt, math.atan2 or math.atan, math.cos, math.sin, math.abs, math.max, math.min, math.pi
U.atan2 = atan2
U.pi = pi
U.tau = pi * 2

function U.clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
function U.lerp(a, b, t) return a + (b - a) * t end
function U.sign(v) if v > 0 then return 1 elseif v < 0 then return -1 end return 0 end
function U.round(v) return floor(v + 0.5) end
function U.dist(ax, ay, bx, by) local dx, dy = bx - ax, by - ay return sqrt(dx * dx + dy * dy) end
function U.dist2(ax, ay, bx, by) local dx, dy = bx - ax, by - ay return dx * dx + dy * dy end
function U.angle(ax, ay, bx, by) return atan2(by - ay, bx - ax) end
function U.len(x, y) return sqrt(x * x + y * y) end
function U.norm(x, y) local l = sqrt(x * x + y * y) if l < 1e-6 then return 0, 0, 0 end return x / l, y / l, l end
function U.angdiff(a, b) local d = (b - a + pi) % (2 * pi) - pi return d end
function U.approach(v, target, step) if v < target then return min(v + step, target) else return max(v - step, target) end end
function U.damp(a, b, rate, dt) return a + (b - a) * (1 - math.exp(-rate * dt)) end
function U.smooth(t) t = U.clamp(t, 0, 1) return t * t * (3 - 2 * t) end
U.ease = {
  outQuad = function(t) return 1 - (1 - t) * (1 - t) end,
  inQuad = function(t) return t * t end,
  outCubic = function(t) return 1 - (1 - t) ^ 3 end,
  inCubic = function(t) return t * t * t end,
  outBack = function(t) local c1, c3 = 1.70158, 2.70158 return 1 + c3 * (t - 1) ^ 3 + c1 * (t - 1) ^ 2 end,
  outElastic = function(t) if t <= 0 then return 0 elseif t >= 1 then return 1 end return 2 ^ (-10 * t) * sin((t * 10 - 0.75) * (2 * pi) / 3) + 1 end,
}

function U.copy(t) if type(t) ~= "table" then return t end local r = {} for k, v in pairs(t) do r[k] = U.copy(v) end return r end
function U.merge(dst, src) for k, v in pairs(src) do dst[k] = v end return dst end
function U.remove_if(list, fn)
  local j = 1
  for i = 1, #list do
    local v = list[i]
    if not fn(v) then list[j] = v j = j + 1 end
  end
  for i = #list, j, -1 do list[i] = nil end
end
function U.find(list, fn) for i = 1, #list do if fn(list[i]) then return list[i], i end end end
function U.keys(t) local r = {} for k in pairs(t) do r[#r + 1] = k end table.sort(r) return r end
function U.count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
function U.contains(list, v) for i = 1, #list do if list[i] == v then return true end end return false end

-- RNG: a seedable generator object; falls back to love.math.random
local RNG = {}
RNG.__index = RNG
function U.rng(seed)
  local g = love.math.newRandomGenerator(seed or os.time())
  return setmetatable({g = g}, RNG)
end
function RNG:random(a, b) if a then if b then return self.g:random(a, b) end return self.g:random(a) end return self.g:random() end
function RNG:range(a, b) return a + (b - a) * self.g:random() end
function RNG:chance(p) return self.g:random() < p end
function RNG:pick(list) return list[self.g:random(1, #list)] end
function RNG:shuffle(list) for i = #list, 2, -1 do local j = self.g:random(1, i) list[i], list[j] = list[j], list[i] end return list end
function RNG:weighted(list, wf)
  local total = 0
  for i = 1, #list do total = total + wf(list[i]) end
  local r = self.g:random() * total
  for i = 1, #list do r = r - wf(list[i]) if r <= 0 then return list[i], i end end
  return list[#list], #list
end
U.R = U.rng(os.time())  -- cosmetic RNG (particles etc.)
function U.rand(a, b) return U.R:range(a, b) end
function U.rint(a, b) return U.R:random(a, b) end

function U.fmt(n)
  n = floor(n + 0.5)
  if n >= 1000000 then return string.format("%.1fM", n / 1000000) end
  if n >= 10000 then return string.format("%.1fk", n / 1000) end
  return tostring(n)
end
function U.pct(v) return string.format("%d%%", floor(v * 100 + 0.5)) end
function U.hex(h, a)
  h = h:gsub("#", "")
  return {tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, a or 1}
end
function U.wrapText(font, text, width)
  local _, lines = font:getWrap(text, width)
  return lines
end

-- Lua table serializer for save files
local function ser(v, out, ind)
  local t = type(v)
  if t == "number" then
    if v ~= v or v == math.huge or v == -math.huge then out[#out + 1] = "0" else out[#out + 1] = string.format("%.14g", v) end
  elseif t == "boolean" then out[#out + 1] = tostring(v)
  elseif t == "string" then out[#out + 1] = string.format("%q", v)
  elseif t == "table" then
    out[#out + 1] = "{"
    local n = #v
    for i = 1, n do ser(v[i], out) out[#out + 1] = "," end
    for k, val in pairs(v) do
      if not (type(k) == "number" and k >= 1 and k <= n and k == floor(k)) then
        if type(k) == "string" and k:match("^[%a_][%w_]*$") then out[#out + 1] = k .. "="
        else out[#out + 1] = "[" ; ser(k, out) ; out[#out + 1] = "]=" end
        ser(val, out) out[#out + 1] = ","
      end
    end
    out[#out + 1] = "}"
  else out[#out + 1] = "nil" end
end
function U.serialize(v) local out = {"return "} ser(v, out) return table.concat(out) end
function U.deserialize(s)
  local f = (loadstring or load)(s, "save", "t")
  if not f then f = (loadstring or load)(s) end
  if not f then return nil end
  setfenv = setfenv or function() end
  local ok, res = pcall(f)
  if ok then return res end
end

return U
