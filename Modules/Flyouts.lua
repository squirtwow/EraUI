local _, ns = ...

-- Flyouts: hover an action bar button and click the small gold + on its
-- edge for a flyout of your own: up to eight slots that stack out from that
-- button (up, down, left or right, as the player picks). Drag a spell, an
-- item or a macro onto a slot to fill it (or click the slot holding one);
-- shift-drag a slot's spell out to take it back onto the cursor (the slot
-- stays, empty); hover a slot for the small x that takes it away. A button
-- with a flyout wears a small gold arrow on that edge instead of the +,
-- pointing the way it opens, and hovering the button still shows the +
-- (beside the arrow) to add more. Clicking the arrow opens or closes the flyout, in a fight too;
-- clicking a slot uses it and closes the flyout. The button itself keeps
-- casting its own action. Escape closes an open flyout out of a fight.
--
-- This one file is the same in EraUI (Modules/Flyouts.lua) and in Forever
-- Enhanced QoL (Modules/Quests/Flyouts.lua). What differs comes from each
-- addon's own file through F.host (set before F.Start), which also hands it
-- the game's events (F.EVENTS, to F.OnEvent) and switches it on and off:
--   prefix          the start of its frames' names ("EraUI", "FEQoL")
--   store()         this character's saved table (made if missing)
--   direction()     "up", "down", "left" or "right"
--   colour()        the arrow's r, g, b (0 to 1); gold without it
--   say(text)       one line in chat
--   escape(frame)   lists a named frame with the game's Escape list
--   named(k, text)  flyout k's name in Key Bindings (text nil: the plain one)
-- With both addons loaded and both switched on, only EraUI's runs (Forever
-- Enhanced QoL's rests while EraUI's actionFlyouts is on); each keeps its own
-- saved flyouts.
--
-- Saved per character, keyed by the action slot the flyout sits on, so it
-- follows the slot: store.flyouts[slot] = {key = k, entries = {entry...}}.
-- k (1 to 24) is the flyout's number: its arrow is the secure button
-- <prefix>FlyoutToggle<k>, and the first ten are in the game's Key Bindings
-- menu as "CLICK <prefix>FlyoutToggle<k>:LeftButton" (the player sets the
-- key there; the addon never sets one). An entry is {kind, id, name, icon}
-- (kind "spell" with a spell ID, "item" with an item ID, "macro" with a
-- macro's name) or {} for an empty slot; name and icon are kept to show it
-- while the game gives none.
--
-- The secure side follows Action Rings': one header (SecureHandlerBaseTemplate),
-- and for each flyout the arrow (SecureActionButtonTemplate, a child of the
-- action button it sits on, so it shows and hides with it), the bar of slots
-- (SecureFrameTemplate, on UIParent at the button's scale) and its slots
-- (SecureActionButtonTemplate, with type, spell, item or macro written on
-- each). F.TOGGLE, wrapped round the arrow's OnClick, shows or hides the bar
-- as the game's own secure code, so it works in a fight; F.USE, wrapped round
-- each slot's OnClick, hides it as the slot is used. Those two bodies run in
-- the game's restricted environment, which refuses a body holding the word
-- for a Lua function or any brace (comments included), so they carry none.
-- Everything that changes a secure frame or its attributes runs out of
-- combat only: a change asked for in a fight is kept (dirty) and made when
-- it ends. Nothing is ever written on, hooked on or called (but read) on the
-- game's own action buttons; the addon's frames are only put on them.
-- The + and the x are plain frames, never shown in a fight. Nothing under a
-- bar has a script the secure show or hide would run (the per-frame watch
-- below looks at the bars instead).
local F = {}
ns.Flyouts = F

F.SLOTS = 8 -- slots in one flyout
F.FLYOUTS = 24 -- flyouts in all (arrows made, by number)
F.KEYS = 10 -- the ones in Key Bindings
F.SIZE, F.GAP = 36, 4 -- a slot's size when the button gives none, and the space between slots
F.DIRECTIONS = {up = true, down = true, left = true, right = true}
-- The game's action bars, by their buttons' names (1 to 12 each).
F.BARS = {"ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton", "MultiBarLeftButton",
    "MultiBar5Button", "MultiBar6Button", "MultiBar7Button"}
-- What the host passes on: fights, the bars changing page, and what changes
-- a slot's icon, count or cooldown.
F.EVENTS = {"PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "PLAYER_ENTERING_WORLD", "ACTIONBAR_PAGE_CHANGED",
    "UPDATE_BONUS_ACTIONBAR", "UPDATE_SHAPESHIFT_FORM", "SPELLS_CHANGED", "UPDATE_MACROS", "BAG_UPDATE_DELAYED",
    "SPELL_UPDATE_COOLDOWN", "BAG_UPDATE_COOLDOWN"}
local PAGES = {PLAYER_ENTERING_WORLD = true, ACTIONBAR_PAGE_CHANGED = true, UPDATE_BONUS_ACTIONBAR = true, UPDATE_SHAPESHIFT_FORM = true}
F.GOLD = {1, .82, 0}
F.UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
F.LATER = "Flyouts: you can change them after this fight."

-- The arrow's click (self the arrow, owner the header, then the click's
-- button and down). Acts on the up click only (a key's down and up are one
-- press): shows its bar, putting any other open one away, or hides it.
-- fly-off (no flyout there now) and fly-count (its slots) are written out of
-- combat. Always false: the arrow itself casts nothing.
F.TOGGLE = [[
if down then return false end
local key = self:GetAttribute("fly-key")
local bar = key and owner:GetFrameRef("bar" .. key)
if not bar or self:GetAttribute("fly-off") then return false end
if bar:IsShown() then
    bar:Hide()
    owner:SetAttribute("fly-open", nil)
    return false
end
local open = owner:GetAttribute("fly-open")
if open and open ~= key then
    local other = owner:GetFrameRef("bar" .. open)
    if other then other:Hide() end
end
if (self:GetAttribute("fly-count") or 0) < 1 then return false end
bar:Show()
owner:SetAttribute("fly-open", key)
return false
]]

-- A slot's click: nothing while the cursor's drop is being taken (fly-drop,
-- set out of combat by its PreClick) or on an empty slot (no type: the
-- flyout stays open to fill it). Otherwise its bar goes away and the click
-- goes on to the game's own action (type and its key).
F.USE = [[
if self:GetAttribute("fly-drop") then return false end
if not self:GetAttribute("type") then return false end
local key = self:GetAttribute("fly-key")
local bar = key and owner:GetFrameRef("bar" .. key)
if bar then bar:Hide() end
if owner:GetAttribute("fly-open") == key then owner:SetAttribute("fly-open", nil) end
]]

F.toggles, F.bars, F.slots, F.dirty = {}, {}, {}, {}
F.where, F.buttons = {}, {}

---------------------------------------------------------------------------
-- Reading the game
---------------------------------------------------------------------------

local function Public(v) return not (issecretvalue and issecretvalue(v)) end
local function Num(v) return Public(v) and type(v) == "number" and v == v end
local function Str(v) return Public(v) and type(v) == "string" and v ~= "" end
local function After(ok, ...) if ok then return ... end end
-- One of the game's functions: its answers (a hidden one as the game gave
-- it), nothing at all when it's missing or fails.
local function Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    return After(pcall(fn, ...))
end
local function Field(t, key)
    if type(t) ~= "table" then return nil end
    local ok, value = pcall(function() return t[key] end)
    if ok then return value end
