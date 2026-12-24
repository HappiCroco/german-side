-- The hover cards of your Germans (script_cards.lua, by GPT; brief: plans/card-brief.md), and the
-- game's pictures to draw them from.   lovec tools/cardPreview
-- Writes into tools/cardPreview/out/ (git-ignored: the game's sprites are in them):
--   units_x4.png  each German unit's front view (its body, <unit>_dead) and top view (idle, aim), 4x
--   faces_x4.png  the card's base (faceBase2) with face sets 1-10, no hair, as the cards will get them
--   cards_x4.png  every look in germanSide.CARDS on four faces, then the two SS cards (script_ssCard.lua);
--                 only if script_cards.lua is there
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local SRC = HERE .. "/../../../../../game-versions/current/sprites/"

local lg = love.graphics

local function exists(path)
    local f = io.open(path, "rb")
    if f then f:close() end
    return f ~= nil
end

local function image(path)
    local f = assert(io.open(path, "rb"), path)
    local img = lg.newImage(love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png")))
    f:close()
    img:setFilter("nearest", "nearest")
    return img
end

local function save(canvas, name)
    local out = HERE .. "/out/" .. name
    local f = assert(io.open(out, "wb"))
    f:write(canvas:newImageData():encode("png"):getString())
    f:close()
    print("written " .. out)
end

-- the units your side buys (script_reinforcements.lua G.GROUPS), and the sprites they wear
local UNITS = {
    { "wehr", "Wehrmacht", "axis" }, { "officer", "Officer", "officer" }, { "volks", "Volkssturm", "volks" },
    { "vg", "Volksgrenadier", "vg" }, { "luft", "Luftwaffe", "luft" }, { "feld", "Feldgendarmerie", "feld" },
    { "jager", "Jager (+ Sarge)", "jager" }, { "fj", "Fallschirmjager", "fj" }, { "brand", "Brandenburger", "frie" },
    { "ss", "SS (done)", "ss" },
}

local W, H = 75, 63 -- the card
local font

local function label(text, x, y)
    lg.setColor(0.92, 0.9, 0.8, 1)
    lg.print(text, font, x, y)
    lg.setColor(1, 1, 1, 1)
end

local function unitSheet()
    local Z, CELL, TOP = 4, 130, 24
    local cw = CELL * Z / 4 * 1.0
    local sheet = lg.newCanvas(#UNITS * (cw + 8) + 8, TOP + 3 * (CELL + 8) + 8)
    lg.setCanvas(sheet)
    lg.clear(0.2, 0.22, 0.18, 1)
    for i, u in ipairs(UNITS) do
        local x = 8 + (i - 1) * (cw + 8)
        label(u[2], x, 4)
        for row, state in ipairs({ "dead", "idle", "aim" }) do
            local path = SRC .. u[3] .. "_" .. state .. ".png"
            if exists(path) then
                local img = image(path)
                local s = math.min(Z, (cw - 4) / img:getWidth(), (CELL - 4) / img:getHeight())
                lg.setColor(0.28, 0.3, 0.25, 1)
                lg.rectangle("fill", x, TOP + (row - 1) * (CELL + 8), cw, CELL)
                lg.setColor(1, 1, 1, 1)
                lg.draw(img, x + (cw - img:getWidth() * s) / 2, TOP + (row - 1) * (CELL + 8) + (CELL - img:getHeight() * s) / 2, 0, s, s)
            end
        end
    end
    lg.setCanvas()
    save(sheet, "units_x4.png")
end

-- faceBase2 with face set n (no hair), the overlay (a 75 x 63 canvas, premultiplied) on top
local base, parts = nil, {}
local function face(n, top, hair)
    local c = lg.newCanvas(W, H)
    lg.push("all")
    lg.setCanvas(c); lg.clear(0, 0, 0, 0); lg.origin(); lg.setColor(1, 1, 1, 1)
    lg.draw(base, 0, 0)
    for _, part in ipairs({ "eyes", "nose", "mouth" }) do lg.draw(parts[part][n], 0, 0) end
    if hair then lg.draw(parts.hair[n], 0, 0) end
    if top then lg.setBlendMode("alpha", "premultiplied"); lg.draw(top, 0, 0) end
    lg.pop()
    c:setFilter("nearest", "nearest")
    return c
end

local function faceSheet()
    local Z = 4
    local sheet = lg.newCanvas(5 * (W * Z + 8) + 8, 2 * (H * Z + 26) + 8)
    lg.setCanvas(sheet)
    lg.clear(0.2, 0.22, 0.18, 1)
    for n = 1, 10 do
        local col, row = (n - 1) % 5, math.floor((n - 1) / 5)
        local x, y = 8 + col * (W * Z + 8), 8 + row * (H * Z + 26)
        label("face set " .. n, x, y)
        local c = face(n)
        lg.setCanvas(sheet)
        lg.draw(c, x, y + 20, 0, Z, Z)
    end
    lg.setCanvas()
    save(sheet, "faces_x4.png")
end

-- the overlay as the game will get it: drawn at 4x, halved twice, a 75 x 63 picture
local function overlay(draw, ...)
    local big, half, small = lg.newCanvas(W * 4, H * 4), lg.newCanvas(W * 2, H * 2), lg.newCanvas(W, H)
    big:setFilter("linear", "linear"); half:setFilter("linear", "linear")
    lg.push("all")
    lg.setCanvas(big); lg.clear(0, 0, 0, 0); lg.origin(); lg.scale(4, 4)
    draw(...)
    lg.origin(); lg.setBlendMode("alpha", "premultiplied"); lg.setColor(1, 1, 1, 1)
    lg.setCanvas(half); lg.clear(0, 0, 0, 0); lg.draw(big, 0, 0, 0, 0.5, 0.5)
    lg.setCanvas(small); lg.clear(0, 0, 0, 0); lg.draw(half, 0, 0, 0, 0.5, 0.5)
    lg.pop()
    return small
end

local function cardSheet()
    germanSide = {}
    assert(loadfile(BASE .. "script_ssCard.lua"))()
    if not exists(BASE .. "script_cards.lua") then
        print("no script_cards.lua yet: cards_x4.png not made")
        return
    end
    assert(loadfile(BASE .. "script_cards.lua"))()
    local cards = assert(germanSide.CARDS, "script_cards.lua must set germanSide.CARDS")
    local FACES = { 1, 4, 7, 10 }
    local Z, LABEL = 4, 150
    local looks = cards.looks
    local sheet = lg.newCanvas(LABEL + #FACES * (W * Z + 8) + 8, (#looks + 1) * (H * Z + 8) + 8)
    lg.setCanvas(sheet)
    lg.clear(0.2, 0.22, 0.18, 1)
    for i, look in ipairs(looks) do
        local y = 8 + (i - 1) * (H * Z + 8)
        lg.setCanvas(sheet)
        label(look, 8, y)
        local top = overlay(cards.draw, look)
        for j, n in ipairs(FACES) do
            local c = face(n, top)
            lg.setCanvas(sheet)
            lg.draw(c, LABEL + (j - 1) * (W * Z + 8), y, 0, Z, Z)
        end
    end
    -- the SS cards, for the same hand: faceless, so no face layers
    local y = 8 + #looks * (H * Z + 8)
    lg.setCanvas(sheet)
    label("ss / ss officer", 8, y)
    for v = 1, 2 do
        local top = overlay(germanSide.SS_CARD.draw, v)
        local c = lg.newCanvas(W, H)
        lg.push("all")
        lg.setCanvas(c); lg.clear(0, 0, 0, 0); lg.origin(); lg.setColor(1, 1, 1, 1)
        lg.draw(base, 0, 0)
        lg.setBlendMode("alpha", "premultiplied"); lg.draw(top, 0, 0)
        lg.pop()
        c:setFilter("nearest", "nearest")
        lg.setCanvas(sheet)
        lg.draw(c, LABEL + (v - 1) * (W * Z + 8), y, 0, Z, Z)
    end
    lg.setCanvas()
    save(sheet, "cards_x4.png")
end

function love.load()
    os.execute('mkdir "' .. (HERE .. "/out"):gsub("/", "\\") .. '" 2>nul')
    lg.setDefaultFilter("nearest", "nearest")
    font = lg.newFont(14)
    base = image(SRC .. "faceBase2.png")
    for _, part in ipairs({ "eyes", "nose", "mouth", "hair" }) do
        parts[part] = {}
        for n = 1, 10 do parts[part][n] = image(SRC .. "face_" .. part .. n .. ".png") end
    end
    unitSheet()
    faceSheet()
    cardSheet()
    love.event.quit(0)
end
