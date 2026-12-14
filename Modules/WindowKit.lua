local _, EraUI = ...
-- The pieces EraUI's newer windows share (Bank Viewer, Macro List, Command
-- Palette, Item Marks): a dark window you drag by its title and close with
-- Escape, a search box, and a list of rows that scrolls with the wheel.
-- Nothing here is made until a window asks for it.
local Kit = {}
EraUI.WindowKit = Kit

Kit.GOLD, Kit.WHITE, Kit.GREY = {1, .82, 0}, {1, 1, 1}, {.6, .6, .6}

-- A number the game lets an addon read, or nil.
function Kit.Number(value)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == "number" and value == value then return value end
end

function Kit.Skin(frame, shade, gold)
    frame:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1})
    frame:SetBackdropColor(.045, .048, .055, shade or .95)
    if gold == false then frame:SetBackdropBorderColor(.25, .25, .27, 1) else frame:SetBackdropBorderColor(.42, .36, .24, 1) end
end

function Kit.Text(parent, font, colour)
    local text = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    if colour then text:SetTextColor(colour[1], colour[2], colour[3]) end
    return text
end

-- One flat colour over the whole of a frame, on that layer.
function Kit.Wash(owner, layer, r, g, b, a)
    local wash = owner:CreateTexture(nil, layer)
    wash:SetAllPoints(owner)
    wash:SetColorTexture(r, g, b, a)
    return wash
end

-- The red panel button EraUI's Classic windows use (Look/Base.lua).
function Kit.Button(parent, label, width, click)
    local made = EraUI.Look.PanelButton(parent, label, width)
    made:SetScript("OnClick", click)
    return made
end

-- rows as Look.ShowTip takes them: {text, r, g, b, wrap}.
function Kit.Tip(owner, side, rows)
    local Look = EraUI.Look
    if Look and Look.ShowTip then Look.ShowTip(owner, side, rows) end
end
function Kit.Untip()
    local Look = EraUI.Look
    if Look and Look.HideTip then Look.HideTip() end