end
F.Public, F.Num, F.Str, F.Call = Public, Num, Str, Call

local function Fight() return InCombatLockdown() and true or false end

function F.Say(text)
    local host = F.host
    if host and host.say then pcall(host.say, text) end
end
-- "Change them after this fight", once a fight.
local function Later()
    if F.told then return end
    F.told = true
    F.Say(F.LATER)
end

function F.Direction()
    local host = F.host
    local dir = host and host.direction and Call(host.direction)
    return F.DIRECTIONS[dir] and dir or "up"
end

-- The action slot a button shows now: the game's own field on it, or its
-- action attribute. Only read.
function F.Action(button)
    if type(button) ~= "table" then return nil end
    local slot = rawget(button, "action")
    if not Num(slot) then
        local fine, value = pcall(button.GetAttribute, button, "action")
        slot = fine and value or nil
    end
    if Num(slot) and slot >= 1 and slot % 1 == 0 then return slot end
end

-- Every action button there is, and which one shows each slot now (a shown
-- one over a hidden one).
function F.Locate()
    local where, buttons = {}, {}
    for _, prefix in ipairs(F.BARS) do
        for i = 1, 12 do
            local button = _G[prefix .. i]
            if type(button) == "table" and type(button.IsVisible) == "function" then
                buttons[button] = true
                local slot = F.Action(button)
                local had = slot and where[slot]
                if slot and (not had or (not had:IsVisible() and button:IsVisible())) then where[slot] = button end
            end
        end
    end
    F.where, F.buttons = where, buttons
    return where
end

-- A button's size and scale against UIParent's, as numbers.
local function Size(button)
    local width = Call(button.GetWidth, button)
    if not Num(width) or width < 16 then return F.SIZE end
    return math.max(24, math.min(48, width))
end
local function Ratio(button)
    local own, root = Call(button.GetEffectiveScale, button), Call(UIParent.GetEffectiveScale, UIParent)
    if not (Num(own) and Num(root) and root > 0 and own > 0) then return 1 end
    return math.max(.3, math.min(3, own / root))
end

---------------------------------------------------------------------------
-- What a slot holds
---------------------------------------------------------------------------

local function SpellName(id)
    local name = C_Spell and Call(C_Spell.GetSpellName, id)
    if Str(name) then return name end
    local info = Call(GetSpellInfo, id)
    if type(info) == "table" then info = Field(info, "name") end
    return Str(info) and info or nil
end
local function SpellIcon(id)
    local icon = C_Spell and Call(C_Spell.GetSpellTexture, id)
    if Num(icon) or Str(icon) then return icon end
    icon = Call(GetSpellTexture, id)
    if Num(icon) or Str(icon) then return icon end
end
local function ItemName(id)
    local name = C_Item and Call(C_Item.GetItemNameByID, id)
    if not Str(name) then name = Call(C_Item and C_Item.GetItemInfo or GetItemInfo, id) end
    return Str(name) and name or nil
end
local function ItemIcon(id)
    local icon = C_Item and Call(C_Item.GetItemIconByID, id)
    if Num(icon) or Str(icon) then return icon end
    local _, _, _, _, instant = Call(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant, id)
    if Num(instant) or Str(instant) then return instant end
