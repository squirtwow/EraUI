-- Mail Favourites (/era > Windows & Tooltips; Modules/MailFavourites.lua) on
-- a small mock of the game: off by default (no events, no frames); on, the
-- star in the To box saves or drops the name typed there, the list beside
-- the mailbox shows favourites, this account's characters on your side and
-- recent names (each once, never you), a click fills To and moves to the
-- subject, a right-click takes a name off, and a sent letter goes on the
-- recent list. Run from the addon folder.
local checks = 0
local function equal(got, want, label)
    checks = checks + 1
    assert(got == want, label .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

local frames = {}
local Proto = {}
local function New(kind, name, parent)
    local f = setmetatable({kind = kind, shown = true, scripts = {}, hooks = {}, events = {}, points = {}, parent = parent},
        {__index = function(_, k)
            if Proto[k] then return Proto[k] end
            if type(k) == "string" and k:match("^[A-Z]") then return function() end end
        end})
    frames[#frames + 1] = f
    if name then _G[name] = f end
    return f
end
function Proto:Show() self.shown = true end
function Proto:Hide() self.shown = false end
function Proto:IsShown() return self.shown end
function Proto:SetScript(k, fn) self.scripts[k] = fn end
function Proto:HookScript(k, fn) self.hooks[k] = fn end
function Proto:RegisterEvent(e) self.events[e] = true end
function Proto:UnregisterEvent(e) self.events[e] = nil end
function Proto:SetPoint(...) self.points[#self.points + 1] = {...} end
function Proto:ClearAllPoints() self.points = {} end
function Proto:CreateFontString() return New("FontString") end
function Proto:CreateTexture() return New("Texture") end
function Proto:SetText(t) self.text = t; if self.hooks.OnTextChanged then self.hooks.OnTextChanged(self) end end
function Proto:GetText() return self.text end
function Proto:SetTextColor(r, g, b) self.colour = {r, g, b} end
function Proto:SetDesaturated(yes) self.desaturated = yes end
function Proto:SetAlpha(a) self.alpha = a end
function Proto:SetHeight(h) self.height = h end
function Proto:GetStringHeight() return 12 end
function Proto:GetFrameLevel() return 3 end
function Proto:SetFocus() self.focused = true end

_G.CreateFrame = function(kind, name, parent) return New(kind, name, parent) end
_G.UIParent = New("Frame")
_G.RAID_CLASS_COLORS = {ROGUE = {r = 1, g = .96, b = .41}, MAGE = {r = .25, g = .78, b = .92}}
_G.C_Texture = {GetAtlasInfo = function() return {} end}
local me, myClass, mySide = "Squirt", "ROGUE", "Alliance"
_G.UnitName = function() return me end
_G.UnitClass = function() return myClass, myClass end
_G.UnitFactionGroup = function() return mySide end
local sendHook
_G.SendMail = function() end
_G.hooksecurefunc = function(name, fn) if name == "SendMail" then sendHook = fn end end

local function Fire(event, ...)
    for _, f in ipairs(frames) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end

local settings, printed
local function Load()
    frames = {}
    _G.EraUIMailFavourites, _G.EraUIMailFavouriteStar = nil, nil
    _G.MailFrame = New("Frame", "MailFrame")
    _G.SendMailFrame = New("Frame", "SendMailFrame", MailFrame)
    _G.SendMailNameEditBox = New("EditBox", "SendMailNameEditBox", SendMailFrame)
    _G.SendMailSubjectEditBox = New("EditBox", "SendMailSubjectEditBox", SendMailFrame)
    settings, printed = {enabled = true, mailFavourites = false}, {}
    local E = {modules = {}}
    function E:RegisterModule(name, module) module.name = name; self.modules[name] = module end
    function E:GetSetting(key) return settings[key] end
    function E:Print(message) printed[#printed + 1] = message end
    function E:SaveSettings() end
    assert(loadfile("Modules/MailFavourites.lua"))("EraUI", E)
    local mail = E.modules.MailFavourites
    mail:Initialize()
    return mail
end
local function Shown()
    local panel, out = EraUIMailFavourites, {}
    for _, row in ipairs(panel and panel.rows or {}) do
        if row.shown then out[#out + 1] = row.entry.kind:sub(1, 1) .. ":" .. row.entry.name end
    end
    return table.concat(out, " ")
end

-- Off (the default): nothing listened to or made, nothing learned.
EraUIDB = {}
local mail = Load()
local listening = 0
for _, f in ipairs(frames) do for _ in pairs(f.events) do listening = listening + 1 end end
equal(listening .. " " .. tostring(EraUIMailFavourites) .. " " .. tostring(EraUIMailFavouriteStar) .. " " .. tostring(EraUIDB.mailBook),
    "0 nil nil nil", "off by default: no events, no list, no star, nothing saved")

-- On: this character is learned, the list and star made, an empty list says how.
settings.mailFavourites = true
mail:Refresh()
equal(EraUIDB.mailBook.alts[1].name .. " " .. EraUIDB.mailBook.alts[1].class .. " " .. EraUIDB.mailBook.alts[1].faction,
    "Squirt ROGUE Alliance", "on: this character learned with class and side")
equal(Shown(), "", "you never show on your own list")
equal(EraUIMailFavourites.hint.text, "Type a name in the To box, then click the star to save it.", "empty list says how")
equal(EraUIMailFavourites.parent, SendMailFrame, "the list sits on the Send Mail tab")
equal(EraUIMailFavouriteStar.parent, SendMailNameEditBox, "the star sits in the To box")
equal(SendMailFrame.events and next(SendMailFrame.events), nil, "nothing registered on the game's frames")

-- The star: empty box says so; a name is saved (cleaned), lit; again drops it.
EraUIMailFavouriteStar.scripts.OnClick()
equal(printed[#printed], "Mail Favourites: type a name in the To box first, then click the star.", "star with an empty box")
SendMailNameEditBox:SetText("  Zalik ")
equal(EraUIMailFavouriteStar.icon.desaturated, true, "star dim for a name not saved")
EraUIMailFavouriteStar.scripts.OnClick()
equal(EraUIDB.mailBook.favourites[1], "Zalik", "star saves the name, trimmed")
equal(EraUIMailFavouriteStar.icon.desaturated, false, "star lit once saved")
equal(Shown(), "f:Zalik", "favourite listed")
SendMailNameEditBox:SetText("zalik")
equal(EraUIMailFavouriteStar.icon.desaturated, false, "any case counts as the same name")
EraUIMailFavouriteStar.scripts.OnClick()
equal(#EraUIDB.mailBook.favourites .. " " .. Shown(), "0 ", "star again drops it")
mail:AddFavourite("Zalik")
equal(mail:AddFavourite("ZALIK"), false, "no doubles")

-- Your other characters: learned on their login, same side only, in class colour.
me, myClass = "Vex", "MAGE"
mail:Learn()
me, myClass, mySide = "Grub", "ROGUE", "Horde"
mail:Learn()
me, myClass, mySide = "Squirt", "ROGUE", "Alliance"
mail:Draw()
equal(Shown(), "f:Zalik a:Vex", "your characters on your side only, never you")
equal(EraUIMailFavourites.rows[2].text.colour[3], .92, "a character of yours in its class colour")
equal(EraUIMailFavourites.headings[1].text .. "/" .. EraUIMailFavourites.headings[2].text, "Favourites/Your characters", "headings")

-- A click fills To and moves to the subject.
EraUIMailFavourites.rows[2].scripts.OnClick(EraUIMailFavourites.rows[2], "LeftButton")
equal(SendMailNameEditBox.text .. " " .. tostring(SendMailSubjectEditBox.focused), "Vex true", "click fills To, focus to the subject")

-- Sending: the name goes on the recent list once the letter's gone; a failure doesn't.
sendHook("Bob-Forever", "hi", "")
Fire("MAIL_FAILED")
Fire("MAIL_SEND_SUCCESS")
equal(#EraUIDB.mailBook.recent, 0, "a failed letter isn't remembered")
sendHook("Bob-Forever", "hi", "")
Fire("MAIL_SEND_SUCCESS")
sendHook("Vex", "hi", "")
Fire("MAIL_SEND_SUCCESS")
equal(Shown(), "f:Zalik a:Vex r:Bob", "recent names after, each name once")
for i = 1, 7 do sendHook("Name" .. i); Fire("MAIL_SEND_SUCCESS") end
equal(#EraUIDB.mailBook.recent .. " " .. EraUIDB.mailBook.recent[1], "5 Name7", "recent keeps the last five, newest first")

-- Right-click: a favourite goes, your character hides, a recent name goes.
EraUIDB.mailBook.recent = {"Bob"}
mail:Draw()
EraUIMailFavourites.rows[2].scripts.OnClick(EraUIMailFavourites.rows[2], "RightButton")
equal(Shown(), "f:Zalik r:Bob", "right-click hides your character")
EraUIMailFavourites.rows[2].scripts.OnClick(EraUIMailFavourites.rows[2], "RightButton")
EraUIMailFavourites.rows[1].scripts.OnClick(EraUIMailFavourites.rows[1], "RightButton")
equal(Shown() .. "|" .. EraUIMailFavourites.hint.text, "|Type a name in the To box, then click the star to save it.", "right-click removes the rest")
mail:AddFavourite("Vex")
equal(Shown(), "f:Vex", "the star brings back a hidden character, as a favourite")
equal(EraUIMailFavourites.hint.text, "Right-click a name to remove it.", "hint with names listed")

-- Full: twelve favourites at most, said in chat.
EraUIDB.mailBook.favourites = {}
for i = 1, 12 do mail:AddFavourite("Fav" .. i) end
equal(mail:AddFavourite("Fav13"), false, "thirteenth refused")
equal(printed[#printed], "Mail Favourites: your list is full. Right-click a name to make room.", "full list said")

-- Off again: list and star hidden, events dropped, the hooks do nothing.
settings.mailFavourites = false
mail:Refresh()
listening = 0
for _, f in ipairs(frames) do for _ in pairs(f.events) do listening = listening + 1 end end
equal(tostring(EraUIMailFavourites.shown) .. " " .. tostring(EraUIMailFavouriteStar.shown) .. " " .. listening, "false false 0", "off: hidden, no events")
sendHook("Late")
Fire("MAIL_SEND_SUCCESS")
equal(mail.pending, nil, "off: a sent letter isn't watched")
settings.mailFavourites, settings.enabled = true, false
mail:Refresh()
equal(tostring(EraUIMailFavourites.shown), "false", "EraUI switched off: hidden")

-- Clean: realm part and spaces go, nothing is nothing.
equal(tostring(mail.Clean("  Bob-Forever ")) .. " " .. tostring(mail.Clean("   ")) .. " " .. tostring(mail.Clean(nil)), "Bob nil nil", "names cleaned")

print("TestMailFavourites: " .. checks .. " checks passed")
