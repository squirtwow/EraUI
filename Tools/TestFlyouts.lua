-- Flyouts (Modules/Flyouts.lua with EraUI's side, Modules/ActionFlyouts.lua)
-- on a mock of the game: the option off to start with, the + on a hovered
-- action button adding a slot, dragging (and clicking) a spell, item or
-- macro into a slot, the x taking one away (and the last one the flyout),
-- the arrow's and the slots' clicks run as the game's own secure code in a
-- strict copy of its restricted environment (in a fight too), nothing secure
-- changed by ordinary code in a fight (any such change throws and is put
-- down) and every change asked for there made when it ends, Escape, the
-- four ways a flyout opens, the saved flyouts and the Key Bindings names.
-- The game's action buttons are only ever read. Run alone with fengari from
-- the addon's folder.
local checks = 0
local function equal(got, want, label)
    checks = checks + 1
    if got ~= want then error(label .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end
unpack = table.unpack or unpack

---------------------------------------------------------------------------
-- The mock world
---------------------------------------------------------------------------

local W = {combat = false, secure = false, frames = {}, refs = {}, wraps = {}, casts = {}, violations = {}, chat = {}, forbidden = {}}
local function Violation(text) W.violations[#W.violations + 1] = text end
local function Problems() return table.concat(W.violations, " | ") .. table.concat(W.forbidden, " | ") end
-- A hidden value: any compare, sum or join of it throws.
local SECRET = setmetatable({}, {__eq = function() error("compared a secret") end, __lt = function() error("compared a secret") end,
    __le = function() error("compared a secret") end, __concat = function() error("joined a secret") end,
    __add = function() error("added a secret") end, __sub = function() error("added a secret") end})
issecretvalue = function(v) return rawequal(v, SECRET) end

local methods = {}
local Meta = {__index = methods}
local function Protected(f)
    if f.protected then return true end
    for _, child in ipairs(f.children) do if Protected(child) then return true end end
    return false
end
-- Ordinary code changing the game's own frames ever, or a protected frame
-- (or a parent of one) in a fight.
local function Guard(f, what)
    if W.secure then return end
    if f.blizzard then Violation("ordinary code: " .. what .. " on the game's " .. tostring(f.name)) end
    if W.combat and Protected(f) then
        Violation("blocked in a fight: " .. what .. " on " .. tostring(f.name or f.kind))
        error("blocked in a fight: " .. what, 3)
    end
end
local function Frame(kind, name, parent, template)
    local f = setmetatable({kind = kind, name = name, parent = parent, template = template, children = {}, shown = true, points = {},
        attrs = {}, scripts = {}, events = {}, w = 0, h = 0, scale = 1, alpha = 1, level = 1}, Meta)
    f.protected = type(template) == "string" and template:find("Secure", 1, true) ~= nil
    if parent then parent.children[#parent.children + 1] = f end
    W.frames[#W.frames + 1] = f
    if name then _G[name] = f end
    return f
end
CreateFrame = function(kind, name, parent, template) return Frame(kind, name, parent, template) end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:SetShown(v)
    Guard(self, v and "Show" or "Hide")
    v = not not v
    if self.shown == v then return end
    self.shown = v
    local fn = self.scripts[v and "OnShow" or "OnHide"]
    if fn then fn(self) end
end
function methods:Show() self:SetShown(true) end
function methods:Hide() self:SetShown(false) end
function methods:SetScript(event, fn) Guard(self, "SetScript"); self.scripts[event] = fn end
function methods:GetScript(event) return self.scripts[event] end
function methods:HookScript(event, fn) Guard(self, "HookScript"); self.hooked = (self.hooked or 0) + 1 end
function methods:SetPoint(point, rel, relPoint, x, y)
    Guard(self, "SetPoint")
    if type(rel) == "number" then x, y, rel, relPoint = rel, relPoint, self.parent, point
    elseif rel == nil and relPoint == nil then rel, relPoint, x, y = self.parent, point, 0, 0
    elseif type(relPoint) == "number" then x, y, relPoint = relPoint, x, point end
    for i, old in ipairs(self.points) do if old[1] == point then table.remove(self.points, i); break end end
    self.points[#self.points + 1] = {point, rel, relPoint or point, x or 0, y or 0}
end
function methods:ClearAllPoints() Guard(self, "ClearAllPoints"); self.points = {} end
function methods:SetAllPoints(rel) self:ClearAllPoints(); self:SetPoint("TOPLEFT", rel or self.parent, "TOPLEFT", 0, 0) end
function methods:SetSize(w, h) Guard(self, "SetSize"); self.w, self.h = w, h end
function methods:GetWidth() return self.w end
function methods:GetHeight() return self.h end
function methods:SetScale(s) Guard(self, "SetScale"); self.scale = s end
function methods:GetEffectiveScale() return self.scale * (self.parent and self.parent:GetEffectiveScale() or 1) end
function methods:SetAlpha(a) Guard(self, "SetAlpha"); self.alpha = a end
function methods:SetAttribute(key, value) Guard(self, "SetAttribute"); self.attrs[key] = value end
function methods:GetAttribute(key) return self.attrs[key] end
function methods:SetFrameStrata(s) Guard(self, "SetFrameStrata"); self.strata = s end
function methods:SetFrameLevel(l) Guard(self, "SetFrameLevel"); self.level = l end
function methods:GetFrameLevel() return self.level end
function methods:EnableMouse(v) Guard(self, "EnableMouse"); self.mouse = v end
function methods:RegisterForClicks(...) Guard(self, "RegisterForClicks"); self.clicks = table.concat({...}, " ") end
function methods:RegisterForDrag(...) Guard(self, "RegisterForDrag"); self.drags = table.concat({...}, " ") end
function methods:SetParent(p)
    Guard(self, "SetParent")
    if self.parent then for i, c in ipairs(self.parent.children) do if c == self then table.remove(self.parent.children, i); break end end end
    self.parent = p
    if p then p.children[#p.children + 1] = self end
end
function methods:GetParent() return self.parent end
function methods:GetName() return self.name end
function methods:IsMouseOver() return self.mouseOver == true end
function methods:RegisterEvent(event) self.events[event] = true end
function methods:CreateTexture(_, layer) Guard(self, "CreateTexture"); local t = Frame("Texture", nil, self); t.layer = layer; return t end
function methods:CreateFontString(_, layer, template) Guard(self, "CreateFontString"); local t = Frame("FontString", nil, self); t.text = ""; t.template = template; return t end
function methods:SetTexture(path) self.texture = path end
function methods:SetColorTexture(r, g, b, a) self.fill = {r, g, b, a} end
function methods:SetTexCoord() end
function methods:SetRotation(r) self.rotation = r end
function methods:SetText(text) self.text = text == nil and "" or tostring(text) end
function methods:GetText() return self.text end
function methods:SetDrawEdge(v) self.drawEdge = v end
function methods:SetCooldown(start, length) self.cooldown = {start, length} end
function methods:Clear() self.cooldown = nil end

UIParent = Frame("Root", "UIParent")
UIParent.w, UIParent.h = 1600, 900
InCombatLockdown = function() return W.combat end
GetTime = function() return 100 end
DEFAULT_CHAT_FRAME = {AddMessage = function(_, text) W.chat[#W.chat + 1] = text end}
UISpecialFrames = {}
-- Escape, as the game does it: every listed window shown is hidden.
local function Escape()
    local closed = false
    for _, name in ipairs(UISpecialFrames) do
        local frame = _G[name]
        if frame and frame:IsShown() then frame:Hide(); closed = true end
    end
    return closed
end
-- Calls that must never be made: binding changes and the game's tooltip.
for _, name in ipairs({"SetBinding", "SetBindingClick", "SetOverrideBinding", "SetOverrideBindingClick", "ClearOverrideBindings",
    "SaveBindings", "LoadBindings", "MouseIsOver"}) do
    _G[name] = function() W.forbidden[#W.forbidden + 1] = name end
end
GameTooltip = setmetatable({}, {__index = function(_, key) W.forbidden[#W.forbidden + 1] = "GameTooltip." .. tostring(key); return function() end end})

-- The game: a spellbook, bags and macros, and the cursor.
local G = {cursor = nil, cleared = 0, cooldown = {startTime = 0, duration = 0}}
local SPELLS = {[133] = {"Fireball", 135812}, [116] = {"Frostbolt", 135846}, [1953] = {"Blink", 135736}}
C_Spell = {
    GetSpellName = function(id) return SPELLS[id] and SPELLS[id][1] end,
    GetSpellTexture = function(id) return SPELLS[id] and SPELLS[id][2] end,
    GetSpellCooldown = function() return G.cooldown end,
}
C_Item = {
    GetItemNameByID = function(id) return id == 6948 and "Hearthstone" or id == 5350 and "Conjured Water" or nil end,
    GetItemIconByID = function(id) return id == 6948 and 134414 or id == 5350 and 132793 or nil end,
    GetItemCount = function(id) return id == 5350 and 20 or 1 end,
    GetItemCooldown = function() return 0, 0, true end,
}
local MACROS = {[3] = {"Pull", 132212}}
GetMacroInfo = function(which)
    for index, m in pairs(MACROS) do if which == index or which == m[1] then return m[1], m[2], "/cast Fireball" end end
end
GetMacroIndexByName = function(name) for index, m in pairs(MACROS) do if m[1] == name then return index end end return 0 end
GetCursorInfo = function() if G.cursor then return unpack(G.cursor) end end
ClearCursor = function() G.cursor, G.cleared = nil, G.cleared + 1 end

-- The game's action bars: three buttons on bar 1 (slots 1 to 3) and one on
-- the bottom left bar (slot 61), the game's own frames, only ever read.
local GAME = {__index = methods, __newindex = function(t, key) Violation("wrote key " .. tostring(key) .. " on the game's " .. tostring(rawget(t, "name"))) end}
local mainBar = Frame("Frame", "MainActionBar", UIParent)
local leftBar = Frame("Frame", "MultiBarBottomLeft", UIParent)
local function Button(name, bar, action)
    local button = Frame("CheckButton", name, bar, "SecureActionButtonTemplate, ActionButtonTemplate")
    button.w, button.h, button.action, button.blizzard, button.level = 36, 36, action, true, 4
    return setmetatable(button, GAME)
end
local B1, B2, B3 = Button("ActionButton1", mainBar, 1), Button("ActionButton2", mainBar, 2), Button("ActionButton3", mainBar, 3)
local L1 = Button("MultiBarBottomLeftButton1", leftBar, 61)
local function Hover(button)
    for _, b in ipairs({B1, B2, B3, L1}) do rawset(b, "mouseOver", b == button) end
end

-- The game's secure handler calls.
SecureHandlerSetFrameRef = function(header, label, frame)
    Guard(header, "SetFrameRef")
    assert(header.protected and frame.protected, "frame refs only between protected frames")
    W.refs[header] = W.refs[header] or {}
    W.refs[header][label] = frame
end
SecureHandlerWrapScript = function(frame, script, header, body)
    Guard(frame, "WrapScript")
    assert(script == "OnClick" and header.protected and frame.protected, "wraps a protected frame's OnClick, owned by a protected header")
    W.wraps[frame] = {header = header, body = body}
end

-- The restricted environment: only RestrictedEnvironment.lua's names, any
-- other global throws, and protected frames as handles.
local function Strict()
    local env = {math = setmetatable({}, {__index = {floor = math.floor, abs = math.abs}})}
    for _, name in ipairs({"select", "tonumber", "tostring", "type", "format", "strsub", "strfind", "pairs", "ipairs", "wipe",
        "tinsert", "newtable", "print", "SecureCmdOptionParse", "PlayerInCombat", "GetBindingKey"}) do
        env[name] = function() error(name .. " stub called") end
    end
    env.owner = false
    return setmetatable(env, {__index = function(_, key) error("the snippet used a global it doesn't have: " .. tostring(key)) end})
end
local function AsSecure(fn, ...)
    local was = W.secure
    W.secure = true
    local results = table.pack(pcall(fn, ...))
    W.secure = was
    assert(results[1], results[2])
    return table.unpack(results, 2, results.n)
end
local function Handle(frame)
    assert(frame.protected, "a handle on a protected frame only")
    local h = {}
    function h:IsShown() return frame:IsShown() end
    function h:Show() AsSecure(frame.Show, frame) end
    function h:Hide() AsSecure(frame.Hide, frame) end
    function h:GetAttribute(key) return frame:GetAttribute(key) end
    function h:SetAttribute(key, value)
        assert(type(key) == "string" and not key:find("^_"), "no _ attribute names")
        AsSecure(frame.SetAttribute, frame, key, value)
    end
    function h:GetFrameRef(label)
        local ref = W.refs[frame] and W.refs[frame][label]
        return ref and Handle(ref) or nil
    end
    return h
end
local compiled = {}
local function Body(body)
    if not compiled[body] then
        local env = Strict()
        compiled[body] = {assert(load("local self, button, down = ...\n" .. body, "snippet", "t", env)), env}
    end
    return compiled[body][1], compiled[body][2]
end

-- A click, as the game runs it: PreClick (ordinary code), the wrap's
-- pre-body (secure; false stops the click), the button's own action on the
-- up click (type and its key), then PostClick.
local function Press(button, down)
    if button.scripts.PreClick then button.scripts.PreClick(button, "LeftButton", down) end
    local wrap, result = W.wraps[button], nil
    if wrap then
        local fn, env = Body(wrap.body)
        env.owner = Handle(wrap.header)
        result = AsSecure(fn, Handle(button), "LeftButton", down)
    end
    local a = button.attrs
    if result ~= false and not down and a.useOnKeyDown == false and a.type then
        W.casts[#W.casts + 1] = a.type .. " " .. tostring(a[a.type]) .. (W.combat and " in a fight" or "")
    end
    if button.scripts.PostClick then button.scripts.PostClick(button, "LeftButton", down) end
    return result
end
local function Tap(button) Press(button, true); Press(button, false) end

local function Fire(event, ...)
    for _, f in ipairs(W.frames) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end
local function Fight(on)
    if on then Fire("PLAYER_REGEN_DISABLED"); W.combat = true
    else W.combat = false; Fire("PLAYER_REGEN_ENABLED") end
end

---------------------------------------------------------------------------
-- EraUI: Core/Init.lua as it loads, then the two flyout files
---------------------------------------------------------------------------

local E = {Persistence = {PrepareReset = function() end}}
EraUIClassicCharDB = {}
assert(loadfile("Core/Init.lua"))("EraUI", E)
for _, f in ipairs(W.frames) do if f.events.ADDON_LOADED then f.scripts.OnEvent(f, "ADDON_LOADED", "EraUI") end end
equal(EraUIDB.actionFlyouts, false, "Flyouts off by default")
equal(EraUIDB.actionFlyoutDirection, "up", "opening up by default")
equal(_G["BINDING_NAME_CLICK EraUIFlyoutToggle1:LeftButton"] .. " / " .. _G["BINDING_NAME_CLICK EraUIFlyoutToggle10:LeftButton"],
    "Flyout 1 / Flyout 10", "ten Key Bindings entries, named as EraUI loads")
EraUIDB.hideStatusMessages = false
assert(loadfile("Modules/Flyouts.lua"))("EraUI", E)
assert(loadfile("Modules/ActionFlyouts.lua"))("EraUI", E)
local F, M = E.Flyouts, E.modules.ActionFlyouts
equal(F ~= nil and M ~= nil, true, "the shared file and EraUI's side loaded")
equal(F.host.prefix, "EraUI", "EraUI's frames named EraUI...")

-- The two secure bodies: what the restricted environment accepts.
for name, body in pairs({TOGGLE = F.TOGGLE, USE = F.USE}) do
    equal(body:find("function", 1, true), nil, name .. ": no function keyword (the game refuses the body)")
    equal(body:find("[{}]"), nil, name .. ": no braces")
    equal(body:find("--", 1, true), nil, name .. ": no comment")
    equal(body:find('SetAttribute("_', 1, true), nil, name .. ": no _ attribute names")
    equal(load("local self, button, down, owner = ...\n" .. body) ~= nil, true, name .. ": compiles")
end

-- One look of the watch (a frame's worth of the game), if it's running.
local function Tick()
    local fn = F.watch and F.watch.scripts.OnUpdate
    if fn then fn(F.watch, .06) end
end
local function Last() return W.chat[#W.chat] end
local function Store() return EraUIClassicCharDB.actionFlyouts.flyouts end

-- Off ---------------------------------------------------------------------

M:Initialize()
equal(F.on, false, "off: not running")
equal(F.header, nil, "off: nothing secure made")
equal(_G.EraUIFlyoutToggle1, nil, "no arrow made before it's switched on")
equal(next(M.events.events) ~= nil and M.events.events.PLAYER_REGEN_ENABLED, true, "the game's events heard on EraUI's own frame")

-- On: the + on a hovered button ---------------------------------------------

EraUIDB.actionFlyouts = true
M:Refresh()
equal(F.on, true, "on")
equal(F.header ~= nil and F.header.template, "SecureHandlerBaseTemplate", "the header, a secure handler")
equal(F.plus:IsShown(), false, "no + until a button is hovered")
Hover(B2)
Tick()
equal(F.plus:IsShown(), true, "hovering a button shows the +")
local p = F.plus.points[1]
equal(p[1] .. " " .. p[2].name .. " " .. p[3] .. " " .. p[4] .. " " .. p[5], "CENTER ActionButton2 TOP 0 1", "centred on the button's top edge")
equal(F.plus.strata, "DIALOG", "over the bars")
Hover(nil)
Tick()
equal(F.plus:IsShown(), false, "the + goes as the mouse leaves")

-- + adds a slot ----------------------------------------------------------------

Hover(B2)
Tick()
F.plus.scripts.OnClick(F.plus)
local rec = Store()[2]
equal(rec ~= nil and rec.key, 1, "a flyout for slot 2, flyout 1")
equal(#rec.entries, 1, "with one slot")
equal(rec.entries[1].kind, nil, "an empty one")
local toggle, bar = _G.EraUIFlyoutToggle1, F.bars[1]
equal(toggle ~= nil and toggle.template, "SecureActionButtonTemplate", "its arrow: EraUIFlyoutToggle1, a secure action button")
equal(toggle.clicks .. " " .. tostring(toggle.attrs.useOnKeyDown), "AnyDown AnyUp false", "taking a key's down and up clicks, acting on the up one")
equal(toggle.parent, B2, "on the button it belongs to (so it shows and hides with it)")
equal(toggle:IsShown(), true, "the arrow shows")
p = toggle.points[1]
equal(p[1] .. " " .. p[2].name .. " " .. p[3], "CENTER ActionButton2 TOP", "the arrow on the top edge")
equal(toggle.arrow[1].w .. "x" .. toggle.arrow[1].h .. " " .. toggle.arrow[4].w .. "x" .. toggle.arrow[4].h, "8x1 2x1",
    "pointing up: a wide base, a narrow tip")
equal(toggle.arrow[1].points[1][5] < toggle.arrow[4].points[1][5], true, "the tip at the top")
equal(bar:IsShown(), true, "the new flyout opens")
equal(bar.template .. " " .. bar.strata, "SecureFrameTemplate DIALOG", "a secure bar over the action bars")
p = bar.points[1]
equal(p[1] .. " " .. tostring(p[2] == toggle) .. " " .. p[3], "BOTTOM true TOP", "stacking up from the arrow")
local slot1 = F.slots[1][1]
equal(slot1 ~= nil and slot1:IsShown(), true, "its slot shows")
equal(slot1.clicks .. " " .. tostring(slot1.attrs.useOnKeyDown), "AnyUp false", "a slot acts on the mouse's up click")
equal(slot1.attrs.type, nil, "an empty slot does nothing")
equal(toggle.attrs["fly-count"] .. " " .. tostring(toggle.attrs["fly-off"]), "1 false", "the arrow knows its one slot")
equal(F.header.attrs["fly-open"], 1, "the header knows it's open")
Tick()
p = F.plus.points[1]
equal(p[4], 16, "with a flyout there, the + sits beside the arrow")

-- Dragging fills it ------------------------------------------------------------

G.cursor = {"spell", 5, "spell", 133}
slot1.scripts.OnReceiveDrag(slot1)
equal(rec.entries[1].kind .. " " .. rec.entries[1].id .. " " .. tostring(rec.entries[1].name), "spell 133 Fireball", "a spell dragged onto it")
equal(slot1.attrs.type .. " " .. tostring(slot1.attrs.spell), "spell 133", "the slot casts it")
equal(G.cursor, nil, "and the cursor is let go")
equal(slot1.icon.texture, 135812, "its icon")
equal(_G["BINDING_NAME_CLICK EraUIFlyoutToggle1:LeftButton"], "Flyout 1: Fireball", "its Key Bindings entry names its first slot")
-- A second slot, filled by clicking it with an item in hand: no cast.
F.plus.scripts.OnClick(F.plus)
equal(#rec.entries, 2, "the + adds a second slot")
local slot2 = F.slots[1][2]
p = slot2.points[1]
equal(p[1] .. " " .. tostring(p[2] == bar) .. " " .. p[5], "BOTTOM true 40", "stacked above the first (36 + 4)")
equal(bar.h, 76, "the bar two slots tall")
G.cursor = {"item", 6948}
Press(slot2, false)
equal(#W.casts, 0, "a click holding an item casts nothing")
equal(rec.entries[2].kind .. " " .. rec.entries[2].id, "item 6948", "it takes the item")
equal(slot2.attrs.type .. " " .. slot2.attrs.item, "item item:6948", "the slot uses it")
equal(slot2.attrs["fly-drop"], nil, "and is a plain slot again")
equal(bar:IsShown(), true, "the flyout stays open")
-- A macro, dropped on the + itself: a new slot with it.
G.cursor = {"macro", 3}
F.plus.scripts.OnReceiveDrag(F.plus)
equal(#rec.entries .. " " .. rec.entries[3].kind .. " " .. rec.entries[3].id, "3 macro Pull", "a macro dropped on the + takes a new slot")
equal(F.slots[1][3].attrs.type .. " " .. F.slots[1][3].attrs.macro, "macro Pull", "by its name")
-- What a flyout can't take.
G.cursor = {"money", 500}
slot1.scripts.OnReceiveDrag(slot1)
equal(rec.entries[1].id, 133, "money changes nothing")
equal(Last(), "|cffd8b25cEraUI:|r Flyouts: a slot takes a spell, an item or a macro.", "and says so")
G.cursor = nil

-- The x takes a slot away ----------------------------------------------------

rawset(F.slots[1][3], "mouseOver", true)
F.slots[1][3].mouseOver = true
Tick()
equal(F.slots[1][3].x:IsShown(), true, "hovering a slot shows its x")
equal(slot1.x:IsShown(), false, "only on that slot")
F.slots[1][3].mouseOver = false
F.slots[1][3].x.scripts.OnClick(F.slots[1][3].x)
equal(#rec.entries, 2, "the x took the macro away")
equal(F.slots[1][3]:IsShown(), false, "its slot hidden")
equal(F.slots[1][3].attrs.type, nil, "and doing nothing")
equal(bar.h, 76, "the bar two slots tall again")

-- Up to eight slots ------------------------------------------------------------

for _ = 1, 6 do F.plus.scripts.OnClick(F.plus) end
equal(#rec.entries, 8, "eight slots")
F.plus.scripts.OnClick(F.plus)
equal(#rec.entries, 8, "and no more")
equal(Last(), "|cffd8b25cEraUI:|r Flyouts: 8 slots is the most one button can have.", "it says so")
for i = 8, 3, -1 do F.slots[1][i].x.scripts.OnClick(F.slots[1][i].x) end
equal(#rec.entries, 2, "back to two")

-- The arrow and the slots: the game's own secure code, in a fight too ------

F.CloseAll()
equal(bar:IsShown(), false, "closed")
Tap(toggle)
equal(bar:IsShown(), true, "the arrow opens it")
Tap(toggle)
equal(bar:IsShown(), false, "and closes it")
equal(#W.casts, 0, "the arrow itself casts nothing")
equal(Press(toggle, true), false, "a key's down click does nothing")
equal(bar:IsShown(), false, "the flyout waits for the up click")
Press(toggle, false)
Fight(true)
equal(F.plus:IsShown(), false, "the + goes as a fight starts")
Hover(B2)
Tick()
equal(F.plus:IsShown(), false, "and doesn't show in a fight")
Tap(toggle)
equal(bar:IsShown(), false, "the arrow closes it in a fight")
Tap(toggle)
equal(bar:IsShown(), true, "and opens it in a fight")
Press(slot1, false)
equal(W.casts[1], "spell 133 in a fight", "a slot casts its spell in a fight")
equal(bar:IsShown(), false, "and the flyout closes")
equal(F.header.attrs["fly-open"], nil, "the header knows")
Tap(toggle)
Press(slot2, false)
equal(W.casts[2], "item item:6948 in a fight", "an item slot uses its item")
equal(Problems(), "", "nothing ordinary code may not do, in all that")

-- Nothing secure is changed in a fight: every change waits for its end ----

Tap(toggle)
local before = #W.violations
F.Add(B2)
equal(#rec.entries, 2, "the + adds nothing in a fight")
equal(Last(), "|cffd8b25cEraUI:|r Flyouts: you can change them after this fight.", "and says so")
local said = #W.chat
G.cursor = {"spell", 5, "spell", 116}
slot1.scripts.OnReceiveDrag(slot1)
equal(rec.entries[1].id, 133, "a drop changes nothing in a fight")
equal(G.cursor ~= nil, true, "the cursor keeps it")
equal(#W.chat, said, "said once a fight")
Press(slot1, false)
equal(W.casts[3], "spell 133 in a fight", "a click holding something still casts in a fight")
G.cursor = nil
equal(F.Remove(1, 1), false, "an x does nothing in a fight")
F.slots[1][1].mouseOver = true
Tick()
equal(F.slots[1][1].x:IsShown(), false, "and none shows")
F.slots[1][1].mouseOver = false
-- The bar pages over (a stance, say): slot 2 is now on another button.
rawset(B2, "action", 74)
Fire("ACTIONBAR_PAGE_CHANGED")
equal(toggle.parent, B2, "the arrow stays put in the fight")
equal(F.allLater, true, "kept for the fight's end")
EraUIDB.actionFlyoutDirection = "left"
F.ApplyAll()
equal(#W.violations, before, "nothing secure was changed by ordinary code")
Fight(false)
equal(F.allLater, nil, "the fight ended: done")

-- Shift-drag lifts a slot's spell back onto the cursor ----------------------

local shiftDown = false
IsShiftKeyDown = function() return shiftDown end
C_Spell.PickupSpell = function(id) G.cursor = {"spell", 1, "spell", id} end
equal(slot1.drags, "LeftButton", "slots take a left drag")
slot1.scripts.OnDragStart(slot1)
equal(rec.entries[1].id == 133 and G.cursor == nil, true, "a plain drag leaves it be")
shiftDown = true
Fight(true)
slot1.scripts.OnDragStart(slot1)
equal(rec.entries[1].id == 133 and G.cursor == nil, true, "not in a fight")
Fight(false)
slot1.scripts.OnDragStart(slot1)
equal(G.cursor and G.cursor[4], 133, "shift-drag: the spell on the cursor")
equal(#rec.entries == 2 and rec.entries[1].kind == nil, true, "the slot stays, empty")
equal(slot1.attrs.type, nil, "and casts nothing")
slot1.scripts.OnReceiveDrag(slot1)
equal(rec.entries[1].id == 133 and G.cursor == nil, true, "dropped back: filled again")
shiftDown = false

-- Arrow Colour: the arrow's lines and tab edge, gold until one is picked -----

local function Shade(t) local f = t.fill; return string.format("%.2f %.2f %.2f %.2f", f[1], f[2], f[3], f[4]) end
equal(Shade(toggle.arrow[1]), "1.00 0.82 0.00 1.00", "the arrow gold by default")
EraUIDB.actionFlyoutArrowColour = "FF0000"
F.PaintAll()
equal(Shade(toggle.arrow[1]) .. " | " .. Shade(toggle.edge), "1.00 0.00 0.00 1.00 | 1.00 0.00 0.00 0.55",
    "a picked colour on its lines and its edge")
Fight(true)
EraUIDB.actionFlyoutArrowColour = "00FF00"
F.PaintAll()
equal(toggle.arrow[4].fill[2], 1, "colours change in a fight too")
Fight(false)
EraUIDB.actionFlyoutArrowColour = "nonsense"
F.PaintAll()
equal(Shade(toggle.arrow[1]), "1.00 0.82 0.00 1.00", "not a colour: gold")
EraUIDB.actionFlyoutArrowColour = nil
equal(toggle:IsShown(), false, "slot 2 on no button now: its arrow hidden")
equal(bar:IsShown(), false, "and its flyout")
rawset(B3, "action", 2)
Fire("ACTIONBAR_PAGE_CHANGED")
equal(toggle.parent == B3 and toggle:IsShown(), true, "the flyout follows its slot to the button showing it")
p = toggle.points[1]
equal(p[1] .. " " .. p[2].name .. " " .. p[3] .. " " .. toggle.w .. "x" .. toggle.h, "CENTER ActionButton3 LEFT 10x18",
    "opening left now: the arrow on the left edge")
p = bar.points[1]
equal(p[1] .. " " .. p[3] .. " " .. bar.w .. "x" .. bar.h, "RIGHT LEFT 76x36", "the bar reaching left from it")
p = slot2.points[1]
equal(p[1] .. " " .. p[4] .. " " .. p[5], "RIGHT -40 0", "the second slot left of the first")
equal(toggle.arrow[1].w .. "x" .. toggle.arrow[1].h, "1x8", "the arrow on its side")
equal(toggle.arrow[1].points[1][4] > toggle.arrow[4].points[1][4], true, "pointing left")
-- The option switched off in a fight: when it ends.
Fight(true)
EraUIDB.actionFlyouts = false
M:Refresh()
equal(toggle:IsShown(), true, "switched off in a fight: the arrow stays until it ends")
equal(#W.violations, before, "still nothing changed")
Fight(false)
equal(toggle:IsShown() or bar:IsShown(), false, "the fight ended: every arrow put away")
equal(Store()[2] ~= nil, true, "the saved flyouts stay")
equal(_G["BINDING_NAME_CLICK EraUIFlyoutToggle1:LeftButton"], "Flyout 1", "its Key Bindings name plain again")
Hover(B3)
Tick()
equal(F.plus:IsShown(), false, "off: no +")
EraUIDB.actionFlyouts = true
EraUIDB.actionFlyoutDirection = "up"
M:Refresh()
equal(toggle:IsShown() and toggle.parent == B3, true, "on again: the arrow back")

-- Escape closes it, out of a fight --------------------------------------------

F.Open(1)
Tick()
equal(F.closer:IsShown(), true, "an open flyout: its stand-in on the Escape list")
local listed = false
for _, name in ipairs(UISpecialFrames) do if name == "EraUIFlyoutCloser" then listed = true end end
equal(listed, true, "listed by name")
equal(Escape(), true, "Escape closes something")
equal(bar:IsShown(), false, "the flyout")
Tick()
equal(F.closer:IsShown(), false, "and the stand-in stays down")
equal(Escape(), false, "a second Escape is the game's again")
Tap(toggle)
Tick()
Fight(true)
equal(F.closer:IsShown(), false, "a fight: the stand-in down, so Escape opens the game's menu as always")
Tap(toggle)
Fight(false)

-- The last slot taken away: no flyout, and a + again ------------------------

F.Open(1)
F.slots[1][2].x.scripts.OnClick(F.slots[1][2].x)
F.slots[1][1].x.scripts.OnClick(F.slots[1][1].x)
equal(Store()[2], nil, "the last slot gone: the flyout too")
equal(toggle:IsShown() or bar:IsShown(), false, "its arrow and bar hidden")
equal(F.header.attrs["fly-open"], nil, "nothing open")
Hover(B3)
Tick()
equal(F.plus:IsShown() and F.plus.points[1][4], 0, "the + in the edge's middle again")

-- Saved per character, keyed by slot, checked as it loads --------------------

EraUIClassicCharDB.actionFlyouts = {flyouts = {
    [61] = {key = 3, entries = {{kind = "spell", id = 1953, name = "Blink"}, {}, {kind = "nope", id = 1}}},
    [65] = {key = 3, entries = {{kind = "item", id = 5350}}},
    [7] = {entries = {}},
    bad = {entries = {{kind = "spell", id = 1}}},
}}
M:Refresh()
local loaded = Store()
equal(loaded[61].key .. " " .. #loaded[61].entries .. " " .. tostring(loaded[61].entries[2].kind) .. " " .. tostring(loaded[61].entries[3].kind),
    "3 3 nil nil", "kept, an unknown kind an empty slot")
equal(loaded[65].key, 1, "a clashing number given the lowest free one")
equal(_G.EraUIFlyoutToggle1:IsShown(), false, "slot 65 on no button: its arrow hidden")
equal(loaded[7] == nil and loaded.bad == nil, true, "an empty flyout and a bad slot dropped")
equal(EraUIClassicCharDB.actionFlyouts.version, 1, "the saved table's version")
equal(_G.EraUIFlyoutToggle3.parent == L1 and _G.EraUIFlyoutToggle3:IsShown(), true, "flyout 3 on the bottom left bar's button")
equal(_G["BINDING_NAME_CLICK EraUIFlyoutToggle3:LeftButton"], "Flyout 3: Blink", "named after its first slot")
-- A hidden cooldown is handed on unread.
G.cooldown = {startTime = SECRET, duration = SECRET}
local ok, err = pcall(F.Look, F.slots[3][1], loaded[61].entries[1])
equal(ok, true, "a hidden cooldown: no error (" .. tostring(err) .. ")")
equal(F.slots[3][1].cd.cooldown == nil or rawequal(F.slots[3][1].cd.cooldown[1], SECRET), true, "handed to the sweep as it came")

-- The mouse API, where the client has it ----------------------------------------

GetMouseFoci = function() return {W.focus} end
W.focus = L1
Hover(nil)
Tick()
equal(F.plus:IsShown() and F.hover == L1, true, "the frame under the mouse: a button shows the +")
W.focus = _G.EraUIFlyoutToggle3
Tick()
equal(F.plus:IsShown() and F.hover == L1, true, "its arrow keeps it")
W.focus = F.plus
Tick()
equal(F.plus:IsShown(), true, "and the + itself")
W.focus = UIParent
Tick()
equal(F.plus:IsShown(), false, "anything else: gone")
GetMouseFoci = nil

equal(Problems(), "", "nothing ordinary code may not do, no binding changed, no tooltip used")
print("Flyouts checks passed: " .. checks .. " assertions.")
