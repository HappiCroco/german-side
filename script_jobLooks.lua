-- US aid man and 60 mm mortar crew, on the ordinary 29th rifleman (G.jobLook).
germanSide = germanSide or {}
local lg = love.graphics

local function color(hex)
    lg.setColor(soldierRig.hex(hex))
end

local function stroke(hex, width, ...)
    color(hex)
    lg.setLineWidth(width)
    lg.setLineJoin("bevel")
    lg.line(...)
end

local function cross(x, y, r)
    color("bd211c")
    lg.rectangle("fill", x - r, y - r / 3, 2 * r, 2 * r / 3)
    lg.rectangle("fill", x - r / 3, y - r, 2 * r / 3, 2 * r)
end

-- Match the rig's plain helmet under the emblem, including its forward shadow.
local function medicHelmet(kit, rx, ry)
    local c = kit.colors
    color(c.helmetOutline or c.outline)
    lg.ellipse("fill", 0, 0, rx + kit.ow, ry + kit.ow)
    local r, g, b = soldierRig.hex(c.helmet)
    local dr, dg, db = soldierRig.hex(c.helmetDark)
    for i = 0, 8 do
        local t = i / 8
        local scale = 1 - 0.62 * t
        lg.setColor(r + (dr - r) * t, g + (dg - g) * t, b + (db - b) * t, 1)
        lg.ellipse("fill", 0, t * ry * 0.28, rx * scale, ry * scale)
    end
    color("d4cfb6")
    lg.circle("fill", 0, -0.6, 7)
    color("f5f1dc")
    lg.circle("fill", -0.4, -1.1, 6.4)
    cross(0, -0.7, 5.2)
end

-- A soft canvas field bag. The top folds over the body between two fastening tabs.
local function satchel(k)
    local edge = k.colors.outline
    soldierRig.meshShape({ -13,-3, -11,-6, 9,-6, 12.5,-4, 13,3, 11,6,
        4,6.6, -9,6.2, -12,5 }, { fill = "78613c", light = "ad935d",
        edge = edge, edgeW = 1.8, cx = -4, cy = 2 })
    soldierRig.meshShape({ -12,-4, -10,-6.2, -3,-6.8, 9,-6.3, 12,-4,
        11,0.5, 6,2, -5,2.3, -11,1 }, { fill = "968054", light = "c5b27f",
        edge = "50432e", edgeW = 1.2, cx = -4, cy = -4 })
    for _, x in ipairs({ -7, 7 }) do
        stroke("57472e", 3.4, x,-2, x,4.3)
        stroke("aa915e", 2, x,-2, x,3.7)
        color("433c2b")
        lg.circle("fill", x, 2.4, 0.85)
    end
    stroke("5a4a32", 1.6, -4,-6, -3,-8, 3,-8, 4,-6)
end

local function medic(kit)
    kit.colors.armband, kit.colors.armbandShade = "f5f1de", "b2ac95"
    kit.arm.bandSide, kit.arm.bandHalfWidth = "right", 4.2 -- screen right is his left
    kit.badgeBack = 1.3
    kit.parts.leftBadge = { draw = function() cross(0, 0, 3) end }
    kit.parts.helmet.draw = medicHelmet
    kit.dead.bandSide = "right"
    kit.deadDraw = function() cross(66.3, 37.5, 2.1) end
    kit.parts.haversack.hidden = true
    kit.gearFlip, kit.crouchGear = false, {}
    kit.parts.satchel = { draw = satchel }
    local function carry(y)
        return { { "strap", -12, y / 2, 90, rx = -y / 2 },
            { "strap", 11, y / 2, 90, rx = -y / 2 },
            { "satchel", -1, y, -5 } }
    end
    kit.body, kit.proneBody, kit.crouchBody = carry(-21), carry(-29), carry(-25)
end

local function mortarman(kit)
    kit.gearFlip, kit.crouchGear, kit.room = false, {}, 24
    kit.parts.haversack.hidden = true
    -- The same prop as mortar1–4, turned across the shoulders.
    kit.parts.tube = { draw = function(k)
        soldierProps.draw(k, { "mortar", -16, 0, -90, base = 34 })
    end }
    local function sling(y)
        return { { "strap", -10, y / 2, 90, rx = -y / 2 },
            { "strap", 11, y / 2, 90, rx = -y / 2 },
            { "tube", 0, y, -7 },
            { "strap", 10, y - 1.2, 83, rx = 4.3, ry = 1.3 } }
    end
    kit.body, kit.proneBody, kit.crouchBody = sling(-21), sling(-29), sling(-25)
    kit.firingBody = { { "strap", -12, -7, 90 }, { "strap", 11, -7, 90 } }
end

germanSide.JOB_LOOKS = { medic = medic, mortar = mortarman }
