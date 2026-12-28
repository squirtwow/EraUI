local _, EraUI = ...
-- Macro List (/era > Character & Spells, /eramacros, or its key in the game's
-- Key Bindings): ready-made macros for every class. Pick one to see what it
-- does, what it needs and the macro itself; Make Macro adds it to your
-- character's macros and hands it to you to drop on a bar. Copy Text is for
-- the game's own Macros window.
--
-- The macros are Classic WoW Forever's (classicwowforever.com/macros), used
-- under CC BY 4.0 with the credit on the window (Modules/MacroListData.lua).
local Module = {}
EraUI:RegisterModule("MacroList", Module)

local Kit = EraUI.WindowKit
local Number = Kit.Number
local QUESTION = 134400 -- the question mark, which #showtooltip turns into the spell's icon
local CLASSES = {"DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR"}
local window, class, chosen
local read = {}

local function Active()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("macroList") == true
end

-- A class's macros out of its text, read the first time it's looked at.
function Module.Macros(token)
    if read[token] then return read[token] end
    local list, now = {}, nil
    for line in ((EraUI.MacroListData or {})[token] or ""):gmatch("[^\n]+") do
        if line:sub(1, 1) == "@" then
            local section, name, icon, about, needs = line:sub(2):match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)$")
            now = {section = section, name = name, icon = "Interface\\Icons\\" .. (icon or ""), about = about, needs = needs, code = ""}
            list[#list + 1] = now
        elseif now then
            now.code = now.code .. (now.code == "" and "" or "\n") .. line
        end
    end
    for _, macro in ipairs(list) do
        macro.words = (macro.name .. " " .. macro.section .. " " .. macro.about .. " " .. macro.code):lower()
    end
    read[token] = list
    return list
end

-- A macro's name in the game is 16 letters at most: cut at a word.
function Module.ShortName(name)
    if #name <= 16 then return name end
    local short = name:sub(1, 17):match("^(.*%S)%s") or name:sub(1, 16)
    for _, word in ipairs({"on", "of", "or", "and", "the", "a", "your", "to", "with", "from", "in"}) do
        short = short:gsub("%s" .. word .. "$", "")
    end
    return short:sub(1, 16)
end

-- The name typed in the box, else the macro's own cut to fit.
function Module.NameFor(macro, typed)
    typed = (typed or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if typed ~= "" then return typed:sub(1, 16) end
    return Module.ShortName(macro.name)
end

-- Adds it to this character's macros, else the shared ones; its number, or why not.
function Module.Make(macro, typed)
    if InCombatLockdown() then return nil, "Macros can't be made in a fight." end
    local shared, own = GetNumMacros()
    local most = Constants and Constants.MacroConsts or {}
    local maxOwn, maxShared = most.MAX_CHARACTER_MACROS or 18, most.MAX_ACCOUNT_MACROS or 120
    local mine = (Number(own) or 0) < maxOwn
    if not mine and (Number(shared) or 0) >= maxShared then return nil, "Your macros are full. Delete one in the Macros window first." end
    local icon = QUESTION
    if not macro.code:find("^#show") and GetFileIDFromPath then icon = Number(GetFileIDFromPath(macro.icon)) or QUESTION end
    local fine, index = pcall(CreateMacro, Module.NameFor(macro, typed), icon, macro.code, mine)
    if not fine or not Number(index) then return nil, "The game didn't take that macro." end
    return index, mine and "Made for this character." or "Made in your shared macros: this character's are full."
end

-- The window ------------------------------------------------------------------------------

local function ClassName(token)
    return LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[token] or token:sub(1, 1) .. token:sub(2):lower()
end
local function ClassColour(token)
    local colour = RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
    if colour then return colour.r, colour.g, colour.b end
    return 1, 1, 1
end

local function Show(macro)
    chosen = macro
    local page = window.page
    page:SetShown(macro ~= nil)
    if not macro then return end
    page.icon:SetTexture(macro.icon)
    page.name:SetText(macro.name)
    page.section:SetText(macro.section)
    page.about:SetText(macro.about)
    page.needs:SetText(macro.needs ~= "" and "Needs " .. macro.needs or "")
    page.code:SetText(macro.code)
    page.code:ClearFocus()
    page.title:SetText(Module.ShortName(macro.name))
    page.title:ClearFocus()
    page.said:SetText("")
end

local function Draw()
    local text = window.search:GetText() or ""
    local entries, section = {}, nil
    for _, macro in ipairs(Module.Macros(class)) do
        if Kit.Matches(macro.words, text) then
            if macro.section ~= section then
                section = macro.section
                entries[#entries + 1] = {heading = section}
            end
            entries[#entries + 1] = macro
        end
    end
    window.list.selected = chosen
    window.list:Fill(entries)
    window.none:SetShown(#entries == 0)
    for _, button in ipairs(window.classes) do
        button.ring:SetShown(button.token == class)
        button.icon:SetDesaturated(button.token ~= class)
        button.icon:SetAlpha(button.token == class and 1 or .65)
    end
end

local function PickClass(token)
    class = token
    local found
    for _, macro in ipairs(Module.Macros(token)) do found = found or macro end
    Show(found)
    Draw()
end

local function Paragraph(parent, above, gap, colour)
    local text = Kit.Text(parent, nil, colour)
    text:SetWordWrap(true)
    text:SetJustifyV("TOP")
    text:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -gap)
    text:SetPoint("RIGHT", parent, "RIGHT", -4, 0)
    return text
end

local function BuildPage()
    local page = CreateFrame("Frame", nil, window)
    page:SetPoint("TOPLEFT", window.list, "TOPRIGHT", 12, 0)
    page:SetPoint("BOTTOMRIGHT", -14, 48)
    page.icon = page:CreateTexture(nil, "ARTWORK")
    page.icon:SetSize(32, 32)
    page.icon:SetPoint("TOPLEFT")
    page.icon:SetTexCoord(.07, .93, .07, .93)
    page.name = Kit.Text(page, "GameFontNormal", Kit.GOLD)
    page.name:SetPoint("TOPLEFT", page.icon, "TOPRIGHT", 8, -1)
    page.name:SetPoint("RIGHT", -4, 0)
    page.section = Kit.Text(page, "GameFontDisableSmall")
    page.section:SetPoint("BOTTOMLEFT", page.icon, "BOTTOMRIGHT", 8, 1)
    page.about = Paragraph(page, page.icon, 10, Kit.WHITE)
    page.needs = Paragraph(page, page.about, 6, {.75, .75, .6})
    local box = CreateFrame("Frame", nil, page, "BackdropTemplate")
    Kit.Skin(box, .8, false)
    box:SetPoint("TOPLEFT", page.needs, "BOTTOMLEFT", 0, -10)
    box:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, 82)
    page.code = CreateFrame("EditBox", nil, box)
    page.code:SetMultiLine(true)
    page.code:SetAutoFocus(false)
    page.code:SetFontObject(ChatFontNormal or GameFontHighlightSmall)
    page.code:SetPoint("TOPLEFT", 8, -8)
    page.code:SetPoint("TOPRIGHT", -8, -8)
    page.code:SetScript("OnEscapePressed", page.code.ClearFocus)
    -- Read only: whatever is typed, the macro's own text comes back.
    page.code:SetScript("OnTextChanged", function(self, typed)
        if typed and chosen and self:GetText() ~= chosen.code then self:SetText(chosen.code) end
    end)
    -- What the macro is called in your Macros window: 16 letters, like the game's own.
    page.titleLabel = Kit.Text(page, nil, Kit.GOLD)
    page.titleLabel:SetPoint("BOTTOMLEFT", 2, 59)
    page.titleLabel:SetText("Name")
    page.title = Kit.Field(page, 16)
    page.title:SetSize(170, 24)
    page.title:SetPoint("LEFT", page.titleLabel, "RIGHT", 8, 0)
    page.title:SetScript("OnEscapePressed", page.title.ClearFocus)
    page.title:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        page.make:Click()
    end)
    page.make = Kit.Button(page, "Make Macro", 110, function()
        if not chosen then return end
        local index, said = Module.Make(chosen, page.title:GetText())
        if index then
            PickupMacro(index)
            said = said .. " Drop it on a bar."
        end
        page.said:SetText(said)
    end)
    page.make:SetPoint("BOTTOMLEFT", 0, 20)
    page.copy = Kit.Button(page, "Copy Text", 96, function()
        page.code:SetFocus()
        page.code:HighlightText()
        page.said:SetText("Press Ctrl+C.")
    end)
    page.copy:SetPoint("LEFT", page.make, "RIGHT", 6, 0)
    page.said = Kit.Text(page, nil, {.3, 1, .3})
    page.said:SetPoint("BOTTOMLEFT", 2, 2)
    window.page = page
end

local function Build()
    window = Kit.Window("EraUIMacroList", 640, 494, "Macro List")
    window.search = Kit.Search(window, 240, "Search macros", function() if window.page then Draw() end end)
    window.search:SetPoint("TOPLEFT", 14, -36)
    window.classes = {}
    for i, token in ipairs(CLASSES) do
        local button = CreateFrame("Button", nil, window)
        button:SetSize(26, 26)
        button:SetPoint("TOPRIGHT", -14 - (#CLASSES - i) * 31, -35)
        button.token = token
        button.ring = button:CreateTexture(nil, "BACKGROUND")
        button.ring:SetPoint("TOPLEFT", -2, 2)
        button.ring:SetPoint("BOTTOMRIGHT", 2, -2)
        button.ring:SetColorTexture(ClassColour(token))
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetAllPoints()
        button.icon:SetTexture("Interface\\Icons\\ClassIcon_" .. token:sub(1, 1) .. token:sub(2):lower())
        button:SetScript("OnClick", function() PickClass(token) end)
        button:SetScript("OnEnter", function(self) Kit.Tip(self, "TOP", {{ClassName(token), ClassColour(token)}}) end)
        button:SetScript("OnLeave", Kit.Untip)
        window.classes[i] = button
    end
    window.list = Kit.List(window, 22, function(row)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(18, 18)
        row.icon:SetPoint("LEFT", 4, 0)
        row.icon:SetTexCoord(.07, .93, .07, .93)
        row.name = Kit.Text(row)
        row.name:SetPoint("RIGHT", -4, 0)
    end, function(row, entry)
        local heading = entry.heading ~= nil
        row.icon:SetShown(not heading)
        row.name:SetPoint("LEFT", heading and 6 or 28, 0)
        row.name:SetText(entry.heading or entry.name)
        local colour = heading and Kit.GOLD or Kit.WHITE
        row.name:SetTextColor(colour[1], colour[2], colour[3])
        if not heading then row.icon:SetTexture(entry.icon) end
        row:EnableMouse(not heading)
    end, function(entry)
        if entry.heading then return end
        Show(entry)
        window.list.selected = entry
        window.list:Draw()
    end)
    window.list:SetPoint("TOPLEFT", 14, -70)
    window.list:SetPoint("BOTTOMLEFT", 14, 48)
    window.list:SetWidth(260)
    window.none = Kit.Text(window.list, "GameFontDisable")
    window.none:SetPoint("CENTER")
    window.none:SetText("No macros match.")
    BuildPage()
    -- The licence asks for this where you see the macros.
    window.credit = Kit.Text(window, "GameFontDisableSmall")
    window.credit:SetPoint("BOTTOMLEFT", 14, 11)
    window.credit:SetWordWrap(true)
    window.credit:SetText("Macros adapted from Classic WoW Forever, classicwowforever.com/macros\nCC BY 4.0 (creativecommons.org/licenses/by/4.0)")
end

function Module.Toggle()
    if not Active() then
        EraUI:Print("Macro List is off. Turn it on in /era > Character & Spells.")
        return
    end
    if not window then Build() end
    if window:IsShown() then return window:Hide() end
    window:Show()
    if not class then
        local _, mine = UnitClass("player")
        PickClass(EraUI.MacroListData and EraUI.MacroListData[mine] and mine or "DRUID")
    else
        Draw()
    end
end

function Module:Refresh()
    if Active() then
        if not SlashCmdList.ERAUIMACROS then
            SLASH_ERAUIMACROS1 = "/eramacros"
            SlashCmdList.ERAUIMACROS = function() Module.Toggle() end
        end
    elseif window then
        window:Hide()
    end
end

-- The key in the game's Key Bindings menu clicks this plain button.
function Module:Initialize()
    local key = CreateFrame("Button", "EraUIMacroListBind", UIParent)
    key:RegisterForClicks("AnyUp")
    key:SetScript("OnClick", function() Module.Toggle() end)
    if Active() then self:Refresh() end
end
