local _, EraUI = ...

-- Dispel Squares (/era > Group & Invites > Dispel squares): a small square
-- for each person in your group (you too, and pets if ticked) that lights up
-- in the debuff's colour when they have something you can remove: blue
-- magic, purple curse, green poison, brown disease, with the debuff's icon in
-- the middle. A click casts your cleanse on them: left click your first
-- cleanse, right click your second (a priest's Dispel Magic and Abolish or
-- Cure Disease, a druid's Remove Curse and Abolish or Cure Poison, a shaman's
-- Cure Poison and Cure Disease; a paladin's Cleanse or Purify and a mage's
-- Remove Lesser Curse on both). Tanks first, then healers, then damage.
-- A square dims while they're out of range of your cleanse.
--
-- Forever hides other players' auras from addons in a fight, so nothing here
-- ever reads a debuff. Each square holds an aura container of the game's
-- (Blizzard_AuraContainer, wow-ui-source forever 70938) with one slot,
-- "HARMFUL|RAID": the debuffs you can remove. The game fills that slot, picks
-- the colour (its own dispel colours, the PreserveAsset style) and the icon,
-- in a fight too; the addon only hands it the square's unit.
--
-- The squares are the game's secure group header (SecureGroupHeaderTemplate,
-- SecureActionButtonTemplate buttons), so people joining or leaving in a
-- fight still get the right square, and a click casts a spell on a fixed
-- unit, which the game allows in a fight. All forty buttons are made out of
-- a fight (startingIndex, below), each with its container, so a fight never
-- has to make one. Anything that moves, sizes or sets up the squares waits
-- for the fight to end. No key is written on any of the game's frames (the
-- squares' own parts live in this file's tables), the game's tooltip is
-- never used, and there are no key bindings.
local Module = {}
EraUI:RegisterModule("DispelSquares", Module)

local MAX = 40
local FILTER = "HARMFUL|RAID" -- the game's own: harmful auras you can remove
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local SOLID = "Interface\\Buttons\\WHITE8X8"
local SIZE_MIN, SIZE_MAX, SIZE_DEFAULT = 14, 40, 22 -- Square Size, in pixels
local ROW_MIN, ROW_MAX, ROW_DEFAULT = 1, 20, 10      -- Squares per Row
local GAP = 3
local FAR = .35 -- a square's alpha while they're out of range
-- The first-time spot: the squares' top left corner this far from the
-- screen's centre, under your character and over the action bars.
local HOME_X, HOME_Y = -110, -150
local BRONZE = {.541, .427, .169}
-- Each class's cleanses, left click then right click: the first spell of a
-- list that you know (every rank's ID listed; Forever's, from
-- Modules/TrainingData.lua). Cast by name, the game picks your best rank.
local CURES = {
    PRIEST = {{527, 988}, {552, 528}},      -- Dispel Magic; Abolish Disease, else Cure Disease
    DRUID = {{2782}, {2893, 8946}},         -- Remove Curse; Abolish Poison, else Cure Poison
    PALADIN = {{4987, 1152}},               -- Cleanse, else Purify
    SHAMAN = {{526}, {2870}},               -- Cure Poison; Cure Disease
    MAGE = {{475}},                         -- Remove Lesser Curse
}
Module.CURES = CURES

local holder, events, box, hint, label, handle
local headers = {}  -- "group" and "pets": the game's secure group headers
local tiles = {}    -- every square made, in order
local parts = {}    -- a square's own pieces, by the square (never keys on it)
local spells = {}   -- this character's cleanses: {left = name, right = name, range = id}
local waiting = false -- something to set up once the fight ends
local dragging, queued = false, false
local tick = 0

local function Public(v) return not (issecretvalue and issecretvalue(v)) end
local function Number(v) return Public(v) and type(v) == "number" end
local function Word(v) return Public(v) and type(v) == "string" and v ~= "" end
local function Ran(ok, ...) if ok then return ... end end
local function Call(fn, ...)
    if type(fn) == "function" then return Ran(pcall(fn, ...)) end
