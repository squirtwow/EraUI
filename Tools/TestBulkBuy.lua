-- Bulk buying at a vendor (Modules/MerchantExtras.lua) on a client with only
-- C_MerchantFrame.GetItemInfo, as Forever and retail are: its box opens.
local EraUI = { modules = {}, GetSetting = function() return false end }
function EraUI:RegisterModule(name, module) self.modules[name] = module end
assert(loadfile("Modules/MerchantExtras.lua"))("EraUI", EraUI)
local prices = EraUI.modules.MerchantExtras.Prices
local checks = 0
local function Equal(got, want, what) checks = checks + 1; assert(got == want, what .. ": wanted " .. tostring(want) .. ", got " .. tostring(got)) end
_G.GetMerchantItemMaxStack = function() return 20 end
_G.GetMerchantItemInfo = nil
_G.C_MerchantFrame = { GetItemInfo = function(i)
    if i == 1 then return { name = "Ice Cold Milk", price = 500, stackCount = 5, hasExtendedCost = false } end
    if i == 2 then return { name = "Badge gear", price = 0, stackCount = 1, hasExtendedCost = true } end
end }
local each, most, name = prices(1)
Equal(each, 100, "what one costs"); Equal(most, 20, "the most per purchase"); Equal(name, "Ice Cold Milk", "its name")
Equal(prices(2), nil, "not one bought with badges"); Equal(prices(3), nil, "nothing there")
_G.C_MerchantFrame = nil
_G.GetMerchantItemInfo = function() return "Old milk", 1, 100, 1, -1, true, false end
each, most, name = prices(1)
Equal(each, 100, "an old client"); Equal(name, "Old milk", "its name there")

-- Saved amounts and Restock Saved Items: a vendor of water (5 for 25c), bread
-- (singles, 2 left), arrows and milk not saved.
do
    local on = { enabled = true, bulkBuy = true, bulkRestock = true }
    EraUI.GetSetting = function(_, key) return on[key] end
    local said; EraUI.Status = function(_, text) said = text end
    _G.GetMerchantItemInfo = nil
    _G.EraUIDB = {}
    local goods = {
        { id = 159, name = "Water", price = 25, stackCount = 5, numAvailable = -1 },
        { id = 4540, name = "Bread", price = 10, stackCount = 1, numAvailable = 2 },
        { id = 2512, name = "Arrows", price = 10, stackCount = 200, numAvailable = -1, class = 6 },
        { id = 1179, name = "Milk", price = 125, stackCount = 5, numAvailable = -1 },
    }
    local have, money, slots, fight, shift = { [159] = 15, [4540] = 0, [2512] = 0 }, 100000, 10, false, false
    local timers, bought = {}, {}
    _G.C_MerchantFrame = { GetItemInfo = function(i) return goods[i] end }
    _G.GetMerchantNumItems = function() return #goods end
    _G.GetMerchantItemLink = function(i) return goods[i] and "|Hitem:" .. goods[i].id .. "::|h" end
    _G.GetMoney = function() return money end
    _G.UnitGUID = function() return "Player-1" end
    _G.InCombatLockdown = function() return fight end
    _G.IsShiftKeyDown = function() return shift end
    _G.C_Container = { GetContainerNumFreeSlots = function(bag) if bag == 0 then return slots, 0 elseif bag == 1 then return 16, 1 end return 0, 0 end }
    _G.C_Item = {
        GetItemCount = function(id) return have[id] or 0 end,
        GetItemMaxStackSizeByID = function(id) return id == 2512 and 200 or 20 end,
        GetItemInfoInstant = function(id) for _, g in ipairs(goods) do if g.id == id then return id, "", "", "", 1, g.class or 0, 0 end end end,
    }
    _G.C_Timer = { After = function(_, run) timers[#timers + 1] = run end }
    _G.BuyMerchantItem = function(i, n) bought[#bought + 1] = goods[i].name .. " " .. n end
    local shop = { shown = true }
    function shop:IsShown() return self.shown end
    function shop:GetWidth() return 336 end
    function shop:SetWidth() end
    _G.MerchantFrame = shop
    local event
    _G.CreateFrame = function() return { RegisterEvent = function() end, SetScript = function(_, _, run) event = run end } end
    local M = EraUI.modules.MerchantExtras
    M:Initialize()
    local function Visit()
        timers, bought, said = {}, {}, nil
        event(nil, "MERCHANT_SHOW")
        local i = 1
        while timers[i] do timers[i](); i = i + 1 end
        return table.concat(bought, ", ")
    end
    Equal(Visit(), "", "nothing saved: nothing bought")
    EraUIDB.bulkSaved = { ["Player-1"] = { [159] = 42, [4540] = 5, [2512] = 200 }, ["Player-2"] = { [1179] = 20 } }
    Equal(Visit(), "Water 20, Water 10, Bread 2, Arrows 200", "up to 42 in fives, the two bread left, arrows; another character's milk isn't")
    Equal(said, "Restocking: 30 Water, 2 Bread, 200 Arrows.", "and says so")
    on.ammoRestock, on.ammoRestockAuto = true, true
    Equal(Visit(), "Water 20, Water 10, Bread 2", "arrows left to Ammo Restock while it buys them")
    have[159] = 42
    Equal(Visit(), "Bread 2", "enough water: none")
    have[159], slots = 15, 0
    Equal(Visit(), "Water 5", "full bags: only what fits on the stack you have")
    slots, money = 10, 60
    Equal(Visit(), "Water 10, Bread 1", "never past your gold")
    money, shift = 100000, true
    Equal(Visit(), "", "Shift held: skipped")
    shift, fight = false, true
    Equal(Visit(), "", "not in a fight")
    fight, on.bulkRestock = false, false
    Equal(Visit(), "", "off: nothing")
    on.bulkRestock = true
    timers, bought = {}, {}
    event(nil, "MERCHANT_SHOW"); timers[1](); event(nil, "MERCHANT_CLOSED")
    for i = 2, #timers do timers[i]() end
    Equal(#bought, 0, "the vendor shut: the rest is dropped")
    timers, bought = {}, {}
    M.Buy(1, 7); for _, run in ipairs(timers) do run() end
    Equal(table.concat(bought, ", "), "Water 10", "7 typed of a water sold by 5: 10")
end
print("Bulk buy checks passed: " .. checks .. " assertions.")
