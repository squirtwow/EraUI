-- The unit frames' kit (Classic look, "unitFrames"): what the player, target,
-- focus, target-of-target, pet and party files share.
--
-- EraUI only dresses the game's unit frames: it moves, sizes and colours their
-- art and text, lays its own status bars over the game's (faded) ones and
-- never replaces a frame, a script or a click. Everything EraUI keeps about a
-- game frame lives in a weak-keyed record here (UF.Note), never on the frame:
-- a key written there would carry EraUI's taint into the game's own code.
local _, EraUI = ...
local ns = EraUI.Classic
local Look = EraUI.Look

local UF = { active = false, waiting = false }
Look.UF = UF

local records = Look.Weak()   -- a game frame or region: EraUI's record for it
UF.dressed = Look.Weak()      -- game frame: "player", "target", "focus" or "party"
UF.ownBars = Look.Weak()      -- EraUI's own status bars (Flat Bars refills them)
UF.overlayFills = Look.Weak() -- the game's heal and absorb fills, now on EraUI's bars
UF.lossBars = Look.Weak()     -- the player's red health-loss bar
UF.petBars = Look.Weak()      -- the pet's own bars: "health" or "power"
UF.barKinds = Look.Weak()     -- EraUI's own bar: its record field ("health", "power"...)

UF.FULL = { 0, 1, 0, 1 }

function UF.Note(owner)
    local record = records[owner]
    if not record then
        record = {}
        records[owner] = record
    end
    return record
end

function UF.Peek(owner)
    return owner and records[owner] or nil
end

-- What other files may read (the cast bars: "haveElite"; the debug report:
-- "host"; the tests). Read only; nil for anything unknown.
local READABLE = {
    host = "host", holder = "holder", barHost = "barHost", artHolder = "artHolder", totArt = "art",
    health = "health", power = "power", totHealth = "health", totPower = "power", barBg = "backing",
    rest = "rest", fight = "fight", banner = "banner", haveElite = "elite", lastClassification = "kind",
}
function ns.UnitFrameOwn(frame, key)
    local record, field = frame and records[frame], READABLE[key]
    if not record or not field then return nil end
    return record[field]
end

---------------------------------------------------------------------------
-- Settings and Thick Frames
---------------------------------------------------------------------------

function UF.Setting(key)
    return EraUI:GetSetting(key)
end

-- A per-frame Classic key (unitFramePlayer...): only an explicit false is off.
function UF.FrameOn(key)
    local saved = ns.db
    return not (type(saved) == "table" and saved[key] == false)
end

-- RougeUI Inspired Frames (Look/UnitRing.lua, loaded after this file) takes
-- Thick Frames' place while it's on: the Classic files ask UF.Thick() and
-- get whichever of the two dresses is in use.
function UF.RingOn()
    return type(UF.Ring) == "table" and UF.Setting("rougeFrames") == true
end

-- Thick Frames (a file of its own, loaded before this one; absent in some tests).
function UF.Thick()
    if UF.RingOn() then return UF.Ring end
    local thick = ns.Thick
    return type(thick) == "table" and thick or nil
end

-- Only one dress is on a frame: as one dresses it (or takes itself off), the
-- other takes its pieces off first.
local DRESSING = { Player = true, Target = true, Pet = true, Party = true, Tot = true, Off = true }
function UF.ThickCall(name, ...)
    local frame = ...
    if DRESSING[name] and frame then
        local other = UF.RingOn() and ns.Thick or UF.Ring
        local off = type(other) == "table" and other.Off
        if type(off) == "function" then off(frame) end
    end
    local thick = UF.Thick()
    local fn = thick and thick[name]
    if type(fn) == "function" then return fn(...) end
end

function UF.ThickWant(kind)
    return UF.ThickCall("Want", kind) and true or false
end

function UF.ThickWorn(frame)
    if not frame then return false end
    return UF.ThickCall("Worn", frame) and true or false
end

function UF.ThickNumber(name, fallback)
    local thick = UF.Thick()
    return thick and Look.Number(thick[name]) or fallback
end

---------------------------------------------------------------------------
-- EraUI's own frames and bars
---------------------------------------------------------------------------

