-- EraUI steps aside for Forever Enhanced Nameplates. The real nameplate look
-- (Look/PlateDress.lua and Look/PlateModule.lua, clean-room 2026-10-21, on
-- Look/Base.lua: Classic nameplates, class-coloured plates and no simplified
-- plates), Modules/ClassAccents.lua (class outlines on player plate casts)
-- and the old options page (Look/Option*.lua), with the real
-- EraUI:NamePlatesHandedOver (Core/Utils.lua). Every call on the game's
-- plates and every key written on them is recorded. With that addon loaded:
-- no call on a plate, no key, no nameplate setting written or put back, no
-- frame of ours, the plates never even asked for, whatever EraUI's own
-- switches say, and the old options page greys its nameplate boxes with a
-- note. Without it, or when the answer can't be read: EraUI's plates, and
-- never a key written on a plate (EraUI's records are its own weak tables).
-- Run from the addon folder: fengari Tools/TestNamePlateHandover.lua
local checks = 0
local function Equal(actual, expected, label)
    checks = checks + 1
    assert(actual == expected, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end
unpack = unpack or table.unpack

local SECRET = setmetatable({}, { __tostring = function() return "<secret>" end })
issecretvalue = function(v) return v == SECRET end
local FEN = "ForeverEnhancedNameplates"
local reported = {}
geterrorhandler = function() return function(problem) reported[#reported + 1] = tostring(problem) end end

-- What the game says about addons: FEN loaded, another addon only, no API,
-- an API that fails, or one that answers a secret.
local function Addons(state)
    if state == "fen" then
        C_AddOns = { IsAddOnLoaded = function(name) return name == FEN, name == FEN end }
    elseif state == "loading" then
        C_AddOns = { IsAddOnLoaded = function(name) return name == FEN, false end }
    elseif state == "other" then
        C_AddOns = { IsAddOnLoaded = function(name) return name == "ForeverEnhancedCooldownManager" end }
    elseif state == "broken" then
        C_AddOns = { IsAddOnLoaded = function() error("no addon list") end }
    elseif state == "secret" then
        C_AddOns = { IsAddOnLoaded = function() return SECRET end }
    elseif state == "odd" then
        C_AddOns = { IsAddOnLoaded = "not a function" }
    else
        C_AddOns = nil
    end
end
local ABSENT = { "none", "other", "broken", "secret", "odd" }

-- The game's frames: every method call and key write recorded ---------------------

local S = setmetatable({}, { __mode = "k" })
local calls, writes = {}, {}
local Proto = {}
local function Game(name, fields)
    local obj = fields or {}
    S[obj] = { name = name }
    return setmetatable(obj, {
        __index = Proto,
        __newindex = function(t, key, value)
            writes[#writes + 1] = S[t].name .. "." .. tostring(key)
            rawset(t, key, value)
        end,
    })
end
local function IsGame(obj) return type(obj) == "table" and S[obj] ~= nil end
-- Regions of our own: anything asked of them is a quiet no-op, but what
-- they are given is kept (shown, text, colour, anchors).
local ownState = setmetatable({}, { __mode = "k" })
local function Own()
    local region = {}
    ownState[region] = { shown = true }
    return setmetatable(region, { __index = function(_, key)
        if key == "Show" then return function(self) ownState[self].shown = true end end
        if key == "Hide" then return function(self) ownState[self].shown = false end end
        if key == "IsShown" then return function(self) return ownState[self].shown end end
        if key == "SetText" then return function(self, text) ownState[self].text = text end end
        if key == "SetTextColor" then return function(self, r, g, b) ownState[self].colour = { r, g, b } end end
        if key == "SetTexture" then return function(self, file) ownState[self].file = file end end
        if key == "SetTexCoord" then return function(self, ...) ownState[self].crop = { ... } end end
        if key == "SetPoint" then return function(self, ...) ownState[self].point = { ... } end end
        if key == "SetAlpha" then return function(self, alpha) ownState[self].alpha = alpha end end
        if key == "CreateTexture" or key == "CreateFontString" then return function() return Own() end end
        if type(key) == "string" and key:match("^%u") then return function() end end
    end })
end
local function Record(method, result)
    Proto[method] = function(self, ...)
        calls[#calls + 1] = S[self].name .. ":" .. method
        S[self].last = S[self].last or {}
        S[self].last[method] = { ... }
        if type(result) == "function" then return result(self, ...) end
        return result
    end
end
for _, method in ipairs({ "ClearAllPoints", "SetPoint", "SetAllPoints", "SetSize", "SetWidth", "SetHeight", "SetScale",
    "SetAlpha", "Show", "Hide", "SetShown", "SetAtlas", "SetTexture", "SetTexCoord", "SetVertexColor",
    "SetStatusBarColor", "SetDrawLayer", "SetShadowColor", "SetShadowOffset", "SetJustifyH", "SetText",
    "SetTextColor", "HookScript", "SetScript", "UpdateHealthColor" }) do
    Record(method)
end
Record("CreateTexture", function() return Own() end)
Record("CreateFontString", function() return Own() end)
Record("GetStatusBarTexture", function(self) return S[self].fill end)
Record("IsForbidden", function(self) return S[self].forbidden == true end)
Record("GetTexture", "Interface\\CastingBar\\UI-CastingBar-Border-Small")
Record("GetTexCoord", function() return 0, 1, 0, 1 end)
Record("IsShown", true)

-- A nameplate as Forever builds it: the unit frame, its health and cast bar
-- containers, the name, the level frames and the debuff list. Plate 2 is a
-- player.
local function Plate(i)
    local tag = "plate" .. i
    local health = Game(tag .. ".healthBar", {
        bgTexture = Game(tag .. ".healthBar.bgTexture"), Text = Game(tag .. ".healthBar.Text"),
    })
    S[health].fill = Game(tag .. ".healthBar.fill")
    local cast = Game(tag .. ".castBar", {
        Background = Game(tag .. ".castBar.Background"), Border = Game(tag .. ".castBar.Border"),
        Icon = Game(tag .. ".castBar.Icon"), Text = Game(tag .. ".castBar.Text"),
        CastTargetNameText = Game(tag .. ".castBar.CastTargetNameText"),
    })
    S[cast].fill = Game(tag .. ".castBar.fill")
    local unitFrame = Game(tag .. ".UnitFrame", {
        unit = "nameplate" .. i,
        HealthBarsContainer = Game(tag .. ".HealthBarsContainer", { healthBar = health }),
        CastBarsContainer = Game(tag .. ".CastBarsContainer", { castBar = cast }),
        name = Game(tag .. ".name"), LevelFrame = Game(tag .. ".LevelFrame"),
        ClassificationFrame = Game(tag .. ".ClassificationFrame"),
        AurasFrame = Game(tag .. ".AurasFrame", { DebuffListFrame = Game(tag .. ".DebuffListFrame") }),
    })
    return Game(tag, { UnitFrame = unitFrame, namePlateUnitToken = "nameplate" .. i })
end

-- The rest of the game -----------------------------------------------------------

local plates, asked, created, cvars, cvarWrites
local levels, canAttack, isPlayer, isFriend, isPvp, classOf
local function World()
    calls, writes, asked, created, cvarWrites = {}, {}, 0, {}, {}
    cvars = { nameplateSimplifiedTypes = "1", nameplateSize = "2", nameplateStyle = "0" }
    plates = { Plate(1), Plate(2) }
    levels = { nameplate1 = 20, nameplate2 = 20, player = 30 }
    canAttack = { nameplate1 = true, nameplate2 = false }
    isPlayer = { nameplate2 = true }
    isFriend = { nameplate2 = true }
    isPvp, classOf = {}, { nameplate2 = "MAGE" }
    C_NamePlate = {
        GetNamePlates = function() asked = asked + 1; return plates end,
        GetNamePlateForUnit = function(unit)
            asked = asked + 1
            for _, plate in ipairs(plates) do if plate.namePlateUnitToken == unit then return plate end end
        end,
    }
    C_CVar = {
        GetCVar = function(name) return cvars[name] end,
        SetCVar = function(name, value) cvarWrites[#cvarWrites + 1] = name .. "=" .. tostring(value); cvars[name] = tostring(value) end,
    }
    -- Frames of ours: events and scripts kept; a Blizzard parent counts as a call on it.
    CreateFrame = function(kind, _, parent, template)
        if IsGame(parent) then calls[#calls + 1] = S[parent].name .. ":CreateFrame" end
        -- The game's aura container, where a test stands one in (Debuff Sizes on Nameplates below).
        if kind == "AuraContainer" and AuraContainerStandIn then return AuraContainerStandIn(parent, template) end
        local f = Own()
        local events, scripts, hooks = {}, {}, {}
        rawset(f, "events", events)
        rawset(f, "scripts", scripts)
        rawset(f, "RegisterEvent", function(_, event) events[event] = true end)
        rawset(f, "SetScript", function(_, script, fn) scripts[script] = fn end)
        rawset(f, "HookScript", function(_, script, fn) hooks[script] = fn end)
        created[#created + 1] = f
        return f
    end
    UIParent = Own()
    NamePlateDriverFrame = Game("NamePlateDriverFrame")
    InCombatLockdown = function() return false end
    UnitLevel = function(unit) return levels[unit] end
    UnitIsPlayer = function(unit) return isPlayer[unit] == true end
    UnitClass = function(unit) return "Class", classOf[unit] end
    UnitIsFriend = function(_, unit) return isFriend[unit] == true end
    UnitIsPVP = function(unit) return isPvp[unit] == true end
    UnitCanAttack = function(_, unit) return canAttack[unit] end
    C_PlayerInfo = nil
    GetDifficultyColor = nil
    GetCreatureDifficultyColor = function() return { r = 1, g = 1, b = 0 } end
    RAID_CLASS_COLORS = { MAGE = { r = .25, g = .78, b = .92 } }
    CUSTOM_CLASS_COLORS = nil
    TargetFrame, FocusFrame, PlayerCastingBarFrame, CastingBarFrame = nil, nil, nil, nil
end

-- EraUI's Classic layer around the real plate files, loaded fresh.
local function Classic(db, allowed)
    local E = {}
    local ns = { db = db, modules = {}, DB_DEFAULTS = {} }
    E.Classic = ns
    function ns.RegisterModule(key, mod) mod.key = key; ns.modules[key] = mod end
    -- As the engine's guarded writer (Look/EnginePass.lua).
    function ns.SetCVar(name, value)
        if cvars[name] == tostring(value) then return true end
        C_CVar.SetCVar(name, value)
        return true
    end
    function ns.MissingPiece() end
    -- Core/Integration.lua's question (each side's /era switch).
    function ns.PlateAllowed(unitFrame) return allowed == nil or allowed(unitFrame) end
    assert(loadfile("Core/Utils.lua"))("EraUI", E)
    for _, file in ipairs({ "Look/Base.lua", "Look/PlateDress.lua", "Look/PlateDebuffSpells.lua", "Look/PlateDebuffList.lua", "Look/PlateDebuffs.lua",
        "Look/PlateModule.lua" }) do
        assert(loadfile(file))("EraUI", E)
    end
    return ns, E
end

-- One pass as the engine's ApplyAll runs these entries.
local ORDER = { "namePlates", "classColorPlates", "fullPlates" }
local function Pass(ns)
    for _, key in ipairs(ORDER) do
        local mod = ns.modules[key]
        if ns.db[key] ~= false then mod.apply() else mod.restore() end
    end
end
-- The game's events and a few seconds of frames, sent to every frame of ours.
local function Play()
    for _, f in ipairs(created) do
        local onEvent, onUpdate = f.scripts.OnEvent, f.scripts.OnUpdate
        if onEvent then
            for _, event in ipairs({ "NAME_PLATE_UNIT_ADDED", "UNIT_LEVEL", "PLAYER_TARGET_CHANGED", "UI_SCALE_CHANGED",
                "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_STOP" }) do
                if f.events[event] then onEvent(f, event, "nameplate1") end
            end
        end
        if onUpdate and f:IsShown() then for _ = 1, 8 do onUpdate(f, 0.2) end end
    end
end
local function Count(list, item)
    local n = 0
    for _, v in ipairs(list) do if v == item then n = n + 1 end end
    return n
end
local function Last(region, method) return S[region].last and S[region].last[method] end

-- The handover question itself (Core/Utils.lua) -----------------------------------

do
    World()
    local _, E = Classic({})
    local answers = {}
    for _, state in ipairs({ "fen", "loading", "none", "other", "broken", "secret", "odd" }) do
        Addons(state)
        answers[#answers + 1] = state .. "=" .. tostring(E:NamePlatesHandedOver())
    end
    Equal(table.concat(answers, " "), "fen=true loading=true none=false other=false broken=false secret=false odd=false",
        "handed over only while Forever Enhanced Nameplates is loaded; anything unreadable is no")
    Equal(E.NAMEPLATES_ADDON, FEN, "asks about the nameplate addon by its folder name")
end

-- With Forever Enhanced Nameplates: EraUI never touches a plate --------------------

do
    local runs = 0
    for _, plates_ in ipairs({ true, false }) do
        for _, colours in ipairs({ true, false }) do
            for _, full in ipairs({ true, false }) do
                World()
                Addons("fen")
                local db = { namePlates = plates_, classColorPlates = colours, fullPlates = full,
                    savedNamePlateStyle = "1", savedSimplifiedTypes = "1" }
                -- As EraUI left the game: simplified plates off while its switch is
                -- on, and still off after it was switched off (a put-back is due).
                cvars.nameplateSimplifiedTypes = full and "1" or "0"
                local gameHad = cvars.nameplateSimplifiedTypes
                local ns = Classic(db)
                local label = "FEN loaded, nameplates " .. tostring(plates_) .. ", class colours " .. tostring(colours)
                    .. ", no simplified " .. tostring(full)
                for _ = 1, 3 do Pass(ns) end
                Play()
                Equal(#calls, 0, label .. ": no call on any plate (" .. table.concat(calls, " ") .. ")")
                Equal(#writes, 0, label .. ": no key written on a plate")
                Equal(#cvarWrites, 0, label .. ": no nameplate setting written or put back")
                Equal(asked, 0, label .. ": the plates are never even asked for")
                Equal(#created, 0, label .. ": no frame of ours, so no 0.2 s relayout and no events")
                Equal(tostring(db.savedNamePlateStyle) .. tostring(db.savedSimplifiedTypes), "11", label .. ": the saved choices are kept for later")
                Equal(ns.needsReload, nil, label .. ": no reload asked for")
                Equal(cvars.nameplateSimplifiedTypes, gameHad, label .. ": the game's simplified plates setting is left as it is")
                runs = runs + 1
            end
        end
    end
    Equal(runs, 8, "every combination of EraUI's three nameplate switches")
    -- Its class colour helper, called from anywhere, does nothing either.
    World()
    Addons("fen")
    local ns = Classic({ namePlates = true, classColorPlates = true, fullPlates = true })
    Pass(ns)
    ns.NamePlateClassColor(plates[2].UnitFrame)
    Equal(#calls + #writes, 0, "FEN loaded: the class colour helper leaves a player's plate alone")
end

-- Without it: EraUI's plates ---------------------------------------------------------

-- The same run, recorded, for each way of not being handed over.
local function Before(state)
    World()
    Addons(state)
    local db = { namePlates = true, classColorPlates = false, fullPlates = true, savedNamePlateStyle = "1" }
    local ns, E = Classic(db)
    Pass(ns)
    Play()
    Pass(ns)
    return { calls = table.concat(calls, " "), writes = table.concat(writes, " "), cvars = table.concat(cvarWrites, " "),
        asked = asked, created = #created, db = db, ns = ns, E = E, frame = created[1] }
end
do
    local first = Before("none")
    Equal(first.created, 1, "no FEN: EraUI's own plate driver")
    local events = 0
    for _ in pairs(first.frame.events) do events = events + 1 end
    -- (Fourteen since audit A13 added the cast's interruptible and delayed
    -- events; fifteen since a plate going away got its own, 26 Nov 2026.)
    Equal(events, 15, "no FEN: its fifteen events")
    Equal(first.frame.scripts.OnUpdate ~= nil and first.frame:IsShown(), true, "no FEN: and its sweep, running")
    Equal(first.calls:find("plate1.HealthBarsContainer:SetScale", 1, true) ~= nil, true, "no FEN: the plates are laid out")
    Equal(first.calls:find("plate2.healthBar:SetStatusBarColor", 1, true) ~= nil, true, "no FEN: a player's plate coloured")
    Equal(first.calls:find("UpdateHealthColor", 1, true), nil,
        "no FEN: class colours never on this session: no plate's colour handed back on every pass")
    Equal(first.writes, "", "no FEN: no key written on any plate (EraUI's records are its own)")
    Equal(first.cvars, "nameplateStyle=1 nameplateSimplifiedTypes=0", "no FEN: the legacy style written back, then no simplified plates")
    Equal(first.db.savedSimplifiedTypes, "1", "no FEN: the player's simplified plates remembered")
    Equal(first.db.savedNamePlateStyle, nil, "no FEN: the legacy style cleared once written back")
    Equal(first.ns.DB_DEFAULTS.savedSimplifiedTypes, "", "the remembered value has a default, so the settings mirror keeps it")
    for _, state in ipairs(ABSENT) do
        local run = Before(state)
        for _, part in ipairs({ "calls", "writes", "cvars", "asked", "created" }) do
            Equal(run[part], first[part], state .. ": " .. part .. " exactly as without the addon")
        end
    end
    -- "No simplified nameplates" off: the setting goes back, once.
    World()
    Addons("none")
    local db = { namePlates = false, classColorPlates = false, fullPlates = false, savedSimplifiedTypes = "1" }
    cvars.nameplateSimplifiedTypes = "0"
    local ns = Classic(db)
    Pass(ns)
    Pass(ns)
    Equal(table.concat(cvarWrites, " "), "nameplateSimplifiedTypes=1", "no FEN: switching it off puts the player's setting back, once")
    Equal(db.savedSimplifiedTypes, nil, "and forgets it")
    Equal(ns.needsReload, nil, "Classic nameplates off from login: nothing to clear, no reload asked for")
    Equal(#created + asked, 0, "Classic nameplates off from login: no frame, no plate asked for")
    -- A remembered value isn't replaced by the game's next one.
    World()
    Addons("none")
    db = { namePlates = true, classColorPlates = false, fullPlates = true, savedSimplifiedTypes = "3" }
    ns = Classic(db)
    Pass(ns)
    Equal(db.savedSimplifiedTypes, "3", "the first remembered value is kept")
    -- In a fight the guarded writer refuses: the next pass tries again.
    World()
    Addons("none")
    db = { namePlates = true, classColorPlates = false, fullPlates = true }
    ns = Classic(db)
    ns.SetCVar = function() return false end
    Pass(ns)
    Equal(cvars.nameplateSimplifiedTypes .. " " .. tostring(db.savedSimplifiedTypes), "1 1", "refused: the player's value kept, the setting as it was")
end

-- Turned off after it was on: the plates let go of EraUI's look, a reload is due.
do
    World()
    Addons("none")
    local db = { namePlates = true, classColorPlates = false, fullPlates = true }
    local ns, E = Classic(db)
    Pass(ns)
    local P = E.Look.Plates
    local health = plates[1].UnitFrame.HealthBarsContainer.healthBar
    local border = P.pieces[plates[1].UnitFrame].border
    Equal(ownState[border].shown, true, "setup: the 1.x border shows")
    db.namePlates = false
    Pass(ns)
    Equal(ownState[border].shown, false, "Classic nameplates off: EraUI's border put away")
    Equal(Last(plates[1].UnitFrame.HealthBarsContainer, "SetScale")[1], 1, "and the containers at their own scale")
    Equal(Last(health.bgTexture, "SetAlpha")[1], 1, "the game's faded pieces given their alpha back")
    Equal(ns.needsReload, true, "and a reload asked for")
    Equal(created[1]:IsShown(), false, "the driver stops")
    calls = {}
    Play()
    Equal(#calls, 0, "no plate touched after")
end

-- Installed while EraUI's plates are up (it can't happen without a reload, but
-- if it did): EraUI's driver stops, nothing more is done to a plate.
do
    local run = Before("none")
    calls, writes, cvarWrites, asked = {}, {}, {}, 0
    Addons("fen")
    Pass(run.ns)
    Equal(run.frame:IsShown(), false, "handed over mid-session: our driver frame stops")
    run.frame.scripts.OnUpdate(run.frame, 1.2)
    run.frame.scripts.OnEvent(run.frame, "NAME_PLATE_UNIT_ADDED", "nameplate1")
    run.frame.scripts.OnEvent(run.frame, "UNIT_SPELLCAST_START", "nameplate2")
    Equal(#calls + #writes + #cvarWrites + asked, 0, "handed over mid-session: no plate touched or asked for after")
    Equal(run.ns.needsReload, true, "handed over mid-session: the old look clears on a reload")
    -- Handed back: EraUI's look as before.
    Addons("none")
    Pass(run.ns)
    Equal(run.frame:IsShown() and #calls > 0, true, "handed back: EraUI's plates again")
end

-- The plate itself ------------------------------------------------------------------

do
    World()
    Addons("none")
    cvars.nameplateSize = "3"
    local db = { namePlates = true, classColorPlates = false, fullPlates = false }
    local ns, E = Classic(db)
    Pass(ns)
    local P = E.Look.Plates
    local uf = plates[1].UnitFrame
    local healthBox, castBox = uf.HealthBarsContainer, uf.CastBarsContainer
    Equal(Last(healthBox, "SetScale")[1] .. " " .. Last(castBox, "SetScale")[1], "1.25 1.25", "nameplateSize 3: both containers at 1.25")
    Equal(table.concat(Last(castBox, "SetSize"), "x"), "102x8", "the cast container 102 x 8")
    local castAt = Last(castBox, "SetPoint")
    Equal(castAt[1] .. " " .. tostring(castAt[2] == uf) .. " " .. castAt[3] .. " " .. castAt[4] .. "," .. castAt[5], "BOTTOM true BOTTOM 0,4",
        "at the plate's bottom, 4 up")
    local healthAt = Last(healthBox, "SetPoint")
    Equal(healthAt[1] .. " " .. tostring(healthAt[2] == castBox) .. " " .. healthAt[3] .. " " .. healthAt[4] .. "," .. healthAt[5],
        "BOTTOM true TOP 0,10", "the health container 10 over the cast container")
    Equal(Last(uf.HealthBarsContainer.healthBar, "SetAllPoints")[1], healthBox, "the bar fills its container")
    local pieces = P.pieces[uf]
    Equal(ownState[pieces.border].file, "Interface\\AddOns\\EraUI\\Media\\Classic\\Nameplate-Border", "the bundled 1.x border")
    Equal(table.concat(ownState[pieces.border].crop, ","), "0,1,0.5,1", "its lower half")
    Equal(Last(S[uf.HealthBarsContainer.healthBar].fill, "SetTexture")[1], "Interface\\TargetingFrame\\UI-TargetingFrame-BarFill",
        "the shaded 1.x fill")
    for _, key in ipairs({ "bgTexture", "Text" }) do
        Equal(Last(uf.HealthBarsContainer.healthBar[key], "SetAlpha")[1], 0, "the health bar's " .. key .. " faded")
    end
    for _, key in ipairs({ "LevelFrame", "ClassificationFrame" }) do Equal(Last(uf[key], "SetAlpha")[1], 0, "the plate's " .. key .. " faded") end
    local nameAt = Last(uf.name, "SetPoint")
    Equal(nameAt[1] .. " " .. tostring(nameAt[2] == pieces.border) .. " " .. nameAt[3] .. " " .. nameAt[5], "BOTTOM true TOP 2",
        "the name 2 over the border")
    Equal(Last(uf.AurasFrame.DebuffListFrame, "SetPoint")[1], "BOTTOM", "the debuffs above the name")
    -- The level, coloured by difficulty against a foe.
    Equal(ownState[pieces.level].text .. " " .. table.concat(ownState[pieces.level].colour, ","), "20 1,1,0", "a foe's level in its difficulty colour")
    Equal(ownState[pieces.skull].shown, false, "no skull")
    -- A friend's level in gold; a boss's a skull; a hidden level shows nothing.
    canAttack.nameplate1 = false
    P.Level(uf)
    Equal(table.concat(ownState[pieces.level].colour, ","), "1,0.82,0", "a friend's level gold")
    canAttack.nameplate1 = true
    levels.nameplate1 = -1
    P.Level(uf)
    Equal(ownState[pieces.level].text .. " " .. tostring(ownState[pieces.skull].shown), " true", "a boss: the skull, no number")
    levels.nameplate1 = 41
    P.Level(uf)
    Equal(tostring(ownState[pieces.skull].shown), "true", "more than ten above you: the skull")
    levels.nameplate1 = SECRET
    P.Level(uf)
    Equal(ownState[pieces.level].text .. " " .. tostring(ownState[pieces.skull].shown), " false", "a hidden level: nothing shown")
    canAttack.nameplate1 = SECRET
    levels.nameplate1 = 21
    P.Level(uf)
    Equal(table.concat(ownState[pieces.level].colour, ","), "1,0.82,0", "can't tell whether it's a foe: gold")
    -- The cast bar: gold, green while channelling, its border in two halves.
    local cast = castBox.castBar
    Equal(table.concat(Last(cast, "SetStatusBarColor"), ","), "1,0.7,0", "a cast in gold")
    rawset(cast, "channeling", true)
    P.Dress(uf)
    Equal(table.concat(Last(cast, "SetStatusBarColor"), ","), "0,1,0", "a channel in green")
    Equal(table.concat(ownState[pieces.castRight].crop, ","), "0.5,0,0.5,1", "the right half mirrored")
    for _, key in ipairs({ "Background", "Border", "CastTargetNameText" }) do
        Equal(Last(cast[key], "SetAlpha")[1], 0, "the cast bar's " .. key .. " faded")
    end
    Equal(table.concat(Last(cast.Icon, "SetSize"), "x"), "14x14", "the spell's icon 14 x 14")
    -- Friendly players: blue, green while PvP flagged, their class colour with class colours on.
    local friend = plates[2].UnitFrame.HealthBarsContainer.healthBar
    Equal(table.concat(Last(friend, "SetStatusBarColor"), ","), "0,0,1", "a friendly player blue")
    isPvp.nameplate2 = true
    P.Colour(plates[2].UnitFrame)
    Equal(table.concat(Last(friend, "SetStatusBarColor"), ","), "0,1,0", "PvP flagged: green")
    isPvp.nameplate2 = SECRET
    P.Colour(plates[2].UnitFrame)
    Equal(table.concat(Last(friend, "SetStatusBarColor"), ","), "0,0,1", "can't tell about PvP: blue")
    db.classColorPlates = true
    Pass(ns)
    Equal(table.concat(Last(friend, "SetStatusBarColor"), ","), "0.25,0.78,0.92", "class colours: the player's class")
    -- Class colours off again: the game's own colour handed back once.
    calls = {}
    db.classColorPlates = false
    Pass(ns)
    Pass(ns)
    Equal(Count(calls, "plate1.UnitFrame:UpdateHealthColor") .. " " .. Count(calls, "plate2.UnitFrame:UpdateHealthColor"), "1 1",
        "class colours off: each plate's colour handed back to the game once")
    -- Secrets: a hidden "is a player" or class changes nothing.
    calls = {}
    isPlayer.nameplate2 = SECRET
    P.Colour(plates[2].UnitFrame)
    isPlayer.nameplate2 = true
    db.classColorPlates = true
    classOf.nameplate2 = SECRET
    P.Colour(plates[2].UnitFrame)
    Equal(Count(calls, "plate2.healthBar:SetStatusBarColor"), 0, "hidden answers: the game's colour stays")
    classOf.nameplate2 = "MAGE"
    db.classColorPlates = false
    -- A forbidden plate is never touched.
    calls = {}
    S[plates[1].UnitFrame].forbidden = true
    P.DressAll()
    for _, call in ipairs(calls) do
        Equal(call:find("^plate1") == nil or call == "plate1.UnitFrame:IsForbidden" or call == "plate1:IsForbidden", true,
            "a forbidden plate: nothing but the question (" .. call .. ")")
    end
    S[plates[1].UnitFrame].forbidden = false
    -- A player's plate: the game's debuff row left where the game puts it
    -- (moving it ran the game's layout under EraUI's name, which can't read
    -- a player's locked auras: the battleground spam, 8 Dec 2026).
    Equal(Last(plates[2].UnitFrame.AurasFrame.DebuffListFrame, "SetPoint"), nil, "a player's debuff row isn't moved")
    Equal(Last(plates[1].UnitFrame.AurasFrame.DebuffListFrame, "SetPoint")[1], "BOTTOM", "a mob's still is")
    -- Each nameplate size.
    for value, scale in pairs({ ["1"] = 0.8, ["2"] = 1, ["4"] = 1.4, ["5"] = 1.6, ["9"] = 1, ["2.5"] = 1 }) do
        cvars.nameplateSize = value
        Equal(P.Scale(), scale, "nameplateSize " .. value)
    end
    cvars.nameplateSize = nil
    Equal(P.Scale(), 1, "no nameplateSize: the plain size")
    Equal(#writes, 0, "no key written on any plate")
end

-- A plate reused for a side whose switch is off: given back to the game's look.
do
    World()
    Addons("none")
    local allow = { nameplate1 = true, nameplate2 = true }
    local db = { namePlates = true, classColorPlates = false, fullPlates = false }
    local ns, E = Classic(db, function(uf) return allow[uf.unit] end)
    Pass(ns)
    local P = E.Look.Plates
    local uf = plates[1].UnitFrame
    local border = P.pieces[uf].border
    Equal(P.dressed[uf] and ownState[border].shown, true, "setup: an enemy plate in the 1.x look")
    allow.nameplate1 = false -- the plate now shows a unit of the side that's switched off
    created[1].scripts.OnEvent(created[1], "NAME_PLATE_UNIT_ADDED", "nameplate1")
    Equal(P.dressed[uf], nil, "the reused plate leaves the look")
    Equal(ownState[border].shown, false, "its 1.x border put away")
    Equal(Last(uf.HealthBarsContainer, "SetScale")[1], 1, "its containers at their own scale")
    Equal(Last(uf.LevelFrame, "SetAlpha")[1], 1, "the game's level frame given its alpha back")
    allow.nameplate1 = true
    created[1].scripts.OnEvent(created[1], "NAME_PLATE_UNIT_ADDED", "nameplate1")
    Equal(P.dressed[uf] and ownState[border].shown, true, "reused again for an allowed unit: the 1.x look again")
    -- The sweep: plates not yet dressed are, every 0.2 s; every plate again each second.
    P.dressed[uf] = nil
    created[1].scripts.OnUpdate(created[1], 0.2)
    Equal(P.dressed[uf], true, "the sweep dresses a plate it finds undressed")
    Equal(#writes, 0, "no key written on any plate")
end

-- Class outlines on player plate casts (Modules/ClassAccents.lua) ------------------

local function Accents(state)
    World()
    Addons(state)
    local E = { modules = {}, settings = { enabled = true, unitFrames = true, castBarClassBorder = true } }
    function E:RegisterModule(name, mod) self.modules[name] = mod end
    function E:GetSetting(key) return self.settings[key] end
    assert(loadfile("Core/Utils.lua"))("EraUI", E)
    assert(loadfile("Modules/ClassAccents.lua"))("EraUI", E)
    local accents = E.modules.ClassAccents
    accents:Initialize()
    for _, event in ipairs({ "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_TARGET_CHANGED" }) do
        created[1].scripts.OnEvent(created[1], event)
    end
    accents:Refresh()
    return table.concat(calls, " "), asked
end
do
    local before, beforeAsked = Accents("none")
    Equal(before:find("plate2.castBar:CreateFrame", 1, true) ~= nil and before:find("plate2.castBar:HookScript", 1, true) ~= nil, true,
        "no FEN: a player's plate cast gets its class outline, as before")
    Equal(beforeAsked > 0, true, "no FEN: the plates are looked at, as before")
    for _, state in ipairs(ABSENT) do
        local run, runAsked = Accents(state)
        Equal(run .. runAsked, before .. beforeAsked, state .. ": outlines exactly as without the addon")
    end
    local after, afterAsked = Accents("fen")
    Equal(after, "", "FEN loaded: no call on any plate cast bar")
    Equal(afterAsked, 0, "FEN loaded: the plates are never asked for")
end

-- Audit A14: plates are handled one at a time. A plate added or removed
-- touches only that plate; target and focus changes touch no plate; a cast
-- bar showing repaints only itself (its plate's token only read); with the
-- option off and no outline ever made, nothing is asked at all.
do
    World()
    Addons("none")
    local lists, singles = 0, 0
    local list, single = C_NamePlate.GetNamePlates, C_NamePlate.GetNamePlateForUnit
    C_NamePlate.GetNamePlates = function() lists = lists + 1; return list() end
    C_NamePlate.GetNamePlateForUnit = function(unit) singles = singles + 1; return single(unit) end
    local E = { modules = {}, settings = { enabled = true, unitFrames = true, castBarClassBorder = false } }
    function E:RegisterModule(name, mod) self.modules[name] = mod end
    function E:GetSetting(key) return self.settings[key] end
    assert(loadfile("Core/Utils.lua"))("EraUI", E)
    assert(loadfile("Modules/ClassAccents.lua"))("EraUI", E)
    local accents = E.modules.ClassAccents
    accents:Initialize()
    local events = created[1]
    local function Fire(event, unit) events.scripts.OnEvent(events, event, unit) end
    lists, singles = 0, 0
    for _ = 1, 20 do Fire("NAME_PLATE_UNIT_ADDED", "nameplate1"); Fire("NAME_PLATE_UNIT_REMOVED", "nameplate1") end
    Equal(lists .. " " .. singles, "0 0", "A14: off, never used: plates coming and going ask for nothing")
    E.settings.castBarClassBorder = true
    lists, singles = 0, 0
    local made = Count(calls, "plate2.castBar:CreateFrame")
    Fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
    Equal(lists .. " " .. singles .. " " .. (Count(calls, "plate2.castBar:CreateFrame") - made), "0 1 1",
        "A14: on: a player's plate added: only that plate, its class outline made")
    Fire("PLAYER_TARGET_CHANGED"); Fire("PLAYER_FOCUS_CHANGED")
    Equal(lists .. " " .. singles, "0 1", "A14: a new target or focus: no plate looked at")
    local cast = plates[2].UnitFrame.CastBarsContainer.castBar
    local hook = Last(cast, "HookScript")
    Equal(hook and hook[1], "OnShow", "A14: the plate's cast bar has its show hook")
    local outline = created[#created]
    Equal(outline:IsShown(), true, "the outline shows")
    hook[2](cast)
    Equal(lists .. " " .. singles .. " " .. tostring(outline:IsShown()), "0 1 true",
        "A14: its bar showing repaints only itself, reading its plate's token")
    Fire("NAME_PLATE_UNIT_REMOVED", "nameplate2")
    Equal(lists .. " " .. singles .. " " .. tostring(outline:IsShown()), "0 2 false", "A14: removed: only that plate's outline hidden")
    E.settings.castBarClassBorder = false
    Fire("NAME_PLATE_UNIT_ADDED", "nameplate2")
    hook[2](cast)
    Equal(lists .. " " .. tostring(outline:IsShown()), "0 false", "A14: switched off: a shown bar or a new plate keeps the outline hidden")
    accents:Refresh()
    Equal(lists, 0, "A14: off: the refresh hides the outlines made without looking at any plate")
    Equal(#writes, 0, "A14: no key written on any plate")
end

-- The old options page (Options > AddOns > EraUI) --------------------------------------

do
    World()
    UISpecialFrames, SlashCmdList, StaticPopupDialogs = {}, {}, {}
    GameFontHighlight, GameFontDisable = "GameFontHighlight", "GameFontDisable"
    local function Methods(t)
        return setmetatable(t, { __index = function(_, key)
            if type(key) == "string" and key:match("^%u") then return function() return nil end end
        end })
    end
    local function Frame(kind, parent)
        local f = Methods({ kind = kind, parent = parent, scripts = {}, shown = true, anchors = {} })
        function f:SetScript(event, fn) self.scripts[event] = fn end
        function f:HookScript(event, fn) self.scripts["hook" .. event] = fn end
        function f:IsShown() return self.shown end
        function f:Show() if not self.shown then self.shown = true; if self.scripts.hookOnShow then self.scripts.hookOnShow(self) end end end
        function f:Hide() self.shown = false end
        function f:SetChecked(on) self.checked = on and true or false end
        function f:GetChecked() return self.checked end
        function f:SetEnabled(on) self.enabled = on end
        function f:SetFontObject(font) self.font = font end
        function f:SetText(text) self.text = text end
        function f:GetText() return self.text end
        function f:GetWidth() return 620 end
        function f:CreateTexture() return Frame("Texture", self) end
        function f:CreateFontString() return Frame("FontString", self) end
        return f
    end
    CreateFrame = function(kind, name, parent)
        local f = Frame(kind, parent)
        if name then _G[name] = f end
        return f
    end
    UIParent = Frame("Frame")
    local function Page(state)
        Addons(state)
        local E = { modules = {} }
        function E:Print() end
        local ns = { modules = {}, DB_DEFAULTS = {}, RELOAD_KEYS = {} }
        E.Classic = ns
        function ns.RegisterModule(key, mod) mod.key = key; ns.modules[key] = mod end
        assert(loadfile("Core/Utils.lua"))("EraUI", E)
        for _, file in ipairs({ "Look/Base.lua", "Look/PlateDress.lua", "Look/PlateModule.lua", "Look/ChromeKit.lua",
            "Look/OptionList.lua", "Look/OptionRows.lua", "Look/OptionPage.lua", "Look/OptionOpen.lua" }) do
            assert(loadfile(file))("EraUI", E)
        end
        ns.db = { namePlates = true, fullPlates = true, classColorPlates = true, minimap = true, unitFrames = true }
        local canvas = ns.OptionsCanvas()
        canvas:Show()
        return E.Look.Options.pages[canvas].byKey, E.Look
    end
    local NOTE = "Forever Enhanced Nameplates is on and handles nameplates, so EraUI leaves them alone."
    local rows, Look = Page("fen")
    for _, key in ipairs({ "namePlates", "fullPlates", "classColorPlates" }) do
        local row = rows[key]
        Equal(row.frame.enabled, false, "FEN loaded: the " .. key .. " box is greyed")
        Equal(row.text.font, "GameFontDisable", "FEN loaded: and its label too")
        Equal(row.frame.checked, true, "FEN loaded: the " .. key .. " choice is kept")
        row.frame.scripts.OnEnter(row.frame)
        Equal(Look.TipOwner(), row.frame, "FEN loaded: the " .. key .. " hover shows EraUI's own tooltip box")
        local lines = Look.Options.TipRows(row.frame)
        Equal(lines[2][1], NOTE, "FEN loaded: the " .. key .. " hover says why, as its second line")
        Equal(NOTE:find("\226\128\148", 1, true), nil, "no em dash in the note")
        row.frame.scripts.OnLeave(row.frame)
        Equal(Look.TipOwner(), nil, "and it goes when the mouse leaves")
    end
    Equal(rows.minimap.frame.enabled and rows.classColorHealth.frame.enabled and rows.minimap.note == nil, true,
        "FEN loaded: the other boxes are as they were")
    for _, state in ipairs(ABSENT) do
        rows = Page(state)
        for _, key in ipairs({ "namePlates", "fullPlates", "classColorPlates" }) do
            Equal(rows[key].frame.enabled, true, state .. ": the " .. key .. " box works as before")
            Equal(rows[key].note, nil, state .. ": no note on " .. key)
        end
    end
end

-- Audit A13: the sweep dresses a plate whole only when it is new or the game
-- has laid it out again (its health box back on the game's two points; EraUI
-- gives it one); otherwise every 0.2 s only the colour, and the shade when
-- the game put its own art back. Cast events count only for a plate's own
-- token (never target or focus), the interruptible and delayed ones too,
-- and the cast's look goes back on at the next frame, after the game's own
-- cast bar has drawn it.
do
    -- Points on the game's frames counted, the fill's art read back.
    local clear, point, texture, atlas = Proto.ClearAllPoints, Proto.SetPoint, Proto.SetTexture, Proto.SetAtlas
    Proto.ClearAllPoints = function(self, ...) S[self].points = {}; return clear(self, ...) end
    Proto.SetPoint = function(self, where, ...)
        S[self].points = S[self].points or {}
        S[self].points[where] = true
        return point(self, where, ...)
    end
    Proto.SetTexture = function(self, ...) S[self].atlas = nil; return texture(self, ...) end
    Proto.SetAtlas = function(self, name, ...) S[self].atlas = name; return atlas(self, name, ...) end
    Record("GetNumPoints", function(self)
        local n = 0
        for _ in pairs(S[self].points or {}) do n = n + 1 end
        return n
    end)
    Record("GetAtlas", function(self) return S[self].atlas end)
    World()
    Addons("none")
    -- As the game: the target's and focus's own plates answer their tokens too.
    local forUnit = C_NamePlate.GetNamePlateForUnit
    C_NamePlate.GetNamePlateForUnit = function(unit)
        if unit == "target" or unit == "focus" then return plates[1] end
        return forUnit(unit)
    end
    local ns = Classic({ namePlates = true, classColorPlates = false, fullPlates = true })
    Pass(ns)
    local driver = created[1]
    local onEvent, sweep = driver.scripts.OnEvent, driver.scripts.OnUpdate
    local box = plates[1].UnitFrame.HealthBarsContainer
    local function Laid(from) return Count(calls, "plate1.HealthBarsContainer:SetScale") - from end
    local function Coloured(from) return Count(calls, "plate2.healthBar:SetStatusBarColor") - from end
    sweep(driver, 0.2)
    Equal(Laid(0) >= 1, true, "A13: the plates dressed")
    local laid, coloured = Count(calls, "plate1.HealthBarsContainer:SetScale"), Count(calls, "plate2.healthBar:SetStatusBarColor")
    for _ = 1, 25 do sweep(driver, 0.2) end
    Equal(Laid(laid), 0, "A13: five seconds of sweeps: a plate still in the look is never laid out again")
    Equal(Coloured(coloured), 25, "A13: but a player's plate is coloured on every sweep")
    -- The game lays the plate out again (UpdateAnchors: two points).
    box:ClearAllPoints()
    box:SetPoint("BOTTOMLEFT", plates[1].UnitFrame.CastBarsContainer, "TOPLEFT", 0, 0)
    box:SetPoint("BOTTOMRIGHT", plates[1].UnitFrame.CastBarsContainer, "TOPRIGHT", 0, 0)
    laid = Count(calls, "plate1.HealthBarsContainer:SetScale")
    sweep(driver, 0.2)
    Equal(Laid(laid), 1, "A13: laid out again by the game: dressed whole on the next sweep")
    Equal(box:GetNumPoints(), 1, "A13: and back on EraUI's one point")
    -- The game puts its own art back on the fill: shaded again, nothing else.
    local fill = S[plates[1].UnitFrame.HealthBarsContainer.healthBar].fill
    fill:SetAtlas("UI-HUD-CoolDownManager-Bar")
    laid = Count(calls, "plate1.HealthBarsContainer:SetScale")
    sweep(driver, 0.2)
    Equal(tostring(fill:GetAtlas()) .. " " .. Laid(laid), "nil 0", "A13: the game's art back on the fill: shaded again, not laid out")
    -- Casts: the plate's own token only, the look at the next frame.
    local function Casts() return Count(calls, "plate1.castBar:SetStatusBarColor") end
    local before = Casts()
    for _, unit in ipairs({ "target", "focus", "player" }) do onEvent(driver, "UNIT_SPELLCAST_START", unit) end
    sweep(driver, 0.01)
    Equal(Casts(), before, "A13: a cast seen as target, focus or player: no plate touched")
    for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
        "UNIT_SPELLCAST_DELAYED" }) do
        onEvent(driver, event, "nameplate1")
    end
    Equal(Casts(), before, "A13: the plate's own cast events: nothing yet (the game's cast bar draws first)")
    laid = Count(calls, "plate1.HealthBarsContainer:SetScale")
    sweep(driver, 0.01)
    Equal(Casts() .. " " .. Laid(laid), (before + 1) .. " 0", "A13: at the next frame its cast look once, the plate not laid out")
    sweep(driver, 0.01)
    Equal(Casts(), before + 1, "A13: and only once")
    -- Its side no longer allowed (a faction change): out of the look.
    ns.PlateAllowed = function(unitFrame) return unitFrame ~= plates[2].UnitFrame end
    local scaled = Count(calls, "plate2.HealthBarsContainer:SetScale")
    sweep(driver, 0.2)
    Equal(Count(calls, "plate2.HealthBarsContainer:SetScale") - scaled, 1, "A13: a plate whose side is no longer allowed leaves the look")
    Equal(Last(plates[2].UnitFrame.HealthBarsContainer, "SetScale")[1], 1, "A13: its container back at the game's scale")
    scaled = Count(calls, "plate2.HealthBarsContainer:SetScale")
    sweep(driver, 0.2)
    Equal(Count(calls, "plate2.HealthBarsContainer:SetScale") - scaled, 0, "A13: and is left alone after that")
    Proto.ClearAllPoints, Proto.SetPoint, Proto.SetTexture, Proto.SetAtlas = clear, point, texture, atlas
    Proto.GetNumPoints, Proto.GetAtlas = nil, nil
end

-- A plate's unit going away -----------------------------------------------------
-- The driver used to listen for a plate arriving and never for one leaving, so
-- the look stayed on a frame the game had put back in its pool and a mob that
-- had died was still on screen with its name and an empty bar. Seen in game on
-- 26 Nov 2026. The old suite fired only ADDED at this driver, which is how it
-- went unnoticed, so the registration itself is asserted here too.
do
    World()
    Addons("none")
    local ns, E = Classic({ namePlates = true, classColorPlates = false, fullPlates = false })
    Pass(ns)
    local P = E.Look.Plates
    local driver, uf = created[1], plates[1].UnitFrame
    Equal(driver.events["NAME_PLATE_UNIT_REMOVED"], true, "the driver listens for a plate going away")
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_ADDED", "nameplate1")
    Equal(P.dressed[uf], true, "a plate that arrives wears the look")
    Equal(P.byUnit["nameplate1"] == uf, true, "and its frame is kept against its token")
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_REMOVED", "nameplate1")
    Equal(P.dressed[uf], nil, "its unit going away takes the look off again")
    Equal(P.byUnit["nameplate1"], nil, "and forgets the token")
    -- By the time the game says the unit has gone it can already answer
    -- nothing for that token, so the look must come off the frame we were
    -- handed rather than one we ask for now.
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_ADDED", "nameplate1")
    local back = P.dressed[uf] == true
    -- Taking the look off hides our level, and the game hands the very same
    -- frame back for the next mob, so dressing it again has to show it.
    Equal(ownState[P.pieces[uf].level].shown, true, "the level comes back on a frame used again")
    local forUnit = C_NamePlate.GetNamePlateForUnit
    C_NamePlate.GetNamePlateForUnit = function() return nil end
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_REMOVED", "nameplate1")
    Equal(back and P.dressed[uf] == nil, true, "the look comes off even when the game no longer knows the token")
    C_NamePlate.GetNamePlateForUnit = forUnit
    -- A dead mob's plate, which the game keeps up mid-fight, is hidden, and
    -- shown again when it goes back to the game.
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_ADDED", "nameplate1")
    local isDead = _G.UnitIsDead
    _G.UnitIsDead = function(unit) return unit == "nameplate1" end
    P.Keep(uf)
    Equal(Last(uf.HealthBarsContainer, "SetAlpha")[1], 0, "a dead mob's bar hidden")
    Equal(Last(uf.CastBarsContainer, "SetAlpha")[1], 0, "and its cast bar")
    _G.UnitIsDead = function() return SECRET end
    P.Keep(uf)
    Equal(Last(uf.HealthBarsContainer, "SetAlpha")[1], 0, "a secret answer changes nothing")
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_REMOVED", "nameplate1")
    Equal(Last(uf.HealthBarsContainer, "SetAlpha")[1], 1, "shown again once the game takes the plate back")
    _G.UnitIsDead = isDead
    -- A secret token is never used as a table key, and nothing breaks.
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_ADDED", SECRET)
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_REMOVED", SECRET)
    Equal(P.byUnit[1] == nil, true, "a secret token is never kept")
end

-- Debuff Sizes on Nameplates ------------------------------------------------------
-- (Look/PlateDebuffs.lua, Look/PlateDebuffList.lua; Bigger CC Icons, which it
-- replaced, is gone.) On an enemy plate in EraUI's look: one of the game's
-- aura containers, made once per plate frame out of a fight, in a holder of
-- EraUI's own on the plate's aura frame, with Large, Medium and Small groups
-- (spell lists in, both lists out), each at its slider's size, a row each
-- from the game's debuff row upward; the game's debuff row and CC boxes
-- faded while it's on, given back when it's off, the plate leaves the look,
-- its side isn't allowed, it turns friendly or the unit goes. Never a
-- friendly plate, never a key on a plate, nothing at all while handed over.
local function GameBoxes(plate)
    local auras, tag = plate.UnitFrame.AurasFrame, S[plate].name
    local cc = Game(tag .. ".CrowdControlListFrame")
    local loss = Game(tag .. ".LossOfControlFrame")
    rawset(auras, "CrowdControlListFrame", cc)
    rawset(auras, "LossOfControlFrame", loss)
    return auras.DebuffListFrame, cc, loss
end
-- The last alpha put on a game box, as text, or "-" if never.
local function Alpha(box) local last = Last(box, "SetAlpha"); return last and string.format("%g", last[1]) or "-" end

-- The game's aura container, standing in: what it is told is kept, and as
-- each group is added it makes its icons (ten, as the game's batch) and runs
-- the group's look on each, as the game does.
local stand, standIns, standRefuse = {}, {}, {}
local buttonSize, dressed = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local function Button()
    local button = Own()
    rawset(button, "SetSize", function(self, w, h) buttonSize[self] = w .. "x" .. h end)
    rawset(button, "SetIcon", function(self) dressed[self] = true end)
    rawset(button, "GetFrameLevel", function() return 3 end)
    return button
end
local function StandIn(parent, template)
    local box = {}
    local rec = { parent = parent, template = template, groups = {}, order = {}, unit = "none", enabled = true, updates = 0, calls = {} }
    stand[box] = rec
    standIns[#standIns + 1] = box
    local function Method(name, fn)
        box[name] = function(_, ...)
            rec.calls[#rec.calls + 1] = name
            if standRefuse[name] then error("refused: " .. name) end
            if fn then return fn(...) end
        end
    end
    for _, name in ipairs({ "SetSize", "EnableMouse", "SetEditModePreviewEnabled" }) do Method(name) end
    Method("SetPoint", function(...) rec.point = { ... } end)
    Method("SetFlowLayoutAnchorPoint", function(point) rec.anchor = point end)
    Method("SetFlowLayoutGrowthDirection", function(across, up) rec.grow = across .. "," .. up end)
    Method("SetFlowLayoutMaximumLineSize", function(width) rec.lineSize = width end)
    Method("SetEnabled", function(on) rec.enabled = on end)
    Method("SetUnit", function(unit) rec.unit = unit end)
    Method("UpdateAllAuras", function() rec.updates = rec.updates + 1 end)
    Method("AddAuraGroup", function(key, filter, options)
        assert(rec.groups[key] == nil, "group " .. key .. " added twice")
        local group = { filter = filter, filters = options.candidateFilters, layout = options.layout, most = options.maxFrameCount,
            enabled = true, buttons = {} }
        rec.groups[key] = group
        rec.order[#rec.order + 1] = key
        for i = 1, rec.batch or 10 do
            group.buttons[i] = Button()
            options.initializeFrame(group.buttons[i])
        end
    end)
    Method("GetAuraGroupFrameCount", function(key) return #rec.groups[key].buttons end)
    Method("SetAuraGroupMaxFrameCount", function(key, most) rec.groups[key].most = most end)
    Method("SetAuraGroupCandidateFilters", function(key, filters) rec.groups[key].filters = filters end)
    Method("SetAuraGroupLayout", function(key, layout) rec.groups[key].layout = layout end)
    Method("SetAuraGroupEnabled", function(key, on) rec.groups[key].enabled = on end)
    return box
end
local function Settled(E, settings)
    E.GetSetting = function(_, key) return settings[key] end
    E.SetSetting = function(_, key, value) settings[key] = value end
end
local function Driver()
    for _, f in ipairs(created) do if f.scripts.OnUpdate and f.events.NAME_PLATE_UNIT_ADDED then return f end end
end
do
    World()
    Addons("none")
    AuraContainerStandIn, CustomAuraContainerSlotDefaultOptions = StandIn, {}
    local settings = {}
    local ns, E = Classic({ namePlates = true, classColorPlates = false, fullPlates = false })
    Settled(E, settings)
    local row1, cc1, loss1 = GameBoxes(plates[1])
    local row2, cc2, loss2 = GameBoxes(plates[2])
    local era = {}; assert(loadfile("Core/Init.lua"))("EraUI", era)
    local d = era.settingDefaults
    Equal(tostring(d.plateDebuffGroups) .. " " .. tostring(d.plateDebuffAnyone) .. " " .. tostring(d.plateDebuffLarge) .. " "
        .. tostring(d.plateDebuffMedium) .. " " .. tostring(d.plateDebuffSmall), "false false 34 26 20",
        "off by default, Everyone's Debuffs off, 34 / 26 / 20 px (Core/Init.lua)")
    Equal(d.plateDebuffLargeList == nil and d.plateDebuffMediumList == nil, true, "the lists have no default: nil is the built-in list")
    Equal(d.plateBigCC == nil and d.plateBigCCScale == nil and ns.RefreshPlateBigCC == nil, true, "Bigger CC Icons is gone")
    Pass(ns)
    local P = E.Look.Plates
    local G = P.Debuffs
    local uf1, uf2 = plates[1].UnitFrame, plates[2].UnitFrame
    local driver = Driver()
    local function Sweep(times) for _ = 1, times or 1 do driver.scripts.OnUpdate(driver, 0.2) end end
    Sweep(3)
    Equal(#standIns, 0, "off: no container made")
    Equal(Alpha(row1) .. Alpha(cc1) .. Alpha(loss1), "---", "off: the game's debuff row and CC boxes never touched")
    -- Switched on: the enemy gets a container, the friend none.
    settings.plateDebuffGroups = true
    Equal(ns.RefreshPlateDebuffs(), true, "switched on out of a fight: done at once")
    Equal(#standIns, 2, "on: two containers, for the enemy plate only")
    -- Above the name (Medium, Small) and beside the plate (Large).
    local box, sideBox = standIns[1], standIns[2]
    local rec, side = stand[box], stand[sideBox]
    Equal(G.states[uf1] ~= nil and G.states[uf1].boxes.above.container == box and G.states[uf1].boxes.side.container == sideBox
        and G.states[uf2] == nil, true, "kept in EraUI's own weak table, keyed by the enemy's unit frame; the friend has none")
    Equal(getmetatable(G.states).__mode, "k", "a weak table")
    Equal(rec.template .. " " .. side.template, "CustomAuraContainerTemplate CustomAuraContainerTemplate", "the game's own aura containers")
    local holder, sideHolder = rec.parent, side.parent
    Equal(ownState[holder] ~= nil and ownState[sideHolder] ~= nil and holder ~= sideHolder and Count(calls, "plate1.AurasFrame:CreateFrame"), 2,
        "each in a holder of EraUI's own, made on the plate's aura frame once")
    Equal(ownState[holder].point[1] .. " " .. tostring(ownState[holder].point[2] == row1) .. " " .. ownState[holder].point[3],
        "BOTTOMLEFT true BOTTOMLEFT", "the holder above at the game's debuff row's bottom left (above the name)")
    local sp = ownState[sideHolder].point
    Equal(sp[1] .. " " .. tostring(sp[2] == P.pieces[uf1].border) .. " " .. sp[3] .. " " .. sp[4] .. " " .. sp[5], "LEFT true RIGHT 4 0",
        "the side holder 4 right of EraUI's border (past its level slot), centred on the bar, where the game's CC box sat")
    Equal(tostring(rec.anchor) .. " " .. tostring(rec.grow), "BOTTOMLEFT 1,1", "rows above from the bottom left, growing right and up")
    Equal(tostring(side.anchor) .. " " .. tostring(side.grow), "LEFT 1,-1", "Large in one line from its left end, centred, growing right")
    Equal(table.concat(rec.order, ",") .. " / " .. table.concat(side.order, ","), "M,S / L", "Medium and Small above, Large beside")
    local L, M, Sm = side.groups.L, rec.groups.M, rec.groups.S
    Equal(L.filter .. " | " .. M.filter .. " | " .. Sm.filter, "HARMFUL | HARMFUL|PLAYER | HARMFUL|PLAYER", "Large anyone's, Medium and Small yours")
    Equal(tostring(L.filters.isFromPlayerOrPlayerPet) .. " " .. tostring(M.filters.isFromPlayerOrPlayerPet) .. " "
        .. tostring(Sm.filters.isFromPlayerOrPlayerPet), "nil true true", "the source flag only on yours")
    local inL, inM, outS = L.filters.includeSpellIDs, M.filters.includeSpellIDs, Sm.filters.excludeSpellIDs
    Equal(inL[2094] and inL[1833] and inL[10890] and inL[3355] and inL[12294] == nil, true,
        "Large by spell ID: Blind, Cheap Shot, every rank of Psychic Scream, Freezing Trap's effect; not Mortal Strike")
    Equal(inM[12294] and inM[21553] and inM[7373] and inM[13224] and inM[2094] == nil, true,
        "Medium: Mortal Strike's ranks, Hamstring, Wound Poison's debuff; not Blind")
    Equal(Sm.filters.includeSpellIDs == nil and outS[2094] and outS[12294] and outS[772] == nil, true,
        "Small: every debuff but the two lists (Rend shows there)")
    Equal(L.layout.layoutIndex .. M.layout.layoutIndex .. Sm.layout.layoutIndex .. " "
        .. tostring(M.layout.forceNewLine or Sm.layout.forceNewLine) .. " " .. Sm.layout.groupSpacing .. " " .. M.layout.elementSpacing .. " "
        .. tostring(rec.lineSize) .. " " .. tostring(side.lineSize), "112 false 2 2 128 nil",
        "above: Medium then Small side by side on one line, 2 apart, a new line only past the plate's 128 px; Large alone beside")
    Equal(L.layout.elementWidth .. " " .. M.layout.elementHeight .. " " .. Sm.layout.elementWidth, "34 26 20", "laid out at 34, 26 and 20")
    Equal(buttonSize[L.buttons[1]] .. " " .. buttonSize[M.buttons[10]] .. " " .. buttonSize[Sm.buttons[5]], "34x34 26x26 20x20",
        "each icon dressed at its size as its group was added")
    Equal(dressed[L.buttons[10]] and dressed[Sm.buttons[1]], true, "every icon made then took its look")
    Equal(L.most .. " " .. M.most .. " " .. Sm.most, "4 6 8", "4 Large, 6 Medium and 8 Small at most")
    Equal(rec.unit .. " " .. tostring(rec.enabled) .. " " .. side.unit .. " " .. tostring(side.enabled), "nameplate1 true nameplate1 true",
        "both pointed at the plate's unit and on")
    Equal(Alpha(row1) .. Alpha(cc1) .. Alpha(loss1), "000", "the game's debuff row and CC boxes faded on the enemy")
    Equal(Alpha(row2) .. Alpha(cc2) .. Alpha(loss2), "---", "the friend's left alone")
    -- Sizes follow the sliders, clamped; one unreadable is the default.
    settings.plateDebuffLarge, settings.plateDebuffMedium, settings.plateDebuffSmall = 50, 14, 60
    Equal(ns.RefreshPlateDebuffs(), true, "new sizes out of a fight: at once")
    Equal(buttonSize[L.buttons[1]] .. " " .. buttonSize[M.buttons[1]] .. " " .. buttonSize[Sm.buttons[1]] .. " " .. L.layout.elementWidth
        .. " " .. M.layout.elementHeight .. " " .. Sm.layout.elementWidth, "50x50 14x14 60x60 50 14 60", "the icons and their rows at the sliders' sizes")
    for _, case in ipairs({ { 900, "60x60" }, { 2, "14x14" }, { "big", "34x34" }, { 0 / 0, "34x34" }, { 33.6, "34x34" } }) do
        settings.plateDebuffLarge = case[1]
        ns.RefreshPlateDebuffs()
        Equal(buttonSize[L.buttons[4]], case[2], "Large Size " .. tostring(case[1]) .. ": " .. case[2])
    end
    settings.plateDebuffLarge, settings.plateDebuffMedium, settings.plateDebuffSmall = nil, nil, nil
    ns.RefreshPlateDebuffs()
    Equal(#rec.order .. " " .. #side.order .. " " .. #standIns, "2 1 2", "new sizes add no group and no container")
    -- Everyone's Debuffs: the anyone's pair, made the first time, one pair on at a time.
    settings.plateDebuffAnyone = true
    ns.RefreshPlateDebuffs()
    Equal(table.concat(rec.order, ",") .. " / " .. table.concat(side.order, ","), "M,S,MA,SA / L",
        "Everyone's Debuffs: an anyone's Medium and Small added above the first time")
    local MA, SA = rec.groups.MA, rec.groups.SA
    Equal(MA.filter .. " " .. SA.filter .. " " .. tostring(MA.filters.isFromPlayerOrPlayerPet) .. " " .. tostring(SA.filters.isFromPlayerOrPlayerPet),
        "HARMFUL HARMFUL nil nil", "anyone's: no PLAYER in the filter, no source flag")
    Equal(MA.filters.includeSpellIDs[12294] and SA.filters.excludeSpellIDs[2094] and MA.layout.layoutIndex == 1 and SA.layout.layoutIndex == 2,
        true, "the same lists, the same rows")
    Equal(tostring(M.enabled) .. tostring(Sm.enabled) .. tostring(MA.enabled) .. tostring(SA.enabled) .. tostring(L.enabled),
        "falsefalsetruetruetrue", "only one pair on; Large always")
    settings.plateDebuffAnyone = false
    ns.RefreshPlateDebuffs()
    Equal(#rec.order .. " " .. tostring(M.enabled) .. tostring(Sm.enabled) .. tostring(MA.enabled) .. tostring(SA.enabled),
        "4 truetruefalsefalse", "off again: yours back on, nothing new added")
    -- A changed list reaches the plates; an ID this client doesn't know is left out.
    settings.plateDebuffLargeList = { { name = "Rend", ids = { 772, 6546 } } }
    ns.RefreshPlateDebuffs()
    Equal(tostring(L.filters.includeSpellIDs[772]) .. " " .. tostring(L.filters.includeSpellIDs[2094]) .. " "
        .. tostring(Sm.filters.excludeSpellIDs[6546]) .. " " .. tostring(Sm.filters.excludeSpellIDs[2094]), "true nil true nil",
        "your Large list: Rend big, Blind small now")
    settings.plateDebuffLargeList = nil
    C_Spell = { GetSpellInfo = function(id) if id == 19386 or id == 24132 or id == 24133 then return nil end return { name = "Spell" } end }
    ns.RefreshPlateDebuffs()
    Equal(tostring(L.filters.includeSpellIDs[19386]) .. " " .. tostring(L.filters.includeSpellIDs[2094]), "nil true",
        "an ID the game doesn't know is left out (Wyvern Sting's, here)")
    C_Spell = nil
    -- In a fight: what's new for the containers waits for its end.
    InCombatLockdown = function() return true end
    settings.plateDebuffMedium = 40
    Equal(ns.RefreshPlateDebuffs(), false, "a size moved in a fight: waits, and says so")
    Equal(buttonSize[M.buttons[1]] .. " " .. Alpha(row1), "26x26 0", "the icons as they were; the plate keeps its look")
    -- A plate first seen in a fight keeps the game's icons until it ends.
    plates[3] = Plate(3)
    levels.nameplate3, canAttack.nameplate3 = 20, true
    local row3, cc3 = GameBoxes(plates[3])
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_ADDED", "nameplate3")
    Sweep()
    Equal(#standIns .. " " .. Alpha(row3) .. Alpha(cc3), "2 --", "a new plate in a fight: no container, the game's icons left as they are")
    InCombatLockdown = function() return false end
    Sweep()
    Equal(buttonSize[M.buttons[1]], "40x40", "the fight over: the sweep applies the new size")
    Equal(#standIns .. " " .. Alpha(row3) .. " " .. stand[standIns[3]].unit .. " " .. stand[standIns[4]].unit, "4 0 nameplate3 nameplate3",
        "and the new plate gets its own two, the game's row faded")
    settings.plateDebuffMedium = nil
    ns.RefreshPlateDebuffs()
    -- Switched off in a fight: the game's icons back at once; on again with its container made: at once too.
    InCombatLockdown = function() return true end
    settings.plateDebuffGroups = false
    ns.RefreshPlateDebuffs()
    Equal(Alpha(row1) .. " " .. tostring(rec.enabled), "1 false", "switched off in a fight: the container off, the game's icons back at once")
    settings.plateDebuffGroups = true
    Equal(ns.RefreshPlateDebuffs(), true, "on again in a fight, its container already made: at once")
    Equal(Alpha(row1) .. " " .. tostring(rec.enabled), "0 true", "and the plate has it again")
    InCombatLockdown = function() return false end
    -- The unit going: switched off (which clears it); coming back: on and read again.
    local updates = rec.updates
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_REMOVED", "nameplate1")
    Equal(tostring(rec.enabled) .. " " .. tostring(side.enabled) .. " " .. Alpha(row1) .. Alpha(cc1) .. Alpha(loss1), "false false 111",
        "the unit going: both off, the game's boxes back")
    local units = Count(rec.calls, "SetUnit")
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_ADDED", "nameplate1")
    Equal(tostring(rec.enabled) .. " " .. Alpha(row1) .. " " .. Count(rec.calls, "SetUnit") .. " " .. tostring(rec.updates > updates),
        "true 0 " .. (units + 1) .. " true", "back: on, pointed at the unit again (let go as it went) and read again")
    -- Let go as it goes: a switched-off container never watches an old unit
    -- (the battleground spam, 8 Dec 2026).
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_REMOVED", "nameplate1")
    Equal(tostring(rec.unit) .. " " .. tostring(side.unit), "nil nil", "the unit going: both containers let it go")
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_ADDED", "nameplate1")
    Equal(tostring(rec.unit) .. " " .. tostring(rec.enabled), "nameplate1 true", "and back on it as it comes back")
    -- The game hands the frame another unit token: the container follows.
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_REMOVED", "nameplate1")
    rawset(uf1, "unit", "nameplate9"); rawset(plates[1], "namePlateUnitToken", "nameplate9")
    levels.nameplate9, canAttack.nameplate9 = 20, true
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_ADDED", "nameplate9")
    Equal(rec.unit .. " " .. side.unit .. " " .. tostring(rec.enabled) .. " " .. #standIns, "nameplate9 nameplate9 true 4",
        "a reused frame: both pointed at its new unit, no new container")
    -- The game saying no to a new unit (in a fight): off, the game's icons back; asked again next sweep.
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_REMOVED", "nameplate9")
    rawset(uf1, "unit", "nameplate1"); rawset(plates[1], "namePlateUnitToken", "nameplate1")
    standRefuse.SetUnit = true
    driver.scripts.OnEvent(driver, "NAME_PLATE_UNIT_ADDED", "nameplate1")
    Equal(tostring(rec.unit) .. " " .. tostring(rec.enabled) .. " " .. Alpha(row1) .. " " .. ownState[holder].alpha .. ownState[sideHolder].alpha,
        "nil false 1 00", "the game says no: off and out of sight (the old unit let go), the game's own icons back")
    standRefuse.SetUnit = nil
    Sweep()
    Equal(rec.unit .. " " .. side.unit .. " " .. tostring(rec.enabled) .. " " .. Alpha(row1) .. " " .. ownState[holder].alpha .. ownState[sideHolder].alpha,
        "nameplate1 nameplate1 true 0 11", "the next sweep asks again")
    -- Turned friendly (or a secret answer): off; an enemy again: on.
    isFriend.nameplate1 = true
    Sweep()
    Equal(tostring(rec.enabled) .. " " .. Alpha(row1), "false 1", "turned friendly: off, the game's icons back")
    isFriend.nameplate1 = false
    UnitIsFriend = function() return SECRET end
    Sweep()
    Equal(tostring(rec.enabled), "false", "a secret answer counts as a friend")
    UnitIsFriend = function(_, unit) return isFriend[unit] == true end
    Sweep()
    Equal(tostring(rec.enabled) .. " " .. Alpha(row1), "true 0", "an enemy again: on")
    -- The look off, or its side no longer allowed: let go.
    ns.db.namePlates = false
    Pass(ns)
    Equal(tostring(rec.enabled) .. " " .. Alpha(row1) .. Alpha(cc1) .. Alpha(loss1), "false 111", "the look switched off: off, the game's icons back")
    ns.db.namePlates = true
    Pass(ns)
    Equal(tostring(rec.enabled) .. " " .. Alpha(row1), "true 0", "the look back on: on again")
    ns.PlateAllowed = function(unitFrame) return unitFrame ~= uf1 end
    Sweep()
    Equal(tostring(rec.enabled) .. " " .. Alpha(row1), "false 1", "its side not allowed: let go")
    ns.PlateAllowed = function() return true end
    Sweep()
    Equal(tostring(rec.enabled), "true", "allowed again: on")
    -- Switched off: every container off, every game box back, and the sweep leaves them be.
    settings.plateDebuffGroups = false
    Equal(ns.RefreshPlateDebuffs(), true, "switched off: at once")
    Equal(tostring(rec.enabled) .. tostring(side.enabled) .. " " .. Alpha(row1) .. Alpha(cc1) .. Alpha(loss1) .. " "
        .. tostring(stand[standIns[3]].enabled) .. tostring(stand[standIns[4]].enabled) .. " " .. Alpha(row3), "falsefalse 111 falsefalse 1",
        "off: every container off, every game box back")
    local before = #rec.calls + #side.calls
    Sweep(3)
    Equal(#rec.calls + #side.calls, before, "off: the sweep never touches a container")
    Equal(Alpha(row2) .. Alpha(cc2) .. Alpha(loss2) .. " " .. tostring(G.states[uf2]), "--- nil", "the friend was never touched")
    Equal(table.concat(writes, " "), "", "never a key written on a plate")
    -- No aura containers on this client: nothing made, nothing faded.
    CustomAuraContainerSlotDefaultOptions = nil
    settings.plateDebuffGroups = true
    ns.RefreshPlateDebuffs()
    Sweep()
    Equal(#standIns .. " " .. Alpha(row1), "4 1", "no aura containers in the game: the game's own icons stay")
    AuraContainerStandIn, CustomAuraContainerSlotDefaultOptions = nil, nil
end
-- A container the game won't make: said once, not tried again on that plate,
-- the game's own icons kept; a group made with fewer icons never shows more.
do
    World()
    Addons("none")
    CustomAuraContainerSlotDefaultOptions = {}
    AuraContainerStandIn = function() error("no containers here") end
    local settings = { plateDebuffGroups = true }
    local ns, E = Classic({ namePlates = true, classColorPlates = false, fullPlates = false })
    Settled(E, settings)
    local printed = {}
    E.Print = function(_, text) printed[#printed + 1] = text end
    local row1 = GameBoxes(plates[1])
    Pass(ns)
    local driver = Driver()
    for _ = 1, 3 do driver.scripts.OnUpdate(driver, 0.2) end
    ns.RefreshPlateDebuffs()
    Equal(#printed .. " " .. tostring(printed[1] and printed[1]:find("Debuff Sizes on Nameplates could not start on a plate: ", 1, true) ~= nil
        and printed[1]:find("no containers here", 1, true) ~= nil),
        "1 true", "said once, with the reason")
    Equal(Alpha(row1) .. " " .. tostring(E.Look.Plates.Debuffs.states[plates[1].UnitFrame]), "- false", "not tried again; the game's icons kept")
    -- Fewer icons made than a group may show: its most is cut to them.
    World()
    Addons("none")
    AuraContainerStandIn = function(parent, template)
        local made = StandIn(parent, template)
        stand[made].batch = 3
        return made
    end
    ns, E = Classic({ namePlates = true, classColorPlates = false, fullPlates = false })
    Settled(E, settings)
    GameBoxes(plates[1])
    Pass(ns)
    local rec, side = stand[standIns[#standIns - 1]], stand[standIns[#standIns]]
    Equal(side.groups.L.most .. " " .. rec.groups.M.most .. " " .. rec.groups.S.most, "3 3 3", "never more icons showing than were made")
    AuraContainerStandIn, CustomAuraContainerSlotDefaultOptions = nil, nil
end
-- Handed over: switching it on, sizes, Everyone's Debuffs, the sweep: no plate touched.
do
    World()
    Addons("fen")
    AuraContainerStandIn, CustomAuraContainerSlotDefaultOptions = StandIn, {}
    local made = #standIns
    local settings = { plateDebuffGroups = true, plateDebuffAnyone = true, plateDebuffLarge = 50 }
    local ns, E = Classic({ namePlates = true, classColorPlates = false, fullPlates = false })
    Settled(E, settings)
    local row1, cc1 = GameBoxes(plates[1])
    Pass(ns)
    Equal(ns.RefreshPlateDebuffs(), true, "FEN loaded: nothing to wait for")
    settings.plateDebuffLarge = 60
    ns.RefreshPlateDebuffs()
    Equal(#standIns == made and #calls == 0 and asked == 0 and #created == 0 and Alpha(row1) .. Alpha(cc1) == "--", true,
        "FEN loaded: Debuff Sizes on Nameplates touches no plate, asks for none and makes nothing")
    AuraContainerStandIn, CustomAuraContainerSlotDefaultOptions = nil, nil
end
-- The lists themselves (Look/PlateDebuffList.lua): by name or ID, every
-- rank, never twice; remove; reset; a saved list read safely; sizes.
do
    World()
    Addons("none")
    local settings = {}
    local ns, E = Classic({ namePlates = true, classColorPlates = false, fullPlates = false })
    Settled(E, settings)
    local saves, refreshes = 0, 0
    E.SaveSettings = function() saves = saves + 1 end
    -- (The second change is made "in a fight": the plates say they wait.)
    ns.RefreshPlateDebuffs = function() refreshes = refreshes + 1; return refreshes ~= 2 end
    E.TrainingData = { classes = { WARRIOR = { { 772, 4, 0, 0, 100, "Rend", "Rank 1" }, { 6546, 10, 772, 0, 600, "Rend", "Rank 2" } } } }
    C_Spell = { GetSpellInfo = function(what)
        if what == 772 or what == 6546 or what == "Rend" then return { name = "Rend", spellID = 772 } end
        if what == 11597 or what == "Sunder Armor" then return { name = "Sunder Armor", spellID = 11597 } end
        if what == 2094 then return { name = "Blind", spellID = 2094 } end
        return nil
    end }
    local Lists = E.PlateDebuffLists
    -- The built-in lists: every name once, every ID a whole number on one list only.
    local names, ids, bad = {}, {}, {}
    for _, which in ipairs({ "large", "medium" }) do
        for _, default in ipairs(Lists.DEFAULTS[which]) do
            if names[default[1]] then bad[#bad + 1] = default[1] end
            names[default[1]] = true
            for _, id in ipairs(default[2]) do
                if type(id) ~= "number" or id % 1 ~= 0 or ids[id] then bad[#bad + 1] = tostring(id) end
                ids[id] = true
            end
        end
    end
    Equal(table.concat(bad, ","), "", "no name twice, no ID twice or on both lists")
    Equal(#Lists.Entries("large") .. " " .. #Lists.Entries("medium") .. " " .. tostring(Lists.IsDefault("large")), "26 14 true",
        "26 Large and 14 Medium, until you change one")
    local wanted = "Blind,Sap,Gouge,Kidney Shot,Cheap Shot,Fear,Psychic Scream,Intimidating Shout,Howl of Terror,Polymorph,"
        .. "Hammer of Justice,Death Coil,Seduction,Spell Lock,Intimidation,Hibernate,Freezing Trap,Scatter Shot,Wyvern Sting,"
        .. "Bash,Pounce,Charge Stun,Intercept Stun,Concussion Blow,War Stomp,Mind Control"
    local got = {}
    for _, entry in ipairs(Lists.Entries("large")) do got[#got + 1] = entry.name end
    Equal(table.concat(got, ","), wanted, "Large: the approved crowd control")
    got = {}
    for _, entry in ipairs(Lists.Entries("medium")) do got[#got + 1] = entry.name end
    Equal(table.concat(got, ","), "Mortal Strike,Wound Poison,Aimed Shot,Hamstring,Crippling Poison,Frost Nova,Entangling Roots,Counterspell,Kick,Silence,"
        .. "Disarm,Viper Sting,Curse of Tongues,Feral Charge",
        "Medium: the approved key debuffs")
    -- Pets' crowd control: the felhunter's Spell Lock goes by its silence on
    -- the target (24259) as well as the pet's two ranks; the hunter pet's
    -- Intimidation by its stun (24394).
    local large = {}
    for _, entry in ipairs(Lists.Entries("large")) do large[entry.name] = table.concat(entry.ids, ",") end
    Equal(large["Spell Lock"] .. " / " .. large.Intimidation .. " / " .. large.Seduction, "24259,19244,19647 / 24394,19577 / 6358",
        "pet crowd control on Large: Spell Lock's silence, Intimidation's stun, Seduction")
    local resolved = Lists.Resolve("spell lock")
    Equal(resolved.name .. " " .. table.concat(resolved.ids, ","), "Spell Lock 24259,19244,19647", "typing Spell Lock finds the silence, not only the pet's ability")
    C_Spell.GetSpellInfo = (function(ask) return function(what)
        if what == 19244 then return { name = "Spell Lock", spellID = 19244 } end
        return ask(what)
    end end)(C_Spell.GetSpellInfo)
    resolved = Lists.Resolve("19244")
    Equal(resolved.name .. " " .. tostring(table.concat(resolved.ids, ","):find("24259", 1, true) ~= nil), "Spell Lock true",
        "the pet's ability ID brings the silence with it")
    -- Suggestions as you type: debuffs and crowd control of every class and pet, one per name, best first.
    local function Names(list) local out = {} for _, row in ipairs(list) do out[#out + 1] = row.name .. "=" .. tostring(row.who) end return table.concat(out, ",") end
    Equal(Names(Lists.Suggest("spe")), "Spell Lock=Warlock pet,Counterspell=Mage,Counterspell - Silenced=Mage",
        "spe: Spell Lock first (a warlock pet's), then the names holding it")
    Equal(Names(Lists.Suggest("lock")), "Spell Lock=Warlock pet", "a word in the name: lock finds Spell Lock")
    local ham = Lists.Suggest("ham")
    Equal(Names(ham), "Hammer of Justice=Paladin,Hamstring=Warrior,Improved Hamstring=Warrior", "names starting with it first, A to Z, then holding it")
    Equal(ham[1].spell, 853, "each with a spell ID for its icon")
    Equal(#Lists.Suggest("s") .. " " .. #Lists.Suggest("s", 3), "8 3", "at most 8, or as many as asked")
    Equal(#Lists.Suggest("") + #Lists.Suggest("  ") + #Lists.Suggest("2094") + #Lists.Suggest("zzzz"), 0, "nothing for an empty box, a number or no match")
    local pool = {}
    for _, row in ipairs(Lists.Suggest("i", 999)) do pool[row.name] = row.who end
    Equal(tostring(pool.Intimidation) .. " " .. tostring(pool["Mind Control"]) .. " " .. tostring(pool["Flash Heal"]), "Hunter pet Priest nil",
        "every class and pet's debuffs, never a heal")
    -- Added by name: any case, spaces trimmed, every rank.
    local fine, said = Lists.Add("large", "  rend ")
    Equal(tostring(fine) .. " " .. said, "true Added Rend to Large.", "added by name")
    local list = settings.plateDebuffLargeList
    Equal(list[#list].name .. " " .. table.concat(list[#list].ids, ",") .. " " .. #list, "Rend 772,6546,6547,6548,11572,11573,11574 27",
        "a name counts for all its ranks")
    Equal(saves .. " " .. refreshes .. " " .. tostring(Lists.IsDefault("large")), "1 1 false", "saved once changed, the plates told")
    -- By ID: found by its name, never on two lists; unknown ones refused.
    fine, said = Lists.Add("large", "6546")
    Equal(tostring(fine) .. " " .. said, "false Rend is already on the Large list.", "by ID: known by its name, never twice")
    fine, said = Lists.Add("medium", "11597")
    Equal(tostring(fine) .. " " .. said, "true Added Sunder Armor to Medium. The plates change when this fight ends.",
        "a spell ID of one the trainers don't list: that ID; added in a fight, said")
    local medium = settings.plateDebuffMediumList
    Equal(medium[#medium].name .. " " .. table.concat(medium[#medium].ids, ","), "Sunder Armor 11597,7386,7405,8380,11596",
        "the game's name for it, and its other ranks")
    fine, said = Lists.Add("large", "blind")
    Equal(tostring(fine) .. " " .. said, "false Blind is already on the Large list.", "a default by name, any case")
    -- On the other list: moved, never on two.
    fine, said = Lists.Add("medium", "rend")
    Equal(tostring(fine) .. " " .. said, "true Moved Rend from Large to Medium.",
        "added to the other list: moved there")
    Equal(tostring(Lists.Find("Rend")) .. " " .. #settings.plateDebuffLargeList .. " " .. settings.plateDebuffMediumList[#settings.plateDebuffMediumList].name,
        "medium 26 Rend", "off Large, last on Medium")
    fine, said = Lists.Add("large", "Rend")
    Equal(tostring(fine) .. " " .. tostring(Lists.Find("Rend")) .. " " .. #settings.plateDebuffLargeList, "true large 27", "and back")
    for _, case in ipairs({ { "Made Up Spell", "No spell called Made Up Spell found. Try its spell ID." },
        { "999999", "No spell has the ID 999999." }, { "  ", "Type a spell's name or ID." }, { "1.5", "That isn't a spell ID." } }) do
        fine, said = Lists.Add("medium", case[1])
        Equal(tostring(fine) .. " " .. said, "false " .. case[2], "refused: " .. case[1])
    end
    -- Removed, by place.
    local name = Lists.Remove("large", 1)
    Equal(name .. " " .. #Lists.Entries("large") .. " " .. Lists.Entries("large")[1].name, "Blind 26 Sap", "taken off: Blind")
    Equal(Lists.Remove("large", 99), nil, "nothing there: nothing taken")
    -- Reset: nothing saved, the built-in list back.
    Lists.Reset("large")
    Equal(tostring(settings.plateDebuffLargeList) .. " " .. #Lists.Entries("large") .. " " .. tostring(Lists.IsDefault("large")), "nil 26 true",
        "Reset: the list EraUI comes with")
    -- A saved list read safely; an emptied one stays empty.
    settings.plateDebuffMediumList = { { name = "Kick", ids = { 1766, "x", 1766, 0 / 0, -3, 1.5 } }, { name = "", ids = { 1 } }, "junk",
        { name = "Nothing", ids = {} } }
    local entries = Lists.Entries("medium")
    Equal(#entries .. " " .. entries[1].name .. " " .. table.concat(entries[1].ids, ","), "1 Kick 1766", "bad IDs, names and entries left out")
    settings.plateDebuffMediumList = {}
    Equal(#Lists.Entries("medium") .. " " .. tostring(Lists.IsDefault("medium")), "0 false", "an emptied list stays empty")
    -- Sizes: 14 to 60, whole, the default when unreadable.
    for _, case in ipairs({ { 99, 60 }, { 3, 14 }, { "x", 20 }, { 0 / 0, 20 }, { 33.4, 33 } }) do
        settings.plateDebuffSmall = case[1]
        Equal(Lists.Size("small"), case[2], "Small Size " .. tostring(case[1]))
    end
    Equal(Lists.Size("large") .. " " .. Lists.Size("medium"), "34 26", "34 and 26 until moved")
    C_Spell = nil
end

Equal(table.concat(reported, " || "), "", "no error handed to the game's error handler")
print("Nameplate handover checks passed: " .. checks .. " assertions.")
