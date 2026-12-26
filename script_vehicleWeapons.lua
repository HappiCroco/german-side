-- =========================================================
-- GERMAN SIDE: VEHICLE WEAPONS (step 10, owner's report 2026-11-27: "the Kubelwagen
-- fires with a .50's sound and rate")
-- Your vehicles that keep their US machine (script_vehicleLooks.lua) fire their
-- German counterpart's weapon: the game decides a shot's sound, muzzle flash,
-- spent cases, tracer, bullet crack and damage by the shooter's tag, so for the
-- shot alone the vehicle answers to the German tag:
--   Jeep -> Kubelwagen (MG34), M20 -> Sd.Kfz. 222 (20 mm), Greyhound -> Puma (its
--   gun and MG34), plain halftrack -> 251 (MG34); the Drilling sounds like 20 mm.
-- The shot is: the coax burst (ai.lua ~3666-4007, two source patches in qm.toml),
-- its hit or miss when it lands (soldierHit2 / soldierMissed2 / vehicleMissed2, by
-- the shooter's index), and the aim-and-fire calls (vehicleVsInfantry /
-- vehicleVsVehicle: the main gun's sound and shell). Their fire rate is the German
-- one too (numbers from the game's German spawns). Everything else (driving, the
-- M20's smoke, the halftrack's upgrades, orders) stays the US vehicle's.
-- The enemy's vehicles, drawn as US ones, sound like them on the coax burst only
-- (and flash from the US picture's muzzle); what their bullets do stays German.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

local function active()
    return G.active and G.active()
end

-- your vehicles: US tag -> the German tag they fire as
G.OWN_FIRE_AS = {
    jeep = "kubel", m20 = "sdkfz222", greyHound = "puma",
    halfTrack = function(v) -- the plain one or with a crate (HQ keeps its MG); mounts fire as themselves
        if (tonumber(v.secondTurret) or 0) == 0 then return "sdkfz" end
    end,
}
-- the enemy's: German tag -> the US vehicle they look like, for the coax burst's sound and flash
G.ENEMY_SOUND_AS = { kubel = "jeep", sdkfz222 = "m20", sdkfz = "halfTrack", puma = "greyHound", flakPanzer = "halfTrack" }
-- and the second turret it answers with: the M16's quad .50 (its sound and four muzzles), not the halftrack's MG
G.ENEMY_MOUNT_AS = { flakPanzer = 1 }

-- the German coax's rate for your vehicles (spawnKubel, spawnSdkfz222, spawnPuma, spawnSdkfz)
G.OWN_COAX = {
    jeep = { coaxMaxBurst = 6, coaxMaxBurstTimer = 0.06 },
    m20 = { coaxMaxBurst = 6, coaxMaxBurstTimer = 0.4 },
    greyHound = { coaxMaxBurst = 5, coaxMaxBurstTimer = 0.06 },
    halfTrack = { coaxMaxBurst = 6, coaxMaxBurstTimer = 0.06 },
}

local function fireTag(v, map)
    local as = map[v.tag]
    if type(as) == "function" then as = as(v) end
    return as
end

-- v answers to the tag it fires as (until G.fireBack); own = only your side's
-- full weapon swap, else the enemy's look-alike sound too
function G.fireAs(v, ownOnly)
    if not active() or type(v) ~= "table" or v.gsRealTag or type(v.tag) ~= "string" then return nil end
    local as
    if v.faction == "allied" then as = fireTag(v, G.OWN_FIRE_AS)
    elseif not ownOnly then as = fireTag(v, G.ENEMY_SOUND_AS) end
    if not as then return nil end
    local mount = v.faction ~= "allied" and G.ENEMY_MOUNT_AS[v.tag]
    if mount then v.gsRealMount, v.secondTurret = tonumber(v.secondTurret) or 0, mount end
    v.gsRealTag, v.tag = v.tag, as
    return v
end

function G.fireBack(v)
    if type(v) == "table" and v.gsRealTag then
        v.tag, v.gsRealTag = v.gsRealTag, nil
        if v.gsRealMount then v.secondTurret, v.gsRealMount = v.gsRealMount, nil end
    end
end

local function shooter(i)
    local list = type(player) == "table" and player.deployedVehicles
    return type(list) == "table" and list[i] or nil
end

-- ---------------------------------------------------------------- where a shot lands
local vanillaSoldierHit2 = soldierHit2
function soldierHit2(arg1, ...)
    local v = G.fireAs(shooter(arg1), true)
    local a, b = vanillaSoldierHit2(arg1, ...)
    G.fireBack(v)
    return a, b
end

local vanillaSoldierMissed2 = soldierMissed2
function soldierMissed2(arg1, ...)
    local v = G.fireAs(shooter(arg1), true)
    local a, b = vanillaSoldierMissed2(arg1, ...)
    G.fireBack(v)
    return a, b
end

local vanillaVehicleMissed2 = vehicleMissed2
function vehicleMissed2(arg1, ...)
    local v = G.fireAs(shooter(arg1), true)
    local a, b = vanillaVehicleMissed2(arg1, ...)
    G.fireBack(v)
    return a, b
end

-- the coax burst hitting a vehicle is decided inside the burst (ai.lua ~3957): the
-- enemy, there wearing its US look-alike's tag, does its own German damage
local vanillaVehicleHitBySmallArms = vehicleHitBySmallArms
function vehicleHitBySmallArms(veh, ...)
    local enemy = type(veh) == "table" and veh.gsRealTag and veh.faction ~= "allied"
    if enemy then veh.tag = veh.gsRealTag end
    local a, b = vanillaVehicleHitBySmallArms(veh, ...)
    if enemy then veh.tag = G.ENEMY_SOUND_AS[veh.gsRealTag] or veh.tag end
    return a, b
end

-- ---------------------------------------------------------------- aiming and firing
-- (the M20 stays an M20 here: the game's 222 also reports camouflaged soldiers)
local function aimAs(veh)
    if type(veh) == "table" and veh.tag == "m20" then return nil end
    return G.fireAs(veh, true)
end

local vanillaVehicleVsInfantry = vehicleVsInfantry
function vehicleVsInfantry(veh, ...)
    local v = aimAs(veh)
    local a, b = vanillaVehicleVsInfantry(veh, ...)
    G.fireBack(v)
    return a, b
end

local vanillaVehicleVsVehicle = vehicleVsVehicle
function vehicleVsVehicle(veh, ...)
    local v = aimAs(veh)
    local a, b = vanillaVehicleVsVehicle(veh, ...)
    G.fireBack(v)
    return a, b
end

-- the Drilling (your halftrack's quad mount) sounds like 20 mm, not the .50
local vanillaSecondaryCoaxActions = secondaryCoaxActions
function secondaryCoaxActions(veh, ...)
    local drilling = active() and type(veh) == "table" and veh.faction == "allied" and veh.tag == "halfTrack"
        and veh.secondTurret == 1 and rawget(_G, "AASound") and rawget(_G, "fifty")
    local heavy
    if drilling then heavy, fifty = fifty, AASound end
    local a, b = vanillaSecondaryCoaxActions(veh, ...)
    if drilling then fifty = heavy end
    return a, b
end

-- ---------------------------------------------------------------- fire rate
local function germanCoax(v)
    local rate = active() and type(v) == "table" and v.faction == "allied" and G.OWN_COAX[v.tag]
    if rate then
        for k, value in pairs(rate) do v[k] = value end
    end
end

local function coaxAfter(list, before)
    if type(list) ~= "table" then return end
    for i = before + 1, #list do germanCoax(list[i]) end
end

local function vehicles()
    return type(player) == "table" and player.deployedVehicles or nil
end

local vanillaSpawnJeep = spawnJeep
function spawnJeep(...)
    local list = vehicles()
    local before = list and #list or 0
    local results = { vanillaSpawnJeep(...) }
    coaxAfter(list, before)
    return unpack(results)
end

local vanillaSpawnM20 = spawnM20
function spawnM20(...)
    local list = vehicles()
    local before = list and #list or 0
    local results = { vanillaSpawnM20(...) }
    coaxAfter(list, before)
    return unpack(results)
end

local vanillaSpawnGreyHound = spawnGreyHound
function spawnGreyHound(...)
    local list = vehicles()
    local before = list and #list or 0
    local results = { vanillaSpawnGreyHound(...) }
    coaxAfter(list, before)
    return unpack(results)
end

local vanillaSpawnHalfTrack = spawnHalfTrack
function spawnHalfTrack(...)
    local list = vehicles()
    local before = list and #list or 0
    local results = { vanillaSpawnHalfTrack(...) }
    coaxAfter(list, before)
    return unpack(results)
end

-- a shot that failed half way must not leave a vehicle wearing another tag
local vanillaLoveUpdate = love.update
function love.update(...)
    local results = { vanillaLoveUpdate and vanillaLoveUpdate(...) }
    local list = vehicles()
    if type(list) == "table" then
        for _, v in ipairs(list) do
            if type(v) == "table" and v.gsRealTag then G.fireBack(v) end
        end
    end
    return unpack(results)
end

return G
