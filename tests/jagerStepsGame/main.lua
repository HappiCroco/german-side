-- germanSide: the Jäger's own 36 steps (script_doctrineJager.lua, script_doctrineKit.lua), each in a real mission of the REAL game, headless.
--   lovec tests/jagerStepsGame          (SEED=n for another run)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))

function love.load()
    local t = assert(loadfile(HERE .. "/../stepsKit.lua"))().open(HERE, "jager")
    local G, W, Doc, K, J = t.G, t.W, t.Doc, t.K, t.G.JAGER_STEPS
    local check, only, start, act, click, second, T, frames, bonus, yank = t.check, t.only, t.start, t.act, t.click, t.second, t.T, t.frames, t.bonus, t.yank
    t.roles = { "rifle", "gunner", "medic", "officer", "sniper", "light" }
    local function empty(kind, level, x)
        start(kind, level)
        t.foes(true)
        t.alone()
        t.bare()
        t.place(x or 1500)
        t.blind()
        return t.m
    end
    local function lorries() local list = {} for _, v in ipairs(player.deployedVehicles) do if v.tag == "opel" then list[#list + 1] = v end end return list end
    local function leaves(d, on) -- (the game's own mark is set by his steps)
        player.forest = on and { { type = 3, x = d.x, y = d.y, size = 4, radius = 40, rotation = 0 } } or {}
        d.inTree = on and 1 or 0
    end
    -- shots a man fires at a target that can't die: how many hit
    local function shoot(d, e, n)
        local before = 0
        for _ = 1, n do
            d.targetPointer, d.weapon.ammo, d.weapon.jam, d.weapon.jammed, e.health, e.dead = e.id, 5, 0, 0, 1e6, 0
            player.delayedAction, d.currentROF = {}, 0 -- (the recoil of a burst counts down in it)
            weaponFiring(convertedId(d.id))
            for _, a in ipairs(player.delayedAction) do if a.action == "soldierHit" then before = before + 1 end end
        end
        player.delayedAction = {}
        return before
    end
    local m, e

    -- ---------------------------------------------------------------- AMBUSH
    only("GOOD SPOT")
    m = empty("breakout", 2)
    second()
    check(bonus(1, "stealth") == 100, "GOOD SPOT: hidden")
    T()[1].shots = (T()[1].shots or 0) + 1
    second() second()
    check(bonus(1, "stealth") == 0 and bonus(2, "stealth") == 0, "until the first shot")

    only("MINED ROAD", "TRAFFIC JAM", "RICH PICKINGS")
    start("ambush", 3)
    m = t.m
    local mines = 0
    for _, x in ipairs(player.mineField) do if x.faction == "allied" then mines = mines + 1 end end
    check(mines == 3, "MINED ROAD, all across it: " .. mines)
    player.forest, player.buildings, player.rocks, player.mineField = {}, {}, {}, {}
    t.place(400)
    t.blind()
    for _ = 1, 62 do frames(30) end
    local all = lorries()
    check(m.sent >= 3 and #all >= 3, "the convoy is on its way: " .. m.sent)
    local first = all[1]
    first.health = 0
    frames(40)
    second()
    check(m.stopped >= 1 and m.jam, "TRAFFIC JAM: " .. m.stopped)
    local still = lorries()[2]
    check(still and still.immobilized > 10, "the others stand: " .. tostring(still and still.immobilized))
    check(t.loot("side_") + t.loot("medPack") + t.loot("panzerFaust") >= 1, "RICH PICKINGS")
    -- (the first lorry burns on it, and only the first)
    local burnt = 0
    for k = 1, 5 do
        start("ambush", 2)
        t.foes(true)
        t.place(400)
        t.blind()
        player.deployedVehicles, player.delayedAction = {}, {}
        local one = t.vehicle(spawnOpel, 3300, 300 + k * 20)
        frames(40)
        second()
        if one.dead == 1 or one.health <= 0 then burnt = burnt + 1 end
        mines = 0
        for _, x in ipairs(player.mineField) do if x.gsRoad then mines = mines + 1 end end
        if mines > 0 then burnt = burnt - 1 end
    end
    check(burnt == 5, "MINED ROAD: the first one burns, the road is free then: " .. burnt .. " of 5")

    only("NOT YET")
    m = empty("breakout", 2)
    e = yank(2100, 300)
    check(act("NOT YET") and m.hush, "NOT YET")
    frames(31)
    check(bonus(1, "stealth") == 100, "nobody sees them")
    check(act("NOT YET") and not m.hush, "and they fire")
    frames(31)
    check(T()[1].skillBonus >= 100, "twice as many hits: " .. T()[1].skillBonus)
    frames(30 * 8)
    check(T()[1].skillBonus < 100, "for 5 seconds: " .. T()[1].skillBonus)

    only("FELLED TREE")
    m = empty("counter", 2)
    check(act("FELLED TREE"), "FELLED TREE")
    click(2600, 360)
    local v = t.vehicle(spawnPanzer, 2700, 300)
    second()
    check(v.immobilized > 13, "it stops there: " .. v.immobilized)
    v.immobilized = 0
    second()
    check(v.immobilized == 0, "once")
    T()[1].x, T()[1].y = 2585, 400
    check(underCover(T()[1]), "and it is cover")

    only("CROSSFIRE")
    m = empty("breakout", 2)
    e = yank(2000, 300)
    e.health, e.maxHealth = 1e6, 1e6
    local a, b = T()[1], T()[2]
    a.x, a.y, b.x, b.y = 1500, 300, 1560, 330
    local most = 0
    local seen = soldierHit
    local realResist = {}
    local plainBonus = a.damageBonus or 0
    -- (the bonus is only there while the game works the hit out: seen from its own savedByCover)
    local cover = savedByCover
    savedByCover = function(d, s, ...) realResist[#realResist + 1] = s.damageBonus or 0 return cover(d, s, ...) end
    soldierHit(a.id, e.id, 0, 0, 0) soldierHit(b.id, e.id, 0, 0, 0)
    local same = realResist[#realResist] or -1
    b.x, b.y = 2000, 640
    soldierHit(a.id, e.id, 0, 0, 0) soldierHit(b.id, e.id, 0, 0, 0)
    local cross = realResist[#realResist] or -1
    savedByCover = cover
    check(same == plainBonus and cross == plainBonus + 25 and (b.damageBonus or 0) == plainBonus, "CROSSFIRE: " .. same .. " from one side, " .. cross .. " from two")

    only("NOT ONE THROUGH")
    start("ambush", 2)
    t.m.through = 0
    local before = player.gsWar.front
    t.over(true)
    check(player.gsWar.front == before - 16, "NOT ONE THROUGH: " .. before .. " to " .. player.gsWar.front)
    start("ambush", 2)
    t.m.through = 1
    before = player.gsWar.front
    t.over(true)
    check(player.gsWar.front == before - 8, "with one through, as ever")

    -- ---------------------------------------------------------------- SHARPSHOOTERS
    only("FIELD GLASSES")
    m = empty("breakout", 2)
    e = yank(3600, 300) -- (nearer than 1280 px a marked man is seen, and so marked again; a sniper sees him from anywhere)
    e.flagged, T()[5].spec = 15, "rifle"
    second()
    for _ = 1, 20 do frames(30) end
    check(e.flagged > 0, "FIELD GLASSES: marked after 20 s, " .. e.flagged)
    for _ = 1, 10 do frames(30) end
    check(e.flagged <= 0, "not after 30: " .. e.flagged)
    only("GOOD NOSE")
    m = empty("breakout", 2)
    placeMine2(1800, 300, "APMine") placeMine2(2600, 300, "APMine")
    e = yank(1800, 400)
    e.stealth = 80
    second()
    check(player.mineField[1].flagged == 1 and player.mineField[2].flagged == 0 and e.flagged > 0, "GOOD NOSE")
    only("FIRST SHOT")
    m = empty("breakout", 2)
    second()
    check(bonus(1, "skillBonus") > 0, "FIRST SHOT: " .. bonus(1, "skillBonus"))
    T()[1].flagged = 15
    second()
    check(bonus(1, "skillBonus") == 0, "not once they have seen him")

    only("THAT ONE")
    m = empty("breakout", 2)
    local near, far = yank(1900, 300), yank(2300, 420)
    near.flagged, far.flagged, near.health, far.health, near.maxHealth, far.maxHealth = 900, 900, 1e6, 1e6, 1e6, 1e6
    near.temporaryStop, far.temporaryStop = 99, 99
    for i = 1, 6 do T()[i].detectRange = 1200 end
    frames(90)
    local function aimAt(o) local n = 0 for i = 1, 6 do if T()[i].spec ~= "gunner" and T()[i].targetPointer == o.id then n = n + 1 end end return n end
    local atNear = aimAt(near)
    check(act("THAT ONE"), "THAT ONE")
    click(2310, 420)
    check(m.thatOne == far.id, "it's him")
    local function watch() -- (they reload and look about in between: all of 6 seconds)
        local atFar, atOther = 0, 0
        for s = 1, 36 do
            frames(5)
            near.x, far.x, near.targetx, far.targetx = 1900, 2300, 1900, 2300
            if s > 6 then atFar, atOther = atFar + aimAt(far), atOther + aimAt(near) end
        end
        return atFar, atOther
    end
    local atFar, atOther = watch()
    check(atNear >= 2 and atFar > 25 and atOther * 5 < atFar, "THAT ONE: " .. atNear .. " aimed at the nearer one, then " .. atFar .. " times at him, " .. atOther .. " at the other")
    only("BADGES FIRST")
    m = empty("breakout", 2)
    near, far = yank(1900, 300), yank(2300, 420)
    near.spec, far.spec = "", "medic" -- (the game gives them a role by dice)
    near.flagged, far.flagged, near.health, far.health, near.maxHealth, far.maxHealth = 900, 900, 1e6, 1e6, 1e6, 1e6
    for i = 1, 6 do T()[i].detectRange = 1200 end
    frames(60)
    atFar, atOther = watch()
    check(atFar > 25 and atOther * 3 < atFar, "BADGES FIRST: " .. atFar .. " times at the medic, " .. atOther .. " at the nearer man")

    only()
    m = empty("breakout", 2)
    local sniper = T()[5]
    sniper.skill, sniper.skillBonus = 40, 0
    e = yank(sniper.x + sniper.weapon.range * 3, sniper.y)
    local plain = shoot(sniper, e, 300)
    only("LONG SHOT")
    local long = shoot(sniper, e, 300)
    check(long > plain * 1.5, "LONG SHOT: " .. plain .. " and " .. long .. " of 300")
    check(sniper.skill == 40, "his skill stays his own")
    only("ONE BULLET")
    m = empty("breakout", 2)
    sniper.skill = 1
    e = yank(3400, 300)
    check(shoot(sniper, e, 3) == 3, "ONE BULLET: 3 of 3")
    check(shoot(sniper, e, 60) < 10, "the others are his own")
    only("HEADLESS")
    m = empty("breakout", 2)
    e = yank(2300, 300)
    near, far = yank(2400, 300), yank(3200, 300)
    e.spec = "gunner"
    second()
    K.kill(e)
    second()
    check(near.pinned == 1 and far.pinned == 0, "HEADLESS")

    -- ---------------------------------------------------------------- ON THE MOVE
    only()
    m = empty("breakout", 2)
    local slow = t.run(1, 3)
    only("LIGHT PACKS")
    m = empty("breakout", 2)
    local quick = t.run(1, 3)
    check(quick > slow * 1.1, "LIGHT PACKS: " .. math.floor(slow) .. " and " .. math.floor(quick))
    only("SPRINT")
    m = empty("breakout", 2)
    check(act("SPRINT"), "SPRINT")
    quick = t.run(1, 3)
    check(quick > slow * 1.8, "SPRINT: " .. math.floor(quick))
    only("PATHFINDERS")
    m = empty("breakout", 2)
    W.friend("wehr", 1450, 300)
    local pal = T()[#T()]
    second()
    frames(31)
    check(pal.moveBonus == 25 and T()[1].moveBonus == 25, "PATHFINDERS: " .. tostring(pal.moveBonus))
    only("SHOOT AND RUN")
    m = empty("breakout", 2)
    e = yank(1900, 300)
    local d, hits = T()[1], 0
    local realMissed = soldierMissed
    soldierMissed = function() hits = hits + 1 end
    for _ = 1, 100 do d.moving, d.health = 1, d.maxHealth soldierHit(e.id, d.id, 0, 0, 0) end
    local run = hits
    for _ = 1, 100 do d.moving, d.health, d.dead = 0, d.maxHealth, 0 soldierHit(e.id, d.id, 0, 0, 0) end
    soldierMissed = realMissed
    check(run > 18 and run < 50 and hits == run, "SHOOT AND RUN: " .. run .. " of 100 miss him")
    only("DISAPPEAR")
    m = empty("breakout", 2)
    check(act("DISAPPEAR") and m.hush, "DISAPPEAR")
    frames(31)
    check(bonus(1, "stealth") == 100, "nobody sees them")

    only("OWN PATHS")
    start("breakout", 2)
    m = t.m
    local from, groupX = T()[1].x, 1e9
    for _, o in ipairs(K.foes()) do groupX = math.min(groupX, o.x) end
    check(act("OWN PATHS"), "OWN PATHS")
    check(T()[1].x > groupX and T()[1].x > from + 1500, "past the first group at " .. math.floor(groupX) .. ": " .. math.floor(T()[1].x))
    check(bonus(1, "stealth") == 100, "nobody sees them for a moment")
    start("breakout", 2)
    t.m.clock = 40
    check(not act("OWN PATHS"), "not later")
    start("rearguard", 2)
    check(not act("OWN PATHS"), "not where you wait for them")

    only()
    start("breakout", 2)
    local n0 = t.friends()
    only("BEHIND THEM")
    start("breakout", 2)
    check(t.friends() == n0 + 3, "BEHIND THEM: " .. t.friends() - n0)
    local hunters, last = {}, 0
    for _, o in ipairs(T()) do if o.gsHunter then hunters[#hunters + 1] = o end end
    for _, o in ipairs(K.foes()) do last = math.max(last, o.x) end
    check(#hunters == 3 and hunters[1].x > last, "behind the last of them: " .. math.floor(hunters[1].x) .. ", " .. math.floor(last))
    m = empty("breakout", 2)
    W.friend("jager", 5000, 300)
    local h = T()[#T()]
    h.gsWarMan, h.gsHunter, h.detectRange = false, true, 0
    e = yank(3000, 300)
    for _ = 1, 25 do frames(30) e.x, e.targetx, e.health = 3000, 3000, 1000 end
    check(h.x < 4100, "he comes for them: " .. math.floor(h.x))

    only("NO HURRY")
    player.gsWar.mission, player.gameState, player.ui_gameStarted = nil, 1, 0
    player.gsWar.offers = W.three(player.gsWar)
    local day, front = player.gsWar.day, player.gsWar.front
    check(W.wait() and player.gsWar.day == day and player.gsWar.front == front, "NO HURRY: " .. player.gsWar.day - day .. " days, " .. player.gsWar.front - front .. " of ground")
    check(W.WAIT == 5, "the others' waits cost as ever")
    check(Doc.giveBack("NO HURRY") and player.gsWar.day == day + 1, "a step given back still takes a day")

    -- ---------------------------------------------------------------- FOREST
    only()
    m = empty("breakout", 2)
    d = T()[1]
    e = yank(1900, 300)
    leaves(d, true)
    local function saved(n) local k = 0 for _ = 1, n do if savedByCover(d, e) then k = k + 1 end end return k end
    local none, grounds = saved(200), #player.groundType
    only("BRANCHES")
    local some = saved(200)
    check(none == 0 and some > 40 and #player.groundType == grounds, "BRANCHES: " .. some .. " of 200 saved")
    only("THROUGH THE LEAVES")
    second()
    frames(31)
    leaves(d, true)
    second()
    frames(31)
    check(d.hawkEye >= 1 and los2(d, e), "THROUGH THE LEAVES: " .. tostring(d.hawkEye))
    d.inTree = 0
    second()
    frames(31)
    check(d.hawkEye == 0, "only from in there")
    only("NOTHING THERE")
    d.inTree = 1
    second()
    check(bonus(1, "stealth") == 100, "NOTHING THERE")
    only("THE WOODS SHOOT")
    d.inTree = 1
    e.health, e.maxHealth, e.pinned = 1e6, 1e6, 0
    soldierHit(d.id, e.id, 0, 0, 0)
    check(e.pinned == 1, "THE WOODS SHOOT")
    d.inTree, e.pinned, e.gsDown, e.state = 0, 0, nil, "idle"
    soldierHit(d.id, e.id, 0, 0, 0)
    check(e.pinned == 0, "not from the open")

    only("HEDGE")
    m = empty("breakout", 2)
    check(act("HEDGE"), "HEDGE")
    click(2000, 300)
    check(#player.forest == 3, "3 bushes: " .. #player.forest)
    only("TRIP WIRE")
    m = empty("breakout", 2)
    check(act("TRIP WIRE"), "TRIP WIRE")
    click(2000, 360)
    check(#m.wires == 3, "3 wires")
    e = yank(2060, 340)
    e.targetx, e.targety = 1700, 340
    for _ = 1, 3 do frames(30) end
    check(#m.wires == 2 and (e.health < 100 or e.dead == 1), "he walks into one: " .. e.health .. ", " .. #m.wires .. " left")
    only("FOXHOLES")
    m = empty("breakout", 2)
    for _ = 1, 8 do t.wait(1) end
    check(m.dug == 0, "FOXHOLES: not yet")
    for _ = 1, 4 do t.wait(1) end
    check(m.dug >= 3 and underCover(T()[1]), "after 10 seconds: " .. m.dug)
    local dug = m.dug
    for _ = 1, 30 do t.wait(1) end
    check(m.dug <= math.max(dug, 6), "one each: " .. m.dug)

    only("TREE POST")
    m = empty("breakout", 2)
    d = T()[3]
    leaves(d, true)
    for _ = 1, 8 do t.wait(1) end
    check(m.post == d.id, "TREE POST")
    frames(31)
    d.inTree = 1
    check(d.detectBonus == 50 and d.hawkEye >= 1, "he sees further: " .. tostring(d.detectBonus))
    d.skill = 40
    e = yank(d.x + d.weapon.range * 3, d.y)
    m.post = d.id
    long = shoot(d, e, 300)
    m.post = nil
    plain = shoot(d, e, 300)
    check(long > plain * 1.4, "and hits: " .. plain .. " and " .. long .. " of 300")
    m.post = d.id
    d.gsStill, d.gsAtX = 0, nil
    second()
    check(m.post ~= d.id, "he climbs down when he goes")

    -- ---------------------------------------------------------------- between the branches
    only("WAITING GAME")
    m = empty("breakout", 2)
    d = T()[1]
    d.skill, d.gsFiredAt = 1, nil
    e = yank(3400, 300)
    check(shoot(d, e, 1) == 1, "WAITING GAME: the first one hits")
    check(shoot(d, e, 60) < 10, "the next ones don't")
    only("NEVER THERE AGAIN")
    m = empty("breakout", 2)
    e = yank(2400, 300)
    shoot(sniper, e, 1)
    second()
    check(bonus(5, "stealth") == 0, "NEVER THERE AGAIN: he has just fired")
    sniper.x = sniper.x + 100
    second()
    check(bonus(5, "stealth") == 100, "and is gone")
    only()
    m = empty("breakout", 2)
    player.groundType = { { name = "water", x = 0, y = 0, width = 9000, length = 800, radius = 0, slowy = "yes", cover = 0, incline = 0, noisy = "no", noiseRange = 0, parts = "no", smoke = "no", water = "no", offSet = 0, midpoint = 0, cheeseID = 1 } }
    slow = t.run(1, 3)
    only("DEER PATHS")
    quick = t.run(1, 3)
    check(quick > slow * 1.6, "DEER PATHS: " .. math.floor(slow) .. " and " .. math.floor(quick))
    only("SNARES")
    m = empty("breakout", 2)
    placeMine(2000, 300, "ATMine")
    e = yank(2090, 300)
    second()
    check(e.pinned == 1 and e.gsSnared, "SNARES")
    e.gsDown, e.pinned, e.state = nil, 0, "idle"
    second()
    check(e.pinned == 0, "once")

    t.done("jagerStepsGame")
end
