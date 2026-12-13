-- =========================================================
-- GERMAN SIDE: PLANES (step 11 of plans/steps.md)
-- Your air support flies German planes, the enemy's American ones:
--   your fighter (strafing, scout) <-> the German fighter
--   your P-47 ground attack       <-> the Stuka
--   your P-38 rocket strike       <-> the Me 262
--   your C-47 (supplies, paras)   <-> the Ju 52
-- A plane is a top-down picture (with its shadow painted in) that the battle draw
-- moves across the map (drawFiles.lua ~1207, _G[plane.sprite]); yours fly to the
-- right, the enemy's to the left, and each picture faces its own side's way. So a
-- German picture is turned half round to fly your way: the plane is turned about
-- its own middle, and its shadow (pure black at 30% in the game's pictures) is cast
-- again from the turned plane, at the same offset and size as before, so the light
-- still falls from the same side. It is put where the other side's plane sat in
-- its picture, so bombs and drops still line up. Built once per picture, swapped in
-- only for the battle draw (script_costume.lua calls in here). The enemy's V1s fly
-- as the JB-2 Loon, the US copy (G.loonPicture, below). The sounds:
-- script_voices.lua; the button texts: script_vehicles.lua.
-- tools/planePreview draws every pair.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

-- picture global -> the picture global it wears (turned to fly the other way)
G.PLANE_LOOK = {
    alliedPlaneSprite = "axisPlaneSprite", alliedP47Sprite = "stukaSprite",
    alliedP38Sprite = "me262Sprite", alliedCargoSprite = "junkerSprite",
    axisPlaneSprite = "alliedPlaneSprite", stukaSprite = "alliedP47Sprite",
    me262Sprite = "alliedP38Sprite", junkerSprite = "alliedCargoSprite",
}

local function isPicture(v)
    return type(v) == "userdata" and type(v.typeOf) == "function" and v:typeOf("Drawable")
end

local function pixels(picture)
    local w, h = picture:getDimensions()
    local lg = love.graphics
    local canvas = lg.newCanvas(w, h)
    lg.push("all")
    lg.origin()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 0)
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("alpha", "premultiplied") -- copy as is
    lg.draw(picture, 0, 0)
    lg.pop()
    return canvas:newImageData()
end