-- A frame of EraUI's covering a game frame: mouse off, every point on it.
function UF.Cover(owner)
    local made = CreateFrame("Frame", nil, owner)
    made:EnableMouse(false)
    made:SetAllPoints(owner)
    return made
end

function UF.SetLevel(frame, level)
    if frame and level and Look.Number(frame:GetFrameLevel()) ~= level then frame:SetFrameLevel(level) end
end

function UF.Level(frame)
    return frame and Look.Number(frame:GetFrameLevel()) or 0
end

-- The bars' host and the text holder (the game's bar texts move onto EraUI's
-- bars, parented to the holder so they draw over the frame's art).
function UF.Host(owner, record)
    record.host = record.host or UF.Cover(owner)
    record.host:Show()
    return record.host
end

function UF.Holder(owner, record, level)
    record.holder = record.holder or UF.Cover(owner)
    UF.SetLevel(record.holder, level)
    record.holder:Show()
    return record.holder
end

-- An EraUI texture kept in a record (made once).
function UF.OwnTexture(record, field, owner, layer, sublevel)
    local texture = record[field]
    if not texture then
        texture = owner:CreateTexture(nil, layer or "ARTWORK", nil, sublevel)
        record[field] = texture
    end
    return texture
end

-- The black backing behind a frame's bars.
function UF.Backing(record, owner, width, height, relative, x, y, sublevel)
    local backing = UF.OwnTexture(record, "backing", owner, "BACKGROUND", sublevel)
    backing:SetColorTexture(0, 0, 0, 0.5)
    backing:SetSize(width, height)
    Look.Pin(backing, "TOPLEFT", relative, "TOPLEFT", x, y)
    backing:Show()
    return backing
end

function UF.PaintOwn(bar)
    bar:SetStatusBarTexture(Look.BarFill("statusBar"))
    local fill = bar:GetStatusBarTexture()
    if fill then fill:SetTexCoord(0, 1, 0, 1) end
end

function UF.PaintFill(bar)
    bar:SetStatusBarTexture(Look.BarFill("statusBar"))
end

-- One of EraUI's own bars, made once into the record, then sized, filled,
-- placed and shown on every pass. start: its first colour.
function UF.OwnBar(record, field, host, width, height, x, y, start)
    local bar = record[field]
    if not bar then
        bar = CreateFrame("StatusBar", nil, host)
        bar:EnableMouse(false)
        if start then bar:SetStatusBarColor(start[1], start[2], start[3]) end
        UF.ownBars[bar] = true
        UF.barKinds[bar] = field
        record[field] = bar
    end
    bar:SetSize(width, height)
    Look.Refill(bar, UF.PaintOwn)
    Look.Pin(bar, "TOPLEFT", host, "TOPLEFT", x, y)
    bar:Show()
    return bar
end

-- Values go straight to the bar, secret or not; only a readable maximum is
-- ever compared (a secret is asked about first, never tested against nil).
local function Missing(value)
    return not Look.Secret(value) and value == nil
end

local function Feed(bar, value, most)
    if Missing(value) or Missing(most) then return false end
    local top = Look.Number(most)
    if top and top <= 0 then
        bar:SetMinMaxValues(0, 1)
        bar:SetValue(0)
    else
        bar:SetMinMaxValues(0, most)
        bar:SetValue(value)
    end
    return true
end