end

-- An entry's name and icon as the game gives them now, else the kept ones.
function F.Display(entry)
    local kind, id = entry.kind, entry.id
    local name, icon
    if kind == "spell" then
        name, icon = SpellName(id), SpellIcon(id)
    elseif kind == "item" then
        name, icon = ItemName(id), ItemIcon(id)
    elseif kind == "macro" then
        local found, art = Call(GetMacroInfo, id)
        if Str(found) then name = found end
        if Num(art) or Str(art) then icon = art end
    end
    return name or entry.name, icon or entry.icon or (kind and F.UNKNOWN_ICON or nil)
end

-- An entry as it may be kept: an unknown kind or a wrong id is an empty slot.
function F.ValidEntry(entry)
    if type(entry) ~= "table" then return {} end
    local kind, id = entry.kind, entry.id
    local good = (kind == "spell" or kind == "item") and type(id) == "number" and id == id and id >= 1 and id % 1 == 0 and id < 2147483648
    good = good or (kind == "macro" and type(id) == "string" and id ~= "" and #id <= 64)
    if not good then return {} end
    local out = {kind = kind, id = id}
    if type(entry.name) == "string" and entry.name ~= "" and #entry.name <= 64 then out.name = entry.name end
    local icon = entry.icon
    if (type(icon) == "number" and icon == icon and icon > 0) or (type(icon) == "string" and icon ~= "" and #icon <= 200) then
        out.icon = icon
    end
    return out
end

-- What the cursor holds (GetCursorInfo) as a new entry; nothing held: nil;
-- something a flyout can't take: nil and the line to say.
function F.FromCursor()
    local kind, a, b, c = Call(GetCursorInfo)
    if not Str(kind) then return nil end
    local entry
    if kind == "spell" then
        local id = Num(c) and c or nil
        if not id and C_SpellBook and Num(a) then
            local info = Call(C_SpellBook.GetSpellBookItemInfo, a, b)
            local spellID, actionID = Field(info, "spellID"), Field(info, "actionID")
            id = Num(spellID) and spellID or (Num(actionID) and actionID or nil)
        end
        if id then entry = {kind = "spell", id = id} end
    elseif kind == "item" then
        if Num(a) then entry = {kind = "item", id = a} end
    elseif kind == "macro" then
        local name = Num(a) and Call(GetMacroInfo, a)
        if Str(name) then entry = {kind = "macro", id = name} end
    end
    if not entry then return nil, "Flyouts: a slot takes a spell, an item or a macro." end
    local name, icon = F.Display(entry)
    entry.name = Str(name) and name or nil
    entry.icon = (Num(icon) or Str(icon)) and icon ~= F.UNKNOWN_ICON and icon or nil
    return F.ValidEntry(entry)
end

---------------------------------------------------------------------------
-- The saved flyouts
---------------------------------------------------------------------------

-- This character's flyouts, checked: slots 1 to 1000, at most eight entries
-- each, every one with a number of its own (1 to 24). One with no entries
-- goes.
function F.Validate(raw)
    if type(raw) ~= "table" then raw = {} end
    local list = type(raw.flyouts) == "table" and raw.flyouts or {}
    local order = {}
    for slot, rec in pairs(list) do
        if type(slot) == "number" and slot >= 1 and slot <= 1000 and slot % 1 == 0 and type(rec) == "table"
            and type(rec.entries) == "table" then
            order[#order + 1] = slot
        end
    end
    table.sort(order)
    local clean, used, waiting, kept = {}, {}, {}, 0
    for _, slot in ipairs(order) do
        local rec, entries = list[slot], {}
        for i = 1, F.SLOTS do
            if rec.entries[i] == nil then break end
            entries[i] = F.ValidEntry(rec.entries[i])
        end
        if #entries > 0 and kept < F.FLYOUTS then
            kept = kept + 1
            local key = rec.key
            local out = {entries = entries}
            if type(key) == "number" and key >= 1 and key <= F.FLYOUTS and key % 1 == 0 and not used[key] then
                out.key, used[key] = key, true
            else
                waiting[#waiting + 1] = out
            end
            clean[slot] = out
        end
    end
    local free = 1
    for _, out in ipairs(waiting) do
        while used[free] do free = free + 1 end
        if free > F.FLYOUTS then break end
        out.key, used[free] = free, true
    end
    for slot, out in pairs(clean) do if not out.key then clean[slot] = nil end end
    raw.version, raw.flyouts = 1, clean
    return raw
end

function F.Load()
    local host = F.host
    local raw = host and host.store and Call(host.store)
    F.store = F.Validate(type(raw) == "table" and raw or {})
    return F.store
end
function F.Store()
    if not F.store then F.Load() end
    return F.store
end
-- Flyout k: the slot it sits on and its record.
function F.Rec(k)
    for slot, rec in pairs(F.Store().flyouts) do
        if rec.key == k then return slot, rec end
    end
end
function F.FreeKey()
    local used = {}
    for _, rec in pairs(F.Store().flyouts) do used[rec.key] = true end
    for k = 1, F.FLYOUTS do if not used[k] then return k end end
end

---------------------------------------------------------------------------
-- The look: plain textures only, no art files
---------------------------------------------------------------------------

local function Fill(texture, r, g, b, a)
    texture:SetColorTexture(r, g, b, a)
    return texture
end
local function Plate(frame, layer)
    local edge = Fill(frame:CreateTexture(nil, layer or "BACKGROUND"), F.GOLD[1], F.GOLD[2], F.GOLD[3], .55)
    edge:SetAllPoints()
    local plate = Fill(frame:CreateTexture(nil, "BORDER"), .04, .04, .05, .9)
    plate:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    plate:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
    return edge, plate
end
local function Bar(frame, width, height, x, y, r, g, b)
    local bar = Fill(frame:CreateTexture(nil, "ARTWORK"), r or F.GOLD[1], g or F.GOLD[2], b or F.GOLD[3], 1)
    bar:SetSize(width, height)
    bar:SetPoint("CENTER", frame, "CENTER", x or 0, y or 0)
    return bar
end

-- The arrow on a tab: four lines from a wide base to a point, the way the
-- flyout opens.
function F.Arrow(toggle, dir)
    for j, line in ipairs(toggle.arrow) do
        local long, at = 10 - 2 * j, (j - 1) - 1.5
        line:ClearAllPoints()
        if dir == "up" or dir == "down" then
            line:SetSize(long, 1)
            line:SetPoint("CENTER", toggle, "CENTER", 0, dir == "up" and at or -at)
        else
            line:SetSize(1, long)
            line:SetPoint("CENTER", toggle, "CENTER", dir == "right" and at or -at, 0)
        end
    end
end

-- The arrow's colour (host.colour: r, g, b from 0 to 1; gold without one) on
-- its lines and its tab's edge. Colours only: fine in a fight too.
function F.ArrowColour()
    local host = F.host
    local r, g, b
    if host and host.colour then r, g, b = Call(host.colour) end
    if Num(r) and Num(g) and Num(b) then return r, g, b end
    return F.GOLD[1], F.GOLD[2], F.GOLD[3]
end
function F.Paint(toggle)
    local r, g, b = F.ArrowColour()
    for _, line in ipairs(toggle.arrow or {}) do line:SetColorTexture(r, g, b, 1) end
    if toggle.edge then toggle.edge:SetColorTexture(r, g, b, .55) end
end
function F.PaintAll()
    for _, toggle in pairs(F.toggles or {}) do F.Paint(toggle) end
end

-- The + (a plain button, one for every action button: it moves to the one
-- under the mouse). A click, or a spell dropped on it, adds a slot.
local function MakePlus()
    local plus = CreateFrame("Button", nil, UIParent)
    plus:SetSize(14, 14)
    plus:SetFrameStrata("DIALOG")
    plus:SetFrameLevel(50)
    plus:SetPoint("CENTER")
    Plate(plus)
    plus.across = Bar(plus, 8, 2)
    plus.down = Bar(plus, 2, 8)
    local hover = Fill(plus:CreateTexture(nil, "HIGHLIGHT"), 1, 1, 1, .2)
    hover:SetAllPoints()
    plus:RegisterForClicks("LeftButtonUp")
    plus:SetScript("OnClick", function() if F.hover then F.Add(F.hover) end end)
    plus:SetScript("OnReceiveDrag", function() if F.hover then F.Add(F.hover) end end)
    plus:Hide()
    F.plus = plus
end

-- The stand-in Escape hides (a tiny named frame in nothing): shown while a
-- flyout is open out of a fight; the game hiding it closes them.
local function MakeCloser()
    local name = (F.host and F.host.prefix or "") .. "FlyoutCloser"
    local closer = CreateFrame("Frame", name)
    closer:SetSize(1, 1)
    closer:SetPoint("TOPLEFT")
    closer:Hide()
    closer:SetScript("OnHide", function() if not F.quiet then F.CloseAll() end end)
    F.closer = closer
    local host = F.host
    if host and host.escape then pcall(host.escape, closer) end
end

local function MakeWatch()
    local watch = CreateFrame("Frame", nil, UIParent)
    watch:SetSize(1, 1)
    watch:SetPoint("BOTTOMLEFT")
    F.watch = watch
end

---------------------------------------------------------------------------
-- The secure frames
---------------------------------------------------------------------------

-- The game's secure handler calls, by their global names (the header's own
-- methods where a client has only those).
local function SetRef(header, label, frame)
    if type(SecureHandlerSetFrameRef) == "function" then SecureHandlerSetFrameRef(header, label, frame)
    else header:SetFrameRef(label, frame) end
end
local function Wrap(button, header, body)
    if type(SecureHandlerWrapScript) == "function" then SecureHandlerWrapScript(button, "OnClick", header, body)
    else header:WrapScript(button, "OnClick", body) end
end

-- The header, the + and the stand-in, once, out of combat.
function F.Build()
    if F.header then return true end
    if Fight() then return false end
    local header = CreateFrame("Frame", nil, UIParent, "SecureHandlerBaseTemplate")
    header:SetSize(1, 1)
    header:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
    F.header = header
    if not F.plus then MakePlus() end
    if not F.closer then MakeCloser() end
    if not F.watch then MakeWatch() end
    return true
end

-- Flyout k's arrow and bar, once, out of combat.
function F.Make(k)
    if F.toggles[k] then return F.toggles[k] end
    if not F.header or Fight() or type(k) ~= "number" or k < 1 or k > F.FLYOUTS then return nil end
    local toggle = CreateFrame("Button", F.host.prefix .. "FlyoutToggle" .. k, UIParent, "SecureActionButtonTemplate")
    toggle:SetSize(18, 10)
    toggle:SetPoint("CENTER")
    toggle:RegisterForClicks("AnyDown", "AnyUp")
    toggle:SetAttribute("useOnKeyDown", false)
    toggle:SetAttribute("fly-key", k)
    toggle:SetAttribute("fly-off", true)
    toggle:SetAttribute("fly-count", 0)
    toggle.edge = Plate(toggle)
    toggle.arrow = {}
    for j = 1, 4 do toggle.arrow[j] = Bar(toggle, 1, 1) end
    F.Paint(toggle)
    local hover = Fill(toggle:CreateTexture(nil, "HIGHLIGHT"), 1, 1, 1, .25)
    hover:SetAllPoints()
    toggle:SetScript("OnReceiveDrag", function(self)
        local button = self:GetParent()
        if F.buttons[button] then F.Add(button) end
    end)
    Wrap(toggle, F.header, F.TOGGLE)
    toggle:Hide()
    local bar = CreateFrame("Frame", nil, UIParent, "SecureFrameTemplate")
    bar:SetSize(F.SIZE, F.SIZE)
    bar:SetFrameStrata("DIALOG")
    bar:SetPoint("CENTER")
    bar:Hide()
    SetRef(F.header, "bar" .. k, bar)
    F.toggles[k], F.bars[k], F.slots[k] = toggle, bar, {}
    return toggle
end

-- Before a slot's own click (ordinary code, out of a fight only): with the
-- cursor holding something, the click is a drop (fly-drop stops the secure
-- click and the action), taken after it.
local function PreClick(slot)
    if Fight() then return end
    if Str((Call(GetCursorInfo))) then slot:SetAttribute("fly-drop", true) end
end
local function PostClick(slot)
    if not slot:GetAttribute("fly-drop") or Fight() then return end
    slot:SetAttribute("fly-drop", nil)
    F.Drop(slot.key, slot.index)
end

-- Slot i of flyout k, once, out of combat.
function F.MakeSlot(k, i)
    local list = F.slots[k]
    if not list then return nil end
    if list[i] then return list[i] end
    if Fight() then return nil end
    local slot = CreateFrame("Button", nil, F.bars[k], "SecureActionButtonTemplate")
    slot:SetSize(F.SIZE, F.SIZE)
    slot:SetPoint("CENTER")
    slot:RegisterForClicks("AnyUp")
    slot:RegisterForDrag("LeftButton")
    slot:SetAttribute("useOnKeyDown", false)
    slot:SetAttribute("fly-key", k)
    slot.key, slot.index = k, i
    slot.edge, slot.plate = Plate(slot)
    slot.icon = slot:CreateTexture(nil, "ARTWORK")
    slot.icon:SetPoint("TOPLEFT", slot, "TOPLEFT", 2, -2)
    slot.icon:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -2, 2)
    slot.icon:SetTexCoord(.07, .93, .07, .93)
    local hover = Fill(slot:CreateTexture(nil, "HIGHLIGHT"), 1, 1, 1, .18)
    hover:SetAllPoints()
    slot.cd = CreateFrame("Cooldown", nil, slot)
    slot.cd:SetAllPoints()
    if slot.cd.SetDrawEdge then slot.cd:SetDrawEdge(false) end
    slot.count = slot:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    slot.count:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -2, 2)
    local x = CreateFrame("Button", nil, slot)
    x:SetSize(12, 12)
    x:SetPoint("TOPRIGHT", slot, "TOPRIGHT", 3, 3)
    x:SetFrameLevel(slot:GetFrameLevel() + 5)
    Fill(x:CreateTexture(nil, "BACKGROUND"), .45, .06, .06, .95):SetAllPoints()
    for _, turn in ipairs({1, -1}) do
        local line = Bar(x, 8, 2, 0, 0, 1, .86, .8)
        if line.SetRotation then line:SetRotation(turn * math.pi / 4) end
    end
    x:RegisterForClicks("LeftButtonUp")
    x:SetScript("OnClick", function() F.Remove(slot.key, slot.index) end)
    x:Hide()
    slot.x = x
    slot:SetScript("PreClick", PreClick)
    slot:SetScript("PostClick", PostClick)
    slot:SetScript("OnReceiveDrag", function(self) F.Drop(self.key, self.index) end)
    slot:SetScript("OnDragStart", function(self) F.Lift(self.key, self.index) end)
    Wrap(slot, F.header, F.USE)
    list[i] = slot
    return slot
end

-- A slot's action attributes (out of combat): every one cleared, then its own.
local function Attrs(slot, entry)
    slot:SetAttribute("spell", nil)
    slot:SetAttribute("item", nil)
    slot:SetAttribute("macro", nil)
    local kind, id = entry and entry.kind, entry and entry.id
    if kind == "spell" then
        slot:SetAttribute("type", "spell")
        slot:SetAttribute("spell", id)
    elseif kind == "item" then
        slot:SetAttribute("type", "item")
        slot:SetAttribute("item", "item:" .. id)
    else
        local index = kind == "macro" and Call(GetMacroIndexByName, id)
        if Num(index) and index > 0 then
            slot:SetAttribute("type", "macro")
            slot:SetAttribute("macro", id)
        else
            slot:SetAttribute("type", nil)
        end
    end
end

-- A cooldown sweep from the game's numbers, handed on unread (a hidden one
-- too: only its kind is looked at); none: cleared.
local function Sweep(cd, start, length)
    if type(start) == "number" and type(length) == "number" and pcall(cd.SetCooldown, cd, start, length) then return end
    if cd.Clear then pcall(cd.Clear, cd) end
