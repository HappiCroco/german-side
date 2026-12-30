-- germanSide: the looks of script_allyLooks.lua, drawn by the soldiers' engine without the game: every man of every army has a picture for every pose and one lying
-- dead, nothing of him is cut off at a picture's edge, and each wears what he should; the half-track with its men.
--   lovec tests/allyLooks
local BASE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", "")) .. "/../../"

function love.errorhandler(msg)
    io.write("ERROR " .. tostring(msg) .. "\n" .. debug.traceback("", 2) .. "\n")
    io.flush()
    os.exit(1)
end

function love.load()
    local passes, fails = 0, 0
    local function check(ok, words)
        if ok then passes = passes + 1 else fails = fails + 1 print("FAIL " .. words) end
        return ok
    end
    player = { gameType = 1, gsSide = "german", deployedTroops = {}, deployedVehicles = {} }
    function love.update() end
    function drawState0() end
    package.preload["msEngine/german-side"] = assert(loadfile(BASE .. "qm/msEngine.lua"))
    require("msEngine/german-side")
    for _, file in ipairs({ "script_jobLooks.lua", "script_costume.lua", "script_look.lua", "script_allyLooks.lua", "script_vehicleLooks.lua" }) do assert(loadfile(BASE .. file))() end
    local G, ms = germanSide, modularSoldiers

    -- the last line of pixels at each side of a picture: something solid there means it goes on outside
    local function cut(picture)
        local w, h = picture:getDimensions()
        local canvas = love.graphics.newCanvas(w, h)
        love.graphics.push("all")
        love.graphics.reset()
        love.graphics.setCanvas(canvas)
        love.graphics.clear(0, 0, 0, 0)
        love.graphics.draw(picture)
        love.graphics.pop()
        local data, n = canvas:newImageData(), 0
        local function solid(x, y) local _, _, _, a = data:getPixel(x, y) if a > 0.6 then n = n + 1 end end
        for x = 0, w - 1 do solid(x, 0) solid(x, h - 1) end
        for y = 0, h - 1 do solid(0, y) solid(w - 1, y) end
        return n
    end
    local function look(L)
        local missing, edges = {}, {}
        for _, state in ipairs(soldierPoses.ORDER) do
            if state ~= "dead" then
                local ok, picture = pcall(ms.frame, { tag = L.tag, faction = "axis", state = state, modularVariant = L.kit, health = 100 })
                if not (ok and picture) then missing[#missing + 1] = state .. (ok and "" or " (" .. tostring(picture) .. ")")
                elseif cut(picture) > 0 then edges[#edges + 1] = state .. " " .. cut(picture) end
            end
        end
        check(soldierKits[L.kit] and #missing == 0, L.name .. ": a picture for every pose; missing: " .. table.concat(missing, ", "))
        check(#edges == 0, L.name .. ": nothing cut off; at the edge: " .. table.concat(edges, ", "))
        local body = ms.decoFrame({ name = L.tag .. "_dead", modularVariant = L.kit })
        check(body and cut(body) == 0, L.name .. " lies dead in his own uniform, whole: " .. tostring(body and cut(body)))
    end
    local all = 0
    for key, L in pairs(G.REGIMENT_LOOKS) do
        look(L)
        if L.officer then look(L.officer) end
        if L.feld then look(L.feld) end
        check(not L.feld or L.ss and soldierKits[L.ss.kit], key .. " has commandos")
        all = all + 1
        check(key == "armored" or L.officer and L.feld, key .. " has an officer and police of its own")
    end
    check(all == 3, all .. " looks")
    -- the older American looks: nothing cut off either
    for _, kit in ipairs({ { "usRanger", "ss" }, { "us29th", "axis" }, { "usBigRedOne", "axis" }, { "usMP", "feld" }, { "usReplacement", "vg" }, { "usScout", "jager" }, { "usAirCorps", "luft" },
        { "usOfficer", "officer" }, { "usIntel", "axis" }, { "usCommando", "axis" } }) do
        local edges = {}
        for _, state in ipairs(soldierPoses.ORDER) do
            local picture = state ~= "dead" and ms.frame({ tag = kit[2], faction = "axis", state = state, modularVariant = kit[1], health = 100 })
            if picture and cut(picture) > 0 then edges[#edges + 1] = state .. " " .. cut(picture) end
        end
        check(#edges == 0, kit[1] .. ": nothing cut off; at the edge: " .. table.concat(edges, ", "))
    end
    -- the pack is another one standing, leaning, on his knees and lying down
    for _, name in ipairs({ "ukTommy", "caRifle" }) do
        local worn = {}
        for _, state in ipairs({ "idle", "aim", "fragThrow1", "fragThrow3", "pinCover", "proneAim" }) do
            for _, part in ipairs(soldierPoses.get(state, name).bodyParts[name]) do if part[1]:find("^pack") then worn[part[1]] = true end end
        end
        local n = 0
        for _ in pairs(worn) do n = n + 1 end
        check(n == 6, name .. ": " .. n .. " views of the pack")
    end
    for _, c in ipairs({ { { tag = "axis", gsRegiment = "british", gsArmy = "british" }, "ukTommy" }, { { tag = "axis", gsRegiment = "gone", gsArmy = "gone" }, nil },
        { { tag = "officer", gsArmy = "canadian" }, "caOfficer" }, { { tag = "feld", gsArmy = "british" }, "ukPolice" }, { { tag = "axis", gsArmy = "british", pionier = 1 }, "ukTommy" },
        { { tag = "ss", gsArmy = "canadian" }, "ukCommando" }, { { tag = "ss", gsArmy = "armored" }, nil }, { { tag = "ss" }, nil },
        { { tag = "officer", gsArmy = "armored" }, nil }, { { tag = "officer" }, nil }, { { tag = "axis" }, nil } }) do
        local before = c[1].tag
        local L = G.regimentLook(c[1])
        check((L and L.kit) == c[2], c[1].tag .. " of " .. tostring(c[1].gsArmy) .. " wears " .. tostring(L and L.kit))
        c[1].faction = "axis"
        player.deployedTroops = { c[1] }
        G.dressAttackers()
        check(not c[2] or c[1].modularVariant == c[2], "and is dressed in it: " .. tostring(c[1].modularVariant))
        check(c[1].tag == before, "still the same man to the game: " .. before .. ", " .. tostring(c[1].tag))
    end

    -- the half-track: a picture for each number of men in it, and what it leaves when it burns
    for _, name in ipairs({ "halfTrackBody", "halfTrackTurret", "halfTrackGunner", "halfTrackSecondTurret1", "halfTrackSecondTurretGunner", "allied_idle", "halfTrack_husk" }) do
        _G[name] = love.graphics.newCanvas(350, 350)
    end
    local seen = {}
    for men = 4, 0, -1 do
        local v = { tag = "sdkfz", faction = "axis", turret = 1, gsRide = "ukTommy", passengers = {} }
        for i = 1, men do v.passengers[i] = 1 end
        player.deployedVehicles = { v }
        G.dressVehicles()
        check(v.tag == "gsvgsRide_ukTommy_" .. men and _G[v.tag .. "Body"] and _G[v.tag .. "Gunner"], men .. " men in it: " .. v.tag)
        seen[tostring(_G[v.tag .. "Body"])] = true
        G.undressVehicles()
        check(v.tag == "sdkfz", "and it is a half-track again")
        check(G.active == nil or not G.active() or G.huskFor(v) == "halfTrack_husk", "its wreck: " .. tostring(G.huskFor(v)))
    end
    local n = 0
    for _ in pairs(seen) do n = n + 1 end
    check(n == 5, n .. " different pictures")
    print(("allyLooks: %d passed, %d failed"):format(passes, fails))
    os.exit(fails == 0 and 0 or 1)
end
