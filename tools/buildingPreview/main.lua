-- Every building (and ruin) the game puts on its maps, roof and floor side by side, its name on
-- the right: for choosing what the player may build (plans/steps.md step 20).
--   lovec tools/buildingPreview [out folder] [game source folder]
-- Writes buildings.png (where: tools/pictures.lua). The pictures come from the game's own
-- sprites (<workspace>/game-versions/current), found through main.lua's newImage lines.
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local DEFAULT_SRC = HERE .. "/../../../../../game-versions/current"

-- name in player.buildings (mapBuild.lua) -> shown name; the pictures are <name>_roof / <name>_floor
local BUILDINGS = {
    { "smallHouse", "Small house" }, { "tinyHouse", "Tiny house" }, { "bigHouse", "Big house" },
    { "farmHouse", "Farmhouse" }, { "barn", "Barn" }, { "workshop", "Workshop" },
    { "germanBuilding", "German building" }, { "mediumGermanBuilding", "Medium German building" },
    { "cityBlock", "City block" }, { "church", "Church" }, { "manor", "Manor" }, { "mausoleum", "Mausoleum" },
    { "boxCar", "Box car (train wagon)" }, { "glider", "Glider" }, { "tent", "Tent" }, { "camNet", "Cam net" },
    { "antena", "Radio antenna" }, { "telephonePost", "Telephone post" },
    { "bunker1", "Wood bunker" }, { "bunker2", "Concrete bunker" }, { "bunker2a", "Sturdy concrete bunker" },
    { "pillBox", "Pillbox" }, { "brestGun", "Brest gun casemate" }, { "brestFort", "Brest fort" },
}
-- ruins and walls: one picture each (deco, no roof)
local RUINS = {
    { "ruins1", "Ruins 1" }, { "ruins2", "Ruins 2" }, { "bigRuin", "Big ruin" }, { "fortRuined", "Ruined fort" },
    { "achRuins1", "Town ruins 1" }, { "achRuins2", "Town ruins 2" }, { "oldWall", "Old wall" },
}

local function readFile(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    return s
end

local function save(imageData, path)
    local f = assert(io.open(path, "wb"))
    f:write(imageData:encode("png"):getString())
    f:close()
end

function love.load(args)
    local out = (args[1] or dofile(HERE .. "/../pictures.lua")):gsub("[/\\]+$", "")
    local src = (args[2] or DEFAULT_SRC):gsub("[/\\]+$", "")
    os.execute('mkdir "' .. out:gsub("/", "\\") .. '" 2>nul')
    local mainText = assert(readFile(src .. "/main.lua"), "no game main.lua in " .. src)
    local files = {}
    for global, path in mainText:gmatch("([%w_]+)%s*=%s*love%.graphics%.newImage%s*%(%s*\"([^\"]+)\"%s*%)") do
        files[global] = files[global] or path
    end
    local cache = {}
    local function picture(global)
        if cache[global] ~= nil then return cache[global] or nil end
        local path = files[global]
        local bytes = path and readFile(src .. "/" .. path)
        cache[global] = bytes and love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(bytes, "x.png"))) or false
        return cache[global] or nil
    end

    local BOX, GAP, TEXT_W, ROW_H = 200, 10, 230, 220
    local CELL_W = BOX * 2 + GAP * 3 + TEXT_W
    local COLS = 3
    local items = {}
    for _, b in ipairs(BUILDINGS) do items[#items + 1] = { id = b[1], label = b[2], roof = b[1] .. "_roof", floor = b[1] .. "_floor" } end
    for _, r in ipairs(RUINS) do items[#items + 1] = { id = r[1], label = r[2], roof = r[1] } end
    local rows = math.ceil(#items / COLS)
    local W, H = CELL_W * COLS, ROW_H * rows + 40
    local canvas = love.graphics.newCanvas(W, H)
    local font = love.graphics.newFont(18)
    local small = love.graphics.newFont(13)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.36, 0.40, 0.27, 1) -- grass-ish, like the field
    love.graphics.setFont(font)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.print("Mud and Blood's buildings: roof (left), floor (right), each fitted to a 200 px box. The field is 720 px high.", 10, 10)
    local function fit(img, x, y)
        local w, h = img:getDimensions()
        local s = math.min(BOX / w, BOX / h, 1)
        love.graphics.setColor(0, 0, 0, 0.18)
        love.graphics.rectangle("fill", x, y, BOX, BOX)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, x + BOX / 2, y + BOX / 2, 0, s, s, w / 2, h / 2)
        return w, h, s
    end
    for i, it in ipairs(items) do
        local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
        local x, y = col * CELL_W + GAP, 40 + row * ROW_H
        local size, scale = "", 1
        local roof, floor = picture(it.roof), it.floor and picture(it.floor)
        if roof then
            local w, h, s = fit(roof, x, y)
            size, scale = w .. " x " .. h .. " px", s
        end
        if floor then
            local w, h, s = fit(floor, x + BOX + GAP, y)
            if size == "" then size, scale = w .. " x " .. h .. " px", s end
        end
        local tx = x + BOX * 2 + GAP * 2
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.setFont(font)
        love.graphics.printf(it.label, tx, y + 10, TEXT_W)
        love.graphics.setFont(small)
        love.graphics.setColor(0.9, 0.9, 0.8, 1)
        love.graphics.printf(it.id .. (it.floor and "" or " (ruin, one picture)") .. "\n" .. size
            .. (scale < 1 and string.format("\nshown at %d%%", math.floor(scale * 100 + 0.5)) or "")
            .. ((roof or floor) and "" or "\n(no picture found)"), tx, y + 60, TEXT_W)
    end
    love.graphics.setCanvas()
    save(canvas:newImageData(), out .. "/buildings.png")
    print(#items .. " buildings written to " .. out .. "/buildings.png")
    love.event.quit(0)
end
