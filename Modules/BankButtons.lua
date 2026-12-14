local _, EraUI = ...
-- Bank Buttons (/era > Bags & Vendors > Bank & Marks): three buttons over the bank.
--   Deposit   puts away what you marked For the bank (Item Marks) and more of
--             what the bank already holds
--   Withdraw  takes out what you marked For the auction house
--   Refill    fills up the part stacks in your bags from the bank
-- With something typed in the bank's or the bags' search box, Deposit and
-- Withdraw move exactly what it finds instead. Locked and quest items are
-- never deposited. One stack moves at a time, each looked at again just before;
-- closing the bank, a fight or picking something up yourself stops it.
local Module = {}
EraUI:RegisterModule("BankButtons", Module)

local Kit = EraUI.WindowKit
local Number = Kit.Number
local STEP = .15
local bar, events
local run = 0 -- the pass going on now; a new one or a stop moves it on
local job

local function Active()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("bankButtons") == true
end

local function BankOpen()
    return BankFrame ~= nil and BankFrame:IsShown() and true or false
end

local function BankType()
    if type(BankFrame.GetActiveBankType) == "function" then
        local fine, kind = pcall(BankFrame.GetActiveBankType, BankFrame)
        if fine and Number(kind) then return kind end
    end
    return Enum and Enum.BankType and Enum.BankType.Character or 0
end

