-- Run from the addon directory. Loads real startup, integration and recovery code.
-- Models Forever losing SavedVariables while retaining addon CVars across logins.
local checks = 0
local function equal(actual, expected, label)
    checks = checks+1
    assert(actual == expected, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end
local function copy(value)
    if type(value) ~= "table" then return value end
    local out = {}; for k,v in pairs(value) do out[k]=copy(v) end; return out
end
local cvars, writes, registrations, messages = {}, 0, 0, {}
local failWrite, truncateWrite
local character, realm = "Hunter", "RealmOne"
local function Session(db, char, classic, lateIdentity)
    local frames, timers = {}, {}
    EraUIDB, EraUIClassicCharDB = db, char
    C_CVar = {
        GetCVar=function(name) return cvars[name] end,
        RegisterCVar=function(name, default)
            registrations=registrations+1
            -- Deliberately destructive, to verify read-before-register behaviour.
            cvars[name]=default
        end,
        SetCVar=function(name,value)
            writes=writes+1
            if failWrite and name:match(failWrite) then error("simulated write failure") end
            cvars[name]=(truncateWrite and name:match(truncateWrite)) and value:sub(1,30) or value
        end,
    }
    GetCVarBool=function() return false end
    UnitFullName=function() if not lateIdentity then return character, realm end end
    UnitName=function() return character end
    GetNormalizedRealmName=function() return realm end
    DEFAULT_CHAT_FRAME={AddMessage=function(_,text) messages[#messages+1]=text end}
    C_Timer={After=function(_,fn) timers[#timers+1]=fn end}
    CreateFrame=function()
        local f={events={},scripts={}}
        function f:RegisterEvent(event) self.events[event]=true end
        function f:SetScript(event,fn) self.scripts[event]=fn end
        frames[#frames+1]=f; return f
    end
    local E={}
    assert(loadfile("Core/Init.lua"))("EraUI",E)
    assert(loadfile("Core/Persistence.lua"))("EraUI",E)
    -- The release list: the release before this one, for "just added".
    assert(loadfile("Core/Updates.lua"))("EraUI",E)
    E.Classic={DB_DEFAULTS={},TOGGLES={},db=classic or {
        erauiMigrated=true,erauiSettingsMenuMigrated=true,
    },OnForever=function() return true end,MirrorSave=function() end,QueueApply=function() end,
    FirstRun=function() end,ShowWelcome=function() end}
    -- Model the Classic loader rebinding its namespace after the early reset.
    local classicLoader=CreateFrame("Frame")
    classicLoader:RegisterEvent("ADDON_LOADED")
    classicLoader:SetScript("OnEvent",function(_,_,name)
        if name=="EraUI" and E.Persistence.finishingReset then
            E.Classic.db=EraUIClassicDB
            E.Classic.db.erauiMigrated=true;E.Classic.db.erauiSettingsMenuMigrated=true
        end
    end)
    assert(loadfile("Core/Integration.lua"))("EraUI",E)
    assert(loadfile("Modules/ClassTools.lua"))("EraUI",E)
    assert(loadfile("Modules/ClassReminderData.lua"))("EraUI",E)
    assert(loadfile("Modules/ClassReminderPoisons.lua"))("EraUI",E)
    local function fire(event,...)
        for _,f in ipairs(frames) do
            if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f,event,...) end
        end
    end
    local function flush()
        local pending=timers; timers={}
        for _,fn in ipairs(pending) do fn() end
    end
    fire("ADDON_LOADED","EraUI")
    lateIdentity=false
    fire("PLAYER_LOGIN")
    return E,flush,fire
end

-- Existing SavedVariables and dynamic legacy booleans migrate without loss.
cvars.EraUICharSwing="Hunter:10;Other:01"
cvars.EraUIOnboarding="Hunter:110,1,12.13;Other:100,1,"
local E,flush,fire=Session({reminderSize=3,reminderChoice_HUNTER_aspect=13165,reminderLast_PALADIN_blessing=19742,
    reminderChoice_PALADIN_seal=20165,reminderLast_PALADIN_aura=19746,reminderLimit_HUNTER_petHealth=45,reminder_WARLOCK_petHealth=true,reminderLimit_WARLOCK_petHealth="55",reminderPX_HUNTER_pet=-165.25,reminderPY_HUNTER_pet=93.125,reminderSpotVersion=2,
    mapPosition={x=-200.5,y=33.25},mapSize={w=800,h=530},castBarCustomColour="Text ;=: | utf8 café",profile="EraPlus",reminderX=5,
    resourceBarPositions={HUNTER={x=50,y=-10,width=200,height=22}},
    rewardProfiles={HUNTER=2},cursorRingSize=72,
    cleanMinimap=true,cleanMinimapStyle="drawer",minimapDrawerColumns=6,
    minimapDrawerOrder={"OtherAddonMinimapButton","EraUIMinimapButton","LibDBIcon10_Questbook"},
    minimapDrawerButtonPosition={x=-0.6,y=0.8},
}, {classTools={feedFish=true,feedLowest=false,feedPosition={x=160,y=-175,size=46},
    trainingGuide={entries={shot={name="Arcane Shot",rank="Rank 2",cost=120,level=12,
        requirements={["Arcane Shot (Rank 1)"]=false}}},trainer="Class trainer",updated="2026-09-26"}}}, {
    erauiMigrated=true,erauiSettingsMenuMigrated=true,
    eraui_reminderGroup=false,eraui_reminder_HUNTER_pet=false,
})
equal(EraUIDB.reminderGroup,false,"legacy group option recovered")
-- Audit A27: SavedVariables holding retired settings lose them as EraUI loads.
equal(tostring(EraUIDB.profile).." "..tostring(EraUIDB.reminderX),"nil nil","A27: retired settings dropped from SavedVariables at load")
EraUIDB.reminderClickable=true
EraUIDB.reminderCombatClick=true
EraUIDB.reminder_HUNTER_petDead=false
equal(EraUIDB.reminder_HUNTER_pet,false,"legacy individual option recovered")
equal(E:GetCharSetting("swingTimer"),true,"legacy swing flag imported")
equal(EraUIClassicCharDB.onboarding.setupComplete,true,"legacy onboarding imported")
equal(cvars.EraUICharSwing:find("Hunter:",1,true),nil,"old swing identity consumed")
equal(cvars.EraUIOnboarding:find("Hunter:",1,true),nil,"old onboarding identity consumed")
flush()
equal(type(cvars.EraUIRecovery1Head),"string","snapshot published")
local count=tonumber(cvars.EraUIRecovery1Head:match("^[AB]:(%d+):"))
equal(count>1,true,"account spans multiple small CVars")
local before=writes
E:SaveSettings();E:SaveSettings();flush()
equal(writes,before,"unchanged snapshot does not write")

-- Simulate a new login with BOTH SavedVariables files missing.
local registered=registrations
E,flush,fire=Session()
equal(registrations,registered,"existing CVars never re-registered at startup")
equal(EraUIDB.reminderSize,3,"size survives missing SavedVariables")
equal(EraUIDB.reminderChoice_HUNTER_aspect,13165,"choice survives")
equal(EraUIDB.reminderLast_PALADIN_blessing,19742,"the blessing cast last survives")
equal(EraUIDB.reminderChoice_PALADIN_seal,20165,"the picked seal survives")
equal(EraUIDB.reminderLast_PALADIN_aura,19746,"the aura cast last survives")
equal(EraUIDB.reminderLimit_HUNTER_petHealth,45,"the PET LOW HEALTH! limit survives")
equal(EraUIDB.reminder_WARLOCK_petHealth,true,"PET LOW HEALTH! switched on survives")
equal(EraUIDB.reminderLimit_WARLOCK_petHealth,nil,"a limit that is not a number is not backed up")
equal(EraUIDB.reminderPX_HUNTER_pet,-165.25,"negative fractional x survives")
equal(EraUIDB.reminderPY_HUNTER_pet,93.125,"fractional y survives")
equal(EraUIDB.reminderSpotVersion,2,"migration marker survives")
equal(EraUIDB.reminderGroup,false,"group false survives")
equal(EraUIDB.reminderClickable,true,"optional reminder clicks survive missing SavedVariables")
equal(EraUIDB.reminderCombatClick,true,"pet reminder clicks in combat survive missing SavedVariables")
equal(EraUIDB.reminder_HUNTER_petDead,false,"pet-dead reminder opt-out survives")
equal(EraUIDB.reminder_HUNTER_pet,false,"individual false survives")
equal(EraUIDB.castBarCustomColour,"Text ;=: | utf8 café","strings round-trip")
-- Audit A27: settings nothing reads are dropped as EraUI loads, so they are
-- neither kept nor backed up.
equal(tostring(EraUIDB.profile).." "..tostring(EraUIDB.reminderX).." "..tostring(EraUIDB.reminderScale),"nil nil nil",
    "A27: the retired profile and reminder place are gone, even when SavedVariables had them")
equal(E.settingDefaults.profile==nil and E.settingDefaults.reminderX==nil and E.settingDefaults.reminderY==nil
    and E.settingDefaults.reminderScale==nil,true,"A27: and have no default")
equal(EraUIDB.mapSize.w,800,"map dimensions survive")
equal(EraUIDB.resourceBarPositions.HUNTER.width,200,"nested resource layout survives")
equal(EraUIDB.rewardProfiles.HUNTER,2,"reward profile survives")
equal(tostring(EraUIDB.cleanMinimap).." "..EraUIDB.cleanMinimapStyle.." "..EraUIDB.minimapDrawerColumns,"true drawer 6",
    "Clean Minimap's Drawer style and its icons per row survive")
equal(table.concat(EraUIDB.minimapDrawerOrder,","),"OtherAddonMinimapButton,EraUIMinimapButton,LibDBIcon10_Questbook",
    "the drawer's order survives, by name")
equal(EraUIDB.minimapDrawerButtonPosition.x..","..EraUIDB.minimapDrawerButtonPosition.y,"-0.6,0.8","the drawer button's spot survives")
equal(E.ClassTools.Options().feedLowest,false,"character preference false survives")
equal(E.ClassTools.Options().feedPosition.size,46,"feeding layout survives")
-- The Training Guide's trainer quotes are a cache the next trainer visit
-- fills again, and the biggest part of a character: never backed up (they
-- once filled the backup, 2026-10-17 audit A3).
equal(E.ClassTools.Options().trainingGuide,nil,"trainer quotes are not backed up")
equal(EraUIClassicCharDB.onboarding.discoverTabs[12],true,"numeric table keys survive")
equal(E:GetCharSetting("rangedSwingTimer"),false,"swing false survives")
flush()

-- A reset to defaults must beat an older SavedVariables file and legacy mirror.
EraUIDB.reminderPX_HUNTER_pet=nil;EraUIDB.reminderPY_HUNTER_pet=nil
EraUIDB.reminderClickable=false
E:SetSetting("cursorRingSize",48)
E.Classic.MirrorSave();flush()
E,flush,fire=Session({reminderPX_HUNTER_pet=999,cursorRingSize=99})
equal(EraUIDB.reminderPX_HUNTER_pet,nil,"deleted positions stay deleted")
equal(EraUIDB.cursorRingSize,48,"reset default beats stale SavedVariables")
equal(EraUIDB.reminderClickable,false,"disabled reminder clicks stay disabled")

-- Same-name characters on different realms do not share tools or swing toggles.
flush(); realm="RealmTwo"
E,flush,fire=Session()
equal(E.ClassTools.Options().feedFish,nil,"new realm does not inherit tools")
equal(E.ClassTools.Options().trainingGuide,nil,"training offers remain character and realm specific")
equal(E:GetCharSetting("swingTimer"),false,"new realm does not inherit swing toggle")
equal(EraUIClassicCharDB.onboarding and EraUIClassicCharDB.onboarding.setupComplete,nil,"new realm has own onboarding")
E.ClassTools.Options().feedFish=false
E.ClassTools.Options().mageWaterStacks=4
E:SetCharSetting("rangedSwingTimer",true)
E:SetSetting("revealMap",true)
flush()
realm="RealmOne"
E,flush,fire=Session()
equal(E.ClassTools.Options().feedFish,true,"first realm tool options retained")
equal(E.ClassTools.Options().mageWaterStacks,nil,"second realm quantities isolated")
equal(E:GetCharSetting("swingTimer"),true,"first realm swing toggle retained")
equal(E:GetCharSetting("rangedSwingTimer"),false,"first realm ranged toggle retained")
equal(EraUIDB.revealMap,true,"account options shared between characters")
flush();realm="RealmTwo"
E,flush,fire=Session()
equal(E.ClassTools.Options().mageWaterStacks,4,"second realm supplies restored")
equal(E:GetCharSetting("rangedSwingTimer"),true,"second realm swing restored")
flush()

-- Settings are restored before module initialization and loaded visual snapshots.
E:SetSetting("darkMode",true);flush()
E,flush,fire=Session()
equal(E:GetSetting("darkMode"),true,"loaded visual choices use recovery")
flush()
-- Dark Aura Borders: on by default (it only shows in Dark Mode, so choosing
-- Dark Mode gives it), applied live, and a switch-off is never undone.
equal(E.settingDefaults.darkAuraBorders,true,"Dark Aura Borders on by default")
equal(E.reloadSettings.darkAuraBorders,nil,"Dark Aura Borders applies live, not on reload")
-- Saved before the option existed (1.2.2): SavedVariables and backup lack it.
E:SetSetting("darkAuraBorders",nil);E:SaveSettings();flush()
local older=copy(EraUIDB)
equal(older.darkAuraBorders,nil,"a save from before the option")
E,flush,fire=Session(older)
equal(EraUIDB.darkAuraBorders,true,"an older save gets Dark Aura Borders on")
flush()
E:SetSetting("darkAuraBorders",nil);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.darkAuraBorders,true,"an older backup without SavedVariables gets it on too")
flush()
-- Switched off by the player: kept off, with or without SavedVariables.
E:SetSetting("darkAuraBorders",false);E:SaveSettings();flush()
E,flush,fire=Session(copy(EraUIDB))
equal(EraUIDB.darkAuraBorders,false,"a switched-off Dark Aura Borders stays off")
flush()
E,flush,fire=Session()
equal(EraUIDB.darkAuraBorders,false,"and stays off when SavedVariables are lost")
flush()
E:SetSetting("darkAuraBorders",true);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.darkAuraBorders,true,"switched back on, it survives missing SavedVariables")
flush()
-- Aura Shadows: the same (on by default, it only shows with Dark Mode and
-- Dark Aura Borders), and a switch-off is never undone.
equal(E.settingDefaults.darkAuraShadows,true,"Aura Shadows on by default")
equal(E.reloadSettings.darkAuraShadows,nil,"Aura Shadows applies live, not on reload")
E:SetSetting("darkAuraShadows",nil);E:SaveSettings();flush()
older=copy(EraUIDB)
equal(older.darkAuraShadows,nil,"a save from before Aura Shadows")
E,flush,fire=Session(older)
equal(EraUIDB.darkAuraShadows,true,"an older save gets Aura Shadows on")
equal(EraUIDB.darkAuraBorders,true,"and keeps its Dark Aura Borders")
flush()
E:SetSetting("darkAuraShadows",nil);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.darkAuraShadows,true,"an older backup without SavedVariables gets Aura Shadows on too")
flush()
E:SetSetting("darkAuraShadows",false);E:SaveSettings();flush()
E,flush,fire=Session(copy(EraUIDB))
equal(EraUIDB.darkAuraShadows,false,"a switched-off Aura Shadows stays off")
flush()
E,flush,fire=Session()
equal(EraUIDB.darkAuraShadows,false,"and stays off when SavedVariables are lost")
flush()
E:SetSetting("darkAuraShadows",true);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.darkAuraShadows,true,"Aura Shadows switched back on survives missing SavedVariables")
flush()
-- Dark Menu Bar and Dark Windows: the same (on by default, they only show in
-- Dark Mode), and a switch-off is never undone.
for _, key in ipairs({"darkMenuBar","darkWindows"}) do
    equal(E.settingDefaults[key],true,key.." on by default")
    equal(E.reloadSettings[key],nil,key.." applies live, not on reload")
    E:SetSetting(key,nil);E:SaveSettings();flush()
    older=copy(EraUIDB)
    equal(older[key],nil,"a save from before "..key)
    E,flush,fire=Session(older)
    equal(EraUIDB[key],true,"an older save gets "..key.." on")
    flush()
    E:SetSetting(key,nil);E:SaveSettings();flush()
    E,flush,fire=Session()
    equal(EraUIDB[key],true,"an older backup without SavedVariables gets "..key.." on too")
    flush()
    E:SetSetting(key,false);E:SaveSettings();flush()
    E,flush,fire=Session(copy(EraUIDB))
    equal(EraUIDB[key],false,"a switched-off "..key.." stays off")
    flush()
    E,flush,fire=Session()
    equal(EraUIDB[key],false,"and "..key.." stays off when SavedVariables are lost")
    flush()
    E:SetSetting(key,true);E:SaveSettings();flush()
    E,flush,fire=Session()
    equal(EraUIDB[key],true,key.." switched back on survives missing SavedVariables")
    flush()
end
-- Black Pages (under Dark Windows): off by default and live; a save from
-- before it has it off; switched on it survives missing SavedVariables, and
-- switched off again it stays off.
equal(E.settingDefaults.blackPages,false,"Black Pages off by default")
equal(E.reloadSettings.blackPages,nil,"Black Pages applies live, not on reload")
E:SetSetting("blackPages",nil);E:SaveSettings();flush()
older=copy(EraUIDB)
equal(older.blackPages,nil,"a save from before Black Pages")
E,flush,fire=Session(older)
equal(EraUIDB.blackPages,false,"an older save gets Black Pages off")
flush()
E:SetSetting("blackPages",true);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.blackPages,true,"Black Pages switched on survives missing SavedVariables")
flush()
E:SetSetting("blackPages",false);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.blackPages,false,"switched off again, it stays off when SavedVariables are lost")
flush()
-- Thin Debuff Colours (under Dark Aura Borders): the same as Black Pages.
equal(E.settingDefaults.darkDebuffLines,false,"Thin Debuff Colours off by default")
equal(E.reloadSettings.darkDebuffLines,nil,"Thin Debuff Colours applies live, not on reload")
E:SetSetting("darkDebuffLines",nil);E:SaveSettings();flush()
older=copy(EraUIDB)
equal(older.darkDebuffLines,nil,"a save from before Thin Debuff Colours")
E,flush,fire=Session(older)
equal(EraUIDB.darkDebuffLines,false,"an older save gets Thin Debuff Colours off")
flush()
E:SetSetting("darkDebuffLines",true);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.darkDebuffLines,true,"Thin Debuff Colours switched on survives missing SavedVariables")
flush()
E:SetSetting("darkDebuffLines",false);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.darkDebuffLines,false,"switched off again, it stays off when SavedVariables are lost")
flush()
-- Dark Bag Buttons (Appearance > Dark Mode, beside Dark Menu Bar): the same.
equal(E.settingDefaults.darkBagButtons,false,"Dark Bag Buttons off by default")
equal(E.reloadSettings.darkBagButtons,nil,"Dark Bag Buttons applies live, not on reload")
E:SetSetting("darkBagButtons",nil);E:SaveSettings();flush()
older=copy(EraUIDB)
equal(older.darkBagButtons,nil,"a save from before Dark Bag Buttons")
E,flush,fire=Session(older)
equal(EraUIDB.darkBagButtons,false,"an older save gets Dark Bag Buttons off")
flush()
E:SetSetting("darkBagButtons",true);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.darkBagButtons,true,"Dark Bag Buttons switched on survives missing SavedVariables")
flush()
E:SetSetting("darkBagButtons",false);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.darkBagButtons,false,"switched off again, Dark Bag Buttons stays off when SavedVariables are lost")
flush()
-- Bag Addon Windows (under Dark Bag Buttons): the same.
equal(E.settingDefaults.darkBagAddonSlots,false,"Bag Addon Windows off by default")
equal(E.reloadSettings.darkBagAddonSlots,nil,"Bag Addon Windows applies live, not on reload")
E:SetSetting("darkBagAddonSlots",nil);E:SaveSettings();flush()
older=copy(EraUIDB)
equal(older.darkBagAddonSlots,nil,"a save from before Bag Addon Windows")
E,flush,fire=Session(older)
equal(EraUIDB.darkBagAddonSlots,false,"an older save gets Bag Addon Windows off")
flush()
E:SetSetting("darkBagAddonSlots",true);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.darkBagAddonSlots,true,"Bag Addon Windows switched on survives missing SavedVariables")
flush()
E:SetSetting("darkBagAddonSlots",false);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.darkBagAddonSlots,false,"switched off again, Bag Addon Windows stays off when SavedVariables are lost")
flush()
-- Upgrade Spell Ranks (Action Bars): the same.
equal(E.settingDefaults.upgradeSpellRanks,false,"Upgrade Spell Ranks off by default")
equal(E.reloadSettings.upgradeSpellRanks,nil,"Upgrade Spell Ranks applies live, not on reload")
E:SetSetting("upgradeSpellRanks",nil);E:SaveSettings();flush()
older=copy(EraUIDB)
equal(older.upgradeSpellRanks,nil,"a save from before Upgrade Spell Ranks")
E,flush,fire=Session(older)
equal(EraUIDB.upgradeSpellRanks,false,"an older save gets Upgrade Spell Ranks off")
flush()
E:SetSetting("upgradeSpellRanks",true);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.upgradeSpellRanks,true,"Upgrade Spell Ranks switched on survives missing SavedVariables")
flush()
E:SetSetting("upgradeSpellRanks",false);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.upgradeSpellRanks,false,"switched off again, Upgrade Spell Ranks stays off when SavedVariables are lost")
flush()
-- Stat Tracker (Character & Spells): the switch, its two choices, its two
-- ticks, Panel Size, Stats per Line, Stat Name Colour and its custom colour,
-- the sixteen stat ticks and where it was dragged to.
equal(E.settingDefaults.statTracker,false,"Stat Tracker off by default")
equal(E.settingDefaults.statTrackerLayout.." "..E.settingDefaults.statTrackerShow.." "..tostring(E.settingDefaults.statTrackerGains)
    .." "..tostring(E.settingDefaults.statTrackerTitle).." "..E.settingDefaults.statTrackerScale.." "..E.settingDefaults.statTrackerNameColour
    .." "..E.settingDefaults.statTrackerNameCustomColour,"list always true true 100 auto FFD100",
    "a list, always, gains in green, the title, 100%, names matching the look, Custom at gold")
