-- =========================================================
-- GERMAN SIDE: BUTTON ICONS, DRAWN IN CODE
-- Our own icons for the game's round buttons: the game's background (whiteCircle,
-- a pale grey-green disc with a black rim) with our vehicle on top, in side view.
-- The vehicle is drawn as shapes, like an SVG, at 4x and halved twice for smooth
-- edges, so no picture file ships with the mod. tools/iconPreview renders them to PNG.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

local SIZE, SCALE = 46, 4

local function hex(s, a)
    return tonumber(s:sub(1, 2), 16) / 255, tonumber(s:sub(3, 4), 16) / 255, tonumber(s:sub(5, 6), 16) / 255, a or 1
end

-- The game's icons outline every part in pure black, about 1.5-2 px at 46 px (owner,
-- 2026-11-27: ours read lighter). Lines are drawn at 4x and halved twice, which
-- softens them, so they are drawn a little heavier than they end up.
local INK = "000000"
local LINE, WHEEL_LINE = 1.7, 1.2

local function shape(mode, points, fill, line)
    local lg = love.graphics
    lg.setColor(hex(fill))
    lg.polygon("fill", points)
    lg.setColor(hex(line or INK))
    lg.setLineWidth(LINE)
    lg.setLineJoin("miter")
    lg.polygon("line", points)
end

local function disc(x, y, r, fill, line)
    local lg = love.graphics
    lg.setColor(hex(fill))
    lg.circle("fill", x, y, r, 24)
    lg.setColor(hex(line or INK))
    lg.setLineWidth(WHEEL_LINE)
    lg.circle("line", x, y, r, 24)
end

-- the round button behind every icon
local function badge()
    local lg = love.graphics
    lg.setColor(hex("aeac92"))
    lg.circle("fill", 23, 23, 21.5, 64)
    for i = 1, 4 do -- light from the top left, fading out (no visible edge)
        lg.setColor(hex("d6d5c2", 0.14))
        lg.circle("fill", 19, 17, 15 - i * 2.6, 48)
    end
    for i = 1, 3 do -- a little shade low down
        lg.setColor(hex("6f7055", 0.12))
        lg.ellipse("fill", 24, 35, 15 - i * 3, 6 - i, 48)
    end
    -- the rim: the game's is a solid black ring about 2 px wide at 46 px
    lg.setColor(0, 0, 0, 1)
    lg.setLineWidth(2.5)
    lg.circle("line", 23, 23, 21.2, 64)
end

-- a Balkenkreuz centred on (x, y): black cross, white edges
local function cross(x, y)
    local lg = love.graphics
    lg.setColor(1, 1, 1, 1)
    lg.rectangle("fill", x - 2.7, y - 1.3, 5.4, 2.6)
    lg.rectangle("fill", x - 1.3, y - 2.7, 2.6, 5.4)
    lg.setColor(hex(INK))
    lg.rectangle("fill", x - 2.1, y - 0.6, 4.2, 1.2)
    lg.rectangle("fill", x - 0.6, y - 2.1, 1.2, 4.2)
end

-- every tank is drawn on a 46 grid, then grown about the middle to fill the disc like the
-- game's (its M10 and Sherman icons even reach the rim: owner asked for Panther and StuG
-- at that size, 2026-11-27)
local function frame(scale, dx)
    local lg = love.graphics
    scale = scale or 1.08
    lg.translate(23 + (dx or 0), 23) -- dx: shift a long-gunned tank left so the muzzle stays inside the rim
    lg.scale(scale, scale)
    lg.translate(-23.5, -23)
end

-- a long gun from x0 to x1 along y, with a muzzle brake at the end
local function gun(x0, x1, y, c)
    shape("fill", { x0, y - 0.6, x1, y - 0.6, x1, y + 0.6, x0, y + 0.6 }, c.base)
    shape("fill", { x1 - 0.2, y - 1.1, x1 + 1.8, y - 1.1, x1 + 1.8, y + 1.1, x1 - 0.2, y + 1.1 }, c.shade)
end