end
local function Cooldown(cd, kind, id)
    if kind == "spell" then
        local duration = C_Spell and Call(C_Spell.GetSpellCooldownDuration, id)
        if type(duration) ~= "nil" and cd.SetCooldownFromDurationObject
            and pcall(cd.SetCooldownFromDurationObject, cd, duration) then return end
        local info = C_Spell and Call(C_Spell.GetSpellCooldown, id)
        if type(info) == "table" then return Sweep(cd, Field(info, "startTime"), Field(info, "duration")) end
        return Sweep(cd, Call(GetSpellCooldown, id))
    elseif kind == "item" then
        return Sweep(cd, Call(C_Item and C_Item.GetItemCooldown or GetItemCooldown, id))
    end
    Sweep(cd)
end

-- A slot's face: its icon, cooldown sweep and item count (ordinary code, in
-- a fight too).
function F.Look(slot, entry)
    entry = entry or {}
    slot.entry = entry
    local _, icon = F.Display(entry)
    slot.icon:SetTexture(icon)
    slot.icon:SetShown(icon ~= nil)
    slot.edge:SetColorTexture(F.GOLD[1], F.GOLD[2], F.GOLD[3], entry.kind == nil and .55 or .25)
    Cooldown(slot.cd, entry.kind, entry.id)
    local count = entry.kind == "item" and Call(C_Item and C_Item.GetItemCount or GetItemCount, entry.id) or nil
    slot.count:SetText(Num(count) and count > 1 and tostring(count) or "")
