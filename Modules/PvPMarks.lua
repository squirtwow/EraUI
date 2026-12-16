local _, EraUI = ...

-- Honor & Marks (/era > Group & Invites): a small strip with your Honor
-- and your Warsong Gulch, Arathi Basin, Alterac Valley and Darkspear
-- Islands marks, an icon
-- and a count each. It sits on its own over the game's windows (HIGH, under
-- /era and pop-ups): first at the top of the screen, a little left of the
-- middle; drag it anywhere and it keeps its place. A mark count turns gold
-- at the stack cap (30), when it's time to turn some in.
--
-- Honor is a currency on Forever (the Currency tab), read with
-- C_CurrencyInfo.GetCurrencyInfo: retail's Honor (1792) first, then
-- Classic's (1901), then a look down the currency list for one named
-- Honor. The marks are counted as items (bags and bank), and also looked
-- for in the currency list by name, in case Forever keeps them there.
-- Every call goes through pcall, and a secret number is never shown.
--
-- Everything here is EraUI's own frame and textures: nothing of the game's
-- is hooked, moved or written on, and the game's tooltip is never used.
local Module = {}
EraUI:RegisterModule("PvPMarks", Module)

local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local THROTTLE = .5               -- counts read at most twice a second
local MARK_CAP = 30               -- a mark stack is full at 30
local ICON, GAP, PAD_X, HEIGHT = 18, 12, 10, 28
local HOME_X, HOME_Y = -140, -14   -- first spot: top of the screen, left of the middle
local HONOR_IDS = {1792, 1901}
local HONOR_ICON = 463450          -- Honor (Alliance); Horde's is 463451
local MARKS = {
    {id = "wsg", item = 20558, word = "Warsong", short = "WSG"},
    {id = "ab", item = 20559, word = "Arathi", short = "AB"},
    {id = "av", item = 20560, word = "Alterac", short = "AV"},
    {id = "di", item = 274895, word = "Darkspear", short = "DI"}, -- Forever's own battleground
}
local LOOKS = {
    classic = {fill = {.024, .024, .031, .84}, edge = 2, line = true, value = {1, 1, 1}, label = {1, .82, 0}},
    dark = {fill = {.071, .071, .086, .9}, edge = 1, line = false, value = {.925, .925, .94}, label = {.639, .639, .678}},
}
local BRONZE = {.541, .427, .169}
local GOLD = {1, .82, 0}

local panel, events, fill, queued, dragging
local edges, lines, slots = {}, {}, {}

local function Public(v) return not (issecretvalue and issecretvalue(v)) end
local function Number(v) return Public(v) and type(v) == "number" end
local function Ran(ok, ...) if ok then return ... end end
local function Call(fn, ...)
    if type(fn) == "function" then return Ran(pcall(fn, ...)) end
end
local function Enabled()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("pvpMarks") == true
end

-- Reading ----------------------------------------------------------------------

local CI = C_CurrencyInfo
local function CurrencyByID(id)
    local info = CI and Call(CI.GetCurrencyInfo, id)
    if type(info) == "table" and type(info.name) == "string" and info.name ~= "" and Number(info.quantity) then
        return info
    end
