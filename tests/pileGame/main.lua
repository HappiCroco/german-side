-- germanSide: a big army and a long match, the whole mod in the REAL game, headless: the calls of their headquarters (script_crowd.lua G.SUPPORT), the airburst on
-- a pile of men, how the Americans grow, their gunners and riflemen against many (script_usHard.lua), and who notices what is coming (G.notice).
--   lovec tests/pileGame        SEED=5  TIMES=20 (airbursts of each kind)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/pileGame$", "")

function love.load()
    local H = assert(loadfile(WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua"))()
    local say = H.print
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    local seed, TIMES = tonumber(os.getenv("SEED")) or 5, tonumber(os.getenv("TIMES")) or 20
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

    local passes, fails = 0, 0
    local function check(c, m) if c then passes = passes + 1 else fails = fails + 1 say("FAIL " .. m) end return c end
    local said, plainSay = {}, anounceStuff
    anounceStuff = function(s, ...) said[#said + 1] = tostring(s) return plainSay(s, ...) end

    local function field(wave)
        player.deployedTroops, player.deployedVehicles, player.delayedAction, player.particles = {}, {}, {}, {}
        player.forest, player.losBlockers, player.groundType, player.lootables, player.buildings, player.placeables = {}, {}, {}, {}, {}, {}
        player.rocks, player.mineField, player.planes, player.explosions, player.topParticles = {}, {}, {}, {}, {}
        player.deco = { player.deco[1] }
        player.currentWave, player.tp, player.gameState, player.mnb2Miss, player.deployTimer = wave or 60, 99, 0, 0, 0
        player.airSuperiority, player.counterIntelTimer, player.scoutPlaneCover, player.bcModAlliesNoAir = 0, 0, 0, 0
        player.gsRadioUp, player.gsRadioDown, player.gsHq, player.gsArmySeen, player.gsCrowdVehicle, player.gsCrowdCommandos = nil, nil, nil, nil, nil, nil
        G.works = {}
        G.clearTeams()
        said = {}
    end
    local function men(n, group, where)
        local list = {}
        for i = 1, n do
            local d = assert(G.enlistFree(group, "rifle"), "a man")
            d.x, d.y = where(i)
            d.targetx, d.targety = d.x, d.y
            list[i] = d
        end
        return list
    end
    local function gi(x, y)
        for _ = 1, 20 do
            local before = #player.deployedTroops
            spawnAxisTroops(x, y, "")
            local d = player.deployedTroops[#player.deployedTroops]
            if #player.deployedTroops > before and d.tag == "axis" then d.gsEliteRolled = true return d end
            table.remove(player.deployedTroops)
        end
    end
    local function run(seconds, each)
        for _ = 1, seconds * 30 do
            player.deployTimer, player.mnb2Miss, player.gameState = 0, 0, 0
            if each then each() end
            love.update(1 / 30)
        end
    end
    local function queue(seconds) for _ = 1, seconds * 10 do delayUpdate(0.1) planeUpdate(0.1) end end
    local function up(list) local n = 0 for _, d in ipairs(list) do if d.dead == 0 and d.health > 10 then n = n + 1 end end return n end
    local function pile(i) return 700 + (i % 6) * 26, 300 + math.floor((i - 1) / 6) * 24 end
    local function spread(i) return 300 + (i % 20) * 90, 60 + ((i * 7) % 5) * 150 end

    -- ---------------------------------------------------------------- the airburst
    local function burst(n, group, beside)
        local down, pinned, near, sent = 0, 0, 0, 0
        for _ = 1, TIMES do
            field(60)
            local list = men(n, group, pile)
            local others = beside and men(8, "wehr", function(i) return 760 + (i % 2 == 0 and 260 or -260), 180 + i * 40 end) or {}
            local yank = gi(770, 380)
            local health, theirs = yank.health, 0
            for _, d in ipairs(others) do theirs = theirs + d.health end
            sent = sent + G.pileBursts()
            queue(24)
            down = down + n - up(list)
            for _, d in ipairs(list) do if d.pinned == 1 and d.dead == 0 then pinned = pinned + 1 end end
            for _, d in ipairs(others) do theirs = theirs - d.health if d.pinned == 1 then near = near + 1 end end
            check(yank.health == health and theirs == 0, "it spares the American in it, and your men 260 px beside it")
        end
        return down / TIMES / n, pinned / TIMES / n, near, sent / TIMES
    end
    for _, c in ipairs({ { "volks", 0.4, 0.7 }, { "wehr", 0, 0.02 }, { "ss", 0, 0 } }) do
        local down, pinned, near, sent = burst(40, c[1], true)
        say(("one on 40 %s: %.0f%% down, %.0f%% pinned, %d beside it pinned, %.1f a wave"):format(c[1], down * 100, pinned * 100, near, sent))
        check(sent == 1 and down >= c[2] and down <= c[3] and near == 0, "40 " .. c[1] .. ": as calculated")
    end
    field(60)
    men(34, "volks", pile)
    check(G.pileBursts() == 0, "34 on one spot: none")
    -- from 60 a second one, on another group, never on the same spot
    local at = {}
    local burstNow = gsPileBurstNow
    gsPileBurstNow = function(x, y) at[#at + 1] = { x, y, player.missionClock } return burstNow(x, y) end
    field(60)
    men(66, "volks", function(i) return 600 + (i % 9) * 22, 240 + math.floor((i - 1) / 9) * 22 end)
    check(G.pileBursts() == 2, "66: two are due")
    queue(45)
    check(#at == 1, "but with nobody else thick anywhere only one comes: " .. #at)
    at = {}
    field(60)
    men(66, "volks", function(i) return 600 + (i % 9) * 22, 240 + math.floor((i - 1) / 9) * 22 end)
    men(24, "wehr", function(i) return 1500 + (i % 6) * 26, 300 + math.floor(i / 6) * 26 end)
    G.pileBursts()
    queue(45)
    check(#at == 2 and math.abs(at[1][1] - at[2][1]) > 600, "with a second group it goes there: " .. #at)
    at = {}
    field(60)
    local moved = men(50, "volks", pile)
    G.pileBursts()
    queue(5)
    for i, d in ipairs(moved) do d.x, d.y = spread(i) end
    queue(30)
    check(#at == 0 and up(moved) == 50, "apart before it is aimed: none")
    gsPileBurstNow = burstNow
    field(60)
    local netted = men(40, "volks", pile)
    G.pileBursts()
    queue(14)
    createMNB2CamNet(760, 380)
    queue(10)
    local under = 0
    for _, d in ipairs(netted) do if (d.x - 760) ^ 2 + (d.y - 380) ^ 2 < 95 ^ 2 and d.health < d.maxHealth then under = under + 1 end end
    check(under == 0, "nobody under a cam net is touched: " .. under)

    -- ---------------------------------------------------------------- the calls of their headquarters
    local function callsAt(wave, n, group)
        local total, most = 0, 0
        for _ = 1, 40 do
            field(wave)
            men(n, group, spread)
            local done = G.waveSupport(G.armyPower())
            total, most = total + done.calls, math.max(most, done.calls)
        end
        return total / 40, most
    end
    for _, c in ipairs({ { 30, 0.3, 1.5, 3 }, { 60, 1.4, 2.7, 4 }, { 100, 2.3, 3.7, 6 }, { 200, 3.8, 5.2, 6 } }) do
        local mean, most = callsAt(c[1], 60, "volks")
        say(("60 Volkssturm, wave %d: %.1f calls a wave, %d at most"):format(c[1], mean, most))
        check(mean >= c[2] and mean <= c[3] and most <= c[4], "wave " .. c[1] .. ": " .. mean)
    end
    check((callsAt(200, 15, "wehr")) == 0, "15 Wehrmacht: none, at wave 200 too")
    -- they really come, one after the other, with a Jäger's warning in time
    field(200)
    men(60, "volks", spread)
    men(12, "jager", function(i) return 2000, i * 50 end)
    local made, one = {}, G.oneCall
    local clock = 0
    G.oneCall = function(...) local name = one(...) made[#made + 1] = { clock, name, #said } return name end
    local first, explode = nil, createExplosion
    createExplosion = function(kind, x, y, ...) if #made > 0 and not first then first = clock end return explode(kind, x, y, ...) end
    repeat player.delayedAction = {} until G.waveSupport(G.armyPower()).calls == 6
    for _ = 1, 70 * 10 do clock = clock + 0.1 delayUpdate(0.1) planeUpdate(0.1) end
    G.oneCall, createExplosion = one, explode
    local names = {}
    for k, m in ipairs(made) do names[k] = ("%s %.0f s"):format(m[2], m[1]) end
    say("one wave's calls: " .. table.concat(names, ", ") .. "; warnings: " .. table.concat(said, " | "))
    check(#made == 6 and math.abs(made[6][1] - made[1][1] - 40) < 1, "six calls, 8 s apart")
    check(#said >= 4, "twelve Jäger miss hardly any: " .. #said)
    check(first and first - made[1][1] >= 5, "nothing lands in the first seconds after the first: " .. tostring(first))
    -- each kind: seconds from the call (and the warning) to the first blast
    local pick = G.pickCall
    for _, call in ipairs(G.CROWD_CALLS) do
        if call[1] ~= "smoke" then
            G.pickCall = function() return call end
            local least = 99
            for _ = 1, 25 do
                field(60)
                men(20, "wehr", spread)
                local t, hit = 0, nil
                createExplosion = function(...) hit = hit or t return explode(...) end
                local rocket = spawnRocket
                G.oneCall()
                while not hit and t < 60 do t = t + 0.1 delayUpdate(0.1) planeUpdate(0.1) if #player.explosions > 0 then hit = hit or t end end
                spawnRocket = rocket
                least = math.min(least, hit or 99)
            end
            createExplosion = explode
            say(("%-24s lands %.1f s after the warning at the soonest"):format(call[1] .. ":", least))
            check(least >= 7.5, call[1] .. " leaves time to move: " .. least)
        end
    end
    G.pickCall = pick

    -- ---------------------------------------------------------------- the Americans grow
    local function plain(wave, n)
        field(wave)
        if n then men(n, "volks", spread) end
        local d = gi(3000, 360)
        local before = { d.health, d.maxHealth, d.skill }
        G.hardenNew()
        G.hardenNew()
        return d.health / before[1], d.skill - before[3], d.maxHealth / before[2]
    end
    for _, c in ipairs({ { 49, 1, 0 }, { 50, 1.1, 3 }, { 75, 1.2, 6 }, { 100, 1.3, 9 }, { 150, 1.473, 14 }, { 200, 1.669, 20 }, { 300, 2.142, 34 } }) do
        local health, skill, most = plain(c[1])
        check(math.abs(health - c[2]) < 0.01 and math.abs(most - c[2]) < 0.01 and skill == c[3], ("wave %d: x%.2f health, +%d skill"):format(c[1], health, skill))
        local big = plain(c[1], 60)
        check(math.abs(big - (1 + 2 * (c[2] - 1))) < 0.01, ("wave %d, against 60 Volkssturm: x%.2f"):format(c[1], big))
    end
    -- the morale the game's own waves come with, and what is left of it to break
    for _, c in ipairs({ { 30, 0 }, { 100, 0 }, { 200, 0 }, { 300, 0 }, { 300, 60 } }) do
        local was, is, full, n = 0, 0, 0, 0
        for _ = 1, 25 do
            field(c[1])
            if c[2] > 0 then men(c[2], "volks", spread) end
            for _ = 1, 8 do
                local d = gi(3000, 360)
                local m = d.morale
                d.gsHard = nil
                G.hardenNew()
                was, is, n = was + m, is + d.morale, n + 1
                if d.morale >= 95 then full = full + 1 end
            end
        end
        say(("wave %d, %d Volkssturm: a rifleman's morale %.0f, grown %.0f; %.0f%% of them can't be pinned at first"):format(c[1], c[2], was / n, is / n, 100 * full / n))
        check(is / n <= 81 and full == 0 and is >= was, "he can still be pinned and broken: " .. is / n)
    end
    -- pins: he shakes off as many % as he has more health, 75 at most
    for _, c in ipairs({ { 30, 0, 0 }, { 100, 0.2, 0.4 }, { 300, 0.65, 0.85 } }) do
        field(c[1])
        local me, him = men(1, "wehr", function() return 2700, 360 end)[1], gi(3000, 360)
        G.hardenNew()
        local n, kept = 0, 0
        for _ = 1, 2000 do
            him.pinned, him.state, him.pinResist, him.morale = 0, "idle", 0, 30
            local bare = him.gsHard
            him.gsHard = 0
            local rolls = love.math.getRandomState()
            soldierMissed(me.id, him.id, 0, 0, 0)
            local wouldBe = him.pinned == 1
            him.pinned, him.state, him.gsHard = 0, "idle", bare
            if wouldBe then
                love.math.setRandomState(rolls)
                soldierMissed(me.id, him.id, 0, 0, 0)
                n = n + 1
                if him.pinned ~= 1 then kept = kept + 1 end
            end
            player.particles = {}
        end
        say(("wave %d: of %d pins he shakes off %.0f%%"):format(c[1], n, 100 * kept / math.max(1, n)))
        check(n > 20 and kept / n >= c[2] and kept / n <= c[3], "wave " .. c[1] .. ": " .. kept .. " of " .. n)
    end

    -- ---------------------------------------------------------------- from further off
    for _, c in ipairs({ { 30, 700, false }, { 60, 1000, false }, { 60, 1250, true } }) do
        field(c[1])
        local me = men(1, "wehr", function() return 1000, 360 end)[1]
        if c[3] then local s = gi(3000, 100) s.tag, s.gsScout = "jager", true end
        local furthest = 0
        for x = 1500, 2600, 50 do
            local mg = gi(x, 360)
            G.makeGunner(mg)
            G.lookAway()
            if G.setUpGun(mg) then furthest = x - 1000 end
            mg.dead, mg.health = 1, 0
        end
        me.health, me.maxHealth = 1e6, 1e6
        say(("wave %d%s: a gunner sets up from %d px off"):format(c[1], c[3] and ", a scout sees you" or "", furthest))
        check(math.abs(furthest - c[2]) <= 50, "gunner at wave " .. c[1] .. ": " .. furthest)
    end
    -- riflemen about to be overrun go back, twice at most, and only against a big army; one who breaks is still taken
    for _, c in ipairs({ { 14, false }, { 60, true } }) do
        field(60)
        men(c[1], "volks", function(i) return 900 + (i % 6) * 20, 200 + i % 14 * 24 end)
        local him = gi(1250, 360)
        G.lookAway()
        check((him.gsAway ~= nil) == c[2], c[1] .. " Volkssturm before one American: " .. tostring(him.gsAway))
        if c[2] then
            local x = him.x
            him.health, him.maxHealth = 1e6, 1e6
            run(4, function() for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" then d.actionTimer, d.targetx, d.targety = 5, d.x, d.y end end end)
            say(("  he has gone back %.0f px in 4 s"):format(him.x - x))
            check(him.x > x + 60, "he goes back: " .. him.x - x)
            local slow = him.speed
            G.keepAway(20)
            check(him.gsAway == nil and him.speed < slow and him.gsAwaySpeed == nil, "there: at his own pace again, " .. him.speed .. " after " .. slow)
            local own = him.speed
            him.gsStand, him.gsAwayTimes, him.x, him.pinned = nil, 0, 1150, 0
            G.lookAway()
            check(him.gsAway ~= nil and him.speed > own, "again")
            him.retreating = 5
            G.enemyBreaks(him)
            G.keepAway(0.1)
            check(him.gsAway == nil and him.gsRout and him.gsRoutSpeed == own and him.speed > own, "he breaks on the way: he runs, and his own pace is kept for after")
            him.gsRout, him.gsRoutSpeed, him.retreating, him.speed, him.momentum = nil, nil, 0, own, 0
            him.gsAwayTimes, him.gsAway = 2, nil
            G.lookAway()
            check(him.gsAway == nil, "not a third time")
            local taker = men(1, "wehr", function() return him.x + 20, him.y end)[1]
            him.gsRout, him.health, player.tp, taker.dead = 5, 50, 0, 0
            G.checkCaptures()
            check(him.gsCaptured, "broken, he is a prisoner as ever")
        end
    end

    -- ---------------------------------------------------------------- whole waves, a horde and a small army, late in a match: nothing breaks
    for _, c in ipairs({ { 200, 80, "volks" }, { 200, 12, "wehr" } }) do
        field(c[1])
        local list = men(c[2], c[3], spread)
        local calls = 0
        G.oneCall = function(...) local name = one(...) if name then calls = calls + 1 end return name end
        for _ = 1, 3 do
            spawnMNB2Wave()
            run(40, function() if player.gameType ~= 1 then error("the match ended") end for _, d in ipairs(list) do d.health, d.dead = math.max(d.health, 20), 0 end end)
        end
        G.oneCall = one
        local yanks = 0
        for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" and d.dead == 0 then yanks = yanks + 1 end end
        say(("3 waves from %d against %d %s: %d strikes, %d Americans at the end"):format(c[1], c[2], c[3], calls, yanks))
        check(c[3] == "volks" and calls >= 9 or c[3] == "wehr" and calls <= 6, "strikes: " .. calls)
    end
    say(("pileGame: %d passed, %d failed"):format(passes, fails))
    os.exit(fails == 0 and 0 or 1)
end
