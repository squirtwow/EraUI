local _, EraUI = ...

-- Merchant extras (2026-12-30, the roadmap's Tier 2), each off by default:
--   Wide Vendor Window: 20 items on each page of a vendor's window instead
--     of 10, in two more columns to the right, the window that much wider.
--     The game's own item frames are used (eight more made from its own
--     template); the buyback page keeps its usual layout.
--   Bulk Buy: Shift-click an item at a vendor for EraUI's buying box instead
--     of the game's small one: type how many, or pick a stack or the most
--     you can afford and carry, and buy more than one stack at once. Items
--     bought with tokens or honour keep the game's own box. Save keeps the
--     amount for that item, for this character (EraUIDB.bulkSaved): the box
--     opens with it typed in next time (Squirt, 2 Jan 2027).
--   Restock Saved Items (folded under it): as a vendor opens, tops each saved
--     item it sells up to its amount, in the vendor's own stacks, never past
--     your gold or bags. Shift held as it opens skips it.
-- Post-hooks on the game's merchant updates only; nothing is replaced.
local M = {}
EraUI:RegisterModule("MerchantExtras", M)

local function On(key) return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting(key) == true end
local function Public(value) return not (issecretvalue and issecretvalue(value)) end
local function Num(value) if Public(value) and type(value) == "number" then return value end end

---------------------------------------------------------------------------
-- Wide Vendor Window
---------------------------------------------------------------------------

local WIDE_PAGE, NORMAL_PAGE, COLUMN_GAP = 20, 10, 12
local baseWidth, made, saved, back = nil, false, {}, nil

local function Item(i) return _G["MerchantItem" .. i] end

-- The game's merchant has frames 1 to 12; 13 to 20 are made once, from its template.
local function MakeItems()
    if made then return true end
    if not (MerchantFrame and Item(10)) then return false end
    local ok = pcall(function()
        for i = 13, WIDE_PAGE do
            if not Item(i) then CreateFrame("Frame", "MerchantItem" .. i, MerchantFrame, "MerchantItemTemplate") end
        end
    end)
    made = ok and Item(WIDE_PAGE) ~= nil
    return made
end

-- Items 11 and 12's own places (the buyback page uses them), kept to put back.
local function Remember(i)
    local item = Item(i)
    if not item or saved[i] then return end
    local points = {}
    for n = 1, item:GetNumPoints() do points[n] = { item:GetPoint(n) } end
    saved[i] = points
end

local function PutBack()
    for i, points in pairs(saved) do
        local item = Item(i)
        if item then
            item:ClearAllPoints()
            for _, p in ipairs(points) do item:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
        end
    end
end

local function Back()
    if back then return back end
    back = MerchantFrame:CreateTexture(nil, "BACKGROUND", nil, -1)
    back:SetColorTexture(.06, .055, .05, .92)
    return back
end

-- The merchant page: 11 to 20 in two columns right of the game's two, and
-- a dark backing behind them.
local function LayWide()
    if not On("wideVendor") or not MakeItems() then return end
    if MerchantFrame.selectedTab ~= nil and MerchantFrame.selectedTab ~= 1 then return end
    Remember(11); Remember(12)
    local first, second = Item(1), Item(2)
    if not (first and second) then return end
    local step = (Num(second:GetLeft()) and Num(first:GetLeft())) and (second:GetLeft() - first:GetLeft()) or 165
    for i = 11, WIDE_PAGE do
        local item = Item(i)
        local k = i - 11
        local row, column = math.floor(k / 2), k % 2
        item:ClearAllPoints()
        if column == 0 then
            item:SetPoint("TOPLEFT", Item(2 * row + 2), "TOPLEFT", step + COLUMN_GAP, 0)
        else
            item:SetPoint("TOPLEFT", Item(i - 1), "TOPLEFT", step, 0)
        end
    end
    -- The game hides 11 and 12 at the end of every merchant page, as only its
    -- buyback page uses them (Squirt, 2 Jan 2027: two items missing).
    Item(11):Show(); Item(12):Show()
    local b = Back()
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", Item(11), "TOPLEFT", -6, 6)
    b:SetPoint("BOTTOMRIGHT", Item(WIDE_PAGE), "BOTTOMRIGHT", 6, -6)
    b:Show()
end

