-- PerilWatch: export log as a copyable string for the website
-- Format: base64( "PW1\n" .. one line per entry ), fields separated by ";"
-- Base64 avoids the "|" escape character that WoW edit boxes interpret.
local _, PW = ...

local FIELDS = { "k", "ts", "v", "zone", "sub", "map", "x", "y", "lvl", "class",
  "race", "src", "npc", "srcLvl", "spell", "env", "grp", "minHp" }

local function clean(value)
  if value == nil then return "" end
  return (string.gsub(tostring(value), "[;\r\n|]", " "))
end

function PW.Serialize(log, from)
  local lines = { "PW1" }
  for i = (from or 1), #log do
    local e = log[i]
    local parts = {}
    for j, f in ipairs(FIELDS) do
      parts[j] = clean(e[f])
    end
    lines[#lines + 1] = table.concat(parts, ";")
  end
  return table.concat(lines, "\n")
end

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

function PW.Base64(data)
  local out = {}
  local len = #data
  for i = 1, len, 3 do
    local a, b, c = string.byte(data, i, i + 2)
    local n = a * 65536 + (b or 0) * 256 + (c or 0)
    local c1 = math.floor(n / 262144) % 64
    local c2 = math.floor(n / 4096) % 64
    local c3 = math.floor(n / 64) % 64
    local c4 = n % 64
    out[#out + 1] = string.sub(B64, c1 + 1, c1 + 1) .. string.sub(B64, c2 + 1, c2 + 1)
      .. (b and string.sub(B64, c3 + 1, c3 + 1) or "=")
      .. (c and string.sub(B64, c4 + 1, c4 + 1) or "=")
  end
  return table.concat(out)
end

-- Export window ---------------------------------------------------------------
local win

local function buildWindow()
  win = CreateFrame("Frame", "PerilWatchExportFrame", UIParent, "BackdropTemplate")
  win:SetSize(520, 300)
  win:SetPoint("CENTER")
  win:SetFrameStrata("DIALOG")
  win:SetMovable(true)
  win:EnableMouse(true)
  win:RegisterForDrag("LeftButton")
  win:SetScript("OnDragStart", win.StartMoving)
  win:SetScript("OnDragStop", win.StopMovingOrSizing)
  if win.SetBackdrop then
    win:SetBackdrop({
      bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
      edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true, tileSize = 32, edgeSize = 32,
      insets = { left = 11, right = 12, top = 12, bottom = 11 },
    })
  end
  tinsert(UISpecialFrames, "PerilWatchExportFrame") -- close with Escape

  local title = win:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOP", 0, -18)
  title:SetText("PerilWatch export")

  win.info = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  win.info:SetPoint("TOP", title, "BOTTOM", 0, -6)
  win.info:SetWidth(470)

  local scroll = CreateFrame("ScrollFrame", nil, win, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 22, -64)
  scroll:SetPoint("BOTTOMRIGHT", -40, 50)

  local edit = CreateFrame("EditBox", nil, scroll)
  edit:SetMultiLine(true)
  edit:SetFontObject(ChatFontNormal)
  edit:SetWidth(450)
  edit:SetAutoFocus(false)
  edit:SetScript("OnEscapePressed", function() win:Hide() end)
  -- Keep the content read-only: restore it if the user types.
  edit:SetScript("OnTextChanged", function(self, userInput)
    if userInput then self:SetText(win.payload or ""); self:HighlightText() end
  end)
  scroll:SetScrollChild(edit)
  win.edit = edit

  local close = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
  close:SetSize(100, 24)
  close:SetPoint("BOTTOMRIGHT", -20, 16)
  close:SetText(CLOSE or "Close")
  close:SetScript("OnClick", function() win:Hide() end)

  local newOnly = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
  newOnly:SetSize(140, 24)
  newOnly:SetPoint("BOTTOMLEFT", 20, 16)
  newOnly:SetText("Only new entries")
  newOnly:SetScript("OnClick", function() PW:ShowExport(true) end)

  local done = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
  done:SetSize(140, 24)
  done:SetPoint("LEFT", newOnly, "RIGHT", 8, 0)
  done:SetText("Mark as uploaded")
  done:SetScript("OnClick", function()
    PW.db.exportedUpTo = #PW.db.log
    PW:Print("Marked as uploaded. Next 'Only new entries' export starts from here.")
    win:Hide()
  end)
end

function PW:ShowExport(onlyNew)
  local log = self.db.log
  local from = onlyNew and (self.db.exportedUpTo + 1) or 1
  local count = #log - from + 1
  if count <= 0 then
    self:Print(onlyNew and "No new entries since your last upload." or "Your log is empty.")
    return
  end
  if not win then buildWindow() end
  win.payload = PW.Base64(PW.Serialize(log, from))
  win.info:SetText(string.format(
    "%d entries. Press Ctrl+C to copy, then paste it on %s/upload", count, PW.WEBSITE))
  win.edit:SetText(win.payload)
  win:Show()
  win.edit:SetFocus()
  win.edit:HighlightText()
end
