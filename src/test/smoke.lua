-- Headless smoke/bot harness. Run:  RUNEBORN_TEST=smoke RB_SCENARIO=<name> love .
-- Scenarios: boot | run:<class>:<region>:<type> | ult:<id> | menus | boss:<id> | stress
local State = require("src.core.state")
local I = require("src.core.input")
local FX = require("src.core.fx")
local A = require("src.core.assets")
local AU = require("src.core.audio")
local save = require("src.core.save")
local H = {}

local co, clock = nil, 0
local shotN = 0
local shotPending
local outDir = os.getenv("RB_OUT") or "shots"
local botOn = false
local botT = 0
local logf = {}

local function log(...) print("[test]", ...) end
local function wait(s) local t = 0 while t < s do local dt = coroutine.yield() t = t + dt end end
local function shot(name)
  shotN = shotN + 1
  shotPending = name
end
H.wait = wait

function love.errorhandler(msg)
  print("[FATAL] " .. tostring(msg))
  print(debug.traceback())
  os.exit(1)
end

local function topIs(n) local s = State.top() return s and s.name == n end

-- simple combat bot: chase nearest enemy, attack, dodge, ult
local function bot(dt)
  local s = State.top()
  if not s or not s.sc then I.injectClear() return end
  local p = s.sc.player
  local w = s.sc.world
  if p.dead then I.injectClear() return end
  botT = botT + dt
  local e = w:nearestEnemy(p.x, p.y, 2000, function(en) return not en.dead and not en.spawning and not en.dummy end)
  if not e and s.sc.near and s.sc.near == s.door then I.injectClear() I.inject("rightshoulder", true) return end
  if not e and s.exitOpen and s.door then e = {x = s.door.x, y = s.door.y + 30, dead = false, door = true} end
  I.injectClear()
  if e then
    local d = math.sqrt((e.x - p.x) ^ 2 + (e.y - p.y) ^ 2)
    local want = e.door and 0 or 70
    local ax, ay = 0, 0
    if d > want then ax, ay = (e.x - p.x) / d, (e.y - p.y) / d end
    -- orbit a bit
    if not e.door and d < 140 then ax, ay = ax + math.sin(botT * 2) * 0.5, ay + math.cos(botT * 2) * 0.5 end
    -- stuck detection: sidestep when not making progress
    s.botLast = s.botLast or {x = p.x, y = p.y, t = 0}
    s.botLast.t = s.botLast.t + dt
    if s.botLast.t > 0.5 then
      if math.abs(p.x - s.botLast.x) + math.abs(p.y - s.botLast.y) < 12 and d > want + 20 then s.botSide = 0.8 s.botDir = (math.random() < 0.5) and 1 or -1 end
      s.botLast = {x = p.x, y = p.y, t = 0}
    end
    if (s.botSide or 0) > 0 then s.botSide = s.botSide - dt ax, ay = -ay * s.botDir + ax * 0.2, ax * s.botDir + ay * 0.2 end
    I.injectAxis(ax, ay)
    if not e.door then
      if math.floor(botT) % 6 == 5 then I.inject("a", true)   -- hold for charge attacks
      elseif math.floor(botT * 8) % 2 == 0 then I.inject("a", true) end
      if math.floor(botT * 0.9) % 5 == 0 and math.floor(botT * 8) % 7 == 0 then I.inject("b", true) end
      if math.floor(botT * 0.5) % 4 == 1 then I.inject("x", true) end
      if p.ultMeter >= p.st.ultCost and math.floor(botT) % 3 == 0 then I.inject("y", true) end
      if p.hp < p.maxhp * 0.4 then I.inject("leftshoulder", true) end
    elseif d < 80 then I.inject("rightshoulder", true) end
  end
end

