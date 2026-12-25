local _, EraUI = ...

-- Jump Counter (/era > Screen & Cursor > Screen > Jump counter, Squirt's
-- idea, 25 Dec 2026): a small box counting your jumps, kept for each
-- character (EraUIDB.jumpCounts, by the character's GUID), with All
-- Characters ticked a second line adding up every character's. Drag it
-- anywhere once unlocked; it keeps its place (jumpCounterPosition).
--
-- Forever's jump key runs the game's JumpOrAscendStart (Blizzard_FrameXML
-- Bindings_Camelot.xml, wow-ui-source forever), so a post-hook on it hears
-- each press without changing it. A press counts only from the ground: not
-- while already in the air (read the frame before, since the jump itself
-- starts the fall), swimming, flying or on a flight path. Nothing here
-- touches the game's frames, and the game's tooltip is never used.
local Module = {}
EraUI:RegisterModule("JumpCounter", Module)

local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local SOLID = "Interface\\Buttons\\WHITE8X8"
local HOME_X, HOME_Y = 0, 200 -- the first-time spot: above the middle of the screen
local GOLD = {1, .82, 0}

local frame, title, count, total, box, hint, events
local hooked, airborne, dragging = false, false, false

local function Number(v) return type(v) == "number" and v == v and math.abs(v) ~= math.huge end
local function Enabled() return EraUI:GetSetting("enabled") and EraUI:GetSetting("jumpCounter") and true or false end

-- 12345 -> "12,345".
local function Commas(n)
    local text = tostring(math.floor(n))
    local rest
    repeat
        text, rest = text:gsub("^(%d+)(%d%d%d)", "%1,%2")
    until rest == 0
    return text
end

local function Counts()
    EraUIDB = EraUIDB or {}
    if type(EraUIDB.jumpCounts) ~= "table" then EraUIDB.jumpCounts = {} end
    return EraUIDB.jumpCounts
end
local function Me()
    local guid = UnitGUID and UnitGUID("player")
    if type(guid) == "string" and guid ~= "" then return guid end
    return nil
end
function Module:Mine()
    local me = Me()
    local n = me and Counts()[me]
    return Number(n) and n or 0
end
function Module:All()
    local sum = 0
    for _, n in pairs(Counts()) do
        if Number(n) and n > 0 then sum = sum + n end
    end
    return sum
end

local function Paint()
    if not frame then return end
    count:SetText(Commas(Module:Mine()))
    local all = EraUIDB and EraUIDB.jumpCounterAll == true
    total:SetShown(all)
    if all then total:SetText("All characters: " .. Commas(Module:All())) end
    local w = math.max(title:GetStringWidth() + count:GetStringWidth() + 26, all and (total:GetStringWidth() + 20) or 0, 90)
    frame:SetSize(math.floor(w + .5), all and 40 or 26)
end

-- In the air, swimming, flying or on a flight path: a press there isn't a jump.
local function Grounded()
    if airborne then return false end
    if IsSwimming and IsSwimming() then return false end
    if IsFlying and IsFlying() then return false end
    if UnitOnTaxi and UnitOnTaxi("player") then return false end
    return true
end

local function Jumped()
    if not Enabled() then return end
    if not Grounded() then return end
    airborne = true -- (a second press before the next frame isn't another jump)
    local me = Me()
    if not me then return end
    local counts = Counts()
    counts[me] = (Number(counts[me]) and counts[me] or 0) + 1
    Paint()
end

local function Place()
    local spot = EraUI:GetSetting("jumpCounterPosition")
    frame:ClearAllPoints()
    if type(spot) == "table" and Number(spot.x) and Number(spot.y) then
        frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", spot.x, spot.y)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", HOME_X, HOME_Y)
    end
end

local function Save()
    dragging = false
    frame:StopMovingOrSizing()
    if frame.SetUserPlaced then frame:SetUserPlaced(false) end
    local left, top, height = frame:GetLeft(), frame:GetTop(), UIParent:GetHeight()
    if Number(left) and Number(top) and Number(height) then
        EraUI:SetSetting("jumpCounterPosition", {x = math.floor(left + .5), y = math.floor(top - height + .5)})
        if EraUI.SaveSettings then EraUI:SaveSettings() end
    end
    Place()
end

local function Build()
    if frame then return end
    frame = CreateFrame("Frame", "EraUIJumpCounter", UIParent, "BackdropTemplate")
    frame:SetSize(90, 26)
    frame:SetFrameStrata("MEDIUM")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    if frame.SetDontSavePosition then frame:SetDontSavePosition(true) end
    frame:SetBackdrop({bgFile = SOLID, edgeFile = SOLID, edgeSize = 1})
    frame:SetBackdropColor(.04, .04, .05, .8)
    frame:SetBackdropBorderColor(.541, .427, .169, 1)
    frame:EnableMouse(false)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        if not Module.unlocked then return end
        dragging = true
        self:StartMoving()
    end)
    frame:SetScript("OnDragStop", function() if dragging then Save() end end)
    frame:SetScript("OnMouseUp", function(_, button) if button == "RightButton" and Module.unlocked then Module:SetUnlocked(false) end end)
    -- Off again after the handlers: the game turns the mouse on as a frame
    -- gets them, and the box then ate clicks while locked.
    frame:EnableMouse(false)
    local function Text(size)
        local text = frame:CreateFontString(nil, "OVERLAY")
        if text:SetFont(FONT, size, "") == false then text:SetFont("Fonts\\FRIZQT__.TTF", size, "") end
        text:SetShadowColor(0, 0, 0, 1)
        text:SetShadowOffset(1, -1)
        return text
    end
    title = Text(12)
    title:SetPoint("TOPLEFT", 9, -7)
    title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    title:SetText("Jumps")
    count = Text(12)
    count:SetPoint("TOPRIGHT", -9, -7)
    count:SetTextColor(1, 1, 1)
    total = Text(10)
    total:SetPoint("TOPLEFT", 9, -23)
    total:SetTextColor(.75, .75, .75)
    box = frame:CreateTexture(nil, "OVERLAY")
    box:SetAllPoints(frame)
    box:SetColorTexture(.93, .75, .32, .25)
    box:Hide()
    hint = Text(10)
    hint:SetPoint("TOP", frame, "BOTTOM", 0, -3)
    hint:SetText("Drag to move. Right-click to lock.")
    hint:Hide()
    Place()
