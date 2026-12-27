local _, E = ...

-- Loot Reminder (/era > Bags & Vendors > Bags & Loot > Loot reminder, 27 Dec
-- 2026): a warning before you leave a boss unlooted. A boss you kill is
-- remembered for 10 minutes. Start a Hearthstone or a teleport (Astral
-- Recall, a mage teleport or portal, Teleport: Moonglade) while one is
-- remembered and a big line in the middle of the screen says "You haven't
-- looted <boss>!", with a sound (Play A Sound, on to start with). Leave the
-- instance with one remembered and a line in your own chat says so.
--
-- A kill is heard from ENCOUNTER_END (a win only). In case Forever never
-- sends that for a classic dungeon, a dead boss is also caught from the unit
-- itself: a boss frame (boss1 to boss5), a "??" level, a world boss or a rare
-- elite, dead while you watch it as your target, and not tapped by others.
-- Opening its loot forgets it: by the loot's own source, the corpse's name,
-- or (with no corpse to name, as with auto loot) the newest one.
--
-- Health is secret on Forever and is never read here: only "dead or not",
-- names, levels and GUIDs, each checked before use. The combat log is closed
-- and the game's tooltip is never used.
local M = {}
E:RegisterModule("LootReminder", M)

local C = {
    FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",
    SOLID = "Interface\\Buttons\\WHITE8X8",
    KEEP = 600,  -- how long a kill is remembered, in seconds
    NEAR = 120,  -- a boss-like corpse looted this soon after a kill counts for it
    MERGE = 15,  -- the encounter and the unit's death within this: one kill, two names
    HOLD = 4, FADE = 1,
    RISE = 220,
    SOUNDS = {"RAID_WARNING", "READY_CHECK"},
    BOSSES = {"boss1", "boss2", "boss3", "boss4", "boss5"},
}
-- Spells that take you away: Hearthstone, Astral Recall, Teleport: Moonglade,
-- the mage teleports and the mage portals.
C.TELEPORTS = {
    [8690] = true, [556] = true, [18960] = true,
    [3561] = true, [3562] = true, [3563] = true, [3565] = true, [3566] = true, [3567] = true,
    [10059] = true, [11416] = true, [11417] = true, [11418] = true, [11419] = true, [11420] = true,
}

local S = {pending = {}, looted = {}, wasIn = nil, left = 0}

local function Enabled() return E:GetSetting("enabled") and E:GetSetting("lootReminder") and true or false end
local function Public(v) return not (issecretvalue and issecretvalue(v)) end
local function Num(v) return type(v) == "number" and Public(v) and v == v and math.abs(v) ~= math.huge end
local function Str(v) return type(v) == "string" and Public(v) and v ~= "" end
local function Yes(v) return Public(v) and v and true or false end
local function Now()
    local t = GetTime and GetTime()
    return Num(t) and t or 0
end
-- A game call that may be missing or may fail: its first answer, or nil.
local function Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if ok then return v end
    return nil
end

-- What's remembered ------------------------------------------------------------

local function Expire(now)
    for i = #S.pending, 1, -1 do
        if now - S.pending[i].at > C.KEEP then table.remove(S.pending, i) end
    end
    for name, at in pairs(S.looted) do
        if now - at > C.KEEP then S.looted[name] = nil end
    end
end

