local _, EraUI = ...
-- Item Marks (/era > Bags & Vendors > Bank & Marks): Alt and right-click an
-- item in your bags or bank for a small menu:
--   Lock           it can't be dragged, dropped, deleted or sold by accident
--   Junk           Auto-sell Junk sells it too
--   For the bank   Bank Buttons' Deposit puts it away
--   For the auction house   a reminder, and Bank Buttons' Withdraw takes it out
--   A note         shown on its tooltip
-- Marks go by item, so every stack and every character has them.
--
-- The small icons sit on mouse-free frames of ours. A locked item gets one
-- that takes its left-clicks and drags, so it can't be picked up. While a
-- vendor, bank, mailbox, trade or auction house is open, every locked item in
-- your bags is also locked by the game (C_Item.LockItem): a right-click to
-- sell, deposit, send or trade it gets the game's "Item is locked". They're
-- unlocked as those close, so away from them a locked potion still drinks.
-- The game's own Clean Up button can still move it.
local Module = {}
EraUI:RegisterModule("ItemMarks", Module)

local Kit = EraUI.WindowKit
local Number = Kit.Number

local KINDS = {
    {key = "junk", name = "Junk", about = "Auto-sell Junk sells it too.", icon = "Interface\\Buttons\\UI-GroupLoot-Coin-Up"},
    {key = "bank", name = "For the bank", about = "Deposit at your bank puts it away.", icon = "Interface\\Minimap\\Tracking\\Banker"},
    {key = "auction", name = "For the auction house", about = "Withdraw at your bank takes it out.", icon = "Interface\\Minimap\\Tracking\\Auctioneer"},
}
local KIND = {}
for _, kind in ipairs(KINDS) do KIND[kind.key] = kind end
local LOCK, NOTE = "Interface\\PetBattles\\PetBattle-LockIcon", "Interface\\Buttons\\UI-GuildButton-PublicNote-Up"

-- Windows where a right-click moves or sells an item.
local OPENS = {MERCHANT_SHOW = "vendor", BANKFRAME_OPENED = "bank", MAIL_SHOW = "mail", TRADE_SHOW = "trade",
    AUCTION_HOUSE_SHOW = "auction"}
local CLOSES = {MERCHANT_CLOSED = "vendor", BANKFRAME_CLOSED = "bank", MAIL_CLOSED = "mail", TRADE_CLOSED = "trade",
    AUCTION_HOUSE_CLOSED = "auction"}
local open = {}

local drawn = setmetatable({}, {__mode = "k"}) -- item button -> our frame on it
local clicks = setmetatable({}, {__mode = "k"}) -- item buttons whose clicks are heard
local events, queued, watching, menu, tipped

local function Active()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("itemMarks") == true
end

-- What's kept ------------------------------------------------------------------------

local function Store()
    EraUIDB = EraUIDB or {}
    if type(EraUIDB.itemMarks) ~= "table" then EraUIDB.itemMarks = {} end
    return EraUIDB.itemMarks
end

-- {lock, mark, note}, or nil for an item with none.
function Module.Get(id)
    local kept = id and type(EraUIDB) == "table" and type(EraUIDB.itemMarks) == "table" and EraUIDB.itemMarks["i" .. id]
    return type(kept) == "table" and kept or nil
end

-- Asked by whatever sells, deposits or discards: nothing is marked while it's off.
function Module.Locked(id)
    local kept = Active() and Module.Get(id)
    return kept and kept.lock == true or false
end
function Module.Is(id, kind)
    local kept = Active() and Module.Get(id)
    return kept and kept.mark == kind or false
end

function Module.Set(id, field, value)
    local store, key = Store(), "i" .. id
    local kept = type(store[key]) == "table" and store[key] or {}
    kept[field] = value
    -- A locked item is never junk.
    if field == "lock" and value and kept.mark == "junk" then kept.mark = nil end
    if field == "mark" and value == "junk" then kept.lock = nil end
    store[key] = next(kept) ~= nil and kept or nil
    Module:Paint()
end

-- The menu ---------------------------------------------------------------------------

