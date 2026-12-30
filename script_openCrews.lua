-- =========================================================
-- germanSide: the crews of the enemy's open-topped machines
-- The attackers' M10 is the game's StuG and their Greyhound its Puma (script_vehicleLooks.lua). Both are
-- closed machines: their open turrets came up empty, and nobody in them could be shot (owner,
-- 2026-12-24). Here two men stand in each, seen and killed as in the game's own M10 and Greyhound:
--   drawn: script_vehicleLooks.lua (`crew`), the second man on the turret (G.driverInTurret, qm.toml);
--   small arms (vehicleHitBySmallArms) and a grenade's splinters (createExplosion) reach the crew of a
--     vehicle of armour 1, so the machine counts as one for just that. To everything else (anti-tank
--     hits, bullets on the hull, the crew giving up) it stays the tank it was, of armour 2;
--   fire, gas, flamethrowers and airbursts go by tag: it answers to an open machine's for the call.
-- An M10 with one man left drives and fires on, as the game's does. With none it stands empty until an
-- American crewman gets in. A Greyhound without its gunner pulls back when it meets a vehicle (the
-- game's rule), and an empty one stays where it is.
-- The Puma's "driver" is the four riders on its hull: when they get off (pumaDrop) the game sets him to
-- 0. Here the second man is still in the turret then.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.OPEN_TOPPED = { stug = "m10", puma = "greyHound" }

local function vehicles()
    local list = type(player) == "table" and player.deployedVehicles
    return type(list) == "table" and list or {}
end

-- the enemy's M10 or Greyhound, in the fight: "m10", "greyHound" or nil
function G.openTopped(v)
    if type(v) ~= "table" or v.faction ~= "axis" or v.gsReal or not (G.active and G.active()) then return nil end
    if v.gsClosed then return nil end -- (a Stuart: script_warAllies.lua)
    if (tonumber(v.health) or 0) <= 0 or (tonumber(v.dead) or 0) ~= 0 then return nil end
    return G.OPEN_TOPPED[v.gsRealTag or v.tag] -- (gsRealTag: in the middle of a burst, script_vehicleWeapons.lua)
end
local openTopped = G.openTopped

local function alive(v, seat) return (tonumber(v[seat]) or 0) > 0 end
local function ridersAboard(v) return openTopped(v) == "greyHound" and not v.gsDropped end

-- ---------------------------------------------------------------- armour 1 for the crew alone
local function soften(v)
    if not openTopped(v) or v.gsArmor then return false end
    v.gsArmor, v.armor = v.armor, 1
    return true
end

local function harden(v)
    if v.gsArmor then v.armor, v.gsArmor = v.gsArmor, nil end
end

-- inside those calls, what hits the machine itself: its own armour again
local function hull(target, fn, ...)
    local real = type(target) == "table" and target.gsArmor
    if not real then return fn(...) end
    target.armor = real
    local results = { fn(...) }
    if target.gsArmor then target.armor = 1 end
    return unpack(results)
end

local vanillaVehicleHitBySmallArms = vehicleHitBySmallArms
function vehicleHitBySmallArms(shooter, vehicle, ...)
    local soft = soften(vehicle)
    local a, b = vanillaVehicleHitBySmallArms(shooter, vehicle, ...)
    if soft then harden(vehicle) end
    return a, b
end

-- (Hooked by its name in a string: the co-op hooks it after us and hands our copy on as an argument, which
-- QuarterMaster's check can't follow, so it warned that ours "never runs".)
local function softDuring(name)
    local vanilla = rawget(_G, name)
    _G[name] = function(...)
        local soft = {}
        for _, v in ipairs(vehicles()) do if soften(v) then soft[#soft + 1] = v end end
        local results = { vanilla(...) }
        for _, v in ipairs(soft) do harden(v) end
        return unpack(results)
    end
end
softDuring("createExplosion")

local vanillaBulletHitMetal = bulletHitMetal
function bulletHitMetal(shooter, target, ...)
    return hull(target, vanillaBulletHitMetal, shooter, target, ...)
end

local vanillaBulletHitMetal2 = bulletHitMetal2
function bulletHitMetal2(shooter, target, ...)
    return hull(target, vanillaBulletHitMetal2, shooter, target, ...)
end

local vanillaATdirectHit = ATdirectHit
function ATdirectHit(blast, target, ...)
    return hull(target, vanillaATdirectHit, blast, target, ...)
end

-- ---------------------------------------------------------------- fire, gas, flamethrowers, airbursts
-- The game lists the machines whose crew these reach. For the call the enemy's open ones answer to one
-- of its German open ones (their men come out as Americans, like any of its crews). With the riders
-- still aboard a Puma stays one: the game has them jump off.
local function answeringTo(tag, list, fn, ...)
    local was = {}
    for _, v in ipairs(list) do
        if openTopped(v) and not v.gsRealTag and not ridersAboard(v) then
            was[#was + 1] = { v, v.tag }
            v.tag = tag
        end
    end
    if #was == 0 then return fn(...) end
    local results = { pcall(fn, ...) }
    for _, w in ipairs(was) do w[1].tag = w[2] end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

local vanillaFireUpdate = fireUpdate
function fireUpdate(...)
    return answeringTo("kubel", vehicles(), vanillaFireUpdate, ...)
end

local vanillaBlendkorperEffect = blendkorperEffect
function blendkorperEffect(...)
    return answeringTo("sdkfz222", vehicles(), vanillaBlendkorperEffect, ...)
end

local vanillaAirBurst = airBurst
function airBurst(...)
    return answeringTo("sdkfz222", vehicles(), vanillaAirBurst, ...)
end

local vanillaMassDecrew = massDecrew
function massDecrew(veh, ...)
    return answeringTo("sdkfz222", { veh }, vanillaMassDecrew, veh, ...)
end

-- ---------------------------------------------------------------- the seats
local vanillaPumaDrop = pumaDrop
function pumaDrop(veh, ...)
    if openTopped(veh) ~= "greyHound" then return vanillaPumaDrop(veh, ...) end
    if veh.gsDropped then return end
    local second = alive(veh, "driver")
    veh.gsDropped, veh.driver = true, 1 -- (they jump off only while someone is in that seat)
    vanillaPumaDrop(veh, ...)
    veh.driver = second and 1 or 0
end

-- the last man of an M10 serves its gun against vehicles too (the game's rule, by the tag "m10")
local vanillaVehicleVsVehicle = vehicleVsVehicle
function vehicleVsVehicle(veh, ...)
    local alone = openTopped(veh) == "m10" and alive(veh, "driver") and not alive(veh, "gunner")
    if alone then veh.gunner = 1 end
    local a, b = vanillaVehicleVsVehicle(veh, ...)
    if alone then veh.gunner = 0 end
    return a, b
end

-- an empty M10 can be manned again, as the game's
local function empty(veh) return openTopped(veh) == "m10" and veh.abandonned ~= 1 end
local vanillaDriverRecrewable = driverRecrewable
function driverRecrewable(veh, ...)
    return empty(veh) or vanillaDriverRecrewable(veh, ...)
end

local vanillaGunnerRecrewable = gunnerRecrewable
function gunnerRecrewable(veh, ...)
    return empty(veh) or vanillaGunnerRecrewable(veh, ...)
end

function G.openCrews()
    for _, v in ipairs(vehicles()) do
        local kind = openTopped(v)
        if kind then
            harden(v) -- (a call that failed half way)
            if not v.gsOpen then -- (seen for the first time; a battle from before this: its riders may be gone)
                v.gsOpen = true
                if kind == "greyHound" and not alive(v, "driver") then v.gsDropped = true end
            end
            if kind == "greyHound" then
                if not v.gsDropped and not alive(v, "driver") then pumaDrop(v) end -- (a blast got the second man)
                if not alive(v, "driver") and not alive(v, "gunner") then v.abandonned = 1 end -- (a Puma drives on without a driver)
            elseif alive(v, "gunner") and not alive(v, "driver") then
                v.driver, v.gunner = 1, 0
            end
        end
    end
end

local vanillaLoveUpdate = love.update
function love.update(...)
    local results = { vanillaLoveUpdate and vanillaLoveUpdate(...) }
    if G.active and G.active() then G.openCrews() end
    return unpack(results)
end

-- The draw (qm.toml): the game draws the second man of its Greyhound, Bofors and M10 with the turret, by
-- their tags; one of our looks has a tag of its own (the 88 is a Bofors here: its second man was hidden
-- under the gun).
local TURRET_MEN = { gsvm10 = true, gsvgreyHound = true, gsvbofor = true }
function G.driverInTurret(v)
    return TURRET_MEN[v.tag] == true
end

return G
