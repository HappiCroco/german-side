-- Draws each Classic ribbon twice: the game's picture and name, then the German side's
-- (script_ribbons.lua), scaled up, three to a row.
--   lovec tools/ribbonPreview [out folder] [game source folder]
-- Writes ribbons_compare.png (where: tools/pictures.lua).
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local DEFAULT_SRC = HERE .. "/../../../../../game-versions/current"

function love.errorhandler(msg)
    print("ERROR: " .. tostring(msg) .. "\n" .. debug.traceback())
end

local function image(path)
    local f = assert(io.open(path, "rb"), path)
    local img = love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png")))
    f:close()
    img:setFilter("nearest", "nearest")
    return img
end

-- the game's ribbon names (ribName_<n> = "..." in includes/localisation.lua)
local function gameNames(src)
    local names = {}
    local f = assert(io.open(src .. "/includes/localisation.lua", "rb"))
    for line in f:lines() do
        local n, name = line:match('^ribName_(%d+)%s*=%s*"(.-)"')
        if n then names[tonumber(n)] = name end
    end
    f:close()
    return names
end

function love.load(args)
    local out = (args[1] or dofile(HERE .. "/../pictures.lua")):gsub("[/\\]+$", "")
    local src = (args[2] or DEFAULT_SRC):gsub("[/\\]+$", "")
    os.execute('mkdir "' .. out:gsub("/", "\\") .. '" 2>nul')
    local f = assert(io.open(src .. "/fonts/impact.ttf", "rb"))
    local font = love.graphics.newFont(love.filesystem.newFileData(f:read("*a"), "impact.ttf"), 13)
    f:close()
    side_k98 = image(src .. "/sprites/side_k98.png") -- the game's Kar98k, which ribbon 82 recolours
    germanSide = {}
    love.update = function() end
    assert(loadfile(BASE .. "script_ribbons.lua"))()
    assert(loadfile(BASE .. "script_warRibbons.lua"))()
    local ours = germanSide.ribbonPictures()
    local names = gameNames(src)
    local ids = {}
    for id in pairs(germanSide.RIBBONS) do ids[#ids + 1] = id end
    table.sort(ids)

    local lg = love.graphics
    local Z, COLS = 3, 3
    local CELL_W, CELL_H = 75 * Z * 2 + 40, 28 * Z + 50
    local rows = math.ceil(#ids / COLS)
    local canvas = lg.newCanvas(CELL_W * COLS + 20, CELL_H * rows + 40)
    lg.setCanvas(canvas)
    lg.clear(0.24, 0.24, 0.24, 1)
    lg.setFont(font)
    lg.setColor(1, 1, 1, 1)
    lg.print("left: the game's ribbon   right: the German side's   (* = made-up name; same picture = kept)", 10, 8)
    for i, id in ipairs(ids) do
        local x = 10 + ((i - 1) % COLS) * CELL_W
        local y = 34 + math.floor((i - 1) / COLS) * CELL_H
        -- (the officers' ribbons, 301 and up, are ours alone: the game has none to show)
        local gamePath = src .. "/sprites/rib" .. id .. ".png"
        local game = id < 200 and image(gamePath) or nil
        local mine = ours[id] or game
        mine:setFilter("nearest", "nearest")
        lg.setColor(1, 1, 1, 1)
        if game then lg.draw(game, x, y, 0, Z, Z) else lg.print("(new)", x + 30, y + 30) end
        lg.draw(mine, x + 75 * Z + 12, y, 0, Z, Z)
        lg.setColor(1, 0.9, 0.4, 1)
        lg.print(id .. "  " .. (names[id] or "?"), x, y + 28 * Z + 4)
        lg.setColor(1, 1, 1, 1)
        local r = germanSide.RIBBONS[id]
        lg.print(r.name .. (r.madeUp and "*" or ""), x + 75 * Z + 12, y + 28 * Z + 4)
    end
    lg.setCanvas()
    canvas:newImageData():encode("png", "ribbons_compare.png")
    local saved = love.filesystem.getSaveDirectory() .. "/ribbons_compare.png"
    local r = assert(io.open(saved, "rb")); local data = r:read("*a"); r:close()
    local o = assert(io.open(out .. "/ribbons_compare.png", "wb")); o:write(data); o:close()
    print("wrote " .. out .. "/ribbons_compare.png")
    love.event.quit(0)
end