-- tracks as a long low band, with small road wheels in a row (Panzer IV, StuG: not interleaved)
local function runningGear(x0, x1, top, wheels, r, c)
    local lg = love.graphics
    lg.setColor(hex(c.tracks))
    lg.rectangle("fill", x0, top, x1 - x0, 5.8, 2.9, 2.9)
    lg.setColor(hex(INK))
    lg.setLineWidth(LINE)
    lg.rectangle("line", x0, top, x1 - x0, 5.8, 2.9, 2.9)
    disc(x1 - 1.9, top + 2.2, 1.6, c.shade) -- drive sprocket in front
    disc(x0 + 1.9, top + 2.4, 1.5, c.shade) -- idler at the back
    local step = (x1 - x0 - 7.6) / (wheels - 1)
    for i = 0, wheels - 1 do disc(x0 + 3.8 + i * step, top + 3.4, r, c.wheel) end
end

-- Panzer IV, side view, facing right, in panzer grey like the game's own sprite: a boxy
-- hull on small road wheels, the turret a little forward of the middle, and the game's
-- short stubby 75 (its panzer4Turret.png has the early short gun, no muzzle brake)
local GREY = { base = "7a827d", shade = "59605c", light = "a9b1ac", tracks = "2c2d2a", wheel = "a3aba6" }
local function panzer4()
    local c = GREY
    local lg = love.graphics
    frame(1.2, 3) -- the short gun leaves room: bigger, and moved right to sit in the middle
    runningGear(6, 33, 25.4, 6, 2.2, c)
    -- hull: flat top, upright front plate, a short sloped nose under it
    shape("fill", { 5.6, 20.4, 30.4, 20.4, 31.2, 22.4, 33.4, 23.3, 32.8, 25.6, 6.2, 25.6, 5.4, 23 }, c.base)
    lg.setColor(hex(c.light, 0.8))
    lg.rectangle("fill", 6.6, 21, 23.2, 0.8)
    shape("fill", { 5.2, 24.2, 32.4, 24.2, 32.4, 25.2, 5.2, 25.2 }, c.shade) -- track guard
    -- turret: a box with a sloped front, cupola at the back
    shape("fill", { 12.8, 20.4, 12.4, 17.2, 13.8, 15.4, 21.4, 15.4, 23.2, 16.8, 23.4, 20.4 }, c.base)
    lg.setColor(hex(c.light, 0.8))
    lg.rectangle("fill", 14.2, 16.1, 6.8, 0.7)
    shape("fill", { 13.9, 15.5, 14.2, 13.9, 16.9, 13.9, 17.2, 15.5 }, c.shade) -- cupola
    shape("fill", { 23.2, 16.3, 25, 16.3, 25, 19.2, 23.2, 19.2 }, c.shade)     -- mantlet
    shape("fill", { 25, 17, 31.4, 17, 31.4, 18.5, 25, 18.5 }, c.base)          -- the short 75
end

-- StuG III, side view, facing right, in the three-tone camouflage of the game's own sprite
-- (stug.png: dark yellow, green, red-brown): no turret, a low casemate on the hull with
-- the long gun low in its front plate (the "pig's head" mantlet)
local STUG = { base = "b49a5e", shade = "86703f", light = "d6c08c", tracks = "3a3426", wheel = "c4a96c",
    green = "6e7240", brown = "8a5a36" }
