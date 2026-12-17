-- Renders germanSide's code-drawn icons to PNG, to look at them next to the game's own.
--   lovec tools/iconPreview [out folder] [game source folder]
-- Writes <name>Icon.png (46 px) and <name>Icon_x8.png (8x, nearest) for every icon, plus
-- compare_x6.png: one row per button, the game's US icon left, ours right, in buy-menu
-- order. The game's pictures come from <workspace>/vanilla-src (ui/, sprites/).
-- Default out folder: tools/iconPreview/out (next to this file, so the
-- pictures are always in the same place; the release zip leaves tools/ out).
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local DEFAULT_SRC = HERE .. "/../../../../vanilla-src"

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

function love.load(args)
    local out = (args[1] or (HERE .. "/out")):gsub("[/\\]+$", "")
    local src = (args[2] or DEFAULT_SRC):gsub("[/\\]+$", "")
    os.execute('mkdir "' .. out:gsub("/", "\\") .. '" 2>nul') -- the out folder, if it isn't there yet
    -- the game's round button background, as the game has it
    local wc = readImage(src .. "/sprites/whiteCircle.png")
    if wc then whiteCircle = love.graphics.newImage(wc) end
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
    -- the build bar's icons, after three of the game's own build icons (trench, wood bunker, cam net)
    local builds = germanSide.BUILD_ICON_NAMES or {}
    local gameBuild = { "ui/trench.png", "ui/woodBunker.png", "ui/camNet.png" }
    local row = love.image.newImageData(50 * (#gameBuild + #builds), 46)
    for i, path in ipairs(gameBuild) do
        local theirs = readImage(src .. "/" .. path)
        if theirs then row:paste(theirs, (i - 1) * 50, 0, 0, 0, math.min(theirs:getWidth(), 46), math.min(theirs:getHeight(), 46)) end
    end
    for i, name in ipairs(builds) do
        local icon = germanSide.icon(name):newImageData()
        save(icon, out .. "/" .. name .. "Icon.png")
        row:paste(icon, (#gameBuild + i - 1) * 50, 0, 0, 0, 46, 46)
    end
    save(zoom(row, 6), out .. "/build_icons_x6.png")
    -- the buildings' and ruins' buttons (script_build.lua): the game's own picture on the round
    -- button, in the build row's order after the road and the big trench
    local mainText = readImage and io.open(src .. "/main.lua", "rb")
    local files = {}
    if mainText then
        local text = mainText:read("*a")
        mainText:close()
        for global, path in text:gmatch("([%w_]+)%s*=%s*love%.graphics%.newImage%s*%(%s*\"([^\"]+)\"%s*%)") do
            files[global] = files[global] or path
        end
    end
    local pictures = { "tinyHouse_roof", "bigHouse_roof", "workshop_roof", "mediumGermanBuilding_roof", "cityBlock_roof",
        "manor_roof", "ruins1", "ruins2", "achRuins1", "achRuins2", "bigRuin", "fortRuined", "oldWall" }
    local all = { "road", "bigTrench" }
    for _, p in ipairs(pictures) do all[#all + 1] = p end
    local strip = love.image.newImageData(50 * #all, 46)
    for i, name in ipairs(all) do
        local icon
        if i <= 2 then
            icon = germanSide.icon(name)
        else
            local data = files[name] and readImage(src .. "/" .. files[name])
            if data then _G[name] = love.graphics.newImage(data) end
            icon = germanSide.pictureIcon(name, name == "fortRuined" and 2 or nil) -- (as script_build.lua's iconZoom)
        end
        if icon then strip:paste(icon:newImageData(), (i - 1) * 50, 0, 0, 0, 46, 46) end
    end
    save(zoom(strip, 3), out .. "/build_row_x3.png")
    print("icons written to " .. out)
    love.event.quit(0)
end
