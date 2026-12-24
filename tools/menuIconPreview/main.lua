-- The vehicle menu and the radio menu, button by button: the game's icon above, ours below
-- (script_icons.lua; blank where we have none), 3x.   lovec tools/menuIconPreview
-- Writes tools/menuIconPreview/out/menu_icons_x3.png from the game's own pictures (game-versions/current).
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local SRC = HERE .. "/../../../../../game-versions/current"

local function readImage(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local data = love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png"))
    f:close()
    return love.graphics.newImage(data)
end

-- in menu order (mnb2.lua ~1345 and ~1463): the game's picture file, our icon's name
local MENUS = {
    { title = "vehicles", buttons = {
        { "sprites/commando_skill_3.png", "kubel" }, { "ui/playerSkillIcon17.png", "pak38" },
        { "sprites/officer_skill_3.png", "panzer4" }, { "ui/playerSkillIcon6.png", "puma" },
        { "ui/playerSkillIcon4.png", "panther" }, { "ui/fifty.png", "zb60" }, { "ui/boforIcon.png", "flak38" },
        { "ui/ambulance.png", "opel" }, { "ui/m10Icon.png", "stug" }, { "ui/halfTrackIcon.png", "sdkfz251" },
        { "ui/mattressIcon.png", "nebelwerfer" }, { "ui/howitzerIcon.png", "leFH18" },
        { "ui/churchillIcon.png", "tiger" }, { "ui/m20Icon.png", "sdkfz222" } } },
    { title = "radio", buttons = {
        { "ui/playerSkillIcon8.png", "storch" }, { "ui/playerSkillIcon14.png", "smoke" },
        { "ui/playerSkillIcon18.png", "airburst" }, { "ui/playerSkillIcon5.png", "mortar" },
        { "ui/playerSkillIcon9.png", "precision" }, { "ui/playerSkillIcon15.png", "nebelSalvo" },
        { "ui/playerSkillIcon3.png", "v1" }, { "sprites/comms_skill_1.png", "fw190" },
        { "sprites/comms_skill_2.png", "goliath" }, { "sprites/comms_skill_3.png", "leFHStrike" },
        { "ui/airSuperiority.png", "faustDrop" }, { "ui/sitRepIcon.png", "lagebericht" },
        { "ui/playerSkillIcon23.png", "me262" }, { "ui/groundAttack.png", "stuka" } } },
    -- the command menu's Ranger training, Sturmausbildung here (script_vehicles.lua MATCH_PICTURES)
    { title = "command", buttons = { { "ui/rangerTraining.png", "jaeger" }, { "ui/playerSkillIcon2.png", "eisernesKreuz" } } },
    -- the vehicle menu's second row: your Flakpanzer (script_flakPanzer.lua), by the game's sprite
    { title = "second row", buttons = { { "sprites/flakPanzerBody.png", "flakPanzer" } } },
    -- the reinforcement bar's Sarge button: your Feldwebel (script_reinforcements.lua)
    { title = "feldwebel", buttons = { { "ui/sargeIcon.png", "feldwebel" } } },
}

function love.load()
    os.execute('mkdir "' .. (HERE .. "/out"):gsub("/", "\\") .. '" 2>nul')
    whiteCircle = readImage(SRC .. "/sprites/whiteCircle.png")
    sitRepIcon = readImage(SRC .. "/ui/sitRepIcon.png") -- the Lagebericht icon is the game's, recoloured
    k98 = readImage(SRC .. "/sprites/k98.png") -- the Sturmausbildung's rifle (the game loads it by path)
    germanSide = {}
    assert(loadfile(BASE .. "script_icons.lua"))()
    assert(loadfile(BASE .. "script_menuIcons.lua"))()
    -- both menus in our order (script_radio.lua): the rows below show each slot's new button.
    -- The game fills its menus from the right, so in the game these rows run right to left.
    germanSide.MENU_ICONS = {}
    assert(loadfile(BASE .. "script_radio.lua"))()
    for i, menu in ipairs({ 7, 3 }) do
        local slots = germanSide.MENU_ORDERS[menu].slots
        for slot, b in ipairs(MENUS[i].buttons) do
            b[2] = germanSide.MENU_ICONS[menu][slots[slot]] or b[2]
        end
    end
    local G = germanSide
    local K, CELL, GAP = 3, 46, 6
    local cols = 14
    local W = (cols * (CELL + GAP)) * K
    local H = (#MENUS * 2 * (CELL + GAP) + #MENUS * 12) * K
    local canvas = love.graphics.newCanvas(W, H)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0.2, 0.22, 0.18, 1)
    love.graphics.push()
    love.graphics.scale(K, K)
    local y = 4
    for _, menu in ipairs(MENUS) do
        for i, b in ipairs(menu.buttons) do
            local x = (i - 1) * (CELL + GAP) + 2
            local game = readImage(SRC .. "/" .. b[1])
            love.graphics.setColor(1, 1, 1, 1)
            if game then
                local w, h = game:getDimensions()
                love.graphics.draw(game, x + CELL / 2, y + CELL / 2, 0, 0.9 * 46 / math.max(w, h) / 0.9, nil, w / 2, h / 2)
            end
            local ours = G.icon and G.icon(b[2])
            if ours then love.graphics.draw(ours, x, y + CELL + GAP) end
        end
        y = y + 2 * (CELL + GAP) + 12
    end
    love.graphics.pop()
    love.graphics.setCanvas()
    local out = HERE .. "/out/menu_icons_x3.png"
    local f = assert(io.open(out, "wb"))
    f:write(canvas:newImageData():encode("png"):getString())
    f:close()
    print("written " .. out)
    -- ours alone, 6x, 7 a row: for a close look
    local Z, per = 6, 7
    local names = {}
    for _, menu in ipairs(MENUS) do for _, b in ipairs(menu.buttons) do names[#names + 1] = b[2] end end
    local rows = math.ceil(#names / per)
    local close = love.graphics.newCanvas(per * CELL * Z, rows * CELL * Z)
    love.graphics.setCanvas(close)
    love.graphics.clear(0.2, 0.22, 0.18, 1)
    love.graphics.setColor(1, 1, 1, 1)
    for i, name in ipairs(names) do
        local icon = G.icon(name)
        if icon then
            icon:setFilter("linear", "linear")
            love.graphics.draw(icon, ((i - 1) % per) * CELL * Z, math.floor((i - 1) / per) * CELL * Z, 0, Z, Z)
        end
    end
    love.graphics.setCanvas()
    local out2 = HERE .. "/out/our_icons_x6.png"
    f = assert(io.open(out2, "wb"))
    f:write(close:newImageData():encode("png"):getString())
    f:close()
    print("written " .. out2)
    love.event.quit(0)
end
