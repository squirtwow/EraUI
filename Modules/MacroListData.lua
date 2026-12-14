local _, EraUI = ...
-- The Macro List's macros (Modules/MacroList.lua), one text per class.
-- Written by Tools/GenerateMacroList.mjs, never by hand.
--
-- Macros by Classic WoW Forever, https://classicwowforever.com/macros/,
-- licensed under CC BY 4.0, https://creativecommons.org/licenses/by/4.0/.
-- Adapted: a few are left out and punctuation is plain. These macros stay
-- under that licence; the rest of EraUI does not.
--
-- A line starting @ is a macro: section, name, icon, what it does and what it
-- needs, split by tabs. The lines under it are the macro itself.
local D = {}
EraUI.MacroListData = D

D.DRUID = [=[
@Class-wide	Mouseover Rebirth	spell_nature_reincarnation	Resurrect a dead friendly mouseover, or your selected dead ally.	Rebirth learned
#showtooltip Rebirth
/cast [@mouseover,help,dead][help,dead][] Rebirth
@Class-wide	Mouseover Remove Curse	spell_holy_removecurse	Cleanse a friendly mouseover, your target, or yourself.	Remove Curse learned
#showtooltip Remove Curse
/cast [@mouseover,help,nodead][help,nodead][@player] Remove Curse
@Class-wide	Mouseover Cure Poison or Abolish Poison	spell_nature_nullifypoison	Cure a poison on the friendly under your cursor, your target or yourself, or hold Shift for Abolish Poison. You leave your form first.	Cure Poison learned; Abolish Poison for the Shift half
#showtooltip Cure Poison
/cancelform
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Abolish Poison; [@mouseover,help,nodead][help,nodead][@player] Cure Poison
@Class-wide	Rebirth in combat, Revive outside it	ability_druid_lunarguidance	Rebirth the dead player under your cursor or your target while you're in combat, and Revive them when you're not.	Revive learned at 12; Rebirth learned at 20
#showtooltip [combat] Rebirth; Revive
/cast [@mouseover,help,dead,combat][help,dead,combat] Rebirth
/cast [@mouseover,help,dead,nocombat][help,dead,nocombat] Revive
@Class-wide	Mouseover Innervate	spell_nature_lightning	Leave your form and Innervate the friendly under your cursor, your target or yourself.	Innervate learned
#showtooltip Innervate
/cancelform
/cast [@mouseover,help,nodead][help,nodead][@player] Innervate
@Class-wide	Mouseover Mark of the Wild or Thorns	spell_nature_regeneration	Buff the friendly under your cursor, your target or yourself with Mark of the Wild, or with Thorns while you hold Shift. You leave your form first.	Thorns learned for the Shift half
#showtooltip [mod:shift] Thorns; Mark of the Wild
/cancelform
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Thorns; [@mouseover,help,nodead][help,nodead][@player] Mark of the Wild
@Class-wide	Mark of the Wild, Ctrl for Gift of the Wild	spell_nature_regeneration	Mark of the Wild on your mouseover, target or yourself. Hold Ctrl for Gift of the Wild, which covers your whole party and raid for 1 hour. You leave your form first.	Gift of the Wild learned (level 50) for Ctrl
#showtooltip [mod:ctrl] Gift of the Wild; Mark of the Wild
/cancelform
/cast [mod:ctrl] Gift of the Wild; [@mouseover,help,nodead][help,nodead][@player] Mark of the Wild
@Class-wide	Cat Form or Bear Form on one key	ability_druid_catform	Dismount and go into Cat Form, or into Bear Form while you hold Shift; swap in Dire Bear Form once you learn it at 40.	Bear Form and Cat Form learned
#showtooltip [mod:shift] Bear Form; Cat Form
/dismount
/cast [mod:shift] Bear Form; Cat Form
@Class-wide	Travel, Aquatic or Cat Form on one key	classicon_druid	Aquatic Form when you're swimming, Travel Form outdoors and Cat Form anywhere else, dismounting you first.	Aquatic Form, Travel Form and Cat Form learned
#showtooltip
/dismount
/cast [swimming] Aquatic Form; [outdoors] Travel Form; Cat Form
@Class-wide	Heal from any form	spell_nature_healingtouch	Leave your form and cast Healing Touch on the friendly under your cursor, or on yourself; hold Shift for Regrowth instead.	
#showtooltip Healing Touch
/cancelform
/cast [mod:shift,@mouseover,help,nodead][mod:shift,@player] Regrowth; [@mouseover,help,nodead][@player] Healing Touch
@Class-wide	Drop your form and dismount	classicon_druid	Stop your cast, leave your shapeshift and get off your mount in one press.	
/stopcasting
/cancelform
/dismount
@Class-wide	Barkskin, Shift for Nature's Grasp	spell_nature_stoneclawtotem	Use Barkskin in your current form, or hold Shift for Nature's Grasp. Neither branch cancels your form in Forever.	Barkskin learned; Nature's Grasp is baseline at level 10 in Forever
#showtooltip [mod:shift] Nature's Grasp; Barkskin
/cast [mod:shift] Nature's Grasp; Barkskin
@Class-wide	Set your focus, Ctrl to clear it	classicon_druid	Make whoever is under your cursor, or your target, your focus, so your focus Entangling Roots and Bash keys have something to aim at. Hold Ctrl to clear it.	No spell. Forever has a focus target, which Classic Era never had
/clearfocus [mod:ctrl]
/stopmacro [mod:ctrl]
/focus [@mouseover,exists,nodead][]
@Balance	Mouseover Moonfire	spell_nature_starfall	Apply Moonfire to another enemy while keeping your main target.	
#showtooltip Moonfire
/cast [@mouseover,harm,nodead][] Moonfire
@Balance	Starfire or Wrath	spell_arcane_starfire	Hold Shift for Wrath; press normally for Starfire.	Starfire learned
#showtooltip [mod:shift] Wrath; Starfire
/cast [mod:shift] Wrath; Starfire
@Balance	Mouseover Insect Swarm	spell_nature_insectswarm	Swarm the enemy under your cursor, or your target when there isn't one.	Insect Swarm talent (in the Balance tree in Forever)
#showtooltip Insect Swarm
/cast [@mouseover,harm,nodead][] Insect Swarm
@Balance	Moonfire, then Insect Swarm	spell_nature_starfall	Press it twice to put Moonfire and then Insect Swarm on your target; the sequence starts over when you change target.	Insect Swarm talent (in the Balance tree in Forever)
#showtooltip Moonfire
/castsequence reset=target Moonfire, Insect Swarm
@Balance	Wrath, then two Starfires	spell_arcane_starfire	Runs Wrath and two Starfires in a row, the way the Eclipse talent describes it.	Eclipse talent
#showtooltip Starfire
/castsequence reset=target/12 Wrath, Starfire, Starfire
@Balance	Mouseover Entangling Roots	spell_nature_stranglevines	Root the enemy under your cursor, or your target; you can only keep one enemy rooted at a time unless you take Overgrowth.	Entangling Roots learned
#showtooltip Entangling Roots
/cast [@mouseover,harm,nodead][] Entangling Roots
@Balance	Entangling Roots on your focus	spell_nature_stranglevines	Keep one enemy rooted while you nuke another. With no focus set it roots your mouseover, then your target.	Entangling Roots learned; a focus set with the focus key
#showtooltip Entangling Roots
/cast [@focus,harm,nodead][@mouseover,harm,nodead][] Entangling Roots
@Balance	Mouseover Hibernate	spell_nature_sleep	Put the beast or dragonkin under your cursor to sleep, or your target if there's no mouseover; damage wakes it.	Hibernate learned
#showtooltip Hibernate
/cast [@mouseover,harm,nodead][] Hibernate
@Balance	Mouseover Faerie Fire	spell_nature_faeriefire	Faerie Fire the enemy under your cursor, or your target; while it's on, the enemy can't stealth or turn invisible. Bear, Cat and Dire Bear casts cost no resources and have a 6 sec cooldown.	Faerie Fire learned
#showtooltip Faerie Fire
/cast [@mouseover,harm,nodead][] Faerie Fire
@Balance	Hurricane without restarting it	spell_nature_cyclone	Nothing happens while you're already channeling, so mashing the key can't cut your own Hurricane short; click the ground as usual.	Hurricane learned
#showtooltip Hurricane
/stopmacro [channeling]
/cast Hurricane
@Feral	Primal Bite and auto attack	ability_racial_cannibalize	Use Forever's renamed Feral talent while keeping auto attack on.	Primal Bite talent, which now needs Leader of the Pack; Bear or Dire Bear Form
#showtooltip Primal Bite
/startattack
/cast Primal Bite
@Feral	Mouseover Growl	ability_physical_taunt	Taunt an enemy under your cursor without dropping your current target.	Bear Form and Growl learned
#showtooltip Growl
/cast [@mouseover,harm,nodead][] Growl
@Feral	Growl, Ctrl for Challenging Roar	ability_physical_taunt	Growl your mouseover or target, and hold Ctrl for Challenging Roar to pull every nearby enemy onto you for 6 sec. Challenging Roar has a 10 min cooldown.	Bear Form; Challenging Roar learned (level 28)
#showtooltip [mod:ctrl] Challenging Roar; Growl
/cast [mod:ctrl] Challenging Roar; [@mouseover,harm,nodead][] Growl
@Feral	Powershift into Cat Form	ability_druid_catform	Leave and re-enter Cat, one step per press. Furor can regenerate Energy outside Cat, and Shifting Power also turns Mana into Energy.	Furor talent, now in the Feral tree; Cat Form. Players report a live bug where going back into the form you were just in leaves your action bar on the caster bar for a few seconds. Shifting to a different form resets it
#showtooltip Cat Form
/cancelform [noform:3]
/cast [form:3] Cat Form
/cast [noform:3] !Cat Form
@Feral	Dismount, Cat Form and Prowl	ability_ambush	Dismount and enter Cat Form if needed, then press again after the global cooldown to Prowl. Repeated presses while hidden leave you in Stealth.	Cat Form and Prowl learned
#showtooltip Prowl
/dismount
/cast [noform:3] Cat Form
/cast [form:3,nostealth,nocombat] Prowl
@Feral	Ravage from stealth, Shred otherwise	spell_shadow_vampiricaura	Ravage while you're Prowling and Shred once you're not; auto attack only starts after the opener. Both need you behind the target.	Cat Form; behind your target
#showtooltip [stealth] Ravage; Shred
/startattack [nostealth]
/cast [stealth] Ravage; Shred
@Feral	Ferocious Bite, Shift for Rip	ability_druid_ferociousbite	Spend your combo points on Ferocious Bite, or hold Shift for Rip.	Cat Form
#showtooltip [mod:shift] Rip; Ferocious Bite
/cast [mod:shift] Rip; Ferocious Bite
@Feral	Mouseover Lacerate	ability_druid_lacerate	Stack Lacerate on the enemy under your cursor, or your target, and keep auto attack going.	Lacerate talent (Feral), no longer a trainer spell; Bear Form or Dire Bear Form
#showtooltip Lacerate
/startattack
/cast [@mouseover,harm,nodead][] Lacerate
@Feral	Enrage into Frenzied Regeneration	ability_bullrush	Enrage for its instant 10 Rage, then Frenzied Regeneration to turn that Rage into health. With enough Rage over its duration, Frenzied Regeneration can restore your full maximum health.	Bear Form or Dire Bear Form; Frenzied Regeneration learned
#showtooltip Frenzied Regeneration
/cast [form:1] Enrage
/cast Frenzied Regeneration
@Feral	Swipe, Shift for Demoralizing Roar	inv_misc_monsterclaw_03	Swipe with auto attack running, or hold Shift for Demoralizing Roar.	Bear Form or Dire Bear Form
#showtooltip [mod:shift] Demoralizing Roar; Swipe
/startattack
/cast [mod:shift] Demoralizing Roar; Swipe
@Feral	Cat leap into Shred	ability_hunter_pet_bear	Leap behind your target with Cat Feral Charge, then press for Shred. The Cat leap has a 30 sec cooldown and does not interrupt or root; check the Cat spell name on your action bar if this cast fails.	Feral Charge talent; Cat Form
#showtooltip Feral Charge
/startattack
/cast [form:3,harm] Feral Charge
/cast [form:3,harm] Shred
@Feral	Skull your target, Ctrl for cross	classicon_druid	Marks the kill order while you tank in Bear Form: skull on your target, or the cross with Ctrl. Press it again on the same enemy to take the mark off.	A target. In a raid you need lead or assist to place marks
/tm [mod:ctrl] 7; 8
@Feral	Maul queued with Swipe	inv_misc_monsterclaw_03	Queues Maul on your next swing and Swipes on the same press, since Maul is off the global cooldown. Drop the Maul line when Rage is tight.	Bear Form or Dire Bear Form; Swipe learned (level 16)
#showtooltip Swipe
/startattack
/cast [form:1] Maul
/cast [form:1] Swipe
@Restoration	Mouseover Rejuvenation	spell_nature_rejuvenation	Heal the party frame under your cursor, your target, or yourself.	
#showtooltip Rejuvenation
/cast [@mouseover,help,nodead][help,nodead][@player] Rejuvenation
@Restoration	Mouseover Wild Growth	ability_druid_flourish	Heal your friendly mouseover's or target's nearby party and pets in seven declining ticks. It's a 3 sec cast with a 6 sec cooldown. In a raid, the target chooses which party is healed.	Wild Growth talent
#showtooltip Wild Growth
/cast [@mouseover,help,nodead][help,nodead][@player] Wild Growth
@Restoration	Mouseover Regrowth, or your target's target	spell_nature_resistnature	Regrowth the friendly under your cursor, your target, whoever your enemy target is fighting, or yourself.	Regrowth learned
#showtooltip Regrowth
/cast [@mouseover,help,nodead][help,nodead][@targettarget,help,nodead][@player] Regrowth
@Restoration	Healing Touch, Shift for a lower rank	spell_nature_healingtouch	Cast your top rank of Healing Touch on a mouseover, your target or yourself, or hold Shift for Rank 3 when a smaller heal will do; change the number to suit your level.	Healing Touch Rank 3 learned
#showtooltip Healing Touch
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Healing Touch(Rank 3); [@mouseover,help,nodead][help,nodead][@player] Healing Touch
@Restoration	Mouseover Swiftmend	inv_relics_idolofrejuvenation	Swiftmend your friendly mouseover, target or yourself. The HoT keeps running afterwards.	Swiftmend talent; your own Rejuvenation or Regrowth already on the target
#showtooltip Swiftmend
/cast [@mouseover,help,nodead][help,nodead][@player] Swiftmend
@Restoration	Nature's Swiftness into a heal	spell_nature_ravenform	Leave your form, pop Nature's Swiftness and make your next heal instant: Healing Touch, or Regrowth while you hold Shift.	Nature's Swiftness talent
#showtooltip Nature's Swiftness
/cancelform
/cast Nature's Swiftness
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Regrowth; [@mouseover,help,nodead][help,nodead][@player] Healing Touch
@Restoration	Nature's Swiftness into Wild Growth	ability_druid_flourish	Leave your form, pop Nature's Swiftness and cast Wild Growth instantly on your mouseover, target or yourself. Blizzard made Nature's Swiftness work on Wild Growth on 10 November.	Nature's Swiftness and Wild Growth talents
#showtooltip Wild Growth
/cancelform
/cast Nature's Swiftness
/cast [@mouseover,help,nodead][help,nodead][@player] Wild Growth
@Restoration	Rejuvenation, then Swiftmend	classicon_druid	Rejuvenation on the first press and Swiftmend on the second, on your friendly target or yourself, so the HoT Swiftmend needs is always your own.	Swiftmend talent
#showtooltip
/castsequence [help,nodead][@player] reset=target/6 Rejuvenation, Swiftmend
@Restoration	Rejuvenation by party slot	spell_nature_rejuvenation	Rejuvenate yourself, or hold Shift, Ctrl or Alt for party members 1, 2 or 3 without touching a frame.	Rejuvenation learned
#showtooltip Rejuvenation
/cast [mod:shift,@party1,help,nodead][mod:ctrl,@party2,help,nodead][mod:alt,@party3,help,nodead][@player] Rejuvenation
@Restoration	Tranquility, Shift to stop	spell_nature_tranquility	Leave your form and channel Tranquility. Repeated presses leave the channel running; hold Shift to stop it early.	Tranquility learned
#showtooltip Tranquility
/stopcasting [mod:shift]
/stopmacro [mod:shift]
/cancelform
/cast [nochanneling:Tranquility] Tranquility
@Class-wide PvP	Bash, shifting into Bear Form first	ability_druid_bash	Bash your target, or your mouseover with Shift; if you're not in a bear it puts you in Dire Bear Form first, so the second press lands the stun. Tauren can add War Stomp on Ctrl.	Bash learned; War Stomp is Tauren only
#showtooltip Bash
/cast [mod:ctrl] War Stomp; [mod:shift,form:1,@mouseover,harm,nodead] Bash; [form:1] Bash; !Dire Bear Form
@Class-wide PvP	Prowl, Dash or Shadowmeld on one key	ability_ambush	Go into Cat Form if you need to, then Prowl, or Dash with Shift held; Night Elves get Shadowmeld on Ctrl.	Prowl and Dash learned; Shadowmeld is Night Elf only
#showtooltip [mod:shift] Dash; [mod:ctrl] Shadowmeld; Prowl
/cast [mod:ctrl] Shadowmeld
/cast [noform:3,nomod][noform:3,mod:shift] !Cat Form
/cast [mod:shift] Dash; [nomod] !Prowl
@Class-wide PvP	PvP trinket and Bear Form	ability_racial_bearform	Stop your cast, use your top trinket in combat and drop into Dire Bear Form, or Cat Form with Shift.	A PvP trinket in your top slot, such as the Greater Insignia of the Alliance or of the Horde (Corporal or Grunt rank, 5 min cooldown)
#showtooltip [mod:shift] Cat Form; Dire Bear Form
/stopcasting
/use [combat] 13
/cast [mod:shift,noform:3] !Cat Form; [nomod,noform:1] !Dire Bear Form
@Class-wide PvP	Roots, Shift for Travel Form, Ctrl for Hibernate	spell_nature_stranglevines	Root your mouseover or target, run off in Travel Form with Shift, or put a beast to sleep with Ctrl (a hunter's pet counts). Entangling Roots works indoors as well as outdoors.	Entangling Roots, Hibernate and Travel Form learned
#showtooltip [mod:shift] Travel Form; [mod:ctrl] Hibernate; Entangling Roots
/cancelform [noform:5,nomod][noform:5,mod:ctrl]
/cast [mod:shift] Travel Form; [mod:ctrl,@mouseover,harm,nodead] Hibernate; [@mouseover,harm,nodead][] Entangling Roots
@Class-wide PvP	Defensive button by modifier	spell_nature_stoneclawtotem	Barkskin on a plain press, Nature's Grasp with Ctrl, or Enrage into Frenzied Regeneration with Shift in Bear Form. Barkskin and Nature's Grasp both work while shapeshifted.	Barkskin, Nature's Grasp and Frenzied Regeneration learned
#showtooltip [mod:shift] Frenzied Regeneration; [mod:ctrl] Nature's Grasp; Barkskin
/cast [mod:shift,form:1] Enrage
/cast [mod:shift,form:1] Frenzied Regeneration; [mod:ctrl] Nature's Grasp; [nomod] Barkskin
@Class-wide PvP	Faerie Fire your target or mouseover	spell_nature_faeriefire	Faerie Fire your target, or your mouseover with Shift, to prevent stealth and invisibility. Stay in Bear, Cat, Dire Bear or Moonkin Form; Bear, Cat and Dire Bear casts cost no resources and have a 6 sec cooldown.	Faerie Fire learned We haven't tested the Faerie Fire cast name in animal forms. If it fails, use the name on your form's action bar.
#showtooltip Faerie Fire
/cancelform [form:2/4]
/cast [mod:shift,@mouseover,harm,nodead][harm] Faerie Fire
@Class-wide PvP	Change form to break a root or snare	classicon_druid	Changing form frees you from movement impairing effects, so this always changes it: Cat to Bear, anything else to Cat, Travel Form outdoors with Shift, Aquatic Form with Ctrl.	Cat Form, Dire Bear Form, Travel Form and Aquatic Form learned
#showtooltip
/cast [mod:shift,outdoors] Travel Form; [mod:ctrl] Aquatic Form; [form:3] Dire Bear Form; Cat Form
@Class-wide PvP	Cleanse yourself or a friend	spell_holy_removecurse	Remove Curse on a mouseover or yourself, Abolish Poison with Shift, and Ctrl or Alt to force either onto yourself. You leave your form first.	Remove Curse and Abolish Poison learned
#showtooltip Remove Curse
/cancelform
/cast [mod:ctrl,@player] Remove Curse; [mod:alt,@player] Abolish Poison; [mod:shift,@mouseover,help,nodead][mod:shift,@player] Abolish Poison; [@mouseover,help,nodead][@player] Remove Curse
@Class-wide PvP	Moonfire Rank 1 on a shaman totem	spell_nature_starfall	Target a Grounding Totem and Moonfire it at Rank 1; Shift for Tremor, Ctrl for Earthbind, Alt for Mana Tide. You stay on the totem, and with none in range the Moonfire hits your target.	Moonfire learned; caster or Moonkin Form
#showtooltip Moonfire
/target [mod:shift] Tremor Totem; [mod:ctrl] Earthbind Totem; [mod:alt] Mana Tide Totem; Grounding Totem
/cast [harm,nodead] Moonfire(Rank 1)
@Class-wide PvP	Free Action or Swiftness Potion, staying in form	classicon_druid	Drink a Free Action Potion, or a Swiftness Potion while you hold Shift, without leaving your form. Forever lets druids use potions shapeshifted; in Classic you had to shift out first.	Free Action Potion and Swiftness Potion in your bags
#showtooltip
/use [mod:shift] Swiftness Potion; Free Action Potion
@Balance PvP	Drop your cast for an instant	spell_nature_starfall	Stop the cast you're on and fire Moonfire at your target; Shift for your mouseover, Ctrl for Insect Swarm, Alt for Faerie Fire.	Insect Swarm talent for the Ctrl half
#showtooltip Moonfire
/stopcasting
/cast [mod:ctrl] Insect Swarm; [mod:alt] Faerie Fire; [mod:shift,@mouseover,harm,nodead] Moonfire; Moonfire
@Balance PvP	Back into Moonkin Form to break a root	spell_nature_forceofnature	Re-enter Moonkin Form to shake off a root, snare or Polymorph; from Moonkin it can take a second press. Hold Shift for Dire Bear Form when a rogue jumps you, or Ctrl for Travel Form outdoors.	Moonkin Form talent; Dire Bear Form and Travel Form learned. Players report a live bug where going back into the form you were just in leaves your action bar on the caster bar for a few seconds. Shifting to a different form resets it
#showtooltip [mod:shift] Dire Bear Form; [mod:ctrl] Travel Form; Moonkin Form
/cancelform [mod:shift,noform:1][mod:ctrl,noform:4][nomod]
/cast [mod:shift] !Dire Bear Form; [mod:ctrl] !Travel Form; !Moonkin Form
@Balance PvP	Cleanse or Innervate without leaving Moonkin	spell_holy_removecurse	Remove Curse on your mouseover or yourself, Abolish Poison with Shift, or Innervate yourself with Ctrl. Forever's Moonkin Form only blocks healing spells, so it stays up; other forms drop.	Moonkin Form talent; Remove Curse, Abolish Poison and Innervate learned
#showtooltip [mod:ctrl] Innervate; [mod:shift] Abolish Poison; Remove Curse
/cancelform [noform:5]
/cast [mod:ctrl,@player] Innervate; [mod:shift,@mouseover,help,nodead][mod:shift,@player] Abolish Poison; [@mouseover,help,nodead][@player] Remove Curse
@Balance PvP	Regrowth, then back into Moonkin Form	classicon_druid	Moonkin Form blocks heals, so this drops it and casts Regrowth on you; the next press shifts you back in. The sequence starts over after 10 seconds without a press.	Moonkin Form talent
#showtooltip
/cancelform
/castsequence [@player] reset=10 Regrowth, Moonkin Form
@Balance PvP	Trinket and Elune's Light into Starfire	spell_arcane_starfire	Starfire on a plain press. Hold Shift to fire your bottom trinket and Elune's Light first. We haven't checked whether Elune's Light triggers the global cooldown; if it does, press again for the Starfire.	Starfire learned; an on-use trinket in your bottom slot; Elune's Light is Night Elf only
#showtooltip Starfire
/use [mod:shift] 14
/cast [mod:shift] Elune's Light
/cast Starfire
@Balance PvP	Pounce from Prowl, then Entangling Roots	spell_nature_stranglevines	Pounce from Prowl to stun, then press again to drop Cat Form and start Entangling Roots while they are still stunned. Pounce needs you behind the target, and its bleed can break the root.	Cat Form and Prowl; Improved Entangling Roots talent helps the root hold through the bleed
#showtooltip [stealth] Pounce; Entangling Roots
/cancelform [nostealth,noform:5]
/cast [stealth] Pounce; [@mouseover,harm,nodead][] Entangling Roots
@Balance PvP	Root whatever your friend is fighting	spell_nature_stranglevines	Root the enemy under your cursor, or hover a friend's frame to root what they've targeted; otherwise your enemy target, or your friendly target's target. Without Overgrowth a new root frees the last one.	Entangling Roots learned; Overgrowth talent to hold more than one root
#showtooltip Entangling Roots
/cancelform [noform:5]
/cast [@mouseover,harm,nodead][@mouseovertarget,harm,nodead][harm,nodead][@targettarget,harm,nodead] Entangling Roots
@Feral PvP	Enrage, charge and Bash	ability_hunter_pet_bear	In Bear Form it Enrages for the Rage (your armor drops for 10 seconds), charges and Bashes; press again if the Bash was short on Rage. From any other form the first press only changes your form.	Feral Charge talent; Bash learned
#showtooltip Feral Charge
/cast [noform:1] !Dire Bear Form
/cast [form:1] Enrage
/cast [form:1,mod:shift,@mouseover,harm,nodead][form:1,harm] Feral Charge
/cast [form:1,mod:shift,@mouseover,harm,nodead][form:1,harm] Bash
@Feral PvP	Pounce from stealth, Shift for Ravage	ability_druid_disembowel	Stun with Pounce from Prowl, or open with Ravage while you hold Shift; out of stealth it falls back to Rake. Both openers need you behind the target.	Cat Form; behind your target
#showtooltip [stealth,mod:shift] Ravage; [stealth] Pounce; Rake
/startattack [nostealth]
/cast [stealth,mod:shift] Ravage; [stealth] Pounce; Rake
@Feral PvP	Feral Charge with Nature's Grasp	ability_hunter_pet_bear	In Bear Form, charge your mouseover or target and raise Nature's Grasp in the same press, so the next melee hit on you roots its attacker. Out of Bear Form the first press shifts you.	Feral Charge talent; Nature's Grasp, which Forever lets you cast in form
#showtooltip Feral Charge
/cast [noform:1] !Dire Bear Form
/cast [form:1,@mouseover,harm,nodead][form:1,harm] Feral Charge
/cast [form:1] Nature's Grasp
@Feral PvP	Heal yourself, then back into Cat Form	classicon_druid	Drop your form for Rejuvenation and then Regrowth on yourself; the third press puts you back in Cat Form. The sequence starts over after 12 seconds without a press.	Cat Form and Regrowth learned
#showtooltip
/cancelform
/castsequence [@player] reset=12 Rejuvenation, Regrowth, Cat Form
@Feral PvP	Dash and Barkskin in Cat Form	ability_druid_dash	Dash and Barkskin together in Cat Form, since Dash is off the global cooldown. Out of Cat Form the first press shifts you, which also frees you from roots and snares.	Dash and Barkskin learned; Barkskin works in Cat Form in Forever
#showtooltip Dash
/cast [noform:3] !Cat Form
/cast [form:3] Dash
/cast [form:3] Barkskin
@Feral PvP	Cat leap, then Faerie Fire	ability_hunter_pet_bear	Leap behind your target with Cat Feral Charge, then press again for Faerie Fire so it can't stealth or turn invisible. The leap is on the global cooldown, so the two can't share a press.	Feral Charge talent; Cat Form; 8 to 25 yards from your target. If the leap fails, check the spell's name on your Cat action bar
#showtooltip Feral Charge
/startattack
/cast [form:3,harm] Feral Charge
/cast [form:3,harm] Faerie Fire
@Feral PvP	Bash your focus	ability_druid_bash	In Bear Form, Bash your focus, such as a healer next to your target. Out of Bear Form the first press shifts you. With no focus it stuns your target.	Bash learned; Dire Bear Form (level 40); a focus set with the focus key
#showtooltip Bash
/cast [form:1,@focus,harm,nodead][form:1] Bash; !Dire Bear Form
@Restoration PvP	Instant heal or instant root	spell_nature_ravenform	Nature's Swiftness into Healing Touch on a mouseover or yourself, or into an instant Entangling Roots on your target while you hold Shift.	Nature's Swiftness talent
#showtooltip Nature's Swiftness
/cancelform [mod:shift,noform:5][nomod]
/cast [mod:shift,harm][nomod] Nature's Swiftness
/cast [mod:shift,harm] Entangling Roots; [nomod,@mouseover,help,nodead][nomod,@player] Healing Touch
@Restoration PvP	Instant heals on the move	spell_nature_rejuvenation	Rejuvenation on a plain press or Swiftmend with Shift, both instant, on your mouseover or yourself. You leave your form first.	Swiftmend talent; your own Rejuvenation or Regrowth on the target for Swiftmend
#showtooltip Rejuvenation
/cancelform
/cast [mod:shift,@mouseover,help,nodead][mod:shift,@player] Swiftmend; [@mouseover,help,nodead][@player] Rejuvenation
@Restoration PvP	Nature's Swiftness into Hibernate	spell_nature_sleep	Leave your form and put a beast or dragonkin to sleep instantly, on your mouseover or enemy target; a hunter's pet is the usual pick. If the cast can't start, Nature's Swiftness stays up.	Nature's Swiftness talent; Hibernate learned
#showtooltip Hibernate
/cancelform
/cast [@mouseover,harm,nodead][harm,nodead] Nature's Swiftness
/cast [@mouseover,harm,nodead][harm,nodead] Hibernate
@Restoration PvP	Instant Healing Touch by party slot	spell_nature_ravenform	Stop your cast, leave your form and make Healing Touch instant with Nature's Swiftness, on your mouseover or yourself, or on party member 1, 2 or 3 with Shift, Ctrl or Alt.	Nature's Swiftness talent
#showtooltip Nature's Swiftness
/stopcasting
/cancelform
/cast Nature's Swiftness
/cast [mod:shift,@party1,nodead][mod:ctrl,@party2,nodead][mod:alt,@party3,nodead][@mouseover,help,nodead][@player] Healing Touch
@Restoration PvP	Swiftmend by party slot	inv_relics_idolofrejuvenation	Swiftmend your mouseover or yourself, or party member 1, 2 or 3 with Shift, Ctrl or Alt. The target needs your own Rejuvenation or Regrowth on it.	Swiftmend talent
#showtooltip Swiftmend
/cancelform
/cast [mod:shift,@party1,nodead][mod:ctrl,@party2,nodead][mod:alt,@party3,nodead][@mouseover,help,nodead][@player] Swiftmend
@Restoration PvP	Heal whoever your enemy target is hitting	spell_nature_rejuvenation	Keep an enemy targeted and Rejuvenate whoever it has targeted, or Swiftmend them with Shift. A friendly target gets the heal instead, and you are the fallback. You leave your form first.	Swiftmend talent for the Shift half
#showtooltip [mod:shift] Swiftmend; Rejuvenation
/cancelform
/cast [mod:shift,help,nodead][mod:shift,@targettarget,help,nodead][mod:shift,@player] Swiftmend; [help,nodead][@targettarget,help,nodead][@player] Rejuvenation
@Restoration PvP	Rejuvenation, then back into Travel Form	classicon_druid	For flag runs and kiting: drop Travel Form and Rejuvenate yourself, then press again to shift back. Travel Form only works outdoors, and the sequence starts over after 12 seconds without a press.	Travel Form learned
#showtooltip
/cancelform
/castsequence [@player] reset=12 Rejuvenation, Travel Form
@Restoration PvP	Nature's Swiftness into Rebirth	spell_nature_reincarnation	Bring back the dead player under your cursor, or your target, with an instant Rebirth in the middle of a fight. You leave your form first, and Rebirth has a 30 min cooldown.	Nature's Swiftness talent; Rebirth learned
#showtooltip Rebirth
/cancelform
/cast [@mouseover,help,dead][help,dead] Nature's Swiftness
/cast [@mouseover,help,dead][help,dead] Rebirth
]=]

D.HUNTER = [=[
@Class-wide	Mark and send pet	ability_hunter_snipershot	Mark your target and send your pet at it with one button.	Hunter's Mark learned; living pet for the pet command
#showtooltip Hunter's Mark
/petattack
/cast Hunter's Mark
@Class-wide	Mend your pet	ability_hunter_mendpet	Heal your pet while keeping your enemy selected.	Mend Pet learned
#showtooltip Mend Pet
/cast [@pet,exists,nodead] Mend Pet
@Class-wide	Send your pet at your mouseover	classicon_hunter	Your pet attacks the enemy under your mouse without changing your target; with nothing hovered it goes for your target.	A living pet
/petattack [@mouseover,harm,nodead][]
@Class-wide	Pet attack, Shift to recall	classicon_hunter	Send your pet at your target. Hold Shift to make it passive and bring it back; recalling never sends another attack command in the same press.	A living pet
/petattack [nomod:shift,harm,nodead]
/petpassive [mod:shift]
/petfollow [mod:shift]
@Class-wide	Call, revive or mend your pet	classicon_hunter	Mends a healthy pet, calls it if it isn't out and revives it if it's dead.	Call Pet, Revive Pet and Mend Pet learned
#showtooltip
/cast [@pet,dead][mod:shift] Revive Pet; [nopet] Call Pet; Mend Pet
@Class-wide	Feed your pet outside combat	ability_hunter_beasttraining	Casts Feed Pet and hands over the food, only when your pet is out and you're out of combat.	Food in your bags that your pet eats; swap in its name for Chunk of Boar Meat
#showtooltip Feed Pet
/cast [pet,nocombat] Feed Pet
/use [pet,nocombat] Chunk of Boar Meat
@Class-wide	Aspect of the Hawk after Cheetah	spell_nature_ravenform	Drops Aspect of the Cheetah and puts Hawk on, without toggling Hawk off if it's already up.	
#showtooltip Aspect of the Hawk
/cancelaura Aspect of the Cheetah
/cast !Aspect of the Hawk
@Class-wide	Cheetah, or Pack on right-click	ability_mount_jungletiger	Left-click for Aspect of the Cheetah and right-click for Aspect of the Pack when the group needs to move.	Aspect of the Pack learned (level 40)
#showtooltip Aspect of the Cheetah
/cast [button:2] !Aspect of the Pack; !Aspect of the Cheetah
@Class-wide	Tracking on one button	classicon_hunter	Switch tracking with modifier keys instead of opening the spellbook.	The Track spells you've learned
#showtooltip
/cast [mod:shift] Track Beasts; [mod:ctrl] Track Undead; [mod:alt] Track Hidden; Track Humanoids
@Class-wide	Feign Death that lets combat drop	ability_rogue_feigndeath	Tells your pet to stand down and stops your shooting first, then feigns only if you're in combat.	Feign Death learned (level 30)
#showtooltip Feign Death
/petpassive
/petfollow
/stopattack
/stopcasting
/cast [combat] Feign Death
@Class-wide	Cancel Cheetah or Pack	classicon_hunter	Remove either running aspect immediately without spending mana on another aspect. Useful before incoming damage can daze you or your group.	
/cancelaura Aspect of the Cheetah
/cancelaura Aspect of the Pack
@Class-wide	Chain Eagle Eye viewpoints	ability_hunter_eagleeye	Open Eagle Eye's targeting circle without cancelling the existing viewpoint. Choose the next spot with a click; movement or Escape ends scouting.	Eagle Eye learned
#showtooltip Eagle Eye
/cast !Eagle Eye
@Class-wide	Eagle Eye at your cursor	ability_hunter_eagleeye	Looks at the spot under your cursor without a second click. Press again with the cursor somewhere else to move the view.	Eagle Eye learned; outdoors only
#showtooltip Eagle Eye
/cast [@cursor] !Eagle Eye
@Class-wide	Set your focus, Ctrl to clear it	classicon_hunter	Make whoever is under your cursor, or your target, your focus, so your focus Scatter Shot and Viper Sting keys have something to aim at. Hold Ctrl to clear it.	No spell. Forever has a focus target, which Classic Era never had
/clearfocus [mod:ctrl]
/stopmacro [mod:ctrl]
/focus [@mouseover,exists,nodead][]
@Class-wide	Volley at your cursor	ability_marksmanship	Volley starts where your cursor is the moment you press, and pressing again during the channel won't restart it.	Volley learned (level 40)
#showtooltip Volley
/cast [@cursor,nochanneling:Volley] Volley
@Beast Mastery	Intimidation and pet attack	ability_devour	Send your pet; its next successful attack stuns the enemy.	Intimidation talent; living pet
#showtooltip Intimidation
/petattack
/cast Intimidation
@Beast Mastery	Call your pet back	ability_hunter_beastcall	Stop its attack and bring it back before it pulls more enemies.	A living pet
/petpassive
/petfollow
@Beast Mastery	Arcane Shot or Summon Hawk	classicon_hunter	Fires Arcane Shot, or sends a hawk at your target or mouseover; both use one cooldown, so you pick one per window.	Summon Hawk talent (level 25)
#showtooltip
/cast [mod:ctrl,@mouseover,harm,nodead] Summon Hawk; [mod:shift] Summon Hawk; Arcane Shot
/cast !Auto Shot
@Beast Mastery	Bestial Wrath with a trinket	ability_druid_ferociousbite	Sends your pet in, uses the trinket in your first slot and rages your pet.	Bestial Wrath talent; living pet
#showtooltip Bestial Wrath
/petattack
/use 13
/cast [mod:shift] Rapid Fire
/cast Bestial Wrath
@Beast Mastery	Growl on when solo, off in a group	classicon_hunter	Sets your pet's Growl autocast for the situation: on when you're alone, off in a party or raid.	A pet with Growl
/petautocastoff [group] Growl
/petautocaston [nogroup] Growl
@Beast Mastery	Pet stance on one key	classicon_hunter	Change your pet's stance without opening the pet bar.	A pet
/petdefensive [nomod]
/petpassive [mod:shift]
/petaggressive [mod:ctrl]
@Beast Mastery	Beast Lore, then Tame Beast	classicon_hunter	The first press reads the beast's diet and damage, the second starts taming; a new target starts over.	Beast Lore (level 24) and Tame Beast learned
#showtooltip
/castsequence reset=target Beast Lore, Tame Beast
@Beast Mastery	Tranquilizing Shot on your mouseover	spell_nature_drowsy	Removes a Frenzy effect from the enemy creature under your mouse, or from your target if you aren't hovering one.	Tranquilizing Shot learned (level 60)
#showtooltip Tranquilizing Shot
/cast [@mouseover,harm,nodead][] Tranquilizing Shot
@Beast Mastery	Park your pet and scout	ability_eyeoftheowl	Tells your pet to stay, then lets you see through its eyes for 2 minutes.	Eyes of the Beast learned (level 14); living pet
#showtooltip Eyes of the Beast
/petstay
/cast Eyes of the Beast
@Beast Mastery	Concussive Shot pull with your pet	spell_frost_stun	Slows the enemy, sends your pet in and keeps Auto Shot running.	A living pet
#showtooltip Concussive Shot
/petattack
/cast Concussive Shot
/cast !Auto Shot
@Beast Mastery	Scare Beast on target or mouseover	ability_druid_cower	Scares a beast for up to 10 seconds; hold Shift to scare the beast under your mouse.	Scare Beast learned
#showtooltip Scare Beast
/cast [mod:shift,@mouseover,harm,nodead] Scare Beast; Scare Beast
@Beast Mastery	Send your pet with Dash, Dive or Charge	classicon_hunter	Send your pet at a hostile mouseover or your target, then request its movement ability. The pet uses whichever listed ability it has learned.	A living pet trained in Dash, Dive or Charge; pet Focus and cooldowns still apply
/petattack [@mouseover,harm,nodead][harm,nodead]
/cast [@pettarget,harm,nodead] Charge
/cast Dash
/cast Dive
@Marksmanship	Start Auto Shot	ability_whirlwind	Find an enemy if you have no valid target, then start shooting.	
#showtooltip Auto Shot
/targetenemy [noexists][dead][help]
/cast !Auto Shot
@Marksmanship	Aimed Shot and pet attack	inv_spear_07	Send your pet when you begin the Aimed Shot cast.	Aimed Shot learned at 20; living pet for the pet command
#showtooltip Aimed Shot
/petattack
/cast Aimed Shot
@Marksmanship	Aimed Shot or Multi-Shot on one key	classicon_hunter	Aimed Shot and Multi-Shot share a 6 second cooldown in Forever, so this gives you one or the other each window.	Aimed Shot learned (level 20)
#showtooltip
/cast [mod:shift] Multi-Shot; [mod:ctrl,@mouseover,harm,nodead] Multi-Shot; Aimed Shot
/cast !Auto Shot
@Marksmanship	Sniper Shot and Auto Shot	hunter_pvp_snipershot	Cast Sniper Shot at your target or Shift-mouseover and keep Auto Shot on. The October 1 update sets a 45-yard range and +10 yards for your next three Shots.	Sniper Shot talent (level 40); target beyond the minimum range. The saved build-70009 tooltip showed 8-35 yards.
#showtooltip Sniper Shot
/cast [mod:shift,@mouseover,harm,nodead][] Sniper Shot
/cast !Auto Shot
@Marksmanship	Rapid Fire with both trinkets	ability_hunter_runningshot	Uses both trinkets and Rapid Fire together, and makes sure Auto Shot is running.	Rapid Fire learned (level 26)
#showtooltip Rapid Fire
/use 13
/use 14
/cast Rapid Fire
/cast !Auto Shot
@Marksmanship	Drop or call your pet for Lone Wolf	classicon_hunter	Calls your pet or dismisses it so you can fight petless for Lone Wolf's 15% damage; dismissing costs the pet 50 happiness.	Lone Wolf talent
#showtooltip
/cast [mod:shift] Revive Pet; [nopet] Call Pet; Dismiss Pet
@Marksmanship	Serpent Sting on target or mouseover	ability_hunter_quickshot	Puts Serpent Sting on your target, or on the enemy under your mouse with Shift, and keeps Auto Shot on.	Serpent Sting learned
#showtooltip Serpent Sting
/cast [mod:shift,@mouseover,harm,nodead] Serpent Sting; Serpent Sting
/cast !Auto Shot
@Marksmanship	Distracting Shot on your mouseover	spell_arcane_blink	Pull a loose enemy off a groupmate by hovering it, or hit your target if nothing is hovered.	Distracting Shot learned
#showtooltip Distracting Shot
/cast [@mouseover,harm,nodead][] Distracting Shot
@Marksmanship	Mark, Serpent Sting, Arcane Shot opener	classicon_hunter	Press up to three times for mark, sting and Arcane Shot while your pet attacks and Auto Shot stays on; a new target or 8 seconds resets it.	Hunter's Mark, Serpent Sting and Arcane Shot learned
#showtooltip
/targetenemy [noexists][dead][help]
/castsequence reset=target/8 Hunter's Mark, Serpent Sting, Arcane Shot
/petattack
/cast !Auto Shot
@Marksmanship	Back to shooting after melee	ability_whirlwind	Stops your melee swings, finds an enemy if you lost your target and turns Auto Shot back on. The Auto Attack/Auto Shot option added on 15 October can make this switch for you.	
#showtooltip Auto Shot
/stopattack
/targetenemy [noexists][dead][help]
/cast !Auto Shot
@Survival	Lacerate and melee attack	ability_gouge	Puts Lacerate's 21 second bleed on your target and keeps your melee swings going.	Lacerate learned (level 30)
#showtooltip Lacerate
/startattack
/cast Lacerate
@Survival	Strider Kick	ability_hunter_pet_tallstrider	Kick in melee and run 30% faster for 3 seconds; it has an 8 second cooldown.	Strider Kick talent
#showtooltip Strider Kick
/startattack
/cast Strider Kick
@Survival	Raptor Strike with Mongoose Bite	classicon_hunter	Queues Raptor Strike, starts your swings and casts Mongoose Bite when it's usable; Shift casts Counterattack after a parry instead.	Counterattack talent for Shift
#showtooltip
/stopcasting
/cast Raptor Strike
/startattack
/cast [mod:shift] Counterattack; Mongoose Bite
@Survival	Mark it for Expose Prey	ability_hunter_snipershot	Marks your target so Expose Prey can light up Mongoose Bite, sends your pet and starts your swings once you're in range.	Expose Prey talent; Hunter's Mark learned
#showtooltip Hunter's Mark
/petattack
/startattack
/cast Hunter's Mark
@Survival	Wing Clip and Raptor Strike	ability_rogue_trip	Slows your target in melee, queues Raptor Strike and keeps your swings going.	Wing Clip learned
#showtooltip Wing Clip
/startattack
/cast Raptor Strike
/cast Wing Clip
@Survival	Immolation or Explosive Trap	classicon_hunter	Drop Immolation Trap, or Explosive Trap with Shift, at your feet during combat. Since 2 November every trap shares one 30 sec cooldown.	Immolation Trap; Explosive Trap (level 34) for Shift
#showtooltip
/cast [mod:shift] Explosive Trap; Immolation Trap
@Survival	Freezing Trap before the pull, Explosive Trap in it	classicon_hunter	Freezing Trap while you're out of combat and Explosive Trap once you're fighting, with Frost Trap on Ctrl. Every trap shares one 30 sec cooldown.	Freezing Trap, Frost Trap (level 28) and Explosive Trap (level 34) learned
#showtooltip
/cast [mod:ctrl] Frost Trap; [combat] Explosive Trap; Freezing Trap
@Survival	Aspects for melee	classicon_hunter	Puts on Monkey for dodge or Beast for melee attack power on one key, with Hawk and Cheetah on the other modifiers.	Aspect of the Beast (level 30); Aspect of the Cheetah (level 20) for Alt
#showtooltip
/cast [mod:shift] !Aspect of the Beast; [mod:ctrl] !Aspect of the Hawk; [mod:alt] !Aspect of the Cheetah; !Aspect of the Monkey
@Survival	Deterrence with Aspect of the Monkey	ability_whirlwind	Pops Deterrence and adds Monkey's dodge on top when enemies are on you in melee.	Deterrence talent
#showtooltip Deterrence
/cast Deterrence
/cast !Aspect of the Monkey
@Class-wide PvP	Freezing Trap or Frost Trap	spell_frost_chainsofice	Drops Freezing Trap after calling off your pet and your shots, or Frost Trap with Shift while you keep fighting. Traps work during combat at your feet, and every trap shares one 30 sec cooldown.	Freezing Trap learned; Frost Trap (level 28) for Shift
#showtooltip [mod:shift] Frost Trap; Freezing Trap
/stopcasting
/stopattack [nomod]
/petstay [nomod,@pettarget,harm]
/petpassive [nomod,@pettarget,harm]
/cast [mod:shift] Frost Trap; Freezing Trap
@Class-wide PvP	Trap, then Feign Death	spell_frost_chainsofice	Drops a trap and feigns in the same press so chasers run over it; your pet stands down first.	Freezing Trap learned; Feign Death (level 30); Frost Trap (level 28) for Shift
#showtooltip [mod:shift] Frost Trap; Freezing Trap
/petpassive
/petfollow
/stopattack
/stopcasting
/cast [mod:shift] Frost Trap; Freezing Trap
/cast [combat] Feign Death
@Class-wide PvP	Concussive Shot or Wing Clip	spell_frost_stun	Slows your target at range with Concussive Shot, your mouseover with Shift, or with Wing Clip in melee on Ctrl.	Concussive Shot and Wing Clip learned
#showtooltip Concussive Shot
/cast [mod:shift,@mouseover,harm,nodead] Concussive Shot; [mod:ctrl] Wing Clip; Concussive Shot
@Class-wide PvP	Black Arrow on target or mouseover	ability_theblackarrow	Slows the enemy by 70% and drains its mana; Shift sends it at your mouseover.	Black Arrow learned (level 50)
#showtooltip Black Arrow
/cast [mod:shift,@mouseover,harm,nodead][] Black Arrow
@Class-wide PvP	Viper Sting on healers and casters	ability_hunter_aimedshot	Drains mana from your target, or your mouseover with Shift; Ctrl uses Scorpid Sting, which lowers their chance to hit in Forever.	Viper Sting (level 36); Scorpid Sting for Ctrl
#showtooltip Viper Sting
/cast [mod:shift,@mouseover,harm,nodead] Viper Sting; [mod:ctrl] Scorpid Sting; Viper Sting
@Class-wide PvP	Hunter's Mark on target or mouseover	ability_hunter_snipershot	Marks the enemy you hover with Shift; you can always see a marked target, even if it stealths.	Hunter's Mark learned
#showtooltip Hunter's Mark
/cast [mod:shift,@mouseover,harm,nodead][] Hunter's Mark
@Class-wide PvP	Pet control on one key	classicon_hunter	Send your pet at your target or mouseover, call it back or park it, all on one key.	A living pet
/petattack [mod:shift,@mouseover,harm,nodead][nomod]
/petpassive [mod:ctrl]
/petfollow [mod:ctrl]
/petstay [mod:alt]
@Class-wide PvP	Flare or Enchanted Flare	classicon_hunter	Puts a Flare down where you click to expose hidden enemies; Shift uses Enchanted Flare, which also holds off magical darkness.	Flare learned (level 32)
#showtooltip
/cast [mod:shift] Enchanted Flare; Flare
@Class-wide PvP	Aspect swap on modifier keys	classicon_hunter	Hawk by default, dropping Cheetah first, with Cheetah, Monkey and Pack on modifier keys for running or defending.	Aspect of the Pack learned (level 40)
#showtooltip
/cancelaura [nomod] Aspect of the Cheetah
/cast [mod:shift] !Aspect of the Cheetah; [mod:ctrl] !Aspect of the Monkey; [mod:alt] !Aspect of the Pack; !Aspect of the Hawk
@Class-wide PvP	Scare Beast with your shots and pet called off	ability_druid_cower	Fears an enemy Hunter's pet or a Druid in animal form after stopping your shots and pulling your pet back, so nothing of yours breaks it. Shift aims at your mouseover.	Scare Beast learned. Druid forms count as Beasts in Classic; not confirmed in Forever yet
#showtooltip Scare Beast
/stopcasting
/stopattack
/petfollow [@pettarget,harm]
/petpassive [@pettarget,harm]
/cast [mod:shift,@mouseover,harm,nodead][] Scare Beast
@Class-wide PvP	Shadowmeld with your pet tucked in	classicon_hunter	Stops your shots, brings your pet back on passive, has a cat Prowl and melds you. Forever lets you Shadowmeld in combat on a 2 min cooldown.	Night Elf; a cat with Prowl, since any other pet standing next to you gives you away
#showtooltip Shadowmeld
/stopcasting
/stopattack
/petpassive
/petfollow
/cast !Prowl
/cast !Shadowmeld
@Class-wide PvP	Viper Sting your focus	ability_hunter_aimedshot	Viper Sting your focus, such as their healer, and keep shooting your target. With no focus set it stings your target.	Viper Sting learned (level 36); a focus set with the focus key
#showtooltip Viper Sting
/cast [@focus,harm,nodead][] Viper Sting
@Class-wide PvP	Flare at your cursor	spell_fire_flare	Drops Flare on the spot under your cursor in one press, which is what you want when a rogue has just vanished.	Flare learned (level 32)
#showtooltip Flare
/cast [@cursor] Flare
@Beast Mastery PvP	Bestial Wrath and Intimidation	ability_devour	Sends your pet in, rages it and stuns the target with Intimidation, or your mouseover with Shift.	Intimidation and Bestial Wrath talents; living pet
#showtooltip Intimidation
/petattack [mod:shift,@mouseover,harm,nodead][]
/cast Bestial Wrath
/cast [mod:shift,@mouseover,harm,nodead][] Intimidation
@Beast Mastery PvP	Intimidation on your pet's target	ability_devour	Readies the stun on whatever your pet is already biting, say a healer, without pulling it off or changing your own target. With no pet target it uses yours.	Intimidation talent; living pet
#showtooltip Intimidation
/cast [@pettarget,harm,nodead][] Intimidation
@Beast Mastery PvP	Pet on a teammate's target	ability_devour	Hover or target a teammate and your pet goes for whatever they have targeted, with Dash or Dive. Shift also queues Intimidation on that enemy.	Living pet; Dash or Dive for the speed; Intimidation talent for Shift
#showtooltip Intimidation
/petattack [@mouseovertarget,harm,nodead][@targettarget,harm,nodead]
/cast Dash
/cast Dive
/cast [mod:shift,@mouseovertarget,harm,nodead][mod:shift,@targettarget,harm,nodead] Intimidation
@Beast Mastery PvP	Disarm with your bird of prey	classicon_hunter	Your bird of prey disarms whatever it is fighting for 3 sec. Shift sends it at your mouseover first; it has to be in melee range, so press again once it gets there.	A bird of prey pet (Forever's renamed Owl family) that knows Mine!
#showtooltip Mine!
/petattack [mod:shift,@mouseover,harm,nodead]
/cast [mod:shift,@mouseover,harm,nodead][@pettarget,harm,nodead][] Mine!
@Beast Mastery PvP	Pull your pet out and mend it	ability_hunter_mendpet	Calls a focused pet back on passive with Dash or Dive and casts Mend Pet on it. With Improved Mend Pet each heal can also clear a debuff. Send it back in when it's safe.	Mend Pet learned; Improved Mend Pet talent for the cleanse
#showtooltip Mend Pet
/petpassive
/petfollow
/cast Dash
/cast Dive
/cast [@pet,exists,nodead] Mend Pet
@Beast Mastery PvP	Cat Prowl, then ambush with Intimidation	classicon_hunter	Puts your cat in Prowl on passive. Shift sends it from stealth with Intimidation queued, so the first hit stuns and gets Forever's 100% extra crit chance.	A cat with Prowl (pet level 30); Intimidation talent for Shift
#showtooltip
/petpassive [nomod]
/cast [nomod] !Prowl
/petattack [mod:shift,@mouseover,harm,nodead][mod:shift]
/cast [mod:shift,@mouseover,harm,nodead][mod:shift] Intimidation
@Beast Mastery PvP	Pet and a hawk on your mouseover	ability_hunter_animalhandler	Sends your pet and a hawk at the enemy under your mouse, often a healer, while you keep shooting your own target. Summon Hawk shares a cooldown with Arcane Shot.	Summon Hawk talent (level 25); living pet
#showtooltip Summon Hawk
/petattack [@mouseover,harm,nodead][]
/cast [@mouseover,harm,nodead][] Summon Hawk
@Beast Mastery PvP	Bestial Wrath with your racial	ability_druid_ferociousbite	Sends your pet and fires Bestial Wrath with Blood Fury, Berserking or Elune's Light, whichever your race has. The lines your race can't use do nothing.	Bestial Wrath talent; Orc, Troll or Night Elf for the racial
#showtooltip Bestial Wrath
/petattack
/cast Blood Fury
/cast Berserking
/cast Elune's Light
/cast Bestial Wrath
@Marksmanship PvP	Scatter Shot with your pet called off	ability_golemstormbolt	Sends your pet away so it can't break the disorient, then Scatters your target, or your mouseover with Shift.	Scatter Shot talent
#showtooltip Scatter Shot
/petstay [@pettarget,harm]
/petpassive [@pettarget,harm]
/cast [mod:shift,@mouseover,harm,nodead] Scatter Shot; Scatter Shot
@Marksmanship PvP	Scatter Shot, then Freezing Trap	classicon_hunter	Press once to Scatter Shot and again to drop Freezing Trap under the enemy at your feet; it resets after 6 seconds.	Scatter Shot talent; Freezing Trap learned
#showtooltip
/petpassive [@pettarget,harm]
/castsequence reset=6 Scatter Shot, Freezing Trap
@Marksmanship PvP	Scatter Shot, then Aimed Shot	classicon_hunter	Scatters your target with your pet held back, then the next press hard-casts Aimed Shot. Its 2 sec cast fits inside the 4 sec disorient. A new target or 6 sec starts over.	Scatter Shot talent; Aimed Shot learned
#showtooltip
/petstay [@pettarget,harm]
/petpassive [@pettarget,harm]
/castsequence reset=target/6 Scatter Shot, Aimed Shot
@Marksmanship PvP	Scatter Shot, then Concussive Shot	classicon_hunter	Scatters your target with your pet held back. Back off and press again as it wears off to slow them; Improved Concussive Shot can turn that into a stun.	Scatter Shot talent; Improved Concussive Shot for the stun chance
#showtooltip
/petstay [@pettarget,harm]
/petpassive [@pettarget,harm]
/castsequence reset=target/10 Scatter Shot, Concussive Shot
@Marksmanship PvP	Sniper Shot opener from long range	classicon_hunter	Opens with Sniper Shot from up to 45 yards, then Aimed Shot and Arcane Shot on the next presses while its extra 10 yards last. A new target or 10 sec starts over.	Sniper Shot talent (level 40)
#showtooltip
/castsequence reset=target/10 Sniper Shot, Aimed Shot, Arcane Shot
@Marksmanship PvP	Sniper Shot, or cancel it for Scatter Shot	classicon_hunter	Casts Sniper Shot. If someone closes in while you're casting, Shift stops the cast, holds your pet back and Scatters your target.	Sniper Shot (level 40) and Scatter Shot talents
#showtooltip
/stopcasting [mod:shift]
/petstay [mod:shift,@pettarget,harm]
/petpassive [mod:shift,@pettarget,harm]
/cast [mod:shift] Scatter Shot; Sniper Shot
@Marksmanship PvP	Aimed Shot, with Rapid Fire on Shift	inv_spear_07	Casts Aimed Shot. Hold Shift on your burst window to also use your first trinket and Rapid Fire, which are both off the global cooldown.	Aimed Shot learned; Rapid Fire (level 26) for Shift
#showtooltip Aimed Shot
/use [mod:shift] 13
/cast [mod:shift] Rapid Fire
/cast Aimed Shot
@Marksmanship PvP	Concussive Shot, then Arcane Shot	classicon_hunter	Slows a chaser, then the next press fires Arcane Shot, both instant so you can shoot while you kite. Auto Shot stays on. A new target or 12 sec starts over.	Concussive Shot and Arcane Shot learned; Improved Concussive Shot adds a stun chance
#showtooltip
/castsequence reset=target/12 Concussive Shot, Arcane Shot
/cast !Auto Shot
@Marksmanship PvP	Scatter Shot your focus	ability_golemstormbolt	Scatter Shot your focus without dropping your target, to stop a heal or peel someone off. With no focus set it hits your target.	Scatter Shot talent; a focus set with the focus key
#showtooltip Scatter Shot
/cast [@focus,harm,nodead][] Scatter Shot
@Survival PvP	Strider Kick on target or mouseover	ability_hunter_pet_tallstrider	Kicks your target and starts your swings, or kicks the enemy under your mouse with Shift, and speeds you up either way.	Strider Kick talent
#showtooltip Strider Kick
/startattack [nomod]
/cast [mod:shift,@mouseover,harm,nodead][] Strider Kick
@Survival PvP	Wing Clip with melee reactions	classicon_hunter	Queues Raptor Strike and slows your target with Wing Clip, or answers a parry with Counterattack (Shift) or a dodge with Mongoose Bite (Ctrl).	Counterattack talent for Shift
#showtooltip
/startattack
/cast Raptor Strike
/cast [mod:shift] Counterattack; [mod:ctrl] Mongoose Bite; Wing Clip
@Survival PvP	Counterattack on mouseover, Deterrence on Shift	ability_warrior_challange	Once Counterattack lights up after a parry, roots the enemy under your mouse, or your target, for 5 sec. Shift pops Deterrence first for 25% more parry.	Counterattack and Deterrence talents
#showtooltip Counterattack
/cast [mod:shift] Deterrence
/startattack
/cast [@mouseover,harm,nodead][] Counterattack
@Survival PvP	Wing Clip your mouseover in melee	ability_rogue_trip	Keeps swinging at your target with Raptor Strike queued and Wing Clips the second melee under your mouse. Improved Wing Clip gives each clip a chance to root.	Wing Clip learned; Improved Wing Clip talent for the root chance
#showtooltip Wing Clip
/startattack
/cast Raptor Strike
/cast [@mouseover,harm,nodead][] Wing Clip
@Survival PvP	Wing Clip, then Strider Kick	classicon_hunter	Slows your target by 60%, then the next press Strider Kicks for 30% run speed, to get back to range or to keep up with a runner. Resets after 8 sec.	Strider Kick talent; Wing Clip learned
#showtooltip
/castsequence reset=8 Wing Clip, Strider Kick
@Survival PvP	Strider Kick, then Freezing Trap	classicon_hunter	Kick the melee on you and run with the speed boost, then press again to drop Freezing Trap in their path. Your pet comes back so it won't break the ice.	Strider Kick talent; Freezing Trap learned
#showtooltip
/petpassive [@pettarget,harm]
/petfollow [@pettarget,harm]
/castsequence reset=8 Strider Kick, Freezing Trap
@Survival PvP	Counterattack, then Freezing Trap	classicon_hunter	Roots them for 5 sec once Counterattack lights up. Step back and press again to drop Freezing Trap between you, so they walk into it when the root ends.	Counterattack talent; Freezing Trap learned
#showtooltip
/petpassive [@pettarget,harm]
/petfollow [@pettarget,harm]
/castsequence reset=8 Counterattack, Freezing Trap
@Survival PvP	Lacerate on target or mouseover	ability_gouge	Puts the 21 sec bleed on your target, or on the rogue under your mouse, so its ticks can break them out of a Vanish.	Lacerate learned (level 30)
#showtooltip Lacerate
/startattack
/cast [@mouseover,harm,nodead][] Lacerate
@Survival PvP	Rapid Fire for melee bursts	ability_hunter_runningshot	Forever's Rapid Fire speeds up melee swings as well as shots, so this uses both trinkets and Rapid Fire, starts swinging and queues Raptor Strike.	Rapid Fire learned (level 26); be in melee range
#showtooltip Rapid Fire
/startattack
/use 13
/use 14
/cast Rapid Fire
/cast Raptor Strike
]=]

D.MAGE = [=[
@Class-wide	Counterspell without waiting on your cast	spell_frost_iceshock	Drops whatever you're casting and Counterspells your target right away.	Counterspell learned (24). It cancels your cast even when Counterspell is on cooldown.
#showtooltip Counterspell
/stopcasting
/cast Counterspell
@Class-wide	Polymorph the mouseover or your target	spell_nature_polymorph	Polymorphs the enemy under your cursor and leaves your target alone. With no enemy under the cursor it polymorphs your target.	Polymorph learned
#showtooltip Polymorph
/cast [@mouseover,harm,nodead][] Polymorph
@Class-wide	Polymorph your focus	spell_nature_polymorph	Sheep your focus and keep your kill target. With no focus set it sheeps the enemy under your cursor, then your target.	Polymorph learned; a focus set with the focus key
#showtooltip Polymorph
/cast [@focus,harm,nodead][@mouseover,harm,nodead][] Polymorph
@Class-wide	Moon, focus and Polymorph your target	spell_nature_polymorph	Marks your target with the moon, makes it your focus and starts Polymorph in one press. Re-sheep it later with your focus Polymorph key.	Polymorph learned. In a raid you need lead or assist to place marks
#showtooltip Polymorph
/tm [harm,nodead] !5
/focus [harm,nodead]
/cast [harm,nodead] Polymorph
@Class-wide	Arcane Intellect on a friend or yourself	spell_holy_magicalsentry	Buffs the friendly unit under your cursor, else your friendly target, else you. Hold Alt to buff yourself no matter what.	Arcane Intellect learned
#showtooltip Arcane Intellect
/cast [mod:alt,@player][@mouseover,help,nodead][help,nodead][@player] Arcane Intellect
@Class-wide	Dampen or Amplify Magic on a friend	spell_nature_abolishmagic	Dampen Magic on the friend under your cursor, your friendly target or yourself. Shift swaps to Amplify Magic.	Dampen Magic (12) and Amplify Magic (18) learned
#showtooltip [mod:shift] Amplify Magic; Dampen Magic
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Amplify Magic; [@mouseover,help,nodead][help,nodead][@player] Dampen Magic
@Class-wide	Remove Lesser Curse on a friend or yourself	spell_nature_removecurse	Decurses your mouseover, friendly target or you. Shift decurses you straight away.	Remove Lesser Curse learned (18). Forever's version also removes a Bane.
#showtooltip Remove Lesser Curse
/cast [mod:shift,@player][@mouseover,help,nodead][help,nodead][@player] Remove Lesser Curse
@Class-wide	Conjure water, or food with Shift	inv_drink_06	One button conjures your top rank of water. Hold Shift for food instead.	Conjure Water and Conjure Food learned
#showtooltip [mod:shift] Conjure Food; Conjure Water
/cast [mod:shift] Conjure Food; Conjure Water
@Class-wide	Use whichever mana gem you have	classicon_mage	Tries Mana Ruby, Citrine, Jade and Agate in that order. Press it when you need mana.	A conjured mana gem in your bags. The item names are the Classic ones.
#showtooltip
/use Mana Ruby
/use Mana Citrine
/use Mana Jade
/use Mana Agate
@Class-wide	Ice Armor, Mage Armor or Frost Armor	spell_frost_frostarmor02	Ice Armor by default, Shift for Mage Armor and Ctrl for Frost Armor. Only one armor can be up at a time.	Ice Armor (30) and Mage Armor (34). Frost Armor covers the levels before that.
#showtooltip [mod:shift] Mage Armor; [mod:ctrl] Frost Armor; Ice Armor
/cast [mod:shift] Mage Armor; [mod:ctrl] Frost Armor; Ice Armor
@Class-wide	Alliance teleports on one key	classicon_mage	Teleports you to Stormwind. Shift goes to Ironforge, Ctrl to Darnassus and Alt to Dalaran.	The teleport spells you want (20 and 30). Teleport: Dalaran is new in Forever and comes at 50.
#showtooltip
/cast [mod:shift] Teleport: Ironforge; [mod:ctrl] Teleport: Darnassus; [mod:alt] Teleport: Dalaran; Teleport: Stormwind
@Class-wide	Horde teleports on one key	classicon_mage	Teleports you to Orgrimmar. Shift goes to Undercity, Ctrl to Thunder Bluff and Alt to Dalaran.	The teleport spells you want (20 and 30). Teleport: Dalaran is new in Forever and comes at 50.
#showtooltip
/cast [mod:shift] Teleport: Undercity; [mod:ctrl] Teleport: Thunder Bluff; [mod:alt] Teleport: Dalaran; Teleport: Orgrimmar
@Class-wide	Alliance portals on one key	classicon_mage	Opens a portal to Stormwind. Shift makes it Ironforge and Ctrl makes it Darnassus.	The portal spells you want (40, and 50 for Darnassus)
#showtooltip
/cast [mod:shift] Portal: Ironforge; [mod:ctrl] Portal: Darnassus; Portal: Stormwind
@Class-wide	Horde portals on one key	classicon_mage	Opens a portal to Orgrimmar. Shift makes it Undercity and Ctrl makes it Thunder Bluff.	The portal spells you want (40, and 50 for Thunder Bluff)
#showtooltip
/cast [mod:shift] Portal: Undercity; [mod:ctrl] Portal: Thunder Bluff; Portal: Orgrimmar
@Class-wide	Slow Fall, Shift to cancel	spell_magic_featherfall	Dismount and cast Slow Fall on yourself. Hold Shift to remove the effect when you're back on the ground.	Slow Fall learned; a Light Feather
#showtooltip Slow Fall
/dismount [nomod:shift]
/cancelaura [mod:shift] Slow Fall
/cast [nomod:shift,@player] Slow Fall
@Class-wide	Intellect, Shift for Arcane Brilliance	classicon_mage	Buff one friend with Arcane Intellect, or hold Shift for Arcane Brilliance. Both choose your friendly mouseover, target or yourself.	Arcane Brilliance learned; Arcane Powder for the group buff
#showtooltip
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Arcane Brilliance; [@mouseover,help,nodead][help,nodead][@player] Arcane Intellect
@Class-wide	Set your focus, Ctrl to clear it	classicon_mage	Make whoever is under your cursor, or your target, your focus, so your focus Polymorph and Counterspell keys have something to aim at. Hold Ctrl to clear it.	No spell. Forever has a focus target, which Classic Era never had
/clearfocus [mod:ctrl]
/stopmacro [mod:ctrl]
/focus [@mouseover,exists,nodead][]
@Arcane	Protect Arcane Missiles channel	spell_nature_starfall	Repeated presses won't restart a channel you're already in.	Arcane Missiles learned
#showtooltip Arcane Missiles
/cast [nochanneling:Arcane Missiles] Arcane Missiles
@Arcane	Arcane Blast, with Missiles and Frostbolt on modifiers	spell_arcane_blast	Arcane Blast on the button, Shift for Arcane Missiles and Ctrl for a cheaper Frostbolt when the stack gets expensive. Nothing fires while you're channeling Missiles.	Arcane Blast talent
#showtooltip Arcane Blast
/cast [mod:shift,nochanneling:Arcane Missiles] Arcane Missiles; [mod:ctrl,nochanneling:Arcane Missiles] Frostbolt; [nochanneling:Arcane Missiles] Arcane Blast
@Arcane	Three Blasts, then Missiles	spell_arcane_blast	Each press moves along the sequence: three Arcane Blasts, then Arcane Missiles while the stacks last (18 seconds from the first Blast). It starts over after 10 seconds or a new target.	Arcane Blast talent and Arcane Missiles. Stop early if mana is short, because each stack adds 100% to Blast's cost.
#showtooltip Arcane Blast
/castsequence [nochanneling:Arcane Missiles] reset=10/target Arcane Blast, Arcane Blast, Arcane Blast, Arcane Missiles
@Arcane	Grab the nearest enemy and Arcane Blast	spell_arcane_blast	Clears a dead or friendly target, picks the nearest enemy if you have none, then opens with Arcane Blast.	Arcane Blast talent
#showtooltip Arcane Blast
/cleartarget [dead][help]
/targetenemy [noexists]
/cast [harm,nochanneling:Arcane Missiles] Arcane Blast
@Arcane	Trinkets and Arcane Power, then Blast	spell_arcane_blast	Pops both trinkets and Arcane Power, then starts an Arcane Blast. Arcane Power makes your spells cost 30% more mana for 15 sec.	Arcane Power and Arcane Blast talents
#showtooltip Arcane Blast
/use 13
/use 14
/cast Arcane Power
/cast [nochanneling:Arcane Missiles] Arcane Blast
@Arcane	Arcane Blast, with a mana gem on Shift	spell_arcane_blast	Arcane Blast on the button. Hold Shift to use a mana gem first; the gem is instant, so the cast still starts on the same press.	Arcane Blast talent and a conjured mana gem. The item names are the Classic ones.
#showtooltip Arcane Blast
/use [mod:shift] Mana Ruby
/use [mod:shift] Mana Citrine
/use [mod:shift] Mana Jade
/use [mod:shift] Mana Agate
/cast [nochanneling:Arcane Missiles] Arcane Blast
@Arcane	Arcane Explosion, rank 1 out of combat	spell_nature_wispsplode	Top rank once you're in a fight and rank 1 before it, so an opening pull costs less mana.	Arcane Explosion learned
#showtooltip Arcane Explosion
/cast [combat] Arcane Explosion; Arcane Explosion(Rank 1)
@Arcane	Conjure any mana gem on one key	classicon_mage	Conjures a Mana Ruby by default. Shift makes a Citrine, Ctrl a Jade and Alt an Agate.	Each gem spell learned: Agate at 28, Jade at 38, Citrine at 48 and Ruby at 58
#showtooltip
/cast [mod:shift] Conjure Mana Citrine; [mod:ctrl] Conjure Mana Jade; [mod:alt] Conjure Mana Agate; Conjure Mana Ruby
@Arcane	Wand that doesn't toggle off	classicon_mage	Starts your wand and keeps it going if you press the button again.	A wand equipped. Players report a live bug where a second press sometimes stops the wand anyway
#showtooltip Shoot
/cast !Shoot
@Arcane	Evocation, Shift to stop	spell_nature_purge	Start Evocation without cutting it short on repeated presses. Hold Shift to stop the channel when you need to move or cast something else.	Evocation learned
#showtooltip Evocation
/stopcasting [mod:shift]
/stopmacro [mod:shift]
/cast [nochanneling:Evocation] Evocation
@Fire	Fireball or Scorch	spell_fire_flamebolt	Hold Shift for Scorch when you need a shorter cast.	Scorch learned (22)
#showtooltip [mod:shift] Scorch; Fireball
/cast [mod:shift] Scorch; Fireball
@Fire	Immediate Fire Blast	spell_fire_fireball	Cancels your current cast for an instant Fire Blast.	Fire Blast learned; this cancels your current cast
#showtooltip Fire Blast
/stopcasting
/cast Fire Blast
@Fire	Grab the nearest enemy and Fireball	spell_fire_flamebolt	Clears a dead or friendly target, picks the nearest enemy if you have none, then casts Fireball at it.	Fireball learned
#showtooltip Fireball
/cleartarget [dead][help]
/targetenemy [noexists]
/cast [harm] Fireball
@Fire	Pyroblast to open, Fireball after	spell_fire_flamebolt	Out of combat the button casts Pyroblast as a long-range opener. Once you're in the fight it casts Fireball.	Pyroblast talent
#showtooltip [nocombat] Pyroblast; Fireball
/cast [nocombat] Pyroblast; Fireball
@Fire	Fireball, with Pyroblast and Fire Blast on modifiers	spell_fire_flamebolt	Fireball on the button. Shift casts Pyroblast once Heating Up has shortened it, and Ctrl casts an instant Fire Blast while you move.	Heating Up and Pyroblast talents
#showtooltip Fireball
/cast [mod:shift] Pyroblast; [mod:ctrl] Fire Blast; Fireball
@Fire	Trinkets and Combustion, then Fireball	spell_fire_sealoffire	Uses both trinkets, pops Combustion and starts a Fireball. Hold Shift for Scorch instead. Combustion lasts for three non-periodic Fire crits.	Combustion talent (40)
#showtooltip Combustion
/use 13
/use 14
/cast Combustion
/cast [mod:shift] Scorch; Fireball
@Fire	Flamestrike, rank 1 on Shift	spell_fire_selfdestruct	Casts your top Flamestrike, or rank 1 with Shift to save mana, then you click the ground. Forever allows only one active Flamestrike per mage.	Flamestrike learned
#showtooltip Flamestrike
/cast [mod:shift] Flamestrike(Rank 1); Flamestrike
@Fire	Flamestrike at your cursor	spell_fire_selfdestruct	Flamestrike starts casting at the spot under your cursor, with no targeting circle to click.	Flamestrike learned
#showtooltip Flamestrike
/cast [@cursor] Flamestrike
@Fire	Fireball, with Frostfire Bolt for kiting	spell_fire_flamebolt	Fireball on the button. Shift casts Frostfire Bolt, which slows the target by 40% and can help build Heating Up.	Frostfire Bolt, which the trainer teaches at 40; Heating Up talent for its Pyroblast benefit
#showtooltip Fireball
/cast [mod:shift] Frostfire Bolt; Fireball
@Fire	Immediate Blast Wave	spell_holy_excorcism_02	Cancels your current cast and blasts everything close, dazing it for 6 sec.	Blast Wave talent; this cancels your current cast
#showtooltip Blast Wave
/stopcasting
/cast Blast Wave
@Frost	Quick slow or full Frostbolt	spell_frost_frostbolt02	Hold Shift to cast rank 1 for a cheaper slow; press normally for your highest rank.	Frostbolt learned; rank syntax uses the English client
#showtooltip Frostbolt
/cast [mod:shift] Frostbolt(Rank 1); Frostbolt
@Frost	Immediate Frost Nova	spell_frost_frostnova	Cancels your current cast to freeze enemies in melee range.	Frost Nova learned; this cancels your current cast
#showtooltip Frost Nova
/stopcasting
/cast Frost Nova
@Frost	Grab the nearest enemy and Frostbolt	spell_frost_frostbolt02	Clears a dead or friendly target, picks the nearest enemy if you have none, then casts Frostbolt at it.	Frostbolt learned
#showtooltip Frostbolt
/cleartarget [dead][help]
/targetenemy [noexists]
/cast [harm] Frostbolt
@Frost	Frost Nova, then Ice Lance	spell_frost_frostnova	The first press freezes nearby enemies. A second press within 6 seconds throws Ice Lance at the frozen target. Give Ice Lance its own key too, since this one waits on Nova's cooldown.	Ice Lance talent; this cancels your current cast
#showtooltip Frost Nova
/stopcasting
/castsequence reset=6/target Frost Nova, Ice Lance
@Frost	Ice Lance, Fire Blast and Cone of Cold on one key	spell_frost_frostblast	Ice Lance on the button, or Fire Blast with Shift when the target isn't frozen; the two share an 8 sec cooldown. Ctrl casts a Cone of Cold slow.	Ice Lance talent; Cone of Cold learned (26). This cancels your current cast.
#showtooltip Ice Lance
/stopcasting
/cast [mod:shift] Fire Blast; [mod:ctrl] Cone of Cold; Ice Lance
@Frost	Blizzard, rank 1 on Shift	spell_frost_icestorm	Casts your top Blizzard, or rank 1 with Shift to save mana, then you click the ground.	Blizzard learned
#showtooltip Blizzard
/cast [mod:shift] Blizzard(Rank 1); Blizzard
@Frost	Blizzard at your cursor	spell_frost_icestorm	Blizzard starts where your cursor is the moment you press, with no targeting circle to click.	Blizzard learned
#showtooltip Blizzard
/cast [@cursor] Blizzard
@Frost	Frostbolt, with trinkets on Shift	spell_frost_frostbolt02	Frostbolt on the button. Hold Shift to use both trinkets as you cast.	Frostbolt learned
#showtooltip Frostbolt
/use [mod:shift] 13
/use [mod:shift] 14
/cast Frostbolt
@Frost	Ice Armor, then Arcane Intellect	classicon_mage	Press once for Ice Armor and again within 10 seconds for Arcane Intellect, both on yourself.	Ice Armor (30) and Arcane Intellect learned
#showtooltip
/castsequence [@player] reset=10 Ice Armor, Arcane Intellect
@Class-wide PvP	Counterspell your target, mouseover or a follow-up	spell_frost_iceshock	Cancels your cast and Ice Block, then Counterspells your target. Shift hits the mouseover and Ctrl starts a Frostbolt right after.	Counterspell learned (24). It cancels your cast even when Counterspell is on cooldown. Counterspell is off the global cooldown, so the Frostbolt line can follow it.
#showtooltip Counterspell
/stopcasting
/cancelaura Ice Block
/cast [mod:shift,@mouseover,harm,nodead][] Counterspell
/cast [mod:ctrl] Frostbolt
@Class-wide PvP	Polymorph the mouseover or target, rank 1 on Shift	spell_nature_polymorph	Cancels your cast and polymorphs the enemy under your cursor, or your target. Shift casts rank 1, which costs less mana and lasts a shorter time.	Polymorph learned
#showtooltip Polymorph
/stopcasting
/cast [mod:shift,@mouseover,harm,nodead][mod:shift,harm,nodead] Polymorph(Rank 1); [@mouseover,harm,nodead][harm,nodead] Polymorph
@Class-wide PvP	Sheep a second enemy and jump back	spell_nature_polymorph	Tab to a second enemy, press this to sheep it, and you're back on your first target right away.	Polymorph learned, and a previous target to return to
#showtooltip Polymorph
/stopcasting
/cast [harm,nodead] Polymorph
/targetlasttarget
@Class-wide PvP	Sheep them, then Evocation	classicon_mage	First press sheeps your target. The second starts Evocation while they wander, so you get your mana back in a long duel. A new target or 20 sec idle starts it over.	Polymorph and Evocation (20) learned. Any damage on the sheep wakes it, and Evocation has an 8 min cooldown.
#showtooltip
/castsequence reset=target/20 Polymorph, Evocation
@Class-wide PvP	Frost Nova, Cone of Cold and Blast Wave peel	spell_frost_frostnova	Dismounts, cancels your cast and Ice Block, then casts Frost Nova rank 1, which costs less and hits for far less (damage can break the freeze). Shift is Cone of Cold and Ctrl is Blast Wave.	Frost Nova learned; Cone of Cold (26); Blast Wave talent for Ctrl
#showtooltip Frost Nova
/stopcasting
/dismount
/cancelaura Ice Block
/cast [mod:shift] Cone of Cold; [mod:ctrl] Blast Wave; Frost Nova(Rank 1)
@Class-wide PvP	Blink, racial escape, trinkets and Free Action Potion	spell_arcane_blink	Dismounts, cancels your cast and Blinks. Shift uses your racial escape instead, Ctrl adds both trinkets to the Blink and Alt adds a Free Action Potion.	Blink learned (20). The racial lines only work for Humans (Will to Survive), Gnomes (Escape Artist) and Undead (Will of the Forsaken).
#showtooltip Blink
/stopcasting
/dismount
/use [mod:ctrl] 13
/use [mod:ctrl] 14
/use [mod:alt] Free Action Potion
/cast [mod:shift] Will to Survive
/cast [mod:shift] Escape Artist
/cast [mod:shift] Will of the Forsaken
/cast [nomod:shift] Blink
@Class-wide PvP	Frost Nova, then Blink on the next press	classicon_mage	First press drops your cast and freezes everything next to you. Turn away and press again to Blink clear. After 8 sec without a press it starts over on Nova.	Frost Nova and Blink (20) learned. The sequence waits on Nova's cooldown, so keep a plain Blink key as well.
#showtooltip
/stopcasting
/dismount
/castsequence reset=8 Frost Nova, Blink
@Class-wide PvP	Mana Shield, Ice Barrier and both Wards on one key	classicon_mage	Cancels your cast and shields up. Mana Shield on the button, Shift for Ice Barrier, Ctrl for Frost Ward and Alt for Fire Ward.	Mana Shield (20), Fire Ward (20), Frost Ward (22) and the Ice Barrier talent (40)
#showtooltip
/stopcasting
/cast [mod:shift] Ice Barrier; [mod:ctrl] Frost Ward; [mod:alt] Fire Ward; Mana Shield
@Class-wide PvP	Frostbolt the mouseover to slow it	spell_frost_frostbolt02	Frostbolts the enemy under your cursor, or your target if none is there. Shift casts rank 1, which is cheaper and gives a shorter slow.	Frostbolt learned
#showtooltip Frostbolt
/cast [mod:shift,@mouseover,harm,nodead][mod:shift] Frostbolt(Rank 1); [@mouseover,harm,nodead][] Frostbolt
@Class-wide PvP	Fire Blast or Ice Lance on the mouseover	spell_fire_fireball	Cancels your cast for an instant Fire Blast on the enemy under your cursor, or your target. Shift throws Ice Lance instead, the better hit on a frozen target. The two share an 8 sec cooldown.	Fire Blast learned; Ice Lance talent for Shift. This cancels your current cast.
#showtooltip Fire Blast
/stopcasting
/cast [mod:shift,@mouseover,harm,nodead][mod:shift] Ice Lance; [@mouseover,harm,nodead][] Fire Blast
@Class-wide PvP	Swap schools after a Counterspell lockout	spell_frost_frostbolt02	Frostbolt on the button. If an enemy Counterspell locks Frost, Shift casts Fireball and Ctrl casts Arcane Missiles.	Frostbolt, Fireball and Arcane Missiles learned
#showtooltip Frostbolt
/cast [mod:shift] Fireball; [mod:ctrl] Arcane Missiles; Frostbolt
@Class-wide PvP	Decurse a friend or Counterspell an enemy under the cursor	classicon_mage	Cancels your cast, then decurses the friend under your cursor or Counterspells the enemy there. With nothing under the cursor it uses your target. Shift decurses you.	Remove Lesser Curse (18) and Counterspell (24) learned. This cancels your current cast.
#showtooltip
/stopcasting
/cast [mod:shift,@player][@mouseover,help,nodead] Remove Lesser Curse; [@mouseover,harm,nodead] Counterspell; [help,nodead] Remove Lesser Curse; [harm,nodead] Counterspell
@Class-wide PvP	Trinkets on one key	classicon_mage	Uses your top trinket, Shift uses the bottom one and Ctrl uses both.	Trinkets equipped in both slots
#showtooltip
/use [nomod][mod:ctrl] 13
/use [mod:shift][mod:ctrl] 14
@Class-wide PvP	Trinkets and your racial burst on one key	classicon_mage	Uses both trinkets and Berserking, Blood Fury or Eureka!, whichever your race has. Press it just before your burst so everything lines up.	Trolls (Berserking), Orcs (Blood Fury) and Gnomes (Eureka!) get something from the racial lines. Other races only get the trinkets.
#showtooltip
/use 13
/use 14
/cast Berserking
/cast Blood Fury
/cast Eureka!
@Class-wide PvP	Counterspell your focus	spell_frost_iceshock	Stop your cast and Counterspell your focus, such as their healer, while you keep nuking your target. With no focus it interrupts your target.	Counterspell learned (level 24); a focus set with the focus key
#showtooltip Counterspell
/stopcasting
/cast [@focus,harm,nodead][] Counterspell
@Arcane PvP	Presence of Mind plus an instant spell	spell_nature_enchantarmor	Uses Presence of Mind and casts one spell instantly. Arcane Blast by default, Shift for Pyroblast, Ctrl for Polymorph and Alt for Frostbolt.	Presence of Mind talent. Arcane Blast and Pyroblast need their own talents; Polymorph and Frostbolt don't.
#showtooltip Presence of Mind
/stopcasting
/cast Presence of Mind
/cast [mod:shift] Pyroblast; [mod:ctrl] Polymorph; [mod:alt] Frostbolt; Arcane Blast
@Arcane PvP	Trinkets, Arcane Power and Presence of Mind burst	spell_fire_fireball02	Uses both trinkets, Arcane Power and Presence of Mind, then casts an instant Pyroblast. Hold Shift for Frostbolt if you don't have Pyroblast.	Arcane Power and Presence of Mind talents (Arcane), plus the Pyroblast talent (Fire) for the default cast
#showtooltip Pyroblast
/stopcasting
/use 13
/use 14
/cast Arcane Power
/cast Presence of Mind
/cast [mod:shift] Frostbolt; Pyroblast
@Arcane PvP	Counterspell, then an instant sheep	spell_nature_polymorph	Counterspells the enemy under your cursor, or your target, then uses Presence of Mind to sheep the same enemy instantly. Good on a healer mid-cast.	Presence of Mind talent and Counterspell (24). With Presence of Mind on cooldown the sheep is a normal cast. If you cut a cast you'd only just started, press again.
#showtooltip Polymorph
/stopcasting
/cast [@mouseover,harm,nodead][] Counterspell
/cast Presence of Mind
/cast [@mouseover,harm,nodead][] Polymorph
@Arcane PvP	Instant Arcane Wrath, with Arcane Power on Shift	ability_mage_netherwindpresence	Presence of Mind turns your next Arcane Wrath into an instant hit. Shift also fires both trinkets and Arcane Power. It hits hardest after a few Arcane Blasts.	Presence of Mind and Arcane Wrath (25) talents, plus Arcane Power for Shift. All three are in the Arcane tree.
#showtooltip Arcane Wrath
/stopcasting
/use [mod:shift] 13
/use [mod:shift] 14
/cast [mod:shift] Arcane Power
/cast Presence of Mind
/cast Arcane Wrath
@Arcane PvP	Counterspell, then Arcane Wrath inside the silence	spell_frost_iceshock	Counterspells your target and starts Arcane Wrath straight away. With both ranks of Improved Counterspell they're silenced for 4 sec, longer than Wrath's 3.5 sec cast.	Improved Counterspell and Arcane Wrath (25) talents; Counterspell (24). A silence doesn't stop melee interrupts such as Kick or Pummel.
#showtooltip Counterspell
/stopcasting
/cast Counterspell
/cast Arcane Wrath
@Arcane PvP	Mana Shield, with a mana gem on Shift	spell_shadow_detectlesserinvisibility	Cancels your cast and puts up Mana Shield. Hold Shift to use a mana gem first, since the shield drains mana with every hit it soaks.	Mana Shield (20), and a conjured gem for Shift. Arcane Shielding cuts the mana each point of damage costs by a third. The item names are the Classic ones.
#showtooltip Mana Shield
/stopcasting
/use [mod:shift] Mana Ruby
/use [mod:shift] Mana Citrine
/use [mod:shift] Mana Jade
/use [mod:shift] Mana Agate
/cast Mana Shield
@Arcane PvP	Arcane Missiles for a Missile Barrage proc	spell_nature_starfall	When Missile Barrage lights up, this drops your Fireball or Frostbolt and fires the quick, free Missiles at the enemy under your cursor, or your target. Mashing it won't restart the channel.	Missile Barrage talent. A cast you started less than 1.5 sec ago still holds the global cooldown, so the Missiles wait for it.
#showtooltip Arcane Missiles
/stopcasting [nochanneling:Arcane Missiles]
/cast [nochanneling:Arcane Missiles,@mouseover,harm,nodead][nochanneling:Arcane Missiles] Arcane Missiles
@Arcane PvP	Arcane Wrath to open, Arcane Blast after	spell_arcane_blast	Out of combat the button casts Arcane Wrath, your biggest Arcane hit, on someone who hasn't seen you yet. Once you're fighting it casts Arcane Blast.	Arcane Wrath (25) and Arcane Blast talents. Keep Wrath on its own key too, for its 6 sec cooldown mid-fight.
#showtooltip [nocombat] Arcane Wrath; Arcane Blast
/cast [nocombat] Arcane Wrath; Arcane Blast
@Fire PvP	Sheep, Pyroblast, then Fire Blast	classicon_mage	A 1v1 opener: press once to sheep your target, again to hard-cast Pyroblast on the sheep, and once more for Fire Blast as it lands. A new target or 20 sec idle starts it over.	Pyroblast talent. A sheep heals fast, so don't wait long before the Pyroblast. If Fire Blast is cooling down, the last step waits for it.
#showtooltip
/castsequence reset=target/20 Polymorph, Pyroblast, Fire Blast
@Fire PvP	Dismount into a Pyroblast opener with trinkets	spell_fire_fireball	Out of combat, one press takes you off your mount, fires both trinkets and starts Pyroblast on your target. Once you're fighting, the same key is Fire Blast.	Pyroblast talent; on-use trinkets for the trinket lines
#showtooltip [nocombat] Pyroblast; Fire Blast
/dismount
/use [nocombat] 13
/use [nocombat] 14
/cast [nocombat] Pyroblast; Fire Blast
@Fire PvP	Fire Blast, then a faster Pyroblast	classicon_mage	First press is Fire Blast, which adds a Heating Up stack when it hits (two on a crit), so the Pyroblast on the next press casts at least 25% faster. Hold Shift to add Combustion.	Heating Up and Pyroblast talents; Combustion (40) for Shift. While Fire Blast is cooling down the first press does nothing.
#showtooltip
/cast [mod:shift] Combustion
/castsequence reset=target/10 Fire Blast, Pyroblast
@Fire PvP	Frost Nova, then Pyroblast while they're rooted	classicon_mage	First press freezes everything next to you. Step out of melee range and press again to hard-cast Pyroblast before the freeze ends. It resets after 8 sec.	Pyroblast talent. Nova holds for up to 8 sec and a full Pyroblast takes 6, so Heating Up stacks give you room. It won't cancel a cast you're in the middle of.
#showtooltip
/castsequence reset=8 Frost Nova, Pyroblast
@Fire PvP	Blast Wave, then Blink	classicon_mage	First press drops your cast and Blast Waves everyone close, dazing them to half speed for 6 sec. Turn away and press again to Blink. Handy when Frost Nova is down.	Blast Wave talent (30) and Blink (20). The sequence waits on Blast Wave's cooldown and resets after 6 sec.
#showtooltip
/stopcasting
/dismount
/castsequence reset=6 Blast Wave, Blink
@Fire PvP	Frostfire Bolt the mouseover, rank 1 Frostbolt on Shift	ability_mage_frostfirebolt	Frostfire Bolts the enemy under your cursor, or your target, leaving a burn and a slow. Shift casts rank 1 Frostbolt instead, a 1.5 sec cast, when you need the slow sooner.	Frostfire Bolt, which the trainer teaches at 40. Frostfire Bolt crits also build Heating Up.
#showtooltip Frostfire Bolt
/cast [mod:shift,@mouseover,harm,nodead][mod:shift] Frostbolt(Rank 1); [@mouseover,harm,nodead][] Frostfire Bolt
@Frost PvP	Ice Block toggle with Cold Snap on Shift	spell_frost_frost	Casts Ice Block, and a second press drops it early. Shift casts Cold Snap to finish your Frost cooldowns, so the next press can Block again.	Ice Block and Cold Snap talents. While Ice Block is on cooldown, the second press only cancels the aura.
#showtooltip [mod:shift] Cold Snap; Ice Block
/stopcasting
/cancelaura Ice Block
/cast [mod:shift] Cold Snap; Ice Block
@Frost PvP	Frostbolt to slow, Cone of Cold when they close	spell_frost_frostbolt02	Frostbolts the enemy under your cursor, or your target. Shift casts rank 1, a 1.5 sec cast with a shorter slow. Ctrl drops your cast for Cone of Cold, which your Winter's Chill stacks make hit harder.	Cone of Cold (26) for Ctrl
#showtooltip Frostbolt
/stopcasting [mod:ctrl]
/cast [mod:ctrl] Cone of Cold; [mod:shift,@mouseover,harm,nodead][mod:shift] Frostbolt(Rank 1); [@mouseover,harm,nodead][] Frostbolt
@Frost PvP	Frost Nova, Frostbolt and Cone of Cold shatter	classicon_mage	Press once to freeze them and take a step back, then press for Frostbolt and again for Cone of Cold. Each gets Shatter's crit bonus while they stay frozen. A new target or 8 sec idle resets it.	Shatter talent for the crits; Cone of Cold (26). Damage can break Frost Nova early, and the Frostbolt's Winter's Chill stack adds to the Cone.
#showtooltip
/castsequence reset=target/8 Frost Nova, Frostbolt, Cone of Cold
@Frost PvP	Cold Snap into a second Frost Nova or Ice Barrier	classicon_mage	Drops your cast for Frost Nova. Once Nova or Ice Barrier is on cooldown, Shift uses Cold Snap and Novas again, and Ctrl uses Cold Snap and puts Ice Barrier back up.	Cold Snap talent; Ice Barrier talent (40) for Ctrl. Cold Snap has a 10 min cooldown and resets all your Frost spells, Ice Block included.
#showtooltip
/stopcasting
/cast [mod:shift][mod:ctrl] Cold Snap
/cast [mod:ctrl] Ice Barrier; Frost Nova
@Frost PvP	Leave Ice Block with Blink, Ice Barrier or Ice Lance	classicon_mage	Cancels Ice Block and Blinks away. Shift comes out with Ice Barrier instead, and Ctrl with an Ice Lance at your target. If only the Block drops, press again.	Ice Block talent; Ice Barrier (40) and Ice Lance talents for the modifiers. The spell after the cancel sometimes needs that second press.
#showtooltip
/cancelaura Ice Block
/cast [mod:shift] Ice Barrier; [mod:ctrl] Ice Lance; Blink
@Frost PvP	Frostbolt, then Ice Lance as it lands	classicon_mage	On a frozen target, press once for Frostbolt and again just before it lands for Ice Lance, so both hit while the freeze holds. A new target or 4 sec idle resets it.	Ice Lance talent. Frost Nova, Frostbite or Fingers of Frost gives you the freeze, and Ice Lance hits a frozen target much harder. Its 8 sec cooldown is shared with Fire Blast.
#showtooltip
/castsequence reset=target/4 Frostbolt, Ice Lance
@Frost PvP	Cone of Cold, then Blink	classicon_mage	First press drops your cast and Cones everyone in front of you. Turn away and press again to Blink while they're slowed. Use it when Frost Nova is on cooldown.	Cone of Cold (26) and Blink (20). The sequence waits on Cone of Cold's cooldown and resets after 6 sec.
#showtooltip
/stopcasting
/dismount
/castsequence reset=6 Cone of Cold, Blink
@Frost PvP	Leave Ice Block on its own key	spell_frost_frost	Drops Ice Block the moment you press it and can never put you into one by accident. Keep Ice Block itself on another key.	Ice Block talent
#showtooltip Ice Block
/cancelaura Ice Block
]=]

D.PALADIN = [=[
@Class-wide	Holy Strike and auto attack	spell_holy_crusaderstrike	Use Forever's baseline strike without leaving auto attack off.	Holy Strike learned
#showtooltip Holy Strike
/startattack
/cast Holy Strike
@Class-wide	Mouseover Blessing of Protection	spell_holy_sealofprotection	Protect a friendly mouseover, your friendly target, or whoever your enemy target is attacking. Hold Alt for Divine Protection on yourself. Both apply Forbearance.	Blessing of Protection learned; Divine Protection for Alt
#showtooltip [mod:alt] Divine Protection; Blessing of Protection
/cast [mod:alt] Divine Protection; [@mouseover,help,nodead][help,nodead][@targettarget,help,nodead] Blessing of Protection
@Class-wide	Blessings on one button	classicon_paladin	Blessing of Might on your mouseover, your friendly target or yourself. Hold Shift for Wisdom or Ctrl for Kings.	Blessing of Might, Wisdom and Kings learned. Blizzard confirms Kings is baseline, learned at level 20.
#showtooltip
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help][mod:shift,@player] Blessing of Wisdom; [mod:ctrl,@mouseover,help,nodead][mod:ctrl,help][mod:ctrl,@player] Blessing of Kings; [@mouseover,help,nodead][help][@player] Blessing of Might
@Class-wide	Greater Blessings on one button	classicon_paladin	Greater Blessing of Might on your mouseover, target or yourself, which blesses everyone of that class in the raid. Hold Shift for Wisdom or Ctrl for Kings.	Greater Blessing of Might (level 52), Wisdom (54) and Kings (60) learned
#showtooltip
/cast [mod:shift,@mouseover,help][mod:shift,help][mod:shift,@player] Greater Blessing of Wisdom; [mod:ctrl,@mouseover,help][mod:ctrl,help][mod:ctrl,@player] Greater Blessing of Kings; [@mouseover,help][help][@player] Greater Blessing of Might
@Class-wide	Auras on one button	spell_holy_devotionaura	Devotion Aura on a normal press. Hold Shift for Concentration Aura or Ctrl for Retribution Aura.	Devotion, Retribution and Concentration Aura learned (Concentration is level 22)
#showtooltip [mod:shift] Concentration Aura; [mod:ctrl] Retribution Aura; Devotion Aura
/cast [mod:shift] Concentration Aura; [mod:ctrl] Retribution Aura; Devotion Aura
@Class-wide	Resistance auras on one button	spell_fire_sealoffire	Fire Resistance Aura on a normal press. Hold Shift for Frost or Ctrl for Shadow when a fight calls for it. In Forever they reach the whole raid within 30 yards.	All three resistance auras learned (Fire is level 36)
#showtooltip [mod:shift] Frost Resistance Aura; [mod:ctrl] Shadow Resistance Aura; Fire Resistance Aura
/cast [mod:shift] Frost Resistance Aura; [mod:ctrl] Shadow Resistance Aura; Fire Resistance Aura
@Class-wide	Mouseover Lay on Hands	spell_holy_layonhands	Lay on Hands on your mouseover, then your friendly target, then yourself. It heals for your max health and drains the rest of your mana.	Lay on Hands learned (level 10); 20 minute cooldown
#showtooltip Lay on Hands
/cast [@mouseover,help,nodead][help,nodead][@player] Lay on Hands
@Class-wide	Divine Shield, and drop it early	spell_holy_divineintervention	Press to bubble. Press again to drop it once you're safe. The same press also cancels Divine Protection and Blessing of Protection, which stop you attacking.	Divine Shield learned (level 34)
#showtooltip Divine Shield
/cancelaura Divine Shield
/cancelaura Divine Protection
/cancelaura Blessing of Protection
/cast Divine Shield
@Class-wide	Mouseover Redemption	spell_holy_resurrection	Resurrect the dead player under your cursor, or your dead target. It's a 10 second cast and you can't use it in combat.	Redemption learned (level 12)
#showtooltip Redemption
/cast [@mouseover,help,dead][help,dead] Redemption
@Class-wide	Exorcism or Turn Undead	spell_holy_excorcism_02	Exorcism on an Undead or Demon target. Hold Shift for Turn Undead to send an Undead enemy running.	Exorcism (level 20) and Turn Undead (level 24) learned
#showtooltip [mod:shift] Turn Undead; Exorcism
/cast [mod:shift,harm,nodead] Turn Undead; [harm,nodead] Exorcism
@Class-wide	Set your focus, Ctrl to clear it	classicon_paladin	Make whoever is under your cursor, or your target, your focus, so your focus Hammer of Justice and Repentance keys have something to aim at. Hold Ctrl to clear it.	No spell. Forever has a focus target, which Classic Era never had
/clearfocus [mod:ctrl]
/stopmacro [mod:ctrl]
/focus [@mouseover,exists,nodead][]
@Class-wide	Mouseover Divine Intervention	spell_nature_timestop	Give your life to take the party member under your cursor, or your target, out of the fight for 3 min. Use it on a healer when a wipe is certain, so someone is left to resurrect.	Divine Intervention learned (level 30); a party member. It kills you, on a 1 hour cooldown
#showtooltip Divine Intervention
/cast [@mouseover,help,nodead][help,nodead] Divine Intervention
@Holy	Mouseover Holy Light	spell_holy_holybolt	Heal a friendly mouseover first, then your target, then yourself.	
#showtooltip Holy Light
/cast [@mouseover,help,nodead][help,nodead][@player] Holy Light
@Holy	Mouseover Flash of Light	spell_holy_flashheal	Keep your enemy target while healing a party frame under your cursor.	Flash of Light learned
#showtooltip Flash of Light
/cast [@mouseover,help,nodead][help,nodead][@player] Flash of Light
@Holy	Holy Light ranks on Shift and Ctrl	spell_holy_holybolt	Heal your mouseover or friendly target with your top rank, or a cheaper one with Shift (rank 7) or Ctrl (rank 5).	Holy Light ranks 5 and 7 learned (level 46); change the ranks to ones you have
#showtooltip Holy Light
/cast [mod:shift,@mouseover,help,nodead][mod:shift] Holy Light(Rank 7); [mod:ctrl,@mouseover,help,nodead][mod:ctrl] Holy Light(Rank 5); [@mouseover,help,nodead][] Holy Light
@Holy	Flash of Light ranks on Shift and Ctrl	spell_holy_flashheal	Top up your mouseover or friendly target with your top rank, or a cheaper one with Shift (rank 5) or Ctrl (rank 3).	Flash of Light ranks 3 and 5 learned (level 50); change the ranks to ones you have
#showtooltip Flash of Light
/cast [mod:shift,@mouseover,help,nodead][mod:shift] Flash of Light(Rank 5); [mod:ctrl,@mouseover,help,nodead][mod:ctrl] Flash of Light(Rank 3); [@mouseover,help,nodead][] Flash of Light
@Holy	Heal whoever the enemy is fighting	spell_holy_flashheal	With an enemy targeted, Flash of Light goes to your mouseover, then your friendly target, then whoever that enemy is attacking. Hold Shift for Holy Light.	Flash of Light learned
#showtooltip [mod:shift] Holy Light; Flash of Light
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@targettarget,help,nodead] Holy Light; [@mouseover,help,nodead][help,nodead][@targettarget,help,nodead] Flash of Light
@Holy	Holy Shock on a friend or an enemy	spell_holy_searinglight	Holy Shock your mouseover, then your target, then yourself. It heals an ally and damages an enemy. Hold Alt to shock yourself.	Holy Shock talent (it starts at level 30 in Forever)
#showtooltip Holy Shock
/cast [mod:alt,@player][@mouseover,exists,nodead][exists,nodead][@player] Holy Shock
@Holy	Light's Vigil, then Holy Shock	ability_paladin_judgementofthepure	Mark your friendly mouseover or target with Light's Vigil, then hold Shift and press to Holy Shock the same target for the bonus effect.	Light's Vigil and Holy Shock talents; the mark lasts 30 seconds, and since 2 November it only goes on friends
#showtooltip [mod:shift] Holy Shock; Light's Vigil
/cast [mod:shift,@mouseover,exists,nodead][mod:shift,exists,nodead] Holy Shock; [@mouseover,help,nodead][help,nodead][@player] Light's Vigil
@Holy	Divine Favor into a heal	spell_holy_holybolt	Pop Divine Favor and heal in one press so the heal is a sure critical. Holy Light by default, Flash of Light with Shift.	Divine Favor talent; 2 minute cooldown
#showtooltip [mod:shift] Flash of Light; Holy Light
/cast Divine Favor
/cast [mod:shift,@mouseover,help,nodead][mod:shift] Flash of Light; [@mouseover,help,nodead][help,nodead][@player] Holy Light
@Holy	Mouseover Purify	spell_holy_purify	Remove a disease and a poison from your mouseover, then your friendly target, then yourself.	Purify learned (level 8)
#showtooltip Purify
/cast [@mouseover,help,nodead][help,nodead][@player] Purify
@Holy	Mouseover Cleanse	spell_holy_renew	Cleanse a poison, a disease and a magic effect from your mouseover, then your friendly target, then yourself. Hold Alt to cleanse yourself.	Cleanse learned (level 42)
#showtooltip Cleanse
/cast [mod:alt,@player][@mouseover,help,nodead][help,nodead][@player] Cleanse
@Holy	Seal of Wisdom, Seal of Light or Judgement	spell_holy_righteousfury	Hold Shift for Seal of Wisdom or Ctrl for Seal of Light, then press normally to judge. Judgement no longer uses the Seal up, so you don't recast it.	Seal of Wisdom (level 38) or Seal of Light (level 30); Seal and Judgement are separate presses
#showtooltip [mod:shift] Seal of Wisdom; [mod:ctrl] Seal of Light; Judgement
/cast [mod:shift] Seal of Wisdom; [mod:ctrl] Seal of Light; Judgement
@Holy	Mouseover Oath of Light	spell_holy_greaterblessingoflight	Swear your Oath of Light on the friend under your cursor, usually the tank, or on your friendly target. It lasts 60 min and strengthens your Holy Light, Flash of Light and Holy Shock on them.	Oath of Light talent (Holy). Only one Oath can be up at a time
#showtooltip Oath of Light
/cast [@mouseover,help,nodead][help,nodead] Oath of Light
@Protection	Seal of Fury or Judgement	spell_holy_righteousfury	Hold Shift to apply Seal of Fury. A normal press judges, and with the Seal up that Judgement taunts your target for 3 seconds.	Seal of Fury learned (level 10); Seal and Judgement are separate presses
#showtooltip [mod:shift] Seal of Fury; Judgement
/cast [mod:shift] Seal of Fury; Judgement
@Protection	Consecration and Righteous Fury	spell_holy_innerfire	Hold Shift to turn on Righteous Fury before a pull. Press normally for Consecration.	Consecration and Righteous Fury learned
#showtooltip [mod:shift] Righteous Fury; Consecration
/cast [mod:shift] Righteous Fury; Consecration
@Protection	Holy Shield and Judgement	spell_holy_blessingofprotection	One press judges (Judgement is off the global cooldown) and raises Holy Shield.	Holy Shield talent; a shield equipped; a Seal up
#showtooltip Holy Shield
/startattack
/cast Judgement
/cast Holy Shield
@Protection	Hammer of the Righteous or Holy Strike	ability_paladin_hammeroftherighteous	Hammer of the Righteous hits your target and up to 3 nearby enemies on a 6 second cooldown. Hold Shift for Holy Strike.	Hammer of the Righteous (level 40) and Holy Strike learned
#showtooltip [mod:shift] Holy Strike; Hammer of the Righteous
/startattack
/cast [mod:shift] Holy Strike; Hammer of the Righteous
@Protection	Judgement or Swift Judgement	spell_holy_righteousfury	Press to judge. Hold Shift for Swift Judgement, which unleashes your Seal again on its own 1 minute cooldown, separate from Judgement's.	Swift Judgement talent, which now needs Templar's Bulwark; a Seal up
#showtooltip [mod:shift] Swift Judgement; Judgement
/cast [mod:shift] Swift Judgement; Judgement
@Protection	Templar's Bulwark or Divine Protection	ability_paladin_shieldofthetemplar	Templar's Bulwark puts an absorb equal to your max health on you for 8 seconds. Hold Shift for Divine Protection instead. Both apply Forbearance.	Templar's Bulwark talent; neither works while Forbearance is up
#showtooltip [mod:shift] Divine Protection; Templar's Bulwark
/cast [mod:shift] Divine Protection; Templar's Bulwark
@Protection	Righteous Fury on, Shift to drop it	spell_holy_sealoffury	Press to turn on Righteous Fury before a pull. Hold Shift to cancel it when you switch to damage or healing.	Righteous Fury learned (level 10)
#showtooltip Righteous Fury
/cast [nomod:shift] Righteous Fury
/stopmacro [nomod:shift]
/cancelaura Righteous Fury
@Protection	Judge the mob under your cursor	spell_holy_righteousfury	Judge your mouseover enemy, or your target if you aren't pointing at one. With Seal of Fury up, that Judgement taunts for 3 seconds.	Seal of Fury up; Judgement reaches 10 yards
#showtooltip Judgement
/cast [@mouseover,harm,nodead][harm,nodead] Judgement
@Protection	Blessing of Sacrifice on a party member	spell_holy_sealofsacrifice	Put Blessing of Sacrifice on your mouseover or friendly target so part of each hit lands on you. It only works on party members.	Blessing of Sacrifice learned (level 46)
#showtooltip Blessing of Sacrifice
/cast [@mouseover,help,nodead][help,nodead] Blessing of Sacrifice
@Protection	Seal of Fury, Righteousness or Justice	spell_holy_sealoffury	Seal of Fury by default. Shift picks Seal of Righteousness, and Ctrl picks Seal of Justice, whose Judgement stops the enemy fleeing.	Seal of Fury (level 10) and Seal of Justice (level 22) learned
#showtooltip [mod:shift] Seal of Righteousness; [mod:ctrl] Seal of Justice; Seal of Fury
/cast [mod:shift] Seal of Righteousness; [mod:ctrl] Seal of Justice; Seal of Fury
@Protection	Skull your target, Ctrl for cross	classicon_paladin	Marks the kill order before you pull: skull on your target, or the cross with Ctrl. Press it again on the same enemy to take the mark off.	A target. In a raid you need lead or assist to place marks
/tm [mod:ctrl] 7; 8
@Retribution	Seal of Command or Judgement	spell_holy_righteousfury	Hold Shift to apply Seal of Command, then press normally to judge. Judgement no longer uses the Seal up, so one Seal covers many Judgements.	Seal of Command talent; Seal and Judgement are separate presses
#showtooltip [mod:shift] Seal of Command; Judgement
/cast [mod:shift] Seal of Command; Judgement
@Retribution	Hammer of Wrath or Holy Strike	spell_holy_crusaderstrike	Hold Shift for the ranged finisher on a target at 20% health or less. A normal press uses Holy Strike.	Hammer of Wrath learned (level 44); Holy Strike learned
#showtooltip [mod:shift] Hammer of Wrath; Holy Strike
/startattack
/cast [mod:shift] Hammer of Wrath; Holy Strike
@Retribution	Judgement and Holy Strike	spell_holy_crusaderstrike	Judgement is off the global cooldown, so one press judges and Holy Strikes. With Sacred Arbiter, Holy Strike also refreshes every Judgement on the target, other Paladins' included.	A Seal up; Sacred Arbiter talent for the refresh
#showtooltip Holy Strike
/startattack
/cast Judgement
/cast Holy Strike
@Retribution	Swap Seals for Unsealed Wrath	classicon_paladin	Each press swaps between Seal of Command and Seal of Righteousness. Unsealed Wrath stores up to 3 copies of your Seal from your swings, and the first hit after a swap gives each copy its chance to go off.	Seal of Command and Unsealed Wrath talents (level 40); each swap costs a global cooldown
#showtooltip
/castsequence reset=combat Seal of Command, Seal of Righteousness
/startattack
@Retribution	Opener: Crusader, Judgement, Command	classicon_paladin	Three presses: Seal of the Crusader, Judgement, then Seal of Command. It starts over 10 seconds after your last press.	Seal of Command talent; if Judgement is on cooldown the sequence waits at that step
#showtooltip
/castsequence reset=10 Seal of the Crusader, Judgement, Seal of Command
/startattack
@Retribution	Judgement, or Consecration on Shift	spell_holy_righteousfury	Judge on a normal press with auto attack on. Hold Shift for Consecration when enemies are standing around you.	Consecration learned (level 20); a Seal up
#showtooltip [mod:shift] Consecration; Judgement
/startattack
/cast [mod:shift] Consecration; Judgement
@Retribution	Judgement, with trinkets on Shift	spell_holy_righteousfury	Judge on a normal press. Hold Shift to use both trinkets first, with Judgement right after.	On-use trinkets in both trinket slots
#showtooltip Judgement
/use [mod:shift] 13
/use [mod:shift] 14
/cast Judgement
@Retribution	Seal of Righteousness, Command or the Crusader	ability_thunderbolt	Seal of Righteousness by default. Shift picks Seal of Command, and Ctrl picks Seal of the Crusader.	Seal of the Crusader (level 6); Seal of Command needs its talent
#showtooltip [mod:shift] Seal of Command; [mod:ctrl] Seal of the Crusader; Seal of Righteousness
/cast [mod:shift] Seal of Command; [mod:ctrl] Seal of the Crusader; Seal of Righteousness
@Retribution	Exorcism with Judgement	spell_holy_excorcism_02	Request Exorcism and Judgement on your target. Exorcism still needs an Undead or Demon; Judgement needs an active seal and a target in range.	Exorcism and Judgement learned; a seal active for Judgement
#showtooltip Exorcism
/cast [harm,nodead] Exorcism
/cast [harm,nodead] Judgement
@Class-wide PvP	Hammer of Justice on target or mouseover	spell_holy_sealofmight	Drops your cast and your mount, then stuns your target. Hold Shift to stun the enemy under your cursor instead.	Hammer of Justice learned (level 8); it cancels a cast even if the stun is on cooldown
#showtooltip Hammer of Justice
/dismount
/stopcasting
/cast [mod:shift,@mouseover,harm,nodead][harm,nodead] Hammer of Justice
@Class-wide PvP	Blessing of Freedom on a friend or yourself	spell_holy_sealofvalor	Free your mouseover, then your friendly target, then yourself. Hold Alt to free yourself. It gives 10 seconds of immunity to movement impairing effects.	Blessing of Freedom learned (level 18)
#showtooltip Blessing of Freedom
/cast [mod:alt,@player][@mouseover,help,nodead][help,nodead][@player] Blessing of Freedom
@Class-wide PvP	Lay on Hands: you, or a friend with Shift or Ctrl	spell_holy_layonhands	Cancels your cast (even if Lay on Hands is on cooldown), then lays hands on you. Shift picks your friendly mouseover and Ctrl your friendly target.	Lay on Hands learned (level 10)
#showtooltip Lay on Hands
/stopcasting
/cast [mod:shift,@mouseover,help,nodead][mod:ctrl,help,nodead][@player] Lay on Hands
@Class-wide PvP	Hammer of Wrath on target or mouseover	ability_thunderclap	Finish an enemy at 20% health or less from range. Hold Shift to pick the one under your cursor.	Hammer of Wrath learned (level 44); the target must be at 20% health or less
#showtooltip Hammer of Wrath
/cast [mod:shift,@mouseover,harm,nodead][harm,nodead] Hammer of Wrath
@Class-wide PvP	Racial escape for Human, Dwarf or Undead	classicon_paladin	One button for whichever racial you have. Will to Survive removes stuns, Stoneform removes bleeds, poisons and diseases, and Will of the Forsaken removes charm, fear and sleep.	Human, Dwarf or Undead; the lines for the other races do nothing
#showtooltip
/cast Will to Survive
/cast Stoneform
/cast Will of the Forsaken
@Class-wide PvP	Target the nearest enemy and attack	classicon_paladin	Picks the nearest enemy if you don't have a live enemy target, then starts auto attack. Shift always jumps to the nearest enemy, and Alt goes back to your last enemy target.	
#showtooltip Attack
/targetlastenemy [mod:alt]
/targetenemy [mod:shift][noharm][dead]
/startattack [harm,nodead]
@Class-wide PvP	Trinket, then Freedom on yourself	spell_holy_sealofvalor	Uses the trinket in your first slot, then Blessing of Freedom on you. Hold Shift to skip the trinket.	An on-use trinket in your first trinket slot; Blessing of Freedom learned (level 18)
#showtooltip Blessing of Freedom
/use [nomod:shift] 13
/cast [@player] Blessing of Freedom
@Class-wide PvP	Assist a friend and attack	classicon_paladin	Takes your friendly target's target and starts attacking it. Hold Shift to assist the friend under your cursor instead.	
#showtooltip Attack
/assist [mod:shift,@mouseover,help,nodead][help,nodead]
/startattack [harm,nodead]
@Class-wide PvP	Divine Shield, then heal or bandage yourself	spell_holy_divineintervention	The first press bubbles you. Press again to heal yourself inside it: Holy Light by default, Flash of Light with Shift, or a bandage with Ctrl.	Divine Shield learned (level 34); put the bandage you carry in place of Heavy Runecloth Bandage
#showtooltip Divine Shield
/cast Divine Shield
/use [mod:ctrl,@player] Heavy Runecloth Bandage
/stopmacro [mod:ctrl]
/cast [mod:shift,@player] Flash of Light; [@player] Holy Light
@Class-wide PvP	Divine Shield, then your Hearthstone	spell_holy_divineintervention	The old escape. The first press bubbles you and the second starts your Hearthstone. From level 50 the bubble lasts 12 seconds, enough to cover the 10 second hearth if you press again right away.	Divine Shield learned (level 34; rank 2 at level 50); Hearthstone off cooldown
#showtooltip Divine Shield
/cast Divine Shield
/use Hearthstone
@Class-wide PvP	Cleanse party 1 or party 2	spell_holy_renew	Cleanse a party member without hovering their frame. Shift picks party 1 and Ctrl party 2. Without a modifier it goes to your mouseover, then your friendly target, then you.	Cleanse learned (level 42); party 1 and 2 follow the order of your party frames
#showtooltip Cleanse
/cast [mod:shift,@party1,help,nodead][mod:ctrl,@party2,help,nodead][@mouseover,help,nodead][help,nodead][@player] Cleanse
@Class-wide PvP	Blessing of Sacrifice on party 1 or party 2	spell_holy_sealofsacrifice	Sacrifice only lands on party members, so Shift puts it on party 1 and Ctrl on party 2. Without a modifier it goes to your mouseover or friendly target. Part of each hit they take moves to you.	Blessing of Sacrifice learned (level 46); party 1 and 2 follow the order of your party frames
#showtooltip Blessing of Sacrifice
/cast [mod:shift,@party1,help,nodead][mod:ctrl,@party2,help,nodead][@mouseover,help,nodead][help,nodead] Blessing of Sacrifice
@Class-wide PvP	Hammer of Justice on your focus	spell_holy_sealofmight	Stop your cast and stun your focus, such as a healer mid-cast, without leaving your target. It has a 10 yard range. With no focus it stuns your target.	Hammer of Justice learned (level 8); a focus set with the focus key
#showtooltip Hammer of Justice
/stopcasting
/cast [@focus,harm,nodead][harm,nodead] Hammer of Justice
@Holy PvP	Divine Favor into Holy Shock	spell_holy_searinglight	Pop Divine Favor and Holy Shock in one press so the shock is a sure critical. It heals your mouseover, target or yourself, and Shift sends it at an enemy.	Divine Favor and Holy Shock talents (Holy Shock starts at level 30 in Forever)
#showtooltip Holy Shock
/cast Divine Favor
/cast [mod:shift,@mouseover,harm,nodead][mod:shift,harm,nodead][@mouseover,help,nodead][help,nodead][@player] Holy Shock
@Holy PvP	Stop casting and Holy Shock yourself	spell_holy_searinglight	Cancels the heal you're casting and shocks you at once, for when someone jumps you mid-cast. Hold Shift to shock your friendly mouseover. It cancels the cast even if the shock is on cooldown.	Holy Shock talent (it starts at level 30 in Forever); 10 second cooldown
#showtooltip Holy Shock
/stopcasting
/cast [mod:shift,@mouseover,help,nodead][@player] Holy Shock
@Holy PvP	Judgement and Holy Shock on your enemy	spell_holy_searinglight	Judgement is off the global cooldown, so one press judges your enemy target and Holy Shocks it. Hold Shift to use your first trinket and Divine Favor too, which makes the shock a sure critical.	Holy Shock talent; a Seal up, and Judgement only reaches 10 yards; Divine Favor and an on-use trinket in your first slot for Shift
#showtooltip Holy Shock
/cast [mod:shift] Divine Favor
/use [mod:shift] 13
/cast [harm,nodead] Judgement
/cast [harm,nodead] Holy Shock
@Holy PvP	Holy Shock whoever your enemy is hitting	spell_holy_searinglight	Keep the enemy targeted and heal the friend they're attacking, with your friendly mouseover first. If they're hitting you, it heals you. Hold Shift to shock the enemy instead.	Holy Shock talent (it starts at level 30 in Forever)
#showtooltip Holy Shock
/cast [mod:shift,harm,nodead] Holy Shock; [@mouseover,help,nodead][help,nodead][@targettarget,help,nodead][@player] Holy Shock
@Holy PvP	Holy Shock party 1 or party 2	spell_holy_searinglight	Shock a party member without hovering their frame. Shift picks party 1 and Ctrl party 2. Without a modifier it goes to your mouseover, then your friendly target, then you.	Holy Shock talent; party 1 and 2 follow the order of your party frames
#showtooltip Holy Shock
/cast [mod:shift,@party1,help,nodead][mod:ctrl,@party2,help,nodead][@mouseover,help,nodead][help,nodead][@player] Holy Shock
@Holy PvP	Holy Shock, then a quicker Holy Light	classicon_paladin	The first press shocks your friendly mouseover, friendly target or you, and the next press casts Holy Light the same way. If the shock crits, Infusion of Light takes up to a second off it.	Holy Shock and Infusion of Light talents; while Holy Shock is on cooldown the sequence waits at that step
#showtooltip
/cast [mod:shift] Divine Favor
/castsequence [@mouseover,help,nodead][help,nodead][@player] reset=15 Holy Shock, Holy Light
@Holy PvP	Light's Vigil on yourself, then Holy Shock it	ability_paladin_judgementofthepure	Put Light's Vigil on yourself without dropping your enemy target. Then hold Shift to Holy Shock yourself, which heals your whole party and costs no Holy Shock cooldown.	Light's Vigil and Holy Shock talents; one Vigil per party at a time
#showtooltip [mod:shift] Holy Shock; Light's Vigil
/cast [mod:shift,@player] Holy Shock; [@player] Light's Vigil
@Protection PvP	Templar's Bulwark and Freedom on yourself	ability_paladin_shieldofthetemplar	An absorb and a slow breaker in one press, for carrying a flag or getting out of a fight. Bulwark is off the global cooldown, so Freedom follows straight away, even if Bulwark isn't ready.	Templar's Bulwark talent (applies Forbearance); Blessing of Freedom learned (level 18). Guardian's Favor stretches Freedom to up to 16 seconds.
#showtooltip Templar's Bulwark
/cast Templar's Bulwark
/cast [@player] Blessing of Freedom
@Protection PvP	Templar's Bulwark, then Hammer of Justice	spell_holy_sealofmight	Puts the absorb up and stuns your target in one press, since Bulwark is off the global cooldown. Hold Shift to stun your mouseover instead.	Templar's Bulwark talent (applies Forbearance); Hammer of Justice learned. Improved Hammer of Justice brings the stun back sooner.
#showtooltip Hammer of Justice
/cast Templar's Bulwark
/cast [mod:shift,@mouseover,harm,nodead][harm,nodead] Hammer of Justice
@Protection PvP	Templar's Bulwark, then heal yourself	ability_paladin_shieldofthetemplar	The absorb soaks the damage while you cast. Flash of Light on yourself by default, Holy Light with Shift, or Lay on Hands with Ctrl when it has to land now.	Templar's Bulwark talent (applies Forbearance); Lay on Hands empties your mana
#showtooltip Templar's Bulwark
/cast Templar's Bulwark
/cast [mod:shift,@player] Holy Light; [mod:ctrl,@player] Lay on Hands; [@player] Flash of Light
@Protection PvP	Store Reckoning charges, then let them go	classicon_paladin	Hold Shift to stop auto attack and raise Holy Shield, so the Reckoning charges from your blocks pile up instead of going out one by one. Press without a modifier to swing and spend them.	Reckoning and Holy Shield talents; a shield equipped; up to 4 charges. In Classic, changing target with auto attack on lost them.
#showtooltip [mod:shift] Holy Shield; Attack
/stopattack [mod:shift]
/cast [mod:shift] Holy Shield
/startattack [nomod:shift,harm,nodead]
@Protection PvP	Holy Strike with Righteous Fury on Shift	spell_holy_crusaderstrike	Holy Strike and keep swinging. With Iron Creed, Holy Strike cuts the damage you take by up to 6% for 6 seconds while Righteous Fury is on, so leave it on in PvP. Shift turns it on.	Iron Creed talent; Holy Strike learned; Righteous Fury learned (level 10)
#showtooltip [mod:shift] Righteous Fury; Holy Strike
/startattack [nomod:shift,harm,nodead]
/cast [mod:shift] Righteous Fury; Holy Strike
@Protection PvP	Hammer of Justice, then Seal of Justice	classicon_paladin	The first press stuns your target and starts your swings. Press again for Seal of Justice, so each hit has a chance to stun them for 2 more seconds as the Hammer wears off.	Hammer of Justice and Seal of Justice (level 22) learned; while Hammer of Justice is on cooldown the sequence waits at that step
#showtooltip
/startattack [harm,nodead]
/castsequence [harm,nodead] reset=20 Hammer of Justice, Seal of Justice
@Retribution PvP	Stun, then judge the stunned target	spell_holy_sealofmight	Hammer of Justice on a normal press, then hold Shift to judge while they're stunned. Seal of Command's Judgement hits roughly twice as hard on a stunned or incapacitated target.	Seal of Command up (Retribution talent); Hammer of Justice learned
#showtooltip [mod:shift] Judgement; Hammer of Justice
/cast [mod:shift,harm,nodead] Judgement; [harm,nodead] Hammer of Justice
@Retribution PvP	Repentance on target, mouseover or their target	spell_holy_prayerofhealing	Incapacitate a Humanoid for up to 6 seconds. Shift picks your mouseover, and Alt picks your target's target if it's an enemy.	Repentance talent; Humanoids only, and damage breaks it
#showtooltip Repentance
/cast [mod:shift,@mouseover,harm,nodead][mod:alt,@targettarget,harm,nodead][harm,nodead] Repentance
@Retribution PvP	Seal of Command, Justice, Light or Wisdom	ability_warrior_innerrage	Seal of Command by default. Shift picks Justice, which can stun on a hit. Ctrl picks Light and Alt picks Wisdom.	Seal of Command talent; Seal of Wisdom is level 38
#showtooltip [mod:shift] Seal of Justice; [mod:ctrl] Seal of Light; [mod:alt] Seal of Wisdom; Seal of Command
/cast [mod:shift] Seal of Justice; [mod:ctrl] Seal of Light; [mod:alt] Seal of Wisdom; Seal of Command
@Retribution PvP	Dismount, Seal of Command and attack	ability_warrior_innerrage	For when someone jumps you on the road: one press gets you off your mount, puts Seal of Command up and starts swinging at your target.	Seal of Command talent
#showtooltip Seal of Command
/dismount
/cast Seal of Command
/startattack [harm,nodead]
@Retribution PvP	Repentance, then judge for double damage	spell_holy_prayerofhealing	Repentance without a modifier, Judgement with Shift. Seal of Command's Judgement hits about twice as hard on an incapacitated target, just as on a stunned one, and the hit breaks Repentance.	Repentance and Seal of Command talents; Seal of Command up
#showtooltip [mod:shift] Judgement; Repentance
/cast [mod:shift,harm,nodead] Judgement; [harm,nodead] Repentance
@Retribution PvP	Repentance without breaking it, then heal	spell_holy_prayerofhealing	Stops your auto attack so your next swing doesn't wake them, then Repentance goes on your target. Hold Shift for Flash of Light or Ctrl for Holy Light on yourself while they're out.	Repentance talent; Humanoids only, and any damage breaks it, Consecration included
#showtooltip [mod:shift] Flash of Light; [mod:ctrl] Holy Light; Repentance
/stopattack [nomod]
/cast [mod:shift,@player] Flash of Light; [mod:ctrl,@player] Holy Light; [harm,nodead] Repentance
@Retribution PvP	Hammer of Justice, then Repentance	classicon_paladin	Chains your stun and Repentance on one target. The first press stops your swing and stuns them; press again just before the stun fades for Repentance. Use the time to heal or reset.	Repentance talent; Hammer of Justice learned; while Hammer of Justice is on cooldown the sequence waits at that step
#showtooltip
/stopattack
/castsequence [harm,nodead] reset=15 Hammer of Justice, Repentance
@Retribution PvP	Swap between Seal of Command and Justice	classicon_paladin	Each press swaps between Seal of Command and Seal of Justice. With Unsealed Wrath, the first hit after you swap off Justice gives each stored copy of it a chance to stun.	Seal of Command and Unsealed Wrath talents (level 40); Seal of Justice (level 22); each swap costs a global cooldown
#showtooltip
/castsequence reset=combat Seal of Command, Seal of Justice
/startattack
@Retribution PvP	Trinkets, Judgement and Hammer of Wrath	ability_thunderclap	Judgement is off the global cooldown, so one press judges and throws Hammer of Wrath at a target on 20% health or less. Hold Shift to use both trinkets first.	Hammer of Wrath (level 44), which five ranks of Champion of the Light make instant; a Seal up for Judgement; on-use trinkets for Shift
#showtooltip Hammer of Wrath
/use [mod:shift] 13
/use [mod:shift] 14
/cast [harm,nodead] Judgement
/cast [harm,nodead] Hammer of Wrath
@Retribution PvP	Repentance on your focus	spell_holy_prayerofhealing	Put your focus out of the fight with Repentance while you stay on your target. With no focus set it goes on your target, where your own hits would break it.	Repentance talent; Humanoids only, and damage breaks it; a focus set with the focus key
#showtooltip Repentance
/cast [@focus,harm,nodead][harm,nodead] Repentance
]=]

