-- Debuff Sizes on Nameplates: its two spell lists and three sizes. Large
-- (crowd control) and Medium (key debuffs) are lists you can change in /era
-- (Core/SettingsPlateDebuffs.lua); Small is every other debuff, so it has no
-- list. The plates themselves are Look/PlateDebuffs.lua.
--
-- A list is saved only once you change it (plateDebuffLargeList,
-- plateDebuffMediumList in EraUIDB, backed up by Core/Persistence.lua);
-- until then, and after Reset, it is the defaults below. Each entry is a
-- name and every spell ID it goes by: a debuff has an ID per rank, and the
-- game matches auras by ID, so a name counts for all its ranks. The IDs are
-- the original game's; one this client doesn't know is left out when the
-- plates are told (C_Spell.GetSpellInfo), and stays in the list.
--
-- Nothing here touches a frame or reads an aura.
local _, EraUI = ...

local L = {}
EraUI.PlateDebuffLists = L

L.WHICH = { "large", "medium" }
L.LIST_KEYS = { large = "plateDebuffLargeList", medium = "plateDebuffMediumList" }
L.SIZE_KEYS = { large = "plateDebuffLarge", medium = "plateDebuffMedium", small = "plateDebuffSmall" }
L.SIZES = { large = 34, medium = 26, small = 20 } -- as Core/Init.lua's defaults
L.LOW, L.HIGH = 14, 60
L.NAMES = { large = "Large", medium = "Medium", small = "Small" }
L.MOST = 60      -- entries in one list
L.MOST_IDS = 40  -- spell IDs in one entry

-- Each default: its name, every rank's spell ID (the debuff's own ID where
-- it differs from the spell cast: Freezing Trap's effect, the poisons'
-- debuffs, the silences of Kick and Counterspell's talents, Spell Lock's
-- silence 24259 beside the felhunter's two ranks), and who puts it on.
-- Pets' crowd control too (Squirt, 7 Dec 2026): the succubus's Seduction,
-- the felhunter's Spell Lock, the hunter pet's Intimidation stun (24394).
L.DEFAULTS = {
    large = {
        { "Blind", { 2094 }, "Rogue" },
        { "Sap", { 6770, 2070, 11297 }, "Rogue" },
        { "Gouge", { 1776, 1777, 8629, 11285, 11286 }, "Rogue" },
        { "Kidney Shot", { 408, 8643 }, "Rogue" },
        { "Cheap Shot", { 1833 }, "Rogue" },
        { "Fear", { 5782, 6213, 6215 }, "Warlock" },
        { "Psychic Scream", { 8122, 8124, 10888, 10890 }, "Priest" },
        { "Intimidating Shout", { 5246, 20511 }, "Warrior" },
        { "Howl of Terror", { 5484, 17928 }, "Warlock" },
        { "Polymorph", { 118, 12824, 12825, 12826, 28270, 28271, 28272 }, "Mage" },
        { "Hammer of Justice", { 853, 5588, 5589, 10308 }, "Paladin" },
        { "Death Coil", { 6789, 17925, 17926 }, "Warlock" },
        { "Seduction", { 6358 }, "Warlock pet" },
        { "Spell Lock", { 24259, 19244, 19647 }, "Warlock pet" },
        { "Intimidation", { 24394, 19577 }, "Hunter pet" },
        { "Hibernate", { 2637, 18657, 18658 }, "Druid" },
        { "Freezing Trap", { 3355, 14308, 14309 }, "Hunter" },
        { "Scatter Shot", { 19503 }, "Hunter" },
        { "Wyvern Sting", { 19386, 24132, 24133 }, "Hunter" },
        -- The stuns and Mind Control PvP players watch for too (Squirt, 7 Dec 2026).
        { "Bash", { 5211, 6798, 8983 }, "Druid" },
        { "Pounce", { 9005, 9823, 9827 }, "Druid" },
        { "Charge Stun", { 7922 }, "Warrior" },
        { "Intercept Stun", { 20253, 20614, 20615 }, "Warrior" },
        { "Concussion Blow", { 12809 }, "Warrior" },
        { "War Stomp", { 20549 }, "Tauren" },
        { "Mind Control", { 605, 10911, 10912 }, "Priest" },
    },
    medium = {
        { "Mortal Strike", { 12294, 21551, 21552, 21553 }, "Warrior" },
        { "Wound Poison", { 13218, 13220, 13222, 13223, 13224, 13228, 13229, 13230 }, "Rogue" },
        { "Aimed Shot", { 19434, 20900, 20901, 20902, 20903, 20904 }, "Hunter" },
        { "Hamstring", { 1715, 7372, 7373 }, "Warrior" },
        { "Crippling Poison", { 3409, 3420, 3421, 11201 }, "Rogue" },
        { "Frost Nova", { 122, 865, 6131, 10230 }, "Mage" },
        { "Entangling Roots", { 339, 1062, 5195, 5196, 9852, 9853, 19970, 19971, 19972, 19973, 19974, 19975 }, "Druid" },
        { "Counterspell", { 2139, 18469 }, "Mage" },
        { "Kick", { 1766, 1767, 1768, 1769, 18425 }, "Rogue" },
        { "Silence", { 15487 }, "Priest" },
        { "Disarm", { 676 }, "Warrior" },
        { "Viper Sting", { 3034, 14279, 14280 }, "Hunter" },
        { "Curse of Tongues", { 1714, 11719 }, "Warlock" },
        { "Feral Charge", { 19675, 1238122 }, "Druid" },
    },
}

