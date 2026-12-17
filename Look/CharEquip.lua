-- The equipment pane (Classic look, "characterSheet"): a small page arrow
-- near the window's top right opens the game's own Equipment Manager in a
-- dialog docked to the right of the 1.x window, the way Wrath did it. Two
-- tabs at its top switch it to the game's own titles list (the side pane
-- this look hides would otherwise be the only way to pick a title: a
-- player's question, 18 Dec 2026). The set buttons, saving, equipping and
-- picking a title are all the game's.
local _, EraUI = ...
local ns = EraUI.Classic
local Look = EraUI.Look
local C = Look.Char

local PANE_W, PANE_H = 262, 440
local INSIDE = 8 -- the dialog border's own width, each side
local LIST_TOP = 56 -- the game's list starts this far down, under the tabs
local TAB_W, TAB_H = 112, 20
local MODES = { "sets", "titles" }
local eq = { open = false, mode = "sets", placed = {}, anchors = {}, tabs = {} }

-- The game's pane for a mode: its set list or its titles list.
local function Pane(mode)
    local paper = PaperDollFrame
    if not paper then return nil end
    if mode == "titles" then return paper.TitleManagerPane end
    return paper.EquipmentManagerPane
end

local function Heading(mode)
    if mode == "titles" then return C.Text("PAPERDOLL_SIDEBAR_TITLES", "Titles") end
    return C.Text("EQUIPMENT_MANAGER", "Equipment Manager")
end

function C.EquipmentOpen()
    return eq.open and eq.mode == "sets"
end

function C.TitlesOpen()
    return eq.open and eq.mode == "titles"
end

-- How far the open dialog reaches past the art's right edge (0 while it
-- isn't up).
function C.EquipmentExtent()
    if C.active and eq.open and eq.dialog and eq.dialog:IsShown() then return PANE_W - 2 * INSIDE end
    return 0
end

local function PaintArrow()
    local arrow = eq.arrow
    if not arrow then return end
    local way = eq.open and "PrevPage" or "NextPage"
    arrow:SetNormalTexture(C.BUTTONS .. "UI-SpellbookIcon-" .. way .. "-Up")
    arrow:SetPushedTexture(C.BUTTONS .. "UI-SpellbookIcon-" .. way .. "-Down")
end

-- The picked tab bright and underlined, the other plain.
local function PaintTabs()
    for mode, tab in pairs(eq.tabs) do
        local picked = mode == eq.mode
        tab.label:SetFontObject(picked and GameFontHighlightSmall or GameFontNormalSmall)
        tab.line:SetShown(picked)
    end
end

local function Remember(list)
    if eq.anchors[list] then return end
    local points = {}
    for i = 1, list:GetNumPoints() do points[i] = { list:GetPoint(i) } end
    eq.anchors[list] = points
end

-- One of the game's lists into the dialog, its own art faded.
local function Place(list, dialog)
    if not (list and C.Free(list)) then return end
    Remember(list)
    list:ClearAllPoints()
    list:SetPoint("TOPLEFT", dialog, "TOPLEFT", 14, -LIST_TOP)
    list:SetPoint("BOTTOMRIGHT", dialog, "BOTTOMRIGHT", -12, 12)
    eq.placed[list] = true
    Look.EachRegion(list, function(piece)
        if piece.IsObjectType and piece:IsObjectType("Texture") then Look.Fade(piece) end
    end)
    local level = math.max(Look.Number(PaperDollFrame:GetFrameLevel()) or 1, (Look.Number(list:GetFrameLevel()) or 1) - 1)
    dialog:SetFrameLevel(level)
    if not list:IsShown() then list:Show() end
end

-- One of the game's lists out of the way (the right pane it lives in is
-- hidden by this look).
local function Away(list)
    if list and list:IsShown() and (C.active or eq.placed[list]) and C.Free(list) then list:Hide() end
end

-- The dialog up or down with the window's state, the picked tab's list in
-- it while it is up.
function C.SyncEquipment()
    local dialog = eq.dialog
    if not dialog then return end
    if C.active and eq.open then
        dialog:Show()
        eq.title:SetText(Heading(eq.mode))
        for _, mode in ipairs(MODES) do
            if mode == eq.mode then Place(Pane(mode), dialog) else Away(Pane(mode)) end
        end
    else
        dialog:Hide()
        for _, mode in ipairs(MODES) do Away(Pane(mode)) end
    end
    PaintArrow()
    PaintTabs()
end

function C.SetEquipmentOpen(open)
    eq.open = open and true or false
    C.SyncEquipment()
    -- The side-pane hiding keeps the game's set list unmuted only while the
    -- dialog is open: run it now, so the list shows the moment it opens.
    if C.HideSidePane then Look.Try(C.HideSidePane) end
    if PlaySound and SOUNDKIT then
        PlaySound(eq.open and SOUNDKIT.IG_CHARACTER_INFO_OPEN or SOUNDKIT.IG_CHARACTER_INFO_CLOSE)
    end
    C.Signal()
end

-- A tab picked: its list in the open dialog.
function C.SetEquipmentPane(mode)
    if mode ~= "titles" then mode = "sets" end
    if eq.mode == mode then return end
    eq.mode = mode
    C.SyncEquipment()
    if C.HideSidePane then Look.Try(C.HideSidePane) end
    if PlaySound and SOUNDKIT then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
