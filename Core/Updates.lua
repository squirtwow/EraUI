-- EraUI "What's new" notes.
-- Shown once after the addon version changes: what's new, what changed,
-- what was fixed, and what's coming. Styled like the other EraUI windows,
-- with the player's class colour on the stripe, title and button.
local _, EraUI = ...

local UPDATES = {
    {
        version = "1.13.1",
        sections = {
            { "Added", {
                "Added Debuff Thickness for Thick Aura Borders.",
                "Added Required Levels, Already Known, Unusable Items Tint, Disenchant Icons and Appearance Icons to Bag Item Levels.",
                "Added Wide Vendor Window.",
                "Added Bulk Buy, with saved amounts and Restock Saved Items.",
                "Added Loot Log.",
            } },
            { "Fixed", {
                "Fixed debuff borders showing white or the wrong colour with a RougeUI Inspired skin on.",
                "Fixed Classic Debuff Borders not showing with a RougeUI Inspired skin on.",
                "Fixed Thick Aura Borders doubling up with a RougeUI Inspired skin on.",
            } },
        },
    },
    {
        version = "1.13.0",
        sections = {
            { "Note", {
                "I've had all of these additions built locally for a while, and decided to release them publicly.",
            } },
            { "Added", {
                "Added a Battlegrounds page: Queue Helper, Battleground Timers and Flag Carriers.",
                "Added Battleground Reputation.",
                "Added Profession Cooldowns, Five Second Rule and Group Buffs.",
                "Added Flight Times and Gathering Tracking.",
                "Added Mob Type Colours.",
                "Added Currency Bar, Item Lock, Disenchant Button and Auto Weapon Buff.",
                "Added All Containers: opens sacks, pouches and picked lockboxes too.",
                "Added Clock Timers for buffs.",
                "Added White Zone Name.",
                "Added Combat Alert, FPS & Latency and Hide Red Errors.",
                "Added Block Guild Invites.",
                "Added Full to Numbers on the RougeUI Inspired frames.",
            } },
            { "Changed", {
                "Text Size on the RougeUI Inspired frames is now a slider, and goes smaller.",
                "Class-coloured Names is now on the Class Colours page and works on every frame look.",
            } },
            { "Fixed", {
                "Fixed class-coloured health bars showing the wrong colour for enemies in battlegrounds.",
                "Fixed Class-coloured Scoreboard.",
                "Fixed Dispel Squares not loading inside a battleground.",
            } },
        },
    },
    {
        version = "1.12.0",
        sections = {
            { "Added", {
                "Added RougeUI Inspired: RougeUI's dark Thick, Asuri and Classic frames for you, your target and focus, with lots of extras.",
                "Added RougeUI Inspired Bar and action button themes.",
                "Added Class-coloured Health.",
                "Added NPC Reaction Colours.",
                "Added Transparent Name Strip.",
                "Added Lighter Cooldowns.",
            } },
            { "Changed", {
                "Dark Mode now darkens the action bar's page arrows.",
                "Health Size and Power Size also resize the game's own health and mana text.",
            } },
            { "Fixed", {
                "Fixed the action bar cooldown swipe not covering the whole icon.",
            } },
        },
    },
    {
        version = "1.11.1",
        sections = {
            { "Added", {
                "Macro List: you can now name a macro before you make it.",
                "Classic Debuff Borders (Appearance > Style): your debuffs in the old 1.x border, a little thicker, with red for debuffs that have no type. Thanks to Trexy for the idea.",
            } },
            { "Changed", {
                "Training Guide: shows Forever's real trainer prices instead of old Classic ones.",
                "Dispel Squares: the debuff's icon now fills the square.",
            } },
            { "Fixed", {
                "Target frame: the health number no longer sits outside the frame next to the portrait with Status Text on Both. Thanks to Trexy for the report.",
            } },
        },
    },
    {
        version = "1.11.0",
        sections = {
            { "Added", {
                "Food & Drink (Action Bars): a pop-up list of the food and drink in your bags, strongest first, with what each one gives. A Potions tab too.",
                "Gold Tracker (Bags & Vendors): a window counting the gold and loot you make each session, with gold per hour and whether each item is worth more at the auction house or a vendor.",
                "Healer Alerts (Group & Invites): lines in the middle of the screen when you're out of line of sight, out of mana, stunned or silenced, or have aggro.",
                "Loot Reminder (Bags & Vendors): a big warning if you start a Hearthstone or teleport before looting a boss you killed.",
                "Library Books (Map & Minimap): every library book with where it is and whether you've handed it in, and a button to find the nearest one you still need.",
                "Compass Strip (Map & Minimap): a thin compass across the top of the screen pointing to your waypoint, tracked quest or picked book.",
                "Zone Quests (Quests): the quest tracker shows only the quests for the zone you're in.",
                "Look-around Minimap (Map & Minimap): hold Alt over the minimap to drag around or zoom out. It goes back when you move.",
                "Farm Mode (Map & Minimap): a big minimap with only one action bar, your unit frames and the cast bar, plus herb and ore routes for each zone.",
            } },
            { "Changed", {
                "Micro Menu: only the eight 1.x buttons in their old icons, with no bag slot. The rest are under Legacy & More in the game menu.",
            } },
        },
    },
    {
        version = "1.10.1",
        sections = {
            { "Added", {
                "Jump Counter (Screen & Cursor): A small box counting your jumps, with an option to add up every character's.",
            } },
        },
    },
    {
        version = "1.10.0",
        sections = {
            { "Added", {
                "Flyouts (Action Bars): hover an action bar button and click + to add a flyout of your own spells.",
                "Dispel Squares (Group & Invites): a square for each group member that lights up when you can cleanse them. Click to cleanse.",
            } },
            { "Changed", {
                "Item Marks: a locked item can no longer be sold, banked, mailed or traded.",
                "Action Rings: an empty ring now shows faint slots in the editor.",
            } },
            { "Fixed", {
                "The target's health number no longer goes past its frame.",
                "The target's buffs no longer jump up and down.",
                "Training Guide: priest spells taught by a quest now name the quest instead of a price.",
            } },
        },
    },
    {
        version = "1.9.1",
        sections = {
            { "Added", {
                "Dual spec in the classic talent window: view your other spec and Activate it.",
                "Honor & Marks (Group & Invites): your Honor and battleground marks in a small strip you can drag.",
                "Clickable Web Links (Chat & Names): web and Discord links in chat can be clicked to copy them.",
            } },
            { "Fixed", {
                "No more error flood or repeated \"has joined the battle\" lines when entering a battleground.",
                "Character window: pick your title again, from the new Titles tab beside Equipment Manager.",
                "Azeroth Blast: the oil goal shows an oil flask instead of a black square.",
                "Debuff Sizes on Nameplates finds Explosive Trap's fire again after Forever's 15 Dec update.",
            } },
        },
    },
    {
        version = "1.9.0",
        sections = {
            { "Added", {
                "Movable Windows: drag game windows and bags by their title.",
                "Waypoints: /way marks a spot with an arrow and a map pin.",
                "Merchant Search: a search box at vendors.",
                "Cheapest Items: marks your three cheapest stacks when your bags fill up.",
                "Easy Fishing: double right-click casts Fishing.",
                "Fishing Keys: one key casts, your Interact key clicks the bobber.",
                "Trinket Bar tooltips show the trinket's name, stats and effect.",
                "Item Marks: Alt and right-click an item to lock it, mark it or add a note.",
                "Bank Buttons: Deposit, Withdraw and Refill.",
                "Bank Viewer: /erabank shows every character's bank and bags.",
                "Quest Item Tooltips: which quest an item is for.",
                "Auction Prices on item tooltips.",
                "Command Palette: /erap opens any window or option by name.",
                "Macro List: over 700 ready-made macros by class, from Classic WoW Forever (CC BY 4.0).",
            } },
        },
    },
    {
        version = "1.8.16",
        sections = {
            { "Added", {
                "No What's New Pop-up (Screen & Cursor): What's New stays shut after an update. The Changelog button still opens it.",
                "Mail Favourites (Windows & Tooltips): saved names beside Send Mail fill the To box in one click.",
            } },
            { "Fixed", {
                "Casting Revive Pet no longer flips PET DEAD! to SUMMON PET!.",
                "Enemy Nameplates no longer spams errors in battlegrounds.",
                "Debuff Sizes on Nameplates no longer spams errors in battlegrounds.",
                "A debuff's time under its icon is no longer half hidden by its border.",
                "A few poster quests' paper no longer spills out of the quest window.",
            } },
        },
    },
    {
        version = "1.8.15",
        sections = {
            { "Changed", {
                "Debuff Sizes has more crowd control on Large and more key debuffs on Medium. Reset a list to get them.",
                "Debuff Sizes now shrinks long spell names to fit instead of cutting them off.",
            } },
            { "Fixed", {
                "Debuff Sizes no longer spams errors in battlegrounds and arenas. The game's own debuff icons show there.",
            } },
        },
    },
    {
        version = "1.8.14",
        sections = {
            { "Added", {
                "Debuff Sizes on Nameplates (Frames & Nameplates): crowd control big, key debuffs medium, the rest small, each size and list your own.",
            } },
        },
    },
    {
        version = "1.8.13",
        sections = {
            { "Added", {
                "Ammo Restock (Bags & Vendors > Vendors): at an ammo vendor, a panel tops your arrows or shot up to your amount.",
            } },
        },
    },
    {
        version = "1.8.12",
        sections = {
            { "Added", {
                "Context Menus (Windows & Tooltips): dark right-click menus and dropdown lists, in Dark Mode.",
            } },
            { "Fixed", {
                "The training guide lists Beast Training for hunters.",
                "The junk summary at a vendor no longer repeats, and says nothing when you have no junk.",
                "On the map's quest details, Rewards no longer sits over the quest text.",
            } },
        },
    },
    {
        version = "1.8.11",
        sections = {
            { "Fixed", {
                "Inspect: every slot shows its tooltip on the first hover.",
            } },
        },
    },
    {
        version = "1.8.10",
        sections = {
            { "Added", {
                "Trinket Bar (Action Bars > Trinkets): your trinkets and their cooldowns. Click a slot to swap from your bags.",
                "Trinket sets: save the trinkets you wear and put them on with one key.",
                "Healer Mana (Group & Invites): a small panel of your healers' mana, and who is drinking.",
            } },
            { "Fixed", {
                "Nameplates no longer stay on screen after a mob dies.",
            } },
        },
    },
    {
        version = "1.8.9",
        sections = {
            { "Fixed", {
                "The pet frame's bars sit inside the frame art again.",
            } },
        },
    },
    {
        version = "1.8.8",
        sections = {
            { "Added", {
                "Arrow Keys in Chat: move along your line without holding Alt.",
                "Dark Bag Buttons can also grey the bag icons on bag addon windows.",
            } },
            { "Changed", {
                "Options no longer say experimental.",
            } },
            { "Fixed", {
                "Bags: watched currencies no longer sit on top of your gold.",
                "Currency tab: clicking a currency shows its Show on Backpack box again.",
            } },
        },
    },
    {
        version = "1.8.7",
        sections = {
            { "Added", {
                "Plain Target Name Strip: target and focus names keep the game's colour.",
            } },
        },
    },
    {
        version = "1.8.6",
        sections = {
            { "Fixed", {
                "Character window: no modern glow after poisons or enchants.",
                "Spellbook: Poisons now shows on the General page.",
            } },
        },
    },
    {
        version = "1.8.5",
        sections = {
            { "Changed", {
                "Arrow Colour by Armour: tested and ready.",
            } },
        },
    },
    {
        version = "1.8.4",
        sections = {
            { "Added", {
                "Big Bag Numbers: stacks and cooldowns, big as item levels.",
                "Arrow Colour by Armour: upgrade arrows show armour type.",
                "Bag Item Levels: works in popular bag addons.",
            } },
            { "Fixed", {
                "Action Rings: professions work after new ranks.",
            } },
        },
    },
    {
        version = "1.8.3",
        sections = {
            { "Added", {
                "Ability Trail: your recent casts glide by as icons.",
                "Ability Trail for your party.",
                "Ability Trail border colours.",
                "Action Rings: hold a key for a ring of spells round your cursor.",
                "Plain AddOn List: no category headings.",
                "Hide Zzz in Cities: shows your level instead.",
                "Class-coloured friends, with their levels.",
                "Thank for Buffs: whispers thanks when someone buffs you.",
                "Name in Chat: your name before your party, raid and guild messages.",
            } },
            { "Changed", {
                "Azeroth Blast: specials fire when swapped with any piece.",
                "Azeroth Blast: some levels rebalanced to match.",
                "Azeroth Blast: clearer special pieces.",
            } },
            { "Fixed", {
                "Minimap drawer: catches a guide's missed map button.",
                "Minimap drawer: opens in busy cities.",
                "Dark Mode: scroll bar knobs no longer vanish.",
            } },
        },
    },
    {
        version = "1.8.2",
        sections = {
            { "Added", {
                "Open Clams: clams in your bags open by themselves out of a fight, with a clam button while you carry some. In /era > Bags & Vendors > Bags & Loot.",
            } },
            { "Changed", {
                "Dark Bag Buttons no longer needs Dark Mode.",
                "Training Guide updated for this week's Forever patch, with Poised and Shank added.",
            } },
        },
    },
    {
        version = "1.8.1",
        sections = {
            { "Fixed", {
                "Looting with EraUI's Loot Window no longer gives a Lua error or an empty loot box.",
                "Your name on the character window no longer sits on the line under the top band.",
            } },
        },
    },
    {
        version = "1.8.0",
        sections = {
            { "Added", {
                "Quest Item Sparkles: lootable quest items sparkle so they're easy to spot. On by default; the game's outlines are off while it's on.",
                "Herb and Ore Sparkles: the nearest herb or ore sparkles as you get close. (experimental)",
                "Flight mini-games: Whack-a-Gnome (Whack-a-Peon for the Alliance) and Azeroth Blast, in /era > Screen & Cursor > Mini-games. (experimental)",
                "The Legacy window (Y) in the 1.x look.",
                "Remember Minimap Zoom: keeps your minimap zoom between logins.",
                "A small seal on voiced quests in the classic quest log, with a quest voice addon that supports it.",
                "Hide Surnames can cover player tooltips too. (experimental)",
                "Key Bindings for the Classic Talents, Spellbook and Quest Log, and a one-time offer to set N for talents. (experimental)",
            } },
            { "Changed", {
                "The Classic look is rebuilt from the ground up. It looks and works the same, and your settings are kept.",
                "The Training Guide matches Forever's launch data.",
                "The spellbook and quest log keys open the game's own windows; the menu buttons still open the classic ones.",
                "The guild key works without changing your key bindings.",
                "The classic quest log remembers where you drag it.",
                "Combat Spell Dragging is off unless you turn it on. (experimental)",
                "The Professions window's side tabs are gone. Close and reopen it to get back from a profession's page.",
                "Nameplates, Class Reminders, Empty Slots and more do much less work in the background.",
                "Gryphons are lighter in Dark Mode.",
            } },
            { "Fixed", {
                "Your portrait's crowd control icon shows on Forever's launch client (no countdown there).",
                "The combined bag's empty slots, the profession book's spell buttons and the scoreboard's close button keep EraUI's look.",
                "Training Guide: missing trainer spells, High Order mage teleports and portals, and ranks you can buy on the same visit.",
                "The shaman totem bar no longer sits on the Classic action bars.",
                "Settings no longer slip back after a /reload, and swing timers stay on after a restart.",
                "No \"set up EraUI\" line at every login, and the welcome waits for the game's intro on a new character.",
                "Ticking Advanced Cast Bar turns on its tick marks and latency zone.",
                "Tooltip IDs show on comparison and quest reward tooltips every time.",
                "With Hide Surnames off, the game's My surname box keeps your choice.",
                "/eraui-classic reset no longer brings back What's New and the set up line, or switches windows back on after a restart.",
                "The queue eye goes straight back beside the minimap after Edit Mode changes.",
                "No dark strip above the Professions window.",
                "Small fixes to help text, /era search and the status report.",
            } },
        },
    },
    {
        version = "1.7.3",
        sections = {
            { "Added", {
                "Craft Batch Countdown on the Advanced Cast Bar: crafting a batch shows which one you're on (4 / 133) and the time left for them all.",
            } },
            { "Changed", {
                "Update Notice now hears of a newer EraUI from far more players, not just your guild and group.",
            } },
            { "Fixed", {
                "Movable World Map: opening the quest list no longer shifts the map out of its window.",
                "The target of target's name lines up under its bars again.",
                "Skill and reputation bars fill to the end when full.",
            } },
        },
    },
    {
        version = "1.7.2",
        sections = {
            { "Fixed", {
                "Minimap: no gold bar behind the zone name, the classic tracking glass is back, the calendar date and glow are fixed, the game's new event button gets its own spot, and the day/night icon scales with the minimap.",
                "The Who list keeps filling after a /who.",
                "Incoming heal and shield bars line up with the health bar again.",
                "Button cooldowns stay dark after a cast with No cast animation on buttons.",
                "Party role icons no longer stretch after a group change mid-fight.",
                "BLESSING! no longer counts Salvation as a blessing.",
            } },
            { "Changed", {
                "Battle Shout and Trueshot Aura reminders check the whole raid, since both buffs now reach everyone.",
                "Training Guide spells and levels match Forever's latest patch, and old trainer prices reset after a game update.",
            } },
        },
    },
    {
        version = "1.7.1",
        sections = {
            { "Added", {
                "Square Minimap (Map & Minimap), with a Square Size slider.",
                "Show me what's new walks you to each new option in /era, and glows in your class colour until you've looked.",
                "First-time players are offered a quick tour of /era.",
            } },
            { "Changed", {
                "Options that have been tested are no longer marked experimental. Only Raid-style Party Outline still is.",
            } },
            { "Fixed", {
                "\"just added\" shows next to new options again after an update.",
            } },
        },
    },
    {
        version = "1.7.0",
        sections = {
            { "Added", {
                "Thick Frames: thick dark unit frames with round corners and taller bars, plus Portrait Rings, Classic Party Frames and a class-colour Edge (experimental).",
                "Stat Tracker: a small panel of the stats you pick, updating live; drag it anywhere (Character & Spells, experimental).",
                "Upgrade Spell Ranks: a new rank you learn replaces the old one on your bars (Action Bars, experimental).",
                "Rounded Cast Bars: thick soft-cornered cast bars with the spell icon in its own tile (experimental).",
                "Thick Aura Borders: thick dark borders round your own buffs and debuffs (experimental).",
                "Raid-style Party Outline: flat bars and one thick dark outline round raid-style party frames (experimental).",
                "Cast Bar Colour: your cast bar in yellow, grey, your class colour or a colour you pick (experimental).",
                "Clean Minimap: a new Drawer style tucks your addon buttons into one minimap button, in a grid you can arrange (experimental).",
                "Dark Bag Buttons: in Dark Mode, darker grey bag icons, all alike, and a dark line on an open bag (experimental).",
            } },
            { "Changed", {
                "In Dark Mode your cast bar is now light grey; pick Yellow under Cast Bar Colour for the old look.",
                "Dark Windows also darkens the game's red buttons (Release Spirit, quest, mail, trade and more) and red X close buttons (experimental).",
                "With Match Focus Size, the focus frame shows only debuffs unless Use Larger Frame is ticked for it in Edit Mode.",
            } },
            { "Fixed", {
                "No more \"blocked\" message from the focus frame after levelling up in a fight.",
                "The target of target shows the right name when it becomes you, and Hide Surnames works there too.",
            } },
        },
    },
    {
        version = "1.6.0",
        sections = {
            { "Added", {
                "A new settings layout: grouped tabs, sub-tabs and one row per option, with a short walkthrough. Your settings are kept.",
                "Flat Bars: a plain, solid fill on unit-frame and cast bars (experimental).",
                "Dark Windows: in Dark Mode, EraUI's red buttons and pop-ups, the game menu, help tips, the spellbook and Professions go dark with the Darkness slider (experimental).",
                "Black Pages: black Spellbook and Professions pages (experimental).",
                "Thin Debuff Colours: your debuffs get the dark border with a thin line in their colour (experimental).",
                "More from Squirt lists Forever Enhanced Cursor and Forever Enhanced Cooldown Pulse.",
            } },
            { "Changed", {
                "Clean Minimap also hides the minimap buttons of Squirt's other addons until you hover the map.",
                "Reveal World Map steps aside while another map addon is already revealing the map.",
            } },
            { "Fixed", {
                "The target frame shows all five combo points again.",
                "No more \"blocked\" message after fights with a focus or target.",
                "With Friends & Guild on, the friends key opens the classic Friends List instead of the game's new social window.",
                "The sort bags button shows on the combined bag again.",
                "Trainer descriptions are no longer cut off.",
                "Switching Dark Menu Bar on or off applies at once.",
                "What's New and the update notice show the right version.",
            } },
        },
    },
    {
        version = "1.5.5",
        sections = {
            { "Added", {
                "In Dark Mode, light + and - on the minimap zoom buttons, and a dark ring on the day/night button.",
                "The heart and name in the \"Made with love by Squirt\" footer show in your class colour.",
            } },
            { "Changed", {
                "Dark Aura Borders give Boosted Rest the dark border instead of a red debuff ring.",
            } },
            { "Fixed", {
                "Hide Aggro Highlight keeps the aggro flash and your status glow hidden.",
            } },
        },
    },
    {
        version = "1.5.4",
        sections = {
            { "Added", {
                "Dark Menu Bar: in Dark Mode the menu bar buttons' frames darken with the Darkness slider (Action Bars page).",
            } },
            { "Changed", {
                "Dark Aura Borders: the grey line darkens with the Darkness slider, and icons are trimmed so their bright rim doesn't show.",
                "Tooltip borders darken with the Darkness slider in Dark Mode. Class-coloured borders keep their colour.",
            } },
        },
    },
    {
        version = "1.5.3",
        sections = {
            { "Added", {
                "Darkness slider for Dark Mode, from light grey to near black.",
                "Darken class colours too: class-coloured unit borders darken with the slider.",
            } },
            { "Changed", {
                "Dark Mode also darkens the minimap ring, zoom buttons, clock, reputation bar frame and latency bar.",
                "More from Squirt shows Forever Enhanced Cooldown Manager's new logo.",
            } },
            { "Fixed", {
                "Escape closes EraUI's windows without changing your key bindings.",
                "The Presets window closes when you change tab or close /era.",
            } },
        },
    },
    {
        version = "1.5.2",
        sections = {
            { "Added", {
                "Character Item Levels: item levels on your worn gear in the character window (off by default).",
                "Rogues: click POISON! to apply poisons, left-click main hand, right-click off hand (Needs testing, off by default).",
            } },
            { "Changed", {
                "Rogues: POISON! replaces the Poison Reminders panel, and stays on if you used it.",
                "/era reset, Reset toggles and /eraui-classic reset now ask before resetting.",
                "/era search shows just the cards, with no option boxes or gaps. Click a result's tab name to go there.",
            } },
            { "Fixed", {
                "Poison Supplies works again on Forever's new patch.",
                "Character window: Melee and Ranged Attack show your weapon skill again.",
                "Debuff borders show their type colour again (Magic, Curse, Poison, Disease) instead of always red.",
                "Spellbook and profession shift-click links, and Whisper in the Guild and Who lists, updated for Forever's new patch.",
                "Clickable reminders no longer leave an invisible click spot on screen in combat.",
                "Mage Conjure buttons no longer float over other cards.",
            } },
        },
    },
    {
        version = "1.5.1",
        sections = {
            { "Changed", {
                "Boss cast bars switch to Forever Enhanced Cooldown Manager's look when its Raid Timers option is ticked.",
                "Bag Space now uses the game's new Show Free Bag Space switch.",
                "Training Guide updated for the level 30 patch (druids get Primal Bite).",
            } },
            { "Fixed", {
                "Opening Professions from the spellbook works with the new patch.",
                "The backpack no longer shows your arrow count.",
                "Group Finder: the new Play Style choice has the Classic look, and the line under the role icons no longer sticks out.",
                "Training Guide and Talents show your new level straight after a level-up.",
                "The PvP icon updates straight away.",
            } },
        },
    },
    {
        version = "1.5.0",
        sections = {
            { "Added", {
                "Class Icon Portraits: two switches under Frames & Nameplates show class icons instead of faces. Mine is for your own unit frame, Others for other players'. They're the game's own options from Options > Interface, so both always match, and they change at once. Not in combat.",
            } },
            { "Changed", {
                "The /era window is streamlined: every option now lives with its topic, so things are easier to find. Can't spot something? Search still finds it all.",
                "The /era tabs are now Appearance, your class, Action Bars, Frames & Nameplates, Casting, Map & Minimap, Quests, Character & Spells, Bags & Vendors, Chat & Names, Group & Invites, Windows & Tooltips, Screen & Cursor and More from Squirt, each with a line under its title saying what's on it.",
                "Search also finds cards by their old names (some are shorter now, like Discard Junk When Full and Hide Surnames), and the Classic / Dark Mode choice and Update Notice. It takes colour or color and grey or gray, and shows each result's tab.",
                "Cursor Ring, Cast Progress Ring and Cursor Trail: their options show once you switch them on.",
                "Setup walkthrough: its pages follow the new tabs, and every option it offered is still there.",
                "Updating from an earlier EraUI? A one-time note at the top of /era points you to Search. It shows once.",
                "Class-coloured Unit Borders is greyed out until Dark Mode is on, as well as Unit Frames.",
            } },
            { "Fixed", {
                "Spellbook: your spellbook key (P) closes the spellbook from the Training Guide tab too (in combat, press it twice). In combat, the spells under the Training Guide can no longer be clicked through it.",
                "More from Squirt: the card's text no longer runs under its CurseForge button.",
            } },
        },
    },
    {
        version = "1.4.0",
        sections = {
            { "Added", {
                "AFK Screen, on by default: when you go AFK your interface and minimap fade away and EraUI shows its banner in your class colour, your character standing still, a card with your name, level, guild, zone, time away and the clock, and a famous World of Warcraft Classic line for your class. Move or press a key to come back. Its options are under Screen & Cursor.",
                "Bag Item Levels: the item level of the gear in your bags as a big number in the item's quality colour, a green or red arrow for upgrades, and a red icon on gear you can't equip. Off by default.",
                "Class reminders: Click pet reminders in combat, for hunters and warlocks. SUMMON PET!, PET DEAD! and PET LOW HEALTH! can be clicked mid-fight (Call Pet, Revive Pet, your demon, Mend Pet, Health Funnel). Off by default, and it needs Clickable reminders on.",
                "Aura Shadows (Needs testing): a soft shadow behind your buff and debuff icons, with Dark Aura Borders in Dark Mode.",
                "The EraUI logo in your addon list now matches the one on CurseForge.",
            } },
            { "Changed", {
                "The AFK Screen is switched on once for everyone updating. If you switch it off, it stays off.",
            } },
        },
    },
    {
        version = "1.3.0",
        sections = {
            { "Added", {
                "Class reminders: PET LOW HEALTH! for hunters (click: Mend Pet) and warlocks (click: Health Funnel), in combat too. It shows below 35% by default, adjustable from 20 to 60%. Off by default.",
                "Class reminders: Seal and Aura choices under Advanced, like Blessing. The alert names the one you picked.",
                "Class-coloured Tooltips: a player's tooltip border, name and class in their class colour. Off by default.",
                "Dark Aura Borders: a dark ring round your buff and debuff icons, on with Dark Mode.",
                "Coming soon in /era: AFK Screen and Bag Item Levels.",
            } },
            { "Fixed", {
                "Guild roster and /who: your own line no longer offers whisper, invite, promote or remove on yourself, and you can edit your own guild note.",
                "The update notice only trusts a whisper from your full name.",
                "/era Turn off recognises your character correctly.",
            } },
        },
    },
    {
        version = "1.2.2",
        sections = {
            { "Added", {
                "More from Squirt: Forever Enhanced Cooldown Manager is out, and its card gives you its CurseForge and GitHub links.",
                "Class reminders: Summon Incubus can be picked as your demon.",
            } },
            { "Changed", {
                "Class reminders: all reminders, the Poison Reminders panel too, hide while you're on a flight path and come back a moment after you land.",
                "Class reminders: Forever's own spell ranks are recognised: Trueshot ranks 1 and 2, Seal of Righteousness, Wisdom, Command and Fury, Retribution and the resistance auras, Ice Armor and Aspect of the Beast.",
            } },
            { "Removed", {
                "Class reminders for spells WoW Forever doesn't have: Summon Water Elemental (mage), Fire and Earth Elemental Totem (shaman), and the Blessing of Sanctuary and Felguard choices.",
            } },
        },
    },
    {
        version = "1.2.1",
        sections = {
            { "Added", {
                "Discord: a Discord button in the /era footer beside Changelog and at the bottom of What's New, and /era discord. Found a bug or have an idea? It gives you the invite to copy.",
                "Class reminders: on Any, clicking a blessing, weapon imbue or demon reminder casts the only one you know, or the one you cast last. Until you've cast one, hovering the reminder says what to do.",
            } },
            { "Changed", {
                "Class reminders: blessings are always click-cast as the normal blessing, never a Greater Blessing that needs Symbol of Kings. Priests, mages and druids click-cast a group buff (Prayer of Fortitude, Arcane Brilliance, Gift of the Wild) only while carrying its reagent.",
                "Class reminders: a warrior's Battle Shout says \"Not enough rage\", with its own \"Say when you're out of rage\" option.",
                "Update notice: only believes a version from your guild, party, raid or instance group, or a whisper from yourself.",
                "More from Squirt: Forever Enhanced Cooldown Manager has its own icon and opens with /ccm.",
                "Clean minimap also tucks away Forever Enhanced Cooldown Manager's minimap button, and no longer fades an addon's minimap button while you drag it.",
            } },
            { "Fixed", {
                "Setup: the \"log out now?\" question for a new damage font and its \"Yes, log out\" button no longer stay on screen after you leave setup, or come back after a fight.",
            } },
        },
    },
    {
        version = "1.2.0",
        sections = {
            { "Added", {
                "Damage text font: pick the font of the damage and healing numbers, your own heals included. Pepsi by default, plus Bangers, Luckiest Guy, Lilita One, Titan One, Black Ops One, Russo One, Bungee, Permanent Marker and Press Start 2P, and the game's Skurri, Morpheus, Friz Quadrata and Arial Narrow. /era > Text & Camera. A new font shows after you log out and back in.",
                "Damage text size slider, with a sample number that grows and shrinks as you drag. The size applies straight away.",
                "Setup: a new Damage & healing text page. If you pick a new font, the last page offers to log out so you can see it.",
                "Training Guide: spells you learn from a class quest (Bear Form, Teleport: Moonglade, warrior stances, hunter pet skills, shaman totems, warlock demons and more) show the quest's name and where it starts, for your race and faction, including Skyborne. Hover to see who gives it.",
                "Click Links Again to Close: click an item or spell link in chat again to close its tooltip. /era > Quality of Life, on by default.",
                "Class reminders: \"Not enough mana\" shows under a reminder until you can cast it. Option \"Say when you're out of mana\", on by default.",
                "Update notice: tells you in chat when someone in your guild or group has a newer EraUI. The tick under the Presets button in /era, on by default.",
                "More from Squirt: a new tab at the bottom of /era with my other addons. Forever Enhanced Cooldown Manager is coming soon.",
            } },
            { "Changed", {
                "Class reminders: clicking a reminder for a buff you're missing now casts it on you, even with someone else targeted.",
                "Training Guide: quest spells no longer count as unknown trainer prices in the totals.",
                "The Changelog button now sits in the middle of the /era footer.",
            } },
            { "Fixed", {
                "A Lua error after phasing or changing zones.",
            } },
        },
    },
    {
        version = "1.1.0",
        sections = {
            { "Added", {
                "Presets: Classic + Quality of Life, Classic look only, or Quality of Life only (keeps Blizzard's modern interface). The first page of /era setup, or use the Presets button in /era, which shows your current preset. Your Quality of Life choices are never changed.",
                "Classic Damage Meter: optional Classic look for Blizzard's damage meter, including extra windows and the spell breakdown. /era > Interface, off by default.",
                "Quest tracker choice: with Questie installed, choose the Classic Tracker or Questie's own tracker, in /era setup or when turning Quest Tracker on. Questie's tracker currently lists no quests on WoW Forever, so the Classic Tracker is recommended.",
                "Other Windows: a switch for the Classic look on windows without one of their own (trade, taxi, macros, calendar, achievements, collections and more). /era > Interface, on by default.",
            } },
            { "Changed", {
                "Important Debuffs on Portraits works in combat, using the game's own secure display. Enemy targets show stuns first, then fears, silences and roots. Friendly units show any crowd control, and your portrait shows what is controlling you. The icon covers the level badge while shown.",
                "Movable World Map: resizing scales the whole map window. Your saved size carries over.",
                "Options that need a Classic piece (for example Training Guide needs the Classic Spellbook) are greyed out while it is off.",
                "\"QoL\" is now spelled out as Quality of Life.",
                "Lighter player power bar updates.",
            } },
            { "Fixed", {
                "The world map no longer jumps to its default spot in combat, and no longer causes blocked map messages.",
                "Level-up \"tainted by EraUI\" error when using Questie's tracker.",
                "Important Debuffs on Portraits error from 1.0.6.",
            } },
            { "Removed", {
                "Trainer troubleshooting text from the status window.",
            } },
        },
    },
    {
        version = "1.0.6",
        sections = {
            { "Added", {
                "Cast Progress Ring: class/custom colours, size and opacity controls. Fills during casts, drains during channels, with no interruption flash.",
                "Cursor Trail: independent toggle, class/custom colours, size, opacity and fade controls.",
                "Discard Cheapest Junk: frees the lowest-value grey stack on the initial right-click of a known lootable corpse when bags are full. Falls back to the next loot click when loot rights are unavailable. Includes Shift bypass, a chat receipt and one-stack-per-loot-window limit.",
                "Important Debuffs on Portraits: crowd-control icons and countdowns on player, target, focus and party portraits, marked Needs testing.",
                "Changelog button in /era.",
                "Discord button in the status window.",
                "All new gameplay/cursor options default off.",
            } },
            { "Fixed", {
                "Player cast bar jumping vertically.",
                "XP/status bar jumping to the screen top.",
                "Train-button hover highlighting while preserving purchases and profession confirmations.",
                "Class-tool navigation closing settings.",
                "Quest-level labels causing tracker rebuilds or recursive layout, with prefixes respecting available space.",
                "Added a centred scroll hint when more settings are below the viewport.",
            } },
            { "Changed", {
                "Removed redundant Configure shortcuts for Druid, Warrior, Paladin, Shaman, Priest and Warlock.",
                "Clearly labelled Hunter feeding and Mage conjuring/trade sections.",
                "Hidden ineffective Rogue/Shaman group-reminder options and unsupported Rogue reminder clicking.",
                "Prevented duplicate Rogue missing-poison alerts while preserving saved choices and supply tools.",
            } },
        },
    },
    {
        version = "1.0.5",
        sections = {
            { "New", {
                "Optional Clickable reminders (outside combat): enable it in your class-reminder options, then click supported icons to cast. It starts off; drag the text to move alerts. Preview alerts never cast.",
                "Hunters have a separate PET DEAD! reminder with Revive Pet, configurable under Advanced. SUMMON PET! now covers missing pets without duplicating the death alert.",
                "Questie's quest-log actions open the selected quest in the Classic quest log when enabled. Objective and map-icon clicks keep their map navigation.",
            } },
            { "Changed", {
                "Reminder icons use a subtle hover highlight without a tooltip. Choose a blessing, imbue or demon under Advanced for its click action. Targetable group buffs use your friendly living target, otherwise yourself.",
                "/era reset restores default settings and reloads automatically. Use it outside combat; a failed reset request keeps your settings and does not reload.",
            } },
            { "Fixed", {
                "Compact Classic trainers use Blizzard's native selection and purchase controls, with pet levels and training-point costs. Opening, empty-filter messages and combat presentation are improved.",
                "Questie tracker compatibility is included in EraUI: duplicate Blizzard tracking stays hidden in and out of combat and returns when Questie's tracker is disabled. Show Blizzard Timer is respected.",
                "Map quest descriptions and rewards scroll within the full available panel height, above the bottom action buttons.",
                "Map Reveal waits for native zoom data before refreshing, preventing an early-login map error.",
                "Player debuff borders no longer calculate with restricted icon dimensions, preventing secret-number errors.",
                "Reset keeps live settings valid until reload and prevents queued or logout saves from bringing old choices back. Clickable-reminder preferences are included in settings recovery.",
            } },
        },
    },
    {
        version = "1.0.4",
        sections = {
            { "New", {
                "Training Guide is a searchable tab inside the Classic spellbook. Bundled Forever spell levels populate immediately, with availability groups and reference cost totals (? marks unverified prices).",
                "Class Reminders rebuilt: big class-coloured alerts with the spell icon, shown while something is missing.",
                "Pick which aspect, blessing, imbue or demon to track, and the alert uses that name.",
                "Class reminders cover learned buffs, pets, supplies and weapon coatings. Shaman Advanced options include a separate Windfury Totem reminder.",
            } },
            { "Changed", {
                "Tooltips and Training Guide now default to enabled for fresh settings and resets. Existing saved choices are respected; change either option in /era and reload.",
                "Reminder options sit below Class Reminders & Buffs in your class tab, with individual reminders under Advanced.",
                "Drag any alert to move it, pick Small, Normal or Large, and reset positions any time. Alerts stay hidden in combat by default.",
            } },
            { "Fixed", {
                "What's New fits within the screen, with scrollable notes and a fixed title and Got it button.",
                "The quest sidebar overlays the full-width map, keeping its window steady without squeezing the artwork into empty bands.",
                "Player channel progress keeps one clock and a stable scale when damage changes the remaining time.",
                "Map artwork resizes with its border. Normal and expanded layouts are remembered separately, and the Map Pin hover highlight stays on its button.",
                "Player level text stays gold after leveling. Player debuff borders and aura hover boxes now use Classic styling. Tooltips applies the same dark, grey-bordered style to regular tooltips.",
                "Expanded class options and search results scroll above the footer. Mage conjure controls hide during combat while settings remain usable.",
                "Reminders detect dead pets, selected demons and imbues, and the correct off-hand coating. Group checks filter unavailable members; Soulstone needs one protected checked member.",
                "Hunter feeding reads Forever's current pet happiness and food APIs. It stays clear of settings; right-click to unlock, drag or scroll to arrange it, then left-click to lock.",
                "Training Guide filters unverified seasonal learning levels. Tooltip borders now have a thin grey bevel and softened corners.",
                "Settings recovery now includes reminder choices and positions, map size and movable-bar layouts.",
                "Class-tool preferences and supply quantities are recovered per character, including the realm.",
            } },
        },
    },
    {
        version = "1.0.3",
        sections = {
            { "Changed", {
                "Smoother performance - a lot of work that ran every frame now runs only when something changes or a few times a second.",
            } },
            { "Fixed", {
                "Combo points no longer vanish mid-fight when the client hides the value.",
                "Elite and boss target frames keep their art in combat instead of dropping to the normal frame.",
                "Pet and target-of-target art refresh after summons and target changes.",
                "The player frame name no longer goes blank or shows as Unknown.",
                "Hide Secondary Names now reliably hides the surname on the player and target frames, and no longer switches itself back off.",
                "Your level updates on the character sheet the moment you ding with it open.",
                "Inspecting a second player updates the name and talents instead of keeping the previous one.",
            } },
        },
    },
    {
        version = "1.0.2",
        sections = {
            { "Fixed", {
                "Target frame name no longer sticks to the previous target after targeting yourself.",
            } },
        },
    },
    {
        version = "1.0.1",
        sections = {
            { "New", {
                "Movable world map - drag it by the header and resize it from the corners.",
                "Red combo points - switch the floating orbs to red in your class settings.",
            } },
            { "Changed", {
                "Quiet Mode is now on by default.",
                "Swing timers are now per character - each of your characters keeps its own setting.",
            } },
            { "Fixed", {
                "The action bar band and gryphons no longer vanish after dragging a spell.",
                "The welcome and first-run setup now appear only once per character.",
            } },
            { "Coming soon", {
                "Class reminders - being redesigned.",
                "Reveal world map - being worked on.",
            } },
        },
    },
}