-- the painted shadow: pure black, see-through (27% to 42% depending on the picture,
-- less on its soft edge; measured on the game's plane pictures)
local function isShadow(r, g, b, a)
    return a < 0.6 and r < 0.02 and g < 0.02 and b < 0.02
end

-- the plane alone, its shadow alone, and where each sits (alpha-weighted middles,
-- and the plane's and shadow's heights, measured across the wings)
local function split(data)
    local w, h = data:getDimensions()
    local plane = love.image.newImageData(w, h)
    local px, py, pn, sx, sy, sn = 0, 0, 0, 0, 0, 0
    local planeRows, shadowRows, shadowAlphas = {}, {}, {}
    data:mapPixel(function(x, y, r, g, b, a)
        if a > 0.02 then
            if isShadow(r, g, b, a) then
                sx, sy, sn = sx + x, sy + y, sn + 1
                shadowRows[y] = (shadowRows[y] or 0) + 1
                local key = math.floor(a * 100 + 0.5)
                shadowAlphas[key] = (shadowAlphas[key] or 0) + 1
            else
                plane:setPixel(x, y, r, g, b, a)
                if a > 0.5 then
                    px, py, pn = px + x, py + y, pn + 1
                    planeRows[y] = (planeRows[y] or 0) + 1
                end
            end
        end
        return r, g, b, a
    end)
    local function span(rows)
        local lo, hi
        for y, n in pairs(rows) do
            if n >= 3 then
                if not lo or y < lo then lo = y end
                if not hi or y > hi then hi = y end
            end
        end
        return lo and (hi - lo + 1) or nil
    end
    local info = { w = w, h = h, plane = plane }
    if pn > 0 then info.cx, info.cy = px / pn, py / pn end
    if sn > 0 then info.sx, info.sy = sx / sn, sy / sn end
    local ph, sh = span(planeRows), span(shadowRows)
    info.shadowScale = (ph and sh) and math.max(1, math.min(1.25, sh / ph)) or 1.1
    -- the shadow's own darkness: its most common alpha
    local best, count = 30, 0
    for key, n in pairs(shadowAlphas) do
        if n > count then best, count = key, n end
    end
    info.shadowAlpha = best / 100
    return info
end

-- the plane as a black see-through silhouette, for its new shadow
local function silhouette(planeData, alpha)
    local w, h = planeData:getDimensions()
    local out = love.image.newImageData(w, h)
    out:mapPixel(function(x, y)
        local _, _, _, a = planeData:getPixel(x, y)
        return 0, 0, 0, alpha * math.min(1, a * 2)
    end)
    return out
end

-- source's plane turned half round, placed where target's plane sits in target's
-- picture. The planes differ in size (the C-47 is wider than the Ju 52's picture),
-- so the picture gets a margin of PAD all round; returns it and PAD (the draw's
-- origin moves by PAD, see G.dressPlanes).
local PAD = 220
function G.turnedPlane(source, target)
    local s, t = split(pixels(source)), split(pixels(target))
    if not (s.cx and t.cx) then return nil end
    local lg = love.graphics
    local planeImg = lg.newImage(s.plane)
    local shadowImg = lg.newImage(silhouette(s.plane, s.shadowAlpha))
    local dx, dy = 129, 238 -- the shadow's usual offset, if the source had none to measure
    if s.sx then dx, dy = s.sx - s.cx, s.sy - s.cy end
    local canvas = lg.newCanvas(t.w + 2 * PAD, t.h + 2 * PAD)
    lg.push("all")
    lg.origin()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 0)
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("alpha")
    -- the shadow first, the same way below and to the right of the plane as before
    lg.draw(shadowImg, PAD + t.cx + dx, PAD + t.cy + dy, math.pi, s.shadowScale, s.shadowScale, s.cx, s.cy)
    lg.draw(planeImg, PAD + t.cx, PAD + t.cy, math.pi, 1, 1, s.cx, s.cy)
    lg.pop()
    return canvas, PAD
end

-- ---------------------------------------------------------------- the JB-2 Loon
-- Every V1 in Classic is the enemy's (the V1 blitz and the revenge one), so here they
-- are the American copy, the JB-2 Loon (built 1944-45 from V-1 wreckage), painted like
-- the owner's museum photo of a Loon: all yellow, a dark blue nose with white stars, a
-- yellow tip, the star-and-bar on both wings. The game's V1 picture (sprites/v1.png,
-- nose left, flying left, no shadow) recoloured, with our insignia drawn on it.
local function supersampled(w, h, draw) -- draw(lg) at 4x, brought down to w x h, smooth
    local lg = love.graphics
    local big, half, out = lg.newCanvas(w * 4, h * 4), lg.newCanvas(w * 2, h * 2), lg.newCanvas(w, h)
    big:setFilter("linear", "linear")
    half:setFilter("linear", "linear")
    lg.push("all")
    lg.origin()
    lg.setCanvas(big)
    lg.clear(0, 0, 0, 0)
    lg.scale(4, 4)
    draw(lg)
    lg.origin()
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("alpha", "premultiplied")
    lg.setCanvas(half)
    lg.clear(0, 0, 0, 0)
    lg.draw(big, 0, 0, 0, 0.5, 0.5)
    lg.setCanvas(out)
    lg.clear(0, 0, 0, 0)
    lg.draw(half, 0, 0, 0, 0.5, 0.5)
    lg.pop()
    return out
end

local function mix(a, b, t)
    return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
end