-- A battleground enemy's hidden class colour (Look.ClassColour), laid over a
-- health bar by a bar of EraUI's own (the game's own unit frame pieces are
-- never given a hidden value). It sits one level above the health bar and
-- hides itself once that bar isn't visible.
-- (Kept in weak tables: own[bar] = its tint frame, parts[tint] = the tint's texture.)
local own = Look.Weak and Look.Weak() or setmetatable({}, { __mode = "k" })
local parts = Look.Weak and Look.Weak() or setmetatable({}, { __mode = "k" })

local function WantsClass()
    if UF.RingOn() then
        local mode = UF.Setting("rougeFramesHealth")
        return mode ~= "green" and mode ~= "reaction"
    end
    return Look.Saved().classColorHealth == true
end

-- The layer is a status bar of EraUI's own over the health bar, given the same
-- (hidden) health and the hidden colour: a bar takes both, and its fill follows
-- the health by itself (a texture pinned to the game's fill can't be sized,
-- since that fill's size is hidden too). It sits in the health bar's own
-- holder (EraUI's cover frame): parented to UIParent the game never draws a
-- bar fed hidden health (seen in game 30 Dec).
local function MakeTint(bar)
    local made = CreateFrame("StatusBar", nil, bar:GetParent())
    made:EnableMouse(false)
    made:SetAllPoints(bar)
    made:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    parts[made] = made:GetStatusBarTexture()
    made:SetScript("OnUpdate", function(self)
        if bar:IsVisible() then return end
        self:Hide()
        local fill = bar:GetStatusBarTexture()
        if fill then fill:SetAlpha(1) end
    end)
    made:Hide()
    own[bar] = made
    return made
end

local function Plain(value) if not Look.Secret(value) then return value end end

local function CopyFill(tint, bar)
    local from = bar:GetStatusBarTexture()
    local atlas = from and Plain(from:GetAtlas())
    local file = from and Plain(from:GetTexture())
    if atlas then
        tint:SetStatusBarTexture(file or Look.BarFill("statusBar"))
        local paint = tint:GetStatusBarTexture()
        if paint then paint:SetAtlas(atlas) end
    elseif file then
        tint:SetStatusBarTexture(file)
    else
        UF.PaintOwn(tint)
    end
    local paint = tint:GetStatusBarTexture()
    if paint and from then
        local blend = Plain(from:GetBlendMode())
        if blend == "ADD" then paint:SetBlendMode("ADD")
        elseif blend == "BLEND" then paint:SetBlendMode("BLEND")
        elseif blend == "ALPHAKEY" then paint:SetBlendMode("ALPHAKEY")
        elseif blend == "DISABLE" then paint:SetBlendMode("DISABLE") end
        local grey = Plain(from:IsDesaturated())
        if grey ~= nil then paint:SetDesaturated(grey) end
        parts[tint] = paint
    end
end

-- true: the hidden colour goes straight onto EraUI's own health bar (so it looks
-- exactly like every other bar); false: on the separate layer above it.
UF.directColour = true

function UF.HiddenTint(bar, unit)
    if not bar then return end
    local tint, show = own[bar], false
    if unit and WantsClass() then
        local person = UnitIsPlayer(unit)
        local _, class = UnitClass(unit)
        if not Look.Secret(person) and person and Look.Secret(class) then
            local found, r, g, b = Look.ClassColour(unit)
            if found and UF.directColour then
                local ok, problem = pcall(bar.SetStatusBarColor, bar, r, g, b)
                if ok then
                    Look.classCheck.shown = Look.classCheck.shown + 1
                else
                    Look.classCheck.refused = Look.classCheck.refused + 1
                    Look.classCheck.error = tostring(problem)
                end
            elseif found then
                tint = tint or MakeTint(bar)
                tint:SetFrameStrata(bar:GetFrameStrata())
                -- At the bar's own level, so the frame art above the bar (its rounded edges)
                -- still covers the layer; the bar's own fill is faded out under it meanwhile.
                tint:SetFrameLevel(Look.Number(bar:GetFrameLevel()) or 1)
                -- The health bar's own fill, copied as it is now (its atlas or file, blend
                -- and desaturation), so the layer looks the same; EraUI's fill if unreadable.
                CopyFill(tint, bar)
                Feed(tint, UnitHealth(unit), UnitHealthMax(unit))
                local ok, problem = pcall(tint.SetStatusBarColor, tint, r, g, b)
                if ok then
                    show = true
                    Look.classCheck.shown = Look.classCheck.shown + 1
                else
                    Look.classCheck.refused = Look.classCheck.refused + 1
                    Look.classCheck.error = tostring(problem)
                end
            end
        end
    end
    if tint then
        tint:SetShown(show)
        local fill = bar:GetStatusBarTexture()
        if fill then fill:SetAlpha(show and 0 or 1) end
    end
end

-- For the bug report: each colour layer's state against its bar (visible,
-- size, strata and level), so a layer that never shows can be told apart.
function UF.TintInfo()
    local out = {}
    for bar, tint in pairs(own) do
        local paint, fill = parts[tint], bar:GetStatusBarTexture()
        local function Size(region)
            if not region then return "-" end
            local w, h = Look.Number(region:GetWidth()), Look.Number(region:GetHeight())
            return string.format("%sx%s", w and string.format("%.0f", w) or "?", h and string.format("%.0f", h) or "?")
        end
        out[#out + 1] = string.format("layer shown %s visible %s %s %s/%s, paint %s alpha %s; bar visible %s %s %s/%s alpha %s, fill %s",
            tostring(tint:IsShown()), tostring(tint:IsVisible()), Size(tint), tostring(tint:GetFrameStrata()),
            tostring(Look.Number(tint:GetFrameLevel())), Size(paint), tostring(Look.Number(paint and paint:GetAlpha())),
            tostring(bar:IsVisible()), Size(bar), tostring(bar:GetFrameStrata()), tostring(Look.Number(bar:GetFrameLevel())),
            tostring(Look.Number(bar:GetEffectiveAlpha())), Size(fill))
        local function Art(region)
            if not region then return "-" end
            return tostring(Plain(region:GetAtlas()) or Plain(region:GetTexture()) or "?")
        end
        out[#out + 1] = "  fill " .. Art(fill) .. " | layer " .. Art(tint:GetStatusBarTexture())
    end
    return out
end

-- Class-coloured Names on the frames without RougeUI Inspired (which colours
-- its own): your frame's, target's and focus's name in the player's class
-- colour, back to the game's gold for NPCs and when it's off. A battleground
-- enemy's hidden class and name go on a name of EraUI's own in the frame's
-- holder, the game's name faded under it meanwhile (the game's name is never
-- given a hidden value). texts[label] = the copy; touched[label] = coloured.
local texts = Look.Weak and Look.Weak() or setmetatable({}, { __mode = "k" })
local touched = Look.Weak and Look.Weak() or setmetatable({}, { __mode = "k" })
local GOLD = { 1, 0.82, 0 }

