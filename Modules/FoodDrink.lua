local _, E = ...

-- Food & Drink (/era > Action Bars > Food & Drink, Squirt's design, 26 Dec
-- 2026): a pop-up list of the food and drink in your bags that your level
-- can use, strongest first, each line with what it gives ("2584 HP (86/s)",
-- "57 MP (6/s)", "+10 Sta"). Click a line to eat or drink it.
--
-- Opening: a key set in Key Bindings > AddOns > EraUI (EraUIFoodDrinkKey,
-- held or pressed once), or the "EraUI Food" macro EraUI makes for an action
-- bar (it clicks EraUIFoodDrinkToggle). The game won't let an addon set a key.
--
-- Each line is a SecureActionButtonTemplate item button; its item is written
-- only out of combat. You can't eat or drink in a fight, so the list never
-- opens in one and closes as one starts (PLAYER_REGEN_DISABLED, before the
-- game locks things).
--
-- Greying: Forever keeps your health and mana secret, even out of a fight,
-- so they're never read, compared or added up here. Each line is a grey copy
-- with a coloured copy on top for each of health and mana; the game sets the
-- coloured copy's alpha from UnitHealthPercent / UnitPowerPercent through a
-- curve that is 1 below full and 0 at full (the way the pet health reminder
-- fades, Modules/ClassReminders.lua). A food-and-drink line has both copies,
-- so it stays coloured while either is below full. A line with a buff, or
-- energy, has no curve and never greys.
--
-- Effects come from the item's own use-spell text (C_Item.GetItemSpell,
-- C_Spell.GetSpellDescription), so Forever's own numbers show. An item or
-- spell the game hasn't sent yet shows "(loading)" and fills in when it
-- arrives. The game's tooltip is never used.
local M = {}
E:RegisterModule("FoodDrink", M)
local unpack = unpack or table.unpack

local C = {
    MAX = 14, W = 300, ICON = 30, PILLS = 3,
    SOLID = "Interface\\Buttons\\WHITE8X8",
    FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",
    GEAR = "Interface\\Icons\\INV_Misc_Gear_01",
    MACRO = "EraUI Food", MACRO_ICON = "INV_Misc_Food_14",
    GREY = {.55, .55, .55}, GOLD = {1, .82, 0}, WHITE = {1, 1, 1}, GREEN = {.12, 1, 0},
    MANA = (Enum and Enum.PowerType and Enum.PowerType.Mana) or 0,
    STYLES = {"blizz", "neutral", "modern"}, OPENS = {"hold", "toggle"}, WHERE = {"cursor", "middle"},
}
-- Stat words in a Well Fed line, longest first so "attack power" wins over
-- "power"; each with the short name shown.
C.STATS = {
    {"critical strike", "Crit"}, {"attack power", "AP"}, {"spell damage", "SP"}, {"spell power", "SP"},
    {"healing", "Heal"}, {"experience", "XP"}, {"mana every 5", "MP5"}, {"mana per 5", "MP5"},
    {"health every 5", "HP5"}, {"health per 5", "HP5"}, {"stamina", "Sta"}, {"strength", "Str"},
    {"agility", "Agi"}, {"intellect", "Int"}, {"spirit", "Spi"}, {"armor", "Armor"}, {"dodge", "Dodge"},
    {"haste", "Haste"}, {"hit", "Hit"},
}

local S = {rows = {}, list = {}, tab = "all", search = "", open = false, held = false, lastToggle = 0}

local function Enabled() return E:GetSetting("enabled") and E:GetSetting("foodDrink") and true or false end
local function Pick(key, choices)
    local v = E:GetSetting(key)
    for _, id in ipairs(choices) do if id == v then return v end end
    return choices[1]
end
local function Style() return Pick("foodDrinkStyle", C.STYLES) end
local function Opens() return Pick("foodDrinkOpen", C.OPENS) end
local function Public(v) return not (issecretvalue and issecretvalue(v)) end
local function Status(text) if E.Status then E:Status(text) end end

-- Reading an item's text ---------------------------------------------------

