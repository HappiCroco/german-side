-- =========================================================
-- GERMAN SIDE: VEHICLE LOOKS (step 10 of plans/steps.md)
-- The vehicles that keep their own machine wear the other side's pictures:
-- your Jeep is drawn as a Kubelwagen, the enemy's Panzer IV as a Sherman.
-- (Your four tanks are real German machines instead: script_vehicles.lua.)
--
-- The game draws a vehicle from _G[tag .. part] (part = Body, Turret, Driver,
-- Gunner, SecondTurret<n>, SecondTurretGunner, Module<n>; drawFiles.lua ~878,
-- inside drawState0). For that draw only, a dressed vehicle wears a tag of its
-- own (gsv<look>) whose pictures are the look's, and gets its real tag back
-- right after (script_costume.lua calls in here around drawState0). Hits don't
-- use pictures (every hit is measured from the vehicle's centre point), so a
-- look never changes how a vehicle fights.
-- A look missing a part the vehicle needs keeps the vehicle's own look; a
-- missing crewman is just not drawn. Your halftrack's upgrades have no German
-- pictures, so script_halftrack.lua builds them on the 251 (made looks).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

-- your vehicles, by the US machine they are: the German look they wear
G.OWN_VEHICLE_LOOK = {
    jeep = "kubel", m20 = "sdkfz222", greyHound = "puma", ambulance = "opel",
    m5 = "pak38", howitzer = "germHowitzer", landMattress = "nebel", bofor = "flak38", m2hb = "zb60",
    weasel = "sdkfz2", weaselBoxed = "sdkfz2Boxed", -- (a Weasel of yours, if the game gives you one)
    deuce = "opel", clownCar = "benz", -- a campaign's two command abilities that bring men (script_warSkills.lua)
    -- game 1.0's M7 Priest as the Wespe, the German machine of its kind (the same spawn, spawnMobileArty);
    -- its lowered-gun picture for direct fire (priestBody2) goes with the look
    priest = "wespe",
    -- the halftrack as a 251, its upgrades moved onto the 251's bed (script_halftrack.lua)
    halfTrack = function(v)
        if (tonumber(v.secondTurret) or 0) > 0 then return "sdkfzMount" end
        if (tonumber(v.module) or 0) > 0 then return "sdkfzBed" end
        return "sdkfz"
    end,
}
-- the enemy's, by the German machine they are: the US look of the same weight
-- (turret = true: a turretless machine drawn with the look's turret, fixed to the hull;
-- blankTurret = true: the look has no turret picture and the machine's turret is an invisible one,
-- the gun is in the body that turns to aim, so a clear one stands in;
-- crew = true: a closed machine in an open one's look, its two men are shown: script_openCrews.lua)
-- The AT guns (owner, 2026-12-20: "American spawned Flak 88"): the M5 has no turret picture, and the
-- Pak 36/38 carry an invisible turret (pak38Turret.png is blank, main.lua:1312), so the look never fit
-- and they stayed German. The Pak 36/38 now wear the M5 with a clear turret. The 88 aims with a real
-- turret on a fixed cross mount: the Bofors (a gun on a mount, its own turret), as the Flak 30/38 are.
G.ENEMY_VEHICLE_LOOK = {
    panzer4 = "sherman", stug = { look = "m10", turret = true, crew = true }, panther = "churchill", tiger = "churchill",
    puma = { look = "greyHound", crew = true }, sdkfz222 = "m20", kubel = "jeep", sdkfz = "halfTrack", opel = "deuce", sdkfz2 = "weasel",
    -- (owner, 2026-12-20: "American also spawn the kettenkrad": one carrying an ammo crate is tag
    -- sdkfz2Boxed, ai.lua:5256, which had no look)
    sdkfz2Boxed = "weaselBoxed",
    -- the Wespe, the counter-battery's self-propelled gun: game 1.0's M7 Priest (it was the M10, a tank
    -- destroyer, until 2026-12-23), its crew moved to the gun (G.MADE_LOOKS.gsPriest below)
    wespe = "gsPriest",
    pak36 = { look = "m5", blankTurret = true }, pak38 = { look = "m5", blankTurret = true }, pak88 = "bofor",
    germHowitzer = "howitzer", nebel = "landMattress",
    flak38 = "bofor", flak30 = "bofor", zb60 = "m2hb",
    -- their Flakpanzer as the US quad-.50 halftrack, the M16 (owner, 2026-12-18); yours stays German. With
    -- the quad mount and its gunner since 2026-12-25 (owner: "it should have the meat grinder"; until then
    -- it was the plain halftrack with its one MG): G.MADE_LOOKS.gsM16 below
    flakPanzer = "gsM16",
}

local PARTS = { "Body", "Turret", "Driver", "Gunner", "SecondTurret1", "SecondTurret2", "SecondTurretGunner",
    "Module1", "Module2", "Module3", "Module4", "Module5" }
local CREW = { Driver = true, Gunner = true, SecondTurretGunner = true }

local function isPicture(v)
    return type(v) == "userdata" and type(v.typeOf) == "function" and v:typeOf("Drawable")
end

local blank = nil -- a clear 1x1 picture for a crewman the look has no picture of
local function blankPicture()
    if not blank then
        blank = love.graphics.newCanvas(1, 1)
        love.graphics.push("all")
        love.graphics.setCanvas(blank)
        love.graphics.clear(0, 0, 0, 0)
        love.graphics.pop()
    end
    return blank
end

-- A half-track with men in it shows them, two on each bench, in what they wear (v.gsRide: the kit's name, or "gi" for the game's own man), and is empty once
-- they are out: one picture for every number of men, made when it is first needed.
local SEATS = { { -18, -58, -90 }, { 18, -58, 90 }, { -18, -88, -90 }, { 18, -88, 90 } } -- px from its middle (the front is down), degrees
local GUNNER = { halfTrack = -30, m16 = -28 } -- px behind the middle: where the game's own gunner stands
-- men in a kit, drawn into a picture as big as `size` of, over it if it is given: list = { { x, y, degrees }, ... }
local function manned(kit, size, under, list)
    local ms, man = rawget(_G, "modularSoldiers"), nil
    if ms and ms.frame and kit ~= "gi" then man = ms.frame({ tag = "axis", faction = "axis", state = "idle", modularVariant = kit, health = 100 }) end
    if not isPicture(man) then man = rawget(_G, "allied_idle") end
    if not isPicture(man) then return under end
    local w, h = size:getDimensions()
    local canvas = love.graphics.newCanvas(w, h)
    love.graphics.push("all")
    love.graphics.reset()
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 0)
    if under then
        love.graphics.setBlendMode("alpha", "premultiplied")
        love.graphics.draw(under, 0, 0)
        love.graphics.setBlendMode("alpha")
    end
    for _, s in ipairs(list) do -- (a soldier's pictures are twice as big as he is drawn)
        love.graphics.draw(man, w / 2 + s[1], h / 2 + s[2], math.rad(s[3]), 0.5, 0.5, man:getWidth() / 2, man:getHeight() / 2)
    end
    love.graphics.pop()
    return canvas
end
local function gunner(kit, picture, y) -- (theirs, in the place of the game's American)
    if kit == "gi" or not isPicture(picture) then return picture end
    return manned(kit, picture, nil, { { 0, y, 0 } }) or picture
end
local function rideLook(kit, men)
    local look = "gsRide_" .. kit .. "_" .. men
    if G.MADE_LOOKS[look] then return look end
    G.HUSK_OF[look] = "halfTrack"
    G.MADE_LOOKS[look] = function()
        local seated = {}
        for i = 1, men do seated[i] = SEATS[i] end
        return { Body = men > 0 and manned(kit, halfTrackBody, halfTrackBody, seated) or halfTrackBody, Turret = halfTrackTurret, Gunner = gunner(kit, halfTrackGunner, GUNNER.halfTrack),
            Driver = rawget(_G, "halfTrackDriver") }
    end
    return look
end
local function quadLook(kit) -- the M16 with their own gunner
    local look = "gsM16_" .. kit
    if G.MADE_LOOKS[look] then return look end
    G.HUSK_OF[look] = "halfTrack"
    G.MADE_LOOKS[look] = function()
        local parts = G.MADE_LOOKS.gsM16()
        parts.Gunner = gunner(kit, parts.Gunner, GUNNER.m16)
        return parts
    end
    return look
end

-- the look for vehicle v, or nil: { look = <tag>, turret = bool }
local function ruleFor(v)
    if v.gsRide and v.faction == "axis" and isPicture(rawget(_G, "halfTrackBody")) then
        local men = math.min(#SEATS, type(v.passengers) == "table" and #v.passengers or 0)
        if v.tag == "sdkfz" and (men > 0 or v.gsRide ~= "gi") then return { look = rideLook(v.gsRide, men) } end
        if v.tag == "flakPanzer" and v.gsRide ~= "gi" then return { look = quadLook(v.gsRide) } end
    end
    if v.gsLook then return { look = v.gsLook } end -- (one with a look of its own: script_warAllies.lua W.MACHINES)
    if v.gsReal then return nil end -- (a German enemy's own Panther, an American friend's Sherman: script_warAlliance.lua)
    local rule
    if v.faction == "allied" then rule = G.OWN_VEHICLE_LOOK[v.tag] else rule = G.ENEMY_VEHICLE_LOOK[v.tag] end
    if type(rule) == "function" then rule = rule(v) end
    if type(rule) == "string" then return { look = rule } end
    return rule
end

-- The Priest on an enemy Wespe. The game draws a "priest"'s crew 16 px closer to the gun (drawFiles.lua's
-- crewOffset); a look has a tag of its own, so the crew's pictures are moved instead.
G.MADE_LOOKS = G.MADE_LOOKS or {}
G.MADE_LOOKS.gsPriest = function()
    local function closer(picture)
        if not isPicture(picture) then return nil end
        local canvas = love.graphics.newCanvas(picture:getDimensions())
        love.graphics.push("all")
        love.graphics.reset()
        love.graphics.setCanvas(canvas)
        love.graphics.clear(0, 0, 0, 0)
        love.graphics.setBlendMode("alpha", "premultiplied") -- (onto a clear canvas: the edges stay as they are)
        love.graphics.draw(picture, 0, 16)
        love.graphics.pop()
        return canvas
    end
    return { Body = priestBody, Driver = closer(priestDriver), Gunner = closer(priestGunner) }
end

-- The M16 on an enemy Flakpanzer: the game's halftrack with its quad .50 (the "meat grinder"), which it draws
-- as a second turret with the body 50 px further on, so the mount turns over the bed (drawFiles.lua ~921).
-- The Flakpanzer has one turret, so the mount and its gunner are that, and the body is moved in its picture.
G.MADE_LOOKS.gsM16 = function()
    if not (isPicture(halfTrackBody) and isPicture(halfTrackSecondTurret1)) then return {} end
    local w, h = halfTrackBody:getDimensions()
    local canvas = love.graphics.newCanvas(w, h + 100)
    love.graphics.push("all")
    love.graphics.reset()
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.setBlendMode("alpha", "premultiplied")
    love.graphics.draw(halfTrackBody, 0, 100)
    love.graphics.pop()
    return { Body = canvas, Turret = halfTrackSecondTurret1, Gunner = halfTrackSecondTurretGunner }
end

-- A look's picture of a part: the game's global <look><part>, or for a made look
-- (G.MADE_LOOKS, e.g. the 251 with upgrades) the part its maker built, once.
local madeParts = {}
local function lookPicture(look, part)
    local maker = G.MADE_LOOKS and G.MADE_LOOKS[look]
    if not maker then return rawget(_G, look .. part) end
    if madeParts[look] == nil then
        local ok, parts = pcall(maker)
        madeParts[look] = ok and type(parts) == "table" and parts or false
        if not ok then print("[germanSide] couldn't build the " .. look .. " look: " .. tostring(parts)) end
    end
    return madeParts[look] and madeParts[look][part] or nil
end

-- can the look draw everything this vehicle shows right now?
local function fits(v, rule)
    local look = rule.look
    local function has(part) return isPicture(lookPicture(look, part)) end
    if not has("Body") then return false end
    local second = tonumber(v.secondTurret) or 0
    if second > 0 then
        if not has("SecondTurret" .. second) then return false end
    elseif (tonumber(v.turret) or 0) > 0 or rule.turret then
        if not has("Turret") and not rule.blankTurret then return false end
    end
    local module = tonumber(v.module) or 0
    if module > 0 and not has("Module" .. module) then return false end
    return true
end

local made = {}      -- look tag -> true, for the gsv pictures made this draw
local madeNames = {} -- every gsv global made this draw
local dressed = {}   -- vehicle -> { tag, turret } to put back

local function makeLook(look, blankTurret)
    local tag = "gsv" .. look .. (blankTurret and "Clear" or "")
    if made[tag] then return tag end
    made[tag] = true
    for _, part in ipairs(PARTS) do
        local picture = lookPicture(look, part)
        if not isPicture(picture) and (CREW[part] or (blankTurret and part == "Turret")) then picture = blankPicture() end
        if isPicture(picture) then
            _G[tag .. part] = picture
            madeNames[#madeNames + 1] = tag .. part
        end
    end
    return tag
end

function G.dressVehicles()
    local list = type(player) == "table" and player.deployedVehicles
    if type(list) ~= "table" then return end
    for _, v in ipairs(list) do
        local rule = type(v) == "table" and type(v.tag) == "string" and ruleFor(v)
        if rule and fits(v, rule) then
            dressed[v] = { tag = v.tag, turret = v.turret, showDriver = v.showDriver, showGunner = v.showGunner }
            v.tag = makeLook(rule.look, rule.blankTurret)
            if rule.crew then v.showDriver, v.showGunner = 1, 1 end
            if rule.turret and (tonumber(v.turret) or 0) == 0 then
                v.turret = 1 -- the turretless machine's gun follows its hull (turretCurrentAngle)
            end
        end
    end
end

-- the vehicle's own tag, also while it wears a look (the hover card is drawn then)
function G.realTag(v)
    local real = dressed[v]
    return real and real.tag or (type(v) == "table" and v.tag or nil)
end

function G.undressVehicles()
    for v, real in pairs(dressed) do
        v.tag, v.turret, v.showDriver, v.showGunner = real.tag, real.turret, real.showDriver, real.showGunner
        dressed[v] = nil
    end
    for i = #madeNames, 1, -1 do
        _G[madeNames[i]] = nil
        madeNames[i] = nil
    end
    for tag in pairs(made) do made[tag] = nil end
end

-- Wrecks (owner, 2026-12-20: "vehicles sometimes returning back to German skins"): a vehicle
-- blown up leaves a husk on the ground (player.deco, named "<tag>_husk" or a fixed name in its
-- <tag>Explo function, urb_engine.lua ~23290-27232): its real machine's, the German one for the
-- enemy's Panzer IV. Each dressed machine's Explo function is wrapped: the husk it leaves is the
-- look's (HUSK_OF: a made look's base machine), when the game has one.
G.HUSK_OF = { sdkfzMount = "sdkfz", sdkfzBed = "sdkfz", gsPriest = "priest", gsM16 = "halfTrack", gsFirefly = "sherman" }

local function huskFor(v)
    if not (G.active and G.active()) or type(v) ~= "table" or type(v.tag) ~= "string" then return nil end
    local real = G.realTag(v) -- (blown up mid-draw: the tag it wears is a look's)
    local rule = ruleFor(real == v.tag and v or setmetatable({ tag = real }, { __index = v }))
    if not rule then return nil end
    local name = (G.HUSK_OF[rule.look] or rule.look) .. "_husk"
    return isPicture(rawget(_G, name)) and name or nil
end
G.huskFor = huskFor

local wrappedExplo = {}
local function wrapExplo(tag)
    local name = tag .. "Explo"
    local vanilla = rawget(_G, name)
    if type(vanilla) ~= "function" or wrappedExplo[name] then return end
    wrappedExplo[name] = true
    _G[name] = function(veh, ...)
        local husk = huskFor(veh)
        local list = type(player) == "table" and player.deco
        local before = type(list) == "table" and #list or 0
        local results = { vanilla(veh, ...) }
        if husk and type(list) == "table" and list == player.deco then
            for i = before + 1, #list do
                local d = list[i]
                if type(d) == "table" and type(d.name) == "string" and d.name:match("_husk$") then d.name = husk end
            end
        end
        return unpack(results)
    end
end
for tag in pairs(G.OWN_VEHICLE_LOOK) do wrapExplo(tag) end
for tag in pairs(G.ENEMY_VEHICLE_LOOK) do wrapExplo(tag) end

return G
