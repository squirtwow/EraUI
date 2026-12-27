local _, EraUI = ...

-- Look-around Minimap's map (Modules/MinimapLook.lua opens, feeds and closes
-- it). The zone map drawn from the game's own tiles (C_Map.GetMapArtLayers,
-- GetMapArtLayerTextures) and the explored areas the game hands over
-- (C_MapExplorationInfo), in a panel the size of the minimap, round-masked
-- when the minimap is round. It opens centred on you at the minimap's own
-- scale (C_Map.GetMapWorldSize against the minimap's yards across at its
-- zoom), a drag moves it, held to the map's edges, and the wheel zooms
-- toward the pointer, out to the whole zone, then the zone shrinks into its
-- continent (C_Map.GetMapRectOnMap) while the continent fades in; on the
-- continent the wheel goes back in to the zone under the pointer. Your arrow
-- from C_Map.GetPlayerMapPosition and GetPlayerFacing.
--
-- Squirt's own zoom map code (ForeverEnhancedMap's ZoomMap.lua), made
-- EraUI's own here. Nothing of the game's map or minimap is changed: the
-- minimap is only read (its zoom, to match its scale). Every value from the
-- game is checked for a secret before it's compared or counted.
local V = {}
EraUI.MinimapLookView = V

local abs, min, max, floor, ceil = math.abs, math.min, math.max, math.floor, math.ceil
local exp, log = math.exp, math.log

local L = {
    NOTCH = 1.25, -- each wheel notch zooms this much
    EASE = 12, -- how quickly an eased zoom closes in, per second
    SWITCH = .4, -- seconds a zone takes to shrink into or grow out of its continent
    PAUSE = .25, -- seconds after a map change before the wheel can change maps again
    STILL = 4, -- a press that moves no more px than this is no drag
    KEEP = 3, -- maps kept built
    OUTER = 2, -- a map of this type or above (World 1, Continent 2) can go in to a map inside it
    ZONE = 3, -- a zone or deeper starts at the minimap's own scale
    FALLBACK = 6, -- the start zoom (over the whole map's fit) when the game won't give the map's size in yards
    -- The minimap's yards across at each of its zoom levels, 0 first.
    OUTDOOR = {466 + 2 / 3, 400, 333 + 1 / 3, 266 + 2 / 3, 200, 133 + 1 / 3},
    INDOOR = {300, 240, 180, 120, 80, 50},
    ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask",
    CLAMP = "CLAMPTOBLACKADDITIVE",
    ARROW_ATLAS = "UI-WorldMapArrow",
    ARROW_FILE = "Interface\\Minimap\\MinimapArrow",
    FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",
}
V.L = L

-- Everything the map keeps, in one table.
local S = {sheets = {}, infos = {}, cam = {z = 1, goal = 1, cx = .5, cy = .5}, spot = {}, stamp = 0, round = false,
    masked = setmetatable({}, {__mode = "k"})}
V.S = S

-- Reading the game ---------------------------------------------------------

local function IsSecret(value) return issecretvalue ~= nil and issecretvalue(value) == true end
local function Number(value)
    if IsSecret(value) or type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then return nil end
    return value
end
local function Text(value)
    if IsSecret(value) or type(value) ~= "string" then return nil end
    return value
end
V.IsSecret, V.Number, V.Text = IsSecret, Number, Text

local function Now()
    if type(GetTime) ~= "function" then return 0 end
    return Number(GetTime()) or 0
end
V.Now = Now

-- A C_Map call that can't break anything: its first four answers, or nothing.
local function Ask(name, ...)
    local fn = C_Map and C_Map[name]
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c, d
end

local function Details(mapID)
    local details = Ask("GetMapInfo", mapID)
    if IsSecret(details) or type(details) ~= "table" then return nil end
    return details
end

local function ParentOf(mapID)
    local details = Details(mapID)
    local parent = details and Number(details.parentMapID)
    if parent and parent > 0 and parent ~= mapID then return parent end
    return nil
end

-- What a map needs to be drawn: its art's size, zoom range and tiles (row by
-- row), name, type and the map above it. Nil when its art can't be read.
local function Read(mapID)
    local layers = Ask("GetMapArtLayers", mapID)
    if IsSecret(layers) or type(layers) ~= "table" then return nil end
    local layer = layers[1]
    if IsSecret(layer) or type(layer) ~= "table" then return nil end
    local W, H = Number(layer.layerWidth), Number(layer.layerHeight)
    local tw, th = Number(layer.tileWidth), Number(layer.tileHeight)
    if not (W and H and tw and th) or W < 1 or H < 1 or tw < 1 or th < 1 then return nil end
    local lo, hi = Number(layer.minScale), Number(layer.maxScale)
    if not lo or lo <= 0 then lo = 1 end
    if not hi or hi < lo then hi = lo end
    local list = Ask("GetMapArtLayerTextures", mapID, 1)
    if IsSecret(list) or type(list) ~= "table" then return nil end
    local cols, rows = ceil(W / tw), ceil(H / th)
    local files, any = {}, false
    for i = 1, cols * rows do
        local file = Number(list[i])
        if file and file > 0 then any = true else file = 0 end
        files[i] = file
    end
    if not any then return nil end
    local details = Details(mapID)
    return {id = mapID, W = W, H = H, tw = tw, th = th, lo = lo, hi = hi, cols = cols, rows = rows, files = files,
        art = Number((Ask("GetMapArtID", mapID))), name = details and Text(details.name),
        kind = details and Number(details.mapType), parent = ParentOf(mapID)}
