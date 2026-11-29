-- Modules/InspectItems.lua: on INSPECT_READY each worn item the game hasn't
-- loaded is asked for; loaded ones, empty slots and secret answers are not.
-- Run: fengari Tools/TestInspectItems.lua
local checks = 0
local function Equal(actual, expected, label)
    checks = checks + 1
    assert(actual == expected, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

local SECRET = setmetatable({}, { __tostring = function() return "SECRET" end })
issecretvalue = function(v) return v == SECRET end

local handler
CreateFrame = function()
    local frame = {}
    function frame:SetScript(_, fn) handler = fn end
    function frame:RegisterEvent(event) frame.event = event end
    return frame
end

local worn = { [1] = 100, [5] = 200, [16] = 300, [17] = SECRET }
local cached = { [200] = true }
local asked = {}
GetInventoryItemID = function(unit, slot)
    if unit ~= "party1" then return nil end
    return worn[slot]
end
C_Item = {
    IsItemDataCachedByID = function(id) return cached[id] == true end,
    RequestLoadItemDataByID = function(id) asked[#asked + 1] = id end,
}
InspectFrame = { unit = "party1" }

assert(loadfile("Modules/InspectItems.lua"))("EraUI", {})
Equal(type(handler), "function", "it listens")
handler(nil, "INSPECT_READY", "Player-1-0001")
Equal(table.concat(asked, ","), "100,300", "the inspected player's unloaded items are asked for; a loaded one, empty slots and a secret ID are not")

-- No inspect window yet: the target.
asked, InspectFrame = {}, nil
GetInventoryItemID = function(unit, slot) return unit == "target" and slot == 2 and 400 or nil end
handler(nil, "INSPECT_READY", "Player-1-0002")
Equal(table.concat(asked, ","), "400", "with no inspect window, the target's items")

-- Nothing to load with: nothing breaks.
C_Item = nil
handler(nil, "INSPECT_READY", "Player-1-0003")
Equal(true, true, "no item functions: nothing breaks")

print("Inspect items checks passed: " .. checks .. " assertions.")
