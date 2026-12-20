-- Clickable Web Links (Modules/ExtraQoL.lua + Look/Links.lua, 20 Dec 2026):
-- web addresses and Discord invites in chat become EraUI's own chat links, a
-- click opens the copy box. Lines go through the game's chat filter list
-- only; a secret line is passed on untouched; links already in a line are
-- kept as they are; off, nothing changes; never on, no filter is added. Run
-- from the addon root.
local checks = 0
local function equal(got, want, label)
    checks = checks + 1
    if got ~= want then error(label .. ": expected " .. tostring(want) .. ", got " .. tostring(got), 2) end
end

local settings = {}
local E = { modules = {}, Classic = {}, Look = {} }
function E:RegisterModule(name, module) self.modules[name] = module end
function E:GetSetting(key) return settings[key] end

-- A secret line, as the game hands one in a chat lockdown.
local SECRET = setmetatable({}, { __tostring = function() return "SECRET" end })
issecretvalue = function(value) return value == SECRET end

-- The game's chat filter list.
local filters = {}
ChatFrameUtil = { AddMessageEventFilter = function(event, fn) filters[#filters + 1] = { event = event, fn = fn } end }
CreateFrame = function()
    return { RegisterEvent = function() end, SetScript = function(self, _, fn) self.onEvent = fn end }
end

-- Look/Links.lua, for its link and its copy box.
E.Look.Secret = function(value) return issecretvalue(value) end
E.Look.Try = function(fn, ...) return fn(...) end
E.Look.HookGlobal = function() end
local shown
StaticPopupDialogs = {}
StaticPopup_Show = function(which, label, _, address) shown = { which = which, label = label, address = address } end
local heard
LinkTypes = { AddOn = "addon" }
EventRegistry = { RegisterCallback = function(_, event, fn) equal(event, "SetItemRef", "listens for link clicks"); heard = fn end }
assert(loadfile("Look/Links.lua"))("EraUI", E)
local ns = E.Classic

assert(loadfile("Modules/ExtraQoL.lua"))("EraUI", E)
local Module = E.modules.ExtraQoL
Module.SetupTooltipIDs, Module.SetupLinkToggle, Module.SetupChatArrows = function() end, function() end, function() end
Module.CheckDurability = function() end
Module:Initialize()
equal(#filters, 0, "never on: no chat filter added")

-- The link, as it shows in chat.
local link = ns.WebLink("https://example.com/a?b=1")
equal(link, "|cff70d6ff|Haddon:EraUI:url:https://example.com/a?b=1|hhttps://example.com/a?b=1|h|r", "a web link: EraUI's own, no brackets")

-- Lines.
local function Make(address) return "<" .. address .. ">" end
local function Line(text) return Module.WebLine(text, Make) end
equal(Line("hello there"), nil, "no address: nothing changed")
equal(Line("join https://discord.gg/abc now"), "join <https://discord.gg/abc> now", "an https address")
equal(Line("discord.gg/FVfcDWJncr."), "<discord.gg/FVfcDWJncr>.", "a bare Discord invite, its full stop kept outside")
equal(Line("see www.wowhead.com, and http://x.org!"), "see <www.wowhead.com>, and <http://x.org>!", "www and http, the punctuation after them kept")
equal(Line("(discord.com/invite/xyz)"), "(<discord.com/invite/xyz>)", "an address in brackets: the brackets kept outside")
equal(Line("HTTPS://Example.COM"), "<HTTPS://Example.COM>", "capitals")
equal(Line("www.notadomain"), nil, "www with no dot after the name: not an address")
equal(Line("http://"), nil, "a bare http:// is not an address")
local item = "|cff9d9d9d|Hitem:123::::::::|h[https://in.an.item]|h|r"
equal(Line("buy " .. item .. " at https://shop.example"), "buy " .. item .. " at <https://shop.example>",
    "a link already in the line kept as it is, the address after it changed")
equal(Line(item), nil, "only an address inside a link: nothing changed")
equal(Line("https://a.com||x"), nil, "an address with a bar in it is left alone")

-- The filter: off, nothing; on, the line changed and every other value kept.
settings.webLinks = true
Module:ApplyWebLinks()
equal(#filters, 16, "on: a filter on each chat kind")
Module:ApplyWebLinks()
equal(#filters, 16, "turned on again: no second filter")
local fn = filters[1].fn
local function Pack(...) return { n = select("#", ...), ... } end
local out = Pack(fn({}, "CHAT_MSG_SAY", "go to discord.gg/abc", "Squirt Example", "", "", "Squirt"))
equal(out[1], false, "the line is never dropped")
equal(out[2], "go to " .. ns.WebLink("discord.gg/abc"), "on: the invite as a link")
equal(out[3] .. "/" .. out[6] .. "/" .. out.n, "Squirt Example/Squirt/6", "the sender and every other value kept")
out = Pack(fn({}, "CHAT_MSG_SAY", "plain words", "A"))
equal(tostring(out[1]) .. "/" .. out.n, "false/1", "nothing to change: the game's own line")
out = Pack(fn({}, "CHAT_MSG_WHISPER", SECRET, "A"))
equal(tostring(out[1]) .. "/" .. out.n, "false/1", "a secret line: untouched")
settings.webLinks = false
out = Pack(fn({}, "CHAT_MSG_SAY", "go to discord.gg/abc", "A"))
equal(tostring(out[1]) .. "/" .. out.n, "false/1", "off: untouched")

-- A click: the copy box with the address; EraUI's other links still work.
heard(nil, "addon:EraUI:url:https://discord.gg/abc")
equal(shown and shown.which .. " | " .. shown.address, "ERAUI_CLASSIC_COPY_LINK | https://discord.gg/abc", "a click: the copy box")
equal(shown.label:find("Discord", 1, true) ~= nil, true, "a Discord link says paste it in Discord")
heard(nil, "addon:EraUI:url:https://example.com")
equal(shown.label, "Copy this link, then paste it in your browser.", "a web link says paste it in your browser")
shown = nil
heard(nil, SECRET)
heard(nil, "item:123")
equal(shown, nil, "a secret or another addon's link: no box")

print("Web link checks passed: " .. checks .. " assertions.")
