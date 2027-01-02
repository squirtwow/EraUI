-- Wide Vendor Window (Modules/MerchantExtras.lua) on a merchant frame that
-- acts as the game's: it hides items 11 and 12 at the end of every merchant
-- page, as only its buyback page uses them.
local checks = 0
local function Equal(got, want, what) checks = checks + 1; assert(got == want, what .. ": wanted " .. tostring(want) .. ", got " .. tostring(got)) end
local on = true
local EraUI = { modules = {}, GetSetting = function(_, key) return key == "enabled" or (key == "wideVendor" and on) end }
function EraUI:RegisterModule(name, module) self.modules[name] = module end
local events
local function Frame(name)
    local f = { shown = true, points = {}, left = 0, width = 336 }
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:IsShown() return self.shown end
    function f:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function f:ClearAllPoints() self.points = {} end
    function f:GetNumPoints() return #self.points end
    function f:GetPoint(n) return (table.unpack or unpack)(self.points[n]) end
    function f:GetLeft() return self.left end
    function f:GetWidth() return self.width end
    function f:SetWidth(w) self.width = w end
    function f:SetColorTexture() end
    function f:CreateTexture() return Frame() end
    function f:RegisterEvent() end
    function f:SetScript(_, run) events = run end
    if name then _G[name] = f end
    return f
end
_G.CreateFrame = function(_, name) return Frame(name) end
_G.hooksecurefunc = function(name, after)
    local real = _G[name]
    _G[name] = function(...) real(...); after(...) end
end
_G.MERCHANT_ITEMS_PER_PAGE = 10
local merchant = Frame("MerchantFrame"); merchant.selectedTab = 1
for i = 1, 12 do Frame("MerchantItem" .. i):SetPoint("TOPLEFT", i, i) end
_G.MerchantItem2.left = 165
_G.MerchantFrame_UpdateMerchantInfo = function()
    for i = 1, MERCHANT_ITEMS_PER_PAGE do _G["MerchantItem" .. i]:Show() end
    MerchantItem11:Hide(); MerchantItem12:Hide()
end
_G.MerchantFrame_UpdateBuybackInfo = function() for i = 1, 12 do _G["MerchantItem" .. i]:Show() end end
_G.MerchantFrame_Update = function()
    if merchant.selectedTab == 1 then MerchantFrame_UpdateMerchantInfo() else MerchantFrame_UpdateBuybackInfo() end
end
assert(loadfile("Modules/MerchantExtras.lua"))("EraUI", EraUI)
local M = EraUI.modules.MerchantExtras
M:Initialize(); M:Refresh()
events(nil, "MERCHANT_SHOW")
Equal(merchant.width, 336 + 165 * 2 + 12, "twice as wide")
Equal(MERCHANT_ITEMS_PER_PAGE, 20, "20 a page")
for i = 1, 20 do Equal(_G["MerchantItem" .. i].shown, true, "item " .. i .. " shows") end
Equal(MerchantItem11.points[1][2], MerchantItem2, "11 is right of 2")
merchant.selectedTab = 2; MerchantFrame_Update()
Equal(MerchantItem11.shown, true, "buyback: 11 shows, as the game has it")
Equal(MerchantItem11.points[1][2], 11, "in the game's own place")
Equal(MerchantItem13.shown, false, "and 13 is away")
merchant.selectedTab = 1; MerchantFrame_Update()
Equal(MerchantItem12.shown, true, "back at the vendor: 12 shows")
on = false; M:Refresh()
Equal(merchant.width, 336, "off: the game's width"); Equal(MERCHANT_ITEMS_PER_PAGE, 10, "10 a page")
Equal(MerchantItem11.shown, false, "off: 11 hidden again"); Equal(MerchantItem20.shown, false, "off: 20 too")
print("Wide vendor checks passed: " .. checks .. " assertions.")
