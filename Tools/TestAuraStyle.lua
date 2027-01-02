-- Actual cosmetic module and player-level hook; native content is deliberately
-- changed between hovers to check that the skin never replaces text or actions.
local checks=0
local function equal(got,want,label)
 checks=checks+1;assert(got==want,label..": expected "..tostring(want)..", got "..tostring(got))
end
local all={}
local function Frame(parent)
 local f={parent=parent,shown=true,alpha=1,w=30,h=30,scripts={},hooks={},colour={1,1,1}}
 function f:Fire(event,...)
  if self.scripts[event]then self.scripts[event](self,...)end
  for _,fn in ipairs(self.hooks[event]or{})do fn(self,...)end
 end
 function f:SetScript(event,fn)self.scripts[event]=fn end
 function f:HookScript(event,fn)self.hooks[event]=self.hooks[event]or{};table.insert(self.hooks[event],fn)end
  function f:SetShown(v)self.shown=v end
  function f:IsShown()return self.shown end
 function f:Hide()self.shown=false;self:Fire("OnHide")end
 function f:Show()self.shown=true;self:Fire("OnShow")end
 function f:GetAlpha()return self.alpha end
 function f:SetAlpha(a)self.alpha=a end
 function f:SetBackdrop(data)self.backdrop=data end
 function f:SetBackdropColor(...)self.background={...}end
 function f:SetBackdropBorderColor(...)self.borderColour={...}end
 function f:SetAllPoints(target)self.target=target end
 function f:SetFrameLevel(level)self.level=level end
 function f:GetFrameLevel()return self.level or 10 end
 function f:GetOwner()return self.owner end
 function f:RegisterEvent()end
 function f:SetTexture(file)self.texture=file;self.atlas=nil end
 function f:SetAtlas(atlas)self.atlas=atlas;self.texture=nil end
 function f:SetTexCoord(...)self.coords={...}end
 function f:CreateTexture(_,layer,_,sub)local t=Frame(self);t.layer,t.sublevel=layer,sub;return t end
 function f:SetColorTexture(...)self.solid={...}end
 function f:SetVertexColor(...)self.colour={...}end
 function f:SetTextColor(...)self.colour={...}end
 function f:GetTextColor()return table.unpack(self.colour)end
 function f:SetText(text)self.text=text end
 function f:ClearAllPoints()self.points={};self.anchors={}end
 function f:SetPoint(...)
  self.points={...};self.anchors=self.anchors or{};self.anchors[self.points[1]]=self.points
 end
 function f:SetSize(w,h)self.w,self.h=w,h end
 function f:GetWidth()self.dimensionReads=(self.dimensionReads or 0)+1;return self.w end
 function f:GetHeight()self.dimensionReads=(self.dimensionReads or 0)+1;return self.h end
 all[#all+1]=f;return f
end
CreateFrame=function(_,_,parent)return Frame(parent)end
local hooks=0
hooksecurefunc=function(t,key,fn)
 if type(t)=="string"then fn=key;key=t;t=_G end
 local old=t[key];hooks=hooks+1;t[key]=function(...)old(...);fn(...)end
end
SharedTooltip_SetBackdropStyle=function(tip)tip.NineSlice:SetAtlas("NativeBrown");tip.NineSlice:SetAlpha(1)end
local secret=setmetatable({}, {__add=function()error("arithmetic on a secret dimension")end})
issecretvalue=function(v)return v==secret end
-- As on Forever 1.60.1.70170: no DebuffTypeColor. The game's own aura buttons
-- colour a debuff's border with AuraUtil.GetAuraBorderColor
-- (Blizzard_FrameXMLUtil/AuraUtil.lua): the type's colour, or None's.
local BORDER_COLOURS={Magic={r=.2,g=.6,b=1},Curse={r=.6,g=0,b=1},Disease={r=.6,g=.4,b=0},Poison={r=0,g=.6,b=0},None={r=.8,g=0,b=0}}
local GAME_AURAUTIL={GetAuraBorderColor=function(dispelType)return BORDER_COLOURS[dispelType]or BORDER_COLOURS.None end}
AuraUtil=GAME_AURAUTIL
DebuffTypeColor=nil
local function Tooltip()
 local t=Frame();t.NineSlice=Frame(t)
 function t:SetUnitAuraByAuraInstanceID(unit,id)
  self:Fire("OnTooltipCleared");self.text="Aura "..id.." on "..unit
  SharedTooltip_SetBackdropStyle(self);self:Show()
 end
 function t:SetText(text)
  self:Fire("OnTooltipCleared");self.text=text
  SharedTooltip_SetBackdropStyle(self);self:Show()
 end
 return t
end
GameTooltip=Tooltip();BuffFrameTooltip=Tooltip()
local buff=Frame();buff.auraType="Buff";buff.Icon=Frame(buff);buff.DebuffBorder=Frame(buff)
local debuff=Frame();debuff.auraType="Debuff";debuff.Icon=Frame(debuff);debuff.DebuffBorder=Frame(debuff)
debuff.buttonInfo={debuffType="Magic"};debuff.Symbol={text="Magic symbol"};debuff.Duration={text="11s"}
local click=function()end;debuff.scripts.OnClick=click
BuffFrame={auraFrames={buff},UpdateAuraButtons=function()end}
DebuffFrame={auraFrames={debuff},UpdateAuraButtons=function(self)
 for _,b in ipairs(self.auraFrames)do b.DebuffBorder:SetAtlas("NativeTypeBorder")end
end}
local E={modules={},settings={enabled=true,unitFrames=true}}
function E:RegisterModule(name,m)self.modules[name]=m end
function E:GetSetting(key)return self.settings[key]end
assert(loadfile("Modules/AuraStyle.lua"))("EraUI",E)
E.modules.AuraStyle:Initialize()
equal(debuff.DebuffBorder.texture,"Interface\\Buttons\\UI-Debuff-Border","classic debuff texture")
equal(debuff.DebuffBorder.colour[3],1,"magic blue border retained")
equal(debuff.Symbol.text,"Magic symbol","native dispel symbol retained")
equal(debuff.Duration.text,"11s","native timer retained")
equal(debuff.scripts.OnClick,click,"native click script untouched")
debuff.buttonInfo.debuffType="Poison";DebuffFrame:UpdateAuraButtons()
equal(debuff.DebuffBorder.colour[2],.6,"pooled border recoloured for next debuff")
-- Match the reported native update: public Debuff kind, no public dispel type,
-- restricted aura data and restricted icon geometry. Test either/both axes.
debuff.buttonInfo={duration=secret,expirationTime=secret,auraInstanceID=secret}
for _,size in ipairs({{secret,30},{30,secret},{secret,secret}})do
 debuff.Icon.w,debuff.Icon.h=size[1],size[2]
 debuff.Icon.dimensionReads=0
 DebuffFrame:UpdateAuraButtons()
 equal(debuff.Icon.dimensionReads,0,"styling never reads restricted icon dimensions")
 equal(debuff.DebuffBorder.texture,"Interface\\Buttons\\UI-Debuff-Border","secret geometry retains Classic border")
end
local top=debuff.DebuffBorder.anchors.TOPLEFT
local bottom=debuff.DebuffBorder.anchors.BOTTOMRIGHT
equal(top and top[2],debuff.Icon,"top edge follows native icon")
equal(top and top[3],"TOPLEFT","top edge uses native top-left corner")
equal(top and top[4],-3,"left edge extends three pixels")
equal(top and top[5],3,"top edge extends three pixels")
equal(bottom and bottom[2],debuff.Icon,"bottom edge follows native icon")
equal(bottom and bottom[3],"BOTTOMRIGHT","bottom edge uses native bottom-right corner")
equal(bottom and bottom[4],3,"right edge extends three pixels")
equal(bottom and bottom[5],-3,"bottom edge extends three pixels")
equal(debuff.buttonInfo.duration,secret,"restricted duration remains untouched")
equal(debuff.scripts.OnClick,click,"restricted geometry retains native click handler")
debuff.Icon.w,debuff.Icon.h=40,24
DebuffFrame:UpdateAuraButtons()
equal(debuff.Icon.dimensionReads,0,"recycled resized icon also uses native anchoring")
debuff.buttonInfo.debuffType=secret;DebuffFrame:UpdateAuraButtons()
equal(debuff.DebuffBorder.atlas,"NativeTypeBorder","restricted debuff type keeps native border")
-- Trexy, 2 Jan 2027: a slot's last debuff left its tint on the next one's border.
do
 local aura=E.modules.AuraStyle
 local function Tint()return table.concat({debuff.DebuffBorder.colour[1],debuff.DebuffBorder.colour[2],debuff.DebuffBorder.colour[3]},",")end
 debuff.buttonInfo={debuffType="Magic",auraInstanceID=71};DebuffFrame:UpdateAuraButtons()
 equal(Tint()~="1,1,1",true,"a magic debuff is tinted")
 local blue=Tint()
 debuff.buttonInfo={debuffType=secret,auraInstanceID=72};DebuffFrame:UpdateAuraButtons()
 equal(Tint(),"1,1,1","a hidden type after it: the old tint comes off the game's border")
 equal(aura.TypeColour(debuff),nil,"a hidden type gives a skin no colour")
 debuff.buttonInfo={debuffType=secret,auraInstanceID=secret};DebuffFrame:UpdateAuraButtons()
 equal(Tint(),"1,1,1","nor when the aura's id is hidden too")
 debuff.buttonInfo={debuffType=secret,auraInstanceID=71};DebuffFrame:UpdateAuraButtons()
 equal(Tint(),blue,"the same magic debuff, hidden once the fight starts, stays blue")
 debuff.buttonInfo={debuffType="Poison",auraInstanceID=73}
 local r,g,b=aura.TypeColour(debuff)
 equal(r..","..g..","..b,BORDER_COLOURS.Poison.r..","..BORDER_COLOURS.Poison.g..","..BORDER_COLOURS.Poison.b,"a skin gets the poison colour from the debuff itself")
 equal(aura.ClassicDebuffs(),false,"Classic Debuff Borders off")
 E.settings.oldDebuffBorders=true;equal(aura.ClassicDebuffs(),true,"on: the skins leave debuffs to it")
 E.settings.unitFrames=false;equal(aura.ClassicDebuffs(),false,"needs Unit Frames");E.settings.unitFrames=true
 local asked=0;E.modules.RougeTweaks={RefreshAuras=function()asked=asked+1 end}
 aura:RefreshDebuffArt();equal(asked,1,"switching it redraws the skin at once")
 E.modules.RougeTweaks=nil;E.settings.oldDebuffBorders=false
 debuff.buttonInfo={debuffType=secret}
end
-- Where the border colour comes from: the game's AuraUtil first, the old
-- DebuffTypeColor where a client still has it, then plain red.
local function Border(kind,r,g,b,label)
 debuff.buttonInfo={debuffType=kind}
 local ok,err=pcall(DebuffFrame.UpdateAuraButtons,DebuffFrame)
 equal(ok,true,label.." is not an error ("..tostring(err)..")")
 equal(debuff.DebuffBorder.texture,"Interface\\Buttons\\UI-Debuff-Border",label..": Classic border")
 local c=debuff.DebuffBorder.colour
 equal(c[1],r,label..": red");equal(c[2],g,label..": green");equal(c[3],b,label..": blue")
end
Border("Magic",.2,.6,1,"Forever: Magic in the game's Magic colour")
Border("Curse",.6,0,1,"Forever: Curse")
Border("Disease",.6,.4,0,"Forever: Disease")
Border("Poison",0,.6,0,"Forever: Poison")
Border(nil,.8,0,0,"Forever: a debuff with no type in the game's no-type colour")
local oldReads=0
local OLD={Magic={r=.1,g=.2,b=.3},none={r=.7,g=.1,b=.1}}
local function OldTable()return setmetatable({},{__index=function(_,k)oldReads=oldReads+1;return OLD[k]end})end
AuraUtil=nil;DebuffTypeColor=OldTable()
Border("Magic",.1,.2,.3,"old client: the old table's Magic colour")
Border("Bleed",.7,.1,.1,"old client: a type the table lacks uses its none colour")
Border(nil,.7,.1,.1,"old client: no type uses its none colour")
AuraUtil=GAME_AURAUTIL;oldReads=0
Border("Magic",.2,.6,1,"both: the game's colour")
equal(oldReads,0,"both: DebuffTypeColor is never read")
AuraUtil={GetAuraBorderColor=function()error("no colour")end}
Border("Magic",.1,.2,.3,"an AuraUtil that errors: the old table")
AuraUtil={GetAuraBorderColor=function()return nil end}
Border("Magic",.1,.2,.3,"an AuraUtil that answers nothing: the old table")
DebuffTypeColor=nil
Border("Magic",.8,0,0,"that, with no old table: plain red")
AuraUtil=nil
Border("Poison",.8,0,0,"neither: plain red")
AuraUtil=GAME_AURAUTIL
-- Classic Debuff Borders (off by default): the 1.x overlay art and crop,
-- the game's colour for a type, red for none (not the game's brown), 2 units past the icon.
AuraUtil={GetAuraBorderColor=function()return{r=.3,g=.2,b=.1}end}
E.settings.oldDebuffBorders=true
for _,case in ipairs({{"Magic",.3,.2,.1},{"Curse",.3,.2,.1},{"Disease",.3,.2,.1},{"Poison",.3,.2,.1},{nil,.8,0,0},{"",.8,0,0},{"none",.8,0,0}})do
 debuff.buttonInfo={debuffType=case[1]}
 E.modules.AuraStyle:RefreshDebuffArt()
 local label="1.x borders, "..tostring(case[1])
 equal(debuff.DebuffBorder.texture,"Interface\\Buttons\\UI-Debuff-Overlays",label..": the 1.x overlay art")
 equal(table.concat(debuff.DebuffBorder.coords,","),"0.296875,0.5703125,0,0.515625",label..": cut as in 1.x")
 local c=debuff.DebuffBorder.colour
 equal(c[1]..","..c[2]..","..c[3],case[2]..","..case[3]..","..case[4],label..": a type keeps the game's colour, no type is red")
 equal(debuff.DebuffBorder.anchors.TOPLEFT[4]..","..debuff.DebuffBorder.anchors.BOTTOMRIGHT[5],"-2,-2",label..": 2 units past the icon")
