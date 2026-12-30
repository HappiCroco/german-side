-- germanSide: House to House, Surrounded and Silence the Guns (script_warFields.lua), and how missions are dealt, in the REAL game, headless.
--   lovec tests/fieldsGame            (SEED=n for another run)
--   PLAY=1 LEVEL=3 lovec tests/fieldsGame     only the three played by a simple squad that goes for the goal, a few times each
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/fieldsGame$", "")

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
    local function heard(words, from) return table.concat(said, "|", math.min(#said + 1, from or 1)):find(words, 1, true) ~= nil end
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
        if os.getenv("MAIN") then -- (MAIN=ranger: their mission, for PLAY)
            m.forced.main = os.getenv("MAIN")
            m.forced.drop, m.forced.scouts = m.forced.main == "airborne", m.forced.main == "scout"
        end
        press("gsWarTake_1")
        bcReset()
        for i, id in ipairs({ 10, 21, 22 }) do player.bc[i] = { id = id } end
        press("menu_go")
        assert(player.gameState == 0, "no battle")
        frames(3)
        return m
    end
    local function up(d) return d.dead ~= 1 and d.health > 10 end
    local function foes() local l = {} for _, d in ipairs(T()) do if d.faction == "axis" and up(d) then l[#l + 1] = d end end return l end
    local function kill(list) for _, d in ipairs(list or foes()) do d.health, d.dead = -20, 1 end end
    local function put(x, y, wide) for i = 1, 6 do local d = T()[i] d.dead, d.health, d.pinned, d.x, d.y = 0, 5000, 0, x - i * 8, wide and i * 105 or y + i * 6 d.targetx, d.targety = d.x, d.y end end -- (wide: one shell doesn't get them all)
    local function standingMen() local n = 0 for i = 1, 6 do if up(T()[i]) then n = n + 1 end end return n end

    -- ---------------------------------------------------------------- a squad that goes for the goal, without a player's wits
    local function goal()
        if m.type == "houses" then
            for i, h in ipairs(W.HOUSES) do if not m.houses[i].taken then return h[2] - 40, h[3] end end
        elseif m.type == "relief" then return W.RELIEF.x - 40, 200
        elseif m.type == "rearguard" or m.type == "road" then return W.TYPES[m.type].at + 10, 360
        elseif m.type == "ambush" then return 4000, 360
        elseif m.type == "command" then
            for _, d in ipairs(foes()) do if math.abs(d.x - m.tent) < 520 then return d.x - 60, d.y end end
            return m.tent, 360
        elseif m.type == "pilot" then
            if m.found then return W.PILOT.home - 150, 360 end
            for _, d in ipairs(T()) do if d.id == m.pilot then return d.x, d.y end end
        elseif m.type == "drop" then return nil
        elseif m.type ~= "guns" then return player.endLine + 60, 360
        else for i, id in ipairs(m.guns) do if id ~= 0 then return W.GUNS.at[i][1] - 40, W.GUNS.at[i][2] end end end
    end
    local tally = { on = 0, lead = 0, s = 0, men = 0 }
    if os.getenv("OLD") then W.friendsFollow, W.makeRoom = W.oldFollow, function() end end -- (OLD=1: the friends as they were until 2026-12-28)
    if os.getenv("HEART") == "0" then -- (MAIN=canadian HEART=0: the Canadians as they were in 0.30.0, without Urb's morale)
        local H = W.ALLY.heart
        H.start, H.loss, H.skill, H.dice, H.low, W.MAIN.canadian.pin = 0, 0, 0, 1, 0, 30
    end
    if os.getenv("BARRAGE") == "0" then W.ALLY.guns.times = {} end -- (MAIN=british BARRAGE=0: their officer calls smoke only, nearly as they were in 0.31.0)
    -- what blasts did to your men, and how many shells the battery sent (GUNS="gap wide tight closer": other numbers for it, to compare)
    local blast = { hurt = 0, down = 0, shells = 0 }
    if os.getenv("PLAY") then
        local plainBlast, plainShell = exploDamageCheck, germanArtyFire
        exploDamageCheck = function(d, ...)
            local ours, before = d.faction == "allied" and d.playerControlled == 1 and up(d), tonumber(d.health) or 0
            local results = { plainBlast(d, ...) }
            if ours then
                blast.hurt = blast.hurt + math.max(0, before - math.max(0, tonumber(d.health) or 0))
                if not up(d) then blast.down = blast.down + 1 end
            end
            return unpack(results)
        end
        germanArtyFire = function(...) blast.shells = blast.shells + 1 return plainShell(...) end
        local gap, wide, tight, closer = (os.getenv("GUNS") or ""):match("(%S+) (%S+) (%S+) (%S+)")
        if gap then
            W.GUNS.wide, W.GUNS.tight, W.GUNS.closer = tonumber(wide), tonumber(tight), tonumber(closer)
            for i = 1, 6 do W.GUNS.gap[i] = tonumber(gap) end
        end
    end
    local function play(unit, kind, level)
        begin(unit, kind, level)
        blast.hurt, blast.down, blast.shells = 0, 0, 0
        local s, start = 0, #foes()
        while player.gameState == 0 and s < 600 do
            local gx, gy = goal()
            if s % 3 == 0 then
                for i = 1, 6 do
                    local d = T()[i]
                    if up(d) and d.pinned == 0 then
                        local near = 1e9
                        for _, f in ipairs(foes()) do if (f.flagged or 0) > 0 then near = math.min(near, math.sqrt((f.x - d.x) ^ 2 + (f.y - d.y) ^ 2)) end end
                        local hold = near < 450 and randNbr(100) <= 60 and (kind ~= "pilot" or m.found) -- (he stops and shoots, mostly; at the guns too since 2026-12-29: running past the riflemen he lost whatever the guns did)
                        if not gx or m.relieved then
                            local f = foes()[1]
                            gx, gy = f and f.x - 250 or d.x, f and f.y or d.y
                        end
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
            -- the friends: how often one stands on a man of yours, and how far ahead the first of them is
            local first, best, n = 0, 0, 0
            for i = 1, 6 do if up(T()[i]) then first = math.max(first, T()[i].x) end end
            for _, d in ipairs(T()) do
                if d.faction == "allied" and d.playerControlled ~= 1 and up(d) and d.y < 2000 then
                    n, best = n + 1, math.max(best, d.x)
                    for i = 1, 6 do local o = T()[i] if up(o) and math.sqrt((o.x - d.x) ^ 2 + (o.y - d.y) ^ 2) < 25 then tally.on = tally.on + 1 end end
                end
            end
            if os.getenv("WATCH") and kind == "houses" and s % 40 == 0 then -- (who sits in the next house, and where yours are)
                local line = {}
                for _, d in ipairs(T()) do
                    if (d.faction == "axis" or d.playerControlled == 1) and d.dead ~= 1 and gx and math.abs(d.x - gx) < 500 then
                        line[#line + 1] = ("%s %d,%d %s h%d f%s s%s"):format(d.faction == "axis" and "US" or "me", d.x, d.y, tostring(d.state), d.health, tostring(d.flagged), tostring(d.stealth))
                    end
                end
                say(("  %3d s, %d houses: %s"):format(s, m.taken, table.concat(line, " | ")))
            elseif os.getenv("WATCH") and s % 6 == 0 then -- (WATCH=1: what each friend is at)
                local line = {}
                for _, d in ipairs(T()) do if d.faction == "allied" and d.playerControlled ~= 1 and up(d) and d.y < 2000 then
                    line[#line + 1] = ("%d>%d %s p%s a%.0f sp%s%s"):format(d.x, d.targetx, tostring(d.state), tostring(d.pinned), tonumber(d.actionTimer) or 0, tostring(d.speed), d.gsWarMan and "" or " free") end end
                say(("  %3d s, front %d: %s"):format(s, first, table.concat(line, " | ")))
            end
            if n > 0 and first > 0 then tally.s, tally.lead, tally.men = tally.s + 1, tally.lead + best - first, tally.men + n end
        end
        local won = menuPage == 4 and "won" or menuPage == 5 and "lost" or "NOT OVER"
        say(("  %s, %s on %s: %s after %d s, %d of 6 up, %d Americans at the start%s"):format(kind, unit, W.LEVELS[level].name, won, s, standingMen(), start,
            kind == "relief" and ", saved " .. tostring(m.saved) or kind == "houses" and ", houses " .. tostring(m.taken) or ", silent " .. tostring(m.silent)) .. ((kind == "guns" or m.brit) and (", %d shells, %d men down by blasts"):format(blast.shells, blast.down) .. (m.brit and (m.brit.lost and ", officer dead" or ", officer up") or "") or "") .. (won == "lost" and "; " .. table.concat(said, "|", math.max(1, #said - 2)) or ""))
        return won, s
    end
    if os.getenv("BENCH") then -- (BENCH=1: what a frame's thinking costs with so many soldiers in a fight, no drawing; then the most a co-op card brings)
        for _, n in ipairs({ 20, 40, 60, 80 }) do
            begin("wehr", "counter", 2)
            kill()
            for i = #T(), 7, -1 do table.remove(T(), i) end
            while #T() < n do
                if #T() % 3 == 0 then W.friend("wehr", 1500 + randNbr(500), 60 + randNbr(600)) else W.american(m, 2300 + randNbr(700), 60 + randNbr(600)) end
            end
            for _, d in ipairs(T()) do d.health, d.maxHealth, d.targetx = 90000, 90000, d.x end
            frames(60)
            local t = os.clock()
            frames(300)
            say(("  %d soldiers: %.2f ms a frame"):format(#T(), (os.clock() - t) / 300 * 1000))
        end
        for players = 1, 3 do
            local line = {}
            for _, kind in ipairs({ "blitz", "points", "counter", "hold", "relief", "rearguard", "drop" }) do
                local most, sum, with = 0, 0, 0
                for k = 1, 300 do
                    local o = W.offer(kind, { front = 60, day = 1 + k % 60 })
                    o.map, o.wins = 60 + k % 100, k % 9
                    local card = G.coopWar.scaled(o, players)
                    most, sum = math.max(most, card.us), sum + card.us
                    with = W.friendsFor and W.friendsFor(card) or W.TYPES[kind].friends
                end
                line[#line + 1] = ("%s %.0f/%d+%d"):format(kind, sum / 300, most, with)
            end
            say("  " .. players .. " players, Americans average/most + friends: " .. table.concat(line, ", "))
        end
        love.event.quit(0)
        return
    end
    if os.getenv("PLAY") then -- (KINDS="breakout counter": the same squad in the older missions, to compare with)
        local level, N = tonumber(os.getenv("LEVEL")) or 3, tonumber(os.getenv("N")) or 1
        for kind in (os.getenv("KINDS") or "houses relief guns"):gmatch("%w+") do
            local won, men, n, time = 0, 0, 0, 0
            tally.on, tally.lead, tally.s, tally.men = 0, 0, 0, 0
            for _ = 1, N do for _, unit in ipairs({ "wehr", "volks", "ss" }) do
                local how, s = play(unit, kind, level)
                n, time, men, won = n + 1, time + s, men + standingMen(), won + (how == "won" and 1 or 0)
            end end
            say(("SUM %s%s on %s: won %d of %d, %.1f of 6 up, %d s; friends %.1f alive, on top of yours %.2f a second, the first %d px ahead"):format(os.getenv("OLD") and "OLD " or "",
                kind, W.LEVELS[level].name, won, n, men / n, time / n, tally.men / math.max(1, tally.s), tally.on / math.max(1, tally.s), tally.lead / math.max(1, tally.s)))
        end
        love.event.quit(0)
        return
    end

    -- ---------------------------------------------------------------- how they are dealt
    check(#W.GENERIC == 12, "twelve ordinary missions: " .. table.concat(W.GENERIC, " "))
    for _, u in ipairs(W.UNITS) do
        menuPage = 6
        P.show("units")
        press("gsWarUnit_" .. u.id)
        press("gsWarStart")
        check(W.unitOf().id == u.id, u.id .. ": its war")
        local war, count, before, older, ok = { front = 60, day = 1 }, {}, {}, {}, true
        for _ = 1, 90 do
            local three, now, ordinary, spec = W.three(war), {}, 0, 0
            for _, o in ipairs(three) do
                if now[o.type] then ok = false end
                now[o.type] = true
                local plain = false
                for _, k in ipairs(W.GENERIC) do if k == o.type then plain = true end end
                if plain then
                    ordinary, count[o.type] = ordinary + 1, (count[o.type] or 0) + 1
                    if before[o.type] or older[o.type] then ok = false end
                else spec = spec + 1 end
            end
            before, older = now, before
            ok = ok and #three == 3 and ordinary >= 1 and spec == math.min(2, #(u.spec or {}))
        end
        local kinds = 0
        for _ in pairs(count) do kinds = kinds + 1 end
        local last = {}
        for _, o in ipairs(W.three(war)) do last[#last + 1] = o.type end
        check(ok and kinds == 12, u.id .. ": 90 days, never an ordinary mission of the last two days, all twelve come: " .. kinds .. ", today " .. table.concat(last, " ") .. ", its own " .. table.concat(u.spec or {}, " "))
    end

    -- ---------------------------------------------------------------- three stars for the missions you want (script_warStars.lua)
    local unitThen = player.gsUnit
    for _, case in ipairs({ { "wehr", { rearguard = 3 } }, { "wehr", { rearguard = 2, counter = 1 } }, { "volks", { raid = 1, demo = 1, hold = 1 } },
        { "fj", { rearguard = 3 } }, { "ss", { rearguard = 1, breakout = 1, guns = 1 } }, { "luft", {} } }) do
        player.gsUnit = case[1]
        local war, count, days, ok = { front = 60, day = 1, stars = case[2] }, {}, 4000, true
        for _ = 1, days do
            local seen = {}
            for _, o in ipairs(W.three(war)) do
                ok, seen[o.type] = ok and not seen[o.type], true
                count[o.type] = (count[o.type] or 0) + 1
            end
        end
        local chances, off, sum, words = W.starChances(war), 0, 0, {}
        for _, kind in ipairs(W.GENERIC) do
            local got = 100 * (count[kind] or 0) / days
            off, sum = math.max(off, math.abs(got - chances[kind])), sum + chances[kind]
            if case[2][kind] or #words == 0 then words[#words + 1] = ("%s %.0f%% (said %.0f%%)"):format(kind, got, chances[kind]) end
        end
        local slots = 3 - math.min(2, #(W.unitOf().spec or {}))
        say("  " .. case[1] .. ": " .. table.concat(words, ", "))
        check(ok and off < 3 and math.abs(sum - slots * 100) < 0.01, case[1] .. ": the page's chances are the real ones, off by " .. off .. ", in all " .. sum)
    end
    player.gsUnit = unitThen
    menuPage = 6
    P.show("units")
    press("gsWarUnit_wehr")
    press("gsWarStart")
    local war = player.gsWar
    war.stars = nil
    press("gsWarStars")
    check(P.view == "stars", "MISSION STARS opens the page")
    C.buttons()
    local today = war.offers
    press("gsWarStar_rearguard") press("gsWarStar_rearguard") press("gsWarStar_counter")
    check(war.stars.rearguard == 2 and war.stars.counter == 1 and war.offers == today, "two and one, today's cards stay")
    check(press("gsWarStar_raid") == false and not war.stars.raid, "there is no fourth")
    press("gsWarStar_rearguard")
    check(not war.stars.rearguard and war.stars.counter == 1, "with none left, a click takes them back")
    press("gsWarStar_")
    check(not next((W.starred(war))), "all back")
    for _ = 1, 3 do press("gsWarStar_rearguard") end
    W.STARS[3] = 100
    press("gsWarStar_") for _ = 1, 3 do press("gsWarStar_rearguard") end
    local tomorrow = false
    for _, o in ipairs(war.next) do tomorrow = tomorrow or o.type == "rearguard" end
    W.STARS[3] = 90
    check(tomorrow, "they count from tomorrow on, not from the day after")
    press("menu_back")
    check(P.view == "war", "back to the missions")
    war.over = true
    press("gsWarAgain")
    check(player.gsWar ~= war and player.gsWar.stars.rearguard == 3, "a new war keeps them")
    player.gsWar.stars = nil

    -- (from here on yours are only stood somewhere: one blast among all six was a mission lost)
    local plainSize = squadSize
    squadSize = function(...) return math.max(plainSize(...), 6) end

    -- ---------------------------------------------------------------- HOUSE TO HOUSE
    for _, level in ipairs({ 2, 4 }) do
        begin("wehr", "houses", level)
        local n, inside = 0, 0
        for _, h in ipairs(W.HOUSES) do
            local here = 0
            for _, d in ipairs(foes()) do if math.sqrt((d.x - h[2]) ^ 2 + (d.y - h[3]) ^ 2) < W.HOUSES.inside then here = here + 1 end end
            if here > 0 then n = n + 1 end
            inside = inside + here
        end
        check(n == 6 and inside == #foes() and #foes() >= 12, "level " .. level .. ": Americans in " .. n .. " houses, " .. inside .. " of " .. #foes() .. " inside")
        for _, o in ipairs(player.placeables) do check(not tostring(o.name):find("^trapDoor"), "no trapdoor") end
        for _ = 1, 25 do frames(30) end
        local home = 0
        for _, d in ipairs(foes()) do if d.gsGuardX and math.abs(d.x - d.gsGuardX) + math.abs(d.y - d.gsGuardY) < 120 then home = home + 1 end end
        if home < #foes() - 2 then -- (who isn't)
            for _, d in ipairs(foes()) do if not d.gsGuardX then say(("  %s %s, %s, spec '%s', %s, at %d,%d"):format(tostring(d.tag), tostring(d.name), tostring(d.weapon.tag), tostring(d.spec), tostring(d.state), d.x, d.y)) end end
            say("  " .. table.concat(said, "|", math.max(1, #said - 6)))
        end
        check(home >= #foes() - 2, "and they stay there: " .. home .. " of " .. #foes())
        local h = W.HOUSES[1]
        put(h[2], h[3])
        frames(90)
        check(m.taken == 0, "not while an American is in it")
        for k = 1, 6 do
            local x, y = W.HOUSES[k][2], W.HOUSES[k][3]
            local gone = {}
            for _, d in ipairs(foes()) do if math.sqrt((d.x - x) ^ 2 + (d.y - y) ^ 2) < 160 then gone[#gone + 1] = d end end
            kill(gone)
            local friends = 0
            for _, d in ipairs(T()) do if d.faction == "allied" and d.playerControlled ~= 1 then friends = friends + 1 end end
            for _ = 1, 8 do -- (and whoever comes for it)
                put(x - 30, y)
                if m.taken < k then
                    local more = {}
                    for _, d in ipairs(foes()) do if math.sqrt((d.x - x) ^ 2 + (d.y - y) ^ 2) < 160 then more[#more + 1] = d end end
                    if #foes() - #more > 1 then kill(more) end
                end
                frames(30)
            end
            if m.taken ~= k then
                say("  state " .. player.gameState .. ", page " .. menuPage .. ": " .. table.concat(said, "|", math.max(1, #said - 6)))
                for i = 1, 6 do local d = T()[i] say(("  %s at %d,%d health %s dead %s state %s fire %s"):format(d.name, d.x, d.y, tostring(d.health), tostring(d.dead), tostring(d.state), tostring(d.onFire))) end
            end
            check(m.taken == k, "house " .. k .. " taken: " .. m.taken)
            if k == 1 then
                local now, them = 0, nil
                for _, d in ipairs(T()) do if d.faction == "allied" and d.playerControlled ~= 1 then now = now + 1 them = d end end
                check(now == friends + 2, "two of ours move in: " .. now - friends)
                for _ = 1, 40 do
                    put(x - 30, y)
                    frames(30)
                    if them.dead == 1 or math.abs(them.x - x) < 120 and math.abs(them.y - y) < 100 then break end
                end
                check(math.abs(them.x - x) < 170 and math.abs(them.y - y) < 120, "and are there: " .. math.floor(them.x - x) .. ", " .. math.floor(them.y - y))
            end
            if k == 3 then
                check(heard("They want it back"), "after the third they want it back")
                local loose = 0
                for _, d in ipairs(foes()) do if not d.gsGuardX then loose = loose + 1 end end
                check(loose >= 2 and loose <= 5, loose .. " come for it")
            end
        end
        local left = foes()
        if #left == 0 then
            frames(60)
        else
            local marked = 0
            for _, d in ipairs(left) do if d.gsLast then marked = marked + 1 end end
            check(player.gameState == 0 and marked == #left, "all six are yours, the last " .. #left .. " are marked")
            kill(foes())
            frames(60)
        end
        check(player.gameState ~= 0 and menuPage == 4, "level " .. level .. ": the village won, page " .. menuPage)
    end

    -- ---------------------------------------------------------------- SURROUNDED
    begin("volks", "relief", 3)
    local R = W.RELIEF
    local function trapped() local n = 0 for _, id in ipairs(m.trapped) do for _, d in ipairs(T()) do if d.id == id and d.dead ~= 1 then n = n + 1 end end end return n end -- (wounded for a moment: whole again the next second)
    local all = W.count(m)
    check(trapped() == R.men and #foes() + m.later == all, "eight in the farm, " .. #foes() .. " Americans here and " .. m.later .. " later, " .. all .. " on the card")
    local ring = #foes()
    local function strayed() -- the furthest of them from his place in the farm
        local most = 0
        for _, id in ipairs(m.trapped) do for _, d in ipairs(T()) do if d.id == id and up(d) then
            if math.abs(d.x - R.x) > 400 or math.abs(d.y - 360) > 600 then say(("  strayed: %s %s at %d,%d to %d,%d state %s retreating %s health %s player's %s"):format(tostring(d.faction), tostring(d.name), d.x, d.y, d.targetx, d.targety, tostring(d.state), tostring(d.retreating), tostring(d.health), tostring(d.playerControlled))) end
            most = math.max(most, math.abs(d.x - R.x), math.abs(d.y - 360) - 230) end end end
        return math.floor(most)
    end
    local furthest = 0
    for _ = 1, 60 do put(320, 300) frames(30) furthest = math.max(furthest, strayed()) end
    check(furthest < 230, "and they stay in the farm: the furthest " .. furthest .. " px from its middle")
    check(trapped() == R.men and #foes() >= ring - 1, "a minute: nobody has fallen on either side: " .. trapped() .. ", " .. #foes() .. " of " .. ring)
    for _ = 1, 45 do put(320, 300) frames(30) end
    check(trapped() == R.men - 2 and heard("6 men are left in the farm"), "after 105 s two are gone: " .. trapped())
    local near = {}
    for _, d in ipairs(foes()) do if math.abs(d.x - R.x) < 750 then near[#near + 1] = d end end
    put(R.x - 60, 300)
    frames(60)
    kill(near)
    for _ = 1, 3 do put(R.x - 60, 300) frames(30) end
    check(m.relieved and m.saved == trapped() and heard("We are through"), "through to them: " .. tostring(m.saved) .. " saved")
    local coming = m.later
    furthest = 0
    for _ = 1, 16 do put(R.x - 60, 300) frames(30) furthest = math.max(furthest, strayed()) end
    check(furthest < 230, "after you are through as well: " .. furthest)
    check(m.later == math.floor(coming / 2) and coming >= 4 and heard("Hold the farm") and player.gameState == 0, "then half of " .. coming .. " more come from the front")
    kill(foes())
    for _ = 1, 14 do put(R.x - 60, 300) frames(30) end
    check(m.later == 0 and not W.toCome(m) and heard("Behind us!") and player.gameState == 0, "and the others from behind")
    local marked = 0
    for _, d in ipairs(foes()) do if d.gsLast then marked = marked + 1 end end
    check(marked == #foes() and marked > 0, "all marked: " .. marked .. " of " .. #foes())
    kill(foes())
    for _ = 1, 5 do if player.gameState == 0 then put(R.x - 60, 300) frames(30) end end
    check(player.gameState ~= 0 and menuPage == 4 and heard("They are saved, "), "won: " .. table.concat(said, "|", #said - 3) .. ", page " .. menuPage .. ", " .. player.gameState .. ", line " .. player.endLine)
    squadSize = plainSize
    -- nobody comes
    begin("wehr", "relief", 3)
    local s = 0
    while player.gameState == 0 and s < 400 do put(320, 300) frames(30) s = s + 1 end
    check(menuPage == 5 and heard("Nobody in the farm is left") and s > 200 and s < 300, "nobody comes: lost after " .. s .. " s")

    -- ---------------------------------------------------------------- SILENCE THE GUNS
    squadSize = function(...) return math.max(plainSize(...), 6) end
    for level, guns in pairs({ [2] = 2, [3] = 3, [5] = 4 }) do
        begin("ss", "guns", level)
        local on = 0
        for _, v in ipairs(player.deployedVehicles) do if v.gsBattery and v.driver == 1 and v.gunner == 1 then on = on + 1 end end
        check(on == guns and #m.guns == guns and P.rows(m)[2][2]:find(guns .. " guns"), "level " .. level .. ": " .. on .. " guns, " .. P.rows(m)[2][2])
        local shells, plainFire = {}, germanArtyFire
        germanArtyFire = function(x, y, ...) shells[#shells + 1] = { x, y } return plainFire(x, y, ...) end
        local Q, gap = W.GUNS, W.GUNS.gap[level]
        local function off(p) return math.sqrt((p[1] - m.aimed.x) ^ 2 + (p[2] - m.aimed.y) ^ 2) end
        for _ = 1, Q.first + 5 do put(1000, 300, true) frames(30) end
        check(#shells == guns and gap >= 20, #shells .. " shells in the first round, one every " .. gap .. " s after it")
        for _, p in ipairs(shells) do check(p[1] - 1000 > 200, "the first round falls beside you: " .. math.floor(p[1] - 1000) .. " px off") end
        -- on the move: never right on the man they aim at
        local near, wide, rounds = 1e9, 0, 0
        for r = 1, 8 do
            shells = {}
            m.clock = Q.first + gap * (r + 1) - 1
            put(1000 + (r % 2) * 500, 300, true)
            for i = 1, 6 do T()[i].x, T()[i].targetx = 1000 + (r % 2) * 500, 1000 + (r % 2) * 500 end
            frames(30)
            for _ = 1, 40 do if #shells == 0 then frames(1) end end
            for _, p in ipairs(shells) do rounds, near, wide = rounds + 1, math.min(near, off(p)), math.max(wide, off(p)) end
            if player.gameState ~= 0 then break end
        end
        check(rounds >= 6 * guns and near >= 100 and wide <= Q.wide + 5, ("on the move: %d shells, %.0f to %.0f px off"):format(rounds, near, wide))
        -- standing still: closer every time
        local last
        for r = 1, 6 do
            m.clock = Q.first + gap * (r + 20) - 1
            for i = 1, 6 do local d = T()[i] d.dead, d.health, d.pinned, d.x, d.y, d.targetx, d.targety = 0, 5000, 0, 1000, 300 + i * 8, 1000, 300 + i * 8 end
            frames(45)
            last = m.aimed.wide
        end
        check(last == Q.tight, "standing still, they have the range: " .. tostring(last))
        shells = {}
        for r = 1, 2 do
            m.clock = Q.first + gap * (r + 40) - 1
            put(Q.at[1][1] - 500, 300, true)
            frames(45)
        end
        -- (a man the blast throws about may be further off for a moment)
        check(#shells <= 2 * (guns - 1) + 2, "too near for the first gun: " .. #shells .. " shells")
        germanArtyFire = plainFire
        kill(foes())
        for k = 1, guns do
            for _, v in ipairs(player.deployedVehicles) do
                if v.id == m.guns[k] then
                    if k == 1 then -- (its crew runs from men beside it, as the game has it)
                        for _ = 1, 12 do if m.silent == 0 and player.gameState == 0 then put(v.x - 60, v.y) frames(30) end end
                    else v.health, v.dead = 0, 1 end
                    break
                end
            end
            frames(45)
            check(m.silent == k, "gun " .. k .. " silent: " .. m.silent)
        end
        check(player.gameState == 0 and heard("They want it back:"), "level " .. level .. ": the guns are silent, the Americans want them back")
        for _ = 1, 25 do if player.gameState == 0 then put(3000, 300, true) kill(foes()) frames(30) end end
        check(player.gameState ~= 0 and menuPage == 4 and not W.toCome(m), "level " .. level .. ": all of them beaten, won: page " .. menuPage .. ", " .. player.gameState)
    end

    -- ---------------------------------------------------------------- the friends beside you (script_warFriends.lua)
    local function friendsList() local l = {} for _, d in ipairs(T()) do if d.faction == "allied" and d.playerControlled ~= 1 and up(d) then l[#l + 1] = d end end return l end
    local function nearest(d) -- of your men
        local n = 1e9
        for i = 1, 6 do n = math.min(n, math.sqrt((T()[i].x - d.x) ^ 2 + (T()[i].y - d.y) ^ 2)) end
        return n
    end
    local function line(x) for i = 1, 6 do local d = T()[i] d.dead, d.health, d.pinned, d.x, d.y = 0, 5000, 0, x, 100 + i * 80 d.targetx, d.targety = d.x, d.y end end -- (80 px from man to man)
    begin("wehr", "counter", 2)
    for i = #player.deployedVehicles, 1, -1 do table.remove(player.deployedVehicles, i) end
    player.forest, player.rocks = {}, {}
    kill()
    for _ = 1, 25 do kill() line(2000) frames(30) end
    local list, on, close, back, ahead = friendsList(), 0, 0, 0, 0
    for _, d in ipairs(list) do
        if nearest(d) < 25 then on = on + 1 end
        if nearest(d) < 36 then close = close + 1 end
        if d.x < 1700 then back = back + 1 end
        if d.x > 2060 then ahead = ahead + 1 end
        d.maxHealth, d.health = 5000, 5000
    end
    check(#list == 6 and on == 0 and close <= 1, "a squad that stands: nobody on top of it, " .. on .. " under 25 px, " .. close .. " under 36")
    check(back == 0 and ahead >= 2 and ahead <= 4, "all of them are here, half of them ahead: " .. ahead .. " ahead, " .. back .. " far behind")
    local tight = 0
    for i, d in ipairs(list) do for k = i + 1, #list do if math.sqrt((d.x - list[k].x) ^ 2 + (d.y - list[k].y) ^ 2) < 24 then tight = tight + 1 end end end
    check(tight == 0, "nor on top of each other: " .. tight)
    -- you walk onto one of them: he makes room
    local him = list[1]
    for i = 1, 6 do local d = T()[i] d.x, d.y, d.targetx, d.targety = him.x + 5, him.y + 5 + (i - 1) * 90, him.x + 5, him.y + 5 + (i - 1) * 90 end
    local spot = { him.x, him.y }
    for _ = 1, 8 do kill() for i = 1, 6 do local d = T()[i] d.x, d.y = d.targetx, d.targety end frames(30) end
    check(nearest(him) > 28, "you step on one, he makes room: " .. math.floor(nearest(him)) .. " px, " .. math.floor(math.abs(him.x - spot[1]) + math.abs(him.y - spot[2])) .. " from where he was")
    -- 1500 px further: they run after you
    for _ = 1, 16 do kill() line(3500) frames(30) end
    back = 0
    for _, d in ipairs(friendsList()) do if d.x < 3500 - 450 then back = back + 1 end end
    check(back <= 1, "1500 px on, and 16 s later they are there: " .. back .. " still far behind")
    for _ = 1, 8 do kill() line(3500) frames(30) end
    local fast = 0
    for _, d in ipairs(friendsList()) do if d.gsWalk and d.x > 3400 then fast = fast + 1 end end
    check(fast == 0, "and walk again")
    -- Americans ahead: some go for them, and stop short
    for k = 1, 4 do
        spawnAxisTroops(4300, 100 + k * 100, "")
        local d = T()[#T()]
        d.x, d.y, d.targetx, d.targety, d.health, d.maxHealth, d.gsWarMan, d.detectRange = 4300, 100 + k * 100, 4300, 100 + k * 100, 5000, 5000, true, 0
    end
    local reached = 0
    for _ = 1, 25 do
        line(3500)
        for _, d in ipairs(T()) do if d.faction == "axis" then d.x, d.targetx, d.health, d.pinned = 4300, 4300, 5000, 1 elseif d.playerControlled ~= 1 then d.health, d.pinned = math.max(d.health, 100), 0 end end
        frames(30)
        for _, d in ipairs(friendsList()) do reached = math.max(reached, d.x) end
    end
    check(reached > 3600 and reached < 4150, "they go ahead of you and stop before the Americans: " .. math.floor(reached) .. " of 4300")
    -- a trench: nobody leaves it
    begin("wehr", "rearguard", 2)
    for _ = 1, 25 do kill() for i = 1, 6 do T()[i].health, T()[i].dead = 5000, 0 end frames(30) end
    local out, wide1, wide2 = 0, 1e9, 0
    for _, d in ipairs(friendsList()) do
        if math.abs(d.x - W.TYPES.rearguard.at) > 170 then out = out + 1 end
        wide1, wide2 = math.min(wide1, d.y), math.max(wide2, d.y)
    end
    check(out == 0 and wide2 - wide1 > 250, "in a trench they stay in it, along " .. math.floor(wide2 - wide1) .. " px: " .. out .. " outside")

    -- the briefing and the save
    for _, kind in ipairs({ "houses", "relief", "guns" }) do
        local offer = W.offer(kind, { front = 60 })
        check(#W.TYPES[kind].what < 130 and #P.rows(offer) == 4 and G.coopWar.cleanOffer(offer).type == kind and G.coopWar.mission(kind), kind .. ": on the card, and in co-op")
    end
    begin("wehr", "houses", 2)
    frames(60)
    check(ProfileStore.save("saveMNB3.lua", player), "saved in the middle of it")
    player = ProfileStore.load("saveMNB3.lua")
    frames(60)
    check(W.mission() and W.mission().houses and #W.mission().houses == 6 and player.gameState == 0, "and loaded")

    say(("fieldsGame: %d passed, %d failed"):format(passes, fails))
    love.event.quit(fails == 0 and 0 or 1)
end