local function stug()
    local c = STUG
    local lg = love.graphics
    frame(1.16, -1.5)
    runningGear(6, 32.4, 25.4, 5, 2.5, c)
    -- lower hull
    shape("fill", { 5.6, 21.8, 31.8, 21.8, 33.6, 23.6, 32.8, 25.6, 6.2, 25.6, 5.4, 23.4 }, c.base)
    shape("fill", { 5.2, 24.2, 32.2, 24.2, 32.2, 25.2, 5.2, 25.2 }, c.shade) -- track guard
    -- the casemate: nearly the hull's length, low, its front a long slope down to the nose
    shape("fill", { 8.4, 21.8, 8.4, 18.6, 9.6, 17.6, 24.4, 17.6, 29.8, 21, 30.2, 21.8 }, c.base)
    -- camouflage blotches inside the casemate and hull sides
    lg.setColor(hex(c.green, 0.9))
    lg.polygon("fill", 9.2, 18.6, 12.6, 18.4, 13.8, 20.2, 11.4, 21.4, 9.2, 21.2)
    lg.polygon("fill", 20.4, 18.4, 23.6, 18.3, 25.6, 20.4, 22, 21.4)
    lg.polygon("fill", 13.4, 22.4, 18, 22.2, 17.2, 23.8, 13.8, 23.9)
    lg.setColor(hex(c.brown, 0.9))
    lg.polygon("fill", 15.2, 18.4, 18.8, 18.5, 18.4, 21.3, 14.8, 21.3)
    lg.polygon("fill", 24.4, 22.3, 29.6, 22.2, 30.6, 23.7, 25, 23.9)
    lg.polygon("fill", 6.4, 22.4, 10.4, 22.3, 9.8, 23.9, 6.6, 23.9)
    lg.setColor(hex(c.light, 0.8))
    lg.rectangle("fill", 9.8, 18.3, 14, 0.7)
    shape("fill", { 10.6, 17.7, 10.9, 16.4, 13.4, 16.4, 13.7, 17.7 }, c.shade)          -- commander's cupola
    shape("fill", { 27.4, 19.4, 29.6, 19, 31, 20.4, 29.6, 21.8, 27.6, 21.8 }, c.shade)  -- Saukopf mantlet
    gun(30.8, 40, 20.4, c)
end

-- Panther, side view, facing right, in dark yellow with green stripes: a long sloped
-- glacis, big interleaved road wheels, the turret set back, the very long 75
local PANTHER = { base = "b59a5c", shade = "8a7442", light = "d4bd86", tracks = "3a3426", wheel = "c4a96c",
    camo = "6e7240" }
local function panther()
    local c = PANTHER
    local lg = love.graphics
    frame(1.16, -1.5)
    lg.setColor(hex(c.tracks))
    lg.rectangle("fill", 6, 26, 26.4, 5.6, 2.8, 2.8)
    lg.setColor(hex(INK))
    lg.setLineWidth(LINE)
    lg.rectangle("line", 6, 26, 26.4, 5.6, 2.8, 2.8)
    for i = 0, 5 do disc(10.4 + i * 3.7, 28.6, 2.4, c.shade) end
    for i = 0, 6 do disc(8.6 + i * 3.7, 28.9, 2.5, c.wheel) end
    -- hull side: flat top, the long sloped glacis down to the nose
    shape("fill", { 5.6, 21.2, 27.4, 21.2, 33.6, 25.4, 31.2, 27.3, 6.2, 27.3, 5.2, 24.2 }, c.base)
    lg.setColor(hex(c.camo, 0.9)) -- green stripes
    lg.polygon("fill", 9, 21.9, 11.2, 21.9, 8.6, 26.6, 6.6, 26.6)
    lg.polygon("fill", 17.6, 21.9, 19.6, 21.9, 17.2, 26.6, 15.2, 26.6)
    lg.polygon("fill", 25.6, 21.9, 27.2, 21.9, 30.8, 24.6, 28.6, 26.6, 24.8, 26.6)
    lg.setColor(hex(c.light, 0.8))
    lg.rectangle("fill", 6.6, 21.8, 20.4, 0.8)
    -- turret: low and rounded, set back, its front sloped
    shape("fill", { 10.8, 21.2, 10.2, 18.2, 11.4, 15.9, 20.4, 15.9, 22.6, 17.8, 22.8, 21.2 }, c.base)
    lg.setColor(hex(c.camo, 0.9))
    lg.polygon("fill", 12, 16.6, 13.8, 16.6, 12.6, 20.6, 10.9, 20.6)
    lg.setColor(hex(c.light, 0.8))
    lg.rectangle("fill", 12.2, 16.6, 7.6, 0.7)
    shape("fill", { 12.2, 16, 12.5, 14.4, 15.2, 14.4, 15.5, 16 }, c.shade) -- cupola
    shape("fill", { 22.6, 17.1, 24.2, 17.3, 24.4, 19.7, 22.6, 19.9 }, c.shade) -- rounded mantlet
    gun(24.4, 40, 18.4, c)
end

