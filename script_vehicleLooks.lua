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
    -- the halftrack as a 251, its upgrades moved onto the 251's bed (script_halftrack.lua)
    halfTrack = function(v)
        if (tonumber(v.secondTurret) or 0) > 0 then return "sdkfzMount" end
        if (tonumber(v.module) or 0) > 0 then return "sdkfzBed" end
        return "sdkfz"
    end,
}
-- the enemy's, by the German machine they are: the US look of the same weight
-- (turret = true: a turretless machine drawn with the look's turret, fixed to the hull)
G.ENEMY_VEHICLE_LOOK = {
    panzer4 = "sherman", stug = { look = "m10", turret = true }, panther = "churchill", tiger = "churchill",
    puma = "greyHound", sdkfz222 = "m20", kubel = "jeep", sdkfz = "halfTrack", opel = "deuce", sdkfz2 = "weasel",
    pak36 = "m5", pak38 = "m5", pak88 = "m5", germHowitzer = "howitzer", nebel = "landMattress",
    flak38 = "bofor", flak30 = "bofor", zb60 = "m2hb",
    -- their Flakpanzer as the US quad-.50 halftrack, the M16 (owner, 2026-12-18); yours stays German
    flakPanzer = "halfTrack",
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

-- the look for vehicle v, or nil: { look = <tag>, turret = bool }
local function ruleFor(v)
    local rule
    if v.faction == "allied" then rule = G.OWN_VEHICLE_LOOK[v.tag] else rule = G.ENEMY_VEHICLE_LOOK[v.tag] end
    if type(rule) == "function" then rule = rule(v) end
    if type(rule) == "string" then return { look = rule } end
    return rule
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
        if not has("Turret") then return false end
    end
    local module = tonumber(v.module) or 0
    if module > 0 and not has("Module" .. module) then return false end
    return true
end

local made = {}      -- look tag -> true, for the gsv pictures made this draw
local madeNames = {} -- every gsv global made this draw
local dressed = {}   -- vehicle -> { tag, turret } to put back

local function makeLook(look)
    local tag = "gsv" .. look
    if made[tag] then return tag end
    made[tag] = true
    for _, part in ipairs(PARTS) do
        local picture = lookPicture(look, part)
        if not isPicture(picture) and CREW[part] then picture = blankPicture() end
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
            dressed[v] = { tag = v.tag, turret = v.turret }
            v.tag = makeLook(rule.look)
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
        v.tag, v.turret = real.tag, real.turret
        dressed[v] = nil
    end
    for i = #madeNames, 1, -1 do
        _G[madeNames[i]] = nil
        madeNames[i] = nil
    end
    for tag in pairs(made) do made[tag] = nil end
end

return G