end
-- The currency list as the Currency tab shows it (headers the player has
-- folded away are skipped by the game): each entry's name, count and icon.
local function CurrencyList()
    local list = {}
    local size = CI and Call(CI.GetCurrencyListSize)
    if not Number(size) then return list end
    for i = 1, math.min(size, 200) do
        local info = Call(CI.GetCurrencyListInfo, i)
        if type(info) == "table" and not info.isHeader and type(info.name) == "string" and Number(info.quantity) then
            list[#list + 1] = info
        end
    end
    return list
end
local function Lower(text) return type(text) == "string" and text:lower() or "" end

-- Honor: the first known currency with some Honor in it, else the first
-- that exists, else one named Honor in the list. Its count, cap and icon.
local function ReadHonor(list)
    local first
    for _, id in ipairs(HONOR_IDS) do
        local info = CurrencyByID(id)
        if info and info.quantity > 0 then return info end
        first = first or info
    end
    if first then return first end
    local names = {Lower(HONOR), Lower(HONOR_POINTS), "honor", "honor points"}
    for _, info in ipairs(list) do
        local name = Lower(info.name)
        for _, want in ipairs(names) do
            if want ~= "" and name == want then return info end
        end
    end
end

local GetCount = (C_Item and C_Item.GetItemCount) or GetItemCount
local GetName = (C_Item and C_Item.GetItemNameByID) or function(id) return (Call(GetItemInfo, id)) end
local GetIcon = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
-- A mark: items in your bags and bank, or a currency of that name.
local function ReadMark(mark, list)
    local count = Call(GetCount, mark.item, true)
    if not Number(count) then count = nil end
    local itemName = Lower(Call(GetName, mark.item))
    local word = mark.word:lower()
    for _, info in ipairs(list) do
        local name = Lower(info.name)
        if (itemName ~= "" and name == itemName) or (name:find(word, 1, true) and name:find("mark", 1, true)) then
            return (count or 0) + info.quantity, info.maxQuantity, info.iconFileID
        end
    end
    return count, nil, nil
end

local function Short(v)
    if not Number(v) then return "--" end
    if BreakUpLargeNumbers then
        local ok, text = pcall(BreakUpLargeNumbers, v)
        if ok and type(text) == "string" then return text end
    end
    return string.format("%d", v)
end

-- The strip ---------------------------------------------------------------------

local function Look()
    if EraUI:GetSetting("darkMode") then
        local r, g, b = .42, .44, .48
        local grey = EraUI.Classic and EraUI.Classic.DarkGrey
        if grey then r, g, b = grey() end
        return LOOKS.dark, {r * .5, g * .5, b * .5}
    end
    return LOOKS.classic, BRONZE
end

local function Saved()
    local spot = EraUI:GetSetting("pvpMarksPosition")
    if type(spot) == "table" and type(spot.x) == "number" and type(spot.y) == "number" then return spot end
end
local function Place()
    local spot = Saved()
    panel:ClearAllPoints()
    if spot then
        panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", spot.x, spot.y)
    else
        panel:SetPoint("TOP", UIParent, "TOP", HOME_X, HOME_Y)
    end
end
local function Save()
    dragging = false
    if panel.SetUserPlaced then panel:SetUserPlaced(false) end
    local left, top, height = panel:GetLeft(), panel:GetTop(), UIParent:GetHeight()
    if not (Number(left) and Number(top) and Number(height)) then return end
    EraUI:SetSetting("pvpMarksPosition", {x = math.floor(left + .5), y = math.floor(top - height + .5)})
    if EraUI.SaveSettings then EraUI:SaveSettings() end
    Place()
end

local function Strips(list, inset, size)
    local top, bottom, left, right = list[1], list[2], list[3], list[4]
    top:ClearAllPoints()
    top:SetPoint("TOPLEFT", panel, "TOPLEFT", inset, -inset)
    top:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -inset, -inset)
    top:SetHeight(size)
    bottom:ClearAllPoints()
    bottom:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", inset, inset)
    bottom:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -inset, inset)
    bottom:SetHeight(size)
    left:ClearAllPoints()
    left:SetPoint("TOPLEFT", panel, "TOPLEFT", inset, -inset - size)
    left:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", inset, inset + size)
    left:SetWidth(size)
    right:ClearAllPoints()
    right:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -inset, -inset - size)
    right:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -inset, inset + size)
    right:SetWidth(size)
end

local function Slot()
    local icon = panel:CreateTexture(nil, "ARTWORK")
    icon:SetSize(ICON, ICON)
    icon:SetTexCoord(.08, .92, .08, .92)
    local text = panel:CreateFontString(nil, "OVERLAY")
    if text:SetFont(FONT, 13, "") == false then text:SetFont(FONT, 13, "") end
    text:SetShadowColor(0, 0, 0, 1)
    text:SetShadowOffset(1, -1)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    return {icon = icon, text = text}
end

