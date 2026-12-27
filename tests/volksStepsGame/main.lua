-- germanSide: the Volkssturm's own 36 steps (script_doctrineVolks.lua), each in a real mission of the REAL game, headless. See tests/warGame for
-- how the game is started.
--   lovec tests/volksStepsGame          (SEED=n for another run)
-- A step is switched on by itself in the war's book, so that nothing else can be what is measured.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/volksStepsGame$", "")

function love.load()
    local fails, passes = 0, 0
    local H = assert(loadfile(WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua"))()
    local say = H.print
    local function check(c, m) if c then passes = passes + 1 else fails = fails + 1; say("FAIL " .. m) end return c end
    H.VANILLA = WORKSPACE .. "/game-versions/current"
    local seed = tonumber(os.getenv("SEED")) or 5
    love.math.setRandomSeed(seed)
    math.randomseed(seed)
    H.install()
    -- the two lines of qm.toml a call from the tent goes through (the headless game runs no patches): as tests/hqCallsGame
    local toml, ai = H.readFile(BASE .. "qm.toml"), H.readFile(H.VANILLA .. "/includes/ai.lua")
    for _, id in ipairs({ "germanSide-callChance", "germanSide-radioCalls" }) do
        local from = assert(toml:find('id = "' .. id .. '"', 1, true), id)
        local pattern, payload = toml:match('pattern = "([^\n]*)"\r?\n', from), toml:match('payload = "([^\n]*)"\r?\n', from)
        if toml:match('position = "(%w+)"', from) == "after" then payload = pattern .. "\n" .. payload end
        local a, b = ai:find(pattern, 1, true)
        check(a, id .. " fits the game")
        ai = ai:sub(1, a - 1) .. payload .. ai:sub(b + 1)
    end
    package.preload["includes/ai"] = function() return assert(loadstring(ai, "@includes/ai.lua"))() end
    assert(loadstring(H.readFile(H.VANILLA .. "/main.lua"), "@main.lua"))()
    for k, v in pairs(_G) do
        if type(k) == "string" and k:match("^steam") and type(v) == "function" then _G[k] = function() end end
    end
    for name in H.readFile(BASE .. "qm.toml"):gmatch('require%("includes/mods/germanSide/(%w+)"%)') do
        assert(loadfile(BASE .. "script_" .. name .. ".lua"), "script_" .. name)()
    end
    love.load()
    local G = germanSide
    local W, P, Doc, V, M = G.war, G.warPages, G.doctrine, G.VOLKS_STEPS, G.DOCTRINE
    local C = require("includes/campaignBriefing")
    G.makeGunPictures = function() return true end
    local mx, my = 300, 300
    love.mouse.getPosition = function() return mx, my end
    love.mouse.getX = function() return mx end
    love.mouse.getY = function() return my end
    love.mouse.isDown = function() return false end
    local function frames(n) for _ = 1, n do love.update(1 / 30) end end
    local function press(id) P.since = -10 return C.activate(id) end
    local function T() return player.deployedTroops end
    local function book() return player.gsWar.doctrine end
    menuPage, player.gameState = 1, 1
    frames(2)
    MainMenu.activate("gsWarSide_german")
    menu_campaignButton()
    press("gsWarUnit_volks")
    press("gsWarStart")
    frames(20)
    check(W.on() and W.unitOf().id == "volks" and M.BUILT.volks, "a war of the Volkssturm")
    local map, own = Doc.mapOf(player), 0
    for _, n in ipairs(map.nodes) do if n.own and n.kind ~= "trait" then own = own + 1 check(n.built, n.name .. " is built") end end
    check(own == 36, "36 of their own: " .. own)

    local function only(...) -- these steps and no others
        book().has = {}
        for _, name in ipairs({ ... }) do
            assert(map.byName[name], name)
            book().has[name] = true
        end
    end
    local m
    local function start(kind, level)
        if player.gameState == 0 then player.gsWar.mission, player.gameState, player.ui_gameStarted = nil, 1, 0 end
        menuPage = 6
        for i = 1, 6 do local d = T()[i] if d.dead ~= 0 or d.health <= 10 then d.dead, d.health = 0, d.maxHealth end d.molotov, d.lootFrag, d.medicBag, d.gsGrief, d.gsFell = 0, 0, 0, nil, nil end
        P.show("war")
        local war = player.gsWar
        war.front = 60
        war.offers = war.offers or {}
        war.offers[1] = W.offer(kind, war)
        war.offers[1].level, war.offers[1].map = level or 2, 60
        press("gsWarTake_1")
        for i = 1, 3 do player.bc[i] = { id = 1 } end
        press("menu_go")
        frames(3)
        m = war.mission
        mousePrompt = 0
        return check(player.gameState == 0 and m, kind .. " starts")
    end
    local function foes(gone) for i = #T(), 1, -1 do if T()[i].faction == "axis" then if gone then table.remove(T(), i) else T()[i].detectRange = 0 end end end end
    local function place(x, y) for i = 1, 6 do local s = T()[i] s.dead, s.health, s.state, s.pinned, s.x, s.y = 0, s.maxHealth, "idle", 0, x + i * 12, (y or 200) + i * 25 s.targetx, s.targety = s.x, s.y end end
    local function friendsHere() local n = 0 for _, d in ipairs(T()) do if d.faction == "allied" and d.playerControlled ~= 1 and d.dead ~= 1 then n = n + 1 end end return n end
    local function bonus(i, k) for _, b in ipairs(T()[i].buff) do if b.buffType == "gsDoctrine" then return b[k] or 0 end end return 0 end
    local function sherman(x, y)
        spawnPanzer()
        local v = player.deployedVehicles[#player.deployedVehicles]
        v.x, v.y, v.targetx, v.targety, v.operationalTimer = x, y, x - 3000, y, 2000
        return v
    end
    local function act(name) return Doc.act(name) end
    local function click(x, y) -- as the game's click on the artillery prompt does (main.lua ~4678)
        if not check(mousePrompt == 9 and Doc.aiming(), "it asks for a spot") then return end
        local man = T()[convertedId(mousePrompter)]
        man.callID, man.callx, man.cally, mousePrompt = 3, x, y, 0
        frames(1)
    end
    local function second() Doc.second(m) end
    local function bare() -- an empty field: nothing to drive round
        player.forest, player.rocks, player.placeables, player.buildings, player.groundType, player.deployedVehicles, m.seen = {}, {}, {}, {}, {}, {}, {}
    end

    -- ---------------------------------------------------------------- TANK HUNT
    only()
    start("hunt", 2)
    check(T()[1].lootFaust == 2 and player.bcModReplacement == 4, "as it is without a step: " .. T()[1].lootFaust .. ", " .. player.bcModReplacement)
    only("FULL CELLARS", "TWO EACH")
    start("hunt", 2)
    check(T()[1].lootFaust == 3, "TWO EACH: 3 for a Tank Hunt, " .. T()[1].lootFaust)
    T()[1].lootFaust, m.clock = 0, W.HUNT.cellar - 1
    place(2400)
    W.OWN.hunt.second(m)
    m.clock = W.HUNT.cellar
    W.OWN.hunt.second(m)
    check(T()[1].lootFaust == 2, "FULL CELLARS: 2 out of the cellar, " .. T()[1].lootFaust)
    start("breakout", 2)
    check(T()[1].lootFaust == 2, "TWO EACH: 2 in another mission, " .. T()[1].lootFaust)

    only("SOMEBODY SAW THEM")
    start("hunt", 2)
    local said, plainSay = {}, anounceStuff
    anounceStuff = function(s, ...) said[#said + 1] = tostring(s) return plainSay(s, ...) end
    foes(true)
    m.clock, m.sent = W.HUNT.first - V.warn, 0
    W.OWN.hunt.second(m)
    check(m.nextY and table.concat(said, "|"):find("in 15 seconds, " .. V.where(m.nextY or 0), 1, true), "SOMEBODY SAW THEM: " .. table.concat(said, "|"))
    local y0 = m.nextY
    m.clock = W.HUNT.first
    W.OWN.hunt.second(m)
    local v = player.deployedVehicles[#player.deployedVehicles]
    check(v and v.y == y0, "and there it comes: " .. tostring(v and v.y) .. ", " .. tostring(y0))
    v.flagged = 0
    second()
    check(v.flagged >= 5, "you see it from far away")

    -- a house: BACK DOOR, HOME GROUND, EVERY WINDOW, THICK WALLS, CELLARS
    only("BACK DOOR", "HOME GROUND", "EVERY WINDOW")
    local hx, hy
    for _, b in ipairs(player.buildings) do
        if b.x > 2200 and b.x < 3100 then
            hx, hy = hx or b.x, hy or b.y
            T()[1].x, T()[1].y = b.x - 40, b.y -- (the big house has a wall down its middle)
            check(V.insideHouse(T()[1]), "one is inside the " .. b.name)
        end
    end
    if check(hx, "a house in the village") then
        place(1500)
        T()[1].x, T()[1].y = hx, hy
        T()[1].skill = 20
        second()
        check(bonus(1, "stealth") == 50 and bonus(2, "stealth") == 0, "BACK DOOR: " .. bonus(1, "stealth") .. ", outside " .. bonus(2, "stealth"))
        check(bonus(1, "skillBonus") == 50 and bonus(2, "skillBonus") == 0, "HOME GROUND, +10 on 20: " .. bonus(1, "skillBonus"))
        check(bonus(1, "bulkBonus") == 50 and bonus(2, "bulkBonus") == 0, "EVERY WINDOW: " .. bonus(1, "bulkBonus"))
        buffUpdate()
        check(T()[1].stealth == 50, "the game counts it: " .. tostring(T()[1].stealth))
        local yank = { faction = "axis", playerControlled = 0, penetration = 0, spec = "", x = hx + 600, y = hy }
        local function saved() local n = 0 for _ = 1, 4000 do if savedByCover(T()[1], yank) then n = n + 1 end end return n / 40 end
        local function blasts() local n = 0 for _ = 1, 400 do if blastSave(T()[1], { x = hx + 90, y = hy, fragRadius = 100, tag = "artyExplosion" }) then n = n + 1 end end return n / 4 end
        only()
        local plain, blast = saved(), blasts()
        only("THICK WALLS", "CELLARS")
        local thick, cellar = saved(), blasts()
        check(math.abs(thick - plain - 20) < 4, ("THICK WALLS: %.0f of 100 bullets, %.0f without"):format(thick, plain))
        check(cellar == 100 and blast < 80, ("CELLARS: %.0f of 100 blasts, %.0f without"):format(cellar, blast))
        say(("  a house takes %.0f of 100 bullets (%.0f) and %.0f of 100 blasts (%.0f)"):format(thick, plain, cellar, blast))
    end

    -- WAIT FOR IT
    only("WAIT FOR IT")
    start("breakout", 2)
    foes(true)
    bare()
    place(1500)
    check(act("WAIT FOR IT") and m.wait and m.used["WAIT FOR IT"] == 1, "WAIT FOR IT")
    spawnAxisTroops(1900, 300, "")
    local yank = T()[#T()]
    yank.health, yank.maxHealth, yank.x, yank.targetx, yank.targety, yank.detectRange = 5000, 5000, 1900, 1900, 300, 0
    local ammo = 0
    for i = 1, 6 do T()[i].detectRange, ammo = 1200, ammo + T()[i].weapon.ammo end
    for _ = 1, 20 do yank.x, yank.targetx, yank.health = 1900, 1900, 5000 frames(15) end
    local still = 0
    for i = 1, 6 do still = still + T()[i].weapon.ammo end
    check(still == ammo, "10 seconds with an American in front of them, and nobody fired: " .. ammo - still)
    check(bonus(1, "stealth") == 50 and Doc.hooks.tip["WAIT FOR IT"](m), "and they are hard to see")
    check(act("WAIT FOR IT") and not m.wait and m.used["WAIT FOR IT"] == 1, "pressed again: free to fire, and it costs nothing more")
    for _ = 1, 40 do yank.x, yank.targetx, yank.health = 1900, 1900, 5000 frames(15) end
    local later = 0
    for i = 1, 6 do later = later + T()[i].weapon.ammo end
    check(later ~= ammo, "now they do: " .. ammo .. ", " .. later)
    yank.dead, yank.health = 1, -50
    check(act("WAIT FOR IT") and m.wait, "a second time")
    v = sherman(1900, 300)
    zooking2(T()[2], 1960, 360)
    local shot = player.delayedAction[#player.delayedAction]
    check(not m.wait and shot.action == "bazookaHit" and math.abs(shot.arg1 - 1900) < 3 and math.abs(shot.arg2 - 300) < 3, "a Panzerfaust ends it and goes where the tank is: " .. shot.arg1 .. ", " .. shot.arg2)
    zooking2(T()[3], 1960, 360)
    shot = player.delayedAction[#player.delayedAction]
    check(not (math.abs(shot.arg1 - 1900) < 3 and math.abs(shot.arg2 - 300) < 3), "the next one flies as ever")
    spawnAxisTroops(1500, 300, "")
    check(act("WAIT FOR IT") and m.wait, "a third time")
    local near = T()[#T()]
    near.x, near.y, near.health, near.detectRange = T()[1].x + 40, T()[1].y, 100, 0
    frames(2)
    check(not m.wait, "nobody waits with one of them beside him")
    near.dead, near.health = 1, -50
    check(not act("WAIT FOR IT"), "three times a mission")

    -- NAILS, TRAP, KITCHEN TABLES
    only("NAILS", "TRAP", "KITCHEN TABLES")
    start("breakout", 2)
    foes(true)
    bare()
    place(700)
    act("NAILS")
    click(2200, 300)
    check(m.used["NAILS"] == 1 and #m.nails == 1, "NAILS lie there")
    v = sherman(2500, 300)
    local function drive(t) t.targetx, t.targety, t.temporaryStop, t.stunned, t.detectRange = 500, 300, 0, 0, 0 end -- (nobody to stop and shoot at)
    local stoppedAt
    for s = 1, 60 do drive(v) frames(30) if v.immobilized > 0 and not stoppedAt then stoppedAt = v.x end if stoppedAt then break end end
    check(stoppedAt and math.abs(stoppedAt - 2200) < 130 and #m.nails == 0, "a Sherman stops on them: " .. tostring(stoppedAt))
    local x1 = v.x
    for _ = 1, 15 do drive(v) frames(30) end
    check(math.abs(v.x - x1) < 90, "for 15 seconds at least (it rolls out first): " .. math.floor(x1 - v.x))
    for _ = 1, 15 do drive(v) frames(30) end
    check(x1 - v.x > 200, "and then it goes on: " .. math.floor(x1 - v.x))
    act("KITCHEN TABLES")
    click(1700, 300)
    local tables
    for _, p in ipairs(player.placeables) do if p.name == "barricade" and math.abs(p.x - 1700) < 1 then tables = p end end
    check(tables and tables.y == 300 and m.used["KITCHEN TABLES"] == 1, "KITCHEN TABLES: a barricade where he clicked")
    v.x, v.y, v.targetx, v.targety, v.immobilized = 1800, 300, 500, 300, 0
    second()
    check(v.immobilized == V.stop and v.gsTraps[tables.cheeseID], "TRAP: " .. v.immobilized)
    v.immobilized = 0
    second()
    check(v.immobilized == 0, "once for each barricade")
    only("HOME GROUND")
    T()[1].x, T()[1].y, T()[1].skill = tables.x - 25, 300, 20
    second()
    check(bonus(1, "skillBonus") == 50, "HOME GROUND behind it: " .. bonus(1, "skillBonus"))

    -- FROM THE CELLAR: the same shots, from close by, with and without; and BLOCKED STREET, TANK PANIC
    local function shotsToKill()
        local sum = 0
        for _ = 1, 200 do
            player.deployedVehicles = {}
            local t = sherman(1900, 300)
            for n = 1, 12 do
                T()[2].x, T()[2].y = 1700, 300
                zooking2(T()[2], 1900, 300)
                local s = table.remove(player.delayedAction)
                bazookaHit(1900, 300, s.arg3, s.arg4, s.arg5)
                if t.dead == 1 or t.health <= 0 then sum = sum + n break end
                t.x, t.y = 1900, 300
                if n == 12 then sum = sum + 12 end
            end
        end
        return sum / 200
    end
    only()
    local far = shotsToKill()
    only("FROM THE CELLAR")
    local close = shotsToKill()
    check(close < far * 0.75, ("FROM THE CELLAR: %.1f Panzerfausts for a Sherman, %.1f without"):format(close, far))
    say(("  a Sherman takes %.1f Panzerfausts from close by, %.1f without the step"):format(close, far))

    only("BLOCKED STREET", "TANK PANIC")
    start("breakout", 2)
    foes(true)
    bare()
    place(1200)
    v = sherman(2000, 300)
    local other = sherman(2700, 320)
    v.targetx, other.targetx = 2000, 1000
    second()
    for k = 1, 3 do spawnAxisTroops(2100 + k * 30, 250 + k * 30, "") T()[#T()].detectRange = 0 T()[#T()].x = 2100 + k * 30 end
    local grounds = #player.groundType
    ATdirectHit({ tag = "faustExplosion", x = 2000, y = 300 }, v, 9999999)
    check(v.dead == 1 or v.health <= 0, "one burns")
    second()
    check(#m.blocks == 1 and math.abs(m.blocks[1].x - 2000) < 30 and #player.groundType > grounds, "BLOCKED STREET: the wreck is cover")
    T()[1].x, T()[1].y = 1980, 300
    check(underCover(T()[1]), "for a man beside it")
    T()[1].x = 1200
    second()
    local lying = 0
    for _, d in ipairs(T()) do if d.faction == "axis" and d.pinned == 1 then lying = lying + 1 end end
    check(lying == 3, "TANK PANIC: " .. lying .. " of 3 are pinned")
    local halt
    for s = 1, 60 do drive(other) frames(30) if other.immobilized > 0 then halt = other.x break end end
    check(halt and halt - m.blocks[1].x < 220 and halt > m.blocks[1].x, "the next one stops behind it: " .. tostring(halt))

    -- ---------------------------------------------------------------- THE VILLAGE
    only("MORE NEIGHBOURS")
    start("breakout", 2)
    check(player.bcModReplacement == 6, "MORE NEIGHBOURS: " .. player.bcModReplacement)
    only("MORE NEIGHBOURS", "NO END OF THEM", "SHORT WAY", "SOMEBODY'S AUNT", "OLD SOLDIERS", "HUNTING RIFLES", "FOR HIM")
    start("breakout", 2)
    foes(true)
    check(player.bcModReplacement == 10, "NO END OF THEM: " .. player.bcModReplacement)
    place(1500)
    second()
    book().men = 0
    local health, old, guns, close2, n = {}, 0, 0, 0, 0
    for round = 1, 60 do
        player.bcModReplacement = 5
        local d = T()[3]
        d.health = -5
        death(d)
        local new = T()[3]
        if new ~= d then
            n = n + 1
            if math.abs(new.x - 1500) < 250 then close2 = close2 + 1 end
            W.enlistSquad()
            health[new.maxHealth] = (health[new.maxHealth] or 0) + 1
            if new.gsOld then old = old + 1 end
            if new.weapon.tag == "g43" or new.weapon.tag == "stg44" or new.weapon.tag == "mp40" or new.weapon.tag == "m38" or new.weapon.tag == "vg15" then guns = guns + 1 end
        end
        place(1500)
    end
    check(n == 60 and close2 == 60, "SHORT WAY: " .. close2 .. " of " .. n .. " came in beside the squad")
    check(health[75] == 60, "SOMEBODY'S AUNT: 75 health, " .. tostring(health[75]))
    check(old == 20, "OLD SOLDIERS: " .. old .. " of 60")
    check(guns >= 30, "they come with better guns: " .. guns .. " of 60")
    local function better() -- how many of 100 new men bring another gun than the recruit's
        local count = 0
        for _ = 1, 500 do
            local d = {}
            createAlliedSoldier(d)
            local first = d.weapon.tag
            G.applyGroup(d, W.UNIT.volks.change)
            if d.weapon.tag ~= first then count = count + 1 end
        end
        return count / 5
    end
    local many = better()
    only()
    local few = better()
    check(few > 30 and few < 50 and many > 70 and many < 90, ("HUNTING RIFLES: %.0f of 100, %.0f without"):format(many, few))
    only("FOR HIM")
    -- FOR HIM
    for i = 1, 6 do T()[i].gsGrief, T()[i].gsFell, T()[i].skill = nil, nil, 20 end
    place(1500)
    T()[6].x = 3000
    second()
    check(bonus(1, "skillBonus") == 0, "nobody fell")
    T()[2].health, T()[2].state = 5, "dead"
    second()
    check(bonus(1, "skillBonus") == 50 and bonus(6, "skillBonus") == 0, "FOR HIM: those near him, " .. bonus(1, "skillBonus") .. ", " .. bonus(6, "skillBonus"))
    player.missionTime = player.missionTime + V.grief + 1
    second()
    check(bonus(1, "skillBonus") == 0, "for 30 seconds")

    only()
    start("breakout", 2)
    local plainFriends = friendsHere()
    only("THE WHOLE TOWN", "CHURCH BELLS")
    start("breakout", 2)
    check(friendsHere() == plainFriends + 4, "THE WHOLE TOWN: " .. friendsHere() .. ", " .. plainFriends .. " without")
    place(1500)
    foes(true)
    check(act("CHURCH BELLS") and friendsHere() == plainFriends + 8, "CHURCH BELLS: " .. friendsHere())
    check(not act("CHURCH BELLS"), "once")

    -- ---------------------------------------------------------------- THE TENT
    local function home() for _, b in ipairs(player.buildings) do if b.name == "tent" and b.cheeseID == m.ownTent then return b end end end
    only("SOUP", "GARDEN WALLS", "GUNS OF 1918", "MR. SCHMIDT", "GOOD LINE", "OLD TELEPHONE", "SECOND TELEPHONE", "STRETCHER", "MOVING HOUSE")
    start("rearguard", 2)
    foes(true)
    local tent = home()
    if check(tent, "your own tent") then
        local bags, gun = 0, nil
        for _, p in ipairs(player.placeables) do if p.name == "sandBags" and math.abs(p.x - tent.x) < 160 then bags = bags + 1 end end
        check(bags == 4, "GARDEN WALLS: " .. bags)
        for _, w in ipairs(player.deployedVehicles) do if w.tag == "howitzer" then gun = w end end
        check(gun and math.abs(gun.x - tent.x) < 120 and gun.operationalTimer > 1500 and gun.driver + gun.gunner >= 1, "GUNS OF 1918: a gun with its crew beside it")
        local schmidt
        for _, d in ipairs(T()) do if d.gsSchmidt then schmidt = d end end
        check(schmidt and inHQTent(schmidt), "MR. SCHMIDT sits in it")
        place(tent.x + 700)
        local HQ = G.hqCalls
        local man = HQ.state(tent)
        check(man == schmidt, "and he is the one who calls")
        -- (the game's own call, with a try every 5 seconds: at the first try each time)
        local function call(i)
            mousePrompt = 0
            if not HQ.call(i, tent) then return nil end
            if HQ.list()[i].prompt then
                local who = T()[convertedId(mousePrompter)]
                who.callID, who.callx, who.cally, mousePrompt = 3, 4000, 300, 0
            end
            for t = 1, 40 do frames(10) if HQ.wait(i) > 0 or not schmidt.gsHqCall then return t / 3 end end
        end
        for i = #player.placeables, 1, -1 do if player.placeables[i].name == "radarBase2" then table.remove(player.placeables, i) end end -- (it jams 1 call in 10)
        local took = call(4)
        check(took and took <= 8, "GOOD LINE: through after " .. tostring(took) .. " seconds")
        check(HQ.wait(4) == 0, "SECOND TELEPHONE: the first one makes nobody wait, " .. HQ.wait(4))
        frames(160)
        took = call(4)
        check(took and HQ.wait(4) > 120 and HQ.wait(4) <= 135, "the second does, a quarter less than 180: " .. HQ.wait(4))
        check(HQ.wait(5) == 0, "the others are free")
        -- soup and stretcher
        place(tent.x + 100, tent.y - 60)
        T()[1].health = 20
        frames(30 * 10)
        check(T()[1].health >= 28 and T()[1].health <= 34, "SOUP: 20 to " .. T()[1].health .. " in 10 seconds")
        T()[2].x, T()[2].y, T()[2].health, T()[2].state = tent.x + 1200, 300, 4, "dead"
        check(act("STRETCHER") and inHQTent(T()[2]) and T()[2].health == 30 and T()[2].state == "idle", "STRETCHER: in the tent, on his feet")
        check(not act("STRETCHER"), "once")
        -- the tent moves
        for i = #player.buildings, 1, -1 do if player.buildings[i] ~= tent then table.remove(player.buildings, i) end end
        act("MOVING HOUSE")
        local stood, lay = #player.buildings, 0
        for _, p in ipairs(player.placeables) do if p.name == "sandBags" and math.abs(p.x - tent.x - 900) < 160 then lay = lay + 1 end end
        click(tent.x + 900, 300)
        local new = home()
        check(new and new ~= tent and math.abs(new.x - tent.x - 900) < 2 and new.y == 300 and #player.buildings == stood, "MOVING HOUSE: " .. tostring(new and new.x) .. ", " .. #player.buildings .. " buildings")
        frames(60)
        check(inHQTent(schmidt), "Schmidt came along")
        check(m.used["MOVING HOUSE"] == 1, "it counts")
        bags = 0
        for _, p in ipairs(player.placeables) do if p.name == "sandBags" and math.abs(p.x - new.x) < 160 then bags = bags + 1 end end
        check(bags >= 4, "with new sandbags: " .. bags .. ", " .. lay .. " before") -- (the tent clears its own ground)
        player.deployedTroops[#T() + 1] = nil
        m.used["MOVING HOUSE"] = 0
        spawnAxisTroops(new.x + 1000, 300, "")
        T()[#T()].x = new.x + 1000
        act("MOVING HOUSE")
        click(new.x + 900, 300)
        check(home() == new and m.used["MOVING HOUSE"] == 0, "not beside an American, and that costs nothing")
    end

    -- ---------------------------------------------------------------- BARRICADES
    only("FORTRESS TOWN", "MINES", "MOLOTOVS")
    for _, kind in ipairs({ "rearguard", "hunt" }) do
        start(kind, 2)
        local bunker, tablesN = 0, 0
        local at = W.TYPES[kind].at
        for _, b in ipairs(player.buildings) do if b.name == "bunker1" and b.x > at and b.x < at + 1200 then bunker = bunker + 1 end end
        for _, p in ipairs(player.placeables) do if p.name == "barricade" and p.x > at and p.x < at + 1200 then tablesN = tablesN + 1 end end
        check(bunker == 1 and tablesN >= 4, kind .. ", FORTRESS TOWN: " .. bunker .. " bunker, " .. tablesN .. " barricades")
        if kind == "hunt" then
            local houses = 0
            for _, b in ipairs(player.buildings) do if b.x > 2200 and b.x < 3000 then houses = houses + 1 end end
            check(houses == 4, "the village stands: " .. houses .. " houses")
        end
    end
    local bottles = 0
    for i = 1, 6 do bottles = bottles + (T()[i].molotov or 0) end
    check(bottles == 6, "MOLOTOVS: " .. bottles)
    foes(true)
    player.deployedVehicles = {}
    v = sherman(player.screenx + 700, 300)
    mx, my = 700, 300 - player.screeny
    frames(1)
    check(T()[1].molotov == 0 and T()[1].gsBottle == 1 and T()[1].lootFaust > 0, "with a tank under the mouse it is the Panzerfaust's turn")
    mx, my = 200, 600
    frames(1)
    check(T()[1].molotov == 1 and not T()[1].gsBottle, "and the bottle is back")
    local mines = #player.mineField
    act("MINES")
    click(2600, 300)
    check(#player.mineField == mines + 3 and player.mineField[#player.mineField].faction == "allied", "MINES: 3 of your own")

    -- a save in the middle of it, and the end
    check(ProfileStore.save("saveMNB3.lua", player), "saved in the middle of it")
    player = ProfileStore.load("saveMNB3.lua")
    frames(40)
    check(W.mission() and W.knows("MINES"), "and loaded")
    local plainOpen = G.coopProfileOpen
    G.coopProfileOpen = function() return "campaign" end
    check(not W.knows("MINES"), "in co-op they rest")
    G.coopProfileOpen = plainOpen

    -- ---------------------------------------------------------------- two missions lost: nothing of the first one's conditions is left in the second
    only()
    player.gsWar.mission, player.gameState, player.ui_gameStarted, menuPage = nil, 1, 0, 6
    bcReset()
    for round = 1, 3 do
        P.show("war")
        player.gsWar.offers = player.gsWar.offers or {}
        player.gsWar.offers[1] = W.offer("breakout", player.gsWar)
        press("gsWarTake_1")
        player.bc = { { id = 10 }, { id = 21 }, { id = 10 } } -- (hot soup: 10% more health)
        press("menu_go")
        frames(5)
        check(player.gameState == 0 and player.bcModReplacement == 4 and player.bcModAlliesMaxHealth == 10, ("mission %d: %s replacements, %s more health"):format(round, tostring(player.bcModReplacement), tostring(player.bcModAlliesMaxHealth)))
        for i = 1, 6 do T()[i].x, T()[i].targetx = 100, 100 end
        for _ = 1, 400 do frames(1) if player.gameState ~= 0 then break end end
        check(player.gameState == 1, "lost")
        menu_backButton()
        frames(20)
        menuPage = 6
    end

    say(string.format("volksStepsGame: %d passed, %d failed", passes, fails))
    os.exit(fails == 0 and 0 or 1)
end
