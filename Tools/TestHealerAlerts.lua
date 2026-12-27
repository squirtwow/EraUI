-- Healer Alerts (Modules/HealerAlerts.lua) against a small mock game: off by
-- default with nothing made or heard; on, the game's red error lines for line
-- of sight and mana become lines on screen (its own strings, or the words in
-- them), secret or other errors don't; stuns and silences show with how long,
-- roots don't; aggro shows once as it starts, only in a group; Low mana's
-- alpha is the game's own curve answer, never read; group chat only with its
-- tick, in a group, once in 10 seconds a kind, through pcall; the sound tick;
-- moving and resetting; off, it hides and hears nothing.
-- Run: & 'C:\AddonDev\_Toolchain\lua-check\node_modules\.bin\fengari.cmd' Tools/TestHealerAlerts.lua
local checks = 0
local function Equal(got, want, what)
    checks = checks + 1
    if got ~= want then error(what .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end

-- A frame: every method a no-op unless the test needs what it did.
local made = {}
local function Frame(name)
    local f = {shown = true, scripts = {}, points = {}, text = "", events = {}, mouse = false, name = name, alpha = 1}
    setmetatable(f, {__index = function(_, key) return function() end end})
    function f:SetScript(event, fn) self.scripts[event] = fn end
    function f:HookScript(event, fn) self.scripts[event] = fn end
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
    function f:SetAlpha(a) self.alpha = a end
    function f:RegisterEvent(event) self.events[event] = true end
    function f:RegisterUnitEvent(event, unit) assert(unit == "player", "unit events for the player only"); self.events[event] = true end
    function f:UnregisterAllEvents() self.events = {} end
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
_G.Enum = {PowerType = {Mana = 0}, LuaCurveType = {Linear = 0}}
_G.SPELL_FAILED_LINE_OF_SIGHT = "Target not in line of sight"
_G.ERR_OUT_OF_MANA = "Not enough mana"
_G.SPELL_FAILED_NO_POWER = "Not enough power"

-- Secret values: any table marked secret; never compared by the module.
local function Secret(v) return setmetatable({secret = true, v = v}, {__eq = function() error("a secret was compared") end,
    __lt = function() error("a secret was compared") end, __le = function() error("a secret was compared") end}) end
_G.issecretvalue = function(v) return type(v) == "table" and rawget(v, "secret") == true end

local now = 100
_G.GetTime = function() return now end
local class, inGroup, inRaid, threat, dead = "PRIEST", false, false, nil, false
_G.UnitClass = function() return "Priest", class end
_G.IsInGroup = function() return inGroup end
_G.IsInRaid = function() return inRaid end
_G.UnitThreatSituation = function() return threat end
_G.UnitIsDeadOrGhost = function() return dead end

-- Mana: a secret fraction the game evaluates through the curve; SetAlpha gets
-- whatever the game hands back.
local mana = .5
local curves = 0
local function Curve()
    curves = curves + 1
    local c = {points = {}}
    function c:SetType() end
    function c:ClearPoints() self.points = {} end
    function c:AddPoint(x, y) self.points[#self.points + 1] = {x, y} end
    function c:Evaluate(x)
        local p = self.points
        for i = 1, #p - 1 do
            local a, b = p[i], p[i + 1]
            if x >= a[1] and x <= b[1] then
                if b[1] == a[1] then return b[2] end
                return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1])
            end
        end
        return p[#p][2]
    end
    return c
end
_G.C_CurveUtil = {CreateCurve = Curve}
_G.UnitPowerPercent = function(unit, kind, predicted, curve)
    assert(unit == "player" and kind == 0 and predicted == false, "the player's mana")
    return curve:Evaluate(mana)
end

-- Loss of control: the classic form (index) and the newer (unit, index).
local control = {}
_G.C_LossOfControl = {
    GetActiveLossOfControlData = function(i) return control[i] end,
    GetActiveLossOfControlDataCount = function() return #control end,
}

-- Chat and sound.
local sent, played = {}, 0
_G.SendChatMessage = function(text, channel) sent[#sent + 1] = channel .. ":" .. text end
_G.SOUNDKIT = {RAID_WARNING = 8959}
_G.PlaySound = function(kit) assert(kit == 8959, "the raid warning kit"); played = played + 1 end

-- EraUI's own bits the module uses.
local E = {modules = {}, settings = {enabled = true}}
_G.EraUIDB = E.settings
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return EraUIDB[key] end
function E:GetSavedSetting(key) return EraUIDB[key] end
function E:SetSetting(key, value) EraUIDB[key] = value end
local saves, said = 0, {}
function E:SaveSettings() saves = saves + 1 end
function E:Status(text) said[#said + 1] = text end
assert(loadfile("Modules/HealerAlerts.lua"))("EraUI", E)
local M = E.modules.HealerAlerts
local Event

M:Initialize()
local events
for _, f in ipairs(made) do if f.scripts.OnEvent then events = f end end
Event = function(...) events.scripts.OnEvent(events, ...) end
Equal(tostring(_G.EraUIHealerAlerts) .. " " .. tostring(events.events.UI_ERROR_MESSAGE), "nil nil",
    "off by default: nothing made, no errors heard")
Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
Equal(M.shown, nil, "off: no line")

EraUIDB.healerAlerts = true
M:Refresh()
local holder = _G.EraUIHealerAlerts
Equal(tostring(holder.shown) .. " " .. tostring(events.events.UI_ERROR_MESSAGE) .. " " .. tostring(events.events.LOSS_OF_CONTROL_ADDED)
    .. " " .. tostring(events.events.UNIT_POWER_UPDATE) .. " " .. tostring(holder.mouse), "true true true true false",
    "on: shown, the events heard, the mouse goes through")

-- The red error lines.
Equal(M.ErrorKind("Target not in line of sight"), "sight", "the game's line of sight string")
Equal(M.ErrorKind("Your target is out of line of sight"), "sight", "line of sight words in another string")
Equal(M.ErrorKind("Not enough mana"), "mana", "the game's mana string")
Equal(M.ErrorKind("Not enough power"), "mana", "not enough power: mana for a priest")
class = "ROGUE"
Equal(M.ErrorKind("Not enough power"), nil, "not enough power: not mana for a rogue")
class = "PRIEST"
Equal(M.ErrorKind("Not enough energy"), nil, "energy isn't mana")
Equal(M.ErrorKind("You are too far away"), nil, "an unrelated error")
Equal(M.ErrorKind(Secret("Not enough mana")), nil, "a secret message is never read")
Equal(M.ErrorKind(nil), nil, "no message")

Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
Equal(M.shown, "Out of line of sight", "line of sight: the line shows")
Event("UI_ERROR_MESSAGE", "Not enough mana") -- the older form: the message alone
Equal(M.shown, "Out of mana", "out of mana, from the one-argument form")
M.shown = nil
Event("UI_ERROR_MESSAGE", 50, "You are too far away")
Equal(M.shown, nil, "an unrelated error: no line")
Equal(#sent .. " " .. played, "0 0", "chat and sound off: nothing sent, nothing played")

-- The line fades out and stops its tick.
local line
for _, f in ipairs(made) do if f.scripts.OnUpdate then line = f end end
Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
line.scripts.OnUpdate(line, 2.4)
Equal(line.shown and line.alpha < 1 and line.alpha > 0, true, "fading after its hold")
line.scripts.OnUpdate(line, 1)
Equal(tostring(line.shown) .. " " .. tostring(line.scripts.OnUpdate), "false nil", "gone, its tick stopped")

-- Loss of control.
control = {{locType = "STUN", displayText = "Stunned", duration = 4, spellID = 853}}
Event("LOSS_OF_CONTROL_ADDED", 1)
Equal(M.shown, "Stunned (4s)", "stunned, with how long")
control = {{locType = "SILENCE", displayText = "Silenced", duration = Secret(3)}}
Event("LOSS_OF_CONTROL_ADDED", 1)
Equal(M.shown, "Silenced", "silenced, a secret time left out")
M.shown = nil
control = {{locType = "ROOT", displayText = "Rooted", duration = 5}}
Event("LOSS_OF_CONTROL_ADDED", 1)
Equal(M.shown, nil, "rooted: you can still heal, no line")
control = {{locType = "FEAR", displayText = "Feared", duration = 2.6}}
Event("LOSS_OF_CONTROL_ADDED", "target", 1)
Equal(M.shown, nil, "another unit's: none of ours")
_G.C_LossOfControl.GetActiveLossOfControlDataByUnit = function(unit, i) assert(unit == "player"); return control[i] end
Event("LOSS_OF_CONTROL_ADDED", "player", 1)
Equal(M.shown, "Feared (3s)", "the newer form: (player, index)")
control = {{locType = Secret("STUN"), displayText = "Stunned", duration = 4}}
M.shown = nil
Event("LOSS_OF_CONTROL_ADDED", "player", 1)
Equal(M.shown, nil, "a secret kind: no line")
control = {{locType = "STUN"}, {locType = "CONFUSE", displayText = "Incapacitated", duration = 6}}
_G.C_LossOfControl.GetActiveLossOfControlDataByUnit = nil
Event("LOSS_OF_CONTROL_ADDED")
Equal(M.shown, "Incapacitated (6s)", "no index: the newest")
_G.C_LossOfControl.GetActiveLossOfControlData = function() error("broken") end
M.shown = nil
Event("LOSS_OF_CONTROL_ADDED", 1)
Equal(M.shown, nil, "a failing call: nothing, no error")
_G.C_LossOfControl.GetActiveLossOfControlData = function(i) return control[i] end

-- Aggro.
M.shown = nil
threat = 3
Event("UNIT_THREAT_SITUATION_UPDATE", "player")
Equal(M.shown, nil, "solo: you always have aggro, no line")
inGroup = true
Event("UNIT_THREAT_SITUATION_UPDATE", "player")
Equal(M.shown, "You have aggro", "in a group: aggro shows")
M.shown = nil
Event("UNIT_THREAT_SITUATION_UPDATE", "player")
Equal(M.shown, nil, "still on you: not again")
threat = 1
Event("UNIT_THREAT_SITUATION_UPDATE", "player")
threat = 2
Event("UNIT_THREAT_SITUATION_UPDATE", "player")
Equal(M.shown, "You have aggro", "lost then back: shows again")
M.shown = nil
threat = nil
Event("UNIT_THREAT_SITUATION_UPDATE", "player")
threat = Secret(3)
Event("UNIT_THREAT_SITUATION_UPDATE", "player")
Equal(M.shown, nil, "a secret threat: never compared, no line")
threat = 3
Event("UNIT_THREAT_SITUATION_UPDATE", "party1")
Equal(M.shown, nil, "another unit's threat: ignored")
Event("PLAYER_REGEN_ENABLED")
Event("UNIT_THREAT_SITUATION_UPDATE", "player")
Equal(M.shown, "You have aggro", "after the fight ends it can show again")

-- Low mana: the line's alpha is the curve's answer for the limit picked.
local low
for _, f in ipairs(made) do if f.text == "Low mana" then low = f end end
local function LowBox()
    for _, f in ipairs(made) do
        for _, p in ipairs(f.points) do if p[1] == "TOP" and p[2] == holder and p[3] == "BOTTOM" then return f end end
    end
end
local box = LowBox()
assert(box, "the low mana box")
mana = .25
Event("UNIT_POWER_UPDATE", "player")
Equal(box.alpha, 1, "25% mana, limit 30: low mana shows")
mana = .35
Event("UNIT_POWER_UPDATE", "player")
Equal(box.alpha, 0, "35% mana, limit 30: hidden")
EraUIDB.healerAlertsLowMana = 40
M:LowMana()
Equal(box.alpha, 1, "35% mana, limit 40: shows")
EraUIDB.healerAlertsLowMana = 20
mana = .25
M:LowMana()
Equal(box.alpha, 0, "25% mana, limit 20: hidden")
EraUIDB.healerAlertsLowMana = 99
mana = .29
M:LowMana()
Equal(box.alpha, 1, "an odd limit: 30")
class = "WARRIOR"
M:LowMana()
Equal(box.alpha, 0, "a warrior: never")
class = "PRIEST"
dead = true
M:LowMana()
Equal(box.alpha, 0, "dead: hidden")
dead = false
local was = _G.UnitPowerPercent
_G.UnitPowerPercent = function() error("no") end
M:LowMana()
Equal(box.alpha, 0, "a failing call: hidden")
_G.UnitPowerPercent = was
Equal(curves, 1, "one curve made, its points redone as the limit changes")

-- Group chat.
EraUIDB.healerAlertsChat = true
inGroup, inRaid = false, false
Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
Equal(#sent, 0, "chat on, no group: nothing sent")
inGroup = true
Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
Equal(sent[1], "PARTY:Out of line of sight", "in a party: said in party chat")
now = now + 5
Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
Equal(#sent, 1, "five seconds later: not again")
Event("UI_ERROR_MESSAGE", 52, "Not enough mana")
Equal(sent[2], "PARTY:OOM", "another kind isn't held back")
now = now + 6
inRaid = true
Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
Equal(sent[3], "RAID:Out of line of sight", "eleven seconds on, in a raid: raid chat")
control = {{locType = "STUN", displayText = "Stunned", duration = 4}}
Event("LOSS_OF_CONTROL_ADDED", 1)
Equal(sent[4] .. " | " .. M.shown, "RAID:Stunned | Stunned (4s)", "the chat word is short, the screen has the time")
_G.SendChatMessage = function() error("ADDON_ACTION_BLOCKED") end
now = now + 20
M.shown = nil
Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
Equal(M.shown, "Out of line of sight", "a blocked send: no error, the line still shows")
_G.SendChatMessage = function(text, channel) sent[#sent + 1] = channel .. ":" .. text end
EraUIDB.healerAlertsChat = false
now = now + 20
Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
Equal(#sent, 4, "chat off again: nothing sent")

-- The sound.
EraUIDB.healerAlertsSound = true
Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
Equal(played, 1, "sound on: once, not twice in two seconds")
now = now + 3
Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
Equal(played, 2, "three seconds on: again")
_G.PlaySound = function() error("no sound") end
now = now + 3
Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
Equal(M.shown, "Out of line of sight", "a failing sound: no error")

-- Moving.
local watched
M.watch = function(on) watched = on end
Equal(M:SetUnlocked(true), true, "unlocks while shown")
Equal(tostring(holder.mouse) .. " " .. tostring(watched) .. " " .. M.shown .. " " .. box.alpha, "true true Healer alerts 1",
    "unlocked: takes the mouse, a sample line and low mana show")
M.shown = "x"
Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
Equal(M.shown, "x", "unlocked: the sample stays put")
holder.scripts.OnDragStart(holder)
holder.left, holder.top = 200, 500
holder.scripts.OnDragStop(holder)
Equal(EraUIDB.healerAlertsPosition.x .. " " .. EraUIDB.healerAlertsPosition.y .. " " .. saves, "200 -268 1", "dropped: its place kept")
holder.scripts.OnMouseUp(holder, "RightButton")
Equal(tostring(M.unlocked) .. " " .. tostring(holder.mouse) .. " " .. tostring(watched), "false false false", "right-click locks it")
M:ResetPosition()
Equal(EraUIDB.healerAlertsPosition, nil, "Reset Position forgets the place")

-- The rows in /era.
local rows = {}
local function Row(key)
    local r = Frame()
    r.key, r.searchText, r.button, r.dependencyDisabled = key, "", {label = Frame()}, false
    rows[key] = r
    return r
end
E.SettingsRows = {
    ButtonRow = function(_, key, _, _, click) local r = Row(key); r.click = click; return r end,
    Choice = function(_, key, _, names, pick) local r = Row(key); r.names, r.pick = names, pick; return r end,
    SelectChoice = function(r, i) r.selected = i end,
}
M:BuildRows(Frame(), function(_, _, key) return Row(key) end)
Equal(tostring(rows.healerAlerts ~= nil) .. " " .. tostring(rows.healerAlertsChat ~= nil) .. " " .. tostring(rows.healerAlertsSound ~= nil)
    .. " " .. tostring(rows.healerAlertsPlace ~= nil), "true true true true", "the switch, chat, sound and reset rows")
EraUIDB.healerAlertsLowMana = nil
rows.healerAlertsLowMana:SetChecked()
Equal(rows.healerAlertsLowMana.selected, 2, "Low Mana Warning starts on 30%")
rows.healerAlertsLowMana.pick(3)
Equal(EraUIDB.healerAlertsLowMana .. " " .. rows.healerAlertsLowMana.selected, "40 3", "picking 40% keeps 40")
rows.healerAlertsUnlock.click()
Equal(tostring(M.unlocked) .. " " .. rows.healerAlertsUnlock.button.label.text, "true Lock", "Move Alerts unlocks, the button says Lock")
rows.healerAlertsUnlock.click()
Equal(tostring(M.unlocked) .. " " .. rows.healerAlertsUnlock.button.label.text, "false Unlock", "and locks again")

-- Off: hidden, deaf, can't unlock.
EraUIDB.healerAlerts = false
M:Refresh()
M.shown = nil
Event("UI_ERROR_MESSAGE", 51, "Target not in line of sight")
Equal(tostring(holder.shown) .. " " .. tostring(events.events.UI_ERROR_MESSAGE) .. " " .. tostring(M.shown) .. " " .. tostring(M:SetUnlocked(true)),
    "false nil nil false", "off: hidden, no events, no line, can't unlock")
rows.healerAlertsUnlock.click()
Equal(said[#said], "Healer Alerts: switch it on first.", "Move Alerts while off says so")

print("Healer Alerts checks passed: " .. checks .. " assertions.")