local function NameOf(bar)
    for frame in pairs(UF.dressed) do
        local record = UF.Peek(frame)
        if record and record.health == bar then
            if frame == PlayerFrame then return PlayerName, record end
            local main = Look.Path(frame, "TargetFrameContent", "TargetFrameContentMain")
            return main and main.Name, record
        end
    end
end

function UF.NameColour(bar, unit)
    local label, record = NameOf(bar)
    if not label or not record then return end
    local copy = texts[label]
    if UF.RingOn() then
        -- RougeUI Inspired colours its names itself.
        touched[label] = nil
        if copy and copy:IsShown() then copy:Hide() label:SetAlpha(1) end
        return
    end
    local show, coloured = false, false
    if unit and UF.Setting("rougeFramesClassNames") == true then
        local person = UnitIsPlayer(unit)
        local _, class = UnitClass(unit)
        if not Look.Secret(person) and person then
            local found, r, g, b = Look.ClassColour(unit)
            if found and Look.Secret(class) and record.holder then
                if not copy then
                    copy = record.holder:CreateFontString(nil, "OVERLAY")
                    copy:SetWordWrap(false)
                    texts[label] = copy
                end
                copy:ClearAllPoints()
                copy:SetAllPoints(label)
                local font, size, flags = label:GetFont()
                if font then copy:SetFont(font, size, flags) end
                copy:SetJustifyH(label:GetJustifyH() or "CENTER")
                local name = UnitName(unit)
                copy:SetText(name)
                show = pcall(copy.SetTextColor, copy, r, g, b)
            elseif found and not Look.Secret(class) then
                label:SetTextColor(r, g, b)
                touched[label] = true
                coloured = true
            end
        end
    end
    if touched[label] and not coloured then
        label:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
        touched[label] = nil
    end
    if copy then
        copy:SetShown(show)
        label:SetAlpha(show and 0 or 1)
    end
end

function UF.FillHealth(bar, unit)
    if bar and Feed(bar, UnitHealth(unit), UnitHealthMax(unit)) then
        bar:SetStatusBarColor(Look.HealthColor(unit))
        UF.HiddenTint(bar, unit)
        UF.NameColour(bar, unit)
    end
end

