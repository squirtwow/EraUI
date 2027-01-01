-- Convenience (Modules/Convenience.lua: Hide Keybind Text, Hide Macro Names,
-- Hide Zone Text, Max Camera Zoom and more) on a small mock. Audit A15: a
-- burst of slot changes (a rank swap, a page change) or the other events it
-- listens to make one pass on the next frame, never one per event; a pass
-- still waits for the fight's end.
-- Run from the addon folder: fengari Tools/TestConvenience.lua
local checks = 0
local function Equal(actual, expected, label)
    checks = checks + 1
    assert(actual == expected, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

local settings = { hideKeybindText = true, hideMacroText = false }
local E = { modules = {} }
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return settings[key] end
EraUIDB = {}
local combat = false
InCombatLockdown = function() return combat end
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
local function NextFrame()
    local due = timers
    timers = {}
    for _, fn in ipairs(due) do fn() end
end
hooksecurefunc = function() end
local frames = {}
CreateFrame = function()
    local f = { events = {} }
    function f:RegisterEvent(event) self.events[event] = true end
    function f:SetScript(_, fn) self.onEvent = fn end
    frames[#frames + 1] = f
    return f
end
-- The bars' hotkey labels.
local function Label()
    local alpha = 1
    return {
        SetAlpha = function(_, value) alpha = value end,
        GetAlpha = function() return alpha end,
    }
end
for _, prefix in ipairs({ "ActionButton", "MultiBarBottomLeftButton" }) do
    for i = 1, 12 do _G[prefix .. i .. "HotKey"] = Label() end
end

assert(loadfile("Modules/Convenience.lua"))("EraUI", E)
local Module = E.modules.Convenience
Module:Initialize()
local events = frames[1]
local function Fire(event) events.onEvent(events, event) end
Equal(ActionButton1HotKey:GetAlpha(), 0, "Hide Keybind Text on: the label hidden at once")

-- A burst: one pass on the next frame.
local passes = 0
local refresh = Module.Refresh
function Module:Refresh(...) passes = passes + 1; return refresh(self, ...) end
for _ = 1, 180 do Fire("ACTIONBAR_SLOT_CHANGED") end
Fire("UPDATE_BINDINGS"); Fire("PLAYER_ENTERING_WORLD")
Equal(passes, 0, "A15: 180 slot changes and more: no pass yet")
NextFrame()
Equal(passes, 1, "A15: one pass on the next frame")
NextFrame()
Equal(passes, 1, "A15: and only one")
Fire("ACTIONBAR_SLOT_CHANGED")
NextFrame()
Equal(passes, 2, "A15: a later change: its own pass")
-- In a fight the pass waits for its end, as before.
combat = true
Fire("ACTIONBAR_SLOT_CHANGED")
NextFrame()
Equal(Module.pending, true, "A15: in a fight the pass is kept for its end")
combat = false
Fire("PLAYER_REGEN_ENABLED")
NextFrame()
Equal(Module.pending, false, "A15: and runs once it ends")
-- A switch in /era still applies at once.
settings.hideKeybindText = false
passes = 0
Module:Refresh()
Equal(passes .. " " .. ActionButton1HotKey:GetAlpha(), "1 1", "a switch applies at once, the label back")

-- White Zone Name: white after each of the game's own colours, live, and the
-- game's colour back when it goes off.
do
    local colour
    MinimapZoneText = { SetTextColor = function(_, r, g, b) colour = r .. "," .. g .. "," .. b end }
    local kind = "sanctuary"
    C_PvP = { GetZonePVPInfo = function() return kind end }
    NORMAL_FONT_COLOR = { r = 1, g = .82, b = 0 }
    Minimap_Update = function() MinimapZoneText:SetTextColor(.41, .8, .94) end
    local hooks = 0
    hooksecurefunc = function(name, after)
        if name ~= "Minimap_Update" then return end
        hooks = hooks + 1
        local before = _G[name]
        _G[name] = function() before(); after() end
    end
    Module:Refresh()
    Equal(tostring(colour) .. " " .. hooks, "nil 0", "White Zone Name off: nothing touched or hooked")
    settings.whiteZoneName = true
    Module:Refresh()
    Equal(colour, "1,1,1", "switched on: white at once")
    colour = nil
    Minimap_Update()
    Equal(colour, "1,1,1", "a new zone: white again after the game's blue")
    Module:Refresh()
    Equal(hooks, 1, "one hook only")
    settings.whiteZoneName = false
    Module:Refresh()
    Equal(colour, "0.41,0.8,0.94", "switched off: the game's colour back")
    Minimap_Update()
    Equal(colour, "0.41,0.8,0.94", "and left alone after that")
    settings.whiteZoneName = true; Module:Refresh(); kind = nil; settings.whiteZoneName = false; Module:Refresh()
    Equal(colour, "1,0.82,0", "a zone nobody holds: the game's gold")
end

print("Convenience checks passed: " .. checks .. " assertions.")
