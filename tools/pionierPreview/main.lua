-- Game 1.0's Pionier, drawn by the game's own code (pionierVisual.lua) next to the plain
-- Wehrmacht soldier he is made from, to look at for German Side:  lovec tools/pionierPreview
-- Boots the unpacked game (<workspace>/game-versions/current, or MNB_VANILLA_DIR) with real drawing
-- (the headless loader of ../../workspace/mnb-tools/tools/vcBot, its stand-ins put back for graphics),
-- then writes out/pionier.png (git-ignored). Reference only: nothing of the game's art is kept.
local HERE = love.filesystem.getSource():gsub("[/\\]+$", "")
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tools/pionierPreview$", ""):gsub("\\", "/")
local VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
local H = assert(loadfile(WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua"), "no headless.lua")()
H.VANILLA, H.MOD = VANILLA, "none"
local real = { graphics = love.graphics, image = love.image, window = love.window }
H.install()
for k, v in pairs(real) do love[k] = v end
love.filesystem.read = function(name) return H.saves[name] end

local function fileData(path)
    local f = io.open(VANILLA .. "/" .. path, "rb")
    if not f then return nil end
    local b = f:read("*a")
    f:close()
    return love.filesystem.newFileData(b, path:match("[^/]+$"))
end
local g = love.graphics
local newImage, newFont, setNewFont, newShader = g.newImage, g.newFont, g.setNewFont, g.newShader
g.newImage = function(p, ...)
    if type(p) ~= "string" then return newImage(p, ...) end
    local d = fileData(p)
    return d and newImage(d, ...) or newImage(love.image.newImageData(4, 4))
end
local imageData = love.image.newImageData
love.image.newImageData = function(p, ...)
    if type(p) == "string" then
        local d = fileData(p)
        return d and imageData(d) or imageData(4, 4)
    end
    return imageData(p, ...)
end
local function fontArgs(p, ...)
    if type(p) == "string" and p:match("%.ttf$") then return fileData(p), ... end
    return p, ...
end
g.newFont = function(...) return newFont(fontArgs(...)) end
g.setNewFont = function(...) return setNewFont(fontArgs(...)) end
g.newShader = function(a, b)
    if type(a) == "string" and a:match("%.glsl$") then local d = fileData(a) a = d and d:getString() or a end
    return newShader(a, b)
end

assert(loadstring(assert(H.readFile(VANILLA .. "/main.lua"), "no main.lua"), "@main.lua"))()
love.load()
local Visual = require("includes/pionierVisual")

-- one man: the plain German, or the Pionier with his kit
local function man(x, y, state, pionier, kit)
    local s = { x = x, y = y, rotation = 0, state = state, onFire = 0, dead = 0, health = 100, pinned = 0,
        tag = "axis", pionier = pionier and 1 or 0, faust = 0, improvedFaust = 0, lootFaust = 0, fliegerfaust = 0,
        toolBox = 0, shovel = 0 }
    for k, v in pairs(kit or {}) do s[k] = v end
    local frame = pionier and Visual.frames[state] or _G["axis_" .. state]
    if not frame then return end
    local w, h = frame:getDimensions()
    g.setColor(0, 0, 0, 0.35)
    g.draw(frame, x + 2, y + 2, 0, 0.5, 0.5, w / 2, h / 2) -- (the game's shadow: the same frame, dark)
    g.setColor(1, 1, 1, 1)
    g.draw(frame, x, y, 0, 0.5, 0.5, w / 2, h / 2)
    if pionier then Visual.drawPack(s, frame, nil) end
end

local font = g.newFont(fileData("fonts/impact.ttf"), 14)
local canvas = g.newCanvas(1200, 520)
g.setCanvas(canvas)
g.clear(0.36, 0.38, 0.27, 1)
local SCALE = 3
local states = { "idle", "aim", "fire", "bazooka1", "fragThrow2", "pinned", "dead" }
local full = { shovel = 1, toolBox = 1, faust = 1 }
g.setFont(font)
for row, kind in ipairs({ "Wehrmacht (the frames he is made from)", "Pionier (game 1.0): shovel, toolbox, Panzerfaust" }) do
    local y0 = 30 + (row - 1) * 240
    g.setColor(1, 1, 1, 1)
    g.print(kind, 20, y0 - 22)
    for i, st in ipairs(states) do
        g.push()
        g.translate(20 + (i - 1) * 165 + 80, y0 + 100)
        g.scale(SCALE, SCALE)
        man(0, 0, st, row == 2, full)
        g.pop()
        g.setColor(1, 1, 1, 0.8)
        g.print(st, 20 + (i - 1) * 165 + 50, y0 + 190)
    end
end
g.setCanvas()
local dir = HERE .. "/out"
os.execute('mkdir "' .. dir:gsub("/", "\\") .. '" 2>nul')
local out = assert(io.open(dir .. "/pionier.png", "wb"))
out:write(canvas:newImageData():encode("png"):getString())
out:close()
io.write("wrote pionier.png\n")
love.event.quit(0)
