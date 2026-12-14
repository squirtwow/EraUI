-- Movable Windows, Waypoints, Merchant Search, Cheapest Items and Easy Fishing
-- on a small mock of the game. Run from the addon folder.
local checks = 0
local function equal(got, want, label)
    checks = checks + 1
    -- This Lua writes whole numbers as 216.0, the game's as 216.
    if type(got) == "string" then got = got:gsub("%.0%f[%D]", "") end
    assert(got == want, label .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

-- Frames: positions are kept as the last TOPLEFT or CENTER point set.
local Proto = {}
local made = {}
local function New(kind, name, parent)
    local f = setmetatable({kind = kind, name = name, parent = parent, shown = true, scripts = {}, hooks = {}, events = {},
        points = {}, attributes = {}, wide = 384, tall = 512, level = 1, alpha = 1}, {__index = function(_, key)
        if Proto[key] then return Proto[key] end
        if type(key) == "string" and key:match("^[A-Z]") and not key:match("^Item") then return function() end end
    end})
    made[#made + 1] = f
    if name then _G[name] = f end
    return f
end
function Proto:Fire(script, ...)
    if self.scripts[script] then self.scripts[script](self, ...) end
    for _, fn in ipairs(self.hooks[script] or {}) do fn(self, ...) end
end
function Proto:Show() if not self.shown then self.shown = true; self:Fire("OnShow") end end
function Proto:Hide() if self.shown then self.shown = false; self:Fire("OnHide") end end
function Proto:SetShown(on) if on then self:Show() else self:Hide() end end
function Proto:IsShown() return self.shown end
function Proto:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Proto:SetScript(script, fn) self.scripts[script] = fn end
function Proto:HookScript(script, fn) self.hooks[script] = self.hooks[script] or {}; table.insert(self.hooks[script], fn) end
function Proto:RegisterEvent(event) self.events[event] = true end
function Proto:UnregisterAllEvents() self.events = {} end
function Proto:ClearAllPoints() self.points = {} end
function Proto:SetPoint(...) self.points[#self.points + 1] = {...} end
function Proto:GetWidth() return self.wide end
function Proto:GetHeight() return self.tall end
function Proto:SetSize(w, h) self.wide, self.tall = w, h end
function Proto:SetWidth(w) self.wide = w end
function Proto:GetEffectiveScale() return 1 end
function Proto:GetFrameLevel() return self.level end
function Proto:SetFrameLevel(level) self.level = level end
function Proto:IsProtected() return self.protected == true end
function Proto:GetLeft() local p = self.points[1]; return p and p[4] end
function Proto:GetTop() local p = self.points[1]; return p and 1080 + p[5] end
function Proto:GetCenter() return self.wide / 2, self.tall / 2 end
function Proto:CreateTexture() return New("Texture", nil, self) end
function Proto:CreateFontString() return New("FontString", nil, self) end
function Proto:SetText(text) self.text = text; if self.kind == "EditBox" then self:Fire("OnTextChanged") end end
function Proto:GetText() return self.text or "" end
function Proto:SetRotation(turn) self.turn = turn end
function Proto:SetAttribute(key, value) assert(not (InCombatLockdown()), "attribute in a fight"); self.attributes[key] = value end

local combat, alt, mouseDown = false, false, true
local cursorX, cursorY = 0, 0
UIParent = New("Frame", "UIParent")
UIParent.wide, UIParent.tall = 1920, 1080
CreateFrame = function(kind, name, parent) return New(kind, name, parent) end
InCombatLockdown = function() return combat end
IsAltKeyDown = function() return alt end
IsMouseButtonDown = function() return mouseDown end
GetCursorPosition = function() return cursorX, cursorY end
hooksecurefunc = function(owner, name, fn)
    if type(owner) == "string" then owner, name, fn = _G, owner, name end
    local old = owner[name]
    rawset(owner, name, function(...) old(...); fn(...) end)
end
local timers = {}
C_Timer = {After = function(_, fn) timers[#timers + 1] = fn end}
local function Timers() local run = timers; timers = {}; for _, fn in ipairs(run) do fn() end end
local function Fire(event, ...)
    for _, frame in ipairs(made) do if frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame, event, ...) end end
end

local settings, said = {enabled = true}, {}
EraUIDB, EraUIClassicCharDB = {}, {}
local E = {modules = {}}
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return settings[key] end
function E:Print(text) said[#said + 1] = text end
local function Load(name) assert(loadfile("Modules/" .. name .. ".lua"))("EraUI", E); return E.modules[name] end

-- Movable Windows ---------------------------------------------------------------
do
    local window = New("Frame", "MerchantFrame")
    window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
    local bag = New("Frame", "ContainerFrame1")
    bag.GetBagID = function(self) return self.bag end
    bag.bag = 0
    local M = Load("MovableWindows")
    local before = #made
    M:Initialize()
    equal(#made, before, "off: nothing made")
    settings.movableWindows = true
    M:Refresh()
    local strip
    for _, frame in ipairs(made) do if frame.parent == window and frame.scripts.OnDragStart then strip = frame end end
    equal(strip ~= nil, true, "the merchant window has a strip")
    cursorX, cursorY = 100, 900
    strip.scripts.OnDragStart(strip)
    cursorX, cursorY = 300, 850
    strip.scripts.OnUpdate(strip)
    equal(window:GetLeft() .. "," .. window:GetTop(), "216,914", "it follows the mouse")
    strip.scripts.OnDragStop(strip)
    equal(EraUIDB.windowPositions.MerchantFrame.x .. "," .. EraUIDB.windowPositions.MerchantFrame.y, "216,-166", "its spot is kept")
    equal(strip.scripts.OnUpdate, nil, "nothing ticks after")
    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
    equal(window:GetLeft(), 216, "the game placing it again puts it straight back")
    window.protected, combat = true, true
    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
    equal(window:GetLeft(), 16, "a guarded window is left alone in a fight")
    combat = false
    Fire("PLAYER_REGEN_ENABLED")
    equal(window:GetLeft(), 216, "and goes back as it ends")
    -- A bag's spot goes by the bag its window holds.
    EraUIDB.windowPositions.bag0 = {x = 500, y = -300}
    bag:ClearAllPoints()
    bag:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, 0)
    equal(bag:GetLeft(), 500, "the backpack opens where it was put")
    bag.bag = 2
    bag:ClearAllPoints()
    bag:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 9, 0)
    equal(bag:GetLeft(), 9, "another bag in the same window doesn't")
    -- Never lost off the screen.
    EraUIDB.windowPositions.MerchantFrame = {x = 9000, y = 500}
    window:Fire("OnShow")
    equal(window:GetLeft() .. "," .. window:GetTop(), "1840,1080", "kept on the screen")
    strip.scripts.OnMouseUp(strip, "RightButton")
    equal(EraUIDB.windowPositions.MerchantFrame, nil, "right-click forgets it")
    settings.movableWindows = false
    M:Refresh()
    equal(strip.shown, false, "off: the strip goes")
end

-- Waypoints ---------------------------------------------------------------------
do
    local here = {map = 1446, x = .5, y = .5}
    local names = {[1446] = "Tanaris", [1413] = "The Barrens", [1452] = "Winterspring"}
    CreateVector2D = function(x, y) return {x = x, y = y} end
    C_Map = {
        GetBestMapForUnit = function() return here.map end,
        GetPlayerMapPosition = function() return here end,
        GetMapInfo = function(id) return names[id] and {name = names[id], mapType = 3} end,
        -- 1000 yards across; each map its own place on one continent.
        GetWorldPosFromMapPos = function(map, spot) if names[map] then return 1, {x = map * 10000 - spot.y * 1000, y = -spot.x * 1000} end end,
        GetMapPosFromWorldPos = function() end,
    }
    GetPlayerFacing = function() return 0 end
    SlashCmdList = {}
    local W = Load("Waypoints")
    W:Initialize()
    equal(SlashCmdList.ERAUIWAY, nil, "off: no command")
    settings.wayCommand = true
    W:Initialize(); Timers()
    equal(SLASH_ERAUIWAY1 .. " " .. tostring(SLASH_ERAUIWAY2), "/eraway /way", "both commands")
    local function Read(text)
        local map, x, y, note = W.Parse(text)
        if not map then return x end
        return ("%d %.3f %.3f [%s]"):format(map, x, y, note)
    end
    equal(Read("45.2 60.1 Boars here"), "1446 0.452 0.601 [Boars here]", "where you are")
    equal(Read("45.2, 60.1"), "1446 0.452 0.601 []", "with a comma")
    equal(Read("#1413 45 60 10 boars"), "1413 0.450 0.600 [10 boars]", "by map number")
    equal(Read("The Barrens 45 60"), "1413 0.450 0.600 []", "by name")
    equal(Read("barrens 45 60 x"), "1413 0.450 0.600 [x]", "without The")
    equal(Read("winter 1 2"), "1452 0.010 0.020 []", "by the start of a name")
    equal(Read("Nowhere 45 60"), "I don't know a zone called Nowhere.", "an unknown zone says so")
    equal(Read("45 600"), "/way 45 60 Note, /way Tanaris 45 60, or /way clear.", "past the map's edge")
    SlashCmdList.ERAUIWAY("50 40 North")
    local arrow = EraUIWaypointArrow
    equal(arrow.shown and arrow.far.text .. " / " .. arrow.note.text, "100 yards / North", "the arrow and how far")
    equal(math.abs(arrow.art.turn) < .001, true, "straight ahead points up")
    SlashCmdList.ERAUIWAY("40 50 West")
    equal(math.abs(arrow.art.turn - math.pi / 2) < .001, true, "west of you, facing north, points left")
    here.x = .405
    arrow.scripts.OnUpdate(arrow, 1)
    equal(#EraUIClassicCharDB.waypoints .. " " .. arrow.note.text, "1 North", "reaching one clears it and turns to the next")
    SlashCmdList.ERAUIWAY("clear")
    equal(#EraUIClassicCharDB.waypoints .. tostring(arrow.shown), "0false", "clear takes all and the arrow")
    SLASH_OTHER1, SlashCmdList.OTHER = "/way", function() end
    equal(W.Taken(), true, "another addon's /way is seen")
end

-- Merchant Search ---------------------------------------------------------------
do
    local stock = {{name = "Heavy Leather", price = 50, stackCount = 5, numAvailable = -1, isUsable = true},
        {name = "Longbow", price = 900, stackCount = 1, numAvailable = -1, isUsable = true},
        {name = "Token Helm", price = 0, stackCount = 1, numAvailable = -1, isUsable = true, hasExtendedCost = true}}
    for i = 4, 12 do stock[i] = {name = "Bread " .. i, price = 5, stackCount = 1, numAvailable = -1, isUsable = true} end
    C_MerchantFrame = {GetItemInfo = function(i) return stock[i] end}
    GetMerchantNumItems = function() return #stock end
    GetMerchantItemLink = function(i) return "item" .. i end
    GetMoney = function() return 100 end
    IsModifiedClick = function() return false end
    GetCoinTextureString = function(copper) return copper .. "c" end
    C_Item = {GetItemInfoInstant = function(link) if link == "item2" then return 2, "Weapon", "Bows", "INVTYPE_RANGED" end; return 1, "Goods", "Other", "" end}
    INVTYPE_RANGED = "Ranged"
    local bought = {}
    BuyMerchantItem = function(i) bought[#bought + 1] = i end
    MerchantFrame.selectedTab = 1
    MerchantFrame.shown = true
    MerchantFrame_Update = function() end
    local S = Load("MerchantSearch")
    settings.merchantSearch = true
    S:Refresh()
    local box = EraUIMerchantSearch
    equal(box.shown, true, "the box shows at a vendor")
    local function Names(text) local out = {}; for _, item in ipairs(S.Find(text)) do out[#out + 1] = item.name end; return table.concat(out, ",") end
    equal(Names("leather"), "Heavy Leather", "by name")
    equal(Names("ranged bow"), "Longbow", "by kind, every word")
    equal(#S.Find("bread"), 9, "from every page")
    equal(#S.Find("  "), 0, "nothing typed, nothing found")
    box:SetText("heavy")
    local row
    for _, frame in ipairs(made) do if frame.item and frame.item.name == "Heavy Leather" then row = frame end end
    row.scripts.OnClick(row, "LeftButton")
    equal(#bought, 0, "a left click buys nothing")
    row.scripts.OnClick(row, "RightButton")
    equal(bought[1], 1, "a right-click buys")
    box:SetText("long")
    equal(row.item.name, "Longbow", "the list follows what's typed")
    row.scripts.OnClick(row, "RightButton")
    equal(#bought .. said[#said], "1Not enough money for Longbow.", "never past your money")
    box:SetText("token")
    row.scripts.OnClick(row, "RightButton")
    equal(#bought, 1, "what costs more than money is left to the vendor's window")
    MerchantFrame.selectedTab = 2
    MerchantFrame_Update()
    equal(box.shown, false, "no box on buyback")
end

-- Cheapest Items ----------------------------------------------------------------
do
    local items = {[1] = {class = 0, price = 10}, [2] = {class = 0, price = 1}, [3] = {class = 12, price = 1}, [4] = {class = 2, sub = 20, price = 1},
        [5] = {class = 4, price = 3}, [6] = {class = 4, price = 2}, [2901] = {class = 2, price = 1}, [7] = {class = 4, price = 500}}
    local slots = {{itemID = 1, quality = 1, stackCount = 1}, {itemID = 2, quality = 0, stackCount = 20}, {itemID = 3, quality = 1, stackCount = 1},
        {itemID = 4, quality = 1, stackCount = 1}, {itemID = 5, quality = 2, stackCount = 1}, {itemID = 6, quality = 3, stackCount = 1},
        {itemID = 2901, quality = 1, stackCount = 1}, {itemID = 7, quality = 2, stackCount = 1}}
    local free = 10
    C_Container = {
        GetContainerNumSlots = function(bag) return bag == 0 and #slots or 0 end,
        GetContainerNumFreeSlots = function(bag) return bag == 0 and free or 0, 0 end,
        GetContainerItemInfo = function(bag, slot) return bag == 0 and slots[slot] or nil end,
        GetContainerItemQuestInfo = function() return {isQuestItem = false} end,
    }
    C_Item = {GetItemInfoInstant = function(id) return id, "", "", "", 0, items[id].class, items[id].sub or 0 end,
        GetItemInfo = function(id) return "", "", 0, 0, 0, "", "", 1, "", 0, items[id].price end}
    local buttons, changed = {}, nil
    for i = 1, #slots do buttons[i] = New("Button") end
    E.modules.BagItemLevels = {EachButton = function(fn) for i, button in ipairs(buttons) do fn(button, 0, i) end end,
        Watch = function(fn) changed = fn end}
    local C = Load("CheapestItems")
    local ranks = C.Cheapest()
    equal(("%s %s %s"):format(tostring(ranks["0:5"]), tostring(ranks["0:1"]), tostring(ranks["0:2"])), "1 2 3", "by the whole stack's worth")
    equal(tostring(ranks["0:3"]) .. tostring(ranks["0:4"]) .. tostring(ranks["0:6"]) .. tostring(ranks["0:7"]), "nilnilnilnil",
        "never a quest item, fishing pole, rare item or tool")
    local function Marked()
        local out = {}
        for i, button in ipairs(buttons) do
            for _, frame in ipairs(made) do if frame.parent == button and frame.rank and frame.shown then out[#out + 1] = i .. "=" .. frame.rank.text end end
        end
        return table.concat(out, " ")
    end
    settings.cheapestItems = true
    C:Refresh()
    equal(Marked(), "", "nothing marked with room to spare")
    alt = true
    Fire("MODIFIER_STATE_CHANGED"); Timers()
    equal(Marked(), "1=2 2=3 5=1", "marked while Alt is held")
    alt = false
    Fire("MODIFIER_STATE_CHANGED"); Timers()
    equal(Marked(), "", "and gone with it")
    free = 4
    changed(); Timers()
    equal(Marked(), "1=2 2=3 5=1", "marked by itself with four slots left")
    settings.cheapestItems = false
    C:Refresh()
    equal(Marked(), "", "off: no marks")
end

-- Easy Fishing ------------------------------------------------------------------
do
    local pole, mouseover, mounted = true, false, false
    GetInventoryItemID = function() return 6256 end
    C_Item = {GetItemInfoInstant = function(id) return id, "", "", "", 0, 2, pole and 20 or 7 end}
    C_Spell = {GetSpellName = function() return "Fishing" end}
    UnitExists = function() return mouseover end
    IsMounted = function() return mounted end
    RegisterStateDriver = function(frame, _, text) frame.driver = text end
    UnregisterStateDriver = function(frame) frame.driver = nil end
    WorldFrame = New("Frame", "WorldFrame")
    local F = Load("EasyFishing")
    F:Initialize()
    equal(EraUIEasyFishing, nil, "off: no button")
    settings.easyFishing = true
    F:Refresh()
    local button = EraUIEasyFishing
    equal(button.attributes.type .. " " .. button.attributes.spell .. " " .. button.driver, "spell Fishing [combat] hide; show", "the game's own cast, hidden in a fight")
    local function Place() return button.points[1][1] end
    cursorX, cursorY = 700, 400
    WorldFrame:Fire("OnMouseDown", "LeftButton")
    equal(Place(), "TOPRIGHT", "a left click does nothing")
    WorldFrame:Fire("OnMouseDown", "RightButton")
    equal(Place() .. button.points[1][4], "CENTER700", "a right-click puts it under the pointer")
    Timers()
    equal(Place(), "TOPRIGHT", "and it goes again if no second click comes")
    for _, case in ipairs({"pole", "mouseover", "mounted", "combat"}) do
        pole, mouseover, mounted, combat = case ~= "pole", case == "mouseover", case == "mounted", case == "combat"
        WorldFrame:Fire("OnMouseDown", "RightButton")
        equal(Place(), "TOPRIGHT", "never: " .. case)
    end
    pole, mouseover, mounted, combat = true, false, false, false
    settings.easyFishing = false
    F:Refresh()
    equal(button.shown, false, "off: the button goes")
end

print(("Batch one: %d assertions passed."):format(checks))
