-- The weapon swaps (step 12) with the game's own side-view pictures and numbers
-- (weaponCreator, urb_engine.lua ~12876: action, rounds, range, damage). The swap tables
-- are the mod's own (script_weapons.lua), so this shows what the game will do.
--   lovec tools/weaponPreview [out folder] [game source folder]
-- Writes (where: tools/pictures.lua):
--   weapons_compare.png  your side: each US gun (by gun-menu slot) and the German one you get
--   enemy_guns.png       the attackers: each German gun and the US one they get
--   gun_menu.png         the gun menu's buttons, the game's and ours, drawn as the game draws them (x2)
--   scoped_rifles_x6.png the made scoped G43 and G33/40, side and top views, next to the Kar98k's
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local DEFAULT_SRC = HERE .. "/../../../../../game-versions/current"

-- tag -> { name, action, rounds, range, damage }
local GUNS = {
    m1 = { "M1 Garand", "semi", 8, 350, 100 }, k98 = { "Kar98k", "bolt", 5, 500, 100 },
    matchGarand = { "Match Garand", "semi", 8, 375, 100 }, t22 = { "T22 (auto Garand)", "auto", 20, 250, 100 },
    m1941 = { "Johnson M1941", "semi", 10, 400, 100 }, g43 = { "Gewehr 43", "semi", 10, 400, 100 },
    t20 = { "T20", "semi", 20, 400, 100 }, fg42 = { "FG 42", "semi", 20, 500, 90 },
    springfield = { "Springfield", "bolt", 5, 500, 100 }, g98 = { "Gewehr 98", "bolt", 5, 500, 105 },
    ["1917"] = { "M1917 Enfield", "bolt", 6, 500, 105 },
    m1Carbine = { "M1 Carbine", "semi", 15, 300, 60 }, g33 = { "G33/40", "bolt", 5, 400, 75 },
    m2Carbine = { "M2 Carbine", "auto", 15, 250, 65 }, vg15 = { "VG 1-5", "semi", 30, 300, 80 },
    m2CarbineA1 = { "M2A1 Carbine", "auto", 30, 250, 65 }, stg44 = { "StG 44", "auto", 25, 350, 85 },
    sten = { "Sten", "auto", 32, 150, 70 }, mp41 = { "MP 41", "auto", 32, 275, 75 },
    stenMKVI = { "Sten Mk VI (silenced)", "auto", 32, 200, 75 },
    m3 = { "M3 Grease gun", "auto", 30, 200, 75 }, mp40 = { "MP 40", "auto", 32, 250, 75 },
    tommy = { "Thompson", "auto", 20, 250, 110 }, m38 = { "Beretta 38", "auto", 40, 265, 75 },
    bar = { "BAR", "auto", 20, 350, 100 }, mg15 = { "MG 15", "auto", 75, 300, 80 },
    johnson = { "Johnson LMG", "auto", 20, 400, 100 },
    bren = { "Bren", "auto", 30, 400, 90 }, zb26 = { "ZB vz. 26", "auto", 20, 350, 95 },
    m1919 = { "M1919", "auto", 250, 400, 80 }, mg34 = { "MG 34", "auto", 50, 375, 100 },
    vicker = { "Vickers", "auto", 60, 400, 100 }, mg42 = { "MG 42", "auto", 50, 350, 100 },
    scopedGarand = { "Scoped Garand", "semi", 8, 500, 110 }, scopedG43 = { "Scoped G43", "semi", 10, 425, 100 },
    scopedG33 = { "Scoped G33/40 (ours)", "bolt", 5, 600, 120 },
    scopedSpringfield = { "Scoped Springfield", "bolt", 5, 550, 115 }, scopedK98 = { "Scoped Kar98k", "bolt", 5, 500, 120 },
    scopedEnfield = { "Scoped Enfield", "bolt", 10, 600, 120 },
    shotgun = { "Shotgun", "pump", 6, 300, 200 },
    m1CarbinePara = { "M1 Carbine (para)", "semi", 15, 275, 60 },
    boysRifle = { "Boys AT rifle", "bolt", 10, 800, 200 }, pz39 = { "PzB 39", "bolt", 10, 1000, 125 },
    ppsh41 = { "PPSh-41 (captured)", "auto", 65, 150, 50 }, svt40 = { "SVT-40 (captured)", "semi", 10, 350, 105 },
    irstg44 = { "StG 44 Vampir (IR)", "auto", 25, 300, 85 }, mas36 = { "MAS 36 (captured)", "bolt", 5, 300, 95 },
    chauchat = { "Chauchat (captured)", "auto", 19, 300, 100 },
}