for key in pairs(E.settingDefaults) do
    if key:find("^statTracker") then equal(E.reloadSettings[key],nil,key.." applies live, not on reload") end
end
local STAT_SAVED={"statTracker","statTrackerLayout","statTrackerShow","statTrackerGains","statTrackerTitle","statTrackerAgility",
    "statTrackerStrength","statTrackerPosition","statTrackerScale","statTrackerNameColour","statTrackerNameCustomColour","statTrackerPerLine"}
equal(E.settingDefaults.statTrackerPerLine,16,"Stats per Line: All (16) by default")
for _,key in ipairs(STAT_SAVED) do E:SetSetting(key,nil) end
E:SaveSettings();flush()
older=copy(EraUIDB)
equal(tostring(older.statTracker)..tostring(older.statTrackerLayout)..tostring(older.statTrackerAgility),"nilnilnil","a save from before the Stat Tracker")
E,flush,fire=Session(older)
equal(tostring(EraUIDB.statTracker).." "..EraUIDB.statTrackerLayout.." "..EraUIDB.statTrackerShow.." "..tostring(EraUIDB.statTrackerAgility)
    .." "..tostring(EraUIDB.statTrackerStrength).." "..tostring(EraUIDB.statTrackerPosition).." "..tostring(EraUIDB.statTrackerScale)
    .." "..tostring(EraUIDB.statTrackerNameColour),"false list always true false nil 100 auto",
    "an older save gets it off, today's choices and ticks, no place yet, 100%, names matching the look")
equal(EraUIDB.statTrackerPerLine,16,"and Stats per Line at All, so One line looks as it did")
flush()
E:SetSetting("statTracker",true);E:SetSetting("statTrackerLayout","line");E:SetSetting("statTrackerShow","combat")
E:SetSetting("statTrackerGains",false);E:SetSetting("statTrackerTitle",false)
E:SetSetting("statTrackerAgility",false);E:SetSetting("statTrackerStrength",true)
E:SetSetting("statTrackerPosition",{x=812,y=-264.5})
E:SetSetting("statTrackerScale",65);E:SetSetting("statTrackerNameColour","custom");E:SetSetting("statTrackerNameCustomColour","3366FF")
E:SetSetting("statTrackerPerLine",4)
E:SaveSettings();flush()
E,flush,fire=Session()
equal(tostring(EraUIDB.statTracker).." "..EraUIDB.statTrackerLayout.." "..EraUIDB.statTrackerShow.." "..tostring(EraUIDB.statTrackerGains)
    .." "..tostring(EraUIDB.statTrackerTitle).." "..tostring(EraUIDB.statTrackerAgility).." "..tostring(EraUIDB.statTrackerStrength),
    "true line combat false false false true","the switch, both choices, both ticks and a stat's tick survive missing SavedVariables")
