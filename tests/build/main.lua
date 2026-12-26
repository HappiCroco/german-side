-- germanSide: roads and the big trench to build, Feldgendarmerie waving vehicles in from a road:
--   lovec tests/build
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    local rolls = {}
    function randNbr(n)
        if n == 100 then return table.remove(rolls, 1) or 100 end
        return n
    end
    local said = {}
    function anounceStuff(t) said[#said + 1] = t end
    local noTps = 0
    function noTp() noTps = noTps + 1 end
    Button = { new = function(x, y, w, h, label, status, over, tip) return { x = x, y = y, label = label, tip = tip } end }
    local pioneer = true
    function engineerNearbyBy() return pioneer end
    function mnb2BuildCost(tp) player.tp = player.tp - tp end
    local trenches = {}
    function createSuperTrench2(x) trenches[#trenches + 1] = x end
    function roadClear() end
    function displayMousePromptIcons() end
    function displayMNB2() end
    function inHQ() return false end
    function love.update() return "updated" end
    -- the game's release, cut down: buttons, then an armed prompt, then a move if nothing took the click
    local gameLog = {}
    function love.mousereleased(x, y, button)
        buttoned = 0
        if mousePrompt > 0 and mousePromptLock == 0 then gameLog[#gameLog + 1] = "prompt " .. mousePrompt end
        if buttoned == 0 and mousePromptLock == 0 then gameLog[#gameLog + 1] = "move" end
        mousePromptLock = 0
    end
    local halftracks = 0
    function numberOfHalfTrack() return halftracks end
    function numberOfAmbulance() return 0 end
    local function spawner(tag) return function() table.insert(player.deployedVehicles, { tag = tag, faction = "allied", x = 300, y = 300 }) end end
    spawnJeep, spawnM20, spawnAmbulance, spawnHalfTrack, spawnGreyHound =
        spawner("jeep"), spawner("m20"), spawner("ambulance"), spawner("halfTrack"), spawner("greyHound")
    spawnM10, spawnStuart, spawnSherman, spawnChurchill = spawner("m10"), spawner("stuart"), spawner("sherman"), spawner("churchill")

    player = { gameType = 1, gameState = 0, gsSide = "german", mnb2SubGame = 0, tp = 2, screenx = 100, screeny = 0,
        deployedTroops = {}, deployedVehicles = {}, road = {}, groundType = {}, deco = {}, mnb2Build = 0, mnb2BuildTotal = 0 }
    germanSide = { active = function() return player.gameType == 1 and player.gsSide == "german" end,
        icon = function() return nil end }
    germanSide.ownReinforcements = function() return germanSide.active() and player.mnb2SubGame ~= 7 and player.mnb2SubGame ~= 8 end
    mousePrompt, mousePromptLock, buttoned = 0, 0, 0
    assert(loadfile(BASE .. "script_build.lua"))()
    local G = germanSide

    -- the buttons: on the build bar only
    mnb2MenuDisplay, buttons = 0, {}
    G.buildButtons()
    check(#buttons == 0, "no build buttons with the bar closed")
    mnb2MenuDisplay = 4
    G.buildButtons()
    check(#buttons == #G.BUILD and #G.BUILD == 16 and buttons[1].label == "gsBuild_road" and buttons[2].label == "gsBuild_trench"
        and buttons[3].label == "gsBuild_bush" and buttons[1].y == 610 - 23 and buttons[1].x - buttons[2].x == 46,
        "without modLibrary: road, big trench, bushes, 6 buildings, 7 ruins on modLibrary's own second row (y 610, 46 apart)")
    check(buttons[16].x + 23 - player.screenx > 400, "all 16 fit on the screen")
    check(buttons[1].tip:find("3tp") and buttons[2].tip:find("16tp"), "their prices on the tooltips")
    check(G.BUILD[2].cost == 16 and G.RUINS[#G.RUINS].id == "oldWall" and G.RUINS[#G.RUINS].cost == 14
        and G.RUINS[#G.RUINS].tip:find("14tp"), "the big trench 16 TP, the old wall 14 (good cover over much ground)")
    -- the price, and a house's tools after it: [Ntp] or [Ntp + shovel + toolbox]
    for _, b in ipairs(G.BUILD) do
        local want = b.needs == "tools" and "%[" .. b.cost .. "tp %+ shovel %+ toolbox%]$" or "%[" .. b.cost .. "tp%]$"
        check(b.tip:find(want), b.id .. "'s tooltip ends with its price and needs: " .. b.tip)
    end

    -- arming: not enough TP, then enough
    gsBuild_roadButton()
    check(noTps == 1 and mousePrompt == 0 and mnb2MenuDisplay == 0, "2 TP: not enough for a road")
    player.tp = 20
    gsBuild_roadButton()
    check(mousePrompt == 9101 and mousePromptLock == 1, "20 TP: the road waits for a click")
    mousePromptLock = 0 -- (the game's release that pressed the button ends with this)

    -- the click on the map: the game neither fires a prompt nor moves the men; we build
    selectionX, selectionY = 500, 300
    love.mousereleased(500, 300, 1)
    check(#gameLog == 0, "the game didn't treat it as its own prompt or a move: " .. table.concat(gameLog, ", "))
    check(#player.road == 1 and player.road[1].x == 600 and player.road[1].name == "dirtRoad" and player.road[1].gsBuilt,
        "a dirt road at the clicked x (world: + screenx)")
    check(#player.groundType == 1 and player.groundType[1].length == 720 and player.groundType[1].cover == 0,
        "its ground the height of the field, no cover")
    check(player.tp == 17 and player.mnb2Build == 1 and player.mnb2BuildTotal == 1 and mousePrompt == 0, "3 TP, counted as a build")

    player.road = {} -- (nothing else goes up beside it: checked further down)

    -- a drag doesn't build; no pioneer near: no build
    gsBuild_trenchButton(); mousePromptLock = 0
    selectionX, selectionY = 100, 100
    love.mousereleased(500, 300, 1)
    check(#trenches == 0 and mousePrompt == 9102, "a drag: nothing, still armed")
    pioneer = false
    selectionX, selectionY = 500, 300
    love.mousereleased(500, 300, 1)
    check(#trenches == 0 and player.tp == 17 and mousePrompt == 0 and said[#said]:find("pioneer"),
        "no pioneer near: nothing built, nothing taken")
    pioneer = true
    gsBuild_trenchButton(); mousePromptLock = 0
    love.mousereleased(500, 300, 1)
    check(trenches[1] == 600 and player.tp == 1, "the big trench (the game's createSuperTrench2) for 16 TP")
    -- without our prompt the game's release runs as ever
    gameLog = {}
    love.mousereleased(500, 300, 1)
    check(gameLog[1] == "move", "no prompt of ours: the game's own click")

    -- bushes: a man of yours near the spot (the game's alliedNearby2, as the cam net), 5 TP
    player.forest, player.tp = {}, 20
    local near = 0
    function alliedNearby2() return near end
    gsBuild_bushButton(); mousePromptLock = 0
    selectionX, selectionY = 500, 300
    love.mousereleased(500, 300, 1)
    check(#player.forest == 0 and player.tp == 20 and said[#said]:find("men must be near"), "no man near: no bush, nothing taken")
    near = 1
    gsBuild_bushButton(); mousePromptLock = 0
    love.mousereleased(500, 300, 1)
    local f = player.forest
    check(#f == 3 and player.tp == 15 and f[2].x == 600 and f[2].y == 300 and f[1].y == 250 and f[3].y == 350,
        "a hedge of 3 of the game's bushes, its middle where you clicked, for 5 TP")
    for k = 1, 2 do check(f[k + 1].y - f[k].y < 2 * f[k].radius, "no gap between two of its bushes") end
    local top = G.plantBushes(1000, 0)
    local low = G.plantBushes(1000, 720)
    check(#top == 3 and top[1].y == 20 and #low == 3 and low[3].y == 700, "at the field's edge the whole hedge is still on it")

    -- Feldgendarmerie on a road: each wave one die for all of them, 10% + 5% for every further man, and a second one if it
    -- brings a vehicle. (`rolls` are the dice; other rolls give their top: the last vehicle in the pool, the Flakpanzer, made
    -- through script_vehicles.lua's G.spawnOwnMachine.)
    G.spawnOwnMachine = function(tag)
        table.insert(player.deployedVehicles, { tag = tag, faction = "allied", x = 300, y = 300, driver = 1, gunner = 1, health = 400 })
        return player.deployedVehicles[#player.deployedVehicles]
    end
    local tanks = 0
    for _, v in ipairs(G.FELD_ROAD.vehicles) do
        if v[1] == "spawnM10" or v[1] == "spawnStuart" or v[1] == "spawnSherman" or v[1] == "spawnChurchill" or v.own then
            tanks = tanks + v[2]
        end
    end
    local all = 0
    for _, v in ipairs(G.FELD_ROAD.vehicles) do all = all + v[2] end
    check(tanks / all > 0.25 and tanks / all < 0.4, "a tank about 1 call in 3 (" .. tanks .. " of " .. all .. ")")
    player.road = { { name = "dirtRoad", x = 1000, y = 360 } }
    player.deployedVehicles = {}
    local feld = { faction = "allied", playerControlled = 1, gsGroup = "feld", dead = 0, health = 150, x = 1050, y = 300, id = 7 }
    local feld2 = { faction = "allied", playerControlled = 1, gsGroup = "feld", dead = 0, health = 150, x = 1020, y = 500, id = 8 }
    player.deployedTroops = { feld }
    -- the game's 251 at your line and a gun: no longer in his way
    player.deployedVehicles = { { tag = "halfTrack", faction = "allied", x = 1000, y = 300, driver = 1, gunner = 1, health = 300 },
        { tag = "fifty", faction = "allied", x = 1100, y = 300, driver = 0, gunner = 1, health = 100 } }
    rolls = { 11 }
    check(G.feldRoads() == 0, "a roll of 11: nothing this wave (10%)")
    rolls = { 10 }
    check(G.feldRoads() == 1, "a roll of 10: a vehicle, the 251 and a gun near him or not")
    local veh = player.deployedVehicles[#player.deployedVehicles]
    check(#player.deployedVehicles == 3 and veh.tag == "flakPanzer" and veh.x == 1000 and veh.targetx == 1000
        and (veh.y == -150 or veh.y == 870) and veh.targety >= 200 and veh.operationalTimer == 999 and veh.gsFeldOf,
        "the Flakpanzer driving in along the road onto the field, kept, marked as theirs")
    check(said[#said]:find("Feldgendarmerie"), "announced")
    veh.health = 200
    rolls = { 1 }
    check(G.feldRoads() == 0, "one man, one vehicle: none while it is in the fight")
    veh.x = 9000
    rolls = { 1 }
    check(G.feldRoads() == 0, "however far you drive it")
    player.deployedTroops = { feld, feld2 }
    rolls = { 1, 1 }
    check(G.feldRoads() == 0, "two men: still one")
    veh.health = 0
    rolls = { 16 }
    check(G.feldRoads() == 0, "knocked out: two men, a roll of 16: nothing (15%)")
    rolls = { 15, 1 }
    check(G.feldRoads() == 1, "a roll of 15: another, and no second one, two men may have one")
    for _, v in ipairs(player.deployedVehicles) do v.health = 0 end
    feld.x = 1200
    player.deployedTroops = { feld }
    rolls = { 1 }
    check(G.feldRoads() == 0, "a Feldgendarm off the road: nothing")
    feld.x, feld.pinned = 1000, 1
    rolls = { 1 }
    check(G.feldRoads() == 0, "pinned: nothing")
    feld.pinned = 0
    -- without the Flakpanzer the top of the pool is the Tiger call (your Tiger on this side)
    local own = G.spawnOwnMachine
    G.spawnOwnMachine = nil
    rolls = { 1 }
    check(G.feldRoads() == 1 and player.deployedVehicles[#player.deployedVehicles].tag == "churchill",
        "the Churchill call: your Tiger")
    G.spawnOwnMachine = own
    -- in the open only: not in cover, in a tree or under a cam net
    for _, name in ipairs({ "underCover", "stepInTree", "underCamNet" }) do
        for _, v in ipairs(player.deployedVehicles) do v.health = 0 end
        _G[name] = function() return true end
        rolls = { 1 }
        check(G.feldRoads() == 0, name .. ": nothing")
        _G[name] = nil
    end
    rolls = { 1 }
    check(G.feldRoads() == 1, "in the open again: a vehicle")
    -- nothing built beside a road: ours, then the game's own (its cam net, 42); a road or a mine may
    local tp, planted = 20, #player.forest
    player.tp, player.screenx = tp, 0
    local function clickAt(prompt, x)
        gameLog, mousePrompt, mousePromptLock, selectionX, selectionY = {}, prompt, 0, x, 300
        love.mousereleased(x, 300, 1)
        return gameLog[1]
    end
    clickAt(9103, 1140)
    check(#player.forest == planted and player.tp == tp and said[#said]:find("close to a road"), "a hedge 140 px from the road: refused")
    clickAt(9102, 1200)
    check(#trenches == 1 and player.tp == tp, "the big trench, wide as it is, 200 px from it: refused")
    said[#said + 1] = ""
    check(clickAt(42, 900) == nil and mousePrompt == 0 and said[#said]:find("close to a road"), "the game's cam net 100 px from it: refused, no move")
    check(clickAt(42, 1160) == "prompt 42" and clickAt(39, 1000) == "prompt 39", "160 px from it, and a mine on it: the game's own")
    clickAt(9103, 1160)
    check(#player.forest == planted + 3 and player.tp == tp - 5, "a hedge 160 px from it: planted")
    -- a road laid through trees: they and a hedge's cover end up out of a Feldgendarm's reach
    player.road, player.forest, player.groundType = {}, {}, {}
    function roadClear(road) for _, t in ipairs(player.forest) do if math.abs(t.x - road.x) < 150 then t.x = road.x + 100 end end end
    local tree, far = { x = 3010, y = 100, radius = 80 }, { x = 3400, y = 100, radius = 80 }
    player.forest = { tree, far }
    local hedge = G.plantBushes(2990, 400)
    local bush = hedge[1]
    for k = 1, 3 do hedge[k].cheeseID, player.groundType[k].cheeseID = k, k end -- (this test's dice give every one the same)
    G.buildRoad(3000)
    check(tree.x == 3180 and far.x == 3400 and bush.x == 3100 + bush.radius, "trees out of reach: " .. tree.x .. ", " .. bush.x)
    local zone
    for _, g in ipairs(player.groundType) do if g.cheeseID == bush.cheeseID and g.gsBush then zone = zone or g end end
    check(zone and zone.x == bush.x - bush.radius, "the hedge's cover went with it")
    player.road, player.screenx, trenches = { { name = "dirtRoad", x = 1000, y = 360 } }, 100, {}
    function roadClear() end

    -- the owner's formula: 10%, 5% more for every further man, no cap; half as many vehicles as men, at least one
    check(G.feldChance(0) == 0 and G.feldChance(1) == 10 and G.feldChance(2) == 15 and G.feldChance(5) == 30 and G.feldChance(9) == 50
        and G.feldChance(19) == 100 and G.feldChance(25) == 130, "10% and 5% for every further man")
    check(G.feldMost(1) == 1 and G.feldMost(2) == 1 and G.feldMost(3) == 1 and G.feldMost(4) == 2 and G.feldMost(5) == 2 and G.feldMost(9) == 4,
        "one vehicle for two men, at least one")
    local function onRoad(n)
        player.deployedVehicles, player.deployedTroops = {}, {}
        for i = 1, n do
            player.deployedTroops[i] = { faction = "allied", playerControlled = 1, gsGroup = "feld", dead = 0, health = 150, x = 1000, y = 300, id = 20 + i }
        end
    end
    onRoad(5)
    rolls = { 31, 1 }
    check(G.feldRoads() == 0, "five on the road, a roll of 31: nothing, and no second die")
    rolls = { 30, 31 }
    check(G.feldRoads() == 1, "a roll of 30: one, the second die fails")
    rolls = { 30, 30 }
    check(G.feldRoads() == 1, "the second die too, but five men may have two: one more")
    rolls = { 1, 1 }
    check(G.feldRoads() == 0, "two of theirs alive: none")
    onRoad(5)
    rolls = { 30, 30, 1 }
    check(G.feldRoads() == 2, "both dice: two at once")
    local a, b = player.deployedVehicles[1], player.deployedVehicles[2]
    check(a.y ~= b.y and math.abs(a.targety - b.targety) > 0, "from both ends of the road")
    onRoad(20)
    rolls = { 100, 100, 1 }
    check(G.feldRoads() == 2, "twenty: always, but never more than two a wave")
    -- the chance counts who stands on a road; how many vehicles, all of them
    onRoad(5)
    for i = 2, 5 do player.deployedTroops[i].x = 5000 end
    rolls = { 11 }
    check(G.feldRoads() == 0, "one of five on the road: 10%")
    rolls = { 10, 10 }
    check(G.feldRoads() == 2, "but the five may have two")

    -- the game's buildings: its own builders, run apart from the map, moved to the click
    player.buildings, player.lootables, player.forest, player.placeables = {}, {}, {}, {}
    player.deco, player.groundType, player.deployedTroops, player.road = {}, {}, {}, {}
    local mapTree = { x = 5050, y = 300 } -- near where the game's builder puts its house
    local nearTree = { x = 1510, y = 300 } -- under the spot we click
    player.forest = { mapTree, nearTree }
    function createTinyHouse() -- the game's, cut down: a random spot, a cover zone, props, loot, a tidy-up
        local b = { name = "tinyHouse", x = 5000, y = 300, radius = 150, cheeseID = 77, rotation = math.rad(setBuildingRotation()) }
        table.insert(player.buildings, b)
        table.insert(player.groundType, { name = "wood", x = 4900, y = 220, width = 200, length = 160, cover = 50, cheeseID = 77, radius = 0 })
        table.insert(player.deco, { name = "houseProp1", x = 5020, y = 310 })
        table.insert(player.lootables, { name = "gunCrate", x = 5000, y = 300 })
        for i = #player.forest, 1, -1 do table.remove(player.forest, i) end -- (its houseClear)
    end
    local function man(x, y, gear)
        local d = { faction = "allied", playerControlled = 1, dead = 0, health = 50, x = x, y = y, shovel = 0, toolBox = 0 }
        for k, v in pairs(gear or {}) do d[k] = v end
        table.insert(player.deployedTroops, d)
        return d
    end
    local function armAndClick(label, x, y)
        _G[label .. "Button"](); mousePromptLock = 0
        selectionX, selectionY = x, y
        love.mousereleased(x, y, 1)
    end
    player.tp = 20
    armAndClick("gsBuild_tinyHouse", 1400, 320) -- world 1500, 320
    check(#player.buildings == 0 and said[#said]:find("shovel"), "no builders: nothing, told what it needs")
    local digger = man(1480, 300, { shovel = 1 })
    armAndClick("gsBuild_tinyHouse", 1400, 320)
    check(#player.buildings == 0, "a shovel man alone: nothing")
    local both = man(1520, 300, { shovel = 1, toolBox = 1 })
    digger.shovel = 0
    armAndClick("gsBuild_tinyHouse", 1400, 320)
    check(#player.buildings == 0, "one man with both: still needs a second man")
    digger.shovel = 1
    armAndClick("gsBuild_tinyHouse", 1400, 320)
    local house = player.buildings[1]
    check(#player.buildings == 1 and house.name == "tinyHouse" and house.x == 1500 and house.y == 320 and house.gsBuilt,
        "shovel man + toolbox man: the game's tiny house at the click")
    check(house.rotation == 0, "facing the game's default way (setBuildingRotation 0 while it builds)")
    check(player.groundType[1].x == 1400 and player.groundType[1].y == 240 and player.groundType[1].cheeseID == 77,
        "its cover zone moved with it")
    check(player.deco[1].x == 1520 and #player.lootables == 0, "its props moved, its loot left out")
    check(both.toolBox == 0 and digger.shovel == 1 and both.shovel == 1, "the toolbox used up, the shovels kept")
    check(player.tp == 14, "6 TP")
    check(#player.forest == 1 and player.forest[1] == mapTree, "the tree under it cleared; the map's tidy-up never ran on the map")
    both.toolBox = 1
    armAndClick("gsBuild_tinyHouse", 1450, 330)
    check(#player.buildings == 1 and said[#said]:find("No room"), "not on top of another building")
    -- a ruin needs a pioneer; the Aachen blocks are picked by the game's own first roll
    function createAachenBlock(x, y)
        local dice = randNbr(5)
        if dice == 1 then
            table.insert(player.deco, { name = "achRuins1", x = x, y = y, cheeseID = 88 })
        else
            table.insert(player.deco, { name = "achRuins2", x = x, y = y, cheeseID = 89 })
        end
    end
    pioneer = false
    armAndClick("gsBuild_achRuins1", 2400, 300)
    check(said[#said]:find("pioneer") and player.tp == 14, "a ruin without a pioneer: nothing")
    pioneer = true
    armAndClick("gsBuild_achRuins1", 2400, 300)
    local ruin = player.deco[#player.deco]
    check(ruin.name == "achRuins1" and ruin.x == 2500 and ruin.y == 300 and player.tp == 9, "town ruin 1 for 5 TP")
    -- the Herrenhaus: full height (the click's x only); an HQ; officers two ranks higher inside
    function createManor()
        table.insert(player.buildings, { name = "manor", x = 7000, y = 335, radius = 800, cheeseID = 99 })
        table.insert(player.groundType, { name = "wood", x = 6854, y = 185, width = 277, length = 330, cover = 65, cheeseID = 99, radius = 0 })
        table.insert(player.groundType, { name = "wood", x = 6780, y = 49, width = 440, length = 166, cover = 65, cheeseID = 99, radius = 0 })
        table.insert(player.lootables, { name = "supplyCrate", x = 7100, y = 49 })
    end
    player.tp = 20
    local officer = man(4000, 340, { spec = "officer", germRank = 3, shovel = 1 })
    local helper = man(4020, 360, { toolBox = 1 })
    armAndClick("gsBuild_manor", 3900, 380) -- world 4000; the building's y is its own, not the mouse's
    local manor = player.buildings[#player.buildings]
    check(manor.name == "manor" and manor.x == 4000 and manor.y == 335 and player.tp == 0, "the manor at the click's x, its own height, 20 TP")
    check(player.gsManors and player.gsManors[1] == 99 and #player.lootables == 0, "remembered as yours; its crates left out")
    love.update(0.5)
    check(officer.germRank == 5 and officer.gsManorBonus == 2, "an officer inside: two ranks higher")
    check(inHQ(helper) and not inHQ({ faction = "axis", x = 4000, y = 340 }), "your men inside are in an HQ; the enemy's aren't")
    officer.x = 3000
    love.update(0.5)
    check(officer.germRank == 3 and officer.gsManorBonus == nil, "out of it: his own rank again")
    check(not inHQ(officer), "and no HQ out there")

    -- the US side: no buttons, the game's own release
    player.gsSide, mnb2MenuDisplay, buttons = "us", 4, {}
    G.buildButtons()
    check(#buttons == 0, "US side: no build buttons of ours")

    -- with happiTweaks' modLibrary (classicSpecialists' sandbags etc. share that row): our buttons
    -- join its row and our map clicks take numbers from its allocator
    player.gsSide = "german"
    local added, presets, nextPrompt = {}, {}, 900
    modLibrary = {
        AllocateMousePrompt = function() nextPrompt = nextPrompt + 1; return nextPrompt - 1 end,
        AddClassicButton = function(def) added[#added + 1] = def end,
        DefineVisualPreset = function(id, def) presets[id] = def end,
    }
    nextPrompt = 903 -- (three already taken by another mod)
    assert(loadfile(BASE .. "script_build.lua"))()
    check(#added == 16 and added[1].label == "gsBuild_road" and added[1].menu == 4 and presets[added[1].visual],
        "all registered with modLibrary for the build menu, with a visual")
    check(G.BUILD[1].prompt == 903 and G.BUILD[2].prompt == 904 and G.BUILD_BY_PROMPT[903] == G.BUILD[1],
        "prompt numbers from modLibrary's allocator: " .. G.BUILD[1].prompt)
    mnb2MenuDisplay, buttons = 4, {}
    G.buildButtons()
    check(#buttons == 0 and G.buildUsesLibrary, "and none of our own placed (modLibrary places them)")
    check(added[1].enabled() == true, "shown while the build bar is open on the German side")
    modLibrary = nil

    print(ok and "build: all checks pass" or "build: FAILED")
    love.event.quit(ok and 0 or 1)
end