D.PRIEST = [=[
@Class-wide	Mouseover Dispel Magic	spell_holy_dispelmagic	Dispel a friendly or hostile mouseover, or your selected target.	Dispel Magic learned
#showtooltip Dispel Magic
/cast [@mouseover,exists,nodead][] Dispel Magic
@Class-wide	Mouseover Fortitude	spell_holy_wordfortitude	Buff a friendly unit under your cursor without retargeting.	
#showtooltip Power Word: Fortitude
/cast [@mouseover,help,nodead][help,nodead][@player] Power Word: Fortitude
@Class-wide	Mouseover Fear Ward	spell_holy_excorcism	Ward the friend under your cursor against Fear, or your target, or yourself if neither is a friend.	Fear Ward learned (level 20). Every Priest gets it in Forever, with a 3 min cooldown and a 3 min ward. In Classic it was a racial spell.
#showtooltip Fear Ward
/cast [@mouseover,help,nodead][help,nodead][@player] Fear Ward
@Class-wide	Mouseover Shackle Undead	spell_nature_slow	Shackle an undead enemy under your cursor, or your target, without switching what you're attacking.	Shackle Undead learned (level 20). Only one target can be shackled at a time.
#showtooltip Shackle Undead
/cast [@mouseover,harm,nodead][harm,nodead] Shackle Undead
@Class-wide	Shackle Undead on your focus	spell_nature_slow	Keep one undead shackled without leaving your heal or kill target. With no focus set it shackles your mouseover, then your target.	Shackle Undead learned (level 20); a focus set with the focus key
#showtooltip Shackle Undead
/cast [@focus,harm,nodead][@mouseover,harm,nodead][harm,nodead] Shackle Undead
@Class-wide	Wand that stays on	classicon_priest	Start wanding. Pressing it again keeps the wand firing instead of switching it off.	A wand equipped in the ranged slot. Players report a live bug where a second press sometimes stops the wand anyway
#showtooltip Shoot
/cast !Shoot
@Class-wide	Mouseover Resurrection	spell_holy_resurrection	Resurrect the dead player under your cursor, or your dead target.	Resurrection learned. It can't be cast in combat.
#showtooltip Resurrection
/cast [@mouseover,help,dead][help,dead] Resurrection
@Class-wide	Dismount and Levitate	spell_holy_layonhands	Get off your mount and Levitate yourself. Hold Shift to cancel Levitate.	Levitate learned (level 34). Mounting or taking damage ends it.
#showtooltip Levitate
/dismount
/cancelaura [mod:shift] Levitate
/cast [nomod] Levitate
@Class-wide	Self buffs in order	classicon_priest	Buff yourself one spell per press: Inner Fire, then Power Word: Fortitude, then Divine Spirit.	Divine Spirit learned (level 30). It's baseline in Forever, so it joins the Classic buff sequence. Drop it from the end until then.
#showtooltip
/castsequence [@player] reset=15 Inner Fire, Power Word: Fortitude, Divine Spirit
@Class-wide	Lesser Heal on friends, Smite on enemies	classicon_priest	Heal a friendly mouseover first. Otherwise, Smite a hostile target, heal a friendly target, or heal yourself with no valid target. Useful from level 1.	
#showtooltip
/cast [@mouseover,help,nodead] Lesser Heal; [harm,nodead] Smite; [help,nodead][@player] Lesser Heal
@Class-wide	Set your focus, Ctrl to clear it	classicon_priest	Make whoever is under your cursor, or your target, your focus, so your focus Shackle Undead and Silence keys have something to aim at. Hold Ctrl to clear it.	No spell. Forever has a focus target, which Classic Era never had
/clearfocus [mod:ctrl]
/stopmacro [mod:ctrl]
/focus [@mouseover,exists,nodead][]
@Discipline	Mouseover Power Word: Shield	spell_holy_powerwordshield	Shield a friendly mouseover, your target, or yourself.	Power Word: Shield learned
#showtooltip Power Word: Shield
/cast [@mouseover,help,nodead][help,nodead][@player] Power Word: Shield
@Discipline	Power Word: Shield with Shift and Alt	spell_holy_powerwordshield	Shield your mouseover, target or yourself. Shift shields your target's target, Alt shields you.	Power Word: Shield learned
#showtooltip Power Word: Shield
/cast [mod:alt,@player][mod:shift,@targettarget,help,nodead][@mouseover,help,nodead][help,nodead][@player] Power Word: Shield
@Discipline	Power Word: Shield, Rank 6 with Shift	spell_holy_powerwordshield	Shield your mouseover, target or yourself. Hold Shift for Rank 6 when a lighter, cheaper shield will do.	Power Word: Shield Rank 6 learned (level 36)
#showtooltip Power Word: Shield
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Power Word: Shield(Rank 6); [@mouseover,help,nodead][help,nodead][@player] Power Word: Shield
@Discipline	Penance for heals, Shift for damage	spell_holy_penance	Heal a friendly mouseover, target or yourself; hold Shift to damage your hostile target. Repeated presses let your current Penance channel finish.	Penance talent (Discipline). Rank 1 is level 30, with a 12 sec cooldown.
#showtooltip Penance
/stopmacro [channeling:Penance]
/cast [mod:shift,harm,nodead][@mouseover,help,nodead][help,nodead][@player] Penance
@Discipline	Inner Focus into Greater Heal	spell_holy_greaterheal	Pop Inner Focus and start a free Greater Heal on your mouseover, target or yourself.	Inner Focus talent and Greater Heal learned (level 40)
#showtooltip Greater Heal
/cast Inner Focus
/cast [@mouseover,help,nodead][help,nodead][@player] Greater Heal
@Discipline	Power Infusion on a friend or you	spell_holy_powerinfusion	Put Power Infusion on the friend under your cursor, then your target, then yourself. Alt always picks you.	Power Infusion talent (Discipline, level 40)
#showtooltip Power Infusion
/cast [mod:alt,@player][@mouseover,help,nodead][help,nodead][@player] Power Infusion
@Discipline	Mouseover Mana Burn	spell_shadow_manaburn	Burn another enemy's mana while keeping your selected target.	Mana Burn learned
#showtooltip Mana Burn
/cast [@mouseover,harm,nodead][] Mana Burn
@Discipline	Mouseover Contingency Plan	ability_priest_soulwarding	Ward a friend under your cursor, your target or yourself. When their Health drops below 35% they get a shield and a heal over time. Its shield and heal-over-time can coexist with Power Word: Shield and Renew.	Gnome Priest, level 20; one ward per target. Blizzard's 30 September guide gives a 5 min cooldown; the live client still shows 10 min.
#showtooltip Contingency Plan
/cast [@mouseover,help,nodead][help,nodead][@player] Contingency Plan
@Discipline	Divine Grace on a hurt friend	ability_priest_savinggrace	Heal a friend below half health right away and clear their Weakened Soul so you can shield them again.	Human Priest. Target below 50% Health; cannot target yourself. Blizzard's 30 September guide gives a 5 min cooldown; the live client still shows 10 min.
#showtooltip Divine Grace
/cast [@mouseover,help,nodead][help,nodead] Divine Grace
@Discipline	Mouseover Divine Spirit	spell_holy_divinespirit	Buff the friend under your cursor with Divine Spirit, or your target, or yourself.	Divine Spirit learned (level 30). Every Priest gets it in Forever. In Classic it was a Discipline talent.
#showtooltip Divine Spirit
/cast [@mouseover,help,nodead][help,nodead][@player] Divine Spirit
@Discipline	Divine Spirit, Ctrl for Prayer of Spirit	spell_holy_divinespirit	Divine Spirit on your mouseover, target or yourself. Hold Ctrl for Prayer of Spirit, which covers your whole party and raid for 1 hour.	Prayer of Spirit learned (level 60) for Ctrl
#showtooltip [mod:ctrl] Prayer of Spirit; Divine Spirit
/cast [mod:ctrl] Prayer of Spirit; [@mouseover,help,nodead][help,nodead][@player] Divine Spirit
@Discipline	Mouseover Prayer of Fortitude	spell_holy_prayeroffortitude	Cast Prayer of Fortitude on the friend under your cursor, your target or yourself.	Prayer of Fortitude learned (level 48). Forever's tooltip covers all party and raid members, where Classic's covered the target's party.
#showtooltip Prayer of Fortitude
/cast [@mouseover,help,nodead][help,nodead][@player] Prayer of Fortitude
@Holy	Mouseover Flash Heal	spell_holy_flashheal	Heal a party frame under your cursor, then your target, then yourself.	Flash Heal learned
#showtooltip Flash Heal
/cast [@mouseover,help,nodead][help,nodead][@player] Flash Heal
@Holy	Holy Fire or Smite	spell_holy_searinglight	Hold Shift for Smite; press normally for Holy Fire.	Holy Fire learned
#showtooltip [mod:shift] Smite; Holy Fire
/cast [mod:shift] Smite; Holy Fire
@Holy	Greater Heal, Rank 1 with Shift	spell_holy_greaterheal	Greater Heal your mouseover, target or yourself. Hold Shift for Rank 1 when the damage is small.	Greater Heal learned (level 40)
#showtooltip Greater Heal
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Greater Heal(Rank 1); [@mouseover,help,nodead][help,nodead][@player] Greater Heal
@Holy	Mouseover Renew, Rank 5 with Shift	spell_holy_renew	Renew your mouseover, target or yourself. Hold Shift for Rank 5 to save Mana. Blizzard confirms Renew from different Priests can stay active on the same target.	Renew learned. Rank 5 comes at level 32.
#showtooltip Renew
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Renew(Rank 5); [@mouseover,help,nodead][help,nodead][@player] Renew
@Holy	Prayer of Healing on a chosen group	spell_holy_prayerofhealing02	Cast Prayer of Healing on the friend under your cursor to heal their party, including pets, so you pick which party gets it.	Prayer of Healing learned (level 30). Blizzard confirms it heals the target's party, including pets; the client lists a 40 yard radius. Classic healed your own party.
#showtooltip Prayer of Healing
/cast [@mouseover,help,nodead][help,nodead][@player] Prayer of Healing
@Holy	Mouseover Prayer of Mending	spell_holy_prayerofmendingtga	Put Prayer of Mending on your mouseover, target or yourself. Damage or non-periodic healing triggers its heal and a jump to a nearby party or raid member.	Prayer of Mending talent (Holy); rank 1 is level 40 in the client, with a 10 sec cooldown. Blizzard describes five heals and one active application per target; the tooltip says five jumps and one target per caster. We haven't tested those limits in game.
#showtooltip Prayer of Mending
/cast [@mouseover,help,nodead][help,nodead][@player] Prayer of Mending
@Holy	Abolish Disease, Cure Disease with Shift	spell_nature_nullifydisease	Abolish Disease on your mouseover, target or yourself. Hold Shift for a one-off Cure Disease.	Abolish Disease learned (level 32). Before that, use a Cure Disease macro on its own.
#showtooltip Abolish Disease
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Cure Disease; [@mouseover,help,nodead][help,nodead][@player] Abolish Disease
@Holy	Holy Fire pull, then wand	spell_holy_searinglight	Open with Holy Fire on the first press, then press again to start wanding.	Holy Fire learned and a wand equipped
#showtooltip Holy Fire
/castsequence reset=target/combat Holy Fire, !Shoot
@Holy	Alternate two heals for Litany of Light	spell_holy_flashheal	Alternate Flash Heal and Greater Heal on one button so each cast differs from the last, which is what Litany of Light rewards.	Litany of Light talent (Holy) and Greater Heal learned (level 40). The sequence starts over after 4 seconds without a press.
#showtooltip Flash Heal
/castsequence [@mouseover,help,nodead][help,nodead][@player] reset=4 Flash Heal, Greater Heal
@Holy	Smite your tank's target	spell_holy_holysmite	Smite your hostile target, or the enemy your friendly target is attacking. Leave your tank selected while dealing damage between heals; it won't interrupt a channel.	
#showtooltip Smite
/stopmacro [channeling]
/cast [harm,nodead][@targettarget,harm,nodead] Smite
@Shadow	Mouseover Shadow Word: Pain	spell_shadow_shadowwordpain	Apply your damage-over-time spell to a mouseover without switching target.	
#showtooltip Shadow Word: Pain
/cast [@mouseover,harm,nodead][] Shadow Word: Pain
@Shadow	Mouseover Shadow Word: Death	spell_shadow_demonicfortitude	Use Forever's finisher on a mouseover or your target. If it hits and fails to kill, you take 30% of your max health as damage.	Shadow Word: Death learned
#showtooltip Shadow Word: Death
/cast [@mouseover,harm,nodead][] Shadow Word: Death
@Shadow	Shadowform on, Shift to drop it	spell_shadow_shadowform	Enter Shadowform when you're not in it. Hold Shift to drop it.	Shadowform talent (Shadow, level 40). Classic macros count Shadowform as form 1. We haven't checked that in Forever's client.
#showtooltip Shadowform
/cancelaura [mod:shift] Shadowform
/cast [nomod,noform:1] Shadowform
@Shadow	Drop Shadowform and Flash Heal	spell_holy_flashheal	Drop Shadowform and Flash Heal your mouseover, target or yourself in one press. Recast Shadowform afterwards.	Shadowform talent and Flash Heal learned. Forever blocks healing spells while you're in Shadowform.
#showtooltip Flash Heal
/cancelaura Shadowform
/cast [@mouseover,help,nodead][help,nodead][@player] Flash Heal
@Shadow	Mind Flay that won't restart	spell_shadow_siphonmana	Spam Mind Flay without restarting the channel every time you press it.	Mind Flay talent (Shadow, level 20)
#showtooltip Mind Flay
/cast [nochanneling:Mind Flay] Mind Flay
@Shadow	Mind Blast, Shift for Mind Flay	spell_shadow_unholyfrenzy	Press for Mind Blast, which waits for a Mind Flay channel to finish instead of cutting its last tick. Hold Shift for Mind Flay, which won't restart while you're channeling it.	Mind Flay talent (Shadow, level 20)
#showtooltip [mod:shift] Mind Flay; Mind Blast
/cast [mod:shift,nochanneling:Mind Flay] Mind Flay; [nomod,nochanneling:Mind Flay] Mind Blast
@Shadow	Mouseover Devouring Plague	spell_shadow_blackplague	Put Devouring Plague on your mouseover or target. The damage it does heals you.	Devouring Plague learned (level 20). Every Priest gets it in Forever, with a 24 sec cooldown since 15 October. In Classic it was an Undead racial spell with a 3 min cooldown.
#showtooltip Devouring Plague
/cast [@mouseover,harm,nodead][harm,nodead] Devouring Plague
@Shadow	Mouseover Vampiric Embrace	spell_shadow_unsummonbuilding	Afflict your mouseover or target so your Shadow damage heals your party.	Vampiric Embrace talent (Shadow), a 16-point talent you can take at 25. It lasts 30 sec with a 30 sec cooldown since 15 October, so you can keep it up. Classic's lasted 1 min with a 10 sec cooldown.
#showtooltip Vampiric Embrace
/cast [@mouseover,harm,nodead][harm,nodead] Vampiric Embrace
@Shadow	Mouseover Starshards	spell_arcane_starfire	Rain Starshards on your mouseover or target.	Night Elf Priest. Starshards is a Night Elf racial spell. It has a 30 sec cooldown in Forever, and Classic's had none.
#showtooltip Starshards
/cast [@mouseover,harm,nodead][harm,nodead] Starshards
@Shadow	Shadow Word: Pain, then wand	spell_shadow_shadowwordpain	The first press applies Shadow Word: Pain. Each press after that starts or keeps up the wand.	A wand equipped in the ranged slot
#showtooltip Shadow Word: Pain
/castsequence reset=target/combat Shadow Word: Pain, !Shoot
@Class-wide PvP	Psychic Scream, Shift for Fade	spell_shadow_psychicscream	Cancel your current cast, then Psychic Scream the enemies around you. Hold Shift for Fade instead. Blizzard's 30 September guide says Fade's threat reduction is doubled.	
#showtooltip [mod:shift] Fade; Psychic Scream
/stopcasting
/cast [mod:shift] Fade; Psychic Scream
@Class-wide PvP	Mind Control, Shift for Shackle Undead	spell_shadow_shadowworddominate	Mind Control the enemy under your cursor, or your target. Hold Shift to Shackle Undead instead.	Mind Control learned (level 30). Rank 3 works on humanoids up to level 62. Shackle Undead learned for Shift.
#showtooltip [mod:shift] Shackle Undead; Mind Control
/cast [mod:shift,@mouseover,harm,nodead][mod:shift,harm,nodead] Shackle Undead; [@mouseover,harm,nodead][harm,nodead] Mind Control
@Class-wide PvP	Dispel Magic on four aims	spell_holy_dispelmagic	One Dispel Magic button: target by default, mouseover with Shift, you with Ctrl, your target's target with Alt.	Dispel Magic learned
#showtooltip Dispel Magic
/cast [mod:ctrl,@player][mod:shift,@mouseover,exists,nodead][mod:alt,@targettarget,help,nodead][] Dispel Magic
@Class-wide PvP	Trinket and shield	spell_holy_powerwordshield	Cancel your cast, use your top trinket and shield yourself. Hold Shift to shield your mouseover ally with no trinket.	An on-use trinket in the top trinket slot. Weakened Soul stops a second shield on the same target.
#showtooltip Power Word: Shield
/stopcasting
/use [nomod] 13
/cast [mod:shift,@mouseover,help,nodead][@player] Power Word: Shield
@Class-wide PvP	Shield party 1 or 2, or your enemy's target	spell_holy_powerwordshield	Shield your friendly mouseover or target. With an enemy targeted, it shields the friend that enemy has targeted, or you. Shift shields party member 1 and Ctrl party member 2.	Power Word: Shield learned. Weakened Soul stops a second shield on the same target for 15 sec.
#showtooltip Power Word: Shield
/cast [mod:shift,@party1][mod:ctrl,@party2][@mouseover,help,nodead][help,nodead][@targettarget,help,nodead][@player] Power Word: Shield
@Class-wide PvP	Stop and Flash Heal	spell_holy_flashheal	Cancel your cast and Flash Heal your mouseover, target or yourself. Hold Shift to heal yourself.	Flash Heal learned
#showtooltip Flash Heal
/stopcasting
/cast [mod:shift,@player][@mouseover,help,nodead][help,nodead][@player] Flash Heal
@Class-wide PvP	Shadow Word: Pain, Shift for Devouring Plague	spell_shadow_shadowwordpain	Shadow Word: Pain on your mouseover or target. Hold Shift for Devouring Plague on the same aim.	Devouring Plague learned (level 20). Every Priest gets it in Forever, with a 24 sec cooldown.
#showtooltip Shadow Word: Pain
/cast [mod:shift,@mouseover,harm,nodead][mod:shift,harm,nodead] Devouring Plague; [@mouseover,harm,nodead][harm,nodead] Shadow Word: Pain
@Class-wide PvP	Nearest enemy, then Shadow Word: Pain	spell_shadow_shadowwordpain	Pick up the nearest enemy if you have no living hostile target, then put Shadow Word: Pain on it.	
#showtooltip Shadow Word: Pain
/targetenemy [noharm][dead]
/cast Shadow Word: Pain
@Class-wide PvP	Shadow Word: Pain Rank 1 on stealthers	spell_shadow_shadowwordpain	Put a cheap Rank 1 Shadow Word: Pain on your hostile mouseover or target. Its ticks break Stealth, so a Rogue or Druid has a hard time slipping away while it's up.	Shadow Word: Pain learned. Rank 1 costs 25 Mana and lasts 18 sec. It won't replace a higher rank of your own that's already on the target.
#showtooltip Shadow Word: Pain
/cast [@mouseover,harm,nodead][harm,nodead] Shadow Word: Pain(Rank 1)
@Class-wide PvP	Shadow Protection, Shift for the group	spell_shadow_antishadow	Give Shadow resistance to your mouseover, target or yourself. Hold Shift for Prayer of Shadow Protection.	Shadow Protection learned (level 30). Prayer of Shadow Protection comes at level 56, and Forever's tooltip covers all party and raid members.
#showtooltip Shadow Protection
/cast [mod:shift,@player] Prayer of Shadow Protection; [@mouseover,help,nodead][help,nodead][@player] Shadow Protection
@Class-wide PvP	Hex of Weakness on target or mouseover	spell_shadow_fingerofdeath	Put Hex of Weakness on your target, which lowers its melee attack power and the healing it receives. Hold Shift for your mouseover.	Troll Priest. Hex of Weakness is a Troll racial spell. Forever's cuts melee attack power. Classic's cut damage. Blizzard's September 30 overview calls it unchanged; the saved client and Classic descriptions differ.
#showtooltip Hex of Weakness
/cast [mod:shift,@mouseover,harm,nodead][harm,nodead] Hex of Weakness
@Class-wide PvP	Chastise target or mouseover	spell_holy_chastise	Chastise your target to immobilize them for 2 seconds. Hold Shift for your mouseover.	Dwarf Priest. Chastise is a Dwarf racial spell in Forever (2 min cooldown, 20 yards). It only works on Humanoids.
#showtooltip Chastise
/cast [mod:shift,@mouseover,harm,nodead][harm,nodead] Chastise
@Class-wide PvP	Stop and Confounding Flash	ability_paladin_blindinglight2	Cancel your cast and confuse every enemy within 8 yards for 3 seconds. Any damage breaks it.	Gnome Priest. Confounding Flash is a Gnome racial spell (level 10, 0.5 sec cast, 2 min cooldown).
#showtooltip Confounding Flash
/stopcasting
/cast Confounding Flash
@Class-wide PvP	Desperate Prayer, Shift for a shield	spell_holy_restoration	Cancel your cast and use Desperate Prayer. Hold Shift to shield yourself instead.	Dwarf Priest. Desperate Prayer is a Dwarf racial spell in Forever (10 min cooldown). Humans get Divine Grace instead.
#showtooltip [mod:shift] Power Word: Shield; Desperate Prayer
/stopcasting
/cast [mod:shift,@player] Power Word: Shield; Desperate Prayer
@Class-wide PvP	Stop and Feedback	spell_shadow_ritualofsacrifice	Cancel your cast and raise Feedback. For 15 sec, every spell that hits you burns some of the caster's Mana and deals them Shadow damage for each point burned.	Human Priest. Feedback is a Human racial spell in Forever (level 20, 3 min cooldown). Rank 1 burns 18 Mana per spell.
#showtooltip Feedback
/stopcasting
/cast Feedback
@Class-wide PvP	Elune's Grace, Shift for a shield	spell_holy_elunesgrace	Cancel your cast and use Elune's Grace when a melee player or Hunter turns on you. Hold Shift to shield yourself instead.	Night Elf Priest. Elune's Grace is a Night Elf racial spell (level 20, 5 min cooldown). Forever's makes melee and ranged attacks 50% less likely to hit you for 15 sec or until three miss. Classic's cut ranged damage and added dodge.
#showtooltip [mod:shift] Power Word: Shield; Elune's Grace
/stopcasting
/cast [mod:shift,@player] Power Word: Shield; Elune's Grace
@Discipline PvP	Stop, Inner Focus and Flash Heal	spell_holy_flashheal	Cancel your cast, pop Inner Focus and Flash Heal your mouseover, friendly target, your enemy's target or yourself. Shift heals you. With Inner Focus on cooldown you still get the heal.	Inner Focus talent (Discipline, 3 min cooldown) and Flash Heal learned (level 20)
#showtooltip Flash Heal
/stopcasting
/cast Inner Focus
/cast [mod:shift,@player][@mouseover,help,nodead][help,nodead][@targettarget,help,nodead][@player] Flash Heal
@Discipline PvP	Shield, Shift to Flash Heal the same friend	classicon_priest	Shield your mouseover, friendly target or yourself. Hold Shift to Flash Heal the same friend while Weakened Soul is on them, which Renewed Hope rewards with more crit and a shorter Weakened Soul.	Renewed Hope talent (Discipline) for the bonus; the macro works without it. Flash Heal learned (level 20).
#showtooltip
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Flash Heal; [@mouseover,help,nodead][help,nodead][@player] Power Word: Shield
@Discipline PvP	Inner Focus into Penance	spell_holy_penance	Pop Inner Focus and Penance your mouseover, friendly target, your enemy's target or yourself for free. Shift aims it at your hostile target. Pressing again lets a running Penance finish.	Inner Focus and Penance talents (Discipline). Penance rank 1 is level 30, with a 12 sec cooldown.
#showtooltip Penance
/stopmacro [channeling:Penance]
/cast Inner Focus
/cast [mod:shift,harm,nodead][@mouseover,help,nodead][help,nodead][@targettarget,help,nodead][@player] Penance
@Discipline PvP	Penance an enemy, Shift to heal its target	spell_holy_penance	Penance your hostile mouseover or target. Hold Shift to heal the friend your targeted enemy is after instead, without switching off it. Pressing again lets a running Penance finish.	Penance talent (Discipline). Rank 1 is level 30, with a 12 sec cooldown.
#showtooltip Penance
/stopmacro [channeling:Penance]
/cast [mod:shift,@targettarget,help,nodead][nomod,@mouseover,harm,nodead][nomod,harm,nodead] Penance
@Discipline PvP	Power Infusion on party 1 or 2	spell_holy_powerinfusion	Infuse your friendly mouseover or target. Shift infuses party member 1, Ctrl party member 2 and Alt yourself, so you can hand it to your caster without retargeting.	Power Infusion talent (Discipline, level 40). It has a 3 min cooldown.
#showtooltip Power Infusion
/cast [mod:shift,@party1][mod:ctrl,@party2][mod:alt,@player][@mouseover,help,nodead][help,nodead][@player] Power Infusion
@Discipline PvP	Inner Focus into Mana Burn	spell_shadow_manaburn	Pop Inner Focus so your next Mana Burn costs nothing, then start it on your hostile mouseover or target. With no enemy to burn, Inner Focus waits for your next spell.	Inner Focus talent (Discipline) and Mana Burn learned (level 24). Improved Mana Burn (Discipline) cuts its 3 sec cast by up to 1 sec.
#showtooltip Mana Burn
/cast Inner Focus
/cast [@mouseover,harm,nodead][harm,nodead] Mana Burn
@Discipline PvP	Inner Focus into Mind Blast	spell_shadow_unholyfrenzy	Pop Inner Focus and Mind Blast your hostile mouseover or target, for a free Mind Blast with a better chance to crit. A good opener on a caster.	Inner Focus talent (Discipline, 3 min cooldown). Mind Blast learned (level 10).
#showtooltip Mind Blast
/cast Inner Focus
/cast [@mouseover,harm,nodead][harm,nodead] Mind Blast
@Holy PvP	Holy Nova Rank 1 sweep, Shift for top rank	spell_holy_holynova	Rank 1 Holy Nova hits enemies within 10 yards for little Mana, enough to knock a nearby Rogue or Druid out of Stealth. Hold Shift to stop your cast and use your top rank as a quick group heal.	Holy Nova talent (Holy). Rank 1 costs 185 Mana; the level 60 rank costs 750.
#showtooltip Holy Nova
/stopcasting [mod:shift]
/cast [mod:shift] Holy Nova; Holy Nova(Rank 1)
@Holy PvP	Holy Fire, Shift for Holy Nova	spell_holy_searinglight	Holy Fire your hostile mouseover or target. Hold Shift for Holy Nova once they close in; Searing Light can make it free after Holy Fire's damage over time ticks.	Holy Nova and Searing Light talents (Holy). Searing Light gives each Holy Fire tick a chance to make your next Holy Nova cost no Mana.
#showtooltip [mod:shift] Holy Nova; Holy Fire
/cast [mod:shift] Holy Nova; [@mouseover,harm,nodead][harm,nodead] Holy Fire
@Holy PvP	Flash Heal through your enemy target	spell_holy_flashheal	Flash Heal your friendly mouseover or target. With an enemy targeted, it heals the friend that enemy is after, so you never have to drop the enemy.	Holy Binding talent (Holy), so half of each Flash Heal on a friend heals you too
#showtooltip Flash Heal
/cast [@mouseover,help,nodead][help,nodead][@targettarget,help,nodead] Flash Heal
@Holy PvP	Stop and Flash Heal, party 1 or 2	spell_holy_flashheal	Cancel your cast and Flash Heal your friendly mouseover or target. Shift heals party member 1 and Ctrl party member 2, and Holy Binding heals you for half each time.	Holy Binding talent (Holy) for the heal on you
#showtooltip Flash Heal
/stopcasting
/cast [mod:shift,@party1][mod:ctrl,@party2][@mouseover,help,nodead][help,nodead] Flash Heal
@Holy PvP	Alternate Renew and Flash Heal	classicon_priest	Alternate Renew and Flash Heal on your mouseover, friendly target or your enemy's target. Litany of Light pays Mana back when each heal differs from the last, and Renew is instant.	Litany of Light talent (Holy); Holy Binding heals you for half of each Flash Heal. The sequence starts over after 4 seconds without a press.
#showtooltip
/castsequence [@mouseover,help,nodead][help,nodead][@targettarget,help,nodead] reset=4 Renew, Flash Heal
@Holy PvP	Prayer of Mending through your enemy target	spell_holy_prayerofmendingtga	Put Prayer of Mending on your friendly mouseover or target. With an enemy targeted, it goes on the friend that enemy is after, or on you. Alt always picks you, handy before a Rogue opens.	Prayer of Mending talent (Holy); rank 1 is level 40 in the client, with a 10 sec cooldown. You can have one active at a time.
#showtooltip Prayer of Mending
/cast [mod:alt,@player][@mouseover,help,nodead][help,nodead][@targettarget,help,nodead][@player] Prayer of Mending
@Shadow PvP	Silence your target or mouseover	spell_shadow_impphaseshift	Cancel your current cast and Silence your target. Hold Shift for your mouseover.	Silence talent (Shadow, level 30). It has a 20 yard range and a 45 sec cooldown.
#showtooltip Silence
/stopcasting
/cast [mod:shift,@mouseover,harm,nodead][harm,nodead] Silence
@Shadow PvP	Mind Flay slow on target or mouseover	spell_shadow_siphonmana	Mind Flay your target without restarting the channel. Hold Shift to slow your mouseover instead.	Mind Flay talent (Shadow, level 20). It slows the target by 50%; since 15 October Improved Mind Flay makes each tick hit harder instead.
#showtooltip Mind Flay
/cast [mod:shift,@mouseover,harm,nodead,nochanneling:Mind Flay][nochanneling:Mind Flay,harm,nodead] Mind Flay
@Shadow PvP	Mind Flay Rank 1 slow, Shift for top rank	spell_shadow_siphonmana	Rank 1 Mind Flay slows your hostile target by 50% for a fraction of the Mana, which is often all you need to kite a melee player. Hold Shift for your top rank. Neither restarts a running channel.	Mind Flay talent (Shadow, level 20). Rank 1 costs 45 Mana; the level 60 rank costs 205.
#showtooltip Mind Flay
/cast [mod:shift,harm,nodead,nochanneling:Mind Flay] Mind Flay; [harm,nodead,nochanneling:Mind Flay] Mind Flay(Rank 1)
@Shadow PvP	Mind Flay your friend's target	spell_shadow_siphonmana	Mind Flay your hostile target. With a friend targeted, it flays and slows whatever that friend has targeted, like the enemy your Warrior is chasing, without switching off your friend.	Mind Flay talent (Shadow, level 20)
#showtooltip Mind Flay
/cast [harm,nodead,nochanneling:Mind Flay][@targettarget,harm,nodead,nochanneling:Mind Flay] Mind Flay
@Shadow PvP	Mind Flay, Shift to Silence	spell_shadow_siphonmana	Mind Flay your hostile target without restarting the channel. Hold Shift to stop the channel and Silence your hostile mouseover or target, so your interrupt sits on your main damage key.	Mind Flay and Silence talents (Shadow). Silence is level 30, with a 20 yard range and a 45 sec cooldown.
#showtooltip [mod:shift] Silence; Mind Flay
/stopcasting [mod:shift]
/cast [mod:shift,@mouseover,harm,nodead][mod:shift,harm,nodead] Silence; [harm,nodead,nochanneling:Mind Flay] Mind Flay
@Shadow PvP	Mind Flay, Shift for Shadow Word: Death	spell_shadow_siphonmana	Mind Flay your hostile target without restarting the channel. Hold Shift to stop the channel and finish your hostile mouseover or target with Shadow Word: Death.	Mind Flay talent (Shadow, level 20) and Shadow Word: Death learned (level 32). If Shadow Word: Death hits and doesn't kill, you take 30% of your max health. Early Demise (Shadow) adds crit at 20% health or lower.
#showtooltip [mod:shift] Shadow Word: Death; Mind Flay
/stopcasting [mod:shift]
/cast [mod:shift,@mouseover,harm,nodead][mod:shift,harm,nodead] Shadow Word: Death; [harm,nodead,nochanneling:Mind Flay] Mind Flay
@Shadow PvP	Mind Flay that puts Shadowform back on	spell_shadow_siphonmana	Out of Shadowform, the first press puts it back on. In it, the same key Mind Flays your hostile mouseover or target without restarting the channel. Handy after you drop form to heal.	Shadowform and Mind Flay talents (Shadow); Shadowform is level 40 and costs 40% of base Mana each time. Classic macros count Shadowform as form 1. We haven't checked that in Forever's client.
#showtooltip [noform:1] Shadowform; Mind Flay
/cast [noform:1] Shadowform; [@mouseover,harm,nodead,nochanneling:Mind Flay][harm,nodead,nochanneling:Mind Flay] Mind Flay
@Shadow PvP	Mind Blast in Shadowform, Flash Heal out of it	classicon_priest	In Shadowform it Mind Blasts your hostile mouseover or target. Out of Shadowform the same key Flash Heals your friendly mouseover or you, so one bind covers both sides of a form swap.	Shadowform talent (Shadow, level 40) and Flash Heal learned (level 20). Classic macros count Shadowform as form 1. We haven't checked that in Forever's client.
#showtooltip
/cast [form:1,@mouseover,harm,nodead][form:1,harm,nodead] Mind Blast; [noform:1,@mouseover,help,nodead][noform:1,@player] Flash Heal
@Shadow PvP	Silence your focus	spell_shadow_impphaseshift	Stop your cast and Silence your focus, such as their healer, while your target stays where it is. With no focus it silences your target.	Silence talent (Shadow, level 30); a focus set with the focus key
#showtooltip Silence
/stopcasting
/cast [@focus,harm,nodead][harm,nodead] Silence
]=]

