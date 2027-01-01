local _, EraUI = ...

-- Travel extras (2026-12-30, the roadmap's Tier 2), each off by default:
--   Flight Times: learns how long each flight takes as you fly it (kept for
--     the account), shows the learned time beside the flight map as you point
--     at a destination, and while you fly a bar with the time left (or the
--     time so far on a flight not learned yet). Drag the bar anywhere.
--   Gathering Tracking: keeps Find Minerals or Find Herbs on: turned back on
--     after logging in, zoning or dying. With both, Find Minerals. Should the
--     game refuse an addon turning tracking on, it switches itself off and
--     says so once.
-- Post-hooks on the flight map's own functions; EraUI's own frames.
local T = {}
EraUI:RegisterModule("TravelExtras", T)

local function On(key) return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting(key) == true end
local function Public(value) return not (issecretvalue and issecretvalue(value)) end

---------------------------------------------------------------------------
-- Flight Times
---------------------------------------------------------------------------

local function Times()
    EraUIDB.flightTimes = type(EraUIDB.flightTimes) == "table" and EraUIDB.flightTimes or {}
    return EraUIDB.flightTimes
end
local function Clock(s)
    s = math.max(0, math.floor(s + .5))
    return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

local function CurrentNode()
    if not (NumTaxiNodes and TaxiNodeGetType and TaxiNodeName) then return nil end
    for i = 1, NumTaxiNodes() do
        if TaxiNodeGetType(i) == "CURRENT" then return TaxiNodeName(i) end
    end
end

local label
local function Label()
    if label then return label end
    local parent = TaxiFrame or FlightMapFrame
    if not parent then return nil end
    label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("BOTTOM", parent, "BOTTOM", 0, 18)
    return label
end

local function PointAt(button)
    if not On("flightTimes") then return end
    local index = button and button.GetID and button:GetID()
    local from = CurrentNode()
    local to = index and TaxiNodeName and TaxiNodeName(index)
    local l = Label()
    if not (l and from and to) then return end
    local known = Times()[from .. " > " .. to]
    l:SetText(known and ("Flight: " .. Clock(known)) or "Flight: not flown yet")
    l:Show()
end

local flight -- { from, to, started, known }
local bar
local function Bar()
    if bar then return bar end
    bar = CreateFrame("StatusBar", "EraUIFlightBar", UIParent, "BackdropTemplate")
    bar:SetSize(220, 16)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetStatusBarColor(.3, .6, 1)
    bar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    bar:SetBackdropColor(.05, .05, .06, .8)
    bar:SetBackdropBorderColor(.3, .28, .26, 1)
    bar.text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.text:SetPoint("CENTER")
    bar:SetMovable(true); bar:EnableMouse(true); bar:RegisterForDrag("LeftButton"); bar:SetClampedToScreen(true)
    bar:SetScript("OnDragStart", bar.StartMoving)
    bar:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local x, y = self:GetCenter()
        local cx, cy = UIParent:GetCenter()
        if x and cx then EraUIDB.flightBarSpot = { x = math.floor(x - cx + .5), y = math.floor(y - cy + .5) } end
    end)
    local spot = EraUIDB.flightBarSpot
    if type(spot) == "table" and type(spot.x) == "number" then bar:SetPoint("CENTER", UIParent, "CENTER", spot.x, spot.y)
    else bar:SetPoint("TOP", UIParent, "TOP", 0, -120) end
    bar:Hide()
    return bar
end

local airborne = false
local function Watch()
    if not flight then return end
    local on = UnitOnTaxi and UnitOnTaxi("player")
    if not Public(on) then return end
    if on and not airborne then
        airborne = true
        flight.started = GetTime()
    elseif airborne and not on then
        airborne = false
        if flight.started then
            local took = GetTime() - flight.started
            if took > 5 then Times()[flight.from .. " > " .. flight.to] = math.floor(took + .5) end
        end
        flight = nil
        if bar then bar:Hide() end
        return
    end
    if airborne and On("flightTimes") then
        local b = Bar()
        local so = GetTime() - (flight.started or GetTime())
        if flight.known then
            b:SetMinMaxValues(0, flight.known)
            b:SetValue(math.max(0, flight.known - so))
            b.text:SetText(flight.to .. "  " .. Clock(flight.known - so))
        else
            b:SetMinMaxValues(0, 1); b:SetValue(1)
            b.text:SetText(flight.to .. "  " .. Clock(so) .. " (learning)")
        end
        b:Show()
    end
end

local function TookOff(index)
    local from, to = CurrentNode(), TaxiNodeName and TaxiNodeName(index)
    if not (from and to) then return end
    flight = { from = from, to = to, known = Times()[from .. " > " .. to] }
    airborne = false
end

---------------------------------------------------------------------------
-- Gathering Tracking
---------------------------------------------------------------------------

local WANT = { 2580, 2383 } -- Find Minerals, Find Herbs
local refused = false

local function TrackingOn()
    if refused or not On("gatherTracking") or InCombatLockdown() then return end
    local api = C_Minimap
    if not (api and api.GetNumTrackingTypes and api.GetTrackingInfo and api.SetTracking) then return end
    local n = api.GetNumTrackingTypes()
    if not (Public(n) and type(n) == "number") then return end
    local found = {}
    for i = 1, n do
        local ok, info = pcall(api.GetTrackingInfo, i)
        if ok then
            local spellID, active
            if type(info) == "table" then spellID, active = info.spellID, info.active
            else local _, _, a, _, _, s = api.GetTrackingInfo(i); spellID, active = s, a end
            if Public(spellID) and spellID then found[spellID] = { index = i, active = active } end
        end
    end
    for _, id in ipairs(WANT) do
        local t = found[id]
        if t then
            if not t.active then
                local ok = pcall(api.SetTracking, t.index, true)
                if not ok then
                    refused = true
                    if EraUI.Print then EraUI:Print("Gathering Tracking: the game won't let an addon turn tracking on, so it has stopped.") end
                end
            end
            return
        end
    end
end

---------------------------------------------------------------------------
-- Set up
---------------------------------------------------------------------------

function T:Refresh()
    if not On("flightTimes") and bar then bar:Hide() end
    if not On("flightTimes") and label then label:Hide() end
    TrackingOn()
end

function T:Initialize()
    if type(TakeTaxiNode) == "function" then hooksecurefunc("TakeTaxiNode", function(i) pcall(TookOff, i) end) end
    if type(TaxiNodeOnButtonEnter) == "function" then hooksecurefunc("TaxiNodeOnButtonEnter", function(b) pcall(PointAt, b) end) end
    local watch = CreateFrame("Frame")
    local since = 0
    watch:SetScript("OnUpdate", function(_, elapsed)
        since = since + elapsed
        if since < .5 then return end
        since = 0
        if flight then pcall(Watch) end
    end)
    local events = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "TAXIMAP_CLOSED", "ADDON_ACTION_BLOCKED" }) do pcall(events.RegisterEvent, events, e) end
    events:SetScript("OnEvent", function(_, event, who, what)
        if event == "ADDON_ACTION_BLOCKED" then
            if who == "EraUI" and Public(what) and type(what) == "string" and what:find("SetTracking", 1, true) and not refused then
                refused = true
                if EraUI.Print then EraUI:Print("Gathering Tracking: the game won't let an addon turn tracking on, so it has stopped.") end
            end
            return
        end
        if event == "TAXIMAP_CLOSED" then
            if label then label:Hide() end
            return
        end
        C_Timer.After(3, TrackingOn)
    end)
    self:Refresh()
end
