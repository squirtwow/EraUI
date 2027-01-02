local _, EraUI = ...

-- Loot Log (2026-12-30; off by default): what you loot, a line each with its
-- icon, in a few lines that fade one at a time, like a small chat window of
-- loot alone. Ticking it shows its box for a moment, to drag anywhere.
local L = {}
EraUI:RegisterModule("LootExtras", L)

local function On(key) return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting(key) == true end
local function Public(value) return not (issecretvalue and issecretvalue(value)) end

-- A frame you drag anywhere, its spot kept for the account under key.
local function Draggable(f, key, point, x, y)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetClampedToScreen(true)
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local fx, fy = self:GetCenter()
        local cx, cy = UIParent:GetCenter()
        if fx and cx then EraUIDB[key] = { x = math.floor(fx - cx + .5), y = math.floor(fy - cy + .5) } end
    end)
    f:ClearAllPoints()
    local spot = type(EraUIDB) == "table" and EraUIDB[key]
    if type(spot) == "table" and type(spot.x) == "number" then
        f:SetPoint("CENTER", UIParent, "CENTER", spot.x, spot.y)
    else
        f:SetPoint(point, UIParent, point, x, y)
    end
end

-- One of the game's own sentences, in your language, as a pattern.
local function Pattern(template)
    if type(template) ~= "string" then return nil end
    local p = template:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", "(.+)")
    return "^" .. p .. "$"
end

local log
local function Log()
    if log then return log end
    log = CreateFrame("ScrollingMessageFrame", "EraUILootLog", UIParent)
    log:SetSize(260, 110)
    log:SetFontObject(GameFontHighlightSmall)
    log:SetJustifyH("LEFT")
    log:SetInsertMode("BOTTOM")
    log:SetMaxLines(6)
    log:SetFading(true)
    log:SetTimeVisible(8)
    log:SetFadeDuration(1.5)
    Draggable(log, "lootLogSpot", "BOTTOMRIGHT", -320, 240)
    -- A faint box behind it, only while you're placing it (L.Place).
    log.back = log:CreateTexture(nil, "BACKGROUND")
    log.back:SetAllPoints()
    log.back:SetColorTexture(.05, .05, .06, .75)
    log.back:Hide()
    log:EnableMouse(false)
    log:Hide()
    return log
end

-- Takes the mouse (to drag it) only while there's something to see, so the
-- empty log never blocks a click. placing: with its box behind it.
local awake = 0
local function Wake(placing)
    awake = awake + 1
    local now = awake
    log:EnableMouse(true)
    log.back:SetShown(placing == true)
    local function Sleep()
        if now ~= awake then return end
        if log:IsMouseOver() then C_Timer.After(1, Sleep); return end
        log:EnableMouse(false)
        log.back:Hide()
    end
    C_Timer.After(placing and 15 or 9.5, Sleep)
end

-- As you tick it: where it is, and how to move it.
function L.Place()
    if not On("lootLog") then return end
    Log():Show()
    log:AddMessage("|T134400:14:14|t Your loot shows here. Drag to move it.")
    Wake(true)
end

local SELF
local function ReadLoot(message)
    if not SELF then
        SELF = {}
        for _, name in ipairs({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_SELF", "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF" }) do
            local p = Pattern(_G[name])
            if p then SELF[#SELF + 1] = (p:gsub("%%%%d", "(%%d+)")) end
        end
    end
    for _, p in ipairs(SELF) do
        local link, count = message:match(p)
        if link then return link, tonumber(count) or 1 end
    end
end

function L.Logged(message)
    if not On("lootLog") or not Public(message) or type(message) ~= "string" then return end
    local link, count = ReadLoot(message)
    if not link then return end
    local icon = 134400
    local id = tonumber(link:match("item:(%d+)"))
    if id and C_Item and C_Item.GetItemIconByID then icon = C_Item.GetItemIconByID(id) or icon end
    Log():AddMessage("|T" .. icon .. ":14:14|t " .. link .. (count > 1 and (" x" .. count) or ""))
    Wake(log.back:IsShown())
end

function L:Refresh()
    if On("lootLog") then Log():Show() elseif log then log:Hide() end
end

function L:Initialize()
    local events = CreateFrame("Frame")
    events:RegisterEvent("CHAT_MSG_LOOT")
    events:SetScript("OnEvent", function(_, _, message) L.Logged(message) end)
    self:Refresh()
end
