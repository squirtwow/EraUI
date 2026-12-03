-- Context Menus (/era > Windows & Tooltips; Modules/ContextMenus.lua) on a
-- small mock of the game's menus: nothing hooked with it or Dark Mode off;
-- on, the game's box is hidden under EraUI's own, which takes no mouse, hides
-- with its menu and isn't shown for another style's; no key is written on a
-- menu or a row and none of the game's pools is asked for a piece. Run from
-- the addon folder.
local checks = 0
local function equal(got, want, label)
    checks = checks + 1
    assert(got == want, label .. ": expected " .. tostring(want) .. ", got " .. tostring(got))
end

-- A texture or a frame that counts what it is given. A sealed one (the
-- game's) fails on any key written, and on the pools' calls.
local function Piece(kind, atlas)
    local state = {alpha = 1, atlas = atlas, kind = kind}
    local api = {}
    function api.IsObjectType(_, want) return want == kind end
    function api.GetAtlas() return state.atlas end
    function api.SetAlpha(_, v) state.alpha = v end
    function api.SetTexture(_, v) state.texture = v end
    function api.SetVertexColor(_, r, g, b) state.colour = string.format("%.2f %.2f %.2f", r, g, b) end
    function api.SetDesaturated(_, v) state.desaturated = v end
    return setmetatable({}, {__index = api, __newindex = function(_, key) error("wrote " .. tostring(key) .. " on a game piece") end}), state
end
local function Owner(regions, keys)
    local state = {forbidden = false, level = 7}
    local api = {}
    for key, value in pairs(keys or {}) do api[key] = value end
    function api.GetRegions() return unpack(regions) end
    function api.GetFrameLevel() return state.level end
    function api.IsForbidden() return state.forbidden end
    for _, name in ipairs({"AttachTexture", "AttachFrame", "AttachTemplate", "AttachFontString", "CreateTexture"}) do
        api[name] = function() error(name .. " asked of a game menu") end
    end
    return setmetatable({}, {__index = api, __newindex = function(_, key) error("wrote " .. tostring(key) .. " on a game menu") end}), state
end
unpack = unpack or table.unpack

local made, hooks, login
local settings, grey
local function Load()
    made, hooks, login = {}, {}, nil
    _G.MenuStyle1Mixin = {Generate = function() end}
    _G.MenuStyle2Mixin = {Generate = function() end}
    _G.MenuVariants = {CreateHighlight = function() end, CreateDivider = function() end}
    _G.MenuTemplates = {CreateSelectionTextures = function() end}
    _G.hooksecurefunc = function(owner, name, post)
        local real = owner[name]
        hooks[#hooks + 1] = name
        owner[name] = function(...) real(...); post(...) end
    end
    _G.CreateFrame = function(kind, _, parent, template)
        local f = {kind = kind, parent = parent, template = template, scripts = {}, points = {}, shown = true}
        function f:RegisterEvent(event) if event == "PLAYER_LOGIN" then login = self end end
        function f:UnregisterAllEvents() self.gone = true end
        function f:SetScript(name, fn) self.scripts[name] = fn end
        function f:SetPoint(point, to, rel, x, y) self.points[#self.points + 1] = {point, to, rel, x, y} end
        function f:EnableMouse(v) self.mouse = v end
        function f:SetBackdrop(v) self.backdrop = v end
        function f:SetBackdropColor(r, g, b, a) self.fill = {r, g, b, a} end
        function f:SetBackdropBorderColor(r) self.edge = string.format("%.2f", r) end
        function f:SetFrameLevel(v) self.level = v end
        function f:Show() self.shown = true end
        function f:Hide() self.shown = false end
        if parent then made[#made + 1] = f end
        return f
    end
    local E = {modules = {}, Classic = {
        DarkGrey = function() return grey, grey, grey end, DarkCrossGrey = function() return .6, .6, .6 end}}
    function E:RegisterModule(name, module) self.modules[name] = module end
    function E:GetSetting(key) return settings[key] end
    assert(loadfile("Modules/ContextMenus.lua"))("EraUI", E)
    login.scripts.OnEvent(login, "PLAYER_LOGIN")
    return E.modules.ContextMenus
end

grey = .42
for _, off in ipairs({{enabled = true, darkMode = true}, {enabled = true, contextMenus = true}, {contextMenus = true, darkMode = true}}) do
    settings = off
    Load()
    equal(#hooks, 0, "off, or without Dark Mode or EraUI: nothing hooked")
end

settings = {enabled = true, contextMenus = true, darkMode = true}
local Menus = Load()
equal(table.concat(hooks, ","), "Generate,CreateHighlight,CreateDivider,CreateSelectionTextures", "on: four post-hooks")
equal(login.gone, true, "and it stops listening")
Menus:Start()
equal(#hooks, 4, "hooked once")

-- A menu opens.
local back, backState = Piece("Texture", "common-dropdown-bg")
local menu, menuState = Owner({back})
MenuStyle1Mixin.Generate(menu)
equal(#made, 1, "one box")
local box = made[1]
equal(box.parent == menu and box.shown and box.level == 7, true, "EraUI's own, on that menu, behind its rows")
equal(box.mouse, false, "it takes no mouse")
equal(backState.alpha, 0, "the game's box hidden under it")
equal(box.edge .. " " .. box.fill[4], "1.00 0.92", "the tooltips' bevel at Darkness 58")
equal(box.points[1][1] .. box.points[1][4] .. " " .. box.points[2][1] .. box.points[2][4], "TOPLEFT-5 BOTTOMRIGHT5", "pinned by two corners")

-- It closes, and the same menu frame comes back, darker by then.
box.scripts.OnHide(box)
equal(box.shown, false, "hidden with its menu, its own shown flag too")
grey, menuState.level = .1, 12
MenuStyle1Mixin.Generate(menu)
equal(#made .. " " .. tostring(box.shown) .. " " .. box.level .. " " .. box.edge, "1 true 12 0.24", "the same box again, at its new level and the slider's shade")

-- Another style on that frame, a box the game drew another way, a forbidden menu.
box.scripts.OnHide(box)
MenuStyle2Mixin.Generate(menu)
equal(box.shown, false, "another style's menu on that frame: no box")
local other, otherState = Piece("Texture", "something-else")
MenuStyle1Mixin.Generate((Owner({other})))
equal(#made .. " " .. otherState.alpha, "1 1", "art it doesn't know: left as the game drew it")
local sealed, sealedState = Owner({(Piece("Texture", "common-dropdown-bg"))})
sealedState.forbidden = true
MenuStyle1Mixin.Generate(sealed)
equal(#made, 1, "a forbidden menu is left alone")

-- A row's pieces.
local glow, glowState = Piece("Texture")
MenuVariants.CreateHighlight((Owner({}, {highlight = glow})))
equal(glowState.texture .. " " .. glowState.colour, "Interface\\Buttons\\WHITE8X8 0.30 0.30 0.30", "the row under the mouse: flat grey")
local mark, markState = Piece("Texture")
MenuTemplates.CreateSelectionTextures((Owner({}, {leftTexture1 = mark})))
equal(markState.colour, "0.60 0.60 0.60", "a tick's square in grey")
local line, lineState = Piece("Texture")
MenuVariants.CreateDivider((Owner({line, (Piece("FontString"))})))
equal(lineState.colour .. " " .. tostring(lineState.desaturated), "0.60 0.60 0.60 true", "a line between groups in grey")
MenuVariants.CreateHighlight((Owner({})))
MenuTemplates.CreateSelectionTextures((Owner({})))
equal(#made, 1, "a row without them: nothing happens")

-- A game without these menus.
settings = {enabled = true, contextMenus = true, darkMode = true}
_G.CreateFrame = _G.CreateFrame
local module = Load()
module.started = nil
hooks = {}
_G.MenuStyle1Mixin = nil
module:Start()
equal(#hooks, 0, "no such menus: nothing hooked")
print("TestContextMenus: " .. checks .. " checks passed")
