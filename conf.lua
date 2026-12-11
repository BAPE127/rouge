function love.conf(t)
  t.identity = "runeborn"
  t.version = "11.5"
  t.console = false
  t.window.title = "RUNEBORN"
  t.window.width = 1280
  t.window.height = 720
  t.window.vsync = 1
  t.window.resizable = false
  t.window.highdpi = false
  t.window.msaa = 0
  t.window.depth = nil
  t.window.stencil = nil
  t.gammacorrect = false
  t.modules.physics = false
  t.modules.video = false
  t.modules.touch = false
  t.modules.mouse = false
  t.modules.thread = false
end