end
debuff.buttonInfo={debuffType=secret};DebuffFrame:UpdateAuraButtons()
equal(debuff.DebuffBorder.atlas,"NativeTypeBorder","1.x borders: a restricted type keeps the game's border")
E.settings.oldDebuffBorders=false
debuff.buttonInfo={debuffType="Magic"}
E.modules.AuraStyle:RefreshDebuffArt()
equal(debuff.DebuffBorder.texture,"Interface\\Buttons\\UI-Debuff-Border","1.x borders off, live: the usual border again")
AuraUtil=GAME_AURAUTIL
local function Backdrop(tip)
 for _,f in ipairs(all)do if f.parent==tip and f.backdrop then return f end end
end
local background=Backdrop(GameTooltip)
GameTooltip.owner=debuff;GameTooltip:SetUnitAuraByAuraInstanceID("player",1)
equal(GameTooltip.text,"Aura 1 on player","native tooltip text retained")
equal(GameTooltip.NineSlice.alpha,0,"modern tooltip border hidden for aura")
equal(background.shown,true,"classic hover backdrop shown")
equal(background.backdrop.edgeFile,"Interface\\AddOns\\EraUI\\Media\\TooltipBorder.tga","tooltip uses authored grey bevel and curved corners")
equal(background.backdrop.edgeSize,16,"bevel atlas has full corner regions instead of a flat two-pixel stroke")
equal(background.background[4],.9,"tooltip background is translucent Classic black")
equal(background.borderColour[1],background.borderColour[2],"tooltip border is neutral grey")
equal(background.borderColour[2],background.borderColour[3],"tooltip border has no brown tint")
GameTooltip.NineSlice:SetAlpha(1)
equal(GameTooltip.NineSlice.alpha,0,"direct native alpha repaint cannot expose gold border")
SharedTooltip_SetBackdropStyle(GameTooltip)
equal(GameTooltip.NineSlice.alpha,0,"native style refresh cannot restore brown aura border")
GameTooltip:Hide();equal(GameTooltip.NineSlice.alpha,1,"hide restores original native alpha")
GameTooltip.owner=buff;GameTooltip:SetUnitAuraByAuraInstanceID("player",2)
equal(background.shown,true,"own buff gets same classic tooltip")
GameTooltip.owner={};GameTooltip:SetText("Quest or item information")
equal(background.shown,false,"non-aura tooltip never inherits aura backdrop")
equal(GameTooltip.NineSlice.alpha,1,"non-aura tooltip native border restored")
equal(GameTooltip.text,"Quest or item information","non-aura content unchanged")
BuffFrameTooltip.owner=debuff;BuffFrameTooltip:SetUnitAuraByAuraInstanceID("player",3)
equal(Backdrop(BuffFrameTooltip).shown,true,"automatic buff tooltip also styled")
E.settings.enabled=false
GameTooltip.owner=buff;GameTooltip:SetUnitAuraByAuraInstanceID("player",4)
equal(background.shown,false,"master toggle respects native styling")
equal(GameTooltip.NineSlice.alpha,1,"master toggle restores native tooltip")
local before=hooks;E.modules.AuraStyle:Refresh();equal(hooks,before,"repeated discovery adds no duplicate hooks")
E.settings.enabled=true;E.settings.unitFrames=false;E.settings.tooltipSkin=true
for _,text in ipairs({"Map Pin","Quest details","Item information","Spell description","Unit name"})do
 GameTooltip.owner={};GameTooltip:SetText(text)
 equal(GameTooltip.text,text,"general tooltip content retained")
 equal(background.shown,true,"general tooltip works independently of unit frames")
 equal(GameTooltip.NineSlice.alpha,0,"general tooltip brown outline removed")
 SharedTooltip_SetBackdropStyle(GameTooltip)
 equal(GameTooltip.NineSlice.alpha,0,"general border survives native repaint")