-- A kill: its name (and the corpse's GUID where known). The same boss again,
-- or a second name for a kill made a moment ago, joins the one there. A boss
-- looted in the last 10 minutes isn't remembered again.
function M:Remember(name, guid)
    if not Str(name) then return false end
    local now = Now()
    Expire(now)
    if S.looted[name] then return false end
    for _, p in ipairs(S.pending) do
        if p.names[name] or now - p.at <= C.MERGE then
            p.names[name] = true
            if Str(guid) then p.guid = p.guid or guid end
            return false
        end
    end
    S.pending[#S.pending + 1] = {name = name, names = {[name] = true}, at = now, guid = Str(guid) and guid or nil}
    return true
end

local function Forget(i, now)
    local p = table.remove(S.pending, i)
    if p then for name in pairs(p.names) do S.looted[name] = now end end
    return p ~= nil
end

function M:Pending()
    Expire(Now())
    return S.pending
end

-- Reading units -------------------------------------------------------------------

local function Exists(unit) return Yes(Call(UnitExists, unit)) end
local function Dead(unit) return Yes(Call(UnitIsDead, unit)) end
local function Name(unit)
    local name = Call(UnitName, unit)
    return Str(name) and name or nil
end
local function Guid(unit)
    local guid = Call(UnitGUID, unit)
    return Str(guid) and guid or nil
end

-- A boss frame, a "??" level, a world boss or a rare elite.
local function BossLike(unit)
    for _, boss in ipairs(C.BOSSES) do
        if Yes(Call(UnitIsUnit, unit, boss)) then return true end
    end
    local class = Call(UnitClassification, unit)
    if Str(class) and (class == "worldboss" or class == "rareelite") then return true end
    local level = Call(UnitLevel, unit)
    return Num(level) and level == -1
end

-- A dead boss on that unit: remembered, unless it's a player, tapped by
-- someone else, or (looking again at a corpse) one with nothing left on it.
function M:Check(unit, again)
    if not Enabled() or not Exists(unit) or not Dead(unit) then return false end
    if Yes(Call(UnitIsPlayer, unit)) or Yes(Call(UnitIsTapDenied, unit)) then return false end
    if not BossLike(unit) then return false end
    local guid = Guid(unit)
    if again and guid and type(CanLootUnit) == "function" then
        local ok, hasLoot = pcall(CanLootUnit, guid)
        if ok and Public(hasLoot) and hasLoot == false then return false end
    end
    return self:Remember(Name(unit), guid)
end

-- Looting ---------------------------------------------------------------------------

-- The GUIDs the open loot came from, where the game says.
local function LootSources()
    local found = {}
    local count = Call(GetNumLootItems)
    if not Num(count) or type(GetLootSourceInfo) ~= "function" then return found end
    for slot = 1, math.min(count, 40) do
        local ok, guid = pcall(GetLootSourceInfo, slot)
        if ok and Str(guid) then found[guid] = true end
    end
    return found
end

-- The corpse being looted: your target, or the one under the mouse.
local function Corpse()
    for _, unit in ipairs({"target", "mouseover"}) do
        if Exists(unit) and Dead(unit) then return unit end
    end
    return nil
end

function M:Looted()
    local now = Now()
    Expire(now)
    local list = S.pending
    if #list == 0 then return false end
    local sources = LootSources()
    for i = #list, 1, -1 do
        if list[i].guid and sources[list[i].guid] then return Forget(i, now) end
    end
    local unit = Corpse()
    if not unit then return Forget(#list, now) end
    local name = Name(unit)
    for i = #list, 1, -1 do
        if name and list[i].names[name] then return Forget(i, now) end
    end
    if BossLike(unit) and now - list[#list].at <= C.NEAR then return Forget(#list, now) end
    return false
end

-- The warning -------------------------------------------------------------------------

local function Build()
    if S.frame then return end
    local f = CreateFrame("Frame", "EraUILootReminder", UIParent, "BackdropTemplate")
    S.frame = f
    f:SetSize(360, 40)
    f:SetFrameStrata("HIGH")
    f:SetPoint("CENTER", UIParent, "CENTER", 0, C.RISE)
    f:EnableMouse(false)
    f:SetBackdrop({bgFile = C.SOLID, edgeFile = C.SOLID, edgeSize = 1})
    f:SetBackdropColor(.04, .04, .05, .85)
    f:SetBackdropBorderColor(.541, .427, .169, 1)
    f:Hide()
    local word = f:CreateFontString(nil, "OVERLAY")
    if word:SetFont(C.FONT, 22, "OUTLINE") == false then word:SetFont("Fonts\\FRIZQT__.TTF", 22, "OUTLINE") end
    word:SetShadowColor(0, 0, 0, 1)
    word:SetShadowOffset(1, -1)
    word:SetJustifyH("CENTER")
    word:SetWordWrap(false)
    word:SetPoint("CENTER", f, "CENTER", 0, 0)
    word:SetTextColor(1, .3, .25)
    S.word = word
end

local function OnUpdate(self, elapsed)
    S.left = S.left - (elapsed or 0)
    if S.left > C.FADE then return end
    if S.left <= 0 then
        self:SetScript("OnUpdate", nil)
        self:Hide()
        self:SetAlpha(1)
        S.left = 0
        return
    end
    self:SetAlpha(S.left / C.FADE)
end

local function Sound()
    if E:GetSetting("lootReminderSound") == false then return false end
    local kits = SOUNDKIT
    if type(kits) ~= "table" or type(PlaySound) ~= "function" then return false end
    for _, name in ipairs(C.SOUNDS) do
        local kit = kits[name]
        if kit ~= nil then
            pcall(PlaySound, kit)
            return true
        end
    end
    return false
end

-- "Lucifron", "Lucifron and 1 more".
local function Names()
    local list = S.pending
    local newest = list[#list]
    if not newest then return nil end
    if #list == 1 then return newest.name end
    return newest.name .. " and " .. (#list - 1) .. " more"
end

function M:Warn()
    local names = Names()
    if not names then return false end
    Build()
    local text = "You haven't looted " .. names .. "!"
    S.word:SetText(text)
    local w = S.word:GetStringWidth()
    S.frame:SetWidth(math.max(240, math.floor((Num(w) and w or 0) + 36.5)))
    S.left = C.HOLD + C.FADE
    S.frame:SetAlpha(1)
    S.frame:Show()
    S.frame:SetScript("OnUpdate", OnUpdate)
    self.shown = text
    Sound()
    return true
end

-- Events -------------------------------------------------------------------------------

local function OnCast(unit, spellID)
    if unit ~= "player" or not Num(spellID) or not C.TELEPORTS[spellID] then return end
    Expire(Now())
    if #S.pending > 0 then M:Warn() end
end

-- Out of an instance with a boss still remembered: one line in your own chat,
-- then it's forgotten (it can't be looted from here).
local function OnZone()
    local inside = Call(IsInInstance)
    if not Public(inside) then return end
    inside = inside and true or false
    if S.wasIn and not inside then
        Expire(Now())
        local names = Names()
        if names then E:Print("Loot Reminder: you left without looting " .. names .. ".") end
        S.pending = {}
    end
    S.wasIn = inside
end

local function OnEvent(_, event, a, b, c, d, e)
    if event == "PLAYER_ENTERING_WORLD" then
        M:Refresh()
        if Enabled() then OnZone() end
        return
    end
    if not Enabled() then return end
    if event == "ENCOUNTER_END" then
        if Public(e) and (e == 1 or e == true) then M:Remember(b) end
    elseif event == "LOOT_OPENED" then
        M:Looted()
    elseif event == "UNIT_SPELLCAST_START" then
        OnCast(a, c)
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        OnZone()
    elseif event == "PLAYER_TARGET_CHANGED" then
        M:Check("target", true)
    elseif event == "UNIT_HEALTH" or event == "UNIT_FLAGS" then
        if a == "target" or (Str(a) and a:match("^boss%d$")) then M:Check(a) end
    end
end

-- Switching on and off ------------------------------------------------------------

function M:Refresh()
    local events = S.events
    if not events then return end
    events:UnregisterAllEvents()
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    if not Enabled() then
        S.pending, S.wasIn = {}, nil
        if S.frame then S.frame:SetScript("OnUpdate", nil); S.frame:Hide() end
        return
    end
    for _, ev in ipairs({"ENCOUNTER_END", "LOOT_OPENED", "ZONE_CHANGED_NEW_AREA", "PLAYER_TARGET_CHANGED",
        "UNIT_HEALTH", "UNIT_FLAGS"}) do
        pcall(events.RegisterEvent, events, ev)
    end
    pcall(events.RegisterUnitEvent, events, "UNIT_SPELLCAST_START", "player")
    if S.wasIn == nil then
        local inside = Call(IsInInstance)
        if Public(inside) then S.wasIn = inside and true or false end
    end
end

function M:Initialize()
    S.events = CreateFrame("Frame")
    S.events:SetScript("OnEvent", OnEvent)
    self:Refresh()
end

-- /era > Bags & Vendors > Bags & Loot (Core/Settings.lua calls this with its
-- tick maker): the switch, then Play A Sound, shown while it's on.
function M:BuildRows(frame, MakeCheck)
    local switch = MakeCheck(frame, "Loot Reminder", "lootReminder", nil,
        "A warning if you hearth or teleport with a boss unlooted.", false)
    switch.searchText = switch.searchText .. " loot looting reminder boss unlooted hearth hearthstone teleport forgot corpse"
    local sound = MakeCheck(frame, "Play A Sound", "lootReminderSound", nil, "A sound with the warning.", false)
    sound.searchText = sound.searchText .. " loot reminder sound noise warning"
end
