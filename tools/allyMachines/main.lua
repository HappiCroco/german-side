-- The vehicles of script_warAllies.lua as the battle draws them (body, then turret, both round their middle), beside the game's Sherman, front to the left as they
-- come at you; the second row with the turret turned.
--   lovec tools/allyMachines [out folder] [game source folder]          writes allied_vehicles.png (where: tools/pictures.lua)
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local lg = love.graphics

function love.errorhandler(msg)
    io.write("ERROR " .. tostring(msg) .. "\n" .. debug.traceback("", 2) .. "\n")
    io.flush()
    os.exit(1)
end

function love.load(args)
    local out = (args[1] or dofile(HERE .. "/../pictures.lua")):gsub("[/\\]+$", "")
    local src = (args[2] or HERE .. "/../../../../../game-versions/current"):gsub("[/\\]+$", "")
    local function sprite(global, file)
        local f = assert(io.open(src .. "/sprites/" .. (file or global) .. ".png", "rb"), file or global)
        _G[global] = lg.newImage(love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png")))
        f:close()
    end
    for _, name in ipairs({ "shermanBody", "shermanTurret", "stuartBody", "stuartTurret", "halfTrackBody", "halfTrackTurret", "halfTrackGunner", "halfTrackSecondTurretGunner" }) do sprite(name) end
    sprite("halfTrackSecondTurret1", "halfTrackSecondTurret")
    sprite("allied_idle")
    player = { gameType = 1, gsSide = "german", deployedTroops = {}, deployedVehicles = {} }
    function love.update() end
    function drawState0() end
    package.preload["msEngine/german-side"] = assert(loadfile(BASE .. "qm/msEngine.lua")) -- (the men who ride: their looks are the soldiers' engine's)
    require("msEngine/german-side")
    for _, file in ipairs({ "script_jobLooks.lua", "script_costume.lua", "script_look.lua", "script_allyLooks.lua", "script_vehicleLooks.lua" }) do assert(loadfile(BASE .. file))() end
    local made = germanSide.MADE_LOOKS
    local function riding(kit, men, tag) -- (through the game's own way: dressed for the draw)
        local v = { tag = tag or "sdkfz", faction = "axis", turret = 1, gsRide = kit, passengers = {} }
        for i = 1, men do v.passengers[i] = 1 end
        player.deployedVehicles = { v }
        germanSide.dressVehicles()
        local look = { Body = _G[v.tag .. "Body"], Turret = _G[v.tag .. "Turret"], Gunner = _G[v.tag .. "Gunner"] }
        germanSide.undressVehicles()
        return look
    end
    local LIST = {
        { "Sherman (the game's)", { Body = shermanBody, Turret = shermanTurret } }, { "Sherman Firefly", made.gsFirefly() },
        { "Stuart", made.gsStuart and made.gsStuart() or { Body = stuartBody, Turret = stuartTurret } },
        { "Half-track, 2nd Armored", riding("usArmored", 4) }, { "Half-track, British", riding("ukTommy", 4) }, { "Half-track, 29th, two are out", riding("gi", 2) }, { "Half-track, empty", riding("gi", 0) },
        { "M16", made.gsM16() }, { "M16, Canadian", riding("caRifle", 0, "flakPanzer") },
    }
    local S, W, H = 2, 330, 330
    local canvas = lg.newCanvas(W * S * 2, H * S * #LIST * 0.62)
    lg.setCanvas(canvas)
    lg.clear(0.36, 0.38, 0.3, 1)
    for i, one in ipairs(LIST) do
        for k = 0, 1 do
            lg.push()
            lg.translate(W * S * (k + 0.5), H * S * 0.62 * (i - 0.5))
            lg.scale(S)
            lg.rotate(math.pi / 2)
            for _, part in ipairs({ "Body", "Turret", "Gunner" }) do
                local p = one[2][part]
                if p then lg.draw(p, 0, 0, part == "Body" and 0 or k * -0.6, 1, 1, p:getWidth() / 2, p:getHeight() / 2) end
            end
            lg.pop()
        end
        lg.print(one[1], 10, H * S * 0.62 * (i - 1) + 8, 0, 1.4)
    end
    lg.setCanvas()
    local f = assert(io.open(out .. "/allied_vehicles.png", "wb"))
    f:write(canvas:newImageData():encode("png"):getString())
    f:close()
    print("written: " .. out .. "/allied_vehicles.png")
    love.event.quit(0)
end
