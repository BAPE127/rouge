-- In-game HUD: health, ultimate, weapon, currency, statuses, boss bar, banners, interaction prompt.
local A = require("src.core.assets")
local UI = require("src.ui.ui")
local I = require("src.core.input")
local Ults = require("src.data.ults")
local Weapons = require("src.data.weapons")
local save = require("src.core.save")
local lg = love.graphics

local H = {}
local STATUS = {chill = {"CHILL", {0.5, 0.9, 1}}, burn = {"BURN", {1, 0.5, 0.2}}, haste = {"HASTE", {1, 1, 0.5}}, shock = {"SHOCK", {1, 0.95, 0.4}}, stun = {"STUN", {1, 1, 1}}, poison = {"POISON", {0.5, 1, 0.4}}}

function H.draw(sc, o)
  o = o or {}
  local p, run = sc.player, sc.run
  if not p then return end
  -- health
  UI.panel(14, 12, 400, 92, {alpha = 0.75})
  A.drawC("icon.heart", 44, 40, 0, 0.6, 0.6)
  local hpf = p.hp / p.maxhp
  UI.bar(70, 28, 320, 22, hpf, hpf < 0.3 and {0.95, 0.2, 0.25} or {0.85, 0.2, 0.3})
  if (p.shield or 0) > 0 then UI.bar(70, 28, 320, 8, p.shield / p.maxhp, {0.6, 0.8, 1}, {0, 0, 0}) end
  UI.text(string.format("%d / %d", math.ceil(p.hp), p.maxhp), 70, 26, 20, UI.white, "center", 320)
  -- ultimate
  local ud = Ults.def[run.ult]
  local uf = math.min(1, p.ultMeter / p.st.ultCost)
  local ready = uf >= 0.999
  local pulse = ready and (0.6 + 0.4 * math.sin(love.timer.getTime() * 8)) or 0
  UI.bar(70, 62, 320, 16, uf, ready and {1, 0.9, 0.5} or ud.c1)
  UI.text(ready and (I.label("ult") .. "  " .. string.upper(ud.name)) or ud.name, 70, 58, 18, ready and {0.1, 0.05, 0.1} or UI.white, "center", 320)
  if ready then lg.setBlendMode("add") lg.setColor(ud.c1[1], ud.c1[2], ud.c1[3], pulse * 0.5) lg.rectangle("fill", 68, 60, 324, 20) lg.setBlendMode("alpha") end
  lg.setColor(1, 1, 1, 1)
  -- dodge pips
  for i = 1, p.dodgeMax do
    local on = i <= p.dodgeCharges
    local cx, cy = 82 + (i - 1) * 24, 92
    lg.setColor(0, 0, 0, 1) lg.rectangle("fill", cx - 8, cy - 2, 16, 4) lg.rectangle("fill", cx - 6, cy - 5, 12, 10) lg.rectangle("fill", cx - 3, cy - 8, 6, 16)
    lg.setColor(on and 0.4 or 0.15, on and 0.9 or 0.2, on and 1 or 0.3, 1)
    lg.rectangle("fill", cx - 6, cy - 2, 12, 4) lg.rectangle("fill", cx - 4, cy - 4, 8, 8) lg.rectangle("fill", cx - 2, cy - 6, 4, 12)
    if on then lg.setColor(0.85, 1, 1, 1) lg.rectangle("fill", cx - 2, cy - 4, 2, 2) end
  end
  lg.setColor(1, 1, 1, 1)
  -- weapon + potions + currency
  A.drawC("icon.w_" .. run.weaponKind, 380, 94, 0, 0.5, 0.5)
  UI.text(Weapons[run.weaponKind].short or run.weaponKind, 230, 82, 16, UI.dim, "right", 112)
  UI.panel(14, 110, 200, 74, {alpha = 0.65})
  A.drawC("icon.coin", 36, 130, 0, 0.45, 0.45) UI.text(tostring(run.coins), 56, 116, 24, UI.gold)
  A.drawC("icon.shard", 36, 160, 0, 0.45, 0.45) UI.text(tostring(run.shards), 56, 146, 24, {0.8, 0.6, 1})
  A.drawC("icon.potion", 130, 130, 0, 0.45, 0.45) UI.text("x" .. run.potions, 150, 116, 24, run.potions > 0 and UI.white or UI.dim)
  UI.text(I.label("item"), 118, 146, 16, UI.dim)
  -- region / depth
  if o.title then UI.text(o.title, 900, 14, 24, UI.gold, "right", 366) end
  if o.sub then UI.text(o.sub, 900, 42, 18, UI.dim, "right", 366) end
  -- statuses
  local sx = 230
  for k, v in pairs(p.status_) do
    local d = STATUS[k]
    if d then UI.text(d[1], sx, 118, 16, d[2]) sx = sx + 70 end
  end
  -- active runes
  local rx = 230
  for id, r in pairs(run.runes) do
    A.drawC("ricon." .. id, rx + 14, 168, 0, 0.35, 0.35)
    UI.text(tostring(r), rx + 26, 158, 14, UI.white)
    rx = rx + 50
  end
  -- boss bar
  if o.boss and not o.boss.dead then
    local b = o.boss
    local w = 760
    UI.panel(260, 624 - 40 + 10, w + 20, 60, {alpha = 0.7, color = b.bdef.color})
    UI.text(b.bdef.name, 270, 596, 24, b.bdef.color, "center", w)
    UI.bar(270, 628, w, 18, b.hp / b.maxhp, b.invuln and {0.8, 0.8, 0.9} or b.bdef.color)
    for i = 1, 2 do lg.setColor(1, 1, 1, 0.5) lg.rectangle("fill", 270 + w * (i == 1 and 0.66 or 0.33), 626, 2, 22) end
    lg.setColor(1, 1, 1, 1)
  end
  -- banner
  if run.banner and run.banner.t > 0 then
    local b = run.banner
    local a = math.min(1, b.t)
    lg.setColor(0, 0, 0, 0.55 * a) lg.rectangle("fill", 0, 190, 1280, 52)
    UI.text(b.text, 0, 196, 34, {b.color[1], b.color[2], b.color[3], a}, "center", 1280, "fancy")
  end
  -- interact prompt
  if sc.near and sc.near.label then
    local lbl = type(sc.near.label) == "function" and sc.near.label(sc.near) or sc.near.label
    local wdt = UI.textW(lbl, 26) + 120
    UI.panel(640 - wdt / 2, 560, wdt, 48, {alpha = 0.8})
    UI.text(I.label("interact") .. "  " .. lbl, 640 - wdt / 2, 568, 26, UI.gold, "center", wdt)
  end
  -- bottom hint line for combat
  if o.hint then UI.text(o.hint, 0, 690, 22, UI.dim, "center", 1280) end
end

return H
