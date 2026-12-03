-- The junk summary at a vendor (Modules/ExtraQoL.lua JunkSummary): nothing
-- to sell says nothing, and the same total again within a minute isn't
-- repeated (Squirt, 2 Dec 2026: "Junk in bags: 0 items" over and over on
-- opening and closing). Run from the addon root.
local checks = 0
local function equal(got, want, label)
    checks = checks + 1
    if got ~= want then error(label .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end

local settings = { junkValueSummary = true }
local printed = {}
local E = { modules = {} }
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return settings[key] end
function E:Print(text) printed[#printed + 1] = text end

local clock = 100
function GetTime() return clock end
function GetMoneyString(value) return value .. "c" end
NUM_BAG_SLOTS = 0
local bag = {}
C_Container = {
    GetContainerNumSlots = function() return #bag end,
    GetContainerItemInfo = function(_, slot) return bag[slot] end,
}
C_Item = { GetItemInfo = function() return nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, 25 end }
CreateFrame = function()
    return { RegisterEvent = function() end, SetScript = function() end }
end

assert(loadfile("Modules/ExtraQoL.lua"))("EraUI", E)
local Module = E.modules.ExtraQoL

Module:JunkSummary()
equal(#printed, 0, "no junk: nothing said")
Module:JunkSummary()
equal(#printed, 0, "no junk again: still nothing")

bag[1] = { quality = 0, stackCount = 2, itemID = 1 }
Module:JunkSummary()
equal(#printed, 1, "junk: said once")
equal(printed[1], "Junk in bags: 2 items, 50c.", "with the count and value")
clock = clock + 5
Module:JunkSummary()
equal(#printed, 1, "the same total a moment later: not repeated")
bag[2] = { quality = 0, stackCount = 1, itemID = 2 }
Module:JunkSummary()
equal(#printed, 2, "a new total: said")
clock = clock + 61
Module:JunkSummary()
equal(#printed, 3, "the same total a minute on: said again")
settings.junkValueSummary = false
Module:JunkSummary()
equal(#printed, 3, "option off: nothing")

print("Junk summary checks passed: " .. checks .. " assertions.")