equal(tostring(EraUIDB.statTrackerScale).." "..tostring(EraUIDB.statTrackerNameColour).." "..tostring(EraUIDB.statTrackerNameCustomColour),"65 custom 3366FF",
    "Panel Size, Stat Name Colour and its custom colour survive too")
equal(EraUIDB.statTrackerPerLine,4,"Stats per Line survives too")
equal(type(EraUIDB.statTrackerPosition)=="table" and EraUIDB.statTrackerPosition.x..","..EraUIDB.statTrackerPosition.y,"812,-264.5",
    "where it was dragged to survives")
flush()
E:SetSetting("statTracker",false);E:SaveSettings();flush()
E,flush,fire=Session()
equal(tostring(EraUIDB.statTracker).." "..EraUIDB.statTrackerShow,"false combat","switched off again it stays off; its choices are kept")
for _,key in ipairs(STAT_SAVED) do E:SetSetting(key,E.settingDefaults[key]) end
E:SaveSettings()
flush()
-- Flat Bars (Appearance > Style > Frame Style): the same.
equal(E.settingDefaults.flatBars,false,"Flat Bars off by default")
equal(E.reloadSettings.flatBars,nil,"Flat Bars applies live, not on reload")
E:SetSetting("flatBars",nil);E:SaveSettings();flush()
older=copy(EraUIDB)
equal(older.flatBars,nil,"a save from before Flat Bars")
E,flush,fire=Session(older)
equal(EraUIDB.flatBars,false,"an older save gets Flat Bars off")
flush()
E:SetSetting("flatBars",true);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.flatBars,true,"Flat Bars switched on survives missing SavedVariables")
flush()
E:SetSetting("flatBars",false);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.flatBars,false,"switched off again, Flat Bars stays off when SavedVariables are lost")
flush()
-- Thick Aura Borders (Appearance > Style > Frame Style): the same.
equal(E.settingDefaults.thickAuraBorders,false,"Thick Aura Borders off by default")
equal(E.reloadSettings.thickAuraBorders,nil,"Thick Aura Borders applies live, not on reload")
E:SetSetting("thickAuraBorders",nil);E:SaveSettings();flush()
older=copy(EraUIDB)
equal(older.thickAuraBorders,nil,"a save from before Thick Aura Borders")
E,flush,fire=Session(older)
equal(EraUIDB.thickAuraBorders,false,"an older save gets Thick Aura Borders off")
flush()
E:SetSetting("thickAuraBorders",true);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.thickAuraBorders,true,"Thick Aura Borders switched on survives missing SavedVariables")
flush()
E:SetSetting("thickAuraBorders",false);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.thickAuraBorders,false,"switched off again, Thick Aura Borders stays off when SavedVariables are lost")
flush()
-- Rounded Cast Bars (Appearance > Style > Frame Style): the same.
equal(E.settingDefaults.roundedCastBars,false,"Rounded Cast Bars off by default")
equal(E.reloadSettings.roundedCastBars,nil,"Rounded Cast Bars applies live, not on reload")
E:SetSetting("roundedCastBars",nil);E:SaveSettings();flush()
older=copy(EraUIDB)
equal(older.roundedCastBars,nil,"a save from before Rounded Cast Bars")
E,flush,fire=Session(older)
equal(EraUIDB.roundedCastBars,false,"an older save gets Rounded Cast Bars off")
flush()
E:SetSetting("roundedCastBars",true);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.roundedCastBars,true,"Rounded Cast Bars switched on survives missing SavedVariables")
flush()
E:SetSetting("roundedCastBars",false);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.roundedCastBars,false,"switched off again, Rounded Cast Bars stays off when SavedVariables are lost")
flush()
-- Thick Frames and its two ticks, Portrait Rings and Classic Party Frames
-- (Appearance > Style > Frame Style): the same, each on its own.
for _,case in ipairs({{"thickFrames","Thick Frames"},{"thickFrameRings","Portrait Rings"},{"thickFrameParty","Classic Party Frames"}})do
 local key,name=case[1],case[2]
 equal(E.settingDefaults[key],false,name.." off by default")
 equal(E.reloadSettings[key],nil,name.." applies live, not on reload")
 E:SetSetting(key,nil);E:SaveSettings();flush()
 older=copy(EraUIDB)
 equal(older[key],nil,"a save from before "..name)
 E,flush,fire=Session(older)
 equal(EraUIDB[key],false,"an older save gets "..name.." off")
 flush()
 E:SetSetting(key,true);E:SaveSettings();flush()
 E,flush,fire=Session()
 equal(EraUIDB[key],true,name.." switched on survives missing SavedVariables")
 flush()
 E:SetSetting(key,false);E:SaveSettings();flush()
 E,flush,fire=Session()
 equal(EraUIDB[key],false,"switched off again, "..name.." stays off when SavedVariables are lost")
 flush()
end
-- Thick Frames' Edge choice: "dark" by default (an older save gets it), applies
-- live, and Class colour survives lost SavedVariables, as does Dark again.
equal(E.settingDefaults.thickFrameEdge,"dark","Edge: Dark by default")
equal(E.reloadSettings.thickFrameEdge,nil,"Edge applies live, not on reload")
E:SetSetting("thickFrameEdge",nil);E:SaveSettings();flush()
older=copy(EraUIDB)
equal(older.thickFrameEdge,nil,"a save from before Edge")
E,flush,fire=Session(older)
equal(EraUIDB.thickFrameEdge,"dark","an older save gets Edge Dark")
flush()
E:SetSetting("thickFrameEdge","class");E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.thickFrameEdge,"class","Edge Class colour survives missing SavedVariables")
flush()
E:SetSetting("thickFrameEdge","dark");E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.thickFrameEdge,"dark","Dark again stays Dark when SavedVariables are lost")
flush()
-- Raid-style Party Outline (Appearance > Style > Frame Style): the same.
equal(E.settingDefaults.partyOutline,false,"Raid-style Party Outline off by default")
equal(E.reloadSettings.partyOutline,nil,"Raid-style Party Outline applies live, not on reload")
E:SetSetting("partyOutline",nil);E:SaveSettings();flush()
older=copy(EraUIDB)
equal(older.partyOutline,nil,"a save from before the Raid-style Party Outline")
E,flush,fire=Session(older)
equal(EraUIDB.partyOutline,false,"an older save gets the Raid-style Party Outline off")
flush()
E:SetSetting("partyOutline",true);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.partyOutline,true,"the Raid-style Party Outline switched on survives missing SavedVariables")
flush()
E:SetSetting("partyOutline",false);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.partyOutline,false,"switched off again, the Raid-style Party Outline stays off when SavedVariables are lost")
flush()
-- Square Minimap (Map & Minimap): the same.
equal(E.settingDefaults.squareMinimap,false,"Square Minimap off by default")
equal(E.reloadSettings.squareMinimap,nil,"Square Minimap applies live, not on reload")
E:SetSetting("squareMinimap",nil);E:SaveSettings();flush()
older=copy(EraUIDB)
equal(older.squareMinimap,nil,"a save from before Square Minimap")
E,flush,fire=Session(older)
equal(EraUIDB.squareMinimap,false,"an older save gets Square Minimap off")
flush()
E:SetSetting("squareMinimap",true);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.squareMinimap,true,"Square Minimap switched on survives missing SavedVariables")
flush()
E:SetSetting("squareMinimap",false);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.squareMinimap,false,"switched off again, Square Minimap stays off when SavedVariables are lost")
flush()
-- Square Size (under Square Minimap): a number, 100 by default, live.
equal(E.settingDefaults.squareMinimapScale,100,"Square Size 100% by default")
equal(E.reloadSettings.squareMinimapScale,nil,"Square Size applies live, not on reload")
E:SetSetting("squareMinimapScale",nil);E:SaveSettings();flush()
older=copy(EraUIDB)
equal(older.squareMinimapScale,nil,"a save from before Square Size")
E,flush,fire=Session(older)
equal(EraUIDB.squareMinimapScale,100,"an older save gets 100%")
flush()
E:SetSetting("squareMinimap",true);E:SetSetting("squareMinimapScale",135);E:SaveSettings();flush()
E,flush,fire=Session()
equal(tostring(EraUIDB.squareMinimap).." "..tostring(EraUIDB.squareMinimapScale),"true 135","a moved Square Size survives missing SavedVariables")
flush()
E:SetSetting("squareMinimapScale","big");E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.squareMinimapScale,100,"a broken size isn't backed up: 100% after SavedVariables are lost")
flush()
E:SetSetting("squareMinimap",false);E:SetSetting("squareMinimapScale",100);E:SaveSettings();flush()
E,flush,fire=Session()
equal(tostring(EraUIDB.squareMinimap).." "..tostring(EraUIDB.squareMinimapScale),"false 100","back to off and 100% stays so")
flush()
-- Debuff Sizes on Nameplates (Nameplates): two ticks and three sizes, off,
-- 34, 26 and 20 by default, all live; Bigger CC Icons, which it replaced, is gone.
local function Plates(db)
    return tostring(db.plateDebuffGroups).." "..tostring(db.plateDebuffAnyone).." "..tostring(db.plateDebuffLarge).." "
        ..tostring(db.plateDebuffMedium).." "..tostring(db.plateDebuffSmall)
end
equal(Plates(E.settingDefaults),"false false 34 26 20","Debuff Sizes on Nameplates off, Everyone's Debuffs off, 34 / 26 / 20 px by default")
equal(E.settingDefaults.plateBigCC==nil and E.settingDefaults.plateBigCCScale==nil,true,"Bigger CC Icons has no default any more")
local live=true
for _,key in ipairs({"plateDebuffGroups","plateDebuffAnyone","plateDebuffLarge","plateDebuffMedium","plateDebuffSmall"}) do
    if E.reloadSettings[key] then live=false end
end
equal(live,true,"all apply live, not on reload")
for _,key in ipairs({"plateDebuffGroups","plateDebuffAnyone","plateDebuffLarge","plateDebuffMedium","plateDebuffSmall"}) do E:SetSetting(key,nil) end
E:SaveSettings();flush()
older=copy(EraUIDB)
equal(Plates(older),"nil nil nil nil nil","a save from before Debuff Sizes on Nameplates")
E,flush,fire=Session(older)
equal(Plates(EraUIDB),"false false 34 26 20","an older save gets it off at 34 / 26 / 20")
flush()
E:SetSetting("plateDebuffGroups",true);E:SetSetting("plateDebuffAnyone",true);E:SetSetting("plateDebuffLarge",48)
E:SetSetting("plateDebuffMedium",30);E:SetSetting("plateDebuffSmall",16);E:SaveSettings();flush()
E,flush,fire=Session()
equal(Plates(EraUIDB),"true true 48 30 16","switched on with new sizes: survives missing SavedVariables")
flush()
E:SetSetting("plateDebuffLarge","big");E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.plateDebuffLarge,34,"a broken size isn't backed up: 34 after SavedVariables are lost")
flush()
-- Its lists: nothing saved until changed (the built-in lists); a changed
-- list is kept whole, in order, and backed up only as clean entries.
equal(E.settingDefaults.plateDebuffLargeList==nil and E.settingDefaults.plateDebuffMediumList==nil,true,"no list default: nil is the built-in list")
equal(EraUIDB.plateDebuffLargeList==nil and EraUIDB.plateDebuffMediumList==nil,true,"not saved until changed")
E:SetSetting("plateDebuffLargeList",{{name="Rend",ids={772,6546}},{name="Blind",ids={2094}}})
E:SetSetting("plateDebuffMediumList",{})
E:SaveSettings();flush()
E,flush,fire=Session()
local large=EraUIDB.plateDebuffLargeList
equal(type(large)=="table" and #large==2 and large[1].name.." "..table.concat(large[1].ids,",").." / "..large[2].name,"Rend 772,6546 / Blind",
    "a changed Large list survives missing SavedVariables, in order, every rank")
