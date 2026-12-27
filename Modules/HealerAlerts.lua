local _, E = ...

-- Healer Alerts (/era > Group & Invites > Healer alerts, 27 Dec 2026): short
-- lines in the middle of the screen, made for healers: out of line of sight,
-- out of mana, stunned or silenced (with how long), and aggro while in a
-- group. A small "Low mana" line under them lights up below the percent
-- picked (20, 30 or 40). With Say It In Group Chat ticked, short words go to
-- party or raid chat too ("OOM", "Stunned"), once in 10 seconds for each
-- kind, and never out of a group. Drag the lines anywhere once unlocked; they
-- keep their place (healerAlertsPosition).
--
-- Forever keeps your mana secret, even out of a fight, so it is never read,
-- compared or added up here: the Low mana line's alpha comes from
-- UnitPowerPercent through a curve that is 1 below the limit and 0 from it
-- up, handed straight to SetAlpha (the way Modules/ClassReminders.lua fades
-- the pet health alert). That is also why low mana has no chat line: the
-- number is never known.
--
-- Chat: the game drops a send made from a timer. Whether one made straight
-- from a game event gets through on Forever isn't proven yet, so each send
-- goes through pcall and the line on screen always shows as well. The game's
-- tooltip is never used and no key is ever bound.
local M = {}
E:RegisterModule("HealerAlerts", M)

local C = {
    FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",
    SOLID = "Interface\\Buttons\\WHITE8X8",
    HOME_X = 0, HOME_Y = 160, -- the first-time spot: above the middle of the screen
    W = 260, H = 30,
    HOLD = 2, FADE = .8,     -- how long a line stays whole, then how long it fades
    CHAT_GAP = 10,           -- seconds between two chat lines of the same kind
    SOUND_GAP = 2,           -- seconds between two sounds of the same kind
    LIMITS = {20, 30, 40}, LIMIT = 30,
    MANA = (Enum and Enum.PowerType and Enum.PowerType.Mana) or 0,
    NO_MANA = {WARRIOR = true, ROGUE = true, DEATHKNIGHT = true},
    SOUNDS = {"RAID_WARNING", "IG_MAINMENU_OPTION_CHECKBOX_ON"},
    GOLD = {1, .82, 0}, MANA_BLUE = {.45, .7, 1},
}
-- What each kind says on screen and in chat, and its colour.
C.KINDS = {
    sight = {text = "Out of line of sight", chat = "Out of line of sight", colour = {1, .62, .2}},
    mana = {text = "Out of mana", chat = "OOM", colour = {.45, .7, 1}},
    control = {text = "Stunned", chat = "Stunned", colour = {1, .3, .3}},
    aggro = {text = "You have aggro", chat = "I have aggro", colour = {1, .3, .3}},
}
-- Loss of control that stops a healer casting, with the chat word for each.
-- Roots, disarms and slows are left out: you can still heal through them.
C.CONTROL = {
    STUN = "Stunned", STUN_MECHANIC = "Stunned", SILENCE = "Silenced", PACIFYSILENCE = "Silenced",
    FEAR = "Feared", FEAR_MECHANIC = "Feared", CHARM = "Charmed", POSSESS = "Mind controlled",
    CONFUSE = "Incapacitated", SLEEP = "Asleep", SCHOOL_INTERRUPT = "Locked out",
}

local S = {chatAt = {}, soundAt = {}, left = 0, aggro = false, dragging = false}

local function Enabled() return E:GetSetting("enabled") and E:GetSetting("healerAlerts") and true or false end
local function Public(v) return not (issecretvalue and issecretvalue(v)) end
local function Num(v) return type(v) == "number" and Public(v) and v == v and math.abs(v) ~= math.huge end
local function Str(v) return type(v) == "string" and Public(v) end
local function Now()
    local t = GetTime and GetTime()
    return Num(t) and t or 0
end

local function Limit()
    local v = tonumber(E:GetSetting("healerAlertsLowMana"))
    for _, n in ipairs(C.LIMITS) do if n == v then return v end end
    return C.LIMIT
end

