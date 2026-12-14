local _, EraUI = ...
-- Easy Fishing (/era > Screen & Cursor > Screen): with a fishing pole in your
-- hands, double right-click the world to cast Fishing.
--
-- No key is ever bound: the first right-click puts a small invisible button of
-- ours (the game's own secure spell button) under your pointer for a moment,
-- so the second lands on it and casts. Never in a fight (the game itself hides
-- the button as one starts), on a creature or player, mounted, or with loot
-- open.
local Module = {}
EraUI:RegisterModule("EasyFishing", Module)

local FISHING = 7620
local WEAPON, POLE = 2, 20
local SIZE, WINDOW = 48, .4 -- the button; how soon the second click must come
local button, armed, events, hooked

local function Active()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("easyFishing") == true
end

function Module.HasPole()
    local id = GetInventoryItemID("player", 16)
    if not id then return false end
    local _, _, _, _, _, class, sub = C_Item.GetItemInfoInstant(id)
    return class == WEAPON and sub == POLE
end

-- By name, so your highest rank casts.
local function SpellName()
    return C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(FISHING) or "Fishing"
end

local function Park()
    if not button or InCombatLockdown() then return end
    armed = nil
    button:ClearAllPoints()
    button:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", -SIZE, -SIZE)
end

local function Build()
    button = CreateFrame("Button", "EraUIEasyFishing", UIParent, "SecureActionButtonTemplate")
    button:SetSize(SIZE, SIZE)
    button:SetFrameStrata("TOOLTIP")
    button:RegisterForClicks("RightButtonUp")
    button:SetAttribute("useOnKeyDown", false) -- cast as the click lets go
    button:SetAttribute("type", "spell")
    button:SetAttribute("spell", SpellName())
    button:SetScript("PostClick", Park)
    Park()
end

local function WorldClick(_, mouse)
    if mouse ~= "RightButton" or not Active() or not button or InCombatLockdown() then return end
    if UnitExists("mouseover") or IsMounted() then return end
    if LootFrame and LootFrame:IsShown() or not Module.HasPole() then return end
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    button:SetAttribute("spell", SpellName())
    button:ClearAllPoints()
    button:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
    local mine = {}
    armed = mine
    C_Timer.After(WINDOW, function() if armed == mine then Park() end end)
end

-- Fishing Keys (its own option): the key you set on "Fish" in the game's Key
-- Bindings casts Fishing, and the game's own Interact key clicks the bobber.
-- The bobber is only reached with the game's soft targeting for things you
-- interact with, so that's on while you fish and goes back to your own setting
-- after. No key is ever changed here.
local KEY = "EraUIFishingKey"
local SOFT = {{"SoftTargetInteract", "3"}, {"SoftTargetInteractArc", "2"}, {"SoftTargetInteractRange", "60"}}
local keyButton, casting

local function KeyActive()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("fishingKey") == true
end

-- Your own soft targeting kept while you fish (saved, so a game closed
-- mid-cast still gives it back), and put back after.
local function Soft(on)
    if not (C_CVar and C_CVar.GetCVar and EraUIDB) or InCombatLockdown() then return end
    if on then
        if EraUIDB.fishingSoftTarget then return end
        local kept = {}
        for _, pair in ipairs(SOFT) do
            local fine, value = pcall(C_CVar.GetCVar, pair[1])
            if fine and type(value) == "string" then kept[pair[1]] = value end
        end
        EraUIDB.fishingSoftTarget = kept
        for _, pair in ipairs(SOFT) do if kept[pair[1]] then pcall(C_CVar.SetCVar, pair[1], pair[2]) end end
    elseif EraUIDB.fishingSoftTarget then
        for name, value in pairs(EraUIDB.fishingSoftTarget) do pcall(C_CVar.SetCVar, name, value) end
        EraUIDB.fishingSoftTarget = nil
    end
end

local function IsFishing(spell)
    if issecretvalue and issecretvalue(spell) or type(spell) ~= "number" then return false end
    return C_Spell.GetSpellName(spell) == SpellName()
end

local function BuildKey()
    casting = CreateFrame("Frame")
    casting:SetScript("OnEvent", function(_, event, _, _, spell)
        if event == "PLAYER_REGEN_ENABLED" then
            if not UnitChannelInfo("player") then Soft(false) end
        elseif event == "UNIT_SPELLCAST_CHANNEL_START" then
            if IsFishing(spell) then Soft(true) end
        else
            Soft(false)
        end
    end)
end

local function RefreshKey()
    if KeyActive() then
        if not casting then BuildKey() end
        keyButton:SetAttribute("type", "spell")
        keyButton:SetAttribute("spell", SpellName())
        casting:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
        casting:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
        casting:RegisterEvent("PLAYER_REGEN_ENABLED")
    elseif casting then
        casting:UnregisterAllEvents()
        keyButton:SetAttribute("type", nil)
        Soft(false)
    end
end

function Module:Refresh()
    if InCombatLockdown() then return end -- asked again when the fight ends
    RefreshKey()
    local on = Active()
    if on and not button then Build() end
    if not button then return end
    if on then
        RegisterStateDriver(button, "visibility", "[combat] hide; show")
        if not hooked then
            hooked = true
            WorldFrame:HookScript("OnMouseDown", WorldClick)
        end
    else
        UnregisterStateDriver(button, "visibility")
        button:Hide()
    end
    Park()
end

function Module:Initialize()
    events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:SetScript("OnEvent", function() if Active() or button or KeyActive() or casting then Module:Refresh() end end)
    -- The button the key clicks is there whatever the option says, and does
    -- nothing while it's off. It acts as the key lets go.
    keyButton = CreateFrame("Button", KEY, UIParent, "SecureActionButtonTemplate")
    keyButton:RegisterForClicks("AnyDown", "AnyUp")
    keyButton:SetAttribute("useOnKeyDown", false)
    Soft(false) -- left over from a game closed mid-cast
    if Active() or KeyActive() then self:Refresh() end
end