function UF.FillPower(bar, unit)
    if bar and Feed(bar, UnitPower(unit), UnitPowerMax(unit)) then bar:SetStatusBarColor(Look.PowerColor(unit)) end
end

function UF.Empty(bar)
    if not bar then return end
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
end

-- Does the unit exist? A hidden answer counts as yes (its values are fed as they are).
function UF.Exists(unit)
    if type(unit) ~= "string" then return false end
    local there = UnitExists(unit)
    return Look.Secret(there) or there and true or false
end

---------------------------------------------------------------------------
-- The game's pieces
---------------------------------------------------------------------------

-- A piece of 1.x art on a texture: art, crop, size, one anchor, layer. The
-- keepers re-dress art on every pass (fights too), so the anchor is compared
-- first and only moved when the game moved it (the target's aura row hangs
-- on its frame art).
function UF.Dress(texture, key, crop, width, height, point, relative, relativePoint, x, y, layer, sublevel)
    if not texture then return end
    Look.Art(texture, key)
    if crop then texture:SetTexCoord(crop[1], crop[2], crop[3], crop[4]) end
    if width then texture:SetSize(width, height) end
    if point then UF.KeepAt(texture, point, relative, relativePoint, x, y) end
    if layer then texture:SetDrawLayer(layer, sublevel) end
end

-- A game text moved onto one of EraUI's bars.
function UF.MoveText(text, holder, bar, point, x, y)
    if not text or not bar then return end
    text:SetParent(holder)
    text:SetDrawLayer("OVERLAY")
    Look.Pin(text, point, bar, point, x, y)
    UF.SizeText(text, UF.barKinds[bar])
end

-- Health Size / Power Size (the RougeUI Inspired sliders) on the game's own
-- numbers too, once a size has been picked; until then the game's size stays.
function UF.SizeText(text, which)
    if not text or not text.GetFont or (which ~= "health" and which ~= "power") then return end
    local saved = type(EraUIDB) == "table" and EraUIDB[which == "power" and "rougeFramesPowerSize" or "rougeFramesHealthSize"]
    local size = type(saved) == "number" and saved or nil
    if not size then return end
    size = math.max(8, math.min(16, size))
    local font, now, flags = text:GetFont()
    if font and now ~= size then text:SetFont(font, size, flags or "") end
end

-- Reads one anchor; nil when any part of it is kept secret.
local function ReadPoint(region, index)
    local point, relative, relativePoint, x, y = region:GetPoint(index)
    if Look.Secret(point) or Look.Secret(relative) or Look.Secret(relativePoint) or Look.Secret(x) or Look.Secret(y) then
        return nil
    end
    return point, relative, relativePoint, Look.Number(x), Look.Number(y)
end

local function Matches(region, index, point, relative, relativePoint, x, y)
    local p, r, rp, px, py = ReadPoint(region, index)
    return p == point and r == relative and rp == relativePoint and px ~= nil and py ~= nil
        and math.abs(px - x) <= 0.5 and math.abs(py - y) <= 0.5
end

-- True when a region's first anchor is this one (within half a unit).
function UF.FirstPointIs(region, point, relative, relativePoint, x, y)
    return Matches(region, 1, point, relative, relativePoint, x, y)
end

-- True when it has exactly this one anchor.
function UF.OnlyPointIs(region, point, relative, relativePoint, x, y)
    local count = region:GetNumPoints()
    if Look.Secret(count) or count ~= 1 then return false end
    return Matches(region, 1, point, relative, relativePoint, x, y)
end

-- Compare first, move only what moved.
function UF.KeepAt(region, point, relative, relativePoint, x, y)
    if region and relative and not UF.OnlyPointIs(region, point, relative, relativePoint, x, y) then
        Look.Pin(region, point, relative, relativePoint, x, y)
    end
end

-- The game's bar laid exactly under EraUI's, so the heal and absorb pieces
-- it draws start at the end of EraUI's fill.
function UF.Pin(gameBar, ours)
    gameBar:ClearAllPoints()
    gameBar:SetPoint("TOPLEFT", ours, "TOPLEFT", 0, 0)
    gameBar:SetPoint("BOTTOMRIGHT", ours, "BOTTOMRIGHT", 0, 0)
end

