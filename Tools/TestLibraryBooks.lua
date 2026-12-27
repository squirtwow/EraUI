-- Library Books (Modules/LibraryBooks.lua, Modules/LibraryBookData.lua)
-- against a small mock game: the data is whole and sane; off by default it
-- makes nothing; each book reads Done (quest done), In bags or Still
-- needed, secret counts skipped; only your side's books are listed; books in
-- your zone come first (Rumi at the Westfall spot when you're there), then
-- needed, in bags, done; Nearest Needed picks the closest needed book on
-- your continent, or the first in your zone with no position; a click hands
-- the book to EraUI's Waypoints when that's on, else prints its spot; the
-- Compass Strip's target goes once the book is in your bags; off, the window
-- closes.
-- Run: & 'C:\AddonDev\_Toolchain\lua-check\node_modules\.bin\fengari.cmd' Tools/TestLibraryBooks.lua
local unpack = unpack or table.unpack
local checks = 0
local function Equal(got, want, what)
    checks = checks + 1
    if got ~= want then error(what .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end

local SECRET = setmetatable({}, {__lt = function() error("compared a secret") end, __le = function() error("compared a secret") end,
    __add = function() error("added a secret") end, __sub = function() error("subtracted a secret") end})
_G.issecretvalue = function(v) return v == SECRET end
_G.GameTooltip = setmetatable({}, {__index = function() error("the game's tooltip must never be used") end})

-- Frames: every method a no-op unless the test needs what it did.
local made, eventFrames = {}, {}
local function New(kind, name, parent)
    local f = {kind = kind, shown = true, scripts = {}, points = {}, text = "", events = {}, name = name, parent = parent}
    setmetatable(f, {__index = function() return function() end end})
    function f:SetScript(event, fn)
        self.scripts[event] = fn
        if event == "OnEvent" then eventFrames[#eventFrames + 1] = self end
    end
    function f:HookScript(event, fn)
        local old = self.scripts[event]
        self.scripts[event] = function(...) if old then old(...) end fn(...) end
    end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:SetShown(on) self.shown = on and true or false end
    function f:IsShown() return self.shown end
    function f:SetText(text) self.text = text end
    function f:GetText() return self.text end
    function f:SetPoint(...) self.points[#self.points + 1] = {...} end
    function f:ClearAllPoints() self.points = {} end
    function f:RegisterEvent(event) self.events[event] = true end
    function f:UnregisterAllEvents() self.events = {} end
    function f:SetSize(w, h) self.w, self.h = w, h end
    function f:SetHeight(h) self.h = h end
    function f:GetHeight() return rawget(self, "h") or 300 end
    function f:CreateFontString() return New("FontString", nil, self) end
    function f:CreateTexture() return New("Texture", nil, self) end
    function f:SetTextColor(r, g, b) self.colour = {r, g, b} end
    made[#made + 1] = f
    if name then _G[name] = f end
    return f
end
_G.CreateFrame = function(kind, name, parent) return New(kind, name, parent) end
_G.UIParent = New("Frame", "UIParent")
_G.UISpecialFrames = {}
_G.GameFontHighlightSmall = {}
local chat = {}

-- The game ------------------------------------------------------------------------------
local G = {side = "Alliance", map = 1436, x = .5, y = .5, done = {}, bags = {}}
_G.UnitFactionGroup = function() return G.side end
_G.C_QuestLog = {IsQuestFlaggedCompleted = function(id) return G.done[id] == true end}
_G.C_Item = {GetItemCount = function(id) return G.bags[id] or 0 end}
-- A flat world: each zone a 1000-yard square, Eastern Kingdoms (1415) and
-- Kalimdor (1414) as two rows of them. North is up the map, west is left.
local KALIMDOR = {[1413] = 1, [1414] = 1, [1439] = 1, [1441] = 1, [1442] = 1, [1443] = 1, [1444] = 1, [1445] = 1, [1446] = 1,
    [1447] = 1, [1448] = 1, [1452] = 1, [1454] = 1}
local ZONES = {[1429] = {0, 0}, [1436] = {0, 1000}, [1431] = {-3000, 0}, [1453] = {1000, 0}}
local function Corner(map)
    local spot = ZONES[map] or {(map % 7) * 1000 + 5000, (map % 5) * 1000 + 5000}
    return spot[1], spot[2]
end
_G.CreateVector2D = function(x, y) return {x = x, y = y} end
_G.C_Map = {
    GetBestMapForUnit = function() return G.map end,
    GetPlayerMapPosition = function(map) if G.x then return {x = G.x, y = G.y} end end,
    GetWorldPosFromMapPos = function(map, spot)
        local north, west = Corner(map)
        return KALIMDOR[map] and 1414 or 1415, {x = north - spot.y * 1000, y = west - spot.x * 1000}
    end,
}

local function Fire(event)
    for _, f in ipairs(eventFrames) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event) end
    end
end

-- EraUI's own bits ----------------------------------------------------------------------
_G.EraUIDB = {enabled = true}
local escaped = 0
local E = {modules = {}, Classic = {CloseOnEscape = function() escaped = escaped + 1 end}}
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return EraUIDB[key] end
function E:SetSetting(key, value) EraUIDB[key] = value end
function E:Print(text) chat[#chat + 1] = tostring(text) end
local said = {}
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
-- EraUI's Waypoints: only its /way line is used.
local ways = {}
E.modules.Waypoints = {Command = function(text) ways[#ways + 1] = text end}
local function Load(name) assert(loadfile("Modules/" .. name .. ".lua"))("EraUI", E); return E.modules[name] end
Load("WindowKit")
assert(loadfile("Modules/LibraryBookData.lua"))("EraUI", E)
local M = Load("LibraryBooks")
local D = E.LibraryBookData

local function Find(name)
    for _, book in ipairs(D.books) do if book.name == name then return book end end
    error("no book " .. name)
end

-- The data ------------------------------------------------------------------------------
Equal(#D.books, 39, "39 books: the 38 on the Forever guide and the Feralas one")
local items, quests, horde, alliance = {}, {}, 0, 0
for _, book in ipairs(D.books) do
    local fine = type(book.name) == "string" and type(book.zone) == "string" and type(book.map) == "number" and book.map >= 1413 and book.map <= 1458
        and type(book.x) == "number" and book.x > 0 and book.x < 100 and type(book.y) == "number" and book.y > 0 and book.y < 100
        and type(book.item) == "number" and not items[book.item] and (book.quest == nil or not quests[book.quest])
    Equal(fine, true, "book whole and its item and quest its own: " .. tostring(book.name))
    Equal(book.name:find("\226\128", 1, true), nil, "plain dashes and quotes only: " .. book.name)
    items[book.item] = true
    if book.quest then quests[book.quest] = true end
    if book.faction == "Horde" then horde = horde + 1 elseif book.faction == "Alliance" then alliance = alliance + 1 end
end
Equal(horde .. " " .. alliance, "3 3", "three books for each side only")
Equal(Find("The Liminal and the Arcane").quest, nil, "the Feralas book has no known quest")
Equal(#D.milestones .. " " .. D.milestones[4].books .. " " .. D.milestones[4].quest, "4 35 84394", "milestones at 10, 20, 25, 35")
Equal(D.librarians.Alliance.map .. " " .. D.librarians.Horde.map, "1453 1458", "Stormwind and Undercity librarians")

-- Off by default ----------------------------------------------------------------------
M:Initialize()
Equal(tostring(M:Open()) .. " " .. tostring(_G.EraUILibraryBooks), "false nil", "off: no window")
EraUIDB.libraryBooks = true
M:Refresh()

-- Status --------------------------------------------------------------------------------
local theo = Find("Archmage Theocritus' Research Journal")
Equal(M.Status(theo), "need", "neither done nor in bags: still needed")
G.bags[theo.item] = 1
Equal(M.Status(theo), "bags", "in your bags")
G.done[theo.quest] = true
Equal(M.Status(theo), "done", "handed in: done")
G.done[theo.quest], G.bags[theo.item] = nil, SECRET
Equal(M.Status(theo), "need", "a secret count is skipped, no error")
G.bags[theo.item] = nil

-- Your side's books ---------------------------------------------------------------------
Equal(#M.Books(), 36, "Alliance: 36 books")
for _, book in ipairs(M.Books()) do Equal(book.faction ~= "Horde", true, "no Horde book for the Alliance: " .. book.name) end
G.side = "Horde"
Equal(#M.Books(), 36, "Horde: 36 books")
G.side = "Alliance"

-- Sorting: Westfall first, the Westfall Rumi spot; then needed, bags, done --------------
local bewitch, rumi = Find("Bewitchments and Glamours"), Find("Rumi of Gnomeregan: The Collected Works")
G.done[bewitch.quest] = true
local entries = M.Entries()
Equal(entries[1].book.name .. " | " .. entries[1].spot.zone, rumi.name .. " | Westfall", "here first: Rumi, at its Westfall spot")
Equal(entries[2].book.name .. " " .. entries[2].status, bewitch.name .. " done", "then the done Westfall book")
Equal(entries[3].here, false, "then the rest")
Equal(entries[3].status, "need", "the rest: needed first")
G.bags[Find("Ka-Boom!").item] = 2
entries = M.Entries()
local seen, order = {}, {}
for i = 3, #entries do
    local s = entries[i].status
    if not seen[s] then seen[s] = true; order[#order + 1] = s end
end
Equal(table.concat(order, " "), "need bags", "away from here: needed, then in bags (none done)")
local done, total, bags = M.Count(entries)
Equal(done .. " / " .. total .. " " .. bags, "1 / 36 1", "one done of 36, one in bags")
G.map = 1429
Equal(M.Entries()[1].book.name, theo.name, "in Elwynn: Theocritus first")
Equal(M.Entries()[2].spot.zone ~= "Elwynn Forest", true, "only one Elwynn book")
local inLoch = false
G.map = 1432
for i = 1, 2 do if M.Entries()[i].book == rumi and M.Entries()[i].spot.zone == "Loch Modan" then inLoch = true end end
Equal(inLoch, true, "in Loch Modan: Rumi at its Loch Modan spot")

-- Nearest needed ------------------------------------------------------------------------
G.map, G.x, G.y = 1429, .6, .7
local book, spot, yards = M.Nearest()
Equal(book.name, theo.name, "in Elwynn by the tower: Theocritus is nearest")
Equal(yards < 100, true, "and close")
G.done[theo.quest] = true
book, spot = M.Nearest()
Equal(book.name, rumi.name, "Theocritus done: Rumi's Westfall spot, the next zone down, is nearest")
Equal(spot.zone, "Westfall", "at its Westfall spot")
Equal(KALIMDOR[spot.map], nil, "never a book on the other continent")
G.done[rumi.quest] = true
G.map, G.x = 1436, nil
book = M.Nearest()
Equal(book and book.name, nil, "no position, nothing needed in Westfall (Bewitchments done, Rumi done): nothing")
G.done[bewitch.quest] = nil
Equal(M.Nearest().name, bewitch.name, "no position: the first needed book in this zone")
G.done[rumi.quest], G.done[theo.quest] = nil, nil
G.x, G.y = .5, .5

-- Looking for a book --------------------------------------------------------------------
EraUIDB.wayCommand = true
Equal(M:SetTarget(theo), "waypoint", "Waypoints on: the book goes to it")
Equal(ways[1], "#1429 65.4 70.1 Archmage Theocritus' Research Journal", "as a /way line on its map")
local target = M:Target()
Equal(target.map .. " " .. target.x .. " " .. target.y, "1429 0.654 0.701", "the compass target, 0 to 1")
EraUIDB.wayCommand = false
Equal(M:SetTarget(rumi, rumi.also), "chat", "Waypoints off: its spot in chat")
Equal(chat[#chat]:find("Westfall 52.7, 53.8", 1, true) ~= nil, true, "the spot it was given")
Equal(chat[#chat]:find("Waypoints", 1, true) ~= nil, true, "the first time, where to get an arrow")
M:SetTarget(theo)
Equal(chat[#chat]:find("Waypoints", 1, true), nil, "said only once")
G.bags[theo.item] = 1
Equal(M:Target(), nil, "the book in your bags: no target any more")
G.bags[theo.item] = nil
Equal(M:TargetLibrarian(), true, "the librarian")
Equal(chat[#chat]:find("Garion Wendell: Stormwind City 49.0, 86.4", 1, true) ~= nil, true, "Alliance: Garion Wendell")
Equal(M:Target().name, "Garion Wendell", "the librarian stays the target")

-- The window ----------------------------------------------------------------------------
G.map = 1436
Equal(M:Open(), true, "on: the window opens")
local f = _G.EraUILibraryBooks
Equal(f.shown, true, "shown")
Equal(escaped, 1, "Escape closes it (through the kit)")
local count
for _, x in ipairs(made) do if x.parent == f and type(x.text) == "string" and x.text:find("^%d+ / %d+") then count = x.text end end
Equal(count, "0 / 36  |cff66dd66(1 in bags)|r", "the count, with what's in your bags")
local row
for _, x in ipairs(made) do if x.kind == "Button" and rawget(x, "entry") and x.shown then row = row or x end end
Equal(row.entry.book.name, bewitch.name, "the top row: a Westfall book, by name")
EraUIDB.wayCommand = true
row.scripts.OnClick(row, "LeftButton")
Equal(ways[#ways], "#1436 45.4 70.5 Bewitchments and Glamours", "a click looks for that book")
local second
for _, x in ipairs(made) do if x.kind == "Button" and rawget(x, "entry") and rawget(x, "index") == 2 then second = x end end
second.scripts.OnClick(second, "LeftButton")
Equal(ways[#ways], "#1436 52.7 53.8 Rumi of Gnomeregan: The Collected Works", "Rumi: looked for at the spot shown, Westfall's")
G.bags[bewitch.item] = 1
Fire("BAG_UPDATE_DELAYED")
for _, x in ipairs(made) do if x.parent == f and type(x.text) == "string" and x.text:find("^%d+ / %d+") then count = x.text end end
Equal(count, "0 / 36  |cff66dd66(2 in bags)|r", "a book picked up: the window catches up")
local nearest
for _, x in ipairs(made) do if x.kind == "Button" and x.text == "Nearest Needed" then nearest = x end end
nearest.scripts.OnClick(nearest)
Equal(ways[#ways]:find("Rumi", 1, true) ~= nil, true, "Nearest Needed: Rumi, right here")

-- Off -----------------------------------------------------------------------------------
EraUIDB.libraryBooks = false
M:Refresh()
Equal(tostring(f.shown) .. " " .. tostring(M:Target()) .. " " .. tostring(next(M:Frame() and eventFrames[1].events or {})), "false nil nil",
    "off: the window closes, no target, no events")
Equal(M:Open(), false, "off: won't open")

print("Library Books checks passed: " .. checks .. " assertions.")