local function Tick(parent, click)
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(22)
    row.box = CreateFrame("Frame", nil, row, "BackdropTemplate")
    Kit.Skin(row.box, .9)
    row.box:SetSize(14, 14)
    row.box:SetPoint("LEFT", 2, 0)
    row.tick = row.box:CreateTexture(nil, "ARTWORK")
    row.tick:SetPoint("TOPLEFT", 3, -3)
    row.tick:SetPoint("BOTTOMRIGHT", -3, 3)
    row.tick:SetColorTexture(1, .82, 0, 1)
    row.name = Kit.Text(row)
    row.name:SetPoint("LEFT", row.box, "RIGHT", 8, 0)
    local light = row:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints()
    light:SetColorTexture(1, 1, 1, .08)
    row:SetScript("OnClick", click)
    row:SetScript("OnEnter", function(self) Kit.Tip(self, "RIGHT", {{self.name:GetText(), 1, 1, 1}, {self.about, 1, .82, 0, 220}}) end)
    row:SetScript("OnLeave", Kit.Untip)
    return row
end

local function ShowMenuState()
    local kept = Module.Get(menu.id) or {}
    menu.lock.tick:SetShown(kept.lock == true)
    for _, row in ipairs(menu.kinds) do row.tick:SetShown(kept.mark == row.key) end
end

local function SaveNote()
    if not (menu and menu.id) then return end
    local text = (menu.note:GetText() or ""):match("^%s*(.-)%s*$")
    local kept = Module.Get(menu.id)
    if text == (kept and kept.note or "") then return end
    Module.Set(menu.id, "note", text ~= "" and text or nil)
end

local function BuildMenu()
    menu = Kit.Window("EraUIItemMarks", 236, 214, "")
    menu:SetFrameStrata("DIALOG")
    menu.title:SetPoint("TOPRIGHT", -32, -12)
    menu.lock = Tick(menu, function()
        local kept = Module.Get(menu.id)
        Module.Set(menu.id, "lock", not (kept and kept.lock) or nil)
        ShowMenuState()
    end)
    menu.lock.name:SetText("Lock")
    menu.lock.about = "Can't be dragged, dropped, deleted or sold by accident. The bags' own Clean Up button can still move it."
    menu.lock:SetPoint("TOPLEFT", 12, -36)
    menu.lock:SetPoint("TOPRIGHT", -12, -36)
    menu.kinds = {}
    for i, kind in ipairs(KINDS) do
        local row = Tick(menu, function(self)
            local kept = Module.Get(menu.id)
            Module.Set(menu.id, "mark", not (kept and kept.mark == self.key) and self.key or nil)
            ShowMenuState()
        end)
        row.key, row.about = kind.key, kind.about
        row.name:SetText(kind.name)
        row:SetPoint("TOPLEFT", 12, -36 - i * 24)
        row:SetPoint("TOPRIGHT", -12, -36 - i * 24)
        menu.kinds[i] = row
    end
    menu.noteTitle = Kit.Text(menu, "GameFontNormalSmall", Kit.GOLD)
    menu.noteTitle:SetPoint("TOPLEFT", 14, -140)
    menu.noteTitle:SetText("Note")
    menu.note = Kit.Field(menu, 120)
    menu.note:SetPoint("TOPLEFT", 12, -156)
    menu.note:SetPoint("TOPRIGHT", -12, -156)
    menu.note:SetScript("OnEnterPressed", function(self) SaveNote(); self:ClearFocus() end)
    menu.note:SetScript("OnEscapePressed", function(self) self:ClearFocus(); menu:Hide() end)
    menu.note:SetScript("OnEditFocusLost", SaveNote)
    menu.hint = Kit.Text(menu, "GameFontDisableSmall")
    menu.hint:SetPoint("TOPLEFT", 14, -188)
    menu.hint:SetText("Every stack of it has the same marks.")
    menu:HookScript("OnHide", function() SaveNote(); menu.id = nil end)
end