equal(type(EraUIDB.plateDebuffMediumList)=="table" and #EraUIDB.plateDebuffMediumList,0,"an emptied Medium list stays empty, not back to the built-in one")
flush()
E:SetSetting("plateDebuffLargeList",{{name="Kick",ids={1766,"x",0/0,-1,2.5,1767}},{name="",ids={1}},"junk",{name="None",ids={}},
    {name=string.rep("a",90),ids={1}}})
E:SaveSettings();flush()
E,flush,fire=Session()
large=EraUIDB.plateDebuffLargeList
equal(#large.." "..large[1].name.." "..table.concat(large[1].ids,",").." "..#large[2].name,"2 Kick 1766,1767 64",
    "odd entries never stop the backup: bad IDs and entries left out, names cut to 64")
flush()
E:SetSetting("plateDebuffLargeList",nil);E:SetSetting("plateDebuffMediumList",nil)
for _,key in ipairs({"plateDebuffGroups","plateDebuffAnyone","plateDebuffLarge","plateDebuffMedium","plateDebuffSmall"}) do
    E:SetSetting(key,E.settingDefaults[key])
end
E:SaveSettings();flush()
E,flush,fire=Session()
equal(Plates(EraUIDB).." "..tostring(EraUIDB.plateDebuffLargeList),"false false 34 26 20 nil","back to off, default sizes and the built-in lists stays so")
flush()
-- Cast Bar Colour (Casting): a choice and a hex colour, both strings, live.
equal(E.settingDefaults.castBarColour.." "..E.settingDefaults.castBarCustomColour,"auto C7CCD6","Match look by default, Custom at the light grey")
equal(E.reloadSettings.castBarColour or E.reloadSettings.castBarCustomColour,nil,"Cast Bar Colour applies live, not on reload")
E:SetSetting("castBarColour",nil);E:SetSetting("castBarCustomColour",nil);E:SaveSettings();flush()
older=copy(EraUIDB)
equal(tostring(older.castBarColour)..tostring(older.castBarCustomColour),"nilnil","a save from before Cast Bar Colour")
E,flush,fire=Session(older)
equal(EraUIDB.castBarColour.." "..EraUIDB.castBarCustomColour,"auto C7CCD6","an older save gets Match look, today's colours")
flush()
E:SetSetting("castBarColour","custom");E:SetSetting("castBarCustomColour","FF8000");E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.castBarColour.." "..EraUIDB.castBarCustomColour,"custom FF8000","Custom and its colour survive missing SavedVariables")
flush()
E:SetSetting("castBarColour","class");E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.castBarColour.." "..EraUIDB.castBarCustomColour,"class FF8000","Class chosen survives, the custom colour kept for later")
flush()
E:SetSetting("castBarColour","auto");E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.castBarColour,"auto","back to Match look, it stays Match look when SavedVariables are lost")
flush()
-- Class-coloured Tooltips: the same.
equal(E.settingDefaults.tooltipClassColours,false,"Class-coloured Tooltips off by default")
equal(E.reloadSettings.tooltipClassColours,nil,"Class-coloured Tooltips applies live, not on reload")
E:SetSetting("tooltipClassColours",true);flush()
E,flush,fire=Session()
equal(EraUIDB.tooltipClassColours,true,"Class-coloured Tooltips survives missing SavedVariables")
flush()
-- Bag Item Levels: the same.
equal(E.settingDefaults.bagItemLevels,false,"Bag Item Levels off by default")
equal(E.reloadSettings.bagItemLevels,nil,"Bag Item Levels applies live, not on reload")
E:SetSetting("bagItemLevels",true);flush()
E,flush,fire=Session()
equal(EraUIDB.bagItemLevels,true,"Bag Item Levels survives missing SavedVariables")
flush()
-- Character Item Levels: the same.
equal(E.settingDefaults.characterItemLevels,false,"Character Item Levels off by default")
equal(E.reloadSettings.characterItemLevels,nil,"Character Item Levels applies live, not on reload")
E:SetSetting("characterItemLevels",true);flush()
E,flush,fire=Session()
equal(EraUIDB.characterItemLevels,true,"Character Item Levels survives missing SavedVariables")
flush()
-- AFK Screen: on by default now, and a choice already saved is kept, with or
-- without SavedVariables.
equal(E.settingDefaults.afkScreen,true,"AFK Screen on by default")
equal(E.reloadSettings.afkScreen,nil,"AFK Screen applies live, not on reload")
E:SetSetting("afkScreen",nil);E:SaveSettings();flush()
E,flush,fire=Session(copy(EraUIDB))
equal(EraUIDB.afkScreen,true,"a save without the AFK Screen gets it on")
flush()
E:SetSetting("afkScreen",false);E:SaveSettings();flush()
E,flush,fire=Session(copy(EraUIDB))
equal(EraUIDB.afkScreen,false,"a saved off AFK Screen stays off")
flush()
E,flush,fire=Session()
equal(EraUIDB.afkScreen,false,"and stays off when SavedVariables are lost")
flush()
-- 1.3.0 saved AFK Screen off for everyone while it was Coming soon: the
-- defaults fill, the backup and the old mirror all hold false, with no marker.
-- It is switched on once, then a switch-off sticks.
local old130={erauiMigrated=true,erauiSettingsMenuMigrated=true,eraui_afkScreen=false}
E:SetSetting("afkScreen",false);E:SetSetting("afkScreenVersion",nil);E:SaveSettings();flush()
local v130=copy(EraUIDB)
equal(v130.afkScreen==false and v130.afkScreenVersion==nil,true,"a 1.3.0 save: AFK Screen off, no marker")
E,flush,fire=Session(v130,nil,copy(old130))
equal(EraUIDB.afkScreen,true,"a 1.3.0 save gets the AFK Screen switched on")
equal(EraUIDB.afkScreenVersion,2,"once: the switch-on is marked")
flush()
E,flush,fire=Session()
equal(EraUIDB.afkScreen==true and EraUIDB.afkScreenVersion==2,true,"the switch-on and its marker survive missing SavedVariables")
flush()
E:SetSetting("afkScreen",false);E:SaveSettings();flush()
E,flush,fire=Session(copy(EraUIDB),nil,copy(old130))
equal(EraUIDB.afkScreen,false,"switched off after that, it stays off")
flush()
E,flush,fire=Session()
equal(EraUIDB.afkScreen,false,"and stays off when SavedVariables are lost")
flush()
-- A 1.3.0 backup alone, with SavedVariables lost, is switched on once too.
E:SetSetting("afkScreenVersion",nil);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.afkScreen==true and EraUIDB.afkScreenVersion==2,true,"a 1.3.0 backup without SavedVariables gets the AFK Screen switched on")
flush()
E:SetSetting("afkScreen",false);E:SaveSettings();flush()
E,flush,fire=Session()
equal(EraUIDB.afkScreen,false,"and a switch-off after that sticks too")
flush()
-- Combat Spell Dragging became experimental and off unless chosen (Squirt's
-- call, after 1.7.3). A save from before has it on by the old default, with
-- no marker: switched off once, then a switch-on sticks, also when
-- SavedVariables are lost.
E:SetSetting("spellbookCombatDrag",true);E:SetSetting("combatDragVersion",nil);E:SaveSettings();flush()
E,flush,fire=Session(copy(EraUIDB))
equal(EraUIDB.spellbookCombatDrag==false and EraUIDB.combatDragVersion==1,true,"a save from before: Combat Spell Dragging off once, marked")
flush()
E:SetSetting("spellbookCombatDrag",true);E:SaveSettings();flush()
E,flush,fire=Session(copy(EraUIDB))
equal(EraUIDB.spellbookCombatDrag,true,"switched on after that, it stays on")
flush()
E,flush,fire=Session()
equal(EraUIDB.spellbookCombatDrag==true and EraUIDB.combatDragVersion==1,true,"and stays on, marker kept, when SavedVariables are lost")
flush()
E:SetSetting("spellbookCombatDrag",false);E:SaveSettings();flush()
E:SetSetting("afkScreen",true);E:SaveSettings();flush()
before=writes
for size=50,70 do E:SetSetting("cursorRingSize",size) end
equal(writes,before,"slider changes queue instead of writing immediately")
flush()
local chunks=tonumber(cvars.EraUIRecovery1Head:match("^[AB]:(%d+):"))
equal(writes-before,chunks+1,"rapid changes publish one snapshot")

-- Truncated/interrupted chunk writes must never publish a partial snapshot.
local goodHead=cvars.EraUIRecovery1Head
local inactive=goodHead:sub(1,1)=="A" and "B" or "A"
truncateWrite="^EraUIRecovery1"..inactive.."1$"
E:SetSetting("reminderSize",1);flush()
equal(cvars.EraUIRecovery1Head,goodHead,"truncated write keeps old header")
truncateWrite=nil
E,flush,fire=Session()
equal(EraUIDB.reminderSize,3,"old complete snapshot survives truncation")
flush();goodHead=cvars.EraUIRecovery1Head
inactive=goodHead:sub(1,1)=="A" and "B" or "A"
failWrite="^EraUIRecovery1"..inactive.."2$"
E:SetSetting("reminderSize",1);flush()
equal(cvars.EraUIRecovery1Head,goodHead,"mid-write failure keeps old header")
failWrite=nil
E,flush,fire=Session()
equal(EraUIDB.reminderSize,3,"old snapshot survives interrupted write")
flush()
goodHead=cvars.EraUIRecovery1Head
failWrite="^EraUIRecovery1Head$"
E:SetSetting("reminderSize",1);flush()
equal(cvars.EraUIRecovery1Head,goodHead,"failed publication keeps old header")
failWrite="^EraUIRecovery1Reset$"
equal(E.Persistence:Reset(),false,"failed reset reported")
equal(E.Persistence.resetting,nil,"failed reset leaves persistence running")
failWrite=nil
E,flush,fire=Session()
equal(EraUIDB.reminderSize,3,"failed publication keeps old settings")
flush()

-- Logout flushes direct table edits even when a queued save has not run.
E.ClassTools.Options().poisonPowder=75
EraUIDB.advancedCastBarPosition={x=35,y=-210,width=300,height=28}
fire("PLAYER_LOGOUT")
E,flush,fire=Session()
equal(E.ClassTools.Options().poisonPowder,75,"logout captures nested tool edit")
equal(EraUIDB.advancedCastBarPosition.width,300,"logout captures layout edit")
flush()

-- Corrupt recovery cannot partially apply data or destroy the existing backup.
local backup=copy(cvars)
cvars.EraUIRecovery1Head="A:999999:0"
local corruptHead=cvars.EraUIRecovery1Head
E,flush,fire=Session({reminderSize=2})
equal(EraUIDB.reminderSize,2,"corrupt header preserves SavedVariables")
flush();fire("PLAYER_LOGOUT")
equal(cvars.EraUIRecovery1Head,corruptHead,"corrupt backup not overwritten")
cvars=copy(backup)
local active=cvars.EraUIRecovery1Head:sub(1,1)
cvars["EraUIRecovery1"..active.."1"]="truncated"
E,flush,fire=Session({mapPosition={x=12,y=34}})
equal(EraUIDB.mapPosition.x,12,"bad checksum preserves SavedVariables")
equal(E.Persistence.blocked,true,"bad checksum blocks publishing")
cvars=copy(backup)

-- No character identity at ADDON_LOADED: restore at PLAYER_LOGIN instead.
E,flush,fire=Session(nil,nil,nil,true)
equal(E.Persistence.character,"Hunter-RealmTwo","late identity resolved")
equal(E.ClassTools.Options().mageWaterStacks,4,"late identity restores correct tools")
flush()

-- Reset invalidates recovery and a previously queued save cannot revive it.
E:SetSetting("reminderSize",1)
E.Persistence:Reset()
flush();fire("PLAYER_LOGOUT")
equal(cvars.EraUIRecovery1Reset,"1","queued saves and logout retain authoritative reset request")
E,flush,fire=Session()
equal(EraUIDB.reminderSize,nil,"reset starts without custom reminder size")
equal(E.ClassTools.Options().mageWaterStacks,nil,"reset starts without tool quantities")
flush()
equal(cvars.EraUIRecovery1Reset,"","verified fresh snapshot completes reset")
-- Class icon portraits read the game's own switches (Options > Interface), never EraUIDB.
do
    local oldBool,oldEra=GetCVarBool,_G.EraUI
    GetCVarBool=function(name) return name=="ReplaceMyPlayerPortrait" end
    local P={};assert(loadfile("Core/Init.lua"))("EraUI",P)
    equal(P.cvarSettings.classIconPortraitMine,"ReplaceMyPlayerPortrait","mine maps to the game's switch")
    equal(P.cvarSettings.classIconPortraitOthers,"ReplaceOtherPlayerPortraits","others map to the game's switch")
    EraUIDB={classIconPortraitMine=false,classIconPortraitOthers=true}
    equal(P:GetSavedSetting("classIconPortraitMine"),true,"mine reads the game's setting, not EraUIDB")
    equal(P:GetSavedSetting("classIconPortraitOthers"),false,"others too")
    GetCVarBool,_G.EraUI=oldBool,oldEra
