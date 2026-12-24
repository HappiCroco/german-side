-- germanSide planes test (step 11): your P-47 flies as a Stuka, the enemy's Stuka as a
-- P-47, with the game's own pictures (needs <workspace>/game-versions/current/sprites).
--   lovec tests/planes
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local SPRITES = HERE .. "/../../../../../game-versions/current/sprites/"

function love.errorhandler(msg)
    print("ERROR: " .. tostring(msg) .. "\n" .. debug.traceback())
end

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    local function picture(file)
        local f = assert(io.open(SPRITES .. file .. ".png", "rb"), file)
        local img = love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png")))
        f:close()
        return img
    end
    alliedP47Sprite, stukaSprite = picture("alliedP47Sprite"), picture("stukaSprite")
    alliedCargoSprite, junkerSprite = picture("alliedCargo"), picture("ju52")
    local gameP47, gameStuka = alliedP47Sprite, stukaSprite
    player = { gameType = 1, gsSide = "german", planes = {} }
    assert(loadfile(BASE .. "script_planes.lua"))()
    local G = germanSide

    -- one of yours and one of theirs in the air
    local mine = { sprite = "alliedP47Sprite", xoffset = 0, yoffset = 0 }
    local theirs = { sprite = "stukaSprite", xoffset = 0, yoffset = 0 }
    player.planes = { mine, theirs }
    G.dressPlanes()
    check(alliedP47Sprite ~= gameP47 and alliedP47Sprite:typeOf("Canvas"), "your P-47 wears a stand-in")
    check(stukaSprite ~= gameStuka and stukaSprite:typeOf("Canvas"), "the enemy's Stuka too")
    check(mine.xoffset > 0 and mine.xoffset == mine.yoffset, "the draw's origin moves by the stand-in's margin")

    -- (how a turned plane looks is checked by eye: tools/planePreview)
    check(alliedP47Sprite ~= stukaSprite, "each side's stand-in is its own")
    G.undressPlanes()
    check(alliedP47Sprite == gameP47 and stukaSprite == gameStuka, "the game's pictures back after the draw")
    check(mine.xoffset == 0 and theirs.yoffset == 0, "the planes' origins back")

    -- built once: a second draw reuses the stand-in
    G.dressPlanes()
    local first = alliedP47Sprite
    G.undressPlanes()
    G.dressPlanes()
    check(alliedP47Sprite == first, "the stand-in is built once")
    G.undressPlanes()

    -- a C-47 picture is wider than the Ju 52's: its stand-in has room for it
    local canvas, pad = G.turnedPlane(alliedCargoSprite, junkerSprite)
    local jw, jh = junkerSprite:getDimensions()
    check(canvas and canvas:getWidth() == jw + 2 * pad and canvas:getHeight() == jh + 2 * pad,
        "the turned plane's picture has a margin all round")
    -- nothing of the turned C-47 is cut at the picture's edge
    local data = canvas:newImageData()
    local cut = 0
    for y = 0, data:getHeight() - 1 do
        local _, _, _, a1 = data:getPixel(0, y)
        local _, _, _, a2 = data:getPixel(data:getWidth() - 1, y)
        if a1 > 0 or a2 > 0 then cut = cut + 1 end
    end
    check(cut == 0, "the turned C-47 fits its picture (" .. cut .. " edge pixels)")

    -- the enemy's V1 flies as a JB-2 Loon: the same picture size, no margin
    v1 = picture("v1")
    local gameV1 = v1
    local bomb = { sprite = "v1", xoffset = 0, yoffset = 0 }
    player.planes = { bomb }
    G.dressPlanes()
    check(v1 ~= gameV1 and v1:getWidth() == gameV1:getWidth() and v1:getHeight() == gameV1:getHeight(),
        "the V1 is drawn as the JB-2 Loon, on the V1's own frame")
    check(bomb.xoffset == 0 and bomb.yoffset == 0, "it needs no margin")
    local d = v1:newImageData()
    local yellow = 0
    for x = 0, d:getWidth() - 1, 4 do
        for y = 0, d:getHeight() - 1, 4 do
            local r, g, b, a = d:getPixel(x, y)
            if a > 0.9 and r > 0.6 and g > 0.45 and b < 0.35 * r then yellow = yellow + 1 end
        end
    end
    check(yellow > 100, "it is painted yellow (" .. yellow .. " samples)")
    G.undressPlanes()
    check(v1 == gameV1, "the game's V1 back after the draw")

    -- no planes in the air: nothing changes
    player.planes = {}
    G.dressPlanes()
    check(alliedP47Sprite == gameP47, "no planes, no swap")
    print(ok and "planes: all checks pass" or "planes: FAILED")
    love.event.quit(ok and 0 or 1)
end