-- Since build 70425 the game puts its bar back in its own spot on target,
-- focus and classification changes and the player's form or vehicle art: the
-- keepers pin it again, in a fight too unless the game guards it then. A bar
-- already lying there is only read; secret anchors count as moved.
local function LiesUnder(gameBar, ours)
    local count = gameBar:GetNumPoints()
    if Look.Secret(count) or count ~= 2 then return false end
    local corners = {}
    for i = 1, 2 do
        local point, relative, relativePoint, x, y = ReadPoint(gameBar, i)
        if (point ~= "TOPLEFT" and point ~= "BOTTOMRIGHT") or relative ~= ours or relativePoint ~= point
            or not x or not y or math.abs(x) > 0.01 or math.abs(y) > 0.01 or corners[point] then
            return false
        end
        corners[point] = true
    end
    return true
end

function UF.KeepPin(gameBar, ours)
    if not gameBar or not ours or LiesUnder(gameBar, ours) then return end
    if Look.HeldInFight(gameBar) then
        UF.waiting = true
        return
    end
    UF.Pin(gameBar, ours)
end

-- The heal prediction and absorb pieces of the game's health bar, onto EraUI's.
local OVERLAYS = Look.Words("MyHealPredictionBar OtherHealPredictionBar HealAbsorbBar TotalAbsorbBar")

local function Unmask(texture, mask)
    if texture and mask then Look.Ask(texture, "RemoveMaskTexture", mask) end
end
UF.Unmask = Unmask

function UF.TakeOverlays(gameBar, ours, mask)
    local fill = Look.BarFill("statusBar")
    for _, key in ipairs(OVERLAYS) do
        local piece = gameBar[key]
        if piece then
            piece:SetParent(ours)
            Look.Fill(piece, ours)
            local inside = piece.Fill
            if inside then
                Unmask(inside, mask)
                inside:SetTexture(fill)
                UF.overlayFills[inside] = true
            end
        end
    end
    local over = gameBar.OverAbsorbGlow
    if over then
        over:SetParent(ours)
        Unmask(over, mask)
        over:ClearAllPoints()
        over:SetPoint("TOPLEFT", ours, "TOPRIGHT", -7, 0)
        over:SetPoint("BOTTOMLEFT", ours, "BOTTOMRIGHT", -7, 0)
    end
    local under = gameBar.OverHealAbsorbGlow
    if under then
        under:SetParent(ours)
        Unmask(under, mask)
        under:ClearAllPoints()
        under:SetPoint("TOPRIGHT", ours, "TOPLEFT", 7, 0)
        under:SetPoint("BOTTOMRIGHT", ours, "BOTTOMLEFT", 7, 0)
    end
end

---------------------------------------------------------------------------
-- PvP: the 1.x banner instead of the modern icon
---------------------------------------------------------------------------

local BANNERS = {
    FFA = "Interface\\TargetingFrame\\UI-PVP-FFA",
    Horde = "Interface\\TargetingFrame\\UI-PVP-Horde",
    Alliance = "Interface\\TargetingFrame\\UI-PVP-Alliance",
}

