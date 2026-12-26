-- germanSide vehicle weapons test: your Jeep fires as a Kubelwagen, the enemy's
-- Kubelwagen sounds like a Jeep.   lovec germanSide/tests/weapons
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    local seen = {} -- function name -> the shooter's tag while the game's function ran
    local function game(name, read)
        _G[name] = function(...) seen[name] = read(...) end
    end
    local function byIndex(i) return player.deployedVehicles[i] and player.deployedVehicles[i].tag end
    game("soldierHit2", byIndex)
    game("soldierMissed2", byIndex)
    game("vehicleMissed2", byIndex)
    game("vehicleHitBySmallArms", function(veh) return veh.tag end)
    game("vehicleVsInfantry", function(veh) return veh.tag end)
    game("vehicleVsVehicle", function(veh) return veh.tag end)
    fifty, AASound = "fifty sound", "20mm sound"
    game("secondaryCoaxActions", function() return fifty end)
    local function spawn(tag)
        return function()
            local list = player.deployedVehicles
            list[#list + 1] = { tag = tag, faction = "allied", coaxMaxBurst = 10, coaxMaxBurstTimer = 0.13 }
        end
    end
    spawnJeep, spawnM20, spawnGreyHound, spawnHalfTrack = spawn("jeep"), spawn("m20"), spawn("greyHound"), spawn("halfTrack")
    player = { gameType = 1, gsSide = "german", deployedVehicles = {} }
    for _, f in ipairs({ "script_costume.lua", "script_vehicleWeapons.lua" }) do assert(loadfile(BASE .. f))() end
    local G = germanSide

    spawnJeep()
    local jeep = player.deployedVehicles[1]
    check(jeep.coaxMaxBurst == 6 and jeep.coaxMaxBurstTimer == 0.06, "your Jeep gets the MG34's rate")
    local enemyKubel = { tag = "kubel", faction = "axis" }
    local enemyTiger = { tag = "tiger", faction = "axis" }
    player.deployedVehicles[2] = enemyKubel
    player.deployedVehicles[3] = enemyTiger

    -- the coax burst (the ai.lua patches)
    G.fireAs(jeep)
    check(jeep.tag == "kubel", "during the burst your Jeep is a Kubelwagen")
    vehicleHitBySmallArms(jeep, enemyKubel)
    check(seen.vehicleHitBySmallArms == "kubel", "and hits vehicles as one")
    G.fireBack(jeep)
    check(jeep.tag == "jeep", "a Jeep again after it")
    G.fireAs(enemyKubel)
    check(enemyKubel.tag == "jeep", "the enemy Kubelwagen sounds like a Jeep")
    vehicleHitBySmallArms(enemyKubel, jeep)
    check(seen.vehicleHitBySmallArms == "kubel", "but its bullets stay German")
    check(enemyKubel.tag == "jeep", "and it is back in the Jeep's place after that hit")
    G.fireBack(enemyKubel)
    check(enemyKubel.tag == "kubel", "a Kubelwagen again")
    local m16 = { tag = "flakPanzer", faction = "axis", secondTurret = 0 }
    G.fireAs(m16)
    check(m16.tag == "halfTrack" and m16.secondTurret == 1, "the enemy Flakpanzer sounds like the M16's quad .50")
    G.fireBack(m16)
    check(m16.tag == "flakPanzer" and m16.secondTurret == 0 and m16.gsRealMount == nil, "a Flakpanzer again")
    local own = { tag = "flakPanzer", faction = "allied", secondTurret = 0 }
    check(G.fireAs(own) == nil and own.tag == "flakPanzer", "yours keeps its own sound")
    check(G.fireAs(enemyTiger) == nil and enemyTiger.tag == "tiger", "vehicles with no mapping untouched")

    -- where the shots land
    soldierHit2(1, 1)
    check(seen.soldierHit2 == "kubel" and jeep.tag == "jeep", "your Jeep's hit lands as an MG34's")
    soldierMissed2(1, 1)
    vehicleMissed2(1, 2)
    check(seen.soldierMissed2 == "kubel" and seen.vehicleMissed2 == "kubel", "misses too")
    soldierHit2(2, 1)
    check(seen.soldierHit2 == "kubel", "the enemy's hits stay their own")

    -- aiming and firing
    spawnGreyHound()
    local grey = player.deployedVehicles[4]
    vehicleVsInfantry(grey, 1)
    check(seen.vehicleVsInfantry == "puma" and grey.tag == "greyHound", "your Greyhound fires the Puma's gun")
    spawnM20()
    local m20 = player.deployedVehicles[5]
    vehicleVsInfantry(m20, 1)
    check(seen.vehicleVsInfantry == "m20", "the M20 aims as itself (the 222's camouflage report stays off)")
    G.fireAs(m20)
    check(m20.tag == "sdkfz222", "but its burst is the 222's 20 mm")
    G.fireBack(m20)

    -- halftracks
    spawnHalfTrack()
    local ht = player.deployedVehicles[6]
    G.fireAs(ht)
    check(ht.tag == "sdkfz", "a plain halftrack's MG fires as the 251's")
    G.fireBack(ht)
    ht.secondTurret = 2
    vehicleVsInfantry(ht, 1)
    check(seen.vehicleVsInfantry == "halfTrack", "the PaK 40 (T19) mount fires as itself")
    ht.secondTurret = 1
    secondaryCoaxActions(ht, 0.1, 6)
    check(seen.secondaryCoaxActions == "20mm sound" and fifty == "fifty sound", "the Drilling sounds like 20 mm")

    -- outside Classic nothing changes
    player.gameType = 0
    G.fireAs(jeep)
    check(jeep.tag == "jeep", "campaign Jeep fires as a Jeep")
    soldierHit2(1, 1)
    check(seen.soldierHit2 == "jeep", "campaign hits as a Jeep")
    print(ok and "weapons: all checks pass" or "weapons: FAILED")
    love.event.quit(ok and 0 or 1)
end
