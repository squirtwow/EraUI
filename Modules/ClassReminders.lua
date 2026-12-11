local _,E=...
local T=E.ClassTools
local M={};E:RegisterModule("ClassReminders",M)
local class,panel,rows,dropdown,preview
local dragging=false
local mapHooked
-- Matches the module's events to the option (made in M:Initialize).
local listen

local AURA_MAX=80
local GROUP_EVERY=5
local DEFAULT_Y=120
local SIZES={
 {key="Small",text=20,icon=40,sub=10,row=108},
 {key="Normal",text=25,icon=52,sub=12,row=134},
 {key="Large",text=32,icon=68,sub=14,row=172},
}

local function Enabled()return E:GetSetting("enabled") and E:GetSetting("classReminders")end
local function Definitions()return E.ReminderSpells[class]or{}end
-- POISON!'s hands, picks and clicks (Modules/ClassReminderPoisons.lua).
local Poisons=E.ReminderPoisons
-- Only pet reminders can be clicked in combat: the game itself shows each
-- one's secure alert by these macro conditions, as no addon may show a secure
-- button mid-fight. Macro conditions can't see buffs, items or totems, so
-- every other reminder is clickable outside combat only. Out of combat these
-- alerts always hide and the normal rows and clicks carry on.
local function CombatRule(def)
 if def.noCast then return nil end
 if def.kind=="pet"then return def.missingOnly and "[nocombat][@pet,exists] hide; show"or "[nocombat][@pet,exists,nodead] hide; show"end
 if def.kind=="petDead"then return "[nocombat] hide; [@pet,dead] show; hide"end
 if def.kind=="petHealth"then return "[nocombat][@pet,noexists][@pet,dead] hide; show"end
end
local function CombatMacro(def,name)
 return "/cast "..(def.kind=="petHealth"and "[combat,@pet,exists,nodead]"or "[combat]").." "..name
end
-- What the class's reminders can do: group checks, clicks, the resource
-- they cost, pet clicks in combat, spell clicks (the "out of" note) and
-- poison clicks.
local function ReminderCapabilities()
 local group,clickable,power,petCombat,spells,poisons=false,false,nil,false,false,false
 for _,def in ipairs(Definitions())do
  if def.group and not def.self and(not def.kind or def.kind=="aura")then group=true end
  if def.kind=="poison"then clickable=true;poisons=true end
  if not def.noCast then
   local can=#(def.castIds or def.ids or{})>0
   for _,choice in ipairs(def.choices or{})do if #(choice.ids or{})>0 then can=true end end
   if can then
    clickable=true;spells=true
    if CombatRule(def)then petCombat=true end
    -- The "out of" option names what your reminders cost; a mix says mana.
    local p=def.power or "mana"
    power=(power==nil or power==p)and p or "mana"
   end
  end
 end
 return group,clickable,power or "mana",petCombat,spells,poisons
end
local function Save()if E.Classic and E.Classic.MirrorSave then E.Classic.MirrorSave()end end
local function Opt(key)return EraUIDB and EraUIDB[key]end
local function SetOpt(key,value)EraUIDB=EraUIDB or{};EraUIDB[key]=value;Save()end
local function DefKey(def)return "reminder_"..tostring(class).."_"..def.key end
local function DefOn(def)
 local v=Opt(DefKey(def))
 if v==nil then return not def.off end
 return v==true
end
local function GroupOn()return Opt("reminderGroup")~=false end
local function CombatOn()return Opt("reminderCombat")==true end
local function Clickable()return Opt("reminderClickable")==true end
-- "Click pet reminders in combat": off by default, and only with Clickable on.
local function CombatClick()return Opt("reminderCombatClick")==true end
-- The option can act: it is on, Clickable reminders is on, the module runs and
-- the class has a pet alert. A saved "on" that is greyed out, or on a class
-- without a pet, changes nothing (EraUIDB is shared by every character).
local function CombatClickLive()return CombatClick()and Clickable()and Enabled()and select(4,ReminderCapabilities())==true end
-- "Click to apply poisons" (Needs testing): off by default, and only with
-- Clickable reminders on.
local function PoisonClick()return Opt("reminderPoisonClick")==true end
local function ManaOn()return Opt("reminderMana")~=false end
-- Rage has its own switch, so a warrior turning it off keeps mana notes on alts.
local function RageOn()return Opt("reminderRage")~=false end
local function SizeIndex()
 local v=tonumber(Opt("reminderSize"))or 2
 if v<1 or v>#SIZES then v=2 end
 return v
end

local function Friendly(unit)
 local exists=UnitExists(unit)
 if not T.Public(exists)or not exists then return false end
 local friendly=UnitCanAssist("player",unit)
 return T.Public(friendly)and friendly==true
end
local function Eligible(unit,def,choice)
 if not Friendly(unit)then return false end
 for _,check in ipairs({{UnitIsConnected,true},{UnitIsDeadOrGhost,false}})do
  if not check[1]then return false end
  local ok,value=pcall(check[1],unit)
  if not ok or not T.Public(value)or value~=check[2]then return false end
 end
 if unit~="player"and UnitInRange then
  local ok,near,checked=pcall(UnitInRange,unit)
  if not ok or not T.Public(near)or not T.Public(checked)then return false end
  if checked and not near then return false end
 end
 if def.mana or(choice and choice.mana)then
  local _,c=UnitClass(unit)
  if not T.Public(c)or c=="WARRIOR"or c=="ROGUE"then return false end
 end
 return true
end
-- Group members' auras are kept up to GROUP_EVERY seconds, each dropped when
-- its own UNIT_AURA comes; your own are read once per paint (mine, a table
-- each paint starts empty), however many reminders look at them.
local groupCache={units={},at=0}
local function Cache()
 local now=GetTime()
 if now-groupCache.at>GROUP_EVERY then groupCache.units={};groupCache.at=now end
 return groupCache.units
end
local function AuraSet(unit,cache,mine)
 if unit=="player"then
  if mine and mine.player then return mine.player end
 elseif cache then
  local hit=cache[unit]
  if hit~=nil then return hit end
 end
 local fn=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
 if not fn then return nil end
 local set={}
 for i=1,AURA_MAX do
  local ok,aura=pcall(fn,unit,i,"HELPFUL")
  if not ok then return nil end
  if not aura then break end
  local id=aura.spellId
   if not T.Public(id)then return nil end
   if T.Number(id)then set[id]=true end
 end
 if unit=="player"then
  if mine then mine.player=set end
 elseif cache then cache[unit]=set end
 return set
end
local function AuraByName(unit,match)
 local fn=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
 if not fn then return nil end
 for i=1,AURA_MAX do
  local ok,aura=pcall(fn,unit,i,"HELPFUL")
  if not ok then return nil end
  if not aura then return false end
  local name=aura.name
   if not T.Public(name)then return nil end
   if type(name)=="string"and name:find(match,1,true)then return true end
 end
 return false
