-- RougeUI Inspired Frames (/era > Appearance > RougeUI Inspired, "rougeFrames",
-- off by default): the player, target and focus frames in RougeUI's own
-- frame art, tinted dark: "Thick" (thick black edges, a tall health bar, the
-- level circle, a gold dragon for elites) or "Asuri" (a metal ring, the name
-- above slim bars, a chain round elites). Short numbers (19.8K) and
-- class-coloured health on top, and RougeUI's unit frame extras, each its
-- own option (off by default): class-coloured names, a class ring round a
-- player target's portrait, a class-coloured name plate, your own frame as
-- an elite, health by reaction, number sizes and font, the shield's
-- opacity, a power colour of your own, combat swords by the target, energy
-- and mana ticks on your power bar, and numbers on the party frames. The art
-- files in Media\RougeUI are xyzkang's, from RougeUI, added with their
-- permission (29 Dec 2026).
--
-- RougeUI's frames are drop-in replacements for the 1.x target frame art, so
-- this is a dress over the Classic one, in Thick Frames' place: the Classic
-- files lay the frame out as ever (portrait, banner, level spot), and while
-- this is on UF.Thick() (Look/UnitKit.lua) hands them this table instead of
-- Thick Frames', so every Classic pass and keeper calls it the same way
-- (Player, Target, KeepPlayer, KeepTarget, Off, Want, Worn). It swaps the art
-- file and moves the bars into the art's slots. Pet, target of target and
-- party frames keep the Classic dress. Everything it keeps about a game
-- frame lives in this file's weak tables, never on the frame. Anything moved
-- in a fight is EraUI's own and free of the game's frames (the tick spark);
-- the rest is placed at a dress, out of fights, and only shown, hidden or
-- coloured by the keepers.
local _, EraUI = ...
local ns = EraUI.Classic
local Look = EraUI.Look
local UF = Look.UF

local Ring = {}
UF.Ring = Ring

local MEDIA = "Interface\\AddOns\\EraUI\\Media\\RougeUI\\"
-- Text Size is the name's, 8 to 16, kept as text ("9"); up to 1.12.0 it was one
-- of these three words, which still count. The level is one smaller.
local TEXT_SIZES = { small = 11, medium = 13, large = 15 }
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local NARROW = "Fonts\\ARIALN.TTF"
local SPARK = "Interface\\CastingBar\\UI-CastingBar-Spark"
local PLATE_FILL = "Interface\\TargetingFrame\\UI-StatusBar"
local TICK = 2 -- seconds between energy and mana ticks

-- The art's slots, in frame units (the art is drawn 1:1 by the Classic
-- dress): each bar's top and height, and how far the name sits above the
-- health bar. x and width stay the Classic ones.
local STYLES = {
    thick = { health = { -27, 26 }, power = { -55, 11 }, nameGap = 3 },
    asuri = { health = { -39, 16 }, power = { -58, 10 }, nameGap = 5 },
    -- Classic: the game's 1.x frame art, darkened, the bars in its own slots.
    classic = { health = { -45, 12 }, power = { -56, 12 }, nameGap = 4 },
}
local BAR_X = { player = 87, target = 27, focus = 27 }
-- The art for each kind of unit; elites keep their gold (no tint).
local THICK = { elite = "Thick-Elite", worldboss = "Thick-Elite", rare = "Thick-Rare", rareelite = "Thick-RareElite" }
-- Classic's art: the game's own files, or RougeUI's level-less copies with Level off.
local CLASSIC = { elite = "targetingElite", worldboss = "targetingElite", rare = "targetingRare", rareelite = "targetingRareElite" }
local CLASSIC_NOLEVEL = { elite = "UI-TargetingFrame-Elite", worldboss = "UI-TargetingFrame-Elite", rare = "UI-TargetingFrame-Rare", rareelite = "UI-TargetingFrame-Rare-Elite" }
local CHAINS = { elite = "ChainAsuriGold", worldboss = "ChainAsuriGold", rare = "ChainAsuri", rareelite = "ChainAsuri" }
-- The level's spot on the Classic frame (Look/UnitPlayer.lua, UnitTarget.lua).
local LEVEL_SPOT = { player = { 36, -71 }, target = { 198, -71 }, focus = { 198, -71 } }
-- Health by reaction (RougeUI's): hostile, neutral, friendly.
local HOSTILE, NEUTRAL, FRIENDLY = { 1, 0, 0 }, { 1, 1, 0 }, { 0, 1, 0 }

local worn = Look.Weak()  -- game frame: "player", "target" or "focus" while this dress is on it
local parts = Look.Weak() -- game frame: EraUI's own pieces for it
local texts = Look.Weak() -- EraUI's bar: its short-number text

local function Setting(key) return UF.Setting(key) end
local function StyleName()
    local style = Setting("rougeFramesBars")
    return (style == "asuri" or style == "classic") and style or "thick"
end
local function Style() return STYLES[StyleName()] end
-- EraUI's own numbers, Short or Full (the game's own are hidden under them).
local function OwnNumbers() return Setting("rougeFramesNumbers") ~= "game" end
local function Plate() return Setting("rougeFramesName") == "plate" end
local function NameSize()
    local saved = Setting("rougeFramesText")
    local size = TEXT_SIZES[saved] or tonumber(saved)
    if not size or size ~= size then return 13 end
    return math.max(8, math.min(16, size))
