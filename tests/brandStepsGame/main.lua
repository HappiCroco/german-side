-- germanSide: the Brandenburgers' own 36 steps (script_doctrineBrand.lua, script_doctrineKit.lua), each in a real mission of the REAL game, headless.
--   lovec tests/brandStepsGame          (SEED=n for another run)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))

function love.load()
    local t = assert(loadfile(HERE .. "/../stepsKit.lua"))().open(HERE, "brand")
    local G, W, Doc, K, B = t.G, t.W, t.Doc, t.K, t.G.BRAND_STEPS
    local check, only, start, act, click, second, T, frames, bonus, yank = t.check, t.only, t.start, t.act, t.click, t.second, t.T, t.frames, t.bonus, t.yank
    local function empty(kind, level, x) -- a mission with nobody in it, yours in a row and blind
        start(kind, level)
        t.foes(true)
        t.alone()
        t.bare()
        t.place(x or 1500)
        t.blind()
        return t.m
    end
    local function eyes(range) for i = 1, 6 do T()[i].detectRange = range end end
    local function ammo() local n = 0 for i = 1, 6 do n = n + (T()[i].shots or 0) end return n end
    -- how many shots an American fires at yours in so many seconds
    local function under(d, seconds)
        d.shots = 0
        for _ = 1, seconds * 6 do
            d.x, d.targetx, d.health, d.pinned, d.detectRange, d.confused, d.morale = d.gsPost, d.gsPost, 5000, 0, 1200, 0, 1000 -- (they shoot at him too)
            if d.state == "pinned" or d.state == "pinCover" then d.state = "idle" end
            assert(d.dead ~= 1, "he is dead")
            for i = 1, 6 do T()[i].health, T()[i].pinned, T()[i].fragTimer = 1e5, 0, 99 end -- (nobody dies; no grenades: one of those would kill him)
            frames(5)
        end
        return d.shots
    end
    local function post(x, y) local d = yank(x, y) d.gsPost, d.maxHealth, d.health = x, 5000, 5000 return d end

    -- ---------------------------------------------------------------- BUNKER LINE
    only("STOLEN MAP", "NIGHT WORK", "INSIDE JOB")
    start("bunker", 3)
    local m = t.m
    local outpost, mine = 0, 0
    for _, d in ipairs(K.foes()) do if d.x < 3600 then outpost = outpost + 1 end end
    check(m.tape and outpost == 0, "STOLEN MAP, NIGHT WORK: " .. outpost .. " in the outpost")
    for _, b in ipairs(K.bunkers()) do
        local yours = 0
        for _, d in ipairs(T()) do if d.faction == "allied" and K.inside(b, d) then yours = yours + 1 end end
        if yours == 2 and #K.americansIn(b) == 0 then mine = mine + 1 end
    end
    check(#K.bunkers() == 2 and mine == 1, "INSIDE JOB: " .. mine .. " bunker is yours")

    only("WIRE CUTTERS")
    empty("breakout", 2)
    Doc.placed(createEntanglement, 1, 1700, 300)
    local d = T()[1]
    d.x, d.y, d.targetx, d.targety, d.xp = 1560, 300, 1900, 300, 0
    player.masterScreenx, player.screenx = 1100, 1100 -- (the game looks for wire under a man on the screen only)
    second()
    for _ = 1, 400 do frames(1) if d.x > 1880 then break end end
    check(#player.placeables == 0 and d.x > 1800, "WIRE CUTTERS: the wire is cut, " .. #player.placeables)
    only()
    second()
    check(d.wireCutter == 0, "and nothing is left on the man")

    only("ONE GUARD LESS", "THROUGH THE SLIT")
    m = empty("breakout", 2)
    local guard = yank(2400, 300)
    act("ONE GUARD LESS")
    click(2410, 310)
    check(guard.dead ~= 1 and (m.used["ONE GUARD LESS"] or 0) == 0, "ONE GUARD LESS: not one you don't see")
    guard.flagged = 20
    act("ONE GUARD LESS")
    click(2410, 310)
    check(guard.dead == 1 and m.used["ONE GUARD LESS"] == 1 and not m.loud, "he is gone, and nobody heard it")

    -- a grenade at a bunker: into it, or against it
    local function atBunker(...)
        only(...)
        empty("breakout", 2)
        Doc.placed(createNewBunker2, 2000, 300, "a")
        local men = { yank(2000, 270), yank(2010, 340) }
        local hurt = 0
        for _ = 1, 12 do
            for k, e in ipairs(men) do e.dead, e.health, e.x, e.y, e.targetx, e.targety, e.called = 0, 100, 1995 + k * 5, 230 + k * 50, 1995 + k * 5, 230 + k * 50, 0 end
            t.m.opened = {}
            for _, e in ipairs(men) do e.actionTimer, e.state = 99, "idle" end -- (they don't shoot back)
            T()[1].x, T()[1].y, T()[1].targetx, T()[1].targety, T()[1].pinned = 1500, 300, 1500, 300, 0
            K.toss(T()[1], 2000, 290)
            frames(30 * 6)
            for _, e in ipairs(men) do hurt = hurt + (100 - math.max(0, math.min(100, e.health))) end
        end
        if select("#", ...) > 0 then check(K.bunkers()[1] and K.bunkers()[1].name == "bunker2a", "and the bunker stands") end
        return hurt / 24
    end
    local against, into, opened = atBunker(), atBunker("THROUGH THE SLIT"), atBunker("THROUGH THE SLIT", "DOOR OPENER")
    check(into > 30 and into > against * 1.5, ("THROUGH THE SLIT: %.0f damage for each man inside, %.0f without"):format(into, against))
    check(opened > 95, ("DOOR OPENER: %.0f"):format(opened))

    -- ---------------------------------------------------------------- UNSEEN
    only("SOFT BOOTS")
    m = empty("breakout", 2)
    local foe = post(2150, 300)
    foe.flagged = 900
    check(under(foe, 12) > 0, "an American 600 px away shoots at them: " .. foe.shots)
    check(act("SOFT BOOTS") and m.hush, "SOFT BOOTS")
    eyes(1200)
    frames(60)
    local before = ammo()
    check(under(foe, 15) == 0, "now he doesn't see them: " .. foe.shots)
    check(ammo() == before, "and they don't shoot: " .. ammo() - before)
    foe.gsPost = 1500 + 330
    frames(30)
    check(under(foe, 15) > 0, "from 300 px he does: " .. foe.shots)
    check(act("SOFT BOOTS") and not m.hush, "pressed again")
    before = ammo()
    foe.gsPost = 2150
    foe.flagged = 900
    under(foe, 12)
    check(ammo() > before, "they shoot: " .. ammo() - before)
    foe.dead, foe.health = 1, -10
    act("SOFT BOOTS")
    local close = yank(T()[1].x + 60, T()[1].y)
    frames(2)
    check(not m.hush and t.heard("on top of us"), "with one of them beside a man it is over")
    close.dead, close.health = 1, -10

    only("SOFT BOOTS", "KNIVES", "SILENT SHOT")
    m = empty("breakout", 2)
    act("SOFT BOOTS")
    close = yank(T()[1].x + 70, T()[1].y)
    frames(2)
    check(close.dead == 1 and m.hush and not m.loud, "KNIVES: he is dead, and they are still hidden")
    act("SOFT BOOTS")
    second()
    foe = post(1800, 300)
    check(bonus(1, "stealth") == 100, "SILENT SHOT: " .. bonus(1, "stealth"))
    t.wait(6)
    check(bonus(1, "stealth") == 0, "for 5 seconds")
    foe.dead, foe.health = 1, -10
    -- the game's own fight, man to man
    local won, lost = 0, 0
    for _ = 1, 100 do
        local e = yank(1600, 300)
        cqc(T()[1], e)
        if e.dead == 1 or e.health <= 0 then won = won + 1 end
        e.dead, e.health = 0, 100
        T()[2].health = T()[2].maxHealth
        cqc(e, T()[2])
        if T()[2].health < T()[2].maxHealth then lost = lost + 1 end
        table.remove(T())
    end
    check(won == 100 and lost == 0, "KNIVES: " .. won .. " of 100 won, hit back " .. lost)
    check(T()[1].skill < 100 and T()[1].hthDamage < 500, "and his numbers are his own again: " .. T()[1].skill)

    only("DISAPPEAR", "GONE AGAIN", "IN THE BACK", "WHAT WAS THAT?")
    m = empty("breakout", 2)
    foe = post(1700, 300)
    second()
    check(bonus(1, "stealth") == 0, "GONE AGAIN: not with an American 200 px away")
    check(act("DISAPPEAR") and bonus(1, "stealth") == 100, "DISAPPEAR: nobody sees them, not even he")
    frames(30 * 23)
    check(not m.hush, "for 20 seconds")
    foe.x, foe.targetx, foe.gsPost = 2400, 2400, 2400
    second()
    t.wait(B.again + 1)
    check(bonus(1, "stealth") == 100, "GONE AGAIN: 900 px away")
    T()[1].shots = T()[1].shots + 1
    second()
    second()
    check(bonus(1, "stealth") == 0 and bonus(2, "stealth") == 100, "not the one who has just fired")
    t.wait(B.again + 1)
    check(bonus(1, "stealth") == 100, "10 seconds later he is gone again")
    -- in the back
    local function hits(turn)
        local sum = 0
        for _ = 1, 600 do
            foe.health, foe.maxHealth, foe.save, foe.dead, foe.called = 1e6, 1e6, 0, 0, 0
            foe.x, foe.y = 1900, T()[1].y
            foe.rotation = math.atan2(foe.y - T()[1].y, foe.x - T()[1].x) + 1.5 + turn
            soldierHit(T()[1].id, foe.id, 0)
            sum = sum + 1e6 - foe.health
        end
        return sum / 600
    end
    local face, behind = hits(0), hits(math.pi)
    check(behind > face * 1.3 and behind < face * 1.7, ("IN THE BACK: %.0f, %.0f in the face"):format(behind, face))
    foe.x, foe.y = 5000, 300
    local crowd = {}
    for k = 1, 7 do crowd[k] = yank(2500 + k * 20, 300) end
    act("WHAT WAS THAT?")
    click(2300, 500)
    local going = 0
    for k = 1, 7 do if math.abs(crowd[k].targetx - 2300) < 60 and crowd[k].targety > 420 then going = going + 1 end end
    check(going == 5, "WHAT WAS THAT?: " .. going .. " of 7 go and look")
    act("WHAT WAS THAT?")
    click(9000, 300)
    check(m.used["WHAT WAS THAT?"] == 1, "a sound nobody hears costs nothing")

    only("THEIR UNIFORMS")
    empty("breakout", 2)
    check(not act("THEIR UNIFORMS"), "THEIR UNIFORMS: only in a Bunker Line")
    m = empty("bunker", 3)
    foe = post(1500 + 72 + 200, 300)
    check(act("THEIR UNIFORMS") and bonus(1, "stealth") == 100, "200 px away nobody knows them")
    check(act("THEIR UNIFORMS") and not m.hush and m.used["THEIR UNIFORMS"] == 1, "pressed again, and it costs nothing more")

    only("THEIR PASSWORD")
    m = empty("breakout", 2)
    foe = post(1950, 300)
    T()[1].shots = T()[1].shots + 1
    second()
    check(m.loud and foe.gsCalm, "THEIR PASSWORD: after the first shot")
    check(under(foe, 13) == 0, "13 seconds, and he doesn't shoot: " .. foe.shots)
    check(under(foe, 15) > 0, "then he does: " .. foe.shots)

    -- ---------------------------------------------------------------- COMMAND POST
    only()
    start("command", 3)
    local all = #K.foes()
    only("CHANGE OF GUARD")
    start("command", 3)
    check(#K.foes() == all - 3, "CHANGE OF GUARD: " .. #K.foes() .. ", " .. all .. " without")
    only()
    start("breakout", 2)
    local tent = K.tents()[1]
    local function round() local n = 0 for _, e in ipairs(K.foes()) do if math.abs(e.x - tent.x) < 500 then n = n + 1 end end return n end
    local guards = round()
    only("BACK DOOR")
    start("breakout", 2)
    tent = K.tents()[1]
    check(guards >= 4 and round() < guards - 2 and #K.foes() + (t.m.later or 0) == W.count(t.m), "BACK DOOR:" .. round() .. " round the HQ, " .. guards .. " without; " .. #K.foes() .. " in all, " .. W.count(t.m))

    only("CUT CABLE", "THEIR PLANS", "WRONG ROAD", "GOOD ENGLISH", "FALSE ORDERS")
    start("breakout", 2)
    m = t.m
    tent = K.tents()[1]
    t.foes(true)
    t.place(tent.x - 700)
    t.blind()
    spawnAxisTroops(tent.x + 2000, 300, "frontal")
    second()
    check(#K.foes() == 1 and not act("FALSE ORDERS"), "nobody in the HQ yet: an American comes, no B-17 does")
    t.foes(true)
    T()[1].x, T()[1].y, T()[1].targetx, T()[1].targety = tent.x, tent.y, tent.x, tent.y
    second()
    local war = player.gsWar
    check(war.plansFound and war.wrongRoad == 2, "the HQ is taken")
    for _ = 1, 3 do spawnAxisTroops(tent.x + 2000, 300, "frontal") end
    second()
    check(#K.foes() == 0, "CUT CABLE: " .. #K.foes() .. " come")
    T()[1].xp = 0
    check(G.callChance(T()[1]) > 100, "GOOD ENGLISH: " .. tostring(G.callChance(T()[1])))
    player.delayedAction = {}
    act("FALSE ORDERS")
    click(tent.x + 1500, 300)
    check(t.explosions("b17Explosion") == B.bombs, "FALSE ORDERS: " .. t.explosions("b17Explosion") .. " bombs")
    local wide = true
    for _, a in ipairs(player.delayedAction) do if a.arg1 == "b17Explosion" and math.abs(a.arg2 - tent.x - 1500) > 560 then wide = false end end
    check(wide, "round the spot")
    local offer = W.three(war)[1]
    offer.base, offer.forced = nil, {} -- (the plain 29th)
    local us = offer.us + Doc.answer(player)
    local front = war.front
    t.over(false)
    check(war.front == front and war.plans and war.wrongRoad == 1, "WRONG ROAD: lost, and the front stands: " .. war.front)
    check(W.answered(offer).us == us - 3, "THEIR PLANS: " .. W.answered(offer).us .. ", not " .. us)
    t.over(false)
    check(war.front == front and not war.plans and not war.wrongRoad, "the next one too, with the plans used up")
    t.over(false)
    check(war.front > front, "and then no more: " .. war.front)

    only("ALL CLEAR")
    start("breakout", 2)
    m = t.m
    tent = K.tents()[1]
    t.foes(true)
    t.place(tent.x - 700)
    t.blind()
    T()[1].x, T()[1].y, T()[1].targetx, T()[1].targety = tent.x, tent.y, tent.x, tent.y
    second()
    spawnAxisTroops(tent.x + 2000, 300, "frontal")
    foe = T()[#T()]
    second()
    check(foe.gsCalm and foe.gsCalm.near == B.first, "ALL CLEAR: the ones who come now don't shoot first")
    soldierMissed(T()[1].id, foe.id, 0)
    foe.pinned = 1
    frames(1)
    check(not foe.gsCalm, "until somebody shoots at them")

    only("NOBODY SAW US")
    W.PUSH = { 1, 1, 1, 1, 1, 1 } -- (what a harder win pushes them back: tests/warLongGame)
    start("command", 3)
    front = war.front
    t.over(true)
    check(war.front == math.max(5, front + 2 * W.TYPES.command.front), "NOBODY SAW US: " .. front .. " to " .. war.front)
    start("command", 3)
    T()[4].health, T()[4].dead = -5, 1
    front = war.front
    t.over(true)
    check(war.front == math.max(5, front + W.TYPES.command.front), "not with a dead man: " .. front .. " to " .. war.front)

    -- ---------------------------------------------------------------- GRENADES
    only()
    check(K.reach() == 800 and G.grenadeReach(T()[1]) == 800, "800 px")
    only("LONG ARM")
    check(math.abs(K.reach() - 1066) < 2 and math.abs(G.grenadeReach(T()[1]) - 1066) < 2 and G.grenadeReach({ faction = "axis" }) == 800, "LONG ARM: " .. math.floor(K.reach()))
    -- their own throws, in a minute
    local function throws(...)
        only(...)
        empty("breakout", 2)
        local e = post(2000, 300)
        local n, plain = 0, throwFrag
        throwFrag = function(...) n = n + 1 return plain(...) end
        for _ = 1, 90 do
            if e.dead == 1 then e = post(2000, 300) end -- (a grenade right on him kills)
            e.x, e.targetx, e.health, e.flagged, e.pinned = 2000, 2000, 5000, 900, 0
            for i = 1, 6 do T()[i].health, T()[i].pinned, T()[i].detectRange, T()[i].confused = T()[i].maxHealth, 0, 1200, 0 end
            frames(30)
        end
        throwFrag = plain
        return n
    end
    local few, many = throws(), throws("SHORT FUSE")
    check(many > few * 1.4 and few > 0, "SHORT FUSE: " .. many .. " grenades in 90 seconds, " .. few .. " without")
    only("SOFT BOOTS")
    local quiet = 0
    do
        m = empty("breakout", 2)
        local e = post(2000, 300)
        e.flagged = 900
        only("SOFT BOOTS", "QUIET THROW")
        act("SOFT BOOTS")
        local plain = throwFrag
        throwFrag = function(...) quiet = quiet + 1 return plain(...) end
        for _ = 1, 40 do e.x, e.targetx, e.health, e.flagged = 2000, 2000, 5000, 900 frames(30) end
        throwFrag = plain
        check(quiet >= 3 and m.hush and bonus(1, "stealth") == 100, "QUIET THROW: " .. quiet .. " grenades, and nobody has seen them")
    end

    only("ALL AT ONCE", "SMOKE TOO", "THUNDER")
    m = empty("breakout", 2)
    foe = yank(2050, 290)
    act("ALL AT ONCE")
    click(2050, 290)
    frames(30 * 6)
    check(foe.health < 100 and m.used["ALL AT ONCE"] == 1, "ALL AT ONCE: " .. foe.health)
    foe = yank(2600, 290)
    foe.health, foe.maxHealth = 5000, 5000
    fragBlast(2480, 290, nil, { gsBrand = true, x = 1500, y = 290 })
    check(foe.pinned == 1 and foe.gsDown, "THUNDER: 120 px away he lies down")
    frames(30 * 8)
    check(foe.pinned == 1, "8 seconds later still")
    frames(30 * 4)
    check(not foe.gsDown, "for 10")
    act("SMOKE TOO")
    player.particles = {}
    click(1900, 300)
    local smoke = 0
    for _, p in ipairs(player.particles) do if p.typez == "bigSmoke" then smoke = smoke + 1 end end
    check(smoke == 9, "SMOKE TOO: " .. smoke)

    -- BUNDLES and TANK KILLERS
    local function vehicles(name, spawn)
        only(name)
        m = empty("breakout", 2)
        local v = t.vehicle(spawn, 1800, 300)
        for s = 1, 20 do
            v.targetx, v.targety = v.x, v.y
            frames(30)
            if v.dead == 1 or v.health <= 0 then return s, v.armor end
        end
        return nil, v.armor
    end
    local car, armour = vehicles("BUNDLES", spawnKubel)
    check(car and car <= 8, "BUNDLES: a car (armour " .. tostring(armour) .. ") after " .. tostring(car))
    check(not vehicles("BUNDLES", spawnPanzer), "not a tank")
    local tank, thick = vehicles("TANK KILLERS", spawnPanzer)
    check(tank and tank <= 8, "TANK KILLERS: a Sherman (armour " .. tostring(thick) .. ") after " .. tostring(tank))
    check(not vehicles("LONG ARM", spawnPanzer), "without it nothing happens")

    -- ANTI-TANK GRENADE (everybody's): two lie there, a man takes one, and throws it as the right button does (main.lua ~7846)
    only("LONG ARM")
    m = empty("breakout", 2)
    local function lie() local n = 0 for _, l in ipairs(player.lootables) do if l.name == "loot_atGrenade" and l.gsYours then n = n + 1 end end return n end
    check(lie() == 0, "without the step none lie there: " .. lie())
    local function thrown(spawn)
        only("ANTI-TANK GRENADE")
        m = empty("breakout", 2)
        local lay = lie()
        local v = t.vehicle(spawn, 1800, 300)
        local full = v.health
        local man = T()[1]
        for n = 1, 4 do
            applyLoot(man, "atGrenade")
            check(man.atGrenade == 1, "in his hands")
            man.x, man.y, man.targetx, man.targety, man.pinned = 1500, 300, 1500, 300, 0
            man.state, man.fragx, man.fragy, man.grenadeType, man.stateTimer, man.actionTimer, man.targetPointer = "fragThrow1", v.x, v.y, 13, 0.1, 5, 0
            for _ = 1, 150 do v.targetx, v.targety = v.x, v.y frames(1) end
            check(man.atGrenade == 0, "thrown")
            if v.dead == 1 or v.health <= 0 then return n, lay, full end
        end
        return nil, lay, full, v.health
    end
    local n, lay, full, left = thrown(spawnKubel)
    check(lay == 2 and n == 1, ("ANTI-TANK GRENADE: %d lie there, a car is gone after %s"):format(lay, tostring(n)))
    n, lay, full, left = thrown(spawnPanzer)
    check(n and n <= 2, ("a Sherman of %s after %s (%s left)"):format(tostring(full), tostring(n), tostring(left)))
    t.say(("  a Sherman (%s health): %s anti-tank grenades right on it"):format(tostring(full), tostring(n)))

    only("BOOBY TRAPS")
    m = empty("breakout", 2)
    foe = yank(2500, 300)
    K.kill(foe)
    second()
    check(#m.traps == 1, "BOOBY TRAPS: " .. #m.traps)
    local walker = yank(2510, 305)
    second()
    check(walker.health == 100, "it takes a moment")
    t.wait(4)
    check(walker.health < 100 and #m.traps <= 1, "the next one sets it off: " .. walker.health)
    m.traps = { { x = 1500 + 12, y = 225, at = 0 } }
    yank(1512, 235)
    second()
    check(#m.traps >= 1 and T()[1].health == T()[1].maxHealth, "never beside your own")

    t.done("brandStepsGame")
end
