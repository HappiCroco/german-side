-- Draws each plane swap of script_planes.lua: the game's picture of a plane (left)
-- and what germanSide puts in its place (right), on grass, scaled down.
--   lovec tools/planePreview [out folder] [game source folder]
-- Writes planes_compare.png (where: tools/pictures.lua).
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local DEFAULT_SRC = HERE .. "/../../../../../game-versions/current"

local FILES = {
    alliedPlaneSprite = "alliedPlaneSprite", alliedP47Sprite = "alliedP47Sprite", alliedP38Sprite = "alliedP38Sprite",
    alliedCargoSprite = "alliedCargo", axisPlaneSprite = "axisPlaneSprite", stukaSprite = "stukaSprite",
    me262Sprite = "me262Sprite", junkerSprite = "ju52",
}
local ORDER = { "alliedPlaneSprite", "alliedP47Sprite", "alliedP38Sprite", "alliedCargoSprite",
    "axisPlaneSprite", "stukaSprite", "me262Sprite", "junkerSprite" }

function love.errorhandler(msg)
    print("ERROR: " .. tostring(msg) .. "\n" .. debug.traceback())
end

function love.load(args)
    local out = (args[1] or dofile(HERE .. "/../pictures.lua")):gsub("[/\\]+$", "")
    local src = (args[2] or DEFAULT_SRC):gsub("[/\\]+$", "")
    os.execute('mkdir "' .. out:gsub("/", "\\") .. '" 2>nul')
    for global, file in pairs(FILES) do
        local f = assert(io.open(src .. "/sprites/" .. file .. ".png", "rb"), file)
        _G[global] = love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png")))
        f:close()
    end
    assert(loadfile(BASE .. "script_planes.lua"))()
    local lg = love.graphics
    local S, CELL = 0.4, 340
    local canvas = lg.newCanvas(CELL * 2, CELL * #ORDER)
    lg.setCanvas(canvas)
    lg.clear(0.55, 0.6, 0.45, 1)
    for row, name in ipairs(ORDER) do
        local y = (row - 1) * CELL + 10
        local game = _G[name]
        local ours, pad = germanSide.turnedPlane(_G[germanSide.PLANE_LOOK[name]], game)
        lg.setColor(1, 1, 1, 1)
        lg.draw(game, 10, y, 0, S, S)
        if ours then lg.draw(ours, CELL + 10, y, 0, S, S, pad, pad) end -- drawn like the game: margin as origin
    end
    lg.setCanvas()
    local f = assert(io.open(out .. "/planes_compare.png", "wb"))
    f:write(canvas:newImageData():encode("png"):getString())
    f:close()
    print("written " .. out .. "/planes_compare.png")
    -- the V1 and the JB-2 Loon it becomes (the enemy's), at game size and 3x
    local v = io.open(src .. "/sprites/v1.png", "rb")
    if v then
        local v1 = lg.newImage(love.image.newImageData(love.filesystem.newFileData(v:read("*a"), "x.png")))
        v:close()
        local loon = germanSide.loonPicture(v1)
        local w, h = v1:getDimensions()
        local sheet = lg.newCanvas(w * 4 + 30, h * 4 + 30)
        lg.setCanvas(sheet)
        lg.clear(0.55, 0.6, 0.45, 1)
        lg.setColor(1, 1, 1, 1)
        lg.draw(v1, 10, 10)
        lg.draw(loon, w + 20, 10)
        v1:setFilter("nearest", "nearest")
        loon:setFilter("nearest", "nearest")
        lg.draw(loon, 10, h + 20, 0, 3, 3)
        lg.setCanvas()
        local g = assert(io.open(out .. "/loon_compare.png", "wb"))
        g:write(sheet:newImageData():encode("png"):getString())
        g:close()
        print("written " .. out .. "/loon_compare.png")
    end
    love.event.quit(0)
end
