-- germanSide: the Fallschirmjäger's own 36 steps (script_doctrineFj.lua, script_doctrineKit.lua), each in a real mission of the REAL game, headless.
--   lovec tests/fjStepsGame          (SEED=n for another run)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))

function love.load()
    local t = assert(loadfile(HERE .. "/../stepsKit.lua"))().open(HERE, "fj")
    local G, W, Doc, K, F = t.G, t.W, t.Doc, t.K, t.G.FJ_STEPS
    local check, only, start, act, click, second, T, frames, bonus, yank = t.check, t.only, t.start, t.act, t.click, t.second, t.T, t.frames, t.bonus, t.yank
    local function empty(kind, level, x) -- a mission with nobody in it, yours in a row and blind
        start(kind, level)
        t.foes(true)
        t.bare()
        t.place(x or 1500)
        t.blind()
        return t.m
    end

    -- ---------------------------------------------------------------- BUNKER LINE
    only("AIR PHOTOS", "LIKE EBEN-EMAEL", "JUMP BEHIND IT")
    start("bunker", 3)
    local m = t.m
    local list = K.bunkers()
    check(#list == 1, "LIKE EBEN-EMAEL: " .. #list .. " bunker left")
    local inside = K.americansIn(list[1])
    check(m.tape and #inside == 2 and inside[1].flagged > 100, "AIR PHOTOS: tape, and the men in the bunker are marked")
    local others = 0
    for _, d in ipairs(K.foes()) do if d.flagged > 100 then others = others + 1 end end
    check(others == 2, "only they: " .. others)
    check(act("JUMP BEHIND IT") and m.air and #m.air == 6, "JUMP BEHIND IT: six in the air")
    t.blind()
    t.foes()
    frames(30 * 12)
    local behind = 0
    for i = 1, 6 do if T()[i].x > m.line + 260 and T()[i].y < 720 then behind = behind + 1 end end
    check(not m.air and behind == 6, "and they land behind the bunkers: " .. behind .. ", " .. math.floor(T()[1].x) .. ", " .. math.floor(T()[1].y))
    start("bunker", 3)
    t.m.clock = 31
    check(not act("JUMP BEHIND IT") and t.heard("The plane is gone"), "not after 30 seconds")
    start("breakout", 2)
    check(not act("JUMP BEHIND IT") and t.heard("Only in a Bunker Line"), "not in a Breakout")

    -- OVER THE WIRE: through the middle of an entanglement
    local function through(steps)
        only(unpack(steps))
        empty("breakout", 2, 1500)
        Doc.placed(createEntanglement, 1, 1700, 300)
        local d = T()[1]
        d.x, d.y, d.targetx, d.targety, d.xp = 1560, 300, 1900, 300, 0
        second()
        local caught = false
        for s = 1, 600 do
            frames(1)
            if d.pinned == 1 then caught = true end
            if d.x > 1880 then return s / 30, caught, #player.placeables end
        end
        return 99, caught, #player.placeables
    end
    local over, caught, wire = through({ "OVER THE WIRE" })
    check(not caught and wire == 1, "OVER THE WIRE: nobody is caught, and the wire stays: " .. wire)
    local slow = 0
    for _ = 1, 3 do slow = slow + through({}) / 3 end
    check(over < slow - 0.3, ("%.1f seconds through it, %.1f without"):format(over, slow))
    check(T()[1].wireCutter == 0, "and nothing is left on the man when the step is gone")

    -- CHARGES on a tank
    only("CHARGES", "TWO GROUPS", "GRENADE RAIN", "TRENCH SWEEP")
    m = empty("breakout", 2)
    local v = t.vehicle(spawnPanzer, 1590, 215)
    check(act("CHARGES") and #m.charges == 1, "CHARGES")
    frames(30 * 4)
    check(v.dead == 1 or v.health <= 0, "the tank burns: " .. tostring(v.health))
    local hurt = 0
    for i = 1, 6 do if T()[i].health < T()[i].maxHealth - 25 then hurt = hurt + 1 end end
    check(hurt == 0, "yours stand: " .. hurt)
    player.deployedVehicles = {}
    t.place(1500)
    check(act("TWO GROUPS"), "TWO GROUPS")
    second()
    check(bonus(6, "pinResist") == 100 and bonus(6, "moveBonus") == 33 and bonus(1, "pinResist") == 0 and bonus(1, "bulkBonus") == 50, "the three in front, the three behind: " .. bonus(6, "pinResist") .. ", " .. bonus(1, "bulkBonus"))
    t.wait(F.groups + 1)
    check(bonus(6, "pinResist") == 0 and bonus(1, "bulkBonus") == 0, "for 15 seconds")
    act("GRENADE RAIN")
    click(2050, 280)
    local thrown = 0
    for i = 1, 6 do if tostring(T()[i].state):find("fragThrow") then thrown = thrown + 1 end end
    check(thrown == 6, "GRENADE RAIN: " .. thrown)
    frames(60)
    T()[1].skill = 50
    createShellScrape(T()[1].x, T()[1].y)
    second()
    check(bonus(1, "skillBonus") == 30 and bonus(2, "skillBonus") == 0, "TRENCH SWEEP in a foxhole: " .. bonus(1, "skillBonus"))

    -- ---------------------------------------------------------------- PARADROP
    local function drop(...) -- how many friends, and how far from the zone they land
        only(...)
        start("drop", 2)
        local n, far = 0, 0
        for _, a in ipairs(t.m.air) do
            local d = T()[convertedId(a.id)]
            if d and d.playerControlled ~= 1 then n, far = n + 1, far + math.abs(a.x - t.m.zone) end
        end
        return n, far / n
    end
    local n0, far0 = drop()
    local n1, far1 = drop("CLOSE TOGETHER", "WHOLE BATTALION")
    check(n1 == n0 + 8, "WHOLE BATTALION: " .. n1 .. ", " .. n0 .. " without")
    check(far1 < far0 * 0.7, ("CLOSE TOGETHER: %.0f px away, %.0f without"):format(far1, far0))
    check(W.TYPES.drop.friends == 10 and W.DROP.near == 380, "and nothing of it stays")
    only("WHOLE BATTALION")
    start("breakout", 2)
    local more = t.friends()
    only()
    start("breakout", 2)
    check(more == t.friends() + 2, "2 more in a Breakout: " .. more .. ", " .. t.friends())
    only("HIDDEN ZONE", "NIGHT JUMP")
    player.particles = {}
    start("drop", 2)
    m = t.m
    local smoke = 0
    for _, p in ipairs(player.particles) do if p.typez == "bigSmoke" and math.abs(p.x - m.zone) < 330 then smoke = smoke + 1 end end
    check(smoke == 24, "HIDDEN ZONE, eight clouds of three: " .. smoke)
    local calm = 0
    for _, d in ipairs(K.foes()) do if d.gsCalm then calm = calm + 1 end end
    check(calm == #K.foes() and calm > 5, "NIGHT JUMP: " .. calm .. " of " .. #K.foes() .. " are asleep")
    local function sends(clock) -- how many Americans go for you on such a second
        local at, n, was = {}, 0, m.clock
        for _, d in ipairs(K.foes()) do at[d.id], d.targetx, d.pinned = d.x, d.x, 0 end
        m.clock = clock
        W.closeIn(m)
        m.clock = was
        for _, d in ipairs(K.foes()) do if d.targetx ~= at[d.id] then n = n + 1 end d.targetx = d.x end
        return n
    end
    check(sends(25) == 0 and sends(50) == 0 and sends(75) > 0, "nobody is sent for a minute: " .. sends(25) .. ", " .. sends(50) .. ", then " .. sends(75))
    t.blind()
    for _ = 1, 50 do frames(30) if m.clock >= 55 then break end end
    t.blind()
    for _ = 1, 50 do frames(30) end
    calm = 0
    for _, d in ipairs(K.foes()) do if d.gsCalm then calm = calm + 1 end end
    check(m.clock > 60 and calm == 0, "then they wake up: " .. m.clock .. ", " .. calm)

    only("WEAPONS CRATE", "SECOND PLANE", "WHISTLE", "JUMP ANYWHERE", "GLIDER")
    player.lootables = {}
    m = empty("breakout", 2)
    player.lootables = {}
    frames(30 * 7)
    check(t.loot("side_") == 3, "WEAPONS CRATE: " .. t.loot("side_") .. " guns lie there")
    local friends = t.friends()
    act("SECOND PLANE")
    click(2300, 300)
    check(t.friends() == friends, "SECOND PLANE: they are in the air")
    frames(30 * 7)
    local near = 0
    for _, d in ipairs(T()) do if d.faction == "allied" and d.playerControlled ~= 1 and math.abs(d.x - 2300) < 350 then near = near + 1 check(d.gsGroup == "fj", "a Fallschirmjäger") end end
    check(t.friends() == friends + 3 and near >= 3, "3 more: " .. t.friends() - friends .. ", " .. near)
    t.place(1500)
    check(act("WHISTLE"), "WHISTLE")
    local coming = 0
    for _, d in ipairs(T()) do if d.faction == "allied" and d.playerControlled ~= 1 and d.dead ~= 1 and math.abs(d.targetx - 1540) < 160 then coming = coming + 1 end end
    check(coming == t.friends(), "everybody comes: " .. coming .. " of " .. t.friends())
    check(act("GLIDER"), "GLIDER")
    player.lootables = {}
    frames(30 * 7)
    check(t.loot("loot_medPack") == 2 and t.loot("loot_frag") == 2 and t.loot("loot_medKit") == 1, "GLIDER: " .. #player.lootables)
    m.clock = 20
    t.place(100)
    check(act("JUMP ANYWHERE"), "JUMP ANYWHERE")
    click(4000, 300)
    check(not m.air and t.heard("Too far for the plane") and (m.used["JUMP ANYWHERE"] or 0) == 0, "not across the whole field")
    act("JUMP ANYWHERE")
    click(2400, 300)
    frames(30 * 12)
    local there = 0
    for i = 1, 6 do if math.abs(T()[i].x - 2400) < 200 and T()[i].y < 720 then there = there + 1 end end
    check(there == 6 and m.used["JUMP ANYWHERE"] == 1, "they land where he clicked: " .. there)

    -- ---------------------------------------------------------------- CUT OFF
    only("LUCKY FIND")
    for _, kind in ipairs({ "breakout", "rearguard", "drop", "bunker" }) do
        start(kind, kind == "bunker" and 3 or 2)
        local tent = K.tents()[1]
        check(#K.tents() >= 1, "LUCKY FIND in " .. kind .. ": " .. tostring(tent and math.floor(tent.x)))
        if kind == "bunker" then check(#K.bunkers() == 2, "with both bunkers still there") end
    end
    only("FEW AND ANGRY", "LAST MAGAZINE", "WAY OUT", "PLAY DEAD")
    m = empty("breakout", 2)
    T()[1].skill = 50
    second()
    check(bonus(1, "skillBonus") == 0, "six are standing")
    T()[5].health = 5
    second()
    check(bonus(1, "skillBonus") == 10 and bonus(1, "bulkBonus") == 0, "FEW AND ANGRY, one down, +5 on 50: " .. bonus(1, "skillBonus"))
    T()[6].health = 5
    second()
    check(bonus(1, "skillBonus") == 40, "two down, and LAST MAGAZINE's third: 20 combat skill at most, " .. bonus(1, "skillBonus"))
    check(bonus(1, "bulkBonus") == 50 and bonus(1, "burstBonus") == 50, "LAST MAGAZINE with 4: " .. bonus(1, "bulkBonus"))
    check(bonus(1, "pinResist") == 100 and bonus(1, "damageResist") == 50, "WAY OUT: " .. bonus(1, "damageResist"))
    createExplosion("artyExplosion", T()[5].x + 5, T()[5].y + 5)
    check(T()[5].health == 5 and T()[5].dead ~= 1, "PLAY DEAD: a shell beside a man who is down, " .. T()[5].health)
    local foe = yank(1800, 300)
    soldierHit(foe.id, T()[5].id, 0)
    check(T()[5].health == 5, "and a bullet")
    only()
    T()[5].x, T()[5].y = 2500, 300
    createExplosion("artyExplosion", 2505, 305)
    check(T()[5].health <= 0, "without it he is dead: " .. T()[5].health)

    only("ALL AROUND", "IRON RATIONS", "GREEN DEVILS", "OLD PARACHUTES")
    m = empty("breakout", 2)
    W.friend("fj", 1700, 300)
    local friend = T()[#T()]
    check(act("ALL AROUND"), "ALL AROUND")
    frames(35)
    check(T()[1].damageResist == 33 and friend.damageResist == 33, "everybody near: " .. tostring(T()[1].damageResist) .. ", " .. tostring(friend.damageResist))
    frames(30 * 32)
    check(T()[1].damageResist == 0, "for 30 seconds: " .. tostring(T()[1].damageResist))
    T()[1].health, T()[1].noBleed = T()[1].maxHealth - 30, 1
    m.rationsAt = player.missionTime
    t.wait(29)
    check(T()[1].health == T()[1].maxHealth - 30, "IRON RATIONS: not yet")
    t.wait(2)
    check(T()[1].health == T()[1].maxHealth - 20, "10 back after 30 seconds: " .. T()[1].health)
    T()[1].shotsRecieved = T()[1].shotsRecieved + 1
    t.wait(15)
    t.wait(20)
    check(T()[1].health == T()[1].maxHealth - 20, "a shot at one of them, and the 30 seconds begin again")
    T()[2].health, T()[2].state, m.rationsAt = 6, "dead", 1e6
    second()
    check(T()[2].gsFellAt and T()[2].noBleed == 1, "GREEN DEVILS: he is down")
    t.wait(F.up + 1)
    check(T()[2].health >= F.stands and T()[2].health <= F.stands + 2 and T()[2].state == "idle", "20 seconds later he stands: " .. T()[2].health) -- (OLD PARACHUTES)
    T()[2].health, T()[2].state = 6, "dead"
    second()
    t.wait(F.up + 5)
    check(T()[2].health <= 10, "once: " .. T()[2].health)
    T()[4].health = -20
    death(T()[4])
    check(T()[4].dead == 0 and T()[4].health == 6, "a wound that would kill him puts him down: " .. T()[4].health)
    second()
    t.wait(F.up + 1)
    check(T()[4].health >= F.stands and T()[4].state == "idle", "and he is up again: " .. T()[4].health)
    T()[4].health = -20
    death(T()[4])
    check(T()[4].dead == 1, "the second one kills")
    T()[6].health = -999
    death(T()[6])
    check(T()[6].dead == 1, "a shell right on him too")
    T()[3].health, T()[3].noBleed, m.rationsAt = 20, 1, 1e6
    for _ = 1, 20 do t.wait(1) end
    check(T()[3].health == 30, "OLD PARACHUTES: 20 to " .. T()[3].health .. " in 20 seconds")
    T()[3].health = math.floor(T()[3].maxHealth / 2) + 1
    local half = T()[3].health
    for _ = 1, 10 do t.wait(1) end
    check(T()[3].health == half, "up to half of it")

    -- ---------------------------------------------------------------- MACHINE GUNS
    only("TRIPOD", "BELT CARRIER", "LONG BELTS", "HIGH GROUND", "GUN NEST", "FG 42 FOR ALL", "QUICK SET-UP")
    m = empty("breakout", 2)
    weaponCreator(T()[2].weapon, "mg42")
    T()[2].skill, T()[1].skill = 50, 50
    T()[2].bipod, T()[2].buff = 0, {}
    second()
    check(T()[1].weapon.tag == "fg42" and T()[2].weapon.tag == "mg42", "FG 42 FOR ALL, but not for the gunner: " .. T()[1].weapon.tag)
    second()
    check(bonus(1, "skillBonus") == 20, "+10 on 50 with it: " .. bonus(1, "skillBonus"))
    check(bonus(2, "bulkBonus") == 66 and bonus(2, "burstBonus") == 100, "BELT CARRIER, LONG BELTS: " .. bonus(2, "bulkBonus") .. ", " .. bonus(2, "burstBonus"))
    for _ = 1, 10 do t.wait(1) end
    check(bonus(2, "bulkBonus") == 85, "and with GUN NEST as fast as it gets: " .. bonus(2, "bulkBonus"))
    check(T()[2].bipod == 1 and hasBuffByTag("bipod", T()[2]), "QUICK SET-UP: his bipod is out")
    local set = 0
    for _, b in ipairs(T()[2].buff) do if b.buffType == "bipod" then set = set + 1 end end
    check(set == 1, "once: " .. set)
    check(bonus(2, "skillBonus") >= 10 and bonus(2, "skillBonus") <= 14, "TRIPOD, 11 seconds: " .. bonus(2, "skillBonus"))
    check(bonus(2, "pinResist") == 100 and bonus(2, "damageResist") == 50, "GUN NEST: " .. bonus(2, "damageResist"))
    for _ = 1, 40 do t.wait(1) end
    check(bonus(2, "skillBonus") == 30, "+15 at most: " .. bonus(2, "skillBonus"))
    T()[2].x, T()[2].targetx = 2600, 2600
    second()
    check(bonus(2, "skillBonus") == 0 and bonus(2, "pinResist") == 0 and bonus(2, "bulkBonus") == 0, "all of it is gone when he moves away from them: " .. bonus(2, "skillBonus"))
    Doc.placed(createNewBunker2, 2600, T()[2].y, "a")
    second()
    check(bonus(2, "detectBonus") == 50 and bonus(1, "detectBonus") == 0, "HIGH GROUND: " .. bonus(2, "detectBonus"))
    only("GUN IN THE TRENCH")
    second()
    check(bonus(2, "bulkBonus") == 50 and bonus(2, "pinResist") == 100 and bonus(1, "bulkBonus") == 0, "GUN IN THE TRENCH: " .. bonus(2, "bulkBonus"))

    only("COVERING FIRE", "NOBODY GETS IN")
    m = empty("breakout", 2)
    local front, back, far = yank(2000, 300), yank(1100, 300), yank(2800, 300)
    front.health, front.maxHealth = 1e6, 1e6 -- (they do shoot at him)
    check(act("COVERING FIRE"), "COVERING FIRE")
    check(front.pinned == 1 and back.pinned == 0 and far.pinned == 0, ("the one in front is pinned, not behind him or 1300 px away: %d %d %d"):format(front.pinned, back.pinned, far.pinned))
    frames(30 * 10)
    check(front.pinned == 1, "10 seconds later still")
    frames(30 * 10)
    check(front.gsDown == nil, "for 15")
    T()[2].spec = "rifle"
    check(not act("COVERING FIRE") and t.heard("No gunner is standing"), "without a gunner: nothing")
    T()[2].spec = "gunner"
    W.tent(3000, 330)
    local tent = K.tents()[1]
    T()[2].x, T()[2].y, T()[2].targetx, T()[2].targety = tent.x, tent.y, tent.x, tent.y
    local guest = yank(tent.x + 300, 330)
    far.x, far.targetx = tent.x + 700, tent.x + 700
    second()
    check(guest.pinned == 1 and far.pinned == 0, "NOBODY GETS IN: " .. guest.pinned .. ", " .. far.pinned)
    t.wait(F.tentPin + 1)
    guest.pinned, guest.state = 0, "idle"
    second()
    check(guest.pinned == 0, "once for each")

    t.done("fjStepsGame")
end
