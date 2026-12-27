-- Zone Quests (Modules/ZoneQuests.lua) against a small mock quest log: off
-- by default and touching nothing; on, a zone change watches only that
-- zone's quests with the followed quest first; completed quests follow the
-- Keep Completed tick; a fight holds the change until it ends; quests
-- watched or unwatched by hand stay that way until the next zone; a newly
-- accepted quest elsewhere comes off; off, the player's own list comes back.
-- Run: & 'C:\AddonDev\_Toolchain\lua-check\node_modules\.bin\fengari.cmd' Tools/TestZoneQuests.lua
local checks = 0
local function Equal(got, want, what)
    checks = checks + 1
    if got ~= want then error(what .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end

local made = {}
local function Frame()
    local f = {scripts = {}, events = {}}
    setmetatable(f, {__index = function() return function() end end})
    function f:SetScript(event, fn) self.scripts[event] = fn end
    function f:RegisterEvent(event) self.events[event] = true end
    made[#made + 1] = f
    return f
end
_G.CreateFrame = function() return Frame() end

-- Timers on a pretend clock: Flush runs them in time order, as the game
-- would over the next moments (timers made while running join in).
local clock, queue, order = 0, {}, 0
_G.C_Timer = {After = function(delay, fn)
    order = order + 1
    queue[#queue + 1] = {t = clock + delay, n = order, fn = fn}
end}
local function Flush()
    while #queue > 0 do
        table.sort(queue, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.n < b.n end)
        local item = table.remove(queue, 1)
        clock = item.t
        item.fn()
    end
end

_G.Enum = {QuestWatchType = {Automatic = 0, Manual = 1}}
local fighting = false
_G.InCombatLockdown = function() return fighting end
_G.UnitGUID = function() return "Player-1-A" end
local zone = "Elwynn Forest"
_G.GetRealZoneText = function() return zone end
_G.GetZoneText = function() return zone end
_G.C_Map = {GetBestMapForUnit = function() return 37 end, GetMapInfo = function() return {name = zone} end}

-- The quest log: headers are zone names.
local log = {
    {isHeader = true, title = "Elwynn Forest"},
    {questID = 11, title = "Wolves"},
    {questID = 12, title = "Kobolds"},
    {questID = 13, title = "Done Already"},
    {isHeader = true, title = "Westfall"},
    {questID = 21, title = "Harvest"},
    {questID = 22, title = "Gnolls"},
    {isHeader = true, title = "Redridge Mountains"},
    {questID = 31, title = "Murlocs"},
}
local complete = {[13] = true}
local watches = {}   -- the watch list, in order
local super = 0
local watchCalls = 0
local function IndexOf(id) for i, v in ipairs(watches) do if v == id then return i end end end
local function Fire(event, ...)
    for _, f in ipairs(made) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end
-- The game tells of a watch change after the call returns.
local function Changed(id, on) C_Timer.After(0, function() Fire("QUEST_WATCH_LIST_CHANGED", id, on) end) end
_G.C_QuestLog = {
    GetNumQuestLogEntries = function() return #log end,
    GetInfo = function(i) return log[i] end,
    GetNumQuestWatches = function() return #watches end,
    GetQuestIDForQuestWatchIndex = function(i) return watches[i] end,
    IsComplete = function(id) return complete[id] == true end,
    GetSuperTrackedQuestID = function() return super end,
    GetLogIndexForQuestID = function(id)
        for i, e in ipairs(log) do if e.questID == id then return i end end
    end,
    AddQuestWatch = function(id)
        watchCalls = watchCalls + 1
        if not IndexOf(id) then watches[#watches + 1] = id end
        Changed(id, true)
    end,
    RemoveQuestWatch = function(id)
        watchCalls = watchCalls + 1
        local i = IndexOf(id)
        if i then table.remove(watches, i) end
        Changed(id, false)
    end,
}
local function List() return table.concat(watches, ",") end
local function Send(event, ...) Fire(event, ...); Flush() end
-- The player watching or unwatching by hand.
local function HandWatch(id) watches[#watches + 1] = id; Changed(id, true) end
local function HandUnwatch(id) table.remove(watches, IndexOf(id)); Changed(id, false) end

local E = {modules = {}}
_G.EraUIDB = {enabled = true}
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return EraUIDB[key] end
function E:SetSetting(key, value) EraUIDB[key] = value end
function E:SaveSettings() end
assert(loadfile("Modules/ZoneQuests.lua"))("EraUI", E)
local M = E.modules.ZoneQuests
local function Refresh() M:Refresh(); Flush() end

-- Off by default: the player's list stays as it is.
watches = {31, 21}
M:Initialize()
Send("PLAYER_ENTERING_WORLD")
Send("ZONE_CHANGED_NEW_AREA")
Equal(List() .. " " .. watchCalls .. " " .. tostring(EraUIDB.zoneQuestsSaved), "31,21 0 nil", "off: nothing watched or kept")

-- On while the log is still empty (loading): the list is left alone.
local full = log
log = {}
EraUIDB.zoneQuests = true
Refresh()
Equal(List(), "31,21", "empty log: nothing changed")
EraUIDB.zoneQuests = false
Refresh()
log = full
Equal(tostring(EraUIDB.zoneQuestsSaved["Player-1-A"]), "nil", "off again: the kept copy cleared")

-- On in Elwynn: Elwynn's three (the completed one kept by default), the
-- followed quest from Westfall on top.
EraUIDB.zoneQuests = true
super = 22
Refresh()
Equal(List(), "22,11,12,13", "on: the followed quest first, then this zone's")
Equal(table.concat(EraUIDB.zoneQuestsSaved["Player-1-A"], ","), "31,21", "the player's own list kept")

-- Keep Completed off: the finished one comes off at the next look.
EraUIDB.zoneQuestsKeepCompleted = false
super = 0
Send("ZONE_CHANGED_NEW_AREA")
Equal(List(), "11,12", "Keep Completed off: finished quests dropped, nothing followed, our own changes not taken as the player's")
EraUIDB.zoneQuestsKeepCompleted = nil

-- Into Westfall: only Westfall's.
zone = "Westfall"
Send("ZONE_CHANGED_NEW_AREA")
Equal(List(), "21,22", "Westfall: only its quests")

-- A quest followed from another zone goes on top, order fixed.
super = 31
Send("ZONE_CHANGED_NEW_AREA")
Equal(List(), "31,21,22", "the followed quest moved to the top")

-- Watched by hand: kept while here; unwatched by hand: stays off while here.
super = 0
HandWatch(11)
HandUnwatch(22)
Flush()
Send("QUEST_ACCEPTED", 99) -- a new look in the same zone (99 isn't in the log)
Equal(List(), "21,11", "hand-watched kept, hand-unwatched left off, same zone")

-- In a fight the zone change waits, then happens as it ends.
fighting = true
zone = "Redridge Mountains"
local before = watchCalls
Send("ZONE_CHANGED_NEW_AREA")
Equal(List() .. " " .. (watchCalls - before), "21,11 0", "in a fight: no watch calls")
fighting = false
Send("PLAYER_REGEN_ENABLED")
Equal(List(), "31", "fight over: Redridge only, hand choices forgotten with the old zone")

-- A newly accepted quest the game watches by itself, from another zone,
-- comes off, even when the game tells of the watch first.
log[#log + 1] = {isHeader = true, title = "Duskwood"}
log[#log + 1] = {questID = 41, title = "Night Web"}
HandWatch(41) -- the game's own auto-watch
Fire("QUEST_ACCEPTED", 41)
Flush()
Equal(List(), "31", "accepted elsewhere: off the tracker, not taken as a hand watch")
table.insert(log, 10, {questID = 33, title = "Shadowhide"}) -- under Redridge
HandWatch(33)
Fire("QUEST_ACCEPTED", 33)
Flush()
Equal(List(), "31,33", "accepted here: watched")
-- Older clients send the log index first, then the quest.
Fire("QUEST_ACCEPTED", 12, 41)
Flush()
Equal(List(), "31,33", "two-part accept: still only Redridge")

-- Secret values from the log are skipped, never compared.
local secret = {}
_G.issecretvalue = function(v) return v == secret end
log[#log + 1] = {isHeader = true, title = secret}
log[#log + 1] = {questID = secret}
Send("ZONE_CHANGED_NEW_AREA")
Equal(List(), "31,33", "secret header and quest: skipped")
_G.issecretvalue = nil

-- A reload while on keeps the first saved list.
Refresh()
Equal(table.concat(EraUIDB.zoneQuestsSaved["Player-1-A"], ","), "31,21", "still the player's first list")

-- Off in a fight: waits, then the player's own list comes back in its order.
fighting = true
EraUIDB.zoneQuests = false
Refresh()
Equal(List(), "31,33", "off in a fight: nothing yet")
fighting = false
Send("PLAYER_REGEN_ENABLED")
Equal(List() .. " " .. tostring(EraUIDB.zoneQuestsSaved["Player-1-A"]), "31,21 nil", "off: the player's own list back, the copy cleared")

-- Off and settled: zone changes leave the list alone.
before = watchCalls
zone = "Elwynn Forest"
Send("ZONE_CHANGED_NEW_AREA")
Send("PLAYER_ENTERING_WORLD")
Send("QUEST_ACCEPTED", 11)
Equal(List() .. " " .. (watchCalls - before), "31,21 0", "off: zone changes touch nothing")

-- A quest that left the log isn't put back.
EraUIDB.zoneQuests = true
Refresh()
Equal(List(), "11,12,13", "on again in Elwynn")
EraUIDB.zoneQuestsSaved["Player-1-A"] = {77, 21}
EraUIDB.zoneQuests = false
Refresh()
Equal(List(), "21", "off: a quest no longer in the log is left out")

-- The master switch off counts as off.
EraUIDB.zoneQuests = true
Refresh()
EraUIDB.enabled = false
Refresh()
Equal(List(), "21", "EraUI off: the player's list back")

-- A watch call that errors is caught.
EraUIDB.enabled = true
C_QuestLog.AddQuestWatch = function() error("blocked") end
Refresh()
Equal(List(), "", "a failing watch call: caught, nothing breaks")

print("Zone Quests checks passed: " .. checks .. " assertions.")