function Module.Open(id, link)
    if not id then return end
    if not menu then BuildMenu() end
    if menu:IsShown() then menu:Hide() end
    menu.id = id
    menu.title:SetText(link or C_Item.GetItemInfo(id) or "Item " .. id)
    local kept = Module.Get(id)
    menu.note:SetText(kept and kept.note or "")
    ShowMenuState()
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale + 12, y / scale + 12)
    Kit.Untip()
    menu:Show()
end

-- On the item buttons ------------------------------------------------------------------

local function Held(bag, slot)
    local info = bag and slot and C_Container.GetContainerItemInfo(bag, slot)
    if type(info) ~= "table" then return end
    return Number(info.itemID), type(info.hyperlink) == "string" and info.hyperlink or nil
end

local function Clicked(button, mouse)
    if mouse ~= "RightButton" or not Active() or not IsAltKeyDown() or IsShiftKeyDown() or IsControlKeyDown() then return end
    local where = clicks[button]
    if where then Module.Open(Held(where.bag, where.slot)) end
end

local function Mark(button)
    local mark = drawn[button]
    if mark then return mark end
    if InCombatLockdown() then return end
    mark = CreateFrame("Frame", nil, button)
    mark:SetAllPoints(button)
    mark:EnableMouse(false)
    mark:SetFrameLevel((Number(button:GetFrameLevel()) or 0) + 5)
    local function Icon(point, x, y, size, art)
        local icon = mark:CreateTexture(nil, "OVERLAY")
        icon:SetSize(size, size)
        icon:SetPoint(point, x, y)
        if art then icon:SetTexture(art) end
        return icon
    end
    mark.kind = Icon("TOPLEFT", 1, -1, 16)
    mark.lock = Icon("TOPRIGHT", -1, -1, 16, LOCK)
    mark.note = Icon("BOTTOMLEFT", 1, 1, 13, NOTE)
    drawn[button] = mark
    return mark
end

-- The clicks a locked item never hears.
local function Shield(mark, button)
    if mark.shield then return mark.shield end
    local shield = CreateFrame("Button", nil, mark)
    shield:SetAllPoints()
    shield:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    shield:RegisterForDrag("LeftButton")
    shield:EnableMouse(true)
    if shield.SetMouseMotionEnabled then shield:SetMouseMotionEnabled(false) end -- the item's tooltip still shows
    local function Told()
        local now = GetTime()
        if mark.told and now - mark.told < 2 then return end
        mark.told = now
        EraUI:Print((mark.link or "That item") .. " is locked. Alt and right-click it to unlock it.")
    end
    shield:SetScript("OnDragStart", Told)
    shield:SetScript("OnReceiveDrag", Told)
    shield:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" and IsAltKeyDown() then return Clicked(button, mouse) end
        if IsModifiedClick("CHATLINK") and mark.link and HandleModifiedItemClick then return HandleModifiedItemClick(mark.link) end
        Told()
    end)
    mark.shield = shield
    return shield
end

local function PaintButton(button, bag, slot)
    local id, link = Held(bag, slot)
    if not clicks[button] and type(button.HookScript) == "function" and not InCombatLockdown() then
        clicks[button] = {}
        button:HookScript("OnClick", Clicked)
    end
    if clicks[button] then clicks[button].bag, clicks[button].slot = bag, slot end
    local kept = Active() and Module.Get(id) or nil
    local mark = drawn[button] or kept and Mark(button)
    if not mark then return end
    mark:SetShown(kept ~= nil)
    if not kept then
        if mark.shield then mark.shield:Hide() end
        return
    end
    mark.link = link
    local kind = KIND[kept.mark or ""]
    mark.kind:SetShown(kind ~= nil)
    if kind then mark.kind:SetTexture(kind.icon) end
    mark.lock:SetShown(kept.lock == true)
    mark.note:SetShown(kept.note ~= nil)
    if kept.lock then
        -- Made out of a fight only. Right-clicks always reach the item: at a
        -- vendor and the like the game's own lock refuses them.
        if InCombatLockdown() and not mark.shield then return end
        local shield = Shield(mark, button)
        if shield.SetPassThroughButtons and not mark.passing and not InCombatLockdown() then
            mark.passing = true
            pcall(shield.SetPassThroughButtons, shield, "RightButton")
        end
        shield:Show()
    elseif mark.shield then
        mark.shield:Hide()
    end