D.ROGUE = [=[
@Class-wide	Mouseover Kick	ability_kick	Interrupt the caster under your cursor, or your current target when the cursor is on nothing.	Kick learned (level 12)
#showtooltip Kick
/cast [@mouseover,harm,nodead][] Kick
@Class-wide	Mouseover Sap	ability_sap	Sap the enemy under your cursor and keep your main target selected.	Sap learned (level 10); a Humanoid that isn't in combat. Classic also wanted Stealth. The tooltip doesn't ask for it, but we haven't tested that in play
#showtooltip Sap
/cast [@mouseover,harm,nodead][] Sap
@Class-wide	Sap your focus	ability_sap	Focus the enemy you were asked to Sap, then this key always goes to it. With no focus set it saps your mouseover, then your target.	Sap learned (level 10); a Humanoid that isn't in combat
#showtooltip Sap
/cast [@focus,harm,nodead][@mouseover,harm,nodead][] Sap
@Class-wide	Stealth that won't switch itself off	ability_stealth	Dismount if you need to and slip into Stealth; pressing it again while hidden does nothing instead of dropping you out.	Out of combat; Stealth has a 10 second cooldown
#showtooltip Stealth
/dismount
/cast [nostealth,nocombat] Stealth
@Class-wide	Mouseover Pick Pocket	inv_misc_bag_11	Pick the pocket of the enemy under your cursor, or your target when the cursor is on nothing.	Pick Pocket learned; Stealth and a Humanoid within melee range, as in Classic
#showtooltip Pick Pocket
/cast [@mouseover,harm,nodead][] Pick Pocket
@Class-wide	Pick Pocket, then open from Stealth	ability_cheapshot	One key for the whole opener: it enters Stealth if you're visible, then Pick Pocket and Cheap Shot on your target.	Cheap Shot learned (level 26); a dagger in your main hand for Ambush; behind your target for Garrote and Ambush
#showtooltip [stealth,mod:shift] Garrote; [stealth,mod:ctrl] Ambush; Cheap Shot
/cast [stealth] Pick Pocket
/cast [nostealth] Stealth; [mod:shift] Garrote; [mod:ctrl] Ambush; Cheap Shot
@Class-wide	Evasion and Sprint together	spell_shadow_shadowward	Press once in a bad fight to raise your dodge and pick up speed at the same time.	Evasion (level 8) and Sprint (level 10) off cooldown; neither uses the global cooldown
#showtooltip Evasion
/cast Evasion
/cast Sprint
@Class-wide	Use both trinkets	classicon_rogue	Fire the trinkets in both trinket slots with one press.	On-use trinkets equipped
#showtooltip
/use 13
/use 14
@Class-wide	Stealth out of combat, Vanish in it	ability_vanish	Out of combat this puts you in Stealth; in combat it stops your swings and Vanishes so the next auto attack doesn't pull you out.	Vanish learned (level 22)
#showtooltip [nocombat] Stealth; Vanish
/stopattack [combat]
/cast [nocombat] !Stealth; Vanish
@Class-wide	Shank and auto attack	ability_theblackarrow	Stab with your off-hand weapon and keep swinging. Shank costs 5 Energy, gives 15 back and can't miss, on a 10 sec cooldown.	Shank learned (level 24); an off-hand weapon. Venom, Flash of Steel and Boot Knife each build on it
#showtooltip Shank
/startattack
/cast Shank
@Class-wide	Set your focus, Ctrl to clear it	classicon_rogue	Make whoever is under your cursor, or your target, your focus, so your focus Kick, Blind and Sap keys have something to aim at. Hold Ctrl to clear it.	No spell. Forever has a focus target, which Classic Era never had
/clearfocus [mod:ctrl]
/stopmacro [mod:ctrl]
/focus [@mouseover,exists,nodead][]
@Class-wide	Distract at your cursor	ability_rogue_distract	Throws Distract at the spot under your cursor, so you can turn a patrol in one press without clicking the ground.	Distract learned (level 22)
#showtooltip Distract
/cast [@cursor] Distract
@Assassination	Rupture and auto attack	ability_rogue_rupture	Rupture your target and keep auto attack swinging.	Rupture learned (level 20); combo points
#showtooltip Rupture
/startattack
/cast Rupture
@Assassination	Mutilate and auto attack	ability_rogue_deadlybrew	Mutilate and keep auto attack going in the same press.	Mutilate talent; daggers equipped
#showtooltip Mutilate
/startattack
/cast Mutilate
@Assassination	One key for your finishers	ability_rogue_eviscerate	Spend combo points on Eviscerate; the modifiers switch to Rupture or Expose Armor. Coordinate Expose Armor with the Warrior; Blizzard confirms Sunder Armor can still be used under stronger Expose Armor.	Rupture learned (level 20); combo points
#showtooltip [mod:shift] Rupture; [mod:ctrl] Expose Armor; Eviscerate
/startattack
/cast [mod:shift] Rupture; [mod:ctrl] Expose Armor; Eviscerate
@Assassination	Shank for Venom, else Mutilate	ability_theblackarrow	Shank whenever it's off cooldown, so Venom keeps your poisons hitting harder and landing more often, and Mutilate in between.	Venom and Mutilate talents; Shank learned (level 24); daggers equipped. Venom is a passive since 2 November
#showtooltip Shank
/startattack
/cast Shank
/cast Mutilate
@Assassination	Cold Blood into Eviscerate or Mutilate	ability_rogue_eviscerate	Pop Cold Blood and strike in the same press; Cold Blood now covers Mutilate as well as Eviscerate.	Cold Blood and Mutilate talents; combo points for Eviscerate
#showtooltip [mod:shift] Mutilate; Eviscerate
/cast Cold Blood
/cast [mod:shift] Mutilate; Eviscerate
@Assassination	Ambush from Stealth, then Mutilate	ability_rogue_deadlybrew	Ambush while you're hidden and Mutilate once the fight is on; Shift swaps Mutilate for Backstab.	Mutilate talent; a dagger in each hand; behind your target for Ambush and Backstab
#showtooltip [stealth] Ambush; [mod:shift] Backstab; Mutilate
/cast [stealth] Ambush; [mod:shift] Backstab; Mutilate
/startattack [nostealth]
@Assassination	Sinister Strike, or Backstab with Shift	spell_shadow_ritualofsacrifice	Build combo points with Sinister Strike, and hold Shift for Backstab when you're behind the target with a dagger in hand.	Backstab needs a dagger in your main hand and you behind the target
#showtooltip [mod:shift] Backstab; Sinister Strike
/startattack
/cast [mod:shift] Backstab; Sinister Strike
@Assassination	Garrote from Stealth, Rupture in the fight	ability_rogue_rupture	Garrote while you're hidden; once the fight is on, the same key is Rupture with auto attack.	Garrote (level 14) and Rupture (level 20) learned; behind your target for Garrote unless you have Dirty Deeds; combo points for Rupture
#showtooltip [stealth] Garrote; Rupture
/cast [stealth] Garrote; Rupture
/startattack [nostealth]
@Assassination	Three Mutilates, then Eviscerate	ability_rogue_deadlybrew	Press repeatedly: three Mutilates for a full set of points, then Eviscerate, then it starts over.	Mutilate talent; daggers equipped. Each Mutilate gives 2 points, and a miss or dodge leaves Eviscerate a couple short
#showtooltip Mutilate
/startattack
/castsequence reset=8/target Mutilate, Mutilate, Mutilate, Eviscerate
@Assassination	Mutilate, then Slice and Dice to start a long fight	ability_rogue_deadlybrew	Mutilate for two points and Slice and Dice on the next press; after that, go back to your normal keys.	Mutilate talent; daggers equipped; Slice and Dice learned (level 10)
#showtooltip Mutilate
/startattack
/castsequence reset=8/target Mutilate, Slice and Dice
@Combat	Riposte, then Sinister Strike	spell_shadow_ritualofsacrifice	Riposte when a parry lights it, with Sinister Strike in the same press since Riposte is off the global cooldown; otherwise plain Sinister Strike.	Riposte talent; Riposte only works right after a parry
#showtooltip Sinister Strike
/startattack
/cast Riposte
/cast Sinister Strike
@Combat	Blade Flurry, Shift to cancel it	ability_warrior_punishingblow	Start Blade Flurry and auto attack, or hold Shift to drop the buff when the extra strikes could hit a Sapped enemy.	Blade Flurry talent
#showtooltip Blade Flurry
/cancelaura [mod:shift] Blade Flurry
/startattack [nomod]
/cast [nomod] Blade Flurry
@Combat	Evasion and Blade Flurry together	ability_warrior_punishingblow	For a pull that went wide: Evasion is off the global cooldown, so it and Blade Flurry both go out on one press.	Blade Flurry talent
#showtooltip Blade Flurry
/startattack
/cast Evasion
/cast Blade Flurry
@Combat	Trinkets, Adrenaline Rush, then Blade Flurry	spell_shadow_shadowworddominate	The first press uses your trinkets and Adrenaline Rush; press again within 20 seconds to add Blade Flurry.	Adrenaline Rush and Blade Flurry talents; on-use trinkets are optional
#showtooltip Adrenaline Rush
/use 13
/use 14
/castsequence reset=20 Adrenaline Rush, Blade Flurry
@Combat	Your core attacks on one key	spell_shadow_ritualofsacrifice	Auto attack and Sinister Strike on a plain press, with the modifiers switching to your finishers and Feint.	Combo points for Slice and Dice and Eviscerate
#showtooltip [mod:shift] Slice and Dice; [mod:ctrl] Eviscerate; [mod:alt] Feint; Sinister Strike
/startattack
/cast [mod:shift] Slice and Dice; [mod:ctrl] Eviscerate; [mod:alt] Feint; Sinister Strike
@Combat	Garrote from Stealth, Sinister Strike after	spell_shadow_ritualofsacrifice	Open with Garrote while you're hidden; from then on the same key is Sinister Strike with auto attack.	Garrote learned (level 14); behind your target unless you have Dirty Deeds
#showtooltip [stealth] Garrote; Sinister Strike
/cast [stealth] Garrote; Sinister Strike
/startattack [nostealth]
@Combat	Backstab when you can, Sinister Strike when you can't	ability_backstab	Backstab whenever you're behind the target with a dagger in hand; otherwise, or if you're short of its 60 Energy, the press is Sinister Strike.	A dagger in your main hand for Backstab (Puncturing Wounds makes it crit more for Combat)
#showtooltip Backstab
/startattack [nostealth]
/cast Backstab
/cast Sinister Strike
@Combat	Two Sinister Strikes, then Slice and Dice	ability_rogue_slicedice	Start a long fight by pressing this three times: two Sinister Strikes, then Slice and Dice.	Slice and Dice learned (level 10)
#showtooltip Slice and Dice
/startattack
/castsequence reset=8/target Sinister Strike, Sinister Strike, Slice and Dice
@Combat	Five Sinister Strikes, then Eviscerate	spell_shadow_ritualofsacrifice	Press repeatedly on a mob you want dead fast: five Sinister Strikes, then Eviscerate, then it starts over.	A miss or dodge leaves Eviscerate a point short; better for grinding than for bosses
#showtooltip Sinister Strike
/startattack
/castsequence reset=8/target Sinister Strike, Sinister Strike, Sinister Strike, Sinister Strike, Sinister Strike, Eviscerate
@Combat	Slice and Dice, with a Frenzy Potion on Shift	ability_rogue_slicedice	Slice and Dice on a plain press; hold Shift to drink a Lesser Frenzy Potion first before a hard fight.	Lesser Frenzy Potion (level 15, new in Forever) in your bags; combo points for Slice and Dice
#showtooltip Slice and Dice
/use [mod:shift] Lesser Frenzy Potion
/cast Slice and Dice
@Combat	Equip your weapons for Sinister Strike	spell_shadow_ritualofsacrifice	Replace both weapon names with yours. Swap back from your opening dagger to your chosen main hand and off hand, then Sinister Strike. Press again after the swap's global cooldown if needed.	The named weapons in your bags; Dual Wield for the off-hand
#showtooltip Sinister Strike
/equipslot 16 Main-Hand Name
/equipslot 17 Off-Hand Name
/startattack
/cast Sinister Strike
@Subtlety	Hemorrhage and auto attack	spell_shadow_lifedrain	Hemorrhage and keep swinging; in Forever it boosts your own Rupture and Garrote instead of adding Physical damage.	Hemorrhage talent
#showtooltip Hemorrhage
/startattack
/cast Hemorrhage
@Subtlety	Cheap Shot from Stealth	ability_cheapshot	Press once to enter Stealth and again to Cheap Shot your target.	Stealth and Cheap Shot learned
#showtooltip Cheap Shot
/cast [nostealth] Stealth; Cheap Shot
@Subtlety	Ambush after Ghostly Strike, else Backstab	ability_rogue_ambush	Ambush from Stealth, or in the open within 7 sec of a Ghostly Strike; every other press is a Backstab.	Ghostly Strike talent for Ambush out of Stealth; a dagger in your main hand; behind your target
#showtooltip Ambush
/cast Ambush
/cast Backstab
/startattack [nostealth]
@Subtlety	Premeditation, Cheap Shot, then Kidney Shot	ability_rogue_kidneyshot	From Stealth this adds Premeditation's two points and Cheap Shot; press again once you're in the fight for Kidney Shot.	Premeditation talent (its window is 20 seconds in Forever, 10 in Classic); Kidney Shot learned (level 30)
#showtooltip [stealth] Cheap Shot; Kidney Shot
/cast [stealth] Premeditation
/cast [stealth] Cheap Shot; Kidney Shot
@Subtlety	Target and Sap the nearest enemy	ability_sap	Stops your swings, picks the nearest enemy if you have no hostile target and Saps it; press again once you're in range.	Sap learned (level 10); a Humanoid that isn't in combat. Clear your target first if it's the wrong kind of enemy
#showtooltip Sap
/stopattack
/targetenemy [noharm][dead]
/cast [harm,nodead] Sap
@Subtlety	Ghostly Strike when ready, else Backstab	spell_shadow_curse	Ghostly Strike every time it comes off its 20 second cooldown and Backstab in between.	Ghostly Strike talent; a dagger in your main hand and a spot behind the target for Backstab
#showtooltip Ghostly Strike
/startattack [nostealth]
/cast Ghostly Strike
/cast Backstab
@Subtlety	Hemorrhage, Rupture and Backstab on one key	spell_shadow_lifedrain	One key for the Rupture loop: Hemorrhage on a plain press, Rupture with Shift and Backstab with Ctrl.	Hemorrhage talent (it boosts your own Rupture and Garrote in Forever); Rupture learned (level 20); a dagger and a spot behind the target for Backstab
#showtooltip [mod:shift] Rupture; [mod:ctrl] Backstab; Hemorrhage
/startattack
/cast [mod:shift] Rupture; [mod:ctrl] Backstab; Hemorrhage
@Subtlety	Burn your escapes, then Preparation	spell_shadow_antishadow	Evasion and Sprint go off and Preparation resets them; hold Shift to Vanish and stop swinging instead of Evasion.	Preparation talent; Evasion and Sprint ready
#showtooltip Preparation
/stopattack [mod:shift]
/cast [mod:shift] Vanish; Evasion
/cast Sprint
/cast Preparation
@Subtlety	Pick Pocket, then Sap from Stealth	ability_sap	Pick the pocket of the enemy under your cursor (or your target) and Sap it in the same press.	Stealth; Sap learned (level 10); a Humanoid outside combat. Sap doesn't break Stealth (Blizzard, 7 October)
#showtooltip Sap
/cast [stealth,@mouseover,harm,nodead][stealth] Pick Pocket
/cast [@mouseover,harm,nodead][] Sap
@Subtlety	Equip a dagger for Ambush or Backstab	ability_rogue_ambush	Replace both weapon names with yours. Equip the dagger for Ambush, or Backstab with Shift. A combat weapon swap may need another press after the global cooldown.	Main-hand dagger; Dual Wield for the off-hand; behind the target; Stealth for Ambush
#showtooltip [mod:shift] Backstab; Ambush
/equipslot 16 Dagger Name
/equipslot 17 Off-Hand Name
/cast [mod:shift] Backstab; Ambush
/startattack [nostealth]
@Class-wide PvP	Kick or Gouge on target or mouseover	ability_kick	Kick your target on a plain press; Shift moves it to your mouseover, and Ctrl or Alt swap in Gouge.	Kick (level 12) and Gouge (level 6) learned; Gouge needs the target facing you
#showtooltip [mod:ctrl] Gouge; Kick
/cast [mod:shift,@mouseover,harm,nodead] Kick; [mod:alt,@mouseover,harm,nodead] Gouge; [mod:ctrl] Gouge; Kick
@Class-wide PvP	Kick, then Gouge while Kick recharges	ability_kick	Kick on the first press and Gouge on the next while Kick is still on cooldown, against your mouseover or your target.	Kick and Gouge learned; Gouge needs the target facing you
#showtooltip Kick
/cast [@mouseover,harm,nodead][] Kick
/cast [@mouseover,harm,nodead][] Gouge
@Class-wide PvP	Cheap Shot from Stealth, Kidney Shot in the fight	ability_rogue_kidneyshot	Open with Cheap Shot while hidden and use Kidney Shot once the fight is on; Shift aims either one at your mouseover.	Cheap Shot (level 26) and Kidney Shot (level 30) learned; Kidney Shot needs combo points
#showtooltip [stealth] Cheap Shot; Kidney Shot
/cast [stealth,mod:shift,@mouseover,harm,nodead] Cheap Shot; [stealth] Cheap Shot; [mod:shift,@mouseover,harm,nodead] Kidney Shot; Kidney Shot
@Class-wide PvP	Blind and Sap on target or mouseover	spell_shadow_mindsteal	Blind your target, with Shift for your mouseover; Ctrl and Alt Sap the mouseover or the target instead.	Blind (level 34) with Blinding Powder in your bags; Sap needs a Humanoid outside combat and now flags you for PvP when it hits a flagged player (Blizzard, 24 September)
#showtooltip Blind
/cast [mod:shift,@mouseover,harm,nodead] Blind; [mod:ctrl,@mouseover,harm,nodead] Sap; [mod:alt] Sap; Blind
@Class-wide PvP	Vanish and Sprint away	ability_vanish	Stop swinging, Vanish and Sprint to break contact; Shift is Sprint alone and Ctrl is Evasion alone.	Vanish (level 22) and Sprint (level 10) ready; neither uses the global cooldown
#showtooltip Vanish
/stopattack [nomod]
/cast [nomod] Vanish
/cast [nomod] Sprint
/cast [mod:shift] Sprint; [mod:ctrl] Evasion
@Class-wide PvP	Dismount, Stealth and Sprint	ability_rogue_sprint	Get off your mount, slip into Stealth and Sprint in one press to close the gap while hidden.	Out of combat for Stealth; the Sprint tooltip says it doesn't break Stealth
#showtooltip Sprint
/dismount
/cast [nostealth] Stealth
/cast Sprint
@Class-wide PvP	Racial break, or a trinket with Shift or Ctrl	classicon_rogue	Press for the racial that shakes off an effect for your race; Shift and Ctrl use the top and bottom trinkets.	Human (Will to Survive removes stuns), Undead (Will of the Forsaken removes charm, fear and sleep), Gnome (Escape Artist breaks movement impairing effects) or Dwarf (Stoneform removes bleeds, poisons and diseases); on-use trinkets for Shift and Ctrl
#showtooltip
/cast [nomod] Will to Survive
/cast [nomod] Will of the Forsaken
/cast [nomod] Escape Artist
/cast [nomod] Stoneform
/use [mod:shift] 13; [mod:ctrl] 14
@Class-wide PvP	Free Action Potion and Sprint	classicon_rogue	Drink a Free Action Potion and Sprint before you're caught; Shift drinks a Swiftness Potion on its own instead.	Free Action Potion (level 20) or Swiftness Potion in your bags; Free Action doesn't remove effects already on you
#showtooltip [mod:shift] Swiftness Potion; Free Action Potion
/use [mod:shift] Swiftness Potion; Free Action Potion
/cast [nomod] Sprint
@Class-wide PvP	Throw at your target or mouseover	classicon_rogue	Throw a weapon at your target, or at whoever is under your cursor with Shift.	A thrown weapon in your ranged slot
#showtooltip Throw
/cast [mod:shift,@mouseover,harm,nodead] Throw; Throw
@Class-wide PvP	Kidney Shot, then Blind	classicon_rogue	Kidney Shot on the first press; press again as the stun runs out to Blind the same target. It stops auto attack on each press so a stray swing can't break Blind.	Kidney Shot (level 30) with combo points; Blind (level 34) with Blinding Powder in your bags. Changing target starts it over at Kidney Shot
#showtooltip
/stopattack
/castsequence reset=10/target Kidney Shot, Blind
@Class-wide PvP	Blind, then bandage yourself	spell_shadow_mindsteal	Stop swinging and Blind your target, then hold Shift to bandage yourself while they wander. Swap in the bandage you actually carry.	Blind (level 34) with Blinding Powder; First Aid and the bandage in your bags. Any damage ends Blind early, and getting hit stops the bandage
#showtooltip [mod:shift] Heavy Runecloth Bandage; Blind
/stopattack [nomod]
/cast [nomod] Blind
/use [mod:shift,@player] Heavy Runecloth Bandage
@Class-wide PvP	Vanish, then Sap	ability_stealth	In a fight this stops your swings and Vanishes; press again while hidden to Sap your mouseover or target. Out of combat the first press is plain Stealth.	Vanish (level 22) and Sap learned. Sap only lands once the enemy drops out of combat, so your bleeds and poisons on them get in the way. Sap no longer breaks Stealth (Blizzard, 7 October)
#showtooltip [stealth] Sap; [combat] Vanish; Stealth
/stopattack
/cast [nostealth,combat] Vanish; [nostealth] Stealth; [@mouseover,harm,nodead][] Sap
@Class-wide PvP	Gouge, then Vanish	classicon_rogue	Gouge on the first press, then press again while they stand there to Vanish and get back into Stealth for a fresh opener.	Gouge (level 6) and Vanish (level 22) learned; Gouge needs the target facing you. Improved Gouge, an Assassination talent in Forever, adds up to 1.5 sec
#showtooltip
/stopattack
/castsequence reset=6/target Gouge, Vanish
@Class-wide PvP	Kick your focus	ability_kick	Kick your focus, such as a healer standing next to your kill target, without swapping to it. You still have to be in melee range. With no focus it kicks your target.	Kick learned (level 12); a focus set with the focus key
#showtooltip Kick
/cast [@focus,harm,nodead][] Kick
@Class-wide PvP	Blind your focus	spell_shadow_mindsteal	Blind your focus and stay on your target. With no focus set it blinds your target.	Blind learned (level 34); a focus set with the focus key
#showtooltip Blind
/cast [@focus,harm,nodead][] Blind
@Assassination PvP	Burst window: trinkets, Cold Blood and racial	classicon_rogue	Fire both trinkets, Cold Blood and your Orc or Troll racial together, then follow with your biggest attack.	Cold Blood talent (level 25); on-use trinkets; Blood Fury (Orc) or Berserking (Troll), which both changed in Forever. Anything you don't have is skipped
#showtooltip
/use 13
/use 14
/cast Cold Blood
/cast Blood Fury
/cast Berserking
@Assassination PvP	Cold Blood into Ambush or Backstab	ability_rogue_ambush	Cold Blood, then Ambush from Stealth for a 100% crit chance opener; hold Shift for Backstab when you're already visible.	Cold Blood talent (level 25); a dagger in your main hand; behind your target
#showtooltip [mod:shift] Backstab; Ambush
/cast Cold Blood
/cast [mod:shift] Backstab; Ambush
@Assassination PvP	Cheap Shot from Stealth, Mutilate after	ability_rogue_deadlybrew	Open with Cheap Shot while hidden; after that the same key is Mutilate with auto attack for the rest of the stun. Shift opens with Garrote instead.	Mutilate talent and a dagger in each hand; Cheap Shot learned (level 26); behind your target for Garrote
#showtooltip [stealth,mod:shift] Garrote; [stealth] Cheap Shot; Mutilate
/cast [stealth,mod:shift] Garrote; [stealth] Cheap Shot; Mutilate
/startattack [nostealth]
@Assassination PvP	Two Mutilates, then Kidney Shot	ability_rogue_deadlybrew	Press repeatedly: two Mutilates for four or more points, then Kidney Shot, then it starts over. Improved Kidney Shot makes your attacks and poisons hit harder during the stun.	Mutilate talent; daggers equipped; Kidney Shot learned (level 30). A miss or dodge leaves the stun shorter. Improved Kidney Shot is optional
#showtooltip Mutilate
/startattack
/castsequence reset=8/target Mutilate, Mutilate, Kidney Shot
@Assassination PvP	Kidney Shot, then a Cold Blood Mutilate in the stun	ability_rogue_kidneyshot	The first press pops Cold Blood and Kidney Shots your target. Kidney Shot doesn't use up Cold Blood, so the next press is a Mutilate with the extra crit chance.	Cold Blood and Mutilate talents; daggers equipped; Kidney Shot (level 30) and combo points. Cold Blood goes off even if Kidney Shot fails, so press it with points ready
#showtooltip Kidney Shot
/cast Cold Blood
/castsequence reset=8/target Kidney Shot, Mutilate
@Assassination PvP	Kidney Shot with trinkets and racial	ability_rogue_kidneyshot	Kidney Shot, both trinkets and your Orc or Troll racial in one press, so your damage cooldowns run while Improved Kidney Shot has them taking extra damage.	Kidney Shot (level 30) and combo points; Improved Kidney Shot talent; on-use trinkets; Blood Fury (Orc) or Berserking (Troll). Anything you don't have is skipped, and the trinkets fire even if Kidney Shot doesn't
#showtooltip Kidney Shot
/cast Kidney Shot
/use 13
/use 14
/cast Blood Fury
/cast Berserking
@Assassination PvP	Cheap Shot, Gouge, then Kidney Shot	classicon_rogue	Cheap Shot from Stealth and build points during the stun; press again as it ends for Gouge, hold off while they're Gouged, then press once more for Kidney Shot.	Cheap Shot (level 26) and Kidney Shot (level 30) learned; start in Stealth; Gouge needs them facing you. Improved Gouge and Improved Kidney Shot, both Assassination talents in Forever, make Gouge last longer and Kidney Shot hurt more
#showtooltip
/castsequence reset=12/target Cheap Shot, Gouge, Kidney Shot
@Assassination PvP	Eviscerate, Kidney Shot or Shank for Venom	ability_rogue_eviscerate	Eviscerate on a plain press, Kidney Shot with Shift when you need the stun, and Shank with Ctrl so Venom makes your Crippling or Mind-numbing Poison land more often.	Venom talent; Shank (level 24) and Kidney Shot (level 30) learned; combo points for the finishers
#showtooltip [mod:shift] Kidney Shot; [mod:ctrl] Shank; Eviscerate
/startattack
/cast [mod:shift] Kidney Shot; [mod:ctrl] Shank; Eviscerate
@Combat PvP	Riposte, then Eviscerate or Kidney Shot	ability_rogue_eviscerate	Tries Riposte, which only goes off right after a parry, then casts your finisher in the same press: Eviscerate, or Kidney Shot with Shift.	Riposte talent; Riposte is off the global cooldown. Kidney Shot learned (level 30); combo points
#showtooltip [mod:shift] Kidney Shot; Eviscerate
/startattack
/cast Riposte
/cast [mod:shift] Kidney Shot; Eviscerate
@Combat PvP	Riposte the enemy under your cursor	ability_warrior_challange	After a parry, Riposte and disarm the Warrior or Rogue under your cursor while you stay on your own target. With nothing under the cursor it hits your target.	Riposte talent; it only works right after a parry. The disarm lasts 6 sec
#showtooltip Riposte
/cast [@mouseover,harm,nodead][] Riposte
@Combat PvP	Kick, with Sprint on Shift to reach the caster	ability_kick	Kick your mouseover or target. Hold Shift to Sprint first, which with Improved Sprint pulls you out of roots and snares; press again once you're in range to Kick.	Kick learned (level 12); Improved Sprint talent to clear roots and snares; Improved Kick adds a 2 sec silence
#showtooltip Kick
/cast [mod:shift] Sprint
/cast [@mouseover,harm,nodead][] Kick
@Combat PvP	Kick, then Kidney Shot	classicon_rogue	Kick on the first press and Kidney Shot on the next, so a healer goes straight from the interrupt into a stun. Improved Kick's silence stops them casting anything in between.	Kick (level 12) and Kidney Shot (level 30) learned; combo points for Kidney Shot. Improved Kick talent for the 2 sec silence
#showtooltip
/castsequence reset=8/target Kick, Kidney Shot
@Combat PvP	Gouge, then Backstab from behind	classicon_rogue	Gouge on the first press, step behind them while they stand still, then press again for Backstab.	A dagger in your main hand; Gouge needs them facing you. Puncturing Wounds gives Backstab more crit and a chance at an extra combo point
#showtooltip
/castsequence reset=6/target Gouge, Backstab
@Combat PvP	Gouge and Sprint away	ability_gouge	Sprint and Gouge your target in the same press to get out of a fight you're losing. With Improved Sprint it also clears Hamstring and other snares.	Sprint ready (it's off the global cooldown); Gouge needs the target facing you. Improved Sprint talent to clear snares
#showtooltip Gouge
/cast Sprint
/cast Gouge
@Combat PvP	Adrenaline Rush, trinkets and racial, no Blade Flurry	spell_shadow_shadowworddominate	Adrenaline Rush, both trinkets and your Orc or Troll racial in one press. Blade Flurry stays off, so it won't break a Sap, Blind or Gouge on someone next to you.	Adrenaline Rush talent; on-use trinkets; Blood Fury (Orc) or Berserking (Troll). Anything you don't have is skipped
#showtooltip Adrenaline Rush
/use 13
/use 14
/cast Adrenaline Rush
/cast Blood Fury
/cast Berserking
@Subtlety PvP	Premeditation with Garrote or Ambush	ability_rogue_garrote	From Stealth, adds Premeditation's two points and opens with Garrote; hold Shift to open with Ambush instead.	Premeditation talent; Stealth. Garrote needs you behind the target unless you have Dirty Deeds; Ambush needs a main-hand dagger and you behind
#showtooltip [mod:shift] Ambush; Garrote
/cast [stealth] Premeditation
/cast [mod:shift] Ambush; Garrote
@Subtlety PvP	Vanish, then Premeditation and Cheap Shot	ability_stealth	In a fight the first press stops your swings and Vanishes; the next press, while you're hidden, adds Premeditation and opens again with Cheap Shot.	Vanish (level 22) and Cheap Shot (level 26) learned; Premeditation talent. Out of combat the first press is plain Stealth
#showtooltip [stealth] Cheap Shot; [combat] Vanish; Stealth
/stopattack [nostealth]
/cast [nostealth,combat] Vanish; [nostealth] Stealth
/cast [stealth] Premeditation
/cast [stealth] Cheap Shot
@Subtlety PvP	Sap one enemy, then open on another	ability_cheapshot	Hold Shift to Sap the enemy under your cursor, then let go and press again to open on your target with Premeditation and Cheap Shot. Sap no longer breaks Stealth in Forever.	Sap and Cheap Shot (level 26) learned; Premeditation talent; the Sapped enemy has to be a Humanoid out of combat. Dirty Tricks and Dirty Deeds cut the Energy for both
#showtooltip [mod:shift] Sap; Cheap Shot
/cast [mod:shift,@mouseover,harm,nodead][mod:shift] Sap
/cast [nomod,stealth] Premeditation
/cast [nomod,stealth] Cheap Shot
@Subtlety PvP	Evasion and Ghostly Strike together	spell_shadow_curse	When a Warrior or Rogue is on you, one press stacks Evasion's dodge with Ghostly Strike's. With Setup, attacks you dodge from your target can add a combo point.	Ghostly Strike talent; Evasion ready (it's off the global cooldown). Setup is optional
#showtooltip Ghostly Strike
/cast Evasion
/cast Ghostly Strike
/startattack
@Subtlety PvP	Ghostly Strike, else Hemorrhage	spell_shadow_curse	Ghostly Strike goes first; when it can't be cast, because it's cooling down or you're short of its 40 Energy, the same press falls through to Hemorrhage.	Ghostly Strike and Hemorrhage talents
#showtooltip Ghostly Strike
/startattack
/cast Ghostly Strike
/cast Hemorrhage
@Subtlety PvP	Backstab from behind, Hemorrhage from the front	ability_backstab	Backstab goes first; when you're not behind them or are short of its 60 Energy, the same press falls through to Hemorrhage. Handy when a player keeps turning to face you.	Hemorrhage talent; a dagger in your main hand, which in Forever also raises Hemorrhage's damage
#showtooltip Backstab
/startattack
/cast Backstab
/cast Hemorrhage
@Subtlety PvP	Blind, and Preparation for a second Blind	spell_shadow_mindsteal	Stop swinging and Blind your target. Hold Ctrl for Preparation, which finishes Blind's cooldown along with your other Rogue cooldowns, so you can Blind a second enemy.	Blind (level 34) with Blinding Powder; Preparation talent (10 min cooldown). Its tooltip says it finishes the cooldown on all your other Rogue abilities; we haven't seen that on Blind in play yet. Elusiveness also shortens Blind's cooldown
#showtooltip [mod:ctrl] Preparation; Blind
/stopattack [nomod:ctrl]
/cast [mod:ctrl] Preparation; Blind
]=]