-- Whether you use mana at all (a druid in a form still has a mana bar).
local function UsesMana()
    local ok, _, class = pcall(UnitClass, "player")
    if not ok or not Str(class) then return true end
    return not C.NO_MANA[class]
end

-- Reading the game's words ---------------------------------------------------

local function Same(message, global)
    return Str(global) and global ~= "" and string.lower(message) == string.lower(global)
end

-- The kind of a red error line, or nil: the game's own strings first, then the
-- words in them for a client whose string differs.
function M.ErrorKind(message)
    if not Str(message) or message == "" then return nil end
    local low = string.lower(message)
    if Same(message, SPELL_FAILED_LINE_OF_SIGHT) or Same(message, ERR_LINE_OF_SIGHT) or low:find("line of sight", 1, true) then
        return "sight"
    end
    if Same(message, ERR_OUT_OF_MANA) or low:find("not enough mana", 1, true) then return "mana" end
    -- "Not enough power" says mana only to someone who uses it.
    if Same(message, SPELL_FAILED_NO_POWER) and UsesMana() then return "mana" end
    return nil
end

-- The loss of control just added, from either form of the event: (index) or
-- (unit, index). Another unit's is none of ours. With no index, the newest.
local function ControlData(a, b)
    local api = C_LossOfControl
    if type(api) ~= "table" then return nil end
    if Str(a) and a ~= "player" then return nil end
    local index = Num(b) and b or Num(a) and a or nil
    local function Get(i)
        if not Num(i) then return nil end
        if api.GetActiveLossOfControlDataByUnit then
            local ok, data = pcall(api.GetActiveLossOfControlDataByUnit, "player", i)
            if ok and type(data) == "table" then return data end
        end
        if api.GetActiveLossOfControlData then
            local ok, data = pcall(api.GetActiveLossOfControlData, i)
            if ok and type(data) == "table" then return data end
        end
        return nil
    end
    if index then return Get(index) end
    local count = api.GetActiveLossOfControlDataCount
    local ok, n = false, nil
    if count then ok, n = pcall(count) end
    return ok and Get(n) or nil
end

-- The lines on screen ----------------------------------------------------------

local function Text(parent, size)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    if fs:SetFont(C.FONT, size, "OUTLINE") == false then fs:SetFont("Fonts\\FRIZQT__.TTF", size, "OUTLINE") end
    fs:SetShadowColor(0, 0, 0, 1)
    fs:SetShadowOffset(1, -1)
    fs:SetJustifyH("CENTER")
    fs:SetWordWrap(false)
    return fs
end

local function Box(f)
    f:SetBackdrop({bgFile = C.SOLID, edgeFile = C.SOLID, edgeSize = 1})
    f:SetBackdropColor(.04, .04, .05, .8)
    f:SetBackdropBorderColor(.541, .427, .169, 1)
end

local function Place()
    local f, spot = S.holder, E:GetSetting("healerAlertsPosition")
    f:ClearAllPoints()
    if type(spot) == "table" and Num(spot.x) and Num(spot.y) then
        f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", spot.x, spot.y)
    else
        f:SetPoint("CENTER", UIParent, "CENTER", C.HOME_X, C.HOME_Y)
    end
end

local function Save()
    local f = S.holder
    S.dragging = false
    f:StopMovingOrSizing()
    if f.SetUserPlaced then f:SetUserPlaced(false) end
    local left, top, height = f:GetLeft(), f:GetTop(), UIParent:GetHeight()
    if Num(left) and Num(top) and Num(height) then
        E:SetSetting("healerAlertsPosition", {x = math.floor(left + .5), y = math.floor(top - height + .5)})
        if E.SaveSettings then E:SaveSettings() end
    end
    Place()
end

