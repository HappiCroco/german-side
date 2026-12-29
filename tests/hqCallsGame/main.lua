-- germanSide: calling support from an HQ tent in the campaign (script_hqCalls.lua), in the REAL game, headless.
-- The two lines qm.toml patches into the game's ai.lua (the chance of a try, and asking G.radioCall first) are put in here as
-- QuarterMaster does, since the headless game runs no patches. See tests/warGame for how the game is started.
--   lovec tests/hqCallsGame          (SEED=n for another run)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/hqCallsGame$", "")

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
    -- the patched ai.lua: each pattern and payload as qm.toml has it
    local toml, ai = H.readFile(BASE .. "qm.toml"), H.readFile(H.VANILLA .. "/includes/ai.lua")
    for _, id in ipairs({ "germanSide-callChance", "germanSide-radioCalls" }) do
        local from = assert(toml:find('id = "' .. id .. '"', 1, true), id)
        local pattern = toml:match('pattern = "([^\n]*)"\r?\n', from)
        local payload = toml:match('payload = "([^\n]*)"\r?\n', from)
        if toml:match('position = "(%w+)"', from) == "after" then payload = pattern .. "\n" .. payload end
        local a, b = ai:find(pattern, 1, true)
        check(a and not ai:find(pattern, b, true), id .. " fits the game once")
        ai = ai:sub(1, a - 1) .. payload .. ai:sub(b + 1)
    end
    package.preload["includes/ai"] = function() return assert(loadstring(ai, "@includes/ai.lua"))() end
    assert(loadstring(H.readFile(H.VANILLA .. "/main.lua"), "@main.lua"))()
    for k, v in pairs(_G) do
        if type(k) == "string" and k:match("^steam") and type(v) == "function" then _G[k] = function() end end
    end
    for name in toml:gmatch('require%("includes/mods/germanSide/(%w+)"%)') do
        assert(loadfile(BASE .. "script_" .. name .. ".lua"), "script_" .. name)()
    end
    love.load()
    local G = germanSide
    local W, P, HQ, C = G.war, G.warPages, G.hqCalls, G.HQ_CALLS
    local Briefing = require("includes/campaignBriefing")
    G.makeGunPictures = function() return true end
    local mx, my = 0, 0
    love.mouse.getPosition = function() return mx, my end
    love.mouse.getX = function() return mx end
    love.mouse.getY = function() return my end
    love.mouse.isDown = function() return false end
    local function frames(n) for _ = 1, n do love.update(1 / 30) end end
    local function press(id) P.since = -10 return Briefing.activate(id) end
    local function T() return player.deployedTroops end
    menuPage, player.gameState = 1, 1
    frames(2)
    MainMenu.activate("gsWarSide_german")

    local function start(unit, kind)
        if player.gameState == 0 then player.gameState = 1 end
        menuPage = 6
        P.show("units")
        press("gsWarUnit_" .. unit)
        press("gsWarStart")
        local war = player.gsWar
        war.front, war.offers = 60, { W.offer(kind, { front = 60 }), W.offer("breakout", war), W.offer("counter", war) }
        war.offers[1].forced = {} -- (the plain 29th)
        press("gsWarTake_1")
        for i = 1, 3 do player.bc[i] = { id = ({ 10, 21, 22 })[i] } end
        press("menu_go")
        frames(3)
        showFaces = 1
        return check(player.gameState == 0, unit .. ", " .. kind .. ": it starts") and war.mission
    end
    local function tentOf() for _, b in ipairs(player.buildings) do if b.name == "tent" and HQ.at(b.x, b.y) then return b end end end
    local function click(x, y, button) -- on the field, as the game takes one
        mx, my = x - player.screenx, y - player.screeny
        buttons = {}
        buttonEngine(0.06)
        love.mousepressed(mx, my, button, false, 1)
        love.mousereleased(mx, my, button, false, 1)
    end
    local function menuClick(i)
        local rx, ry, rw, rh = HQ.row(i)
        click(rx + rw / 2 + player.screenx, ry + rh / 2 + player.screeny, 1)
    end
    local function away() for _, d in ipairs(T()) do if d.faction == "axis" then d.x, d.targetx = 6500, 6500 end end end

    -- ---------------------------------------------------------------- the Volkssturm's own tent
    check(HQ.brief(W.UNIT.wehr) == nil and HQ.brief(W.UNIT.volks):find("Your HQ tent") and HQ.brief(W.UNIT.ss):find("American HQ") and HQ.brief(W.UNIT.jager):find("If you find"),
        "the briefing's lines")
    local m = start("volks", "breakout")
    local tent = tentOf()
    if not check(tent, "an HQ of their own") then return say("no tent") end
    away()
    player.masterScreenx, player.screenx = math.max(0, tent.x - 640), math.max(0, tent.x - 640)
    local function out() for i = 1, 6 do local d = T()[i] d.x, d.y = tent.x + 400, 100 + i * 80 d.targetx, d.targety, d.callID, d.health = d.x, d.y, 0, d.maxHealth end end
    local function inside(i) local d = T()[i] d.x, d.y, d.targetx, d.targety = tent.x, tent.y, tent.x, tent.y d.pinned, d.state = 0, "idle" return d end
    out()
    click(tent.x, tent.y + 45, 1)
    check(not HQ.open, "a left click on it opens nothing")
    mouseOverIconId = 2 -- (left over from a look at a portrait)
    click(tent.x, tent.y + 45, 2)
    check(HQ.open == tent, "a right click opens the list")
    local man, why = HQ.state(tent)
    check(not man and why == "Put a man inside to call", "nobody inside: " .. tostring(why))
    menuClick(3)
    check(mousePrompt == 0 and HQ.open, "and no call")
    mouseOverIconId = 2 -- (left over from a look at a portrait)
    click(tent.x, tent.y + 45, 2)
    check(not HQ.open, "a second right click closes it")

    local d = inside(2)
    d.xp = 0
    frames(40)
    check(m.hqTold, "told once, the first time a man is in one")
    check(HQ.state(tent) == d, "he is the one to call")
    check(G.callChance(d) == 50 and G.callChance(T()[1]) == nil, "a new man inside: 50% a try; outside as the game has it")
    d.xp = 20
    check(G.callBonus(d) == 30 and G.callBonus(T()[1]) == 0, "what the game adds to his 20 for it: " .. G.callBonus(d))
    d.xp = 80
    check(G.callChance(d) == 80, "an old hand keeps his own")
    d.xp = 0
    -- a man under the mouse comes first
    click(d.x, d.y, 2)
    check(not HQ.open, "a right click on the man is his, not the HQ's")
    local before = { T()[1].targetx, T()[1].targety }

    -- each call: the list, the click, his call getting through, what comes, the wait
    local COMES = { [1] = "alliedStrafe", [2] = "alliedBomb", [3] = "alliedArtyFire", [5] = "germanSmokeFire", [4] = "alliedObserve" }
    for i, c in ipairs(C.calls) do
        d = inside(2)
        check(HQ.wait(i) == 0, c.name .. " is ready")
        mouseOverIconId = 2 -- (left over from a look at a portrait)
    click(tent.x, tent.y + 45, 2)
        check(HQ.open == tent, c.name .. ": the list")
        menuClick(i)
        check(not HQ.open, c.name .. ": it closes")
        if c.prompt then
            check(mousePrompt == c.prompt and mousePrompter == d.id, c.name .. ": where? " .. tostring(mousePrompt))
            frames(2)
            click(player.screenx + 1000, 300, 1)
            frames(1)
            check(d.callID == c.id or d.callID == 0, c.name .. ": he calls, " .. tostring(d.callID))
        end
        player.delayedAction = {}
        local came, tries = 0, 0
        for _ = 1, 60 * 30 do
            inside(2)
            away() -- (they walk back and shoot him: on some seeds he was dead before his call got through)
            d.health = d.maxHealth
            frames(1)
            tries = tries + 1
            for _, a in ipairs(player.delayedAction) do if a.action == COMES[c.id] then came = came + 1 end end
            if came > 0 then break end
        end
        check(came > 0, c.name .. " comes, after " .. math.floor(tries / 30) .. " s")
        local wait = HQ.wait(i)
        check(wait > c.wait - 10 and wait <= c.wait, c.name .. ": again in " .. wait .. " of " .. c.wait .. " s")
        local ok = HQ.call(i, tent)
        check(ok == false and mousePrompt == 0, c.name .. ": not at once")
    end
    check(T()[1].targetx == before[1] and T()[1].targety == before[2], "no click of all that sent anybody off")
    player.missionTime = player.missionTime + 400
    player.timerCall1, player.timerCall2 = 0, 0
    for i, c in ipairs(C.calls) do check(HQ.wait(i) == 0, c.name .. " is back") end

    -- the caller walks out: the game cancels it, and it costs nothing
    d = inside(2)
    check(HQ.call(3, tent), "a barrage asked for")
    frames(2)
    click(player.screenx + 1000, 300, 1)
    out()
    d.callID, d.gsHqCall = 3, 3
    for _ = 1, 400 do frames(1) if d.callID == 0 then break end end
    frames(40)
    check(d.callID == 0 and not d.gsHqCall and HQ.wait(3) == 0, "he walked out: cancelled, " .. tostring(d.callID) .. ", wait " .. HQ.wait(3))
    -- another order instead of the click
    d = inside(2)
    HQ.call(1, tent)
    mousePrompt = 0
    frames(2)
    check(d.callID == 0 and not d.gsHqCall, "the order dropped: no call")
    -- Americans near, and the tent blown up
    local yank
    for _, e in ipairs(T()) do if e.faction == "axis" and e.dead ~= 1 and e.health > 10 then yank = e end end
    yank.x, yank.y = tent.x + 200, tent.y
    man, why = HQ.state(tent)
    check(not man and why == "Drive them off first", "with an American near: " .. tostring(why))
    yank.x = 6500
    mouseOverIconId = 2 -- (left over from a look at a portrait)
    click(tent.x, tent.y + 45, 2)
    check(HQ.open == tent, "open")
    W.clear(tent.x - 260, tent.x + 260)
    buttons = {}
    buttonEngine(0.06)
    check(not HQ.open and not HQ.at(tent.x, tent.y), "blown up: the list goes with it")

    -- ---------------------------------------------------------------- the SS and the American one; a radio man in a tent
    m = start("ss", "breakout")
    tent = nil -- (the map may have one of its own as well)
    for _, b in ipairs(player.buildings) do if b.name == "tent" and b.x > 2000 and HQ.at(b.x, b.y) then tent = tent or b end end
    check(tent, "an American HQ for the SS, far out: " .. tostring(tent and tent.x))
    away()
    d = inside(1)
    check(HQ.state(tent) == d, "theirs works as well once they are gone")
    -- the Americans' own support, on the Americans: ten of them round the spot, your men 1,300 px nearer
    check(HQ.american() and #HQ.list() == 6 and HQ.brief(W.UNIT.brand) == HQ.brief(W.UNIT.ss), "an American list for the SS and the Brandenburgers")
    for _, c in ipairs(C.american) do check(io.open(H.VANILLA .. "/" .. c.file .. ".png", "rb"), c.name .. ": the game has its picture") end
    player.masterScreenx, player.screenx = tent.x - 640, tent.x - 640
    local yanks = {}
    for _, e in ipairs(T()) do if e.faction == "axis" and e.dead ~= 1 and e.health > 10 and #yanks < 10 then yanks[#yanks + 1] = e end end
    while #yanks < 10 do spawnAxisTroops(6500, 300, "") yanks[#yanks + 1] = T()[#T()] end
    local spot, HIT = tent.x + 1300, { strafe = 1, bombs = 2, rockets = 2, artillery = 1, mortars = 1, report = 0 }
    -- every blast and where it lands: near the spot, or near your men (900 px away; the Americans there also shoot and throw)
    local plainExplosion, blasts = createExplosion, {}
    function createExplosion(tag, x, y, ...) blasts[#blasts + 1] = { tag = tostring(tag), x = tonumber(x) or 0 } return plainExplosion(tag, x, y, ...) end
    local ONLY = os.getenv("ONLY") -- (one call's key; "none": the same fight without any call, to compare with)
    local ROUNDS = ONLY and 4 or 2
    for i, c in ipairs(C.american) do if not ONLY or ONLY == c.key or ONLY == "none" and i == 1 then
        local down, ownHurt, tries, flagged = 0, 0, 0, 0
        blasts = {}
        player.counterIntelTimer, player.scoutPlaneCover = 60, 60 -- (your Abwehr man and your Storch don't send them off)
        for round = 1, ROUNDS do
            away() -- (the others: one of them near the tent and nobody may call)
            for k, e in ipairs(yanks) do
                e.dead, e.health, e.maxHealth, e.faction, e.flagged, e.retreating = 0, 90, 90, "axis", 0, 0
                e.x, e.y = spot + (k - 5.5) * 25, 300 + (k % 3 - 1) * 60
                e.targetx, e.targety = e.x, e.y
                local there = false
                for _, t in ipairs(T()) do if t == e then there = true end end
                if not there then T()[#T() + 1] = e end
            end
            for k = 1, 6 do T()[k].health, T()[k].dead, T()[k].xp = T()[k].maxHealth, 0, 100 end
            out()
            d = inside(1)
            m.hqCalls, mousePrompt, player.delayedAction = {}, 0, {}
            local _, no = HQ.state(tent)
            if no == "It is blown up" then -- (a stray shell of the round before: another one in its place)
                tent = W.tent(tent.x, 330)
                d = inside(1)
                _, no = HQ.state(tent)
            end
            check(ONLY == "none" or HQ.call(i, tent), c.name .. " called, " .. tostring(no))
            if c.prompt and ONLY ~= "none" then
                check(mousePrompt == c.prompt, c.name .. " asks where")
                mousePromptLock = 0 -- (as after the click on the list)
                frames(2)
                player.screenx = spot - 640
                click(spot, 300, 1)
            end
            for t = 1, 45 * 30 do
                for k = 2, 6 do T()[k].targetx, T()[k].targety = T()[k].x, T()[k].y end
                for _, e in ipairs(yanks) do if e.health > 10 then e.targetx, e.targety, e.x = e.x, e.y, math.max(spot - 200, math.min(spot + 200, e.x)) end end
                inside(1)
                T()[1].health, T()[1].dead = T()[1].maxHealth, 0
                frames(1)
                if HQ.wait(i) > 0 and tries < round then tries = round end
            end
            for _, e in ipairs(yanks) do
                if e.dead == 1 or e.health < 90 then down = down + 1 end
                if (e.flagged or 0) > 0 then flagged = flagged + 1 end
            end
            for k = 2, 6 do if T()[k].health < T()[k].maxHealth then ownHurt = ownHurt + 1 end end
        end
        local close, near, farthest = 0, {}, 0
        for _, b in ipairs(blasts) do
            if math.abs(b.x - spot) <= 500 then close, farthest = close + 1, math.max(farthest, math.abs(b.x - spot)) end
            if math.abs(b.x - (spot - 900)) <= 250 then near[b.tag] = (near[b.tag] or 0) + 1 end
        end
        local list = {}
        for tag, n in pairs(near) do list[#list + 1] = n .. " " .. tag end
        say(("  %-13s %.1f of 10 Americans round the spot hit, %d of your %d a screen away; blasts: %d there (up to %d px off), by your men: %s"):format(
            ONLY == "none" and "(no call)" or c.name, down / ROUNDS, ownHurt, 5 * ROUNDS, close, farthest, #list > 0 and table.concat(list, ", ") or "none"))
        if ONLY ~= "none" then
            check(tries >= ROUNDS - 1, c.name .. ": gets through, " .. tries) -- (the round of the last one: they fight meanwhile, and a pinned man doesn't call)
            check(down / ROUNDS >= HIT[c.key], ("%s: %.1f of 10 Americans hit"):format(c.name, down / ROUNDS))
            if c.key == "report" then check(flagged >= 7.5 * ROUNDS, "REPORT shows them: " .. flagged .. " of " .. 10 * ROUNDS) end
        end
    end end
    createExplosion = plainExplosion
    player.bcModAxisNoAir = 100
    m.hqCalls, player.delayedAction = {}, {}
    d = inside(1)
    d.xp, d.callID, d.callx, d.cally, d.gsHqCall = 100, 3, spot, 300, "strafe"
    check(G.radioCall(d) == true, "a day without American planes")
    local flying = 0
    for _, a in ipairs(player.delayedAction) do if a.action == "createExplosion" then flying = flying + 1 end end
    check(flying == 0, "none comes: " .. flying)
    player.bcModAxisNoAir = 0
    m = start("wehr", "breakout")
    tent = W.tent(900, 360)
    away()
    T()[3].spec, T()[2].xp = "comms", 90
    inside(2)
    d = inside(3)
    check(HQ.state(tent) == d, "a radio man goes before an old hand")
    player.timerCall1 = 100
    check(HQ.wait(1) == 100, "a plane a radio man has just called isn't there twice: " .. HQ.wait(1))
    -- not in co-op yet, not in the American campaign
    local plainOpen = G.coopProfileOpen
    G.coopProfileOpen = function() return "campaign" end
    mouseOverIconId = 2 -- (left over from a look at a portrait)
    click(tent.x, tent.y + 45, 2)
    check(not HQ.open and G.callChance(d) == nil, "not in co-op yet")
    G.coopProfileOpen = plainOpen

    say(string.format("hqCallsGame: %d passed, %d failed", passes, fails))
    os.exit(fails == 0 and 0 or 1)
end
