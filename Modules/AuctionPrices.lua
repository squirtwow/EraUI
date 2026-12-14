local _, EraUI = ...
-- Auction Prices (/era > Windows & Tooltips): what an item goes for at
-- the auction house, on its tooltip: the cheapest buyout for one, what the
-- stack under your mouse comes to, and when that was seen.
--
-- The prices are EraUI's own: Scan Prices over the auction house window asks
-- the game for every auction at once (it allows that once every 15 minutes),
-- and anything you browse or search there is kept as you go. Each side and
-- realm keeps its own (EraUIDB.auctionPrices[place] = {price = {[item ID] =
-- copper}, day = {[item ID] = day number}, scanned = time}).
local Module = {}
EraUI:RegisterModule("AuctionPrices", Module)

local Kit = EraUI.WindowKit
local Number = Kit.Number
local EACH = 400 -- auctions read a frame
local WAIT = 15 * 60
local button, events, reading, tipped, asked

local function Active()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("auctionPrices") == true
end

local function Today() return math.floor(time() / 86400) end

local function Place()
    local side = UnitFactionGroup("player")
    local realm = GetRealmName and GetRealmName() or ""
    return tostring(realm) .. " " .. tostring(side)
end

local function Store()
    EraUIDB = EraUIDB or {}
    if type(EraUIDB.auctionPrices) ~= "table" then EraUIDB.auctionPrices = {} end
    local all, place = EraUIDB.auctionPrices, Place()
    if type(all[place]) ~= "table" then all[place] = {} end
    local kept = all[place]
    kept.price = type(kept.price) == "table" and kept.price or {}
    kept.day = type(kept.day) == "table" and kept.day or {}
    return kept
end

local function Keep(id, price)
    id, price = Number(id), Number(price)
    if not (id and price) or price <= 0 then return end
    local kept = Store()
    kept.price[id], kept.day[id] = math.floor(price), Today()
end

-- copper for one, days since it was seen; or nil.
function Module.Price(id)
    local all = type(EraUIDB) == "table" and EraUIDB.auctionPrices
    local kept = type(all) == "table" and all[Place()]
    local price = type(kept) == "table" and type(kept.price) == "table" and Number(kept.price[id])
    if not price then return end
    return price, math.max(0, Today() - (type(kept.day) == "table" and Number(kept.day[id]) or Today()))
end

-- Every auction, a few hundred a frame -------------------------------------------------

local function Label()
    if not button then return end
    local last = Number(Store().scanned)
    local left = last and WAIT - (time() - last) or 0
    if reading then button:SetText(("%d%%"):format(reading.at * 100 / math.max(1, reading.count)))
    elseif asked then button:SetText("Asking...")
    elseif left > 0 then button:SetText(("Scan in %dm"):format(math.ceil(left / 60)))
    else button:SetText("Scan Prices") end
    button:SetEnabled(not reading and not asked and left <= 0)
end

local function Finish()
    local found = 0
    for id, price in pairs(reading.best) do
        Keep(id, price)
        found = found + 1
    end
    local count = reading.count
    reading = nil
    Label()
    if found > 0 then EraUI:Print(("Auction prices kept for %d items, from %d auctions."):format(found, count)) end
end

local function ReadSome(mine)
    if reading ~= mine then return end
    for i = mine.at, math.min(mine.at + EACH, mine.count) - 1 do
        local _, _, count, _, _, _, _, _, _, buyout, _, _, _, _, _, _, id = C_AuctionHouse.GetReplicateItemInfo(i)
        id, buyout, count = Number(id), Number(buyout), Number(count)
        if id and buyout and buyout > 0 and count and count > 0 then
            local one = buyout / count
            if not mine.best[id] or one < mine.best[id] then mine.best[id] = one end
        end
    end
    mine.at = math.min(mine.at + EACH, mine.count)
    Label()
    if mine.at >= mine.count then return Finish() end
    C_Timer.After(0, function() ReadSome(mine) end)
end

local function Scan()
    if reading or asked or not C_AuctionHouse.ReplicateItems then return end
    asked = true
    Store().scanned = time()
    C_AuctionHouse.ReplicateItems()
    Label()
    C_Timer.After(30, function()
        if asked then
            asked = nil
            Label()
            EraUI:Print("The auction house didn't answer. It allows one full scan every 15 minutes.")
        end
    end)
end

-- What you browse and search -----------------------------------------------------------

