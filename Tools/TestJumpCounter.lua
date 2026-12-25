-- Jump Counter (Modules/JumpCounter.lua) against a small mock game: off by
-- default with nothing hooked or shown; on, each jump from the ground adds
-- one for this character, never a press in the air, swimming, flying or on
-- a flight path; All Characters adds up every character's; the count and
-- its place are kept; unlocked it drags, right-click locks; off, it hides
-- and stops counting.
-- Run: & 'C:\AddonDev\_Toolchain\lua-check\node_modules\.bin\fengari.cmd' Tools/TestJumpCounter.lua
local checks = 0
local function Equal(got, want, what)
    checks = checks + 1
    if got ~= want then error(what .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end

-- A frame: every method a no-op unless the test needs what it did.
local made = {}
local function Frame(name)
    local f = {shown = true, scripts = {}, points = {}, text = "", events = {}, mouse = false, name = name}
    setmetatable(f, {__index = function(_, key) return function() end end})
    function f:SetScript(event, fn) self.scripts[event] = fn end
    function f:GetScript(event) return self.scripts[event] end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:SetShown(on) self.shown = on and true or false end
    function f:IsShown() return self.shown end
    function f:SetText(text) self.text = text end
    function f:GetText() return self.text end
    function f:GetStringWidth() return #tostring(self.text) * 6 end
    function f:SetPoint(...) self.points[#self.points + 1] = {...} end
    function f:ClearAllPoints() self.points = {} end
    function f:EnableMouse(on) self.mouse = on end
    function f:RegisterEvent(event) self.events[event] = true end
    function f:SetSize(w, h) self.w, self.h = w, h end
    function f:CreateFontString() return Frame() end
    function f:CreateTexture() return Frame() end
    function f:GetLeft() return self.left end
    function f:GetTop() return self.top end
    function f:GetHeight() return 768 end
    made[#made + 1] = f
    if name then _G[name] = f end
    return f
end
_G.CreateFrame = function(_, name) return Frame(name) end
_G.UIParent = Frame()
_G.STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
local falling, swimming, flying, taxi, guid = false, false, false, false, "Player-1-A"
_G.IsFalling = function() return falling end
_G.IsSwimming = function() return swimming end
_G.IsFlying = function() return flying end
_G.UnitOnTaxi = function() return taxi end
_G.UnitGUID = function() return guid end
local jumpHooks = {}
_G.JumpOrAscendStart = function() for _, fn in ipairs(jumpHooks) do fn() end end
local hookCalls = 0
_G.hooksecurefunc = function(name, fn)
    assert(name == "JumpOrAscendStart", "only the jump is hooked")
    hookCalls = hookCalls + 1
    jumpHooks[#jumpHooks + 1] = fn
end

-- EraUI's own bits the module uses.
local E = {modules = {}, settings = {enabled = true}}
_G.EraUIDB = E.settings
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return EraUIDB[key] end
function E:SetSetting(key, value) EraUIDB[key] = value end
local saves = 0
function E:SaveSettings() saves = saves + 1 end
assert(loadfile("Modules/JumpCounter.lua"))("EraUI", E)
local M = E.modules.JumpCounter

-- Steps one frame: the counter reads whether you're in the air.
local function Frame1()
    for _, f in ipairs(made) do
        if f.scripts.OnUpdate then f.scripts.OnUpdate(f, .016) end
    end
end
local function Jump()
    Frame1()
    JumpOrAscendStart()
    falling = true -- the jump starts the fall
    Frame1()
end
local function Land() falling = false; Frame1() end

M:Initialize()
Equal(hookCalls .. " " .. tostring(_G.EraUIJumpCounter), "0 nil", "off by default: nothing hooked, nothing made")
Jump(); Land()
Equal(EraUIDB.jumpCounts, nil, "off: no jump counted")

EraUIDB.jumpCounter = true
M:Refresh()
local box = _G.EraUIJumpCounter
Equal(hookCalls .. " " .. tostring(box.shown), "1 true", "on: the jump hooked once, the counter shown")
Jump(); Land()
Jump(); Land()
Equal(M:Mine(), 2, "two jumps from the ground: two")
Jump()
JumpOrAscendStart() -- pressed again in the air
Land()
Equal(M:Mine(), 3, "a press in the air isn't a jump")
falling = true; Frame1() -- off a ledge
JumpOrAscendStart()
Land()
Equal(M:Mine(), 3, "falling off a ledge and pressing jump: not a jump")
swimming = true; JumpOrAscendStart(); swimming = false
flying = true; JumpOrAscendStart(); flying = false
taxi = true; JumpOrAscendStart(); taxi = false
Equal(M:Mine(), 3, "swimming up, flying or on a flight path: not jumps")
Frame1(); JumpOrAscendStart(); JumpOrAscendStart(); Land()
Equal(M:Mine(), 4, "two presses before the next frame: one jump")

-- Another character's count, and All Characters.
EraUIDB.jumpCounts["Player-1-B"] = 10
EraUIDB.jumpCounts["Player-1-C"] = "odd"
Equal(M:All(), 14, "all characters: 4 + 10, anything odd left out")
M:Refresh()
local texts = {}
for _, f in ipairs(made) do if f.text ~= "" then texts[#texts + 1] = f.text end end
local seen = table.concat(texts, "|")
Equal(seen:find("All characters", 1, true), nil, "All Characters off: no second line")
EraUIDB.jumpCounterAll = true
M:Refresh()
texts = {}
for _, f in ipairs(made) do if f.text ~= "" and f.shown then texts[#texts + 1] = f.text end end
seen = table.concat(texts, "|")
Equal(seen:find("All characters: 14", 1, true) ~= nil and seen:find("|4|", 1, true) ~= nil, true,
    "All Characters on: your 4, and 14 for them all")
EraUIDB.jumpCounts["Player-1-B"] = 12345
M:Refresh()
texts = {}
for _, f in ipairs(made) do if f.shown then texts[#texts + 1] = f.text end end
Equal(table.concat(texts, "|"):find("All characters: 12,349", 1, true) ~= nil, true, "big numbers get commas")

-- Moving it: unlocked it takes the mouse and drags; right-click locks and the place is kept.
Equal(box.mouse, false, "locked: the mouse goes through")
local watched
M.watch = function(on) watched = on end
Equal(M:SetUnlocked(true), true, "unlocks while shown")
Equal(tostring(box.mouse) .. " " .. tostring(watched), "true true", "unlocked: it takes the mouse, the /era button told")
box.scripts.OnDragStart(box)
box.left, box.top = 100, 600
box.scripts.OnDragStop(box)
Equal(EraUIDB.jumpCounterPosition.x .. " " .. EraUIDB.jumpCounterPosition.y .. " " .. saves, "100 -168 1", "dropped: its place kept")
box.scripts.OnMouseUp(box, "RightButton")
Equal(tostring(M.unlocked) .. " " .. tostring(box.mouse) .. " " .. tostring(watched), "false false false", "right-click locks it")
M:ResetPosition()
Equal(EraUIDB.jumpCounterPosition, nil, "Reset Position forgets the place")
-- The game turns the mouse on as a frame gets mouse handlers: off again
-- after every refresh while locked, kept on while unlocked.
box.mouse = true
M:Refresh()
local locked = tostring(box.mouse)
M:SetUnlocked(true)
M:Refresh()
Equal(locked .. " " .. tostring(box.mouse), "false true", "a refresh: mouse off while locked, on while moving")
M:SetUnlocked(false)

-- Off: hidden, the hook left (it can't be undone) but counting nothing.
EraUIDB.jumpCounter = false
M:Refresh()
Jump(); Land()
Equal(tostring(box.shown) .. " " .. M:Mine() .. " " .. hookCalls .. " " .. tostring(M:SetUnlocked(true)), "false 4 1 false",
    "off: hidden, no jump counted, never hooked twice, can't unlock")
EraUIDB.jumpCounter = true
M:Refresh()
Equal(hookCalls, 1, "on again: still one hook")

print("Jump Counter checks passed: " .. checks .. " assertions.")
