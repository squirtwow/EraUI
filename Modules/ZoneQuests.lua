local _, EraUI = ...

-- Zone Quests (/era > Quests): the quest tracker shows only the quests for
-- the zone you're in. On entering a zone (and on accepting a quest) it
-- watches the quests under that zone's heading in the quest log, the quest
-- you're following first so it sits on top, and stops watching the rest.
-- Your own watch list from before is kept (EraUIDB.zoneQuestsSaved, by the
-- character's GUID) and put back when it's turned off. A quest you watch
-- by hand while it's on stays until the next zone; one you stop watching
-- stays off until the next zone.
--
-- NEEDS AN IN-GAME CHECK WITH taintLog: whether adding and removing quest
-- watches from addon code taints the tracker on Forever is not proven yet.
-- Every watch call goes through pcall, nothing runs in a fight (it waits
-- for the fight to end), and the tracker's frames are never touched: the
-- game draws the list from its own watch order.
local Module = {}
EraUI:RegisterModule("ZoneQuests", Module)

local MAX_WATCHES = 25
local events
local applying = false -- our own watch calls are running
local active = false   -- on, with the player's list kept
local pending = false  -- a change waiting for the fight to end
local lastZone         -- the zone the list was last made for
local ours = {}        -- quests we put on the list
local handKept = {}    -- watched by hand since the last zone change
local handDropped = {} -- unwatched by hand since the last zone change
local recent = {}      -- just accepted (the game may watch them itself)

local function Public(v) return not (issecretvalue and issecretvalue(v)) end
local function Enabled() return EraUI:GetSetting("enabled") and EraUI:GetSetting("zoneQuests") and true or false end
local function Log() return type(C_QuestLog) == "table" and C_QuestLog or {} end

-- A game call through pcall; nil when it fails or hands back a secret.
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if not ok or not Public(value) then return nil end
    return value
end
local function Id(v) return type(v) == "number" and v > 0 and v == math.floor(v) and v or nil end
local function Fighting() return InCombatLockdown and InCombatLockdown() and true or false end

-- The watch list in the game's order.
function Module:Watched()
    local log, list = Log(), {}
    local n = Ask(log.GetNumQuestWatches)
    if type(n) ~= "number" then return list end
    for index = 1, math.min(n, 50) do
        local id = Id(Ask(log.GetQuestIDForQuestWatchIndex, index))
        if id then list[#list + 1] = id end
    end
    return list
end

local function Add(id)
    applying = true
    local kinds = Enum and Enum.QuestWatchType
    pcall(Log().AddQuestWatch, id, kinds and kinds.Manual)
    applying = false
end
local function Remove(id)
    applying = true
    pcall(Log().RemoveQuestWatch, id)
    applying = false
end

local function Lower(text)
    if not Public(text) or type(text) ~= "string" then return nil end
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return nil end
    return text:lower()
end

-- The names the current zone goes by: the game's zone text calls and the
-- map's name for where you stand.
function Module:ZoneNames()
    local names, first = {}, nil
    local function Take(text)
        local key = Lower(text)
        if key then names[key] = true; first = first or key end
    end
    Take(Ask(GetRealZoneText))
    Take(Ask(GetZoneText))
    local map = type(C_Map) == "table" and C_Map or {}
    local mapID = Ask(map.GetBestMapForUnit, "player")
    if type(mapID) == "number" then
        local info = Ask(map.GetMapInfo, mapID)
        if type(info) == "table" then Take(info.name) end
    end
    return names, first
end

local function Complete(id)
    local log = Log()
    if Ask(log.IsComplete, id) == true then return true end
    return Ask(log.ReadyForTurnIn, id) == true
end

-- The quests under this zone's heading in the quest log, in log order.
function Module:ZoneQuestIDs(names)
    local log, list = Log(), {}
    local n = Ask(log.GetNumQuestLogEntries)
    if type(n) ~= "number" then return list end
    local keepDone = EraUI:GetSetting("zoneQuestsKeepCompleted") ~= false
    local inZone = false
    for index = 1, math.min(n, 200) do
        local info = Ask(log.GetInfo, index)
        if type(info) == "table" then
            if info.isHeader == true then
                local key = Lower(info.title)
                inZone = key ~= nil and names[key] == true
            elseif inZone and info.isHidden ~= true then
                local id = Id(Public(info.questID) and info.questID)
                if id and (keepDone or not Complete(id)) then list[#list + 1] = id end
            end
        end
    end
    return list
end

local function Contains(list, id)
    for _, v in ipairs(list) do if v == id then return true end end
    return false
end

-- What the list should be: the followed quest, then this zone's, then
-- quests watched by hand (at the end, where the game put them), at most 25.
function Module:Wanted(names)
    local list = {}
    local function Put(id)
        if id and not handDropped[id] and #list < MAX_WATCHES and not Contains(list, id) then list[#list + 1] = id end
    end
    Put(Id(Ask(Log().GetSuperTrackedQuestID)))
    for _, id in ipairs(self:ZoneQuestIDs(names)) do Put(id) end
    local kept, find = {}, Log().GetLogIndexForQuestID
    for id in pairs(handKept) do
        if type(find) ~= "function" or Ask(find, id) ~= nil then kept[#kept + 1] = id end
    end
    table.sort(kept)
    for _, id in ipairs(kept) do Put(id) end
    return list
end

-- Puts the watch list in this order with as few calls as it can: drops
-- what isn't wanted, then adds the rest at the end when the order already
-- matches, or else clears and adds them all in order.
local function SetList(wanted)
    local want = {}
    for _, id in ipairs(wanted) do want[id] = true end
    for _, id in ipairs(Module:Watched()) do
        if not want[id] then Remove(id) end
    end
    local now = Module:Watched()
    local inOrder = #now <= #wanted
    for i, id in ipairs(now) do
        if wanted[i] ~= id then inOrder = false; break end
    end
    if not inOrder then
        for _, id in ipairs(now) do Remove(id) end
        now = {}
    end
    for i = #now + 1, #wanted do Add(wanted[i]) end
end

local function Saved()
    EraUIDB = EraUIDB or {}
    if type(EraUIDB.zoneQuestsSaved) ~= "table" then EraUIDB.zoneQuestsSaved = {} end
    return EraUIDB.zoneQuestsSaved
end
local function Me()
    local guid = Ask(UnitGUID, "player")
    if type(guid) == "string" and guid ~= "" then return guid end
    return nil
end
-- This character's kept list, if there is one (makes nothing).
local function Kept(me)
    local all = me and type(EraUIDB) == "table" and EraUIDB.zoneQuestsSaved
    local list = type(all) == "table" and all[me]
    return type(list) == "table" and list or nil
end

-- Makes the list for the zone you're in. Waits out a fight.
function Module:Apply()
    if not active or not Enabled() then return end
    if Fighting() then pending = true; return end
    local names, zone = self:ZoneNames()
    if not zone then return end
    -- An empty log (still loading at login): leave the list alone.
    local entries = Ask(Log().GetNumQuestLogEntries)
    if type(entries) ~= "number" or entries < 1 then return end
    if zone ~= lastZone then
        lastZone = zone
        handKept, handDropped = {}, {}
    end
    local wanted = self:Wanted(names)
    SetList(wanted)
    ours = {}
    for _, id in ipairs(wanted) do ours[id] = true end
    recent = {}
end

-- The player's own list back, the quests still in the log, in its order.
local function Restore()
    local me = Me()
    local list = Kept(me)
    if not list then return true end
    if Fighting() then return false end
    local log, back = Log(), {}
    -- Quests that left the log are left out, unless the log isn't loaded yet.
    local entries = Ask(log.GetNumQuestLogEntries)
    local check = type(log.GetLogIndexForQuestID) == "function" and type(entries) == "number" and entries > 0
    for _, id in ipairs(list) do
        id = Id(id)
        local inLog = not check or Ask(log.GetLogIndexForQuestID, id) ~= nil
        if id and inLog and #back < MAX_WATCHES then back[#back + 1] = id end
    end
    SetList(back)
    Saved()[me] = nil
    return true
end

-- A change to the watch list we didn't make: a quest watched by hand is
-- kept until the next zone, one unwatched by hand stays off until then.
function Module:WatchChanged()
    if applying or not active or not Enabled() then return end
    local now = {}
    for _, id in ipairs(self:Watched()) do
        now[id] = true
        if not ours[id] and not recent[id] then handKept[id] = true end
    end
    for id in pairs(ours) do
        if not now[id] then handDropped[id] = true; ours[id] = nil end
    end
end

function Module:Refresh()
    if Enabled() then
        if not active then
            local me = Me()
            if not me then return end
            -- Kept once: a reload while it's on keeps the first list.
            if not Kept(me) then Saved()[me] = self:Watched() end
            active, lastZone, ours, handKept, handDropped = true, nil, {}, {}, {}
            if EraUI.SaveSettings then EraUI:SaveSettings() end
        end
        self:Apply()
    else
        local wasOn = active
        active, ours, handKept, handDropped, lastZone = false, {}, {}, {}, nil
        if wasOn or Kept(Me()) then pending = not Restore() end
    end
end

local function After(seconds, fn)
    if type(C_Timer) == "table" and type(C_Timer.After) == "function" then C_Timer.After(seconds, fn) else fn() end
end

local function OnEvent(_, event, first, second)
    if event == "QUEST_WATCH_LIST_CHANGED" then
        if not applying then After(.3, function() Module:WatchChanged() end) end
        return
    end
    if event == "PLAYER_REGEN_ENABLED" then
        if pending then pending = false; Module:Refresh() end
        return
    end
    if event == "QUEST_ACCEPTED" then
        -- (older clients send the log index first, then the quest)
        local id = Id(Public(second) and second) or Id(Public(first) and first)
        if id then recent[id] = true end
        if not active then return end
        After(.5, function() Module:Apply() end)
        return
    end
    -- (a moment after the loading screen, for the quest log to fill)
    if event == "PLAYER_ENTERING_WORLD" then After(1, function() Module:Refresh() end); return end
    Module:Apply()
end

function Module:Initialize()
    events = CreateFrame("Frame")
    for _, event in ipairs({"PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "QUEST_ACCEPTED",
        "QUEST_WATCH_LIST_CHANGED", "PLAYER_REGEN_ENABLED"}) do
        events:RegisterEvent(event)
    end
    events:SetScript("OnEvent", OnEvent)
end

-- The rows under Quests (Core/Settings.lua calls this with its tick maker).
function Module:BuildRows(frame, MakeCheck)
    local switch = MakeCheck(frame, "Zone Quests", "zoneQuests", nil, "The tracker shows only this zone's quests.", false)
    switch.searchText = switch.searchText .. " zone quests tracker watch filter current area only"
    local done = MakeCheck(frame, "Keep Completed", "zoneQuestsKeepCompleted", nil, "Finished quests for this zone stay in the tracker.", false)
    done.searchText = done.searchText .. " zone quests completed finished done turn in tracker"
end