end
-- What an item is, in the same small box, with EraUI's own lines under it.
function Kit.ItemTip(owner, side, link, extra)
    local Look = EraUI.Look
    if not (Look and Look.ShowTip) then return end
    local rows
    if C_TooltipInfo and C_TooltipInfo.GetHyperlink and Look.DataRows then
        local fine, record = pcall(C_TooltipInfo.GetHyperlink, link)
        if fine then rows = Look.DataRows(record) end
    end
    if not rows or #rows == 0 then rows = {{tostring(link), 1, 1, 1}} end
    for _, row in ipairs(extra or {}) do rows[#rows + 1] = row end
    Look.ShowTip(owner, side, rows)
end

function Kit.Window(name, width, height, title)
    local made = EraUI.Look.Build("Frame", UIParent, "BackdropTemplate", {name = name, size = {width, height}, strata = "HIGH",
        mouse = true, drag = "LeftButton", movable = true, clamped = true, hidden = true})
    Kit.Skin(made, .97)
    made:SetPoint("CENTER")
    made:SetToplevel(true)
    for script, method in pairs({OnDragStart = "StartMoving", OnDragStop = "StopMovingOrSizing"}) do
        made:SetScript(script, function(self) self[method](self) end)
    end
    made.title = Kit.Text(made, "GameFontNormal", Kit.GOLD)
    made.title:SetPoint("TOPLEFT", 14, -12)
    made.title:SetText(title)
    local cross = EraUI.Look.Build("Button", made, nil, {size = {22, 22}})
    cross:SetPoint("TOPRIGHT", -6, -6)
    cross.x = Kit.Text(cross, "GameFontNormal", Kit.GREY)
    cross.x:SetPoint("CENTER")
    cross.x:SetText("x")
    cross:SetScript("OnEnter", function(self) self.x:SetTextColor(1, 1, 1) end)
    cross:SetScript("OnLeave", function(self) self.x:SetTextColor(Kit.GREY[1], Kit.GREY[2], Kit.GREY[3]) end)
    cross:SetScript("OnClick", function() made:Hide() end)
    made.close = cross
    made:HookScript("OnHide", Kit.Untip)
    EraUI.Classic.CloseOnEscape(made)
    return made
end

-- A dark one-line box to type in: how many letters, and the room kept at its right.
function Kit.Field(parent, letters, right)
    local field = EraUI.Look.Build("EditBox", parent, "BackdropTemplate", {size = {100, 24}})
    Kit.Skin(field, .95)
    field:SetFontObject(GameFontHighlightSmall)
    field:SetTextInsets(8, right or 8, 0, 0)
    field:SetMaxLetters(letters)
    field:SetAutoFocus(false)
    return field
end

-- A search box: hint shows while it's empty, changed(text) as you type.
function Kit.Search(parent, width, hint, changed)
    local box = Kit.Field(parent, 60, 22)
    box:SetSize(width, 24)
    box.hint = Kit.Text(box, "GameFontDisableSmall")
    box.hint:SetPoint("LEFT", 8, 0)
    box.hint:SetText(hint)
    box.clear = CreateFrame("Button", nil, box)
    box.clear:SetSize(18, 18)
    box.clear:SetPoint("RIGHT", -2, 0)
    box.clear.text = Kit.Text(box.clear)
    box.clear.text:SetPoint("CENTER")
    box.clear.text:SetText("x")
    box.clear:SetScript("OnClick", function() box:SetText(""); box:ClearFocus() end)
    box.clear:Hide()
    box:SetScript("OnTextChanged", function()
        local typed = box:GetText() or ""
        local empty = typed == ""
        box.hint:SetShown(empty)
        box.clear:SetShown(not empty)
        changed(typed)
    end)
    box:SetScript("OnEnterPressed", box.ClearFocus)
    box:SetScript("OnEscapePressed", function(self)
        if (self:GetText() or "") ~= "" then self:SetText("") else self:ClearFocus() end
    end)
    return box
end

-- A list as tall as parent gives it. paint(row, entry, index) fills a row;
-- build(row) makes its pieces once; click(entry, button, row) is a click.
function Kit.List(parent, rowHeight, build, paint, click)
    local list = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    Kit.Skin(list, .6, false)
    list.rows, list.entries, list.first = {}, {}, 1
    list:EnableMouseWheel(true)
    list.knob = list:CreateTexture(nil, "OVERLAY")
    list.knob:SetColorTexture(.55, .47, .3, .9)
    list.knob:SetWidth(4)

    function list:Fits()
        return math.max(1, math.floor(((Kit.Number(self:GetHeight()) or 0) - 4) / rowHeight))
    end
    local function Row(i)
        if list.rows[i] then return list.rows[i] end
        local row = CreateFrame("Button", nil, list)
        row:SetHeight(rowHeight)
        row:SetPoint("TOPLEFT", 2, -2 - (i - 1) * rowHeight)
        row:SetPoint("TOPRIGHT", -8, -2 - (i - 1) * rowHeight)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        Kit.Wash(row, "HIGHLIGHT", 1, 1, 1, .08)
        row.picked = Kit.Wash(row, "BACKGROUND", 1, .82, 0, .14)
        row:SetScript("OnClick", function(self, button) if self.entry then click(self.entry, button, self) end end)
        row:SetScript("OnLeave", Kit.Untip)
        build(row)
        list.rows[i] = row
        return row
    end
    function list:Draw()
        local fit = self:Fits()
        self.first = math.max(1, math.min(self.first, #self.entries - fit + 1))
        for i = 1, math.max(fit, #self.rows) do
            local index = self.first + i - 1
            local entry = i <= fit and self.entries[index] or nil
            if entry then
                local row = Row(i)
                row.entry, row.index = entry, index
                row.picked:SetShown(self.selected ~= nil and (self.selected == entry or self.selected == index))
                paint(row, entry, index)
                row:Show()
            elseif self.rows[i] then
                self.rows[i].entry = nil
                self.rows[i]:Hide()
            end
        end
        local tall = (Kit.Number(self:GetHeight()) or 0) - 4
        if #self.entries > fit and tall > 0 then
            local size = math.max(16, tall * fit / #self.entries)
            self.knob:SetHeight(size)
            self.knob:ClearAllPoints()
            self.knob:SetPoint("TOPRIGHT", -2, -2 - (tall - size) * (self.first - 1) / (#self.entries - fit))
            self.knob:Show()
        else
            self.knob:Hide()
        end
    end
    -- keep: the same place in the list, else back to its top.
    function list:Fill(entries, keep)
        self.entries = entries
        if not keep then self.first = 1 end
        self:Draw()
    end
    function list:Reach(index)
        local fit = self:Fits()
        if index < self.first then self.first = index elseif index > self.first + fit - 1 then self.first = index - fit + 1 end
        self:Draw()
    end
    list:SetScript("OnMouseWheel", function(self, way)
        Kit.Untip()
        self.first = self.first - way * 3
        self:Draw()
    end)
    return list
end

-- Every word typed is in text (both lower case).
function Kit.Matches(text, typed)
    for word in typed:lower():gmatch("%S+") do
        if not text:find(word, 1, true) then return false end
    end
    return true
end

-- "just now", "5 minutes ago", "3 days ago".
function Kit.Ago(at)
    local now = time()
    local past = math.max(0, now - (Kit.Number(at) or now))
    if past < 90 then return "just now" end
    for _, unit in ipairs({{86400, "day"}, {3600, "hour"}, {60, "minute"}}) do
        if past >= unit[1] then
            local n = math.floor(past / unit[1])
            return ("%d %s%s ago"):format(n, unit[2], n == 1 and "" or "s")
        end
    end
end

-- Lines of EraUI's own on the game's item tooltips ---------------------------------
-- fn(id, link, count) gives rows {left, right, r, g, b, wrap}, or nothing. Added
-- through the game's own tooltip post-call, once per item shown; count is the
-- stack under the mouse when it's in a bag or bank slot.
local lines, hooked = {}, false
local shown = setmetatable({}, {__mode = "k"})

local function Stack(tooltip)
    local fine, owner = pcall(tooltip.GetOwner, tooltip)
    if not fine or type(owner) ~= "table" then return 1 end
    local function Ask(method)
        if type(owner[method]) ~= "function" then return nil end
        local ok, value = pcall(owner[method], owner)
        return ok and Kit.Number(value) or nil
    end
    local bag, slot = Ask("GetBankTabID"), Ask("GetContainerSlotID")
    if not (bag and slot) then bag, slot = Ask("GetBagID"), Ask("GetID") end
    if not (bag and slot) then return 1 end
    local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
    return ok and type(info) == "table" and Kit.Number(info.stackCount) or 1
end

function Kit.Lines(id, link, count)
    local rows = {}
    for _, fn in ipairs(lines) do
        local fine, more = pcall(fn, id, link, count or 1)
        if fine and type(more) == "table" then
            for _, row in ipairs(more) do rows[#rows + 1] = row end
        end
    end
    return rows
end

local function AddLines(tooltip, data)
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
    if tooltip.IsForbidden and tooltip:IsForbidden() or type(data) ~= "table" then return end
    local id = Kit.Number(data.id)
    if not id then return end
    local seen = shown[tooltip]
    if seen and seen.data == data then return end
    shown[tooltip] = {data = data}
    local link = type(data.hyperlink) == "string" and not (issecretvalue and issecretvalue(data.hyperlink)) and data.hyperlink or nil
    for _, row in ipairs(Kit.Lines(id, link, Stack(tooltip))) do
        local r, g, b = row[3] or 1, row[4] or .82, row[5] or 0
        if row[2] then tooltip:AddDoubleLine(row[1], row[2], r, g, b, 1, 1, 1) else tooltip:AddLine(row[1], r, g, b, true) end
    end
end

function Kit.OnItemTip(fn)
    lines[#lines + 1] = fn
    if hooked then return end
    hooked = true
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, AddLines)
    end
end
