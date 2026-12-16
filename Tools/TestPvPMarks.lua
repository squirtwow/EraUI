-- Honor & Marks (Modules/PvPMarks.lua) against a small mock of the game.
-- Off by default: no strip, no events. On: EraUI's own strip, sized at
-- once, movable, clamped, on HIGH; Honor read from currency 1792, else
-- 1901, else a list entry named Honor; marks from bags and bank (items
-- 20558 to 20560), plus a currency of that name; a full stack (30) in gold;
-- secret numbers shown as "--"; the drag kept as its place; off again: hidden
-- and its events dropped. The game's tooltip is never used.
local checks = 0
local function equal(got, want, label)
    checks = checks + 1
    assert(got == want, label .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end
unpack = unpack or table.unpack

local secrets = setmetatable({}, {__mode = "k"})
local realType = type
type = function(v) if secrets[v] then return "number" end return realType(v) end
local function Secret() local s = {}; secrets[s] = true; return s end
issecretvalue = function(v) return v ~= nil and secrets[v] == true end

-- Mock widgets
local fonts = {}
local function Widget(kind)
    local w = {kind = kind, shown = true, points = {}, scripts = {}, events = {}, text = "", width = 0, height = 0}
    local mt = {__index = function(_, key)
        return function(self, ...)
            local a, b = ...
            if key == "SetSize" then self.width, self.height = a, b
            elseif key == "SetWidth" then self.width = a
            elseif key == "SetHeight" then self.height = a
            elseif key == "GetWidth" then return self.width
            elseif key == "Show" then self.shown = true
            elseif key == "Hide" then self.shown = false; if self.scripts.OnHide then self.scripts.OnHide(self) end
            elseif key == "SetShown" then self.shown = a and true or false
            elseif key == "IsShown" then return self.shown
            elseif key == "SetScript" then self.scripts[a] = b
            elseif key == "RegisterEvent" then self.events[a] = true
            elseif key == "UnregisterAllEvents" then self.events = {}
            elseif key == "SetText" then self.text = a
            elseif key == "GetText" then return self.text
            elseif key == "GetStringWidth" then return #(self.text or "") * 7
            elseif key == "SetTextColor" then self.colour = {...}
            elseif key == "SetTexture" then self.texture = a
            elseif key == "SetFrameStrata" then self.strata = a
            elseif key == "SetMovable" then self.movable = a
            elseif key == "SetClampedToScreen" then self.clamped = a
            elseif key == "ClearAllPoints" then self.points = {}
            elseif key == "SetPoint" then self.points[#self.points + 1] = {...}
            elseif key == "CreateTexture" then return Widget("Texture")
            elseif key == "CreateFontString" then local t = Widget("FontString"); fonts[#fonts + 1] = t; return t
            elseif key == "GetLeft" then return self.left
            elseif key == "GetTop" then return self.top
            elseif key == "GetHeight" then return self.height
            elseif key == "StartMoving" then self.moving = true
            elseif key == "StopMovingOrSizing" then self.moving = false
            end
        end
    end}
    return setmetatable(w, mt)
end
local made = {}
UIParent = Widget("Frame"); UIParent.height = 768
CreateFrame = function(kind, name)
    local f = Widget(kind); f.name = name; made[#made + 1] = f
    return f
end
GameTooltip = setmetatable({}, {__index = function() error("the game's tooltip was used") end})

-- Mock game data
local currencies, list, bags = {}, {}, {}
C_CurrencyInfo = {
    GetCurrencyInfo = function(id) return currencies[id] end,
    GetCurrencyListSize = function() return #list end,
    GetCurrencyListInfo = function(i) return list[i] end,
}
C_Item = {
    GetItemCount = function(id, bank) equal(bank, true, "marks counted in the bank too"); return bags[id] or 0 end,
    GetItemNameByID = function(id) return ({[20558] = "Warsong Gulch Mark of Honor", [20559] = "Arathi Basin Mark of Honor",
        [20560] = "Alterac Valley Mark of Honor", [274895] = "Darkspear Islands Mark of Honor"})[id] end,
    GetItemIconByID = function(id) return id + 100000 end,
}
UnitFactionGroup = function() return "Horde" end
BreakUpLargeNumbers = function(v) local s = tostring(v); return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")) end
C_Timer = {After = function(_, fn) fn() end}

local settings = {enabled = true, pvpMarks = false}
local EraUI = {modules = {}}
function EraUI:RegisterModule(name, m) self.modules[name] = m end
function EraUI:GetSetting(k) return settings[k] end
function EraUI:SetSetting(k, v) settings[k] = v end
function EraUI:SaveSettings() end
assert(loadfile("Modules/PvPMarks.lua"))("EraUI", EraUI)
local M = EraUI.modules.PvPMarks
M:Initialize()
local events = made[1]
equal(#made, 1, "off: only its event frame")
equal(next(events.events), nil, "off: no events")

-- On, nothing yet
settings.pvpMarks = true
M:Refresh()
local strip = made[2]
equal(strip.name, "EraUIPvPMarks", "on: its own strip")
equal(strip.shown, true, "on: shown")
equal(strip.strata, "HIGH", "HIGH strata")
equal(strip.movable and strip.clamped, true, "movable and clamped")
equal(strip.height > 0 and strip.width > 0, true, "sized at once")
equal(events.events.CURRENCY_DISPLAY_UPDATE and events.events.BAG_UPDATE_DELAYED, true, "currency and bag events")
local function Counts()
    local out = {}
    for i, t in ipairs(fonts) do out[i] = t.text end
    return table.concat(out, " ")
end
local function Refresh() M:Update() end
equal(#fonts, 5, "five counts: Honor and four marks")
equal(Counts(), "-- 0 0 0 0", "nothing known yet: Honor --, marks 0")

-- Honor from 1792, marks from bags
currencies[1792] = {name = "Honor", quantity = 12345, maxQuantity = 25000, iconFileID = 555}
bags[20558], bags[20559], bags[20560], bags[274895] = 12, 30, 3, 9
Refresh()
equal(Counts(), "12,345 12 30 3 9", "Honor and marks")
equal(fonts[3].colour[1] == 1 and fonts[3].colour[2] == .82, true, "a full stack (30) in gold")
equal(fonts[2].colour[2] == .82, false, "12 marks not gold")

-- 1792 empty, 1901 has it
currencies[1792] = {name = "Honor", quantity = 0}
currencies[1901] = {name = "Honor", quantity = 800}
Refresh()
equal(Counts():match("^%S+"), "800", "Classic Honor (1901) when retail's is empty")

-- neither ID: a list entry named Honor
currencies[1792], currencies[1901] = nil, nil
list = {{name = "Honor", quantity = 77, iconFileID = 1}}
Refresh()
equal(Counts():match("^%S+"), "77", "Honor found in the currency list")

-- marks kept as a currency of the item's name
list[2] = {name = "Arathi Basin Mark of Honor", quantity = 5, maxQuantity = 30, iconFileID = 2}
bags[20559] = 0
Refresh()
equal(Counts(), "77 12 5 3 9", "a mark kept as a currency")

-- secret numbers are never shown
bags[20558] = Secret()
Refresh()
equal(Counts(), "77 -- 5 3 9", "a secret count shows --")
bags[20558] = 12

-- the drag is kept as its place
strip.scripts.OnDragStart(strip)
strip.left, strip.top = 300, 700
strip.scripts.OnDragStop(strip)
equal(settings.pvpMarksPosition.x, 300, "place kept: x")
equal(settings.pvpMarksPosition.y, 700 - 768, "place kept: y from the top")

-- off again
settings.pvpMarks = false
M:Refresh()
equal(strip.shown, false, "off: hidden")
equal(next(events.events), nil, "off: events dropped")
Refresh()
equal(strip.shown, false, "off: an update doesn't show it")

print("Honor & Marks checks passed: " .. checks .. " assertions.")
