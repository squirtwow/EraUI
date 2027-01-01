local _, EraUI = ...

-- Battleground Reputation (2026-12-30; off by default): the reputation each
-- battleground match gives you, said in chat as you leave it (faction by
-- faction, with what you've gained today), and /era bgrep for today's totals.
-- Read from the game's own "Reputation with ... increased by ..." lines.
local H = {}
EraUI:RegisterModule("HotbarExtras", H)

local function On(key) return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting(key) == true end
local function Public(value) return not (issecretvalue and issecretvalue(value)) end
local function Say(text) if EraUI.Print then EraUI:Print(text) end end

---------------------------------------------------------------------------
-- Battleground Reputation
---------------------------------------------------------------------------

local match -- faction -> gained this match, while in a battleground
local function Today()
    local day = date("%Y-%m-%d")
    local store = type(EraUIDB.bgRep) == "table" and EraUIDB.bgRep or {}
    if store.day ~= day then store = { day = day, gained = {}, matches = 0 } end
    EraUIDB.bgRep = store
    return store
end

local PATTERN
local function Gain(message)
    if not PATTERN then
        local template = FACTION_STANDING_INCREASED or "Reputation with %s increased by %d."
        PATTERN = "^" .. template:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)") .. "$"
    end
    local faction, amount = message:match(PATTERN)
    return faction, tonumber(amount)
end

local function InBattleground()
    local _, kind = IsInInstance()
    return kind == "pvp"
end

local function Heard(message)
    if not On("bgReputation") or not match or not Public(message) or type(message) ~= "string" then return end
    local faction, amount = Gain(message)
    if faction and amount then match[faction] = (match[faction] or 0) + amount end
end

local function LeftMatch()
    if not match then return end
    local store = Today()
    store.matches = store.matches + 1
    local parts = {}
    for faction, amount in pairs(match) do
        store.gained[faction] = (store.gained[faction] or 0) + amount
        parts[#parts + 1] = faction .. " +" .. amount .. " (today +" .. store.gained[faction] .. ")"
    end
    match = nil
    if On("bgReputation") and #parts > 0 then Say("Battleground reputation: " .. table.concat(parts, ", ") .. ".") end
end

local function Report()
    local store = Today()
    local parts = {}
    for faction, amount in pairs(store.gained) do parts[#parts + 1] = faction .. " +" .. amount end
    Say("Today: " .. store.matches .. " battlegrounds. " .. (#parts > 0 and table.concat(parts, ", ") or "No battleground reputation yet."))
end

---------------------------------------------------------------------------
-- Commands and set up
---------------------------------------------------------------------------

local before = EraUI.ExtraCommand
function EraUI.ExtraCommand(msg)
    if msg == "bgrep" then
        if not On("bgReputation") then Say("Turn on Battleground Reputation in /era first.") return true end
        Report()
        return true
    end
    return type(before) == "function" and before(msg) or false
end

function H:Refresh() end

function H:Initialize()
    local events = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "CHAT_MSG_COMBAT_FACTION_CHANGE" }) do pcall(events.RegisterEvent, events, e) end
    events:SetScript("OnEvent", function(_, event, message)
        if event == "CHAT_MSG_COMBAT_FACTION_CHANGE" then Heard(message) return end
        if InBattleground() then
            match = match or {}
        else
            LeftMatch()
        end
    end)
end
