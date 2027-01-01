local _, EraUI = ...

-- Class and profession extras (2026-12-30, the roadmap's Tier 2), each off
-- by default:
--   Profession Cooldowns: remembers when your crafting cooldowns (transmutes,
--     Mooncloth) are ready again, for every character on the account, says so
--     in chat when one is, and lists them all at login.
--   Five Second Rule: a small bar that runs down for the five seconds after a
--     spell that costs mana, when Spirit regenerates nothing. Drag it anywhere.
--   Group Buffs: for priests, mages and druids, a short list of who in your
--     group is missing your buff (or has under five minutes left). Click a
--     name to buff them; right-click for the group version. Out of a fight
--     only (the list hides in one, as your buffs are hidden then). Drag the
--     list by its title.
-- EraUI's own frames; the buttons in Group Buffs are secure buttons of its
-- own, set up out of a fight (see-through in a fight, as a secure list can't
-- be hidden then).
local X = {}
EraUI:RegisterModule("ClassExtras", X)

local function On(key) return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting(key) == true end
local function Public(value) return not (issecretvalue and issecretvalue(value)) end
local function Num(value) if Public(value) and type(value) == "number" then return value end end
local function Say(text) if EraUI.Print then EraUI:Print(text) end end

local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then
        local name = C_Spell.GetSpellName(id)
        if Public(name) then return name end
    end
end
local function Knows(id)
    if IsPlayerSpell then local ok, yes = pcall(IsPlayerSpell, id); if ok and yes then return true end end
    if IsSpellKnown then local ok, yes = pcall(IsSpellKnown, id); if ok and yes then return true end end
    return false
end

-- A spot you drag a frame to, kept for the account under key.
local function Draggable(f, key, point, x, y, handle)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    local grip = handle or f
    grip:EnableMouse(true)
    grip:RegisterForDrag("LeftButton")
    grip:SetScript("OnDragStart", function() f:StartMoving() end)
    grip:SetScript("OnDragStop", function()
        f:StopMovingOrSizing()
        local fx, fy = f:GetCenter()
        local cx, cy = UIParent:GetCenter()
        if fx and cx then EraUIDB[key] = { x = math.floor(fx - cx + .5), y = math.floor(fy - cy + .5) } end
    end)
    f:ClearAllPoints()
    local spot = EraUIDB[key]
    if type(spot) == "table" and type(spot.x) == "number" then f:SetPoint("CENTER", UIParent, "CENTER", spot.x, spot.y)
    else f:SetPoint(point, UIParent, point, x, y) end
end

---------------------------------------------------------------------------
-- Profession Cooldowns
---------------------------------------------------------------------------

-- First ranks of the crafts with a cooldown on WoW Forever's 1.x professions.
local CRAFTS = { 11479, 11480, 17187, 17559, 17560, 17561, 17562, 17563, 17564, 17565, 17566, 18560 }

local function Who()
    local name = UnitName("player")
    return Public(name) and name or "?"
end
local function Book()
    EraUIDB.profCooldowns = type(EraUIDB.profCooldowns) == "table" and EraUIDB.profCooldowns or {}
    return EraUIDB.profCooldowns
end
local function Left(seconds)
    seconds = math.max(0, math.floor(seconds))
    local h, m = math.floor(seconds / 3600), math.floor(seconds % 3600 / 60)
    return h > 0 and (h .. "h " .. m .. "m") or (m .. "m")
end

-- Each known craft's cooldown, written down as the moment it's ready.
local function Learn()
    if not On("profCooldowns") or not (C_Spell and C_Spell.GetSpellCooldown) then return end
    local book, me = Book(), Who()
    book[me] = type(book[me]) == "table" and book[me] or {}
    for _, id in ipairs(CRAFTS) do
        if Knows(id) then
            local ok, cd = pcall(C_Spell.GetSpellCooldown, id)
            local start, duration = ok and type(cd) == "table" and Num(cd.startTime), ok and type(cd) == "table" and Num(cd.duration)
            local name = SpellName(id) or tostring(id)
            if start and duration and duration > 60 then
                local ready = time() + (start + duration - GetTime())
                book[me][name] = { ready = math.floor(ready), told = false }
            elseif start and duration == 0 and book[me][name] == nil then
                book[me][name] = { ready = time(), told = true }
            end
        end
    end
end

local function Tell(all)
    if not On("profCooldowns") then return end
    local now = time()
    for who, crafts in pairs(Book()) do
        if type(crafts) == "table" then
            for name, entry in pairs(crafts) do
                if type(entry) == "table" and type(entry.ready) == "number" then
                    if now >= entry.ready and not entry.told then
                        entry.told = true
                        Say(name .. " is ready on " .. who .. ".")
                    elseif all and now < entry.ready then
                        Say(name .. " on " .. who .. ": ready in " .. Left(entry.ready - now) .. ".")
                    end
                end
            end
        end
    end
end

---------------------------------------------------------------------------
-- Five Second Rule
---------------------------------------------------------------------------

local five, fiveEnds = nil, 0
local function Five()
    if five then return five end
    five = CreateFrame("StatusBar", "EraUIFiveSecondRule", UIParent, "BackdropTemplate")
    five:SetSize(140, 8)
    five:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    five:SetStatusBarColor(.4, .6, 1)
    five:SetMinMaxValues(0, 5)
    five:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    five:SetBackdropColor(.05, .05, .06, .8)
    five:SetBackdropBorderColor(.3, .28, .26, 1)
    Draggable(five, "fiveSecondSpot", "CENTER", 0, -160)
    five:SetScript("OnUpdate", function(self)
        local left = fiveEnds - GetTime()
        if left <= 0 then self:Hide() return end
        self:SetValue(left)
    end)
    five:Hide()
    return five
end

local function CostsMana(spellID)
    if not (C_Spell and C_Spell.GetSpellPowerCost) or not Num(spellID) then return false end
    local ok, costs = pcall(C_Spell.GetSpellPowerCost, spellID)
    if not ok or type(costs) ~= "table" then return false end
    for _, cost in ipairs(costs) do
        if type(cost) == "table" and Public(cost.type) and cost.type == 0 and Num(cost.cost) and cost.cost > 0 then return true end
    end
    return false
end

---------------------------------------------------------------------------
-- Group Buffs
---------------------------------------------------------------------------

local BUFFS = {
    PRIEST = { { one = 1243, all = 21562 }, { one = 14752, all = 27681 }, { one = 976, all = 27683 } },
    MAGE = { { one = 1459, all = 23028 } },
    DRUID = { { one = 1126, all = 21849 } },
}
local ROWS, ROW = 10, 18
local list

local function MyBuff()
    local _, class = UnitClass("player")
    for _, buff in ipairs(BUFFS[class] or {}) do
        if Knows(buff.one) then return SpellName(buff.one), Knows(buff.all) and SpellName(buff.all) or nil end
    end
end

-- Seconds left on a unit's buff by name: a number, 0 if missing, nil unknown.
local function BuffLeft(unit, name)
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return nil end
    for i = 1, 40 do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
        if not ok or type(aura) ~= "table" then break end
        if not Public(aura.name) then return nil end
        if aura.name == name then
            local ends = Num(aura.expirationTime)
            if not ends or ends == 0 then return 3600 end
            return ends - GetTime()
        end
    end
    return 0
end

local function Units()
    local out = { "player" }
    if IsInRaid and IsInRaid() then
        out = {}
        for i = 1, 40 do out[#out + 1] = "raid" .. i end
    elseif IsInGroup and IsInGroup() then
        for i = 1, 4 do out[#out + 1] = "party" .. i end
    end
    return out
end

local function List()
    if list then return list end
    list = CreateFrame("Frame", "EraUIGroupBuffs", UIParent, "BackdropTemplate")
    list:SetSize(170, 24)
    list:SetFrameStrata("MEDIUM")
    list:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    list:SetBackdropColor(.05, .05, .06, .85)
    list:SetBackdropBorderColor(.35, .32, .26, 1)
    local head = CreateFrame("Frame", nil, list)
    head:SetPoint("TOPLEFT"); head:SetPoint("TOPRIGHT"); head:SetHeight(20)
    list.title = head:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    list.title:SetPoint("LEFT", 6, 0)
    Draggable(list, "groupBuffsSpot", "LEFT", 260, 80, head)
    list.rows = {}
    for i = 1, ROWS do
        local b = CreateFrame("Button", nil, list, "SecureActionButtonTemplate")
        b:SetSize(158, ROW)
        b:SetPoint("TOPLEFT", 6, -20 - (i - 1) * ROW)
        b:RegisterForClicks("AnyUp", "AnyDown")
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("LEFT", 2, 0)
        b.text:SetJustifyH("LEFT")
        b:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
        b:GetHighlightTexture():SetVertexColor(1, 1, 1, .12)
        b:Hide()
        list.rows[i] = b
    end
    list:Hide()
    return list
end

local function DrawBuffs()
    if InCombatLockdown() then return end
    local one, all = MyBuff()
    if not On("groupBuffs") or not one then
        if list then list:Hide() end
        return
    end
    local l = List()
    l:SetAlpha(1)
    l.title:SetText(one .. ": missing")
    local shown = 0
    for _, unit in ipairs(Units()) do
        if shown >= ROWS then break end
        local exists, dead = UnitExists(unit), UnitIsDeadOrGhost(unit)
        if Public(exists) and exists and Public(dead) and not dead then
            local left = BuffLeft(unit, one)
            if left and left < 300 then
                shown = shown + 1
                local b = l.rows[shown]
                b:SetAttribute("type1", "spell"); b:SetAttribute("spell1", one); b:SetAttribute("unit", unit)
                if all then b:SetAttribute("type2", "spell"); b:SetAttribute("spell2", all) else b:SetAttribute("type2", nil) end
                local name = UnitName(unit)
                local _, class = UnitClass(unit)
                local c = Public(class) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
                b.text:SetText((Public(name) and name or unit) .. (left > 0 and ("  " .. math.floor(left / 60) .. "m") or ""))
                if c then b.text:SetTextColor(c.r, c.g, c.b) else b.text:SetTextColor(1, 1, 1) end
                b:Show()
            end
        end
    end
    for i = shown + 1, ROWS do l.rows[i]:Hide() end
    l:SetHeight(24 + shown * ROW)
    l:SetShown(shown > 0)
end

---------------------------------------------------------------------------
-- Set up
---------------------------------------------------------------------------

function X:Refresh()
    if not On("fiveSecondRule") and five then five:Hide() end
    Learn()
    DrawBuffs()
end

function X:Initialize()
    local events = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "SPELL_UPDATE_COOLDOWN", "TRADE_SKILL_SHOW", "UNIT_SPELLCAST_SUCCEEDED",
        "GROUP_ROSTER_UPDATE", "UNIT_AURA", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED" }) do
        pcall(events.RegisterEvent, events, e)
    end
    local auraQueued = false
    events:SetScript("OnEvent", function(_, event, unit, _, spellID)
        if event == "UNIT_SPELLCAST_SUCCEEDED" then
            if unit == "player" and On("fiveSecondRule") and CostsMana(spellID) then
                fiveEnds = GetTime() + 5
                Five():Show()
            end
            if unit == "player" and On("profCooldowns") then C_Timer.After(1, Learn) end
            return
        end
        if event == "PLAYER_ENTERING_WORLD" then
            C_Timer.After(5, function() Learn(); Tell(true) end)
            return
        end
        if event == "SPELL_UPDATE_COOLDOWN" or event == "TRADE_SKILL_SHOW" then
            if On("profCooldowns") then Learn() end
            return
        end
        if event == "PLAYER_REGEN_DISABLED" then
            -- (A secure list can't be hidden in a fight: it goes see-through.)
            if list then list:SetAlpha(0) end
            return
        end
        if event == "UNIT_AURA" or event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_REGEN_ENABLED" then
            if On("groupBuffs") and not auraQueued then
                auraQueued = true
                C_Timer.After(.5, function() auraQueued = false; DrawBuffs() end)
            end
        end
    end)
    C_Timer.NewTicker(60, function() Tell(false) end)
    self:Refresh()
end
