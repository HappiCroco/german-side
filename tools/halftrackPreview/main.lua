-- Draws your halftrack's upgrades the way the battle does: the game's US halftrack
-- left, our Sd.Kfz. 251 (script_halftrack.lua) right, one row per upgrade.
--   lovec tools/halftrackPreview [out folder] [game source folder]
-- Writes halftrack_compare.png (top-down, front down, like the sprites) into
-- tools/iconPreview/out, where the icon previews are.
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local DEFAULT_SRC = HERE .. "/../../../../../game-versions/current"

local SPRITES = {
    halfTrackBody = "halfTrackBody", halfTrackTurret = "halfTrackTurret", halfTrackGunner = "halfTrackGunner",
    halfTrackSecondTurret1 = "halfTrackSecondTurret", halfTrackSecondTurret2 = "halfTrackSecondTurret2",
    halfTrackSecondTurretGunner = "halfTrackSecondTurretGunner", halfTrackModule1 = "halfTrackModule1",
    halfTrackModule2 = "halfTrackModule2", halfTrackModule3 = "halfTrackModule3",
    sdkfzBody = "sdkfz", sdkfzTurret = "sdkfzTurret", sdkfzGunner = "sdkfzGunner", axis_idle = "axis_idle",
}

-- one row per state the halftrack can be in
local ROWS = {
    { name = "plain", turret = 1 },
    { name = "ambulance", module = 1 },
    { name = "HQ radio", module = 2, turret = 1 },
    { name = "mortar", module = 3 },
    { name = "quad .50", second = 1 },
    { name = "T19", second = 2 },
}

local CELL_W, CELL_H = 200, 360

-- an error prints and quits instead of opening LÖVE's error screen (it would wait forever)
function love.errorhandler(msg)
    print("ERROR: " .. tostring(msg) .. "\n" .. debug.traceback())
end

-- the game's vehicle draw (drawFiles.lua ~878) for one vehicle at (x, y), rotation 0
local function drawVehicle(get, row, x, y, isGameHalftrack, traverse)
    local lg = love.graphics
    local function put(part, foo)
        local p = get(part)
        if not p then return end
        local w, h = p:getDimensions()
        local angle = part == "Body" and 0 or (traverse or 0)
        lg.draw(p, x, y, angle, 1, 1, w / 2, h / 2 - (foo or 0))
    end
    local second = row.second or 0
    put("Body", (isGameHalftrack and second > 0) and 50 or 0)
    if second > 0 then
        put("SecondTurret" .. second)
        put("SecondTurretGunner")
    elseif (row.turret or 0) > 0 then
        put("Turret")
    end
    if (row.module or 0) > 0 then put("Module" .. row.module) end
    if second == 0 and (row.turret or 0) > 0 then put("Gunner") end
end

function love.load(args)
    local out = (args[1] or (HERE .. "/../iconPreview/out")):gsub("[/\\]+$", "")
    local src = (args[2] or DEFAULT_SRC):gsub("[/\\]+$", "")
    os.execute('mkdir "' .. out:gsub("/", "\\") .. '" 2>nul')
    for global, file in pairs(SPRITES) do
        local f = assert(io.open(src .. "/sprites/" .. file .. ".png", "rb"), file)
        _G[global] = love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png")))
        f:close()
    end
    assert(loadfile(BASE .. "script_halftrack.lua"))()
    local made = {}
    for name, maker in pairs(germanSide.MADE_LOOKS) do made[name] = maker() end

    local lg = love.graphics
    local canvas = lg.newCanvas(CELL_W * 2, CELL_H * #ROWS)
    lg.setCanvas(canvas)
    lg.clear(0.55, 0.6, 0.45, 1) -- grass-ish, so the outlines show
    for i, row in ipairs(ROWS) do
        local y = (i - 1) * CELL_H + CELL_H / 2
        -- the game's halftrack
        drawVehicle(function(part) return rawget(_G, "halfTrack" .. part) end, row, CELL_W / 2, y, true)
        -- ours
        local look
        if (row.second or 0) > 0 then look = made.sdkfzMount
        elseif (row.module or 0) > 0 then look = made.sdkfzBed
        else look = { Body = sdkfzBody, Turret = sdkfzTurret, Gunner = sdkfzGunner } end
        drawVehicle(function(part) return look and look[part] end, row, CELL_W * 1.5, y, false)
    end
    lg.setCanvas()
    local data = canvas:newImageData()
    -- Keep the German column together for checking the shading across variants.
    local variants = lg.newCanvas(960, 1120)
    lg.push("all")
    lg.setCanvas(variants)
    lg.scale(2, 2)
    for i = 0, #ROWS - 1 do
        local crop = lg.newQuad(CELL_W + 20, i * CELL_H + 64, 160, 280, canvas:getDimensions())
        lg.draw(canvas, crop, (i % 3) * 160, math.floor(i / 3) * 280)
    end
    lg.pop()
    local sheetFile = assert(io.open(out .. "/halftrack_variants.png", "wb"))
    sheetFile:write(variants:newImageData():encode("png"):getString())
    sheetFile:close()
    local f = assert(io.open(out .. "/halftrack_compare.png", "wb"))
    f:write(data:encode("png"):getString())
    f:close()
    -- the two columns of the mortar and the quad/Drilling rows, 3x, for the details
    for _, r in ipairs({ { 4, "mortar" }, { 5, "drilling" }, { 6, "pak40" } }) do
        local y0 = (r[1] - 1) * CELL_H + 20
        local zoomed = love.image.newImageData(CELL_W * 2 * 3, (CELL_H - 30) * 3)
        zoomed:mapPixel(function(x, y) return data:getPixel(math.floor(x / 3), y0 + math.floor(y / 3)) end)
        local z = assert(io.open(out .. "/halftrack_" .. r[2] .. "_x3.png", "wb"))
        z:write(zoomed:encode("png"):getString())
        z:close()
    end
    -- Check gunner clearance and overhang on a stationary hull at 2x.
    local sheet = lg.newCanvas(1080, 1120)
    lg.push("all")
    lg.setCanvas(sheet)
    lg.clear(0.55, 0.6, 0.45, 1)
    lg.scale(2, 2)
    local function mountPart(part) return made.sdkfzMount[part] end
    for i, arc in ipairs({ math.pi / 2, germanSide.PAK_ARC }) do
        for side = -1, 1 do
            drawVehicle(mountPart, { second = i }, 270 + side * 180, 85 + (i - 1) * 280, false, side * arc)
        end
    end
    lg.pop()
    local preview = assert(io.open(out .. "/halftrack_traverse.png", "wb"))
    preview:write(sheet:newImageData():encode("png"):getString())
    preview:close()
    print("written " .. out .. "/halftrack_compare.png")
    love.event.quit(0)
end
