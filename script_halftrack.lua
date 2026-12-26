-- =========================================================
-- GERMAN SIDE: YOUR HALFTRACK'S UPGRADES ON THE Sd.Kfz. 251 (step 10)
-- Your halftrack is drawn as the game's own 251 (script_vehicleLooks.lua). Its
-- upgrades are separate pictures the game lays over the US body: the module
-- crates (1 combat ambulance, 2 HQ radio, 3 heavy mortar) and the mounts on a
-- ring (1 quad .50, 2 T19 howitzer) with their gunner. They are placed for the
-- US body's bed, so here they are moved onto the 251's bed (both sprites are
-- drawn at the same scale: 84 and 86 px wide). The radio crate is painted
-- panzer grey with a cross over its US star, the mortar's US crewman is the
-- game's German rifleman, the T19 is painted grey, and the quad .50 becomes the
-- 251/21 "Drilling": three MG 151 behind a shield, our own top-down drawing
-- (owner's War Thunder reference, 2026-11-27). The mount gunner is the 251's own
-- German gunner. Built once, from the game's pictures, the first time an
-- upgraded halftrack is drawn.
-- tools/halftrackPreview draws the US halftrack and ours side by side.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

-- where things sit, in pixels from the centre of each sprite (front = +y):
-- the US bed (centre of the module crates, halfTrackModule1.png) and the ring
-- mount's pivot (the game draws the body 50 px lower when a mount is on,
-- drawFiles.lua ~881, so the pivot is 50 px behind the body's centre)
G.HT = {
    usBed = { -1.5, -63.5 },
    usMount = { 0, -50 },
    -- the 251's open compartment; chosen so every move below is whole pixels: a picture
    -- moved by half a pixel is resampled and comes out blurred (owner saw it, 2026-11-27)
    sdkfzBed = { -1.5, -44.5 },
}

local function isPicture(v)
    return type(v) == "userdata" and type(v.typeOf) == "function" and v:typeOf("Drawable")
end

-- The 251's gunner picture is smaller than the game's US crewmen (25 x 21 px against
-- 28 x 31 for the mortar man and 31 x 25 for the mount gunner): grown to match (owner
-- saw it, 2026-11-27).
local GUNNER_SCALE = 1.2

-- a canvas w x h with picture drawn at (x, y) (or drawn by place(lg) instead), then
-- optional pixel work on it
local function compose(w, h, picture, x, y, after, place)
    local lg = love.graphics
    local canvas = lg.newCanvas(w, h)
    lg.push("all")
    lg.origin()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 0)
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("alpha")
    if place then
        place(lg)
    else
        lg.draw(picture, math.floor(x + 0.5), math.floor(y + 0.5)) -- whole pixels: no resampling blur
    end
    if after then after(lg) end
    lg.pop()
    return canvas
end

-- the same picture in panzer grey: each pixel's brightness, tinted cool grey
local function grey(picture)
    local w, h = picture:getDimensions()
    local data = compose(w, h, picture, 0, 0):newImageData()
    data:mapPixel(function(_, _, r, g, b, a)
        local l = 0.30 * r + 0.59 * g + 0.11 * b
        return l * 0.94, l * 0.99, l * 1.02, a
    end)
    return love.graphics.newImage(data)
end

-- a Balkenkreuz centred on (x, y), arm length s
local function cross(lg, x, y, s)
    lg.setColor(1, 1, 1, 1)
    lg.rectangle("fill", x - s, y - s * 0.32, s * 2, s * 0.64)
    lg.rectangle("fill", x - s * 0.32, y - s, s * 0.64, s * 2)
    lg.setColor(0, 0, 0, 1)
    lg.rectangle("fill", x - s * 0.8, y - s * 0.16, s * 1.6, s * 0.32)
    lg.rectangle("fill", x - s * 0.16, y - s * 0.8, s * 0.32, s * 1.6)
end

-- shapes drawn at 4x and halved twice (smooth edges), into a w x h picture
local function drawn(w, h, drawFn)
    local lg = love.graphics
    local big, half, out = lg.newCanvas(w * 4, h * 4), lg.newCanvas(w * 2, h * 2), lg.newCanvas(w, h)
    big:setFilter("linear", "linear")
    half:setFilter("linear", "linear")
    lg.push("all")
    lg.origin()
    lg.setCanvas(big)
    lg.clear(0, 0, 0, 0)
    lg.scale(4, 4)
    drawFn(lg)
    lg.origin()
    lg.setBlendMode("alpha", "premultiplied")
    lg.setColor(1, 1, 1, 1)
    lg.setCanvas(half)
    lg.clear(0, 0, 0, 0)
    lg.draw(big, 0, 0, 0, 0.5, 0.5)
    lg.setCanvas(out)
    lg.clear(0, 0, 0, 0)
    lg.draw(half, 0, 0, 0, 0.5, 0.5)
    lg.pop()
    return out
