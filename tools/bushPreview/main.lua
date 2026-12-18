-- Draws what a Gebüsch grows (script_build.lua G.BUSHES): each outcome a few times, with the
-- game's bush pictures as the battle draws them (and the circle that hides a man), a German
-- rifleman for scale, and the build button's icon.
--   lovec tools/bushPreview [out folder] [game source folder]
-- Writes bushes.png into tools/iconPreview/out.
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local DEFAULT_SRC = HERE .. "/../../../../vanilla-src"

function love.errorhandler(msg)
    io.write("ERROR " .. tostring(msg) .. "\n" .. debug.traceback("", 2) .. "\n")
    io.flush()
    os.exit(1)
end

local function image(path)
    local f = assert(io.open(path, "rb"), path)
    local img = love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png")))
    f:close()
    return img
end

function love.load(args)
    local out = (args[1] or (HERE .. "/../iconPreview/out")):gsub("[/\\]+$", "")
    local src = (args[2] or DEFAULT_SRC):gsub("[/\\]+$", "")
    os.execute('mkdir "' .. out:gsub("/", "\\") .. '" 2>nul')
    for z = 1, 10 do _G["tree" .. z] = image(src .. "/sprites/altTree" .. z .. ".png") end -- (as the game loads them)
    axis_idle = image(src .. "/sprites/axis_idle.png")
    whiteCircle = image(src .. "/sprites/whiteCircle.png")
    math.randomseed(3)
    function randNbr(n) return math.random(n) end
    germanSide = { active = function() return true end, ownReinforcements = function() return true end }
    player = { gameType = 1, gsSide = "german", deployedTroops = {}, forest = {} }
    love.update = function() end
    love.mousereleased = function() end
    for _, f in ipairs({ "script_icons.lua", "script_build.lua" }) do assert(loadfile(BASE .. f))() end
    local G = germanSide

    local lg = love.graphics
    local canvas = lg.newCanvas(1100, 520)
    lg.setCanvas(canvas)
    lg.clear(0.3, 0.33, 0.24, 1)
    -- each outcome, 3 times, in its own column
    local labels = { "one (the usual)", "a clump of small ones", "one big" }
    for col, o in ipairs(G.BUSHES) do
        for row = 1, 3 do
            player.forest = {}
            local x, y = 130 + (col - 1) * 300, 90 + (row - 1) * 150
            -- force this outcome: its roll
            local roll = 0
            for i = 1, col - 1 do roll = roll + G.BUSHES[i].chance end
            local real = randNbr
            local first = true
            randNbr = function(n) if first and n == 100 then first = false; return roll + 1 end return real(n) end
            G.plantBushes(x, y)
            randNbr = real
            for _, t in ipairs(player.forest) do
                local pic = _G["tree" .. t.type]
                lg.setColor(0, 0, 0, 50 / 255)
                lg.draw(pic, t.x + 15, t.y + 15, t.rotation, t.size / 10, t.size / 10, pic:getWidth() / 2, pic:getHeight() / 2)
                lg.setColor(1, 1, 1, 1)
                lg.draw(pic, t.x, t.y, t.rotation, t.size / 10, t.size / 10, pic:getWidth() / 2, pic:getHeight() / 2)
                lg.setColor(1, 0.85, 0.2, 0.9)
                lg.circle("line", t.x, t.y, t.radius)
            end
            lg.setColor(1, 1, 1, 1)
            lg.draw(axis_idle, x + 110, y, 0, 1, 1, axis_idle:getWidth() / 2, axis_idle:getHeight() / 2)
        end
        lg.setColor(1, 1, 1, 1)
        lg.print(labels[col] .. " (" .. o.chance .. "%)", 70 + (col - 1) * 300, 10)
    end
    local icon = G.pictureIcon("tree6")
    if icon then lg.draw(icon, 1000, 60, 0, 0.9, 0.9, icon:getWidth() / 2, icon:getHeight() / 2) end
    lg.print("button", 980, 95)
    lg.print("yellow ring: where a man is hidden (and blind)", 20, 495)
    lg.setCanvas()
    canvas:newImageData():encode("png", "bushes.png")
    local saved = love.filesystem.getSaveDirectory() .. "/bushes.png"
    local r = assert(io.open(saved, "rb")); local data = r:read("*a"); r:close()
    local o = assert(io.open(out .. "/bushes.png", "wb")); o:write(data); o:close()
    print("wrote " .. out .. "/bushes.png")
    love.event.quit(0)
end
