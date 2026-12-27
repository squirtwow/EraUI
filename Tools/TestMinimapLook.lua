-- Look-around Minimap (Modules/MinimapLook.lua and Modules/MinimapLookView.lua)
-- against a small mock game: off makes nothing; on, its catcher takes the
-- mouse only with the key held over the map (inside the circle when round);
-- a drag pans and the wheel zooms (out to the continent and back in); it
-- goes back on moving, after 6 seconds idle, on right-click, Escape and a
-- fight; nothing is ever called on the game's minimap but a read of its zoom.
-- Run: & 'C:\AddonDev\_Toolchain\lua-check\node_modules\.bin\fengari.cmd' Tools/TestMinimapLook.lua
local unpack = unpack or table.unpack
local checks = 0
local function Equal(got, want, what)
    checks = checks + 1
    if got ~= want then error(what .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end
local function Near(got, want, what, eps)
    checks = checks + 1
    if type(got) ~= "number" or math.abs(got - want) > (eps or 1e-4) then
        error(what .. ": expected about " .. tostring(want) .. ", got " .. tostring(got), 2)
    end
end

-- Frames: every method a no-op unless the test needs what it did. Every
-- frame stands where the minimap does: 140 x 140, its top left at 0, 140.
local made = {}
local masks = 0
local function Frame(name)
    local f = {shown = true, scripts = {}, events = {}, mouse = false, wheel = false, alpha = 1, text = "", name = name}
    setmetatable(f, {__index = function() return function() end end})
    function f:SetScript(event, fn) self.scripts[event] = fn end
    function f:GetScript(event) return self.scripts[event] end
    function f:Show() self.shown = true end
    function f:Hide()
        local was = self.shown
        self.shown = false
        if was and self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    function f:SetShown(on) if on then self:Show() else self:Hide() end end
    function f:IsShown() return self.shown end
    function f:SetAlpha(a) self.alpha = a end
    function f:EnableMouse(on) self.mouse = on end
    function f:EnableMouseWheel(on) self.wheel = on end
    function f:RegisterEvent(event) self.events[event] = true end
    function f:UnregisterAllEvents() self.events = {} end
    function f:SetText(text) self.text = text end
    function f:SetFont() return true end
    function f:GetWidth() return 140 end
    function f:GetHeight() return 140 end
    function f:GetEffectiveScale() return 1 end
    function f:GetLeft() return 0 end
    function f:GetTop() return 140 end
    function f:GetCenter() return 70, 70 end
    function f:GetFrameLevel() return 5 end
    function f:AddMaskTexture() masks = masks + 1 end
    function f:RemoveMaskTexture() masks = masks - 1 end
    function f:CreateTexture() return Frame() end
    function f:CreateMaskTexture() return Frame() end
    function f:CreateFontString() return Frame() end
    made[#made + 1] = f
    if name then _G[name] = f end
    return f
end
_G.CreateFrame = function(_, name) return Frame(name) end
_G.UIParent = Frame()
made = {}
_G.UISpecialFrames = {}

-- The game's minimap, a spy: every call and every key written is noted.
local minimapCalls, minimapWrites = {}, {}
_G.Minimap = setmetatable({}, {
    __index = function(_, key)
        return function()
            minimapCalls[#minimapCalls + 1] = key
            if key == "GetZoom" then return 0 end
        end
    end,
    __newindex = function(_, key) minimapWrites[#minimapWrites + 1] = key end,
})

-- The game.
local SECRET = setmetatable({}, {__tostring = function() return "secret" end})
_G.issecretvalue = function(v) return v == SECRET end
local now, combat, buttonDown = 100, false, false
local keys = {alt = false, ctrl = false, shift = false}
local cursor = {70, 70}
local spot = {x = .5, y = .5}
local secretSize = false
_G.GetTime = function() return now end
_G.InCombatLockdown = function() return combat end
_G.IsAltKeyDown = function() return keys.alt end
_G.IsControlKeyDown = function() return keys.ctrl end
_G.IsShiftKeyDown = function() return keys.shift end
_G.IsMouseButtonDown = function() return buttonDown end
_G.GetCursorPosition = function() return cursor[1], cursor[2] end
_G.GetPlayerFacing = function() return 1 end
_G.IsIndoors = function() return false end
local ZONE, CONTINENT, WORLD = 1440, 1414, 946
local RECT = {.4, .6, .4, .6} -- the zone on its continent: x0, x1, y0, y1
local function Layer() return {{layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256, minScale = 1, maxScale = 4}} end
local tiles = {}
for i = 1, 12 do tiles[i] = 1000 + i end
_G.C_Map = {
    GetBestMapForUnit = function() return ZONE end,
    GetMapArtLayers = function(id) if id == ZONE or id == CONTINENT then return Layer() end end,
    GetMapArtLayerTextures = function(id) if id == ZONE or id == CONTINENT then return tiles end end,
    GetMapArtID = function(id) return id end,
    GetMapInfo = function(id)
        if id == ZONE then return {name = "Ashenvale", mapType = 3, parentMapID = CONTINENT} end
        if id == CONTINENT then return {name = "Kalimdor", mapType = 2, parentMapID = WORLD} end
        if id == WORLD then return {name = "Azeroth", mapType = 1, parentMapID = 0} end
    end,
    GetMapRectOnMap = function(child, parent) if child == ZONE and parent == CONTINENT then return unpack(RECT) end end,
    GetMapInfoAtPosition = function(id, u, v)
        if id == CONTINENT and u >= RECT[1] and u <= RECT[2] and v >= RECT[3] and v <= RECT[4] then return {mapID = ZONE} end
    end,
    GetMapWorldSize = function(id)
        if secretSize then return SECRET, SECRET end
        if id == ZONE then return 4000, 4000 * 668 / 1002 end
        if id == CONTINENT then return 20000, 20000 * 668 / 1002 end
    end,
    GetPlayerMapPosition = function(id)
        if id == ZONE then return {x = spot.x, y = spot.y} end
        if id == CONTINENT then return {x = RECT[1] + spot.x * (RECT[2] - RECT[1]), y = RECT[3] + spot.y * (RECT[4] - RECT[3])} end
    end,
}
_G.C_MapExplorationInfo = {GetExploredMapTextures = function()
    return {{offsetX = 0, offsetY = 0, textureWidth = 300, textureHeight = 200, fileDataIDs = {1, 2}, isShownByMouseOver = false,
        isDrawOnTopLayer = false}}
end}

-- EraUI's own bits the module uses.
local E = {modules = {}, settings = {enabled = true}}
_G.EraUIDB = E.settings
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return EraUIDB[key] end
function E:GetSavedSetting(key) return EraUIDB[key] end
function E:SetSetting(key, value) EraUIDB[key] = value end
local said = {}
function E:Status(text) said[#said + 1] = text end
assert(loadfile("Modules/MinimapLookView.lua"))("EraUI", E)
assert(loadfile("Modules/MinimapLook.lua"))("EraUI", E)
local M, V = E.modules.MinimapLook, E.MinimapLookView

-- One frame of the game: each shown frame's OnUpdate.
local function Step(dt)
    now = now + dt
    for _, f in ipairs(made) do
        if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, dt) end
    end
end
local function Steps(n, dt) for _ = 1, n do Step(dt) end end
local function Event(name) M:Catcher().scripts.OnEvent(M:Catcher(), name) end
local function Hold(key, down)
    keys[key] = down
    Event("MODIFIER_STATE_CHANGED")
end

-- Off: nothing made.
M:Initialize()
Equal(#made .. " " .. #UISpecialFrames, "0 0", "off by default: no frame made, nothing listed for Escape")

-- On: the catcher over the minimap, mouse off, the panel hidden.
EraUIDB.minimapLook = true
M:Refresh()
local catcher, panel = M:Catcher(), M:Panel()
Equal(tostring(catcher.mouse) .. " " .. tostring(catcher.wheel) .. " " .. tostring(panel.shown), "false false false",
    "on: the catcher takes no mouse, the panel hidden")
Equal(catcher.events.MODIFIER_STATE_CHANGED and catcher.events.PLAYER_REGEN_DISABLED and true, true, "it listens for the key and fights")
Equal(#UISpecialFrames .. " " .. UISpecialFrames[1], "1 EraUIMinimapLook", "listed once for Escape, by name")
Equal(panel, _G.EraUIMinimapLook, "the panel is the frame Escape hides")

-- The mouse: only with the key held, over the map, inside the circle.
Step(.1)
Equal(catcher.mouse, false, "pointer over the map, no key: the mouse goes through")
Hold("alt", true)
Equal(tostring(catcher.mouse) .. " " .. tostring(catcher.wheel), "true true", "Alt held over the map: mouse and wheel taken")
cursor = {4, 4}
Step(.06)
Equal(catcher.mouse, false, "the round map's corner: not over the map")
_G.GetMinimapShape = function() return "SQUARE" end
Hold("alt", true)
Equal(catcher.mouse, true, "a square minimap: its corner is the map")
_G.GetMinimapShape = nil
Hold("alt", true)
cursor = {200, 70}
Step(.06)
Equal(catcher.mouse, false, "pointer off the map: the mouse goes through")
cursor = {70, 70}
Step(.06)
Equal(catcher.mouse, true, "back over it: taken again")
Hold("alt", false)
Equal(tostring(catcher.mouse) .. " " .. tostring(catcher.wheel), "false false", "Alt let go: the mouse goes through")
Equal(catcher.scripts.OnUpdate, nil, "and the pointer watch stops")
EraUIDB.minimapLookKey = "ctrl"
Hold("alt", true)
Equal(catcher.mouse, false, "Key set to Ctrl: Alt does nothing")
Hold("ctrl", true)
Equal(catcher.mouse, true, "Ctrl held: taken")
keys.alt = false
Hold("ctrl", false)
EraUIDB.minimapLookKey = nil

-- Opening with a drag: centred on you at the minimap's own scale.
Hold("alt", true)
buttonDown = true
catcher.scripts.OnMouseDown(catcher, "LeftButton")
local cam = V.Camera()
Equal(tostring(panel.shown) .. " " .. tostring(M:Looking()) .. " " .. V.Shown().id, "true true 1440", "a drag opens it on your zone")
Near(cam.z, 4000 / (466 + 2 / 3), "the zoom: the zone's yards over the minimap's 466 yards across")
Near(cam.cx, .5, "centred on you (x)")
Near(cam.cy, .5, "centred on you (y)")
Equal(masks > 0, true, "the round minimap: the map masked round")
Step(.1)
local arrow = V.Arrow()
Equal(arrow.shown, true, "your arrow shows")
local s = cam.z * 140 / 1002
cursor = {80, 70}
Step(.016)
Near(cam.cx, .5 - 10 / (s * 1002), "dragged 10 px right: the map moved under the pointer")
Near(cam.cy, .5, "and not up or down")
buttonDown = false
catcher.scripts.OnMouseUp(catcher, "LeftButton")
Step(.016)
Equal(V.Dragging(), false, "let go: the drag ends")

-- The wheel: out toward the pointer, then the continent, then back in.
local before = cam.z
catcher.scripts.OnMouseWheel(catcher, -1)
Steps(60, .016)
Near(cam.z, before / 1.25, "one notch out")
local wentOut = false
for _ = 1, 40 do
    catcher.scripts.OnMouseWheel(catcher, -1)
    Steps(40, .016)
    if V.Shown().id == CONTINENT and not V.Switching() then wentOut = true break end
end
Equal(wentOut, true, "past the whole zone: out to the continent")
Equal(tostring(M:Looking()) .. " " .. cam.z, "true 1", "still looking, the continent whole")
cursor = {70, 70}
local wentIn = false
for _ = 1, 40 do
    catcher.scripts.OnMouseWheel(catcher, 1)
    Steps(40, .016)
    if V.Shown().id == ZONE and not V.Switching() then wentIn = true break end
end
Equal(wentIn, true, "in past the continent's most: back to the zone under the pointer")
Equal(cam.z, 1, "the zone whole")
for _ = 1, 30 do catcher.scripts.OnMouseWheel(catcher, 1); Steps(30, .016) end
Near(cam.z, 4000 / (466 + 2 / 3), "in no further than the minimap's own scale")

-- Back to the minimap: after 6 seconds idle.
Hold("alt", false)
Steps(11, .5)
Equal(panel.shown, true, "5.5 seconds idle: still there")
Steps(3, .5)
Equal(tostring(panel.shown) .. " " .. tostring(M:Looking()), "false false", "6 seconds idle: it fades back")
Equal(panel.alpha, 1, "and is whole again for next time")

local function Open()
    Hold("alt", true)
    catcher.scripts.OnMouseDown(catcher, "LeftButton")
    catcher.scripts.OnMouseUp(catcher, "LeftButton")
    Equal(M:Looking(), true, "opened")
end
-- Moving.
Open()
Steps(3, .1)
Equal(panel.shown, true, "standing still: it stays")
spot.x = .51
Step(.1)
Equal(M:State().fade ~= nil, true, "moving: it starts to fade")
Step(.1)
Equal(panel.alpha < 1 and panel.shown, true, "fading")
Steps(5, .1)
Equal(panel.shown, false, "moving: back to the minimap")
spot.x = .5
-- Right-click.
Open()
catcher.scripts.OnMouseDown(catcher, "RightButton")
Steps(5, .1)
Equal(panel.shown, false, "right-click: back to the minimap")
-- Escape (the game hides each listed window).
Open()
for _, name in ipairs(UISpecialFrames) do if _G[name]:IsShown() then _G[name]:Hide() end end
Equal(tostring(panel.shown) .. " " .. tostring(M:Looking()), "false false", "Escape: back at once")
-- A fight.
Open()
combat = true
Event("PLAYER_REGEN_DISABLED")
Equal(tostring(panel.shown) .. " " .. tostring(catcher.mouse), "false false", "a fight: hidden, the mouse goes through")
Hold("alt", true)
catcher.scripts.OnMouseDown(catcher, "LeftButton")
catcher.scripts.OnMouseWheel(catcher, -1)
Equal(tostring(catcher.mouse) .. " " .. tostring(panel.shown), "false false", "in the fight: Alt, a press and the wheel do nothing")
combat = false
Event("PLAYER_REGEN_ENABLED")
Equal(catcher.mouse, true, "the fight over, Alt still held: taken again")
catcher.scripts.OnMouseWheel(catcher, 1)
Equal(panel.shown, false, "scrolling up doesn't open it")
catcher.scripts.OnMouseWheel(catcher, -1)
Equal(panel.shown, true, "scrolling down opens it")
Event("ZONE_CHANGED_NEW_AREA")
Equal(panel.shown, false, "a new zone: back at once")

-- A secret from the game is never counted.
secretSize = true
Equal(V.Near({id = ZONE, lo = 1, W = 1002, H = 668}, 140, 140), V.L.FALLBACK, "a secret map size: the plain start zoom")
secretSize = false

-- Off: the catcher hidden, nothing listened to.
EraUIDB.minimapLook = false
M:Refresh()
Equal(tostring(catcher.shown) .. " " .. tostring(catcher.mouse) .. " " .. tostring(next(catcher.events)), "false false nil",
    "off: hidden, no mouse, no events")
catcher.scripts.OnEvent(catcher, "MODIFIER_STATE_CHANGED")
Equal(catcher.mouse, false, "off: Alt does nothing")

-- The game's minimap: only its zoom read; no script, hook, zoom or key.
local seen = {}
for _, name in ipairs(minimapCalls) do seen[name] = true end
for name in pairs(seen) do Equal(name, "GetZoom", "the only call on the minimap") end
Equal(seen.GetZoom, true, "its zoom read to match its scale")
Equal(#minimapWrites, 0, "no key written on the minimap")

-- The rows: the switch and the Key choice.
local rows = {}
E.SettingsRows = {
    Choice = function(_, key, label, names, pick)
        local row = Frame()
        row.dependencyDisabled = false
        function row:HookScript() end
        rows[key] = {row = row, label = label, names = names, pick = pick}
        return row
    end,
    SelectChoice = function(row, index) row.index = index end,
}
local ticks = {}
M:BuildRows(Frame(), function(_, label, key) ticks[key] = label; return {searchText = label} end)
Equal(ticks.minimapLook, "Look-around Minimap", "the switch")
Equal(table.concat(rows.minimapLookKey.names, " "), "Alt Ctrl Shift", "the Key choice")
rows.minimapLookKey.pick(3)
Equal(tostring(EraUIDB.minimapLookKey) .. " " .. tostring(rows.minimapLookKey.row.index), "shift 3", "Shift picked and shown")

print("Look-around Minimap checks passed: " .. checks .. " assertions.")