local function Browsed(results)
    for _, result in ipairs(type(results) == "table" and results or {}) do
        if type(result) == "table" and type(result.itemKey) == "table" and (Number(result.totalQuantity) or 0) > 0 then
            Keep(result.itemKey.itemID, result.minPrice)
        end
    end
end

local HEARD = {
    AUCTION_HOUSE_BROWSE_RESULTS_UPDATED = function() Browsed(C_AuctionHouse.GetBrowseResults()) end,
    AUCTION_HOUSE_BROWSE_RESULTS_ADDED = Browsed,
    COMMODITY_SEARCH_RESULTS_UPDATED = function(id)
        local first = Number(id) and C_AuctionHouse.GetCommoditySearchResultInfo(id, 1)
        if type(first) == "table" then Keep(id, first.unitPrice) end
    end,
    ITEM_SEARCH_RESULTS_UPDATED = function(key)
        if type(key) ~= "table" then return end
        local best
        for i = 1, math.min(100, Number(C_AuctionHouse.GetNumItemSearchResults(key)) or 0) do
            local result = C_AuctionHouse.GetItemSearchResultInfo(key, i)
            local price = type(result) == "table" and Number(result.buyoutAmount)
            local count = type(result) == "table" and Number(result.quantity) or 1
            if price and price > 0 then
                price = price / math.max(1, count)
                if not best or price < best then best = price end
            end
        end
        if best then Keep(key.itemID, best) end
    end,
    REPLICATE_ITEM_LIST_UPDATE = function()
        if not asked then return end -- only a scan asked for here
        local count = Number(C_AuctionHouse.GetNumReplicateItems()) or 0
        if count == 0 then return end
        asked = nil
        reading = {at = 0, count = count, best = {}}
        ReadSome(reading)
    end,
}

local function Build()
    button = Kit.Button(AuctionHouseFrame, "Scan Prices", 100, Scan)
    button:SetPoint("BOTTOMRIGHT", AuctionHouseFrame, "TOPRIGHT", -4, 2)
    button:SetScript("OnEnter", function(self)
        local last = Number(Store().scanned)
        Kit.Tip(self, "TOP", {{"Scan Prices", 1, 1, 1},
            {"Keeps the cheapest price of everything up for sale, for EraUI's tooltips. Once every 15 minutes.", 1, .82, 0, 240},
            {last and "Last scan: " .. Kit.Ago(last) or "No scan yet.", .7, .7, .7}})
    end)
    button:SetScript("OnLeave", Kit.Untip)
end

-- The tooltip ----------------------------------------------------------------------------

local function Coins(copper)
    copper = math.floor(copper + .5)
    if GetMoneyString then return GetMoneyString(copper, true) end
    return C_CurrencyInfo.GetCoinTextureString(copper)
end

function Module.Lines(id, _, count)
    if not Active() then return end
    local price, days = Module.Price(id)
    if not price then return end
    local old = days >= 2 and (" (%d days ago)"):format(days) or days == 1 and " (yesterday)" or ""
    local rows = {{"Auction" .. old, Coins(price), .82, .68, .42}}
    if count and count > 1 then rows[2] = {"Auction, all " .. count, Coins(price * count), .82, .68, .42} end
    return rows
end

function Module:Refresh()
    if Active() then
        if not tipped then
            tipped = true
            Kit.OnItemTip(Module.Lines)
        end
        if not events then
            events = CreateFrame("Frame")
            events:SetScript("OnEvent", function(_, event, ...)
                if HEARD[event] then return HEARD[event](...) end
                if event == "AUCTION_HOUSE_CLOSED" then
                    asked = nil
                    if reading then reading = nil; EraUI:Print("The price scan stopped: the auction house closed.") end
                    return
                end
                if AuctionHouseFrame and not button then Build() end
                Label()
            end)
        end
        if C_AuctionHouse then
            events:RegisterEvent("AUCTION_HOUSE_SHOW")
            events:RegisterEvent("AUCTION_HOUSE_CLOSED")
            for event in pairs(HEARD) do events:RegisterEvent(event) end
        end
        if AuctionHouseFrame and AuctionHouseFrame:IsShown() and not button then Build(); Label() end
    elseif events then
        events:UnregisterAllEvents()
        reading, asked = nil, nil
    end
    if button then button:SetShown(Active()) end
end

function Module:Initialize()
    if Active() then self:Refresh() end
end