-- known (false when the game won't say), then the answer.
local function Asked(fn, unit)
    if type(fn) ~= "function" then return true, nil end
    local fine, answer = pcall(fn, unit)
    if not fine or Look.Secret(answer) then return false end
    return true, answer
end

-- known, then the banner's file (nil: no banner).
function UF.BannerFile(unit)
    local known, open = Asked(UnitIsPVPFreeForAll, unit)
    if not known then return false end
    if open then return true, BANNERS.FFA end
    local flaggedKnown, flagged = Asked(UnitIsPVP, unit)
    if not flaggedKnown then return false end
    if not flagged then return true, nil end
    local sideKnown, side = Asked(UnitFactionGroup, unit)
    if not sideKnown then return false end
    return true, (side == "Horde" or side == "Alliance") and BANNERS[side] or nil
end

function UF.Banner(record, holder)
    local banner = record.banner
    if not banner then
        banner = holder:CreateTexture(nil, "OVERLAY")
        banner:SetSize(64, 64)
        banner:SetTexCoord(0, 1, 0, 1)
        record.banner = banner
    end
    return banner
end

-- The banner for the unit's flag, the game's own icon faded under it; when
-- the game won't say, the game's own icon shows. True while the banner shows.
function UF.ShowBanner(banner, gameIcon, unit)
    if not banner then return false end
    local known, file = UF.BannerFile(unit)
    if not known then
        Look.Shown(banner, false)
        Look.Alpha(gameIcon, 1)
        return false
    end
    Look.Fade(gameIcon)
    if file then banner:SetTexture(file) end
    Look.Shown(banner, file ~= nil)
    return file ~= nil
end

-- The modern PvP background on the player's or target's content.
local PVP_HOMES = Look.Words("PlayerFrameContentMain PlayerFrameContentContextual TargetFrameContentMain TargetFrameContentContextual")
function UF.FadePvpBackground(frame)
    local content = frame and (frame.PlayerFrameContent or frame.TargetFrameContent)
    if type(content) ~= "table" then return end
    for _, key in ipairs(PVP_HOMES) do
        local part = content[key]
        if part then
            Look.Fade(part.PvpBackgroundCircle)
            Look.Fade(part.PvpBackgroundIcon)
        end
    end
end

---------------------------------------------------------------------------
-- Hide Aggro Highlight: the threat flash and status glows held at 0
---------------------------------------------------------------------------

local holding = false -- EraUI's own SetAlpha inside the hook
local function HoldDown(texture)
    if holding or not UF.active or not UF.Setting("disableAggroHighlight") then return end
    holding = true
    texture:SetAlpha(0)
    holding = false
end

-- Once per texture: after the game's own SetAlpha or Show, back to 0 while
-- the look is on and the option too. With the option on, 0 at once.
function UF.HoldGlow(texture)
    if not texture then return end
    Look.Hook(texture, "SetAlpha", HoldDown)
    Look.Hook(texture, "Show", HoldDown)
    if UF.Setting("disableAggroHighlight") then
        holding = true
        texture:SetAlpha(0)
        holding = false
    end
end

-- The player's and the target's flash: 0 with the option on, else 1.
function UF.GlowAlpha(texture)
    if not texture then return end
    if UF.Setting("disableAggroHighlight") then return end
    holding = true
    texture:SetAlpha(1)
    holding = false
end

---------------------------------------------------------------------------
-- Small reads
---------------------------------------------------------------------------

-- A texture the game has put a modern atlas on (a readable, non-empty name).
function UF.HasAtlas(texture)
    if not texture then return false end
    local fine, atlas = Look.Ask(texture, "GetAtlas")
    return fine and not Look.Secret(atlas) and type(atlas) == "string" and atlas ~= ""
end

-- "fine", "undone" (the game put its own art back) or "unknown" (secret):
-- a 128 x 64 1.x art piece with one anchor, TOPLEFT on its owner at (x, y).
function UF.ArtState(texture, owner, x, y)
    local fine, atlas = Look.Ask(texture, "GetAtlas")
    if fine then
        if Look.Secret(atlas) then return "unknown" end
        if type(atlas) == "string" and atlas ~= "" then return "undone" end
    end
    local width, height = texture:GetSize()
    if Look.Secret(width) or Look.Secret(height) then return "unknown" end
    width, height = Look.Number(width), Look.Number(height)
    if width and height and (math.abs(width - 128) > 0.5 or math.abs(height - 64) > 0.5) then return "undone" end
    local point, relative, relativePoint, px, py = texture:GetPoint(1)
    if Look.Secret(point) or Look.Secret(relative) or Look.Secret(relativePoint) or Look.Secret(px) or Look.Secret(py) then
        return "unknown"
    end
    if point ~= "TOPLEFT" or relative ~= owner or relativePoint ~= "TOPLEFT" or not Look.Number(px) or not Look.Number(py)
        or math.abs(px - x) > 0.5 or math.abs(py - y) > 0.5 then
        return "undone"
    end
    return "fine"
end

-- The unit a dressed frame shows.
function UF.UnitOf(frame, kind)
    if kind == "player" then return "player" end
    local unit = frame and frame.unit
    if type(unit) == "string" then return unit end
    if kind == "party" then
        local record = UF.Peek(frame)
        return record and record.unit or "party1"
    end
    return kind
end