local function Widen(on)
    if not MerchantFrame then return end
    baseWidth = baseWidth or Num(MerchantFrame:GetWidth())
    if not baseWidth then return end
    if on and MakeItems() then
        local first, second = Item(1), Item(2)
        local step = (first and second and Num(second:GetLeft()) and Num(first:GetLeft())) and (second:GetLeft() - first:GetLeft()) or 165
        MerchantFrame:SetWidth(baseWidth + step * 2 + COLUMN_GAP)
        MERCHANT_ITEMS_PER_PAGE = WIDE_PAGE
        if MerchantFrame_Update then pcall(MerchantFrame_Update) end
    else
        MerchantFrame:SetWidth(baseWidth)
        MERCHANT_ITEMS_PER_PAGE = NORMAL_PAGE
        if back then back:Hide() end
        -- (11 and 12 too, unless the buyback page is showing them.)
        for i = MerchantFrame.selectedTab == 2 and 13 or 11, WIDE_PAGE do if Item(i) then Item(i):Hide() end end
        PutBack()
    end
end

local function OnBuyback()
    if not made then return end
    PutBack()
    if back then back:Hide() end
    for i = 13, WIDE_PAGE do if Item(i) then Item(i):Hide() end end
end

---------------------------------------------------------------------------
-- Bulk Buy
---------------------------------------------------------------------------

local box
local function Money(copper)
    copper = math.floor(copper or 0)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if g > 0 then return string.format("%dg %ds %dc", g, s, c) end
    if s > 0 then return string.format("%ds %dc", s, c) end
    return string.format("%dc", c)
end

local function FreeSlots()
    local free = 0
    local api = C_Container
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local n, family
        if api and api.GetContainerNumFreeSlots then n, family = api.GetContainerNumFreeSlots(bag)
        elseif GetContainerNumFreeSlots then n, family = GetContainerNumFreeSlots(bag) end
        n = Num(n)
        -- (Plain bags only: a quiver or soul bag holds no food.)
        if n and (Num(family) or 0) == 0 then free = free + n end
    end
    return free
end

-- What one costs, the most per purchase, its name, how many it sells at a
-- time and how many it has left (nil: no limit).
-- (Forever and retail only have C_MerchantFrame.GetItemInfo now.)
local function Prices(index)
    local name, price, quantity, extended, left
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local ok, info = pcall(C_MerchantFrame.GetItemInfo, index)
        if ok and type(info) == "table" then
            name, price, quantity, extended, left = info.name, info.price, info.stackCount, info.hasExtendedCost, info.numAvailable
        end
    elseif GetMerchantItemInfo then
        local _
        name, _, price, quantity, left, _, extended = GetMerchantItemInfo(index)
    end
    price, quantity = Num(price), Num(quantity) or 1
    if not price or extended == true then return nil end
    local most = Num(GetMerchantItemMaxStack and GetMerchantItemMaxStack(index)) or 1
    quantity, left = math.max(1, quantity), Num(left)
    return price / quantity, most, name, quantity, left and left >= 0 and left * quantity or nil
end

M.Prices = Prices -- (for its test)

-- n in the stacks the vendor sells it in: 7 of a water sold by 5 is 10.
local function Bundled(index, n)
    local _, _, _, bundle = Prices(index)
    bundle = bundle or 1
    return math.ceil(math.max(0, math.floor(tonumber(n) or 0)) / bundle) * bundle
end

local function ItemID(index)
    local link = GetMerchantItemLink and GetMerchantItemLink(index)
    return Public(link) and type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
end

-- The amounts you saved, by item, for this character.
local function Saved()
    local who = UnitGUID and UnitGUID("player")
    if not EraUIDB or not Public(who) or type(who) ~= "string" then return {} end
    EraUIDB.bulkSaved = type(EraUIDB.bulkSaved) == "table" and EraUIDB.bulkSaved or {}
    EraUIDB.bulkSaved[who] = type(EraUIDB.bulkSaved[who]) == "table" and EraUIDB.bulkSaved[who] or {}
    return EraUIDB.bulkSaved[who]
end

local function Carried(id)
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    return count and Num(count(id)) or nil
end

local function Most(index)
    local each, perBuy = Prices(index)
    if not each then return 0 end
    local afford = each > 0 and math.floor((Num(GetMoney()) or 0) / each) or 9999
    local stack = perBuy
    local link = GetMerchantItemLink and GetMerchantItemLink(index)
    if Public(link) and link and C_Item and C_Item.GetItemMaxStackSizeByID then
        local id = tonumber(link:match("item:(%d+)"))
        local max = id and Num(C_Item.GetItemMaxStackSizeByID(id))
        if max then stack = max end
    end
    return math.max(0, math.min(afford, FreeSlots() * math.max(1, stack)))