end

local function MakeTab(dialog, mode, text, x)
    local tab = CreateFrame("Button", nil, dialog)
    tab:SetSize(TAB_W, TAB_H)
    Look.Pin(tab, "TOP", dialog, "TOP", x, -30)
    tab:SetHighlightTexture("Interface\\FriendsFrame\\UI-FriendsFrame-HighlightBar-Blue")
    local glow = tab:GetHighlightTexture()
    if glow then glow:SetBlendMode("ADD") end
    local label = Look.OwnLabel(tab, "label", "GameFontNormalSmall", "OVERLAY")
    label:SetText(text)
    Look.Pin(label, "CENTER", tab, "CENTER", 0, 1)
    local line = Look.OwnTexture(tab, "line", "ARTWORK")
    line:SetColorTexture(1, 0.82, 0, 0.8)
    line:SetHeight(2)
    line:ClearAllPoints()
    line:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 10, 0)
    line:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -10, 0)
    tab:SetScript("OnClick", function() C.SetEquipmentPane(mode) end)
    eq.tabs[mode] = { button = tab, label = label, line = line }
end

local function MakeDialog(paper)
    local dialog = CreateFrame("Frame", "EraUIClassicEquipmentPane", paper, "BackdropTemplate")
    dialog:SetSize(PANE_W, PANE_H)
    dialog:EnableMouse(true)
    dialog:Hide()
    dialog:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", tile = true, tileSize = 32, edgeSize = 32,
        insets = { left = 11, right = 12, top = 12, bottom = 11 } })
    if ns.DarkBackdrop then ns.DarkBackdrop(dialog) end
    Look.Pin(dialog, "TOPLEFT", CharacterFrame, "TOPLEFT", C.ART_RIGHT - INSIDE + 2, -8)
    local plate = Look.OwnTexture(dialog, "plate", "ARTWORK")
    plate:SetTexture("Interface\\DialogFrame\\UI-DialogBox-Header")
    if ns.DarkWindowArt then ns.DarkWindowArt(plate, "frame") end
    plate:SetSize(300, 64)
    Look.Pin(plate, "TOP", dialog, "TOP", 0, 12)
    local title = Look.OwnLabel(dialog, "title", "GameFontNormal", "OVERLAY")
    title:SetText(C.Text("EQUIPMENT_MANAGER", "Equipment Manager"))
    Look.Pin(title, "TOP", plate, "TOP", 0, -14)
    local shut = CreateFrame("Button", nil, dialog, "UIPanelCloseButton")
    Look.Pin(shut, "TOPRIGHT", dialog, "TOPRIGHT", -6, -6)
    Look.SkinCloseButton(shut)
    shut:SetScript("OnClick", function() C.SetEquipmentOpen(false) end)
    eq.title = title
    MakeTab(dialog, "sets", C.Text("EQUIPMENT_MANAGER", "Equipment Manager"), -TAB_W / 2)
    MakeTab(dialog, "titles", Heading("titles"), TAB_W / 2)
    return dialog
end

local function MakeArrow(paper)
    local arrow = CreateFrame("Button", "EraUIClassicEquipmentToggle", paper)
    arrow:SetSize(24, 24)
    Look.Pin(arrow, "TOPRIGHT", CharacterFrame, "TOPRIGHT", -40, -50)
    arrow:SetHighlightTexture(C.BUTTONS .. "UI-Common-MouseHilight")
    local glow = arrow:GetHighlightTexture()
    if glow then glow:SetBlendMode("ADD") end
    arrow:SetScript("OnClick", function() C.SetEquipmentOpen(not eq.open) end)
    arrow:SetScript("OnEnter", function()
        Look.ShowTip(arrow, "RIGHT", { { C.Text("EQUIPMENT_MANAGER", "Equipment Manager"), 1, 1, 1 },
            { "Your equipment sets and titles.", 1, 0.82, 0 } })
    end)
    arrow:SetScript("OnLeave", function() Look.HideTip(arrow) end)
    return arrow
end

-- On every sheet apply: made the first time, then brought up to date.
function C.ApplyEquipment(paper)
    if not eq.dialog then
        eq.dialog = MakeDialog(paper)
        eq.arrow = MakeArrow(paper)
    end
    eq.arrow:Show()
    C.SyncEquipment()
end

-- The window turned off: the dialog and arrow down, the game's set list
-- and titles list given back their own places and art.
function C.RestoreEquipment()
    if not eq.dialog then return end
    eq.dialog:Hide()
    eq.arrow:Hide()
    for _, mode in ipairs(MODES) do
        local list = Pane(mode)
        if list then
            if eq.placed[list] and list:IsShown() and C.Free(list) then list:Hide() end
            local points = eq.anchors[list]
            if points and C.Free(list) then
                list:ClearAllPoints()
                for _, point in ipairs(points) do list:SetPoint(point[1], point[2], point[3], point[4], point[5]) end
            end
            eq.placed[list] = nil
            Look.EachRegion(list, function(piece)
                if piece.IsObjectType and piece:IsObjectType("Texture") then piece:SetAlpha(1) end
            end)
        end
    end
end