end
V.Read = Read

local function Info(mapID)
    mapID = Number(mapID)
    if not mapID or mapID <= 0 then return nil end
    if S.infos[mapID] == nil then S.infos[mapID] = Read(mapID) or false end
    return S.infos[mapID] or nil
end

-- Where a map sits on the map above it (0 to 1 each way), or nil.
local function RectOn(childID, parentID)
    local x0, x1, y0, y1 = Ask("GetMapRectOnMap", childID, parentID)
    x0, x1, y0, y1 = Number(x0), Number(x1), Number(y0), Number(y1)
    if not (x0 and x1 and y0 and y1) then return nil end
    if x1 - x0 < .001 or y1 - y0 < .001 or x0 < -1 or y0 < -1 or x1 > 2 or y1 > 2 then return nil end
    return {x0 = x0, x1 = x1, y0 = y0, y1 = y1}
end

-- The map just inside this one at its point u, v that can grow out of it
-- (art and a rectangle on it), and that rectangle.
local function ChildAt(outer, u, v)
    if not outer or (outer.kind or L.ZONE) > L.OUTER or u < 0 or u > 1 or v < 0 or v > 1 then return nil end
    local found = Ask("GetMapInfoAtPosition", outer.id, u, v)
    if IsSecret(found) or type(found) ~= "table" then return nil end
    local id = Number(found.mapID)
    for _ = 1, 8 do
        if not id or id == outer.id then return nil end
        local up = ParentOf(id)
        if up == outer.id then
            local inner = Info(id)
            local rect = inner and RectOn(id, outer.id)
            if rect then return inner, rect end
            return nil
        end
        id = up
    end
    return nil
end

