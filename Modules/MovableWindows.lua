local _, EraUI = ...
-- Movable Windows (/era > Windows & Tooltips): drag a game window or a bag by
-- its title; it opens there from then on. Right-click the title to forget the
-- spot (the window goes back the next time it opens).
--
-- Each window gets one strip of ours over its title, between the portrait and
-- the close button. The game still lays its windows out as always; a
-- post-hook on the window's SetPoint puts a moved one straight back, the way
-- Movable Map does. Nothing is written on the game's frames, and a window the
-- game guards is left alone in a fight. The world map has its own option, the
-- quest log already moves by itself, and EraUI's spellbook and talents stay
-- put: their native buttons only follow them sideways.
local Module = {}
EraUI:RegisterModule("MovableWindows", Module)

local LEFT, RIGHT, TALL = 62, 58, 24 -- the strip: in from the portrait, in from the buttons, its height
local BAG_LEFT, BAG_RIGHT = 46, 30
local KEEP = 80 -- how much of a window always stays on screen
local ABOVE = 150 -- over a window's own art (the Classic trainer stands 120 up)
local MAX_BAGS = 13

local WINDOWS = {"CharacterFrame", "FriendsFrame", "MerchantFrame", "MailFrame", "BankFrame", "GossipFrame", "QuestFrame",
    "TradeFrame", "TaxiFrame", "ItemTextFrame", "PetStableFrame", "StableFrame", "TabardFrame", "GuildRegistrarFrame",
    "PetitionFrame", "DressUpFrame", "InspectFrame", "MacroFrame", "ClassTrainerFrame", "AuctionHouseFrame",
    "CommunitiesFrame", "GuildBankFrame", "ProfessionsFrame", "ProfessionsBookFrame", "PVEFrame", "LFGParentFrame",
    "LFGListingFrame", "LFGBrowseFrame", "CollectionsJournal", "AchievementFrame", "CalendarFrame", "AddonList",
    "ItemSocketingFrame"}

local strips = {} -- window -> our strip
local keys = {} -- window -> its saved key, or a function giving it
local placing, dragging, events

local function Active()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("movableWindows") == true
end

local function Number(value)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == "number" and value == value then return value end
end

-- The game guards it, and a fight is on.
local function Locked(window)
    return InCombatLockdown() and window:IsProtected() and true or false
end

local function Key(window)
    local key = keys[window]
    if type(key) == "function" then return key() end
    return key
end

local function Spots()
    if type(EraUIDB.windowPositions) ~= "table" then EraUIDB.windowPositions = {} end
    return EraUIDB.windowPositions
end

local function Spot(window)
    local key = Key(window)
    local spot = key and Spots()[key]
    if type(spot) == "table" and Number(spot.x) and Number(spot.y) then return spot end
end

-- x and y: the window's top left from the screen's, in the screen's own
-- units, so the title stays where it was put whatever the window's size.
local function Put(window, x, y)
    local ratio = window:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local wide = (Number(window:GetWidth()) or 0) * ratio
    x = math.max(KEEP - wide, math.min(UIParent:GetWidth() - KEEP, x))
    y = math.max(KEEP - UIParent:GetHeight(), math.min(0, y))
    placing = true
    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x / ratio, y / ratio)
    placing = false
    return x, y
end

local function Restore(window)
    if placing or dragging or not Active() or Locked(window) then return end
    local spot = Spot(window)
    if spot then Put(window, spot.x, spot.y) end
end

local function Cursor()
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    return x / scale, y / scale
end

local function Drop(strip)
    strip:SetScript("OnUpdate", nil)
    if not dragging then return end
    local drag = dragging
    dragging = nil
    if drag.newX and drag.key then Spots()[drag.key] = {x = drag.newX, y = drag.newY} end
end

local function Dragging(strip)
    if not dragging or not IsMouseButtonDown("LeftButton") or Locked(dragging.window) then return Drop(strip) end
    local x, y = Cursor()
    dragging.newX, dragging.newY = Put(dragging.window, dragging.x + x - dragging.fromX, dragging.y + y - dragging.fromY)
end

local function Lift(strip, window)
    if not Active() then return end
    if Locked(window) then return EraUI:Print("That window can't move in a fight.") end
    local left, top = Number(window:GetLeft()), Number(window:GetTop())
    if not (left and top) then return end
    local ratio = window:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local x, y = Cursor()
    dragging = {window = window, key = Key(window), fromX = x, fromY = y, x = left * ratio,
        y = top * ratio - UIParent:GetHeight()}
    strip:SetScript("OnUpdate", Dragging)
end

local function Forget(window)
    local key = Key(window)
    if not key or not Spots()[key] then return end
    Spots()[key] = nil
    EraUI:Print("That window opens in its usual place again next time.")
end

local function Adopt(window, key, bag)
    if strips[window] or type(window.HookScript) ~= "function" then return end
    if InCombatLockdown() then return end -- asked again when the fight ends
    keys[window] = key
    local strip = CreateFrame("Frame", nil, window)
    strips[window] = strip
    strip:SetHeight(TALL)
    strip:SetPoint("TOPLEFT", window, "TOPLEFT", bag and BAG_LEFT or LEFT, 0)
    strip:SetPoint("TOPRIGHT", window, "TOPRIGHT", bag and -BAG_RIGHT or -RIGHT, 0)
    strip:SetFrameLevel((Number(window:GetFrameLevel()) or 0) + ABOVE)
    strip:EnableMouse(true)
    strip:RegisterForDrag("LeftButton")
    strip:SetScript("OnDragStart", function(self) Lift(self, window) end)
    strip:SetScript("OnDragStop", Drop)
    strip:SetScript("OnHide", Drop)
    strip:SetScript("OnMouseUp", function(_, button) if button == "RightButton" then Forget(window) end end)
    strip:SetShown(Active())
    hooksecurefunc(window, "SetPoint", function() Restore(window) end)
    window:HookScript("OnShow", function() Restore(window) end)
    if window:IsShown() then Restore(window) end
end

-- A bag window is reused for whichever bag opens, so its spot goes by the bag.
local function BagKey(window)
    return function()
        local id = type(window.GetBagID) == "function" and Number(window:GetBagID()) or Number(window:GetID())
        return id and "bag" .. id or nil
    end
end

function Module:Find()
    for _, name in ipairs(WINDOWS) do
        local window = _G[name]
        if type(window) == "table" then Adopt(window, name) end
    end
    for i = 1, MAX_BAGS do
        local window = _G["ContainerFrame" .. i]
        if type(window) == "table" then Adopt(window, BagKey(window), true) end
    end
    if type(ContainerFrameCombinedBags) == "table" then Adopt(ContainerFrameCombinedBags, "bags", true) end
end

function Module:Refresh()
    local on = Active()
    if on then
        self:Find()
        if not events then
            events = CreateFrame("Frame")
            events:SetScript("OnEvent", function()
                if not Active() then return end
                Module:Find()
                for window in pairs(strips) do if window:IsShown() then Restore(window) end end
            end)
        end
        events:RegisterEvent("ADDON_LOADED")
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
    elseif events then
        events:UnregisterAllEvents()
    end
    for window, strip in pairs(strips) do
        strip:SetShown(on)
        if on and window:IsShown() then Restore(window) end
    end
end

function Module:Initialize()
    if Active() then self:Refresh() end
end
