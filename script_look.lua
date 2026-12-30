-- The drawings of the attackers' six US uniforms (Ranger, MP, Replacement,
-- Scout, Air Corps, officer), as Modular Soldiers kits built on the engine's US
-- rifleman, and of your own pioneers, built on the engine's German units. Only the
-- art lives here: which unit wears which kit, and the dressing itself, are in
-- script_costume.lua (G.UNIFORMS, step 3; dressPioneers).
if not (soldierKits and soldierKits.allied and soldierPoses and modularSoldiers) then return end

local lg = love.graphics
local kits, poses, ms = soldierKits, soldierPoses, modularSoldiers
local ink, ivory, silver = "171713", "f5f1de", "dfe1dc"
local G = germanSide

local function color(hex)
    lg.setColor(soldierRig.hex(hex))
end

local function stroke(hex, width, ...)
    color(hex)
    lg.setLineWidth(width)
    lg.setLineJoin("bevel")
    lg.line(...)
end

local function patch(fill, edge, x, y, w, h, round)
    color(edge)
    lg.rectangle("fill", x - 0.7, y - 0.7, w + 1.4, h + 1.4, round)
    color(fill)
    lg.rectangle("fill", x, y, w, h, round)
end

local function lettersMP()
    stroke(ivory, 0.95, -3.5, 1.4, -3.5, -1.5, -2.2, 0, -0.9, -1.5, -0.9, 1.4)
    stroke(ivory, 0.95, 0.9, 1.4, 0.9, -1.5, 2.9, -1.5, 3.4, -0.9, 2.9, 0, 0.9, 0)
end

