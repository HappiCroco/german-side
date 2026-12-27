-- germanSide: the Volksgrenadiers' own 36 steps (script_doctrineVg.lua, script_doctrineKit.lua), each in a real mission of the REAL game, headless.
--   lovec tests/vgStepsGame          (SEED=n for another run)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))

function love.load()
    local t = assert(loadfile(HERE .. "/../stepsKit.lua"))().open(HERE, "vg")
    local G, W, Doc, K, B = t.G, t.W, t.Doc, t.K, t.G.VG_STEPS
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
    local function own(tag) local n, last = 0, nil for _, v in ipairs(player.deployedVehicles) do if v.faction == "allied" and (not tag or v.tag == tag) then n, last = n + 1, v end end return n, last end

    -- ---------------------------------------------------------------- BLITZ
    only()
    start("blitz", 2)
    local n0, v0, tag = t.friends(), own(), nil
    only("ANOTHER STUG", "FIRE AND MOVE", "SECOND COMPANY", "RIFLES FOR ALL")
    start("blitz", 2)
    local m = t.m
    check(own() == v0 + 1 and t.friends() == n0 + 4, "ANOTHER STUG, FIRE AND MOVE: " .. own() .. ", " .. v0 .. " without; " .. t.friends() - n0 .. " men more")
    t.foes(true)
    second()
    local rifles, first = 0, t.friends()
    for _, d in ipairs(K.others()) do if d.weapon.tag == "stg44" and d.skill == 30 then rifles = rifles + 1 end end
    check(rifles == first, "RIFLES FOR ALL: " .. rifles .. " of " .. first)
    m.clock = 59
    W.second(m)
    check(t.friends() == first + 10, "SECOND COMPANY: " .. t.friends() - first)
    check(W.TYPES.blitz.more[60] == 5, "and nothing of it stays")

    only("MORE ARE COMING", "SMOKE LINE", "STAY TOGETHER")
    start("blitz", 2)
    m = t.m
    t.foes(true)
    first = t.friends()
    for k = 1, 9 do K.kill(yank(4000 + k * 20, 300)) end
    second()
    check(t.friends() == first, "MORE ARE COMING: not after 9")
    K.kill(yank(4300, 300))
    second()
    second()
    check(t.friends() == first + 2, "2 men after 10: " .. t.friends() - first)
    player.particles = {}
    m.clock = 60
    second()
    local smoke = 0
    for _, p in ipairs(player.particles) do if p.typez == "bigSmoke" then smoke = smoke + 1 end end
    check(smoke == 18, "SMOKE LINE: " .. smoke)
    t.over(true)
    check(player.gsWar.company, "STAY TOGETHER: a Blitz won")
    start("breakout", 2)
    first = t.friends()
    check(not player.gsWar.company, "they are with you")
    start("breakout", 2)
    check(first == t.friends() + 6, "6 men, for one mission: " .. first .. ", " .. t.friends())

    only("RUN AND FIRE", "HURRAH!", "TOO MANY OF THEM")
    m = empty("breakout", 2)
    T()[1].pinned, T()[1].state = 1, "pinned"
    check(act("RUN AND FIRE") and T()[1].pinned == 0 and bonus(1, "pinResist") == 100 and bonus(1, "bulkBonus") == 75, "RUN AND FIRE")
    m.run = player.missionTime + 60
    local fast = t.run(1, 5)
    m.run = nil
    local walk = t.run(1, 5)
    check(math.abs(fast / walk - 1.5) < 0.07, ("they run: %.0f px in 5 seconds, %.0f without"):format(fast, walk))
    t.place(1500)
    second()
    check(bonus(1, "damageResist") == 0, "TOO MANY OF THEM: not six")
    for k = 1, 4 do W.friend("vg", 1520 + k * 20, 300) end
    second()
    check(bonus(1, "damageResist") == 25, "ten: " .. bonus(1, "damageResist"))
    local friend = T()[#T()]
    friend.pinned, friend.state = 1, "pinned"
    local x = friend.x
    check(act("HURRAH!") and friend.pinned == 0 and friend.targetx > x + 400 and T()[1].targetx > 1900, "HURRAH!: everybody goes")
    frames(60)
    check(friend.x > x + 40 and friend.pinResist == 100, "and runs: " .. math.floor(friend.x - x))

    -- ---------------------------------------------------------------- NEW GUNS
    local function better(...) -- of 100 new men, how many bring another gun than the recruit's
        only(...)
        local n = 0
        for _ = 1, 500 do
            local d = {}
            createAlliedSoldier(d)
            local before = d.weapon.tag
            G.applyGroup(d, W.UNIT.vg.change)
            if d.weapon.tag ~= before then n = n + 1 end
        end
        return n / 5
    end
    local many, few = better("FRESH CRATES"), better()
    check(many > 60 and many < 80 and few > 30 and few < 50, ("FRESH CRATES: %.0f of 100, %.0f without"):format(many, few))
    only("LONG BURSTS", "UP CLOSE", "HEADS DOWN!", "STORM GROUP")
    m = empty("breakout", 2)
    T()[1].skill = 50
    weaponCreator(T()[1].weapon, "stg44")
    weaponCreator(T()[3].weapon, "k98")
    second()
    check(bonus(1, "burstBonus") == 50 and bonus(1, "skillBonus") == 0, "LONG BURSTS")
    check(not act("HEADS DOWN!") and t.heard("Nobody is in front"), "HEADS DOWN!: nobody there")
    local foe, behind = yank(1700, 300), yank(1200, 300)
    second()
    check(bonus(1, "skillBonus") == 20, "UP CLOSE, +10 on 50: " .. bonus(1, "skillBonus"))
    check(act("HEADS DOWN!") and foe.pinned == 1 and behind.pinned == 0, "HEADS DOWN!: the one in front")
    foe.health, foe.maxHealth = 1e6, 1e6
    frames(30 * 8)
    check(foe.pinned == 1, "8 seconds later still")
    T()[1].moving, T()[3].moving = 1, 1
    second()
    check(bonus(1, "damageResist") == 33 and bonus(3, "damageResist") == 0, "STORM GROUP: " .. bonus(1, "damageResist") .. ", with a rifle " .. bonus(3, "damageResist"))
    only("GUNS FOR EVERYONE")
    player.lootables = {}
    start("breakout", 2)
    check(t.loot("side_") == 3, "GUNS FOR EVERYONE: " .. t.loot("side_"))
    only("ONE FOR EACH")
    m = empty("breakout", 2)
    weaponCreator(T()[2].weapon, "mg42")
    T()[1].skill = 50
    second()
    second()
    local stg = 0
    for i = 1, 6 do if T()[i].weapon.tag == "stg44" then stg = stg + 1 end end
    check(stg == 5 and T()[2].weapon.tag == "mg42" and bonus(1, "skillBonus") == 20, "ONE FOR EACH: " .. stg .. ", the gunner keeps his " .. T()[2].weapon.tag)
    only("NIGHT SIGHTS")
    second()
    second()
    local sights, seer = 0, nil
    for i = 1, 6 do if T()[i].weapon.tag == "irstg44" then sights, seer = sights + 1, i end end
    check(sights == 2 and bonus(seer, "detectBonus") == 50, "NIGHT SIGHTS: " .. sights)

    -- ---------------------------------------------------------------- NEW MEN
    only("OLD HANDS", "PICK ONE", "HAND ME THAT")
    m = empty("breakout", 2)
    for i = 1, 6 do T()[i].xp, T()[i].gsNew = 40, nil end
    weaponCreator(T()[4].weapon, "fg42")
    second()
    T()[4].health, T()[4].dead = -10, 1
    second()
    player.bcModReplacement = 1
    bcReplacement()
    W.enlistSquad()
    local skill = T()[4].skill
    second()
    check(T()[4].xp == 10 and T()[4].level == 2, "OLD HANDS: a quarter of 40, " .. T()[4].xp)
    check(T()[4].skill == skill + 10, "PICK ONE: " .. T()[4].skill .. ", not " .. skill)
    check(T()[4].weapon.tag == "fg42", "HAND ME THAT: " .. T()[4].weapon.tag)
    second()
    check(T()[4].skill == skill + 10, "once")
    only("FRONT SCHOOL", "QUICK LEARNERS")
    T()[4].health, T()[4].dead = -10, 1
    player.bcModReplacement = 1
    bcReplacement()
    W.enlistSquad()
    second()
    check(T()[4].xp == 20, "FRONT SCHOOL: half of 40, " .. T()[4].xp)
    giveXp(T()[4], 3)
    check(T()[4].xp == 26, "QUICK LEARNERS: 3 are 6, " .. T()[4].xp - 20)
    T()[4].xp = 31
    giveXp(T()[4], 3)
    check(T()[4].xp == 34, "up to 30")
    only("FILL THE GAP", "NOT ALONE")
    m = empty("breakout", 2)
    check(not act("FILL THE GAP") and t.heard("Nobody is dead"), "FILL THE GAP: nobody is dead")
    T()[3].health = -10
    death(T()[3])
    check(T()[3].dead == 1, "one dies")
    check(act("FILL THE GAP") and T()[3].dead == 0 and T()[3].health > 10 and math.abs(T()[3].x - 1500) < 250, "a new man stands beside them: " .. math.floor(T()[3].x))
    check(player.bcModReplacement == 0, "and that was the only one: " .. player.bcModReplacement)
    T()[1].skill = 50
    second()
    check(bonus(1, "skillBonus") == 20, "NOT ALONE: " .. bonus(1, "skillBonus"))
    T()[1].x = 3000
    second()
    check(bonus(1, "skillBonus") == 0, "alone")
    only("THE NEXT ONE", "NUMBERS")
    start("breakout", 2)
    first = t.friends()
    check(player.bcModReplacement == 2, "THE NEXT ONE: " .. player.bcModReplacement)
    t.place(1500)
    T()[3].health = -10
    death(T()[3])
    check(T()[3].dead == 0 and math.abs(T()[3].x - 1500) < 250, "he is there at once: " .. math.floor(T()[3].x))
    only()
    start("breakout", 2)
    check(first == t.friends() + 3, "NUMBERS: " .. first .. ", " .. t.friends())
    only("NUMBERS")
    start("blitz", 2)
    check(t.friends() == n0, "not in a Blitz: " .. t.friends() .. ", " .. n0)

    -- ---------------------------------------------------------------- DIVISION GUNS
    only("PAK FRONT")
    start("breakout", 2)
    local n, pak = own("m5")
    check(n == 1 and pak.gunner == 1 and pak.operationalTimer == 999, "PAK FRONT: " .. n)
    frames(60)
    check(own("m5") == 1 and pak.x < 1200, "it stays at the start: " .. math.floor(pak.x))
    only("GUN CREWS", "GUN CLASS", "GUN, THERE!", "SANDBAGS")
    m = empty("breakout", 2)
    local function hits()
        local sum = 0
        for _ = 1, 200 do
            player.deployedVehicles = {}
            local g = K.gun(spawnM5, 2500, 300)
            for k = 1, 30 do
                ATdirectHit({ tag = "faustExplosion", x = 2500, y = 300 }, g, 100)
                if g.dead == 1 or g.health <= 0 then sum = sum + k break end
            end
        end
        player.deployedVehicles, player.particles, player.topParticles, player.fire = {}, {}, {}, {} -- (thousands of splinters)
        return sum / 200
    end
    local tough = hits()
    only("GUN CLASS", "GUN, THERE!", "SANDBAGS")
    local plain = hits()
    check(tough > plain * 1.5, ("GUN CREWS: %.1f hits, %.1f without"):format(tough, plain))
    check(not act("GUN, THERE!") and t.heard("You have no gun here"), "GUN, THERE!: no gun")
    pak = K.gun(spawnM5, 1600, 500)
    act("GUN, THERE!")
    click(2600, 300)
    check(t.explosions("pakExplosion") == 3, "3 shells: " .. t.explosions("pakExplosion"))
    foe = yank(2600, 300)
    foe.health, foe.maxHealth = 1e6, 1e6
    frames(30 * 6)
    check(foe.health < 1e6, "and they land there")
    pak.driver, pak.gunner = 0, 0
    second()
    t.wait(B.back - 2)
    check(pak.gunner == 0, "GUN CLASS: not yet")
    t.wait(3)
    check(pak.driver == 1 and pak.gunner == 1, "a new crew after 30 seconds")
    act("SANDBAGS")
    click(1900, 300)
    check(#player.placeables == 1 and player.placeables[1].x == 1900, "SANDBAGS")
    only("LONG WAR", "UP FRONT", "MORE ROCKETS")
    player.deployedVehicles = {}
    m.clock = 20
    second()
    spawnM5()
    local timer
    n, pak = own("m5")
    timer = pak.operationalTimer
    second()
    check(pak.operationalTimer == timer + 60, "LONG WAR: " .. pak.operationalTimer .. ", " .. timer)
    check(math.abs(pak.x - 1370) < 40, "UP FRONT: it comes to the squad, " .. math.floor(pak.x))
    second()
    check(pak.operationalTimer == timer + 60, "once")
    player.delayedAction = {}
    G.nebelSalvo(3000, 300, 0, 12)
    local with = t.explosions("rocketExplosion")
    check(with == 18, "MORE ROCKETS: " .. with .. ", not 12")
    spawnLandMattress()
    local _, nebel = own("landMattress")
    local had = nebel.maxRockets
    second()
    check(nebel.maxRockets == math.floor(had * 1.5), "and the launcher: " .. nebel.maxRockets .. ", not " .. had)
    only("OWN PAK")
    check(W.knows("OWN PAK") and G.DOCTRINE.LOWER["OWN PAK"].ids[17], "OWN PAK is a number (tests/doctrineGame)")

    t.done("vgStepsGame")
end
