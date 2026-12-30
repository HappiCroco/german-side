-- germanSide: steps 2 to 5 of the Americans' plan (plans/us-side.md) in the REAL game, headless, with every script of the mod:
-- the medic, the mortarman, the radio operator (script_usMen.lua), the teams (script_usTeams.lua), the headquarters and the sky
-- (script_usHq.lua), the intelligence officer's questions (script_usOfficers.lua).
--   lovec tests/usSideGame          (SEED=n for another run; whether they make it too hard: tests/officerFights TEAMS=1)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/usSideGame$", "")

function love.load()
    local H = assert(loadfile(WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua"))()
    local say = H.print
    local passes, fails = 0, 0
    local function check(c, m) if c then passes = passes + 1 else fails = fails + 1 say("FAIL " .. m) end return c end
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    local seed = tonumber(os.getenv("SEED")) or 5
    love.math.setRandomSeed(seed)
    math.randomseed(seed)
    H.install()
    assert(loadfile(BASE .. "tests/panicPatch.lua"))()(H, BASE)
    assert(loadstring(H.readFile(H.VANILLA .. "/main.lua"), "@main.lua"))()
    for k, v in pairs(_G) do
        if type(k) == "string" and k:match("^steam") and type(v) == "function" then _G[k] = function() end end
    end
    for name in H.readFile(BASE .. "qm.toml"):gmatch('require%("includes/mods/germanSide/(%w+)"%)') do
        assert(loadfile(BASE .. "script_" .. name .. ".lua"), "script_" .. name)()
    end
    love.load()
    local G = germanSide
    G.makeGunPictures = function() return true end
    menuPage, player.gameState = 1, 1
    for _ = 1, 2 do love.update(1 / 30) end
    MainMenu.activate("gsWarSide_german")
    menu_classicButton()
    mnb2SubDeploy1Button()
    assert(player.gameState == 0 and player.gameType == 1 and G.active(), "Classic as the Germans did not start")

    -- a clean field, a line of yours at x 500; they can't die unless a test wants it
    local mine
    local function field(n, wave)
        player.deployedTroops, player.deployedVehicles, player.delayedAction, player.particles = {}, {}, {}, {}
        player.forest, player.losBlockers, player.groundType, player.lootables, player.buildings, player.placeables = {}, {}, {}, {}, {}, {}
        player.currentWave, player.tp, player.rocks = wave or 40, 10, {}
        player.gsHq, player.gsHqGone, player.gsSky, player.gsSkyWave, player.gsPlaneCalls = nil, nil, nil, nil, nil
        player.gsRadioDown, player.gsRadioUp = nil, nil
        G.works = {}
        G.clearTeams()
        mine = {}
        for i = 1, n or 6 do
            local d = assert(G.enlistFree("wehr", "rifle"), "a man")
            d.x, d.y, d.targetx, d.targety = 500, 60 + (i - 1) * 600 / math.max(1, (n or 6) - 1), 500, 60 + (i - 1) * 600 / math.max(1, (n or 6) - 1)
            d.health, d.maxHealth, d.xp = 1e6, 1e6, 5
            mine[i] = d
        end
    end
    local function run(seconds, each)
        for _ = 1, math.floor(seconds * 20) do
            player.deployTimer, player.mnb2Miss, player.gameState = 0, 0, 0
            love.update(0.05)
            if each and each() then return true end
        end
    end
    local function gi(x, y, health)
        for _ = 1, 20 do
            spawnAxisTroops(x, y, "")
            local d = player.deployedTroops[#player.deployedTroops]
            if G.plainAmerican(d) then
                d.health, d.maxHealth, d.gsEliteRolled, d.morale, d.maxMorale = health or 100, health or 100, true, 80, 100
                return d
            end
            table.remove(player.deployedTroops)
        end
        error("no plain GI")
    end
    local function holdFire() for _, d in ipairs(mine) do d.actionTimer = 5 end end

    -- ---------------------------------------------------------------- the medic
    field(2)
    local medic, hurt, stays = gi(1500, 360), gi(1300, 300), gi(1250, 420)
    G.makeMedic(medic)
    medic.health, medic.maxHealth = 1e6, 1e6
    stays.health, stays.maxHealth = 1e6, 1e6
    hurt.health = 6
    local up = run(40, function() holdFire() if hurt.dead == 0 and hurt.health < 6 then hurt.health = 6 end return hurt.health > 10 end)
    check(up and hurt.health >= 60 and hurt.state ~= "dead", "the medic walks to a wounded man and gets him up: " .. tostring(hurt.health))
    hurt.health, hurt.state = 6, "dead"
    check(G.findPatient(medic) == nil, "each man once")
    local other = gi(1200, 500)
    other.health = 5
    check(G.findPatient(medic) == other, "another one is next")
    mine[1].x, mine[1].y = 1260, 500
    check(G.findPatient(medic) == nil, "but not one your man stands beside")
    mine[1].x, mine[1].y, mine[1].targetx = 500, 60, 500
    other.health = 0
    death(other)
    local ahead = 0
    run(20, function() holdFire() if medic.x < stays.x then ahead = ahead + 1 end end)
    check(ahead < 60, "with nobody to help he keeps behind the others: " .. ahead)
    player.tp = 0
    medic.health = 5
    mine[1].x, mine[1].y = medic.x + 20, medic.y
    G.checkCaptures()
    check(medic.gsCaptured and player.tp == 2, "taken: +" .. player.tp .. " TP")

    -- ---------------------------------------------------------------- the mortarman
    field(6)
    local gun = gi(1700, 360)
    G.makeMortarman(gun)
    gun.health, gun.maxHealth = 1e6, 1e6
    local shells, real = 0, createExplosion
    createExplosion = function(kind, ...) if kind == "mortarExplosion" then shells = shells + 1 end return real(kind, ...) end
    run(60, function() holdFire() end)
    local at = gun.x - G.ownFrontLine()
    say(("the mortarman: %d shells in a minute, %.0f px from your line"):format(shells, at))
    check(shells >= 3 and shells <= 4, "he fires his three shells: " .. shells)
    check(at > 450 and at < 1000, "and keeps his distance: " .. math.floor(at))
    gun.mortar = gun.mortar + 3
    run(60, function() holdFire() end)
    check(shells >= 5, "and the next wave's: " .. shells)
    createExplosion = real

    -- ---------------------------------------------------------------- the radio operator
    field(8)
    local called, plainCall = {}, G.oneCall
    G.oneCall = function(used, ...) local name = plainCall(used, ...) called[#called + 1] = name player.delayedAction = {} return name end
    local men = { gi(1900, 200), gi(1900, 360), gi(1900, 500) }
    local radio = G.giveCalls(2, men)
    check(radio and radio.gsRole == "radio" and radio.spec == "comms" and radio.gsCalls == 2 and #men == 2, "one of the wave's men gets the radio and two calls")
    check(G.giveCalls(1, men) == radio and radio.gsCalls == 2 and G.giveCalls(2, men) == radio and radio.gsCalls == 2, "the next wave's go to the same man, what he hasn't made doesn't add up")
    radio.gsCalls, radio.health, radio.maxHealth = 2, 1e6, 1e6
    local calling = 0
    run(90, function() holdFire() if radio.gsCalling then calling = calling + 1 end end)
    say("his calls: " .. table.concat(called, ", "))
    check(#called == 2 and radio.gsCalls == 0 and calling > 60, "he makes them one by one, on his radio: " .. #called)
    check(called[1] ~= called[2], "two different kinds")
    check(radio.radio == 0, "never the game's own radio table")
    radio.gsCalls, radio.gsCallWait = 1, 0
    run(2, holdFire)
    check(radio.gsCalling ~= nil, "a third call begins")
    run(3, function() holdFire() radio.pinned = 1 end)
    check(not radio.gsCalling and #called == 2, "pinned, he breaks off")
    radio.health = 0
    death(radio)
    G.sendSpecialists({})
    check(G.giveCalls(1, men) == nil, "he is dead: no calls")
    player.currentWave = player.currentWave + 1
    check(G.giveCalls(1, men) == nil, "nor with the next wave")
    player.currentWave = player.currentWave + 1
    check(G.giveCalls(1, men) ~= nil, "the one after brings another")
    G.oneCall = plainCall

    -- the waves: jobs for men who came with them, not more men
    field(30, 40)
    local jobs, extraMen = { medic = 0, mortar = 0, radio = 0 }, 0
    for _ = 1, 60 do
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        player.gsRadioDown, player.gsRadioUp = nil, nil
        local plain = {}
        for i = 1, 6 do plain[i] = gi(1900, i * 100) end
        local n = #player.deployedTroops
        for role in pairs(G.sendSpecialists(plain)) do jobs[role] = jobs[role] + 1 end
        extraMen = extraMen + #player.deployedTroops - n
    end
    say(("in 60 waves: %d medics, %d mortarmen, %d radio operators, %d men more"):format(jobs.medic, jobs.mortar, jobs.radio, extraMen))
    check(jobs.medic > 12 and jobs.medic < 36 and jobs.mortar <= 3 and jobs.radio == 60 and extraMen == 0, "about as often as planned")
    -- a shell for a mortarman who is gone: nothing (the game's own crashed)
    check(pcall(giveMortarAmmo, 987654321, 3), "a shell for a man who is gone does nothing")
    -- the mortarman: one rifleman in a thousand
    local rolled, got = randNbr, 0
    for _ = 1, 20000 do
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        if G.sendSpecialists({ gi(1900, 100) }).mortar then got = got + 1 end
    end
    say("mortarmen among 20000 riflemen: " .. got)
    check(got >= 8 and got <= 40, "one in a thousand: " .. got)
    for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
    local four = { gi(1900, 100), gi(1900, 200), gi(1900, 300), gi(1900, 400) } -- (made with real dice)
    function randNbr(n) return n == G.MORTARMAN.oneIn and 1 or rolled(n) end
    check(G.sendSpecialists(four).mortar ~= nil and #G.roleMen("mortar") == 1, "one at a time")
    randNbr = rolled
    player.currentWave = 9
    for i = 1, 40 do
        local sent = G.sendSpecialists({ gi(1900, 100), gi(1900, 200), gi(1900, 300) })
        if i == 1 or sent.medic or sent.mortar or sent.radio then check(not sent.medic and not sent.mortar and not sent.radio, "none before wave 10") end
    end
    -- the radio operator's own calls: from wave 20, two from wave 100, whatever your army
    for _, c in ipairs({ { 19, 0 }, { 20, 1 }, { 99, 1 }, { 100, 2 }, { 300, 2 } }) do
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        player.currentWave, player.gsRadioDown, player.gsRadioUp = c[1], nil, nil
        local op = G.sendSpecialists({ gi(1900, 100), gi(1900, 200) }).radio
        check((op and op.gsCalls or 0) == c[2], "wave " .. c[1] .. ": " .. tostring(op and op.gsCalls) .. " calls of his")
    end

    -- ---------------------------------------------------------------- the teams
    field(6, 40)
    -- your men stand in the lower half: the upper lanes are the ones they don't see into behind a row of rocks
    for i, d in ipairs(mine) do d.y, d.targety = 520 + i * 25, 520 + i * 25 end
    for i = 0, 9 do player.rocks[#player.rocks + 1] = { x = 560 + i * 90, y = 400, size = 12, type = 1, rotation = 0 } end
    local sights = {}
    for _ = 1, 20 do local y = G.pickLane() sights[y] = (sights[y] or 0) + 1 end
    check((sights[90] or 0) + (sights[220] or 0) + (sights[350] or 0) >= 18, "they take the side your men can't see into")
    field(6, 40)
    local squad = {}
    for i = 1, 5 do squad[i] = gi(2000 + i * 20, 40 + i * 120) squad[i].health, squad[i].maxHealth = 1e6, 1e6 end
    run(1.5, holdFire)
    local team = G.teamOf(squad[1])
    check(team and #team.men == 5 and G.teamOf(squad[5]) == team, "five men, one team")
    local together, ticks, phases, moved, stood, last = 0, 0, {}, 0, 0, {}
    run(100, function()
        holdFire()
        if team.over then return true end
        phases[team.phase] = true
        local lo, hi = 1e9, 0
        local going, still = 0, 0
        for _, d in ipairs(squad) do
            lo, hi = math.min(lo, d.x), math.max(hi, d.x)
            if last[d] and math.abs(d.x - last[d]) > 0.5 then going = going + 1 else still = still + 1 end
            last[d] = d.x
        end
        ticks = ticks + 1
        if hi - lo < 420 then together = together + 1 end
        if team.phase == "bound" then if going > 0 then moved = moved + 1 end if still > 0 then stood = stood + 1 end end
    end)
    say(("the team: together %.0f%% of the way, bounding: somebody moves %d ticks, somebody stands %d"):format(together / ticks * 100, moved, stood))
    check(phases.form and phases.bound and together / ticks > 0.9, "they gather, then come together")
    check(moved > 60 and stood > 60, "one half goes, the other covers")
    local nearest = 1e9
    for _, d in ipairs(squad) do nearest = math.min(nearest, d.x - G.ownFrontLine()) end
    check(team.over and nearest < 400, "close to your line the game's own brain has them back: " .. math.floor(nearest))

    field(6, 40)
    squad = {}
    for i = 1, 5 do squad[i] = gi(1700 + i * 20, 40 + i * 120) squad[i].health, squad[i].maxHealth = 1e6, 1e6 end
    run(1.5, holdFire)
    team = G.teamOf(squad[1])
    for i = 1, 3 do squad[i].health = 0 death(squad[i]) end
    local x = squad[5].x
    run(1, holdFire)
    check(team.phase == "back", "half of them lost: they fall back")
    run(13, holdFire)
    check(squad[5].x > x + 200, "really back: " .. math.floor(squad[5].x - x) .. " px")
    for i = 1, 3 do gi(squad[5].x + 100, i * 150).health = 1e6 end
    run(3, holdFire)
    check(G.teamOf(squad[5]) and G.teamOf(squad[5]) ~= team and #G.teamOf(squad[5]).men == 5, "and make a new team with the next men")
    field(6, 14)
    for i = 1, 5 do gi(2000 + i * 20, 40 + i * 120) end
    run(1.5, holdFire)
    check(#G.teams == 0, "no teams before wave 15")

    -- ---------------------------------------------------------------- the headquarters
    field(6, 24)
    G.HQ.chance = 100
    G.waveHq()
    check(not player.gsHq, "no headquarters before wave 25")
    player.currentWave = 25
    G.waveHq()
    local hq = player.gsHq
    check(hq and hq.stage == "site" and hq.x - G.ownFrontLine() >= 1800 and hq.x - G.ownFrontLine() <= 2500, "two engineers set out for a place far off")
    local works = #G.works
    run(80, function() holdFire() return hq.stage == "up" end)
    check(hq.stage == "up" and #player.buildings == 2 and player.buildings[1].name == "tent" and #G.works == works, "they put up the tent and a net over it")
    run(15, holdFire)
    local crew = { officer = 0, radio = 0, mp = 0 }
    local function inPlace()
        local n = 0
        for _, d in ipairs(player.deployedTroops) do if d.gsPostX and math.abs(d.x - d.gsPostX) < 40 and math.abs(d.y - d.gsPostY) < 40 then n = n + 1 end end
        return n
    end
    for _, d in ipairs(player.deployedTroops) do
        if d.gsPostX then
            local what = d.tag == "officer" and "officer" or d.gsRole == "radio" and "radio" or d.tag == "feld" and "mp"
            crew[what] = crew[what] + 1
        end
    end
    check(crew.officer == 1 and crew.radio == 1 and crew.mp == 2 and inPlace() == 4, "an officer, a radio operator and two MPs in it: " .. inPlace())
    check(G.officersHere() == 0, "he doesn't count as one of the wave's officers")
    -- drawn only once it is found
    local drawn, realDraw = nil, nil
    check(not hq.seen, "nobody has told you")
    spotAllEnemies(1)
    check(hq.seen, "your Storch finds it")
    hq.seen = nil
    mine[1].x, mine[1].y, mine[1].targetx, mine[1].targety = hq.x - 500, hq.y, hq.x - 500, hq.y
    run(1, holdFire)
    check(hq.seen, "so does a man who comes near enough")
    -- an American in it calls no tanks
    local officer
    for _, d in ipairs(player.deployedTroops) do if d.gsPostX and d.tag == "officer" then officer = d end end
    check(not inHQ(officer), "an American in the tent has no radio table")
    mine[2].x, mine[2].y = hq.x, hq.y
    check(inHQ(mine[2]), "your man in it has")
    -- every third wave a call more
    local op
    for _, d in ipairs(player.deployedTroops) do if d.gsPostX and d.gsRole == "radio" then op = d end end
    op.gsCalls = 0
    for w = 26, 31 do player.currentWave = w G.waveHq() end
    check(op.gsCalls == 2, "one more call every third wave: " .. op.gsCalls)
    local front = G.giveCalls(1, { gi(1900, 300) })
    check(front and front ~= op and op.gsCalls == 2, "the waves' own calls go to a man with the men, not to him")
    front.health = 0
    death(front)
    -- blown up
    player.tp = 0
    destruction(hq.x, hq.y, 60)
    run(0.2, holdFire)
    check(not player.gsHq and player.tp == 5, "a blast takes it: +" .. player.tp .. " TP")
    check(inPlace() == 0, "its men are soldiers like the rest")
    player.currentWave = 40
    G.waveHq()
    check(not player.gsHq, "no other for 10 waves")
    player.currentWave = 41
    G.waveHq()
    check(player.gsHq and player.gsHq.stage == "site", "then they try again")
    -- the builders killed on the way
    for _, d in ipairs(player.deployedTroops) do if d.gsHqJob then d.health = 0 death(d) end end
    run(0.2, holdFire)
    check(not player.gsHq, "its engineers killed on the way: no headquarters")

    -- taken
    field(6, 40)
    player.gsHq = { x = 2600, y = 360, stage = "site", wave = 40 }
    hq = player.gsHq
    G.raiseHq(hq)
    run(14, holdFire)
    player.tp = 0
    mine[1].x, mine[1].y, mine[1].targetx, mine[1].targety = 2600, 360, 2600, 360
    run(7, function() holdFire() mine[1].x, mine[1].y = 2600, 360 end)
    check(player.gsHq ~= nil, "with its men alive it isn't yours")
    for _, d in ipairs(player.deployedTroops) do if d.gsPostX then d.health = 0 death(d) end end
    local far_ = gi(9000, 300)
    run(6.5, function() holdFire() mine[1].x, mine[1].y = 2600, 360 end)
    check(not player.gsHq and player.tp == 10, "their men dead and five seconds in it: +" .. player.tp .. " TP")
    check((far_.flagged or 0) > 50, "and you see every American for a minute: " .. math.floor(far_.flagged or 0))
    check(#player.buildings == 2 and not player.buildings[1].gsAmerican and inHQ(mine[1]), "the tent is yours")

    -- ---------------------------------------------------------------- the sky
    field(6, 49)
    player.gsHq = { x = 2600, y = 360, stage = "site", wave = 48 }
    G.raiseHq(player.gsHq)
    G.SKY.chance = 100
    local siggy = mine[1]
    siggy.spec = "comms"
    local function phone(id) siggy.callID, siggy.callx, siggy.cally = id, 1500, 360 return G.radioCall(siggy) end
    check(phone(1) == false and phone(13) == false and G.planesCalled() == 2, "you call planes: noted, and they fly")
    G.waveHq()
    check(not G.skyIsTheirs(), "not before wave 50")
    player.currentWave = 50
    player.gsPlaneCalls = {}
    G.waveHq()
    check(not G.skyIsTheirs(), "nor if you call no planes")
    phone(1) phone(14)
    local words = mnb2Strafe
    G.waveHq()
    check(G.skyIsTheirs() and player.gsSky == 70, "the officer calls it: " .. tostring(player.gsSky) .. " seconds")
    love.update(0.01)
    check(mnb2Strafe ~= words and mnb2Strafe:find("turn back") and mnb2Lightning:find("too fast"), "the buttons say so")
    player.tp = 5
    for _, c in ipairs({ { 1, 2 }, { 14, 2 }, { 4, 1 }, { 11, 1 } }) do
        local before = player.tp
        check(phone(c[1]) == true and player.tp == before + c[2], "call " .. c[1] .. " turned back, +" .. player.tp - before .. " TP")
    end
    local tp = player.tp
    check(phone(13) == false and player.tp == tp, "the Me 262 gets through")
    check(phone(3) == false, "artillery is no plane")
    player.tp = 20
    mnb2CallParaButton()
    check(player.tp == 20, "no paradrop, and nothing paid")
    G.oneCall = function(used) return used["artillery"] and not used["a strafing run"] and "planes" end
    local r = G.roleMen("radio")[1]
    r.gsLastCall = nil
    check(G.radioCallNow(r) == "planes", "their radio operator calls planes only")
    G.oneCall = plainCall
    run(72, function() holdFire() player.delayedAction = {} end)
    check(not player.gsSky and mnb2Strafe == words, "over after 70 seconds, the words are back")
    player.currentWave = 61
    phone(1) phone(1)
    G.waveHq()
    check(not player.gsSky, "not again for 12 waves")
    player.currentWave = 62
    createMNB2Bofor(900, 400)
    G.waveHq()
    check(player.gsSky == 35, "with a crewed Flak 38 of yours: " .. tostring(player.gsSky))
    destruction(player.gsHq.x, player.gsHq.y, 60)
    run(0.2, holdFire)
    check(not player.gsSky and not player.gsHq, "the tent blown up: the sky is free at once")

    -- ---------------------------------------------------------------- the intelligence officer's questions
    field(6, 40)
    local spy = gi(1450, 300)
    G.makeIntelMan(spy)
    spy.health, spy.maxHealth = 1e6, 1e6
    for i = 1, 6 do mine[i].x, mine[i].targetx = 500, 500 end
    createMNB2CamNet(500, 360)
    for i = 2, 6 do mine[i].y, mine[i].targety = 360 + i, 360 + i end
    local left = mine[1]
    left.x, left.y, left.health = 950, 330, 6
    check(G.crowdTarget() == left or G.crowdTarget() == nil, "your men under the net aren't seen")
    run(40, function() holdFire() if not left.gsAsked then left.health = 6 end return left.gsAsked end)
    check(left.gsAsked, "he goes to a wounded man of yours who was left behind")
    check(not G.givenAway(mine[3]) and (mine[3].flagged or 0) < 25 and G.crowdTarget() ~= mine[3], "but the net keeps the others hidden from him")
    player.buildings = {}
    check(G.givenAway(mine[3]) and G.crowdTarget() ~= nil, "torn down, he knows where they are")
    run(31, holdFire)
    check(not G.givenAway(mine[3]), "for half a minute")

    say(("usSideGame: %d passed, %d failed"):format(passes, fails))
    os.exit(fails == 0 and 0 or 1)
end