D.SHAMAN = [=[
@Class-wide	Immediate mouseover Earth Shock	spell_nature_earthshock	Cancel your current cast to shock an enemy under your cursor while keeping your main target.	Cancels your current cast
#showtooltip Earth Shock
/stopcasting
/cast [@mouseover,harm,nodead][] Earth Shock
@Class-wide	Place, move or recall your totems	spell_nature_earthbind	Press for your saved totem set. Hold Ctrl to bring your totems to where you stand, or Shift to recall them. Set up the totem bar first.	Call of the Elements and Totemic Recall learned; Totemic Call (level 22) for Ctrl
#showtooltip [mod:ctrl] Totemic Call; [mod:shift] Totemic Recall; Call of the Elements
/cast [mod:ctrl] Totemic Call; [mod:shift] Totemic Recall; Call of the Elements
@Class-wide	All three totem sets and recall on one key	spell_nature_earthbind	Once you have the later Call spells, one key drops any of your three totem sets or takes them all back.	Call of the Elements (20), Call of the Ancestors (30) and Call of the Spirits (40). Each Call spell can place different totems, so set all three up first. Blizzard's 7 October article swaps those two levels; the game client has them as shown.
#showtooltip [mod:ctrl] Call of the Ancestors; [mod:alt] Call of the Spirits; [mod:shift] Totemic Recall; Call of the Elements
/cast [mod:ctrl] Call of the Ancestors; [mod:alt] Call of the Spirits; [mod:shift] Totemic Recall; Call of the Elements
@Class-wide	Lightning Shield or Water Shield	spell_nature_lightningshield	Press for Lightning Shield and hold Shift for Water Shield. Only one Elemental Shield stays on you at a time.	Water Shield talent for the Shift half
#showtooltip [mod:shift] Water Shield; Lightning Shield
/cast [mod:shift] Water Shield; Lightning Shield
@Class-wide	Ghost Wolf on and off	spell_nature_spiritwolf	One press turns you into a Ghost Wolf and the next press turns you back.	Ghost Wolf works outdoors only until you take Improved Ghost Wolf, which also allows indoors
#showtooltip Ghost Wolf
/cast Ghost Wolf
@Class-wide	Mouseover Purge	spell_nature_purge	Strip magic buffs from the enemy under your cursor, or from your target if you aren't pointing at anyone.	
#showtooltip Purge
/cast [@mouseover,harm,nodead][] Purge
@Class-wide	Earth, Flame and Frost Shock on one key	spell_nature_earthshock	Press for Earth Shock, hold Shift for Flame Shock and Ctrl for Frost Shock.	
#showtooltip [mod:shift] Flame Shock; [mod:ctrl] Frost Shock; Earth Shock
/cast [mod:shift] Flame Shock; [mod:ctrl] Frost Shock; Earth Shock
@Class-wide	Cure poison or disease on a friend or yourself	spell_nature_nullifypoison	Cure Poison on your mouseover, your target or you, and hold Shift for Cure Disease on the same picks.	
#showtooltip [mod:shift] Cure Disease; Cure Poison
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Cure Disease; [@mouseover,help,nodead][help,nodead][@player] Cure Poison
@Class-wide	Reincarnation cooldown on your bar	spell_nature_reincarnation	This puts Reincarnation's cooldown on a button so you can see whether you would come back after a death.	Reincarnation learned
#showtooltip Reincarnation
@Class-wide	Heal yourself without losing your target	spell_nature_magicimmunity	Healing Wave on yourself while your enemy stays targeted, or hold Shift for the faster Lesser Healing Wave.	
#showtooltip [mod:shift] Lesser Healing Wave; Healing Wave
/cast [mod:shift,@player] Lesser Healing Wave; [@player] Healing Wave
@Class-wide	Water Walking, Shift for Water Breathing	classicon_shaman	Water Walking on a friendly mouseover, target or yourself; hold Shift for Water Breathing. Handy for crossing water and underwater quests.	Both spells learned; Fish Oil for Water Walking and Shiny Fish Scales for Water Breathing
#showtooltip
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Water Breathing; [@mouseover,help,nodead][help,nodead][@player] Water Walking
@Class-wide	Set your focus, Ctrl to clear it	classicon_shaman	Make whoever is under your cursor, or your target, your focus, so your focus Earth Shock and Purge keys have something to aim at. Hold Ctrl to clear it.	No spell. Forever has a focus target, which Classic Era never had
/clearfocus [mod:ctrl]
/stopmacro [mod:ctrl]
/focus [@mouseover,exists,nodead][]
@Class-wide	Windfury Totem, Shift for Grace of Air	spell_nature_windfury	Windfury Totem for your melee, or Grace of Air Totem with Shift for the Agility. Both are Air totems, so one replaces the other.	Windfury Totem (level 32) and Grace of Air Totem (level 42) learned
#showtooltip [mod:shift] Grace of Air Totem; Windfury Totem
/cast [mod:shift] Grace of Air Totem; Windfury Totem
@Class-wide	Fire, Frost and Nature Resistance Totems	classicon_shaman	Fire Resistance Totem on a plain press, Frost Resistance with Shift and Nature Resistance with Ctrl, for the fights that call for one.	Frost Resistance Totem (level 24), Fire Resistance Totem (28) and Nature Resistance Totem (30) learned
#showtooltip
/cast [mod:shift] Frost Resistance Totem; [mod:ctrl] Nature Resistance Totem; Fire Resistance Totem
@Class-wide	Astral Recall, or Hearthstone when it's on cooldown	spell_nature_astralrecal	Gets off your mount and casts Astral Recall. If Recall is on its 15 min cooldown the same press uses your Hearthstone instead.	Astral Recall learned (level 30)
#showtooltip Astral Recall
/dismount
/cast Astral Recall
/use Hearthstone
@Elemental	Lightning Bolt or Chain Lightning	spell_nature_lightning	Hold Shift for Chain Lightning; press normally for Lightning Bolt.	Chain Lightning learned
#showtooltip [mod:shift] Chain Lightning; Lightning Bolt
/cast [mod:shift] Chain Lightning; Lightning Bolt
@Elemental	Mouseover Flame Shock	spell_fire_flameshock	Apply the damage-over-time shock without changing your main target.	Flame Shock learned
#showtooltip Flame Shock
/cast [@mouseover,harm,nodead][] Flame Shock
@Elemental	Lightning Mastery, then Bolt or Chain Lightning	spell_nature_lightning	Pops Lightning Mastery and casts Lightning Bolt, which casts 0.5 sec faster for 15 sec. Hold Shift for Chain Lightning, which has no cooldown while Mastery lasts.	Lightning Mastery talent; Chain Lightning (32) for Shift. If Mastery is on cooldown the cast still starts.
#showtooltip [mod:shift] Chain Lightning; Lightning Bolt
/cast Lightning Mastery
/cast [mod:shift] Chain Lightning; Lightning Bolt
@Elemental	Fire Nova with a Fire totem on the same key	spell_fire_sealoffire	Fire Nova hits enemies within 10 yards of your active Fire totem, so Shift drops Searing Totem and Ctrl drops Magma Totem first.	An active Fire totem for Fire Nova. Magma Totem is learned at 26.
#showtooltip Fire Nova
/cast [mod:shift] Searing Totem; [mod:ctrl] Magma Totem; Fire Nova
@Elemental	Searing Totem, Flame Shock, Lightning Bolt opener	classicon_shaman	Three presses open a pull: Searing Totem, then Flame Shock, then Lightning Bolt. Use your normal bolt key after that.	
#showtooltip
/castsequence reset=combat/20 Searing Totem, Flame Shock, Lightning Bolt
@Elemental	Stoneclaw Totem or Earthbind Totem	spell_nature_stoneclawtotem	Stoneclaw Totem pulls attackers within 8 yards onto itself for 15 seconds, and Shift drops Earthbind Totem to slow them instead.	
#showtooltip Stoneclaw Totem
/cast [mod:shift] Earthbind Totem; Stoneclaw Totem
@Elemental	Trinkets, racial and Lightning Bolt	spell_nature_lightning	Use both trinkets and your Orc or Troll racial as you start a Lightning Bolt.	Blood Fury (Orc) or Berserking (Troll). Forever changed both from Classic, and the line for the other race just fails.
#showtooltip Lightning Bolt
/use 13
/use 14
/cast Berserking
/cast Blood Fury
/cast Lightning Bolt
@Elemental	Lightning Bolt at what your tank is hitting	spell_nature_lightning	Bolts your enemy target, or the target of your friendly target when you have the tank selected.	
#showtooltip Lightning Bolt
/cast [harm,nodead][@targettarget,harm,nodead] Lightning Bolt
@Enhancement	Choose your weapon imbue	spell_nature_cyclone	Press for Windfury Weapon, or hold Shift for Flametongue, Ctrl for Frostbrand or Alt for Rockbiter. The /use 16 line clicks your main hand.	Windfury Weapon learned at 30. We haven't seen how Forever picks the weapon, so delete /use 16 if the imbue lands without it.
#showtooltip [mod:alt] Rockbiter Weapon; [mod:ctrl] Frostbrand Weapon; [mod:shift] Flametongue Weapon; Windfury Weapon
/cast [mod:alt] Rockbiter Weapon; [mod:ctrl] Frostbrand Weapon; [mod:shift] Flametongue Weapon; Windfury Weapon
/use 16
@Enhancement	Stormstrike and auto attack	ability_shaman_stormstrike	Begin swinging when you use your Enhancement strike.	Stormstrike talent. It's a 16-point talent, so you can take it at 25 (Blizzard, 7 October).
#showtooltip Stormstrike
/startattack
/cast Stormstrike
@Enhancement	Stormstrike, then Earth Shock	classicon_shaman	Stormstrike first, then Earth Shock on the next press. The next eligible spell gets 20% more damage within 12 seconds.	Stormstrike talent. It's a 16-point talent, so you can take it at 25 (Blizzard, 7 October).
#showtooltip
/startattack
/castsequence reset=combat/target/12 Stormstrike, Earth Shock
@Enhancement	Spend Stormstrike on a shock or a bolt	spell_nature_earthshock	After Stormstrike, press for Earth Shock, Shift for Lightning Bolt or Ctrl for Chain Lightning. The next of these gets 20% more damage within 12 seconds.	Stormstrike talent. It's a 16-point talent, so you can take it at 25 (Blizzard, 7 October). Chain Lightning is learned at 32.
#showtooltip [mod:shift] Lightning Bolt; [mod:ctrl] Chain Lightning; Earth Shock
/cast [mod:shift] Lightning Bolt; [mod:ctrl] Chain Lightning; Earth Shock
@Enhancement	Lightning Bolt and keep swinging	spell_nature_lightning	Starts your melee swings and casts Lightning Bolt, so Maelstrom Weapon stacks from your hits shorten the cast.	Maelstrom Weapon talent
#showtooltip Lightning Bolt
/startattack
/cast Lightning Bolt
@Enhancement	Trinkets, Rage of the Farseer and Stormstrike	spell_nature_bloodlust	Use both trinkets, Rage of the Farseer and your Orc or Troll racial together, then open with Stormstrike.	Rage of the Farseer and Stormstrike talents. Blood Fury is for Orcs and Berserking for Trolls, and the other line just fails.
#showtooltip Rage of the Farseer
/startattack
/use 13
/use 14
/cast Rage of the Farseer
/cast Berserking
/cast Blood Fury
/cast Stormstrike
@Enhancement	Flame Shock, then Earth Shock	classicon_shaman	Flame Shock on the first press, Earth Shock on the next, and your swings start with the first press.	
#showtooltip
/startattack [harm]
/castsequence reset=combat/target/12 Flame Shock, Earth Shock
@Enhancement	Strength of Earth, Windfury and Mana Spring in order	classicon_shaman	One totem per press, and the order starts again after 60 seconds or when combat ends.	
#showtooltip
/castsequence reset=combat/60 Strength of Earth Totem, Windfury Totem, Mana Spring Totem
@Enhancement	Stoneskin, Windwall or Stoneclaw Totem	spell_nature_stoneskintotem	Stoneskin Totem cuts Physical damage taken, Shift drops Windwall Totem against ranged attackers and Ctrl drops Stoneclaw Totem to pull enemies onto it.	
#showtooltip Stoneskin Totem
/cast [mod:shift] Windwall Totem; [mod:ctrl] Stoneclaw Totem; Stoneskin Totem
@Enhancement	Find a target, attack and Earth Shock	spell_nature_earthshock	Keep a living enemy selected, or select a nearby enemy when you have no hostile target. Start swinging even if Earth Shock is on cooldown or you lack mana.	Earth Shock learned; this can select and pull a new enemy
#showtooltip Earth Shock
/targetenemy [noharm][dead]
/startattack
/cast Earth Shock
@Restoration	Mouseover Healing Wave	spell_nature_magicimmunity	Heal a friendly mouseover, your target, or yourself.	
#showtooltip Healing Wave
/cast [@mouseover,help,nodead][help,nodead][@player] Healing Wave
@Restoration	Mouseover Riptide	spell_nature_riptide	Use Forever's new Restoration talent on a party frame under your cursor.	Riptide talent. Since 2 November it only heals over time, on a 12 sec cooldown.
#showtooltip Riptide
/cast [@mouseover,help,nodead][help,nodead][@player] Riptide
@Restoration	Lesser Healing Wave on mouseover, target or target's target	spell_nature_healingwavelesser	The fast heal for the friend under your cursor, your friendly target, whoever your enemy target is hitting, or you.	
#showtooltip Lesser Healing Wave
/cast [@mouseover,help,nodead][help,nodead][@targettarget,help,nodead][@player] Lesser Healing Wave
@Restoration	Mouseover Chain Heal	spell_nature_healingwavegreater	Chain Heal on your mouseover, your target or yourself. In a party it only jumps to other party members.	
#showtooltip Chain Heal
/cast [@mouseover,help,nodead][help,nodead][@player] Chain Heal
@Restoration	Riptide, then Chain Heal on the same friend	classicon_shaman	Riptide on the first press and Chain Heal on the next, which lands 25% stronger on a Riptide target, so keep your cursor on the same friend.	Riptide talent
#showtooltip
/castsequence [@mouseover,help,nodead][help,nodead] reset=10 Riptide, Chain Heal
@Restoration	Top up with a lower Healing Wave rank	spell_nature_magicimmunity	Press for your top Healing Wave rank, or hold Shift for the cheaper rank 4 when a small top-up is enough.	
#showtooltip Healing Wave
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Healing Wave(Rank 4); [@mouseover,help,nodead][help,nodead][@player] Healing Wave
@Restoration	Nature's Swiftness into an instant heal	spell_nature_magicimmunity	Nature's Swiftness makes your next heal instant, so this casts Healing Wave, or Chain Heal with Shift, on your mouseover, target or you.	Nature's Swiftness talent. If it's on cooldown you start a normal cast.
#showtooltip Healing Wave
/cast Nature's Swiftness
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead][mod:shift,@player] Chain Heal; [@mouseover,help,nodead][help,nodead][@player] Healing Wave
@Restoration	Healing Stream, Mana Spring or Mana Tide Totem	inv_spear_04	Healing Stream Totem heals the group, Shift drops Mana Spring Totem and Ctrl drops Mana Tide Totem when mana runs low.	Mana Tide Totem talent for Ctrl, and its Water Totem tool. It's a 16-point talent, so you can take it at 25 (Blizzard, 7 October).
#showtooltip Healing Stream Totem
/cast [mod:shift] Mana Spring Totem; [mod:ctrl] Mana Tide Totem; Healing Stream Totem
@Restoration	Poison Cleansing, Disease Cleansing or Tremor Totem	spell_nature_poisoncleansingtotem	Poison Cleansing Totem, or Shift for Disease Cleansing Totem and Ctrl for Tremor Totem, which removes Fear, Charm and Sleep.	
#showtooltip Poison Cleansing Totem
/cast [mod:shift] Disease Cleansing Totem; [mod:ctrl] Tremor Totem; Poison Cleansing Totem
@Restoration	Healing Wave on friends, Lightning Bolt on enemies	classicon_shaman	Heals a friendly target, bolts an enemy, heals you if nothing is selected, and Alt heals you whatever you have targeted.	
#showtooltip
/cast [mod:alt,@player] Healing Wave; [help,nodead] Healing Wave; [harm,nodead] Lightning Bolt; [@player] Healing Wave
@Restoration	Resurrect a mouseover or target	spell_nature_regenerate	Resurrects the dead player under your cursor, or your dead target, once you're out of combat.	
#showtooltip Ancestral Spirit
/cast [@mouseover,help,dead,nocombat][help,dead,nocombat] Ancestral Spirit
@Class-wide PvP	Interrupt with rank 1 Earth Shock	spell_nature_earthshock	Dismounts, stops your cast and interrupts with rank 1 Earth Shock: your target, your mouseover with Shift or your last target with Ctrl.	Ctrl swaps to your last target, shocks, then swaps back, so it needs a last target in range
#showtooltip Earth Shock
/dismount
/stopcasting
/targetlasttarget [mod:ctrl]
/cast [mod:shift,@mouseover,harm,nodead][] Earth Shock(Rank 1)
/targetlasttarget [mod:ctrl]
@Class-wide PvP	Slow a runner with Frost Shock	spell_frost_frostshock	Frost Shock slows your target by 50%; Shift slows your mouseover and Ctrl casts the cheap rank 1 on your target.	
#showtooltip Frost Shock
/cast [mod:shift,@mouseover,harm,nodead] Frost Shock; [mod:ctrl] Frost Shock(Rank 1); Frost Shock
@Class-wide PvP	Grounding, Tremor, Earthbind and Stoneclaw on one key	spell_nature_groundingtotem	Grounding Totem redirects one harmful spell aimed at a nearby party member, and Shift, Ctrl and Alt drop Tremor, Earthbind and Stoneclaw instead.	
#showtooltip Grounding Totem
/cast [mod:shift] Tremor Totem; [mod:ctrl] Earthbind Totem; [mod:alt] Stoneclaw Totem; Grounding Totem
@Class-wide PvP	Purge enemies and cure friends on one key	classicon_shaman	Purges an enemy, cures poison on a friend, and Shift cures disease on a friend, using your mouseover first and your target second.	
#showtooltip
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead] Cure Disease; [@mouseover,help,nodead][help,nodead] Cure Poison; [@mouseover,harm,nodead][harm,nodead] Purge
@Class-wide PvP	Fast heal that drops the wolf	spell_nature_healingwavelesser	Leaves Ghost Wolf and casts Lesser Healing Wave on your mouseover or target, or on you when you hold Alt or have nobody picked.	
#showtooltip Lesser Healing Wave
/cancelform [form]
/cast [mod:alt,@player][@mouseover,help,nodead][help,nodead][@player] Lesser Healing Wave
@Class-wide PvP	Ghost Wolf on and off, or shock out of it	spell_nature_spiritwolf	Press to switch Ghost Wolf on or off; hold Shift to leave the wolf and Frost Shock your target in one press.	Ghost Wolf works outdoors only until you take Improved Ghost Wolf
#showtooltip Ghost Wolf
/cancelform [form,mod:shift]
/cast [mod:shift,harm,nodead] Frost Shock; [nomod,noform] Ghost Wolf
/cancelform [form,nomod]
@Class-wide PvP	Trinkets and racial defense on one key	classicon_shaman	Uses your racial escape and both trinkets together when you're stunned or in trouble.	Tauren (War Stomp), Dwarf (Stoneform) or Orc (Shatter Curse). The lines for other races just fail.
#showtooltip
/cast War Stomp
/cast Stoneform
/cast Shatter Curse
/use 13
/use 14
@Class-wide PvP	Bolt or Chain Lightning on target or mouseover	spell_nature_lightning	Lightning Bolt on your target, Shift for your mouseover, and Ctrl or Alt for Chain Lightning on your target or mouseover.	
#showtooltip Lightning Bolt
/cast [mod:shift,@mouseover,harm,nodead] Lightning Bolt; [mod:ctrl] Chain Lightning; [mod:alt,@mouseover,harm,nodead] Chain Lightning; Lightning Bolt
@Class-wide PvP	Flame Shock on target, mouseover or last target	spell_fire_flameshock	Flame Shock your target, your mouseover with Shift or your last target with Ctrl, then swap back, to spread damage over time in a fight.	Ctrl swaps to your last target and back, so it needs a last target in range
#showtooltip Flame Shock
/targetlasttarget [mod:ctrl]
/cast [mod:shift,@mouseover,harm,nodead][] Flame Shock
/targetlasttarget [mod:ctrl]
@Class-wide PvP	Cancel your cast for Grounding or Tremor	spell_nature_groundingtotem	Stops the spell you're casting so Grounding Totem goes down the moment you see a Polymorph or Fear start. Shift drops Tremor Totem instead when a Warlock or Priest is about to fear.	Grounding Totem learned at 30. A press still cancels your cast while Grounding is on cooldown.
#showtooltip [mod:shift] Tremor Totem; Grounding Totem
/stopcasting
/cast [mod:shift] Tremor Totem; Grounding Totem
@Class-wide PvP	Rank 1 Flame Shock to keep stealth away	spell_fire_flameshock	A cheap rank 1 Flame Shock on your mouseover or target. The burn keeps a Rogue or Druid in combat and breaks stealth as it ticks, so they can't hide until it wears off.	
#showtooltip Flame Shock
/cast [@mouseover,harm,nodead][] Flame Shock(Rank 1)
@Class-wide PvP	Rank 1 Earth Shock on your focus	spell_nature_earthshock	Stop your cast and interrupt your focus with the cheapest Earth Shock while your target stays selected. It has a 20 yard range. With no focus it shocks your target.	Earth Shock learned; a focus set with the focus key
#showtooltip Earth Shock
/stopcasting
/cast [@focus,harm,nodead][] Earth Shock(Rank 1)
@Class-wide PvP	Purge your focus	spell_nature_purge	Strip buffs from your focus without swapping to it, such as a healer you want kept bare. With no focus set it purges your target.	Purge learned (level 12); a focus set with the focus key
#showtooltip Purge
/cast [@focus,harm,nodead][] Purge
@Elemental PvP	Lightning Bolt with Flame Shock on the same key	spell_nature_lightning	Lightning Bolt your target. Ctrl puts Flame Shock on your target and Shift puts it on your mouseover, so you can keep a burn on their healer while you cast.	Flame Shock learned
#showtooltip Lightning Bolt
/cast [mod:shift,@mouseover,harm,nodead][mod:ctrl] Flame Shock; Lightning Bolt
@Elemental PvP	Lightning Mastery, trinkets and Lightning Bolt	spell_nature_unrelentingstorm	Fires Lightning Mastery, both trinkets and your Orc or Troll racial, then starts Lightning Bolt, or Chain Lightning with Shift. For 15 sec Bolt casts 0.5 sec faster and Chain Lightning has no cooldown.	Lightning Mastery talent; Chain Lightning (32) for Shift. Blood Fury is for Orcs and Berserking for Trolls; for other races those lines just fail. If Mastery is on cooldown the cast still starts.
#showtooltip Lightning Mastery
/cast Lightning Mastery
/use 13
/use 14
/cast Berserking
/cast Blood Fury
/cast [mod:shift] Chain Lightning; Lightning Bolt
@Elemental PvP	Lightning Mastery into Chain Lightning	spell_nature_chainlightning	Lightning Mastery takes Chain Lightning's cooldown away for 15 sec, so this pops it and casts Chain Lightning on your mouseover or target. Keep pressing in a group fight.	Lightning Mastery talent and Chain Lightning, learned at 32
#showtooltip Chain Lightning
/cast Lightning Mastery
/cast [@mouseover,harm,nodead][] Chain Lightning
@Elemental PvP	Lightning Bolt with a cancel on Shift	spell_nature_lightning	Start Lightning Bolt to draw an interrupt and press with Shift to cancel it. A kick on Bolt locks your Nature spells, heals included, so make them waste it.	
#showtooltip Lightning Bolt
/stopcasting [mod:shift]
/cast [nomod] Lightning Bolt
@Elemental PvP	Stop casting and root melee with Earthbind	spell_nature_strengthofearthtotem02	When melee reach you mid-cast, this cancels the cast and drops Earthbind Totem, which roots enemies near you for 5 sec with Earthbound. Shift Frost Shocks your mouseover or target instead.	Earthbound talent for the root; without it Earthbind only slows
#showtooltip [mod:shift] Frost Shock; Earthbind Totem
/stopcasting
/cast [mod:shift,@mouseover,harm,nodead][mod:shift] Frost Shock; Earthbind Totem
@Elemental PvP	Pull your totems to you, then Fire Nova	spell_fire_sealoffire	Shift casts Totemic Call, which moves your totems to where you stand. A plain press sets off Fire Nova at your Fire totem, so you can carry Magma Totem into a group and detonate it.	A Fire totem down for Fire Nova. Totemic Call has a 30 sec cooldown.
#showtooltip [mod:shift] Totemic Call; Fire Nova
/cast [mod:shift] Totemic Call; Fire Nova
@Enhancement PvP	Stormstrike, Earth Shock and Frost Shock in melee	ability_shaman_stormstrike	Stormstrike to open, Shift for the Earth Shock that gets its 20% bonus and Ctrl for a Frost Shock slow; each one starts your swings.	Stormstrike talent. It's a 16-point talent, so you can take it at 25 (Blizzard, 7 October).
#showtooltip Stormstrike
/startattack
/cast [mod:shift] Earth Shock; [mod:ctrl] Frost Shock; Stormstrike
@Enhancement PvP	Ghost Wolf in, Stormstrike out	ability_shaman_stormstrike	Shift turns you into a Ghost Wolf to close the gap. A plain press leaves the wolf, starts your swings and Stormstrikes in one go.	Stormstrike talent. Improved Ghost Wolf takes up to 3 sec off the wolf's cast and lets you use it indoors.
#showtooltip [mod:shift] Ghost Wolf; Stormstrike
/cancelform [form,nomod]
/startattack [nomod]
/cast [mod:shift,noform] Ghost Wolf; [nomod] Stormstrike
@Enhancement PvP	Stormstrike, with Ctrl to add your cooldowns	ability_shaman_stormstrike	A plain press starts your swings and Stormstrikes. Hold Ctrl when you go for the kill to add Rage of the Farseer and both trinkets on the same press.	Stormstrike and Rage of the Farseer talents
#showtooltip Stormstrike
/startattack
/cast [mod:ctrl] Rage of the Farseer
/use [mod:ctrl] 13
/use [mod:ctrl] 14
/cast Stormstrike
@Enhancement PvP	Stormstrike and Earth Shock on your mouseover	ability_shaman_stormstrike	Stormstrike the enemy under your cursor, such as a healer beside your target, and Shift follows with Earth Shock on the same enemy while its 20% bonus is up. With no mouseover both hit your target.	Stormstrike talent. You have to be in melee range of the enemy you're pointing at.
#showtooltip [mod:shift] Earth Shock; Stormstrike
/startattack
/cast [mod:shift,@mouseover,harm,nodead][mod:shift] Earth Shock; [@mouseover,harm,nodead][] Stormstrike
@Enhancement PvP	Two-hander, or one-hander and shield	classicon_shaman	Equips your two-hander for Stormstrike and Windfury, or with Shift your one-hander and shield when melee or Hunters focus you. Put your own item names in place of the three placeholders.	A two-hander, a one-hander and a shield in your bags. Imbues stay on the weapon you cast them on, so imbue both before the fight.
#showtooltip
/equip [nomod] Two-Hander Name
/equipslot [mod:shift] 16 One-Hand Name
/equipslot [mod:shift] 17 Shield Name
@Enhancement PvP	Imbue for the weapon in your hand	spell_nature_cyclone	Windfury Weapon on your two-hander, or Frostbrand Weapon when you have a shield on, so its slow procs help you peel while you defend.	Windfury Weapon learned at 30. If the imbue asks for a weapon, click your main hand. Elemental Weapons makes both imbues hit harder.
#showtooltip [equipped:Shields] Frostbrand Weapon; Windfury Weapon
/cast [equipped:Shields] Frostbrand Weapon; Windfury Weapon
@Enhancement PvP	Earthbind or Frost Shock and keep swinging	spell_nature_strengthofearthtotem02	Drops Earthbind Totem at your feet so a kiting target can't walk out of melee, or Shift Frost Shocks your target. Both start your swings, and Earth's Grasp widens the totem's reach.	
#showtooltip [mod:shift] Frost Shock; Earthbind Totem
/startattack
/cast [mod:shift] Frost Shock; Earthbind Totem
@Restoration PvP	Nature's Swiftness into an instant nuke	spell_nature_ravenform	Nature's Swiftness makes the next spell instant: Lightning Bolt on your enemy, Chain Lightning with Shift or Healing Wave on you with Alt.	Nature's Swiftness talent. If it's on cooldown the spell is a normal cast.
#showtooltip Nature's Swiftness
/cast Nature's Swiftness
/cast [mod:alt,@player] Healing Wave; [mod:shift,harm,nodead] Chain Lightning; [harm,nodead] Lightning Bolt
@Restoration PvP	Riptide, or Chain Heal on the same friend	spell_nature_riptide	Riptide on your mouseover, target or you, and Shift casts Chain Heal on the same friend, which lands 25% stronger on a Riptide target.	Riptide talent and Chain Heal learned
#showtooltip Riptide
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help,nodead] Chain Heal; [@mouseover,help,nodead][help,nodead][@player] Riptide
@Restoration PvP	Instant Riptide that drops the wolf and your cast	spell_nature_riptide	Leaves Ghost Wolf, cancels the heal you're casting and lands Riptide on your mouseover, friendly target or you. Shift and Ctrl send it to your first and second party members.	Riptide talent. It only heals over time now, on a 12 sec cooldown, and a press still cancels your cast while it's cooling down.
#showtooltip Riptide
/cancelform [form]
/stopcasting
/cast [mod:shift,@party1][mod:ctrl,@party2][@mouseover,help,nodead][help,nodead][@player] Riptide
@Restoration PvP	Nature's Swiftness Healing Wave on a party member	spell_nature_ravenform	Stops your cast, then Nature's Swiftness makes Healing Wave instant on your mouseover, friendly target or you. Shift and Ctrl send it to party members 1 and 2, Alt to yourself.	Nature's Swiftness talent. If it's on cooldown you start a normal Healing Wave, and pressing again restarts it.
#showtooltip Nature's Swiftness
/stopcasting
/cast Nature's Swiftness
/cast [mod:shift,@party1][mod:ctrl,@party2][mod:alt,@player][@mouseover,help,nodead][help,nodead][@player] Healing Wave
@Restoration PvP	Lesser Healing Wave on your party from the keyboard	spell_nature_healingwavelesser	Fast heal on your mouseover, friendly target or you, or on party members 1, 2 and 3 with Shift, Ctrl and Alt, so you can keep your eyes on the fight instead of the frames.	
#showtooltip Lesser Healing Wave
/cast [mod:shift,@party1][mod:ctrl,@party2][mod:alt,@party3][@mouseover,help,nodead][help,nodead][@player] Lesser Healing Wave
@Restoration PvP	Heal whoever your enemy target is hitting	classicon_shaman	Keep the enemy selected and heal the friend they're attacking: Lesser Healing Wave, Shift for Healing Wave, Ctrl for Chain Heal or Alt for Riptide.	An enemy target that is attacking a friend. Chain Heal is learned at 40 and Riptide is a talent.
#showtooltip
/cast [mod:shift,@targettarget,help,nodead] Healing Wave; [mod:ctrl,@targettarget,help,nodead] Chain Heal; [mod:alt,@targettarget,help,nodead] Riptide; [@targettarget,help,nodead] Lesser Healing Wave
@Restoration PvP	Shock or Purge the enemy your friend is fighting	classicon_shaman	Keep a friend targeted for healing and still interrupt: rank 1 Earth Shock on your mouseover, or on the enemy your friendly target is attacking. Shift purges the same enemy.	Purge learned at 12. Cancels your current cast.
#showtooltip
/stopcasting
/cast [mod:shift,@mouseover,harm,nodead][mod:shift,@targettarget,harm,nodead][mod:shift,harm,nodead] Purge; [@mouseover,harm,nodead][@targettarget,harm,nodead][harm,nodead] Earth Shock(Rank 1)
@Restoration PvP	Mana Tide Totem and a mana potion together	spell_frost_summonwaterelemental	Drops Mana Tide Totem and drinks a mana potion on the same press when a long fight drains you. With 5 health the totem dies to any area damage, so drop it once you are clear of it.	Mana Tide Totem talent and its Water Totem tool. Put the potion you carry in place of Major Mana Potion.
#showtooltip Mana Tide Totem
/cast Mana Tide Totem
/use Major Mana Potion
]=]

