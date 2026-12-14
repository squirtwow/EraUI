local _, EraUI = ...
-- Cheapest Items (/era > Bags & Vendors > Bags & Loot): with four or fewer
-- free bag slots, or any time you hold Alt, the three stacks worth the least
-- to a vendor get a red edge and a 1, 2 or 3 in your bags, so you know what to
-- drop first. Nothing is ever sold or deleted. Left out: rare and better
-- items, quest items, keys, reagents, ammunition, bags, profession tools,
-- fishing poles and anything a vendor won't buy.
--
-- Drawn on mouse-free frames of ours over the bag buttons, found through Bag
-- Item Levels (Modules/BagItemLevels.lua), so bag addons it knows work too.
local Module = {}
EraUI:RegisterModule("CheapestItems", Module)

local HOW_MANY, FREE = 3, 4
local RED = {1, .3, .2}
-- Mining Pick, Blacksmith Hammer, Skinning Knife, Arclight Spanner, Thieves'
-- Tools, the enchanting rods, Gyromatic Micro-Adjustor, Philosopher's Stone,
-- the shaman's totems.
local TOOLS = {}
for _, id in ipairs({2901, 5956, 7005, 6219, 5060, 6218, 6339, 11130, 11145, 16207, 10498, 9149, 5175, 5176, 5177, 5178}) do TOOLS[id] = true end
-- Item classes by number: container, weapon, reagent, projectile, quiver, quest, key.
local SKIP = {[1] = true, [5] = true, [6] = true, [11] = true, [12] = true, [13] = true}
local WEAPON, POLE = 2, 20

local marks = setmetatable({}, {__mode = "k"}) -- bag button -> our frame
local events, queued, hooked

local function Active()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("cheapestItems") == true
end

local function Number(value)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == "number" then return value end
end

-- What the stack in a slot is worth, or nil when it shouldn't be dropped.
local function Worth(bag, slot)
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if type(info) ~= "table" then return end
    local id, quality, count = Number(info.itemID), Number(info.quality), Number(info.stackCount)
    if not (id and quality and count) or quality > 2 or info.hasNoValue == true or TOOLS[id] then return end
    local marks = EraUI.modules.ItemMarks -- never one you locked
    if marks and marks.Locked(id) then return end
    local quest = C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(bag, slot)
    if type(quest) == "table" and (quest.isQuestItem or quest.questID) then return end
    local _, _, _, _, _, class, sub = C_Item.GetItemInfoInstant(id)
    if SKIP[class] or class == WEAPON and sub == POLE then return end
    local price = Number((select(11, C_Item.GetItemInfo(info.hyperlink or id))))
    if price and price > 0 then return price * count end
end

-- "bag:slot" -> 1, 2 or 3; and how many ordinary slots are free.
function Module.Cheapest()
    local list, free = {}, 0
    for bag = 0, NUM_BAG_SLOTS or 4 do
        local open, family = C_Container.GetContainerNumFreeSlots(bag)
        if Number(family) == 0 then free = free + (Number(open) or 0) end
        for slot = 1, Number(C_Container.GetContainerNumSlots(bag)) or 0 do
            local worth = Worth(bag, slot)
            if worth then list[#list + 1] = {key = bag .. ":" .. slot, worth = worth} end
        end
    end
    table.sort(list, function(a, b)
        if a.worth ~= b.worth then return a.worth < b.worth end
        return a.key < b.key
    end)
    local ranks = {}
    for i = 1, math.min(HOW_MANY, #list) do ranks[list[i].key] = i end
    return ranks, free
end

local function Mark(button)
    local mark = marks[button]
    if mark then return mark end
    if InCombatLockdown() and button:IsProtected() then return end
    mark = CreateFrame("Frame", nil, button, "BackdropTemplate")
    mark:SetAllPoints(button)
    mark:EnableMouse(false)
    mark:SetFrameLevel((Number(button:GetFrameLevel()) or 0) + 4)
    mark:SetBackdrop({edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 2})
    mark:SetBackdropBorderColor(RED[1], RED[2], RED[3], 1)
    mark.rank = mark:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    mark.rank:SetPoint("BOTTOMLEFT", 4, 3)
    mark.rank:SetTextColor(RED[1], RED[2], RED[3])
    marks[button] = mark
    return mark
end

local function Paint()
    for _, mark in pairs(marks) do mark:Hide() end
    if not Active() then return end
    local ranks, free = Module.Cheapest()
    if free > FREE and not IsAltKeyDown() then return end
    local bags = EraUI.modules.BagItemLevels
    if not (bags and bags.EachButton) then return end
    bags.EachButton(function(button, bag, slot)
        local rank = ranks[bag .. ":" .. slot]
        local mark = rank and Mark(button)
        if not mark then return end
        mark.rank:SetText(rank)
        mark:Show()
    end)
end

local function Queue()
    if queued or not Active() then return end
    queued = true
    C_Timer.After(0, function() queued = false; Paint() end)
end

function Module:Refresh()
    if Active() then
        local bags = EraUI.modules.BagItemLevels
        if bags and bags.Watch and not hooked then
            hooked = true
            bags.Watch(Queue)
        end
        if not events then
            events = CreateFrame("Frame")
            events:SetScript("OnEvent", Queue)
        end
        for _, event in ipairs({"BAG_UPDATE_DELAYED", "ITEM_LOCK_CHANGED", "GET_ITEM_INFO_RECEIVED", "MODIFIER_STATE_CHANGED",
            "PLAYER_REGEN_ENABLED"}) do events:RegisterEvent(event) end
    elseif events then
        events:UnregisterAllEvents()
    end
    Paint()
end

function Module:Initialize()
    if Active() then self:Refresh() end
end