end
local function Fighting() return InCombatLockdown() and true or false end
local function Enabled()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("dispelSquares") == true
end
local function Setting(key, low, high, default)
    local v = tonumber(EraUI:GetSetting(key))
    if not v or v ~= v or v == math.huge or v == -math.huge then v = default end
    return math.floor(math.max(low, math.min(high, v)) + .5)
end
local function Size() return Setting("dispelSquaresSize", SIZE_MIN, SIZE_MAX, SIZE_DEFAULT) end
local function PerRow() return Setting("dispelSquaresPerRow", ROW_MIN, ROW_MAX, ROW_DEFAULT) end
-- Grow (Squirt, 24 Dec 2026): which way new squares go as people join. Each
-- way: the header's point and step, where a new row or column starts, the
-- corner of the holder the squares hang from (your first square's), and
-- where the pets' squares go beside them.
local GROWS = {
    right = {point = "LEFT", x = GAP, y = 0, column = "TOP", corner = "TOPLEFT", pets = {"TOPLEFT", "BOTTOMLEFT", 0, -GAP * 2}},
    left = {point = "RIGHT", x = -GAP, y = 0, column = "TOP", corner = "TOPRIGHT", pets = {"TOPRIGHT", "BOTTOMRIGHT", 0, -GAP * 2}},
    down = {point = "TOP", x = 0, y = -GAP, column = "LEFT", corner = "TOPLEFT", pets = {"TOPLEFT", "TOPRIGHT", GAP * 2, 0}},
    up = {point = "BOTTOM", x = 0, y = GAP, column = "LEFT", corner = "BOTTOMLEFT", pets = {"BOTTOMLEFT", "BOTTOMRIGHT", GAP * 2, 0}},
}
local function Grow()
    local way = EraUI:GetSetting("dispelSquaresGrow")
    return GROWS[way] and way or "right", GROWS[way] or GROWS.right
end

-- Spells -------------------------------------------------------------------

local function Knows(id)
    if Call(IsPlayerSpell, id) == true then return true end
    return Call(IsSpellKnown, id) == true
end
local function SpellName(id)
    local name = C_Spell and Call(C_Spell.GetSpellName, id)
    if Word(name) then return name end
    name = Call(GetSpellInfo, id)
    if Word(name) then return name end
end
-- The first spell of a list you know: its name and ID.
local function First(list)
    for _, id in ipairs(list or {}) do
        if Knows(id) then
            local name = SpellName(id)
            if name then return name, id end
        end
    end
end
-- Your cleanses now. A class that can cleanse gets its squares at any level
-- (a click casts nothing until the spell is learned, as Squirt asked on 22
-- Dec 2026); one that never can (a warrior) gets none.
local function ReadSpells()
    local _, class = Call(UnitClass, "player")
    local cures = Word(class) and CURES[class] or nil
    local left, leftID = First(cures and cures[1])
    local right, rightID = First(cures and cures[2])
    if not left then left, leftID, right, rightID = right, rightID, nil, nil end
    spells = {left = left, right = right or left, range = leftID or rightID}
    return cures ~= nil
end
Module.ReadSpells = function() ReadSpells(); return spells end

-- A square --------------------------------------------------------------------

local function ClassRGB(unit)
    local _, class = Call(UnitClass, unit)
    if not Word(class) then return .3, .3, .34 end
    if class == "PALADIN" then return .96, .55, .73 end
    local colour = (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[class]) or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class])
    if colour and Number(colour.r) and Number(colour.g) and Number(colour.b) then return colour.r, colour.g, colour.b end
    return .3, .3, .34
end

