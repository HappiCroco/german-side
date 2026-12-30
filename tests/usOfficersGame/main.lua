-- germanSide: the Americans' officers, their orders and the intelligence officer (script_usOfficers.lua) in the REAL game,
-- headless.   lovec tests/usOfficersGame        (whether he changes a fight: tests/officerFights)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/usOfficersGame$", "")
local HEADLESS = os.getenv("MNB_HEADLESS") or (WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua")
if not io.open(HEADLESS, "rb") then HEADLESS = HERE .. "/../../../../workspace/mnb-tools/tools/vcBot/headless.lua" end

function love.load()
    local ok = true
    local H = assert(loadfile(HEADLESS), "no headless game at " .. HEADLESS)()
    local print = H.print
    local passed = 0
    local function check(c, m) if c then passed = passed + 1 else ok = false; print("FAIL " .. m) end return c end
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    local seed = tonumber(os.getenv("SEED")) or 5
    love.math.setRandomSeed(seed)
    math.randomseed(seed)
    H.install()
    assert(loadfile(BASE .. "tests/panicPatch.lua"))()(H, BASE)
    H.loadGame()
    menu_classicButton()
    mnb2SubDeploy1Button()
    assert(player.gameState == 0 and player.gameType == 1, "Classic did not start")

    player.gsSide = "german"
    germanSide = { active = function() return player.gameType == 1 end }
    for _, f in ipairs({ "costume", "icons", "vehicles", "morale", "spoils", "crowd", "blitz", "usOfficers" }) do
        assert(loadfile(BASE .. "script_" .. f .. ".lua"))()
    end
    local G = germanSide

    local mine = {}
    for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.playerControlled == 1 then mine[#mine + 1] = d end end
    local home = {}
    for i, d in ipairs(mine) do home[d] = { x = 500, y = 120 + i * 80 } end
    -- a clean field: your men in a line at x 500, tough or not, and no waves
    local function field(health)
        player.deployedTroops, player.deployedVehicles, player.delayedAction, player.particles = {}, {}, {}, {}
        for _, d in ipairs(mine) do
            player.deployedTroops[#player.deployedTroops + 1] = d
            d.health, d.maxHealth, d.dead, d.x, d.y = health or 100, health or 100, 0, home[d].x, home[d].y
            d.targetx, d.targety, d.marked, d.markedTimer, d.pinned, d.morale, d.retreating = d.x, d.y, 0, 0, 0, 100, 0
        end
        player.forest, player.losBlockers = {}, {}
        player.currentWave, player.deployTimer = 40, 0 -- (a wave comes when it has run up)
    end
    local function run(seconds, each)
        for _ = 1, math.floor(seconds * 20) do
            player.deployTimer, player.mnb2Miss = 0, 0 -- (Americans past the line: the match isn't lost)
            love.update(0.05)
            if each then each() end
        end
        assert(player.gameState == 0, "the battle stopped")
    end
    local function squad(n, x)
        local men = {}
        for i = 1, n do
            local d
            repeat -- (the game makes 1 in 100 an officer by itself: not here)
                if d then table.remove(player.deployedTroops) end
                spawnAxisTroops(x, 100 + i * 60, "")
                d = player.deployedTroops[#player.deployedTroops]
            until d.tag == "axis" and d.spec == ""
            d.health, d.maxHealth, d.gsEliteRolled = 150, 150, true
            d.morale, d.maxMorale = 80, 100
            men[i] = d
        end
        return men
    end
    local function officer(x, y)
        local o = assert(G.spawnOfficer(x, y), "an officer")
        o.germRank = 1
        return o
    end
    local function mean(men, k) local s = 0 for _, d in ipairs(men) do s = s + d[k] end return s / #men end

    -- ---------------------------------------------------------------- "Follow me!"
    field(100000)
    local men = squad(8, 1400)
    local o = officer(1450, 360)
    check(o.tag == "officer" and o.weapon and o.weapon.tag ~= nil, "an officer is made")
    o.health, o.maxHealth, o.gsOrderWait = 100000, 100000, 999
    for _, d in ipairs(men) do d.health, d.maxHealth = 100000, 100000 end
    G.ORDERS.focusMen = 99 -- (charges only)
    o.germRank = 2 -- (a First Lieutenant: 8 men)
    local from = mean(men, "x")
    check(G.giveOrder(o) == "charge", "8 men and your line 900 px away: he charges")
    local covering, runners = {}, {}
    for _, d in ipairs(men) do if d.gsRun then runners[#runners + 1] = d elseif d.gsStand then covering[#covering + 1] = d end end
    print(("%d run, %d cover them"):format(#runners, #covering))
    check(#runners >= 3 and #runners + #covering == 8 and o.gsRun, "half of them run with him, the others cover those they can")
    men = runners
    from = mean(men, "x")
    check(hasBuffByTag("hold fast", men[1]) and hasBuffByTag("charge", men[1]), "they hold fast, with the game's charge buff")
    check(not G.unbreakable(men[1]), "which does nothing for their nerve")
    check(men[1].morale == 80, "a charge gives no nerve back: " .. tostring(men[1].morale))
    local back, last = 0, {}
    for _, d in ipairs(men) do last[d] = d.x end
    run(G.ORDERS.run + 0.5, function()
        for _, d in ipairs(men) do if d.gsRun and d.x > last[d] + 1 then back = back + 1 end last[d] = d.x end
    end)
    local gone = from - mean(men, "x")
    print(("the charge: %.0f px closer in %.0f s, %d steps back"):format(gone, G.ORDERS.run, back))
    check(gone > 300, "they came at least 300 px closer: " .. math.floor(gone))
    check(back == 0, "nobody turned round on the way")
    check(not men[1].gsRun and men[1].speed == 50, "then they have their own pace and their own mind back: " .. tostring(men[1].speed))
    local shots = 0
    for _, d in ipairs(men) do shots = shots + (tonumber(d.shots) or 0) end
    run(10)
    local after = 0
    for _, d in ipairs(men) do after = after + (tonumber(d.shots) or 0) end
    print(("shots: %d by the end of the charge, %d ten seconds later"):format(shots, after))
    check(mean(men, "x") < from - 200, "and they stay up there")
    run(G.ORDERS.hold)
    check(not men[1].gsHoldFast and not hasBuffByTag("hold fast", men[1]), "the hold fast runs out")

    -- ---------------------------------------------------------------- "Hold the line!", and his death
    field(100000)
    men = squad(6, 1300)
    o = officer(1350, 300)
    o.gsOrderWait = 999
    for i = 1, 3 do men[i].retreating, men[i].morale = 1, 0 G.enemyBreaks(men[i]) men[i].gsBroken = true end
    check(men[1].gsRout ~= nil, "three of them run")
    check(G.giveOrder(o) == "hold", "he has them hold the line")
    check(not men[1].gsRout and men[1].morale >= 50 and men[1].gsHoldFast, "they stop, with their nerve back")
    run(1.5)
    check(men[2].pinResist >= G.HOLD.pinResist, "hard to pin: " .. tostring(men[2].pinResist))
    men[2].morale = 60
    moraleHit(men[2], 10)
    check(men[2].morale == 50, "fire takes as much of their nerve as ever: " .. men[2].morale)
    men[1].morale = -5
    check(G.panics(men[1]), "but shot at long enough they break, while it lasts")
    local ran = false -- (the game looks at a man's nerve about once a second)
    run(2.5, function() ran = ran or men[1].gsRout ~= nil if not ran then men[1].morale = -5 end end)
    check(ran, "and run (prisoners, Beute)")
    o.health = 0
    death(o)
    run(0.1)
    check(not men[2].gsHoldFast and men[3].gsHoldFast == nil and not hasBuffByTag("hold fast", men[2]), "he falls: it is over at once")
    run(1.5)
    check((tonumber(men[2].pinResist) or 0) == 0, "and they are pinned like anyone again")

    -- ---------------------------------------------------------------- how many men one shout reaches, by rank
    local function crowdOf(n)
        local all = {}
        for i = 1, n do all[i] = squad(1, 1000 + i % 6 * 60)[1] all[i].y = 80 + i * 18 end
        return all
    end
    for rank, most in pairs({ 6, 8, 10, 12 }) do
        field(100000)
        men = crowdOf(30)
        o = officer(1150, 350)
        o.gsOrderWait, o.germRank = 999, rank
        for _, d in ipairs(men) do d.retreating, d.morale = 1, 0 G.enemyBreaks(d) d.gsBroken = true end
        check(G.giveOrder(o) == "hold", "30 men run: hold the line")
        local held, furthest, running, nearest = 0, 0, 0, 1e9
        for _, d in ipairs(men) do
            local gap = math.sqrt((d.x - o.x) ^ 2 + (d.y - o.y) ^ 2)
            if d.gsRout then running, nearest = running + 1, math.min(nearest, gap) end
            if d.gsHoldFast then held, furthest = held + 1, math.max(furthest, gap) end
        end
        check(held == most and running == 30 - most and furthest <= nearest, ("rank %d: %d men stop, the nearest, %d run on"):format(rank, held, running))
        for _, d in ipairs(men) do d.gsBroken = true if not d.gsRout then d.retreating, d.morale = 1, 0 G.enemyBreaks(d) end end
        check(G.giveOrder(o) ~= "hold", "not again right away")
        o.gsChargeWait = 0
        check(G.giveOrder(o) == "hold", "but later")
    end
    -- "Concentrate your fire!" too: the others choose their own targets
    field(100000)
    men = crowdOf(30)
    o = officer(1150, 350)
    o.gsOrderWait, o.germRank, G.ORDERS.focusMen, G.ORDERS.chargeMen = 999, 2, 3, 99
    for _, d in ipairs(mine) do d.spec, d.xp = "", 5 end
    mine[4].spec = "gunner"
    check(G.giveOrder(o) == "focus", "everyone on your machine gunner")
    local told = 0
    for _, d in ipairs(men) do if d.gsHoldFast then told = told + 1 end end
    check(told == 8 and mine[4].marked == 999, "8 men are told: " .. told)

    -- ---------------------------------------------------------------- "Concentrate your fire!"
    field(100000)
    men = squad(6, 1000)
    o = officer(1050, 300)
    o.gsOrderWait, G.ORDERS.focusMen, G.ORDERS.chargeMen = 999, 3, 99
    for _, d in ipairs(mine) do d.spec, d.xp = "", 5 end
    mine[4].spec = "gunner"
    check(G.giveOrder(o) == "focus" and mine[4].marked == 999, "everyone on your machine gunner")
    local on4, all = 0, 0
    run(8, function()
        for _, d in ipairs(men) do
            if d.state == "aim" or d.state == "fire" then all = all + 1 if d.targetPointer == mine[4].id then on4 = on4 + 1 end end
        end
    end)
    print(("on the marked man: %d of %d"):format(on4, all))
    check(all > 0 and on4 / all > 0.5, "most of them aim at him")
    run(G.ORDERS.focusTime + 2)
    check(mine[4].marked ~= 999, "for a while")
    G.ORDERS.chargeMen = 4
    mine[4].spec = ""

    -- ---------------------------------------------------------------- by himself, and the game's own orders are off
    field(100000)
    men = squad(8, 1300)
    o = officer(1350, 360)
    o.health, o.maxHealth, o.gsOrderWait = 100000, 100000, nil
    local given, realGive = {}, G.giveOrder
    G.giveOrder = function(x) local r = realGive(x) if r then given[#given + 1] = r end return r end
    local before = #player.deployedTroops
    run(60)
    G.giveOrder = realGive
    print("in a minute he gave: " .. table.concat(given, ", "))
    check(#given >= 2 and #given <= 4, "an order every 20 seconds or so: " .. #given)
    check(o.skillCoolDown > 900, "the game's random orders never come")
    local more = 0
    for i = before + 1, #player.deployedTroops do if player.deployedTroops[i].faction == "axis" then more = more + 1 end end
    check(more == 0, "no free riflemen: " .. more)

    -- ---------------------------------------------------------------- the Big Red One: guns of their own, and the skill for them
    field(100000)
    local guns, count = {}, 0
    for _ = 1, 200 do
        spawnAxisTroops(1300, 300, "")
        local d = table.remove(player.deployedTroops)
        if d.tag == "axis" and d.weapon.tag == "k98" then
            local plain = d.skill
            G.makeCrowdMan(d)
            if count == 0 then check(d.skill == plain + 10, "+10 combat skill: " .. plain .. " -> " .. d.skill) end
            guns[d.weapon.tag], count = (guns[d.weapon.tag] or 0) + 1, count + 1
        end
    end
    local list = {}
    for tag, n in pairs(guns) do list[#list + 1] = tag .. " " .. n end
    print("the Big Red One's guns: " .. table.concat(list, ", "))
    check(guns.m1 and guns.m3 and guns.sten and guns.tommy and guns.m1Carbine and not guns.k98 and guns.m1 > count * 0.25,
        "Garands most of all, grease guns, Stens, Thompsons and carbines")
    men = squad(3, 1300)
    G.makeCrowd29(men[1])
    G.makeGunner(men[2])
    weaponCreator(men[3].weapon, "bar")
    G.makeCrowdMan(men[3])
    check(men[1].weapon.tag == "k98" and not men[1].gsCrowd, "the 29th keep the plain rifle (the Springfield here)")
    check(not men[2].gsCrowd and (men[2].weapon.tag == "m1919" or men[2].weapon.tag == "bar"), "a machine gunner is none of them")
    check(men[3].weapon.tag == "bar", "and a man with something better keeps it")

    -- ---------------------------------------------------------------- Rangers, paratroopers, Air Corps
    field()
    men = squad(2, 1200)
    men[1].morale, men[2].morale, men[2].x = 0, 0, 2200
    spawnAxisTroops(1250, 160, "")
    local ranger = player.deployedTroops[#player.deployedTroops]
    G.makeRangerMan(ranger)
    check(G.panics(men[1]) and G.panics(men[2]) and not G.panics(ranger), "a man beside a Ranger can break, only the Ranger can't")
    -- nobody loses less nerve than anybody else: beside a Ranger, as Air Corps, on an officer's order; under fire and when a man falls
    local function loses(what)
        men[1].morale, men[2].morale = 80, 80
        moraleHit(men[1], 11) moraleHit(men[2], 11)
        check(men[1].morale == 69 and men[2].morale == 69, what .. ": all of the morale loss, as a man alone: " .. men[1].morale .. ", " .. men[2].morale)
        local fallen = squad(1, 1200)[1]
        fallen.xp, fallen.health, fallen.x, fallen.y = 0, 0, men[1].x + 40, men[1].y
        death(fallen)
        check(men[1].morale == 69 - G.MORALE.buddyDeath and men[2].morale == 69, what .. ": and all of a buddy's death: " .. men[1].morale)
    end
    loses("beside a Ranger")
    G.holdFast(men[1])
    loses("holding fast")
    men[1].tag = "luft"
    loses("the Air Corps")
    check(G.panics(men[1]), "and they can break")
    men[2].tag, men[2].health, men[2].maxHealth = "fj", 1e9, 1e9
    local said, realFloaty = 0, floatyText
    floatyText = function(d, text, ...) if tostring(text):find("All The Way") then said = said + 1 end return realFloaty(d, text, ...) end
    for _ = 1, 1000 do soldierHit(mine[1].id, men[2].id) player.particles, player.textCue = {}, {} end
    floatyText = realFloaty
    check(said > 150 and said < 250, "one bullet in five does nothing to a paratrooper: " .. said .. " of 1000")

    -- ---------------------------------------------------------------- the intelligence officer
    field(100000)
    player.currentWave, player.gsIntelWave = 29, nil
    for _ = 1, 50 do G.sendIntel() end
    check(not G.intelMan(), "none before wave 30")
    player.currentWave = 30
    local spy
    for _ = 1, 200 do spy = spy or G.sendIntel() end
    check(spy and spy.gsIntel and G.intelMan() == spy, "then one")
    for _ = 1, 200 do check(not G.sendIntel(), "never two") end
    spy.health, spy.maxHealth = 100000, 100000
    run(40, function() spy.morale = 1e6 end) -- (he can break and run like anyone: not here)
    local near = spy.x - G.ownFrontLine()
    print(("he stands %.0f px from your line"):format(near))
    check(near > 650 and near < G.INTEL.reach, "he keeps his distance, close enough to do harm")
    local turned = 0
    spy.pinned = 0
    local words, realAnnounce, plainWords = nil, anounceStuff, cautionTxt
    anounceStuff = function(text) words = text end
    for _ = 1, 500 do if axisCounterIntel() then turned = turned + 1 end player.textCue = {} end
    anounceStuff = realAnnounce
    check(tostring(words):find("INTEL COUNTER INTELLIGENCE", 1, true) and cautionTxt == plainWords, "the warning names Intel, not the Rangers: " .. tostring(words))
    check(turned > 250 and turned < 350, "your support is turned on you 6 times in 10: " .. turned / 5 .. "%")
    spawnAxisTroops(1200, 300, "")
    G.makeRangerMan(player.deployedTroops[#player.deployedTroops])
    player.tp = 0
    spy.x, spy.y = mine[1].x + 30, mine[1].y
    G.checkCaptures()
    check(spy.gsCaptured and player.tp == 5, "he gives himself up: +" .. player.tp .. " TP")
    check(not axisCounterIntel(), "and nobody turns your support any more, a Ranger neither")

    -- ---------------------------------------------------------------- the blitzes
    local function blitz(id)
        field(100000)
        for _, b in ipairs(G.AMERICAN_BLITZES) do
            if b.id == id then
                local n = #player.deployedTroops
                b.run()
                local all_ = #player.deployedTroops - n
                G.leadBlitz(b, n)
                local led = 0
                for i = n + 1, #player.deployedTroops do if player.deployedTroops[i].tag == "officer" then led = led + 1 end end
                return all_, #player.deployedTroops - n, led
            end
        end
    end
    for _, id in ipairs({ "gi", "rangers", "paratroopers", "airCorps", "replacements", "resistance", "scouts", "engineers" }) do
        local sent, came, led = blitz(id)
        print(("%s: %d men, %d come, %d of them officers"):format(id, sent, came, led))
        if id == "engineers" then check(came == sent, "the engineers all come")
        else check(came < sent + led and came >= math.floor(sent * (1 - G.BLITZ.fewer) * 0.94), id .. ": fewer of them") end
        if id ~= "resistance" and id ~= "scouts" and id ~= "engineers" then check(led >= 1, id .. ": with an officer") end
    end
    -- co-op copies every man of a wave who has no side yet (mnb-coop coop_defense.lua; the real thing: its tests/screentest
    -- pairOfficers.lua): a blitz's officer has the blitz's side, the intelligence officer his own
    for _, b in ipairs(G.AMERICAN_BLITZES) do
        if b.id == "gi" then
            field(100000)
            local n = #player.deployedTroops
            b.run()
            local own = 0
            for i = n + 1, #player.deployedTroops do
                local d = player.deployedTroops[i]
                d.coopSide = "L"
                if d.tag == "officer" then own, d.tag = own + 1, "vg" end -- (the game makes 1 man in 100 one: then nobody is added)
            end
            G.leadBlitz(b, n)
            local o = player.deployedTroops[#player.deployedTroops]
            check(o.tag == "officer" and o.coopSide == "L", "co-op: he comes from the side his blitz comes from")
            if own > 0 then print("(the blitz had " .. own .. " officer of its own)") end
        end
    end
    mnbCoop = {}
    player.currentWave, player.gsIntelWave = 40, nil
    local spy2
    for _ = 1, 200 do spy2 = spy2 or G.sendIntel() end
    check(spy2 and spy2.coopSide == "R", "co-op: the intelligence officer is never copied")
    mnbCoop = nil

    -- none is certain: with no roll coming up, none comes, and the early waves rarely have one
    local came, real, roll = 0, {}, G.blitzRoll
    for _, b in ipairs(G.AMERICAN_BLITZES) do real[b] = b.run b.run = function() end end
    G.blitzRoll = function() return false end
    for wave = 1, 60 do
        player.currentWave = wave
        came = came + G.americanBlitzes(0)
    end
    check(came == 0, "no roll, no blitz: " .. came)
    G.blitzRoll = roll
    local matches = 0
    for _ = 1, 400 do
        for wave = 12, 15 do
            player.currentWave, player.logicalWaveCounter = wave, wave
            if G.americanBlitzes(0) > 0 then matches = matches + 1 break end
        end
    end
    for b, r in pairs(real) do b.run = r end
    print(("a blitz by wave 15 in %d of 400 matches"):format(matches))
    check(matches < 60, "by chance alone")

    print(("usOfficersGame: %d passed, %s"):format(passed, ok and "0 failed" or "FAILED"))
    os.exit(ok and 0 or 1)
end
