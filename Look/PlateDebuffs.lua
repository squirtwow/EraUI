-- Debuff Sizes on Nameplates (/era > Frames & Nameplates > Nameplates, under
-- Enemy Nameplates): on an enemy plate wearing EraUI's look, its debuffs at
-- three sizes: Large (crowd control) beside the plate on the right, where the
-- game's crowd control box sat (Squirt, 7 Dec 2026: "i liked cs showing on
-- the side like before"), and Medium (key debuffs) and Small (every other
-- one) in rows above the name. The lists and
-- sizes are /era's (Look/PlateDebuffList.lua). Meanwhile the game's own
-- debuff row and crowd control box on that plate are faded, so nothing
-- shows twice; they come back when it's off, the plate leaves the look, or
-- the unit goes.
--
-- In a fight the game tells addons nothing about auras, so nothing here
-- reads one. Each plate gets two of the game's own aura containers
-- (CustomAuraContainerTemplate), which fill themselves in from the hidden
-- aura data, in a fight too: a group for each size, Large and Medium by
-- spell ID (includeSpellIDs), Small by every ID on neither list
-- (excludeSpellIDs). The game only lets spell IDs pick debuffs on a unit you
-- can't assist, which an enemy plate is. A container lays its groups out
-- itself, and nothing may be anchored to one, so each has a holder of its
-- own: the side one (Large) just right of EraUI's border and its level
-- slot, centred on the bar, growing right; the one above (Medium, then
-- Small, side by side on one line, bottoms lined up, a new line upward only
-- past the plate's width) from where the game's debuff row sits (its
-- bottom left, Look/PlateDress.lua pins it above the name).
--
-- Large always shows anyone's crowd control (someone else's Fear or Blind
-- too). Medium and Small show only yours ("HARMFUL|PLAYER" and
-- isFromPlayerOrPlayerPet), or anyone's with Everyone's Debuffs ticked. A
-- group's filter is fixed as it is added, so anyone's Medium and Small are
-- a second pair of groups, made the first time they are wanted; only one
-- pair is on at a time.
--
-- A plate's two containers are made once per plate frame, out of a fight (a
-- plate first seen in one keeps the game's own icons until it ends), each
-- in a holder frame of EraUI's own on the plate's aura frame, and kept in
-- weak tables keyed by the plate's unit frame: never a key on a game frame.
-- The game reuses its plate frames, so a unit arriving points both
-- containers at its token (SetUnit) and switches them on, and the unit
-- going switches them off, which clears them. Each icon takes its look only while EraUI adds its group (the
-- container never runs EraUI's code while it updates), and a group never
-- shows more icons than were made then. New sizes, lists and Everyone's
-- Debuffs reach the containers out of a fight; one changed in a fight waits
-- for its end (the 0.2 s sweep, P.Keep, applies it).
local _, EraUI = ...
local ns = EraUI.Classic
local Look = EraUI.Look
local P = Look.Plates

local G = {}
P.Debuffs = G

-- unit frame: { boxes = { above = { holder, container }, side = { ... } }, groups, buttons, sizes, unit, on, version }
G.states = Look.Weak()
G.faded = Look.Weak()  -- unit frame: true while the game's debuff row and CC box are faded
G.version = 1          -- goes up with every change of sizes, lists or Everyone's Debuffs
G.deferred = false     -- something waited for the fight to end since the last refresh

local GAP = 2
local SIDE_GAP = 4 -- between the border's right end (its level slot) and the first Large icon
local ROW_WIDTH = 128 -- the line over the name wraps past the plate's width (EraUI's 128 px border)
-- Each group: its size, its container (side or above), the game's filter
-- (fixed once added), the most icons it shows, and its row. Medium and
-- Small have a yours-only pair (M, S) and an anyone's pair (MA, SA).
local GROUPS = {
    L = { size = "large", box = "side", filter = "HARMFUL", most = 4, row = 1 },
    M = { size = "medium", box = "above", filter = "HARMFUL|PLAYER", mine = true, most = 6, row = 1 },
    S = { size = "small", box = "above", filter = "HARMFUL|PLAYER", mine = true, rest = true, most = 8, row = 2 },
    MA = { size = "medium", box = "above", filter = "HARMFUL", most = 6, row = 1 },
    SA = { size = "small", box = "above", filter = "HARMFUL", rest = true, most = 8, row = 2 },
}
local MINE, ANYONE = { "M", "S" }, { "MA", "SA" }
local BOXES = { "above", "side" }
G.GROUPS, G.MINE, G.ANYONE, G.BOXES, G.SIDE_GAP, G.ROW_WIDTH = GROUPS, MINE, ANYONE, BOXES, SIDE_GAP, ROW_WIDTH

