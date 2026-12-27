local _, EraUI = ...
-- Compass Strip (/era > Map & Minimap > Compass strip, Squirt's idea, 27 Dec
-- 2026): a thin compass across the top of the screen, N, NE, E and the rest
-- sliding past as you turn, half the circle in view. A gold mark shows where
-- you're headed, with how many yards: your EraUI waypoint first, else the
-- game's own map pin while it's tracked, else the next step of the quest you
-- track, else the library book you picked (Modules/LibraryBooks.lua). The
-- mark hides when that's on another continent; past the edge of the strip it
-- waits, dimmed, at the side to turn to. Where the game won't say which way
-- you face (some instances), the strip fades out.
--
-- Bearings come from map spots turned into world yards on the same
-- continent (C_Map.GetWorldPosFromMapPos), as Waypoints does for its arrow.
-- Only reads; nothing of the game's is changed or hooked.
local Module = {}
EraUI:RegisterModule("CompassStrip", Module)

local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local SOLID = "Interface\\Buttons\\WHITE8X8"
local TAU = math.pi * 2
local atan2 = math.atan2 or math.atan
local C = {HEIGHT = 26, TOP = -12, STEP = .05, FADE = 4,
    WIDTHS = {narrow = 320, medium = 480, wide = 680}, IDS = {"narrow", "medium", "wide"}, NAMES = {"Narrow", "Medium", "Wide"},
    LETTERS = {"N", "NE", "E", "SE", "S", "SW", "W", "NW"}, TICKS = 24}
local S = {alpha = 0, since = 0} -- frame, ticks, letters, mark, yards, box, hint, dragging, shown

local function Number(value)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == "number" and value == value and math.abs(value) ~= math.huge then return value end
end
local function Pass(fine, ...) if fine then return ... end end
local function Ask(fn, ...)
    if type(fn) == "function" then return Pass(pcall(fn, ...)) end
end
local function Enabled() return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("compassStrip") == true end

local function Width()
    return C.WIDTHS[EraUI:GetSetting("compassStripWidth")] or C.WIDTHS.medium
end

-- An angle into -pi to pi.
function Module.Wrap(angle)
    angle = angle % TAU
    if angle > math.pi then angle = angle - TAU end
    return angle
end

-- Which way you face, clockwise from north (the game's facing turns the
-- other way), or nil.
function Module.Heading(facing)
    facing = Number(facing)
    if not facing then return nil end
    return (-facing) % TAU
end

-- How far right of the middle (left when below 0) something at bearing
-- (clockwise from north) sits on a strip this wide, and whether it's in view.
function Module.Offset(bearing, heading, width)
    local turn = Module.Wrap(bearing - heading)
    local half = width / 2
    local x = turn / math.pi * width -- half the circle across the strip
    if x > half then return half, false end
    if x < -half then return -half, false end
    return x, true
end

