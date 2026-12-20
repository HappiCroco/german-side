-- Hover card overlays for faceBase2. Draw eyes, nose and mouth underneath.
-- The overlay supplies cropped hair, so omit the full hair sprite.
-- Drawn at 4x, halved twice, composited at 75 x 63.
germanSide = germanSide or {}
local g = love.graphics
local ink = 0x000000

local function colour(c, alpha)
    g.setColor(math.floor(c / 65536) / 255, math.floor(c / 256) % 256 / 255, c % 256 / 255, alpha or 1)
end

local function line(c, width, ...)
    colour(c)
    g.setLineWidth(width)
    g.line(...)
end

local function patch(c, ...)
    colour(c)
    g.polygon("fill", ...)
end

local function stud(x, y, c, r)
    colour(ink)
    g.circle("fill", x, y, r + 0.5)
    colour(c)
    g.circle("fill", x-0.2, y-0.25, r)
end

-- Fan the bent panels from an interior point.
local function fillPanel(c, x, y, p)
    colour(c)
    local a, b = p[#p-1], p[#p]
    for i = 1, #p, 2 do
        g.polygon("fill", x, y, a, b, p[i], p[i+1])
        a, b = p[i], p[i+1]
    end
end

local function panel(c, x, y, p, width)
    fillPanel(c, x, y, p)
    colour(ink)
    g.setLineWidth(width or 1.35)
    g.polygon("line", p)
end

-- Each half is measured outwards from the centre of the throat.
local function sides(draw)
    for side = -1, 1, 2 do
        draw(function(d) return 37.5 + side*d end, side == -1 and 2 or 74, side)
    end
end

-- Cloth, fold, light, collar.
local grey = { 0x505653, 0x303634, 0x878b80, 0x1c302a }
local slate = { 0x272a2c, 0x15181b, 0x646869, 0x101414 }
local brown = { 0x624b38, 0x392f29, 0x987858, 0x49392e }
local olive = { 0x69714c, 0x393f2c, 0xa1ab83, 0x41482f }
local blue = { 0x405c6c, 0x243844, 0x7796a1, 0x24353f }
local police = { 0x395945, 0x1c342b, 0x799581, 0x142923 }
local sand = { 0xb49a61, 0x66512f, 0xdec489, 0x494529 }
local jump = { 0x80804f, 0x414329, 0xb3ae77, 0x363e24 }
local raid = { 0x73603e, 0x352e21, 0xaf996a, 0x24291c }
local silver = 0xc5c6b7

local function shoulders(p)
    colour(p[1])
    g.rectangle("fill", 2,54, 72,8)
    sides(function(x, outer, side)
        patch(p[1], outer,51, x(18),46, x(14),56, outer,56)
        patch(p[2], x(30),52, x(25),50, x(22),62, x(26),62)
        line(ink, 1.5, outer,51, x(18),46)
        line(ink, 1.3, x(29),53, x(27),57, x(26),62)
        line(side == -1 and p[3] or p[2], 1.2, x(35),54, x(31),53)
        line(p[2], 1.3, x(34),62, x(31),57)
    end)
    patch(0x171917, 27,54, 48,54, 41,62, 34,62)
    line(ink, 1.2, 28,52, 32,54.5, 43,54.5, 47,52)
    line(0x434438, 1.3, 31,55, 37,59, 43,56)
    line(ink, 1.2, 37,59, 37,62)
end

local function armband()
    patch(0xa71915, 2,55, 9,58, 10,62, 2,62)
    line(ink, 1.3, 2,55, 9,58, 10,62)
    line(0xf4422c, 1.5, 3,57, 7,59)
end

local function tunic(p, lapels, trim)
    shoulders(p)
    if lapels then
        patch(p == brown and 0xeee4cb or 0x888975, 25,54, 50,54, 41,62, 34,62)
        panel(0x211f1b, 37.5,58, {34,55, 41,55, 39,59, 40,61.5, 35,61.5, 36,59}, 1)
    end
    sides(function(x)
        if trim then
            panel(p[2], x(25),49, {x(31),50, x(19),45, x(17),49, x(29),53}, 1.1)
            line(trim, 1.25, x(29),50.5, x(21),47.5)
        end
        if lapels then
            panel(p[1], x(14),56, {x(23),48, x(19),53, x(23),55, x(9),61.4,
                x(3),61.4, x(13),47})
            line(p[3], 1, x(20),55, x(9),60)
        end
        panel(p[4], x(15),51, {x(16),43, x(23),46, x(14),57, x(4),60,
            x(10),54, x(15),49})
        line(p[3], 1, x(17),45, x(21),46.5, x(14),55)
        if trim then
            for d = 0, 2, 2 do
                line(trim, 1.1, x(16-d),50, x(13-d),54)
            end
        end
    end)
end

-- Angular splinter print across the chest and turned-up collar.
local function smock(p, green, rust, sleeves)
    shoulders(sleeves or p)
    sides(function(x, outer, side)
        patch(p[1], x(26),51, x(9),51, x(3),62, x(25),62)
        if green then
            if not sleeves then
                patch(side == -1 and green or rust, outer,55, x(31),53, x(29),58, outer,60)
                patch(side == -1 and rust or green, x(32),58, x(27),56, x(28),62, x(34),62)
            end
            patch(green, x(24),52, x(16),53, x(11),62, x(20),62)
            patch(rust, x(25),57, x(19),56, x(21),60, x(25),62)
            patch(rust, x(13),58, x(6),55, x(5),62, x(9),62)
        end
        line(ink, 1.3, x(27),51, x(25),56, x(25),62)
        line(p[2], 1.6, x(23),61, x(19),58, x(14),57)
        panel(p[1], x(19),52, {x(16),43.5, x(23),45, x(28),49, x(27),54,
            x(20),56, x(6),61, x(12),54, x(16),50})
        if green then
            patch(green, x(22),46, x(27),49, x(24),54, x(19),51)
            patch(rust, x(17),46, x(21),49, x(16),55, x(14),54)
            line(p[2], 0.9, x(23),48, x(22),51)
            line(p[2], 0.9, x(20),48, x(19),51)
        end
        line(p[3], 1.2, x(25),48.5, x(22),46.5, x(17),45.5)
        line(p[2], 1.7, x(25),52, x(21),54, x(14),56)
        panel(p[4], x(14),53, {x(16),44, x(19),51, x(10),58, x(3),61,
            x(9),55, x(15),50}, 1.15)
    end)
end

-- The front lip and neck guard are one rolled edge. The very top of
-- the crown is cropped by the portrait so the sides can stand upright.
local function helmet(p, net)
    colour(0x24170e, 0.22)
    g.polygon("fill", 19,19, 56,20, 53,25, 45,24, 30,23, 22,25)
    -- Stop the rear skirt at the ear outlines on faceBase2. Only the
    -- front lip overlaps the ears, leaving the original pixels visible.
    panel(p[2], 15,28, {12.5,29.5, 16.5,24, 16.5,30, 13,30}, 1.1)
    panel(p[2], 60,28, {58.5,23, 62,30, 58.5,30}, 1.1)
    local crown = {12.5,29.5, 15,23, 16.5,19, 16.8,12.5, 17.6,9, 19,6.5,
        21.5,4, 25,2, 49,2, 53,3.7, 56,6, 57.7,9, 58.4,13, 58.6,19,
        59.5,22.5, 61,26, 62,30}
    local face = {54,21, 27,20, 15,23, unpack(crown, 5, #crown-4)}
    fillPanel(p[1], 37,14, face)
    patch(p[1], 12.5,29.5, 15,22, 17,18, 28,19, 22,22.5)
    patch(p[1], 52,20, 58,18, 62,30, 57,23)
    -- Soft reflection across the front, with the temples left in shade.
    for i = 0, 10 do
        colour(p[4], 0.047)
        g.ellipse("fill", 36+i*0.25, 10, 17-i*1.25, 8-i*0.48)
    end
    colour(p[5], 0.32)
    g.setLineWidth(1)
    g.line(18,15, 18.5,11, 20,7.5, 23,5, 27,3.5)
    g.line(34,16, 40,16, 44,16.3)
    line(p[3], 1.6, 56,10, 57,15, 57,19)
    line(p[2], 1, 18.7,11, 18.5,13)
    for _, x in ipairs({25,55}) do
        colour(p[2])
        g.circle("fill", x, 14, 1.4)
        colour(p[4])
        g.circle("fill", x-0.2, 13.7, 0.95)
    end
    if net then
        sides(function(x)
            line(0x141710, 1.2, x(19),11, x(14),15, x(8),18)
            line(0x141710, 1.2, x(14),6, x(9),11, x(3),15, x(-3),18)
            line(0x141710, 1.2, x(7),3.5, x(2),9, x(-5),14, x(-12),18)
            line(0x141710, 1.2, x(-2),3.5, x(-7),9, x(-13),14, x(-20),19)
            line(0x141710, 1.2, x(-12),5.5, x(-16),10, x(-20),13)
        end)
        line(0x494a32, 1.7, 17,15, 26,13, 38,12, 49,13, 58,15)
    end
    line(p[3], 1.6, 16,25, 21,21.5, 25,19.5, 30,19, 53,20, 57,21)
    line(p[4], 0.9, 14,27, 20,22.5, 24,20.5, 28,19.7, 46,20.2)
    line(ink, 1.45, unpack(crown))
    line(ink, 1.3, 12.5,29.5, 19,24, 23,21.5, 27,20.4, 33,20.3,
        51,21, 55,21.4, 57.5,22.5, 59.5,25, 62,30)
end

local function wehr()
    tunic(grey, false, 0xb9bba9)
    helmet({0x484948, 0x202121, 0x343534, 0x95928e, 0xbfbab2})
end

local function officer()
    tunic(slate, true, silver)
    panel(0x292c2e, 37.5,12, {16,17, 11,12, 12,9.5, 17,8, 24,5.5, 32,3, 37.5,2.4,
        43,3, 51,5.5, 58,8, 63,9.5, 64,12, 59,17, 54,20, 21,20})
    line(0x92958e, 1, 13,10.5, 19,9, 26,6.5, 33,4.3, 37.5,4, 42,4.3, 49,6.5, 56,9, 62,10.5)
    panel(0x101113, 37.5,16, {16,14, 25,12, 37.5,11, 50,12, 59,14, 57,20, 18,20})
    line(silver, 1.3, 18,15, 26,17, 37.5,17.5, 49,17, 57,15)
    line(silver, 1.35, 31,7, 36,8, 37.5,9.5, 39,8, 44,7)
    stud(37.5,14,silver,1.6)
    panel(0x0c0e0e, 37.5,19.5, {17,18, 28,18, 47,18, 58,18, 55,20, 46,21, 29,21, 20,20})
    line(0x585c5b, 1, 21,19.4, 30,19, 44,19)
end

local function volksCoat()
    tunic(brown, true)
    armband()
    -- Pointed shirt collar and a wine-coloured silk tie.
    sides(function(x)
        panel(0xeee2ca, x(5),56, {x(10),51, x(7),54, x(1),55,
            x(5),60, x(9),55}, 1)
    end)
    panel(0x682925, 37.5,57, {34.5,55, 40.5,55, 39,58, 40,61.5,
        35,61.5, 36,58}, 1)
    line(0xb47854, 1, 36,56, 38,56)
end

local function volks()
    volksCoat()
    -- Tapered felt crown with a centre dent and two pinches.
    panel(0x595653, 36,10, {18,19, 20,6, 22,3, 25,2, 33,3, 41,2,
        49,2, 52,4, 56,15})
    patch(0x77736b, 20,14, 22,5, 25,3, 33,4, 37,10)
    patch(0x484540, 22,10, 24,5, 29,5, 35,9, 28,8)
    patch(0x373533, 38,9, 43,4, 49,3, 51,6, 48,9)
    line(0x928d82, 1, 21,13, 22,7, 24,4)
    -- Ribbon follows the crown. The brim turns down at the front,
    -- revealing its dark underside behind the right temple.
    panel(0x262423, 37,13, {19,14, 31,11, 43,9, 54,9, 56,14,
        40,15, 18,20}, 1)
    panel(0x282624, 59,15, {53,14, 61,11, 65,12, 63,16, 56,20, 55,17}, 1.1)
    panel(0x65615b, 36,16, {10,23, 14,20, 22,17, 33,14, 45,12, 56,11,
        62,10.5, 65,12, 57,14, 47,16, 36,19, 25,21, 16,23, 11,24})
    line(0x979084, 1.1, 13,22, 22,18.5, 34,15.5, 47,13.5, 58,12)
    colour(0x281c15, 0.2)
    g.polygon("fill", 19,21, 55,14, 55,19, 36,23, 20,25)
end

local function volksCap()
    volksCoat()
    -- Soft grey wool with a folded flap and two metal buttons.
    panel(0x585958, 37,12, {17,18, 17,12, 20,8, 27,5, 35,2.5,
        43,2.4, 50,4, 55,7, 58,12, 57,20, 20,21})
    patch(0x747573, 19,12, 23,8, 31,5, 38,4, 31,8)
    patch(0x38393a, 43,3.5, 51,5.5, 56,10, 57,17, 48,14)
    line(0x303132, 1.2, 21,12, 29,9, 33,6)
    panel(0x48494a, 38,13, {17,14, 25,12, 31,10, 35,6, 41,6, 45,10,
        53,12, 58,12, 58,18, 57,23, 53,25, 50,21, 25,21,
        22,25, 18,23, 17,19}, 1.1)
    line(0x848482, 1, 19,15, 27,13, 32,11, 35.5,7.5)
    line(0x292a2b, 1, 41,7, 42,16)
    stud(38,9.5,0xb4ad94,1)
    stud(38,14,0x898d7d,0.9)
    colour(0x241b14, 0.22)
    g.polygon("fill", 20,20, 55,20, 53,26, 45,24, 30,24, 22,26)
    panel(0x292a2c, 38,19.5, {18,22, 24,19, 32,17.7, 43,17.5, 51,18.5,
        57,22, 54,23.5, 50,21, 44,20.8, 32,21, 25,21.2, 21,23.5}, 1.2)
    line(0x676768, 1, 22,21.5, 29,19.7, 37,19)
end

local function vg()
    tunic(olive, false)
    sides(function(x)
        line(ink, 3.5, x(24),49, x(20),62)
        line(0x494433, 1.6, x(24),49, x(20),62)
    end)
    helmet({0x20221f, 0x101110, 0x191b19, 0x555750, 0x848579})
end

local function luft()
    smock({0x98703d, 0x4c351f, 0xc8a466, 0x323b2a}, 0x425733, 0x65371e, blue)
    -- Soft blue-grey field cap with a short stitched peak.
    panel(0x344258, 37,12, {16,15, 15,10, 18,7, 26,5, 35,2.5, 45,2.8,
        53,5, 58,9, 57,18, 53,21, 20,20})
    patch(0x222c40, 44,4, 52,5.5, 57,9, 56,16, 49,13)
    patch(0x45566c, 17,10, 26,6, 36,4, 32,7, 20,11)
    line(0x1a2435, 1.2, 18,10, 23,10, 29,9)
    panel(0x29354a, 37,15, {17,12, 25,14, 37,13, 48,12, 57,10,
        57,20, 52,22, 23,21, 18,20}, 1.1)
    line(0x53627a, 1, 19,14, 25,15.5, 32,15)
    line(0xa1a6aa, 1.1, 32,8, 36,9, 38,10.5, 40,9, 45,7)
    stud(38,14.5,0x93989b,1)
    panel(0x1c2432, 38,19, {19,19, 25,17, 34,16.5, 44,16.5, 53,18,
        56,20, 50,21, 29,21, 22,20.5})
    line(0x414e62, 1, 23,19, 31,18, 43,18)
end

local function feld()
    tunic(police, true, silver)
    armband()
    -- The gorget hangs below the crop. Its chain falls outside the collar tabs.
    sides(function(x)
        line(ink, 3.4, x(23),47, x(20),55, x(18.5),62)
        line(0x83867e, 1.1, x(23),47, x(20),55, x(18.5),62)
        for i = 0, 4 do
            local d = i < 3 and 22.6-i*1.1 or 20-(i-2)*0.65
            local y = 48+i*3
            line(silver, 1.35, x(d+1),y+0.4, x(d-1),y-0.4)
        end
    end)
    helmet({0x514e42, 0x24231e, 0x38362d, 0xa79e83, 0xcfc3a6})
end

local function jager()
    smock(sand)
    panel(0x29292a, 37,12, {17,18, 15,10, 19,7, 31,3, 42,2.4, 54,4, 58,8,
        57,19, 53,23, 22,21})
    patch(0x3d3d3c, 17,10, 23,6.5, 34,4, 30,7, 21,11)
    patch(0x171719, 44,3.5, 53,5, 57,8, 56,15, 49,12)
    panel(0x222224, 37,16, {17,11, 26,14, 34,13, 42,11, 50,11, 57,9,
        57,20, 53,22, 21,21}, 1.2)
    line(0x414140, 1, 19,13, 26,15.5, 33,14.5)
    stud(37.5,14.5,silver,0.9)
    panel(0x19191a, 38,19, {17,20, 25,17, 43,16, 56,18, 61,21,
        55,22, 45,20, 28,20, 20,22})
    line(0x444446, 1, 22,19.5, 29,18.3, 41,17.6)
end

local function fj()
    smock(jump, 0x415c2c, 0x75432e)
    -- The jump helmet ends at the temples, without a visor or skirt.
    panel(0x424c32, 37,11, {17,24, 17,15, 18,10, 20,7, 24,4.5, 30,2.8, 37.5,2.3,
        45,2.8, 51,4.5, 55,7, 57,10, 58,15, 58,24, 54,25, 51,20, 24,20, 21,25})
    for i = 0, 11 do
        colour(0x899263, 0.055)
        g.ellipse("fill", 36-i*0.62, 12-i*0.35, 17-i*1.15, 8.5-i*0.55)
    end
    line(0x808560, 1, 22,9, 26,6.5, 31,5)
    for _, x in ipairs({20,55}) do stud(x,16,0x676e53,0.7) end
    line(0x29301e, 2, 18,23, 22,19, 32,18.5, 43,18.5, 53,19, 57,23)
    line(ink, 1.3, 17,24, 22,20, 53,20, 58,24)
end

local function brand()
    smock(raid, 0x303621, 0x51331d)
    helmet({0x252c22, 0x0e130e, 0x171e18, 0x666d50, 0x8b8c71}, true)
end

local function sarge()
    smock(sand)
    sides(function(x)
        line(ink, 3, x(12),53, x(2),58)
        line(0xb83020, 1, x(12),53, x(2),58)
    end)
    local cross = {35.5,54, 39.5,54, 39,56.5, 41.5,56, 41.5,60, 39,59.5,
        39.5,61.5, 35.5,61.5, 36,59.5, 33.5,60, 33.5,56, 36,56.5}
    panel(ink, 37.5,58, cross)
    colour(0xe2e1d5)
    g.setLineWidth(0.95)
    g.polygon("line", cross)

    panel(0x636553, 37,12, {18,16, 21,9, 29,4, 36,2.3, 46,2.5, 54,6,
        56,17, 53,20, 22,19})
    patch(0x383b30, 23,10, 32,5.5, 42,3.5, 49,5, 37,6)
    patch(0x505140, 47,5, 53,6.5, 55,13, 48,12)
    panel(0x444a3c, 37,15, {18,12, 30,14, 40,13, 55,7, 57,17, 51,18,
        35,19, 19,21})
    line(0x71735d, 1.1, 20,14, 30,16, 40,14.5, 50,10.5)
    line(silver, 1.25, 38,8, 42,9, 43,10, 44,8.5, 48,7)
    stud(43,14.5,silver,1.1)
end

local DRAW = {
    wehr = wehr, officer = officer, volks = volks, vg = vg, luft = luft,
    volksCap = volksCap,
    feld = feld, jager = jager, fj = fj, brand = brand, sarge = sarge,
}

-- Hair tucked under the brim, tapering in front of each ear. The ordinary
-- hair sprites can stick out above the crown or stop short of the temples.
local function temples(look)
    local civilian = look == "volks" or look == "volksCap"
    local dark = civilian and 0x403831 or 0x30241c
    local light = civilian and 0x8c8171 or 0x65503a
    sides(function(x, _, side)
        local length = civilian and 29 or 27
        patch(dark, x(18.5),16, x(14),16, x(14.7),23, x(16),length,
            x(17.5),24, x(18.5),22)
        line(0x1b1714, 1, x(18.5),17, x(18.5),22, x(16.8),25, x(16),length)
        line(light, 0.9, x(17.5),20, x(17),23, x(16),25)
        if look == "volks" and side == 1 then
            patch(dark, 48,14, 56,13, 56,21, 53,25, 52,21)
            line(light, 1, 50,16, 53,19, 54,22)
            line(0x211d19, 1, 53,16, 55,19, 55,22)
        end
    end)
end

local function draw(look)
    temples(look)
    DRAW[look]()
    g.setColor(1, 1, 1, 1)
    g.setLineWidth(1)
end

germanSide.CARDS = {
    looks = { "wehr", "officer", "volks", "volksCap",
        "vg", "luft", "feld", "jager", "fj", "brand", "sarge" },
    draw = draw,
}