end

-- Where flyout k's arrow sits on its button, and its bar beside it, for the
-- way they open: the edge's middle, straddling it.
local EDGE = {up = {"TOP", 0, 1}, down = {"BOTTOM", 0, -1}, left = {"LEFT", -1, 0}, right = {"RIGHT", 1, 0}}
local OPEN = {up = {"BOTTOM", "TOP", 0, 2}, down = {"TOP", "BOTTOM", 0, -2}, left = {"RIGHT", "LEFT", -2, 0},
    right = {"LEFT", "RIGHT", 2, 0}}
local STEP = {up = {"BOTTOM", 0, 1}, down = {"TOP", 0, -1}, left = {"RIGHT", -1, 0}, right = {"LEFT", 1, 0}}
F.EDGE, F.OPEN, F.STEP = EDGE, OPEN, STEP

local function Place(k, button, count)
    local toggle, bar, dir = F.toggles[k], F.bars[k], F.Direction()
    local edge, open, step = EDGE[dir], OPEN[dir], STEP[dir]
    local upright = dir == "up" or dir == "down"
    toggle:SetParent(button)
    toggle:ClearAllPoints()
    toggle:SetSize(upright and 18 or 10, upright and 10 or 18)
    toggle:SetPoint("CENTER", button, edge[1], edge[2], edge[3])
    local level = Call(button.GetFrameLevel, button)
    toggle:SetFrameLevel((Num(level) and level or 1) + 5)
    F.Arrow(toggle, dir)
    local size, gap = Size(button), F.GAP
    local long = count * size + (count - 1) * gap
    bar:SetScale(Ratio(button))
    bar:ClearAllPoints()
    bar:SetSize(upright and size or long, upright and long or size)
    bar:SetPoint(open[1], toggle, open[2], open[3], open[4])
    for i = 1, count do
        local slot = F.slots[k][i]
        slot:ClearAllPoints()
        slot:SetSize(size, size)
        slot:SetPoint(step[1], bar, step[1], step[2] * (i - 1) * (size + gap), step[3] * (i - 1) * (size + gap))
    end