-- your side: label, US tag (the German one comes from the mod's OWN_GUNS; none = kept)
local OWN_ROWS = {
    { "Rifle 1 (3tp)", "m1" }, { "Rifle 2 (4tp)", "m1941" }, { "Rifle 3 (5tp)", "t20" },
    { "Long range (2tp)", "springfield" },
    { "Carbine 1 (3tp)", "m1Carbine" }, { "Carbine 2 (4tp)", "m2Carbine" }, { "Carbine 3 (5tp)", "m2CarbineA1" },
    { "SMG 1 (1tp)", "sten" }, { "SMG 2 (3tp)", "m3" }, { "SMG 3 (4tp)", "tommy" },
    { "LMG (3tp)", "bar" },
    { "MG 1 (3tp)", "bren" }, { "MG 2 (5tp)", "m1919" }, { "MG 3 (7tp)", "vicker" },
    { "Sniper 1 (3tp)", "scopedGarand" }, { "Sniper 2 (4tp)", "scopedSpringfield" }, { "Sniper 3 (5tp)", "scopedEnfield" },
    { "Shotgun (2tp)", "shotgun" },
    { "Not in the menu", "matchGarand" }, { "Not in the menu", "t22" }, { "Not in the menu", "1917" },
    { "Not in the menu", "johnson" }, { "Your paras", "m1CarbinePara" }, { "AT rifle", "boysRifle" },
    { "Commando", "stenMKVI" },
}
-- the attackers: German tag (the US one from ENEMY_GUNS)
local ENEMY_ROWS = { "k98", "g43", "fg42", "g98", "g33", "svt40", "vg15", "stg44", "mp40", "ppsh41", "m38", "mp41",
    "zb26", "mg15", "mg34", "mg42", "scopedK98", "scopedG43", "pz39", "irstg44" }
-- the gun menu's buttons, right to left as the game draws them (mnb2.lua ~1400-1446)
local MENU = { "bar", "sten", "m3", "tommy", "m1Carbine", "m2Carbine", "m2CarbineA1", "m1", "m1941", "t20",
    "bren", "m1919", "vicker", "scopedGarand", "scopedSpringfield", "scopedEnfield", "shotgun", "springfield" }

function love.errorhandler(msg)
    print("ERROR: " .. tostring(msg) .. "\n" .. debug.traceback())
end

local function save(data, path)
    local f = assert(io.open(path, "wb"))
    f:write(data:encode("png"):getString())
    f:close()
end

function love.load(args)
    local out = (args[1] or dofile(HERE .. "/../pictures.lua")):gsub("[/\\]+$", "")
    local src = (args[2] or DEFAULT_SRC):gsub("[/\\]+$", "")
    os.execute('mkdir "' .. out:gsub("/", "\\") .. '" 2>nul')
    local lg = love.graphics
    local function file(name)
        local f = io.open(src .. "/sprites/" .. name .. ".png", "rb")
        if not f then return nil end
        local img = lg.newImage(love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png")))
        f:close()
        return img
    end
    -- the mod's own tables and picture code
    assert(loadfile(HERE .. "/../../script_weaponPictures.lua"))()
    assert(loadfile(HERE .. "/../../script_weapons.lua"))()
    local G = germanSide
    -- the game's pictures, as main.lua names them, plus the ones the mod makes
    for _, kind in ipairs({ "side_", "top_" }) do
        for tag in pairs(GUNS) do
            if rawget(_G, kind .. tag) == nil then _G[kind .. tag] = file(kind .. tag) end
        end
    end
    G.makeGunPictures()
    local function picture(tag) return tag and rawget(_G, "side_" .. tag) or nil end

    -- ------------------------------------------------ the two tables
    local ROW_H, LABEL_W, GUN_W, TEXT_W = 80, 150, 200, 330
    local W = LABEL_W + 2 * (GUN_W + TEXT_W)
    local font = lg.newFont(14)
    local function gun(tag, x, y, kept)
        local g = GUNS[tag]
        if not g then
            lg.setColor(0.45, 0.45, 0.45, 1)
            lg.print(kept and "kept as it is" or "", x + 10, y + ROW_H / 2 - 8)
            return
        end
        local p = picture(tag)
        lg.setColor(1, 1, 1, 1)
        if p then
            local w, h = p:getDimensions()
            local s = math.min((GUN_W - 10) / w, (ROW_H - 10) / h)
            lg.draw(p, x + GUN_W / 2, y + ROW_H / 2, 0, s, s, w / 2, h / 2)
        end
        lg.setColor(0.1, 0.1, 0.1, 1)
        lg.print(g[1], x + GUN_W + 6, y + 14)
        lg.setColor(0.3, 0.3, 0.3, 1)
        lg.print(string.format("%s, %d rounds, range %d, damage %d", g[2], g[3], g[4], g[5]), x + GUN_W + 6, y + 36)
    end
    local function sheet(rows, left, right, path)
        local canvas = lg.newCanvas(W, ROW_H * #rows + 30)
        lg.setCanvas(canvas)
        lg.clear(0.93, 0.92, 0.87, 1)
        lg.setFont(font)
        lg.setColor(0.1, 0.1, 0.1, 1)
        lg.print(left, LABEL_W + 10, 6)
        lg.print(right, LABEL_W + GUN_W + TEXT_W + 10, 6)
        for i, row in ipairs(rows) do
            local y = 30 + (i - 1) * ROW_H
            if i % 2 == 0 then
                lg.setColor(0, 0, 0, 0.05)
                lg.rectangle("fill", 0, y, W, ROW_H)
            end
            lg.setColor(0.1, 0.1, 0.1, 1)
            lg.print(row[1], 8, y + ROW_H / 2 - 8)
            gun(row[2], LABEL_W, y)
            gun(row[3], LABEL_W + GUN_W + TEXT_W, y, true)
        end
        lg.setCanvas()
        save(canvas:newImageData(), path)
    end
    local own = {}
    for _, r in ipairs(OWN_ROWS) do own[#own + 1] = { r[1], r[2], G.OWN_GUNS[r[2]] } end
    sheet(own, "US gun (the game)", "German gun (yours now)", out .. "/weapons_compare.png")
    local enemy = {}
    for _, tag in ipairs(ENEMY_ROWS) do enemy[#enemy + 1] = { "Attackers", tag, G.ENEMY_GUNS[tag] } end
    sheet(enemy, "German gun (the game)", "US gun (theirs now)", out .. "/enemy_guns.png")

    -- ------------------------------------------------ the gun menu, as the game draws it
    local circle = file("whiteCircle")
    local SCALE, STEP = 2, 50
    local menuW = (#MENU + 1) * STEP
    local canvas = lg.newCanvas(menuW * SCALE, 2 * 70 * SCALE + 40)
    lg.setCanvas(canvas)
    lg.clear(0.25, 0.27, 0.22, 1)
    lg.setFont(font)
    for row = 1, 2 do
        local y = (row - 1) * (70 * SCALE + 20)
        lg.setColor(1, 1, 1, 1)
        lg.print(row == 1 and "the game's gun menu" or "ours", 6, y + 2)
        for i, us in ipairs(MENU) do
            local x = menuW - i * STEP -- the game's first button is the rightmost
            local p = picture(us)
            if row == 2 then p = G.menuPictureFor(us) or p end
            lg.push()
            lg.translate(0, y + 20)
            lg.scale(SCALE, SCALE)
            lg.setColor(1, 1, 1, 1)
            if circle then lg.draw(circle, x, 35, 0, 0.9, 0.9, circle:getWidth() / 2, circle:getHeight() / 2) end
            if p then lg.draw(p, x, 35, math.rad(45), 0.9, 0.9, 60, 45) end
            lg.pop()
        end
    end
    lg.setCanvas()
    save(canvas:newImageData(), out .. "/gun_menu.png")

    -- ------------------------------------------------ the made rifles up close (6x, nearest)
    local close = { "side_k98", "side_scopedK98", "side_scopedG43", "side_scopedG33",
        "top_k98", "top_scopedK98", "top_scopedG43", "top_scopedG33" }
    local Z = 6
    local zoom = love.image.newImageData(100 * Z * 4, 100 * Z * 2)
    zoom:mapPixel(function() return 0.93, 0.92, 0.87, 1 end)
    for i, name in ipairs(close) do
        local img = rawget(_G, name)
        if img then
            local c = lg.newCanvas(100, 100)
            lg.setCanvas(c)
            lg.clear(0, 0, 0, 0)
            lg.setColor(1, 1, 1, 1)
            lg.draw(img, 0, 0)
            lg.setCanvas()
            local d = c:newImageData()
            local ox, oy = ((i - 1) % 4) * 100 * Z, math.floor((i - 1) / 4) * 100 * Z
            for py = 0, 100 * Z - 1 do for px = 0, 100 * Z - 1 do
                local r, g, b, a = d:getPixel(math.floor(px / Z), math.floor(py / Z))
                if a > 0 then
                    zoom:setPixel(ox + px, oy + py, r * a + 0.93 * (1 - a), g * a + 0.92 * (1 - a), b * a + 0.87 * (1 - a), 1)
                end
            end end
        end
    end
    save(zoom, out .. "/scoped_rifles_x6.png")
    print("written into " .. out)
    love.event.quit(0)
end
