-- germanSide: the blitzes in the REAL game, headless (the vcBot's headless game from
-- mnb-tools: no window, no sound, the vanilla Lua from game-versions/current).   lovec tests/blitzGame
-- The Scouts' blitz lays a smoke wall in front of them with the game's own throw, a broken Scout
-- behind your line routs west, and each blitz gets its extra roll (about twice as many).
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/blitzGame$", "")
local HEADLESS = os.getenv("MNB_HEADLESS") or (WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua")
if not io.open(HEADLESS, "rb") then HEADLESS = HERE .. "/../../../../workspace/mnb-tools/tools/vcBot/headless.lua" end

function love.load()
    local ok = true
    local H = assert(loadfile(HEADLESS), "no headless game at " .. HEADLESS)()
    local print = H.print
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    love.math.setRandomSeed(5)
    math.randomseed(5)
    H.install()
    H.loadGame()
    menu_classicButton()
    mnb2SubDeploy1Button()
    assert(player.gameState == 0 and player.gameType == 1, "Classic did not start")

    player.gsSide = "german" -- (script_costume.lua's G.active reads it)
    germanSide = { active = function() return player.gameType == 1 end }
    for _, f in ipairs({ "script_costume.lua", "script_icons.lua", "script_vehicles.lua", "script_morale.lua", "script_blitz.lua" }) do
        assert(loadfile(BASE .. f))()
    end
    local G = germanSide

    -- 1. the Scouts come in and throw their smoke wall
    local before = #player.deployedTroops
    local smoke0 = 0
    for _, b in ipairs(player.losBlockers) do if b.type == "smoke" then smoke0 = smoke0 + 1 end end
    mnb2CreateJagers()
    local scouts = {}
    for i = before + 1, #player.deployedTroops do
        local d = player.deployedTroops[i]
        if d.tag == "jager" then scouts[#scouts + 1] = d end
    end
    check(#scouts == 10, "ten Scouts came: " .. #scouts)
    local winding = 0
    for _, d in ipairs(scouts) do
        if d.state == "fragThrow1" and d.grenadeType == 2 and d.fragx > d.x + 200 then winding = winding + 1 end
    end
    check(winding == #scouts, "each winds up to throw smoke in front of him: " .. winding)
    local okRun, err = pcall(function() for _ = 1, 80 do love.update(0.1) end end) -- 8 s
    check(okRun, "the battle ran: " .. tostring(err))
    local walls, minX, maxX, minY, maxY = 0, 1e9, -1e9, 1e9, -1e9
    for _, b in ipairs(player.losBlockers) do
        if b.type == "smoke" then
            walls = walls + 1
            minX, maxX = math.min(minX, b.x), math.max(maxX, b.x)
            minY, maxY = math.min(minY, b.y), math.max(maxY, b.y)
        end
    end
    walls = walls - smoke0
    print(string.format("smoke screens: %d, x %d-%d, y %d-%d (Scouts came in at x 50)", walls, minX, maxX, minY, maxY))
    check(walls >= 8, "a smoke wall of 8+ screens went up: " .. walls)
    check(minX > 150 and maxX < 700, "in front of them, a few hundred px ahead")
    check(maxY - minY > 300, "across the field, a wall rather than a cloud")
    local spare = 0
    for _, d in ipairs(scouts) do if d.dead == 0 and (d.smoke or 0) >= 1 then spare = spare + 1 end end
    check(spare >= 8, "most still carry a grenade for later: " .. spare)

    -- 2. a broken Scout behind your line runs west, a broken GI at the front east
    local scout
    for _, d in ipairs(scouts) do if d.dead == 0 and not d.gsRout then scout = d break end end
    scout.retreating = 1
    G.enemyBreaks(scout)
    check(scout.gsRout and scout.gsRoutX < scout.x and scout.gsRoutX <= 0,
        "the Scout routs west to the map edge: " .. tostring(scout.gsRoutX))
    check(scout.speed == 95, "at his own quick pace, not 1.6 times it: " .. tostring(scout.speed))
    spawnAxisTroops(alliedFrontLine() + 900, 360, "")
    local gi = player.deployedTroops[#player.deployedTroops]
    gi.retreating = 1
    G.enemyBreaks(gi)
    check(gi.gsRout and gi.gsRoutX > gi.x, "a GI in front of your line still routs east")
    check(gi.speed == 80, "a GI (50) runs at 80: " .. tostring(gi.speed))

    -- 3. the extra rolls: about as many again as the game's own
    local counts, real = {}, {}
    for _, b in ipairs(G.AMERICAN_BLITZES) do
        real[b] = b.run
        b.run = function() counts[b.id] = (counts[b.id] or 0) + 1 end
    end
    player.currentWave, player.logicalWaveCounter, player.noEnemyTanks = 150, 150, 0
    local total = 0
    for _ = 1, 1000 do total = total + G.americanBlitzes(0) end
    -- 14 rolls x (1 - (1 - 150/15000)^2) = 0.28 a wave
    print(string.format("extra blitzes in 1000 waves at wave 150: %d", total))
    check(total > 200 and total < 360, "about one extra blitz in 3.5 waves at wave 150: " .. total)
    check(G.americanBlitzes(3) >= 3, "each game blitz held back is sent as one of ours")
    player.currentWave = 11
    local early = 0
    for _ = 1, 3000 do early = early + G.americanBlitzes(1) end
    check(early == 0, "none up to wave 11, the game's own neither: " .. early)
    player.currentWave = 12
    check(G.americanBlitzes(1) >= 1, "from wave 12 they come")
    player.currentWave = 150
    counts = {}
    for _ = 1, 2000 do G.sendBlitz() end
    local kinds = 0
    for _ in pairs(counts) do kinds = kinds + 1 end
    check(kinds == #G.AMERICAN_BLITZES, "every blitz on the list comes up: " .. kinds)
    counts = {}
    player.noEnemyTanks = 1
    for _ = 1, 2000 do G.sendBlitz() end
    for _, b in ipairs(G.AMERICAN_BLITZES) do
        if b.tanks then check(not counts[b.id], "the no-tanks directive holds " .. b.id) end
    end
    for b, run in pairs(real) do b.run = run end
    player.noEnemyTanks = 0

    -- each new one for real: the vehicles come, the alarm says so
    local said = {}
    local realAnnounce = anounceStuff
    anounceStuff = function(text, ...) said[#said + 1] = tostring(text) return realAnnounce(text, ...) end
    for _, id in ipairs({ "shermans", "tankDestroyers", "recon", "trucks" }) do
        local b
        for _, x in ipairs(G.AMERICAN_BLITZES) do if x.id == id then b = x end end
        player.tp = 0 -- (the cap is 20)
        local before, tp = #player.deployedVehicles, player.tp
        local okB, berr = pcall(b.run)
        check(okB, id .. " runs: " .. tostring(berr))
        local n = #player.deployedVehicles - before
        print(string.format("%s: %d vehicles (%s), +%d tp: %s", id, n,
            n > 0 and player.deployedVehicles[#player.deployedVehicles].tag or "-", player.tp - tp, said[#said] or "?"))
        check(n >= 2 and player.tp == tp + 10, id .. ": its vehicles and +10 TP")
    end

    -- the French Resistance: the game's own wave, then made to fight
    local beforeR = #player.deployedTroops
    local okR, rerr = pcall(mnb2CreateVolksBossWave, alliedFrontLine() + 1500)
    check(okR, "the Resistance wave runs: " .. tostring(rerr))
    local frenchies, weak = 0, 0
    for i = beforeR + 1, #player.deployedTroops do
        local d = player.deployedTroops[i]
        if d.tag == "volks" then
            frenchies = frenchies + 1
            if not (d.gsResistance and d.health >= 75 and d.maxHealth >= 75 and d.skill >= 25 and d.morale >= 20) then
                weak = weak + 1
                print("  weak Frenchman: health " .. d.health .. ", skill " .. d.skill .. ", morale " .. d.morale)
            end
        end
    end
    -- (the game makes 2% of them officers, who stay officers)
    check(frenchies >= 17 and weak == 0, "20 Frenchmen, each 75+ health, skill 25+, morale not halved: " .. frenchies .. ", weak " .. weak)

    -- the M10s: hull and turret, the game's M10 turret
    local m10s = {}
    for _, v in ipairs(player.deployedVehicles) do if v.tag == "stug" and v.faction ~= "allied" then m10s[#m10s + 1] = v end end
    love.update(0.1)
    local m10 = m10s[1]
    check(m10 and m10.turret == 1 and m10.bodyGun == 0 and m10.turretSpeed == 0.039 and m10.coax == 0,
        "the enemy M10 has the game's M10 turret")
    if m10 then
        m10.x, m10.y, m10.targetx, m10.targety, m10.rotation = 2500, 360, 2500, 360, math.rad(270)
        m10.turretCurrentAngle = m10.rotation
        local apart = 0
        local okT, terr = pcall(function()
            for _ = 1, 300 do -- 30 s with your men 600 px off to its side
                love.update(0.1)
                local d = math.abs((m10.turretCurrentAngle - m10.rotation + math.pi) % (2 * math.pi) - math.pi)
                apart = math.max(apart, d)
            end
        end)
        check(okT, "the battle ran with the M10s: " .. tostring(terr))
        print(string.format("M10 turret turned up to %.0f deg off its hull", math.deg(apart)))
        check(apart > math.rad(10), "its turret turns on its own, off the hull's line")
    end

    -- the Maverick blitz: five of the game's own random strafes, each from somewhere else; none is aimed
    do
        local M, blitz = G.MAVERICK, nil
        for _, b in ipairs(G.AMERICAN_BLITZES) do if b.id == "maverick" then blitz = b end end
        local realStrafe, realBlast, front = axisStrafe, createExplosion, alliedFrontLine()
        local starts, xs, ys = {}, {}, {}
        axisStrafe = function(x, ...) starts[#starts + 1] = x return realStrafe(x, ...) end
        createExplosion = function(tag, x, y) if tag == "flakExplosion" then xs[#xs + 1], ys[#ys + 1] = x, y end end
        for _ = 1, 10 do
            player.delayedAction, player.airSuperiority, player.tp = {}, 0, 0
            blitz.run()
            for _ = 1, 45 * 20 do delayUpdate(0.05) end
        end
        axisStrafe, createExplosion = realStrafe, realBlast
        check(#starts == 10 * M.runs and #xs == 10 * M.runs * 51, "five runs of 51 hits each: " .. #starts .. ", " .. #xs)
        table.sort(starts)
        check(starts[1] >= front - M.back and starts[#starts] <= front + M.ahead and starts[#starts] - starts[1] > 1400,
            ("they start anywhere from %d to %d px of your front"):format(starts[1] - front, starts[#starts] - front))
        local bands = {} -- (the field's height in tenths: a line would fill one or two of them)
        for _, y in ipairs(ys) do local k = math.min(10, math.floor(y / 72) + 1) bands[k] = (bands[k] or 0) + 1 end
        local least, most = 1e9, 0
        for k = 1, 10 do least, most = math.min(least, bands[k] or 0), math.max(most, bands[k] or 0) end
        print(("Maverick: starts %d to %d px from your front; hits in each tenth of the field's height: %d to %d of %d"):format(
            starts[1] - front, starts[#starts] - front, least, most, #ys))
        check(least > #ys * 0.07 and most < #ys * 0.13, "its hits are scattered over the whole field, no line")
        check(player.tp >= 10, "+10 TP")
        local came = 0
        player.delayedAction, player.currentWave = {}, M.from - 1
        for _ = 1, 3000 do if G.pickBlitz() == blitz then came = came + 1 end end
        player.currentWave, player.airSuperiority = 100, 50
        for _ = 1, 3000 do if G.pickBlitz() == blitz then came = came + 1 end end
        check(came == 0, "not before wave " .. M.from .. ", nor while you have air superiority: " .. came)
        player.airSuperiority = 0
        for _ = 1, 3000 do if G.pickBlitz() == blitz then came = came + 1 end end
        check(came > 100, "else it comes: " .. came .. " of 3000")
    end

    -- none comes twice in one wave; what one pays: 10 in any wave, the game's own and ours, and the words say so
    do
        local pick, giving = G.pickBlitz, giveTp
        local came, kinds, twice = {}, 0, false
        player.currentWave, player.airSuperiority = 150, 0
        for _ = 1, 40 do
            local b = G.pickBlitz(came)
            if b then twice = twice or came[b] came[b], kinds = true, kinds + 1 end
        end
        check(not twice and kinds == #G.AMERICAN_BLITZES, "each kind once in a wave: " .. kinds)
        for _, b in ipairs(G.AMERICAN_BLITZES) do
            for _, c in ipairs({ { 100, 10 }, { 300, 10 } }) do
                player.currentWave, player.tp, player.textCue, player.airSuperiority = c[1], 0, {}, 0
                G.pickBlitz = function() return b end
                G.sendBlitz()
                local words = ""
                for _, cue in ipairs(player.textCue) do words = words .. tostring(cue.name) .. "|" end
                check(player.tp == c[2], b.id .. " in wave " .. c[1] .. ": +" .. player.tp .. " TP")
                check(words:find("%f[%d]" .. c[2] .. "tp"), b.id .. ": " .. words)
            end
        end
        check(giveTp == giving, "and everything else pays as ever")
        G.pickBlitz, player.delayedAction = pick, {}
    end

    -- co-op, "Defend the middle" (mnb-coop/coop_defense.lua): a normal wave comes from both sides, a blitz from one, its vehicles too
    do
        local MOD = BASE .. "../mnb-coop/"
        for _, n in ipairs({ "coop_codec", "coop_profile", "coop_mods", "coop_net", "coop_defense" }) do
            package.preload["includes/mods/mnb_coop/" .. n] = function() return assert(loadfile(MOD .. n .. ".lua"))() end
        end
        local D = require("includes/mods/mnb_coop/coop_defense")
        local names = { "mnb2CreateJagers", "mnb2CreateFJ", "mnb2CreateSS", "mnb2CreateWerBossWave", "mnb2CreatePanzerBossWave", "mnb2CreateSniperBossWave", "mnb2CreateAirDropBossWave",
            "mnb2CreateVolksBossWave", "mnb2CreateGrenadierBossWave", "mnb2CreateLuftBossWave", "mnb2CreateFeldBossWave" }
        local plain = {}
        for _, n in ipairs(names) do plain[n] = _G[n] _G[n] = D.wrapSpecial(_G[n]) end -- (as mnb_coop_main.lua)
        mnbCoop = { defense = D }
        D.on, D.radarX = true, 6300
        local men, machines = player.deployedTroops, player.deployedVehicles
        local function side(list) local l, r, none = 0, 0, 0 for _, o in ipairs(list) do if o.faction == "axis" then if o.coopSide == "L" then l = l + 1 elseif o.coopSide == "R" then r = r + 1 else none = none + 1 end end end return l, r, none end
        local own = {}
        for _, d in ipairs(men) do if d.faction == "allied" then own[#own + 1] = d d.x, d.targetx = 6300, 6300 end end
        for _, b in ipairs(G.AMERICAN_BLITZES) do
            if b.id ~= "maverick" and b.id ~= "airborne" then -- (planes; men who are still in the air)
                for _ = 1, 2 do
                    player.deployedTroops, player.deployedVehicles, player.tp = {}, {}, 0
                    for i, d in ipairs(own) do player.deployedTroops[i] = d end
                    local pick = G.pickBlitz
                    G.pickBlitz = function() return b end
                    D.wrapWave(function() G.sendBlitz() end)()
                    G.pickBlitz = pick
                    local ml, mr = side(player.deployedTroops)
                    local vl, vr = side(player.deployedVehicles)
                    print(("co-op, both sides: %-15s %2d men left, %2d right, %d vehicles left, %d right"):format(b.id, ml, mr, vl, vr))
                    check((ml + vl == 0) ~= (mr + vr == 0), b.id .. ": from one side only")
                    if b.id == "recon" then check(vl + vr == 6, "six vehicles, not twelve: " .. vl + vr) end
                end
            end
        end
        for n, fn in pairs(plain) do _G[n] = fn end
        D.on, mnbCoop = false, nil
        player.deployedTroops, player.deployedVehicles = men, machines
    end

    -- a match's first 11 waves for real, every blitz roll coming up: nothing special
    player.currentWave, player.logicalWaveCounter, said = 0, 0, {}
    local realRoll, lastQuiet, firstBlitz = randNbr, 0, nil
    function randNbr(n) if n == 15000 then return 0 end return realRoll(n) end
    for _ = 1, 40 do
        spawnMNB2Wave()
        local blitz = false
        for _, text in ipairs(said) do if text:find("+10tp", 1, true) then blitz = true end end
        if blitz then firstBlitz = player.currentWave break end
        lastQuiet = player.currentWave
    end
    randNbr = realRoll
    check(firstBlitz == 12 and lastQuiet == 11,"with every roll coming up, from wave 12: " .. tostring(firstBlitz))

    -- real waves at wave 300: blitzes come, none of the game's German ones
    player.currentWave, player.logicalWaveCounter = 300, 300
    said = {}
    local okWaves, werr = pcall(function()
        for w = 1, 120 do
            spawnMNB2Wave()
            love.update(0.1)
            if w % 10 == 0 then
                for i = #player.deployedTroops, 1, -1 do
                    if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end
                end
                for i = #player.deployedVehicles, 1, -1 do
                    if player.deployedVehicles[i].faction ~= "allied" then table.remove(player.deployedVehicles, i) end
                end
            end
        end
    end)
    anounceStuff = realAnnounce
    check(okWaves, "120 waves ran: " .. tostring(werr))
    local blitzes, german = 0, 0
    for _, text in ipairs(said) do
        if text:find("+10tp", 1, true) then blitzes = blitzes + 1 end
        if text == mnb2v1 or text == mnb2Goth or text == mnb2Spec then german = german + 1 end
    end
    print(string.format("120 waves at wave 300: %d blitzes announced", blitzes))
    check(blitzes > 40, "about one blitz a wave or more at wave 300: " .. blitzes)
    check(german == 0, "no V1, Goliath or motorbike blitz: " .. german)

    print(ok and "blitzGame: all checks pass" or "blitzGame: FAILED")
    love.event.quit(ok and 0 or 1)
end
