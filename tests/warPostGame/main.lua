-- germanSide: an American HQ in a mission (script_warPost.lua) in the REAL game, headless.
--   lovec tests/warPostGame          (SEED=n for another run)
--   HARD=1 LEVEL=1-6 KIND=command or counter   only how much it costs you, nobody giving orders: with its calls and without
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/warPostGame$", "")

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

    local said = {}
    local plainSay = anounceStuff
    function anounceStuff(t, ...) said[#said + 1] = tostring(t) return plainSay(t, ...) end
    local function heard(words) for _, t in ipairs(said) do if t:find(words, 1, true) then return true end end return false end

    -- a mission begun, the clock at 0
    local function begin(unit, kind, level)
        if player.gameState == 0 then player.gameState = 1 end
        menuPage = 6
        P.show("units")
        press("gsWarUnit_" .. unit)
        press("gsWarStart")
        local war = player.gsWar
        war.front, war.mission, player.ui_gameStarted = 60, nil, 0
        war.offers = { W.offer(kind, { front = 60 }), W.offer("breakout", war), W.offer("counter", war) }
        local m = war.offers[1]
        m.level, m.forced = level, { bro = false }
        press("gsWarTake_1")
        bcReset()
        for i, id in ipairs({ 10, 21, 22 }) do player.bc[i] = { id = id } end
        press("menu_go")
        assert(player.gameState == 0, "no battle")
        for i = #player.deployedVehicles, 1, -1 do -- (the map's own guns)
            if player.deployedVehicles[i].faction == "axis" then table.remove(player.deployedVehicles, i) end
        end
        said = {}
        return m
    end
    local function each(faction, fn) for _, d in ipairs(player.deployedTroops) do if d.faction == faction and d.dead ~= 1 and d.health > 10 then fn(d) end end end
    local function theirs(tag) local n = 0 for _, v in ipairs(player.deployedVehicles) do if v.faction == "axis" and (not tag or v.tag == tag) then n = n + 1 end end return n end
    local function byId(id) for _, d in ipairs(player.deployedTroops) do if d.id == id then return d end end end

    if os.getenv("HARD") then
        for _, level in ipairs({ tonumber(os.getenv("LEVEL")) or 4 }) do
            for _, kind in ipairs({ os.getenv("KIND") or "command" }) do
                for _, with in ipairs(os.getenv("MOVE") and { "moving off when warned" } or { false, "standing still" }) do
                    local real, lost, sent, N = W.POST.calls, 0, 0, 8
                    W.POST.calls = with and real or { 0, 0, 0, 0, 0, 0 }
                    love.math.setRandomSeed(seed)
                    math.randomseed(seed)
                    for _ = 1, N do
                        local m = begin("ss", kind, level)
                        for i = 1, 6 do -- (your six near the tent, three and three)
                            local d = player.deployedTroops[i]
                            d.x, d.y = 3600 + (i % 3) * 60, i <= 3 and 220 or 520
                            d.targetx, d.targety = d.x, d.y
                        end
                        local moved = false
                        for _ = 1, 30 * 120 do
                            frames(1)
                            if player.gameState ~= 0 then break end
                            if with == "moving off when warned" and not moved and heard("calling mortars on you") then
                                moved = true
                                for i = 1, 6 do local d = player.deployedTroops[i] d.targetx = d.x - 600 end
                            end
                        end
                        for i = 1, 6 do if player.deployedTroops[i].dead == 1 or player.deployedTroops[i].health <= 10 then lost = lost + 1 end end
                        sent = sent + (type(m.usHq) == "table" and m.usHq.n or 0)
                    end
                    W.POST.calls = real
                    say(("%s, %s, %s: %.1f of 6 lost, %.1f calls"):format(kind, W.LEVELS[level].name, with and "with its calls, " .. with or "without", lost / N, sent / N))
                end
            end
        end
        love.event.quit(0)
        return
    end

    -- everybody unhurt and nobody thinking: only the HQ is looked at
    local function quiet()
        for _, d in ipairs(player.deployedTroops) do
            d.health, d.pinned, d.onFire, d.retreating = math.max(d.health, d.dead == 1 and 0 or d.maxHealth), 0, 0, 0
            if d.state ~= "call" then d.actionTimer, d.targetPointer = 5, 0 end
        end
    end
    local function run(m, seconds, during)
        for _ = 1, seconds * 30 do
            quiet()
            if during then during() end
            frames(1)
            if player.gameState ~= 0 then return false end
        end
        return true
    end
    local function squadAt(x, step)
        for i = 1, 6 do
            local d = player.deployedTroops[i]
            d.x, d.y = x + (i % 2) * step, 100 + (i - 1) * math.min(100, step)
            d.targetx, d.targety = d.x, d.y
        end
    end

    -- ---------------------------------------------------------------- MASTERS: all three, one after the other
    local m = begin("ss", "command", 6)
    squadAt(700, 60)
    run(m, 3)
    local post = m.usHq
    check(type(post) == "table", "the tent has a post")
    local d = byId(post.man)
    check(d and d.name == "Radio operator" and d.gsRole == "radio", "a man took the radio")
    check(not inHQ(d), "an American in it has no table of the game's")
    run(m, 20)
    check(math.abs(d.x - post.x) < 90 and math.abs(d.y - post.y) < 90, ("he stays in the tent: %d, %d"):format(d.x - post.x, d.y - post.y))
    each("axis", function(o) o.radio = 100 end)
    run(m, 40)
    check(post.n == 0 and theirs() == 0, "nothing to answer: no call and no vehicle: " .. post.n .. ", " .. theirs())
    -- mortars at the crowd
    local shells, plainMortars = {}, heavyMortars
    function heavyMortars(x, y, n) shells[#shells + 1] = { x, y, n } end
    squadAt(5000, 60)
    run(m, 3)
    check(heard("calling mortars on you") and #shells == 0, "you are told before anything falls")
    check(d.state == "call", "he is at the handset: " .. tostring(d.state))
    run(m, 8)
    check(#shells == 1 and math.abs(shells[1][1] - 5000) < 120 and post.used.mortars, "then the shells come, where you stood")
    -- the lorry, once half of them are down, not before the wait is over
    local n, kept = 0, {}
    each("axis", function(o) n = n + 1 if o == d then return end kept[#kept + 1] = o end)
    for i = 1, math.ceil(n / 2) + 1 do local o = kept[i] for k, t in ipairs(player.deployedTroops) do if t == o then table.remove(player.deployedTroops, k) break end end end
    run(m, 30)
    check(post.n == 1 and theirs() == 0, "one at a time")
    run(m, 45)
    check(heard("asking for more men") and theirs("opel") == 1, "a lorry: " .. theirs("opel"))
    for _, v in ipairs(player.deployedVehicles) do if v.tag == "opel" then check(#v.passengers == 6 and v.x < 9000, "6 men in it: " .. #v.passengers .. ", at " .. v.x) end end
    -- a tank destroyer, only once you have a tank (your squad out of the way: it shot the last man near the tent)
    squadAt(700, 60)
    run(m, 70)
    check(post.n == 2, "no tank of yours, no M10: " .. post.n)
    spawnStuart()
    local mine = player.deployedVehicles[#player.deployedVehicles]
    mine.x, mine.targetx, mine.operationalTimer = 600, 600, 900
    check(mine.faction == "allied" and mine.armor >= 2, "a tank of yours")
    run(m, 12, function() mine.health = mine.maxHealth end)
    check(heard("tank destroyer") and theirs("stug") == 1, "an M10: " .. theirs("stug"))
    run(m, 100, function() mine.health = mine.maxHealth end)
    check(post.n == 3 and theirs("kubel") + theirs("sdkfz") == 0, "three calls and no more, and no jeep or half-track: " .. post.n)
    heavyMortars = plainMortars

    -- ---------------------------------------------------------------- stopped in the middle of a call
    local function called(unit, kind, level) -- until he is on the line
        local q = begin(unit, kind, level)
        run(q, 46)
        squadAt(5000, 60)
        run(q, 3)
        return q, type(q.usHq) == "table" and byId(q.usHq.man)
    end
    shells = {}
    function heavyMortars(x, y, k) shells[#shells + 1] = { x, y, k } end
    local q, op = called("ss", "command", 1)
    check(op and q.usHq.calling, "on the line")
    for k, t in ipairs(player.deployedTroops) do if t == op then table.remove(player.deployedTroops, k) break end end
    run(q, 15)
    check(#shells == 0 and not q.usHq.used.mortars, "killed: nothing comes")
    run(q, 35)
    check(q.usHq.n == 1 and #shells == 1, "another man takes the radio later: " .. q.usHq.n)
    run(q, 90)
    check(q.usHq.n == 1, "EASY: one call: " .. q.usHq.n)
    q, op = called("ss", "command", 3)
    check(op and q.usHq.calling, "on the line again")
    shells = {}
    for i = #player.groundType, 1, -1 do if player.groundType[i].cheeseID == q.usHq.tent then table.remove(player.groundType, i) end end
    run(q, 20)
    check(#shells == 0 and heard("Their HQ has gone silent"), "the tent blown up: silent")
    q, op = called("ss", "command", 3)
    player.counterIntelTimer = 50
    shells = {}
    run(q, 9)
    check(#shells == 0 and heard("gets no answer"), "your intelligence man on their line: no answer")
    player.counterIntelTimer = 0

    -- ---------------------------------------------------------------- where there is none
    q = begin("luft", "alliance", 3)
    run(q, 5)
    check(not q.usHq, "none in the Uneasy Alliance")
    q = begin("volks", "rearguard", 3) -- (their tent is your own)
    run(q, 5)
    check(not q.usHq or q.usHq.x > 3000, "your own tent isn't theirs")
    -- and how often an ordinary mission has one
    local with, all, tents = 0, 40, 0
    for k = 1, all do
        q = begin("wehr", ({ "breakout", "counter", "blitz" })[k % 3 + 1], 3)
        frames(75)
        if q.usHq then with = with + 1 end
        for _, b in ipairs(player.buildings) do if b.name == "tent" then tents = tents + 1 end end
    end
    local cards, have = 0, 0
    for map = 5, 330 do
        for kind in pairs({ breakout = 1, counter = 1, blitz = 1 }) do
            cards = cards + 1
            if W.hasPost({ type = kind, map = map, level = map % 4 + 1, friend = "wehr" }) then have = have + 1 end
        end
    end
    check(math.abs(have / cards - W.POST.chance / 100) < 0.05 and with >= 4, ("about one in three: %d of %d cards, %d of 40 fields"):format(have, cards, with))
    -- on the field as the card says it, and in the briefing
    q = begin("wehr", "breakout", 2)
    q.forced.post = true
    check(W.hasPost(q) and W.rumour(q):find("American HQ") ~= nil, "the briefing says so: " .. W.rumour(q))
    q.forced.post = false
    check(not W.hasPost(q) and not W.rumour(q):find("American HQ"), "and not when there is none")
    say("  tents on them, anybody's: " .. tents)
    say(("  the Wehrmacht's ordinary missions with an American HQ on the field: %d of %d"):format(with, all))

    say(("warPostGame: %d passed, %d failed"):format(passes, fails))
    love.event.quit(fails == 0 and 0 or 1)
end
