-- germanSide: do the Americans' Shermans get into the fight in a Blitz and a Counterattack? (A player, 2026-12-26: "during the blitz mission
-- the americans didn't receive their 2 shermans ... And it happened again".) The REAL game, headless; see tests/warGame for how it starts.
--   lovec tests/warTanksGame          (SEED=n for another run; KIND=blitz or counter for one of them; PACE=px a second the squad walks)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/warTanksGame$", "")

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
    local Briefing = require("includes/campaignBriefing")
    G.makeGunPictures = function() return true end
    local function frames(n) for _ = 1, n do love.update(1 / 30) end end
    local function press(id) P.since = -10 return Briefing.activate(id) end
    menuPage, player.gameState = 1, 1
    frames(2)
    MainMenu.activate("gsWarSide_german")

    -- The squad walks at its own pace and can't die; what is measured is how near each Sherman comes to it, and when.
    local function fight(unit, kind, want, pace)
        if player.gameState == 0 then player.gameState = 1 end
        menuPage = 6
        P.show("units")
        press("gsWarUnit_" .. unit)
        press("gsWarStart")
        local war = player.gsWar
        war.front, war.offers = 60, { W.offer(kind, { front = 60 }), W.offer("breakout", war), W.offer("counter", war) }
        press("gsWarTake_1")
        bcReset()
        for i = 1, 3 do player.bc[i] = { id = ({ 10, 21, 22 })[i] } end
        press("menu_go")
        frames(3)
        if not check(player.gameState == 0, kind .. ": it starts") then return end
        local m, seen, order, at = W.mission(), {}, {}, 350
        local goal, ended = player.endLine, nil
        for s = 1, 420 do
            for i = 1, 6 do
                local d = player.deployedTroops[i]
                d.health, d.dead, d.pinned, d.retreating = d.maxHealth, 0, 0, 0
                d.x, d.targetx = at, at
            end
            at = math.min(goal + 60, at + pace)
            frames(30)
            for _, v in ipairs(player.deployedVehicles) do
                if v.faction == "axis" then
                    if not seen[v.id] then
                        seen[v.id] = { from = v.x, clock = m.clock, near = 1e9, tag = v.tag }
                        order[#order + 1] = seen[v.id]
                    end
                    local t, away = seen[v.id], math.abs(v.x - at)
                    if away < t.near then t.near, t.when, t.x = away, m.clock, v.x end
                    t.last, t.left, t.dead = v.x, v.operationalTimer, v.dead == 1 or (v.health or 0) <= 0
                    if away < 900 and not t.met then t.met = m.clock end
                    t.shells = math.max(t.shells or 0, 87 - (v.cannonAmmo or 87)) -- (it comes with 87)
                end
            end
            if player.gameState ~= 0 then ended = m.clock break end
        end
        say(("  %s at %d px a second: over at %s s, %d Shermans"):format(kind, pace, tostring(ended or "no"), #order))
        local met = 0
        for i, t in ipairs(order) do
            if t.met then met = met + 1 end
            say(("    %d. %s made at %d s, x %d; nearest %d px from the squad (at %d s, x %d); on the squad's screen: %s; shells fired %d; last seen x %d%s"):format(
                i, t.tag, t.clock, t.from, t.near, t.when, t.x, t.met and t.met .. " s" or "NEVER", t.shells, t.last, t.dead and ", knocked out" or ""))
        end
        check(#order >= want and met >= want, ("%s, %d px a second: %d of %d Shermans got into the fight"):format(kind, pace, met, want))
        menu_backButton()
        frames(2)
    end

    local only, one = os.getenv("KIND"), tonumber(os.getenv("PACE"))
    for _, pace in ipairs(one and { one } or { 25, 45 }) do -- (a careful squad, about 6 and a half minutes; a quick one, 3 and a half)
        if only ~= "counter" then fight("wehr", "blitz", 2, pace) end
        if only ~= "blitz" then fight("fj", "counter", 1, pace) end
    end

    say(string.format("warTanksGame: %d passed, %d failed", passes, fails))
    os.exit(fails == 0 and 0 or 1)
end