end

-- The game's own lock on every locked item in your bags while a vendor,
-- bank, mailbox, trade or auction house is open; lifted from the rest (and
-- from all once they close or this is off). held: "bag:slot" -> {bag, slot}.
local held = {}
local function Place(bag, slot)
    if not (ItemLocation and ItemLocation.CreateFromBagAndSlot) then return end
    local fine, where = pcall(ItemLocation.CreateFromBagAndSlot, ItemLocation, bag, slot)
    return fine and where or nil
end
function Module.GameLocks()
    if not (C_Item and C_Item.LockItem and C_Item.UnlockItem and C_Container) then return end
    local want = {}
    if Active() and next(open) ~= nil then
        for bag = 0, Number(NUM_BAG_SLOTS) or 4 do
            for slot = 1, Number(C_Container.GetContainerNumSlots(bag)) or 0 do
                local id = Held(bag, slot)
                if id and Module.Locked(id) then want[bag .. ":" .. slot] = {bag, slot} end
            end
        end
    end
    for key, at in pairs(held) do
        if not want[key] then
            local where = Place(at[1], at[2])
            if where then pcall(C_Item.UnlockItem, where) end
            held[key] = nil
        end
    end
    for key, at in pairs(want) do
        local where = Place(at[1], at[2])
        if where then
            local fine, locked = pcall(C_Item.IsLocked, where)
            if not (fine and locked == true) then pcall(C_Item.LockItem, where) end
            held[key] = at
        end
    end
end

function Module:Paint()
    queued = false
    Module.GameLocks()
    for _, mark in pairs(drawn) do mark:Hide() end
    if not Active() then return end
    local bags = EraUI.modules.BagItemLevels
    if bags and bags.EachButton then bags.EachButton(PaintButton) end
    local panel = _G.BankPanel
    if panel and panel:IsVisible() and type(panel.EnumerateValidItems) == "function" then
        for button in panel:EnumerateValidItems() do
            local bag, slot = button:GetBankTabID(), button:GetContainerSlotID()
            if bag and slot then PaintButton(button, bag, slot) end
        end
    end
end

local function Queue()
    if queued or not Active() then return end
    queued = true
    C_Timer.After(0, function() Module:Paint() end)
end

local function TipLines(id)
    local kept = Active() and Module.Get(id)
    if not kept then return end
    local rows = {}
    if kept.lock then rows[#rows + 1] = {"Locked"} end
    local kind = KIND[kept.mark or ""]
    if kind then rows[#rows + 1] = {"Marked: " .. kind.name} end
    if kept.note then rows[#rows + 1] = {"Note: " .. kept.note, nil, .6, .85, 1} end
    return rows
end

function Module:Refresh()
    if Active() then
        if not tipped then
            tipped = true
            Kit.OnItemTip(TipLines)
        end
        local bags = EraUI.modules.BagItemLevels
        if bags and bags.Watch and not watching then
            watching = true
            bags.Watch(Queue)
            local panel = _G.BankPanel
            for _, method in ipairs({"GenerateItemSlotsForSelectedTab", "RefreshAllItemsForSelectedTab"}) do
                if panel and type(panel[method]) == "function" then hooksecurefunc(panel, method, Queue) end
            end
        end
        if not events then
            events = CreateFrame("Frame")
            events:SetScript("OnEvent", function(_, event)
                if OPENS[event] then open[OPENS[event]] = true; Module:Paint() return end
                if CLOSES[event] then open[CLOSES[event]] = nil end
                Queue()
            end)
        end
        for _, event in ipairs({"BAG_UPDATE_DELAYED", "ITEM_LOCK_CHANGED", "PLAYER_REGEN_ENABLED"}) do events:RegisterEvent(event) end
        for event in pairs(OPENS) do events:RegisterEvent(event) end
        for event in pairs(CLOSES) do events:RegisterEvent(event) end
    else
        if events then events:UnregisterAllEvents() end
        open = {}
        if menu then menu:Hide() end
    end
    self:Paint()
end

function Module:Initialize()
    if Active() then self:Refresh() end
end
