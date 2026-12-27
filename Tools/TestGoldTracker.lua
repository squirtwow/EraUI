-- Gold Tracker (Modules/GoldTracker.lua) against a small mock game: off by
-- default it makes nothing; on, coins looted and quest gold add up (never
-- twice), looted items are valued and sorted into tabs, the auction price
-- after the 5% cut against the vendor's picks where an item sells better,
-- junk always goes at the vendor price, bag changes with a merchant, mailbox
-- or bank open are ignored, gold and XP per hour come out right, Pause stops
-- counting, Reset starts again, secret values are skipped without errors,
-- the logout summary is kept and printed at the next login (not a reload),
-- and the "-" button folds the window.
-- Run: & 'C:\AddonDev\_Toolchain\lua-check\node_modules\.bin\fengari.cmd' Tools/TestGoldTracker.lua
local checks = 0
local function Equal(got, want, what)
    checks = checks + 1
    if got ~= want then error(what .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end

-- A secret: any maths or comparing on it errors, as Forever's do.
local SECRET = setmetatable({}, {__lt = function() error("compared a secret") end, __le = function() error("compared a secret") end,
    __add = function() error("added a secret") end, __sub = function() error("subtracted a secret") end,
    __concat = function() error("joined a secret") end})
_G.issecretvalue = function(v) return v == SECRET end
_G.SendChatMessage = function() error("chat must never be sent") end

-- Frames: every method a no-op unless the test needs what it did.
local made, eventFrames = {}, {}
local function New(kind, name, parent)
    local f = {kind = kind, shown = true, scripts = {}, points = {}, text = "", events = {}, name = name, parent = parent}
    setmetatable(f, {__index = function() return function() end end})
    function f:SetScript(event, fn)
        self.scripts[event] = fn
        if event == "OnEvent" then eventFrames[#eventFrames + 1] = self end
    end
    function f:GetScript(event) return self.scripts[event] end
    function f:HookScript(event, fn)
        local old = self.scripts[event]
        self.scripts[event] = function(...) if old then old(...) end fn(...) end
    end
    function f:Show()
        local was = self.shown
        self.shown = true
        if not was and self.scripts.OnShow then self.scripts.OnShow(self) end
    end
    function f:Hide()
        local was = self.shown
        self.shown = false
        if was and self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    function f:SetShown(on) if on then self:Show() else self:Hide() end end
    function f:IsShown() return self.shown end
    function f:SetText(text) self.text = text end
    function f:GetText() return self.text end
    function f:GetStringWidth() return #tostring(self.text) * 6 end
    function f:SetPoint(...) self.points[#self.points + 1] = {...} end
    function f:ClearAllPoints() self.points = {} end
    function f:RegisterEvent(event) self.events[event] = true end
    function f:UnregisterAllEvents() self.events = {} end
    function f:SetSize(w, h) self.w, self.h = w, h end
    function f:SetHeight(h) self.h = h end
    function f:GetHeight() return self.h or 0 end
    function f:CreateFontString() return New("FontString", nil, self) end
    function f:CreateTexture() return New("Texture", nil, self) end
    function f:GetLeft() return self.left end
    function f:GetTop() return self.top end
    made[#made + 1] = f
    if name then _G[name] = f end
    return f
end
_G.CreateFrame = function(kind, name, parent) return New(kind, name, parent) end
_G.UIParent = New("Frame", "UIParent")
function UIParent:GetHeight() return 768 end
_G.UISpecialFrames = {}
_G.GameFontHighlightSmall = {}
local chat = {}
_G.DEFAULT_CHAT_FRAME = {AddMessage = function(_, text) chat[#chat + 1] = text end}

-- The game ------------------------------------------------------------------------------
local G = {money = 10000, xp = 1000, xpMax = 5000, level = 20, clock = 1000000, now = 100, guid = "Player-1-A", name = "Squirt"}
_G.GetMoney = function() return G.money end
_G.UnitXP = function() return G.xp end
_G.UnitXPMax = function() return G.xpMax end
_G.UnitLevel = function() return G.level end
_G.GetMaxPlayerLevel = function() return 60 end
_G.UnitGUID = function() return G.guid end
_G.UnitName = function() return G.name end
_G.time = function() return G.clock end
_G.GetTime = function() return G.now end
_G.UnitFactionGroup = function() return "Horde" end
_G.GetRealmName = function() return "Realm" end
_G.Enum = {LootSlotType = {None = 0, Item = 1, Money = 2}}

local ITEMS = { -- name, quality, vendor price, class
    [101] = {"Linen Cloth", 1, 10, 7}, [102] = {"Rusty Sword", 2, 500, 2}, [103] = {"Minor Potion", 1, 25, 0},
    [104] = {"Broken Tooth", 0, 40, 15}, [105] = {"Odd Rune", 1, 0, 12},
}
local function Link(id) return "|cffffffff|Hitem:" .. id .. "::::|h[" .. ITEMS[id][1] .. "]|h|r" end
local asked = {}
_G.C_Item = {
    GetItemInfo = function(id)
        local info = ITEMS[id]
        if not info then return end
        return info[1], Link(id), info[2], 10, 1, "", "", 20, "", 134400, info[3], info[4]
    end,
    RequestLoadItemDataByID = function(id) asked[id] = true end,
}

-- One bag of stacks.
local bag = {}
local function Give(id, n)
    for _, stack in ipairs(bag) do
        if stack.itemID == id then stack.stackCount = stack.stackCount + n; return end
    end
    bag[#bag + 1] = {itemID = id, stackCount = n}
end
_G.C_Container = {
    GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end,
    GetContainerItemInfo = function(b, slot) return b == 0 and bag[slot] or nil end,
}

-- The loot window: {kind, link, quantity} a slot.
local loot = {}
_G.GetNumLootItems = function() return #loot end
_G.GetLootSlotType = function(slot) return loot[slot][1] end
_G.GetLootSlotLink = function(slot) return loot[slot][2] end
_G.GetLootSlotInfo = function(slot) return 134400, "thing", loot[slot][3] end

local function Fire(event, ...)
    for _, f in ipairs(eventFrames) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end

-- EraUI's own bits ----------------------------------------------------------------------
_G.EraUIDB = {enabled = true, goldTrackerSummary = true}
local said = {}
local function NewEraUI()
    local E = {modules = {}, Classic = {CloseOnEscape = function() end}}
    function E:RegisterModule(name, module) self.modules[name] = module end
    function E:GetSetting(key) return EraUIDB[key] end
    function E:SetSetting(key, value) EraUIDB[key] = value end
    function E:SaveSettings() end
    function E:Print(text) DEFAULT_CHAT_FRAME:AddMessage("EraUI: " .. tostring(text)) end
    function E:Status(text) said[#said + 1] = text end
    E.Look = {
        Build = function(kind, parent, _, setup)
            local f = New(kind, setup.name, parent)
            if setup.size then f:SetSize(setup.size[1], setup.size[2]) end
            if setup.hidden then f.shown = false end
            return f
        end,
        PanelButton = function(parent, text) local f = New("Button", nil, parent); f.text = text; return f end,
        ShowTip = function() end, HideTip = function() end,
    }
    return E
end
local E = NewEraUI()
local function Load(E2, name) assert(loadfile("Modules/" .. name .. ".lua"))("EraUI", E2); return E2.modules[name] end
Load(E, "WindowKit")
Load(E, "AuctionPrices")
local M = Load(E, "GoldTracker")
EraUIDB.auctionPrices = {["Realm Horde"] = {price = {[101] = 100, [102] = 400, [104] = 1000}, day = {}}}

local function Plain(text) return (tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function Money(delta) G.money = G.money + delta; Fire("PLAYER_MONEY") end
local function Stats() return M:Stats() end

-- Off by default: nothing made, nothing kept ---------------------------------------------
M:Initialize()
Fire("PLAYER_ENTERING_WORLD", true, false)
Money(500)
Equal(tostring(_G.EraUIGoldTracker) .. " " .. tostring(EraUIDB.goldTrackerSession) .. " " .. tostring(M:Open()),
    "nil nil false", "off: no window, no session, won't open")

-- On ----------------------------------------------------------------------------------------
EraUIDB.goldTracker = true
M:Refresh()
local T0 = G.clock
Equal(type(EraUIDB.goldTrackerSession), "table", "on: a session kept")
Equal(Stats().total .. " " .. Stats().change, "0 0", "a new session starts at nothing")

-- Coins: while a loot window is open, a moment after, never otherwise.
loot = {{2, nil, 0}}
Fire("LOOT_READY")
Money(250)
Fire("LOOT_CLOSED")
Equal(Stats().coins, 250, "coins looted from the window")
G.now = G.now + 1
Money(50)
Equal(Stats().coins, 300, "coins just after the window closes still count")
G.now = G.now + 5
Money(1000)
Equal(Stats().coins .. " " .. Stats().change, "300 1300", "other gold isn't loot, but is in the gold change")
Fire("CHAT_MSG_MONEY", SECRET)
Money(20)
Equal(Stats().coins, 320, "a party share (its line never read) counts")
G.now = G.now + 5

-- Quest gold: from the turn-in, and its gold isn't also counted as coins.
Fire("QUEST_TURNED_IN", 123, 500, 2000)
Money(2000)
Equal(Stats().quest .. " " .. Stats().coins, "2000 320", "quest gold counted once")
loot = {}
Fire("LOOT_READY"); Fire("LOOT_CLOSED")
Fire("QUEST_TURNED_IN", 124, 0, 700)
Money(700)
Equal(Stats().quest .. " " .. Stats().coins, "2700 320", "a turn-in right after looting: still not coins")
G.now = G.now + 10

-- Items: each loot slot is expected, counted once it's in your bags.
loot = {{1, Link(101), 4}, {1, Link(102), 1}, {1, Link(103), 2}, {1, Link(104), 1}, {1, Link(105), 1}}
Fire("LOOT_READY")
Fire("LOOT_OPENED") -- (both come for one window)
Give(101, 4); Give(102, 1); Give(103, 2); Give(104, 1); Give(105, 1)
Fire("BAG_UPDATE_DELAYED")
Fire("LOOT_CLOSED")
local items = M:Session().items
Equal(items[101].count .. " " .. items[102].count .. " " .. items[103].count .. " " .. items[104].count .. " " .. items[105].count,
    "4 1 2 1 1", "every looted item counted once")
local function Row(id)
    for _, e in ipairs(M:Entries("all")) do if e.id == id then return e end end
end
local cloth, sword, potion, tooth, rune = Row(101), Row(102), Row(103), Row(104), Row(105)
Equal(cloth.vendor .. " " .. cloth.net .. " " .. cloth.where, "40 380 auction", "4 cloth: 380 at auction after the cut beats 40")
Equal(sword.vendor .. " " .. sword.net .. " " .. sword.where, "500 380 vendor", "the sword: 400 less 5% loses to the vendor's 500")
Equal(potion.vendor .. " " .. tostring(potion.net) .. " " .. potion.where, "50 nil vendor", "no auction price: the vendor")
Equal(tooth.best .. " " .. tooth.where, "40 vendor", "junk at the vendor price, whatever the auction says")
Equal(rune.best .. " " .. tostring(rune.where), "0 nil", "no price anywhere: nothing")
local _, _, where = M.Value(101, 1, {sell = 96, quality = 1})
Equal(where, "vendor", "100 at auction is 95 after the cut: a vendor's 96 wins")
Equal(Stats().loot, 380 + 500 + 50 + 40, "loot value adds the better price of each")
local order = {}
for _, e in ipairs(M:Entries("all")) do order[#order + 1] = e.id end
Equal(table.concat(order, ","), "102,101,103,104,105", "all, best first")
local function Ids(tab)
    local ids = {}
    for _, e in ipairs(M:Entries(tab)) do ids[#ids + 1] = e.id end
    return table.concat(ids, ",")
end
Equal(Ids("mats") .. "|" .. Ids("gear") .. "|" .. Ids("use") .. "|" .. Ids("other") .. "|" .. Ids("junk"),
    "101|102|103|105|104", "each item in its tab")

-- Gains no loot window spoke of (crafting, quests) aren't loot.
Give(101, 3)
Fire("BAG_UPDATE_DELAYED")
Equal(items[101].count, 4, "an item from nowhere isn't loot")

-- With a mailbox, merchant or bank open, and a moment after: never loot.
loot = {{1, Link(101), 2}}
Fire("LOOT_READY"); Fire("LOOT_CLOSED")
for _, pair in ipairs({{"MAIL_SHOW", "MAIL_CLOSED"}, {"MERCHANT_SHOW", "MERCHANT_CLOSED"}, {"BANKFRAME_OPENED", "BANKFRAME_CLOSED"}}) do
    Fire(pair[1])
    Give(101, 1)
    Fire("BAG_UPDATE_DELAYED")
    Equal(items[101].count, 4, pair[1] .. ": its items aren't loot")
    Fire(pair[2])
    Fire("BAG_UPDATE_DELAYED")
    Equal(items[101].count, 4, pair[2] .. ": nor straight after it closes")
end
G.now = G.now + 400
Give(101, 1)
Fire("BAG_UPDATE_DELAYED")
Equal(items[101].count, 4, "an expected item long gone doesn't count later")

-- Gold and XP per hour.
G.clock = T0 + 1800
local total = 320 + 2700 + 970
Equal(Stats().total .. " " .. Stats().perHour, total .. " " .. math.floor(total * 2), "half an hour: per hour is twice the total")
G.xp = 1600; Fire("PLAYER_XP_UPDATE")
G.xp = 4800; Fire("PLAYER_XP_UPDATE")
G.level, G.xp, G.xpMax = 21, 200, 6000; Fire("PLAYER_XP_UPDATE")
Equal(Stats().xp, 3800 + 400, "XP added up over a new level")
G.xp, G.xpMax = 100, 7000; Fire("PLAYER_XP_UPDATE") -- the bar starts again before the level moves
G.level, G.xp = 22, 150; Fire("PLAYER_XP_UPDATE")
local t = Stats()
Equal(t.xp .. " " .. t.xpPerHour, "10150 20300", "a level before its number moves: counted once")
Equal(t.toLevel .. " " .. tostring(t.xpShown), math.floor((7000 - 150) * 3600 / 20300) .. " true", "time to the next level")
G.level = 60
Equal(tostring(Stats().xpShown) .. " " .. tostring(Stats().toLevel), "false nil", "at the top level: no XP lines")
G.level = 22

-- Secrets: skipped, nothing breaks.
G.xp = SECRET
Fire("PLAYER_XP_UPDATE")
Equal(tostring(Stats().xpShown) .. " " .. Stats().xp, "false 10150", "secret XP: hidden, nothing added")
G.xp = 150
local before, cash = Stats().change, G.money
G.money = SECRET
Fire("PLAYER_MONEY")
Fire("QUEST_TURNED_IN", 9, SECRET, SECRET)
loot = {{SECRET, SECRET, SECRET}}
Fire("LOOT_READY"); Fire("LOOT_CLOSED")
G.money = cash -- what it was
Fire("PLAYER_MONEY")
Equal(Stats().change .. " " .. Stats().quest, before .. " 2700", "secret gold, quest money and loot: skipped")
G.now = G.now + 10

-- The window, and the "-" button.
EraUIDB.goldTrackerShown = nil
Equal(M:Open(), true, "opens while on")
local win = _G.EraUIGoldTracker
Equal(tostring(win.shown) .. " " .. tostring(UISpecialFrames[1]), "true EraUIGoldTracker", "shown, and Escape closes it")
local function Shows(text)
    for _, f in ipairs(made) do
        if f.parent == win and f.shown and Plain(f.text) == Plain(text) then return true end
    end
    return false
end
Equal(Shows(M.Coins(total)) and Shows(M.Coins(total * 2)) and Shows("0:30:00"), true, "total, per hour and time shown")
Equal(Plain(M.Coins(123456)) .. "|" .. Plain(M.Coins(-50, true)) .. "|" .. Plain(M.Coins(7, true)), "12g 34s 56c|-50c|+7c", "coins read plainly")
Equal(win.w, 390, "full size")
win.scripts.OnUpdate(win, 1.5) -- a second's repaint
M:SetCompact(true)
Equal(tostring(EraUIDB.goldTrackerCompact) .. " " .. win.w .. " " .. tostring(Shows("Coins looted")) .. " " .. tostring(Shows("Gold per hour")),
    "true 220 false true", "compact: kept, small, only gold per hour, total and time")
M:SetCompact(false)
Equal(win.w .. " " .. tostring(Shows("Coins looted")), "390 true", "back to the full window")

-- Moving it: dragged only while unlocked; the place kept.
win.scripts.OnDragStart(win)
win.left, win.top = 50, 700
win.scripts.OnDragStop(win)
Equal(EraUIDB.goldTrackerPosition, nil, "locked: no drag")
Equal(M:SetUnlocked(true), true, "unlocks")
win.scripts.OnDragStart(win)
win.scripts.OnDragStop(win)
Equal(EraUIDB.goldTrackerPosition.x .. " " .. EraUIDB.goldTrackerPosition.y, "50 -68", "dropped: its place kept")
win.scripts.OnMouseUp(win, "RightButton")
Equal(tostring(M.unlocked), "false", "right-click locks")
M:ResetPosition()
Equal(EraUIDB.goldTrackerPosition, nil, "Reset Position forgets it")

-- Pause: nothing counts, the clock stops; resuming doesn't pick up what came meanwhile.
M:SetPaused(true)
local held = Stats()
G.clock = G.clock + 600
loot = {{2, nil, 0}, {1, Link(103), 1}}
Fire("LOOT_READY")
Money(999)
Give(103, 1)
Fire("BAG_UPDATE_DELAYED")
Fire("LOOT_CLOSED")
Fire("QUEST_TURNED_IN", 7, 0, 400)
G.xp = 900; Fire("PLAYER_XP_UPDATE")
local now = Stats()
Equal(now.time .. " " .. now.coins .. " " .. now.quest .. " " .. now.change .. " " .. now.xp .. " " .. M:Session().items[103].count,
    held.time .. " " .. held.coins .. " " .. held.quest .. " " .. held.change .. " " .. held.xp .. " 2", "paused: nothing counted")
Equal(Shows("Resume"), true, "the button says Resume")
M:SetPaused(false)
G.now = G.now + 10
Money(10)
G.clock = G.clock + 60
Equal(Stats().change .. " " .. Stats().time, (held.change + 10) .. " " .. (held.time + 60), "resumed: only what comes after")

-- Reset: a fresh start.
M:Reset()
Equal(Stats().total .. " " .. Stats().time .. " " .. Stats().change .. " " .. #M:Entries("all"), "0 0 0 0", "reset: all back to nothing")
Money(5)
Equal(Stats().change, 5, "after a reset, counted from there")

-- Logout summary: kept at logout, printed at the next login, not on a reload.
loot = {{2, nil, 0}}
Fire("LOOT_READY"); Money(12345); Fire("LOOT_CLOSED")
G.now = G.now + 10
G.clock = G.clock + 3600
Fire("PLAYER_LOGOUT")
local kept = EraUIDB.goldTrackerLastSummary
Equal(type(kept) == "table" and Plain(kept.lines[1]):find("1h 00m. Total 1g 23s 45c", 1, true) ~= nil, true, "the summary kept at logout")

local function Relog(login, reload)
    for _, f in ipairs(eventFrames) do f.events = {} end -- the old load is gone
    eventFrames = {}
    local E2 = NewEraUI()
    E2.WindowKit, E2.modules.AuctionPrices = E.WindowKit, E.modules.AuctionPrices
    local M2 = Load(E2, "GoldTracker")
    M2:Initialize()
    Fire("PLAYER_ENTERING_WORLD", login, reload)
    return M2
end
chat = {}
M = Relog(false, true)
Equal(#chat .. " " .. tostring(EraUIDB.goldTrackerLastSummary) .. " " .. M:Stats().coins .. " " .. M:Stats().time,
    "0 nil 12345 3600", "a reload: no summary, the session carries on")
Fire("PLAYER_LOGOUT")
chat = {}
M = Relog(true, false)
Equal(#chat >= 2 and chat[1]:find("Gold Tracker, last session (Squirt): 1h 00m", 1, true) ~= nil, true, "a fresh login prints the summary in your chat")
Equal(tostring(EraUIDB.goldTrackerLastSummary) .. " " .. M:Stats().coins .. " " .. M:Stats().time, "nil 0 0", "and starts a new session")
EraUIDB.goldTrackerSummary = false
loot = {{2, nil, 0}}
Fire("LOOT_READY"); Money(100); Fire("LOOT_CLOSED")
Fire("PLAYER_LOGOUT")
Equal(EraUIDB.goldTrackerLastSummary, nil, "Logout Summary off: nothing kept")
EraUIDB.goldTrackerSummary = true

-- Off: hidden (it reopens when switched back on), counting nothing.
M:Open()
EraUIDB.goldTracker = false
M:Refresh()
G.now = G.now + 10
local coins = M:Stats().coins
loot = {{2, nil, 0}}
Fire("LOOT_READY"); Money(77); Fire("LOOT_CLOSED")
Equal(tostring(_G.EraUIGoldTracker.shown) .. " " .. M:Stats().coins .. " " .. tostring(EraUIDB.goldTrackerShown) .. " " .. tostring(M:Open()),
    "false " .. coins .. " true false", "off: hidden, nothing counted, can't open")
EraUIDB.goldTracker = true
M:Refresh()
Equal(_G.EraUIGoldTracker.shown, true, "on again: open as it was")

-- The /era rows build.
local keys = {}
local function Row2(_, key) local r = New("Frame"); r.searchText = ""; r.button = {label = New("FontString")}; keys[#keys + 1] = key; return r end
E.SettingsRows = {ButtonRow = function(_, key) return Row2(nil, key) end}
local function MakeCheck(_, _, key) return Row2(nil, key) end
M = E.modules.GoldTracker
M:BuildRows(New("Frame"), MakeCheck)
Equal(table.concat(keys, ","), "goldTracker,goldTrackerOpen,goldTrackerUnlock,goldTrackerCompact,goldTrackerSummary,goldTrackerPlace",
    "the /era rows")

print("Gold Tracker checks passed: " .. checks .. " assertions.")