-- Made once, the first time it's switched on, and sized at once (Forever
-- may never draw a frame with no size).
local function Build()
    if panel then return end
    panel = CreateFrame("Frame", "EraUIPvPMarks", UIParent)
    panel:SetSize(200, HEIGHT)
    panel:SetFrameStrata("HIGH")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    if panel.SetDontSavePosition then panel:SetDontSavePosition(true) end
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", function(self) dragging = true; self:StartMoving() end)
    panel:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); Save() end)
    panel:SetScript("OnHide", function(self) if dragging then self:StopMovingOrSizing(); Save() end end)
    panel:Hide()
    fill = panel:CreateTexture(nil, "BACKGROUND")
    for i = 1, 4 do
        edges[i] = panel:CreateTexture(nil, "BORDER")
        lines[i] = panel:CreateTexture(nil, "BORDER", nil, 1)
    end
    slots.honor = Slot()
    for _, mark in ipairs(MARKS) do slots[mark.id] = Slot() end
    Place()
end

-- The look: its fill, edge and fine line. Also run by the Darkness slider
-- (Core/Appearance.lua).
function Module:Paint()
    if not panel then return end
    local look, edge = Look()
    local width = look.edge
    fill:ClearAllPoints()
    fill:SetPoint("TOPLEFT", panel, "TOPLEFT", width, -width)
    fill:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -width, width)
    fill:SetColorTexture(look.fill[1], look.fill[2], look.fill[3], look.fill[4])
    Strips(edges, 0, width)
    Strips(lines, width, 1)
    for i = 1, 4 do
        edges[i]:SetColorTexture(edge[1], edge[2], edge[3], 1)
        lines[i]:SetColorTexture(0, 0, 0, 1)
        lines[i]:SetShown(look.line)
    end
end

local function Put(slot, x, icon, words, colour)
    slot.icon:SetTexture(icon or 134400)
    slot.icon:ClearAllPoints()
    slot.icon:SetPoint("LEFT", panel, "LEFT", x, 0)
    slot.text:SetText(words)
    slot.text:SetTextColor(colour[1], colour[2], colour[3])
    slot.text:ClearAllPoints()
    slot.text:SetPoint("LEFT", slot.icon, "RIGHT", 4, 0)
    return x + ICON + 4 + math.ceil(slot.text:GetStringWidth() or 0) + GAP
end

-- The counts read again and laid out left to right.
function Module:Update()
    queued = false
    if not (panel and Enabled()) then return end
    local look = Look()
    local list = CurrencyList()
    local honor = ReadHonor(list)
    local x = PAD_X
    local honorIcon = honor and Number(honor.iconFileID) and honor.iconFileID or HONOR_ICON
    if not honor and UnitFactionGroup and Call(UnitFactionGroup, "player") == "Horde" then honorIcon = 463451 end
    x = Put(slots.honor, x, honorIcon, Short(honor and honor.quantity), look.value)
    for _, mark in ipairs(MARKS) do
        local count, cap, icon = ReadMark(mark, list)
        cap = Number(cap) and cap > 0 and cap or MARK_CAP
        icon = Number(icon) and icon or Call(GetIcon, mark.item)
        local full = Number(count) and count >= cap
        x = Put(slots[mark.id], x, icon, Short(count), full and GOLD or look.value)
    end
    panel:SetWidth(x - GAP + PAD_X)
    panel:Show()
end

local function Queue()
    if queued then return end
    queued = true
    if C_Timer and C_Timer.After then C_Timer.After(THROTTLE, function() Module:Update() end) else Module:Update() end
end

local EVENTS = {"PLAYER_ENTERING_WORLD", "CURRENCY_DISPLAY_UPDATE", "BAG_UPDATE_DELAYED", "BANKFRAME_CLOSED",
    "GET_ITEM_INFO_RECEIVED", "HONOR_XP_UPDATE", "PLAYER_PVP_KILLS_CHANGED", "UPDATE_BATTLEFIELD_STATUS"}

-- Its switch in /era, at once.
function Module:Refresh()
    if not events then return end
    if not Enabled() then
        events:UnregisterAllEvents()
        if panel then panel:Hide() end
        return
    end
    for _, event in ipairs(EVENTS) do pcall(events.RegisterEvent, events, event) end
    Build()
    self:Paint()
    self:Update()
end

function Module:Initialize()
    events = CreateFrame("Frame")
    events:SetScript("OnEvent", function() Queue() end)
    self:Refresh()
end
