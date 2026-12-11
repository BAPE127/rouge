-- RUNEBORN entry point: window/canvas pipeline, state registration, global loop.
io.stdout:setvbuf("no")
local lg = love.graphics
local save = require("src.core.save")
local A = require("src.core.assets")
local AU = require("src.core.audio")
local I = require("src.core.input")
local FX = require("src.core.fx")
local State = require("src.core.state")

local M = {}
_G.RB = M
M.W, M.H = 1280, 720

local screen
local quitHold = 0

local function loadDir(dir, names)
  for _, n in ipairs(names) do State.register(n, require(dir .. "." .. n)) end
end

function love.load(arg)
  lg.setDefaultFilter("linear", "linear")
  love.mouse = love.mouse
  save.load()
  A.load()
  AU.init()
  I.init()
  screen = lg.newCanvas(M.W, M.H)
  M.screen = screen
  M.worldCanvas = lg.newCanvas(640, 360)
  M.worldCanvas:setFilter("nearest", "nearest")
  loadDir("src.states", {"title", "hub", "room", "map", "choice", "shop", "summary", "pause", "settings", "gear", "altar", "upgrades", "select", "lore", "regions", "ascend"})
  M.testMode = os.getenv("RUNEBORN_TEST")
  if M.testMode then
    local ok, h = pcall(require, "src.test." .. M.testMode)
    if ok then M.harness = h else print("[test] failed to load harness: " .. tostring(h)) end
  end
  if M.harness and M.harness.start then M.harness.start(M) else State.switch("title") end
end

function love.update(dt)
  dt = math.min(dt, 1 / 30)
  save.tick(dt)
  I.update(dt)
  AU.update(dt)
  if M.harness and M.harness.update then M.harness.update(dt, M) end
  local t0 = os.clock()
  State.update(dt)
  if M.harness and M.harness.updMs then M.harness.updMs = M.harness.updMs + (os.clock() - t0) * 1000 M.harness.updN = M.harness.updN + 1 end
  -- hold SELECT+START to quit (gptokeyb also provides a hotkey quit)
  if I.btn("start") and I.btn("back") then
    quitHold = quitHold + dt
    if quitHold > 1.5 then love.event.quit() end
  else quitHold = 0 end
end

function love.draw()
  lg.setCanvas(screen)
  lg.clear(0, 0, 0, 1)
  lg.setColor(1, 1, 1, 1)
  State.draw()
  if save.settings.showFps then
    lg.setFont(A.font(20))
    lg.setColor(0, 0, 0, 0.7) lg.rectangle("fill", 6, 6, 250, 26)
    lg.setColor(0.6, 1, 0.6, 1) lg.print(string.format("%d fps  %d draws  %.0fMB", love.timer.getFPS(), lg.getStats().drawcalls, collectgarbage("count") / 1024), 10, 8)
  end
  lg.setCanvas()
  lg.clear(0, 0, 0, 1)
  local ww, wh = lg.getDimensions()
  local s = math.min(ww / M.W, wh / M.H)
  local ox, oy = (ww - M.W * s) / 2, (wh - M.H * s) / 2
  lg.setColor(1, 1, 1, 1)
  lg.draw(screen, ox, oy, 0, s, s)
  if M.harness and M.harness.afterDraw then M.harness.afterDraw(M) end
end

function love.quit() save.save() save.saveSettings() end
function love.keypressed(k) if k == "f10" and love.keyboard.isDown("lctrl") then love.event.quit() end end
local defaultHandler = love.errorhandler
function love.errorhandler(msg)
  print("[FATAL] " .. tostring(msg) .. "\n" .. debug.traceback())
  pcall(save.save)
  return defaultHandler(msg)
end
return M
