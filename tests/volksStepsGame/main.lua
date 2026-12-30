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
        for i = 1, 3 do player.bc[i] = { id = 1 } end -- (planes that come by themselves: in a Tank Hunt not before it starts)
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
    local function bare() -- an empty field: nothing to drive round, nothing in the way of a look
        player.losBlockers = {}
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
    check(table.concat(said, "|"):find("in 15 seconds", 1, true), "SOMEBODY SAW THEM: " .. table.concat(said, "|"))
    m.clock = W.HUNT.first
    W.OWN.hunt.second(m)
    local v = player.deployedVehicles[#player.deployedVehicles]
    check(v and v.y == 360 and v.x == W.HUNT.from + 2 * W.HUNT.apart and m.sent == 3, "and there they come, down the street: " .. m.sent .. ", the last at " .. tostring(v and v.x))
    v.flagged = 0
    second()
    check(v.flagged >= 5, "you see it from far away")

    local searchOdds = W.HUNT.search
    W.HUNT.search = {} -- (by itself further down)

    -- the ambush itself: the first tank drives into the village and nobody shoots; a Panzerfaust, and they all do
    only()
    for _, level in ipairs({ 2, 4 }) do
        start("hunt", level)
        local places, outside = {}, 0
        for i, d in ipairs(T()) do
            if d.faction == "allied" and d.dead ~= 1 then
                places[i] = d
                if not V.insideHouse(d) then outside = outside + 1 say(("  %d stands at %d, %d"):format(i, d.x, d.y)) end
            end
        end
        check(#places >= 10 and outside == 0, "level " .. level .. ": everybody is in a house, " .. outside .. " of " .. #places .. " not")
        for _, o in ipairs(player.deployedVehicles) do check(o.faction ~= "axis", "no vehicle of the map's own: " .. tostring(o.tag)) end
        local trees = 0
        for _, t in ipairs(player.forest) do if math.abs(t.y - 360) < 100 and t.x < W.HUNT.from + 200 then trees = trees + 1 end end
        check(trees == 0 and player.miniLine == W.HUNT.len, "the street is open: " .. trees .. " trees on it, the field " .. tostring(player.miniLine))
        local function rounds() local n = 0 for _, d in ipairs(T()) do if d.playerControlled == 1 then n = n + d.weapon.ammo end end return n end
        local before, tank, health, walked = rounds(), nil, 0, {}
        for i = 1, 6 do health = health + T()[i].health end
        local bombed = false -- (a plane's bombs on the tanks out on the road must not give the village away)
        local n = ({ [2] = 3, [4] = 3 })[level] -- (4: five of them, three and two)
        local column
        local function convoy() -- theirs that stand, the first one first
            column = {}
            for _, o in ipairs(player.deployedVehicles) do if o.faction == "axis" and o.dead ~= 1 and o.health > 0 then column[#column + 1] = o end end
            table.sort(column, function(a, b) return a.x < b.x end)
            tank = column[1]
        end
        for s = 1, 90 do
            frames(30)
            convoy()
            if tank and not bombed and tank.x < 2850 then
                bombed = true
                for _, d in ipairs(T()) do if d.faction == "axis" then d.health = d.health - 20 end end
                tank.health = tank.health - 30
            end
            if tank and (tank.x < 1830 or not m.unaware) then walked.s = s break end
        end
        check(bombed, "bombed on the road")
        if not m.unaware then say("  given away: " .. table.concat(said, "|", math.max(1, #said - 3))) end
        local after, guards, far, spots = 0, 0, 0, {}
        for i = 1, 6 do after = after + T()[i].health end
        for i, o in ipairs(column) do spots[i] = math.floor(o.x) .. "," .. math.floor(o.y) end
        for _, d in ipairs(T()) do if d.faction == "axis" and d.dead ~= 1 then
            local near = 1e9
            for _, o in ipairs(column) do near = math.min(near, math.abs(d.x - o.x)) end
            guards, far = guards + 1, math.max(far, near)
        end end
        say(("  level %d: %d in the village after %s s: %s; %d men"):format(level, #column, tostring(walked.s), table.concat(spots, " "), guards))
        for i, o in ipairs(column) do check(math.abs(o.y - 360) < 25, "tank " .. i .. " keeps to the street: " .. spots[i]) end
        for i = 2, #column do check(math.abs(column[i].x - column[i - 1].x - W.HUNT.apart) < 70, "far enough from the one ahead: " .. table.concat(spots, " ")) end
        check(m.unaware and #column == n and column[n].x < W.HUNT.hedge + 40, "the whole convoy is in the village and knows nothing: " .. table.concat(spots, " "))
        check(rounds() == before and after == health, "and nobody has fired: " .. before - rounds() .. " rounds, " .. health - after .. " health")
        check(guards == n * 2 and far < 200, guards .. " men beside them, the furthest " .. math.floor(far) .. " px off")
        for i = 1, 3 do T()[i].confused = 0 end
        zooking2(T()[1], tank.x, tank.y)
        check(T()[1].confused <= 0 and T()[2].confused <= 0 and T()[3].confused <= 0 and T()[2].health == T()[2].maxHealth, "fired from a house, and nobody in it is stunned or hurt")
        local awake = 0
        for _, o in ipairs(column) do if o.detectRange > 300 and not o.gsSight and o.speed == 50 then awake = awake + 1 end end
        check(not m.unaware and awake == n, "a Panzerfaust: they all know, " .. awake .. " tanks look about")
        local least, aimed = before, {} -- (a magazine is filled up again on the way)
        for _ = 1, 60 do
            frames(6)
            least = math.min(least, rounds())
            for _, o in ipairs(column) do if o.targetPointer ~= 0 and o.vehicleTarget == 0 then aimed[o] = true end end
        end
        local firing = 0
        for _ in pairs(aimed) do firing = firing + 1 end
        check(least < before, "and everybody shoots: " .. before - least .. " rounds")
        check(firing >= 2, "the tanks too: " .. firing .. " of " .. n .. " have picked a man")
        for _, o in ipairs(player.deployedVehicles) do if o.faction == "axis" then o.health, o.dead = 0, 1 end end
        if level == 2 then -- the men with them are still to be found: marked, and not over before
            foes(true)
            for k = 1, 3 do
                spawnAxisTroops(2900 + k * 60, 100, "")
                local d = T()[#T()]
                d.x, d.y, d.targetx, d.targety, d.health, d.maxHealth, d.flagged = 2900 + k * 60, 100, 2900 + k * 60, 100, 5000, 5000, 0
            end
            frames(60)
            local marked = 0
            for _, d in ipairs(T()) do if d.faction == "axis" and d.gsLast and d.flagged > 2.5 then marked = marked + 1 end end
            check(not m.done and player.gameState == 0 and marked == 3, "the tanks are gone, three men aren't: marked " .. marked .. ", " .. said[#said])
        end
        foes(true)
        if level == 4 then -- the second convoy comes when that is over, and it knows
            local sent = m.sent
            for s = 1, 40 do frames(30) if m.sent > sent then walked.next = s break end end
            check(sent == 3 and m.sent == 5 and not m.unaware and (walked.next or 0) >= 15 and said[#said]:find("wrecks", 1, true), "two more after " .. tostring(walked.next) .. " s, and they know: " .. said[#said])
            local picked, outsideShots = false, false
            for _ = 1, 35 do
                for i = 1, 6 do T()[i].dead, T()[i].health = 0, T()[i].maxHealth end
                frames(30)
                convoy()
                for _, o in ipairs(column) do
                    if o.targetPointer ~= 0 and o.vehicleTarget == 0 then picked = true end
                    if o.x > W.HUNT.hedge + 120 and o.detectRange > 350 then outsideShots = true end
                end
            end
            say("  the second convoy: " .. (column[1] and math.floor(column[1].x) or "gone") .. ", " .. (column[2] and math.floor(column[2].x) or "gone"))
            check(picked and not outsideShots, "they shoot, but not from outside the hedges")
            check(#column == 0 or column[1].x < 2300, "into the middle of the village: " .. (column[1] and math.floor(column[1].x) or 0))
            for _, o in ipairs(column) do
                -- (one that a shot or a bomb has stopped stays where it is)
                local lame = (o.immobilized or 0) > 0 or (o.stunned or 0) > 0 or o.abandonned == 1 or (o.driver or 0) <= 0
                check(lame or o.x > 1100 and o.x < 2620, ("they are all in: %d to %d, speed %s of %s, stop %s, crew %s, health %s, engine %s"):format(o.x, o.targetx,
                    tostring(o.currentSpeed), tostring(o.speed), tostring(o.temporaryStop), tostring(o.driver), tostring(o.health), tostring(o.immobilized)))
            end
        else
            frames(60)
            check(m.done and player.gameState ~= 0, "one convoy, and that was all: won")
        end
        if level == 4 then
            local list = player.delayedAction
            list[#list + 1] = { action = "spawnJagers", timer = 50, arg1 = 9, arg2 = 0, arg3 = 0, arg4 = 0, arg5 = 0 }
            frames(60)
        end
        for _, a in ipairs(player.delayedAction) do check(a.action ~= "spawnJagers", "no ambush from another mission in here") end
    end

    -- the convoy looks into a house: with somebody in it, empty, and with BACK DOOR
    W.HUNT.search = { 100, 100, 100, 100, 100, 100 }
    local function search(full, step)
        only(step)
        start("hunt", 2)
        local from = #said
        for _, d in ipairs(T()) do if d.faction == "allied" then d.x, d.targetx = 1840 + (d.x % 20), 1840 + (d.x % 20) d.y, d.targety, d.gsSpot = 150, 150, nil end end
        local lead, stood, at, halted = nil, 0, nil, nil
        for s = 1, 150 do
            if m.search and m.search.from and not at then at, halted = s, true end
            if m.search then m.search.house = full and 4 or 5 if m.search.from and step then m.search.blind = true for _, d in ipairs(T()) do if d.gsSearch then d.gsBlind = true end end end end
            frames(30)
            local before = lead
            lead = nil
            for _, o in ipairs(player.deployedVehicles) do if o.faction == "axis" and (not lead or o.x < lead) then lead = o.x end end
            if at and m.search and before and lead and before - lead < 5 then stood = stood + 1 end
            if at and (not m.unaware or not m.search) then break end
        end
        local words = table.concat(said, "|", from + 1)
        say(("  search %s %s: %s, the convoy stood %d s"):format(tostring(full), tostring(step), words, stood))
        return halted, m.unaware, words, stood
    end
    local halted, unaware, words, stood = search(true)
    check(halted and not unaware and words:find("They have stopped", 1, true) and words:find("found us", 1, true) and stood >= 3, "they look where you are: found")
    halted, unaware, words, stood = search(false)
    check(halted and unaware and words:find("Nothing there", 1, true) and stood >= 3, "an empty house: they drive on")
    local was = 1e9
    for _, o in ipairs(player.deployedVehicles) do if o.faction == "axis" then was = math.min(was, o.x) end end
    frames(120)
    local lead = 1e9
    for _, o in ipairs(player.deployedVehicles) do if o.faction == "axis" then lead = math.min(lead, o.x) end end
    check(lead < was - 40, "and they do: " .. math.floor(was) .. " to " .. math.floor(lead))
    halted, unaware, words = search(true, "BACK DOOR")
    check(halted and unaware and words:find("Nothing there", 1, true), "BACK DOOR: they missed your men")

    -- a man out in the open is noticed; in a house he isn't, nor with WAIT FOR IT
    W.HUNT.search = {}
    local function standOut(step)
        only("WAIT FOR IT")
        start("hunt", 2)
        for i = 2, 6 do T()[i].y = 128 end
        if step then act("WAIT FOR IT") end
        for _ = 1, 90 do
            frames(30)
            local close
            for _, d in ipairs(T()) do if d.faction == "axis" and d.x < 2350 then close = d end end
            if close then
                for _ = 1, 6 do -- (200 px before him, whatever way he goes)
                    T()[1].x, T()[1].y = close.x - 200, 430
                    T()[1].targetx, T()[1].targety = T()[1].x, 430
                    frames(30)
                end
                return m.unaware
            end
        end
    end
    local open, waiting = standOut(false), standOut(true)
    check(open == false, "a man beside the street is noticed: " .. said[#said])
    check(waiting == true, "not while you WAIT FOR IT")

    -- whole fights, played simply: once they are all in, everybody fires at the nearest tank, and again every 6 seconds while he has one
    W.HUNT.search = searchOdds
    only()
    for _, level in ipairs({ 2, 3, 4 }) do
        start("hunt", level)
        for i = 1, 6 do T()[i].health = T()[i].maxHealth end
        local fire, struck, burnt, s = 0, nil, 0, 0
        while player.gameState == 0 and s < 400 do
            frames(30)
            s = s + 1
            local lead, last = 1e9, 0
            for _, o in ipairs(player.deployedVehicles) do if o.faction == "axis" and o.dead ~= 1 and o.health > 0 then lead, last = math.min(lead, o.x), math.max(last, o.x) end end
            if last > 0 and (lead < 1850 or not m.unaware) and s >= fire then
                fire, struck = s + 6, struck or s
                for _, d in ipairs(T()) do
                    if d.playerControlled == 1 and d.dead ~= 1 and d.health > 10 and d.pinned == 0 and d.lootFaust > 0 then
                        local best, near = nil, 600
                        for _, o in ipairs(player.deployedVehicles) do
                            local far = math.sqrt((o.x - d.x) ^ 2 + (o.y - d.y) ^ 2)
                            if o.faction == "axis" and o.dead ~= 1 and o.health > 0 and far < near then best, near = o, far end
                        end
                        if best then d.lootFaust = d.lootFaust - 1 zooking2(d, best.x, best.y) end
                    end
                end
            end
        end
        local up = 0
        for i = 1, 6 do if T()[i].dead ~= 1 and T()[i].health > 10 then up = up + 1 end end
        say(("  FIGHT level %d: %s after %d s (first shot at %s), %d of 6 up"):format(level, menuPage == 4 and "won" or menuPage == 5 and "lost" or "not over", s, tostring(struck), up))
        check(player.gameState ~= 0, "a Tank Hunt is over in under 400 s, level " .. level)
    end

    -- tanks of your own (the Ardennen's Panther, a Panzer IV called in; the owner's first one, 2026-12-28): they keep out of the street until it starts
    W.HUNT.search = {}
    only()
    start("hunt", 2)
    do
        spawnSherman()
        spawnStuart()
        local own, theirs, far = {}, nil, 0
        for _, o in ipairs(player.deployedVehicles) do if o.faction == "allied" then own[#own + 1] = o end end
        local ammo = 0
        for i = 1, 6 do ammo = ammo + T()[i].weapon.ammo end
        for s = 1, 90 do
            frames(30)
            theirs = nil
            for _, o in ipairs(player.deployedVehicles) do if o.faction == "axis" and (not theirs or o.x < theirs.x) then theirs = o end end
            for _, o in ipairs(own) do far = math.max(far, o.x) end
            if s % 15 == 0 then say(("  %d s: yours at %d,%d and %d,%d; theirs %s"):format(s, own[1].x, own[1].y, own[2].x, own[2].y, tostring(theirs and math.floor(theirs.x)))) end
            if theirs and (theirs.x < 2250 or not m.unaware) then break end
        end
        check(#own == 2 and m.unaware and theirs and theirs.x < 2250 and theirs.health == 300, "with two tanks of yours it still drives in: " .. tostring(theirs and math.floor(theirs.x)) .. ", yours at most at " .. math.floor(far))
        check(far < 1700, "yours wait at your end: " .. math.floor(far))
        zooking2(T()[1], theirs.x, theirs.y)
        local health = theirs.health
        for s = 1, 25 do
            frames(30)
            for i = 1, 6 do T()[i].health = T()[i].maxHealth end
            if theirs.health <= 0 or theirs.dead == 1 then say("  their tank gone after " .. s .. " s") break end
        end
        check(theirs.health < health, "and then they fight: " .. tostring(theirs.health) .. "; yours at " .. math.floor(own[1].x) .. ", " .. math.floor(own[2].x))
    end

    -- what wakes them without a Panzerfaust: a real blow in the village, not a scratch; and WAIT FOR IT pressed again
    only("WAIT FOR IT")
    start("hunt", 2)
    local function rouse(change)
        foes(true)
        player.deployedVehicles = {}
        m.sent, m.next, m.tanks, m.at, m.unaware, m.clock, m.came, m.burnt = 0, 100, {}, {}, true, 100, nil, nil
        W.OWN.hunt.second(m)
        local t = player.deployedVehicles[1]
        t.x = 2500
        for _, d in ipairs(T()) do if d.faction == "axis" then d.x, d.y = 2550, 360 end end
        m.clock = 101
        W.OWN.hunt.second(m)
        if not check(m.unaware, "nothing yet") then return end
        change(t, T()[#T()])
        m.clock = 102
        W.OWN.hunt.second(m)
        return not m.unaware
    end
    check(rouse(function(_, d) d.health = d.health - 5 end) == false, "a scratch is nothing")
    check(rouse(function(t) t.health = t.health - 20 end) == false, "nor a dent")
    check(rouse(function(_, d) d.health = d.health - 30 end), "a bullet wakes them")
    check(rouse(function(_, d) d.health, d.dead = -20, 1 end), "a dead man too")
    check(rouse(function(t) t.health = t.health - 100 end), "and a mine")
    check(rouse(function(_, d) d.x, d.y = T()[1].x + 30, T()[1].y end), "and one who walks into your man")
    check(rouse(function() m.used = {} act("WAIT FOR IT") act("WAIT FOR IT") end), "and the order to fire at will")

    -- a house: BACK DOOR, HOME GROUND, EVERY WINDOW, THICK WALLS, CELLARS
    only("BACK DOOR", "HOME GROUND", "EVERY WINDOW")
    start("hunt", 2)
    foes(true)
    local hx, hy
    for _, b in ipairs(player.buildings) do
        if b.x > 1750 and b.x < 2600 then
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
        m.unaware = false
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
    check(bonus(1, "stealth") == 100 and Doc.hooks.tip["WAIT FOR IT"](m), "and nobody notices them: " .. bonus(1, "stealth"))
    check(act("WAIT FOR IT") and not m.wait and m.used["WAIT FOR IT"] == 1, "pressed again: free to fire, and it costs nothing more")
    local later = ammo -- (the least there was: after a reload it can be the same again)
    for _ = 1, 40 do
        yank.x, yank.targetx, yank.health = 1900, 1900, 5000
        player.deployedVehicles, player.losBlockers, player.rocks, player.forest = {}, {}, {}, {} -- (one that has driven in stands in the way of a look)
        frames(15)
        local now = 0
        for i = 1, 6 do now = now + T()[i].weapon.ammo end
        later = math.min(later, now)
    end
    check(later < ammo, "now they do: " .. ammo .. ", " .. later)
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
    check(math.abs(v.x - x1) < 100, "for 15 seconds at least (it rolls out first): " .. math.floor(x1 - v.x))
    for _ = 1, 15 do drive(v) frames(30) end
    check(x1 - v.x > 200, "and then it goes on: " .. math.floor(x1 - v.x))
    v.x, v.targetx = 3500, 3500 -- (out of the way: it crushes a barricade it drives over)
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
        local at = kind == "hunt" and 1200 or W.TYPES[kind].at -- (there: at your end of the street)
        for _, b in ipairs(player.buildings) do if b.name == "bunker1" and b.x > at and b.x < at + 1200 then bunker = bunker + 1 end end
        for _, p in ipairs(player.placeables) do if p.name == "barricade" and p.x > at and p.x < at + 1200 then tablesN = tablesN + 1 end end
        check(bunker == 1 and tablesN >= 4, kind .. ", FORTRESS TOWN: " .. bunker .. " bunker, " .. tablesN .. " barricades")
        if kind == "hunt" then
            local houses = 0
            for _, b in ipairs(player.buildings) do if b.x > 1750 and b.x < 2600 then houses = houses + 1 end end
            check(houses == 6,"the village stands: " .. houses .. " houses")
        end
    end
    local bottles = 0
    for _, l in ipairs(player.lootables) do if l.name == "loot_molotov" and l.gsYours then bottles = bottles + 1 end end
    check(bottles == 6 and (T()[1].molotov or 0) == 0 and T()[1].lootFaust > 0, "MOLOTOVS on the ground, the Panzerfausts in their hands: " .. bottles)
    T()[1].molotov = 1 -- (a man from an older save has both)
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