G.LOON = {
    yellow = { { 0.70, 0.52, 0.04 }, { 1.00, 0.92, 0.38 } }, -- shade range, dark to light
    navy = { { 0.04, 0.06, 0.20 }, { 0.16, 0.22, 0.50 } },
    nose = 0.155, tip = 0.03, -- the blue nose and the yellow tip, as parts of the picture's width
    blue = { 0.10, 0.16, 0.45 }, red = { 0.75, 0.10, 0.10 }, white = { 1, 1, 1 },
}

-- a five-pointed star at x, y, radius r, one point toward angle a
local function star(lg, x, y, r, a)
    local points = {}
    for i = 0, 9 do
        local rr = (i % 2 == 0) and r or r * 0.382
        local t = a + i * math.pi / 5
        points[#points + 1] = x + math.cos(t) * rr
        points[#points + 1] = y + math.sin(t) * rr
    end
    for _, tri in ipairs(love.math.triangulate(points)) do lg.polygon("fill", tri) end
end

-- the US star-and-bar seen from above on a wing whose span runs up and down: bars
-- along the span, the star's point forward (left)
local function insignia(lg, x, y, r)
    local L = G.LOON
    local o = r * 0.14
    lg.setColor(L.blue) -- the blue outline round bars and disc
    lg.rectangle("fill", x - r * 0.5 - o, y - r * 2 - o, r + 2 * o, r * 4 + 2 * o)
    lg.circle("fill", x, y, r + o, 48)
    lg.setColor(L.white)
    lg.rectangle("fill", x - r * 0.5, y - r * 2, r, r * 4)
    lg.setColor(L.red)
    lg.rectangle("fill", x - r * 0.17, y - r * 2, r * 0.34, r * 4)
    lg.setColor(L.blue)
    lg.circle("fill", x, y, r, 48)
    lg.setColor(L.white)
    star(lg, x, y, r * 0.95, math.pi)
end

function G.loonPicture(v1)
    if not isPicture(v1) then return nil end
    local data = pixels(v1)
    local w, h = data:getDimensions()
    local L = G.LOON
    local function opaque(x, y) local _, _, _, a = data:getPixel(x, y); return a > 0.5 end
    local function outline(r, g, b) return math.max(r, g, b) < 0.3 end
    -- the paint's light range, to spread the yellow over
    local lo, hi = 1, 0
    data:mapPixel(function(_, _, r, g, b, a)
        if a > 0.5 and not outline(r, g, b) then
            local l = (r + g + b) / 3
            if l < lo then lo = l end
            if l > hi then hi = l end
        end
        return r, g, b, a
    end)
    local span = math.max(hi - lo, 0.01)
    local noseX, tipX = math.floor(w * L.nose + 0.5), math.floor(w * L.tip + 0.5)
    data:mapPixel(function(x, _, r, g, b, a)
        if a == 0 or outline(r, g, b) then return r, g, b, a end
        local t = math.max(0, math.min(1, ((r + g + b) / 3 - lo) / span))
        local paint = (x < noseX and x >= tipX) and L.navy or L.yellow
        local nr, ng, nb = mix(paint[1], paint[2], t)
        return nr, ng, nb, a
    end)
    -- where things are: the wings are the columns the picture's full height tall
    local wx0, wx1, wingTop, wingBottom = nil, nil, h, -1
    for x = 0, w - 1 do
        local top, bottom = nil, nil
        for y = 0, h - 1 do
            if opaque(x, y) then top = top or y; bottom = y end
        end
        if top and bottom - top > h * 0.8 then
            wx0, wx1 = wx0 or x, x
            wingTop, wingBottom = math.min(wingTop, top), math.max(wingBottom, bottom)
        end
    end
    local function column(x) -- the body's top and bottom rows in column x
        local top, bottom
        for y = 0, h - 1 do
            if opaque(x, y) then top = top or y; bottom = y end
        end
        return top, bottom
    end
    local base = love.graphics.newImage(data)
    local bodyTop, bodyBottom = column(math.max(0, (wx0 or noseX) - 3))
    local layer = supersampled(w, h, function(lg)
        lg.setBlendMode("alpha")
        -- stars on the nose
        lg.setColor(L.white)
        for _, p in ipairs({ { 0.40, -0.25 }, { 0.62, 0.18 }, { 0.80, -0.05 }, { 0.50, 0.30 }, { 0.72, -0.32 } }) do
            local sx = math.floor(tipX + (noseX - tipX) * p[1])
            local top, bottom = column(sx)
            if top then -- inside the nose's own height there
                star(lg, sx + 0.5, (top + bottom) / 2 + (bottom - top) * p[2] * 0.7, 1.6, math.pi)
            end
        end
        if wx0 and bodyTop and bodyBottom then
            local cx, r = (wx0 + wx1) / 2, (wx1 - wx0) * 0.3
            insignia(lg, cx, (wingTop + bodyTop) / 2, r)
            insignia(lg, cx, (bodyBottom + wingBottom) / 2, r)
        end
    end)
    local lg = love.graphics
    local canvas = lg.newCanvas(w, h)
    lg.push("all")
    lg.origin()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 0)
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("alpha")
    lg.draw(base, 0, 0)
    lg.setBlendMode("alpha", "premultiplied")
    lg.draw(layer, 0, 0)
    lg.pop()
    return canvas
end

-- picture globals that are repainted rather than turned (same size: no margin)
G.REPAINT = { v1 = function(picture) return G.loonPicture(picture) end }

local built = {}   -- picture global -> its turned stand-in (false: couldn't be built)
local margin = {}  -- picture global -> the stand-in's margin
local swapped = {} -- picture global -> the game's own picture, during the draw
local moved = {}   -- plane -> { xoffset, yoffset } to put back after the draw

local function standIn(name)
    if built[name] == nil and G.REPAINT[name] then
        built[name], margin[name] = false, 0
        local ok, picture = pcall(G.REPAINT[name], swapped[name] or rawget(_G, name))
        if ok and picture then built[name] = picture
        elseif not ok then print("[germanSide] couldn't repaint " .. name .. ": " .. tostring(picture)) end
    elseif built[name] == nil then
        -- the game's own pictures, even if the other one is already swapped this draw
        local other = G.PLANE_LOOK[name]
        local source = swapped[other] or rawget(_G, other)
        local target = swapped[name] or rawget(_G, name)
        built[name] = false
        if isPicture(source) and isPicture(target) then
            local ok, picture, pad = pcall(G.turnedPlane, source, target)
            if ok and picture then built[name], margin[name] = picture, pad or 0
            elseif not ok then print("[germanSide] couldn't turn " .. G.PLANE_LOOK[name] .. ": " .. tostring(picture)) end
        end
    end
    return built[name] or nil
end

-- for the battle draw: each plane on screen wears its stand-in (built the first time
-- that kind of plane flies)
function G.dressPlanes()
    local planes = type(player) == "table" and player.planes
    if type(planes) ~= "table" or #planes == 0 then return end
    for _, plane in ipairs(planes) do
        local name = type(plane) == "table" and plane.sprite
        if type(name) == "string" and (G.PLANE_LOOK[name] or G.REPAINT[name]) then
            local picture = swapped[name] ~= nil and rawget(_G, name) or standIn(name)
            if picture then
                if swapped[name] == nil then
                    swapped[name] = rawget(_G, name)
                    _G[name] = picture
                end
                -- the stand-in's margin: the draw's origin moves with it
                moved[plane] = { plane.xoffset, plane.yoffset }
                plane.xoffset = (tonumber(plane.xoffset) or 0) + margin[name]
                plane.yoffset = (tonumber(plane.yoffset) or 0) + margin[name]
            end
        end
    end
end

function G.undressPlanes()
    for plane, offsets in pairs(moved) do
        plane.xoffset, plane.yoffset = offsets[1], offsets[2]
        moved[plane] = nil
    end
    for name, picture in pairs(swapped) do
        _G[name] = picture
        swapped[name] = nil
    end
end

return G
