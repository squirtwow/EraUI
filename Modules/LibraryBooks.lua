local _, EraUI = ...
-- Library Books (/era > Map & Minimap > Library books, Squirt's idea, 27 Dec
-- 2026): a window listing every library book your side's librarian takes
-- (Garion Wendell in Stormwind, Owen Thadd in Undercity), each marked Done
-- (its hand-in quest is done), In bags or Still needed, with its zone and
-- spot. Books in the zone you're in come first. Click one and it becomes
-- your waypoint (EraUI's Waypoints, when that's on; else its spot goes to
-- your chat), and the Compass Strip marks it. Nearest Needed picks the
-- closest book you still need on your continent.
--
-- The books themselves are in Modules/LibraryBookData.lua. Only quest and
-- bag counts are read; nothing of the game's is changed or hooked, and the
-- game's tooltip is never used.
local Module = {}
EraUI:RegisterModule("LibraryBooks", Module)

local Kit = EraUI.WindowKit
local C = {NAME = "EraUILibraryBooks", W = 440, H = 470, ROW = 30,
    RANK = {need = 1, bags = 2, done = 3},
    WORDS = {need = "Still needed", bags = "In bags", done = "Done"},
    COLOURS = {need = {1, 1, 1}, bags = {.4, .87, .4}, done = {.5, .5, .5}}}
local S = {} -- frame, list, count, hand, events, target, told

local function Enabled() return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("libraryBooks") == true end

local function Number(value)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == "number" and value == value then return value end
end
local function Pass(fine, ...) if fine then return ... end end
local function Ask(fn, ...)
    if type(fn) == "function" then return Pass(pcall(fn, ...)) end
end

local function Data() return EraUI.LibraryBookData or {books = {}, librarians = {}} end
local function Side()
    local side = Ask(UnitFactionGroup, "player")
    if side == "Alliance" or side == "Horde" then return side end
end

