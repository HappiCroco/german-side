-- The SS card (script_ssCard.lua) on the game's grey-shirt base, next to an ordinary German card,
-- 6x.   lovec tools/ssCardPreview
-- Writes tools/ssCardPreview/out/ss_cards_x6.png: a plain card (faceBase2 + eyes, nose, mouth, hair),
-- then each SS_CARD variant drawn the way the hover card will (overlay at 4x, halved twice).
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local SRC = HERE .. "/../../../../../game-versions/current/sprites/"

function love.errorhandler(msg)
    io.write("ERROR " .. tostring(msg) .. "\n" .. debug.traceback("", 2) .. "\n")
    os.exit(1)
end

local function image(path)
    local f = assert(io.open(path, "rb"), path)
    local img = love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png")))
    f:close()
    return img
end

function love.load()
    os.execute('mkdir "' .. (HERE .. "/out"):gsub("/", "\\") .. '" 2>nul')
    local lg = love.graphics
    local base = image(SRC .. "faceBase2.png")
    local eyes, nose, mouth, hair = image(SRC .. "face_eyes1.png"), image(SRC .. "face_nose1.png"),
        image(SRC .. "face_mouth1.png"), image(SRC .. "face_hair1.png")
    germanSide = {}
    assert(loadfile(BASE .. "script_ssCard.lua"))()
    local card = germanSide.SS_CARD

    -- the overlay as the game will get it: drawn at 4x, halved twice, a 75 x 63 picture
    local function overlay(variant)
        local big, half, small = lg.newCanvas(300, 252), lg.newCanvas(150, 126), lg.newCanvas(75, 63)
        big:setFilter("linear", "linear"); half:setFilter("linear", "linear")
        lg.push("all")
        lg.setCanvas(big); lg.clear(0, 0, 0, 0); lg.origin(); lg.scale(4, 4)
        card.draw(variant)
        lg.origin(); lg.setBlendMode("alpha", "premultiplied"); lg.setColor(1, 1, 1, 1)
        lg.setCanvas(half); lg.clear(0, 0, 0, 0); lg.draw(big, 0, 0, 0, 0.5, 0.5)
        lg.setCanvas(small); lg.clear(0, 0, 0, 0); lg.draw(half, 0, 0, 0, 0.5, 0.5)
        lg.pop()
        return small
    end

    local Z, W, H, GAP = 6, 75, 63, 4
    local n = 1 + card.variants
    local sheet = lg.newCanvas((W + GAP) * n * Z, H * Z)
    lg.setCanvas(sheet)
    lg.clear(0.2, 0.22, 0.18, 1)
    lg.setDefaultFilter("nearest", "nearest")
    for i = 0, n - 1 do
        local top = i > 0 and overlay(i) or nil -- (made before any blend mode below is set)
        local c = lg.newCanvas(W, H)
        lg.push("all")
        lg.setCanvas(c); lg.clear(0, 0, 0, 0); lg.origin(); lg.setColor(1, 1, 1, 1)
        lg.draw(base, 0, 0)
        if i == 0 or i == 3 then -- the plain card; the Wehrmacht officer keeps his face (not his hair)
            lg.draw(eyes, 0, 0); lg.draw(nose, 0, 0); lg.draw(mouth, 0, 0)
            if i == 0 then lg.draw(hair, 0, 0) end
        end
        if top then lg.setBlendMode("alpha", "premultiplied"); lg.draw(top, 0, 0) end
        lg.pop()
        lg.setCanvas(sheet)
        lg.setColor(1, 1, 1, 1)
        c:setFilter("nearest", "nearest")
        lg.draw(c, i * (W + GAP) * Z, 0, 0, Z, Z)
    end
    lg.setCanvas()
    local out = HERE .. "/out/ss_cards_x6.png"
    local f = assert(io.open(out, "wb"))
    f:write(sheet:newImageData():encode("png"):getString())
    f:close()
    print("written " .. out)
    love.event.quit(0)
end
