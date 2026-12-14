local _, EraUI = ...
-- Quest Item Tooltips (/era > Quests): an item a quest asks for says which
-- one, with how many you have. Once that quest is done the line says so, and
-- an item that's only good for quests says when none needs it any more.
--
-- The game gives a quest's items only by name, in its objectives ("Murloc
-- Eye: 3/8"), so that's what's kept: EraUIDB.questItems[item name][quest ID]
-- = the quest's name. Quests are added as they pass through your log; the
-- ones you did before are asked for a few a second, out of a fight, once per
-- quest (EraUIDB.questItemsSeen).
local Module = {}
EraUI:RegisterModule("QuestItemTips", Module)

local Kit = EraUI.WindowKit
local Number = Kit.Number
local QUEST_CLASS, QUEST_BIND = 12, 4
local ASK = .3 -- seconds between two old quests asked for
local events, queued, tipped, ticker
local active = {} -- item name -> {[quest ID] = {title, have, need}}
local todo = {}

local function Active()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("questItemTips") == true
end

local function Word(value)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == "string" and value ~= "" then return value end
end

local function Store(key)
    EraUIDB = EraUIDB or {}
    if type(EraUIDB[key]) ~= "table" then EraUIDB[key] = {} end
    return EraUIDB[key]
end

-- "Murloc Eye: 3/8" or "3/8 Murloc Eye" -> the item, how many, of how many.
function Module.Parse(text)
    text = Word(text)
    if not text then return end
    local name, have, need = text:match("^%s*(.-)%s*[:：]%s*(%d+)%s*/%s*(%d+)")
    if not name then have, need, name = text:match("^%s*(%d+)%s*/%s*(%d+)%s+(.-)%s*$") end
    if not name or name == "" then return end
    return name, tonumber(have), tonumber(need)
end

local function Title(quest)
    local fine, title = pcall(C_QuestLog.GetTitleForQuestID, quest)
    return fine and Word(title) or nil
end

-- A quest's item objectives kept by item name. True once the game has told them.
function Module.Learn(quest, title)
    title = title or Title(quest)
    if not title then return false end
    local fine, list = pcall(C_QuestLog.GetQuestObjectives, quest)
    if not fine or type(list) ~= "table" then return false end
    for _, objective in ipairs(list) do
        if type(objective) == "table" and objective.type == "item" then
            local name, have, need = Module.Parse(objective.text)
            if name then
                local items = Store("questItems")
                items[name] = items[name] or {}
                items[name][quest] = title
                if active[quest] then
                    active[quest][name] = {have = Number(objective.numFulfilled) or have, need = Number(objective.numRequired) or need}
                end
            end
        end
    end
    return true
end

local function ReadLog()
    queued = false
    if not Active() then return end
    active = {}
    for i = 1, Number(C_QuestLog.GetNumQuestLogEntries()) or 0 do
        local info = C_QuestLog.GetInfo(i)
        local quest = type(info) == "table" and not info.isHeader and Number(info.questID)
        if quest and quest > 0 then
            active[quest] = {}
            Module.Learn(quest, Word(info.title))
        end
    end
end

local function Queue()
    if queued then return end
    queued = true
    C_Timer.After(.5, ReadLog)
end

-- The quests done before this was on -----------------------------------------------------

local function AskNext()
    if not Active() then
        if ticker then ticker:Cancel(); ticker = nil end
        return
    end
    if InCombatLockdown() then return end
    local quest = table.remove(todo)
    if not quest then
        if ticker then ticker:Cancel(); ticker = nil end
        return
    end
    local seen = Store("questItemsSeen")
    -- Asked for first: until a quest is loaded its objectives can come back
    -- empty, as a quest that has none does. Read as QUEST_DATA_LOAD_RESULT
    -- answers; one never answered is asked for again next session.
    seen[quest] = "asked"
    pcall(C_QuestLog.RequestLoadQuestByID, quest)
end

local function StartAsking()
    if ticker or not (Active() and C_QuestLog.GetAllCompletedQuestIDs and C_QuestLog.RequestLoadQuestByID) then return end
    local fine, done = pcall(C_QuestLog.GetAllCompletedQuestIDs)
    if not fine or type(done) ~= "table" then return end
    local seen = Store("questItemsSeen")
    todo = {}
    for _, quest in ipairs(done) do
        if Number(quest) and seen[quest] ~= true then todo[#todo + 1] = quest end
    end
    if #todo > 0 then ticker = C_Timer.NewTicker(ASK, AskNext) end
end

-- The tooltip ----------------------------------------------------------------------------

function Module.Lines(id)
    if not Active() then return end
    local name, _, _, _, _, _, _, _, _, _, _, class, _, bind = C_Item.GetItemInfo(id)
    name = Word(name)
    local quests = name and type(EraUIDB) == "table" and type(EraUIDB.questItems) == "table" and EraUIDB.questItems[name]
    if type(quests) ~= "table" then return end
    local rows, open, done, later = {}, {}, {}, {}
    for quest, title in pairs(quests) do
        local entry = {title = title}
        if active[quest] then
            entry.state = active[quest][name]
            open[#open + 1] = entry
        elseif C_QuestLog.IsQuestFlaggedCompleted(quest) then
            done[#done + 1] = entry
        else
            later[#later + 1] = entry -- another character's, dropped, or one that repeats
        end
    end
    for _, list in ipairs({open, done, later}) do table.sort(list, function(a, b) return a.title < b.title end) end
    for _, entry in ipairs(open) do
        local state = entry.state
        rows[#rows + 1] = {"Quest: " .. entry.title, state and state.need and (state.have or 0) .. "/" .. state.need or nil, 1, .82, 0}
    end
    for i, entry in ipairs(done) do
        if i <= 3 then rows[#rows + 1] = {"Quest done: " .. entry.title, nil, .6, .6, .6} end
    end
    for i, entry in ipairs(later) do
        if i <= 3 then rows[#rows + 1] = {"Quest, not in your log: " .. entry.title, nil, .6, .6, .6} end
    end
    if #open == 0 and #later == 0 and #done > 0 and (class == QUEST_CLASS or bind == QUEST_BIND) then
        rows[#rows + 1] = {"You don't need this any more.", nil, .3, 1, .3}
    end
    return rows
end

function Module:Refresh()
    if Active() then
        if not tipped then
            tipped = true
            Kit.OnItemTip(Module.Lines)
        end
        if not events then
            events = CreateFrame("Frame")
            events:SetScript("OnEvent", function(_, event, quest, fine)
                if event == "QUEST_DATA_LOAD_RESULT" then
                    local seen = Store("questItemsSeen")
                    if Number(quest) and seen[quest] == "asked" then seen[quest] = fine == true and Module.Learn(quest) or nil end
                    return
                end
                if event == "PLAYER_ENTERING_WORLD" then C_Timer.After(20, StartAsking) end
                Queue()
            end)
        end
        for _, event in ipairs({"PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED",
            "QUEST_DATA_LOAD_RESULT"}) do events:RegisterEvent(event) end
        Queue()
        C_Timer.After(20, StartAsking)
    elseif events then
        events:UnregisterAllEvents()
        active = {}
    end
end

function Module:Initialize()
    if Active() then self:Refresh() end
end