-- The books your side's librarian takes.
function Module.Books()
    local side, mine = Side(), {}
    for _, book in ipairs(Data().books) do
        if not book.faction or not side or book.faction == side then mine[#mine + 1] = book end
    end
    return mine
end

-- "done", "bags" or "need".
function Module.Status(book)
    if book.quest and C_QuestLog and Ask(C_QuestLog.IsQuestFlaggedCompleted, book.quest) == true then return "done" end
    local count = Number(Ask(C_Item and C_Item.GetItemCount or GetItemCount, book.item))
    if count and count > 0 then return "bags" end
    return "need"
end

-- Where you are: the map, then the continent and yards north and west.
local function World(map, x, y)
    local spot = CreateVector2D and CreateVector2D(x, y) or {x = x, y = y}
    local continent, place = Ask(C_Map and C_Map.GetWorldPosFromMapPos, map, spot)
    if not Number(continent) or type(place) ~= "table" then return end
    local north, west = Number(place.x), Number(place.y)
    if north and west then return continent, north, west end
end
local function Here()
    local map = Number(Ask(C_Map and C_Map.GetBestMapForUnit, "player"))
    if not map then return end
    local place = Ask(C_Map.GetPlayerMapPosition, map, "player")
    local x, y = type(place) == "table" and Number(place.x), type(place) == "table" and Number(place.y)
    if x and y then return map, World(map, x, y) end
    return map
end

-- The book's spot in this zone when it has one here, else its first.
local function SpotIn(book, map)
    if book.also and book.also.map == map and book.map ~= map then return book.also end
    return book
end

-- Every book: {book, spot, status, here}, books here first, then still
-- needed, in bags, done, then by zone and name.
function Module.Entries()
    local map = Here()
    local entries = {}
    for _, book in ipairs(Module.Books()) do
        local spot = SpotIn(book, map)
        entries[#entries + 1] = {book = book, spot = spot, status = Module.Status(book), here = map ~= nil and spot.map == map}
    end
    table.sort(entries, function(a, b)
        if a.here ~= b.here then return a.here end
        if a.status ~= b.status then return C.RANK[a.status] < C.RANK[b.status] end
        if a.spot.zone ~= b.spot.zone then return a.spot.zone < b.spot.zone end
        return a.book.name < b.book.name
    end)
    return entries
end

-- Done, how many in all, and how many in your bags.
function Module.Count(entries)
    local done, bags = 0, 0
    entries = entries or Module.Entries()
    for _, entry in ipairs(entries) do
        if entry.status == "done" then done = done + 1 elseif entry.status == "bags" then bags = bags + 1 end
    end
    return done, #entries, bags
end

-- The closest book you still need on your continent: book, spot, yards. With
-- no position (some places won't give one), the first one needed in this zone.
function Module.Nearest()
    local map, continent, north, west = Here()
    local best, bestSpot, near
    for _, book in ipairs(Module.Books()) do
        if Module.Status(book) == "need" then
            for _, spot in ipairs({book, book.also}) do
                if continent then
                    local there, toNorth, toWest = World(spot.map, spot.x / 100, spot.y / 100)
                    if there == continent then
                        local yards = math.sqrt((toNorth - north) ^ 2 + (toWest - west) ^ 2)
                        if not near or yards < near then best, bestSpot, near = book, spot, yards end
                    end
                elseif map and spot.map == map and not best then
                    best, bestSpot = book, spot
                end
            end
        end
    end
    return best, bestSpot, near
end

-- The book (or librarian) being looked for, as the Compass Strip reads it:
-- {map, x, y (0 to 1), name}. Gone once that book is in your bags or done.
function Module:Target()
    local target = S.target
    if not (target and Enabled()) then return nil end
    if target.book and Module.Status(target.book) ~= "need" then
        S.target = nil
        return nil
    end
    return target
end

-- Looks for a book (or the librarian): EraUI's waypoint when Waypoints is
-- on, else its spot in your chat. "waypoint" or "chat".
function Module:SetTarget(book, spot)
    spot = spot or book
    S.target = {map = spot.map, x = spot.x / 100, y = spot.y / 100, name = book.name, book = book.item and book or nil}
    local way = EraUI.modules and EraUI.modules.Waypoints
    if way and type(way.Command) == "function" and EraUI:GetSetting("wayCommand") == true then
        way.Command(("#%d %.1f %.1f %s"):format(spot.map, spot.x, spot.y, book.name))
        return "waypoint"
    end
    local tip = ""
    if not S.told then
        S.told = true
        tip = " Turn on Waypoints in /era > Map & Minimap for an arrow."
    end
    EraUI:Print(("%s: %s %.1f, %.1f.%s"):format(book.name, spot.zone, spot.x, spot.y, tip))
    return "chat"
end

function Module:TargetNearest()
    local book, spot = Module.Nearest()
    if not book then
        EraUI:Print("Library Books: no book you still need on this continent.")
        return false
    end
    self:SetTarget(book, spot)
    return true
end

function Module:TargetLibrarian()
    local librarian = Data().librarians[Side() or ""]
    if not librarian then return false end
    self:SetTarget(librarian)
    return true
end

-- The window ------------------------------------------------------------------------------

local function BuildRow(row)
    row.name = Kit.Text(row, "GameFontHighlightSmall")
    row.name:SetPoint("TOPLEFT", 6, -3)
    row.name:SetPoint("RIGHT", row, "RIGHT", -96, 0)
    row.where = Kit.Text(row, "GameFontDisableSmall")
    row.where:SetPoint("TOPLEFT", 6, -16)
    row.where:SetPoint("RIGHT", row, "RIGHT", -96, 0)
    row.status = Kit.Text(row, "GameFontHighlightSmall")
    row.status:SetJustifyH("RIGHT")
    row.status:SetWidth(90)
    row.status:SetPoint("RIGHT", -4, 0)
end

local function PaintRow(row, entry)
    local colour = C.COLOURS[entry.status]
    row.name:SetText(entry.book.name)
    row.name:SetTextColor(colour[1], colour[2], colour[3])
    row.where:SetText(("%s  %.1f, %.1f"):format(entry.spot.zone, entry.spot.x, entry.spot.y))
    row.status:SetText(C.WORDS[entry.status])
    row.status:SetTextColor(colour[1], colour[2], colour[3])
end

local function ClickRow(entry) Module:SetTarget(entry.book, entry.spot) end

function Module:Paint()
    if not (S.frame and S.frame:IsShown()) then return end
    local entries = Module.Entries()
    local done, total, bags = Module.Count(entries)
    S.count:SetText(("%d / %d"):format(done, total) .. (bags > 0 and ("  |cff66dd66(%d in bags)|r"):format(bags) or ""))
    local librarian = Data().librarians[Side() or ""]
    S.hand:SetText(librarian and ("Hand in to %s, %s %.0f, %.0f."):format(librarian.name, librarian.zone, librarian.x, librarian.y) or "")
    S.list:Fill(entries, true)
end

local function Build()
    if S.frame then return end
    local f = Kit.Window(C.NAME, C.W, C.H, "Library Books")
    S.frame = f
    S.count = Kit.Text(f, "GameFontNormal", Kit.WHITE)
    S.count:SetJustifyH("RIGHT")
    S.count:SetPoint("TOPRIGHT", -34, -12)
    S.hand = Kit.Text(f, "GameFontDisableSmall")
    S.hand:SetPoint("TOPLEFT", 14, -32)
    S.list = Kit.List(f, C.ROW, BuildRow, PaintRow, ClickRow)
    S.list:SetPoint("TOPLEFT", 12, -50)
    S.list:SetPoint("BOTTOMRIGHT", -12, 44)
    local nearest = Kit.Button(f, "Nearest Needed", 130, function() Module:TargetNearest() end)
    nearest:SetPoint("BOTTOMLEFT", 12, 12)
    local librarian = Kit.Button(f, "Librarian", 100, function() Module:TargetLibrarian() end)
    librarian:SetPoint("LEFT", nearest, "RIGHT", 6, 0)
    local hint = Kit.Text(f, "GameFontDisableSmall")
    hint:SetPoint("BOTTOMRIGHT", -14, 18)
    hint:SetText("Click a book to look for it.")
end

-- Opens the window (true), or false while it's off.
function Module:Open()
    if not Enabled() then return false end
    Build()
    S.frame:Show()
    self:Paint()
    return true
end
function Module:Close() if S.frame then S.frame:Hide() end end
function Module:Toggle()
    if S.frame and S.frame:IsShown() then self:Close() else self:Open() end
end
function Module:Frame() return S.frame end

-- On and off ------------------------------------------------------------------------------

local EVENTS = {"BAG_UPDATE_DELAYED", "QUEST_TURNED_IN", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD"}

function Module:Refresh()
    if not S.events then return end
    S.events:UnregisterAllEvents()
    if not Enabled() then
        S.target = nil
        return self:Close()
    end
    for _, event in ipairs(EVENTS) do pcall(S.events.RegisterEvent, S.events, event) end
    self:Paint()
end

-- The rows in /era (Core/Settings.lua calls this with its tick maker): the
-- switch, then Book List, shown while it's on.
function Module:BuildRows(frame, MakeCheck)
    local Rows = EraUI.SettingsRows
    local switch = MakeCheck(frame, "Library Books", "libraryBooks", nil, "A list of the library books: which you have and where the rest are.", false)
    switch.searchText = switch.searchText .. " library book books librarian tome mage research collect garion wendell owen thadd"
    local open = Rows.ButtonRow(frame, "libraryBooksOpen", "Book List", "Open", function()
        if not Module:Open() then EraUI:Status("Library Books: switch it on first.") end
    end)
    open.summary = "Shows the list of books."
    open.searchText = "library books open list window"
end

function Module:Initialize()
    S.events = CreateFrame("Frame")
    S.events:SetScript("OnEvent", function() Module:Paint() end)
    self:Refresh()
end
