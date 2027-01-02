-- RougeUI Inspired's tweaks (Modules/RougeTweaks.lua) on a small mock of the
-- game: everything off by default touches nothing; each option fades, dresses
-- or sets only while on and puts back only what it changed; nothing waits on
-- a protected frame in a fight; no key is written on the game's buttons;
-- secrets change nothing. Run from the addon folder.
local checks = 0
local function equal(got, want, label)
    checks = checks + 1
    assert(got == want, label .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

local SECRET = setmetatable({}, { __tostring = function() return "SECRET" end })
_G.issecretvalue = function(value) return value == SECRET end
local combat = false
_G.InCombatLockdown = function() return combat end

-- Regions and frames: what the module calls, recorded.
local writes = 0
local function Region(extra)
    local r = { alpha = 1, shown = true, points = {} }
    function r:SetAlpha(a) self.alpha = a; writes = writes + 1 end
    function r:GetAlpha() return self.alpha end
    function r:SetTexture(file) self.file = file end
    function r:SetTexCoord(...) self.coords = table.concat({ ... }, ",") end
    function r:SetVertexColor(r1, g, b) self.colour = string.format("%.2f,%.2f,%.2f", r1, g, b) end
    function r:SetDrawLayer() end
    function r:SetBlendMode() end
    function r:ClearAllPoints() self.points = {} end
    function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function r:SetAllPoints() end
    function r:SetSize() end
    function r:Show() self.shown = true end
    function r:Hide() self.shown = false end
    function r:SetShown(v) self.shown = v and true or false end
    function r:IsVisible() return self.shown end
    function r:GetText() return self.text end
    function r:SetText(t) self.text = t end
    function r:CreateAnimationGroup()
        local g = { played = 0 }
        function g:CreateAnimation()
            local a = {}
            setmetatable(a, { __index = function() return function() end end })
            return a
        end
        function g:Play() self.played = self.played + 1 end
        function g:Stop() end
        return g
    end
    for k, v in pairs(extra or {}) do r[k] = v end
    return r
end
local frames = {}
local function Frame()
    local f = Region({ events = {}, scripts = {}, level = 5, mouse = true })
    function f:RegisterEvent(e) self.events[e] = true end
    function f:UnregisterEvent(e) self.events[e] = nil end
    function f:SetScript(k, fn) self.scripts[k] = fn end
    function f:HookScript(k, fn) self.scripts[k] = fn end
    function f:CreateTexture() local t = Region(); return t end
    function f:EnableMouse(v) self.mouse = v end
    function f:SetFrameStrata() end
    function f:SetFrameLevel(l) self.level = l end
    function f:GetFrameLevel() return self.level end
    function f:SetBackdrop() end
    function f:SetBackdropBorderColor() end
    function f:SetScale(s) self.scale = s end
    function f:GetObjectType() return "Frame" end
    frames[#frames + 1] = f
    return f
end
_G.CreateFrame = function() return Frame() end
_G.BackdropTemplateMixin = {}
local function Fire(event, ...)
    for _, f in ipairs(frames) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end

-- Post-hooks as the game makes them.
_G.hooksecurefunc = function(a, b, c)
    if type(a) == "string" then
        local original = _G[a]
        _G[a] = function(...) original(...); b(...) end
    else
        local original = a[b]
        a[b] = function(...) original(...); c(...) end
    end
end

-- The game's pieces.
local function Button(name)
    local b = Frame()
    b.icon = Region()
    b.normal = Region()
    b.action = 1
    b.name = name
    function b:GetName() return self.name end
    function b:GetNormalTexture() return self.normal end
    function b:UpdateUsable() end
    function b:SetButtonState() end
    _G[name] = b
    return b
end
local action = Button("ActionButton1")
local stanceButton = Button("StanceButton1")
_G.StanceBar = Region()
_G.PetFrameHealthBarText = Region()
_G.ActionButton_UpdateRangeIndicator = function() end
local usable, noMana = true, false
_G.IsUsableAction = function() return usable, noMana end
local aura = Region({ Duration = Region() })
function aura:UpdateDuration() end
_G.BuffFrame = { auraFrames = { aura }, UpdateAuraButtons = function() end }
_G.DebuffFrame = { auraFrames = {}, UpdateAuraButtons = function() end }
local row = Frame()
_G.TargetFrame = { GetAuraContainer = function() return row end, UpdateAuras = function() end, unit = "target" }

-- The game's settings.
local cvars = { ActionButtonUseKeyDown = "0", SpellQueueWindow = "400" }
local cvarWrites = 0
_G.C_CVar = { GetCVar = function(n) return cvars[n] end, SetCVar = function(n, v) cvars[n] = v; cvarWrites = cvarWrites + 1 end }
_G.GetNetStats = function() return 0, 0, 40, 50 end
_G.UnitClass = function() return "Rogue", "ROGUE" end
local confirmed = 0
_G.ConfirmReadyCheck = function() confirmed = confirmed + 1 end
_G.UnitIsUnit = function(a, b) return a == b end

-- A mock EraUI with Look's hook helpers.
local settings = { enabled = true }
local E = { modules = {} }
function E:RegisterModule(name, module) module.name = name; self.modules[name] = module end
function E:GetSetting(key) return settings[key] end
E.Look = {
    Hook = function(object, method, after) if type(object) == "table" and type(object[method]) == "function" then hooksecurefunc(object, method, after) end end,
    HookGlobal = function(name, after) if type(_G[name]) == "function" then hooksecurefunc(name, after) end end,
    HookScript = function(target, name, after) target:HookScript(name, after) end,
    Ask = function(object, method) if type(object) == "table" and object[method] then return true, object[method](object) end return false end,
}
_G.EraUIDB = {}
local chunk = assert(loadfile("Modules/RougeTweaks.lua"))
chunk("EraUI", E)
local Tweaks = E.modules.RougeTweaks
local function Keys(t) local n = 0; for _ in pairs(t) do n = n + 1 end; return n end
local actionKeys = Keys(action)

-- 1. Off by default: nothing touched.
Tweaks:Initialize()
equal(writes, 0, "off: no alpha written")
equal(cvarWrites, 0, "off: no game setting written")
equal(action.normal.alpha, 1, "off: the button's art as it was")

-- 2. Hide Elements.
settings.rougeHidePetText = true
Tweaks:Refresh()
equal(_G.PetFrameHealthBarText.alpha, 0, "Pet Bar Numbers: faded")
settings.rougeHidePetText = false
Tweaks:Refresh()
equal(_G.PetFrameHealthBarText.alpha, 1, "off: put back")
settings.rougeHideStance = true
combat = true
Tweaks:Refresh()
equal(_G.StanceBar.alpha, 0, "Stance Bar: faded at once, even in a fight")
equal(stanceButton.mouse, true, "in a fight its buttons keep the mouse (protected)")
combat = false
Tweaks:Refresh()
equal(stanceButton.mouse, false, "out of the fight: no invisible clicks")
settings.rougeHideStance = false
Tweaks:Refresh()
equal(_G.StanceBar.alpha .. "/" .. tostring(stanceButton.mouse), "1/true", "off: shown and clickable again")

-- 3. Button Theme.
settings.rougeButtonTheme, settings.rougeButtonBrightness = "roug", 50
combat = true
Tweaks:Refresh()
equal(action.normal.alpha, 1, "in a fight the theme waits")
combat = false
Fire("PLAYER_REGEN_ENABLED")
equal(action.normal.alpha, 0, "the fight's end: the game's button art faded")
equal(action.icon.coords, "0.06,0.94,0.06,0.94", "the icon's edge cropped")
settings.rougeButtonTheme = "none"
Tweaks:Refresh()
equal(action.normal.alpha .. "/" .. action.icon.coords, "1/0,1,0,1", "off: the button as it was")
equal(Keys(action), actionKeys, "no key written on the game's button")

-- 4. Range Colours.
settings.rougeRangeColour = true
Tweaks:Refresh()
_G.ActionButton_UpdateRangeIndicator(action, true, false)
equal(action.icon.colour, "0.80,0.10,0.10", "out of range: red")
_G.ActionButton_UpdateRangeIndicator(action, true, true)
equal(action.icon.colour, "1.00,1.00,1.00", "in range and usable: white")
noMana = true
action:UpdateUsable()
equal(action.icon.colour, "0.10,0.30,1.00", "out of mana: blue")
_G.ActionButton_UpdateRangeIndicator(action, SECRET, SECRET)
equal(action.icon.colour, "0.10,0.30,1.00", "a secret answer changes nothing")
noMana, settings.rougeRangeColour = false, false

-- 5. The game's settings, put back.
settings.rougeKeyDown = true
Tweaks:Refresh()
equal(cvars.ActionButtonUseKeyDown, "1", "Cast on Key Down: set")
settings.rougeKeyDown = false
Tweaks:Refresh()
equal(cvars.ActionButtonUseKeyDown, "0", "off: the value from before")
settings.rougeSpellQueue = true
Tweaks:Refresh()
equal(cvars.SpellQueueWindow, "250", "Auto Spell Queue: a rogue's 200 over the higher latency (50)")
settings.rougeSpellQueue = false
Tweaks:Refresh()
equal(cvars.SpellQueueWindow, "400", "off: the value from before")

-- 6. Auras.
settings.rougeAuraTimeGap = true
Tweaks:Refresh()
aura.Duration.text = "5 m"
aura:UpdateDuration()
equal(aura.Duration.text, "5m", "Short Timers: no space")
aura.Duration.text = SECRET
aura:UpdateDuration()
equal(aura.Duration.text, SECRET, "a secret timer left alone")
settings.rougeAuraTimeGap = false
settings.rougeTargetAuraSize = 120
Tweaks:Refresh()
equal(row.scale, 1.2, "Target Aura Size: the row scaled")
settings.rougeTargetAuraSize = 100
Tweaks:Refresh()
equal(row.scale, 1, "back to 100: scale 1")

-- 6b. The skins on your debuffs (Trexy, 2 Jan 2027: white borders, a poison in blue).
do
    local made
    local bad = Region({ Icon = Region({ GetTexture = function() return 136016 end }), DebuffBorder = Region() })
    function bad:CreateTexture() made = Region(); return made end
    function bad:GetFrameLevel() return 5 end
    function bad:UpdateDuration() end
    function bad.DebuffBorder:GetVertexColor() return .2, .6, 1 end -- the last debuff's tint
    _G.DebuffFrame.auraFrames = { bad }
    local colour, classic = { 0, .6, 0 }, false
    local thick, passes = false, 0
    E.modules.AuraStyle = {
        ThickAuras = function() return thick end,
        RefreshBorders = function()
            passes = passes + 1
            -- As the real one leaves a typed debuff: the game's border hidden.
            if thick then bad.DebuffBorder:SetAlpha(0) end
        end,
        TypeColour = function() if colour then return colour[1], colour[2], colour[3] end end,
        ClassicDebuffs = function() return classic end,
    }
    for _, skin in ipairs({ "roug", "mod", "modern", "lorti" }) do
        settings.rougeButtonTheme = skin
        colour, classic = { 0, .6, 0 }, false
        Tweaks:RefreshAuras()
        equal(made.colour, "0.00,0.60,0.00", skin .. ": a poison is green, whatever tint is on the game's border")
        equal(made.shown, true, skin .. ": its border shows")
        equal(bad.DebuffBorder.alpha, 0, skin .. ": the game's is hidden under it")
        colour = nil
        Tweaks:RefreshAuras()
        equal(made.shown, false, skin .. ": a hidden type: the skin's border goes")
        equal(bad.DebuffBorder.alpha, 1, skin .. ": and the game's own shows")
        colour = { .6, 0, 1 }
        Tweaks:RefreshAuras()
        equal(made.shown, true, skin .. ": readable again: the skin's is back")
        classic = true
        Tweaks:RefreshAuras()
        equal(made.shown, false, skin .. ": Classic Debuff Borders wins on debuffs")
        equal(bad.DebuffBorder.alpha, 1, skin .. ": its border shows")
        -- Thick Aura Borders (Squirt, 2 Jan 2027: two borders, one in the other).
        classic = false
        Tweaks:RefreshAuras()
        equal(made.shown, true, skin .. ": the skin's border again")
        thick, passes = true, 0
        Tweaks:RefreshAuras()
        equal(made.shown, false, skin .. ": Thick Aura Borders wins, no second border")
        equal(passes, 1, skin .. ": and its borders are set again over what the skin gave back")
        equal(bad.DebuffBorder.alpha, 0, skin .. ": so the game's stays hidden")
        Tweaks:RefreshAuras()
        equal(passes, 1, skin .. ": only the once")
        equal(bad.DebuffBorder.alpha, 0, skin .. ": and the skin leaves it alone from then")
        thick = false
        Tweaks:RefreshAuras()
        equal(made.shown, true, skin .. ": Thick Aura Borders off: the skin is back")
        equal(bad.DebuffBorder.alpha, 0, skin .. ": over the game's border")
    end
    settings.rougeButtonTheme = "none"
    Tweaks:RefreshAuras()
    equal(bad.DebuffBorder.alpha, 1, "skin off: the game's border stays")
    _G.DebuffFrame.auraFrames, E.modules.AuraStyle = {}, nil
end

-- 7. Auto Ready Check.
settings.rougeAutoReady = true
Fire("READY_CHECK", "party1")
equal(confirmed, 1, "someone else's ready check: accepted")
Fire("READY_CHECK", "player")
equal(confirmed, 1, "your own: left alone")

print("RougeUI tweak checks passed: " .. checks .. " assertions.")