D.WARLOCK = [=[
@Class-wide	Mouseover Fear	spell_shadow_possession	Fear another enemy without losing your main target.	Fear learned
#showtooltip Fear
/cast [@mouseover,harm,nodead][] Fear
@Class-wide	Call your demon back	spell_shadow_summonimp	Stop its attack and bring it back before it breaks crowd control or pulls another enemy.	A living demon
/petpassive
/petfollow
@Class-wide	Summon a demon with modifier keys	classicon_warlock	Summon your Voidwalker, or hold a modifier to call a different demon instead.	Each demon's summon learned. The Incubus is its own summon in Forever and isn't on this button. We haven't confirmed the Soul Shard cost of each summon
#showtooltip
/cast [mod:shift] Summon Imp; [mod:ctrl] Summon Succubus; [mod:alt] Summon Felhunter; Summon Voidwalker
@Class-wide	Pick your curse with a modifier key	classicon_warlock	Curse your mouseover or target with Curse of the Elements, or hold a modifier for Weakness, Recklessness or Tongues.	Each curse learned (Elements at 20, Tongues at 26). Blizzard removed Curse of Shadow, and Curse of the Elements now covers every magic school
#showtooltip
/cast [mod:shift,@mouseover,harm,nodead][mod:shift] Curse of Weakness; [mod:ctrl,@mouseover,harm,nodead][mod:ctrl] Curse of Recklessness; [mod:alt] Curse of Tongues; [@mouseover,harm,nodead][] Curse of the Elements
@Class-wide	Dot sequence for leveling	classicon_warlock	Send your demon in, then press repeatedly to run Immolate, Bane of Agony and Corruption and finish with your wand.	Bane of Agony learned (level 8); a wand equipped for the last step; a demon out
#showtooltip
/petattack [harm,nodead]
/castsequence reset=target Immolate, Bane of Agony, Corruption, !Shoot
@Class-wide	Wand without toggling it off	classicon_warlock	Start your wand and keep pressing the button without switching Shoot off again.	A wand equipped. Players report a live bug where a second press sometimes stops the wand anyway
#showtooltip 18
/cast !Shoot
@Class-wide	Use your Healthstone	classicon_warlock	Use whichever Healthstone you're carrying, and hold Shift to start Drain Life in the same press.	A Healthstone in your bags (Create Healthstone at 10)
#showtooltip
/use Major Healthstone
/use Greater Healthstone
/use Healthstone
/use Lesser Healthstone
/use Minor Healthstone
/cast [mod:shift] Drain Life
@Class-wide	Soulstone your mouseover or target	classicon_warlock	Use your Soulstone on the friendly player under your cursor, or on your target if nothing's hovered.	A Soulstone in your bags (Create Soulstone at 18)
#showtooltip
/use [@mouseover,help,nodead][] Major Soulstone
/use [@mouseover,help,nodead][] Greater Soulstone
/use [@mouseover,help,nodead][] Soulstone
/use [@mouseover,help,nodead][] Lesser Soulstone
/use [@mouseover,help,nodead][] Minor Soulstone
@Class-wide	Create your stones with one button	classicon_warlock	Create a Healthstone, or hold a modifier to create a Soulstone, Spellstone or Firestone instead.	Each Create spell learned (Soulstone 18, Firestone 28, Spellstone 36). Firestone and Spellstone are weapon imbues in Forever and stack with wizard oil
#showtooltip
/cast [mod:shift] Create Soulstone; [mod:ctrl] Create Spellstone; [mod:alt] Create Firestone; Create Healthstone
@Class-wide	Announce Ritual of Summoning	spell_shadow_twilight	Tell your party who you're summoning, then start the ritual on your target.	A party member targeted, plus two more players to click the portal
#showtooltip Ritual of Summoning
/party Summoning %t, please click the portal
/cast Ritual of Summoning
@Class-wide	Demon Armor, Shift for Shadow Ward	spell_shadow_ragingscream	Refresh Demon Armor, or hold Shift for Shadow Ward before incoming Shadow damage. Each press casts only the spell you choose.	Demon Armor and Shadow Ward learned
#showtooltip [mod:shift] Shadow Ward; Demon Armor
/cast [mod:shift] Shadow Ward; Demon Armor
@Class-wide	Set your focus, Ctrl to clear it	classicon_warlock	Make whoever is under your cursor, or your target, your focus, so your focus Fear, Banish and Spell Lock keys have something to aim at. Hold Ctrl to clear it.	No spell. Forever has a focus target, which Classic Era never had
/clearfocus [mod:ctrl]
/stopmacro [mod:ctrl]
/focus [@mouseover,exists,nodead][]
@Class-wide	Rain of Fire at your cursor	spell_shadow_rainoffire	Rain of Fire starts where your cursor is the moment you press, and pressing again during the channel won't restart it.	Rain of Fire learned (level 20)
#showtooltip Rain of Fire
/cast [@cursor,nochanneling:Rain of Fire] Rain of Fire
@Affliction	Mouseover Bane of Agony	spell_shadow_curseofsargeras	Apply Forever's renamed damage-over-time spell to a mouseover or your target.	Bane of Agony learned
#showtooltip Bane of Agony
/cast [@mouseover,harm,nodead][] Bane of Agony
@Affliction	Mouseover Bane of Doom	spell_shadow_auraofdarkness	Bane of Doom on your mouseover or target: one big hit after 1 min, so save it for enemies that live that long. It can't be cast on players.	Bane of Doom learned (level 60). It takes the Bane slot on that enemy, so Bane of Agony can't share it
#showtooltip Bane of Doom
/cast [@mouseover,harm,nodead][] Bane of Doom
@Affliction	Mouseover Corruption	spell_shadow_abominationexplosion	Spread Corruption without switching away from your main target.	
#showtooltip Corruption
/cast [@mouseover,harm,nodead][] Corruption
@Affliction	Mouseover Siphon Life	spell_shadow_requiem	Put Siphon Life on your mouseover without changing target, or on your target if nothing's hovered.	Siphon Life talent (level 30)
#showtooltip Siphon Life
/cast [@mouseover,harm,nodead][] Siphon Life
@Affliction	Corruption, Bane of Agony, Siphon Life, Wrack	classicon_warlock	Send your demon in and press repeatedly to lay your dots one after another and finish with Wrack.	Siphon Life and Wrack learned (Wrack needs Siphon Life, level 40); a demon out
#showtooltip
/petattack [harm,nodead]
/castsequence reset=target Corruption, Bane of Agony, Siphon Life, Wrack
@Affliction	Amplify Curse into Bane of Agony	spell_shadow_curseofsargeras	Pop Amplify Curse and start Bane of Agony in one press, which Forever's Amplify Curse now boosts by 50%.	Amplify Curse talent
#showtooltip Bane of Agony
/cast Amplify Curse
/cast Bane of Agony
@Affliction	One button for your channels	classicon_warlock	Start Drain Life, Drain Soul or Wrack from one button without restarting a channel you're already in, and use Alt for Life Tap.	Wrack learned (level 40)
#showtooltip
/cast [mod:alt] Life Tap; [nochanneling,mod:ctrl] Wrack; [nochanneling,mod:shift] Drain Soul; [nochanneling] Drain Life
@Affliction	Mouseover Drain Soul	spell_shadow_haunting	Drain Soul your mouseover or target for a shot at a Soul Shard, without restarting a channel you're already in.	Drain Soul learned; only non-trivial targets can give a shard
#showtooltip Drain Soul
/cast [nochanneling,@mouseover,harm,nodead][nochanneling] Drain Soul
@Affliction	Send your demon, then open with a dot	classicon_warlock	Send your demon at the target and open with Corruption, or with Bane of Agony or Immolate on a modifier.	A demon out
#showtooltip
/petattack [harm,nodead]
/cast [mod:shift] Bane of Agony; [mod:ctrl] Immolate; Corruption
@Demonology	Health Funnel, Shift to stop	spell_shadow_lifedrain	Channel into your living demon. Repeated presses won't restart Health Funnel; hold Shift to stop once your pet is healthy.	Health Funnel learned; living pet
#showtooltip Health Funnel
/stopcasting [mod:shift]
/stopmacro [mod:shift]
/cast [@pet,exists,nodead,nochanneling:Health Funnel] Health Funnel
@Demonology	Mouseover Subjugate Demon	spell_shadow_enslavedemon	Use Forever's renamed demon control spell on a mouseover.	Subjugate Demon learned
#showtooltip Subjugate Demon
/cast [@mouseover,harm,nodead][] Subjugate Demon
@Demonology	Fel Domination and summon	classicon_warlock	Fire Fel Domination and start the summon in the same press: Voidwalker, or a modifier for another demon.	Fel Domination talent (level 25) and each demon learned. Its cooldown is 5 minutes in Forever
#showtooltip
/cast Fel Domination
/cast [mod:shift] Summon Imp; [mod:ctrl] Summon Succubus; [mod:alt] Summon Felhunter; Summon Voidwalker
@Demonology	Sacrifice, then summon a different demon	spell_shadow_psychicscream	Sacrifice your demon for its 2 hour effect and summon another one straight away.	Demonic Sacrifice and Demonic Pact talents, with a demon out. Pact needs 31 Demonology points, level 40 in the planner; we haven't tested when it unlocks in game. Summoning the demon you sacrificed ends the effect.
#showtooltip Demonic Sacrifice
/cast Demonic Sacrifice
/cast [mod:shift] Summon Imp; [mod:ctrl] Summon Voidwalker; [mod:alt] Summon Succubus; Summon Felhunter
@Demonology	Summon your Succubus or Incubus	classicon_warlock	Summon your Succubus, or hold Shift for the Incubus, which is its own summon in Forever.	Summon Succubus and Summon Incubus, both learned at 20. Either one gives the Fire damage sacrifice
#showtooltip
/cast [mod:shift] Summon Incubus; Summon Succubus
@Demonology	Mouseover Banish	spell_shadow_cripple	Banish a demon or elemental under your cursor without leaving your main target.	Banish learned; it only works on Demons and Elementals
#showtooltip Banish
/cast [@mouseover,harm,nodead][] Banish
@Demonology	Banish your focus	spell_shadow_cripple	Keep a demon or elemental banished without leaving your kill target. With no focus set it banishes your mouseover, then your target.	Banish learned; it only works on Demons and Elementals
#showtooltip Banish
/cast [@focus,harm,nodead][@mouseover,harm,nodead][] Banish
@Demonology	Summon your Voidwalker or call it back	spell_shadow_summonvoidwalker	Summon the Voidwalker when it's missing or dead, otherwise send it back to your side.	Summon Voidwalker learned (level 10)
#showtooltip Summon Voidwalker
/cast [nopet][@pet,dead] Summon Voidwalker
/petfollow [pet]
@Demonology	Unending Breath and Detect Invisibility	classicon_warlock	Give Unending Breath to your mouseover, friendly target or yourself, and hold Shift for Detect Invisibility instead.	
#showtooltip
/cast [mod:shift,@mouseover,help,nodead][mod:shift,help][mod:shift,@player] Detect Invisibility; [@mouseover,help,nodead][help][@player] Unending Breath
@Demonology	Voidwalker Torment on your mouseover or target	classicon_warlock	Taunt your mouseover with the Voidwalker, or the enemy you're targeting.	A living Voidwalker (level 10)
#showtooltip Torment
/cast [@mouseover,harm,nodead][] Torment
@Demonology	Inferno at your cursor	spell_shadow_summoninfernal	Calls the Infernal down on the spot under your cursor, stunning enemies there for 2 sec. You command it for 5 min.	Inferno learned (level 50); outdoors only, on a 1 hour cooldown
#showtooltip Inferno
/cast [@cursor] Inferno
@Demonology	Consume Shadows without the Voidwalker running off	classicon_warlock	Heal your Voidwalker between pulls. Players report that with an enemy targeted it runs off to attack instead; aiming the cast at nothing stops that for most of them.	A living Voidwalker with Consume Shadows on its pet bar
#showtooltip Consume Shadows
/cast [@none] Consume Shadows
@Destruction	Shadow Bolt and pet attack	spell_shadow_shadowbolt	Send your demon at the enemy as you begin Shadow Bolt.	Living demon for the pet command
#showtooltip Shadow Bolt
/petattack
/cast Shadow Bolt
@Destruction	Mouseover Immolate	spell_fire_immolation	Apply Immolate to another enemy without changing targets.	Immolate learned
#showtooltip Immolate
/cast [@mouseover,harm,nodead][] Immolate
@Destruction	Mouseover Conflagrate	spell_fire_fireball	Conflagrate a mouseover that's carrying your Immolate, or your target if nothing's hovered.	Conflagrate talent, which you can reach at level 25 in Forever
#showtooltip Conflagrate
/cast [@mouseover,harm,nodead][] Conflagrate
@Destruction	Immolate, then Incinerate	classicon_warlock	Send your demon in and press repeatedly: Immolate first, then five Incinerates that hit harder while Immolate is on the target.	Incinerate talent (level 40); a demon out
#showtooltip
/petattack [harm,nodead]
/castsequence reset=target Immolate, Incinerate, Incinerate, Incinerate, Incinerate, Incinerate
@Destruction	Mouseover Shadowburn	spell_shadow_scourgebuild	Finish a mouseover with Shadowburn, and you get a Soul Shard back if it dies within 8 seconds.	Shadowburn talent and a Soul Shard to cast it
#showtooltip Shadowburn
/cast [@mouseover,harm,nodead][] Shadowburn
@Destruction	Hellfire on and off	spell_fire_incinerate	Start Hellfire and press again to stop it, since it burns you as well as nearby enemies. It can critically strike after the October 1 update.	Hellfire learned (level 30)
#showtooltip Hellfire
/stopcasting [channeling:Hellfire]
/stopmacro [channeling:Hellfire]
/cast Hellfire
@Destruction	Mouseover Bane of Havoc	ability_warlock_baneofhavoc	Put Bane of Havoc on the enemy under your cursor, or on your target, so 15% of your damage to other targets also hits it.	Bane of Havoc talent. It takes the Bane slot on that enemy, so Bane of Agony can't share it
#showtooltip Bane of Havoc
/cast [@mouseover,harm,nodead][] Bane of Havoc
@Destruction	Pick your nuke with a modifier key	classicon_warlock	Cast Shadow Bolt, or hold a modifier for Incinerate, Conflagrate or Shadowburn.	Incinerate, Conflagrate and Shadowburn talents, and a Soul Shard for Shadowburn
#showtooltip
/cast [mod:shift] Incinerate; [mod:ctrl] Conflagrate; [mod:alt] Shadowburn; Shadow Bolt
@Destruction	Shadow Bolt with an Imp Firebolt command	spell_shadow_shadowbolt	Cast Shadow Bolt at your target and request Firebolt at your Imp's current enemy. This doesn't send the Imp to a new target or bypass its mana, cast time or cooldown.	A living Imp with Firebolt learned and an enemy target
#showtooltip Shadow Bolt
/cast [harm,nodead] Shadow Bolt
/cast [@pettarget,harm,nodead] Firebolt
@Class-wide PvP	Drop your cast and Fear	spell_shadow_possession	Cancel whatever you're casting, hop off your mount and Fear your target, or your mouseover with Shift.	Fear learned
#showtooltip Fear
/dismount
/stopcasting
/cast [mod:shift,@mouseover,harm,nodead][] Fear
@Class-wide PvP	Death Coil or Howl of Terror	classicon_warlock	Cancel your cast and Death Coil your target, or your mouseover with Shift, or Howl of Terror with Ctrl.	Death Coil (level 42) and Howl of Terror (level 40) learned. Death Coil has a 2 minute cooldown
#showtooltip
/stopcasting
/cast [mod:ctrl] Howl of Terror; [mod:shift,@mouseover,harm,nodead][] Death Coil
@Class-wide PvP	Curse of Tongues, Exhaustion, Weakness or Elements	classicon_warlock	Curse your mouseover or target with Tongues, or hold a modifier for Exhaustion, Weakness or the Elements.	Curse of Exhaustion talent (level 25); Tongues at 26
#showtooltip
/cast [mod:shift,@mouseover,harm,nodead][mod:shift] Curse of Exhaustion; [mod:ctrl,@mouseover,harm,nodead][mod:ctrl] Curse of Weakness; [mod:alt] Curse of the Elements; [@mouseover,harm,nodead][] Curse of Tongues
@Class-wide PvP	Drain Life, Drain Mana or Life Tap	classicon_warlock	Drain Life your target without restarting the channel, or hold a modifier for a mouseover, Drain Mana or Life Tap.	Drain Mana learned (level 24). Blizzard removed Dark Pact, so Alt is Life Tap
#showtooltip
/cast [mod:alt] Life Tap; [nochanneling,mod:ctrl] Drain Mana; [nochanneling,mod:shift,@mouseover,harm,nodead][nochanneling] Drain Life
@Class-wide PvP	Pet attack, recall and passive on one key	classicon_warlock	Send your demon at your target, or your mouseover with Shift, call it back with Ctrl or set it to passive with Alt.	A living demon
/petattack [mod:shift,@mouseover,harm,nodead][nomod:ctrl,nomod:alt,harm,nodead]
/petfollow [mod:ctrl]
/petpassive [mod:alt]
@Class-wide PvP	Drop your cast and Shadow Ward	spell_shadow_antishadow	Cancel your cast and put up Shadow Ward when a shadow caster starts on you.	Shadow Ward learned (level 32). It has a 30 second cooldown
#showtooltip Shadow Ward
/stopcasting
/cast Shadow Ward
@Class-wide PvP	Assist, then curse or Bane	classicon_warlock	Assist the friendly player you're targeting and open with Bane of Agony on their target, or a curse on a modifier.	A friendly player targeted; Curse of Exhaustion talent for Ctrl
#showtooltip
/assist [help,nodead]
/cast [harm,nodead,mod:shift] Curse of Tongues; [harm,nodead,mod:ctrl] Curse of Exhaustion; [harm,nodead] Bane of Agony
@Class-wide PvP	Death Coil or Fear your last target	classicon_warlock	Cancel your cast, Death Coil your previous target and swing back to your current one, or hold Shift to Fear the previous target instead.	Death Coil learned (level 42); a previous target to swap to
#showtooltip
/stopcasting
/targetlasttarget
/cast [mod:shift] Fear; Death Coil
/targetlasttarget
@Class-wide PvP	Break free with your racial	classicon_warlock	Press to use whichever of these racials your warlock has: Will to Survive, Will of the Forsaken, Escape Artist or Shatter Curse.	A Human (removes Stuns), Undead (removes Charm, Fear and Sleep), Gnome (breaks movement-impairing effects) or Orc (removes Curses and Banes) warlock. The other lines do nothing for your race
#showtooltip
/cast Will to Survive
/cast Will of the Forsaken
/cast Escape Artist
/cast Shatter Curse
@Class-wide PvP	Felhunter Spell Lock on your mouseover or target	classicon_warlock	Send the Felhunter's Spell Lock at your mouseover with Shift, or at whatever it's already fighting.	A living Felhunter (level 30)
#showtooltip Spell Lock
/cast [mod:shift,@mouseover,harm,nodead][@pettarget,harm,nodead][] Spell Lock
@Class-wide PvP	Felhunter Devour Magic on yourself or a friend	classicon_warlock	Devour Magic your mouseover or target, or yourself with Shift.	A living Felhunter
#showtooltip Devour Magic
/cast [mod:shift,@player][@mouseover,exists,nodead][] Devour Magic
@Class-wide PvP	Felhunter Devour Magic on your party	classicon_warlock	Clear a magic effect off your first party member without targeting them, or hold a modifier for the second, third or fourth. In a battleground raid that's your own group of five.	A living Felhunter. Party members are numbered in the order the default party frames list them
#showtooltip Devour Magic
/cast [mod:shift,@party2][mod:ctrl,@party3][mod:alt,@party4][@party1] Devour Magic
@Class-wide PvP	Seduction on your mouseover or target	classicon_warlock	Send your Succubus or Incubus at your mouseover with Shift, or at the enemy it's already fighting.	A living Succubus or Incubus
#showtooltip Seduction
/cast [mod:shift,@mouseover,harm,nodead][@pettarget,harm,nodead][] Seduction
@Class-wide PvP	Seduce your mouseover and Fear your target	spell_shadow_possession	Hover a second enemy and press: your Succubus seduces that one while you start Fear on your target. With nothing hovered it's a plain Fear.	A living Succubus and Fear learned. Damage on either enemy can break the effect
#showtooltip Fear
/cast [@mouseover,harm,nodead] Seduction
/cast Fear
@Class-wide PvP	Your demon's key ability on one button	classicon_warlock	Press for Fire Shield, Sacrifice, Spell Lock or Seduction, whichever your current demon has.	A living demon
#showtooltip
/cast [pet:imp] Fire Shield; [pet:voidwalker] Sacrifice; [pet:felhunter] Spell Lock; [pet:succubus/incubus] Seduction
@Class-wide PvP	Rank 1 Rain of Fire to flush stealth	classicon_warlock	Drop the cheapest Rain of Fire on a flag room or a node you're guarding. Its ticks pull any rogue or druid inside out of stealth. Click the ground to place it.	Rain of Fire learned (level 20). Rank 1 costs 295 Mana, against 1,185 for rank 4
#showtooltip
/cast Rain of Fire(Rank 1)
@Class-wide PvP	Fear your focus	spell_shadow_possession	Drop your cast and Fear your focus, so you can keep an off-target feared without swapping. With no focus it fears your target.	Fear learned; a focus set with the focus key
#showtooltip Fear
/stopcasting
/cast [@focus,harm,nodead][] Fear
@Class-wide PvP	Spell Lock your focus	classicon_warlock	Your Felhunter interrupts and silences your focus, such as their healer, whatever you have targeted. With no focus it locks your target.	A living Felhunter (level 30); a focus set with the focus key
#showtooltip Spell Lock
/cast [@focus,harm,nodead][] Spell Lock
@Affliction PvP	Spread dots with one button	classicon_warlock	Put Corruption on your mouseover or target, or hold a modifier for Bane of Agony or Siphon Life.	Siphon Life talent (level 30). Bane of Agony can sit on the same player as a curse
#showtooltip
/cast [mod:shift,@mouseover,harm,nodead][mod:shift] Bane of Agony; [mod:ctrl,@mouseover,harm,nodead][mod:ctrl] Siphon Life; [@mouseover,harm,nodead][] Corruption
@Affliction PvP	Instant dot sequence for kiting	classicon_warlock	Press while you run: Curse of Exhaustion, Corruption, Bane of Agony, then Siphon Life on your target. Hold Shift to lead with Curse of Tongues on a caster.	Curse of Exhaustion and Siphon Life talents, and 5 points in Improved Corruption so Corruption is instant. In Forever a Bane and a Curse can sit on the same enemy. It starts over when you change target or leave combat
#showtooltip
/castsequence [mod:shift] reset=target/combat Curse of Tongues, Corruption, Bane of Agony, Siphon Life; reset=target/combat Curse of Exhaustion, Corruption, Bane of Agony, Siphon Life
@Affliction PvP	Amplify Curse into Curse of Exhaustion	spell_shadow_grimward	Cancel your cast, pop Amplify Curse and slow your mouseover or target with Curse of Exhaustion. If Amplify is cooling down you still get the slow.	Amplify Curse and Curse of Exhaustion talents. Amplify makes the slow stronger and has a 3 minute cooldown. Pressed in the first 1.5 seconds of another cast, the curse doesn't go out, so press again
#showtooltip Curse of Exhaustion
/stopcasting
/cast Amplify Curse
/cast [@mouseover,harm,nodead][] Curse of Exhaustion
@Affliction PvP	Amplify Curse into Curse of Weakness	spell_shadow_curseofmannoroth	Pop Amplify Curse and put Curse of Weakness on the rogue or warrior hitting you, on your mouseover or target. Amplify makes the curse 50% stronger.	Amplify Curse talent (3 minute cooldown). In Forever Curse of Weakness lowers the Physical damage the enemy deals. You get one curse per enemy, so it replaces Exhaustion or Tongues
#showtooltip Curse of Weakness
/cast Amplify Curse
/cast [@mouseover,harm,nodead][] Curse of Weakness
@Affliction PvP	Instant Shadow Bolt when Shadow Trance procs	spell_shadow_shadowbolt	When Shadow Trance lights up, press to stop your drain or cast and fire the instant Shadow Bolt at your target, or at your mouseover with Shift.	Nightfall talent. Without Shadow Trance it starts a normal 3 second Shadow Bolt. Pressed in the first 1.5 seconds of a drain or cast, it only cancels that
#showtooltip Shadow Bolt
/stopcasting
/cast [mod:shift,@mouseover,harm,nodead][] Shadow Bolt
@Affliction PvP	Rank 1 Corruption to keep stealthers out	spell_shadow_abominationexplosion	Tag a rogue or druid on your mouseover or target with rank 1 Corruption, which costs 35 Mana. Its ticks keep knocking them out of stealth, and each one can still trigger Nightfall.	5 points in Improved Corruption, or it's a 2 second cast. A higher rank of your own Corruption already on that enemy blocks it
#showtooltip Corruption
/cast [@mouseover,harm,nodead][] Corruption(Rank 1)
@Affliction PvP	Mouseover Wrack without clipping it	ability_deathknight_hemorrhagicfever	Channel Wrack on your mouseover or target once your dots are ticking. Presses during the channel won't restart it.	Wrack talent (needs Siphon Life, level 40). For its 6 seconds your Corruption, Siphon Life and Bane of Agony on that enemy tick twice as often
#showtooltip Wrack
/cast [nochanneling:Wrack,@mouseover,harm,nodead][nochanneling:Wrack] Wrack
@Demonology PvP	Soul Link, or Fel Domination and a new demon	classicon_warlock	With a demon out it casts Soul Link. With none it summons a Felhunter, or a Voidwalker with Shift, using Fel Domination first in combat.	Soul Link (level 30) and Fel Domination talents. Soul Link ends when your demon dies, so press again once the new one is out. With 2 points in Master Summoner the fast summon takes about half a second
#showtooltip
/cast [pet] Soul Link
/stopmacro [@pet,exists,nodead]
/cast [combat] Fel Domination
/cast [mod:shift] Summon Voidwalker; Summon Felhunter
@Demonology PvP	Spell Lock, or Fel Domination for a new Felhunter	classicon_warlock	With your Felhunter out it Spell Locks the enemy it's fighting, or your mouseover with Shift. Without one it summons a Felhunter, with Fel Domination first in combat.	Fel Domination talent and Summon Felhunter (level 30). Any other demon you have out gets replaced. Improved Felhunter takes up to 6 seconds off Spell Lock's cooldown
#showtooltip
/cast [pet:felhunter,mod:shift,@mouseover,harm,nodead][pet:felhunter,@pettarget,harm,nodead][pet:felhunter] Spell Lock
/stopmacro [pet:felhunter]
/cast [combat] Fel Domination
/cast Summon Felhunter
@Demonology PvP	Sacrifice, Fel Domination and re-summon	classicon_warlock	In a fight, sacrifice the Voidwalker for its shield and bring a new one back fast.	A living Voidwalker and the Fel Domination talent (level 25). The Sacrifice shield now scales with 10% of your spell healing
#showtooltip Sacrifice
/stopmacro [nocombat][nopet:voidwalker]
/cast Sacrifice
/cast Fel Domination
/cast Summon Voidwalker
@Demonology PvP	Sacrifice mid-fight and bring a new demon fast	spell_shadow_psychicscream	Sacrifice your demon, then Fel Domination and a Voidwalker in the same press, or a modifier for another demon. A sacrificed Felhunter restores 3% of your health every 4 seconds.	Demonic Sacrifice, Fel Domination and Demonic Pact talents, with a demon out. Pact keeps the effect when a different demon arrives; summoning the one you sacrificed ends it
#showtooltip Demonic Sacrifice
/stopmacro [nopet]
/cast Demonic Sacrifice
/cast Fel Domination
/cast [mod:shift] Summon Felhunter; [mod:ctrl] Summon Succubus; Summon Voidwalker
@Demonology PvP	Health Funnel, Shift to sacrifice instead	spell_shadow_lifedrain	Keep your demon up with Health Funnel without restarting the channel. If it's going down anyway, hold Shift to sacrifice it for the 2 hour effect.	Demonic Sacrifice talent and a living demon. Without Demonic Pact, summoning any demon ends the effect
#showtooltip [mod:shift] Demonic Sacrifice; Health Funnel
/cast [mod:shift] Demonic Sacrifice; [@pet,exists,nodead,nochanneling:Health Funnel] Health Funnel
@Demonology PvP	Brand an enemy with Searing Pain for your demon	spell_fire_soulburn	Send your demon at your mouseover or target and Searing Pain it, so the demon's next few hits on that enemy deal extra Fire or Shadow damage.	Demonic Brand talent and a demon out. The brand lasts 10 seconds and covers up to 6 pet attacks at 3 points
#showtooltip Searing Pain
/petattack [@mouseover,harm,nodead][harm,nodead]
/cast [@mouseover,harm,nodead][] Searing Pain
@Demonology PvP	Searing Pain into a Decimation Soul Fire	classicon_warlock	Hold Shift for Searing Pain on an enemy under 35% health, then press for Soul Fire, which Decimation makes faster and free of shards for 10 seconds.	Decimation talent and Soul Fire (level 48). At 2 points Decimation also cuts Soul Fire's 1 minute cooldown by 90%. Shadow Bolt triggers it as well
#showtooltip
/cast [mod:shift] Searing Pain; Soul Fire
@Destruction PvP	Trinkets, racial and a nuke	classicon_warlock	Use both trinkets and your Orc or Troll racial, then cast Shadow Bolt, or a modifier for Conflagrate or Shadowburn.	On-use trinkets if you have them; Blood Fury (Orc) or Berserking (Troll) if that's your race; Conflagrate and Shadowburn talents for the modifiers
#showtooltip
/use 13
/use 14
/cast Blood Fury
/cast Berserking
/cast [mod:shift] Conflagrate; [mod:ctrl] Shadowburn; Shadow Bolt
@Destruction PvP	Immolate, Conflagrate, Shadowburn burst	classicon_warlock	Press it three times for Immolate, Conflagrate and Shadowburn on your target, or hold Shift to lead with Curse of the Elements. Changing target starts it over.	Conflagrate and Shadowburn talents and a Soul Shard. If Conflagrate or Shadowburn is still cooling down, that press does nothing until it's ready
#showtooltip
/castsequence [mod:shift] reset=target Curse of the Elements, Immolate, Conflagrate, Shadowburn; reset=target Immolate, Conflagrate, Shadowburn
@Destruction PvP	Drop your cast and Shadowburn	spell_shadow_scourgebuild	Cancel your Shadow Bolt and finish your target with an instant Shadowburn before the heal lands, or your mouseover with Shift.	Shadowburn talent and a Soul Shard; 15 second cooldown. Pressed in the first 1.5 seconds of another cast, it only cancels that cast
#showtooltip Shadowburn
/stopcasting
/cast [mod:shift,@mouseover,harm,nodead][] Shadowburn
@Destruction PvP	Drop your cast and Conflagrate a runner	spell_fire_fireball	Cancel your cast and Conflagrate your target, or your mouseover with Shift. With 5 points in Aftermath every Conflagrate dazes them, slowing them by 50% for 5 seconds.	Conflagrate talent and your Immolate on the target; Aftermath for the daze. Pressed in the first 1.5 seconds of another cast, it only cancels that cast
#showtooltip Conflagrate
/stopcasting
/cast [mod:shift,@mouseover,harm,nodead][] Conflagrate
@Destruction PvP	Mouseover Searing Pain	spell_fire_soulburn	Searing Pain your mouseover or target. It's your shortest cast, so it's the one to keep going while someone's hitting you.	Searing Pain learned (level 18). Agonizing Flames adds up to 10% crit to it and Intensity helps it through pushback
#showtooltip Searing Pain
/cast [@mouseover,harm,nodead][] Searing Pain
@Destruction PvP	Bane of Havoc or Bane of Agony on one key	classicon_warlock	Put Bane of Havoc on your mouseover or target, such as their healer, so 15% of your damage to other enemies hits it too. Hold Shift for Bane of Agony on your target.	Bane of Havoc talent. Havoc sits on one enemy at a time, and each enemy holds one Bane from you
#showtooltip
/cast [mod:shift] Bane of Agony; [@mouseover,harm,nodead][] Bane of Havoc
@Destruction PvP	Soul Fire opener with your demon sent in	spell_fire_fireball02	Open on an enemy who hasn't seen you: your demon runs in as Soul Fire starts. Pyroclasm gives the hit a chance to stun.	Soul Fire (level 48), which costs a Soul Shard and has a 1 minute cooldown. Pyroclasm adds the stun chance, and 5 points in Bane take 2 seconds off its 6 second cast
#showtooltip Soul Fire
/stopmacro [noharm][dead]
/petattack
/cast Soul Fire
]=]