-- How near they are: full while in range of your cleanse (or when the game
-- can't say), dim while out of it, offline or dead.
local function Range(tile)
    local p = parts[tile]
    local unit = p and p.unit
    if not unit then return end
    local alpha = 1
    if Call(UnitIsConnected, unit) == false or Call(UnitIsDeadOrGhost, unit) == true then
        alpha = FAR
    elseif spells.range and C_Spell and C_Spell.IsSpellInRange then
        local near = Call(C_Spell.IsSpellInRange, spells.range, unit)
        if Public(near) and near == false then alpha = FAR end
    end
    if p.alpha ~= alpha then
        p.alpha = alpha
        tile:SetAlpha(alpha)
    end
end

-- The square's unit, from the header (in a fight too): its container watches
-- them, its strip takes their class colour.
local function SetUnit(tile, unit)
    local p = parts[tile]
    if not p then return end
    if not Word(unit) then unit = nil end
    p.unit = unit
    if p.container then
        if unit then pcall(p.container.SetUnit, p.container, unit) end
        if p.on ~= (unit ~= nil) then
            p.on = unit ~= nil
            pcall(p.container.SetEnabled, p.container, p.on)
        end
    end
    if unit then
        p.strip:SetColorTexture(ClassRGB(unit))
        Range(tile)
    end
end

-- The look inside the game's aura button: a fill the game colours by the
-- debuff's type (its own colours), the debuff's icon in the middle. Run by
-- the game as the slot's button is made (only while this file adds it).
local adding
local function SlotLook(tile)
    return function(button)
        if adding ~= tile then return end
        local p = parts[tile]
        button:SetAllPoints(tile)
        button:EnableMouse(false)
        local fill = button:CreateTexture(nil, "ARTWORK")
        fill:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
        fill:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
        fill:SetTexture(SOLID)
        local style = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle and Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset or 3
        button:AddDispelTypeTexture(fill, {style = style})
        local icon = button:CreateTexture(nil, "OVERLAY")
        icon:SetTexCoord(.1, .9, .1, .9)
        button:SetIcon(icon)
        p.icon = icon
    end
end
-- The debuff icon fills the square inside a thin band of the debuff's colour
-- (Squirt, 29 Dec 2026: at a little over half the square it looked lost in
-- it): 3 pixels in at the default 22, a little more on big squares.
local function FitIcon(tile)
    local p = parts[tile]
    if not (p and p.icon) then return end
    -- In a battleground the game locks the aura button's icon: leave it as it is.
    if p.icon.IsForbidden and p.icon:IsForbidden() then return end
    local inset = math.max(3, math.floor(Size() * .12 + .5))
    p.icon:ClearAllPoints()
    p.icon:SetPoint("TOPLEFT", tile, "TOPLEFT", inset, -inset)
    p.icon:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", -inset, inset)
end

-- An empty square: a mid grey that reads on any ground, with a black edge
-- (Squirt, 22 Dec 2026: the first dark one was "pretty hard to see"). The
-- handle: light grey in Dark Mode, gold in Classic.
local EMPTY, EDGE = {.27, .27, .3, .9}, {0, 0, 0}
local function Look()
    if EraUI:GetSetting("darkMode") then return EMPTY, EDGE, {.82, .83, .86} end
    return EMPTY, EDGE, {.93, .75, .32}
end
local function PaintTile(tile)
    local p = parts[tile]
    if not p then return end
    local fill, edge = Look()
    p.back:SetColorTexture(fill[1], fill[2], fill[3], fill[4])
    p.edge:SetColorTexture(edge[1], edge[2], edge[3], 1)
end

-- EraUI's own hover box (never the game's tooltip): a heading, the lines
-- under it, a dark fill and a thin edge, sized to its words. A secret
-- heading (a hidden name) goes to the text as it is, its width guessed.
local function Width(text, fallback)
    local w = text:GetStringWidth()
    return Number(w) and w or fallback
end
local function Tip(anchor, point, relative, x, y, title, r, g, b, body)
    if not label or EraUI:GetSetting("dispelSquaresTips") == false then return end
    if Word(title) or not Public(title) then pcall(label.title.SetText, label.title, title) else return end
    label.title:SetTextColor(r, g, b)
    label.body:SetText(body)
    local w = math.max(Width(label.title, 120), Width(label.body, 120))
    local lines = select(2, body:gsub("\n", "")) + 1
    label:ClearAllPoints()
    label:SetPoint(point, anchor, relative, x, y)
    label:SetSize(math.floor(w + 18), 26 + lines * 13)
    label:Show()
