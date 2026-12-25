-- German Side in the real game window: steps for the co-op mod's screen test
-- (../mnb-coop/tests/screentest, its header and build.py say how to run it), with and without co-op.
--   STEPS_FILE=<this file> MODS=german-side QM_DUMP=<build.py's folder> lovec <stage>
return function(T)
    local STEPS, check, rested, clickOn = T.STEPS, T.check, T.rested, T.clickOn
    for _, name in ipairs({ "pick", "classic", "campaign", "battle", "skills", "globals" }) do T.ORDER[#T.ORDER + 1] = name end
    if (os.getenv("STEPS") or ""):find("upgrades") then T.ORDER[#T.ORDER + 1] = "upgrades" end
    if (os.getenv("STEPS") or ""):find("crews") then T.ORDER[#T.ORDER + 1] = "crews" end
    if (os.getenv("STEPS") or ""):find("trees") then T.ORDER[#T.ORDER + 1] = "trees" end
    if (os.getenv("STEPS") or ""):find("priest") then T.ORDER[#T.ORDER + 1] = "priest" end
    if (os.getenv("STEPS") or ""):find("road") then T.ORDER[#T.ORDER + 1] = "road" end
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
        check(menuPage == 1, "back on the main menu")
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
