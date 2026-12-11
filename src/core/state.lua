-- Simple state stack. States: {enter, exit, update, draw, pause?, resume?}
local M = {stack = {}, states = {}}
function M.register(name, s) M.states[name] = s s.name = name end
function M.top() return M.stack[#M.stack] end
function M.switch(name, ...)
  local top = M.top()
  if top and top.exit then top:exit() end
  M.stack = {}
  local s = M.states[name]
  assert(s, "no state " .. tostring(name))
  M.stack[1] = s
  if s.enter then s:enter(...) end
end
function M.push(name, ...)
  local top = M.top()
  if top and top.pause then top:pause() end
  local s = M.states[name]
  assert(s, "no state " .. tostring(name))
  M.stack[#M.stack + 1] = s
  if s.enter then s:enter(...) end
end
function M.pop(...)
  local top = M.top()
  if top and top.exit then top:exit() end
  M.stack[#M.stack] = nil
  local n = M.top()
  if n and n.resume then n:resume(...) end
end
function M.update(dt)
  local s = M.top()
  if s and s.update then s:update(dt) end
end
function M.draw()
  -- draw from lowest state that is not "overlay"-transparent
  local start = #M.stack
  while start > 1 and M.stack[start].overlay do start = start - 1 end
  for i = start, #M.stack do
    local s = M.stack[i]
    if s.draw then s:draw(i == #M.stack) end
  end
end
return M