-- Grey when the class can't be read (a secret value is never used as a key)
-- or has no colour.
local function ClassColour()
    local _, class = UnitClass("player")
    if issecretvalue and issecretvalue(class) then return 0.7, 0.7, 0.7 end
    local c = (CUSTOM_CLASS_COLORS and CUSTOM_CLASS_COLORS[class])
        or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class])
    if c then return c.r, c.g, c.b end
    return 0.7, 0.7, 0.7
end

-- The running version's notes; a version without notes of its own (a
-- development copy, "dev") gets the newest, as the list below does.
local function EntryForVersion()
    for _, entry in ipairs(UPDATES) do
        if entry.version == EraUI.version then return entry end
    end
    return UPDATES[1]
end

-- Whether version a is later than b ("1.10.0" after "1.9.2"; "1.7" is
-- "1.7.0"). Anything that isn't a version number ("dev", "") is never later
-- nor earlier.
local function Parts(version)
    if type(version) ~= "string" or not version:match("^%d+[%.%d]*$") then return nil end
    local parts = {}
    for n in version:gmatch("%d+") do parts[#parts + 1] = tonumber(n) end
    return parts
end
function EraUI.NewerVersion(a, b)
    local pa, pb = Parts(a), Parts(b)
    if not (pa and pb) then return false end
    for i = 1, math.max(#pa, #pb) do
        local x, y = pa[i] or 0, pb[i] or 0
        if x ~= y then return x > y end
    end
    return false
end
-- The release What's New shows (its title), and the newest release before
-- the running version ("just added" counts from it when an account's last
-- version is unknown: Core/Integration.lua).
function EraUI.ReleaseVersion() return EntryForVersion().version end
function EraUI.PreviousRelease()
    for _, entry in ipairs(UPDATES) do
        if EraUI.NewerVersion(EraUI.version, entry.version) then return entry.version end
    end
    return UPDATES[2] and UPDATES[2].version or ""
end

-- The current release and the couple before it, so an update that skipped a
-- session still shows what changed.
local HISTORY = 3
local function Entries()
    local list = {}
    local start
    for i, entry in ipairs(UPDATES) do
        if entry.version == EraUI.version then start = i; break end
    end
    if not start then start = 1 end
    for i = start, math.min(#UPDATES, start + HISTORY - 1) do
        list[#list + 1] = UPDATES[i]
    end
    return list
end

local window

local function Build()
    window = CreateFrame("Frame", "EraUIUpdates", UIParent, "BackdropTemplate")
    window:SetSize(560, 380)
    window:SetPoint("CENTER")
    -- Settings and its nested controls use DIALOG, including independently
    -- layered class-tool buttons. Raising a peer window can leave those children
    -- above its backdrop; use the foreground dialog layer for the whole tree.
    window:SetFrameStrata("FULLSCREEN_DIALOG")
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    window:SetMovable(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    window:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    window:SetBackdropColor(.026, .029, .037, 1)
    window:SetBackdropBorderColor(.19, .20, .24, 1)
    window:Hide()
    table.insert(UISpecialFrames, "EraUIUpdates")

    local stripe = window:CreateTexture(nil, "ARTWORK")
    stripe:SetPoint("TOPLEFT", 1, -1)
    stripe:SetPoint("TOPRIGHT", -1, -1)
    stripe:SetHeight(3)
    window.stripe = stripe

    local function Text(size, r, g, b, x, y, width, parent)
        local t = (parent or window):CreateFontString(nil, "OVERLAY")
        local font, _, flags = GameFontHighlight:GetFont()
        t:SetFont(font, size, flags or "")
        t:SetTextColor(r, g, b)
        t:SetJustifyH("LEFT")
        t:SetPoint("TOPLEFT", x, y)
        if width then t:SetWidth(width) end
        return t
    end

    window.eyebrow = Text(11, 1, 1, 1, 28, -28)
    window.eyebrow:SetText("WHAT'S NEW")
    window.title = Text(26, 1, 1, 1, 28, -48)
    window.title:SetWidth(500)

    local scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 28, -92)
    scroll:SetPoint("BOTTOMRIGHT", -44, 70)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScrollRange(), self:GetVerticalScroll() - delta * 40)))
    end)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(488, 1)
    scroll:SetScrollChild(content)
    window.scroll, window.content = scroll, content

    -- Only note text belongs to the scrolling child. Keep the heading and
    -- dismissal button outside it so long release histories cannot hide them.
    local flow = {}
    local function Note(size, r, g, b, indent, text, gap)
        local t = Text(size, r, g, b, indent, 0, 488 - indent, content)
        t:SetText(text)
        flow[#flow + 1] = { text = t, indent = indent, gap = gap }
        return t
    end
    window.blocks = {}
    local entries = Entries()
    for index, entry in ipairs(entries) do
        if index > 1 then
            Note(15, 1, .82, 0, 0, "EraUI " .. entry.version, 11)
        end
        for _, section in ipairs(entry.sections) do
            local header = Note(13, 1, .82, 0, 0, section[1], 11)
            local lines = {}
            for _, text in ipairs(section[2]) do
                local line = Note(12, .86, .88, .93, 16, "• " .. text, 6)
                lines[#lines + 1] = line
            end
            flow[#flow + 1] = { gap = 12 }
            window.blocks[#window.blocks + 1] = { header = header, lines = lines }
        end
        if index < #entries then flow[#flow + 1] = { gap = 8 } end
    end

    function window:LayoutNotes()
        local width = math.min(560, math.max(1, UIParent:GetWidth() - 40))
        local contentWidth = math.max(1, width - 72)
        self:SetWidth(width)
        -- Where the question would run into the buttons (a narrow screen, or
        -- Show me there too) it goes; the buttons stay.
        if self.ask then
            local room = width - 28 - 120 - 8 - 88 - ((self.showMe and self.showMe:IsShown()) and (8 + 88) or 0)
            local need = 28 + (self.ask.GetStringWidth and self.ask:GetStringWidth() or 170) + 12
            self.ask:SetShown(need <= room)
        end
        self.title:SetWidth(math.max(1, width - 56))
        content:SetWidth(contentWidth)
        local y = 0
        for _, row in ipairs(flow) do
            if row.text then
                row.text:SetWidth(math.max(1, contentWidth - row.indent))
                row.text:ClearAllPoints()
                row.text:SetPoint("TOPLEFT", row.indent, -y)
                y = y + math.max(12, row.text:GetStringHeight() or 12)
            end
            y = y + row.gap
        end
        content:SetHeight(math.max(1, y))
        self:SetHeight(math.min(640, math.max(1, UIParent:GetHeight() - 40), math.max(240, y + 162)))
        scroll:UpdateScrollChildRect()
        scroll:SetVerticalScroll(math.min(scroll:GetVerticalScroll(), scroll:GetVerticalScrollRange()))
    end
    window:RegisterEvent("UI_SCALE_CHANGED")
    window:RegisterEvent("DISPLAY_SIZE_CHANGED")
    window:SetScript("OnEvent", function(self)
        if self:IsShown() then self:LayoutNotes() end
    end)

    local button = CreateFrame("Button", nil, window, "BackdropTemplate")
    button:SetSize(120, 34)
    button:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -28, 20)
    button:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("CENTER")
    label:SetText("Got it")
    button:SetScript("OnClick", function() window:Hide() end)
    local function Hover(self)
        local r, g, b = ClassColour()
        self:SetBackdropColor(r * .3, g * .3, b * .3, 1)
    end
    local function Unhover(self)
        local r, g, b = ClassColour()
        self:SetBackdropColor(r * .2, g * .2, b * .2, 1)
    end
    button:SetScript("OnEnter", Hover)
    button:SetScript("OnLeave", Unhover)
    window.button = button

    -- Where to go with a bug or an idea: the question on the left, the
    -- Discord button beside Got it on the right.
    local ask = Text(12, .62, .64, .70, 28, 0)
    ask:ClearAllPoints()
    ask:SetPoint("BOTTOMLEFT", 28, 31)
    ask:SetText("Found a bug or have an idea?")
    window.ask = ask
    -- Show me, beside Got it while the release has new options in /era:
    -- What's New closes and /era walks you to each one (Core/SettingsTour.lua).
    local showMe = CreateFrame("Button", nil, window, "BackdropTemplate")
    showMe:SetSize(88, 34)
    showMe:SetPoint("RIGHT", button, "LEFT", -8, 0)
    showMe:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    local showLabel = showMe:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    showLabel:SetPoint("CENTER")
    showLabel:SetText("Show me")
    showMe.label = showLabel
    showMe:SetScript("OnClick", function()
        window:Hide()
        local tour = EraUI.SettingsTour
        if tour and tour.OpenNews then tour.OpenNews() end
    end)
    showMe:SetScript("OnEnter", Hover)
    showMe:SetScript("OnLeave", Unhover)
    showMe:Hide()
    window.showMe = showMe
    local discord = CreateFrame("Button", nil, window, "BackdropTemplate")
    discord:SetSize(88, 34)
    discord:SetPoint("RIGHT", button, "LEFT", -8, 0)
    discord:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    local discordLabel = discord:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    discordLabel:SetPoint("CENTER")
    discordLabel:SetText("Discord")
    -- The invite is a Blizzard popup in a lower layer than this window, so
    -- close What's New first or the popup opens hidden behind it.
    discord:SetScript("OnClick", function()
        window:Hide()
        if EraUI.ShowDiscord then EraUI.ShowDiscord() end
    end)
    discord:SetScript("OnEnter", Hover)
    discord:SetScript("OnLeave", Unhover)
    window.discord = discord
end

local function Show()
    if not window then Build() end
    local r, g, b = ClassColour()
    window.stripe:SetColorTexture(r, g, b, 1)
    window.eyebrow:SetTextColor(r, g, b)
    window.title:SetText("EraUI " .. EntryForVersion().version)
    window.title:SetTextColor(r, g, b)
    window.button:SetBackdropColor(r * .2, g * .2, b * .2, 1)
    window.button:SetBackdropBorderColor(r, g, b, 1)
    window.discord:SetBackdropColor(r * .2, g * .2, b * .2, 1)
    window.discord:SetBackdropBorderColor(r, g, b, 1)
    -- Show me only when this release added options this character has; its
    -- words in the class colour too, so it stands out from Got it.
    local tour = EraUI.SettingsTour
    local news = tour and tour.NewsCount and tour.NewsCount() or 0
    window.showMe:SetShown(news > 0)
    window.showMe:SetBackdropColor(r * .2, g * .2, b * .2, 1)
    window.showMe:SetBackdropBorderColor(r, g, b, 1)
    window.showMe.label:SetTextColor(r, g, b)
    window.discord:ClearAllPoints()
    window.discord:SetPoint("RIGHT", news > 0 and window.showMe or window.button, "LEFT", -8, 0)
    window:Show()
    window:Raise()
    window:LayoutNotes()
    window.scroll:SetVerticalScroll(0)
end

EraUI.ShowUpdateNotes = Show

-- Holidays ------------------------------------------------------------------------
-- A thank-you for the festive season (Squirt, 6 Dec 2026), the same one
-- Forever Enhanced Cooldown Manager shows. Once a season per account, from
-- 20 December to 5 January, a few seconds after logging in, never in a
-- fight, after the welcome or What's New if one is open. Whichever of the two
-- addons shows it first leaves a mark (SQUIRT_HOLIDAY_SHOWN), and the other
-- only marks its season seen, so a player with both sees it once. The season
-- seen is kept in EraUIDB.holidaySeen. /era holiday shows it any time.
local holiday

-- The season this date falls in (the year its December is in), or nil.
local function Season()
    local now = type(date) == "function" and date("*t")
    if type(now) ~= "table" then return nil end
    if now.month == 12 and now.day >= 20 then return now.year end
    if now.month == 1 and now.day <= 5 then return now.year - 1 end
end

local function HolidaySeen()
    return type(EraUIDB) == "table" and type(EraUIDB.holidaySeen) == "number" and EraUIDB.holidaySeen or nil
end

local function BuildHoliday()
    holiday = CreateFrame("Frame", "EraUIHoliday", UIParent, "BackdropTemplate")
    holiday:SetSize(420, 300)
    holiday:SetPoint("CENTER", 0, 80)
    holiday:SetFrameStrata("FULLSCREEN_DIALOG")
    holiday:SetToplevel(true)
    holiday:SetClampedToScreen(true)
    holiday:EnableMouse(true)
    holiday:SetMovable(true)
    holiday:RegisterForDrag("LeftButton")
    holiday:SetScript("OnDragStart", holiday.StartMoving)
    holiday:SetScript("OnDragStop", holiday.StopMovingOrSizing)
    holiday:SetScript("OnHide", function(self) self:StopMovingOrSizing() end)
    holiday:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    holiday:SetBackdropColor(.026, .029, .037, 1)
    holiday:SetBackdropBorderColor(.19, .20, .24, 1)
    holiday:Hide()
    table.insert(UISpecialFrames, "EraUIHoliday")

    local stripe = holiday:CreateTexture(nil, "ARTWORK")
    stripe:SetPoint("TOPLEFT", 1, -1)
    stripe:SetPoint("TOPRIGHT", -1, -1)
    stripe:SetHeight(3)
    holiday.stripe = stripe

    -- A night sky fading down into the window's own colour, with snow
    -- falling through it.
    local sky = CreateFrame("Frame", nil, holiday)
    sky:SetPoint("TOPLEFT", 1, -4)
    sky:SetPoint("BOTTOMRIGHT", -1, 1)
    sky:SetClipsChildren(true)
    local glow = sky:CreateTexture(nil, "BACKGROUND")
    glow:SetPoint("TOPLEFT")
    glow:SetPoint("TOPRIGHT")
    glow:SetHeight(190)
    glow:SetColorTexture(1, 1, 1, 1)
    if glow.SetGradient and CreateColor then
        glow:SetGradient("VERTICAL", CreateColor(.026, .029, .037, 0), CreateColor(.10, .16, .34, .9))
    else
        glow:SetColorTexture(.10, .16, .34, .4)
    end
    -- Flakes of a few sizes, each falling at its own speed from its own
    -- spot, over and over; only while the window shows.
    for i = 1, 26 do
        local flake = sky:CreateTexture(nil, "ARTWORK")
        local size = 2 + (i * 7) % 4
        flake:SetSize(size, size)
        flake:SetColorTexture(1, 1, 1, .35 + ((i * 13) % 5) * .1)
        flake:SetPoint("TOPLEFT", sky, "TOPLEFT", ((i * 53) % 410) + 4, 8)
        local fall = flake:CreateAnimationGroup()
        fall:SetLooping("REPEAT")
        local move = fall:CreateAnimation("Translation")
        move:SetOffset(((i % 3) - 1) * 14, -300)
        move:SetDuration(6 + (i * 11) % 7)
        move:SetStartDelay((i * 0.37) % 5)
        fall:Play()
    end

    -- Everything else sits in front of the snow.
    local front = CreateFrame("Frame", nil, holiday)
    front:SetAllPoints()
    front:SetFrameLevel(sky:GetFrameLevel() + 2)

    -- A row of the season's things from the game: fireworks, a gift, a
    -- snowball, each bobbing a little, out of step with the others.
    local ICONS = { 135989, 133202, 132387, 135808, 136006 }
    local row = CreateFrame("Frame", nil, front)
    row:SetSize(#ICONS * 44 - 10, 34)
    row:SetPoint("TOP", 0, -26)
    for i, file in ipairs(ICONS) do
        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(34, 34)
        icon:SetPoint("LEFT", (i - 1) * 44, 0)
        icon:SetTexture(file)
        icon:SetTexCoord(.07, .93, .07, .93)
        local bob = icon:CreateAnimationGroup()
        bob:SetLooping("BOUNCE")
        local up = bob:CreateAnimation("Translation")
        up:SetOffset(0, 4)
        up:SetDuration(1.1 + i * .15)
        up:SetSmoothing("IN_OUT")
        bob:Play()
    end

    local heading = front:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    heading:SetPoint("TOP", row, "BOTTOM", 0, -16)
    heading:SetTextColor(1, .84, .35)
    heading:SetText("Happy holidays!")
    local body = front:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    body:SetPoint("TOP", heading, "BOTTOM", 0, -14)
    body:SetWidth(370)
    body:SetJustifyH("CENTER")
    body:SetSpacing(3)
    body:SetText("Thank you for all your support this year. Your comments, ideas and bug reports"
        .. " have shaped this addon from the start.\n\nWishing you a happy festive season and a great new year.")
    local name = front:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    name:SetPoint("BOTTOMLEFT", 22, 28)
    name:SetTextColor(.62, .64, .70)
    name:SetText("Squirt")

    local done = CreateFrame("Button", nil, front, "BackdropTemplate")
    done:SetSize(120, 34)
    done:SetPoint("BOTTOMRIGHT", -20, 18)
    done:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    local label = done:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("CENTER")
    label:SetText("Thanks!")
    done:SetScript("OnClick", function() holiday:Hide() end)
    done:SetScript("OnEnter", function(self)
        local r, g, b = ClassColour()
        self:SetBackdropColor(r * .3, g * .3, b * .3, 1)
    end)
    done:SetScript("OnLeave", function(self)
        local r, g, b = ClassColour()
        self:SetBackdropColor(r * .2, g * .2, b * .2, 1)
    end)
    holiday.done = done
end

local function ShowHoliday()
    if not holiday then BuildHoliday() end
    local r, g, b = ClassColour()
    holiday.stripe:SetColorTexture(r, g, b, 1)
    holiday.done:SetBackdropColor(r * .2, g * .2, b * .2, 1)
    holiday.done:SetBackdropBorderColor(r, g, b, 1)
    holiday:Show()
    holiday:Raise()
end
EraUI.ShowHoliday = ShowHoliday

-- After the welcome and What's New, not over them.
local function Busy()
    for _, name in ipairs({ "EraUIWelcome", "EraUIUpdates" }) do
        local frame = _G[name]
        if frame and frame:IsShown() then return true end
    end
    return InCombatLockdown()
end

local holidayEvents = CreateFrame("Frame")
holidayEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
holidayEvents:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    local season = Season()
    if not season or HolidaySeen() == season then return end
    local tries = 0
    local function Try()
        if HolidaySeen() == season then return end
        tries = tries + 1
        -- Give up for this session after ten minutes of waiting.
        if Busy() then
            if tries < 300 then C_Timer.After(2, Try) end
            return
        end
        if type(EraUIDB) == "table" then EraUIDB.holidaySeen = season end
        if EraUI.GetSetting and EraUI:GetSetting("enabled") == false then return end
        if SQUIRT_HOLIDAY_SHOWN == season then return end
        SQUIRT_HOLIDAY_SHOWN = season
        ShowHoliday()
    end
    C_Timer.After(5, Try)
end)