end
-- The new /era layout note (the reorganisation after 1.4.0): decided once per
-- account, 1 (show once) only for accounts that used an earlier EraUI, 0 for
-- fresh installs; backed up, so a dismissed note stays dismissed.
do
    local function Fresh()
        for k in pairs(cvars) do cvars[k]=nil end
        character,realm="Hunter","RealmOne"
    end
    local classic=function(extra)
        local db={erauiMigrated=true,erauiSettingsMenuMigrated=true}
        for k,v in pairs(extra or {}) do db[k]=v end
        return db
    end
    Fresh();E,flush,fire=Session({},{},classic())
    equal(EraUIDB.layoutNotice,0,"a fresh install never gets the new layout note")
    flush()
    E,flush,fire=Session()
    equal(EraUIDB.layoutNotice,0,"and it stays decided when SavedVariables are lost")
    flush()
    Fresh();E,flush,fire=Session({afkScreenVersion=2},{},classic())
    equal(EraUIDB.layoutNotice,1,"a 1.4.0 save gets the note once")
    equal(EraUIDB.afkScreenVersion,2,"the AFK marker is untouched")
    flush()
    E,flush,fire=Session()
    equal(EraUIDB.layoutNotice,1,"a waiting note survives lost SavedVariables")
    flush()
    E:SetSetting("layoutNotice",0);E:SaveSettings();flush()
    E,flush,fire=Session(copy(EraUIDB),nil,classic({updateNotesSeen="1.4.0"}))
    equal(EraUIDB.layoutNotice,0,"once put away it is never asked for again")
    flush()
    E,flush,fire=Session()
    equal(EraUIDB.layoutNotice,0,"not even when SavedVariables are lost")
    flush()
    Fresh();E,flush,fire=Session({},{},classic({updateNotesSeen="1.3.0"}))
    equal(EraUIDB.layoutNotice,1,"an account that saw earlier update notes gets it")
    flush()
    Fresh();E,flush,fire=Session({},{},classic({erauiWelcomeSeen=true}))
    equal(EraUIDB.layoutNotice,1,"an account that saw the welcome gets it")
    flush()
    Fresh();cvars.EraUIOnboarding="Hunter-RealmOne:110,2,5"
    E,flush,fire=Session({},{},classic())
    equal(EraUIDB.layoutNotice,1,"a character that finished setup before gets it")
    flush()
    -- Each sign of an earlier EraUI on its own is enough.
    Fresh();E,flush,fire=Session({},{},classic({erauiSetupComplete=true}))
    equal(EraUIDB.layoutNotice,1,"an account that finished setup gets it, with nothing else seen")
    flush()
    Fresh();cvars.EraUIOnboarding="Hunter-RealmOne:010,2,5"
    E,flush,fire=Session({},{},classic())
    equal(EraUIClassicCharDB.onboarding.welcomeSeen==false and EraUIClassicCharDB.onboarding.setupComplete,true,"a character with only setup finished")
    equal(EraUIDB.layoutNotice,1,"gets it")
    flush()
    Fresh();cvars.EraUIOnboarding="Hunter-RealmOne:100,0,"
    E,flush,fire=Session({},{},classic())
    equal(EraUIClassicCharDB.onboarding.welcomeSeen==true and EraUIClassicCharDB.onboarding.setupComplete==false,true,"a character that only saw the welcome")
    equal(EraUIDB.layoutNotice,1,"gets it")
    flush()
    Fresh();cvars.EraUIOnboarding="Hunter-RealmOne:000,0,"
    E,flush,fire=Session({},{},classic())
    equal(EraUIDB.layoutNotice,0,"a character record with nothing seen is a fresh install")
    flush()
    Fresh();E,flush,fire=Session({layoutNotice=1},{},classic())
    equal(EraUIDB.layoutNotice,1,"a waiting note is kept")
    flush()
    Fresh();E,flush,fire=Session({layoutNotice=0,afkScreenVersion=2},{},classic({updateNotesSeen="1.4.0"}))
    equal(EraUIDB.layoutNotice,0,"a decided 0 is never turned into 1")
    flush()
end
-- The grouped /era layout (sub-tabs, one row per option): a welcome card
-- (layoutWelcome 1) for accounts that knew an earlier layout, by the same
-- signs as the old note, or a note still waiting; a new player's one-time
-- offer of the walkthrough (tourOffer 1) for everyone else. Each decided
-- once per account, both backed up. (The "just added" words per release:
-- the block after next.)
do
    local function Fresh()
        for k in pairs(cvars) do cvars[k]=nil end
        character,realm="Hunter","RealmOne"
    end
    local classic=function(extra)
        local db={erauiMigrated=true,erauiSettingsMenuMigrated=true}
        for k,v in pairs(extra or {}) do db[k]=v end
        return db
    end
    local function Decided() return EraUIDB.layoutWelcome.." "..EraUIDB.tourOffer end
    Fresh();E,flush,fire=Session({},{},classic())
    equal(EraUIDB.layoutWelcome,0,"a fresh install gets no welcome card")
    equal(EraUIDB.tourOffer,1,"but is offered the walkthrough, once")
    flush()
    E,flush,fire=Session()
    equal(Decided(),"0 1","both stay decided when SavedVariables are lost")
    flush()
    E:SetSetting("tourOffer",2);E:SaveSettings();flush()
    E,flush,fire=Session()
    equal(EraUIDB.tourOffer,2,"once offered, it stays offered, through lost SavedVariables too")
    flush()
    Fresh();E,flush,fire=Session({afkScreenVersion=2},{},classic())
    equal(EraUIDB.layoutWelcome,1,"an earlier EraUI's save gets the card once")
    equal(EraUIDB.tourOffer,0,"and is never offered the new player's walkthrough")
    equal(EraUIDB.afkScreenVersion.." "..EraUIDB.layoutNotice,"2 1","the AFK marker and the old note are decided as before")
    flush()
    E,flush,fire=Session()
    equal(EraUIDB.layoutWelcome,1,"a waiting card survives lost SavedVariables")
    equal(EraUIDB.tourOffer,0,"and so does the decided offer, as a number")
    flush()
    E:SetSetting("layoutWelcome",0);E:SaveSettings();flush()
    E,flush,fire=Session(copy(EraUIDB),nil,classic({updateNotesSeen="1.5.5"}))
    equal(EraUIDB.layoutWelcome,0,"once put away it is never asked for again")
    flush()
    E,flush,fire=Session()
    equal(EraUIDB.layoutWelcome,0,"not even when SavedVariables are lost")
    equal(EraUIDB.tourOffer,0,"the offer stays 0")
    flush()
    -- Each sign of an earlier EraUI on its own is enough.
    for label,extra in pairs({["update notes seen"]={updateNotesSeen="1.5.5"},["the welcome seen"]={erauiWelcomeSeen=true},
        ["setup finished on the account"]={erauiSetupComplete=true}}) do
        Fresh();E,flush,fire=Session({},{},classic(extra))
        equal(Decided(),"1 0",label..": the card, no new player's offer")
        flush()
    end
    Fresh();cvars.EraUIOnboarding="Hunter-RealmOne:110,2,2.5"
    E,flush,fire=Session({},{},classic())
    equal(Decided(),"1 0","a character that finished setup before gets the card")
    flush()
    Fresh();cvars.EraUIOnboarding="Hunter-RealmOne:000,0,"
    E,flush,fire=Session({},{},classic())
    equal(Decided(),"0 1","a character record with nothing seen is a fresh install")
    flush()
    -- The old one-time note: still waiting, the card replaces it; put away
    -- before (an account that used EraUI), the card still comes.
    Fresh();E,flush,fire=Session({layoutNotice=1},{},classic())
    equal(EraUIDB.layoutWelcome.." "..EraUIDB.layoutNotice.." "..EraUIDB.tourOffer,"1 1 0","a waiting old note: the card comes (the note is put away with it)")
    flush()
    Fresh();E,flush,fire=Session({layoutNotice=0},{},classic({updateNotesSeen="1.4.0"}))
    equal(EraUIDB.layoutWelcome.." "..EraUIDB.layoutNotice,"1 0","the old note put away: the card still comes, the note stays away")
    flush()
    -- Installed since the old note (so it was decided 0), with only the AFK
    -- marker left to show EraUI ran before: it knew the old tabs too.
    Fresh();E,flush,fire=Session({layoutNotice=0,afkScreenVersion=2},{},classic())
    equal(Decided(),"1 0","the AFK marker alone: the card, no offer")
    flush()
    Fresh();E,flush,fire=Session({layoutWelcome=0,afkScreenVersion=2},{},classic({updateNotesSeen="1.5.5"}))
    equal(Decided(),"0 0","a decided 0 is never turned into 1")
    flush()
    Fresh();E,flush,fire=Session({tourOffer=1,layoutWelcome=0,afkScreenVersion=2},{},classic({updateNotesSeen="1.5.5"}))
    equal(EraUIDB.tourOffer,1,"a decided offer is never decided again")
    flush()
    -- 1.6.0's single "just added" version is retired: cleared, and never
    -- backed up again.
    Fresh();E,flush,fire=Session({layoutWelcome=0,layoutPillsVersion="1.6.0",afkScreenVersion=2},{},classic({updateNotesSeen="1.6.0"}))
    equal(EraUIDB.layoutPillsVersion,nil,"the retired layoutPillsVersion is cleared")
    flush()
    E,flush,fire=Session()
    equal(EraUIDB.layoutPillsVersion,nil,"and not brought back from the backup")
    flush()
    -- Show me what's new glows until the account opens the release's
    -- walkthrough (Core/SettingsTour.lua saves that release as
    -- newsTourSeen). Backed up as text, so lost SavedVariables never bring
    -- the glow back; nothing at login decides or clears it.
    Fresh();E,flush,fire=Session({},{},classic())
    equal(EraUIDB.newsTourSeen,nil,"nothing opened on a new account")
    flush()
    E:SetSetting("newsTourSeen","1.7.0");E:SaveSettings();flush()
    E,flush,fire=Session()
    equal(EraUIDB.newsTourSeen,"1.7.0","the opened release survives lost SavedVariables")
    flush()
    E,flush,fire=Session(copy(EraUIDB),nil,classic({updateNotesSeen="1.7.0"}))
    equal(EraUIDB.newsTourSeen,"1.7.0","and is left as it is at the next login")
    flush()
    E:SetSetting("newsTourSeen",170);E:SaveSettings();flush()
    E,flush,fire=Session()
    equal(EraUIDB.newsTourSeen,nil,"only text is backed up")
    flush()
    -- The classic talents key offer's answer (Look/TalentKey.lua): "never"
    -- or "used", backed up as text, so lost SavedVariables never ask again;
    -- an answer forgotten by /era talentkey stays forgotten.
    Fresh();E,flush,fire=Session({},{},classic())
    equal(EraUIDB.talentKeyPrompt,nil,"no key offer answer on a new account")
    flush()
    EraUIDB.talentKeyPrompt="never";E:SaveSettings();flush()
    E,flush,fire=Session()
    equal(EraUIDB.talentKeyPrompt,"never","Don't ask again survives lost SavedVariables")
    flush()
    EraUIDB.talentKeyPrompt="used";E:SaveSettings();flush()
    E,flush,fire=Session(copy(EraUIDB),nil,classic({updateNotesSeen="1.7.0"}))
    equal(EraUIDB.talentKeyPrompt,"used","Use N's answer kept at the next login")
    flush()
    EraUIDB.talentKeyPrompt=nil;E:SaveSettings();flush()
    E,flush,fire=Session()
    equal(EraUIDB.talentKeyPrompt,nil,"a forgotten answer stays forgotten")
    flush()
