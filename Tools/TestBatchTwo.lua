-- Item Marks, Bank Buttons, Bank Viewer, Quest Item Tooltips, Auction Prices,
-- Command Palette, Macro List and Fishing Keys on a small mock of the game.
-- Run from the addon folder.
local checks = 0
local function equal(got, want, label)
    checks = checks + 1
    if type(got) == "string" then got = got:gsub("%.0%f[%D]", "") end
    assert(got == want, label .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

-- Frames --------------------------------------------------------------------------------
local Proto, made = {}, {}
local function New(kind, name, parent)
    local f = setmetatable({made = kind, name = name, parent = parent, shown = true, scripts = {}, hooks = {}, events = {},
        attributes = {}, wide = 300, tall = 300, level = 1}, {__index = function(_, key)
        if Proto[key] then return Proto[key] end
        if type(key) == "string" and key:match("^[A-Z]") then return function() end end
    end})
    made[#made + 1] = f
    if name then _G[name] = f end
    return f
end
function Proto:Fire(script, ...)
    if self.scripts[script] then self.scripts[script](self, ...) end
    for _, fn in ipairs(self.hooks[script] or {}) do fn(self, ...) end
end
function Proto:Show() if not self.shown then self.shown = true; self:Fire("OnShow") end end
function Proto:Hide() if self.shown then self.shown = false; self:Fire("OnHide") end end
function Proto:SetShown(on) if on then self:Show() else self:Hide() end end
function Proto:IsShown() return self.shown end
function Proto:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Proto:SetScript(script, fn) self.scripts[script] = fn end
function Proto:HookScript(script, fn) self.hooks[script] = self.hooks[script] or {}; table.insert(self.hooks[script], fn) end
function Proto:RegisterEvent(event) self.events[event] = true end
function Proto:RegisterUnitEvent(event) self.events[event] = true end
function Proto:UnregisterAllEvents() self.events = {} end
function Proto:GetWidth() return self.wide end
function Proto:GetHeight() return self.tall end
function Proto:SetSize(w, h) self.wide, self.tall = w, h end
function Proto:SetHeight(h) self.tall = h end
function Proto:SetWidth(w) self.wide = w end
function Proto:GetEffectiveScale() return 1 end
function Proto:GetFrameLevel() return self.level end
function Proto:CreateTexture() return New("Texture", nil, self) end
function Proto:CreateFontString() return New("FontString", nil, self) end
function Proto:SetText(text) self.text = text; if self.made == "EditBox" then self:Fire("OnTextChanged") end end
function Proto:GetText() return self.text or "" end
function Proto:SetTexture(art) self.art = art end
function Proto:SetEnabled(on) self.enabled = on end
function Proto:Click(button) self:Fire("OnClick", button or "LeftButton") end
function Proto:SetAttribute(key, value) assert(not InCombatLockdown(), "attribute in a fight"); self.attributes[key] = value end
function Proto:GetAttribute(key) return self.attributes[key] end
function Proto:SetPassThroughButtons(...) assert(not InCombatLockdown(), "pass through in a fight"); self.passes = ... end
function Proto:ClearFocus() if self.focus then self.focus = false; self:Fire("OnEditFocusLost") end end
function Proto:SetFocus() self.focus = true end

local combat, alt, shift = false, false, false
UIParent = New("Frame", "UIParent")
CreateFrame = function(kind, name, parent) return New(kind, name, parent) end
InCombatLockdown = function() return combat end
IsAltKeyDown = function() return alt end
IsShiftKeyDown = function() return shift end
IsControlKeyDown = function() return false end
IsModifiedClick = function() return false end
GetCursorPosition = function() return 400, 400 end
hooksecurefunc = function(owner, name, fn)
    if type(owner) == "string" then owner, name, fn = _G, owner, name end
    local old = owner[name]
    rawset(owner, name, function(...) old(...); fn(...) end)
end
unpack = unpack or table.unpack
SlashCmdList = {}
local clock = 1000000
time = function() return clock end
GetTime = function() return clock end
local timers = {}
C_Timer = {After = function(_, fn) timers[#timers + 1] = fn end,
    NewTicker = function(_, fn)
        local ticker = {}
        function ticker:Cancel() self.dead = true end
        local function Tick() if not ticker.dead then fn(); timers[#timers + 1] = Tick end end
        timers[#timers + 1] = Tick
        return ticker
    end}
local function Timers(rounds)
    for _ = 1, rounds or 1 do local run = timers; timers = {}; for _, fn in ipairs(run) do fn() end end
end
local function Fire(event, ...)
    for i = 1, #made do
        local frame = made[i]
        if frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame, event, ...) end
    end
end

-- The game's items, bags and bank --------------------------------------------------------
local ITEMS = { -- name, quality, stack, price, class, bind
    [101] = {"Wool Cloth", 1, 20, 33, 7, 0}, [102] = {"Broken Tooth", 0, 5, 5, 15, 0}, [103] = {"Iron Sword", 2, 1, 900, 2, 2},
    [104] = {"Murloc Eye", 1, 20, 0, 12, 4}, [105] = {"Healing Potion", 1, 5, 40, 0, 0},
}
local slots = {}
local function Put(bag, slot, id, count) slots[bag .. ":" .. slot] = id and {id = id, count = count} or nil end
local function Count(bag, slot) local held = slots[bag .. ":" .. slot]; return held and held.id .. "x" .. held.count or "-" end
local SIZES = {[0] = 4, [1] = 0, [2] = 0, [3] = 0, [4] = 0, [6] = 4}
NUM_BAG_SLOTS = 4
local cursor, search = nil, nil
local function Link(id) return "|cffffffff|Hitem:" .. id .. "|h[" .. ITEMS[id][1] .. "]|h|r" end
local function Into(bags, id, count) -- fills part stacks, then a free slot
    for _, bag in ipairs(bags) do
        for slot = 1, SIZES[bag] do
            local held = slots[bag .. ":" .. slot]
            if held and held.id == id and held.count < ITEMS[id][3] then
                local take = math.min(count, ITEMS[id][3] - held.count)
                held.count, count = held.count + take, count - take
                if count == 0 then return 0 end
            end
        end
    end
    for _, bag in ipairs(bags) do
        for slot = 1, SIZES[bag] do if not slots[bag .. ":" .. slot] then Put(bag, slot, id, count); return 0 end end
    end
    return count
end
local sold = {}
C_Container = {
    GetContainerNumSlots = function(bag) return SIZES[bag] or 0 end,
    GetContainerNumFreeSlots = function(bag)
        local free = 0
        for slot = 1, SIZES[bag] or 0 do if not slots[bag .. ":" .. slot] then free = free + 1 end end
        return free, 0
    end,
    GetContainerItemInfo = function(bag, slot)
        local held = slots[bag .. ":" .. slot]
        if not held then return end
        return {itemID = held.id, stackCount = held.count, quality = ITEMS[held.id][2], hyperlink = Link(held.id), hasNoValue = ITEMS[held.id][4] == 0,
            isFiltered = search ~= nil and not ITEMS[held.id][1]:lower():find(search, 1, true)}
    end,
    GetContainerItemQuestInfo = function(bag, slot)
        local held = slots[bag .. ":" .. slot]
        return {isQuestItem = held ~= nil and ITEMS[held.id][5] == 12}
    end,
    UseContainerItem = function(bag, slot)
        local held = slots[bag .. ":" .. slot]
        assert(held, "used an empty slot")
        if MerchantFrame and MerchantFrame:IsShown() then sold[#sold + 1] = held.id; Put(bag, slot); return end
        local left = Into(bag == 6 and {0} or {6}, held.id, held.count)
        if left == 0 then Put(bag, slot) else held.count = left end
    end,
    PickupContainerItem = function(bag, slot)
        local key = bag .. ":" .. slot
        if cursor then
            local held = slots[key]
            if held then held.count = held.count + cursor.count else Put(bag, slot, cursor.id, cursor.count) end
            cursor = nil
        else
            cursor = slots[key]
            slots[key] = nil
        end
    end,
    SplitContainerItem = function(bag, slot, count)
        local held = slots[bag .. ":" .. slot]
        held.count = held.count - count
        cursor = {id = held.id, count = count}
    end,
}
CursorHasItem = function() return cursor ~= nil end
local function ID(item) return type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)")) end
C_Item = {
    GetItemInfo = function(item)
        local info = ITEMS[ID(item)]
        if not info then return end
        return info[1], Link(ID(item)), info[2], 1, 1, "", "", info[3], "", 1, info[4], info[5], 0, info[6]
    end,
    GetItemInfoInstant = function(item) return ID(item), "", "", "", 1, ITEMS[ID(item)][5], 0 end,
}
Enum = {BankType = {Character = 0}, TooltipDataType = {Item = 0}}
C_Bank = {FetchPurchasedBankTabIDs = function() return {6} end}
BankFrame = New("Frame", "BankFrame"); BankFrame.shown = false
function BankFrame:GetActiveBankType() return 0 end
BankItemSearchBox = New("EditBox", "BankItemSearchBox", BankFrame)
MerchantFrame = New("Frame", "MerchantFrame"); MerchantFrame.shown = false
local tipLines
TooltipDataProcessor = {AddTooltipPostCall = function(_, fn) tipLines = fn end}
GameTooltip = New("GameTooltip", "GameTooltip")
function GameTooltip:AddLine(text) self.lines[#self.lines + 1] = text end
function GameTooltip:AddDoubleLine(left, right) self.lines[#self.lines + 1] = left .. " = " .. right end
function GameTooltip:GetOwner() return self.owner end
local function Tip(id, owner)
    GameTooltip.lines, GameTooltip.owner = {}, owner
    tipLines(GameTooltip, {id = id})
    return table.concat(GameTooltip.lines, " | ")
end
UnitClass = function() return "Rogue", "ROGUE" end
UnitLevel = function() return 56 end
UnitFactionGroup = function() return "Horde" end
GetMoneyString = function(copper) return copper .. "c" end

-- EraUI ----------------------------------------------------------------------------------
local settings, said = {enabled = true}, {}
EraUIDB = {}
local E = {modules = {}, Classic = {CloseOnEscape = function() end}}
E.Look = {
    Build = function(kind, parent, _, setup)
        local f = New(kind, setup.name, parent)
        if setup.size then f:SetSize(setup.size[1], setup.size[2]) end
        if setup.hidden then f.shown = false end
        return f
    end,
    PanelButton = function(parent, text, width)
        local f = New("Button", nil, parent); f.text, f.wide = text, width; return f
    end,
    ShowTip = function() end, HideTip = function() end,
}
local me = "Squirt Ranger"
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return settings[key] end
function E:Print(text) said[#said + 1] = text end
function E:PlayerFullName() return me end
local function Last() return said[#said] end
local function Load(name) assert(loadfile("Modules/" .. name .. ".lua"))("EraUI", E); return E.modules[name] end
Load("WindowKit")

-- A bag button each, as Bag Item Levels hands them out.
local buttons = {}
for slot = 1, 4 do
    local button = New("ItemButton", nil, UIParent)
    button.GetBagID, button.GetID = function() return 0 end, function() return slot end
    buttons[slot] = button
end
local watchers = {}
E.modules.BagItemLevels = {EachButton = function(fn) for slot = 1, 4 do fn(buttons[slot], 0, slot) end end,
    Watch = function(fn) watchers[#watchers + 1] = fn end}

-- Item Marks ----------------------------------------------------------------------------
local Marks = Load("ItemMarks")
do
    local function On(button) for _, f in ipairs(made) do if f.parent == button and f.made == "Frame" then return f end end end
    Put(0, 1, 101, 7); Put(0, 2, 102, 3); Put(0, 3, 103, 1); Put(0, 4, 105, 2)
    local before = #made
    Marks:Initialize()
    equal(#made, before, "off: nothing made")
    Marks.Set(101, "lock", true)
    equal(Marks.Locked(101), false, "off: nothing counts as locked")
    settings.itemMarks = true
    Marks:Refresh()
    equal(Marks.Locked(101), true, "on: the lock counts")
    local mark = On(buttons[1])
    equal(mark.shown and mark.lock.shown, true, "its padlock shows")
    equal(On(buttons[2]), nil, "an item with no marks gets no frame")
    equal(mark.shield.passes, "RightButton", "right-click still uses a locked item")
    -- The game's own lock, while a vendor and the like is open.
    local gameLocked = {}
    ItemLocation = {CreateFromBagAndSlot = function(_, bag, slot) return {bag = bag, slot = slot} end}
    C_Item.LockItem = function(at) gameLocked[at.bag .. ":" .. at.slot] = true end
    C_Item.UnlockItem = function(at) gameLocked[at.bag .. ":" .. at.slot] = nil end
    C_Item.IsLocked = function(at) return gameLocked[at.bag .. ":" .. at.slot] == true end
    local function Locks() local list = {} for key in pairs(gameLocked) do list[#list + 1] = key end table.sort(list) return table.concat(list, ",") end
    equal(Locks(), "", "away from a vendor: no game lock, so a potion still drinks")
    Fire("MERCHANT_SHOW")
    equal(Locks() .. " " .. mark.shield.passes, "0:1 RightButton", "at a vendor: the game locks it (selling says Item is locked)")
    mark.shield:Click("LeftButton")
    equal(Last():find("is locked") ~= nil, true, "picking it up: it says why")
    combat = true
    Fire("MERCHANT_CLOSED"); Timers()
    equal(Locks(), "", "the vendor closed: unlocked, in a fight too")
    combat = false
    Fire("MAIL_SHOW")
    equal(Locks(), "0:1", "at the mailbox too")
    Marks.Set(101, "lock", nil)
    equal(Locks(), "", "unlocked in the menu: the game's lock lifted")
    Marks.Set(101, "lock", true)
    Fire("MAIL_CLOSED"); Timers()
    equal(Locks(), "", "and gone as the mailbox closes")
    -- The menu.
    buttons[2]:Click("RightButton")
    equal(_G.EraUIItemMarks, nil, "a plain right-click opens nothing")
    alt = true
    buttons[2]:Click("RightButton")
    local menu = EraUIItemMarks
    equal(menu.shown and menu.id, 102, "Alt and right-click opens it for that item")
    menu.kinds[1]:Click()
    equal(Marks.Is(102, "junk"), true, "Junk ticked")
    menu.lock:Click()
    equal(tostring(Marks.Locked(102)) .. tostring(Marks.Is(102, "junk")), "truefalse", "locking it takes it off junk")
    menu.kinds[1]:Click()
    equal(tostring(Marks.Locked(102)) .. tostring(Marks.Is(102, "junk")), "falsetrue", "and junk unlocks it")
    menu.note:SetText("  for Bob  ")
    menu:Hide()
    equal(Marks.Get(102).note, "for Bob", "the note is kept as it closes")
    equal(Tip(102), "Marked: Junk | Note: for Bob", "both on its tooltip")
    Marks.Set(102, "note", nil); Marks.Set(102, "mark", nil)
    equal(EraUIDB.itemMarks.i102, nil, "an item with none left isn't kept")
    equal(Tip(102), "", "and its tooltip is as it was")
    alt = false
end

-- Auto-sell Junk with marks ----------------------------------------------------------------
do
    GetRepairAllCost, CanMerchantRepair = function() return 0, false end, function() return false end
    Load("MerchantTools"):Initialize()
    settings.autoSellJunk = true
    Marks.Set(103, "mark", "junk"); Marks.Set(102, "lock", true)
    MerchantFrame.shown = true
    Fire("MERCHANT_SHOW"); Timers(6)
    equal(table.concat(sold, ","), "103", "a marked sword sells, a locked grey doesn't")
    MerchantFrame.shown = false
    Fire("MERCHANT_CLOSED"); Timers()
    Marks.Set(102, "lock", nil); Marks.Set(103, "mark", nil)
end

-- Bank Buttons ---------------------------------------------------------------------------
do
    local Bank = Load("BankButtons")
    settings.bankButtons = true
    Bank:Initialize()
    slots = {}
    Put(0, 1, 101, 7); Put(0, 2, 102, 3); Put(0, 3, 103, 1); Put(0, 4, 104, 5)
    Put(6, 1, 102, 1)
    BankFrame.shown = true
    Marks.Set(101, "lock", nil); Marks.Set(103, "mark", "bank"); Marks.Set(104, "mark", "bank")
    Bank.Run("deposit"); Timers(12)
    equal(Count(0, 1) .. " " .. Count(0, 2) .. " " .. Count(0, 3) .. " " .. Count(0, 4), "101x7 - - 104x5",
        "Deposit: the marked sword, and the teeth the bank already has; never a quest item")
    equal(Count(6, 1) .. " " .. Count(6, 2), "102x4 103x1", "and they're in the bank")
    equal(Last(), "Put 2 stacks in the bank.", "it says how many")
    Bank.Run("deposit"); Timers(12)
    equal(Last():find("Nothing to put away") ~= nil, true, "nothing left to put away")
    -- Refill.
    Put(6, 3, 101, 20)
    Bank.Run("refill"); Timers(12)
    equal(Count(0, 1) .. " " .. Count(6, 3), "101x20 101x7", "Refill: the part stack filled, the rest left in the bank")
    equal(Last(), "Filled 1 stack from the bank.", "it says so")
    -- Withdraw by search.
    BankItemSearchBox.text, search = "sword", "sword"
    Bank.Run("withdraw"); Timers(12)
    equal(Count(0, 2) .. " " .. Count(6, 2), "103x1 -", "Withdraw: what the search finds")
    -- A locked one stays, even when searched for.
    Marks.Set(103, "lock", true)
    Bank.Run("deposit"); Timers(12)
    equal(Count(0, 2), "103x1", "a locked item is never put away")
    BankItemSearchBox.text, search = "", nil
    -- A fight stops it.
    Marks.Set(103, "lock", nil)
    Put(0, 3, 102, 5)
    combat = true
    Bank.Run("deposit")
    equal(Count(0, 2), "103x1", "nothing moves in a fight")
    combat = false
    Marks.Set(103, "mark", nil); Marks.Set(104, "mark", nil)
    BankFrame.shown = false
    Fire("BANKFRAME_CLOSED"); Timers(3)
end

-- Bank Viewer ----------------------------------------------------------------------------
do
    local Viewer = Load("BankViewer")
    Viewer:Initialize()
    Viewer.Toggle()
    equal(Last():find("is off") ~= nil, true, "off: the key says so")
    settings.bankViewer = true
    Viewer:Refresh()
    slots = {}
    Put(0, 1, 101, 7); Put(0, 2, 101, 3); Put(6, 1, 103, 1)
    BankFrame.shown = true
    Fire("BANKFRAME_OPENED"); Timers(2)
    local page = EraUIDB.bankBook[me]
    equal(#page.bags .. " " .. page.bags[1][2] .. " " .. page.bank[1][1], "1 10 103", "bags and bank kept, one item's stacks together")
    BankFrame.shown = false
    slots = {}
    Fire("BAG_UPDATE_DELAYED"); Timers(2)
    equal(#page.bags .. " " .. #page.bank, "0 1", "the bank stays as it was last seen")
    EraUIDB.bankBook["Other Alt"] = {class = "MAGE", bank = {{101, 40, "item:101"}}, bankAt = clock, bags = {{101, 2, "item:101"}}, bagsAt = clock}
    equal(Tip(101), "Other Alt = bank 40, bags 2", "an item's tooltip says who else has it")
    equal(Tip(103), "Your bank = 1", "and what's in your own bank")
    Viewer.Toggle()
    equal(EraUIBankViewer.shown, true, "the window opens")
    equal(#Viewer.Entries("wool"), 2, "searching looks through everyone")
    equal(#Viewer.Entries("xyz"), 0, "and finds nothing for nonsense")
    equal(#EraUIBankViewer.names.entries .. EraUIBankViewer.names.entries[1].name, "2" .. me, "both characters, you first")
    Viewer.Toggle()
    settings.bankViewer = false
    equal(Tip(101), "", "off: no lines")
end

-- Quest Item Tooltips ----------------------------------------------------------------------
do
    local title = {[11] = "Murloc Madness", [12] = "Wool for War", [13] = "Old Eyes"}
    local goals = {[11] = "Murloc Eye: 3/8", [12] = "10/10 Wool Cloth", [13] = "Murloc Eye: 0/4"}
    local log, done, asked = {11}, {[12] = true, [13] = true}, {}
    C_QuestLog = {
        GetNumQuestLogEntries = function() return #log end,
        GetInfo = function(i) return {questID = log[i], title = title[log[i]]} end,
        GetTitleForQuestID = function(id) if id == 13 and not asked[13] then return nil end return title[id] end,
        GetQuestObjectives = function(id) return {{text = goals[id], type = "item"}, {text = "Kill things: 1/2", type = "monster"}} end,
        IsQuestFlaggedCompleted = function(id) return done[id] == true end,
        GetAllCompletedQuestIDs = function() return {12, 13} end,
        RequestLoadQuestByID = function(id) asked[id] = true end,
    }
    local Quests = Load("QuestItemTips")
    equal(table.concat({Quests.Parse("Murloc Eye: 3/8")}, ","), "Murloc Eye,3,8", "one way the game writes it")
    equal(table.concat({Quests.Parse("10/10 Wool Cloth")}, ","), "Wool Cloth,10,10", "and the other")
    settings.questItemTips = true
    Quests:Initialize()
    Timers(6)
    equal(Tip(101), "", "a quest done before isn't read until the game has loaded it")
    Fire("QUEST_DATA_LOAD_RESULT", 13, true)
    Fire("QUEST_DATA_LOAD_RESULT", 12, true)
    equal(Tip(104), "Quest: Murloc Madness = 3/8 | Quest done: Old Eyes", "the quest in your log, then one done")
    equal(Tip(101), "Quest done: Wool for War", "cloth says it's done, not that you don't need it")
    equal(EraUIDB.questItems["Kill things"], nil, "kills are never items")
    log, done[11] = {}, true
    Fire("QUEST_TURNED_IN"); Timers(2)
    equal(Tip(104), "Quest done: Murloc Madness | Quest done: Old Eyes | You don't need this any more.", "all done: a quest item isn't needed")
    equal(Tip(105), "", "a potion has nothing to say")
    settings.questItemTips = false
end

-- Auction Prices ---------------------------------------------------------------------------
do
    local auctions = {{101, 20, 2000}, {101, 10, 800}, {103, 1, 0}, {105, 5, 500}}
    local asked = 0
    C_AuctionHouse = {
        ReplicateItems = function() asked = asked + 1 end,
        GetNumReplicateItems = function() return #auctions end,
        GetReplicateItemInfo = function(i)
            local a = auctions[i + 1]
            return "", 1, a[2], 1, true, 1, "", 1, 1, a[3], 0, nil, nil, nil, nil, 0, a[1], true
        end,
        GetBrowseResults = function() return {{itemKey = {itemID = 103}, totalQuantity = 1, minPrice = 7000}, {itemKey = {itemID = 102}, totalQuantity = 0, minPrice = 1}} end,
    }
    AuctionHouseFrame = New("Frame", "AuctionHouseFrame")
    settings.auctionPrices = true
    local Prices = Load("AuctionPrices")
    Prices:Initialize()
    equal(Tip(101), "", "no price yet: nothing shown")
    Fire("REPLICATE_ITEM_LIST_UPDATE")
    equal(Prices.Price(101), nil, "another addon's scan is left alone")
    local scan
    for _, f in ipairs(made) do if f.parent == AuctionHouseFrame and f.made == "Button" then scan = f end end
    equal(scan.text, "Scan Prices", "the button over the auction house")
    scan:Click()
    Fire("REPLICATE_ITEM_LIST_UPDATE"); Timers(2)
    equal(asked .. " " .. Prices.Price(101) .. " " .. Prices.Price(105), "1 80 100", "the cheapest for one of each")
    equal(Prices.Price(103), nil, "an auction with no buyout has no price")
    equal(scan.enabled, false, "one scan every 15 minutes")
    Fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
    equal(tostring((Prices.Price(103))) .. tostring((Prices.Price(102))), "7000nil", "browsing keeps prices too")
    Put(0, 1, 101, 7)
    equal(Tip(101, buttons[1]), "Auction = 80c | Auction, all 7 = 560c", "one, and the stack under the mouse")
    clock = clock + 3 * 86400
    equal(Tip(101), "Auction (3 days ago) = 80c", "an old price says so")
    settings.auctionPrices = false
end

-- Command Palette ------------------------------------------------------------------------
do
    local opened
    ToggleCharacter = function(tab) opened = tab end
    ToggleAllBags = function() opened = "bags" end
    ShowMacroFrame = function() opened = "macros" end
    AddonCompartmentFrame = {registeredAddons = {{text = "|cff00ff00Cool Thing|r", func = function() opened = "cool" end}}}
    local went
    E.modules.Settings = {frame = {checks = {flatBars = {labelText = "Flat Bars"}}, rowHome = {flatBars = {}}, JumpTo = function(_, key) went = key end},
        ShowSettings = function() end}
    settings.commandPalette = true
    local Palette = Load("CommandPalette")
    Palette:Initialize()
    EraUICommandPaletteBind:Click()
    local window = EraUICommandPalette
    equal(window.shown and window.box.focus, true, "the key opens it ready to type")
    window.box:SetText("rep")
    window.box:Fire("OnEnterPressed")
    equal(opened .. " " .. tostring(window.shown), "ReputationFrame false", "rep, Enter: Reputation, and it closes")
    equal(Palette.Find("")[1].name, "Reputation", "what you open most comes first")
    equal(Palette.Find("macro")[1].name, "Macros", "found by name")
    equal(Palette.Find("cool")[1].kind, "AddOn", "an addon's own menu, its colours out of the name")
    equal(#Palette.Find("collections"), 0, "a window this game hasn't got isn't offered")
    Palette.Find("flat")[1].run()
    equal(went, "flatBars", "an /era option, taken to its row")
    Palette.Toggle()
    combat, opened = true, nil
    window.box:SetText("char")
    window.box:Fire("OnEnterPressed")
    equal(tostring(opened) .. tostring(window.shown), "niltrue", "in a fight the game's windows wait")
    window.box:SetText("bags")
    window.box:Fire("OnEnterPressed")
    equal(opened, "bags", "your bags still open")
    combat = false
end

-- Macro List -------------------------------------------------------------------------------
do
    assert(loadfile("Modules/MacroListData.lua"))("EraUI", E)
    settings.macroList = true
    local List = Load("MacroList")
    List:Initialize()
    local total = 0
    for _, class in ipairs({"DRUID", "HUNTER", "MAGE", "PALADIN", "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR"}) do
        local macros = List.Macros(class)
        total = total + #macros
        for _, macro in ipairs(macros) do
            assert(macro.name and macro.about and macro.needs and #macro.code > 0 and #macro.code <= 255, class .. ": " .. tostring(macro.name))
            local short = List.ShortName(macro.name)
            assert(#short > 0 and #short <= 16 and not short:find("%s$"), class .. ": " .. short)
        end
    end
    equal(total, 727, "every macro reads back whole")
    equal(List.ShortName("Mouseover Cure Poison or Abolish Poison"), "Mouseover Cure", "a long name cut at a word")
    local made1, got
    GetNumMacros = function() return 0, 18 end
    Constants = {MacroConsts = {MAX_CHARACTER_MACROS = 18, MAX_ACCOUNT_MACROS = 120}}
    CreateMacro = function(name, icon, body, own) made1 = {name, icon, body, own}; return 7 end
    PickupMacro = function(index) got = index end
    List.Toggle()
    equal(EraUIMacroList.shown, true, "it opens")
    equal(EraUIMacroList.credit.text:find("Classic WoW Forever", 1, true) ~= nil
        and EraUIMacroList.credit.text:find("CC BY 4.0", 1, true) ~= nil, true, "with the credit its licence asks for")
    EraUIMacroList.page.make:Click()
    equal(got .. tostring(made1[4]) .. made1[2], "7false134400", "Make Macro: shared when yours are full, on your cursor, with the spell's own icon")
    equal(made1[1], List.ShortName(List.Macros("ROGUE")[1].name), "the name box starts with the macro's short name")
    EraUIMacroList.page.title:SetText("  My Opener  ")
    EraUIMacroList.page.make:Click()
    equal(made1[1], "My Opener", "a typed name is used, trimmed")
    EraUIMacroList.page.title:SetText("")
    EraUIMacroList.page.make:Click()
    equal(made1[1], List.ShortName(List.Macros("ROGUE")[1].name), "an empty name falls back to the short one")
    equal(List.NameFor({name = "x"}, "abcdefghijklmnopqrstu"), "abcdefghijklmnop", "never over 16 letters")
    combat = true
    equal((List.Make(List.Macros("ROGUE")[1])), nil, "never in a fight")
    combat = false
end

-- Fishing Keys -------------------------------------------------------------------------------
do
    local cvars = {SoftTargetInteract = "1", SoftTargetInteractArc = "0", SoftTargetInteractRange = "10"}
    C_CVar = {GetCVar = function(name) return cvars[name] end, SetCVar = function(name, value) cvars[name] = value end}
    C_Spell = {GetSpellName = function(id) return (id == 7620 or id == 7731) and "Fishing" or "Fireball" end}
    UnitChannelInfo = function() return nil end
    RegisterStateDriver, UnregisterStateDriver = function() end, function() end
    local Fishing = Load("EasyFishing")
    Fishing:Initialize()
    equal(EraUIFishingKey:GetAttribute("type"), nil, "off: the key does nothing")
    settings.fishingKey = true
    Fishing:Refresh()
    equal(EraUIFishingKey:GetAttribute("spell"), "Fishing", "on: the key casts Fishing")
    Fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, 133)
    equal(cvars.SoftTargetInteract, "1", "another channel changes nothing")
    Fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, 7731)
    equal(cvars.SoftTargetInteract, "3", "fishing: your Interact key can reach the bobber")
    Fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, 7731)
    equal(cvars.SoftTargetInteract .. cvars.SoftTargetInteractRange .. tostring(EraUIDB.fishingSoftTarget), "110nil", "and your own settings come back")
    settings.fishingKey = false
    Fishing:Refresh()
    equal(EraUIFishingKey:GetAttribute("type"), nil, "off again: nothing")
end

print("Batches two to four passed: " .. checks .. " checks.")
