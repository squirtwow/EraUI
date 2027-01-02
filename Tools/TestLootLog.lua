-- Loot Log (Modules/LootExtras.lua): the lines it reads from Forever's own
-- sentences, when it takes the mouse, and its placing box.
local checks = 0
local function Equal(got, want, label)
    checks = checks + 1
    if got ~= want then error(label .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end
local on, timers, frames = { enabled = true, lootLog = true }, {}, {}
local EraUI = { modules = {}, GetSetting = function(_, key) return on[key] end }
function EraUI:RegisterModule(name, m) self.modules[name] = m end
EraUIDB = {}
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %s", "You receive loot: %sx%d"
LOOT_ITEM_PUSHED_SELF, LOOT_ITEM_PUSHED_SELF_MULTIPLE = "You receive item: %s", "You receive item: %sx%d"
C_Timer = { After = function(_, run) timers[#timers + 1] = run end }
C_Item = { GetItemIconByID = function(id) return id * 10 end }
local function Frame(kind, name)
    local f = { kind = kind, lines = {}, scripts = {}, shown = true }
    frames[#frames + 1] = f
    if name then _G[name] = f end
    function f:AddMessage(text) self.lines[#self.lines + 1] = text end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:SetShown(v) self.shown = v end
    function f:IsShown() return self.shown end
    function f:EnableMouse(v) self.mouse = v end
    function f:IsMouseOver() return self.over == true end
    function f:SetScript(key, run) self.scripts[key] = run end
    function f:CreateTexture() return Frame("Texture") end
    function f:CreateFontString() return Frame("FontString") end
    return setmetatable(f, { __index = function(_, key) if key:match("^%u") then return function() end end end })
end
CreateFrame = Frame
UIParent = Frame("Frame")
assert(loadfile("Modules/LootExtras.lua"))("EraUI", EraUI)
local L = EraUI.modules.LootExtras
L:Initialize()
local log, event = EraUILootLog, nil
for _, f in ipairs(frames) do if f.scripts.OnEvent then event = f.scripts.OnEvent end end
Equal(log.shown, true, "on: there from login")
Equal(log.mouse, false, "empty: never in the way of a click")
local linen = "|cffffffff|Hitem:2589::::|h[Linen Cloth]|h|r"
event(nil, "CHAT_MSG_LOOT", "You receive item: " .. linen .. "x5")
Equal(log.lines[1], "|T25890:14:14|t " .. linen .. " x5", "five given to you")
event(nil, "CHAT_MSG_LOOT", "You receive loot: " .. linen)
Equal(log.lines[2], "|T25890:14:14|t " .. linen, "one looted")
event(nil, "CHAT_MSG_LOOT", "Bob receives loot: " .. linen)
Equal(#log.lines, 2, "someone else's isn't yours")
Equal(log.mouse, true, "with lines: you can drag it")
Equal(log.back.shown, false, "no box behind loot")
log.over = true; timers[2]()
Equal(log.mouse, true, "not while you're on it")
log.over = false; timers[1](); Equal(log.mouse, true, "an older line's timer does nothing")
timers[3](); Equal(log.mouse, false, "then out of the way again")
L.Place()
Equal(log.back.shown and log.mouse, true, "ticked: its box shows, to drag")
Equal(log.lines[3]:find("Drag to move it", 1, true) ~= nil, true, "and says so")
timers[#timers](); Equal(log.back.shown, false, "the box goes")
on.lootLog = false; L:Refresh()
Equal(log.shown, false, "off: gone")
event(nil, "CHAT_MSG_LOOT", "You receive loot: " .. linen)
Equal(#log.lines, 3, "and quiet")
print("Loot log checks passed: " .. checks .. " assertions.")