-- The holder is sized as it is made (Forever may never draw a frame laid out
-- under one without a size) and takes the mouse only while unlocked.
local function Build()
    if S.holder then return end
    local f = CreateFrame("Frame", "EraUIHealerAlerts", UIParent)
    S.holder = f
    f:SetSize(C.W, C.H)
    f:SetFrameStrata("HIGH")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    if f.SetDontSavePosition then f:SetDontSavePosition(true) end
    f:EnableMouse(false)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        if not M.unlocked then return end
        S.dragging = true
        self:StartMoving()
    end)
    f:SetScript("OnDragStop", function() if S.dragging then Save() end end)
    f:SetScript("OnMouseUp", function(_, button) if button == "RightButton" and M.unlocked then M:SetUnlocked(false) end end)
    -- Off again after the handlers: the game turns the mouse on as a frame gets them.
    f:EnableMouse(false)

    local line = CreateFrame("Frame", nil, f, "BackdropTemplate")
    S.line = line
    line:SetSize(C.W, C.H)
    line:SetPoint("TOP", f, "TOP", 0, 0)
    Box(line)
    line:Hide()
    S.word = Text(line, 18)
    S.word:SetPoint("CENTER", line, "CENTER", 0, 0)

    local low = CreateFrame("Frame", nil, f, "BackdropTemplate")
    S.low = low
    low:SetSize(96, 20)
    low:SetPoint("TOP", f, "BOTTOM", 0, -4)
    Box(low)
    low:SetAlpha(0)
    local lowText = Text(low, 12)
    lowText:SetPoint("CENTER", low, "CENTER", 0, 0)
    lowText:SetTextColor(C.MANA_BLUE[1], C.MANA_BLUE[2], C.MANA_BLUE[3])
    lowText:SetText("Low mana")

    S.marker = f:CreateTexture(nil, "OVERLAY")
    S.marker:SetAllPoints(f)
    S.marker:SetColorTexture(.93, .75, .32, .25)
    S.marker:Hide()
    S.hint = Text(f, 10)
    S.hint:SetPoint("TOP", low, "BOTTOM", 0, -3)
    S.hint:SetText("Drag to move. Right-click to lock.")
    S.hint:Hide()
    Place()
end

-- The fade: whole for a moment, then out; the tick goes back to nothing as it
-- ends, so none of this runs between lines.
local function OnUpdate(self, elapsed)
    S.left = S.left - (elapsed or 0)
    if S.left > C.FADE then return end
    if S.left <= 0 then
        self:SetScript("OnUpdate", nil)
        self:Hide()
        self:SetAlpha(1)
        S.left = 0
        return
    end
    self:SetAlpha(S.left / C.FADE)
end

local function Show(text, colour, keep)
    Build()
    local line = S.line
    S.word:SetText(text)
    S.word:SetTextColor(colour[1], colour[2], colour[3])
    local w = S.word:GetStringWidth()
    line:SetWidth(math.max(160, math.floor((Num(w) and w or 0) + 28.5)))
    line:SetAlpha(1)
    line:Show()
    M.shown = text
    if keep then
        line:SetScript("OnUpdate", nil)
        S.left = 0
    else
        S.left = C.HOLD + C.FADE
        line:SetScript("OnUpdate", OnUpdate)
    end
end

local function Sound(kind)
    if E:GetSetting("healerAlertsSound") ~= true then return false end
    local kits = SOUNDKIT
    if type(kits) ~= "table" or type(PlaySound) ~= "function" then return false end
    local now, was = Now(), S.soundAt[kind]
    if was and now - was < C.SOUND_GAP then return false end
    for _, name in ipairs(C.SOUNDS) do
        local kit = kits[name]
        if kit ~= nil then
            S.soundAt[kind] = now
            pcall(PlaySound, kit)
            return true
        end
    end
    return false
end

-- Group chat ----------------------------------------------------------------

local function Channel()
    if IsInRaid and IsInRaid() then return "RAID" end
    if IsInGroup and IsInGroup() then return "PARTY" end
    return nil
end

local function Chat(kind, text)
    if E:GetSetting("healerAlertsChat") ~= true then return false end
    local channel = Channel()
    local send = SendChatMessage or (C_ChatInfo and C_ChatInfo.SendChatMessage)
    if not channel or type(send) ~= "function" then return false end
    local now, was = Now(), S.chatAt[kind]
    if was and now - was < C.CHAT_GAP then return false end
    S.chatAt[kind] = now
    local ok = pcall(send, text, channel)
    return ok and true or false
end