end
local function ShowName(tile)
    local p = parts[tile]
    if not (p and p.unit) then return end
    local lines
    if spells.left then
        lines = spells.right ~= spells.left and ("Left-click: " .. spells.left .. "\nRight-click: " .. spells.right) or ("Click: " .. spells.left)
        lines = lines .. "\nShift-click: target"
    else
        lines = "Click: target\nNo cleanse learned yet"
    end
    local r, g, b = ClassRGB(p.unit)
    Tip(tile, "BOTTOM", "TOP", 0, 4, Call(UnitName, p.unit), r, g, b, lines)
end

-- A new square, out of a fight: its look, clicks, container and listeners,
-- once. In a fight it waits (all forty are made before one, so it shouldn't).
local function Dress(tile)
    if not tile or parts[tile] then return end
    if Fighting() then waiting = true; return end
    local p = {}
    parts[tile] = p
    tiles[#tiles + 1] = tile
    tile:RegisterForClicks("AnyDown", "AnyUp")
    p.back = tile:CreateTexture(nil, "BACKGROUND")
    p.back:SetAllPoints(tile)
    p.edge = tile:CreateTexture(nil, "BACKGROUND", nil, -1)
    p.edge:SetPoint("TOPLEFT", tile, "TOPLEFT", -1, 1)
    p.edge:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", 1, -1)
    p.strip = tile:CreateTexture(nil, "BORDER")
    p.strip:SetPoint("BOTTOMLEFT", tile, "BOTTOMLEFT", 0, 0)
    p.strip:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", 0, 0)
    p.strip:SetHeight(2)
    p.strip:SetColorTexture(.3, .3, .34)
    PaintTile(tile)
    local made, container = pcall(CreateFrame, "AuraContainer", nil, tile, "CustomAuraContainerTemplate")
    if made and container then
        container:SetAllPoints(tile)
        container:EnableMouse(false)
        container:SetFrameLevel(tile:GetFrameLevel() + 2)
        adding = tile
        local ok = pcall(container.AddAuraSlot, container, "d", FILTER, {initializeFrame = SlotLook(tile)})
        adding = nil
        if ok then
            pcall(container.SetEnabled, container, false)
            p.container = container
            FitIcon(tile)
        elseif not Module.lastError then
            Module.lastError = "AddAuraSlot failed"
        end
    elseif not Module.lastError then
        Module.lastError = "AuraContainer failed"
    end
    tile:HookScript("OnAttributeChanged", function(self, name, value)
        if name == "unit" then SetUnit(self, value) end
    end)
    -- Hover (Squirt, 22 Dec 2026): a light wash over the square, above the
    -- game's colour, and a gold edge, while the mouse is on it.
    p.over = CreateFrame("Frame", nil, tile)
    p.over:SetAllPoints(tile)
    p.over:SetFrameLevel(tile:GetFrameLevel() + 6)
    p.over:EnableMouse(false)
    p.wash = p.over:CreateTexture(nil, "OVERLAY")
    p.wash:SetAllPoints(p.over)
    p.wash:SetColorTexture(1, 1, 1, .2)
    p.over:Hide()
    tile:HookScript("OnEnter", function(self)
        local q = parts[self]
        if q then q.over:Show(); q.edge:SetColorTexture(1, .82, .3, 1) end
        ShowName(self)
    end)
    tile:HookScript("OnLeave", function(self)
        local q = parts[self]
        if q then q.over:Hide(); PaintTile(self) end
        if label then label:Hide() end
    end)
    SetUnit(tile, tile:GetAttribute("unit"))
end

-- The headers ---------------------------------------------------------------

-- Run by the game for each square it makes (restricted code): its size and
-- clicks from the header, then this file's Dress.
local CONFIG = [[
    local header = self:GetParent()
    local size = header:GetAttribute("eraSize") or 22
    self:SetWidth(size)
    self:SetHeight(size)
    header:CallMethod("EraUIDress", self:GetName())
]]

local function Each(fn)
    for _, tile in ipairs(tiles) do fn(tile) end
end

-- What a click does, on every square and on any the game makes later: your
-- cleanse, or with none learned yet, targets them; a shift-click always
-- targets them (Squirt, 22 Dec 2026).
local CLICKS = {"type1", "spell1", "type2", "spell2", "shift-type1", "shift-type2"}
local function Clicks()
    local left, right = spells.left, spells.right
    return {left and "spell" or "target", left, right and "spell" or "target", right, "target", "target"}
end
local function SetSpells(header)
    local values = Clicks()
    header:SetAttribute("_initialAttributeNames", table.concat(CLICKS, ","))
    for i, name in ipairs(CLICKS) do header:SetAttribute("_initialAttribute-" .. name, values[i]) end
end
local function TileSpells(tile)
    local values = Clicks()
    for i, name in ipairs(CLICKS) do tile:SetAttribute(name, values[i]) end
end

-- The squares' layout: the way they grow (left to right unless picked),
-- Squares per Row, then the next row down (growing down or up, the next
-- column right). Tanks, healers, damage, then anyone without a role, by name.
local function Configure(header, pets)
    local size, row = Size(), PerRow()
    local _, way = Grow()
    header:SetAttribute("eraSize", size)
    header:SetAttribute("showPlayer", true)
    header:SetAttribute("showSolo", EraUI:GetSetting("dispelSquaresSolo") ~= false)
    header:SetAttribute("showParty", true)
    header:SetAttribute("showRaid", true)
    header:SetAttribute("point", way.point)
    header:SetAttribute("xOffset", way.x)
    header:SetAttribute("yOffset", way.y)
    header:SetAttribute("columnAnchorPoint", way.column)
    header:SetAttribute("columnSpacing", GAP)
    header:SetAttribute("unitsPerColumn", row)
    header:SetAttribute("maxColumns", math.ceil(MAX / row))
    if not pets then
        header:SetAttribute("groupBy", "ASSIGNEDROLE")
        header:SetAttribute("groupingOrder", "TANK,HEALER,DAMAGER,NONE")
        header:SetAttribute("sortMethod", "NAME")
    end
    SetSpells(header)
end

local function MakeHeader(key, template)
    if headers[key] then return headers[key] end
    local name = key == "pets" and "EraUIDispelPets" or "EraUIDispelSquares"
    local header = CreateFrame("Frame", name, holder, template)
    header.EraUIDress = function(_, child) Dress(child and _G[child]) end
    header:SetAttribute("template", "SecureActionButtonTemplate")
    header:SetAttribute("templateType", "Button")
    header:SetAttribute("initialConfigFunction", CONFIG)
    headers[key] = header
    return header
end

-- Makes every button now, out of a fight: the header shows from a starting
-- place far before the first unit, so it lays out forty, then goes back.
-- (Shown when solo meanwhile: a header with nobody to show makes nothing.)
local function MakeAll(header)
    local solo = header:GetAttribute("showSolo")
    header:SetAttribute("showSolo", true)
    header:SetAttribute("startingIndex", 1 - MAX)
    header:Show()
    header:SetAttribute("startingIndex", 1)
    header:SetAttribute("showSolo", solo)
    local name = header:GetName()
    for i = 1, MAX do Dress(_G[name .. "UnitButton" .. i]) end
end

-- The saved spot is your first square's top left corner, whichever way
-- they grow: the holder hangs from that square's corner (Grow), so the
-- squares added as people join go the picked way and the first stays put.
-- The pets' squares go beside yours: under them, or growing down or up,
-- to their right.
local function Place()
    local spot = EraUI:GetSetting("dispelSquaresPosition")
    local wayName, way = Grow()
    local size = Size()
    local dx = wayName == "left" and size or 0
    local dy = wayName == "up" and -size or 0
    holder:ClearAllPoints()
    if type(spot) == "table" and Number(spot.x) and Number(spot.y) then
        holder:SetPoint(way.corner, UIParent, "TOPLEFT", spot.x + dx, spot.y + dy)
    else
        holder:SetPoint(way.corner, UIParent, "CENTER", HOME_X + dx, HOME_Y + dy)
    end
    local group, pets = headers.group, headers.pets
    if group then
        group:ClearAllPoints()
        group:SetPoint(way.corner, holder, way.corner, 0, 0)
    end
    if pets then
        pets:ClearAllPoints()
        pets:SetPoint(way.pets[1], group or holder, way.pets[2], way.pets[3], way.pets[4])
    end
    -- The handle beside your first square.
    if handle then
        handle:ClearAllPoints()
        if wayName == "left" then
            handle:SetPoint("TOPLEFT", holder, "TOPRIGHT", 3, 0)
        elseif wayName == "up" then
            handle:SetPoint("BOTTOMRIGHT", holder, "BOTTOMLEFT", -3, 0)
        else
            handle:SetPoint("TOPRIGHT", holder, "TOPLEFT", -3, 0)
        end
    end
end

local function Save()
    dragging = false
    holder:StopMovingOrSizing()
    if holder.SetUserPlaced then holder:SetUserPlaced(false) end
    local wayName = Grow()
    local size = Size()
    local left, top, height = holder:GetLeft(), holder:GetTop(), UIParent:GetHeight()
    if wayName == "left" then
        local right = holder:GetRight()
        left = Number(right) and right - size or nil
    elseif wayName == "up" then
        local bottom = holder:GetBottom()
        top = Number(bottom) and bottom + size or nil
    end
    if Number(left) and Number(top) and Number(height) then
        EraUI:SetSetting("dispelSquaresPosition", {x = math.floor(left + .5), y = math.floor(top - height + .5)})
        if EraUI.SaveSettings then EraUI:SaveSettings() end
    end
    Place()
end

-- The holder: EraUI's own frame the squares hang from. Locked, it takes no
-- mouse; unlocked, a gold box over the squares drags them.
local function Build()
    if holder then return end
    holder = CreateFrame("Frame", "EraUIDispelHolder", UIParent)
    holder:SetSize(SIZE_DEFAULT * 5, SIZE_DEFAULT)
    holder:SetFrameStrata("MEDIUM")
    holder:SetClampedToScreen(true)
    holder:SetMovable(true)
    if holder.SetDontSavePosition then holder:SetDontSavePosition(true) end
    holder:EnableMouse(false)
    holder:RegisterForDrag("LeftButton")
    holder:SetScript("OnDragStart", function(self)
        if not Module.unlocked then return end
        dragging = true
        self:StartMoving()
    end)
    holder:SetScript("OnDragStop", function() if dragging then Save() end end)
    holder:SetScript("OnMouseUp", function(_, button) if button == "RightButton" and Module.unlocked then Module:SetUnlocked(false) end end)
    box = holder:CreateTexture(nil, "OVERLAY")
    box:SetAllPoints(holder)
    box:SetColorTexture(.93, .75, .32, .25)
    box:Hide()
    hint = holder:CreateFontString(nil, "OVERLAY")
    if hint:SetFont(FONT, 10, "") == false then hint:SetFont("Fonts\\FRIZQT__.TTF", 10, "") end
    hint:SetShadowColor(0, 0, 0, 1)
    hint:SetShadowOffset(1, -1)
    hint:SetPoint("TOPLEFT", holder, "BOTTOMLEFT", 0, -4)
    hint:SetText("Drag to move. Right-click to lock.")
    hint:SetTextColor(.93, .75, .32)
    hint:Hide()
    -- The drag handle (Squirt, 22 Dec 2026): a slim bar at the squares'
    -- left. Drag it to move them, out of a fight; a right-click locks or
    -- unlocks it (dispelSquaresLocked), and locked it fades and won't drag.
    handle = CreateFrame("Frame", "EraUIDispelHandle", holder)
    handle:SetPoint("TOPRIGHT", holder, "TOPLEFT", -3, 0)
    handle:SetSize(6, SIZE_DEFAULT)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle.edge = handle:CreateTexture(nil, "BACKGROUND")
    handle.edge:SetPoint("TOPLEFT", handle, "TOPLEFT", -1, 1)
    handle.edge:SetPoint("BOTTOMRIGHT", handle, "BOTTOMRIGHT", 1, -1)
    handle.edge:SetColorTexture(0, 0, 0, 1)
    handle.bar = handle:CreateTexture(nil, "ARTWORK")
    handle.bar:SetAllPoints(handle)
    handle:SetScript("OnDragStart", function()
        if Fighting() or EraUI:GetSetting("dispelSquaresLocked") == true then return end
        dragging = true
        holder:StartMoving()
    end)
    handle:SetScript("OnDragStop", function() if dragging then Save() end end)
    handle:SetScript("OnMouseUp", function(_, button)
        if button ~= "RightButton" or Fighting() then return end
        local locked = EraUI:GetSetting("dispelSquaresLocked") ~= true
        EraUI:SetSetting("dispelSquaresLocked", locked)
        if EraUI.SaveSettings then EraUI:SaveSettings() end
        Module:Paint()
        if EraUI.Status then EraUI:Status(locked and "Dispel Squares: locked. Right-click the handle to unlock." or "Dispel Squares: unlocked. Drag the handle to move them.") end
    end)
    handle:SetScript("OnEnter", function(self)
        Tip(self, "BOTTOMLEFT", "TOPLEFT", 0, 4, "Dispel Squares", 1, .82, 0,
            EraUI:GetSetting("dispelSquaresLocked") == true and "Locked. Right-click to unlock." or "Drag to move. Right-click to lock.")
    end)
    handle:SetScript("OnLeave", function() if label then label:Hide() end end)
    label = CreateFrame("Frame", nil, UIParent)
    label:SetSize(60, 16)
    label:SetFrameStrata("TOOLTIP")
    label.edge = label:CreateTexture(nil, "BACKGROUND")
    label.edge:SetAllPoints(label)
    label.edge:SetColorTexture(.35, .35, .4, 1)
    label.back = label:CreateTexture(nil, "BACKGROUND", nil, 1)
    label.back:SetPoint("TOPLEFT", label, "TOPLEFT", 1, -1)
    label.back:SetPoint("BOTTOMRIGHT", label, "BOTTOMRIGHT", -1, 1)
    label.back:SetColorTexture(.05, .05, .06, .94)
    local function Line(size)
        local text = label:CreateFontString(nil, "OVERLAY")
        if text:SetFont(FONT, size, "") == false then text:SetFont("Fonts\\FRIZQT__.TTF", size, "") end
        text:SetShadowColor(0, 0, 0, 1)
        text:SetShadowOffset(1, -1)
        text:SetJustifyH("LEFT")
        return text
    end
    label.title = Line(13)
    label.title:SetPoint("TOPLEFT", label, "TOPLEFT", 9, -7)
    label.body = Line(11)
    label.body:SetPoint("TOPLEFT", label.title, "BOTTOMLEFT", 0, -3)
    label.body:SetTextColor(.92, .92, .94)
    label.body:SetSpacing(2)
    label:Hide()
    Place()
end

-- The holder's size: the squares' (for the unlock box), at least a row of five.
local function Fit()
    local group = headers.group
    local w, h = group and group:GetWidth(), group and group:GetHeight()
    local size = Size()
    if not (Number(w) and w >= size) then w = size * 5 + GAP * 4 end
    if not (Number(h) and h >= size) then h = size end
    holder:SetSize(w, h)
end

-- Everything that sets up the squares, out of a fight only (in one it waits).
function Module:Apply()
    if not events then return end
    if Fighting() then waiting = true; return end
    waiting = false
    local on = Enabled() and ReadSpells()
    if not on then
        for _, header in pairs(headers) do header:Hide() end
        if holder then
            if self.unlocked then self:SetUnlocked(false) end
            holder:Hide()
        end
        return
    end
    Build()
    holder:Show()
    local group = MakeHeader("group", "SecureGroupHeaderTemplate")
    Configure(group, false)
    local pets
    if EraUI:GetSetting("dispelSquaresPets") == true then
        pets = MakeHeader("pets", "SecureGroupPetHeaderTemplate")
        Configure(pets, true)
    end
    Place()
    if not self.built then
        self.built = true
        MakeAll(group)
    end
    if pets and not self.petsBuilt then
        self.petsBuilt = true
        MakeAll(pets)
    end
    group:Show()
    if pets then pets:Show() elseif headers.pets then headers.pets:Hide() end
    local size = Size()
    Each(function(tile)
        tile:SetSize(size, size)
        TileSpells(tile)
        FitIcon(tile)
        PaintTile(tile)
    end)
    -- The header lays its squares out again with their new size.
    group:SetAttribute("eraSize", size)
    handle:SetHeight(size)
    self:Paint()
    Fit()
end

-- The squares' edges, and the handle: EraUI's edge colour, faded while locked.
function Module:Paint()
    Each(PaintTile)
    if handle then
        local _, _, bright = Look()
        local locked = EraUI:GetSetting("dispelSquaresLocked") == true
        handle.bar:SetColorTexture(bright[1], bright[2], bright[3], locked and .3 or 1)
    end
end

-- Unlock (or Lock): the gold box to drag. Not in a fight, nor while it's off.
function Module:SetUnlocked(on)
    on = on and true or false
    if on and (not Enabled() or Fighting() or not holder or not holder:IsShown()) then return false end
    if not on and dragging then Save() end
    self.unlocked = on
    if holder then
        Fit()
        holder:EnableMouse(on)
        box:SetShown(on)
        hint:SetShown(on)
    end
    if self.watch then self.watch(on) end
    return true
end

function Module:ResetPosition()
    EraUI:SetSetting("dispelSquaresPosition", nil)
    if EraUI.SaveSettings then EraUI:SaveSettings() end
    if holder and not dragging and not Fighting() then Place() end
end

function Module:Refresh() self:Apply() end

-- Events ---------------------------------------------------------------------

local function OnEvent(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        if Module.unlocked then Module:SetUnlocked(false) end
        return
    end
    if event == "PLAYER_REGEN_ENABLED" then
        if waiting then Module:Apply() end
        return
    end
    -- The group changed: the header itself sorts the squares (in a fight
    -- too); only the unlock box follows their size.
    if event == "GROUP_ROSTER_UPDATE" then
        if holder and not Fighting() then Fit() end
        return
    end
    -- Spells learned or the world entered: set up again, once for a burst.
    if queued then return end
    queued = true
    local function Run() queued = false; Module:Apply() end
    if C_Timer and C_Timer.After then C_Timer.After(.2, Run) else Run() end
end

-- Range, four times a second, for the squares with someone in them.
local function OnUpdate(_, elapsed)
    tick = tick + elapsed
    if tick < .25 then return end
    tick = 0
    if not (holder and holder:IsShown()) then return end
    for _, tile in ipairs(tiles) do
        if parts[tile].unit and tile:IsVisible() then Range(tile) end
    end
end

function Module:Initialize()
    events = CreateFrame("Frame")
    events:SetScript("OnEvent", OnEvent)
    events:SetScript("OnUpdate", OnUpdate)
    for _, event in ipairs({"PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "PLAYER_REGEN_DISABLED",
        "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE"}) do
        pcall(events.RegisterEvent, events, event)
    end
    self:Apply()
end