D.WARRIOR = [=[
@Class-wide	Charge and start attacking	ability_warrior_charge	Get off your mount, start swinging and Charge in one press.	Battle Stance (Defensive Stance with Vanguard); out of combat. If the macro answers "Spell not learned", shift-click Charge from your spellbook into it. Players have reported that error since 22 November
#showtooltip Charge
/dismount
/startattack
/cast Charge
@Class-wide	Charge out of combat, Intercept in it	classicon_warrior	Charge from Battle Stance out of combat and Intercept from Berserker Stance in combat. If you're in the wrong stance the press swaps first, then press again.	Charge and Intercept learned. If the macro answers "Spell not learned", shift-click Charge from your spellbook into it. Players have reported that error since 22 November
#show [combat] Intercept; Charge
/startattack
/cast [nocombat,stance:1] Charge; [combat,stance:3] Intercept; [nocombat,nostance:1] Battle Stance; [combat,nostance:3] Berserker Stance
@Class-wide	Victory Rush after a kill	ability_warrior_devastate	Use the new follow-up strike within 20 seconds of defeating a non-trivial enemy; it also heals you for 10% of your maximum health.	Victory Rush learned; a qualifying recent kill
#showtooltip Victory Rush
/startattack
/cast Victory Rush
@Class-wide	Berserker Rage with a stance swap	spell_nature_ancestralguardian	Swap into Berserker Stance if you aren't in it and use Berserker Rage, which makes you immune to Fear and Incapacitate for 10 sec.	Berserker Stance. Learned at 30
#showtooltip Berserker Rage
/cast [nostance:3] Berserker Stance
/cast Berserker Rage
@Class-wide	Execute your target or mouseover	inv_sword_48	Start attacking and Execute a target under 20% health, or your mouseover with Shift. From Defensive Stance it swaps to Battle Stance first.	Battle or Berserker Stance; target under 20% health
#showtooltip Execute
/startattack
/cast [stance:2] Battle Stance
/cast [mod:shift,@mouseover,harm,nodead] Execute; Execute
@Class-wide	Heroic Strike or Cleave	ability_rogue_ambush	Start attacking and queue Heroic Strike on your next swing, or Cleave with Shift when a second enemy is close by.	
#showtooltip [mod:shift] Cleave; Heroic Strike
/startattack
/cast [mod:shift] Cleave; Heroic Strike
@Class-wide	Use both trinkets	classicon_warrior	Use your top and bottom trinkets together.	Trinkets equipped in both slots
#showtooltip
/use 13
/use 14
@Class-wide	Bloodrage and a Rage Potion	ability_racial_bloodrage	Bloodrage and a Rage Potion together, so the potion's 20 to 40 Rage lands on top of Bloodrage's.	Rage Potion in your bags (an Alchemy craft)
#showtooltip Bloodrage
/cast Bloodrage
/use Rage Potion
@Class-wide	Battle Shout, Shift for Demoralizing Shout	ability_warrior_battleshout	Refresh Battle Shout, or hold Shift to weaken nearby enemies with Demoralizing Shout. You choose which shout to spend Rage on.	Both shouts learned
#showtooltip [mod:shift] Demoralizing Shout; Battle Shout
/cast [mod:shift] Demoralizing Shout; Battle Shout
@Class-wide	Set your focus, Ctrl to clear it	classicon_warrior	Make whoever is under your cursor, or your target, your focus, so your focus Pummel and Intercept keys have something to aim at. Hold Ctrl to clear it.	No spell. Forever has a focus target, which Classic Era never had
/clearfocus [mod:ctrl]
/stopmacro [mod:ctrl]
/focus [@mouseover,exists,nodead][]
@Class-wide	Slam, Ctrl for Execute	ability_warrior_decisivestrike	Slam with your swings kept on, and hold Ctrl for Execute once the enemy is low. Slam has a 15 sec cooldown in Forever.	Slam learned (level 20); Execute (level 24) for Ctrl, in Battle or Berserker Stance
#showtooltip [mod:ctrl] Execute; Slam
/startattack
/cast [mod:ctrl] Execute; Slam
@Class-wide	Swap gear sets with your stance	ability_warrior_offensivestance	Equips your gear set called Damage and goes to Battle Stance. Hold Ctrl for the set called Tank and Defensive Stance. Save sets under those names, or put your own names in.	Two saved gear sets, named Damage and Tank here
#showtooltip [mod:ctrl] Defensive Stance; Battle Stance
/equipset [mod:ctrl] Tank; Damage
/cast [mod:ctrl,nostance:2] Defensive Stance; [nomod,nostance:1] Battle Stance
@Arms	Overpower stance	ability_meleedamage	Swap to Battle Stance if you aren't in it, then Overpower after a dodge or when Bloodthrill opens the window. If you swap, press again to cast.	Battle Stance; target dodged or a Bloodthrill proc; Overpower learned
#showtooltip Overpower
/startattack
/cast [nostance:1] Battle Stance
/cast Overpower
@Arms	Spearing Strike	inv_spear_01	Start swinging and use Spearing Strike, which hits Giants, Dragonkin and mounted enemies harder and dismounts riders.	Spearing Strike talent; Battle Stance. The October 1 update removed the two-handed weapon requirement
#showtooltip Spearing Strike
/startattack
/cast Spearing Strike
@Arms	Victory Rush, Overpower, Mortal Strike	ability_warrior_savageblow	One button for whatever is ready: Victory Rush after a kill, Overpower when Bloodthrill or a dodge opens it, then Mortal Strike.	Mortal Strike talent; Battle Stance; Bloodthrill talent for the extra Overpower windows
#showtooltip Mortal Strike
/startattack
/cast [nostance:1] Battle Stance
/cast Victory Rush
/cast Overpower
/cast Mortal Strike
@Arms	Mortal Strike, Hamstring on Shift	ability_warrior_savageblow	Start attacking and use Mortal Strike, or Hamstring with Shift to slow a runner.	Mortal Strike talent; Battle Stance for Hamstring
#showtooltip [mod:shift] Hamstring; Mortal Strike
/startattack
/cast [mod:shift] Hamstring; Mortal Strike
@Arms	Rend your target or mouseover	ability_gouge	Start attacking and Rend your target, or your mouseover with Shift. Bloodthrill only works on enemies that have your Rend on them.	Battle or Defensive Stance
#showtooltip Rend
/startattack
/cast [mod:shift,@mouseover,harm,nodead] Rend; Rend
@Arms	Sweeping Strikes with a stance swap	ability_rogue_slicedice	Swap to Battle Stance if you need to and start Sweeping Strikes, so your next 5 melee attacks hit a second enemy.	Sweeping Strikes talent; it needs Battle Stance
#showtooltip Sweeping Strikes
/cast [nostance:1] Battle Stance
/cast Sweeping Strikes
@Arms	Charge, then Hamstring	ability_shockwave	Charge when you're out of combat, and once you're fighting the same key Hamstrings.	Battle Stance. If the macro answers "Spell not learned", shift-click Charge from your spellbook into it. Players have reported that error since 22 November
#showtooltip [nocombat] Charge; Hamstring
/startattack
/cast [nocombat] Charge
/cast Hamstring
@Arms	Retaliation with a stance swap	ability_warrior_challange	Swap to Battle Stance if needed and use Retaliation: up to 30 melee counterattacks over 15 sec. Its 15 minute cooldown is independent of Shield Wall and Recklessness.	Battle Stance
#showtooltip Retaliation
/cast [nostance:1] Battle Stance
/cast Retaliation
@Arms	Swap to your two-hander	ability_warrior_offensivestance	Equip your two-hander and drop into Battle Stance. Put your own weapon's name where it says Two-Hander Name.	A two-handed weapon in your bags
#showtooltip Battle Stance
/equip Two-Hander Name
/cast [nostance:1] Battle Stance
@Fury	Bloodthirst and auto attack	spell_nature_bloodlust	Start your swings and use Bloodthirst, which now also gives 10% movement speed for 10 sec. Hold Shift to queue Heroic Strike as well.	Bloodthirst talent
#showtooltip Bloodthirst
/startattack
/cast Bloodthirst
/cast [mod:shift] Heroic Strike
@Fury	Whirlwind stance	ability_whirlwind	Enter Berserker Stance if you need to and use Whirlwind. If it only swaps stance, press again.	Berserker Stance and Whirlwind learned
#showtooltip Whirlwind
/cast [nostance:3] Berserker Stance
/cast Whirlwind
@Fury	Execute, Bloodthirst, Whirlwind	spell_nature_bloodlust	One button for whatever is ready: Execute under 20% health, then Bloodthirst, then Whirlwind.	Bloodthirst talent; Berserker Stance
#showtooltip Bloodthirst
/startattack
/cast [nostance:3] Berserker Stance
/cast Execute
/cast Bloodthirst
/cast Whirlwind
@Fury	Whirlwind into Cleave	ability_whirlwind	Whirlwind now strikes with both weapons without a talent, and Cleave on the next swing catches the second enemy too.	Berserker Stance; a second enemy close by
#showtooltip Whirlwind
/startattack
/cast [nostance:3] Berserker Stance
/cast Whirlwind
/cast Cleave
@Fury	Death Wish then Recklessness	classicon_warrior	First press starts Death Wish, the next starts Recklessness, and both trinkets fire each time. Death Wish now makes you take 5% more damage.	Death Wish talent; Berserker Stance
#showtooltip
/castsequence reset=30 Death Wish, Recklessness
/use 13
/use 14
@Fury	Recklessness from any stance	ability_criticalstrike	Use Recklessness from Berserker Stance; otherwise the first press swaps stance. Its cooldown is independent of Shield Wall and Retaliation.	Recklessness learned
#showtooltip Recklessness
/cast [stance:3] Recklessness; Berserker Stance
@Fury	Bloodrage and Berserker Rage	spell_nature_ancestralguardian	Start a pull with Bloodrage and Berserker Rage together. Improved Berserker Rage adds Rage the moment you use it.	Berserker Stance; Improved Berserker Rage for instant Rage
#showtooltip Berserker Rage
/cast [nostance:3] Berserker Stance
/cast Bloodrage
/cast Berserker Rage
@Fury	Mouseover Pummel	inv_gauntlets_04	Start attacking and Pummel the enemy under your cursor, or your target, from Berserker Stance.	Pummel learned
#showtooltip Pummel
/startattack
/cast [nostance:3] Berserker Stance
/cast [@mouseover,harm,nodead][] Pummel
@Protection	Mouseover Taunt	spell_nature_reincarnation	Taunt the enemy under your cursor without dropping your current target.	Defensive Stance and Taunt learned
#showtooltip Taunt
/cast [@mouseover,harm,nodead][] Taunt
@Protection	Taunt, Ctrl for Challenging Shout	spell_nature_reincarnation	Taunt your mouseover or target, and hold Ctrl for Challenging Shout when the whole pack is loose. Challenging Shout has a 10 min cooldown.	Defensive Stance for Taunt; Challenging Shout learned (level 26)
#showtooltip [mod:ctrl] Challenging Shout; Taunt
/cast [mod:ctrl] Challenging Shout; [@mouseover,harm,nodead][] Taunt
@Protection	Mouseover Shield Bash	ability_warrior_shieldbash	Interrupt a nearby caster under your cursor, or your target.	Shield equipped; Shield Bash learned
#showtooltip Shield Bash
/cast [@mouseover,harm,nodead][] Shield Bash
@Protection	Mouseover Sunder Armor	ability_warrior_sunder	Sunder your mouseover or target for armor reduction and threat. It remains usable for threat under a stronger Expose Armor.	
#showtooltip Sunder Armor
/startattack
/cast [@mouseover,harm,nodead][] Sunder Armor
@Protection	Revenge, Shield Block on Shift	ability_warrior_revenge	Revenge when a block, dodge or parry lets you. Hold Shift to Shield Block first, which now blocks up to 2 attacks over 7 sec.	Shield equipped; Defensive Stance
#showtooltip Revenge
/startattack
/cast [mod:shift,equipped:Shields] Shield Block
/cast Revenge
@Protection	Shield Slam, Revenge, Sunder Armor	inv_shield_05	Shield Slam when it's ready, then Revenge after a block, dodge or parry, then Sunder Armor.	Shield Slam talent; shield equipped; Defensive Stance
#showtooltip Shield Slam
/startattack
/cast Shield Slam
/cast Revenge
/cast Sunder Armor
@Protection	Thunder Clap from Defensive Stance	spell_nature_thunderclap	Thunder Clap works from Defensive Stance, so tanks don't have to swap to Battle Stance. Pressed from Berserker Stance it swaps you to Battle Stance instead.	Battle or Defensive Stance
#showtooltip Thunder Clap
/startattack
/cast [nostance:3] Thunder Clap; Battle Stance
@Protection	Shield Wall, Last Stand on Shift	ability_warrior_shieldwall	Swap to Defensive Stance if needed and use Shield Wall (60% less damage for 12 sec). Shift adds Last Stand. Shield Wall's 15 minute cooldown is independent of Retaliation and Recklessness.	Shield equipped; Last Stand talent for Shift
#showtooltip Shield Wall
/cast [mod:shift] Last Stand
/cast [nostance:2] Defensive Stance
/cast Shield Wall
@Protection	Charge and Bloodrage from Defensive Stance	ability_warrior_charge	Charge without leaving Defensive Stance, then Bloodrage as you land. Charge goes first because Bloodrage counts as being in combat.	Vanguard talent; Defensive Stance; out of combat. If the macro answers "Spell not learned", shift-click Charge from your spellbook into it. Players have reported that error since 22 November
#showtooltip Charge
/dismount
/cast [nocombat] Charge
/cast [nocombat] Bloodrage
@Protection	Swap to sword and board	ability_warrior_defensivestance	Put your one-hander and shield on and drop into Defensive Stance. Put your own weapon and shield names in place of One-Hand Name and Shield Name.	A one-handed weapon and a shield in your bags
#showtooltip Defensive Stance
/equipslot [noequipped:Shields] 16 One-Hand Name
/equip [noequipped:Shields] Shield Name
/cast [nostance:2] Defensive Stance
@Protection	Battle Stance into mouseover Mocking Blow	ability_warrior_punishingblow	Switch to Battle Stance, then Mocking Blow a hostile mouseover or target. Press again after the stance cooldown if needed. Its brief forced attack is different from Taunt's threat match.	Mocking Blow learned; enough Rage after the stance change
#showtooltip Mocking Blow
/cast [nostance:1] Battle Stance
/cast [stance:1,@mouseover,harm,nodead][stance:1,harm,nodead] Mocking Blow
@Protection	Skull your target, Ctrl for cross	classicon_warrior	Puts the skull on your target so the group knows what dies first, or the cross with Ctrl for the one after. Press it again on the same enemy to take the mark off.	A target. In a raid you need lead or assist to place marks
/tm [mod:ctrl] 7; 8
@Class-wide PvP	One-button interrupt	classicon_warrior	Shield Bash with a shield in Battle or Defensive Stance, Pummel in Berserker Stance. Without a shield it swaps you to Berserker Stance first. It also stops your own Slam.	Shield Bash and Pummel learned
#showtooltip
/stopcasting
/cast [mod:shift,@mouseover,harm,nodead,equipped:Shields,stance:1/2] Shield Bash; [mod:shift,@mouseover,harm,nodead,stance:3] Pummel; [equipped:Shields,stance:1/2] Shield Bash; [stance:3] Pummel; Berserker Stance
@Class-wide PvP	Intercept your target or mouseover	ability_rogue_sprint	Swap to Berserker Stance if needed and Intercept for a 3 sec stun. Hold Shift to pick your mouseover.	Intercept learned; Berserker Stance
#showtooltip Intercept
/cast [nostance:3] Berserker Stance
/cast [mod:shift,@mouseover,harm,nodead] Intercept; Intercept
@Class-wide PvP	Intercept, then Hamstring when you land	ability_rogue_sprint	Swap to Berserker Stance if you need to and Intercept for the 3 sec stun. Press again once you reach them to Hamstring before they can run.	Intercept learned; Berserker Stance
#showtooltip Intercept
/startattack
/cast [nostance:3] Berserker Stance
/cast Intercept
/cast Hamstring
@Class-wide PvP	Hamstring, Piercing Howl on Ctrl	ability_shockwave	Slow your target, or your mouseover with Shift. Ctrl dazes everything close to you with Piercing Howl instead.	Battle or Berserker Stance for Hamstring; Piercing Howl talent for Ctrl
#showtooltip Hamstring
/startattack
/cast [mod:ctrl] Piercing Howl; [mod:shift,@mouseover,harm,nodead] Hamstring; Hamstring
@Class-wide PvP	Intimidating Shout without swinging	ability_golemthunderclap	Stop your auto attack so you don't hit the enemies you just scared, then Intimidating Shout your target, or your mouseover with Shift.	
#showtooltip Intimidating Shout
/stopattack
/cast [mod:shift,@mouseover,harm,nodead] Intimidating Shout; Intimidating Shout
@Class-wide PvP	Intimidating Shout, bandage on Shift	classicon_warrior	Stop swinging and Intimidating Shout your target, then hold Shift to bandage yourself while they run. Damage breaks the bandage, so watch for DoTs. Put in the bandage you carry.	First Aid; Heavy Runecloth Bandage, or swap in the bandage you carry
#showtooltip
/stopattack
/use [mod:shift,@player] Heavy Runecloth Bandage
/cast [nomod] Intimidating Shout
@Class-wide PvP	Disarm from Defensive Stance	ability_warrior_disarm	Swap into Defensive Stance if you aren't in it and Disarm your target for 10 sec, or your mouseover with Shift.	Disarm learned; Defensive Stance
#showtooltip Disarm
/cast [nostance:2] Defensive Stance
/cast [mod:shift,@mouseover,harm,nodead] Disarm; Disarm
@Class-wide PvP	Nearest enemy, or back to your last one	classicon_warrior	Pick the nearest enemy if you don't have a live one and start attacking. Hold Shift to go back to your previous enemy instead.	
#showtooltip Attack
/targetlastenemy [mod:shift]
/targetenemy [nomod,noharm][nomod,dead]
/startattack
@Class-wide PvP	Drop Blessing of Protection and attack	classicon_warrior	A friendly Paladin's Blessing of Protection stops you attacking. This cancels it and starts your swings again.	
#showtooltip Attack
/cancelaura Blessing of Protection
/startattack
@Class-wide PvP	Berserker Rage, trinket on Ctrl	spell_nature_ancestralguardian	Berserker Rage against Fear and Incapacitate, swapping to Berserker Stance first if needed. Hold Ctrl to use your top trinket instead.	Berserker Stance; a PvP trinket in your top trinket slot for Ctrl
#showtooltip Berserker Rage
/cast [nomod:ctrl,nostance:3] Berserker Stance
/cast [nomod:ctrl] Berserker Rage
/use [mod:ctrl] 13
@Class-wide PvP	Will to Survive, trinket on Ctrl	classicon_warrior	Human racial that removes all Stun effects. Hold Ctrl to use your top trinket instead and keep the racial for later.	Human; a PvP trinket in your top trinket slot for Ctrl
#showtooltip Will to Survive
/cast [nomod:ctrl] Will to Survive
/use [mod:ctrl] 13
@Class-wide PvP	Free Action Potion, Swiftness Potion on Shift	classicon_warrior	Drink a Free Action Potion before a root or stun lands, or a Swiftness Potion with Shift to catch a runner. Potions share a cooldown, so it's one or the other.	Free Action Potion and Swiftness Potion in your bags (Alchemy crafts)
#showtooltip
/use [mod:shift] Swiftness Potion; Free Action Potion
@Class-wide PvP	All three stances on one key	ability_warrior_offensivestance	Battle Stance on a plain press, Defensive with Shift and Berserker with Ctrl. Stances have a 1 sec cooldown and you keep up to 10 Rage when you swap.	
#showtooltip [mod:shift] Defensive Stance; [mod:ctrl] Berserker Stance; Battle Stance
/cast [mod:shift] Defensive Stance; [mod:ctrl] Berserker Stance; Battle Stance
@Class-wide PvP	The big cooldown for your stance	classicon_warrior	Retaliation in Battle Stance, Shield Wall (15 min cooldown now) in Defensive Stance with a shield, Recklessness in Berserker Stance. In Defensive Stance without a shield it swaps you to Battle Stance.	Retaliation, Shield Wall and Recklessness learned
#showtooltip
/cast [stance:1] Retaliation; [stance:2,equipped:Shields] Shield Wall; [stance:2,noequipped:Shields] Battle Stance; [stance:3] Recklessness
@Class-wide PvP	Shield Wall with a shield swap	ability_warrior_shieldwall	Equip your one-hander and shield if you don't have a shield on, swap into Defensive Stance and use Shield Wall. Put your own item names in.	A one-handed weapon and a shield in your bags
#showtooltip Shield Wall
/equipslot [noequipped:Shields] 16 One-Hand Name
/equip [noequipped:Shields] Shield Name
/cast [nostance:2] Defensive Stance
/cast Shield Wall
@Class-wide PvP	Pummel your focus	inv_gauntlets_04	Swap to Berserker Stance if you need to and Pummel your focus without leaving your target. You have to be in melee range of it. With no focus it hits your target.	Pummel learned (level 38); Berserker Stance; a focus set with the focus key
#showtooltip Pummel
/cast [nostance:3] Berserker Stance
/cast [@focus,harm,nodead][] Pummel
@Class-wide PvP	Intercept your focus	ability_rogue_sprint	Swap to Berserker Stance if you need to and Intercept your focus, such as a healer running away, while your target stays selected.	Intercept learned (level 30); Berserker Stance; a focus set with the focus key
#showtooltip Intercept
/cast [nostance:3] Berserker Stance
/cast [@focus,harm,nodead][] Intercept
@Arms PvP	Mortal Strike a healer	ability_warrior_savageblow	Mortal Strike your target, or your mouseover with Shift, to cut that enemy's healing by 50% for 10 sec.	Mortal Strike talent
#showtooltip Mortal Strike
/startattack
/cast [mod:shift,@mouseover,harm,nodead] Mortal Strike; Mortal Strike
@Arms PvP	Mortal Strike, back to your two-hander first	ability_warrior_savageblow	If you're still on sword and board after a Shield Wall or Shield Bash, this puts your two-hander back on and Mortal Strikes. If only the swap happens, press again.	Mortal Strike talent; a two-handed weapon in your bags. Put its name where it says Two-Hander Name
#showtooltip Mortal Strike
/startattack
/equip [equipped:Shields] Two-Hander Name
/cast Mortal Strike
@Arms PvP	Sweeping Strikes and Mortal Strike together	ability_rogue_slicedice	Use it when two enemies stand together, like a healer next to your target. Sweeping Strikes is off the global cooldown, so both go out on one press if you have 60 Rage.	Sweeping Strikes and Mortal Strike talents; Battle Stance
#showtooltip Sweeping Strikes
/startattack
/cast [nostance:1] Battle Stance
/cast Sweeping Strikes
/cast Mortal Strike
@Arms PvP	Overpower your target or mouseover	ability_meleedamage	Swap to Battle Stance if needed and Overpower the enemy who dodged, or your mouseover with Shift. With Bloodthrill, enemies carrying your Rend can open it too.	Battle Stance; the enemy dodged, or a Bloodthrill proc
#showtooltip Overpower
/startattack
/cast [nostance:1] Battle Stance
/cast [mod:shift,@mouseover,harm,nodead] Overpower; Overpower
@Arms PvP	Spearing Strike a rider	inv_spear_01	Spearing Strike your target, or your mouseover with Shift, to knock a mounted enemy off their mount.	Spearing Strike talent; Battle Stance. The October 1 update removed the two-handed weapon requirement
#showtooltip Spearing Strike
/startattack
/cast [mod:shift,@mouseover,harm,nodead] Spearing Strike; Spearing Strike
@Arms PvP	Charge a rider, then Spearing Strike	inv_spear_01	Charge a mounted enemy while you're out of combat, then press again to knock them off their mount with Spearing Strike. Once you're in combat the key is just Spearing Strike.	Spearing Strike talent; Battle Stance; out of combat for Charge. If the macro answers "Spell not learned", shift-click Charge from your spellbook into it. Players have reported that error since 22 November
#showtooltip Spearing Strike
/dismount
/startattack
/cast [nostance:1] Battle Stance
/cast [nocombat] Charge
/cast Spearing Strike
@Arms PvP	Shield Bash with a shield swap	ability_warrior_shieldbash	Put your one-hander and shield on and Shield Bash from Battle Stance, so you don't have to dance to Berserker for Pummel. If only the swap happens, press again to bash.	Shield Bash learned; a one-handed weapon and a shield in your bags. Put their names in place of One-Hand Name and Shield Name
#showtooltip Shield Bash
/stopcasting [noequipped:Shields]
/equipslot [noequipped:Shields] 16 One-Hand Name
/equip [noequipped:Shields] Shield Name
/cast [stance:3] Battle Stance
/cast Shield Bash
@Arms PvP	Disarm and back to Battle Stance	ability_warrior_disarm	Press once to go to Defensive Stance, again to Disarm and drop straight back into Battle Stance. Improved Tactical Mastery lets you keep up to 25 Rage through each swap.	Disarm learned; a target holding a weapon
#showtooltip Disarm
/startattack
/cast [stance:2] Disarm
/cast [stance:2] Battle Stance; Defensive Stance
@Arms PvP	Berserker Rage and back to Battle Stance	spell_nature_ancestralguardian	Press once before a Fear to get into Berserker Stance, again to use Berserker Rage and go straight back to Battle Stance. The immunity stays with you after the swap.	Berserker Rage learned
#showtooltip Berserker Rage
/cast [stance:3] Berserker Rage
/cast [stance:3] Battle Stance; Berserker Stance
@Fury PvP	Berserker Rage out of a root, then Intercept	spell_nature_ancestralguardian	With Improved Berserker Rage, Berserker Rage clears roots and slows and gives you 10 Rage, then Intercept goes on the same press. If Intercept doesn't go off, press again.	Improved Berserker Rage talent; Berserker Stance; Intercept learned
#showtooltip Berserker Rage
/cast [nostance:3] Berserker Stance
/cast Berserker Rage
/cast Intercept
@Fury PvP	Bloodrage, Death Wish and your bottom trinket	spell_shadow_deathpact	Burst with Fear immunity: Bloodrage pays for Death Wish and your bottom trinket goes with it, so the top slot stays free for your PvP trinket. Death Wish now makes you take 5% more damage.	Death Wish talent; an on-use trinket in your bottom slot
#showtooltip Death Wish
/cast Bloodrage
/cast Death Wish
/use 14
@Fury PvP	Bloodthirst, Hamstring on Shift	spell_nature_bloodlust	Bloodthirst your target, or Hamstring with Shift to slow a runner. Bloodthirst also gives you 10% run speed for 10 sec, which helps you stay on someone who's kiting.	Bloodthirst talent; Battle or Berserker Stance for Hamstring
#showtooltip [mod:shift] Hamstring; Bloodthirst
/startattack
/cast [mod:shift] Hamstring; Bloodthirst
@Fury PvP	Intercept, then Bloodthirst when you land	ability_rogue_sprint	Swap to Berserker Stance if needed and Intercept, then press again once you reach them to Bloodthirst. Its run speed helps you stick once the stun wears off.	Bloodthirst talent; Intercept learned; Berserker Stance
#showtooltip Intercept
/startattack
/cast [nostance:3] Berserker Stance
/cast Intercept
/cast Bloodthirst
@Fury PvP	Piercing Howl, Intimidating Shout on Shift	spell_shadow_deathscream	Daze every enemy within 10 yards with Piercing Howl, or hold Shift to stop swinging and Intimidating Shout your target, which also scares up to five enemies within 8 yards of you.	Piercing Howl talent
#showtooltip [mod:shift] Intimidating Shout; Piercing Howl
/stopattack [mod:shift]
/cast [mod:shift] Intimidating Shout; Piercing Howl
@Fury PvP	Off-hand to shield and back	classicon_warrior	Swap your off-hand weapon for a shield, or back again, and leave your main hand alone. Handy before a Shield Wall or Shield Block. Put your own item names in.	Dual Wield; a shield and your off-hand weapon in your bags
#showtooltip
/equipslot [equipped:Shields] 17 Off-Hand Name; 17 Shield Name
@Protection PvP	Concussion Blow target or mouseover	ability_thunderbolt	Stun your target for 5 sec, or your mouseover with Shift. It doesn't use the global cooldown, so you can follow it with another attack.	Concussion Blow talent
#showtooltip Concussion Blow
/cast [mod:shift,@mouseover,harm,nodead] Concussion Blow; Concussion Blow
@Protection PvP	Concussion Blow into Shield Slam	ability_thunderbolt	Stun and Shield Slam on one press. Concussion Blow doesn't use the global cooldown, so Shield Slam can follow it straight away.	Concussion Blow and Shield Slam talents; a shield equipped
#showtooltip Concussion Blow
/startattack
/cast Concussion Blow
/cast Shield Slam
@Protection PvP	Shield Slam a buff off your target or mouseover	inv_shield_05	Shield Slam your target, or your mouseover with Shift. It has a 50% chance to strip one magic effect, so it's worth pressing on a shielded Priest or a Paladin with Blessing of Freedom.	Shield Slam talent; a shield equipped
#showtooltip Shield Slam
/startattack
/cast [mod:shift,@mouseover,harm,nodead] Shield Slam; Shield Slam
@Protection PvP	Charge from Defensive Stance into Concussion Blow	ability_warrior_charge	With Vanguard you can Charge out of combat without leaving Defensive Stance. Press again when you land to Concussion Blow them for 5 sec.	Vanguard and Concussion Blow talents; Defensive Stance; out of combat for Charge. If the macro answers "Spell not learned", shift-click Charge from your spellbook into it. Players have reported that error since 22 November
#showtooltip Charge
/dismount
/startattack
/cast [nocombat] Charge
/cast Concussion Blow
@Protection PvP	Hamstring and back to Defensive Stance	ability_shockwave	Hamstring doesn't work in Defensive Stance. Press once to go to Battle Stance, again to Hamstring and step straight back into Defensive. Shift picks your mouseover.	Hamstring learned
#showtooltip Hamstring
/startattack
/cast [stance:1,mod:shift,@mouseover,harm,nodead] Hamstring; [stance:1] Hamstring
/cast [stance:1] Defensive Stance; Battle Stance
@Protection PvP	Intercept and back to Defensive Stance	ability_rogue_sprint	Press once to go to Berserker Stance, again to Intercept and drop straight back into Defensive. If Intercept isn't ready, the second press only takes you back.	Intercept learned; 10 Rage for Intercept
#showtooltip Intercept
/startattack
/cast [stance:3] Intercept
/cast [stance:3] Defensive Stance; Berserker Stance
@Protection PvP	Last Stand and a healing potion	spell_holy_ashestoashes	Last Stand and a healing potion on one press when you're about to drop, say while carrying a flag. Put in the potion you carry.	Last Stand talent; a Greater Healing Potion, or swap in the one you carry
#showtooltip Last Stand
/cast Last Stand
/use Greater Healing Potion
]=]
