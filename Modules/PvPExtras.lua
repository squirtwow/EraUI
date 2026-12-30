local _, EraUI = ...

-- Battleground extras (2026-12-30, the roadmap's Tier 2), each off by default:
--   Queue Helper: your battleground queues on screen: how long you've waited
--     and the game's estimate. When one is ready: a sound (on the Master
--     channel, so it plays with game sounds off), the taskbar icon flashing,
--     and a countdown until the invite runs out, with a warning at 20 seconds.
--   Battleground Timers: while you're dead in a battleground, the countdown
--     to the spirit healer's next resurrection.
--   Flag Carriers: in Warsong Gulch, who carries each flag, read from the
--     game's own battleground messages. Click a name to target the carrier
--     (out of a fight; in one the click follows the carrier only after it).
-- EraUI's own frames; the carrier buttons are secure buttons of its own.
local P = {}
EraUI:RegisterModule("PvPExtras", P)

local function On(key) return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting(key) == true end
local function Public(value) return not (issecretvalue and issecretvalue(value)) end
local function Num(value) if Public(value) and type(value) == "number" then return value end end

local function Clock(s)
    s = math.max(0, math.floor(s + .5))
    return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

local function Panel(name, key, point, x, y, wide)
    local f = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    f:SetSize(wide or 200, 24)
    f:SetFrameStrata("MEDIUM")
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    f:SetBackdropColor(.05, .05, .06, .82)
    f:SetBackdropBorderColor(.35, .32, .26, 1)
    f:SetMovable(true); f:SetClampedToScreen(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local fx, fy = self:GetCenter()
        local cx, cy = UIParent:GetCenter()
        if fx and cx then EraUIDB[key] = { x = math.floor(fx - cx + .5), y = math.floor(fy - cy + .5) } end
    end)
    local spot = EraUIDB[key]
    if type(spot) == "table" and type(spot.x) == "number" then f:SetPoint("CENTER", UIParent, "CENTER", spot.x, spot.y)
    else f:SetPoint(point, UIParent, point, x, y) end
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.text:SetPoint("TOPLEFT", 8, -6)
    f.text:SetJustifyH("LEFT")
    f:Hide()
    return f
end

-- Your faction's colours (30 Dec 2026, Squirt: the box was plain and big):
-- Horde red, Alliance blue; anyone else a neutral gold.
local FACTION = {
    Horde = { .86, .2, .14, "Interface\\TargetingFrame\\UI-PVP-Horde", "ff6a5a" },
    Alliance = { .22, .46, .96, "Interface\\TargetingFrame\\UI-PVP-Alliance", "7aa6ff" },
}
local NEUTRAL = { .8, .66, .3, nil, "ffd26a" }
local function Faction()
    local group = UnitFactionGroup and UnitFactionGroup("player")
    return Public(group) and FACTION[group] or NEUTRAL
end

-- The queue box's dress: a thin faction edge on the left, the faction's
-- emblem, a faction-tinted border, and only as wide as its text.
local function Dress(f)
    local c = Faction()
    if not f.edge then
        f.edge = f:CreateTexture(nil, "ARTWORK")
        f.edge:SetPoint("TOPLEFT", 1, -1)
        f.edge:SetPoint("BOTTOMLEFT", 1, 1)
        f.edge:SetWidth(3)
        f.icon = f:CreateTexture(nil, "ARTWORK")
        f.icon:SetSize(20, 20)
        f.icon:SetPoint("LEFT", 6, 0)
        f.text:ClearAllPoints()
        f.text:SetPoint("LEFT", f.icon, "RIGHT", 2, 0)
    end
    f.edge:SetColorTexture(c[1], c[2], c[3], 1)
    f:SetBackdropColor(.04, .04, .05, .88)
    f:SetBackdropBorderColor(c[1] * .55, c[2] * .55, c[3] * .55, 1)
    if c[4] then
        f.icon:SetTexture(c[4])
        f.icon:SetTexCoord(0, .62, 0, .62)
        f.icon:Show()
        f.text:SetPoint("LEFT", f.icon, "RIGHT", 2, 0)
    else
        f.icon:Hide()
        f.text:SetPoint("LEFT", f, "LEFT", 10, 0)
    end
    return c
end

---------------------------------------------------------------------------
-- Queue Helper and Battleground Timers
---------------------------------------------------------------------------

local queue, warned, rang = nil, {}, {}

