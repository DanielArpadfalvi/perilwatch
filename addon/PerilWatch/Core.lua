-- PerilWatch: core (namespace, saved variables, events, slash commands)
local ADDON, PW = ...
PerilWatch = PW

PW.VERSION = "0.1.0"
PW.WEBSITE = "perilwatch.gg" -- shown in /pw help; change when the domain is final
PW.MAX_LOG = 500

local DEFAULTS = {
  enabled = true,
  sound = true,
  levelDiff = 3,      -- warn when a hostile mob is this many levels above you
  lowHp = 35,         -- low health warning threshold (percent)
  closeCallHp = 15,   -- surviving a fight below this percent counts as a close call
  multiPull = 3,      -- warn when this many mobs are attacking you
  nameplates = true,  -- also scan nameplates, not only your target
}

local function applyDefaults(db, defaults)
  for k, v in pairs(defaults) do
    if db[k] == nil then db[k] = v end
  end
end

function PW:Print(msg)
  DEFAULT_CHAT_FRAME:AddMessage("|cffd33b3bPerilWatch|r: " .. tostring(msg))
end

-- Event dispatch: modules register handlers with PW:On(event, fn)
local frame = CreateFrame("Frame")
local handlers = {}
PW.frame = frame

function PW:On(event, fn)
  if not handlers[event] then
    handlers[event] = {}
    frame:RegisterEvent(event)
  end
  table.insert(handlers[event], fn)
end

frame:SetScript("OnEvent", function(_, event, ...)
  local list = handlers[event]
  if not list then return end
  for i = 1, #list do
    list[i](event, ...)
  end
end)

PW:On("ADDON_LOADED", function(_, name)
  if name ~= ADDON then return end
  PerilWatchDB = PerilWatchDB or {}
  local db = PerilWatchDB
  db.settings = db.settings or {}
  applyDefaults(db.settings, DEFAULTS)
  db.log = db.log or {}
  db.exportedUpTo = db.exportedUpTo or 0
  PW.db = db
  PW.cfg = db.settings
  if PW.OnReady then PW:OnReady() end
end)

-- Slash commands --------------------------------------------------------
local function setNumber(key, value, min, max, label)
  local n = tonumber(value)
  if not n or n < min or n > max then
    PW:Print(string.format("%s must be a number between %d and %d.", label, min, max))
    return
  end
  PW.cfg[key] = n
  PW:Print(string.format("%s set to %d.", label, n))
end

local function onOff(key, label)
  PW.cfg[key] = not PW.cfg[key]
  PW:Print(label .. (PW.cfg[key] and " |cff55ff55on|r." or " |cffff5555off|r."))
end

local function help()
  PW:Print("v" .. PW.VERSION .. " commands:")
  print("  /pw toggle - turn alerts on/off")
  print("  /pw sound - turn alert sound on/off")
  print("  /pw plates - scan nameplates on/off")
  print("  /pw level <n> - warn for mobs n+ levels above you (now " .. PW.cfg.levelDiff .. ")")
  print("  /pw lowhp <n> - low health warning at n% (now " .. PW.cfg.lowHp .. ")")
  print("  /pw pull <n> - warn when n+ mobs attack you (now " .. PW.cfg.multiPull .. ")")
  print("  /pw stats - your death and close-call summary")
  print("  /pw export - export your log (paste it on " .. PW.WEBSITE .. ")")
  print("  /pw test - show a test alert")
  print("  /pw reset confirm - delete your local log")
end

SLASH_PERILWATCH1 = "/pw"
SLASH_PERILWATCH2 = "/perilwatch"
SlashCmdList["PERILWATCH"] = function(input)
  if not PW.cfg then return end
  local cmd, arg = string.match(input or "", "^%s*(%S*)%s*(.-)%s*$")
  cmd = string.lower(cmd or "")
  if cmd == "toggle" then onOff("enabled", "Alerts")
  elseif cmd == "sound" then onOff("sound", "Sound")
  elseif cmd == "plates" then onOff("nameplates", "Nameplate scanning")
  elseif cmd == "level" then setNumber("levelDiff", arg, 1, 10, "Level difference")
  elseif cmd == "lowhp" then setNumber("lowHp", arg, 5, 90, "Low health threshold")
  elseif cmd == "pull" then setNumber("multiPull", arg, 2, 10, "Multi-pull threshold")
  elseif cmd == "stats" then PW:ShowStats()
  elseif cmd == "export" then PW:ShowExport()
  elseif cmd == "test" then PW:Alert("TEST: Elite Ogre Brute (lvl 27) +3 levels", "high")
  elseif cmd == "reset" then
    if arg == "confirm" then
      PW.db.log = {}
      PW.db.exportedUpTo = 0
      PW:Print("Local log deleted.")
    else
      PW:Print("Type |cffffff00/pw reset confirm|r to delete your local log.")
    end
  else help() end
end
