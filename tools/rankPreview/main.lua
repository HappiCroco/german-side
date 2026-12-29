-- Draws germanSide's rank pictures (script_ranks.lua) under the game's US ones they replace,
-- then the officer ladder (the game's germRank1-11), scaled up.
--   lovec tools/rankPreview [out folder] [game source folder]
-- Writes ranks_compare.png (where: tools/pictures.lua).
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

function love.load(args)
    local out = (args[1] or dofile(HERE .. "/../pictures.lua")):gsub("[/\\]+$", "")
    local src = (args[2] or DEFAULT_SRC):gsub("[/\\]+$", "")
    os.execute('mkdir "' .. out:gsub("/", "\\") .. '" 2>nul')
    local us = {}
    for i = 0, 8 do us[i] = image(src .. "/sprites/rank_" .. i .. ".png") end
    for i = 1, 12 do _G["germRank" .. i] = image(src .. "/sprites/germRank" .. i .. ".png") end
    local f = assert(io.open(src .. "/fonts/impact.ttf", "rb"))
    local font = love.graphics.newFont(love.filesystem.newFileData(f:read("*a"), "impact.ttf"), 13)
    f:close()
    germanSide = { active = function() return true end }
    drawState0, soldierRankTell, death = function() end, function() return "" end, function() end
    love.update = function() end
    assert(loadfile(BASE .. "script_ranks.lua"))()
    local ours = germanSide.rankPictures()
    local names = { "Schütze", "Gefreiter", "Unteroffizier", "Feldwebel", "Leutnant", "Oberleutnant", "Hauptmann",
        "Major", "Oberstleutnant" }
    local lg = love.graphics
    local Z, CELL = 3, 120
    local canvas = lg.newCanvas(CELL * 11, 470)
    lg.setCanvas(canvas)
    lg.clear(0.24, 0.24, 0.24, 1)
    lg.setFont(font)
    local function put(img, cx, cy)
        lg.setColor(1, 1, 1, 1)
        lg.draw(img, cx, cy, 0, Z, Z, img:getWidth() / 2, img:getHeight() / 2)
    end
    lg.print("the game (US)", 6, 4)
    lg.print("German side", 6, 140)
    for i = 0, 8 do
        local cx = 70 + i * CELL
        put(us[i], cx, 70)
        put(ours["rank_" .. i], cx, 205)
        lg.setColor(1, 1, 1, 1)
        lg.printf(names[i + 1], cx - CELL / 2, 265, CELL, "center")
    end
    lg.print("your officer, rank 1-11 (the game's own German boards)", 6, 300)
    for r = 1, 11 do
        local cx = 60 + (r - 1) * CELL
        put(_G["germRank" .. r], cx, 360)
        lg.setColor(1, 1, 1, 1)
        lg.printf(germanSide.OWN_OFFICER_RANKS[r], cx - CELL / 2, 420, CELL, "center")
    end
    lg.setCanvas()
    canvas:newImageData():encode("png", "ranks_compare.png")
    local saved = love.filesystem.getSaveDirectory() .. "/ranks_compare.png"
    local r = assert(io.open(saved, "rb")); local data = r:read("*a"); r:close()
    local o = assert(io.open(out .. "/ranks_compare.png", "wb")); o:write(data); o:close()
    print("wrote " .. out .. "/ranks_compare.png")
    love.event.quit(0)
end
