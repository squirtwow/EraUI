local _, EraUI = ...
-- Waypoints (/era > Map & Minimap): /way 45.2 60.1 Note marks a spot in the
-- zone you're in, /way Tanaris 45 60 one elsewhere and /way #1446 45 60 one on
-- a map by its number, the lines guides give. An arrow points the way with how
-- far it is, and each spot gets a pin on the world map. Reaching one clears it
-- and the arrow turns to the nearest one left. Right-click the arrow or a pin
-- to clear it; /way clear clears them all. Kept for this character.
--
-- /way is only taken while the option is on and no other addon has it;
-- /eraway does the same whoever has it. The pins sit on a layer of ours on the
-- map's canvas: none of the map's own pins or providers are used.
local Module = {}
EraUI:RegisterModule("Waypoints", Module)

local ARROW = "Interface\\AddOns\\EraUI\\Media\\BagArrow.tga" -- points up
local MOST, ARRIVED = 30, 10 -- spots kept; yards at which one clears
local ZONE_IDS, ZONE_TYPE = 3000, 3
local PIN = 16
local atan2 = math.atan2 or math.atan
local USAGE = "/way 45 60 Note, /way Tanaris 45 60, or /way clear."

local arrow, layer, events, zones
local pins = {}

local function Active()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("wayCommand") == true
end

local function Number(value)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == "number" and value == value then return value end
end

-- fn(...) asked safely: its answers, or nothing.
local function Pass(fine, ...) if fine then return ... end end
local function Ask(fn, ...)
    if type(fn) == "function" then return Pass(pcall(fn, ...)) end
end

local function List()
    EraUIClassicCharDB = EraUIClassicCharDB or {}
    if type(EraUIClassicCharDB.waypoints) ~= "table" then EraUIClassicCharDB.waypoints = {} end
    return EraUIClassicCharDB.waypoints
end

-- Where a spot is in the world: continent, then yards north and west.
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

-- Yards to a spot, and which way from where you face (nil when the game won't
-- say). No yards: why not.
local function Bearing(point)
    local here, north, west = Here()
    if not here then return nil, "No position here" end
    local there, toNorth, toWest = World(point.map, point.x, point.y)
    if not there then return nil, "Unknown place" end
    if here ~= there then return nil, "Another continent" end
    local up, left = toNorth - north, toWest - west
    local facing = Number(Ask(GetPlayerFacing))
    return math.sqrt(up * up + left * left), facing and atan2(left, up) - facing
end

-- Reading a /way line ---------------------------------------------------------

local function Plain(name)
    return (name:lower():gsub("[%s%p]", ""):gsub("^the", ""))
end

