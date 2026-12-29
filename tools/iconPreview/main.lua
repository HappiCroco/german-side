-- Renders germanSide's code-drawn icons to PNG, to look at them next to the game's own.
--   lovec tools/iconPreview [out folder] [game source folder]
-- Writes <name>Icon.png (46 px) and <name>Icon_x8.png (8x, nearest) for every icon, plus
-- compare_x6.png: one row per button, the game's US icon left, ours right, in buy-menu
-- order. The game's pictures come from <workspace>/game-versions/current (ui/, sprites/).
-- Default out folder: tools/pictures.lua.
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local DEFAULT_SRC = HERE .. "/../../../../../game-versions/current"

-- the game's icon each of ours replaces on the buy menu (displayMNB2, mnb2.lua ~1463)
local THEIRS = {
    panzer4 = "sprites/officer_skill_3.png", -- the Stuart button
    stug = "ui/m10Icon.png",
    panther = "ui/playerSkillIcon4.png",      -- the Sherman button
    tiger = "ui/churchillIcon.png",
}

local function save(imageData, path)
    local f = assert(io.open(path, "wb"))
    f:write(imageData:encode("png"):getString())
    f:close()
end

local function zoom(src, k)
    local w, h = src:getDimensions()
    local out = love.image.newImageData(w * k, h * k)
    out:mapPixel(function(x, y) return src:getPixel(math.floor(x / k), math.floor(y / k)) end)
    return out
end

local function readImage(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local data = love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png"))
    f:close()
    return data
end

function love.errorhandler(msg) -- (no error screen waiting for Esc)
    print("ERROR: " .. tostring(msg) .. "\n" .. debug.traceback())
    os.exit(1)
end

function love.load(args)
    local out = (args[1] or dofile(HERE .. "/../pictures.lua")):gsub("[/\\]+$", "")
    local src = (args[2] or DEFAULT_SRC):gsub("[/\\]+$", "")
    os.execute('mkdir "' .. out:gsub("/", "\\") .. '" 2>nul') -- the out folder, if it isn't there yet
    -- the game's round button background, as the game has it
    local wc = readImage(src .. "/sprites/whiteCircle.png")
    if wc then whiteCircle = love.graphics.newImage(wc) end
    for z = 1, 10 do -- (the bush's icon is made of the game's)
        local tree = readImage(src .. "/sprites/altTree" .. z .. ".png")
        if tree then _G["tree" .. z] = love.graphics.newImage(tree) end
    end
    assert(loadfile(BASE .. "script_icons.lua"))()
    local names = germanSide.ICON_NAMES
    -- the game's M10 and Sherman icons are 52 px wide (the tank pokes out of the disc), so
    -- its column is 52 wide; ours start at 56
    local W = 52 + 4 + 46
    local both = love.image.newImageData(W, 50 * #names)
    for row, name in ipairs(names) do
        local icon = germanSide.icon(name):newImageData()
        save(icon, out .. "/" .. name .. "Icon.png")
        save(zoom(icon, 8), out .. "/" .. name .. "Icon_x8.png")
        local theirs = readImage(src .. "/" .. THEIRS[name])
        local y = (row - 1) * 50
        if theirs then
            local w, h = theirs:getDimensions()
            print(string.format("%-8s game icon %s is %dx%d", name, THEIRS[name], w, h))
            both:paste(theirs, 0, y, 0, 0, math.min(w, 52), math.min(h, 46))
        end
        both:paste(icon, 56, y, 0, 0, 46, 46)
    end
    save(zoom(both, 6), out .. "/compare_x6.png")
    -- one pair at 10x, to compare line weight and shading pixel by pixel
    local pair = love.image.newImageData(W, 46)
    pair:paste(both, 0, 0, 0, 0, W, 46)
    save(zoom(pair, 10), out .. "/compare_panzer4_x10.png")
    -- The game fills the row from the right. The grid follows the build list.
    assert(loadfile(BASE .. "script_menuIcons.lua"))()
    assert(loadfile(BASE .. "script_build.lua"))()
    local builds, cols = germanSide.BUILD, 5
    local strip = love.image.newImageData(50 * #builds, 46)
    local grid = love.image.newImageData(50 * cols, 50 * math.ceil(#builds / cols))
    for i, b in ipairs(builds) do
        local icon = b.icon and germanSide.icon(b.icon) or b.picture and germanSide.pictureIcon(b.picture, b.iconZoom)
        icon = assert(icon, "Missing build icon: " .. b.id):newImageData()
        strip:paste(icon, (#builds - i) * 50, 0, 0, 0, 46, 46)
        grid:paste(icon, (i - 1) % cols * 50, math.floor((i - 1) / cols) * 50, 0, 0, 46, 46)
    end
    save(zoom(grid, 6), out .. "/build_icons_x6.png")
    save(zoom(strip, 3), out .. "/build_row_x3.png")
    print("icons written to " .. out)
    love.event.quit(0)
end
