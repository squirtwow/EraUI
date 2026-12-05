-- Ammo Restock (/era > Bags & Vendors > Vendors; Modules/AmmoRestock.lua) on
-- a small mock of the game: off by default; on, at a vendor selling what your
-- ranged weapon fires, a panel shows what you carry against Ammo to Carry and
-- Buy tops it up with the best usable kind, in the vendor's stacks, cut to
-- your bags and gold. All arrows (or all shot) count together. Buy When the
-- Vendor Opens buys without the click. Run from the addon folder.
local checks = 0
local function equal(got, want, label)
    checks = checks + 1
    assert(got == want, label .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

local frames = {}
local Proto = {}
local function New(kind, name)
    local f = setmetatable({kind = kind, shown = true, enabled = true, scripts = {}, events = {}}, {__index = function(_, k)
        if Proto[k] then return Proto[k] end
        if type(k) == "string" and k:match("^[A-Z]") then return function() end end
    end})
    frames[#frames + 1] = f
    if name then _G[name] = f end
    return f
end
function Proto:Show() self.shown = true end
function Proto:Hide() self.shown = false end
function Proto:IsShown() return self.shown end
function Proto:SetScript(k, fn) self.scripts[k] = fn end
function Proto:RegisterEvent(e) self.events[e] = true end
function Proto:CreateFontString() return New("FontString") end
function Proto:CreateTexture() return New("Texture") end
function Proto:SetText(t) self.text = t end
function Proto:SetEnabled(v) self.enabled = v and true or false end
function Proto:IsEnabled() return self.enabled end

_G.CreateFrame = function(kind, name) return New(kind, name) end
_G.UIParent = New("Frame")
_G.MerchantFrame = New("Frame")
_G.GameFontHighlight = {GetFont = function() return "font" end}
local timers = {}
_G.C_Timer = {After = function(_, fn) timers[#timers + 1] = fn end}
local function RunTimers()
    for _ = 1, 50 do
        local run = timers; timers = {}
        if #run == 0 then return end
        for _, fn in ipairs(run) do fn() end
    end
end
_G.InCombatLockdown = function() return false end
_G.IsShiftKeyDown = function() return false end
_G.GetTime = function() return 0 end
_G.NUM_BAG_SLOTS = 0
_G.bit = {band = function(a, b) return (a % (2 * b) >= b) and b or 0 end}
local level, money, ranged = 40, 1000000, nil
_G.UnitLevel = function() return level end
_G.GetMoney = function() return money end
_G.GetInventoryItemID = function(_, slot) return slot == 18 and ranged or nil end
_G.C_CurrencyInfo = nil

-- Items: id -> class, subclass, item level, required level, max stack.
local GUN, BOW, WAND = 100, 101, 102
local HEAVY, SOLID, SLUG, SHARP, JAGGED = 2519, 10512, 11284, 2515, 3030
local items = {
    [GUN] = {2, 3}, [BOW] = {2, 2}, [WAND] = {2, 19},
    [HEAVY] = {6, 3, 15, 5}, [SOLID] = {6, 3, 30, 25}, [SLUG] = {6, 3, 40, 40},
    [SHARP] = {6, 2, 15, 5}, [JAGGED] = {6, 2, 30, 25},
}
_G.C_Item = {
    GetItemInfoInstant = function(id) local i = items[id]; if i then return id, nil, nil, nil, nil, i[1], i[2] end end,
    GetItemInfo = function(id) local i = items[id]; if i then return "item" .. id, nil, nil, i[3], i[4], nil, nil, 200 end end,
}

-- Bags: one bag of 8 slots.
local SLOTS = 8
local bag = {}
_G.C_Container = {
    GetContainerNumSlots = function(b) return b == 0 and SLOTS or 0 end,
    GetContainerNumFreeSlots = function(b)
        local n = 0
        for s = 1, SLOTS do if not bag[s] then n = n + 1 end end
        return b == 0 and n or 0, 0
    end,
    GetContainerItemInfo = function(b, s) return b == 0 and bag[s] or nil end,
}
local function Add(id, count)
    for s = 1, SLOTS do
        local slot = bag[s]
        if slot and slot.itemID == id and slot.stackCount < 200 then
            local take = math.min(count, 200 - slot.stackCount)
            slot.stackCount = slot.stackCount + take; count = count - take
        end
    end
    for s = 1, SLOTS do
        if count <= 0 then return end
        if not bag[s] then bag[s] = {itemID = id, stackCount = math.min(count, 200)}; count = count - 200 end
    end
    assert(count <= 0, "bags overflowed")
end

-- The vendor: index -> {id, price per 200, usable}.
local vendor, bought = {}, {}
_G.GetMerchantNumItems = function() return #vendor end
_G.GetMerchantItemLink = function(i) return vendor[i] and ("item:" .. vendor[i][1]) end
_G.GetMerchantItemMaxStack = function() return 200 end
_G.C_MerchantFrame = {GetItemInfo = function(i)
    local v = vendor[i]
    return {name = "Ammo" .. v[1], price = v[2], stackCount = 200, numAvailable = -1, isUsable = v[3] ~= false, hasExtendedCost = false}
end}
_G.BuyMerchantItem = function(i, amount)
    bought[#bought + 1] = amount
    money = money - amount / 200 * vendor[i][2]
    Add(vendor[i][1], amount)
end

local function Fire(event)
    for _, f in ipairs(frames) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event) end
    end
end
local settings
local function Load()
    frames, timers, bag, bought = {}, {}, {}, {}
    _G.MerchantFrame = New("Frame"); _G.EraUIAmmoRestock = nil
    settings = {enabled = true, ammoRestock = false, ammoRestockTarget = 1200, ammoRestockAuto = false}
    local E = {modules = {}}
    function E:RegisterModule(name, module) self.modules[name] = module end
    function E:GetSetting(key) return settings[key] end
    assert(loadfile("Modules/AmmoRestock.lua"))("EraUI", E)
    local m = E.modules.AmmoRestock
    m:Initialize()
    return m
end
local function Open() _G.MerchantFrame.shown = true; Fire("MERCHANT_SHOW"); RunTimers() end
local function Panel() return _G.EraUIAmmoRestock end

-- Off by default: no panel at an ammo vendor.
local m = Load()
ranged = GUN
vendor = {{HEAVY, 100}, {SOLID, 400}, {SLUG, 1000, false}, {SHARP, 100}}
Add(HEAVY, 600)
Open()
equal(Panel(), nil, "off: no panel")

-- On with a gun: shot only, the best usable kind (Solid Shot: Accurate Slugs
-- is red), and Heavy Shot counts towards 1200, so 600 to buy.
settings.ammoRestock = true
m:Refresh()
equal(Panel() and Panel().shown, true, "on: the panel shows")
local plan = m:Plan()
equal(plan.item.id, SOLID, "best usable shot")
equal(plan.carried, 600, "all shot counted")
equal(plan.units, 600, "buys the rest to 1200")
equal(plan.cost, 1200, "costs three stacks")
equal(Panel().buy:IsEnabled(), true, "Buy is clickable")

-- Buy: three stacks of 200, then 1200 carried and nothing left to buy.
m:Buy(false); RunTimers()
equal(table.concat(bought, ","), "200,200,200", "bought in stacks of 200")
equal(m:Carried(3), 1200, "1200 shot carried")
equal(m:Plan().units, 0, "nothing more to buy")
equal(m:Plan().why, "full", "says you have enough")
equal(Panel().buy:IsEnabled(), false, "Buy greyed when full")

-- A bow: arrows instead, bullets not counted.
m = Load(); settings.ammoRestock = true; ranged = BOW
vendor = {{HEAVY, 100}, {SHARP, 100}, {JAGGED, 400}}
Add(HEAVY, 1000); Add(SHARP, 200)
Open()
plan = m:Plan()
equal(plan.item.id, JAGGED, "best arrows for a bow")
equal(plan.carried, 200, "only arrows counted")
equal(plan.units, 400, "cut to the bags' room (2 free slots)")
equal(plan.short, "bags", "says the bags fill")

-- Below its level: the lower kind.
m = Load(); settings.ammoRestock = true; ranged = GUN; level = 20
vendor = {{HEAVY, 100}, {SOLID, 400}}
Open()
equal(m:Plan().item.id, HEAVY, "Solid Shot needs 25: Heavy Shot at 20")
level = 40

-- Gold: only what you can afford.
m = Load(); settings.ammoRestock = true; money = 500
vendor = {{SOLID, 400}}
Open()
plan = m:Plan()
equal(plan.units, 200, "one stack affordable")
equal(plan.short, "gold", "says all you can afford")
money = 0
equal(m:Plan().why, "gold", "no gold: nothing to buy")
money = 1000000

-- A wand, or a vendor without your ammo: no panel.
m = Load(); settings.ammoRestock = true; ranged = WAND
vendor = {{SOLID, 400}}
Open()
equal(Panel(), nil, "a wand: no panel")
ranged = GUN; vendor = {{SHARP, 100}}
m:Refresh()
equal(Panel(), nil, "a vendor with only arrows: no panel for a gun")

-- Buy When the Vendor Opens: buys with no click; closing hides the panel.
m = Load(); settings.ammoRestock = true; settings.ammoRestockAuto = true; ranged = GUN
vendor = {{SOLID, 400}}
settings.ammoRestockTarget = 550
Add(SOLID, 400)
Open()
equal(m:Carried(3), 600, "auto-bought past 550")
equal(table.concat(bought, ","), "200", "one stack, rounded to the vendor's stack")
_G.MerchantFrame.shown = false; Fire("MERCHANT_CLOSED")
equal(Panel().shown, false, "closing the vendor hides it")

print("TestAmmoRestock: " .. checks .. " checks passed")
