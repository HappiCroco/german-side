-- The Beute crate (script_beute.lua): lovec tools/beutePreview
-- Writes beute.png (where: tools/pictures.lua): the game's K-ration box it replaces and the crate, ten
-- times as big and at game size (the box comes from game-versions/current).
function love.load()
    local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
    assert(loadfile(HERE .. "/../../script_beute.lua"))()
    local lg = love.graphics
    local pictures = { false, (assert(germanSide.beutePicture(), "not drawn")) }
    local f = io.open(HERE .. "/../../../../../game-versions/current/sprites/loot_ration.png", "rb")
    if f then
        pictures[1] = lg.newImage(love.filesystem.newFileData(f:read("*a"), "r.png"))
        f:close()
    end
    local sheet = lg.newCanvas(520, 240)
    lg.setCanvas(sheet)
    lg.clear(0.24, 0.27, 0.19, 1)
    lg.setColor(1, 1, 1, 1)
    for i, p in ipairs(pictures) do
        if p then
            p:setFilter("nearest", "nearest")
            local w, h = p:getDimensions()
            lg.draw(p, i * 200 - 100, 120, 0, 10, 10, w / 2, h / 2)
            lg.draw(p, 440 + i * 25, 120, 0, 1, 1, w / 2, h / 2)
        end
    end
    lg.setCanvas()
    local path = dofile(HERE .. "/../pictures.lua") .. "/beute.png"
    local out = assert(io.open(path, "wb"))
    out:write(sheet:newImageData():encode("png"):getString())
    out:close()
    print("wrote " .. path)
    love.event.quit()
end
