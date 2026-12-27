-- germanSide: the Wehrmacht's own 36 steps and its trait (script_doctrineWehr.lua, script_doctrineKit.lua), each in a real mission of the REAL game,
-- headless.          lovec tests/wehrStepsGame          (SEED=n for another run)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))

function love.load()
    local t = assert(loadfile(HERE .. "/../stepsKit.lua"))().open(HERE, "wehr")
    local G, W, Doc, K, B = t.G, t.W, t.Doc, t.K, t.G.WEHR_STEPS
    local check, only, start, act, click, second, T, frames, bonus, yank = t.check, t.only, t.start, t.act, t.click, t.second, t.T, t.frames, t.bonus, t.yank
    t.roles = { "rifle", "gunner", "medic", "officer", "scout", "comms" }
    local function empty(kind, level, x)
        start(kind, level)
        t.foes(true)
        t.alone()
        t.bare()
        t.place(x or 1500)
        t.blind()
        return t.m
    end
    local function tank(x, y)
        spawnStuart()
        local v = player.deployedVehicles[#player.deployedVehicles]
        v.x, v.y, v.targetx, v.targety, v.operationalTimer, v.detectRange = x, y, x, y, 2000, 0
        return v
    end
    local function own() local n = 0 for _, v in ipairs(player.deployedVehicles) do if v.faction == "allied" then n = n + 1 end end return n end

    -- the trait
    only()
    local m = empty("breakout", 2)
    T()[1].spec, T()[2].spec, T()[3].spec, T()[4].spec = "gunner", "gunner", "officer", "officer"
    check(skillCreep() == 0, "TWO OF A KIND: two gunners and two officers, " .. skillCreep())
    player.gsUnit = "vg"
    check(skillCreep() > 0, "anybody else pays for it: " .. skillCreep())
    player.gsUnit = "wehr"

    -- ---------------------------------------------------------------- BLITZ
    local function count(...) -- friends at the start, and after so many seconds of a Blitz
        only(...)
        start("blitz", 2)
        t.foes(true)
        local first = t.friends()
        local at = {}
        for s = 1, 80 do W.second(t.m) if s == 31 or s == 61 or s == 76 then at[#at + 1] = t.friends() - first end end
        return first, at, own()
    end
    local n0, a0, v0 = count()
    local n1, a1 = count("MORE OF US", "SECOND WAVE")
    check(n1 == n0 + 6, "MORE OF US: " .. n1 .. ", " .. n0 .. " without")
    check(a0[1] == 0 and a0[2] == 5 and a1[1] == 5 and a1[3] == 10, ("SECOND WAVE: after 30, 60, 75 seconds %d %d %d, without %d %d %d"):format(a1[1], a1[2], a1[3], a0[1], a0[2], a0[3]))
    check(W.TYPES.blitz.friends == 18 and W.TYPES.blitz.more[60] == 5 and not W.TYPES.blitz.more[30], "and nothing of it stays")
    local n2, _, v2 = count("TWO TANKS", "TANK RIDERS")
    check(v2 == v0 + 1 and n2 == n0 + 4, "TWO TANKS, TANK RIDERS: " .. v2 .. " of yours, " .. v0 .. " without; " .. n2 - n0 .. " men more")
    only()
    start("counter", 2)
    n0 = t.friends()
    only("EVERY ATTACK")
    start("counter", 2)
    check(t.friends() == n0 + 8, "EVERY ATTACK: " .. t.friends() .. ", " .. n0 .. " without")
    only("TANK RIDERS")
    start("breakout", 2)
    only()
    n1 = t.friends()
    start("breakout", 2)
    check(n1 == t.friends(), "no riders without a tank")

    only("KEEP UP")
    start("blitz", 2)
    t.foes(true)
    second()
    frames(35)
    local quick = 0
    for _, d in ipairs(K.others()) do if d.moveBonus == 25 then quick = quick + 1 end end
    check(quick == t.friends() and T()[1].moveBonus == 0, "KEEP UP: " .. quick .. " of " .. t.friends())
    local far = {}
    t.bare()
    for k, step in ipairs({ true, false }) do -- one of them, really running (the game and the company's own orders would send him elsewhere)
        if not step then only() end
        local d = K.others()[1]
        d.x, d.y, d.pinned, d.temporaryStop, d.confused, d.detectRange, d.gsWarMan = 1000, 300, 0, 0, 0, 0, false
        local function go(n) for _ = 1, n do d.targetx, d.targety, d.temporaryStop = 3000, 300, 0 frames(1) end end
        go(100)
        local x = d.x
        go(150)
        far[k] = d.x - x
    end
    check(far[2] > 50 and math.abs(far[1] / far[2] - 1.25) < 0.08, ("he really is faster: %.0f px, %.0f"):format(far[1], far[2]))

    only("FOLLOW ME!", "SMOKE SHELLS", "MOMENTUM", "ALL SIX", "BIG BROTHER")
    m = empty("breakout", 2)
    T()[1].pinned, T()[1].state, T()[1].skill = 1, "pinned", 50
    check(act("FOLLOW ME!") and T()[1].pinned == 0 and bonus(1, "pinResist") == 100 and bonus(1, "moveBonus") == 33, "FOLLOW ME!")
    player.particles = {}
    act("SMOKE SHELLS")
    click(2100, 300)
    local rows = {}
    for _, p in ipairs(player.particles) do if p.typez == "bigSmoke" and math.abs(p.x - 2100) < 40 then rows[math.floor((p.y + 20) / 95)] = true end end
    local high = 0
    for _ in pairs(rows) do high = high + 1 end
    check(high >= 7, "SMOKE SHELLS: from top to bottom, " .. high)
    t.wait(B.follow + 1)
    check(bonus(1, "skillBonus") == 20, "ALL SIX, +10 on 50: " .. bonus(1, "skillBonus"))
    T()[6].health = 5
    second()
    check(bonus(1, "skillBonus") == 0, "not with five")
    for k = 1, 11 do K.kill(yank(3000 + k * 20, 300)) end
    second()
    check(m.killed == 11 and bonus(1, "skillBonus") == 8, "MOMENTUM, 11 down: +4 on 50, " .. bonus(1, "skillBonus"))
    second()
    check(m.killed == 11, "everybody counted once")
    m.killed = 0
    T()[1].xp, T()[2].xp = 5, 50
    second()
    check(bonus(1, "skillBonus") == 20 and T()[2].xp == 50 and bonus(2, "skillBonus") == 0, "BIG BROTHER: " .. bonus(1, "skillBonus") .. ", the veteran himself " .. bonus(2, "skillBonus"))
    T()[1].x, T()[1].targetx = 2500, 2500
    second()
    check(bonus(1, "skillBonus") == 0, "not far from him")

    only("BREAKTHROUGH", "BAPTISM OF FIRE")
    start("blitz", 2)
    local war, front = player.gsWar, player.gsWar.front
    for i = 1, 6 do T()[i].xp, T()[i].level = 0, 1 end
    T()[4].health, T()[4].dead = -5, 1
    t.over(true)
    check(war.front == math.max(5, front + 2 * W.TYPES.blitz.front), "BREAKTHROUGH: " .. front .. " to " .. war.front)
    check(T()[1].xp == 10 and T()[1].level == 2 and T()[4].xp == 0, "BAPTISM OF FIRE: " .. T()[1].xp .. " experience, level " .. T()[1].level)
    start("blitz", 2)
    front = war.front
    t.over(false)
    check(war.front == front + W.LOST, "a lost one is a lost one: " .. war.front)

    -- ---------------------------------------------------------------- THE SQUAD
    only("OLD SOLDIERS")
    empty("breakout", 2)
    T()[1].xp = 1
    giveXp(T()[1], 4)
    check(T()[1].xp == 7, "OLD SOLDIERS: 4 are 6, " .. T()[1].xp - 1)
    only("SECOND TRADE")
    m = empty("breakout", 2)
    weaponCreator(T()[2].weapon, "mg34")
    local gun = T()[1].weapon.tag
    second()
    T()[2].health = 5
    second()
    check(T()[1].spec == "gunner" and T()[1].weapon.tag == "mg34", "SECOND TRADE: the rifleman is the gunner now, with his " .. T()[1].weapon.tag)
    T()[3].health = 5
    second()
    check(T()[1].spec == "gunner", "nobody else is free: the medic isn't replaced by a man who has a job")
    t.over(true)
    check(T()[1].spec == "rifle" and T()[1].weapon.tag == gun, "after the mission he is what he was: " .. T()[1].spec .. ", " .. T()[1].weapon.tag)
    only("MEDIC!", "ALL TWELVE")
    m = empty("breakout", 2)
    W.friend("wehr", 1700, 300)
    local friend = T()[#T()]
    T()[1].health, T()[1].state, friend.health, friend.state = 5, "dead", 4, "dead"
    check(act("MEDIC!") and T()[1].health == 40 and T()[1].state == "idle" and friend.health == 40, "MEDIC!: your man and a friend stand again")
    m.used = {}
    T()[1].health, T()[3].health = 5, 5
    check(not act("MEDIC!") and t.heard("No medic is standing"), "not without a medic")
    t.place(1500)
    local speed, range = T()[5].speed, T()[5].detectRange
    T()[5].promo = 0
    act("ALL TWELVE")
    click(T()[5].x, T()[5].y)
    check(T()[5].spec == "" and T()[5].promo == 1 and T()[5].detectRange == range / 2, "ALL TWELVE: the scout has no role any more, nor his eyes")
    specID = T()[5].id
    specClick("gunner")
    check(T()[5].spec == "gunner" and T()[5].speed == speed - 10, "and learns another one: " .. T()[5].spec)
    only("FIELD HOSPITAL")
    m = empty("breakout", 2)
    T()[1].health, T()[2].health = -30, -30
    death(T()[1])
    death(T()[2])
    check(T()[1].dead == 0 and T()[1].health == 6 and T()[2].dead == 1, "FIELD HOSPITAL: the first is down, the second is dead")
    t.wait(60)
    frames(200)
    check(T()[1].dead == 0 and T()[1].health >= 6, "he lies there and doesn't bleed: " .. T()[1].health) -- (the medic is near)
    only("NOBODY LEFT BEHIND")
    m = empty("breakout", 2)
    for i = 1, 3 do T()[i].health = -30 death(T()[i]) end
    check(T()[1].dead == 0 and T()[2].dead == 0 and T()[3].dead == 0, "NOBODY LEFT BEHIND: three of them")
    T()[1].health = -30
    death(T()[1])
    check(T()[1].dead == 1, "each man once")

    -- ---------------------------------------------------------------- THE RADIO
    local function calls() -- of 100 new signallers' tries, how many get through (the game's roll: ai.lua ~6126)
        T()[6].xp, T()[6].callID = 0, 1
        local n = G.callBonus(T()[6])
        T()[6].callID = 0
        return n
    end
    only()
    m = empty("breakout", 2)
    check(calls() == 0, "a new signaller never gets through: " .. calls())
    only("CLEAR LINE")
    check(calls() == 50, "CLEAR LINE: " .. calls())
    only("TANK RADIO")
    check(calls() == 0, "TANK RADIO: not without a tank")
    local v = tank(T()[6].x + 100, T()[6].y)
    check(calls() > 100, "beside one: " .. calls())
    player.deployedVehicles = {}
    local function barrage(...) -- shells, and how far they stray
        only(...)
        t.m.regiment = nil
        local n, sum = 0, 0
        for _ = 1, 60 do
            player.delayedAction = {}
            alliedArtyPrefire(3000, 360)
            for _, a in ipairs(player.delayedAction) do if a.action == "alliedArtyFire" then n, sum = n + 1, sum + math.abs(a.arg1 - 3000) end end
        end
        player.delayedAction = {}
        return n / 60, sum / n
    end
    local shells, stray = barrage()
    local _, tight = barrage("KNOWN GROUND")
    check(tight < stray * 0.55, ("KNOWN GROUND: %.0f px off, %.0f without"):format(tight, stray))
    local more = barrage("SCOUT AND GUNS")
    check(math.abs(more / shells - 2) < 0.25, ("SCOUT AND GUNS: %.1f shells, %.1f without"):format(more, shells))
    T()[5].spec = "rifle"
    check(math.abs(barrage("SCOUT AND GUNS") / shells - 1) < 0.2, "not without a scout")
    T()[5].spec = "scout"
    only("WHOLE REGIMENT")
    m.regiment = nil
    local one, two = 0, 0
    for _ = 1, 40 do
        m.regiment, player.delayedAction = nil, {}
        alliedArtyPrefire(3000, 360)
        one = one + #player.delayedAction
        player.delayedAction = {}
        alliedArtyPrefire(3000, 360)
        two = two + #player.delayedAction
    end
    player.delayedAction = {}
    check(math.abs(one / two - 2) < 0.3, ("WHOLE REGIMENT: %.1f shells, then %.1f"):format(one / 40, two / 40))
    only("SPARE BATTERY")
    second()
    T()[6].skill1Timer, player.timerCall1 = 180, 180
    second()
    check(T()[6].skill1Timer == 135 and player.timerCall1 == 135, "SPARE BATTERY: " .. T()[6].skill1Timer)
    second()
    check(T()[6].skill1Timer == 135, "once for each call")
    only("TWO AT ONCE")
    m.radio, T()[6].skill1Timer, player.timerCall1 = {}, 0, 0
    second()
    T()[6].skill1Timer, player.timerCall1 = 180, 180
    second()
    check(T()[6].skill1Timer == 0, "TWO AT ONCE: the first makes nobody wait")
    T()[6].skill1Timer = 180
    second()
    check(T()[6].skill1Timer == 180, "the second does")
    only("FLARE", "EVERYBODY CALLS", "WALKING FIRE")
    local foe, other = yank(3000, 300), yank(4000, 300)
    act("FLARE")
    click(2900, 300)
    check(foe.flagged > 0 and other.flagged <= 0, "FLARE: " .. foe.flagged .. ", " .. other.flagged)
    t.wait(B.burns + 1)
    foe.flagged = 0
    second()
    check(foe.flagged <= 0, "for 30 seconds")
    player.delayedAction = {}
    act("EVERYBODY CALLS")
    click(3000, 300)
    local plane = 0
    for _, a in ipairs(player.delayedAction) do if a.action == "alliedStrafe" and a.arg1 == 3000 then plane = plane + 1 end end
    check(plane == 1, "EVERYBODY CALLS: an Fw 190")
    local shots, plainBlast = 0, createExplosion
    createExplosion = function(tag, x, ...) if tag == "flakExplosion" and x > 2900 then shots = shots + 1 end return plainBlast(tag, x, ...) end
    frames(30 * 9)
    createExplosion = plainBlast
    check(shots > 40, "and it fires: " .. shots)
    player.delayedAction = {}
    act("WALKING FIRE")
    local nearest, last = 1e9, 0
    for _, a in ipairs(player.delayedAction) do if a.arg1 == "artyExplosion" then nearest = math.min(nearest, a.arg2) last = math.max(last, a.arg2) end end
    check(t.explosions("artyExplosion") == B.walk and nearest > T()[6].x + 350 and last > nearest + 800, ("WALKING FIRE: %d shells from %d to %d"):format(t.explosions("artyExplosion"), nearest, last))
    player.delayedAction = {}

    -- ---------------------------------------------------------------- WITH THE TANKS
    local function hits(...) -- Panzerfaust hits (350 at most) one Panzer IV takes
        only(...)
        local sum = 0
        for _ = 1, 150 do
            player.deployedVehicles = {}
            local w = tank(2500, 300)
            for n = 1, 30 do
                ATdirectHit({ tag = "faustExplosion", x = 2500, y = 300 }, w, 350)
                if w.dead == 1 or w.health <= 0 then sum = sum + n break end
                w.x, w.y = 2500, 300
            end
        end
        player.deployedVehicles, player.particles, player.topParticles, player.fire = {}, {}, {}, {} -- (thousands of splinters)
        return sum / 150
    end
    m = empty("breakout", 2)
    local plain, tough, fist = hits(), hits("GOOD ENGINES"), hits("IRON FIST")
    check(tough > plain * 1.25, ("GOOD ENGINES: %.1f hits, %.1f without"):format(tough, plain))
    check(math.abs(fist - plain - 1) < 0.35, ("IRON FIST: %.1f"):format(fist))
    v = tank(T()[1].x + 60, T()[1].y)
    only("SIDE BY SIDE", "COMMAND TANK")
    T()[1].skill = 50
    T()[6].x, T()[6].targetx = 2600, 2600
    W.friend("wehr", v.x + 50, v.y)
    friend = T()[#T()]
    second()
    check(bonus(1, "damageResist") == 20 and bonus(1, "skillBonus") == 20 and bonus(6, "damageResist") == 0 and bonus(6, "skillBonus") == 0, "SIDE BY SIDE, COMMAND TANK: " .. bonus(1, "damageResist") .. ", " .. bonus(1, "skillBonus"))
    frames(31)
    check(friend.damageResist == 20, "a friend beside it too: " .. tostring(friend.damageResist))
    only("FIELD WORKSHOP", "GOOD LOADERS")
    v.health, v.moving, v.reloadTimer = 100, 0, 10
    second()
    check(v.health == 103 and v.reloadTimer == 9.5, "FIELD WORKSHOP, GOOD LOADERS: " .. v.health .. ", " .. v.reloadTimer)
    only("TANK, HERE!")
    act("TANK, HERE!")
    click(2700, 500)
    for _ = 1, 40 do frames(30) end
    check(math.abs(v.x - 2700) < 140 and math.abs(v.y - 500) < 140, ("TANK, HERE!: it stands at %d, %d"):format(v.x, v.y))
    -- the game's bug with turrets that point east (script_doctrineKit.lua): your Panzer IV and a Sherman in front of it
    only()
    m = empty("breakout", 2)
    v = tank(1800, 300)
    v.detectRange = 2000
    local sherman, fired = t.vehicle(spawnPanzer, 2600, 300), 0
    for _ = 1, 30 do
        sherman.x, sherman.targetx, sherman.flagged, sherman.health, v.targetx, v.health = 2600, 2600, 900, 300, v.x, v.maxHealth
        local reload = v.reloadTimer
        frames(30)
        if v.reloadTimer > reload then fired = fired + 1 end
    end
    check(fired >= 1, "a Panzer IV fires at a Sherman to the east: " .. fired .. " shots in 30 seconds (0 in the game as it is)")
    player.deployedVehicles = {}
    only("TANK, HERE!")
    check(not act("TANK, HERE!") and t.heard("You have no tank here"), "not without one")

    t.done("wehrStepsGame")
end
