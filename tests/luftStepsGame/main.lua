-- germanSide: the Luftwaffe's own 36 steps (script_doctrineLuft.lua, script_doctrineKit.lua), each in a real mission of the REAL game, headless.
--   lovec tests/luftStepsGame          (SEED=n for another run)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))

function love.load()
    local t = assert(loadfile(HERE .. "/../stepsKit.lua"))().open(HERE, "luft")
    local G, W, Doc, K, B = t.G, t.W, t.Doc, t.K, t.G.LUFT_STEPS
    local check, only, start, act, click, second, T, frames, bonus, yank = t.check, t.only, t.start, t.act, t.click, t.second, t.T, t.frames, t.bonus, t.yank
    t.roles = { "rifle", "gunner", "medic", "officer", "rifle", "comms" }
    local function empty(kind, level, x)
        start(kind, level)
        t.foes(true)
        t.alone()
        t.bare()
        t.place(x or 1500)
        t.blind()
        return t.m
    end
    local function guns() return K.guns() end
    local function queued(action) local n, last = 0, nil for _, a in ipairs(player.delayedAction) do if a.action == action then n, last = n + 1, a end end return n, last end
    local function pilot(m) for _, d in ipairs(T()) do if d.id == m.pilot then return d end end end

    -- ---------------------------------------------------------------- DOWNED PILOT
    only()
    start("pilot", 2)
    local n0 = t.friends()
    only("SEARCH PARTY", "HE CAN SHOOT", "RED FLARE", "HE HOLDS OUT", "CARRY HIM", "WAITING FOR HIM")
    start("pilot", 2)
    local m = t.m
    check(t.friends() == n0 + 4, "SEARCH PARTY: " .. t.friends() - n0)
    local p = pilot(m)
    check(p and p.weapon.tag == "fg42" and p.skill >= 60, "HE CAN SHOOT: " .. tostring(p and p.weapon.tag) .. ", " .. tostring(p and p.skill))
    t.foes(true)
    local foe, far = yank(p.x + 500, p.y), yank(p.x + 2500, p.y)
    second()
    check(foe.flagged > 0 and far.flagged <= 0, "RED FLARE: " .. foe.flagged .. ", " .. far.flagged)
    foe.x, foe.targetx = p.x + 60, p.x + 60
    t.place(800)
    t.blind()
    p.detectRange = 0
    local taken
    for s = 1, 40 do
        foe.health = 100
        W.second(m)
        if m.failed then taken = s break end
    end
    check(taken == 30, "HE HOLDS OUT: taken after " .. tostring(taken) .. " seconds, not 15")
    check(not act("CARRY HIM") and t.heard("Get to him first"), "CARRY HIM: not yet")
    m.failed, m.found = nil, true
    foe.dead, foe.health = 1, -10
    check(act("CARRY HIM"), "CARRY HIM")
    frames(31)
    check(p.damageResist == 95 and p.stealth == 100 and p.moveBonus == 60, "nobody sees or hurts him: " .. tostring(p.damageResist) .. ", " .. tostring(p.stealth))
    T()[1].x, T()[1].y, T()[1].targetx, T()[1].targety = p.x + 40, p.y, p.x + 40, p.y
    second()
    check(bonus(1, "damageResist") == 20 and bonus(2, "damageResist") == 0, "WAITING FOR HIM: " .. bonus(1, "damageResist"))
    only()
    start("breakout", 2)
    n0 = t.friends()
    only("SEARCH PARTY")
    start("breakout", 2)
    check(t.friends() == n0 + 1, "SEARCH PARTY elsewhere: " .. t.friends() - n0)
    check(not act("CARRY HIM"), "CARRY HIM only with a pilot")

    only("HE OWES YOU", "OUR PILOT", "FLIGHT SCHOOL")
    start("pilot", 2)
    t.over(true)
    local war = player.gsWar
    check(war.owes == 3 and war.ourPilot and war.flightSchool, "he is home")
    m = empty("breakout", 2)
    check(war.owes == 2 and m.owed, "HE OWES YOU: 2 more")
    foe = yank(2400, 300)
    T()[1].shots = T()[1].shots + 1
    second()
    local n, plane = queued("alliedStrafe")
    check(n == 1 and plane.arg1 > 1700 and plane.arg1 < 2200 and not m.owed, "he strafes the first Americans: " .. tostring(plane and plane.arg1))
    second()
    T()[6].skill1Timer, T()[6].skill2Timer, player.timerCall1, player.timerCall2 = 180, 240, 180, 240
    second()
    check(math.abs(T()[6].skill1Timer - 67) <= 1 and T()[6].skill2Timer == 180, "OUR PILOT, FLIGHT SCHOOL: strafe " .. T()[6].skill1Timer .. ", bomb " .. T()[6].skill2Timer)
    war.ourPilot, war.flightSchool, war.owes = nil, nil, nil

    only("TOP COVER")
    m = empty("breakout", 2)
    check(not act("TOP COVER"), "TOP COVER: nobody there")
    local group = {} -- (one man alone can be lucky: of 8 it wounds 5 or 6)
    for i = 1, 8 do group[i] = yank(2500 + i % 4 * 90, 80 + i * 65) end
    check(act("TOP COVER"), "TOP COVER")
    for _ = 1, 8 do for _, e in ipairs(group) do e.targetx, e.targety = e.x, e.y end frames(30) end
    local safe, hit = true, 0
    for _, e in ipairs(group) do if e.health < 100 then hit = hit + 1 end end
    for i = 1, 6 do if T()[i].health < T()[i].maxHealth then safe = false end end
    check(hit >= 2 and safe, "they are hit, yours are not: " .. hit)
    foe = group[1]

    -- ---------------------------------------------------------------- FRIENDS UP THERE
    only("OLD COMRADES")
    T()[6].xp, T()[6].callID = 0, 2
    local bomb = G.callBonus(T()[6])
    T()[6].callID = 3
    check(bomb > 100 and G.callBonus(T()[6]) == 0, "OLD COMRADES: a bomb " .. bomb .. ", artillery " .. G.callBonus(T()[6]))
    T()[6].callID = 0
    only("SECOND PASS", "SIRENS", "MARKER")
    player.delayedAction = {}
    alliedStrafe(3000)
    n = queued("gsSecondPass")
    check(n == 1, "SECOND PASS: " .. n)
    gsSecondPass(3000)
    check(queued("gsSecondPass") == 1, "two, not for ever")
    foe = yank(3100, 300)
    far = yank(4200, 300)
    player.delayedAction = {}
    alliedBomb(3000)
    check(foe.pinned == 1 and far.pinned == 0, "SIRENS: " .. foe.pinned .. ", " .. far.pinned)
    player.delayedAction = {}
    act("MARKER")
    click(3500, 250)
    check(player.alliedFlarex == 3500 and queued("alliedBomb") == 1, "MARKER: a Stuka comes")
    local at, plainBlast = nil, createExplosion
    createExplosion = function(tag, x, y, ...) if tag == "bombExplosion" then at = { x, y } end return plainBlast(tag, x, y, ...) end
    frames(30 * 11)
    createExplosion = plainBlast
    check(at and at[1] == 3500 and at[2] == 250, "its bomb falls there: " .. tostring(at and at[1]) .. ", " .. tostring(at and at[2]))
    t.wait(B.marker)
    check(player.alliedFlarex == -99, "for 2 minutes")
    only("JET PILOTS", "CLEAR SKY", "ALWAYS ABOVE")
    start("breakout", 2)
    m = t.m
    check(player.bcModAxisNoAir == 100, "CLEAR SKY")
    T()[6].callID, T()[6].callx, T()[6].cally = 1, 3000, 300
    player.delayedAction = {}
    G.radioCall(T()[6])
    G.radioCall(T()[6])
    check(queued("spawnP38Plane") == 0, "JET PILOTS: not the first two")
    G.radioCall(T()[6])
    check(queued("spawnP38Plane") == 1, "the third")
    T()[6].callID = 0
    t.foes(true)
    foe = yank(6000, 300)
    m.clock = 45 + 5
    second()
    check(foe.flagged >= 7, "ALWAYS ABOVE: " .. foe.flagged)

    -- ---------------------------------------------------------------- FLAK
    only("OWN FLAK")
    start("breakout", 2)
    check(#guns() == 1 and guns()[1].tag == "bofor" and guns()[1].faction == "allied" and guns()[1].gunner == 1, "OWN FLAK: " .. #guns())
    local g = guns()[1]
    local function open() local keep = player.deployedVehicles t.bare() player.deployedVehicles = keep end -- (no trees and houses to shoot past)
    open()
    t.foes(true)
    foe = yank(g.x + 500, g.y)
    foe.health, foe.maxHealth, foe.flagged = 1e6, 1e6, 900
    t.alone()
    t.place(500) -- (short of 300 the game takes them for runaways, and the mission is over)
    t.blind()
    for _ = 1, 20 do foe.x, foe.targetx, foe.flagged = g.x + 500, g.x + 500, 900 frames(30) end
    check(foe.health < 1e6, "it shoots at Americans: " .. 1e6 - foe.health)
    only("TWO GUNS", "GUN PIT")
    start("rearguard", 2)
    local bags = 0
    for _, b in ipairs(player.placeables) do if b.name == "sandBags" and math.abs(b.x - guns()[1].x) < 130 then bags = bags + 1 end end
    check(#guns() == 2 and guns()[1].x > 1300 and bags == 4, "TWO GUNS, GUN PIT, by the trench: " .. #guns() .. ", " .. bags)
    only("THE 88")
    start("breakout", 2)
    g = guns()[1]
    check(#guns() == 1 and g.tag == "pak88" and g.faction == "allied", "THE 88")
    open()
    t.foes(true)
    t.alone()
    t.place(500)
    t.blind()
    player.particles = {}
    local tank = t.vehicle(spawnPanzer, g.x + 900, g.y)
    tank.flagged = 900
    local fired
    for s = 1, 40 do
        tank.x, tank.targetx, tank.flagged = g.x + 900, g.x + 900, 900
        local reload = g.reloadTimer
        frames(30)
        if g.reloadTimer > reload then fired = s break end
    end
    check(fired, "it fires at a Sherman after " .. tostring(fired) .. " seconds")
    check(g.faction == "allied" and g.health == g.maxHealth, "and stands")

    only("SPARE BARRELS", "BARRELS DOWN", "GUN CREW", "GROUND CREW")
    m = empty("breakout", 2)
    check(not act("BARRELS DOWN") and t.heard("You have no Flak here"), "BARRELS DOWN: no Flak")
    g = K.gun(nil, 1650, 300)
    g.reloadTimer, g.coaxCoolDown = 10, 10
    second()
    check(g.reloadTimer == 9.5 and g.coaxCoolDown == 9.5, "SPARE BARRELS")
    foe, far = yank(2300, 300), yank(3400, 300)
    foe.health, foe.maxHealth = 1e6, 1e6
    check(act("BARRELS DOWN") and foe.pinned == 1 and far.pinned == 0, "BARRELS DOWN: " .. foe.pinned .. ", " .. far.pinned)
    frames(30 * 12)
    check(foe.pinned == 1 and foe.health < 1e6, "and he is hit: " .. 1e6 - foe.health)
    g.driver, g.gunner, g.health = 0, 0, 40
    second()
    t.wait(B.back + 1)
    check(g.gunner == 1, "GUN CREW: a new one")
    g.driver, g.gunner = 0, 0
    check(act("GROUND CREW") and g.health == g.maxHealth and g.gunner == 1, "GROUND CREW: " .. g.health)
    local function hits(...)
        only(...)
        local sum = 0
        for _ = 1, 200 do
            player.deployedVehicles = {}
            local f = K.gun(nil, 2500, 300)
            for k = 1, 40 do
                ATdirectHit({ tag = "faustExplosion", x = 2500, y = 300 }, f, 100)
                if f.dead == 1 or f.health <= 0 then sum = sum + k break end
            end
        end
        player.deployedVehicles, player.particles, player.topParticles, player.fire = {}, {}, {}, {}
        return sum / 200
    end
    local tough, plain = hits("SANDBAG RING"), hits()
    check(tough > plain * 1.5, ("SANDBAG RING: %.1f hits, %.1f without"):format(tough, plain))

    -- FLAK UMBRELLA: an American strafe, with a Flak in reach
    local function strafes(...) -- of 60 attacks, how many get their shots off
        only(...)
        m = empty("breakout", 2)
        local fired, plainShot = 0, createExplosion
        for _ = 1, 25 do
            K.gun(nil, 1300, 200)
            K.gun(nil, 1300, 500)
            player.delayedAction, player.planes = {}, {}
            local shots = 0
            createExplosion = function(tag, ...) shots = shots + 1 end
            axisStrafe(1700)
            frames(30 * 9)
            createExplosion = plainShot
            if shots > 5 then fired = fired + 1 end
            player.deployedVehicles = {}
            for i = 1, 6 do T()[i].health = T()[i].maxHealth end
        end
        return fired
    end
    local without, with = strafes(), strafes("FLAK UMBRELLA")
    check(without == 25 and with < 15, "FLAK UMBRELLA: " .. with .. " of 25 strafes get through, " .. without .. " without")

    -- ---------------------------------------------------------------- STAND FAST
    only("STEADY MEN", "TRENCH LIFE", "NOT AN INCH", "HELMETS ON")
    m = empty("breakout", 2)
    T()[1].skill = 50
    second()
    check(bonus(1, "skillBonus") == 0 and bonus(1, "damageResist") == 0, "they have just come")
    for _ = 1, 4 do t.wait(1) end
    check(bonus(1, "skillBonus") == 20, "STEADY MEN: " .. bonus(1, "skillBonus"))
    for _ = 1, 18 do t.wait(1) end
    check(bonus(1, "damageResist") == 33, "NOT AN INCH: " .. bonus(1, "damageResist"))
    T()[1].x, T()[1].targetx = 3000, 3000
    second()
    check(bonus(1, "skillBonus") == 0 and bonus(1, "damageResist") == 0, "a man alone who has just moved")
    createShellScrape(3000, T()[1].y)
    second()
    check(bonus(1, "skillBonus") == 20, "TRENCH LIFE in a foxhole: " .. bonus(1, "skillBonus"))
    local function blast() -- of 60 shells near by, how often he is pinned
        player.groundType = {}
        local pinned = 0
        for _ = 1, 60 do
            T()[2].x, T()[2].y, T()[2].health, T()[2].dead, T()[2].pinned, T()[2].state = 2000, 300, 100, 0, 0, "idle"
            exploDamageCheck(T()[2], { x = 2090, y = 300, tag = "artyExplosion", blastRadius = 75, fragRadius = 100, fragDamage = 20 })
            if T()[2].pinned == 1 then pinned = pinned + 1 end
        end
        return pinned
    end
    local calm = blast()
    only()
    local shaken = blast()
    check(calm == 0 and shaken > 40, "HELMETS ON: pinned " .. calm .. " times of 60, " .. shaken .. " without")

    only("LIE LOW", "PATCHED UP")
    m = empty("breakout", 2)
    foe = yank(2000, 300)
    check(act("LIE LOW") and m.hush and bonus(1, "damageResist") == 50 and bonus(1, "stealth") == 100, "LIE LOW: " .. bonus(1, "damageResist"))
    check(act("LIE LOW") and not m.hush and m.used["LIE LOW"] == 1, "pressed again")
    act("LIE LOW")
    t.wait(B.lie + 1)
    check(not m.hush, "for 15 seconds")
    T()[1].health, T()[2].health = -20, -20
    death(T()[1])
    death(T()[2])
    check(T()[1].dead == 0 and T()[2].dead == 1, "PATCHED UP: the first one")
    second()
    t.wait(B.first + 1)
    check(T()[1].health == 40 and T()[1].state == "idle", "he is up again after 10 seconds: " .. T()[1].health)

    only("EARLY WARNING")
    second()
    t.said = {}
    spawnAxisTroops(6000, 600, "frontal")
    foe = T()[#T()]
    second()
    check(foe.flagged == 30 and t.heard("More Americans, at the bottom"), "EARLY WARNING: " .. table.concat(t.said, "|"))
    only("RELIEVED EARLY")
    start("rearguard", 2)
    m = t.m
    check(W.holding(m) == math.ceil(W.count(m) * 3 / 4), "RELIEVED EARLY: " .. W.holding(m) .. " of " .. W.count(m) .. " Americans")
    m.waves = 99
    t.foes(true)
    W.second(m)
    check(m.done, "and they are relieved")
    only("FULL TANKS")
    check(G.DOCTRINE.LOWER["FULL TANKS"].ids[24], "FULL TANKS is a number (tests/doctrineGame)")

    t.done("luftStepsGame")
end
