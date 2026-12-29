-- Draws the German side's parachutes (script_radio.lua G.faustChute, G.supplyChute) next to the
-- game's own supply parachute, at the size the game draws them (scale 0.5) and their middles
-- zoomed, and the crates on the ground: the game's airdrop crate (cargoCrate) and German supply
-- crate (supplyCrate), which trade places on the German side (script_costume.lua G.CRATE_DRAW_AS).
--   lovec tools/faustChutePreview [out folder] [game source folder]
-- Writes faust_chute.png (where: tools/pictures.lua).
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local DEFAULT_SRC = HERE .. "/../../../../../game-versions/current"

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
    local out = (args[1] or dofile(HERE .. "/../pictures.lua")):gsub("[/\\]+$", "")
    local src = (args[2] or DEFAULT_SRC):gsub("[/\\]+$", "")
    os.execute('mkdir "' .. out:gsub("/", "\\") .. '" 2>nul')
    parachute = image(src .. "/sprites/parachute.png")
    loot_panzerFaust = image(src .. "/sprites/loot_panzerFaust.png")
    supplyCrate = image(src .. "/sprites/lootCrate.png") -- (as the game loads it, main.lua ~704)
    cargoCrate = image(src .. "/sprites/cargoCrate.png")
    germanSide = { active = function() return true end }
    player = { gameType = 1 }
    love.update = function() end
    love.mousereleased = function() end
    assert(loadfile(BASE .. "script_radio.lua"))()
    local faust = assert(germanSide.faustChute(), "no Panzerfaust chute made")
    local supply = assert(germanSide.supplyChute(), "no supply chute made")

    local lg = love.graphics
    local canvas = lg.newCanvas(1240, 560)
    lg.setCanvas(canvas)
    lg.clear(0.36, 0.4, 0.27, 1)
    lg.setColor(1, 1, 1, 1)
    -- row 1: the three chutes at game size (the particle starts at scale 0.5 and shrinks as it falls)
    local chutes = { { parachute, "the game's supply drop" }, { supply, "ours: supply drop" }, { faust, "ours: Panzerfausts" } }
    for i, c in ipairs(chutes) do
        lg.draw(c[1], 20 + (i - 1) * 190, 20, 0, 0.5, 0.5)
        lg.print(c[2], 20 + (i - 1) * 190, 190)
    end
    -- the crates on the ground, at game size and 3x
    local german = assert(rawget(_G, "gsGermanCargoCrate"), "no German airdrop crate made")
    lg.draw(cargoCrate, 600, 60)
    lg.draw(german, 670, 60)
    lg.draw(cargoCrate, 760, 20, 0, 3, 3)
    lg.draw(german, 940, 20, 0, 3, 3)
    lg.print("the airdrop's crate: the game's (US) / ours, the German supply crate at its size", 600, 190)
    -- row 2: the chutes' middles, 3x the game's size (cropped)
    for i, c in ipairs(chutes) do
        local x = 20 + (i - 1) * 310
        lg.setScissor(x, 230, 300, 300)
        lg.draw(c[1], x + 150, 380, 0, 1.5, 1.5, c[1]:getWidth() / 2, c[1]:getHeight() / 2)
        lg.setScissor()
    end
    lg.print("the middles, 3x", 960, 380)
    lg.setCanvas()
    canvas:newImageData():encode("png", "faust_chute.png")
    local saved = love.filesystem.getSaveDirectory() .. "/faust_chute.png"
    local r = assert(io.open(saved, "rb")); local data = r:read("*a"); r:close()
    local o = assert(io.open(out .. "/faust_chute.png", "wb")); o:write(data); o:close()
    print("wrote " .. out .. "/faust_chute.png")
    love.event.quit(0)
end
