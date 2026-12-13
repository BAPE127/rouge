-- Dungeon room state: combat waves, shops, shrines, treasure, bosses, exits.
local U = require("src.core.util")
local A = require("src.core.assets")
local FX = require("src.core.fx")
local AU = require("src.core.audio")
local I = require("src.core.input")
local save = require("src.core.save")
local State = require("src.core.state")
local UI = require("src.ui.ui")
local Hud = require("src.ui.hud")
local Scene = require("src.game.scene")
local D = require("src.game.dungeon")
local Enemy = require("src.game.enemy")
local Boss = require("src.game.boss")
local Loot = require("src.game.loot")
local Enemies = require("src.data.enemies")
local Items = require("src.data.items")

local R = {name = "room"}
local lg = love.graphics

local REWARD_ICON = {boon = "ricon.arcane", gear = "icon.chest", coins = "icon.coin", rune = "ricon.fire", elite = "icon.n_elite", relic = "icon.relic"}
local REWARD_COLOR = {boon = {0.6, 0.8, 1}, gear = {1, 0.85, 0.4}, coins = {1, 0.85, 0.3}, rune = {1, 0.5, 0.3}, elite = {1, 0.3, 0.5}}

function R:enter(run, node)
  self.run, self.node = run, node
  run.node = node
  run:setDepth(node.layer)
  local rng = U.rng(node.seed)
  self.rng = rng
  local kind = node.type
  local layout = D.layoutFor((kind == "boss") and "boss" or ((kind == "heal" or kind == "shop" or kind == "treasure") and "safe" or "combat"), rng, run.region)
  self.sc = Scene.new(run, {region = run.region, layout = layout, seed = node.seed, px = 640, py = 560})
  local w, p = self.sc.world, self.sc.player
  self.world, self.player = w, p
  self.kind = kind
  self.state = "intro"
  self.t = 0
  self.waves, self.waveIdx, self.waveDelay = nil, 0, 1.2
  self.cleared = false
  self.exitOpen = false
  self.boss = nil
  self.endT = nil
  self.regionDef = Enemies.region[run.region]
  AU.play(self.regionDef.amb, self.regionDef.cmb)
  -- exit door
  self.door = self.sc:addStation({x = 640, y = 136, spr = "s.door_closed", label = "Proceed", range = 90, py = 30,
    enabled = function() return self.exitOpen end, use = function() self:leave() end})
  local door = self.door
  door.spr = function(s) return self.exitOpen and "s.door_open" or "s.door_closed" end
  if kind == "combat" or kind == "elite" then
    local plan = D.plan(run.region, node.layer, run.depth, kind == "elite", rng, node.variant)
    self.waves = plan
    self.title = (kind == "elite") and "ELITE ENCOUNTER" or (D.VARIANTS[node.variant or "skirmish"].name)
  elseif kind == "boss" then
    local bid = self.regionDef.boss
    self.boss = Boss.new(w, bid, run:diff())
    w:addEnemy(self.boss)
    w.onBossDead = function(_, b) self:bossDead(b) end
    self.title = self.boss.bdef.name
    AU.play(self.regionDef.bossMusic, self.regionDef.bossMusic)
    AU.sfx("boss_warning", 1)
    self.exitOpen = false
    run.banner = {text = self.boss.bdef.name, color = self.boss.bdef.color, t = 3.2}
  elseif kind == "heal" then
    self.title = "Sanctuary"
    self.exitOpen = true
    self.sc:addStation({x = 640, y = 360, spr = "s.shrine", glow = {0.5, 1, 0.7}, label = function() return self.healed and "The shrine is spent" or "Pray at the Shrine (+60% HP)" end, range = 90,
      enabled = function() return not self.healed end,
      use = function(s)
        self.healed = true
        p:heal(p.maxhp * 0.6) AU.sfx("heal", 1) AU.sfx("shrine", 0.9)
        FX.ring(s.x, s.y, 10, 260, 0.8, {0.5, 1, 0.7}, true) FX.flash({0.5, 1, 0.7}, 0.3, 2)
        FX.burst(s.x, s.y - 30, 30, {color = {0.5, 1, 0.7}, s0 = 24, s1 = 3, smin = 60, smax = 240, gy = -80, lmin = 0.6, lmax = 1.2})
        if self.rng:chance(0.25) then run.potions = run.potions + 1 FX.number(s.x, s.y - 110, "+1 Potion", {1, 0.4, 0.5}, true) end
      end})
    self.sc:addStation({x = 500, y = 330, spr = "s.brazier", range = 0, enabled = function() return false end, glow = {0.5, 1, 0.8}})
    self.sc:addStation({x = 780, y = 330, spr = "s.brazier", range = 0, enabled = function() return false end, glow = {0.5, 1, 0.8}})
  elseif kind == "treasure" then
    self.title = "Treasure Vault"
    self.exitOpen = true
    self.sc:addStation({x = 640, y = 350, spr = function(s) return self.opened and "s.chest_open" or "s.chest" end, glow = {1, 0.85, 0.4}, label = "Open Chest", range = 90,
      enabled = function() return not self.opened end,
      use = function(s)
        self.opened = true
        AU.sfx("chest_open", 1)
        FX.burst(s.x, s.y - 30, 24, {color = {1, 0.85, 0.4}, s0 = 22, s1 = 3, smin = 80, smax = 300, gy = 200})
        Loot.rewardItem(run, w, s.x, s.y + 30, 2, 0.5)
        Loot.scatter(w, s.x, s.y, "coin", 8, math.floor(4 + run.depth * 0.8), {color = {1, 0.85, 0.3}})
        if self.rng:chance(0.3) then local r = Loot.randomRune(self.rng) if r then w:addPickup({kind = "rune", rune = r, x = s.x, y = s.y, vx = 60, vy = 40, color = {1, 1, 1}}) end end
      end})
  elseif kind == "shop" then
    self.title = "Wandering Merchant"
    self.exitOpen = true
    node.stock = node.stock or self:makeStock()
    self.sc:addStation({x = 640, y = 340, spr = "s.stall", label = "Browse Wares", range = 100,
      use = function() State.push("shop", run, node, self.player) end})
  end
  run.banner = run.banner or nil
  self.hudTitle = self.regionDef.name
  if node.reward and (kind == "combat") then self.rewardKind = node.reward end
