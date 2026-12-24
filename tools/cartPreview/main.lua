-- The Americans' horse cart: the game's cart with its German riders (left) and with the US
-- olive drab riders of script_horseCart.lua (right), 3x.   lovec tools/cartPreview
-- Writes tools/cartPreview/out/horse_cart_x3.png from the game's own sprites (game-versions/current).
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local SRC = HERE .. "/../../../../../game-versions/current"

local function readImage(path)
    local f = assert(io.open(path, "rb"), "no " .. path)
    local data = love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png"))
    f:close()
    return love.graphics.newImage(data)
end

function love.load()
    os.execute('mkdir "' .. (HERE .. "/out"):gsub("/", "\\") .. '" 2>nul')
    horseCartBody = readImage(SRC .. "/sprites/horseCart.png")
    horseCartGunner = readImage(SRC .. "/sprites/horseCartGunner.png")
    local allied = readImage(SRC .. "/sprites/allied_idle.png") -- the game's US rifleman, for the colour
    germanSide = { ENEMY_VEHICLE_LOOK = {} }
    assert(loadfile(BASE .. "script_horseCart.lua"))()
    local G = germanSide
    local us = G.MADE_LOOKS.gsUsHorseCart()
    local w, h = horseCartBody:getDimensions()
    local K = 3
    local canvas = love.graphics.newCanvas((w * 2 + 60 + 90) * K, h * K)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.36, 0.40, 0.27, 1)
    love.graphics.push()
    love.graphics.scale(K, K)
    love.graphics.setColor(1, 1, 1, 1)
    -- the riders drawn over the body at the same middle, as the game draws a vehicle's parts
    local function cart(x, riders)
        love.graphics.draw(horseCartBody, x + w / 2, h / 2, 0, 1, 1, w / 2, h / 2)
        local rw, rh = riders:getDimensions()
        love.graphics.draw(riders, x + w / 2, h / 2, 0, 1, 1, rw / 2, rh / 2)
    end
    cart(0, horseCartGunner)
    cart(w + 30, us.Gunner)
    love.graphics.draw(allied, w * 2 + 75, 40, 0, 1, 1, allied:getWidth() / 2, allied:getHeight() / 2)
    love.graphics.pop()
    love.graphics.setCanvas()
    local data = canvas:newImageData()
    local f = assert(io.open(HERE .. "/out/horse_cart_x3.png", "wb"))
    f:write(data:encode("png"):getString())
    f:close()
    print("written " .. HERE .. "/out/horse_cart_x3.png")
    love.event.quit(0)
end