end

local function hex(s)
    return tonumber(s:sub(1, 2), 16) / 255, tonumber(s:sub(3, 4), 16) / 255, tonumber(s:sub(5, 6), 16) / 255, 1
end

-- Bake a soft off-centre reflection and darker edges into each metal face.
-- Local coordinates keep the light aligned with the part when mirrored.
local metalShader
local function metal(lg, colour, x, y, w, h)
    if not metalShader then
        metalShader = lg.newShader([[
            varying vec2 uv;
            #ifdef VERTEX
            uniform vec4 bounds;
            vec4 position(mat4 transform_projection, vec4 vertex) {
                uv = (vertex.xy - bounds.xy) / bounds.zw;
                return transform_projection * vertex;
            }
            #endif
            #ifdef PIXEL
            vec4 effect(vec4 colour, Image tex, vec2 tc, vec2 sc) {
                vec2 p = uv - vec2(0.42, 0.40);
                float shine = exp(-18.0 * p.x * p.x - 5.0 * p.y * p.y);
                float shade = 0.98 - 0.56 * dot(p, p);
                return vec4(colour.rgb * shade + vec3(0.105 * shine), colour.a);
            }
            #endif
        ]])
    end
    -- LÖVE batches shape vertices in canvas space, including the 4x scale.
    local x0, y0 = lg.transformPoint(x, y)
    local x1, y1 = lg.transformPoint(x + w, y + h)
    metalShader:send("bounds", { x0, y0, x1 - x0, y1 - y0 })
    lg.setShader(metalShader)
    lg.setColor(hex(colour))
end

-- Mount coordinates are relative to the traverse pivot, muzzle toward +y.
local STEEL, ARMOUR, LIGHT = "303b41", "47555e", "56636a"

local function mount(lg, centre, radius)
    lg.translate(centre, centre)
    lg.setLineJoin("bevel")
    lg.setLineWidth(1.5)
    local function plate(colour, ...)
        local points = { ... }
        local left, top, right, bottom = points[1], points[2], points[1], points[2]
        for i = 3, #points, 2 do
            left, right = math.min(left, points[i]), math.max(right, points[i])
            top, bottom = math.min(top, points[i+1]), math.max(bottom, points[i+1])
        end
        metal(lg, colour, left, top, right - left, bottom - top)
        lg.polygon("fill", points)
        lg.setShader()
        lg.setColor(0, 0, 0, 1)
        lg.polygon("line", ...)
    end
    metal(lg, STEEL, -radius, -radius, 2 * radius, 2 * radius)
    lg.circle("fill", 0, 0, radius)
    lg.setShader()
    lg.setColor(0, 0, 0, 1)
    lg.circle("line", 0, 0, radius)
    return plate
end

-- 251/21 Drilling. A single folded shield around the three guns.
local function drilling(lg)
    local plate = mount(lg, 75, 20)
    plate(ARMOUR, -18,-8, -11,-14, 11,-14, 18,-8, 18,10, -18,10)
    for _, x in ipairs({ -10, 0, 10 }) do
        plate(STEEL, x-3,-8, x+3,-8, x+3,11, x-3,11)
        plate(STEEL, x-1.3,11, x+1.3,11, x+1.3,52, x-1.3,52)
        plate(ARMOUR, x-2,46, x+2,46, x+2,52, x-2,52)
    end
    plate(ARMOUR, -28,-10, -22,-12, -17,9, -23,17)
    plate(ARMOUR, 28,-10, 22,-12, 17,9, 23,17)
    plate(LIGHT, -23,17, -17,9, 17,9, 23,17, 17,20, -17,20)
end

-- 251/22 PaK 40. Only the gun and its swept shield traverse.
local PAK_SIZE = 340
local function pak40(lg)
    local plate = mount(lg, PAK_SIZE / 2, 18)
    plate(STEEL, -8,-11, 8,-11, 14,5, 12,25, -12,25, -14,5)
    plate(LIGHT, -7,-15, 7,-15, 7,-3, -7,-3)
    plate(ARMOUR, -6,-3, 6,-3, 6,25, -6,25)
    -- Broad armour faces with short returns at the outer corners.
    for _, side in ipairs({ -1, 1 }) do
        lg.push()
        lg.scale(side, 1)
        plate(STEEL, 32,12, 35,5, 39,7, 38,20)
        plate(ARMOUR, 0,23, 32,12, 38,20, 32,24, 0,36)
        lg.pop()
    end
    plate(ARMOUR, -3,36, 3,36, 2.3,146, -2.3,146)
    plate(LIGHT, -9,20, 9,20, 7,36, 5,41, -5,41, -7,36)
    plate(STEEL, -5,144, 5,144, 5,155, -5,155)
    lg.line(-5,149.5, 5,149.5)
end

