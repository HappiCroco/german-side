-- germanSide: the buildings and ruins made by the REAL game's builders, headless (the vcBot's
-- headless game from mnb-tools: no window, no sound, the vanilla Lua from game-versions/current).
--   lovec tests/buildGame
-- Starts a Classic battle, builds every building and ruin of script_build.lua at its own spot,
-- checks each landed there with its cover zones, the map's own things untouched, then lets the
-- battle run a while with them on the field.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/buildGame$", "")
local HEADLESS = os.getenv("MNB_HEADLESS") or (WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua")
if not io.open(HEADLESS, "rb") then HEADLESS = HERE .. "/../../../../workspace/mnb-tools/tools/vcBot/headless.lua" end

function love.load()
    local ok = true
    local H = assert(loadfile(HEADLESS), "no headless game at " .. HEADLESS)()
    local print = H.print -- (the headless game silences the global print: the game prints a lot)
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    love.math.setRandomSeed(7)
    math.randomseed(7)
    H.install()
    H.loadGame()
    menu_classicButton()
    mnb2SubDeploy1Button()
    assert(player.gameState == 0 and player.gameType == 1, "Classic did not start")

    germanSide = { active = function() return true end }
    germanSide.ownReinforcements = function() return true end
    assert(loadfile(BASE .. "script_vehicles.lua"))() -- (your German tanks and the Flakpanzer)
    assert(loadfile(BASE .. "script_build.lua"))()
    local G = germanSide

    local before = { buildings = #player.buildings, forest = #player.forest, lootables = #player.lootables,
        troops = #player.deployedTroops, vehicles = #player.deployedVehicles }
    local mapBuildings = {}
    for _, b in ipairs(player.buildings) do mapBuildings[b] = { x = b.x, y = b.y } end
    local x = 1500
    for _, b in ipairs(G.BUILD) do
        if b.kind == "house" or b.kind == "ruin" then
            local y = 360
            local zonesBefore = #player.groundType
            local anchor = G.makeGameBuilding(b, x, y)
            check(anchor ~= nil, b.id .. ": the game's builder made it")
            if anchor then
                check(anchor.x == x and (b.full or anchor.y == y), string.format("%s at %d,%d (got %s,%s)", b.id, x, y,
                    tostring(anchor.x), tostring(anchor.y)))
                local zones = 0
                for i = zonesBefore + 1, #player.groundType do
                    local g = player.groundType[i]
                    if g.cheeseID == anchor.cheeseID then
                        zones = zones + 1
                        local gx = g.radius ~= 0 and g.x or g.x + (g.width or 0) / 2
                        check(math.abs(gx - x) < 450, b.id .. ": its cover zone near it (" .. gx .. ")")
                    end
                end
                check(zones >= 1 or b.id == "achRuins2", b.id .. ": has cover zones (" .. zones .. ")")
                print(string.format("%-22s at x %5d: %d cover zone(s), cheeseID %s", b.id, x, zones, tostring(anchor.cheeseID)))
            end
            x = x + 700
        end
    end
    check(#player.lootables == before.lootables, "no loot came with them")
    check(#player.deployedTroops == before.troops and #player.deployedVehicles == before.vehicles, "no soldiers or vehicles came with them")
    local moved = 0
    for b, at in pairs(mapBuildings) do if b.x ~= at.x or b.y ~= at.y then moved = moved + 1 end end
    check(moved == 0, "the map's own buildings untouched (" .. moved .. " moved)")

    -- the battle goes on with them there: a minute of game updates
    local okRun, err = pcall(function()
        for _ = 1, 600 do love.update(0.1) end
    end)
    check(okRun, "a minute of battle with them: " .. tostring(err))

    -- the Feldgendarmerie: every vehicle it can wave in, the game's own spawns, come off a road
    -- and the battle runs on with them
    local road = { name = "dirtRoad", x = 1500, y = 360 }
    local tags, made = {}, 0
    local okFeld, ferr = pcall(function()
        for _ = 1, 60 do
            local v = G.feldVehicle(road)
            if v then made = made + 1; tags[v.tag] = (tags[v.tag] or 0) + 1 end
        end
        for _ = 1, 300 do love.update(0.1) end
    end)
    local kinds = {}
    for tag, n in pairs(tags) do kinds[#kinds + 1] = tag .. " " .. n end
    table.sort(kinds)
    print("wave-ins: " .. made .. " (" .. table.concat(kinds, ", ") .. ")")
    check(okFeld, "wave-ins and 30 s of battle: " .. tostring(ferr))
    check(made >= 40 and #kinds >= 8, "many kinds came: " .. #kinds)

    -- a Gebüsch: the game's own bush, with the game's own sight rules
    local bx, by = 9000, 200
    -- (the map's own trees, rocks and ruins come by chance, and one in the way would hide a man too:
    -- the row of the scene is the first with nothing of the map's on the sight line)
    local function blockedAt(sx, sy)
        local function near(list, reach)
            for _, f in ipairs(list) do
                if math.sqrt((f.x - sx) ^ 2 + (f.y - sy) ^ 2) < reach(f) then return true end
            end
            return false
        end
        return near(player.forest, function(f) return f.radius + 20 end)
            or near(player.rocks, function(f) return 50 * f.size / 10 + 20 end)
            or near(player.losBlockers, function(f) return f.radius + 20 end)
            or near(player.deployedVehicles, function() return 120 end)
            or insideBunker2(sx, sy) == true or insideBuilding2(sx, sy) > 0
    end
    for y = 200, 650, 30 do
        local free = true
        for sx = bx - 40, bx + 440, 10 do free = free and not blockedAt(sx, y) end
        if free then by = y break end
    end
    local bush = G.plantBush(bx, by, 6, 5)
    print(string.format("bush: type %d, size %d, radius %d", bush.type, bush.size, bush.radius))
    -- (stand-ins for one of your men and an American: a real soldier of each side, moved)
    local yours, theirs
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and not yours then yours = d end
        if d.faction == "axis" and not theirs then theirs = d end
    end
    if not theirs then spawnAxisTroops(bx + 3000, by, ""); theirs = player.deployedTroops[#player.deployedTroops] end
    local function man(faction, x, y)
        return setmetatable({ x = x, y = y }, { __index = faction == "allied" and yours or theirs })
    end
    local hidden, outside, american = man("allied", bx, by), man("allied", bx + 200, by), man("axis", bx + 400, by)
    local seesOutside, seesHidden = los2(american, outside), los2(american, hidden)
    check(seesOutside and not seesHidden, "an American sees your man in the open, not the one in the bush: "
        .. tostring(seesOutside) .. ", " .. tostring(seesHidden))
    check(not los2(hidden, american), "and the man in the bush can't see out either (the game's rule)")
    check(los2(man("axis", bx + 40, by), hidden), "an American who comes within 50 px sees him")

    -- the hedge: a wall to the eye, weak cover, and each bush stands one blast
    table.remove(player.forest) -- (the lone bush above)
    local zones, trees = #player.groundType, #player.forest
    local hedge = G.plantBushes(bx, by)
    by = hedge[2].y -- (moved in from the field's edge)
    local through = 0
    for y = by - 70, by + 70, 5 do
        if los(bx - 100, bx + 100, y, y) then through = through + 1 end
    end
    check(through == 0, "no sight line through the hedge over 140 px (" .. through .. " of 29)")
    check(underCover(man("allied", bx, by)) and #player.groundType == zones + 3, "a man in it is in cover")
    local saves = 0
    for _ = 1, 2000 do
        if savedByCover(man("allied", bx, by), { penetration = 0, spec = "", x = bx + 400, y = by }) then saves = saves + 1 end
    end
    print(string.format("the hedge saves %.0f%% (a gun without penetration)", saves / 20))
    check(saves > 500 and saves < 900, "weak cover")
    destruction(bx, by, 80)
    check(#player.forest == trees + 3 and #player.groundType == zones + 3, "the first blast: all three stand")
    for _ = 1, 4 do destruction(bx, by, 80) end
    check(#player.forest == trees and #player.groundType == zones, "more blasts: gone, and their cover with them ("
        .. #player.forest - trees .. " bushes, " .. #player.groundType - zones .. " zones left)")

    -- what the attackers throw at a man in a bush (the game's own combatDecision), a loaded rocket man
    -- 500 px off, high tension
    local function launches(inTree, target)
        local n = 0
        player.tension = 60
        for _ = 1, 1000 do
            local shooter = setmetatable({ x = bx + 500, y = by, state = "idle", faust = 1, frags = 0, contactFrag = 0, atGrenade = 0,
                blendkorper = 0, smoke = 0, leuchtPistole = 0, molotov = 0, shrek = 0, fliegerfaust = 0, improvedFaust = 0,
                spec = "", tag = "axis", pionier = 0, playerControlled = 0 }, { __index = theirs })
            target.inTree = inTree
            pcall(combatDecision, shooter, target)
            check(target.inTree == inTree, "his bush mark is put back")
            if shooter.state == "bazooka1" then n = n + 1 end
        end
        return n / 10
    end
    local target = setmetatable({ x = bx, y = by, playerControlled = 1, faction = "allied", flagged = 1 }, { __index = yours })
    local open, bushed = launches(0, target), launches(1, target)
    target.playerControlled = 0 -- (not yours: the game's own rule, for comparison)
    local vanilla = launches(1, target)
    print(string.format("Panzerfaust fired per decision: man in the open %.0f%%, in a bush %.0f%% (the game's rule: %.0f%%)", open, bushed, vanilla))
    check(vanilla > 90 and math.abs(open - bushed) < 6 and bushed < 20, "no more rockets at a bush than at a man in the open")

    local okBush, berr = pcall(function()
        for _ = 1, 3 do G.plantBushes(bx + 500, 400) end
        for _ = 1, 300 do love.update(0.1) end
    end)
    check(okBush, "bushes planted and 30 s of battle: " .. tostring(berr))

    print(ok and "buildGame: all checks pass" or "buildGame: FAILED")
    love.event.quit(ok and 0 or 1)
end