end

function R:makeStock()
  local run, rng = self.run, self.rng
  local stock = {}
  local lrng = U.rng(self.node.seed + 3)
  for i = 1, 3 do
    local it = Loot.newItem(lrng, {ilvl = run.ilvl, bonus = 0.15, minRarity = 1, region = run.region})
    stock[#stock + 1] = {kind = "item", item = it, price = math.floor(35 + it.rarity * it.rarity * 14 + run.depth * 4)}
  end
  local rel = run:relicChoices(1)[1]
  if rel then stock[#stock + 1] = {kind = "relic", relic = rel, price = 150 + run.depth * 6} end
  stock[#stock + 1] = {kind = "potion", price = 45 + run.depth * 2}
  stock[#stock + 1] = {kind = "heal", price = 30 + run.depth * 2}
  local r = Loot.randomRune(lrng)
  if r then stock[#stock + 1] = {kind = "rune", rune = r, price = 90 + run.depth * 4} end
  return stock
end

function R:spawnWave()
  local w, p = self.world, self.player
  self.waveIdx = self.waveIdx + 1
  local list = self.waves[self.waveIdx]
  local diff = self.run:diff()
  for _, s in ipairs(list) do
    local x, y = w:randomFree(p.x, p.y, 260, 24)
    local e = Enemy.new(w, s.id, x, y, {diff = diff, elite = s.elite, spawnDelay = U.rand(0.2, 1.1)})
    w:addEnemy(e)
  end
  if self.waveIdx > 1 then AU.sfx("telegraph", 0.5) end
  self.run.banner = (self.waveIdx == #self.waves) and {text = "Final wave", color = {1, 0.6, 0.5}, t = 1.6} or nil
end

function R:onCleared()
  self.cleared = true
  local w, p, run = self.world, self.player, self.run
  AU.sfx("door_open", 0.9)
  AU.setCombat(false)
  FX.flash({1, 1, 1}, 0.15, 3)
  self.exitOpen = true
  p.victoryT = 1.4
  run.stats.rooms = run.stats.rooms + 1
  local rk = self.rewardKind
  if self.kind == "elite" then
    Loot.rewardItem(run, w, 640, 380, 3, 0.6)
    self:spawnOrb("relic", 700, 360)
    run.banner = {text = "Elite defeated", color = {1, 0.4, 0.6}, t = 2.5}
  elseif rk then
    self:spawnOrb(rk, 640, 360)
  end
  run.hp = p.hp
end

function R:spawnOrb(kind, x, y)
  local w, run = self.world, self.run
  local col = REWARD_COLOR[kind] or {1, 0.8, 0.5}
  w:addPickup({kind = "orb", x = x, y = y, vx = 0, vy = 0, icon = REWARD_ICON[kind] or "ricon.arcane", color = col, noMagnet = true, onPick = function()
    if kind == "boon" then State.push("choice", run, {mode = "boon", choices = run:boonChoices(3)})
    elseif kind == "relic" then State.push("choice", run, {mode = "relic", choices = run:relicChoices(3)})
    elseif kind == "rune" then
      local ch = run:runeChoices(3)
      if #ch == 0 then State.push("choice", run, {mode = "boon", choices = run:boonChoices(3)}) else State.push("choice", run, {mode = "rune", choices = ch}) end
    elseif kind == "gear" then Loot.rewardItem(run, w, x, y, 2, 0.4)
    elseif kind == "coins" then Loot.scatter(w, x, y, "coin", 10, math.floor(5 + run.depth), {color = {1, 0.85, 0.3}}) AU.sfx("coin", 1) end
  end})
end

function R:bossDead(b)
  local run, w = self.run, self.world
  local id = self.regionDef.boss
  self.bossDown = true
  AU.setCombat(false)
  save.data.bossesKilled[id] = true
  save.data.stats.bossKills = save.data.stats.bossKills + 1
  save.data.stats.bestRegion = math.max(save.data.stats.bestRegion, run.regionIdx)
  run.shards = run.shards + b.shardsVal
  local nextId = Enemies.regions[run.regionIdx + 1]
  if nextId and not save.data.regionUnlocked[nextId] then
    save.data.regionUnlocked[nextId] = true
    run.unlocked = (run.unlocked or {})
    run.unlocked[#run.unlocked + 1] = "New region: " .. Enemies.region[nextId].name
  end
  -- class/ultimate/rune unlock rewards on milestone bosses
  local unlocks = {stag = {rune = "shadow"}, seraphine = {rune = "arcane"}, vulkar = {rune = "celestial"}, rime = {rune = "nature"}}
  local u = unlocks[id]
  do  -- a guardian's fall can complete the trial for the next form
    local Evo = require("src.game.evolution")
    local nid = Evo.nextForm()
    local f = nid and require("src.data.classes")[nid]
    if f and f.req and f.req.boss == id then
      run.unlocked = run.unlocked or {}
      run.unlocked[#run.unlocked + 1] = "Trial complete: the next form awaits (" .. f.name .. ")"
    end
  end
  if u and u.rune and not save.data.runeUnlocked[u.rune] then
    save.data.runeUnlocked[u.rune] = true
    run.unlocked = run.unlocked or {}
    run.unlocked[#run.unlocked + 1] = "Rune unlocked: " .. require("src.data.runes").def[u.rune].name
  end
  run.hp = self.player.hp
  self.player.victoryT = 2.5
  save.save()
  self.endT = 0
  self.exitOpen = false
  -- reward after the boss collapses
  local sx, sy = b.x, b.y
  require("src.game.skills").after(1.8, function()
    Loot.rewardItem(run, w, sx - 40, sy + 40, 4, 1.2)
    Loot.rewardItem(run, w, sx + 40, sy + 40, 3, 0.8)
    self:spawnOrb("relic", sx, sy + 90)
    run.banner = {text = "VICTORY  -  " .. b.bdef.reward, color = b.bdef.color, t = 5}
    AU.sfx("victory", 1)
    self.exitOpen = true
    self.door.label = (run.regionIdx >= #Enemies.regions) and "Claim Victory" or "Descend Deeper"
  end)
end

function R:leave()
  local run, p = self.run, self.player
  run.hp = p.hp
  run.ultMeter = p.ultMeter
  AU.sfx("door_open", 0.7)
  if self.kind == "boss" then
    State.switch("summary", run, (run.regionIdx >= #Enemies.regions) and "victory" or "regionclear")
  else
    State.switch("map", run)
  end
end

function R:resume() self.grace = 0.2 end

function R:update(dt)
  local run, sc, p, w = self.run, self.sc, self.player, self.world
  self.t = self.t + dt
  if (self.grace or 0) > 0 then self.grace = self.grace - dt end
  if run.banner then run.banner.t = run.banner.t - dt if run.banner.t <= 0 then run.banner = nil end end
  run.time = run.time + dt
  sc:update(dt)
  -- pause
  if I.pressed("pause") and not p.dead then State.push("pause", run, self) return end
  if I.pressed("map") and not p.dead then State.push("gear", run, {inRun = true}) return end
  -- waves
  if self.waves and not self.cleared then
    if self.waveDelay > 0 then self.waveDelay = self.waveDelay - dt
    else
      local alive = w:aliveEnemies()
      if alive == 0 or self.waveIdx == 0 then
        if self.waveIdx < #self.waves then self:spawnWave() self.waveDelay = 0.8
        else self:onCleared() end
      end
    end
    AU.setCombat(#w.enemies > 0)
  elseif self.kind == "boss" and not self.bossDown then
    AU.setCombat(true)
  end
  -- death
  if p.dead and (p.deadT or 0) > 1.6 and not self.finished then
    self.finished = true
    run.hp = 0
    State.switch("summary", run, "death")
  end
end

function R:draw()
  self.sc:draw()
  local o = {title = self.hudTitle, sub = (self.kind == "boss") and "Boss" or (self.title .. "  -  Room " .. self.node.layer .. "/" .. (D.LAYERS + 1)), boss = self.boss}
  Hud.draw(self.sc, o)
end

return R
