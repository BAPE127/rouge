#!/bin/sh
# Syntax-check every Lua file in the project using LOVE's own loader (headless).
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
cat > "$TMP/main.lua" <<LUA
function love.load()
  local bad, n = 0, 0
  local function walk(dir)
    for _, f in ipairs(love.filesystem.getDirectoryItems(dir)) do
      local p = dir .. "/" .. f
      local info = love.filesystem.getInfo(p)
      if info and info.type == "directory" then walk(p)
      elseif p:match("%.lua$") then
        n = n + 1
        local ok, fn, err = pcall(love.filesystem.load, p) if not ok then err = fn fn = nil end
        if not fn then print("SYNTAX", err) bad = bad + 1 end
      end
    end
  end
  walk("src") print("files", n, "syntax errors", bad)
  love.event.quit()
end
LUA
cp "$ROOT/conf.lua" "$TMP/" 2>/dev/null
cp -r "$ROOT/src" "$TMP/src"
timeout 60 xvfb-run -a love "$TMP" 2>&1 | grep -v "ALSA\|Could not open"
rm -rf "$TMP"