local function QueueLines()
    local lines = {}
    if not (GetMaxBattlefieldID and GetBattlefieldStatus) then return lines end
    for i = 1, GetMaxBattlefieldID() do
        local status, map = GetBattlefieldStatus(i)
        if Public(status) and Public(map) and map then
            if status == "queued" then
                local waited = Num(GetBattlefieldTimeWaited and GetBattlefieldTimeWaited(i))
                local estimate = Num(GetBattlefieldEstimatedWaitTime and GetBattlefieldEstimatedWaitTime(i))
                local line = map .. "  |cff" .. Faction()[5] .. Clock((waited or 0) / 1000) .. "|r"
                if estimate and estimate > 0 then line = line .. "  |cff999999~" .. Clock(estimate / 1000) .. "|r" end
                lines[#lines + 1] = line
                rang[i], warned[i] = nil, nil
            elseif status == "confirm" then
                local left = Num(GetBattlefieldPortExpiration and GetBattlefieldPortExpiration(i))
                if left and left > 1000 then left = left / 1000 end
                lines[#lines + 1] = "|cff66ff66" .. map .. " is ready!|r" .. (left and ("  " .. Clock(left) .. " left") or "")
                if not rang[i] then
                    rang[i] = true
                    if SOUNDKIT and SOUNDKIT.READY_CHECK then PlaySound(SOUNDKIT.READY_CHECK, "Master") end
                    if FlashClientIcon then FlashClientIcon() end
                end
                if left and left <= 20 and not warned[i] then
                    warned[i] = true
                    if SOUNDKIT and SOUNDKIT.RAID_WARNING then PlaySound(SOUNDKIT.RAID_WARNING, "Master") end
                    if RaidNotice_AddMessage and RaidWarningFrame then
                        RaidNotice_AddMessage(RaidWarningFrame, map .. " invite runs out in 20 seconds!", ChatTypeInfo and ChatTypeInfo.RAID_WARNING or { r = 1, g = .3, b = .2 })
                    end
                end
            else
                rang[i], warned[i] = nil, nil
            end
        end
    end
    return lines
end

-- The spirit healer brings everyone back in waves, every 30 seconds. The game
-- says when the next one is only while you're dead (GetAreaSpiritHealerTime),
-- so a countdown seen then marks a wave and the next ones follow from it while
-- you're alive (Squirt, 30 Dec 2026: "so you know if you die now you can rez
-- in x seconds"). Before any is seen: worked out from the match's run time,
-- shown as "about".
local WAVE = 30
local wave -- GetTime() of a wave seen this match
P.ResetWave = function() wave = nil end

local function TimerLines()
    local lines = {}
    if not On("bgTimers") then return lines end
    local _, kind = IsInInstance()
    if kind ~= "pvp" then return lines end
    local dead = UnitIsDeadOrGhost("player")
    local now = GetTime()
    if Public(dead) and dead and GetAreaSpiritHealerTime then
        local left = Num(GetAreaSpiritHealerTime())
        -- Dead: the game shows its own countdown, so only the wave is noted here.
        if left and left > 0 then wave = now + left end
        return lines
    end
    local nextIn, about
    if wave then
        local since = now - wave
        nextIn = since < 0 and -since or (WAVE - since % WAVE)
    else
        local run = Num(GetBattlefieldInstanceRunTime and GetBattlefieldInstanceRunTime())
        if run and run > 0 then nextIn, about = WAVE - (run / 1000) % WAVE, true end
    end
    if nextIn then lines[#lines + 1] = "Next rez " .. (about and "about " or "") .. Clock(nextIn) end
    return lines
end

local function DrawQueue()
    local lines = {}
    if On("queueHelper") then for _, l in ipairs(QueueLines()) do lines[#lines + 1] = l end end
    for _, l in ipairs(TimerLines()) do lines[#lines + 1] = l end
    if #lines == 0 then
        if queue then queue:Hide() end
        return
    end
    queue = queue or Panel("EraUIQueueHelper", "queueHelperSpot", "TOP", 0, -160, 240)
    local c = Dress(queue)
    queue.text:SetText(table.concat(lines, "\n"))
    local wide = (queue.text:GetStringWidth() or 120) + (c[4] and 38 or 20)
    local tall = math.max(26, 12 + (queue.text:GetStringHeight() or 12))
    queue:SetSize(math.floor(wide + .5), math.floor(tall + .5))
    queue:Show()
end

---------------------------------------------------------------------------
-- Flag Carriers
---------------------------------------------------------------------------

local carriers = {} -- faction ("Alliance"/"Horde") -> carrier's name
local flags

local function Flags()
    if flags then return flags end
    -- The same faction look as the queue box (30 Dec 2026): a thin edge and
    -- border in your faction's colour, a row per flag with its flag icon and
    -- the carrier's name in that side's colour.
    flags = Panel("EraUIFlagCarriers", "flagCarriersSpot", "TOP", 0, -80, 170)
    flags.text:SetText("")
    local c = Faction()
    flags.edge = flags:CreateTexture(nil, "ARTWORK")
    flags.edge:SetPoint("TOPLEFT", 1, -1)
    flags.edge:SetPoint("BOTTOMLEFT", 1, 1)
    flags.edge:SetWidth(3)
    flags.edge:SetColorTexture(c[1], c[2], c[3], 1)
    flags:SetBackdropColor(.04, .04, .05, .88)
    flags:SetBackdropBorderColor(c[1] * .55, c[2] * .55, c[3] * .55, 1)
    flags.rows = {}
    for i, side in ipairs({ "Alliance", "Horde" }) do
        local b = CreateFrame("Button", nil, flags, "SecureActionButtonTemplate")
        b:SetSize(156, 18)
        b:SetPoint("TOPLEFT", 8, -4 - (i - 1) * 18)
        b:RegisterForClicks("AnyUp", "AnyDown")
        b:SetAttribute("type", "macro")
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(16, 16)
        b.icon:SetPoint("LEFT")
        b.icon:SetTexture(side == "Alliance" and "Interface\\WorldStateFrame\\AllianceFlag" or "Interface\\WorldStateFrame\\HordeFlag")
        b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
        b.side = side
        flags.rows[side] = b
    end
    flags:SetHeight(44)
    return flags
end

local function DrawFlags()
    local _, kind = IsInInstance()
    if not On("flagCarriers") or kind ~= "pvp" or (not carriers.Alliance and not carriers.Horde) then
        if flags then flags:SetAlpha(0) end
        return
    end
    -- (Made and first shown out of a fight: it holds secure buttons.)
    if not flags and InCombatLockdown() then return end
    local f = Flags()
    if not f:IsShown() then
        if InCombatLockdown() then return end
        f:Show()
    end
    f:SetAlpha(1)
    for side, b in pairs(f.rows) do
        local who = carriers[side]
        b.text:SetText(who or "At base")
        local c = FACTION[side]
        if who then b.text:SetTextColor(c[1] + (1 - c[1]) * .35, c[2] + (1 - c[2]) * .35, c[3] + (1 - c[3]) * .35)
        else b.text:SetTextColor(.6, .6, .6) end
        if not InCombatLockdown() then b:SetAttribute("macrotext", who and ("/targetexact " .. who) or "") end
    end
end

-- "The Horde flag was picked up by Name!" and the like, in your language
-- where the game gives its sentences; else the English ones.
local function Heard(message)
    if not Public(message) or type(message) ~= "string" then return end
    local side, who = message:match("The (%a+) [Ff]lag was picked up by (.-)!")
    if side and who then carriers[side] = who; return DrawFlags() end
    -- Captured, dropped or returned, however the game words it (Forever writes "Flag"):
    -- that side's flag is back at base; "placed at their bases" clears both.
    local lower = message:lower()
    if lower:find("at their bases", 1, true) then carriers = {}; return DrawFlags() end
    if lower:find("captured", 1, true) or lower:find("dropped", 1, true) or lower:find("returned", 1, true) then
        local changed = false
        for _, flagSide in ipairs({ "Alliance", "Horde" }) do
            if lower:find(flagSide:lower() .. " flag", 1, true) then carriers[flagSide] = nil; changed = true end
        end
        if changed then return DrawFlags() end
    end
end

---------------------------------------------------------------------------
-- Set up
---------------------------------------------------------------------------

function P:Refresh()
    DrawQueue()
    DrawFlags()
end

function P:Initialize()
    local events = CreateFrame("Frame")
    for _, e in ipairs({ "UPDATE_BATTLEFIELD_STATUS", "PLAYER_ENTERING_WORLD", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
        "CHAT_MSG_BG_SYSTEM_ALLIANCE", "CHAT_MSG_BG_SYSTEM_HORDE", "CHAT_MSG_BG_SYSTEM_NEUTRAL", "PLAYER_REGEN_ENABLED" }) do
        pcall(events.RegisterEvent, events, e)
    end
    events:SetScript("OnEvent", function(_, event, message)
        if event:find("^CHAT_MSG_BG_SYSTEM") then Heard(message) return end
        if event == "PLAYER_ENTERING_WORLD" then carriers = {}; P.ResetWave() end
        P:Refresh()
    end)
    local since = 0
    local tick = CreateFrame("Frame")
    tick:SetScript("OnUpdate", function(_, elapsed)
        since = since + elapsed
        if since < 1 then return end
        since = 0
        if On("queueHelper") or On("bgTimers") then DrawQueue() end
    end)
    self:Refresh()
end
