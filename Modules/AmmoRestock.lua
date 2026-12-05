local _,E=...
-- Ammo Restock (/era > Bags & Vendors > Vendors): at a vendor that sells
-- what your ranged weapon fires (a bow's or crossbow's arrows, a gun's shot),
-- a panel beside the merchant shows what you carry against Ammo to Carry and
-- buys the rest with one click. All your arrows (or all your shot) count
-- together, whatever kind. It buys the best kind the vendor has that you can
-- use, in the vendor's own stacks, and never more than your bags hold or your
-- gold pays for. Buy When the Vendor Opens does it without the click.
local M={};E:RegisterModule("AmmoRestock",M)
local RANGED=INVSLOT_RANGED or 18
local WEAPON,PROJECTILE=2,6 -- item classes: weapons, arrows and shot
-- Weapon subclass to the projectile subclass it fires: bows and crossbows
-- arrows (2), guns shot (3). Thrown weapons and wands fire none.
local FIRES={[2]=2,[18]=2,[3]=3}
-- The bag family bit that holds each: quivers arrows, ammo pouches shot.
local FAMILY={[2]=1,[3]=2}
local panel,purchase
local generation=0

local function Number(v)return type(v)=="number" and v==v and v or nil end
local function Enabled()return E:GetSetting("enabled") and E:GetSetting("ammoRestock")end
local function MerchantOpen()return MerchantFrame and MerchantFrame:IsShown()end
local function ItemID(link)return type(link)=="string" and tonumber(link:match("item:(%d+)"))end
local function Instant(id)
 if not(id and C_Item and C_Item.GetItemInfoInstant)then return end
 local _,_,_,_,_,class,subclass=C_Item.GetItemInfoInstant(id)
 return Number(class),Number(subclass)
end
local function Info(id)
 local fn=C_Item and C_Item.GetItemInfo or GetItemInfo
 if fn then return fn(id)end
end
local function Bags()return NUM_BAG_SLOTS or 4 end

-- What your ranged weapon fires (2 arrows, 3 shot), or nil.
function M:Kind()
 local id=Number(GetInventoryItemID("player",RANGED))
 local class,subclass=Instant(id)
 if class~=WEAPON then return end
 return FIRES[subclass or -1]
end
local function IsKind(id,kind)
 local class,subclass=Instant(id)
 return class==PROJECTILE and subclass==kind
end
-- All the arrows (or shot) in your bags, whatever kind.
function M:Carried(kind)
 local total=0
 if not(C_Container and C_Container.GetContainerNumSlots)then return 0 end
 for bag=0,Bags()do
  for slot=1,C_Container.GetContainerNumSlots(bag)or 0 do
   local info=C_Container.GetContainerItemInfo(bag,slot)
   local id=info and Number(info.itemID)
   if id and IsKind(id,kind)then total=total+(Number(info.stackCount)or 0)end
  end
 end
 return total
end
-- Forever's vendor reads C_MerchantFrame.GetItemInfo; a client with only the
-- old GetMerchantItemInfo uses that.
local function MerchantItem(i)
 local api=C_MerchantFrame
 if api and api.GetItemInfo then
  local ok,info=pcall(api.GetItemInfo,i)
  if not ok or type(info)~="table" then return end
  return info.name,info.price,info.stackCount,info.numAvailable,info.isUsable,info.hasExtendedCost,info.texture
 end
 if GetMerchantItemInfo then
  local name,texture,price,bundle,available,usable,extended=GetMerchantItemInfo(i)
  return name,price,bundle,available,usable,extended,texture
 end
end
-- The best ammo of that kind the vendor sells that you can use: the highest
-- item level, then the cheapest. Red (unusable) or above your level: skipped.
function M:Choice(kind)
 if not MerchantOpen()or not GetMerchantNumItems then return end
 local level=Number(UnitLevel("player"))or 1
 local best,bestLevel
 for i=1,GetMerchantNumItems()or 0 do
  local id=ItemID(GetMerchantItemLink(i))
  if id and IsKind(id,kind)then
   local name,price,bundle,available,usable,extended,texture=MerchantItem(i)
   local _,_,_,itemLevel,needs=Info(id)
   needs=Number(needs)or 0;itemLevel=Number(itemLevel)or needs
   price,bundle=Number(price),Number(bundle)
   if name and price and bundle and bundle>0 and usable~=false and not extended and needs<=level then
    local item={index=i,id=id,name=name,price=price,bundle=bundle,available=Number(available),texture=texture,
     max=GetMerchantItemMaxStack and Number(GetMerchantItemMaxStack(i))or bundle}
    if not best or itemLevel>bestLevel or itemLevel==bestLevel and price/bundle<best.price/best.bundle then best,bestLevel=item,itemLevel end
   end
  end
 end
 return best
end
-- How many of that item your bags still take: room left on its stacks, and
-- empty slots in plain bags or the right quiver or pouch.
function M:Room(id,kind)
 if not(C_Container and C_Container.GetContainerNumSlots)then return 0 end
 local stack=Number(select(8,Info(id)))or 200
 local room=0
 for bag=0,Bags()do
  local free,family=0,0
  if C_Container.GetContainerNumFreeSlots then free,family=C_Container.GetContainerNumFreeSlots(bag)end
  free,family=Number(free)or 0,Number(family)or 0
  local fits=family==0 or bit and bit.band and bit.band(family,FAMILY[kind]or 0)~=0
  if fits then room=room+free*stack end
  for slot=1,C_Container.GetContainerNumSlots(bag)or 0 do
   local info=C_Container.GetContainerItemInfo(bag,slot)
   if info and Number(info.itemID)==id then room=room+math.max(0,stack-(Number(info.stackCount)or stack))end
  end
 end
 return room
end
local function Target()
 local n=Number(tonumber(E:GetSetting("ammoRestockTarget")))or 1000
 return math.max(0,math.floor(n))
end
-- What a click would do: the item, what you carry, the goal, and how many to
-- buy (in the vendor's stacks, cut to your bags and gold), or why not.
function M:Plan()
 local kind=self:Kind()
 if not kind then return end
 local item=self:Choice(kind)
 if not item then return end
 local carried,target=self:Carried(kind),Target()
 local plan={item=item,kind=kind,carried=carried,target=target,units=0}
 local need=target-carried
 if need<=0 then plan.why="full";return plan end
 local units=math.ceil(need/item.bundle)*item.bundle
 local room=math.floor(self:Room(item.id,kind)/item.bundle)*item.bundle
 local afford=math.floor((Number(GetMoney())or 0)/item.price)*item.bundle
 local stock=item.available and item.available>=0 and item.available*item.bundle or units
 units=math.min(units,room,afford,stock)
 if units<=0 then plan.why=room<=0 and "bags" or afford<=0 and "gold" or "stock";return plan end
 plan.units=units;plan.cost=units/item.bundle*item.price
 plan.short=units<math.ceil(need/item.bundle)*item.bundle and (room<=afford and "bags" or "gold")or nil
 return plan
end

local function Coins(copper)
 local get=C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString
 if get then
  local ok,text=pcall(get,copper)
  if ok and type(text)=="string" and text~="" then return text end
 end
 local g,s,c=math.floor(copper/10000),math.floor(copper/100)%100,copper%100
 return (g>0 and g.."g " or "")..((g>0 or s>0)and s.."s " or "")..c.."c"
end
local function Tell(text)if panel then panel.status:SetText(text or "")end end

function M:Buy(auto)
 if not Enabled()or purchase or InCombatLockdown()or not MerchantOpen()then return end
 local plan=self:Plan()
 if not plan or plan.units<=0 then self:Refresh();return end
 generation=generation+1;local current=generation
 local item,kind=plan.item,plan.kind
 local goal=self:Carried(kind)+plan.units
 purchase={item=item};local pending,deadline
 local function Stop(text)purchase=nil;M:Refresh();Tell(text)end
 local function Step()
  if current~=generation or not purchase then return end
  if not Enabled()or InCombatLockdown()or not MerchantOpen()then purchase=nil;return end
  local have=M:Carried(kind)
  if pending then
   if have<pending then
    if GetTime()>deadline then Stop("Stopped: check your bag space.");return end
    C_Timer.After(.2,Step);return
   end
   pending=nil
  end
  local missing=goal-have
  if missing<=0 then Stop("Bought. You have "..have..".");return end
  local now=M:Choice(kind)
  if not now or now.id~=item.id or now.index~=item.index or now.price~=item.price then Stop("The vendor's list changed. Click Buy again.");return end
  local amount=math.min(math.max(item.bundle,math.floor((item.max or item.bundle)/item.bundle)*item.bundle),math.ceil(missing/item.bundle)*item.bundle)
  if amount/item.bundle*item.price>(Number(GetMoney())or 0)then Stop("Stopped: not enough gold.");return end
  pending=have+amount;deadline=GetTime()+4
  local ok=pcall(BuyMerchantItem,item.index,amount)
  if not ok then Stop(auto and "Couldn't buy on its own. Click Buy." or "The game didn't allow the buy.");return end
  C_Timer.After(.2,Step)
 end
 if panel then panel.buy:SetEnabled(false)end
 Tell("Buying "..plan.units.." "..item.name.."...");Step()
end

local function Skin(f)
 f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
 f:SetBackdropColor(.045,.048,.055,.96);f:SetBackdropBorderColor(.42,.36,.24,1)
end
local function Text(parent,size,r,g,b)
 local label=parent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
 local font=GameFontHighlight and GameFontHighlight:GetFont()
 if font then label:SetFont(font,size,"")end
 label:SetJustifyH("LEFT");label:SetShadowColor(0,0,0,1);label:SetShadowOffset(1,-1)
 if r then label:SetTextColor(r,g,b)end
 return label
end
local function Build()
 panel=CreateFrame("Frame","EraUIAmmoRestock",MerchantFrame,"BackdropTemplate")
 panel:SetSize(220,128);Skin(panel);panel:EnableMouse(true)
 panel:SetPoint("TOPLEFT",MerchantFrame,"TOPRIGHT",4,0)
 local title=Text(panel,13,1,.82,0);title:SetPoint("TOPLEFT",10,-9);title:SetText("Ammo Restock")
 panel.icon=panel:CreateTexture(nil,"ARTWORK");panel.icon:SetSize(30,30);panel.icon:SetPoint("TOPLEFT",10,-28)
 panel.name=Text(panel,12);panel.name:SetPoint("TOPLEFT",panel.icon,"TOPRIGHT",8,0);panel.name:SetWidth(165)
 panel.have=Text(panel,11,.8,.8,.8);panel.have:SetPoint("TOPLEFT",panel.name,"BOTTOMLEFT",0,-3);panel.have:SetWidth(165)
 panel.cost=Text(panel,11);panel.cost:SetPoint("TOPLEFT",10,-66);panel.cost:SetWidth(200)
 local buy=CreateFrame("Button",nil,panel,"BackdropTemplate");Skin(buy)
 buy:SetSize(200,22);buy:SetPoint("TOPLEFT",10,-84)
 buy.label=Text(buy,12);buy.label:SetPoint("CENTER");buy.label:SetText("Buy")
 buy:SetScript("OnClick",function()M:Buy(false)end)
 buy:SetScript("OnEnter",function(self)if self:IsEnabled()then self:SetBackdropBorderColor(1,.82,0,1)end end)
 buy:SetScript("OnLeave",function(self)self:SetBackdropBorderColor(.42,.36,.24,1)end)
 buy:HookScript("OnDisable",function(self)self.label:SetTextColor(.5,.5,.5)end)
 buy:HookScript("OnEnable",function(self)self.label:SetTextColor(1,1,1)end)
 panel.buy=buy
 panel.status=Text(panel,10,.75,.75,.75);panel.status:SetPoint("TOPLEFT",10,-111);panel.status:SetWidth(200)
end
local WHY={full="You have enough.",bags="Your bags are full.",gold="Not enough gold.",stock="The vendor is out."}
-- Shows the panel at a vendor selling your ammo, while ticked; else hides it.
function M:Refresh()
 local plan=Enabled()and MerchantOpen()and self:Plan()
 if not plan then
  if panel then panel:Hide()end
  return
 end
 if not panel then Build()end
 local item=plan.item
 panel.icon:SetTexture(item.texture or (plan.kind==2 and "Interface\\Icons\\INV_Ammo_Arrow_02" or "Interface\\Icons\\INV_Ammo_Bullet_02"))
 panel.name:SetText(item.name)
 panel.have:SetText("You have "..plan.carried.." / "..plan.target)
 if plan.units>0 then
  panel.cost:SetText("Buy "..plan.units.."  "..Coins(plan.cost)..(plan.short=="bags" and "  (bags fill)" or plan.short=="gold" and "  (all you can afford)" or ""))
 else panel.cost:SetText(WHY[plan.why]or "")end
 panel.buy:SetEnabled(plan.units>0 and not purchase)
 panel:Show()
end
function M:Initialize()
 local f=CreateFrame("Frame")
 for _,event in ipairs({"MERCHANT_SHOW","MERCHANT_UPDATE","MERCHANT_CLOSED","BAG_UPDATE_DELAYED","PLAYER_MONEY","PLAYER_EQUIPMENT_CHANGED","GET_ITEM_INFO_RECEIVED"})do pcall(f.RegisterEvent,f,event)end
 f:SetScript("OnEvent",function(_,event)
  if event=="MERCHANT_CLOSED"then
   generation=generation+1;purchase=nil
   if panel then panel:Hide()end
   return
  end
  if event~="MERCHANT_SHOW"then
   if MerchantOpen()and not purchase then M:Refresh()end
   return
  end
  -- The vendor's list can take a moment to fill: look again shortly after.
  Tell("");M:Refresh()
  C_Timer.After(.3,function()
   M:Refresh()
   if Enabled()and E:GetSetting("ammoRestockAuto")and not InCombatLockdown()and not(IsShiftKeyDown and IsShiftKeyDown())then M:Buy(true)end
  end)
 end)
end