end

-- Flyout k's Key Bindings name: "Flyout 3: Fireball", its first filled slot's.
local function Named(k, rec)
    local host = F.host
    if not (host and host.named) or k > F.KEYS then return end
    local text
    for _, entry in ipairs(rec and rec.entries or {}) do
        if entry.kind then
            local name = F.Display(entry)
            if Str(name) then text = name; break end
        end
    end
    pcall(host.named, k, text)
end

-- Flyout k written on its frames, out of combat only (in a fight it waits:
-- dirty). Off, or no button shows its slot now: its arrow and bar hidden.
function F.Apply(k)
    if not F.header or not F.toggles[k] then return false end
    if Fight() then
        F.dirty[k] = true
        return false
    end
    F.dirty[k] = nil
    local slot, rec = F.Rec(k)
    local toggle, bar = F.toggles[k], F.bars[k]
    local button = F.on and rec and #rec.entries > 0 and F.where[slot] or nil
    local count = button and #rec.entries or 0
    toggle:SetAttribute("fly-count", count)
    toggle:SetAttribute("fly-off", count == 0)
    if count > 0 then
        for i = 1, count do F.MakeSlot(k, i) end
        Place(k, button, count)
    end
    for i, made in ipairs(F.slots[k]) do
        local entry = i <= count and rec.entries[i] or nil
        Attrs(made, entry)
        if entry then
            F.Look(made, entry)
            made:Show()
        else
            made.x:Hide()
            made:Hide()
        end
    end
    if count == 0 then
        bar:Hide()
        toggle:Hide()
        if F.header:GetAttribute("fly-open") == k then F.header:SetAttribute("fly-open", nil) end
    else
        toggle:Show()
    end
    Named(k, F.on and rec or nil)
    return true
