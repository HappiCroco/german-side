-- germanSide: the SS's own 36 steps (script_doctrineSS.lua, script_doctrineKit.lua), each in a real mission of the REAL game, headless.
--   lovec tests/ssStepsGame          (SEED=n for another run)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))

function love.load()
    local t = assert(loadfile(HERE .. "/../stepsKit.lua"))().open(HERE, "ss")
    local G, W, Doc, K, S = t.G, t.W, t.Doc, t.K, t.G.SS_STEPS
    local check, only, start, act, click, second, T, frames, bonus, yank = t.check, t.only, t.start, t.act, t.click, t.second, t.T, t.frames, t.bonus, t.yank

    -- ---------------------------------------------------------------- BUNKER LINE
    only("PATROL REPORT", "COVER ME", "STORM THE TENT", "BUNKER CRACKERS", "TRENCH FIGHTERS", "TURNED ROUND", "FIRST ONE IN")
    start("bunker", 3)
    local m = t.m
    check(m.tape and m.gap and m.line == 5000, "PATROL REPORT: tape through the gap at " .. tostring(m.gap))
    local clean = true
    for _, mine in ipairs(player.mineField) do if mine.x > m.line - 960 and mine.x < m.line - 420 and math.abs(mine.y - m.gap) < 50 then clean = false end end
    check(clean, "and no mine lies between the tapes")
    local bunkers = K.bunkers()
    check(#bunkers == 2 and #K.americansIn(bunkers[1]) == 2 and #K.americansIn(bunkers[2]) == 2, "two bunkers, two men each: " .. #bunkers .. ", " .. #K.americansIn(bunkers[1]))
    t.place(1500)
    t.blind()
    act("COVER ME")
    click(bunkers[1].x + 10, bunkers[1].y)
    local down = 0
    for _, d in ipairs(K.americansIn(bunkers[1])) do if d.pinned == 1 then down = down + 1 end end
    check(down == 2 and m.used["COVER ME"] == 1, "COVER ME: " .. down .. " of 2 keep their heads down")
    frames(30 * 8)
    down = 0
    for _, d in ipairs(K.americansIn(bunkers[1])) do if d.pinned == 1 then down = down + 1 end end
    check(down == 2, "8 seconds later still: " .. down)
    frames(30 * 8)
    down = 0
    for _, d in ipairs(K.americansIn(bunkers[1])) do if d.gsDown then down = down + 1 end end
    check(down == 0, "and after that they may get up")
    act("COVER ME")
    click(3000, 300)
    check(m.used["COVER ME"] == 1, "a click on nothing costs nothing")
    act("STORM THE TENT")
    down = 0
    local round = 0
    for _, d in ipairs(K.foes()) do if math.abs(d.x - 6700) < 600 then round = round + 1 if d.pinned == 1 then down = down + 1 end end end
    check(round > 0 and down == round, "STORM THE TENT: " .. down .. " of " .. round)

    -- the charge: beside the bunker, and the two men in it are dead, yours are not
    check(not act("BUNKER CRACKERS"), "nobody stands beside one")
    local b = bunkers[2]
    for i = #T(), 1, -1 do if T()[i].faction == "axis" and not K.inside(b, T()[i]) then table.remove(T(), i) end end
    t.foes()
    t.place(b.x - 160, b.y - 80)
    T()[1].x, T()[1].y = b.x - 75, b.y
    T()[1].targetx, T()[1].targety = T()[1].x, T()[1].y
    t.blind()
    check(act("BUNKER CRACKERS") and #m.charges == 1, "BUNKER CRACKERS")
    frames(30 * 4)
    local stands = false
    for _, o in ipairs(player.buildings) do if math.abs(o.x - b.x) < 2 and math.abs(o.y - b.y) < 2 then stands = true end end
    check(not stands and #K.foes() == 0, "3 seconds later it is gone, with the men in it: " .. #K.foes() .. ", " .. tostring(stands) .. (K.foes()[1] and (", one at %d, %d"):format(K.foes()[1].x - b.x, K.foes()[1].y - b.y) or ""))
    local hurt = 0
    for i = 1, 6 do if T()[i].health < T()[i].maxHealth then hurt = hurt + 1 end end
    check(hurt == 0 and T()[1].confused <= 0, "and none of yours is hurt or dazed: " .. hurt .. ", " .. T()[1].confused)
    -- the other bunker, taken by walking in: TURNED ROUND, TRENCH FIGHTERS; and the trench: FIRST ONE IN
    m.firstIn = nil
    b = bunkers[1]
    local before = t.friends()
    T()[1].x, T()[1].y, T()[1].skill = b.x, b.y, 50
    second()
    check(t.friends() == before + 2, "TURNED ROUND: " .. t.friends() - before .. " men stay in it")
    local gun, inside = false, 0
    for _, d in ipairs(T()) do if d.faction == "allied" and d.playerControlled ~= 1 and K.inside(b, d) then inside = inside + 1 gun = gun or d.weapon.tag == "mg42" end end
    check(gun and inside == 2, "in the bunker, one with an MG 42: " .. inside)
    second()
    check(t.friends() == before + 2, "once")
    check(bonus(1, "skillBonus") == 30 and bonus(2, "skillBonus") == 0, "TRENCH FIGHTERS, +15 on 50: " .. bonus(1, "skillBonus"))
    check(m.firstIn and bonus(2, "pinResist") == 100 and bonus(2, "bulkBonus") == 50, "FIRST ONE IN: " .. bonus(2, "pinResist"))
    t.wait(S.first + 1)
    check(bonus(2, "pinResist") == 0, "for 30 seconds")

    -- THROUGH THE GAP: over a mine
    only("THROUGH THE GAP")
    start("bunker", 3)
    m = t.m
    t.foes(true)
    t.place(1500)
    player.mineField = {}
    placeMine2(T()[1].x, T()[1].y, "APMine")
    check(act("THROUGH THE GAP"), "THROUGH THE GAP")
    second()
    check(bonus(1, "moveBonus") == 33, "a third faster: " .. bonus(1, "moveBonus"))    mineCheck()
    check(#player.mineField == 1 and T()[1].health == T()[1].maxHealth, "no mine goes off")
    t.wait(S.gap + 1)
    mineCheck()
    check(#player.mineField == 0, "after 20 seconds it does")
    m.gapRun = player.missionTime + 60
    local fast = t.run(2, 5)
    m.gapRun = nil
    local walk = t.run(2, 5)
    check(walk > 50 and math.abs(fast / walk - 1.33) < 0.06, ("they really are faster: %.0f px in 5 seconds, %.0f without"):format(fast, walk))
    only("GOOD BOOTS")
    fast = t.run(2, 5)
    check(math.abs(fast / walk - 1.15) < 0.05, ("GOOD BOOTS: %.0f"):format(fast))

    -- FLAMETHROWER
    only("FLAMETHROWER")
    start("breakout", 2)
    m = t.m
    t.foes(true)
    t.bare()
    t.place(1500)
    T()[5].x = 1700
    check(act("FLAMETHROWER") and hasBuffByTag("flamer", T()[5]), "FLAMETHROWER: the man in front")
    local burnt = yank(1900, T()[5].y)
    burnt.flagged = 900
    T()[5].targetx, T()[5].detectRange = T()[5].x, 900
    local fire = false
    for _ = 1, 40 do burnt.x, burnt.targetx, burnt.flagged = 1900, 1900, 900 frames(10) if burnt.onFire > 0 or burnt.health <= 0 then fire = true break end end
    check(fire, "and he uses it")

    -- ---------------------------------------------------------------- COMMAND POST
    only("MARKED TENT")
    start("command", 3)
    local marked, all = 0, 0
    for _, d in ipairs(K.foes()) do if math.abs(d.x - 6000) < 600 then all = all + 1 if d.flagged > 100 then marked = marked + 1 end end end
    check(all >= 6 and marked == all, "MARKED TENT: " .. marked .. " of " .. all)
    local function hold(quick) -- how long a man sits in the tent until it is won
        only(quick and "QUICK HANDS" or "TOUGH")
        start("command", 3)
        t.foes(true)
        yank(6400, 300)
        t.place(5400)
        T()[1].x, T()[1].y, T()[1].targetx, T()[1].targety = 6000, 360, 6000, 360
        t.blind()
        t.m.later = 0 -- (nobody comes for it afterwards: tests/fields2Game)
        for s = 1, 14 do W.second(t.m) if t.m.done then return s end end
    end
    check(hold(true) == 5, "QUICK HANDS: 5 seconds, with an American 400 px away")
    check(hold(false) == nil, "without it he is in the way")

    only("FULL CRATES", "NEW OWNERS", "WIRE TAP", "NOBODY LEAVES", "THEIR TELEPHONE", "OPEN LINE", "ON OUR HEADS")
    start("breakout", 2)
    m = t.m
    local tent = K.tents()[1]
    if check(tent, "an American HQ stands on the field") then
        t.foes(true)
        for i = #player.placeables, 1, -1 do if player.placeables[i].name == "radarBase2" then table.remove(player.placeables, i) end end
        local far = yank(tent.x + 1500, 300)
        t.place(tent.x - 600)
        t.blind()
        second()
        check(t.loot("side_") == 0 and far.flagged == 0, "nothing before somebody is in it")
        check(not act("ON OUR HEADS"), "ON OUR HEADS needs a man in it")
        local friends = t.friends()
        T()[1].x, T()[1].y, T()[1].targetx, T()[1].targety = tent.x, tent.y, tent.x, tent.y
        second()
        check(t.loot("side_") == 2 and t.loot("loot_medPack") == 2, "FULL CRATES: " .. t.loot("side_") .. " guns, " .. t.loot("loot_medPack") .. " bandages")
        check(t.friends() == friends + 4, "NEW OWNERS: " .. t.friends() - friends)
        second()
        check(t.friends() == friends + 4 and t.loot("side_") == 2, "once")
        check(far.flagged >= 4, "WIRE TAP: you see him, " .. far.flagged)
        check(bonus(1, "damageResist") == 50 and bonus(2, "damageResist") == 0, "NOBODY LEAVES: " .. bonus(1, "damageResist"))
        local HQ = G.hqCalls
        local man, why = HQ.state(tent)
        check(man == T()[1], "he can call: " .. tostring(why))
        mousePrompt = 0
        check(HQ.call(6, tent), "a call")
        local took
        for s = 1, 60 do
            frames(10)
            if os.getenv("SHOW") and s % 6 == 1 then
                t.say(("  %.1f: %s call %s hq %s pinned %s health %s at %d, %d to %d, %d (tent %d, %d) timer %.1f grab %s retreating %s morale %s"):format(s / 3, tostring(man.state), tostring(man.callID), tostring(man.gsHqCall), tostring(man.pinned),
                    tostring(man.health), man.x, man.y, man.targetx, man.targety, tent.x, tent.y, man.actionTimer, tostring(man.grab), tostring(man.retreating), tostring(man.morale)))
            end
            if HQ.wait(6) > 0 then took = s / 3 break end
        end
        check(took and took <= 8, "THEIR TELEPHONE: through after " .. tostring(took) .. " seconds")
        check(HQ.wait(6) > 140 and HQ.wait(6) <= 150, "OPEN LINE: " .. HQ.wait(6) .. " seconds, not 300")
        player.delayedAction = {}
        check(act("ON OUR HEADS") and t.explosions("artyExplosion") == S.shells, "ON OUR HEADS: " .. t.explosions("artyExplosion") .. " shells")
        T()[1].health = T()[1].maxHealth
        frames(30 * 13)
        local still = K.tents()[1]
        check(still and T()[1].health > T()[1].maxHealth - 5, "the tent stands, and he is fine: " .. T()[1].health)
    end

    -- ---------------------------------------------------------------- HARD MEN
    only()
    start("breakout", 2)
    local plain = T()[1].maxHealth
    only("TOUGH", "HARD TO STOP", "LAST MAN", "UP AGAIN", "COUNTERATTACK", "STAY DOWN!", "GRENADES FIRST")
    start("breakout", 2)
    m = t.m
    check(T()[1].maxHealth == plain + 20, "TOUGH: " .. T()[1].maxHealth .. ", " .. plain .. " without")
    t.foes(true)
    t.bare()
    t.place(1500)
    t.blind()
    second()
    check(bonus(1, "damageResist") == 20, "HARD TO STOP: " .. bonus(1, "damageResist"))
    T()[5].health, T()[6].health = 5, 5
    second()
    check(bonus(1, "damageResist") == 60, "LAST MAN, two down: " .. bonus(1, "damageResist"))
    T()[1].pinned, T()[1].state, T()[1].morale, T()[1].actionTimer = 1, "pinned", 0, 999
    second()
    t.wait(2)
    check(T()[1].pinned == 1, "pinned for 2 seconds")
    t.wait(1)
    check(T()[1].pinned == 0 and T()[1].state == "idle", "UP AGAIN after 3")
    T()[2].pinned, T()[2].state = 1, "pinned"
    check(act("COUNTERATTACK") and T()[2].pinned == 0 and bonus(2, "pinResist") == 100 and bonus(2, "damageResist") == 70, "COUNTERATTACK: " .. bonus(2, "damageResist") .. " (70 at most)")
    t.wait(S.counter + 1)
    check(bonus(2, "pinResist") == 0, "for 20 seconds")
    t.place(1500)
    local foe = yank(2000, 300)
    act("STAY DOWN!")
    soldierMissed(T()[1].id, foe.id, 0)
    check(foe.pinned == 1 and foe.gsDown, "STAY DOWN!: one shot past him, and he lies")
    foe.gsDown, foe.pinned, foe.state = nil, 0, "idle"
    t.wait(S.stay + 1)
    foe.morale = 100
    soldierMissed(T()[1].id, foe.id, 0)
    check(foe.pinned == 0, "for 15 seconds")
    -- the grenades, thrown and landed
    t.place(1500)
    T()[6].x, T()[6].targetx = 300, 300
    local crowd = {}
    for k = 1, 6 do crowd[k] = yank(1980 + (k % 3) * 25, 270 + math.floor((k - 1) / 3) * 25) end
    act("GRENADES FIRST")
    click(2000, 280)
    local thrown = 0
    for i = 1, 6 do if tostring(T()[i].state):find("fragThrow") then thrown = thrown + 1 end end
    check(thrown == 5 and m.used["GRENADES FIRST"] == 1, "GRENADES FIRST: " .. thrown .. " throw, the one who is too far away doesn't")
    frames(30 * 7)
    local out = 0
    for k = 1, 6 do if crowd[k].health < 100 then out = out + 1 end end
    check(out >= 4, "they land: " .. out .. " of 6 are hit")
    local left = 0
    for i = 1, 6 do left = left + (tonumber(T()[i].frags) or 0) end
    check(left == 0, "and nobody has grenades to go on with: " .. left)

    -- SIX AGAIN
    only("SIX AGAIN")
    start("breakout", 2)
    for i = 1, 6 do T()[i].xp, T()[i].gsNew = 0, nil end
    T()[3].health, T()[3].dead = -10, 1
    t.over(true)
    check(player.gsWar.veteran, "a mission won with one dead")
    local function next_() -- the next mission, with the dead left dead (start() heals them)
        player.gsWar.mission, player.gameState, player.ui_gameStarted, menuPage = nil, 1, 0, 6
        G.warPages.show("war")
        player.gsWar.offers[1] = W.offer("breakout", player.gsWar)
        player.gsWar.offers[1].map = 60
        t.press("gsWarTake_1")
        for i = 1, 3 do player.bc[i] = { id = 1 } end
        t.press("menu_go")
        frames(3)
        t.m = player.gsWar.mission
    end
    next_()
    check(T()[3].health > 0 and T()[3].xp == S.veteran and T()[3].level == 6 and not player.gsWar.veteran, "SIX AGAIN: the new man has " .. tostring(T()[3].xp) .. " experience, level " .. tostring(T()[3].level))
    T()[3].health, T()[3].dead = -10, 1
    t.over(false)
    next_()
    check(T()[3].xp == 0, "not after a lost one: " .. tostring(T()[3].xp))

    -- ---------------------------------------------------------------- HEAVY WEAPONS
    only("MG 42", "NEW BELT", "NUMBER TWO", "MG NEST", "PANZERSCHRECK")
    start("breakout", 2)
    m = t.m
    check(T()[2].weapon.tag == "mg42" and T()[1].weapon.tag ~= "mg42", "MG 42: the gunner has a " .. T()[2].weapon.tag)
    local tubes = 0
    for i = 1, 6 do if T()[i].shrek == 1 then tubes = tubes + 1 check(T()[i].shrekShot == 1 and T()[i].shrekAmmo == 1, "2 rockets") end end
    check(tubes == 1, "PANZERSCHRECK: " .. tubes)
    t.foes(true)
    t.bare()
    t.place(1500)
    t.blind()
    T()[2].skill = 50
    second()
    check(bonus(2, "skillBonus") == 20 and bonus(2, "burstBonus") == 100, "+10 on 50, and NEW BELT: " .. bonus(2, "skillBonus") .. ", " .. bonus(2, "burstBonus"))
    check(bonus(2, "damageResist") == 33 and bonus(1, "damageResist") == 0, "NUMBER TWO: " .. bonus(2, "damageResist"))
    T()[2].x, T()[2].targetx, T()[2].gsStill, T()[2].gsAtX = 2500, 2500, 0, nil
    second()
    check(bonus(2, "damageResist") == 0, "not alone")
    for _ = 1, 9 do t.wait(1) end
    check(#player.placeables == 0, "9 seconds: no sandbags yet")
    for _ = 1, 3 do t.wait(1) end
    check(#player.placeables == 1 and player.placeables[1].name == "sandBags", "MG NEST: " .. #player.placeables)
    check(underCover(T()[2]), "and he is in their cover")
    for _ = 1, 14 do t.wait(1) end
    check(#player.placeables == 1, "one wall for one place")

    -- HAMMER: how often a miss pins, with and without
    local function pins(who)
        local n, e = 0, yank(2000, 200)
        for _ = 1, 3000 do
            e.pinned, e.state, e.gsDown, e.morale, e.pinResist = 0, "idle", nil, 70, 0
            soldierMissed(T()[who].id, e.id, 0)
            if e.pinned == 1 then n = n + 1 end
        end
        e.dead, e.health = 1, -10
        return n / 30
    end
    only("HAMMER")
    local with, rifle = pins(2), pins(1)
    only()
    local without = pins(2)
    check(with > without * 1.5 and math.abs(rifle - without) < 5, ("HAMMER: %.0f of 100, %.0f without, a rifleman %.0f"):format(with, without, rifle))

    -- STEEL WALL
    only("STEEL WALL")
    spawnStuart()
    local tank = player.deployedVehicles[#player.deployedVehicles]
    tank.x, tank.y, tank.targetx = T()[1].x + 60, T()[1].y, T()[1].x + 60
    second()
    check(bonus(1, "damageResist") == 33 and bonus(2, "damageResist") == 0, "STEEL WALL: " .. bonus(1, "damageResist") .. ", armour " .. tostring(tank.armor))
    player.deployedVehicles = {}

    -- rockets
    only("TANK HUNTERS")
    check(not act("TANK HUNTERS"), "TANK HUNTERS: no vehicle here")
    local v = t.vehicle(spawnPanzer, 2300, 300)
    v.flagged = 0
    check(act("TANK HUNTERS") and v.flagged >= 5, "TANK HUNTERS: everybody sees it")
    for k, zook in ipairs({ zooking2, zooking3 }) do
        zook(T()[1], 2360, 350)
        local shot = player.delayedAction[#player.delayedAction]
        check(shot.arg1 == 2300 and shot.arg2 == 300, "a rocket goes to it: " .. shot.action .. ", " .. shot.arg1)
    end
    player.delayedAction = {}
    local function shots() -- of the Panzerschreck, for a Sherman
        local sum = 0
        for _ = 1, 100 do
            player.deployedVehicles = {}
            local w = t.vehicle(spawnPanzer, 1900, 300)
            for n = 1, 12 do
                shrekHit(1900, 300, 0, T()[1], 0)
                if w.dead == 1 or w.health <= 0 then sum = sum + n break end
                w.x, w.y = 1900, 300
                if n == 12 then sum = sum + 12 end
            end
        end
        player.deployedVehicles = {}
        return sum / 100
    end
    only()
    local many = shots()
    only("TWO ROCKETS MORE")
    local one = shots()
    check(one == 1 and many > 1, ("TWO ROCKETS MORE: %.1f for a Sherman, %.1f without"):format(one, many))
    start("breakout", 2)
    tubes = 0
    for i = 1, 6 do if T()[i].shrek == 1 then tubes = tubes + T()[i].shrekShot + T()[i].shrekAmmo end end
    check(tubes == 4, "4 rockets: " .. tubes)
    only("KNOCK KNOCK")
    start("bunker", 3)
    local target = K.bunkers()[1]
    local men = K.americansIn(target)
    local health = men[1].health
    shrekHit(target.x - 70, target.y, 0, T()[1], 0)
    check(men[1].health < health - 30 and men[2].health < health - 30, "KNOCK KNOCK: " .. health .. " to " .. math.floor(men[1].health))
    only()
    target = K.bunkers()[2] or target
    men = K.americansIn(target)
    health = men[1] and men[1].health
    if check(health, "the other bunker") then
        shrekHit(target.x - 70, target.y, 0, T()[1], 0)
        check(men[1].health > health - 30, "not without it: " .. health .. " to " .. math.floor(men[1].health))
    end

    t.done("ssStepsGame")
end