-- The Well Fed part of a description: each number with the stat words after
-- it ("+1% Crit", "+10 Sta/Spi"), or the stat words alone ("+Sta/Spi") when
-- the amount isn't given.
local function Buffs(text)
    local out = {}
    local function Words(chunk)
        local found, seen = {}, {}
        local spots = {}
        for _, s in ipairs(C.STATS) do
            local at = chunk:find(s[1], 1, true)
            if at and not seen[s[2]] then seen[s[2]] = true; spots[#spots + 1] = {at, s[2]} end
        end
        table.sort(spots, function(a, b) return a[1] < b[1] end)
        for _, s in ipairs(spots) do found[#found + 1] = s[2] end
        return table.concat(found, "/")
    end
    -- Times ("10 seconds", "15 min") are left out, so they never take a stat.
    local numbers = {}
    for at, n, pct in text:gmatch("()(%d+)(%%?)") do
        local after = text:sub(at + #n + #pct, at + #n + #pct + 8)
        if not (after:match("^%s*sec") or after:match("^%s*min") or after:match("^%s*hour")) then
            numbers[#numbers + 1] = {at = at, n = n, pct = pct}
        end
    end
    for i, num in ipairs(numbers) do
        local stop = numbers[i + 1] and numbers[i + 1].at - 1 or #text
        local words = Words(text:sub(num.at, stop))
        -- A time ("for 15 min") or a wait ("10 seconds") has no stat word.
        if words ~= "" then out[#out + 1] = "+" .. num.n .. num.pct .. " " .. words end
    end
    if #out == 0 then
        local words = Words(text)
        if words ~= "" then out[1] = "+" .. words end
    end
    return out
end

-- One kind ("health" or "mana") from the restore part: a range, a percent or
-- a flat amount, with the per second worked out from the time it takes.
local function Restore(text, kind, short, sec)
    local lo, hi = text:match("(%d+) to (%d+) " .. kind)
    if lo then return lo .. "-" .. hi .. " " .. short, (tonumber(lo) + tonumber(hi)) / 2 end
    local pct = text:match("(%d+)%% of your [%a ]-" .. kind) or text:match("(%d+)%% " .. kind)
    if pct then
        local per = sec and sec > 0 and (" (" .. math.floor(tonumber(pct) / sec + .5) .. "%/s)") or ""
        local max = kind == "health" and UnitHealthMax("player") or UnitPowerMax("player", C.MANA)
        local worth = Public(max) and type(max) == "number" and max * tonumber(pct) / 100 or tonumber(pct)
        return pct .. "% " .. short .. per, worth
    end
    local n = text:match("(%d+) " .. kind) or (kind == "mana" and text:match("health and (%d+) mana"))
    if n then
        local per = sec and sec > 0 and (" (" .. math.floor(tonumber(n) / sec + .5) .. "/s)") or ""
        return n .. " " .. short .. per, tonumber(n)
    end
end

-- What an item gives, from its use-spell text: the pieces to show (each with
-- its kind: hp, mp, en or bf), which tab it's on, which bars grey it, and how
-- strong it is.
function M.Read(desc)
    local d = string.lower(desc or "")
    local a, b = d:find("if you spend", 1, true), d:find("well fed", 1, true)
    local cut = (a and b) and math.min(a, b) or a or b
    local main, extra = cut and d:sub(1, cut - 1) or d, cut and d:sub(cut) or ""
    local sec = tonumber(main:match("over (%d+) sec"))
    local info = {parts = {}, score = 0, instant = sec == nil}
    -- Health is "health" on food and potions, "life" on a healthstone and
    -- "damage" healed on a bandage.
    local hp, hpWorth = Restore(main, "health", "HP", sec)
    if not hp then hp, hpWorth = Restore(main, "life", "HP", sec) end
    if not hp then
        local healed = main:match("heals (%d+) damage")
        if healed then
            hp, hpWorth = healed .. " HP" .. (sec and sec > 0 and (" (" .. math.floor(tonumber(healed) / sec + .5) .. "/s)") or ""), tonumber(healed)
        end
    end
    local mp, mpWorth = Restore(main, "mana", "MP", sec)
    local en = main:match("(%d+) energy")
    if hp then info.parts[#info.parts + 1] = {hp, "hp"}; info.score = info.score + hpWorth; info.hp = true end
    if mp then info.parts[#info.parts + 1] = {mp, "mp"}; info.score = info.score + mpWorth; info.mp = true end
    if en then info.parts[#info.parts + 1] = {en .. " Energy", "en"}; info.score = info.score + tonumber(en); info.en = true end
    for _, b in ipairs(Buffs(extra)) do info.parts[#info.parts + 1] = {b, "bf"}; info.buff = true end
    info.tab = ((info.mp or info.en) and not info.hp) and "drink" or "food"
    if not (info.buff or info.en) then
        info.fades = (info.hp and info.mp) and {"hp", "mp"} or info.hp and {"hp"} or info.mp and {"mp"} or nil
    end
    return info
end

-- Bags ---------------------------------------------------------------------

-- Food and drink (Consumable, Food & Drink) always; with Potions ticked,
-- potions and bandages too. Any other consumable is a maybe: it counts if its
-- text restores energy (a drink), or, with Potions ticked, health or mana at
-- once (a healthstone, a mana gem).
local function Want(id, classID, subclassID)
    if classID ~= 0 then return false end
    if subclassID == 5 then return true end
    if (subclassID == 1 or subclassID == 7) and E:GetSetting("foodDrinkPotions") == true then return "potion" end
    return nil
end

function M:Scan()
    local seen, list = {}, {}
    local level = UnitLevel("player") or 1
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
            local slotInfo = C_Container.GetContainerItemInfo(bag, slot)
            local id = slotInfo and slotInfo.itemID
            if id and not seen[id] then
                seen[id] = true
                local _, _, _, _, icon, classID, subclassID = C_Item.GetItemInfoInstant(id)
                local want = Want(id, classID, subclassID)
                if want ~= false then
                    local name, _, _, _, minLevel = C_Item.GetItemInfo(id)
                    local _, spellID = C_Item.GetItemSpell(id)
                    local desc = spellID and C_Spell.GetSpellDescription(spellID)
                    local loading = not name or not spellID or not desc or desc == ""
                    if loading then
                        if C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
                        if spellID and C_Spell.RequestLoadSpellData then C_Spell.RequestLoadSpellData(spellID) end
                    end
                    local info = M.Read(not loading and desc or "")
                    if want == nil and not loading and not info.en and info.instant and (info.hp or info.mp)
                        and E:GetSetting("foodDrinkPotions") == true then
                        want = "potion"
                    end
                    if want == "potion" then info.tab, info.fades = "potion", nil end
                    if (want or info.en) and (loading or not minLevel or minLevel <= level) then
                        if loading and want == true then info.tab = "food" end
                        if want or not loading then
                            info.id, info.name, info.icon, info.loading = id, name, slotInfo.iconFileID or icon, loading
                            info.count = C_Item.GetItemCount and C_Item.GetItemCount(id) or slotInfo.stackCount or 1
                            list[#list + 1] = info
                        end
                    end
                end
            end
        end
    end
    table.sort(list, function(a, b)
        if a.loading ~= b.loading then return not a.loading end
        if a.score ~= b.score then return a.score > b.score end
        return (a.name or "") < (b.name or "")
    end)
    S.list = list
    return list
end

-- Looks ---------------------------------------------------------------------

local function Back(frame, bg, edge)
    frame:SetBackdrop({bgFile = C.SOLID, edgeFile = C.SOLID, edgeSize = 1})
    frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1)
    frame:SetBackdropBorderColor(edge[1], edge[2], edge[3], edge[4] or 1)
end

local function Text(parent, size)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    fs:SetFont(C.FONT, size, "")
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

-- One copy of a line's face: icon, name, effect text and pills. The grey
-- copy sits on the line, the coloured ones on frames above it.
local function Copy(parent)
    local c = {}
    c.icon = parent:CreateTexture(nil, "ARTWORK")
    c.icon:SetSize(C.ICON, C.ICON)
    c.icon:SetPoint("LEFT", 5, 0)
    c.icon:SetTexCoord(.07, .93, .07, .93)
    c.name = Text(parent, 13)
    c.name:SetPoint("TOPLEFT", c.icon, "TOPRIGHT", 8, 1)
    c.name:SetPoint("RIGHT", -26, 0)
    c.eff = Text(parent, 11)
    c.eff:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -3)
    c.eff:SetPoint("RIGHT", -26, 0)
    c.pills = {}
    for i = 1, C.PILLS do
        local p = CreateFrame("Frame", nil, parent, "BackdropTemplate")
        p:SetHeight(15)
        p.text = Text(p, 10)
        p.text:SetPoint("CENTER")
        c.pills[i] = p
    end
    return c
end

local function Row(i)
    local row = CreateFrame("Button", "EraUIFoodDrinkLine" .. i, S.frame, "SecureActionButtonTemplate,BackdropTemplate")
    row:SetSize(C.W - 12, 38)
    row:RegisterForClicks("AnyUp")
    row.base = Copy(row)
    row.base.icon:SetDesaturated(true)
    row.layers = {}
    for k = 1, 2 do
        local layer = CreateFrame("Frame", nil, row)
        layer:SetAllPoints()
        layer:SetFrameLevel(row:GetFrameLevel() + k)
        layer.copy = Copy(layer)
        row.layers[k] = layer
    end
    row.tag = CreateFrame("Frame", nil, row, "BackdropTemplate")
    row.tag:SetSize(20, 20)
    row.tag:SetFrameLevel(row:GetFrameLevel() + 3)
    row.tag.text = Text(row.tag, 11)
    row.tag.text:SetPoint("CENTER")
    row:SetScript("OnEnter", function(self) if self.hover then self.hover(self, true) end end)
    row:SetScript("OnLeave", function(self) if self.hover then self.hover(self, false) end end)
    row:SetScript("PostClick", function()
        if Opens() ~= "hold" then C_Timer.After(0, function() M:Close() end) end
    end)
    S.rows[i] = row
    return row
end

-- The colours of each style. bf is a buff, mp mana, en energy.
local LOOK = {
    blizz = {bg = {.086, .071, .055, .95}, edge = {.35, .29, .19}, line = {.06, .05, .04, 1}, lineEdge = {.18, .16, .13},
        best = {.23, .18, .07, 1}, bestEdge = {.79, .64, .29}, name = C.GOLD, eff = C.WHITE, bf = C.GREEN,
        tab = {.11, .1, .075, 1}, tabEdge = {.29, .25, .19}, tabOn = {.11, .1, .075, 1}, tabOnEdge = {.79, .64, .29},
        tabText = {.87, .87, .87}, tabOnText = C.GOLD, gap = 3, height = 38, head = true},
    neutral = {bg = {.055, .08, .105, .85}, edge = {.33, .38, .44}, line = {0, 0, 0, 0}, lineEdge = {.17, .21, .25, 1},
        best = {.29, .23, .08, .8}, bestEdge = {.88, .69, .25}, name = C.GOLD, eff = C.WHITE, bf = C.GREEN,
        tab = {.04, .06, .08, 1}, tabEdge = {.23, .27, .32}, tabOn = {.83, .63, .09, 1}, tabOnEdge = {1, .82, .35},
        tabText = {.87, .87, .87}, tabOnText = {0, 0, 0}, gap = 0, height = 38, tags = "left"},
    modern = {bg = {0, 0, 0, 0}, edge = {0, 0, 0, 0}, line = {.1, .14, .19, .92}, lineEdge = {1, 1, 1, .12},
        best = {.1, .14, .19, .92}, bestEdge = {.49, .78, 1}, name = {.97, .98, .99}, eff = {.8, .84, .88}, bf = {1, .84, .48},
        mp = {.88, .95, 1}, tab = {.12, .16, .2, .8}, tabEdge = {1, 1, 1, .12}, tabOn = {.49, .78, 1, 1}, tabOnEdge = {.66, .86, 1},
        tabText = {.9, .91, .92}, tabOnText = {.02, .13, .23}, gap = 5, height = 44, tags = "right", pills = true},
}

local function Hex(c)
    return string.format("|cff%02x%02x%02x", math.floor(c[1] * 255 + .5), math.floor(c[2] * 255 + .5), math.floor(c[3] * 255 + .5))
end

-- Writes an entry onto one copy: coloured or grey.
local function Face(copy, entry, look, grey)
    local g = C.GREY
    copy.icon:SetTexture(entry.icon or 134400)
    copy.name:SetText((entry.name or "") .. (entry.loading and ((entry.name and " " or "") .. "(loading)") or ""))
    copy.name:SetTextColor(unpack(grey and g or look.name))
    for _, p in ipairs(copy.pills) do p:Hide() end
    copy.eff:SetText("")
    if entry.loading then return end
    if look.pills then
        local x = 0
        for i, part in ipairs(entry.parts) do
            local p = copy.pills[i]
            if not p then break end
            local colour = grey and g or (part[2] == "bf" or part[2] == "en") and look.bf or part[2] == "mp" and look.mp or look.eff
            p.text:SetText(part[1])
            p.text:SetTextColor(unpack(colour))
            p:SetWidth(p.text:GetStringWidth() + 12)
            p:ClearAllPoints()
            p:SetPoint("TOPLEFT", copy.name, "BOTTOMLEFT", x, -3)
            x = x + p:GetWidth() + 4
            local tint = grey and {0, 0, 0, 0} or {colour[1], colour[2], colour[3], (part[2] == "hp") and .06 or .14}
            Back(p, tint, grey and {1, 1, 1, .13} or {colour[1], colour[2], colour[3], .45})
            p:Show()
        end
    else
        local bits = {}
        for _, part in ipairs(entry.parts) do
            local colour = (part[2] == "bf" or part[2] == "en") and look.bf or look.eff
            bits[#bits + 1] = grey and part[1] or (Hex(colour) .. part[1] .. "|r")
        end
        copy.eff:SetText(table.concat(bits, " · "))
        copy.eff:SetTextColor(unpack(grey and g or look.eff))
    end
end

-- The coloured copies' alpha, from the game's own curve (see the top). With
-- no curve to hand, the lines just stay coloured.
local function Curve()
    if S.curve ~= nil then return S.curve or nil end
    S.curve = false
    if not (C_CurveUtil and C_CurveUtil.CreateCurve and UnitHealthPercent and UnitPowerPercent) then return nil end
    pcall(function()
        local c = C_CurveUtil.CreateCurve()
        if Enum and Enum.LuaCurveType then c:SetType(Enum.LuaCurveType.Linear) end
        c:AddPoint(0, 1); c:AddPoint(.999, 1); c:AddPoint(1, 0)
        S.curve = c
    end)
    return S.curve or nil
end

function M:Fade()
    if not S.open then return end
    local curve = Curve()
    for _, row in ipairs(S.rows) do
        for _, layer in ipairs(row.layers) do
            if layer.kind and curve then
                local ok = pcall(function()
                    if layer.kind == "hp" then layer:SetAlpha(UnitHealthPercent("player", false, curve))
                    else layer:SetAlpha(UnitPowerPercent("player", C.MANA, false, curve)) end
                end)
                if not ok then layer:SetAlpha(1) end
            elseif layer:IsShown() then
                layer:SetAlpha(1)
            end
        end
    end
end

-- The window -----------------------------------------------------------------

local function Tab(id)
    local b = CreateFrame("Button", nil, S.frame, "BackdropTemplate")
    b:SetHeight(20)
    b.text = Text(b, 11)
    b.text:SetPoint("CENTER")
    b:SetScript("OnClick", function() S.tab = id; M:Fill() end)
    return b
end

local function Build()
    if S.frame then return end
    local f = CreateFrame("Frame", "EraUIFoodDrink", UIParent, "BackdropTemplate")
    S.frame = f
    f:SetSize(C.W, 200)
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:Hide()
    -- Escape, through the game's own list: it hides the named frame (out of
    -- a fight only, which is the only time the list is open).
    if type(UISpecialFrames) == "table" then table.insert(UISpecialFrames, "EraUIFoodDrink") end
    f:SetScript("OnHide", function() S.open = false; S.held = false end)

    f.title = Text(f, 13)
    f.title:SetText("Food & Drink")
    f.search = CreateFrame("EditBox", nil, f, "BackdropTemplate")
    f.search:SetHeight(18)
    f.search:SetFont(C.FONT, 11, "")
    f.search:SetTextInsets(5, 5, 0, 0)
    f.search:SetAutoFocus(false)
    f.search:SetScript("OnTextChanged", function(self) S.search = string.lower(self:GetText() or ""); M:Fill() end)
    f.search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    f.search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    f.close = CreateFrame("Button", nil, f, "BackdropTemplate")
    f.close:SetSize(18, 18)
    f.close.text = Text(f.close, 11)
    f.close.text:SetPoint("CENTER", 0, 1)
    f.close.text:SetText("x")
    f.close:SetScript("OnClick", function() M:Close() end)

    f.tabs = {all = Tab("all"), food = Tab("food"), drink = Tab("drink"), potion = Tab("potion")}
    f.cog = CreateFrame("Button", nil, f)
    f.cog:SetSize(18, 18)
    f.cog.icon = f.cog:CreateTexture(nil, "ARTWORK")
    f.cog.icon:SetAllPoints()
    f.cog.icon:SetTexture(C.GEAR)
    f.cog.icon:SetDesaturated(true)
    f.cog:SetScript("OnEnter", function(self) self.icon:SetDesaturated(false) end)
    f.cog:SetScript("OnLeave", function(self) self.icon:SetDesaturated(true) end)
    f.cog:SetScript("OnClick", function() M:Close(); M.ShowOptions() end)

    for i = 1, C.MAX do Row(i) end

    -- The pop-up: a quick fade and grow, unless Pop-up Animation is off.
    f.anim = f:CreateAnimationGroup()
    local fade = f.anim:CreateAnimation("Alpha")
    fade:SetFromAlpha(0); fade:SetToAlpha(1); fade:SetDuration(.12)
    pcall(function()
        local grow = f.anim:CreateAnimation("Scale")
        grow:SetScaleFrom(.94, .94); grow:SetScaleTo(1, 1); grow:SetDuration(.15)
        grow:SetOrigin("CENTER", 0, 0)
    end)
end

function M.ShowOptions()
    local settings = E.modules and E.modules.Settings
    if InCombatLockdown() or not (settings and settings.ShowSettings) then return end
    settings:ShowSettings()
    local window = E.settingsFrame
    if window and window.JumpTo then window:JumpTo("foodDrink") end
end

-- Lays the window out for the style in use, then writes the lines.
function M:Fill()
    if not S.frame or InCombatLockdown() then return end
    local f, look = S.frame, LOOK[Style()]
    local potions = E:GetSetting("foodDrinkPotions") == true
    if S.tab == "potion" and not potions then S.tab = "all" end
    local list, counts = {}, {food = 0, drink = 0, potion = 0}
    for _, e in ipairs(S.list) do
        counts[e.tab] = (counts[e.tab] or 0) + 1
        if (S.tab == "all" or e.tab == S.tab) and (S.search == "" or string.lower(e.name or ""):find(S.search, 1, true)) then
            list[#list + 1] = e
        end
    end
    Back(f, look.bg, look.edge)
    local y = -6
    f.title:SetShown(look.head); f.search:SetShown(look.head); f.close:SetShown(look.head)
    if look.head then
        f.title:ClearAllPoints(); f.title:SetPoint("TOPLEFT", 9, -8)
        f.title:SetTextColor(unpack(C.GOLD))
        f.close:ClearAllPoints(); f.close:SetPoint("TOPRIGHT", -5, -5)
        Back(f.close, {.55, .1, .07, 1}, {.83, .64, .23})
        f.close.text:SetTextColor(unpack(C.GOLD))
        f.search:ClearAllPoints(); f.search:SetPoint("LEFT", f.title, "RIGHT", 10, 0); f.search:SetPoint("RIGHT", f.close, "LEFT", -6, 0)
        Back(f.search, {0, 0, 0, 1}, {.29, .25, .19})
        y = -30
    end
    local x = 6
    f.tabs.potion:SetShown(potions)
    local names = {all = "All", food = "Food", drink = "Drink", potion = "Potions"}
    for _, id in ipairs(potions and {"all", "food", "drink", "potion"} or {"all", "food", "drink"}) do
        local b, on = f.tabs[id], S.tab == id
        b.text:SetText(names[id] .. " " .. (id == "all" and #S.list or counts[id]))
        b:SetWidth(b.text:GetStringWidth() + 16)
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", x, y)
        Back(b, on and look.tabOn or look.tab, on and look.tabOnEdge or look.tabEdge)
        b.text:SetTextColor(unpack(on and look.tabOnText or look.tabText))
        x = x + b:GetWidth() + 4
    end
    f.cog:ClearAllPoints(); f.cog:SetPoint("TOPRIGHT", -8, y - 1)
    y = y - 26
    for i, row in ipairs(S.rows) do
        local e = list[i]
        if e then
            local best = i == 1 and not e.loading
            row:SetHeight(look.height)
            row:ClearAllPoints(); row:SetPoint("TOPLEFT", 6, y)
            y = y - look.height - look.gap
            Back(row, best and look.best or look.line, best and look.bestEdge or look.lineEdge)
            row.hover = function(self, on)
                if not best then self:SetBackdropBorderColor(unpack(on and look.bestEdge or look.lineEdge)) end
            end
            Face(row.base, e, look, true)
            local kinds = e.fades or {}
            for k, layer in ipairs(row.layers) do
                local use = (k == 1) or kinds[k] ~= nil
                layer.kind = kinds[k] or false
                layer:SetShown(use)
                if use then Face(layer.copy, e, look, false); layer:SetAlpha(1) end
            end
            row.tag:SetShown(look.tags ~= nil and i <= 8)
            row.tag.text:SetText(i)
            row.tag:ClearAllPoints()
            if look.tags == "left" then
                row.tag:SetPoint("RIGHT", row, "LEFT", -6, 0)
                Back(row.tag, best and {.83, .63, .09, 1} or {.04, .06, .08, 1}, best and {1, .82, .35} or {.5, .42, .17})
                row.tag.text:SetTextColor(unpack(best and {0, 0, 0} or {.87, .87, .87}))
            else
                row.tag:SetPoint("RIGHT", row, "RIGHT", -6, 0)
                Back(row.tag, {0, 0, 0, 0}, {0, 0, 0, 0})
                row.tag.text:SetTextColor(.8, .84, .88)
            end
            row:SetAttribute("type", not e.loading and "item" or nil)
            row:SetAttribute("item", not e.loading and ("item:" .. e.id) or nil)
            row:Show()
        else
            row:SetAttribute("type", nil)
            row:Hide()
        end
    end
    if #list == 0 then y = y - 6 end
    f:SetHeight(-y + 4)
    self:Fade()
end

local function Place()
    local f = S.frame
    f:ClearAllPoints()
    if Pick("foodDrinkWhere", C.WHERE) == "middle" then
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
        return
    end
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    f:SetPoint("TOP", UIParent, "BOTTOMLEFT", x / scale, y / scale + 20)
end

function M:Open()
    if not Enabled() then return end
    if InCombatLockdown() then Status("Food & Drink: you can't eat or drink in a fight."); return end
    Build()
    self:Scan()
    S.open = true
    self:Fill()
    Place()
    S.frame:Show()
    if E:GetSetting("foodDrinkAnim") ~= false then S.frame.anim:Stop(); S.frame.anim:Play() end
    self:Fade()
end

function M:Close()
    if not S.frame or not S.frame:IsShown() then return end
    if InCombatLockdown() then return end
    S.frame.search:ClearFocus()
    S.frame:Hide()
end

function M:Toggle()
    if S.frame and S.frame:IsShown() then self:Close() else self:Open() end
end

-- The action bar macro: made or brought up to date, then put on your cursor
-- to drop on a bar.
function M:MakeMacro()
    if InCombatLockdown() then Status("Food & Drink: after this fight."); return end
    local body = "/click EraUIFoodDrinkToggle"
    local index = GetMacroIndexByName(C.MACRO)
    local ok = pcall(function()
        if index and index > 0 then EditMacro(index, C.MACRO, C.MACRO_ICON, body)
        else index = CreateMacro(C.MACRO, C.MACRO_ICON, body, nil) end
    end)
    if not ok or not index or index == 0 then
        Status("Food & Drink: couldn't make the macro. Your general macros may be full.")
        return
    end
    PickupMacro(index)
    Status("Food & Drink: drop the EraUI Food macro on an action bar.")
end

-- Switching on or off, and the events ----------------------------------------

function M:Refresh()
    if not S.events then return end
    local on = Enabled()
    if not on then
        if S.frame and S.frame:IsShown() and not InCombatLockdown() then S.frame:Hide() end
        S.events:UnregisterAllEvents()
        S.events:RegisterEvent("PLAYER_ENTERING_WORLD")
        return
    end
    for _, ev in ipairs({"PLAYER_REGEN_DISABLED", "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED", "SPELL_DATA_LOAD_RESULT",
        "PLAYER_LEVEL_UP"}) do
        pcall(S.events.RegisterEvent, S.events, ev)
    end
    for _, ev in ipairs({"UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER"}) do
        S.events:RegisterUnitEvent(ev, "player")
    end
    -- An option changed while the list is open: write it again.
    if S.open and not InCombatLockdown() then self:Scan(); self:Fill() end
end

-- Running Low (foodDrinkLow): a line in your chat when the food, or with a
-- mana bar the drink, you can use drops under the number picked. Said once
-- each time it drops under, again only after it's back up. Out of a fight.
function M:CheckLow()
    local limit = tonumber(E:GetSetting("foodDrinkLow")) or 0
    if limit <= 0 or InCombatLockdown() then return end
    local food, drink = 0, 0
    for _, e in ipairs(self:Scan()) do
        if e.tab == "food" then food = food + (e.count or 1)
        elseif e.tab == "drink" and not e.en then drink = drink + (e.count or 1) end
    end
    local mana = UnitPowerMax("player", C.MANA)
    local usesMana = Public(mana) and type(mana) == "number" and mana > 0
    S.lowSaid = S.lowSaid or {}
    for _, kind in ipairs(usesMana and {"food", "drink"} or {"food"}) do
        local n = kind == "food" and food or drink
        if n < limit then
            if not S.lowSaid[kind] then
                S.lowSaid[kind] = true
                local text = n == 0 and ("Food & Drink: you're out of " .. kind .. ".") or ("Food & Drink: only " .. n .. " " .. kind .. " left.")
                if E.Print then E:Print(text) else Status(text) end
            end
        else
            S.lowSaid[kind] = nil
        end
    end
end

local function OnEvent(_, event)
    if event == "PLAYER_ENTERING_WORLD" then M:Refresh(); return end
    if event == "PLAYER_REGEN_DISABLED" then
        -- Before the game locks the buttons: close now.
        if S.frame and S.frame:IsShown() then S.frame:Hide() end
        return
    end
    if event == "BAG_UPDATE_DELAYED" and not S.open then M:CheckLow(); return end
    if not S.open then return end
    if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" or event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" then
        M:Fade()
    elseif not InCombatLockdown() then
        M:Scan(); M:Fill()
    end
end

function M:Initialize()
    S.events = CreateFrame("Frame")
    S.events:SetScript("OnEvent", OnEvent)
    S.events:RegisterEvent("PLAYER_ENTERING_WORLD")
    -- The key in Key Bindings: down opens, up closes while Hold is picked;
    -- with Press once, each press opens or closes.
    local key = CreateFrame("Button", "EraUIFoodDrinkKey", UIParent)
    key:RegisterForClicks("AnyDown", "AnyUp")
    key:SetScript("OnClick", function(_, _, down)
        if Opens() == "hold" then
            if down then S.held = true; M:Open() elseif S.held then S.held = false; M:Close() end
        elseif down then
            M:Toggle()
        end
    end)
    -- The macro's button: one open or close per press, however the game
    -- sends the click.
    local toggle = CreateFrame("Button", "EraUIFoodDrinkToggle", UIParent)
    toggle:RegisterForClicks("AnyDown", "AnyUp")
    toggle:SetScript("OnClick", function()
        local now = GetTime()
        if now - S.lastToggle < .25 then return end
        S.lastToggle = now
        M:Toggle()
    end)
    self:Refresh()
end

-- /era > Action Bars > Food & Drink (Core/Settings.lua calls this with its
-- tick maker): the switch, then Style, Key, Pop-up Animation, Opens At and
-- Action Bar Button, shown while it's on.
function M:BuildRows(frame, MakeCheck)
    local Rows = E.SettingsRows
    local switch = MakeCheck(frame, "Food & Drink", "foodDrink", nil, "A pop-up list of your food and drink, strongest first.", false)
    switch.searchText = switch.searchText .. " food drink eat eating water bread meat fish list menu popup well fed buff"
    local function Choice(key, label, names, ids, summary, words, said)
        local row
        local function Index()
            local v = E:GetSavedSetting(key)
            for i, id in ipairs(ids) do if id == v then return i end end
            return 1
        end
        row = Rows.Choice(frame, key, label, names, function(index)
            if row.dependencyDisabled then row:SetChecked(); return end
            E:SetSetting(key, ids[index] or ids[1])
            row:SetChecked()
            if S.open then M:Fill() end
            Status("Food & Drink: " .. said(names[index] or names[1]))
        end)
        row.SetChecked = function() Rows.SelectChoice(row, Index()) end
        row:HookScript("OnShow", function() row:SetChecked() end)
        row.summary, row.searchText = summary, words
    end
    Choice("foodDrinkStyle", "Style", {"Blizzlike", "Neutral", "Modern"}, C.STYLES, "How the list looks.",
        "food drink style look blizzlike neutral modern", function(name) return name .. " style." end)
    Choice("foodDrinkOpen", "Key", {"Hold", "Press once"}, C.OPENS, "Hold the key to keep the list open, or press it once.",
        "food drink key hold press toggle binding", function(name) return "the key works as " .. name .. "." end)
    local anim = MakeCheck(frame, "Pop-up Animation", "foodDrinkAnim", nil, "The list fades and grows in as it opens.", false)
    anim.searchText = anim.searchText .. " food drink animation pop up popup fade"
    Choice("foodDrinkWhere", "Opens At", {"Cursor", "Middle"}, C.WHERE, "Where the list opens.",
        "food drink opens position cursor middle centre center", function(name) return "opens at the " .. string.lower(name) .. "." end)
    local potions = MakeCheck(frame, "Potions Tab", "foodDrinkPotions", nil, "Bandages, potions and healthstones on a tab of their own.", false)
    potions.searchText = potions.searchText .. " food drink potion potions bandage bandages healthstone mana gem tab"
    Choice("foodDrinkLow", "Running Low", {"Off", "Under 10", "Under 20", "Under 40"}, {0, 10, 20, 40},
        "A line in your chat when your food or drink runs low.", "food drink low running out supplies warning alert count",
        function(name) return name == "Off" and "no running low line." or ("a line when you're " .. string.lower(name) .. ".") end)
    local macro = Rows.ButtonRow(frame, "foodDrinkMacro", "Action Bar Button", "Make", function() M:MakeMacro() end)
    macro.summary = "A macro for an action bar that opens and closes the list."
    macro.searchText = "food drink action bar button macro make"
end
