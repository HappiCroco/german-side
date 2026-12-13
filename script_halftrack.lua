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

local function part(lg, kind, fill, ...)
    lg.setColor(hex(fill))
    if kind == "poly" then lg.polygon("fill", ...) else lg.rectangle("fill", ...) end
    lg.setColor(0, 0, 0, 1)
    lg.setLineWidth(1.5)
    if kind == "poly" then lg.polygon("line", ...) else lg.rectangle("line", ...) end
end

-- The 251/21 Drilling seen from above, on the game's 150 x 150 mount picture (pivot in
-- the middle, front = +y like halfTrackSecondTurret.png): a turntable, three MG 151 side
-- by side with ammo boxes outboard, a front shield with its side wings, the barrels
-- reaching past it. Panzer grey, black outlines like the game's sprites.
local function drilling(lg)
    local GREY, DARK, LIGHT, STEEL = "6f7773", "414643", "a3aba6", "2e3230"
    lg.setColor(hex(DARK))
    lg.circle("fill", 75, 72, 19, 40)
    lg.setColor(0, 0, 0, 1)
    lg.setLineWidth(1.5)
    lg.circle("line", 75, 72, 19, 40)
    -- ammo boxes outboard of the guns
    part(lg, "rect", "75684a", 54, 63, 8, 15)
    part(lg, "rect", "75684a", 88, 63, 8, 15)
    -- the three guns: receivers, then barrels out past the shield, flash hiders at the tips
    for _, x in ipairs({ 66, 75, 84 }) do
        part(lg, "rect", GREY, x - 3, 60, 6, 26)
        part(lg, "rect", STEEL, x - 1.2, 86, 2.4, 38)
        part(lg, "rect", STEEL, x - 1.9, 121, 3.8, 7)
    end
    -- the shield: a front plate across the guns, wings angled back on each side
    part(lg, "poly", GREY, 49, 86, 101, 86, 99, 93, 51, 93)
    part(lg, "poly", GREY, 44, 68, 49, 67, 53, 87, 48, 90)
    part(lg, "poly", GREY, 106, 68, 101, 67, 97, 87, 102, 90)
    lg.setColor(hex(LIGHT))
    lg.rectangle("fill", 52, 87.2, 46, 1.4)
    -- the sight, between the guns at the back
    part(lg, "rect", DARK, 72.5, 54, 5, 6)
end

-- The 251/22's 7.5 cm PaK 40 seen from above (owner's model-kit reference, 2026-11-27),
-- in place of the T19 howitzer: the gun's own shield bent forward in a shallow V, the
-- cradle and breech behind it, ammunition racked at the back, and the long barrel with
-- its double muzzle brake reaching well past the 251's nose. Drawn on a bigger picture
-- than the game's 150 px mount (the barrel is long); the pivot is still its middle.
local PAK_SIZE = 340
local function pak40(lg)
    local GREY, DARK, LIGHT, STEEL, BRASS = "6f7773", "414643", "a3aba6", "3a3f3c", "b08d4a"
    local c = PAK_SIZE / 2 -- the pivot
    -- the mount's base
    lg.setColor(hex(DARK))
    lg.circle("fill", c, c, 17, 40)
    lg.setColor(0, 0, 0, 1)
    lg.setLineWidth(1.5)
    lg.circle("line", c, c, 17, 40)
    -- ammunition racked behind the gun, on both sides of the loader's room
    for i = 0, 3 do
        part(lg, "rect", BRASS, c - 33 + i * 4.2, c - 40, 3.6, 16)
        part(lg, "rect", BRASS, c + 18.4 + i * 4.2, c - 40, 3.6, 16)
    end
    -- trail rails and breech
    part(lg, "rect", STEEL, c - 9, c - 26, 3, 34)
    part(lg, "rect", STEEL, c + 6, c - 26, 3, 34)
    part(lg, "rect", GREY, c - 7, c - 22, 14, 16)
    -- cradle and recoil sleeve
    part(lg, "rect", GREY, c - 6, c - 6, 12, 40)
    -- the shield: two plates meeting in a shallow V ahead of the cradle (each its own
    -- convex shape: LÖVE fills only convex polygons), a lit top edge on each
    part(lg, "poly", GREY, c - 40, c + 14, c, c + 30, c, c + 37, c - 40, c + 21)
    part(lg, "poly", GREY, c + 40, c + 14, c, c + 30, c, c + 37, c + 40, c + 21)
    lg.setColor(hex(LIGHT))
    lg.polygon("fill", c - 38, c + 15.6, c, c + 31.2, c, c + 32.6, c - 38, c + 17)
    lg.polygon("fill", c + 38, c + 15.6, c, c + 31.2, c, c + 32.6, c + 38, c + 17)
    -- the long barrel and its double muzzle brake
    part(lg, "rect", STEEL, c - 2.4, c + 34, 4.8, 112)
    part(lg, "rect", STEEL, c - 4.6, c + 143, 9.2, 5)
    part(lg, "rect", STEEL, c - 4.6, c + 150, 9.2, 5)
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
                    lg.setColor(0.36, 0.39, 0.38, 1)
                    lg.rectangle("fill", x - 19, y - 19, 38, 38, 3, 3)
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