-- The explored areas the game hands over for a map ({x, y, w, h, files, top}
-- each; the ones shown only under the mouse left out), or nil when it won't
-- say clearly.
local function Explored(mapID)
    local api = C_MapExplorationInfo
    if not (api and type(api.GetExploredMapTextures) == "function") then return nil end
    local ok, list = pcall(api.GetExploredMapTextures, mapID)
    if not ok or IsSecret(list) then return nil end
    if list == nil then return {} end
    if type(list) ~= "table" then return nil end
    local out = {}
    for _, item in ipairs(list) do
        if IsSecret(item) or type(item) ~= "table" then return nil end
        local x, y = Number(item.offsetX), Number(item.offsetY)
        local w, h = Number(item.textureWidth), Number(item.textureHeight)
        local files, mouse, top = item.fileDataIDs, item.isShownByMouseOver, item.isDrawOnTopLayer
        if not (x and y and w and h) or IsSecret(files) or type(files) ~= "table" or IsSecret(mouse) or IsSecret(top) then
            return nil
        end
        if not mouse then out[#out + 1] = {x = x, y = y, w = w, h = h, files = files, top = top == true} end
    end
    return out
end

-- Your spot on a map (0 to 1 each way), or nil when the game won't say.
local function Spot(mapID)
    if not mapID then return nil end
    local pos = Ask("GetPlayerMapPosition", mapID, "player")
    if pos == nil or IsSecret(pos) or type(pos) ~= "table" then return nil end
    local x, y = Number(pos.x), Number(pos.y)
    if not x or not y or x < 0 or x > 1 or y < 0 or y > 1 or (x == 0 and y == 0) then return nil end
    return x, y
end

-- The camera ------------------------------------------------------------------

local function ViewSize()
    local view = S.view
    if not view then return nil end
    local w, h = Number(view:GetWidth()), Number(view:GetHeight())
    if not w or not h or w < 1 or h < 1 then return nil end
    return w, h
end

-- The scale at which the whole map fits the view (the zoom multiplies it).
local function Fit(info, w, h)
    return min(w / info.W, h / info.H)
end
V.Fit = Fit

-- The view's middle held so the art covers the view where it can, centred
-- where it's smaller than the view.
local function Clamp(info, s, cx, cy, w, h)
    local hx, hy = min(.5, w / 2 / (s * info.W)), min(.5, h / 2 / (s * info.H))
    return max(hx, min(1 - hx, cx)), max(hy, min(1 - hy, cy))
end
V.Clamp = Clamp

-- A map's top left in the view (y down) at scale s with cx, cy at the middle.
local function Corner(info, s, cx, cy, w, h)
    return w / 2 - cx * info.W * s, h / 2 - cy * info.H * s
end
V.Corner = Corner

-- The minimap's yards across right now: its zoom level, indoors or out.
local function Across()
    local list = L.OUTDOOR
    if type(IsIndoors) == "function" then
        local ok, inside = pcall(IsIndoors)
        if ok and not IsSecret(inside) and inside then list = L.INDOOR end
    end
    local level = 0
    local map = _G.Minimap
    if map and type(map.GetZoom) == "function" then
        local ok, zoom = pcall(map.GetZoom, map)
        zoom = ok and Number(zoom) or nil
        if zoom then level = max(0, min(#list - 1, floor(zoom + .5))) end
    end
    return list[level + 1]
end
V.Across = Across

-- The zoom at which a map shows as much as the minimap does.
local function Near(info, w, h)
    local worldW = Number((Ask("GetMapWorldSize", info.id)))
    if not worldW or worldW <= 0 then return max(info.lo, L.FALLBACK) end
    return max(info.lo, w * worldW / (Across() * info.W) / Fit(info, w, h))
end
V.Near = Near

-- How far in the wheel goes on a map: the art's most, or the minimap's own
-- scale on a zone.
local function Cap(info)
    return max(info.hi, info.near or 0)
end
V.Cap = Cap

local function Place(sheet, info, s, cx, cy, w, h)
    s = max(.001, s)
    local x, y = Corner(info, s, cx, cy, w, h)
    sheet:SetScale(s)
    sheet:ClearAllPoints()
    sheet:SetPoint("TOPLEFT", S.view, "TOPLEFT", x / s, -y / s)
end

-- The cursor in the view's units from its top left (y down), or nil.
local function Pointer()
    local view = S.view
    if not view or type(GetCursorPosition) ~= "function" then return nil end
    local x, y = GetCursorPosition()
    x, y = Number(x), Number(y)
    local scale = Number(view:GetEffectiveScale())
    local left, top = Number(view:GetLeft()), Number(view:GetTop())
    if not (x and y and scale and left and top) or scale <= 0 then return nil end
    return x / scale - left, top - y / scale
end

-- The shown map's point at the view's spot x, y.
local function ArtAt(x, y, w, h)
    local cam, shown = S.cam, S.shown
    local s = cam.z * Fit(shown, w, h)
    return cam.cx + (x - w / 2) / (s * shown.W), cam.cy + (y - h / 2) / (s * shown.H)
end

-- The camera kept to the map's edges with the held point under its spot;
-- where the edges stop it, the held point is read again, so a drag never sticks.
local function Settle(w, h)
    local cam, shown, hold = S.cam, S.shown, S.hold
    local s = cam.z * Fit(shown, w, h)
    if hold then
        cam.cx = hold.u - (hold.x - w / 2) / (s * shown.W)
        cam.cy = hold.v - (hold.y - h / 2) / (s * shown.H)
    end
    cam.cx, cam.cy = Clamp(shown, s, cam.cx, cam.cy, w, h)
    if hold then hold.u, hold.v = ArtAt(hold.x, hold.y, w, h) end
end

-- Sheets: one map's art each ---------------------------------------------------

local function Extent(pixels)
    local extent = 16
    while extent < pixels do extent = extent * 2 end
    return extent
end

-- A texture masked round while the minimap is round, plain while it's square.
local function Masked(mask, tex)
    local want = S.round
    if (S.masked[tex] or false) == want then return end
    if want then tex:AddMaskTexture(mask) else tex:RemoveMaskTexture(mask) end
    S.masked[tex] = want
end

local function NewSheet()
    local sheet = CreateFrame("Frame", nil, S.view)
    sheet:SetSize(1, 1)
    sheet:EnableMouse(false)
    sheet.tiles, sheet.pieces, sheet.used, sheet.stamp = {}, {}, 0, 0
    sheet.mask = sheet:CreateMaskTexture()
    sheet.mask:SetTexture(L.ROUND, L.CLAMP, L.CLAMP)
    sheet.mask:SetAllPoints(S.view)
    sheet:Hide()
    S.sheets[#S.sheets + 1] = sheet
    return sheet
end

-- The map's own tiles, row by row from its top left; the last column and row
-- cut to the art's size.
local function Tiles(sheet, info)
    local n = 0
    for row = 1, info.rows do
        for col = 1, info.cols do
            n = n + 1
            local tex = sheet.tiles[n]
            if not tex then
                tex = sheet:CreateTexture(nil, "BACKGROUND", nil, -7)
                sheet.tiles[n] = tex
            end
            Masked(sheet.mask, tex)
            local file = info.files[n]
            local dx, dy = (col - 1) * info.tw, (row - 1) * info.th
            local pw, ph = min(info.tw, info.W - dx), min(info.th, info.H - dy)
            if file > 0 then
                tex:SetTexture(file, nil, nil, "TRILINEAR")
                tex:SetSize(pw, ph)
                tex:SetTexCoord(0, pw / info.tw, 0, ph / info.th)
                tex:ClearAllPoints()
                tex:SetPoint("TOPLEFT", sheet, "TOPLEFT", dx, -dy)
                tex:Show()
            else
                tex:Hide()
            end
        end
    end
    for i = n + 1, #sheet.tiles do sheet.tiles[i]:Hide() end
end

local function Piece(sheet, sub)
    sheet.used = sheet.used + 1
    local tex = sheet.pieces[sheet.used]
    if not tex then
        tex = sheet:CreateTexture(nil, "ARTWORK", nil, sub)
        sheet.pieces[sheet.used] = tex
    else
        tex:SetDrawLayer("ARTWORK", sub)
    end
    Masked(sheet.mask, tex)
    return tex
end

-- One explored area's tiles, cut from their files as the game's own map cuts
-- them: a part tile's file is the next power of two from 16.
local function Area(sheet, info, a)
    local tw, th = info.tw, info.th
    local cols, rows = ceil(a.w / tw), ceil(a.h / th)
    local sub = a.top and 2 or 1
    for row = 1, rows do
        for col = 1, cols do
            local file = Number(a.files[(row - 1) * cols + col])
            if file and file > 0 then
                local dx, dy = (col - 1) * tw, (row - 1) * th
                local pw, ph = min(tw, a.w - dx), min(th, a.h - dy)
                local tex = Piece(sheet, sub)
                tex:SetTexture(file, nil, nil, "TRILINEAR")
                tex:SetSize(pw, ph)
                tex:SetTexCoord(0, pw / (pw < tw and Extent(pw) or tw), 0, ph / (ph < th and Extent(ph) or th))
                tex:ClearAllPoints()
                tex:SetPoint("TOPLEFT", sheet, "TOPLEFT", a.x + dx, -(a.y + dy))
                tex:Show()
            end
        end
    end
end

local function Paint(sheet, info)
    for i = 1, sheet.used do sheet.pieces[i]:Hide() end
    sheet.used = 0
    sheet.painted = true
    for _, a in ipairs(Explored(info.id) or {}) do Area(sheet, info, a) end
end

-- A map's sheet: the one built for it if kept, else a new one (up to KEEP),
-- else the one used longest ago (never keep) built again for it.
local function SheetFor(info, keep)
    S.stamp = S.stamp + 1
    local pick
    for _, sheet in ipairs(S.sheets) do
        if sheet.id == info.id and sheet.art == info.art then
            pick = sheet
            break
        end
    end
    if not pick then
        if #S.sheets < L.KEEP then
            pick = NewSheet()
        else
            for _, sheet in ipairs(S.sheets) do
                if sheet ~= keep and (not pick or sheet.stamp < pick.stamp) then pick = sheet end
            end
        end
        pick.id, pick.art = info.id, info.art
        pick:SetSize(info.W, info.H)
        Tiles(pick, info)
        pick.painted = false
    end
    if not pick.painted then Paint(pick, info) end
    pick.stamp = S.stamp
    return pick
end

-- Drawing -----------------------------------------------------------------------

local function Label(info)
    if S.label then S.label:SetText(info and info ~= S.home and info.name or "") end
end

local function ReadPlayer()
    S.player = nil
    local shown = S.shown
    if not shown then return end
    local x, y = Spot(shown.id)
    if not x then return end
    local facing
    if type(GetPlayerFacing) == "function" then
        local ok, value = pcall(GetPlayerFacing)
        facing = ok and Number(value) or nil
    end
    S.spot.x, S.spot.y, S.spot.facing = x, y, facing
    S.player = S.spot
end

-- Your arrow at your spot, turned to your facing (a dot when the game won't
-- say which way); hidden off the panel.
local function ShowArrow()
    local arrow, player, shown, cam = S.arrow, S.player, S.shown, S.cam
    local w, h = ViewSize()
    if not arrow then return end
    if not player or S.switch or not shown or not w then
        arrow:Hide()
        return
    end
    local s = cam.z * Fit(shown, w, h)
    local x0, y0 = Corner(shown, s, cam.cx, cam.cy, w, h)
    local x, y = x0 + player.x * shown.W * s, y0 + player.y * shown.H * s
    local dx, dy = x - w / 2, y - h / 2
    if x < 0 or y < 0 or x > w or y > h or (S.round and (dx * dx) / (w * w / 4) + (dy * dy) / (h * h / 4) > 1) then
        arrow:Hide()
        return
    end
    arrow:ClearAllPoints()
    arrow:SetPoint("CENTER", S.view, "TOPLEFT", x, -y)
    local facing = player.facing
    if facing then arrow.glyph:SetRotation(facing) end
    arrow.glyph:SetShown(facing ~= nil)
    arrow.dot:SetShown(facing == nil)
    arrow:Show()
end

local function Draw()
    if not S.shown or not S.current or S.switch then return end
    local w, h = ViewSize()
    if not w then return end
    Place(S.current, S.shown, S.cam.z * Fit(S.shown, w, h), S.cam.cx, S.cam.cy, w, h)
    ShowArrow()
end

-- A map on show: its sheet alone, at zoom z with cx, cy at the middle.
local function Present(info, sheet, z, cx, cy)
    S.shown = info
    S.current = sheet or SheetFor(info)
    local level = Number(S.view:GetFrameLevel()) or 1
    for _, other in ipairs(S.sheets) do
        if other ~= S.current then other:Hide() end
        other:SetAlpha(1)
    end
    if not S.current.painted then Paint(S.current, info) end
    S.current:SetFrameLevel(level + 1)
    S.current:Show()
    local cam = S.cam
    cam.z, cam.goal, cam.cx, cam.cy = z, z, cx, cy
    S.hold, S.drag = nil, nil
    local w, h = ViewSize()
    if w then
        if (info.kind or L.ZONE) >= L.ZONE and not info.near then info.near = Near(info, w, h) end
        Settle(w, h)
    end
    Label(info)
    ReadPlayer()
    Draw()
end

-- Zones shrinking and growing -----------------------------------------------------
-- Both maps follow one camera on the map above, the map inside drawn over its
-- rectangle: going out, the map above fades in round it; going in, the map
-- inside fades in.

local function Begin(outer, inner, rect, out)
    local w, h = ViewSize()
    if not w then return false end
    local cam = S.cam
    local fo, fi = Fit(outer, w, h), Fit(inner, w, h)
    local dx, dy = rect.x1 - rect.x0, rect.y1 - rect.y0
    local q = dx * outer.W / inner.W -- the map inside's scale over the map above's
    local from, to, goal
    if out then
        from = {s = cam.z * fi / q, cx = rect.x0 + cam.cx * dx, cy = rect.y0 + cam.cy * dy}
        local s = outer.lo * fo
        local cx, cy = Clamp(outer, s, rect.x0 + dx / 2, rect.y0 + dy / 2, w, h)
        to, goal = {s = s, cx = cx, cy = cy}, {z = outer.lo, cx = cx, cy = cy}
    else
        from = {s = cam.z * fo, cx = cam.cx, cy = cam.cy}
        local cx, cy = Clamp(inner, inner.lo * fi, .5, .5, w, h)
        to = {s = inner.lo * fi / q, cx = rect.x0 + cx * dx, cy = rect.y0 + cy * dy}
        goal = {z = inner.lo, cx = cx, cy = cy}
    end
    local outerSheet, innerSheet
    if out then
        innerSheet = S.current
        outerSheet = SheetFor(outer, innerSheet)
    else
        outerSheet = S.current
        innerSheet = SheetFor(inner, outerSheet)
    end
    local level = Number(S.view:GetFrameLevel()) or 1
    outerSheet:SetFrameLevel(level + 1)
    innerSheet:SetFrameLevel(level + 2)
    outerSheet:SetAlpha(out and 0 or 1)
    innerSheet:SetAlpha(out and 1 or 0)
    outerSheet:Show()
    innerSheet:Show()
    S.switch = {outer = outer, inner = inner, rect = rect, q = q, from = from, to = to, goal = goal, t = 0, out = out,
        outerSheet = outerSheet, innerSheet = innerSheet}
    S.hold, S.drag = nil, nil
    Label(out and outer or inner)
    if S.arrow then S.arrow:Hide() end
    return true
end

local function Finish()
    local sw = S.switch
    S.switch = nil
    S.switched = Now()
    Present(sw.out and sw.outer or sw.inner, sw.out and sw.outerSheet or sw.innerSheet, sw.goal.z, sw.goal.cx, sw.goal.cy)
end

local function SwitchStep(elapsed)
    local sw = S.switch
    local w, h = ViewSize()
    sw.t = min(1, sw.t + elapsed / L.SWITCH)
    if not w or sw.t >= 1 then
        Finish()
        return
    end
    local e = sw.t * sw.t * (3 - 2 * sw.t)
    local s = exp(log(sw.from.s) + (log(sw.to.s) - log(sw.from.s)) * e)
    local cx = sw.from.cx + (sw.to.cx - sw.from.cx) * e
    local cy = sw.from.cy + (sw.to.cy - sw.from.cy) * e
    local r = sw.rect
    Place(sw.outerSheet, sw.outer, s, cx, cy, w, h)
    Place(sw.innerSheet, sw.inner, s * sw.q, (cx - r.x0) / (r.x1 - r.x0), (cy - r.y0) / (r.y1 - r.y0), w, h)
    local outerAlpha = sw.out and e or 1 - e
    sw.outerSheet:SetAlpha(outerAlpha)
    sw.innerSheet:SetAlpha(1 - outerAlpha)
end

local function GoIn(x, y)
    local w, h = ViewSize()
    if not w or not S.shown then return false end
    local inner, rect = ChildAt(S.shown, ArtAt(x, y, w, h))
    if not inner then return false end
    return Begin(S.shown, inner, rect, false)
end

local function GoOut()
    local shown = S.shown
    local outer = shown and shown.parent and Info(shown.parent)
    local rect = outer and RectOn(shown.id, outer.id)
    if not rect then return false end
    return Begin(outer, shown, rect, true)
end

-- Home: the map you're on, or the first one above it with art.
local function Home()
    local id = Number((Ask("GetBestMapForUnit", "player")))
    for _ = 1, 8 do
        if not id then break end
        local info = Info(id)
        if info then return info end
        id = ParentOf(id)
    end
    return nil
end

-- What the module calls ------------------------------------------------------------

local function ButtonDown()
    return type(IsMouseButtonDown) ~= "function" or IsMouseButtonDown("LeftButton") == true
end

local function HoldAt(x, y, w, h)
    local u, v = ArtAt(x, y, w, h)
    S.hold = {u = u, v = v, x = x, y = y}
end

-- Made once, inside the module's panel.
function V.Build(panel)
    if S.view then return end
    local view = CreateFrame("Frame", nil, panel)
    view:SetAllPoints(panel)
    view:EnableMouse(false)
    if view.SetClipsChildren then view:SetClipsChildren(true) end
    S.view = view
    S.viewMask = view:CreateMaskTexture()
    S.viewMask:SetTexture(L.ROUND, L.CLAMP, L.CLAMP)
    S.viewMask:SetAllPoints(view)
    S.back = view:CreateTexture(nil, "BACKGROUND", nil, -8)
    S.back:SetAllPoints(view)
    S.back:SetColorTexture(.05, .05, .06, 1)
    local arrow = CreateFrame("Frame", nil, view)
    arrow:SetSize(20, 20)
    arrow:EnableMouse(false)
    arrow:SetFrameLevel((Number(view:GetFrameLevel()) or 1) + 6)
    arrow.glyph = arrow:CreateTexture(nil, "OVERLAY", nil, 1)
    arrow.glyph:SetPoint("CENTER")
    local atlas = C_Texture and type(C_Texture.GetAtlasInfo) == "function" and select(2, pcall(C_Texture.GetAtlasInfo, L.ARROW_ATLAS))
    if type(atlas) == "table" and not IsSecret(atlas) then
        arrow.glyph:SetAtlas(L.ARROW_ATLAS)
        arrow.glyph:SetSize(20, 20)
    else
        arrow.glyph:SetTexture(L.ARROW_FILE)
        arrow.glyph:SetSize(18, 18)
    end
    arrow.dot = arrow:CreateTexture(nil, "OVERLAY", nil, 2)
    arrow.dot:SetTexture(L.ROUND)
    arrow.dot:SetSize(8, 8)
    arrow.dot:SetPoint("CENTER")
    arrow.dot:SetVertexColor(1, .82, 0, 1)
    arrow.dot:Hide()
    arrow:Hide()
    S.arrow = arrow
    -- The map's name while it isn't your zone (the continent), over the art.
    local top = CreateFrame("Frame", nil, view)
    top:SetAllPoints(view)
    top:EnableMouse(false)
    top:SetFrameLevel((Number(view:GetFrameLevel()) or 1) + 7)
    local label = top:CreateFontString(nil, "OVERLAY")
    if label:SetFont(L.FONT, 10, "OUTLINE") == false then label:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE") end
    label:SetPoint("TOP", view, "TOP", 0, -14)
    label:SetTextColor(1, .82, 0)
    label:SetText("")
    S.label = label
end

-- Round or square, as the minimap is now: every texture masked to match.
function V.SetRound(round)
    round = round and true or false
    if S.round == round then return end
    S.round = round
    if S.back then Masked(S.viewMask, S.back) end
    for _, sheet in ipairs(S.sheets) do
        for _, tex in ipairs(sheet.tiles) do Masked(sheet.mask, tex) end
        for _, tex in ipairs(sheet.pieces) do Masked(sheet.mask, tex) end
    end
end

-- Opens on your zone, centred on you at the minimap's scale. False when
-- there's no map for here.
function V.Open()
    S.infos = {}
    for _, sheet in ipairs(S.sheets) do sheet.painted = false end
    if S.back then Masked(S.viewMask, S.back) end
    local home = Home()
    S.home = home
    if not home then
        S.shown, S.current, S.player = nil, nil, nil
        return false
    end
    local w, h = ViewSize()
    local x, y = Spot(home.id)
    if w then home.near = Near(home, w, h) end
    Present(home, nil, (x and home.near) or home.lo, x or .5, y or .5)
    return true
end

function V.Close()
    if S.switch then
        S.switch.outerSheet:SetAlpha(1)
        S.switch.innerSheet:SetAlpha(1)
        S.switch = nil
    end
    S.hold, S.drag, S.player, S.switched = nil, nil, nil, nil
    if S.arrow then S.arrow:Hide() end
end

-- A left press: a drag starts at the pointer.
function V.Press()
    if S.switch or not S.shown then return false end
    local w, h = ViewSize()
    local x, y = Pointer()
    if not w or not x then return false end
    S.drag = {x = x, y = y, moved = false}
    HoldAt(x, y, w, h)
    return true
end

function V.Release()
    S.drag = nil
end

-- The wheel: one notch toward the pointer; a notch past the least (or, on a
-- continent, the most), once the zoom got there and a moment after the last
-- map change, goes out to the map above (or in to the zone under the pointer).
function V.Wheel(delta)
    delta = Number(delta)
    local shown, cam = S.shown, S.cam
    if not delta or delta == 0 or S.switch or not shown then return end
    local w, h = ViewSize()
    if not w then return end
    local x, y = Pointer()
    if not x then x, y = w / 2, h / 2 end
    local cap = Cap(shown)
    local ready = not S.switched or Now() - S.switched >= L.PAUSE
    if ready and delta > 0 and cam.goal >= cap and cam.z >= cap * .99 and GoIn(x, y) then return end
    if ready and delta < 0 and cam.goal <= shown.lo and cam.z <= shown.lo * 1.01 and GoOut() then return end
    cam.goal = max(shown.lo, min(cap, cam.goal * L.NOTCH ^ (delta > 0 and 1 or -1)))
    if not S.drag then HoldAt(x, y, w, h) end
end

-- Each frame while the panel shows: a zone switch, a drag following the
-- pointer (the button found up ends it), the zoom easing toward its goal.
function V.Step(elapsed)
    elapsed = Number(elapsed) or 0
    if S.switch then
        SwitchStep(elapsed)
        return
    end
    local w, h = ViewSize()
    local cam = S.cam
    if not S.shown or not w then return end
    if S.drag then
        local x, y = Pointer()
        if not ButtonDown() then
            S.drag = nil
        elseif x then
            if abs(x - S.drag.x) > L.STILL or abs(y - S.drag.y) > L.STILL then S.drag.moved = true end
            S.hold.x, S.hold.y = x, y
        end
    end
    local easing = cam.z ~= cam.goal
    if easing then
        local lz, lg = log(cam.z), log(cam.goal)
        lz = lz + (lg - lz) * (1 - exp(-L.EASE * elapsed))
        cam.z = abs(lg - lz) < .002 and cam.goal or exp(lz)
    end
    if not (S.hold or easing) then return end
    Settle(w, h)
    Draw()
    if not S.drag and cam.z == cam.goal then S.hold = nil end
end

-- Ten times a second: your arrow.
function V.Tick()
    if S.switch then return end
    ReadPlayer()
    ShowArrow()
end

-- New explored areas: drawn again.
function V.Explore()
    for _, sheet in ipairs(S.sheets) do sheet.painted = false end
    if S.shown and S.current and not S.switch then Paint(S.current, S.shown) end
end

function V.Dragging() return S.drag ~= nil end
function V.Shown() return S.shown end
function V.Camera() return S.cam end
function V.Switching() return S.switch ~= nil end
function V.HomeSpot() return Spot(S.home and S.home.id) end
function V.Arrow() return S.arrow end
