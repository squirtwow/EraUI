local _, E = ...

-- /era > Frames & Nameplates > Nameplates: Debuff Sizes on Nameplates
-- (Look/PlateDebuffs.lua) under Enemy Nameplates, then while it's ticked
-- (Core/Settings.lua SHOWN_WITH) Everyone's Debuffs and the Large, Medium
-- and Small sizes, with a preview under the last. Core/Settings.lua calls
-- Build once its own rows are made, handing over its tick maker, so the two
-- ticks behave as every other: their clicks run its Debuff Sizes branch.
--
-- The Large and Medium lists sit in the left column beside them, in a box
-- under Friendly Nameplates (that row's inlinePanel, so /era's layout
-- measures it), shown only while the option is ticked: Squirt's call on
-- 7 Dec 2026, so the whole option fits on one screen. Each list's box
-- suggests matching debuffs as you type. The preview draws an enemy plate
-- as Look/PlateDebuffs.lua lays one out (Large beside it, Medium and Small
-- on one line over the name). The preview and the
-- list box are EraUI's own frames, never a game plate, each made once and
-- shown on its page only (never in search, which lists results instead of
-- rows). The lists are Look/PlateDebuffList.lua's; nothing here reads an
-- aura.
local PR = {}
E.PlateDebuffRows = PR

PR.WORDS = "debuff debuffs size sizes bigger big small cc crowd control blind fear sap kidney cheap shot polymorph sheep"
    .. " mortal strike hamstring nameplate nameplates plates list lists spells important icons"
PR.BOX_WIDTH, PR.PAD = 352, 10
-- three to a line, 7 apart, across the box (three since the longer default
-- lists, 7 Dec 2026, so the page still fits on one screen)
PR.CELL, PR.CELL_HEIGHT, PR.CELL_STEP, PR.PER_LINE, PR.CELL_GAP = 106, 15, 16, 3, 7
PR.HEADER = 22 -- a list's name, its box, Add and Reset
PR.HINT = "Type a name or spell ID. Every other debuff is Small."
PR.HEADING, PR.HEADING_HEIGHT = "Debuff Sizes: your spell lists (enemy nameplates)", 16
-- The preview as Look/PlateDebuffs.lua lays a plate out: Large beside the
-- plate (SIDE_GAP past the border), Medium then Small side by side on one
-- line from the game's debuff row (a new line only past ROW_WIDTH), GAP
-- apart, two icons each.
PR.GAP, PR.SIDE_GAP, PR.ROW_WIDTH, PR.NAME_HEIGHT = 2, 4, 128, 12
PR.SAMPLES = {
    { which = "large", icons = { { 2094, "Interface\\Icons\\Spell_Shadow_MindSteal" }, { 408, "Interface\\Icons\\Ability_Rogue_KidneyShot" } } },
    { which = "medium", icons = { { 12294, "Interface\\Icons\\Ability_Warrior_SavageBlow" }, { 1715, "Interface\\Icons\\Ability_ShockWave" } } },
    { which = "small", icons = { { 772, "Interface\\Icons\\Ability_Gouge" }, { 703, "Interface\\Icons\\Ability_Rogue_Garrote" } } },
}

local function Rows() return E.SettingsRows end
local function Lists() return E.PlateDebuffLists end

-- The plates follow; false when some of it waits for the fight to end.
local function Refresh()
    local classic = E.Classic or {}
    if type(classic.RefreshPlateDebuffs) == "function" then return classic.RefreshPlateDebuffs() ~= false end
    return true
end

local function Relayout()
    local frame = E.settingsFrame
    if frame and frame.QueueSettingsLayout then frame:QueueSettingsLayout() end
end

-- A spell's icon, else the file it has always had.
local function SpellIcon(texture, spellID, file)
    local spells = C_Spell
    local fine, icon = false, nil
    if type(spells) == "table" and type(spells.GetSpellTexture) == "function" then fine, icon = pcall(spells.GetSpellTexture, spellID) end
    local usable = fine and icon ~= nil and not (issecretvalue and issecretvalue(icon))
    texture:SetTexture(usable and icon or file)