local function Lists() return EraUI.PlateDebuffLists end

local function Setting(key)
    if type(EraUI.GetSetting) ~= "function" then return nil end
    local fine, value = pcall(EraUI.GetSetting, EraUI, key)
    if fine then return value end
    return nil
end

-- The game's aura containers exist on this client.
function G.Available()
    return CustomAuraContainerSlotDefaultOptions ~= nil and Lists() ~= nil
end

-- In a battleground or arena. There the game locks enemy players' auras,
-- and our containers (an addon's) hitting them spammed "attempted to iterate
-- a table that cannot be accessed while tainted" (Squirt, 7 Dec 2026): the
-- game's own debuff icons stay there instead.
function G.InPvP()
    if type(IsInInstance) ~= "function" then return false end
    local fine, inside, kind = pcall(IsInInstance)
    if not fine or Look.Secret(kind) then return false end
    return inside == true and (kind == "pvp" or kind == "arena")
end

-- An enemy player's plate, anywhere: the game locks a player's auras from
-- addons in battlegrounds (the check above didn't catch Squirt's, 8 Dec
-- 2026, so the spam came back) and likely in world PvP too, so a player
-- keeps the game's own icons. An answer the game won't give counts as a
-- player, to be safe.
function G.Player(unitFrame)
    local unit = unitFrame and unitFrame.unit
    if type(unit) ~= "string" or Look.Secret(unit) or type(UnitIsPlayer) ~= "function" then return true end
    local fine, player = pcall(UnitIsPlayer, unit)
    if not fine or Look.Secret(player) then return true end
    return player == true
end

-- A plate that gets them: the option on, the plate in the look, an enemy
-- that isn't a player, outside a battleground or arena.
function G.Wanted(unitFrame)
    return P.active == true and P.dressed[unitFrame] == true and Setting("plateDebuffGroups") == true
        and G.Available() and P.Enemy(unitFrame) and not G.InPvP() and not G.Player(unitFrame)
end

---------------------------------------------------------------------------
-- What each group is told
---------------------------------------------------------------------------

-- The lists' IDs, worked out once per change.
local sets, setsVersion
local function Sets()
    if sets and setsVersion == G.version then return sets end
    local large, medium = Lists().IDs("large"), Lists().IDs("medium")
    local rest = {}
    for id in pairs(large) do rest[id] = true end
    for id in pairs(medium) do rest[id] = true end
    sets, setsVersion = { large = large, medium = medium, rest = rest }, G.version
    return sets
end

function G.Filters(key)
    local spec = GROUPS[key]
    local out = {}
    if spec.rest then out.excludeSpellIDs = Sets().rest
    else out.includeSpellIDs = Sets()[spec.size] end
    if spec.mine then out.isFromPlayerOrPlayerPet = true end
    return out
end

-- Medium then Small side by side on one line over the name, bottoms lined
-- up (Squirt, 7 Dec 2026: "next to each other ... not stacked"), a new line
-- only past the plate's width (ROW_WIDTH, the container's line size).
function G.Layout(key)
    local spec = GROUPS[key]
    local size = Lists().Size(spec.size)
    return { layoutIndex = spec.row, forceNewLine = false, elementSpacing = GAP, lineSpacing = GAP, groupSpacing = GAP,
        groupLineSpacing = GAP, elementWidth = size, elementHeight = size }
end

-- The pair of Medium and Small groups in use, and the other.
local function Pairs()
    if Lists().Anyone() then return ANYONE, MINE end
    return MINE, ANYONE
end

---------------------------------------------------------------------------
-- The icons
---------------------------------------------------------------------------

