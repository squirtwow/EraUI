local _, EraUI = ...

local SettingsModule = {}
EraUI:RegisterModule("Settings", SettingsModule)

-- /era: what every option does, and the setup walkthrough. Where each option
-- sits (the grouped tabs, sub-tabs and sections) is Core/SettingsNav.lua;
-- the rows themselves are Core/SettingsRows.lua; the welcome card and the
-- walkthrough of the new layout are Core/SettingsTour.lua.
local reloadSettings = EraUI.reloadSettings
local Rows, Nav, Tour = EraUI.SettingsRows, EraUI.SettingsNav, EraUI.SettingsTour
local TAB = Nav.TAB

-- Options that only work on top of another one. They are greyed out, and
-- cannot be switched on, while it is off. A list means every one is needed;
-- the first is the option it sits under in /era.
local DEPENDS = {
    advancedCastClassFill = "advancedCastBar", advancedCastTicks = "advancedCastBar", advancedCastLatency = "advancedCastBar",
    advancedCastBatch = "advancedCastBar",
    trainingGuide = "spellbook", spellbookCombatDrag = "spellbook",
    portraitDebuffs = "unitFrames", matchFocusSize = "unitFrames", disableAggroHighlight = "unitFrames",
    classColourBorders = {"darkMode", "unitFrames"}, classColourHealth = "unitFrames", rougeFramesClassNames = "unitFrames", plainNameStrip = "unitFrames", darkNameStrip = "unitFrames", gryphons = "actionBars",
    afkCameraNormal="afkScreen", afkTurnRight="afkScreen", afkZoom="afkScreen", afk24Hour="afkScreen",
    afkShowGuild="afkScreen", afkShowZone="afkScreen", afkShowDate="afkScreen", afkShowQuote="afkScreen",
    -- Dark Bag Buttons isn't here: it shows with or without Dark Mode. Its
    -- Bag Addon Windows tick is: greyed while it's off, indented under it.
    darkBagAddonSlots="darkBagButtons",
    darkAuraBorders="darkMode", darkAuraShadows="darkAuraBorders", darkMenuBar="darkMode",
    darkWindows="darkMode", blackPages="darkWindows", darkDebuffLines="darkAuraBorders",
    -- On Windows & Tooltips, its parent on Appearance: greyed there, never indented.
    contextMenus="darkMode",
    -- On Appearance > Style, its parent on Casting: greyed there, never indented.
    roundedCastBars="castBars",
    -- Thick Frames the same with Unit Frames (Frames & Nameplates); its two
    -- ticks and its Edge choice sit under it.
    thickFrames="unitFrames", thickFrameRings="thickFrames", thickFrameParty="thickFrames", thickFrameEdge="thickFrames",
    -- RougeUI Inspired Frames the same (its options fold under it: FOLDS).
    rougeFrames="unitFrames",
    -- Cast Bar Colour is a whole line of its own on Casting: greyed by Cast
    -- Bars, never indented under it (GroupParent).
    castBarColour="castBars", castBarCustomColour="castBars",
    -- Square Minimap reshapes Minimap's own look: greyed while that's off,
    -- indented under it. Its Square Size slider is greyed with it, and shows
    -- only while it's ticked (SHOWN_WITH).
    squareMinimap="minimap", squareMinimapScale="squareMinimap",
    -- Debuff Sizes on Nameplates works on EraUI's enemy plates: greyed while
    -- Enemy Nameplates is off, indented under it. Everyone's Debuffs and its
    -- three size sliders the same way as Square Size (SHOWN_WITH, GROUPS);
    -- its lists (Core/SettingsPlateDebuffs.lua) only show with it.
    plateDebuffGroups="enemyNameplates", plateDebuffAnyone="plateDebuffGroups", plateDebuffLarge="plateDebuffGroups",
    plateDebuffMedium="plateDebuffGroups", plateDebuffSmall="plateDebuffGroups",
    -- On Tooltips Too: greyed while Hide Surnames is off, indented under it.
    hideSecondaryNamesTooltips="hideSecondaryNames",
    -- Ability Trail's Spell ID is a line in its tooltip: greyed while
    -- Tooltip is off, indented under it.
    abilityTrailSpellID="abilityTrailTooltip",
}
-- The names on the rows, so a description points at a switch the player can find.
local DEPEND_NAMES = {
    advancedCastBar = "Advanced Cast Bar", spellbook = "Spellbook",
    unitFrames = "Unit Frames", actionBars = "Action Bars",
    afkScreen = "AFK Screen", darkMode = "Dark Mode", darkAuraBorders = "Dark Aura Borders",
    darkBagButtons = "Dark Bag Buttons", darkWindows = "Dark Windows", castBars = "Cast Bars", thickFrames = "Thick Frames", rougeFrames = "RougeUI Inspired Frames", rougeFramesPowerCustom = "Custom Power Colour", minimap = "Minimap",
    squareMinimap = "Square Minimap", hideSecondaryNames = "Hide Surnames", abilityTrailTooltip = "Tooltip",
    enemyNameplates = "Enemy Nameplates", plateDebuffGroups = "Debuff Sizes on Nameplates",
}
-- The row each of those switches is on (Dark Mode is the Classic / Dark Mode choice).
local DEPEND_ROWS = {darkMode = "appearanceChoice"}
local function Parents(key)
    local parents = DEPENDS[key]
    if type(parents) == "table" then return parents end
    return parents and {parents} or {}
end
-- The option to switch on first, walking up each chain: Aura Shadows needs
-- Dark Aura Borders, which needs Dark Mode, so Dark Mode is named first.
local function MissingParent(key, depth)
    depth = depth or 0
    if depth > 8 then return end
    for _, parentKey in ipairs(Parents(key)) do
        local higher = MissingParent(parentKey, depth + 1)
        if higher then return higher end
        if EraUI:GetSavedSetting(parentKey) ~= true then return parentKey end
    end
end
-- Options that only work with one choice of another: greyed like the ones
-- above until that choice is made, the footer saying which. Stats per Line
-- only wraps the One line layout. {choice's key, the choice, the reason}
local NEEDS_CHOICE = {statTrackerPerLine = {"statTrackerLayout", "line", "Set Layout to One line first."}}
-- Options another addon takes over while it is loaded: greyed, can't be
-- switched, and the row says what handles them now. The saved choice is
-- kept for when that addon is gone (Core/Utils.lua). Squirt's nameplate addon
-- has the nameplates; another map addon showing unexplored areas has the map.
local HANDED_OVER = {
    friendlyNameplates = "Forever Enhanced Nameplates handles friendly plates.",
    enemyNameplates = "Forever Enhanced Nameplates handles enemy plates.",
    plateDebuffGroups = "Forever Enhanced Nameplates handles enemy plates.",
    revealMap = "Another map addon is showing the unexplored areas.",
}
local HANDED_OVER_HELP = "Forever Enhanced Nameplates is on and handles nameplates, so EraUI leaves them alone. Your choice here is kept for when it's off."
local MAP_HANDED_OVER_HELP = "Another map addon already shows the unexplored areas, so EraUI leaves the map alone. Your choice is kept for when it stops."
local function HandedOver(key)
    if key == "revealMap" then return EraUI.MapRevealHandedOver ~= nil and EraUI:MapRevealHandedOver() == true end
    return HANDED_OVER[key] ~= nil and EraUI.NamePlatesHandedOver ~= nil and EraUI:NamePlatesHandedOver() == true
end
-- Folded options: hidden, not greyed, until their switch is on, then shown
-- right after it. The AFK Screen's options stay unfolded: it is on by default.
local FOLDS = {
    openContainers="openClams", bulkRestock="bulkBuy", thickDebuffSize="thickAuraBorders",
    cursorRingClassColour="cursorRing", cursorRingSize="cursorRing", cursorRingThickness="cursorRing",
    cursorCastClassColour="cursorCastRing", cursorCastSize="cursorCastRing", cursorCastOpacity="cursorCastRing",
    cursorCastColour="cursorCastRing",
    cursorTrailClassColour="cursorTrail", cursorTrailSize="cursorTrail", cursorTrailOpacity="cursorTrail",
    cursorTrailLength="cursorTrail", cursorTrailColour="cursorTrail",
    cleanMinimapStyle="cleanMinimap", minimapDrawerColumns="cleanMinimap",
    -- Ammo to Carry and Buy When the Vendor Opens, under Ammo Restock.
    ammoRestockTarget="ammoRestock", ammoRestockAuto="ammoRestock",
    castBarCustomColour="castBarColour", statTrackerNameCustomColour="statTrackerNameColour",
    abilityTrailBorderColour="abilityTrailBorder",
    -- Show Their Level, under Class-coloured Friends.
    classColourFriendsLevel="classColourFriends", classColourHealthReaction="classColourHealth",
    -- Arrow Colour by Armour and Big Bag Numbers, under Bag Item Levels.
    bagArrowArmourColour="bagItemLevels",
    bagBigCounts="bagItemLevels",
    bagRequiredLevel="bagItemLevels", bagUnusableTint="bagItemLevels", bagKnownMark="bagItemLevels", bagDisenchantMark="bagItemLevels", bagAppearanceMark="bagItemLevels",
    -- RougeUI Inspired: each group's options under its own tick (Squirt, 29 Dec 2026).
    rougeFramesBars="rougeFrames", rougeFramesDarkness="rougeFrames", rougeFramesName="rougeFrames", rougeFramesHealth="rougeFrames", rougeFramesNumbers="rougeFrames", rougeFramesText="rougeFrames", rougeFramesRing="rougeFrames", rougeFramesShield="rougeFrames", rougeFramesElite="rougeFrames",
    rougeFramesOutline="rougeExtras", rougeFramesPlate="rougeExtras", rougeFramesPlateDark="rougeExtras", rougeFramesYou="rougeExtras", rougeFramesHealthSize="rougeExtras", rougeFramesPowerSize="rougeExtras", rougeFramesFont="rougeExtras", rougeFramesShieldFade="rougeExtras", rougeFramesPowerCustom="rougeExtras", rougeFramesCombat="rougeExtras", rougeFramesTicker="rougeExtras", rougeFramesPartyText="rougeExtras", rougeFramesPowerColour="rougeFramesPowerCustom",
    rougeHideHitText="rougeHide", rougeHideGroupText="rougeHide", rougeHidePetText="rougeHide", rougeHideStance="rougeHide", rougeHideToTDebuffs="rougeHide", rougeHideRoleIcons="rougeHide",
    rougeBar="rougeButtons", rougeLighterCooldowns="rougeButtons", rougeMenuDarkness="rougeButtons", rougeMenuGrey="rougeButtons", rougeButtonTheme="rougeButtons", rougeButtonBrightness="rougeButtons", rougeRangeColour="rougeButtons", rougeKeyPress="rougeButtons", rougeKeyDown="rougeButtons",
    rougeAuraTimeGap="rougeAuras", rougeAuraClock="rougeAuras", rougeAuraNoFade="rougeAuras", rougeAuraHideTimers="rougeAuras", rougeTargetAuraSize="rougeAuras", rougeDispellable="rougeAuras",
    rougeScoreboard="rougeMisc", rougeAutoReady="rougeMisc", rougeSpellQueue="rougeMisc", rougeArenaNumbers="rougeMisc",
}
local FOLD_PARENTS = {}
for _, parentKey in pairs(FOLDS) do FOLD_PARENTS[parentKey] = true end
-- A folded option that also waits for a choice: the drawer's Icons per Row
-- shows only with Clean Minimap's Drawer style, Custom Cast Bar Colour only
-- with Cast Bar Colour's Custom, Custom Stat Name Colour only with Stat Name
-- Colour's Custom (folded under that choice row itself, so the choice alone
-- opens it).
local FOLD_CHOICES = {minimapDrawerColumns = {"cleanMinimapStyle", "drawer"}, castBarCustomColour = {"castBarColour", "custom"},
    statTrackerNameCustomColour = {"statTrackerNameColour", "custom"}, abilityTrailBorderColour = {"abilityTrailBorder", "custom"}}
-- Shown only while their switch is on, like a fold, but each a row of its
-- own, never indented under it (no layout parent): the Stat Tracker's
-- options beside and under it, and its stat ticks two to a line under their
-- group's heading. Custom Stat Name Colour waits for its switch too, then
-- for its fold's choice. Square Size shows only while Square Minimap is
-- ticked, laid out under Minimap at Square Minimap's own indent (GROUPS):
-- a fold under Square Minimap would sit two levels in, too narrow for its
-- slider.
local SHOWN_WITH = {statTrackerLayout = "statTracker", statTrackerShow = "statTracker", statTrackerGains = "statTracker",
    statTrackerTitle = "statTracker", statTrackerScale = "statTracker", statTrackerPerLine = "statTracker",
    statTrackerNameColour = "statTracker", statTrackerNameCustomColour = "statTracker", squareMinimapScale = "squareMinimap",
    -- Power Colour folds under Custom Power Colour, and both go with Frame Extras.
    rougeFramesPowerColour = "rougeExtras"}
-- Debuff Sizes on Nameplates' tick and sliders, shown while it's on (its
-- lists box opens with it too: Core/SettingsPlateDebuffs.lua).
for _, key in ipairs({"plateDebuffAnyone", "plateDebuffLarge", "plateDebuffMedium", "plateDebuffSmall"}) do
    SHOWN_WITH[key] = "plateDebuffGroups"
end
-- Ability Trail's Speed and Travel Distance, while Scrolling Icons is on.
-- Show For is the other way round (SHOWN_WITHOUT): only while it's off,
-- for the still row. All three sit under it (GROUPS).
SHOWN_WITH.abilityTrailSpeed, SHOWN_WITH.abilityTrailDistance = "abilityTrailScroll", "abilityTrailScroll"
local SHOWN_WITHOUT = {abilityTrailSeconds = "abilityTrailScroll"}
-- Thank for Buffs' whisper and skip ticks, shown while it's on.
for _, key in ipairs({"thankBuffsMessage", "thankBuffsSkipGroup", "thankBuffsSkipGuild", "thankBuffsSkipFriends",
    "thankBuffsSkipCombat", "thankBuffsSkipInstances"}) do
    SHOWN_WITH[key] = "thankBuffs"
end
-- Name in Chat's name box and chat ticks, shown while it's on.
for _, key in ipairs({"nameInChatName", "nameInChatParty", "nameInChatRaid", "nameInChatGuild", "nameInChatSay"}) do
    SHOWN_WITH[key] = "nameInChat"
end
-- Healer Mana's buttons, ticks and sliders, shown while it's on.
for _, key in ipairs({"healerManaUnlock", "healerManaSelf", "healerManaAll", "healerManaParty", "healerManaRaid",
    "healerManaWidth", "healerManaScale", "healerManaLow", "healerManaPlace"}) do
    SHOWN_WITH[key] = "healerMana"
end
-- Dispel Squares' button, ticks and sliders, shown while it's on.
for _, key in ipairs({"dispelSquaresUnlock", "dispelSquaresSolo", "dispelSquaresPets", "dispelSquaresTips", "dispelSquaresSize", "dispelSquaresGrow",
    "dispelSquaresPerRow", "dispelSquaresPlace"}) do
    SHOWN_WITH[key] = "dispelSquares"
end
-- The Trinket Bar's button, ticks, choice, two sliders and its Your Sets
-- heading (with the sets panel under it), shown while it's on.
for _, key in ipairs({"trinketBarUnlock", "trinketBarBoth", "trinketBarRings", "trinketBarGlow", "trinketBarTime",
    "trinketBarTwoRows", "trinketBarColumn", "trinketBarQueue", "trinketBarReady", "trinketBarWarn",
    "trinketBarChat", "trinketBarSound", "trinketBarOpen", "trinketBarTimeStyle", "trinketBarSize",
    "trinketGridColumns", "trinketBarPlace", "trinketBarSets"}) do
    SHOWN_WITH[key] = "trinketBar"
end
for _, stat in ipairs({"Strength", "Agility", "Stamina", "Intellect", "Spirit", "AttackPower", "Crit", "Hit", "SpellPower",
    "SpellCrit", "Armor", "Dodge", "Parry", "Block", "Speed", "Durability"}) do
    SHOWN_WITH["statTracker" .. stat] = "statTracker"
end
local function Folded(key)
    if SHOWN_WITH[key] and EraUI:GetSavedSetting(SHOWN_WITH[key]) ~= true then return true end
    if SHOWN_WITHOUT[key] and EraUI:GetSavedSetting(SHOWN_WITHOUT[key]) == true then return true end
    local parent = FOLDS[key]
    if parent == nil then return false end
    local choice = FOLD_CHOICES[key]
    if not (choice and choice[1] == parent) and EraUI:GetSavedSetting(parent) ~= true then return true end
    return choice ~= nil and EraUI:GetSavedSetting(choice[1]) ~= choice[2]
end
-- The row each sub-option sits under: its fold, its group or its first
-- DEPENDS option. GROUPS are for layout only, never greyed: the reward
-- profile goes with Highlight Reward Upgrades, Red Combo Points with the
-- floating orbs it colours. A whole-line row (Nav.WIDE) has its own line,
-- so the option it needs never takes it in: Cast Bar Colour is greyed by
-- Cast Bars, never indented under it. Square Size sits under Minimap, right
-- after Square Minimap, at its indent (it shows with Square Minimap and is
-- greyed through it: SHOWN_WITH, DEPENDS).
local GROUPS = {rewardProfile = "rewardUpgradeHighlight", comboPointRed = "floatingComboPoints", squareMinimapScale = "minimap",
    plateDebuffAnyone = "enemyNameplates", plateDebuffLarge = "enemyNameplates", plateDebuffMedium = "enemyNameplates",
    plateDebuffSmall = "enemyNameplates",
    abilityTrailSpeed = "abilityTrailScroll", abilityTrailDistance = "abilityTrailScroll", abilityTrailSeconds = "abilityTrailScroll"}
-- Options that go with another one but show on their own, never under it
-- (Ability Trail's page, with You): "just added" and What's New's step are
-- that option's, and the rest of its page goes with it.
local BELONGS = {}
for _, key in ipairs({"abilityTrailParty", "abilityTrailScroll", "abilityTrailCombatOnly", "abilityTrailBorder", "abilityTrailInWorld", "abilityTrailInDungeons",
    "abilityTrailInRaids", "abilityTrailInBattlegrounds", "abilityTrailTooltip", "abilityTrailPauseOnHover", "abilityTrailIgnored",
    "abilityTrailUnlock", "abilityTrailPlace"}) do
    BELONGS[key] = "abilityTrail"
end
-- Action Rings' options and its Your Rings heading (with the editor's box):
-- shown only while it's on, each a row of its own, and its page's own.
for _, key in ipairs({"actionRingScale", "actionRingNames", "actionRingCooldowns", "actionRingMotion", "actionRingEditor"}) do
    SHOWN_WITH[key], BELONGS[key] = "actionRings", "actionRings"
end
-- Flyouts' Opens choice: shown only while it's on.
-- Jump Counter's buttons and tick (Modules/JumpCounter.lua), shown while it's on.
for _, key in ipairs({"jumpCounterUnlock", "jumpCounterAll", "jumpCounterPlace"}) do SHOWN_WITH[key] = "jumpCounter" end
SHOWN_WITH.actionFlyoutDirection = "actionFlyouts"
-- Food & Drink options (Modules/FoodDrink.lua), shown while it is on.
for _, key in ipairs({"foodDrinkStyle", "foodDrinkOpen", "foodDrinkAnim", "foodDrinkWhere", "foodDrinkPotions", "foodDrinkLow", "foodDrinkMacro"}) do SHOWN_WITH[key] = "foodDrink" end
-- Healer Alerts and Loot Reminder options, shown while each is on.
for _, key in ipairs({"healerAlertsUnlock", "healerAlertsLowMana", "healerAlertsChat", "healerAlertsSound", "healerAlertsPlace"}) do SHOWN_WITH[key] = "healerAlerts" end
SHOWN_WITH.lootReminderSound = "lootReminder"
SHOWN_WITH.libraryBooksOpen = "libraryBooks"
SHOWN_WITH.zoneQuestsKeepCompleted = "zoneQuests"
SHOWN_WITH.minimapLookKey = "minimapLook"
for _, key in ipairs({"compassStripWidth", "compassStripUnlock", "compassStripPlace"}) do SHOWN_WITH[key] = "compassStrip" end
-- Farm Mode options (Modules/FarmMode.lua), shown while it is on.
for _, key in ipairs({"farmModeStart", "farmModeSize", "farmModeGatherOnly", "farmModeAutoRoute"}) do SHOWN_WITH[key] = "farmMode" end
-- Gold Tracker options (Modules/GoldTracker.lua), shown while it is on.
for _, key in ipairs({"goldTrackerOpen", "goldTrackerUnlock", "goldTrackerCompact", "goldTrackerSummary", "goldTrackerPlace"}) do SHOWN_WITH[key] = "goldTracker" end
SHOWN_WITH.actionFlyoutArrowColour = "actionFlyouts"
local function GroupParent(key)
    if Nav.WIDE[key] then return FOLDS[key] or GROUPS[key] end
    return FOLDS[key] or GROUPS[key] or Parents(key)[1]
end
-- Earlier names of renamed options (one or a list), so searching an old name
-- still finds them.
local OLD_NAMES = {
    characterPanel = "Character / Reputation / Skills", bagsBank = "Bags / Bank",
    socialWindows = "Friends / Guild", groupFinderPvp = "Group Finder / PvP",
    blizzardSettings = "Blizzard Settings Skin", hideSecondaryNames = "Hide Secondary Names",
    classColors = "Class Colours in Chat", fastAutoLoot = "Faster Auto Loot", autoGossip = "Auto Gossip",
    discardCheapestJunk = "Discard Cheapest Junk When Bags Are Full",
    afkCameraNormal = {"AFK Camera: Normal Speed", "AFK Screen: Faster Camera"},
    afkTurnRight = {"AFK Camera: Circle Right", "AFK Screen: Circle Right"},
    afkZoom = {"AFK Camera: Zoom In", "AFK Screen: Zoom In"},
    afk24Hour = "AFK Screen: 24-Hour Clock", afkShowGuild = "AFK Screen: Show Guild",
    afkShowZone = "AFK Screen: Show Zone", afkShowDate = "AFK Screen: Show Date",
    afkShowQuote = "AFK Screen: Class Quote", darkAuraShadows = "Aura Shadows (Needs testing)",
    advancedCastClassFill = "Class-coloured Fill",
    cursorCastColour = "Custom cast-ring colour",
    -- The old AddOns page's own name for part of Action Bars, named in the
    -- 1.7.2 notes.
    actionBars = "No cast animation on buttons",
}
-- New-player hints pulse on the class and Casting tabs. They are saved by tab
-- number, so a new tab order is a new version: version 1 had your class at 12
-- and Casting at 13, version 2 at 2 and 5; version 3 is the grouped list.
local HINTS_VERSION = 3
local OLD_HINT_TABS = {[1] = {class = 12, casting = 13}, [2] = {class = 2, casting = 5}}
-- Search spells colour/color and grey/gray the same way.
local function Normalise(text)
    return (text:gsub("colour", "color"):gsub("grey", "gray"))
end
-- AFK Screen options apply live through its module.
local AFK_KEYS = {afkScreen=true, afkCameraNormal=true, afkTurnRight=true, afkZoom=true,
    afk24Hour=true, afkShowGuild=true, afkShowZone=true, afkShowDate=true, afkShowQuote=true}
-- The game's own switches mirrored on rows (EraUI.cvarSettings): what the
-- game holds now, or nil when it can't be read (a game without that switch
-- gives nothing back).
local function GameSwitch(cvar)
    if not GetCVarBool then return nil end
    local ok, value = pcall(GetCVarBool, cvar)
    if not ok or (issecretvalue and issecretvalue(value)) or value == nil then return nil end
    return value and true or false
end
-- A switch the game keeps for its own Options window (secure or read-only)
-- quietly ignores addon writes, so its row doesn't try.
local function GameOnlySwitch(cvar)
    if not (C_CVar and C_CVar.GetCVarInfo) then return false end
    local ok, value, _, _, _, _, isSecure, isReadOnly = pcall(C_CVar.GetCVarInfo, cvar)
    if not ok or value == nil then return false end
    if issecretvalue and (issecretvalue(isSecure) or issecretvalue(isReadOnly)) then return false end
    return isSecure == true or isReadOnly == true