local function scenario()
  local sc = os.getenv("RB_SCENARIO") or "boot"
  local parts = {}
  for x in sc:gmatch("[^:]+") do parts[#parts + 1] = x end
  local kind = parts[1]
  local Run = require("src.game.run")
  local D = require("src.game.dungeon")
  local Enemies = require("src.data.enemies")
  if kind == "faces" then
    local Puppet = require("src.game.puppet")
    State.register("facesdbg", {t = 0, update = function(self, dt) self.t = self.t + dt end,
      draw = function(self)
        love.graphics.setColor(0.07, 0.05, 0.06, 1) love.graphics.rectangle("fill", 0, 0, 1280, 720)
        for k, f in ipairs({1, -1}) do
          Puppet.draw("p_form2", 320 + (k - 1) * 640, 480, {sc = 3, t = 1, state = "attack", atk = 0.6, face = f, speed = 0, weapon = {spr = "w.sword", scale = 0.9, angle = f == 1 and 0.4 or math.pi - 0.4}})
        end
      end})
    State.switch("facesdbg") wait(0.4) shot("faces") log("faces ok")
  elseif kind == "migrate" then
    local save_ = require("src.core.save")
    log(string.format("migrated: v%s class=%s unlocked=%s xp=%s shards=%s", tostring(save_.data.version), save_.data.class, tostring(save_.data.classUnlocked.prophet), tostring(save_.data.xp), tostring(save_.data.shards)))
    State.switch("hub") wait(0.5)
    local pl = State.top().sc.player
    log("hub weapon: " .. tostring(pl.weapon and pl.weapon.item and pl.weapon.item.name) .. " kind=" .. tostring(pl.weapon and pl.weapon.id))
    log("migrate ok")
  elseif kind == "ascend" then
    local save_ = require("src.core.save")
    local Ev = require("src.game.evolution")
    save_.data.xp = 9000 save_.data.stats.runs = 3 save_.data.stats.wins = 6
    for _, b in ipairs({"stag", "seraphine", "vulkar", "rime", "unblinking"}) do save_.data.bossesKilled[b] = true end
    State.switch("hub") wait(0.4)
    wait(2.4) shot("asc_charge") wait(1.5) shot("asc_flash") wait(1.4) shot("asc_reveal") wait(1.4)
    I.inject("a", true) wait(0.1) I.injectClear() wait(0.6)
    log("class now " .. save_.data.class .. " pending " .. tostring((Ev.pending())))
    for i = 1, 9 do local pnd = Ev.pending() if pnd then Ev.unlock(pnd) end end
    log("after all: " .. save_.data.class .. " points " .. Ev.points())
    State.push("select", nil, {hub = true, tab = "class"}) wait(0.5) shot("form_tab")
    for i = 1, 3 do I.inject("dpdown", true) wait(0.1) I.injectClear() wait(0.25) end
    shot("form_tab2")
    I.inject("rightshoulder", true) wait(0.1) I.injectClear() wait(0.4) shot("skills_tab")
    I.inject("a", true) wait(0.1) I.injectClear() wait(0.3) shot("skills_learn")
    log("ascend ok")
  elseif kind == "forms" then
    local Puppet = require("src.game.puppet")
    State.register("formsdbg", {
      t = 0,
      update = function(self, dt) self.t = self.t + dt end,
      draw = function(self)
        local lg = love.graphics
        lg.setColor(0.07, 0.05, 0.06, 1) lg.rectangle("fill", 0, 0, 1280, 720)
        for i = 0, 9 do
          local x = 130 + (i % 5) * 255
          local y = 300 + math.floor(i / 5) * 300
          Puppet.draw("p_form" .. i, x, y + 40, {sc = 1.5, t = self.t, state = (i % 3 == 1) and "walk" or "idle", speed = 1, glow = {1, 0.85, 0.5, i > 0 and 0.3 or 0}, face = 1})
        end
      end,
    })
    State.switch("formsdbg") wait(0.6) shot("forms") log("forms ok")
  elseif kind == "classes" then
    local run = Run.new("prophet", "grove", {hub = true}) run.hub = true
    State.switch("title") wait(0.3) shot("title6") wait(0.3)
    State.push("select", run, {hub = true, tab = "class"}) wait(0.4)
    for i = 1, 4 do I.inject("dpdown", true) wait(0.1) I.injectClear() wait(0.25) end
    wait(0.5) shot("class5")
    I.inject("dpdown", true) wait(0.1) I.injectClear() wait(0.6) shot("class6")
    log("classes ok")
  elseif kind == "assets" then
    State.switch("title")
    -- every class rig / enemy / boss sprite must exist in the rig table, every ult must have glyph layers
    local Classes = require("src.data.classes")
    local Ults = require("src.data.ults")
    local bad = 0
    local function need(id, what) if not A.rigs[id] then log("MISSING RIG " .. what .. " " .. tostring(id)) bad = bad + 1 end end
    for _, id in ipairs(Classes.order) do need(Classes[id].rig, "class " .. id) end
    for id, d in pairs(Enemies.def) do need(d.spr, "enemy " .. id) end
    for id, d in pairs(Enemies.boss) do need(d.spr, "boss " .. id) end
    for _, id in ipairs(Ults.order) do for _, l in ipairs({"a", "b"}) do if not A.has("ug." .. id .. "." .. l) then log("MISSING GLYPH " .. id .. l) bad = bad + 1 end end end
    local Weapons = require("src.data.weapons")
    for id, w in pairs(Weapons) do if type(w) == "table" and w.spr and not A.has(w.spr) then log("MISSING WEAPON SPRITE " .. id) bad = bad + 1 end end
    log("asset audit: " .. bad .. " problems")
    if bad > 0 then os.exit(1) end
  elseif kind == "boot" then
    State.switch("title")
    wait(1) shot("title")
    wait(0.3)
    State.switch("hub")
    wait(1.5) shot("hub")
    botOn = false
    I.inject("a", true) wait(0.1) I.injectClear() wait(0.3) shot("hub_attack")
    log("boot ok")
  elseif kind == "run" then
    local class, region, ntype = parts[2] or "prophet", parts[3] or "grove", parts[4] or "combat"
    local dur = tonumber(parts[5] or "25")
    -- unlock everything for testing
    for _, id in ipairs(Enemies.regions) do save.data.regionUnlocked[id] = true end
    if os.getenv("RB_WEAPON") then save.data.equipped[class] = nil save.data.equipped["hero"] = nil save.data.weaponChoice[class] = os.getenv("RB_WEAPON") end
    local run = Run.new(class, region)
    run.map = D.generate(run.regionIdx, run.rng)
    local layer = tonumber(os.getenv("RB_LAYER") or "3")
    if ntype == "boss" then layer = 7 end
    local node = run.map.layers[layer][1]
    node.type = ntype node.reward = "boon" node.seed = 1234
    run.cur = node
    State.switch("room", run, node)
    botOn = (ntype == "combat" or ntype == "elite" or ntype == "boss")
    if not botOn then
      wait(1.0) shot("room_" .. ntype)
      local rs = State.top()
      rs.player.run.coins = 500
      local st = rs.sc.stations[2]
      st.use(st, rs.sc)
      wait(0.8) shot("room_" .. ntype .. "_use")
      if topIs("shop") then
        for i = 1, 5 do I.inject("a", true) wait(0.1) I.injectClear() wait(0.3) I.inject("dpright", true) wait(0.1) I.injectClear() wait(0.3) end
        shot("shop_after") wait(0.3)
        I.inject("b", true) wait(0.1) I.injectClear() wait(0.4)
      end
      wait(2.5) shot("room_" .. ntype .. "_after")
      log("room " .. ntype .. " ok, coins=" .. rs.run.coins .. " hp=" .. string.format("%.0f", rs.player.hp))
      love.event.quit(0) wait(1)
    end
    local t = 0
    local last = -10
    while t < dur do
      local dt = coroutine.yield()
      t = t + dt
      if t - last > 6 then last = t shot("run") end
      if math.floor(t) ~= math.floor(t - dt) and State.top() and State.top().sc then
        local sc = State.top().sc local p = sc.player local mn = 1e9
        for _, e in ipairs(sc.world.enemies) do if not e.dead then mn = math.min(mn, e.hp) end end
        local mx_, my_ = I.move() log(string.format("pos=%.0f,%.0f mv=%.2f,%.2f a=%s near=%s exitOpen=%s haz=%s st=%s", p.x, p.y, mx_, my_, tostring(I.down("attack")), tostring(sc.near and sc.near.label), tostring(State.top().exitOpen), tostring(sc.world:inHazard(p.x,p.y)), (function() local k={} for n in pairs(p.status_) do k[#k+1]=n end return table.concat(k,",") end)())) log(string.format("t=%d hp=%.0f state=%s combo=%s enemies=%d minhp=%.0f ult=%.0f", t, p.hp, tostring(p.state), tostring(p.comboIdx), #sc.world.enemies, mn, p.ultMeter))
      end
      if os.getenv("RB_GOD") then
        local rs = State.top()
        if rs and rs.sc then rs.sc.world.noDamage = true 
          if rs.boss and math.floor(t) ~= math.floor(t - dt) then log(string.format("boss phase=%d hp=%.0f/%.0f atk=%s invuln=%s", rs.boss.phase, rs.boss.hp, rs.boss.maxhp, tostring(rs.boss.lastAtk), tostring(rs.boss.invuln))) end
        end
      end
      if topIs("choice") then I.inject("a", true) wait(0.1) I.injectClear() end
      local s = State.top()
      if s and s.name == "summary" then log("summary reached", s.kind) break end
    end
    shot("final")
    wait(0.3)
    local s = State.top()
    local r = State.top()
    log("run done; state=" .. tostring(r and r.name) .. " kills=" .. run.kills .. " hp=" .. string.format("%.0f", (run.player and run.player.hp) or -1))
  elseif kind == "ult" then
    local id = parts[2] or "cataclysm"
    save.data.ultUnlocked[id] = true
    local run = Run.new("prophet", "grove")
    run.ult = id
    local node = {layer = 5, idx = 1, type = "combat", reward = "boon", edges = {}, id = 99, seed = 99}
    run.map = D.generate(1, run.rng) run.cur = node
    State.switch("room", run, node)
    wait(2.0)
    local s = State.top()
    s.player.ultMeter = 100
    wait(0.2)
    I.inject("y", true) wait(0.12) I.injectClear()
    for i = 1, 6 do wait(0.45) shot("ult_" .. id) end
    wait(2.0)
    log("ult " .. id .. " ok")
  elseif kind == "flow" then
    -- pure controller-input walkthrough: title -> hub -> gate -> map -> room
    local function press(b, hold) I.inject(b, true) wait(hold or 0.1) I.injectClear() wait(0.25) end
    State.switch("title") wait(0.5)
    press("a") wait(0.6)
    log("state after title: " .. tostring(State.top().name))
    I.injectAxis(0, -1) wait(1.35) I.injectClear() wait(0.2)
    log("near: " .. tostring(State.top().sc.near and State.top().sc.near.label))
    shot("hub_at_gate")
    press("rightshoulder") wait(0.5)
    log("state after interact: " .. tostring(State.top().name))
    shot("gate_menu")
    press("a") wait(0.8)
    log("state after pick region: " .. tostring(State.top().name))
    shot("map_flow")
    press("a") wait(1.0)
    log("state after pick node: " .. tostring(State.top().name))
    botOn = true
    local t = 0
    while t < 40 do
      local dt = coroutine.yield() t = t + dt
      if topIs("choice") then press("a") end
      if topIs("map") then botOn = false press("a") wait(0.8) botOn = true end
    end
    log("final state: " .. tostring(State.top().name))
    shot("flow_end")
  elseif kind == "menus" then
    local run = Run.new("prophet", "grove", {hub = true})
    run.hub = true
    for _, n in ipairs({"title", "settings", "gear", "altar", "upgrades", "select", "lore", "regions"}) do
      State.switch("title") wait(0.2)
      if n == "title" then wait(0.3) elseif n == "gear" then State.push("gear", run, {hub = true, tab = "equip"}) wait(0.5) shot("menu_gear") State.pop() State.push("gear", run, {hub = true, tab = "smith"})
      elseif n == "select" then
        for _, tab in ipairs({"class", "weapon", "ult"}) do State.push("select", run, {hub = true, tab = tab}) wait(0.5) shot("menu_select_" .. tab) State.pop() end
      else State.push(n, run, {hub = true}) end
      wait(0.5)
      shot("menu_" .. n)
      wait(0.2)
    end
    -- map screen
    local r2 = Run.new("prophet", "grove")
    State.switch("map", r2) wait(0.6) shot("menu_map")
    local sm = State.top()
    State.switch("summary", r2, "death") wait(1.2) shot("menu_summary")
    log("menus ok")
  elseif kind == "stress" then
    save.data.ultUnlocked.cataclysm = true
    local run = Run.new("prophet", "grove")
    local node = {layer = 6, idx = 1, type = "combat", reward = "boon", edges = {}, id = 99, seed = 5}
    run.map = D.generate(1, run.rng) run.cur = node
    State.switch("room", run, node)
    wait(0.5)
    local s = State.top()
    local Enemy = require("src.game.enemy")
    local w = s.sc.world
    for i = 1, 36 do
      local x, y = w:randomFree(s.sc.player.x, s.sc.player.y, 200, 20)
      w:addEnemy(Enemy.new(w, Enemies.region.grove.pool[i % 5 + 1], x, y, {diff = {hp = 4, dmg = 0.2}, spawnDelay = 0.1}))
    end
    s.waves = {{}} s.waveIdx = 1 s.waveDelay = 999
    botOn = true
    local t, worst, frames, sum = 0, 0, 0, 0
    while t < 14 do
      local dt = coroutine.yield()
      t = t + dt frames = frames + 1 sum = sum + dt
      worst = math.max(worst, dt)
      local p = s.sc.player
      p.ultMeter = 100 p.hp = p.maxhp
    end
    log(string.format("stress: avg frame %.1f ms, worst %.1f ms, update cpu avg %.2f ms, draw calls (last frame) %d, enemies left %d, particles %d, fxs %d", sum / frames * 1000, worst * 1000, H.updMs / math.max(1, H.updN), H.lastDraws or -1, #s.sc.world.enemies, #FX.parts, #FX.fxs))
    shot("stress")
    wait(0.3)
  end
  log("missing sprites: " .. (function() local n = {} for k in pairs(A.missing) do n[#n + 1] = k end return table.concat(n, ",") end)())
  log("missing audio: " .. (function() local n = {} for k in pairs(AU.missing or {}) do n[#n + 1] = k end return table.concat(n, ",") end)())
  log("DONE")
  love.event.quit(0)
end

function H.start(M)
  love.filesystem.createDirectory(outDir)
  save.data.class = os.getenv("RB_CLASS") or save.data.class
  co = coroutine.create(scenario)
end

local startDelay = 0
H.updMs, H.updN = 0, 0
function H.update(dt, M)
  if not co or coroutine.status(co) == "dead" then return end
  if botOn then bot(dt) end
  local ok, err = coroutine.resume(co, dt)
  if not ok then print("[FATAL] scenario error: " .. tostring(err)) print(debug.traceback(co)) os.exit(1) end
end

function H.afterDraw(M)
  H.lastDraws = love.graphics.getStats().drawcalls
  if shotPending then
    local name = string.format("%s/%02d_%s.png", outDir, shotN, shotPending)
    shotPending = nil
    love.graphics.captureScreenshot(name)
  end
end

return H
