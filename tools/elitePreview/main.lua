-- Draws the attackers' elite looks (script_look.lua: Ranger, 29th, Big Red One) and the
-- crowd's commando side by side in a few poses and dead, as the engine draws them, scaled up.
--   lovec tools/elitePreview [out folder]
-- Writes elite_looks.png into tools/iconPreview/out.
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"

function love.errorhandler(msg)
    io.write("ERROR " .. tostring(msg) .. "\n" .. debug.traceback("", 2) .. "\n")
    io.flush()
    os.exit(1)
end

local KITS = {
    { "usRanger", "ss", "Ranger" }, { "us29th", "axis", "29th assault" },
    { "usBigRedOne", "axis", "Big Red One" },
    { "usCommando", "axis", "Commando" },
}
-- pose, scale (the engine's frames are twice the game's size: 1 here is the game x2), cell width
local POSES = { { "idle", 5, 260 }, { "idle", 1.5, 110 }, { "aim", 1.5, 130 }, { "proneAim", 1.2, 190 } }

function love.load(args)
    local out = (args[1] or (HERE .. "/../iconPreview/out")):gsub("[/\\]+$", "")
    os.execute('mkdir "' .. out:gsub("/", "\\") .. '" 2>nul')
    player = { gameType = 1, gsSide = "german", deployedTroops = {} }
    function love.update() end
    function drawState0() end
    package.preload["msEngine/german-side"] = assert(loadfile(BASE .. "qm/msEngine.lua"))
    require("msEngine/german-side")
    for _, file in ipairs({ "script_costume.lua", "script_look.lua" }) do assert(loadfile(BASE .. file))() end
    local ms = modularSoldiers

    local lg = love.graphics
    local LEFT, ROW, TOP, DEAD = 110, 260, 30, 200
    local width = LEFT + DEAD
    for _, p in ipairs(POSES) do width = width + p[3] end
    local canvas = lg.newCanvas(width, TOP + ROW * #KITS + 10)
    lg.setCanvas(canvas)
    lg.clear(0.36, 0.38, 0.3, 1)
    local x = LEFT
    for _, p in ipairs(POSES) do
        lg.setColor(1, 1, 1, 1)
        lg.print(p[1] .. " x" .. p[2] * 2, x + 10, 8)
        x = x + p[3]
    end
    lg.print("dead x1.6", x + 10, 8)
    for row, k in ipairs(KITS) do
        local kit, tag, label = k[1], k[2], k[3]
        local cy = TOP + (row - 1) * ROW + ROW / 2
        lg.setColor(1, 1, 1, 1)
        lg.print(label, 8, cy - 6)
        x = LEFT
        for _, p in ipairs(POSES) do
            local soldier = { tag = tag, faction = "axis", state = p[1], modularVariant = kit, health = 100 }
            local img = ms.frame(soldier)
            if img then
                lg.setColor(1, 1, 1, 1)
                lg.draw(img, x + p[3] / 2, cy, 0, p[2], p[2], img:getWidth() / 2, img:getHeight() / 2)
            end
            x = x + p[3]
        end
        local body = ms.decoFrame({ name = tag .. "_dead", modularVariant = kit })
        if body then
            lg.setColor(1, 1, 1, 1)
            lg.draw(body, x + DEAD / 2, cy, 0, 0.8, 0.8, body:getWidth() / 2, body:getHeight() / 2)
        end
    end
    lg.setCanvas()
    canvas:newImageData():encode("png", "elite_looks.png")
    local saved = love.filesystem.getSaveDirectory() .. "/elite_looks.png"
    local r = assert(io.open(saved, "rb")); local data = r:read("*a"); r:close()
    local o = assert(io.open(out .. "/elite_looks.png", "wb")); o:write(data); o:close()
    print("wrote " .. out .. "/elite_looks.png")
    love.event.quit(0)
end