local function Secret(value)
    return issecretvalue ~= nil and issecretvalue(value) == true
end

local function Whole(value)
    return type(value) == "number" and not Secret(value) and value == value and value > 0 and value < 2 ^ 31
        and value % 1 == 0
end

local function Setting(key)
    if type(EraUI.GetSetting) ~= "function" then return nil end
    local fine, value = pcall(EraUI.GetSetting, EraUI, key)
    if fine then return value end
    return nil
end

local function Copy(entry)
    local ids = {}
    for i, id in ipairs(entry.ids) do ids[i] = id end
    return { name = entry.name, ids = ids }
end

-- One saved entry as the plates can use it: a name (at most 64 letters) and
-- its whole-number IDs, or nil.
function L.Clean(entry)
    if type(entry) ~= "table" or type(entry.name) ~= "string" or entry.name == "" or type(entry.ids) ~= "table" then return nil end
    local ids, seen = {}, {}
    for _, id in ipairs(entry.ids) do
        if Whole(id) and not seen[id] and #ids < L.MOST_IDS then
            seen[id] = true
            ids[#ids + 1] = id
        end
    end
    if #ids == 0 then return nil end
    return { name = entry.name:sub(1, 64), ids = ids }
end

-- A list's entries (copies): the saved one, or the defaults.
function L.Entries(which)
    local out = {}
    local saved = Setting(L.LIST_KEYS[which] or "")
    if type(saved) == "table" then
        for _, entry in ipairs(saved) do
            local clean = L.Clean(entry)
            if clean and #out < L.MOST then out[#out + 1] = clean end
        end
        return out
    end
    for _, default in ipairs(L.DEFAULTS[which] or {}) do
        out[#out + 1] = Copy({ name = default[1], ids = default[2] })
    end
    return out
end

-- Whether a list is still its defaults (nothing saved).
function L.IsDefault(which)
    return type(Setting(L.LIST_KEYS[which] or "")) ~= "table"
end

-- A group's icon size in pixels: LOW to HIGH, its default when unreadable.
function L.Size(which)
    local size = Setting(L.SIZE_KEYS[which] or "")
    if type(size) ~= "number" or Secret(size) or size ~= size or math.abs(size) == math.huge then size = L.SIZES[which] or 20 end
    return math.floor(math.max(L.LOW, math.min(L.HIGH, size)) + .5)
end

-- Everyone's Debuffs: Medium and Small show anyone's, not only yours.
function L.Anyone()
    return Setting("plateDebuffAnyone") == true
end

---------------------------------------------------------------------------
-- Which IDs the game knows
---------------------------------------------------------------------------

local known = {} -- spell ID: true or false, once asked

function L.Known(id)
    if known[id] ~= nil then return known[id] end
    local spells = C_Spell
    local ask = type(spells) == "table" and spells.GetSpellInfo or nil
    -- No way to ask: every ID is kept.
    if type(ask) ~= "function" then return true end
    local fine, info = pcall(ask, id)
    if not fine or Secret(info) then return true end
    known[id] = info ~= nil
    return known[id]
end

-- A list's IDs the game knows, as a set ({ [id] = true }).
function L.IDs(which)
    local set = {}
    for _, entry in ipairs(L.Entries(which)) do
        for _, id in ipairs(entry.ids) do
            if L.Known(id) then set[id] = true end
        end
    end
    return set
end

---------------------------------------------------------------------------
-- Finding a spell by name or ID
---------------------------------------------------------------------------

local function Add(into, name, ids, who, debuff)
    local key = name:lower()
    local list = into[key]
    if not list then
        list = { name = name, ids = {}, seen = {} }
        into[key] = list
    end
    list.who = list.who or who
    list.debuff = list.debuff or debuff
    -- The suggestions' pool, in the order first seen: debuffs only.
    if debuff and not list.listed then
        list.listed = true
        into[0] = into[0] or {}
        into[0][#into[0] + 1] = list
    end
    for _, id in ipairs(ids) do
        if Whole(id) and not list.seen[id] then
            list.seen[id] = true
            list.ids[#list.ids + 1] = id
        end
    end
end

-- Every name EraUI knows the ranks of: the defaults, every debuff a class
-- or pet puts on an enemy (Look/PlateDebuffSpells.lua), then every class
-- spell the trainers teach (Modules/TrainingData.lua), by lower-case name.
-- [0] is the debuffs alone, one per name, for the suggestions.
local names
local function Names()
    if names then return names end
    names = {}
    for _, which in ipairs(L.WHICH) do
        for _, default in ipairs(L.DEFAULTS[which]) do Add(names, default[1], default[2], default[3], true) end
    end
    for _, row in ipairs(type(EraUI.PlateDebuffSpells) == "table" and EraUI.PlateDebuffSpells or {}) do
        if type(row) == "table" and type(row[1]) == "string" and type(row[3]) == "table" then Add(names, row[1], row[3], row[2], true) end
    end
    local data = EraUI.TrainingData
    for _, list in pairs(type(data) == "table" and type(data.classes) == "table" and data.classes or {}) do
        for _, row in ipairs(type(list) == "table" and list or {}) do
            if type(row) == "table" and type(row[6]) == "string" and row[6] ~= "" then Add(names, row[6], { row[1] }) end
        end
    end
    return names
end

-- The game's answer for a name or ID: its name and ID, or nil.
local function Ask(what)
    local spells = C_Spell
    local ask = type(spells) == "table" and spells.GetSpellInfo or nil
    if type(ask) ~= "function" then return nil end
    local fine, info = pcall(ask, what)
    if not fine or Secret(info) or type(info) ~= "table" then return nil end
    local name, id = info.name, info.spellID
    if Secret(name) or type(name) ~= "string" or name == "" then return nil end
    if not Whole(id) then id = type(what) == "number" and what or nil end
    return name, id
end

-- The debuffs a name being typed could be, for the list box's suggestions:
-- names starting with it first, then a word in them starting with it
-- ("lock" finds Spell Lock), then names holding it anywhere, each A to Z;
-- most of them (8 unless told). Each: { name, who, spell } (who puts it on;
-- spell, its first ID, for the icon). Nothing for an empty box or a number.
L.SUGGESTIONS = 8
function L.Suggest(text, most)
    if type(text) ~= "string" then return {} end
    text = text:gsub("^%s+", ""):gsub("%s+$", ""):lower()
    if text == "" or tonumber(text) then return {} end
    local tiers = { {}, {}, {} }
    for _, entry in ipairs(Names()[0] or {}) do
        local key = entry.name:lower()
        local at = key:find(text, 1, true)
        if at == 1 then tiers[1][#tiers[1] + 1] = entry
        elseif at and key:find(" " .. text, 1, true) then tiers[2][#tiers[2] + 1] = entry
        elseif at then tiers[3][#tiers[3] + 1] = entry end
    end
    local out = {}
    for _, tier in ipairs(tiers) do
        table.sort(tier, function(a, b) return a.name < b.name end)
        for _, entry in ipairs(tier) do
            if #out < (most or L.SUGGESTIONS) then out[#out + 1] = { name = entry.name, who = entry.who, spell = entry.ids[1] } end
        end
    end
    return out
end

-- What was typed (a name or a spell ID) as an entry: its name and all the
-- IDs it goes by, or nil and why not.
function L.Resolve(text)
    if type(text) ~= "string" then return nil, "Type a spell's name or ID." end
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return nil, "Type a spell's name or ID." end
    local number = tonumber(text)
    if number then
        if not Whole(number) then return nil, "That isn't a spell ID." end
        local name = Ask(number)
        if not name then return nil, "No spell has the ID " .. number .. "." end
        local ranks = Names()[name:lower()]
        local ids = { number }
        for _, id in ipairs(ranks and ranks.ids or {}) do
            if id ~= number then ids[#ids + 1] = id end
        end
        return { name = ranks and ranks.name or name, ids = ids }
    end
    local ranks = Names()[text:lower()]
    if ranks then return Copy(ranks) end
    local name, id = Ask(text)
    if name and id then return { name = name, ids = { id } } end
    return nil, "No spell called " .. text .. " found. Try its spell ID."
end

---------------------------------------------------------------------------
-- Changing a list
---------------------------------------------------------------------------

-- Where a name already is: its list and place, or nil.
function L.Find(name)
    local wanted = type(name) == "string" and name:lower() or nil
    if not wanted then return nil end
    for _, which in ipairs(L.WHICH) do
        for index, entry in ipairs(L.Entries(which)) do
            if entry.name:lower() == wanted then return which, index end
        end
    end
    return nil
end

local function Save(which, list)
    EraUI:SetSetting(L.LIST_KEYS[which], list)
    if type(EraUI.SaveSettings) == "function" then pcall(EraUI.SaveSettings, EraUI) end
    local classic = EraUI.Classic
    local refresh = type(classic) == "table" and classic.RefreshPlateDebuffs or nil
    if type(refresh) == "function" then return refresh() ~= false end
    return true
end

-- Adds what was typed to a list. Returns true and what to say, or false and why not.
function L.Add(which, text)
    if not L.LIST_KEYS[which] then return false, "No such list." end
    local entry, why = L.Resolve(text)
    if not entry then return false, why end
    local home, at = L.Find(entry.name)
    if home == which then return false, entry.name .. " is already on the " .. L.NAMES[home] .. " list." end
    local list = L.Entries(which)
    if #list >= L.MOST then return false, "The " .. L.NAMES[which] .. " list is full." end
    -- On the other list: moved here (Squirt, 7 Dec 2026: "and if i want it
    -- on the big?"), its old place saved first, the plates told once.
    local moved
    if home then
        local old = L.Entries(home)
        moved = table.remove(old, at)
        EraUI:SetSetting(L.LIST_KEYS[home], old)
        entry = moved or entry
    end
    list[#list + 1] = entry
    local now = Save(which, list)
    local later = now and "" or " The plates change when this fight ends."
    if home then
        return true, "Moved " .. entry.name .. " from " .. L.NAMES[home] .. " to " .. L.NAMES[which] .. "." .. later, now
    end
    return true, "Added " .. entry.name .. " to " .. L.NAMES[which] .. "." .. later, now
end

-- Takes one entry off a list. Returns its name, or nil.
function L.Remove(which, index)
    local list = L.Entries(which)
    local entry = list[index]
    if not entry then return nil end
    table.remove(list, index)
    local now = Save(which, list)
    return entry.name, now
end

-- The list back to its defaults (nothing saved).
function L.Reset(which)
    if not L.LIST_KEYS[which] then return false end
    return Save(which, nil)
end
