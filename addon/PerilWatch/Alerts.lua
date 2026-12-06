-- PerilWatch: danger alerts (dangerous mobs, low health, multi-pulls)
local _, PW = ...

local GetTime, UnitExists, UnitCanAttack, UnitIsDead, UnitIsPlayer =
  GetTime, UnitExists, UnitCanAttack, UnitIsDead, UnitIsPlayer
local UnitLevel, UnitClassification, UnitName, UnitGUID =
  UnitLevel, UnitClassification, UnitName, UnitGUID

-- Alert display -----------------------------------------------------------
local alertFrame = CreateFrame("Frame", "PerilWatchAlertFrame", UIParent)
alertFrame:SetSize(800, 60)
alertFrame:SetPoint("TOP", UIParent, "TOP", 0, -160)
alertFrame:SetFrameStrata("HIGH")
alertFrame:Hide()

local text = alertFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
text:SetPoint("CENTER")
text:SetShadowOffset(2, -2)

local COLORS = {
  high = { 1.0, 0.2, 0.2 },
  medium = { 1.0, 0.6, 0.1 },
}

local HOLD, FADE = 2.5, 1.0
local shownAt = 0
alertFrame:SetScript("OnUpdate", function(self)
  local age = GetTime() - shownAt
  if age > HOLD + FADE then
    self:Hide()
  elseif age > HOLD then
    self:SetAlpha(1 - (age - HOLD) / FADE)
  end
end)

local lastSound = 0
function PW:Alert(msg, level)
  if not self.cfg or not self.cfg.enabled then return end
  local c = COLORS[level] or COLORS.medium
  text:SetText(msg)
  text:SetTextColor(c[1], c[2], c[3])
  shownAt = GetTime()
  alertFrame:SetAlpha(1)
  alertFrame:Show()
  if self.cfg.sound and level == "high" and GetTime() - lastSound > 3 then
    lastSound = GetTime()
    if SOUNDKIT and SOUNDKIT.RAID_WARNING then
      PlaySound(SOUNDKIT.RAID_WARNING, "Master")
    end
  end
end

-- Unit danger evaluation --------------------------------------------------
-- Remember the levels of mobs we have seen, so the death log can record the
-- killer's level even when it is no longer targetable.
PW.levelCache = {}

local CLASS_LABEL = {
  worldboss = "Boss",
  rareelite = "Rare Elite",
  elite = "Elite",
  rare = "Rare",
}

-- Returns severity ("high"/"medium"/nil) and a reason string.
function PW:Assess(unit)
  if not UnitExists(unit) or UnitIsDead(unit) or UnitIsPlayer(unit) then return end
  if not UnitCanAttack("player", unit) then return end

  local level = UnitLevel(unit)
  local guid = UnitGUID(unit)
  if guid then self.levelCache[guid] = level end

  local myLevel = UnitLevel("player")
  local class = UnitClassification(unit)
  local solo = (GetNumGroupMembers() or 0) == 0

  if level == -1 or class == "worldboss" then
    return "high", "skull level"
  end
  local diff = level - myLevel
  if (class == "elite" or class == "rareelite") and diff >= -2 then
    return solo and "high" or "medium", (diff > 0 and ("+" .. diff .. " levels") or "elite")
  end
  if diff >= self.cfg.levelDiff then
    return "high", "+" .. diff .. " levels"
  end
  if diff == self.cfg.levelDiff - 1 then
    return "medium", "+" .. diff .. " levels"
  end
end

local warned = {} -- guid -> time of last warning
local WARN_COOLDOWN = 60

local function warnUnit(unit, fromNameplate)
  if not PW.cfg or not PW.cfg.enabled then return end
  local severity, reason = PW:Assess(unit)
  if not severity then return end
  -- Nameplates are noisy: only warn for high severity there.
  if fromNameplate and severity ~= "high" then return end
  local guid = UnitGUID(unit)
  local now = GetTime()
  if guid and warned[guid] and now - warned[guid] < WARN_COOLDOWN then return end
  if guid then warned[guid] = now end

  local level = UnitLevel(unit)
  local label = CLASS_LABEL[UnitClassification(unit)]
  local name = UnitName(unit) or "?"
  local lvl = level == -1 and "??" or tostring(level)
  PW:Alert(string.format("DANGER: %s%s (lvl %s) %s",
    label and (label .. " ") or "", name, lvl, reason), severity)
end

PW:On("PLAYER_TARGET_CHANGED", function()
  warnUnit("target", false)
end)

PW:On("NAME_PLATE_UNIT_ADDED", function(_, unit)
  if PW.cfg and PW.cfg.nameplates then warnUnit(unit, true) end
end)

-- Low health ----------------------------------------------------------------
local lowWarned = false
PW.minHpThisFight = 100

local function healthPct()
  local max = UnitHealthMax("player")
  if not max or max == 0 then return 100 end
  return UnitHealth("player") / max * 100
end

PW:On("UNIT_HEALTH", function(_, unit)
  if unit ~= "player" or not PW.cfg then return end
  local pct = healthPct()
  if UnitAffectingCombat("player") and pct < PW.minHpThisFight then
    PW.minHpThisFight = pct
  end
  if not lowWarned and pct > 0 and pct <= PW.cfg.lowHp and UnitAffectingCombat("player") then
    lowWarned = true
    PW:Alert(string.format("LOW HEALTH: %d%% - consider escaping!", pct), "high")
  elseif lowWarned and pct >= 60 then
    lowWarned = false
  end
end)

-- Multi-pull detection --------------------------------------------------------
local pullWarnedAt = 0

local function countAttackers()
  local n = 0
  if not C_NamePlate or not C_NamePlate.GetNamePlates then return 0 end
  for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
    local unit = plate.namePlateUnitToken
    if unit and UnitCanAttack("player", unit) and not UnitIsDead(unit)
      and UnitAffectingCombat(unit) and UnitIsUnit(unit .. "target", "player") then
      n = n + 1
    end
  end
  return n
end

local ticker
PW:On("PLAYER_REGEN_DISABLED", function()
  PW.minHpThisFight = healthPct()
  pullWarnedAt = 0
  if ticker then ticker:Cancel() end
  ticker = C_Timer.NewTicker(0.5, function()
    if not PW.cfg or not PW.cfg.enabled then return end
    local n = countAttackers()
    if n >= PW.cfg.multiPull and n > pullWarnedAt then
      pullWarnedAt = n
      PW:Alert(string.format("%d MOBS ON YOU!", n), "high")
    end
  end)
end)

PW:On("PLAYER_REGEN_ENABLED", function()
  if ticker then ticker:Cancel(); ticker = nil end
end)