end
-- The level (Level on): on Thick in the art's circle, on Asuri on the ring.
local function LevelOn() return Setting("rougeFramesRing") ~= false end
local function Circle() return StyleName() ~= "asuri" and LevelOn() end
local function EliteOn() return Setting("rougeFramesElite") ~= false end
local function On(key) return Setting(key) == true end

-- A slider's saved number, kept inside its range.
local function Number(key, low, high, fallback)
    local value = tonumber(Setting(key))
    if not value or value ~= value then return fallback end
    return math.max(low, math.min(high, value))
end
-- The tint on the plain art: Darkness 0 to 100 (75, RougeUI's own default
-- 0.25, unless chosen; 100 is black, as RougeUI's UI Frame Darkness 0.00).
local function Dark() return 1 - Number("rougeFramesDarkness", 0, 100, 75) / 100 end
local function NumberFont() return Setting("rougeFramesFont") == "narrow" and NARROW or FONT end
local function NumberSize(which)
    return Number(which == "power" and "rougeFramesPowerSize" or "rougeFramesHealthSize", 8, 16, 12)
end

-- A saved hex colour ("FF8000") as r, g, b, or nil.
local function Hex(value)
    if type(value) ~= "string" or not value:match("^%x%x%x%x%x%x$") then return nil end
    return tonumber(value:sub(1, 2), 16) / 255, tonumber(value:sub(3, 4), 16) / 255, tonumber(value:sub(5, 6), 16) / 255
end

-- The numbers the Classic files read from this dress (Thick Frames' names):
-- the Classic spots, as the art is the Classic shape.
Ring.AURA_Y = 32
Ring.TOT_Y = -69

function Ring.Want(kind)
    return kind == "player" or kind == "target" or kind == "focus"
end

function Ring.Worn(frame)
    return frame ~= nil and worn[frame] ~= nil
end

---------------------------------------------------------------------------
-- EraUI's own pieces
---------------------------------------------------------------------------

local function Parts(frame, record)
    local p = parts[frame]
    if p then return p end
    p = {}
    p.plate = record.host:CreateTexture(nil, "BACKGROUND", nil, 2)
    -- Asuri's chain round an elite: over the art, on EraUI's holder.
    p.chain = record.holder:CreateTexture(nil, "BACKGROUND")
    p.chain:Hide()
    -- The class ring round a player target's portrait, and the combat swords.
    p.outline = record.holder:CreateTexture(nil, "BACKGROUND", nil, 1)
    p.outline:Hide()
    p.combat = record.holder:CreateTexture(nil, "ARTWORK")
    p.combat:SetTexture(MEDIA .. "CombatSwords")
    p.combat:Hide()
    parts[frame] = p
    return p
end

-- A short-number text on one of EraUI's bars, drawn over the frame.
local function TextFor(bar, holder, which, smaller)
    local text = texts[bar]
    if not text then
        text = holder:CreateFontString(nil, "OVERLAY")
        text:SetPoint("CENTER", bar, "CENTER", 0, 0)
        texts[bar] = text
    end
    text:SetFont(NumberFont(), NumberSize(which) - (smaller or 0), "OUTLINE")
    return text
end

-- Class-coloured Names for a battleground enemy, whose class (and name) the
-- game hides: a name of EraUI's own in the frame's holder, over the game's
-- name, given the hidden name and the hidden class colour (a font string takes
-- both); the game's name is faded under it meanwhile and comes back after.
-- The game's own name is never given a hidden value. (texts[label] = the copy.)
local function HiddenName(frame, record, unit)
    local main = Look.Path(frame, "TargetFrameContent", "TargetFrameContentMain")
    local label = main and main.Name
    if not label or not record.holder then return end
    local copy, show = texts[label], false
    if unit and On("rougeFramesClassNames") then
        local person = UnitIsPlayer(unit)
        local _, class = UnitClass(unit)
        if not Look.Secret(person) and person and Look.Secret(class) then
            local found, r, g, b = Look.ClassColour(unit)
            if found then
                if not copy then
                    copy = record.holder:CreateFontString(nil, "OVERLAY")
                    copy:SetJustifyH("CENTER")
                    copy:SetWordWrap(false)
                    texts[label] = copy
                end
                copy:ClearAllPoints()
                copy:SetPoint("CENTER", label, "CENTER", 0, 0)
                copy:SetWidth(115)
                local font, size, flags = label:GetFont()
                if font then copy:SetFont(font, size, flags) end
                local name = UnitName(unit)
                copy:SetText(name)
                show = pcall(copy.SetTextColor, copy, r, g, b)
            end
        end
    end
    if copy then
        copy:SetShown(show)
        label:SetAlpha(show and 0 or 1)
    end
end

local function HideTexts(record)
    for _, bar in ipairs({ record.health or false, record.power or false }) do
        if bar and texts[bar] then texts[bar]:Hide() end
    end
end

-- The game's own numbers on EraUI's bars: hidden while the short ones show.
local function GameTexts(frame, alpha)
    local content = frame.PlayerFrameContent or frame.TargetFrameContent
    local main = content and (content.PlayerFrameContentMain or content.TargetFrameContentMain)
    if not main then return end
    local box = main.HealthBarsContainer
    local health = box and box.HealthBar
    local mana = main.ManaBar or Look.Path(main, "ManaBarArea", "ManaBar")
    for _, owner in ipairs({ health or false, mana or false }) do
        if owner then
            Look.Alpha(owner.TextString, alpha)
            Look.Alpha(owner.LeftText, alpha)
            Look.Alpha(owner.RightText, alpha)
        end
    end
    if box then
        Look.Alpha(box.LeftText, alpha)
        Look.Alpha(box.RightText, alpha)
    end
end

---------------------------------------------------------------------------
-- Numbers and colour (after each fill of EraUI's bars)
---------------------------------------------------------------------------

-- A number as the game writes it short (19.8K), or whole (19800) with Numbers
-- on Full; a secret goes to the game's own call as it is, never read.
local function BarNumber(value)
    if not Look.Secret(value) and value == nil then return "" end
    if AbbreviateNumbers and Setting("rougeFramesNumbers") ~= "full" then
        local fine, text = pcall(AbbreviateNumbers, value)
        if fine then return text end
    end
    return value
end
Ring.BarNumber = BarNumber

-- A player's class colour, or nil (an NPC, or the game won't say).
local function ClassColour(unit)
    local isPlayer = UnitIsPlayer(unit)
    if Look.Secret(isPlayer) or not isPlayer then return nil end
    local _, token = UnitClass(unit)
    if Look.Secret(token) or type(token) ~= "string" then return nil end
    local colour = (C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(token))
        or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[token])
    if type(colour) ~= "table" or type(colour.r) ~= "number" then return nil end
    return colour.r, colour.g, colour.b
end
Ring.ClassColour = ClassColour

-- Hostile red, neutral yellow, friendly green, or nil when the game won't say.
local function ReactionColour(unit)
    local reaction = UnitReaction and UnitReaction(unit, "player")
    if Look.Secret(reaction) or type(reaction) ~= "number" then return nil end
    local colour = reaction <= 3 and HOSTILE or reaction == 4 and NEUTRAL or FRIENDLY
    return colour[1], colour[2], colour[3]
end
Ring.ReactionColour = ReactionColour

local function OwnerOf(bar)
    for frame in pairs(worn) do
        local record = UF.Peek(frame)
        if record and (record.health == bar or record.power == bar) then return frame, record end
    end
end

-- A party member whose EraUI bar this is (Party Numbers).
local function PartyOwner(bar)
    if type(UF.PartyMembers) ~= "function" then return nil end
    for _, member in ipairs(UF.PartyMembers()) do
        local record = UF.Peek(member)
        if record and (record.health == bar or record.power == bar) then return member, record end
    end
end

-- The number on a bar: blank on the dead (the game's own "Dead" shows) and on
-- a unit with no power at all.
local function FillText(text, unit, which)
    local dead = which == "health" and UnitIsDeadOrGhost and UnitIsDeadOrGhost(unit) or false
    local most = which == "power" and UnitPowerMax(unit) or nil
    if not Look.Secret(dead) and dead then
        text:SetText("")
    elseif which == "power" and not Look.Secret(most) and (most == nil or most == 0) then
        text:SetText("")
    else
        text:SetText(BarNumber(which == "health" and UnitHealth(unit) or UnitPower(unit)))
    end
    text:Show()
end

local function AfterFill(bar, unit, which)
    if not bar then return end
    local frame, record = OwnerOf(bar)
    if not UF.RingOn() then
        if texts[bar] then texts[bar]:Hide() end
        -- RougeUI frames off: a battleground name copy goes, the game's name comes back.
        if frame and record then HiddenName(frame, record, nil) end
        return
    end
    if not frame then
        -- A party member's bar: its number with Party Numbers on.
        local member, party = PartyOwner(bar)
        if not member then return end
        if not On("rougeFramesPartyText") then
            if texts[bar] then texts[bar]:Hide() end
            return
        end
        FillText(TextFor(bar, party.holder, which, 2), unit, which)
        return
    end
    if which == "health" then
        local mode = Setting("rougeFramesHealth")
        local r, g, b
        if mode == "reaction" then
            r, g, b = ReactionColour(unit)
        elseif mode ~= "green" then
            -- Class: players in theirs; an NPC has none, so its reaction's (Squirt, 30 Dec 2026).
            -- A battleground enemy's class is hidden: UF.HiddenTint has already given the
            -- bar the game's colour for it, so it's left alone here.
            local person = UnitIsPlayer(unit)
            local _, token = UnitClass(unit)
            if not (not Look.Secret(person) and person and Look.Secret(token)) then
                r, g, b = ClassColour(unit)
                if not r then r, g, b = ReactionColour(unit) end
            end
        end
        if r then bar:SetStatusBarColor(r, g, b) end
        HiddenName(frame, record, unit)
    elseif On("rougeFramesPowerCustom") then
        local r, g, b = Hex(Setting("rougeFramesPowerColour"))
        if r then bar:SetStatusBarColor(r, g, b) end
    end
    if not OwnNumbers() then return end
    FillText(TextFor(bar, record.holder, which), unit, which)
end

local fillHealth, fillPower = UF.FillHealth, UF.FillPower
function UF.FillHealth(bar, unit)
    fillHealth(bar, unit)
    AfterFill(bar, unit, "health")
end
function UF.FillPower(bar, unit)
    fillPower(bar, unit)
    AfterFill(bar, unit, "power")
end

---------------------------------------------------------------------------
-- Energy and mana ticks (Energy Ticks): a spark across your power bar, a
-- tick every two seconds. A tick is a rise in power; while the game keeps
-- your power secret, a change with no cast of yours just before it counts.
---------------------------------------------------------------------------

local ticks = { last = 0, cast = 0, before = nil }
local ENERGY, MANA = 3, 0

local function TickPower()
    local kind = UnitPowerType("player")
    if Look.Secret(kind) then return nil end
    return (kind == ENERGY or kind == MANA) and kind or nil
end

local function OnTickEvent(_, event, unit)
    if unit ~= "player" then return end
    local now = GetTime()
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        ticks.cast = now
        return
    end
    local kind = TickPower()
    if not kind then return end
    local value = UnitPower("player", kind)
    if Look.Secret(value) then
        if now - ticks.cast > 0.2 then ticks.last = now end
        ticks.before = nil
        return
    end
    if ticks.before and value > ticks.before then ticks.last = now end
    ticks.before = value
end

local function OnTickUpdate()
    local power, spark = ticks.bar, ticks.spark
    if not power or not TickPower() then
        spark:Hide()
        return
    end
    local width = power:GetWidth()
    if Look.Secret(width) or not width or width <= 0 then return end
    local share = ((GetTime() - ticks.last) % TICK) / TICK
    spark:ClearAllPoints()
    spark:SetPoint("CENTER", power, "LEFT", width * share, 0)
    spark:Show()
end

-- On with the option while your frame wears this dress; off otherwise.
local function Ticker(record)
    local want = record and record.power and On("rougeFramesTicker") and UF.RingOn()
    local listener = ticks.listener
    if not want then
        if listener then
            listener:SetScript("OnUpdate", nil)
            listener:UnregisterAllEvents()
            listener:Hide()
        end
        return
    end
    if not listener then
        listener = CreateFrame("Frame", nil, UIParent)
        listener:EnableMouse(false)
        listener:SetAllPoints(UIParent)
        ticks.spark = listener:CreateTexture(nil, "OVERLAY")
        ticks.spark:SetTexture(SPARK)
        ticks.spark:SetBlendMode("ADD")
        ticks.listener = listener
    end
    ticks.bar = record.power
    local strata = PlayerFrame and PlayerFrame:GetFrameStrata()
    if not Look.Secret(strata) and type(strata) == "string" then listener:SetFrameStrata(strata) end
    listener:SetFrameLevel(UF.Level(record.holder) + 5)
    ticks.spark:SetSize(10, Style().power[2] * 2)
    listener:SetScript("OnEvent", OnTickEvent)
    listener:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
    listener:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    listener:SetScript("OnUpdate", OnTickUpdate)
    listener:Show()
end

---------------------------------------------------------------------------
-- The dress
---------------------------------------------------------------------------

-- Your own frame's kind (Your Frame): normal, or shown as an elite or rare.
local function YourKind()
    local kind = Setting("rougeFramesYou")
    return (kind == "elite" or kind == "rare" or kind == "rareelite") and kind or nil
end

-- RougeUI's art on the game's frame texture (the Classic dress already gave
-- it the 1.x crop and spot), for the unit's kind. Dark Mode lets go of it.
local function PutArt(texture, kind, classification)
    if not texture then return end
    local elite
    if kind == "player" then
        elite = YourKind()
    else
        elite = EliteOn() and classification or nil
    end
    local style = StyleName()
    local thick = style == "thick"
    local file
    if thick then
        file = THICK[elite] or "Thick-TargetingFrame"
        if not Circle() then file = "NoLevel-" .. file end
    elseif style == "classic" then
        if not Circle() then file = "NoLevel-" .. (CLASSIC_NOLEVEL[elite] or "UI-TargetingFrame") end
    else
        file = "Asuriframe"
    end
    if file then texture:SetTexture(MEDIA .. file) else Look.Art(texture, CLASSIC[elite] or "targetingFrame") end
    if type(ns.UntintTexture) == "function" then ns.UntintTexture(texture) end
    if style ~= "asuri" and THICK[elite] then
        texture:SetVertexColor(1, 1, 1)
    else
        local dark = Dark()
        texture:SetVertexColor(dark, dark, dark)
    end
end

-- Asuri's chain round an elite: a full 256 by 128 file drawn the same way as
-- the art (the target's crop starts 24 in, at 20,-4 on the frame; yours is
-- the mirror, at -19,-4). Placed at a dress only (Place); shown here.
local function ChainFile(kind, classification)
    if StyleName() ~= "asuri" then return nil end
    if kind == "player" then return CHAINS[YourKind()] end
    return EliteOn() and CHAINS[classification] or nil
end

local function PutChain(p, kind, classification)
    local file = ChainFile(kind, classification)
    if not file then
        p.chain:Hide()
        return
    end
    p.chain:SetTexture(MEDIA .. file)
    p.chain:Show()
end

local function PlaceChain(frame, p, kind)
    p.chain:SetSize(256, 128)
    if kind == "player" then
        p.chain:SetTexCoord(1, 0, 0, 1)
        Look.Pin(p.chain, "TOPLEFT", frame, "TOPLEFT", -19, -4)
    else
        p.chain:SetTexCoord(0, 1, 0, 1)
        Look.Pin(p.chain, "TOPLEFT", frame, "TOPLEFT", -4, -4)
    end
end

-- The class ring (Class Ring) round a player target's portrait, and the
-- combat swords (Combat Swords) by the frame: placed at a dress.
local function PlaceMarks(frame, p, portrait)
    if portrait then
        p.outline:SetSize(62, 62)
        Look.Pin(p.outline, "CENTER", portrait, "CENTER", 0, 0)
    end
    p.combat:SetSize(60, 60)
    Look.Pin(p.combat, "LEFT", frame, "RIGHT", -25, -5)
end

-- An NPC's portrait zoomed in a little (the game frames NPCs further out
-- than players, so more of the dark ring showed round them); players as the
-- game draws them.
local NPC_ZOOM = 0.12
local zoomed = Look.Weak() -- a game portrait this file zoomed: true
local function ZoomPortrait(portrait, unit)
    if not portrait or not portrait.SetTexCoord then return end
    local isPlayer = UF.Exists(unit) and UnitIsPlayer(unit)
    if Look.Secret(isPlayer) then return end
    if UF.Exists(unit) and not isPlayer then
        portrait:SetTexCoord(NPC_ZOOM, 1 - NPC_ZOOM, NPC_ZOOM, 1 - NPC_ZOOM)
        zoomed[portrait] = true
    elseif zoomed[portrait] then
        portrait:SetTexCoord(0, 1, 0, 1)
        zoomed[portrait] = nil
    end
end

local function PutMarks(p, unit)
    local r, g, b
    if On("rougeFramesOutline") and UF.Exists(unit) then r, g, b = ClassColour(unit) end
    if r then
        p.outline:SetTexture(MEDIA .. (Circle() and "ClassRing" or "ClassRingNoLevel"))
        p.outline:SetVertexColor(r, g, b)
        p.outline:Show()
    else
        p.outline:Hide()
    end
    if not On("rougeFramesCombat") or not UF.Exists(unit) then
        p.combat:Hide()
        return
    end
    local fighting = UnitAffectingCombat(unit)
    if Look.Secret(fighting) then return end
    Look.Shown(p.combat, fighting and true or false)
end

-- The bars into the art's slots, the Classic backing behind both. EraUI's
-- bars sit inside the game's unit frame, so in a fight the game refuses to
-- move them: then only the backing (a texture) is kept, and the bars stay
-- where the last dress put them.
local function PlaceBars(record, kind)
    local style, x, host = Style(), BAR_X[kind] or 27, record.host
    local health, power = record.health, record.power
    local backing = record.backing
    if backing then
        backing:SetSize(119, style.health[1] - style.power[1] + style.power[2])
        Look.Pin(backing, "TOPLEFT", host, "TOPLEFT", x, style.health[1])
    end
    if Look.InFight() then return end
    if health then
        health:SetSize(119, style.health[2])
        Look.Pin(health, "TOPLEFT", host, "TOPLEFT", x, style.health[1])
    end
    if power then
        power:SetSize(119, style.power[2])
        Look.Pin(power, "TOPLEFT", host, "TOPLEFT", x, style.power[1])
    end
end

-- The plate behind the name: dark, or (Plate Colour: Class) a player's class
-- colour and an NPC's reaction colour.
local function PaintPlate(p, unit)
    local r, g, b
    if Setting("rougeFramesPlate") == "class" and UF.Exists(unit) then
        r, g, b = ClassColour(unit)
        if not r then r, g, b = ReactionColour(unit) end
    end
    if r then
        p.plate:SetTexture(PLATE_FILL)
        p.plate:SetVertexColor(r, g, b, 0.9)
    else
        -- Dark: RougeUI's Transparent name background, the bar fill in half-see-through black.
        p.plate:SetTexture(PLATE_FILL)
        p.plate:SetVertexColor(0, 0, 0, Number("rougeFramesPlateDark", 0, 100, 50) / 100)
    end
end

-- The name over the bars, on a plate if chosen, in its class colour if chosen.
local function PlaceName(label, record, p, unit)
    local health = record.health
    if not label or not health then return end
    label:SetWidth(115)
    label:SetJustifyH("CENTER")
    label:SetFont(FONT, NameSize(), "OUTLINE")
    UF.KeepAt(label, "BOTTOM", health, "TOP", 0, Style().nameGap)
    p.plate:ClearAllPoints()
    if StyleName() == "classic" then
        -- Classic: the plate fills the art's name box, just over the health bar.
        p.plate:SetPoint("BOTTOMLEFT", health, "TOPLEFT", 0, 0)
        p.plate:SetPoint("TOPRIGHT", health, "TOPRIGHT", 0, 19)
    else
        p.plate:SetSize(119, 16)
        p.plate:SetPoint("CENTER", label, "CENTER", 0, 0)
    end
    PaintPlate(p, unit)
    Look.Shown(p.plate, Plate())
    if On("rougeFramesClassNames") then
        local r, g, b = ClassColour(unit)
        if r then label:SetTextColor(r, g, b) else label:SetTextColor(1, 0.82, 0) end
    elseif record.classNamed then
        label:SetTextColor(1, 0.82, 0)
    end
    record.classNamed = On("rougeFramesClassNames") or nil
end

-- The level at the Classic spot (Thick's circle, Asuri's ring), or hidden.
local function PlaceLevel(level, record, kind, skull)
    local spot = LEVEL_SPOT[kind] or LEVEL_SPOT.target
    local alpha = LevelOn() and 1 or 0
    if level then
        level:SetFont(FONT, NameSize() - 1, "OUTLINE")
        UF.KeepAt(level, "CENTER", record.host, "TOPLEFT", spot[1], spot[2])
        Look.Alpha(level, alpha)
    end
    if skull then
        UF.KeepAt(skull, "CENTER", record.host, "TOPLEFT", spot[1], spot[2])
        Look.Alpha(skull, alpha)
    end
end

-- The faction shield, at Shield Opacity (0 to 100) while Faction Shield is on.
local function Shield(record)
    local alpha = 0
    if Setting("rougeFramesShield") ~= false then alpha = Number("rougeFramesShieldFade", 0, 100, 100) / 100 end
    Look.Alpha(record.banner, alpha)
end

local function Dress(frame, kind, record, container, main, classification)
    local p = Parts(frame, record)
    PutArt(container.FrameTexture, kind, classification)
    PutArt(container.AlternatePowerFrameTexture, kind, classification)
    Look.Fade(main.ReputationColor)
    PlaceChain(frame, p, kind)
    PutChain(p, kind, classification)
    PlaceBars(record, kind)
    Shield(record)
    GameTexts(frame, OwnNumbers() and 0 or 1)
    if not OwnNumbers() then HideTexts(record) end
    worn[frame] = kind
    return p
end

function Ring.Player(frame, host, health, power, backing, rest, fight)
    local container = Look.Path(frame, "PlayerFrameContainer")
    local main = Look.Path(frame, "PlayerFrameContent", "PlayerFrameContentMain")
    local record = UF.Peek(frame)
    if not (container and main and record and host) then return end
    local p = Dress(frame, "player", record, container, main)
    PlaceName(PlayerName, record, p, "player")
    PlaceLevel(PlayerLevelText, record, "player")
    UF.FillHealth(health, "player")
    UF.FillPower(power, "player")
    Ticker(record)
end

function Ring.Target(frame, kind, host, health, power, backing)
    local container = Look.Path(frame, "TargetFrameContainer")
    local main = Look.Path(frame, "TargetFrameContent", "TargetFrameContentMain")
    local contextual = Look.Path(frame, "TargetFrameContent", "TargetFrameContentContextual")
    local record = UF.Peek(frame)
    if not (container and main and record and host) then return end
    local unit = UF.UnitOf(frame, kind)
    local p = Dress(frame, kind, record, container, main, record.kind)
    PlaceMarks(frame, p, container.Portrait)
    PutMarks(p, unit)
    ZoomPortrait(container.Portrait, unit)
    PlaceName(main.Name, record, p, unit)
    PlaceLevel(main.LevelText, record, kind, contextual and contextual.HighLevelTexture)
    -- The numbers and colours at once, not at the next change of health.
    if UF.Exists(unit) then
        UF.FillHealth(health, unit)
        UF.FillPower(power, unit)
    end
end

---------------------------------------------------------------------------
-- Keepers (every keeper pass, fights included: art, anchors and alpha only)
---------------------------------------------------------------------------

function Ring.KeepPlayer(frame)
    local container = Look.Path(frame, "PlayerFrameContainer")
    local main = Look.Path(frame, "PlayerFrameContent", "PlayerFrameContentMain")
    local record, p = UF.Peek(frame), parts[frame]
    if not (container and main and record and p) then return end
    -- The game puts its modern art back for forms and vehicles; the Classic
    -- keeper puts the 1.x art back, and this RougeUI's.
    PutArt(container.FrameTexture, "player")
    PutArt(container.AlternatePowerFrameTexture, "player")
    PutChain(p, "player")
    PlaceName(PlayerName, record, p, "player")
    PlaceLevel(PlayerLevelText, record, "player")
    Shield(record)
end

-- The Classic keeper has just put the 1.x art for this kind of unit back.
function Ring.KeepTarget(frame, unit, classification)
    local container = Look.Path(frame, "TargetFrameContainer")
    local main = Look.Path(frame, "TargetFrameContent", "TargetFrameContentMain")
    local contextual = Look.Path(frame, "TargetFrameContent", "TargetFrameContentContextual")
    local record, p = UF.Peek(frame), parts[frame]
    local kind = worn[frame]
    if not (container and main and record and p and kind) then return end
    PutArt(container.FrameTexture, kind, classification)
    PutChain(p, kind, classification)
    PutMarks(p, unit)
    ZoomPortrait(container.Portrait, unit)
    Look.Fade(main.ReputationColor)
    PlaceBars(record, kind)
    PlaceName(main.Name, record, p, unit)
    PlaceLevel(main.LevelText, record, kind, contextual and contextual.HighLevelTexture)
    Shield(record)
end

---------------------------------------------------------------------------
-- Off (cheap and safe to repeat: the Classic pass puts the rest back)
---------------------------------------------------------------------------

function Ring.Off(frame)
    if not frame or not worn[frame] then return end
    local kind = worn[frame]
    worn[frame] = nil
    local record, p = UF.Peek(frame), parts[frame]
    local content = frame.PlayerFrameContent or frame.TargetFrameContent
    local main = content and (content.PlayerFrameContentMain or content.TargetFrameContentMain)
    local contextual = content and (content.PlayerFrameContentContextual or content.TargetFrameContentContextual)
    local container = frame.PlayerFrameContainer or frame.TargetFrameContainer
    -- The 1.x art back, in Dark Mode's tint (the target's keeper puts its
    -- kind's art back at its next pass).
    for _, art in ipairs({ container and container.FrameTexture or false, container and container.AlternatePowerFrameTexture or false }) do
        if art then
            art:SetVertexColor(1, 1, 1)
            Look.Art(art, "targetingFrame")
        end
    end
    local level = frame == PlayerFrame and PlayerLevelText or (main and main.LevelText)
    local name = frame == PlayerFrame and PlayerName or (main and main.Name)
    for _, label in ipairs({ level or false, name or false }) do
        if label and GameFontNormalSmall then label:SetFontObject(GameFontNormalSmall) end
    end
    if name and record and record.classNamed then name:SetTextColor(1, 0.82, 0) end
    -- A battleground name copy (HiddenName) goes with the dress, and the game's name comes back.
    if name and texts[name] then
        texts[name]:Hide()
        Look.Alpha(name, 1)
    end
    Look.Alpha(level, 1)
    Look.Alpha(contextual and contextual.HighLevelTexture, 1)
    if main then Look.Alpha(main.ReputationColor, 1) end
    GameTexts(frame, 1)
    if record then
        HideTexts(record)
        Look.Alpha(record.banner, 1)
        record.classNamed = nil
        if kind == "player" then Ticker(nil) end
    end
    local portrait = container and (container.Portrait or container.PlayerPortrait)
    if portrait and zoomed[portrait] then
        portrait:SetTexCoord(0, 1, 0, 1)
        zoomed[portrait] = nil
    end
    if p then
        p.plate:Hide()
        p.chain:Hide()
        p.outline:Hide()
        p.combat:Hide()
    end
end
