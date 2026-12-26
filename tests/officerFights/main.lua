-- germanSide: does an American officer change a fight? (script_usOfficers.lua) Not a test: it measures. The whole mod in the REAL
-- game, headless: the same fight over and over, with an officer who gives his orders and one who keeps his mouth shut.
--   lovec tests/officerFights        FIGHTS=8 (of each), SEED=5, SECONDS=90, GIS=8, ORDERS="stand=20,run=5" (numbers of G.ORDERS)
--   MEN=29 or MEN=bro: all of them 29th, or all Big Red One, without orders; GUN=m3: every one with this gun; SKILL=0: the
--   Big Red One's combat skill above the 29th's; IMMUNE=1: the old hold fast, nobody breaks; TOUGH=1: your men can't die (to count routs); LED=1: only
--   fights with orders; HOLD="pinResist=0": numbers of G.HOLD. (Look at the routs, what the player
--   gets his TP from. Look at how long your men are pinned too, not only at who dies.)
-- Yours: 12 Wehrmacht riflemen and 2 machine gunners in a line, in the open. Theirs: GIS men as the crowd brings them, and the
-- officer (16 of them kill all 14 of yours, with or without orders: an even fight is about 8).
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/officerFights$", "")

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
    for k, v in (os.getenv("ORDERS") or ""):gmatch("(%w+)=([%d%.]+)") do G.ORDERS[k] = tonumber(v) end

    local seconds, gis = tonumber(os.getenv("SECONDS")) or 90, tonumber(os.getenv("GIS")) or 8
    local men, gun = os.getenv("MEN"), os.getenv("GUN")
    if os.getenv("SKILL") then G.CROWD_MAN.skill = tonumber(os.getenv("SKILL")) end
    if os.getenv("IMMUNE") then -- (hold fast as it was until 2026-12-26: nobody who holds fast breaks, and a charge gives 40 morale)
        local plain = G.unbreakable
        G.unbreakable = function(d) return (tonumber(d.gsHoldFast) or 0) > 0 or plain(d) end
        G.HOLD.pinResist, G.ORDERS.morale = 0, 40
    end
    local states, orders = { [false] = {}, [true] = {} }, {}
    local realGive = G.giveOrder
    G.giveOrder = function(o) local r = realGive(o) if r then orders[r] = (orders[r] or 0) + 1 end return r end

    for k, v in (os.getenv("HOLD") or ""):gmatch("(%w+)=([%d%.]+)") do G.HOLD[k] = tonumber(v) end
    local kinds = men and { false } or os.getenv("LED") and { true } or { false, true }

    local function fight(led)
        player.deployedTroops, player.deployedVehicles, player.delayedAction, player.particles = {}, {}, {}, {}
        player.forest, player.losBlockers, player.groundType, player.lootables = {}, {}, {}, {}
        player.currentWave, player.tp = 40, 99
        local mine, them = {}, {}
        for i = 1, 14 do
            local d = assert(G.enlistFree("wehr", i % 7 == 0 and "gunner" or "rifle"), "a man")
            d.x, d.y = 440 + i % 3 * 50, 40 + i * 45
            d.targetx, d.targety, d.xp, d.shots = d.x, d.y, 5, 0
            if os.getenv("TOUGH") then d.health, d.maxHealth = 1e6, 1e6 end
            mine[i] = d
        end
        local far = assert(G.enlistFree("wehr", "rifle")) -- (one far behind who can't die: with nobody left the match is lost)
        far.x, far.y, far.targetx, far.targety, far.health, far.maxHealth = 30, 700, 30, 700, 1e9, 1e9
        for i = 1, gis do
            spawnAxisTroops(1150, 40 + i * 640 / gis, "")
            local d = player.deployedTroops[#player.deployedTroops]
            if d.tag == "axis" then
                if men then
                    (men == "bro" and G.makeCrowdMan or G.makeCrowd29)(d)
                    if gun then weaponCreator(d.weapon, gun) end
                else
                    (i == 1 and G.makeGunner or i % 4 == 0 and G.makeCrowdMan or G.makeCrowd29)(d)
                end
            end
            d.momentum, d.gsEliteRolled, d.shots = 60, true, 0
            them[i] = d
        end
        local boss = assert(G.spawnOfficer(1210, 360))
        boss.germRank = 2
        if not led then boss.gsOrderWait = 1e9 end
        local r = { lost = 0, left = 0, mine = 0, theirs = 0, near = 0, routs = 0, pinned = 0, boss = 0 }
        local was, n = {}, 0
        for _ = 1, seconds * 20 do
            player.deployTimer, player.mnb2Miss, player.gameState = 0, 0, 0
            love.update(0.05)
            n = n + 1
            local nearest = 1e9
            for _, d in ipairs(them) do
                if d.dead == 0 and d.health > 10 then
                    nearest = math.min(nearest, d.x - 500)
                    local what = (d.moving or 0) > 0 and "moving" or (d.pinned or 0) > 0 and "pinned" or tostring(d.state)
                    states[led][what] = (states[led][what] or 0) + 1
                end
                if d.gsRout and not was[d] then r.routs = r.routs + 1 end
                was[d] = d.gsRout ~= nil
            end
            if boss.dead == 0 then r.boss = r.boss + 0.05 end
            r.near = r.near + math.min(nearest, 1500)
            for _, d in ipairs(mine) do if (d.pinned or 0) > 0 then r.pinned = r.pinned + 100 / #mine end end
        end
        for _, d in ipairs(mine) do
            if d.dead ~= 0 or d.health <= 10 then r.lost = r.lost + 1 end
            r.mine = r.mine + (d.shots or 0)
        end
        for _, d in ipairs(them) do
            if d.dead == 0 and d.health > 10 then r.left = r.left + 1 end
            r.theirs = r.theirs + (d.shots or 0)
        end
        r.near, r.pinned = r.near / n, r.pinned / n
        return r
    end

    local fights = tonumber(os.getenv("FIGHTS")) or 8
    local sums = { [false] = {}, [true] = {} }
    for _ = 1, fights do
        for _, led in ipairs(kinds) do for k, v in pairs(fight(led)) do sums[led][k] = (sums[led][k] or 0) + v / fights end end
    end
    for _, led in ipairs(kinds) do
        local s = sums[led]
        say(("%s orders: %.1f of your 14 lost, pinned %.0f%%, %.0f shots | %.1f of %d GIs left, %.0f shots, %.1f routs, the nearest %.0f px off, the officer lives %.0f s")
            :format(led and "with   " or "without", s.lost, s.pinned, s.mine, s.left, gis, s.theirs, s.routs, s.near, s.boss))
        local total, list = 0, {}
        for what, n in pairs(states[led]) do total, list[#list + 1] = total + n, what end
        table.sort(list, function(a, b) return states[led][a] > states[led][b] end)
        for i, what in ipairs(list) do list[i] = ("%s %.0f%%"):format(what, states[led][what] / total * 100) end
        say("    the GIs: " .. table.concat(list, ", ", 1, math.min(7, #list)))
    end
    say(("    orders in %d fights: %d charges, %d fire, %d hold"):format(fights, orders.charge or 0, orders.focus or 0, orders.hold or 0))
    os.exit(0)
end
