-- PerilWatch: death and close-call log
-- Stores only game data (zone, position, level, class, race, killer).
-- No character, guild or realm names are recorded.
local _, PW = ...

local GetTime = GetTime
local playerGUID

local lastHit -- most recent damage taken by the player

-- "Creature-0-1234-0-5678-299-0000ABCDEF" -> 299
local function npcIdFromGUID(guid)
  if not guid then return nil end
  local kind, _, _, _, _, id = strsplit("-", guid)
  if kind == "Creature" or kind == "Vehicle" then
    return tonumber(id)
  end
end

PW:On("PLAYER_ENTERING_WORLD", function()
  playerGUID = UnitGUID("player")
end)

PW:On("COMBAT_LOG_EVENT_UNFILTERED", function()
  local _, sub, _, srcGUID, srcName, _, _, dstGUID, _, _, _, a12, a13, _, a15 =
    CombatLogGetCurrentEventInfo()
  if dstGUID ~= playerGUID then return end

  local amount, spell, env
  if sub == "SWING_DAMAGE" then
    amount = a12
    spell = "Melee"
  elseif sub == "ENVIRONMENTAL_DAMAGE" then
    env = a12
    amount = a13
  elseif sub == "SPELL_DAMAGE" or sub == "SPELL_PERIODIC_DAMAGE" or sub == "RANGE_DAMAGE" then
    spell = a13
    amount = a15
  else
    return
  end

  lastHit = {
    t = GetTime(),
    src = srcName,
    npc = npcIdFromGUID(srcGUID),
    lvl = srcGUID and PW.levelCache[srcGUID],
    spell = spell,
    env = env,
    amount = amount,
  }
end)

local function position()
  local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
  if not mapID then return nil, nil, nil end
  local pos = C_Map.GetPlayerMapPosition(mapID, "player")
  if not pos then return mapID, nil, nil end
  local x, y = pos:GetXY()
  return mapID, math.floor(x * 1000 + 0.5), math.floor(y * 1000 + 0.5)
end

local function record(kind, minHp)
  local db = PW.db
  if not db then return end
  local mapID, x, y = position()
  local _, class = UnitClass("player")
  local _, race = UnitRace("player")
  local hit = lastHit
  -- Ignore stale hits (e.g. a fall long after the last mob)
  if hit and GetTime() - hit.t > 15 then hit = nil end

  local entry = {
    k = kind,                 -- "D" = death, "C" = close call
    ts = time(),
    v = PW.VERSION,
    zone = GetRealZoneText() or "",
    sub = GetSubZoneText() or "",
    map = mapID,
    x = x, y = y,
    lvl = UnitLevel("player"),
    class = class,
    race = race,
    src = hit and hit.src,
    npc = hit and hit.npc,
    srcLvl = hit and hit.lvl,
    spell = hit and hit.spell,
    env = hit and hit.env,
    grp = GetNumGroupMembers() or 0,
    minHp = minHp and math.floor(minHp + 0.5),
  }
  table.insert(db.log, entry)
  while #db.log > PW.MAX_LOG do
    table.remove(db.log, 1)
    if db.exportedUpTo > 0 then db.exportedUpTo = db.exportedUpTo - 1 end
  end
  return entry
end

PW:On("PLAYER_DEAD", function()
  local e = record("D")
  if e then
    local cause = e.src or (e.env and ("environment: " .. e.env)) or "unknown"
    PW:Print(string.format("Death logged in %s (killed by %s). /pw export to share it.",
      e.zone, cause))
  end
end)

-- A close call: the fight ended, we are alive, and health dipped very low.
PW:On("PLAYER_REGEN_ENABLED", function()
  if not PW.cfg or UnitIsDeadOrGhost("player") then return end
  local minHp = PW.minHpThisFight or 100
  if minHp > 0 and minHp <= PW.cfg.closeCallHp then
    record("C", minHp)
    PW:Print(string.format("Close call! You survived at %d%% health.", minHp))
  end
  PW.minHpThisFight = 100
end)

function PW:ShowStats()
  local log = self.db.log
  local deaths, calls = 0, 0
  local byZone, byKiller = {}, {}
  for _, e in ipairs(log) do
    if e.k == "D" then
      deaths = deaths + 1
      byZone[e.zone] = (byZone[e.zone] or 0) + 1
      local killer = e.src or (e.env and ("[" .. e.env .. "]")) or "unknown"
      byKiller[killer] = (byKiller[killer] or 0) + 1
    else
      calls = calls + 1
    end
  end
  self:Print(string.format("%d deaths, %d close calls logged.", deaths, calls))
  local function top(t, label)
    local best, n = nil, 0
    for k, c in pairs(t) do
      if c > n then best, n = k, c end
    end
    if best then print(string.format("  Most deaths %s: %s (%d)", label, best, n)) end
  end
  top(byZone, "in zone")
  top(byKiller, "by")
end
