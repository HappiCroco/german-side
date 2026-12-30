-- germanSide: the six ordinary missions of script_warFields2.lua (Supply Raid, Strongpoints, Demolition, Bring It Through, Falling Back, Take and
-- Hold) in the REAL game, headless. How missions are dealt, and the first three: tests/fieldsGame.
--   lovec tests/fields2Game            (SEED=n for another run)
--   PLAY=1 LEVEL=2 N=2 KINDS="raid demo" lovec tests/fields2Game     played by a simple squad that goes for the goal
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/fields2Game$", "")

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
    local said, plainSay = {}, anounceStuff
    anounceStuff = function(s, ...) said[#said + 1] = tostring(s) return plainSay(s, ...) end
    local mark = 1
    local function heard(words) return table.concat(said, "|", math.min(#said + 1, mark)):find(words, 1, true) ~= nil end
    local function lastWords() return table.concat(said, "|", math.max(1, #said - 3)) end
    local function frames(n) for _ = 1, n do love.update(1 / 30) end end
    local function press(id) P.since = -10 return C.activate(id) end
    menuPage, player.gameState = 1, 1
    frames(2)
    menu_campaignButton()
    menuPage = 1
    frames(1)
    MainMenu.activate("gsWarSide_german")

    local function T() return player.deployedTroops end
    local m
    local function begin(unit, kind, level)
        if player.gameState == 0 then player.gameState = 1 end
        clearNPCs()
        for i = 1, 6 do local d = T()[i] d.lootFaust, d.dead, d.health, d.retreating, d.pinned = 0, 0, d.maxHealth, 0, 0 end
        player.delayedAction, player.topParticles = {}, {}
        menuPage = 6
        P.show("units")
        press("gsWarUnit_" .. unit)
        press("gsWarStart")
        local war = player.gsWar
        war.front, war.mission, war.over, war.stand, player.ui_gameStarted, player.jagers = 60, nil, nil, nil, 0, 0
        war.offers = { W.offer(kind, { front = 60, day = 1 }), W.offer("breakout", war), W.offer("counter", war) }
        m = war.offers[1]
        m.level, m.day, m.forced, m.map = level, 1, {}, 60
        press("gsWarTake_1")
        bcReset()
        for i, id in ipairs({ 10, 21, 22 }) do player.bc[i] = { id = id } end
        mark = #said + 1
        press("menu_go")
        assert(player.gameState == 0, "no battle")
        frames(3)
        return m
    end
    local function up(d) return d.dead ~= 1 and d.health > 10 end
    local function foes() local l = {} for _, d in ipairs(T()) do if d.faction == "axis" and up(d) then l[#l + 1] = d end end return l end
    local function kill(list) for _, d in ipairs(list or foes()) do d.health, d.dead = -20, 1 end end
    local function put(x, y, n) for i = 1, n or 6 do local d = T()[i] d.dead, d.health, d.pinned, d.onFire, d.x, d.y = 0, 5000, 0, 0, x - i * 8, y + i * 6 d.targetx, d.targety = d.x, d.y end end
    local function standingMen() local n = 0 for i = 1, 6 do if up(T()[i]) then n = n + 1 end end return n end
    local function lorry() for _, v in ipairs(player.deployedVehicles) do if v.id == m.lorry then return v end end end

    -- ---------------------------------------------------------------- a squad that goes for the goal, without a player's wits
    local function goal(i)
        if m.type == "raid" then
            if m.got < W.RAID.need then for _, c in ipairs(m.crates) do if not c.taken then return c.x, c.y end end end
            return W.RAID.home - 100, 360
        elseif m.type == "points" then
            local P, to = W.POINTS, nil
            if m.attack == 0 then for k = 1, 3 do if not to and m.points[k] ~= "ours" then to = k end end -- (all six at one after the other)
            else
                local want = {}
                for _, d in ipairs(foes()) do want[d.gsWant or 2] = true end
                if m.coming then want = {} for _, k in ipairs(m.coming.to) do want[k] = true end end
                local list = {}
                for k = 1, 3 do if want[k] or m.points[k] == "theirs" then list[#list + 1] = k end end
                to = list[i % math.max(1, #list) + 1]
            end
            return P[to or 2][1], 100 + i * 80
        elseif m.type == "demo" then
            for k, p in ipairs(W.DEMO) do
                local s = m.dumps[k]
                if not s.fuse then return p[1] - 30, p[2] elseif not s.gone then return p[1] - 700, 360 end
            end
            for _, d in ipairs(foes()) do return d.x - 60, d.y end
            return T()[i].x, T()[i].y
        elseif m.type == "escort" then local v = lorry()
            for k, b in ipairs(m.barriers) do -- (one clears it, once those near it are dead)
                local x = W.ESCORT.blocks[k]
                if v and not b.gone and v.x > x - 320 then
                    for _, d in ipairs(foes()) do if math.abs(d.x - x) < W.ESCORT.quiet then return d.x - 60, d.y end end
                    return x - 30, 360
                end
            end return v and v.x + 60 or 0, 360
        elseif m.type == "fallback" then return m.stay < W.FALLBACK.stay and W.FALLBACK.stop or W.FALLBACK.home - 150, 360
        elseif m.type == "hold" then return W.TAKEHOLD.x, 360 end
        return player.endLine + 60, 360
    end
    local function play(unit, kind, level)
        begin(unit, kind, level)
        local s, start = 0, W.count(m)
        while player.gameState == 0 and s < 600 do
            if s % 3 == 0 then
                for i = 1, 6 do
                    local d = T()[i]
                    if up(d) and d.pinned == 0 then
                        local near = 1e9
                        for _, f in ipairs(foes()) do if (f.flagged or 0) > 0 then near = math.min(near, math.sqrt((f.x - d.x) ^ 2 + (f.y - d.y) ^ 2)) end end
                        local hold = near < 450 and randNbr(100) <= (kind == "fallback" and 25 or 60)
                        local gx, gy = goal(i)
                        if kind == "hold" and m.taken then hold = near < 900 end
                        if not hold and math.abs(d.x - gx) + math.abs(d.y - gy) > 60 then
                            d.targetx = d.x + math.max(-220, math.min(220, gx - d.x)) + randNbr(40) - 20
                            d.targety = math.max(40, math.min(680, math.abs(gx - d.x) < 500 and gy + i * 8 - 28 or 130 + i * 70))
                        end
                    end
                end
            end
            if os.getenv("TOUGH") then for i = 1, 6 do local d = T()[i] if up(d) then d.health, d.onFire = 400, 0 end end end -- (TOUGH=1: they live, to see how long a win takes)
            frames(30)
            s = s + 1
        end
        local won = menuPage == 4 and "won" or menuPage == 5 and "lost" or "NOT OVER"
        say(("  %s, %s on %s: %s after %d s, %d of 6 up, %d Americans on the card; %s"):format(kind, unit, W.LEVELS[level].name, won, s, standingMen(), start, lastWords()))
        return won, s
    end
    if os.getenv("PLAY") then
        local level, N = tonumber(os.getenv("LEVEL")) or 2, tonumber(os.getenv("N")) or 1
        for kind in (os.getenv("KINDS") or "raid points demo escort fallback hold"):gmatch("%w+") do
            local won, men, n, time = 0, 0, 0, 0
            for _ = 1, N do for _, unit in ipairs({ "wehr", "volks", "ss" }) do
                local how, s = play(unit, kind, level)
                n, time, men, won = n + 1, time + s, men + standingMen(), won + (how == "won" and 1 or 0)
            end end
            say(("SUM %s on %s: won %d of %d, %.1f of 6 up, %d s"):format(kind, W.LEVELS[level].name, won, n, men / n, time / n))
        end
        love.event.quit(0)
        return
    end
    -- (yours are only stood somewhere: one blast among all six was a mission lost)
    local plainSize = squadSize
    squadSize = function(...) return math.max(plainSize(...), 6) end
    local function over(page, words) for _ = 1, 6 do if player.gameState == 0 then frames(30) end end
        return check(player.gameState ~= 0 and menuPage == page, words .. ": page " .. menuPage .. ", state " .. player.gameState .. ", " .. lastWords()) end

    -- ---------------------------------------------------------------- SUPPLY RAID
    begin("wehr", "raid", 2)
    local R = W.RAID
    local crates = 0
    for _, o in ipairs(player.deco) do if o.gsCrate then crates = crates + 1 end end
    check(crates == 8 and #foes() == W.count(m), "eight crates, " .. #foes() .. " Americans")
    kill()
    local function lying(name) local n = 0 for _, l in ipairs(player.lootables) do if l.name == "loot_" .. name and l.gsYours then n = n + 1 end end return n end
    local before = lying("frag") + lying("medKit") + lying("panzerFaust") + lying("molotov")
    for k = 1, 6 do
        local n = #foes()
        for _ = 1, 4 do if m.got < k then put(m.crates[k].x + 28, m.crates[k].y - 21) frames(30) end end
        check(m.got == k and #foes() == n + R.each, "crate " .. k .. ": " .. m.got .. ", and " .. #foes() - n .. " more")
        kill()
    end
    check(lying("frag") + lying("medKit") + lying("panzerFaust") + lying("molotov") == before + 6, "what was in the six lies there")
    -- the road home
    check(not m.blocked, "nobody on the road while you are at the depot")
    put(R.x - R.leave - 100, 300)
    frames(45)
    local on = 0
    for _, d in ipairs(foes()) do if d.gsBlock and math.abs(d.x - R.block) < 120 then on = on + 1 end end
    check(m.blocked == R.men + 6 and on >= m.blocked - 1 and heard("They have cut the road home"), "you leave: " .. on .. " of " .. tostring(m.blocked) .. " on the road home")
    kill()
    crates = 0
    for _, o in ipairs(player.deco) do if o.gsCrate then crates = crates + 1 end end
    check(crates == 2 and heard("That's enough!") and player.gameState == 0, "two still lie there")
    put(R.home + 300, 300)
    frames(60)
    check(player.gameState == 0, "not home yet")
    local xp = T()[1].xp
    put(R.home - 100, 300)
    over(4, "six crates home, won")
    check(T()[1].xp >= xp + 2 * R.xp and heard("6 crates brought home"), "what is over the four is theirs: " .. xp .. " to " .. T()[1].xp)

    -- ---------------------------------------------------------------- STRONGPOINTS
    begin("wehr", "points", 2)
    local Q = W.POINTS
    local held, all = #foes(), W.count(m)
    check(held == m.came and held >= 6 and held < all / 2 and m.points[1] == "ours" and m.points[2] == "theirs" and m.points[3] == "theirs",
        held .. " of " .. all .. " in the middle and the right one")
    for _ = 1, 60 do put(Q[1][1], 300) frames(5) end
    check(m.attack == 0 and not m.next, "nobody attacks before all three are yours")
    kill()
    for k = 2, 3 do for _ = 1, 3 do put(Q[k][1], 300) frames(30) end end
    check(m.points[2] == "ours" and m.points[3] == "ours" and heard("All three are ours"), "all three taken")
    local guards = { 0, 0, 0 }
    for _, d in ipairs(T()) do if d.faction == "allied" and d.gsGuardX and up(d) then for k = 1, 3 do if math.abs(d.gsGuardX - Q[k][1]) < 100 then guards[k] = guards[k] + 1 end end end end
    check(guards[1] == 2 and guards[2] == 2 and guards[3] == 2, "two of ours in each: " .. table.concat(guards, " "))
    -- the attacks, each beaten as soon as it is there
    local attacks, came, one, two, s = 0, m.came, 0, 0, 0
    for _ = 1, 400 do
        if player.gameState ~= 0 then break end
        put(Q[2][1], 300)
        frames(30)
        s = s + 1
        if m.coming and m.coming.at == m.clock + Q.warn then if #m.coming.to == 1 then one = one + 1 else two = two + 1 end end
        if #foes() >= 2 then attacks, came = attacks + 1, came + #foes() kill() end
    end
    check(attacks == Q.attacks[2] and one == 1 and two == attacks - 1 and came >= all - 1 and s >= 70, attacks .. " attacks, " .. one .. " at one trench, " .. two .. " at two, " .. came .. " of " .. all .. " men, " .. s .. " s of attacks alone")
    over(4, "the last of them dead, won")
    begin("wehr", "points", 2)
    m.attack, m.theirs, m.began = 1, Q.lost - 1, m.clock
    for _, d in ipairs(T()) do if d.faction == "allied" then d.x, d.targetx, d.gsGuardX = 700, 700, nil end end
    frames(60)
    over(5, "they hold two too long, lost")

    -- ---------------------------------------------------------------- DEMOLITION
    begin("fj", "demo", 3)
    local D = W.DEMO
    kill()
    for k = 1, 3 do
        put(D[k][1], D[k][2])
        frames(30)
        put(400, 300)
        frames(60)
        local t = m.dumps[k].t
        check(t >= 1 and t <= 3, "it doesn't go on without him: " .. t)
        for _ = 1, 14 do if not m.dumps[k].fuse then put(D[k][1] + 25, D[k][2] - 18) frames(30) end end
        check(m.dumps[k].fuse and m.blown == k - 1, "dump " .. k .. " burns")
        put(D[k][1] - 700, 300)
        for _ = 1, 12 do if player.gameState == 0 then put(D[k][1] - 700, 300) frames(30) end end
        check(m.blown == k, "and is gone: " .. m.blown)
    end
    check(heard("They heard that!") and m.later == 0, "each blast brought more of them")
    for _ = 1, 20 do if player.gameState == 0 then put(3000, 300) kill() frames(30) end end
    over(4, "all three, won")

    -- ---------------------------------------------------------------- BRING IT THROUGH
    begin("volks", "escort", 2)
    local E = W.ESCORT
    local v = lorry()
    check(v and v.tag == "deuce" and v.faction == "allied" and #foes() + 2 * m.side == W.count(m), "a lorry of ours; " .. #foes() .. " Americans, and " .. 2 * m.side .. " later")
    kill()
    local x0 = v.x
    for _ = 1, 12 do put(3000, 300) frames(30) end
    check(v.x - x0 < 40, "alone it stands: " .. math.floor(v.x - x0))
    for _ = 1, 20 do put(v.x + 100, 250) frames(30) end
    check(v.x - x0 > 400 and math.abs(v.y - 360) < 20, "with you it drives: " .. math.floor(v.x - x0) .. ", " .. math.floor(v.y))
    -- the first barricade: it stands before it until a man clears it, and nobody clears it with an American about
    for _ = 1, 60 do if v.x < E.blocks[1] - 260 then put(v.x + 100, 250) frames(30) kill() end end
    for _ = 1, 8 do put(v.x + 100, 250) kill() frames(30) end
    check(math.abs(v.x - E.blocks[1]) < 280 and not m.barriers[1].gone and heard("A roadblock!"), "it stands before the barricade: " .. math.floor(v.x))
    local parties = 0
    for _ = 1, 240 do
        if player.gameState ~= 0 then break end
        local at
        for k, b in ipairs(m.barriers) do if not b.gone and not at and v.x > E.blocks[k] - 300 then at = E.blocks[k] end end
        put(at or v.x + 100, at and 360 or 250)
        frames(30)
        if #foes() >= m.side then parties = parties + 1 end -- (a single one now and then is somebody else)
        kill()
    end
    check(parties >= 1 and m.party == 2 and heard("They are coming from the"), "two parties from the sides, the first before the barricade: " .. parties)
    over(4, "through, won")
    begin("volks", "escort", 2)
    lorry().health = 0
    frames(150)
    over(5, "it burnt, lost")

    -- ---------------------------------------------------------------- FALLING BACK
    begin("ss", "fallback", 2)
    local B = W.FALLBACK
    check(T()[1].x > 5800 and #foes() == m.came and m.came >= 3, "far out, " .. m.came .. " in the way: " .. math.floor(T()[1].x))
    kill()
    for _ = 1, 8 do put(6000, 300) frames(30) end
    local behind = 0
    for _, d in ipairs(foes()) do if d.x > 6000 then behind = behind + 1 end end
    check(behind >= B.group - 1 and behind <= B.group, "four behind you, less one your friends may have shot: " .. behind)
    kill()
    put(B.home - 200, 300)
    frames(45)
    check(player.gameState == 0 and m.stay < B.stay, "home without the stand halfway: not over, " .. m.stay)
    for _ = 1, B.stay + 5 do if m.stay < B.stay then put(B.stop, 300) frames(30) kill() end end
    check(m.stay == B.stay and heard("They are away"), "a minute at the sandbags: the wounded are away")
    put(B.home - 200, 300)
    T()[1].x, T()[1].targetx = 2000, 2000
    frames(45)
    check(player.gameState == 0 and heard("still out there"), "one is still out there")
    put(B.home - 200, 300)
    over(4, "everybody home, won")
    check(player.gsWar.front == 64 or player.gsWar.front == 60 + W.push("fallback", 2), "they gain a little ground all the same: " .. player.gsWar.front)

    -- ---------------------------------------------------------------- TAKE AND HOLD
    begin("wehr", "hold", 2)
    local K = W.TAKEHOLD
    local trench = 0
    for _, d in ipairs(foes()) do if math.abs(d.x - K.x) < K.wide then trench = trench + 1 end end
    check(trench == #foes() and trench + m.later == W.count(m), trench .. " in the trench, " .. m.later .. " later")
    put(K.x, 300)
    frames(60)
    check(not m.taken, "not while they are in it")
    kill()
    local later, waves, n = m.later, 0, 0
    for _ = 1, 200 do
        if player.gameState ~= 0 then break end
        put(K.x, 300)
        frames(30)
        if #foes() > 0 then waves, n = waves + 1, n + #foes() kill() end
    end
    check(m.taken and n == later and waves == math.ceil(later / K.group), "taken; " .. n .. " of " .. later .. " come back in " .. waves .. " groups")
    over(4, "it stays yours, won")
    -- the same with the game's alarm kit in the trench: whoever it calls comes from the end of the field, not from 92,000 px behind it
    begin("wehr", "hold", 2)
    put(K.x, 300)
    local dead = 0
    for _, d in ipairs(foes()) do
        if dead < 3 then
            dead = dead + 1
            d.x, d.y, d.health, d.dead, d.state = K.x + 40, 300, 0, 1, "dead"
        end
    end
    local before, man = #foes(), player.deployedTroops[1]
    man.alarmKit, player.alarmSpam = 1, 0
    deployAlarmKit(man)
    local called, furthest = #foes() - before, 0
    for _, d in ipairs(foes()) do furthest = math.max(furthest, d.x) end
    check(called == 3 and furthest <= player.miniLine + 500 and player.endLine == 99999, "ALARM KIT: " .. called .. " Americans come, from " .. math.floor(furthest))
    foes()[1].x, foes()[1].targetx = 100399, 3600 -- (one from anywhere else)
    frames(60)
    furthest = 0
    for _, d in ipairs(foes()) do furthest = math.max(furthest, d.x) end
    check(furthest <= player.miniLine + 500, "nobody stays out there: " .. math.floor(furthest))
    for _ = 1, 200 do
        if player.gameState ~= 0 then break end
        put(K.x, 300)
        frames(30)
        kill()
    end
    over(4, "and with the kit it is won all the same")

    -- ---------------------------------------------------------------- the older ones, longer since 2026-12-29
    begin("ss", "command", 3)
    check(m.later >= 3 and #foes() + m.later == W.count(m), "COMMAND POST: " .. #foes() .. " there, " .. m.later .. " later")
    kill()
    for _ = 1, 6 do put(m.tent, 350) frames(30) end
    check(heard("they want it back") and m.later == 0 and player.gameState == 0, "in the tent: they want it back")
    local back = 0
    for _ = 1, 40 do if player.gameState == 0 then put(m.tent, 350) frames(30) back = math.max(back, #foes()) if m.clock % 4 == 0 then kill() end end end
    check(back >= 2, back .. " came for it")
    over(4, "held twice, won")
    begin("wehr", "breakout", 2)
    kill()
    local groups, seenGap = 0, 0
    for _, share in ipairs(W.ANSWERS.gap) do
        for _ = 1, 13 do put(player.endLine * share + 100, 300) frames(30) seenGap = math.max(seenGap, #foes()) end
        groups = groups + (m.answers == groups + 1 and 1 or 0)
        kill()
    end
    check(groups == 2 and m.later == 0 and seenGap >= 1 and heard("closing the gap"), "BREAKOUT: the gap closed twice, " .. groups .. ", " .. seenGap)

    -- the card, co-op, the save
    for _, kind in ipairs({ "breakout", "command", "drop", "pilot", "houses", "relief", "guns", "raid", "points", "demo", "escort", "fallback", "hold" }) do
        local offer = W.offer(kind, { front = 60 })
        check(#W.TYPES[kind].what < 130 and #P.rows(offer) == 4 and G.coopWar.cleanOffer(offer).type == kind and G.coopWar.mission(kind), kind .. ": on the card, and in co-op")
        begin(kind == "drop" and "fj" or kind == "pilot" and "luft" or "wehr", kind, 2)
        frames(60)
        check(ProfileStore.save("saveMNB3.lua", player), kind .. ": saved in the middle of it")
        player = ProfileStore.load("saveMNB3.lua")
        frames(60)
        m = W.mission()
        check(m and m.type == kind and player.gameState == 0, kind .. ": and loaded")
    end

    say(("fields2Game: %d passed, %d failed"):format(passes, fails))
    love.event.quit(fails == 0 and 0 or 1)
end