end

-- Every flyout written again (the buttons looked up afresh), out of combat
-- only; in a fight, when it ends.
function F.ApplyAll()
    if not F.header then return false end
    if Fight() then
        F.allLater = true
        return false
    end
    F.allLater = nil
    F.Locate()
    if F.on then
        for _, rec in pairs(F.Store().flyouts) do F.Make(rec.key) end
    else
        F.CloseAll()
    end
    for k in pairs(F.toggles) do F.Apply(k) end
    F.moved = true
    return true
end

---------------------------------------------------------------------------
-- Opening, closing and changing
---------------------------------------------------------------------------

-- Out of combat only (in a fight only the arrow's secure click may).
function F.Open(k)
    local bar = F.bars[k]
    if not bar or not F.header or Fight() then return false end
    for other, shown in pairs(F.bars) do if other ~= k then shown:Hide() end end
    bar:Show()
    F.header:SetAttribute("fly-open", k)
    return true
end
function F.CloseAll()
    if not F.header or Fight() then return false end
    for _, bar in pairs(F.bars) do bar:Hide() end
    F.header:SetAttribute("fly-open", nil)
    return true
end
function F.OpenKey()
    for k, bar in pairs(F.bars) do if bar:IsShown() then return k end end
end

-- The + on a button: a new slot at the end of its flyout (filled with what
-- the cursor holds, if anything), made if it had none, and opened.
function F.Add(button)
    if not F.on then return false end
    if Fight() then Later(); return false end
    local slot = F.Action(button)
    if not slot or not F.Build() then return false end
    local flyouts = F.Store().flyouts
    local rec = flyouts[slot]
    if rec and #rec.entries >= F.SLOTS then
        F.Say("Flyouts: " .. F.SLOTS .. " slots is the most one button can have.")
        F.Open(rec.key)
        return false
    end
    if not rec then
        local k = F.FreeKey()
        if not k then
            F.Say("Flyouts: " .. F.FLYOUTS .. " flyouts is the most you can have.")
            return false
        end
        rec = {key = k, entries = {}}
        flyouts[slot] = rec
    end
    local entry, why = F.FromCursor()
    if entry then pcall(ClearCursor) elseif why then F.Say(why) end
    rec.entries[#rec.entries + 1] = entry or {}
    F.Make(rec.key)
    F.Locate()
    F.Apply(rec.key)
    F.Open(rec.key)
    F.moved = true
    return true
end

-- What the cursor holds dropped on slot i of flyout k: it takes the slot.
function F.Drop(k, i)
    local entry, why = F.FromCursor()
    if not entry then
        if why then F.Say(why) end
        return false
    end
    if Fight() then Later(); return false end
    local _, rec = F.Rec(k)
    if not rec or not rec.entries[i] then return false end
    rec.entries[i] = entry
    pcall(ClearCursor)
    F.Apply(k)
    return true
end

-- Shift-drag on slot i of flyout k, out of a fight: what it holds goes onto
-- the cursor and the slot is left empty, ready for something else.
function F.Lift(k, i)
    if Fight() then return false end
    local shift = Call(IsShiftKeyDown)
    if not (Public(shift) and shift == true) then return false end
    local _, rec = F.Rec(k)
    local entry = rec and rec.entries[i]
    if not entry or not entry.kind then return false end
    local pick
    if entry.kind == "spell" then pick = C_Spell and C_Spell.PickupSpell or PickupSpell
    elseif entry.kind == "item" then pick = C_Item and C_Item.PickupItem or PickupItem
    elseif entry.kind == "macro" then pick = PickupMacro end
    if type(pick) ~= "function" then return false end
    pcall(pick, entry.id)
    if not Str((Call(GetCursorInfo))) then return false end
    rec.entries[i] = {}
    F.Apply(k)
    F.moved = true
    return true
end

-- The x on slot i of flyout k: the slot goes; the last one takes the flyout
-- with it, and its button's tab is a + again.
function F.Remove(k, i)
    if Fight() then Later(); return false end
    local slot, rec = F.Rec(k)
    if not rec or not rec.entries[i] then return false end
    table.remove(rec.entries, i)
    if #rec.entries == 0 then F.Store().flyouts[slot] = nil end
    F.Apply(k)
    F.moved = true
    return true
end

---------------------------------------------------------------------------
-- The watch: the + under the mouse, the x on a slot, the stand-in for
-- Escape, and the open flyout's cooldowns
---------------------------------------------------------------------------

local function Over(frame)
    local fine, over = pcall(frame.IsMouseOver, frame, 12, -12, -12, 12)
    return fine and over == true
end

-- The action button under the mouse (the + and its arrow count as on it).
function F.Hovered()
    if not F.on or Fight() then return nil end
    local focus
    if type(GetMouseFoci) == "function" then
        local list = Call(GetMouseFoci)
        focus = type(list) == "table" and list[1] or nil
    elseif type(GetMouseFocus) == "function" then
        focus = Call(GetMouseFocus)
    end
    if focus ~= nil then
        if F.buttons[focus] then return focus end
        if focus == F.plus or (type(focus) == "table" and F.buttons[Call(focus.GetParent, focus)] and focus.arrow) then
            return F.hover
        end
        return nil
    end
    if F.hover and F.hover:IsVisible() and Over(F.hover) then return F.hover end
    for button in pairs(F.buttons) do
        if button:IsVisible() and Call(button.IsMouseOver, button) == true then return button end
    end
end

-- The + beside the hovered button's arrow, or in its place (placed again
-- after a flyout changed: moved).
function F.ShowPlus(button)
    local plus = F.plus
    if not plus then return end
    if not button then
        F.hover = nil
        plus:Hide()
        return
    end
    if F.hover == button and plus:IsShown() and not F.moved then return end
    F.hover, F.moved = button, nil
    local dir = F.Direction()
    local edge = EDGE[dir]
    local slot = F.Action(button)
    local shift = slot and F.Store().flyouts[slot] and F.where[slot] == button and 16 or 0
    local x, y = edge[2], edge[3]
    if dir == "up" or dir == "down" then x = x + shift else y = y + shift end
    plus:SetScale(Ratio(button))
    plus:ClearAllPoints()
    plus:SetPoint("CENTER", button, edge[1], x, y)
    plus:Show()
end

-- The stand-in shows while a flyout is open out of a fight; showing or
-- hiding it here is never an Escape.
function F.Follow()
    local closer = F.closer
    if not closer then return end
    local wanted = F.on and not Fight() and F.OpenKey() ~= nil
    if (closer:IsShown() and true or false) == wanted then return end
    F.quiet = true
    if wanted then closer:Show() else closer:Hide() end
    F.quiet = nil
end

-- The open flyout's faces again, and the x on the slot under the mouse.
function F.LookOpen()
    local k = F.OpenKey()
    if not k then return end
    local _, rec = F.Rec(k)
    for i, slot in ipairs(F.slots[k]) do
        local entry = rec and rec.entries[i]
        if entry and slot:IsShown() then F.Look(slot, entry) end
    end
end
local function Crosses()
    local fight = Fight()
    for k, list in pairs(F.slots) do
        local open = F.bars[k]:IsShown()
        for _, slot in ipairs(list) do
            local want = open and not fight and slot:IsShown() and Call(slot.IsMouseOver, slot) == true
            if (slot.x:IsShown() and true or false) ~= want then slot.x:SetShown(want) end
        end
    end
end

function F.Tick(_, elapsed)
    F.wait = (F.wait or 0) - (elapsed or 0)
    if F.wait > 0 then return end
    F.wait = .05
    F.ShowPlus(F.Hovered())
    Crosses()
    F.Follow()
    F.looks = (F.looks or 0) + 1
    if F.looks >= 5 then
        F.looks = 0
        F.LookOpen()
    end
end

---------------------------------------------------------------------------
-- On, off and the game's news (from the host)
---------------------------------------------------------------------------

-- Switched on: this character's flyouts loaded, the header built and every
-- flyout written (in a fight, when it ends).
function F.Start()
    F.on = true
    F.Load()
    if not F.Build() then
        F.startLater = true
        return false
    end
    F.startLater = nil
    F.wait, F.looks = 0, 0
    F.watch:SetScript("OnUpdate", F.Tick)
    F.ApplyAll()
    return true
end

-- Switched off: no + or x, every arrow and flyout put away (in a fight, when
-- it ends). The saved flyouts stay.
function F.Stop()
    F.on = false
    F.startLater = nil
    if F.watch then F.watch:SetScript("OnUpdate", nil) end
    F.ShowPlus(nil)
    if not F.header then return true end
    F.Follow()
    if Fight() then
        F.allLater = true
        return false
    end
    return F.ApplyAll()
end

-- A fight ended: started if it was waiting, then what changed in it.
function F.OnRegen()
    F.told = nil
    if F.startLater then
        if F.on then F.Start() end
        return
    end
    if F.allLater then
        F.ApplyAll()
    else
        for k in pairs(F.dirty) do F.Apply(k) end
    end
    F.Follow()
end

function F.OnEvent(event)
    if event == "PLAYER_REGEN_ENABLED" then return F.OnRegen() end
    if event == "PLAYER_REGEN_DISABLED" then
        -- The fight starts as this arrives (lockdown follows it): the + and
        -- every x put away and the stand-in down now, so Escape opens the
        -- game's menu in the fight as it always does.
        F.ShowPlus(nil)
        for _, list in pairs(F.slots) do for _, slot in ipairs(list) do slot.x:Hide() end end
        if F.closer and F.closer:IsShown() then
            F.quiet = true
            F.closer:Hide()
            F.quiet = nil
        end
        return
    end
    if not F.on or not F.header then return end
    if PAGES[event] then return F.ApplyAll() end
    if event == "UPDATE_MACROS" and not Fight() then return F.ApplyAll() end
    F.LookOpen()
end
