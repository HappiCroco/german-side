-- germanSide: the Feldgendarmerie's own 36 steps (script_doctrineFeld.lua, script_doctrineKit.lua), each in a real mission of the REAL game, headless.
--   lovec tests/feldStepsGame          (SEED=n for another run)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))

function love.load()
    local t = assert(loadfile(HERE .. "/../stepsKit.lua"))().open(HERE, "feld")
    local G, W, Doc, K, F = t.G, t.W, t.Doc, t.K, t.G.FELD_STEPS
    local check, only, start, act, click, second, T, frames, bonus, yank = t.check, t.only, t.start, t.act, t.click, t.second, t.T, t.frames, t.bonus, t.yank
    local function empty(kind, level, x)
        start(kind, level)
        t.foes(true)
        t.alone()
        t.bare()
        t.place(x or 1500)
        t.blind()
        return t.m
    end
    local function walls(x) local n = 0 for _, p in ipairs(player.placeables) do if p.name == "sandBags" and math.abs(p.x - x) < 25 then n = n + 1 end end return n end -- (the map has some of its own)
    local function own(tag) local list = {} for _, v in ipairs(player.deployedVehicles) do if v.faction == "allied" and (not tag or v.tag == tag) then list[#list + 1] = v end end return list end
    local m, e, n0

    -- ---------------------------------------------------------------- ROADBLOCK
    only()
    start("road", 2)
    local bare = walls(2330)
    only("SANDBAGS", "PARKED ACROSS", "WARM COATS", "YOU, STAY HERE")
    start("road", 2)
    m = t.m
    check(walls(2330) >= 4 and walls(2480) == 4 and bare < 4, "SANDBAGS: " .. walls(2480) .. " and " .. walls(2330))
    check(#own("halfTrack") == 1 and own("halfTrack")[1].operationalTimer == 999, "PARKED ACROSS")
    t.foes(true)
    for _ = 1, 4 do W.second(m) end
    local runner = T()[#T()]
    check(#m.runners == 3 and runner.maxHealth == 200 and runner.health >= 90, "WARM COATS: " .. runner.health .. " of " .. runner.maxHealth)
    local car = own("halfTrack")[1]
    for _ = 1, 10 do frames(30) end
    check(math.abs(car.x - 2600) < 60 and math.abs(car.y - 360) < 60, "it stays on the road: " .. math.floor(car.x) .. ", " .. math.floor(car.y))
    -- of 100 men who come through, half stay (a quarter without it)
    local stay = 0
    for _ = 1, 100 do
        W.friend("wehr", 1000, 300)
        local d = T()[#T()]
        d.gsWarMan = false
        m.runners, m.saved, m.clock = { d.id }, 0, 100
        W.OWN.road.second(m)
        if d.gsWarMan then stay = stay + 1 end
        table.remove(T())
    end
    check(stay > 33 and stay < 67, "YOU, STAY HERE: " .. stay .. " of 100")
    only("SANDBAGS")
    start("rearguard", 2)
    check(walls(1670) == 3, "SANDBAGS in front of a trench: " .. walls(1670))

    only("EVERY LAST MAN", "NEW COMPANY")
    start("road", 2)
    m = t.m
    t.foes(true)
    m.saved, m.clock = W.ROAD.need, 200
    W.OWN.road.second(m)
    check(not m.done and m.overtime == 260 and t.heard("One minute more"), "EVERY LAST MAN: it goes on until " .. tostring(m.overtime))
    W.friend("wehr", 1000, 300)
    T()[#T()].gsWarMan = false
    m.runners = { T()[#T()].id }
    W.OWN.road.second(m)
    check(m.extra == 1, "one more is through: " .. tostring(m.extra))
    m.clock = 260
    W.OWN.road.second(m)
    check(m.done, "and then it is won")
    local before = player.gsWar.front
    t.over(true)
    check(player.gsWar.front == before - 5 - 1, "it wins back more ground: " .. before .. " to " .. player.gsWar.front)
    check(player.gsWar.saved, "NEW COMPANY")
    only("NEW COMPANY")
    start("breakout", 2)
    check(t.friends() == 4 + 3 and not player.gsWar.saved, "3 of them are there: " .. t.friends() .. ", once")
    -- with hardly anybody left it doesn't go on
    only("EVERY LAST MAN")
    start("road", 2)
    m = t.m
    for i = 1, 4 do T()[i].health = 0 end
    m.saved, m.clock = W.ROAD.need, 200
    W.OWN.road.second(m)
    check(m.done, "2 men standing: won at once")

    only("THIS WAY!")
    m = empty("breakout", 2)
    W.friend("wehr", 1500, 500)
    local pal = T()[#T()]
    frames(31)
    pal.x, pal.y, pal.targetx, pal.targety, pal.pinned, pal.state = 1500, 500, 4000, 500, 0, "idle"
    local slow = t.run(1, 3)
    local palX = pal.x
    pal.targetx = 6000
    frames(90)
    local palSlow = pal.x - palX
    check(act("THIS WAY!"), "THIS WAY!")
    frames(31)
    local fast = t.run(1, 3)
    pal.x, pal.targetx, pal.pinned, pal.state = 1500, 6000, 0, "idle"
    frames(31)
    palX = pal.x
    frames(90)
    check(fast > slow * 1.25, "he runs a third faster: " .. math.floor(slow) .. " and " .. math.floor(fast))
    check(pal.x - palX > palSlow * 1.2, "so do the others: " .. math.floor(palSlow) .. " and " .. math.floor(pal.x - palX))

    only("CHECKPOINT")
    m = empty("breakout", 2)
    e = yank(3000, 300)
    local function walk() e.x, e.targetx, e.targety, e.pinned, e.state, e.temporaryStop = 3000, 2000, 300, 0, "idle", 0 second() frames(30) return 3000 - e.x end
    local free = walk()
    Doc.placed(createSandBagWall, 2960, 300)
    second()
    local held = walk()
    check(e.gsSlow == F.slow and held < free * 0.8, "CHECKPOINT: " .. math.floor(free) .. " and " .. math.floor(held) .. " px in a second")

    -- ---------------------------------------------------------------- PRISONERS
    only()
    m = empty("breakout", 2)
    e = yank(1600, 300)
    e.health = 40
    T()[1].x, T()[1].y, T()[1].targetx, T()[1].targety = 1550, 300, 1550, 300
    second()
    check(e.dead == 0 and m.prisoners == 0, "without HANDS UP! nobody does")
    only("HANDS UP!")
    local xp = T()[1].xp or 0
    second()
    check(e.gsCaptured and e.dead == 1 and m.prisoners == 1, "HANDS UP!: " .. m.prisoners)
    local got = 0
    for i = 1, 6 do got = got + (T()[i].xp or 0) end
    e = yank(1600, 300)
    second()
    check(not e.gsCaptured, "not a man who is well and on his feet")
    K.pin(e, 5)
    second()
    check(e.gsCaptured and m.prisoners == 2, "a pinned one does")
    e = yank(1900, 300)
    e.health = 40
    second()
    check(not e.gsCaptured, "not from 350 px off")

    only("HANDS UP!", "QUESTIONS", "WHITE FLAG", "GOOD WORK")
    m = empty("breakout", 2)
    e = yank(1560, 230)
    e.health = 40
    local near, far = yank(1700, 230), yank(3500, 300)
    for i = 1, 6 do T()[i].xp, T()[i].level = 0, 1 end
    second()
    got = 0
    for i = 1, 6 do got = got + (T()[i].xp or 0) end
    check(e.gsCaptured and got >= 19 and got <= 21, "GOOD WORK: " .. got .. " experience")
    check(near.pinned == 1 and far.pinned == 0, "WHITE FLAG")
    check(far.flagged > 0, "QUESTIONS")
    t.wait(21)
    far.flagged = 0
    second()
    check(far.flagged == 0, "for 20 seconds")

    only("SURRENDER!")
    m = empty("breakout", 2)
    check(not act("SURRENDER!") and t.heard("wounded or pinned"), "SURRENDER!: nobody there")
    local a, b, c = yank(1850, 300), yank(1850, 400), yank(1850, 500)
    a.health = 45
    K.pin(b, 5)
    check(act("SURRENDER!") and a.gsCaptured and b.gsCaptured and not c.gsCaptured and m.prisoners == 2, "SURRENDER!: " .. m.prisoners)

    only("HE TALKED", "EXCHANGE", "NEW FRIENDS")
    m = empty("breakout", 2)
    m.prisoners = 6
    local lost = T()[2]
    lost.name, lost.xp = "Lost", 44
    lost.health = -20
    death(lost)
    T()[3].health, T()[3].xp = -20, 5
    death(T()[3])
    local graves = #player.cimetery
    t.over(true)
    check(player.gsWar.talked == 3 and player.gsWar.friends, "they talked: " .. tostring(player.gsWar.talked))
    check(lost.dead == 0 and lost.health == lost.maxHealth and lost.xp == 44, "EXCHANGE: the better one is back, " .. tostring(lost.health))
    check(#player.cimetery == graves - 1 and not lost.letterHome, "and his grave is gone: " .. graves .. " to " .. #player.cimetery)
    check(player.gsWar.prisoners == 1, "1 of 6 is left: " .. tostring(player.gsWar.prisoners))
    local offer = { type = "breakout", us = 12, level = 2, map = 60, friend = "wehr", forced = {} }
    check(W.answered(offer).us == 9 + Doc.answer(player), "HE TALKED: 3 fewer, " .. W.answered(offer).us)
    start("breakout", 2)
    check(T()[2].name == "Lost" and T()[2].xp == 44, "he fights again")
    check(t.friends() == 4 + 3 and not player.gsWar.friends, "NEW FRIENDS: " .. t.friends())
    check(player.gsWar.exchanged == nil, "and you hear of it, once")
    t.over(true)
    check(player.gsWar.talked == nil, "no prisoners, no talk")

    -- ---------------------------------------------------------------- THE ROAD
    only("OWN CAR", "STRAGGLERS")
    start("breakout", 2)
    check(#own("jeep") == 1 and t.friends() == 6, "OWN CAR, STRAGGLERS: " .. #own() .. ", " .. t.friends())
    only("OWN CAR", "BIGGER CAR", "THE HALFTRACK")
    start("breakout", 2)
    m = t.m
    check(#own("m20") == 1 and #own("jeep") == 0 and #own("halfTrack") == 1 and t.friends() == 8, "BIGGER CAR, THE HALFTRACK: " .. t.friends())
    t.foes(true)
    t.place(3000)
    for _ = 1, 65 do frames(30) end -- (the halftrack is slower than a man)
    for _, v in ipairs(own()) do check(math.abs(v.x - T()[1].x) < 450, v.tag .. " drives with them: " .. math.floor(v.x) .. " of " .. math.floor(T()[1].x)) end
    only("FULL TANK")
    m = empty("breakout", 2)
    spawnStuart()
    local v = player.deployedVehicles[#player.deployedVehicles]
    local time = v.operationalTimer
    second()
    check(v.operationalTimer >= time + 59, "FULL TANK: " .. time .. " to " .. v.operationalTimer)
    second()
    check(v.operationalTimer <= time + 61, "once")
    only("HALT!")
    m = empty("counter", 2)
    check(not act("HALT!"), "HALT!: no vehicle")
    v = t.vehicle(spawnPanzer, 2600, 300)
    check(act("HALT!"), "HALT!")
    click(2620, 310)
    check(v.immobilized >= 19, "it stands: " .. v.immobilized)
    check(G.DOCTRINE.LOWER["MOTOR POOL"].by == 2, "MOTOR POOL")
    only()
    start("breakout", 2)
    before = player.gsWar.front
    t.over(false)
    local cost = player.gsWar.front - before
    only("HELD")
    start("breakout", 2)
    before = player.gsWar.front
    t.over(false)
    check(player.gsWar.front - before == math.floor(cost / 2), "HELD: " .. cost .. " and " .. player.gsWar.front - before)

    -- ---------------------------------------------------------------- BIG MEN
    only()
    start("breakout", 2)
    frames(31)
    local plain = T()[1].maxHealth
    only("BIGGER MEN")
    frames(31)
    check(T()[1].maxHealth == plain + 20, "BIGGER MEN: " .. plain .. " to " .. T()[1].maxHealth)
    only("ROOM TO ROOM")
    m = empty("breakout", 2)
    second()
    check(bonus(1, "skillBonus") == 0, "ROOM TO ROOM: nobody near")
    e = yank(1700, 300)
    second()
    check(bonus(1, "skillBonus") > 0, "near: " .. bonus(1, "skillBonus"))
    only("BEHIND ME!")
    m = empty("breakout", 2)
    W.friend("wehr", 1400, 300)
    pal = T()[#T()]
    check(act("BEHIND ME!"), "BEHIND ME!")
    frames(31)
    check(T()[1].damageResist == 50 and pal.stealth >= 100, "they see him, not the others: " .. T()[1].damageResist .. ", " .. tostring(pal.stealth))
    frames(30 * 17)
    check(T()[1].damageResist == 0 and pal.stealth < 100, "for 15 seconds")
    only("BREASTPLATE")
    m = empty("breakout", 2)
    e = yank(1700, 300)
    local d = T()[1]
    for k = 1, 3 do soldierHit(e.id, d.id, 0, 0, 0) end
    check(d.health == d.maxHealth, "BREASTPLATE: 3 bullets, " .. d.health)
    d.save, d.maxSave = 0, 0
    for k = 1, 8 do soldierHit(e.id, d.id, 0, 0, 0) end
    check(d.health < d.maxHealth, "the next ones hurt: " .. d.health)
    only("ON YOUR FEET")
    m = empty("breakout", 2)
    d = T()[1]
    d.pinned, d.state, d.morale, d.actionTimer = 1, "pinned", 0, 99
    second()
    check(d.pinned == 1, "ON YOUR FEET: down")
    t.wait(1) t.wait(1)
    check(d.pinned == 0, "up after 2 seconds")
    only("SHOULDER TO SHOULDER")
    m = empty("breakout", 2)
    check(act("SHOULDER TO SHOULDER"), "SHOULDER TO SHOULDER")
    d = T()[1]
    d.targetx = 3000
    local x = d.x
    frames(31)
    check(math.abs(d.x - x) < 12 and d.damageResist == 67, "he stands: " .. math.floor(d.x - x) .. ", " .. d.damageResist)
    only("STILL STANDING")
    m = empty("breakout", 2)
    for i = 1, 4 do T()[i].health = -20 death(T()[i]) end
    check(T()[3].dead == 0 and T()[3].health > 0 and T()[4].dead == 1, "STILL STANDING: 3 of 4")
    for _ = 1, 11 do t.wait(1) end
    check(T()[1].health > 10 and T()[2].health > 10 and T()[3].health > 10, "up again: " .. T()[1].health)
    m = empty("breakout", 2)
    T()[1].health, T()[1].state = 6, "dead"
    for _ = 1, 12 do t.wait(1) end
    check(T()[1].health > 10, "one who is only down, too: " .. T()[1].health)
    only("FROM THE FRONT")
    m = empty("breakout", 2)
    e = yank(1750, 300)
    second()
    check(e.pinned == 0, "FROM THE FRONT: they stand")
    d = T()[1]
    d.targetx, d.targety, d.temporaryStop = 3000, 300, 0
    frames(65)
    check(e.pinned == 1 and d.pinResist == 100, "he runs at him: " .. e.pinned .. ", " .. d.pinResist .. ", at " .. math.floor(d.x) .. ", moving " .. tostring(d.moving) .. ", " .. tostring(d.state))

    -- ---------------------------------------------------------------- between the branches
    only("WARNING SHOT")
    m = empty("breakout", 2)
    check(not act("WARNING SHOT"), "WARNING SHOT: nobody there")
    local list = {}
    for k = 1, 7 do list[k] = yank(2000 + k * 40, 300) end
    check(act("WARNING SHOT"), "WARNING SHOT")
    local down = 0
    for _, o in ipairs(list) do down = down + o.pinned end
    check(down == 5 and list[1].pinned == 1 and list[7].pinned == 0, "5 lie down: " .. down)
    only("HANDS UP!", "PRISONER TRUCK", "RUNNING BOARDS")
    m = empty("breakout", 2)
    v = t.vehicle(spawnJeep, 1500, 420)
    v.gsCar = true
    second()
    check(bonus(1, "moveBonus") == 50, "RUNNING BOARDS: " .. bonus(1, "moveBonus"))
    e = yank(1560, 230)
    e.health = 40
    second()
    check(m.prisoners == 2, "PRISONER TRUCK: " .. m.prisoners)
    only("WALL OF COATS")
    m = empty("breakout", 2)
    T()[1].x, T()[1].y, T()[2].x, T()[2].y = 1500, 300, 1600, 310
    T()[1].targetx, T()[2].targetx, T()[1].targety, T()[2].targety = 1500, 1600, 300, 310
    for i = 3, 6 do T()[i].x, T()[i].y, T()[i].targetx, T()[i].targety = 1200, 600, 1200, 600 end
    W.friend("wehr", 1500, 330)
    pal = T()[#T()]
    second()
    frames(1)
    check(bonus(1, "damageResist") == 25 and bonus(2, "damageResist") == 0, "WALL OF COATS: " .. bonus(1, "damageResist") .. ", " .. bonus(2, "damageResist"))
    frames(31)
    check(pal.damageResist == 25, "the others behind him too: " .. tostring(pal.damageResist))

    t.done("feldStepsGame")
end