end
-- What's New with the version read from the .toc (Core/Init.lua). Releases
-- 1.5.3 to 1.5.5 still called themselves 1.5.2, so every account that used
-- them has its notes marked seen at "1.5.2". On the first login with the
-- real number they see the newest notes once (What's New opens on the
-- running version's, with the two before), then not again for it; "just
-- added" is decided for the real one too.
do
    local function Fresh()
        for k in pairs(cvars) do cvars[k]=nil end
        character,realm="Hunter","RealmOne"
    end
    local classic=function(extra)
        local db={erauiMigrated=true,erauiSettingsMenuMigrated=true,erauiWelcomeSeen=true}
        for k,v in pairs(extra or {}) do db[k]=v end
        return db
    end
    local asked={}
    C_AddOns={GetAddOnMetadata=function(name,field) asked[#asked+1]=name..","..field; return name=="EraUI" and field=="Version" and "1.5.5" or nil end,
        IsAddOnLoaded=function() return false end}
    local shown=0
    local function Login(db,seen,fresh)
        E,flush,fire=Session(db,{onboarding=fresh and {} or {welcomeSeen=true,setupComplete=true}},
            fresh and {erauiMigrated=true,erauiSettingsMenuMigrated=true,updateNotesSeen=seen} or classic({updateNotesSeen=seen}))
        E.ShowUpdateNotes=function() shown=shown+1 end
        E.Classic.ShowWelcome=function() end -- a fresh install's welcome (EraUI's own, Core/Integration.lua)
        E.Classic.FirstRun();flush()
    end
    Fresh();Login({},"1.5.2")
    equal(E.version.." "..asked[1],"1.5.5 EraUI,Version","the version is the .toc's own")
    equal(shown.." "..E.Classic.db.updateNotesSeen,"1 1.5.5","an account last marked at the stuck 1.5.2 sees the newest notes once")
    equal(EraUIDB.justAddedVersion.." "..EraUIDB.justAddedFrom,"1.5.5 1.5.2","and \"just added\" counts from the version it updated from, to the real one")
    E.Classic.FirstRun();flush()
    equal(shown,1,"not twice in a session")
    Login(copy(EraUIDB),"1.5.5")
    equal(shown,1,"nor at the next login")
    Fresh();Login({},"",true)
    equal(shown.." "..E.Classic.db.updateNotesSeen,"1 1.5.5","a fresh install gets the welcome; its notes are marked seen without showing")
    -- A development copy (no number in its .toc) runs as "dev": the notes
    -- still show once for a returning account, the newest ones.
    C_AddOns.GetAddOnMetadata=function() return "@project-version@" end
    Fresh();Login({},"1.5.5")
    equal(E.version.." "..shown.." "..E.Classic.db.updateNotesSeen,"dev 2 dev","a development copy runs as dev and nothing breaks")
    C_AddOns=nil
end
-- "just added" after new options' names, per release (Core/Integration.lua
-- decides, Core/SettingsNav.lua reads): on the first load of each new
-- version, the version the account ran before it (justAddedFrom) and the one
-- it runs (justAddedVersion); a fresh install "" (no words). The version
-- before comes from the last decision, else the last notes seen, else (an
-- account that ran EraUI before, or "/era updates again") the release
-- before this one. Both backed up as text; a development copy decides
-- nothing.
do
    local function Fresh()
        for k in pairs(cvars) do cvars[k]=nil end
        character,realm="Hunter","RealmOne"
    end
    local classic=function(extra)
        local db={erauiMigrated=true,erauiSettingsMenuMigrated=true}
        for k,v in pairs(extra or {}) do db[k]=v end
        return db
    end
    local version="1.8.0"
    C_AddOns={GetAddOnMetadata=function(name,field) return name=="EraUI" and field=="Version" and version or nil end,
        IsAddOnLoaded=function() return false end}
    local function Decided() return tostring(EraUIDB.justAddedFrom).." > "..tostring(EraUIDB.justAddedVersion) end
    -- An update: the notes last seen say where it came from.
    Fresh();E,flush,fire=Session({},{},classic({updateNotesSeen="1.7.0",erauiWelcomeSeen=true}))
    equal(E.version,"1.8.0","the version comes from the .toc")
    equal(Decided(),"1.7.0 > 1.8.0","an update from 1.7.0: from 1.7.0 into 1.8.0")
    flush()
    -- Decided once: the next login (the notes now marked seen at 1.8.0)
    -- keeps it, and so does a login that lost SavedVariables.
    E,flush,fire=Session(copy(EraUIDB),nil,classic({updateNotesSeen="1.8.0"}))
    equal(Decided(),"1.7.0 > 1.8.0","the next login keeps it")
    flush()
    -- (The notes, kept apart, say 1.8.0 by now, so only the backup can
    -- bring back 1.7.0.)
    E,flush,fire=Session(nil,nil,classic({updateNotesSeen="1.8.0"}))
    equal(Decided(),"1.7.0 > 1.8.0","lost SavedVariables: back from the backup, as text")
    equal(type(EraUIDB.justAddedFrom)..type(EraUIDB.justAddedVersion),"stringstring","both strings")
    flush()
    -- The next version counts from the version saved here, not the notes.
    version="1.9.0"
    E,flush,fire=Session(copy(EraUIDB),nil,classic({updateNotesSeen="1.5.5"}))
    equal(Decided(),"1.8.0 > 1.9.0","the next update counts from the version it ran last")
    flush()
    -- A fresh install: nothing is "just added" (everything is new to it),
    -- until its first update.
    version="1.8.0"
    Fresh();E,flush,fire=Session({},{},classic())
    equal(Decided()," > 1.8.0","a fresh install: no from")
    flush()
    version="1.9.0"
    E,flush,fire=Session(copy(EraUIDB),nil,classic({updateNotesSeen="1.8.0"}))
    equal(Decided(),"1.8.0 > 1.9.0","its first update counts from the version it installed")
    flush()
    -- An account that ran EraUI before but whose last version is unknown
    -- (its notes lost): the release before the one running.
    version="1.8.0"
    Fresh();E,flush,fire=Session({afkScreenVersion=2},{},classic())
    equal(Decided(),"1.7.3 > 1.8.0","an earlier EraUI, version unknown: from the release before this one")
    flush()
    version="1.7.0"
    Fresh();E,flush,fire=Session({afkScreenVersion=2},{},classic())
    equal(Decided(),"1.6.0 > 1.7.0","the release before a release with notes is the one under it")
    flush()
    version="1.7.1"
    Fresh();E,flush,fire=Session({afkScreenVersion=2},{},classic())
    equal(Decided(),"1.7.0 > 1.7.1","1.7.1: the release under it is 1.7.0")
    flush()
    version="1.7.2"
    Fresh();E,flush,fire=Session({afkScreenVersion=2},{},classic())
    equal(Decided(),"1.7.1 > 1.7.2","1.7.2: the release under it is 1.7.1")
    flush()
    -- "/era updates again" (notes seen "0"): on the next load, as an update
    -- from the release before; the version stays decided.
    version="1.8.0"
    Fresh();E,flush,fire=Session({},{},classic({updateNotesSeen="1.8.0",erauiWelcomeSeen=true}))
    equal(Decided(),"1.8.0 > 1.8.0","already on 1.8.0's notes: nothing newer")
    flush()
    E,flush,fire=Session(copy(EraUIDB),nil,classic({updateNotesSeen="0"}))
    equal(Decided(),"1.7.3 > 1.8.0","/era updates again: as an update from 1.7.3")
    flush()
    -- "/era updates again" with the new version's first load still to come:
    -- as an update from the release before, never from "0" (which would make
    -- every earlier release's options "just added").
    Fresh();E,flush,fire=Session({afkScreenVersion=2},{},classic({updateNotesSeen="0"}))
    equal(Decided(),"1.7.3 > 1.8.0","/era updates again before the first load of a new version: from 1.7.3")
    flush()
    -- A development copy decides nothing.
    C_AddOns.GetAddOnMetadata=function() return "@project-version@" end
    Fresh();E,flush,fire=Session({},{},classic({updateNotesSeen="1.7.0"}))
    equal(E.version.." "..Decided(),"dev nil > nil","a development copy decides nothing")
    flush()
    C_AddOns=nil
end
-- The Poison Reminders panel became the rogue's POISON! class reminder (after
-- 1.5.1). Its users keep poison alerts, once; the two old alerts become one;
-- the new switches and picks are backed up like the others.
do
    local function Fresh()
        for k in pairs(cvars) do cvars[k]=nil end
        character,realm="Hunter","RealmOne"
    end
    local classic=function(extra)
        local db={erauiMigrated=true,erauiSettingsMenuMigrated=true}
        for k,v in pairs(extra or {}) do db[k]=v end
        return db
    end
    equal(E.settingDefaults.poisonReminders,false,"the old switch is still known, so a backup of it is read")
    Fresh();E,flush,fire=Session({poisonReminders=true,classReminders=false,reminder_PRIEST_inner=true},{},classic({eraui_poisonReminders=true}))
    equal(EraUIDB.classReminders,true,"an old Poison Reminders user gets Class Reminders & Buffs on")
    equal(EraUIDB.reminder_ROGUE_poison,true,"with POISON! on")
    equal(EraUIDB.poisonReminders,false,"the old switch is spent")
    equal(E.Classic.db.eraui_poisonReminders==false and E.Classic.db.eraui_classReminders==true,true,"in the old mirror too")
    -- Class Reminders & Buffs is one switch for the whole account and was off,
    -- so every other class still shows nothing: each alert on by default goes
    -- off; ones off by default, and a choice already made, are left alone.
    local function OtherClasses()
        local on,off,untouched=0,0,0
        for class,defs in pairs(E.ReminderSpells) do
            if class~="ROGUE" then
                for _,def in ipairs(defs) do
                    local v=EraUIDB["reminder_"..class.."_"..def.key]
                    if v==nil then untouched=untouched+1 elseif v then on=on+1 else off=off+1 end
                end
            end
        end
        return on,off,untouched
    end
    local on,off,untouched=OtherClasses()
    equal(on.." on, "..off.." off, "..untouched.." untouched","1 on, 17 off, 9 untouched","the other classes' alerts")
    equal(EraUIDB.reminder_WARRIOR_battleShout==false and EraUIDB.reminder_HUNTER_pet==false and EraUIDB.reminder_WARLOCK_healthstone==false,true,
        "BATTLE SHOUT!, SUMMON PET! and CREATE HEALTHSTONE! go off")
    equal(EraUIDB.reminder_PALADIN_seal==nil and EraUIDB.reminder_HUNTER_petHealth==nil,true,"SEAL! and PET LOW HEALTH!, off by default, are left alone")
    equal(EraUIDB.reminder_PRIEST_inner,true,"INNER FIRE! switched on before stays on")
    flush()
    E,flush,fire=Session()
    equal(EraUIDB.classReminders==true and EraUIDB.reminder_ROGUE_poison==true and EraUIDB.poisonReminders==false,true,"the move survives missing SavedVariables")
    equal(EraUIDB.reminder_WARRIOR_battleShout,false,"and so do the other classes' alerts going off")
    flush()
    -- With Class Reminders & Buffs already on, every class keeps its alerts.
    Fresh();E,flush,fire=Session({poisonReminders=true,classReminders=true},{},classic())
    on,off,untouched=OtherClasses()
    equal(EraUIDB.reminder_ROGUE_poison==true and on+off==0,true,"Class Reminders & Buffs already on: POISON! on, every other class untouched")
    flush()
    Fresh();E,flush,fire=Session({poisonReminders=true,classReminders=false},{},classic({eraui_poisonReminders=true}))
    flush()
    E:SetSetting("classReminders",false);E:SaveSettings();flush()
    E,flush,fire=Session()
    equal(EraUIDB.classReminders,false,"Class Reminders & Buffs switched off after that stays off")
    flush()
    E,flush,fire=Session(copy(EraUIDB),nil,classic({eraui_poisonReminders=false,eraui_classReminders=false}))
    equal(EraUIDB.classReminders,false,"with SavedVariables too: it happens once")
    flush()
    -- A 1.5.1 backup alone, with SavedVariables lost, moves over too.
    Fresh();E,flush,fire=Session({},{},classic())
    E:SetSetting("poisonReminders",true);E:SaveSettings();flush()
    equal(EraUIDB.classReminders,false,"a 1.5.1 backup: Poison Reminders on, Class Reminders & Buffs off")
    E,flush,fire=Session()
    equal(EraUIDB.classReminders==true and EraUIDB.reminder_ROGUE_poison==true and EraUIDB.poisonReminders==false,true,"read from the backup alone, it moves over")
    flush()
    -- Without the old panel nothing changes.
    Fresh();E,flush,fire=Session({classReminders=false},{},classic())
    equal(EraUIDB.classReminders==false and EraUIDB.reminder_ROGUE_poison==nil,true,"no old panel: Class Reminders & Buffs left as it was")
    flush()
    -- The two old alerts: off only when both were. The main hand's spot is kept.
    Fresh();E,flush,fire=Session({reminder_ROGUE_poisonMain=false,reminder_ROGUE_poisonOff=false,
        reminderPX_ROGUE_poisonMain=40.5,reminderPY_ROGUE_poisonMain=-20,reminderPX_ROGUE_poisonOff=1,reminderPY_ROGUE_poisonOff=2},{},classic())
    equal(EraUIDB.reminder_ROGUE_poison,false,"both old poison alerts off: POISON! off")
    equal(EraUIDB.reminderPX_ROGUE_poison==40.5 and EraUIDB.reminderPY_ROGUE_poison==-20,true,"where the main hand's alert was dragged")
    local left=0
    for _,key in ipairs({"reminder_ROGUE_poisonMain","reminder_ROGUE_poisonOff","reminderPX_ROGUE_poisonMain","reminderPY_ROGUE_poisonMain","reminderPX_ROGUE_poisonOff","reminderPY_ROGUE_poisonOff"}) do
        if EraUIDB[key]~=nil then left=left+1 end
    end
    equal(left,0,"the old keys are cleared")
    flush()
    E,flush,fire=Session()
    equal(EraUIDB.reminder_ROGUE_poison==false and EraUIDB.reminderPX_ROGUE_poison==40.5,true,"that survives missing SavedVariables")
    equal(EraUIDB.reminder_ROGUE_poisonMain,nil,"and the old keys don't come back")
    flush()
    Fresh();E,flush,fire=Session({reminder_ROGUE_poisonMain=false,reminder_ROGUE_poisonOff=true},{},classic())
    equal(EraUIDB.reminder_ROGUE_poison,nil,"the off hand's alert on: POISON! stays on")
    flush()
    Fresh();E,flush,fire=Session({reminder_ROGUE_poisonOff=false},{},classic())
    equal(EraUIDB.reminder_ROGUE_poison,nil,"the main hand's alert on by default: POISON! stays on")
    flush()
    Fresh();E,flush,fire=Session({reminder_ROGUE_poisonMain=false},{},classic())
    equal(EraUIDB.reminder_ROGUE_poison,false,"the main hand's alert off, the off hand's left at its default (off): POISON! off")
    flush()
    Fresh();E,flush,fire=Session({reminder_ROGUE_poison=true,reminder_ROGUE_poisonMain=false},{},classic())
    equal(EraUIDB.reminder_ROGUE_poison,true,"a POISON! choice already made wins")
    equal(EraUIDB.reminder_ROGUE_poisonMain,nil,"and the old key still goes")
    flush()
    -- Old alerts that only the skinning layer's mirror remembers.
    Fresh();local mirror=classic({eraui_reminder_ROGUE_poisonMain=false,eraui_reminder_ROGUE_poisonOff=false})
    E,flush,fire=Session({},{},mirror)
    equal(EraUIDB.reminder_ROGUE_poison,false,"old alerts from the mirror move over too")
    equal(mirror.eraui_reminder_ROGUE_poisonMain==nil and mirror.eraui_reminder_ROGUE_poisonOff==nil,true,"and the mirror forgets them")
    flush()
    -- New switches and picks survive missing SavedVariables. The picks are
    -- each character's own.
    E:SetSetting("reminderPoisonClick",true)
    E.ClassTools.Options().poisonPickMain=2892;E.ClassTools.Options().poisonPickOff=3775
    EraUIDB.reminderPX_ROGUE_poison=12;EraUIDB.reminderPY_ROGUE_poison=-34;E:SaveSettings();flush()
    E,flush,fire=Session()
    equal(EraUIDB.reminderPoisonClick,true,"Click to apply poisons survives")
    equal(E.ClassTools.Options().poisonPickMain==2892 and E.ClassTools.Options().poisonPickOff==3775,true,"each hand's poison survives, for this character")
    equal(EraUIDB.poisonPickMain==nil and EraUIDB.reminderChoice_ROGUE_poisonMain==nil,true,"not as an account setting")
    equal(EraUIDB.reminderPX_ROGUE_poison==12 and EraUIDB.reminderPY_ROGUE_poison==-34,true,"POISON!'s spot survives")
    flush()
    character="Alt"
    E,flush,fire=Session()
    equal(E.ClassTools.Options().poisonPickMain==nil and EraUIDB.reminderPoisonClick==true,true,"another character keeps picks of its own, and the account's switches")
    character="Hunter"
    E,flush,fire=Session();flush()
    -- Nothing to move: nothing is saved for it.
    local saved=writes
    E,flush,fire=Session(copy(EraUIDB),nil,classic());flush()
    equal(writes,saved,"a settled account writes nothing at login")
