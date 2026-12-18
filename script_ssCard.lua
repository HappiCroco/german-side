-- Transparent overlay for faceBase2. Omit hair for all three portraits.
-- For variant 3, draw the regular eyes, nose and mouth before the overlay.
-- Render at 4x, halve twice with linear filtering, then composite at 75 x 63.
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

-- Each panel fans out from a point inside it, including the bent brim.
local function panel(c, x, y, p, alpha)
    colour(c, alpha)
    local a, b = p[#p-1], p[#p]
    for i = 1, #p, 2 do
        g.polygon("fill", x, y, a, b, p[i], p[i+1])
        a, b = p[i], p[i+1]
    end
end

local function edge(p, width)
    colour(ink)
    g.setLineWidth(width or 1.5)
    g.polygon("line", p)
end

local autumn = { 0x95633a, 0x402f21, 0x754126, 0xd4994c }
local steel = { 0x3c302e, 0x191515, 0x302625, 0x80695a }

-- Lobed patches with smaller islands of the ground colour.
local function oak(p, x, y, s, flip, alpha)
    local dx = s * flip
    colour(p[2], alpha)
    g.ellipse("fill", x, y, 4.6*s, 2.3*s)
    g.circle("fill", x-2.4*dx, y-1.5*s, 1.9*s)
    g.circle("fill", x+2.8*dx, y+1.4*s, 1.8*s)
    colour(p[3], alpha)
    g.circle("fill", x+dx, y-s, 2.2*s)
    g.circle("fill", x+3.5*dx, y-1.8*s, 1.4*s)
    g.circle("fill", x-1.2*dx, y+1.3*s, 1.7*s)
    colour(p[4], alpha)
    g.circle("fill", x+2*dx, y-1.4*s, 0.9*s)
    g.circle("fill", x-3*dx, y+0.6*s, 0.8*s)
    colour(p[1], alpha)
    g.circle("fill", x+0.1*dx, y+0.6*s, 0.7*s)
end

local function smock()
    local p = autumn
    -- Gathered shoulders and an open neck, with the lining in shade.
    colour(p[1])
    g.rectangle("fill", 2,54, 72,8)
    g.polygon("fill", 2,51, 13,53, 21,55, 2,56)
    g.polygon("fill", 54,55, 63,53, 74,51, 74,56)
    oak(p, 7, 57, 1, 1)
    oak(p, 16, 59, 0.9, -1)
    oak(p, 26, 58, 1.1, 1)
    oak(p, 49, 58, 1, -1)
    oak(p, 59, 59, 0.9, 1)
    oak(p, 69, 57, 1, -1)
    colour(0x171914)
    g.polygon("fill", 27,56, 48,56, 39,62, 36,62)
    for _, side in ipairs({ -1, 1 }) do
        local function x(d) return 37.5 + side*d end
        line(ink, 1.4, x(35.5),51, x(26),53, x(23),57, x(22),62)
        local collar = { x(16),44, x(22),45, x(27),48, x(28),52,
            x(25),55, x(16),58, x(5),61.5, x(10),56, x(16),52 }
        panel(p[1], x(20),54, collar)
        oak(p, x(21),50, 1, side)
        line(p[4], 1.1, x(25),49, x(22),47, x(17),46)
        line(p[2], 2, x(26),52, x(22),54, x(14),57)
        edge(collar, 1.35)
        local lining = { x(16),44, x(15),50, x(8),55, x(2),60,
            x(9),58, x(19),51 }
        panel(0x505943, x(13),54, lining)
        edge(lining, 1.2)
        line(ink, 1.3, x(4),59, x(3),62)
    end
end

local function shadow()
    -- Shade the entire head, including the ears and the exposed neck.
    panel(0x050506, 37,32, { 17,22, 58.5,22, 58,33, 56,35, 53.5,35,
        53.5,57.5, 50,57, 46,56, 41,60.5, 29.5,60.5, 25,57, 20.5,55,
        21.5,46, 21.5,35.5, 18.5,35, 16.5,30 }, 0.88)
    -- Overlapping washes let a little light reach the chin.
    colour(ink, 0.32)
    g.polygon("fill", 21,24, 54,24, 52,43, 47,51, 42,55, 32,55, 26,49, 23,42)
    for i = 0, 8 do
        local y = 30 + i * 2.3
        colour(ink, 0.22)
        g.polygon("fill", 19,22, 56,22, 54-i*0.8,y-4, 44,y, 37,y+1,
            30,y, 21+i*0.8,y-4)
    end
    colour(ink, 0.65)
    g.polygon("fill", 17,23, 58,23, 57,28, 48,31, 37,33, 26,31, 18,28)
end

local function helmet()
    local p = steel
    -- The neck guard flares below the short visor on either side.
    for _, side in ipairs({ -1, 1 }) do
        local function x(d) return 37.5 + side*d end
        local skirt = { x(21),15, x(22),22, x(24.5),29, x(24),30,
            x(18),31, x(16.5),30.5, x(15),25, x(11),21 }
        panel(p[3], x(19),25, skirt)
        line(p[2], 3.5, x(18),21, x(18),26, x(21),30)
        line(p[4], 1, x(21),23, x(22.5),28)
        line(ink, 1.5, x(22),22, x(24.5),29, x(24),30,
            x(18),31, x(16.5),30.5, x(15),25)
    end
    local dome = { 15.6,22, 16,16, 16.9,12, 18.6,8.8, 21,6.3, 24,4.5,
        28,3.2, 33,2.6, 37.5,2.5, 42,2.6, 47,3.2, 51,4.5, 54,6.3,
        56.4,8.8, 58.1,12, 59,16, 59.4,22, 54,24, 21,24 }
    panel(p[1], 37.5,15, dome)
    -- Broad, overlapping washes catch the light on the upper left.
    for i = 0, 11 do
        colour(0x917464, 0.055)
        g.ellipse("fill", 36-i*0.62, 13-i*0.35, 19-i*1.23, 10-i*0.68)
    end
    colour(0xb49a82, 0.38)
    g.setLineWidth(1.1)
    g.line(21,10, 23,8, 26,6.5, 29,5.6, 32,5.1)
    for _, x in ipairs({ 20, 55 }) do
        colour(0x211a19)
        g.circle("fill", x, 17, 1.1)
        colour(p[4])
        g.circle("fill", x-0.2, 16.6, 0.65)
    end
    colour(ink)
    g.setLineWidth(1.4)
    g.line(unpack(dome, 1, #dome-4))
    local visor = { 18,23, 23,21, 32,20.5, 43,20.5, 52,21, 57,23,
        53,25.5, 48,24.5, 27,24.5, 22,25.5 }
    panel(p[2], 37.5,22, visor)
    line(p[3], 1.5, 18,23, 25,22, 37,21.6, 49,22, 57,23)
    line(p[4], 0.9, 21,22.8, 28,21.9, 40,21.7)
    line(ink, 1.5, 17,23, 22,25.5, 28,24.5, 47,24.5, 53,25.5, 58,23)
end

local function officerJacket(visibleFace)
    colour(0x17181a)
    if visibleFace then
        g.rectangle("fill", 2,60, 72,2)
        g.polygon("fill", 29,56, 46,56, 40,62, 35,62)
    else
        g.rectangle("fill", 2,54, 72,8)
    end
    for _, side in ipairs({ -1, 1 }) do
        local function x(d) return 37.5 + side*d end
        local outer = side == 1 and 74 or 2
        local shoulder = { outer,51, x(22),47, x(16),45, x(9),54,
            x(3),62, outer,62 }
        panel(0x202125, x(20),55, shoulder)
        line(ink, 1.5, outer,51, x(22),47, x(16),45)
        line(0x48494b, 1.1, x(33),52, x(23),49)
        line(ink, 1.1, x(29),53, x(27),57, x(26),62)
        local lapel = { x(22),49, x(18),53, x(22),55, x(7),62, x(2),62, x(14),48 }
        panel(0x313236, x(14),55, lapel)
        edge(lapel, 1.2)
        local collar = { x(16),43, x(21),46, x(13),57, x(4),59, x(12),51 }
        panel(0x101113, x(14),52, collar)
        edge(collar, 1.25)
        line(0x78797b, 0.9, x(16),44, x(20),46.5, x(13),56)
    end
end

local function officerCap(visibleFace)
    local crown = { 16,17, 11,12, 12,9.5, 17,8, 24,5.5, 32,3, 37.5,2.5,
        43,3, 51,5.5, 58,8, 63,9.5, 64,12, 59,17, 54,20, 21,20 }
    panel(0x242529, 37.5,12, crown)
    edge(crown)
    line(0x86878a, 1, 13,10.5, 19,9, 26,6.5, 33,4.3, 37.5,4, 42,4.3, 49,6.5, 56,9, 62,10.5)
    local band = { 16,15, 25,13, 37.5,12, 50,13, 59,15,
        57,22, 18,22 }
    panel(0x101113, 37.5,17, band)
    edge(band)
    line(0xb2b5aa, 1.3, 18,17, 26,19, 37.5,19.5, 49,19, 57,17)
    -- Lift the peak clear of the eyebrows on the uncovered face.
    local peak = visibleFace
        and { 17,20, 28,19.5, 47,19.5, 58,20, 55,22, 46,22.5, 29,22.5, 20,22 }
        or { 17,21, 28,20, 47,20, 58,21, 54,25, 46,27, 29,27, 21,25 }
    panel(0x0c0e0e, 37.5,21.5, peak)
    edge(peak)
    local y = visibleFace and 21 or 22
    line(0x585c5b, 1, 21,y, 30,y-0.5, 44,y-0.5)
end

-- 1: SS soldier, 2: SS officer, 3: Wehrmacht officer.
local function draw(variant)
    local officer = variant == 2 or variant == 3
    if officer then officerJacket(variant == 3) else smock() end
    if variant ~= 3 then shadow() end
    if officer then officerCap(variant == 3) else helmet() end
    colour(0xffffff)
    g.setLineWidth(1)
end

-- Check the variant before composing the face layers.
local function variantFor(soldier)
    if not soldier or soldier.faction == "axis" then return nil end
    if soldier.gsGroup == "ss" then return soldier.spec == "officer" and 2 or 1 end
    if soldier.gsGroup == "wehr" and soldier.spec == "officer" then return 3 end
end

local function drawFor(soldier)
    local variant = variantFor(soldier)
    if not variant then return false end
    draw(variant)
    return true
end

germanSide.SS_CARD = { variants = 3, draw = draw, drawFor = drawFor, variantFor = variantFor }
