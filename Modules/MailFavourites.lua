local _, EraUI = ...

-- Mail Favourites (/era > Windows & Tooltips; off by default; Squirt's ask
-- 9 Dec 2026, not seen in game yet). On the mailbox's Send Mail tab:
-- - a star inside the To box saves the name typed there as a favourite
--   (click it again to take it off);
-- - a list beside the mailbox fills To with one click: your favourites, this
--   account's other characters on your side (learned as each logs in while
--   this is on) and the last few people you mailed. Right-click a name to
--   take it off the list.
-- Kept for the whole account in EraUIDB.mailBook. A second WoW account keeps
-- its own saved files, so its characters go in with the star, once.
-- On the game's side: SetText on its To box, focus to its Subject box,
-- HookScript on the Send Mail tab's OnShow and the To box's OnTextChanged,
-- and a post-hook on SendMail to remember who you mailed. Everything drawn is
-- EraUI's own frames, no tooltip.
local Mail = {}
EraUI:RegisterModule("MailFavourites", Mail)

local MAX_FAVOURITES, MAX_ALTS, MAX_RECENT, KEEP_ALTS = 12, 10, 5, 50
local ROW, WIDTH = 16, 150
local HEADINGS = {favourite = "Favourites", alt = "Your characters", recent = "Recently mailed"}
local EVENTS = {"MAIL_SEND_SUCCESS", "MAIL_FAILED", "MAIL_SHOW"}

local function Public(value)
    return not (issecretvalue and issecretvalue(value))
end

function Mail:On()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("mailFavourites") == true
end

-- A name as typed, without spaces round it or anything from a "-" on; nil
-- for nothing.
function Mail.Clean(name)
    if not Public(name) or type(name) ~= "string" then return nil end
    name = name:match("^%s*([^%-]-)%s*%-") or name:match("^%s*(.-)%s*$")
    if name == "" then return nil end
    return name
end

-- The account's mail book, made when missing.
function Mail.Book()
    if type(EraUIDB) ~= "table" then return nil end
    local book = EraUIDB.mailBook
    if type(book) ~= "table" then
        book = {}
        EraUIDB.mailBook = book
    end
    for _, list in ipairs({"favourites", "alts", "recent"}) do
        if type(book[list]) ~= "table" then book[list] = {} end
    end
    return book
end

local function Find(list, name)
    local key = name:lower()
    for i, entry in ipairs(list) do
        if type(entry) == "string" and entry:lower() == key then return i end
    end
end

local function FindAlt(alts, name)
    local key = name:lower()
    for i, alt in ipairs(alts) do
        if type(alt) == "table" and type(alt.name) == "string" and alt.name:lower() == key then return i, alt end
    end
end

local function Saved()
    if EraUI.SaveSettings then EraUI:SaveSettings() end
end

function Mail:IsFavourite(name)
    name = Mail.Clean(name)
    local book = Mail.Book()
    return name ~= nil and book ~= nil and Find(book.favourites, name) ~= nil
end

