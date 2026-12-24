-- germanSide: the four new radio calls in the REAL game, headless (the vcBot's headless game
-- from mnb-tools: no window, no sound, the vanilla Lua from game-versions/current).   lovec tests/radioGame
-- The patched line in soldierAI asks germanSide.radioCall(soldier) once the radio man's roll
-- succeeds (qm.toml; the headless game runs no patches, so the test asks it the same way).
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/radioGame$", "")
local HEADLESS = os.getenv("MNB_HEADLESS") or (WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua")
if not io.open(HEADLESS, "rb") then HEADLESS = HERE .. "/../../../../workspace/mnb-tools/tools/vcBot/headless.lua" end

function love.load()
    local ok = true
    local H = assert(loadfile(HEADLESS), "no headless game at " .. HEADLESS)()
    local print = H.print
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    love.math.setRandomSeed(9)
    math.randomseed(9)
    H.install()
    H.loadGame()
    menu_classicButton()
    mnb2SubDeploy1Button()
    assert(player.gameState == 0 and player.gameType == 1, "Classic did not start")
    player.gsSide = "german"
    germanSide = { active = function() return player.gameType == 1 end,
        spendTP = function(n) player.tp = player.tp - n end } -- (1.0: script_costume.lua's, books the spend too)
    assert(loadfile(BASE .. "script_radio.lua"))()
    local G = germanSide

    for i = #player.deployedTroops, 1, -1 do
        if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end
    end
    local siggy
    for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.dead == 0 then siggy = d break end end
    siggy.x, siggy.y, siggy.targetx, siggy.targety = 400, 360, 400, 360
    local function american(x, y)
        spawnAxisTroops(x, y, "")
        local d = player.deployedTroops[#player.deployedTroops]
        d.targetx, d.targety, d.speed = d.x, d.y, 0
        return d
    end
    local blasts = {}
    local realExplosion = createExplosion
    createExplosion = function(kind, x, y, ...)
        blasts[#blasts + 1] = { kind = kind, x = x, y = y }
        return realExplosion(kind, x, y, ...)
    end
    local function count(kind)
        local n = 0
        for _, b in ipairs(blasts) do if b.kind == kind then n = n + 1 end end
        return n
    end
    local function run(seconds)
        local okR, err = pcall(function() for _ = 1, seconds * 10 do love.update(0.1) end end)
        check(okR, "the battle ran: " .. tostring(err))
    end
    local function call(id, x, y)
        siggy.callID, siggy.callx, siggy.cally = id, x, y
        local mine = G.radioCall(siggy)
        siggy.callID = 0
        return mine
    end

    -- the game's own calls stay the game's
    check(call(3, 1500, 300) == false and call(14, 1500, 300) == false, "artillery and the Stuka are left to the game")

    -- Nebelwerfer salvo
    blasts = {}
    check(call(9, 1500, 300), "WP button: ours")
    run(12)
    local rockets, far = count("rocketExplosion"), 0
    for _, b in ipairs(blasts) do
        if b.kind == "rocketExplosion" and (math.abs(b.x - 1500) > 300 or math.abs(b.y - 300) > 300) then far = far + 1 end
    end
    print(string.format("Nebelwerfer: %d rockets, %d off the spot", rockets, far))
    check(rockets == G.RADIO.salvo and far == 0, "the salvo: 12 rockets over the spot")

    -- Panzerfaust drop
    local loot0 = #player.lootables
    check(call(11), "air superiority button: ours")
    run(9)
    local chutes = 0
    for _, p in ipairs(player.topParticles) do if p.typez == "parachute" and p.faction == "gsFaust" then chutes = chutes + 1 end end
    check(chutes == 2, "two parachutes coming down: " .. chutes)
    run(7)
    local fausts, crates = 0, 0
    for i = loot0 + 1, #player.lootables do
        local l = player.lootables[i]
        if l.name == "loot_panzerFaust" and math.abs(l.x - siggy.x) < 100 then fausts = fausts + 1 end
        if l.name == "cargoCrate" then crates = crates + 1 end
    end
    check(fausts == 2 and crates == 0, "they land as two Panzerfausts by the radio man, no US crate: " .. fausts .. ", " .. crates)

    -- Goliaths: an American at the spot
    local target = american(1100, 380)
    local v0 = #player.deployedVehicles
    blasts = {}
    check(call(2, 1100, 360), "bomb button: ours")
    local gol = {}
    for i = v0 + 1, #player.deployedVehicles do gol[#gol + 1] = player.deployedVehicles[i] end
    check(#gol == 2 and gol[1].tag == "goliath" and gol[1].faction == "allied", "two Goliaths on your side")
    local startX = gol[1] and gol[1].x or 0
    local blown
    local okG, gerr = pcall(function()
        for step = 1, 3600 do -- real frames (1/30 s): turning and driving as in the game
            love.update(1 / 30)
            if count("goliathExplosion") > 0 and not blown then blown = step / 30 end
            if blown and step / 30 > blown + 3 then break end
        end
    end)
    check(okG, "the battle ran with them: " .. tostring(gerr))
    print(string.format("Goliaths: drove from x %d, first blew after %s s; the American: %s hp",
        startX, tostring(blown), tostring(target.health)))
    check(blown ~= nil, "they blew up")
    check(target.health < 50 or target.dead ~= 0, "on the enemy")
    check(siggy.dead == 0, "not on your radio man, 700 px back")

    -- the V-1s: the button waits for a click on the map; the click gives a radio man the call
    -- and takes 6 TP; five V-1s come in round the spot
    siggy.spec, siggy.callID = "comms", 0
    player.tp = 5
    mnb2B17Button()
    check(mousePrompt ~= G.V1_PROMPT and player.tp == 5, "5 TP: no V-1s")
    player.tp = 10
    mnb2B17Button()
    check(mousePrompt == G.V1_PROMPT and player.tp == 10, "6 TP and a radio man: waiting for the click, nothing paid yet")
    mousePromptLock = 0
    selectionX, selectionY = 2000 - player.screenx, 300 - player.screeny
    love.mousereleased(selectionX, selectionY, 1)
    check(mousePrompt == 0 and player.tp == 4 and siggy.callID == 10 and siggy.callx == 2000 and siggy.cally == 300,
        "the click: the radio man calls the spot, 6 TP: " .. tostring(siggy.callID) .. " " .. tostring(siggy.callx))
    blasts = {}
    siggy.callID = 0
    check(call(10, 2000, 300), "the call: ours")
    local own
    local okV, verr = pcall(function()
        for _ = 1, 4000 do -- real frames: the V-1 flies 3250 px/s
            love.update(1 / 30)
            for i = 1, #player.planes do if player.planes[i].gsOwn then own = player.planes[i] end end
            if count("v1Explosion") >= G.RADIO.v1s then break end
        end
    end)
    check(okV, "the battle ran with them: " .. tostring(verr))
    check(own and own.sprite == "gsOwnV1" and gsOwnV1 == v1, "our V-1s keep the V-1 picture")
    local off = 0
    for _, b in ipairs(blasts) do
        if b.kind == "v1Explosion" and (math.abs(b.x - 2000) > 250 or math.abs(b.y - 300) > 250) then off = off + 1 end
    end
    print(string.format("V-1s: %d landed, %d off the spot", count("v1Explosion"), off))
    check(count("v1Explosion") == G.RADIO.v1s and off == 0, "five V-1s land round the spot")

    -- the radio menu's order: the game's own button rebuild, then ours
    mnb2MenuDisplay = 3
    local okB, berr = pcall(function() for _ = 1, 5 do buttonEngine(0.2) end end)
    check(okB, "the game built its buttons: " .. tostring(berr))
    local xOf = {}
    for _, b in ipairs(buttons or {}) do xOf[b.label] = b.X - player.screenx end
    local order = {}
    for _, label in ipairs(G.RADIO_ORDER) do order[#order + 1] = { label, xOf[label] } end
    local rightToLeft = true
    for i = 2, #order do
        if not (order[i][2] and order[i - 1][2] and order[i][2] < order[i - 1][2]) then rightToLeft = false end
    end
    check(rightToLeft, "the radio buttons stand in our order, right to left")
    check(xOf.mnb2SitRep == 1137 and xOf.mnb2B17 == 487 and xOf.mnb2Back == 437,
        "the sitrep at the right end, the V-1 at the left, the back button after it: "
        .. tostring(xOf.mnb2SitRep) .. ", " .. tostring(xOf.mnb2B17) .. ", " .. tostring(xOf.mnb2Back))

    -- each slot's description and click belong to the button now standing there
    local function slotsMatch(menu, order)
        local mouse = love.mouse
        local saved = { getX = mouse.getX, getY = mouse.getY, getPosition = mouse.getPosition }
        local mx, my = 0, 687
        mouse.getX = function() return mx end
        mouse.getY = function() return my end
        mouse.getPosition = function() return mx, my end
        local hoverOk, clickOk, firstBad = true, true, nil
        mnb2MenuDisplay = menu
        for slot, label in ipairs(order) do
            mx = 1160 - (slot - 1) * 50 - 3
            for _ = 1, 2 do buttonEngine(0.2) end
            if mnb2MouseOver ~= label then
                hoverOk = false
                firstBad = firstBad or (label .. " shows " .. tostring(mnb2MouseOver))
            end
            local clicked, savedFns, inMenu = {}, {}, {}
            for _, l in ipairs(order) do
                inMenu[l] = true
                savedFns[l] = rawget(_G, l .. "Button")
                _G[l .. "Button"] = function() clicked[#clicked + 1] = l end
            end
            for _, b in ipairs(buttons or {}) do
                if inMenu[b.label] then b.click(b.label) end
            end
            for _, l in ipairs(order) do _G[l .. "Button"] = savedFns[l] end
            if not (#clicked == 1 and clicked[1] == label) then
                clickOk = false
                firstBad = firstBad or (label .. " clicks " .. table.concat(clicked, ","))
            end
        end
        mouse.getX, mouse.getY, mouse.getPosition = saved.getX, saved.getY, saved.getPosition
        return hoverOk, clickOk, firstBad
    end
    local hoverOk, clickOk, bad = slotsMatch(3, G.RADIO_ORDER)
    check(hoverOk, "radio: each slot describes its own button: " .. tostring(bad))
    check(clickOk, "radio: each slot calls its own button: " .. tostring(bad))

    -- and the vehicle menu's: the ambulance at the right end, the Tiger at the left
    mnb2MenuDisplay = 7
    local okV7, verr7 = pcall(function() for _ = 1, 5 do buttonEngine(0.2) end end)
    check(okV7, "the game built the vehicle buttons: " .. tostring(verr7))
    xOf = {}
    for _, b in ipairs(buttons or {}) do xOf[b.label] = b.X - player.screenx end
    local inOrder = true
    for i = 2, #G.VEHICLE_ORDER do
        local a, b = xOf[G.VEHICLE_ORDER[i - 1]], xOf[G.VEHICLE_ORDER[i]]
        if not (a and b and b < a) then inOrder = false end
    end
    check(inOrder, "the vehicle buttons stand in our order, right to left")
    -- (1.0 has the Priest, our Wespe, as a 15th button: the Tiger is at 437 now, the back button at 387)
    check(xOf.mnb2CallAmbulance == 1137 and xOf.mnb2CallPriest == 537 and xOf.mnb2CallChurchill == 437 and xOf.mnb2Back == 387,
        "the ambulance at the right end, the Tiger at the left, the back button after it: "
        .. tostring(xOf.mnb2CallAmbulance) .. ", " .. tostring(xOf.mnb2CallPriest) .. ", "
        .. tostring(xOf.mnb2CallChurchill) .. ", " .. tostring(xOf.mnb2Back))
    local hoverOk7, clickOk7, bad7 = slotsMatch(7, G.VEHICLE_ORDER)
    check(hoverOk7, "vehicles: each slot describes its own button: " .. tostring(bad7))
    check(clickOk7, "vehicles: each slot calls its own button: " .. tostring(bad7))
    mnb2MenuDisplay = 0

    print(ok and "radioGame: all checks pass" or "radioGame: FAILED")
    love.event.quit(ok and 0 or 1)
end