end

---------------------------------------------------------------------------
-- The preview: an enemy plate as it will look, its debuffs in rows
---------------------------------------------------------------------------

-- An aura icon as Look/PlateDebuffs.lua dresses one: a 1 px black edge
-- round the art.
local function Aura(parent, spell, file)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(20, 20)
    local edge = holder:CreateTexture(nil, "BACKGROUND")
    edge:SetAllPoints(holder)
    edge:SetColorTexture(0, 0, 0, 1)
    local art = holder:CreateTexture(nil, "ARTWORK")
    art:SetPoint("TOPLEFT", holder, "TOPLEFT", 1, -1)
    art:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -1, 1)
    art:SetTexCoord(.08, .92, .08, .92)
    holder.art, holder.spell, holder.file = art, spell, file
    return holder
end

-- The icons as the plates lay them out (Look/PlateDebuffs.lua): Large
-- beside the plate, 4 past its border's right end (the level slot),
-- centred on it, growing right; Medium then Small side by side on one line
-- from 4 over the name at the plate's left, bottoms lined up, 2 apart, a
-- new line above only past the plate's width (as the game's flow layout
-- wraps). The box grows to fit: 12 under the plate (more when Large hangs
-- below it), the plate (16), 2, the name (12), 4, the lines, then 12 (or
-- 12 over Large).
function PR.PlacePreview(panel)
    if not panel then return end
    local large = Lists().Size("large")
    local bottom = 12 + math.max(0, (large - 16) / 2)
    panel.plate:ClearAllPoints()
    panel.plate:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 14, bottom)
    local base = 2 + PR.NAME_HEIGHT + 4
    local x, y, tallest = 0, base, 0
    for _, row in ipairs(panel.rows) do
        local size = Lists().Size(row.which)
        for i, icon in ipairs(row.icons) do
            icon:SetSize(size, size)
            icon:ClearAllPoints()
            if row.which == "large" then
                icon:SetPoint("LEFT", panel.plate, "RIGHT", PR.SIDE_GAP + (i - 1) * (size + PR.GAP), 0)
            else
                local start = x > 0 and x + PR.GAP or 0
                if x > 0 and start + size > PR.ROW_WIDTH then
                    y, start, tallest = y + tallest + PR.GAP, 0, 0
                end
                icon:SetPoint("BOTTOMLEFT", panel.plate, "TOPLEFT", start, y)
                x, tallest = start + size, math.max(tallest, size)
            end
        end
    end
    local height = math.max(bottom + 16 + y + tallest, bottom + 8 + large / 2) + 12
    if math.abs((panel:GetHeight() or 0) - height) > .01 then
        panel:SetHeight(height)
        Relayout()
    end
end

