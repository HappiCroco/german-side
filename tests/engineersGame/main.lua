-- germanSide: the Americans' combat engineers in the REAL game, headless (the vcBot's headless
-- game from mnb-qm-mods: no window, no sound, the vanilla Lua from vanilla-src).
--   lovec tests/engineersGame
-- Your men hold a line; Americans have been dying on one stretch of the approach; an engineer
-- team comes in, picks a site there that sees your men (not too near them), digs a foxhole and
-- then a trench (the game's own works and cover), and men take places in it.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/german%-side/tests/engineersGame$", "")
local HEADLESS = os.getenv("MNB_HEADLESS") or (WORKSPACE .. "/GitHub/mnb-qm-mods/tools/vcBot/headless.lua")
if not io.open(HEADLESS, "rb") then HEADLESS = HERE .. "/../../../mnb-qm-mods/tools/vcBot/headless.lua" end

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
    -- their leading man already at front + 400: no site further back than 200 behind him
    spawnAxisTroops(front + 400, 360, "")
    local lead = player.deployedTroops[#player.deployedTroops]
    lead.x, lead.targetx = front + 400, front + 400
    local near = G.pickWorkSite()
    print(string.format("with an American at front + 400: site at front + %s", near and tostring(near.x - front) or "none"))
    check(near and near.x <= front + 600, "a site by their leading men, not behind them")
    for i, d in ipairs(player.deployedTroops) do if d == lead then table.remove(player.deployedTroops, i) break end end

    -- an engineer team comes in
    local trench0, fox0 = 0, 0
    for _, d in ipairs(player.deco) do
        if d.name == "trench" then trench0 = trench0 + 1 elseif d.name == "improvisedTrench" then fox0 = fox0 + 1 end
    end
    local barricades0, bunkers0 = 0, 0
    for _, p in ipairs(player.placeables) do if p.name == "barricade" then barricades0 = barricades0 + 1 end end
    for _, b in ipairs(player.buildings) do if b.name == "bunker1" then bunkers0 = bunkers0 + 1 end end
    local barricadeAt
    local made = G.sendEngineers(2, front + 1500)
    check(made == 2, "two engineers")
    local shotguns = 0
    for _, d in ipairs(player.deployedTroops) do
        if d.gsEngineer and d.weapon and d.weapon.tag == "shotgun" then shotguns = shotguns + 1 end
    end
    check(shotguns == 2, "each with the engineer's shotgun")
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
            if w and w.stage >= 1 and not foxAt then
                foxAt = step / 10
                for _, p in ipairs(player.placeables) do if p.name == "barricade" and p.cheeseID == w.cheese then barricadeAt = p end end
            end
            if w and w.stage >= 2 and not trenchAt then trenchAt = step / 10 end
            if trenchAt and step / 10 > trenchAt + 10 then break end
        end
    end)
    check(okRun, "the battle ran: " .. tostring(err))
    local w = G.works[1]
    print(string.format("work: %s; barricade after %s s, bunker after %s s", w and ("x " .. w.x .. " y " .. w.y) or "none",
        tostring(foxAt), tostring(trenchAt)))
    check(w and foxAt and trenchAt, "a barricade, then a wooden bunker")
    check(barricadeAt ~= nil and barricadeAt.x == w.x, "the game's own barricade at the site first")
    check(w and w.smoked and smokeMax > smoke0, "the site was screened with smoke first")
    local trench1, fox1, cover65, barricades1, bunkers1 = 0, 0, false, 0, 0
    for _, d in ipairs(player.deco) do
        if d.name == "trench" then trench1 = trench1 + 1 elseif d.name == "improvisedTrench" then fox1 = fox1 + 1 end
    end
    for _, p in ipairs(player.placeables) do if p.name == "barricade" then barricades1 = barricades1 + 1 end end
    for _, b in ipairs(player.buildings) do if b.name == "bunker1" then bunkers1 = bunkers1 + 1 end end
    for _, g in ipairs(player.groundType) do
        if w and g.cover == 65 and g.cheeseID == w.cheese then cover65 = true end
    end
    check(fox1 == fox0 and trench1 == trench0, "no foxholes or trenches any more (they never went away)")
    check(bunkers1 == bunkers0 + 1 and barricades1 == barricades0, "the game's wooden bunker, the barricade gone for it")
    check(cover65, "with the bunker's cover (65)")
    if w then
        local inPlace = 0
        for _, h in ipairs(w.holders) do
            if math.abs(h.x - w.x) < 40 and math.abs(h.y - w.y) < 110 then inPlace = inPlace + 1 end
        end
        print(string.format("holders: %d, %d in the trench", #w.holders, inPlace))
        check(#w.holders >= 2 and inPlace >= 2, "men hold it")
    end

    -- holding means staying put and shooting (owner, 2026-12-18: "the soldiers in the barricades
    -- or bunkers just keep moving back and forward, they DON'T SHOOT"): 30 s with your men in sight
    if w then
        local watch = {}
        for _, h in ipairs(w.holders) do
            watch[h] = { x = h.x, y = h.y, walked = 0, shots = 0, ammo = h.weapon and h.weapon.ammo or 0 }
        end
        for _ = 1, 300 do
            love.update(0.1)
            for h, s in pairs(watch) do
                s.walked = s.walked + math.sqrt((h.x - s.x) ^ 2 + (h.y - s.y) ^ 2)
                s.x, s.y = h.x, h.y
                local ammo = h.weapon and h.weapon.ammo or 0
                if ammo < s.ammo then s.shots = s.shots + (s.ammo - ammo) end
                s.ammo = ammo
            end
        end
        local walkers, shooters, n = 0, 0, 0
        for h, s in pairs(watch) do
            n = n + 1
            print(string.format("  holder %s: walked %d px, fired %d, %s", tostring(h.id), s.walked, s.shots,
                h.gsHolding == w and "holding" or "let go"))
            if s.walked > 60 then walkers = walkers + 1 end
            if s.shots > 0 then shooters = shooters + 1 end
        end
        check(n >= 2 and walkers == 0, "the holders stay in the bunker (" .. walkers .. " of " .. n .. " walked about)")
        check(shooters >= math.ceil(n / 2), "the holders shoot (" .. shooters .. " of " .. n .. ")")
    end

    -- your men gone from its sight: held a few seconds, then let go (no in-out-in)
    local at = {}
    for _, d in ipairs(mine) do at[d] = { d.x, d.targetx }; d.x, d.targetx = -2000, -2000 end
    for _ = 1, 3 do love.update(1.01) end
    check(w and #w.holders >= 2, "3 s with nothing in sight: still held")
    for _ = 1, 4 do love.update(1.01) end
    check(w and #w.holders == 0, "7 s with nothing in sight: they push on")
    -- your men back in sight at once: the men just let go aren't called back into it
    for d, p in pairs(at) do d.x, d.targetx = p[1], p[2] end
    for _ = 1, 3 do love.update(1.01) end
    check(w and #w.holders == 0, "the men just let go aren't pulled back into it at once: " .. (w and #w.holders or -1))
    -- a man ahead of the work (west, nearer your line) is never pulled back to it
    spawnAxisTroops(w.x - 150, w.y, "")
    local ahead = player.deployedTroops[#player.deployedTroops]
    ahead.x, ahead.y, ahead.targetx, ahead.health = w.x - 150, w.y, w.x - 150, 5000
    love.update(1.01)
    check(not ahead.gsHolding, "a man ahead of the work isn't pulled back into it")
    -- a fresh man behind it is taken
    spawnAxisTroops(w.x + 120, w.y, "")
    local fresh = player.deployedTroops[#player.deployedTroops]
    fresh.x, fresh.y, fresh.targetx, fresh.health = w.x + 120, w.y, w.x + 120, 5000
    love.update(1.01)
    check(fresh.gsHolding == w, "a fresh man behind it takes a place")

    -- a shell on the bunker: the game's destruction takes it and its cover; the work is forgotten
    local okBoom, berr = pcall(destruction, w.x, w.y, 100)
    check(okBoom, "the blast ran: " .. tostring(berr))
    local standing, coverLeft = false, false
    for _, b in ipairs(player.buildings) do if b.cheeseID == w.cheese then standing = true end end
    for _, g in ipairs(player.groundType) do if g.cheeseID == w.cheese then coverLeft = true end end
    check(not standing and not coverLeft, "the bunker and its cover are gone")
    love.update(1.01)
    local still = false
    for _, x in ipairs(G.works) do if x == w then still = true end end
    check(not still, "the work forgotten")
    -- (the engineers have other works by now, 1.0 digs fast: a man near one may be held there)
    check(fresh.gsHolding ~= w, "its men let go")

    print(ok and "engineersGame: all checks pass" or "engineersGame: FAILED")
    love.event.quit(ok and 0 or 1)
end
