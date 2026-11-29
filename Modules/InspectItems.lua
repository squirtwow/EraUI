local _, EraUI = ...

-- Inspect: the game hands over another player's items as IDs, but an item
-- you have never seen isn't loaded yet, so the first time you point at its
-- slot the tooltip comes up empty and only fills on the next hover (seen in
-- game 27 Nov 2026, with EraUI's tooltips off too). As soon as the game says
-- an inspect is ready, each worn item it hasn't loaded is asked for, so every
-- slot is ready before you point at it. Nothing is drawn and nothing of the
-- game's tooltip or inspect window is touched.

local SLOTS = 19 -- head to tabard, and the weapons

local function Open(v) return not (issecretvalue and issecretvalue(v)) end

local function Unit()
    local frame = _G.InspectFrame
    local unit = frame and frame.unit
    if type(unit) == "string" and Open(unit) then return unit end
    return "target"
end

local function Preload()
    local item = C_Item
    if type(item) ~= "table" or type(item.RequestLoadItemDataByID) ~= "function" then return end
    local cached = item.IsItemDataCachedByID
    local unit = Unit()
    for slot = 1, SLOTS do
        local ok, id = pcall(GetInventoryItemID, unit, slot)
        if ok and Open(id) and type(id) == "number" then
            local loaded = type(cached) == "function" and cached(id)
            if not (Open(loaded) and loaded == true) then pcall(item.RequestLoadItemDataByID, id) end
        end
    end
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function()
    pcall(Preload)
end)
events:RegisterEvent("INSPECT_READY")
