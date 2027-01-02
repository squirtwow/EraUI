local ADDON_NAME, EraUI = ...
_G.EraUI = EraUI

-- The game's Key Bindings menu, AddOns section (Bindings.xml): the names of
-- EraUI's entries. The first three each click a window's named button, made in
-- Look/SpellLayer.lua, Look/QuestLogOpen.lua and Look/TalentModule.lua. The
-- player sets the key there himself; EraUI sets one only when he clicks Use N
-- in the classic talents key offer (Look/TalentKey.lua).
BINDING_HEADER_ERAUI = "EraUI"
_G["BINDING_NAME_CLICK EraUIClassicSpellBookBind:LeftButton"] = "Classic Spellbook"
_G["BINDING_NAME_CLICK EraUIClassicQuestLogBind:LeftButton"] = "Classic Quest Log"
_G["BINDING_NAME_CLICK EraUIClassicTalentsBind:LeftButton"] = "Classic Talents"
-- Four that open EraUI's own windows, or fish (Modules/CommandPalette.lua,
-- BankViewer.lua, MacroList.lua and EasyFishing.lua).
_G["BINDING_NAME_CLICK EraUICommandPaletteBind:LeftButton"] = "Command Palette"
_G["BINDING_NAME_CLICK EraUIBankViewerBind:LeftButton"] = "Bank Viewer"
_G["BINDING_NAME_CLICK EraUIMacroListBind:LeftButton"] = "Macro List"
_G["BINDING_NAME_CLICK EraUIFishingKey:LeftButton"] = "Fish"
-- Food & Drink (Modules/FoodDrink.lua): opens the list, held or pressed once.
_G["BINDING_NAME_CLICK EraUIFoodDrinkKey:LeftButton"] = "Food & Drink"
-- Farm Mode (Modules/FarmMode.lua): turns it on or off.
_G["BINDING_NAME_CLICK EraUIFarmModeToggle:LeftButton"] = "Farm Mode"
-- Action Rings (Modules/ActionRings.lua): ten more entries, each clicking a
-- ring's named button (Modules/RingSecure.lua). EraUI never sets their keys.
for i = 1, 10 do _G["BINDING_NAME_CLICK EraUIRingButton" .. i .. ":LeftButton"] = "Action Ring " .. i end
-- A ring's name in Key Bindings: "Action Ring 3: Mage Ring"; nil puts the
-- plain name back. The game reads it each time the list shows a row.
function EraUI:SetRingBindingName(slot, ringName)
    if type(slot) ~= "number" or slot < 1 or slot > 10 or slot % 1 ~= 0 then return end
    local plain = "Action Ring " .. slot
    local named = type(ringName) == "string" and ringName ~= ""
    _G["BINDING_NAME_CLICK EraUIRingButton" .. slot .. ":LeftButton"] = named and (plain .. ": " .. ringName) or plain
end
-- Trinket sets (Modules/TrinketKeys.lua): ten more entries, each clicking a
-- set key's named button. You keep as many sets as you like and point any of
-- them at one of these ten keys in /era > Action Bars > Trinkets > Your Sets;
-- the key itself is yours to set here, and EraUI never sets one.
for i = 1, 10 do _G["BINDING_NAME_CLICK EraUITrinketSetButton" .. i .. ":LeftButton"] = "Trinket Set " .. i end
-- A set's name in Key Bindings: "Trinket Set 3: Fire fight"; nil puts the
-- plain name back. The game reads it each time the list shows a row.
function EraUI:SetTrinketSetBindingName(slot, setName)
    if type(slot) ~= "number" or slot < 1 or slot > 10 or slot % 1 ~= 0 then return end
    local plain = "Trinket Set " .. slot
    local named = type(setName) == "string" and setName ~= ""
    _G["BINDING_NAME_CLICK EraUITrinketSetButton" .. slot .. ":LeftButton"] = named and (plain .. ": " .. setName) or plain
end
-- Flyouts (Modules/ActionFlyouts.lua, Modules/Flyouts.lua): ten more entries,
-- each clicking a flyout's arrow (EraUIFlyoutToggle1 to 10), which opens or
-- closes it, in a fight too. EraUI never sets their keys.
for i = 1, 10 do _G["BINDING_NAME_CLICK EraUIFlyoutToggle" .. i .. ":LeftButton"] = "Flyout " .. i end
-- A flyout's first slot in Key Bindings: "Flyout 3: Fireball"; nil puts the
-- plain name back.
function EraUI:SetFlyoutBindingName(slot, firstName)
    if type(slot) ~= "number" or slot < 1 or slot > 10 or slot % 1 ~= 0 then return end
    local plain = "Flyout " .. slot
    local named = type(firstName) == "string" and firstName ~= ""
    _G["BINDING_NAME_CLICK EraUIFlyoutToggle" .. slot .. ":LeftButton"] = named and (plain .. ": " .. firstName) or plain
end