-- The countdown's font for each size, made once and sized with it.
local fonts = {}
local function Font(which, size)
    if type(CreateFont) ~= "function" then return nil end
    local font = fonts[which]
    if not font then
        font = CreateFont("EraUIPlateDebuff" .. Lists().NAMES[which])
        fonts[which] = font
    end
    local points = math.max(7, math.floor(size * .4 + .5))
    if font.points ~= points and type(font.SetFont) == "function" then
        font:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", points, "OUTLINE")
        font.points = points
    end
    return font
end

-- The group being added right now: its size, its icons so far and its font.
-- Its look runs only then (see the top of the file).
local adding

local function Dress(button)
    local now = adding
    if not now then return end
    button:SetSize(now.size, now.size)
    button:EnableMouse(false)
    local edge = button:CreateTexture(nil, "BACKGROUND")
    edge:SetAllPoints(button)
    edge:SetColorTexture(0, 0, 0, 1)
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", button, "TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
    icon:SetTexCoord(.08, .92, .08, .92)
    button:SetIcon(icon)
    local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    cooldown:SetAllPoints(icon)
    cooldown:EnableMouse(false)
    cooldown:SetDrawEdge(false)
    cooldown:SetDrawBling(false)
    cooldown:SetReverse(true)
    cooldown:SetHideCountdownNumbers(false)
    if now.font and cooldown.SetCountdownFont and now.font.GetName then cooldown:SetCountdownFont(now.font:GetName()) end
    button:SetDurationCooldown(cooldown)
    -- Stacks sit above the sweep.
    local top = CreateFrame("Frame", nil, button)
    top:SetAllPoints(button)
    top:EnableMouse(false)
    top:SetFrameLevel((Look.Number(cooldown:GetFrameLevel()) or 0) + 1)
    local count = top:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, -1)
    button:SetApplicationCount(count)
    now.list[#now.list + 1] = button
end

-- Adds one group to a plate's container, its icons dressed as it goes.
local function AddGroup(state, key)
    local spec = GROUPS[key]
    local size = Lists().Size(spec.size)
    local list = {}
    adding = { size = size, list = list, font = Font(spec.size, size) }
    local container = state.boxes[spec.box].container
    local fine, problem = pcall(container.AddAuraGroup, container, key, spec.filter, { initializeFrame = Dress,
        maxFrameCount = spec.most, candidateFilters = G.Filters(key), layout = G.Layout(key) })
    adding = nil
    if not fine then error(problem, 0) end
    state.groups[key], state.buttons[key], state.sizes[key] = true, list, size
    -- Never more showing than were made as it was added.
    local counted, made = pcall(container.GetAuraGroupFrameCount, container, key)
    if counted and type(made) == "number" and not Look.Secret(made) and made < spec.most then
        container:SetAuraGroupMaxFrameCount(key, made)
    end
end

-- A group's icons at its size now (out of a fight).
local function Resize(state, key)
    local spec = GROUPS[key]
    local size = Lists().Size(spec.size)
    Font(spec.size, size)
    if state.sizes[key] == size then return end
    state.sizes[key] = size
    for _, button in ipairs(state.buttons[key] or {}) do pcall(button.SetSize, button, size, size) end
end

---------------------------------------------------------------------------
-- A plate's container
---------------------------------------------------------------------------

local function Say(problem)
    if G.problem then return end
    G.problem = tostring(problem)
    if type(EraUI.Print) == "function" then
        pcall(EraUI.Print, EraUI, "Debuff Sizes on Nameplates could not start on a plate: " .. G.problem)
    end
end

-- The sizes, lists and pair in use, told to a plate's containers (out of a
-- fight). The pair wanted is made the first time; the other pair is off.
function G.Apply(state)
    state.version = G.version
    local fine, problem = pcall(function()
        local wanted, other = Pairs()
        for _, key in ipairs(wanted) do
            if not state.groups[key] then AddGroup(state, key) end
        end
        for _, key in ipairs({ "L", wanted[1], wanted[2] }) do
            local container = state.boxes[GROUPS[key].box].container
            Resize(state, key)
            container:SetAuraGroupCandidateFilters(key, G.Filters(key))
            container:SetAuraGroupLayout(key, G.Layout(key))
            container:SetAuraGroupEnabled(key, true)
        end
        for _, key in ipairs(other) do
            if state.groups[key] then state.boxes.above.container:SetAuraGroupEnabled(key, false) end
        end
    end)
    if not fine then Say(problem) end
end

