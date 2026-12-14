local _, EraUI = ...
-- Bank Viewer (/era > Bags & Vendors > Bank & Marks, /erabank, or its key in the
-- game's Key Bindings): your bank and bags, and your other characters',
-- from anywhere. The bank is as it was when that character last had it open,
-- the bags as they last were. Search looks through everyone at once. Item
-- tooltips say who else has some.
--
-- Only looking: nothing can be moved from here.
local Module = {}
EraUI:RegisterModule("BankViewer", Module)

local Kit = EraUI.WindowKit
local Number = Kit.Number
local ROW = 26
local window, events, queued, tipped, dirtyBank
local picked, place = nil, "bank" -- the character showing, and "bank" or "bags"

local function Active()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("bankViewer") == true
end

-- What's kept: EraUIDB.bankBook[name] = {class, level, bank, bankAt, bags, bagsAt},
-- each list {{id, count, link}, ...} with stacks of one item together ---------------

local function Book()
    EraUIDB = EraUIDB or {}
    if type(EraUIDB.bankBook) ~= "table" then EraUIDB.bankBook = {} end
    return EraUIDB.bankBook
end

-- Your own page: your whole name, with the realm where the game has one.
function Module.Me()
    local name = EraUI:PlayerFullName()
    if type(name) ~= "string" or name == "" then return nil end
    return name
end

function Module.Read(bags)
    local list, at, seen = {}, {}, 0
    for _, bag in ipairs(bags) do
        for slot = 1, Number(C_Container.GetContainerNumSlots(bag)) or 0 do
            seen = seen + 1
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id = type(info) == "table" and Number(info.itemID)
            if id then
                local link = type(info.hyperlink) == "string" and info.hyperlink:match("|H(item:[^|]+)|h") or "item:" .. id
                if not at[link] then
                    list[#list + 1] = {id, 0, link}
                    at[link] = list[#list]
                end
                at[link][2] = at[link][2] + (Number(info.stackCount) or 1)
            end
        end
    end
    return list, seen
end

local function Mine()
    local me = Module.Me()
    if not me then return end
    local book = Book()
    if type(book[me]) ~= "table" then book[me] = {} end
    local _, class = UnitClass("player")
    book[me].class, book[me].level = class, Number(UnitLevel("player"))
    return book[me]
end

local function KeepBags()
    local mine = Mine()
    if not mine then return end
    local bags = {}
    for bag = 0, NUM_BAG_SLOTS or 4 do bags[#bags + 1] = bag end
    local list, seen = Module.Read(bags)
    if seen > 0 then mine.bags, mine.bagsAt = list, time() end
end

local function KeepBank()
    local mine = Mine()
    if not mine or not (BankFrame and BankFrame:IsShown() and C_Bank) then return end
    local kinds = Enum and Enum.BankType or {}
    local fine, ids = pcall(C_Bank.FetchPurchasedBankTabIDs, kinds.Character or 0)
    if fine and type(ids) == "table" then
        local list, seen = Module.Read(ids)
        if seen > 0 then mine.bank, mine.bankAt = list, time() end
    end
end

-- Who has an item, best stocked first: {{name, total, bank, bags, class}, ...}.
function Module.Owners(id, skip)
    local list = {}
    for name, page in pairs(type(EraUIDB) == "table" and type(EraUIDB.bankBook) == "table" and EraUIDB.bankBook or {}) do
        if type(page) == "table" and name ~= skip then
            local has = {bank = 0, bags = 0}
            for part in pairs(has) do
                for _, item in ipairs(type(page[part]) == "table" and page[part] or {}) do
                    if item[1] == id then has[part] = has[part] + (item[2] or 1) end
                end
            end
            if has.bank + has.bags > 0 then
                list[#list + 1] = {name = name, total = has.bank + has.bags, bank = has.bank, bags = has.bags, class = page.class}
            end
        end
    end
    table.sort(list, function(a, b)
        if a.total ~= b.total then return a.total > b.total end
        return a.name < b.name
    end)
    return list
end

local function Where(owner)
    local parts = {}
    if owner.bank > 0 then parts[#parts + 1] = "bank " .. owner.bank end
    if owner.bags > 0 then parts[#parts + 1] = "bags " .. owner.bags end
    return table.concat(parts, ", ")
end

local function TipLines(id)
    if not Active() then return end
    local rows, me = {}, Module.Me()
    for i, owner in ipairs(Module.Owners(id)) do
        if i > 8 then break end
        -- Your own bags need no line; your bank does.
        if owner.name ~= me then rows[#rows + 1] = {owner.name, Where(owner), .7, .8, 1}
        elseif owner.bank > 0 then rows[#rows + 1] = {"Your bank", tostring(owner.bank), .7, .8, 1} end
    end
    return rows
end

-- The window ---------------------------------------------------------------------------

local function ClassColour(class)
    local colour = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if colour then return colour.r, colour.g, colour.b end
    return 1, 1, 1
end

local function Names()
    local list, me = {}, Module.Me()
    for name, page in pairs(Book()) do
        if type(page) == "table" then list[#list + 1] = {name = name, page = page} end
    end
    table.sort(list, function(a, b)
        if (a.name == me) ~= (b.name == me) then return a.name == me end
        return a.name < b.name
    end)
    return list
end

local function Entry(item, owner, part)
    local name, link, quality = C_Item.GetItemInfo(item[3] or item[1])
    local _, _, _, _, icon = C_Item.GetItemInfoInstant(item[1])
    return {id = item[1], count = item[2] or 1, name = name, link = link or item[3], quality = Number(quality) or 1, icon = icon,
        owner = owner, part = part}
end

function Module.Entries(text)
    local list = {}
    local waiting = false
    local function Add(name, page, part)
        for _, item in ipairs(type(page[part]) == "table" and page[part] or {}) do
            local entry = Entry(item, name, part)
            if not entry.name then waiting = true end -- asked for; drawn again as the game answers
            if text == "" or Kit.Matches((entry.name or ""):lower(), text) then list[#list + 1] = entry end
        end
    end
    if text ~= "" then
        for _, who in ipairs(Names()) do Add(who.name, who.page, "bank"); Add(who.name, who.page, "bags") end
    elseif picked and Book()[picked] then
        Add(picked, Book()[picked], place)
    end
    table.sort(list, function(a, b)
        if a.quality ~= b.quality then return a.quality > b.quality end
        if (a.name or "") ~= (b.name or "") then return (a.name or "") < (b.name or "") end
        return (a.owner or "") < (b.owner or "")
    end)
    return list, waiting
end

local function Draw(keep)
    if not window or not window:IsShown() then return end
    local text = window.search:GetText() or ""
    text = text:find("%S") and text or ""
    window.names:Fill(Names(), true)
    local list, waiting = Module.Entries(text)
    window.waiting = waiting
    window.items:Fill(list, keep)
    for key, button in pairs(window.places) do
        button.name:SetTextColor(unpack((text == "" and key == place) and Kit.GOLD or Kit.GREY))
    end
    local page = picked and Book()[picked]
    local line
    if text ~= "" then
        line = #list == 0 and "Nobody has that." or #list .. (#list == 1 and " match" or " matches") .. " on all your characters"
    elseif not page or type(page[place]) ~= "table" then
        line = place == "bank" and "Open the bank once on this character and it's kept here." or "Log in once on this character."
    else
        line = ("%d different item%s, seen %s"):format(#list, #list == 1 and "" or "s", Kit.Ago(page[place .. "At"]))
    end
    window.line:SetText(line)
end

local function Build()
    window = Kit.Window("EraUIBankViewer", 560, 460, "Banks and bags")
    window.search = Kit.Search(window, 350, "Search every character", function() Draw() end)
    window.search:SetPoint("TOPRIGHT", -14, -36)
    window.places = {}
    for i, part in ipairs({{"bank", "Bank"}, {"bags", "Bags"}}) do
        local button = CreateFrame("Button", nil, window)
        button:SetSize(60, 24)
        button:SetPoint("TOPLEFT", 14 + (i - 1) * 64, -36)
        button.name = Kit.Text(button, "GameFontNormal")
        button.name:SetPoint("CENTER")
        button.name:SetText(part[2])
        button:SetScript("OnClick", function()
            place = part[1]
            window.search:SetText("")
            Draw()
        end)
        window.places[part[1]] = button
    end
    window.names = Kit.List(window, 20, function(row)
        row.name = Kit.Text(row)
        row.name:SetPoint("LEFT", 6, 0)
        row.name:SetPoint("RIGHT", -4, 0)
    end, function(row, who)
        row.name:SetText(who.name)
        row.name:SetTextColor(ClassColour(who.page.class))
        row.picked:SetShown(who.name == picked)
    end, function(who, button)
        if button == "RightButton" and IsShiftKeyDown() and who.name ~= Module.Me() then
            Book()[who.name] = nil
            if picked == who.name then picked = Module.Me() end
        else
            picked = who.name
            window.search:SetText("")
        end
        Draw()
    end)
    window.names:SetPoint("TOPLEFT", 14, -68)
    window.names:SetPoint("BOTTOMLEFT", 14, 34)
    window.names:SetWidth(170)
    window.items = Kit.List(window, ROW, function(row)
        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(ROW - 4, ROW - 4)
        row.icon:SetPoint("LEFT", 2, 0)
        row.count = Kit.Text(row)
        row.count:SetPoint("RIGHT", -6, 0)
        row.name = Kit.Text(row)
        row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
        row.name:SetPoint("RIGHT", row.count, "LEFT", -6, 0)
        row:SetScript("OnEnter", function(self)
            if self.entry then
                local extra = {}
                for _, line in ipairs(Kit.Lines(self.entry.id, self.entry.link, self.entry.count)) do
                    extra[#extra + 1] = {line[1], line[3], line[4], line[5], right = line[2] and {line[2], 1, 1, 1} or nil}
                end
                Kit.ItemTip(self, "RIGHT", self.entry.link, extra)
            end
        end)
    end, function(row, entry)
        row.icon:SetTexture(entry.icon)
        row.name:SetText(entry.name or "...")
        local colour = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[entry.quality]
        if colour then row.name:SetTextColor(colour.r, colour.g, colour.b) else row.name:SetTextColor(1, 1, 1) end
        local searching = (window.search:GetText() or ""):find("%S")
        row.count:SetText(searching and ("%s, %s: %d"):format(entry.owner, entry.part, entry.count) or entry.count > 1 and "x" .. entry.count or "")
    end, function(entry)
        if IsModifiedClick("CHATLINK") and entry.link and HandleModifiedItemClick then
            local _, link = C_Item.GetItemInfo(entry.link)
            HandleModifiedItemClick(link or entry.link)
        end
    end)
    window.items:SetPoint("TOPLEFT", window.names, "TOPRIGHT", 8, 0)
    window.items:SetPoint("BOTTOMRIGHT", -14, 34)
    window.line = Kit.Text(window, "GameFontDisableSmall")
    window.line:SetPoint("BOTTOMLEFT", 14, 14)
    window.hint = Kit.Text(window, "GameFontDisableSmall")
    window.hint:SetPoint("BOTTOMRIGHT", -14, 14)
    window.hint:SetText("Shift and right-click a name to forget it")
    window:SetScript("OnShow", function() Draw() end)
end

function Module.Toggle()
    if not Active() then
        EraUI:Print("Bank Viewer is off. Turn it on in /era > Bags & Vendors > Bank & Marks.")
        return
    end
    if not window then Build() end
    if window:IsShown() then return window:Hide() end
    KeepBags()
    picked = Module.Me()
    window.search:SetText("")
    window:Show()
end

local function Later()
    if queued then return end
    queued = true
    C_Timer.After(1, function()
        queued = false
        if not Active() then return end
        KeepBags()
        if dirtyBank then dirtyBank = false; KeepBank() end
        Draw(true)
    end)
end

function Module:Refresh()
    if Active() then
        if not tipped then
            tipped = true
            Kit.OnItemTip(TipLines)
        end
        if not events then
            events = CreateFrame("Frame")
            events:SetScript("OnEvent", function(_, event)
                if event == "GET_ITEM_INFO_RECEIVED" then
                    if window and window:IsShown() and window.waiting then Later() end
                    return
                end
                if event == "BANKFRAME_CLOSED" then return end
                if event == "BANKFRAME_OPENED" then C_Timer.After(0, KeepBank) end -- a quick look still counts
                if BankFrame and BankFrame:IsShown() or event == "BANKFRAME_OPENED" then dirtyBank = true end
                Later()
            end)
        end
        for _, event in ipairs({"PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "PLAYERBANKSLOTS_CHANGED",
            "GET_ITEM_INFO_RECEIVED"}) do events:RegisterEvent(event) end
        if not SlashCmdList.ERAUIBANK then
            SLASH_ERAUIBANK1 = "/erabank"
            SlashCmdList.ERAUIBANK = function() Module.Toggle() end
        end
        Later()
    else
        if events then events:UnregisterAllEvents() end
        if window then window:Hide() end
    end
end

-- The key in the game's Key Bindings menu clicks this plain button, whether
-- the option is on or off (Core/Init.lua names it).
function Module:Initialize()
    local key = CreateFrame("Button", "EraUIBankViewerBind", UIParent)
    key:RegisterForClicks("AnyUp")
    key:SetScript("OnClick", function() Module.Toggle() end)
    if Active() then self:Refresh() end
end
