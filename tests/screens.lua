-- German Side in the real game window: steps for the co-op mod's screen test
-- (../mnb-coop/tests/screentest, its header and build.py say how to run it), with and without co-op.
--   STEPS_FILE=<this file> MODS=german-side QM_DUMP=<build.py's folder> lovec <stage>
return function(T)
    local STEPS, check, rested, clickOn = T.STEPS, T.check, T.rested, T.clickOn
    for _, name in ipairs({ "pick", "classic", "campaign", "battle", "skills", "globals" }) do T.ORDER[#T.ORDER + 1] = name end
    if (os.getenv("STEPS") or ""):find("upgrades") then T.ORDER[#T.ORDER + 1] = "upgrades" end
    if (os.getenv("STEPS") or ""):find("doctrine") then T.ORDER[#T.ORDER + 1] = "doctrine" end
    if (os.getenv("STEPS") or ""):find("lay") then T.ORDER[#T.ORDER + 1] = "lay" end
    if (os.getenv("STEPS") or ""):find("volks") then T.ORDER[#T.ORDER + 1] = "volks" end
    if (os.getenv("STEPS") or ""):find("steps") then T.ORDER[#T.ORDER + 1] = "steps" end
    if (os.getenv("STEPS") or ""):find("shermans") then T.ORDER[#T.ORDER + 1] = "shermans" end
    if (os.getenv("STEPS") or ""):find("hqcalls") then T.ORDER[#T.ORDER + 1] = "hqcalls" end
    if (os.getenv("STEPS") or ""):find("crews") then T.ORDER[#T.ORDER + 1] = "crews" end
    if (os.getenv("STEPS") or ""):find("trees") then T.ORDER[#T.ORDER + 1] = "trees" end
    if (os.getenv("STEPS") or ""):find("priest") then T.ORDER[#T.ORDER + 1] = "priest" end
    if (os.getenv("STEPS") or ""):find("road") then T.ORDER[#T.ORDER + 1] = "road" end
    if (os.getenv("STEPS") or ""):find("orders") then T.ORDER[#T.ORDER + 1] = "orders" end
    if (os.getenv("STEPS") or ""):find("trench") then T.ORDER[#T.ORDER + 1] = "trench" end
    if (os.getenv("STEPS") or ""):find("place") then T.ORDER[#T.ORDER + 1] = "place" end
    if (os.getenv("STEPS") or ""):find("flak") then T.ORDER[#T.ORDER + 1] = "flak" end
    if (os.getenv("STEPS") or ""):find("officers") then T.ORDER[#T.ORDER + 1] = "officers" end
    if (os.getenv("STEPS") or ""):find("bros") then T.ORDER[#T.ORDER + 1] = "bros" end
    if (os.getenv("STEPS") or ""):find("strips") then T.ORDER[#T.ORDER + 1] = "strips" end
    if (os.getenv("STEPS") or ""):find("maverick") then T.ORDER[#T.ORDER + 1] = "maverick" end
    if (os.getenv("STEPS") or ""):find("pioneers") then T.ORDER[#T.ORDER + 1] = "pioneers" end
    if (os.getenv("STEPS") or ""):find("usside") then T.ORDER[#T.ORDER + 1] = "usside" end
    if (os.getenv("STEPS") or ""):find("grenades") then T.ORDER[#T.ORDER + 1] = "grenades" end
    if (os.getenv("STEPS") or ""):find("forces") then T.ORDER[#T.ORDER + 1] = "forces" end
    if (os.getenv("STEPS") or ""):find("allies") then T.ORDER[#T.ORDER + 1] = "allies" end
    if (os.getenv("STEPS") or ""):find("pile") then T.ORDER[#T.ORDER + 1] = "pile" end
    if (os.getenv("STEPS") or ""):find("stars") then T.ORDER[#T.ORDER + 1] = "stars" end
    if (os.getenv("STEPS") or ""):find("fields") then T.ORDER[#T.ORDER + 1] = "fields" end
    if (os.getenv("STEPS") or ""):find("hunt") then T.ORDER[#T.ORDER + 1] = "hunt" end
    if (os.getenv("STEPS") or ""):find("longwar") then T.ORDER[#T.ORDER + 1] = "longwar" end
    if (os.getenv("STEPS") or ""):find("ushq") then T.ORDER[#T.ORDER + 1] = "ushq" end
    if (os.getenv("STEPS") or ""):find("bailout") then T.ORDER[#T.ORDER + 1] = "bailout" end
    if (os.getenv("STEPS") or ""):find("berlin") then T.ORDER[#T.ORDER + 1] = "berlin" end
    if T.coop then T.ORDER[#T.ORDER + 1] = "together" end

    local function toMenu()
        if player.gameState == 0 then
            pause = 0
            pause_optionButton()
        end
        menuPage = 1
        rested()
    end

    -- the switch at the bottom right of the main menu
    local function pick(side)
        toMenu()
        clickOn("gsWarSide_" .. side)
        rested()
        check(germanSide.chosenSide() == side and germanSide.campaignSide() == side, "the switch: " .. side)
    end

    function STEPS.pick()
        toMenu()
        T.shot("main-menu")
        pick("german")
        T.shot("main-menu-switched")
    end

    function STEPS.classic()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        check(menuPage == 13, "Classic's mode select")
        T.shot("classic-modes")
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        check(germanSide.active(), "it is a German battle")
        T.seconds(4)
        T.shot("classic-battle")
        for _, b in ipairs(buttons) do
            if b.label == "mnb2Reinf" or b.label:match("^gsReinf") then clickOn(b.label) break end
        end
        T.seconds(1)
        T.shot("classic-reinforcements")
        love.keypressed("space", "space", false)
        T.frames(5)
        clickOn("pause_option")
        rested()
        check(player.gameState ~= 0 and menuPage == 1, "saved, and back on the main menu")
        clickOn("menu_career")
        rested()
        T.shot("career")
        clickOn("menu_back")
        rested()
    end

    -- the enemy's mobile artillery (a Wespe) as an M7 Priest, beside their M10 (a StuG), then its wreck.
    -- Only when asked for: STEPS=priest
    function STEPS.priest()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(2)
        local gainz = player.gainz
        player.gainz = 100
        local function bring(spawn, y)
            spawn()
            local v = player.deployedVehicles[#player.deployedVehicles]
            v.x, v.y, v.targetx, v.targety, v.flagged, v.speed = 800, y, 800, y, 1000, 0
            return v
        end
        local arty = bring(spawnWespe, 250)
        bring(spawnStug, 520)
        player.gainz = gainz
        T.frames(5)
        T.move(arty.x - player.screenx, arty.y - (player.screeny or 0))
        T.frames(10)
        T.shot("enemy-priest")
        check(arty.tag == "wespe", "still a Wespe underneath: " .. tostring(arty.tag))
        wespeExplo(arty, { x = 800, y = 250 })
        T.seconds(4)
        T.shot("enemy-priest-wreck")
        local husk = false
        for _, d in ipairs(player.deco) do husk = husk or d.name == "priest_husk" end
        check(husk, "it leaves a Priest's wreck")
    end

    -- the crews of the enemy's open vehicles: the game's own US machine above, the enemy's (a German one in its
    -- looks) below, turrets turned off the hull's line; then with the crew shot. STEPS=crews
    function STEPS.crews()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        player.deployedTroops = {}
        player.gainz = 100
        player.forest, player.rocks, player.placeables, player.buildings = {}, {}, {}, {}
        local G = germanSide
        local function bring(spawn, real)
            G.realVehicles = real
            local before = #player.deployedVehicles
            if type(_G[spawn]) ~= "function" then return nil end
            _G[spawn](300, 300)
            G.realVehicles = nil
            local v = player.deployedVehicles[before + 1]
            if v and real then v.gsReal = true end
            return v
        end
        local SETS = {
            { "open", { "spawnM10", "spawnStug" }, { "spawnGreyHound", "spawnPuma" }, { "spawnM20", "spawnSdkfz222" }, { "spawnPriest", "spawnWespe" } },
            { "guns", { "createMNB2Bofor", "spawnPak88" }, { "createMNB2Bofor", "spawnFlak38" }, { "spawnM5", "spawnPak38" }, { "spawnM5", "spawnPak36" } },
            { "cars", { "spawnJeep", "spawnKubel" }, { "spawnHalfTrack", "spawnSdkfz" }, { "spawnHalfTrack", "spawnFlakPanzer" }, { "spawnWeasel", "spawnSDKFZ2" } },
        }
        for _, set in ipairs(SETS) do
            player.deployedVehicles = {}
            local placed = {}
            for col = 2, #set do
                for row = 1, 2 do
                    local v = bring(set[col][row], row == 1)
                    if check(v ~= nil, set[col][row] .. " made one") then
                        placed[#placed + 1] = { v = v, x = 200 + (col - 2) * 290, y = row == 1 and 220 or 480, tag = v.tag }
                    end
                end
            end
            local function hold()
                for _, p in ipairs(placed) do
                    local v = p.v
                    v.x, v.y, v.targetx, v.targety, v.speed, v.flagged = player.screenx + p.x, p.y, player.screenx + p.x, p.y, 0, 1000
                    v.rotation, v.intendedRotation = math.rad(90), math.rad(90)
                    v.turretCurrentAngle = (v.turret or 0) > 0 and math.rad(125) or v.rotation
                    v.turretTargetAngle = v.turretCurrentAngle
                    v.stunned, v.noFireTimer = 0, 1000
                end
                T.frames(1)
            end
            for _ = 1, 8 do hold() end
            T.shot("crews-" .. set[1])
            for _, p in ipairs(placed) do
                local v = p.v
                io.stdout:write(("  %-10s %-6s armour %s driver %s/%s gunner %s/%s health %s\n"):format(v.tag, v.faction, tostring(v.armor),
                    tostring(v.driver), tostring(v.showDriver), tostring(v.gunner), tostring(v.showGunner), tostring(v.health)))
            end
            if set[1] == "open" then
                for _, p in ipairs(placed) do p.v.gunner = 0 end
                for _ = 1, 4 do hold() end
                T.shot("crews-one-left")
                for _, p in ipairs(placed) do p.v.driver, p.v.gsDropped = 0, true end
                for _ = 1, 4 do hold() end
                T.shot("crews-empty")
            end
        end
    end

    -- men seen under trees and bushes (script_trees.lua): two of yours in a planted hedge and two under a big
    -- tree, an American under another. With happi-fixes in MODS that mod draws them. STEPS=trees
    function STEPS.trees()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        local yank, mine
        for i = #player.deployedTroops, 1, -1 do
            local d = player.deployedTroops[i]
            if d.faction == "axis" and yank then table.remove(player.deployedTroops, i) elseif d.faction == "axis" then yank = d end
        end
        mine = {}
        for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.playerControlled == 1 then mine[#mine + 1] = d end end
        if not yank then
            spawnAxis()
            yank = player.deployedTroops[#player.deployedTroops]
        end
        player.forest = {}
        local ox, oy = player.screenx, player.screeny or 0
        germanSide.plantBushes(ox + 400, 330)
        for i, at in ipairs({ { 640, 330 }, { 880, 330 } }) do
            player.forest[#player.forest + 1] = { type = 1, x = ox + at[1], y = at[2], size = 10, rotation = i, radius = 60 }
        end
        local function put(d, x, y) d.x, d.y, d.targetx, d.targety, d.speed = ox + x, y, ox + x, y, 0 end
        local function hold()
            for i, at in ipairs({ { 400, 300 }, { 400, 360 }, { 620, 320 }, { 665, 345 }, { 500, 330 } }) do
                if mine[i] then put(mine[i], at[1], at[2]) end
            end
            put(yank, 880, 330)
            yank.flagged, yank.health = 1000, 100
            T.frames(1)
        end
        local G, taken = germanSide, germanSide.treesTaken()
        check(taken == (rawget(_G, "happiFixes") ~= nil), "Happi Fixes' business: " .. tostring(taken))
        local seen, begin, finish = {}, G.treesBegin, G.treesEnd
        G.treesBegin = function() begin() seen.now = love.graphics.getShader() ~= nil end
        G.treesEnd = function() finish() seen.after = love.graphics.getShader() ~= nil end
        for _ = 1, 10 do hold() end
        T.shot("trees" .. (taken and "-happi" or ""))
        check(seen.now == true, "the trees are drawn with the fade")
        check(seen.after == taken, "and what comes after them without it") -- (Happi's own ends just after the loop)
        if not taken then
            G.treesBegin, G.treesEnd = function() end, function() end
            for _ = 1, 3 do hold() end
            T.shot("trees-the-game")
            G.treesBegin, G.treesEnd = begin, finish
            local active = G.active
            G.active = function() return false end
            begin()
            check(love.graphics.getShader() == nil, "nothing on the U.S. side")
            G.active = active
        end
        G.treesBegin, G.treesEnd = begin, finish
        T.log[#T.log + 1] = "trees done"
    end

    -- a road laid through trees, and builds clicked beside it and clear of it (script_build.lua). STEPS=road
    function STEPS.road()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        for i = #player.deployedTroops, 1, -1 do
            if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end
        end
        local G, ox = germanSide, player.screenx
        local x = ox + 640
        player.forest, player.road, player.tp = {}, {}, 60
        for i = 1, 6 do
            player.forest[i] = { type = i % 2 == 0 and 6 or 1, x = x - 150 + i * 45, y = 60 + i * 80, size = 5, rotation = i, radius = i % 2 == 0 and 29 or 60 }
        end
        T.frames(3)
        T.shot("road-before")
        G.buildRoad(x)
        for _, t in ipairs(player.forest) do check(math.abs(t.x - x) >= G.FELD_ROAD.range + t.radius, "a tree out of reach: " .. math.floor(t.x - x)) end
        local mine = {}
        for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.playerControlled == 1 then mine[#mine + 1] = d end end
        local function click(prompt, dx)
            for i, d in ipairs(mine) do d.x, d.y, d.targetx, d.targety, d.selected = x + dx, 330 + i * 12, x + dx, 330 + i * 12, false end
            mousePrompt, mousePromptLock = prompt, 0
            local nets = #player.buildings
            T.click(640 + dx, 350)
            T.frames(2)
            return #player.buildings - nets, mousePrompt
        end
        local built, armed = click(42, 110)
        check(built == 0 and armed == 0, "a cam net 110 px from the road: refused")
        T.shot("road-refused")
        check(click(42, -300) == 1, "300 px from it: built")
        -- a man of yours on the road, in the open; then the net over him
        local d = mine[1]
        d.x, d.y, d.targetx, d.targety = x, 600, x, 600
        T.frames(2)
        check(G.inTheOpen(d), "a man on the road is in the open")
        createMNB2CamNet(x, 600)
        check(not G.inTheOpen(d), "not under a net")
        mnb2MenuDisplay = 4
        T.frames(3)
        for _, b in ipairs(buttons) do if b.label == "gsBuild_road" then T.move(b.X - player.screenx + 20, b.Y - (player.screeny or 0) + 20) end end
        T.frames(5)
        T.shot("road-after")
    end

    -- a Flak 38 and a ZB 60 clicked down beside your men while one man of yours is far out in front (script_flak.lua G.gunNearMan;
    -- the game's rule alone, 1000 px from the foremost man, refuses both). STEPS=place
    function STEPS.place()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        local ox = player.screenx
        player.forest, player.tp = {}, 20
        local mine = {}
        for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.playerControlled == 1 then mine[#mine + 1] = d end end
        local function click(prompt, dx, y)
            for i, d in ipairs(mine) do
                d.x, d.y = i == 1 and ox + 3000 or ox + 200, i == 1 and 360 or 200 + i * 60
                d.targetx, d.targety, d.selected, d.flagged = d.x, d.y, false, i == 1 and 60 or 0
            end
            check(alliedFrontLine() == ox + 3000, "the front line is the man out in front: " .. math.floor(alliedFrontLine() - ox))
            mousePrompt, mousePromptLock = prompt, 0
            local guns, tp = #player.deployedVehicles, player.tp
            T.click(dx, y)
            T.frames(2)
            return #player.deployedVehicles - guns, tp - player.tp
        end
        local n, paid = click(81, 900, 360)
        check(n == 0 and paid == 0, "a Flak 38 700 px from your men: refused, nothing paid")
        T.shot("place-refused")
        n, paid = click(81, 380, 360)
        check(n == 1 and paid == 8 and player.deployedVehicles[#player.deployedVehicles].tag == "bofor", "180 px from them: there it is, 8 TP: " .. n .. ", " .. paid)
        n, paid = click(77, 420, 620)
        check(n == 1 and paid == 3, "a ZB 60 too, 3 TP: " .. n .. ", " .. paid)
        T.seconds(1)
        T.shot("place-done")
    end

    -- the command menu's two orders, clicked: Stellung beziehen! and Waffenausgabe (script_orders.lua). STEPS=orders
    function STEPS.orders()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(6)
        local G, ox = germanSide, player.screenx
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        for _ = 1, 7 do G.enlistFree("wehr", "rifle") end
        local o = G.enlistFree("wehr", "officer")
        o.germRank, o.xp = 4, 75
        player.forest, player.rocks, player.lootables, player.deployTimer, player.tp = {}, {}, {}, 0, 20
        createSuperTrench2(ox + 700)
        local mine = {}
        for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.playerControlled == 1 then mine[#mine + 1] = d end end
        for i, d in ipairs(mine) do
            d.x, d.y, d.selected, d.speed = ox + 330 + i % 3 * 45, 90 + i * 45, false, 200
            d.targetx, d.targety = ox + 700 - 100 + (i * 71) % 200, 260 + (i * 47) % 200 -- (on their way there, as the game drops a group)
        end
        T.frames(3)
        local function there() local n = 0 for _, d in ipairs(mine) do if underCover({ x = d.targetx, y = d.targety }) then n = n + 1 end end return n end
        local before = there()
        clickOn("mnb2Command")
        T.seconds(0.4)
        for _, b in ipairs(buttons) do if b.label == "gsOrder_armory" then T.move(b.X - player.screenx + 20, b.Y - (player.screeny or 0) + 20) end end
        T.frames(6)
        T.shot("orders-menu")
        clickOn("gsOrder_positions")
        T.frames(3)
        T.say(("%d men on their way: %d get a place in the trench, %d before; %d TP left"):format(#mine, there(), before, player.tp))
        check(there() == #mine and player.tp == 19, "everybody into the trench, for 1 TP")
        T.seconds(4)
        T.shot("orders-in-the-trench")
        local plain = #G.plainRifles()
        clickOn("mnb2Command")
        T.seconds(0.4)
        clickOn("gsOrder_armory")
        T.frames(8)
        T.say(("%d plain rifles before, %d after; %d TP left"):format(plain, #G.plainRifles(), player.tp))
        check(plain > 5 and #G.plainRifles() < plain and player.tp == 9, "better guns, for 10 TP")
        T.shot("orders-armory")
    end

    -- a group clicked into the big trench lines up along it, and into a hedge (script_positions.lua). STEPS=trench
    function STEPS.trench()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        local G, ox = germanSide, player.screenx
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        for _ = 1, 4 do G.enlistFree("wehr", "rifle") end
        player.forest, player.rocks, player.lootables, player.deployTimer = {}, {}, {}, 0
        createSuperTrench2(ox + 700)
        local mine = {}
        for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.playerControlled == 1 then mine[#mine + 1] = d end end
        local function send(x, y)
            for i, d in ipairs(mine) do
                d.x, d.y = ox + 250 + i % 2 * 50, 150 + i * 50
                d.targetx, d.targety, d.selected, d.speed = d.x, d.y, true, 200
            end
            T.frames(2)
            T.click(x, y)
            T.frames(2)
            local n = 0
            for _, d in ipairs(mine) do if underCover({ x = d.targetx, y = d.targety }) then n = n + 1 end end
            return n
        end
        local places = G.groupPlaces
        G.groupPlaces = function() end
        local before = send(640, 440)
        T.shot("trench-as-the-game")
        G.groupPlaces = places
        local now = send(640, 440)
        T.say(("%d men sent into the trench: %d end up in it, %d before"):format(#mine, now, before))
        check(now == #mine, "all of them get a place in the trench: " .. now .. " of " .. #mine)
        T.shot("trench-sent")
        T.seconds(5)
        T.shot("trench-there")
        G.plantBushes(ox + 420, 200) G.plantBushes(ox + 420, 350)
        check(send(420, 280) == #mine or #mine > 7, "and in the hedge")
        T.seconds(3)
        T.shot("trench-hedge")
    end

    -- an American officer's charge, his fire order, and the intelligence officer behind them (script_usOfficers.lua). STEPS=officers
    -- (FILM=1: every second frame of the charge as shots/film-001.png and so on, for a GIF)
    function STEPS.officers()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        local G, ox = germanSide, player.screenx
        player.forest, player.currentWave, player.deployTimer = {}, 40, 0
        local mine = {}
        for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.playerControlled == 1 then mine[#mine + 1] = d end end
        for i, d in ipairs(mine) do
            d.x, d.y, d.health, d.maxHealth = ox + 170 + i % 2 * 50, 160 + i * 75, 1000, 1000
            d.targetx, d.targety, d.selected = d.x, d.y, false
        end
        local men = {}
        for i = 1, 8 do
            spawnAxisTroops(ox + 1000 + i % 3 * 45, 110 + i * 58, "")
            local d = player.deployedTroops[#player.deployedTroops]
            if d.tag == "axis" then (i % 4 == 0 and G.makeCrowdMan or G.makeCrowd29)(d) end
            d.gsEliteRolled, d.health, d.maxHealth = true, 400, 400
            men[i] = d
        end
        local boss = G.spawnOfficer(ox + 1090, 360)
        boss.gsOrderWait, boss.health, boss.maxHealth = 999, 1000, 1000
        spawnAxisTroops(ox + 1190, 470, "")
        local spy = player.deployedTroops[#player.deployedTroops]
        G.makeIntelMan(spy)
        spy.health = 400
        for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" then d.flagged = 60 end end
        T.seconds(0.5)
        check(spy.modularVariant == "usIntel" and boss.modularVariant == "usOfficer", "both officers wear their own uniforms")
        T.shot("officers-before")
        G.ORDERS.focusMen = 99
        check(G.giveOrder(boss) == "charge", "Follow me!")
        for i = 1, os.getenv("FILM") and 130 or 6 do
            for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" then d.flagged = 60 end end
            if os.getenv("FILM") then
                love.graphics.captureScreenshot(("shots/film-%03d.png"):format(i))
                T.frames(3)
            else
                T.seconds(1)
                T.shot("officers-charge-" .. i)
            end
        end
        G.ORDERS.focusMen, G.ORDERS.chargeMen = 2, 99
        check(G.giveOrder(boss) == "focus", "Concentrate your fire!")
        T.seconds(1)
        T.shot("officers-fire")
        T.move(spy.x - player.screenx, spy.y - (player.screeny or 0))
        T.seconds(0.5)
        T.shot("officers-intel-card")
        check(axisCounterIntel ~= nil and G.intelMan() == spy, "he is on the field")
    end

    -- the crew leaves an enemy Sherman (script_costume.lua), one of them dead; your men beside them. STEPS=bailout
    function STEPS.bailout()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        local ox, gainz = player.screenx, player.gainz
        player.forest, player.rocks, player.deployTimer, player.gainz = {}, {}, 0, 100
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        for i, d in ipairs(player.deployedTroops) do
            d.x, d.y, d.targetx, d.targety, d.selected, d.health, d.maxHealth = ox + 330, 120 + i * 90, ox + 330, 120 + i * 90, false, 1000, 1000
        end
        spawnPanzer()
        player.gainz = gainz
        local tank, before = player.deployedVehicles[#player.deployedVehicles], #player.deployedTroops
        tank.x, tank.y, tank.targetx, tank.targety, tank.driver, tank.gunner, tank.flagged = ox + 700, 360, ox + 700, 360, 1, 1, 60
        for _ = 1, 500 do if tank.abandonned == 1 then break end abandonDecision(tank) end
        local men = {}
        for i = before + 1, #player.deployedTroops do
            local d = player.deployedTroops[i]
            men[#men + 1] = d
            d.x, d.y, d.state, d.flagged, d.health, d.maxHealth = ox + 520 + #men * 90, 190, "idle", 60, 1000, 1000
            d.targetx, d.targety, d.speed = d.x, d.y, 0
        end
        check(#men == 3 and men[1].tag == "crew", "three men leave the tank")
        T.seconds(0.4)
        T.shot("bailout")
        T.move(men[2].x - player.screenx, men[2].y - (player.screeny or 0))
        T.seconds(0.4)
        T.shot("bailout-card")
        T.move(640, 20)
        men[3].health = 0
        T.seconds(3)
        T.shot("bailout-dead")
    end

    -- the Big Red One with each of their guns, a man of the 29th above them, and your men under their bursts (script_crowd.lua). STEPS=bros
    function STEPS.bros()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        local G, ox = germanSide, player.screenx
        player.forest, player.currentWave, player.deployTimer = {}, 40, 0
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        for i, d in ipairs(player.deployedTroops) do
            d.x, d.y, d.health, d.maxHealth = ox + 170 + i % 2 * 50, 100 + i * 90, 1000, 1000
            d.targetx, d.targety, d.selected = d.x, d.y, false
        end
        local first
        for i, gun in ipairs({ "springfield", "m1", "m1Carbine", "m3", "sten", "tommy" }) do
            spawnAxisTroops(ox + 760, 60 + i * 95, "")
            local d = player.deployedTroops[#player.deployedTroops]
            d.tag, d.spec = "axis", ""
            if i == 1 then G.makeCrowd29(d) else G.makeCrowdMan(d) end
            weaponCreator(d.weapon, gun)
            d.gsEliteRolled, d.health, d.maxHealth, d.flagged = true, 1000, 1000, 60
            if gun == "sten" then first = d end
        end
        T.seconds(0.4)
        T.shot("bros")
        T.move(first.x - player.screenx, first.y - (player.screeny or 0))
        T.seconds(0.4)
        T.shot("bros-card")
        T.move(640, 20)
        for i = 1, 3 do
            for _ = 1, 20 do
                T.frames(6)
                for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" then d.flagged = 60 end end
            end
            T.shot("bros-fire-" .. i)
        end
    end

    -- each unit's rifleman above and its pioneer below him (script_look.lua pioneerKit), then lying down, with a toolbox, shovel
    -- and Panzerfaust picked up, and dead; an American engineer beside them with the game's own pack. STEPS=pioneers
    function STEPS.pioneers()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        local G, ox = germanSide, player.screenx
        player.forest, player.currentWave, player.deployTimer = {}, 40, 0
        player.deployedTroops, player.deco = {}, {}
        local men = {}
        for i, unit in ipairs({ "wehr", "vg", "luft", "feld", "jager", "fj", "brand", "ss" }) do
            for row, job in ipairs({ "rifle", "engy" }) do
                local d = G.enlistFree(unit, job)
                if check(d ~= nil, unit .. " " .. job) then men[#men + 1] = { d = d, x = ox + 90 + i * 115, y = 210 + row * 110, row = row } end
            end
        end
        for row, job in ipairs({ "", "sapper" }) do -- (the campaign's: the Volkssturm have no pioneers in Classic)
            local d = G.enlistFree("volks", "rifle")
            d.spec = job
            men[#men + 1] = { d = d, x = ox + 90, y = 210 + row * 110, row = row }
        end
        G.sendEngineers(1, ox + 1150)
        men[#men + 1] = { d = player.deployedTroops[#player.deployedTroops], x = ox + 1140, y = 430, row = 3 }
        local function hold(state, frames)
            for _ = 1, frames or 8 do
                for _, m in ipairs(men) do
                    local d = m.d
                    d.x, d.y, d.targetx, d.targety, d.speed, d.selected, d.flagged = m.x, m.y, m.x, m.y, 0, false, 60
                    d.state, d.health = state, d.maxHealth
                end
                player.deployTimer, player.mnb2Miss = 0, 0
                T.frames(1)
            end
        end
        T.move(640, 60)
        for _, state in ipairs({ "idle", "aim", "proneAim" }) do
            hold(state)
            T.shot("pioneers-" .. state)
        end
        for _, m in ipairs(men) do check(m.d.modularVariant == nil or m.row == 3, "nothing left on him after the draw") end
        for _, m in ipairs(men) do if m.row == 2 then m.d.toolBox, m.d.shovel, m.d.lootFaust = 1, 1, 1 end end
        hold("idle")
        T.shot("pioneers-loaded")
        for _, m in ipairs(men) do if m.row < 3 then m.d.health = 0 death(m.d) end end
        T.seconds(2)
        T.shot("pioneers-dead")
        local n = 0
        for _, deco in ipairs(player.deco) do if tostring(deco.gsBody):match("^gsPioneer_") then n = n + 1 end end
        check(n == 9, "eight pioneers' bodies on the ground and a sapper's: " .. n)
    end

    -- the Americans' men with a job, a team on its way, their headquarters before and after you find it, and the sky while it is
    -- theirs (script_usMen.lua, script_usTeams.lua, script_usHq.lua; plans/us-side.md steps 2 to 5). STEPS=usside
    function STEPS.usside()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        local G, ox = germanSide, player.screenx
        player.forest, player.rocks, player.currentWave, player.deployTimer = {}, {}, 40, 0
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        local mine = {}
        for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.playerControlled == 1 then mine[#mine + 1] = d end end
        local function hold()
            for i, d in ipairs(mine) do
                d.x, d.y, d.health, d.maxHealth, d.actionTimer, d.selected = ox + 90, 60 + i * 90, 1000, 1000, 5, false
                d.targetx, d.targety = d.x, d.y
            end
            for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" then d.flagged = 60 end end
            player.deployTimer, player.mnb2Miss = 0, 0
            T.frames(1)
        end
        local function gi(x, y)
            repeat
                spawnAxisTroops(ox + x, y, "")
                local d = player.deployedTroops[#player.deployedTroops]
                if G.plainAmerican(d) then
                    d.health, d.maxHealth, d.gsEliteRolled = 500, 500, true
                    return d
                end
                table.remove(player.deployedTroops)
            until false
        end
        local function waitFor(what, seconds, ok)
            local t = love.timer.getTime()
            while not ok() and love.timer.getTime() - t < seconds do hold() end
            return check(ok(), what)
        end
        local medic, hurt, gun, radio = gi(900, 200), gi(780, 260), gi(900, 380), gi(1000, 520)
        G.makeMedic(medic) G.makeMortarman(gun) G.makeRadioman(radio, 1)
        hurt.maxHealth, hurt.health, hurt.noBleed = 100, 6, 1
        for _ = 1, 20 do hold() end
        T.shot("usside-jobs")
        check(medic.modularVariant == "usMedic" and gun.modularVariant == "usMortarman" and not radio.modularVariant,
            "the medic and the mortarman in GPT's kits (script_jobLooks.lua), the radio operator a plain GI")
        T.move(radio.x - player.screenx, radio.y)
        for _ = 1, 20 do hold() end
        T.shot("usside-radio-card")
        T.move(medic.x - player.screenx, medic.y)
        for _ = 1, 20 do hold() end
        T.shot("usside-medic-card")
        T.move(640, 20)
        waitFor("the medic is with the wounded man", 20, function() return math.abs(medic.x - hurt.x) < 32 and math.abs(medic.y - hurt.y) < 32 end)
        T.shot("usside-medic-at-work")
        waitFor("and has him on his feet", 15, function() return hurt.health > 10 end)
        T.shot("usside-raised")
        radio.gsCalls, radio.gsCallWait, radio.gsCalling, gun.mortar = 1, 0, nil, 3 -- (they were busy while the medic was)
        waitFor("the radio operator calls", 25, function() return radio.gsCalling ~= nil end)
        for _ = 1, 10 do hold() end
        T.shot("usside-radio-call")
        waitFor("the mortar fires", 40, function() return tostring(gun.state):match("^mortar%d") ~= nil end)
        T.shot("usside-mortar")
        -- a team
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        local men = {}
        for i = 1, 5 do men[i] = gi(1100 + i * 15, 60 + i * 110) end
        waitFor("a team", 5, function() return G.teamOf(men[1]) ~= nil end)
        T.shot("usside-team-forms")
        waitFor("it bounds", 40, function() local t = G.teamOf(men[1]) return t and t.phase == "bound" and t.t > 1 end)
        T.shot("usside-team-bound-1")
        for _ = 1, 150 do hold() end
        T.shot("usside-team-bound-2")
        -- the headquarters: there, but not drawn; then found
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        G.HQ.see = 0
        player.gsHq = { x = ox + 850, y = 360, stage = "site", wave = 40 }
        G.raiseHq(player.gsHq)
        for _, d in ipairs(player.deployedTroops) do if d.gsPostX then d.x, d.y, d.health, d.maxHealth = d.gsPostX, d.gsPostY, 1000, 1000 end end
        for _ = 1, 30 do hold() end
        check(player.gsHq and not player.gsHq.seen, "nobody has found it")
        T.shot("usside-hq-hidden")
        G.findHq(mine[1])
        for _ = 1, 10 do hold() end
        T.shot("usside-hq-found")
        -- the sky
        player.currentWave = 60
        player.gsPlaneCalls = { 60, 60 }
        G.startSky()
        waitFor("two fighters", 10, function() return #player.planes >= 2 end)
        for _ = 1, 8 do hold() end
        T.shot("usside-sky-fighters")
        mnb2MenuDisplay = 3
        for _ = 1, 5 do hold() end
        for _, label in ipairs({ "mnb2Strafe", "mnb2Lightning" }) do
            for _, b in ipairs(buttons) do if b.label == label then T.move(b.X - player.screenx + 20, b.Y - (player.screeny or 0) + 20) end end
            for _ = 1, 6 do hold() end
            T.shot("usside-sky-" .. label)
        end
        destruction(player.gsHq.x, player.gsHq.y, 60)
        for _ = 1, 10 do hold() end
        check(not player.gsHq and not player.gsSky, "blown up: no headquarters, the sky is free")
        T.move(640, 20)
        mnb2MenuDisplay = 0
        for _ = 1, 10 do hold() end
        T.shot("usside-hq-blown-up")
    end

    -- Brandenburgers in a campaign battle throw their grenades by themselves (script_war.lua G.campaignGrenade): six of them, one
    -- an engineer, against eight Americans about 550 px off, who don't shoot; a picture as each of the first grenades flies.
    -- STEPS=pick,campaign,grenades UNIT=brand (another unit: nobody throws)
    function STEPS.grenades()
        clickOn("menu_go")
        T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        local ox = player.screenx
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        player.forest, player.buildings, player.rocks = {}, {}, {}
        local mine, yanks = {}, {}
        for i = 1, 6 do
            mine[i] = player.deployedTroops[i]
            mine[i].x, mine[i].y, mine[i].frags = ox + 250, 90 + i * 85, 0
        end
        mine[2].spec = "engy"
        for i = 1, 8 do
            spawnAxisTroops(ox + 800, 60 + i * 70, "")
            yanks[i] = player.deployedTroops[#player.deployedTroops]
            yanks[i].x, yanks[i].y = ox + 780 + i % 2 * 60, 60 + i * 70
        end
        local thrown, real = {}, throwFrag
        throwFrag = function(i, ...)
            local d = player.deployedTroops[i]
            thrown[#thrown + 1] = d
            return real(i, ...)
        end
        local shown, t = 0, love.timer.getTime()
        while love.timer.getTime() - t < 25 do
            for _, d in ipairs(yanks) do
                d.flagged, d.actionTimer, d.targetx, d.targety = 60, 5, d.x, d.y
                if d.health < 60 then d.health = 60 end
            end
            for _, d in ipairs(mine) do d.targetx, d.targety, d.health = d.x, d.y, d.maxHealth end
            T.frames(1)
            if #thrown > shown and shown < 3 then
                shown = #thrown
                T.frames(6)
                T.shot("grenades-" .. shown)
            end
        end
        throwFrag = real
        local own, other = 0, 0
        for _, d in ipairs(thrown) do if d.faction == "allied" and d.playerControlled == 1 then own = own + 1 else other = other + 1 end end
        T.say(("in 25 s: %d grenades of yours, %d of others"):format(own, other))
        if (player.gsUnit or "wehr") == "brand" then check(own >= 3, "Brandenburgers throw in the campaign: " .. own)
        else check(own == 0, "nobody else does: " .. own) end
        T.shot("grenades-after")
    end

    -- the aimed strafing run on a bunch of your men, its two strips under the plane's wings (script_crowd.lua twinStrips), pictures by
    -- the battle's clock as shots/film-001.png and so on; FLAK=1: with a Flak 38 that never hits. STEPS=strips
    function STEPS.strips()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        local G, ox = germanSide, player.screenx
        player.forest, player.currentWave, player.deployTimer = {}, 40, 0
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        for _ = 1, 10 do G.enlistFree("wehr", "rifle") end
        local n = 0
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "allied" then
                n = n + 1
                local a, r = n * 2.4, 40 * math.sqrt(n)
                d.x, d.y, d.selected = ox + 600 + math.cos(a) * r, 340 + math.sin(a) * r, false
                d.targetx, d.targety = d.x, d.y
            end
        end
        if os.getenv("FLAK") then G.FLAK.perDamage = 0 createMNB2Bofor(ox + 250, 560) end
        T.seconds(0.5)
        G.strafeRun(ox + 600, 340, G.AIMED_STRAFE)
        -- (a queue entry of ours that does nothing, to read the battle's clock from)
        player.delayedAction[#player.delayedAction + 1] = { action = "gsHeldFire", timer = 12, arg1 = 0, arg2 = 0, arg3 = 0, arg4 = 0, arg5 = 0 }
        local clock, k = player.delayedAction[#player.delayedAction], 0
        T.untilTrue("the run", 90, function()
            player.deployTimer, player.mnb2Miss = 0, 0
            local gone = 12 - clock.timer
            if gone >= 5.7 + k * 0.05 and gone < 8.5 then
                k = k + 1
                love.graphics.captureScreenshot(("shots/film-%03d.png"):format(k))
            end
            return gone > 9
        end)
        T.shot("strips-after")
    end

    -- the Maverick blitz over your men and some GIs (script_blitz.lua), a picture every eighth of a second as shots/film-001.png
    -- and so on, for a GIF. STEPS=maverick
    function STEPS.maverick()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        local G, ox = germanSide, player.screenx
        player.forest, player.currentWave, player.deployTimer = {}, 40, 0
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        for _ = 1, 12 do G.enlistFree("wehr", "rifle") end
        local n = 0
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "allied" then
                n = n + 1
                d.x, d.y, d.selected = ox + 180 + n % 4 * 110, 40 + n * 38, false
                d.targetx, d.targety = d.x, d.y
            end
        end
        G.MAVERICK.first = 3.5
        local M
        for _, b in ipairs(G.AMERICAN_BLITZES) do if b.id == "maverick" then M = b end end
        M.run()
        -- (by the battle's clock, the last run's own countdown: saving a picture takes longer than a frame of it)
        local last = player.delayedAction[#player.delayedAction]
        local whole, k = last.timer, 0
        local function gone() return whole - last.timer end
        T.untilTrue("the first two runs", 90, function()
            player.deployTimer, player.mnb2Miss = 0, 0
            if gone() >= 3 + k * 0.125 then
                k = k + 1
                love.graphics.captureScreenshot(("shots/film-%03d.png"):format(k))
            end
            return gone() > 12.5
        end)
        T.shot("maverick-two-runs")
        T.untilTrue("all five", 40, function() player.deployTimer, player.mnb2Miss = 0, 0 return last.timer <= 0 end)
        T.seconds(4)
        T.shot("maverick-after")
        local dead, hurt = 0, 0
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "allied" then
                if d.dead ~= 0 or d.health <= 10 then dead = dead + 1 elseif d.health < d.maxHealth then hurt = hurt + 1 end
            end
        end
        T.say(("after five runs: %d down, %d wounded of %d"):format(dead, hurt, n))
    end

    -- a Flak 38 and a Flakpanzer against a strafing run, a picture every 0.15 s: driven off, then not
    -- (script_flak.lua). STEPS=flak
    function STEPS.flak()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        local F, ox, real = germanSide.FLAK, player.screenx, germanSide.FLAK.perDamage
        player.forest, player.deployedVehicles = {}, {}
        createMNB2Bofor(ox + 330, 360)
        germanSide.spawnOwnMachine("flakPanzer")
        local panzer = player.deployedVehicles[#player.deployedVehicles]
        panzer.x, panzer.y, panzer.targetx, panzer.targety, panzer.speed = ox + 330, 560, ox + 330, 560, 0
        T.seconds(1)
        T.shot("flak-ready")
        -- FILM=1: the plane driven off (FILM=through: not), every second frame (1/30 s) as shots/film-001.png and so on, for a GIF
        if os.getenv("FILM") then
            F.perDamage = os.getenv("FILM") == "through" and 0 or 100
            player.currentWave, player.deployTimer = 40, 0 -- (no welcome text over it)
            local men = {}
            for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.playerControlled == 1 then men[#men + 1] = d end end
            for i, d in ipairs(men) do
                d.x, d.y = ox + 560 + (i % 2) * 60, 250 + i * 55
                d.targetx, d.targety, d.selected = d.x, d.y, false
            end
            player.deployedVehicles[1].turretCurrentAngle, panzer.turretCurrentAngle = math.rad(250), math.rad(290)
            -- and the other two that shoot at planes: a ZB 60, a 251 with the Drilling (the game's upgrade by hand)
            createMNB2Fifty(ox + 330, 170)
            spawnHalfTrack()
            local track = player.deployedVehicles[#player.deployedVehicles]
            secondaryFlush(track)
            track.turret, track.showGunner, track.module, track.secondTurret, track.secondTurretGunner = 0, 0, 0, 1, 1
            track.secondTurretyOffset, track.secondTurretMaxBurst, track.secondTurretMaxBurstTimer = 50, 20, 0.06
            track.secondTurretSpeed, track.secondTurretTgt, track.secondTurretCurrentRotation = 0.1, 0, math.rad(270)
            track.x, track.y, track.targetx, track.targety, track.speed = ox + 130, 440, ox + 130, 440, 0
            track.rotation, track.intendedRotation = math.rad(270), math.rad(270)
            player.delayedAction, player.topParticles = {}, {}
            germanSide.strafeRun(ox + 700, 360)
            T.untilTrue("the plane is near", 15, function()
                for _, a in ipairs(player.delayedAction) do if a.action == "gsFlakMeets" then return a.timer < 0.5 end end
            end)
            for i = 1, 120 do
                love.graphics.captureScreenshot(("shots/film-%03d.png"):format(i))
                T.frames(2)
            end
            return
        end
        for _, chance in ipairs({ 100, 0 }) do
            F.perDamage = chance
            player.delayedAction, player.topParticles = {}, {}
            germanSide.strafeRun(ox + 700, 360)
            local planes = 0
            T.untilTrue("the plane comes", 15, function() -- (the bursts are in player.planes too: script_flak.lua)
                for _, p in ipairs(player.planes) do if p.typez == "axisPlaneSprite" then return true end end
            end)
            for i = 1, 11 do
                T.seconds(0.25)
                local n = 0
                for _, p in ipairs(player.planes) do if p.typez == "axisPlaneSprite" then n = n + 1 end end
                planes = math.max(planes, n)
                T.shot(("flak-%s-%02d"):format(chance == 100 and "off" or "through", i))
            end
            check(planes == 1, "the plane is seen: " .. planes)
            T.seconds(3)
        end
        F.perDamage = real
        mnb2MenuDisplay = 7
        T.frames(3)
        for _, b in ipairs(buttons) do if b.label == "mnb2CallBofor" then T.move(b.X - player.screenx + 20, b.Y - (player.screeny or 0) + 20) end end
        T.frames(5)
        T.shot("flak-tooltip")
    end

    -- the Campaign page: the switch, the units, the three missions, the briefing (script_warPages.lua).
    -- UNIT=ss KIND=bunker: whose war, and the first mission's type
    function STEPS.campaign()
        local unit, kind = os.getenv("UNIT") or "wehr", os.getenv("KIND")
        pick("german")
        clickOn("menu_campaign")
        rested()
        clickOn("gsWarUnit_" .. unit)
        rested()
        T.shot("units-" .. unit)
        clickOn("gsWarStart")
        rested()
        if kind then player.gsWar.offers[1] = germanSide.war.offer(kind, player.gsWar) end
        player.gsWar.day = tonumber(os.getenv("DAY")) or player.gsWar.day -- (DAY=95: far into the war)
        -- BC=56,63,68: those battle conditions
        local n = 0
        for id in (os.getenv("BC") or ""):gmatch("%d+") do n = n + 1 player.bc[n].id = tonumber(id) end
        T.move(200, 611)
        T.shot("missions-" .. unit)
        player.skillCredit = 1 -- (an ability to choose: the star on CAREER)
        local ribs, rank, last = player.ribs, player.rank, player.lastRib -- (a career to look at)
        player.ribs, player.rank = { 28, 32, 36, 43, 47, 51, 52, 59, 90, 91, 101, 105, 1, 2, 5, 6, 7, 8, 18 }, 5
        player.lastRib = #player.ribs
        for i, medal in ipairs({ "Medal of Valor", "Combat Veteran", "Shock Trooper" }) do
            giveAward(player.deployedTroops[1], medal, ({ 9, 4, 15 })[i])
        end
        for _, id in ipairs({ "squad", "career", "options" }) do
            clickOn("gsTab_" .. id)
            rested()
            T.move(640, 690)
            T.shot("tab-" .. id)
        end
        player.skillCredit = 0
        player.ribs, player.rank, player.lastRib = ribs, rank, last
        clickOn("gsTab_campaign")
        rested()
        check(menuPage == 6 and germanSide.warPages.view == "war", "the tabs lead back to the missions")
        clickOn("gsWarTake_1")
        rested()
        T.move(640, 600)
        T.shot("briefing-" .. unit)
        if n > 0 then
            for i = 1, 3 do
                T.move(922 + (i - 1) * 122, 596)
                T.shot("condition-" .. player.bc[i].id)
            end
        end
    end

    -- the missions with the Big Red One and Rangers on them, an ability given back, the new cuff titles, the last stand in Berlin and
    -- the page after a lost war (script_warForces.lua, script_warBerlin.lua). STEPS=berlin
    function STEPS.longwar() -- a day late in the war: its cards, its briefing, and who is on the field (script_warLong.lua). STEPS=longwar
        pick("german")
        clickOn("menu_campaign")
        rested()
        clickOn("gsWarUnit_wehr")
        rested()
        clickOn("gsWarStart")
        rested()
        local W, war = germanSide.war, player.gsWar
        war.day = 60
        W.tryDay(60)
        war.offers[1].type, war.offers[1].forced = "blitz", { units = { "ranger", "gunner" }, vehicles = { "greyhound", "heavy" }, officer = true, drop = true }
        war.offers[2].type, war.offers[2].forced = "counter", { bro = true, unit = "ranger", vehicles = { "sherman" } }
        war.offers[3].type, war.offers[3].forced = "breakout", { french = true, post = true, vehicles = { "m20" } }
        T.shot("longwar-missions")
        clickOn("gsWarTake_3")
        rested()
        T.move(640, 690)
        T.shot("longwar-briefing")
        clickOn("menu_go")
        T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
        T.seconds(3)
        local m, n = W.mission(), 0
        check(type(m.usHq) == "table", "their HQ")
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "axis" then
                d.health, d.maxHealth, d.flagged, d.detectRange = 900, 900, 60, 0
                if d.tag == "volks" then n = n + 1 d.x, d.y = m.usHq.x - 420, 80 + n * 80 d.targetx, d.targety = d.x, d.y end
            else
                d.detectRange = 0
            end
        end
        player.masterScreenx, player.screenx = m.usHq.x - 640, m.usHq.x - 640
        T.seconds(1.5)
        for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" then d.flagged = 60 end end
        T.frames(3)
        T.shot("longwar-hq")
        local d = player.deployedTroops[3] -- (his next gun: script_warGuns.lua)
        d.spec, d.promo, d.weaponUpgrade, d.dead, d.health = "medic", 2, 0, 0, d.maxHealth
        weaponCreator(d.weapon, "m38")
        specID, specDisplay, skillDisplay = d.id, 0, 1
        T.frames(6)
        for _, b in ipairs(buttons) do if b.label == "weaponSelect" then T.move(b.X + 20 - player.screenx, b.Y + 20 - (player.screeny or 0)) end end
        T.frames(6)
        T.shot("longwar-gun")
        specID, skillDisplay = -99, 0
        war.mission, player.gameState, player.ui_gameStarted = nil, 1, 0
        clearNPCs()
        menuPage = 1
        rested()
    end

    function STEPS.ushq() -- an American HQ asking for mortars, then its lorry (script_warPost.lua). STEPS=ushq
        pick("german")
        clickOn("menu_campaign")
        rested()
        clickOn("gsWarUnit_jager")
        rested()
        clickOn("gsWarStart")
        rested()
        local W, war = germanSide.war, player.gsWar
        W.try(4, "29th")
        war.offers[1].type, war.offers[1].forced.post = "breakout", true
        clickOn("gsWarTake_1")
        rested()
        T.move(640, 690)
        T.shot("ushq-briefing")
        clickOn("menu_go")
        T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
        T.seconds(3)
        local m = W.mission()
        local post = m.usHq
        if not check(type(post) == "table", "there is an HQ on the field") then return end
        local function hold()
            for i, d in ipairs(player.deployedTroops) do
                d.health, d.pinned, d.actionTimer, d.flagged = d.maxHealth, 0, math.max(d.actionTimer or 0, d.state == "call" and 0 or 3), 60
                if i <= 6 then d.x, d.y = post.x - 520 + (i % 2) * 60, 120 + i * 70 d.targetx, d.targety = d.x, d.y end
            end
            player.masterScreenx, player.screenx = post.x - 760, post.x - 760
        end
        post.next = m.clock
        for _ = 1, 70 do hold() T.frames(2) end
        T.shot("ushq-call")
        check(post.calling and post.calling.kind == "mortars", "he calls mortars")
        for _ = 1, 700 do hold() T.frames(1) if post.n > 0 then break end end
        for _ = 1, 240 do hold() T.frames(1) end
        T.shot("ushq-shells")
        W.postSend(m, { kind = "lorry" })
        local v = player.deployedVehicles[#player.deployedVehicles]
        v.x = post.x + 260
        for _ = 1, 20 do hold() T.frames(1) end
        T.shot("ushq-lorry")
        war.mission, player.gameState, player.ui_gameStarted = nil, 1, 0
        clearNPCs()
        menuPage = 1
        rested()
    end

    function STEPS.berlin()
        pick("german")
        clickOn("menu_campaign")
        rested()
        clickOn("gsWarUnit_vg")
        rested()
        clickOn("gsWarStart")
        rested()
        local W, war = germanSide.war, player.gsWar
        W.try(4, "bro", "ranger")
        war.news = "You have earned the Ärmelband Saint-Lô in Gold!"
        T.move(200, 611)
        T.shot("forces-missions")
        clickOn("gsWarTake_1")
        rested()
        T.move(640, 690)
        T.shot("forces-briefing")
        clickOn("menu_go")
        T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
        local n = 0
        for _, d in ipairs(player.deployedTroops) do -- (some of each into sight)
            if d.faction == "axis" then
                n = n + 1
                d.health, d.maxHealth, d.flagged, d.detectRange = 900, 900, 60, 0
                if n <= 12 then d.x, d.y, d.targetx, d.targety = 760 + n % 3 * 90, 80 + n * 50, 760 + n % 3 * 90, 80 + n * 50 end
            else
                d.detectRange = 0
            end
        end
        player.masterScreenx, player.screenx = 300, 300
        T.seconds(1)
        T.shot("forces-battle")
        local ranger
        for _, d in ipairs(player.deployedTroops) do if d.tag == "ss" and d.x < 1200 then ranger = d end end
        if ranger then
            T.move(ranger.x - player.screenx, ranger.y - (player.screeny or 0))
            T.seconds(0.4)
            T.shot("forces-ranger-card")
        end
        war.mission, player.gameState, player.ui_gameStarted = nil, 1, 0
        clearNPCs()
        menuPage = 1
        rested()
        -- the Career page: cuff titles, an ability under the mouse, then asked
        player.gsWarRibs, player.ribs = { 312, 316, 319 }, { 33, 30, 39, 51, 57, 93 }
        player.lastRib = #player.ribs
        for i, id in ipairs({ 5, 12, 11 }) do player.skill[i] = { id = id, name = _G["skillText_" .. id], rarity = i, use = 0, timer = 0 } end
        clickOn("menu_campaign")
        rested()
        clickOn("gsTab_career")
        rested()
        T.move(945, 193)
        T.shot("career-give-back")
        clickOn("menu_skill1")
        rested()
        T.shot("career-asked")
        player.skillCredit = 1
        shuffleAbilities()
        skillCreditCheck()
        rested()
        clickOn("menu_skill4")
        rested()
        T.shot("promotion-akademie")
        clickOn("menu_back")
        rested()
        -- Berlin
        war.front, war.stand = 332, true
        W.makeOffers()
        clickOn("gsTab_campaign")
        rested()
        if germanSide.warPages.view == "units" then clickOn("gsWarStart") rested() end
        T.move(200, 611)
        T.shot("berlin-page")
        clickOn("gsWarTake_1")
        rested()
        T.shot("berlin-briefing")
        clickOn("menu_go")
        T.untilTrue("Berlin", 20, function() return player.gameState == 0 end)
        T.seconds(2)
        T.shot("berlin-start")
        player.masterScreenx, player.screenx = 1900, 1900
        T.seconds(1)
        T.shot("berlin-street")
        for i = 1, 6 do local d = player.deployedTroops[i] d.health, d.maxHealth = 5000, 5000 end
        player.masterScreenx, player.screenx = 1100, 1100
        T.seconds(28)
        T.shot("berlin-attack")
        war.mission, player.gameState, player.ui_gameStarted = nil, 1, 0
        clearNPCs()
        war.over, war.stand, war.day = true, nil, 74
        menuPage = 1
        rested()
        clickOn("menu_campaign")
        rested()
        T.shot("war-lost")
    end

    function STEPS.battle()
        clickOn("menu_go")
        T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
        local m = germanSide.war.mission()
        T.seconds(3)
        T.shot("battle-start-" .. m.type)
        if m.type == "drop" then
            for i = 1, 4 do T.seconds(i < 4 and 3 or 14) T.shot("battle-drop-" .. i) end
        end
        for _, d in ipairs(player.deployedTroops) do -- (the hit squad, brought into sight)
            if d.gsUsCommando then
                d.x, d.targetx, d.flagged = 1500 + (d.x % 200), 1500, 30
                player.masterScreenx, player.screenx = 900, 900
            end
        end
        if player.screenx == 900 then T.seconds(1) T.shot("battle-commandos") end
        if os.getenv("BETRAY") then -- (KIND=alliance DAY=60: the common enemy beaten at once, and the Americans turn)
            local A = germanSide.war.ALLIANCE
            local real = A.betray
            A.betray, m.waves, m.last, m.trust = 100, A.waves, m.clock, true
            for _, d in ipairs(player.deployedTroops) do if d.gsYank then d.gsWarMan, d.x, d.targetx = true, A.house - 330, A.house - 330 end end
            T.untilTrue("the betrayal", 15, function() return m.betrayed end)
            A.betray = real
            player.masterScreenx, player.screenx = A.house - 700, A.house - 700
            T.seconds(1)
            T.shot("battle-betrayal-1")
            T.seconds(4)
            T.shot("battle-betrayal-2")
        end
        -- along the field
        for i, x in ipairs(m.type == "bunker" and { 2900, 3900, 4600, 5100 } or m.type == "command" and { 3000, 5300, 5800 }
            or (m.type == "rearguard" or m.type == "drop") and {} or { 2600, 4200 }) do
            for k = 1, 6 do player.deployedTroops[k].health = 100 end
            player.masterScreenx, player.screenx = x - 400, x - 400
            T.frames(10)
            T.shot("battle-" .. m.type .. "-" .. i)
        end
        player.masterScreenx, player.screenx = 0, 0
        -- a man to promote: only his unit's roles are offered
        local d = player.deployedTroops[3]
        d.promo, d.spec = 1, ""
        iconClick(d.id)
        T.frames(5)
        T.shot("roles-" .. (player.gsUnit or "wehr"))
        local fast = tonumber(os.getenv("WATCH")) or 0
        if fast > 0 then
            local low, sum = 1e9, 0
            for _ = 1, fast do
                T.seconds(1)
                low, sum = math.min(low, love.timer.getFPS()), sum + love.timer.getFPS()
            end
            io.stdout:write(("  frames a second: %.0f, at worst %d, with %d men on the field\n"):format(sum / fast, low, #player.deployedTroops))
            local see = tonumber(os.getenv("SEE")) -- (where to look then)
            if see then player.masterScreenx, player.screenx = see, see T.frames(20) end
            T.shot("battle-later-" .. m.type)
        end
        if m.type == "command" then
            for k = #player.deployedTroops, 1, -1 do
                if player.deployedTroops[k].faction == "axis" then table.remove(player.deployedTroops, k) end
            end
            for k = 1, 6 do local s = player.deployedTroops[k] s.x, s.targetx, s.y, s.targety = m.tent, m.tent, 330 + k * 8, 330 + k * 8 end
            player.masterScreenx, player.screenx = m.tent - 600, m.tent - 600
            T.seconds(4)
            T.shot("battle-command-taken")
        else
            for k = 1, 6 do local s = player.deployedTroops[k] s.health, s.x, s.targetx = 100, player.endLine + 60, player.endLine + 60 end
        end
        T.untilTrue("won", 25, function() return player.gameState ~= 0 end)
        T.seconds(12) -- (the squad's faces come last)
        T.shot("won")
        clickOn("menu_back")
        rested()
        check(menuPage == 6 and germanSide.warPages.view == "war", "back on the next three missions")
        menuPage = 1
        rested()
        T.move(640, 600)
        T.shot("main-menu-german")
        clickOn("menu_campaign")
        rested()
        T.shot("missions-day-2")
        clickOn("menu_back")
        rested()
        T.shot("units-day-2")
        clickOn("menu_back")
        rested()
        pick("us")
    end

    -- the command abilities, after STEPS=campaign: all of them on the Career page, the ones that bring something
    -- into the battle, and the two that need a spot
    function STEPS.skills()
        local function fill(ids)
            for i = 1, 12 do
                player.skill[i] = { id = ids[i] or 0, name = ids[i] and "x" or "", rarity = ids[i] and (i % 5) + 1 or 0, timer = 0, use = 0 }
            end
        end
        clickOn("gsTab_career")
        rested()
        for page = 0, 2 do
            local ids = {}
            for i = 1, 12 do ids[i] = page * 12 + i <= 35 and page * 12 + i or nil end
            fill(ids)
            T.move(945 + page * 80, 190)
            T.shot("skills-" .. page + 1)
        end
        fill({ 3, 15, 4, 6, 21, 22, 25, 26, 27, 30, 32, 33 })
        clickOn("gsTab_campaign")
        rested()
        clickOn("gsWarTake_1")
        rested()
        clickOn("menu_go")
        T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        T.seconds(2)
        T.shot("skills-bar")
        for i = 3, 12 do playerSkillClick(i) end
        check(#player.deployedVehicles >= 10, "ten vehicles called: " .. #player.deployedVehicles)
        for i, v in ipairs(player.deployedVehicles) do
            v.x, v.y, v.targetx, v.targety = 350 + ((i - 1) % 5) * 210, i <= 5 and 200 or 500, 350 + ((i - 1) % 5) * 210, i <= 5 and 200 or 500
        end
        T.frames(4)
        T.shot("skills-vehicles")
        for _, d in ipairs({ { 1, "gsOwnV1Arrives" }, { 2, "createExplosion" } }) do
            local before = #player.delayedAction
            playerSkillClick(d[1])
            T.frames(3)
            mousePromptLock = 0
            T.click(900, 350)
            T.frames(3)
            local n = 0
            for k = before + 1, #player.delayedAction do if player.delayedAction[k].action == d[2] then n = n + 1 end end
            local want = d[1] == 1 and 4 + 2 or 10 + 2 * 3
            check(n == want and player.skill[d[1]].timer > 1700 and mousePrompt == 0, ("ability %d: %d of %d on their way"):format(d[1], n, want))
        end
        T.seconds(9)
        T.shot("skills-salvo")
    end

    -- the doctrine's page and its button in battle, the abilities' numbers. STEPS=doctrine UNIT=ss
    function STEPS.doctrine()
        local G = germanSide
        local W, P, Doc = G.war, G.warPages, G.doctrine
        local unit = os.getenv("UNIT") or "ss"
        if os.getenv("ASBUILT") == "1" then G.DOCTRINE.BUILT[unit] = true end -- (only to look at: how the map is once its steps are built)
        pick("german")
        clickOn("menu_campaign")
        rested()
        if P.view ~= "units" then clickOn("menu_back") rested() end
        clickOn("gsWarUnit_" .. unit)
        clickOn("gsWarStart")
        rested()
        T.move(640, 690)
        T.shot("doctrine-tab-star")
        clickOn("gsTab_doctrine")
        rested()
        check(P.view == "doctrine", "the DOCTRINE tab opens the page")
        T.move(640, 690)
        T.shot("doctrine-new-war")
        player.gsWar.doctrine.earned = 32
        local map, view = Doc.mapOf(player), P.doctrine.view
        local function at(name) local n = map.byName[name] return 640 + (n.x - view.x) * view.zoom, 400 + (n.y - view.y) * view.zoom end
        local function learn(name)
            view.x, view.y = map.byName[name].x, map.byName[name].y -- (the map moved there: not all of them are on the first screen)
            T.frames(2)
            local x, y = at(name)
            T.click(x, y)
            rested()
            if not check(view.pick == map.byName[name], "a click picks " .. name) then return end
            T.click(1130, 480)
            rested()
            check(W.knows(name), "LEARN IT: " .. name)
        end
        for _, name in ipairs({ "DRILL", "GET UP!", "BANDAGES", "GOOD BOOTS", "DIG IN", "SMOKE", "SPARE MAGAZINES", "RAPID FIRE", "QUICK ORDERS", "RUNNER", "SCOUT REPORT", "BIG PLANS",
            "FRESH CLIP", "BARBED WIRE", "TOURNIQUETS", "SCHNAPPS" }) do learn(name) end
        view.x, view.y, view.pick = 0, 36, nil
        T.move(640, 690)
        T.frames(3)
        T.shot("doctrine-learned")
        view.x, view.y, view.zoom, view.pick = 0, 24, 0.8, nil
        T.frames(3)
        T.shot("doctrine-closer")
        view.x, view.y, view.zoom, view.pick = 0, 0, math.min(0.19, 264 / map.box[4]), nil -- (as far out as the wheel goes)
        T.frames(3)
        T.shot("doctrine-all-of-it")
        view.x, view.y, view.zoom = 0, 30, 0.8
        T.click(at("SPREAD OUT"))
        rested()
        T.shot("doctrine-card-open")
        view.zoom = 0.9
        for side, name in pairs({ left = 180, up = 270, right = 0, down = 90 }) do -- (a look at each branch)
            local n = map.branch[name][4]
            view.x, view.y = n.x, n.y
            view.pick = side == "left" and map.branch[name][7] or side == "up" and map.branch[name][4] or nil
            T.frames(3)
            T.shot("doctrine-branch-" .. side)
        end
        view.x, view.y, view.pick = 0, 0, nil
        if map.byName["COVER ME"] then -- (the SS)
            T.click(at("COVER ME"))
            rested()
            T.move(640, 690)
            T.shot("doctrine-own-card")
        end
        -- a real drag: 300 px to the right
        local x0 = view.x
        T.move(500, 600)
        T.press()
        for k = 1, 6 do T.move(500 + k * 50, 600) end
        T.release()
        rested()
        check(math.abs(x0 - view.x - 300 / view.zoom) < 12, ("dragged: %.0f of %.0f"):format(x0 - view.x, 300 / view.zoom))
        T.shot("doctrine-dragged")
        clickOn("gsTab_campaign")
        rested()
        check(P.view == "war", "back to the missions")
        T.move(640, 690)
        T.shot("doctrine-missions")
        -- abilities: one used, on the career page, in the briefing and in battle
        local ids = { 33, 5, 8, 22 }
        for i = 1, 12 do player.skill[i] = { id = ids[i] or 0, name = ids[i] and "x" or "", rarity = ids[i] and i or 0, timer = 0, use = 0 } end
        T.frames(2)
        player.skill[2].timer = 1800
        T.frames(2)
        clickOn("gsTab_career")
        rested()
        T.move(1020, 190)
        T.shot("doctrine-career")
        clickOn("gsTab_campaign")
        rested()
        clickOn("gsWarTake_1")
        rested()
        T.move(150, 590)
        T.shot("doctrine-briefing")
        clickOn("menu_go")
        T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
        T.seconds(3)
        for k = 1, 6 do local s = player.deployedTroops[k] s.x, s.targetx, s.y, s.targety = 420 + k % 2 * 40, 420 + k % 2 * 40, 130 + k * 75, 130 + k * 75 end
        T.move(640, 300)
        T.frames(10)
        T.shot("doctrine-battle-abilities")
        local bar = P.doctrine.bar
        local function turn() T.click(bar.swords[1], bar.swords[2]) T.frames(8) end
        T.move(1110, 690) -- (the first ability, one place left of the crossed swords)
        T.frames(8)
        check(mouseOverText ~= "" and mouseOverText ~= "Doctrine", "an ability under the mouse: " .. mouseOverText)
        T.move(bar.swords[1], bar.swords[2])
        T.frames(8)
        check(mouseOverText == "Doctrine", "the crossed swords: " .. tostring(mouseOverText))
        T.shot("doctrine-battle-swords")
        turn()
        check(bar.open, "a click turns the page")
        T.move(bar.spot(3))
        T.frames(8)
        T.shot("doctrine-battle-actions")
        local function use(name)
            if not bar.open then turn() end
            for i, n in ipairs(bar.actions()) do
                if n.name == name then T.click(bar.spot(i)) end
            end
            T.frames(6)
        end
        local m = W.mission()
        local before = {}
        for k = 1, 6 do before[k] = player.deployedTroops[k].targetx end
        use("DIG IN")
        check(m.used["DIG IN"] == 1, "DIG IN")
        use("SMOKE")
        check(m.used["SMOKE"] == 1, "SMOKE")
        local moved = false
        for k = 1, 6 do if math.abs(player.deployedTroops[k].targetx - before[k]) > 60 then moved = true end end
        check(not moved, "a click on an action sends nobody off")
        T.seconds(2)
        T.move(640, 640)
        T.shot("doctrine-battle-smoke")
        use("RUNNER")
        check(mousePrompt == 9, "RUNNER asks for a spot")
        T.move(900, 300)
        T.frames(5)
        T.shot("doctrine-battle-runner")
        T.click(900, 300)
        T.frames(8)
        check(m.used["RUNNER"] == 1, "and the click there is his order")
        use("BARBED WIRE")
        check(mousePrompt == 9 and Doc.aiming() == "BARBED WIRE", "BARBED WIRE asks for a spot")
        T.move(760, 320)
        T.frames(5)
        T.shot("doctrine-battle-wire")
        T.click(760, 320)
        T.frames(20)
        check(m.used["BARBED WIRE"] == 1, "and lies there")
        T.move(400, 640)
        T.frames(8)
        T.shot("doctrine-battle-wire-lies")
        for i, n in ipairs(bar.actions()) do if n.name == "DIG IN" then T.move(bar.spot(i)) end end
        T.frames(8)
        T.shot("doctrine-battle-used")
        turn()
        check(not bar.open, "and back to the abilities")
        T.move(640, 300)
        T.frames(8)
        T.shot("doctrine-battle-back")
        T.seconds(20)
        T.shot("doctrine-battle-barrage")
        check(#P.doctrine.missing == 0, "a picture for every step: " .. table.concat(P.doctrine.missing, ", "))
    end

    -- what the Volkssturm's own steps put on the field (script_doctrineVolks.lua). STEPS=volks
    -- what perks and missions bring lies in front of the men, and one picks it up with the mouse (script_war.lua W.layOut). STEPS=pick,lay
    function STEPS.lay()
        local G = germanSide
        local W, P = G.war, G.warPages
        pick("german")
        clickOn("menu_campaign")
        rested()
        if P.view ~= "units" then clickOn("menu_back") rested() end
        clickOn("gsWarUnit_wehr")
        clickOn("gsWarStart")
        rested()
        for _, name in ipairs({ "PANZERFAUST", "STICK GRENADES", "FIRST AID KIT" }) do player.gsWar.doctrine.has[name] = true end
        player.gsWar.offers[1] = W.offer("breakout", player.gsWar)
        clickOn("gsWarTake_1")
        rested()
        for i = 1, 3 do player.bc[i] = { id = 21 } end
        clickOn("menu_go")
        T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        T.move(640, 40)
        T.shot("lay-start")
        local d, kit = player.deployedTroops[1], nil
        for _, l in ipairs(player.lootables) do if l.name == "loot_medKit" then kit = l end end
        if not check(kit and d.medicBag == 0, "the kit lies there, not in his hands") then return end
        local function to(name)
            local l
            for _, o in ipairs(player.lootables) do if o.name == name then l = o end end
            if not check(l, name .. " is there") then return end
            T.click(d.x - player.screenx, d.y - player.screeny)
            T.frames(6)
            check(d.selected, "he is selected")
            T.click(l.x - player.screenx, l.y - player.screeny)
        end
        to("loot_medKit")
        T.untilTrue("he picks it up", 15, function() return d.medicBag == 1 end)
        T.seconds(1)
        T.shot("lay-kit")
        to("loot_panzerFaust")
        T.untilTrue("the Panzerfaust instead", 15, function() return d.lootFaust == 1 end)
        check(d.medicBag == 0, "and the kit is on the ground again")
        T.seconds(1)
        T.shot("lay-swapped")
    end

    function STEPS.volks()
        local G = germanSide
        local W, P, Doc = G.war, G.warPages, G.doctrine
        pick("german")
        clickOn("menu_campaign")
        rested()
        if P.view ~= "units" then clickOn("menu_back") rested() end
        clickOn("gsWarUnit_volks")
        clickOn("gsWarStart")
        rested()
        local book = player.gsWar.doctrine
        for _, name in ipairs({ "FORTRESS TOWN", "KITCHEN TABLES", "NAILS", "GARDEN WALLS", "GUNS OF 1918", "MR. SCHMIDT", "WAIT FOR IT", "MINES", "THE WHOLE TOWN", "MOVING HOUSE", "SOUP" }) do book.has[name] = true end
        player.gsWar.offers[1] = W.offer("hunt", player.gsWar)
        clickOn("gsWarTake_1")
        rested()
        for i = 1, 3 do player.bc[i] = { id = 21 } end
        clickOn("menu_go")
        T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
        T.seconds(2)
        local m, bar = W.mission(), P.doctrine.bar
        check(m.ownTent and #bar.actions() == 5, "five actions: " .. #bar.actions())
        local function look(x) player.masterScreenx, player.screenx = x, x T.frames(6) end
        local function use(name)
            if not bar.open then T.click(bar.swords[1], bar.swords[2]) T.frames(8) end
            for i, n in ipairs(bar.actions()) do if n.name == name then T.click(bar.spot(i)) end end
            T.frames(6)
        end
        T.move(640, 300)
        look(1100)
        T.shot("volks-tent")
        look(1400)
        T.shot("volks-village")
        use("NAILS")
        T.click(700, 330)
        T.frames(10)
        check(m.used["NAILS"] == 1 and #m.nails == 1, "the nails lie there")
        use("KITCHEN TABLES")
        T.click(850, 420)
        T.frames(10)
        check(m.used["KITCHEN TABLES"] == 1, "a barricade")
        use("MINES")
        T.click(1000, 300)
        T.frames(10)
        check(m.used["MINES"] == 1, "the mines")
        use("WAIT FOR IT")
        check(m.wait, "nobody fires")
        for i, n in ipairs(bar.actions()) do if n.name == "WAIT FOR IT" then T.move(bar.spot(i)) end end
        T.frames(8)
        T.shot("volks-built")
        use("WAIT FOR IT")
        check(not m.wait, "and they do again")
        look(900)
        T.move(640, 300)
        T.frames(6)
        T.shot("volks-fortress")
        look(100)
        use("MOVING HOUSE")
        T.click(500, 300)
        T.frames(12)
        check(m.used["MOVING HOUSE"] == 1, "the tent moved")
        T.move(640, 600)
        T.frames(8)
        T.shot("volks-tent-moved")
    end

    -- whose mission it is (script_warForces.lua W.MAIN): the cards, the briefing, two fields, and Berlin's card. STEPS=forces
    function STEPS.forces()
        local W, P = germanSide.war, germanSide.warPages
        pick("german")
        clickOn("menu_campaign")
        rested()
        if P.view ~= "units" then clickOn("menu_back") rested() end
        clickOn("gsWarUnit_wehr")
        clickOn("gsWarStart")
        rested()
        local war = player.gsWar
        local function cards(list)
            for i, c in ipairs(list) do
                war.offers[i] = W.offer(c[1], war)
                war.offers[i].level, war.offers[i].forced = c[3], { main = c[2], drop = c[2] == "airborne", scouts = c[2] == "scout" }
            end
            war.news = nil
            T.frames(4)
        end
        cards({ { "counter", "airborne", 3 }, { "rearguard", "ranger", 4 }, { "houses", "vg", 2 } })
        T.shot("forces-cards-1")
        cards({ { "breakout", "scout", 2 }, { "points", "french", 2 }, { "blitz", "29th", 3 } })
        T.shot("forces-cards-2")
        for _, c in ipairs({ { "counter", "airborne" }, { "counter", "vg" }, { "counter", "scout" } }) do
            cards({ { c[1], c[2], 3 } })
            clickOn("gsWarTake_1")
            rested()
            if c[2] == "airborne" then T.shot("forces-briefing") end
            for k = 1, 3 do player.bc[k] = { id = 21 } end
            clickOn("menu_go")
            T.untilTrue(c[2], 20, function() return player.gameState == 0 end)
            T.seconds(3)
            local x, n = 3000, 0
            for _, d in ipairs(player.deployedTroops) do
                if d.faction == "axis" then
                    n = n + 1
                    d.flagged = 900
                    if n <= 7 then d.x, d.y, d.targetx, d.targety = x + n * 70, 200 + (n % 3) * 130, x + n * 70, 200 + (n % 3) * 130 end
                end
            end
            player.masterScreenx, player.screenx = x - 400, x - 400
            T.seconds(0.5)
            T.shot("forces-field-" .. c[2])
            war.mission, player.gameState, player.ui_gameStarted, menuPage = nil, 1, 0, 6
            clearNPCs() -- (as after a mission: the men of the last field stood on the next one)
            P.show("war")
            rested()
        end
        war.front, war.stand = 332, true
        W.makeOffers()
        T.frames(4)
        T.shot("forces-berlin")
        war.front, war.stand = 60, nil
        W.makeOffers()
    end

    -- the three regiments of 2026-12-29 and their vehicles (script_warAllies.lua): the cards, a briefing, each on the field. STEPS=allies
    function STEPS.allies()
        local W, P = germanSide.war, germanSide.warPages
        pick("german")
        clickOn("menu_campaign")
        rested()
        if P.view ~= "units" then clickOn("menu_back") rested() end
        clickOn("gsWarUnit_wehr")
        clickOn("gsWarStart")
        rested()
        local war = player.gsWar
        local function cards(list)
            for i, c in ipairs(list) do
                war.offers[i] = W.offer(c[1], war)
                war.offers[i].level, war.offers[i].day, war.offers[i].forced = c[3], 25, { main = c[2], brings = true }
            end
            war.news = nil
            T.frames(4)
        end
        cards({ { "counter", "british", 3 }, { "hold", "canadian", 4 }, { "breakout", "armored", 2 } })
        T.shot("allies-cards")
        for _, main in ipairs({ "british", "canadian", "armored" }) do
            cards({ { "counter", main, 3 } })
            clickOn("gsWarTake_1")
            rested()
            if main == "british" then T.shot("allies-briefing") end
            for k = 1, 3 do player.bc[k] = { id = 21 } end
            clickOn("menu_go")
            T.untilTrue(main, 20, function() return player.gameState == 0 end)
            T.seconds(2)
            local m = W.mission()
            local x, n = 3000, 0
            for _ = 1, 3 do m.clock = 1000 W.longSecond(m) end
            local k = 0
            for _, v in ipairs(player.deployedVehicles) do
                if v.faction == "axis" then k = k + 1 v.x, v.y, v.targetx, v.targety, v.flagged, v.rotation = x + 130 + k * 200, 560, x + 130 + k * 200, 560, 900, math.rad(90) v.turretCurrentAngle, v.turretTargetAngle = v.rotation, v.rotation end
            end
            for _, d in ipairs(player.deployedTroops) do
                if d.faction == "axis" then
                    n = n + 1
                    d.flagged = 900
                    if n == 7 then d.gsArmy, d.gsRegiment, d.modularVariant = m.forced.main, nil, nil W.makePolice(m, d) end -- (a guard and an officer of theirs)
                    if n == 8 then d.gsArmy, d.gsRegiment, d.modularVariant, d.tag, d.name = m.forced.main, nil, nil, "officer", "German officer" end
                    if n <= 9 then d.x, d.y, d.targetx, d.targety = x + 100 + n * 85, 170 + (n % 3) * 90, x + 100 + n * 85, 170 + (n % 3) * 90 end
                end
            end
            player.masterScreenx, player.screenx = x - 100, x - 100
            T.seconds(0.4)
            T.shot("allies-field-" .. main)
            if main == "british" then -- (the set-piece attack: the round for range, the shells, the men behind them)
                m.clock, m.brit = 33, nil
                for i = 1, 6 do local d = player.deployedTroops[i] d.health, d.x, d.y, d.targetx, d.targety = 5000, x - 650, 120 + i * 70, x - 650, 120 + i * 70 end
                player.masterScreenx, player.screenx = x - 750, x - 750
                T.untilTrue("the round for range", 10, function() return type(m.brit) == "table" and m.brit.fire end)
                T.seconds(0.7)
                T.shot("allies-british-range")
                for _, d in ipairs(player.deployedTroops) do
                    if d.id == m.brit.lead then
                        print(("  their officer: %d, %d; your men %d; state %s, flagged %s"):format(d.x, d.y, player.deployedTroops[1].x, tostring(d.state), tostring(d.flagged)))
                        player.masterScreenx, player.screenx = d.x - 640, d.x - 640
                    end
                end
                T.seconds(0.2)
                T.shot("allies-british-officer")
                player.masterScreenx, player.screenx = x - 750, x - 750
                T.untilTrue("the barrage", 40, function() return m.brit.fire and m.brit.fire.sent >= 4 end)
                T.seconds(0.5)
                T.shot("allies-british-barrage")
                T.untilTrue("they follow", 40, function() return not m.brit.fire end)
                T.seconds(0.7)
                T.shot("allies-british-forward")
            end
            war.mission, player.gameState, player.ui_gameStarted, menuPage = nil, 1, 0, 6
            clearNPCs()
            P.show("war")
            rested()
        end
    end

    -- three stars for the missions you want (script_warStars.lua). STEPS=stars
    function STEPS.stars()
        local W, P = germanSide.war, germanSide.warPages
        pick("german")
        clickOn("menu_campaign")
        rested()
        if P.view ~= "units" then clickOn("menu_back") rested() end
        clickOn("gsWarUnit_wehr")
        clickOn("gsWarStart")
        rested()
        player.gsWar.stars, player.gsWar.news = nil, nil
        T.frames(4)
        T.shot("stars-missions")
        clickOn("gsWarStars")
        rested()
        T.shot("stars-none")
        clickOn("gsWarStar_rearguard")
        clickOn("gsWarStar_rearguard")
        clickOn("gsWarStar_hold")
        T.frames(4)
        T.shot("stars-given")
        check(player.gsWar.stars.rearguard == 2 and player.gsWar.stars.hold == 1, "two and one")
        clickOn("menu_back")
        rested()
        player.gsWar.news = "Ärmelband Aachen: the front held anyway.\nYou have earned the Ärmelband Ardennen in silver!"
        T.frames(4)
        T.shot("stars-news")
        check(P.view == "war", "back to the missions")
        player.gsWar.news, player.gsWar.stars = nil, nil
    end

    -- a pile of Volkssturm, the airburst it brings and a Jäger who calls it out (script_usHard.lua), then a late wave. STEPS=pile
    function STEPS.pile()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("german") end
        clickOn("menu_classic")
        rested()
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        T.seconds(1)
        local G, ox = germanSide, player.screenx
        player.forest, player.currentWave, player.deployTimer = {}, 60, 0
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        for _, p in ipairs({ { 560, 250 }, { 560, 480 }, { 720, 250 }, { 720, 480 } }) do createMNB2Trench(ox + p[1], p[2]) end
        for _ = 1, 100 do G.enlistFree("volks", "rifle") end
        local n = 0
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "allied" then
                n = n + 1
                d.x, d.y, d.selected = ox + 500 + (n % 10) * 30, 180 + math.floor((n - 1) / 10) * 36, false
                d.targetx, d.targety = d.x, d.y
            end
        end
        player.masterScreenx, player.screenx = ox, ox
        T.seconds(0.5)
        T.shot("pile-before")
        local function up() local k = 0 for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.dead ~= 1 and d.health > 10 then k = k + 1 end end return k end
        -- twelve Jäger at the front: one of them calls it out
        for i = 1, 12 do
            G.enlistFree("jager", "rifle")
            local d = player.deployedTroops[#player.deployedTroops]
            d.x, d.y, d.selected = ox + 900 + (i % 2) * 40, 100 + i * 40, false
            d.targetx, d.targety = d.x, d.y
        end
        local before, sent = up(), G.pileBursts()
        check(sent == 2, "two airbursts due for a pile of 100: " .. sent)
        for _, a in ipairs(player.delayedAction) do if a.action == "gsPileBurst" then a.timer = 0.5 end end
        T.seconds(1.5)
        T.shot("pile-warning")
        T.untilTrue("the burst", 20, function()
            player.deployTimer = 0
            for _, a in ipairs(player.delayedAction) do if a.action == "gsPileBurstNow" then return false end end
            return true
        end)
        T.frames(6)
        T.shot("pile-burst")
        T.seconds(3)
        T.shot("pile-after")
        local pinned, far = 0, 0
        for _, d in ipairs(player.deployedTroops) do if d.pinned == 1 then if d.gsGroup == "jager" then far = far + 1 else pinned = pinned + 1 end end end
        check(up() < before - 15, "it hurts: " .. before .. ", " .. up())
        check(up() > before / 3 and far == 0, "but only those under it: " .. up() .. ", Jäger pinned " .. far)
        -- a late wave with everything: the calls one after the other
        player.currentWave, player.delayedAction = 130, {}
        spawnMNB2Wave()
        for k = 1, 5 do
            for _ = 1, 9 do player.deployTimer, player.mnb2Miss = 0, 0 T.seconds(1) end
            T.shot("pile-late-" .. k)
        end
        check(player.gameState == 0 or up() == 0, "the battle runs on")
    end

    -- the three ordinary missions of 2026-12-28 (script_warFields.lua). STEPS=fields
    function STEPS.fields()
        local W, P = germanSide.war, germanSide.warPages
        pick("german")
        clickOn("menu_campaign")
        rested()
        if P.view ~= "units" then clickOn("menu_back") rested() end
        clickOn("gsWarUnit_wehr")
        clickOn("gsWarStart")
        rested()
        local which = os.getenv("SIX") and tonumber(os.getenv("SIX")) or 0 -- (SIX=1, 2: the second six, script_warFields2.lua)
        local three = ({ [0] = { "houses", "relief", "guns" }, { "raid", "points", "demo" }, { "escort", "fallback", "hold" } })[which]
        for i, kind in ipairs(three) do
            player.gsWar.offers[i] = W.offer(kind, player.gsWar)
            player.gsWar.offers[i].level = 3
        end
        player.gsWar.wins = tonumber(os.getenv("WINS")) -- (WINS=6: so many in a row, at the front's bar)
        T.frames(4)
        T.shot("fields-cards" .. which)
        local keep = player.gsWar.offers
        local places = { houses = { 1700, 3200 }, relief = { 4060 }, guns = { 2700, 4700 }, raid = { 3700 }, points = { 1700, 4060 }, demo = { 2060, 4500 },
            escort = { 0, 2760 }, fallback = { 5500, 3600 }, hold = { 3000 } }
        for i, kind in ipairs(three) do
            player.gsWar.offers = { keep[1], keep[2], keep[3] }
            clickOn("gsWarTake_" .. i)
            rested()
            for k = 1, 3 do player.bc[k] = { id = 21 } end
            clickOn("menu_go")
            T.untilTrue(kind, 20, function() return player.gameState == 0 end)
            if kind == "relief" then T.seconds(2) T.shot("fields-relief-look") end
            T.seconds(kind == "guns" and 21 or 4)
            local m = W.mission()
            check(m.type == kind, kind .. " runs")
            for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" then d.flagged = 900 end end
            for _, v in ipairs(player.deployedVehicles) do v.flagged = 900 end
            fadeAllRoofs()
            for k, x in ipairs(places[kind]) do
                player.masterScreenx, player.screenx = x, x
                T.seconds(1)
                T.shot("fields-" .. kind .. k)
            end
            player.gsWar.mission, player.gameState, player.ui_gameStarted, menuPage = nil, 1, 0, 6
            P.show("war")
            rested()
        end
    end

    -- the Tank Hunt's ambush as it is played (script_warMissions.lua). STEPS=hunt
    function STEPS.hunt()
        local G = germanSide
        local W, P = G.war, G.warPages
        pick("german")
        clickOn("menu_campaign")
        rested()
        if P.view ~= "units" then clickOn("menu_back") rested() end
        clickOn("gsWarUnit_volks")
        clickOn("gsWarStart")
        rested()
        player.gsWar.offers[1] = W.offer("hunt", player.gsWar)
        player.gsWar.offers[1].level = 3
        T.frames(4)
        T.shot("hunt-card")
        clickOn("gsWarTake_1")
        rested()
        T.shot("hunt-briefing")
        for i = 1, 3 do player.bc[i] = { id = 21 } end
        local look = os.getenv("LOOK") -- (LOOK=1: the convoy stops and two men look into an empty house)
        W.HUNT.search = look and { 100, 100, 100, 100, 100, 100 } or {}
        clickOn("menu_go")
        T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
        T.seconds(2)
        local m = W.mission()
        T.move(640, 300)
        if look then
            T.untilTrue("they stop", 90, function() return m.search and m.search.from end)
            m.search.house = 5
            T.seconds(1)
            T.shot("hunt-stopped")
            T.seconds(4)
            T.shot("hunt-looking")
            T.untilTrue("they drive on", 20, function() return not m.search end)
            T.seconds(1)
            T.shot("hunt-driving-on")
            check(m.unaware, "they found nobody")
            return
        end
        T.shot("hunt-start")
        local function tank() for _, v in ipairs(player.deployedVehicles) do if v.faction == "axis" and v.dead ~= 1 and v.health > 0 then return v end end end
        T.untilTrue("a Sherman", 60, function() return tank() end)
        player.masterScreenx, player.screenx = 2300, 2300
        T.seconds(2)
        T.shot("hunt-coming")
        player.masterScreenx, player.screenx = 1400, 1400
        T.untilTrue("at the hedge", 60, function() return tank().x < 2600 end)
        T.shot("hunt-gap")
        T.untilTrue("in the middle", 60, function() return tank().x < 2250 end)
        check(m.unaware, "nobody has noticed anything")
        T.shot("hunt-middle")
        for i = 1, 3 do zooking2(player.deployedTroops[i], tank().x, tank().y) end
        T.seconds(0.6)
        T.shot("hunt-fire")
        T.seconds(3)
        T.shot("hunt-fight")
        check(not m.unaware, "now they have")
        T.seconds(12)
        T.shot("hunt-after")
        for _ = 1, 40 do -- (the tanks burnt, the men still to be found: circles, and ticks on the minimap)
            for _, v in ipairs(player.deployedVehicles) do if v.faction == "axis" then v.health, v.dead = 0, 1 end end
            for i = 1, 6 do player.deployedTroops[i].dead, player.deployedTroops[i].health = 0, player.deployedTroops[i].maxHealth end
            if m.standing then break end
            T.seconds(1)
        end
        if W.markLast(true) == 0 then
            for k = 1, 3 do spawnAxisTroops(2500 + k * 70, 330, "") player.deployedTroops[#player.deployedTroops].x = 2300 + k * 70 end
        end
        T.seconds(1.2)
        player.masterScreenx, player.screenx = 1700, 1700
        T.frames(8)
        T.shot("hunt-marked")
    end

    -- what the units' own steps put on the field (script_doctrineSS.lua and the others). STEPS=steps UNIT=ss|fj|brand|wehr|vg|luft|jager|feld
    function STEPS.steps()
        local G, unit = germanSide, os.getenv("UNIT") or "ss"
        local W, P, Doc, K = G.war, G.warPages, G.doctrine, G.doctrineKit
        pick("german")
        clickOn("menu_campaign")
        rested()
        if P.view ~= "units" then clickOn("menu_back") rested() end
        clickOn("gsWarUnit_" .. unit)
        clickOn("gsWarStart")
        rested()
        local book, bar, m = player.gsWar.doctrine, P.doctrine.bar, nil
        local function troops() return player.deployedTroops end
        local function look(x) player.masterScreenx, player.screenx = x, x T.frames(6) end
        local function go(kind, ...)
            book.has = {}
            for _, name in ipairs({ ... }) do book.has[name] = true end
            player.gsWar.offers[1] = W.offer(kind, player.gsWar)
            clickOn("gsWarTake_1")
            rested()
            for i = 1, 3 do player.bc[i] = { id = 21 } end
            clickOn("menu_go")
            T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
            T.seconds(1)
            m = W.mission()
            bar.open = false
        end
        local function use(name)
            if not bar.open then T.click(bar.swords[1], bar.swords[2]) T.frames(8) end
            for i, n in ipairs(bar.actions()) do if n.name == name then T.click(bar.spot(i)) end end
            T.frames(6)
        end
        local function squad(x, y, step) for i = 1, 6 do local d = troops()[i] d.x, d.y = x + (i % 2) * 40, y + i * (step or 60) d.targetx, d.targety = d.x, d.y end end
        local function quiet() for _, d in ipairs(troops()) do d.detectRange = 0 end end
        T.move(640, 200)
        if unit == "ss" then
            for i, spec in ipairs({ "rifle", "gunner", "medic", "officer", "rifle", "engy" }) do troops()[i].spec = spec end
            go("bunker", "PATROL REPORT", "TURNED ROUND", "MG 42", "MG NEST", "COVER ME", "GRENADES FIRST", "BUNKER CRACKERS", "THROUGH THE GAP", "FLAMETHROWER", "PANZERSCHRECK")
            quiet()
            check(m.tape and #bar.actions() == 5, "tape, and five actions: " .. #bar.actions())
            squad(4080, 60, 85)
            look(3950)
            T.shot("ss-tape")
            local list = K.bunkers()
            squad(4650, 60, 85)
            look(4350)
            use("COVER ME")
            T.move(list[1].x - player.screenx, list[1].y - player.screeny)
            T.frames(6)
            T.shot("ss-cover-me")
            T.click(list[1].x - player.screenx, list[1].y - player.screeny)
            T.frames(8)
            check(m.used["COVER ME"] == 1, "COVER ME: " .. tostring(m.used["COVER ME"]))
            use("GRENADES FIRST")
            T.click(5000 - player.screenx, 330)
            T.seconds(1.2)
            T.shot("ss-grenades")
            check(m.used["GRENADES FIRST"] == 1, "GRENADES FIRST")
            T.seconds(4)
            T.shot("ss-grenades-land")
            for i = #troops(), 1, -1 do if troops()[i].faction == "axis" and not K.inside(list[2], troops()[i]) then table.remove(troops(), i) end end
            quiet()
            squad(4980, 60, 85)
            look(4700)
            local d = troops()[1]
            d.x, d.y = list[1].x, list[1].y
            d.targetx, d.targety = d.x, d.y
            T.seconds(2)
            T.shot("ss-turned-round")
            d = troops()[6]
            d.x, d.y = list[2].x - 80, list[2].y
            d.targetx, d.targety = d.x, d.y
            use("BUNKER CRACKERS")
            check(#m.charges == 1, "the charge burns")
            T.seconds(3.3)
            T.shot("ss-charge")
            T.seconds(4)
            T.shot("ss-charge-after")
            check(#K.bunkers() == 1, "one bunker is left: " .. #K.bunkers())
            squad(3400, 60, 85)
            look(3000)
            T.seconds(12)
            T.shot("ss-nest")
            check(m.nests == 1, "sandbags in front of the gunner: " .. tostring(m.nests))
        elseif unit == "wehr" then
            for i, spec in ipairs({ "rifle", "gunner", "medic", "officer", "scout", "comms" }) do troops()[i].spec = spec end
            go("blitz", "MORE OF US", "TWO TANKS", "TANK RIDERS", "SMOKE SHELLS", "WALKING FIRE", "FLARE", "EVERYBODY CALLS", "TANK, HERE!", "FOLLOW ME!", "KEEP UP")
            look(0)
            T.shot("wehr-company")
            use("SMOKE SHELLS")
            T.click(900, 330)
            T.seconds(2)
            T.shot("wehr-smoke")
            check(m.used["SMOKE SHELLS"] == 1, "SMOKE SHELLS")
            use("WALKING FIRE")
            T.seconds(9)
            look(math.max(0, troops()[1].x - 100))
            T.shot("wehr-walking-fire")
            use("TANK, HERE!")
            T.click(760, 500)
            check(m.drive, "the tank drives")
            use("EVERYBODY CALLS")
            T.click(700, 300)
            T.seconds(6)
            T.shot("wehr-strafe")
        elseif unit == "vg" then
            for i, spec in ipairs({ "rifle", "gunner", "medic", "officer", "rifle", "comms" }) do troops()[i].spec = spec end
            go("rearguard", "PAK FRONT", "GUNS FOR EVERYONE", "SANDBAGS", "GUN, THERE!", "HEADS DOWN!", "NUMBERS", "ONE FOR EACH", "HURRAH!")
            look(1000)
            T.shot("vg-pak")
            use("SANDBAGS")
            T.click(760, 250)
            T.seconds(1)
            check(m.used["SANDBAGS"] == 1, "SANDBAGS")
            use("GUN, THERE!")
            T.click(1050, 330)
            T.seconds(2.4)
            T.shot("vg-gun-there")
            check(m.used["GUN, THERE!"] == 1, "GUN, THERE!")
        elseif unit == "luft" then
            for i, spec in ipairs({ "rifle", "gunner", "medic", "officer", "rifle", "comms" }) do troops()[i].spec = spec end
            go("rearguard", "THE 88", "TWO GUNS", "GUN PIT", "BARRELS DOWN", "MARKER", "TOP COVER", "LIE LOW")
            look(1000)
            T.shot("luft-88s")
            local n = 0
            for _, v in ipairs(player.deployedVehicles) do if v.tag == "pak88" and v.faction == "allied" then n = n + 1 end end
            check(n == 2, "two 88s: " .. n)
            use("MARKER")
            T.click(1050, 330)
            T.seconds(1)
            check(m.used["MARKER"] == 1, "MARKER")
            T.seconds(7.5)
            T.shot("luft-marker")
        elseif unit == "jager" then
            for i, spec in ipairs({ "rifle", "gunner", "medic", "officer", "sniper", "scout" }) do troops()[i].spec = spec end
            go("ambush", "FELLED TREE", "HEDGE", "TRIP WIRE", "MINED ROAD", "NOT YET", "TREE POST", "FOXHOLES", "TRAFFIC JAM", "RICH PICKINGS", "THAT ONE")
            look(1500)
            use("FELLED TREE")
            T.click(1000, 360)
            T.seconds(0.6)
            check(m.used["FELLED TREE"] == 1 and #m.logs == 1, "FELLED TREE")
            use("TRIP WIRE")
            T.click(860, 360)
            T.seconds(0.6)
            check(#m.wires == 3, "TRIP WIRE")
            use("HEDGE")
            T.click(560, 250)
            T.seconds(0.6)
            squad(1700, 60, 85)
            local v = 0
            for _, h in ipairs(player.forest) do if h.gsPlanted then v = v + 1 end end
            check(v == 3, "HEDGE: " .. v)
            T.seconds(1)
            T.shot("jager-tree-wire-hedge")
            use("NOT YET")
            T.untilTrue("the convoy", 60, function() return m.sent >= 3 end)
            T.untilTrue("a lorry burns on the mine", 90, function() return (m.stopped or 0) >= 1 end)
            look(2900)
            T.seconds(1)
            T.shot("jager-mined-road")
            check(m.jam, "TRAFFIC JAM")
        elseif unit == "feld" then
            for i, spec in ipairs({ "rifle", "gunner", "medic", "officer", "rifle", "light" }) do troops()[i].spec = spec end
            go("road", "SANDBAGS", "PARKED ACROSS", "OWN CAR", "BIGGER CAR", "HANDS UP!", "WHITE FLAG", "SURRENDER!", "BEHIND ME!", "THIS WAY!", "HALT!", "SHOULDER TO SHOULDER")
            look(2000)
            T.seconds(1)
            T.shot("feld-roadblock")
            local seen = {}
            for _, v in ipairs(player.deployedVehicles) do if v.gsCar then seen[v.tag] = (seen[v.tag] or 0) + 1 end end
            check(seen.halfTrack == 1 and seen.m20 == 1, "the halftrack and the armoured car")
            quiet()
            local x = troops()[1].x
            for k = 1, 5 do
                spawnAxisTroops(x + 230 + k * 20, 150 + k * 80, "frontal")
                local d = troops()[#troops()]
                d.x, d.y, d.targetx, d.targety, d.detectRange, d.gsWarMan, d.maxHealth, d.health = x + 230 + k * 20, 150 + k * 80, x + 230 + k * 20, 150 + k * 80, 0, true, 100, k < 4 and 40 or 100
            end
            T.seconds(1)
            T.shot("feld-before-surrender")
            use("SURRENDER!")
            T.frames(12)
            T.shot("feld-surrender")
            check((m.prisoners or 0) >= 3, "SURRENDER!: " .. tostring(m.prisoners))
        elseif unit == "fj" then
            go("breakout", "WEAPONS CRATE", "SECOND PLANE", "JUMP ANYWHERE", "GLIDER", "OLD PARACHUTES", "WHISTLE")
            quiet()
            T.seconds(1)
            T.shot("fj-crate-falls")
            T.seconds(5)
            T.shot("fj-crate")
            use("SECOND PLANE")
            T.click(800, 300)
            T.seconds(2)
            T.shot("fj-second-plane")
            T.seconds(5)
            T.shot("fj-second-plane-landed")
            check(m.used["SECOND PLANE"] == 1, "SECOND PLANE")
            use("JUMP ANYWHERE")
            look(1200)
            T.click(640, 330)
            check(m.air, "in the air")
            T.seconds(5)
            T.shot("fj-jump")
            T.seconds(6)
            T.shot("fj-jump-landed")
            check(not m.air and troops()[1].x > 1500, "landed at " .. math.floor(troops()[1].x))
        else
            for i, spec in ipairs({ "rifle", "gunner", "medic", "officer", "rifle", "engy" }) do troops()[i].spec = spec end
            go("bunker", "INSIDE JOB", "STOLEN MAP", "SOFT BOOTS", "ALL AT ONCE", "ONE GUARD LESS", "SMOKE TOO", "THUNDER", "WHAT WAS THAT?", "FALSE ORDERS")
            quiet()
            squad(4350, 60, 85)
            look(4300)
            T.shot("brand-inside-job")
            use("SOFT BOOTS")
            check(m.hush, "they hold their fire")
            for i, n in ipairs(bar.actions()) do if n.name == "SOFT BOOTS" then T.move(bar.spot(i)) end end
            T.frames(8)
            T.shot("brand-soft-boots")
            use("SOFT BOOTS")
            check(not m.hush, "and shoot again")
            use("SMOKE TOO")
            T.click(500, 330)
            T.seconds(2)
            T.shot("brand-smoke")
            squad(4500, 60, 85)
            use("ALL AT ONCE")
            T.click(5000 - player.screenx, 330)
            T.seconds(5)
            T.shot("brand-all-at-once")
            check(m.used["ALL AT ONCE"] == 1, "ALL AT ONCE")
            local tent = K.tents()[1]
            for i = #troops(), 1, -1 do if troops()[i].faction == "axis" and math.abs(troops()[i].x - tent.x) < 700 then table.remove(troops(), i) end end
            squad(tent.x - 200, 60, 85)
            local d = troops()[1]
            d.x, d.y = tent.x, tent.y
            d.targetx, d.targety = d.x, d.y
            look(tent.x - 640)
            use("FALSE ORDERS")
            T.click(1150, 330)
            check(m.used["FALSE ORDERS"] == 1, "FALSE ORDERS")
            look(tent.x + 100)
            T.seconds(20)
            T.shot("brand-b17")
        end
        check(#P.doctrine.missing == 0, "a picture for every step: " .. table.concat(P.doctrine.missing, ", "))
    end

    -- the two Shermans of a Blitz drive in from the end of the field (script_war.lua W.shermans). STEPS=shermans
    function STEPS.shermans()
        local G = germanSide
        local W, P = G.war, G.warPages
        pick("german")
        clickOn("menu_campaign")
        rested()
        if P.view ~= "units" then clickOn("menu_back") rested() end
        clickOn("gsWarUnit_wehr")
        clickOn("gsWarStart")
        rested()
        player.gsWar.offers[1] = W.offer("blitz", player.gsWar)
        clickOn("gsWarTake_1")
        rested()
        T.shot("blitz-briefing")
        clickOn("menu_go")
        T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
        T.seconds(2)
        -- (your squad and tanks most of the way through already, with the last Americans before them gone)
        local at = player.endLine - 1300
        for k = #player.deployedTroops, 1, -1 do
            local d = player.deployedTroops[k]
            if d.faction == "axis" and d.x < at + 900 then table.remove(player.deployedTroops, k)
            elseif d.faction == "allied" then d.x, d.targetx = at - (k % 3) * 60, at - (k % 3) * 60 end
        end
        for k = 1, 5 do -- (a tank drives up to 200 px behind the foremost American, the game's rule; these stand there and don't fire)
            spawnAxisTroops(at + 500, 60 + k * 110, "")
            local e = player.deployedTroops[#player.deployedTroops]
            e.maxHealth, e.health, e.targetx, e.targety, e.gsStay = 5000, 5000, e.x, e.y, true
            e.weapon.ammo, e.actionTimer = 0, 60
        end
        local function theirs()
            local list = {}
            for _, v in ipairs(player.deployedVehicles) do if v.faction == "axis" and v.tag == "panzer4" then list[#list + 1] = v end end
            return list
        end
        T.untilTrue("both Shermans", 12, function() return #theirs() == 2 end)
        T.seconds(3)
        local tanks = theirs()
        check(#tanks == 2, "both are still there three seconds later: " .. #tanks)
        local from = tanks[1] and tanks[1].x or 0
        player.masterScreenx, player.screenx = at - 150, at - 150
        T.seconds(8)
        T.shot("shermans-coming")
        check(tanks[1] and tanks[1].x < from - 100, "and driving in: from " .. math.floor(from) .. " to " .. math.floor(tanks[1] and tanks[1].x or 0))
        T.seconds(6)
        T.shot("shermans-here")
    end

    -- calling from an HQ tent: right click it, left click a call, left click the spot. STEPS=hqcalls UNIT=volks
    function STEPS.hqcalls()
        local G = germanSide
        local W, P, HQ = G.war, G.warPages, G.hqCalls
        pick("german")
        clickOn("menu_campaign")
        rested()
        if P.view ~= "units" then clickOn("menu_back") rested() end
        clickOn("gsWarUnit_" .. (os.getenv("UNIT") or "volks"))
        clickOn("gsWarStart")
        rested()
        player.gsWar.offers[1] = W.offer(os.getenv("KIND") or "breakout", player.gsWar)
        clickOn("gsWarTake_1")
        rested()
        T.move(640, 690)
        T.shot("hq-briefing" .. (os.getenv("KIND") and "-" .. os.getenv("KIND") or ""))
        if os.getenv("KIND") then return end -- (only its words)
        clickOn("menu_go")
        T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
        T.seconds(2)
        local tent
        local us = HQ.american() -- (the SS and the Brandenburgers: theirs is far out, and guarded)
        for _, b in ipairs(player.buildings) do if b.name == "tent" and HQ.at(b.x, b.y) and (not us or b.x > 2000) then tent = tent or b end end
        if not check(tent, "an HQ tent") then return end
        if us then
            for k = #player.deployedTroops, 1, -1 do
                local e = player.deployedTroops[k]
                if e.faction == "axis" and math.abs(e.x - tent.x) < 900 then table.remove(player.deployedTroops, k) end
            end
            for k = 1, 6 do local s = player.deployedTroops[k] s.x, s.targetx, s.y, s.targety = tent.x - 250, tent.x - 250, 100 + k * 80, 100 + k * 80 end
            for k = 1, 8 do
                spawnAxisTroops(tent.x + 560 + k % 4 * 30, 240 + k * 22, "")
                local e = player.deployedTroops[#player.deployedTroops]
                e.targetx, e.targety, e.gsStay = e.x, e.y, true
                e.weapon.ammo, e.actionTimer = 0, 60 -- (to look at: they stand there)
            end
        end
        player.masterScreenx, player.screenx = math.max(0, tent.x - 500), math.max(0, tent.x - 500)
        T.frames(5)
        local function sx() return tent.x - player.screenx end
        local function right(x, y) T.move(x, y) love.mousepressed(x, y, 2, false, 1) T.frames(1) love.mousereleased(x, y, 2, false, 1) T.frames(5) end
        T.move(sx(), tent.y + 48)
        T.frames(5)
        T.shot("hq-hover")
        right(sx(), tent.y + 48)
        check(HQ.open == tent, "a right click opens the list")
        T.move(640, 640)
        T.frames(5)
        T.shot("hq-list-nobody")
        right(sx(), tent.y + 48)
        check(not HQ.open, "another one closes it")
        local d = player.deployedTroops[2]
        d.x, d.targetx, d.y, d.targety = tent.x, tent.x, tent.y - 10, tent.y - 10
        T.seconds(2)
        T.shot("hq-man-inside")
        right(sx(), tent.y + 48)
        local rx, ry, rw, rh = HQ.row(3)
        T.move(rx + rw / 2, ry + rh / 2)
        T.frames(5)
        T.shot("hq-list")
        check(mouseOverText:find(HQ.list()[3].name:sub(1, 3):lower(), 1, true) or mouseOverText:lower():find(HQ.list()[3].name:lower(), 1, true),
            "its words at the mouse: " .. tostring(mouseOverText))
        local was = {}
        for k = 1, 6 do was[k] = player.deployedTroops[k].targetx end
        T.click(rx + rw / 2, ry + rh / 2)
        T.frames(5)
        check(mousePrompt == HQ.list()[3].prompt and not HQ.open, HQ.list()[3].name .. " asks for a spot")
        T.move(1100, 330)
        T.frames(5)
        T.shot("hq-where")
        T.click(1100, 330)
        T.frames(5)
        for k = 1, 6 do check(math.abs(player.deployedTroops[k].targetx - was[k]) < 60, "nobody walks off: " .. k) end
        T.untilTrue("the call gets through", 60, function() return HQ.wait(3) > 0 end)
        T.shot("hq-through")
        right(sx(), tent.y + 48)
        T.move(640, 640)
        T.frames(5)
        T.shot("hq-list-waiting")
        if us then -- (the P-38 over them)
            T.untilTrue("the plane", 20, function() for _, p in ipairs(player.planes) do if p.sprite == "me262Sprite" and p.x < tent.x + 700 then return true end end end)
            T.shot("hq-us-plane")
            T.seconds(1.2)
            T.shot("hq-us-rockets")
            return
        end
        T.seconds(14)
        T.shot("hq-barrage")
    end

    -- a man's own column in a battle, after STEPS=campaign: the unit's roles without holes, then his upgrades and
    -- his skills for every role (script_war.lua, script_hudIcons.lua). STEPS=pick,campaign,upgrades UNIT=vg
    function STEPS.upgrades()
        clickOn("menu_go")
        T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
        T.seconds(2)
        local unit = germanSide.war.unitOf()
        local d = player.deployedTroops[3]
        local function open(spec, skill, gun)
            specDisplay, skillDisplay, abilityDisplay = 0, 0, 0
            d.health, d.dead = 100, 0
            d.spec, d.promo, d.skillUpgrade, d.weaponUpgrade = spec, 1, skill or 0, gun or 0
        end
        open("")
        iconClick(d.id)
        T.frames(5)
        local tops, n = {}, 0
        for _, b in ipairs(buttons) do
            local spec = tostring(b.label):match("^specking_(%a+)$")
            if spec then tops[#tops + 1], n = b.Y, n + 1 check(unit.roles[spec], spec .. " is one of theirs") end
        end
        table.sort(tops)
        for i = 2, #tops do check(tops[i] - tops[i - 1] == 50, "no hole in the column: " .. tops[i] - tops[i - 1]) end
        T.shot("column-" .. unit.id)
        local x = 3 * 60 + 22
        T.move(x, 632 - n * 50) -- (over the top one: nothing there)
        T.frames(3)
        check(mouseOverText == "", "no words where a hidden role stood: " .. tostring(mouseOverText))
        local top
        for _, b in ipairs(buttons) do if tostring(b.label):match("^specking_") and b.Y == tops[1] then top = b end end
        T.move(x, tops[1] + 15 - player.screeny)
        T.frames(3)
        check(mouseOverText == top.mouseOverText and mouseOverText ~= "", "the top role's own words: " .. tostring(mouseOverText))
        T.shot("column-hover-" .. unit.id)
        local label = top.label:match("_(%a+)$")
        T.click(x, tops[1] + 15 - player.screeny)
        T.frames(5)
        check(d.spec == label, "a click there makes him a " .. label .. ": " .. tostring(d.spec))
        for i, r in ipairs(germanSide.war.ROLES) do
            for step = 0, 2 do
                open(r[1], step, step)
                specID, skillDisplay = d.id, 1
                T.move(3 * 60 + 22, 532)
                T.frames(4)
                if i <= 5 or step == 0 then T.shot("next-" .. r[1] .. "-" .. step + 1) end
            end
            open(r[1], 3, 3)
            d.skill1Timer, d.skill2Timer, d.skill3Timer = 0, 0, 0
            specID, abilityDisplay = d.id, 1
            T.frames(4)
            T.shot("skills-" .. r[1])
        end
    end

    -- the co-op lobby with German Side: the side switch on the Classic tile, a German co-op battle
    function STEPS.together()
        local lobby = T.coop.lobby
        T.toLobby()
        T.shot("lobby")
        clickOn("coopSide_german")
        rested()
        check(lobby.side() == "german", "the lobby's switch picks the Germans")
        T.move(640, 690)
        T.shot("lobby-german")
        clickOn("coopTab_classic")
        rested()
        T.shot("coop-modes")
        clickOn("mnb2SubDeploy1")
        rested()
        clickOn("coopRoomStart") -- (the ready room, since co-op 1.13)
        T.untilTrue("the co-op battle", 20, function() return player.gameState == 0 end)
        check(germanSide.active(), "a German co-op battle")
        T.seconds(4)
        T.shot("coop-battle")
        T.toLobby()
        clickOn("coopTab_options")
        rested()
        T.shot("coop-options")
        clickOn("qm_opt_back")
        rested()
        check(menuPage == lobby.getPage(), "Back from the options returns to the lobby")
    end
end