-- the made looks for script_vehicleLooks.lua: look name -> its parts (Body, Turret...)
G.MADE_LOOKS = G.MADE_LOOKS or {}

-- 251 with a module crate in its bed
G.MADE_LOOKS.sdkfzBed = function()
    local body = rawget(_G, "sdkfzBody")
    if not isPicture(body) then return nil end
    local ht = G.HT
    local dx, dy = ht.sdkfzBed[1] - ht.usBed[1], ht.sdkfzBed[2] - ht.usBed[2]
    local parts = { Body = body, Turret = rawget(_G, "sdkfzTurret"), Gunner = rawget(_G, "sdkfzGunner") }
    for n = 1, 3 do
        local module = rawget(_G, "halfTrackModule" .. n)
        if isPicture(module) then
            local w, h = module:getDimensions()
            local after = nil
            if n == 3 then
                -- the mortar's crewman (a US helmet and pack, upper left of the tube) cleared,
                -- the 251's own German gunner (owner's pick) in his place, turned to the tube
                -- (the gunner faces +y; his middle is (124.5, 117.5) of his 250 px picture)
                local gunner = rawget(_G, "sdkfzGunner")
                after = function(lg)
                    -- clear everything left of the tube and above its muzzle (the US soldier
                    -- covers x 136-164, y 80-111; the tube starts at x 160, y 101)
                    lg.setBlendMode("replace")
                    lg.setColor(0, 0, 0, 0)
                    lg.rectangle("fill", 128 + dx, 70 + dy, 31, 50)
                    lg.rectangle("fill", 159 + dx, 70 + dy, 11, 31)
                    lg.setBlendMode("alpha")
                    lg.setColor(1, 1, 1, 1)
                    if isPicture(gunner) then
                        lg.draw(gunner, 152 + dx, 96 + dy, -0.7, GUNNER_SCALE, GUNNER_SCALE, 124.5, 117.5)
                    end
                end
            end
            if n == 2 then
                module = grey(module)
                -- the radio crate's US star (on the crate's middle) under a grey plate with a cross
                after = function(lg)
                    local x, y = w / 2 - 3 + dx, h / 2 - 65 + dy
                    metal(lg, "5c6361", x - 19, y - 19, 38, 38)
                    lg.rectangle("fill", x - 19, y - 19, 38, 38, 3, 3)
                    lg.setShader()
                    lg.setColor(0, 0, 0, 1)
                    lg.setLineWidth(1.5)
                    lg.rectangle("line", x - 19, y - 19, 38, 38, 3, 3)
                    cross(lg, x, y, 11)
                end
            end
            parts["Module" .. n] = compose(w, h, module, dx, dy, after)
        end
    end
    return parts
end