-- The 2nd and 5th Ranger Battalions' shoulder patch in Normandy: the blue diamond
-- with a gold border and "RANGERS" across it (owner's photo, 2026-11-27), worn on the
-- left sleeve like every US unit patch. It is wider than tall and lies across the arm
-- (local x runs along the arm, so its long axis and lettering are on local y).
local function rangerBadge()
    soldierRig.meshShape({ -3.6, 0, 0, -5.6, 3.6, 0, 0, 5.6 }, { fill = "253e6b", edge = ink, edgeW = 0.95 })
    color("e7bc54")
    lg.setLineWidth(0.65)
    lg.polygon("line", -2.7, 0, 0, -4.4, 2.7, 0, 0, 4.4)
    stroke("e7bc54", 0.75, 0, -2.5, 0, 2.5)
end

-- The elite who are not Rangers (owner, 2026-12-14: "an elite version of the unit, but
-- it's not like an actual Ranger"): the Ranger's assault kit with his own division's patch.
-- (sleeveBadge turns a badge either way along the arm from pose to pose, so both are
-- drawn the same both ways.)
-- The 29th Infantry Division, "Blue and Gray" (National Guard from Maryland and Virginia,
-- sons of both sides of the Civil War): a circle of a blue and a gray half wound round
-- each other.
local function blueGrayBadge()
    local r = 3.9
    color(ink)
    lg.circle("fill", 0, 0, r + 0.8)
    color("8e9396")
    lg.circle("fill", 0, 0, r)
    color("26407a")
    lg.arc("fill", 0, 0, r, 0, math.pi)
    lg.circle("fill", -r / 2, 0, r / 2)
    color("8e9396")
    lg.circle("fill", r / 2, 0, r / 2)
end

-- The 1st Infantry Division, "the Big Red One" (Regular Army, veterans of North Africa and
-- Sicily before Omaha): a red "1" on an olive drab shield, the 1 running down the arm.
local function bigRedOneBadge()
    color(ink)
    lg.rectangle("fill", -4.4, -3.7, 8.8, 7.4, 2.2)
    color("33361f") -- darker than the sleeve, or the shield vanishes into it
    lg.rectangle("fill", -3.6, -2.9, 7.2, 5.8, 1.6)
    stroke("d0342c", 1.6, -2.5, 0, 2.5, 0)
end

local function policeBadge()
    soldierRig.meshShape({ -4.35, -3.9, 3.65, -4.3, 4.65, -2.25, 4.6, 2.2,
        3.2, 4, -3.9, 3.65, -4.85, 1.6 }, { fill = "202322", edge = ink, edgeW = 0.85 })
    stroke("585a50", 0.8, -3.5, -3.15, -0.5, -3.55, 2.85, -3.4)
    lettersMP()
end

local airStar = {}
for i = 0, 9 do
    local angle = i * math.pi / 5 - math.pi / 2
    local radius = i % 2 == 0 and 1.9 or 0.8
    airStar[#airStar + 1] = radius * math.cos(angle)
    airStar[#airStar + 1] = radius * math.sin(angle)
end
local airStarTriangles = love.math.triangulate(airStar)

local function airBadge()
    color(ink)
    lg.circle("fill", 0, 0, 4)
    color("234d80")
    lg.circle("fill", 0, 0, 3.3)
    color("edbd58")
    lg.polygon("fill", -3, -1.15, -1.05, -0.6, 0, 1.95, -2.1, 0.85)
    lg.polygon("fill", 3, -1.15, 1.05, -0.6, 0, 1.95, 2.1, 0.85)
    color(ivory)
    for _, triangle in ipairs(airStarTriangles) do lg.polygon("fill", triangle) end
end

-- The orange diamond on the back of a 2nd Battalion helmet, with a black mark where
-- its "2" is (owner, 2026-11-27: a little bigger, a black mark for the number). A
-- real "2" is 2x3 pixels in game and came out as a 1, a 2 or an x from pose to pose,
-- so it is one plain bar across, the same in every pose.
local function diamond(x, y)
    color("ed8a32")
    lg.polygon("fill", x, y - 3.4, x + 2.9, y, x, y + 3.4, x - 2.9, y)
    color(ink)
    lg.rectangle("fill", x - 1.45, y - 0.55, 2.9, 1.1)
end

local function helmetNet()
    local function net(hex, width)
        stroke(hex, width, -7, -3, 3.6, -8)
        stroke(hex, width, -8, 2.5, 6.5, -6.1)
        stroke(hex, width, -6, 6.9, 8, -1.5)
        stroke(hex, width, -2.8, 8, 7.2, 4.3)
        stroke(hex, width, -4.5, -7, 6, 5.8)
        stroke(hex, width, -7.4, -2.4, 1.6, 8)
        stroke(hex, width, 0.2, -8.1, 8, 1.5)
    end
    net("343a24", 1.45)
    net("79794d", 0.6)
end

-- Strips of burlap and green cloth ("scrim") tied into the helmet net: the US
-- scout's way of breaking up the helmet's outline (owner, 2026-11-27: the frog-skin
-- suit read as German, as it did to the GIs in Normandy).
local SCRIM = {
    { "8b7550", -6.6, -4.6, -2.2, -6.9 }, { "66683f", 1.2, -7.2, 5.9, -3.9 },
    { "5c4a30", -7.6, 1.6, -4.1, 5.6 }, { "8b7550", 3.4, 2.4, 7.4, 4.6 },
    { "66683f", -2.6, -1.4, 1.8, 0.9 }, { "5c4a30", -1.2, 5.6, 3.2, 7.4 },
}
local function scrim()
    for _, s in ipairs(SCRIM) do
        stroke(ink, 2.9, s[2], s[3], s[4], s[5])
        stroke(s[1], 1.9, s[2], s[3], s[4], s[5])
    end
end

local M1_SHELL = { -6.5, -8.55, -2.6, -10.1, 2.55, -10.1, 6.4, -8.45, 8.45, -5.3,
    9.3, -0.1, 8.9, 4.65, 6.15, 8.95, 2.5, 10.3, -3.1, 10.3, -6.9, 8.25, -8.8, 4.45,
    -9.15, -0.1, -8.4, -5.2 }
local M1_CROWN = { -6.1, -6.95, -2.4, -8.65, 2.25, -8.65, 5.8, -6.9, 7.5, -4.2,
    7.7, 0.95, 6.4, 5.1, 3.55, 7.1, -2.25, 7.05, -5.8, 5.65, -7.7, 2.35, -7.65, -2.65 }

-- Match the rifleman's shaded steel. The longer front lip points down.
local function m1(kit, rx, ry)
    local c = kit.colors
    lg.push()
    lg.scale(rx / 8.6, ry / 9.8)
    local shape = soldierRig.meshShape
    shape(M1_SHELL, { fill = c.helmetDark, light = c.helmet, edge = ink, edgeW = 1.45, smooth = 1,
        cx = -2.2, cy = 7.5 })
    shape(M1_CROWN, { fill = c.helmet, light = c.helmetLight, smooth = 1, cx = -2.8, cy = -4.2 })
    stroke(c.helmet, 0.9, -5.45, 7.45, -2, 8.6, 2.7, 8.75, 5.6, 7.45)

    local mark = kit.helmetMark
    if mark == "ranger" then
        -- seen from above, only the diamond's upper half shows: it sits on the back rim
        -- and curves round the helmet (owner, 2026-11-27); just inside the outline
        color("ed8a32")
        lg.polygon("fill", -4.1, -9.35, 4.1, -9.35, 0, -4.4)
        color(ink)
        lg.rectangle("fill", -1.6, -8.75, 3.2, 1.2)
        stroke("9d9672", 0.7, 3.8, 0.7, 5.2, 2.2, 5.1, 3.15)
    elseif mark == "police" then
        color("202124")
        lg.polygon("fill", -8, 2.6, -4.6, 3.6, 4.6, 3.6, 8, 2.6, 6.25, 7.4, 3.7, 8.5,
            -3.7, 8.5, -6.25, 7.4)
        lg.push()
        lg.translate(0, 5.9)
        lettersMP()
        lg.pop()
    elseif mark == "scout" then
        helmetNet()
        scrim()
    elseif mark == "officer" then
        stroke("8a866b", 3.2, 0, -9.05, 0, -3.25)
        stroke(ivory, 1.8, 0, -9.05, 0, -3.25)
        -- (no rank on the front: his rank is 1 to 12, germRank; owner, 2026-11-27)
    end
    lg.pop()
end

local function garrisonCap(kit)
    local c = kit.colors
    color(ink)
    lg.ellipse("fill", 0, 0, 8.6, 9.2)
    color(c.skin)
    lg.ellipse("fill", 0, 2.1, 7.4, 6.9)
    color("483424")
    lg.ellipse("fill", 0, -2.1, 7.55, 6.45)
    soldierRig.meshShape({ 0, -9.5, 3.9, -7.6, 5.1, -3, 5.6, 2.8, 4.4, 7.7,
        0.4, 10.9, -3.65, 8.2, -5.1, 3.1, -4.6, -3.7, -3.1, -7.5 },
        { fill = c.helmetDark, light = c.helmet, edge = ink, edgeW = 1.5, cx = 3.25, cy = -2.8 })
    color(c.helmet)
    lg.polygon("fill", -3.65, -4.9, -2.5, -7.4, 0, -8.8, 0.3, 9.4, -2.85, 7.35, -4.15, 2.7)
    stroke("a49a66", 0.85, 3.6, -6, 4.3, -1.45, 4.5, 3.5, 3.4, 7.6, 1.5, 9.1)
    stroke("383925", 1.05, 0.35, -7.25, 0.85, 1.5, 0.55, 8.95)
end

local function band(rx, ry, tone, round)
    return { kind = "band", rx = rx, ry = ry, tone = tone, round = round or 1.5, grow = 0 }
end

local function curve(tone, width, points, shine)
    return { kind = "curve", tone = tone, w = width, pts = points, shine = shine, edge = 0.8 }
end

local function mesh(tone, points, light)
    return { kind = "mesh", tone = tone, pts = points, light = light, edgeW = 1.45 }
end

local function canvasPocket(tone, light, width, height)
    local w, h = width / 2, height / 2
    return { draw = function(kit)
        local c = kit.colors
        soldierRig.meshShape({ -w, -h + 0.6, w - 0.8, -h, w, -h + 1.65, w - 0.35, h - 0.65,
            w - 1.5, h, -w + 1.05, h - 0.1, -w, h - 1.5 },
            { fill = c[tone], light = c[light], edge = ink, edgeW = 1.25, cx = -w * 0.55, cy = -h * 0.6 })
        stroke(c.gearShade, 1.0, -w + 0.65, -h * 0.37, -w * 0.2, h * 0.02, w * 0.79, -h * 0.46)
        color(c[light])
        lg.circle("fill", w * 0.12, h * 0.13, 0.68)
    end }
end

local function jacketSeams(kit)
    local c = kit.colors
    stroke(c.uniformShade, 0.95, -16.6, -10.5, -14, -13.4, -9.5, -16.2)
    stroke(c.uniformLight, 0.8, -16.6, -9.2, -13.8, -12.3, -9.1, -15)
    stroke(c.uniformShade, 0.95, 16.3, -10.15, 13.4, -13.3, 9.4, -15.2)
end

local function alliedKit(name, shirt, light, shade, trousers, gaiter)
    local kit = kits.copy(kits.allied)
    kit.name, kit.gearFlip = name, false
    kit._handImages = nil
    local c = kit.colors
    c.outline, c.armOutline, c.helmetOutline = ink, ink, ink
    c.uniform, c.uniformLight, c.uniformMid, c.uniformShade = shirt, light, shirt, shade
    c.trousers, c.gaiter, c.boot, c.bootLight = trousers, gaiter, "473022", "79513a"
    c.helmet, c.helmetDark, c.helmetLight = "64694a", "3e422e", "92906a"
    c.gear, c.gearShade, c.strap, c.pouch, c.belt = "807147", "574b31", "817350", "756744", "695939"
    kit.shading = { light = light, steps = 4, rimDark = 0.3, coreLight = 0.77 }
    kit.legShading = { light = light, steps = 4, rimDark = 0.32, coreLight = 0.34 }
    kit.leg.gaiterShading = { light = gaiter, steps = 4, rimDark = 0.29, coreLight = 0.8 }
    kit.leg.angularTrousers = "straight"
    kit.arm.cuffSeam = true
    kit.parts.helmet.draw = m1
    kit.parts.haversack.hidden = true
    kit.parts.jacketSeams = { draw = jacketSeams }
    kit.torso[#kit.torso + 1] = { "jacketSeams", 0, 0, 0 }
    kit.crouchGear = {} -- no US rifleman haversack showing through another unit's kit
    kit.dead = { steelHelmet = true, belt = "pouches", straps = c.strap, beltColor = c.belt, edge = ink, dy = 4 }
    return kit
end

-- The rig's arm slots are named by screen side. Facing +y, the right slot
-- is the soldier's left sleeve. Put the badge between that shoulder and elbow.
local function sleeveBadge(kit, source)
    local pose = source.flipY or source
    local arm = pose.right
    if not (arm and arm.elbow and pose.helmet) then return end
    local angle = math.rad(pose.body and pose.body.angle or 0)
    local sx, sy = unpack(kit.shoulders.right)
    local x = arm.shoulder and arm.shoulder[1] or pose.helmet[1] + sx * math.cos(angle) - sy * math.sin(angle)
    local y = arm.shoulder and arm.shoulder[2] or pose.helmet[2] + sx * math.sin(angle) + sy * math.cos(angle)
    local dx, dy = arm.elbow[1] - x, arm.elbow[2] - y
    local direction = math.deg(math.atan2(dy, dx))
    if direction > 90 then direction = direction - 180 end
    if direction < -90 then direction = direction + 180 end
    local copy = kits.copy(source)
    local art = copy.flipY or copy
    art.extra = art.extra or {}
    -- (kit.badgeBack: that many px before the elbow instead, where the rig puts an armband)
    local at = kit.badgeBack and math.max(0, 1 - kit.badgeBack / math.max(1, math.sqrt(dx * dx + dy * dy))) or 0.65
    art.extra[#art.extra + 1] = { "leftBadge", x + dx * at, y + dy * at, direction }
    return copy
end

-- A kit into the engine, under the unit that wears it (G.UNIFORMS): the
-- unit's poses are its fallbacks, its hover-card name comes with it.
local OURS = {} -- every kit registered here, by name
local function register(kit, runsLikeJager, unitTag, unitName)
    OURS[kit.name] = true
    local tag, name = unitTag, unitName -- given for a kit worn by a mark, not a unit (G.COMMANDO)
    for unit, uniform in pairs(G.UNIFORMS) do
        if not tag and uniform.kit == kit.name then tag, name = unit, uniform.name end
    end
    assert(tag, "germanSide: no unit wears " .. kit.name .. " (script_costume.lua G.UNIFORMS)")
    kits[kit.name] = kit
    poses.addKit(kit.name, "allied", true)
    for _, state in ipairs(poses.ORDER) do
        local allied = poses.get(state, "allied")
        local pose = allied or poses.get(state, tag) or poses.get(state, "axis")
        if state == "jagerMove" and runsLikeJager then
            pose = kits.copy(poses.get(state, "jager"))
            pose.extra = nil -- the Jager's mess-tin catch belongs to its kit
        end
        if pose then
            local custom = kit.parts.leftBadge and sleeveBadge(kit, pose)
            if custom or pose ~= allied then poses[state .. "@" .. kit.name] = custom or pose end
        end
    end
    -- Room for the M1 crown and the ends of both boots in the front view.
    poses["dead@" .. kit.name] = { dead = true, size = { 94, 123 } }
    ms.addVariant(kit.name, tag, name)
end

-- The para's webbing and the SS's staggered pouch shapes informed the
-- Ranger's vest. The straps wrap the shoulders and meet the canvas at the back.
local ranger = alliedKit("usRanger", "525940", "81865d", "333b2a", "444b35", "9e9068")
ranger.helmetMark = "ranger"
ranger.parts.leftBadge = { draw = rangerBadge }
ranger.arm.elbowR, ranger.leg.hipR = 4.6, 8.35
ranger.colors.gear, ranger.colors.gearShade = "82734d", "423c2a"
ranger.colors.pouch, ranger.colors.pouchLight = "97815b", "c0ab7b"
ranger.parts.vest = mesh("gearShade", { -17, 5, -16.4, -4.8, -10.4, -8, -2.4, -9.1,
    6.1, -9.6, 14.5, -6.5, 16.1, -0.5, 16.8, 4.6, 11.9, 8.6, -10.7, 8.4 }, "gear")
ranger.parts.vestPocket = canvasPocket("gear", "pouchLight", 8.5, 6.4)
ranger.parts.vestCargo = canvasPocket("pouch", "pouchLight", 10.7, 8.2)
ranger.parts.vestHarness = curve("strap", 2.35, { -13, 10, -17, -1, -7, -6 }, "pouchLight")
ranger.parts.vestReturn = curve("strap", 2.1, { 13.9, 10.3, 16, 0, 5, -6.2 }, "pouchLight")
local function assaultVest(y)
    return { { "vestHarness", 0, y, 0 }, { "vestReturn", 0, y, 0 }, { "vest", 0, y, 0 },
        { "vestPocket", -9.8, y - 4.9, -12 }, { "vestPocket", 0, y - 6.1, -2 },
        { "vestPocket", 9.8, y - 4.8, 12 }, { "vestCargo", -9.8, y + 2.5, -10 },
        { "vestPocket", 0.2, y + 1.8, 2 }, { "vestCargo", 10.1, y + 2.2, 9 } }
end
ranger.body, ranger.proneBody, ranger.crouchBody = assaultVest(-15), assaultVest(-22), assaultVest(-24)
ranger.dead.straps, ranger.dead.beltColor = "aa9569", "6d5c38"
register(ranger)

-- A rifleman's rare elite version (script_costume.lua G.ELITE_LOOKS): the Ranger's assault
-- vest and gear, no orange diamond on the helmet, his division's patch on the sleeve.
local function eliteKit(look, badge)
    local kit = kits.copy(ranger)
    kit.name = look.kit
    kit.helmetMark = nil
    kit.parts.leftBadge = { draw = badge }
    register(kit, false, look.tag, look.name)
end
eliteKit(G.ELITE_LOOKS.us29th, blueGrayBadge)
eliteKit(G.ELITE_LOOKS.usBigRedOne, bigRedOneBadge)

-- MP: clean wool, an unobstructed white web belt and a small duty pouch.
local police = alliedKit("usMP", "626749", "8a8d67", "454a34", "5c593b", "eee9d8")
police.helmetMark = "police"
police.colors.helmet, police.colors.helmetDark, police.colors.helmetLight = "f4efdc", "bab7ac", "ffffff"
police.colors.belt, police.colors.strap = "f5f1df", "e7e1cb"
police.colors.pouch = "c8bea2"
police.colors.bag, police.colors.bagLight = "aaa28c", "c8bea2"
police.parts.leftBadge = { draw = policeBadge }
police.parts.buckle = band(2.1, 1.55, "tin", 0.5)
police.parts.dutyPouch = canvasPocket("pouch", "belt", 5.9, 7.15)
police.parts.dutyWebbing = curve("belt", 4, { -16, 1.5, -5, -2.3, 7, -2.25, 16.1, 1.35 })
police.parts.beltBand = band(15, 1.85, "belt", 1)
police.leg.gaiter, police.leg.gaiterDown = 0.33, 0.19
police.parts.beltPouch.hidden = true
police.body = { { "dutyWebbing", 0, -16.8, 0 }, { "buckle", 0, -18, 0 }, { "dutyPouch", 13, -16, 9 } }
police.proneBody = { { "buckle", 1, -38, 0 }, { "dutyPouch", 12, -38, 8 } }
police.crouchBody = { { "beltBand", 0, -35.5, 0 }, { "buckle", 0, -35.4, 0 }, { "dutyPouch", 12, -37, 8 } }
police.dead.straps, police.dead.belt = "777b57", "feld"
register(police)

-- Replacement: the standard M1 in fresh paint (owner, 2026-11-27: not the oversized
-- one) and a tightly lashed new field pack.
local replacement = alliedKit("usReplacement", "7b7851", "a59e72", "595638", "626347", "b8a679")
replacement.colors.helmet, replacement.colors.helmetDark = "777d55", "4c5236"
replacement.colors.boot, replacement.colors.bootLight = "503224", "a46a43"
replacement.colors.skin, replacement.colors.skinShade = "f5cdb0", "b98360"
replacement.colors.roll, replacement.colors.rollTie = "a99b75", "756649"
replacement.colors.rollLight = "c6b78e"
replacement.colors.shovel, replacement.colors.shovelLight, replacement.colors.wood = "444b37", "74795c", "ad8a58"
replacement.parts.fieldPack = mesh("gearShade", { -13, -10, 11, -10, 15, -6, 15, 7, 10, 10,
    -10, 10, -15, 6, -15, -5 }, "gear")
replacement.parts.fieldFlap = canvasPocket("gear", "rollLight", 22, 7)
replacement.parts.blanket = mesh("roll", { -15.4, -2.7, -12.1, -4.05, 11.9, -3.8, 15, -2,
    15.3, 1, 12.5, 3.65, -12.8, 3.6, -15.3, 1.85 }, "rollLight")
replacement.parts.rollTie = band(0.8, 2.9, "rollTie", 0.5)
replacement.parts.shovel = mesh("shovel", { -3.85, -3.5, 3.85, -3.5, 3.55, 1.5, 0, 5.35, -3.55, 1.5 }, "shovelLight")
replacement.parts.handle = band(0.85, 7.1, "wood", 0.65)
replacement.parts.bladeRidge = curve("shovelLight", 0.9, { 0, -2.6, 0, 0, 0, 2.8 })
replacement.parts.blanketEnd = { kind = "dot", rx = 2.25, tone = "rollTie", shine = "c6b78e", grow = 0, edgeW = 0.9 }
local function fullPack(y)
    return { { "strap", -11, -8, 86 }, { "strap", 11, -8, -86 },
        { "fieldPack", 0, y, 0 }, { "fieldFlap", 0, y + 5, 0 },
        { "blanket", 0, y - 7.4, 0 }, { "blanketEnd", -13.7, y - 7.15, 0 },
        { "rollTie", -9.5, y - 7.4, 0 }, { "rollTie", 8.8, y - 7.4, 0 },
        { "handle", 12, y - 2, -23 }, { "shovel", 15, y + 4.8, -23 }, { "bladeRidge", 15, y + 4.8, -23 } }
end
replacement.body, replacement.crouchBody, replacement.proneBody = fullPack(-20), fullPack(-29), fullPack(-27)
replacement.dead.straps = "a49264"
register(replacement, true)

-- Scout: the I&R platoon's runner ahead of the line (owner, 2026-11-27: the frog-skin
-- version read as German). Plain olive herringbone twill, burlap scrim in the helmet
-- net, travelling light: field glasses in a leather case on a strap, one small pouch,
-- no pack.
local scout = alliedKit("usScout", "707349", "979a6b", "4b4e34", "65683f", "8a7d58")
scout.helmetMark = "scout"
scout.parts.helmet.rx, scout.parts.helmet.ry = 8.35, 9.45
scout.colors.boot, scout.colors.bootLight, scout.colors.sole = "3c3529", "625442", "211f1b"
scout.leg.hipR, scout.leg.kneeR, scout.leg.gaiter = 8.6, 7.4, 0.57
scout.colors.gear, scout.colors.gearShade, scout.colors.flap = "77704b", "49432c", "a49867"
scout.colors.case, scout.colors.caseLight = "5e3f2a", "93673f"
scout.colors.glass, scout.colors.glassLight = "26282a", "5d6266"
scout.parts.binoCase = canvasPocket("case", "caseLight", 7.6, 9.4)
scout.parts.smallPouch = canvasPocket("pouch", "flap", 5.6, 6.3)
scout.parts.beltPouch.hidden = true
scout.parts.caseStrap = curve("case", 1.5, { 12, -1, 5, -10, -10, -19 }, "caseLight")
scout.parts.proneCaseStrap = curve("case", 1.5, { 14, -4, 0, -22, -11, -34 }, "caseLight")
scout.body = { { "beltBand", 0, -18.2, 0 }, { "smallPouch", 12, -18.4, -7 },
    { "caseStrap", 0, 0, 0 }, { "binoCase", -11.6, -17.4, -18 } }
scout.proneBody = { { "smallPouch", 12, -37.5, -7 }, { "proneCaseStrap", 0, 0, 0 }, { "binoCase", -11.2, -32.4, -12 } }
scout.crouchBody = scout.proneBody
scout.colors.bag, scout.colors.bagLight = "66573a", "8f7a51"
scout.dead.belt = "crew"
register(scout, true)

-- Air Corps: leather with knit cuffs and waistband, khaki trousers and shoes.
local air = alliedKit("usAirCorps", "694531", "a57050", "3f2b25", "ab9a72", "b2a17c")
air.colors.helmet, air.colors.helmetDark = "827a51", "57543a"
air.colors.belt, air.colors.boot, air.colors.bootLight = "4b3026", "4f3628", "775644"
air.colors.bag, air.colors.bagLight = "4b392d", "6c5140"
air.parts.helmet.draw = garrisonCap
air.parts.leftBadge = { draw = airBadge }
air.parts.flightWaist = curve("belt", 3.5, { -13.8, 1.4, 0, -3, 13.9, 1.35 }, "uniformLight")
air.parts.yoke = curve("uniformShade", 1.3, { -14, -10, 0, -16, 14, -10 }, "uniformLight")
air.parts.leatherFold = curve("uniformLight", 0.72, { -13.2, -13.75, -8, -11.5, -6.65, -8.2 })
air.parts.beltPouch.hidden = true
air.parts.cuff.tone = "belt"
air.leg.gaiter, air.leg.gaiterDown, air.leg.footLen = 0.72, 0.53, 7.5
air.body = { { "flightWaist", 0, -18.7, 0 }, { "yoke", 0, 0, 0 }, { "leatherFold", 0, 0, 0 } }
air.proneBody = { { "yoke", 0, -5.3, 0 }, { "leatherFold", 0, -4, 0 } }
air.crouchBody = { { "flightWaist", 0, -35.5, 0 }, { "yoke", 0, -7, 0 }, { "leatherFold", 0, -6, 0 } }
air.dead.belt, air.dead.steelHelmet, air.dead.sideCap = "crew", false, "736c46"
register(air)

-- Officer: one of the game's own US riflemen (the 29th's kit: its jacket, trousers,
-- leggings, outlines; owner, 2026-11-27: the first version looked like a third army)
-- with an officer's kit instead of the rifleman's: no pack, a leather belt with a
-- .45 in its holster, field glasses in a leather case like the scout's, shoulder
-- straps, and the officer's white stripe on the back of the helmet; dead, a khaki
-- tie and bars on the collar points.
local officer = kits.copy(kits.allied)
officer.name, officer.gearFlip, officer._handImages = "usOfficer", false, nil
officer.colors.helmetOutline = officer.colors.outline
-- The 29th rifleman's own helmet (the rig's: a soft dark spot toward the front),
-- with the officer's white stripe down the back, shaded with the steel under it
-- (owner, 2026-11-27).
local function mixHex(a, b, t)
    local ar, ag, ab = soldierRig.hex(a)
    local br, bg, bb = soldierRig.hex(b)
    return ar + (br - ar) * t, ag + (bg - ag) * t, ab + (bb - ab) * t
end
officer.parts.helmet.draw = function(kit, rx, ry)
    local c = kit.colors
    color(c.helmetOutline)
    lg.ellipse("fill", 0, 0, rx + kit.ow, ry + kit.ow)
    for i = 0, 8 do
        local t = i / 8
        lg.setColor(mixHex(c.helmet, c.helmetDark, t))
        local k = 1 - t * 0.62
        lg.ellipse("fill", 0, t * ry * 0.28, rx * k, ry * k)
    end
    -- the stripe: from the back rim toward the crown, a little greyer where the steel darkens
    local top, bottom, n = -ry + 0.4, -ry * 0.12, 6
    for i = 0, n - 1 do
        local y = top + (bottom - top) * i / n
        lg.setColor(mixHex(ivory, c.helmetDark, 0.08 + 0.3 * i / n))
        lg.rectangle("fill", -0.95, y, 1.9, (bottom - top) / n + 0.05)
    end
end
officer.colors.case, officer.colors.caseLight, officer.colors.belt = "6d442d", "a8754b", "533e2a"
officer.colors.bag, officer.colors.bagLight = officer.colors.case, officer.colors.caseLight
officer.colors.strap, officer.colors.gearShade = "63452f", "473020"
officer.parts.haversack.hidden = true
officer.crouchGear = {}
officer.parts.binoCase = canvasPocket("case", "caseLight", 7.6, 9.4)
officer.parts.leatherBelt = curve("belt", 3.5, { -15.05, 0.6, 0, -2.75, 15, 0.4 }, "caseLight")
officer.parts.epaulette = { draw = function(kit)
    local c = kit.colors
    patch(c.uniformLight, ink, -3.4, -0.95, 6.8, 1.9, 0.7)
    for _, x in ipairs({ 1.15, 2.35 }) do stroke(silver, 0.7, x, -0.75, x, 0.75) end
end }
officer.colors.grip = "2c2a26"
officer.parts.holster = { draw = function(kit)
    local c = kit.colors
    soldierRig.meshShape({ -2.4, -4.4, 2.4, -4.4, 2.7, 2.6, 0.4, 4.9, -2.7, 2.6 },
        { fill = c.case, light = c.caseLight, edge = ink, edgeW = 1.15, cx = -1, cy = -2 })
    patch(c.grip, ink, -1.5, -6.6, 3, 2.6, 0.6) -- the pistol's grip above the flap
    stroke(c.caseLight, 0.7, -1.6, -2.6, 1.6, -2.6)
end }
officer.parts.binocularStrap = curve("strap", 1.35, { -12, -1, -12, -12, 3, -19, 13, -16 }, "caseLight")
officer.parts.longStrap = curve("strap", 1.55, { -13, -2, -12, -12, 3, -25, 13, -34 }, "caseLight")
officer.parts.beltPouch.hidden = true
officer.torso[#officer.torso + 1] = { "epaulette", -13.3, -9.4, -12 }
officer.torso[#officer.torso + 1] = { "epaulette", 12.3, -9.4, 12 }
-- The rifleman's torso is lighter at both ends (sideLight), which reads as the tops of
-- his shoulders beside the pack; with no pack it showed as a white glow on the shoulder
-- tips (owner, 2026-11-27): plain cloth instead.
officer.parts.torso.sideLight = nil
-- Belt, holster and the glasses' case hang at the hips, under the jacket's back:
-- drawn before the torso so only their lower ends show behind him, and nothing is
-- drawn over the arms (owner: over the shoulders they looked wrong). The glasses'
-- strap runs over the jacket, under the arms.
local under = { { "holster", -11.4, -20.2, -10 }, { "binoCase", 11.6, -19.6, 14 }, { "leatherBelt", 0, -19.5, 0 } }
for i = #under, 1, -1 do table.insert(officer.torso, 1, under[i]) end
officer.torso[#officer.torso + 1] = { "binocularStrap", 0, 0, 0 }
officer.body = {}
officer.proneBody = { { "holster", -13.6, -35.2, -10 }, { "longStrap", 0, 0, 0 }, { "binoCase", 14.6, -33.4, 12 } }
officer.crouchBody = officer.proneBody
-- dead, he has lost the helmet: dark hair, like the game's own riflemen
officer.dead = { belt = "crew", boots = "gaiters", hair = "2a2420", straps = officer.colors.strap,
    beltColor = officer.colors.belt, edge = officer.colors.outline, dy = 4 }
register(officer, true)

-- Intelligence officer (owner, 2026-12-25: "maybe a model for it"; script_usOfficers.lua): no helmet but the officer's
-- service cap, olive with a leather peak and the gold eagle, a tan trench coat with its belt, a leather map case at the
-- hip and field glasses. Nobody else on the field wears light tan from neck to knee.
local intel = kits.copy(officer)
intel.name, intel._handImages = "usIntel", nil
local coat = intel.colors
coat.uniform, coat.uniformLight, coat.uniformShade = "a58e63", "c9b384", "715e3e"
coat.trousers = "94804f"
coat.belt, coat.strap = "4b3524", "5a3d26"
intel.parts.helmet.draw = function()
    color(ink)
    lg.ellipse("fill", 0, 0.6, 11.2, 10.9)
    -- the peak, out over the face, and the light along its edge
    soldierRig.meshShape({ -7.6, 5.4, 0, 6.9, 7.6, 5.4, 6.1, 11.6, 0, 13.6, -6.1, 11.6 }, { fill = "3d2718", light = "7b5132", edge = ink, edgeW = 1.3, cx = -1.5, cy = 9 })
    -- the crown: flat and wider than the head, a crease where it sags
    for i = 0, 6 do
        local t = i / 6
        lg.setColor(mixHex("4d5138", "7f845c", t))
        lg.ellipse("fill", -1.6 * t, -0.6 - 1.7 * t, 10.2 * (1 - 0.6 * t), 9.5 * (1 - 0.6 * t))
    end
    stroke("3a3d2a", 0.9, -8.6, 3.2, -4, 6.1, 0, 6.8, 4, 6.1, 8.6, 3.2)
    color("e3bb55")
    lg.circle("fill", 0, 6.7, 1.55)
end
intel.parts.mapCase = { draw = function()
    patch("6b4528", ink, -5.2, -4.4, 10.4, 8.8, 1)
    patch("ece4c8", "6b4528", -4, -5.6, 8, 2.2) -- a map sticking out
    stroke("a06f42", 0.9, -4.3, -1.2, 4.3, -1.2)
    stroke("c04a35", 0.7, -2.6, -4.6, 0.8, -4.9)
end }
intel.parts.coatSeam = curve("uniformShade", 1.1, { 0, -13, 0.3, -6, 0, 2 }, "uniformLight")
intel.torso[1] = { "mapCase", -12.6, -19.4, -12 } -- (in the holster's place, under the coat's back)
intel.torso[#intel.torso + 1] = { "coatSeam", 0, 0, 0 }
intel.proneBody = { { "mapCase", -13.2, -34.6, -10 }, { "longStrap", 0, 0, 0 }, { "binoCase", 14.6, -33.4, 12 } }
intel.crouchBody = intel.proneBody
intel.dead = { belt = "crew", boots = "gaiters", hair = "4a3a28", straps = coat.strap, beltColor = coat.belt, edge = coat.outline, dy = 4 }
if G.INTEL_LOOK then register(intel, true, G.INTEL_LOOK.tag, G.INTEL_LOOK.name) end

-- Standalone tests that load only costume and look use the simple brassard.
local function armband(kit)
    kit.colors.armband, kit.colors.armbandShade = ivory, "a9a48f"
    kit.arm.bandSide, kit.arm.bandHalfWidth = "right", 3.8 -- (the rig's own band: it follows the sleeve)
    kit.badgeBack = 1.3 -- (the cross in the middle of the band)
    kit.parts.leftBadge = { draw = function()
        color("c8261f")
        lg.rectangle("fill", -2.4, -0.85, 4.8, 1.7)
        lg.rectangle("fill", -0.85, -2.4, 1.7, 4.8)
    end }
    kit.dead.bandSide = "right"
    kit.deadDraw = function()
        color("c8261f")
        lg.rectangle("fill", 64.4, 36.9, 3.8, 1.3)
        lg.rectangle("fill", 65.65, 35.6, 1.3, 3.9)
    end
end

-- look: { kit, tag, name }; change(kit) draws on it. kit.room: px more frame round every pose, for gear that sticks out;
-- kit.firingBody: what is on his back in the four mortar poses, where the tube stands before him. base: the kit it is drawn on, else the plain 29th
G.lookParts = { kit = alliedKit, kits = kits, band = band, curve = curve, mesh = mesh, pocket = canvasPocket, m1 = m1, ink = ink, ivory = ivory } -- (script_allyLooks.lua)
function G.jobLook(look, change, base)
    local kit = base or kits.copy(kits.allied)
    kit.name, kit._handImages = look.kit, nil
    change(kit)
    register(kit, false, look.tag, look.name)
    if kit.deadRoom then -- (px more round the man who lies dead, for a hat; his middle stays where it was)
        poses["dead@" .. kit.name] = { dead = true, size = { 94 + kit.deadRoom, 123 + kit.deadRoom } }
        kit.dead.dy = 4 + kit.deadRoom / 2
    end
    if kit.room or kit.firingBody then G.lookParts.widen(kit) end
end
function G.lookParts.widen(kit)
    for _, state in ipairs(poses.ORDER) do
        local pose = poses.get(state, kit.name)
        if pose and not pose.dead then
            local own, size, room = {}, pose.size or { soldierRig.SIZE, soldierRig.SIZE }, kit.room or 0
            for k, v in pairs(pose) do own[k] = v end
            own.size = { size[1] + room, size[2] + room }
            if kit.firingBody and state:match("^mortar%d") then own.bodyParts = { [kit.name] = kit.firingBody } end
            if kit.poseBody then own.bodyParts = { [kit.name] = kit.poseBody(state, pose) } end -- (gear that looks different in every pose)
            poses[state .. "@" .. kit.name] = own
        end
    end
end
for role, look in pairs(G.ROLE_LOOKS or {}) do
    local own = G.JOB_LOOKS and G.JOB_LOOKS[role]
    if own or role == "medic" then G.jobLook(look, own or armband) end
end

-- The commandos a crowd of yours brings (script_crowd.lua): the engine's own commando kit
-- (red beret, khaki rucksack), as it is; worn by a mark, not a unit (G.COMMANDO).
if kits.commando and G.COMMANDO then
    local commando = kits.copy(kits.commando)
    commando.name = G.COMMANDO.kit
    register(commando, false, G.COMMANDO.tag, G.COMMANDO.name)
end
-- a few px more round every pose of these: a pack, a hand or an elbow was cut off at the edge in some (seen 2026-12-29)
for _, name in ipairs({ "usRanger", "us29th", "usBigRedOne", "usMP", "usReplacement", "usScout", "usAirCorps", "usOfficer", "usIntel", "usCommando" }) do
    local kit = kits[name]
    if kit and not kit.room then
        kit.room = 24
        G.lookParts.widen(kit)
    end
end

-- YOUR PIONEERS (owner, 2026-12-25: "the pioneer style that the game added ... we were just going to make our own",
-- so that "hey, this guy's an engineer" shows). The game's Pionier (pionierVisual.lua) is the idea: a black helmet,
-- sleeves rolled up, a big pack. His arms are skin painted over the finished Wehrmacht picture; ours are drawn that way
-- by the rig, in every pose, on each unit's own uniform (an SS pioneer is still SS). One kit per unit,
-- G.PIONEER_KIT .. the unit's tag; who wears it: script_costume.lua dressPioneers.
local function pioneerPack(kit)
    local c = kit.colors
    local shape = soldierRig.meshShape
    -- a pouch on each side, half behind the pack
    for side = -1, 1, 2 do
        shape({ side * 14, -4, side * 20.5, -4.5, side * 22, -1, side * 21.3, 7.4, side * 14, 8.4 },
            { fill = c.packDark, light = c.packCanvas, edge = ink, edgeW = 1.5, cx = side * 18, cy = 0 })
        stroke(ink, 0.9, side * 15, 1.2, side * 21, 0.6)
    end
    -- the pack: a canvas box, its flap closed over it
    shape({ -15.5, -7, 15.5, -7, 17, -4.5, 16.6, 6.6, 13.5, 9.4, -13.5, 9.4, -16.6, 6.6, -17, -4.5 },
        { fill = c.packCanvas, light = c.packLight, edge = ink, edgeW = 1.7, cx = -3, cy = -0.5 })
    stroke(c.packDark, 1.3, -15.6, 4.2, 0, 5.4, 15.6, 4.2)
    -- the rolled shelter cloth on its outer side
    shape({ -17, -6.2, -18.6, -10, -17, -14.2, 17, -14.2, 18.6, -10, 17, -6.2 },
        { fill = c.packRoll, light = c.packRollLight, edge = ink, edgeW = 1.6, cx = -4, cy = -11 })
    stroke(c.packRollDark, 1, -16.5, -8.4, 16.5, -8.4)
    -- two leather straps round both, each with its buckle
    for _, x in ipairs({ -8.6, 8.6 }) do
        stroke(ink, 4.4, x, -14.6, x, 8.6)
        stroke(c.packLeather, 2.6, x, -14.4, x, 8.4)
        patch("b9b6a6", ink, x - 1.7, 0.4, 3.4, 2.6, 0.5)
    end
    -- the long spade over the roll: wooden shaft, the steel blade past his shoulder
    stroke(ink, 4.6, -24.5, -14.4, 16, -10.6)
    stroke(c.packWood, 2.5, -24, -14.4, 16, -10.6)
    stroke(c.packWoodLight, 0.8, -23, -14.9, 15, -11.3)
    shape({ 14.6, -14.6, 21.5, -15.2, 27.6, -11.2, 29.4, -8.9, 26.7, -7.2, 20.6, -5.3, 14.1, -6.6 },
        { fill = c.packSteel, light = c.packSteelLight, edge = ink, edgeW = 1.5, cx = 20, cy = -11.5 })
end

-- states the game has for its US riflemen only (your men are those underneath) -> the German pose shown for them
local US_STATES = { analyze = "observe", brief = "idle", faustFired = "bazooka1", bazookaFired = "bazooka2", faustToss = "bazooka3" }
local PACK_ROOM = 60

local function pioneerKit(unit)
    local kit = kits.copy(kits[unit])
    kit.name, kit._handImages, kit.gearFlip, kit.gsPioneer = G.PIONEER_KIT .. unit, nil, false, true
    local c = kit.colors
    -- the helmet: blackened steel, the light where the game's helmets have their dark spot
    c.helmet, c.helmetDark, c.helmetOutline = "17191b", "3d4347", "000000"
    kit.parts.helmet = { rx = 8.6, ry = 9.8 }
    -- sleeves rolled above the elbow (the rig's own way, the Sarge's); no smock sleeve or armband over a bare arm
    local arm = kit.arm
    arm.bare, arm.sleeve, arm.cuffSeam = true, 0.6, false
    arm.smockShoulder, arm.forearmTone, arm.forearmShading, arm.bandSide = nil, nil, nil, nil
    kit.parts.cuff = { hidden = true }
    -- the pack instead of the unit's own back gear; its braces stay
    c.packCanvas, c.packLight, c.packDark = "8f6d41", "b8925c", "5f4729"
    c.packRoll, c.packRollLight, c.packRollDark = "56604a", "7d8a68", "3a4232"
    c.packLeather, c.packWood, c.packWoodLight = "4a2d1b", "9a7040", "c69a62"
    c.packSteel, c.packSteelLight = "5b6063", "a3a9ab"
    kit.parts.pioneerPack = { draw = pioneerPack }
    local function back(y)
        return { { "gearShadow", -1, -15.4, 0 }, { "yStrapL", 0, 0, 0 }, { "yStrapR", 0, 0, 0 }, { "pioneerPack", 0, y, 0 } }
    end
    kit.body, kit.proneBody, kit.crouchBody = back(-24), back(-29), back(-28)
    kit.crouchGear, kit.proneGear = {}, nil
    -- on the ground: the helmet still on, the bare forearms, the pack under him
    local dead = kit.dead
    dead.steelHelmet, dead.bareForearms, dead.bandSide, dead.dy = true, true, nil, 8
    kits[kit.name] = kit
    poses.addKit(kit.name, unit, true)
    -- every pose with more room round it: the frames are cut close to the unit's own small gear, and the pack and its
    -- spade stick out further (the game places a frame by its middle, so he stays where he is)
    for _, state in ipairs(poses.ORDER) do
        local pose = poses.get(US_STATES[state] or state, unit)
        if pose then
            local own, size = {}, pose.size or { soldierRig.SIZE, soldierRig.SIZE }
            for k, v in pairs(pose) do own[k] = v end
            own.size = { size[1] + PACK_ROOM, size[2] + PACK_ROOM }
            poses[state .. "@" .. kit.name] = own
        end
    end
    poses["dead@" .. kit.name] = { dead = true, size = { 104, 131 } }
    ms.addVariant(kit.name, "allied") -- (only for the draw: his tag and his name stay his own)
    OURS[kit.name] = true
end
for _, unit in ipairs({ "axis", "volks", "vg", "luft", "feld", "jager", "fj", "frie", "ss" }) do -- (the Volkssturm: sappers only)
    if G.PIONEER_KIT and kits[unit] then pioneerKit(unit) end
end

-- Finish the front-view bodies in the shared dead rig's coordinate space.
-- Keep the same uniforms and equipment when the soldier becomes a ground deco.
local function fieldCollar(c, undershirt)
    local shape = soldierRig.meshShape
    shape({ 34.1, 29.5, 39.3, 28.2, 44.6, 32.6, 51.5, 27.7, 57.9, 30.2, 55.4, 47.5, 41.5, 53.7, 34.6, 46 },
        { fill = c.uniform, edge = c.uniformShade, edgeW = 0.9 })
    color(undershirt)
    lg.polygon("fill", 41.1, 29.6, 46, 37, 51.4, 29.6, 46.3, 31.8)
    color(c.uniformLight)
    lg.polygon("fill", 36.7, 30, 41, 28.9, 45, 35.6, 41.1, 35.2)
    lg.polygon("fill", 47.1, 36.2, 50.6, 28.9, 55.1, 30.1, 52.3, 35.1)
end

local function drawDeadPack(c)
    soldierRig.meshShape({ 25.7, 32, 31.45, 27.1, 55.9, 27.8, 62.5, 33,
        64.7, 48.7, 57.6, 58.4, 29.5, 56.1, 23.4, 49.6, 24.25, 41.4 },
        { fill = c.gear, light = c.rollTie, edge = ink, edgeW = 1.7 })
    patch(c.roll, ink, 25, 25.2, 34.5, 6.1, 2.9)
    stroke(c.rollTie, 1.55, 29.65, 25.7, 29.95, 31)
    stroke(c.rollTie, 1.55, 54.25, 25.7, 54.05, 31.1)
    stroke(ink, 3.5, 24, 37.7, 22.05, 46.05, 20.6, 53.2)
    stroke(c.wood, 1.6, 24, 37.7, 22.05, 46.05, 20.6, 53.2)
    soldierRig.meshShape({ 16.5, 51.6, 23.3, 53.4, 22.7, 57.35, 18.9, 60.5, 15.2, 55.65 },
        { fill = c.shovel, light = c.shovelLight, edge = ink, edgeW = 1.25 })
end

-- a pioneer's pack under his body: the roll and the box past his shoulders, the spade out beside them
local function drawDeadPioneerPack(c)
    stroke(ink, 4.4, 17.5, 57.5, 27, 30)
    stroke(c.packWood, 2.3, 17.8, 56.8, 27, 30)
    soldierRig.meshShape({ 13.6, 55.4, 21.4, 58, 20.4, 64.4, 15.2, 69.6, 11, 63 },
        { fill = c.packSteel, light = c.packSteelLight, edge = ink, edgeW = 1.4 })
    soldierRig.meshShape({ 24, 31, 30, 26.4, 60.5, 26.4, 66, 31, 67.6, 52, 61, 58.4, 28.5, 57, 22.6, 51 },
        { fill = c.packCanvas, light = c.packLight, edge = ink, edgeW = 1.7 })
    patch(c.packRoll, ink, 25, 22.6, 40, 6.6, 3)
    for _, x in ipairs({ 30.5, 57 }) do
        stroke(ink, 3.6, x, 22.4, x, 30)
        stroke(c.packLeather, 2, x, 22.6, x, 30)
    end
end

-- the dead Volkssturm man has his felt hat on (the engine's civilian body, all or nothing): his helmet over it
local function drawDeadHelmet(c)
    soldierRig.meshShape({ 25, 13.4, 29.4, 9, 30.4, 2.2, 34.6, -2.4, 43.8, -3, 50, -1.6, 53.8, 2.4, 55.2, 7,
        58.4, 9.6, 58, 11.4, 50.4, 11.4, 44.1, 13.2, 37.9, 16.4, 27, 16.4 },
        { fill = c.helmet, light = c.helmetDark, edge = ink, edgeW = 1.3, cx = 47, cy = 3 })
    stroke(c.helmetOutline, 1.15, 31, 13.8, 38.4, 13.7, 44.8, 11, 53, 9.8)
end

-- the assault kit's body on the ground: the shoulder patch, the vest's pouches, and the
-- Ranger's helmet diamond (the other elite looks have none)
local function assaultDead(helmetDiamond, badge)
    return function(c)
        if helmetDiamond then diamond(33.2, 6.4) end -- up on the dome's side, level with the crown
        lg.push()
        lg.translate(65.5, 37.5)
        lg.rotate(math.pi / 2) -- on the shoulder seam, lying wide as in the photos
        badge()
        lg.pop()
        soldierRig.meshShape({ 30.45, 38.4, 37.05, 36.8, 43.8, 40, 50.85, 40.3, 56.5, 37.6, 61.6, 39.4,
            62.05, 53.55, 57.05, 55.4, 35, 55.25, 29.3, 53.2 },
            { fill = c.gear, light = c.pouch, edge = ink, edgeW = 1.3 })
        for _, x in ipairs({ 35.3, 45.5, 56 }) do
            patch(c.pouch, ink, x - 3.9, 42.8, 7.8, 9.15, 1.2)
            stroke(c.pouchLight, 1.15, x - 3.1, 44.4, x, 45.4, x + 3.1, 44.1)
            color(c.gearShade)
            lg.circle("fill", x, 46.7, 0.75)
        end
    end
end

local deadDetails = {
    usRanger = assaultDead(true, rangerBadge),
    us29th = assaultDead(false, blueGrayBadge),
    usBigRedOne = assaultDead(false, bigRedOneBadge),
    usMP = function(c)
        lg.push()
        lg.translate(49.5, 8.55)
        lg.scale(0.81)
        policeBadge()
        lg.pop()
        lg.push()
        lg.translate(66.8, 37.6)
        policeBadge()
        lg.pop()
        stroke(ink, 4.6, 31.05, 48, 39.1, 49.6, 48, 50.25, 59.65, 47.85)
        stroke(c.belt, 2.55, 31.05, 48, 39.1, 49.6, 48, 50.25, 59.65, 47.85)
        patch("a4a699", ink, 44.45, 47.8, 5.2, 4.2, 0.55)
        stroke(ivory, 0.85, 45.2, 48.7, 48.7, 48.7)
    end,
    usReplacement = function(c)
        stroke(c.bootLight, 1, 34, 106.8, 40, 106.8)
        stroke(c.bootLight, 1, 61.1, 108, 64.15, 109.3)
    end,
    usScout = function(c)
        fieldCollar(c, c.uniformShade)
        -- the field glasses hang on the chest from a thin neck strap
        stroke(ink, 2.2, 40.2, 30.5, 42.4, 38.6)
        stroke(ink, 2.2, 51.6, 30.5, 49.6, 38.6)
        stroke(c.case, 1.1, 40.2, 30.5, 42.4, 38.6)
        stroke(c.case, 1.1, 51.6, 30.5, 49.6, 38.6)
        patch(c.glass, ink, 40.2, 38.2, 4.9, 7.2, 1.6)
        patch(c.glass, ink, 47, 38.2, 4.9, 7.2, 1.6)
        patch(c.glassLight, c.glass, 45, 39.6, 2.1, 2.2, 0.5)
        stroke(c.glassLight, 0.8, 41.4, 39.4, 41.4, 41.6)
        stroke(c.glassLight, 0.8, 48.2, 39.4, 48.2, 41.6)
        -- the case's strap across him to the hip
        stroke(ink, 3.05, 37, 30.1, 43.7, 47, 51.3, 51.8, 61.8, 55.3)
        stroke(c.case, 1.65, 37, 30.1, 43.7, 47, 51.3, 51.8, 61.8, 55.3)
        stroke("777954", 0.75, 33.5, 8.6, 44, 1.2, 51, 7)
        stroke("8d8960", 0.7, 37.6, 2, 44.2, 10.5, 51, 4.3)
        lg.push()
        lg.translate(43.5, 5.4)
        lg.scale(0.75)
        scrim()
        lg.pop()
    end,
    usAirCorps = function(c)
        fieldCollar(c, "967e54")
        lg.push()
        lg.translate(65.7, 37.4)
        airBadge()
        lg.pop()
        stroke(c.uniformShade, 4.15, 32.2, 59.2, 45.6, 60.1, 61, 58.7)
        stroke(c.uniformLight, 0.85, 48.1, 36.7, 47.8, 51.7, 47.6, 57.7)
        patch(c.uniformShade, c.uniform, 36.7, 43.4, 6.4, 2.1, 0.55)
        patch(c.uniformShade, c.uniform, 52, 43.4, 5.1, 2.1, 0.55)
    end,
    usOfficer = function(c)
        fieldCollar(c, "91815c")
        -- khaki tie, and the captain's bars on both collar points
        lg.setColor(soldierRig.hex("5e4a2e"))
        lg.polygon("fill", 45.2, 31.6, 47.2, 31.6, 47.9, 39.2, 46.2, 41.2, 44.5, 39.2)
        stroke(ink, 0.7, 45.2, 31.6, 44.5, 39.2, 46.2, 41.2, 47.9, 39.2, 47.2, 31.6)
        local function bars(x, y, half)
            for _, dx in ipairs({ -0.95, 0.95 }) do
                stroke(ink, 1.7, x + dx, y - half, x + dx, y + half)
                stroke(silver, 0.95, x + dx, y - half, x + dx, y + half)
            end
        end
        bars(39.4, 31.2, 1.5) -- collar points
        bars(52.6, 31.2, 1.5)
        stroke(ink, 2.8, 39, 28.5, 38.8, 36, 44.8, 44, 51.7, 36.5, 52.7, 29)
        stroke(c.caseLight, 1.35, 39, 28.5, 38.8, 36, 44.8, 44, 51.7, 36.5, 52.7, 29)
        patch("3e3c33", ink, 40.2, 42.8, 3.5, 6.35, 0.9)
        patch("3e3c33", ink, 46, 42.8, 3.5, 6.35, 0.9)
        stroke(c.caseLight, 1.6, 61.2, 53.5, 66.6, 52.1)
    end,
}

if G.lookParts then G.lookParts.dead = deadDetails end
local function deadArt(kit, pose, draw)
    local height = pose and pose.size and pose.size[2] or 116
    lg.push("all")
    lg.translate(-47, -height / 2 + (kit.dead.dy or 0))
    draw(kit.colors)
    lg.pop()
end

local orig = soldierDead.draw
function soldierDead.draw(kit, pose)
    if kit.name == "usReplacement" then deadArt(kit, pose, drawDeadPack) end
    if kit.gsPioneer then deadArt(kit, pose, drawDeadPioneerPack) end
    orig(kit, pose)
    if kit.gsPioneer and kit.dead.civilian then deadArt(kit, pose, drawDeadHelmet) end
    local details = deadDetails[kit.name] or kit.deadDraw
    if details then deadArt(kit, pose, details) end
end

-- Flames and charred bodies are shared game effects. Do not replace those
-- states with the engine's idle fallback for unrecognised variant poses.
if ms.variantFrame then
    local orig = ms.variantFrame
    function ms.variantFrame(soldier)
        if soldier and OURS[soldier.modularVariant] then
            local state = soldier.state
            if state == "deadBBQ" or (state and state:match("^buringMan%d+$")) then return end
        end
        return orig(soldier)
    end
end
