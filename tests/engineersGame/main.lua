-- germanSide: the Americans' combat engineers in the REAL game, headless (the vcBot's headless
-- game from mnb-qm-mods: no window, no sound, the vanilla Lua from vanilla-src).
--   lovec tests/engineersGame
-- Your men hold a line; Americans have been dying on one stretch of the approach; an engineer
-- team comes in, picks a site there that sees your men (not too near them), digs a foxhole and
-- then a trench (the game's own works and cover), and men take places in it.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/german%-side/tests/engineersGame$", "")
local HEADLESS = WORKSPACE .. "/GitHub/mnb-qm-mods/tools/vcBot/headless.lua"

function love.load()
    local ok = true
    local H = assert(loadfile(HEADLESS), "no headless game at " .. HEADLESS)()
    local print = H.print
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/vanilla-src")
    love.math.setRandomSeed(21)
    math.randomseed(21)
    H.install()
    H.loadGame()
    menu_classicButton()
    mnb2SubDeploy1Button()
    assert(player.gameState == 0 and player.gameType == 1, "Classic did not start")
    player.gsSide = "german"
    germanSide = { active = function() return player.gameType == 1 end }
    assert(loadfile(BASE .. "script_engineers.lua"))()
    local G = germanSide
    love.update(0.1) -- (a new map: nothing remembered)

    for i = #player.deployedTroops, 1, -1 do
        if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end
    end
    -- your line at x 600, spread down the field, holding still
    local mine = {}
    for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.dead == 0 then mine[#mine + 1] = d end end
    for i, d in ipairs(mine) do
        d.x, d.y = 600, 120 + (i - 1) * 110
        d.targetx, d.targety = d.x, d.y
    end
    local front = alliedFrontLine()
    print(string.format("your line: %d men, front line x %d", #mine, front))

    -- the stretch where Americans have been dying: around x front+700, y 500
    for i = 1, 8 do G.noteDeath(front + 650 + i * 12, 480 + (i % 3) * 20) end
    local t0 = os.clock()
    local site = G.pickWorkSite()
    local took = os.clock() - t0
    print(string.format("the site search took %.0f ms", took * 1000))
    check(took < 0.05, "the search is cheap enough for a frame")
    check(site ~= nil, "a site is found")
    if site then
        local seen, close = G.spotSees(site.x, site.y, mine)
        print(string.format("site: x %d (front + %d), y %d; sees %d of your men", site.x, site.x - front, site.y, seen))
        check(G.deathsNear(site.x, site.y) > 4, "covering the stretch where they died (" .. G.deathsNear(site.x, site.y) .. ")")
        check(seen > 0 and not close, "it sees your men, not too near them")
    end

    -- an engineer team comes in
    local trench0, fox0 = 0, 0
    for _, d in ipairs(player.deco) do
        if d.name == "trench" then trench0 = trench0 + 1 elseif d.name == "improvisedTrench" then fox0 = fox0 + 1 end
    end
    local made = G.sendEngineers(2, front + 1500)
    check(made == 2, "two engineers")
    -- some riflemen in the area, to hold it
    for i = 1, 4 do spawnAxisTroops(front + 1300, 300 + i * 50, "") end
    -- (all of them tough here: this test is about the digging and the holding, not your aim)
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" then d.health, d.maxHealth = 5000, 5000 end
    end
    local smoke0 = 0
    for _, b in ipairs(player.losBlockers) do if b.type == "smoke" then smoke0 = smoke0 + 1 end end
    local foxAt, trenchAt, smokeMax = nil, nil, smoke0
    local okRun, err = pcall(function()
        for step = 1, 900 do -- 90 s
            love.update(0.1)
            local s = 0 -- (the game takes a smoke screen away after 20 s: watched as it goes)
            for _, b in ipairs(player.losBlockers) do if b.type == "smoke" then s = s + 1 end end
            smokeMax = math.max(smokeMax, s)
            local w = G.works[1]
            if w and w.stage >= 1 and not foxAt then foxAt = step / 10 end
            if w and w.stage >= 2 and not trenchAt then trenchAt = step / 10 end
            if trenchAt and step / 10 > trenchAt + 10 then break end
        end
    end)
    check(okRun, "the battle ran: " .. tostring(err))
    local w = G.works[1]
    print(string.format("work: %s; foxhole after %s s, trench after %s s", w and ("x " .. w.x .. " y " .. w.y) or "none",
        tostring(foxAt), tostring(trenchAt)))
    check(w and foxAt and trenchAt, "a foxhole, then a trench")
    check(w and w.smoked and smokeMax > smoke0, "the site was screened with smoke first")
    local trench1, fox1, cover76 = 0, 0, false
    for _, d in ipairs(player.deco) do
        if d.name == "trench" then trench1 = trench1 + 1 elseif d.name == "improvisedTrench" then fox1 = fox1 + 1 end
    end
    for _, g in ipairs(player.groundType) do
        if w and g.cover == 76 and math.abs(g.x + 20 - w.x) < 2 then cover76 = true end
    end
    check(fox1 == fox0 + 1 and trench1 == trench0 + 1, "the game's own works on the map")
    check(cover76, "with the trench's cover (76)")
    if w then
        local inPlace = 0
        for _, h in ipairs(w.holders) do
            if math.abs(h.x - w.x) < 40 and math.abs(h.y - w.y) < 110 then inPlace = inPlace + 1 end
        end
        print(string.format("holders: %d, %d in the trench", #w.holders, inPlace))
        check(#w.holders >= 2 and inPlace >= 2, "men hold it")
    end

    -- your men gone from its sight: they are let go
    for _, d in ipairs(mine) do d.x, d.targetx = -2000, -2000 end
    love.update(1.1)
    check(w and #w.holders == 0, "nothing in sight: they push on")

    print(ok and "engineersGame: all checks pass" or "engineersGame: FAILED")
    love.event.quit(ok and 0 or 1)
end