local function BuildPreview(frame, row)
    local panel = CreateFrame("Frame", nil, frame.settingsContent or frame, "BackdropTemplate")
    panel:SetPoint("TOPLEFT", row, "BOTTOMLEFT", 0, -6)
    panel:SetPoint("TOPRIGHT", row, "BOTTOMRIGHT", 0, -6)
    panel:SetHeight(120)
    panel:SetBackdrop(Rows().BACKDROP)
    panel:SetBackdropColor(.026, .029, .037, .99)
    panel:SetBackdropBorderColor(Rows().EDGE[1], Rows().EDGE[2], Rows().EDGE[3], 1)
    -- A dusky stand-in for the world behind a plate, so its border reads as
    -- it does in game (Dark Mode greys it).
    local scene = panel:CreateTexture(nil, "BACKGROUND", nil, 1)
    scene:SetPoint("TOPLEFT", panel, "TOPLEFT", 1, -1)
    scene:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -1, 1)
    scene:SetColorTexture(.2, .23, .26, 1)
    local caption = Rows().Text(panel, "Preview", 10, true)
    caption:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -10, -8)
    -- The plate as Look/PlateDress.lua draws one: the 128 x 16 border with
    -- the level slot at its right end, round a 102 x 8 bar 5 in from the left.
    local plate = CreateFrame("Frame", nil, panel)
    plate:SetSize(128, 16)
    plate:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 14, 12)
    local back = plate:CreateTexture(nil, "BACKGROUND")
    back:SetPoint("TOPLEFT", plate, "TOPLEFT", 5, -4)
    back:SetSize(102, 8)
    back:SetColorTexture(0, 0, 0, .8)
    local health = plate:CreateTexture(nil, "ARTWORK")
    health:SetPoint("TOPLEFT", plate, "TOPLEFT", 5, -4)
    health:SetSize(102, 8)
    health:SetColorTexture(.85, .1, .1, 1)
    local border = plate:CreateTexture(nil, "OVERLAY")
    border:SetAllPoints(plate)
    local level = Rows().Text(plate, "32", 10)
    level:SetPoint("CENTER", plate, "RIGHT", -11.5, 0)
    level:SetTextColor(1, .82, 0)
    local name = Rows().Text(panel, "Defias Pillager", 10)
    name:SetHeight(PR.NAME_HEIGHT)
    name:SetPoint("BOTTOM", plate, "TOP", 0, 2)
    panel.plate, panel.health, panel.border, panel.name, panel.level, panel.rows = plate, health, border, name, level, {}
    for i, sample in ipairs(PR.SAMPLES) do
        local row = { which = sample.which, icons = {} }
        for j, icon in ipairs(sample.icons) do row.icons[j] = Aura(panel, icon[1], icon[2]) end
        panel.rows[i] = row
    end
    panel:Hide()
    return panel
end

-- The plate's border art, read as the preview opens, so Dark Mode's grey
-- is the one it has now; without the art, the bundled file itself.
local function PaintPlate(panel)
    local look = E.Look
    local drawn = look and look.Art and look.Art(panel.border, "nameplateBorder")
    if not drawn then panel.border:SetTexture("Interface\\AddOns\\EraUI\\Media\\Classic\\Nameplate-Border") end
    panel.border:SetTexCoord(0, 1, .5, 1)
    for _, row in ipairs(panel.rows) do
        for _, icon in ipairs(row.icons) do SpellIcon(icon.art, icon.spell, icon.file) end
    end
end

---------------------------------------------------------------------------
-- The list box: Large over Medium, in the left column
---------------------------------------------------------------------------

function PR.Say(text)
    PR.said = text
    if PR.box and PR.box.hint then PR.box.hint:SetText(text or PR.HINT) end
end

local function Note(now)
    return now == false and " The plates change when this fight ends." or ""
end

local function RemoveClick(button)
    local cell = button.cell
    local name, now = Lists().Remove(cell.which, cell.index)
    if name then PR.Say("Took " .. name .. " off " .. Lists().NAMES[cell.which] .. "." .. Note(now)) end
    PR.RefreshBox()
end

---------------------------------------------------------------------------
-- Suggestions as you type (Squirt, 7 Dec 2026: "searching doesnt bring up a
-- list, it expects you to know the right name"): under a list's box, the
-- debuffs and crowd control whose names fit what's typed
-- (Look/PlateDebuffList.lua L.Suggest: every class and pet), each with its
-- icon, its name and who puts it on. A click, or Up/Down then Enter, adds
-- it to that list (moving it from the other one). Escape or a click
-- anywhere else closes it and lets go of the keyboard. EraUI's own frames,
-- on the window above the page so the page's edge never cuts it off.
---------------------------------------------------------------------------

PR.DROP_ROW, PR.DROP_WIDTH = 18, 250
PR.UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

function PR.CloseDrop(column)
    if not column then return end
    column.lit = nil
    if column.drop and column.drop:IsShown() then column.drop:Hide() end
end

local function LightRow(column, index)
    column.lit = index
    for i, row in ipairs(column.drop.rows) do
        local on = i == index
        row:SetBackdropColor(on and .2 or .06, on and .22 or .07, on and .27 or .085, 1)
    end
end

-- A name added to the column's list (the box's own words, or a suggestion).
local function Take(column, text)
    local fine, said = Lists().Add(column.which, text or "")
    PR.Say(said)
    if fine then column.edit:SetText("") end
    PR.CloseDrop(column)
    column.edit:ClearFocus()
    PR.RefreshBox()