end
local function UnitsToCheck(def)
 local list={"player"}
 if def.group and not def.self and GroupOn()then
  local raid=false
  if IsInRaid then local ok,v=pcall(IsInRaid);raid=ok and T.Public(v)and v==true end
  local n
  if raid then n=GetNumGroupMembers and GetNumGroupMembers()or 0
  else n=GetNumSubgroupMembers and GetNumSubgroupMembers()or 0 end
   local count=T.Number(n)and math.min(n,raid and 40 or 4)or 0
   local ownGroup
   if raid and def.subgroup and GetRaidRosterInfo then
    for i=1,count do
     local same=UnitIsUnit and UnitIsUnit("player","raid"..i)
     if T.Public(same)and same then ownGroup=select(3,GetRaidRosterInfo(i));break end
    end
   end
   for i=1,count do
    local unit=(raid and "raid"or "party")..i
    local same=UnitIsUnit and UnitIsUnit("player",unit)
    local subgroup=raid and def.subgroup and GetRaidRosterInfo and select(3,GetRaidRosterInfo(i))
    local allowed=not(raid and def.subgroup)or(T.Number(ownGroup)and T.Number(subgroup)and ownGroup==subgroup)
    if T.Public(same)and not same and allowed then list[#list+1]=unit end
   end
 end
 return list
end
local function ItemCount(ids)
 local n=0
 for _,id in ipairs(ids or{})do n=n+T.Count(id)end
 return n
end
local function HighestKnown(ids)
 local best
 for _,id in ipairs(ids or{})do if T.Known(id)then best=id end end
 return best
end
-- The highest known rank a click may cast. Group versions that need a reagent
-- (reagentIds) still count as the buff, but are only cast, shown or named
-- while you carry their reagent (reagentItems); without it the click would do
-- nothing. Greater Blessings have no reagentItems, so paladins always get the
-- normal blessing.
local function CastKnown(def,ids)
 local best
 for _,id in ipairs(ids or{})do
  if T.Known(id)then
   local reagent=false
   for _,rid in ipairs(def.reagentIds or{})do if rid==id then reagent=true break end end
   local item=def.reagentItems and def.reagentItems[id]
   if not reagent or(item and T.Count(item)>0)then best=id end
  end
 end
 return best
end
-- A reminder never fires for a spell the character cannot use yet.
local function Applicable(def)
 if def.kind=="poison"and not Poisons.Usable()then return false end
 if def.minLevel then
  local level=UnitLevel("player")
  if not T.Number(level)or level<def.minLevel then return false end
 end
 if def.ids and not HighestKnown(def.ids)then return false end
 if def.requires and not HighestKnown(def.requires)then return false end
 return true
end
local function ChoiceKey(def)return "reminderChoice_"..tostring(class).."_"..def.key end
local function ChoiceId(def)return tonumber(Opt(ChoiceKey(def)))or 0 end
local function ChoiceOf(def)
 if not def.choices then return nil end
 local id=ChoiceId(def)
 if id==0 then return nil end
 for _,choice in ipairs(def.choices)do
   for _,cid in ipairs(choice.ids or{})do if cid==id and HighestKnown(choice.ids)then return choice end end
 end
 return nil
end
local function ChoiceList(def)
 local list={}
 for _,choice in ipairs(def.choices or{})do
  if choice.key=="any"or HighestKnown(choice.ids)then list[#list+1]=choice end
 end
 return list
end
local function CycleChoice(def)
 local list=ChoiceList(def)
 if #list==0 then return end
 local current=ChoiceId(def)
 local index=0
 for i,choice in ipairs(list)do
  if choice.key=="any"and current==0 then index=i end
  for _,cid in ipairs(choice.ids or{})do if cid==current then index=i end end
 end
 local choice=list[index%#list+1]
 SetOpt(ChoiceKey(def),choice.key=="any"and 0 or choice.ids[1])
end
-- A choice left on Any, with no cast default of its own (castIds): a click
-- casts the only one you know, or else the one you cast last.
local function LastKey(def)return "reminderLast_"..tostring(class).."_"..def.key end
local function ChoiceWith(def,id)
 if id==nil then return nil end
 for _,choice in ipairs(def.choices or{})do
  for _,cid in ipairs(choice.ids or{})do if cid==id then return choice end end
 end
end
local function AnyChoice(def)
 if not def.choices or def.castIds or ChoiceOf(def)then return nil end
 local only,count=nil,0
 for _,choice in ipairs(def.choices)do
  if choice.ids and CastKnown(def,choice.ids)then only=choice;count=count+1 end
 end
 if count==1 then return only end
 local last=ChoiceWith(def,tonumber(Opt(LastKey(def))))
 if last and CastKnown(def,last.ids)then return last end
end
-- On Any with several known and none cast yet, no one spell is meant: a click
-- casts nothing and the alert shows no one spell's icon.
local function Undecided(def)
 return def.choices and not def.castIds and not ChoiceOf(def)and not AnyChoice(def)
end
-- Notes a choice you cast yourself (a Greater Blessing counts as its blessing,
-- whose single-target version a click then casts); true when that's news.
-- Paladins swap seals all fight long, so the settings backup waits for the
-- fight to end.
local saveAfterCombat=false
local function Remember(spellID)
 if not T.Number(spellID)then return false end
 for _,def in ipairs(Definitions())do
  if def.choices and not def.castIds then
   local choice=ChoiceWith(def,spellID)
   if choice then
    if tonumber(Opt(LastKey(def)))==choice.ids[1]then return false end
    if InCombatLockdown()then
     EraUIDB=EraUIDB or{};EraUIDB[LastKey(def)]=choice.ids[1];saveAfterCombat=true
    else SetOpt(LastKey(def),choice.ids[1])end
    return true
   end
  end
 end
 return false
end
-- Said on hover while a click has nothing to cast yet.
local function PickHint(def)
 local label=def.choiceLabel or "Spell"
 local article=string.lower(label):find("^[aeiou]")and "an "or "a "
 return "Use "..article..string.lower(label).." once and clicking here casts that one from then on. Or pick one in /era: Advanced, then "..label.."."
end
-- Hover help on a choice button that has a whole line of its own.
local function ChoiceHelp(def)
 local label=string.lower(def.choiceLabel or "Spell")
 return "Picks the "..label.." this reminder looks for and a click casts. On Any, a click casts the only "..label.." you know, or else the one you cast last."
end
-- Hover help on PET LOW HEALTH!'s switch and its Below button.
local function PetHealthHelp(def)
 local id=HighestKnown(def.ids)or def.ids[1]
 local spell=T.Spell(id)
 if not T.Public(spell)or type(spell)~="string"or spell==""then spell="your pet heal"end
 return "Shows PET LOW HEALTH! while your pet is alive and below the health set with Below (20 to 60%). With Clickable reminders on, a click casts your highest rank of "..spell
  ..", outside combat. In combat the game hides your pet's health from addons, so the game itself shows or hides the alert, which can't be clicked then. It shows in combat only with Show during combat on. With Click pet reminders in combat on, a faint "..spell
  .." icon you can click stays up all fight instead. A dead or missing pet gets its own reminder instead. Off by default."
end
local function List(words)
 if #words<2 then return words[1]or""end
 return table.concat(words,", ",1,#words-1).." and "..words[#words]
end
-- Hover help on "Click pet reminders in combat", in the class's own words.
local function CombatClickHelp()
 local alerts,spells,heal,demon={},{},nil,false
 for _,def in ipairs(Definitions())do
  if CombatRule(def)then
   local spell
   if def.choices then spell="your demon";demon=demon or def.kind=="pet"
   else spell=T.Spell(HighestKnown(def.ids)or(def.ids or{})[1])end
   if not T.Public(spell)or type(spell)~="string"or spell==""then spell=nil end
   alerts[#alerts+1]=def.text or def.key
   spells[#spells+1]=spell
   if def.kind=="petHealth"then heal=spell end
  end
 end
 return List(alerts).." stay clickable in combat"..(#spells>0 and(": "..List(spells))or"")..". The game shows them by itself, where they were when the fight began, even with Show during combat off. "
  ..(demon and "With a different demon out, SUMMON PET! can't be clicked until the fight ends. "or"")
  .."The game hides your pet's health, so with PET LOW HEALTH! on, a faint "..(heal or "pet heal").." icon stays up all fight while your pet is alive and lights up below the Below limit. "
  .."A click casts even when it's faint. They stay up with the world map open, and a click with too little mana still tries to cast. "
  .."Other reminders are clickable outside combat only."
end
local function AlertText(def)
 local choice=ChoiceOf(def)
 if choice then return string.upper(choice.name).."!"end
 if def.dynamic then
  local id=CastKnown(def,def.ids)
  local name=id and select(1,T.Spell(id))
  if name and type(name)=="string"then return string.upper(name).."!"end
 end
 return def.text or def.name or"?"
end
local UNKNOWN_ICON="Interface\\Icons\\INV_Misc_QuestionMark"
local function Icon(def)
 -- POISON!: the poison a click would put on, once its state was read.
 if def.kind=="poison"then return Poisons.Icon()or def.icon end
 if Undecided(def)then return UNKNOWN_ICON end
 local choice=ChoiceOf(def)or AnyChoice(def)
 local id=CastKnown(def,choice and choice.ids or def.ids)
 if id then local _,icon=T.Spell(id);if icon then return icon end end
 return def.icon or UNKNOWN_ICON
end
local function DefColor(def)
 if def.color then return def.color[1],def.color[2],def.color[3]end
 return T.Colour()
end
-- Each alert can be parked on its own spot; unplaced ones keep stacking.
local function SpotXKey(def)return "reminderPX_"..tostring(class).."_"..def.key end
local function SpotYKey(def)return "reminderPY_"..tostring(class).."_"..def.key end
local function Spot(def)
 local x=tonumber(Opt(SpotXKey(def)))
 local y=tonumber(Opt(SpotYKey(def)))
 if x==nil or y==nil then return nil end
 return x,y
end
-- A saved spot, kept within reach as the row is placed.
local function PlacedSpot(def)
 local x,y=Spot(def)
 if x==nil then return nil end
 return math.max(-1900,math.min(1900,x)),math.max(-1600,math.min(950,y))
end
local function SetSpot(def,x,y)
 SetOpt(SpotXKey(def),x);SetOpt(SpotYKey(def),y)
end
local function ClearSpots()
 for _,def in ipairs(Definitions())do
  if EraUIDB then EraUIDB[SpotXKey(def)]=nil;EraUIDB[SpotYKey(def)]=nil end
 end
 Save()
end

-- A pet seen dead stays dead until seen alive: the game drops a dead hunter
-- pet as you start casting Revive Pet, which would read as no pet at all and
-- flip PET DEAD! to SUMMON PET! (Squirt, 9 Dec 2026).
local petWasDead=false
local function PetState()
 local dead=UnitIsDeadOrGhost("pet")
 if not T.Public(dead)then return nil end
 if dead then petWasDead=true;return "dead"end
 local exists=UnitExists("pet")
 if not T.Public(exists)then return nil end
 if exists then petWasDead=false;return "alive"end
 return petWasDead and "dead"or "missing"
end
-- PET LOW HEALTH!: a living pet below the limit picked in /era Advanced (20 to
-- 60%, default 35). Out of combat its health is public and compared. In combat
-- Forever hides it (UnitHealth is secret), so the alert is drawn and the game
-- sets how much of it shows: UnitHealthPercent through FadeCurve is 1 below the
-- limit and 0 from it up, handed straight to SetAlpha, which takes hidden
-- values. EraUI never reads, compares or adds up the hidden health.
local LIMIT_LOW,LIMIT_HIGH,LIMIT_STEP,LIMIT_DEFAULT=20,60,5,35
local function LimitKey(def)return "reminderLimit_"..tostring(class).."_"..def.key end
local function Limit(def)
 local v=tonumber(Opt(LimitKey(def)))
 if not v or v<LIMIT_LOW or v>LIMIT_HIGH then return LIMIT_DEFAULT end
 return v
end
local function CycleLimit(def)
 local v=(math.floor(Limit(def)/LIMIT_STEP)+1)*LIMIT_STEP
 SetOpt(LimitKey(def),v>LIMIT_HIGH and LIMIT_LOW or v)
end
-- One curve per floor: 0 for the alert, FAINT for the icon of the clickable
-- in-combat alert, which never goes fully away.
local shapes={}
local function FadeCurve(limit,floor)
 floor=floor or 0
 if not(C_CurveUtil and C_CurveUtil.CreateCurve and UnitHealthPercent)then return nil end
 local s=shapes[floor]
 if s and s.limit==limit then return s.curve end
 local ok=pcall(function()
  s=s or{curve=C_CurveUtil.CreateCurve()}
  s.limit=nil;shapes[floor]=s
  local curve=s.curve
  if Enum and Enum.LuaCurveType then curve:SetType(Enum.LuaCurveType.Linear)end
  curve:ClearPoints()
  -- A sheer drop just under the limit, so the alert is fully in or out.
  curve:AddPoint(0,1);curve:AddPoint(limit/100-.001,1);curve:AddPoint(limit/100,floor);curve:AddPoint(1,floor)
 end)
 if not ok then return nil end
 s.limit=limit
 return s.curve
end
local function Fade(row,def)
 local shape=FadeCurve(Limit(def))
 -- The hidden result goes straight into SetAlpha; it is never kept or tested.
 local ok=shape and pcall(function()row:SetAlpha(UnitHealthPercent("pet",true,shape))end)
 if not ok then row:SetAlpha(0)end
end
local function PetHealthState(def)
 local state=PetState()
 if not state then return nil end
 -- Dead or missing: PET DEAD! or SUMMON PET! says so instead.
 if state=="dead"then return false,"Pet is dead"end
 if state=="missing"then return false,"No pet summoned"end
 local limit=Limit(def)
 local ok,health,most=pcall(function()return UnitHealth("pet"),UnitHealthMax("pet")end)
 if ok and T.Number(health)and T.Number(most)then
  if most<=0 then return nil end
  return health*100<most*limit,"Pet at "..math.max(1,math.floor(health*100/most)).."% health"
 end
 -- Hidden: shown for the game to fade (fourth value), or not at all.
 if FadeCurve(limit)then return true,"Pet below "..limit.."% health",nil,true end
 return nil
end
local function DefState(def,cache,mine)
 local kind=def.kind or "aura"
 if kind=="petDead"then
  local state=PetState()
  if not state then return nil end
  return state=="dead",state=="dead"and "Revive your pet"or "Pet is not dead"
 end
 if kind=="petHealth"then return PetHealthState(def)end
 if kind=="pet"then
   local state=PetState()
   if not state then return nil end
   if state=="missing"then return true,"No pet summoned"end
   if state=="dead"then return not def.missingOnly,"Pet is dead"end
   local choice=ChoiceOf(def)
   if choice and choice.family then
    if not UnitCreatureFamily or not(C_CreatureInfo and C_CreatureInfo.GetCreatureFamilyInfo)then return nil end
    local ok,family=pcall(UnitCreatureFamily,"pet")
    local good,info=pcall(C_CreatureInfo.GetCreatureFamilyInfo,choice.family)
    if not ok or not good or not T.Public(family)or type(family)~="string"or not info or not T.Public(info.name)then return nil end
    return family~=info.name,family==info.name and "Selected demon is out"or "Different demon summoned"
   end
   return false,"Pet is alive"
 end
 if kind=="item"then
  local n=ItemCount(def.items)
  return n==0,n>0 and("In bags: "..n)or "None in bags"
 end
 -- The pick-by-pick bag notes only while a click can put a poison on.
 if kind=="poison"then return Poisons.State(Clickable()and PoisonClick())end
 if kind=="imbue"then
   local state=T.WeaponCoating(def.weapon=="off"and 17 or 16)
   if not state then return nil,"Coating data unavailable"end
   if not state.weapon then return false,"No weapon equipped"end
   local hand=(def.weapon=="off")and "Off hand"or "Main hand"
   if not state.has then return true,hand.." empty"end
   local choice=ChoiceOf(def)
   if not state.kind then return nil,"Coating type unconfirmed"end
   if choice then return state.kind~=choice.key,state.kind==choice.key and "Selected imbue applied"or "Different coating applied"end
   local imbue=state.kind=="rockbiter"or state.kind=="flametongue"or state.kind=="frostbrand"or state.kind=="windfury"
   return not imbue,imbue and "Weapon imbue applied"or "Different coating applied"
 end
 if kind=="shards"then
  local n=T.Count(6265)
  local low=tonumber(Opt("reminderShards"))or 5
  return n<low,n.." of "..low
 end
 if kind=="totems"then
  if not GetTotemInfo then return nil end
   local unknown=false
   for i=1,4 do
    local ok,has,name,_,_,_,_,spell=pcall(GetTotemInfo,i)
    if not ok or not T.Public(has)then unknown=true
    elseif has then
     if not def.ids then return false,"At least one totem active"end
     if not T.Public(spell)or not T.Public(name)then unknown=true
     else
      for _,id in ipairs(def.ids)do
       local expected=T.Spell(id)
       if spell==id or(expected and name==expected)then return false,"Windfury Totem active"end
      end
     end
    end
   end
   if unknown then return nil end
   return true,def.ids and "Windfury Totem missing"or "No totems active"
 end
 if def.items then
  local n=ItemCount(def.items)
  if n==0 then return false,"No stone in bags"end
 end
 local choice=ChoiceOf(def)
 local ids,auras=def.ids,def.auras
 if choice then ids=choice.ids;auras=nil end
 local names={}
 local total,checked,unknown=0,0,false
 local selfMissing=false -- you lack it: a click then buffs you first
 for _,unit in ipairs(UnitsToCheck(def))do
   if Eligible(unit,def,choice)then
    local set=AuraSet(unit,cache,mine)
    if set then
     checked=checked+1
    local has=false
    for _,id in ipairs(ids or{})do if set[id]then has=true break end end
    if not has then
     for _,id in ipairs(auras or{})do if set[id]then has=true break end end
    end
     if not has and def.nameMatch and not choice then
      local found=AuraByName(unit,def.nameMatch)
      if found==nil then unknown=true;has=nil else has=found end
     end
     if has and def.anyTarget then return false,unit=="player"and "Soulstone active on you"or "Soulstone active on a group member"end
     if has==false then
      total=total+1
      if unit=="player"then selfMissing=true end
      if #names<3 then
       if unit=="player"then
        names[#names+1]="you"
       else
        local un=UnitName(unit)
        names[#names+1]=(T.Public(un)and type(un)=="string"and un)or unit
       end
      end
     end
    else unknown=true end
   end
 end
 if def.anyTarget then
  if unknown or checked==0 then return nil end
  return true,"No checked member has Soulstone"
 end
 if total==0 then if unknown or checked==0 then return nil end;return false,"Active"end
 if total>#names then names[#names+1]="+"..(total-#names).." more"end
 if #names==1 and names[1]=="you"then return true,"Not active",true end
 return true,"Missing on "..table.concat(names,", "),selfMissing
end

-- Only spell-backed reminders have a click action. "Any" casts the definition's
-- own default (castIds), or else the only choice you know or the one you cast
-- last; with several known and none cast yet, a click has nothing to cast.
-- It is always the single-target spell, never a reagent group version.
local function ClickSpell(def)
 if def.noCast or Undecided(def)then return nil end
 local choice=ChoiceOf(def)or AnyChoice(def)
 return CastKnown(def,choice and choice.ids or def.castIds or def.ids)
end
-- Whether you lack the mana (or rage: def.power) to cast the reminder's spell
-- right now. The usable check is open in and out of combat; a hidden answer
-- counts as enough. A combat alert asks about the spell it was armed with.
local function NoPower(def,spell)
 local id=spell or ClickSpell(def)
 if not id or not(C_Spell and C_Spell.IsSpellUsable)then return false end
 local ok,_,noPower=pcall(C_Spell.IsSpellUsable,id)
 return ok and T.Public(noPower)and noPower==true
end
-- The note's word, colour and icon tint for each resource.
local POWER={mana={"mana","8fa8ff",.5,.5,1},rage={"rage","ff7a6e",1,.5,.5}}
local function Power(def)return POWER[def.power or "mana"]or POWER.mana end
-- A row's spell click only; Disarm also puts POISON!'s click away.
local function DisarmSpell(row)
 if InCombatLockdown()or not row.action then return end
 row.action:SetAttribute("type1",nil)
 row.action:SetAttribute("macrotext1",nil)
 row.action:Hide()
end
local function Disarm(row)
 Poisons.DisarmRow(row)
 DisarmSpell(row)
end
local function DisarmAll()
 for _,row in ipairs(rows or{})do Disarm(row)end
end
local function SyncClick(row,def,missing,selfMissing)
 if InCombatLockdown()then return end
 local id=Clickable()and not preview and missing and ClickSpell(def)
 local name=id and T.Spell(id)
 if not T.Public(name)or type(name)~="string"or name==""then DisarmSpell(row);return end
 local x,y=row.iconFrame:GetCenter()
 if not T.Number(x)or not T.Number(y)then DisarmSpell(row);return end
 local action=row.action
 if not action then
  -- Independent parent AND screen-space anchors: alert rows remain free to
  -- show, hide, move and recycle while in combat, without protected descendants.
  action=CreateFrame("Button",nil,UIParent,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
  row.action=action
  action:Hide();action:SetFrameStrata("HIGH")
  action:RegisterForClicks("LeftButtonUp","LeftButtonDown")
  action:SetAttribute("_onstate-combat",[[
   if newstate == 1 or newstate == "1" then
    self:SetAttribute("type1", nil)
    self:SetAttribute("macrotext1", nil)
    self:Hide()
   end
  ]])
  RegisterStateDriver(action,"combat","[combat] 1; 0")
  local glow=action:CreateTexture(nil,"HIGHLIGHT")
  glow:SetAllPoints();glow:SetColorTexture(1,1,1,.12)
 end
 local ratio=row.iconFrame:GetEffectiveScale()/UIParent:GetEffectiveScale()
 action:SetSize(row.iconFrame:GetWidth()*ratio,row.iconFrame:GetHeight()*ratio)
 action:ClearAllPoints();action:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x*ratio,y*ratio)
 action:SetFrameLevel(row.iconFrame:GetFrameLevel()+5)
 -- Missing on you: always you, whoever is targeted. Only for others does a
 -- group buff go to a friendly target first.
 local group=def.group and not def.subgroup
 local condition=(def.self or selfMissing)and "[nocombat,@player]"
  or(group and "[nocombat,@target,help,nodead][nocombat,@player]"or "[nocombat]")
 action:SetAttribute("macrotext1","/cast "..condition.." "..name)
 action:SetAttribute("type1","macro")
 action:Show()
end

-- Pet alerts clickable in combat. Each pet reminder gets a secure alert of its
-- own, built, placed and armed only out of combat, where its row is or would
-- be; then the game shows and hides it by CombatRule. In combat EraUI only
-- changes its words, tint and fade, all on a plain frame under the button,
-- never the secure button itself.
local combatAlerts={}
local FAINT=.35 -- PET LOW HEALTH!'s icon while the pet is at or above the limit
local function CombatAlert(def)
 local a=combatAlerts[def.key]
 if a or InCombatLockdown()then return a end
 -- Parented and anchored to UIParent only, so no alert row or panel turns protected.
 a=CreateFrame("Button",nil,UIParent,"SecureActionButtonTemplate")
 a:Hide();a:SetFrameStrata("HIGH");a:SetFrameLevel(30)
 a:RegisterForClicks("LeftButtonUp","LeftButtonDown")
 a.combatKey,a.rule=def.key,"hide"
 local glow=a:CreateTexture(nil,"HIGHLIGHT");glow:SetAllPoints();glow:SetColorTexture(1,1,1,.12)
 -- The button is just the icon square, so only the icon takes clicks. The
 -- words draw above and below it on the plain face, which takes no mouse.
 local face=CreateFrame("Frame",nil,a,"BackdropTemplate")
 face:SetAllPoints();face:SetFrameLevel(29)
 face:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
 face:SetBackdropColor(0,0,0,.55)
 a.face=face
 a.icon=face:CreateTexture(nil,"ARTWORK")
 a.icon:SetPoint("TOPLEFT",2,-2);a.icon:SetPoint("BOTTOMRIGHT",-2,2);a.icon:SetTexCoord(.07,.93,.07,.93)
 a.text=face:CreateFontString(nil,"OVERLAY");a.text:SetJustifyH("CENTER")
 a.text:SetShadowColor(0,0,0,1);a.text:SetShadowOffset(1.5,-1.5)
 a.sub=face:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 a.sub:SetJustifyH("CENTER");a.sub:SetTextColor(.85,.87,.9)
 combatAlerts[def.key]=a
 return a
end
local function CombatDetail(def)
 if def.kind=="petDead"then return "Revive your pet"end
 if def.kind=="petHealth"then return "Pet below "..Limit(def).."% health"end
 return PetState()=="dead"and "Pet is dead"or "No pet summoned"
end
-- Out of combat: the alert's look and click. spot says where its row is (row)
-- or would stack (slot); without one the alert stays where it was put.
local function ArmAlert(a,def,id,name,spot,size)
 local icon=spot and spot.row and spot.row.iconFrame
 local ratio=(icon or panel):GetEffectiveScale()/UIParent:GetEffectiveScale()
 if not T.Number(ratio)or ratio<=0 then ratio=1 end
 local r,g,b=DefColor(def)
 a.text:SetFont(select(1,GameFontHighlight:GetFont()),size.text*ratio,"")
 a.text:SetText(AlertText(def));a.text:SetTextColor(r,g,b)
 local width=math.max(190,math.min(460,(tonumber(a.text:GetStringWidth())or 260)/ratio+36))
 if spot then
  local x,y
  if icon then
   x,y=icon:GetCenter()
   if T.Number(x)and T.Number(y)then x,y=x*ratio,y*ratio end
  else
   -- The stack hangs from a fixed point, so this holds while the panel is hidden.
   local cx,cy=UIParent:GetCenter()
   if T.Number(cx)and T.Number(cy)then
    local sx,sy=PlacedSpot(def)
    local drop=size.text+4+size.icon/2
    local dx,dy=0,DEFAULT_Y-((spot.slot or 1)-1)*size.row-drop
    if sx then dx,dy=sx-(tonumber(panel:GetWidth())or 460)/2+width/2,DEFAULT_Y+sy-drop end
    x,y=cx+dx*ratio,cy+dy*ratio
   end
  end
  if T.Number(x)and T.Number(y)then
   a:SetSize(size.icon*ratio,size.icon*ratio)
   a:ClearAllPoints();a:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x,y)
   a.slot=not PlacedSpot(def)and spot.slot or nil
   a.placed=true
  end
 end
 if not a.placed then return false end
 a.text:ClearAllPoints();a.text:SetPoint("TOP",a,"TOP",0,(size.text+4)*ratio)
 a.face:SetBackdropBorderColor(r*.65,g*.65,b*.65,1)
 a.icon:SetTexture(Icon(def));a.icon:SetVertexColor(1,1,1)
 a.sub:SetFont(select(1,GameFontHighlightSmall:GetFont()),size.sub*ratio,"")
 a.sub:ClearAllPoints();a.sub:SetPoint("TOP",a,"BOTTOM",0,-4*ratio)
 a.sub:SetWidth((width-8)*ratio);a.sub:SetWordWrap(true)
 a.sub:SetText(CombatDetail(def))
 -- PET LOW HEALTH! starts faint: in combat only the game knows when to light it.
 local health=def.kind=="petHealth"
 a.face:SetAlpha(health and FAINT or 1);a.text:SetAlpha(health and 0 or 1);a.sub:SetAlpha(health and 0 or 1)
 local macro=CombatMacro(def,name)
 if a.macro~=macro then a:SetAttribute("type1","macro");a:SetAttribute("macrotext1",macro);a.macro=macro end
 local rule=CombatRule(def)
 if a.rule~=rule then RegisterStateDriver(a,"visibility",rule);a.rule=rule end
 a.spell,a.armed=id,true
 return true
end
local function DisarmAlert(a)
 if InCombatLockdown()then return end
 if a.rule~="hide"then RegisterStateDriver(a,"visibility","hide");a.rule="hide"end
 if a.macro then a:SetAttribute("type1",nil);a:SetAttribute("macrotext1",nil);a.macro=nil end
 a.armed=false
end
-- Out of combat only: arms each pet alert that the option, Clickable
-- reminders, its own switch and a known spell allow; puts the rest away.
local function SyncCombatAlerts(spots,size)
 if InCombatLockdown()then return end
 for _,def in ipairs(Definitions())do
  if CombatRule(def)then
   local id=CombatClick()and Clickable()and Enabled()and not preview and DefOn(def)and Applicable(def)and ClickSpell(def)
   local name=id and T.Spell(id)
   if not T.Public(name)or type(name)~="string"or name==""then name=nil end
   local a=combatAlerts[def.key]
   if name and not a and spots then a=CombatAlert(def)end
   if a and not(name and ArmAlert(a,def,id,name,spots and spots[def],size))then DisarmAlert(a)end
  end
 end
end
-- In combat an armed alert stands in for its row, except SUMMON PET! while a
-- demon of another family is out: the game hides the alert then, so the row
-- still says so.
local function Covered(def)
 local a=combatAlerts[def.key]
 return a and a.armed and not(def.kind=="pet"and PetState()=="alive")
end
-- PET LOW HEALTH! in combat: the game's hidden answers go straight into
-- SetAlpha on the plain face and its words, never read. At or above the limit
-- the icon stays faint, never gone, and the words go; below it both light up.
local function FadeAlert(a,def)
 local limit=Limit(def)
 local faint,words=FadeCurve(limit,FAINT),FadeCurve(limit)
 local ok=faint and words and pcall(function()
  a.face:SetAlpha(UnitHealthPercent("pet",true,faint))
  a.text:SetAlpha(UnitHealthPercent("pet",true,words));a.sub:SetAlpha(UnitHealthPercent("pet",true,words))
 end)
 if not ok then a.face:SetAlpha(FAINT);a.text:SetAlpha(0);a.sub:SetAlpha(0)end
end
-- In combat: words, mana note, tint and fade only. Nothing here touches the
-- secure button itself: no show, hide, move, mouse or attribute.
local function PaintCombatAlerts()
 for _,def in ipairs(Definitions())do
  local a=combatAlerts[def.key]
  if a and a.armed then
   local detail=CombatDetail(def)
   local powerOn
   if def.power=="rage"then powerOn=RageOn()else powerOn=ManaOn()end
   if powerOn and NoPower(def,a.spell)then
    local p=Power(def)
    a.sub:SetText(detail.."\n|cff"..p[2].."Not enough "..p[1].."|r");a.icon:SetVertexColor(p[3],p[4],p[5])
   else a.sub:SetText(detail);a.icon:SetVertexColor(1,1,1)end
   if def.kind=="petHealth"then FadeAlert(a,def)end
  end
 end
end

-- Alerts remain display-only, independently draggable. The optional secure
-- icon overlay exists only out of combat; text is always the drag handle.
local function Row(index)
 if not panel then return nil end
 local row=rows[index]
 if not row then
   -- Build presentation out of combat.
  if InCombatLockdown()then return nil end
  row=CreateFrame("Button",nil,panel)
  row:SetSize(380,134)
  row:SetMovable(true)
  row:SetClampedToScreen(true)
  row:RegisterForDrag("LeftButton")
  row.text=row:CreateFontString(nil,"OVERLAY")
  row.text:SetPoint("TOP",0,0);row.text:SetJustifyH("CENTER")
  row.text:SetShadowColor(0,0,0,1);row.text:SetShadowOffset(1.5,-1.5)
  row.iconFrame=CreateFrame("Frame",nil,row,"BackdropTemplate")
  row.iconFrame:SetSize(52,52)
  row.iconFrame:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
  row.iconFrame:SetBackdropColor(0,0,0,.55)
  row.icon=row.iconFrame:CreateTexture(nil,"ARTWORK")
  row.icon:SetPoint("TOPLEFT",2,-2);row.icon:SetPoint("BOTTOMRIGHT",-2,2);row.icon:SetTexCoord(.07,.93,.07,.93)
  row.sub=row:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  row.sub:SetJustifyH("CENTER");row.sub:SetTextColor(.85,.87,.9)
  row:SetScript("OnDragStart",function(self)
   if InCombatLockdown()then return end
   DisarmAll()
   dragging=true
   self:StartMoving()
  end)
  row:HookScript("OnHide",function(self)Disarm(self)end)
  row:SetScript("OnEnter",function(self)
   if not self.hint then return end
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
   GameTooltip:SetText(self.hint,1,1,1,1,true)
   GameTooltip:Show()
  end)
  row:SetScript("OnLeave",function()GameTooltip:Hide()end)
  row:SetScript("OnDragStop",function(self)
   if InCombatLockdown()then dragging=false;return end
   self:StopMovingOrSizing()
   if panel and self.def then
    local left,top=self:GetLeft(),self:GetTop()
    local pl,pt=panel:GetLeft(),panel:GetTop()
    if left and top and pl and pt then
     local x,y=left-pl,top-pt
     self:ClearAllPoints();self:SetPoint("TOPLEFT",panel,"TOPLEFT",x,y)
     SetSpot(self.def,x,y)
    end
   end
   dragging=false
   M:Refresh()
  end)
  rows[index]=row
 end
 return row
end

-- Hidden for a flight path (T.Flying): until you land and a moment after.
local flightHidden=false

local function Paint()
 if not panel or dragging then return end
 local mapOpen=WorldMapFrame and WorldMapFrame:IsShown()
 local flying=T.Flying() -- read every paint, so landing is noticed with the map open
 flightHidden=flying
 local combat=InCombatLockdown()
 local size=SIZES[SizeIndex()]
 -- The pet alerts the game shows in combat ignore Show during combat.
 if combat then PaintCombatAlerts()end
 if not Enabled()or mapOpen or flying or(combat and not CombatOn())then
  for _,row in ipairs(rows)do row:Hide();Disarm(row)end
  panel:Hide()
  if not combat then SyncCombatAlerts(nil,size)end
  return
 end
 local cache=Cache()
 local mine={}
 local n=0
 local stacked=0
 -- In combat, stack slots the game shows a pet alert in are left free. Out
 -- of combat, where each pet alert goes: its row, or where that would stack.
 -- Pet reminders never show together, so they don't count for each other.
 local taken,spots,plain={},not combat and CombatClick()and{},0
 if combat then for _,a in pairs(combatAlerts)do if a.armed and a.slot and a:IsShown()then taken[a.slot]=true end end end
 for _,def in ipairs(Definitions())do
   local show=false
   local detail
   local actionable=false
   local selfMissing=false
   local faded=false -- the game decides how much of it shows (Fade)
  if Applicable(def)then
   local on=DefOn(def)
   if on then
    local missing,info,lacking,fade=DefState(def,cache,mine)
     if missing==true then show=true;detail=info;faded=fade==true;actionable=not faded;selfMissing=lacking==true
    elseif preview then show=true;detail=(info or "Check unavailable").."  (preview)"end
   elseif preview then
    show=true;detail="Switched off"
   end
  end
  -- Its clickable combat alert is up instead: never both.
  if show and combat and Covered(def)then show=false end
  if show then
   n=n+1
   local row=Row(n)
   if row then
    local r,g,b=DefColor(def)
    row.def=def
    row.text:SetFont(select(1,GameFontHighlight:GetFont()),size.text,"")
    row.text:SetText(AlertText(def))
    row.text:SetTextColor(r,g,b)
    row.text:SetPoint("TOP",0,0)
    row.iconFrame:SetSize(size.icon,size.icon)
    row.iconFrame:SetPoint("TOP",0,-(size.text+4))
    row.iconFrame:SetBackdropBorderColor(r*.65,g*.65,b*.65,1)
    row.icon:SetTexture(Icon(def))
    row.sub:SetFont(select(1,GameFontHighlightSmall:GetFont()),size.sub,"")
    row.sub:SetPoint("TOP",0,-(size.text+size.icon+8))
    -- Out of mana (or rage): said under the icon, which takes that tint, and
    -- the icon can't be clicked until you can cast it.
    local powerOn
    if def.power=="rage"then powerOn=RageOn()else powerOn=ManaOn()end
    local short=actionable and powerOn and NoPower(def)
    if short then
     local p=Power(def)
     row.sub:SetText((detail and detail~="" and(detail.."\n")or"").."|cff"..p[2].."Not enough "..p[1].."|r")
     row.icon:SetVertexColor(p[3],p[4],p[5])
     actionable=false
    else
     row.sub:SetText(detail or"")
     row.icon:SetVertexColor(1,1,1)
    end
    local width=row.text:GetStringWidth()
     row:SetWidth(math.max(190,math.min(460,(tonumber(width)or 260)+36)))
     row.sub:SetWidth(row:GetWidth()-8)
     row.sub:SetWordWrap(true)
    row:SetHeight(size.row-6)
    -- A faded alert takes no mouse, so while unseen it never blocks a click.
    row:EnableMouse(not faded)
    if faded then Fade(row,def)else row:SetAlpha(1)end
    local spotX,spotY=PlacedSpot(def)
    row:ClearAllPoints()
    if spotX then
     row:SetPoint("TOPLEFT",panel,"TOPLEFT",spotX,spotY)
    else
     stacked=stacked+1
     while taken[stacked]do stacked=stacked+1 end
     if not CombatRule(def)then plain=plain+1 end
     row:SetPoint("TOP",0,-(stacked-1)*size.row)
    end
     row:Show()
     SyncClick(row,def,actionable,selfMissing)
     if def.kind=="poison"then
      -- Left-click for the main hand, right-click for the off hand: out of
      -- combat, with Clickable reminders and Click to apply poisons on.
      local tip=Poisons.Sync(row,actionable and Clickable()and PoisonClick()and not preview,Poisons.need)
      row.hint=tip and table.concat(tip,"\n")or nil
     else
      Poisons.DisarmRow(row)
      -- On Any with several known and none cast yet, hovering says what to do.
      local waiting=actionable and Clickable()and not preview and not def.noCast and Undecided(def)
      row.hint=waiting and PickHint(def)or nil
     end
   end
  end
  if spots and CombatRule(def)then spots[def]={row=show and rows[n]or nil,slot=show and stacked or plain+1}end
 end
 for i=n+1,#rows do rows[i]:Hide();Disarm(rows[i])end
 if n==0 then panel:Hide()else panel:SetHeight(math.max(stacked,1)*SIZES[SizeIndex()].row);panel:Show()end
 if not combat then SyncCombatAlerts(spots or nil,size)end
end

local function Build()
 if panel then return end
 rows={}
 panel=CreateFrame("Frame","EraUIClassReminderAlerts",UIParent)
 panel:SetSize(460,134)
 panel:SetPoint("TOP",UIParent,"CENTER",0,DEFAULT_Y)
 panel:SetFrameStrata("HIGH")
 panel:HookScript("OnHide",DisarmAll)
end

-- A switch in the box under Class Reminders & Buffs: the rows' square tick
-- box and its name (Modules/ClassTools.lua T.TickToggle).
local function ToggleRow(parent,label,get,set,width)
 local b=T.TickToggle(CreateFrame("CheckButton",nil,parent),label,width)
 local function paint()
  b.SetTick(get())
  -- An option that needs another one on is greyed out until it is.
  if b.needs then
   local ready=not not b.needs()
   b.dependencyDisabled=not ready;b:SetAlpha(ready and 1 or .4)
   if b.dependencyHelp then b.dependencyHelp:SetShown(not ready)end
  end
 end
 b:SetScript("OnClick",function()
  if InCombatLockdown()or b.dependencyDisabled then return end
  set(not get());paint();M:Refresh()
 end)
 paint()
 b.draw=paint
 return b
end
local function ActionButton(parent,label,width)
 local b=T.Button(parent,label or"",width or T.BOX_COLUMN,24)
 b.label:ClearAllPoints();b.label:SetPoint("CENTER")
 b.label:SetFont(select(1,GameFontHighlight:GetFont()),11,"")
 local r,g,bl=T.Colour()
 b:SetBackdropColor(r*.1,g*.1,bl*.1,1)
 b:SetScript("OnEnter",function(self)self:SetBackdropColor(r*.24,g*.24,bl*.24,1)end)
 b:SetScript("OnLeave",function(self)self:SetBackdropColor(r*.1,g*.1,bl*.1,1)end)
 return b
end
-- A hover tooltip: title, help (read when shown) and default. While greyed
-- out it first says which option to turn on.
local function Explain(frame,title,help,default)
 local function show(owner)
  if not GameTooltip then return end
  GameTooltip:SetOwner(owner,"ANCHOR_RIGHT")
  GameTooltip:SetText(title,T.Colour())
  if frame.dependencyDisabled and frame.dependencyHint then GameTooltip:AddLine(frame.dependencyHint,1,.82,.3,true)end
  GameTooltip:AddLine(help(),1,1,1,true)
  GameTooltip:AddLine(default(),.7,.7,.7,true)
  GameTooltip:Show()
 end
 local function hide()if GameTooltip then GameTooltip:Hide()end end
 frame:HookScript("OnEnter",show)
 frame:HookScript("OnLeave",hide)
 if frame.dependencyHelp then
  frame.dependencyHelp:SetScript("OnEnter",function()show(frame)end)
  frame.dependencyHelp:SetScript("OnLeave",hide)
 end
end
-- Greys a switch out until needs() is on. Disabled buttons don't reliably
-- get mouse motion, so a motion-only cover keeps its hover help.
local function Needs(switch,needs,hint)
 switch.needs,switch.dependencyHint=needs,hint
 local cover=CreateFrame("Frame",nil,switch)
 cover:SetAllPoints();cover:EnableMouse(true)
 cover:SetFrameLevel((switch:GetFrameLevel()or 0)+1)
 cover:Hide();switch.dependencyHelp=cover
 switch.draw()
end
-- A wide reminder's switch takes a whole column. A button of its own sits at
-- that column's right end, and the label has the room between.
local function Inline(switch,b)
 b:SetPoint("RIGHT",switch,"RIGHT",0,0)
 switch.label:SetWidth(switch:GetWidth()-24-b:GetWidth()-8)
 local paint=switch.draw
 switch.draw=function()paint();b.draw()end
end
-- PET LOW HEALTH!'s Below button cycles the limit in steps of 5.
local function LimitButton(switch,def)
 local b=ActionButton(switch,"",88)
 Inline(switch,b)
 b.draw=function()b.label:SetText("Below "..Limit(def).."%  >")end
 b:SetScript("OnClick",function()
  if InCombatLockdown()then return end
  CycleLimit(def);b.draw();M:Refresh()
 end)
 b.draw()
 return b
end
local function AnyName(def)
 for _,choice in ipairs(def.choices)do if choice.key=="any"then return choice.name end end
 return "Any"
end
-- The choice cycle button. Its switch's name, just before it, already says
-- what it picks, so it shows just the choice ("Any blessing  >", "Blessing
-- of Wisdom  >"): half a column beside a half-column switch, or 176 at the
-- end of a wide reminder's line, room for "Shadow Resistance Aura  >".
local ADV_UNIT=160 -- an Advanced switch or choice button: half a column
local function ChoiceButton(parent,def,switch)
 local b=ActionButton(switch or parent,"",switch and 176 or ADV_UNIT)
 if switch then Inline(switch,b)end
 b.draw=function()
  local choice=ChoiceOf(def)
  b.label:SetText((choice and choice.name or AnyName(def)).."  >")
 end
 b:SetScript("OnClick",function()
  if InCombatLockdown()then return end
  CycleChoice(def);b.draw();M:Refresh()
 end)
 b.draw()
 return b
end

-- A hand's poison button ("Main hand: Instant Poison  >") cycles through the
-- poisons your level allows.
local function PoisonButton(parent,hand)
 local b=ActionButton(parent,"",T.BOX_COLUMN)
 b.draw=function()b.label:SetText(Poisons.Label(hand))end
 b:SetScript("OnClick",function()
  if InCombatLockdown()then return end
  Poisons.Cycle(hand);b.draw();M:Refresh()
 end)
 Explain(b,hand=="off"and "Off hand poison"or "Main hand poison",function()return Poisons.ChoiceHelp(hand)end,function()return Poisons.DefaultText(hand)end)
 b.draw()
 return b
end

local function BuildOptions(parent,anchor)
 if dropdown then return dropdown end
 local items={}
 dropdown=CreateFrame("Frame",nil,parent,"BackdropTemplate")
 T.BindInlinePanel(dropdown,anchor)
 -- The page's whole width, under Class Reminders & Buffs (a whole line).
 dropdown:SetSize(T.BOX_WIDTH,190)
 dropdown:SetPoint("TOPLEFT",anchor,"BOTTOMLEFT",0,-6)
 dropdown:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
 dropdown:SetBackdropColor(.026,.029,.037,.99)
 local r,g,b=T.Colour()
 dropdown:SetBackdropBorderColor(.19,.20,.24,1)
 local groupSupported,clickSupported,power,petCombatSupported,spellSupported,poisonSupported=ReminderCapabilities()
 local group=ToggleRow(dropdown,"Check my party and raid",GroupOn,function(v)SetOpt("reminderGroup",v)end)
  local combat=ToggleRow(dropdown,"Show during combat",CombatOn,function(v)SetOpt("reminderCombat",v)end)
  local clickable=ToggleRow(dropdown,"Clickable reminders (outside combat)",Clickable,function(v)SetOpt("reminderClickable",v);M:UpdateOptionsState()end)
  -- Hunters and warlocks: their pet reminders, clickable in combat too.
  local combatClick=ToggleRow(dropdown,"Click pet reminders in combat",CombatClick,function(v)SetOpt("reminderCombatClick",v)end)
  Needs(combatClick,Clickable,"Turn on Clickable reminders to use this.")
  Explain(combatClick,"Click pet reminders in combat",CombatClickHelp,function()return "Default: Off."end)
  -- Rogues: POISON! clickable to apply, and each hand's poison.
  local poisonClick,mainPoison,offPoison
  if poisonSupported then
   poisonClick=ToggleRow(dropdown,"Click to apply poisons",PoisonClick,function(v)SetOpt("reminderPoisonClick",v)end)
   Needs(poisonClick,Clickable,"Turn on Clickable reminders to use this.")
   Explain(poisonClick,"Click to apply poisons",Poisons.ClickHelp,function()return "Default: Off."end)
   mainPoison,offPoison=PoisonButton(dropdown,"main"),PoisonButton(dropdown,"off")
  end
  local mana=ToggleRow(dropdown,"Say when you're out of "..power,power=="rage"and RageOn or ManaOn,
   function(v)SetOpt(power=="rage"and "reminderRage"or "reminderMana",v);M:Refresh()end)
 local prev=ToggleRow(dropdown,"Show all reminders",function()return preview end,function(v)preview=v end)
 local size=ActionButton(dropdown,"")
 size.draw=function()size.label:SetText("Alert size: "..SIZES[SizeIndex()].key.."  >")end
 size:SetScript("OnClick",function()
  if InCombatLockdown()then return end
  local next=SizeIndex()+1
  if next>#SIZES then next=1 end
  SetOpt("reminderSize",next);size.draw();M:Refresh()
 end)
 local reset=ActionButton(dropdown,"Reset alert positions")
 reset:SetScript("OnClick",function()
  if InCombatLockdown()then return end
  ClearSpots();M:Refresh()
 end)
 local adv=ActionButton(dropdown,"Advanced v")
 adv:SetScript("OnClick",function()
  if InCombatLockdown()then return end
  local advanced=dropdown.advanced
  dropdown.advanced=not advanced
  adv.label:SetText(dropdown.advanced and "Advanced ^"or "Advanced v")
  M:LayoutDropdown()
 end)
 local advRows={}
 for _,def in ipairs(Definitions())do
  local key=DefKey(def)
  local default=not def.off
  local get=function()
   local v=Opt(key)
   if v==nil then return default end
   return v==true
  end
  -- A wide reminder's switch takes a whole column, with its button in it;
  -- the others half a column, a choice button beside them in the other half.
  -- A plain switch whose name needs more than half a column's 132 at 12
  -- point takes the whole column too (CREATE HEALTHSTONE!, SHADOW
  -- PROTECTION!): over 17 capitals, or wider as the game measures it.
  local wide=def.wide
  local name=def.text or def.key
  local switch=ToggleRow(dropdown,name,get,function(v)SetOpt(key,v)end,wide and T.BOX_COLUMN or ADV_UNIT)
  if not wide and not def.choices and (#name>17 or switch.label:GetStringWidth()>ADV_UNIT-28)then
   wide=true;switch:SetWidth(T.BOX_COLUMN);switch.label:SetWidth(T.BOX_COLUMN-28)
  end
  switch.wide=wide
  advRows[#advRows+1]=switch
  if def.kind=="petHealth"then
   switch.limit=LimitButton(switch,def)
   local title=name
   local help=function()return PetHealthHelp(def)end
   local default=function()return "Default: Off, below "..LIMIT_DEFAULT.."%"end
   Explain(switch,title,help,default);Explain(switch.limit,title,help,default)
  end
  if def.choices then
   local cbtn=ChoiceButton(dropdown,def,wide and switch)
   if wide then
    switch.choice=cbtn
    local title=def.text or def.key
    local help=function()return ChoiceHelp(def)end
    local default=function()return "Default: "..(def.off and "Off"or "On")..", "..AnyName(def)end
    Explain(switch,title,help,default);Explain(cbtn,title,help,default)
   else
    switch.pairNext=cbtn
    advRows[#advRows+1]=cbtn
   end
  end
 end
  items[#items+1]=group;items[#items+1]=combat;items[#items+1]=clickable;items[#items+1]=combatClick
  if poisonSupported then items[#items+1]=poisonClick;items[#items+1]=mainPoison;items[#items+1]=offPoison end
  items[#items+1]=mana;items[#items+1]=prev
 items[#items+1]=size;items[#items+1]=reset;items[#items+1]=adv
 for _,frame in ipairs(advRows)do items[#items+1]=frame;items[#items+1]=frame.limit;items[#items+1]=frame.choice end
 dropdown.offHint=T.Text(dropdown,"Turn on Class Reminders & Buffs to use these options.",10,true)
 dropdown.offHint:SetPoint("BOTTOMLEFT",T.BOX_COLUMNS[1],8);dropdown.offHint:SetWidth(T.BOX_WIDTH-24);dropdown.offHint:SetJustifyH("LEFT")
 dropdown.items=items
 dropdown.groupSupported,dropdown.clickSupported,dropdown.petCombatSupported=groupSupported,clickSupported,petCombatSupported
 dropdown.spellSupported=spellSupported
  dropdown.group,dropdown.combat,dropdown.prev=group,combat,prev
  dropdown.clickable,dropdown.combatClick,dropdown.mana=clickable,combatClick,mana
 dropdown.poisonClick,dropdown.mainPoison,dropdown.offPoison=poisonClick,mainPoison,offPoison
 dropdown.size,dropdown.reset,dropdown.adv,dropdown.advRows=size,reset,adv,advRows
 dropdown:Hide()
 return dropdown
end

function M:LayoutDropdown()
 if not dropdown then return end
 dropdown.group.draw();dropdown.combat.draw();dropdown.prev.draw()
 -- The page's two columns (ClassTools: ticks at 10 and 376): the switches two
 -- to a line, then the buttons in a grid, then Advanced.
 local X=T.BOX_COLUMNS
 local y,column=-8,0
 local function NewLine()
  if column>0 then column=0;y=y-T.BOX_STEP end
 end
 local function place(frame,supported)
  if not frame then return end
  if supported==false then frame:Hide();return end
  if frame.draw then frame.draw()end
  frame:ClearAllPoints();frame:SetPoint("TOPLEFT",X[column+1],y);frame:Show()
  column=column+1
  if column>=2 then NewLine()end
 end
 place(dropdown.group,dropdown.groupSupported);place(dropdown.combat);place(dropdown.clickable,dropdown.clickSupported)
 place(dropdown.combatClick,dropdown.petCombatSupported);place(dropdown.poisonClick)
 place(dropdown.mana,dropdown.spellSupported);place(dropdown.prev)
 NewLine()
 place(dropdown.mainPoison);place(dropdown.offPoison);NewLine()
 place(dropdown.size);place(dropdown.reset);NewLine()
 place(dropdown.adv);NewLine()
 -- Advanced: half a column each, so four to a line. A wide switch (its own
 -- button in it, or a long name) fills a column; a switch with its choice
 -- button beside it keeps the two in one column.
 local unit={X[1],X[1]+T.BOX_COLUMN-ADV_UNIT,X[2],X[2]+T.BOX_COLUMN-ADV_UNIT}
 local at=0
 for _,frame in ipairs(dropdown.advRows)do
  if dropdown.advanced then
   if frame.draw then frame.draw()end
   if (frame.wide or frame.pairNext)and at%2==1 then at=at+1 end
   if at>=4 then at=0;y=y-T.BOX_STEP end
   frame:ClearAllPoints()
   frame:SetPoint("TOPLEFT",unit[at+1],y)
   frame:Show()
   at=at+(frame.wide and 2 or 1)
   if at>=4 then at=0;y=y-T.BOX_STEP end
  else
   frame:Hide()
  end
 end
 if at>0 then y=y-T.BOX_STEP end
 dropdown:SetHeight(-y+24)
 self:UpdateOptionsState()
end
function M:UpdateOptionsState()
 if not dropdown then return end
 local on=Enabled()
 dropdown:SetAlpha(on and 1 or .45)
 for _,frame in ipairs(dropdown.items)do
  if on then if frame.Enable then frame:Enable()end
  else if frame.Disable then frame:Disable()end end
 end
 -- Click pet reminders in combat and Click to apply poisons wait for
 -- Clickable reminders.
 for _,cc in ipairs({dropdown.combatClick,dropdown.poisonClick})do
  cc.draw()
  if cc.dependencyDisabled and cc.Disable then cc:Disable()end
 end
 if dropdown.offHint then dropdown.offHint:SetShown(not on)end
end
function M:OptionsPanel()
 return dropdown
end
function M:AttachOptions(parent,anchor)
 parent=anchor:GetParent()
 if not dropdown then BuildOptions(parent,anchor)end
 if dropdown:GetParent()~=parent then dropdown:SetParent(parent)end
 dropdown:ClearAllPoints()
 dropdown:SetPoint("TOPLEFT",anchor,"BOTTOMLEFT",0,-6)
 self:LayoutDropdown()
 dropdown:Show()
end
function M:HideOptions()
 if dropdown then dropdown:Hide()end
end

function M:Refresh()
 if not class then local _,c=UnitClass("player");class=c end
 if not E.ReminderSpells[class]then return end
 if not panel then Build()end
 -- Combat can produce the first alert of a session (for example a pet death).
 -- Prepare ordinary display rows beforehand so that case needs no new frames.
 if Enabled()and not InCombatLockdown()then
  for i=#rows+1,#Definitions()do Row(i):Hide()end
 end
 if WorldMapFrame and mapHooked~=WorldMapFrame then
  mapHooked=WorldMapFrame
  mapHooked:HookScript("OnShow",function()M:Refresh()end)
  mapHooked:HookScript("OnHide",function()M:Refresh()end)
 end
 Paint()
 -- After the paint: switched off, that last paint has hidden the rows and
 -- disarmed the pet alerts before the events stop.
 if listen then listen()end
end
function M:Open()
 if InCombatLockdown()then E:Print("Open class reminders after combat.");return end
 if not class then local _,c=UnitClass("player");class=c end
 if not E.ReminderSpells[class]then E:Print("No class reminders for this class.");return end
 local settings=E.modules.Settings
 if settings then settings:ShowClassControls("classReminders")end
end
function M:Initialize()
 local _,c=UnitClass("player");class=c
 if not E.ReminderSpells[class]then return end
 -- Positions saved by the earlier dragging build can be off screen; clear once.
 if Opt("reminderSpotVersion")~=2 then
  ClearSpots()
  SetOpt("reminderSpotVersion",2)
 end
 self:Refresh()
 local events=CreateFrame("Frame")
 -- Always heard: the fight's end (a switch made in a fight is finished
 -- then) and your own casts, so a choice left on Any clicks the one you
 -- cast last.
 pcall(events.RegisterEvent,events,"PLAYER_REGEN_ENABLED")
 if events.RegisterUnitEvent then pcall(events.RegisterUnitEvent,events,"UNIT_SPELLCAST_SUCCEEDED","player")
 else pcall(events.RegisterEvent,events,"UNIT_SPELLCAST_SUCCEEDED")end
 -- Heard only while Class Reminders is on. PLAYER_CONTROL_LOST and _GAINED:
 -- taking off and landing on a flight path.
 local LIVE={"PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED","SPELLS_CHANGED",
  "BAG_UPDATE_DELAYED","UNIT_AURA","UNIT_PET","PLAYER_TOTEM_UPDATE","UNIT_INVENTORY_CHANGED","GROUP_ROSTER_UPDATE",
  "PLAYER_LEVEL_UP","PLAYER_EQUIPMENT_CHANGED","UNIT_HEALTH","UNIT_FLAGS","UNIT_CONNECTION",
  "PLAYER_CONTROL_LOST","PLAYER_CONTROL_GAINED"}
 -- Unit events count only for you, your pet and your group, never for
 -- nameplates, targets or anyone else.
 local UNIT_EVENTS={UNIT_AURA=true,UNIT_PET=true,UNIT_INVENTORY_CHANGED=true,UNIT_HEALTH=true,UNIT_FLAGS=true,UNIT_CONNECTION=true}
 local function Watched(unit)
  if not T.Public(unit)or type(unit)~="string"then return false end
  return unit=="player"or unit=="pet"or unit:find("^party%d")~=nil or unit:find("^raid%d")~=nil
 end
 local dirty=true;local elapsed=0;local listening=false
 local function Tick(_,dt)
  elapsed=elapsed+dt
  -- The pause after landing is over: show what's missing without waiting.
  local hold=flightHidden and T.LandingHold()
  if hold and GetTime()>=hold then dirty=true end
  if(dirty and elapsed>.5)or elapsed>2 then elapsed=0;dirty=false;M:Refresh()end
 end
 -- The events and the half-second refresh follow the option. Switched off
 -- in a fight they keep running to its end (the pet alerts there are the
 -- game's own secure frames, disarmed by the paint out of the fight).
 listen=function()
  local want=Enabled()and true or false
  if want==listening or(not want and InCombatLockdown())then return end
  listening=want
  local set=want and events.RegisterEvent or events.UnregisterEvent
  for _,event in ipairs(LIVE)do pcall(set,events,event)end
  -- Your mana or rage, for "Not enough mana" (or rage) under a reminder.
  if not want then pcall(events.UnregisterEvent,events,"UNIT_POWER_UPDATE")
  elseif events.RegisterUnitEvent then pcall(events.RegisterUnitEvent,events,"UNIT_POWER_UPDATE","player")end
  groupCache.units={};groupCache.at=GetTime()
  dirty=true
  events:SetScript("OnUpdate",want and Tick or nil)
 end
 events:SetScript("OnEvent",function(_,event,unit,_,spellID)
  if event=="UNIT_SPELLCAST_SUCCEEDED"then
   if unit=="player"and Remember(spellID)then dirty=true end
   return
  end
  if UNIT_EVENTS[event]and not Watched(unit)then return end
  if event=="UNIT_AURA"then
   -- Only that member read again. In a raid a party token is one of the
   -- raid's own, so then the whole group.
   if unit:find("^party")and IsInRaid and IsInRaid()then groupCache.units={}else groupCache.units[unit]=nil end
  elseif event=="UNIT_PET"then
   groupCache.units.pet=nil
  elseif event=="GROUP_ROSTER_UPDATE"or event=="PLAYER_ENTERING_WORLD"or event=="PLAYER_REGEN_ENABLED"then
   groupCache.units={};groupCache.at=GetTime()
  end
  if event=="PLAYER_REGEN_ENABLED"then
   if saveAfterCombat then saveAfterCombat=false;Save()end
   -- Switched on or off in the fight: the last paint, then the events.
   if listening~=(Enabled()and true or false)then M:Refresh()end
  end
  -- Pet alerts hand over to the rows, and back, at once rather than up to
  -- half a second later. A refresh in combat never touches a secure frame.
  if(event=="PLAYER_REGEN_ENABLED"or event=="PLAYER_REGEN_DISABLED")and CombatClickLive()then
   M:Refresh()
   -- The fight's lockdown starts just after PLAYER_REGEN_DISABLED, so that
   -- refresh is still an out-of-combat one: draw again on the next frame,
   -- inside the fight, so a row its alert now covers goes at once.
   if event=="PLAYER_REGEN_DISABLED"then elapsed=math.max(elapsed,.5)end
  end
  dirty=true
 end)
 listen()
end