-- Adds a favourite; false when it's there already, empty or the list is full.
function Mail:AddFavourite(name)
    name = Mail.Clean(name)
    local book = Mail.Book()
    if not name or not book or Find(book.favourites, name) then return false end
    if #book.favourites >= MAX_FAVOURITES then
        EraUI:Print("Mail Favourites: your list is full. Right-click a name to make room.")
        return false
    end
    book.favourites[#book.favourites + 1] = name
    local _, alt = FindAlt(book.alts, name)
    if alt then alt.hidden = nil end
    Saved()
    self:Draw()
    return true
end

function Mail:RemoveFavourite(name)
    name = Mail.Clean(name)
    local book = Mail.Book()
    local at = name and book and Find(book.favourites, name)
    if not at then return false end
    table.remove(book.favourites, at)
    Saved()
    self:Draw()
    return true
end

-- The star: the To box's name on, or off, the favourites.
function Mail:Toggle()
    local box = SendMailNameEditBox
    local name = box and box.GetText and Mail.Clean(box:GetText())
    if not name then
        EraUI:Print("Mail Favourites: type a name in the To box first, then click the star.")
        return
    end
    if self:IsFavourite(name) then self:RemoveFavourite(name) else self:AddFavourite(name) end
end

-- This character, kept with its class and side.
function Mail:Learn()
    local book = Mail.Book()
    local name = book and Mail.Clean(UnitName("player"))
    if not name then return end
    local _, alt = FindAlt(book.alts, name)
    if not alt then
        alt = {}
        table.insert(book.alts, 1, alt)
        while #book.alts > KEEP_ALTS do table.remove(book.alts) end
    end
    alt.name = name
    local _, class = UnitClass("player")
    if Public(class) and type(class) == "string" then alt.class = class end
    local faction = UnitFactionGroup("player")
    if Public(faction) and type(faction) == "string" then alt.faction = faction end
end

-- Someone you just mailed, first on the recent list.
function Mail:Remember(name)
    name = Mail.Clean(name)
    local book = Mail.Book()
    if not name or not book then return end
    local at = Find(book.recent, name)
    if at then table.remove(book.recent, at) end
    table.insert(book.recent, 1, name)
    while #book.recent > MAX_RECENT do table.remove(book.recent) end
    Saved()
end

-- Right-click: a favourite or a recent name goes; a character of yours is
-- hidden (the star brings it back).
function Mail:Remove(entry)
    local book = Mail.Book()
    if not book or type(entry) ~= "table" then return end
    if entry.kind == "favourite" then
        self:RemoveFavourite(entry.name)
        return
    elseif entry.kind == "alt" then
        local _, alt = FindAlt(book.alts, entry.name)
        if alt then alt.hidden = true end
    elseif entry.kind == "recent" then
        local at = Find(book.recent, entry.name)
        if at then table.remove(book.recent, at) end
    end
    Saved()
    self:Draw()
end

-- What the list shows, in order: favourites, your characters on this side,
-- then recent names. Each name once; never you.
function Mail:Entries()
    local book = Mail.Book()
    local out = {}
    if not book then return out end
    local me = (Mail.Clean(UnitName("player")) or ""):lower()
    local faction = UnitFactionGroup("player")
    if not Public(faction) then faction = nil end
    local classOf, seen = {}, {}
    for _, alt in ipairs(book.alts) do
        if type(alt) == "table" and type(alt.name) == "string" then classOf[alt.name:lower()] = alt.class end
    end
    local function Add(kind, name)
        local key = name:lower()
        if key == me or seen[key] then return false end
        seen[key] = true
        out[#out + 1] = {kind = kind, name = name, class = classOf[key]}
        return true
    end
    for _, name in ipairs(book.favourites) do
        if type(name) == "string" then Add("favourite", name) end
    end
    local alts = 0
    for _, alt in ipairs(book.alts) do
        if alts >= MAX_ALTS then break end
        if type(alt) == "table" and type(alt.name) == "string" and not alt.hidden
            and (not alt.faction or not faction or alt.faction == faction) and Add("alt", alt.name) then
            alts = alts + 1
        end
    end
    for _, name in ipairs(book.recent) do
        if type(name) == "string" then Add("recent", name) end
    end
    return out
end

-- Fills the To box and moves on to the subject.
function Mail:Pick(name)
    local box = SendMailNameEditBox
    if not (box and box.SetText) then return end
    box:SetText(name)
    local subject = SendMailSubjectEditBox
    if subject and subject.SetFocus then subject:SetFocus() end
end

-- Frames ---------------------------------------------------------------------

local function ClassColour(class)
    local colour = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if type(colour) == "table" and type(colour.r) == "number" then return colour.r, colour.g, colour.b end
    return 1, 1, 1
end

function Mail:Panel()
    if self.panel then return self.panel end
    local parent = SendMailFrame
    if not parent then return nil end
    local panel = CreateFrame("Frame", "EraUIMailFavourites", parent, "BackdropTemplate")
    panel:SetWidth(WIDTH)
    panel:SetHeight(60)
    panel:SetPoint("TOPLEFT", MailFrame or parent, "TOPRIGHT", 4, -24)
    if panel.SetBackdrop then
        panel:SetBackdrop({bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 16, insets = {left = 4, right = 4, top = 4, bottom = 4}})
        panel:SetBackdropColor(0, 0, 0, .9)
    end
    panel:EnableMouse(true)
    panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    panel.title:SetPoint("TOPLEFT", 10, -10)
    panel.title:SetText("Send to")
    panel.hint = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    panel.hint:SetWidth(WIDTH - 20)
    panel.hint:SetJustifyH("LEFT")
    panel.rows, panel.headings = {}, {}
    self.panel = panel
    return panel
end

local function Row(panel, i)
    local row = panel.rows[i]
    if row then return row end
    row = CreateFrame("Button", nil, panel)
    row:SetSize(WIDTH - 16, ROW)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row.text:SetPoint("LEFT", 6, 0)
    row.text:SetPoint("RIGHT", -2, 0)
    row.text:SetJustifyH("LEFT")
    row:SetScript("OnClick", function(self, button)
        if not self.entry then return end
        if button == "RightButton" then Mail:Remove(self.entry) else Mail:Pick(self.entry.name) end
    end)
    panel.rows[i] = row
    return row
end

local function Heading(panel, i)
    local heading = panel.headings[i]
    if heading then return heading end
    heading = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    heading:SetJustifyH("LEFT")
    panel.headings[i] = heading
    return heading
end

function Mail:Star()
    if self.star then return self.star end
    local box = SendMailNameEditBox
    if not box then return nil end
    local star = CreateFrame("Button", "EraUIMailFavouriteStar", box)
    star:SetSize(14, 14)
    star:SetPoint("RIGHT", box, "RIGHT", -4, 0)
    if star.SetFrameLevel and box.GetFrameLevel then star:SetFrameLevel((box:GetFrameLevel() or 1) + 2) end
    star.icon = star:CreateTexture(nil, "ARTWORK")
    star.icon:SetAllPoints()
    local atlas = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("friendslist-favorite")
    if atlas and star.icon.SetAtlas then
        star.icon:SetAtlas("friendslist-favorite")
    else
        star.icon:SetTexture("Interface\\Common\\FavoritesIcon")
    end
    star:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    star:SetScript("OnClick", function() Mail:Toggle() end)
    self.star = star
    return star
end

-- The star lit while the To box's name is a favourite.
function Mail:UpdateStar()
    local star = self.star
    if not star then return end
    local box = SendMailNameEditBox
    local on = box and box.GetText and self:IsFavourite(box:GetText())
    if star.icon.SetDesaturated then star.icon:SetDesaturated(not on) end
    star.icon:SetAlpha(on and 1 or .45)
end

-- Draws the list again (and the star), or hides both while off.
function Mail:Draw()
    if not self.active then
        if self.panel then self.panel:Hide() end
        if self.star then self.star:Hide() end
        return
    end
    local panel, star = self:Panel(), self:Star()
    if star then
        star:Show()
        self:UpdateStar()
    end
    if not panel then return end
    local y, rows, headings, last = -28, 0, 0, nil
    for _, entry in ipairs(self:Entries()) do
        if entry.kind ~= last then
            headings = headings + 1
            local heading = Heading(panel, headings)
            heading:ClearAllPoints()
            heading:SetPoint("TOPLEFT", 10, y - 2)
            heading:SetText(HEADINGS[entry.kind])
            heading:Show()
            y, last = y - 16, entry.kind
        end
        rows = rows + 1
        local row = Row(panel, rows)
        row.entry = entry
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 8, y)
        row.text:SetText(entry.name)
        row.text:SetTextColor(ClassColour(entry.class))
        row:Show()
        y = y - ROW
    end
    for i = rows + 1, #panel.rows do
        panel.rows[i].entry = nil
        panel.rows[i]:Hide()
    end
    for i = headings + 1, #panel.headings do panel.headings[i]:Hide() end
    panel.hint:ClearAllPoints()
    panel.hint:SetPoint("TOPLEFT", 10, y - 6)
    panel.hint:SetText(rows > 0 and "Right-click a name to remove it."
        or "Type a name in the To box, then click the star to save it.")
    panel:SetHeight(-y + 16 + (panel.hint:GetStringHeight() or 12))
    panel:Show()
end

-- Hooks on the game's Send Mail tab and To box (once each, both do nothing
-- while off).
function Mail:Attach()
    local frame, box = SendMailFrame, SendMailNameEditBox
    if frame and frame.HookScript and not self.frameHooked then
        self.frameHooked = true
        frame:HookScript("OnShow", function() if Mail.active then Mail:Draw() end end)
    end
    if box and box.HookScript and not self.boxHooked then
        self.boxHooked = true
        box:HookScript("OnTextChanged", function() if Mail.active then Mail:UpdateStar() end end)
    end
    if type(SendMail) == "function" and not self.sendHooked then
        self.sendHooked = true
        hooksecurefunc("SendMail", function(recipient) if Mail.active then Mail.pending = Mail.Clean(recipient) end end)
    end
end

function Mail:OnEvent(event)
    if event == "MAIL_SEND_SUCCESS" then
        if self.pending then
            self:Remember(self.pending)
            self.pending = nil
            self:Draw()
        end
    elseif event == "MAIL_FAILED" then
        self.pending = nil
    elseif event == "MAIL_SHOW" then
        self:Attach()
        self:Draw()
    end
end

-- Follows the option, at once both ways.
function Mail:Refresh()
    local want = self:On()
    self.active = want
    if not self.frame then
        self.frame = CreateFrame("Frame")
        self.frame:SetScript("OnEvent", function(_, event) Mail:OnEvent(event) end)
    end
    for _, event in ipairs(EVENTS) do
        if want then pcall(self.frame.RegisterEvent, self.frame, event) else pcall(self.frame.UnregisterEvent, self.frame, event) end
    end
    if want then
        self:Learn()
        self:Attach()
    else
        self.pending = nil
    end
    self:Draw()
end

function Mail:Initialize()
    self:Refresh()
end
