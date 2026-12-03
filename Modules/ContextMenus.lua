local _, EraUI = ...

-- Context Menus (/era > Windows & Tooltips; off by default, needs Dark Mode):
-- the game's right-click menus, and the dropdown lists that use the same box,
-- in near black with the grey bevel EraUI's tooltips wear. The bevel, the
-- tick boxes, the lines between groups and the row under the mouse follow the
-- Darkness slider; each menu takes the shade it has as it opens.
--
-- The game still makes every row and runs every click, so this only looks on:
--   * Every hook is a post-hook. A menu row like Set Focus needs the game's
--     own untouched run, and a post-hook leaves that run as it was.
--   * Nothing is taken from the game's pools of menu pieces (no AttachTexture,
--     no AttachFrame) and no key is written on a menu or a row: those tables
--     are shared by every menu.
--   * Its pieces only get C setters (SetAlpha, SetVertexColor, SetTexture).
--     The game wipes them as it hands them out again, so each is coloured as
--     its menu is made and nothing has to be put back.
--   * The box is EraUI's own frame behind the rows, one per menu frame. It
--     takes no mouse and hides itself with its menu, so a menu frame used
--     next for another style never shows it.
-- All of it waits for a reload to come on or go off; off, nothing is hooked.
local Menus = {}
EraUI:RegisterModule("ContextMenus", Menus)

local BORDER = "Interface\\AddOns\\EraUI\\Media\\TooltipBorder.tga"
local BACK = "common-dropdown-bg" -- the game's own box
-- How far the box reaches past the menu's own rectangle: about where the
-- game's art stops before its shadow.
local SIDE, TOP, FOOT = 5, 1, -4

local boxes = setmetatable({}, { __mode = "k" }) -- menu frame: its box

local function Shade()
    local grey = EraUI.Classic and EraUI.Classic.DarkGrey
    if not grey then return 1 end
    return math.min(1, (grey()) / .42) -- as the tooltips' bevel (Modules/AuraStyle.lua)
end

-- The small pieces' grey: the close buttons' (never too dark to see).
local function Grey()
    local grey = EraUI.Classic and EraUI.Classic.DarkCrossGrey
    if grey then return grey() end
    return .6, .6, .6
end

function Menus:On()
    return EraUI:GetSetting("enabled") and EraUI:GetSetting("contextMenus") and EraUI:GetSetting("darkMode") and true or false
end

local function Box(menu)
    local box = boxes[menu]
    if box then return box end
    box = CreateFrame("Frame", nil, menu, "BackdropTemplate")
    box:SetPoint("TOPLEFT", menu, "TOPLEFT", -SIDE, TOP)
    box:SetPoint("BOTTOMRIGHT", menu, "BOTTOMRIGHT", SIDE, -FOOT)
    box:EnableMouse(false)
    box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = BORDER, edgeSize = 16,
        insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    box:SetBackdropColor(.016, .016, .02, .92)
    box:SetScript("OnHide", function(self) self:Hide() end)
    box:Hide()
    boxes[menu] = box
    return box
end

-- The game's own box in a menu it has just made, or nil (its art changed, or
-- another style's): then that menu is left as it is.
local function Back(menu)
    for _, region in ipairs({ menu:GetRegions() }) do
        if region:IsObjectType("Texture") and region:GetAtlas() == BACK then return region end
    end
end

local function Dress(menu)
    if menu:IsForbidden() then return end
    local back = Back(menu)
    if not back then return end
    local box, shade = Box(menu), Shade()
    box:SetFrameLevel(menu:GetFrameLevel())
    box:SetBackdropBorderColor(shade, shade, shade, 1)
    box:Show()
    back:SetAlpha(0)
end

-- A row's highlight: a flat grey. (Added light, as the game's is, and by its
-- vertex colour: the game sets its desaturation and alpha itself.)
local function Highlight(row)
    local glow = row.highlight
    if not glow then return end
    local r, g, b = Grey()
    glow:SetTexture("Interface\\Buttons\\WHITE8X8")
    glow:SetVertexColor(r * .5, g * .5, b * .5)
end

-- The square or ring a tick or a choice sits in (the tick stays yellow).
local function Mark(row)
    local edge = row.leftTexture1
    if edge then edge:SetVertexColor(Grey()) end
end

local function Line(row)
    for _, region in ipairs({ row:GetRegions() }) do
        if region:IsObjectType("Texture") then
            region:SetDesaturated(true)
            region:SetVertexColor(Grey())
        end
    end
end

function Menus:Start()
    if self.started or not self:On() then return end
    if type(MenuStyle1Mixin) ~= "table" or type(MenuStyle1Mixin.Generate) ~= "function" then return end
    self.started = true
    hooksecurefunc(MenuStyle1Mixin, "Generate", Dress)
    local variants, templates = MenuVariants, MenuTemplates
    if type(variants) == "table" then
        if variants.CreateHighlight then hooksecurefunc(variants, "CreateHighlight", Highlight) end
        if variants.CreateDivider then hooksecurefunc(variants, "CreateDivider", Line) end
    end
    if type(templates) == "table" and templates.CreateSelectionTextures then
        hooksecurefunc(templates, "CreateSelectionTextures", Mark)
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    Menus:Start()
end)
