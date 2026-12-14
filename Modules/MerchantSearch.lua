local _, EraUI = ...
-- Merchant Search (/era > Bags & Vendors > Vendors): a search box over the
-- vendor's window. Typing covers the vendor's items with the ones that match,
-- from every page, by name or kind ("leather", "bow"). Right-click one to buy
-- it, as at the vendor; Shift-click links it. Something that costs more than
-- money is left to the vendor's own window, which asks first: its row says
-- which page it's on.
--
-- The list is a window of ours on top; the vendor's own buttons, page and
-- filter are never touched.
local Module = {}
EraUI:RegisterModule("MerchantSearch", Module)

local ROW, GAP = 28, 1
local box, panel, events
local rows, found, first = {}, {}, 1

local function Active()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("merchantSearch") == true
end

local function Number(value)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == "number" then return value end
end

local function Selling()
    return MerchantFrame and MerchantFrame:IsShown() and MerchantFrame.selectedTab ~= 2
end

local function Item(i)
    local info
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local fine, answer = pcall(C_MerchantFrame.GetItemInfo, i)
        info = fine and type(answer) == "table" and answer or nil
    elseif GetMerchantItemInfo then
        local name, texture, price, count, left, usable, extended = GetMerchantItemInfo(i)
        info = {name = name, texture = texture, price = price, stackCount = count, numAvailable = left, isUsable = usable,
            hasExtendedCost = extended}
    end
    if not info or type(info.name) ~= "string" then return end
    local link = GetMerchantItemLink(i)
    local words = info.name
    if link and C_Item and C_Item.GetItemInfoInstant then
        local fine, _, kind, sub, slot = pcall(C_Item.GetItemInfoInstant, link)
        if fine then words = table.concat({words, kind or "", sub or "", _G[slot or ""] or ""}, " ") end
    end
    return {index = i, name = info.name, link = link, words = words:lower(), texture = info.texture, price = Number(info.price) or 0,
        count = Number(info.stackCount) or 1, left = Number(info.numAvailable) or -1, usable = info.isUsable ~= false,
        extended = info.hasExtendedCost and true or false}
end

-- The vendor's items with every word typed in them, in the vendor's order.
function Module.Find(text)
    local words, list = {}, {}
    for word in text:lower():gmatch("%S+") do words[#words + 1] = word end
    if #words == 0 then return list end
    for i = 1, GetMerchantNumItems() or 0 do
        local item = Item(i)
        local match = item ~= nil
        for _, word in ipairs(words) do match = match and item.words:find(word, 1, true) ~= nil end
        if match then list[#list + 1] = item end
    end
    return list
end

local function Coins(copper)
    local show = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString
    return show and show(copper) or tostring(copper)
end

local function Skin(frame, shade)
    frame:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1})
    frame:SetBackdropColor(.045, .048, .055, shade)
    frame:SetBackdropBorderColor(.42, .36, .24, 1)
end

local function Page(item)
    return math.ceil(item.index / (Number(MERCHANT_ITEMS_PER_PAGE) or 10))
end

local function Clicked(row, button)
    local item = row.item
    if not item then return end
    if IsModifiedClick() then
        if item.link and HandleModifiedItemClick then HandleModifiedItemClick(item.link) end
    elseif button ~= "RightButton" then
        return
    elseif item.extended then
        EraUI:Print(item.name .. " costs more than money: buy it on page " .. Page(item) .. " of the vendor's window.")
    elseif item.left == 0 then
        EraUI:Print(item.name .. " is sold out.")
    elseif item.price > (Number(GetMoney()) or 0) then
        EraUI:Print("Not enough money for " .. item.name .. ".")
    else
        BuyMerchantItem(item.index)
    end
end

