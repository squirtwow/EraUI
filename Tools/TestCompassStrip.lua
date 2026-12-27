-- Compass Strip (Modules/CompassStrip.lua) against a small mock game: the
-- bearing maths (a target north, east, north-east or behind lands in the
-- right place on the strip, behind waits dimmed at the edge); the target
-- order (EraUI's waypoint, the game's map pin, the tracked quest's next step,
-- the library book); no mark for another continent; the strip fades out
-- where the game won't give a facing (or gives a secret one) and back in;
-- off by default it makes nothing; on, it updates about 20 times a second
-- and only while on; Width, Move and Reset Position.
-- Run: & 'C:\AddonDev\_Toolchain\lua-check\node_modules\.bin\fengari.cmd' Tools/TestCompassStrip.lua
local unpack = unpack or table.unpack
local checks = 0
local function Equal(got, want, what)
    checks = checks + 1
    if got ~= want then error(what .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end
local function Near(got, want, what)
    checks = checks + 1
    if type(got) ~= "number" or math.abs(got - want) > 1e-6 then error(what .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end
local PI = math.pi
-- Whole pixels, as text (fengari prints 240.0 for a float).
local function R(v) return tostring(math.floor(v + .5)) end

local SECRET = setmetatable({}, {__lt = function() error("compared a secret") end, __le = function() error("compared a secret") end,
    __add = function() error("added a secret") end, __sub = function() error("subtracted a secret") end,
    __unm = function() error("negated a secret") end, __mod = function() error("maths on a secret") end})
_G.issecretvalue = function(v) return v == SECRET end
_G.GameTooltip = setmetatable({}, {__index = function() error("the game's tooltip must never be used") end})

-- Frames: every method a no-op unless the test needs what it did.
local made = {}
local function New(kind, name, parent)
    local f = {kind = kind, shown = true, scripts = {}, points = {}, text = "", mouse = false, alpha = 1, name = name, parent = parent}
    setmetatable(f, {__index = function() return function() end end})
    function f:SetScript(event, fn) self.scripts[event] = fn end
    function f:HookScript(event, fn)
        local old = self.scripts[event]
        self.scripts[event] = function(...) if old then old(...) end fn(...) end
    end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:SetShown(on) self.shown = on and true or false end
    function f:IsShown() return self.shown end
    function f:SetText(text) self.text = text end
    function f:SetPoint(...) self.points[#self.points + 1] = {...} end
    function f:ClearAllPoints() self.points = {} end
    function f:EnableMouse(on) self.mouse = on end
    function f:SetSize(w, h) self.w, self.h = w, h end
    function f:SetAlpha(a) self.alpha = a end
    function f:CreateFontString() return New("FontString", nil, self) end
    function f:CreateTexture() return New("Texture", nil, self) end
    function f:GetLeft() return rawget(self, "left") end
    function f:GetTop() return rawget(self, "top") end
    function f:GetHeight() return 768 end
    made[#made + 1] = f
    if name then _G[name] = f end
    return f
end
_G.CreateFrame = function(kind, name, parent) return New(kind, name, parent) end
_G.UIParent = New("Frame", "UIParent")
_G.STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"

-- The game: each zone a 1000-yard square, north up the map, west to the left.
local G = {facing = 0, map = 1429, x = .5, y = .5}
_G.GetPlayerFacing = function() return G.facing end
_G.CreateVector2D = function(x, y) return {x = x, y = y} end
local KALIMDOR = {[1413] = true}
_G.C_Map = {
    GetBestMapForUnit = function() return G.map end,
    GetPlayerMapPosition = function() if G.x then return {x = G.x, y = G.y} end end,
    GetWorldPosFromMapPos = function(map, spot)
        return KALIMDOR[map] and 1414 or 1415, {x = -spot.y * 1000, y = -spot.x * 1000}
    end,
    GetUserWaypoint = function() return G.pin end,
}
_G.C_SuperTrack = {
    IsSuperTrackingUserWaypoint = function() return G.pin ~= nil end,
    GetSuperTrackedQuestID = function() return G.quest or 0 end,
}
_G.C_QuestLog = {GetNextWaypoint = function(id) if id == G.quest and G.step then return unpack(G.step) end end}

-- EraUI's own bits ----------------------------------------------------------------------
_G.EraUIDB = {enabled = true}
_G.EraUIClassicCharDB = {waypoints = {}}
local E = {modules = {}}
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return EraUIDB[key] end
function E:SetSetting(key, value) EraUIDB[key] = value end
local saves = 0
function E:SaveSettings() saves = saves + 1 end
local bookTarget
E.modules.LibraryBooks = {Target = function() return bookTarget end}
assert(loadfile("Modules/CompassStrip.lua"))("EraUI", E)
local M = E.modules.CompassStrip

-- The maths -----------------------------------------------------------------------------
Near(M.Heading(0), 0, "facing north: heading 0")
Near(M.Heading(PI / 2), 3 * PI / 2, "the game's facing turns left: a quarter turn is west")
Equal(M.Heading(nil), nil, "no facing: no heading")
Equal(M.Heading(SECRET), nil, "a secret facing: no heading, no error")
local bearing, yards = M.Bearing(0, 0, 100, 0)
Near(bearing, 0, "a target north: bearing 0")
Near(yards, 100, "100 yards")
Near(M.Bearing(0, 0, 0, -100), PI / 2, "a target east: a quarter turn right")
Near(M.Bearing(0, 0, -100, 0), PI, "a target south: half a turn")
Near(M.Bearing(0, 0, 0, 100), 3 * PI / 2, "a target west: three quarters")
local x, inView = M.Offset(0, 0, 480)
Equal(R(x) .. " " .. tostring(inView), "0 true", "north, facing north: the middle")
x, inView = M.Offset(PI / 4, 0, 480)
Equal(R(x) .. " " .. tostring(inView), "120 true", "north-east, facing north: a quarter of the way right")
x, inView = M.Offset(PI / 2, 0, 480)
Equal(R(x) .. " " .. tostring(inView), "240 true", "east, facing north: the right end")
x, inView = M.Offset(0, 3 * PI / 2, 480)
Equal(R(x) .. " " .. tostring(inView), "240 true", "north, facing west: the right end")
x, inView = M.Offset(PI, 0, 480)
Equal(R(x) .. " " .. tostring(inView), "240 false", "behind: waits at an edge, out of view")
x, inView = M.Offset(PI * 1.1, 0, 480)
Equal(R(x) .. " " .. tostring(inView), "-240 false", "behind and to the left: the left edge")
x, inView = M.Offset(PI * .9, 0, 480)
Equal(R(x) .. " " .. tostring(inView), "240 false", "behind and to the right: the right edge")
x = M.Offset(7 * PI / 4, PI / 4, 480)
Equal(R(x), "-240", "north-west, facing north-east: the left end, across north")

-- Targets -------------------------------------------------------------------------------
EraUIDB.wayCommand = true
EraUIClassicCharDB.waypoints = {{map = 1429, x = .9, y = .9}, {map = 1429, x = .5, y = .4, note = "A"}}
local view = M.Read(480)
Near(view.heading, 0, "facing north")
Equal(R(view.mark.x) .. " " .. tostring(view.mark.inView), "0 true", "EraUI's waypoint (the last one) dead ahead")
Near(view.mark.yards, 100, "100 yards to it")
G.facing = PI / 4 -- north-west
view = M.Read(480)
Near(view.mark.x, 120, "facing north-west: north is to the right")
G.facing = PI -- south
view = M.Read(480)
Equal(tostring(view.mark.inView) .. " " .. R(math.abs(view.mark.x)), "false 240", "facing away: at the edge, dimmed")
G.facing = 0
EraUIClassicCharDB.waypoints = {{map = 1429, x = .55, y = .45}}
Near(M.Read(480).mark.x, 120, "a waypoint north-east: a quarter of the way right")
EraUIClassicCharDB.waypoints = {{map = 1413, x = .5, y = .4}}
view = M.Read(480)
Equal(tostring(view.heading ~= nil) .. " " .. tostring(view.mark), "true nil", "on another continent: the strip, no mark")
EraUIClassicCharDB.waypoints = {{map = 1429, x = .5, y = .4}}
G.x = nil
Equal(M.Read(480).mark, nil, "no position here: no mark")
G.x = .5

-- Waypoints off: the game's pin, then the quest, then the library book.
EraUIDB.wayCommand = false
Equal(M.Read(480).mark, nil, "Waypoints off and nothing else: no mark")
bookTarget = {map = 1429, x = .6, y = .5, name = "Ka-Boom!"}
Near(M.Read(480).mark.x, 240, "the library book, east")
G.quest, G.step = 77, {1429, .4, .5}
Near(M.Read(480).mark.x, -240, "the tracked quest's next step comes before the book: west")
G.pin = {uiMapID = 1429, position = {x = .5, y = .6}}
Equal(M.Read(480).mark.inView, false, "the game's map pin before the quest: south, behind")
EraUIDB.wayCommand = true
Near(M.Read(480).mark.x, 0, "and EraUI's waypoint before them all")
G.pin, G.quest, bookTarget = nil, nil, nil

-- The strip -----------------------------------------------------------------------------
M:Initialize()
Equal(tostring(_G.EraUICompassStrip), "nil", "off by default: nothing made")
EraUIDB.compassStrip = true
M:Refresh()
local f = _G.EraUICompassStrip
Equal(tostring(f.shown) .. " " .. tostring(f.scripts.OnUpdate ~= nil) .. " " .. f.w .. " " .. tostring(f.mouse), "true true 480 false",
    "on: shown, updating, Medium width, the mouse goes through")
local function Tick(seconds) f.scripts.OnUpdate(f, seconds) end
local function Find(text)
    for _, x in ipairs(made) do if x.text == text then return x end end
end
Tick(.01)
Equal(M:View(), nil, "under a twentieth of a second: not read yet")
Tick(.05)
Equal(M:View() ~= nil, true, "then read")
for _ = 1, 10 do Tick(.05) end
local _, alpha = M:View()
Equal(alpha .. " " .. f.alpha, "1 1", "with a facing it fades in fully")
local north, east = Find("N"), Find("E")
Equal(R(north.points[1][4]) .. " " .. tostring(north.shown), "0 true", "facing north: N in the middle")
Equal(R(east.points[1][4]) .. " " .. tostring(east.shown), "240 true", "and E at the right end")
Equal(Find("S").shown, false, "S out of view behind you")
Equal(Find("100 yd") ~= nil, true, "the mark says 100 yd")
G.facing = PI / 2
Tick(.05)
Equal(R(Find("W").points[1][4]) .. " " .. tostring(Find("W").shown) .. " " .. R(Find("N").points[1][4]), "0 true 240",
    "facing west: W in the middle, N on the right")

-- No facing (an instance): it fades out, and back in.
G.facing = nil
Tick(.05)
Equal(M:View(), nil, "no facing: nothing to show")
_, alpha = M:View()
Equal(alpha < 1 and alpha > 0, true, "fading out")
for _ = 1, 10 do Tick(.05) end
_, alpha = M:View()
Equal(alpha .. " " .. f.alpha, "0 0", "faded out")
G.facing = SECRET
Tick(.05)
Equal(f.alpha, 0, "a secret facing: still out, no error")
G.facing = 0
for _ = 1, 10 do Tick(.05) end
Equal(f.alpha, 1, "a facing again: back in")

-- Width.
EraUIDB.compassStripWidth = "wide"
M:Refresh()
Tick(.05)
Equal(f.w .. " " .. R(Find("E").points[1][4]), "680 340", "Wide: 680 across, E at its end")
EraUIDB.compassStripWidth = "narrow"
M:Refresh()
Equal(f.w, 320, "Narrow: 320")
EraUIDB.compassStripWidth = nil

-- Moving it.
local watched
M.watch = function(on) watched = on end
Equal(M:SetUnlocked(true), true, "unlocks while shown")
Equal(tostring(f.mouse) .. " " .. tostring(watched), "true true", "unlocked: it takes the mouse")
f.scripts.OnDragStart(f)
f.left, f.top = 300, 750
f.scripts.OnDragStop(f)
Equal(EraUIDB.compassStripPosition.x .. " " .. EraUIDB.compassStripPosition.y .. " " .. saves, "300 -18 1", "dropped: its place kept")
f.scripts.OnMouseUp(f, "RightButton")
Equal(tostring(M.unlocked) .. " " .. tostring(f.mouse), "false false", "right-click locks it")
M:ResetPosition()
Equal(tostring(EraUIDB.compassStripPosition) .. " " .. f.points[1][1] .. " " .. f.points[1][5], "nil TOP -12", "Reset Position: back at the top")

-- Off: hidden, no updates.
EraUIDB.compassStrip = false
M:Refresh()
Equal(tostring(f.shown) .. " " .. tostring(f.scripts.OnUpdate) .. " " .. tostring(M:SetUnlocked(true)), "false nil false",
    "off: hidden, not updating, can't unlock")

print("Compass Strip checks passed: " .. checks .. " assertions.")