-- Bearing (clockwise from north) and yards from one world spot to another
-- (the game's world spots are yards north and west).
function Module.Bearing(fromNorth, fromWest, toNorth, toWest)
    local up, left = toNorth - fromNorth, toWest - fromWest
    return (-atan2(left, up)) % TAU, math.sqrt(up * up + left * left)
end

local function World(map, x, y)
    local spot = CreateVector2D and CreateVector2D(x, y) or {x = x, y = y}
    local continent, place = Ask(C_Map and C_Map.GetWorldPosFromMapPos, map, spot)
    if not Number(continent) or type(place) ~= "table" then return end
    local north, west = Number(place.x), Number(place.y)
    if north and west then return continent, north, west end
end

local function Here()
    local map = Number(Ask(C_Map and C_Map.GetBestMapForUnit, "player"))
    local place = map and Ask(C_Map.GetPlayerMapPosition, map, "player")
    if type(place) ~= "table" then return end
    local x, y = Number(place.x), Number(place.y)
    if x and y then return World(map, x, y) end
end

-- Where to point: {map, x, y (0 to 1)}, or nil.
local function Spot(map, x, y)
    map, x, y = Number(map), Number(x), Number(y)
    if map and x and y then return {map = map, x = x, y = y} end
end
function Module.Target()
    -- EraUI's waypoint (Modules/Waypoints.lua keeps the one it points at last).
    if EraUI:GetSetting("wayCommand") == true then
        local list = type(EraUIClassicCharDB) == "table" and EraUIClassicCharDB.waypoints
        local point = type(list) == "table" and list[#list]
        if type(point) == "table" then
            local spot = Spot(point.map, point.x, point.y)
            if spot then return spot end
        end
    end
    -- The game's own map pin, while it's the one tracked.
    if C_SuperTrack and Ask(C_SuperTrack.IsSuperTrackingUserWaypoint) == true then
        local pin = Ask(C_Map and C_Map.GetUserWaypoint)
        if type(pin) == "table" and type(pin.position) == "table" then
            local spot = Spot(pin.uiMapID, pin.position.x, pin.position.y)
            if spot then return spot end
        end
    end
    -- The next step of the quest you track.
    local quest = Number(Ask(C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID))
        or Number(Ask(C_QuestLog and C_QuestLog.GetSuperTrackedQuestID))
    if quest and quest > 0 then
        local spot = Spot(Ask(C_QuestLog and C_QuestLog.GetNextWaypoint, quest))
        if spot then return spot end
    end
    -- The library book you picked.
    local books = EraUI.modules and EraUI.modules.LibraryBooks
    local book = books and books.Target and books:Target()
    if type(book) == "table" then return Spot(book.map, book.x, book.y) end
end

-- What the strip shows now: {heading, mark = {x, inView, yards}} or nil
-- when the game won't say which way you face. mark is nil with nothing to
-- point at, or when that's on another continent.
function Module.Read(width)
    local heading = Module.Heading(Ask(GetPlayerFacing))
    if not heading then return nil end
    local view = {heading = heading}
    local target = Module.Target()
    if not target then return view end
    local here, north, west = Here()
    local there, toNorth, toWest = World(target.map, target.x, target.y)
    if not (here and there and here == there) then return view end
    local bearing, yards = Module.Bearing(north, west, toNorth, toWest)
    local x, inView = Module.Offset(bearing, heading, width)
    view.mark = {x = x, inView = inView, yards = yards}
    return view
end

-- The strip -------------------------------------------------------------------------------

local function Text(parent, size)
    local text = parent:CreateFontString(nil, "OVERLAY")
    if text:SetFont(FONT, size, "OUTLINE") == false then text:SetFont("Fonts\\FRIZQT__.TTF", size, "OUTLINE") end
    return text
end

local function Paint(view)
    local f = S.frame
    local width = Width()
    if not view then return end
    for i, tick in ipairs(S.ticks) do
        local x, inView = Module.Offset((i - 1) * TAU / C.TICKS, view.heading, width)
        tick:SetShown(inView and (i - 1) % 3 ~= 0)
        if inView then
            tick:ClearAllPoints()
            tick:SetPoint("BOTTOM", f, "BOTTOM", x, 2)
        end
    end
    for i, letter in ipairs(S.letters) do
        local x, inView = Module.Offset((i - 1) * TAU / 8, view.heading, width)
        letter:SetShown(inView)
        if inView then
            letter:ClearAllPoints()
            letter:SetPoint("CENTER", f, "CENTER", x, 0)
            -- Faded towards the ends.
            letter:SetAlpha(1 - math.min(.7, math.abs(x) / (width / 2)))
        end
    end
    local mark = view.mark
    S.mark:SetShown(mark ~= nil)
    S.yards:SetShown(mark ~= nil and mark.yards ~= nil)
    if mark then
        S.mark:ClearAllPoints()
        S.mark:SetPoint("CENTER", f, "BOTTOM", mark.x, 0)
        S.mark:SetAlpha(mark.inView and 1 or .5)
        S.yards:SetText(("%d yd"):format(math.floor(mark.yards + .5)))
    end
end

local function Step(_, elapsed)
    elapsed = Number(elapsed) or 0
    S.since = S.since + elapsed
    if S.since < C.STEP then return end
    local step = S.since
    S.since = 0
    local view = Module.Read(Width())
    S.view = view
    -- Fade towards shown with a facing, out without one.
    local want = (view or Module.unlocked) and 1 or 0
    if S.alpha < want then S.alpha = math.min(want, S.alpha + step * C.FADE)
    elseif S.alpha > want then S.alpha = math.max(want, S.alpha - step * C.FADE) end
    S.frame:SetAlpha(S.alpha)
    Paint(view)
end

local function Place()
    local f = S.frame
    local spot = EraUI:GetSetting("compassStripPosition")
    f:ClearAllPoints()
    if type(spot) == "table" and Number(spot.x) and Number(spot.y) then
        f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", spot.x, spot.y)
    else
        f:SetPoint("TOP", UIParent, "TOP", 0, C.TOP)
    end
end

local function Save()
    local f = S.frame
    S.dragging = false
    f:StopMovingOrSizing()
    if f.SetUserPlaced then f:SetUserPlaced(false) end
    local left, top, height = Number(f:GetLeft()), Number(f:GetTop()), Number(UIParent:GetHeight())
    if left and top and height then
        EraUI:SetSetting("compassStripPosition", {x = math.floor(left + .5), y = math.floor(top - height + .5)})
        if EraUI.SaveSettings then EraUI:SaveSettings() end
    end
    Place()
end

local function Build()
    if S.frame then return end
    local f = CreateFrame("Frame", "EraUICompassStrip", UIParent, "BackdropTemplate")
    S.frame = f
    f:SetSize(Width(), C.HEIGHT)
    f:SetFrameStrata("LOW")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    if f.SetDontSavePosition then f:SetDontSavePosition(true) end
    f:SetBackdrop({bgFile = SOLID, edgeFile = SOLID, edgeSize = 1})
    f:SetBackdropColor(.04, .04, .05, .55)
    f:SetBackdropBorderColor(.541, .427, .169, .9)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        if not Module.unlocked then return end
        S.dragging = true
        self:StartMoving()
    end)
    f:SetScript("OnDragStop", function() if S.dragging then Save() end end)
    f:SetScript("OnMouseUp", function(_, button) if button == "RightButton" and Module.unlocked then Module:SetUnlocked(false) end end)
    -- Off after the handlers: the game turns the mouse on as a frame gets them.
    f:EnableMouse(false)
    f:SetAlpha(0)
    S.ticks, S.letters = {}, {}
    for i = 1, C.TICKS do
        local tick = f:CreateTexture(nil, "ARTWORK")
        tick:SetColorTexture(.8, .8, .8, .7)
        tick:SetSize(1, 6)
        S.ticks[i] = tick
    end
    for i, word in ipairs(C.LETTERS) do
        local letter = Text(f, #word == 1 and 13 or 10)
        letter:SetText(word)
        if word == "N" then letter:SetTextColor(1, .82, 0) else letter:SetTextColor(.92, .92, .92) end
        S.letters[i] = letter
    end
    local centre = f:CreateTexture(nil, "OVERLAY")
    centre:SetColorTexture(1, 1, 1, .9)
    centre:SetSize(1, C.HEIGHT - 4)
    centre:SetPoint("CENTER")
    -- The gold mark: a small diamond on the strip's bottom edge.
    S.mark = CreateFrame("Frame", nil, f)
    S.mark:SetSize(12, 12)
    local gem = S.mark:CreateTexture(nil, "OVERLAY")
    gem:SetAllPoints(S.mark)
    gem:SetColorTexture(1, .82, 0, 1)
    gem:SetRotation(math.pi / 4)
    S.mark:Hide()
    S.yards = Text(S.mark, 10)
    S.yards:SetPoint("TOP", S.mark, "BOTTOM", 0, -1)
    S.yards:SetTextColor(1, .82, 0)
    S.box = f:CreateTexture(nil, "OVERLAY")
    S.box:SetAllPoints(f)
    S.box:SetColorTexture(.93, .75, .32, .25)
    S.box:Hide()
    S.hint = Text(f, 10)
    S.hint:SetPoint("TOP", f, "BOTTOM", 0, -18)
    S.hint:SetText("Drag to move. Right-click to lock.")
    S.hint:Hide()
    Place()
end

function Module:SetUnlocked(on)
    on = on and true or false
    if on and not (Enabled() and S.frame and S.frame:IsShown()) then return false end
    if not on and S.dragging then Save() end
    self.unlocked = on
    if S.frame then
        S.frame:EnableMouse(on)
        S.box:SetShown(on)
        S.hint:SetShown(on)
    end
    if self.watch then self.watch(on) end
    return true
end

function Module:ResetPosition()
    EraUI:SetSetting("compassStripPosition", nil)
    if EraUI.SaveSettings then EraUI:SaveSettings() end
    if S.frame and not S.dragging then Place() end
end

function Module:Frame() return S.frame end
function Module:View() return S.view, S.alpha end

function Module:Refresh()
    if not Enabled() then
        if self.unlocked then self:SetUnlocked(false) end
        if S.frame then
            S.frame:SetScript("OnUpdate", nil)
            S.frame:Hide()
        end
        return
    end
    Build()
    S.frame:SetSize(Width(), C.HEIGHT)
    S.frame:EnableMouse(self.unlocked == true)
    S.frame:SetScript("OnUpdate", Step)
    S.frame:Show()
end

-- The rows in /era (Core/Settings.lua calls this with its tick maker): the
-- switch, then Width, Move Strip and Reset Position, shown while it's on.
function Module:BuildRows(frame, MakeCheck)
    local Rows = EraUI.SettingsRows
    local switch = MakeCheck(frame, "Compass Strip", "compassStrip", nil, "A thin compass across the top of the screen, with a gold mark where you're headed.", false)
    switch.searchText = switch.searchText .. " compass strip bar heading direction north south east west waypoint marker yards"
    local row
    local function Index()
        local v = EraUI:GetSavedSetting("compassStripWidth")
        for i, id in ipairs(C.IDS) do if id == v then return i end end
        return 2
    end
    row = Rows.Choice(frame, "compassStripWidth", "Width", C.NAMES, function(index)
        if row.dependencyDisabled then row:SetChecked(); return end
        EraUI:SetSetting("compassStripWidth", C.IDS[index] or "medium")
        row:SetChecked()
        Module:Refresh()
        EraUI:Status("Compass Strip: " .. string.lower(C.NAMES[index] or "Medium") .. ".")
    end)
    row.SetChecked = function() Rows.SelectChoice(row, Index()) end
    row:HookScript("OnShow", function() row:SetChecked() end)
    row.summary, row.searchText = "How wide the strip is.", "compass strip width wide narrow medium size"
    local unlock
    local function Label(on) unlock.button.label:SetText(on and "Lock" or "Unlock") end
    unlock = Rows.ButtonRow(frame, "compassStripUnlock", "Move Strip", "Unlock", function()
        Module.watch = Label
        local on = not Module.unlocked
        if Module:SetUnlocked(on) == false then
            EraUI:Status("Compass Strip: switch it on first.")
            return
        end
        Label(on)
        EraUI:Status(on and "Compass Strip: drag the gold box to move it. Lock, or right-click it, when you're done." or "Compass Strip: locked.")
    end)
    unlock:HookScript("OnShow", function() Module.watch = Label; Label(Module.unlocked) end)
    unlock.summary = "Drag the strip anywhere."
    unlock.searchText = "compass strip move unlock lock drag position place"
    local place = Rows.ButtonRow(frame, "compassStripPlace", "Reset Position", "Reset", function()
        Module:ResetPosition()
        EraUI:Status("Compass Strip: back at the top of the screen.")
    end)
    place.summary = "The strip back at the top of the screen."
    place.searchText = "compass strip position place reset move back"
end

function Module:Initialize()
    self:Refresh()
end
