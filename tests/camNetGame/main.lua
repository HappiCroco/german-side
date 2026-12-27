-- germanSide: what a cam net keeps off the men under it (script_camNets.lua), the whole mod in the REAL game, headless. Five
-- men under a net and one in the open beside it, whom the Americans see: every kind of strike called on him, your own support
-- turned on you by the intelligence officer, and the mortarman. Each once without the rule and once with it.
--   lovec tests/camNetGame        SEED=5  CALLS=60 (of each kind)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/camNetGame$", "")

function love.load()
    local H = assert(loadfile(WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua"))()
    local say = H.print
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    local seed, CALLS = tonumber(os.getenv("SEED")) or 5, tonumber(os.getenv("CALLS")) or 60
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

    -- px a blast kills or wounds to, and tears a net down from (the game's: createExplosion, destruction)
    local REACH = { artyExplosion = 100, hvyExplosion = 100, rocketExplosion = 50, stukaExplosion = 75, flakExplosion = 50,
        mortarExplosion = 50, bombExplosion = 100, v1 = 150 }
    local TEARS = { artyExplosion = 200, hvyExplosion = 50, rocketExplosion = 50, stukaExplosion = 150, flakExplosion = 2,
        mortarExplosion = 50, bombExplosion = 200, v1 = 200 }
    local blasts = {}
    local realExplosion, realV1 = createExplosion, gsOwnV1Arrives
    local function pretend(yes) -- (blasts are only noted, or real)
        createExplosion = yes and function(tag, x, y) blasts[#blasts + 1] = { tag = tag, x = x, y = y } end or realExplosion
        gsOwnV1Arrives = yes and function(x, y) blasts[#blasts + 1] = { tag = "v1", x = x, y = y } end or realV1
    end
    pretend(true)

    local NET = { x = 700, y = 360 }
    local hidden, bait, places
    local function man(x, y)
        local d = assert(G.enlistFree("wehr", "rifle"), "a man")
        places[d] = { x, y, health = d.health, most = d.maxHealth }
        return d
    end
    local function hold() -- everybody stays where he is, alive
        for d, p in pairs(places) do
            d.x, d.y, d.targetx, d.targety, d.moving = p[1], p[2], p[1], p[2], 0
            d.health, d.maxHealth, d.dead, d.onFire, d.pinned, d.morale, d.retreating = 5000, 5000, 0, 0, 0, 100, 0
            d.seeksCover, d.patrolTimer, d.momentum = 0, 5, 0
        end
    end
    local function field(inTheOpen)
        player.deployedTroops, player.deployedVehicles, player.delayedAction, player.particles = {}, {}, {}, {}
        player.forest, player.losBlockers, player.groundType, player.lootables, player.buildings, player.placeables = {}, {}, {}, {}, {}, {}
        player.rocks, player.mineField, player.planes, player.explosions, player.topParticles = {}, {}, {}, {}, {}
        player.deco = { player.deco[1] } -- (never none: the game reads its last one; nor all the craters of the last battle)
        player.currentWave, player.tp, player.gameState, player.mnb2Miss, player.deployTimer = 40, 99, 0, 0, 0
        player.airSuperiority, player.counterIntelTimer, player.scoutPlaneCover, player.bcModAlliesNoAir = 0, 0, 0, 0
        G.works = {}
        G.clearTeams()
        createMNB2CamNet(NET.x, NET.y)
        hidden, bait, places = {}, nil, {}
        for i, p in ipairs({ { 0, 0 }, { 85, 0 }, { -85, 0 }, { 0, 85 }, { 0, -85 } }) do hidden[i] = man(NET.x + p[1], NET.y + p[2]) end
        if inTheOpen then bait = man(NET.x + 170, NET.y) end
        hold()
    end
    local function drain() -- all that is queued goes off
        for _ = 1, 400 do
            if #player.delayedAction == 0 then break end
            player.planes = {}
            delayUpdate(0.5)
        end
    end
    local function dist(a, x, y) return math.sqrt((a.x - x) ^ 2 + (a.y - y) ^ 2) end
    -- did it get one of the men under the net, or tear it down? and how many blasts were there
    local function outcome()
        local got, torn, n = false, false, #blasts
        for _, b in ipairs(blasts) do
            for _, d in ipairs(hidden) do got = got or dist(d, b.x, b.y) < (REACH[b.tag] or 0) end
            torn = torn or dist(NET, b.x, b.y) < (TEARS[b.tag] or 0)
        end
        blasts = {}
        return got, torn, n
    end

    -- (to try numbers: NET="shell=310 mortar=200")
    for k, v in (os.getenv("NET") or ""):gmatch("(%w+)=(%d+)") do G.NET[k] = tonumber(v) end

    local realNets = G.nets
    local function rule(yes) G.nets = yes and realNets or function() return {} end end

    -- ---------------------------------------------------------------- 1. the radio operator's strikes, on the man beside the net
    local pick = G.pickCall
    local function strikes(call, flak)
        local r = { got = 0, torn = 0, n = 0 }
        field(true)
        if flak then createMNB2Bofor(600, 600) end
        G.pickCall = function() return call end
        for _ = 1, CALLS do
            assert(G.crowdTarget() == bait, "the man in the open is the target")
            assert(G.oneCall() == call[1])
            drain()
            local got, torn, n = outcome()
            r.got, r.torn, r.n = r.got + (got and 1 or 0), r.torn + (torn and 1 or 0), r.n + n
        end
        G.pickCall = pick
        return r
    end
    local perDamage = G.FLAK.perDamage
    G.FLAK.perDamage = 0 -- (the Flak fires, and misses)
    local function compare(what, run, still)
        rule(false)
        local was = run()
        rule(true)
        local now = run()
        say(("%-34s hits men under the net: %2d of %d without the rule, %d with it | tears it down: %2d, %d | blasts: %d, %d"):format(
            what, was.got, CALLS, now.got, was.torn, now.torn, was.n, now.n))
        check(was.got > 0, what .. ": without the rule it does get them")
        check(now.got == 0 and now.torn == 0, what .. ": with it never, and the net stands")
        check(now.n > was.n * (still or 0.9), what .. ": it still comes down, elsewhere: " .. now.n .. " blasts of " .. was.n)
    end
    for _, call in ipairs(G.CROWD_CALLS) do
        if call[1] ~= "smoke" then compare(call[1], function() return strikes(call) end, call[1]:find("strafing") and 0.3) end
        if call[1] == "a ground attack" then compare("a ground attack, Flak in reach", function() return strikes(call, true) end) end
    end
    G.FLAK.perDamage = perDamage
    field(false)
    check(G.crowdTarget() == nil and G.oneCall() == nil, "all of them under the net: no strike at all")
    -- what an American calls with a flare or smoke he throws still can (the owner's choice): the game's own functions
    local thrown = 0
    for _ = 1, CALLS do
        germanArtyPrefire(NET.x + 170, NET.y) -- (a flare)
        redSmokeBlast(NET.x + 170, NET.y)
        drain()
        if outcome() then thrown = thrown + 1 end
    end
    check(thrown > CALLS / 4, "a flare's artillery and red smoke's strafe still get them: " .. thrown .. " of " .. CALLS)

    -- ---------------------------------------------------------------- 2. your own support, turned on you
    local catch = G.INTEL.catch
    G.INTEL.catch = 100
    local function turnedOn(id)
        return function()
            local r = { got = 0, torn = 0, n = 0 }
            field(false)
            spawnAxisTroops(1700, 300, "")
            local spy = player.deployedTroops[#player.deployedTroops]
            G.makeIntelMan(spy)
            places[spy] = { 1700, 300 }
            local siggy = hidden[3]
            siggy.spec, siggy.xp = "comms", 100
            for _ = 1, CALLS do
                siggy.callID, siggy.callx, siggy.cally, siggy.badCalls = id, 3000, 360, 0
                if id == 9 or id == 10 then G.radioCall(siggy) siggy.callID = 0 end
                for _ = 1, 100 do
                    hold()
                    siggy.actionTimer, spy.actionTimer, player.deployTimer = 0, 5, 0
                    love.update(0.02)
                    if siggy.callID == 0 then break end
                end
                assert(siggy.callID == 0, "the call went through")
                drain()
                local got, torn, n = outcome()
                r.got, r.torn, r.n = r.got + (got and 1 or 0), r.torn + (torn and 1 or 0), r.n + n
            end
            return r
        end
    end
    compare("your Fw 190, turned on you", turnedOn(1), 0.5)
    compare("your bomb (the game's call 2)", turnedOn(2))
    compare("your artillery", turnedOn(3))
    compare("your Nebelwerfer", turnedOn(9))
    compare("your V-1s", turnedOn(10))
    G.INTEL.catch = catch

    -- ---------------------------------------------------------------- 3. the mortarman
    local function mortar(inTheOpen, seconds)
        field(inTheOpen)
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        local gun
        repeat
            if gun then table.remove(player.deployedTroops) end
            spawnAxisTroops(1450, 360, "")
            gun = player.deployedTroops[#player.deployedTroops]
        until G.plainAmerican(gun)
        G.makeMortarman(gun)
        places[gun] = { 1450, 360 }
        blasts = {}
        local rifle = 0
        for _ = 1, seconds * 20 do
            hold()
            for _, d in ipairs(hidden) do d.actionTimer = 5 end
            if bait then bait.actionTimer, bait.flagged = 5, 15 end
            gun.mortar, player.deployTimer, player.gameState = 3, 0, 0
            love.update(0.05)
            if gun.state == "aim" or gun.state == "fire" then rifle = rifle + 1 end
        end
        local shells, got = 0, 0
        for _, b in ipairs(blasts) do
            if b.tag == "mortarExplosion" then
                shells = shells + 1
                local hit = dist(NET, b.x, b.y) < 50
                for _, d in ipairs(hidden) do hit = hit or dist(d, b.x, b.y) < 50 end
                if hit then got = got + 1 end
            end
        end
        blasts = {}
        return shells, got, rifle
    end
    rule(false)
    local shells0, got0 = mortar(true, 400)
    rule(true)
    local shells1, got1 = mortar(true, 400)
    local shells2, _, rifle = mortar(false, 100)
    say(("the mortarman, 400 s, never out of shells: %d shells, %d on the net or its men without the rule | %d and %d with it | nobody in the open: %d shells, his rifle up %.0f%% of the time"):format(
        shells0, got0, shells1, got1, shells2, rifle / 20))
    check(got0 > 0 and got1 == 0, "no shell of his on the net")
    check(shells1 > shells0 / 3, "he shells the man in the open: " .. shells1)
    check(shells2 == 0, "only men under the net: he fires none")
    check(rifle > 0, "he uses his rifle on the ones he sees")

    -- ---------------------------------------------------------------- 4. for real: strikes on the man beside the net, everybody
    -- with the health he has (a shell's splinters fly twice as far as it kills)
    pretend(false)
    local function forReal(call)
        local r = { lost = 0, hurt = 0, nets = 0, bait = 0 }
        G.pickCall = function() return call end
        for _ = 1, CALLS do
            field(true)
            for d, p in pairs(places) do d.health, d.maxHealth = p.health, p.most end
            G.oneCall()
            drain()
            for _, d in ipairs(hidden) do
                r.hurt = r.hurt + math.max(0, places[d].health - math.max(0, d.health))
                if d.dead ~= 0 or d.health <= 10 then r.lost = r.lost + 1 end
            end
            if bait.dead ~= 0 or bait.health <= 10 then r.bait = r.bait + 1 end
            if #player.buildings == 0 then r.nets = r.nets + 1 end
        end
        G.pickCall = pick
        return r
    end
    local lost0, lost1, nets0, nets1, hurt1 = 0, 0, 0, 0, 0
    for _, call in ipairs(G.CROWD_CALLS) do
        if call[1] ~= "smoke" then
            rule(false)
            local was = forReal(call)
            rule(true)
            local now = forReal(call)
            say(("%d real times %-22s men under the net down: %3d, with the rule %d (health lost %5d, %d) | nets gone: %2d, %d | the man in the open: %2d, %2d"):format(
                CALLS, call[1], was.lost, now.lost, was.hurt, now.hurt, was.nets, now.nets, was.bait, now.bait))
            lost0, lost1, nets0, nets1, hurt1 = lost0 + was.lost, lost1 + now.lost, nets0 + was.nets, nets1 + now.nets, hurt1 + now.hurt
        end
    end
    check(lost0 > 0 and nets0 > 0, "without the rule real strikes kill men under the net and tear it down")
    check(lost1 == 0 and nets1 == 0 and hurt1 == 0, ("with it nobody is hurt and the net stands: %d down, %d nets, %d health"):format(lost1, nets1, hurt1))
    -- torn down, it is over
    field(false)
    destruction(NET.x + 30, NET.y, 50)
    check(#player.buildings == 0 and G.crowdTarget() ~= nil and not G.netHides(hidden[1]), "a blast close by tears it down, and they are seen again")

    -- nets side by side over the whole field: what finds no place is left out
    local wall = {}
    for x = 0, 20 do for y = 0, 7 do wall[#wall + 1] = { x = x * 100, y = y * 100 } end end
    check(G.offNets(1000, 360, G.NET.shell, wall) == nil, "nowhere to go: no shell")
    local x, y = G.offNets(3000, 360, G.NET.shell, wall)
    check(x == 3000 and y == 360, "away from any net: where it was meant to go")

    say(("camNetGame: %d passed, %d failed"):format(passes, fails))
    os.exit(fails == 0 and 0 or 1)
end
