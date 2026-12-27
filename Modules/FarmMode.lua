local _, EraUI = ...

-- Farm Mode (/era > Map & Minimap > Farm mode, Squirt's idea, 27 Dec 2026):
-- /era farm, its key (Key Bindings > AddOns > EraUI) or Start in /era clears
-- the screen for herbing and mining. The minimap grows to just under half
-- the screen's height (Minimap Size) and goes wherever you drag the bar
-- above it; your main action bar, the player and target frames, the cast
-- bar, loot, the game's pop-ups and EraUI's compass strip and waypoint arrow
-- stay, and the rest fades out. The bar's Herbs and Ore buttons follow a
-- loop of the zone's herb or ore spots (Modules/FarmRouteData.lua, made from
-- Forever's own spawns) through EraUI's waypoint arrow: the nearest spot
-- first, then the next each time you get within 30 yards. Only What I Can
-- Gather skips spots your skill is too low for. The bar's x, Escape, /era
-- farm or the key again turns it off. It is never kept over a reload.
--
-- How it hides things: the AFK screen's fade (Modules/AFKScreen.lua).
-- UIParent's alpha goes to 0, and each frame that stays is told to ignore
-- its parent's alpha (SetIgnoreParentAlpha, a plain widget method, not one
-- of Edit Mode's overridden moves). Both go back exactly as they were. This
-- still needs a taint check in game (/console taintLog 1) on the action bar
-- and the unit frames. Faded frames still take clicks, and the game's
-- tooltip fades with the rest (it is never touched here).
--
-- The minimap cluster is an Edit Mode frame: it is scaled only through
-- Map.SetClusterScale and moved only through Map.MoveCluster
-- (Look/MapKit.lua, its plain ...Base methods). While Farm Mode is on,
-- Map.farmScale holds the scale, so EraUI's own minimap passes keep it
-- instead of putting theirs back. On the way out its scale and every anchor
-- go back as they were. All of it only out of a fight: asked for in one, it
-- waits for the fight to end (leaving is fine as one starts, before the game
-- locks things).
local Module = {}
EraUI:RegisterModule("FarmMode", Module)

local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local SOLID = "Interface\\Buttons\\WHITE8X8"
local DOT = " \194\183 " -- a middle dot

local C = {
    SIZE_IDS = {"small", "medium", "large"}, SIZE_NAMES = {"Small", "Medium", "Large"},
    SIZES = {small = .35, medium = .45, large = .55}, -- the minimap's height, of the screen's
    ROUTE_IDS = {"off", "herb", "ore"}, ROUTE_NAMES = {"Off", "Herbs", "Ore"},
    NEAR = 30,   -- yards from a stop that count as there
    TICK = .2,   -- the route is checked 5 times a second
    TAG = "farmMode", -- the waypoint Farm Mode keeps (Modules/Waypoints.lua)
    WIDTH = 320, HEIGHT = 70,
    -- The frames that stay (where two names are given, the first one there).
    KEEP = {"MinimapCluster", "PlayerFrame", "TargetFrame", "TargetFrameToT", {"MainActionBar", "MainMenuBar"},
        {"PlayerCastingBarFrame", "CastingBarFrame"}, "LootFrame", "StaticPopup1", "StaticPopup2", "StaticPopup3",
        "StaticPopup4", "UIErrorsFrame", "EraUICompassStrip", "EraUIWaypointArrow"},
    LINES = {herb = 182, ore = 186}, -- the skill lines
    PROFESSIONS = {herb = "Herbalism", ore = "Mining"},
    -- The skill each node needs ("Ooze Covered X" needs what X does).
    SKILL = {
        ["Peacebloom"] = 1, ["Silverleaf"] = 1, ["Earthroot"] = 15, ["Mageroyal"] = 50, ["Briarthorn"] = 70,
        ["Stranglekelp"] = 85, ["Bruiseweed"] = 100, ["Wild Steelbloom"] = 115, ["Grave Moss"] = 120, ["Kingsblood"] = 125,
        ["Liferoot"] = 150, ["Fadeleaf"] = 160, ["Goldthorn"] = 170, ["Khadgar's Whisker"] = 185, ["Wintersbite"] = 195,
        ["Firebloom"] = 205, ["Purple Lotus"] = 210, ["Arthas' Tears"] = 220, ["Sungrass"] = 230, ["Blindweed"] = 235,
        ["Ghost Mushroom"] = 245, ["Gromsblood"] = 250, ["Golden Sansam"] = 260, ["Dreamfoil"] = 270,
        ["Mountain Silversage"] = 280, ["Plaguebloom"] = 285, ["Icecap"] = 290, ["Black Lotus"] = 300,
        ["Copper Vein"] = 1, ["Poor Copper Vein"] = 1, ["Tin Vein"] = 65, ["Incendicite Mineral Vein"] = 65,
        ["Silver Vein"] = 75, ["Lesser Bloodstone Deposit"] = 75, ["Iron Deposit"] = 125, ["Gold Vein"] = 155,
        ["Mithril Deposit"] = 175, ["Truesilver Deposit"] = 230, ["Dark Iron Deposit"] = 230, ["Small Thorium Vein"] = 245,
        ["Thorium Vein"] = 245, ["Rich Thorium Vein"] = 275,
    },
}
Module.C = C

-- How things stand: active, want ("on"/"off" waiting for a fight to end),
-- alpha (UIParent's before), kept (frames and what they had; held: those
-- frames as keys), down (the key's press seen), saved (the
-- cluster's scale and anchors before), x and y (where the minimap's centre
-- sits, from the screen's), dx and dy (the minimap's centre from the
-- cluster's bottom left), kind, route, list (the stops in use), pos, sizes
-- (each map's size in yards), the bar and its parts.
local S = {active = false, kept = {}, held = {}, sizes = {}, since = 0}
Module.S = S

local function Number(v)
    if issecretvalue and issecretvalue(v) then return nil end
    if type(v) == "number" and v == v and math.abs(v) ~= math.huge then return v end
end
local function Plain(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end
local function Pass(fine, ...) if fine then return ... end end
local function Ask(fn, ...)
    if type(fn) == "function" then return Pass(pcall(fn, ...)) end
end
-- frame:method(...) asked safely: its answers, or nothing.
local function Call(frame, method, ...)
    local fn = type(frame) == "table" and frame[method]
    if type(fn) == "function" then return Pass(pcall(fn, frame, ...)) end
end
local function Enabled() return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("farmMode") == true end
local function Fight() return InCombatLockdown and InCombatLockdown() and true or false end
local function Say(text) EraUI:Print(text) end
local function Kit() return EraUI.Look and EraUI.Look.Map end
local function Way() return EraUI.modules and EraUI.modules.Waypoints end
local function WayOn() return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("wayCommand") == true end
local function Pick(key, ids, fallback)
    local v = EraUI:GetSetting(key)
    for _, id in ipairs(ids) do if id == v then return v end end
    return fallback
end
Module.Active = function() return S.active end

---------------------------------------------------------------------------
-- Fading everything else
---------------------------------------------------------------------------

local function Kept()
    local list = {}
    for _, name in ipairs(C.KEEP) do
        local frame
        if type(name) == "table" then
            for _, one in ipairs(name) do frame = frame or rawget(_G, one) end
        else
            frame = rawget(_G, name)
        end
        if type(frame) == "table" and type(frame.SetIgnoreParentAlpha) == "function" then list[#list + 1] = frame end
    end
    return list
end

-- Each frame that stays and isn't kept yet: what it had noted, then told to
-- ignore the fade. Again on each check, for a frame made later (the
-- waypoint arrow appears with the first stop).
local function Keep()
    for _, frame in ipairs(Kept()) do
        if not S.held[frame] then
            local was = Plain(Call(frame, "IsIgnoringParentAlpha"))
            S.held[frame] = true
            S.kept[#S.kept + 1] = {frame = frame, was = was == true}
            Call(frame, "SetIgnoreParentAlpha", true)
        end
    end
end

local function Fade()
    S.alpha = Number(Call(UIParent, "GetAlpha")) or 1
    S.kept, S.held = {}, {}
    Keep()
    UIParent:SetAlpha(0)
end

local function Unfade()
    for _, kept in ipairs(S.kept) do Call(kept.frame, "SetIgnoreParentAlpha", kept.was) end
    S.kept, S.held = {}, {}
    UIParent:SetAlpha(S.alpha or 1)
end

---------------------------------------------------------------------------
-- The big minimap
---------------------------------------------------------------------------

local function Anchors(frame)
    local list = {}
    for i = 1, Number(Call(frame, "GetNumPoints")) or 0 do list[i] = {Call(frame, "GetPoint", i)} end
    return list
end

-- The cluster's scale that makes the minimap Minimap Size of the screen's
-- height, or nil.
local function ScaleFor(cluster)
    local now, tall = Number(Call(cluster, "GetScale")), Number(Call(Minimap, "GetHeight"))
    local ms, us = Number(Call(Minimap, "GetEffectiveScale")), Number(Call(UIParent, "GetEffectiveScale"))
    local screen = Number(Call(UIParent, "GetHeight"))
    if not (now and tall and ms and us and screen) or now <= 0 or tall <= 0 or ms <= 0 or us <= 0 then return nil end
    local want = screen * C.SIZES[Pick("farmModeSize", C.SIZE_IDS, "medium")]
    return math.max(.3, math.min(8, now * want / (tall * ms / us)))
end
Module.ScaleFor = ScaleFor

-- The minimap's centre from the cluster's bottom left, in UIParent's units.
local function Measure(cluster)
    local us, cs, ms = Number(Call(UIParent, "GetEffectiveScale")), Number(Call(cluster, "GetEffectiveScale")),
        Number(Call(Minimap, "GetEffectiveScale"))
    local left, bottom = Number(Call(cluster, "GetLeft")), Number(Call(cluster, "GetBottom"))
    local mx, my = Call(Minimap, "GetCenter")
    mx, my = Number(mx), Number(my)
    if us and cs and ms and left and bottom and mx and my and us > 0 then
        S.dx, S.dy = mx * ms / us - left * cs / us, my * ms / us - bottom * cs / us
    else
        S.dx, S.dy = nil, nil
    end
end

-- Where the minimap goes: the spot kept (farmModePosition, from the
-- screen's centre), or the middle of the right half.
local function Spot()
    local spot = EraUI:GetSetting("farmModePosition")
    if type(spot) == "table" and Number(spot.x) and Number(spot.y) then return spot.x, spot.y end
    return math.floor((Number(Call(UIParent, "GetWidth")) or 1024) / 4 + .5), 0
end

-- The minimap's centre put x, y from the screen's (kept on the screen).
local function Place(x, y)
    local cluster, kit = MinimapCluster, Kit()
    if not (cluster and kit and kit.MoveCluster) or Fight() then return false end
    local us, cs = Number(Call(UIParent, "GetEffectiveScale")), Number(Call(cluster, "GetEffectiveScale"))
    local wide, tall = Number(Call(UIParent, "GetWidth")), Number(Call(UIParent, "GetHeight"))
    if not (us and cs and wide and tall) or cs <= 0 then return false end
    x = math.max(-wide / 2, math.min(wide / 2, Number(x) or 0))
    y = math.max(-tall / 2, math.min(tall / 2, Number(y) or 0))
    S.x, S.y = x, y
    local k = us / cs
    if S.dx then
        kit.MoveCluster(cluster, {{"BOTTOMLEFT", UIParent, "BOTTOMLEFT", (wide / 2 + x - S.dx) * k, (tall / 2 + y - S.dy) * k}})
    else
        kit.MoveCluster(cluster, {{"CENTER", UIParent, "CENTER", x * k, y * k}})
    end
    return true
end

local function Grow(cluster, kit)
    local scale = ScaleFor(cluster) or (S.saved and S.saved.scale) or 1
    kit.farmScale = scale
    kit.SetClusterScale(cluster, scale)
    Measure(cluster)
end

-- Minimap Size changed while it's on: the new size, in the same spot.
function Module:Resize()
    local cluster, kit = MinimapCluster, Kit()
    if not (S.active and cluster and kit) or Fight() then return end
    Grow(cluster, kit)
    Place(S.x, S.y)
end

---------------------------------------------------------------------------
-- Routes
---------------------------------------------------------------------------

-- The skill a node needs, or nil when it isn't known.
function Module.Needed(name)
    if type(name) ~= "string" then return nil end
    return C.SKILL[(name:gsub("^Ooze Covered ", ""))]
end

-- Your Herbalism or Mining skill; 0 when the game says you haven't learned
-- it, nil when it won't say.
function Module.Skill(kind)
    local line, wanted = C.LINES[kind], C.PROFESSIONS[kind]
    if not line then return nil end
    local asked = false
    local info = Ask(C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID, line)
    if type(info) == "table" then
        local rank = Number(info.rank)
        if rank and rank > 0 then return rank end
    end
    if type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
        local fine, a, b, c, d, e = pcall(GetProfessions)
        if fine then
            asked = true
            for _, index in ipairs({Number(a) or 0, Number(b) or 0, Number(c) or 0, Number(d) or 0, Number(e) or 0}) do
                if index > 0 then
                    local name, _, rank, _, _, _, skillLine = Ask(GetProfessionInfo, index)
                    if (Number(skillLine) == line or Plain(name) == wanted) and Number(rank) then return rank end
                end
            end
        end
    end
    local count = Number(Ask(GetNumSkillLines))
    if count then
        asked = true
        for i = 1, count do
            local name, header, _, rank = Ask(GetSkillLineInfo, i)
            if Plain(name) == wanted and not Plain(header) and Number(rank) then return rank end
        end
    end
    return asked and 0 or nil
end

-- The route of this kind for the zone you're in (or the zone around the
-- map you're on), or nil.
function Module.RouteHere(kind)
    local data = EraUI.FarmRouteData
    if type(data) ~= "table" then return nil end
    local map = Number(Ask(C_Map and C_Map.GetBestMapForUnit, "player"))
    for _ = 1, 4 do
        if not map then return nil end
        for _, route in ipairs(data) do
            if route.ui == map and route.kind == kind then return route end
        end
        local info = Ask(C_Map and C_Map.GetMapInfo, map)
        map = type(info) == "table" and Number(info.parentMapID) or nil
    end
end

-- The route's stops in use (their numbers): all of them, or with Only What
-- I Can Gather (and a skill the game says) those your skill is enough for.
function Module.Stops(route)
    local list = {}
    local skill = EraUI:GetSetting("farmModeGatherOnly") ~= false and Module.Skill(route.kind) or nil
    for i, stop in ipairs(route.stops) do
        local need = skill and Module.Needed(route.nodes[stop[3]])
        if not need or need <= skill then list[#list + 1] = i end
    end
    return list
end

local function World(map, x, y)
    local spot = CreateVector2D and CreateVector2D(x, y) or {x = x, y = y}
    local continent, place = Ask(C_Map and C_Map.GetWorldPosFromMapPos, map, spot)
    if not Number(continent) or type(place) ~= "table" then return end
    local north, west = Number(place.x), Number(place.y)
    if north and west then return continent, north, west end
end

-- A map's width and height in yards, or nil.
local function Size(map)
    local known = S.sizes[map]
    if known ~= nil then return known or nil end
    local c1, n1, w1 = World(map, 0, 0)
    local c2, n2, w2 = World(map, 1, 1)
    local size = false
    if c1 and c2 and c1 == c2 then
        size = {math.abs(w2 - w1), math.abs(n2 - n1)}
        if size[1] <= 0 or size[2] <= 0 then size = false end
    end
    S.sizes[map] = size
    return size or nil
end

-- Where you are on a map, 0 to 1, or nil.
local function Here(map)
    local place = Ask(C_Map and C_Map.GetPlayerMapPosition, map, "player")
    if type(place) ~= "table" then return end
    local x, y = Number(place.x), Number(place.y)
    if x and y and (x ~= 0 or y ~= 0) then return x, y end
end

-- Yards from x, y to a stop (map 0 to 1, the stop in percent); with no size
-- for the map, nil and a distance in map units (good for comparing only).
function Module.Yards(map, x, y, stop)
    local dx, dy = stop[1] / 100 - x, stop[2] / 100 - y
    local size = Size(map)
    if not size then return nil, math.sqrt(dx * dx + dy * dy) end
    dx, dy = dx * size[1], dy * size[2]
    return math.sqrt(dx * dx + dy * dy)
end

-- The place in the list of the stop nearest you, or nil.
function Module.Nearest(route, list)
    local x, y = Here(route.ui)
    if not x then return nil end
    local best, near
    for i, index in ipairs(list) do
        local yards, apart = Module.Yards(route.ui, x, y, route.stops[index])
        local d = yards or apart
        if not near or d < near then best, near = i, d end
    end
    return best
end

local function Current()
    local route, index = S.route, S.list and S.pos and S.list[S.pos]
    return route and index and route.stops[index] or nil
end

local Paint -- below

-- The stop to the waypoint arrow (and so the compass strip), when Waypoints is on.
local function Send()
    local stop = Current()
    if stop then
        local route = S.route
        local way = Way()
        if WayOn() and way and type(way.Command) == "function" then
            pcall(way.Command, ("#%d %.1f %.1f %s"):format(route.ui, stop[1], stop[2], route.nodes[stop[3]] or "Stop"), C.TAG)
        end
    end
    Paint()
end

local function DropWay()
    local way = Way()
    if way and type(way.Drop) == "function" then pcall(way.Drop, C.TAG) end
end

-- Herbs ("herb"), Ore ("ore") or none (nil): the route for this zone,
-- starting at the stop nearest you.
function Module:Route(kind)
    S.kind = kind
    S.route, S.list, S.pos, S.yards = nil, nil, nil, nil
    DropWay()
    local route = kind and Module.RouteHere(kind)
    if route then
        S.route, S.list = route, Module.Stops(route)
        if #S.list > 0 then
            S.pos = Module.Nearest(route, S.list) or 1
            Send()
            return
        end
    end
    Paint()
end

-- The next stop (by 1) or the one before (by -1).
function Module:Step(by)
    if not (S.list and S.pos) or #S.list < 2 then return end
    S.pos = (S.pos - 1 + by) % #S.list + 1
    S.yards = nil
    Send()
end

-- 5 times a second while it's on: within 30 yards of the stop, on to the
-- next. And the fade kept (the AFK screen puts the interface back as it
-- closes).
local function Tick()
    if not Fight() then
        local afk = EraUI.modules and EraUI.modules.AFKScreen
        if not (afk and afk.active) and Number(Call(UIParent, "GetAlpha")) ~= 0 then UIParent:SetAlpha(0) end
        Keep()
    end
    local stop = Current()
    if not stop then return end
    local x, y = Here(S.route.ui)
    if not x then
        S.yards = nil
        Paint()
        return
    end
    local yards = Module.Yards(S.route.ui, x, y, stop)
    S.yards = yards
    if yards and yards <= C.NEAR and #S.list > 1 then Module:Step(1) else Paint() end
end
Module.Tick = Tick

---------------------------------------------------------------------------
-- The bar above the minimap
---------------------------------------------------------------------------

local function Text(parent, size, r, g, b)
    local text = parent:CreateFontString(nil, "OVERLAY")
    if text:SetFont(FONT, size, "") == false then text:SetFont("Fonts\\FRIZQT__.TTF", size, "") end
    text:SetShadowColor(0, 0, 0, 1)
    text:SetShadowOffset(1, -1)
    text:SetTextColor(r, g, b)
    return text
end

-- A button gold while picked.
local function Shade(button)
    if button.on then
        button:SetBackdropColor(.93, .75, .32, 1)
        button:SetBackdropBorderColor(.93, .75, .32, 1)
        button.label:SetTextColor(.1, .09, 0)
    else
        button:SetBackdropColor(.08, .08, .09, button.hover and 1 or .85)
        button:SetBackdropBorderColor(.541, .427, .169, 1)
        button.label:SetTextColor(1, 1, 1)
    end
end

local function Button(parent, label, width, onClick)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(width, 18)
    button:SetBackdrop({bgFile = SOLID, edgeFile = SOLID, edgeSize = 1})
    button.label = Text(button, 11, 1, 1, 1)
    button.label:SetPoint("CENTER", 0, 0)
    button.label:SetText(label)
    button:SetScript("OnClick", onClick)
    button:SetScript("OnEnter", function(self) self.hover = true; Shade(self) end)
    button:SetScript("OnLeave", function(self) self.hover = false; Shade(self) end)
    Shade(button)
    return button
end

local function Cursor()
    local x, y = GetCursorPosition()
    local us = Number(Call(UIParent, "GetEffectiveScale")) or 1
    return (Number(x) or 0) / us, (Number(y) or 0) / us
end

-- The drag let go: the spot kept.
local function Drop()
    S.drag = nil
    if Number(S.x) and Number(S.y) then
        EraUI:SetSetting("farmModePosition", {x = math.floor(S.x + .5), y = math.floor(S.y + .5)})
    end
end

local function OnUpdate(_, elapsed)
    local drag = S.drag
    if drag then
        if Fight() then
            Drop()
        else
            local cx, cy = Cursor()
            Place(drag[3] + cx - drag[1], drag[4] + cy - drag[2])
        end
    end
    S.since = S.since + (elapsed or 0)
    if S.since >= C.TICK then
        S.since = 0
        Tick()
    end
end

local function Build()
    if S.bar then return end
    local bar = CreateFrame("Frame", "EraUIFarmModeBar", UIParent, "BackdropTemplate")
    S.bar = bar
    bar:SetSize(C.WIDTH, C.HEIGHT)
    bar:SetFrameStrata("HIGH")
    bar:SetClampedToScreen(true)
    bar:SetIgnoreParentAlpha(true)
    bar:SetBackdrop({bgFile = SOLID, edgeFile = SOLID, edgeSize = 1})
    bar:SetBackdropColor(.04, .04, .05, .85)
    bar:SetBackdropBorderColor(.541, .427, .169, 1)
    bar:EnableMouse(true)
    bar:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" or not S.active or Fight() then return end
        local cx, cy = Cursor()
        S.drag = {cx, cy, S.x or 0, S.y or 0}
    end)
    bar:SetScript("OnMouseUp", function() if S.drag then Drop() end end)
    bar:SetScript("OnUpdate", OnUpdate)
    bar:Hide()
    local title = Text(bar, 12, 1, .82, 0)
    title:SetPoint("TOPLEFT", 8, -7)
    title:SetText("Farm Mode")
    local hint = Text(bar, 10, .6, .6, .6)
    hint:SetPoint("LEFT", title, "RIGHT", 8, 0)
    hint:SetText("Drag to move")
    S.close = Button(bar, "x", 18, function() Module:Set(false) end)
    S.close:SetPoint("TOPRIGHT", -4, -4)
    S.kinds = {}
    local last
    for i, id in ipairs(C.ROUTE_IDS) do
        local kind = id ~= "off" and id or nil
        local button = Button(bar, C.ROUTE_NAMES[i], i == 1 and 36 or 50, function() Module:Route(kind) end)
        button:SetPoint("TOPLEFT", last or bar, last and "TOPRIGHT" or "TOPLEFT", last and 4 or 8, last and 0 or -26)
        button.kind = kind
        S.kinds[#S.kinds + 1] = button
        last = button
    end
    -- Only What I Can Gather, as a small tick.
    local tick = CreateFrame("Button", nil, bar, "BackdropTemplate")
    S.tick = tick
    tick:SetSize(14, 14)
    tick:SetPoint("TOPRIGHT", -8, -28)
    tick:SetBackdrop({bgFile = SOLID, edgeFile = SOLID, edgeSize = 1})
    tick:SetBackdropColor(.08, .08, .09, 1)
    tick:SetBackdropBorderColor(.541, .427, .169, 1)
    tick.mark = tick:CreateTexture(nil, "OVERLAY")
    tick.mark:SetSize(8, 8)
    tick.mark:SetPoint("CENTER", 0, 0)
    tick.mark:SetColorTexture(.93, .75, .32, 1)
    tick:SetScript("OnClick", function()
        EraUI:SetSetting("farmModeGatherOnly", EraUI:GetSetting("farmModeGatherOnly") == false)
        if S.kind then Module:Route(S.kind) else Paint() end
    end)
    local only = Text(bar, 11, .9, .9, .9)
    only:SetPoint("RIGHT", tick, "LEFT", -5, 0)
    only:SetText("Only what I can gather")
    -- The stop you're headed for, with < and > to skip.
    S.back = Button(bar, "<", 18, function() Module:Step(-1) end)
    S.back:SetPoint("BOTTOMLEFT", 8, 6)
    S.next = Button(bar, ">", 18, function() Module:Step(1) end)
    S.next:SetPoint("BOTTOMRIGHT", -8, 6)
    S.line = Text(bar, 11, 1, 1, 1)
    S.line:SetPoint("LEFT", S.back, "RIGHT", 6, 0)
    S.line:SetPoint("RIGHT", S.next, "LEFT", -6, 0)
    S.line:SetJustifyH("CENTER")
    S.line:SetWordWrap(false)
    -- Escape turns it off: the game's own list of windows it closes
    -- (Look/Escape.lua), so the game menu doesn't open unseen.
    local ns = EraUI.Classic
    if ns and type(ns.CloseOnEscape) == "function" then ns.CloseOnEscape(bar, function() Module:Set(false) end) end
end

-- What the bar's line says.
function Module.Line()
    if not S.kind then return "Herbs or Ore for a route here." end
    local route = S.route
    if not route then return "No " .. (S.kind == "herb" and "herb" or "ore") .. " route in this zone." end
    local stop = Current()
    if not stop then return "Nothing here your skill can gather yet." end
    local text = ("Stop %d / %d%s%s"):format(S.pos, #S.list, DOT, route.nodes[stop[3]] or "?")
    if not WayOn() then
        text = text .. DOT .. ("%.1f, %.1f"):format(stop[1], stop[2])
    elseif S.yards then
        text = text .. DOT .. ("%d yd"):format(math.floor(S.yards + .5))
    end
    return text
end

function Paint()
    if Module.watch then Module.watch() end
    if not S.bar then return end
    for _, button in ipairs(S.kinds) do
        button.on = button.kind == S.kind
        Shade(button)
    end
    S.tick.mark:SetShown(EraUI:GetSetting("farmModeGatherOnly") ~= false)
    S.line:SetText(Module.Line())
end

local function PlaceBar()
    S.bar:ClearAllPoints()
    S.bar:SetPoint("BOTTOM", MinimapCluster, "TOP", 0, 4)
end

---------------------------------------------------------------------------
-- On and off
---------------------------------------------------------------------------

local function Enter()
    local cluster, kit = MinimapCluster, Kit()
    if not (cluster and Minimap and kit and kit.SetClusterScale and kit.MoveCluster and UIParent and UIParent.SetAlpha) then
        Say("Farm Mode can't start here: the minimap isn't ready.")
        return false
    end
    S.saved = {scale = Number(Call(cluster, "GetScale")) or 1, anchors = Anchors(cluster)}
    Grow(cluster, kit)
    Place(Spot())
    Fade()
    S.active = true
    Build()
    PlaceBar()
    S.since = 0
    S.bar:Show()
    -- /era (faded with the rest, but it would still take clicks).
    local settings = EraUI.settingsFrame
    if settings and settings.IsShown and settings:IsShown() then settings:Hide() end
    local auto = Pick("farmModeAutoRoute", C.ROUTE_IDS, "off")
    Module:Route(auto ~= "off" and auto or nil)
    Say("Farm Mode on. The x on its bar, Escape or /era farm turns it off.")
    return true
end

local function Leave()
    S.active, S.drag = false, nil
    S.kind, S.route, S.list, S.pos, S.yards = nil, nil, nil, nil, nil
    DropWay()
    if S.bar then S.bar:Hide() end
    Unfade()
    local cluster, kit, saved = MinimapCluster, Kit(), S.saved
    if kit then kit.farmScale = nil end
    if cluster and kit and saved then
        kit.SetClusterScale(cluster, saved.scale)
        if #saved.anchors > 0 then kit.MoveCluster(cluster, saved.anchors) end
    end
    S.saved = nil
    Paint()
    Say("Farm Mode off.")
    return true
end

-- On or off; in a fight, when it ends.
function Module:Set(on)
    on = on and true or false
    if on and not Enabled() then
        S.want = nil
        Say("Farm Mode is off. Turn it on in /era > Map & Minimap first.")
        return false
    end
    if Fight() then
        if on == S.active then S.want = nil else S.want = on and "on" or "off" end
        if S.want then
            Say(on and "Farm Mode starts when this fight ends." or "Farm Mode stops when this fight ends.")
        else
            Say(S.active and "Farm Mode stays on." or "Farm Mode stays off.")
        end
        Paint()
        return false
    end
    S.want = nil
    if on == S.active then return true end
    if on then return Enter() end
    return Leave()
end

function Module:Toggle()
    local goal = S.want or (S.active and "on" or "off")
    return self:Set(goal == "off")
end

function Module:Refresh()
    if not Enabled() then
        S.want = nil
        if S.active then self:Set(false) end
    elseif S.active and S.kind then
        self:Route(S.kind)
    end
    Paint()
end

local function OnEvent(_, event)
    if event == "PLAYER_REGEN_ENABLED" then
        local want = S.want
        if want then
            S.want = nil
            Module:Set(want == "on")
        end
    elseif event == "PLAYER_REGEN_DISABLED" then
        if S.drag then Drop() end
    elseif S.active then
        -- After a loading screen or a new screen size: the size and spot
        -- again (the game may have laid the cluster out anew), and the
        -- route for the zone you're in now.
        if event ~= "ZONE_CHANGED_NEW_AREA" then Module:Resize() end
        if event ~= "DISPLAY_SIZE_CHANGED" and event ~= "UI_SCALE_CHANGED" and S.kind then Module:Route(S.kind) end
    end
end

-- /era > Map & Minimap > Farm mode (Core/Settings.lua calls this with its
-- tick maker): the switch, then Start, Minimap Size, Only What I Can Gather
-- and Route, shown while it's on.
function Module:BuildRows(frame, MakeCheck)
    local Rows = EraUI.SettingsRows
    local switch = MakeCheck(frame, "Farm Mode", "farmMode", nil, "A big minimap, one bar and your frames, for herbing and mining.", false)
    switch.searchText = switch.searchText .. " farm farming herb herbs herbalism mine mining ore route routes gather gathering minimap big hide clean waypoint"
    local start
    local function Label()
        if start then start.button.label:SetText((S.want == "on" or (S.active and S.want ~= "off")) and "Stop" or "Start") end
    end
    start = Rows.ButtonRow(frame, "farmModeStart", "Start Farm Mode", "Start", function()
        Module:Toggle()
        Label()
    end)
    start:HookScript("OnShow", Label)
    Module.watch = Label
    start.summary = "The same as typing /era farm."
    start.searchText = "farm mode start stop begin end toggle"
    local function Choice(key, label, names, ids, fallback, summary, words, said, after)
        local row
        local function Index()
            local v = Pick(key, ids, fallback)
            for i, id in ipairs(ids) do if id == v then return i end end
            return 1
        end
        row = Rows.Choice(frame, key, label, names, function(index)
            if row.dependencyDisabled then row:SetChecked(); return end
            EraUI:SetSetting(key, ids[index] or fallback)
            row:SetChecked()
            if after then after() end
            EraUI:Status("Farm Mode: " .. said(names[index] or names[1]))
        end)
        row.SetChecked = function() Rows.SelectChoice(row, Index()) end
        row:HookScript("OnShow", function() row:SetChecked() end)
        row.summary, row.searchText = summary, words
    end
    Choice("farmModeSize", "Minimap Size", C.SIZE_NAMES, C.SIZE_IDS, "medium", "How much of the screen's height the minimap takes.",
        "farm mode minimap size big small medium large", function(name) return string.lower(name) .. " minimap." end,
        function() Module:Resize() end)
    local only = MakeCheck(frame, "Only What I Can Gather", "farmModeGatherOnly", nil, "The route skips spots your skill is too low for.", false)
    only.searchText = only.searchText .. " farm mode route skill herbalism mining level skip gather"
    Choice("farmModeAutoRoute", "Route", C.ROUTE_NAMES, C.ROUTE_IDS, "off", "The route that starts with Farm Mode.",
        "farm mode route herbs ore herb mining start auto", function(name)
            return name == "Off" and "no route to start with." or (string.lower(name) .. " route to start with.")
        end)
end

function Module:Initialize()
    S.events = CreateFrame("Frame")
    S.events:SetScript("OnEvent", OnEvent)
    for _, event in ipairs({"PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD",
        "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED"}) do
        pcall(S.events.RegisterEvent, S.events, event)
    end
    -- The key in Key Bindings: one switch a press (its down click; an up
    -- click with no down before it, from a mouse or a macro, counts too).
    local key = CreateFrame("Button", "EraUIFarmModeToggle", UIParent)
    key:RegisterForClicks("AnyDown", "AnyUp")
    key:SetScript("OnClick", function(_, _, down)
        if down then
            S.down = true
            Module:Toggle()
        elseif S.down then
            S.down = false
        else
            Module:Toggle()
        end
    end)
end

-- (For the test: the cluster's saved scale and anchors, and the waiting switch.)
function Module.Saved() return S.saved end
function Module.Want() return S.want end
