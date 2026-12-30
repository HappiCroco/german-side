-- germanSide: the doctrine (script_doctrine.lua, script_doctrinePage.lua) and the command abilities' numbers
-- (script_warWaits.lua) in the REAL game, headless. See tests/warGame for how the game is started.
--   lovec tests/doctrineGame          (SEED=n for another run)
-- Points and what they buy, giving back, each of the 32 general steps in a mission, the actions through their buttons in
-- battle, the numbers through missions won and lost, saves from before and after, another unit's war, a new war, co-op.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/doctrineGame$", "")
local SLOT = "saveMNB3.lua"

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
    -- the line GUN DRILL puts into the game's ai.lua, as QuarterMaster does (the headless game runs no patches)
    local toml, ai = H.readFile(BASE .. "qm.toml"), H.readFile(H.VANILLA .. "/includes/ai.lua")
    do
        local from = assert(toml:find('id = "germanSide-gunDrill"', 1, true))
        local pattern, payload = toml:match('pattern = "([^\n]*)"\r?\n', from), toml:match('payload = "([^\n]*)"\r?\n', from)
        local a, b = ai:find(pattern, 1, true)
        check(a and not ai:find(pattern, b, true), "GUN DRILL's line fits the game once")
        ai = ai:sub(1, b) .. "\n" .. payload .. ai:sub(b + 1)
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
    local W, P, Doc, N, M = G.war, G.warPages, G.doctrine, G.waits, G.DOCTRINE
    local C = require("includes/campaignBriefing")
    G.makeGunPictures = function() return true end
    local mx, my, down = 0, 0, false
    love.mouse.getPosition = function() return mx, my end
    love.mouse.getX = function() return mx end
    love.mouse.getY = function() return my end
    love.mouse.isDown = function() return down end
    local function frames(n) for _ = 1, n do love.update(1 / 30) end end
    local function press(id) P.since = -10 return C.activate(id) end
    local function T() return player.deployedTroops end
    local function book() return player.gsWar.doctrine end
    menuPage, player.gameState = 1, 1
    frames(2)

    -- ---------------------------------------------------------------- the maps
    local seen = {}
    for id, names in pairs(M.TEAM) do -- (the two men: only names that are on the map)
        local map = Doc.map(id == "everybody" and "wehr" or id)
        for _, name in ipairs(names) do
            local k = map.byName[name]
            check(k and k.team and k.own == (id ~= "everybody"), id .. ": " .. name .. " helps the team")
        end
    end
    for _, u in ipairs(M.UNITS) do
        local map = Doc.map(u.id)
        local n, points = 0, 0
        for _, k in ipairs(map.nodes) do
            if k.kind ~= "trait" then n, points = n + 1, points + k.cost end
            check(k.kind ~= "act" or not k.uses or k.uses >= 1 and k.uses <= 3, u.id .. ": " .. k.name .. " " .. tostring(k.uses))
            check(k.kind == "trait" or #k.from > 0, u.id .. ": " .. k.name .. " is reached from somewhere")
        end
        check(n == 78 and points == 208 and map.total == 208, u.id .. ": " .. n .. " steps, " .. points .. " points")
        local everybodys, names, close = 0, 0, 1e9
        for i, k in ipairs(map.nodes) do
            if not k.own then everybodys = everybodys + 1 end
            check(k == map.root or M.PLACES[k.own and u.id or "everybody"][k.name], u.id .. ": " .. k.name .. " has its place (lovec tools/doctrineMap)")
            local w, up, down = Doc.room(k)
            check(k == map.root or Doc.astray(k.own == true, k.x, k.y, w, up, down) < 3, u.id .. ": " .. k.name .. " stands " .. (k.own and "in the red ring" or "in the green circle"))
            check(math.sqrt(k.x ^ 2 + k.y ^ 2) < map.outer - 40, u.id .. ": " .. k.name .. " is not past the ring")
            for j = 1, i - 1 do
                local o = map.nodes[j]
                local ow, oup, odown = Doc.room(o)
                check(not (math.abs(k.x - o.x) < w + ow and k.y - up < o.y + odown and o.y - oup < k.y + down), u.id .. ": " .. k.name .. " and " .. o.name .. " touch")
            end
            for j = 1, i - 1 do close = math.min(close, math.sqrt((k.x - map.nodes[j].x) ^ 2 + (k.y - map.nodes[j].y) ^ 2)) end
        end
        for _, p in ipairs(map.pairs) do
            local gap = 1e9
            for _, o in ipairs(map.nodes) do if o ~= p[1] and o ~= p[2] then gap = math.min(gap, math.sqrt((o.x - (p[1].x + p[2].x) / 2) ^ 2 + (o.y - (p[1].y + p[2].y) / 2) ^ 2)) end end
            check(gap > 60, u.id .. ": the OR between " .. p[1].name .. " and " .. p[2].name .. " is to be seen, " .. math.floor(gap) .. " px from the next step")
        end
        for _ in pairs(map.byName) do names = names + 1 end
        check(everybodys == 42 and map.root.own, u.id .. ": 42 steps are everybody's, the rest its own: " .. everybodys)
        check(names == #map.nodes, u.id .. ": no two steps have the same name")
        check(close > 95, u.id .. ": no two stand on each other: " .. math.floor(close))
        seen[u.id] = true
    end
    for _, u in ipairs(W.UNITS) do check(seen[u.id], "a map for " .. u.id) end
    do -- one step more: it finds a free spot beside what it grows out of, and nothing else moves (owner, 2026-12-29: "I need to add 300 more")
        local before, tanks, ground = {}, nil, nil
        for _, k in ipairs(Doc.map("wehr").nodes) do before[k.name] = { k.x, k.y } end
        for _, u in ipairs(M.UNITS) do if u.id == "wehr" then tanks = u[4] end end
        for _, g in ipairs(M.GENERIC) do if g.name == "GROUND" then ground = g end end
        tanks[#tanks + 1] = { "TEST ROPE", "on", "x", "panther", cost = 3, from = { "TANK, HERE!" } }
        tanks[#tanks + 1] = { "TEST CHAIN", "on", "x", "panther" }
        ground[#ground + 1] = { "TEST LACES", "on", "x", "panther" }
        Doc.maps.wehr = nil
        local map = Doc.map("wehr")
        local moved, rope, chain, laces = 0, map.byName["TEST ROPE"], map.byName["TEST CHAIN"], map.byName["TEST LACES"]
        for name, at in pairs(before) do local k = map.byName[name] if k.x ~= at[1] or k.y ~= at[2] then moved = moved + 1 end end
        check(moved == 0 and #map.nodes == 82, "three more steps, and " .. moved .. " of the others moved")
        check(rope.from[1].name == "TANK, HERE!" and chain.from[1] == rope and laces.from[1].name == "NIGHT EYES" and chain.cost == 4, "each hangs where it says, or on the one before it")
        for _, k in ipairs({ rope, chain, laces }) do
            local w, up, down = Doc.room(k)
            local free, far = true, 1e9
            for _, o in ipairs(map.nodes) do
                if o ~= k then local ow, oup, odown = Doc.room(o) if math.abs(k.x - o.x) < w + ow and k.y - up < o.y + odown and o.y - oup < k.y + down then free = false end end
            end
            for _, f in ipairs(k.from) do far = math.min(far, math.sqrt((k.x - f.x) ^ 2 + (k.y - f.y) ^ 2)) end
            check(free and far < 520, ("%s: a free spot, %.0f px from its road"):format(k.name, far))
            check(Doc.astray(k.own == true, k.x, k.y, w, up, down) == 0, k.name .. ": on its own ground, " .. (k.own and "red" or "green"))
        end
        tanks[#tanks], tanks[#tanks - 1], ground[#ground] = nil, nil, nil
        Doc.maps.wehr = nil
        check(#Doc.map("wehr").nodes == 79, "as it was")
        local at = Doc.map("wehr").byName["ANTI-TANK GRENADE"]
        check(#at.from == 1 and at.from[1].name == "STICK GRENADES" and at.to[1].name == "FULL CANTEENS" and #at.to[1].from == 2, "two ways to FULL CANTEENS: FULL POCKETS and ANTI-TANK GRENADE")
        local lesson = Doc.map("wehr").byName["HARD LESSON"]
        check(#lesson.from == 1 and lesson.from[1].name == "LESSONS LEARNED" and lesson.to[1].name == "DIG IN" and #lesson.to[1].from == 2, "HARD LESSON: out of LESSONS LEARNED, on to DIG IN")
        -- one more that joins two topics: out of FRESH CLIP, and on to SMOKE
        local war
        for _, g in ipairs(M.GENERIC) do if g.name == "THE WAR" then war = g end end
        war[#war + 1] = { "TEST SPADE", "on", "x", "panther", cost = 2, from = { "FRESH CLIP" }, to = { "SMOKE" } }
        Doc.maps.wehr = nil
        map = Doc.map("wehr")
        local spade, dig, lessons = map.byName["TEST SPADE"], map.byName["SMOKE"], map.byName["FRESH CLIP"]
        moved = 0
        for name, at in pairs(before) do local k = map.byName[name] if k.x ~= at[1] or k.y ~= at[2] then moved = moved + 1 end end
        local touches = 0
        for _, o in ipairs(map.nodes) do
            local w, up, down = Doc.room(spade)
            if o ~= spade then local ow, oup, odown = Doc.room(o) if math.abs(spade.x - o.x) < w + ow and spade.y - up < o.y + odown and o.y - oup < spade.y + down then touches = touches + 1 end end
        end
        local function way(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
        check(#spade.from == 1 and spade.from[1] == lessons and dig.from[#dig.from] == spade and #dig.from == 2, "TEST SPADE joins the two")
        check(moved == 0 and touches == 0 and way(spade, dig) < 400 and way(spade, lessons) < 400,
            ("it stands between them, %.0f and %.0f px away, %d touch, %d moved"):format(way(spade, lessons), way(spade, dig), touches, moved))
        war[#war] = nil
        Doc.maps.wehr = nil
        -- who learned FULL POCKETS straight out of FIELD POST, before FIRST AID KIT stood there, keeps it and what grew out of it
        local old = Doc.map("wehr")
        local reached = { [old.root] = true, [old.byName["FIELD POST"]] = true }
        check(Doc.holds(old.byName["FULL POCKETS"], reached), "an old FULL POCKETS holds")
        check(Doc.holds(old.byName["FULL POCKETS"], { [old.byName["STICK GRENADES"]] = true }), "out of STICK GRENADES too")
        check(Doc.holds(old.byName["FULL CANTEENS"], { [old.byName["FIRST AID KIT"]] = true }), "and FULL CANTEENS learned out of FIRST AID KIT")
        reached[old.byName["FULL POCKETS"]] = true
        check(Doc.holds(old.branch[180][2], reached), "and " .. old.branch[180][2].name .. " after it")
        check(old.byName["FIRST AID KIT"].from[1].name == "FIELD POST" and #old.byName["FULL POCKETS"].from == 1 and old.byName["FULL POCKETS"].from[1].name == "FIRST AID KIT", "FIELD POST, FIRST AID KIT, FULL POCKETS")
        -- everybody's topics go outwards, and none leads into another but by a step that says so
        local wehr, topic = Doc.map("wehr"), {}
        for _, t in ipairs(wehr.groups) do for _, k in ipairs(t.steps) do topic[k] = t[1] end end
        for k, name in pairs(topic) do
            for _, f in ipairs(k.from) do
                if not k.joins and not f.joins then
                    check(f == wehr.root or topic[f] == name, k.name .. " grows out of its own topic, not out of " .. f.name)
                    check(k.x ^ 2 + k.y ^ 2 > f.x ^ 2 + f.y ^ 2, k.name .. " stands further out than " .. f.name)
                end
            end
        end
    end
    for id = 1, 35 do check(M.WAIT[id], "a number for ability " .. id) end

    -- ---------------------------------------------------------------- a war begins
    MainMenu.activate("gsWarSide_german")
    menu_campaignButton()
    press("gsWarUnit_wehr")
    press("gsWarStart")
    frames(20)
    check(W.on() and book() and book().earned == 3, "3 points at the start: " .. tostring(book() and book().earned))
    local function points() return (Doc.points()) end
    check(points() == 3 and Doc.answer(player) == 0, "nothing spent")

    -- ---------------------------------------------------------------- learning, by the page's own clicks
    P.tab("doctrine")
    check(menuPage == 6 and P.view == "doctrine" and P.doctrine.shown(), "the DOCTRINE tab")
    buttons = {}
    C.buttons()
    local whole
    for _, b in ipairs(buttons) do if b.label == "gsDoctrine_map" then whole = b end end
    check(whole, "one button over the map")
    local map = Doc.mapOf(player)
    local view = P.doctrine.view
    local function at(name) local n = map.byName[name] return 640 + (n.x - view.x) * view.zoom, 400 + (n.y - view.y) * view.zoom end
    local function click(x, y)
        mx, my = x, y
        down = true
        C.draw()
        down = false
        C.draw()
        return press("gsDoctrine_map")
    end
    check(P.doctrine.waits(), "a star at the tab: there is something to learn")
    click(at("GOOD BOOTS"))
    check(view.pick == map.byName["GOOD BOOTS"], "a click picks a step")
    click(1100, 480)
    check(W.knows("GOOD BOOTS") and points() == 2, "LEARN IT: 1 point")
    click(at("DIG IN"))
    click(1100, 480)
    check(W.knows("DIG IN") and points() == 0, "the next one, 2 points")
    click(at("SMOKE"))
    check(click(1100, 480) == false and not W.knows("SMOKE"), "no points, no step")
    check(not P.doctrine.waits(), "no star without points")
    local ok, why = Doc.learn("SPREAD OUT")
    check(not ok and why == "Not enough points", "SPREAD OUT is reached, and too dear: " .. tostring(why))
    ok, why = Doc.learn("GUN DRILL")
    check(not ok and why == "Not reached yet", "GUN DRILL is far: " .. tostring(why))
    local own = map.branch[180][2] -- (it grows out of FIRST AID KIT)
    player.gsWar.doctrine.earned = 40
    for _, name in ipairs({ "SMOKE", "SPARE MAGAZINES", "PANZERFAUST", "FIELD POST", "FIRST AID KIT" }) do check(Doc.learn(name), "learned: " .. name) end
    own.built = false -- (as if nobody had built it)
    ok, why = Doc.learn(own.name)
    check(not ok and why == "Not built yet" and Doc.state(own) == "open", own.name .. ": " .. tostring(why))
    own.built = true
    check(select(2, Doc.points()) == 1 + 2 + 2 + 1 + 2 + 1 + 2 and Doc.answer(player) == 1, "11 points spent: one American more")
    -- the drag: the map goes with the mouse, and the click at its end picks nothing
    local x0, pick = view.x, view.pick
    mx, my, down = 500, 560, true
    C.draw()
    mx = 600
    C.draw()
    down = false
    C.draw()
    press("gsDoctrine_map")
    check(math.abs(x0 - view.x - 100 / view.zoom) < 0.01 and view.pick == pick, "dragging moves the map: " .. x0 .. " to " .. view.x)
    local zoom = view.zoom
    love.wheelmoved(0, 1)
    check(view.zoom > zoom, "the wheel comes closer")

    -- ---------------------------------------------------------------- giving back
    ok, why = Doc.giveBack("GOOD BOOTS")
    check(not ok and why:find("grows out of it"), "GOOD BOOTS holds others: " .. tostring(why))
    local day, front = player.gsWar.day, player.gsWar.front
    check(Doc.giveBack("PANZERFAUST") and not W.knows("PANZERFAUST") and player.gsWar.day == day + 1 and player.gsWar.front > front, "PANZERFAUST given back, for a day")
    check(select(2, Doc.points()) == 9, "its points are free again")
    check(Doc.learn("PANZERFAUST"), "and learned again")

    -- the first sixteen, for the rest (the newer ones: below, in a war of their own)
    check(Doc.giveBack("FIRST AID KIT") and Doc.giveBack("FIELD POST"), "two given back")
    player.gsWar.doctrine.earned = 60
    local first = { [45] = true, [135] = true, [225] = true, [315] = true }
    for at in pairs(first) do for i = 1, 4 do Doc.learn(map.group[at][i].name) end end
    local n = 0
    for _, k in ipairs(map.nodes) do if k.kind ~= "trait" and W.knows(k.name) then n = n + 1 end end
    check(n == 16 and select(2, Doc.points()) == 29, "16 of them: " .. n .. " for " .. select(2, Doc.points()))
    -- a war from the first day, with the step that is no more: its points are free, and a gun that couldn't jam can again
    player.gsWar.doctrine.has["CLEAN GUNS"], T()[3].weapon.gsJam, T()[3].weapon.jam = true, 8, 0
    check(select(2, Doc.points()) == 29, "CLEAN GUNS costs nothing any more")
    frames(20)
    check(T()[3].weapon.jam == 8 and not T()[3].weapon.gsJam, "his gun jams as it did: " .. tostring(T()[3].weapon.jam))
    player.gsWar.doctrine.has["CLEAN GUNS"] = nil
    for i = 1, 6 do check(T()[i].maxHealth == 120 and T()[i].health == 120 and T()[i].weapon.jam > 0, "GOOD FOOD, and guns that jam: " .. T()[i].maxHealth .. ", " .. tostring(T()[i].weapon.jam)) end
    createAlliedSoldier(T()[6])
    check((T()[6].xp or 0) < 20, "a recruit")
    frames(20)
    check(T()[6].xp == 20 and T()[6].level == 3 and T()[6].promo >= 2 and T()[6].maxHealth == 120, "DRILL: a new man has " .. T()[6].xp .. " XP, level " .. T()[6].level)

    -- tomorrow's missions are the ones that come
    local function kinds(list) local k = {} for i, m in ipairs(list) do k[i] = m.type .. m.level end return table.concat(k, " ") end
    local next3 = kinds(player.gsWar.next)
    P.show("war")
    press("gsWarWait")
    check(kinds(player.gsWar.offers) == next3 and kinds(player.gsWar.next) ~= "" and #player.gsWar.next == 3, "tomorrow's missions are today's: " .. next3)
    for _, m in ipairs(player.gsWar.offers) do check(math.abs(m.map - player.gsWar.front) < 25, "at today's front: " .. m.map .. ", " .. player.gsWar.front) end

    -- ---------------------------------------------------------------- a mission with all of it
    local function start(kind, level, bc)
        P.show("war")
        local war = player.gsWar
        war.offers[1] = W.offer(kind, war)
        war.offers[1].level = level
        war.offers[1].us, war.offers[1].forced = 14, {} -- (the plain 29th)
        press("gsWarTake_1")
        local m = war.mission
        for i = 1, 3 do player.bc[i] = { id = (bc or {})[i] or 1 } end
        press("menu_go")
        frames(3)
        return check(player.gameState == 0, kind .. " starts") and m
    end
    local m = start("breakout", 3)
    check(m.us == 16 and m.base == 14, "28 points spent: 2 Americans more, " .. m.us)
    local foes = 0
    for _, d in ipairs(T()) do if d.faction == "axis" then foes = foes + 1 end end
    check(foes + (m.later or 0) == W.count(m), foes .. " on the field, " .. (m.later or 0) .. " later")
    P.tab = P.tab
    local function lying(name) -- in front of your men: how many, and the nearest and furthest of them
        local n, near, far_, front = 0, 1e9, 0, 0
        for i = 1, 6 do front = math.max(front, T()[i].x) end
        for _, l in ipairs(player.lootables) do if l.name == "loot_" .. name and l.gsYours then n, near, far_ = n + 1, math.min(near, l.x - front), math.max(far_, l.x - front) end end
        return n, near, far_
    end
    local fausts, near, away = lying("panzerFaust")
    check(fausts == 1 and near >= 50 and away <= 200, ("PANZERFAUST: %d, %.0f px in front of them"):format(fausts, near))
    do -- one kind of thing a man: picked up, what he had lies there, and stays; a grenade too
        local d = T()[1]
        applyLoot(d, "frag")
        check(d.lootFrag == 1, "he has the grenade")
        applyLoot(d, "panzerFaust")
        local grenades, life = 0, 0
        for _, l in ipairs(player.lootables) do if l.name == "loot_frag" then grenades, life = grenades + 1, l.life end end
        check(d.lootFaust == 1 and d.lootFrag == 0 and grenades == 1 and life > 900, "the Panzerfaust instead, and the grenade lies there: " .. grenades .. ", " .. tostring(life))
        applyLoot(d, "medKit")
        check(d.medicBag == 1 and d.lootFaust == 0 and lying("panzerFaust") == 2, "the kit instead: the Panzerfaust is back on the ground")
        d.medicBag = 0
    end
    frames(40)
    local d = T()[1]
    check(d.moveBonus == 15 and d.bulkBonus == 50 and d.burstBonus == 0, ("the lasting buff: %s %s"):format(d.moveBonus, d.bulkBonus))
    local flagged = 0
    for _, e in ipairs(T()) do if e.faction == "axis" and (e.flagged or 0) > 500 then flagged = flagged + 1 end end
    check(flagged >= 1 and flagged < foes and m.scouted, "SCOUT REPORT: " .. flagged .. " marked of " .. foes)
    -- SPREAD OUT: the same splinters, with and without; an American takes them whole, and a hit right on him kills as ever
    local knows, off = W.knows, false
    function W.knows(name, ...) return not (off and (name == "SPREAD OUT" or name == "GUN DRILL")) and knows(name, ...) end
    local open, inHouse, saved, hasLos = coveredBuilding, sameBuilding, blastSave, los
    coveredBuilding, sameBuilding, blastSave, los = function() return false end, function() return false end, function() return false end, function() return true end
    local function splinters(man, times)
        local sum = 0
        for _ = 1, times do
            man.health, man.maxHealth, man.dead, man.pinned, man.state = 1000, 1000, 0, 0, "idle"
            exploDamageCheck(man, { x = man.x + 60, y = man.y, tag = "artyExplosion", blastRadius = 40, fragRadius = 100, fragDamage = 100 })
            sum = sum + 1000 - man.health
        end
        man.maxHealth, man.health, man.state, man.pinned = 120, 120, "idle", 0
        return sum / times
    end
    local with = splinters(d, 400)
    off = true
    local without = splinters(d, 400)
    off = false
    check(with > 20 and with / without > 0.42 and with / without < 0.58, ("SPREAD OUT: %.1f health a blast, %.1f without"):format(with, without))
    check((tonumber(d.damageResist) or 0) == 0, "and nothing of it stays on him")
    local yank
    for _, e in ipairs(T()) do if e.faction == "axis" and e.dead ~= 1 then yank = e end end
    local his = splinters(yank, 400)
    check(his > without * 0.85 and his < without * 1.15, ("an American: %.1f"):format(his))
    yank.health, yank.maxHealth = 100, 100
    coveredBuilding, sameBuilding, blastSave, los = open, inHouse, saved, hasLos

    -- GUN DRILL: how many tries a new man needs, in the game's own soldier update
    local function tries()
        local sum, runs = 0, 60
        for _ = 1, runs do
            d.xp, d.weapon.jammed = 0, 1
            for t = 1, 400 do
                d.state, d.stateTimer, d.health, d.dead, d.pinned, d.onFire = "unjam1", 0, 120, 0, 0, 0
                for k = 2, 6 do T()[k].x = d.x + 600 end -- (nobody near to help him)
                frames(1)
                if d.weapon.jammed == 0 then sum = sum + t break end
            end
        end
        d.state = "idle"
        return sum / runs
    end
    local quick = tries()
    off = true
    local slow = tries()
    off = false
    W.knows = knows
    check(quick < 4 and slow > 6 and quick < slow * 0.5, ("GUN DRILL: %.1f tries to clear a jam, %.1f without"):format(quick, slow))
    say(("  a blast costs %.0f health, %.0f without; a jam takes a new man %.1f tries, %.1f without"):format(with, without, quick, slow))

    -- the actions, through the buttons at the bottom right
    showFaces = 1
    local Bar = P.doctrine.bar
    local names = {}
    for i, a in ipairs(Bar.actions()) do names[a.name] = i end
    check(names["DIG IN"] and names["SMOKE"] and names["RAPID FIRE"] and names["GET UP!"] and names["BANDAGES"] and names["RUNNER"] and #Bar.actions() == 6, "six actions: " .. #Bar.actions())
    local function buttonAt(label) for _, b in ipairs(buttons) do if b.label == label then return b end end end
    local function hit(label) -- as a click does: every button under the mouse
        local b = buttonAt(label)
        if not check(b, "a button " .. label) then return end
        mx, my = b.X - player.screenx + 5, b.Y - player.screeny + 5
        buttons = {}
        buttonEngine(0.06)
        local list = {}
        for i, k in ipairs(buttons) do list[i] = k end
        for _, k in ipairs(list) do k.click(k.label) end
        buttonEngine(0.06)
    end
    local function use(name)
        mx, my = 300, 300
        buttonEngine(0.06)
        if not Bar.open then hit("gsDoctrineOpen") end
        check(Bar.open and G.abilityRow() == 1000, "the page is turned, the abilities are off the screen")
        buttonEngine(0.06)
        local before = m.used[name] or 0
        hit("gsDoctrineAct" .. names[name])
        return (m.used[name] or 0) > before
    end
    local function alive() for i = 1, 6 do local s = T()[i] s.dead, s.health, s.x, s.y = 0, s.maxHealth, 1500 + i * 5, 150 + i * 60 s.targetx, s.targety = s.x, s.y end end
    alive()
    local scrapes = 0
    check(not Bar.open and G.abilityRow() == 1 and not buttonAt("gsDoctrineAct1"), "the first page: the abilities, one place further left for the swords")
    check(use("DIG IN") and Bar.open, "DIG IN, and the page stays")
    mx, my = buttonAt("gsDoctrineAct" .. names["DIG IN"]).X - player.screenx + 5, 690
    buttons = {}
    buttonEngine(0.06)
    local dug = buttonAt("gsDoctrineAct" .. names["DIG IN"])
    check(dug.mouseOverText == "Dig In" and G.tips["Dig In"] == true, "its words when it is used up, red as an ability's: " .. tostring(dug.mouseOverText))
    mx = buttonAt("gsDoctrineAct" .. names["SMOKE"]).X - player.screenx + 5
    buttons = {}
    buttonEngine(0.06)
    local smoke = buttonAt("gsDoctrineAct" .. names["SMOKE"])
    check(smoke.mouseOverText == "Smoke" and G.tips["Smoke"] == false, "and when it isn't: " .. tostring(smoke.mouseOverText))
    for _, o in ipairs(player.deco) do if o.name == "shellScrape" then scrapes = scrapes + 1 end end
    check(scrapes == 6, "six foxholes: " .. scrapes)
    check(underCover(T()[1]), "a man in his has cover")
    check(not use("DIG IN") and Doc.left(map.byName["DIG IN"]) == 0, "once a mission")
    Bar.open = false
    local smoke = #player.losBlockers
    check(use("SMOKE") and #player.losBlockers == smoke + 5, "SMOKE: " .. #player.losBlockers - smoke)
    check(use("SMOKE") and not use("SMOKE"), "twice")
    Bar.open = false
    check(use("RAPID FIRE"), "RAPID FIRE")
    buffUpdate()
    check(T()[1].bulkBonus == 75 and T()[1].burstBonus == 50, "faster: " .. T()[1].bulkBonus .. ", " .. T()[1].burstBonus)
    player.missionTime = player.missionTime + 21
    frames(40)
    buffUpdate()
    check(T()[1].bulkBonus == 50 and T()[1].burstBonus == 0, "20 seconds later as before: " .. T()[1].bulkBonus)
    alive()
    check(not use("GET UP!"), "GET UP! isn't spent when nobody is pinned")
    Bar.open = false
    T()[2].pinned, T()[2].state = 1, "pinned"
    check(use("GET UP!") and T()[2].pinned == 0 and T()[2].state ~= "pinned", "GET UP!")
    alive()
    check(not use("BANDAGES"), "nor BANDAGES when nobody is hurt")
    Bar.open = false
    T()[3].health = 30
    check(use("BANDAGES") and T()[3].health >= 78, "BANDAGES: " .. T()[3].health)
    alive()
    mousePrompt = 0
    use("RUNNER")
    check(mousePrompt == 9 and not m.used["RUNNER"], "RUNNER asks for a spot")
    -- (what the game's click does with that prompt: main.lua ~4676)
    local man = T()[convertedId(mousePrompter)]
    man.callID, man.callx, man.cally, mousePrompt = 3, 2600, 300, 0
    local shells = 0
    frames(1)
    for _, a in ipairs(player.delayedAction) do if a.action == "alliedArtyFire" then shells = shells + 1 end end
    check(shells >= 5 and m.used["RUNNER"] == 1 and man.callID == 0, "the barrage comes: " .. shells .. " shells, and counts")
    Bar.open = false
    check(#Bar.actions() == 6 and not use("RUNNER") and mousePrompt == 0, "once")
    Bar.open = false

    -- a battle left half way: what was used stays used
    check(ProfileStore.save(SLOT, player), "saved in the middle of it")
    player = ProfileStore.load(SLOT)
    m = W.mission()
    check(m and m.used["DIG IN"] == 1 and W.knows("DIG IN") and Doc.left(map.byName["GET UP!"]) == 2, "loaded: the same")
    showFaces = 1

    -- ---------------------------------------------------------------- the numbers
    local function ability(slot, id, rarity) player.skill[slot] = { id = id, name = "x", rarity = rarity or 1, use = 0, timer = 0 } return player.skill[slot] end
    for i = 1, 12 do player.skill[i] = { id = 0, name = "", rarity = 0, use = 0, timer = 0 } end
    local tiger, storch, flank, ready = ability(1, 33), ability(2, 8), ability(3, 11, 5), ability(4, 7)
    frames(2)
    check(tiger.gsReady and not tiger.gsWait, "a new one is ready")
    check(N.number(tiger) == 8 and N.number(storch) == 2 and N.number(flank) == 3, ("QUICK ORDERS and tiers: %d %d %d"):format(N.number(tiger), N.number(storch), N.number(flank)))
    alive()
    performPlayerSkill33(1)
    check(tiger.timer == 1800, "the game starts its clock")
    storch.timer, flank.timer = 1800, 1560
    frames(1)
    check(tiger.gsWait == 8 and storch.gsWait == 2 and flank.gsWait == 3 and tiger.timer == 8 * N.STEP, "and it becomes a number: " .. tostring(tiger.gsWait))
    alive()
    frames(300)
    check(tiger.gsWait == 8 and tiger.timer == 8 * N.STEP, "a battle's seconds take nothing off: " .. tiger.timer)
    local vehicles = #player.deployedVehicles
    performPlayerSkill33(1)
    check(#player.deployedVehicles == vehicles, "it can't be called again")
    check(G.waitWords(tiger) == "BACK IN 8" and G.waitWords(ready) == nil, "the briefing's words: " .. tostring(G.waitWords(tiger)))
    mx, my = 300, 300
    buttons = {}
    buttonEngine(0.06)
    local tip = buttonAt("playerSkill_1")
    check(tip and tip.mouseOverText:find("Back in 8", 1, true), "and under the mouse: " .. tostring(tip and tip.mouseOverText))
    -- won: HARD
    local before = book().earned
    for i = 1, 6 do T()[i].x, T()[i].targetx = player.endLine + 50, player.endLine + 50 end
    for _ = 1, 400 do frames(1) if player.gameState ~= 0 then break end end
    check(player.gameState == 1 and menuPage == 4, "won, page " .. menuPage)
    check(tiger.gsWait == 5 and not storch.gsWait and storch.timer <= 0 and not flank.gsWait, "a HARD win takes 3 off: " .. tostring(tiger.gsWait))
    check(book().earned == math.min(before + 3, Doc.most(player.gsWar)) or before >= Doc.most(player.gsWar), "3 points: " .. before .. " to " .. book().earned)
    menu_backButton()
    frames(20)
    -- lost
    book().earned = 30
    menu_campaignButton()
    m = start("breakout", 4)
    for i = 1, 6 do T()[i].x, T()[i].targetx = 100, 100 end
    for _ = 1, 400 do frames(1) if player.gameState ~= 0 then break end end
    check(player.gameState == 1 and menuPage == 5, "lost, page " .. menuPage)
    check(tiger.gsWait == 4 and book().earned == 30, "a lost one takes 1 off and pays nothing: " .. tostring(tiger.gsWait))
    check(W.knows("DIG IN"), "and nothing learned is lost")
    menu_backButton()
    frames(20)
    -- a clock from before 0.25: the same share of the way
    local old = ability(5, 33)
    old.timer = 900
    frames(1)
    check(old.gsWait == 4, "half a clock is half the number: " .. tostring(old.gsWait))
    local sent = ability(6, 33) -- (over the network: whole STEPs)
    sent.timer = 3 * N.STEP
    frames(1)
    check(sent.gsWait == 3, "a number that was sent stays one: " .. tostring(sent.gsWait))

    -- ---------------------------------------------------------------- the save, other wars, a war from before
    menu_campaignButton()
    P.show("units")
    press("gsWarUnit_ss")
    press("gsWarStart")
    frames(20)
    check(points() == 3 and not W.knows("DIG IN") and T()[1].maxHealth >= 140 and T()[1].maxHealth < 160, "the SS have a book of their own, health " .. T()[1].maxHealth)
    check(P.doctrine.open() == nil and P.doctrine.view.unit == "ss", "and a map")
    P.show("units")
    press("gsWarUnit_wehr")
    press("gsWarStart")
    check(W.knows("DIG IN") and select(2, Doc.points()) == 29, "back with the Wehrmacht: all still learned")
    check(ProfileStore.save(SLOT, player), "saved")
    player = ProfileStore.load(SLOT)
    frames(20)
    check(W.knows("BIG PLANS") and T()[1].maxHealth == 120, "and loaded, health " .. T()[1].maxHealth)
    -- a step given back takes its health along
    menu_campaignButton()
    check(Doc.giveBack("GOOD FOOD"), "GOOD FOOD given back")
    check(T()[1].maxHealth == 100, "and its health: " .. T()[1].maxHealth)
    player.gsWar.doctrine, player.gsWar.day = nil, 6
    frames(20)
    check(book().earned == 13 and T()[1].weapon.jam ~= 0, "a war from before, on day 6: 13 points, " .. tostring(book().earned))
    player.gsWar.day = 41
    local rank = player.rank
    player.rank = 1
    check(Doc.most(player.gsWar, 1) == 52 and Doc.most(player.gsWar, 5) == 64, "day 41: 52 at most, 64 with the fifth rank")
    Doc.book(player).earned = 51
    Doc.paid(player, 4, true)
    check(book().earned == 52, "and no more than that: " .. book().earned)
    for _, u in ipairs(W.UNITS) do check(Doc.whole(Doc.map(u.id)) == 188, u.id .. ": all that can be learned costs " .. Doc.whole(Doc.map(u.id))) end
    check(Doc.most({ day = 1 }, 1) == 40 and Doc.most({ day = 366 }, 13) == 185 and Doc.most({ day = 366 }, 9) == 173 and Doc.most({ day = 2000 }, 13) == 188,
        "a year as a general is almost the whole map, " .. Doc.most({ day = 366 }, 13))
    -- a war that stood at the old limit gets what it lost, once; one that didn't, nothing
    player.rank = 6
    player.gsWar.day, book().earned, book().raised = 107, 50, nil
    check(Doc.book(player).earned == 86 and Doc.most(player.gsWar, 6) == 86, "day 107, 50 points, sixth rank: now " .. book().earned)
    book().earned = 60
    check(Doc.book(player).earned == 60, "once only")
    book().earned, book().raised = 30, nil
    check(Doc.book(player).earned == 30, "30 on day 107 stay 30")
    local pays = Doc.points
    Doc.points = function() return 0, 184 end
    check(Doc.answer(player) == 10, "all of it spent: 10 Americans more, " .. Doc.answer(player))
    Doc.points = pays
    player.rank, player.gsWar.day = rank, 41
    player.gsWar.over = true
    check(W.again() and book().earned == 7 and next(book().has) == nil, "a new war after 40 days: 3 and 4 more, " .. tostring(book().earned))

    -- ---------------------------------------------------------------- co-op: the book is there between battles; the numbers work
    local CO = G.coopWar
    local p = player
    Doc.learn("GOOD BOOTS")
    local plainOpen = G.coopProfileOpen
    G.coopProfileOpen = function() return "campaign" end
    local realCoop = rawget(_G, "mnbCoop")
    mnbCoop = { campaign = { guest = true } } -- (an open co-op career without the mod doesn't exist: script_doctrineCoop.lua asks it twice a second)
    check(W.knows("GOOD BOOTS") and #Bar.actions() == 0, "in co-op, between battles: learned still, no buttons")
    p.skill[1] = { id = 33, name = "x", rarity = 1, use = 0, timer = 0 }
    frames(1)
    p.skill[1].timer = 1800
    frames(1)
    check(p.skill[1].gsWait == 9, "the numbers don't: " .. tostring(p.skill[1].gsWait))
    before = book().earned
    CO.result(p, "breakout", true, 4)
    check(p.skill[1].gsWait == 5 and book().earned == before + 4, "a VERY HARD one won: " .. tostring(p.skill[1].gsWait) .. ", " .. book().earned)
    CO.result(p, "breakout", true)
    check(p.skill[1].gsWait == 3, "an older co-op doesn't say how hard: NORMAL, " .. tostring(p.skill[1].gsWait))
    G.coopProfileOpen, mnbCoop = plainOpen, realCoop

    -- ---------------------------------------------------------------- PANZERFAUST for men who all bring one anyway
    menuPage, player.gameState = 6, 1
    P.show("units")
    press("gsWarUnit_volks")
    press("gsWarStart")
    frames(20)
    local function carried(kind)
        if not start(kind, 2) then return 0 end
        local sum, most = 0, 0
        for i = 1, 6 do sum, most = sum + (T()[i].lootFaust or 0), math.max(most, T()[i].lootFaust or 0) end
        for _, l in ipairs(player.lootables) do if l.name == "loot_panzerFaust" and l.gsYours then sum = sum + 1 end end -- (and on the ground)
        player.gsWar.mission, player.gameState, player.ui_gameStarted = nil, 1, 0
        menuPage = 6
        return sum, most
    end
    check(carried("breakout") == 6, "the Volkssturm without it: 6")
    book().earned = 10
    check(Doc.learn("SPARE MAGAZINES") and Doc.learn("PANZERFAUST"), "learned")
    for _ = 1, 2 do -- (they don't pile up from one mission to the next)
        local sum, most = carried("breakout")
        check(sum == 7 and most == 1, "with it 7, one of them on the ground: " .. sum .. ", " .. most)
    end

    -- ---------------------------------------------------------------- the newer sixteen, in a war of the Volksgrenadiers
    menuPage, player.gameState = 6, 1
    P.show("units")
    press("gsWarUnit_vg")
    press("gsWarStart")
    frames(20)
    book().earned = 100
    map = Doc.mapOf(player)
    check(Doc.pays(player, 2, true) == 2 and Doc.pays(player, 4, true) == 4 and Doc.pays(player, 4, false) == 0, "what a mission pays")
    local saves = T()[1].maxSave
    for _, at in ipairs({ 0, 90, 180, 270 }) do for i = 1, 4 do check(Doc.learn(map.group[at][i].name), "learned: " .. map.group[at][i].name) end end
    check(select(2, Doc.points()) == 31, "the sixteen: " .. select(2, Doc.points()) .. " points")
    check(Doc.pays(player, 2, true) == 2 and Doc.pays(player, 3, true) == 4 and Doc.pays(player, 4, true) == 5 and Doc.pays(player, 1, false) == 1, "LESSONS LEARNED, VOLUNTEERS")
    check(T()[1].maxSave == saves + 1, "LUCKY CHARM: " .. saves .. " to " .. T()[1].maxSave)
    check(Doc.giveBack("LUCKY CHARM") and T()[1].maxSave == saves, "given back: " .. T()[1].maxSave)
    check(Doc.learn("LUCKY CHARM"), "and learned again")
    for i, spec in ipairs({ "officer", "medic", "gunner", "rifle", "light", "rifle" }) do T()[i].spec, T()[i].lootFrag, T()[i].medicBag = spec, 0, 0 end
    m = start("breakout", 3)
    local function having(field) local n = 0 for i = 1, 6 do if (T()[i][field] or 0) > 0 then n = n + 1 end end return n end
    check(having("lootFrag") == 0 and lying("frag") == 3, "STICK GRENADES on the ground: " .. lying("frag"))
    check(having("medicBag") == 0 and lying("medKit") == 1, "FIRST AID KIT on the ground: " .. lying("medKit"))
    local closest = 1e9
    for i, a in ipairs(player.lootables) do for j = 1, i - 1 do local o = player.lootables[j] if a.gsYours and o.gsYours then closest = math.min(closest, math.sqrt((a.x - o.x) ^ 2 + (a.y - o.y) ^ 2)) end end end
    check(closest >= 50, "none lies on another: " .. math.floor(closest) .. " px")
    check(T()[1].save == saves + 1 and T()[1].maxSave == saves + 1, "his saves are full: " .. T()[1].save)
    local gift
    for _, l in ipairs(player.lootables) do if l.life and l.life > 900 and math.abs(l.x - T()[1].x) < 250 then gift = l end end
    check(gift and ("ration loveLetter binos medal panzerChocolate"):find(gift.name:sub(6)), "FIELD POST: " .. tostring(gift and gift.name))
    do -- HARD LESSON: after a lost mission each of them stands in a hole of his own; after one that was won, or without the step, none
        local plainKnows, plainLast, plainAir = W.knows, player.gsWar.last, m.air
        local knows
        function W.knows(name, ...) return name == "HARD LESSON" and knows or name ~= "HARD LESSON" and name ~= "FIELD POST" and name ~= "PANZERFAUST" and name ~= "STICK GRENADES" and name ~= "FIRST AID KIT" and plainKnows(name, ...) end
        local function holes() local n = 0 for _, d in ipairs(player.deco) do if d.name == "shellScrape" then n = n + 1 end end return n end
        local before = holes()
        knows, player.gsWar.last = true, { won = true, front = 20 }
        Doc.start(m)
        check(holes() == before, "won: no holes")
        knows, player.gsWar.last = false, { won = false, front = 20 }
        Doc.start(m)
        check(holes() == before, "lost, without the step: none")
        knows, m.air = true, {}
        Doc.start(m)
        check(holes() == before and m.digs, "still in the air: not yet")
        m.air = nil
        Doc.second(m)
        check(holes() == before + 6 and not m.digs, "HARD LESSON: " .. holes() - before .. " holes")
        local inside = 0
        for i = 1, 6 do if G.doctrineKit.inTrench(T()[i]) then inside = inside + 1 end end
        check(inside == 6, "and all six are in them: " .. inside)
        Doc.second(m)
        check(holes() == before + 6, "once")
        W.knows, player.gsWar.last, m.air = plainKnows, plainLast, plainAir
        for i = #player.groundType, 1, -1 do local f = player.groundType[i] if f.name == "dirt" and f.cover == 40 and f.width == 47 then table.remove(player.groundType, i) end end -- (what follows is about men in the open)
    end
    -- nobody else on the field from here on: these are about our six
    for i = #T(), 1, -1 do if T()[i].faction == "axis" then T()[i].x = 9000 T()[i].targetx = 9000 T()[i].detectRange = 0 end end
    local function place() for i = 1, 6 do local s = T()[i] s.dead, s.health, s.state, s.pinned, s.x, s.y = 0, s.maxHealth, "idle", 0, i == 6 and 1500 or 500 + i * 20, 200 + i * 40 s.targetx, s.targety = s.x, s.y end end
    place()
    frames(40)
    local function bonus(i, k) for _, b in ipairs(T()[i].buff) do if b.buffType == "gsDoctrine" then return b[k] end end return 0 end
    check(bonus(2, "healBonus") == 100 and bonus(3, "healBonus") == 0, "GOOD MEDIC")
    check(bonus(1, "skillBonus") == 0 and bonus(3, "skillBonus") == 33 and bonus(6, "skillBonus") == 0, "SQUAD LEADER: those near him, not himself, not the one far away")
    buffUpdate()
    check(T()[3].skillBonus == 33, "and the game counts it: " .. tostring(T()[3].skillBonus))
    -- cover
    local plainKnows, without = W.knows, false
    function W.knows(...) return not without and plainKnows(...) end
    local function saved100(man, shooter)
        local ground, n = player.groundType, 0
        player.groundType = { { name = "sand", x = man.x - 25, y = man.y - 25, width = 50, length = 50, cover = 50, radius = 0, midpoint = 0, cheeseID = 1 } }
        for _ = 1, 4000 do if savedByCover(man, shooter) then n = n + 1 end end
        player.groundType = ground
        return n / 40
    end
    local yank2 = { faction = "axis", playerControlled = 0, penetration = 0, spec = "", x = 600, y = 300 }
    local low, cores = saved100(T()[3], yank2), saved100(yank2, T()[3])
    without = true
    local plain1, plain2 = saved100(T()[3], yank2), saved100(yank2, T()[3])
    without = false
    check(math.abs(low - plain1 - 15) < 4, ("KEEP LOW: cover saves %.0f of 100, %.0f without"):format(low, plain1))
    check(math.abs(plain2 - cores - 20) < 4, ("STEEL CORES: %.0f of 100, %.0f without"):format(cores, plain2))
    check(yank2.penetration == 0 and T()[3].penetration == 0, "and nothing of it stays on them")
    -- reloading
    local function reload()
        local s = T()[4]
        s.weapon.ammo, s.state, s.stateTimer, s.reloadStep, s.pinned = 0, "reload1", 0.5, 1, 0
        for t = 1, 600 do frames(1) if s.weapon.ammo > 0 then return t / 30 end end
        return 99
    end
    local fast = reload()
    without = true
    local slowly = reload()
    without = false
    check(slowly > 3 and slowly < 12 and fast / slowly > 0.4 and fast / slowly < 0.62, ("FRESH CLIP: %.1f seconds, %.1f without"):format(fast, slowly))
    say(("  cover saves %.0f of 100 (%.0f), an American %.0f (%.0f); a reload %.1f s (%.1f)"):format(low, plain1, cores, plain2, fast, slowly))
    do -- the fifth step of every group (2026-12-27)
        local had = {}
        for _, at in ipairs({ 0, 90, 180, 270, 45, 135, 225, 315 }) do
            for i = 1, 5 do
                local n = map.group[at][i]
                if Doc.state(n) ~= "on" then player.gsWar.doctrine.has[n.name] = true had[#had + 1] = n.name end -- (no learning in a battle)
            end
        end
        place()
        local a = T()[2]
        -- DROP AND ROLL
        local seconds, first = 0, 0
        for _ = 1, 300 do
            a.onFire, a.health = 1, a.maxHealth
            local n = 0
            repeat n = n + 1 Doc.second(m) until a.onFire == 0 or n >= 100
            seconds, first = seconds + n, first + (n == 1 and 1 or 0)
        end
        check(seconds / 300 > 2.4 and seconds / 300 < 3.7 and first / 300 > 0.24 and first / 300 < 0.43,
            ("DROP AND ROLL: out after %.1f seconds on average, %.0f%% in the first"):format(seconds / 300, first / 3))
        -- FULL CANTEENS
        a.health = a.maxHealth - 20
        a.gsHealth, a.gsCalm = nil, 0
        for _ = 1, 4 do Doc.second(m) end
        check(a.health == a.maxHealth - 20, "FULL CANTEENS: nothing for 4 seconds, " .. a.health)
        for _ = 1, 4 do Doc.second(m) end
        check(a.health > a.maxHealth - 20, "then he gets better: " .. a.health .. " of " .. a.maxHealth)
        -- NIGHT EYES, BATTLE HARDENED
        local was, theirs = player.bcModAlliesDetect, player.bcModAxisDetect
        player.bcModAlliesDetect, player.bcModAxisDetect = -50, -50
        local yank = { faction = "axis", detectRange = 600 }
        check(bcDetectBonus(a) == 0 and bcDetectBonus(yank) == -300, "NIGHT EYES: yours " .. bcDetectBonus(a) .. ", theirs " .. bcDetectBonus(yank))
        player.bcModAlliesDetect, player.bcModAxisDetect = was, theirs
        local xp = a.xp
        giveXp(a, 4)
        check(math.abs(a.xp - xp - 5) < 0.01, "BATTLE HARDENED: 4 XP is " .. (a.xp - xp))
        -- IRON NERVES
        Doc.second(m)
        check(bonus(2, "pinResist") >= 40, "IRON NERVES: " .. tostring(bonus(2, "pinResist")))
        -- LISTENING POST
        createAxis = nil
        local foe
        for _, d in ipairs(T()) do if d.faction == "axis" and d.dead ~= 1 then foe = d break end end
        if not foe then spawnAxisTroops(a.x + 300, a.y, "") foe = T()[#T()] end
        foe.x, foe.y, foe.health, foe.dead, foe.flagged = a.x + 300, a.y, 100, 0, 0
        Doc.second(m)
        check(foe.flagged > 0, "LISTENING POST: marked, " .. tostring(foe.flagged))
        -- STEADY HANDS
        foe.x, foe.y = 1400, 300
        local s = T()[3]
        s.state, s.fragx, s.fragy, s.gsSteady = "bazooka1", 1500, 300, nil
        local vehicles = player.deployedVehicles
        player.deployedVehicles = {}
        Doc.steady()
        check(math.abs(s.fragx - 1430) < 1, "STEADY HANDS: from 1500 to " .. s.fragx .. " for a man at 1400")
        Doc.steady()
        check(math.abs(s.fragx - 1430) < 1, "once a shot")
        s.state = "idle"
        player.deployedVehicles = vehicles
        foe.x, foe.targetx, foe.detectRange = 9000, 9000, 0
        -- BIG PLANS
        local mission = { }
        local two = Doc.plans(mission)
        check(two and #two == 2 and two[1] ~= two[2] and mission.plan == two[1], "BIG PLANS: two offered")
        for _, id in ipairs(two) do for i = 1, 3 do check(player.bc[i].id ~= id, "not one that is on already: " .. id) end end
        local real = germanSide.war.mission
        germanSide.war.mission = function() return mission end
        local off
        for _, id in ipairs(Doc.PLANS) do if id ~= two[1] and id ~= two[2] then off = id end end
        local on = false
        for i = 1, 3 do if player.bc[i].id == off then on = true end end
        check(checkBc(two[1]) and (on or not checkBc(off)), "the chosen one is on, no other")
        mission.plan = two[2]
        check(checkBc(two[2]), "the other once picked")
        germanSide.war.mission = real
        for i = #had, 1, -1 do player.gsWar.doctrine.has[had[i]] = nil end
        for _, at in ipairs({ 0, 90, 180, 270 }) do for i = 1, 4 do player.gsWar.doctrine.has[map.group[at][i].name] = true end end
        place()
    end
    -- a man who is down: a minute without bleeding, then as ever; and on his feet again with the kit
    place()
    local fallen = T()[5]
    T()[2].spec = "rifle" -- (no medic in it)
    fallen.health, fallen.state, fallen.noBleed = 8, "dead", 0
    frames(45)
    check(fallen.noBleed == 1 and fallen.gsTied > player.missionTime, "TOURNIQUETS")
    frames(30 * 50)
    check(fallen.health == 8, "50 seconds later: " .. fallen.health)
    frames(30 * 15)
    check(fallen.noBleed == 0 and fallen.gsTied == 0, "after the minute he bleeds")
    fallen.health = 8
    fallen.health = fallen.health + classicMedKitAmount(T()[4], fallen) -- (the game's click with a kit: urb_engine.lua ~3720)
    frames(60)
    check(fallen.state ~= "dead" and fallen.health > 10 and not fallen.gsTied, "the kit gets him up: " .. tostring(fallen.state) .. ", " .. fallen.health)
    T()[2].spec = "medic"
    -- the dead
    local before2 = #player.lootables
    local dead = {}
    for _, e in ipairs(T()) do if e.faction == "axis" then e.dead, e.health = 1, -50 dead[#dead + 1] = e end end
    for _ = 1, 40 do for _, e in ipairs(dead) do e.gsPockets = nil end Doc.second(m) end
    local found, bodies = #player.lootables - before2, 40 * #dead
    check(found > bodies * 0.13 and found < bodies * 0.28, "FULL POCKETS: " .. found .. " of " .. bodies)
    Doc.second(m)
    check(#player.lootables - before2 == found, "each only once")
    -- the actions, each once more
    place()
    names = {}
    Bar.open, showFaces = false, 1
    for i, a in ipairs(Bar.actions()) do names[a.name] = i end
    check(names["BARBED WIRE"] and names["SCHNAPPS"] and #Bar.actions() == 2 and Doc.left(map.byName["SCHNAPPS"]) == 3, "two actions, ONE MORE TIME: " .. Doc.left(map.byName["SCHNAPPS"]))
    for i = 1, 6 do T()[i].morale = T()[i].maxMorale end
    check(not use("SCHNAPPS"), "nobody needs it: not spent")
    Bar.open = false
    for i = 1, 6 do T()[i].morale = 35 end
    check(use("SCHNAPPS") and T()[1].morale == T()[1].maxMorale and T()[6].morale == T()[6].maxMorale, "SCHNAPPS: " .. T()[6].morale)
    local function wires() local n = 0 for _, p in ipairs(player.placeables) do if p.name == "entanglement" and math.abs(p.x - 1800) < 1 then n = n + 1 end end return n end
    mousePrompt = 0
    use("BARBED WIRE")
    check(mousePrompt == 9 and Doc.aiming() == "BARBED WIRE" and not m.used["BARBED WIRE"], "BARBED WIRE asks for a spot")
    local caller = T()[convertedId(mousePrompter)]
    caller.callID, caller.callx, caller.cally, mousePrompt = 3, 1800, 40, 0
    frames(1)
    check(wires() == 3 and m.used["BARBED WIRE"] == 1 and caller.callID == 0 and not Doc.aiming(), "three pieces where he clicked: " .. wires())
    -- lost: 1 point
    before = book().earned
    for i = 1, 6 do T()[i].x, T()[i].targetx = 100, 100 end
    for _ = 1, 400 do frames(1) if player.gameState ~= 0 then break end end
    check(player.gameState == 1 and book().earned == math.max(before, math.min(Doc.most(player.gsWar), before + 1)), "lost, " .. before .. " to " .. book().earned)
    book().earned = 35
    Doc.paid(player, 3, false)
    check(book().earned == 36, "a point for a lost one: " .. book().earned)
    W.knows = plainKnows

    -- ---------------------------------------------------------------- co-op, one war with whatever unit: each has its own points
    do
        local p = { gameType = 0, gsCampaign = "german", gsUnit = "wehr", rank = 5, gsWar = { day = 18, front = 10 } }
        local function as(unit) p.gsUnit = unit local left, spent, earned = Doc.points(p) return left, spent, earned end
        p.gsWar.doctrine = { earned = 20, has = { ["DRILL"] = true }, raised = true }
        as("wehr")
        local left, spent, earned = as("fj")
        check(earned == M.START and spent == 0 and left == M.START, "another unit begins with its own " .. M.START .. ": " .. earned)
        local got = Doc.paid(p, 2, true)
        check(got == M.PAY[2] and select(3, as("fj")) == M.START + got and select(3, as("wehr")) == 20, "a mission pays the unit that fought it")
        check(select(2, as("wehr")) == 1 and select(3, as("fj")) == M.START + got, "and both keep theirs, there and back")
        -- a career from before: 59 for everybody, 26 points of steps with the one, a single step with the other
        local has, n = {}, 0
        for _, k in ipairs(Doc.map("wehr").nodes) do if k.kind ~= "trait" and n < 26 then has[k.name], n = true, n + k.cost end end
        p.gsWar.doctrine = { earned = 59, unit = "fj", has = { ["DRILL"] = true }, raised = true, kept = { wehr = has } }
        check(select(3, as("fj")) == M.START and select(3, as("wehr")) == 59 and select(2, as("wehr")) == n, "an older career: the unit with the most steps goes on with the 59")
        check(select(3, as("ss")) == M.START, "one never played begins")
        p.gsWar.doctrine = { earned = 59, unit = "fj", has = has, raised = true, kept = { wehr = { ["DRILL"] = true } } }
        check(select(3, as("fj")) == 59 and select(3, as("wehr")) == M.START and select(2, as("wehr")) == 1, "whichever that is, and nobody loses a step")
        p.gsWar.doctrine = { earned = 43, unit = "fj", has = has, raised = true }
        check(select(3, as("fj")) == 43, "a war of one unit alone is as it was")
    end

    -- ---------------------------------------------------------------- the American campaign keeps its clocks
    menuPage = 1
    MainMenu.activate("gsWarSide_us")
    frames(2)
    check(not W.on(), "the American campaign")
    player.skill[1] = { id = 33, name = "x", rarity = 1, use = 0, timer = 1800 }
    frames(2)
    check(player.skill[1].timer == 1800 and not player.skill[1].gsWait and G.waitWords(player.skill[1]) == nil, "its clock runs as the game's")

    say(string.format("doctrineGame: %d passed, %d failed", passes, fails))
    os.exit(fails == 0 and 0 or 1)
end