end

local function Box()
    if box then return box end
    box = CreateFrame("Frame", "EraUIBulkBuy", UIParent, "BackdropTemplate")
    box:SetSize(260, 132)
    box:SetFrameStrata("DIALOG")
    box:SetClampedToScreen(true)
    box:EnableMouse(true)
    box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    box:SetBackdropColor(.06, .06, .07, 1)
    box:SetBackdropBorderColor(.45, .4, .3, 1)
    box.title = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    box.title:SetPoint("TOPLEFT", 10, -10)
    box.title:SetPoint("TOPRIGHT", -10, -10)
    box.title:SetJustifyH("LEFT")
    box.amount = CreateFrame("EditBox", nil, box, "InputBoxTemplate")
    box.amount:SetSize(70, 20)
    box.amount:SetPoint("TOPLEFT", 16, -36)
    box.amount:SetAutoFocus(true)
    box.amount:SetNumeric(true)
    box.amount:SetMaxLetters(5)
    box.cost = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    box.cost:SetPoint("LEFT", box.amount, "RIGHT", 10, 0)
    local function Button(text, w, x, y, click)
        local b = CreateFrame("Button", nil, box, "UIPanelButtonTemplate")
        if EraUI.Classic and EraUI.Classic.DarkNativeButton then EraUI.Classic.DarkNativeButton(b) end
        b:SetSize(w, 22)
        b:SetPoint("TOPLEFT", x, y)
        b:SetText(text)
        b:SetScript("OnClick", click)
        return b
    end
    Button("1 Stack", 70, 10, -64, function()
        local _, perBuy = Prices(box.index)
        local stack = perBuy or 1
        local link = GetMerchantItemLink and GetMerchantItemLink(box.index)
        if Public(link) and link and C_Item and C_Item.GetItemMaxStackSizeByID then
            local id = tonumber(link:match("item:(%d+)"))
            stack = (id and Num(C_Item.GetItemMaxStackSizeByID(id))) or stack
        end
        box.amount:SetNumber(stack)
    end)
    Button("Max", 60, 86, -64, function() box.amount:SetNumber(Most(box.index)) end)
    -- Save, or Forget while the amount typed is the one saved.
    box.save = Button("Save", 90, 152, -64, function()
        local id, n = ItemID(box.index), box.amount:GetNumber() or 0
        if not id then return end
        local saved = Saved()
        if n <= 0 or saved[id] == n then saved[id] = nil else saved[id] = n end
        box.Say()
    end)
    box.note = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    box.note:SetPoint("TOPLEFT", 164, -103)
    function box.Say()
        local id = ItemID(box.index)
        local kept, n = id and Saved()[id], box.amount:GetNumber() or 0
        box.save:SetText(kept and (n == kept or n == 0) and "Forget" or "Save")
        box.note:SetText(kept and ("Saved: " .. kept) or "")
    end
    Button("Buy", 70, 10, -98, function() M.Buy(box.index, box.amount:GetNumber()) box:Hide() end)
    Button("Cancel", 70, 86, -98, function() box:Hide() end)
    box.amount:SetScript("OnTextChanged", function(self)
        local each = Prices(box.index)
        local n = self:GetNumber() or 0
        local real = Bundled(box.index, n)
        box.cost:SetText(each and ((real ~= n and real .. " " or "") .. "= " .. Money(each * real)) or "")
        box.Say()
    end)
    box.amount:SetScript("OnEnterPressed", function() M.Buy(box.index, box.amount:GetNumber()) box:Hide() end)
    box.amount:SetScript("OnEscapePressed", function() box:Hide() end)
    box:Hide()
    return box
end