end
-- A full restart (2026-10-17 audit A1): the game never writes addon CVars to
-- disk, so the swing mirror and the whole backup are gone and only
-- SavedVariables come back. The swing toggles live in the character's
-- SavedVariables, so both timers stay on; another character doesn't get
-- them; an old CVar-only choice moves over once; /era reset still clears them.
do
    local function Restart() for k in pairs(cvars) do cvars[k]=nil end end
    local function classic() return {erauiMigrated=true,erauiSettingsMenuMigrated=true} end
    Restart();character,realm="Warrior","RealmOne"
    E,flush,fire=Session({},{},classic())
    E:SetCharSetting("swingTimer",true);E:SetCharSetting("rangedSwingTimer",true);flush()
    fire("PLAYER_LOGOUT")
    local account,warrior=copy(EraUIDB),copy(EraUIClassicCharDB)
    equal(warrior.swing.swingTimer==true and warrior.swing.rangedSwingTimer==true,true,"both swing toggles in the character's SavedVariables")
    Restart()
    E,flush,fire=Session(copy(account),copy(warrior),classic())
    equal(E:GetCharSetting("swingTimer"),true,"Swing Timer still on after a full restart")
    equal(E:GetCharSetting("rangedSwingTimer"),true,"Ranged Swing Timer still on after a full restart")
    flush()
    character="Mage"
    E,flush,fire=Session(copy(account),{},classic())
    equal(E:GetCharSetting("swingTimer") or E:GetCharSetting("rangedSwingTimer"),false,"another character doesn't get them")
    flush()
    character="Warrior"
    E:SetCharSetting("rangedSwingTimer",false)
    equal(EraUIClassicCharDB.swing.rangedSwingTimer,false,"a toggle switched off is saved off")
    -- Before this, the toggles lived in the CVar alone: read once, kept in SavedVariables.
    Restart();character="Rogue"
    cvars.EraUICharSwing="Rogue-RealmOne:11"
    E,flush,fire=Session(copy(account),{},classic())
    equal(EraUIClassicCharDB.swing.swingTimer==true and EraUIClassicCharDB.swing.rangedSwingTimer==true,true,"an old CVar-only choice moves into SavedVariables")
    local rogue=copy(EraUIClassicCharDB);flush()
    Restart()
    E,flush,fire=Session(copy(account),copy(rogue),classic())
    equal(E:GetCharSetting("swingTimer") and E:GetCharSetting("rangedSwingTimer"),true,"and survives the next restart")
    flush()
    -- Lost SavedVariables in the same session: the backup still brings them back.
    E,flush,fire=Session(copy(account),{},classic())
    equal(E:GetCharSetting("swingTimer") and E:GetCharSetting("rangedSwingTimer"),true,"lost character SavedVariables: back from this session's backup")
    equal(EraUIClassicCharDB.swing.swingTimer,true,"and written into SavedVariables again")
    flush()
    -- /era reset still clears them, SavedVariables and all.
    character="Warrior"
    E,flush,fire=Session(copy(account),copy(warrior),classic())
    equal(E.Persistence:Reset(),true,"reset requested")
    flush();fire("PLAYER_LOGOUT")
    E,flush,fire=Session(copy(account),copy(warrior),classic())
    equal(E:GetCharSetting("swingTimer") or E:GetCharSetting("rangedSwingTimer"),false,"/era reset still clears them")
    equal(EraUIClassicCharDB.swing,nil,"from SavedVariables too")
    flush()
    equal(cvars.EraUIRecovery1Reset,"","the reset completes")