end
ShoppingTooltip1=Tooltip();ItemRefTooltip=Tooltip();E.modules.AuraStyle:Refresh()
ShoppingTooltip1:SetText("Equipped comparison");ItemRefTooltip:SetText("Linked item")
equal(Backdrop(ShoppingTooltip1).shown,true,"comparison tooltip styled")
equal(Backdrop(ItemRefTooltip).shown,true,"linked item tooltip styled")
local late=Tooltip();late:SetText("Late loaded map tooltip")
equal(Backdrop(late).shown,true,"shared-style late tooltip discovered")
SharedTooltip_SetBackdropStyle(late,nil,true)
equal(Backdrop(late).shown,false,"embedded item details do not gain a nested border")
SharedTooltip_SetBackdropStyle(late,nil,false)
equal(Backdrop(late).shown,true,"standalone tooltip regains classic border")
GameTooltip:Hide();equal(GameTooltip.NineSlice.alpha,1,"general hide restores native alpha")
E.settings.tooltipSkin=false;GameTooltip:SetText("Native style")
equal(GameTooltip.NineSlice.alpha,1,"general toggle off restores native border")
equal(background.shown,false,"general toggle off hides classic backdrop")

-- The real unit frames (Look/Base.lua and Look/Unit*.lua): the player level's
-- gold and Hide Aggro Highlight, through the look's own table (EraUI.Look.UF:
-- whether the look is on, the level hook, the glow hold).
local modules={}
local ns={db={},RegisterModule=function(name,module)modules[name]=module end}
E.Classic=ns
PlayerLevelText=Frame()
PlayerFrame_UpdateLevel=function(level)PlayerLevelText:SetText(level);PlayerLevelText:SetVertexColor(1,1,1)end
for _,file in ipairs({"Look/Base.lua","Look/UnitKit.lua","Look/UnitPlayer.lua","Look/UnitTarget.lua","Look/UnitToT.lua",
 "Look/UnitSmall.lua","Look/UnitModule.lua","Look/UnitExtras.lua"})do assert(loadfile(file))("EraUI",E)end