-- Where each holder sits. Above: the game's debuff row's bottom left (over
-- the name), else the top left of EraUI's border. Side: just right of the
-- border's right end (its level slot), centred on it, so on the bar.
local function Pin(state, unitFrame)
    local auras = unitFrame.AurasFrame
    local row = type(auras) == "table" and auras.DebuffListFrame or nil
    local pieces = P.pieces[unitFrame]
    local border = pieces and pieces.border
    local above, side = state.boxes.above.holder, state.boxes.side.holder
    above:ClearAllPoints()
    if type(row) == "table" then
        above:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
    elseif border then
        above:SetPoint("BOTTOMLEFT", border, "TOPLEFT", 0, 18)
    else
        above:SetPoint("BOTTOMLEFT", unitFrame, "TOPLEFT", 0, 0)
    end
    side:ClearAllPoints()
    local bar = unitFrame.HealthBarsContainer
    if border then
        side:SetPoint("LEFT", border, "RIGHT", SIDE_GAP, 0)
    elseif type(bar) == "table" then
        side:SetPoint("LEFT", bar, "RIGHT", 21 + SIDE_GAP, 0)
    else
        side:SetPoint("LEFT", unitFrame, "RIGHT", SIDE_GAP, 0)
    end
end

-- One holder and its container, off until a unit is handed to it: rows
-- from point, growing right and the way up says.
local function MakeBox(parent, point, up, width)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(1, 1)
    holder:EnableMouse(false)
    local container = CreateFrame("AuraContainer", nil, holder, "CustomAuraContainerTemplate")
    container:SetPoint(point, holder, point, 0, 0)
    container:SetSize(1, 1)
    container:EnableMouse(false)
    if container.SetEditModePreviewEnabled then container:SetEditModePreviewEnabled(false) end
    if type(container.SetFlowLayoutAnchorPoint) == "function" then container:SetFlowLayoutAnchorPoint(point) end
    if type(container.SetFlowLayoutGrowthDirection) == "function" then container:SetFlowLayoutGrowthDirection(1, up and 1 or -1) end
    if width and type(container.SetFlowLayoutMaximumLineSize) == "function" then container:SetFlowLayoutMaximumLineSize(width) end
    container:SetEnabled(false)
    return { holder = holder, container = container }
end

-- A plate's containers, made the first time (never in a fight), or nil.
function G.Make(unitFrame)
    local state = G.states[unitFrame]
    if state then return state end
    if state == false then return nil end
    -- What it is made with is the version it has (G.Refresh compares).
    if G.signature == nil then G.signature = G.Signature() end
    local fine, made = pcall(function()
        local auras = unitFrame.AurasFrame
        local parent = type(auras) == "table" and auras or unitFrame
        -- Above: Medium then Small on one line from the bottom left, a new
        -- line upward only past the plate's width. Side: Large in one line
        -- from its left end, centred on the bar.
        local boxes = { above = MakeBox(parent, "BOTTOMLEFT", true, ROW_WIDTH), side = MakeBox(parent, "LEFT", false) }
        local new = { boxes = boxes, groups = {}, buttons = {}, sizes = {}, on = false }
        new.version = G.version
        local wanted = Pairs()
        for _, key in ipairs({ wanted[1], wanted[2], "L" }) do AddGroup(new, key) end
        Pin(new, unitFrame)
        return new
    end)
    if not fine then
        -- Not tried again on this plate; said once.
        G.states[unitFrame] = false
        Say(made)
        return nil
    end
    G.states[unitFrame] = made
    return made
end

