local _, EraUI = ...

-- Screen extras (2026-12-30, the roadmap's Tier 1), each off by default:
--   Combat Alert: "+ Combat" in red as a fight starts and "- Combat" in green
--     as it ends, for a moment, above the middle of the screen.
--   FPS & Latency: a small box with your framerate and latency. The latency
--     is the middle value of your home and world latency over the last
--     minute, so it stays steady instead of jumping with every spike. Drag
--     it anywhere; where you put it is kept for the account.
-- Only EraUI's own frames; nothing of the game's is touched.
local S = {}
EraUI:RegisterModule("ScreenExtras", S)

local function On(key) return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting(key) == true end
local function Public(value) return not (issecretvalue and issecretvalue(value)) end

---------------------------------------------------------------------------
-- Combat Alert
---------------------------------------------------------------------------

local alert
local function Alert()
    if alert then return alert end
    alert = CreateFrame("Frame", "EraUICombatAlert", UIParent)
    alert:SetSize(300, 40)
    alert:SetPoint("CENTER", UIParent, "CENTER", 0, 180)
    alert:EnableMouse(false)
    alert:SetFrameStrata("HIGH")
    alert.text = alert:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    alert.text:SetPoint("CENTER")
    alert:Hide()
    local fade = alert:CreateAnimationGroup()
    local hold = fade:CreateAnimation("Alpha")
    hold:SetFromAlpha(1); hold:SetToAlpha(1); hold:SetDuration(1); hold:SetOrder(1)
    local out = fade:CreateAnimation("Alpha")
    out:SetFromAlpha(1); out:SetToAlpha(0); out:SetDuration(.6); out:SetOrder(2)
    fade:SetScript("OnFinished", function() alert:Hide() end)
    alert.fade = fade
    return alert
end

function S.ShowAlert(starting)
    if not On("combatAlert") then return end
    local a = Alert()
    a.text:SetText(starting and "+ Combat" or "- Combat")
    if starting then a.text:SetTextColor(1, .25, .2) else a.text:SetTextColor(.3, 1, .35) end
    a.fade:Stop()
    a:SetAlpha(1)
    a:Show()
    a.fade:Play()
end

---------------------------------------------------------------------------
-- FPS & Latency
---------------------------------------------------------------------------

local box
local samples, LIMIT = {}, 60 -- one latency reading a second, the last minute's

local function Middle()
    if #samples == 0 then return nil end
    local sorted = {}
    for i, v in ipairs(samples) do sorted[i] = v end
    table.sort(sorted)
    return sorted[math.floor((#sorted + 1) / 2)]
end

local function Read()
    local fps = GetFramerate and GetFramerate()
    local _, _, home, world = nil, nil, nil, nil
    if GetNetStats then _, _, home, world = GetNetStats() end
    if Public(home) and Public(world) and type(home) == "number" and type(world) == "number" then
        samples[#samples + 1] = math.max(home, world)
        if #samples > LIMIT then table.remove(samples, 1) end
    end
    return Public(fps) and type(fps) == "number" and fps or nil, Middle()
end

local function Box()
    if box then return box end
    box = CreateFrame("Frame", "EraUIFpsBox", UIParent, "BackdropTemplate")
    box:SetSize(118, 22)
    box:SetFrameStrata("MEDIUM")
    box:SetClampedToScreen(true)
    box:SetMovable(true)
    box:EnableMouse(true)
    box:RegisterForDrag("LeftButton")
    box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    box:SetBackdropColor(.05, .05, .06, .75)
    box:SetBackdropBorderColor(.3, .28, .26, 1)
    box.text = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    box.text:SetPoint("CENTER")
    box:SetScript("OnDragStart", box.StartMoving)
    box:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local x, y = self:GetCenter()
        local cx, cy = UIParent:GetCenter()
        if x and cx then EraUIDB.fpsBoxSpot = { x = math.floor(x - cx + .5), y = math.floor(y - cy + .5) } end
    end)
    local since = 1
    box:SetScript("OnUpdate", function(self, elapsed)
        since = since + elapsed
        if since < 1 then return end
        since = 0
        local fps, ms = Read()
        local fpsText = fps and string.format("%d fps", math.floor(fps + .5)) or "? fps"
        local msText = ms and string.format("%d ms", ms) or "? ms"
        local r = ms and (ms > 300 and "|cffff4433" or ms > 150 and "|cffffcc33" or "|cff66ff66") or ""
        self.text:SetText(fpsText .. "   " .. r .. msText .. (r ~= "" and "|r" or ""))
    end)
    box:Hide()
    return box
end

local function PlaceBox(b)
    b:ClearAllPoints()
    local spot = type(EraUIDB) == "table" and EraUIDB.fpsBoxSpot
    if type(spot) == "table" and type(spot.x) == "number" and type(spot.y) == "number" then
        b:SetPoint("CENTER", UIParent, "CENTER", spot.x, spot.y)
    else
        b:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -220, -8)
    end
end

---------------------------------------------------------------------------
-- Currency Bar (2026-12-30): your gold and the currencies you track (the
-- ones shown on your backpack) in a small box. Drag it anywhere.
---------------------------------------------------------------------------

local purse
local function Coins(copper)
    copper = math.floor(copper or 0)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    return string.format("%d|TInterface\\MoneyFrame\\UI-GoldIcon:12:12:2:0|t %d|TInterface\\MoneyFrame\\UI-SilverIcon:12:12:2:0|t %d|TInterface\\MoneyFrame\\UI-CopperIcon:12:12:2:0|t", g, s, c)
end
local function PaintPurse()
    if not purse then return end
    local parts = { Coins(Public(GetMoney()) and GetMoney() or 0) }
    local api = C_CurrencyInfo and C_CurrencyInfo.GetBackpackCurrencyInfo
    for i = 1, 5 do
        local ok, info = false, nil
        if api then ok, info = pcall(api, i) end
        if ok and type(info) == "table" and Public(info.quantity) and info.iconFileID then
            parts[#parts + 1] = string.format("%d|T%s:12:12:2:0|t", info.quantity, tostring(info.iconFileID))
        end
    end
    purse.text:SetText(table.concat(parts, "   "))
    purse:SetWidth(math.max(80, (purse.text:GetStringWidth() or 60) + 16))
end
local function Purse()
    if purse then return purse end
    purse = CreateFrame("Frame", "EraUICurrencyBar", UIParent, "BackdropTemplate")
    purse:SetSize(160, 22)
    purse:SetFrameStrata("MEDIUM")
    purse:SetClampedToScreen(true)
    purse:SetMovable(true)
    purse:EnableMouse(true)
    purse:RegisterForDrag("LeftButton")
    purse:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    purse:SetBackdropColor(.05, .05, .06, .75)
    purse:SetBackdropBorderColor(.3, .28, .26, 1)
    purse.text = purse:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    purse.text:SetPoint("CENTER")
    purse:SetScript("OnDragStart", purse.StartMoving)
    purse:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local x, y = self:GetCenter()
        local cx, cy = UIParent:GetCenter()
        if x and cx then EraUIDB.currencyBarSpot = { x = math.floor(x - cx + .5), y = math.floor(y - cy + .5) } end
    end)
    purse:ClearAllPoints()
    local spot = EraUIDB.currencyBarSpot
    if type(spot) == "table" and type(spot.x) == "number" then purse:SetPoint("CENTER", UIParent, "CENTER", spot.x, spot.y)
    else purse:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -260, 120) end
    purse:Hide()
    return purse
end

---------------------------------------------------------------------------
-- Set up
---------------------------------------------------------------------------

function S:Refresh()
    if On("fpsLatency") then
        local b = Box()
        PlaceBox(b)
        b:Show()
    elseif box then
        box:Hide()
    end
    if not On("combatAlert") and alert then alert:Hide() end
    if On("currencyBar") then Purse():Show(); PaintPurse() elseif purse then purse:Hide() end
end

function S:Initialize()
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_REGEN_DISABLED")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("PLAYER_MONEY")
    pcall(events.RegisterEvent, events, "CURRENCY_DISPLAY_UPDATE")
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_MONEY" or event == "CURRENCY_DISPLAY_UPDATE" then PaintPurse() return end
        S.ShowAlert(event == "PLAYER_REGEN_DISABLED")
    end)
    self:Refresh()
end
