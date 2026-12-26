-- germanSide: places in cover and the two orders on the command menu (script_positions.lua, script_orders.lua), with every script of the
-- mod in the REAL game, headless.   lovec tests/orders        (the clicks: tests/screens.lua STEPS=trench and STEPS=orders)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/orders$", "")

function love.load()
    local H = assert(loadfile(WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua"))()
    local say, passed, failed = H.print, 0, 0
    local function check(ok, what) if ok then passed = passed + 1 else failed = failed + 1 say("FAIL " .. what) end end
    H.VANILLA = WORKSPACE .. "/game-versions/current"
    local seed = tonumber(os.getenv("SEED")) or 7
    love.math.setRandomSeed(seed) math.randomseed(seed)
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
    G.makeGunPictures = function() return true end
    menuPage, player.gameState = 1, 1
    for _ = 1, 2 do love.update(1 / 30) end
    MainMenu.activate("gsWarSide_german")
    menu_classicButton()
    mnb2SubDeploy1Button()
    assert(player.gameState == 0 and player.gameType == 1 and G.active(), "Classic as the Germans did not start")
    player.landed = 1

    local X = 2000
    local function field()
        player.groundType, player.buildings, player.deco, player.particles, player.deployedTroops, player.road = {}, {}, {}, {}, {}, {}
        player.forest, player.deployedVehicles = {}, {}
        G.works = {}
        player.tp = 50
    end
    local function man(group, x, y, job)
        local d = assert(G.enlistFree(group or "wehr", job or "rifle"), "a man")
        G.rearm(d)
        d.x, d.y, d.targetx, d.targety, d.selected = x, y, x, y, true
        d.callID, d.retreating, d.onFire = 0, 0, 0
        return d
    end
    local function group(n, x, y)
        local men = {}
        for i = 1, n do men[i] = man("wehr", x + (i * 37) % 90, y + (i * 53) % 200) end
        return men
    end
    local function covered(d) return underCover({ x = d.targetx, y = d.targety }) end
    local function nearest(men)
        local best = 1e9
        for i = 1, #men do for j = i + 1, #men do
            best = math.min(best, math.sqrt((men[i].targetx - men[j].targetx) ^ 2 + (men[i].targety - men[j].targety) ^ 2))
        end end
        return best
    end
    local function count(men) local n = 0 for _, d in ipairs(men) do if covered(d) then n = n + 1 end end return n end

    -- ---------------------------------------------------------------- a group's move
    -- as the game does it: the first to the click, the others at random within 100 px
    local function vanilla(men, x, y)
        for i, d in ipairs(men) do
            d.targetx, d.targety = i == 1 and x or x + 100 - randNbr(200), i == 1 and y or y + 100 - randNbr(200)
        end
    end
    local function order(men, x, y, waypoint)
        local picked = G.groupSelected()
        vanilla(men, x, y)
        G.groupToCover(picked, x, y, waypoint)
    end
    for _, click in ipairs({ { X - 60, 90 }, { X, 350 }, { X + 60, 640 } }) do
        for _, n in ipairs({ 4, 10 }) do
            field()
            createSuperTrench2(X)
            local men = group(n, X - 500, 200)
            vanilla(men, click[1], click[2])
            local before = count(men)
            order(men, click[1], click[2])
            if n == 10 then say(("big trench, a group of 10 sent to %d,%d: %d in it, the game's way %d; %.0f px apart"):format(click[1] - X, click[2], count(men), before, nearest(men))) end
            check(count(men) == n and nearest(men) >= 44, ("all %d in the trench, with room: %d, %.0f px"):format(n, count(men), nearest(men)))
        end
    end
    field()
    G.plantBushes(X, 360)
    local men = group(3, X - 400, 260)
    order(men, X + 5, 362)
    for _, d in ipairs(men) do check(covered(d) and d.targetx == X, "in the hedge, on its middle line: " .. d.targetx - X) end
    field()
    createSuperTrench2(X)
    men = group(6, X - 500, 100)
    for i, d in ipairs(men) do d.x, d.y = X - 500, 60 * i end
    order(men, X - 60, 455)
    for i = 2, #men do check(men[i].targety >= men[i - 1].targety, "man " .. i .. " stays below man " .. i - 1 .. ": their ways don't cross") end
    local function untouched(what, n, x, y, waypoint, set, undo)
        field()
        createSuperTrench2(X)
        local all = group(n, X - 500, 200)
        if set then set() end
        local picked = G.groupSelected()
        vanilla(all, x, y)
        local was, same = {}, true
        for i, d in ipairs(all) do was[i] = { d.targetx, d.targety } end
        G.groupToCover(picked, x, y, waypoint)
        for i, d in ipairs(all) do same = same and d.targetx == was[i][1] and d.targety == was[i][2] end
        if undo then undo() end
        check(same, what .. ": as the game has it")
    end
    untouched("in the open", 6, X + 400, 300)
    untouched("one man", 1, X, 350)
    untouched("an Alt waypoint", 6, X, 350, {})
    untouched("on the US side", 6, X, 350, nil, function() player.gsSide = "us" end, function() player.gsSide = "german" end)
    untouched("with Squad Tactics", 6, X, 350, nil, function() SquadTactics = {} end, function() SquadTactics = nil end)

    -- ---------------------------------------------------------------- "Stellung beziehen!"
    -- 12 men on their way to the big trench, the button, 1 TP
    field()
    createSuperTrench2(X)
    men = group(12, X - 900, 200)
    vanilla(men, X, 350)
    local before = count(men)
    gsOrder_positionsButton()
    say(("12 men heading for the trench, Stellung beziehen!: %d get a place in it (%d before), %.0f px apart at least"):format(count(men), before, nearest(men)))
    check(count(men) == 12 and nearest(men) >= 29, "all 12 take a place")
    check(player.tp == 49, "for 1 TP: " .. player.tp)
    -- pressed again: everybody is where he should be
    local was = {}
    for i, d in ipairs(men) do was[i] = d.targetx .. "," .. d.targety end
    gsOrder_positionsButton()
    local same = true
    for i, d in ipairs(men) do same = same and was[i] == d.targetx .. "," .. d.targety end
    check(same and player.tp == 49, "a second time: nobody moves, nothing paid")
    -- nothing near: they stay put
    field()
    createSuperTrench2(X)
    men = group(5, X - 1200, 200)
    for i, d in ipairs(men) do was[i] = d.targetx .. "," .. d.targety end
    gsOrder_positionsButton()
    same = true
    for i, d in ipairs(men) do same = same and was[i] == d.targetx .. "," .. d.targety end
    check(same and player.tp == 50, "no cover near: they stay, and it costs nothing")
    -- a Feldgendarm on a road stays on it; the others beside him go; the Feld off the road goes too
    field()
    createSuperTrench2(X)
    player.road[1] = { name = "dirtRoad", x = X - 250, y = 360 }
    local feld, off, schutze = man("feld", X - 240, 300), man("feld", X - 380, 500), man("wehr", X - 260, 420)
    gsOrder_positionsButton()
    check(feld.targetx == X - 240 and feld.targety == 300, "the Feldgendarm on the road stays")
    check(covered(off) and covered(schutze), "the Feldgendarm off it and the rifleman take cover")
    -- those who can't: burning, running, on the radio; an American's bunker is no place
    field()
    createSuperTrench2(X)
    local burning, running, calling = man("wehr", X - 200, 200), man("wehr", X - 200, 300), man("wehr", X - 200, 400)
    burning.onFire, running.retreating, calling.callID = 5, 5, 1
    gsOrder_positionsButton()
    for _, d in ipairs({ burning, running, calling }) do check(d.targetx == X - 200, "a man who burns, runs or calls is left alone") end
    field()
    createMNB2WoodBunker(X, 360)
    player.buildings[#player.buildings].gsAmerican = true
    local d = man("wehr", X - 200, 360)
    gsOrder_positionsButton()
    check(d.targetx == X - 200 and player.tp == 50, "not into the Americans' bunker")
    -- men on top of each other in a trench spread out; one with room round him stays
    field()
    createSuperTrench2(X)
    local alone = man("wehr", X - 57, 60)
    men = {}
    for i = 1, 5 do men[i] = man("wehr", X - 57 + i, 455 + i) end
    gsOrder_positionsButton()
    check(alone.targetx == X - 57 and alone.targety == 60, "a man in cover with room round him stays")
    check(count(men) == 5 and nearest(men) >= 29, ("five on one spot spread out: %.0f px"):format(nearest(men)))
    -- the better cover, when both are near
    field()
    createSuperTrench2(X)
    G.plantBushes(X - 330, 360)
    d = man("wehr", X - 200, 360)
    gsOrder_positionsButton()
    check(d.targetx > X - 100, "the trench (75%) before a hedge as near (35%): " .. d.targetx - X)

    -- ---------------------------------------------------------------- "Waffenausgabe"
    local worth = { mp40 = 1, m38 = 2, mp41 = 2, svt40 = 2, g43 = 2, stg44 = 3, fg42 = 3 }
    local function odds(rank)
        local n, value, best = 0, 0, 0
        for _ = 1, 40 do
            field()
            if rank > 0 then
                local o = man("wehr", 500, 100, "officer")
                o.germRank = rank
                weaponCreator(o.weapon, "mp40")
            end
            local list = group(12, 500, 200)
            local tp = player.tp
            gsOrder_armoryButton()
            assert(player.tp == tp - 10, "10 TP: " .. tp - player.tp)
            for _, m in ipairs(list) do
                if worth[m.weapon.tag] then n, value = n + 1, value + worth[m.weapon.tag] end
                if worth[m.weapon.tag] == 3 then best = best + 1 end
            end
        end
        return n / 480 * 100, value / 480, best / 480 * 100
    end
    local last = 0
    for _, rank in ipairs({ 0, 1, 4, 7, 11 }) do
        local got, value, best = odds(rank)
        local chance = G.armoryOdds(rank)
        say(("%-22s %3.0f%% get a better gun, %2.0f%% an StG 44 or FG 42; worth %.2f TP a man, so 10 TP pay from %.0f men"):format(
            rank == 0 and "no officer" or G.OWN_OFFICER_RANKS[rank], got, best, value, 10 / value))
        check(math.abs(got - chance) < 8, "the odds he is promised: " .. got .. ", " .. chance)
        check(value > last, "a higher rank is worth more")
        last = value
    end
    -- who gets nothing: a better gun of his own, a job's gun, somebody without the money, nobody with the rifle
    field()
    local ss, gunner, sniper = man("ss", 500, 100), man("wehr", 500, 200, "gunner"), man("wehr", 500, 300, "sniper")
    weaponCreator(ss.weapon, "stg44")
    local tags = { ss.weapon.tag, gunner.weapon.tag, sniper.weapon.tag }
    gsOrder_armoryButton()
    check(player.tp == 50 and ss.weapon.tag == tags[1] and gunner.weapon.tag == tags[2] and sniper.weapon.tag == tags[3],
        ("an StG 44, a machine gun and a sniper's rifle stay, and with nobody to arm it costs nothing: %d TP, %s, %s, %s; were %s"):format(player.tp,
            ss.weapon.tag, gunner.weapon.tag, sniper.weapon.tag, table.concat(tags, ", ")))
    field()
    d = man("wehr", 500, 100)
    weaponCreator(d.weapon, "k98")
    player.tp = 9
    gsOrder_armoryButton()
    check(player.tp == 9 and d.weapon.tag == "k98", "9 TP are not enough: " .. player.tp .. ", " .. d.weapon.tag)
    field()
    d = man("volks", 500, 100)
    weaponCreator(d.weapon, "g98")
    check(#G.plainRifles() == 1, "the Volkssturm's Gewehr 98 counts as a plain rifle")
    d = G.enlistFree("wehr", "rifle")
    weaponCreator(d.weapon, "m1")
    check(#G.plainRifles() == 2, "so does the rifle of a man just recruited, before it is swapped")
    -- the Herrenhaus: two ranks higher
    field()
    local o = man("wehr", 500, 100, "officer")
    o.germRank, o.gsManorBonus = 6, 2
    check(G.armoryRank() == 6, "his rank with the Herrenhaus's: " .. G.armoryRank())
    -- the buttons, on the command menu and nowhere else
    buttons, mnb2MenuDisplay = {}, 2
    G.reinfButtons()
    local seen = {}
    for _, b in ipairs(buttons) do seen[b.label] = b end
    check(seen.gsOrder_positions and seen.gsOrder_armory, "both on the command menu")
    buttons, mnb2MenuDisplay = {}, 3
    G.reinfButtons()
    for _, b in ipairs(buttons) do check(not b.label:find("gsOrder_"), "not on the radio's") end
    mnb2MenuDisplay = 0

    -- ---------------------------------------------------------------- your own officer's orders (script_ranks.lua) still come
    field()
    o = man("wehr", 500, 300, "officer")
    o.germRank = 11
    local given, real = {}, G.officerOrder
    G.officerOrder = function(_, kind) given[tostring(kind)] = (given[tostring(kind)] or 0) + 1 end
    for _ = 1, 60 do
        local fallen = man("wehr", 520, 320)
        o.gsOrderWait, fallen.health = 0, 0
        death(fallen)
    end
    G.officerOrder = real
    check((given.reinforce or 0) > 5 and (given.steady or 0) > 5 and (given.allAround or 0) > 5 and not given["nil"],
        ("he calls reinforcements %d times, steadies them %d, all-round defence %d, nothing %d"):format(given.reinforce or 0, given.steady or 0,
            given.allAround or 0, given["nil"] or 0))

    -- ---------------------------------------------------------------- the Feldgendarmerie's vehicles (script_build.lua), 300 waves with nothing alive before
    for _, case in ipairs({ { 1, 0.10 }, { 2, 0.15 }, { 5, 0.30 + 0.30 ^ 2 }, { 9, 0.5 + 0.5 ^ 2 }, { 19, 2 } }) do
        field()
        player.road = { { name = "dirtRoad", x = X, y = 360 } }
        for i = 1, case[1] do man("feld", X + i % 5 * 15 - 30, 60 + i * 30) end
        local came, kinds = 0, {}
        for _ = 1, 300 do
            player.deployedVehicles = {}
            came = came + G.feldRoads()
            for _, v in ipairs(player.deployedVehicles) do kinds[v.tag] = true end
        end
        local many = 0
        for _ in pairs(kinds) do many = many + 1 end
        say(("%2d Feldgendarmen on a road: %.2f vehicles a wave (%d kinds)"):format(case[1], came / 300, many))
        check(math.abs(came / 300 - case[2]) < 0.13, case[1] .. " of them: " .. came / 300 .. " a wave, " .. case[2])
    end

    -- ---------------------------------------------------------------- his Iron Cross call (script_ranks.lua): the higher his rank, the more it is worth
    local yank, mate
    local function call(rank)
        field()
        o, mate, yank = man("wehr", 500, 300, "officer"), man("wehr", 560, 300), nil
        repeat
            if yank then table.remove(player.deployedTroops) end
            spawnAxisTroops(1200, 300, "")
            yank = player.deployedTroops[#player.deployedTroops]
        until yank.tag == "axis"
        o.germRank, mate.health, mate.maxHealth, mate.save = rank, 1e6, 1e6, 0
        G.ironCrossCall(o)
        buffUpdate()
    end
    local function crosses(m) local n, b = 0, nil for _, x in ipairs(m.buff) do if x.buffType == "iron cross" then n, b = n + 1, x end end return n, b end
    -- bullets until the first that hurts him
    local function stopped(fire)
        for n = 0, 20 do
            local health = mate.health
            fire()
            if mate.health < health then return n end
        end
    end
    local function bullet() soldierHit(yank.id, mate.id) end
    local cover = savedByCover
    savedByCover = function() return false end
    last = 0
    for _, case in ipairs({ { 1, 60, 15, 10, 5, 1 }, { 4, 69, 23, 16, 8, 1 }, { 5, 72, 25, 18, 9, 2 }, { 11, 90, 40, 30, 15, 3 }, { 13, 90, 40, 30, 15, 3 } }) do
        call(case[1])
        local n, b = crosses(mate)
        check(n == 1 and b.buffTimer == case[2] - 1 and mate.damageResist == case[3] and mate.damageBonus == case[4] and mate.skillBonus == case[5],
            ("rank %d: %s s, -%s%% damage, +%s%%, aim +%s"):format(case[1], tostring(b and b.buffTimer), tostring(mate.damageResist),
                tostring(mate.damageBonus), tostring(mate.skillBonus)))
        player.textCue = {}
        n = stopped(bullet)
        check(n == case[6] and mate.save == 0, ("rank %d: %d bullets do nothing, he has no veteran's save after it: %s"):format(case[1], n or -1, tostring(mate.save)))
        local said = false
        for _, t in ipairs(player.textCue) do for _, v in pairs(t) do said = said or (type(v) == "string" and v:find("Iron Cross save") ~= nil) end end
        check(said, "Iron Cross save, he shows")
    end
    -- a second call while the first lasts: not on top of it, and a Leutnant's doesn't make a Marschall's worse
    G.ironCrossCall(o)
    buffUpdate()
    check(crosses(mate) == 1 and mate.damageResist == 40 and mate.gsCross == 3, "called again: one Iron Cross, its saves back: " .. mate.damageResist)
    o.germRank = 1
    G.ironCrossCall(o)
    buffUpdate()
    check(crosses(mate) == 1 and mate.damageResist == 40 and mate.gsCross == 3, "a Leutnant's call on top changes nothing: " .. mate.damageResist)
    -- a veteran's own save is still his after it
    call(1)
    mate.save = 1
    check(stopped(bullet) == 2 and mate.save == 0, "a veteran: the Iron Cross's, then his own")
    -- what his cover stops doesn't use it up
    call(1)
    local coverId = getCoverID
    savedByCover, getCoverID = function() return true end, function(d) return d == mate and 1 or 2 end -- (he in cover, the American elsewhere)
    for _ = 1, 5 do bullet() end
    getCoverID = coverId
    check(mate.gsCross == 1 and mate.save == 0 and mate.health == 1e6, "five bullets in his cover: the save is still there")
    savedByCover = function() return false end
    -- over with the buff
    for _ = 1, 60 do buffUpdate() end
    check(crosses(mate) == 0 and mate.damageResist == 0 and stopped(bullet) == 0, "after 60 s the next bullet hurts")
    -- a vehicle's machine gun
    call(5)
    spawnOpel()
    local gun = #player.deployedVehicles
    local at
    for i, x in ipairs(player.deployedTroops) do if x == mate then at = i end end
    local gibbed = gib
    gib = function() end
    check(stopped(function() soldierHit2(gun, at) end) == 2, "a vehicle's bullets too")
    gib = gibbed
    -- an American gets nothing from it
    check(crosses(yank) == 0 and yank.gsCross == nil, "not for the Americans")
    savedByCover = cover

    say(("orders: %d passed, %d failed"):format(passed, failed))
    os.exit(failed == 0 and 0 or 1)
end
