local _, EraUI = ...
-- Command Palette (/era > Windows & Tooltips, /erap, or its key in the
-- game's Key Bindings): one key opens a search box; type a few letters of a
-- window ("rep", "macro", "cal"), an /era option or an addon's menu and press
-- Enter. So one key can stand in for a dozen. Up and Down pick another line,
-- Escape closes it. What you open most comes first.
--
-- It opens the game's windows the way their own buttons do, never in a
-- fight, when the game won't let an addon open most of them.
local Module = {}
EraUI:RegisterModule("CommandPalette", Module)

local Kit = EraUI.WindowKit
local Number = Kit.Number
local ROW, LINES = 24, 9
local window, list
local pick = 1

local function Active()
    return EraUI:GetSetting("enabled") ~= false and EraUI:GetSetting("commandPalette") == true
end

-- What it can open ----------------------------------------------------------------------

local function Click(...)
    local names = {...}
    return function()
        for _, name in ipairs(names) do
            local button = _G[name]
            if button and type(button.Click) == "function" then return button:Click() end
        end
    end
end
local function Call(name, ...)
    local values = {...}
    return function()
        if type(_G[name]) == "function" then _G[name](unpack(values)) end
    end
end
local function HasAny(...)
    local names = {...}
    return function()
        for _, name in ipairs(names) do if _G[name] then return true end end
        return false
    end
end

-- name, more words it's found by, what opens it, when it's there, safe in a fight
local MENUS = {
    {"Character", "gear equipment stats sheet paperdoll", Call("ToggleCharacter", "PaperDollFrame")},
    {"Reputation", "rep faction factions standing", Call("ToggleCharacter", "ReputationFrame")},
    {"Spellbook", "spells abilities book", Click("SpellbookMicroButton", "PlayerSpellsMicroButton"), HasAny("SpellbookMicroButton", "PlayerSpellsMicroButton")},
    {"Talents", "talent tree spec points", Click("TalentMicroButton", "PlayerSpellsMicroButton"), HasAny("TalentMicroButton", "PlayerSpellsMicroButton")},
    {"Professions", "profession skills crafting recipes trade", Click("ProfessionMicroButton"), HasAny("ProfessionMicroButton")},
    {"Legacy", "challenges rewards", Click("LegacyMicroButton"), HasAny("LegacyMicroButton")},
    {"Achievements", "achievement", Click("AchievementMicroButton"), HasAny("AchievementMicroButton")},
    {"Quest Log", "quests journal", Click("QuestLogMicroButton"), HasAny("QuestLogMicroButton")},
    {"World Map", "map zone", Call("ToggleWorldMap"), HasAny("ToggleWorldMap")},
    {"Friends", "friend social ignore", Call("ToggleFriendsFrame", 1), HasAny("ToggleFriendsFrame")},
    {"Who", "search players", Call("ToggleFriendsFrame", 2), HasAny("ToggleFriendsFrame")},
    {"Guild", "roster members", Click("GuildMicroButton"), HasAny("GuildMicroButton")},
    {"Group Finder", "lfg lfd dungeon finder looking for group pvp battleground", Click("LFDMicroButton"), HasAny("LFDMicroButton")},
    {"Collections", "mounts pets toys", Click("CollectionsMicroButton"), HasAny("CollectionsMicroButton")},
    {"Bags", "backpack inventory items", Call("ToggleAllBags"), HasAny("ToggleAllBags"), true},
    {"Calendar", "events holidays date", Call("ToggleCalendar"), HasAny("ToggleCalendar")},
    {"Macros", "macro window", Call("ShowMacroFrame"), HasAny("ShowMacroFrame")},
    {"Key Bindings", "keybindings keys keybinds hotkeys", function()
        if Settings and Settings.OpenToCategory then Settings.OpenToCategory(Settings.KEYBINDINGS_CATEGORY_ID) end
    end, function() return Settings ~= nil and Settings.KEYBINDINGS_CATEGORY_ID ~= nil end},
    {"Game Options", "settings graphics sound interface", function() if SettingsPanel then SettingsPanel:Open() end end, HasAny("SettingsPanel")},
    {"AddOn List", "addons add-ons mods", function() if ShowUIPanel then ShowUIPanel(AddonList) end end, HasAny("AddonList")},
    {"Help", "ticket support gm customer", Call("ToggleHelpFrame"), HasAny("ToggleHelpFrame")},
    {"Reload the interface", "reloadui rl", function() if C_UI and C_UI.Reload then C_UI.Reload() else ReloadUI() end end},
    {"EraUI Options", "era settings", function() EraUI.modules.Settings:ShowSettings() end, nil, true},
    {"Bank Viewer", "banks alts characters items", function() EraUI.modules.BankViewer.Toggle() end,
        function() return EraUI:GetSetting("bankViewer") == true end, true},
    {"Macro List", "macros ready made class", function() EraUI.modules.MacroList.Toggle() end,
        function() return EraUI:GetSetting("macroList") == true end, true},
}

local function Plain(text) -- colours and icons out of an addon's own name
    return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):match("^%s*(.-)%s*$"))
