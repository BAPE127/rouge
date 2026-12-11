-- Controller-first input. Physical gamepad buttons -> logical buttons -> game actions (remappable).
local save = require("src.core.save")
local I = {}

I.defaultBinds = {attack = "a", dodge = "b", special = "x", ult = "y", item = "leftshoulder", interact = "rightshoulder", pause = "start", map = "back"}
I.actionOrder = {"attack", "dodge", "special", "ult", "item", "interact", "pause", "map"}
I.actionLabels = {attack = "Attack", dodge = "Dodge", special = "Special", ult = "Ultimate", item = "Quick Item", interact = "Interact", pause = "Pause", map = "Map / Inventory"}
I.buttonLabels = {a = "A", b = "B", x = "X", y = "Y", leftshoulder = "L1", rightshoulder = "R1", lefttrigger = "L2", righttrigger = "R2", start = "START", back = "SELECT", leftstick = "L3", rightstick = "R3"}
I.remappable = {"a", "b", "x", "y", "leftshoulder", "rightshoulder", "lefttrigger", "righttrigger"}

local KEYMAP = {  -- keyboard fallback (desktop debugging only)
  j = "a", k = "b", u = "x", i = "y", q = "leftshoulder", e = "rightshoulder", escape = "start", tab = "back",
  ["return"] = "a", space = "a", backspace = "b", z = "a", x = "b", c = "x", v = "y", a = nil,
}
local DPAD = {up = "dpup", down = "dpdown", left = "dpleft", right = "dpright"}
local KEYDIR = {up = {"up", "w"}, down = {"down", "s"}, left = {"left", "a"}, right = {"right", "d"}}

local cur, prev = {}, {}      -- logical button state
local virt = {}               -- injected (tests)
local vaxis = {x = 0, y = 0, rx = 0, ry = 0}
local mx, my, rx, ry = 0, 0, 0, 0
local pad
local rep = {}                -- menu repeat timers
local binds
local pressedBuf = {}         -- action -> time since pressed (for input buffering)
local ALL = {"a", "b", "x", "y", "leftshoulder", "rightshoulder", "start", "back", "lefttrigger", "righttrigger", "dpup", "dpdown", "dpleft", "dpright"}
I.lastDevice = "pad"
I.time = 0

local function findPad()
  pad = nil
  local list = love.joystick and love.joystick.getJoysticks() or {}
  for _, j in ipairs(list) do if j:isGamepad() then pad = j break end end
  if not pad then pad = list[1] end
end

function I.init()
  findPad()
  I.rebind()
end
function I.rebind()
  binds = {}
  for a, b in pairs(I.defaultBinds) do binds[a] = (save.settings.binds and save.settings.binds[a]) or b end
end
function I.getBind(a) return binds[a] end
function I.setBind(action, button)
  -- swap if another action uses this button (keeps everything reachable)
  for a, b in pairs(binds) do if b == button and a ~= action and a ~= "pause" and a ~= "map" then binds[a] = binds[action] end end
  binds[action] = button
  save.settings.binds = {}
  for a, b in pairs(binds) do save.settings.binds[a] = b end
end
function I.resetBinds() save.settings.binds = {} I.rebind() end
function I.label(action)
  local b = binds[action] or action
  return I.buttonLabels[b] or string.upper(b)
end
function I.btnLabel(b) return I.buttonLabels[b] or b end
function love.joystickadded() findPad() end
function love.joystickremoved() findPad() end

local function rawDown(name)
  if virt[name] then return true end
  if pad then
    if pad:isGamepad() then
      if name == "lefttrigger" then return pad:getGamepadAxis("triggerleft") > 0.5 end
      if name == "righttrigger" then return pad:getGamepadAxis("triggerright") > 0.5 end
      if pad:isGamepadDown(name) then return true end
    else
      local map = {a = 1, b = 2, x = 3, y = 4, leftshoulder = 5, rightshoulder = 6, back = 7, start = 8}
      local n = map[name]
      if n and pad:getButtonCount() >= n and pad:isDown(n) then return true end
    end
  end
  return false
end

local function kbDown(logical)
  if not love.keyboard then return false end
  for k, v in pairs(KEYMAP) do if v == logical and love.keyboard.isDown(k) then return true end end
  for dir, name in pairs(DPAD) do
    if name == logical then
      for _, k in ipairs(KEYDIR[dir]) do if love.keyboard.isDown(k) then return true end end
    end
  end
  return false
end

local function axis(name)
  if pad and pad:isGamepad() then return pad:getGamepadAxis(name) end
  if pad then
    local idx = ({leftx = 1, lefty = 2, rightx = 4, righty = 5})[name]
    if idx and pad:getAxisCount() >= idx then return pad:getAxis(idx) end
  end
  return 0