-- A zone's map by its name, or the start of one: the map the game can place.
local function Zone(name)
    if not zones then
        zones = {}
        for id = 1, ZONE_IDS do
            local info = Ask(C_Map and C_Map.GetMapInfo, id)
            if type(info) == "table" and info.mapType == ZONE_TYPE and type(info.name) == "string" then
                zones[#zones + 1] = {id = id, name = Plain(info.name)}
            end
        end
    end
    local want = Plain(name)
    if want == "" then return end
    local exact, start
    for _, zone in ipairs(zones) do
        if (zone.name == want or zone.name:sub(1, #want) == want) and World(zone.id, .5, .5) then
            if zone.name == want then exact = exact or zone.id else start = start or zone.id end
        end
    end
    return exact or start
end

-- map, x, y (0 to 1), note; or nil and what's wrong.
function Module.Parse(text)
    text = text:gsub(",", " ")
    local map, rest = text:match("^%s*#(%d+)%s+(.+)$")
    map = tonumber(map)
    local name, x, y, note
    if map then
        x, y, note = rest:match("^%s*(%d+%.?%d*)%s+(%d+%.?%d*)%s*(.-)%s*$")
    else
        name, x, y, note = text:match("^%s*(.-)%s*(%d+%.?%d*)%s+(%d+%.?%d*)%s*(.-)%s*$")
        if name and name ~= "" then
            map = Zone(name)
            if not map then return nil, "I don't know a zone called " .. name .. "." end
        else
            map = Number(Ask(C_Map and C_Map.GetBestMapForUnit, "player"))
        end
    end
    x, y = tonumber(x), tonumber(y)
    if not (map and x and y) or x > 100 or y > 100 then return nil, USAGE end
    note = note:gsub("|", ""):sub(1, 60)
    return map, x / 100, y / 100, note
end

-- The map pins ----------------------------------------------------------------

local Remove -- below

local function Pin(i)
    local pin = pins[i]
    if pin then return pin end
    pin = CreateFrame("Frame", nil, layer)
    pin:SetSize(PIN, PIN)
    pin:EnableMouse(true)
    pin:SetScript("OnMouseUp", function(self, button) if button == "RightButton" and self.point then Remove(self.point) end end)
    for _, part in ipairs({{PIN * .8, 0, 0, 0}, {PIN * .55, 1, .82, 0}}) do
        local square = pin:CreateTexture(nil, part[2] == 0 and "ARTWORK" or "OVERLAY")
        square:SetSize(part[1], part[1])
        square:SetPoint("CENTER")
        square:SetColorTexture(part[2], part[3], part[4], 1)
        square:SetRotation(math.pi / 4)
    end
    pin.label = pin:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmallOutline")
    pin.label:SetPoint("TOP", pin, "BOTTOM", 0, -1)
    pins[i] = pin
    return pin
end

-- Where a spot is on the map showing, 0 to 1.
local function OnMap(point, shown)
    if point.map == shown then return point.x, point.y end
    local continent, north, west = World(point.map, point.x, point.y)
    if not continent then return end
    local place = CreateVector2D and CreateVector2D(north, west) or {x = north, y = west}
    local _, spot = Ask(C_Map.GetMapPosFromWorldPos, continent, place, shown)
    if type(spot) ~= "table" then return end
    local x, y = Number(spot.x), Number(spot.y)
    if x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 then return x, y end
end

local function DrawPins()
    if not layer or not layer:IsVisible() then return end
    local map = WorldMapFrame
    local shown = Number(map:GetMapID())
    local wide, tall = Number(layer:GetWidth()), Number(layer:GetHeight())
    local scale = Number(Ask(map.GetCanvasScale, map)) or 1
    if scale <= 0 then scale = 1 end
    local used = 0
    if shown and wide and tall then
        for _, point in ipairs(List()) do
            local x, y = OnMap(point, shown)
            if x then
                used = used + 1
                local pin = Pin(used)
                pin.point = point
                pin:SetScale(1 / scale) -- the same size at any zoom
                pin:ClearAllPoints()
                pin:SetPoint("CENTER", layer, "TOPLEFT", x * wide * scale, -y * tall * scale)
                pin.label:SetText(point.note or "")
                pin:Show()
            end
        end
    end
    for i = used + 1, #pins do pins[i]:Hide() end
end

local function BuildLayer()
    local map = WorldMapFrame
    local canvas = map and Ask(map.GetCanvas, map)
    if layer or not canvas then return end
    layer = CreateFrame("Frame", nil, canvas)
    layer:SetAllPoints(canvas)
    layer:SetFrameLevel(2500)
    local since = 0
    layer:SetScript("OnShow", DrawPins)
    layer:SetScript("OnUpdate", function(_, elapsed)
        since = since + elapsed
        if since < .1 then return end
        since = 0
        DrawPins()
    end)
end

-- The arrow -------------------------------------------------------------------

local function PlaceArrow()
    local spot = type(EraUIDB.waypointPosition) == "table" and EraUIDB.waypointPosition or {}
    arrow:ClearAllPoints()
    arrow:SetPoint("CENTER", UIParent, "CENTER", Number(spot.x) or 0, Number(spot.y) or 260)
end

local function Current()
    local list = List()
    return list[#list]
end

local function Point()
    local point = Current()
    if not point then return arrow:Hide() end
    local yards, turn = Bearing(point)
    if yards and yards <= ARRIVED then
        if not point.tag then EraUI:Print("You're there" .. (point.note ~= "" and ": " .. point.note or "") .. ".") end
        return Remove(point)
    end
    arrow.far:SetText(yards and ("%d yards"):format(math.floor(yards + .5)) or turn)
    arrow.note:SetText(point.note ~= "" and point.note or point.zone or "")
    local pointing = yards and turn
    arrow.art:SetShown(pointing and true or false)
    if pointing then arrow.art:SetRotation(turn) end
end

local function BuildArrow()
    if arrow then return end
    arrow = CreateFrame("Frame", "EraUIWaypointArrow", UIParent)
    arrow:SetSize(120, 78)
    arrow:SetFrameStrata("MEDIUM")
    arrow:SetMovable(true)
    arrow:SetClampedToScreen(true)
    arrow:EnableMouse(true)
    arrow:RegisterForDrag("LeftButton")
    arrow:SetScript("OnDragStart", arrow.StartMoving)
    arrow:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local x, y = self:GetCenter()
        local midX, midY = UIParent:GetCenter()
        EraUIDB.waypointPosition = {x = x - midX, y = y - midY}
        PlaceArrow()
    end)
    arrow:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" and Current() then Remove(Current()) end
    end)
    arrow.art = arrow:CreateTexture(nil, "ARTWORK")
    arrow.art:SetTexture(ARROW)
    arrow.art:SetVertexColor(1, .82, 0)
    arrow.art:SetSize(40, 40)
    arrow.art:SetPoint("TOP", 0, -2)
    arrow.far = arrow:CreateFontString(nil, "OVERLAY", "GameFontHighlightOutline")
    arrow.far:SetPoint("TOP", 0, -46)
    arrow.note = arrow:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    arrow.note:SetPoint("TOP", arrow.far, "BOTTOM", 0, -2)
    arrow.note:SetWidth(200)
    arrow.note:SetWordWrap(false)
    local since = 0
    arrow:SetScript("OnUpdate", function(_, elapsed)
        since = since + elapsed
        if since < .05 then return end
        since = 0
        Point()
    end)
    PlaceArrow()
    arrow:Hide()
end

local function Show()
    local on = Active() and Current() ~= nil
    if on then BuildArrow() end
    if arrow then arrow:SetShown(on) end
    if on then BuildLayer(); Point() end
    if layer then layer:SetShown(on); DrawPins() end
end

-- Takes one off. The nearest one left goes last, where the arrow looks.
function Remove(point)
    local list = List()
    for i = #list, 1, -1 do if list[i] == point then table.remove(list, i) end end
    local best, near
    for i, other in ipairs(list) do
        local yards = Bearing(other)
        if yards and (not near or yards < near) then best, near = i, yards end
    end
    if best then
        local nearest = table.remove(list, best)
        list[#list + 1] = nearest
    end
    Show()
end

-- tag (another EraUI part's own spot, Farm Mode's next stop): set quietly,
-- in place of the spot it set before.
function Module.Command(text, tag)
    if type(tag) ~= "string" then tag = nil end -- (/way hands its chat box here)
    text = tostring(text or ""):match("^%s*(.-)%s*$")
    if not Active() then
        if tag then return end
        return EraUI:Print("Waypoints is off. Turn it on in /era > Map & Minimap.")
    end
    if tag then
        local map, x, y, note = Module.Parse(text)
        if not map then return end
        local list = List()
        for i = #list, 1, -1 do if list[i].tag == tag then table.remove(list, i) end end
        if #list >= MOST then table.remove(list, 1) end
        local info = Ask(C_Map and C_Map.GetMapInfo, map)
        list[#list + 1] = {map = map, x = x, y = y, note = note, zone = type(info) == "table" and info.name or nil, tag = tag}
        return Show()
    end
    local word = text:lower()
    if word == "clear" or word == "reset" or word == "reset all" then
        EraUIClassicCharDB.waypoints = {}
        Show()
        return EraUI:Print("Waypoints cleared.")
    end
    if text == "" then return EraUI:Print(USAGE) end
    local map, x, y, note = Module.Parse(text)
    if not map then return EraUI:Print(x) end
    local info = Ask(C_Map and C_Map.GetMapInfo, map)
    local zone = type(info) == "table" and info.name or nil
    local list = List()
    if #list >= MOST then table.remove(list, 1) end
    list[#list + 1] = {map = map, x = x, y = y, note = note, zone = zone}
    EraUI:Print(("Waypoint: %.1f, %.1f%s%s"):format(x * 100, y * 100, zone and " in " .. zone or "", note ~= "" and " (" .. note .. ")" or ""))
    Show()
end

-- The spot set with this tag taken off, quietly.
function Module.Drop(tag)
    if not tag then return end
    local list = List()
    for i = #list, 1, -1 do if list[i].tag == tag then table.remove(list, i) end end
    Show()
end

-- Whether another addon answers /way.
function Module.Taken()
    for name in pairs(SlashCmdList) do
        if name ~= "ERAUIWAY" then
            local i = 1
            local word = _G["SLASH_" .. name .. i]
            while type(word) == "string" do
                if word:lower() == "/way" then return true end
                i = i + 1
                word = _G["SLASH_" .. name .. i]
            end
        end
    end
    return false
end

function Module:Refresh()
    if Active() then
        SLASH_ERAUIWAY1 = "/eraway"
        if not self.Taken() then SLASH_ERAUIWAY2 = "/way" end
        SlashCmdList.ERAUIWAY = self.Command
        if not events then
            events = CreateFrame("Frame")
            events:SetScript("OnEvent", Show)
        end
        -- The map can load after this; zoning can change what the game says.
        events:RegisterEvent("ADDON_LOADED")
        events:RegisterEvent("PLAYER_ENTERING_WORLD")
    elseif events then
        events:UnregisterAllEvents()
    end
    Show()
end

-- After every addon has set up its commands.
function Module:Initialize()
    if not Active() then return end
    C_Timer.After(0, function() Module:Refresh() end)
end
