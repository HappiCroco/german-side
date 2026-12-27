-- germanSide: what the Americans see (bigger waves and their support, commandos, Rangers):  lovec tests/crowd
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    -- queued results for the rolls that decide things (d100, d3000, d2, d10); empty: the top
    -- of the roll. Positions (d500, d720...) always roll their top.
    local rolls = {}
    local DECIDES = { [100] = true, [3000] = true, [2] = true, [10] = true }
    function randNbr(n)
        local r = DECIDES[n] and table.remove(rolls, 1)
        return r and math.min(n, r) or n
    end
    local seen = 0
    function squadSizer() return seen end
    function alliedFrontLine() return 1000 end
    function weaponCreator(w, tag) w.tag = tag; w.class = (tag == "bar") and "lmg" or "rifle" end
    function buffer(d, kind) d.buff[#d.buff + 1] = { buffType = kind, buffTimer = 30 } end
    local said = {}
    function anounceStuff(text) said[#said + 1] = text end
    local calls = {}
    local function counter(name) return function() calls[name] = (calls[name] or 0) + 1 end end
    germanArtyPrefire, alliedWPPrefire, preAirBurst = counter("arty"), counter("wp"), counter("airburst")
    spawnOpel, spawnPanzer = counter("opel"), counter("panzer")
    function spawnAxisTroops(x, y)
        table.insert(player.deployedTroops, { faction = "axis", tag = "axis", dead = 0, health = 150, maxHealth = 150,
            skill = 31, morale = 10, maxMorale = 100, x = x, y = y, frags = 0, buff = {}, weapon = { tag = "springfield", class = "rifle" } })
    end
    local waves = 0
    function spawnMNB2Wave() waves = waves + 1 end
    local dropped
    function dropLoot(dude) dropped = dude.frags end
    function love.update() return "updated" end
    local combined = 0
    function spawnCombinedForce() combined = combined + 1 end
    germanSide = { active = function() return player.gameType == 1 and player.gsSide == "german" end }
    assert(loadfile(BASE .. "script_crowd.lua"))()
    local G = germanSide

    player = { gameType = 1, gsSide = "german", mnb2SubGame = 0, currentWave = 30, deployedTroops = {}, delayedAction = {},
        noEnemyTanks = 0 }

    -- what the count brings grows in over the waves
    local ramp = {}
    for _, wave in ipairs({ 1, 5, 20, 40, 60, 200 }) do
        player.currentWave = wave
        ramp[#ramp + 1] = G.extraForCrowd(30)
    end
    check(table.concat(ramp, ",") == "1,1,2,4,5,5", "30 seen by wave 1, 5, 20, 40, 60, 200: " .. table.concat(ramp, ","))
    player.currentWave = 60 -- (the rest is all of it)

    -- the count: every man of yours alive, half under a cam net; no vehicles, no Americans
    player.deployedTroops = {
        { faction = "allied", playerControlled = 1, health = 50, x = 100, y = 100 },
        { faction = "allied", playerControlled = 1, health = 50, x = 400, y = 400 }, -- under the net
        { faction = "allied", playerControlled = 1, health = 0, x = 500, y = 500 },  -- dead
        { faction = "axis", playerControlled = 0, health = 150, x = 900, y = 100 },
    }
    player.deployedVehicles = { { faction = "allied", health = 200, driver = 1, gunner = 1, x = 300, y = 300 } }
    player.buildings = { { name = "camNet", x = 410, y = 400 } }
    check(G.strength() == 1.5, "a man under a cam net counts half, vehicles not at all: " .. G.strength())
    local function strengthOf(group, n)
        player.deployedTroops = {}
        for i = 1, n do player.deployedTroops[i] = { faction = "allied", playerControlled = 1, health = 50, gsGroup = group } end
        return G.crowd()
    end
    check(strengthOf("ss", 20) == 44 and strengthOf("volks", 60) == 36 and strengthOf("wehr", 20) == 20,
        "20 SS count as 44 men, 60 Volkssturm as 36")
    check(G.extraForCrowd(44) == 9 and G.extraForCrowd(36) == 7, "so 9 more Americans, and 7")
    -- they answer the average of the last 3 waves
    local ssArmy, volksArmy = { volks = 0, elite = 1, eliteMen = 12, tanks = 2 }, { volks = 1, elite = 0, eliteMen = 0, tanks = 0 }
    local known = G.knownArmy(ssArmy)
    check(math.abs(known.eliteMen - 4) < 0.01, "the first wave: a third of what they saw")
    G.knownArmy(ssArmy)
    known = G.knownArmy(ssArmy)
    check(math.abs(known.eliteMen - 12) < 0.01 and #player.gsArmySeen == 3, "the third: all of it")
    known = G.knownArmy(volksArmy)
    check(math.abs(known.volks - 1 / 3) < 0.01 and math.abs(known.eliteMen - 8) < 0.01, "you switch: they still expect the SS")
    player.currentWave = 1
    check(G.knownArmy(volksArmy) and #player.gsArmySeen == 1, "a new match: they know nothing yet")
    player.gsArmySeen, player.currentWave = nil, 30
    G.ramp = function() return 1 end -- (the rest is about all of it, at whatever wave)
    player.buildings, player.deployedVehicles, player.deployedTroops = nil, nil, {}
    G.strength = function() return seen end -- (the rest of the test sets the count by hand)

    -- 1. bigger waves
    check(G.extraForCrowd(12) == 0 and G.extraForCrowd(13) == 1 and G.extraForCrowd(20) == 3
        and G.extraForCrowd(35) == 7 and G.extraForCrowd(50) == 11 and G.extraForCrowd(72) == 17 and G.extraForCrowd(200) == 17,
        "one more American per 3 of your men above 12, less 15%, at most 17")
    heavyMortars, stukaStrafe = counter("mortars"), counter("ground")
    local ours = { faction = "allied", playerControlled = 1, dead = 0, health = 50, x = 900, y = 300 }
    player.deployedTroops = { ours }
    seen = 20
    check(#G.waveSupport(20).calls == 0, "20 seen, the roll fails: no call")
    rolls = { 5, 50 } -- (the Big Red One man's gun, then the call)
    spawnMNB2Wave()
    check(waves == 1 and #player.deployedTroops == 4 and player.deployedTroops[2].x == 2500, "a wave with 20 of yours seen: +3, at the wave's line")
    local gi, bro = player.deployedTroops[2], player.deployedTroops[4]
    check(bro.gsCrowd and bro.morale == 100 and bro.gsEliteRolled,
        "one of the crowd's men is Big Red One: full morale, no elite roll on top")
    check(bro.weapon.tag == "m3" and bro.skill == 41 and gi.weapon.tag == "springfield" and gi.skill == 31,
        "with a gun of his own (a grease gun) and +10 skill, the 29th with neither: " .. bro.weapon.tag .. " " .. bro.skill)
    check(not gi.gsCrowd and gi.morale == 80 and not player.deployedTroops[3].gsCrowd, "the other two are 29th, with morale 80")
    -- the calls: one per 8 above 12; the weighted pick (its roll at the top: the last, the ground attack)
    local first, second_ = player.delayedAction[1], player.delayedAction[2]
    check(first.action == "playStukaSound" and second_.action == "stukaStrafe" and second_.timer - first.timer == 9,
        "the ground attack: its siren 9 s ahead")
    check(#said == 0, "no text says a call is coming")
    check(calls.wp == nil, "never white phosphorus")
    seen, player.deployedTroops, said, calls = 10, { ours }, {}, {}
    spawnMNB2Wave()
    check(#player.deployedTroops == 1 and #said == 0 and next(calls) == nil, "10 seen: no one extra, no call")

    -- 2. support with the wave: no rolls between waves, nothing at all from the update
    seen = 200
    rolls = { 1 }
    check(love.update(1) == "updated", "the update returns the game's result")
    check(next(calls) == nil and #said == 0 and #player.deployedTroops == 1, "a huge crowd: nothing between waves")
    rolls = { 1, 1 }
    local done = G.waveSupport(30)
    check(done.vehicle == 0 and done.commandos == 0 and #done.calls == 2, "30 seen: two calls, no commandos, no vehicle")
    calls = {}
    rolls = { 1, 1, 1, 1, 1, 1, 1, 1, 1 } -- (the shells' misses roll too)
    done = G.waveSupport(500)
    check(#done.calls == 3 and calls.wp == nil, "500 seen: at most 3 calls a wave")
    check(done.calls[1] ~= done.calls[2] and done.calls[2] ~= done.calls[3] and done.calls[1] ~= done.calls[3],
        "three different kinds: " .. table.concat(done.calls, ", "))
    rolls = { 100, 1, 100 }
    check(#G.waveSupport(500).calls == 1, "one roll of three comes up: one call")
    rolls = {}
    -- every kind can come (the pick's roll set by hand), each aimed at your man
    local kinds = {}
    local realRoll = randNbr
    for roll = 1, 12 do
        function randNbr(n) if n == 12 then return roll end return n end
        kinds[G.pickCall(nil, { volks = 0, bunched = 8 })[1]] = true
    end
    check(kinds["smoke"] and kinds["an aimed strafing run"], "smoke, and the aimed strafe against riflemen")
    local aimedToo = false
    for roll = 1, 11 do
        function randNbr(n) if n == 11 then return roll end return n end
        if G.pickCall(nil, { volks = 0.8, bunched = 20 })[1] == "an aimed strafing run"
            or G.pickCall(nil, { volks = 0, bunched = 7 })[1] == "an aimed strafing run" then aimedToo = true end
    end
    check(not aimedToo, "no aimed strafe against a Volkssturm army, nor at fewer than 8 men together")
    randNbr = realRoll
    check(kinds["a rocket run"] and kinds["artillery"] and kinds["heavy mortars"] and not kinds["an airburst"] and kinds["a strafing run"] and kinds["a ground attack"],
        "artillery, heavy mortars, a strafing run, a rocket run, a ground attack; no airburst")
    local arty, mortars, artyAt, mortarsAt = germanArtyPrefire, heavyMortars, nil, nil
    function germanArtyPrefire(x) artyAt = x end
    function heavyMortars(x) mortarsAt = x end
    G.CROWD_CALLS[1][3](900, 300)
    G.CROWD_CALLS[2][3](900, 300)
    germanArtyPrefire, heavyMortars = arty, mortars
    check(math.abs(artyAt - 900) >= 450 and math.abs(mortarsAt - 900) >= 350, "the shells land beside him, not on him")
    player.delayedAction = {}
    G.CROWD_CALLS[3][3](900, 300)
    local hits, aimed = 0, true
    for _, a in ipairs(player.delayedAction) do
        if a.action == "createExplosion" then
            hits = hits + 1
            aimed = aimed and a.arg1 == "flakExplosion" and math.abs(a.arg2 - 900) <= 615 and math.abs(a.arg3 - 300) <= 200
        end
    end
    check(hits == G.STRAFE.hits and aimed, "the wide strafing run: small hits over the area")
    player.delayedAction = {}
    G.CROWD_CALLS[4][3](900, 300)
    hits, aimed = 0, true
    local A, middle, wings = G.AIMED_STRAFE, nil, { 0, 0 }
    for _, a in ipairs(player.delayedAction) do if a.action == "gsStrafePlane" then middle = a.arg2 end end
    for _, a in ipairs(player.delayedAction) do
        if a.action == "createExplosion" then
            hits = hits + 1
            local side = a.arg3 < middle and 1 or 2
            wings[side] = wings[side] + 1
            aimed = aimed and math.abs(a.arg2 - 900) <= A.length / 2
                and math.abs(math.abs(a.arg3 - middle) - A.gap / 2) <= A.loose + A.slant / 2
        end
    end
    check(hits == A.hits and aimed and wings[1] == hits / 2 and wings[2] == hits / 2 and math.abs(middle - 300) <= A.off,
        "the aimed one: two strips on the group, one under each wing of its plane")
    -- smoke between the lines, then the Americans near push
    local smokeAt
    function germanSmokePrefire(x) smokeAt = x end
    local near = { faction = "axis", tag = "axis", dead = 0, x = 1900, momentum = 10, gsEliteRolled = true }
    local away = { faction = "axis", tag = "axis", dead = 0, x = 9000, momentum = 10, gsEliteRolled = true }
    local before = player.deployedTroops
    player.deployedTroops = { near, away }
    G.CROWD_CALLS[5][3](900, 300)
    love.update(19)
    check(smokeAt == 1300 and near.momentum == 10, "smoke shells 300 px ahead of your line; the men wait for it")
    love.update(2)
    check(near.momentum == 90 and away.momentum == 10, "then those near push through it")
    player.deployedTroops = before
    check(player.delayedAction[2].timer - player.delayedAction[1].timer == 5, "its warning 5 s ahead")
    player.delayedAction, player.airSuperiority = {}, 60
    G.CROWD_CALLS[3][3](900, 300)
    check(#player.delayedAction == 1 and player.delayedAction[1].action == "airSupTell", "your air superiority stops it")
    player.delayedAction, player.airSuperiority = {}, nil
    G.CROWD_CALLS[6][3](900, 300)
    local rockets, plane, shout = {}, nil, nil
    for _, a in ipairs(player.delayedAction) do
        if a.action == "spawnRocket" then rockets[#rockets + 1] = a
        elseif a.action == "spawnME262Plane" then plane = a
        elseif a.action == "playAxisStrafeSound" then shout = a end
    end
    check(#rockets == G.ROCKETS.shots and rockets[1].arg1 > 900 and rockets[#rockets].arg1 < 900,
        "the rocket run: 6 rockets, walking left through him")
    check(plane.timer - shout.timer == G.ROCKETS.warn and rockets[1].timer + 1 >= plane.timer,
        "a shout 5 s ahead, the first rocket lands as the plane comes over")
    -- a man under a cam net isn't seen: nothing to aim at
    player.buildings = { { name = "camNet", x = 920, y = 310 } }
    calls, said, rolls = {}, {}, { 1, 1, 1 }
    done = G.waveSupport(100)
    check(#done.calls == 0 and #said == 0, "your only man under a cam net: no call")
    player.buildings = nil
    -- the calls aim where your men in the open stand thickest; a net hides the thickest bunch
    local lone = { faction = "allied", playerControlled = 1, dead = 0, health = 50, x = 2000, y = 600 }
    local bunch = {}
    for k = 1, 4 do bunch[k] = { faction = "allied", playerControlled = 1, dead = 0, health = 50, x = 900 + k * 20, y = 200 } end
    player.deployedTroops = { lone, bunch[1], bunch[2], bunch[3], bunch[4] }
    local picks = {}
    for _ = 1, 20 do local t = G.crowdTarget(); picks[t] = true end
    check(not picks[lone] and next(picks) ~= nil, "the calls go to the bunch of 4, never the lone man")
    player.buildings = { { name = "camNet", x = 950, y = 200 } }
    check(G.crowdTarget() == lone, "the bunch under a cam net: the lone man in the open")
    player.buildings = nil
    player.forest = { { type = 6, x = 2000, y = 600, radius = 28 } }
    check(G.crowdTarget() ~= lone, "the lone man inside a bush is hidden too: the bunch again")
    player.buildings = { { name = "camNet", x = 950, y = 200 } }
    check(G.crowdTarget() == nil, "the bunch under the net, the lone man in the bush: no call")
    player.buildings, player.forest, player.deployedTroops = nil, nil, { ours }
    -- what you field: the share of Volkssturm and elites, the crewed tanks
    local army = {}
    for i = 1, 10 do army[i] = { faction = "allied", playerControlled = 1, health = 50, gsGroup = i <= 6 and "volks" or i <= 8 and "ss" or nil } end
    player.deployedTroops = army
    player.deployedVehicles = { { faction = "allied", tag = "tiger", health = 100, driver = 1, gunner = 1 },
        { faction = "allied", tag = "panther", health = 100, driver = 0, gunner = 0 },
        { faction = "allied", tag = "kubel", health = 100, driver = 1, gunner = 1 } }
    local a = G.army()
    check(a.men == 10 and a.volks == 0.6 and a.elite == 0.2 and a.eliteMen == 2 and a.tanks == 1 and a.vehicles == 2,
        "6 of 10 Volkssturm, 2 SS, one crewed tank (an empty one and a car don't count)")
    local g1, r1 = G.answerFor(10, { volks = 1, elite = 0 })
    local g2, r2 = G.answerFor(10, { volks = 0, elite = 1 })
    check(g1 == 3 and r1 == 0 and g2 == 0 and r2 == 5, "10 extra men: at most 3 gunners against Volkssturm, 5 Rangers against the SS")
    player.deployedTroops, player.deployedVehicles, rolls = {}, {}, { 50, 51, 51 }
    G.reinforceWave(42, { volks = 1, elite = 0 })
    local came = 0
    for _, d in ipairs(player.deployedTroops) do if d.spec == "gunner" then came = came + 1 end end
    check(came == 1 and #player.deployedTroops == 9, "each gunner is a 50% roll, the others come as riflemen")
    player.deployedTroops, player.deployedVehicles, rolls = {}, {}, { 1, 1 }
    G.reinforceWave(42, { volks = 0.5, elite = 0.5 })
    local gunners, rangers, bros, gis = 0, 0, 0, 0
    for _, d in ipairs(player.deployedTroops) do
        if d.spec == "gunner" then gunners = gunners + 1; check(d.weapon.tag == "m1919" or d.weapon.tag == "bar", "a gunner's gun: " .. d.weapon.tag)
        elseif d.tag == "ss" then rangers = rangers + 1; check(d.health == 195, "a Ranger's health")
        elseif d.gsCrowd then bros = bros + 1 else gis = gis + 1 end
    end
    check(gunners == 2 and rangers == 2 and bros == 1 and gis == 4, ("a mixed army: %d gunners, %d Rangers, %d Big Red One, %d 29th"):format(gunners, rangers, bros, gis))
    check(a.vehicles == 2, "the tank and the car are vehicles")
    local function wanted(vehicles, tanks) return G.bazookasWanted({ vehicles = vehicles, tanks = tanks }) end
    check(wanted(0, 0) == 0 and wanted(1, 0) == 1 and wanted(2, 2) == 1 and wanted(4, 4) == 2 and wanted(9, 9) == 3,
        "bazookas: 1 for any vehicle, 2 for 4 tanks, never more than 3")
    player.deployedVehicles = { { faction = "allied", tag = "pak38", health = 100, driver = 1, gunner = 1 } }
    check(G.army().vehicles == 0, "a gun on the ground is no vehicle")
    player.deployedVehicles = {}
    player.deployedTroops, player.currentWave = {}, 20
    local fourTanks = { volks = 0, elite = 0, eliteMen = 0, tanks = 4, vehicles = 4 }
    done = G.waveSupport(5, fourTanks)
    check(done.bazookas == 2 and player.deployedTroops[2].shrek == 1 and player.deployedTroops[2].shrekShot == 1,
        "4 tanks and few men: 2 loaded bazookas")
    check(G.waveSupport(5, fourTanks).bazookas == 0, "both alive: no more the next wave")
    player.deployedTroops[1].dead = 1
    check(G.waveSupport(5, fourTanks).bazookas == 1, "one killed: the next wave brings one")
    -- they do their job themselves: a bazooka man fires at a crewed vehicle, a gunner sets up
    local hunter = player.deployedTroops[2]
    hunter.x, hunter.y, hunter.state = 1500, 300, "idle"
    local target = { faction = "allied", tag = "tiger", health = 600, driver = 1, gunner = 1, x = 1000, y = 300 }
    local mg = { faction = "axis", tag = "axis", dead = 0, health = 150, x = 1500, y = 200, buff = {}, weapon = { tag = "k98" } }
    G.makeGunner(mg)
    local german = { faction = "allied", playerControlled = 1, dead = 0, health = 50, x = 1000, y = 200 }
    player.deployedTroops, player.deployedVehicles = { hunter, mg, german }, { target }
    love.update(1)
    check(hunter.state == "bazooka1" and math.abs(hunter.fragx - 1000) <= 50, "the bazooka man fires at the tank")
    check(mg.bipod == 1 and mg.gsHold and mg.buff[1].buffType == "bipod", "the gunner sees a German and puts his bipod down")
    mg.targetx = 0
    love.update(1)
    check(mg.targetx == 1500 and mg.patrolTimer >= 1, "and stays there")
    love.update(12)
    check(mg.gsHold == nil, "for a while, then he moves up")
    hunter.state, target.driver, target.gunner = "idle", 0, 0
    love.update(1)
    check(hunter.state == "idle", "no rocket at an empty tank")
    player.deployedVehicles, player.deployedTroops = {}, {}
    -- commandos every 2nd wave, one per 4 elite men; a vehicle every 3rd wave from 45
    function G.army() return { volks = 0, elite = 0.3, eliteMen = 16, tanks = 0 } end
    player.gsCrowdCommandos, player.gsCrowdVehicle, player.deployedTroops, calls = nil, nil, {}, {}
    player.currentWave = 40
    rolls = { 1 } -- (no one to aim at: the calls' rolls bring nothing)
    function G.crowdTarget() return nil end
    randNbr, realRoll = function(n) return n == 2 and 1 or n end, randNbr
    done = G.waveSupport(50)
    randNbr = realRoll
    check(done.commandos == 4 and done.vehicle == 1 and calls.opel == 1, "50 seen: a team of 4 commandos, a vehicle")
    local c, second = player.deployedTroops[1], player.deployedTroops[2]
    player.currentWave = 41
    done = G.waveSupport(50)
    check(done.commandos == 0 and done.vehicle == 0, "the next wave: no commandos or vehicle")
    player.currentWave = 42
    done = G.waveSupport(50)
    check(done.commandos == 3 + 1 and done.vehicle == 0, "2 waves on: commandos again, still no vehicle")
    player.currentWave = 43
    done = G.waveSupport(50)
    check(done.vehicle == 1, "3 waves on: a vehicle")
    player.currentWave, player.noEnemyTanks = 46, 1
    done = G.waveSupport(50)
    check(done.vehicle == 0, "no vehicle under the no-tanks directive")
    player.noEnemyTanks = 0
    player.currentWave = 60
    function G.army() return { volks = 0, elite = 0.2, eliteMen = 6, tanks = 0 } end
    done = G.waveSupport(40)
    check(done.commandos == 1 and done.vehicle == 0, "6 elite men: one commando; no vehicle below 45 men")
    player.currentWave = 70
    function G.army() return { volks = 1, elite = 0, eliteMen = 0, tanks = 0 } end
    check(G.waveSupport(40).commandos == 0, "no commandos against Volkssturm")
    -- the game's crowd control (Combined Force) is off on this side
    spawnCombinedForce()
    check(combined == 0, "no Combined Force on the German side")
    player.gsSide = "us"
    spawnCombinedForce()
    check(combined == 1, "the US side keeps it")
    player.gsSide = "german"

    -- 3. commandos
    check(c.gsUsCommando and c.gsNoBreak and c.health == 210 and c.skill == 43 and c.morale == 100 and c.frags == 9999
        and c.pinResist == 75, "a commando: +60 health, +12 skill, full morale, endless grenades, hard to pin, never breaks")
    check(c.weapon.tag == "bren", "the team's first man has the Bren: " .. c.weapon.tag)
    check(second.weapon.tag == "sten" or second.weapon.tag == "stenMKVI", "the others a Sten: " .. second.weapon.tag)
    dropLoot(c)
    check(dropped == 0, "his grenades don't drop as 9999 loot when he dies")

    -- 4. Rangers
    local r = { faction = "axis", tag = "ss", dead = 0, buff = {}, weapon = { tag = "m2CarbineA1", class = "rifle" } }
    local mgRanger = { faction = "axis", tag = "ss", dead = 0, buff = {}, weapon = { tag = "m1919", class = "lmg" } }
    local yank = { faction = "axis", tag = "axis", dead = 0, buff = {}, weapon = { tag = "springfield", class = "rifle" } }
    player.deployedTroops, seen = { r, mgRanger, yank }, 0
    rolls = { 1 }
    love.update(0.1)
    check(r.gsRanger and r.buff[1].buffType == "hold fast" and r.buff[1].buffTimer == 999, "a Ranger: hold fast for good")
    check(r.weapon.tag == "m1", "mostly the Garand (a roll of 1)")
    check(mgRanger.weapon.tag == "m1919", "a Ranger machine gunner keeps his MG")
    check(not yank.gsRanger and #yank.buff == 0, "a plain rifleman is no Ranger")
    r.weapon.tag = "tommy"
    love.update(0.1)
    check(r.weapon.tag == "tommy" and #r.buff == 1, "made once")

    -- 5. a rifleman's elite: one roll each, 1 in 200
    local rolled = {}
    local realRoll = randNbr
    function randNbr(n) rolled[#rolled + 1] = n; return n == 200 and 1 or 1 end
    local lucky = { faction = "axis", tag = "axis", dead = 0, health = 150, maxHealth = 150, skill = 31, morale = 10,
        maxMorale = 100, buff = {}, weapon = { tag = "springfield", class = "rifle" } }
    local officer = { faction = "axis", tag = "officer", dead = 0, buff = {}, weapon = { tag = "m3", class = "smg" } }
    local stoss = { faction = "axis", tag = "axis", dead = 0, buff = {}, modularVariant = "stoss", weapon = { tag = "m3" } }
    player.deployedTroops = { lucky, officer, stoss }
    love.update(0.1)
    check(rolled[1] == 200, "the roll is 1 in 200")
    check(lucky.gsEliteKit == "us29th" and lucky.gsNoBreak and lucky.health == 195 and lucky.skill == 41
        and lucky.morale == 55, "a 1: the 29th's elite, the SS numbers on top, never breaks")
    check(lucky.gsRanger and lucky.buff[1].buffType == "hold fast" and lucky.weapon.tag == "m1", "and fights as a Ranger")
    check(not officer.gsEliteRolled and not stoss.gsEliteRolled, "officers and other mods' units don't roll")
    local count = #rolled
    love.update(0.1)
    check(#rolled == count, "each man rolls once")
    function randNbr(n) return n end
    local unlucky = { faction = "axis", tag = "axis", dead = 0, buff = {}, weapon = { tag = "springfield", class = "rifle" } }
    player.deployedTroops = { unlucky }
    love.update(0.1)
    check(unlucky.gsEliteRolled and not unlucky.gsEliteKit, "anything but a 1: a plain rifleman")
    randNbr = realRoll

    -- 6. the bazooka men: reloaded 20 s after a shot, not while firing
    local zook = { faction = "axis", tag = "axis", dead = 0, state = "idle", shrek = 1, shrekShot = 0, buff = {},
        gsEliteRolled = true, weapon = { tag = "springfield" } }
    player.deployedTroops = { zook }
    for _ = 1, 19 do love.update(1) end
    check(zook.shrekShot == 0, "19 s after his shot: still empty")
    love.update(1)
    check(zook.shrekShot == 1, "20 s: a rocket in again")
    zook.shrekShot, zook.state, zook.gsZookReload = 0, "bazooka2", 0
    for _ = 1, 30 do love.update(1) end
    check(zook.shrekShot == 0, "not reloaded while still firing")

    -- co-op Classic (mnb_coop): the team may field twice the crowd, so it counts as one share
    seen = 30
    check(G.crowdScale() == 1 and G.crowd() == 30, "no co-op: 30 seen count as 30")
    mnbCoop = { coopClassicRules = function() return true end }
    function coopSizeLimit() return 12 end
    check(G.crowdScale() == 2 and G.crowd() == 15, "co-op Classic (size limit 12): 30 seen count as 15")
    check(G.extraForCrowd(G.crowd()) == 1, "so the team's 30 men bring 1 more American a wave, not 6")
    mnbCoop.coopClassicRules = function() return false end
    check(G.crowdScale() == 1, "co-op mod on, but not a co-op Classic battle: no scaling")
    mnbCoop, coopSizeLimit = nil, nil

    -- not on the US side, not in trench mode
    for _, case in ipairs({ { "us", 0 }, { "german", 8 } }) do
        player.gsSide, player.mnb2SubGame, player.deployedTroops = case[1], case[2], {}
        seen = 50
        spawnMNB2Wave()
        check(#player.deployedTroops == 0, "no extra men on side " .. case[1] .. ", sub game " .. case[2])
    end

    print(ok and "crowd: all checks pass" or "crowd: FAILED")
    love.event.quit(ok and 0 or 1)
end