-- The game's own debuff row and crowd control boxes on a plate.
local function GameBoxes(unitFrame)
    local auras = unitFrame and unitFrame.AurasFrame
    if type(auras) ~= "table" then return {} end
    local out = {}
    for _, key in ipairs({ "DebuffListFrame", "CrowdControlListFrame", "LossOfControlFrame" }) do
        if type(auras[key]) == "table" then out[#out + 1] = auras[key] end
    end
    return out
end

-- Faded (touched only when not faded already).
local function Fade(unitFrame)
    for _, box in ipairs(GameBoxes(unitFrame)) do
        local fine, alpha = Look.Ask(box, "GetAlpha")
        if not (fine and alpha == 0) then Look.Fade(box) end
    end
    G.faded[unitFrame] = true
end

function G.Unfade(unitFrame)
    if not G.faded[unitFrame] then return end
    G.faded[unitFrame] = nil
    for _, box in ipairs(GameBoxes(unitFrame)) do Look.Alpha(box, 1) end
end

-- A plate's containers off (cleared), their icons out of sight even if the
-- game says no to that in a fight; the game's own boxes back.
function G.Off(unitFrame)
    local state = G.states[unitFrame]
    if state and state.on then
        state.on = false
        for _, name in ipairs(BOXES) do
            local box = state.boxes[name]
            box.holder:SetAlpha(0)
            pcall(box.container.SetEnabled, box.container, false)
        end
    end
    -- And let go of its unit: a container switched off still watched it, so
    -- one made outside kept reading an enemy player's locked auras on that
    -- reused plate inside a battleground (Squirt, 8 Dec 2026: the spam came
    -- back with the battleground check in). Pointed again when wanted (Point).
    if state and state.unit ~= nil then
        for _, name in ipairs(BOXES) do
            local container = state.boxes[name].container
            if not pcall(container.SetUnit, container, nil) then pcall(container.SetUnit, container, "none") end
        end
        state.unit = nil
    end
    G.Unfade(unitFrame)
end

-- Both pointed at the plate's unit and on. False if the game said no.
local function Point(state, unitFrame)
    local unit = unitFrame.unit
    if type(unit) ~= "string" or Look.Secret(unit) then return false end
    if state.unit ~= unit then
        for _, name in ipairs(BOXES) do
            local container = state.boxes[name].container
            if not pcall(container.SetUnit, container, unit) then
                state.unit = nil -- asked again next time, both of them
                return false
            end
        end
        state.unit = unit
    end
    if not state.on then
        for _, name in ipairs(BOXES) do
            local container = state.boxes[name].container
            if not pcall(container.SetEnabled, container, true) then return false end
            -- A new unit on the same token: everything read again.
            pcall(container.UpdateAllAuras, container)
        end
        state.on = true
    end
    for _, name in ipairs(BOXES) do state.boxes[name].holder:SetAlpha(1) end
    return true
end

-- One plate, from every dress and sweep (P.Dress, P.Keep).
function G.Plate(unitFrame)
    if not unitFrame then return end
    if not G.Wanted(unitFrame) then return G.Off(unitFrame) end
    local state = G.states[unitFrame]
    if not state then
        if state == false then return G.Unfade(unitFrame) end
        if InCombatLockdown() then
            G.deferred = true
            return G.Unfade(unitFrame)
        end
        state = G.Make(unitFrame)
        if not state then return G.Unfade(unitFrame) end
    end
    if state.version ~= G.version then
        if InCombatLockdown() then G.deferred = true else G.Apply(state) end
    end
    if not Point(state, unitFrame) then return G.Off(unitFrame) end
    Fade(unitFrame)
end

-- The plate leaving the look or its unit going (P.Release).
function G.Release(unitFrame)
    G.Off(unitFrame)
end

-- What the containers are told, as one line: the sizes, Everyone's Debuffs
-- and every ID on the lists. A new line is a new version for them.
function G.Signature()
    local lists = Lists()
    local parts = { lists.Size("large"), lists.Size("medium"), lists.Size("small"), tostring(lists.Anyone()) }
    for _, which in ipairs(lists.WHICH) do
        parts[#parts + 1] = which
        for _, entry in ipairs(lists.Entries(which)) do parts[#parts + 1] = table.concat(entry.ids, ",") end
    end
    return table.concat(parts, "|")
end

-- Debuff Sizes on Nameplates, Everyone's Debuffs, a size or a list changed:
-- every plate follows. Switching it on or off reaches a plate with a
-- container at once, in a fight too; anything new for the containers waits
-- for the fight to end. False if something waits.
function G.Refresh()
    if G.Available() then
        local signature = G.Signature()
        if signature ~= G.signature then
            if G.signature ~= nil then G.version = G.version + 1 end
            G.signature = signature
        end
    end
    G.deferred = false
    for unitFrame in pairs(G.states) do Look.Try(G.Plate, unitFrame) end
    for unitFrame in pairs(G.faded) do Look.Try(G.Plate, unitFrame) end
    if P.active then P.Each(G.Plate) end
    return not G.deferred
end