end

-- Every entry there now: {name, kind, words, run, safe}.
function Module.All()
    local entries = {}
    for _, menu in ipairs(MENUS) do
        if not menu[4] or menu[4]() then
            entries[#entries + 1] = {name = menu[1], kind = "", words = (menu[1] .. " " .. menu[2]):lower(), run = menu[3], safe = menu[5],
                order = #entries + 1}
        end
    end
    -- Addons with an entry in the game's own AddOns menu by the minimap.
    local compartment = _G.AddonCompartmentFrame
    for _, addon in ipairs(compartment and type(compartment.registeredAddons) == "table" and compartment.registeredAddons or {}) do
        if type(addon) == "table" and type(addon.text) == "string" and type(addon.func) == "function" then
            local name = Plain(addon.text)
            if name ~= "" and name ~= "EraUI" then
                entries[#entries + 1] = {name = name, kind = "AddOn", words = name:lower() .. " addon", order = 1000 + #entries,
                    run = function() addon.func(compartment, {buttonName = "LeftButton"}, window) end}
            end
        end
    end
    return entries
end

-- The /era options, found by name once something is typed.
local function Options(text)
    local found = {}
    local settings = EraUI.modules.Settings
    local frame = settings and settings.frame
    if not (frame and type(frame.checks) == "table" and type(frame.rowHome) == "table" and frame.JumpTo) then return found end
    for key, row in pairs(frame.checks) do
        local name = row.labelText
        if frame.rowHome[key] and type(name) == "string" and Kit.Matches(name:lower(), text) then
            found[#found + 1] = {name = name, kind = "/era", words = name:lower(), order = 2000, safe = true, run = function()
                settings:ShowSettings()
                frame:JumpTo(key)
            end}
        end
    end
    return found
end

local function Used(name)
    local uses = type(EraUIDB) == "table" and type(EraUIDB.paletteUses) == "table" and EraUIDB.paletteUses
    return uses and Number(uses[name]) or 0
end

function Module.Find(text)
    text = (text or ""):lower()
    local found = {}
    for _, entry in ipairs(Module.All()) do
        if Kit.Matches(entry.words, text) then found[#found + 1] = entry end
    end
    if text:find("%S") then
        for _, entry in ipairs(Options(text)) do found[#found + 1] = entry end
    end
    local first = text:match("%S+") or ""
    for _, entry in ipairs(found) do
        local name = entry.name:lower()
        -- A name starting with what's typed, then one holding it, then the rest.
        entry.rank = first == "" and 0 or name:sub(1, #first) == first and 0 or name:find(first, 1, true) and 1 or 2
        entry.used = Used(entry.name)
    end
    table.sort(found, function(a, b)
        if a.rank ~= b.rank then return a.rank < b.rank end
        if (a.kind == "/era") ~= (b.kind == "/era") then return b.kind == "/era" end
        if a.used ~= b.used then return a.used > b.used end
        if a.order ~= b.order then return a.order < b.order end
        return a.name < b.name
    end)
    return found
end

-- The window ------------------------------------------------------------------------------

local function Run(entry)
    if not entry then return end
    if InCombatLockdown() and not entry.safe then
        window.line:SetText(entry.name .. " can't be opened from here in a fight.")
        return
    end
    window:Hide()
    EraUIDB = EraUIDB or {}
    if type(EraUIDB.paletteUses) ~= "table" then EraUIDB.paletteUses = {} end
    EraUIDB.paletteUses[entry.name] = Used(entry.name) + 1
    local fine, problem = pcall(entry.run)
    if not fine then
        EraUI:Print(entry.name .. " didn't open.")
        local report = geterrorhandler and geterrorhandler()
        if report then report(problem) end
    end
end

local function Pick(index)
    if #list.entries == 0 then return end
    if index < 1 then index = #list.entries elseif index > #list.entries then index = 1 end
    pick = index
    list.selected = index
    list:Reach(index)
end

local function Search()
    pick = 1
    list.selected = 1
    local found = Module.Find(window.box:GetText())
    list:Fill(found)
    window.line:SetText(#found == 0 and "Nothing by that name." or "Enter opens it, Up and Down pick, Escape closes")
end

local function Build()
    window = Kit.Window("EraUICommandPalette", 380, 60 + ROW * LINES + 26, "Open...")
    window:SetFrameStrata("DIALOG")
    window:ClearAllPoints()
    window:SetPoint("CENTER", 0, 140)
    window.box = Kit.Search(window, 352, "Type a window, an option or an addon", function() if list then Search() end end)
    window.box:SetPoint("TOPLEFT", 14, -32)
    window.box:SetScript("OnEnterPressed", function() Run(list.entries[pick]) end)
    window.box:SetScript("OnEscapePressed", function() window:Hide() end)
    window.box:SetScript("OnArrowPressed", function(_, key)
        if key == "UP" then Pick(pick - 1) elseif key == "DOWN" then Pick(pick + 1) end
    end)
    window.box:SetScript("OnTabPressed", function() Pick(pick + (IsShiftKeyDown() and -1 or 1)) end)
    if window.box.SetAltArrowKeyMode then window.box:SetAltArrowKeyMode(false) end
    list = Kit.List(window, ROW, function(row)
        row.kind = Kit.Text(row, "GameFontDisableSmall")
        row.kind:SetPoint("RIGHT", -6, 0)
        row.name = Kit.Text(row, "GameFontHighlight")
        row.name:SetPoint("LEFT", 8, 0)
        row.name:SetPoint("RIGHT", row.kind, "LEFT", -6, 0)
    end, function(row, entry)
        row.name:SetText(entry.name)
        row.kind:SetText(entry.kind)
    end, function(entry) Run(entry) end)
    list:SetPoint("TOPLEFT", 14, -62)
    list:SetPoint("TOPRIGHT", -14, -62)
    list:SetHeight(ROW * LINES + 4)
    window.line = Kit.Text(window, "GameFontDisableSmall")
    window.line:SetPoint("BOTTOMLEFT", 14, 7)
    window:HookScript("OnHide", function() window.box:ClearFocus() end)
end

function Module.Toggle()
    if not Active() then
        EraUI:Print("Command Palette is off. Turn it on in /era > Windows & Tooltips.")
        return
    end
    if not window then Build() end
    if window:IsShown() then return window:Hide() end
    window.box:SetText("")
    window:Show()
    Search()
    window.box:SetFocus()
end

function Module:Refresh()
    if Active() then
        if not SlashCmdList.ERAUIPALETTE then
            SLASH_ERAUIPALETTE1 = "/erap"
            SlashCmdList.ERAUIPALETTE = function() Module.Toggle() end
        end
    elseif window then
        window:Hide()
    end
end

-- The key in the game's Key Bindings menu clicks this plain button, as the
-- key lets go, so its letter never lands in the box.
function Module:Initialize()
    local key = CreateFrame("Button", "EraUICommandPaletteBind", UIParent)
    key:RegisterForClicks("AnyUp")
    key:SetScript("OnClick", function() Module.Toggle() end)
    if Active() then self:Refresh() end
end
