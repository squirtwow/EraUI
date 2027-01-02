local _, EraUI = ...

-- RougeUI Inspired's tweaks (/era > Appearance > RougeUI Inspired, each its
-- own option, all off by default): RougeUI's small extras outside the unit
-- frames, ported for Forever with xyzkang's permission (29 Dec 2026). They
-- work with or without RougeUI Inspired Frames.
--   Hide Elements: portrait combat text, raid group titles, pet bar text,
--     the stance bar, target of target debuffs, raid role icons.
--   Action Bars (the game's own bars): RougeUI's skins (RougeUI, ModUI,
--     Minimalist, Lorti) with a border brightness, on the action, vehicle,
--     pet and stance buttons, the bag buttons, the cast bars' spell icons and
--     your buffs and debuffs (a debuff's border keeps its type's colour);
--     range and mana colours on the icons, a spinning star on each press,
--     casting on key down (the game's setting).
--   Auras (your own buffs and debuffs): timers with no space ("1s"), no
--     fading as they run out, no timers at all (for a cooldown-count addon);
--     the target's and focus's auras bigger or smaller; magic buffs you can
--     purge marked on an enemy target (out of a fight: the game hides auras
--     in one).
--   Misc: a class-coloured battleground scoreboard, ready checks accepted for
--     you, the spell queue window set from your latency, arena numbers on
--     enemy nameplates.
-- Only cosmetic setters on the game's pieces (alpha, colour, texture, scale,
-- text), post-hooks through Look, game settings through pcall and put back
-- when an option goes off. Anything that touches a protected frame waits out
-- a fight. Nothing of the game's is written on: EraUI's own pieces for a
-- game button live in this file's weak tables.
local Tweaks = {}
EraUI:RegisterModule("RougeTweaks", Tweaks)

local MEDIA = "Interface\\AddOns\\EraUI\\Media\\RougeUI\\"
local BUTTON_ROWS = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton",
    "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button", "PetActionButton", "StanceButton",
    "OverrideActionBarButton" }
-- The skins' art: a button's border, and a debuff's (tinted by its type).
local THEMES = { lorti = "gloss", roug = "rouge", modern = "exp", mod = "mod" }
local DEBUFF_ART = { lorti = "gloss2", roug = "debuff", modern = "expdebuff", mod = "modd" }
local SHADOW = { edgeFile = MEDIA .. "outer_shadow", edgeSize = 6, insets = { left = 6, right = 6, top = 6, bottom = 6 } }
local OUT_OF_RANGE, NO_MANA, UNUSABLE = { 0.8, 0.1, 0.1 }, { 0.1, 0.3, 1 }, { 0.4, 0.4, 0.4 }

local Look = EraUI.Look
local function Weak() return setmetatable({}, { __mode = "k" }) end
local faded = Weak()    -- a game region this file faded: true
local themed = Weak()   -- a game button: { border, shadow } of EraUI's own
local stars = Weak()    -- a game button: EraUI's spinning star { frame, play }
local ranged = Weak()   -- a game button: true while out of range
local auraHooked = Weak()
local marked = Weak()   -- a target aura's Stealable this file showed

-- An option's value (its default with EraUI switched off). The groups' rows
-- in /era only open and close; they switch nothing.
local DEFAULTS = { rougeButtonTheme = "none", rougeButtonBrightness = 100, rougeTargetAuraSize = 100, rougeMenuDarkness = 0 }
local function Get(key)
    if EraUI:GetSetting("enabled") == false then return DEFAULTS[key] end
    return EraUI:GetSetting(key)
end
local function On(key) return Get(key) == true end
local function Secret(value) return issecretvalue and issecretvalue(value) or false end
local function InFight() return InCombatLockdown and InCombatLockdown() end
local function Path(root, ...)
    local node = root
    for i = 1, select("#", ...) do
        if type(node) ~= "table" then return nil end
        node = node[select(i, ...)]
    end
    return node
end

-- A region faded while wanted, and put back only if this file faded it.
local function Fade(region, wanted)
    if type(region) ~= "table" or not region.SetAlpha then return end
    if wanted then
        region:SetAlpha(0)
        faded[region] = true
    elseif faded[region] then
        region:SetAlpha(1)
        faded[region] = nil
    end
end

