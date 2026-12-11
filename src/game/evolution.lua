-- Evolution: XP, form unlocks, skill points. Pure data/logic (no rendering) so UI states and the run summary share it.
local Forms = require("src.data.classes")
local save = require("src.core.save")

local E = {}
local PT_PER_XP = 80          -- one skill point per 80 XP...
local PT_PER_FORM = 2         -- ...plus two for every evolution

function E.xp() return save.data.xp or 0 end

-- XP awarded for a finished run segment (kills, rooms, guardians, victory)
function E.runXp(run, kind)
  local cleared = run.regionIdx - run.startRegionIdx + ((kind == "regionclear" or kind == "victory") and 1 or 0)
  local xp = run.kills + run.stats.rooms * 5 + cleared * 60 + (kind == "victory" and 200 or 0)
  return math.floor(xp)
end

function E.award(n) save.data.xp = (save.data.xp or 0) + n return n end

function E.reqMet(f)
  local r = f.req
  if not r then return true end
  if r.boss then return save.data.bossesKilled[r.boss] and true or false end
  if r.wins then return (save.data.stats.wins or 0) >= r.wins end
  if r.runs then return (save.data.stats.runs or 0) >= r.runs end
  return true
end

function E.reqText(f)
  local r = f.req
  if not r then return "" end
  if r.boss then local b = require("src.data.enemies").boss[r.boss] return "Defeat " .. (b and b.name or r.boss) end
  if r.wins then return "Win " .. r.wins .. (r.wins == 1 and " descent" or " descents") end
  if r.runs then return "Complete " .. r.runs .. (r.runs == 1 and " run" or " runs") end
  return ""
end

function E.reqProgress(f)
  local r = f.req
  if not r then return true end
  if r.boss then return save.data.bossesKilled[r.boss] and "done" or "pending" end
  if r.wins then return string.format("%d/%d", math.min(save.data.stats.wins or 0, r.wins), r.wins) end
  if r.runs then return string.format("%d/%d", math.min(save.data.stats.runs or 0, r.runs), r.runs) end
end

function E.nextForm()
  for _, id in ipairs(Forms.order) do if not save.data.classUnlocked[id] then return id end end
end

-- a form whose XP and trial are both satisfied but which has not yet been awakened
function E.pending()
  local id = E.nextForm()
  if id then
    local f = Forms[id]
    if E.xp() >= f.xp and E.reqMet(f) then return id end
  end
end

function E.unlock(id)
  local f = Forms[id]
  save.data.classUnlocked[id] = true
  save.data.class = id
  save.data.weaponUnlocked[f.weapon] = true
  save.data.ultUnlocked[f.ult] = true
  save.data.ultLevel[f.ult] = save.data.ultLevel[f.ult] or 1
  save.data.ultChoice[id] = f.ult
  save.save()
end

function E.unlockedCount()
  local n = 0
  for _, id in ipairs(Forms.order) do if save.data.classUnlocked[id] then n = n + 1 end end
  return n
end

function E.spent()
  local n = 0
  for sid in pairs(save.data.skills or {}) do local s = Forms.skillById[sid] if s then n = n + s.cost end end
  return n
end
function E.total() return math.floor(E.xp() / PT_PER_XP) + (E.unlockedCount() - 1) * PT_PER_FORM end
function E.points() return E.total() - E.spent() end

function E.has(sid) return save.data.skills and save.data.skills[sid] and true or false end

-- returns ok, reason
function E.canLearn(sid)
  local s = Forms.skillById[sid]
  if not s then return false, "unknown" end
  if E.has(sid) then return false, "learned" end
  if not save.data.classUnlocked[s.form] then return false, "form locked" end
  if E.points() < s.cost then return false, "need " .. s.cost .. " points" end
  return true
end
function E.learn(sid)
  local ok, why = E.canLearn(sid)
  if not ok then return false, why end
  save.data.skills[sid] = true
  save.save()
  return true
end

-- skills that currently apply: learned skills of every form up to (and including) the selected one
function E.active(classId)
  local idx = Forms[classId].index
  local out = {}
  for _, id in ipairs(Forms.order) do
    if Forms[id].index <= idx then
      for _, s in ipairs(Forms[id].skills) do if E.has(s.id) then out[#out + 1] = s end end
    end
  end
  return out
end

-- progress toward the next evolution: xp fraction, or nil when fully evolved
function E.progress()
  local id = E.nextForm()
  if not id then return nil end
  local f = Forms[id]
  local prev = Forms[Forms.order[f.index - 1]].xp
  return math.max(0, math.min(1, (E.xp() - prev) / math.max(1, f.xp - prev))), id
end

return E
