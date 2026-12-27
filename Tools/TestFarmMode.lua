-- Farm Mode (Modules/FarmMode.lua) against a small mock game: off makes
-- nothing; /era farm's toggle and the Key Bindings button switch it; in a
-- fight it waits for the fight to end; UIParent's alpha and each kept frame's
-- ignore-parent-alpha set and put back exactly; the minimap cluster scaled
-- only through the minimap kit and its scale and anchors put back exactly;
-- the route for the zone you're in (the real FarmRouteData), Only What I Can
-- Gather by skill, the nearest stop first, the next within 30 yards, the
-- waypoint line it hands to Waypoints, and Escape and the x turning it off.
-- Run: & 'C:\AddonDev\_Toolchain\lua-check\node_modules\.bin\fengari.cmd' Tools/TestFarmMode.lua
local unpack = unpack or table.unpack
local checks = 0
local function Equal(got, want, what)
    checks = checks + 1
    if got ~= want then error(what .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end
local function Near(got, want, what)
    checks = checks + 1
    if type(got) ~= "number" or math.abs(got - want) > 0.001 then error(what .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end

-- A frame: every method a no-op unless the test needs what it did.
local function Frame(name, parent)
    local f = {shown = true, scripts = {}, text = "", name = name, alpha = 1, scale = 1, ignore = false, points = {}, parent = parent,
        w = 40, h = 20}
    setmetatable(f, {__index = function(_, key)
        if type(key) == "string" and key:find("^Create") then return function(self) return Frame(nil, self) end end
        return function() end
    end})
    function f:SetScript(event, fn) self.scripts[event] = fn end
    function f:HookScript(event, fn) self.scripts[event] = fn end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:SetShown(on) self.shown = on and true or false end
    function f:IsShown() return self.shown end
    function f:SetText(text) self.text = text end
    function f:GetText() return self.text end
    function f:SetSize(w, h) self.w, self.h = w, h end
    function f:GetWidth() return self.w end
    function f:GetHeight() return self.h end
    function f:SetAlpha(a) self.alpha = a end
    function f:GetAlpha() return self.alpha end
    function f:SetIgnoreParentAlpha(on) self.ignore = on end
    function f:IsIgnoringParentAlpha() return self.ignore end
    function f:SetScale(s) self.scale = s end
    function f:GetScale() return self.scale end
    function f:GetEffectiveScale()
        local up = rawget(self, "parent")
        return self.scale * (up and up:GetEffectiveScale() or 1)
    end
    function f:ClearAllPoints() self.points = {} end
    function f:SetPoint(...) self.points[#self.points + 1] = {...} end
    function f:GetNumPoints() return #self.points end
    function f:GetPoint(i) return unpack(self.points[i]) end
    function f:RegisterEvent() end
    if name then _G[name] = f end
    return f
end
_G.CreateFrame = function(_, name, parent) return Frame(name, parent) end
_G.UIParent = Frame("UIParent")
UIParent.w, UIParent.h = 1920, 1080
UIParent.alpha = .8
_G.STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
local combat = false
_G.InCombatLockdown = function() return combat end
_G.GetCursorPosition = function() return 0, 0 end
_G.issecretvalue = function() return false end

-- The frames that stay; LootFrame already ignores its parent's alpha.
local keep = {}
for _, name in ipairs({"PlayerFrame", "TargetFrame", "MainActionBar", "PlayerCastingBarFrame", "LootFrame", "StaticPopup1",
    "UIErrorsFrame", "EraUICompassStrip"}) do keep[#keep + 1] = Frame(name, UIParent) end
LootFrame.ignore = true
local other = Frame("ChatFrame1", UIParent) -- not kept
local cluster = Frame("MinimapCluster", UIParent)
cluster.scale = 1.2
cluster:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -15, -10)
cluster:SetPoint("TOPLEFT", UIParent, "TOPRIGHT", -207, -10)
function cluster:GetLeft() return 1700 end
function cluster:GetBottom() return 800 end
local minimap = Frame("Minimap", cluster)
minimap.h = 140
function minimap:GetCenter() return 1780, 900 end

-- The minimap kit (Look/MapKit.lua) as Farm Mode uses it: SetClusterScale
-- keeps Map.farmScale while it's set; MoveCluster sets the anchors.
local moves = {scale = 0, move = 0}
local Map = {}
function Map.SetClusterScale(frame, wanted)
    if Map.farmScale then wanted = Map.farmScale end
    moves.scale = moves.scale + 1
    frame.scale = wanted
end
function Map.MoveCluster(frame, anchors)
    if combat then return false end
    moves.move = moves.move + 1
    frame.points = {}
    for _, a in ipairs(anchors) do frame.points[#frame.points + 1] = {a[1], a[2], a[3], a[4], a[5]} end
    return true
end

-- The map: one zone (Elwynn Forest, 1429) 1000 by 700 yards, you at (px, py).
local player = {map = 1429, x = .5, y = .5}
_G.C_Map = {
    GetBestMapForUnit = function() return player.map end,
    GetPlayerMapPosition = function(map) if map == player.map then return {x = player.x, y = player.y} end end,
    GetWorldPosFromMapPos = function(_, spot) return 0, {x = (1 - spot.y) * 700, y = (1 - spot.x) * 1000} end,
    GetMapInfo = function(map) if map == 9999 then return {parentMapID = 1429} end return {} end,
}
local skills = {}
_G.C_SkillInfo = {GetSkillLineInfoByID = function(line) return skills[line] and {rank = skills[line]} or nil end}

-- Waypoints as Farm Mode uses it.
local way = {lines = {}, dropped = 0}
function way.Command(text, tag) way.lines[#way.lines + 1] = text; way.tag = tag end
function way.Drop(tag) way.dropped = way.dropped + 1; way.droppedTag = tag end

local escapeCloser
local E = {modules = {Waypoints = way}, settings = {enabled = true, farmModeGatherOnly = true, wayCommand = true},
    Look = {Map = Map}, Classic = {CloseOnEscape = function(_, closer) escapeCloser = closer end}}
_G.EraUIDB = E.settings
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return EraUIDB[key] end
function E:SetSetting(key, value) EraUIDB[key] = value end
local said = {}
function E:Print(text) said[#said + 1] = text end
function E:Status(text) said[#said + 1] = text end
assert(loadfile("Modules/FarmRouteData.lua"))("EraUI", E)
assert(loadfile("Modules/FarmMode.lua"))("EraUI", E)
local M = E.modules.FarmMode
M:Initialize()
local key = _G.EraUIFarmModeToggle
local function Press() key.scripts.OnClick(key, "LeftButton", true); key.scripts.OnClick(key, "LeftButton", false) end
local function Fire(event) M.S.events.scripts.OnEvent(M.S.events, event) end
local function Last() return said[#said] end

-- Off: nothing changes ------------------------------------------------------
Equal(key ~= nil, true, "the Key Bindings button is made at load")
M:Toggle()
Press()
Equal(M.Active() or UIParent.alpha ~= .8 or _G.EraUIFarmModeBar ~= nil, false, "off by default: /era farm and the key do nothing")
Equal(Last(), "Farm Mode is off. Turn it on in /era > Map & Minimap first.", "and say how to turn it on")

-- On: the key switches it ----------------------------------------------------
EraUIDB.farmMode = true
local anchorsBefore = {}
for i, p in ipairs(cluster.points) do anchorsBefore[i] = table.concat({p[1], tostring(p[2] and p[2].name), p[3], p[4], p[5]}, " ") end
Press()
Equal(M.Active(), true, "the key's press turns it on (its down and up count once)")
Equal(UIParent.alpha, 0, "UIParent faded out")
for _, f in ipairs(keep) do Equal(f.ignore, true, f.name .. " ignores its parent's alpha") end
Equal(cluster.ignore, true, "the minimap cluster stays too")
Equal(other.ignore, false, "a frame not kept fades with the rest")
local bar = _G.EraUIFarmModeBar
Equal(bar and bar.shown, true, "the bar shows")
Equal(bar.ignore, true, "and ignores the fade")
-- The minimap: 45% of 1080 = 486 tall; 140 * 1.2 = 168 now, so 1.2 * 486 / 168.
Near(cluster.scale, 1.2 * 486 / 168, "Medium: the minimap 45% of the screen's height")
Near(Map.farmScale, cluster.scale, "the kit holds Farm Mode's scale")
Map.SetClusterScale(cluster, 1)
Near(cluster.scale, 1.2 * 486 / 168, "EraUI's own minimap pass keeps it while Farm Mode is on")
Equal(#cluster.points, 1, "one anchor")
local p = cluster.points[1]
Equal(p[1] .. " " .. tostring(p[2] and p[2].name) .. " " .. p[3], "BOTTOMLEFT UIParent BOTTOMLEFT", "moved by its bottom left")
-- Spot (480, 0): the minimap's centre 960 + 480 = 1440 across, 540 up. Its
-- centre sits (1780 * s - 1700 * s, 900 * s - 800 * s) from the bottom left.
local s = cluster.scale
Near(p[4], (1440 - (1780 * s - 1700 * s)) / s, "the minimap's centre in the middle of the right half (x)")
Near(p[5], (540 - (900 * s - 800 * s)) / s, "the minimap's centre in the middle of the right half (y)")

-- Off again: everything back exactly ---------------------------------------
Press()
Equal(M.Active(), false, "the key again turns it off")
Equal(UIParent.alpha, .8, "UIParent's alpha back exactly as it was")
for _, f in ipairs(keep) do Equal(f.ignore, f == LootFrame, f.name .. " back as it was") end
Equal(cluster.ignore, false, "the cluster back as it was")
Near(cluster.scale, 1.2, "the cluster's scale back")
Equal(Map.farmScale, nil, "the kit lets go of the scale")
local anchorsAfter = {}
for i, q in ipairs(cluster.points) do anchorsAfter[i] = table.concat({q[1], tostring(q[2] and q[2].name), q[3], q[4], q[5]}, " ") end
Equal(table.concat(anchorsAfter, " | "), table.concat(anchorsBefore, " | "), "every anchor back exactly")
Equal(bar.shown, false, "the bar hides")

-- In a fight it waits --------------------------------------------------------
combat = true
M:Toggle()
Equal(M.Active(), false, "never starts in a fight")
Equal(Last(), "Farm Mode starts when this fight ends.", "says it will start after")
Equal(UIParent.alpha, .8, "nothing changed in the fight")
combat = false
Fire("PLAYER_REGEN_ENABLED")
Equal(M.Active(), true, "starts as the fight ends")
combat = true
M:Toggle()
Equal(M.Active() and Last(), "Farm Mode stops when this fight ends.", "stopping waits too")
M:Toggle()
Equal(M.Want() == nil and Last(), "Farm Mode stays on.", "asked again: it stays as it is")
M:Toggle()
combat = false
Fire("PLAYER_REGEN_ENABLED")
Equal(M.Active(), false, "stops as the fight ends")
Near(cluster.scale, 1.2, "and the cluster is back")

-- Routes ---------------------------------------------------------------------
local elwynn
for _, r in ipairs(E.FarmRouteData) do if r.ui == 1429 and r.kind == "herb" then elwynn = r end end
Equal(elwynn ~= nil, true, "the data has Elwynn Forest's herbs")
M:Set(true)
Equal(M.Line(), "Herbs or Ore for a route here.", "no route until one is picked")
-- You stand next to stop 7.
local seven = elwynn.stops[7]
player.x, player.y = seven[1] / 100 + .002, seven[2] / 100
skills[182] = nil
way.lines = {}
M:Route("herb")
Equal(M.S.route, elwynn, "Herbs: the route for the zone you're in")
Equal(#M.S.list, #elwynn.stops, "no skill read: every stop")
Equal(M.S.list[M.S.pos], 7, "it starts at the stop nearest you")
Equal(way.lines[1], ("#1429 %.1f %.1f %s"):format(seven[1], seven[2], elwynn.nodes[seven[3]]), "the stop handed to Waypoints")
Equal(way.tag, "farmMode", "as Farm Mode's own waypoint")
-- Within 30 yards: on to the next. 0.002 of 1000 yards is 2 yards away.
M.Tick()
Equal(M.S.pos, 8, "within 30 yards: the next stop")
Equal(way.lines[#way.lines], ("#1429 %.1f %.1f %s"):format(elwynn.stops[8][1], elwynn.stops[8][2], elwynn.nodes[elwynn.stops[8][3]]),
    "the next stop handed on")
local eight = elwynn.stops[8]
player.x, player.y = eight[1] / 100 + .05, eight[2] / 100 -- 50 yards off
M.Tick()
Equal(M.S.pos, 8, "50 yards off: it waits")
-- The waypoint arrow, made with the first stop, is kept at the next check.
local arrow = Frame("EraUIWaypointArrow", UIParent)
M.Tick()
Equal(arrow.ignore, true, "a kept frame made later stays too")
Equal(M.Line(), ("Stop 8 / %d \194\183 %s \194\183 50 yd"):format(#elwynn.stops, elwynn.nodes[eight[3]]), "the bar's line with the yards")
M.S.bar.scripts.OnUpdate(M.S.bar, .1)
player.x = eight[1] / 100 + .01
M.S.bar.scripts.OnUpdate(M.S.bar, .05)
Equal(M.S.pos, 8, "checked at most 5 times a second")
M.S.bar.scripts.OnUpdate(M.S.bar, .06)
Equal(M.S.pos, 9, "and on at the next check")
M.S.next.scripts.OnClick()
Equal(M.S.pos, 10, "> skips on")
M.S.back.scripts.OnClick()
M.S.back.scripts.OnClick()
Equal(M.S.pos, 8, "< goes back")
M.S.pos = 1
M.S.back.scripts.OnClick()
Equal(M.S.pos, #elwynn.stops, "round the loop")

-- Only What I Can Gather: Herbalism 10 keeps Peacebloom and Silverleaf and
-- skips Earthroot (15).
skills[182] = 10
M:Route("herb")
local skipped = 0
for _, index in ipairs(M.S.list) do
    local need = M.Needed(elwynn.nodes[elwynn.stops[index][3]])
    if need and need > 10 then skipped = skipped + 1 end
end
Equal(skipped, 0, "no stop in use needs more than your skill")
local higher = 0
for _, stop in ipairs(elwynn.stops) do if (M.Needed(elwynn.nodes[stop[3]]) or 0) > 10 then higher = higher + 1 end end
Equal(#M.S.list, #elwynn.stops - higher, "every stop your skill is enough for is kept")
Equal(higher > 0, true, "(Elwynn has Earthroot stops)")
M.S.tick.scripts.OnClick()
Equal(EraUIDB.farmModeGatherOnly == false and #M.S.list, #elwynn.stops, "the bar's tick off: every stop")
M.S.tick.scripts.OnClick()
skills[182] = 0
_G.GetNumSkillLines = function() return 0 end
skills[182] = nil
M:Route("herb")
Equal(M.Line(), "Nothing here your skill can gather yet.", "no Herbalism: nothing to gather")
_G.GetNumSkillLines = nil
Equal(M.Needed("Ooze Covered Thorium Vein"), 245, "Ooze Covered X needs what X does")
Equal(M.Needed("Ooze Covered Mithril Deposit"), 175, "Ooze Covered Mithril")
Equal(M.Needed("Peacebloom"), 1, "Peacebloom")

-- A sub-zone map finds its zone's route; a zone with none says so.
player.map = 9999
M:Route("ore")
Equal(M.S.route and M.S.route.ui .. " " .. M.S.route.kind, "1429 ore", "a map inside the zone: the zone's ore route")
player.map = 1
M:Route("ore")
Equal(M.Line(), "No ore route in this zone.", "no route here")
player.map = 1429

-- Waypoints off: the bar shows the stop's spot instead.
skills[182] = 1
M:Route("herb")
EraUIDB.wayCommand = false
way.lines = {}
M:Step(1)
local stop = elwynn.stops[M.S.list[M.S.pos]]
Equal(#way.lines, 0, "Waypoints off: nothing handed to it")
Equal(M.Line():find(("%.1f, %.1f"):format(stop[1], stop[2]), 1, true) ~= nil, true, "the stop's spot on the bar")
EraUIDB.wayCommand = true

-- Off drops Farm Mode's waypoint; Escape and the x turn it off.
way.dropped = 0
M:Route(nil)
Equal(way.dropped >= 1 and way.droppedTag, "farmMode", "Off: its waypoint taken away")
Equal(type(escapeCloser), "function", "listed for Escape")
escapeCloser()
Equal(M.Active(), false, "Escape turns it off")
Equal(arrow.ignore, false, "the arrow back as it was")
M:Set(true)
M.S.close.scripts.OnClick()
Equal(M.Active(), false, "the x turns it off")

-- Route starts with the mode; Minimap Size changes the scale.
EraUIDB.farmModeAutoRoute = "herb"
EraUIDB.farmModeSize = "large"
M:Set(true)
Equal(M.S.kind, "herb", "Route: Herbs starts with it")
Near(cluster.scale, 1.2 * (1080 * .55) / 168, "Large: 55% of the screen's height")
EraUIDB.farmModeSize = "small"
M:Resize()
Near(140 * cluster.scale,1080 * .35, "Small, changed while on: 35% of the screen's height")
-- Dragging the bar moves the minimap and keeps the spot.
local cursor = {0, 0}
_G.GetCursorPosition = function() return cursor[1], cursor[2] end
M.S.bar.scripts.OnMouseDown(M.S.bar, "LeftButton")
cursor = {-100, 50}
M.S.bar.scripts.OnUpdate(M.S.bar, .01)
M.S.bar.scripts.OnMouseUp(M.S.bar, "LeftButton")
Equal(EraUIDB.farmModePosition.x .. " " .. EraUIDB.farmModePosition.y, "380 50", "the spot kept, from the screen's centre")
M:Set(false)
M:Set(true)
Equal(math.floor(M.S.x + .5) .. " " .. math.floor(M.S.y + .5), "380 50", "and used the next time")
-- A loading screen that lays the cluster out anew: size and spot again.
local grown = cluster.scale
cluster.scale, cluster.points = 1, {{"TOPRIGHT", UIParent, "TOPRIGHT", 0, 0}}
Fire("PLAYER_ENTERING_WORLD")
Near(cluster.scale, grown, "after a loading screen: the size again")
Equal(cluster.points[1][1], "BOTTOMLEFT", "and the spot")
M:Set(false)

-- Turning the option off stops it; nothing of the mode is kept.
M:Set(true)
EraUIDB.farmMode = false
M:Refresh()
Equal(M.Active(), false, "the option off: Farm Mode stops")
for k in pairs(EraUIDB) do Equal(k == "farmModeActive" or k == "farmModeOn", false, "the mode itself is never saved") end

print("Farm Mode checks passed: " .. checks .. " assertions.")