-- The bags behind the bank showing.
function Module.Tabs(kind)
    local fine, ids = pcall(C_Bank.FetchPurchasedBankTabIDs, kind)
    local list = {}
    for _, id in ipairs(fine and type(ids) == "table" and ids or {}) do
        if Number(id) then list[#list + 1] = id end
    end
    return list
end

local function Info(bag, slot)
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if type(info) ~= "table" or not Number(info.itemID) then return end
    return info
end

-- fn(bag, slot, info) over every item; a true answer stops and is handed back.
local function Each(bags, fn)
    for _, bag in ipairs(bags) do
        for slot = 1, Number(C_Container.GetContainerNumSlots(bag)) or 0 do
            local info = Info(bag, slot)
            if info then
                local answer = fn(bag, slot, info)
                if answer then return answer end
            end
        end
    end
end

local function Bags()
    local list = {}
    for bag = 0, NUM_BAG_SLOTS or 4 do list[#list + 1] = bag end
    return list
end

local function Free(bags)
    local free = 0
    for _, bag in ipairs(bags) do
        local open, family = C_Container.GetContainerNumFreeSlots(bag)
        if (Number(family) or 0) == 0 then free = free + (Number(open) or 0) end
    end
    return free
end

-- Something is typed in a search box: its matches are what's meant.
function Module.Searching()
    for _, name in ipairs({"BankItemSearchBox", "BagItemSearchBox"}) do
        local box = _G[name]
        if box and box:IsVisible() and (box:GetText() or ""):find("%S") then return true end
    end
    return false
end

local function IsQuest(bag, slot)
    local quest = C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(bag, slot)
    return type(quest) == "table" and (quest.isQuestItem or quest.questID) and true or false
end

-- The next move of a pass: fn() that makes it and the slot it's for, or nil.
local NEXT = {}

function NEXT.deposit(pass)
    local marks = EraUI.modules.ItemMarks
    return Each(Bags(), function(bag, slot, info)
        local key, id = bag .. ":" .. slot, info.itemID
        if pass.tried[key] or info.isLocked or marks and marks.Locked(id) then return end
        local wanted
        if pass.searching then wanted = not info.isFiltered
        else wanted = marks and marks.Is(id, "bank") or pass.held[id] end
        if not wanted or IsQuest(bag, slot) then return end
        return {key = key, bag = bag, slot = slot, id = id, count = info.stackCount, go = function()
            C_Container.UseContainerItem(bag, slot, nil, pass.kind)
        end}
    end)
end

function NEXT.withdraw(pass)
    local marks = EraUI.modules.ItemMarks
    return Each(pass.tabs, function(bag, slot, info)
        local key, id = bag .. ":" .. slot, info.itemID
        if pass.tried[key] or info.isLocked then return end
        local wanted
        if pass.searching then wanted = not info.isFiltered else wanted = marks and marks.Is(id, "auction") end
        if not wanted then return end
        return {key = key, bag = bag, slot = slot, id = id, count = info.stackCount, go = function()
            C_Container.UseContainerItem(bag, slot, nil, pass.kind)
        end}
    end)
end

-- A part stack in your bags, and the bank's stack it's filled from.
function NEXT.refill(pass)
    return Each(Bags(), function(bag, slot, info)
        local id, have = info.itemID, Number(info.stackCount) or 1
        local key = bag .. ":" .. slot
        if info.isLocked or (pass.tried[key] or 0) >= 4 then return end
        local most = Number((select(8, C_Item.GetItemInfo(id)))) or 1
        local need = most - have
        if most < 2 or need < 1 then return end
        return Each(pass.tabs, function(tab, from, stock)
            if stock.itemID ~= id or stock.isLocked then return end
            local there = Number(stock.stackCount) or 1
            return {key = key, again = true, bag = tab, slot = from, id = id, count = there, go = function()
                if there > need then
                    C_Container.SplitContainerItem(tab, from, need)
                else
                    C_Container.PickupContainerItem(tab, from)
                end
                if CursorHasItem() then C_Container.PickupContainerItem(bag, slot) end
            end}
        end)
    end)
end

local DONE = {deposit = "Put %d stack%s in the bank.", withdraw = "Took %d stack%s out of the bank.",
    refill = "Filled %d stack%s from the bank."}
local NONE = {
    deposit = "Nothing to put away. Mark items For the bank (Alt and right-click), or type in the search box.",
    withdraw = "Nothing to take out. Mark items For the auction house (Alt and right-click), or type in the search box.",
    refill = "No part stacks in your bags that the bank has more of."}

local function Stop(why)
    if not job then return end
    local pass = job
    job, run = nil, run + 1
    local moved = 0
    for _, step in ipairs(pass.steps) do
        local now = Info(step.bag, step.slot)
        if not now or now.itemID ~= step.id or now.stackCount ~= step.count then moved = moved + 1 end
    end
    if pass.name == "refill" then
        local filled = {}
        moved = 0
        for _, step in ipairs(pass.steps) do
            if not filled[step.key] then filled[step.key] = true; moved = moved + 1 end
        end
    end
    if moved > 0 then EraUI:Print(DONE[pass.name]:format(moved, moved == 1 and "" or "s"))
    elseif not why then EraUI:Print(NONE[pass.name]) end
    if why then EraUI:Print(why) end
end

local function Step(mine)
    if mine ~= run or not job then return end
    if not BankOpen() then return Stop() end
    if InCombatLockdown() then return Stop("Stopped: you're in a fight.") end
    if CursorHasItem() then return Stop("Stopped: you're holding something.") end
    local pass = job
    local step = NEXT[pass.name](pass)
    if not step then
        -- Slots the game still holds from the last moves: one more look.
        if pass.looks < 6 and #pass.steps > 0 then
            pass.looks = pass.looks + 1
            return C_Timer.After(STEP * 2, function() Step(mine) end)
        end
        return Stop()
    end
    if pass.name ~= "refill" and pass.freeFrom and Free(pass.freeFrom) == 0 and not pass.full then
        pass.full = true -- said once; part stacks can still take some
        EraUI:Print(pass.name == "deposit" and "The bank is full: only part stacks can take more." or "Your bags are full.")
        if pass.name == "withdraw" then return Stop("Stopped.") end
    end
    pass.looks = 0
    if step.again then pass.tried[step.key] = (pass.tried[step.key] or 0) + 1 else pass.tried[step.key] = true end
    pass.steps[#pass.steps + 1] = step
    step.go()
    C_Timer.After(STEP, function() Step(mine) end)
end

function Module.Run(name)
    if not Active() or not BankOpen() or InCombatLockdown() then return end
    if job then return Stop("Stopped.") end
    if CursorHasItem() then return EraUI:Print("Put down what you're holding first.") end
    run = run + 1
    local kind = BankType()
    local tabs = Module.Tabs(kind)
    job = {name = name, kind = kind, tabs = tabs, tried = {}, steps = {}, looks = 0, held = {}, searching = Module.Searching(),
        freeFrom = name == "deposit" and tabs or Bags()}
    if name == "deposit" then Each(tabs, function(_, _, info) job.held[info.itemID] = true end) end
    Step(run)
end

local BUTTONS = {
    {"deposit", "Deposit", "Puts away what you marked For the bank, and more of what the bank already has.\nWith something typed in a search box: exactly what it finds."},
    {"withdraw", "Withdraw", "Takes out what you marked For the auction house.\nWith something typed in a search box: exactly what it finds."},
    {"refill", "Refill", "Fills up the part stacks in your bags from the bank."},
}

local function Build()
    bar = CreateFrame("Frame", nil, BankFrame)
    bar:SetSize(258, 24)
    bar:SetPoint("BOTTOMLEFT", BankFrame, "TOPLEFT", 60, 2)
    bar.buttons = {}
    for i, part in ipairs(BUTTONS) do
        local button = Kit.Button(bar, part[2], 82, function() Module.Run(part[1]) end)
        button:SetPoint("LEFT", (i - 1) * 86, 0)
        button:SetScript("OnEnter", function(self)
            local rows = {{part[2], 1, 1, 1}}
            for line in part[3]:gmatch("[^\n]+") do rows[#rows + 1] = {line, 1, .82, 0, 240} end
            Kit.Tip(self, "TOP", rows)
        end)
        button:SetScript("OnLeave", Kit.Untip)
        bar.buttons[part[1]] = button
    end
end

function Module:Refresh()
    if Active() then
        if not events then
            events = CreateFrame("Frame")
            events:SetScript("OnEvent", function(_, event)
                if event == "BANKFRAME_CLOSED" then return Stop() end
                Module:Refresh()
            end)
        end
        events:RegisterEvent("BANKFRAME_OPENED")
        events:RegisterEvent("BANKFRAME_CLOSED")
        if BankFrame and not bar then Build() end
    elseif events then
        events:UnregisterAllEvents()
        Stop()
    end
    if bar then bar:SetShown(Active()) end
end

function Module:Initialize()
    if Active() then self:Refresh() end
end
