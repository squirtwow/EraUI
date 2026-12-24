local _, EraUI = ...

-- Flyouts (/era > Action Bars > Flyouts; off by default). Hover an action
-- bar button and click the + on its edge for a flyout of your own spells,
-- items and macros (Modules/Flyouts.lua, the same file Forever Enhanced QoL
-- ships, does the work). This file gives it EraUI's side: frame names, this
-- character's saved flyouts (EraUIClassicCharDB.actionFlyouts), which way
-- they open (actionFlyoutDirection), chat lines through EraUI:Status, the
-- stand-in for Escape on the game's own list, the Key Bindings names
-- (Core/Init.lua) and the game's events; and the rows in /era. EraUI's
-- flyouts always run when ticked: with Forever Enhanced QoL's ticked too,
-- that one rests.
local M = {}
EraUI:RegisterModule("ActionFlyouts", M)

-- Arrow Colour (actionFlyoutArrowColour, a hex colour, gold by default) as
-- r, g, b; gold when it isn't one.
local GOLD = "FFD100"
function M.RGB()
    local hex = EraUI:GetSavedSetting("actionFlyoutArrowColour")
    if type(hex) ~= "string" or not hex:match("^%x%x%x%x%x%x$") then hex = GOLD end
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end

local F = EraUI.Flyouts
local DIRECTIONS = {"up", "down", "left", "right"}
local NAMES = {up = "up", down = "down", left = "to the left", right = "to the right"}

F.host = {
    prefix = "EraUI",
    store = function()
        if type(EraUIClassicCharDB) ~= "table" then EraUIClassicCharDB = {} end
        if type(EraUIClassicCharDB.actionFlyouts) ~= "table" then EraUIClassicCharDB.actionFlyouts = {} end
        return EraUIClassicCharDB.actionFlyouts
    end,
    direction = function() return EraUI:GetSavedSetting("actionFlyoutDirection") end,
    colour = function() return M.RGB() end,
    say = function(text) EraUI:Status(text) end,
    escape = function(frame)
        if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, frame:GetName()) end
    end,
    named = function(k, text) EraUI:SetFlyoutBindingName(k, text) end,
}

function M:Enabled()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("actionFlyouts") == true
end

function M:Initialize()
    self:Listen()
    self:Refresh()
end

-- Switched on: built and written (in a fight, when it ends). Off: every
-- arrow and flyout put away; the saved flyouts stay.
function M:Refresh()
    if self:Enabled() then F.Start() else F.Stop() end
end

function M:Listen()
    if self.events then return end
    local events = CreateFrame("Frame")
    self.events = events
    for _, event in ipairs(F.EVENTS) do pcall(events.RegisterEvent, events, event) end
    events:SetScript("OnEvent", function(_, event) F.OnEvent(event) end)
end

-- The rows on Action Bars > Flyouts (Core/Settings.lua calls this with its
-- tick maker and the colour picker's helpers): the switch, then which way
-- they open and the arrow's colour, shown while it's on.
function M:BuildRows(frame, MakeCheck, picker)
    local Rows = EraUI.SettingsRows
    local switch = MakeCheck(frame, "Flyouts", "actionFlyouts", nil, "Hover an action button and click + for a flyout of your own.", false)
    switch.searchText = switch.searchText .. " flyout flyouts action bar bars button buttons slot slots spells items macros arrow plus menu"
    local choice
    local function Index()
        local saved = EraUI:GetSavedSetting("actionFlyoutDirection")
        for i, id in ipairs(DIRECTIONS) do if id == saved then return i end end
        return 1
    end
    choice = Rows.Choice(frame, "actionFlyoutDirection", "Opens", {"Up", "Down", "Left", "Right"}, function(index)
        if choice.dependencyDisabled then choice:SetChecked(); return end
        local id = DIRECTIONS[index] or DIRECTIONS[1]
        EraUI:SetSetting("actionFlyoutDirection", id)
        choice:SetChecked()
        if F.on then F.ApplyAll() end
        EraUI:Status("Flyouts open " .. NAMES[id] .. (InCombatLockdown() and " when this fight ends." or "."))
    end)
    choice.SetChecked = function() Rows.SelectChoice(choice, Index()) end
    choice:HookScript("OnShow", function() choice:SetChecked() end)
    choice.summary = "Which way your flyouts open."
    choice.searchText = "flyout flyouts open opens direction way up down left right"
    local swatch = Rows.Colour(frame, "actionFlyoutArrowColour", "Arrow Colour", M.RGB)
    swatch.summary = "The colour of your flyouts' arrows."
    swatch.searchText = "flyout flyouts arrow arrows colour color picker gold"
    local function Save(hex)
        EraUI:SetSetting("actionFlyoutArrowColour", hex)
        swatch:SetChecked()
        F.PaintAll()
    end
    swatch:SetScript("OnClick", function()
        if swatch.dependencyDisabled or not picker then return end
        local old = EraUI:GetSavedSetting("actionFlyoutArrowColour") or GOLD
        local r, g, b = M.RGB()
        picker.open(r, g, b, function() Save(picker.picked()) end, function() Save(old) end)
    end)
end