-- 251 carrying a ring mount (quad .50 or T19): the body moved so the mount's pivot is
-- its centre (the game's 50 px shift only applies to its own halftrack tag)
G.MADE_LOOKS.sdkfzMount = function()
    local body = rawget(_G, "sdkfzBody")
    if not isPicture(body) then return nil end
    local ht = G.HT
    local px = ht.sdkfzBed[1] + ht.usMount[1] - ht.usBed[1]
    local py = ht.sdkfzBed[2] + ht.usMount[2] - ht.usBed[2]
    local bw, bh = body:getDimensions()
    local W, H = bw + 2 * math.ceil(math.abs(px)), bh + 2 * math.ceil(math.abs(py))
    local parts = { Body = compose(W, H, body, W / 2 - (bw / 2 + px), H / 2 - (bh / 2 + py)) }
    parts.SecondTurret1 = drilling and drawn(150, 150, drilling) or nil -- the quad .50 -> the Drilling
    parts.SecondTurret2 = drawn(PAK_SIZE, PAK_SIZE, pak40) -- the T19 howitzer -> the 251/22's PaK 40
    -- the mount's gunner: the 251's German MG gunner, put where the US one stands
    local usGunner, deGunner = rawget(_G, "halfTrackSecondTurretGunner"), rawget(_G, "sdkfzGunner")
    if isPicture(usGunner) and isPicture(deGunner) then
        local w, h = usGunner:getDimensions()
        -- US gunner's middle: (73.5, 46.5) of 150; the 251 gunner's: (124.5, 117.5) of 250
        parts.SecondTurretGunner = compose(w, h, deGunner, 0, 0, nil, function(lg)
            lg.draw(deGunner, 73.5, 46.5, 0, GUNNER_SCALE, GUNNER_SCALE, 124.5, 117.5)
        end)
    else
        parts.SecondTurretGunner = usGunner
    end
    parts.Gunner = rawget(_G, "sdkfzGunner")
    return parts
end

-- ---------------------------------------------------------------- the PaK 40's arc
-- The game turns every mount all the way round. The 251/22's PaK 40 only traverses
-- over the front (owner, 2026-11-27), so on your halftrack with the T19 upgrade
-- (secondTurret 2) the mount stays within G.PAK_ARC of the hull's heading; a target
-- outside it makes the halftrack, once parked, turn its whole body toward it (like a
-- StuG), and the gun fires when the target is back inside the arc. Mount and hull
-- angles share one convention (the picture's front is +y; drawFiles.lua ~884/894), so
-- "straight ahead" is a mount rotation equal to the hull's rotation.
G.PAK_ARC = math.rad(25)
local TWO_PI = 2 * math.pi
local FACE_TIMEOUT = 10 -- seconds a turn toward a target may take before it is dropped

local function wrap(a) -- an angle difference into -pi..pi
    return (a + math.pi) % TWO_PI - math.pi
end

local function normal(a) -- an angle into 0..2pi, the game's range
    return a % TWO_PI
end

local function limited(v)
    return G.active and G.active() and type(v) == "table" and v.faction == "allied" and v.tag == "halfTrack"
        and v.secondTurret == 2 and type(v.rotation) == "number"
end

-- angle limited to the arc around the hull's heading
local function inArc(v, angle)
    local d = wrap(angle - v.rotation)
    if d > G.PAK_ARC then d = G.PAK_ARC elseif d < -G.PAK_ARC then d = -G.PAK_ARC end
    return normal(v.rotation + d)
end

-- The game's aiming and firing for the mount (secondTurretMainGunActions*) fires once
-- the mount is turned to the target. A target outside the arc: the mount goes to the
-- arc's edge, the hull is asked to turn (G.updatePakArc), and the game's call is
-- skipped (no shot). Returns true when the call must be skipped.
local function outsideArc(veh, target)
    if not limited(veh) or type(target) ~= "table" or type(target.x) ~= "number" then return false end
    local bearing = math.atan2(veh.y - target.y, veh.x - target.x) + 1.5 -- the game's own formula
    if math.abs(wrap(bearing - veh.rotation)) <= G.PAK_ARC then
        veh.gsFace = nil
        return false
    end
    veh.gsFace, veh.gsFaceTime = normal(bearing), FACE_TIMEOUT
    veh.secondTurretIntendedRotation = inArc(veh, bearing)
    return true
end

local vanillaMountVsInfantry = secondTurretMainGunActionsVsInfantry
function secondTurretMainGunActionsVsInfantry(veh, tgt, ...)
    if outsideArc(veh, player.deployedTroops and player.deployedTroops[tgt]) then return end
    return vanillaMountVsInfantry(veh, tgt, ...)
end

local vanillaMountVsVehicles = secondTurretMainGunActionsVsVehicles
function secondTurretMainGunActionsVsVehicles(veh, tgt, ...)
    if outsideArc(veh, player.deployedVehicles and player.deployedVehicles[tgt]) then return end
    return vanillaMountVsVehicles(veh, tgt, ...)
end

-- every frame, after the game: the mount kept inside the arc (also when idle, so the
-- gun rests pointing ahead), and a parked halftrack turned toward a target it can't reach
function G.updatePakArc(dt)
    local list = type(player) == "table" and player.deployedVehicles
    if type(list) ~= "table" then return end
    for _, v in ipairs(list) do
        if limited(v) and (tonumber(v.dead) or 0) == 0 then
            if type(v.secondTurretCurrentRotation) == "number" then
                v.secondTurretCurrentRotation = inArc(v, v.secondTurretCurrentRotation)
            end
            if type(v.secondTurretIntendedRotation) == "number" then
                v.secondTurretIntendedRotation = inArc(v, v.secondTurretIntendedRotation)
            end
            if v.gsFace then
                v.gsFaceTime = (v.gsFaceTime or 0) - dt
                local parked = (v.moving or 0) == 0 and (v.currentSpeed or 0) <= 0
                local d = wrap(v.gsFace - v.rotation)
                if v.gsFaceTime <= 0 or math.abs(d) < math.rad(2) then
                    v.gsFace = nil
                elseif parked then
                    local step = (tonumber(v.pivotSpeed) or 0.5) * dt
                    if math.abs(d) <= step then
                        v.rotation = normal(v.gsFace)
                        v.gsFace = nil
                    else
                        v.rotation = normal(v.rotation + (d > 0 and step or -step))
                    end
                    -- the game steers by intendedRotation when it drives: keep them agreeing
                    v.intendedRotation = v.rotation
                end
            end
        end
    end
end

local vanillaLoveUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaLoveUpdate and vanillaLoveUpdate(dt, ...) }
    if type(dt) == "number" and dt > 0 then
        local ok, err = pcall(G.updatePakArc, dt)
        if not ok and not G.pakArcError then
            G.pakArcError = true
            print("[germanSide] PaK 40 arc failed: " .. tostring(err))
        end
    end
    return unpack(results)
end

return G