EraUI.name = ADDON_NAME
-- The version is the .toc's own "## Version", read as the addon loads, so it
-- can never be left behind at a release. A copy without a real number there
-- (empty, or the packager's "@project-version@" placeholder) runs as "dev":
-- What's New then shows the newest notes and the update notice neither
-- shares nor compares it.
local function TocVersion(read)
    if type(read) ~= "function" then return nil end
    local ok, value = pcall(read, ADDON_NAME, "Version")
    if not ok or type(value) ~= "string" then return nil end
    value = value:match("^%s*(.-)%s*$")
    if value == "" or value:find("@", 1, true) then return nil end
    return value
end
EraUI.version = TocVersion(C_AddOns and C_AddOns.GetAddOnMetadata) or TocVersion(GetAddOnMetadata) or "dev"
EraUI.modules = {}
EraUI.callbacks = {}
EraUI.moduleResults = {}

local defaults = {
    classicChatDragging = false,
    cursorRing = false,
    cursorRingClassColour = false,
    cursorRingSize = 48,
    cursorRingThickness = 2,
    cursorCastRing = false,
    cursorCastClassColour = true,
    cursorCastColour = "FFFFFF",
    cursorCastSize = 60,
    cursorCastOpacity = 90,
    cursorTrail = false,
    cursorTrailClassColour = true,
    cursorTrailColour = "FFFFFF",
    cursorTrailSize = 10,
    cursorTrailOpacity = 55,
    cursorTrailLength = 25,
    darkMode = false,
    darkModeDarkness = 58, -- Darkness: 40 light grey to 100 black; 58 is the original grey
    darkenClassColours = false, -- Darkness row tick: class-coloured unit borders darken with the slider too
    darkAuraBorders = true, -- Dark Aura Borders: shows only in Dark Mode, so choosing Dark Mode gives them
    darkAuraShadows = true, -- Aura Shadows: shows only with Dark Mode and Dark Aura Borders
    darkDebuffLines = false, -- Thin Debuff Colours: debuffs get the dark border with a thin line in their type's colour; off by default
    darkMenuBar = true, -- Dark Menu Bar: shows only in Dark Mode, so choosing Dark Mode gives it
    darkBagButtons = false, -- Dark Bag Buttons: grey, darker bag bar icons and a dark open-bag line, with or without Dark Mode; off by default, applies live
    darkBagAddonSlots = false, -- Bag Addon Windows (under Dark Bag Buttons): a bag addon's bag icons (its bag slots and special bags' buttons) grey the same way, every kind of bag; needs Dark Bag Buttons; off by default, applies live (Look/BarArt.lua)
    darkWindows = true, -- Dark Windows: shows only in Dark Mode, so choosing Dark Mode gives it
    blackPages = false, -- Black Pages: near-black spellbook and professions pages under Dark Windows; off by default
    flatBars = false, -- Flat Bars: a plain, solid fill on unit-frame and cast bars, Classic or Dark Mode; off by default, applies live
    thickFrames = false, -- Thick Frames: thick dark soft-cornered plates with taller bars on player, pet, target, focus and target of target; needs Unit Frames; off by default, applies live (a change in a fight waits for its end)
    thickFrameRings = false, -- Portrait Rings (under Thick Frames): a thick dark ring round each portrait; off by default, applies live
    thickFrameEdge = "dark", -- Edge (under Thick Frames): "dark" (every edge near black, the default) or "class" (a fine line in class colours inside the plates, rings and level pill; elites gold, rares silver, other NPCs none); applies live
    thickFrameParty = false, -- Classic Party Frames (under Thick Frames): the same plates on EraUI's Classic-style party frames; off by default, applies live
    thickAuraBorders = false, -- Thick Aura Borders: thick dark borders round your own buff and debuff icons, Classic or Dark Mode; wins over Dark Aura Borders; off by default, applies live
    thickDebuffSize = 2, -- Debuff Thickness, under Thick Aura Borders: a debuff's colour line, 1 to 6 units (Modules/AuraStyle.lua)
    rougeFrames = false, -- RougeUI Inspired Frames: RougeUI's own frame art (xyzkang's, with permission), tinted dark, for player, target and focus (Look/UnitRing.lua, in Thick Frames' place); needs Unit Frames; off by default, applies live (in a fight it waits)
    rougeFramesBars = "thick", -- Frame (RougeUI Inspired): "thick" (thick edges, level circle) or "asuri" (metal ring, slim bars) or "classic" (the game's 1.x art, darkened); anything else counts as thick
    rougeFramesName = "above", -- Name (RougeUI Inspired): "above" the bars or on its own "plate"
    rougeFramesHealth = "class", -- Health Colour (RougeUI Inspired): "class" (players in their class colour) or "green" (the game's)
    rougeFramesNumbers = "short", -- Numbers (RougeUI Inspired): "short" (19.8K) or "full" (19800), EraUI's own text, or "game" (the game's Status Text)
    rougeFramesText = "medium", -- Text Size (RougeUI Inspired): the name's, "8" to "16" as text, or an older "small" (11), "medium" (13) or "large" (15)
    rougeFramesRing = true, -- Level (RougeUI Inspired): the level shown (Thick: in its circle; off: the no-circle art)
    rougeFramesShield = true, -- Faction Shield (RougeUI Inspired): the faction shield beside the portrait while flagged
    rougeFramesDarkness = 75, -- Darkness (RougeUI Inspired): how dark the frame art is, 0 to 100 (100 is black)
    rougeFramesElite = true, -- Elite Frames (RougeUI Inspired): elite, rare and boss targets in RougeUI's dragon frames (Thick) or chains (Asuri)
    -- RougeUI Inspired's group ticks (each folds its options and switches them as a group), off by default:
    rougeExtras = false, -- Frame Extras (under RougeUI Inspired Frames)
    rougeHide = false, -- Hide Elements
    rougeButtons = false, -- Action Buttons
    rougeAuras = false, -- Aura Tweaks
    rougeMisc = false, -- Misc
    -- RougeUI Inspired's unit frame extras (Look/UnitRing.lua), off or as before by default:
    rougeFramesClassNames = false, -- Class-coloured Names on your frame, your target's and focus's
    rougeFramesOutline = false, -- Class Ring: a class-coloured ring round a player target's portrait
    rougeFramesPlate = "dark", -- Plate Colour (with Name: On a plate): "dark" or "class" (NPCs by reaction)
    rougeFramesYou = "normal", -- Your Frame: "normal", "elite", "rare" or "rareelite" art on your own frame
    rougeFramesHealthSize = 12, -- Health Number Size, 8 to 16
    rougeFramesPowerSize = 12, -- Power Number Size, 8 to 16
    rougeFramesFont = "game", -- Number Font: "game" or "narrow"
    rougeFramesPlateDark = 50, -- Plate Darkness, 0 to 100: how dark the Dark name plate is (50 = RougeUI's Transparent)
    rougeFramesShieldFade = 100, -- Shield Opacity, 0 to 100 (percent)
    rougeFramesPowerCustom = false, -- Custom Power Colour: every power bar on these frames in rougeFramesPowerColour
    rougeFramesPowerColour = "0066FF", -- Power Colour's hex
    rougeFramesCombat = false, -- Combat Swords beside target and focus while they're in combat
    rougeFramesTicker = false, -- Energy Ticks: a spark along your power bar between energy or mana ticks
    rougeFramesPartyText = false, -- Party Numbers: short numbers on EraUI's Classic party frames
    -- RougeUI Inspired's tweaks (Modules/RougeTweaks.lua), all off by default; they work without the frames:
    rougeHideHitText = false, -- Hide: portrait combat text (yours and your pet's)
    rougeHideGroupText = false, -- Hide: the raid frames' group titles
    rougeHidePetText = false, -- Hide: your pet's bar numbers
    rougeHideStance = false, -- Hide: the game's stance bar (waits out a fight)
    rougeHideToTDebuffs = false, -- Hide: target of target's debuffs
    rougeHideRoleIcons = false, -- Hide: role icons on the game's raid frames
    rougeLighterCooldowns = false, -- Lighter Cooldowns: the Classic bar's cooldown swipe see-through instead of solid black (Look/CastAnim.lua); applies live
    rougeBar = false, -- RougeUI Bar: turns on Action Bars (the Classic bar) with no gryphons; off puts both back (a reload applies)
    rougeMenuDarkness = 0, -- Menu Darkness: the menu bar's buttons darker, 0 to 100
    rougeMenuGrey = false, -- Grey Menu Icons: the menu bar's buttons without their colour
    rougeButtonTheme = "none", -- Skin: "none", "roug" (RougeUI), "mod" (ModUI), "modern" (Minimalist) or "lorti", on the game's buttons, bags, cast icons and your auras
    rougeButtonBrightness = 100, -- the theme border's brightness, 0 to 100
    rougeRangeColour = false, -- Range Colours: icons red out of range, blue out of mana
    rougeKeyPress = false, -- Key Press Star: a spinning star on each press
    rougeKeyDown = false, -- Cast on Key Down: the game's ActionButtonUseKeyDown, put back when off
    rougeAuraTimeGap = false, -- Short Timers: "30s" for your buffs, no space
    rougeAuraNoFade = false, -- No Blinking: your buffs stop blinking as they run out
    rougeAuraHideTimers = false, -- Hide Timers on your buffs and debuffs
    rougeTargetAuraSize = 100, -- Target Aura Size, 60 to 160 (percent)
    rougeDispellable = false, -- Dispellable Buffs: purgeable magic marked on an enemy target
    rougeScoreboard = false, -- Class-coloured Scoreboard
    rougeAutoReady = false, -- Auto Ready Check
    rougeSpellQueue = false, -- Auto Spell Queue: SpellQueueWindow from latency, put back when off
    rougeArenaNumbers = false, -- Arena Numbers on enemy nameplates
    oldDebuffBorders = false, -- Classic Debuff Borders: your own debuffs in the 1.x border art, a little thicker, in the 1.x type colours (red for none); needs Unit Frames; off by default, applies live
    roundedCastBars = false, -- Rounded Cast Bars: thick soft-cornered player, pet, target and focus cast bars with the spell icon in its own tile; needs Cast Bars; off by default, applies live
    partyOutline = false, -- Raid-style Party Outline: a flat fill and one thick dark outline round the game's raid-style party frames (the outline while Edit Mode's Display Border is on); steps aside while Forever Enhanced Raid Frames draws the party; off by default, applies live (a change in a fight waits for its end)
    floatingComboPoints = false,
    comboPointRed = false,
    energyBar = false,
    classReminders = false,
    reminderShards = 5,
    hunterFeed = false,
    mageSupplies = false,
    mageAutoTrade = false,
    roguePoisons = false,
    poisonReminders = false, -- the old Poison Reminders panel; kept so its users move to POISON! (ReminderPoisons.Migrate)
    advancedCastBar = false,
    advancedCastClassFill = false,
    advancedCastLatency = true,
    advancedCastTicks = true,
    advancedCastBatch = false, -- crafting a batch: which one of how many, and the time left for them all
    castBarClassBorder = false,
    darkNameStrip = false, -- Dark Name Strip: the target/focus name strip see-through black for everyone (Modules/ClassAccents.lua); off by default, applies live
    plainNameStrip = false, -- Plain Target Name Strip: the target/focus name strip keeps the game's colour (Modules/ClassAccents.lua)
    castBarColour = "auto", -- Cast Bar Colour: the player's and pet's cast fill; "auto" (Match look: Classic yellow, the light grey in Dark Mode), "classic", "grey", "class" or "custom"; applies live
    castBarCustomColour = "C7CCD6", -- Cast Bar Colour's Custom: a hex colour, the light grey until one is picked
    -- Ability Trail (Modules/AbilityTrail.lua, /era > Casting > Ability
    -- Trail): your last abilities as a trail of icons, and your party's;
    -- off by default, applies live. Its places (abilityTrailPosition, and
    -- abilityTrailPartyPositions per party slot) and ignore list
    -- (abilityTrailIgnore) are kept once you move a trail or ignore something.
    abilityTrail = false, -- You: your own trail
    abilityTrailDirection = "right", -- "right", "left", "up" or "down"
    abilityTrailSize = 36, -- your icons' size in pixels, 20 to 64
    abilityTrailCount = 5, -- how many of your icons, 1 to 10
    abilityTrailParty = false, -- Party: a trail beside each party member's frame
    abilityTrailPartyDirection = "right",
    abilityTrailPartySize = 29, -- party icons, 20 to 64 (80% of yours before they had their own)
    abilityTrailPartyCount = 5,
    abilityTrailScroll = true, -- Scrolling Icons: icons glide away; off, a still row
    abilityTrailSpeed = 12, -- how fast they glide, 4 to 60 pixels a second
    abilityTrailDistance = 200, -- how far they glide, 50 to 600 pixels
    abilityTrailSeconds = 10, -- Show For (still row): how long each stays, 2 to 30 seconds
    abilityTrailCombatOnly = false, -- new icons only in a fight
    abilityTrailBorder = "auto", -- the icons' edge: "auto" (Match look: black in Dark Mode, silver in Classic), "black", "class" (each trail's class colour) or "custom"
    abilityTrailBorderColour = "C7CCD6", -- Border's Custom: a hex colour, light grey until one is picked
    abilityTrailInWorld = true, -- Show In: the world, dungeons, raids and battlegrounds (arenas too)
    abilityTrailInDungeons = true,
    abilityTrailInRaids = true,
    abilityTrailInBattlegrounds = true,
    abilityTrailTooltip = true, -- your icons' tooltip
    abilityTrailPauseOnHover = true, -- your trail holds still while the mouse is on one of your icons
    abilityTrailSpellID = false, -- the spell ID in your icons' tooltip
    rageBar = false,
    manaBar = false,
    druidResourceBar = false,
    rangedSwingTimer = false,
    swingTimer = false,
    classColourBorders = false,
    classColourHealthReaction = false, -- NPC Reaction Colours, under Class-coloured Health: mobs' health red, yellow or green by reaction (Look.HealthColor via ns.db.reactionColorHealth); off by default, applies live
    classColourHealth = false, -- Class-coloured Health: players' health bars on EraUI's unit frames in their class colour (the old page's classColorHealth, Look.HealthColor; Core/Integration.lua syncs it); off by default, applies live
    enabled = true,
    actionBars = true,
    hideEmptyActionSlots = false,
    hideSecondaryNames = false,
    hideSecondaryNamesTooltips = true, -- On Tooltips Too (under Hide Surnames): players' names on unit tooltips without the surname; on within Hide Surnames, which stays off by default; applies live
    gryphons = true,
    minimap = true,
    unitFrames = true,
    portraitDebuffs = false,
    friendlyNameplates = true,
    enemyNameplates = true,
    -- Debuff Sizes on Nameplates (needs Enemy Nameplates; Look/PlateDebuffs.lua):
    -- an enemy plate's debuffs in Large, Medium and Small rows from the game's
    -- own aura containers, the game's debuff row and CC box faded meanwhile;
    -- off by default, applies live (a change in a fight waits for its end).
    -- Its Large and Medium lists (plateDebuffLargeList, plateDebuffMediumList)
    -- have no default here: nil is the built-in list (Look/PlateDebuffList.lua),
    -- saved once you change one.
    plateDebuffGroups = false,
    plateDebuffAnyone = false, -- Everyone's Debuffs: Medium and Small show anyone's debuffs, not only yours (Large always does)
    plateDebuffLarge = 34, -- Large Size in pixels, 14 to 60; unreadable: 34
    plateDebuffMedium = 26, -- Medium Size, 14 to 60; unreadable: 26
    plateDebuffSmall = 20, -- Small Size, 14 to 60; unreadable: 20
    disableAggroHighlight = false,
    lootWindow = true,
    castBars = true,
    characterPanel = true,
    professions = true,
    spellbook = true,
    spellbookCombatDrag = false, -- experimental, off unless chosen (Squirt's call, after 1.7.3)
    questDialogs = true,
    classicDialogs = true,
    socialWindows = true,
    talentWindow = true,
    legacyWindow = true, -- Legacy Window: Forever's Legacy window (Y) in the 1.x look; on by default (Squirt's call, 2026-10-22), a reload setting
    questTracker = true,
    questTrackerChoice = "", -- "classic" or "questie" once answered; see QuestTrackerChoice.
    trainer = true,
    gameMenu = true,
    popups = true,
    coordinates = false,
    minimapLook = false, -- Look-around Minimap: hold the key over the minimap to drag around or zoom out (Modules/MinimapLook.lua); off by default
    minimapLookKey = "alt", -- its Key: "alt", "ctrl" or "shift"
    rememberMinimapZoom = false, -- Remember Minimap Zoom: keeps this character's minimap zoom, indoors and outdoors apart, and puts it back after logging in (Modules/MinimapZoom.lua); off by default, applies live
    questSparkles = true, -- Quest Item Sparkles: the game's own sparkle on lootable quest items, which needs its outlines off (Modules/QuestSparkles.lua); on by default (Squirt's call, 2026-11-04), applies live
    gatherSparkles = false, -- Herb and Ore Sparkles: the same, plus the game's soft targeting picking out the nearest herb or ore as you get close; off by default, applies live
    fastAutoLoot = false,
    discardCheapestJunk = false,
    noWhatsNewPopup = false, -- No What's New Pop-up: What's New stays shut after an update (Core/Integration.lua CheckUpdateNotes); the Changelog button and /era updates still open it
    mailFavourites = false, -- Mail Favourites: a star in Send Mail's To box saves a name, and a list beside the mailbox fills To in one click (favourites, this account's characters, recent names; EraUIDB.mailBook) (Modules/MailFavourites.lua); off by default, applies live
    openClams = false, -- Open Clams: clams in your bags open one at a time by themselves out of a fight, never at a vendor, bank, mailbox, trade or auction house, and a clam button shows while you carry some (Modules/OpenClams.lua); steps aside while Clam Opener is loaded; off by default, applies live
    openContainers = false, -- All Containers, under Open Clams: sacks, pouches and unlocked lockboxes open the same way (Modules/OpenClams.lua); off by default
    bagRequiredLevel = false, -- Required Levels, under Bag Item Levels: the level an item needs, in red while yours is lower (Modules/BagItemLevels.lua); off by default
    bagUnusableTint = false, -- Unusable Items Tint, under Bag Item Levels: anything you can't use tinted red, not just gear (Modules/BagItemLevels.lua); off by default
    bagKnownMark = false, -- Already Known, under Bag Item Levels: a green tick on recipes, mounts and pets you already know (Modules/BagItemLevels.lua); off by default
    bagDisenchantMark = false, -- Disenchant Icons, under Bag Item Levels: the Disenchant icon on gear an Enchanter can take apart (Modules/BagItemLevels.lua); off by default
    bagAppearanceMark = false, -- Appearance Icons, under Bag Item Levels: the transmog icon on gear whose look you haven't collected (Modules/BagItemLevels.lua); off by default
    wideVendor = false, -- Wide Vendor Window: 20 items a page in two more columns (Modules/MerchantExtras.lua); off by default
    bulkBuy = false, -- Bulk Buy: Shift-click a vendor's item for a bigger buying box: amount, a stack or the most (Modules/MerchantExtras.lua); off by default
    bulkRestock = false, -- Restock Saved Items, under Bulk Buy: tops the items you saved an amount for back up as a vendor opens; off by default
    lootLog = false, -- Loot Log: what you loot in a few fading lines with icons, drag to move (Modules/LootExtras.lua); off by default
    rougeAuraClock = false, -- Clock Timers (RougeUI Inspired > Auras): buff times from a minute up as 1:23 (Modules/RougeTweaks.lua); off by default
    combatAlert = false, -- Combat Alert: "+ Combat" / "- Combat" for a moment as a fight starts and ends (Modules/ScreenExtras.lua); off by default
    fpsLatency = false, -- FPS & Latency: a small box with framerate and the last minute's middle latency, drag to move (Modules/ScreenExtras.lua); off by default
    currencyBar = false, -- Currency Bar: gold and tracked currencies in a small box, drag to move (Modules/ScreenExtras.lua); off by default
    itemLock = false, -- Item Lock: Alt-right-click a bag item to lock it; locked items are bought back if sold and not deleted (Modules/BagTools.lua); off by default
    disenchantButton = false, -- Disenchant Button: Enchanters get a Disenchant button on the backpack window (Modules/BagTools.lua); off by default
    flightTimes = false, -- Flight Times: learns each flight's length, shows it on the flight map and a time-left bar while flying (Modules/TravelExtras.lua); off by default
    gatherTracking = false, -- Gathering Tracking: keeps Find Minerals or Find Herbs on after logging in, zoning or dying (Modules/TravelExtras.lua); off by default
    autoWeaponBuff = false, -- Auto Weapon Buff: right-click a stone, oil, poison or lure in your bags to put it straight on your weapon (Modules/BagTools.lua); off by default
    mobTypePlates = false, -- Mob Type Colours: enemy NPC plates by kind: boss purple, rare silver, elite gold, caster blue (Look/PlateDress.lua); off by default
    profCooldowns = false, -- Profession Cooldowns: transmutes and Mooncloth ready times for every character, said in chat (Modules/ClassExtras.lua); off by default
    fiveSecondRule = false, -- Five Second Rule: a bar for the five seconds after a spell that costs mana (Modules/ClassExtras.lua); off by default
    groupBuffs = false, -- Group Buffs: priests, mages and druids see who's missing their buff; click to buff (Modules/ClassExtras.lua); off by default
    queueHelper = false, -- Queue Helper: battleground queue times, a sound and taskbar flash when ready, the invite countdown (Modules/PvPExtras.lua); off by default
    bgTimers = false, -- Battleground Timers: the spirit healer countdown while dead in a battleground (Modules/PvPExtras.lua); off by default
    flagCarriers = false, -- Flag Carriers: Warsong Gulch flag carriers, click to target (Modules/PvPExtras.lua); off by default
    bgReputation = false, -- Battleground Reputation: rep from each match said as you leave, /era bgrep for today (Modules/HotbarExtras.lua); off by default
    blockGuildInvites = false, -- Block Guild Invites: declines guild invites and guild charters offered to you (Modules/Convenience.lua); off by default
    hideErrors = false, -- Hide Red Errors: the game's red error lines ("Not enough energy") stop showing; quest progress lines stay (Modules/Convenience.lua); off by default
    whiteZoneName = false, -- White Zone Name: the place name over the minimap stays white (Modules/Convenience.lua); off by default, applies live
    movableWindows = false, -- Movable Windows: drag a game window or a bag by its title and it opens there from then on; right-click the title forgets it (Modules/MovableWindows.lua); off by default, applies live
    wayCommand = false, -- Waypoints: /way 45 60 Note marks a spot, with an arrow and a pin on the world map (Modules/Waypoints.lua); off by default, applies live
    merchantSearch = false, -- Merchant Search: a search box over a vendor's window (Modules/MerchantSearch.lua); off by default, applies live
    cheapestItems = false, -- Cheapest Items: with nearly full bags, or Alt held, the three cheapest stacks are marked (Modules/CheapestItems.lua); off by default, applies live
    easyFishing = false, -- Easy Fishing: a double right-click casts Fishing with a pole in your hands (Modules/EasyFishing.lua); off by default, applies live
    fishingKey = false, -- Fishing Keys: the key set on Fish in Key Bindings casts, and the game's Interact key clicks the bobber (Modules/EasyFishing.lua); off by default, applies live
    itemMarks = false, -- Item Marks: Alt and right-click an item to lock it, mark it as junk, for the bank or the auction house, or write a note (EraUIDB.itemMarks) (Modules/ItemMarks.lua); off by default, applies live
    bankButtons = false, -- Bank Buttons: Deposit, Withdraw and Refill over the bank (Modules/BankButtons.lua); off by default, applies live
    bankViewer = false, -- Bank Viewer: every character's bank and bags from anywhere (EraUIDB.bankBook) (Modules/BankViewer.lua); off by default, applies live
    questItemTips = false, -- Quest Item Tooltips: the quests an item is for, and when none needs it (EraUIDB.questItems) (Modules/QuestItemTips.lua); off by default, applies live
    auctionPrices = false, -- Auction Prices: what items go for on their tooltips, from EraUI's own scan (EraUIDB.auctionPrices) (Modules/AuctionPrices.lua); off by default, applies live
    commandPalette = false, -- Command Palette: one key or /erap opens a box that opens any window or option by name (Modules/CommandPalette.lua); off by default, applies live
    macroList = false, -- Macro List: ready-made macros for every class, one click to make (Modules/MacroList.lua, MacroListData.lua); off by default, applies live
    plainAddonList = false, -- Plain AddOn List: the game's AddOn list as one plain list in addon order, no category headings, nothing tucked under another addon (Modules/PlainAddonList.lua); off by default, applies live; seen in game 2026-11-07
    hideRestInCities = false, -- Hide Zzz in Cities: in a capital city your level shows instead of the resting Zzz, on EraUI's 1.x player frame or the game's own (Modules/RestInCities.lua, Look/UnitPlayer.lua); off by default, applies live; seen in game 2026-11-07
    classColourFriends = true, -- Class-coloured Friends: online friends' names in their class colour in the friends list, a Battle.net friend's character name only (Modules/ClassFriends.lua); ON by default (Squirt, 2026-11-07: "class colored will be enabled by default"), applies live; seen in game the same day
    classColourFriendsLevel = false, -- Show Their Level, under Class-coloured Friends: a Battle.net friend's level in the brackets after their character's name, "(Vex, 60)", in the same colour (Modules/ClassFriends.lua); off by default, applies live; seen in game 2026-11-07
    -- Thank for Buffs (Modules/ThankBuffs.lua): another player
    -- who buffs you gets one whisper of thanks (their buffs within two
    -- seconds in one line), then 30 minutes of quiet; off by default, applies
    -- live. The whisper's words (%name% their first name, %spell% the buffs)
    -- and who or when to skip.
    thankBuffs = false,
    thankBuffsMessage = "Thanks for the %spell%!",
    thankBuffsSkipGroup = true, thankBuffsSkipGuild = true, thankBuffsSkipFriends = false,
    thankBuffsSkipCombat = true, thankBuffsSkipInstances = true,
    -- Name in Chat (Modules/NameInChat.lua): the name you set
    -- goes in brackets before what you send, "(Squirt) Hello"; off by
    -- default, applies live. The name (empty: nothing added), then which
    -- chats: party (and instance), raid (and raid warnings), guild (and
    -- officer) on, say off. Whispers, channels, yell and emotes never.
    nameInChat = false,
    nameInChatName = "",
    nameInChatParty = true, nameInChatRaid = true, nameInChatGuild = true, nameInChatSay = false,
    autoQuests = false,
    mapQuestObjectives = true,
    movableMap = true,
    revealMap = false,
    rewardUpgradeHighlight = false,
    autoSummon = false,
    autoResurrect = false,
    releasePvP = false,
    blockDuels = false,
    blockPartyInvites = false,
    partyFromFriends = false,
    inviteFromWhispers = false,
    hideKeybindText = false,
    hideMacroText = false,
    upgradeSpellRanks = false, -- Upgrade Spell Ranks: a new rank you learn takes the outgrown rank's place on your action bars, out of combat; lower ranks, macros and items stay; off by default, applies live
    -- Action Rings (Modules/ActionRings.lua, /era > Action Bars
    -- > Action Rings): hold a ring's key (Key Bindings > AddOns > EraUI) for a
    -- ring of spells, items, mounts and more round your cursor, and let go on
    -- one to use it. Off by default, applies live (a change in a fight waits
    -- for its end). The rings are this character's (EraUIClassicCharDB.actionRings).
    actionRings = false,
    actionRingScale = 100, -- Ring Size: 75 to 150 (percent)
    actionRingNames = true, -- Slice Names: the name of the slice you point at, under the ring
    actionRingCooldowns = true, -- Cooldowns & Counts: cooldown sweeps and item counts on the icons
    actionRingMotion = true, -- Ring Motion: the icons swirl in as a ring opens and out as it closes
    -- Flyouts (Modules/ActionFlyouts.lua, /era > Action Bars > Flyouts): hover
    -- an action button and click the + on its edge for a flyout of your own
    -- spells, items and macros; its arrow opens it, in a fight too. Off by
    -- default, applies live (a change in a fight waits for its end). The
    -- flyouts are this character's (EraUIClassicCharDB.actionFlyouts).
    actionFlyouts = false,
    actionFlyoutDirection = "up", -- Opens: "up", "down", "left" or "right"
    actionFlyoutArrowColour = "FFD100", -- Arrow Colour: a hex colour, gold
    -- Food & Drink (Modules/FoodDrink.lua, /era > Action Bars > Food & Drink):
    -- a pop-up list of the food and drink in your bags, strongest first, from a
    -- key in Key Bindings or an action bar macro. Off by default, applies live.
    foodDrink = false,
    foodDrinkStyle = "blizz", -- Style: "blizz" (Blizzlike), "neutral" or "modern"
    foodDrinkOpen = "hold", -- Key: "hold" (open while held) or "toggle" (press once)
    foodDrinkAnim = true, -- Pop-up Animation: the list fades and grows in
    foodDrinkWhere = "cursor", -- Opens At: "cursor" or "middle"
    foodDrinkPotions = false, -- Potions Tab: bandages, potions and healthstones on a tab of their own
    foodDrinkLow = 0, -- Running Low: 0 (off), 10, 20 or 40; a chat line when food or drink drops under it
    -- Gold Tracker (Modules/GoldTracker.lua, /era > Bags & Vendors > Gold
    -- Tracker): off by default. Kept: goldTrackerSession,
    -- goldTrackerLastSummary, goldTrackerPosition, goldTrackerShown.
    goldTracker = false,
    goldTrackerCompact = false, -- Compact View: gold per hour, total and time only
    goldTrackerSummary = true, -- Logout Summary: last session printed in your chat at login
    -- Trinket Bar (Modules/TrinketBar.lua, /era > Action Bars > Trinkets): a
    -- small bar of your trinket slots, each with its cooldown. A left-click
    -- opens the grid of what you carry for that slot (Modules/TrinketList.lua),
    -- a right-click the quick menu of these options; using a trinket stays on
    -- your action bars. Off by default, applies live, in a fight as well. Its
    -- place (trinketBarPosition) is kept once you move it. Your saved sets are
    -- this character's own (EraUIClassicCharDB.trinketSets) and any of them can
    -- answer to one of the ten Trinket Set keys above (Modules/TrinketKeys.lua).
    trinketBar = false,
    trinketBarBoth = true, -- Show Both Slots: both trinkets, not the first alone
    trinketBarRings = false, -- Show Your Rings: your two ring slots as well
    trinketBarGlow = true, -- Ready Glow: a slot glows for a few seconds as its cooldown runs out
    trinketBarTime = true, -- Time Left on Icon: the seconds left on a slot's icon
    -- How that time is written: "short" (18m, then seconds under a minute) or
    -- "clock" (17:43). Short to start with, the way a cooldown manager writes
    -- it, since a trinket's cooldown is minutes and the clock form is more
    -- than anyone reads at a glance.
    trinketBarTimeStyle = "short",
    trinketBarTwoRows = false, -- Two Rows: the slots in two lines instead of one
    trinketBarColumn = false, -- Up and Down: the slots in a column instead of a row
    trinketBarOpen = "hover", -- Open List: "hover" (point at a slot) or "click" (left-click it)
    trinketBarSize = 36, -- Icon Size: 24 to 56 (pixels)
    trinketGridColumns = 6, -- Icons per Row: how many tiles the swap list holds across (3 to 8)
    -- Queue in a Fight: the game refuses a gear swap in a fight, so a click in
    -- the grid keeps that trinket for the slot and it goes on the moment the
    -- fight ends. On, because it only acts where the grid used to refuse.
    trinketBarQueue = true,
    -- The cooldown alerts (Modules/TrinketAlerts.lua), all off: a short line
    -- in the middle of the screen as a trinket on the bar comes off cooldown,
    -- another thirty seconds before it does, the same words in your chat as
    -- well, and a small sound with them. Worn trinkets only, never what you
    -- carry.
    trinketBarReady = false, -- Say When One Is Ready
    trinketBarWarn = false, -- Warn Thirty Seconds Before
    trinketBarChat = false, -- Say It In Chat Too
    trinketBarSound = false, -- Play A Sound
    hideZoneText = false,
    maxCameraZoom = false,

    autoGossip = false,
    durabilityWarning = false,
    tooltipIDs = false,
    linkToggle = true, -- click a chat link again to close its tooltip
    webLinks = false, -- Clickable Web Links: web and Discord addresses in chat open a copy box (Modules/ExtraQoL.lua)
    chatArrowKeys = false, -- Arrow Keys in Chat: plain arrows move along the line and bring back sent lines (Modules/ExtraQoL.lua)
    updateCheck = true, -- Update Notice: say in chat when a newer EraUI is out (Core/SquirtVersions.lua)
    damageFont = "pepsi", -- the font of the damage and healing numbers
    junkValueSummary = false,
    showWelcomeOnLogin = false,
    matchFocusSize = true,
    questLog = true,
    bagsBank = true,
    merchantSkin = true,
    mailSkin = true,
    auctionHouse = true,
    groupFinderPvp = true,
    blizzardSettings = true,
    tooltipSkin = true,
    tooltipClassColours = false, -- Class-coloured Tooltips; off by default
    damageMeterSkin = false,
    otherWindows = true,
    trainingGuide = true,
    contextMenus = false, -- Context Menus (needs Dark Mode): dark right-click menus, the tooltips' bevel (Modules/ContextMenus.lua); off by default
    cleanMinimap = false,
    cleanMinimapStyle = "hover", -- Clean Minimap's style: "hover" (hide until hover, as before) or "drawer"
    minimapDrawerColumns = 5, -- the drawer's icons per row, 3 to 8
    squareMinimap = false, -- Square Minimap (needs Minimap): a square map in a thin dark frame, its fine line bronze in Classic and the Darkness grey in Dark Mode, buttons on its edges, other addons told it's square; off by default, applies live (a change in a fight waits for its end)
    squareMinimapScale = 100, -- Square Size (shown only while Square Minimap is ticked): the whole square, map, frame and buttons, 75 to 150 (percent), on top of Edit Mode's Minimap Size; only while the square is worn; unreadable: 100; applies live (a change in a fight waits for its end)
    autoSellJunk = false,
    autoRepair = false,
    ammoRestock = false, -- Ammo Restock: at a vendor selling your bow's arrows or your gun's shot, a panel beside the merchant tops your ammo up to Ammo to Carry with one click (Modules/AmmoRestock.lua); off by default, applies live
    ammoRestockTarget = 1000, -- Ammo to Carry (folded under Ammo Restock): all arrows or all shot counted together, 200 to 4000 in hundreds
    ammoRestockAuto = false, -- Buy When the Vendor Opens (folded under Ammo Restock): buys without the click; off by default
    vendorPrice = true,
    questLevels = true,
    bagSpace = true,
    bagItemLevels = false, -- Bag Item Levels; off by default, a saved choice is kept
    bagArrowArmourColour = false, -- Arrow Colour by Armour, under Bag Item Levels: upgrade arrows on body armour in the colour of its type (Modules/BagItemLevels.lua); off by default, applies live
    bagBigCounts = false, -- Big Stack Numbers, under Bag Item Levels: stack counts in the item level's font (Modules/BagItemLevels.lua); off by default, applies live
    characterItemLevels = false, -- Character Item Levels; off by default, a saved choice is kept
    statTracker = false, -- Stat Tracker: a small panel of the stats ticked below, updating live; drag to move; off by default, applies live
    statTrackerLayout = "list", -- "list" (a stat a line) or "line" (all on one line)
    statTrackerShow = "always", -- "always", "combat" (only in a fight) or "calm" (only out of one); always while /era is open
    statTrackerGains = true, -- a stat that goes up turns green with how much, for five seconds
    statTrackerTitle = true, -- the "Stats" title over the list
    statTrackerScale = 100, -- Panel Size, 50 to 150 (percent), in either layout
    statTrackerPerLine = 16, -- Stats per Line (One line only), 1 to 16; 16 (All) keeps them all on one line
    statTrackerNameColour = "auto", -- the stat names: "auto" (Match look: Classic gold, Dark Mode grey), "gold", "class", "white" or "custom"
    statTrackerNameCustomColour = "FFD100", -- Stat Name Colour's Custom: a hex colour, the Classic gold until one is picked
    -- The stats on the panel (Modules/StatTracker.lua STATS), the approved eight ticked.
    statTrackerStrength = false, statTrackerAgility = true, statTrackerStamina = true, statTrackerIntellect = false,
    statTrackerSpirit = false, statTrackerAttackPower = true, statTrackerCrit = true, statTrackerHit = true,
    statTrackerSpellPower = false, statTrackerSpellCrit = false, statTrackerArmor = true, statTrackerDodge = true,
    statTrackerParry = false, statTrackerBlock = false, statTrackerSpeed = true, statTrackerDurability = false,
    -- Healer Mana (Modules/HealerMana.lua, /era > Group & Invites > Healer
    -- mana): a floating panel of your healers' mana in a party or raid; off
    -- by default, applies live. Its place (healerManaPosition) is kept once
    -- you move it.
    healerMana = false,
    healerManaSelf = false, -- Include Me: your own line too, when you count as a healer
    healerManaAll = false, -- Every Mana User: everyone who uses mana, not just healers
    healerManaParty = true, healerManaRaid = true, -- Show in Party, Show in Raid
    healerManaWidth = 130, -- Bar Width, 100 to 240 pixels
    healerManaScale = 100, -- Size, 50 to 150 (percent)
    healerManaLow = 30, -- Low Mana Colour: amber at or under this percent, 0 (off) to 60
    -- Dispel Squares (Modules/DispelSquares.lua, /era > Group & Invites >
    -- Dispel squares): a square per group member, lit when you can cleanse
    -- them, a click casts it; off by default. Its place
    -- (dispelSquaresPosition) is kept once you move it.
    dispelSquares = false,
    -- Jump Counter (Modules/JumpCounter.lua, /era > Screen & Cursor >
    -- Screen > Jump counter): a box counting your jumps; off by default.
    -- The counts (jumpCounts) and its place (jumpCounterPosition) are kept.
    jumpCounter = false,
    jumpCounterAll = false, -- All Characters: a second line adding up every character's
    -- Healer Alerts (Modules/HealerAlerts.lua, /era > Group & Invites > Healer alerts); off by default.
    healerAlerts = false,
    healerAlertsChat = false, -- Say It In Group Chat
    healerAlertsLowMana = 30, -- Low Mana Warning: 20, 30 or 40 (percent)
    healerAlertsSound = false,
    -- Library Books and Compass Strip (/era > Map & Minimap); off by default.
    libraryBooks = false, -- Library Books (Modules/LibraryBooks.lua)
    compassStrip = false, -- Compass Strip (Modules/CompassStrip.lua); its place (compassStripPosition) is kept
    compassStripWidth = "medium", -- Width: "narrow", "medium" or "wide"
    -- Farm Mode (Modules/FarmMode.lua, /era > Map & Minimap > Farm mode):
    -- off by default; the mode itself always starts off. The minimap's
    -- spot (farmModePosition) is kept once you drag it.
    farmMode = false,
    farmModeSize = "medium", -- Minimap Size: "small", "medium" or "large" (35, 45 or 55% of the screen's height)
    farmModeGatherOnly = true, -- Only What I Can Gather: the route skips spots your skill is too low for
    farmModeAutoRoute = "off", -- Route: "off", "herb" or "ore", the route that starts with it
    -- Zone Quests (Modules/ZoneQuests.lua, /era > Quests); off by default.
    zoneQuests = false,
    zoneQuestsKeepCompleted = true,
    -- Loot Reminder (Modules/LootReminder.lua, /era > Bags & Vendors > Bags & Loot); off by default.
    lootReminder = false,
    lootReminderSound = true,
    dispelSquaresSolo = true, -- Show When Solo: your own square out of a group
    dispelSquaresPets = false, -- Include Pets
    dispelSquaresTips = true, -- Hover Box: who a square is and what each click does
    dispelSquaresSize = 22, -- Square Size, 14 to 40 pixels
    dispelSquaresPerRow = 10, -- Squares per Row, 1 to 20
    dispelSquaresGrow = "right", -- Grow: "right", "left", "down" or "up", the way new squares are added
    dispelSquaresLocked = false, -- the drag handle locked (a right-click on it)
    -- Honor & Marks (Modules/PvPMarks.lua, /era > Group & Invites): a small
    -- strip with your Honor and battleground marks; off by default, applies
    -- live. Its place (pvpMarksPosition) is kept once you drag it.
    pvpMarks = false,
    classColors = true,
    hideStatusMessages = true,
    afkScreen = true,        -- AFK Screen; on by default (the user's call), a saved choice is kept
    afkCameraNormal = false, -- off = slow circle (3 deg/s), on = normal (6 deg/s)
    afkTurnRight = false,    -- off = circle left, on = circle right
    afkZoom = true,          -- gently zoom in while away
    afk24Hour = false,       -- local time as 15:07 instead of 3:07 PM
    afkShowGuild = true,
    afkShowZone = true,
    afkShowDate = true,
    afkShowQuote = true,     -- a famous Classic line for your class above the hint
    miniGameFlight = "off",  -- Mini-games, On a Flight Path: "off", "whack" or "blast", the game that opens as you take off (Modules/MiniGames.lua); off by default, applies live
    miniGameSounds = true,   -- Mini-game Sounds: the games' sounds and voices; applies live
}

-- Visual choices are staged for the next UI load. Live modules keep a coherent
-- presentation until then; disabling never tries to undo protected hooks.
EraUI.reloadSettings = {}
for _, key in ipairs({"classicChatDragging", "floatingComboPoints", "classColourBorders", "darkMode", "actionBars", "minimap", "unitFrames", "castBars", "characterPanel",
    "friendlyNameplates", "enemyNameplates", "disableAggroHighlight", "lootWindow", "matchFocusSize",
    "professions", "trainer", "spellbook", "spellbookCombatDrag", "questDialogs", "questTracker",
    "classicDialogs", "gameMenu", "popups", "socialWindows", "talentWindow", "legacyWindow",
    "questLog", "bagsBank", "merchantSkin", "mailSkin", "auctionHouse",
    "groupFinderPvp", "blizzardSettings", "tooltipSkin", "damageMeterSkin", "otherWindows", "trainingGuide", "contextMenus"}) do
    EraUI.reloadSettings[key] = true
end
EraUI.settingDefaults = defaults
-- Settings nothing reads any more (the old profile name, and the one-panel
-- reminders' place and size, unread since 1.0.4): taken out of every saved
-- copy as EraUI loads, so they are neither kept nor backed up.
EraUI.retiredSettings = { "profile", "reminderX", "reminderY", "reminderScale" }

-- Blizzard's own switches (Options > Interface), mirrored in /era: the card
-- reads and writes the game's setting, so the two always match.
EraUI.cvarSettings = {
    classIconPortraitMine = "ReplaceMyPlayerPortrait",
    classIconPortraitOthers = "ReplaceOtherPlayerPortraits",
}
function EraUI:GetSavedSetting(key)
    if key == "showAllSpellRanks" and GetCVarBool then return GetCVarBool("ShowAllSpellRanks") end
    local cvar = self.cvarSettings[key]
    if cvar then return GetCVarBool ~= nil and GetCVarBool(cvar) and true or false end
    return EraUIDB and EraUIDB[key]
end

local function ApplyDefaults(target, source)
    for key, value in pairs(source) do
        if target[key] == nil then
            target[key] = value
        elseif type(value) == "table" and type(target[key]) == "table" then
            ApplyDefaults(target[key], value)
        end
    end
end

function EraUI:RegisterModule(name, module)
    module.name = name
    self.modules[name] = module
end

function EraUI:Print(message)
    local prefix = "|cffd8b25cEraUI:|r "
    DEFAULT_CHAT_FRAME:AddMessage(prefix .. tostring(message))
end

function EraUI:Status(message)
    if self:GetSetting("hideStatusMessages") then return end
    self:Print(message)
end

function EraUI:GetSetting(key)
    if self.loadedVisualSettings and self.reloadSettings[key] then
        return self.loadedVisualSettings[key]
    end
    return self:GetSavedSetting(key)
end

function EraUI:SetSetting(key, value)
    EraUIDB = EraUIDB or {}
    EraUIDB[key] = value
    if key == "advancedCastBar" and not value then
        EraUIDB.advancedCastTicks = false
        EraUIDB.advancedCastLatency = false
    end
end

-- Per-character swing timer settings, kept in this character's
-- SavedVariables (EraUIClassicCharDB.swing). The game keeps addon CVars only
-- until it closes (they never reach Config.wtf), so the CVar below, keyed by
-- character name + realm, and the settings recovery (Core/Persistence.lua)
-- only bring them back within one session. Versions before this kept them in
-- the CVar alone, so a full restart switched both timers off; that CVar is
-- still read once to move a choice over.
EraUI.charSettingKeys = { swingTimer = true, rangedSwingTimer = true }
local CHAR_SETTING_CVAR = "EraUICharSwing"
if C_CVar and C_CVar.RegisterCVar then
    local ok, value = pcall(C_CVar.GetCVar, CHAR_SETTING_CVAR)
    if not ok or value == nil then pcall(C_CVar.RegisterCVar, CHAR_SETTING_CVAR, "") end
end

local function CharSettingKey()
    return EraUI:CharacterIdentity()
end

-- This character's swing toggles as its SavedVariables hold them, or nil.
local function SavedSwing()
    local char = EraUIClassicCharDB
    local swing = type(char) == "table" and char.swing
    return type(swing) == "table" and swing or nil
end

-- The toggles in use written to this character's SavedVariables.
local function KeepSwing()
    if type(EraUIClassicCharDB) ~= "table" then EraUIClassicCharDB = {} end
    local now = EraUI.charSettings or {}
    EraUIClassicCharDB.swing = { swingTimer = now.swingTimer == true, rangedSwingTimer = now.rangedSwingTimer == true }
end

function EraUI:LoadCharSettings()
    self.charSettings = {}
    -- This session's recovery record first (it wins over SavedVariables the
    -- game may have lost), then SavedVariables, then the old CVar.
    local saved = (self.Persistence and self.Persistence.characterSwing) or SavedSwing()
    if saved then
        for key in pairs(self.charSettingKeys) do self.charSettings[key] = saved[key] == true end
        KeepSwing()
        return
    end
    if not (C_CVar and C_CVar.GetCVar) then return end
    local key, legacy = CharSettingKey()
    if not key then return end
    local ok, text = pcall(C_CVar.GetCVar, CHAR_SETTING_CVAR)
    if not ok or not text then return end
    local records = {}
    for entry in text:gmatch("[^;]+") do
        local k, payload = entry:match("^(.-):(.*)$")
        if k and payload then records[k] = payload end
    end
    local flags = (records[key] or records[legacy] or ""):match("^([01][01])$")
    if flags then
        self.charSettings.swingTimer = flags:sub(1, 1) == "1"
        self.charSettings.rangedSwingTimer = flags:sub(2, 2) == "1"
        -- Moved into SavedVariables (and an old name-only entry claimed).
        self:SaveCharSettings()
    end
end

function EraUI:SaveCharSettings()
    if self.Persistence and self.Persistence.resetting then return end
    KeepSwing()
    self:SaveSettings()
    if not (C_CVar and C_CVar.GetCVar and C_CVar.SetCVar) then return end
    local key, legacy = CharSettingKey()
    if not key then return end
    local existing = {}
    for entry in (C_CVar.GetCVar(CHAR_SETTING_CVAR) or ""):gmatch("[^;]+") do
        local k, payload = entry:match("^(.-):(.*)$")
        if k and payload then existing[k] = payload end
    end
    existing[legacy] = nil -- Claim the old name-only entry once, on migration.
    existing[key] = (self.charSettings.swingTimer and "1" or "0")
        .. (self.charSettings.rangedSwingTimer and "1" or "0")
    local parts = {}
    for k, payload in pairs(existing) do parts[#parts + 1] = k .. ":" .. payload end
    table.sort(parts)
    pcall(C_CVar.SetCVar, CHAR_SETTING_CVAR, table.concat(parts, ";"))
end

function EraUI:GetCharSetting(key)
    if not EraUI.charSettingKeys[key] then return EraUI:GetSetting(key) end
    return EraUI.charSettings and EraUI.charSettings[key] == true
end

function EraUI:SetCharSetting(key, value)
    if not EraUI.charSettingKeys[key] then return EraUI:SetSetting(key, value) end
    EraUI.charSettings = EraUI.charSettings or {}
    EraUI.charSettings[key] = value and true or false
    EraUI:SaveCharSettings()
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")

eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        -- A reset is consumed before any saved choices or aliases are loaded.
        EraUI.Persistence:PrepareReset()
        EraUIDB = EraUIDB or {}
        -- Split old combined settings without turning a previously disabled skin on.
        for key, legacy in pairs({trainer="professions", gameMenu="classicDialogs", popups="classicDialogs"}) do
            if EraUIDB[key] == nil then
                local value = EraUIDB[legacy]
                if value == nil then value = defaults[legacy] end
                EraUIDB[key] = value
            end
        end
        ApplyDefaults(EraUIDB, defaults)
        for _, key in ipairs(EraUI.retiredSettings) do EraUIDB[key] = nil end
        if not EraUIDB.advancedCastBar then
            EraUIDB.advancedCastTicks = false
            EraUIDB.advancedCastLatency = false
        end
        if EraUIDB.showAllSpellRanks == nil then
            EraUIDB.showAllSpellRanks = GetCVarBool and GetCVarBool("ShowAllSpellRanks") or false
        end
        EraUI.loadedVisualSettings = {}
        for key in pairs(EraUI.reloadSettings) do EraUI.loadedVisualSettings[key] = EraUIDB[key] end
        EraUI.db = EraUIDB
        -- The damage text font is read by the game as you log in.
        if EraUIDB.enabled ~= false and EraUI.ApplyCombatFont then EraUI:ApplyCombatFont() end
        EraUI:Status((EraUI.version == "dev" and "Development copy" or ("v" .. EraUI.version)) .. " loaded for WoW Forever beta.")
    elseif event == "PLAYER_LOGIN" then
        if not EraUI.Persistence.character and EraUI.LoadCharOnboarding then EraUI.LoadCharOnboarding() end
        EraUI.Persistence:LoadCharacter()
        EraUI:LoadCharSettings()
        if not EraUIDB or EraUIDB.enabled == false then return end
        for name, module in pairs(EraUI.modules) do
            if type(module.Initialize) == "function" then
                local ok, err = pcall(module.Initialize, module)
                EraUI.moduleResults[name] = { ok = ok, error = not ok and tostring(err) or nil }
                if not ok then
                    EraUI:Print(name .. " could not initialise: " .. tostring(err))
                end
            end
        end
        EraUI:SaveSettings()
    end
end)
