-- Draws the top of the game's main menu with germanSide's side switch (script_side.lua),
-- once with each side chosen, using the game's title, fonts and tile icons.
--   lovec tools/sidePreview [out folder] [game source folder]
-- Writes side_switch.png (where: tools/pictures.lua).
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local DEFAULT_SRC = HERE .. "/../../../../../game-versions/current"

function love.errorhandler(msg)
    print("ERROR: " .. tostring(msg) .. "\n" .. debug.traceback())
end

local function image(src, rel)
    local f = assert(io.open(src .. "/" .. rel, "rb"), rel)
    local img = love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png")))
    f:close()
    return img
end

local function font(src, size)
    local f = assert(io.open(src .. "/fonts/impact.ttf", "rb"))
    local data = love.filesystem.newFileData(f:read("*a"), "impact.ttf")
    f:close()
    return love.graphics.newFont(data, size)
end

function love.load(args)
    local out = (args[1] or dofile(HERE .. "/../pictures.lua")):gsub("[/\\]+$", "")
    local src = (args[2] or DEFAULT_SRC):gsub("[/\\]+$", "")
    os.execute('mkdir "' .. out:gsub("/", "\\") .. '" 2>nul')
    nonoFont, bigFont = font(src, 15), font(src, 25)
    local title = image(src, "ui/title.png")
    local icons = { image(src, "ui/profileIcon1.png"), image(src, "ui/campaingIcon1.png"), image(src, "ui/classicIcon1.png") }
    assert(loadfile(BASE .. "script_side.lua"))()
    menuPage, uiFade = 1, 255
    local lg = love.graphics
    local H = 330
    local canvas = lg.newCanvas(1280, H * 2)
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 1)
    for row, side in ipairs({ "us", "german" }) do
        lg.push()
        lg.translate(0, (row - 1) * H)
        lg.setScissor(0, (row - 1) * H, 1280, H)
        player = { gameType = 0, gsWantSide = side }
        lg.setColor(1, 1, 1, 1)
        lg.draw(title, 500, 10)
        lg.setColor(love.math.colorFromBytes(101, 24, 24))
        lg.line(25, 160, 1255, 160)
        lg.setColor(1, 1, 1, 1)
        lg.setFont(bigFont)
        lg.print("Normandy, DDAY + 12, on schedule", 30, 130)
        for i, x in ipairs({ 50, 275, 500 }) do
            lg.setColor(1, 1, 1, 1)
            lg.rectangle("fill", x, 185, 200, 220)
            lg.setColor(love.math.colorFromBytes(101, 24, 24))
            lg.draw(icons[i], x + 25, 210)
        end
        germanSide.drawMenu()
        lg.setScissor()
        lg.pop()
    end
    lg.setCanvas()
    canvas:newImageData():encode("png", "side_switch.png")
    local saved = love.filesystem.getSaveDirectory() .. "/side_switch.png"
    local f = assert(io.open(saved, "rb")); local data = f:read("*a"); f:close()
    local o = assert(io.open(out .. "/side_switch.png", "wb")); o:write(data); o:close()
    print("wrote " .. out .. "/side_switch.png")
    love.event.quit(0)
end