end

function I.update(dt)
  I.time = I.time + dt
  for _, n in ipairs(ALL) do
    prev[n] = cur[n]
    local d = rawDown(n)
    local k = kbDown(n)
    if k and not d then I.lastDevice = "key" elseif d then I.lastDevice = "pad" end
    cur[n] = d or k
  end
  -- movement vector: stick + dpad + virtual
  local ax, ay = axis("leftx"), axis("lefty")
  local dz = 0.22
  local m = math.sqrt(ax * ax + ay * ay)
  if m < dz then ax, ay = 0, 0 else local s = (m - dz) / (1 - dz) / m ax, ay = ax * s, ay * s end
  if cur.dpleft then ax = ax - 1 end
  if cur.dpright then ax = ax + 1 end
  if cur.dpup then ay = ay - 1 end
  if cur.dpdown then ay = ay + 1 end
  ax = ax + vaxis.x ay = ay + vaxis.y
  local l = math.sqrt(ax * ax + ay * ay)
  if l > 1 then ax, ay = ax / l, ay / l end
  mx, my = ax, ay
  local bx, by = axis("rightx"), axis("righty")
  if math.sqrt(bx * bx + by * by) < 0.45 then bx, by = 0, 0 end
  rx, ry = bx + vaxis.rx, by + vaxis.ry
  -- menu repeat
  for _, d in ipairs({"dpup", "dpdown", "dpleft", "dpright"}) do
    if cur[d] and not prev[d] then rep[d] = -0.32 end
    if not cur[d] then rep[d] = nil end
  end
  -- stick-as-dpad for menus
  I.stickDir = nil
  if math.abs(ax) > 0.6 or math.abs(ay) > 0.6 then
    if math.abs(ax) > math.abs(ay) then I.stickDir = ax > 0 and "dpright" or "dpleft" else I.stickDir = ay > 0 and "dpdown" or "dpup" end
  end
  for a, t in pairs(pressedBuf) do pressedBuf[a] = t + dt end
  for a, b in pairs(binds) do if cur[b] and not prev[b] then pressedBuf[a] = 0 end end
  I.menuDir = nil
  for _, d in ipairs({"dpup", "dpdown", "dpleft", "dpright"}) do
    if cur[d] then
      if not prev[d] then I.menuDir = d
      else rep[d] = rep[d] + dt if rep[d] > 0.09 then rep[d] = 0 I.menuDir = d end end
    end
  end
  if not I.menuDir and I.stickDir then
    local key = "stick" .. I.stickDir
    if not rep[key] then rep[key] = -0.3 I.menuDir = I.stickDir
    else rep[key] = rep[key] + dt if rep[key] > 0.12 then rep[key] = 0 I.menuDir = I.stickDir end end
  end
  if not I.stickDir then for k in pairs(rep) do if type(k) == "string" and k:sub(1, 5) == "stick" then rep[k] = nil end end end
end

function I.move() return mx, my end
function I.aim() return rx, ry end
function I.down(action) local b = binds[action] return b and cur[b] or false end
function I.pressed(action) local b = binds[action] return b and cur[b] and not prev[b] or false end
function I.released(action) local b = binds[action] return b and (not cur[b]) and prev[b] or false end
-- buffered press: true if pressed within `window` seconds (does not consume)
function I.buffered(action, window) local t = pressedBuf[action] return t ~= nil and t <= window end
function I.consume(action) pressedBuf[action] = nil end
-- logical (menu) buttons
function I.btn(b) return cur[b] or false end
function I.btnPressed(b) return (cur[b] and not prev[b]) or false end
function I.menu(dir) return I.menuDir == dir end  -- "dpup"...
local function swapped() return save.settings.swapAB end
function I.confirm() return I.btnPressed(swapped() and "b" or "a") end
function I.back() return I.btnPressed(swapped() and "a" or "b") end
-- label of the physical button currently acting as confirm/back (for prompts)
function I.confirmLabel() return swapped() and "B" or "A" end
function I.backLabel() return swapped() and "A" or "B" end
function I.anyPressed() for _, n in ipairs(ALL) do if cur[n] and not prev[n] then return n end end end
function I.clearBuffer() pressedBuf = {} end

-- test injection
function I.inject(name, on) virt[name] = on or nil end
function I.injectAxis(x, y, rx_, ry_) vaxis.x, vaxis.y, vaxis.rx, vaxis.ry = x or 0, y or 0, rx_ or 0, ry_ or 0 end
function I.injectClear() virt = {} vaxis.x, vaxis.y, vaxis.rx, vaxis.ry = 0, 0, 0, 0 end

return I