-- One alert: the line on screen, the sound, and the chat line where those are on.
function M:Alert(kind, text, chatText)
    local k = C.KINDS[kind]
    if not k or not Enabled() then return false end
    if not self.unlocked then Show(text or k.text, k.colour) end
    Sound(kind)
    Chat(kind, chatText or k.chat)
    return true
end

-- Low mana ---------------------------------------------------------------------

-- One curve, remade when the limit changes: a sheer drop just under it, so the
-- line is fully in or out.
local function Curve(limit)
    if S.curve and S.curveLimit == limit then return S.curve end
    if not (C_CurveUtil and C_CurveUtil.CreateCurve and UnitPowerPercent) then return nil end
    S.curveLimit = nil
    local ok = pcall(function()
        local c = S.curve or C_CurveUtil.CreateCurve()
        S.curve = c
        if Enum and Enum.LuaCurveType and c.SetType then c:SetType(Enum.LuaCurveType.Linear) end
        if c.ClearPoints then c:ClearPoints() end
        c:AddPoint(0, 1); c:AddPoint(limit / 100 - .001, 1); c:AddPoint(limit / 100, 0); c:AddPoint(1, 0)
    end)
    if not ok then S.curve = nil; return nil end
    S.curveLimit = limit
    return S.curve
end

function M:LowMana()
    local low = S.low
    if not low then return end
    if self.unlocked then low:SetAlpha(1); return end
    local dead = UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")
    if not Enabled() or not UsesMana() or (Public(dead) and dead) then low:SetAlpha(0); return end
    local curve = Curve(Limit())
    -- The secret answer goes straight into SetAlpha; it is never kept or tested.
    local ok = curve and pcall(function() low:SetAlpha(UnitPowerPercent("player", C.MANA, false, curve)) end)
    if not ok then low:SetAlpha(0) end
end

-- Events -----------------------------------------------------------------------

local function OnControl(a, b)
    local data = ControlData(a, b)
    if not data or not Str(data.locType) then return end
    local word = C.CONTROL[data.locType]
    if not word then return end
    local shown = Str(data.displayText) and data.displayText ~= "" and data.displayText or word
    local d = data.duration
    if Num(d) and d > 0 then shown = shown .. " (" .. math.max(1, math.floor(d + .5)) .. "s)" end
    M:Alert("control", shown, word)
end

-- Aggro only counts in a group: on your own you always have it. Said once as
-- it starts, again only after it has gone.
local function OnThreat(unit)
    if unit ~= nil and unit ~= "player" then return end
    if not (IsInGroup and IsInGroup()) then S.aggro = false; return end
    local ok, status = pcall(UnitThreatSituation, "player")
    if not ok then return end
    if status == nil then S.aggro = false; return end
    if not Num(status) then return end
    local high = status >= 2
    if high and not S.aggro then M:Alert("aggro") end
    S.aggro = high
end

local function OnEvent(_, event, a, b)
    if event == "PLAYER_ENTERING_WORLD" then M:Refresh(); return end
    if not Enabled() then return end
    if event == "UI_ERROR_MESSAGE" then
        local message = Str(b) and b or Str(a) and a or nil
        local kind = M.ErrorKind(message)
        if kind then M:Alert(kind) end
    elseif event == "LOSS_OF_CONTROL_ADDED" then
        OnControl(a, b)
    elseif event == "UNIT_THREAT_SITUATION_UPDATE" then
        OnThreat(a)
    elseif event == "PLAYER_REGEN_ENABLED" then
        S.aggro = false
    else
        M:LowMana()
    end
end

-- Moving, switching on and off -----------------------------------------------

function M:SetUnlocked(on)
    on = on and true or false
    if on and not (Enabled() and S.holder and S.holder:IsShown()) then return false end
    if not on and S.dragging then Save() end
    self.unlocked = on
    if S.holder then
        S.holder:EnableMouse(on)
        S.marker:SetShown(on)
        S.hint:SetShown(on)
        if on then Show("Healer alerts", C.GOLD, true) else S.line:Hide(); M.shown = nil end
        self:LowMana()
    end
    if self.watch then self.watch(on) end
    return true
end

function M:ResetPosition()
    E:SetSetting("healerAlertsPosition", nil)
    if E.SaveSettings then E:SaveSettings() end
    if S.holder and not S.dragging then Place() end
