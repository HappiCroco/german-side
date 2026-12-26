-- germanSide: do the Americans still fire rockets into a hedge? (script_build.lua G.NO_ROCKET; owner, 2026-12-26) The whole
-- mod in the REAL game, headless: your men in, at the edge of and beside a hedge, eight Americans with launchers that never
-- run empty, a real fight. Once as it was before the rule, once with it, and once at men in the open, who may still get one.
--   lovec tests/hedgeFight        SEED=5
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/hedgeFight$", "")

function love.load()
    local H = assert(loadfile(WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua"))()
    local say = H.print
    H.VANILLA = WORKSPACE .. "/game-versions/current"
    local seed = tonumber(os.getenv("SEED")) or 5
    love.math.setRandomSeed(seed)
    math.randomseed(seed)
    H.install()
    assert(loadfile(BASE .. "tests/panicPatch.lua"))()(H, BASE)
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

    local failed = 0
    local function check(ok, what) if not ok then failed = failed + 1 say("FAIL " .. what) end end

    -- 60 s of it; returns how many rockets were fired, how many of them landed in the hedge, and their gun shots
    local function fight(from, hedge, count)
        player.deployedTroops, player.deployedVehicles, player.delayedAction, player.particles = {}, {}, {}, {}
        player.forest, player.losBlockers, player.groundType, player.lootables, player.buildings, player.placeables = {}, {}, {}, {}, {}, {}
        player.rocks, player.mineField = {}, {}
        player.currentWave, player.tp, player.gameState, player.mnb2Miss, player.tension = 40, 99, 0, 0, 60
        G.clearTeams()
        G.works = {}
        local hx, hy = 900, 360
        local mine, them, places = {}, {}, {}
        local function plant()
            player.forest, player.groundType = {}, {}
            if hedge then G.plantBushes(hx, hy) end
        end
        plant()
        -- in the middle, at the edge the Americans see, just behind it, at its end
        for i, p in ipairs({ { 0, 0 }, { 24, 50 }, { -45, -30 }, { 0, 95 } }) do
            local d = assert(G.enlistFree("wehr", "rifle"), "a man")
            mine[i], places[d] = d, { hx + p[1], hy + p[2] }
        end
        for i = 1, 8 do
            local d
            repeat
                if d then table.remove(player.deployedTroops) end
                spawnAxisTroops(hx + 1000, 100, "")
                d = player.deployedTroops[#player.deployedTroops]
            until G.plainAmerican(d)
            d.gsEliteRolled = true
            if i % 2 == 0 then G.makeBazookaMan(d) end
            them[i], places[d] = d, { hx + from, 120 + i * 53 }
        end
        local rockets, inHedge, shots = 0, 0, 0
        local was = {}
        for tick = 1, 60 * 20 do
            if tick % 20 == 0 and hedge then plant() end -- (what is blown up grows back)
            for i, d in ipairs(them) do
                if i % 2 == 0 then d.shrekShot = 1 elseif d.state == "idle" or d.state == "aim" then d.faust = 1 end
                d.gsHold, d.momentum, d.shots = nil, 0, 0
            end
            for d, p in pairs(places) do
                d.x, d.y, d.targetx, d.targety, d.moving = p[1], p[2], p[1], p[2], 0
                d.health, d.maxHealth, d.dead, d.onFire, d.pinned, d.morale, d.flagged = 5000, 5000, 0, 0, 0, 100, 15
                d.seeksCover, d.patrolTimer = 0, 5
            end
            for _, d in ipairs(mine) do d.inTree = stepInTree(d) and 1 or 0 end
            player.deployTimer, player.mnb2Miss, player.gameState, player.tension = 0, 0, 0, 60
            love.update(0.05)
            for _, d in ipairs(them) do
                if d.state == "bazooka1" and was[d] ~= "bazooka1" then
                    rockets = rockets + 1
                    if math.abs(d.fragx - hx) < 100 and math.abs(d.fragy - hy) < 150 then inHedge = inHedge + 1 end
                end
                shots = shots + (tonumber(d.shots) or 0)
                was[d] = d.state
            end
        end
        return rockets, inHedge, shots
    end

    local rule = G.noRocketAt
    for _, s in ipairs({ { "500 px off", 500 }, { "120 px off", 120 } }) do
        G.noRocketAt = function() return false end
        local before, beforeIn, beforeShots = fight(s[2], true)
        G.noRocketAt = rule
        local now, nowIn, nowShots = fight(s[2], true)
        local open, openIn = fight(s[2], false)
        say(("%s, 8 launchers, 60 s: %d rockets at the hedge before (%d landed in it), %d now (%d) | men in the open: %d (%d)"):format(
            s[1], before, beforeIn, now, nowIn, open, openIn))
        say(("    gun shots at the hedge: %d before, %d now"):format(beforeShots, nowShots))
        check(before > 0, s[1] .. ": the fight shows what the owner saw")
        check(now == 0, s[1] .. ": no rocket at the hedge now")
        if s[2] > G.NO_ROCKET.near then check(open > 0, s[1] .. ": men in the open can still get one")
        else check(open == 0, s[1] .. ": none point blank, in the open either") end
    end
    -- mortarmen 700 px off who see nobody: the game has them shell the men in the hedge all the same. Now they don't; with one of yours
    -- in sight in the open they shell him
    local function shelling(inTheOpen)
        player.deployedTroops, player.deployedVehicles, player.delayedAction, player.particles = {}, {}, {}, {}
        player.forest, player.groundType = {}, {}
        G.plantBushes(900, 360)
        local hidden, seen, guns = {}, nil, {}
        for i = 1, 3 do
            local d = assert(G.enlistFree("wehr", "rifle"), "a man")
            d.x, d.y, d.inTree, d.flagged = 900, 260 + i * 50, 1, 0
            hidden[d] = true
        end
        if inTheOpen then
            seen = assert(G.enlistFree("wehr", "rifle"), "a man")
            seen.x, seen.y, seen.inTree, seen.flagged = 750, 640, 0, 15
        end
        for i = 1, 4 do
            local d
            repeat
                if d then table.remove(player.deployedTroops) end
                spawnAxisTroops(1600, 100, "")
                d = player.deployedTroops[#player.deployedTroops]
            until G.plainAmerican(d)
            G.makeMortarman(d)
            guns[i], d.x, d.y = d, 1600, 200 + i * 80
        end
        local at = { hedge = 0, open = 0 }
        for _ = 1, 400 do
            for _, d in ipairs(guns) do
                d.mortar, d.state, d.fragx = 3, "idle", nil
                combatDecision(d, player.deployedTroops[1 + randNbr(3) - 1])
                if d.state == "mortar1" then
                    local k = seen and math.abs(d.fragx - seen.x) < 125 and "open" or "hedge"
                    at[k] = at[k] + 1
                end
            end
        end
        return at
    end
    G.noRocketAt = function() return false end
    local before = shelling(false)
    G.noRocketAt = rule
    local alone, other = shelling(false), shelling(true)
    say(("mortarmen 700 px off, 1600 decisions: %d volleys at the men in the hedge before, %d now; with a man in sight in the open %d at him, %d at the hedge"):format(
        before.hedge, alone.hedge, other.open, other.hedge))
    check(before.hedge > 50, "the game's rule shells the hedge")
    check(alone.hedge == 0 and other.hedge == 0, "no shell at a man in a hedge nobody sees")
    check(other.open > 50, "they shell the one they see")
    say(failed == 0 and "hedgeFight: all checks pass" or "hedgeFight: FAILED")
    os.exit(failed == 0 and 0 or 1)
end
