local _, EraUI = ...

-- Bag tools (2026-12-30, the roadmap's Tier 2), each off by default:
--   Item Lock: Alt-right-click an item in your bags to lock it (a padlock
--     shows on it) or unlock it. A locked item sold to a vendor is bought
--     straight back, and the game's "delete this item?" box is closed for it
--     with the item put back. Locks are kept for the account, by item.
--   Disenchant Button: for an Enchanter, a small Disenchant button on your
--     backpack's window. Click it, then the item to disenchant. It's a secure
--     button of EraUI's own, made once out of a fight.
-- The game's bag buttons get a post-hook on their click and a padlock of
-- EraUI's own; nothing of the game's is replaced.
local B = {}
EraUI:RegisterModule("BagTools", B)

local function On(key) return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting(key) == true end
local function Public(value) return not (issecretvalue and issecretvalue(value)) end
local function Say(text) if EraUI.Print then EraUI:Print(text) end end

local function Locks()
    EraUIDB.lockedItems = type(EraUIDB.lockedItems) == "table" and EraUIDB.lockedItems or {}
    return EraUIDB.lockedItems
end
function B.Locked(id) return type(id) == "number" and Locks()[id] == true end

local function IdOfLink(link)
    if Public(link) and type(link) == "string" then return tonumber(link:match("item:(%d+)")) end
end

-- The item in a bag button's slot.
local function SlotOf(button)
    local bag = button.GetBagID and button:GetBagID() or (button:GetParent() and button:GetParent().GetID and button:GetParent():GetID())
    local slot = button.GetID and button:GetID()
    if not (Public(bag) and Public(slot)) then return end
    return bag, slot
end
local function IdIn(bag, slot)
    local get = C_Container and C_Container.GetContainerItemInfo
    if not get then return end
    local ok, info = pcall(get, bag, slot)
    if ok and type(info) == "table" and Public(info.itemID) then return info.itemID, info.hyperlink end
end

---------------------------------------------------------------------------
-- Padlocks on the game's bag buttons
---------------------------------------------------------------------------

local pads = setmetatable({}, { __mode = "k" })
local hooked = setmetatable({}, { __mode = "k" })

local function Pad(button)
    local p = pads[button]
    if p then return p end
    p = CreateFrame("Frame", nil, button)
    p:SetAllPoints(button)
    p:EnableMouse(false)
    p:SetFrameLevel((button:GetFrameLevel() or 0) + 4)
    p.icon = p:CreateTexture(nil, "OVERLAY")
    p.icon:SetSize(14, 14)
    p.icon:SetPoint("TOPRIGHT", -1, -1)
    p.icon:SetTexture("Interface\\PetBattles\\PetBattle-LockIcon")
    p:Hide()
    pads[button] = p
    return p
end

local function Paint(button)
    local bag, slot = SlotOf(button)
    local id = bag and IdIn(bag, slot)
    local want = On("itemLock") and B.Locked(id)
    if want then Pad(button):Show() elseif pads[button] then pads[button]:Hide() end
end

-- Auto Weapon Buff (2026-12-30): right-click a sharpening stone, weightstone,
-- oil, poison or lure in your bags and, as the game waits for a target, it
-- goes straight on your main hand (or your off hand when only it fits).
-- Should the game refuse it, it stops and says so once.
local BUFF_WORDS = { "Sharpening Stone", "Weightstone", "Wizard Oil", "Mana Oil", "Frost Oil", "Shadow Oil", "Poison", "Lure", "Fishing Bait" }
local buffRefused = false
local function IsWeaponBuff(link)
    if not (Public(link) and type(link) == "string") then return false end
    local name = link:match("%[(.-)%]")
    if not name then return false end
    for _, word in ipairs(BUFF_WORDS) do if name:find(word, 1, true) then return true end end
    return false
end
local function ApplyBuff(button, mouse)
    if buffRefused or not On("autoWeaponBuff") or mouse ~= "RightButton" or IsModifiedClick and IsModifiedClick() then return end
    if InCombatLockdown() or not (SpellIsTargeting and SpellIsTargeting()) then return end
    local bag, slot = SlotOf(button)
    local _, link = bag and IdIn(bag, slot)
    if not IsWeaponBuff(link) then return end
    local slotWanted = 16
    if SpellCanTargetItem and GetInventoryItemLink and not GetInventoryItemLink("player", 16) and GetInventoryItemLink("player", 17) then slotWanted = 17 end
    if PickupInventoryItem then
        local ok = pcall(PickupInventoryItem, slotWanted)
        if not ok then buffRefused = true; Say("Auto Weapon Buff: the game won't let an addon do this, so it has stopped.") end
    end
end
B.BuffRefused = function() buffRefused = true end

local function Toggle(button, mouse)
    pcall(ApplyBuff, button, mouse)
    if not On("itemLock") or mouse ~= "RightButton" or not (IsAltKeyDown and IsAltKeyDown()) then return end
    local bag, slot = SlotOf(button)
    local id, link = bag and IdIn(bag, slot)
    if not id then return end
    local locks = Locks()
    locks[id] = (not locks[id]) or nil
    Say((link or "Item") .. (locks[id] and " locked. It can't be sold or deleted by accident." or " unlocked."))
    B:PaintAll()
end

local function EachBagButton(visit)
    local frames, seen = {}, {}
    local function Add(f) if type(f) == "table" and not seen[f] then seen[f] = true; frames[#frames + 1] = f end end
    if ContainerFrameContainer and type(ContainerFrameContainer.ContainerFrames) == "table" then
        for _, f in ipairs(ContainerFrameContainer.ContainerFrames) do Add(f) end
    end
    for i = 1, 13 do Add(_G["ContainerFrame" .. i]) end
    Add(ContainerFrameCombinedBags)
    for _, frame in ipairs(frames) do
        if frame.IsShown and frame:IsShown() and type(frame.EnumerateValidItems) == "function" then
            local ok, iter, state, start = pcall(frame.EnumerateValidItems, frame)
            if ok and type(iter) == "function" then
                for _, button in iter, state, start do if type(button) == "table" then visit(button) end end
            end
        end
    end
end

function B:PaintAll()
    if not (On("itemLock") or On("autoWeaponBuff")) and not next(pads) then return end
    EachBagButton(function(button)
        if not hooked[button] and button.HookScript then
            hooked[button] = true
            button:HookScript("OnClick", Toggle)
        end
        Paint(button)
    end)
end

---------------------------------------------------------------------------
-- Keeping locked items
---------------------------------------------------------------------------

-- Sold by mistake: bought straight back.
local function RescueSold()
    if not On("itemLock") or not (GetNumBuybackItems and GetBuybackItemLink and BuybackItem) then return end
    local n = GetNumBuybackItems()
    if not (Public(n) and type(n) == "number") then return end
    for i = n, 1, -1 do
        local id = IdOfLink(GetBuybackItemLink(i))
        if B.Locked(id) then
            BuybackItem(i)
            Say("A locked item was sold, so it was bought back. Alt-right-click it to unlock it first.")
        end
    end
end

-- About to be deleted: the box closed and the item put back.
local function GuardDelete(which)
    if not On("itemLock") then return end
    if which ~= "DELETE_ITEM" and which ~= "DELETE_GOOD_ITEM" and which ~= "DELETE_QUEST_ITEM" and which ~= "DELETE_GOOD_QUEST_ITEM" then return end
    local kind, id = GetCursorInfo and GetCursorInfo()
    if kind == "item" and B.Locked(id) then
        if StaticPopup_Hide then StaticPopup_Hide(which) end
        if ClearCursor then ClearCursor() end
        Say("That item is locked, so it wasn't deleted. Alt-right-click it to unlock it first.")
    end
end

---------------------------------------------------------------------------
-- Disenchant Button
---------------------------------------------------------------------------

local dis
local function Enchanter()
    if not GetProfessions or not GetProfessionInfo then return true end
    local a, b = GetProfessions()
    for _, index in ipairs({ a or false, b or false }) do
        if index then
            local _, _, _, _, _, _, line = GetProfessionInfo(index)
            if line == 333 then return true end
        end
    end
    return false
end

local function DisButton()
    if dis or InCombatLockdown() then return dis end
    local parent = ContainerFrame1
    if not parent then return nil end
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(13262) or "Disenchant"
    dis = CreateFrame("Button", "EraUIDisenchantButton", parent, "SecureActionButtonTemplate")
    dis:SetSize(22, 22)
    dis:SetPoint("TOPRIGHT", parent, "TOPLEFT", -2, -30)
    dis:RegisterForClicks("AnyUp", "AnyDown")
    dis:SetAttribute("type", "spell")
    dis:SetAttribute("spell", name)
    local icon = dis:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexture(C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(13262) or 132853)
    icon:SetTexCoord(.08, .92, .08, .92)
    dis:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    dis:Hide()
    return dis
end

local function ShowDis()
    if InCombatLockdown() then B.pending = true; return end
    local want = On("disenchantButton") and Enchanter()
    if want then
        local b = DisButton()
        if b then b:Show() end
    elseif dis then
        dis:Hide()
    end
end

---------------------------------------------------------------------------
-- Set up
---------------------------------------------------------------------------

function B:Refresh()
    self:PaintAll()
    ShowDis()
end

function B:Initialize()
    local events = CreateFrame("Frame")
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "MERCHANT_UPDATE", "PLAYER_REGEN_ENABLED", "SKILL_LINES_CHANGED", "INVENTORY_SEARCH_UPDATE", "ADDON_ACTION_BLOCKED" }) do
        pcall(events.RegisterEvent, events, e)
    end
    events:SetScript("OnEvent", function(_, event, who, what)
        if event == "ADDON_ACTION_BLOCKED" then
            if who == "EraUI" and Public(what) and type(what) == "string" and what:find("PickupInventoryItem", 1, true) and not buffRefused then
                buffRefused = true
                Say("Auto Weapon Buff: the game won't let an addon do this, so it has stopped.")
            end
            return
        end
        if event == "MERCHANT_UPDATE" then
            C_Timer.After(.2, RescueSold)
        elseif event == "PLAYER_REGEN_ENABLED" then
            if B.pending then B.pending = nil; ShowDis() end
        elseif event == "SKILL_LINES_CHANGED" then
            ShowDis()
        else
            B:PaintAll()
        end
    end)
    if type(StaticPopup_Show) == "function" then hooksecurefunc("StaticPopup_Show", GuardDelete) end
    for i = 1, 13 do
        local f = _G["ContainerFrame" .. i]
        if f and f.HookScript then f:HookScript("OnShow", function() C_Timer.After(0, function() B:PaintAll() end) end) end
    end
    if ContainerFrameCombinedBags and ContainerFrameCombinedBags.HookScript then
        ContainerFrameCombinedBags:HookScript("OnShow", function() C_Timer.After(0, function() B:PaintAll() end) end)
    end
    self:Refresh()
end