-- Buys n, a purchase at a time (each at most the vendor's most), a moment
-- apart, after `before` others. Stops if the vendor shuts or its list moves.
-- Returns how many purchases are lined up.
local visit = 0
function M.Buy(index, n, before)
    local i = before or 0
    if not index or not BuyMerchantItem then return i end
    n = Bundled(index, n)
    local _, perBuy, _, bundle = Prices(index)
    bundle = bundle or 1
    perBuy = math.max(bundle, math.floor((perBuy or 1) / bundle) * bundle)
    local id, now = ItemID(index), visit
    while n > 0 do
        local take = math.min(n, perBuy)
        n = n - take
        C_Timer.After(i * .25, function()
            if now == visit and MerchantFrame and MerchantFrame:IsShown() and ItemID(index) == id then BuyMerchantItem(index, take) end
        end)
        i = i + 1
    end
    return i
end

-- Restock Saved Items: what each saved item this vendor sells is short of.
function M.Restock()
    if not (On("bulkBuy") and On("bulkRestock")) or not (MerchantFrame and MerchantFrame:IsShown()) then return end
    if InCombatLockdown and InCombatLockdown() then return end
    local saved = Saved()
    if not next(saved) then return end
    local gold, slots, lined, done, bought = Num(GetMoney()) or 0, FreeSlots(), 0, {}, {}
    for index = 1, Num(GetMerchantNumItems and GetMerchantNumItems()) or 0 do
        local id = ItemID(index)
        local want, have = id and not done[id] and Num(saved[id]), id and Carried(id)
        local each, _, name, bundle, left = Prices(index)
        -- Ammo Restock buys your ammo on its own tick: never both.
        local class
        if want and C_Item and C_Item.GetItemInfoInstant then class = select(6, C_Item.GetItemInfoInstant(id)) end
        if want and have and each and have < want and not (class == 6 and On("ammoRestock") and On("ammoRestockAuto")) then
            done[id] = true
            local stack = math.max(1, Num(C_Item and C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(id)) or bundle)
            local part = have % stack
            local room = slots * stack + (part > 0 and stack - part or 0)
            local n = Bundled(index, want - have)
            local most = math.min(room, each > 0 and math.floor(gold / each + .0001) or n, left or n)
            n = math.min(n, math.floor(most / bundle) * bundle)
            if n > 0 then
                lined = M.Buy(index, n, lined)
                gold = gold - each * n
                slots = math.max(0, slots - math.max(0, math.ceil((n - (part > 0 and stack - part or 0)) / stack)))
                bought[#bought + 1] = n .. " " .. (Public(name) and name or "items")
            end
        end
    end
    if #bought > 0 and EraUI.Status then EraUI:Status("Restocking: " .. table.concat(bought, ", ") .. ".") end
end

function M.Ask(button)
    local index = button and button.GetID and button:GetID()
    if not Num(index) then return end
    local each, _, name = Prices(index)
    if not each then return end
    if StackSplitFrame and StackSplitFrame:IsShown() then StackSplitFrame:Hide() end
    local b = Box()
    b.index = index
    b.title:SetText("Buy " .. (Public(name) and name or "item"))
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", button, "TOPRIGHT", 8, 0)
    local id = ItemID(index)
    b.amount:SetNumber(id and Saved()[id] or 1)
    b.Say()
    b:Show()
end

---------------------------------------------------------------------------
-- Set up
---------------------------------------------------------------------------

local hooked = false
function M:Refresh()
    if not hooked then
        hooked = true
        if type(MerchantFrame_UpdateMerchantInfo) == "function" then
            hooksecurefunc("MerchantFrame_UpdateMerchantInfo", function() pcall(LayWide) end)
        end
        if type(MerchantFrame_UpdateBuybackInfo) == "function" then
            hooksecurefunc("MerchantFrame_UpdateBuybackInfo", function() pcall(OnBuyback) end)
        end
        if type(MerchantItemButton_OnModifiedClick) == "function" then
            hooksecurefunc("MerchantItemButton_OnModifiedClick", function(button, mouse)
                if On("bulkBuy") and IsShiftKeyDown and IsShiftKeyDown() and mouse ~= "RightButton" then pcall(M.Ask, button) end
            end)
        end
    end
    if MerchantFrame and MerchantFrame:IsShown() then
        pcall(Widen, On("wideVendor"))
        if MerchantFrame_Update then pcall(MerchantFrame_Update) end
    end
    if not On("bulkBuy") and box then box:Hide() end
end

function M:Initialize()
    local events = CreateFrame("Frame")
    events:RegisterEvent("MERCHANT_SHOW")
    events:RegisterEvent("MERCHANT_CLOSED")
    events:SetScript("OnEvent", function(_, event)
        if event == "MERCHANT_SHOW" then
            visit = visit + 1
            local now = visit
            pcall(Widen, On("wideVendor"))
            -- (The vendor's list can take a moment to fill.)
            if On("bulkBuy") and On("bulkRestock") and not (IsShiftKeyDown and IsShiftKeyDown()) then
                C_Timer.After(.3, function() if now == visit then pcall(M.Restock) end end)
            end
        else
            visit = visit + 1
            if box then box:Hide() end
        end
    end)
    self:Refresh()
end
