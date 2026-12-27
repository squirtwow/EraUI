local _, EraUI = ...

-- Look-around Minimap (/era > Map & Minimap; off by default). The game's
-- minimap can't be dragged and stops zooming out quite close. With this on,
-- hold Alt (or Ctrl or Shift, the Key choice) over the minimap and drag to
-- look around, or scroll down to zoom out past where the minimap stops, to
-- the whole zone and then its continent. EraUI's own map (the zone's own
-- art, Modules/MinimapLookView.lua) covers the minimap while you look,
-- the same size and shape, centred on you at first, with your arrow.
--
-- It goes back to the real minimap (a short fade) when you start moving,
-- after 6 seconds without a drag or scroll, on right-click, or at once on
-- Escape (the game's own list of windows it closes), in a fight or on a
-- loading screen. Nothing shows in a fight.
--
-- The game's minimap is never changed: no script, hook, zoom or key on it
-- or any of the game's frames. EraUI's own catcher frame sits on it
-- (anchored to it) and takes the mouse only while the key is held with the
-- pointer over the map, so every other click (pings, tracking) is the
-- game's as always. The game's tooltip is never used.
local Module = {}
EraUI:RegisterModule("MinimapLook", Module)

local C = {
    NAME = "EraUIMinimapLook",
    IDLE = 6, -- seconds without a drag or scroll before it goes back
    FADE = .3, -- seconds the panel takes to fade out
    TICK = .1, -- the arrow, the move check and the idle check, 10 times a second
    WATCH = .05, -- how often the pointer is checked while the key is held
    MOVE = .001, -- a change in your spot on your zone (0 to 1) this big is moving
    KEYS = {"alt", "ctrl", "shift"},
    NAMES = {"Alt", "Ctrl", "Shift"},
    EVENTS = {"MODIFIER_STATE_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD",
        "ZONE_CHANGED_NEW_AREA", "MAP_EXPLORATION_UPDATED"},
}
Module.C = C

-- What it keeps: its two frames, and how things stand.
local S = {from = {}, tick = 0, watched = 0}

local function View() return EraUI.MinimapLookView end

local function Enabled()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("minimapLook") == true
end

-- The chosen key, held right now.
local function KeyDown()
    local key = EraUI:GetSetting("minimapLookKey")
    local test = IsAltKeyDown
    if key == "ctrl" then test = IsControlKeyDown elseif key == "shift" then test = IsShiftKeyDown end
    if type(test) ~= "function" then return false end
    local ok, down = pcall(test)
    if not ok or View().IsSecret(down) then return false end
    return down and true or false
end

local function InFight()
    if S.fight then return true end
    if type(InCombatLockdown) ~= "function" then return false end
    local ok, locked = pcall(InCombatLockdown)
    return ok and not View().IsSecret(locked) and locked and true or false
end

-- Round unless EraUI's Square Minimap is worn or another addon says the
-- minimap is square (the GetMinimapShape convention, only read).
local function Round()
    local classic = EraUI.Classic
    if type(classic) == "table" and type(classic.SquareMinimapOn) == "function" and classic.SquareMinimapOn() == true then
        return false
    end
    local shape = rawget(_G, "GetMinimapShape")
    if type(shape) == "function" then
        local ok, answer = pcall(shape)
        if ok and View().Text(answer) == "SQUARE" then return false end
    end
    return true
end

-- The pointer over the map itself (inside the circle when it's round).
local function OverMap()
    local V, catcher = View(), S.catcher
    if not catcher or type(GetCursorPosition) ~= "function" then return false end
    local x, y = GetCursorPosition()
    x, y = V.Number(x), V.Number(y)
    local scale = V.Number(catcher:GetEffectiveScale())
    local cx, cy = catcher:GetCenter()
    cx, cy = V.Number(cx), V.Number(cy)
    local w, h = V.Number(catcher:GetWidth()), V.Number(catcher:GetHeight())
    if not (x and y and scale and cx and cy and w and h) or scale <= 0 or w < 1 or h < 1 then return false end
    local dx, dy = (x / scale - cx) / (w / 2), (y / scale - cy) / (h / 2)
    if S.round then return dx * dx + dy * dy <= 1 end
    return math.abs(dx) <= 1 and math.abs(dy) <= 1
end

local function SetMouse(on)
    on = on and true or false
    if S.mouse == on or not S.catcher then return end
    S.mouse = on
    S.catcher:EnableMouse(on)
    S.catcher:EnableMouseWheel(on)
end

-- While the key is held: the mouse taken only over the map.
local function Watch(_, elapsed)
    S.watched = S.watched + (View().Number(elapsed) or 0)
    if S.watched < C.WATCH then return end
    S.watched = 0
    if not Enabled() or InFight() or not KeyDown() then
        SetMouse(false)
        S.catcher:SetScript("OnUpdate", nil)
        return
    end
    SetMouse(OverMap())
end

-- The key pressed or let go (or a fight over): the watch starts or stops.
local function Modifier()
    if not S.catcher then return end
    if Enabled() and not InFight() and KeyDown() then
        S.round = Round()
        S.watched = 0
        S.catcher:SetScript("OnUpdate", Watch)
        SetMouse(OverMap())
    else
        S.catcher:SetScript("OnUpdate", nil)
        SetMouse(false)
    end
end

-- Opens the panel over the minimap, or keeps it open. False in a fight or
-- with no map for here.
local function Open()
    local V, panel = View(), S.panel
    if not panel or InFight() then return false end
    S.lastInput = V.Now()
    if S.looking then
        S.fade = nil
        panel:SetAlpha(1)
        return true
    end
    S.round = Round()
    V.SetRound(S.round)
    panel:SetAlpha(1)
    panel:Show()
    if not V.Open() then
        panel:Hide()
        return false
    end
    S.looking, S.fade, S.tick = true, nil, 0
    local x, y = V.HomeSpot()
    S.from.x, S.from.y = x, y
    return true
end

-- Back to the real minimap: a short fade, or at once.
local function Close(now)
    if not S.looking or not S.panel then return end
    if now then
        S.panel:Hide()
    elseif not S.fade then
        S.fade = C.FADE
    end
end
Module.Close = function(_, now) Close(now) end

-- Your spot on your zone moved since the panel opened.
local function Moved()
    local x, y = View().HomeSpot()
    if not x then return false end
    if not S.from.x then
        S.from.x, S.from.y = x, y
        return false
    end
    return math.abs(x - S.from.x) > C.MOVE or math.abs(y - S.from.y) > C.MOVE
end

local function PanelUpdate(_, elapsed)
    local V = View()
    elapsed = V.Number(elapsed) or 0
    if S.fade then
        S.fade = S.fade - elapsed
        if S.fade <= 0 then
            S.panel:Hide()
            return
        end
        S.panel:SetAlpha(S.fade / C.FADE)
    end
    V.Step(elapsed)
    if V.Dragging() then S.lastInput = V.Now() end
    S.tick = S.tick + elapsed
    if S.tick < C.TICK then return end
    S.tick = 0
    V.Tick()
    if InFight() then
        S.panel:Hide()
        return
    end
    if S.fade then return end
    if V.Now() - (S.lastInput or 0) >= C.IDLE or Moved() then Close() end
end

local function PanelHidden()
    S.looking, S.fade = false, nil
    View().Close()
    S.panel:SetAlpha(1)
end

local function Pressed(_, button)
    if InFight() then return end
    if button == "RightButton" then
        Close()
    elseif button == "LeftButton" and Open() then
        View().Press()
    end
end

local function Released(_, button)
    if button == "LeftButton" then View().Release() end
end

-- Scrolling down opens it; scrolling up only zooms back in while it's open.
local function Wheel(_, delta)
    local V = View()
    delta = V.Number(delta)
    if not delta or delta == 0 or InFight() then return end
    if not S.looking and delta > 0 then return end
    if not Open() then return end
    V.Wheel(delta)
end

local function OnEvent(_, event)
    if event == "MODIFIER_STATE_CHANGED" then
        Modifier()
    elseif event == "PLAYER_REGEN_DISABLED" then
        S.fight = true
        Modifier()
        if S.panel then S.panel:Hide() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        S.fight = false
        Modifier()
    elseif event == "MAP_EXPLORATION_UPDATED" then
        if S.looking then View().Explore() end
    elseif S.panel then
        S.panel:Hide() -- a loading screen or a new zone
    end
end

local function Build()
    if S.catcher then return end
    local catcher = CreateFrame("Frame", nil, UIParent)
    catcher:SetAllPoints(Minimap)
    catcher:SetFrameStrata("MEDIUM")
    catcher:SetScript("OnEvent", OnEvent)
    catcher:SetScript("OnMouseDown", Pressed)
    catcher:SetScript("OnMouseUp", Released)
    catcher:SetScript("OnMouseWheel", Wheel)
    -- Off again after the handlers: the game turns the mouse on as a frame
    -- gets them.
    catcher:EnableMouse(false)
    catcher:EnableMouseWheel(false)
    S.catcher, S.mouse = catcher, false
    local panel = CreateFrame("Frame", C.NAME, catcher)
    panel:SetAllPoints(catcher)
    panel:SetFrameLevel((View().Number(catcher:GetFrameLevel()) or 1) + 2)
    panel:EnableMouse(false)
    panel:Hide()
    S.panel = panel
    View().Build(panel)
    panel:SetScript("OnUpdate", PanelUpdate)
    panel:SetScript("OnHide", PanelHidden)
    -- Escape closes it, through the game's own list (never a key binding).
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, C.NAME) end
end

function Module:Refresh()
    local on = Enabled() and _G.Minimap ~= nil and View() ~= nil
    if not on then
        if S.catcher then
            S.panel:Hide()
            S.catcher:SetScript("OnUpdate", nil)
            SetMouse(false)
            S.catcher:UnregisterAllEvents()
            S.catcher:Hide()
        end
        return
    end
    Build()
    S.catcher:Show()
    for _, event in ipairs(C.EVENTS) do S.catcher:RegisterEvent(event) end
    S.fight = false
    S.fight = InFight()
    Modifier()
end

function Module:Initialize()
    self:Refresh()
end

-- For the tests.
function Module:Catcher() return S.catcher end
function Module:Panel() return S.panel end
function Module:Looking() return S.looking == true end
function Module:State() return S end

-- The rows on Map & Minimap (Core/Settings.lua calls this with its tick
-- maker): the switch, then Key, shown while it's on.
function Module:BuildRows(frame, MakeCheck)
    local Rows = EraUI.SettingsRows
    local switch = MakeCheck(frame, "Look-around Minimap", "minimapLook", nil,
        "Hold Alt over the minimap, then drag to look around or scroll down to zoom out.", false)
    switch.searchText = switch.searchText .. " minimap map look around drag pan move zoom out further zone continent alt"
    local row
    local function Index()
        local value = EraUI:GetSavedSetting("minimapLookKey")
        for i, id in ipairs(C.KEYS) do if id == value then return i end end
        return 1
    end
    row = Rows.Choice(frame, "minimapLookKey", "Key", C.NAMES, function(index)
        if row.dependencyDisabled then row:SetChecked(); return end
        EraUI:SetSetting("minimapLookKey", C.KEYS[index] or C.KEYS[1])
        row:SetChecked()
        Modifier()
        EraUI:Status("Look-around Minimap: hold " .. (C.NAMES[index] or C.NAMES[1]) .. " over the minimap.")
    end)
    row.SetChecked = function() Rows.SelectChoice(row, Index()) end
    row:HookScript("OnShow", function() row:SetChecked() end)
    row.summary = "The key you hold over the minimap."
    row.searchText = "minimap look around key alt ctrl control shift hold"
end