local UF=E.Look.UF
local install=UF.WatchLevel
UF.active=true
install();PlayerFrame_UpdateLevel(9)
equal(PlayerLevelText.text,9,"level-up retains native numeric level")
equal(PlayerLevelText.colour[2],.82,"level-up reasserts classic gold")
equal(PlayerLevelText.colour[3],0,"level-up no longer white")
PlayerFrame_UpdateLevel(10);equal(PlayerLevelText.text,10,"subsequent level update")
equal(PlayerLevelText.colour[2],.82,"gold persists on subsequent level-up")
before=hooks;install();equal(hooks,before,"player-level hook installed once")
ns.db.unitFramePlayer=false;PlayerFrame_UpdateLevel(11)
equal(PlayerLevelText.colour[2],1,"disabled player skin leaves native colour")

-- Hide Aggro Highlight keeps the threat flash and status glow at alpha 0
-- whatever the game does later (it shows them again and pulses their alpha).
local hold=assert(UF.HoldGlow,"the unit frames' glow hold")
local function Glow()
 local g={alpha=1,sets=0}
 function g:SetAlpha(a)self.alpha=a;self.sets=self.sets+1 end
 function g:Show()self.shown=true end
 return g
end
E.settings.disableAggroHighlight=true
local glow=Glow();hold(glow)
equal(glow.alpha,0,"option on: hidden as it's styled")
glow:SetAlpha(.7)
equal(glow.alpha,0,"the game pulsing its alpha: back to 0 at once")
glow.alpha=1;glow:Show()
equal(glow.alpha,0,"the game showing it again: back to 0")
local hookCount=hooks;hold(glow)
equal(hooks,hookCount,"hooked once however often it's styled")
E.settings.disableAggroHighlight=false
glow:SetAlpha(.7)
equal(glow.alpha,.7,"option off: the game's alpha left alone")
E.settings.disableAggroHighlight=true
UF.active=false
glow:SetAlpha(.5)
equal(glow.alpha,.5,"unit frames not styled: left alone")
print("Aura/level styling checks passed: "..checks.." assertions.")