end

function Module:SetUnlocked(on)
    on = on and true or false
    if on and not (Enabled() and frame and frame:IsShown()) then return false end
    if not on and dragging then Save() end
    self.unlocked = on
    if frame then
        frame:EnableMouse(on)
        box:SetShown(on)
        hint:SetShown(on)
    end
    if self.watch then self.watch(on) end
    return true
end

function Module:ResetPosition()
    EraUI:SetSetting("jumpCounterPosition", nil)
    if EraUI.SaveSettings then EraUI:SaveSettings() end
    if frame and not dragging then Place() end
end

-- The frame before a press: in the air or not (IsFalling), only while it's on.
local function OnUpdate()
    airborne = IsFalling and IsFalling() and true or false
end

function Module:Refresh()
    local on = Enabled()
    if on and not hooked and type(JumpOrAscendStart) == "function" and hooksecurefunc then
        hooked = true
        hooksecurefunc("JumpOrAscendStart", Jumped)
    end
    if not on then
        if self.unlocked then self:SetUnlocked(false) end
        if frame then frame:Hide() end
        if events then events:SetScript("OnUpdate", nil) end
        return
    end
    Build()
    frame:EnableMouse(self.unlocked == true) -- clicks only while you move it
    if events then events:SetScript("OnUpdate", OnUpdate) end
    Paint()
    frame:Show()
end

-- The rows on Screen & Cursor > Screen (Core/Settings.lua calls this with
-- its tick maker): the switch, then Move Counter, All Characters and Reset
-- Position, shown while it's on.
function Module:BuildRows(frame, MakeCheck)
    local Rows = EraUI.SettingsRows
    local switch = MakeCheck(frame, "Jump Counter", "jumpCounter", nil, "A small box counting your jumps.", false)
    switch.searchText = switch.searchText .. " jump jumps jumping counter count number"
    local unlock
    local function Label(on) unlock.button.label:SetText(on and "Lock" or "Unlock") end
    unlock = Rows.ButtonRow(frame, "jumpCounterUnlock", "Move Counter", "Unlock", function()
        Module.watch = Label
        local on = not Module.unlocked
        if Module:SetUnlocked(on) == false then
            EraUI:Status("Jump Counter: switch it on first.")
            return
        end
        Label(on)
        EraUI:Status(on and "Jump Counter: drag the gold box to move it. Lock, or right-click it, when you're done." or "Jump Counter: locked.")
    end)
    unlock:HookScript("OnShow", function() Module.watch = Label; Label(Module.unlocked) end)
    unlock.summary = "Drag the counter anywhere."
    unlock.searchText = "jump counter move unlock lock drag position place"
    local all = MakeCheck(frame, "All Characters", "jumpCounterAll", nil, "A second line adding up every character's jumps.", false)
    all.searchText = all.searchText .. " jump jumps counter total account alts characters"
    local place = Rows.ButtonRow(frame, "jumpCounterPlace", "Reset Position", "Reset", function()
        Module:ResetPosition()
        EraUI:Status("Jump Counter: back where it starts.")
    end)
    place.summary = "The counter back where it starts."
    place.searchText = "jump counter position place reset move back"
end

function Module:Initialize()
    events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:SetScript("OnEvent", function() Module:Refresh() end)
    self:Refresh()
end
