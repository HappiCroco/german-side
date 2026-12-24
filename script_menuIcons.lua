-- =========================================================
-- GERMAN SIDE: THE VEHICLE AND RADIO MENU ICONS, DRAWN IN CODE (owner, 2026-12-17: "make
-- new icons for the vehicles", and the radio menu's too)
-- Same pens and button as the four tank icons (script_icons.lua: drawn at 4x on a 46 grid,
-- black outlines, the game's round button behind). Vehicles in side view facing right like
-- the game's; the radio calls mostly from above with their bursts, like the game's own.
-- Swapped into the menus while they draw: script_vehicles.lua MENU_ICONS.
-- tools/menuIconPreview puts each next to the game's.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local K = G.ICON_KIT
local hex, shape, disc, frame, gun = K.hex, K.shape, K.disc, K.frame, K.gun
local INK, LINE = K.INK, K.LINE

local YELLOW = { base = "b59a5c", shade = "8a7442", light = "d4bd86", tracks = "3a3426", wheel = "c4a96c",
    camo = "6e7240", tyre = "2c2d2a", hub = "8a7442" }
local GREY = { base = "7a827d", shade = "59605c", light = "a9b1ac", tracks = "2c2d2a", wheel = "a3aba6",
    tyre = "2c2d2a", hub = "59605c" }
local METAL = "4b504d"
local FIRE = { outer = "f6c93a", inner = "e8702a" }

-- a thick line with a black edge: points as {x, y, x, y ...}
local function bar(points, width, colour)
    local lg = love.graphics
    lg.setLineJoin("bevel")
    lg.setColor(hex(INK))
    lg.setLineWidth(width + 1.4)
    lg.line(points)
    lg.setColor(hex(colour))
    lg.setLineWidth(width)
    lg.line(points)
end

-- a road wheel with its tyre
local function tyre(x, y, r, c)
    disc(x, y, r, c.tyre)
    disc(x, y, r * 0.45, c.hub)
end

-- a burst: a star of `points` points between radii r1 and r2, yellow with an orange heart
local function burst(x, y, r1, r2, points, turn)
    local pts, inner = {}, {}
    turn = turn or 0
    for i = 0, points * 2 - 1 do
        local a = turn + i * math.pi / points
        local r = (i % 2 == 0) and r2 or r1
        pts[#pts + 1] = x + math.cos(a) * r
        pts[#pts + 1] = y + math.sin(a) * r
        inner[#inner + 1] = x + math.cos(a) * r * 0.5
        inner[#inner + 1] = y + math.sin(a) * r * 0.5
    end
    shape("fill", pts, FIRE.outer)
    local lg = love.graphics
    lg.setColor(hex(FIRE.inner))
    lg.polygon("fill", inner)
end

-- a puff of smoke: overlapping discs
local function puff(list, colour)
    local lg = love.graphics
    lg.setColor(hex(INK))
    for _, p in ipairs(list) do lg.circle("fill", p[1], p[2], p[3] + 0.9, 24) end
    lg.setColor(hex(colour))
    for _, p in ipairs(list) do lg.circle("fill", p[1], p[2], p[3], 24) end
end

-- the ground strip low in the disc
local function ground(colour)
    local lg = love.graphics
    lg.setColor(hex(colour or "6f7a45", 0.85))
    lg.ellipse("fill", 23, 36, 19, 5.5, 48)
end

-- a small Balkenkreuz seen from above (on wings)
local function wingCross(x, y, s)
    local lg = love.graphics
    s = s or 1
    lg.setColor(1, 1, 1, 1)
    lg.rectangle("fill", x - 2.2 * s, y - 0.9 * s, 4.4 * s, 1.8 * s)
    lg.rectangle("fill", x - 0.9 * s, y - 2.2 * s, 1.8 * s, 4.4 * s)
    lg.setColor(hex(INK))
    lg.rectangle("fill", x - 1.6 * s, y - 0.45 * s, 3.2 * s, 0.9 * s)
    lg.rectangle("fill", x - 0.45 * s, y - 1.6 * s, 0.9 * s, 3.2 * s)
end

-- ================================================================ the vehicle menu

-- Kübelwagen: the flat-sided body, the hood sloping to the front, the folded hood at the back,
-- a windscreen frame and an MG 34 on its post, two wheels
local function kubel()
    local c = YELLOW
    frame(1.1, 0)
    shape("fill", { 8, 17.4, 14.6, 17.4, 15.6, 21, 7.4, 21 }, "a39a76") -- folded canvas top
    shape("fill", { 5.8, 21, 22, 21, 36.4, 22.4, 37.6, 24.6, 37, 27.2, 6, 27.2, 5.6, 23 }, c.base)
    local lg = love.graphics
    lg.setColor(hex(c.light, 0.8))
    lg.rectangle("fill", 6.6, 21.6, 15, 0.7)
    shape("fill", { 30.6, 22, 34, 22.3, 34, 23.4, 30.6, 23.2 }, c.shade) -- spare wheel cover on the hood
    shape("fill", { 19.4, 21, 20.4, 21, 21.8, 15.6, 20.8, 15.6 }, c.shade) -- windscreen frame
    bar({ 22.8, 21, 22.8, 17 }, 0.8, METAL)                                 -- the MG post
    bar({ 17.4, 16.6, 31.6, 16.6 }, 0.9, METAL)                             -- MG 34
    shape("fill", { 19.6, 16.2, 22.6, 16.2, 22.6, 18.4, 19.6, 18.4 }, METAL)
    tyre(12.6, 27.6, 3.7, c)
    tyre(30.6, 27.6, 3.7, c)
end

-- PaK 38 with a low shield, split trails and a level barrel.
local function pak38()
    local c, lg = YELLOW, love.graphics
    shape("fill", { 5, 26, 20, 24, 21, 27, 6, 29 }, c.shade)
    shape("fill", { 7, 31, 19, 25, 21, 28, 10, 34, 7, 34 }, c.base)
    shape("fill", { 9, 18, 24, 18, 26, 23, 12, 23 }, c.shade)
    shape("fill", { 20, 18, 40, 18, 40, 21, 20, 21 }, c.base)
    shape("fill", { 37, 17, 41, 17, 41, 22, 37, 22 }, METAL)
    shape("fill", { 13, 14, 19, 12, 23, 14, 26, 26, 15, 27 }, c.base)
    lg.setColor(hex(c.camo))
    lg.polygon("fill", 14, 15, 18, 13.5, 23, 23, 19, 24)
    lg.setColor(hex(c.light))
    lg.setLineWidth(1.2)
    lg.line(14.5, 15, 19, 13.5, 22, 15)
    disc(20, 28, 6, c.tyre)
    disc(20, 28, 4, c.wheel)
    disc(20, 28, 1.6, c.shade)
end

-- Puma (Sd.Kfz. 234/2): a long, low boat-shaped hull on eight wheels (four show), the closed
-- turret in the middle with the long 5 cm gun
local function puma()
    local c = YELLOW
    frame(1.12, -1)
    shape("fill", { 5, 20.6, 31.6, 20.6, 36.6, 23.4, 34.6, 26.8, 8, 26.8, 4.4, 23.4 }, c.base)
    local lg = love.graphics
    lg.setColor(hex(c.camo, 0.9))
    lg.polygon("fill", 9, 21.4, 12.4, 21.4, 10.6, 26, 7.4, 26)
    lg.polygon("fill", 25.2, 21.4, 29, 21.4, 30.8, 26, 26.6, 26)
    lg.setColor(hex(c.light, 0.8))
    lg.rectangle("fill", 6, 21.2, 25, 0.7)
    shape("fill", { 12.2, 20.6, 12.6, 17.2, 14.2, 15.6, 22, 15.6, 23.8, 17.2, 24.2, 20.6 }, c.base)
    shape("fill", { 24.2, 17.2, 25.6, 17.2, 25.6, 19.6, 24.2, 19.6 }, c.shade) -- mantlet
    gun(25.6, 38, 18.4, c)
    for _, x in ipairs({ 9.8, 15.6, 23.2, 29 }) do tyre(x, 27.6, 2.9, c) end
end

-- Flakpanzer IV: the Panzer IV's hull and running gear in the game sprite's camouflage, an
-- open-topped many-sided turret, and its 2 cm guns raised toward the sky (the game's sprite
-- shows two barrels)
local function flakPanzer()
    local c, lg = YELLOW, love.graphics
    frame(1.06, 1.5)
    lg.translate(0, 2) -- (the raised guns need the room above)
    K.runningGear(6, 33, 25.4, 6, 2.2, c)
    shape("fill", { 5.6, 20.4, 30.4, 20.4, 31.2, 22.4, 33.4, 23.3, 32.8, 25.6, 6.2, 25.6, 5.4, 23 }, c.base)
    lg.setColor(hex(c.camo, 0.9))
    lg.polygon("fill", 8, 21, 12, 21, 10.4, 25, 7, 25)
    lg.polygon("fill", 25, 21, 29.6, 21, 31, 25, 26.6, 25)
    shape("fill", { 5.2, 24.2, 32.4, 24.2, 32.4, 25.2, 5.2, 25.2 }, c.shade) -- track guard
    -- the guns first, so the turret's armour sits in front of their breeches
    bar({ 18.4, 16.2, 30.2, 8.2 }, 0.9, METAL)
    bar({ 19.8, 18, 32.2, 9.6 }, 0.9, METAL)
    shape("fill", { 29.4, 7.2, 31.4, 6, 32.4, 7.6, 30.4, 8.8 }, METAL)   -- flash hiders
    shape("fill", { 31.4, 8.6, 33.4, 7.4, 34.4, 9, 32.4, 10.2 }, METAL)
    -- the turret: sloped plates, open on top
    shape("fill", { 11.6, 20.4, 12.8, 15.2, 23.4, 15.2, 25, 20.4 }, c.base)
    lg.setColor(hex(c.camo, 0.9))
    lg.polygon("fill", 15, 15.8, 18.4, 15.8, 17.6, 19.8, 14, 19.8)
    lg.setColor(hex(c.shade))
    lg.setLineWidth(1)
    lg.line(17.4, 15.4, 17.2, 20.2)
    lg.line(21.2, 15.4, 22, 20.2)
    lg.setColor(hex(INK))
    lg.setLineWidth(1.4)
    lg.line(12.9, 15.2, 23.3, 15.2) -- the open rim
end

-- ZB 60: the heavy machine gun on its tripod over a mound, an ammunition box hung on it
local function zb60()
    ground("6f6a45")
    bar({ 22, 23.2, 12.4, 33 }, 1.1, METAL)
    bar({ 22, 23.2, 31.6, 33 }, 1.1, METAL)
    bar({ 22, 23.2, 21, 34.2 }, 1.1, METAL)
    shape("fill", { 13.4, 18.2, 26, 18.2, 26, 22.2, 13.4, 22.2 }, METAL)          -- receiver
    shape("fill", { 26, 19.2, 37.6, 19.2, 37.6, 20.8, 26, 20.8 }, "5d625e")      -- barrel jacket
    shape("fill", { 37.4, 18.4, 40, 18.4, 40, 21.6, 37.4, 21.6 }, METAL)          -- flash hider
    shape("fill", { 9.6, 19, 13.6, 18.4, 13.6, 21.4, 10.4, 22.6 }, METAL)         -- grip and butt
    shape("fill", { 16, 22.2, 21.4, 22.2, 21.4, 26.6, 16, 26.6 }, "6e7240")       -- ammo box
end

-- Flak 38 with an exposed pivot, raised barrel and forward shield.
local function flak38()
    local c, lg = GREY, love.graphics
    ground("6f6a45")
    shape("fill", { 8,30, 17,28, 27,28, 38,30, 38,33, 8,33 }, c.shade)
    shape("fill", { 15,29, 19,20, 24,20, 27,29 }, c.base)
    bar({ 21,21, 35,9 }, 1.7, c.light)
    shape("fill", { 32,9, 34,7, 37,10, 35,12 }, METAL)
    shape("fill", { 26,15, 30,17, 31,25, 27,23 }, c.base)
    shape("fill", { 11,19, 15,15, 19,19, 15,23 }, c.shade)
    shape("fill", { 11,24, 22,15, 26,19, 15,28 }, METAL)
    lg.setColor(hex(c.light))
    lg.setLineWidth(1)
    lg.line(13,24, 22,16.6)
    disc(21,22,3.2,c.light)
    disc(21,22,1,c.shade)
end

-- Opel Blitz ambulance: the cab at the front, a tall box body with a red cross
local function opel()
    local c = GREY
    frame(1.08, 0)
    shape("fill", { 5.4, 12.6, 22.6, 12.6, 22.6, 26.4, 5.4, 26.4 }, c.base)       -- box body
    local lg = love.graphics
    lg.setColor(hex(c.light, 0.8))
    lg.rectangle("fill", 6.2, 13.4, 15.6, 0.7)
    shape("fill", { 22.6, 16.4, 27.6, 16.4, 29.6, 19.4, 35.4, 20, 36.6, 23.2, 36.6, 26.4, 22.6, 26.4 }, c.base) -- cab, bonnet
    shape("fill", { 23.6, 17.4, 27, 17.4, 28.6, 19.6, 23.6, 19.6 }, "9fb4bf")     -- window
    shape("fill", { 9.4, 15.6, 18.6, 15.6, 18.6, 24.2, 9.4, 24.2 }, "f2f0e6")     -- white square
    lg.setColor(hex("c4161c"))
    lg.rectangle("fill", 13.1, 16.6, 1.8, 6.6)
    lg.rectangle("fill", 10.7, 19, 6.6, 1.8)
    tyre(12.2, 27.6, 3.6, c)
    tyre(30.4, 27.6, 3.6, c)
end

-- Sd.Kfz. 251: the angled hull, a front wheel, tracks at the back, the MG shield up front of
-- the open crew compartment
local function sdkfz251()
    local c = YELLOW
    frame(1.12, -1)
    local lg = love.graphics
    lg.setColor(hex(c.tracks))
    lg.rectangle("fill", 5.4, 25.2, 20.6, 5.6, 2.8, 2.8)
    lg.setColor(hex(INK))
    lg.setLineWidth(LINE)
    lg.rectangle("line", 5.4, 25.2, 20.6, 5.6, 2.8, 2.8)
    for i = 0, 4 do disc(8.6 + i * 3.6, 28, 1.9, c.wheel) end
    shape("fill", { 4.8, 25.6, 4.8, 20.6, 6.6, 18.4, 22.6, 18.4, 24.6, 20.6, 30.6, 20.6, 36.6, 23.6, 35.6, 25.6 }, c.base)
    lg.setColor(hex(c.camo, 0.9))
    lg.polygon("fill", 10, 19.2, 14, 19.2, 12.6, 25, 8.4, 25)
    lg.polygon("fill", 26.4, 21.2, 30, 21.2, 33.4, 24.8, 29, 24.8)
    lg.setColor(hex(c.light, 0.8))
    lg.rectangle("fill", 6.8, 19, 15.4, 0.7)
    shape("fill", { 20.6, 14.4, 22.6, 14.4, 23.4, 18.4, 21.2, 18.4 }, c.shade)    -- MG shield
    bar({ 22.4, 15.8, 29.4, 15.8 }, 0.8, METAL)                                    -- MG 34
    tyre(31.6, 27.8, 3.4, c)
end

-- Nebelwerfer seen head-on, with six open tubes above the axle.
local function nebelwerfer()
    local c, lg = YELLOW, love.graphics
    shape("fill", { 10, 28, 36, 28, 36, 32, 10, 32 }, c.shade)
    shape("fill", { 17, 22, 29, 22, 27, 31, 19, 31 }, c.base)
    for _, x in ipairs({ 11, 35 }) do
        lg.setColor(hex(c.tyre))
        lg.rectangle("fill", x - 3, 24, 6, 12, 2)
        lg.setColor(hex(INK))
        lg.setLineWidth(LINE)
        lg.rectangle("line", x - 3, 24, 6, 12, 2)
    end
    disc(23, 18, 10, c.shade)
    for i = 0, 5 do
        local a = i * math.pi / 3
        local x, y = 23 + 7 * math.cos(a), 18 + 7 * math.sin(a)
        disc(x, y, 3.7, c.light)
        lg.setColor(hex(INK))
        lg.circle("fill", x, y, 2.1, 20)
    end
end

-- leFH 18 with a heavy breech and a recoil cradle under the raised barrel.
local function leFH18()
    local c, lg = GREY, love.graphics
    shape("fill", { 6, 30, 18, 25, 22, 28, 11, 34, 8, 34 }, c.shade)
    shape("fill", { 11, 21, 29, 13, 31, 18, 20, 26, 13, 26 }, METAL)
    shape("fill", { 13, 19, 34, 8, 37, 13, 16, 24 }, c.base)
    lg.setColor(hex(c.light))
    lg.setLineWidth(1.3)
    lg.line(17, 18.5, 34, 9.6)
    lg.setColor(hex(INK))
    lg.setLineWidth(1.7)
    lg.line(31, 10, 33.5, 14.5)
    shape("fill", { 9, 19, 15, 16, 18, 23, 12, 26 }, c.shade)
    shape("fill", { 14, 12, 20, 13, 24, 23, 18, 26 }, c.base)
    lg.setColor(hex(c.light))
    lg.polygon("fill", 15.5, 13.3, 19.4, 14, 20, 15.6, 16, 15)
    disc(20, 28, 6.8, c.tyre)
    disc(20, 28, 5, c.wheel)
    lg.setColor(hex(INK))
    lg.setLineWidth(1.2)
    for i = 0, 2 do
        local a = i * math.pi / 3
        local dx, dy = math.cos(a) * 5, math.sin(a) * 5
        lg.line(20 - dx, 28 - dy, 20 + dx, 28 + dy)
    end
    disc(20, 28, 1.8, c.shade)
end

-- Sd.Kfz. 222 with sloped armour and a mesh screen over the open turret.
local function sdkfz222()
    local c, lg = GREY, love.graphics
    shape("fill", { 5, 22, 12, 19, 16, 17, 29, 17, 33, 21, 40, 24,
        37, 29, 9, 29 }, c.base)
    lg.setColor(hex(c.shade))
    lg.polygon("fill", 6.5, 23, 38.5, 24, 36.5, 28, 10, 28)
    lg.setColor(hex(c.light))
    lg.polygon("fill", 8, 22, 16, 18, 28, 18, 30, 20, 16, 20)
    lg.setColor(hex(INK))
    lg.setLineWidth(1.4)
    lg.line(16, 13, 21, 8, 25, 8, 29, 13)
    lg.line(21, 8, 23, 13, 25, 8)
    lg.line(28, 20, 31, 20)
    bar({ 26, 15, 39, 13 }, 1.5, METAL)
    shape("fill", { 15, 12, 28, 12, 29, 16, 26, 18, 18, 18 }, c.base)
    lg.setColor(hex(c.light))
    lg.rectangle("fill", 17, 13, 10, 1)
    wingCross(22, 23.5, 1.4)
    for _, x in ipairs({ 12, 32 }) do
        shape("fill", { x-6, 26, x-4, 23, x+4, 23, x+6, 26 }, c.light)
        tyre(x, 29, 5, c)
    end
end

-- ================================================================ the radio menu

-- Storch from above, flying down toward the radio waves.
local function storch()
    local lg = love.graphics
    lg.setColor(hex(INK))
    lg.setLineWidth(1.7)
    for r = 6, 14, 4 do
        lg.arc("line", "open", 23, 27, r, math.rad(36), math.rad(144), 24)
    end

    lg.push()
    lg.translate(46, 36)
    lg.scale(-1, -1)
    shape("fill", { 17, 28, 18, 26, 28, 26, 29, 28, 24, 29, 22, 29 }, "697445")
    shape("fill", { 5, 16, 7, 13, 39, 13, 41, 16, 40, 19, 6, 19 }, "78844b")
    lg.setColor(hex("b3ba80"))
    lg.rectangle("fill", 8, 14, 30, 1)
    wingCross(12, 16, 1.05)
    wingCross(34, 16, 1.05)

    shape("fill", { 21, 9, 25, 9, 26, 15, 24, 28, 22, 28, 20, 15 }, "687341")
    lg.setColor(hex(INK))
    lg.line(18, 8, 28, 8)
    lg.polygon("fill", 21, 12, 25, 12, 25, 17, 23, 19, 21, 17)
    lg.setColor(hex("a1bec2"))
    lg.rectangle("fill", 21.6, 13, 2.8, 3)
    disc(23, 8, 1.4, GREY.shade)
    lg.pop()
end

-- smoke screen: a smoke canister (Nebelkerze) pouring out a white cloud
local function smoke()
    puff({ { 15, 22, 6.4 }, { 22, 16, 7.2 }, { 29.6, 20, 6.6 }, { 25, 26, 6.8 }, { 17, 28, 5.4 }, { 31.6, 27.4, 5 } }, "f4f3ee")
    local lg = love.graphics
    lg.setColor(hex("c9c8c0", 0.9))
    lg.circle("fill", 25.6, 27.6, 3.6, 24)
    lg.circle("fill", 17.6, 29, 2.8, 24)
    shape("fill", { 19.6, 31.4, 25.6, 31.4, 25.6, 37.6, 19.6, 37.6 }, "6e7240")
    shape("fill", { 20.4, 29.6, 24.8, 29.6, 24.8, 31.4, 20.4, 31.4 }, METAL)
end

-- airburst: a shell bursting over the ground, its splinters raining down
local function airburst()
    ground()
    burst(23, 13, 4.2, 9.6, 9, 0.2)
    local lg = love.graphics
    lg.setColor(hex(INK))
    for _, p in ipairs({ { 12, 24 }, { 17, 28 }, { 23, 25 }, { 29, 28.6 }, { 34, 23.4 }, { 15, 33 }, { 21, 32.4 }, { 27, 34 }, { 32, 31.4 } }) do
        lg.circle("fill", p[1], p[2], 1.1, 10)
    end
end

-- a mortar bomb, nose down-left at angle a
local function bomb(x, y, s, colour)
    local lg = love.graphics
    lg.push()
    lg.translate(x, y)
    lg.rotate(math.rad(-135))
    lg.scale(s, s)
    shape("fill", { -2.2, -1, 0, -5.4, 2.2, -1, 2, 2.6, -2, 2.6 }, colour)
    shape("fill", { -1.6, 2.6, 1.6, 2.6, 2.6, 5.4, -2.6, 5.4 }, METAL)
    lg.pop()
end

-- heavy mortars: three 12 cm bombs coming down, a burst where the first lands
local function mortar()
    ground()
    burst(13, 32, 3.6, 7.4, 7, 0.3)
    bomb(22, 21, 1.05, "6e7240")
    bomb(30, 13, 1.05, "6e7240")
    bomb(34, 25, 1.05, "6e7240")
end

-- precision fire: one heavy shell coming straight down onto an aiming circle
local function precision()
    ground()
    local lg = love.graphics
    lg.setColor(hex("c4161c"))
    lg.setLineWidth(1.6)
    lg.ellipse("line", 23, 33, 10, 3.6, 32)
    lg.line(11, 33, 15, 33)
    lg.line(31, 33, 35, 33)
    lg.line(23, 28, 23, 30)
    lg.line(23, 36, 23, 38)
    shape("fill", { 20.8, 9, 25.2, 9, 25.2, 21.6, 23, 25.6, 20.8, 21.6 }, "8a7442") -- the shell, nose down
    shape("fill", { 20.8, 11, 25.2, 11, 25.2, 12.6, 20.8, 12.6 }, "c08a3e")
    lg.setColor(hex(INK))
    lg.setLineWidth(1)
    lg.line(18, 6, 18, 14)
    lg.line(28, 6, 28, 14)
end

-- a rocket from the side, flying along angle a (radians), its smoke trail behind
local function rocket(x, y, a, len)
    local lg = love.graphics
    lg.push()
    lg.translate(x, y)
    lg.rotate(a)
    puff({ { -len - 2, 0, 1.8 }, { -len - 5.6, 0.4, 2.4 }, { -len - 9.6, -0.2, 2.8 } }, "c9c8c0")
    shape("fill", { -len, -1.6, 0, -1.6, 2.4, 0, 0, 1.6, -len, 1.6 }, "4b504d")
    shape("fill", { -len - 1.6, -2, -len + 1, -1.4, -len + 1, 1.4, -len - 1.6, 2 }, "2a2620")
    lg.pop()
end

-- Nebelwerfer salvo: three rockets screaming down, the ground erupting
local function nebelSalvo()
    ground()
    burst(30, 33, 3.4, 7, 7, 0.1)
    burst(17, 35, 2.8, 5.6, 6, 0.5)
    rocket(26, 25, math.rad(35), 7)
    rocket(32, 17, math.rad(35), 7)
    rocket(20, 15, math.rad(35), 7)
end

-- V-1 in profile with the pulsejet above the tail and exhaust behind it.
local function v1()
    local lg = love.graphics
    lg.push()
    lg.translate(23, 23)
    lg.rotate(math.rad(32))
    shape("fill", { -18,-6, -14,-9, -8,-9, -8,-3, -13,-3 }, FIRE.inner)
    lg.setColor(hex(FIRE.outer))
    lg.polygon("fill", -16,-6, -8,-8, -8,-4)
    shape("fill", { -13,2, -12,-5, -9,-5, -6,0, -2,0, -2,-5, 1,-5,
        3,1, -6,4 }, "666e44")
    shape("fill", { -8,-8, 2,-10, 5,-10, 5,-4, -8,-4 }, METAL)
    lg.setColor(hex(GREY.light))
    lg.polygon("fill", -7,-7, 2,-9, 2,-7, -7,-6)
    lg.setColor(hex(INK))
    lg.rectangle("fill", 2.5, -9, 2, 5)
    shape("fill", { -14,0, 0,-2, 11,-2, 16,0, 18,2, 16,4, 11,6,
        1,6, -14,3 }, GREY.light)
    lg.setColor(hex("697448"))
    lg.polygon("fill", -13,1, 0,-1, 11,-1, 16,1, 16,2, -13,2)
    lg.setColor(hex(INK))
    lg.setLineWidth(1.6)
    lg.line(11, -1.5, 11, 5.5)
    shape("fill", { -1,2, 6,2, 0,12, -5,12 }, "747e50")
    lg.pop()
end

-- Fw 190 strafing downward, with tracers from both wing guns.
local function fw190()
    local lg = love.graphics
    for _, x in ipairs({ 15, 31 }) do
        lg.setColor(hex("99431a"))
        lg.setLineWidth(2.6)
        lg.line(x, 22, x, 35)
        lg.setColor(hex("ffe74b"))
        lg.setLineWidth(1.6)
        lg.line(x, 22, x, 35)
        burst(x, 35, 2.3, 4.2, 6, 0.3)
    end
    shape("fill", { 16,10, 22,7, 24,7, 30,10, 30,12, 16,12 }, GREY.shade)
    shape("fill", { 5,20, 21,14, 25,14, 41,20, 40,24, 25,25, 21,25, 6,24 }, "75848b")
    lg.setColor(hex("adbdc3"))
    lg.setLineWidth(1)
    lg.line(7, 21, 21, 15.6, 25, 15.6, 39, 21)
    wingCross(11, 21.5, 1)
    wingCross(35, 21.5, 1)
    shape("fill", { 22,6, 24,6, 27,21, 27,27, 25,29, 21,29, 19,27, 19,21 }, "69797e")
    disc(23, 20, 2.3, "263941")
    lg.setColor(hex("b5dbe6"))
    lg.ellipse("fill", 22.5, 19.5, 0.9, 1.3)
    lg.setColor(hex(FIRE.outer))
    lg.rectangle("fill", 20, 25, 6, 2.2)
    lg.setColor(hex(INK))
    lg.setLineWidth(1.6)
    lg.line(17, 29, 29, 29)
    disc(23, 29, 1.8, GREY.light)
end

-- Goliath with a trailing cable, sloped charge compartment and low tracks.
local function goliath()
    local c, lg = YELLOW, love.graphics
    ground("6f6a45")
    lg.setColor(hex(INK))
    lg.setLineWidth(1.6)
    lg.line(13,21, 9,21, 7,17, 5,18, 5,24, 7,30)
    shape("fill", { 10,24, 12,18, 18,18, 20,15, 31,15, 38,23, 35,26, 12,26 }, c.base)
    lg.setColor(hex(c.camo))
    lg.polygon("fill", 24,16, 29,16, 25,24, 20,24)
    lg.setColor(hex(c.light))
    lg.rectangle("fill", 20,16, 11,1)
    lg.setColor(hex(c.tracks))
    for x = 14, 18, 2 do lg.rectangle("fill", x,19, 1,3) end
    shape("fill", { 9,23, 38,23, 40,26, 34,33, 15,33, 8,26 }, c.tracks)
    for _, x in ipairs({ 12, 36 }) do disc(x,26,2.2,c.shade) end
    for x = 16.5, 31.5, 5 do disc(x,29,2.5,c.wheel) end
end

-- leFH 18 battery: shells coming down on a line, the ground erupting
local function leFHStrike()
    ground()
    burst(13, 32, 3.2, 6.6, 7, 0.2)
    burst(24, 34, 3.8, 7.8, 8, 0)
    burst(34, 31, 3, 6, 7, 0.4)
    local lg = love.graphics
    for _, s in ipairs({ { 15, 9 }, { 24, 12 }, { 32, 8 } }) do
        shape("fill", { s[1] - 1.6, s[2], s[1] + 1.6, s[2], s[1] + 1.6, s[2] + 7, s[1], s[2] + 9.4, s[1] - 1.6, s[2] + 7 }, "8a7442")
        lg.setColor(hex(INK))
        lg.setLineWidth(0.9)
        lg.line(s[1], s[2] - 5, s[1], s[2] - 1)
    end
end

-- Panzerfaust drop: a Panzerfaust hanging under its parachute
local function faustDrop()
    local lg = love.graphics
    lg.setColor(hex(INK))
    lg.setLineWidth(0.8)
    lg.line(11, 15, 22.4, 27.4)
    lg.line(35, 15, 23.6, 27.4)
    lg.line(17.6, 15.4, 22.8, 27.4)
    lg.line(28.4, 15.4, 23.2, 27.4)
    shape("fill", { 9.6, 15.6, 12, 9.4, 17, 6, 23, 5, 29, 6, 34, 9.4, 36.4, 15.6, 30, 13.8, 23, 13.2, 16, 13.8 }, "e9e6d8")
    lg.setColor(hex("c9c5b4"))
    lg.polygon("fill", 16, 13.8, 17.6, 6.4, 20.2, 5.4, 19.4, 13.4)
    lg.polygon("fill", 26.6, 13.4, 25.8, 5.4, 28.4, 6.4, 30, 13.8)
    -- the Panzerfaust, hanging nearly upright: tube, then the big warhead on top
    lg.push()
    lg.translate(23, 33)
    lg.rotate(math.rad(-18))
    shape("fill", { -1, -1, 1, -1, 1, 9, -1, 9 }, "a8925e")
    shape("fill", { -1.4, -7, 1.4, -7, 2.6, -4.6, 2.2, -1, -2.2, -1, -2.6, -4.6 }, "4b5320")
    lg.pop()
end

-- Lagebericht (owner, 2026-12-17: "the same icon, but instead of green, it has the gray"):
-- the game's own sitrep thumbs-up, its olive sleeve (dark, red = green, little blue, e.g.
-- 78,77,35) turned field grey with its shading kept; the stripes and the hand stay
local greySitRep -- the recoloured picture, once (false: the game's isn't there)
local function feldgrauSitRep()
    if greySitRep ~= nil then return greySitRep or nil end
    greySitRep = false
    local pic = rawget(_G, "sitRepIcon")
    if not (type(pic) == "userdata" and pic.typeOf and pic:typeOf("Drawable")) then return nil end
    local lg = love.graphics
    local w, h = pic:getDimensions()
    local copy = lg.newCanvas(w, h)
    lg.push("all")
    lg.origin()
    lg.setCanvas(copy)
    lg.clear(0, 0, 0, 0)
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("replace", "premultiplied") -- an exact copy
    lg.draw(pic, 0, 0)
    lg.pop()
    local data = copy:newImageData()
    data:mapPixel(function(_, _, r, g, b, a)
        if a > 0.3 and r < 0.55 and math.abs(r - g) < 0.05 and b < r * 0.75 then
            local v = math.min(1, (r + g) / 2 * 1.15)
            return v * 0.98, v, v * 0.95, a
        end
        return r, g, b, a
    end)
    greySitRep = lg.newImage(data)
    return greySitRep
end

-- outside the game (no sitrep picture): a field radio with its whip aerial, handset off its hook
local function lagebericht()
    local grey = feldgrauSitRep()
    if grey then
        local w, h = grey:getDimensions()
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(grey, 0, 0, 0, 46 / w, 46 / h)
        return
    end
    local lg = love.graphics
    bar({ 30.6, 16.4, 34.4, 4.8 }, 0.8, METAL)                                      -- aerial
    shape("fill", { 10.6, 16.4, 33.4, 16.4, 33.4, 33, 10.6, 33 }, "5d6450")        -- the set
    shape("fill", { 12.6, 18.6, 31.4, 18.6, 31.4, 27.4, 12.6, 27.4 }, "3c4134")    -- its face
    disc(16.8, 23, 2.6, "c9c5b4")
    disc(24, 23, 2.6, "c9c5b4")
    lg.setColor(hex(INK))
    lg.setLineWidth(0.8)
    lg.line(16.8, 23, 18.2, 21.6)
    lg.line(24, 23, 22.4, 21.8)
    shape("fill", { 28.4, 20.6, 30.4, 20.6, 30.4, 25.6, 28.4, 25.6 }, "f6c93a")    -- the lit dial
    bar({ 12.6, 33, 9, 38.4, 15.6, 38.2 }, 0.7, INK)                                -- the handset's cord
    shape("fill", { 13.8, 36.6, 22.4, 36.6, 22.4, 39.6, 13.8, 39.6 }, "2a2620")    -- handset
end

-- Me 262 from above, firing rockets past the twin jet intakes.
local function me262()
    local lg = love.graphics
    lg.push()
    lg.translate(23,23)
    lg.rotate(math.rad(90))
    for _, side in ipairs({ -1, 1 }) do
        lg.push()
        lg.scale(side,1)
        shape("fill", { 1,10, 8,14, 8,17, 1,15 }, GREY.base)
        shape("fill", { 1,-12, 18,4, 17,8, 1,-1 }, "78868b")
        lg.setColor(hex("bbc7ca"))
        lg.setLineWidth(1)
        lg.line(2,-9, 16.8,4.8)
        shape("fill", { 6,-9, 10,-9, 10,-2, 9,4, 7,4, 6,-2 }, METAL)
        lg.setColor(hex(GREY.light))
        lg.rectangle("fill", 6.8,-8, 2.4,1.5)
        lg.setColor(hex(FIRE.outer))
        lg.setLineWidth(1.6)
        lg.line(6,-10, 6,-18)
        lg.setColor(hex(FIRE.inner))
        lg.circle("fill",6,-18,1.4,12)
        lg.pop()
    end
    shape("fill", { -1,-18, 1,-18, 3,-12, 3,-2, 1.4,17, -1.4,17, -3,-2, -3,-12 }, "929da0")
    lg.setColor(hex("233238"))
    lg.ellipse("fill",0,-8,1.7,4,18)
    lg.setColor(hex("bcdae4"))
    lg.ellipse("fill",-0.4,-9,0.8,1.6,12)
    lg.pop()
end

-- Ju 87 diving toward the blast, with bent wings and a long glass canopy.
local function stuka()
    local lg = love.graphics
    burst(32,32,3.5,5.6,7,0.2)
    lg.push()
    lg.translate(21,21)
    lg.scale(0.94,0.94)
    lg.rotate(math.rad(-45))
    shape("fill", { -7,-14, 7,-14, 6,-11, -6,-11 }, "657047")
    for _, side in ipairs({ -1, 1 }) do
        lg.push()
        lg.scale(side,1)
        shape("fill", { 1,-4, 6,-6, 16,-3, 17,1, 6,5, 1,3 }, "6e7a4a")
        lg.setColor(hex("414e36"))
        lg.polygon("fill", 5,-4.6, 8,-4.4, 6,4, 3,2.8)
        lg.setColor(hex("acb58b"))
        lg.setLineWidth(1)
        lg.line(6,3.5, 16,0)
        wingCross(12,-0.5,1.1)
        lg.pop()
    end
    shape("fill", { -1.4,-16, 1.4,-16, 3,0, 2.5,9, 0,12, -2.5,9, -3,0 }, "626d42")
    lg.setColor(hex("a6c4cf"))
    lg.rectangle("fill",-1.5,-4,3,7)
    lg.setColor(hex(INK))
    lg.rectangle("fill",-1.5,-1,3,1)
    lg.rectangle("fill",-5,9,10,1.6)
    disc(0,10.5,1.6,FIRE.outer)
    lg.pop()
end

-- Assault training: a Kar98k and fixed bayonet across an oak wreath.
local function jaeger()
    local lg = love.graphics
    lg.setColor(hex("657364"))
    lg.ellipse("fill", 23, 23, 14, 17)
    lg.setColor(hex(INK))
    lg.setLineWidth(6)
    lg.ellipse("line", 23, 23, 13, 16)
    lg.setColor(hex("82877d"))
    lg.setLineWidth(3.4)
    lg.ellipse("line", 23, 23, 13, 16)

    -- Two sprays of silver leaves meet at the top.
    for _, side in ipairs({ -1, 1 }) do
        lg.push()
        lg.translate(23, 23)
        lg.scale(side, 1)
        for i = 0, 5 do
            local a = math.pi * (i + 0.5) / 6
            lg.push()
            lg.translate(13 * math.sin(a), 16 * math.cos(a))
            lg.rotate(math.pi / 2 - a)
            lg.scale(1.08, 1.24)
            local leaf = { 0, 4, -3, 1, -1.4, 0, -3, -2, -1.2, -2, 0, -4.5,
                1.2, -2, 3, -2, 1.4, 0, 3, 1 }
            lg.setColor(hex("d9d9c5"))
            lg.polygon("fill", leaf)
            lg.setColor(hex("929989"))
            lg.polygon("fill", 0, 4, 0, -3, 2.6, 1)
            lg.setColor(hex(INK))
            lg.setLineWidth(1)
            lg.polygon("line", leaf)
            lg.pop()
        end
        lg.pop()
    end

    -- The game's weapon picture faces left. Mirror it and fit the bayonet below the muzzle.
    local rifle = rawget(_G, "k98")
    if type(rifle) ~= "userdata" or not rifle.typeOf or not rifle:typeOf("Texture") then
        if not love.filesystem.getInfo("sprites/k98.png") then return end
        rifle = lg.newImage("sprites/k98.png")
    end
    local w, h = rifle:getDimensions()
    lg.push()
    lg.translate(23, 23)
    lg.rotate(math.rad(-48))
    shape("fill", { 10, 0, 19.5, 0, 16, 3, 10, 3 }, "edf2ef")
    -- Keep the stock and barrel distinct from the silver leaves.
    lg.setColor(hex(INK))
    for i = 0, 7 do
        local a = i * math.pi / 4
        lg.draw(rifle, 13 + math.cos(a), -4 + math.sin(a), 0, -32 / w, 8 / h)
    end
    lg.setColor(1, 1, 1, 1)
    lg.draw(rifle, 13, -4, 0, -32 / w, 8 / h)
    lg.pop()
end

-- Build row
local tile, slate, plaster, timber = "a65339", "515d61", "e2cf9f", "583823"
local stone, shade, chalk = "aaa592", "777669", "d4ceba"
local function block(points, colour)
    -- Triangles keep the gaps in broken walls and bent roofs open.
    local lg = love.graphics
    lg.setColor(hex(colour))
    for _, triangle in ipairs(love.math.triangulate(points)) do
        lg.polygon("fill", triangle)
    end
    lg.setColor(hex(INK))
    lg.setLineWidth(LINE)
    lg.setLineJoin("bevel")
    lg.polygon("line", points)
end

local function paint(colour, x, y, w, h)
    love.graphics.setColor(hex(colour))
    love.graphics.rectangle("fill", x, y, w, h)
end

local function stroke(colour, width, ...)
    love.graphics.setColor(hex(colour))
    love.graphics.setLineWidth(width)
    love.graphics.line(...)
end

local function openings(xs, y, w, h)
    for _, x in ipairs(xs) do paint(INK, x, y, w, h) end
end

local function build_road()
    local lg = love.graphics
    lg.setColor(hex("838548"))
    lg.ellipse("fill", 23, 25, 18, 12)
    block({ 20, 12, 25, 12, 31, 19, 26, 25, 35, 36, 29, 40, 18, 40,
        11, 36, 21, 24, 26, 19 }, "c29b62")
    stroke("88653e", 1.8, 16, 37, 23, 25, 28, 19, 23, 13)
    stroke("ecd091", 2, 30, 38, 25, 29)
    for _, x in ipairs({ 10, 35 }) do
        paint(INK, x, 21, 3, 8)
        paint("f3e7c6", x, 22, 3, 3)
    end
end

local function build_trench()
    local lg = love.graphics
    lg.setColor(hex("838548"))
    lg.ellipse("fill", 23, 24, 19, 15)
    block({ 6, 29, 17, 18, 25, 22, 34, 10, 39, 16, 27, 32,
        18, 28, 11, 36 }, "835b39")
    stroke("2e211a", 3.5, 9, 31, 18, 22, 26, 26, 36, 13)
    local function bag(x, y, angle)
        lg.push()
        lg.translate(x, y)
        lg.rotate(math.rad(angle))
        lg.setColor(hex("d0b478"))
        lg.rectangle("fill", -4, -2, 8, 4, 1.5)
        lg.setColor(hex(INK))
        lg.setLineWidth(1.3)
        lg.rectangle("line", -4, -2, 8, 4, 1.5)
        lg.pop()
    end
    bag(9, 22, -45)
    bag(15, 16, -45)
    bag(22, 18, 25)
    bag(29, 14, -52)
    bag(32, 30, -52)
    bag(37, 23, -52)
end

-- A timber gable and a short chimney.
local function build_tinyHouse()
    block({ 28, 10, 32, 10, 32, 21, 28, 21 }, timber)
    block({ 11, 22, 23, 11, 35, 22, 35, 34, 11, 34 }, plaster)
    stroke(timber, 2, 12, 23, 34, 23)
    stroke(timber, 2, 23, 14, 23, 23)
    stroke(timber, 2, 12, 24, 19, 33)
    stroke(timber, 2, 34, 24, 27, 33)
    paint(INK, 19, 24, 8, 10)
    paint("895333", 20.5, 25.5, 5, 8)
    block({ 7, 21, 23, 7, 39, 21, 35, 23, 23, 13, 11, 23 }, tile)
    stroke("de9060", 1, 10, 20, 23, 9)
end

-- The front wing projects past the long wing.
local function build_bigHouse()
    block({ 9, 18, 38, 18, 38, 30, 9, 30 }, "baa67e")
    block({ 8, 19, 14, 10, 32, 10, 40, 19 }, tile)
    paint("db8961", 14, 11, 18, 1)
    openings({ 29, 34 }, 22, 2.5, 5)
    block({ 22, 22, 27, 19, 27, 30, 22, 35 }, "907858")
    block({ 9, 23, 16, 14, 23, 23, 23, 35, 9, 35 }, plaster)
    block({ 6, 24, 15, 12, 21, 12, 28, 20, 24, 25, 16, 17, 10, 25 }, tile)
    paint(INK, 13, 26, 6, 9)
    paint(timber, 14, 27, 4, 8)
end

-- Sawtooth roof, brick stack and a wide shutter.
local function build_workshop()
    block({ 28, 9, 34, 9, 35, 25, 27, 25 }, tile)
    paint(INK, 27, 9, 8, 2)
    block({ 8, 22, 20, 13, 20, 21, 32, 14, 32, 21, 38, 21,
        38, 33, 8, 33 }, "a18a70")
    stroke(INK, 2, 6, 23, 20, 13)
    stroke(INK, 2, 19, 22, 32, 14)
    paint(INK, 12, 23, 16, 10)
    for y = 25, 31, 3 do paint("788687", 14, y, 12, 1.6) end
    paint(INK, 31, 24, 4, 5)
end

local function build_mediumGermanBuilding()
    block({ 11, 15, 35, 15, 35, 35, 11, 35 }, stone)
    block({ 9, 16, 15, 8, 31, 8, 37, 16 }, slate)
    paint("909a99", 15, 9, 16, 1)
    paint(chalk, 12, 17, 22, 1)
    paint(shade, 12, 24, 22, 2)
    openings({ 14, 21, 28 }, 19, 4, 4)
    openings({ 14, 28 }, 27, 4, 5)
    disc(23, 29, 2.8, INK)
    paint(INK, 20, 29, 6, 6)
end

local function build_cityBlock()
    local function house(x, y, w, base, wall, roof)
        block({ x, y, x+w, y, x+w, base, x, base }, wall)
        block({ x-1, y, x+2, y-5, x+w-2, y-5, x+w+1, y }, roof)
        for row = y+3, math.min(y+9, base-4), 6 do
            openings({ x+2, x+w-5 }, row, 3, 3.5)
        end
    end
    house(6, 20, 11, 32, stone, slate)
    house(29, 18, 11, 32, "ba7858", slate)
    house(17, 12, 12, 36, plaster, tile)
    paint(INK, 20, 28, 6, 8)
end

-- A broad slate roof with a classical entrance.
local function build_manor()
    block({ 7, 20, 39, 20, 39, 33, 7, 33 }, "c9b78b")
    block({ 5, 20, 12, 13, 34, 13, 41, 20 }, slate)
    openings({ 9, 33 }, 22, 4, 7)
    block({ 15, 19, 31, 19, 31, 35, 15, 35 }, chalk)
    paint(INK, 17, 21, 12, 13)
    paint(plaster, 22, 21, 2, 13)
    block({ 12, 19, 23, 9, 34, 19 }, plaster)
    disc(23, 15, 1.6, slate)
    stroke(INK, 2, 13, 35, 33, 35)
end

local function rubble(x, y, w, h, colour)
    block({ x, y, x+1, y-h+2, x+w*0.6, y-h, x+w, y-2, x+w-1, y }, colour)
    stroke(chalk, 1, x+2, y-h+3, x+w*0.6, y-h+1)
end

-- A snapped beam among scattered masonry.
local function build_ruins1()
    block({ 10, 17, 16, 19, 15, 16, 34, 28, 31, 32, 10, 21 }, "93623c")
    rubble(6, 30, 9, 6, shade)
    rubble(14, 32, 12, 10, stone)
    rubble(25, 34, 9, 6, tile)
    rubble(32, 30, 8, 7, stone)
end

local function build_ruins2()
    block({ 6, 30, 13, 20, 17, 20, 21, 12, 28, 14, 31, 22, 35, 23,
        40, 30, 35, 33, 11, 33 }, shade)
    rubble(18, 21, 11, 9, stone)
    rubble(12, 28, 10, 8, tile)
    rubble(23, 29, 12, 9, stone)
    rubble(15, 34, 13, 8, "bcb297")
end

-- The town house has lost its roof and right corner.
local function build_achRuins1()
    block({ 11, 34, 11, 12, 16, 12, 17, 8, 22, 10, 22, 14, 27, 12,
        27, 21, 32, 20, 31, 26, 35, 27, 35, 34 }, stone)
    paint(shade, 12, 22, 18, 2)
    openings({ 14, 21 }, 16, 4, 5)
    openings({ 14, 22 }, 26, 4, 8)
    rubble(26, 35, 11, 7, shade)
    rubble(9, 35, 9, 5, tile)
end

local function build_achRuins2()
    block({ 8, 32, 8, 16, 14, 13, 15, 9, 19, 10, 17, 19, 20, 21,
        18, 24, 20, 28 }, "ad8061")
    block({ 26, 28, 29, 24, 27, 20, 31, 20, 31, 14, 38, 17, 38, 32 }, stone)
    stroke(timber, 1.4, 9, 21, 14, 19)
    stroke(shade, 1.5, 32, 23, 37, 25)
    rubble(13, 34, 10, 6, stone)
    rubble(26, 34, 9, 5, shade)
end

-- A broken arcade with one large arch still standing.
local function build_bigRuin()
    block({ 7, 32, 7, 21, 11, 20, 10, 14, 16, 14, 16, 9, 22, 7,
        24, 12, 31, 10, 30, 16, 36, 17, 35, 23, 39, 24, 38, 32 }, "ae7758")
    block({ 15, 33, 15, 24, 18, 19, 23, 17, 28, 19, 31, 24, 31, 33 }, "282721")
    stroke(plaster, 2, 13, 30, 13, 23, 17, 17, 23, 15, 29, 17, 33, 23, 33, 30)
    rubble(9, 34, 11, 6, shade)
    rubble(27, 35, 10, 7, stone)
end

local function build_fortRuined()
    local lg = love.graphics
    lg.setColor(hex("34332c"))
    lg.ellipse("fill", 23, 15, 12, 6)
    lg.setColor(hex(INK))
    lg.setLineWidth(LINE)
    lg.ellipse("line", 23, 15, 12, 6)
    lg.setColor(hex(stone))
    lg.setLineWidth(2)
    lg.ellipse("line", 23, 15, 10, 4)
    block({ 11, 14, 16, 16, 18, 20, 23, 21, 24, 17, 29, 17, 30, 12,
        35, 13, 35, 30, 37, 33, 30, 36, 16, 36, 9, 33, 11, 30 }, stone)
    lg.setColor(hex(shade))
    lg.polygon("fill", 30, 18, 34, 15, 34, 32, 29, 35)
    stroke(chalk, 1.5, 13, 18, 13, 29)
    stroke("59594e", 1.5, 11, 30, 18, 32, 28, 32, 35, 30)
    openings({ 17, 26 }, 23, 3, 6)
end

local function build_oldWall()
    block({ 5, 18, 12, 18, 13, 15, 21, 15, 21, 18, 30, 18, 30, 16,
        37, 16, 37, 19, 41, 19, 40, 30, 6, 30 }, stone)
    paint(shade, 7, 26, 32, 3)
    stroke(INK, 1.3, 6, 21, 40, 21)
    stroke(INK, 1.3, 6, 25.5, 40, 25.5)
    for x = 11, 35, 8 do
        stroke(INK, 1.2, x, 18, x, 21)
        stroke(INK, 1.2, x, 26, x, 30)
    end
    for x = 15, 31, 8 do stroke(INK, 1.2, x, 21, x, 26) end
    paint(chalk, 14, 16, 6, 1)
end

-- The Iron Cross (owner, 2026-12-20: the 29th's spirit button "into the iron cross"): a cross
-- pattée, black with a silver rim and a dark edge, on the game's round button. Each arm narrows
-- to the middle and flares to a straight end; r = the arm's length from the middle.
local function crossPattee(r, nearHalf, farHalf)
    local pts = {}
    for k = 0, 3 do
        local a = k * math.pi / 2
        local function at(along, across)
            pts[#pts + 1] = 23 + math.cos(a) * along - math.sin(a) * across
            pts[#pts + 1] = 23 + math.sin(a) * along + math.cos(a) * across
        end
        at(nearHalf, -nearHalf)
        at(r, -farHalf)
        at(r, farHalf)
    end
    return pts
end

-- filled arm by arm and the middle square (a fill must be convex), then outlined whole
local function fillCross(pts, colour, edge)
    local lg = love.graphics
    lg.setColor(hex(colour))
    local middle = {}
    for k = 0, 3 do
        local i = k * 6
        lg.polygon("fill", pts[i + 1], pts[i + 2], pts[i + 3], pts[i + 4], pts[i + 5], pts[i + 6],
            pts[(i + 6) % 24 + 1], pts[(i + 6) % 24 + 2])
        middle[#middle + 1], middle[#middle + 2] = pts[i + 1], pts[i + 2]
    end
    lg.polygon("fill", middle)
    if edge then
        lg.setColor(hex(edge))
        lg.setLineWidth(LINE)
        lg.setLineJoin("miter")
        lg.polygon("line", pts)
    end
end

local function eisernesKreuz()
    fillCross(crossPattee(16.5, 3.6, 9.2), "c9cbc4", INK) -- the silver rim
    fillCross(crossPattee(14.2, 2.4, 7.4), "1b1b1d")      -- the black cross
    local lg = love.graphics
    lg.setColor(hex("4a4b4f"))                                -- a little light on the upper arms
    lg.setLineWidth(0.7)
    lg.line(20.6, 10.4, 22.2, 19.6)
    lg.line(10.4, 20.6, 19.6, 22.2)
end

G.ICON_KIT.ironCross = eisernesKreuz -- (script_hudIcons.lua)
function G.ICON_KIT.plainCross() -- two flat colours, no ink round it
    fillCross(crossPattee(22, 4.6, 12.2), "d6d8d0")
    fillCross(crossPattee(20.4, 3.6, 10.8), "161618")
end

local LIST = {
    eisernesKreuz = eisernesKreuz,
    build_ruins1 = build_ruins1, build_ruins2 = build_ruins2, build_achRuins1 = build_achRuins1,
    build_achRuins2 = build_achRuins2, build_bigRuin = build_bigRuin,
    build_fortRuined = build_fortRuined, build_oldWall = build_oldWall,
    build_road = build_road, build_trench = build_trench, build_tinyHouse = build_tinyHouse,
    build_bigHouse = build_bigHouse, build_workshop = build_workshop,
    build_mediumGermanBuilding = build_mediumGermanBuilding, build_cityBlock = build_cityBlock,
    build_manor = build_manor,
    jaeger = jaeger,
    kubel = kubel, pak38 = pak38, puma = puma, zb60 = zb60, flak38 = flak38, opel = opel, sdkfz251 = sdkfz251,
    nebelwerfer = nebelwerfer, leFH18 = leFH18, sdkfz222 = sdkfz222, flakPanzer = flakPanzer,
    storch = storch, smoke = smoke, airburst = airburst, mortar = mortar, precision = precision,
    nebelSalvo = nebelSalvo, v1 = v1, fw190 = fw190, goliath = goliath, leFHStrike = leFHStrike,
    faustDrop = faustDrop, lagebericht = lagebericht, me262 = me262, stuka = stuka,
}
for name, fn in pairs(LIST) do G.addIconDrawing(name, fn) end

local function feldwebel()
    local lg = love.graphics
    local ink, skin = "241f1b", "ffcc99"

    -- Open smock and silver-edged collar.
    shape("fill", { 5,32, 15,26, 26,29, 36,34, 37,37, 30,42,
        22,43, 15,42, 9,38 }, "636536", ink)
    lg.setColor(hex("393f27"))
    lg.polygon("fill", 6,32, 11,30, 14,34, 9,36)
    lg.polygon("fill", 29,35, 34,34, 36,37, 31,41)
    shape("fill", { 14,24, 26,28, 27,41, 23,43, 15,34 }, skin, ink)
    lg.setColor(hex("ae754e"))
    lg.polygon("fill", 16,27, 26,31, 26,37, 19,33)
    shape("fill", { 10,28, 15,26, 21,37, 20,42, 14,37 }, "485246", ink)
    shape("fill", { 26,35, 31,32, 33,37, 28,41 }, "485246", ink)
    stroke("ceceb9", 1.3, 12,29, 15,34, 18,37)
    stroke("ceceb9", 1.3, 31,35, 29,38)

    -- A broad cheek tapering to a blunt, stubbled chin.
    shape("fill", { 13,14, 30,12, 33,17, 32,22, 32,30, 30,34,
        24,34, 17,29, 13,23 }, skin, ink)
    lg.setColor(hex("bd8257"))
    lg.polygon("fill", 15,16, 32,15, 32,19, 21,19, 17,24)
    lg.setColor(hex("ab8565"))
    lg.polygon("fill", 17,25, 23,27, 31,27, 31,30, 29.5,33, 24,33, 18,29)
    stroke(ink, 3, 13,16, 17,18, 17,24)
    disc(14,23,3,skin,ink)
    stroke("a16240", 1.3, 13,22, 15,22, 15,24)

    -- The brow drops into the nose. A scar crosses the near cheek.
    stroke(ink, 2, 20,18, 27,20)
    stroke(ink, 1.35, 21,21, 26,20)
    stroke(ink, 1.8, 30,20, 33,19)
    stroke("ad623e", 1.2, 22,21, 20,25)
    lg.setColor(hex(skin))
    lg.polygon("fill", 28,20, 30,20, 34,23, 34,25, 27,25)
    stroke(ink, 1.6, 30,20, 33.5,23, 33.5,25, 28,25, 27,24)
    stroke(ink, 1.8, 21,29, 24,28, 31,28, 38,30)
    paint("ff6600", 37,29, 2,2)
    stroke("644b3a", 1, 25,30, 25,32)
    stroke("644b3a", 1, 28,30, 28,32)

    -- M43 cap, short peak and edelweiss on the left fold.
    shape("fill", { 10,18, 11,10, 17,6, 26,4, 32,7, 33,13,
        26,15, 16,18 }, "68746b")
    stroke("a1ad99", 1.1, 13,10, 18,7.5, 26,5.5)
    stroke("354138", 1.5, 11,12, 18,12, 23,14)
    shape("fill", { 20,14, 32,12, 39,15, 36,17, 21,16 }, "3f4a44")
    disc(15.5,13.5,3.5,"354138")
    lg.setColor(hex("f5f3dc"))
    for i = 0,5 do
        local a = i * math.pi / 3
        lg.circle("fill", 15.5 + 1.7*math.cos(a), 13.5 + 1.7*math.sin(a), 1, 12)
    end
    disc(15.5,13.5,1,"e5b446")
end
G.addIconDrawing("feldwebel", feldwebel)

return G