end
-- The backup's size (2026-10-17 audit A3): it once held every character's
-- trainer quotes and filled up after about six characters at their trainers
-- in one session; a stale backup then overwrote newer settings at /reload.
-- The quotes are left out now (the next trainer visit records them again)
-- and the ones SavedVariables hold stay; a backup still too big lets the
-- characters seen longest ago go first, never the one playing or the
-- account; one that can't fit at all is dropped, so SavedVariables win.
do
    local function Restart() for k in pairs(cvars) do cvars[k]=nil end end
    local function classic() return {erauiMigrated=true,erauiSettingsMenuMigrated=true} end
    local function Warned(from)
        for i=from+1,#messages do if messages[i]:find("could not be saved",1,true) then return true end end
        return false
    end
    local function Backup()
        local head=cvars.EraUIRecovery1Head
        local bank,count=(head or ""):match("^([AB]):(%d+):")
        if not bank then return "" end
        local parts={}
        for i=1,tonumber(count) do parts[i]=cvars["EraUIRecovery1"..bank..i] end
        return table.concat(parts)
    end
    local function Quotes(class)
        local entries={}
        for i=1,300 do
            local name="Spell "..class.." "..i
            entries[name.."\031Rank "..i]={name=name,rank="Rank "..i,cost=i*100,level=i%60+1,spellID=i,trainer=true,
                requirements={[name.." (Rank "..(i-1)..")"]=true}}
        end
        return {entries=entries,trainer="Class trainer",updated="2026-10-28",build="70425"}
    end
    Restart();realm="RealmOne"
    local account,from={},#messages
    for i,class in ipairs({"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}) do
        character=class:sub(1,1)..class:sub(2):lower()
        E,flush,fire=Session(copy(account),{classTools={trainingGuide=Quotes(class),feedFish=(i%2==0)}},classic())
        flush();account=copy(EraUIDB)
    end
    equal(Warned(from),false,"nine characters with full trainer quotes in one session: every save fits")
    local backup=Backup()
    equal(backup~="" and #backup<20000,true,"the backup stays small ("..#backup.." bytes)")
    equal(backup:find("Spell DRUID",1,true),nil,"no trainer quote in it")
    -- An account setting changed on the last character survives a /reload,
    -- with SavedVariables and without.
    E:SetSetting("cursorRingSize",42);flush()
    local druid=copy(EraUIClassicCharDB)
    E,flush,fire=Session(copy(EraUIDB),copy(druid),classic())
    equal(EraUIDB.cursorRingSize,42,"an account setting changed on the ninth character survives /reload")
    equal(E.ClassTools.Options().trainingGuide and E.ClassTools.Options().trainingGuide.entries["Spell DRUID 7\031Rank 7"].cost,700,
        "the trainer quotes SavedVariables hold stay")
    flush()
    E,flush,fire=Session(nil,nil,classic())
    equal(EraUIDB.cursorRingSize,42,"and with SavedVariables lost")
    equal(E.ClassTools.Options().trainingGuide,nil,"lost SavedVariables: the quotes come back at the next trainer visit")
    flush()
    -- Still too big: the characters seen longest ago go first.
    Restart();account,from={},#messages
    local letters={"Aa","Bb","Cc","Dd","Ee"}
    for _,name in ipairs(letters) do
        character=name
        E,flush,fire=Session(copy(account),{classTools={notes=string.rep(name,15000)}},classic())
        flush();account=copy(EraUIDB)
    end
    equal(Warned(from),false,"too many big characters: the oldest dropped quietly, every save fits")
    for _,name in ipairs(letters) do
        character=name
        E,flush,fire=Session(copy(account),nil,classic())
        local kept=E.ClassTools.Options().notes~=nil
        equal(kept,name~="Aa" and name~="Bb","lost SavedVariables, "..name..": "..(kept and "kept" or "dropped, seen longest ago"))
        flush()
    end
    -- Too big on its own (or not storable at all): no backup, SavedVariables win.
    for _,odd in ipairs({{notes=string.rep("Z",130000)},{feedPosition={x=0/0}}}) do
        Restart();character,from="Zz",#messages
        E,flush,fire=Session({cursorRingSize=50},{classTools={}},classic())
        flush()
        equal(Backup()~="",true,"a backup to begin with")
        E.ClassTools.Options().notes,E.ClassTools.Options().feedPosition=odd.notes,odd.feedPosition
        E:SetSetting("cursorRingSize",55);flush()
        equal(Warned(from) and cvars.EraUIRecovery1Head,"","can't be saved: said once, and the old backup is dropped")
        local saved=copy(EraUIDB)
        E,flush,fire=Session(saved,{classTools={}},classic())
        equal(EraUIDB.cursorRingSize,55,"so /reload keeps the newer setting, never the old backup's")
        flush()
    end
end
-- Audit A9: on a brand-new character Forever's keyboard and mouse intro shows
-- about 4 s after login; the welcome card waits for it to close, looking
-- once a second. An intro that is on but not shown yet holds the card 10 s
-- at most. The tutorial's frame and records refuse writes, so nothing is
-- written on them.
do
    for k in pairs(cvars) do cvars[k]=nil end
    character,realm="Hunter","RealmOne"
    local now=100
    GetTime=function() return now end
    local function Sealed(t,label) return setmetatable({},{__index=t,__newindex=function(_,k) error("wrote "..tostring(k).." on "..label) end}) end
    local introState,frameState={IsActive=true},{shown=false}
    TutorialManager=Sealed({Tutorials=Sealed({Intro_KeyboardMouse=Sealed(introState,"the intro")},"the tutorials")},"TutorialManager")
    TutorialKeyboardMouseFrame_Frame=Sealed({IsShown=function() return frameState.shown end},"the intro frame")
    local welcomed=0
    local function Login()
        welcomed=0
        E,flush,fire=Session({},{onboarding={}},{erauiMigrated=true,erauiSettingsMenuMigrated=true})
        E.ShowUpdateNotes=function() end
        E.Classic.ShowWelcome=function() welcomed=welcomed+1 end
        E.Classic.FirstRun()
    end
    Login()
    equal(welcomed,0,"A9: the intro on but not shown yet: the welcome card waits")
    now=104;frameState.shown=true;flush()
    equal(welcomed,0,"A9: the intro on screen: still waiting")
    now=140;flush()
    equal(welcomed,0,"A9: still on screen long after: still waiting (the grace is only for one not shown yet)")
    frameState.shown,introState.IsActive=false,false;now=141;flush()
    equal(welcomed,1,"A9: the intro closed (OK, Skip or a quest): the card opens")
    flush()
    equal(welcomed,1,"A9: once")
    -- On, but it never shows (the game held it back): 10 s at most.
    now=200;introState.IsActive=true;Login()
    for _=1,9 do now=now+1;flush() end
    equal(welcomed,0,"A9: an intro on but never shown holds the card")
    now=now+1;flush()
    equal(welcomed,1,"A9: for 10 s at most")
    -- No intro (an older character, tutorials off, or not loaded): at once.
    introState.IsActive=false;Login()
    equal(welcomed,1,"A9: no intro: the card opens at once, as before")
    TutorialManager,TutorialKeyboardMouseFrame_Frame=nil,nil;Login()
    equal(welcomed,1,"A9: the tutorial not loaded at all: at once")
    GetTime=nil
end
-- Mini-game best scores (Modules/MiniGames.lua): the account's in its
-- settings, each character's in its record (its bests only, never Azeroth
-- Blast's kept board). Both SavedVariables lost: both come back.
do
    for k in pairs(cvars) do cvars[k]=nil end
    character,realm="Hunter","RealmOne"
    local function classic() return {erauiMigrated=true,erauiSettingsMenuMigrated=true} end
    E,flush,fire=Session({},{},classic())
    EraUIClassicCharDB.miniGames={best={whack=42,blast=1730,odd=0/0,bad="x",low=-3},
        games={blast={board=string.rep("orc,",63).."orc",score=990,meter=4,version=1}}}
    E:SetSetting("miniGameBest",{whack=57,blast=1730})
    E:SaveSettings();flush()
    local bank,count=cvars.EraUIRecovery1Head:match("^([AB]):(%d+):")
    local parts={}
    for i=1,tonumber(count) do parts[i]=cvars["EraUIRecovery1"..bank..i] end
    equal(table.concat(parts):find("orc,orc",1,true),nil,"Azeroth Blast's kept board isn't in the backup")
    E,flush,fire=Session()
    local games=EraUIClassicCharDB.miniGames
    equal(games and games.best.whack.." "..games.best.blast,"42 1730","both SavedVariables lost: this character's mini-game bests come back")
    equal(games.best.odd==nil and games.best.bad==nil and games.best.low==nil and games.games==nil,true,"only whole scores, no kept board")
    equal(EraUIDB.miniGameBest.whack.." "..EraUIDB.miniGameBest.blast,"57 1730","and the account's")
    flush()
    -- SavedVariables there too: a best only rises, so the higher of the two.
    E,flush,fire=Session(copy(EraUIDB),{miniGames={best={whack=60,blast=3},games={blast={score=1}}}},classic())
    games=EraUIClassicCharDB.miniGames
    equal(games.best.whack.." "..games.best.blast.." "..games.games.blast.score,"60 1730 1","SavedVariables kept: the higher best of each, the board left alone")
    flush()
    character="Mage"
    E,flush,fire=Session()
    equal(EraUIClassicCharDB.miniGames,nil,"another character doesn't get them")
    flush()
    character="Hunter"
end
-- The mini-games' progress (Modules/MiniGameProgress.lua): backed up with the
-- account's settings; read back, the record with the newer stamp wins (a level
-- played after the last backup), SavedVariables' on a tie. The in-level
-- snapshots (miniGameResume) are never backed up.
do
    for k in pairs(cvars) do cvars[k]=nil end
    character,realm="Hunter","RealmOne"
    local function classic() return {erauiMigrated=true,erauiSettingsMenuMigrated=true} end
    local function Progress(stamp,coins)
        return {version=1,stamp=stamp,coins=coins,earned=coins,powers={mallet=1},unlocked={shop=true},cards={},gifts={},
            blast={level=4,stars="321",best={[1]=900,[2]=700},last="level",look="stone",tries=3,wins=3},
            whack={stage=2,stars="2",best={[1]=20},last="stage",mallet="wood",tries=1,wins=1}}
    end
    E,flush,fire=Session({},{},classic())
    E:SetSetting("miniGameProgress",Progress(5,40))
    E:SetSetting("miniGameResume",{version=1,blast={v=1,level=4,board=string.rep("orc,",63).."orc"}})
    E:SaveSettings();flush()
    local bank,count=cvars.EraUIRecovery1Head:match("^([AB]):(%d+):")
    local parts={}
    for i=1,tonumber(count) do parts[i]=cvars["EraUIRecovery1"..bank..i] end
    equal(table.concat(parts):find("miniGameProgress",1,true)~=nil,true,"the mini-games' progress is in the backup")
    equal(table.concat(parts):find("miniGameResume",1,true),nil,"the level in progress isn't")
    E,flush,fire=Session()
    local p=EraUIDB.miniGameProgress
    equal(p and p.stamp.." "..p.coins.." "..p.blast.stars.." "..p.blast.best[1].." "..p.whack.stage,"5 40 321 900 2",
        "SavedVariables lost: the progress comes back whole")
    flush()
    E,flush,fire=Session({miniGameProgress=Progress(9,70)},{},classic())
    equal(EraUIDB.miniGameProgress.stamp.." "..EraUIDB.miniGameProgress.coins,"9 70","SavedVariables newer than the backup: theirs is kept")
    flush()
    -- That session's save made the backup stamp 9; an older SavedVariables loses to it.
    E,flush,fire=Session({miniGameProgress=Progress(2,10)},{},classic())
    equal(EraUIDB.miniGameProgress.stamp.." "..EraUIDB.miniGameProgress.coins,"9 70","SavedVariables older than the backup: the backup's")
    flush()
    E,flush,fire=Session({miniGameProgress=Progress(9,71)},{},classic())
    equal(EraUIDB.miniGameProgress.coins,71,"a tie: SavedVariables' record")
    flush()
    E,flush,fire=Session({miniGameProgress={coins=999}},{},classic())
    equal(EraUIDB.miniGameProgress.stamp,9,"a record with no stamp never beats the backup")
    flush()
end
-- Action Rings (Modules/RingData.lua): each character's rings in its record,
-- only the version, each ring's name and kind, and each slice's kind, id,
-- name, rank and hand (no icons). Read back only when SavedVariables lost
-- them, never over ones there.
do
    for k in pairs(cvars) do cvars[k]=nil end
    character,realm="Hunter","RealmOne"
    local function classic() return {erauiMigrated=true,erauiSettingsMenuMigrated=true} end
    E,flush,fire=Session({},{},classic())
    EraUIClassicCharDB.actionRings={version=1,old={junk=true},rings={
        [1]={kind="custom",name="Travel",slices={{kind="spell",id=587,name="Conjure Food",icon=133,rank="exact"},
            {kind="item",id=6947,name="Instant Poison",icon=99,hand=17},5,{kind="x"},{kind="pet",id="BattlePet-0-1",name="Cat"}}},
        [3]={kind="quest",name="Quest Items"},[12]={kind="custom",name="Past ten"}}}
    E:SaveSettings();flush()
    E,flush,fire=Session()
    local rings=EraUIClassicCharDB.actionRings
    equal(rings and rings.version.." "..rings.rings[1].name.." "..#rings.rings[1].slices.." "..rings.rings[3].kind,"1 Travel 3 quest",
        "both SavedVariables lost: this character's rings come back")
    local slices=rings.rings[1].slices
    equal(slices[1].id.." "..slices[1].rank.." "..tostring(slices[1].icon).." "..slices[2].hand.." "..slices[3].kind.." "..slices[3].id,
        "587 exact nil 17 pet BattlePet-0-1","each slice's kind, id, rank and hand, no icon; junk slices gone")
    equal(tostring(rings.rings[12]).." "..tostring(rings.old),"nil nil","no ring past the tenth, nothing else kept")
    flush()
    -- SavedVariables there: theirs stay.
    E,flush,fire=Session(copy(EraUIDB),{actionRings={version=1,rings={[2]={kind="raid",name="Marks"}}}},classic())
    equal(EraUIClassicCharDB.actionRings.rings[2].name.." "..tostring(EraUIClassicCharDB.actionRings.rings[1]),"Marks nil",
        "SavedVariables kept: the backup never writes over them")
    flush()
    character="Mage"
    E,flush,fire=Session()
    equal(EraUIClassicCharDB.actionRings,nil,"another character doesn't get them")
    flush()
    character="Hunter"
end
-- Trinket sets (Modules/TrinketSets.lua): each character's sets in its
-- record, only the version, each set's name, the item ID in each of its four
-- slots and the Trinket Set key it answers to (one of the ten, or none).
-- There is no limit on how many sets a character keeps. Read back only when
-- SavedVariables lost them.
do
    for k in pairs(cvars) do cvars[k]=nil end
    character,realm="Hunter","RealmOne"
    local function classic() return {erauiMigrated=true,erauiSettingsMenuMigrated=true} end
    E,flush,fire=Session({},{},classic())
    local many={}
    for i=1,40 do many[i]={name="Set "..i,items={[13]=4500+i}} end
    many[41]={name="Fire fight",items={[13]=4500,[14]=4502,[11]=4700,[5]=99},icon="art.junk",key=3}
    many[42]={items={[13]=4500}}
    many[2].key=99
    EraUIClassicCharDB.trinketSets={version=1,sets=many}
    E:SaveSettings();flush()
    E,flush,fire=Session()
    local sets=EraUIClassicCharDB.trinketSets
    equal(sets and sets.version.." "..#sets.sets.." "..sets.sets[1].name.." "..sets.sets[1].items[13],"1 41 Set 1 4501",
        "both SavedVariables lost: all forty-one named sets come back, nothing capping how many")
    local kit=sets.sets[41]
    equal(kit.name.." "..kit.items[13].." "..kit.items[14].." "..kit.items[11].." "..tostring(kit.items[12])
        .." "..tostring(kit.items[5]).." "..tostring(kit.icon).." "..kit.key,"Fire fight 4500 4502 4700 nil nil nil 3",
        "each set's name, its own four slots and the key it answers to, nothing else kept and no slot of the game's own")
    equal(tostring(sets.sets[2].key),"nil","a key that is not one of the ten goes")
    flush()
    -- SavedVariables there: theirs stay.
    E,flush,fire=Session(copy(EraUIDB),{trinketSets={version=1,sets={{name="Mine",items={[13]=4502}}}}},classic())
    equal(#EraUIClassicCharDB.trinketSets.sets.." "..EraUIClassicCharDB.trinketSets.sets[1].name,"1 Mine",
        "SavedVariables kept: the backup never writes over them")
    flush()
    character="Mage"
    E,flush,fire=Session()
    equal(EraUIClassicCharDB.trinketSets,nil,"another character doesn't get them")
    flush()
    character="Hunter"
end
print("Persistence recovery checks passed: " .. checks .. " assertions.")
