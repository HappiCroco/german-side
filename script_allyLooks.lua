-- =========================================================
-- germanSide: how the regiments of 2026-12-29 look (owner: "we need to make more regiments ... Maybe even bring on the British and the fucking
-- Canadians"). Who they are and what they do: script_warAllies.lua. Drawn with the same cloth, outlines and parts as the Ranger and the Replacement
-- (script_look.lua G.lookParts), so every pose, arm and leg is the engine's. Each has one sign to be read at 35 px from straight above, and the patch of
-- his division on the left sleeve like every American of ours:
--   british    broad Mk II brim, cape roll and 50th Division double T
--   canadian   netted Mk III, leather jerkin, covered bottle and 3rd Division French Grey sleeve patch
--   armored    goggles on his steel helmet, a light tan tanker's jacket with knitted collar and waist, a pistol belt, no pack. 2nd Armored (the triangle)
-- Officers carry field glasses and a sidearm. The MPs share white webbing, with
-- an ivory Brodie for Britain and a deeper shell with a red band for Canada.
-- At the top, before anything that needs the soldiers' engine: the Firefly.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local lg = love.graphics

-- ---------------------------------------------------------------- the Sherman Firefly
-- The game's Sherman with what made it one: the long 17-pounder with its ball of a muzzle brake, and the armoured box for the radio behind the turret.
G.MADE_LOOKS = G.MADE_LOOKS or {}
-- px in the turret's picture, from its middle: where its own barrel comes out of the mantlet and where it ends, its left and right, and the turret's back.
-- more: how much the picture grows at both ends (its middle is what it turns round)
G.FIREFLY = { from = 39, tip = 95, back = -33, more = 60 }
G.MADE_LOOKS.gsFirefly = function()
    local body, turret = rawget(_G, "shermanBody"), rawget(_G, "shermanTurret")
    local F, w, h = G.FIREFLY, turret:getDimensions()
    local canvas = lg.newCanvas(w, h + F.more * 2)
    lg.push("all")
    lg.reset()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 0)
    local x, middle = w / 2, F.more + h / 2
    local function round(dark, light, left, top, wide, high) -- (light along its middle, dark at its sides)
        lg.setColor(0.07, 0.07, 0.06, 1)
        lg.rectangle("fill", left - 1.3, top - 1.3, wide + 2.6, high + 2.6, 1)
        for i = 0, 3 do
            local t, off = i / 3, wide * 0.12 * i
            lg.setColor(dark[1] + (light[1] - dark[1]) * t, dark[2] + (light[2] - dark[2]) * t, dark[3] + (light[3] - dark[3]) * t, 1)
            lg.rectangle("fill", left + off, top, wide - off * 2, high)
        end
    end
    local GREEN, LIGHT = { 0.2, 0.24, 0.13 }, { 0.37, 0.42, 0.24 } -- (the Sherman's own barrel)
    -- the radio's box, half under the turret's back, with its lid and hinges
    round({ 0.27, 0.28, 0.14 }, { 0.43, 0.44, 0.25 }, x - 15, middle + F.back - 11, 30, 18)
    lg.setColor(0.07, 0.07, 0.06, 1)
    lg.rectangle("line", x - 11.5, middle + F.back - 8, 23, 9)
    for _, side in ipairs({ -7, 7 }) do lg.rectangle("fill", x + side - 1.5, middle + F.back - 9.5, 3, 3) end
    lg.setBlendMode("alpha", "premultiplied")
    lg.setColor(1, 1, 1, 1)
    lg.draw(turret, 0, F.more)
    lg.setBlendMode("alpha")
    -- the gun, all of it new: thick at the mantlet, a step, and the long thinner half with the brake
    local from, tip = middle + F.from, middle + F.tip
    round(GREEN, LIGHT, x - 2.6, from + 26, 5.2, tip + 32 - from - 26)
    round(GREEN, LIGHT, x - 3.6, from, 7.2, 30)
    round(GREEN, LIGHT, x - 4.4, from + 28, 8.8, 3)
    round(GREEN, LIGHT, x - 5, tip + 32, 10, 10)
    lg.setColor(0.07, 0.07, 0.06, 1)
    lg.rectangle("fill", x - 5.6, tip + 36, 11.2, 1.8) -- (the brake's slot)
    lg.pop()
    return { Body = body, Turret = canvas }
end

if not (G.jobLook and G.lookParts and rawget(_G, "soldierRig")) then return G end
local P = G.lookParts
local INK, IVORY = P.ink, P.ivory

local function color(hex) lg.setColor(soldierRig.hex(hex)) end
local function stroke(hex, width, ...)
    color(hex)
    lg.setLineWidth(width)
    lg.setLineJoin("bevel")
    lg.line(...)
end
local function mix(a, b, t)
    local ar, ag, ab = soldierRig.hex(a)
    local br, bg, bb = soldierRig.hex(b)
    lg.setColor(ar + (br - ar) * t, ag + (bg - ag) * t, ab + (bb - ab) * t, 1)
end
local function shape(points, fill, light, width, cx, cy, smooth)
    soldierRig.meshShape(points, { fill = fill, light = light, edge = INK, edgeW = width or 1.4, cx = cx, cy = cy, smooth = smooth })
end
-- a round thing lit from the upper left, in so many steps
local function dome(dark, light, x, y, rx, ry, steps, less)
    for i = 0, steps do
        local k = 1 - i * less
        mix(dark, light, i / steps)
        lg.ellipse("fill", x - 0.3 * i, y - 0.35 * i, rx * k, ry * k)
    end
end

-- ---------------------------------------------------------------- what is on their heads
local function brodie(dark, light, more, shine)
    return function(_, rx, ry)
        color(INK) lg.ellipse("fill", 0, 0, rx + 5.2, ry + 4.2)
        dome(dark, light, 0, 0, rx + 3.8, ry + 2.8, 5, 0.03)
        -- The crown casts a short shadow across the brim. Leave the lit rim visible.
        stroke(shine or "a6a57c", 0.85, -rx - 2, -3, -rx + 0.5, -ry + 1, -4, -ry - 1)
        color(INK) lg.ellipse("fill", 0.6, 0.9, rx + 0.5, ry - 0.5)
        dome(dark, light, 0, -0.3, rx, ry - 1.1, 7, 0.1)
        stroke(shine or "a3a57b", 0.95, -5, -4, -3.4, -5.4, -1.8, -5.7)
        color(dark) lg.circle("fill", 0, 0, 0.95)
        if more then more(rx, ry) end
    end
end
-- Mk III: round and deep; a net drawn tight over it (its lines bend with the steel), strips of sacking tied into it
local SACKING = { { "8d774f", -7.2, -3.4, -4.4, -6.6 }, { "5f6c3d", -1.8, -8, 1.8, -7.6 }, { "6f5a38", 4.4, -6.4, 7.2, -3.2 }, { "5f6c3d", 7.4, 1.4, 5.8, 5 }, { "8d774f", -7.6, 1.6, -6.2, 5.2 },
    { "6f5a38", -3, -3.2, 0.2, -4 } }
local function turtle(_, rx, ry)
    rx, ry = rx + 1.2, ry + 0.4
    color(INK) lg.ellipse("fill", 0, 0, rx + 1.4, ry + 1.4)
    dome("41462b", "a5a574", 0, 0, rx, ry, 8, 0.095)
    lg.setLineWidth(0.8)
    for turn = -1, 1, 2 do
        color(turn < 0 and "2a2f1b" or "343a22")
        for k = -2, 2 do
            local line, a = {}, k * 0.5
            for i = -6, 6 do
                local b = i / 6 * 1.35
                local u, v = math.sin(a) * math.cos(b), math.sin(b)
                line[#line + 1], line[#line + 2] = (u + turn * v) * 0.7 * rx, (v - turn * u) * 0.7 * ry
            end
            lg.line(line)
        end
    end
    for _, s in ipairs(SACKING) do
        stroke("282c1b", 2.5, s[2], s[3], s[4], s[5])
        stroke(s[1], 1.5, s[2], s[3], s[4], s[5])
    end
end
local function goggles(kit, rx, ry) -- (pushed up on the M1's front: one dark mask with two glasses, its strap round the steel)
    P.m1(kit, rx, ry)
    lg.push()
    lg.scale(rx / 8.6, ry / 9.8)
    stroke(INK, 3, -8.6, 0.4, -5, 2.6, 5, 2.6, 8.6, 0.4)
    stroke("7a5a36", 1.7, -8.5, 0.4, -5, 2.6, 5, 2.6, 8.5, 0.4)
    shape({ -7.2, 2.6, -3, 1.6, 0, 2.6, 3, 1.6, 7.2, 2.6, 7.4, 6, 4.4, 8, 1.2, 7.4, 0, 6.2, -1.2, 7.4, -4.4, 8, -7.4, 6 }, "2f2a22", "4b4336", 1.1, 0, 4)
    for side = -1, 1, 2 do
        color("59757c") lg.ellipse("fill", side * 4, 4.8, 2.5, 1.9)
        color("b9d0d2") lg.ellipse("fill", side * 4 - 0.8, 4.2, 1, 0.65)
    end
    lg.pop()
end

-- ---------------------------------------------------------------- the patch on the left sleeve (local x runs along the arm)
local function badgeTT()
    shape({ -3.2, -3.7, 3.2, -3.2, 3.2, 3.2, -3.2, 3.7 }, "1e1c18", "463c2d", 0.85, -1, -1)
    for _, y in ipairs({ -1.65, 1.65 }) do
        local thread = y < 0 and "cd4832" or "a32b21"
        stroke(thread, 1.1, -1.9, y - 1.25, -1.9, y + 1.25)
        stroke(thread, 1.1, -1.9, y, 2.1, y)
    end
end
local function badgeCanada()
    shape({ -2.5, -3.5, 2.5, -3, 2.5, 3.1, -2.5, 3.5 }, "596169", "a4aab0", 0.8, -1, -1)
end
local function badgeArmored()
    color(INK) lg.polygon("fill", -4.6, -5, -4.6, 5, 4.9, 0)
    color("e4b93d") lg.polygon("fill", 3.6, 0, -0.4, -2.2, -0.4, 2.2)
    color("3459a0") lg.polygon("fill", -0.4, -2.2, -3.8, -4, -3.8, 0, -0.4, 0)
    color("c9372c") lg.polygon("fill", -0.4, 2.2, -3.8, 4, -3.8, 0, -0.4, 0)
    stroke(INK, 1, -2.6, -1.2, -0.2, 1.2)
end

-- ---------------------------------------------------------------- what is on their backs
-- Webbing catches the light on one edge.
local function fastening(x, top, bottom)
    stroke("3a3020", 3.4, x, top, x, bottom)
    stroke("a99967", 2, x, top, x, bottom)
    stroke("dac58b", 0.75, x - 0.5, top, x - 0.5, bottom - 2)
    color("30291d") lg.rectangle("fill", x - 2, bottom - 2.7, 4, 3, 0.6)
    stroke("cdad68", 1, x - 1.25, bottom - 1.8, x + 1.25, bottom - 1.8)
end

local function cape(y)
    shape({ -15, y - 1, -13, y - 3.4, -6, y - 3, 3, y - 3.6, 13, y - 3, 15, y - 1,
        14, y + 2.4, 9, y + 3, -11, y + 3.3, -15, y + 2 }, "40462e", "979968", 1.5, -4, y - 1, 1)
    stroke("303520", 1, -13, y + 0.6, -9, y + 1.4, 4, y + 0.7, 12, y + 1)
    stroke("b1ac79", 0.8, -5, y - 1.6, 3, y - 2)
    for _, x in ipairs({ -8, 8 }) do
        stroke(INK, 3.5, x, y - 3.4, x, y + 3)
        stroke("ad9768", 2, x, y - 3, x, y + 2.7)
    end
end

local function bottle(y)
    lg.push()
    lg.translate(-13, y)
    lg.rotate(-0.22)
    stroke(INK, 4, 0, -5.6, 0, -3)
    stroke("957349", 2, 0, -5.4, 0, -3)
    shape({ -3.6, -2, 0, -4.8, 3.5, -2.6, 4, 4, -3.6, 4.5 }, "41432b", "909364", 1.3, -1, -1, 1)
    stroke("332b1b", 2.8, -3.5, 0, 3.6, 0)
    stroke("b9a475", 1.4, -3.5, -0.2, 3.6, -0.2)
    lg.pop()
end

local function fieldPack(canadian, depth, prone)
    local top = prone and -1 or 5
    local base = top - depth
    local lip = top - math.min(depth - 2.5, 8 + depth * 0.25)
    local dark = canadian and "625537" or "706045"
    local light = canadian and "b7a574" or "d1b987"
    return function()
        -- Contact shadow where the loaded bag rests on the jacket.
        lg.setColor(0.09, 0.06, 0.035, 0.45)
        lg.rectangle("fill", -11.5, base + 2, 25.5, depth, 4)
        shape({ -12, top - 2, -8, top, 10, top, 12, top - 3, 13, base + 4, 11, base + 0.5,
            7, base + 1, 0, base - 0.6, -8, base + 0.6, -12, base, -13, base + 4 },
            "4b402a", "9c8658", 1.6, -3, base + 3, 1)
        if lip - base > 4 then
            stroke("54452d", 1, -10, base + 2, -5, base + 3.2, 1, base + 2.5)
            stroke("c0a574", 1, 3, base + 2, 9, base + 3)
        end
        shape({ -13, top - 3, -11, top - 0.4, -6, top - 1, 1, top + 0.5, 10, top,
            13, top - 2, 12, lip + 2, 8, lip + 0.7, 2, lip - 0.5, -7, lip + 0.5, -12, lip + 2 },
            dark, light, 1.45, -2, top - 4, 1)
        stroke("665235", 1, -11, top - 3.5, -7, top - 5, -4, top - 4.2)
        stroke("645235", 1, 11, lip + 4, 8, lip + 3.2, 4, lip + 4.5)
        stroke("dfca95", 0.85, -5, lip + 2, 0, lip + 1.4, 4, lip + 2)
        for _, x in ipairs({ -7, 7 }) do fastening(x, top - 0.5, lip - 1.2) end
        if canadian then
            -- Folds run in from the two tabs that hold the flap shut.
            stroke("675535", 1.1, -5.5, top - 3, -2, top - 4.6, 4.5, top - 3.9)
            stroke("d3bf8b", 0.95, -4.8, top - 2.3, -2, top - 3.6, 3, top - 3.4)
            bottle(top - depth * 0.54)
        else
            stroke("776043", 1, -5, top - 2, -2, top - 3.8, 4, top - 3)
            stroke("e5ce98", 0.9, -4, top - 1.6, 0, top - 2.6)
            cape(base + 1.5)
        end
    end
end
-- View, lateral offset and angle of the pack in each pose.
local STANDING = {
    idle = { "packTop", 0, 0 }, jagerMove = { "packRun", 0, 2 }, aim = { "packLean", -1, -4 }, fire = { "packLean", -1.4, -8 },
    sidearmAim = { "packLean", 0, -3 }, sidearmFire = { "packLean", 0, -5 },
    reload1 = { "packTop", 0, 3 }, reload2 = { "packLean", 0.6, 5 }, reload3 = { "packLean", 1, 7 }, reload4 = { "packLean", 0.6, 4 }, reload5 = { "packTop", 0, 2 },
    reload6 = { "packTop", 0, -2 }, reload7 = { "packLean", -0.6, -4 }, reload8 = { "packLean", -1, -6 }, reload9 = { "packTop", -0.6, -3 }, reload10 = { "packTop", 0, -1 },
    unjam1 = { "packLean", 0, 4 }, unjam2 = { "packRun", 0, -3 },
    attack1 = { "packFlat", 0, 7 }, attack2 = { "packTop", 0, 2 }, attack3 = { "packRun", -1, -8 }, attack4 = { "packLean", -1, -4 }, parry = { "packFlat", 0, 5 },
    handtohand1 = { "packFlat", 0, 6 }, handtohand2 = { "packLean", 0, -5 }, handtohand3 = { "packRun", 0, -8 }, handtohand4 = { "packTop", 0, 3 },
    fragThrow1 = { "packFlat", 1, 10 }, fragThrow2 = { "packTop", 0, 2 }, fragThrow3 = { "packRun", -1, -10 }, faustToss = { "packRun", -1, -8 },
    call = { "packLean", 0, 0 }, brief = { "packLean", 0, 2 }, analyze = { "packRun", 0, 0 }, observe = { "packFlat", 0, 0 }, crew = { "packRun", 0, 0 },
    mortar1 = { "packLean", 0, 3 }, mortar2 = { "packTop", 0, 5 }, mortar3 = { "packRun", 0, 0 }, mortar4 = { "packRun", 0, -4 },
}
local LYING = { proneAim = { 0, 0 }, proneFire = { -0.6, -3 }, pinned = { 2, 9 } }

-- ---------------------------------------------------------------- lying dead: seen from the front, in the engine's own frame (script_look.lua deadArt)
local function deadBadge(draw)
    lg.push()
    lg.translate(65.5, 37.5)
    lg.rotate(math.pi / 2)
    lg.scale(0.9)
    draw()
    lg.pop()
end
local function deadBrodie(dark, light)
    -- His head is turned to our right. Follow the slant of the brow, with
    -- the lower surface of the brim visible at the nape.
    shape({ 28, 12, 39, 8, 57, 7, 54, 9, 44, 11, 32, 13.7 }, "222319", dark, 0.85, 40, 11, 1)
    shape({ 30, 11, 30.7, 5, 34, 0, 40, -2.6, 47, -2.5, 52, 0.4, 54.5, 6.8, 44, 8 },
        dark, light, 1.35, 39, 1, 1)
    stroke(light, 1.1, 34, 4, 37, 1.5, 41, 0.5)
    shape({ 26.5, 11.8, 31, 9.3, 42, 6.9, 53, 5.5, 59, 6, 59.5, 7.3, 51, 8,
        41, 9.8, 32, 12.3, 27, 13 }, dark, light, 1, 39, 8, 1)
    stroke(light, 0.8, 30, 10.9, 38, 9, 47, 7.5)
end
local function deadTurtle()
    shape({ 28.5, 15, 29, 7, 32, 1, 38, -2.5, 45, -3, 51, -1, 54.5, 4, 56, 9,
        49, 10, 42, 13, 35, 16 }, "363d25", "999b6b", 1.4, 40, 2, 1)
    for _, l in ipairs({ { 30, 10, 35, 4, 41, -1.6 }, { 34, 13, 40, 5, 47, -1 },
        { 42, 10.5, 46, 5, 51, 1.5 }, { 49, 8, 53, 4.5 }, { 31, 5, 38, 12 },
        { 35, 1, 40, 5, 45, 10 }, { 41, -2, 46, 2, 51, 8 }, { 48, -1, 54, 5 } }) do
        stroke("303621", 0.95, unpack(l))
    end
    stroke("978557", 1.9, 32, 7, 35, 4)
    stroke("717943", 2, 46, 2, 49, 5)
    stroke(INK, 2.6, 29, 14.3, 35, 14, 46, 10, 55, 8.6)
    stroke("686d45", 1.1, 29, 13.8, 35, 13.5, 46, 9.5, 55, 8.1)
end
local function deadGoggles()
    stroke(INK, 3, 32, 7.4, 43, 4.4, 53.4, 4)
    stroke("7a5a36", 1.7, 32, 7.4, 43, 4.4, 53.4, 4)
    shape({ 45.4, 1.4, 53.4, 1.2, 55.2, 5.2, 53.6, 7.2, 46.6, 7.4, 44.8, 5 }, "2f2a22", "4b4336", 1, 49, 4)
    color("59757c") lg.ellipse("fill", 50.4, 4.4, 2.8, 1.7)
    color("b9d0d2") lg.ellipse("fill", 49.6, 3.8, 1.1, 0.6)
end
local function deadJerkin(c)
    shape({ 34.4, 30, 39.6, 28.4, 45.8, 38, 51.6, 28, 57.4, 30.4, 60.2, 38, 59, 48.6, 46, 50, 33, 48.2, 32, 38 }, "67432a", "a87a4e", 1.2, 40, 36)
    stroke(INK, 1, 45.8, 38, 46, 49.4)
    for _, y in ipairs({ 40.6, 44.4 }) do color("d3c08c") lg.circle("fill", 47.8, y, 0.8) end
    stroke(c.uniformLight, 0.8, 39.6, 28.8, 45.8, 38)
    stroke("593922", 1.2, 34, 45, 39, 43, 43, 43.5)
    stroke("593922", 1.1, 58, 43, 53, 46, 49, 46)
    -- The leather sits under the braces.
    for _, side in ipairs({ -1, 1 }) do
        local x = 46 + side * 9
        stroke("382b1d", 4, x, 30, x - side, 40, x + side, 49)
        stroke(c.strap, 2.5, x, 30, x - side, 40, x + side, 49)
        stroke("c3ad79", 0.8, x - 0.6, 31, x - side - 0.6, 39)
    end
end

-- ---------------------------------------------------------------- the men
local BRITISH, CANADA = { "776442", "ae9669", "493921" }, { "545e3e", "889466", "363c27" }
local function battledress(kit, C)
    local c = kit.colors
    c.uniform, c.uniformLight, c.uniformMid, c.uniformShade = C[1], C[2], C[1], C[3]
    c.trousers, c.gaiter = C[1], "8d875b"
    kit.shading = { light = C[2], steps = 6, rimDark = 0.38, coreLight = 0.8 }
    kit.legShading = { light = C[2], steps = 5, rimDark = 0.36, coreLight = 0.5 }
    c.boot, c.bootLight, c.sole = "26211c", "54483b", "151310"
    c.strap, c.pouch, c.belt, c.gear, c.gearShade = "9a8a58", "8d7f52", "877a4e", "83754a", "4f452d"
end
local function british(name, C)
    local kit = P.kit(name, C[1], C[2], C[3], C[1], "8d875b")
    battledress(kit, C)
    kit.dead.steelHelmet, kit.dead.straps, kit.dead.beltColor = false, "9a8a58", "877a4e"
    return kit
end
local function pack(kit, canadian_)
    for name, depth in pairs({ packFlat = 11, packTop = 13, packLean = 15, packRun = 18 }) do
        kit.parts[name] = { draw = fieldPack(canadian_, depth, false) }
    end
    kit.parts.packKneeling = { draw = fieldPack(canadian_, 16, true) }
    kit.parts.packLying = { draw = fieldPack(canadian_, 22, true) }
    local function worn(name, x, y, angle)
        return { { "strap", -11, -8, 86 }, { "strap", 11, -8, -86 }, { name, x, y, angle } }
    end
    function kit.poseBody(state, pose)
        if pose.legs then
            local L = LYING[state] or LYING.proneAim
            return worn("packLying", L[1], -15, L[2])
        elseif pose.gear then return worn("packKneeling", 0, -14.5, 0) end
        local S = STANDING[state] or STANDING.idle
        return worn(S[1], S[2], -16, S[3])
    end
    kit.body, kit.crouchBody, kit.proneBody = kit.poseBody("idle", {}), kit.poseBody("pinCover", { gear = true }), kit.poseBody("proneAim", { legs = true })
    kit.room = 24
end
local function dead(kit, ...)
    local list = { ... }
    kit.deadRoom = 10
    kit.deadDraw = function(c) for _, draw in ipairs(list) do draw(c) end end
end
local function badge(kit, draw)
    if draw == badgeCanada then
        -- The rig masks this layer to the sleeve before drawing gear and hands.
        kit.arm.bandSide, kit.arm.bandHalfWidth = "right", 2.9
        kit.colors.armband, kit.colors.armbandShade = "90989e", "50575b"
    else
        kit.parts.leftBadge = { draw = draw }
    end
    return function() deadBadge(draw) end
end

local function tommy()
    local kit = british("ukTommy", BRITISH)
    kit.parts.helmet.draw = brodie("3f452c", "7b8256")
    pack(kit, false)
    dead(kit, badge(kit, badgeTT), function() deadBrodie("3f452c", "7b8256") end)
    return kit
end
local function canadian()
    local kit = british("caRifle", CANADA)
    kit.parts.helmet.draw = turtle
    pack(kit, true)
    -- the jerkin: leather over the back and shoulders, the sleeves stay cloth
    kit.parts.jerkin = { draw = function()
        shape({ -17, -8.6, -13.6, -13.8, -6.6, -16.8, 6.6, -16.8, 13.6, -13.8, 17, -8.6, 16.8, 0, 13, 6, -13, 6, -16.8, 0 }, "67432a", "a87a4e", 1.3, -4, -9, 1)
        stroke("44301e", 0.9, -13.4, -12, -15, -3) stroke("44301e", 0.9, 13.4, -12, 15, -3) -- (its seams at the armholes)
    end }
    kit.torso[#kit.torso + 1] = { "jerkin", 0, 0, 0 }
    dead(kit, deadJerkin, badge(kit, badgeCanada), deadTurtle)
    return kit
end
local function tanker()
    local kit = P.kit("usArmored", "9c8656", "cbb680", "655532", "55573a", "a89c74")
    local c = kit.colors
    c.belt, c.knit, c.knitLight = "7d6f46", "6a5836", "8f7a4c"
    kit.parts.helmet.draw = goggles
    kit.parts.beltPouch.hidden = true
    kit.parts.knitWaist = P.curve("knit", 3.4, { -13.8, 1.4, 0, -3, 13.9, 1.35 }, "knitLight")
    kit.parts.knitCollar = P.curve("knit", 2.6, { -8, -13.4, 0, -16.6, 8, -13.4 }, "knitLight")
    kit.parts.webBelt = P.curve("belt", 2.8, { -14.4, 1, 0, -3, 14.4, 0.9 }, "strap")
    kit.parts.sidePouch = P.pocket("pouch", "strap", 6, 6.6)
    local function at(y) return { { "webBelt", 0, y - 2.6, 0 }, { "knitWaist", 0, y, 0 }, { "sidePouch", -10.6, y - 2, -14 }, { "sidePouch", 10.6, y - 2, 14 } } end
    kit.torso[#kit.torso + 1] = { "knitCollar", 0, 0, 0 }
    kit.body, kit.crouchBody, kit.proneBody = at(-18.7), at(-35.5), at(-35.5)
    kit.room = 16
    kit.dead.straps, kit.dead.beltColor = "817350", "7d6f46"
    dead(kit, badge(kit, badgeArmored), deadGoggles, function()
        stroke(INK, 5, 33, 53.6, 46, 55.4, 60, 53.2)
        stroke("6a5836", 3.2, 33, 53.6, 46, 55.4, 60, 53.2)
        stroke("655532", 1, 46.2, 34, 46.4, 53)
    end)
    return kit
end

-- their officers: the American officer's belt, holster and field glasses on their own cloth
local function officer(name, C, hat, deadHat, patch_)
    local kit = P.kits.copy(P.kits.usOfficer)
    kit.name = name
    local c = kit.colors
    battledress(kit, C)
    c.outline, c.armOutline, c.helmetOutline = INK, INK, INK
    c.strap, c.belt = "63452f", "533e2a"
    kit.parts.helmet.draw = hat
    -- The US kit carries the standing holster under its jacket in every pose.
    -- Keep only the cloth and shoulder boards there. Fit one set of gear to the pose.
    local torso = {}
    for _, p in ipairs(kit.torso) do
        if p[1] ~= "holster" and p[1] ~= "binoCase" and p[1] ~= "leatherBelt" and p[1] ~= "binocularStrap" then
            torso[#torso + 1] = p
        end
    end
    kit.torso = torso
    kit.parts.binoCase = P.pocket("case", "caseLight", 6.6, 7.6)
    kit.parts.epaulette = { draw = function()
        shape({ -3.9, -1.6, 3.3, -1.3, 3.8, 1.4, -3.9, 1.6 }, c.uniformShade, c.uniformLight, 0.8)
        for _, x in ipairs({ -1.5, 1.2 }) do
            color("e6c57f") lg.polygon("fill", x - 1, 0, x, -1, x + 1, 0, x, 1)
        end
    end }
    kit.parts.sling = P.curve("strap", 2, { -13, -2, -10, -12, 2, -17, 11, -17 }, "caseLight")
    kit.parts.shortSling = P.curve("strap", 2, { -13, -2, -11, -14, 2, -23, 12, -31 }, "caseLight")
    kit.body = { { "leatherBelt", 0, -18, 0 }, { "sling", 0, 0, 0 },
        { "holster", -11, -15.6, -12 }, { "binoCase", 11, -16, 12 } }
    kit.crouchBody = { { "shortSling", 0, 0, 0 }, { "leatherBelt", 0, -32, 0 },
        { "holster", -12, -32, -10 }, { "binoCase", 12, -32, 10 } }
    kit.proneBody = { { "longStrap", 0, 0, 0 }, { "holster", -12, -36, -8 }, { "binoCase", 12, -36, 8 } }
    kit.room = 22
    kit.dead.steelHelmet, kit.dead.straps, kit.dead.beltColor, kit.dead.edge = false, c.strap, c.belt, INK
    dead(kit, P.dead.usOfficer, badge(kit, patch_), deadHat)
    return kit
end

local function stripe(_, ry)
    stroke("333526", 3.6, 0, -ry - 1.5, 0, -1)
    stroke(IVORY, 2.1, 0, -ry - 1.5, 0, -1)
end

-- A low wool beret pulled to one side. Keep the brass badge clear of the fold.
local function brass(x, y)
    color(INK) lg.circle("fill", x, y, 2.65)
    color("b88d44") lg.circle("fill", x, y, 1.9)
    stroke("ffe3a2", 1.1, x - 1, y, x, y - 1.5, x + 1, y)
end
local function beret()
    shape({ -10, -4, -5, -9, 4, -9, 9, -5, 10, 3, 6, 9, -3, 10, -9, 6 },
        "29251e", "574635", 1.5, 2, 5, 1)
    shape({ -13, -3, -10, -9, -3, -11, 5, -9, 10, -4, 9, 3, 6, 7,
        0, 6, -7, 8, -12, 5 }, "47432e", "96875c", 1.35, -5, -5, 1)
    stroke("393624", 1.3, -10, 4, -5, 2, -1, -2, 5, -4)
    stroke("aa996a", 1, -10, 1, -6, -1, -4, -4)
    brass(5, 4)
end
local function deadBeret()
    shape({ 27, 8, 29, 2, 37, -2, 47, -2, 54, 2, 54, 7, 45, 9, 34, 14, 28, 13 },
        "47432e", "98895c", 1.4, 37, 2, 1)
    stroke("29251e", 2.6, 34, 13, 43, 9, 53.5, 6.5)
    stroke("5a5338", 1, 29, 9, 37, 6, 42, 2)
    brass(49, 4)
end

local function mpMark()
    shape({ -8, -3, 0, -2.3, 8, -3, 7, 3, 0, 4, -7, 3 }, "201f1f", "393833", 0.9)
    stroke(IVORY, 1.15, -4.7, 2, -4.7, -1.3, -2.9, 0.6, -1, -1.3, -1, 2)
    stroke(IVORY, 1.15, 1.2, 2, 1.2, -1.3, 4, -1.3, 4.5, -0.3, 4, 0.7, 1.2, 0.7)
end
local function police(canadian)
    local kit = P.kits.copy(P.kits.usMP)
    kit.name = canadian and "caPolice" or "ukPolice"
    battledress(kit, canadian and CANADA or BRITISH)
    local c = kit.colors
    c.belt, c.strap, c.gaiter, c.pouch = "f5f1df", "e7e1cb", "eee9d8", "9c8157"
    -- Let the arm itself mask the brassard under the torso and foreground hands.
    kit.parts.leftBadge = nil
    kit.arm.bandSide, kit.arm.bandHalfWidth = "right", 4
    c.armband, c.armbandShade = "292a28", "171716"
    kit.parts.helmet.draw = canadian and function(_, rx, ry)
        color(INK) lg.ellipse("fill", 0, 0, rx + 2.8, ry + 1.9)
        dome("88887c", "fffbec", 0, 0, rx + 1.5, ry + 0.6, 7, 0.09)
        stroke("9b2420", 3.5, -9, -1, 0, 0, 9, -1)
        lg.push() lg.translate(0, 3.5) mpMark() lg.pop()
    end or brodie("aaa797", "f8f5e5", function()
        lg.push() lg.translate(0, 2.5) mpMark() lg.pop()
    end, "fffdf4")
    kit.parts.crossBelt = P.curve("strap", 2.6, { -13, -3, -7, -12, 12, -17 }, "belt")
    kit.parts.longWeb = P.curve("strap", 2.6, { -13, -3, -8, -18, 12, -36 }, "belt")
    if canadian then
        table.insert(kit.body, 1, { "crossBelt", 0, 0, 0 })
        table.insert(kit.crouchBody, 1, { "longWeb", 0, 0, 0 })
        table.insert(kit.proneBody, 1, { "longWeb", 0, 0, 0 })
    end
    kit.room = 22
    kit.dead.steelHelmet, kit.dead.beltColor = false, c.belt
    dead(kit, function()
        if canadian then
            stroke(INK, 4, 36, 30, 55, 48)
            stroke(c.strap, 2.5, 36, 30, 55, 48)
            shape({ 29, 14, 30, 5, 35, -1, 46, -3, 53, 1, 56, 9, 46, 10, 35, 15 },
                "89897e", "fffbed", 1.5, 40, 2, 1)
            stroke("a42722", 3, 31, 10.5, 43, 6, 54, 4)
        else
            deadBrodie("aaa797", "f8f5e5")
        end
        lg.push() lg.translate(47, 3.3) lg.rotate(-0.18) lg.scale(0.78) mpMark() lg.pop()
        lg.push() lg.translate(66, 37.5) lg.scale(0.65) mpMark() lg.pop()
    end)
    return kit
end

G.REGIMENT_LOOKS = {
    british = { kit = "ukTommy", tag = "axis", name = "British rifleman", draw = tommy },
    canadian = { kit = "caRifle", tag = "axis", name = "Canadian rifleman", draw = canadian },
    armored = { kit = "usArmored", tag = "axis", name = "Armored infantryman", draw = tanker },
}
G.REGIMENT_LOOKS.british.feld = { kit = "ukPolice", tag = "feld", name = "British military policeman", draw = function() return police(false) end }
G.REGIMENT_LOOKS.canadian.feld = { kit = "caPolice", tag = "feld", name = "Canadian military policeman", draw = function() return police(true) end }
G.REGIMENT_LOOKS.british.officer = { kit = "ukOfficer", tag = "officer", name = "British officer",
    draw = function() return officer("ukOfficer", BRITISH, brodie("3f452c", "7b8256", stripe), function()
        deadBrodie("3f452c", "7b8256")
        stroke(IVORY, 2, 35, 2, 36, 7)
    end, badgeTT) end }
G.REGIMENT_LOOKS.canadian.officer = { kit = "caOfficer", tag = "officer", name = "Canadian officer",
    draw = function() return officer("caOfficer", CANADA, beret, deadBeret, badgeCanada) end }

-- the few of somebody better (W.MAKE.ranger, the game's SS underneath): commandos in the engine's own kit, not American Rangers
if P.kits.usCommando then
    local commando = { kit = "ukCommando", tag = "ss", name = "British commando", draw = function() return P.kits.copy(P.kits.usCommando) end }
    G.REGIMENT_LOOKS.british.ss, G.REGIMENT_LOOKS.canadian.ss = commando, commando
end

local done = {}
local function make(look)
    if done[look.kit] then return end
    done[look.kit] = true
    local ok, err = pcall(function() G.jobLook(look, function() end, look.draw()) end)
    if not ok then print("[germanSide] the look of " .. look.kit .. ": " .. tostring(err)) end
end
for _, look in pairs(G.REGIMENT_LOOKS) do
    make(look)
    if look.officer then make(look.officer) end
    if look.feld then make(look.feld) end
    if look.ss then make(look.ss) end
end
-- the look for one of theirs, or nil. gsArmy: whose mission it is, on all who are not plain men of it (script_warForces.lua W.dress)
function G.regimentLook(d)
    local looks = G.REGIMENT_LOOKS[d.gsRegiment or d.gsArmy]
    if not looks then return nil end
    if d.tag == "axis" then return looks end -- (their gunners, engineers and snipers too)
    return looks[d.tag]
end
return G