-- Tiger I, side view, facing right, in dark yellow (Dunkelgelb)
local TIGER = { base = "b59a5c", shade = "8a7442", light = "d4bd86", tracks = "3a3426", wheel = "7a6a44" }
local function tiger()
    local c = TIGER
    local lg = love.graphics
    frame()
    -- Proportions measured on a Tiger I side view (owner's reference, 2026-11-26): a low hull
    -- about four times as long as it is tall, the turret in the middle, the 88 reaching a good
    -- third of a hull length past the front, the road wheels half hidden under the hull side.
    -- tracks: a long low band under the hull
    lg.setColor(hex(c.tracks))
    lg.rectangle("fill", 6, 26, 25.8, 5.6, 2.8, 2.8)
    lg.setColor(hex(INK))
    lg.setLineWidth(LINE)
    lg.rectangle("line", 6, 26, 25.8, 5.6, 2.8, 2.8)
    -- interleaved road wheels, only their lower halves show
    for i = 0, 5 do disc(10.2 + i * 3.7, 28.6, 2.3, c.shade) end
    for i = 0, 6 do disc(8.4 + i * 3.7, 28.9, 2.4, c.wheel) end
    -- hull side over the top of the wheels: flat top, upright front plate, short glacis below it
    shape("fill", { 5.5, 21.2, 31.8, 21.2, 32.4, 24.6, 30.8, 27.3, 6.2, 27.3, 5.5, 25.4 }, c.base)
    lg.setColor(hex(c.light, 0.8)) -- light along the top edge
    lg.rectangle("fill", 6.6, 21.8, 24.6, 0.8)
    shape("fill", { 5, 24.6, 32.2, 24.6, 32.2, 25.6, 5, 25.6 }, c.shade) -- track guard
    -- turret: a wide box with a rounded back, mantlet in front, cupola at the back
    shape("fill", { 11.6, 21.2, 11.1, 18.2, 12.3, 16.2, 23.5, 16.2, 24.6, 17.4, 24.6, 21.2 }, c.base)
    lg.setColor(hex(c.light, 0.8))
    lg.rectangle("fill", 12.8, 16.9, 10.2, 0.7)
    shape("fill", { 13.2, 16.3, 13.5, 14.6, 16.4, 14.6, 16.7, 16.3 }, c.shade) -- cupola
    shape("fill", { 24.6, 16.8, 26.5, 16.8, 26.5, 20.4, 24.6, 20.4 }, c.shade) -- mantlet
    -- the long 88 with its muzzle brake
    shape("fill", { 26.5, 18, 39.6, 18, 39.6, 19.1, 26.5, 19.1 }, c.base)
    shape("fill", { 39.4, 17.3, 41.7, 17.3, 41.7, 19.8, 39.4, 19.8 }, c.shade)
    cross(18.2, 19.0) -- on the turret side (the Tiger only: the other icons have no room, owner 2026-11-27)
end

-- ---------------------------------------------------------------- build icons (script_build.lua)
-- Seen from above, like the game's build icons (its trench, bunker and cam net buttons).

-- Straße: a dirt road running top to bottom, with wheel ruts and stones, and the
-- Feldgendarmerie's traffic paddle (Winkerkelle: a white disc with a red ring on a stick)
local ROAD = { dirt = "b49c69", edge = "8d7646", rut = "7d6740", stone = "8e8d86", stick = "6b4a2a",
    red = "c4161c", white = "f4f1e6", grass = "6f7a45" }
local function road()
    local c = ROAD
    local lg = love.graphics
    -- grass verges either side, worn into the disc
    lg.setColor(hex(c.grass, 0.55))
    lg.polygon("fill", 8, 12, 14, 6, 14, 40, 8, 34)
    lg.polygon("fill", 32, 6, 38, 12, 38, 34, 32, 40)
    -- the road, a gentle S from the top of the disc to the bottom
    local left = { 15.4, 5, 14.6, 13, 16.4, 22, 15.4, 31, 16.2, 41 }
    local right = { 28.4, 41, 29.2, 31, 28.2, 22, 30, 13, 29.2, 5 }
    local pts = {}
    for _, v in ipairs(left) do pts[#pts + 1] = v end
    for _, v in ipairs(right) do pts[#pts + 1] = v end
    shape("fill", pts, c.dirt)
    -- two wheel ruts
    lg.setColor(hex(c.rut))
    lg.setLineWidth(1.8)
    lg.line(18.8, 5.5, 18.2, 13, 20, 22, 19, 31, 19.8, 40.5)
    lg.line(25, 5.5, 26.4, 13, 24.8, 22, 25.6, 31, 24.8, 40.5)
    -- a few pale stones
    lg.setColor(hex(c.stone))
    for _, s in ipairs({ { 22, 9 }, { 22.6, 17.5 }, { 22.2, 27 }, { 22.4, 36 } }) do
        lg.ellipse("fill", s[1], s[2], 0.9, 0.6, 12)
    end
    -- the Winkerkelle, held up at the roadside
    lg.setColor(hex(INK))
    lg.setLineWidth(2.4)
    lg.line(33.2, 30.2, 35.8, 38)
    lg.setColor(hex(c.stick))
    lg.setLineWidth(1.3)
    lg.line(33.2, 30.2, 35.8, 38)
    disc(32.4, 26.6, 4.4, c.red)
    lg.setColor(hex(c.white))
    lg.circle("fill", 32.4, 26.6, 2.6, 24)
end

-- Großer Graben: a zigzag fire trench from the top of the disc to the bottom, earth thrown up
-- along both sides, duckboards in the bottom
local TRENCH = { spoil = "a5834f", floor = "3f352b", board = "b9813f" }
local function bigTrench()
    local c = TRENCH
    local lg = love.graphics
    local path = { 16, 10.5, 16, 16.5, 30, 16.5, 30, 29.5, 16, 29.5, 16, 35.5 } -- ends just inside the rim
    -- each straight run as a box with square ends, layer by layer, so the bends close cleanly
    local function layer(half, colour)
        lg.setColor(hex(colour))
        for i = 1, #path - 3, 2 do
            local x1, y1, x2, y2 = path[i], path[i + 1], path[i + 2], path[i + 3]
            lg.rectangle("fill", math.min(x1, x2) - half, math.min(y1, y2) - half,
                math.abs(x2 - x1) + 2 * half, math.abs(y2 - y1) + 2 * half)
        end
    end
    layer(4.4, INK)
    layer(3.5, c.spoil)
    layer(2.3, INK)
    layer(1.6, c.floor)
    -- duckboards across the floor of each straight run
    lg.setColor(hex(c.board))
    for _, p in ipairs({ { 16, 9.5, "v" }, { 16, 13, "v" }, { 20.5, 16.5, "h" }, { 25.5, 16.5, "h" }, { 30, 21, "v" },
        { 30, 25, "v" }, { 25.5, 29.5, "h" }, { 20.5, 29.5, "h" }, { 16, 33, "v" }, { 16, 36.5, "v" } }) do
        if p[3] == "v" then
            lg.rectangle("fill", p[1] - 1.3, p[2] - 0.5, 2.6, 1)
        else
            lg.rectangle("fill", p[1] - 0.5, p[2] - 1.3, 1, 2.6)
        end
    end
end

local DRAWINGS = { tiger = tiger, panther = panther, panzer4 = panzer4, stug = stug, road = road, bigTrench = bigTrench }
G.ICON_NAMES = { "panzer4", "stug", "panther", "tiger" } -- in buy-menu order, for tools/iconPreview
G.BUILD_ICON_NAMES = { "road", "bigTrench" }             -- the build bar's (script_build.lua)
local cache = {}

-- for the other icon files (script_menuIcons.lua): the same pens, and a way to add drawings
G.ICON_KIT = { hex = hex, shape = shape, disc = disc, frame = frame, gun = gun, runningGear = runningGear,
    cross = cross, INK = INK, LINE = LINE, WHEEL_LINE = WHEEL_LINE }
local bare = {} -- the ones without the round button behind them: how solid, 0 to 1
function G.addIconDrawing(name, fn, solid)
    DRAWINGS[name] = fn
    cache[name] = nil
    bare[name] = solid
end

-- One drawing at 4x, halved twice: a smooth SIZE x SIZE layer on a clear background.
local function render(drawFn)
    local lg = love.graphics
    local big = lg.newCanvas(SIZE * SCALE, SIZE * SCALE)
    local half = lg.newCanvas(SIZE * SCALE / 2, SIZE * SCALE / 2)
    local layer = lg.newCanvas(SIZE, SIZE)
    big:setFilter("linear", "linear")
    half:setFilter("linear", "linear")
    lg.push("all")
    lg.origin()
    lg.setCanvas(big)
    lg.clear(0, 0, 0, 0)
    lg.scale(SCALE, SCALE)
    drawFn()
    lg.origin()
    lg.setBlendMode("alpha", "premultiplied")
    lg.setColor(1, 1, 1, 1)
    lg.setCanvas(half)
    lg.clear(0, 0, 0, 0)
    lg.draw(big, 0, 0, 0, 0.5, 0.5)
    lg.setCanvas(layer)
    lg.clear(0, 0, 0, 0)
    lg.draw(half, 0, 0, 0, 0.5, 0.5)
    lg.pop()
    return layer
end

-- A finished icon (a Canvas, SIZE x SIZE), made once: the game's own round button
-- background (whiteCircle, the one its weapon buttons sit on, mnb2.lua ~1442) with our
-- vehicle on top. Without the game's picture (outside the game), our drawn badge.
function G.icon(name)
    if cache[name] then return cache[name] end
    local draw = DRAWINGS[name]
    if not draw then return nil end
    if bare[name] then
        local data = render(draw):newImageData()
        data:mapPixel(function(_, _, r, g, b, a) -- (a canvas holds its colours already multiplied by alpha)
            if a <= 0 then return 0, 0, 0, 0 end
            return r / a, g / a, b / a, a * bare[name]
        end)
        cache[name] = love.graphics.newImage(data)
        return cache[name]
    end
    local lg = love.graphics
    local background = rawget(_G, "whiteCircle")
    local okBg = type(background) == "userdata" and background.typeOf and background:typeOf("Drawable")
    local back = okBg and background or render(badge)
    local front = render(draw)
    local icon = lg.newCanvas(SIZE, SIZE)
    lg.push("all")
    lg.origin()
    lg.setCanvas(icon)
    lg.clear(0, 0, 0, 0)
    lg.setColor(1, 1, 1, 1)
    local bw, bh = back:getDimensions()
    lg.draw(back, 0, 0, 0, SIZE / bw, SIZE / bh)
    lg.setBlendMode("alpha", "premultiplied")
    lg.draw(front, 0, 0)
    lg.pop()
    cache[name] = icon
    return icon
end

-- A button for one of the game's own pictures (a building's roof, a ruin): the round
-- background with the picture fitted inside the disc (script_build.lua's buildings).
local pictureCache = {}
-- zoom: for a picture with a wide empty margin (the ruined tower), how much bigger to draw it
function G.pictureIcon(global, zoom)
    if pictureCache[global] then return pictureCache[global] end
    local pic = rawget(_G, global)
    if not (type(pic) == "userdata" and pic.typeOf and pic:typeOf("Drawable")) then return nil end
    local lg = love.graphics
    local background = rawget(_G, "whiteCircle")
    local okBg = type(background) == "userdata" and background.typeOf and background:typeOf("Drawable")
    local back = okBg and background or render(badge)
    -- the picture at 4x, halved twice like the drawn icons (a straight shrink of a big picture
    -- to 28 px comes out speckled)
    local w, h = pic:getDimensions()
    local s = 28 * (zoom or 1) / math.max(w, h) -- inside the rim
    local front = render(function()
        lg.setColor(1, 1, 1, 1)
        lg.draw(pic, SIZE / 2, SIZE / 2, 0, s, s, w / 2, h / 2)
    end)
    local icon = lg.newCanvas(SIZE, SIZE)
    lg.push("all")
    lg.origin()
    lg.setCanvas(icon)
    lg.clear(0, 0, 0, 0)
    lg.setColor(1, 1, 1, 1)
    local bw, bh = back:getDimensions()
    lg.draw(back, 0, 0, 0, SIZE / bw, SIZE / bh)
    lg.setBlendMode("alpha", "premultiplied")
    lg.draw(front, 0, 0)
    lg.pop()
    pictureCache[global] = icon
    return icon
end

return G
