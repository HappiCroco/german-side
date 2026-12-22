-- =========================================================
-- germanSide: the Beute crate's own picture (owner, 2026-12-22; it was the game's K-ration box, a
-- brown speck on the grass). A little US supply crate with a white star. Small and plain on purpose
-- (owner: "no glow, not needed, no flashy, just literally a crate"; orange straps "way too obvious";
-- 10 and 12 px tried too); the game puts its own sparkle on loot.
-- Preview: lovec tools/beutePreview
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

local WIDTH = 15  -- px in the game (the K-ration box: 7 x 12); drawn 10 wide below, scaled to this
local BIG = 8     -- drawn this much bigger, then halved three times for smooth edges

local function hex(h)
    love.graphics.setColor(tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, 1)
end

-- 10 x 8, its middle at 0, 0
local function draw()
    local lg = love.graphics
    hex("14120c")
    lg.rectangle("fill", -5, -4, 10, 8, 0.5)
    hex("8f7838")
    lg.rectangle("fill", -4.1, -3.1, 8.2, 6.2)
    hex("b89d52")
    lg.rectangle("fill", -4.1, -3.1, 8.2, 1)
    hex("5a4a20")
    lg.rectangle("fill", -4.1, 2.1, 8.2, 1)
    hex("efece0")
    local pts = {}
    for i = 0, 9 do
        local a, r = -math.pi / 2 + i * math.pi / 5, i % 2 == 0 and 2.5 or 1.1
        pts[#pts + 1], pts[#pts + 2] = math.cos(a) * r, 0.2 + math.sin(a) * r
    end
    for _, t in ipairs(love.math.triangulate(pts)) do lg.polygon("fill", t) end
end

local function make()
    local lg = love.graphics
    local size = (WIDTH + 4) * BIG
    lg.push("all")
    lg.reset()
    local canvas = lg.newCanvas(size, size)
    lg.setCanvas(canvas)
    lg.translate(size / 2, size / 2)
    lg.scale(BIG * WIDTH / 10)
    draw()
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("replace", "premultiplied")
    while size > WIDTH + 4 do
        size = size / 2
        canvas:setFilter("linear", "linear")
        local half = lg.newCanvas(size, size)
        lg.setCanvas(half)
        lg.origin()
        lg.draw(canvas, 0, 0, 0, 0.5)
        canvas = half
    end
    lg.pop()
    -- (off a canvas the colours are already multiplied by their alpha: undone, for the game's draw)
    local data = canvas:newImageData()
    data:mapPixel(function(_, _, r, g, b, a)
        if a > 0 then return math.min(1, r / a), math.min(1, g / a), math.min(1, b / a), a end
        return 0, 0, 0, 0
    end)
    return lg.newImage(data)
end

-- the crate's picture, or nil when it can't be drawn (then the K-ration box stays)
function G.beutePicture()
    if not (love.graphics and love.graphics.newCanvas and love.math and love.math.triangulate) then return nil end
    local ok, made = pcall(make)
    if not ok then print("[germanSide] the Beute crate couldn't be drawn: " .. tostring(made)) end
    return ok and made or nil
end

return G