local function Buttons()
    local list = {}
    for _, row in ipairs(BUTTON_ROWS) do
        for i = 1, 12 do
            local button = _G[row .. i]
            if type(button) == "table" and button.GetObjectType then list[#list + 1] = button end
        end
    end
    return list
end

---------------------------------------------------------------------------
-- Hide Elements
---------------------------------------------------------------------------

local function HitIndicators()
    return { Path(PlayerFrame, "PlayerFrameContent", "PlayerFrameContentMain", "HitIndicator"), _G.PlayerHitIndicator,
        Path(PetFrame, "HitIndicator"), _G.PetHitIndicator }
end

local function GroupTitles()
    local list = { _G.CompactPartyFrameTitle, Path(_G.CompactPartyFrame, "title") }
    for i = 1, 8 do
        list[#list + 1] = _G["CompactRaidGroup" .. i .. "Title"]
        list[#list + 1] = Path(_G["CompactRaidGroup" .. i], "title")
    end
    return list
end

local function PetTexts()
    local list = {}
    for _, name in ipairs({ "PetFrameHealthBarText", "PetFrameHealthBarTextLeft", "PetFrameHealthBarTextRight",
        "PetFrameManaBarText", "PetFrameManaBarTextLeft", "PetFrameManaBarTextRight" }) do
        list[#list + 1] = _G[name]
    end
    for _, bar in ipairs({ Path(PetFrame, "healthbar") or false, Path(PetFrame, "manabar") or false }) do
        if bar then
            list[#list + 1] = bar.TextString
            list[#list + 1] = bar.LeftText
            list[#list + 1] = bar.RightText
        end
    end
    return list
end

local function ToTDebuffs()
    local list = {}
    for i = 1, 4 do
        list[#list + 1] = _G["TargetFrameToTDebuff" .. i]
        list[#list + 1] = _G["FocusFrameToTDebuff" .. i]
    end
    return list
end

-- The stance bar: faded, and (out of a fight) its buttons no longer take the
-- mouse, so nothing invisible is clicked.
local stanceMouse = Weak()
local function Stance(wanted)
    Fade(_G.StanceBar, wanted)
    if InFight() then return end
    for i = 1, 10 do
        local button = _G["StanceButton" .. i]
        if type(button) == "table" and button.EnableMouse then
            if wanted then
                button:EnableMouse(false)
                stanceMouse[button] = true
            elseif stanceMouse[button] then
                button:EnableMouse(true)
                stanceMouse[button] = nil
            end
        end
    end
end

-- Raid frames' role icons: after the game shows or hides one.
local function AfterRoleIcon(frame)
    local icon = type(frame) == "table" and frame.roleIcon
    Fade(icon, On("rougeHideRoleIcons"))
end

local function HideElements()
    local each = function(list, wanted) for _, region in pairs(list) do Fade(region, wanted) end end
    each(HitIndicators(), On("rougeHideHitText"))
    each(GroupTitles(), On("rougeHideGroupText"))
    each(PetTexts(), On("rougeHidePetText"))
    each(ToTDebuffs(), On("rougeHideToTDebuffs"))
    Stance(On("rougeHideStance"))
    if On("rougeHideRoleIcons") then Look.HookGlobal("CompactUnitFrame_UpdateRoleIcon", AfterRoleIcon, "rouge") end
    if On("rougeHideGroupText") then
        Look.HookGlobal("CompactRaidGroup_InitializeForGroup", function() each(GroupTitles(), On("rougeHideGroupText")) end, "rouge")
    end
end

---------------------------------------------------------------------------
-- Action Bars
---------------------------------------------------------------------------

local function Theme()
    local theme = Get("rougeButtonTheme")
    return THEMES[theme] and theme or nil
end

local function Brightness()
    local value = tonumber(Get("rougeButtonBrightness"))
    if not value or value ~= value then return 1 end
    return math.max(0, math.min(100, value)) / 100
end

local function Icon(button)
    local name = button.GetName and button:GetName()
    return button.icon or button.Icon or (name and _G[name .. "Icon"])
end

-- One slot in the skin: a border of EraUI's (on owner, round anchor), the
-- game's frame art (normal) faded, the icon's edge cropped; RougeUI and
-- Lorti add a soft shadow. debuff: the debuff art in its type's colour, the
-- game's border faded under it. While the game hides the type (in a fight) the
-- game's own border shows instead: it always has the right colour.
local function DressSlot(owner, theme, info)
    local own = themed[owner]
    local anchor, icon, normal = info.anchor or owner, info.icon, info.normal
    if not theme then
        if own then
            own.border:Hide()
            if own.shadow then own.shadow:Hide() end
            if icon and icon.SetTexCoord then icon:SetTexCoord(0, 1, 0, 1) end
            Fade(normal, false)
            Fade(info.gameBorder, false)
            themed[owner] = nil
        end
        return
    end
    if not own then
        own = { border = owner:CreateTexture(nil, "OVERLAY", nil, 1) }
        themed[owner] = own
    end
    own.border:SetTexture(MEDIA .. (info.debuff and DEBUFF_ART[theme] or THEMES[theme]))
    own.border:SetTexCoord(0, 1, 0, 1)
    own.border:ClearAllPoints()
    if theme == "lorti" then
        own.border:SetAllPoints(anchor)
    elseif theme == "mod" then
        own.border:SetPoint("TOPLEFT", anchor, "TOPLEFT", -2, 2)
        own.border:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 2, -2)
    else
        own.border:SetPoint("TOPLEFT", anchor, "TOPLEFT", -1, 1)
        own.border:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 1, -1)
    end
    local known = true
    if info.debuff then
        local auras = EraUI.modules.AuraStyle
        local r, g, b
        if auras and auras.TypeColour then r, g, b = auras.TypeColour(owner) end
        if r then own.border:SetVertexColor(r, g, b) end
        known = r ~= nil
        Fade(info.gameBorder, known)
    else
        local bright = Brightness()
        own.border:SetVertexColor(bright, bright, bright)
    end
    own.border:SetShown(known and (not info.follow or (icon and icon:IsShown())) or false)
    Fade(normal, true)
    if icon and icon.SetTexCoord then
        if theme == "lorti" then icon:SetTexCoord(0.1, 0.9, 0.1, 0.9) else icon:SetTexCoord(0.06, 0.94, 0.06, 0.94) end
    end
    if (theme == "lorti" or theme == "roug") and not info.noShadow then
        if not own.shadow then
            own.shadow = CreateFrame("Frame", nil, owner, BackdropTemplateMixin and "BackdropTemplate" or nil)
            own.shadow:EnableMouse(false)
            own.shadow:SetPoint("TOPLEFT", anchor, "TOPLEFT", -4, 4)
            own.shadow:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 4, -4)
            if own.shadow.SetBackdrop then
                own.shadow:SetBackdrop(SHADOW)
                own.shadow:SetBackdropBorderColor(0.05, 0.05, 0.05)
            end
        end
        own.shadow:SetFrameLevel(math.max(owner:GetFrameLevel() - 1, 0))
        own.shadow:Show()
    elseif own.shadow then
        own.shadow:Hide()
    end
end

local function DressButton(button, theme)
    DressSlot(button, theme, { icon = Icon(button), normal = button.GetNormalTexture and button:GetNormalTexture() })
end

-- The bag bar's buttons.
local function BagButtons()
    local list = { _G.MainMenuBarBackpackButton }
    for i = 0, 3 do list[#list + 1] = _G["CharacterBag" .. i .. "Slot"] end
    return list
end

-- The cast bars' spell icons: the border follows the icon, shown or hidden.
local castHooked = Weak()
local function CastIcons()
    local theme = Theme()
    for _, bar in ipairs({ _G.PlayerCastingBarFrame or false, _G.TargetFrameSpellBar or false, _G.FocusFrameSpellBar or false }) do
        local icon = bar and bar.Icon
        if icon and icon.IsShown then
            DressSlot(bar, theme, { icon = icon, anchor = icon, follow = true, noShadow = true })
            if theme and not castHooked[icon] then
                castHooked[icon] = true
                local function Follow() if themed[bar] then themed[bar].border:SetShown(icon:IsShown()) end end
                Look.Hook(icon, "Show", Follow, "rouge")
                Look.Hook(icon, "Hide", Follow, "rouge")
                Look.Hook(icon, "SetShown", Follow, "rouge")
            end
        end
    end
end

-- Your buffs and debuffs (aura buttons appear in fights too; they're not
-- protected, so this runs at once).
local function SkinAuras()
    local theme = Theme()
    -- Classic Debuff Borders draws the debuffs' borders itself.
    local auras = EraUI.modules.AuraStyle
    local classic = auras and auras.ClassicDebuffs and auras.ClassicDebuffs()
    -- Thick Aura Borders draws them all: a skin's on top would be a second
    -- border inside it (Squirt, 2 Jan 2027).
    local thick = auras and auras.ThickAuras and auras.ThickAuras()
    local undressed = false
    for _, row in ipairs({ BuffFrame or false, DebuffFrame or false }) do
        local skin = not thick and not (classic and row == DebuffFrame) and theme or nil
        for _, button in ipairs(row and row.auraFrames or {}) do
            local icon = button.Icon or button.icon
            if icon then
                -- A slot the game keeps ready with no aura in it (no icon
                -- file) gets no border: it would show as an empty square.
                local file = icon.GetTexture and icon:GetTexture()
                local empty = not Secret(file) and (file == nil or file == "" or file == 0)
                if thick and themed[button] then undressed = true end
                DressSlot(button, not empty and skin or nil, { icon = icon, anchor = icon, debuff = row == DebuffFrame,
                    gameBorder = row == DebuffFrame and (button.DebuffBorder or button.Border) or nil })
            end
        end
    end
    -- The skin gave back the icon's crop and the game's border, which the
    -- thick borders had set: once more over them.
    if undressed and auras.RefreshBorders then auras:RefreshBorders() end
end

local function ThemeButtons()
    SkinAuras()
    CastIcons()
    if InFight() then
        Tweaks.waiting = true
        return
    end
    local theme = Theme()
    for _, button in ipairs(Buttons()) do DressButton(button, theme) end
    for _, button in ipairs(BagButtons()) do
        if type(button) == "table" and button.GetObjectType then
            local name = button.GetName and button:GetName()
            DressSlot(button, theme, { icon = button.icon or (name and _G[name .. "IconTexture"]),
                normal = button.GetNormalTexture and button:GetNormalTexture() })
        end
    end
end

-- The menu bar's buttons darker (Menu Darkness, 0 to 100) and greyed (Grey
-- Menu Icons): their faces' colour only, given again after the game or
-- EraUI's Classic bar dresses them.
local MICRO_FALLBACK = { "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "PlayerSpellsMicroButton",
    "ProfessionMicroButton", "AchievementMicroButton", "QuestLogMicroButton", "GuildMicroButton", "LFDMicroButton",
    "CollectionsMicroButton", "EJMicroButton", "HousingMicroButton", "HelpMicroButton", "StoreMicroButton", "MainMenuMicroButton",
    "EraUIClassicWorldMapMicroButton", "EraUIClassicHelpMicroButton" }
local menuTinted = Weak() -- a menu button this file tinted: true
local function MicroButtons()
    local names, list = {}, {}
    for called in pairs(Look.MICRO_SHEETS or {}) do names[called] = true end
    for _, called in ipairs(MICRO_FALLBACK) do names[called] = true end
    for called in pairs(names) do
        local micro = _G[called]
        if type(micro) == "table" and micro.GetNormalTexture then list[#list + 1] = micro end
    end
    return list
end

local function TintMenu(micro)
    if type(micro) ~= "table" or not micro.GetNormalTexture then return end
    local value = tonumber(Get("rougeMenuDarkness"))
    local dark = (value and value == value) and math.max(0, math.min(100, value)) or 0
    local grey = On("rougeMenuGrey")
    if dark == 0 and not grey and not menuTinted[micro] then return end
    local shade = 1 - dark / 100 * 0.85
    -- The character button's own picture of you goes with it.
    for _, face in ipairs({ micro:GetNormalTexture() or false, micro:GetPushedTexture() or false, micro:GetDisabledTexture() or false,
        micro.Portrait or false }) do
        if face then
            face:SetVertexColor(shade, shade, shade)
            if face.SetDesaturated then face:SetDesaturated(grey) end
        end
    end
    menuTinted[micro] = (dark > 0 or grey) or nil
end

local function MenuButtons()
    local want = (tonumber(Get("rougeMenuDarkness")) or 0) > 0 or On("rougeMenuGrey")
    for _, micro in ipairs(MicroButtons()) do
        if want then
            for _, method in ipairs({ "SetNormal", "SetPushed", "UpdateMicroButton" }) do
                if type(rawget(micro, method)) == "function" then Look.Hook(micro, method, TintMenu, "rouge") end
            end
            Look.Hook(micro, "SetNormalAtlas", TintMenu, "rouge")
            Look.Hook(micro, "SetPushedAtlas", TintMenu, "rouge")
        end
        TintMenu(micro)
    end
end

-- Range and mana colours on the icon: red out of range, blue out of mana,
-- grey unusable, as the game says after each of its own updates.
local function Recolour(button)
    if not On("rougeRangeColour") then return end
    local icon, action = Icon(button), button.action
    if not icon or type(action) ~= "number" then return end
    local usable, noMana = IsUsableAction(action)
    if Secret(usable) or Secret(noMana) then return end
    local colour
    if ranged[button] then
        colour = OUT_OF_RANGE
    elseif noMana then
        colour = NO_MANA
    elseif not usable then
        colour = UNUSABLE
    end
    if colour then icon:SetVertexColor(colour[1], colour[2], colour[3]) else icon:SetVertexColor(1, 1, 1) end
end

local function AfterRange(button, checksRange, inRange)
    if type(button) ~= "table" then return end
    if Secret(checksRange) or Secret(inRange) then return end
    ranged[button] = (checksRange and inRange == false) or nil
    Recolour(button)
end

local function RangeColours()
    if not On("rougeRangeColour") then return end
    Look.HookGlobal("ActionButton_UpdateRangeIndicator", AfterRange, "rouge")
    for _, button in ipairs(Buttons()) do Look.Hook(button, "UpdateUsable", Recolour, "rouge") end
end

-- A spinning star on each press, keys and clicks (the game sets a button's
-- state to pushed on its key going down).
local function Star(button)
    local star = stars[button]
    if star then return star end
    local frame = CreateFrame("Frame", nil, button)
    frame:EnableMouse(false)
    frame:SetFrameStrata("TOOLTIP")
    frame:SetAllPoints(button)
    local texture = frame:CreateTexture(nil, "OVERLAY", nil, 7)
    texture:SetTexture("Interface\\Cooldown\\star4")
    texture:SetAlpha(0)
    texture:SetAllPoints(frame)
    texture:SetBlendMode("ADD")
    local play = texture:CreateAnimationGroup()
    local appear = play:CreateAnimation("Alpha")
    appear:SetFromAlpha(0); appear:SetToAlpha(1); appear:SetDuration(0); appear:SetOrder(1)
    local grow = play:CreateAnimation("Scale")
    grow:SetScale(1.5, 1.5); grow:SetDuration(0); grow:SetOrder(1)
    local shrink = play:CreateAnimation("Scale")
    shrink:SetScale(0, 0); shrink:SetDuration(0.3); shrink:SetOrder(2)
    local spin = play:CreateAnimation("Rotation")
    spin:SetDegrees(90); spin:SetDuration(0.3); spin:SetOrder(2)
    star = { frame = frame, play = play }
    stars[button] = star
    return star
end

local function Press(button)
    if not On("rougeKeyPress") or type(button) ~= "table" or not button:IsVisible() then return end
    local star = Star(button)
    star.play:Stop()
    star.play:Play()
end

local function AfterButtonState(button, state)
    if state == "PUSHED" then Press(button) end
end

local function KeyPresses()
    if not On("rougeKeyPress") then return end
    for _, button in ipairs(Buttons()) do
        Look.Hook(button, "SetButtonState", AfterButtonState, "rouge")
        Look.HookScript(button, "OnMouseDown", Press, "rouge")
    end
end

---------------------------------------------------------------------------
-- The game's settings (Cast on Key Down, Auto Spell Queue): set while on,
-- the value from before put back when off. Out of a fight only.
---------------------------------------------------------------------------

local function ReadCVar(name)
    if not (C_CVar and C_CVar.GetCVar) then return nil end
    local ok, value = pcall(C_CVar.GetCVar, name)
    if ok and not Secret(value) then return value end
end

local function WriteCVar(name, value)
    if not (C_CVar and C_CVar.SetCVar) or InFight() then return false end
    return pcall(C_CVar.SetCVar, name, tostring(value)) == true
end

local function Hold(option, name, value)
    EraUIDB = EraUIDB or {}
    local saved = "rougeBefore_" .. name
    if On(option) then
        if EraUIDB[saved] == nil then EraUIDB[saved] = ReadCVar(name) or false end
        WriteCVar(name, value)
    elseif EraUIDB[saved] ~= nil then
        if EraUIDB[saved] ~= false then WriteCVar(name, EraUIDB[saved]) end
        if not InFight() then EraUIDB[saved] = nil end
    end
end

-- RougeUI's numbers: 200 ms over your latency for a rogue, 250 for the rest.
local function QueueWindow()
    local _, _, home, world = GetNetStats()
    if Secret(home) or Secret(world) then return nil end
    local latency = math.max(tonumber(home) or 0, tonumber(world) or 0)
    if latency <= 0 then return nil end
    local _, class = UnitClass("player")
    return math.min(400, (class == "ROGUE" and 200 or 250) + latency)
end

local function GameSettings()
    Hold("rougeKeyDown", "ActionButtonUseKeyDown", 1)
    local window = QueueWindow()
    if window or not On("rougeSpellQueue") then Hold("rougeSpellQueue", "SpellQueueWindow", window or 400) end
end

---------------------------------------------------------------------------
-- Auras
---------------------------------------------------------------------------

local function AuraButtons()
    local list = {}
    for _, row in ipairs({ BuffFrame or false, DebuffFrame or false }) do
        for _, button in ipairs(row and row.auraFrames or {}) do list[#list + 1] = button end
    end
    return list
end

local trimming = false
local function AfterDuration(button)
    local duration = type(button) == "table" and button.Duration
    if not duration or not duration.GetText then return end
    Fade(duration, On("rougeAuraHideTimers"))
    -- Clock Timers (2026-12-30): a minute or more as 1:23 (or 1:02:03),
    -- from the seconds the game just gave its update; under a minute stays.
    if not trimming and On("rougeAuraClock") then
        local left = button.eraTimeLeft
        if not Secret(left) and type(left) == "number" and left >= 60 then
            local whole = math.floor(left)
            local text = whole >= 3600 and string.format("%d:%02d:%02d", math.floor(whole / 3600), math.floor(whole % 3600 / 60), whole % 60)
                or string.format("%d:%02d", math.floor(whole / 60), whole % 60)
            trimming = true
            duration:SetText(text)
            trimming = false
            return
        end
    end
    if trimming or not On("rougeAuraTimeGap") then return end
    local text = duration:GetText()
    if Secret(text) or type(text) ~= "string" or not text:find(" ", 1, true) then return end
    trimming = true
    duration:SetText((text:gsub(" ", "")))
    trimming = false
end

local settingAlpha = false
local function AfterAlpha(button, alpha)
    if settingAlpha or not On("rougeAuraNoFade") or Secret(alpha) or alpha == 1 or alpha == 0 then return end
    settingAlpha = true
    button:SetAlpha(1)
    settingAlpha = false
end

local function HookAura(button)
    if auraHooked[button] then return end
    auraHooked[button] = true
    Look.Hook(button, "UpdateDuration", function(self, timeLeft)
        self.eraTimeLeft = timeLeft
        AfterDuration(self)
    end, "rouge")
    Look.Hook(button, "SetAlpha", AfterAlpha, "rouge")
    -- The game writes the time straight onto its text too: after each write.
    local duration = button.Duration
    if duration then
        local function Again() AfterDuration(button) end
        Look.Hook(duration, "SetText", Again, "rouge")
        Look.Hook(duration, "SetFormattedText", Again, "rouge")
    end
end

local function Auras()
    local any = On("rougeAuraTimeGap") or On("rougeAuraNoFade") or On("rougeAuraHideTimers") or On("rougeAuraClock")
    for _, button in ipairs(AuraButtons()) do
        if any then HookAura(button) end
        if auraHooked[button] then
            AfterDuration(button)
            if not On("rougeAuraNoFade") then
                -- leave the game's own fading to its next update
            elseif button.SetAlpha then
                settingAlpha = true; button:SetAlpha(1); settingAlpha = false
            end
        end
    end
    if any or Theme() then
        for _, row in ipairs({ BuffFrame or false, DebuffFrame or false }) do
            if row then Look.Hook(row, "UpdateAuraButtons", function() Tweaks:RefreshAuras() end, "rouge") end
        end
    end
end

function Tweaks:RefreshAuras()
    SkinAuras()
    for _, button in ipairs(AuraButtons()) do
        if On("rougeAuraTimeGap") or On("rougeAuraNoFade") or On("rougeAuraHideTimers") or On("rougeAuraClock") then HookAura(button) end
        if auraHooked[button] then AfterDuration(button) end
    end
end

-- The target's and focus's aura rows bigger or smaller (Target Aura Size).
local scaled = Weak()
local function AuraSize()
    if InFight() then
        Tweaks.waiting = true
        return
    end
    local value = tonumber(Get("rougeTargetAuraSize"))
    local size = (value and value == value) and math.max(60, math.min(160, value)) / 100 or 1
    for _, frame in ipairs({ TargetFrame or false, FocusFrame or false }) do
        local fine, row = Look.Ask(frame, "GetAuraContainer")
        if fine and type(row) == "table" and row.SetScale then
            if size ~= 1 then
                row:SetScale(size)
                scaled[row] = true
            elseif scaled[row] then
                row:SetScale(1)
                scaled[row] = nil
            end
        end
    end
end

-- Magic buffs you can purge, marked on an enemy target (Dispellable Buffs).
local PURGERS = { PRIEST = true, SHAMAN = true, WARLOCK = true }
local function CanPurge()
    local _, class = UnitClass("player")
    return not Secret(class) and PURGERS[class] == true
end

local function TargetAuras(frame)
    local pools = type(frame) == "table" and frame.auraPools
    local list = {}
    if type(pools) == "table" and type(pools.EnumerateActive) == "function" then
        for button in pools:EnumerateActive() do list[#list + 1] = button end
    end
    return list
end

local function MarkDispellable(frame)
    local wanted = On("rougeDispellable") and CanPurge() and not InFight()
    local unit = type(frame) == "table" and frame.unit or "target"
    local enemy = wanted and UnitCanAttack("player", unit)
    if Secret(enemy) then return end
    for _, button in ipairs(TargetAuras(frame)) do
        local steal = button.Stealable
        if steal and steal.SetShown then
            local show = false
            if enemy and button.auraInstanceID and C_UnitAuras and C_UnitAuras.GetAuraDataByAuraInstanceID then
                local ok, data = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, unit, button.auraInstanceID)
                local dispel = ok and type(data) == "table" and data.dispelName
                show = not Secret(dispel) and dispel == "Magic" and data.isHelpful == true
            end
            if show then
                steal:SetShown(true)
                marked[steal] = true
            elseif marked[steal] then
                steal:SetShown(false)
                marked[steal] = nil
            end
        end
    end
end

local function Dispellable()
    if not On("rougeDispellable") then return end
    for _, frame in ipairs({ TargetFrame or false, FocusFrame or false }) do
        if frame then Look.Hook(frame, "UpdateAuras", MarkDispellable, "rouge") end
    end
end

---------------------------------------------------------------------------
-- Misc
---------------------------------------------------------------------------

-- The battleground scoreboard's names in their class colour.
-- During a match the game hides every player's class (and name) on the
-- scoreboard: then a name of EraUI's own, in a frame of its own on the row,
-- takes the hidden name and the game's colour for the hidden class, and the
-- game's name is faded under it (the game's name is never given a hidden
-- value). scoreCopies[row] = the copy. (2026-12-30)
local scoreCopies = setmetatable({}, { __mode = "k" })

local function Uncopy(row, label)
    local copy = scoreCopies[row]
    if copy and copy:IsShown() then
        copy:Hide()
        if label then label:SetAlpha(1) end
    end
end

local function CopyName(row, label, class)
    if not (C_ClassColor and C_ClassColor.GetClassColor) then return false end
    local ok, colour = pcall(C_ClassColor.GetClassColor, class)
    if not ok or type(colour) ~= "table" then return false end
    local copy = scoreCopies[row]
    if not copy then
        local holder = CreateFrame("Frame", nil, row)
        holder:SetAllPoints(row)
        holder:EnableMouse(false)
        copy = holder:CreateFontString(nil, "OVERLAY")
        copy:SetWordWrap(false)
        scoreCopies[row] = copy
    end
    local object = label:GetFontObject()
    if object then copy:SetFontObject(object) end
    local font, size, flags = label:GetFont()
    if font then copy:SetFont(font, size, flags) end
    copy:SetJustifyH(label:GetJustifyH() or "LEFT")
    copy:ClearAllPoints()
    copy:SetAllPoints(label)
    copy:SetText(label:GetText())
    if not pcall(copy.SetTextColor, copy, colour.r, colour.g, colour.b) then return false end
    copy:Show()
    label:SetAlpha(0)
    return true
end

-- Forever's scoreboard is the match scoreboard (Blizzard_PVPMatch): each name
-- is a cell filled by PVPCellNameMixin:Populate with the row's data, class
-- token included (hidden during a match). Post-hooked: a readable class
-- colours the name, a hidden one goes on the copy above.
local function ScoreName(cell, rowData)
    local label = type(cell) == "table" and cell.text
    if not label then return end
    if not On("rougeScoreboard") or type(rowData) ~= "table" then Uncopy(cell, label) return end
    local class = rowData.classToken
    if Secret(class) then
        if not CopyName(cell, label, class) then Uncopy(cell, label) end
        return
    end
    Uncopy(cell, label)
    local colour = type(class) == "string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if colour then label:SetTextColor(colour.r, colour.g, colour.b) end
end

local scoreWatch
local function HookMatchScoreboard()
    if PVPCellNameMixin then
        Look.Hook(PVPCellNameMixin, "Populate", ScoreName, "rouge")
        return
    end
    if scoreWatch then return end
    scoreWatch = CreateFrame("Frame")
    scoreWatch:RegisterEvent("ADDON_LOADED")
    scoreWatch:SetScript("OnEvent", function(self, _, name)
        if name ~= "Blizzard_PVPMatch" or not PVPCellNameMixin then return end
        self:UnregisterAllEvents()
        Look.Hook(PVPCellNameMixin, "Populate", ScoreName, "rouge")
    end)
end

local function ColourScoreboard()
    if not On("rougeScoreboard") or not GetBattlefieldScore then
        for row in pairs(scoreCopies) do Uncopy(row, Path(row, "name", "text")) end
        return
    end
    for i = 1, 80 do
        local row = _G["WorldStateScoreButton" .. i]
        local label = row and Path(row, "name", "text")
        if not row then break end
        if label and row.index then
            local class = select(10, GetBattlefieldScore(row.index))
            if not (Secret(class) and CopyName(row, label, class)) then Uncopy(row, label) end
            local text = label:GetText()
            local colour = not Secret(class) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
            if colour and not Secret(text) and type(text) == "string" and text ~= "" and not text:find("|c", 1, true) then
                label:SetText(("|cff%02x%02x%02x%s|r"):format(colour.r * 255, colour.g * 255, colour.b * 255, text))
            end
        end
    end
end

-- Arena numbers ("arena2") over enemy nameplates' names.
local function AfterPlateName(frame)
    if not On("rougeArenaNumbers") or type(frame) ~= "table" or not frame.name or not frame.unit then return end
    local arena = IsActiveBattlefieldArena and IsActiveBattlefieldArena()
    if Secret(arena) or not arena then return end
    local unit = frame.unit
    if type(unit) ~= "string" or not unit:find("^nameplate") then return end
    for i = 1, 5 do
        local same = UnitIsUnit(unit, "arena" .. i)
        if not Secret(same) and same then
            frame.name:SetText("arena" .. i)
            return
        end
    end
end

local function OnEvent(_, event, ...)
    if event == "READY_CHECK" then
        local starter = ...
        if On("rougeAutoReady") and ConfirmReadyCheck then
            local mine = starter and UnitIsUnit(starter, "player")
            if not Secret(mine) and not mine then pcall(ConfirmReadyCheck, 1) end
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if Tweaks.waiting then
            Tweaks.waiting = false
            Tweaks:Refresh()
        end
    else
        Tweaks:Refresh()
    end
end

---------------------------------------------------------------------------
-- Follows the options
---------------------------------------------------------------------------

function Tweaks:Refresh()
    if not self.events then
        self.events = CreateFrame("Frame")
        self.events:SetScript("OnEvent", OnEvent)
        for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "READY_CHECK", "PLAYER_REGEN_ENABLED",
            "UPDATE_SHAPESHIFT_FORMS", "GROUP_ROSTER_UPDATE" }) do
            pcall(self.events.RegisterEvent, self.events, event)
        end
    end
    HideElements()
    ThemeButtons()
    MenuButtons()
    RangeColours()
    KeyPresses()
    GameSettings()
    Auras()
    AuraSize()
    Dispellable()
    if On("rougeScoreboard") then
        Look.HookGlobal("WorldStateScoreFrame_Update", ColourScoreboard, "rouge")
        HookMatchScoreboard()
    end
    if On("rougeArenaNumbers") then Look.HookGlobal("CompactUnitFrame_UpdateName", AfterPlateName, "rouge") end
end

function Tweaks:Initialize()
    self:Refresh()
end
