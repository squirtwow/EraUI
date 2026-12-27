-- Loot Reminder (Modules/LootReminder.lua) against a small mock game: off by
-- default, hearing nothing; on, a won encounter is remembered (a wipe isn't),
-- and so is a dead boss-like target (boss frame, "??" level, world boss, rare
-- elite) when no encounter comes, never trash, a player or another group's
-- tap; one kill under two names is one; looting forgets it by source GUID,
-- corpse name, a boss-like corpse soon after, or the newest with no corpse;
-- a Hearthstone or teleport with one remembered shows the warning with a
-- sound (its tick), other spells don't; 10 minutes on it's forgotten; leaving
-- the instance says so in your own chat and forgets it.
-- Run: & 'C:\AddonDev\_Toolchain\lua-check\node_modules\.bin\fengari.cmd' Tools/TestLootReminder.lua
local checks = 0
local function Equal(got, want, what)
    checks = checks + 1
    if got ~= want then error(what .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end

-- A frame: every method a no-op unless the test needs what it did.
local made = {}
local function Frame(name)
    local f = {shown = true, scripts = {}, text = "", events = {}, name = name, alpha = 1}
    setmetatable(f, {__index = function(_, key) return function() end end})
    function f:SetScript(event, fn) self.scripts[event] = fn end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:IsShown() return self.shown end
    function f:SetText(text) self.text = text end
    function f:GetStringWidth() return #tostring(self.text) * 6 end
    function f:SetAlpha(a) self.alpha = a end
    function f:RegisterEvent(event) self.events[event] = true end
    function f:RegisterUnitEvent(event, unit) assert(unit == "player", "unit events for the player only"); self.events[event] = true end
    function f:UnregisterAllEvents() self.events = {} end
    function f:CreateFontString() return Frame() end
    made[#made + 1] = f
    if name then _G[name] = f end
    return f
end
_G.CreateFrame = function(_, name) return Frame(name) end
_G.UIParent = Frame()
_G.STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
local function Secret(v) return setmetatable({secret = true, v = v}, {__eq = function() error("a secret was compared") end}) end
_G.issecretvalue = function(v) return type(v) == "table" and rawget(v, "secret") == true end

local now = 1000
_G.GetTime = function() return now end
local inside = true
_G.IsInInstance = function() return inside, inside and "party" or "none" end

-- Units: each a table; nil is no unit.
local units = {}
local function Unit(name, o)
    o = o or {}
    o.name = name
    o.guid = o.guid or ("Creature-0-" .. name)
    return o
end
local function U(unit, field) local u = units[unit]; if u then return u[field] end end
_G.UnitExists = function(unit) return units[unit] ~= nil end
_G.UnitIsDead = function(unit) return U(unit, "dead") or false end
_G.UnitName = function(unit) return U(unit, "name") end
_G.UnitGUID = function(unit) return U(unit, "guid") end
_G.UnitIsPlayer = function(unit) return U(unit, "player") or false end
_G.UnitIsTapDenied = function(unit) return U(unit, "tapped") or false end
_G.UnitClassification = function(unit) return U(unit, "class") or "normal" end
_G.UnitLevel = function(unit) return U(unit, "level") or 30 end
_G.UnitIsUnit = function(a, b) return units[a] ~= nil and units[a] == units[b] end
local lootable = {}
_G.CanLootUnit = function(guid) return lootable[guid] ~= false, true end
local sources = {}
_G.GetNumLootItems = function() return #sources end
_G.GetLootSourceInfo = function(slot) return sources[slot], 1 end

local played = 0
_G.SOUNDKIT = {RAID_WARNING = 8959}
_G.PlaySound = function(kit) assert(kit == 8959, "the raid warning kit"); played = played + 1 end

-- EraUI's own bits the module uses.
local E = {modules = {}, settings = {enabled = true}}
_G.EraUIDB = E.settings
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return EraUIDB[key] end
function E:SetSetting(key, value) EraUIDB[key] = value end
local printed = {}
function E:Print(text) printed[#printed + 1] = text end
assert(loadfile("Modules/LootReminder.lua"))("EraUI", E)
local M = E.modules.LootReminder

M:Initialize()
local events
for _, f in ipairs(made) do if f.scripts.OnEvent then events = f end end
local function Event(...) events.scripts.OnEvent(events, ...) end
local function Count() return #M:Pending() end
local function Names()
    local out = {}
    for _, p in ipairs(M:Pending()) do out[#out + 1] = p.name end
    return table.concat(out, ",")
end

Equal(tostring(events.events.ENCOUNTER_END) .. " " .. tostring(events.events.PLAYER_ENTERING_WORLD), "nil true",
    "off by default: only the world entry heard")
Event("ENCOUNTER_END", 663, "Lucifron", 9, 40, 1)
Equal(Count(), 0, "off: nothing remembered")

EraUIDB.lootReminder = true
EraUIDB.lootReminderSound = true -- (Core/Init.lua's default)
M:Refresh()
Equal(tostring(events.events.ENCOUNTER_END) .. " " .. tostring(events.events.LOOT_OPENED) .. " " .. tostring(events.events.UNIT_SPELLCAST_START),
    "true true true", "on: the kill, loot and cast events heard")

-- The encounter.
Event("ENCOUNTER_END", 663, "Lucifron", 9, 40, 0)
Equal(Count(), 0, "a wipe isn't remembered")
Event("ENCOUNTER_END", 663, Secret("Lucifron"), 9, 40, 1)
Equal(Count(), 0, "a secret name isn't")
Event("ENCOUNTER_END", 663, "Lucifron", 9, 40, Secret(1))
Equal(Count(), 0, "nor a secret result")
Event("ENCOUNTER_END", 663, "Lucifron", 9, 40, 1)
Equal(Names(), "Lucifron", "a win: remembered")
Event("ENCOUNTER_END", 663, "Lucifron", 9, 40, 1)
Equal(Count(), 1, "the same boss twice: once")

-- A Hearthstone with it unlooted.
local warn = _G.EraUILootReminder
Event("UNIT_SPELLCAST_START", "player", "Cast-1", 133)
Equal(tostring(warn) .. " " .. played, "nil 0", "a Fireball: no warning")
Event("UNIT_SPELLCAST_START", "player", "Cast-2", 8690)
warn = _G.EraUILootReminder
Equal(tostring(warn.shown) .. " " .. M.shown .. " " .. played, "true You haven't looted Lucifron! 1", "a Hearthstone: the warning and its sound")
Event("UNIT_SPELLCAST_START", "player", "Cast-3", Secret(8690))
Equal(played, 1, "a secret spell: never compared")
EraUIDB.lootReminderSound = false
Event("UNIT_SPELLCAST_START", "player", "Cast-4", 3567)
Equal(played, 1, "sound off: a teleport warns quietly")
EraUIDB.lootReminderSound = true
warn.scripts.OnUpdate(warn, 4.5)
Equal(warn.shown and warn.alpha < 1, true, "it fades after its hold")
warn.scripts.OnUpdate(warn, 1)
Equal(tostring(warn.shown) .. " " .. tostring(warn.scripts.OnUpdate), "false nil", "then goes, its tick stopped")

-- Looting it: the target's name.
units.target = Unit("Lucifron", {dead = true, class = "worldboss", level = -1})
Event("LOOT_OPENED")
Equal(Count(), 0, "looting Lucifron forgets him")
M.shown = nil
Event("UNIT_SPELLCAST_START", "player", "Cast-5", 8690)
Equal(M.shown, nil, "nothing left: the Hearthstone is quiet")
Event("PLAYER_TARGET_CHANGED")
Equal(Count(), 0, "his looted corpse targeted again: not remembered again")

-- The unit backup: a dead boss-like target.
units.target = nil
local trash = Unit("Molten Giant", {dead = true, class = "elite", level = 62})
units.target = trash
Event("UNIT_HEALTH", "target")
Equal(Count(), 0, "dead elite trash: not a boss")
units.target = Unit("Ragged John", {dead = true, player = true, level = -1})
Event("UNIT_HEALTH", "target")
Equal(Count(), 0, "a player: never")
units.target = Unit("Azuregos", {dead = true, class = "worldboss", level = -1, tapped = true})
Event("UNIT_HEALTH", "target")
Equal(Count(), 0, "another group's world boss: not yours to loot")
local cleaver = Unit("Edwin VanCleef", {dead = false, class = "elite", level = 21})
units.target, units.boss1 = cleaver, cleaver
Event("UNIT_HEALTH", "target")
Equal(Count(), 0, "a boss still alive: nothing")
cleaver.dead = true
Event("UNIT_HEALTH", "party1")
Equal(Count(), 0, "a party member's health: ignored")
Event("UNIT_HEALTH", "target")
Equal(Names(), "Edwin VanCleef", "a dead boss frame target: remembered")
now = now + 5
Event("ENCOUNTER_END", 1, "The Defias Brotherhood", 1, 5, 1)
Equal(Count(), 1, "the encounter a moment later: the same kill, under two names")
-- Looting by the loot's own source.
units.target = nil
units.mouseover = Unit("Defias Pirate", {dead = true, class = "elite", level = 19})
sources = {"Creature-0-Edwin VanCleef"}
Event("LOOT_OPENED")
Equal(Count(), 0, "the loot came from his corpse: forgotten")
sources = {}

-- A rare elite, a "??" level, a boss frame of its own.
units.boss1 = nil
units.mouseover = nil
units.target = Unit("Foreman Rigger", {dead = true, class = "rareelite", level = 20})
Event("UNIT_FLAGS", "target")
Equal(Names(), "Foreman Rigger", "a dead rare elite: remembered")
now = now + 30
units.target = nil
units.boss2 = Unit("Gahz'rilla", {dead = true, class = "elite", level = 46})
Event("UNIT_HEALTH", "boss2")
Equal(Names(), "Foreman Rigger,Gahz'rilla", "a dead boss2: remembered too")
units.boss2 = nil

-- Looting trash forgets nothing; a different boss-like corpse soon after
-- forgets the newest; looting with no corpse (auto loot) forgets the newest.
units.target = trash
Event("LOOT_OPENED")
Equal(Count(), 2, "looting trash: both still remembered")
Event("UNIT_SPELLCAST_START", "player", "Cast-6", 556)
Equal(M.shown, "You haven't looted Gahz'rilla and 1 more!", "Astral Recall: the newest, and how many more")
units.target = Unit("Gahz'rilla's Head", {dead = true, level = -1})
Event("LOOT_OPENED")
Equal(Names(), "Foreman Rigger", "a boss-like corpse a moment after: the newest forgotten")
units.target = nil
Event("LOOT_OPENED")
Equal(Count(), 0, "no corpse at all: the newest forgotten")

-- A corpse targeted after the fight: remembered unless it has nothing on it.
units.target = Unit("Mutanus the Devourer", {dead = true, level = -1})
lootable[units.target.guid] = false
Event("PLAYER_TARGET_CHANGED")
Equal(Count(), 0, "targeting an empty boss corpse: nothing")
lootable[units.target.guid] = nil
Event("PLAYER_TARGET_CHANGED")
Equal(Names(), "Mutanus the Devourer", "targeting a boss corpse with loot: remembered")

-- Ten minutes on: forgotten.
now = now + 601
Equal(Count(), 0, "ten minutes on: forgotten")
M.shown = nil
Event("UNIT_SPELLCAST_START", "player", "Cast-7", 8690)
Equal(M.shown, nil, "and the Hearthstone is quiet")

-- Leaving the instance with a boss unlooted.
units.target = nil
Event("ENCOUNTER_END", 669, "Garr", 9, 40, 1)
inside = false
Event("ZONE_CHANGED_NEW_AREA")
Equal(printed[1] .. " " .. Count(), "Loot Reminder: you left without looting Garr. 0", "leaving says so in your chat, then forgets")
Event("ZONE_CHANGED_NEW_AREA")
Equal(#printed, 1, "outside already: said once")
inside = true
Event("PLAYER_ENTERING_WORLD")
Equal(#printed, 1, "back inside: nothing said")
Event("ENCOUNTER_END", 670, "Shazzrah", 9, 40, 1)
inside = false
Event("PLAYER_ENTERING_WORLD") -- the loading screen after a Hearthstone
Equal(printed[2], "Loot Reminder: you left without looting Shazzrah.", "out through a loading screen: said too")
Event("PLAYER_ENTERING_WORLD")
Equal(#printed, 2, "and not again")

-- The rows in /era.
local rows = {}
M:BuildRows(Frame(), function(_, label, key) rows[key] = {label = label, searchText = ""}; return rows[key] end)
Equal(rows.lootReminder.label .. " | " .. rows.lootReminderSound.label, "Loot Reminder | Play A Sound", "the switch and the sound tick")

-- Off: forgets, hears nothing.
inside = true
Event("PLAYER_ENTERING_WORLD")
Event("ENCOUNTER_END", 671, "Golemagg", 9, 40, 1)
EraUIDB.lootReminder = false
M:Refresh()
Equal(Count() .. " " .. tostring(events.events.ENCOUNTER_END), "0 nil", "off: forgotten, nothing heard")
M.shown = nil
Event("UNIT_SPELLCAST_START", "player", "Cast-8", 8690)
Equal(M.shown, nil, "off: no warning")

print("Loot Reminder checks passed: " .. checks .. " assertions.")
