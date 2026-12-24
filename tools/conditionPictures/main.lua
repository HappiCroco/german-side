-- A photo made into a battle condition's picture as the game's are: a square, black and white, dark edges.
--   lovec tools/conditionPictures PHOTO ID X Y SIZE     (the square to cut out of the photo)
-- Writes images/cond<ID>.png (152 x 152, twice the game's 76, so it stays sharp when shown larger).
local SIDE = 152

function love.load(args)
    local photo, id = args[1], args[2]
    local x0, y0, size = tonumber(args[3]), tonumber(args[4]), tonumber(args[5])
    local f = assert(io.open(photo, "rb"), photo)
    local src = love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "photo"))
    f:close()
    local out = love.image.newImageData(SIDE, SIDE)
    local grid = 4 -- (samples a pixel each way)
    for y = 0, SIDE - 1 do
        for x = 0, SIDE - 1 do
            local sum = 0
            for i = 0, grid * grid - 1 do
                local sx = x0 + (x + (i % grid + 0.5) / grid) * size / SIDE
                local sy = y0 + (y + (math.floor(i / grid) + 0.5) / grid) * size / SIDE
                local r, g, b = src:getPixel(math.floor(sx), math.floor(sy))
                sum = sum + 0.299 * r + 0.587 * g + 0.114 * b
            end
            local v = sum / (grid * grid)
            v = math.max(0, math.min(1, (v - 0.09) * 1.35)) -- more contrast, as an old print
            local dx, dy = x / (SIDE - 1) - 0.5, y / (SIDE - 1) - 0.5
            v = v * (1 - 0.9 * math.max(0, dx * dx + dy * dy - 0.12))
            out:setPixel(x, y, v, v, v, 1)
        end
    end
    local base = love.filesystem.getSource():gsub("[/\\]+$", "")
    local to = assert(io.open(base .. "/../../images/cond" .. id .. ".png", "wb"))
    to:write(out:encode("png"):getString())
    to:close()
    print("written images/cond" .. id .. ".png")
    love.event.quit()
end