end

function M:Refresh()
    local events = S.events
    if not events then return end
    events:UnregisterAllEvents()
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    if not Enabled() then
        if self.unlocked then self:SetUnlocked(false) end
        if S.holder then S.holder:Hide() end
        S.aggro = false
        return
    end
    Build()
    for _, ev in ipairs({"UI_ERROR_MESSAGE", "LOSS_OF_CONTROL_ADDED", "PLAYER_REGEN_ENABLED"}) do
        pcall(events.RegisterEvent, events, ev)
    end
    for _, ev in ipairs({"UNIT_THREAT_SITUATION_UPDATE", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER"}) do
        pcall(events.RegisterUnitEvent, events, ev, "player")
    end
    S.holder:EnableMouse(self.unlocked == true) -- clicks only while you move it
    S.holder:Show()
    self:LowMana()
end

function M:Initialize()
    S.events = CreateFrame("Frame")
    S.events:SetScript("OnEvent", OnEvent)
    self:Refresh()
end

-- /era > Group & Invites > Healer alerts (Core/Settings.lua calls this with
-- its tick maker): the switch, then Move Alerts, Low Mana Warning, Say It In
-- Group Chat, Play A Sound and Reset Position, shown while it's on.
function M:BuildRows(frame, MakeCheck)
    local Rows = E.SettingsRows
    local switch = MakeCheck(frame, "Healer Alerts", "healerAlerts", nil,
        "Made for healers: lines on screen for line of sight, mana, stuns and aggro.", false)
    switch.searchText = switch.searchText .. " healer healing heal alert alerts line of sight los oom mana stun silence aggro threat callout"
    local unlock
    local function Label(on) unlock.button.label:SetText(on and "Lock" or "Unlock") end
    unlock = Rows.ButtonRow(frame, "healerAlertsUnlock", "Move Alerts", "Unlock", function()
        M.watch = Label
        local on = not M.unlocked
        if M:SetUnlocked(on) == false then
            E:Status("Healer Alerts: switch it on first.")
            return
        end
        Label(on)
        E:Status(on and "Healer Alerts: drag the gold box to move it. Lock, or right-click it, when you're done." or "Healer Alerts: locked.")
    end)
    unlock:HookScript("OnShow", function() M.watch = Label; Label(M.unlocked) end)
    unlock.summary = "Drag the alerts anywhere."
    unlock.searchText = "healer alerts move unlock lock drag position place"

    local names, row = {"20%", "30%", "40%"}, nil
    local function Index()
        local v = tonumber(E:GetSavedSetting("healerAlertsLowMana"))
        for i, n in ipairs(C.LIMITS) do if n == v then return i end end
        return 2
    end
    row = Rows.Choice(frame, "healerAlertsLowMana", "Low Mana Warning", names, function(index)
        if row.dependencyDisabled then row:SetChecked(); return end
        E:SetSetting("healerAlertsLowMana", C.LIMITS[index] or C.LIMIT)
        row:SetChecked()
        M:LowMana()
        E:Status("Healer Alerts: low mana shows below " .. (names[index] or "30%") .. ".")
    end)
    row.SetChecked = function() Rows.SelectChoice(row, Index()) end
    row:HookScript("OnShow", function() row:SetChecked() end)
    row.summary = "Low mana shows on screen below this much mana."
    row.searchText = "healer alerts low mana warning percent oom"

    local chat = MakeCheck(frame, "Say It In Group Chat", "healerAlertsChat", nil,
        "Short lines to party or raid chat, like OOM or Stunned.", false)
    chat.searchText = chat.searchText .. " healer alerts chat party raid say oom callout"
    local sound = MakeCheck(frame, "Play A Sound", "healerAlertsSound", nil, "A sound with each alert.", false)
    sound.searchText = sound.searchText .. " healer alerts sound noise"
    local place = Rows.ButtonRow(frame, "healerAlertsPlace", "Reset Position", "Reset", function()
        M:ResetPosition()
        E:Status("Healer Alerts: back where they start.")
    end)
    place.summary = "The alerts back where they start."
    place.searchText = "healer alerts position place reset move back"
end