end

local function AddClick(column)
    Take(column, column.edit:GetText())
end

local function DropRow(column, index)
    local drop = column.drop
    local row = drop.rows[index]
    if row then return row end
    local R = Rows()
    row = CreateFrame("Button", nil, drop, "BackdropTemplate")
    row:SetSize(PR.DROP_WIDTH - 4, PR.DROP_ROW)
    row:SetPoint("TOPLEFT", drop, "TOPLEFT", 2, -2 - (index - 1) * PR.DROP_ROW)
    row:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(14, 14)
    row.icon:SetPoint("LEFT", row, "LEFT", 3, 0)
    row.icon:SetTexCoord(.08, .92, .08, .92)
    row.who = R.Text(row, "", 10, true)
    row.who:SetPoint("RIGHT", row, "RIGHT", -5, 0)
    row.who:SetJustifyH("RIGHT")
    row.name = R.Text(row, "", 11)
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
    row.name:SetPoint("RIGHT", row.who, "LEFT", -6, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row:SetScript("OnEnter", function() LightRow(column, index) end)
    row:SetScript("OnClick", function(self) if self.entry then Take(column, self.entry.name) end end)
    drop.rows[index] = row
    return row
end

-- The suggestions for what the column's box holds now, the best one lit.
function PR.Suggest(column)
    local found = Lists().Suggest(column.edit:GetText() or "")
    if #found == 0 then return PR.CloseDrop(column) end
    local drop = column.drop
    for i, entry in ipairs(found) do
        local row = DropRow(column, i)
        row.entry = entry
        row.name:SetText(entry.name)
        row.who:SetText(entry.who or "")
        SpellIcon(row.icon, entry.spell, PR.UNKNOWN_ICON)
        row:Show()
    end
    for i = #found + 1, #drop.rows do
        drop.rows[i].entry = nil
        drop.rows[i]:Hide()
    end
    drop:SetHeight(#found * PR.DROP_ROW + 4)
    if not drop:IsShown() then drop:Show() end
    LightRow(column, 1)
end

local function Shown(column)
    local count = 0
    for _, row in ipairs(column.drop.rows) do if row.entry then count = count + 1 end end
    return count
end

-- The box's keys: typing suggests, Up/Down moves the light, Enter takes the
-- lit one (or what's typed, with nothing lit), Escape closes and lets go.
local function WatchKeys(column)
    local edit = column.edit
    edit:SetScript("OnTextChanged", function(_, typed)
        if typed then PR.Suggest(column) elseif (edit:GetText() or "") == "" then PR.CloseDrop(column) end
    end)
    edit:SetScript("OnArrowPressed", function(_, key)
        local count = column.drop:IsShown() and Shown(column) or 0
        if count == 0 then return end
        local step = key == "UP" and -1 or key == "DOWN" and 1 or 0
        LightRow(column, ((column.lit or 1) - 1 + step) % count + 1)
    end)
    edit:SetScript("OnEnterPressed", function()
        local row = column.drop:IsShown() and column.lit and column.drop.rows[column.lit]
        if row and row.entry then Take(column, row.entry.name) else AddClick(column) end
    end)
    edit:SetScript("OnEscapePressed", function(self)
        self:SetText("")
        PR.CloseDrop(column)
        self:ClearFocus()
    end)
    -- Clicked away from the box (the game's world, another frame): closed,
    -- unless the click was on a suggestion.
    edit:SetScript("OnEditFocusLost", function()
        if C_Timer and C_Timer.After then
            C_Timer.After(.3, function() if not edit:HasFocus() then PR.CloseDrop(column) end end)
        end
    end)
end

local function Over(frame)
    local ask = frame and frame.IsMouseOver
    return type(ask) == "function" and ask(frame) == true
end

local function BuildDrop(column)
    local R = Rows()
    local drop = CreateFrame("Frame", nil, PR.frame or column, "BackdropTemplate")
    drop:SetFrameStrata("FULLSCREEN_DIALOG")
    drop:SetSize(PR.DROP_WIDTH, PR.DROP_ROW + 4)
    drop:SetPoint("TOPLEFT", column.edit, "BOTTOMLEFT", 0, -2)
    drop:SetBackdrop(R.BACKDROP)
    drop:SetBackdropColor(.03, .033, .042, .98)
    drop:SetBackdropBorderColor(R.EDGE[1], R.EDGE[2], R.EDGE[3], 1)
    drop.rows = {}
    drop:Hide()
    -- A click anywhere but here or the box closes it (while it's open only).
    drop:SetScript("OnShow", function(self) pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN") end)
    drop:SetScript("OnHide", function(self) pcall(self.UnregisterEvent, self, "GLOBAL_MOUSE_DOWN") end)
    drop:SetScript("OnEvent", function()
        if Over(drop) or Over(column.edit) then return end
        PR.CloseDrop(column)
        column.edit:ClearFocus()
    end)
    column.drop = drop
    WatchKeys(column)
end

local function ResetClick(button)
    local column = button.column
    local now = Lists().Reset(column.which)
    PR.Say(Lists().NAMES[column.which] .. " is back to the list EraUI comes with." .. Note(now))
    PR.RefreshBox()
end

-- A cell's name a touch smaller (down to 8) when it's too long for the cell, so no name is cut off.
local NAME_ROOM = PR.CELL - 4 - 2 - 13 - 1
local function FitName(cell, name)
    local text = cell.text
    local font, size, flags = text:GetFont()
    cell.nameSize = cell.nameSize or size or 10
    size = cell.nameSize
    if font then text:SetFont(font, size, flags or "") end
    text:SetText(name)
    local function Wide()
        local w = text.GetUnboundedStringWidth and text:GetUnboundedStringWidth()
        if type(w) ~= "number" or w <= 0 then w = text:GetStringWidth() or 0 end
        return w
    end
    while font and size > 8 and Wide() > NAME_ROOM do
        size = size - .5
        text:SetFont(font, size, flags or "")
        text:SetText(name)
    end
end

-- One name on a list with its x, made the first time the list is that long.
local function Cell(column, index)
    local cell = column.cells[index]
    if cell then return cell end
    local R = Rows()
    cell = CreateFrame("Frame", nil, column, "BackdropTemplate")
    cell:SetSize(PR.CELL, PR.CELL_HEIGHT)
    cell:SetBackdrop(R.BACKDROP)
    cell:SetBackdropColor(.06, .07, .085, 1)
    cell:SetBackdropBorderColor(.19, .2, .24, 1)
    cell.remove = R.Button(cell, "x", 13, 13)
    cell.remove:SetPoint("RIGHT", cell, "RIGHT", -1, 0)
    cell.remove:SetScript("OnClick", RemoveClick)
    cell.remove.cell = cell
    cell.text = R.Text(cell, "", 10)
    cell.text:SetPoint("LEFT", cell, "LEFT", 4, 0)
    cell.text:SetPoint("RIGHT", cell.remove, "LEFT", -2, 0)
    cell.text:SetJustifyH("LEFT")
    cell.text:SetWordWrap(false)
    cell.which = column.which
    column.cells[index] = cell
    return cell
end

-- One list: its name, a box to type in, Add and Reset on one line, then its names.
local function Column(box, which)
    local R = Rows()
    local width = PR.BOX_WIDTH - PR.PAD * 2
    local column = CreateFrame("Frame", nil, box)
    column:SetSize(width, PR.HEADER)
    column.which, column.cells = which, {}
    column.title = R.Text(column, Lists().NAMES[which], 13)
    column.title:SetPoint("LEFT", column, "TOPLEFT", 0, -PR.HEADER / 2)
    local edit = CreateFrame("EditBox", nil, column, "BackdropTemplate")
    edit:SetSize(150, PR.HEADER)
    edit:SetPoint("TOPLEFT", column, "TOPLEFT", 54, 0)
    edit:SetBackdrop(R.BACKDROP)
    edit:SetBackdropColor(R.TICK_FILL[1], R.TICK_FILL[2], R.TICK_FILL[3], 1)
    edit:SetBackdropBorderColor(R.TICK_EDGE[1], R.TICK_EDGE[2], R.TICK_EDGE[3], 1)
    local font, _, flags = GameFontHighlight:GetFont()
    edit:SetFont(font, 12, flags or "")
    edit:SetTextColor(.94, .95, .98)
    edit:SetTextInsets(6, 6, 0, 0)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(64)
    column.edit = edit
    BuildDrop(column)
    column.add = R.Button(column, "Add", 46, PR.HEADER, true)
    column.add:SetPoint("LEFT", edit, "RIGHT", 4, 0)
    column.add:SetScript("OnClick", function() AddClick(column) end)
    column.reset = R.Button(column, "Reset", 68, PR.HEADER)
    column.reset:SetPoint("TOPRIGHT", column, "TOPRIGHT", 0, 0)
    column.reset:SetScript("OnClick", ResetClick)
    column.reset.column = column
    return column
end

local function BuildBox(row)
    local box = E.ClassTools.SubPanel(row:GetParent(), row, PR.BOX_WIDTH)
    -- Whose lists these are: the box sits under Friendly Nameplates only for
    -- the room (Squirt, 7 Dec 2026: "why does it say friendly and enemy?").
    box.heading = Rows().Text(box, PR.HEADING, 12)
    box.heading:SetPoint("TOPLEFT", box, "TOPLEFT", PR.PAD, -7)
    box.heading:SetTextColor(1, .82, 0)
    box.columns = { Column(box, "large"), Column(box, "medium") }
    PR.box = box
    return box
end

-- Every name as the lists now stand, Large over Medium, the box as tall as
-- they take (the page scrolls only once the lists grow past it).
function PR.RefreshBox()
    local box = PR.box
    if not (box and box:IsShown()) then return end
    local y = 6 + PR.HEADING_HEIGHT
    for _, column in ipairs(box.columns) do
        local entries = Lists().Entries(column.which)
        for index = 1, math.max(#entries, #column.cells) do
            local entry = entries[index]
            local cell = entry and Cell(column, index) or column.cells[index]
            if entry then
                cell.index = index
                FitName(cell, entry.name)
                cell:ClearAllPoints()
                local across, down = (index - 1) % PR.PER_LINE, math.floor((index - 1) / PR.PER_LINE)
                cell:SetPoint("TOPLEFT", column, "TOPLEFT", across * (PR.CELL + PR.CELL_GAP), -(PR.HEADER + 4) - down * PR.CELL_STEP)
                cell:Show()
            elseif cell then
                cell:Hide()
            end
        end
        local lines = math.max(1, math.ceil(#entries / PR.PER_LINE))
        local height = PR.HEADER + 4 + lines * PR.CELL_STEP
        column:ClearAllPoints()
        column:SetPoint("TOPLEFT", box, "TOPLEFT", PR.PAD, -y)
        column:SetHeight(height)
        y = y + height + 6
    end
    box:SetHeight(y + 18)
    box.hint:SetText(PR.said or PR.HINT)
end

-- The box under Friendly Nameplates while Debuff Sizes on Nameplates is
-- ticked and that row is on show (never in search); put away otherwise.
function PR.HideBox()
    local box = PR.box
    if not box then return end
    for _, column in ipairs(box.columns) do
        PR.CloseDrop(column)
        column.edit:ClearFocus()
    end
    PR.said = nil
    box:Hide()
end

function PR.Sync()
    local row, frame = PR.anchor, PR.frame
    if not row then return end
    local on = E:GetSavedSetting("plateDebuffGroups") == true
    if not (on and E.ClassTools and row:IsVisible() and not (frame and frame.searching)) then return PR.HideBox() end
    local box = PR.box or BuildBox(row)
    local parent = row:GetParent()
    if box:GetParent() ~= parent then box:SetParent(parent) end
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", row, "BOTTOMLEFT", 0, -6)
    if not box:IsShown() then
        PR.said = nil
        box:Show()
    end
    PR.RefreshBox()
end

---------------------------------------------------------------------------
-- The rows
---------------------------------------------------------------------------

local function SizeRow(frame, which, label, summary)
    local L = Lists()
    local key = L.SIZE_KEYS[which]
    local row, waiting
    row = Rows().Slider(frame, key, label, {low = L.LOW, high = L.HIGH, step = 1,
        format = function(value) return value .. " px" end,
        read = function() return L.Size(which) end,
        save = function(value)
            if row.dependencyDisabled then row:SetChecked(); return end
            E:SetSetting(key, value)
            local done = Refresh()
            if not done and not waiting then E:Status("Debuff Sizes on Nameplates: the plates change when this fight ends.") end
            waiting = not done
            PR.PlacePreview(PR.preview)
        end,
        after = function() PR.PlacePreview(PR.preview) end})
    -- The next drag (or click) in a fight says it again.
    row.slider:HookScript("OnMouseUp", function() waiting = false end)
    row.searchText = string.lower(label) .. " " .. PR.WORDS
    row.summary = summary
    return row
end

function PR.Build(frame, MakeCheck)
    if not Lists() then return end
    local tick = MakeCheck(frame, "Debuff Sizes on Nameplates", "plateDebuffGroups", nil,
        "Crowd control big, key debuffs medium, the rest small, on enemy plates.", false)
    tick.searchText = tick.searchText .. " " .. PR.WORDS
    local anyone = MakeCheck(frame, "Everyone's Debuffs", "plateDebuffAnyone", nil,
        "Medium and Small show everyone's debuffs, not only yours.", false)
    anyone.searchText = anyone.searchText .. " everyone everyone's anyone others other players " .. PR.WORDS
    SizeRow(frame, "large", "Large Size", "How big crowd control is on enemy plates.")
    SizeRow(frame, "medium", "Medium Size", "How big key debuffs are on enemy plates.")
    local small = SizeRow(frame, "small", "Small Size", "How big every other debuff is on enemy plates.")
    -- The preview under Small Size, on its page whenever the slider is
    -- (Core/SettingsNav.lua asks).
    local preview = BuildPreview(frame, small)
    PR.preview = preview
    small.inlinePanel = preview
    small.attachPanel = function()
        PaintPlate(preview)
        PR.PlacePreview(preview)
        preview:Show()
    end
    small:HookScript("OnHide", function() preview:Hide() end)
    -- The lists, in the left column under Friendly Nameplates (its inline
    -- box: Core/SettingsNav.lua asks for it whenever that row shows; the
    -- tick's click asks again, through PR.Sync).
    local friendly = frame.checks and frame.checks.friendlyNameplates
    if friendly then
        PR.anchor, PR.frame = friendly, frame
        friendly.attachPanel = PR.Sync
        friendly:HookScript("OnHide", PR.HideBox)
    end
    return tick
end