local function Row(i)
    if rows[i] then return rows[i] end
    local row = CreateFrame("Button", nil, panel)
    row:SetHeight(ROW)
    row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * (ROW + GAP))
    row:SetPoint("TOPRIGHT", -4, -4 - (i - 1) * (ROW + GAP))
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnClick", Clicked)
    row:SetScript("OnEnter", function(self)
        local Look = EraUI.Look
        if self.item and Look and Look.ShowDataTip then
            Look.ShowDataTip(self, "RIGHT", C_TooltipInfo and C_TooltipInfo.GetMerchantItem, nil, self.item.index)
        end
    end)
    row:SetScript("OnLeave", function() if EraUI.Look and EraUI.Look.HideTip then EraUI.Look.HideTip() end end)
    local light = row:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(1, 1, 1, .08)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(ROW - 4, ROW - 4)
    row.icon:SetPoint("LEFT", 2, 0)
    row.price = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.price:SetPoint("RIGHT", -4, 0)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    row.name:SetPoint("RIGHT", row.price, "LEFT", -6, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    rows[i] = row
    return row
end

local function Draw()
    local fit = math.max(1, math.floor(((Number(panel:GetHeight()) or 0) - 6) / (ROW + GAP)))
    first = math.max(1, math.min(first, #found - fit + 1))
    for i = 1, math.max(fit, #rows) do
        local item = i <= fit and found[first + i - 1] or nil
        if item then
            local row = Row(i)
            row.item = item
            row.icon:SetTexture(item.texture)
            local shade = item.left == 0 and .5 or 1
            row.icon:SetVertexColor(shade, item.usable and shade or .25, item.usable and shade or .25)
            row.name:SetText(item.name .. (item.count > 1 and " x" .. item.count or "") .. (item.left > 0 and " (" .. item.left .. " left)" or ""))
            row.name:SetTextColor(1, item.usable and .82 or .25, item.usable and 0 or .25)
            row.price:SetText(item.extended and "Page " .. Page(item) or Coins(item.price))
            row:Show()
        elseif rows[i] then
            rows[i].item = nil
            rows[i]:Hide()
        end
    end
    panel.none:SetShown(#found == 0)
end

local function Search(keep)
    if not box then return end
    local text = box:GetText() or ""
    box.hint:SetShown(text == "")
    box.clear:SetShown(text ~= "")
    if not text:find("%S") or not Selling() then return panel:Hide() end
    found = Module.Find(text)
    if not keep then first = 1 end
    panel:Show()
    Draw()
end

local function Build()
    box = CreateFrame("EditBox", "EraUIMerchantSearch", MerchantFrame, "BackdropTemplate")
    Skin(box, .95)
    box:SetSize(170, 22)
    box:SetPoint("BOTTOMRIGHT", MerchantFrame, "TOPRIGHT", -4, 4)
    box:SetAutoFocus(false)
    box:SetMaxLetters(40)
    box:SetFontObject(GameFontHighlightSmall)
    box:SetTextInsets(8, 20, 0, 0)
    box.hint = box:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    box.hint:SetPoint("LEFT", 8, 0)
    box.hint:SetText("Search this vendor")
    box.clear = CreateFrame("Button", nil, box)
    box.clear:SetSize(18, 18)
    box.clear:SetPoint("RIGHT", -2, 0)
    box.clear.text = box.clear:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    box.clear.text:SetPoint("CENTER")
    box.clear.text:SetText("x")
    box.clear:SetScript("OnClick", function() box:SetText(""); box:ClearFocus() end)
    box:SetScript("OnTextChanged", function() Search() end)
    box:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    box:SetScript("OnEnterPressed", box.ClearFocus)
    box:SetScript("OnHide", function(self) self:SetText(""); self:ClearFocus() end)

    -- Over the vendor's items, wherever its skin puts them.
    panel = CreateFrame("Frame", nil, MerchantFrame, "BackdropTemplate")
    Skin(panel, .98)
    local top, bottom = _G.MerchantItem1, _G.MerchantItem10
    if top and bottom then
        panel:SetPoint("TOPLEFT", top, "TOPLEFT", -4, 4)
        panel:SetPoint("BOTTOMRIGHT", bottom, "BOTTOMRIGHT", 4, -4)
    else
        panel:SetPoint("TOPLEFT", MerchantFrame, "TOPLEFT", 14, -70)
        panel:SetPoint("BOTTOMRIGHT", MerchantFrame, "BOTTOMRIGHT", -14, 96)
    end
    panel:SetFrameLevel((Number(MerchantFrame:GetFrameLevel()) or 0) + 60)
    panel:EnableMouse(true)
    panel:EnableMouseWheel(true)
    panel:SetScript("OnMouseWheel", function(_, way) first = first - way * 3; Draw() end)
    panel.none = panel:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    panel.none:SetPoint("CENTER")
    panel.none:SetText("Nothing here matches.")
    panel:Hide()
    if type(MerchantFrame_Update) == "function" then
        hooksecurefunc("MerchantFrame_Update", function() Module:Follow() end)
    end
end

-- The box goes with the vendor's own tab, never with buyback.
function Module:Follow()
    if not box then return end
    box:SetShown(Active() and Selling() and true or false)
    Search(true)
end

function Module:Refresh()
    if Active() then
        if not events then
            events = CreateFrame("Frame")
            events:SetScript("OnEvent", function()
                if not MerchantFrame or not Active() then return end
                if not box then Build() end
                Module:Follow()
            end)
        end
        for _, event in ipairs({"MERCHANT_SHOW", "MERCHANT_UPDATE", "GET_ITEM_INFO_RECEIVED"}) do events:RegisterEvent(event) end
        if Selling() and not box then Build() end
    elseif events then
        events:UnregisterAllEvents()
    end
    self:Follow()
end

function Module:Initialize()
    if Active() then self:Refresh() end
end
