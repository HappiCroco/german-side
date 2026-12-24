-- germanSide: the crews of the enemy's M10 (a StuG) and Greyhound (a Puma) in the REAL game, headless (the
-- vcBot's headless game from mnb-tools).   lovec tests/openCrewsGame
-- They are shot, blown up, burned and gassed out as in the game's own open machines, and the machine under
-- them takes what it always took. How it looks: tests/screens.lua STEPS=crews.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/openCrewsGame$", "")
local HEADLESS = os.getenv("MNB_HEADLESS") or (WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua")
if not io.open(HEADLESS, "rb") then HEADLESS = HERE .. "/../../../../workspace/mnb-tools/tools/vcBot/headless.lua" end

function love.load()
    local ok = true
    local H = assert(loadfile(HEADLESS), "no headless game at " .. HEADLESS)()
    local print = H.print
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    love.math.setRandomSeed(9)
    math.randomseed(9)
    H.install()
    H.loadGame()
    menu_classicButton()
    mnb2SubDeploy1Button()
    assert(player.gameState == 0 and player.gameType == 1, "Classic did not start")

    local german = true
    germanSide = { active = function() return german and player.gameType == 1 end, spendTP = function() end }
    for _, f in ipairs({ "script_vehicles.lua", "script_vehicleWeapons.lua", "script_openCrews.lua" }) do assert(loadfile(BASE .. f))() end
    local G = germanSide

    local gainz = player.gainz
    local function clear() player.deployedVehicles, player.deployedTroops, player.fire, player.delayedAction = {}, { player.deployedTroops[1] }, {}, {} end
    local function bring(spawn, real)
        player.gainz = 100
        G.realVehicles = real
        _G[spawn]()
        G.realVehicles = nil
        player.gainz = gainz
        local v = player.deployedVehicles[#player.deployedVehicles]
        v.x, v.y, v.targetx, v.targety, v.flagged = 2000, 300, 2000, 300, 100
        G.openCrews()
        return v
    end
    local function shooter(armor)
        local d = player.deployedTroops[1]
        d.armor, d.softSkinBonus, d.health, d.dead = armor or 0, d.softSkinBonus or 0, 100, 0
        return d
    end
    local function men(v) return v.driver + v.gunner end
    local function americans()
        local n = 0
        for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" and d.dead ~= 1 and d.health > 0 then n = n + 1 end end
        return n
    end

    -- rifle hits until nobody is left in it, on average; and what the hull lost
    local function hitsToEmpty(spawn, real, most)
        local sum, lost, n = 0, 0, 40
        for _ = 1, n do
            clear()
            local v = bring(spawn, real)
            local health, hits = v.health, 0
            while men(v) > 0 and hits < most do
                hits = hits + 1
                vehicleHitBySmallArms(shooter(), v)
                G.openCrews()
            end
            check(v.armor == (real and 1 or 2), spawn .. ": its armour is as it was: " .. tostring(v.armor))
            sum, lost = sum + hits, lost + health - v.health
        end
        return sum / n, lost / n
    end
    local ours, oursLost = hitsToEmpty("spawnStug", false, 400)
    local game, gameLost = hitsToEmpty("spawnM10", true, 400)
    print(("M10: %.0f rifle hits empty it (the game's own: %.0f); hull lost %.1f (%.1f)"):format(ours, game, oursLost, gameLost))
    check(ours < 60 and math.abs(ours - game) < game * 0.5, "about as many as the game's M10")
    local hound = hitsToEmpty("spawnPuma", false, 400)
    local gameHound = hitsToEmpty("spawnGreyHound", true, 400)
    print(("Greyhound: %.0f rifle hits (the game's own: %.0f)"):format(hound, gameHound))
    check(hound < 60, "the Greyhound's crew too")

    -- a closed tank's crew is safe as ever, and so is the StuG on the American side
    clear()
    local panzer, shot = bring("spawnPanzer"), player.kills
    for _ = 1, 300 do vehicleHitBySmallArms(shooter(), panzer) end -- (they may give the tank up, the game's own roll)
    check(panzer.tag == "panzer4" and player.kills == shot, "a Sherman's crew can't be shot: " .. player.kills - shot)
    german = false
    clear()
    local stug = bring("spawnStug")
    for _ = 1, 300 do vehicleHitBySmallArms(shooter(), stug) end
    check(player.kills == shot and not stug.gsOpen, "nor a StuG's while you play the Americans: " .. player.kills - shot)
    german = true

    -- a kill counts, and leaves a body
    clear()
    local m10 = bring("spawnStug")
    local kills = player.kills
    while men(m10) > 0 do vehicleHitBySmallArms(shooter(), m10) G.openCrews() end
    check(player.kills == kills + 2, "two kills: " .. player.kills - kills)

    -- one man left: he drives and fires on; nobody: an American crewman may take it over
    m10.driver, m10.gunner = 0, 1
    G.openCrews()
    check(m10.driver == 1 and m10.gunner == 0, "the last man takes the wheel")
    local seen
    local at = { tag = "panther" }
    player.deployedVehicles[2] = setmetatable({}, { __index = function(_, k) if k == "x" or k == "y" then seen = m10.gunner return 1 end return at[k] end })
    m10.noFireTimer = 0
    pcall(vehicleVsVehicle, m10, 2)
    check(m10.gunner == 0, "his seat is his own again after the shot")
    check(seen == 1, "and he serves the gun against a tank: " .. tostring(seen))
    player.deployedVehicles[2] = nil
    m10.driver = 0
    check(driverRecrewable(m10) and gunnerRecrewable(m10), "an empty M10 can be manned again")
    m10.abandonned = 1
    check(not driverRecrewable(m10), "one its crew gave up can't")

    -- grenades: the splinters reach the crew (the game's 25%, 15% of the rest stunned out)
    local function emptied(spawn, fn, tries)
        local n = 0
        for _ = 1, tries do
            clear()
            local v = bring(spawn)
            v.health, v.maxHealth = 1e6, 1e6
            fn(v)
            G.openCrews()
            if men(v) < 2 then n = n + 1 end
            check(v.armor == 2 and (v.tag == "stug" or v.tag == "puma"), spawn .. ": the same machine after it")
        end
        return n / tries * 100
    end
    local function grenade(v) -- (beyond a direct hit, within the splinters)
        createExplosion("mineExplosion", v.x + 5000, v.y)
        local e = player.explosions[#player.explosions]
        createExplosion("mineExplosion", v.x + (e.atRadius + e.fragRadius) / 2, v.y)
    end
    local blast = emptied("spawnStug", grenade, 100)
    print(("a grenade beside an M10 costs it a man or two: %.0f%%"):format(blast))
    check(blast > 30 and blast < 85, "a grenade beside it")
    -- gas, a flamethrower, an airburst, a fire under it
    check(emptied("spawnStug", function(v) blendkorperEffect(v.x, v.y) end, 5) == 100, "gas drives them out")
    check(emptied("spawnStug", function(v) massDecrew(v) end, 5) == 100, "a flamethrower does")
    local air = emptied("spawnStug", function(v) airBurst(v.x, v.y) end, 60)
    print(("an airburst over it: %.0f%%"):format(air))
    check(air > 25 and air < 80, "an airburst kills (30% each)")
    check(emptied("spawnStug", function(v) createFire(v.x, v.y, 3) for _ = 1, 3 do fireUpdate() end end, 5) == 100, "fire drives them out")
    clear()
    local gassed = bring("spawnStug")
    local before = americans()
    blendkorperEffect(gassed.x, gassed.y)
    check(americans() == before + 2, "alive, as Americans on foot: " .. americans() - before)

    -- the Greyhound's four riders: off once, whoever is hit, and the second man stays in the turret
    clear()
    local g = bring("spawnPuma")
    before = americans()
    pumaDrop(g)
    check(americans() == before + 4 and g.driver == 1 and g.gunner == 1, "four get off, both men stay: " .. americans() - before)
    pumaDrop(g)
    check(americans() == before + 4, "only once")
    clear()
    g = bring("spawnPuma")
    g.driver = 0 -- (a blast killed the second man with the riders still on)
    before = americans()
    G.openCrews()
    check(americans() == before + 4 and g.driver == 0 and g.gunner == 1, "the riders get off then too: " .. americans() - before)
    g.gunner = 0
    G.openCrews()
    check(g.abandonned == 1, "with nobody in it, it stops for good")
    clear()
    player.gainz = 100
    spawnPuma()
    player.gainz = gainz
    g = player.deployedVehicles[1]
    g.driver = 0 -- (a battle saved before this version, its riders long gone)
    before = americans()
    G.openCrews()
    check(americans() == before and g.gsDropped, "no riders out of thin air in an old battle")

    -- anti-tank hits: still a tank of armour 2 to them
    clear()
    m10 = bring("spawnStug")
    local armor
    local realDecision = abandonDecision
    abandonDecision = function(t) armor = t.armor end
    m10.gsArmor, m10.armor = 2, 1 -- (as inside a blast)
    m10.health, m10.maxHealth = 1e6, 1e6
    for _ = 1, 200 do ATdirectHit({ tag = "pakExplosion", x = m10.x, y = m10.y }, m10, 50) if armor then break end end
    abandonDecision = realDecision
    check(armor == 2 and m10.armor == 1, "an anti-tank hit sees armour 2: " .. tostring(armor))
    G.openCrews()
    check(m10.armor == 2 and m10.gsArmor == nil, "and it is put back")

    -- a fight: ten of your men with rifles against M10s and Greyhounds that come on
    clear()
    local crewed, okRun, err = 0, true, nil
    for k = 1, 10 do
        mnb2CallReinfButton("rifle", 0)
        local d = player.deployedTroops[#player.deployedTroops]
        d.x, d.y, d.targetx, d.targety, d.skill, d.maxHealth, d.health = 1500, 150 + k * 40, 1500, 150 + k * 40, 60, 5000, 5000
    end
    for k = 1, 4 do
        local v = bring(k <= 2 and "spawnStug" or "spawnPuma")
        v.x, v.y, v.targetx, v.targety = 2100, 120 + k * 110, 1900, 120 + k * 110
    end
    local all = {}
    for i, v in ipairs(player.deployedVehicles) do all[i] = v end
    okRun, err = pcall(function() for _ = 1, 900 do love.update(0.1) end end)
    for _, v in ipairs(all) do if v.health > 0 then crewed = crewed + men(v) end end
    print(("90 s of battle: %d of 8 crewmen left in their machines"):format(crewed))
    check(okRun, "the battle ran: " .. tostring(err))
    check(crewed < 8, "your riflemen shoot some of them")

    print(ok and "openCrewsGame: all checks pass" or "openCrewsGame: FAILED")
    love.event.quit(ok and 0 or 1)
end
