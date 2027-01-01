-- Dispel Squares (Modules/DispelSquares.lua) against a mock of the game.
-- Off by default: nothing made. On for a class with a cleanse: EraUI's own
-- holder, the game's secure group header (role order, rows, solo), all forty
-- buttons made out of a fight, each with one aura container of the game's
-- watching "HARMFUL|RAID" (the debuffs you can remove), coloured by the game
-- (PreserveAsset) with the debuff's icon. Clicks cast your cleanses (left,
-- right), on squares made later too. The header's unit reaches the
-- container, in a fight as well; no unit switches it off. A fight holds every
-- set-up until it ends and locks Move Squares. Range dims a square. No
-- class cleanse: no squares. No key is written on a square, no tooltip.
local checks = 0
local function equal(got, want, label)
    checks = checks + 1
    assert(got == want, label .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

local S = setmetatable({}, { __mode = "k" })
local Proto = {}
local all = {}
local function New(kind, name, parent)
    local o = {}
    S[o] = { kind = kind, name = name, parent = parent, shown = true, points = {}, scripts = {}, hooks = {}, events = {}, attrs = {},
        alpha = 1, w = 0, h = 0, level = 1 }
    all[#all + 1] = o
    return setmetatable(o, { __index = function(_, key)
        local method = Proto[key]
        if method then return method end
        if type(key) == "string" and key:match("^%u") then error("the mock has no " .. kind .. ":" .. key, 2) end
    end })
end
function Proto:SetSize(w, h) S[self].w, S[self].h = w, h end
function Proto:SetWidth(w) S[self].w = w end
function Proto:SetHeight(h) S[self].h = h end
function Proto:GetWidth() return S[self].w end
function Proto:GetHeight() return S[self].h end
function Proto:GetName() return S[self].name end
function Proto:IsShown() return S[self].shown end
function Proto:IsVisible() return S[self].shown end
function Proto:IsForbidden() return false end
function Proto:Show() S[self].shown = true; if S[self].onShow then S[self].onShow(self) end end
function Proto:Hide() S[self].shown = false end
function Proto:SetShown(v) if v then self:Show() else self:Hide() end end
function Proto:SetPoint(...) table.insert(S[self].points, { ... }) end
function Proto:ClearAllPoints() S[self].points = {} end
function Proto:SetAllPoints(to) S[self].points = { { "ALL", to } } end
function Proto:SetScript(name, fn) S[self].scripts[name] = fn end
function Proto:HookScript(name, fn) S[self].hooks[name] = S[self].hooks[name] or {}; table.insert(S[self].hooks[name], fn) end
function Proto:RegisterEvent(event) S[self].events[event] = true end
function Proto:SetFrameStrata(v) S[self].strata = v end
function Proto:SetFrameLevel(v) S[self].level = v end
function Proto:GetFrameLevel() return S[self].level end
function Proto:SetClampedToScreen() end
function Proto:SetMovable() end
function Proto:SetDontSavePosition() end
function Proto:EnableMouse(v) S[self].mouse = v and true or false end
function Proto:RegisterForDrag() end
function Proto:RegisterForClicks(...) S[self].clicks = table.concat({ ... }, ",") end
function Proto:SetAlpha(v) S[self].alpha = v end
function Proto:CreateTexture(_, layer) local t = New("Texture", nil, self); S[t].layer = layer; return t end
function Proto:CreateFontString() return New("FontString", nil, self) end
function Proto:SetColorTexture(r, g, b, a) S[self].colour = { r, g, b, a } end
function Proto:SetTexture(t) S[self].texture = t end
function Proto:SetTexCoord() end
function Proto:SetFont() return true end
function Proto:SetShadowColor() end
function Proto:SetShadowOffset() end
function Proto:SetText(t) S[self].text = t end
function Proto:SetTextColor() end
function Proto:GetStringWidth() return 40 end
function Proto:SetJustifyH() end
function Proto:SetSpacing() end
function Proto:GetAttribute(name) return S[self].attrs[name] end
-- Attributes: a square's OnAttributeChanged hooks hear each change.
function Proto:SetAttribute(name, value)
    if combat and S[self].secure then error("a secure frame's attribute set in a fight: " .. name, 2) end
    S[self].attrs[name] = value
    for _, fn in ipairs(S[self].hooks.OnAttributeChanged or {}) do fn(self, name, value) end
end
local function GameSets(frame, name, value) -- the game's own header code: allowed in a fight
    S[frame].attrs[name] = value
    for _, fn in ipairs(S[frame].hooks.OnAttributeChanged or {}) do fn(frame, name, value) end
end
-- The game's aura container and its slot's button.
function Proto:AddAuraSlot(key, filter, options)
    local button = New("AuraButton", nil, self)
    S[self].slot = { key = key, filter = filter, button = button }
    options.initializeFrame(button)
end
function Proto:SetUnit(unit) assert(type(unit) == "string", "a unit token"); S[self].unit = unit end
function Proto:SetEnabled(on) S[self].enabled = on end
function Proto:AddDispelTypeTexture(texture, options) S[self].dispel = { texture = texture, style = options.style } end
function Proto:SetIcon(texture) S[self].icon = texture end

combat = false
InCombatLockdown = function() return combat end
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
local function Flush() for _ = 1, 10 do local due = timers; timers = {}; for _, fn in ipairs(due) do fn() end end end
local game = { units = 1, made = 0 }
-- The secure group header: as it shows, it makes the buttons it needs (as
-- many as a negative startingIndex asks for) and runs the config, which ends
-- in the addon's EraUIDress; then the units go on the first ones.
local function HeaderShow(header)
    local start = S[header].attrs.startingIndex or 1
    local cap = (S[header].attrs.unitsPerColumn or 40) * (S[header].attrs.maxColumns or 1)
    local need = math.max(1, math.min(start - 1 + cap, game.units) - (start - 1))
    for i = 1, need do
        if not S[header].attrs["child" .. i] then
            local b = New("Button", S[header].name .. "UnitButton" .. i, header)
            S[b].secure = true
            _G[S[header].name .. "UnitButton" .. i] = b
            S[header].attrs["child" .. i] = b
            game.made = game.made + 1
            S[b].w, S[b].h = S[header].attrs.eraSize, S[header].attrs.eraSize
            header.EraUIDress(header, S[b].name)
        end
    end
end
local function Layout(header, units)
    for i = 1, 40 do
        local b = S[header].attrs["child" .. i]
        if b then GameSets(b, "unit", units[i]) end
    end
end
CreateFrame = function(kind, name, parent, template)
    if kind == "AuraContainer" then
        assert(template == "CustomAuraContainerTemplate", "the game's container template")
        if combat then error("a container made in a fight") end
    end
    local f = New(kind, name, parent)
    S[f].template = template
    if template == "SecureGroupHeaderTemplate" or template == "SecureGroupPetHeaderTemplate" then
        S[f].secure = true
        S[f].onShow = HeaderShow
    end
    if name then _G[name] = f end
    return f
end
UIParent = New("Frame", "UIParent")
S[UIParent].h = 768
Enum = { CustomAuraButtonDispelTypeTextureStyle = { PreserveAsset = 3 } }
RAID_CLASS_COLORS = { PRIEST = { r = 1, g = 1, b = 1 }, MAGE = { r = .25, g = .78, b = .92 } }
local tooltips = 0
GameTooltip = setmetatable({}, { __index = function() tooltips = tooltips + 1; return function() end end })
local me = { class = "PRIEST", known = { [527] = true, [528] = true } }
UnitClass = function(unit) if unit == "player" then return "x", me.class end return "Mage", "MAGE" end
IsPlayerSpell = function(id) return me.known[id] == true end
IsSpellKnown = function() return false end
local NAMES = { [527] = "Dispel Magic", [528] = "Cure Disease", [552] = "Abolish Disease", [475] = "Remove Lesser Curse" }
C_Spell = { GetSpellName = function(id) return NAMES[id] end,
    IsSpellInRange = function(id, unit) return game.far ~= unit end }
UnitName = function(unit) return "Name-" .. unit end
UnitIsConnected = function() return true end
UnitIsDeadOrGhost = function() return false end

local settings = {}
local E = { modules = {} }
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return settings[key] end
function E:SetSetting(key, value) settings[key] = value end
local real = {}
assert(loadfile("Core/Init.lua"))("EraUI", real)
for key, value in pairs(real.settingDefaults) do if key:find("^dispelSquares") then settings[key] = value end end
assert(loadfile("Modules/DispelSquares.lua"))("EraUI", E)
local M = E.modules.DispelSquares

-- Off -------------------------------------------------------------------------
equal(tostring(settings.dispelSquares) .. " " .. settings.dispelSquaresSize .. " " .. settings.dispelSquaresPerRow .. " " .. tostring(settings.dispelSquaresSolo)
    .. " " .. tostring(settings.dispelSquaresPets), "false 22 10 true false", "defaults: off, 22 px, 10 a row, solo on, pets off")
local before = #all
M:Initialize()
local driver = all[before + 1]
equal(#all, before + 1, "off: only its event frame")

-- On, a priest with Dispel Magic and Cure Disease ----------------------------------
settings.dispelSquares = true
M:Refresh()
local header = _G.EraUIDispelSquares
equal(header ~= nil and S[header].template, "SecureGroupHeaderTemplate", "the game's secure group header")
local A = S[header].attrs
equal(A.template .. " " .. A.groupBy .. " " .. A.groupingOrder .. " " .. A.point .. " " .. A.unitsPerColumn .. " " .. A.maxColumns .. " " .. tostring(A.showSolo),
    "SecureActionButtonTemplate ASSIGNEDROLE TANK,HEALER,DAMAGER,NONE LEFT 10 4 true", "secure buttons, tanks then healers then damage, rows of ten")
equal(A.startingIndex .. " " .. game.made, "1 40", "all forty buttons made out of a fight, then back to the first unit")
local b1 = _G.EraUIDispelSquaresUnitButton1
local c1
for _, f in ipairs(all) do if S[f].kind == "AuraContainer" and S[f].parent == b1 then c1 = f end end
equal(c1 ~= nil and S[c1].slot.key .. " " .. S[c1].slot.filter, "d HARMFUL|RAID", "each square: one slot, the debuffs you can remove")
local button = S[c1].slot.button
equal(S[button].dispel.style .. " " .. tostring(S[button].icon ~= nil) .. " " .. tostring(S[button].mouse), "3 true false",
    "the game colours the fill (its own dispel colours) and shows the debuff's icon; the button takes no mouse")
equal(S[b1].attrs.type1 .. " " .. S[b1].attrs.spell1 .. " " .. S[b1].attrs.type2 .. " " .. S[b1].attrs.spell2 .. " " .. S[b1].clicks,
    "spell Dispel Magic spell Cure Disease AnyDown,AnyUp", "left click Dispel Magic, right click Cure Disease")
equal(A["_initialAttribute-spell1"] .. "/" .. A["_initialAttribute-spell2"] .. " " .. A._initialAttributeNames,
    "Dispel Magic/Cure Disease type1,spell1,type2,spell2,shift-type1,shift-type2", "squares the game makes later get them too")
equal(S[b1].attrs["shift-type1"] .. " " .. S[b1].attrs["shift-type2"], "target target", "a shift-click targets them")
-- Abolish Disease learned: right click moves up to it.
me.known[552] = true
S[driver].scripts.OnEvent(driver, "SPELLS_CHANGED"); Flush()
equal(S[b1].attrs.spell2, "Abolish Disease", "Abolish Disease once known")

-- Units -----------------------------------------------------------------------
Layout(header, { "player", "party1" })
local c2
for _, f in ipairs(all) do if S[f].kind == "AuraContainer" and S[f].parent == _G.EraUIDispelSquaresUnitButton2 then c2 = f end end
equal(S[c1].unit .. " " .. tostring(S[c1].enabled) .. " " .. S[c2].unit .. " " .. tostring(S[c2].enabled), "player true party1 true", "each container watches its square's unit")
local c3
for _, f in ipairs(all) do if S[f].kind == "AuraContainer" and S[f].parent == _G.EraUIDispelSquaresUnitButton3 then c3 = f end end
equal(tostring(S[c3].enabled), "false", "a square with nobody: its container off")
-- A fight: someone joins, the header moves units, the containers follow.
combat = true
Layout(header, { "player", "party2", "party1" })
equal(S[c2].unit .. " " .. S[c3].unit .. " " .. tostring(S[c3].enabled), "party2 party1 true", "in a fight the containers follow the header")
-- Range: party1 out of range dims its square.
game.far = "party1"
S[driver].scripts.OnUpdate(driver, .3)
equal(S[_G.EraUIDispelSquaresUnitButton3].alpha .. " " .. S[_G.EraUIDispelSquaresUnitButton2].alpha, "0.35 1", "out of range: dimmed")
game.far = nil
S[driver].scripts.OnUpdate(driver, .3)
equal(S[_G.EraUIDispelSquaresUnitButton3].alpha, 1, "back in range")
-- A fight holds set-ups and locks Move Squares.
settings.dispelSquaresSize = 30
M:Refresh()
equal(S[b1].w, 22, "a size change waits for the fight's end")
equal(M:SetUnlocked(true), false, "Move Squares refused in a fight")
combat = false
S[driver].scripts.OnEvent(driver, "PLAYER_REGEN_ENABLED")
equal(S[b1].w .. " " .. A.eraSize, "30 30", "the fight over: the new size")
equal(M:SetUnlocked(true), true, "Move Squares out of a fight")
equal(tostring(S[_G.EraUIDispelHolder].mouse), "true", "unlocked: the holder takes the mouse")
S[driver].scripts.OnEvent(driver, "PLAYER_REGEN_DISABLED")
equal(tostring(M.unlocked) .. " " .. tostring(S[_G.EraUIDispelHolder].mouse), "false false", "a fight locks it")

-- Hover: a light wash and a gold edge, in a fight too; gone as the mouse leaves.
local function Over(tile) for _, f in ipairs(all) do if S[f].parent == tile and S[f].kind == "Frame" then return f end end end
local over = Over(b1)
for _, fn in ipairs(S[b1].hooks.OnEnter) do fn(b1) end
equal(tostring(S[over].shown) .. " " .. tostring(S[over].mouse), "true false", "hover: the wash shows (and takes no mouse)")
local tip
for _, f in ipairs(all) do if S[f].strata == "TOOLTIP" then tip = f end end
local tipText = {}
for _, f in ipairs(all) do if S[f].parent == tip and S[f].kind == "FontString" then tipText[#tipText + 1] = tostring(S[f].text) end end
equal(tostring(S[tip].shown) .. " | " .. table.concat(tipText, " | "), "true | Name-player | Left-click: Dispel Magic\nRight-click: Abolish Disease\nShift-click: target",
    "hover: EraUI's own box, their name, what each click does")
for _, fn in ipairs(S[b1].hooks.OnLeave) do fn(b1) end
settings.dispelSquaresTips = false
for _, fn in ipairs(S[b1].hooks.OnEnter) do fn(b1) end
equal(tostring(S[tip].shown) .. " " .. tostring(S[over].shown), "false true", "Hover Box off: no box, the square still brightens")
settings.dispelSquaresTips = true
for _, fn in ipairs(S[b1].hooks.OnLeave) do fn(b1) end
equal(S[over].shown, false, "and goes as the mouse leaves")

-- The drag handle: drags the holder out of a fight, a right-click locks it.
combat = false
local handle = _G.EraUIDispelHandle
local moved = 0
Proto.StartMoving = function() moved = moved + 1 end
Proto.StopMovingOrSizing = function() end
Proto.SetUserPlaced = function() end
Proto.GetLeft = function() return 100 end
Proto.GetTop = function() return 500 end
S[handle].scripts.OnDragStart(handle)
S[handle].scripts.OnDragStop(handle)
equal(moved .. " " .. settings.dispelSquaresPosition.x .. "," .. settings.dispelSquaresPosition.y .. " " .. S[handle].h, "1 100,-268 30",
    "dragging the handle moves the squares and keeps the spot; it's a square high")
S[handle].scripts.OnMouseUp(handle, "RightButton")
S[handle].scripts.OnDragStart(handle)
equal(tostring(settings.dispelSquaresLocked) .. " " .. moved .. " " .. S[S[handle].bar or handle.bar].colour[4], "true 1 0.3", "right-click: locked, faded, won't drag")
S[handle].scripts.OnMouseUp(handle, "RightButton")
equal(tostring(settings.dispelSquaresLocked) .. " " .. S[handle.bar].colour[4], "false 1", "right-click again: unlocked")
combat = true
S[handle].scripts.OnDragStart(handle)
equal(moved, 1, "no drag in a fight")
combat = false

-- Grow (Squirt, 24 Dec 2026): the header's way and the holder's corner
-- follow it; your first square's corner is the spot kept, whichever way.
local holderFrame = _G.EraUIDispelHolder
local function Way()
    local a = S[header].attrs
    local p = S[holderFrame].points[1] or {}
    local hp = S[handle].points[1] or {}
    return table.concat({ tostring(a.point), tostring(a.xOffset), tostring(a.yOffset), tostring(a.columnAnchorPoint),
        tostring(p[1]), tostring(p[4]), tostring(p[5]), tostring(hp[1]) }, " ")
end
equal(Way(), "LEFT 3 0 TOP TOPLEFT 100 -268 TOPRIGHT", "Right, as before: left to right from your square's top left")
settings.dispelSquaresGrow = "left"
M:Refresh()
local size = settings.dispelSquaresSize or 22
equal(Way(), "RIGHT -3 0 TOP TOPRIGHT " .. (100 + size) .. " -268 TOPLEFT", "Left: right to left, hung from your square's top right")
settings.dispelSquaresGrow = "up"
M:Refresh()
equal(Way(), "BOTTOM 0 3 LEFT BOTTOMLEFT 100 " .. (-268 - size) .. " BOTTOMRIGHT", "Up: bottom to top, hung from your square's bottom left")
settings.dispelSquaresGrow = "down"
M:Refresh()
equal(Way(), "TOP 0 -3 LEFT TOPLEFT 100 -268 TOPRIGHT", "Down: top to bottom, new columns to the right")
-- Dragged while growing left: the spot kept is still the first square's top left.
settings.dispelSquaresGrow = "left"
M:Refresh()
Proto.GetRight = function() return 300 end
S[handle].scripts.OnDragStart(handle)
S[handle].scripts.OnDragStop(handle)
equal(settings.dispelSquaresPosition.x .. "," .. settings.dispelSquaresPosition.y, (300 - size) .. ",-268", "dragged growing left: its first square's corner kept")
settings.dispelSquaresGrow = "nonsense"
M:Refresh()
equal(S[header].attrs.point, "LEFT", "an odd value grows right")
settings.dispelSquaresGrow = nil
settings.dispelSquaresPosition = { x = 100, y = -268 }
M:Refresh()

-- Pets ------------------------------------------------------------------------
settings.dispelSquaresPets = true
M:Refresh()
local pets = _G.EraUIDispelPets
equal(pets ~= nil and S[pets].template .. " " .. tostring(S[pets].shown), "SecureGroupPetHeaderTemplate true", "Include Pets: the pets' header")
settings.dispelSquaresPets = false
M:Refresh()
equal(S[pets].shown, false, "and hidden again")

-- No cleanse ------------------------------------------------------------------
me.class, me.known = "WARRIOR", {}
M:Refresh()
equal(tostring(S[header].shown) .. " " .. tostring(S[_G.EraUIDispelHolder].shown), "false false", "no class cleanse: no squares")
me.class, me.known = "MAGE", {}
M:Refresh()
equal(tostring(S[header].shown) .. " " .. tostring(S[b1].attrs.type1) .. " " .. tostring(S[b1].attrs.spell1) .. " " .. S[b1].attrs.type2,
    "true target nil target", "a mage too low for a cleanse: the squares show, a click targets them")
me.known = { [475] = true }
S[driver].scripts.OnEvent(driver, "SPELLS_CHANGED"); Flush()
equal(S[b1].attrs.spell1 .. "/" .. S[b1].attrs.spell2, "Remove Lesser Curse/Remove Lesser Curse", "a mage: Remove Lesser Curse on both clicks")
settings.dispelSquares = false
M:Refresh()
equal(S[header].shown, false, "off: hidden")

-- Nothing written on the squares or the game's frames ------------------------------------
local keys = {}
for i = 1, 40 do
    local b = _G["EraUIDispelSquaresUnitButton" .. i]
    for k in pairs(b) do keys[#keys + 1] = tostring(k) end
end
for k in pairs(UIParent) do keys[#keys + 1] = tostring(k) end
equal(table.concat(keys, ",") .. "|" .. tooltips, "|0", "no key on any square or UIParent; no tooltip")

print("Dispel Squares checks passed: " .. checks .. " assertions.")
