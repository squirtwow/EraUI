-- Food & Drink (Modules/FoodDrink.lua) against a small mock game: reading
-- each item's use-spell text into what the line shows (health, mana with
-- per second, ranges, percent, energy, Well Fed buffs), which tab it's on and
-- which bars grey it; the bag scan (food only, level check, loading items,
-- strongest first); and the window: off by default, never opens in a fight,
-- lines are item buttons, tabs and search filter, it closes as a fight starts.
-- Run: & 'C:\AddonDev\_Toolchain\lua-check\node_modules\.bin\fengari.cmd' Tools/TestFoodDrink.lua
local checks = 0
local function Equal(got, want, what)
    checks = checks + 1
    if got ~= want then error(what .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end

-- A frame: every method a no-op unless the test needs what it did.
local made = {}
local function Frame(name)
    local f = {shown = true, scripts = {}, attrs = {}, text = "", events = {}, name = name, alpha = 1}
    setmetatable(f, {__index = function(_, key)
        if type(key) == "string" and key:find("^Create") then return function() return Frame() end end
        return function() end
    end})
    function f:SetScript(event, fn) self.scripts[event] = fn end
    function f:HookScript(event, fn) self.scripts[event] = fn end
    function f:Show() self.shown = true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
    function f:Hide() local was = self.shown; self.shown = false; if was and self.scripts.OnHide then self.scripts.OnHide(self) end end
    function f:SetShown(on) if on then self:Show() else self:Hide() end end
    function f:IsShown() return self.shown end
    function f:SetText(text) self.text = text end
    function f:GetText() return self.text end
    function f:GetStringWidth() return #tostring(self.text) * 6 end
    function f:GetWidth() return self.w or 40 end
    function f:SetWidth(w) self.w = w end
    function f:SetSize(w, h) self.w, self.h = w, h end
    function f:SetHeight(h) self.h = h end
    function f:GetFrameLevel() return 1 end
    function f:SetAlpha(a) self.alpha = a end
    function f:SetAttribute(k, v) self.attrs[k] = v end
    function f:GetAttribute(k) return self.attrs[k] end
    function f:RegisterEvent(e) self.events[e] = true end
    function f:RegisterUnitEvent(e) self.events[e] = true end
    function f:UnregisterAllEvents() self.events = {} end
    made[#made + 1] = f
    if name then _G[name] = f end
    return f
end
_G.CreateFrame = function(_, name) return Frame(name) end
_G.UIParent = Frame()
function UIParent:GetEffectiveScale() return 1 end
_G.UISpecialFrames = {}
_G.STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
_G.Enum = {PowerType = {Mana = 0}}
_G.UnitHealthMax = function() return 1000 end
_G.UnitPowerMax = function() return 2000 end
_G.UnitLevel = function() return 40 end
_G.GetCursorPosition = function() return 500, 400 end
_G.GetTime = function() return 100 end
local combat = false
_G.InCombatLockdown = function() return combat end
_G.C_Timer = {After = function(_, fn) fn() end}
_G.tinsert = table.insert
_G.NUM_BAG_SLOTS = 0
-- The game's curve: what the coloured copies' alpha would be is up to the
-- game; here it hands back a marker so the test sees it was used.
_G.C_CurveUtil = {CreateCurve = function() return {SetType = function() end, AddPoint = function() end} end}
_G.UnitHealthPercent = function() return "hp-curve" end
_G.UnitPowerPercent = function() return "mp-curve" end

-- Items: id -> {name, minLevel, classID, subclassID, spellID, description}.
local ITEMS = {}
local bag = {}
local function Item(id, name, minLevel, classID, subclassID, desc)
    ITEMS[id] = {name = name, minLevel = minLevel, classID = classID, subclassID = subclassID, spellID = id + 100000, desc = desc}
    bag[#bag + 1] = id
end
_G.C_Container = {
    GetContainerNumSlots = function() return #bag end,
    GetContainerItemInfo = function(_, slot) local id = bag[slot]; return id and {itemID = id, stackCount = 5, iconFileID = 1000 + slot} end,
}
local loaded = {}
_G.C_Item = {
    GetItemInfoInstant = function(id) local i = ITEMS[id]; return id, nil, nil, nil, 9, i.classID, i.subclassID end,
    GetItemInfo = function(id) local i = ITEMS[id]; if i.unloaded and not loaded[id] then return nil end; return i.name, nil, nil, nil, i.minLevel end,
    GetItemSpell = function(id) local i = ITEMS[id]; return "Use", i.spellID end,
    GetItemCount = function() return 7 end,
    RequestLoadItemDataByID = function(id) loaded.asked = id end,
}
_G.C_Spell = {GetSpellDescription = function(spellID)
    for _, i in pairs(ITEMS) do if i.spellID == spellID then return i.desc end end
end, RequestLoadSpellData = function() end}

local E = {modules = {}, settings = {enabled = true}}
_G.EraUIDB = E.settings
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return EraUIDB[key] end
function E:SetSetting(key, value) EraUIDB[key] = value end
local said
function E:Status(text) said = text end
assert(loadfile("Modules/FoodDrink.lua"))("EraUI", E)
local M = E.modules.FoodDrink

-- Reading the text -------------------------------------------------------
local function Shown(info)
    local out = {}
    for _, p in ipairs(info.parts) do out[#out + 1] = p[1] .. "=" .. p[2] end
    return table.concat(out, " | ")
end
local function Fades(info) return info.fades and table.concat(info.fades, "+") or "never" end

local r = M.Read("Restores 61 health over 18 sec. Must remain seated while eating.")
Equal(Shown(r) .. " " .. r.tab .. " " .. Fades(r), "61 HP (3/s)=hp food hp", "plain food")
r = M.Read("Restores 1344 mana over 30 sec. Must remain seated while drinking.")
Equal(Shown(r) .. " " .. r.tab .. " " .. Fades(r), "1344 MP (45/s)=mp drink mp", "plain drink")
r = M.Read("Restores 2148 health and 4410 mana over 30 sec. Must remain seated while eating.")
Equal(Shown(r) .. " " .. r.tab .. " " .. Fades(r), "2148 HP (72/s)=hp | 4410 MP (147/s)=mp food hp+mp", "food and drink in one")
r = M.Read("Restores 875 to 1125 health over 30 sec. Must remain seated while eating.")
Equal(Shown(r), "875-1125 HP=hp", "a range")
r = M.Read("Restores 874 health over 27 sec. Must remain seated while eating. If you spend at least 10 seconds eating you will become well fed and gain 12 Stamina and Spirit for 15 min.")
Equal(Shown(r) .. " " .. Fades(r), "874 HP (32/s)=hp | +12 Sta/Spi=bf never", "buff food: the buff shown, never greys")
r = M.Read("Restores 48% of your health over 24 sec. If you spend at least 10 seconds eating you will become well fed and gain Stamina and Spirit appropriate for your level for 15 min.")
Equal(Shown(r), "48% HP (2%/s)=hp | +Sta/Spi=bf", "percent food, buff with no amount")
Equal(r.score, 480, "percent food is worth its share of your health")
r = M.Read("Restores 1673 health over 30 sec. Must remain seated while eating. If you spend at least 10 seconds eating you will become well fed and gain 1% critical strike and 5% experience for 15 min.")
Equal(Shown(r), "1673 HP (56/s)=hp | +1% Crit=bf | +5% XP=bf", "two buffs, each its own")
r = M.Read("Instantly restores 100 energy.")
Equal(Shown(r) .. " " .. r.tab .. " " .. Fades(r), "100 Energy=en drink never", "energy drink")
r = M.Read("Increases your Stamina by 10 for 15 min.")
Equal(Shown(r), "", "text with no restore and no well fed shows nothing")

-- The bag scan -------------------------------------------------------------
Item(1, "Tough Jerky", 5, 0, 5, "Restores 61 health over 18 sec.")
Item(2, "Conjured Sourdough", 35, 0, 5, "Restores 874 health over 27 sec.")
Item(3, "Morning Glory Dew", 45, 0, 5, "Restores 1992 mana over 30 sec.")
Item(4, "Thistle Tea", 1, 0, 8, "Instantly restores 100 energy.")
Item(5, "Healing Potion", 1, 0, 1, "Restores 455 to 585 health.")
Item(6, "Linen Cloth", 1, 7, 5, "")
Item(7, "Mystery Meat", 1, 0, 5, "Restores 300 health over 21 sec.")
ITEMS[7].unloaded = true
local list = M:Scan()
local names = {}
for _, e in ipairs(list) do names[#names + 1] = (e.name or "?") .. (e.loading and "(loading)" or "") end
Equal(table.concat(names, ", "), "Conjured Sourdough, Thistle Tea, Tough Jerky, ?(loading)",
    "food only, too-high level left out, potions and cloth left out, strongest first, loading last")
Equal(loaded.asked, 7, "an item not yet sent is asked for")

-- The window -----------------------------------------------------------------
M:Initialize()
M:Open()
Equal(_G.EraUIFoodDrink, nil, "off by default: nothing made")
EraUIDB.foodDrink = true
M:Refresh()
combat = true
M:Open()
Equal(_G.EraUIFoodDrink == nil and said or "", "Food & Drink: you can't eat or drink in a fight.", "never opens in a fight")
combat = false
loaded[7] = true
M:Open()
local f = _G.EraUIFoodDrink
Equal(f and f.shown, true, "opens out of a fight")
local line1, line2 = _G.EraUIFoodDrinkLine1, _G.EraUIFoodDrinkLine2
Equal(line1.attrs.type .. " " .. line1.attrs.item, "item item:2", "the best line eats the strongest food")
Equal(line1.layers[1].kind .. " " .. line1.layers[1].alpha, "hp hp-curve", "a food line's coloured copy fades with health, set by the game")
local thistle
for i = 1, 5 do local l = _G["EraUIFoodDrinkLine" .. i]; if l.attrs.item == "item:4" then thistle = l end end
Equal(thistle and tostring(thistle.layers[1].kind) .. " " .. thistle.layers[1].alpha, "false 1", "energy never greys")
f.tabs.drink.scripts.OnClick()
Equal(line1.attrs.item .. " " .. tostring(line2.shown), "item:4 false", "Drink tab: only the drink")
f.tabs.all.scripts.OnClick()
f.search.text = "jerk"
f.search.scripts.OnTextChanged(f.search)
Equal(line1.attrs.item .. " " .. tostring(line2.shown), "item:1 false", "search filters by name")
f.search.text = ""
f.search.scripts.OnTextChanged(f.search)
Equal(line2.shown, true, "search cleared: all back")

-- Clicking a line with Press once closes the list; Hold keeps it.
EraUIDB.foodDrinkOpen = "toggle"
line1.scripts.PostClick(line1)
Equal(f.shown, false, "Press once: eating closes the list")
local key = _G.EraUIFoodDrinkKey
key.scripts.OnClick(key, "LeftButton", true)
Equal(f.shown, true, "Press once: a press opens")
key.scripts.OnClick(key, "LeftButton", false)
Equal(f.shown, true, "Press once: letting go keeps it open")
key.scripts.OnClick(key, "LeftButton", true)
Equal(f.shown, false, "Press once: the next press closes")
EraUIDB.foodDrinkOpen = "hold"
key.scripts.OnClick(key, "LeftButton", true)
Equal(f.shown, true, "Hold: the key down opens")
line1.scripts.PostClick(line1)
Equal(f.shown, true, "Hold: eating keeps it open")
key.scripts.OnClick(key, "LeftButton", false)
Equal(f.shown, false, "Hold: letting go closes")

-- The macro button: one open or close per press however the click comes.
local toggle = _G.EraUIFoodDrinkToggle
toggle.scripts.OnClick(toggle)
toggle.scripts.OnClick(toggle)
Equal(f.shown, true, "the bar button's down and up count once")

-- A fight starting closes it.
for _, fr in ipairs(made) do
    if fr.events.PLAYER_REGEN_DISABLED and fr.scripts.OnEvent then fr.scripts.OnEvent(fr, "PLAYER_REGEN_DISABLED") end
end
Equal(f.shown, false, "a fight starting closes the list")

-- Reading potions, bandages and healthstones.
r = M.Read("Heals 640 damage over 8 sec.")
Equal(Shown(r), "640 HP (80/s)=hp", "a bandage")
r = M.Read("Instantly restores 1200 life.")
Equal(Shown(r) .. " " .. tostring(r.instant), "1200 HP=hp true", "a healthstone")

-- Potions Tab: off, potions are left out; on, they get a tab of their own.
Item(8, "Healing Potion 2", 1, 0, 1, "Restores 455 to 585 health.")
Item(9, "Heavy Linen Bandage", 1, 0, 7, "Heals 114 damage over 8 sec.")
Item(10, "Major Healthstone", 1, 0, 8, "Instantly restores 1200 life.")
local function Tabs()
    local n = {}
    for _, e in ipairs(M:Scan()) do n[e.tab] = (n[e.tab] or 0) + 1 end
    return (n.food or 0) .. " food, " .. (n.drink or 0) .. " drink, " .. (n.potion or 0) .. " potion"
end
Equal(Tabs(), "3 food, 1 drink, 0 potion", "Potions Tab off: none of them")
EraUIDB.foodDrinkPotions = true
Equal(Tabs(), "3 food, 1 drink, 4 potion", "Potions Tab on: both potions, the bandage and the healthstone")
for _, e in ipairs(M:Scan()) do
    if e.tab == "potion" then Equal(e.fades, nil, e.name .. " never greys") end
end
EraUIDB.foodDrink = true
M:Refresh()
M:Open()
Equal(f.tabs.potion.shown, true, "the Potions tab shows")
f.tabs.potion.scripts.OnClick()
Equal(line1.attrs.item, "item:10", "Potions tab: strongest first (the healthstone)")
M:Close()
EraUIDB.foodDrinkPotions = false
M:Open()
Equal(f.tabs.potion.shown, false, "Potions Tab off again: its tab hides and the list goes back to All")
M:Close()

-- Running Low: a line once as food drops under the number, again only after
-- it's back up; drink only with a mana bar.
local lines = {}
function E:Print(text) lines[#lines + 1] = text end
EraUIDB.foodDrinkLow = 40
M:CheckLow()
Equal(table.concat(lines, " / "), "Food & Drink: only 21 food left. / Food & Drink: you're out of drink.", "under 40: food and drink each said")
M:CheckLow()
Equal(#lines, 2, "said once, not again on the next bag change")
EraUIDB.foodDrinkLow = 10
M:CheckLow()
EraUIDB.foodDrinkLow = 40
M:CheckLow()
Equal(#lines, 3, "back over, then under again: said again (food; drink 0 stayed under 10)")
_G.UnitPowerMax = function() return 0 end
lines = {}
EraUIDB.foodDrinkLow = 10
M:CheckLow()
EraUIDB.foodDrinkLow = 40
M:CheckLow()
Equal(table.concat(lines, " / "), "Food & Drink: only 21 food left.", "no mana bar: food only")
EraUIDB.foodDrinkLow = 0

-- Off: it stays shut.
EraUIDB.foodDrink = false
M:Refresh()
M:Open()
Equal(f.shown, false, "off: never opens")

print("Food & Drink checks passed: " .. checks .. " assertions.")