end
-- The game's Options window redraws every portrait when it flips a portrait
-- switch. A flip from /era gets the same redraw at once, both ways, from the
-- game's own portrait function on each unit frame that has one. Out of
-- combat only; nothing is written on the frames.
local function RedrawPortraits()
    local update = UnitFramePortrait_Update
    if type(update) ~= "function" or InCombatLockdown() then return 0 end
    local list = {}
    local function Add(unitFrame) if unitFrame then list[#list + 1] = unitFrame end end
    Add(PlayerFrame); Add(TargetFrame); Add(FocusFrame)
    if TargetFrame then Add(TargetFrame.totFrame) end
    if FocusFrame then Add(FocusFrame.totFrame) end
    local pool = PartyFrame and PartyFrame.PartyMemberFramePool
    if pool and pool.EnumerateActive then
        local ok, iterate, state, start = pcall(pool.EnumerateActive, pool)
        if ok and iterate then for member in iterate, state, start do Add(member) end end
    end
    local redrawn = 0
    for _, unitFrame in ipairs(list) do
        if unitFrame.portrait and type(unitFrame.unit) == "string" and pcall(update, unitFrame) then redrawn = redrawn + 1 end
    end
    return redrawn
end
-- Coming soon: while its module says so, a feature's row says "coming soon", its tick
-- stays empty, and it can't be switched on. Each module owns its comingSoon flag.
local SOON_MODULES = {afkScreen="AFKScreen", bagItemLevels="BagItemLevels"}
local function ComingSoon(key)
    local module = SOON_MODULES[key] and EraUI.modules[SOON_MODULES[key]]
    return module ~= nil and module.comingSoon == true
end

local classIconCoords = CLASS_ICON_TCOORDS or {
    WARRIOR={0,.25,0,.25}, MAGE={.25,.49609375,0,.25},
    ROGUE={.49609375,.7421875,0,.25}, DRUID={.7421875,.98828125,0,.25},
    HUNTER={0,.25,.25,.5}, SHAMAN={.25,.49609375,.25,.5},
    PRIEST={.49609375,.7421875,.25,.5}, WARLOCK={.7421875,.98828125,.25,.5},
    PALADIN={0,.25,.5,.75},
}

-- Each option's description in the footer, after its name: short enough for
-- two of the footer's lines (Tools/TestSettingsLayout checks every one),
-- with the one thing worth knowing first. What it needs first, a reload and
-- its default are added by the footer itself (Describe, below).
local settingHelp = {
    discardCheapestJunk = "With full bags, looting deletes your cheapest grey stack to make room and says which in chat. Never in combat; hold Shift to skip.",
    openClams = "Clams in your bags open by themselves out of a fight, never at a vendor or bank. A clam button shows while you carry some.",
    openContainers = "Sacks, pouches and lockboxes you've picked open the same way. A locked lockbox is left alone.",
    mailFavourites = "Names beside Send Mail fill the To box in one click. Click the star in the To box to save a name; your characters add themselves.",
    movableWindows = "Drag a game window or bag by its title and it opens there from then on. Right-click the title to forget the spot.",
    wayCommand = "/way 45 60 marks a spot, with an arrow and a map pin. Right-click either to clear it, or type /way clear.",
    merchantSearch = "A search box over the vendor's window finds items on every page. Right-click one in the list to buy it.",
    cheapestItems = "With four or fewer free slots, or while you hold Alt, your three cheapest stacks get a red edge. Nothing is sold or deleted.",
    easyFishing = "With a fishing pole in your hands, double right-click the world to cast Fishing. Never in a fight.",
    fishingKey = "Set a key on Fish in Key Bindings > AddOns: it casts Fishing, and your Interact key clicks the bobber.",
    itemMarks = "Alt and right-click an item in your bags to lock it, mark it as junk, for the bank or the auction house, or write a note on it.",
    bankButtons = "Deposit, Withdraw and Refill over your bank. They go by Item Marks, or by what you type in the bank's search box.",
    bankViewer = "/erabank shows your bank and bags, and your other characters', from anywhere. Open each one's bank once to add it.",
    questItemTips = "An item's tooltip names the quests it's for, and says when you don't need it any more.",
    auctionPrices = "What an item goes for, on its tooltip. Click Scan Prices at the auction house to fill it in, once every 15 minutes at most.",
    commandPalette = "/erap opens a box: type part of a window's or option's name and press Enter. Set a key for it in Key Bindings > AddOns.",
    macroList = "/eramacros lists over 700 ready-made macros by class. Pick one, click Make Macro and drop it on a bar.",
    plainAddonList = "The game's AddOn list as one plain list, without category headings or addons tucked under others. Search and ticks work as before.",
    hideRestInCities = "In a capital city your level shows instead of the resting Zzz on your player frame. Everywhere else the Zzz shows as before.",
    classColourFriends = "Online friends' names in their class colour in the friends list. For Battle.net friends, only the character's name.",
    classColourFriendsLevel = "A Battle.net friend's level after their character's name, in the same colour. Friends added by name show it already.",
    thankBuffs = "Another player who buffs you gets one whisper of thanks, all their buffs in one line. Then nothing more to them for 30 minutes.",
    thankBuffsMessage = "What the whisper says. %name% is their first name, %spell% their buffs. Default puts the first words back.",
    thankBuffsSkipGroup = "No whisper to players in your party or raid.",
    thankBuffsSkipGuild = "No whisper to players in your guild.",
    thankBuffsSkipFriends = "No whisper to your friends, character or Battle.net.",
    thankBuffsSkipCombat = "No whisper while you're in a fight. A buff then is let go, not thanked later.",
    thankBuffsSkipInstances = "No whisper in dungeons, raids or battlegrounds.",
    nameInChat = "The name you set goes in brackets before your party, raid and guild messages: (Squirt) Hello. Whispers never change.",
    nameInChatName = "Your name in brackets before your messages, say (Squirt).",
    nameInChatParty = "Your name before your party and instance messages.",
    nameInChatRaid = "Your name before your raid messages and raid warnings.",
    nameInChatGuild = "Your name before your guild and officer messages.",
    nameInChatSay = "Your name before what you /say to players near you.",
    healerMana = "A small panel of your healers' mana in a party or raid, a bar each with the mana left. Out of a fight it shows who's drinking.",
    healerManaUnlock = "Unlock to drag the panel anywhere. It shows while unlocked, even out of a group. Lock, or right-click the panel, when you're done.",
    healerManaSelf = "Your own mana on the panel too, when you count as a healer.",
    healerManaAll = "Everyone who uses mana. Off, only healers: the Healer role, or priests, druids, paladins and shamans with no role set.",
    healerManaParty = "The panel shows while you're in a party.",
    healerManaRaid = "The panel shows while you're in a raid.",
    healerManaWidth = "How long each mana bar is, in pixels.",
    healerManaScale = "How big the whole panel is, from 50% to 150%. It stays where you put it.",
    healerManaLow = "A bar turns amber at or under this much mana. In a fight the game can hide other players' mana, and then it stays blue.",
    healerManaPlace = "Puts the panel back where it first showed, at the right of your screen.",
    dispelSquares = "A square for each person in your group. It lights up in the debuff's colour when you can remove it. Click to cleanse them.",
    dispelSquaresUnlock = "Unlock to drag the squares anywhere. Lock, or right-click them, when you're done. Not in a fight.",
    dispelSquaresSolo = "Your own square shows while you're not in a group too.",
    dispelSquaresPets = "A row of squares for your group's pets too, under the players'.",
    dispelSquaresTips = "Hovering a square shows who it is and what each click does. Off, the square only brightens.",
    dispelSquaresSize = "How big each square is, in pixels.",
    dispelSquaresPerRow = "How many squares sit side by side before a new row starts. Growing down or up, how many stack before a new column.",
    dispelSquaresGrow = "Which way new squares are added as people join. Your first square stays where you put it.",
    dispelSquaresPlace = "Puts the squares back where they first showed, under your character.",
    trinketBar = "A small bar of your trinket slots with their cooldowns. Left-click a slot to swap it from your bags, right-click it for these options.",
    trinketBarUnlock = "Unlock to drag the bar anywhere. Lock, or right-click the bar, when you're done. A fight locks it too.",
    trinketBarBoth = "Both trinket slots on the bar. Off keeps your first slot alone.",
    trinketBarRings = "Your two ring slots on the bar as well, after the trinkets.",
    trinketBarGlow = "A slot glows for a few seconds as its cooldown runs out, so you can see it is ready again.",
    trinketBarTime = "The seconds left on a slot's icon while its cooldown runs. Off leaves the sweep alone to show it.",
    trinketBarTwoRows = "The slots in two lines instead of one.",
    trinketBarColumn = "The slots in a column instead of a row. Two Rows then makes it two columns.",
    trinketBarQueue = "In a fight a click in the swap list keeps that item and puts it on the moment the fight ends. Off refuses the swap instead.",
    trinketBarReady = "A line in the middle of the screen as a trinket on the bar comes off cooldown. It fades by itself.",
    trinketBarWarn = "A line thirty seconds before a trinket is ready. One whose cooldown started in a fight is worked out at the fight's end.",
    trinketBarChat = "The same lines in your own chat as well as on the screen.",
    trinketBarSound = "A small sound with each line.",
    trinketBarOpen = "Hover opens the list as you point at a slot. Click opens it on a left-click, which works either way.",
    trinketBarTimeStyle = "Short writes whole minutes while over one, then seconds. Clock writes minutes and seconds together.",
    trinketBarSize = "How big each slot is, in pixels. The bar grows with them.",
    trinketGridColumns = "How many icons each row of the swap list holds. It goes on down for as many as you carry.",
    trinketBarPlace = "Puts the bar back where it first showed, above your action bars.",
    trinketBarSets = "Save the trinkets you have on as a set, then put them back on with one click or a Trinket Set key. Sets are this character's own.",
    cursorCastRing = "A ring round your cursor that fills as you cast and drains as you channel. With Cursor Ring on, it sits just outside it.",
    portraitDebuffs = "Crowd control on player, target, focus and party portraits, with a countdown on all but your own. Covers the level badge.",
    classColourBorders = "Player, target and focus frame borders in each player's class colour. Needs Dark Mode and Unit Frames.",
    classColourHealthReaction = "Mobs' health on your target and focus frames: red when hostile, yellow when neutral, green when friendly.",
    classColourHealth = "Players' health bars on your frame, target, focus and party in their class colour. Pets and NPCs stay green. Needs Unit Frames.",
    darkMode = "Dark decorative artwork instead of Classic's stone and gold. Your character, party and raid frames keep their look.",
    trainer = "Classic trainer window and training controls, separate from the profession windows.",
    gameMenu = "Classic game menu borders and red buttons.",
    popups = "Classic borders and buttons for the game's confirmation prompts.",
    coordinates = "Your map position under the minimap. Off by default so it doesn't double up with another addon's coordinates.",
    rememberMinimapZoom = "Keeps your minimap zoom, indoors and outdoors, between logins. Each character has its own.",
    whiteZoneName = "The place name above the minimap stays white, instead of green, red or blue for who holds the zone.",
    minimapLook = "Hold Alt (or your Key) over the minimap, then drag to look around or scroll down to zoom out to the whole zone and its continent. It goes back when you move, after 6 seconds, on right-click or Escape, and never shows in a fight.",
    minimapLookKey = "The key you hold over the minimap: Alt, Ctrl or Shift.",
    questSparkles = "The game's own sparkle on lootable quest items. The game's outlines are off while this is on.",
    gatherSparkles = "The nearest herb or ore sparkles as you get close, with the game's icon above it. English clients only for now.",
    showAllSpellRanks = "Every rank of each spell in the spellbook. It's the game's own setting. Can't change in combat.",
    classIconPortraitMine = "Your class icon instead of your face on your unit frame. It's the game's own setting, so the two always match.",
    classIconPortraitOthers = "Other players' class icons instead of faces on target, party and focus. It's the game's own setting, so both match.",
    hideEmptyActionSlots = "Hides empty action slots in normal play. They show again while you arrange your spells.",
    autoSellJunk = "Sells your grey items when you open a merchant.",
    autoRepair = "Repairs your gear with your own gold when you open a repair merchant.",
    hideSecondaryNames = "Hides Forever surnames, using the game's own display settings. New chat messages follow it; older ones stay as they were.",
    hideSecondaryNamesTooltips = "Players' names on tooltips without the surname too. The game has no setting for that, so EraUI trims the name line.",
    socialWindows = "Classic frames for the Friends, Who and Guild windows. Everything in them works as before.",
    talentWindow = "A Classic frame round your talent trees. Your talents and their buttons work as before. To open it with N: /era talentkey.",
    legacyWindow = "The Legacy window (Y) in the 1.x look, matching your spellbook. Rewards, challenges and the Legacy Tree work as before.",
    friendlyNameplates = "Classic art and lettering on friendly nameplates. Your nameplate settings are kept.",
    enemyNameplates = "Classic art and lettering on enemy and neutral nameplates. Threat colours, casts and auras stay the game's.",
    plateDebuffGroups = "Debuffs on enemy nameplates in three sizes: crowd control big, key debuffs medium, the rest small. Your own lists are on the left.",
    plateDebuffAnyone = "Medium and Small show everyone's debuffs, not only yours. Large always shows anyone's crowd control.",
    plateDebuffLarge = "How big the Large debuffs are: crowd control such as Blind, Sap, Fear and Polymorph. The preview shows all three.",
    plateDebuffMedium = "How big the Medium debuffs are: key ones such as Mortal Strike, Hamstring and Frost Nova.",
    plateDebuffSmall = "How big every other debuff is. The preview under it shows the three sizes.",
    lootWindow = "Classic loot window and item art. Looting, tooltips and scrolling work as before.",
    otherWindows = "Classic frames for windows without a switch of their own: trade, taxi, macros, calendar, inspect, the add-on list and more.",
    damageMeterSkin = "A Classic look for Blizzard's Damage Meter: dark frame, grey border, Classic bars and fonts. Its own options keep working.",
    disableAggroHighlight = "Hides the combat and threat glows on Classic player, target and focus frames.",
    questTracker = "Classic text and collapse buttons on the quest tracker. With another quest addon's tracker on, EraUI asks which one to show.",
    cleanMinimap = "Tidies the addon buttons round the minimap: hidden until you hover it, or tucked into a drawer. Clock, mail, tracking and zoom stay put.",
    cleanMinimapStyle = "Hover hides addon buttons until you hover the minimap. Drawer tucks them into one button that opens a grid you can arrange.",
    minimapDrawerColumns = "How many addon buttons sit in each row of the drawer's grid.",
    questDialogs = "Classic window for accepting and handing in quests. Quest text, rewards and buttons work as before.",
    professions = "Classic profession windows, progress bars and spell buttons. Recipes and controls work as before.",
    spellbook = "Classic parchment, frame and spell buttons. Casting and dragging to your bars work as before. For a key, set Classic Spellbook in Keybindings > AddOns.",
    characterPanel = "Swaps the character window's side icons for labelled tabs along the bottom. Every pane works as before.",
    actionBars = "Your action buttons, menu, bags and XP bar on a Classic stone bar along the bottom. Your spells and keybinds are kept.",
    gryphons = "The gryphons at each end of the Classic action bar.",
    minimap = "The round Classic minimap border and zoom buttons, fitted to your map's size.",
    squareMinimap = "A square map in a thin dark frame, the zone's name on top and the buttons on its edges. In Dark Mode its fine line follows the Darkness slider.",
    squareMinimapScale = "How big the square minimap is, its frame and buttons too, from 75% to 150%. It works on top of Edit Mode's Minimap Size.",
    unitFrames = "Classic art and bar sizes on player, target and focus frames, with Classic debuff borders. Their controls are kept.",
    castBars = "Classic cast bars for you, target, focus, bosses and nameplates. Boss bars follow Forever Enhanced Cooldown Manager's Raid Timers when it's on.",
    vendorPrice = "Adds a sell price to item tooltips that don't show one.",
    questLevels = "Each quest's level in brackets before its title in the quest tracker.",
    bagSpace = "How many bag slots are free, on the backpack button. It's the game's own Show Free Bag Space setting where it has one.",
    classColors = "Player names in new chat messages in their class colour. Off uses the channel's colour. Older messages keep theirs.",
    hideStatusMessages = "Hides EraUI's startup and setting-change messages. Errors and replies to commands still show.",
    afkScreen = "When you go AFK the interface fades and your character stands beside a card with your name, zone and time away. Move to come back.",
    afkCameraNormal = "Circles the camera once a minute. Off circles once every two minutes.",
    afkTurnRight = "Circles the camera to the right. Off circles to the left.",
    afkZoom = "Slowly zooms in on your character, and your zoom comes back when you return. Skipped when the camera is already close.",
    afk24Hour = "The time as a 24-hour clock, like 15:07. Off shows 3:07 PM.",
    afkShowGuild = "Your guild's name on the AFK screen.",
    afkShowZone = "Your zone and subzone on the AFK screen.",
    afkShowDate = "Today's date on the AFK screen.",
    afkShowQuote = "A famous Classic line for your class, like a loading screen tip. A new one each time you're away.",
    tooltipClassColours = "A player's tooltip border, name and class in their class colour, on EraUI's tooltips or the game's own. NPCs keep theirs.",
    bagItemLevels = "Item levels on bag gear, in quality colours, with a green arrow on upgrades. Not the bank yet. Works in popular bag addons too.",
    bagArrowArmourColour = "Upgrade arrows on armour show its type: cloth purple, leather orange, mail blue, plate silver. Weapons, jewellery and cloaks stay green.",
    bagBigCounts = "Stack counts and cooldowns in your bags in the same big number as item levels.",
    bagRequiredLevel = "Shows on an item in your bags the level it needs, in red while yours is lower.",
    bagUnusableTint = "Tints red anything in your bags you can't use, not just gear: recipes, items for another class and the like.",
    bagKnownMark = "A green tick on recipes, mounts, pets and books in your bags that you already know.",
    bagDisenchantMark = "The Disenchant icon on green, blue and purple gear in your bags, while you're an Enchanter.",
    bagAppearanceMark = "The transmogrifier's icon on gear in your bags whose look you haven't collected yet, so you wear it once before selling it.",
    wideVendor = "Shows 20 items on each page of a vendor's window instead of 10, in a window about twice as wide.",
    bulkBuy = "Shift-click an item at a vendor for a bigger buying box: type how many, or pick a stack or the most you can. Save keeps your usual amount.",
    bulkRestock = "Tops up everything you pressed Save on in the buying box as you open a vendor that sells it. Hold Shift to skip.",
    lootLog = "Shows what you loot in a few lines with icons that fade one at a time, like a small chat window of loot alone. Drag it anywhere.",
    characterItemLevels = "Item levels on the gear you wear, in quality colours, in EraUI's character window or Blizzard's. They match Bag Item Levels.",
    statTracker = "A small panel of the stats you tick, updating as buffs, gear and levels change them. Drag it anywhere; it stays on screen.",
    statTrackerLayout = "List puts each stat on a line of its own. One line puts them all side by side in a single bar.",
    statTrackerShow = "Always, only in a fight, or only out of one. While /era is open it always shows, so you can drag it into place.",
    statTrackerGains = "A stat that goes up turns green, with how much it went up after it (like +138), for five seconds.",
    statTrackerTitle = "A small \"Stats\" title over the list. One line has no title.",
    statTrackerScale = "How big the panel is, from 50% to 150%, as a list or on one line. It stays where you put it.",
    statTrackerPerLine = "For One line: how many stats go on each line, the rest in neat rows under it. All keeps them on one line.",
    statTrackerNameColour = "The colour of the stat names. Match look: gold in Classic, grey in Dark Mode. The numbers keep theirs, green when they go up.",
    statTrackerNameCustomColour = "Click to pick the colour of the stat names.",
    abilityTrail = "Your trail: each ability you use shows as an icon by your frame. Drag one to move it; right-click one to ignore that ability.",
    abilityTrailParty = "A trail beside each party member's frame. The game hides which spell they cast, so their icons show only the picture.",
    abilityTrailDirection = "Which way your trail runs from its start: right, left, up or down.",
    abilityTrailSize = "How big your icons are, in pixels.",
    abilityTrailCount = "How many of your icons show at most. 3 shows just your last three abilities.",
    abilityTrailPartyDirection = "Which way party trails run from their frames: right, left, up or down.",
    abilityTrailPartySize = "How big party icons are, in pixels.",
    abilityTrailPartyCount = "How many icons each party trail shows at most.",
    abilityTrailScroll = "On, icons glide away from the start and fade near the end. Off, they stay in a still row, newest first.",
    abilityTrailSpeed = "How fast icons glide, in pixels a second. Slower means smaller gaps between abilities used a few seconds apart.",
    abilityTrailDistance = "How far icons glide before they're gone, in pixels.",
    abilityTrailSeconds = "How long each icon stays in the still row. It fades out over its last second.",
    abilityTrailCombatOnly = "New icons only while you're in a fight. Ones already showing finish as usual.",
    abilityTrailBorder = "The icons' edge. Match look: black in Dark Mode, silver in Classic. Or black, class colour, or your own.",
    abilityTrailBorderColour = "Click to pick the colour of the icons' edge.",
    abilityTrailInWorld = "Icons out in the world, away from dungeons, raids and battlegrounds.",
    abilityTrailInDungeons = "Icons in dungeons.",
    abilityTrailInRaids = "Icons in raids.",
    abilityTrailInBattlegrounds = "Icons in battlegrounds and arenas.",
    abilityTrailTooltip = "Hovering one of your icons names the ability. The game hides which spell a party member cast, so theirs show only the picture.",
    abilityTrailPauseOnHover = "While the mouse is on one of your icons, your trail stops moving and fading. It carries on when the mouse leaves.",
    abilityTrailSpellID = "The ability's spell ID in your icon's tooltip. Your icons only: the game hides party members' spells.",
    abilityTrailIgnored = "Abilities you right-clicked on your trail stay off it. Clear puts them all back.",
    abilityTrailUnlock = "A labelled box on each trail that's on, yours and each party member's, to drag it anywhere. Lock, or right-click a box, hides them.",
    abilityTrailPlace = "Puts every trail back: yours under your frame, each party trail beside its member's frame.",
    statTrackerStrength = "Your strength, as your character window shows it: gear and buffs included.",
    statTrackerAgility = "Your agility, as your character window shows it: gear and buffs included.",
    statTrackerStamina = "Your stamina, as your character window shows it: gear and buffs included.",
    statTrackerIntellect = "Your intellect, as your character window shows it: gear and buffs included.",
    statTrackerSpirit = "Your spirit, as your character window shows it: gear and buffs included.",
    statTrackerAttackPower = "Your attack power, melee or ranged, whichever is higher. A hunter sees ranged.",
    statTrackerCrit = "Your chance to crit with melee or ranged attacks, whichever is higher.",
    statTrackerHit = "Your hit bonus from gear and talents: the best of melee, ranged and spells, as your character window shows it.",
    statTrackerSpellPower = "Your bonus spell damage, from your strongest school.",
    statTrackerSpellCrit = "Your chance to crit with spells.",
    statTrackerArmor = "Your armour, gear and buffs included.",
    statTrackerDodge = "Your chance to dodge.",
    statTrackerParry = "Your chance to parry. It stays at 0% until you can parry.",
    statTrackerBlock = "Your chance to block. It stays at 0% without a shield.",
    statTrackerSpeed = "Your run speed: 100% on foot, more with a mount or Sprint. Standing still or swimming doesn't change it.",
    statTrackerDurability = "The average durability of the gear you wear.",
    darkAuraBorders = "Thin dark borders round your own buff and debuff icons. Debuffs keep their coloured border, or a thin line with Thin Debuff Colours.",
    darkAuraShadows = "A soft shadow round your own buff and debuff icons, just outside the dark border. It never covers the next icon.",
    darkDebuffLines = "Your debuffs get the dark border, with a thin line inside in the debuff's colour, like blue for magic. Target and focus keep theirs.",
    darkMenuBar = "Darkens the bronze frames behind the menu bar buttons with the Darkness slider. The icons keep their colours.",
    darkBagButtons = "Your bag buttons' icons in a darker grey, all alike, instead of each bag's colours. An open bag shows a dark line, not a bright one.",
    darkBagAddonSlots = "Bag icons on a bag addon's window turn grey like your bag buttons: its bag slots and the small quiver, herb and other bag buttons.",
    darkWindows = "Darkens the red buttons, pop-ups, window edges and book pages Dark Mode left light, with the Darkness slider. Gold text stays gold.",
    blackPages = "Near black spellbook and Professions pages instead of Dark Windows' brown-grey. Names keep their gold and text stays readable.",
    flatBars = "A plain, even fill instead of Classic's shaded one on unit-frame and cast bars. Their colours stay. Works with Classic or Dark Mode.",
    thickDebuffSize = "How thick the coloured line round your debuffs is. The dark edge stays the same. Thicker covers more of the icon.",
    thickAuraBorders = "Thick dark borders round your own buffs and debuffs, debuffs lined in their colour. Works with Classic or Dark Mode. Wins over the other aura borders.",
    rougeFrames = "RougeUI's dark frames, with xyzkang's blessing, for you, your target and focus. Wins over Thick Frames. Needs Unit Frames.",
    rougeFramesBars = "Thick edges and a tall health bar, Asuri's metal ring and slim bars, or the classic frame darkened.",
    rougeFramesName = "The name above the bars, or on a dark plate of its own.",
    rougeFramesHealth = "Class: players in their class colour, NPCs red, yellow or green. Or reaction or green for everyone.",
    rougeFramesNumbers = "Short numbers like 19.8K, full ones like 19800, or the game's own Status Text.",
    rougeFramesText = "How big the name and level are.",
    rougeFramesRing = "Your level and your target's: in its circle on Thick, on the ring on Asuri. Off: hidden.",
    rougeFramesShield = "The Horde or Alliance shield beside the portrait while flagged for PvP.",
    rougeFramesElite = "Your target's frame gets a dragon (Thick) or a chain (Asuri) when it's elite, rare or a boss. Normal mobs stay plain.",
    rougeExtras = "Click to show or hide RougeUI's frame extras: names, rings, sizes, colours and more. They need RougeUI Inspired Frames.",
    rougeHide = "Click to show or hide the options that hide parts of the game's frames and bars.",
    rougeButtons = "Click to show or hide RougeUI's skins and the action button options.",
    rougeAuras = "Click to show or hide RougeUI's tweaks for your buffs and your target's.",
    rougeMisc = "Click to show or hide scoreboard colours, ready checks, the spell queue and arena numbers.",
    rougeFramesDarkness = "How dark the frame art is. 100% is black. Elite frames keep their gold.",
    rougeFramesClassNames = "Player names on your frame, your target's and focus's in their class colour, on every frame look. Needs Unit Frames.",
    rougeFramesOutline = "A ring in the class colour round a player target's portrait.",
    rougeFramesPlate = "The name's plate dark, or in the class colour (NPCs in their reaction colour). Shows with Name: On a plate.",
    rougeFramesYou = "Your own frame plain, or wearing the elite, rare or rare elite art.",
    rougeFramesHealthSize = "How big the health numbers are, on RougeUI's frames or the game's own text.",
    rougeFramesPowerSize = "How big the power numbers are, on RougeUI's frames or the game's own text.",
    rougeFramesFont = "The numbers in the game's font, or a narrow one.",
    rougeFramesPlateDark = "How dark the Dark name plate is. Lower is more see-through.",
    rougeFramesShieldFade = "How solid the faction shield is. 0 hides it.",
    rougeFramesPowerCustom = "Every power bar on these frames in a colour of your own.",
    rougeFramesPowerColour = "Click to pick the power bar colour.",
    rougeFramesCombat = "Crossed swords beside your target and focus while they're in combat.",
    rougeFramesTicker = "A spark runs along your power bar between energy or mana ticks.",
    rougeFramesPartyText = "Short health and power numbers on EraUI's Classic party frames.",
    rougeHideHitText = "Hides the damage and healing numbers on your and your pet's portrait.",
    rougeHideGroupText = "Hides the group titles over the game's raid frames.",
    rougeHidePetText = "Hides the numbers on your pet's health and power bars.",
    rougeHideStance = "Hides the game's stance bar (forms, stealth, auras). A change in combat waits.",
    rougeHideToTDebuffs = "Hides the small debuff icons beside target of target.",
    rougeHideRoleIcons = "Hides the role icons on the game's raid frames.",
    rougeLighterCooldowns = "The Classic bar's cooldowns and global cooldown in a see-through shade instead of solid black, so you can still see the icon.",
    rougeBar = "EraUI's Classic action bar with no gryphons: one strip of buttons, menu and bags, as dark as Dark Mode's Darkness. A reload applies it.",
    rougeMenuDarkness = "How dark the menu bar's buttons are. 0 leaves them as the game draws them.",
    rougeMenuGrey = "The menu bar's buttons in grey instead of their colours, like Dark Bag Buttons.",
    rougeButtonTheme = "RougeUI's skins on the game's action, pet and stance buttons, bag buttons, cast bar icons and your buffs. Off leaves them as they are.",
    rougeButtonBrightness = "How light the skin's border is.",
    rougeRangeColour = "Action button icons turn red out of range and blue out of mana.",
    rougeKeyPress = "A spinning star flashes on an action button each time you press it.",
    rougeKeyDown = "Spells cast as the key goes down, not when it comes up. The game's own setting, put back when off.",
    rougeAuraTimeGap = "Your buff and debuff timers as 5m and 30s, with no space.",
    rougeAuraNoFade = "Your buffs and debuffs stop blinking as they run out.",
    rougeAuraHideTimers = "Hides the timers under your buffs and debuffs, for a cooldown count addon.",
    rougeTargetAuraSize = "Your target's and focus's buffs and debuffs bigger or smaller. A change in combat waits.",
    rougeDispellable = "Magic buffs you can purge get the bright border on an enemy target. Priests, shamans and warlocks, out of combat.",
    rougeScoreboard = "Names on the battleground scoreboard in their class colour.",
    rougeAutoReady = "Accepts ready checks for you. Don't use it while away from the keyboard.",
    rougeSpellQueue = "Sets the spell queue window from your latency. The game's own setting, put back when off.",
    rougeArenaNumbers = "In arenas, enemy name plates show arena1 to arena5 instead of their names.",
    oldDebuffBorders = "Your debuffs get the old 1.x border, a little thicker, in each debuff type's old shade. A debuff with no type is red.",
    roundedCastBars = "Thick, soft-cornered cast bars for you, your pet, target and focus: the spell icon in its own tile, its name left, the time right. Needs Cast Bars.",
    thickFrames = "Thick dark frames with round corners and taller bars for you, your pet, target, focus and target of target. Elites get a gold mark. Needs Unit Frames.",
    thickFrameRings = "A thick dark ring round each portrait on the thick frames; Edge below can line it in class colours. Off, the portraits sit on the frames without one.",
    thickFrameEdge = "The thick frames' edges. Dark keeps them near black. Class colour adds a fine line round the frames and rings: yours, a player's in theirs, gold for elites.",
    thickFrameParty = "Thick frames on EraUI's Classic-style party frames too, like your pet's. Raid-style party frames aren't changed.",
    partyOutline = "Flat bars and one thick dark outline round the game's raid-style party frames. The outline shows while Edit Mode's Display Border is on.",
    advancedCastBar = "Your own cast bar with the spell icon, cast time and latency. A preview shows while /era is open; hover + on it to move or resize.",
    advancedCastClassFill = "A muted class colour instead of gold. Priests get dark silver so the text stays readable.",
    advancedCastTicks = "Marks each tick on channelled spells whose description gives the ticks. Not every channel does.",
    castBarClassBorder = "Class-coloured outlines on player, target, focus and your nameplate cast bars. NPCs keep theirs.",
    darkNameStrip = "The strip behind the target's and focus's names goes transparent for everyone, so only the health bar is coloured.",
    plainNameStrip = "The strip behind the target's and focus's names keeps the game's colour instead of a player's class colour.",
    castBarColour = "Your own and your pet's cast bar fill. Match look: yellow in Classic, light grey in Dark Mode. Interrupted casts stay red, uninterruptible ones grey.",
    castBarCustomColour = "Click to pick the colour of your own and your pet's cast bar.",
    mapQuestObjectives = "Blizzard's quest objectives on the world map, using the game's own map filter.",
    movableMap = "Drag the world map's header to move it, and its edges or corners to resize it. Normal and full size each keep their own place.",
    revealMap = "Unexplored parts of the world map shaded grey until you explore them. No exploration credit.",
    autoQuests = "Accepts quests and hands in finished ones with one reward or none. Hold Shift to skip; reward choices stay yours.",
    autoGossip = "Picks the only free dialogue option for you. Leaves quests alone. Hold Shift to skip.",
    rewardUpgradeHighlight = "Marks the quest reward that's the best upgrade for your stat profile. You still choose.",
    trainingGuide = "A tab in the Classic spellbook listing the spells still to learn, with their levels, costs and a search. Unchecked prices show a ?.",
    classicChatDragging = "Right-click General or a docked chat tab to unlock, drag and lock the chat window. Its place is remembered.",
    tooltipSkin = "Classic dark tooltips with grey borders for items, spells, units and map buttons. In Dark Mode the border follows the Darkness slider.",
    hideZoneText = "Hides the big zone and subzone names that pop up. The minimap still shows them.",
    rougeAuraClock = "Buff and debuff times from a minute up as a clock, like 1:23, instead of rounded minutes like 2 m.",
    combatAlert = "Shows + Combat in red as a fight starts and - Combat in green as it ends, for a moment above the middle of the screen.",
    fpsLatency = "A small box with your framerate and latency. The latency is the middle of the last minute's readings, so it stays steady. Drag it anywhere.",
    currencyBar = "Your gold and the currencies you track in a small box, so they're always in view. Drag it anywhere.",
    itemLock = "Alt-right-click an item in your bags to lock it. A locked item you sell is bought straight back, and it can't be deleted. Disenchanting isn't blocked.",
    disenchantButton = "For an Enchanter: a Disenchant button on your backpack's window. Click it, then the item to disenchant.",
    flightTimes = "Learns how long each flight takes as you fly it, shows it on the flight map when you point at a place, and a bar of the time left while you fly.",
    gatherTracking = "Keeps Find Minerals or Find Herbs on: turned back on after logging in, zoning or dying.",
    autoWeaponBuff = "Right-click a sharpening stone, weightstone, oil, poison or lure in your bags to put it straight on your weapon.",
    mobTypePlates = "Colours an enemy NPC's nameplate by what it is: a boss purple, a rare silver, an elite gold, a caster blue. Needs Enemy Nameplates.",
    profCooldowns = "Remembers when your crafting cooldowns, like transmutes and Mooncloth, are ready again for every character, and says so in chat.",
    fiveSecondRule = "A small bar that runs down for the five seconds after a spell that costs mana, when Spirit regenerates nothing. Drag it anywhere.",
    groupBuffs = "If your class has a group buff: who in your group is missing it. Click a name to buff them; right-click for the group version.",
    queueHelper = "Your battleground queues on screen with the time waited. When one is ready: a sound even with game sounds off, the taskbar flashing and a countdown.",
    bgTimers = "In a battleground, the countdown to the spirit healer's next resurrection wave while you're alive, so you know how long a death would cost.",
    flagCarriers = "In Warsong Gulch, who carries each flag. Click a name to target them (out of a fight).",
    bgReputation = "Says the reputation each battleground match gave you as you leave it, with what you've gained today. /era bgrep shows today's totals.",
    hideErrors = "Hides the game's red error lines, like Not enough energy or Out of range. Quest progress still shows.",
    maxCameraZoom = "Lets the camera pull back further, to 2.6. Off puts your earlier limit back.",
    noWhatsNewPopup = "What's New no longer opens by itself after an update. The Changelog button and /era updates still show it.",
    cursorRing = "A ring follows your mouse pointer. Its colour, size and thickness show under it while it's on.",
    cursorTrail = "A short, soft trail follows your cursor and fades when you stop. Its options show under it while it's on.",
    hunterFeed = "A button to feed your pet when it's unhappy. Right-click the button to unlock and move it; Pet Feeding Options are below.",
    mageSupplies = "Suggests the food and water to conjure for your target's level. Conjure them from Conjuring & Trade Options below.",
    mageAutoTrade = "Puts full stacks of suitable conjured food and water in trade. Set how many in Conjuring & Trade Options below.",
    roguePoisons = "Set how many poisons you want: at a poison vendor it buys their materials and Flash Powder, then crafts them. Opens from the row beside it.",
    questLog = "Classic quest log and its quest map pane. For a key, set Classic Quest Log in Keybindings > AddOns.",
    bagsBank = "Classic bag and bank windows.",
    merchantSkin = "Classic merchant and buyback windows.",
    mailSkin = "Classic mailbox and letter windows.",
    auctionHouse = "Classic auction house window.",
    groupFinderPvp = "Classic group finder and PvP windows.",
    blizzardSettings = "Classic frame for the game's own Settings window.",
    updateCheck = "Tells you in chat when a newer EraUI is out. It uses a hidden chat channel, which takes one of your chat channel slots.",
    hideKeybindText = "Hides the key labels on your action buttons. Your keybinds still work. A change made in combat waits until it ends.",
    hideMacroText = "Hides macro names on your action buttons. A change made in combat waits until it ends.",
    upgradeSpellRanks = "A new rank you learn replaces the rank it outgrew on your action bars, after any fight. Lower ranks you placed, macros and items stay.",
    actionRings = "Hold a ring's key to open it round your cursor. Point at a slice and let go to use it; let go in the middle to cancel.",
    actionRingScale = "How big your rings are. A change in a fight waits for it to end.",
    actionRingNames = "The name of the slice you point at, under the ring.",
    actionRingCooldowns = "Cooldown sweeps on the icons, and how many of each item you carry.",
    actionRingMotion = "The icons swirl in as a ring opens and swirl out as it closes, and the slice you pick glows. Off, rings just show and go.",
    actionRingEditor = "Up to 10 rings of 16 slices. Make one, fill it, then give it a key in Key Bindings > AddOns > EraUI.",
    actionFlyouts = "Hover an action button and click the + on its edge to add a slot. Drag a spell, item or macro onto it. The arrow opens it, in a fight too.",
    actionFlyoutDirection = "Which way your flyouts open from their button. A change in a fight waits for it to end.",
    actionFlyoutArrowColour = "The colour of the small arrow on a button with a flyout. Click to pick one.",
    foodDrink = "A pop-up list of the food and drink in your bags that you can use, strongest first, with what each gives. Click one to eat or drink it. Set its key in Key Bindings > AddOns > EraUI.",
    foodDrinkStyle = "How the list looks: Blizzlike, Neutral or Modern.",
    foodDrinkOpen = "Hold: the list stays open while you hold the key. Press once: one press opens it, the next closes it.",
    foodDrinkAnim = "The list fades and grows in as it opens. Off, it just appears.",
    foodDrinkWhere = "Opens the list at your mouse cursor or in the middle of the screen.",
    foodDrinkPotions = "Adds a Potions tab to the list for bandages, potions, healthstones and mana gems. Like the rest, it opens out of a fight only.",
    foodDrinkLow = "A line in your chat when the food you can use, or the drink if you use mana, drops under this many.",
    foodDrinkMacro = "Makes a macro called EraUI Food and puts it on your cursor. Drop it on an action bar: clicking it opens and closes the list.",
    healerAlerts = "Made for healers. Lines in the middle of the screen when you're out of line of sight, out of mana, stunned or silenced, or have aggro in a group. A small Low mana line shows below the percent you pick.",
    healerAlertsUnlock = "Unlock to drag the alerts anywhere. Lock, or right-click them, when you're done.",
    healerAlertsLowMana = "Low mana shows on screen below this much mana. It never goes to chat.",
    healerAlertsChat = "Short lines to party or raid chat too, like OOM, Out of line of sight or Stunned. Once in 10 seconds for each kind, never when you're not in a group.",
    healerAlertsSound = "A sound with each alert.",
    healerAlertsPlace = "Puts the alerts back where they first showed, above the middle of the screen.",
    lootReminder = "Remembers a boss you kill for 10 minutes. Start a Hearthstone or a teleport before looting it and a big warning shows. Leaving the instance says so in your chat.",
    lootReminderSound = "A sound with the warning.",
    zoneQuests = "The quest tracker shows only the quests for the zone you're in, the quest you're following on top. Your own list comes back when you turn it off.",
    zoneQuestsKeepCompleted = "Finished quests for this zone stay in the tracker.",
    libraryBooks = "A window listing every library book your librarian takes: Done, In bags or Still needed, with where each one is. Click a book to look for it.",
    libraryBooksOpen = "Shows the book list. Escape or its x closes it.",
    compassStrip = "A thin compass across the top of the screen. A gold mark shows your waypoint, the quest you track or the book you picked, with yards.",
    compassStripWidth = "How wide the strip is: Narrow, Medium or Wide.",
    compassStripUnlock = "Unlock to drag the strip anywhere. Lock, or right-click it, when you're done.",
    compassStripPlace = "Puts the strip back at the top of the screen.",
    farmMode = "For herbing and mining: /era farm, its key in Key Bindings or Start below makes the minimap big and hides everything but your main action bar, your player and target frames, the cast bar and loot. Drag the bar above the minimap to move it. Tooltips are hidden too. The x, Escape or /era farm again turns it off.",
    farmModeStart = "Turns Farm Mode on or off, the same as /era farm. In a fight it waits for the fight to end.",
    farmModeSize = "How much of the screen's height the minimap takes: Small, Medium or Large.",
    farmModeGatherOnly = "The route skips spots that need more Herbalism or Mining than you have. The bar's tick does the same.",
    farmModeAutoRoute = "The herb or ore route that starts when you turn Farm Mode on. The bar's Herbs and Ore buttons change it any time.",
    goldTracker = "A window counting the gold and loot you make this session: coins, quest gold, what your loot is worth, gold per hour and XP.",
    goldTrackerOpen = "Shows the tracker window. Escape or its x closes it.",
    goldTrackerUnlock = "Unlock to drag the window anywhere. Lock, or right-click it, when you're done.",
    goldTrackerCompact = "Folds the window down to gold per hour, total and time. The - button on the window does the same.",
    goldTrackerSummary = "When you log out, a short summary of the session is kept and printed in your chat the next time you log in.",
    goldTrackerPlace = "Puts the window back where it first showed.",
    jumpCounter = "A small box counting your jumps, kept for each character. Only jumps from the ground count.",
    jumpCounterUnlock = "Unlock to drag the counter anywhere. Lock, or right-click it, when you're done.",
    jumpCounterAll = "A second line under your count adding up the jumps of every character you've played with it on.",
    jumpCounterPlace = "Puts the counter back where it first showed, above the middle of the screen.",
    matchFocusSize = "Your focus frame takes the target frame's size. Off, it keeps the game's own layout.",
    advancedCastLatency = "A red zone at the end of the bar, as long as your world latency. It shows whenever the cast's length can be read.",
    advancedCastBatch = "With Create All or a number of crafts, the bar shows which one you're on, like 4 / 133, and the time left for them all.",
    fastAutoLoot = "Takes all the loot at once, without the loot window. Not in combat; hold Shift to skip.",
    ammoRestock = "At a vendor that sells your bow's arrows or your gun's shot, a panel beside the merchant buys what you need to get back up to your amount.",
    ammoRestockTarget = "How much ammo you want to carry. All your arrows (or all your shot) count, whatever kind they are.",
    ammoRestockAuto = "Buys your ammo as soon as you open the vendor, without the click.",
    junkValueSummary = "When you open a merchant, says in chat how many grey items you carry and what they sell for.",
    durabilityWarning = "Warns you once when any gear you wear drops to 20% durability or less. Repairing resets it.",
    linkToggle = "Clicking an item or spell link in chat a second time closes its tooltip.",
    webLinks = "Web and Discord links in chat can be clicked. A box opens with the link ready to copy with Ctrl+C.",
    chatArrowKeys = "While you type in chat, left and right move along your line and up and down bring back what you sent. Without it the game wants Alt held for these.",
    showWelcomeOnLogin = "Shows the EraUI welcome each time you log in. A /reload doesn't show it.",
    blockDuels = "Declines duel requests for you. Hold Shift to skip.",
    blockGuildInvites = "Declines guild invites, and guild charters someone offers you to sign. Hold Shift to skip.",
    blockPartyInvites = "Declines group invites for you. With Party from Friends on, your friends' invites are still accepted. Hold Shift to skip.",
    partyFromFriends = "Accepts group invites from your character friends, even with Block Party Invites on. Hold Shift to skip.",
    inviteFromWhispers = "A character friend who whispers you \"invite\" gets a group invite, as long as you're able to invite.",
    autoSummon = "Accepts a summon after one second, outside combat. Hold Shift to skip.",
    autoResurrect = "Accepts a resurrection outside combat. Hold Shift to skip.",
    releasePvP = "Releases your spirit one second after you die, in battlegrounds only. Hold Shift to skip.",
    pvpMarks = "A small strip with your Honor and your Warsong, Arathi, Alterac and Darkspear marks. A mark count turns gold when the stack is full. Drag it anywhere.",
    contextMenus = "In Dark Mode, right-click menus and dropdown lists in near black with the tooltips' grey border. Follows the Darkness slider. The rows stay the game's.",
    tooltipIDs = "Item, spell and NPC ID numbers on tooltips, where the game gives them. They show from your next hover.",
    spellbookCombatDrag = "Lets you drag spells from the spellbook to your bars in a fight, with the game's own spell buttons.",
    floatingComboPoints = "Your combo points as orbs below your character. Hover them and right-click the + to move or resize; left-click it to lock.",
    comboPointRed = "Draws the floating combo point orbs in red instead of gold.",
    energyBar = "A floating energy bar with its value. Hover the bar for a + to move or resize it.",
    rageBar = "A floating rage bar with its value. Hover the bar for a + to move or resize it.",
    manaBar = "A floating mana bar with its value. Hover the bar for a + to move or resize it.",
    druidResourceBar = "One floating bar for mana, cat energy or bear rage, switching with your form. Hover it for a + to move or resize it.",
    swingTimer = "Bars for your main-hand and off-hand swings. Hover a bar for a + to move or resize it.",
    rangedSwingTimer = "A bar for your ranged attacks and wand shots, with a ranged weapon equipped. Hover it for a + to move or resize it.",
    cursorRingClassColour = "The ring in your class colour. Off, it's white.",
    cursorCastClassColour = "The cast ring in your class colour. Off, it uses the custom colour below.",
    cursorTrailClassColour = "The trail in your class colour. Off, it uses the custom colour below.",
    classReminders = "Big alerts on your screen when a class buff, your pet, a poison or a supply is missing. Its options are in the box below.",
}

-- Descriptions for rows that never had a card of their own text.
settingHelp.presets = "A ready-made set of options: Quality of Life only, or the full Classic look. You can change anything afterwards."
settingHelp.darkModeDarkness = "From light grey (40) to black (100). Everything Dark Mode touches follows it at once."
settingHelp.darkenClassColours = "Class-coloured unit borders darken with the slider too. Off, they keep their full class colour. Dark Mode only."
settingHelp.cursorRingSize = "How wide the cursor ring is."
settingHelp.cursorRingThickness = "How thick the ring's line is."
settingHelp.cursorCastSize = "How wide the cast ring is."
settingHelp.cursorCastOpacity = "How solid the cast ring looks."
settingHelp.cursorTrailSize = "How wide the trail is."
settingHelp.cursorTrailOpacity = "How solid the trail looks."
settingHelp.cursorTrailLength = "How long the trail takes to fade."
settingHelp.cursorCastColour = "Click to choose a custom colour. Used while Class-coloured Cast Ring is off."
settingHelp.cursorTrailColour = "Click to choose a custom colour. Used while Class-coloured Cursor Trail is off."
settingHelp.damageFont = "The font of the damage and healing numbers over your targets."
settingHelp.damageTextScale = "How big the damage and healing numbers over your targets are."
-- Screen & Cursor > Mini-games (Modules/MiniGames.lua).
settingHelp.miniGameFlight = "A mini-game opens as you take off on a flight path and closes when you land. Never in a fight. Off opens nothing."
settingHelp.miniGameWhack = "Whack the heads before they duck, stage by stage. Bosses every 5th stage. /era whack opens it too."
settingHelp.miniGameBlast = "Match three or more of a race to meet each level's goal. A boss every 10th level. /era blast opens it too."
settingHelp.miniGameSounds = "Sounds and voices in the mini-games: hits, chimes, fanfares and drums."
settingHelp.miniGameReset = "Starts both games' levels again. Coins, power-ups and unlocks go too. Best scores stay."
-- Rows whose description is another setting's (the Classic / Dark Mode choice).
local HELP_KEY = {appearanceChoice = "darkMode"}

-- No row says "experimental" any more (Squirt, 2026-11-14: he tries every
-- new option in game right away). Rows used to carry it after their name
-- until he had seen them work; new options still start off.

local function DefaultText(key)
    if key == "presets" or key == "rewardProfile" or key == "classTools" or key:find("^more") then return nil end
    if key == "miniGameWhack" or key == "miniGameBlast" or key == "miniGameReset" then return nil end
    if key == "abilityTrailIgnored" or key == "abilityTrailPlace" or key == "abilityTrailUnlock" or key == "actionRingEditor" then return nil end
    if key == "healerManaUnlock" or key == "healerManaPlace" then return nil end
    if key == "dispelSquaresUnlock" or key == "dispelSquaresPlace" then return nil end
    if key == "jumpCounterUnlock" or key == "jumpCounterPlace" then return nil end
    if key == "dispelSquaresSize" then return "Default: 22 px." end
    if key == "dispelSquaresPerRow" then return "Default: 10." end
    if key == "dispelSquaresGrow" then return "Default: Right." end
    if key == "trinketBarUnlock" or key == "trinketBarPlace" or key == "trinketBarSets" then return nil end
    if key == "plateDebuffLarge" or key == "plateDebuffMedium" or key == "plateDebuffSmall" then
        local size = EraUI.settingDefaults[key]
        return type(size) == "number" and ("Default: " .. size .. " px.") or nil
    end
    if key == "trinketBarSize" then return "Default: 36 px." end
    if key == "trinketGridColumns" then return "Default: 6." end
    if key == "trinketBarOpen" then return "Default: Hover." end
    if key == "trinketBarTimeStyle" then return "Default: Short." end
    if key == "actionFlyoutDirection" then return "Default: Up." end
    if key == "actionFlyoutArrowColour" then return "Default: Gold." end
    if key == "foodDrinkMacro" then return nil end
    if key == "goldTrackerOpen" or key == "goldTrackerUnlock" or key == "goldTrackerPlace" then return nil end
    if key == "healerAlertsUnlock" or key == "healerAlertsPlace" then return nil end
    if key == "healerAlertsLowMana" then return "Default: 30%." end
    if key == "libraryBooksOpen" or key == "compassStripUnlock" or key == "compassStripPlace" then return nil end
    if key == "compassStripWidth" then return "Default: Medium." end
    if key == "farmModeStart" then return nil end
    if key == "farmModeSize" then return "Default: Medium." end
    if key == "farmModeAutoRoute" then return "Default: Off." end
    if key == "minimapLookKey" then return "Default: Alt." end
    if key == "foodDrinkStyle" then return "Default: Blizzlike." end
    if key == "foodDrinkOpen" then return "Default: Hold." end
    if key == "foodDrinkWhere" then return "Default: Cursor." end
    if key == "foodDrinkLow" then return "Default: Off." end
    if key == "healerManaWidth" then return "Default: 130 px." end
    if key == "healerManaLow" then return "Default: 30%." end
    if key == "abilityTrailDirection" or key == "abilityTrailPartyDirection" then return "Default: Right." end
    if key == "abilityTrailSeconds" then return "Default: 10 sec." end
    if key == "abilityTrailBorder" then return "Default: Match look." end
    if key == "abilityTrailBorderColour" then return "Default: light grey." end
    if key == "abilityTrailSpeed" then return "Default: 12 px a second." end
    if key == "abilityTrailDistance" then return "Default: 200 px." end
    if key == "abilityTrailSize" or key == "abilityTrailPartySize" then return key == "abilityTrailSize" and "Default: 36 px." or "Default: 29 px." end
    if key == "abilityTrailCount" or key == "abilityTrailPartyCount" then return "Default: 5." end
    if key == "thankBuffsMessage" then return "Default: " .. (EraUI.settingDefaults[key] or "Thanks for the %spell%!") end
    if key == "nameInChatName" then return "Default: none." end
    if key == "miniGameFlight" then return "Default: Off." end
    if key == "appearanceChoice" then return "Default: Classic." end
    if key == "cleanMinimapStyle" then return "Default: Hover." end
    if key == "thickFrameEdge" then return "Default: Dark." end
    local rougeDefaults = {rougeFramesBars = "Thick", rougeFramesName = "Above the bars", rougeFramesHealth = "Class",
        rougeFramesNumbers = "Short", rougeFramesText = "13", rougeFramesPlate = "Dark", rougeFramesYou = "Normal",
        rougeFramesFont = "Game's", rougeButtonTheme = "Off", rougeFramesPowerColour = "blue"}
    if rougeDefaults[key] then return "Default: " .. rougeDefaults[key] .. "." end
    if key == "castBarColour" then return "Default: Match look." end
    if key == "castBarCustomColour" then return "Default: light grey." end
    if key == "statTrackerLayout" then return "Default: List." end
    if key == "statTrackerShow" then return "Default: Always." end
    if key == "statTrackerScale" or key == "squareMinimapScale" or key == "actionRingScale" or key == "healerManaScale" then return "Default: 100%." end
    if key == "statTrackerPerLine" then return "Default: All." end
    if key == "statTrackerNameColour" then return "Default: Match look." end
    if key == "statTrackerNameCustomColour" then return "Default: gold." end
    if key == "showAllSpellRanks" or (EraUI.cvarSettings and EraUI.cvarSettings[key]) then
        return "Default: keep your existing game preference."
    end
    if key == "damageTextScale" then return "Default: 1.00x." end
    if key == "cursorCastColour" or key == "cursorTrailColour" then return "Default: white." end
    local default = EraUI.settingDefaults[key]
    if key == "damageFont" then
        for _, font in ipairs(EraUI.CombatFonts or {}) do
            if font.key == default then return "Default: " .. font.name .. "." end
        end
        return nil
    end
    if key == "cursorTrailLength" and type(default) == "number" then return string.format("Default: %.2fs.", default / 100) end
    if type(default) == "number" then return "Default: " .. default .. "." end
    return "Default: " .. (default and "On" or "Off") .. "."
end

-- What a greyed row waits for: a choice of another option, or the switch it
-- needs first (with that switch's tab when it is elsewhere). The footer and
-- the walkthrough of what's new (Core/SettingsTour.lua) both say it.
local function WaitingFor(frame, key)
    if NEEDS_CHOICE[key] then return NEEDS_CHOICE[key][3] end
    local missing = MissingParent(key) or Parents(key)[1]
    local where = ""
    local home = frame.rowHome and frame.rowHome[DEPEND_ROWS[missing] or missing]
    local mine = frame.rowHome and frame.rowHome[key]
    if home and mine and (home.tab ~= mine.tab or home.sub ~= mine.sub) then
        where = " (" .. Nav.Crumb(frame, home) .. ")"
    end
    return "Switch on " .. (DEPEND_NAMES[missing] or "its parent option") .. " first" .. where .. "."
end

-- A row's description for the footer: its help (or its summary), then, each
-- only when it applies, Coming soon, what it waits for, a hand-over note, a
-- reload line (not for a Coming soon switch, which can't be turned on) and
-- its default. The extras come back as one line, gold then grey.
local function Describe(frame, row)
    local key = row.settingKey or ""
    local help = row.helpText and row.helpText()
    help = help or settingHelp[HELP_KEY[key] or key] or row.summary or ""
    local extras = {}
    if row.unavailable then extras[#extras + 1] = "Coming soon: not finished yet." end
    if row.dependencyDisabled then extras[#extras + 1] = WaitingFor(frame, key) end
    local default
    if row.handedOver then
        extras[#extras + 1] = key == "revealMap" and MAP_HANDED_OVER_HELP or HANDED_OVER_HELP
    else
        if key == "damageFont" then extras[#extras + 1] = "Needs a log out to apply. A /reload won't do it."
        elseif reloadSettings[HELP_KEY[key] or key] and not row.unavailable then extras[#extras + 1] = "Needs /reload to apply." end
        default = DefaultText(key)
    end
    local text = #extras > 0 and ("|cffe6c36a" .. table.concat(extras, " ") .. "|r") or ""
    if default then text = text .. (text ~= "" and "  " or "") .. "|cff9aa0a8" .. default .. "|r" end
    return help, text
end

-- The footer's hint: whether a reload is waiting (or a note left for you).
local function HintText(frame)
    if frame.setupMode then
        frame.reloadHint:SetText("Your choices are saved as you go.")
        if frame.reloadButton then frame.reloadButton:Hide() end
        return
    end
    local pending = false
    for key in pairs(reloadSettings) do
        local enabled = EraUI:GetSavedSetting(key) and true or false
        if enabled ~= frame.loadedSettings[key] then pending = true; break end
    end
    if frame.reloadButton then frame.reloadButton:SetShown(pending) end
    if frame.footerMessage then frame.reloadHint:SetText(frame.footerMessage); return end
    frame.reloadHint:SetText(pending
        and "Changes saved. Click Reload UI to apply them."
        or "No reload needed for your current settings.")
end

local function UpdateReloadHint(frame)
    -- Called after every settings change: keep dependent options and the
    -- preset label current too.
    if frame.RefreshDependencies then frame:RefreshDependencies() end
    if frame.UpdatePresetLabel then frame:UpdatePresetLabel() end
    HintText(frame)
end

-- A row's saved value (swing timers are kept per character).
local function Saved(key)
    if EraUI.charSettingKeys and EraUI.charSettingKeys[key] then return EraUI:GetCharSetting(key) and true or false end
    return EraUI:GetSavedSetting(key) and true or false
end

-- A switch row. Its tab and place come from Core/SettingsNav.lua. (icon is
-- from the old cards and goes unused.)
local function MakeCheck(parent, label, key, icon, summary, unavailable)
    local check = Rows.Tick(parent, key, label, summary, unavailable)
    check:SetChecked(not check.unavailable and Saved(key))
    check:SetScript("OnClick", function(self)
        -- Greyed, handed over or Coming soon: nothing changes, the tick goes back.
        if unavailable or self.dependencyDisabled or self.handedOver then
            self:SetChecked(not self.unavailable and Saved(key))
            return
        end
        local charKey = EraUI.charSettingKeys and EraUI.charSettingKeys[key]
        local previous
        if charKey then previous = EraUI:GetCharSetting(key) else previous = EraUI:GetSavedSetting(key) end
        local value = self:GetChecked() and true or false
        if charKey then EraUI:SetCharSetting(key, value) else EraUI:SetSetting(key, value) end
        UpdateReloadHint(parent)
        if parent.setupMode and reloadSettings[key] then return end
        -- Darken class colours too re-tints at once with the Darkness slider's
        -- own refresh (Core/Appearance.lua), quietly as its old tick did.
        if key=="darkenClassColours" then
            local classic=EraUI.Classic or {}
            if classic.RefreshDarkness then classic.RefreshDarkness() end
            return
        end
        if AFK_KEYS[key] then
            if EraUI.modules.AFKScreen then EraUI.modules.AFKScreen:Refresh() end
            if key=="afkScreen" then EraUI:Status(value and "AFK Screen enabled. Type /era afk to preview it." or "AFK Screen disabled.")
            else EraUI:Status("AFK Screen: "..label..(value and " enabled." or " disabled.")) end
            return
        end
        -- Dark Menu Bar, Dark Bag Buttons, Dark Windows and Black Pages
        -- repaint at once (Look/BarArt.lua, Core/Appearance.lua),
        -- through EraUI.Classic: this file has no ns.
        if key=="darkMenuBar" or key=="darkBagButtons" or key=="darkWindows" or key=="blackPages" then
            local classic=EraUI.Classic or {}
            local refresh=classic[key=="darkMenuBar" and "RefreshDarkMenuBar" or key=="darkBagButtons" and "RefreshDarkBagButtons"
                or "RefreshDarkWindows"]
            if refresh then refresh() end
            local name=key=="darkMenuBar" and "Dark Menu Bar " or key=="darkBagButtons" and "Dark Bag Buttons "
                or key=="darkWindows" and "Dark Windows " or "Black Pages "
            -- Dark Bag Buttons needs no Dark Mode, so it never waits for it.
            local later=key=="darkBagButtons" and "" or key=="darkMenuBar" and " It shows once Dark Mode is applied."
                or " They show once Dark Mode is applied."
            EraUI:Status(name..(value and "enabled." or "disabled.")..(value and not EraUI:GetSetting("darkMode") and later or ""))
            return
        end
        -- Bag Addon Windows (under Dark Bag Buttons): the bag addon's bag
        -- icons repaint at once with the bag bar's refresh (Look/BarArt.lua).
        if key=="darkBagAddonSlots" then
            local classic=EraUI.Classic or {}
            if classic.RefreshDarkBagButtons then classic.RefreshDarkBagButtons() end
            EraUI:Status("Dark Bag Buttons: "..label..(value and " enabled." or " disabled."))
            return
        end
        -- Flat Bars changes the unit-frame and cast bars' fill at once
        -- (Look/BaseNames.lua, Modules/AdvancedCastBar.lua); a protected bar in
        -- a fight follows when it ends.
        if key=="flatBars" then
            local classic=EraUI.Classic or {}
            local done=true
            if classic.RefreshFlatBars then done=classic.RefreshFlatBars()~=false end
            if EraUI.modules.AdvancedCastBar then EraUI.modules.AdvancedCastBar:Refresh() end
            EraUI:Status("Flat Bars "..(value and "enabled." or "disabled.")..(done and "" or " Some bars change when combat ends."))
            return
        end
        -- Thick Aura Borders: its own switch, Classic or Dark Mode, at once.
        if key=="thickAuraBorders" then
            if parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.AuraStyle then EraUI.modules.AuraStyle:RefreshBorders() end
            -- A RougeUI Inspired skin leaves your auras to them, or takes them back.
            local tweaks=EraUI.modules.RougeTweaks
            if tweaks and tweaks.RefreshAuras then tweaks:RefreshAuras() end
            EraUI:Status("Thick Aura Borders "..(value and "enabled." or "disabled."))
            return
        end
        -- RougeUI Inspired Frames and its options: a pass dresses the unit
        -- frames again at once (Look/UnitRing.lua); in a fight it waits.
        if key:match("^rougeFrames") or key=="rougeExtras" then
            if FOLD_PARENTS[key] and parent.RefreshFolds then parent:RefreshFolds() end
            local look=EraUI.Look
            if look and look.Queue then look.Queue() end
            if key=="rougeFrames" then
                EraUI:Status("RougeUI Inspired Frames "..(value and "enabled." or "disabled.")..(InCombatLockdown and InCombatLockdown() and " The frames change when combat ends." or ""))
            end
            return
        end
        -- RougeUI Inspired's tweaks (Modules/RougeTweaks.lua): at once, or after combat.
        -- RougeUI Bar: Action Bars on and Gryphons off, your own two kept
        -- for when it goes off (both apply at a reload).
        if key=="rougeLighterCooldowns" then
            if EraUI.Classic and EraUI.Classic.CalmCooldowns then EraUI.Classic.CalmCooldowns() end
            return
        end
        if key=="rougeBar" then
            EraUIDB=EraUIDB or {}
            if value then
                EraUIDB.rougeBarBefore=EraUIDB.rougeBarBefore or {actionBars=Saved("actionBars")==true, gryphons=Saved("gryphons")~=false}
                EraUI:SetSetting("actionBars", true); EraUI:SetSetting("gryphons", false)
            elseif EraUIDB.rougeBarBefore then
                EraUI:SetSetting("actionBars", EraUIDB.rougeBarBefore.actionBars); EraUI:SetSetting("gryphons", EraUIDB.rougeBarBefore.gryphons)
                EraUIDB.rougeBarBefore=nil
            end
            for _, other in ipairs({"actionBars", "gryphons"}) do
                local row=parent.checks and parent.checks[other]
                if row then row:SetChecked(Saved(other)) end
            end
            UpdateReloadHint(parent)
            EraUI:Status("RougeUI Bar "..(value and "on" or "off")..". Type /reload to apply it.")
            return
        end
        if key:match("^rouge")then
            if FOLD_PARENTS[key] and parent.RefreshFolds then parent:RefreshFolds() end
            local tweaks=EraUI.modules.RougeTweaks
            if tweaks and tweaks.Refresh then tweaks:Refresh() end
            return
        end
        -- Classic Debuff Borders: the debuff row restyled at once.
        if key=="oldDebuffBorders" then
            if EraUI.modules.AuraStyle then EraUI.modules.AuraStyle:RefreshDebuffArt() end
            EraUI:Status("Classic Debuff Borders "..(value and "enabled." or "disabled."))
            return
        end
        -- Rounded Cast Bars: the Classic cast bars' new look at once
        -- (Look/CastModule.lua; a protected bar in a fight follows when it
        -- ends), the Advanced Cast Bar's fine line, then the class colour
        -- on the new line (Modules/ClassAccents.lua).
        if key=="roundedCastBars" then
            local classic=EraUI.Classic or {}
            local done=true
            if classic.RefreshRoundedCasts then done=classic.RefreshRoundedCasts()~=false end
            if EraUI.modules.AdvancedCastBar then EraUI.modules.AdvancedCastBar:Refresh() end
            if EraUI.modules.ClassAccents then EraUI.modules.ClassAccents:Refresh() end
            EraUI:Status("Rounded Cast Bars "..(value and "enabled." or "disabled.")..(done and "" or " Some bars change when combat ends."))
            return
        end
        -- Thick Frames and its two ticks: the unit frames take their new look
        -- at once (Look/UnitModule.lua); in a fight it waits for the end.
        if key=="thickFrames" or key=="thickFrameRings" or key=="thickFrameParty" then
            local classic=EraUI.Classic or {}
            local done=true
            if classic.RefreshThickFrames then done=classic.RefreshThickFrames()~=false end
            local name=key=="thickFrames" and "Thick Frames " or "Thick Frames: "..label.." "
            EraUI:Status(name..(value and "enabled." or "disabled.")..(done and "" or " Some frames change when combat ends."))
            return
        end
        -- Raid-style Party Outline: the game's raid-style party frames take
        -- the look at once (Classic/PartyOutline.lua); in a fight it waits.
        -- Switched on, chat says where it shows, or that Forever Enhanced
        -- Raid Frames has the party.
        if key=="partyOutline" then
            local classic=EraUI.Classic or {}
            local done=true
            if classic.RefreshPartyOutline then done=classic.RefreshPartyOutline()~=false end
            local note=""
            if value then
                local aside=classic.PartyOutlineStepsAside and classic.PartyOutlineStepsAside()
                note=aside and " Forever Enhanced Raid Frames draws your party, so it steps aside."
                    or " It shows on raid-style party frames with Edit Mode's Display Border on."
            end
            EraUI:Status("Raid-style Party Outline "..(value and "enabled." or "disabled.")..note..(done and "" or " Some frames change when combat ends."))
            return
        end
        -- Square Minimap: the minimap goes square, or round again, at once
        -- (Look/MapSquare.lua); in a fight it waits for the end. With
        -- Minimap waiting for a reload, it shows once that's applied.
        if key=="squareMinimap" then
            -- Its Square Size slider opens or closes under it at once.
            if parent.RefreshFolds then parent:RefreshFolds() end
            local classic=EraUI.Classic or {}
            local done=true
            if classic.RefreshSquareMinimap then done=classic.RefreshSquareMinimap()~=false end
            local note=(value and EraUI:GetSetting("minimap")==false) and " It shows once Minimap is applied." or ""
            EraUI:Status("Square Minimap "..(value and "enabled." or "disabled.")..note..(done and "" or " The minimap changes when combat ends."))
            return
        end
        -- Debuff Sizes on Nameplates and Everyone's Debuffs: the enemy plates
        -- follow at once (Look/PlateDebuffs.lua); what a fight holds back
        -- follows when it ends. The tick opens or closes its rows, and its
        -- lists in the left column (Core/SettingsPlateDebuffs.lua).
        if key=="plateDebuffGroups" or key=="plateDebuffAnyone" then
            if key=="plateDebuffGroups" then
                if EraUI.PlateDebuffRows and EraUI.PlateDebuffRows.Sync then EraUI.PlateDebuffRows.Sync() end
                if parent.RefreshFolds then parent:RefreshFolds() end
            end
            local classic=EraUI.Classic or {}
            local done=true
            if classic.RefreshPlateDebuffs then done=classic.RefreshPlateDebuffs()~=false end
            local note=(value and key=="plateDebuffGroups" and EraUI:GetSetting("enemyNameplates")==false)
                and " It shows once Enemy Nameplates is applied." or ""
            local name=key=="plateDebuffGroups" and "Debuff Sizes on Nameplates " or "Debuff Sizes on Nameplates: Everyone's Debuffs "
            EraUI:Status(name..(value and "enabled." or "disabled.")..note..(done and "" or " The plates change when this fight ends."))
            return
        end
        -- Remember Minimap Zoom: listens, or stops, at once; switched on, it
        -- starts from the zoom you have now (Modules/MinimapZoom.lua).
        if key=="minimapLook" then
            if parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.MinimapLook then EraUI.modules.MinimapLook:Refresh() end
            EraUI:Status("Look-around Minimap "..(value and "enabled. Hold Alt (or your Key) over the minimap, then drag or scroll down." or "disabled."))
            return
        end
        if key=="rememberMinimapZoom" then
            if EraUI.modules.MinimapZoom then EraUI.modules.MinimapZoom:Refresh() end
            EraUI:Status("Remember Minimap Zoom "..(value and "enabled. The zoom you leave your minimap at comes back when you log in." or "disabled."))
            return
        end
        -- The sparkles: the game's own settings change, or go back, at once
        -- (Modules/QuestSparkles.lua).
        if key=="questSparkles" or key=="gatherSparkles" then
            if EraUI.modules.QuestSparkles then EraUI.modules.QuestSparkles:Refresh() end
            local name=key=="questSparkles" and "Quest Item Sparkles" or "Herb and Ore Sparkles"
            EraUI:Status(name..(value and " enabled. If you don't see them yet, /reload." or " disabled."))
            return
        end
        -- Open Clams: starts, or stops and hides its button, at once
        -- (Modules/OpenClams.lua). With Clam Opener loaded, that does the job.
        if key=="bgReputation" then
            if EraUI.modules.HotbarExtras then EraUI.modules.HotbarExtras:Refresh() end
            EraUI:Status("Battleground Reputation (/era bgrep) "..(value and "enabled." or "disabled."))
            return
        end
        if key=="queueHelper" or key=="bgTimers" or key=="flagCarriers" then
            if EraUI.modules.PvPExtras then EraUI.modules.PvPExtras:Refresh() end
            local names={queueHelper="Queue Helper",bgTimers="Battleground Timers",flagCarriers="Flag Carriers"}
            EraUI:Status(names[key].." "..(value and "enabled." or "disabled."))
            return
        end
        if key=="profCooldowns" or key=="fiveSecondRule" or key=="groupBuffs" then
            if EraUI.modules.ClassExtras then EraUI.modules.ClassExtras:Refresh() end
            local names={profCooldowns="Profession Cooldowns",fiveSecondRule="Five Second Rule",groupBuffs="Group Buffs"}
            EraUI:Status(names[key].." "..(value and "enabled." or "disabled."))
            return
        end
        if key=="mobTypePlates" then
            if EraUI.Look and EraUI.Look.Plates and EraUI.Look.Plates.Each then
                pcall(EraUI.Look.Plates.Each, function(u) if type(u.UpdateHealthColor)=="function" then pcall(u.UpdateHealthColor, u) end end)
            end
            EraUI:Status("Mob Type Colours "..(value and "enabled." or "disabled."))
            return
        end
        if key=="flightTimes" or key=="gatherTracking" then
            if EraUI.modules.TravelExtras then EraUI.modules.TravelExtras:Refresh() end
            EraUI:Status((key=="flightTimes" and "Flight Times " or "Gathering Tracking ")..(value and "enabled." or "disabled."))
            return
        end
        if key=="itemLock" or key=="disenchantButton" or key=="autoWeaponBuff" then
            if EraUI.modules.BagTools then EraUI.modules.BagTools:Refresh() end
            EraUI:Status((key=="itemLock" and "Item Lock " or key=="autoWeaponBuff" and "Auto Weapon Buff " or "Disenchant Button ")..(value and "enabled." or "disabled."))
            return
        end
        if key=="currencyBar" then
            if EraUI.modules.ScreenExtras then EraUI.modules.ScreenExtras:Refresh() end
            EraUI:Status("Currency Bar "..(value and "enabled." or "disabled."))
            return
        end
        if key=="combatAlert" or key=="fpsLatency" then
            if EraUI.modules.ScreenExtras then EraUI.modules.ScreenExtras:Refresh() end
            EraUI:Status((key=="combatAlert" and "Combat Alert " or "FPS & Latency ")..(value and "enabled." or "disabled."))
            return
        end
        if key=="openContainers" then
            local clams=EraUI.modules.OpenClams
            if clams then clams:Refresh() end
            EraUI:Status("All Containers "..(value and "enabled." or "disabled."))
            return
        end
        if key=="openClams" then
            local clams=EraUI.modules.OpenClams
            if clams then clams:Refresh() end
            if value and clams and clams.Standalone and clams.Standalone() then
                EraUI:Status("Open Clams enabled. Clam Opener is loaded, so it opens your clams instead.")
            else
                EraUI:Status("Open Clams "..(value and "enabled. Clams open by themselves out of a fight." or "disabled."))
            end
            return
        end
        -- These start, or stop, at once: their module, name and what to do.
        local live=({movableWindows={"MovableWindows","Movable Windows","Drag a window by its title."},
            wayCommand={"Waypoints","Waypoints","Try /way 45 60."},
            merchantSearch={"MerchantSearch","Merchant Search","The box shows over a vendor's window."},
            cheapestItems={"CheapestItems","Cheapest Items","Open your bags and hold Alt to see them."},
            easyFishing={"EasyFishing","Easy Fishing","With a pole in your hands, double right-click to cast."},
            fishingKey={"EasyFishing","Fishing Keys","Set a key on Fish in Key Bindings, under AddOns."},
            itemMarks={"ItemMarks","Item Marks","Alt and right-click an item in your bags."},
            bankButtons={"BankButtons","Bank Buttons","They show over your bank."},
            bankViewer={"BankViewer","Bank Viewer","Open it with /erabank."},
            questItemTips={"QuestItemTips","Quest Item Tooltips","Quests you did before are added over a few minutes."},
            auctionPrices={"AuctionPrices","Auction Prices","Click Scan Prices at the auction house."},
            commandPalette={"CommandPalette","Command Palette","Open it with /erap."},
            macroList={"MacroList","Macro List","Open it with /eramacros."}})[key]
        if live then
            if EraUI.modules[live[1]] then EraUI.modules[live[1]]:Refresh() end
            EraUI:Status(live[2].." "..(value and "enabled. "..live[3] or "disabled."))
            return
        end
        -- Mail Favourites: its list and star show, or go, at once
        -- (Modules/MailFavourites.lua).
        if key=="mailFavourites" then
            if EraUI.modules.MailFavourites then EraUI.modules.MailFavourites:Refresh() end
            EraUI:Status("Mail Favourites "..(value and "enabled. Your names show beside a mailbox's Send Mail tab." or "disabled."))
            return
        end
        -- Show Their Level: the friend rows showing are done afresh at once
        -- (Modules/ClassFriends.lua).
        if key=="classColourFriendsLevel" then
            if EraUI.modules.ClassFriends then EraUI.modules.ClassFriends:Refresh(true) end
            EraUI:Status("Class-coloured Friends: Show Their Level "..(value and "on." or "off."))
            return
        end
        -- Plain AddOn List, Hide Zzz in Cities and Class-coloured Friends
        -- follow at once (Modules/PlainAddonList.lua, RestInCities.lua and
        -- ClassFriends.lua); Class-coloured Friends opens or folds away Show
        -- Their Level under it.
        if key=="plainAddonList" or key=="hideRestInCities" or key=="classColourFriends" then
            if key=="classColourFriends" and parent.RefreshFolds then parent:RefreshFolds() end
            local module=EraUI.modules[key=="plainAddonList" and "PlainAddonList" or key=="hideRestInCities" and "RestInCities" or "ClassFriends"]
            if module then module:Refresh() end
            local said=key=="plainAddonList" and (value and " The AddOn list shows as one plain list." or " The grouped list is back next time it opens.")
                or key=="hideRestInCities" and (value and " In a capital city your level shows instead of the Zzz." or "")
                or (value and " Open your friends list to see it." or "")
            EraUI:Status(label..(value and " enabled." or " disabled.")..said)
            return
        end
        -- Ability Trail's ticks (Modules/AbilityTrail.lua): each trail starts,
        -- or stops and clears, at once; the shared ones are read as icons
        -- come. Scrolling Icons swaps Speed and Travel Distance for Show For;
        -- Tooltip frees or greys Spell ID.
        if key:find("^abilityTrail") then
            if key=="abilityTrailScroll" and parent.RefreshFolds then parent:RefreshFolds() end
            if key=="abilityTrailTooltip" then parent:RefreshDependencies() end
            if EraUI.modules.AbilityTrail then EraUI.modules.AbilityTrail:Refresh() end
            if key=="abilityTrail" then
                EraUI:Status("Ability Trail: your trail "..(value and "on. Your abilities show as you use them; drag one to move it." or "off."))
            elseif key=="abilityTrailParty" then
                EraUI:Status("Ability Trail: party trails "..(value and "on." or "off."))
            else
                EraUI:Status("Ability Trail: "..label..(value and " on." or " off."))
            end
            return
        end
        -- Action Rings and its ticks (Modules/ActionRings.lua): the switch opens
        -- or closes its rows and starts or stops the rings at once (in a
        -- fight, when it ends, and chat says so, once that fight); the ticks
        -- are read as a ring opens.
        if key:find("^actionRing") then
            if key=="actionRings" and parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.ActionRings then EraUI.modules.ActionRings:Refresh() end
            if key=="actionRings" then
                local later=""
                if InCombatLockdown() then
                    later=value and " Your rings start when this fight ends." or " Your rings stop when this fight ends."
                    if EraUI.RingSecure then EraUI.RingSecure.told=true end
                end
                EraUI:Status("Action Rings "..(value and "enabled. Give each ring a key in Key Bindings > AddOns > EraUI." or "disabled.")..later)
            else
                EraUI:Status("Action Rings: "..label..(value and " on." or " off."))
            end
            return
        end
        -- Jump Counter (Modules/JumpCounter.lua): shows, hides or repaints at
        -- once; its switch opens or closes its rows.
        if key=="jumpCounter" or key=="jumpCounterAll" then
            if key=="jumpCounter" and parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.JumpCounter then EraUI.modules.JumpCounter:Refresh() end
            if key=="jumpCounter" then
                EraUI:Status("Jump Counter "..(value and "enabled. Unlock under it to move it." or "disabled."))
            else
                EraUI:Status("Jump Counter: "..label..(value and " on." or " off."))
            end
            return
        end
        -- Food & Drink (Modules/FoodDrink.lua): its switch opens or closes its
        -- rows and starts or stops it at once.
        if key=="foodDrink" or key=="foodDrinkAnim" or key=="foodDrinkPotions" then
            if key=="foodDrink" and parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.FoodDrink then EraUI.modules.FoodDrink:Refresh() end
            if key=="foodDrink" then
                EraUI:Status("Food & Drink "..(value and "enabled. Set its key in Key Bindings > AddOns > EraUI, or make an action bar button below." or "disabled."))
            else
                EraUI:Status("Food & Drink: "..label..(value and " on." or " off."))
            end
            return
        end
        -- Healer Alerts and Loot Reminder: each switch opens or closes its
        -- rows and starts or stops it at once.
        if key=="healerAlerts" or key=="healerAlertsChat" or key=="healerAlertsSound" then
            if key=="healerAlerts" and parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.HealerAlerts then EraUI.modules.HealerAlerts:Refresh() end
            EraUI:Status(key=="healerAlerts" and ("Healer Alerts "..(value and "enabled." or "disabled.")) or ("Healer Alerts: "..label..(value and " on." or " off.")))
            return
        end
        if key=="zoneQuests" or key=="zoneQuestsKeepCompleted" then
            if key=="zoneQuests" and parent.RefreshFolds then parent:RefreshFolds() end
            local m = EraUI.modules.ZoneQuests
            if m then m:Refresh() end
            EraUI:Status(label..(value and " on." or " off."))
            return
        end
        if key=="libraryBooks" or key=="compassStrip" then
            if parent.RefreshFolds then parent:RefreshFolds() end
            local m = EraUI.modules[key=="libraryBooks" and "LibraryBooks" or "CompassStrip"]
            if m then m:Refresh() end
            EraUI:Status((key=="libraryBooks" and "Library Books " or "Compass Strip ")..(value and (key=="libraryBooks" and "enabled. Click Open under it for the list." or "enabled. Unlock under it to move it.") or "disabled."))
            return
        end
        -- Farm Mode (Modules/FarmMode.lua): its switch opens or closes its
        -- rows (off, Farm Mode stops); its tick sorts the route again.
        if key=="farmMode" or key=="farmModeGatherOnly" then
            if key=="farmMode" and parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.FarmMode then EraUI.modules.FarmMode:Refresh() end
            if key=="farmMode" then
                EraUI:Status("Farm Mode "..(value and "enabled. Type /era farm, or click Start under it." or "disabled."))
            else
                EraUI:Status("Farm Mode: "..label..(value and " on." or " off."))
            end
            return
        end
        if key=="lootReminder" or key=="lootReminderSound" then
            if key=="lootReminder" and parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.LootReminder then EraUI.modules.LootReminder:Refresh() end
            EraUI:Status(key=="lootReminder" and ("Loot Reminder "..(value and "enabled." or "disabled.")) or ("Loot Reminder: "..label..(value and " on." or " off.")))
            return
        end
        -- Gold Tracker (Modules/GoldTracker.lua): its switch opens or closes
        -- its rows and starts or stops it at once.
        if key=="goldTracker" or key=="goldTrackerCompact" or key=="goldTrackerSummary" then
            if key=="goldTracker" and parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.GoldTracker then EraUI.modules.GoldTracker:Refresh() end
            if key=="goldTracker" then
                EraUI:Status("Gold Tracker "..(value and "enabled. Click Open under it to show the window." or "disabled."))
            else
                EraUI:Status("Gold Tracker: "..label..(value and " on." or " off."))
            end
            return
        end
        -- Flyouts (Modules/ActionFlyouts.lua): the switch opens or closes its
        -- Opens choice and starts or stops the flyouts at once (in a fight,
        -- when it ends).
        if key=="actionFlyouts" then
            if parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.ActionFlyouts then EraUI.modules.ActionFlyouts:Refresh() end
            local later=InCombatLockdown() and " It changes when this fight ends." or ""
            EraUI:Status("Flyouts "..(value and "enabled. Hover an action button and click + to add one." or "disabled.")..later)
            return
        end
        -- Thank for Buffs: listens, or stops, at once (Modules/ThankBuffs.lua),
        -- its whisper and skip ticks showing while it's on. A skip tick is
        -- read at each whisper; Skip Your Guild on asks for the guild's
        -- member list, so a guildmate passing by is found by name.
        if key:find("^thankBuffs") then
            if key=="thankBuffs" then
                if parent.RefreshFolds then parent:RefreshFolds() end
                if EraUI.modules.ThankBuffs then EraUI.modules.ThankBuffs:Refresh() end
                EraUI:Status("Thank for Buffs "..(value and "enabled. A player who buffs you gets one whisper of thanks." or "disabled."))
            else
                if key=="thankBuffsSkipGuild" and value and EraUI.modules.ThankBuffs and EraUI.modules.ThankBuffs.AskRoster then
                    EraUI.modules.ThankBuffs:AskRoster()
                end
                EraUI:Status("Thank for Buffs: "..label..(value and " on." or " off."))
            end
            return
        end
        -- Name in Chat: listens, or stops, at once (Modules/NameInChat.lua),
        -- its name box and chat ticks showing while it's on. A tick is read
        -- at each line you send.
        if key:find("^nameInChat") then
            if key=="nameInChat" then
                if parent.RefreshFolds then parent:RefreshFolds() end
                if EraUI.modules.NameInChat then EraUI.modules.NameInChat:Refresh() end
                local named=type(EraUI:GetSavedSetting("nameInChatName"))=="string" and EraUI:GetSavedSetting("nameInChatName"):find("%S")
                EraUI:Status("Name in Chat "..(value and (named and "enabled. Your name goes before your party, raid and guild messages."
                    or "enabled. Type your name in the box under it.") or "disabled."))
            else
                EraUI:Status("Name in Chat: "..label..(value and " on." or " off."))
            end
            return
        end
        -- Mini-game Sounds: the games read it each time they play a sound.
        if key=="miniGameSounds" then
            EraUI:Status("Mini-game Sounds "..(value and "on." or "off."))
            return
        end
        -- Upgrade Spell Ranks: a fresh starting point at once, so only ranks
        -- learned from now on move up (Modules/SpellRanks.lua).
        if key=="upgradeSpellRanks" then
            if EraUI.modules.SpellRanks then EraUI.modules.SpellRanks:Refresh() end
            EraUI:Status("Upgrade Spell Ranks "..(value and "enabled. The next rank you learn takes the old one's place on your bars." or "disabled."))
            return
        end
        -- Honor & Marks shows or hides its strip at once (Modules/PvPMarks.lua).
        if key=="pvpMarks" then
            if EraUI.modules.PvPMarks then EraUI.modules.PvPMarks:Refresh() end
            EraUI:Status("Honor & Marks "..(value and "enabled. Drag the strip to move it." or "disabled."))
            return
        end
        -- Healer Mana and its ticks change the panel at once
        -- (Modules/HealerMana.lua); its switch opens or closes its rows.
        if key:find("^healerMana") then
            if key=="healerMana" and parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.HealerMana then EraUI.modules.HealerMana:Refresh() end
            if key=="healerMana" then
                EraUI:Status("Healer Mana "..(value and "enabled. It shows in a party or raid; Unlock under it to move it." or "disabled."))
            else
                EraUI:Status("Healer Mana: "..label..(value and " on." or " off."))
            end
            return
        end
        -- Dispel Squares and its ticks change the squares (Modules/DispelSquares.lua),
        -- at once or as the fight ends; its switch opens or closes its rows.
        if key:find("^dispelSquares") then
            if key=="dispelSquares" and parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.DispelSquares then EraUI.modules.DispelSquares:Refresh() end
            if key=="dispelSquares" then
                EraUI:Status("Dispel Squares "..(value and "enabled. Click a lit square to cleanse that person; Unlock under it to move them." or "disabled."))
            else
                EraUI:Status("Dispel Squares: "..label..(value and " on." or " off."))
            end
            return
        end
        -- The Trinket Bar and its ticks change the bar at once
        -- (Modules/TrinketBar.lua), in a fight as well; its switch opens or
        -- closes its rows.
        if key:find("^trinketBar") then
            if key=="trinketBar" and parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.TrinketBar then EraUI.modules.TrinketBar:Refresh() end
            if key=="trinketBar" then
                EraUI:Status("Trinket Bar "..(value and "enabled. Move Bar under it puts it where you want." or "disabled."))
            else
                EraUI:Status("Trinket Bar: "..label..(value and " on." or " off."))
            end
            return
        end
        -- The Stat Tracker and its ticks change the panel at once
        -- (Modules/StatTracker.lua); its switch opens or closes its rows.
        -- Only the switch says so in chat.
        if key:find("^statTracker") then
            if key=="statTracker" and parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.StatTracker then EraUI.modules.StatTracker:Refresh() end
            if key=="statTracker" then
                EraUI:Status("Stat Tracker "..(value and "enabled. Drag it to move it; tick the stats you want below." or "disabled."))
            end
            return
        end
        if key=="darkAuraBorders" or key=="darkAuraShadows" or key=="darkDebuffLines" then
            if EraUI.modules.AuraStyle then EraUI.modules.AuraStyle:RefreshBorders() end
            local name=key=="darkAuraShadows" and "Aura Shadows " or key=="darkDebuffLines" and "Thin Debuff Colours "
                or "Dark Aura Borders "
            EraUI:Status(name..(value and "enabled." or "disabled.")
                ..(value and not EraUI:GetSetting("darkMode") and " They show once Dark Mode is applied." or ""))
            return
        end
        if key=="tooltipClassColours" then
            if EraUI.modules.AuraStyle then EraUI.modules.AuraStyle:RefreshClassTooltips() end
            EraUI:Status("Class-coloured Tooltips "..(value and "enabled. Hover a player to see it." or "disabled."))
            return
        end
        if key=="bagItemLevels" then
            -- Arrow Colour by Armour opens or folds away under it.
            if parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.BagItemLevels then EraUI.modules.BagItemLevels:Refresh() end
            EraUI:Status("Bag Item Levels "..(value and "enabled. Open your bags to see it." or "disabled."))
            return
        end
        if key=="bagArrowArmourColour" then
            if EraUI.modules.BagItemLevels then EraUI.modules.BagItemLevels:Refresh() end
            EraUI:Status("Bag Item Levels: Arrow Colour by Armour "..(value and "on." or "off."))
            return
        end
        if key=="bagRequiredLevel" or key=="bagUnusableTint" or key=="bagKnownMark" then
            if EraUI.modules.BagItemLevels then EraUI.modules.BagItemLevels:Refresh() end
            local names={bagRequiredLevel="Required Levels",bagUnusableTint="Unusable Items Tint",bagKnownMark="Already Known"}
            EraUI:Status("Bag Item Levels: "..names[key].." "..(value and "on." or "off."))
            return
        end
        if key=="bagDisenchantMark" or key=="bagAppearanceMark" then
            if EraUI.modules.BagItemLevels then EraUI.modules.BagItemLevels:Refresh() end
            EraUI:Status("Bag Item Levels: "..(key=="bagAppearanceMark" and "Appearance Icons " or "Disenchant Icons ")..(value and "on." or "off."))
            return
        end
        if key=="lootLog" then
            if EraUI.modules.LootExtras then
                EraUI.modules.LootExtras:Refresh()
                if value then EraUI.modules.LootExtras.Place() end
            end
            EraUI:Status("Loot Log "..(value and "enabled." or "disabled."))
            return
        end
        if key=="bulkRestock" then
            EraUI:Status("Restock Saved Items "..(value and "enabled." or "disabled."))
            return
        end
        if key=="wideVendor" or key=="bulkBuy" then
            if FOLD_PARENTS[key] and parent.RefreshFolds then parent:RefreshFolds() end
            if EraUI.modules.MerchantExtras then EraUI.modules.MerchantExtras:Refresh() end
            EraUI:Status((key=="wideVendor" and "Wide Vendor Window " or "Bulk Buy ")..(value and "enabled." or "disabled."))
            return
        end
        if key=="bagBigCounts" then
            if EraUI.modules.BagItemLevels then EraUI.modules.BagItemLevels:Refresh() end
            EraUI:Status("Bag Item Levels: Big Bag Numbers "..(value and "on." or "off."))
            return
        end
        if key=="characterItemLevels" then
            if EraUI.modules.CharacterItemLevels then EraUI.modules.CharacterItemLevels:Refresh() end
            EraUI:Status("Character Item Levels "..(value and "enabled. Open your character window to see it." or "disabled."))
            return
        end
        -- Its folded options open or close under it at once.
        if FOLD_PARENTS[key] and parent.RefreshFolds then parent:RefreshFolds() end
        if key=="cursorRing" or key=="cursorRingClassColour" then
            if EraUI.modules.CursorRing then EraUI.modules.CursorRing:Refresh()end
            if EraUI.modules.CursorEffects then EraUI.modules.CursorEffects:Refresh()end
            return
        end
        if key=="cursorCastRing" or key=="cursorCastClassColour" or key=="cursorTrail" or key=="cursorTrailClassColour" then
            if EraUI.modules.CursorEffects then EraUI.modules.CursorEffects:Refresh()end
            return
        end
        -- Update Notice, on Chat & Names.
        if key=="updateCheck" then
            EraUI:Status("Update Notice "..(value and "on." or "off."))
            if EraUI.modules.UpdateCheck and EraUI.modules.UpdateCheck.Refresh then EraUI.modules.UpdateCheck:Refresh() end
            return
        end
        if key=="portraitDebuffs" then
            if EraUI.modules.PortraitDebuffs then EraUI.modules.PortraitDebuffs:Refresh() end
            return
        end
        if key=="advancedCastBar" or key=="advancedCastClassFill" or key=="advancedCastLatency" or key=="advancedCastTicks" or key=="advancedCastBatch" then
            -- Channel Tick Marks and Latency Zone go off with the bar and come
            -- back on with it (their default), so the bar starts with the
            -- ticks and the latency its help promises.
            if key=="advancedCastBar" then
                for _,dependent in ipairs({"advancedCastTicks","advancedCastLatency"}) do
                    EraUI:SetSetting(dependent,value);parent.checks[dependent]:SetChecked(value)
                end
            end
            if parent.RefreshCastDependencies then parent:RefreshCastDependencies()end
            if EraUI.modules.AdvancedCastBar then EraUI.modules.AdvancedCastBar:Refresh()end
            return
        end
        if key=="castBarClassBorder" then
            if EraUI.modules.AdvancedCastBar then EraUI.modules.AdvancedCastBar:Refresh()end
            if EraUI.modules.ClassAccents then EraUI.modules.ClassAccents:Refresh() end
            return
        end
        if key=="classColourHealth" or key=="classColourHealthReaction" then
            if EraUI.SyncClassicQoL then EraUI:SyncClassicQoL() end
            return
        end
        if key=="plainNameStrip" or key=="darkNameStrip" then
            if EraUI.modules.ClassAccents then EraUI.modules.ClassAccents:RefreshFrames() end
            return
        end
        if key=="hunterFeed" or key=="mageSupplies" or key=="mageAutoTrade" or key=="roguePoisons" or key=="classReminders" then
            local tools=EraUI.modules.ClassTools
            if tools then tools:Refresh() end
            -- Every class has class reminders, whichever class tool it runs
            -- (a rogue's is Poison Supplies), so they and their clicks follow at once.
            local reminders=EraUI.modules.ClassReminders
            if key=="classReminders" and reminders and not(tools and tools:ActiveModule()==reminders) then reminders:Refresh() end
            return
        end
        if key=="mapQuestObjectives" or key=="rewardUpgradeHighlight" then
            local tools=EraUI.modules.QuestTools
            if tools then if key=="mapQuestObjectives" then tools:ApplyMap() else tools:RefreshRewards() end end
            return
        end
        if key=="rageBar" or key=="manaBar" or key=="druidResourceBar" then
            if EraUI.modules.ResourceBar then EraUI.modules.ResourceBar:Refresh() end
            return
        end
        if key=="rangedSwingTimer" then
            if EraUI.modules.RangedSwingTimer then EraUI.modules.RangedSwingTimer:Refresh() end
            return
        end
        if key=="swingTimer" then
            if EraUI.modules.SwingTimer then EraUI.modules.SwingTimer:Refresh() end
            return
        end
        if key=="energyBar" then
            if EraUI.modules.EnergyBar then EraUI.modules.EnergyBar:Refresh() end
            return
        end
        local applied = false
        if EraUI.convenienceSettings and EraUI.convenienceSettings[key] then
            if EraUI.modules.Convenience then EraUI.modules.Convenience:Refresh() end
            EraUI:Status(label .. (value and " enabled." or " disabled.") .. (InCombatLockdown() and " Applies after combat." or ""))
            return
        end
        if key == "durabilityWarning" and EraUI.modules.ExtraQoL then EraUI.modules.ExtraQoL:CheckDurability() end
        -- Ammo Restock: its panel shows or hides at once at an open vendor.
        if key == "ammoRestock" or key == "ammoRestockAuto" then
            if EraUI.modules.AmmoRestock then EraUI.modules.AmmoRestock:Refresh() end
            EraUI:Status(label .. (value and " enabled." or " disabled.")); return
        end
        if key == "chatArrowKeys" then
            if EraUI.modules.ExtraQoL then EraUI.modules.ExtraQoL:ApplyChatArrows() end
            EraUI:Status(label .. (value and " enabled." or " disabled.")); return
        end
        if key == "webLinks" then
            if EraUI.modules.ExtraQoL then EraUI.modules.ExtraQoL:ApplyWebLinks() end
            EraUI:Status(label .. (value and " enabled." or " disabled.")); return
        end
        if key == "fastAutoLoot" or key == "discardCheapestJunk" or key == "autoGossip" or key == "durabilityWarning" or key == "tooltipIDs" or key == "junkValueSummary" or key == "showWelcomeOnLogin" or key == "linkToggle" then
            EraUI:Status(label .. (value and " enabled." or " disabled.")); return
        end
        if key == "coordinates" and EraUI.modules.MinimapTools then
            EraUI.modules.MinimapTools:UpdateCoordinates()
            applied = true
        elseif key == "showAllSpellRanks" then
            if InCombatLockdown() then
                EraUI:SetSetting(key,previous);self:SetChecked(previous)
                EraUI:Print("Finish combat before changing spell ranks.");return
            end
            SetCVar("ShowAllSpellRanks",value and "1" or "0")
            if EraUI.SyncClassicQoL then EraUI:SyncClassicQoL() end
            applied = true
        elseif EraUI.cvarSettings and EraUI.cvarSettings[key] then
            -- The game's own portrait switch: set it, read it back, then
            -- redraw the portraits at once. If the game keeps the switch for
            -- its Options window, or kept its old value, the row follows the
            -- game and says where to change it (two lines, so a test in game
            -- tells which happened).
            local cvar = EraUI.cvarSettings[key]
            if InCombatLockdown() then
                EraUI:SetSetting(key,previous);self:SetChecked(previous)
                EraUI:Print("Finish combat before changing portraits.");return
            end
            if GameOnlySwitch(cvar) then
                EraUI:SetSetting(key,previous);self:SetChecked(previous)
                EraUI:Print("Only Options > Interface can change this portrait setting.");return
            end
            local wrote = pcall(SetCVar,cvar,value and "1" or "0")
            local now = GameSwitch(cvar)
            if not wrote or now == nil then
                EraUI:SetSetting(key,previous);self:SetChecked(previous)
                EraUI:Print("This game version doesn't have that portrait setting.");return
            end
            if now ~= value then
                EraUI:SetSetting(key,now);self:SetChecked(now)
                EraUI:Print("The game kept its own portrait setting. Change it in Options > Interface.");return
            end
            RedrawPortraits()
            applied = true
        elseif key == "cleanMinimap" and EraUI.modules.MinimapTools then
            EraUI.modules.MinimapTools:Discover()
            EraUI.modules.MinimapTools:Refresh()
            applied = true
        elseif key == "hideStatusMessages" then
            applied = true
        elseif key == "classColors" then
            local qol = EraUI.modules.QoL
            if not qol or not qol:ApplyChatClassColors() then
                EraUI:SetSetting(key, previous)
                self:SetChecked(previous and true or false)
                EraUI:Print("Could not change class colours in chat on this client.")
                return
            end
            EraUI:Status(label .. " " .. (self:GetChecked() and "enabled" or "disabled") .. ". Applies to new chat messages.")
            return
        elseif key == "bagSpace" and EraUI.modules.QoL then
            EraUI.modules.QoL:UpdateBagSpace()
            applied = true
        elseif key == "questLevels" and EraUI.modules.QoL then
            EraUI.modules.QoL:RefreshQuestLevels()
            applied = true
        elseif key == "hideSecondaryNames" and EraUI.modules.SecondaryNames then
            EraUI.modules.SecondaryNames:Apply()
            applied = true
        elseif key == "hideSecondaryNamesTooltips" then
            EraUI:Status(self:GetChecked() and "Surnames hidden on tooltips too, from your next hover." or "Surnames shown on tooltips again.")
            return
        elseif key == "hideEmptyActionSlots" and EraUI.modules.ActionBars then
            EraUI.modules.ActionBars:RefreshEmptySlots()
            applied = true
        elseif key == "gryphons" and EraUI.modules.ActionBars then
            EraUI.modules.ActionBars:ApplyGryphons(_G.MainActionBar or _G.MainMenuBar)
            EraUI:Status(self:GetChecked() and "Gryphons shown." or "Gryphons hidden.")
            return
        elseif key == "comboPointRed" then
            applied = true
            if EraUI.Classic and EraUI.Classic.RefreshComboPointColor then EraUI.Classic.RefreshComboPointColor() end
        elseif key == "movableMap" then
            applied = true
            if EraUI.modules.MovableMap then EraUI.modules.MovableMap:Apply() end
        elseif key == "revealMap" then
            applied = true -- MapReveal responds to SetSetting immediately.
        elseif key == "autoSellJunk" or key == "autoRepair" then
            EraUI:Status(label .. " applies on your next merchant visit."); return
        elseif key == "vendorPrice" then
            EraUI:Status(label .. " " .. (self:GetChecked() and "enabled" or "disabled") .. ". Applies on your next item hover.")
            return
        end
        if applied then
            EraUI:Status(label .. " " .. (self:GetChecked() and "enabled" or "disabled") .. ".")
            return
        end
        local changed = (self:GetChecked() and true or false) ~= parent.loadedSettings[key]
        EraUI:Status(label .. " " .. (self:GetChecked() and "enabled" or "disabled")
            .. (changed and ". Click Reload UI to apply." or ". Restored the loaded setting."))
    end)
    return check
end

-- The rules the navigation, footer and tests read (Core/SettingsNav.lua).
EraUI.SettingsRules = {
    DEPENDS = DEPENDS, DEPEND_NAMES = DEPEND_NAMES, DEPEND_ROWS = DEPEND_ROWS, Parents = Parents,
    MissingParent = MissingParent, NEEDS_CHOICE = NEEDS_CHOICE, HANDED_OVER = HANDED_OVER, HANDED_OVER_HELP = HANDED_OVER_HELP,
    MAP_HANDED_OVER_HELP = MAP_HANDED_OVER_HELP, HandedOver = HandedOver, FOLDS = FOLDS, Folded = Folded, SHOWN_WITH = SHOWN_WITH,
    SHOWN_WITHOUT = SHOWN_WITHOUT, BELONGS = BELONGS,
    FOLD_CHOICES = FOLD_CHOICES, GROUPS = GROUPS, GroupParent = GroupParent, OLD_NAMES = OLD_NAMES, Normalise = Normalise,
    ComingSoon = ComingSoon, settingHelp = settingHelp, HELP_KEY = HELP_KEY, WaitingFor = WaitingFor,
    Describe = Describe, DefaultText = DefaultText, HINTS_VERSION = HINTS_VERSION,
}

-- Rows ----------------------------------------------------------------------

local function UpdatePresetLabel(frame)
    local P = EraUI.Presets
    local row = frame.checks.presets
    if row and P then row.text:SetText("Preset: " .. P.NAMES[P:Current()]) end
end

-- Appearance: the Classic / Dark Mode choice, Presets, the Darkness slider
-- and the Dark Mode and class colour options.
-- A RougeUI Inspired choice, slider or colour saved: the unit frames dressed
-- again (Look/UnitRing.lua) or the tweaks refreshed (Modules/RougeTweaks.lua).
-- Ticks go through MakeCheck's own handler instead.
-- Darkness and Plate Darkness per Frame choice (Squirt, 30 Dec 2026): Thick,
-- Asuri and Classic each keep their own, and picking one brings its values
-- back. Kept beside the settings as rougeFramesDarkness_thick and so on; the
-- sliders show the ones in use (rougeDarkRows).
local rougeDarkRows = {}
local PER_FRAME = { "rougeFramesDarkness", "rougeFramesPlateDark" }
local function RougeStyle(value)
    return (value == "asuri" or value == "classic") and value or "thick"
end
local function SwapDarkness(key, before)
    if type(EraUIDB) ~= "table" then return end
    if rougeDarkRows[key] then
        EraUIDB[key .. "_" .. RougeStyle(EraUI:GetSavedSetting("rougeFramesBars"))] = EraUI:GetSavedSetting(key)
    elseif key == "rougeFramesBars" then
        local old, new = RougeStyle(before), RougeStyle(EraUI:GetSavedSetting("rougeFramesBars"))
        if old == new then return end
        for _, setting in ipairs(PER_FRAME) do
            EraUIDB[setting .. "_" .. old] = EraUI:GetSavedSetting(setting)
            local kept = tonumber(EraUIDB[setting .. "_" .. new])
            if kept then
                EraUI:SetSetting(setting, kept)
                local row = rougeDarkRows[setting]
                if type(row) == "table" and row.SetChecked then row:SetChecked() end
            end
        end
    end
end

local function ApplyRouge(key, before)
    SwapDarkness(key, before)
    if key:match("^rougeFrames") or key == "rougeExtras" then
        local look = EraUI.Look
        if look and look.Queue then look.Queue() end
    else
        local tweaks = EraUI.modules.RougeTweaks
        if tweaks and tweaks.Refresh then tweaks:Refresh() end
    end
end

local function BuildLookRows(frame)
    local choice
    choice = Rows.Choice(frame, "appearanceChoice", "Look", {"Classic", "Dark Mode"}, function(index)
        -- Appearance only changes the theme; it never overwrites feature or QoL choices.
        EraUI:SetSetting("darkMode", index == 2)
        choice:SetChecked()
        UpdateReloadHint(frame)
    end)
    choice.searchText = "appearance style look theme classic dark mode artwork"
    choice.summary = "Classic or Dark Mode."
    choice.SetChecked = function() Rows.SelectChoice(choice, EraUI:GetSavedSetting("darkMode") and 2 or 1) end
    choice:HookScript("OnShow", function() choice:SetChecked() end)
    frame.appearanceChoices = choice.buttons
    local presets = Rows.ButtonRow(frame, "presets", "Preset", "Choose a preset", function()
        if EraUI.Presets then EraUI.Presets:Show() end
    end)
    presets.searchText = "presets preset quality of life classic look choose"
    presets.summary = "Choose a ready-made set of options."
    presets.SetChecked = function() UpdatePresetLabel(frame) end
    frame.presetButton, frame.presetLabel = presets.button, presets.text
    -- Frame Style, under the choice: Flat Bars, Thick Frames with its two
    -- ticks and its Edge choice (greyed while Unit Frames, on Frames &
    -- Nameplates, is off), Thick Aura Borders, Rounded Cast Bars (greyed
    -- while Cast Bars, on Casting, is off) and the Raid-style Party Outline
    -- (its own switch: the game's party frames, not EraUI's).
    local flat = MakeCheck(frame, "Flat Bars", "flatBars", nil, "Plain, even fill on unit-frame and cast bars. Works with Classic or Dark Mode.", false)
    flat.searchText = flat.searchText .. " flat bar texture solid plain fill frame style"
    local thickFrames = MakeCheck(frame, "Thick Frames", "thickFrames", nil, "Thick dark frames with round corners on player, pet, target, focus and target of target.", false)
    thickFrames.searchText = thickFrames.searchText .. " thick frame frames unit player pet target focus border edge plate soft round rounded corners taller bars elite frame style"
    local rings = MakeCheck(frame, "Portrait Rings", "thickFrameRings", nil, "Dark ring round each portrait.", false)
    rings.searchText = rings.searchText .. " portrait ring rings round circle thick frames frame style"
    -- Edge (the thick frames' edges): Dark or Class colour, applied at once,
    -- in a fight too (only EraUI's own textures change:
    -- Classic/ThickFrames.lua). Named short: indented, its two buttons leave
    -- room for one short word.
    local edge
    edge = Rows.Choice(frame, "thickFrameEdge", "Edge", {"Dark", "Class colour"}, function(index)
        if edge.dependencyDisabled then edge:SetChecked(); return end
        local class = index == 2
        EraUI:SetSetting("thickFrameEdge", class and "class" or "dark")
        edge:SetChecked()
        local classic = EraUI.Classic or {}
        if classic.RefreshThickFrameLines then classic.RefreshThickFrameLines() end
        EraUI:Status("Thick Frames: " .. (class and "a fine line in class colours round the frames and portrait rings." or "dark frame edges and portrait rings."))
    end)
    edge.searchText = "frame edge edges line outline border class colour colours coloured dark ring rings thick frames frame style"
    edge.summary = "Dark edges, or a fine line in class colours."
    edge.SetChecked = function() Rows.SelectChoice(edge, EraUI:GetSavedSetting("thickFrameEdge") == "class" and 2 or 1) end
    edge:HookScript("OnShow", function() edge:SetChecked() end)
    local party = MakeCheck(frame, "Classic Party Frames", "thickFrameParty", nil, "The same frames on EraUI's Classic-style party frames.", false)
    party.searchText = party.searchText .. " party group classic party frames thick frames frame style"
    local thick = MakeCheck(frame, "Thick Aura Borders", "thickAuraBorders", nil, "Thick dark borders round your own buffs and debuffs. Works with Classic or Dark Mode.", false)
    thick.searchText = thick.searchText .. " thick border outline edge frame aura buff debuff icon frame style"
    local thickSize = Rows.Slider(frame, "thickDebuffSize", "Debuff Thickness", {low = 1, high = 6, step = 1,
        read = function() return tonumber(EraUI:GetSavedSetting("thickDebuffSize")) or 2 end,
        save = function(value)
            EraUI:SetSetting("thickDebuffSize", value)
            if EraUI.modules.AuraStyle then EraUI.modules.AuraStyle:RefreshBorders() end
        end})
    thickSize.searchText = "thick aura borders border debuff debuffs thickness size width colour color"
    thickSize.summary = "How thick your debuffs' colour is."
    local oldDebuffs = MakeCheck(frame, "Classic Debuff Borders", "oldDebuffBorders", nil, "Your debuffs in the old 1.x border, a little thicker.", false)
    oldDebuffs.searchText = oldDebuffs.searchText .. " old 1.x vanilla debuff border type red aura icon frame style"
    -- RougeUI Inspired, a sub-tab of its own: the switch, its choices, its ticks.
    local rouge = MakeCheck(frame, "RougeUI Inspired Frames", "rougeFrames", nil, "RougeUI's dark frames for you, your target and focus.", false)
    rouge.searchText = rouge.searchText .. " rouge rougeui inspired unit frames portrait round ring badge minimal minimalist player target focus"
    local function Pick(key, label, names, values, summary)
        local row
        row = Rows.Choice(frame, key, label, names, function(index)
            local before = EraUI:GetSavedSetting(key)
            EraUI:SetSetting(key, values[index])
            row:SetChecked()
            ApplyRouge(key, before)
        end)
        row.searchText = "rougeui inspired unit frames " .. string.lower(label) .. " " .. string.lower(table.concat(names, " "))
        row.summary = summary
        row.SetChecked = function()
            local now = EraUI:GetSavedSetting(key)
            local at = 1
            for i, value in ipairs(values) do if value == now then at = i end end
            Rows.SelectChoice(row, at)
        end
        row:HookScript("OnShow", function() row:SetChecked() end)
        return row
    end
    Pick("rougeFramesBars", "Frame", {"Thick", "Asuri", "Classic"}, {"thick", "asuri", "classic"}, "Thick edges, Asuri's metal ring, or the classic frame.")
    Pick("rougeFramesName", "Name", {"Above the bars", "On a plate"}, {"above", "plate"}, "Where the name sits.")
    local healthColour = Pick("rougeFramesHealth", "Health Colour", {"Class", "Reaction", "Green"}, {"class", "reaction", "green"}, "Class, reaction or green health.")
    healthColour.searchText = healthColour.searchText .. " class coloured health bar"
    Pick("rougeFramesNumbers", "Numbers", {"Short", "Full", "Game's own"}, {"short", "full", "game"}, "19.8K, 19800, or the game's Status Text.")
    -- Kept as text, as the three words it offered up to 1.12.0 were (Look/UnitRing.lua reads both).
    local textSize = Rows.Slider(frame, "rougeFramesText", "Text Size", {low = 8, high = 16, step = 1,
        read = function()
            local saved = EraUI:GetSavedSetting("rougeFramesText")
            local size = ({small = 11, medium = 13, large = 15})[saved] or tonumber(saved)
            if not size or size ~= size then return 13 end
            return math.max(8, math.min(16, size))
        end,
        save = function(value)
            EraUI:SetSetting("rougeFramesText", string.format("%d", math.floor(value + .5)))
            ApplyRouge("rougeFramesText")
        end})
    textSize.searchText = "rougeui inspired unit frames text size name level font small medium large"
    textSize.summary = "How big the name and level are."
    MakeCheck(frame, "Level", "rougeFramesRing", nil, "Your level and your target's.", false)
    MakeCheck(frame, "Faction Shield", "rougeFramesShield", nil, "The faction shield beside the portrait while flagged.", false)
    MakeCheck(frame, "Elite Targets", "rougeFramesElite", nil, "Dragon frames or chains for elite, rare and boss targets.", false)
    local rounded = MakeCheck(frame, "Rounded Cast Bars", "roundedCastBars", nil, "Thick soft-cornered cast bars with the spell icon in its own tile. Needs Cast Bars.", false)
    rounded.searchText = rounded.searchText .. " rounded round soft corners cast bar castbar spell icon tile name time thick frame style"
    local outline = MakeCheck(frame, "Raid-style Party Outline", "partyOutline", nil, "Flat bars and one thick outline round raid-style party frames.", false)
    outline.searchText = outline.searchText .. " raid style party group outline border thick dark flat bar fill compact edit mode display border frame style"
    -- Darkness: dragging re-tints the Dark Mode artwork at once
    -- (Core/Appearance.lua). Its value shows once, in "Darkness: 58"; the
    -- grey swatch that sat after the slider read as an empty box, so it went.
    local ns = EraUI.Classic or {}
    local low, high, default = ns.DARKNESS_MIN or 40, ns.DARKNESS_MAX or 90, ns.DARKNESS_DEFAULT or 58
    local darkness = Rows.Slider(frame, "darkModeDarkness", "Darkness", {low = low, high = high, step = 1, wide = true,
        read = function() return tonumber(EraUI:GetSavedSetting("darkModeDarkness")) or default end,
        save = function(value)
            EraUI:SetSetting("darkModeDarkness", value)
            if ns.RefreshDarkness then ns.RefreshDarkness() end
        end})
    darkness.searchText = "appearance dark mode darkness darker black grey gray brightness slider"
    darkness.summary = "How dark Dark Mode is."
    MakeCheck(frame, "Darken class colours too", "darkenClassColours", nil, "Class-coloured unit borders darken with the Darkness slider too.", false)
    MakeCheck(frame, "Dark Aura Borders", "darkAuraBorders", nil, "Thin dark borders around your buff and debuff icons. Dark Mode only.", false)
    MakeCheck(frame, "Aura Shadows", "darkAuraShadows", nil, "A soft shadow behind your buff and debuff icons. Needs Dark Aura Borders.", false)
    MakeCheck(frame, "Thin Debuff Colours", "darkDebuffLines", nil, "Debuffs: dark border with a thin line in their colour.", false)
    MakeCheck(frame, "Dark Menu Bar", "darkMenuBar", nil, "Dark frames behind the menu bar buttons. Dark Mode only.", false)
    local bagButtons = MakeCheck(frame, "Dark Bag Buttons", "darkBagButtons", nil, "Grey, darker bag icons and a dark line on open bags.", false)
    bagButtons.searchText = bagButtons.searchText .. " bag bar backpack button icon colour grey darker open highlight"
    -- Bag Addon Windows, indented under it (DEPENDS).
    local bagAddons = MakeCheck(frame, "Bag Addon Windows", "darkBagAddonSlots", nil, "Bag icons on bag addon windows in the same grey.", false)
    bagAddons.searchText = bagAddons.searchText .. " dark bag buttons addon addons window slot slots icon icons grey darker quiver ammo pouch herb satchel profession section"
    MakeCheck(frame, "Dark Windows", "darkWindows", nil, "Darker buttons, pop-ups, frames and book pages. Dark Mode only.", false)
    MakeCheck(frame, "Black Pages", "blackPages", nil, "Black spellbook and professions pages instead of brown-grey.", false)
    MakeCheck(frame, "Class-coloured Chat Names", "classColors", nil, "Colour new player names by class.", false)
    MakeCheck(frame, "Class-coloured Tooltips", "tooltipClassColours", nil, "Player tooltips: border, name and class in the player's class colour.", false)
    local friends = MakeCheck(frame, "Class-coloured Friends", "classColourFriends", nil, "Online friends' names in their class colour.", false)
    friends.searchText = friends.searchText .. " friend friends list social battle.net battlenet bnet character names online"
    -- Show Their Level, folded under it (FOLDS).
    local level = MakeCheck(frame, "Show Their Level", "classColourFriendsLevel", nil, "A Battle.net friend's level after their character's name.", false)
    level.searchText = level.searchText .. " class coloured friends level levels friend list social battle.net battlenet bnet character"
    MakeCheck(frame, "Class-coloured Unit Borders", "classColourBorders", nil, "Class-coloured unit frame borders. Needs Dark Mode and Unit Frames.", false)
    local health = MakeCheck(frame, "Class-coloured Health", "classColourHealth", nil, "Players' health bars in their class colour. Needs Unit Frames.", false)
    health.searchText = health.searchText .. " class coloured colored health bar bars hp unit frames"
    local reaction = MakeCheck(frame, "NPC Reaction Colours", "classColourHealthReaction", nil, "Mobs' health red, yellow or green.", false)
    reaction.searchText = reaction.searchText .. " npc mob hostile neutral friendly yellow red health bar class coloured colored"
    -- Class-coloured Names: on every frame look since 30 Dec 2026 (was under RougeUI's Frame Extras; same key, so a tick carries over).
    local names = MakeCheck(frame, "Class-coloured Names", "rougeFramesClassNames", nil, "Player names on your frame, target and focus in their class colour.", false)
    names.searchText = names.searchText .. " class colour coloured colored name names target focus player frame"
    MakeCheck(frame, "Class-coloured Cast Border", "castBarClassBorder", nil, "Class-coloured outlines on players' cast bars. NPCs keep theirs.", false)
    local strip = MakeCheck(frame, "Plain Target Name Strip", "plainNameStrip", nil, "The target's and focus's name strip keeps the game's colour, not a class colour.", false)
    strip.searchText = strip.searchText .. " class coloured colored name background bar reputation reaction"
    local dark = MakeCheck(frame, "Transparent Name Strip", "darkNameStrip", nil, "A transparent name strip for everyone.", false)
    dark.searchText = dark.searchText .. " class coloured colored name background bar reputation reaction transparent black target focus"
end

-- Clean Minimap's two styles, and the drawer's icons per row: folded under
-- Clean Minimap, Icons per Row only with Drawer chosen. Both apply at once
-- (Modules/MinimapTools.lua; a change made in a fight follows when it ends).
local function BuildDrawerRows(frame)
    local style
    style = Rows.Choice(frame, "cleanMinimapStyle", "Style", {"Hover", "Drawer"}, function(index)
        local drawer = index == 2
        EraUI:SetSetting("cleanMinimapStyle", drawer and "drawer" or "hover")
        style:SetChecked()
        if frame.RefreshFolds then frame:RefreshFolds() end
        local tools = EraUI.modules.MinimapTools
        if tools then tools:Discover(); tools:Refresh() end
        EraUI:Status("Clean Minimap: " .. (drawer and "addon buttons tucked into one drawer button on the minimap." or "addon buttons hide until you hover the minimap.")
            .. (InCombatLockdown() and " Applies after combat." or ""))
    end)
    style.searchText = "clean minimap style hover drawer minimap buttons addon buttons tidy tuck grid arrange"
    style.summary = "Hide until hover, or one drawer button."
    style.SetChecked = function() Rows.SelectChoice(style, EraUI:GetSavedSetting("cleanMinimapStyle") == "drawer" and 2 or 1) end
    style:HookScript("OnShow", function() style:SetChecked() end)
    local columns = Rows.Slider(frame, "minimapDrawerColumns", "Icons per Row", {low = 3, high = 8, step = 1,
        read = function() return tonumber(EraUI:GetSavedSetting("minimapDrawerColumns")) or 5 end,
        save = function(value)
            EraUI:SetSetting("minimapDrawerColumns", value)
            local tools = EraUI.modules.MinimapTools
            if tools and tools.LayoutDrawer then tools:LayoutDrawer() end
        end})
    columns.searchText = "clean minimap drawer icons per row columns grid minimap buttons tidy"
    columns.summary = "How many icons each row of the drawer holds."
end

-- Square Size: the whole square minimap, 75% to 150% in fives, on top of
-- Edit Mode's Minimap Size. Shown only while Square Minimap is ticked, right
-- under it at its indent; greyed with it while Minimap is off (a move puts
-- the slider back). Live as it moves (Look/MapSquare.lua); in a fight the
-- minimap changes when it ends, said once a drag.
local function BuildSquareSizeRow(frame)
    local size, waiting
    size = Rows.Slider(frame, "squareMinimapScale", "Square Size", {low = 75, high = 150, step = 5,
        format = function(value) return value .. "%" end,
        read = function()
            local value = tonumber(EraUI:GetSavedSetting("squareMinimapScale"))
            if not value or value ~= value or math.abs(value) == math.huge then return 100 end
            return value
        end,
        save = function(value)
            if size.dependencyDisabled then size:SetChecked(); return end
            EraUI:SetSetting("squareMinimapScale", value)
            local classic = EraUI.Classic or {}
            local done = true
            if classic.RefreshSquareMinimap then done = classic.RefreshSquareMinimap() ~= false end
            if not done and not waiting then EraUI:Status("Square Size: the minimap changes when combat ends.") end
            waiting = not done
        end})
    -- The next drag (or click) in a fight says it again.
    size.slider:HookScript("OnMouseUp", function() waiting = false end)
    size.searchText = "square minimap size scale bigger smaller big small map frame"
    size.summary = "How big the square minimap is."
end

-- The plain switches of the other tabs.
local function BuildToggleRows(frame)
    -- Action Bars.
    MakeCheck(frame, "Action Bars", "actionBars", nil, "Stone dock and Classic action buttons.", false)
    MakeCheck(frame, "Show Gryphons", "gryphons", nil, "Show action-bar end decorations.", false)
    MakeCheck(frame, "Hide Empty Action Slots", "hideEmptyActionSlots", nil, "Reveal empty slots when arranging spells.", false)
    MakeCheck(frame, "Hide Keybind Text", "hideKeybindText", nil, "Hide action-button key labels; bindings still work. Combat changes wait.", false)
    MakeCheck(frame, "Hide Macro Names", "hideMacroText", nil, "Hide action-button macro names. Combat changes wait.", false)
    local ranks = MakeCheck(frame, "Upgrade Spell Ranks", "upgradeSpellRanks", nil, "A new rank takes the old one's place on your bars. Waits out fights.", false)
    ranks.searchText = ranks.searchText .. " rank ranks spell spells upgrade highest learn learned train trainer downrank replace action bar button"
    -- Frames & Nameplates.
    MakeCheck(frame, "Unit Frames", "unitFrames", nil, "Player, target and focus styling.", false)
    MakeCheck(frame, "Match Focus Size", "matchFocusSize", nil, "Use target size for focus. Reload to apply; off uses your native layout.", false)
    MakeCheck(frame, "Hide Aggro Highlight", "disableAggroHighlight", nil, "Hide unit-frame threat decoration.", false)
    MakeCheck(frame, "Important Debuffs on Portraits", "portraitDebuffs", nil, "CC icons, even in combat, with countdowns on other portraits. Covers the level badge.", false)
    MakeCheck(frame, "Class Icon Portraits: Mine", "classIconPortraitMine", nil, "Your class icon instead of your face.", false)
    MakeCheck(frame, "Class Icon Portraits: Others", "classIconPortraitOthers", nil, "Other players' class icons instead of faces.", false)
    local cities = MakeCheck(frame, "Hide Zzz in Cities", "hideRestInCities", nil, "Your level instead of the Zzz in capital cities.", false)
    cities.searchText = cities.searchText .. " zzz rest resting rested sleep sleeping level city capital capitals stormwind orgrimmar"
        .. " ironforge undercity thunder bluff darnassus player portrait"
    MakeCheck(frame, "Friendly Nameplates", "friendlyNameplates", nil, "Classic look on friendly nameplates.", false)
    MakeCheck(frame, "Enemy Nameplates", "enemyNameplates", nil, "Classic look on enemy and neutral nameplates.", false)
    local mobPlates = MakeCheck(frame, "Mob Type Colours", "mobTypePlates", nil, "Boss, rare, elite and caster plates in their own colours.", false)
    mobPlates.searchText = mobPlates.searchText .. " nameplate elite rare boss caster colour color mob"
    local profRow = MakeCheck(frame, "Profession Cooldowns", "profCooldowns", nil, "Transmutes and Mooncloth: when they're ready.", false)
    profRow.searchText = profRow.searchText .. " transmute mooncloth cooldown alchemy tailoring craft"
    local fiveRow = MakeCheck(frame, "Five Second Rule", "fiveSecondRule", nil, "A bar for the five seconds after spending mana.", false)
    fiveRow.searchText = fiveRow.searchText .. " mana regen spirit five second rule caster"
    local buffsRow = MakeCheck(frame, "Group Buffs", "groupBuffs", nil, "Who's missing your buff; click to buff them.", false)
    buffsRow.searchText = buffsRow.searchText .. " fortitude intellect mark wild buff party raid"
    -- Debuff Sizes on Nameplates' rows (Core/SettingsPlateDebuffs.lua), with this file's ticks.
    if EraUI.PlateDebuffRows then EraUI.PlateDebuffRows.Build(frame, MakeCheck) end
    -- Casting.
    MakeCheck(frame, "Cast Bars", "castBars", nil, "Player, target, focus, boss and nameplate casts.", false)
    MakeCheck(frame, "Advanced Cast Bar", "advancedCastBar", nil, "Icon, time and latency. Hover + on its preview to move or resize.", false)
    MakeCheck(frame, "Class-coloured Cast Fill", "advancedCastClassFill", nil, "A muted class colour instead of gold. Priests get dark silver.", false)
    MakeCheck(frame, "Channel Tick Marks", "advancedCastTicks", nil, "Tick marks on channels, when the spell's text gives them.", false)
    MakeCheck(frame, "Latency Zone", "advancedCastLatency", nil, "Red end zone based on world latency. Shown when cast duration is readable.", false)
    MakeCheck(frame, "Craft Batch Countdown", "advancedCastBatch", nil, "Which craft of a batch you're on, and the time left for them all.", false)
    -- Map & Minimap.
    MakeCheck(frame, "Minimap", "minimap", nil, "Classic round map and controls.", false)
    local squared = MakeCheck(frame, "Square Minimap", "squareMinimap", nil, "A square map in a thin dark frame instead of the round border.", false)
    squared.searchText = squared.searchText .. " square shape corners frame border edge dark darkness minimap map"
    BuildSquareSizeRow(frame)
    local clean = MakeCheck(frame, "Clean Minimap", "cleanMinimap", nil, "Addon buttons hide until hover, or sit in one drawer.", false)
    clean.searchText = clean.searchText .. " drawer minimap buttons tidy"
    BuildDrawerRows(frame)
    MakeCheck(frame, "Coordinates", "coordinates", nil, "Your map position beneath the minimap.", false)
    local zoom = MakeCheck(frame, "Remember Minimap Zoom", "rememberMinimapZoom", nil, "Your minimap zoom, indoors and outdoors, kept between logins.", false)
    zoom.searchText = zoom.searchText .. " zoom zoomed in out keep save remember login log in relog reload indoors outdoors inside outside"
    local zoneName = MakeCheck(frame, "White Zone Name", "whiteZoneName", nil, "The place name above the minimap in white.", false)
    zoneName.searchText = zoneName.searchText .. " zone name text colour color minimap title subzone place"
    -- Look-around Minimap (Modules/MinimapLook.lua), with its Key choice.
    if EraUI.modules.MinimapLook then EraUI.modules.MinimapLook:BuildRows(frame, MakeCheck) end
    MakeCheck(frame, "Map Quest Objectives", "mapQuestObjectives", nil, "Blizzard's quest objectives on the world map.", false)
    MakeCheck(frame, "Movable World Map", "movableMap", nil, "Drag the header to move; resize from the corners and edges.", false)
    MakeCheck(frame, "Reveal World Map", "revealMap", nil, "Show unexplored areas in grey. No exploration credit.", false)
    local way = MakeCheck(frame, "Waypoints", "wayCommand", nil, "/way marks a spot with an arrow and a map pin.", false)
    way.searchText = way.searchText .. " way waypoint arrow coordinates coords pin guide"
    -- Quests.
    MakeCheck(frame, "Quest Log", "questLog", nil, "Classic quest log and quest map pane.", false)
    MakeCheck(frame, "Quest Dialogue", "questDialogs", nil, "Quest offers, rewards and turn-ins.", false)
    MakeCheck(frame, "Quest Tracker", "questTracker", nil, "Classic quest watch presentation.", false)
    MakeCheck(frame, "Quest Levels", "questLevels", nil, "Show levels on tracked quests.", false)
    local sparkles = MakeCheck(frame, "Quest Item Sparkles", "questSparkles", nil, "Lootable quest items sparkle, so they're easy to spot.", false)
    sparkles.searchText = sparkles.searchText .. " sparkle sparkles glow highlight loot objective item stick outline"
    local nodes = MakeCheck(frame, "Herb and Ore Sparkles", "gatherSparkles", nil, "The nearest herb or ore sparkles as you get close, with an icon above.", false)
    nodes.searchText = nodes.searchText .. " sparkle sparkles glow highlight herb herbalism ore mining gathering node soft target outline"
    MakeCheck(frame, "Automate Quests", "autoQuests", nil, "Accept and turn in quests with one reward or none. Shift pauses.", false)
    MakeCheck(frame, "Auto-gossip", "autoGossip", nil, "Picks the only free dialogue option. Hold Shift to bypass.", false)
    MakeCheck(frame, "Highlight Reward Upgrades", "rewardUpgradeHighlight", nil, "Suggests a reward using your stat profile. You still choose.", false)
    -- Character & Spells.
    MakeCheck(frame, "Character Window", "characterPanel", nil, "Classic panels, rows and bottom tabs.", false)
    MakeCheck(frame, "Character Item Levels", "characterItemLevels", nil, "Item levels on the gear you wear, in quality colours.", false)
    MakeCheck(frame, "Talents", "talentWindow", nil, "Classic talent trees and native talent actions.", false)
    MakeCheck(frame, "Legacy Window", "legacyWindow", nil, "The Legacy window (Y) in the 1.x look.", false)
    MakeCheck(frame, "Trainer", "trainer", nil, "Classic trainer window and training controls.", false)
    MakeCheck(frame, "Professions", "professions", nil, "Classic profession windows.", false)
    MakeCheck(frame, "Spellbook", "spellbook", nil, "Classic book and native spell actions.", false)
    MakeCheck(frame, "Combat Spell Dragging", "spellbookCombatDrag", nil, "Use native spell buttons to drag spells during combat. Reload to apply.", false)
    MakeCheck(frame, "Training Guide", "trainingGuide", nil, "A training tab in the spellbook: spells to learn, levels and costs.", false)
    MakeCheck(frame, "Show All Spell Ranks", "showAllSpellRanks", nil, "Keep every rank visible in the spellbook.", false)
    -- Bags & Vendors.
    MakeCheck(frame, "Bags & Bank", "bagsBank", nil, "Classic bag and bank windows.", false)
    MakeCheck(frame, "Bag Space", "bagSpace", nil, "Show free slots on the backpack.", false)
    MakeCheck(frame, "Bag Item Levels", "bagItemLevels", nil, "Item levels in quality colours, with upgrade arrows.", ComingSoon("bagItemLevels"))
    -- Arrow Colour by Armour, folded under it (FOLDS).
    local armourArrow = MakeCheck(frame, "Arrow Colour by Armour", "bagArrowArmourColour", nil, "Upgrade arrows on armour in the colour of its type.", false)
    armourArrow.searchText = armourArrow.searchText .. " upgrade arrow arrows armour armor type cloth leather mail plate bag bags color"
    -- Big Bag Numbers, folded under it too.
    local bigCounts = MakeCheck(frame, "Big Bag Numbers", "bagBigCounts", nil, "Stack counts and cooldowns as big as item levels.", false)
    local needLevel = MakeCheck(frame, "Required Levels", "bagRequiredLevel", nil, "The level an item needs, red while yours is lower.", false)
    needLevel.searchText = needLevel.searchText .. " level requirement bags"
    local redTint = MakeCheck(frame, "Unusable Items Tint", "bagUnusableTint", nil, "Anything you can't use tinted red.", false)
    redTint.searchText = redTint.searchText .. " unusable red tint cannot use bags"
    local knownTick = MakeCheck(frame, "Already Known", "bagKnownMark", nil, "A green tick on recipes and mounts you know.", false)
    knownTick.searchText = knownTick.searchText .. " known recipe mount pet learned tick"
    local disTick = MakeCheck(frame, "Disenchant Icons", "bagDisenchantMark", nil, "Mark gear you can disenchant.", false)
    disTick.searchText = disTick.searchText .. " disenchant enchanting enchanter bags"
    local lookTick = MakeCheck(frame, "Appearance Icons", "bagAppearanceMark", nil, "Mark gear whose look you haven't collected.", false)
    lookTick.searchText = lookTick.searchText .. " transmog appearance collection look wardrobe"
    bigCounts.searchText = bigCounts.searchText .. " stack stacks count counts cooldown cooldowns number numbers font bag bags"
    MakeCheck(frame, "Loot Window", "lootWindow", nil, "Classic loot window and item rows.", false)
    MakeCheck(frame, "Faster Auto-loot", "fastAutoLoot", nil, "Loot immediately. Hold Shift for manual looting; inactive in combat.", false)
    MakeCheck(frame, "Discard Junk When Full", "discardCheapestJunk", nil, "Frees the cheapest grey stack when looting with full bags. Shift bypasses.", false)
    local cheapest = MakeCheck(frame, "Cheapest Items", "cheapestItems", nil, "Marks your three cheapest stacks when your bags fill up.", false)
    cheapest.searchText = cheapest.searchText .. " cheap cheapest value worth bag bags full room space drop"
    local clams = MakeCheck(frame, "Open Clams", "openClams", nil, "Clams in your bags open by themselves out of a fight.", false)
    clams.searchText = clams.searchText .. " clam clams open opener shell pearl auto open container"
    local boxes = MakeCheck(frame, "All Containers", "openContainers", nil, "Sacks, pouches and picked lockboxes open too.", false)
    boxes.searchText = boxes.searchText .. " container sack pouch lockbox box open auto"
    local logRow = MakeCheck(frame, "Loot Log", "lootLog", nil, "What you loot, in a few fading lines.", false)
    logRow.searchText = logRow.searchText .. " loot log received items list"
    local lockRow = MakeCheck(frame, "Item Lock", "itemLock", nil, "Alt-right-click to lock bag items.", false)
    lockRow.searchText = lockRow.searchText .. " lock protect sell delete padlock bags"
    local disRow = MakeCheck(frame, "Disenchant Button", "disenchantButton", nil, "A Disenchant button on your backpack.", false)
    disRow.searchText = disRow.searchText .. " disenchant enchanting button bags"
    local buffRow = MakeCheck(frame, "Auto Weapon Buff", "autoWeaponBuff", nil, "Right-click a stone or oil to apply it.", false)
    buffRow.searchText = buffRow.searchText .. " sharpening stone oil poison weightstone lure weapon"
    MakeCheck(frame, "Merchant", "merchantSkin", nil, "Classic merchant and buyback windows.", false)
    local shop = MakeCheck(frame, "Merchant Search", "merchantSearch", nil, "A search box at vendors.", false)
    shop.searchText = shop.searchText .. " search find filter vendor merchant item buy"
    local wide = MakeCheck(frame, "Wide Vendor Window", "wideVendor", nil, "20 items a page, twice as wide.", false)
    wide.searchText = wide.searchText .. " vendor merchant wide pages items"
    local bulk = MakeCheck(frame, "Bulk Buy", "bulkBuy", nil, "Shift-click to buy many at once.", false)
    bulk.searchText = bulk.searchText .. " vendor merchant buy stack many amount max"
    local restock = MakeCheck(frame, "Restock Saved Items", "bulkRestock", nil, "Buys what you saved back up to its amount.", false)
    restock.searchText = restock.searchText .. " vendor merchant auto buy food water drink reagents saved amount top up"
    MakeCheck(frame, "Auto-sell Junk", "autoSellJunk", nil, "Sell grey items at merchants.", false)
    MakeCheck(frame, "Auto-repair", "autoRepair", nil, "Repair using your own gold.", false)
    -- Ammo Restock, its amount and its auto-buy tick folded under it.
    local ammo = MakeCheck(frame, "Ammo Restock", "ammoRestock", nil, "Tops your arrows or shot up at a vendor.", false)
    ammo.searchText = ammo.searchText .. " ammo ammunition arrow arrows bullet bullets shot quiver restock buy vendor hunter"
    local carry = Rows.Slider(frame, "ammoRestockTarget", "Ammo to Carry", {low = 200, high = 4000, step = 100,
        read = function() return tonumber(EraUI:GetSavedSetting("ammoRestockTarget")) or 1000 end,
        save = function(value)
            EraUI:SetSetting("ammoRestockTarget", value)
            if EraUI.modules.AmmoRestock then EraUI.modules.AmmoRestock:Refresh() end
        end})
    carry.searchText = "ammo ammunition arrow arrows bullet bullets shot amount carry restock"
    carry.summary = "All your arrows or shot together."
    local auto = MakeCheck(frame, "Buy When the Vendor Opens", "ammoRestockAuto", nil, "No click needed.", false)
    auto.searchText = auto.searchText .. " ammo arrows bullets shot auto automatic restock vendor"
    MakeCheck(frame, "Vendor Prices", "vendorPrice", nil, "Add missing item selling prices.", false)
    MakeCheck(frame, "Junk Value Summary", "junkValueSummary", nil, "Report grey-item vendor value when opening a merchant, before sales.", false)
    MakeCheck(frame, "Low Durability Warning", "durabilityWarning", nil, "Warn once when equipped gear falls to 20% or less; resets after repair.", false)
    -- Chat & Names.
    MakeCheck(frame, "Hide Surnames", "hideSecondaryNames", nil, "Hide Forever surnames.", false)
    local onTooltips = MakeCheck(frame, "On Tooltips Too", "hideSecondaryNamesTooltips", nil, "Players' names on tooltips without the surname.", false)
    onTooltips.searchText = onTooltips.searchText .. " surname surnames last name secondary tooltip tooltips hover player name"
    MakeCheck(frame, "Classic Chat Dragging", "classicChatDragging", nil, "Right-click a chat tab to unlock, drag and lock chat. Reload to apply.", false)
    MakeCheck(frame, "Click Links Again to Close", "linkToggle", nil, "Click an item or spell link in chat again to close its tooltip.", false)
    local web = MakeCheck(frame, "Clickable Web Links", "webLinks", nil, "Web and Discord links in chat open a box to copy them.", false)
    web.searchText = web.searchText .. " url website http https discord invite copy address link"
    local arrows = MakeCheck(frame, "Arrow Keys in Chat", "chatArrowKeys", nil, "Arrow keys move along what you type and bring back what you sent, no Alt.", false)
    arrows.searchText = arrows.searchText .. " cursor typing typo history alt left right up down"
    local queueRow = MakeCheck(frame, "Queue Helper", "queueHelper", nil, "Queue times, a sound and countdown when ready.", false)
    queueRow.searchText = queueRow.searchText .. " battleground queue pvp wait ready invite"
    local bgRow = MakeCheck(frame, "Battleground Timers", "bgTimers", nil, "The countdown to the next rez wave.", false)
    bgRow.searchText = bgRow.searchText .. " battleground spirit healer resurrect timer pvp"
    local flagRow = MakeCheck(frame, "Flag Carriers", "flagCarriers", nil, "Who carries each flag in Warsong Gulch.", false)
    flagRow.searchText = flagRow.searchText .. " warsong gulch flag carrier wsg pvp target"
    local repRow = MakeCheck(frame, "Battleground Reputation", "bgReputation", nil, "Reputation from each match: /era bgrep.", false)
    repRow.searchText = repRow.searchText .. " battleground reputation rep pvp honor marks"
    MakeCheck(frame, "Quiet Mode", "hideStatusMessages", nil, "Hide EraUI startup and change notices.", false)
    MakeCheck(frame, "Welcome on Login", "showWelcomeOnLogin", nil, "Show the EraUI welcome on login, not ordinary UI reloads.", false)
    local update = MakeCheck(frame, "Update Notice", "updateCheck", nil, "In chat, when a newer EraUI is out. Uses a hidden chat channel slot.", false)
    update.searchText = update.searchText .. " version newer"
    -- Group & Invites.
    MakeCheck(frame, "Friends & Guild", "socialWindows", nil, "Classic Friends, Who and Guild windows.", false)
    MakeCheck(frame, "Group Finder & PvP", "groupFinderPvp", nil, "Classic group finder and PvP windows.", false)
    MakeCheck(frame, "Block Duels", "blockDuels", nil, "Decline duel requests. Hold Shift to handle a request manually.", false)
    MakeCheck(frame, "Block Party Invites", "blockPartyInvites", nil, "Decline invitations, except enabled friend acceptance. Shift bypasses.", false)
    local guildBlock = MakeCheck(frame, "Block Guild Invites", "blockGuildInvites", nil, "Decline guild invites and charters. Hold Shift to skip.", false)
    guildBlock.searchText = guildBlock.searchText .. " charter petition decline"
    MakeCheck(frame, "Party from Friends", "partyFromFriends", nil, "Accept invites from character friends. Takes priority over invite blocking.", false)
    MakeCheck(frame, "Invite from Whispers", "inviteFromWhispers", nil, "Character friends can whisper invite to join. Requires permission to invite.", false)
    MakeCheck(frame, "Accept Summons", "autoSummon", nil, "Accept after one second outside combat. Hold Shift to bypass.", false)
    MakeCheck(frame, "Accept Resurrection", "autoResurrect", nil, "Accept resurrection requests outside combat. Hold Shift to bypass.", false)
    MakeCheck(frame, "Release in Battlegrounds", "releasePvP", nil, "Release after one second, in battlegrounds only. Shift bypasses.", false)
    local marks = MakeCheck(frame, "Honor & Marks", "pvpMarks", nil, "Your Honor and battleground marks in a small strip. Drag it anywhere.", false)
    marks.searchText = marks.searchText .. " honour pvp warsong arathi alterac darkspear wsg ab av di currency"
    -- Windows & Tooltips.
    MakeCheck(frame, "Game Menu", "gameMenu", nil, "Classic menu border and buttons.", false)
    MakeCheck(frame, "Popups", "popups", nil, "Classic confirmation prompts.", false)
    MakeCheck(frame, "Settings Window", "blizzardSettings", nil, "Classic frame for the game's Settings window.", false)
    MakeCheck(frame, "Mail", "mailSkin", nil, "Classic mailbox and letter windows.", false)
    local mailBook = MakeCheck(frame, "Mail Favourites", "mailFavourites", nil, "Saved names beside Send Mail, one click to fill in.", false)
    mailBook.searchText = mailBook.searchText .. " mail mailbox favourite favourites favorite alt alts character characters recipient send to address name star"
    MakeCheck(frame, "Auction House", "auctionHouse", nil, "Classic auction house window.", false)
    MakeCheck(frame, "Damage Meter", "damageMeterSkin", nil, "Classic frame, bars and text for Blizzard's damage meter.", false)
    MakeCheck(frame, "Other Windows", "otherWindows", nil, "Trade, taxi, macros, calendar and other windows.", false)
    local movable = MakeCheck(frame, "Movable Windows", "movableWindows", nil, "Drag windows and bags by their title.", false)
    movable.searchText = movable.searchText .. " move drag window windows bag bags position"
    local addons = MakeCheck(frame, "Plain AddOn List", "plainAddonList", nil, "The AddOn list as one plain list, no category headings.", false)
    addons.searchText = addons.searchText .. " addon addons add-on add-ons list plain flat category categories heading headings"
        .. " grouped nested old"
    local menus = MakeCheck(frame, "Context Menus", "contextMenus", nil, "Dark right-click menus, in Dark Mode.", false)
    menus.searchText = menus.searchText .. " right click right-click rightclick menu menus dropdown list dark mode"
    MakeCheck(frame, "Tooltips", "tooltipSkin", nil, "Dark tooltips with grey borders, item comparisons included.", false)
    MakeCheck(frame, "Tooltip IDs", "tooltipIDs", nil, "Item, spell and NPC IDs when exposed by this client. Re-hover to update.", false)
    -- Screen & Cursor.
    MakeCheck(frame, "Hide Zone Announcements", "hideZoneText", nil, "Hide large zone announcements; minimap names remain.", false)
    local errorsRow = MakeCheck(frame, "Hide Red Errors", "hideErrors", nil, "Hide red error lines like Not enough energy.", false)
    errorsRow.searchText = errorsRow.searchText .. " error messages clutter out of range not enough"
    local combatRow = MakeCheck(frame, "Combat Alert", "combatAlert", nil, "+ Combat and - Combat as fights start and end.", false)
    combatRow.searchText = combatRow.searchText .. " combat enter leave alert text"
    local fpsRow = MakeCheck(frame, "FPS & Latency", "fpsLatency", nil, "A small box with framerate and latency.", false)
    fpsRow.searchText = fpsRow.searchText .. " fps framerate latency ping ms lag"
    local purseRow = MakeCheck(frame, "Currency Bar", "currencyBar", nil, "Gold and tracked currencies in a small box.", false)
    purseRow.searchText = purseRow.searchText .. " gold money currency honor tokens bar"
    local flyRow = MakeCheck(frame, "Flight Times", "flightTimes", nil, "Learn and show how long flights take.", false)
    flyRow.searchText = flyRow.searchText .. " flight taxi gryphon wyvern time travel"
    local trackRow = MakeCheck(frame, "Gathering Tracking", "gatherTracking", nil, "Keep Find Minerals or Find Herbs on.", false)
    trackRow.searchText = trackRow.searchText .. " tracking find minerals herbs gathering minimap"
    MakeCheck(frame, "Maximum Camera Distance", "maxCameraZoom", nil, "Raise the camera limit to 2.6. Off restores your earlier limit.", false)
    local quiet = MakeCheck(frame, "No What's New Pop-up", "noWhatsNewPopup", nil, "What's New stays shut after an update.", false)
    quiet.searchText = quiet.searchText .. " whats new what's new changelog update notes popup pop-up pop up window"
    local fishing = MakeCheck(frame, "Easy Fishing", "easyFishing", nil, "Double right-click casts Fishing.", false)
    fishing.searchText = fishing.searchText .. " fish fishing pole cast double click"
    -- Rows on several pages (Core/SettingsNav.lua says which): name, key,
    -- the few words under it, and more words search finds it by.
    for _, row in ipairs({
        {"Fishing Keys", "fishingKey", "A key casts, your Interact key clicks the bobber.", "fish fishing pole cast bobber button key one"},
        {"Item Marks", "itemMarks", "Lock, junk, bank, auction house and notes, with Alt and right-click.", "lock locking protect junk note notes mark item bag bags"},
        {"Bank Buttons", "bankButtons", "Deposit, Withdraw and Refill over your bank.", "deposit withdraw refill restock stack stacks"},
        {"Bank Viewer", "bankViewer", "Every character's bank and bags, from anywhere.", "alt alts offline characters inventory erabank"},
        {"Quest Item Tooltips", "questItemTips", "Which quest an item is for, and when it isn't needed.", "quest item tooltip needed objective"},
        {"Auction Prices", "auctionPrices", "What items go for, on their tooltips.", "ah auction house price prices value worth scan tooltip"},
        {"Command Palette", "commandPalette", "One key opens any window by name.", "palette launcher quick open menu menus keybind erap"},
        {"Macro List", "macroList", "Ready-made macros for every class.", "macro macros eramacros spells list"},
    }) do
        local check = MakeCheck(frame, row[1], row[2], nil, row[3], false)
        check.searchText = check.searchText .. " " .. row[4]
    end
end

local function RefreshCursor()
    if EraUI.modules.CursorRing then EraUI.modules.CursorRing:Refresh() end
    if EraUI.modules.CursorEffects then EraUI.modules.CursorEffects:Refresh() end
end

local function RingSlider(frame, key, label, low, high, default, format)
    local row = Rows.Slider(frame, key, label, {low = low, high = high, step = 1, format = format,
        read = function() return tonumber(EraUI:GetSavedSetting(key)) or default end,
        save = function(value) EraUI:SetSetting(key, value); RefreshCursor() end})
    row.searchText = string.lower("cursor mouse " .. label)
    return row
end

-- A saved hex colour ("FF8000") as r, g, b, or fallback's when it isn't one.
local function HexRGB(hex, fallback)
    if type(hex) ~= "string" or not hex:match("^%x%x%x%x%x%x$") then hex = fallback end
    return tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255
end
-- The game's colour picker at r, g, b: changed() each time the colour moves,
-- cancel() when it's cancelled. False when the game has none.
local function OpenPicker(r, g, b, changed, cancel)
    local picker = ColorPickerFrame
    if not picker then return false end
    if picker.SetupColorPickerAndShow then
        picker:SetupColorPickerAndShow({r = r, g = g, b = b, hasOpacity = false, swatchFunc = changed, cancelFunc = cancel})
    else
        picker:Hide(); picker.func = nil; picker.hasOpacity = false; picker:SetColorRGB(r, g, b)
        picker.func = changed; picker.cancelFunc = cancel; picker:Show()
    end
    return true
end
-- The picker's colour now, as a hex string.
local function PickedHex()
    local red, green, blue = ColorPickerFrame:GetColorRGB()
    return string.format("%02X%02X%02X", math.floor(red * 255 + .5), math.floor(green * 255 + .5), math.floor(blue * 255 + .5))
end

local function CursorColour(frame, key, classKey, label)
    local function RGB() return HexRGB(EraUI:GetSavedSetting(key), "FFFFFF") end
    local row = Rows.Colour(frame, key, label, RGB)
    local function Save(hex, classColour)
        EraUI:SetSetting(key, hex); EraUI:SetSetting(classKey, classColour)
        frame.checks[classKey]:SetChecked(classColour)
        row:SetChecked(); RefreshCursor()
    end
    row:SetScript("OnClick", function()
        local old = EraUI:GetSavedSetting(key) or "FFFFFF"
        local oldClass = EraUI:GetSavedSetting(classKey)
        local r, g, b = RGB()
        OpenPicker(r, g, b, function() Save(PickedHex(), false) end, function() Save(old, oldClass) end)
    end)
    return row
end

-- Casting > Ability Trail (Modules/AbilityTrail.lua), its own page, all live.
-- First a small table of the two trails, each a whole line: You
-- (abilityTrail) and Party (abilityTrailParty), its tick, then its
-- Direction (four small buttons), Icon Size and Icons (sliders), under
-- column titles on the Trails heading's line. Then what both share:
-- Scrolling Icons with Speed and Travel Distance under it (Show For while
-- it's off), Combat Only, the four Show In ticks, your icons' Tooltip (Spell
-- ID under it) and Pause On Hover, and three button rows: Ignored Abilities
-- (Clear), Move Trails (Unlock, then Lock) and Reset Positions (Reset).
local TRAIL_DIRECTIONS = {"right", "left", "up", "down"}
local TRAIL_BORDERS = {"auto", "black", "class", "custom"}
local TRAIL_BORDER_SAID = {auto = "look-matching", black = "black", class = "class-coloured", custom = "your own colour"}
local function TrailRefresh()
    if EraUI.modules.AbilityTrail then EraUI.modules.AbilityTrail:Refresh() end
end
local function BuildTrailRows(frame)
    local function Kept(key, default)
        local value = EraUI:GetSavedSetting(key)
        if value == nil then return default end
        return value
    end
    local function Save(key)
        return function(value)
            EraUI:SetSetting(key, value)
            TrailRefresh()
        end
    end
    local function Pixels(value) return value .. " px" end
    -- A line's cells: Direction at 176, Icon Size at 398, Icons at 584 (its
    -- name keeps to the first 168).
    local function Cells(who, size)
        local way, big, many = "abilityTrail" .. who .. "Direction", "abilityTrail" .. who .. "Size", "abilityTrail" .. who .. "Count"
        return {
            {kind = "choice", key = way, label = "Direction", x = 176, width = 48, names = {"Right", "Left", "Up", "Down"},
                values = TRAIL_DIRECTIONS, read = function() return Kept(way, "right") end,
                save = function(value)
                    Save(way)(value)
                    EraUI:Status("Ability Trail: " .. (who == "" and "your trail runs " or "party trails run ") .. value .. ".")
                end},
            {kind = "slider", key = big, label = "Icon Size", x = 398, width = 120, low = 20, high = 64, step = 1, format = Pixels,
                read = function() return tonumber(Kept(big, size)) end, save = Save(big)},
            {kind = "slider", key = many, label = "Icons", x = 584, width = 96, low = 1, high = 10, step = 1,
                read = function() return tonumber(Kept(many, 5)) end, save = Save(many)},
        }
    end
    local you = MakeCheck(frame, "You", "abilityTrail", nil, "Your last abilities as a trail of icons by your frame.", false)
    you.searchText = you.searchText .. " ability abilities trail your own last used spells casts history recent icons"
        .. " direction right left up down icon size how many count"
    you.newsTitle = "Ability Trail"
    Rows.Cells(you, Cells("", 36))
    Rows.Titles(you, {{"Direction", 176}, {"Icon Size", 398}, {"Icons", 584}})
    local party = MakeCheck(frame, "Party", "abilityTrailParty", nil, "A trail beside each party member's frame.", false)
    party.searchText = party.searchText .. " ability abilities trail party group members last used spells casts"
        .. " direction right left up down icon size how many count"
    Rows.Cells(party, Cells("Party", 29))
    -- What both trails share.
    for _, tick in ipairs({
        {"abilityTrailScroll", "Scrolling Icons", "Icons glide away from the start. Off, a still row.", "scroll scrolling glide gliding move moving still"},
        {"abilityTrailCombatOnly", "Combat Only", "New icons only in a fight.", "combat fight fighting only"},
        {"abilityTrailInWorld", "World", "Icons out in the world.", "show in where world outdoors zones"},
        {"abilityTrailInDungeons", "Dungeons", "Icons in dungeons.", "show in where dungeon dungeons instance"},
        {"abilityTrailInRaids", "Raids", "Icons in raids.", "show in where raid raids instance"},
        {"abilityTrailInBattlegrounds", "Battlegrounds", "Icons in battlegrounds and arenas.", "show in where battleground battlegrounds pvp arena"},
        {"abilityTrailTooltip", "Tooltip", "Hover one of your icons to name its ability.", "tooltip hover name"},
        {"abilityTrailSpellID", "Spell ID", "The spell ID in your icons' tooltip.", "number"},
        {"abilityTrailPauseOnHover", "Pause On Hover", "Your trail holds still under the mouse.", "pause hover hold stop mouse freeze"},
    }) do
        local row = MakeCheck(frame, tick[2], tick[1], nil, tick[3], false)
        row.searchText = row.searchText .. " ability trail " .. tick[4]
    end
    local function Slider(key, label, low, high, step, default, format, summary, words)
        local row = Rows.Slider(frame, key, label, {low = low, high = high, step = step, format = format,
            read = function() return tonumber(EraUI:GetSavedSetting(key)) or default end, save = Save(key)})
        row.searchText = "ability trail " .. string.lower(label) .. " " .. words
        row.summary = summary
        return row
    end
    Slider("abilityTrailSpeed", "Speed", 4, 60, 1, 12, function(value) return value .. " px/s" end,
        "How fast icons glide.", "fast slow slower faster gap gaps pixels second glide")
    Slider("abilityTrailDistance", "Travel Distance", 50, 600, 10, 200, Pixels, "How far icons glide.", "far length long glide pixels")
    Slider("abilityTrailSeconds", "Show For", 2, 30, 1, 10, function(value) return value .. " sec" end,
        "How long each icon stays.", "time seconds fade out how long duration still")
    -- Border: the icons' edge. Match look (black in Dark Mode, silver in the
    -- Classic look), Black, Class or Custom. A whole line: four choices.
    -- Custom opens the colour picker; Custom Border Colour, folded under the
    -- row until Custom is chosen, opens it again. Cancelling the picker puts
    -- back the colour and the choice from before.
    local border, swatch
    local function BorderIndex()
        local saved = EraUI:GetSavedSetting("abilityTrailBorder")
        for i, id in ipairs(TRAIL_BORDERS) do if id == saved then return i end end
        return 1
    end
    local function BorderRGB() return HexRGB(EraUI:GetSavedSetting("abilityTrailBorderColour"), "C7CCD6") end
    local function SaveBorder(id, hex)
        local moved = EraUI:GetSavedSetting("abilityTrailBorder") ~= id
        EraUI:SetSetting("abilityTrailBorder", id)
        if hex then EraUI:SetSetting("abilityTrailBorderColour", hex) end
        border:SetChecked(); swatch:SetChecked()
        if moved and frame.RefreshFolds then frame:RefreshFolds() end
        TrailRefresh()
    end
    local function PickBorder(before)
        local old = EraUI:GetSavedSetting("abilityTrailBorderColour") or "C7CCD6"
        local r, g, b = BorderRGB()
        OpenPicker(r, g, b, function() SaveBorder("custom", PickedHex()) end, function() SaveBorder(before, old) end)
    end
    border = Rows.Choice(frame, "abilityTrailBorder", "Border", {"Match look", "Black", "Class", "Custom"}, function(index)
        if border.dependencyDisabled then border:SetChecked(); return end
        local before, id = TRAIL_BORDERS[BorderIndex()], TRAIL_BORDERS[index]
        SaveBorder(id)
        EraUI:Status("Ability Trail: " .. TRAIL_BORDER_SAID[id] .. " borders.")
        if id == "custom" then PickBorder(before) end
    end)
    border.searchText = "ability trail border edge colour color black class class-coloured custom picker wheel frame outline match look dark mode silver"
    border.summary = "The icons' edge."
    border.SetChecked = function() Rows.SelectChoice(border, BorderIndex()) end
    border:HookScript("OnShow", function() border:SetChecked() end)
    swatch = Rows.Colour(frame, "abilityTrailBorderColour", "Custom Border Colour", BorderRGB)
    swatch.searchText = "ability trail custom border edge colour color picker wheel pick own"
    swatch.summary = "Pick the icons' edge colour."
    swatch:SetScript("OnClick", function()
        if swatch.dependencyDisabled then return end
        PickBorder(TRAIL_BORDERS[BorderIndex()])
    end)
    local ignored
    local function IgnoredSummary()
        local module = EraUI.modules.AbilityTrail
        local count = module and module:IgnoredCount() or 0
        if count == 0 then return "None yet. Right-click an icon to ignore it." end
        return count .. (count == 1 and " ability" or " abilities") .. " ignored."
    end
    ignored = Rows.ButtonRow(frame, "abilityTrailIgnored", "Ignored Abilities", "Clear", function()
        local module = EraUI.modules.AbilityTrail
        if module then module:ClearIgnored() end
        ignored.summary = IgnoredSummary()
        EraUI:Status("Ability Trail: the ignore list is cleared.")
    end)
    ignored.summary = IgnoredSummary()
    ignored:HookScript("OnShow", function() ignored.summary = IgnoredSummary() end)
    ignored.searchText = "ability trail ignore ignored list clear hide abilities spells"
    -- Move Trails: Unlock shows a box on each trail that's on; the button
    -- says Lock while they show (a right-click on a box, or a fight, locks
    -- them too: the module says so through watch).
    local unlock
    local function Label(on) unlock.button.label:SetText(on and "Lock" or "Unlock") end
    local function Module()
        local module = EraUI.modules.AbilityTrail
        if module then module.watch = Label end
        return module
    end
    unlock = Rows.ButtonRow(frame, "abilityTrailUnlock", "Move Trails", "Unlock", function()
        local module = Module()
        if not module then return end
        local on = not module.unlocked
        if module:SetUnlocked(on) == false then
            EraUI:Status("Ability Trail: tick You or Party first, then unlock.")
            return
        end
        Label(on)
        EraUI:Status(on and "Ability Trail: drag a box to move its trail. Lock, or right-click a box, when you're done." or "Ability Trail: trails locked.")
    end)
    unlock:HookScript("OnShow", function() local module = Module(); Label(module and module.unlocked) end)
    unlock.summary = "A box on each trail to drag it."
    unlock.searchText = "ability trail move unlock lock drag boxes position place party"
    local place = Rows.ButtonRow(frame, "abilityTrailPlace", "Reset Positions", "Reset", function()
        local module = EraUI.modules.AbilityTrail
        if module then module:ResetPosition() end
        EraUI:Status("Ability Trail: every trail is back where it starts.")
    end)
    place.summary = "Every trail back where it starts."
    place.searchText = "ability trail position positions place reset move back party"
end

-- Chat & Names > Thank for buffs (Modules/ThankBuffs.lua): the switch, its
-- whisper (a whole line: the words, and Default for the first ones) and the
-- five skip ticks, read at each whisper. All but the switch show only while
-- it's on (SHOWN_WITH).
local THANK_SKIPS = {
    {"thankBuffsSkipGroup", "Skip Your Group", "No thanks to your party or raid.", "group party raid"},
    {"thankBuffsSkipGuild", "Skip Your Guild", "No thanks to your guild.", "guild"},
    {"thankBuffsSkipFriends", "Skip Your Friends", "No thanks to your friends.", "friend friends battle.net bnet"},
    {"thankBuffsSkipCombat", "Skip in Combat", "No thanks while you're in a fight.", "combat fight fighting"},
    {"thankBuffsSkipInstances", "Skip in Dungeons", "No thanks in dungeons, raids or battlegrounds.", "dungeon dungeons instance raid battleground"},
}
local function BuildThankRows(frame)
    local thanks = MakeCheck(frame, "Thank for Buffs", "thankBuffs", nil, "A whisper of thanks when another player buffs you.", false)
    thanks.searchText = thanks.searchText .. " thank thanks thank-you buff buffs whisper polite mark of the wild thorns"
    local first = EraUI.settingDefaults.thankBuffsMessage or "Thanks for the %spell%!"
    local function Words()
        local text = EraUI:GetSavedSetting("thankBuffsMessage")
        if type(text) ~= "string" or not text:find("%S") then return first end
        return text
    end
    local words = Rows.TextBox(frame, "thankBuffsMessage", "Thank-you Whisper", {maxLetters = 120, read = Words,
        -- Empty words are the first ones again.
        save = function(text)
            text = (text or ""):match("^%s*(.-)%s*$")
            if text == "" then text = first end
            if text == Words() then return end
            EraUI:SetSetting("thankBuffsMessage", text)
            EraUI:Status("Thank for Buffs: your whisper is saved.")
        end,
        reset = function()
            EraUI:SetSetting("thankBuffsMessage", first)
            EraUI:Status("Thank for Buffs: the whisper is back to \"" .. first .. "\".")
        end})
    words.summary = "What the whisper says."
    words.searchText = "thank thanks thank-you whisper message words text say name spell buffs"
    for _, skip in ipairs(THANK_SKIPS) do
        local row = MakeCheck(frame, skip[2], skip[1], nil, skip[3], false)
        row.searchText = row.searchText .. " thank thanks buff buffs whisper skip " .. skip[4]
    end
end

-- Chat & Names > Name in chat (Modules/NameInChat.lua): the switch, the
-- name (a whole line: the box, and Default to clear it) and a tick for each
-- chat it goes in, read at each line you send. All but the switch show only
-- while it's on (SHOWN_WITH). The name is saved as it goes in chat (the
-- module's Clean: no chat codes, one line, at most 24 letters).
local function BuildNameRows(frame)
    local ticks = {
        {"nameInChatParty", "Party", "Party and instance chat.", "party group instance"},
        {"nameInChatRaid", "Raid", "Raid chat and raid warnings.", "raid warning"},
        {"nameInChatGuild", "Guild", "Guild and officer chat.", "guild officer"},
        {"nameInChatSay", "Say", "What you /say near you.", "say near"},
    }
    local switch = MakeCheck(frame, "Name in Chat", "nameInChat", nil, "Your name in brackets before your messages.", false)
    switch.searchText = switch.searchText .. " name names brackets prefix nickname party raid guild say"
    local function Clean(text)
        local module = EraUI.modules.NameInChat
        if module and module.Clean then return module.Clean(text) end
        return type(text) == "string" and text:match("^%s*(.-)%s*$") or ""
    end
    local function Saved() return Clean(EraUI:GetSavedSetting("nameInChatName")) end
    local name = Rows.TextBox(frame, "nameInChatName", "Your Name", {maxLetters = 24, read = Saved,
        save = function(text)
            text = Clean(text)
            if text == Saved() then return end
            EraUI:SetSetting("nameInChatName", text)
            EraUI:Status(text == "" and "Name in Chat: no name, so nothing goes before your messages."
                or "Name in Chat: your messages start with (" .. text .. ").")
        end,
        reset = function()
            EraUI:SetSetting("nameInChatName", "")
            EraUI:Status("Name in Chat: no name, so nothing goes before your messages.")
        end})
    name.summary = "The name before your messages."
    name.searchText = "name in chat your name brackets prefix nickname"
    for _, tick in ipairs(ticks) do
        local row = MakeCheck(frame, tick[2], tick[1], nil, tick[3], false)
        row.searchText = row.searchText .. " name in chat brackets " .. tick[4]
    end
end

-- Group & Invites > Healer mana (Modules/HealerMana.lua): the switch, Move
-- Panel (Unlock, then Lock), four ticks, Bar Width, Size and Low Mana
-- Colour (sliders, live as they move) and Reset Position. All but the
-- switch show only while it's on (SHOWN_WITH).
local HEALER_TICKS = {
    {"healerManaSelf", "Include Me", "Your own mana too, when you heal.", "me myself own"},
    {"healerManaAll", "Every Mana User", "Everyone who uses mana, not just healers.", "all everyone mage warlock hunter"},
    {"healerManaParty", "Show in Party", "The panel in a party.", "group"},
    {"healerManaRaid", "Show in Raid", "The panel in a raid.", "group"},
}
local function BuildHealerRows(frame)
    local function Module() return EraUI.modules.HealerMana end
    local switch = MakeCheck(frame, "Healer Mana", "healerMana", nil, "A small panel of your healers' mana in a party or raid.", false)
    switch.searchText = switch.searchText .. " healer healers heal mana bar bars percent drink drinking cup floating move movable"
    -- Move Panel: Unlock shows the panel to drag; the button says Lock while
    -- it's unlocked (a right-click on the panel, or a fight, locks it too:
    -- the module says so through watch).
    local unlock
    local function Label(on) unlock.button.label:SetText(on and "Lock" or "Unlock") end
    local function Watched()
        local module = Module()
        if module then module.watch = Label end
        return module
    end
    unlock = Rows.ButtonRow(frame, "healerManaUnlock", "Move Panel", "Unlock", function()
        local module = Watched()
        if not module then return end
        local on = not module.unlocked
        if module:SetUnlocked(on) == false then
            EraUI:Status("Healer Mana: switch it on first, then unlock.")
            return
        end
        Label(on)
        EraUI:Status(on and "Healer Mana: drag the panel to move it. Lock, or right-click it, when you're done." or "Healer Mana: panel locked.")
    end)
    unlock:HookScript("OnShow", function() local module = Watched(); Label(module and module.unlocked) end)
    unlock.summary = "Drag the panel anywhere."
    unlock.searchText = "healer mana move unlock lock drag panel position place"
    for _, tick in ipairs(HEALER_TICKS) do
        local row = MakeCheck(frame, tick[2], tick[1], nil, tick[3], false)
        row.searchText = row.searchText .. " healer mana " .. tick[4]
    end
    local function Slider(key, label, low, high, step, default, format, summary, words)
        local row = Rows.Slider(frame, key, label, {low = low, high = high, step = step, format = format,
            read = function()
                local value = tonumber(EraUI:GetSavedSetting(key))
                if not value or value ~= value or math.abs(value) == math.huge then return default end
                return value
            end,
            save = function(value)
                EraUI:SetSetting(key, value)
                local module = Module()
                if module then module:Refresh() end
            end})
        row.searchText = "healer mana " .. string.lower(label) .. " " .. words
        row.summary = summary
        return row
    end
    Slider("healerManaWidth", "Bar Width", 100, 240, 10, 130, function(value) return value .. " px" end,
        "How long each mana bar is.", "long longer short shorter wide narrow pixels")
    Slider("healerManaScale", "Size", 50, 150, 5, 100, function(value) return value .. "%" end,
        "How big the panel is.", "scale bigger smaller big small")
    Slider("healerManaLow", "Low Mana Colour", 0, 60, 5, 30, function(value) return value == 0 and "Off" or value .. "%" end,
        "Bars turn amber at or under this much mana.", "amber orange warning threshold")
    local place = Rows.ButtonRow(frame, "healerManaPlace", "Reset Position", "Reset", function()
        local module = Module()
        if module then module:ResetPosition() end
        EraUI:Status("Healer Mana: the panel is back where it starts.")
    end)
    place.summary = "The panel back where it starts."
    place.searchText = "healer mana position place reset move back"
end

-- Group & Invites > Dispel squares (Modules/DispelSquares.lua): the switch,
-- Move Squares (Unlock, then Lock), two ticks, Square Size and Squares per
-- Row (sliders), and Reset Position. All but the switch show only while
-- it's on (SHOWN_WITH).
local function BuildDispelRows(frame)
    local function Module() return EraUI.modules.DispelSquares end
    local switch = MakeCheck(frame, "Dispel Squares", "dispelSquares", nil, "A square per group member that lights up when you can cleanse them.", false)
    switch.searchText = switch.searchText .. " dispel dispels cleanse cure decurse debuff debuffs squares click"
    local unlock
    local function Label(on) unlock.button.label:SetText(on and "Lock" or "Unlock") end
    local function Watched()
        local module = Module()
        if module then module.watch = Label end
        return module
    end
    unlock = Rows.ButtonRow(frame, "dispelSquaresUnlock", "Move Squares", "Unlock", function()
        local module = Watched()
        if not module then return end
        local on = not module.unlocked
        if module:SetUnlocked(on) == false then
            EraUI:Status("Dispel Squares: switch it on first, and not in a fight. Warriors, rogues, hunters and warlocks get no squares.")
            return
        end
        Label(on)
        EraUI:Status(on and "Dispel Squares: drag the gold box to move them. Lock, or right-click it, when you're done." or "Dispel Squares: locked.")
    end)
    unlock:HookScript("OnShow", function() local module = Watched(); Label(module and module.unlocked) end)
    unlock.summary = "Drag the squares anywhere."
    unlock.searchText = "dispel squares move unlock lock drag position place"
    local solo = MakeCheck(frame, "Show When Solo", "dispelSquaresSolo", nil, "Your own square out of a group too.", false)
    solo.searchText = solo.searchText .. " dispel squares solo alone own"
    local pets = MakeCheck(frame, "Include Pets", "dispelSquaresPets", nil, "Squares for your group's pets too.", false)
    pets.searchText = pets.searchText .. " dispel squares pet pets minion"
    local tips = MakeCheck(frame, "Hover Box", "dispelSquaresTips", nil, "Who a square is and what each click does.", false)
    tips.searchText = tips.searchText .. " dispel squares tooltip tooltips tip hover box name"
    local function Slider(key, label, low, high, step, default, format, summary, words)
        local row = Rows.Slider(frame, key, label, {low = low, high = high, step = step, format = format,
            read = function()
                local value = tonumber(EraUI:GetSavedSetting(key))
                if not value or value ~= value or math.abs(value) == math.huge then return default end
                return value
            end,
            save = function(value)
                EraUI:SetSetting(key, value)
                local module = Module()
                if module then module:Refresh() end
            end})
        row.searchText = "dispel squares " .. string.lower(label) .. " " .. words
        row.summary = summary
        return row
    end
    Slider("dispelSquaresSize", "Square Size", 14, 40, 1, 22, function(value) return value .. " px" end,
        "How big each square is.", "bigger smaller big small scale pixels")
    Slider("dispelSquaresPerRow", "Squares per Row", 1, 20, 1, 10, function(value) return tostring(value) end,
        "Squares side by side before a new row.", "row rows columns wide")
    -- Grow (Squirt, 24 Dec 2026): which way new squares go as people join.
    local GROW = {"right", "left", "down", "up"}
    local grow
    local function GrowIndex()
        local saved = EraUI:GetSavedSetting("dispelSquaresGrow")
        for i, id in ipairs(GROW) do if id == saved then return i end end
        return 1
    end
    grow = Rows.Choice(frame, "dispelSquaresGrow", "Grow", {"Right", "Left", "Down", "Up"}, function(index)
        if grow.dependencyDisabled then grow:SetChecked(); return end
        EraUI:SetSetting("dispelSquaresGrow", GROW[index] or GROW[1])
        grow:SetChecked()
        local module = Module()
        if module then module:Refresh() end
    end)
    grow.SetChecked = function() Rows.SelectChoice(grow, GrowIndex()) end
    grow:HookScript("OnShow", function() grow:SetChecked() end)
    grow.summary = "Which way new squares go as people join."
    grow.searchText = "dispel squares grow direction left right up down vertical horizontal join"
    local place = Rows.ButtonRow(frame, "dispelSquaresPlace", "Reset Position", "Reset", function()
        local module = Module()
        if module then module:ResetPosition() end
        EraUI:Status("Dispel Squares: back where they start.")
    end)
    place.summary = "The squares back where they start."
    place.searchText = "dispel squares position place reset move back"
end

-- Action Bars > Trinkets (Modules/TrinketBar.lua): the switch, Move Bar
-- (Unlock, then Lock), eleven ticks (the last four the cooldown alerts,
-- Modules/TrinketAlerts.lua), Open List (a choice), Icon Size and Icons
-- per Row (sliders, live as they move), Reset Position, and the whole-line
-- Your Sets heading with your saved sets under it (Modules/TrinketSetList.lua),
-- each able to answer to one of the ten Trinket Set keys in the game's own Key
-- Bindings menu (Modules/TrinketKeys.lua).
-- All but the switch show only while it's on (SHOWN_WITH). A right-click on
-- the bar's own slot opens the first six of these ticks and Icon Size in its
-- quick menu (Modules/TrinketMenu.lua), which also opens this page at Your
-- Sets.
local TRINKET_TICKS = {
    {"trinketBarBoth", "Show Both Slots", "Both trinket slots, not the first alone.", "two both second slot slots"},
    {"trinketBarRings", "Show Your Rings", "Your two ring slots as well.", "ring rings finger"},
    {"trinketBarGlow", "Ready Glow", "A slot glows as its cooldown runs out.", "glow ready shine pulse"},
    {"trinketBarTime", "Time Left on Icon", "The seconds left on a slot's icon.", "time left seconds number count"},
    {"trinketBarTwoRows", "Two Rows", "The slots in two lines instead of one.", "row rows stack"},
    {"trinketBarColumn", "Up and Down", "The slots in a column instead of a row.", "column up down turn vertical upright"},
    {"trinketBarQueue", "Queue in a Fight", "A click in a fight keeps it for the fight's end.",
        "queue queued wait waiting later fight combat swap"},
    {"trinketBarReady", "Say When One Is Ready", "A line as a trinket comes off cooldown.",
        "ready alert alerts line screen say tell cooldown off done"},
    {"trinketBarWarn", "Warn Thirty Seconds Before", "A line thirty seconds before it is ready.",
        "warn warning thirty seconds before early soon almost"},
    {"trinketBarChat", "Say It In Chat Too", "The same lines in your chat.", "chat window text words too as well"},
    {"trinketBarSound", "Play A Sound", "A small sound with each line.", "sound sounds noise play audio tick"},
}
local TRINKET_OPEN = {"hover", "click"}
local function BuildTrinketRows(frame)
    local function Module() return EraUI.modules.TrinketBar end
    local switch = MakeCheck(frame, "Trinket Bar", "trinketBar", nil, "A small bar of your trinket slots.", false)
    switch.searchText = switch.searchText .. " trinket trinkets bar slot slots swap equip cooldown ring rings bags"
    -- Move Bar: Unlock shows the gold box to drag; the button says Lock while
    -- it's unlocked (a right-click on the bar, or a fight, locks it too: the
    -- module says so through watch).
    local unlock
    local function Label(on) unlock.button.label:SetText(on and "Lock" or "Unlock") end
    local function Watched()
        local module = Module()
        if module then module.watch = Label end
        return module
    end
    unlock = Rows.ButtonRow(frame, "trinketBarUnlock", "Move Bar", "Unlock", function()
        local module = Watched()
        if not module then return end
        local on = not module.unlocked
        if module:SetUnlocked(on) == false then
            EraUI:Status(InCombatLockdown() and "Trinket Bar: you can't move it in a fight."
                or "Trinket Bar: switch it on first, then unlock.")
            return
        end
        Label(on)
        EraUI:Status(on and "Trinket Bar: drag it to move it. Lock, or right-click it, when you're done." or "Trinket Bar: locked.")
    end)
    unlock:HookScript("OnShow", function() local module = Watched(); Label(module and module.unlocked) end)
    unlock.summary = "Drag the bar anywhere."
    unlock.searchText = "trinket bar move unlock lock drag position place"
    for _, tick in ipairs(TRINKET_TICKS) do
        local row = MakeCheck(frame, tick[2], tick[1], nil, tick[3], false)
        row.searchText = row.searchText .. " trinket bar " .. tick[4]
    end
    local choice
    local function Index()
        local saved = EraUI:GetSavedSetting("trinketBarOpen")
        for i, id in ipairs(TRINKET_OPEN) do if id == saved then return i end end
        return 1
    end
    choice = Rows.Choice(frame, "trinketBarOpen", "Open List", {"Hover", "Click"}, function(index)
        if choice.dependencyDisabled then choice:SetChecked(); return end
        local id = TRINKET_OPEN[index] or TRINKET_OPEN[1]
        EraUI:SetSetting("trinketBarOpen", id)
        choice:SetChecked()
        local module = Module()
        if module then module:Refresh() end
        EraUI:Status(id == "hover" and "Trinket Bar: the list opens as you point at a slot."
            or "Trinket Bar: left-click a slot to open the list.")
    end)
    choice.SetChecked = function() Rows.SelectChoice(choice, Index()) end
    choice:HookScript("OnShow", function() choice:SetChecked() end)
    choice.summary = "How the swap list opens."
    choice.searchText = "trinket bar open list hover point click swap"
    -- How the time left is written. A trinket's cooldown is minutes, and
    -- "17:43" is more than anyone reads at a glance, so Short is how it
    -- starts (Squirt, 27 Nov 2026, wanting it the way a cooldown manager
    -- writes it).
    local timeStyle
    local function StyleIndex()
        return EraUI:GetSavedSetting("trinketBarTimeStyle") == "clock" and 2 or 1
    end
    timeStyle = Rows.Choice(frame, "trinketBarTimeStyle", "Time Style", {"Short", "Clock"}, function(index)
        if timeStyle.dependencyDisabled then timeStyle:SetChecked(); return end
        local id = index == 2 and "clock" or "short"
        EraUI:SetSetting("trinketBarTimeStyle", id)
        timeStyle:SetChecked()
        local module = Module()
        if module then module:Refresh() end
        EraUI:Status(id == "clock" and "Trinket Bar: the time reads 17:43."
            or "Trinket Bar: the time reads 18m, then seconds under a minute.")
    end)
    timeStyle.SetChecked = function() Rows.SelectChoice(timeStyle, StyleIndex()) end
    timeStyle:HookScript("OnShow", function() timeStyle:SetChecked() end)
    timeStyle.summary = "How the time left is written."
    timeStyle.searchText = "trinket bar time style short clock minutes seconds countdown"
    local size = Rows.Slider(frame, "trinketBarSize", "Icon Size", {low = 24, high = 56, step = 2,
        format = function(value) return value .. " px" end,
        read = function()
            local value = tonumber(EraUI:GetSavedSetting("trinketBarSize"))
            if not value or value ~= value or math.abs(value) == math.huge then return 36 end
            return value
        end,
        save = function(value)
            EraUI:SetSetting("trinketBarSize", value)
            local module = Module()
            if module then module:Refresh() end
        end})
    size.summary = "How big each slot is."
    size.searchText = "trinket bar icon size bigger smaller pixels big small"
    -- Icons per Row: how wide the swap list is. The open list follows at
    -- once (Modules/TrinketList.lua), in a fight as well.
    local columns = Rows.Slider(frame, "trinketGridColumns", "Icons per Row", {low = 3, high = 8, step = 1,
        read = function() return tonumber(EraUI:GetSavedSetting("trinketGridColumns")) or 6 end,
        save = function(value)
            EraUI:SetSetting("trinketGridColumns", value)
            local module = Module()
            if module then module:Refresh() end
        end})
    columns.summary = "How many icons each row of the swap list holds."
    columns.searchText = "trinket bar swap list grid icons per row columns across wide bags"
    local place = Rows.ButtonRow(frame, "trinketBarPlace", "Reset Position", "Reset", function()
        local module = Module()
        if module then module:ResetPosition() end
        EraUI:Status("Trinket Bar: it's back where it starts.")
    end)
    place.summary = "The bar back where it starts."
    place.searchText = "trinket bar position place reset move back"
    -- Your Sets: a whole line, with the sets panel under it on its page only
    -- (never in search, which lists results instead of rows), as Action Rings
    -- does with Your Rings (Modules/RingRows.lua, TrinketSetList.lua).
    local sets = Rows.Heading(frame, "trinketBarSets", "Your Sets")
    sets.summary = "Save a set of trinkets and put it back on with one click."
    sets.searchText = "trinket trinkets sets set save load wearing gear swap kit name rename delete key keys binding bind"
    sets.wideRow = true
    sets.attachPanel = function()
        local panel = EraUI.TrinketSetList
        if panel and panel.Attach then panel.Attach(frame, sets) end
    end
    sets:HookScript("OnShow", function() if not frame.searching then sets.attachPanel() end end)
    sets:HookScript("OnHide", function()
        local panel = EraUI.TrinketSetList
        if panel and panel.Hide then panel.Hide() end
    end)
end

-- Cast Bar Colour (Casting): Match look, Yellow, Grey, Class or Custom on a
-- whole line (five choices don't fit half of one), applied at once to your
-- own and your pet's cast bar (Look/CastModule.lua). Custom opens the
-- colour picker; Custom Cast Bar Colour, folded under the row until Custom
-- is chosen, opens it again. Cancelling the picker puts back the colour and
-- the choice from before. Greyed while Cast Bars is off.
local CAST_COLOURS = {"auto", "classic", "grey", "class", "custom"}
local CAST_COLOUR_SAID = {auto = "matches the look", classic = "Classic yellow", grey = "light grey", class = "your class colour",
    custom = "your own colour"}
-- RougeUI Inspired's extras and tweaks (Look/UnitRing.lua, Modules/RougeTweaks.lua):
-- ticks, choices, sliders and the power colour's swatch.
local function BuildRougeRows(frame)
    local function Check(key, label, summary, words)
        local row = MakeCheck(frame, label, key, nil, summary, false)
        row.searchText = row.searchText .. " rougeui rouge inspired " .. (words or "")
        return row
    end
    local function Pick(key, label, names, values, summary, fallback)
        local row
        row = Rows.Choice(frame, key, label, names, function(index)
            local before = EraUI:GetSavedSetting(key)
            EraUI:SetSetting(key, values[index])
            row:SetChecked()
            ApplyRouge(key, before)
        end)
        row.searchText = "rougeui rouge inspired " .. string.lower(label) .. " " .. string.lower(table.concat(names, " "))
        row.summary = summary
        row.SetChecked = function()
            local now = EraUI:GetSavedSetting(key)
            local at = fallback or 1
            for i, value in ipairs(values) do if value == now then at = i end end
            Rows.SelectChoice(row, at)
        end
        row:HookScript("OnShow", function() row:SetChecked() end)
        return row
    end
    local function Slide(key, label, low, high, step, default, summary, percent)
        local row = Rows.Slider(frame, key, label, {low = low, high = high, step = step,
            format = percent and function(value) return value .. "%" end or nil,
            read = function()
                local value = tonumber(EraUI:GetSavedSetting(key))
                if not value or value ~= value then return default end
                return math.max(low, math.min(high, value))
            end,
            save = function(value) EraUI:SetSetting(key, value); ApplyRouge(key) end})
        row.searchText = "rougeui rouge inspired " .. string.lower(label)
        row.summary = summary
        return row
    end
    rougeDarkRows.rougeFramesDarkness = Slide("rougeFramesDarkness", "Darkness", 0, 100, 5, 75, "How dark the frame art is. Thick, Asuri and Classic each keep their own.", true)
    -- Each group's row opens and closes its options under it (FOLDS): an
    -- arrow, not a tick, and it switches nothing (Squirt, 29 Dec 2026).
    local function Group(key, label, summary, words)
        local row = Check(key, label, summary, words)
        row.tickBox:Hide(); row.tickFill:Hide(); row.tickMark:Hide()
        local arrow = Rows.Text(row, ">", 15)
        arrow:SetTextColor(Rows.ClassColour())
        arrow:SetPoint("CENTER", row.tickBox, "CENTER", 0, 0)
        local set = row.SetChecked
        row.SetChecked = function(self, value)
            set(self, value)
            self.tickMark:Hide()
            arrow:SetText(value and "v" or ">")
        end
        row:SetChecked(EraUI:GetSavedSetting(key) == true)
        return row
    end
    Group("rougeExtras", "Frame Extras", "Open RougeUI's extras for the frames.", "extras")
    Group("rougeHide", "Hide Elements", "Open the options that hide parts of the game.", "hide")
    Group("rougeButtons", "Action Buttons", "Open the skins and action button options.", "action bar buttons skin")
    Group("rougeAuras", "Aura Tweaks", "Open the tweaks for buffs and debuffs.", "auras buffs")
    Group("rougeMisc", "Misc", "Open the scoreboard, ready check, spell queue and arena options.", "misc")
    -- Frame extras (needs RougeUI Inspired Frames). (Class-coloured Names moved to Class Colours, 30 Dec 2026.)
    Check("rougeFramesOutline", "Class Ring", "A class-coloured ring round a player target's portrait.", "class outline portrait")
    local plate = Pick("rougeFramesPlate", "Plate Colour", {"Dark", "Class"}, {"dark", "class"}, "The name plate dark or class-coloured.")
    plate.searchText = plate.searchText .. " class coloured name plate"
    Pick("rougeFramesYou", "Your Frame", {"Normal", "Elite", "Rare", "Rare Elite"}, {"normal", "elite", "rare", "rareelite"},
        "Your own frame plain, elite or rare.")
    Slide("rougeFramesHealthSize", "Health Size", 8, 16, 1, 12, "How big the health numbers are.")
    Slide("rougeFramesPowerSize", "Power Size", 8, 16, 1, 12, "How big the power numbers are.")
    Pick("rougeFramesFont", "Number Font", {"Game's", "Narrow"}, {"game", "narrow"}, "The numbers' font.")
    rougeDarkRows.rougeFramesPlateDark = Slide("rougeFramesPlateDark", "Plate Darkness", 0, 100, 5, 50, "How dark the Dark name plate is. Thick, Asuri and Classic each keep their own.", true)
    Slide("rougeFramesShieldFade", "Shield", 0, 100, 5, 100, "How solid the faction shield is.", true)
    Check("rougeFramesPowerCustom", "Custom Power Colour", "Power bars in a colour of your own.", "mana bar colour recolour")
    local function PowerRGB() return HexRGB(EraUI:GetSavedSetting("rougeFramesPowerColour"), "0066FF") end
    local swatch
    swatch = Rows.Colour(frame, "rougeFramesPowerColour", "Power Colour", PowerRGB)
    swatch.searchText = "rougeui rouge inspired power colour mana bar picker"
    swatch.summary = "Pick the power bar colour."
    swatch:SetScript("OnClick", function()
        if swatch.dependencyDisabled then return end
        local old = EraUI:GetSavedSetting("rougeFramesPowerColour") or "0066FF"
        local r, g, b = PowerRGB()
        OpenPicker(r, g, b, function() EraUI:SetSetting("rougeFramesPowerColour", PickedHex()); swatch:SetChecked(); ApplyRouge("rougeFramesPowerColour") end,
            function() EraUI:SetSetting("rougeFramesPowerColour", old); swatch:SetChecked(); ApplyRouge("rougeFramesPowerColour") end)
    end)
    Check("rougeFramesCombat", "Combat Swords", "Swords by your target and focus in combat.", "combat indicator")
    Check("rougeFramesTicker", "Energy Ticks", "A spark between energy or mana ticks.", "energy ticker mana tick spark")
    Check("rougeFramesPartyText", "Party Numbers", "Numbers on the Classic party frames.", "party health mana text")
    -- Hide elements.
    Check("rougeHideHitText", "Portrait Combat Text", "Hide the numbers on your and your pet's portrait.", "hide hit indicator")
    Check("rougeHideGroupText", "Raid Group Titles", "Hide the group titles over raid frames.", "hide group raid title")
    Check("rougeHidePetText", "Pet Bar Numbers", "Hide your pet's bar numbers.", "hide pet health mana text")
    Check("rougeHideStance", "Stance Bar", "Hide the game's stance bar.", "hide stance bar forms stealth")
    Check("rougeHideToTDebuffs", "Target of Target Debuffs", "Hide target of target's debuffs.", "hide tot debuffs")
    Check("rougeHideRoleIcons", "Raid Role Icons", "Hide role icons on raid frames.", "hide role icon raid")
    -- Action bars.
    Check("rougeBar", "RougeUI Bar", "The Classic bar, no gryphons, in one dark strip.", "action bar classic stone strip menu bags gryphons")
    Check("rougeLighterCooldowns", "Lighter Cooldowns", "See-through cooldowns, not solid black.", "cooldown gcd global swipe black dark shade")
    Slide("rougeMenuDarkness", "Menu Darkness", 0, 100, 5, 0, "How dark the menu bar's buttons are.", true)
    Check("rougeMenuGrey", "Grey Menu Icons", "The menu buttons in grey.", "menu micro buttons grey white desaturate")
    local skin = Pick("rougeButtonTheme", "Skin", {"Off", "RougeUI", "ModUI", "Minimalist", "Lorti"}, {"none", "roug", "mod", "modern", "lorti"},
        "RougeUI's skins on buttons, bags, cast icons and buffs.")
    skin.searchText = skin.searchText .. " theme button border action bar skin"
    Slide("rougeButtonBrightness", "Brightness", 0, 100, 5, 100, "How light the skin's border is.", true)
    Check("rougeRangeColour", "Range Colours", "Icons red out of range, blue out of mana.", "range indicator out of range mana")
    Check("rougeKeyPress", "Key Press Star", "A spinning star on each press.", "animated keypress snowfall")
    Check("rougeKeyDown", "Cast on Key Down", "Cast as the key goes down.", "key down keypress spells")
    -- Auras.
    Check("rougeAuraTimeGap", "Short Timers", "Buff timers as 30s, no space.", "buff timer space")
    Check("rougeAuraClock", "Clock Timers", "Buff times as 1:23, not 2 m.", "buff timer clock minutes seconds")
    Check("rougeAuraNoFade", "No Blinking", "Buffs stop blinking as they run out.", "buff fade pulse blink")
    Check("rougeAuraHideTimers", "Hide Timers", "No timers under your buffs.", "buff timer omnicc")
    Slide("rougeTargetAuraSize", "Aura Size", 60, 160, 5, 100, "Your target's buffs bigger or smaller.", true)
    Check("rougeDispellable", "Dispellable Buffs", "Purgeable magic marked on an enemy.", "dispel purge magic highlight")
    -- Misc.
    Check("rougeScoreboard", "Class-coloured Scoreboard", "Battleground names in class colour.", "pvp scoreboard")
    Check("rougeAutoReady", "Auto Ready Check", "Accepts ready checks for you.", "ready check raid accept")
    Check("rougeSpellQueue", "Auto Spell Queue", "Spell queue window from your latency.", "spell queue window latency")
    Check("rougeArenaNumbers", "Arena Numbers", "arena1 to arena5 over enemy names in arenas.", "arena nameplate number")
end

local function BuildCastColourRows(frame)
    local choice, swatch
    local function Index()
        local saved = EraUI:GetSavedSetting("castBarColour")
        for i, id in ipairs(CAST_COLOURS) do if id == saved then return i end end
        return 1
    end
    local function RGB() return HexRGB(EraUI:GetSavedSetting("castBarCustomColour"), "C7CCD6") end
    -- The page is laid out again only when the choice changes, not at each
    -- move of the picker.
    local function Save(id, hex)
        local moved = EraUI:GetSavedSetting("castBarColour") ~= id
        EraUI:SetSetting("castBarColour", id)
        if hex then EraUI:SetSetting("castBarCustomColour", hex) end
        choice:SetChecked(); swatch:SetChecked()
        if moved and frame.RefreshFolds then frame:RefreshFolds() end
        local classic = EraUI.Classic or {}
        if classic.RefreshCastColours then classic.RefreshCastColours() end
    end
    local function Pick(before)
        local old = EraUI:GetSavedSetting("castBarCustomColour") or "C7CCD6"
        local r, g, b = RGB()
        OpenPicker(r, g, b, function() Save("custom", PickedHex()) end, function() Save(before, old) end)
    end
    choice = Rows.Choice(frame, "castBarColour", "Cast Bar Colour", {"Match look", "Yellow", "Grey", "Class", "Custom"}, function(index)
        if choice.dependencyDisabled then choice:SetChecked(); return end
        local before, id = CAST_COLOURS[Index()], CAST_COLOURS[index]
        Save(id)
        EraUI:Status("Cast bar colour: " .. CAST_COLOUR_SAID[id] .. ".")
        if id == "custom" then Pick(before) end
    end)
    choice.searchText = "cast bar colour castbar fill yellow grey light class class-coloured custom match look dark mode pet channel"
    choice.summary = "Your own and your pet's cast bar fill."
    choice.SetChecked = function() Rows.SelectChoice(choice, Index()) end
    choice:HookScript("OnShow", function() choice:SetChecked() end)
    swatch = Rows.Colour(frame, "castBarCustomColour", "Custom Cast Bar Colour", RGB)
    swatch.searchText = "custom cast bar colour castbar fill picker pick own"
    swatch.summary = "Pick your cast bar's colour."
    swatch:SetScript("OnClick", function()
        if swatch.dependencyDisabled then return end
        Pick(CAST_COLOURS[Index()])
    end)
end

-- The Stat Tracker (Character & Spells): its switch; its layout and when it
-- shows (choices); its size and, for One line, its stats per line
-- (sliders); the green gains and the title; the
-- names' colour (a choice, Custom's colour folded under it); then a tick for
-- each stat (Modules/StatTracker.lua has them in the same order). All but
-- the switch show only while it's on (SHOWN_WITH), and every change shows at
-- once.
local STAT_TICKS = {
    {"statTrackerStrength", "Strength", "Strength on the panel."},
    {"statTrackerAgility", "Agility", "Agility on the panel."},
    {"statTrackerStamina", "Stamina", "Stamina on the panel."},
    {"statTrackerIntellect", "Intellect", "Intellect on the panel."},
    {"statTrackerSpirit", "Spirit", "Spirit on the panel."},
    {"statTrackerAttackPower", "Attack Power", "Attack power, melee or ranged."},
    {"statTrackerCrit", "Crit", "Melee or ranged crit chance."},
    {"statTrackerHit", "Hit", "Hit bonus from gear and talents."},
    {"statTrackerSpellPower", "Spell Power", "Bonus spell damage."},
    {"statTrackerSpellCrit", "Spell Crit", "Spell crit chance."},
    {"statTrackerArmor", "Armor", "Armour on the panel."},
    {"statTrackerDodge", "Dodge", "Dodge chance."},
    {"statTrackerParry", "Parry", "Parry chance."},
    {"statTrackerBlock", "Block", "Block chance."},
    {"statTrackerSpeed", "Speed", "Run speed, 100% on foot."},
    {"statTrackerDurability", "Durability", "Average durability of your gear."},
}
local STAT_LAYOUTS, STAT_SHOWS = {"list", "line"}, {"always", "combat", "calm"}
local STAT_SHOW_SAID = {always = "shows all the time.", combat = "shows only in a fight.", calm = "shows only out of a fight."}
local function StatChoice(frame, key, label, names, ids, said)
    local row
    local function Index()
        local saved = EraUI:GetSavedSetting(key)
        for i, id in ipairs(ids) do if id == saved then return i end end
        return 1
    end
    row = Rows.Choice(frame, key, label, names, function(index)
        EraUI:SetSetting(key, ids[index])
        row:SetChecked()
        -- Layout greys or frees Stats per Line at once (NEEDS_CHOICE).
        if frame.RefreshDependencies then frame:RefreshDependencies() end
        if EraUI.modules.StatTracker then EraUI.modules.StatTracker:Refresh() end
        EraUI:Status("Stat Tracker: " .. said(ids[index]))
    end)
    row.SetChecked = function() Rows.SelectChoice(row, Index()) end
    row:HookScript("OnShow", function() row:SetChecked() end)
    return row
end
-- Stat Name Colour: Match look, Gold, Class, White or Custom on a whole
-- line, worked as Cast Bar Colour's: Custom opens the colour picker, and
-- Custom Stat Name Colour, folded under the row until Custom is chosen,
-- opens it again; cancelling puts back the colour and the choice from
-- before. Each change shows on the panel at once. Only the names change.
local STAT_NAME_COLOURS = {"auto", "gold", "class", "white", "custom"}
local STAT_NAME_SAID = {auto = "names match the look.", gold = "names in gold.", class = "names in your class colour.",
    white = "names in white.", custom = "names in your own colour."}
local function BuildStatNameRows(frame)
    local choice, swatch
    local function Index()
        local saved = EraUI:GetSavedSetting("statTrackerNameColour")
        for i, id in ipairs(STAT_NAME_COLOURS) do if id == saved then return i end end
        return 1
    end
    local function RGB() return HexRGB(EraUI:GetSavedSetting("statTrackerNameCustomColour"), "FFD100") end
    -- The page is laid out again only when the choice changes, not at each
    -- move of the picker.
    local function Save(id, hex)
        local moved = EraUI:GetSavedSetting("statTrackerNameColour") ~= id
        EraUI:SetSetting("statTrackerNameColour", id)
        if hex then EraUI:SetSetting("statTrackerNameCustomColour", hex) end
        choice:SetChecked(); swatch:SetChecked()
        if moved and frame.RefreshFolds then frame:RefreshFolds() end
        if EraUI.modules.StatTracker then EraUI.modules.StatTracker:Refresh() end
    end
    local function Pick(before)
        local old = EraUI:GetSavedSetting("statTrackerNameCustomColour") or "FFD100"
        local r, g, b = RGB()
        OpenPicker(r, g, b, function() Save("custom", PickedHex()) end, function() Save(before, old) end)
    end
    choice = Rows.Choice(frame, "statTrackerNameColour", "Stat Name Colour", {"Match look", "Gold", "Class", "White", "Custom"}, function(index)
        local before, id = STAT_NAME_COLOURS[Index()], STAT_NAME_COLOURS[index]
        Save(id)
        EraUI:Status("Stat Tracker: " .. STAT_NAME_SAID[id])
        if id == "custom" then Pick(before) end
    end)
    choice.searchText = "stat tracker stats name names words labels colour gold class class-coloured white custom match look dark mode grey"
    choice.summary = "The colour of the stat names."
    choice.SetChecked = function() Rows.SelectChoice(choice, Index()) end
    choice:HookScript("OnShow", function() choice:SetChecked() end)
    swatch = Rows.Colour(frame, "statTrackerNameCustomColour", "Custom Stat Name Colour", RGB)
    swatch.searchText = "stat tracker stats custom name names words labels colour picker pick own"
    swatch.summary = "Pick the colour of the stat names."
    swatch:SetScript("OnClick", function() Pick(STAT_NAME_COLOURS[Index()]) end)
end
local function BuildStatRows(frame)
    local tracker = MakeCheck(frame, "Stat Tracker", "statTracker", nil, "Your stats in a small panel on screen, updating live. Drag it anywhere.", false)
    tracker.searchText = tracker.searchText .. " stats stat panel live attributes offence defence attack power crit hit armor armour dodge speed durability"
    local layout = StatChoice(frame, "statTrackerLayout", "Layout", {"List", "One line"}, STAT_LAYOUTS,
        function(id) return id == "line" and "on one line." or "as a list." end)
    layout.searchText = "stat tracker stats layout list one line bar side by side"
    layout.summary = "A stat a line, or all on one line."
    local show = StatChoice(frame, "statTrackerShow", "Show It", {"Always", "In a fight", "Out of a fight"}, STAT_SHOWS,
        function(id) return STAT_SHOW_SAID[id] end)
    show.searchText = "stat tracker stats show when always in a fight combat out of a fight hide"
    show.summary = "All the time, only in a fight or only out of one."
    -- Panel Size: the panel's scale, live as the slider moves, in either layout.
    local size = Rows.Slider(frame, "statTrackerScale", "Panel Size", {low = 50, high = 150, step = 5, wide = true,
        format = function(value) return value .. "%" end,
        read = function() return tonumber(EraUI:GetSavedSetting("statTrackerScale")) or 100 end,
        save = function(value)
            EraUI:SetSetting("statTrackerScale", value)
            if EraUI.modules.StatTracker then EraUI.modules.StatTracker:Refresh() end
        end})
    size.searchText = "stat tracker stats panel size scale bigger smaller big small one line"
    size.summary = "How big the panel is."
    -- Stats per Line: One line's stats in rows of that many, live as the
    -- slider moves; the top (All) keeps them on one line. Greyed, and not
    -- dragged, while Layout is List (NEEDS_CHOICE).
    local perLine
    perLine = Rows.Slider(frame, "statTrackerPerLine", "Stats per Line", {low = 1, high = #STAT_TICKS, step = 1, wide = true,
        format = function(value) return value >= #STAT_TICKS and "All" or tostring(value) end,
        read = function() return tonumber(EraUI:GetSavedSetting("statTrackerPerLine")) or #STAT_TICKS end,
        save = function(value)
            if perLine.dependencyDisabled then perLine:SetChecked(); return end
            EraUI:SetSetting("statTrackerPerLine", value)
            if EraUI.modules.StatTracker then EraUI.modules.StatTracker:Refresh() end
        end})
    perLine.searchText = "stat tracker stats per line rows row wrap wrapping columns column grid one line bar under each other"
    perLine.summary = "How many stats go on each line of One line."
    local gains = MakeCheck(frame, "Gains in Green", "statTrackerGains", nil, "A stat that goes up shows green, with how much.", false)
    gains.searchText = gains.searchText .. " stat tracker stats green change went up increase highlight"
    local titled = MakeCheck(frame, "Show Title", "statTrackerTitle", nil, "A small Stats title over the list.", false)
    titled.searchText = titled.searchText .. " stat tracker stats heading"
    BuildStatNameRows(frame)
    for _, stat in ipairs(STAT_TICKS) do
        local row = MakeCheck(frame, stat[2], stat[1], nil, stat[3], false)
        row.searchText = row.searchText .. " stat tracker stats"
    end
end

-- Screen & Cursor's cursor effects: each switch with its folded options.
local function BuildCursorRows(frame)
    MakeCheck(frame, "Cursor Ring", "cursorRing", nil, "A ring follows your mouse pointer. Its options show when it's on.", false)
    MakeCheck(frame, "Class-coloured Cursor Ring", "cursorRingClassColour", nil, "Use your class colour for the ring. Off uses white.", false)
    RingSlider(frame, "cursorRingSize", "Ring Diameter", 24, 160, 48)
    RingSlider(frame, "cursorRingThickness", "Ring Thickness", 1, 10, 2)
    MakeCheck(frame, "Cast Progress Ring", "cursorCastRing", nil, "A cursor ring that fills as you cast. Its options show when it's on.", false)
    MakeCheck(frame, "Class-coloured Cast Ring", "cursorCastClassColour", nil, "Use your class colour. Off uses the custom cast ring colour below.", false)
    RingSlider(frame, "cursorCastSize", "Cast Ring Diameter", 24, 200, 60)
    RingSlider(frame, "cursorCastOpacity", "Cast Ring Opacity (%)", 10, 100, 90)
    CursorColour(frame, "cursorCastColour", "cursorCastClassColour", "Custom Cast Ring Colour")
    MakeCheck(frame, "Cursor Trail", "cursorTrail", nil, "A soft trail follows your cursor. Its options show when it's on.", false)
    MakeCheck(frame, "Class-coloured Cursor Trail", "cursorTrailClassColour", nil, "Use your class colour. Off uses the custom trail colour below.", false)
    RingSlider(frame, "cursorTrailSize", "Trail Size", 4, 32, 10)
    RingSlider(frame, "cursorTrailOpacity", "Trail Opacity (%)", 10, 100, 55)
    RingSlider(frame, "cursorTrailLength", "Trail Fade", 10, 60, 25, function(value) return string.format("%.2fs", value / 100) end)
    CursorColour(frame, "cursorTrailColour", "cursorTrailClassColour", "Custom Trail Colour")
end

-- Damage and healing text (the font, which the game reads as you log in, and
-- the size, the game's own world text scale, which applies at once), and the
-- AFK Screen with its options.
local function BuildScreenRows(frame)
    local font = Rows.Font(frame, "damageFont", "Damage Text Font", {fonts = EraUI.CombatFonts or {},
        current = function() return EraUI:CombatFont() end,
        choose = function(choice)
            EraUI:SetSetting("damageFont", choice.key); EraUI:ApplyCombatFont()
            frame.checks.damageFont:SetChecked()
            if frame.checks.damageTextScale then frame.checks.damageTextScale:SetChecked() end
            if frame.RefreshTags then frame:RefreshTags() end
            EraUI:Status("Damage text font: " .. choice.name .. ". Log out and back in to apply.")
        end})
    font.searchText = "damage healing combat text numbers font pepsi"
    font.summary = "The font of the damage numbers."
    local showFont = font.SetChecked
    -- A new font waits for a log out: the row says so.
    font.SetChecked = function()
        showFont()
        font.logoutPending = EraUI.CombatFontWaiting ~= nil and EraUI:CombatFontWaiting() == true
    end
    local limits = EraUI.COMBAT_TEXT_SCALE or {min = 50, max = 250}
    local scale = Rows.Slider(frame, "damageTextScale", "Damage Text Size", {low = limits.min, high = limits.max, step = 5, wide = true,
        read = function() return EraUI.CombatTextScale and EraUI:CombatTextScale() end,
        save = function(value) EraUI:SetCombatTextScale(value) end,
        format = function(value) return string.format("%.2fx", value / 100) end,
        -- A number in your damage font, bigger or smaller with the size.
        after = function(row, value)
            if not row.preview then return end
            row.preview:SetShown(value ~= nil)
            if value then
                Rows.UseFont(row.preview, EraUI:CombatFont(), math.floor(10 + (value / 100 - .5) * 11 + .5))
                row.preview:SetText("1234")
            end
        end})
    local preview = scale:CreateFontString(nil, "OVERLAY")
    preview:SetPoint("LEFT", scale.slider, "RIGHT", 16, 0)
    preview:SetJustifyH("LEFT")
    preview:SetTextColor(1, 1, 1)
    scale.preview = preview
    scale.searchText = "damage healing combat text numbers size scale"
    scale.summary = "The size of the damage numbers."
    -- AFK Screen and its options. Coming soon, it is one "coming soon" row with its
    -- options kept out of the window.
    local afkSoon = ComingSoon("afkScreen")
    MakeCheck(frame, "AFK Screen", "afkScreen", nil, "Fades the interface while you are AFK and shows your character." .. (afkSoon and "" or " Try /era afk."), afkSoon)
    if not afkSoon then
        MakeCheck(frame, "Show Zone", "afkShowZone", nil, "Show your zone and subzone.", false)
        MakeCheck(frame, "Show Guild", "afkShowGuild", nil, "Show your guild name under your level.", false)
        MakeCheck(frame, "Show Date", "afkShowDate", nil, "Show today's date.", false)
        MakeCheck(frame, "Class Quote", "afkShowQuote", nil, "A famous Classic line for your class.", false)
        MakeCheck(frame, "24-Hour Clock", "afk24Hour", nil, "Show local time as 15:07. Off shows 3:07 PM.", false)
        MakeCheck(frame, "Zoom In", "afkZoom", nil, "Gently zoom in on your character. Your zoom returns afterwards.", false)
        MakeCheck(frame, "Faster Camera", "afkCameraNormal", nil, "Circle once a minute. Off circles every two minutes.", false)
        MakeCheck(frame, "Circle Right", "afkTurnRight", nil, "Circle the camera to the right. Off circles to the left.", false)
    end
end

-- Screen & Cursor > Mini-games (Modules/MiniGames.lua): the game that opens
-- as you take off on a flight path (Off, Whack or Azeroth Blast, a whole
-- line), a Play row for each game (it closes /era and opens the game now)
-- and Mini-game Sounds. Whack is named for your faction (Whack-a-Gnome for
-- the Horde, Whack-a-Peon for the Alliance).
local MINI_FLIGHT = {"off", "whack", "blast"}
local MINI_ROWS = {{"whack", "miniGameWhack", "Stages, golden heads and boss peons.",
    "mini games minigames whack gnome peon heads holes bonk play stages boss"},
    {"blast", "miniGameBlast", "Levels, bosses, coins and power-ups.",
    "mini games minigames azeroth blast match three puzzle pieces races specials play levels boss coins power-ups"}}
-- Mini-game Progress: Reset starts both games' levels again (the shared
-- prompt, which refuses a fight); its line says where each game is.
local function MiniGameResetRow(frame)
    local function Summary()
        local games = EraUI.MiniGames
        local progress = games and games.Progress
        if not (progress and progress.Summary) then return "Mini-games are not available." end
        local ok, text = pcall(progress.Summary, progress)
        return ok and text or "Mini-games are not available."
    end
    local row
    row = Rows.ButtonRow(frame, "miniGameReset", "Mini-game Progress", "Reset", function()
        EraUI:AskReset({title = "Reset Mini-game Progress",
            question = "Start Whack and Azeroth Blast again from the first level? Coins, power-ups and unlocks go too. Best scores stay.",
            combat = "Finish combat before resetting mini-game progress.",
            run = function()
                local games = EraUI.MiniGames
                if not (games and games.Progress) then EraUI:Print("Mini-games are not available."); return end
                games.Progress:Reset()
                EraUI:Status("Mini-game progress reset.")
                row.summary = Summary()
            end})
    end)
    row.summary = Summary()
    row.searchText = "mini games minigames progress reset levels coins stages start again"
    row.helpText = function() return settingHelp.miniGameReset .. " " .. Summary() end
    row:HookScript("OnShow", function() row.summary = Summary() end)
    return row
end
local function BuildMiniGameRows(frame)
    local function Name(id)
        local games = EraUI.MiniGames
        return games and games.Title and games:Title(id) or (id == "whack" and "Whack-a-Gnome" or "Azeroth Blast")
    end
    local flight
    local function Index()
        local saved = EraUI:GetSavedSetting("miniGameFlight")
        for i, id in ipairs(MINI_FLIGHT) do if id == saved then return i end end
        return 1
    end
    flight = Rows.Choice(frame, "miniGameFlight", "On a Flight Path", {"Off", Name("whack"), Name("blast")}, function(index)
        local id = MINI_FLIGHT[index]
        EraUI:SetSetting("miniGameFlight", id)
        flight:SetChecked()
        local games = EraUI.MiniGames
        if games and games.Refresh then games:Refresh() end
        EraUI:Status(id == "off" and "Mini-games: nothing opens on a flight path."
            or ("Mini-games: " .. Name(id) .. " opens on your next flight path."))
    end)
    flight.searchText = "mini games minigames game flight path flying taxi fly whack gnome peon azeroth blast off"
    flight.summary = "The mini-game that opens on a flight path."
    flight.SetChecked = function() Rows.SelectChoice(flight, Index()) end
    flight:HookScript("OnShow", function() flight:SetChecked() end)
    for _, info in ipairs(MINI_ROWS) do
        local id = info[1]
        local row = Rows.ButtonRow(frame, info[2], Name(id), "Play", function()
            local games = EraUI.MiniGames
            if not (games and games.ready) then EraUI:Print("Mini-games are not available."); return end
            if games:Open(id, "command") then frame:Hide() end
        end)
        row.summary, row.searchText = info[3], info[4]
    end
    local sounds = MakeCheck(frame, "Mini-game Sounds", "miniGameSounds", nil, "Sounds and voices in the mini-games.", false)
    sounds.searchText = sounds.searchText .. " mini games minigames sound sounds bonk pop quiet mute"
    MiniGameResetRow(frame)
end

-- More from Squirt: the author's other addons, whether you have them, and
-- a way to open each one or copy its link (an addon can't open a web page).
local MORE = {
    {key = "moreFECM", name = "Forever Enhanced Cooldown Manager", addon = "ForeverEnhancedCooldownManager",
        slash = "FECM", command = "/ccm", icon = "Interface\\AddOns\\EraUI\\Media\\FECMIcon.tga",
        search = "fecm ccm cooldown manager bars cast bar layout",
        about = "Cooldown, buff and cast bars round your Personal Resource Display, and a fresh look for Blizzard's Cooldown Manager.",
        curseforge = "https://www.curseforge.com/wow/addons/forever-enhanced-cooldown-manager",
        github = "https://github.com/squirtwow/ForeverEnhancedCooldownManager"},
    {key = "moreFEC", name = "Forever Enhanced Cursor", addon = "ForeverEnhancedCursor",
        slash = "FECURSOR", command = "/fec", icon = "Interface\\AddOns\\EraUI\\Media\\FECIcon.tga",
        search = "fec cursor trail rings ring marker mouse pointer",
        about = "Trail, rings and a marker for your cursor.",
        curseforge = "https://www.curseforge.com/wow/addons/forever-enhanced-cursor",
        github = "https://github.com/squirtwow/ForeverEnhancedCursor"},
    {key = "moreFECP", name = "Forever Enhanced Cooldown Pulse", addon = "ForeverEnhancedCooldownPulse",
        slash = "FECP", command = "/fecp", icon = "Interface\\AddOns\\EraUI\\Media\\FECPIcon.tga",
        search = "fecp cooldown pulse ready flash",
        about = "The cooldown pulse on its own.",
        curseforge = "https://www.curseforge.com/wow/addons/forever-enhanced-cooldown-pulse",
        github = "https://github.com/squirtwow/ForeverEnhancedCooldownPulse"},
}
local function MoreRow(frame, info)
    local row = Rows.More(frame, info.key, info)
    row.searchText = string.lower("more addons squirt " .. info.name .. " " .. info.search)
    row.summary = info.about
    local function Copy(url)
        if EraUI.Classic and EraUI.Classic.CopyLink then
            EraUI.Classic.CopyLink(info.name .. "\n\nPaste it into your browser. On CurseForge, Install opens the CurseForge app.", url)
        end
    end
    row.open:SetScript("OnClick", function()
        local run = SlashCmdList and SlashCmdList[info.slash]
        if run then frame:Hide(); run("") end
    end)
    row.getIt:SetScript("OnClick", function() Copy(info.curseforge) end)
    row.github:SetScript("OnClick", function() Copy(info.github) end)
    row.SetChecked = function()
        local loaded = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(info.addon)
        local links = info.curseforge ~= nil and not loaded
        row.open:SetShown(loaded and true or false)
        row.getIt:SetShown(links)
        row.github:SetShown(links)
        -- The name and state line stop 12 short of the leftmost button
        -- (or of the row's end, with none).
        local edge = loaded and row.open or links and row.getIt
        if edge then
            row.text:SetPoint("RIGHT", edge, "LEFT", -12, 0)
            row.state:SetPoint("RIGHT", edge, "LEFT", -12, 0)
        else
            row.text:SetPoint("RIGHT", row, "RIGHT", -12, 0)
            row.state:SetPoint("RIGHT", row, "RIGHT", -12, 0)
        end
        row.state:SetText(loaded and ("Installed. Type " .. info.command .. ", or click Open.")
            or links and "Get it on CurseForge or GitHub: click one for its link."
            or "Coming soon to CurseForge and GitHub.")
    end
    row:SetChecked()
end

-- The reward profile's description: how to switch, then the three stats its
-- weights count most ("Arms weighs damage per second, strength and hit
-- rating most."). QuestTools' whole list would run past the footer.
local function ProfileHelp()
    local how = "Click: next profile. Right-click: previous."
    local quest = EraUI.modules.QuestTools
    local text = quest and quest.ProfileDescription and quest:ProfileDescription()
    if type(text) ~= "string" then return how end
    local name = text:match("^(.-)%s*\226\128\148")
    local stats = {}
    for stat, value in text:gmatch("\n([%a ]+): ([%d%.]+)") do stats[#stats + 1] = {stat, tonumber(value) or 0} end
    if not name or name == "" or #stats == 0 then return how end
    table.sort(stats, function(a, b)
        if a[2] ~= b[2] then return a[2] > b[2] end
        return a[1] < b[1]
    end)
    local top = {}
    for i = 1, math.min(3, #stats) do top[i] = stats[i][1] end
    local list = #top == 1 and top[1] or (table.concat(top, ", ", 1, #top - 1) .. " and " .. top[#top])
    return how .. " " .. name .. " weighs " .. list .. " most."
end

-- Your class's tab: reminders, class tools, resource bars and timers. Each
-- row shows only for the classes it is for (classAllowed).
local function BuildClassRows(frame, className, classToken)
    local melee = {ROGUE=true, DRUID=true, WARRIOR=true, PALADIN=true, SHAMAN=true, HUNTER=true}
    local mana = {HUNTER=true, MAGE=true, PRIEST=true, WARLOCK=true, PALADIN=true, SHAMAN=true}
    local ranged = {HUNTER=true, ROGUE=true, WARRIOR=true, MAGE=true, PRIEST=true, WARLOCK=true}
    local checks = frame.checks
    MakeCheck(frame, "Floating Combo Points", "floatingComboPoints", nil, "Hover orbs for controls. Right-click + to unlock; left-click to lock. Reload to enable.", false)
    MakeCheck(frame, "Red Combo Points", "comboPointRed", nil, "Draw the combo point orbs red instead of gold. Applies immediately.", false)
    MakeCheck(frame, "Energy Bar", "energyBar", nil, "Floating energy and current value. Hover + to move or resize. Applies immediately.", false)
    checks.energyBar.classAllowed = classToken == "ROGUE"
    checks.floatingComboPoints.classAllowed = classToken == "ROGUE" or classToken == "DRUID"
    checks.comboPointRed.classAllowed = classToken == "ROGUE" or classToken == "DRUID"
    MakeCheck(frame, "Swing Timer", "swingTimer", nil, "Main-hand and off-hand swings. Hover + to move or resize. Applies immediately.", false)
    checks.swingTimer.classAllowed = melee[classToken] or false
    MakeCheck(frame, "Rage Bar", "rageBar", nil, "Floating rage and current value. Hover + to move or resize.", false)
    checks.rageBar.classAllowed = classToken == "WARRIOR"
    MakeCheck(frame, "Mana Bar", "manaBar", nil, "Floating mana and current value. Hover + to move or resize.", false)
    checks.manaBar.classAllowed = mana[classToken] or false
    MakeCheck(frame, "Resource Bar", "druidResourceBar", nil, "Mana, cat energy or bear rage. Switches automatically with your form.", false)
    checks.druidResourceBar.classAllowed = classToken == "DRUID"
    MakeCheck(frame, "Ranged Swing Timer", "rangedSwingTimer", nil, "Ranged attacks and wands. Equip a ranged weapon. Hover + to move or resize.", false)
    checks.rangedSwingTimer.classAllowed = ranged[classToken] or false
    for _, entry in ipairs({
        {"hunterFeed", "Pet Feeding", "HUNTER", "A feeding button when your pet is unhappy, and how long Feed Pet lasts."},
        {"mageSupplies", "Conjuring Suggestions", "MAGE", "The food and water to conjure for your target's level."},
        {"mageAutoTrade", "Auto-fill Trade", "MAGE", "Full stacks of conjured food and water put in trade for you."},
        {"roguePoisons", "Poison Supplies", "ROGUE", "Poison vendor quantities, material purchases, crafting and Flash Powder."},
    }) do
        MakeCheck(frame, entry[2], entry[1], nil, entry[4], false)
        checks[entry[1]].classAllowed = classToken == entry[3]
    end
    -- Rogue poisons are one of these alerts (POISON!), so "poison" finds it.
    MakeCheck(frame, "Class Reminders & Buffs", "classReminders", nil, "Big on-screen alerts when a class buff, pet, poison or supply is missing.", false)
    checks.classReminders.classAllowed = true
    local reminders = checks.classReminders
    local module = EraUI.modules.ClassReminders
    if module then
        module.settingsFrame = frame
        module.settingsAnchor = reminders
        -- Its options box opens under it on the class tab (Core/SettingsNav.lua ShowItems).
        reminders.attachPanel = function() module:AttachOptions(frame, reminders) end
        reminders:HookScript("OnShow", function() if not frame.searching then reminders.attachPanel() end end)
        reminders:HookScript("OnHide", function() module:HideOptions() end)
        reminders:HookScript("OnClick", function() module:UpdateOptionsState() end)
    end
    -- Class tools: hunters' and mages' options open under a heading; a
    -- rogue's open in their own window; reminder-only classes have their full
    -- controls under Class Reminders & Buffs already.
    local toolsModule = EraUI.modules.ClassTools and EraUI.modules.ClassTools:ActiveModule()
    local inline = not not (toolsModule and toolsModule.Attach and toolsModule ~= EraUI.modules.ClassReminders)
    local tools
    if inline then
        tools = Rows.Heading(frame, "classTools", classToken == "HUNTER" and "Pet Feeding Options" or "Conjuring & Trade Options")
        tools.summary = classToken == "HUNTER" and "Which foods your pet may eat, and moving its feeding button. They're in the box below."
            or "Conjure food and water, and choose how many stacks to offer in trade. They're in the box below."
        -- A whole line, so its options box spans the page under it in two
        -- columns (Modules/ClassTools.lua) instead of leaving half of it empty.
        tools.wideRow = true
        tools.attachPanel = function()
            local active = EraUI.modules.ClassTools and EraUI.modules.ClassTools:ActiveModule()
            if active and active.Attach and active ~= EraUI.modules.ClassReminders then
                active.settingsFrame = frame
                active.settingsAnchor = tools
                active:Attach(frame, tools)
            end
        end
        tools:HookScript("OnShow", function() if not frame.searching then tools.attachPanel() end end)
    else
        tools = Rows.Link(frame, "classTools", "Configure " .. (className or "Class") .. " Tools", function()
            if EraUI.modules.ClassTools then EraUI.modules.ClassTools:Open() end
        end)
        tools.summary = classToken == "ROGUE" and "Opens the Poison Supplies window: set how many poisons you want, then Buy and Craft at a poison vendor."
            or "Opens your class tools in their own window."
    end
    tools:HookScript("OnHide", function()
        local active = EraUI.modules.ClassTools and EraUI.modules.ClassTools:ActiveModule()
        if active and active.HidePanel then active:HidePanel() end
    end)
    local hasControls = melee[classToken] or mana[classToken]
    tools.classAllowed = not not (hasControls and toolsModule and toolsModule ~= EraUI.modules.ClassReminders)
    -- Each class's own tool words, so a hunter's "poison" finds nothing here.
    tools.searchText = "class tools options " .. (({HUNTER = "pet feeding food",
        MAGE = "conjure conjuring food water trade", ROGUE = "poison supplies flash powder"})[classToken] or "")
    -- The reward profile, right after Highlight Reward Upgrades: click for
    -- the next profile, right-click for the one before.
    local profile
    profile = Rows.Link(frame, "rewardProfile", "Reward Profile", function(_, button)
        local quest = EraUI.modules.QuestTools
        if quest then quest:CycleProfile(button == "RightButton" and -1 or 1); profile:SetChecked() end
    end)
    profile:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    profile.searchText = "reward profile specialization stats upgrades"
    profile.summary = "Click: next profile. Right-click: previous."
    profile.helpText = ProfileHelp
    profile.SetChecked = function()
        local quest = EraUI.modules.QuestTools
        profile.text:SetText("Reward Profile: " .. (quest and quest:Profile()[1] or "Loading"))
    end
    profile:HookScript("OnShow", profile.SetChecked)
end

local function RefreshDependencies(self)
    -- Every option up the chain counts: Aura Shadows is greyed while Dark
    -- Mode is off even with Dark Aura Borders still ticked.
    for key in pairs(DEPENDS) do
        local row = self.checks[key]
        if row then
            local enabled = MissingParent(key) == nil
            row.dependencyDisabled = not enabled
            Rows.SetGreyed(row, not enabled or row.handedOver == true)
            -- A greyed slider (Square Size) isn't dragged either.
            if row.slider then row.slider:EnableMouse(enabled) end
        end
    end
    -- Waiting on another option's choice: greyed, its slider not dragged.
    for key, need in pairs(NEEDS_CHOICE) do
        local row = self.checks[key]
        if row then
            local waiting = EraUI:GetSavedSetting(need[1]) ~= need[2]
            row.dependencyDisabled = waiting
            Rows.SetGreyed(row, waiting)
            if row.slider then row.slider:EnableMouse(not waiting) end
        end
    end
    -- Handed over: only a change of state touches the row, so without the
    -- other addon nothing here runs.
    for key, note in pairs(HANDED_OVER) do
        local row = self.checks[key]
        local over = HandedOver(key)
        if row and over ~= (row.handedOver == true) then
            row.handedOver = over
            Rows.SetGreyed(row, over or row.dependencyDisabled == true)
            Rows.SetNote(row, over and note or nil)
        end
    end
end

local function RefreshCastDependencies(self)
    self:RefreshDependencies()
    if EraUI.modules.ClassAccents then EraUI.modules.ClassAccents:Refresh() end
end

local function Pending(frame)
    local labels = {}
    for key in pairs(reloadSettings) do
        if (EraUI:GetSavedSetting(key) and true or false) ~= frame.loadedSettings[key] then
            labels[#labels + 1] = key == "darkMode" and "Appearance" or (frame.checks[key] and frame.checks[key].labelText or key)
        end
    end
    local tracker = EraUI.modules.QuestTrackerChoice
    if tracker and tracker:NeedsReload() then labels[#labels + 1] = "Questie tracker" end
    table.sort(labels)
    return labels
end

-- Setup walkthrough -----------------------------------------------------------

-- The setup uses the same rows and callbacks as the regular window. Only
-- navigation and placement change; there is one settings implementation.
local function SetupButton(frame, label, x, width)
    local button = CreateFrame("Button", nil, frame, "BackdropTemplate")
    button:SetSize(width, 32)
    button:SetPoint("BOTTOMRIGHT", x, 20)
    button:SetBackdrop(Rows.BACKDROP)
    local r, g, b = Rows.ClassColour()
    button:SetBackdropColor(r * .22, g * .22, b * .22, 1)
    button:SetBackdropBorderColor(r, g, b, 1)
    button.label = Rows.Text(button, label, 14)
    button.label:SetPoint("CENTER")
    button:Hide()
    return button
end

-- The big choice boxes of the setup pages (presets and quest tracker).
local function Choice(frame, label, description, column, callback)
    local button = SetupButton(frame, label, -24, 330)
    button:ClearAllPoints()
    button:SetSize(330, 112)
    button.label:ClearAllPoints()
    button.label:SetPoint("TOPLEFT", 18, -18)
    local detail = Rows.Text(button, description, 13, true)
    detail:SetPoint("TOPLEFT", 18, -46); detail:SetWidth(292)
    button.detail = detail
    button:SetScript("OnClick", callback)
    button.column = column
    return button
end
local function PlaceChoice(frame, button)
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", frame, "TOPLEFT", (frame.setupMode and 30 or Nav.PAGE_LEFT) + button.column * 366, -156)
end
local function PaintChoice(button, selected, name)
    local r, g, b = Rows.ClassColour()
    if selected then
        button:SetBackdropColor(r * .26, g * .26, b * .26, 1)
        button:SetBackdropBorderColor(r, g, b, 1)
        button.label:SetTextColor(r, g, b, 1)
    else
        button:SetBackdropColor(.075, .078, .085, 1)
        button:SetBackdropBorderColor(.25, .27, .3, 1)
        button.label:SetTextColor(.7, .72, .76, 1)
    end
    button.label:SetText((selected and "Selected: " or "") .. name)
end

-- The walkthrough's quality-of-life pages, one per tab. Reload-only looks
-- stay out (Classic Chat Dragging is the exception: its tab handlers need a
-- reload), and the damage text rows have their own page. Options whose tab
-- has no page here join a related one (Show All Spell Ranks joins Action
-- Bars, Tooltip IDs the chat link tooltips); Class-coloured Chat Names is on
-- the style page, so it joins Chat & Names only when that page is skipped.
local WALKTHROUGH = {
    {tab = "actionBars", add = {{after = "hideMacroText", key = "showAllSpellRanks"}}},
    {tab = "map"},
    {tab = "quests"},
    {tab = "bags"},
    {tab = "chat", add = {{after = "hideSecondaryNamesTooltips", key = "classColors", qolOnly = true}, {after = "linkToggle", key = "tooltipIDs"}}},
    {tab = "group"},
    {tab = "screen"},
}
-- First page: how EraUI is used. The Classic look gets the style page (and,
-- with Questie installed, the tracker page); quality-of-life choices get the
-- walkthrough pages above. A preset only switches the Classic look.
local PRESETS = {
    {id = "classicqol", name = "Classic + Quality of Life", look = "classic", detail = "The 2004 look, plus your choice of Quality of Life options. Recommended."},
    {id = "classic", name = "Classic look only", look = "classic", detail = "The 2004 look. Your Quality of Life options stay as they are."},
    {id = "qol", name = "Quality of Life only", look = "qol", detail = "Keep Blizzard's modern interface and pick Quality of Life options."},
}
-- Left out of the walkthrough's option pages (Update Notice never was on
-- one; the mini-games are a pastime, found on their own sub-tab; Action
-- Rings needs keys set and rings made, found on its own sub-tab too).
local function LeftOut(key)
    return (reloadSettings[key] and key ~= "classicChatDragging") or key == "damageFont" or key == "damageTextScale"
        or key == "updateCheck" or key:find("^miniGame") ~= nil or key:find("^actionRing") ~= nil
end
local function WalkthroughItems(frame, walk)
    local extra = {}
    for _, add in ipairs(walk.add or {}) do
        if not add.qolOnly or frame.setupPreset == "qol" then extra[add.after] = add.key end
    end
    -- An option waiting on a look left out here can't be switched on here
    -- either (Show Gryphons with the Action Bars look off), so it waits too.
    return frame:PageItems(TAB[walk.tab], "all", function(key)
        local missing = MissingParent(key)
        return LeftOut(key) or (missing ~= nil and LeftOut(missing))
    end, extra)
end
local function SetupPages(frame)
    local pages = {"preset"}
    if frame.setupPreset ~= "qol" then
        pages[#pages + 1] = "style"
        -- Only the Classic tracker competes with Questie's own.
        if frame.trackerStep then pages[#pages + 1] = "tracker" end
    end
    -- The damage and healing text font, for every preset.
    if frame.checks.damageFont then pages[#pages + 1] = "font" end
    if frame.setupPreset ~= "classic" then
        for index = 1, #WALKTHROUGH do pages[#pages + 1] = index end
    end
    pages[#pages + 1] = "final"
    return pages
end
local function RenderPresets(frame, shown)
    for i, button in ipairs(frame.presetChoices) do
        button:ClearAllPoints(); button:SetPoint("TOPLEFT", frame, "TOPLEFT", 30 + (i - 1) * 250, -156); button:SetShown(shown)
        local selected = frame.setupPreset == PRESETS[i].id
        PaintChoice(button, selected, PRESETS[i].name)
        -- These boxes are too narrow for a "Selected:" prefix; a tag shows it.
        button.label:SetText(PRESETS[i].name)
        button.tag:SetTextColor(Rows.ClassColour()); button.tag:SetShown(selected)
    end
end
local function RenderTracker(frame, shown)
    local tracker = EraUI.modules.QuestTrackerChoice
    local current = tracker and tracker:CurrentChoice() or ""
    for i, button in ipairs(frame.trackerChoices) do
        PlaceChoice(frame, button); button:SetShown(shown)
        PaintChoice(button, current == (i == 1 and "classic" or "questie"), i == 1 and "Classic Tracker" or "Questie Tracker")
    end
end
-- A preset changes many saved settings at once; the reused rows must show
-- the saved state again before any page displays them.
local function SyncChecks(frame)
    for key, check in pairs(frame.checks) do check:SetChecked(not check.unavailable and Saved(key)) end
end
local function Summary(frame, text, y)
    frame.setupSummary:SetText(text)
    frame.setupSummary:ClearAllPoints()
    frame.setupSummary:SetPoint("TOPLEFT", frame, "TOPLEFT", 30, y)
    frame.setupSummary:Show()
end

local function RenderSetup(self)
    local pages = SetupPages(self)
    self.setupPage = math.max(1, math.min(self.setupPage or 1, #pages))
    local page = pages[self.setupPage]
    local final = page == "final"
    self.walkEntries = nil
    RenderPresets(self, false); RenderTracker(self, false); self.setupSummary:Hide(); self.fontQuestion:Hide()
    self.sectionAbout:SetText("")
    self:SetNavShown(false)
    if page == "preset" then
        self:ShowItems({}, true)
        self.sectionTitle:SetText("How do you want EraUI?")
        Summary(self, "Choose a starting point. You can change any option later, or switch preset from /era.", -128)
        RenderPresets(self, true)
    elseif page == "style" then
        -- All of Appearance: the style, Dark Mode and class colours.
        self.sectionTitle:SetText("Choose your style"); self.sectionAbout:SetText(self.categories[TAB.appearance].about)
        self.walkEntries = function() return self:PageItems(TAB.appearance, "all", function(key) return key == "presets" end) end
        self:ShowItems(self.walkEntries(), true)
    elseif page == "tracker" then
        self:ShowItems({}, true)
        self.sectionTitle:SetText("Quest tracker")
        Summary(self, "Questie is installed. Only one quest tracker can show at a time. Which would you like?", -128)
        RenderTracker(self, true)
    elseif page == "font" then
        self.sectionTitle:SetText("Damage & healing text")
        Summary(self, "Pick the font and size of the damage and healing numbers over your targets.", -128)
        local font, scale = self.checks.damageFont, self.checks.damageTextScale
        font:SetChecked(); scale:SetChecked()
        self:ShowItems({{rows = {font}, depth = {}, wide = true}, {rows = {scale}, depth = {}, wide = true}}, true)
    elseif not final then
        local walk = WALKTHROUGH[page]
        local cat = self.categories[TAB[walk.tab]]
        self.sectionTitle:SetText(cat.name); self.sectionAbout:SetText(cat.about)
        self.walkEntries = function() return WalkthroughItems(self, walk) end
        self:ShowItems(self.walkEntries(), true)
    else
        self:ShowItems({}, true)
        self.sectionTitle:SetText("You're ready")
        local pending = Pending(self)
        self.setupNeedsReload = #pending > 0
        local message = "All saved. The rest of the settings are here when you want them.\n\nCasting: the advanced cast bar, its ticks and latency.\n"
            .. (self.className or "Your class") .. ": resource bars and class tools.\nEvery other option has its own tab, and Search finds any of them.\n\n/era opens this window any time."
        if #pending > 0 then
            message = message .. "\n\nReload to apply these changes, then settings will open:\n\n" .. table.concat(pending, ", ")
        else message = message .. "\n\nNo reload needed. Continue to explore the settings." end
        -- A new damage font only shows after logging out and back in: asked
        -- about below, or noted once put off.
        local waiting = EraUI.CombatFontWaiting and EraUI:CombatFontWaiting()
        if waiting and self.fontLater then
            message = message .. "\n\nYour new damage font shows next time you log in."
        end
        Summary(self, message, -156)
        if waiting and not self.fontLater then self.fontQuestion:Show(); self.PlaceLogout(true) end
    end
    self.setupNext.label:SetText(final and (self.setupNeedsReload and "Reload & explore" or "Explore settings") or "Next >")
    self.setupNext:Show()
    self.setupBack:Show()
    self.setupProgress:SetText(final and "FINISH" or page == "preset" and "START" or page == "style" and "APPEARANCE"
        or page == "tracker" and "QUEST TRACKER" or page == "font" and "DAMAGE TEXT" or ("OPTIONS  " .. page .. " / " .. #WALKTHROUGH))
    self.setupProgress:Show(); UpdateReloadHint(self)
end

local function SetSetupMode(self, enabled)
    self:ResetSearch()
    Tour.End(self)
    if enabled then Tour.HideWelcome(self) end
    self:ClearRowFocus()
    self.setupMode = enabled
    self:SetNavShown(not enabled)
    self:SetWidth(enabled and 800 or Nav.WINDOW_WIDTH)
    self:SetScale(math.min(1, math.max(.1, (UIParent:GetWidth() - 32) / self:GetWidth()), math.max(.1, (UIParent:GetHeight() - 32) / 650)))
    self.sectionTitle:ClearAllPoints()
    self.sectionTitle:SetPoint("TOPLEFT", self, "TOPLEFT", enabled and 30 or Nav.PAGE_LEFT, enabled and -84 or -26)
    self.sectionAbout:ClearAllPoints()
    self.sectionAbout:SetPoint("TOPLEFT", self, "TOPLEFT", enabled and 30 or Nav.PAGE_LEFT, enabled and -114 or -58)
    if enabled then
        self.settingsScroll:ClearAllPoints()
        self.settingsScroll:SetPoint("TOPLEFT", self, "TOPLEFT", 30, -148)
        self.settingsScroll:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -40, Nav.VIEW_BOTTOM)
    end
    self:ShowRowHelp(nil)
    self:RefreshTags()
    Tour.RefreshNews(self)
    if enabled then
        local tracker = EraUI.modules.QuestTrackerChoice
        self.trackerStep = tracker and tracker:QuestieInstalled() or false
        -- Start on the preset that matches the current look. A Custom look
        -- selects nothing: only a click applies a preset.
        local current = EraUI.Presets and EraUI.Presets:Current()
        self.setupPreset = current == "qol" and "qol" or current == "classic" and "classicqol" or nil
        self.setupPage = 1; self.fontLater = nil
        self:RenderSetup()
    else
        self.walkEntries = nil
        RenderPresets(self, false); RenderTracker(self, false)
        -- The log out question belongs to setup; its OnHide takes the button too.
        self.setupSummary:Hide(); self.setupProgress:Hide(); self.setupNext:Hide(); self.setupBack:Hide(); self.fontQuestion:Hide()
        self:SelectCategory(self.selectedCategory or 1)
        UpdateReloadHint(self)
    end
end

-- Marks setup done, with settings to open once the UI next loads.
local function SaveSetupDone()
    if EraUI.Classic and EraUI.Classic.db then
        if EraUI.Classic.CompleteCharacterSetup then EraUI.Classic.CompleteCharacterSetup() end
        EraUI.Classic.db.erauiSetupComplete = true
        EraUI.Classic.MirrorSave()
    end
    EraUIClassicCharDB = EraUIClassicCharDB or {}
    EraUIClassicCharDB.onboarding = EraUIClassicCharDB.onboarding or {}
    EraUIClassicCharDB.onboarding.exploreSettings = true
    EraUIClassicCharDB.onboarding.discoverTabs = {[TAB.class] = true, [TAB.casting] = true}
    EraUIClassicCharDB.onboarding.discoveryHintsVersion = HINTS_VERSION
    if EraUI.SaveCharOnboarding then EraUI.SaveCharOnboarding() end
end
local function FinishSetup(frame, reloadNow)
    if reloadNow and InCombatLockdown() then frame.reloadHint:SetText("Finish combat before reloading."); return end
    SaveSetupDone()
    -- Keep the click path direct: do not rebuild/hide the settings window
    -- before the client receives the reload request.
    if reloadNow then ReloadUI(); return end
    frame:SetSetupMode(false)
    frame.selectedCategory = 1
    frame:SelectCategory(1)
    frame:Show()
    EraUIClassicCharDB.onboarding.exploreSettings = nil
    if EraUI.SaveCharOnboarding then EraUI.SaveCharOnboarding() end
    EraUI:Print("Casting and your class tab have more. /era opens settings any time.")
    -- The window was already open, so its OnShow didn't run: a new player's
    -- offer of the walkthrough comes now, as setup hands over to settings.
    Tour.MaybeWelcome(frame)
end

-- The finish page asks whether to log out now when a new damage font is
-- waiting, since only a new login shows it. Logging out is for the game's
-- own secure code, so "Yes, log out" is a secure macro button of its own,
-- laid over its spot on the screen rather than joined to this window, which
-- stays free to move and close in combat. It's hidden as combat starts and
-- while the window moves.
local function BuildFontQuestion(frame)
    local fontQuestion = CreateFrame("Frame", nil, frame)
    -- Above the footer's line (FOOTER_H up), so neither button sits on it.
    fontQuestion:SetSize(560, 70); fontQuestion:SetPoint("BOTTOMLEFT", 30, Nav.FOOTER_H + 12); fontQuestion:Hide()
    frame.fontQuestion = fontQuestion
    local fontAsk = Rows.Text(fontQuestion, "Apply your new damage font now? It needs a log out.", 15)
    fontAsk:SetPoint("TOPLEFT", 0, 0)
    local logoutSpot = CreateFrame("Frame", nil, fontQuestion)
    logoutSpot:SetSize(150, 32); logoutSpot:SetPoint("TOPLEFT", 0, -30)
    frame.fontLogoutSpot = logoutSpot
    local later = CreateFrame("Button", nil, fontQuestion, "BackdropTemplate")
    later:SetSize(110, 32); later:SetPoint("TOPLEFT", logoutSpot, "TOPRIGHT", 10, 0)
    later:SetBackdrop(Rows.BACKDROP)
    later:SetBackdropColor(.045, .05, .065, 1); later:SetBackdropBorderColor(.22, .23, .27, 1)
    later.label = Rows.Text(later, "No, later", 14); later.label:SetPoint("CENTER")
    later:SetScript("OnClick", function() if not frame.setupMode then return end; frame.fontLater = true; frame:RenderSetup() end)
    frame.fontLaterButton = later
    local logout
    -- IsShown is the question's own flag, still set after the window closes;
    -- the button only goes where the question can be seen.
    local function PlaceLogout(show)
        if InCombatLockdown() then return end
        if not (show and fontQuestion:IsVisible()) then if logout then logout:Hide() end; return end
        if not logout then
            logout = CreateFrame("Button", "EraUISetupLogout", UIParent, "SecureActionButtonTemplate,BackdropTemplate")
            logout:SetSize(150, 32); logout:SetFrameStrata("DIALOG"); logout:Hide()
            logout:RegisterForClicks("LeftButtonUp", "LeftButtonDown")
            logout:SetAttribute("type1", "macro"); logout:SetAttribute("macrotext1", "/logout")
            logout:SetBackdrop(Rows.BACKDROP)
            local r, g, b = Rows.ClassColour()
            logout:SetBackdropColor(r * .22, g * .22, b * .22, 1); logout:SetBackdropBorderColor(r, g, b, 1)
            logout.label = Rows.Text(logout, "Yes, log out", 14); logout.label:SetPoint("CENTER")
            -- Setup is done either way; settings open after the next login.
            logout:SetScript("PreClick", function() SaveSetupDone() end)
        end
        local left, right, top, bottom = logoutSpot:GetLeft(), logoutSpot:GetRight(), logoutSpot:GetTop(), logoutSpot:GetBottom()
        if not (left and right and top and bottom) then logout:Hide(); return end
        logout:SetScale(logoutSpot:GetEffectiveScale() / UIParent:GetEffectiveScale())
        logout:ClearAllPoints(); logout:SetPoint("CENTER", UIParent, "BOTTOMLEFT", (left + right) / 2, (top + bottom) / 2)
        logout:SetFrameLevel(frame:GetFrameLevel() + 50); logout:Show()
    end
    frame.PlaceLogout = PlaceLogout
    fontQuestion:SetScript("OnShow", function()
        PlaceLogout(true)
        C_Timer.After(0, function() if fontQuestion:IsVisible() then PlaceLogout(true) end end)
    end)
    fontQuestion:SetScript("OnHide", function() PlaceLogout(false) end)
    frame:HookScript("OnDragStart", function() PlaceLogout(false) end)
    frame:HookScript("OnDragStop", function() if fontQuestion:IsVisible() then PlaceLogout(true) end end)
    local logoutWatch = CreateFrame("Frame", nil, frame)
    logoutWatch:RegisterEvent("PLAYER_REGEN_DISABLED"); logoutWatch:RegisterEvent("PLAYER_REGEN_ENABLED")
    logoutWatch:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            if logout then logout:Hide() end -- still allowed as combat begins
        elseif fontQuestion:IsVisible() then PlaceLogout(true) end
    end)
    frame.logoutWatch = logoutWatch
end

local function BuildSetup(frame)
    local setupSummary = Rows.Text(frame, "", 15, true)
    setupSummary:SetPoint("TOPLEFT", 30, -156)
    setupSummary:SetWidth(730)
    setupSummary:SetJustifyV("TOP")
    setupSummary:Hide()
    frame.setupSummary = setupSummary
    local setupProgress = Rows.Text(frame, "", 12, true)
    setupProgress:SetPoint("TOPRIGHT", -64, -30)
    setupProgress:Hide()
    frame.setupProgress = setupProgress
    local nextPage = SetupButton(frame, "Next >", -24, 160)
    local previousPage = SetupButton(frame, "< Back", -196, 92)
    frame.setupNext, frame.setupBack = nextPage, previousPage
    BuildFontQuestion(frame)
    -- Quest tracker step, shown only when Questie is installed: only one
    -- tracker can show, so the walkthrough asks rather than the login prompt.
    -- Questie's own tracker does not list quests on WoW Forever yet.
    local function ChooseTracker(choice)
        local tracker = EraUI.modules.QuestTrackerChoice
        if tracker then tracker:SetChoice(choice) end
        RenderTracker(frame, true); UpdateReloadHint(frame)
    end
    frame.trackerChoices = {
        Choice(frame, "Classic Tracker", "|cff66dd66Recommended.|r Blizzard's tracker in EraUI's Classic look. Turns Questie's tracker off; applies with the reload at the end.", 0, function() ChooseTracker("classic") end),
        Choice(frame, "Questie Tracker", "Questie's own tracker, unfolded. |cffffd24aDoes not list quests on WoW Forever yet.|r", 1, function() ChooseTracker("questie") end),
    }
    frame.presetChoices = {}
    for i, preset in ipairs(PRESETS) do
        local button = Choice(frame, preset.name, preset.detail, 0, function()
            frame.setupPreset = preset.id
            if EraUI.Presets then EraUI.Presets:Apply(preset.look) end
            SyncChecks(frame)
            frame:RenderSetup()
        end)
        button:SetSize(236, 112); button.detail:SetWidth(200)
        button.label:SetWidth(200); button.label:SetWordWrap(false)
        button.tag = Rows.Text(button, "SELECTED", 11)
        button.tag:SetPoint("BOTTOMLEFT", 18, 12); button.tag:Hide()
        frame.presetChoices[i] = button
    end
    frame.walkthrough = WALKTHROUGH
    frame.RenderSetup, frame.SetSetupMode = RenderSetup, SetSetupMode
    nextPage:SetScript("OnClick", function()
        if SetupPages(frame)[frame.setupPage] == "final" then FinishSetup(frame, #Pending(frame) > 0)
        else frame.setupPage = frame.setupPage + 1; frame:RenderSetup() end
    end)
    previousPage:SetScript("OnClick", function()
        if frame.setupPage == 1 then
            frame:Hide(); frame:SetSetupMode(false)
            EraUI.Classic.setupRequested = true; EraUI.Classic.ShowWelcome(); return
        end
        frame.setupPage = frame.setupPage - 1
        frame:RenderSetup()
    end)
end

-- The window -------------------------------------------------------------------

local function Refresh(frame)
    frame:RefreshCastDependencies()
    for key, check in pairs(frame.checks) do check:SetChecked(not check.unavailable and Saved(key)) end
    frame:RefreshTags()
    if frame.setupMode then
        frame:RenderSetup()
    elseif (frame.searchBox:GetText() or ""):match("%S") then
        frame:ApplySearch()
    else
        local index = frame.selectedCategory or 1
        frame:SelectCategory(index, frame.selectedSub[index], true)
    end
    UpdateReloadHint(frame)
    frame:ShowRowHelp(frame.focusedRow)
end

-- Inherit the chosen UI scale; shrink only if the window would exceed the screen.
local function FitToScreen(frame)
    frame:SetScale(math.min(1, math.max(.1, (UIParent:GetWidth() - 32) / frame:GetWidth()),
        math.max(.1, (UIParent:GetHeight() - 32) / 650)))
    frame:RefreshInlineActions()
end

local function OnShow(frame)
    FitToScreen(frame)
    Refresh(frame)
    Tour.RefreshNews(frame)
    Tour.MaybeWelcome(frame)
end

local function OnHide(frame)
    frame:StopMovingOrSizing(); frame.settingsMoving = false
    frame:RefreshInlineActions()
    -- The welcome card shows once: closing /era while it shows uses it up.
    if frame.welcoming then Tour.UseWelcome(frame) end
    Tour.End(frame)
    -- A Presets window opened from here goes with it.
    if EraUI.Presets and EraUI.Presets.Hide then EraUI.Presets:Hide() end
    frame.footerMessage = nil
    frame:ClearRowFocus()
    frame.keys:ClearFocus()
    frame:ShowRowHelp(nil)
end

local function CreateWindow()
    local frame = CreateFrame("Frame", "EraUISettingsFrame", UIParent, "BackdropTemplate")
    frame.checks = {}
    frame.loadedSettings = {}
    for key in pairs(reloadSettings) do
        frame.loadedSettings[key] = EraUI:GetSetting(key) and true or false
    end
    frame:SetSize(Nav.WINDOW_WIDTH, 650)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) self.settingsMoving = true; self:StartMoving() end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing(); self.settingsMoving = false
        if self.RefreshInlineActions then self:RefreshInlineActions() end
    end)
    frame:SetScript("OnUpdate", function(self)
        if self.settingsMoving and self.RefreshInlineActions then self:RefreshInlineActions() end
    end)
    frame:Hide()
    if UISpecialFrames then table.insert(UISpecialFrames, "EraUISettingsFrame") end
    frame:SetBackdrop(Rows.BACKDROP)
    frame:SetBackdropColor(.026, .029, .037, 1)
    frame:SetBackdropBorderColor(.19, .20, .24, 1)
    local close = CreateFrame("Button", nil, frame)
    close:SetSize(36, 36)
    close:SetPoint("TOPRIGHT", -12, -12)
    local closeLabel = Rows.Text(close, "X", 20, true)
    closeLabel:SetPoint("CENTER")
    close:SetScript("OnClick", function() frame:Hide() end)
    close:SetScript("OnEnter", function() closeLabel:SetTextColor(1, 1, 1) end)
    close:SetScript("OnLeave", function() closeLabel:SetTextColor(.58, .62, .68) end)
    frame.closeButton = close
    frame.viewLeft, frame.viewTop, frame.viewBottom = Nav.VIEW_LEFT, Nav.VIEW_TOP, Nav.VIEW_BOTTOM
    return frame
end

-- The game's Options window flips the same portrait switches; their rows
-- follow at once, even with /era open beside it. Only EraUI's own rows
-- change here.
local function WatchPortraitSwitches(frame)
    local cvarKeys = {}
    for key, cvar in pairs(EraUI.cvarSettings or {}) do cvarKeys[string.lower(cvar)] = key end
    local cvarWatch = CreateFrame("Frame")
    cvarWatch:RegisterEvent("CVAR_UPDATE")
    cvarWatch:SetScript("OnEvent", function(_, _, name)
        if type(name) ~= "string" or (issecretvalue and issecretvalue(name)) then return end
        local key = cvarKeys[string.lower(name)]
        local check = key and frame.checks[key]
        if not check then return end
        local now = GameSwitch(EraUI.cvarSettings[key])
        if now ~= nil and (check:GetChecked() and true or false) ~= now then
            EraUI:SetSetting(key, now); check:SetChecked(now)
        end
    end)
    frame.cvarWatch = cvarWatch
end

-- The class and Casting tab hints, saved by tab number. Runs after both the
-- onboarding CVar and the recovery backup have loaded. Setup finished before
-- the hints existed gets them (the onboarding CVar stores no version as 0);
-- an older order (version 1 or 2) moves to the tabs' places now, once.
local function MigrateHints()
    local onboarding = EraUIClassicCharDB and EraUIClassicCharDB.onboarding
    if not onboarding then return end
    local version = onboarding.discoveryHintsVersion
    local migrated = false
    if onboarding.setupComplete and (version or 0) == 0 then
        onboarding.discoverTabs = {[TAB.class] = true, [TAB.casting] = true}
        migrated = true
    elseif OLD_HINT_TABS[version] then
        local was = OLD_HINT_TABS[version]
        local old = type(onboarding.discoverTabs) == "table" and onboarding.discoverTabs or {}
        local tabs = {}
        if old[was.class] then tabs[TAB.class] = true end
        if old[was.casting] then tabs[TAB.casting] = true end
        onboarding.discoverTabs = tabs
        migrated = true
    end
    if migrated then
        onboarding.discoveryHintsVersion = HINTS_VERSION
        if EraUI.SaveCharOnboarding then EraUI.SaveCharOnboarding() end
    end
end

function SettingsModule:Initialize()
    MigrateHints()
    if self.frame then return end
    local frame = CreateWindow()
    local className, classToken = UnitClass("player")
    frame.className, frame.classToken = className, classToken
    -- The rows scroll inside the viewport (Core/SettingsLayout.lua).
    EraUI:CreateSettingsViewport(frame)
    Nav.Build(frame, className, classToken, classIconCoords)
    Tour.Attach(frame)
    BuildLookRows(frame)
    BuildToggleRows(frame)
    BuildCastColourRows(frame)
    BuildRougeRows(frame)
    BuildTrailRows(frame)
    BuildThankRows(frame)
    BuildNameRows(frame)
    BuildHealerRows(frame)
    BuildDispelRows(frame)
    -- Action Bars > Action Rings (Modules/RingRows.lua), with this file's ticks.
    if EraUI.RingRows then EraUI.RingRows.Build(frame, MakeCheck) end
    BuildTrinketRows(frame)
    -- Action Bars > Flyouts (Modules/ActionFlyouts.lua), with this file's
    -- ticks and colour picker.
    if EraUI.modules.ActionFlyouts then
        EraUI.modules.ActionFlyouts:BuildRows(frame, MakeCheck, {open = OpenPicker, picked = PickedHex})
    end
    BuildStatRows(frame)
    BuildCursorRows(frame)
    BuildScreenRows(frame)
    -- Bags & Vendors > Gold Tracker (Modules/GoldTracker.lua).
    if EraUI.modules.GoldTracker then EraUI.modules.GoldTracker:BuildRows(frame, MakeCheck) end
    -- Action Bars > Food & Drink (Modules/FoodDrink.lua).
    if EraUI.modules.FoodDrink then EraUI.modules.FoodDrink:BuildRows(frame, MakeCheck) end
    -- Screen & Cursor > Screen > Jump counter (Modules/JumpCounter.lua).
    if EraUI.modules.JumpCounter then EraUI.modules.JumpCounter:BuildRows(frame, MakeCheck) end
    -- Group & Invites > Healer alerts, Bags & Vendors > Loot reminder.
    if EraUI.modules.HealerAlerts then EraUI.modules.HealerAlerts:BuildRows(frame, MakeCheck) end
    if EraUI.modules.LootReminder then EraUI.modules.LootReminder:BuildRows(frame, MakeCheck) end
    -- Quests > Zone quests. (Biome line held back, 28 Dec 2026: C:\AddonDev\_Parked\EraUI-BiomeLine.)
    if EraUI.modules.ZoneQuests then EraUI.modules.ZoneQuests:BuildRows(frame, MakeCheck) end
    -- Map & Minimap > Library books, Compass strip.
    if EraUI.modules.LibraryBooks then EraUI.modules.LibraryBooks:BuildRows(frame, MakeCheck) end
    if EraUI.modules.CompassStrip then EraUI.modules.CompassStrip:BuildRows(frame, MakeCheck) end
    -- Map & Minimap > Farm mode (Modules/FarmMode.lua).
    if EraUI.modules.FarmMode then EraUI.modules.FarmMode:BuildRows(frame, MakeCheck) end
    BuildMiniGameRows(frame)
    for _, info in ipairs(MORE) do MoreRow(frame, info) end
    BuildClassRows(frame, className, classToken)
    Nav.Index(frame)
    frame.RefreshDependencies, frame.RefreshCastDependencies = RefreshDependencies, RefreshCastDependencies
    frame.UpdatePresetLabel, frame.RefreshHintText, frame.RefreshHint = UpdatePresetLabel, HintText, UpdateReloadHint
    BuildSetup(frame)
    frame:SetScript("OnShow", OnShow)
    frame:SetScript("OnHide", OnHide)
    frame:RegisterEvent("UI_SCALE_CHANGED")
    frame:RegisterEvent("DISPLAY_SIZE_CHANGED")
    frame:SetScript("OnEvent", function() if frame:IsShown() then FitToScreen(frame) end end)
    WatchPortraitSwitches(frame)
    Refresh(frame)
    self.frame = frame
    EraUI.settingsFrame = frame
end

function SettingsModule:OpenSetup()
    if not self.frame then self:Initialize() end
    self.frame:SetSetupMode(true)
    self.frame:Show()
end

function SettingsModule:OpenSettings()
    if not self.frame then self:Initialize() end
    local wasSetup = self.frame.setupMode
    self.frame:SetSetupMode(false)
    if wasSetup then self.frame:Show()
    else self.frame:SetShown(not self.frame:IsShown()) end
end

-- Explicit show avoids the normal /era toggle closing an already open window.
function SettingsModule:ShowSettings()
    if not self.frame then self:Initialize() end
    self.frame.selectedCategory = 1
    self.frame:SetSetupMode(false)
    self.frame:Show()
end

-- Tool navigation is an explicit show/focus action, never the /era toggle.
-- Clear search/setup first so the requested class controls have visible
-- anchors. The welcome card waits for the next plain /era.
function SettingsModule:ShowClassControls(key)
    if InCombatLockdown() then return end
    if not self.frame then self:Initialize() end
    local frame = self.frame
    frame.selectedCategory = TAB.class
    frame.navigatingToClass = true
    frame:SetSetupMode(false)
    frame:Show()
    frame.navigatingToClass = false
    local anchor = frame.checks[key]
    if not anchor or not anchor:IsShown() then return end
    local module
    if key == "classReminders" then
        module = EraUI.modules.ClassReminders
    else
        local tools = EraUI.modules.ClassTools
        module = tools and tools:ActiveModule()
    end
    if module then
        module.settingsFrame, module.settingsAnchor = frame, anchor
        if key == "classReminders" and module.AttachOptions then
            module:AttachOptions(frame, anchor)
        elseif module.Attach then
            module:Attach(frame, anchor)
        end
    end
    frame:LayoutSettings()
    local top, contentTop = anchor:GetTop(), frame.settingsContent:GetTop()
    if top and contentTop then frame:SetSettingsScroll(contentTop - top) end
end
