-- germanSide: the longer the war, the more they bring (script_warForces.lua, script_warLong.lua, plans/long-war.md) in the REAL
-- game, headless.
--   lovec tests/warLongGame                       (SEED=n for another run)
--   HARD=1 DAY=40 KIND=counter LEVEL=3 N=10 lovec tests/warLongGame    only how hard a mission of that day is, nobody giving orders
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/warLongGame$", "")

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
    assert(loadstring(H.readFile(H.VANILLA .. "/main.lua"), "@main.lua"))()
    for k, v in pairs(_G) do
        if type(k) == "string" and k:match("^steam") and type(v) == "function" then _G[k] = function() end end
    end
    for name in H.readFile(BASE .. "qm.toml"):gmatch('require%("includes/mods/germanSide/(%w+)"%)') do
        assert(loadfile(BASE .. "script_" .. name .. ".lua"), "script_" .. name)()
    end
    love.load()
    local G = germanSide
    local W, P = G.war, G.warPages
    local C = require("includes/campaignBriefing")
    G.makeGunPictures = function() return true end
    W.HARDER = 0
    local function frames(n) for _ = 1, n do love.update(1 / 30) end end
    local function press(id) P.since = -10 return C.activate(id) end
    menuPage, player.gameState = 1, 1
    frames(2)
    menu_campaignButton()
    menuPage = 1
    frames(1)
    MainMenu.activate("gsWarSide_german")

    -- a mission begun: of that day, forced or by its own dice
    local function begin(unit, kind, level, day, forced)
        if player.gameState == 0 then player.gameState = 1 end
        clearNPCs() -- (as after a mission)
        for i = 1, 6 do local d = player.deployedTroops[i] d.lootFaust, d.dead, d.health, d.retreating = 0, 0, d.maxHealth, 0 end
        player.delayedAction, player.topParticles = {}, {}
        menuPage = 6
        P.show("units")
        press("gsWarUnit_" .. unit)
        press("gsWarStart")
        local war = player.gsWar
        war.front, war.mission, player.ui_gameStarted = 60, nil, 0
        war.offers = { W.offer(kind, { front = 60, day = day }), W.offer("breakout", war), W.offer("counter", war) }
        local m = war.offers[1]
        m.level, m.day, m.forced = level, day, forced
        local shown = W.answered(m).us
        press("gsWarTake_1")
        bcReset()
        for i, id in ipairs({ 10, 21, 22 }) do player.bc[i] = { id = id } end
        press("menu_go")
        assert(player.gameState == 0, "no battle")
        for i = #player.deployedVehicles, 1, -1 do -- (the map's own guns)
            if player.deployedVehicles[i].faction == "axis" then table.remove(player.deployedVehicles, i) end
        end
        return m, shown
    end
    local function count(fn) local n = 0 for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" and d.dead ~= 1 and d.health > 0 and fn(d) then n = n + 1 end end return n end
    local function tagged(tag) return count(function(d) return d.tag == tag end) end
    local function any() return true end

    if os.getenv("HARD") then
        local day, kind, level, N = tonumber(os.getenv("DAY")) or 1, os.getenv("KIND") or "counter", tonumber(os.getenv("LEVEL")) or 3, tonumber(os.getenv("N")) or 8
        local lost, theirs, whole, start = 0, 0, 0, 0
        for k = 1, N do
            love.math.setRandomSeed(seed * 100 + k)
            math.randomseed(seed * 100 + k)
            local m = begin("wehr", kind, level, day)
            player.gsWar.day = day
            start = start + count(any)
            local far = 0 -- (your men and your friends in the open, the Americans come in groups of four, a group every 20 seconds)
            for _, d in ipairs(player.deployedTroops) do
                if d.faction == "allied" then d.x, d.targetx = 2500 + randNbr(80), 2500
                elseif d.faction == "axis" then far = far + 1 d.x = 3500 + math.floor((far - 1) / 4) * 350 + randNbr(100) d.targetx = d.x end
            end
            for s = 1, 170 do
                if s % 6 == 0 then
                    for _, d in ipairs(player.deployedTroops) do
                        if d.faction == "axis" and d.pinned == 0 and d.dead ~= 1 and d.x > 3100 and not d.gsGuardX then d.targetx = d.x - 110 end
                    end
                end
                frames(30)
                if player.gameState ~= 0 then break end
            end
            local gone = 0
            for i = 1, 6 do if player.deployedTroops[i].dead == 1 or player.deployedTroops[i].health <= 10 then gone = gone + 1 end end
            lost, whole, theirs = lost + gone, whole + (gone == 6 and 1 or 0), theirs + count(any)
        end
        say(("day %d, %s, %s: %.1f of 6 lost, the whole squad in %d of %d; Americans %.1f, %.1f left"):format(day, kind, W.LEVELS[level].name, lost / N, whole, N, start / N, theirs / N))
        love.event.quit(0)
        return
    end

    -- ---------------------------------------------------------------- the odds, over every card there can be
    local steps, F, B = { 1, 10, 20, 35, 60 }, W.FORCE, W.BRINGS
    player.gsWar = { day = 1, front = 60 }
    local kept = true
    for i, day in ipairs(steps) do
        local n, has, tank = {}, {}, 0
        for _, kind in ipairs({ "breakout", "rearguard", "counter", "blitz" }) do
            for map = 5, 330 do for level = 1, 6 do for _, friend in ipairs({ "wehr", "vg", "luft" }) do
                local card = { type = kind, map = map, level = level, friend = friend, us = 18, day = day }
                local f = W.force(card)
                local function add(what, yes, among) n[what] = (n[what] or 0) + (among == false and 0 or 1) if yes and among ~= false then has[what] = (has[what] or 0) + 1 end end
                local units = table.concat(f.units, " ")
                add("bro", f.bro) add("ranger", units:find("ranger")) add("gunner", units:find("gunner"))
                add("french", f.french, map <= F.france) add("officer", f.officer)
                for _, main in ipairs({ "airborne", "ranger", "scout", "vg", "french" }) do
                    add("the " .. main .. "'s", f.main == main, main == "french" and map <= F.france or main == "scout" and kind ~= "blitz" or main == "vg" and map <= F.france or main == "airborne" or main == "ranger")
                end
                add("drop", f.drop, kind == "breakout" or kind == "counter") add("scouts", f.scouts, kind ~= "blitz")
                add("first", #f.vehicles > 0) add("second", #f.vehicles > 1)
                if day > 1 then -- (a card has what it had, a day later)
                    card.day = steps[i - 1]
                    local e = W.force(card)
                    kept = kept and (e.main ~= f.main or #e.vehicles <= #f.vehicles and #e.units <= #f.units and (not e.drop or f.drop) and (not e.scouts or f.scouts))
                end
            end end end
        end
        local function share(what) return 100 * (has[what] or 0) / n[what] end
        local M, all = {}, 0
        for _, f in ipairs(F.main) do M[f[1]] = f[i + 1] all = all + f[i + 1] end
        local other = 100 - M.airborne - M.scout -- (neither jumps nor comes round by itself)
        local b1, two, own = B.first[i], B.first[i] * B.second[i] / 100, (M.british + M.armored) / 100 -- (what these two drive comes for certain: script_warAllies.lua)
        local want = { bro = M.bro, ranger = F.ranger[i] * (1 - M.ranger / 100), gunner = F.gunner[i], french = F.french[i] * (100 - all + M.scout / 4) / 100, officer = F.officer[i],
            ["the airborne's"] = M.airborne, ["the ranger's"] = M.ranger, ["the scout's"] = M.scout, ["the vg's"] = M.vg, ["the french's"] = M.french,
            drop = M.airborne + other * B.drop[i] / 100, scouts = M.scout + other * B.scouts[i] / 100, first = b1 + (100 - b1) * own,
            second = two * (1 - own) + b1 * M.british / 100 + (i >= 3 and 100 or b1) * M.armored / 100 }
        local line = {}
        for _, what in ipairs({ "bro", "the vg's", "the airborne's", "the ranger's", "the scout's", "the french's", "ranger", "gunner", "french", "officer", "drop", "scouts", "first", "second" }) do
            line[#line + 1] = ("%s %.0f"):format(what, share(what))
            check(math.abs(share(what) - want[what]) < 4, ("day %d, %s: %.1f%%, not %.1f%%"):format(day, what, share(what), want[what]))
        end
        say(("  day %d: %% of the cards: %s"):format(day, table.concat(line, ", ")))
    end
    check(kept, "a card never loses what it had")
    -- ---------------------------------------------------------------- the ground they take: a fifth more every 10 days, twice as much at most
    local lost, skipped = {}, {}
    for i, day in ipairs({ 1, 9, 10, 20, 44, 50, 300 }) do
        local war = { day = day, front = 100 }
        W.endDay(war, "counter", false)
        lost[i], skipped[i] = war.front - 100, W.ground(W.WAIT, { day = day })
        war = { day = day, front = 100 }
        W.endDay(war, "counter", true, 2)
        check(war.front == 100 + W.TYPES.counter.front, "a win moves the same on any day: " .. war.front)
    end
    -- a win by its difficulty
    local pushed = {}
    for level = 1, 6 do
        local words = {}
        for i, kind in ipairs({ "counter", "bunker", "breakout", "rearguard" }) do
            local war = { day = 1, front = 100, mission = { type = kind, level = level } }
            W.endDay(war, kind, true)
            words[i] = war.front - 100
        end
        pushed[level] = table.concat(words, " ")
    end
    check(table.concat(pushed, " | ") == "-8 -15 5 0 | -8 -15 5 0 | -12 -23 3 0 | -16 -30 3 0 | -20 -38 2 0 | -24 -45 2 0", "won, by difficulty: " .. table.concat(pushed, " | "))
    check(W.winWords({ type = "hunt", level = 4 }) == "Push them back, 5%" and W.winWords({ type = "rearguard", level = 4 }) == "The front holds",
        "on the card: " .. W.winWords({ type = "hunt", level = 4 }))
    check(table.concat(lost, " ") == "14 14 17 20 25 28 28" and table.concat(skipped, " ") == "5 5 6 7 9 10 10", "lost " .. table.concat(lost, " ") .. ", skipped " .. table.concat(skipped, " "))

    -- ---------------------------------------------------------------- the guns
    for i, day in ipairs(steps) do
        begin("wehr", "breakout", 3, day, { bro = false })
        player.gsWar.day = day
        local n, sf, garand = 0, 0, 0
        local m = { type = "breakout", map = 60, level = 3, friend = "wehr", us = 20, day = day, forced = { bro = false } }
        for _ = 1, 150 do
            for k = #player.deployedTroops, 7, -1 do table.remove(player.deployedTroops, k) end
            for _ = 1, 20 do
                spawnAxisTroops(3000, 300, "frontal")
                local d = player.deployedTroops[#player.deployedTroops]
                W.harden(d, W.LEVELS[3])
                W.dress(m, d)
                G.rearm(d)
                n, sf, garand = n + 1, sf + (d.weapon.tag == "springfield" and 1 or 0), garand + (d.weapon.tag == "m1" and 1 or 0)
            end
        end
        local want = 87 * (1 - F.better[i] / 100)
        check(math.abs(100 * sf / n - want) < 4, ("day %d: %.0f%% Springfields, not %.0f%%; %.0f%% Garands"):format(day, 100 * sf / n, want, 100 * garand / n))
        -- a new man of the Wehrmacht, and one who was there already
        local better, old = 0, 0
        for _ = 1, 400 do
            local d = player.deployedTroops[1]
            createAlliedSoldier(d)
            d.playerControlled, d.dead = 1, 0
            weaponCreator(d.weapon, "k98")
            W.enlistSquad()
            if d.weapon.tag ~= "k98" then better = better + 1 end
            weaponCreator(d.weapon, "k98")
            W.enlistSquad()
            if d.weapon.tag ~= "k98" then old = old + 1 end
        end
        check(math.abs(better / 4 - W.NEW_GUNS.wehr[i]) < 8 and old == 0, ("day %d: %.0f%% of the new men with a better gun, and %d old ones"):format(day, better / 4, old))
    end

    -- ---------------------------------------------------------------- the guns he can be promoted to (script_warGuns.lua)
    do
        begin("wehr", "breakout", 2, 1, { bro = false })
        local d = player.deployedTroops[1]
        local function man(gun) -- a new man with that gun, his menu open
            d.dead, d.health, d.spec, d.promo, d.weaponUpgrade, d.primarySwap = 0, d.maxHealth, "", 9, 0, ""
            weaponCreator(d.weapon, gun)
            specID = d.id
        end
        local lines = {}
        for role in pairs(W.GUN_PATHS) do
            for _, gun in ipairs({ "k98", "mp40", "stg44" }) do
                man(gun)
                specClick(role)
                local list, up, last = { d.weapon.tag }, true, W.GUN_RANK[d.weapon.tag]
                check(role == "gunner" or role == "sniper" or last >= W.GUN_RANK[gun], role .. " never loses a better gun: " .. gun .. " to " .. d.weapon.tag)
                for _ = 1, 4 do
                    if W.gunSteps(d) >= 3 then break end
                    specID = d.id
                    weaponSelectButton()
                    G.rearm(d)
                    list[#list + 1] = d.weapon.tag
                    up = up and W.GUN_RANK[d.weapon.tag] > last
                    last = W.GUN_RANK[d.weapon.tag]
                end
                check(up, role .. " only goes up: " .. table.concat(list, " > "))
                lines[#lines + 1] = ("%s: %s"):format(role, table.concat(list, " > "))
                -- at the end of it nothing is spent
                local promo, tag = d.promo, d.weapon.tag
                specID = d.id
                weaponSelectButton()
                check(d.promo == promo and d.weapon.tag == tag, role .. ": nothing better, nothing spent")
            end
        end
        table.sort(lines)
        say("  " .. table.concat(lines, "\n  "))
        man("stg44")
        specClick("medic")
        specDisplay, skillDisplay = 0, 1
        buttonEngine(0)
        local offered = false
        for _, b in ipairs(buttons) do offered = offered or b.label == "weaponSelect" end
        check(not offered and d.weaponUpgrade == 0, "a medic with an StG 44 is offered no gun")
        skillDisplay, specID = 0, -99
    end

    -- ---------------------------------------------------------------- the card's number, and what stands on it
    for _, c in ipairs({ { "counter", 3, { french = true } }, { "blitz", 6, { units = { "ranger", "gunner" }, vehicles = { "sherman", "greyhound" }, officer = true } },
        { "counter", 5, { drop = true, scouts = true, vehicles = { "m10" } } }, { "breakout", 2, { bro = true, officer = true, drop = true } } }) do
        local m, shown = begin("wehr", c[1], c[2], 40, c[3])
        local L = m.long
        local out = (L.drop or 0) + (L.scouts or 0) + (m.later or 0)
        check(count(any) + out == shown, ("%s: %d on the field and %d to come, the card says %d"):format(c[1], count(any), out, shown))
        if c[3].french then
            check(shown == m.base + math.floor(math.floor(m.base / 3) / 2) and tagged("volks") == W.frenchmen(shown), "Frenchmen: " .. tagged("volks") .. " of " .. shown)
            for _, d in ipairs(player.deployedTroops) do if d.tag == "volks" then check(d.maxHealth <= 55 and d.faction == "axis", "half as tough: " .. d.maxHealth) break end end
        end
        if #c[3].units > 0 then
            check(tagged("ss") >= 4 and count(function(d) return d.gsGunner end) >= 4, "Rangers and gunners: " .. tagged("ss") .. ", " .. count(function(d) return d.gsGunner end))
            check(W.machines(m) == "3 Shermans, 1 Greyhound", "on the card: " .. W.machines(m))
        end
        if c[3].officer then check(tagged("officer") >= 1, "an officer") end
        if c[3].drop then check((L.drop or 0) >= 3, "a drop to come: " .. tostring(L.drop)) end
        if c[3].scouts then check((L.scouts or 0) >= 3, "Scouts to come: " .. tostring(L.scouts)) end
        local fausts = 0
        for _, l in ipairs(player.lootables) do if l.name == "loot_panzerFaust" and l.gsYours then fausts = fausts + 1 end end
        check(fausts == (#c[3].vehicles > 0 and 2 or 0), c[1] .. ": Panzerfausts: " .. fausts)
    end

    -- ---------------------------------------------------------------- they come: in front, behind, on the road
    local function fight(m, seconds, each)
        local seen = { most = {} }
        for s = 1, seconds do
            for i, d in ipairs(player.deployedTroops) do
                if i <= 6 then d.health, d.pinned, d.dead, d.onFire, d.retreating = d.maxHealth, 0, 0, 0, 0 end
            end
            if each then each(s) end
            for _, d in ipairs(player.deployedTroops) do
                if d.faction == "axis" then
                    if d.tag == "fj" and not seen.fj then seen.fj = { d.x, player.deployedTroops[1].x } end
                    if d.gsScout and not seen.scout then seen.scout = { d.x, player.deployedTroops[1].x } end
                    if d.tag == "fj" or d.gsScout then seen.most[d.id] = d.tag end
                end
            end
            for _, v in ipairs(player.deployedVehicles) do if v.faction == "axis" then seen[v.tag] = math.min(seen[v.tag] or 1e9, v.x) end end
            frames(30)
            if player.gameState ~= 0 then break end
        end
        seen.fjs, seen.scouts = 0, 0
        for _, tag in pairs(seen.most) do if tag == "fj" then seen.fjs = seen.fjs + 1 else seen.scouts = seen.scouts + 1 end end
        return seen
    end
    local function squadAt(x) for i = 1, 6 do local d = player.deployedTroops[i] d.x, d.y, d.targetx, d.targety = x, 80 + i * 90, x, 80 + i * 90 end end
    local m = begin("wehr", "counter", 5, 40, { drop = true, scouts = true, vehicles = { "greyhound", "sherman" } })
    local dropped, scouted = m.long.drop, m.long.scouts
    squadAt(2800)
    local seen = fight(m, 175)
    check(seen.fj and seen.fj[1] > seen.fj[2] + 150 and seen.fjs == dropped, ("%d of %d paratroopers, the first at %s, you at %s"):format(seen.fjs, dropped, seen.fj and math.floor(seen.fj[1]) or "?", seen.fj and math.floor(seen.fj[2]) or "?"))
    check(seen.scout and seen.scout[1] < seen.scout[2] - 500 and seen.scout[1] > 1300 and seen.scouts == scouted, ("%d of %d Scouts, the first at %s, you at %s"):format(seen.scouts, scouted, seen.scout and math.floor(seen.scout[1]) or "?", seen.scout and math.floor(seen.scout[2]) or "?"))
    check(seen.puma and seen.puma < 9900 and seen.panzer4, "a Greyhound and a Sherman: " .. tostring(seen.puma) .. ", " .. tostring(seen.panzer4))
    check(not seen.kubel and not seen.sdkfz, "no Jeep, no half-track")
    -- in a Rearguard the card's Scouts come round an end of the trench, after a warning, never at the back line; a tank comes up to it; and no American has an airburst
    m = begin("volks", "rearguard", 4, 44, { scouts = true, vehicles = { "sherman" } })
    local first, blue = {}, 0
    local out, warned, plainSay = nil, nil, anounceStuff
    function anounceStuff(t, ...) if tostring(t):find("coming round the") then warned = m.clock end return plainSay(t, ...) end
    seen = fight(m, 230, function(s)
        for _, d in ipairs(player.deployedTroops) do
            if d.gsScout and d.y < 5000 and d.x < 3000 and not out then out = { d.x, d.y, m.clock } end
        end
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "axis" then
                first[d.id] = first[d.id] or d.x
                if d.gsWarMan and (tonumber(d.blueSmoke) or 0) > 0 then blue = blue + 1 end
            end
        end
    end)
    local came, nearest = 0, 1e9
    for _, x in pairs(first) do came, nearest = came + 1, math.min(nearest, x) end
    anounceStuff = plainSay
    check(came >= 10 and nearest > 2300 and seen.scouts >= 1 and seen.scouts <= 4, ("%d Americans made, the nearest at %d; %d Scouts"):format(came, nearest, seen.scouts))
    check(out and warned and out[3] - warned >= W.FLANK.warn - 1 and out[1] > 1450 and out[1] < 1900 and (out[2] < 260 or out[2] > 460),
        ("warned at %s, there at %s: x %s, y %s"):format(tostring(warned), tostring(out and out[3]), tostring(out and out[1]), tostring(out and out[2])))
    do -- the rematch: the very same card
        local was = player.gsWar.offers
        player.gameState, player.ui_gameStarted, player.gsWar.mission = 1, 0, nil
        player.gsWar.offers = { {}, {}, {} }
        local words = W.revenge()
        local f = W.force(player.gsWar.offers[1])
        say(("  the rematch: %s bro %s, %s, scouts %s, %s, %d men"):format(words, tostring(f.bro), table.concat(f.units, " "), tostring(f.scouts), W.machines(player.gsWar.offers[1]), W.answered(player.gsWar.offers[1]).us))
        check(player.gsWar.offers[1].us == 23, "the rematch is on")
        player.gsWar.offers = was
    end
    check(blue == 0, "no blue smoke: " .. blue)
    do -- the rematch's ambush: the game's own, twenty of them behind the foremost man, wherever he is
        local q = begin("volks", "rearguard", 4, 44, { bro = false })
        player.jagers = 20
        squadAt(2700)
        local before = count(function(d) return d.tag == "jager" end)
        for i = 1, 6 do player.deployedTroops[i].flagged = 60 end
        local at = alliedFrontLine()
        spawnJagers(20)
        local n, x = 0, 0
        for _, d in ipairs(player.deployedTroops) do if d.tag == "jager" then n, x = n + 1, d.x end end
        check(n - before == 20 and math.abs(x - (at - 1200)) < 5, ("all twenty, %d px behind the foremost man: %d"):format(at - x, n - before))
        q.ambush, player.delayedAction = 20, {}
        W.setField(q)
        local due
        for _, a in ipairs(player.delayedAction) do if a.action == "spawnJagers" then due = a.timer end end
        check(due and due > 180 and due <= 360 and player.jagers >= 20, "the rematch sends them after " .. tostring(due) .. " s")
        player.jagers = 0
    end
    check(seen.panzer4 and seen.panzer4 < 5500, "the Sherman comes up to the trench: " .. tostring(seen.panzer4))

    -- ---------------------------------------------------------------- the MPs
    m = begin("ss", "bunker", 4, 40, { bro = true })
    check(tagged("feld") == 4, "four MPs in a Bunker Line: " .. tagged("feld"))
    local inside = count(function(d) return d.tag == "feld" and coveredBuilding(d) end)
    check(inside >= 1, "one in each bunker (unless both men in it are gunners or the like): " .. inside)
    m = begin("ss", "command", 1, 5, { bro = false })
    fight(m, 4)
    local tough = 0
    for _, d in ipairs(player.deployedTroops) do if d.tag == "feld" then tough = math.max(tough, d.maxHealth) check(math.abs(d.x - m.usHq.x) < 200, "an MP at the HQ: " .. d.x - m.usHq.x) check(d.weapon.tag ~= "springfield", "with his Thompson: " .. d.weapon.tag) end end
    check(tagged("feld") == 2 and tough <= 85, ("two, as tough as the rest on EASY: %d, %d"):format(tagged("feld"), tough))
    m = begin("ss", "command", 6, 5, { bro = false })
    m.usHq = nil
    fight(m, 3)
    check(tagged("feld") == 2, "and with the Rangers' level: " .. tagged("feld"))
    check(W.postCalls({ level = 3, day = 1 }) == 2 and W.postCalls({ level = 3, day = 40 }) == 3 and W.postCalls({ level = 6, day = 80 }) == 3 and W.postCalls({ level = 1, day = 40 }) == 2, "the HQ's calls")

    -- ---------------------------------------------------------------- whatever the dice say: nothing breaks, and the number holds
    local ran, wrong = 0, 0
    for k = 1, 24 do
        local kind = ({ "breakout", "rearguard", "counter", "blitz", "pilot", "bunker" })[k % 6 + 1]
        local unit = kind == "pilot" and "luft" or kind == "bunker" and "fj" or "wehr"
        local q, shown = begin(unit, kind, k % 6 + 1, ({ 5, 15, 25, 45, 80 })[k % 5 + 1])
        if not W.TYPES[kind].hold and count(any) + (q.long.drop or 0) + (q.long.scouts or 0) + (q.long.ride or 0) + (q.later or 0) ~= shown then wrong = wrong + 1 say(("  %s: %d, the card %d"):format(kind, count(any), shown)) end
        for _, d in ipairs(player.deployedTroops) do d.actionTimer = 0 end
        frames(30 * 25)
        P.rows(q)
        ran = ran + 1
    end
    check(ran == 24 and wrong == 0, "24 missions of all days, the card's number in each: " .. wrong .. " wrong")
    -- a save under way has it all
    check(ProfileStore.save("saveMNB3.lua", player), "saved in the middle of one")

    say(("warLongGame: %d passed, %d failed"):format(passes, fails))
    love.event.quit(fails == 0 and 0 or 1)
end
