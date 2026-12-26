-- germanSide: how much harder do the Americans' new men and teams make a battle? (script_usMen.lua, script_usTeams.lua) Not a
-- test: it measures. The whole mod in the REAL game, headless: the same battle over and over, each time with something else on.
--   lovec tests/usSideFights        MODE=old (none of it), teams, men (medic, mortarman), all; FIGHTS=6, SEED=5, WAVES=4, GIS=8,
--   COVER=1: your men behind sandbags of the game; MOMENTUM=0: they come without a push (with WAVES=1 GIS=35: the pile an old save has); TEAM="step=120,bound=6": numbers of G.TEAMS; TIMES=1: what the Americans
--   do with their time; SOAK=60: that many of the game's own waves in a row instead (soak.lua)
-- Yours: 18 Wehrmacht riflemen and 2 machine gunners in a line. Theirs: a wave of GIS men every 45 s from 1500 px off, as the
-- crowd brings them, one an MG gunner, two Big Red One. No planes, no shells, no officer (tests/officerFights has him).
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/usSideFights$", "")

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

    local mode = os.getenv("MODE") or "all"
    if mode == "old" or mode == "men" then G.TEAMS.from = 1e9 end
    if mode == "old" or mode == "teams" then G.MEDIC.from, G.MORTARMAN.from = 1e9, 1e9 end
    if os.getenv("SOAK") then
        if mode == "old" then G.HQ.from = 1e9 end
        assert(loadfile(HERE .. "/soak.lua"))()(G, say)
        os.exit(0)
    end
    for k, v in (os.getenv("TEAM") or ""):gmatch("(%w+)=([%d%.]+)") do G.TEAMS[k] = tonumber(v) end
    local waves, gis = tonumber(os.getenv("WAVES")) or 4, tonumber(os.getenv("GIS")) or 8

    local times, away = {}, {}
    local function fight()
        if player.gameType ~= 1 then -- (the last one was lost for good: the game is back in its menu)
            player.gameState, menuPage = 1, 1
            menu_classicButton()
            mnb2SubDeploy1Button()
        end
        player.deployedTroops, player.deployedVehicles, player.delayedAction, player.particles = {}, {}, {}, {}
        player.forest, player.losBlockers, player.groundType, player.lootables, player.buildings, player.placeables = {}, {}, {}, {}, {}, {}
        player.currentWave, player.tp, player.gameState, player.mnb2Miss, player.deployTimer = 40, 99, 0, 0, 0
        G.clearTeams()
        G.works = {}
        local mine, them, raised, teams = {}, {}, 0, 0
        for i = 1, 20 do
            local d = assert(G.enlistFree("wehr", i % 10 == 0 and "gunner" or "rifle"), "a man")
            d.x, d.y = 440 + i % 3 * 50, 30 + i * 32
            d.targetx, d.targety, d.xp, d.shots = d.x, d.y, 5, 0
            mine[i] = d
        end
        if os.getenv("COVER") then
            player.groundType[1] = { name = "sandbag", x = 400, y = 0, width = 200, length = 720, radius = 0, cover = 45, incline = 0, noisy = "no", slowy = "no",
                parts = "no", smoke = "no", water = "no", offSet = 0, midpoint = 0, noiseRange = 0, cheeseID = 1 }
        end
        local far = assert(G.enlistFree("wehr", "rifle")) -- (one far behind who can't die: with nobody left the match is lost)
        far.x, far.y, far.targetx, far.targety, far.health, far.maxHealth = 30, 700, 30, 700, 1e9, 1e9
        local made = G.makeTeam
        G.makeTeam = function(men) teams = teams + 1 return made(men) end
        local r, n = { lost = 0, killed = 0, pinned = 0, shots = 0, through = 0, close = 0, half = 0 }, 0
        for tick = 0, (waves * 45 + 60) * 20 do
            if tick % 900 == 0 and tick / 900 < waves then
                player.currentWave = player.currentWave + 1
                local plain = {}
                for i = 1, gis do
                    spawnAxisTroops(G.ownFrontLine() + 1500, 40 + randNbr(640), "")
                    local d = player.deployedTroops[#player.deployedTroops]
                    if d.tag == "axis" then
                        (i == 1 and G.makeGunner or i <= 3 and G.makeCrowdMan or G.makeCrowd29)(d)
                        if i > 3 and G.plainAmerican(d) then plain[#plain + 1] = d end
                    end
                    d.momentum, d.gsEliteRolled, d.shots = tonumber(os.getenv("MOMENTUM")) or 60, true, 0
                    them[#them + 1] = d
                end
                G.sendSpecialists(plain, 0)
                for _, d in ipairs(mine) do if d.mortar == nil then d.mortar = 0 end end
                for _, d in ipairs(them) do if d.gsRole == "mortar" and d.mortar == 0 then d.mortar = 3 end end
            end
            player.deployTimer, player.mnb2Miss, player.gameState = 0, 0, 0
            love.update(0.05)
            if player.gameType ~= 1 then break end
            n = n + 1
            for _, d in ipairs(them) do -- (what they do with their time, by phase of their team)
                if d.dead == 0 and d.health > 10 then
                    local t = G.teamOf(d)
                    local what = (t and t.phase or "alone") .. ((d.pinned or 0) > 0 and " pinned" or d.gsRout and " runs" or (d.moving or 0) > 0 and " walks" or " stands")
                    times[what] = (times[what] or 0) + 0.05
                    away[what] = (away[what] or 0) + (d.x - 500) * 0.05
                end
            end
            for _, d in ipairs(mine) do if d.dead == 0 and d.health > 10 and (d.pinned or 0) > 0 then r.pinned = r.pinned + 100 / #mine end end
            local close, left = 0, 0 -- (how many are on top of you at once, while half of you stand; when that half is gone)
            for _, d in ipairs(mine) do if d.dead == 0 and d.health > 10 then left = left + 1 end end
            for _, d in ipairs(them) do if d.dead == 0 and d.health > 10 and d.x < 900 then close = close + 1 end end
            if left > 10 then r.close, r.half = math.max(r.close, close), tick / 20 end
        end
        G.makeTeam = made
        for _, d in ipairs(mine) do if d.dead ~= 0 or d.health <= 10 then r.lost = r.lost + 1 end end
        for _, d in ipairs(them) do
            if d.dead ~= 0 or d.health <= 10 then r.killed = r.killed + 1 elseif d.x < 700 then r.through = r.through + 1 end
            if d.gsRaised then raised = raised + 1 end
            r.shots = r.shots + (tonumber(d.shots) or 0)
        end
        r.pinned, r.raised, r.teams = r.pinned / n, raised, teams
        return r
    end

    local fights, sum = tonumber(os.getenv("FIGHTS")) or 6, {}
    for _ = 1, fights do for k, v in pairs(fight()) do sum[k] = (sum[k] or 0) + v / fights end end
    say(("%-5s seed %d: %.1f of your 20 lost, pinned %.0f%% | %.1f of %d Americans down, %.0f shots, %.1f raised, %.1f teams, %.1f in your line, at most %.1f within 400 px at once, more than half of you stand for %.0f s"):format(
        mode, seed, sum.lost, sum.pinned, sum.killed, waves * gis, sum.shots, sum.raised, sum.teams, sum.through, sum.close, sum.half))
    if os.getenv("TIMES") then
        local list = {}
        for what, t in pairs(times) do list[#list + 1] = { what, t } end
        table.sort(list, function(a, b) return a[2] > b[2] end)
        for _, w in ipairs(list) do say(("    %-14s %5.0f s a battle, %4.0f px from your line"):format(w[1], w[2] / fights, away[w[1]] / w[2])) end
    end
    os.exit(0)
end
