local _, EraUI = ...

-- Gold Tracker (/era > Bags & Vendors, Squirt's list, 26 Dec 2026): a small
-- window counting what you make this session. Coins looted, quest gold, what
-- your loot is worth, the total and gold per hour; your gold up or down since
-- you logged in (repairs and buys included); XP gained, XP per hour and the
-- time to your next level. Every item you loot is listed with its count, its
-- vendor price, its auction price after the 5% cut, and where it sells
-- better (grey junk always at the vendor). Tabs sort the list. The "-" button
-- folds it down to gold per hour, total and time. Pause and Reset sit at its
-- foot. A short summary is kept when you log out and printed in your own chat
-- frame the next time you log in (it's never sent anywhere).
--
-- Forever closes the combat log, and chat lines can turn secret in a fight,
-- so loot is read from the loot window itself (each item slot is noted as
-- expected) and only counted once it shows up in your bags (a count of every
-- bag after BAG_UPDATE_DELAYED). Anything gained while a merchant, mailbox,
-- trade, bank or auction house window is open, or a moment after it closes,
-- is never loot. Coins are the gold you gain while a loot window is open (or
-- just after it, or a party share). Quest gold comes from QUEST_TURNED_IN.
-- Every number the game hands over is checked with issecretvalue first and
-- skipped if it's secret. Auction prices are EraUI's own (Auction Prices).
-- The game's tooltip is never used.
--
-- The session is kept in EraUIDB.goldTrackerSession, so a /reload carries on
-- where it was; a fresh login starts a new one. Its place is
-- goldTrackerPosition, the last summary goldTrackerLastSummary.
local Module = {}
EraUI:RegisterModule("GoldTracker", Module)

local Kit = EraUI.WindowKit
local Number = Kit.Number

local C = {
    NAME = "EraUIGoldTracker", W = 390, H = 476, CW = 220, LINE = 16, ROW = 18,
    CUT = .95, -- the auction house keeps 5%
    EXPECT = 300, -- a looted item still counts if it reaches your bags this long after (rolls)
    GRACE = 2, -- coins this long after a loot window closes are still loot
    SHUT = 1, -- bag changes this long after a merchant (etc.) closes are still theirs
    QUEST = 5,
    GOLD = {1, .82, 0}, GREY = {.6, .6, .6}, WHITE = {1, 1, 1},
    QUALITY = {[0] = "9d9d9d", "ffffff", "1eff00", "0070dd", "a335ee", "ff8000", "e6cc80"},
    TABS = {{"all", "All", 36}, {"mats", "Materials", 66}, {"gear", "Gear", 42}, {"use", "Consumables", 84},
        {"other", "Other", 48}, {"junk", "Junk", 42}},
    LINES = {"time", "coins", "quest", "loot", "total", "perHour", "change", "xp", "level"},
    COMPACT = {"perHour", "total", "time"},
    LABELS = {time = "Time", coins = "Coins looted", quest = "Quest gold", loot = "Loot value", total = "Total",
        perHour = "Gold per hour", change = "Gold change", xp = "XP gained", level = "Next level in"},
    -- The windows whose bag changes are never loot: their name, and open or not.
    BLOCKS = {
        MERCHANT_SHOW = {"merchant", true}, MERCHANT_CLOSED = {"merchant", false},
        MAIL_SHOW = {"mail", true}, MAIL_CLOSED = {"mail", false},
        TRADE_SHOW = {"trade", true}, TRADE_CLOSED = {"trade", false},
        BANKFRAME_OPENED = {"bank", true}, BANKFRAME_CLOSED = {"bank", false},
        AUCTION_HOUSE_SHOW = {"auction", true}, AUCTION_HOUSE_CLOSED = {"auction", false},
    },
    EVENTS = {"LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED", "CHAT_MSG_MONEY", "PLAYER_MONEY", "QUEST_TURNED_IN",
        "BAG_UPDATE_DELAYED", "PLAYER_XP_UPDATE", "GET_ITEM_INFO_RECEIVED", "PLAYER_LOGOUT"},
}

-- Everything that changes, in one table (the game allows only so many locals).
local S = {expect = {}, blocks = {}, shutUntil = 0, lootGrace = 0, questPending = 0, questUntil = 0,
    tab = "all", lines = {}, tabs = {}, tick = 0}

local function Enabled() return EraUI:GetSetting("enabled") and EraUI:GetSetting("goldTracker") and true or false end
local function Compact() return EraUI:GetSetting("goldTrackerCompact") == true end
local function Summary() return EraUI:GetSetting("goldTrackerSummary") ~= false end
local function Text(v)
    if issecretvalue and issecretvalue(v) then return nil end
    if type(v) == "string" and v ~= "" then return v end
end
local function Now() return Number(GetTime and GetTime()) or 0 end
local function Wall() return Number(time and time()) or 0 end
local function Ask(fn, ...)
    if type(fn) ~= "function" then return false end
    return pcall(fn, ...)
end

-- Words and numbers ----------------------------------------------------------------------

local function Commas(n)
    local text = tostring(math.floor(n))
    local rest
    repeat
        text, rest = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
    until rest == 0
    return text
end

-- 12345 -> "1g 23s 45c" with the coin colours; signed puts a + on a gain.
local function Coins(copper, signed)
    copper = math.floor((Number(copper) or 0) + .5)
    local sign = copper < 0 and "-" or (signed and copper > 0 and "+" or "")
    copper = math.abs(copper)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = Commas(g) .. "|cffffd100g|r" end
    if s > 0 then parts[#parts + 1] = s .. "|cffc7c7cfs|r" end
    if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "|cffeda55fc|r" end
    return sign .. table.concat(parts, " ")
end
Module.Coins = Coins

local function Clockface(sec)
    sec = math.max(0, math.floor(sec))
    return ("%d:%02d:%02d"):format(math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60)
end

-- "2h 05m", "12m", "30s".
local function Duration(sec)
    sec = math.max(0, math.floor(sec))
    if sec >= 3600 then return ("%dh %02dm"):format(math.floor(sec / 3600), math.floor(sec / 60) % 60) end
    if sec >= 60 then return ("%dm"):format(math.floor(sec / 60)) end
    return ("%ds"):format(sec)
end

-- What the game says --------------------------------------------------------------------

local function Money()
    local ok, v = Ask(GetMoney)
    return ok and Number(v) or nil
end

local function XPNow()
    local ok, xp, max, level = pcall(function() return UnitXP("player"), UnitXPMax("player"), UnitLevel("player") end)
    if not ok then return end
    xp, max, level = Number(xp), Number(max), Number(level)
    if not (xp and max and level) or max <= 0 then return end
    return xp, max, level
end

local function MaxLevel()
    local ok, cap = Ask(GetMaxPlayerLevel)
    return ok and Number(cap) or Number(MAX_PLAYER_LEVEL) or 60
end

local function Me() return Text(UnitGUID and UnitGUID("player")) end
local function MyName() return Text(UnitName and UnitName("player")) or "this character" end

-- {name, link, quality, sell, class}, or nil while the game hasn't sent it yet.
local function Info(id)
    local get = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    local ok, name, link, quality, _, _, _, _, _, _, icon, sell, class = Ask(get, id)
    if not ok or not Text(name) then
        if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
        return nil
    end
    return {name = name, link = Text(link), quality = Number(quality) or 1, icon = icon, sell = Number(sell) or 0,
        class = Number(class)}
end

-- Which tab an item goes in.
local function Kind(info)
    if not info then return "other" end
    if info.quality == 0 then return "junk" end
    if info.class == 2 or info.class == 4 then return "gear" end
    if info.class == 0 then return "use" end
    if info.class == 7 then return "mats" end
    return "other"
end

-- Copper for one at the auction house, from EraUI's Auction Prices, or nil.
local function AuctionPrice(id)
    local prices = EraUI.modules and EraUI.modules.AuctionPrices
    if not (prices and prices.Price) then return nil end
    local ok, price = pcall(prices.Price, id)
    price = ok and Number(price) or nil
    return price and price > 0 and price or nil
end

-- For count of an item: the vendor's money, the auction's after the cut (or
-- nil), where it sells better ("vendor", "auction" or nil), and that amount.
local function Value(id, count, info)
    local vendor = (info and info.sell or 0) * count
    local each = AuctionPrice(id)
    local net = each and math.floor(each * count * C.CUT) or nil
    if info and info.quality == 0 then return vendor, net, vendor > 0 and "vendor" or nil, vendor end
    if net and net > vendor then return vendor, net, "auction", net end
    if vendor > 0 then return vendor, net, "vendor", vendor end
    return vendor, net, nil, 0
end
Module.Value = Value

-- The session ---------------------------------------------------------------------------

local function NewSession()
    local s = {guid = Me(), name = MyName(), elapsed = 0, coins = 0, quest = 0, change = 0, xp = 0, items = {}, started = Wall()}
    EraUIDB.goldTrackerSession = s
    return s
end

-- A kept session made fit to carry on with, or nil.
local function Valid(s)
    if type(s) ~= "table" or type(s.items) ~= "table" then return nil end
    for _, key in ipairs({"elapsed", "coins", "quest", "change", "xp"}) do s[key] = Number(s[key]) or 0 end
    s.since = nil -- a clock left running means the game never said goodbye: that gap isn't known
    return s
end

local function Fold()
    local s = S.session
    if s and s.since then
        s.elapsed = s.elapsed + math.max(0, Wall() - s.since)
        s.since = nil
    end
end
local function Run()
    local s = S.session
    if s and not s.paused and not s.since then s.since = Wall() end
end
local function Counting() return S.running and S.session and not S.session.paused and true or false end

function Module:Elapsed()
    local s = S.session
    if not s then return 0 end
    return s.elapsed + (s.since and math.max(0, Wall() - s.since) or 0)
end

function Module:Session() return S.session end
function Module:IsPaused() return S.session and S.session.paused == true or false end

-- Every looted item still worth listing, best first; tab "all" or nil for all.
function Module:Entries(tab)
    local list, s = {}, S.session
    if not s then return list end
    for id, item in pairs(s.items) do
        local count = type(item) == "table" and Number(item.count)
        if count and count > 0 then
            local info = Info(id)
            local kind = Kind(info)
            if not tab or tab == "all" or tab == kind then
                local vendor, net, where, best = Value(id, count, info)
                list[#list + 1] = {id = id, count = count, info = info, kind = kind, vendor = vendor, net = net,
                    where = where, best = best, link = info and info.link or item.link}
            end
        end
    end
    table.sort(list, function(a, b)
        if a.best ~= b.best then return a.best > b.best end
        return a.id < b.id
    end)
    return list
end

function Module:Stats()
    local s = S.session
    if not s then return nil end
    local t = {time = self:Elapsed(), coins = s.coins, quest = s.quest, change = s.change, xp = s.xp, loot = 0}
    for _, entry in ipairs(self:Entries("all")) do t.loot = t.loot + entry.best end
    t.total = t.coins + t.quest + t.loot
    if t.time >= 60 then
        t.perHour = math.floor(t.total * 3600 / t.time)
        t.xpPerHour = math.floor(t.xp * 3600 / t.time)
    end
    local xp, max, level = XPNow()
    t.xpShown = xp ~= nil and level < MaxLevel()
    if t.xpShown and t.xpPerHour and t.xpPerHour > 0 then t.toLevel = math.floor((max - xp) * 3600 / t.xpPerHour) end
    return t
end

-- What happens --------------------------------------------------------------------------

local function Changed(list)
    if list then S.listDirty = true end
    if S.frame and S.frame:IsShown() then Module:Paint() end
end

local function BagCounts()
    local counts = {}
    if not (C_Container and C_Container.GetContainerNumSlots) then return counts end
    local last = Number(NUM_TOTAL_EQUIPPED_BAG_SLOTS) or Number(NUM_BAG_SLOTS) or 4
    for bag = 0, last do
        local ok, slots = pcall(C_Container.GetContainerNumSlots, bag)
        for slot = 1, ok and Number(slots) or 0 do
            local fine, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
            if fine and type(info) == "table" then
                local id, n = Number(info.itemID), Number(info.stackCount)
                if id and n then counts[id] = (counts[id] or 0) + n end
            end
        end
    end
    return counts
end

local function Blocked()
    if Now() < S.shutUntil then return true end
    for _, open in pairs(S.blocks) do
        if open then return true end
    end
    return false
end

-- More of an item in your bags: counted if a loot window said it was coming.
local function BagsChanged()
    local counts, before = BagCounts(), S.bags
    S.bags = counts
    if not before or not Counting() or Blocked() then return end
    local now, got = Now(), false
    for id, n in pairs(counts) do
        local gain, want = n - (before[id] or 0), S.expect[id]
        if want and want.till < now then
            S.expect[id] = nil
        elseif want and gain > 0 then
            local take = math.min(gain, want.count)
            local items = S.session.items
            local item = type(items[id]) == "table" and items[id] or {count = 0}
            item.count = (Number(item.count) or 0) + take
            item.link = want.link or item.link
            items[id] = item
            want.count = want.count - take
            if want.count <= 0 then S.expect[id] = nil end
            got = true
        end
    end
    if got then Changed(true) end
end

-- The loot window: each item in it is expected in your bags. (LOOT_READY and
-- LOOT_OPENED both come for one window; it's read once.)
local function ReadLoot()
    if S.lootRead then return end
    S.lootRead, S.looting = true, true
    if not Counting() then return end
    local ok, count = Ask(GetNumLootItems)
    local itemSlot = Enum and Enum.LootSlotType and Enum.LootSlotType.Item or 1
    local now = Now()
    for slot = 1, ok and Number(count) or 0 do
        local okKind, kind = Ask(GetLootSlotType, slot)
        kind = okKind and Number(kind) or nil
        local okLink, link = Ask(GetLootSlotLink, slot)
        link = okLink and Text(link) or nil
        local id = link and tonumber(link:match("item:(%d+)"))
        if id and (kind == nil or kind == itemSlot) then
            local okInfo, _, _, quantity = Ask(GetLootSlotInfo, slot)
            local n = okInfo and Number(quantity) or 1
            if n < 1 then n = 1 end
            local want = S.expect[id]
            if want and want.till >= now then
                want.count, want.till, want.link = want.count + n, now + C.EXPECT, link
            else
                S.expect[id] = {count = n, till = now + C.EXPECT, link = link}
            end
        end
    end
end

local function MoneyChanged()
    local s, now = S.session, Money()
    if not (s and now) then return end
    local before = Number(s.lastMoney)
    s.lastMoney = now
    if not before or not Counting() then return end
    local delta = now - before
    if delta == 0 then return end
    s.change = s.change + delta
    if delta > 0 then
        local gain = delta
        if S.questPending > 0 and Now() <= S.questUntil then -- (a quest's gold, counted already)
            local quest = math.min(gain, S.questPending)
            S.questPending, gain = S.questPending - quest, gain - quest
        end
        if gain > 0 and (S.looting or Now() <= S.lootGrace) and not Blocked() then s.coins = s.coins + gain end
    end
    Changed()
end

local function QuestDone(_, _, money)
    money = Number(money)
    if not Counting() or not money or money <= 0 then return end
    S.session.quest = S.session.quest + money
    S.questPending = (Now() <= S.questUntil and S.questPending or 0) + money
    S.questUntil = Now() + C.QUEST
    Changed()
end

local function XPChanged()
    local s = S.session
    local xp, max, level = XPNow()
    if not (s and xp) then return end
    local lastXP, lastMax, lastLevel = Number(s.lastXP), Number(s.lastMax), Number(s.lastLevel)
    s.lastXP, s.lastMax, s.lastLevel = xp, max, level
    if not (lastXP and lastMax and lastLevel) or not Counting() then return end
    local gain
    if level > lastLevel or xp < lastXP then
        -- A new level (the bar can start again before the level number moves).
        gain = (lastMax - lastXP) + xp
        s.lastLevel = math.max(level, lastLevel + 1)
    else
        gain = xp - lastXP
    end
    if gain > 0 then
        s.xp = s.xp + gain
        Changed()
    end
end

-- Where things stand now, so nothing from before counts.
local function Baseline()
    local s = S.session
    s.lastMoney = Money()
    s.lastXP, s.lastMax, s.lastLevel = XPNow()
    S.bags, S.expect = BagCounts(), {}
end

function Module:SummaryLines()
    local t = self:Stats()
    if not t or (t.total == 0 and t.xp == 0 and t.change == 0) then return nil end
    local lines = {"Gold Tracker, last session (" .. (S.session.name or MyName()) .. "): " .. Duration(t.time)
        .. ". Total " .. Coins(t.total) .. (t.perHour and (", " .. Coins(t.perHour) .. " an hour.") or ".")}
    lines[2] = "Coins " .. Coins(t.coins) .. ", quest gold " .. Coins(t.quest) .. ", loot " .. Coins(t.loot)
        .. ". Gold change " .. Coins(t.change, true) .. "."
    if t.xp > 0 then lines[3] = Commas(t.xp) .. " XP" .. (t.xpPerHour and (", " .. Commas(t.xpPerHour) .. " an hour.") or ".") end
    return lines
end

local function Logout()
    if not (S.running and S.session) then return end
    Fold()
    if Summary() then
        local lines = Module:SummaryLines()
        if lines then EraUIDB.goldTrackerLastSummary = {lines = lines, at = Wall()} end
    end
end

local HEARD = {
    LOOT_READY = ReadLoot,
    LOOT_OPENED = ReadLoot,
    LOOT_CLOSED = function()
        S.lootRead, S.looting = false, false
        S.lootGrace = Now() + C.GRACE
    end,
    -- A party share of coins: the line itself is never read (it can be secret).
    CHAT_MSG_MONEY = function() S.lootGrace = Now() + C.GRACE end,
    PLAYER_MONEY = MoneyChanged,
    QUEST_TURNED_IN = QuestDone,
    BAG_UPDATE_DELAYED = BagsChanged,
    PLAYER_XP_UPDATE = XPChanged,
    GET_ITEM_INFO_RECEIVED = function() Changed(true) end,
    PLAYER_LOGOUT = Logout,
}

-- The window ----------------------------------------------------------------------------

local function Place()
    local spot = EraUI:GetSetting("goldTrackerPosition")
    S.frame:ClearAllPoints()
    if type(spot) == "table" and Number(spot.x) and Number(spot.y) then
        S.frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", spot.x, spot.y)
    else
        S.frame:SetPoint("CENTER", UIParent, "CENTER", 380, 60)
    end
end

local function Save()
    local f = S.frame
    S.dragging = false
    f:StopMovingOrSizing()
    if f.SetUserPlaced then f:SetUserPlaced(false) end
    local left, top, height = Number(f:GetLeft()), Number(f:GetTop()), Number(UIParent:GetHeight())
    if left and top and height then
        EraUI:SetSetting("goldTrackerPosition", {x = math.floor(left + .5), y = math.floor(top - height + .5)})
        if EraUI.SaveSettings then EraUI:SaveSettings() end
    end
    Place()
end

local function RowTip(row)
    local e = row.entry
    if not e then return end
    local each, ah = e.info and e.info.sell or 0, AuctionPrice(e.id)
    local extra = {{"Looted: " .. e.count, .82, .68, .42},
        {"Vendor: " .. (each > 0 and (Coins(each) .. " each") or "no price"), .82, .68, .42}}
    if e.info and e.info.quality == 0 then
        extra[3] = {"Junk: counted at the vendor price.", .6, .6, .6}
    elseif ah then
        extra[3] = {"Auction: " .. Coins(ah) .. " each, " .. Coins(e.net) .. " for all after the 5% cut", .82, .68, .42, 260}
    else
        extra[3] = {"Auction: no price seen yet.", .6, .6, .6}
    end
    if e.link then Kit.ItemTip(row, "RIGHT", e.link, extra) else Kit.Tip(row, "RIGHT", extra) end
end

local function BuildRow(row)
    row.name = Kit.Text(row)
    row.name:SetPoint("LEFT", 4, 0)
    row.name:SetPoint("RIGHT", row, "RIGHT", -190, 0)
    for _, spec in ipairs({{"vendor", -122, 66}, {"ah", -52, 66}, {"best", -4, 44}}) do
        local text = Kit.Text(row)
        text:SetJustifyH("RIGHT")
        text:SetWidth(spec[3])
        text:SetPoint("RIGHT", spec[2], 0)
        row[spec[1]] = text
    end
    row:SetScript("OnEnter", RowTip)
end

local function PaintRow(row, e)
    local name = e.info and e.info.name or ("Item " .. e.id)
    local colour = C.QUALITY[e.info and e.info.quality or 1] or "ffffff"
    row.name:SetText("|cff" .. colour .. name .. "|r" .. (e.count > 1 and ("  |cffbbbbbbx" .. e.count .. "|r") or ""))
    row.vendor:SetText(e.vendor > 0 and Coins(e.vendor) or "-")
    row.ah:SetText(e.net and Coins(e.net) or "-")
    local vendorBest, ahBest = e.where == "vendor", e.where == "auction"
    row.vendor:SetAlpha(vendorBest and 1 or .5)
    row.ah:SetAlpha(ahBest and 1 or .5)
    row.best:SetText(ahBest and "|cff55dd55AH|r" or vendorBest and "|cff55dd55Vendor|r" or "|cff999999-|r")
end

local function ClickRow(e)
    if e.link and IsShiftKeyDown and IsShiftKeyDown() and ChatEdit_InsertLink then pcall(ChatEdit_InsertLink, e.link) end
end

local function Layout(t)
    local f, compact = S.frame, Compact()
    for _, line in pairs(S.lines) do line.label:Hide(); line.value:Hide() end
    local y = -38
    for _, key in ipairs(compact and C.COMPACT or C.LINES) do
        if (key ~= "xp" and key ~= "level") or t.xpShown then
            local line = S.lines[key]
            line.label:ClearAllPoints(); line.label:SetPoint("TOPLEFT", 14, y)
            line.value:ClearAllPoints(); line.value:SetPoint("TOPRIGHT", -14, y)
            line.label:Show(); line.value:Show()
            y = y - C.LINE
        end
    end
    local full = not compact
    for _, tab in ipairs(S.tabs) do tab:SetShown(full) end
    for _, part in ipairs(S.full) do part:SetShown(full) end
    S.mini.x:SetText(compact and "+" or "-")
    if compact then
        f:SetSize(C.CW, 8 - y)
        S.empty:Hide()
        return
    end
    f:SetSize(C.W, C.H)
    y = y - 8
    local x = 12
    for _, tab in ipairs(S.tabs) do
        tab:ClearAllPoints()
        tab:SetPoint("TOPLEFT", x, y)
        x = x + tab.wide + 4
    end
    y = y - 28
    S.head:ClearAllPoints()
    S.head:SetPoint("TOPLEFT", 12, y)
    S.head:SetPoint("TOPRIGHT", -12, y)
    S.list:ClearAllPoints()
    S.list:SetPoint("TOPLEFT", 12, y - 16)
    S.list:SetPoint("BOTTOMRIGHT", -12, 42)
end

function Module:Paint()
    local f = S.frame
    if not (f and f:IsShown()) then return end
    local t = self:Stats()
    if not t then return end
    Layout(t)
    local L = S.lines
    L.time.value:SetText(Clockface(t.time))
    L.coins.value:SetText(Coins(t.coins))
    L.quest.value:SetText(Coins(t.quest))
    L.loot.value:SetText(Coins(t.loot))
    L.total.value:SetText(Coins(t.total))
    L.perHour.value:SetText(t.perHour and Coins(t.perHour) or "-")
    L.change.value:SetText((t.change < 0 and "|cffff6655" or "|cff66dd66") .. Coins(t.change, true) .. "|r")
    L.xp.value:SetText(Commas(t.xp) .. (t.xpPerHour and ("  (" .. Commas(t.xpPerHour) .. " an hour)") or ""))
    L.level.value:SetText(t.toLevel and Duration(t.toLevel) or "-")
    local paused = self:IsPaused()
    f.title:SetText("Gold Tracker" .. (paused and "  |cff999999(paused)|r" or ""))
    S.pause:SetText(paused and "Resume" or "Pause")
    for _, tab in ipairs(S.tabs) do
        local on = tab.id == S.tab
        local colour = on and C.GOLD or C.GREY
        tab.text:SetTextColor(colour[1], colour[2], colour[3])
        if on then tab:SetBackdropBorderColor(.42, .36, .24, 1) else tab:SetBackdropBorderColor(.25, .25, .27, 1) end
    end
    if S.listDirty and not Compact() then
        S.listDirty = false
        local entries = self:Entries(S.tab)
        S.list:Fill(entries, S.keep)
        S.keep = true
        S.empty:SetShown(#entries == 0)
        S.empty:SetText(S.tab == "all" and "Nothing looted yet." or "Nothing looted in this tab yet.")
    end
end

local function MakeTab(spec)
    local tab = CreateFrame("Button", nil, S.frame, "BackdropTemplate")
    tab:SetSize(spec[3], 20)
    Kit.Skin(tab, .9, false)
    tab.text = Kit.Text(tab)
    tab.text:SetPoint("CENTER")
    tab.text:SetText(spec[2])
    tab.id, tab.wide = spec[1], spec[3]
    tab:SetScript("OnClick", function()
        S.tab, S.listDirty, S.keep = spec[1], true, false
        Module:Paint()
    end)
    S.tabs[#S.tabs + 1] = tab
end

local function Build()
    if S.frame then return end
    local f = Kit.Window(C.NAME, C.W, C.H, "Gold Tracker")
    S.frame = f
    if type(UISpecialFrames) == "table" then
        local listed = false
        for _, name in ipairs(UISpecialFrames) do if name == C.NAME then listed = true end end
        if not listed then table.insert(UISpecialFrames, C.NAME) end
    end
    -- Dragged only while unlocked (Move Window in /era); right-click locks.
    f:SetScript("OnDragStart", function(self)
        if not Module.unlocked then return end
        S.dragging = true
        self:StartMoving()
    end)
    f:SetScript("OnDragStop", function() if S.dragging then Save() end end)
    f:SetScript("OnMouseUp", function(_, button) if button == "RightButton" and Module.unlocked then Module:SetUnlocked(false) end end)
    f:HookScript("OnHide", function()
        if not S.quiet then EraUI:SetSetting("goldTrackerShown", false) end
        if Module.unlocked then Module:SetUnlocked(false) end
    end)
    f:SetScript("OnUpdate", function(_, elapsed)
        S.tick = S.tick + (Number(elapsed) or 0)
        if S.tick < 1 then return end
        S.tick = 0
        Module:Paint()
    end)

    local mini = CreateFrame("Button", nil, f)
    mini:SetSize(22, 22)
    mini:SetPoint("TOPRIGHT", -28, -6)
    mini.x = Kit.Text(mini, "GameFontNormal", C.GREY)
    mini.x:SetPoint("CENTER")
    mini:SetScript("OnEnter", function(self) self.x:SetTextColor(1, 1, 1) end)
    mini:SetScript("OnLeave", function(self) self.x:SetTextColor(C.GREY[1], C.GREY[2], C.GREY[3]) end)
    mini:SetScript("OnClick", function() Module:SetCompact(not Compact()) end)
    S.mini = mini

    for _, key in ipairs(C.LINES) do
        local label = Kit.Text(f, "GameFontNormalSmall", C.GREY)
        label:SetText(C.LABELS[key])
        local value = Kit.Text(f, nil, C.WHITE)
        value:SetJustifyH("RIGHT")
        S.lines[key] = {label = label, value = value}
    end
    for _, spec in ipairs(C.TABS) do MakeTab(spec) end

    local head = CreateFrame("Frame", nil, f)
    head:SetHeight(14)
    for _, spec in ipairs({{"Item", "LEFT", 6}, {"Vendor", "RIGHT", -132}, {"Auction", "RIGHT", -62}, {"Best", "RIGHT", -14}}) do
        local text = Kit.Text(head, "GameFontDisableSmall")
        text:SetPoint(spec[2], spec[3], 0)
        text:SetText(spec[1])
    end
    S.head = head
    S.list = Kit.List(f, C.ROW, BuildRow, PaintRow, ClickRow)
    S.empty = Kit.Text(S.list, "GameFontDisableSmall")
    S.empty:SetPoint("CENTER")
    S.pause = Kit.Button(f, "Pause", 90, function() Module:SetPaused(not Module:IsPaused()) end)
    S.pause:SetPoint("BOTTOMLEFT", 12, 12)
    local reset = Kit.Button(f, "Reset", 90, function()
        Module:Reset()
        EraUI:Status("Gold Tracker: started again.")
    end)
    reset:SetPoint("LEFT", S.pause, "RIGHT", 6, 0)
    S.full = {head, S.list, S.pause, reset}

    S.box = Kit.Wash(f, "OVERLAY", .93, .75, .32, .18)
    S.box:Hide()
    S.hint = Kit.Text(f)
    S.hint:SetPoint("TOP", f, "BOTTOM", 0, -3)
    S.hint:SetText("Drag to move. Right-click to lock.")
    S.hint:Hide()
    Place()
end

-- Opens the window (true), or false while the tracker is off.
function Module:Open()
    if not (Enabled() and S.running) then return false end
    Build()
    EraUI:SetSetting("goldTrackerShown", true)
    S.listDirty = true
    S.frame:Show()
    self:Paint()
    return true
end
function Module:Close() if S.frame then S.frame:Hide() end end
function Module:Toggle()
    if S.frame and S.frame:IsShown() then self:Close() else self:Open() end
end
function Module:Frame() return S.frame end

function Module:SetCompact(on)
    EraUI:SetSetting("goldTrackerCompact", on and true or false)
    S.listDirty = true
    self:Paint()
end

function Module:SetPaused(on)
    local s = S.session
    if not s then return end
    s.paused = on and true or nil
    if on then
        Fold()
        S.expect = {}
    else
        Run()
    end
    EraUI:Status(on and "Gold Tracker: paused." or "Gold Tracker: counting again.")
    Changed()
end

function Module:Reset()
    if not S.running then return end
    S.session = NewSession()
    Baseline()
    Run()
    S.keep = false
    Changed(true)
end

function Module:SetUnlocked(on)
    on = on and true or false
    if on and not self:Open() then return false end
    if not on and S.dragging then Save() end
    self.unlocked = on
    if S.frame then
        S.box:SetShown(on)
        S.hint:SetShown(on)
    end
    if self.watch then self.watch(on) end
    return true
end

function Module:ResetPosition()
    EraUI:SetSetting("goldTrackerPosition", nil)
    if EraUI.SaveSettings then EraUI:SaveSettings() end
    if S.frame and not S.dragging then Place() end
end

-- On and off ----------------------------------------------------------------------------

local function Start()
    if S.running then return end
    local saved = Valid(EraUIDB.goldTrackerSession)
    if not S.fresh and saved and saved.guid == Me() then S.session = saved else S.session = NewSession() end
    S.fresh = false
    S.running = true
    for _, event in ipairs(C.EVENTS) do pcall(S.events.RegisterEvent, S.events, event) end
    for event in pairs(C.BLOCKS) do pcall(S.events.RegisterEvent, S.events, event) end
    Baseline()
    Run()
    S.listDirty = true
    if EraUI:GetSetting("goldTrackerShown") then Module:Open() end
end

local function Stop()
    if not S.running then return end
    Fold()
    S.running = false
    S.events:UnregisterAllEvents()
    S.events:RegisterEvent("PLAYER_ENTERING_WORLD")
    if Module.unlocked then Module:SetUnlocked(false) end
    if S.frame then
        S.quiet = true
        S.frame:Hide()
        S.quiet = false
    end
end

function Module:Refresh()
    if not Enabled() then return Stop() end
    if not S.entered then return end -- the session starts once the game says login or reload
    Start()
    S.listDirty = true
    self:Paint()
end

-- The first PLAYER_ENTERING_WORLD of a load: a fresh login prints the last
-- summary and starts a new session; a reload carries on.
local function Entered(isLogin, isReload)
    if S.entered then return end
    S.entered = true
    S.fresh = isLogin == true or (isLogin == nil and not isReload)
    local last = EraUIDB and EraUIDB.goldTrackerLastSummary
    if type(last) == "table" and Enabled() then
        if S.fresh and Summary() and type(last.lines) == "table" then
            for _, line in ipairs(last.lines) do
                if type(line) == "string" then EraUI:Print(line) end
            end
        end
        EraUIDB.goldTrackerLastSummary = nil
    end
    Module:Refresh()
end

-- The rows in /era (Core/Settings.lua calls this with its tick maker): the
-- switch, then Tracker Window, Move Window, Compact View, Logout Summary and
-- Reset Position, shown while it's on.
function Module:BuildRows(frame, MakeCheck)
    local Rows = EraUI.SettingsRows
    local switch = MakeCheck(frame, "Gold Tracker", "goldTracker", nil, "Counts the gold and loot you make, and your gold per hour.", false)
    switch.searchText = switch.searchText .. " gold tracker farm farming money per hour gph loot value xp experience session"
    local open = Rows.ButtonRow(frame, "goldTrackerOpen", "Tracker Window", "Open", function()
        if not Module:Open() then EraUI:Status("Gold Tracker: switch it on first.") end
    end)
    open.summary = "Shows the tracker window."
    open.searchText = "gold tracker open window show"
    local unlock
    local function Label(on) unlock.button.label:SetText(on and "Lock" or "Unlock") end
    unlock = Rows.ButtonRow(frame, "goldTrackerUnlock", "Move Window", "Unlock", function()
        Module.watch = Label
        local on = not Module.unlocked
        if Module:SetUnlocked(on) == false then
            EraUI:Status("Gold Tracker: switch it on first.")
            return
        end
        Label(on)
        EraUI:Status(on and "Gold Tracker: drag the window to move it. Lock, or right-click it, when you're done." or "Gold Tracker: locked.")
    end)
    unlock:HookScript("OnShow", function() Module.watch = Label; Label(Module.unlocked) end)
    unlock.summary = "Drag the window anywhere."
    unlock.searchText = "gold tracker move unlock lock drag position place window"
    local compact = MakeCheck(frame, "Compact View", "goldTrackerCompact", nil, "Only gold per hour, total and time.", false)
    compact.searchText = compact.searchText .. " gold tracker compact small mini fold"
    local summary = MakeCheck(frame, "Logout Summary", "goldTrackerSummary", nil, "Your last session in chat when you log in.", false)
    summary.searchText = summary.searchText .. " gold tracker summary logout login chat session"
    local place = Rows.ButtonRow(frame, "goldTrackerPlace", "Reset Position", "Reset", function()
        Module:ResetPosition()
        EraUI:Status("Gold Tracker: back where it starts.")
    end)
    place.summary = "The window back where it starts."
    place.searchText = "gold tracker position place reset move back window"
end

function Module:Initialize()
    S.events = CreateFrame("Frame")
    S.events:RegisterEvent("PLAYER_ENTERING_WORLD")
    S.events:SetScript("OnEvent", function(_, event, ...)
        if event == "PLAYER_ENTERING_WORLD" then return Entered(...) end
        if not S.running then return end
        local block = C.BLOCKS[event]
        if block then
            S.blocks[block[1]] = block[2]
            if not block[2] then S.shutUntil = Now() + C.SHUT end
            S.bags = BagCounts()
            return
        end
        if HEARD[event] then return HEARD[event](...) end
    end)
    self:Refresh()
end
