-- Draws germanSide's reinforcement bar (script_reinforcements.lua) with the game's icons and
-- soldier pictures: the group bar, then the job bar of each group, on a battlefield-green strip.
--   lovec tools/reinfPreview [out folder] [game source folder]
-- Writes reinf_bar.png into tools/iconPreview/out.
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local DEFAULT_SRC = HERE .. "/../../../../vanilla-src"

function love.errorhandler(msg)
    print("ERROR: " .. tostring(msg) .. "\n" .. debug.traceback())
    os.exit(1) -- (no error screen waiting for Esc)
end

local function image(path)
    local f = assert(io.open(path, "rb"), path)
    local img = love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png")))
    f:close()
    return img
end

function love.load(args)
    local out = (args[1] or (HERE .. "/../iconPreview/out")):gsub("[/\\]+$", "")
    local src = (args[2] or DEFAULT_SRC):gsub("[/\\]+$", "")
    os.execute('mkdir "' .. out:gsub("/", "\\") .. '" 2>nul')
    for _, n in ipairs({ "spec_rifle", "spec_medic", "spec_engy", "spec_comms", "spec_AT", "spec_gunner", "spec_sniper",
        "spec_mortarMan", "spec_crew", "spec_officer", "axis_idle", "volks_idle", "luft_idle", "jager_idle", "fj_idle",
        "feld_idle", "ss_idle", "frie_idle", "vg_idle" }) do
        _G[n] = image(src .. "/sprites/" .. n .. ".png")
    end
    for _, n in ipairs({ "playerSkillIcon1", "playerSkillIcon28", "sargeIcon", "mnb2BackIcon" }) do
        _G[n] = image(src .. "/ui/" .. n .. ".png")
    end
    local f = assert(io.open(src .. "/fonts/impact.ttf", "rb"))
    nonoFont = love.graphics.newFont(love.filesystem.newFileData(f:read("*a"), "impact.ttf"), 15)
    f:close()
    germanSide = { active = function() return true end }
    love.update = function() end
    displayMNB2 = function() end
    assert(loadfile(BASE .. "script_reinforcements.lua"))()
    assert(loadfile(BASE .. "script_icons.lua"))()     -- (the Feldwebel's button: GPT's drawing)
    assert(loadfile(BASE .. "script_menuIcons.lua"))()
    local G = germanSide
    player = { gameType = 1, mnb2SubGame = 0, screenx = 0, screeny = 0 }
    mnb2MenuDisplay = G.GS_MENU
    local lg = love.graphics
    local ROW = 60
    -- the first page, the squads' page, then each group's jobs (the Wehrmacht's first)
    local rows = { G.GS_MENU, G.SQUADS_MENU }
    for i in ipairs(G.GROUPS) do rows[#rows + 1] = G.GS_MENU + i end
    local ZOOM = 2 -- (the formations' men are small: a closer look)
    local canvas = lg.newCanvas(620 * ZOOM, ROW * #rows * ZOOM)
    lg.setCanvas(canvas)
    lg.clear(0.34, 0.4, 0.26, 1)
    for i, menu in ipairs(rows) do
        mnb2MenuDisplay = menu
        lg.push()
        lg.scale(ZOOM, ZOOM)
        lg.translate(-560, (i - 1) * ROW - 660) -- the bar sits at x 560-1160, y 690
        G.drawBar()
        lg.pop()
    end
    lg.setCanvas()
    canvas:newImageData():encode("png", "reinf_bar.png")
    local saved = love.filesystem.getSaveDirectory() .. "/reinf_bar.png"
    local r = assert(io.open(saved, "rb")); local data = r:read("*a"); r:close()
    local o = assert(io.open(out .. "/reinf_bar.png", "wb")); o:write(data); o:close()
    print("wrote " .. out .. "/reinf_bar.png")
    love.event.quit(0)
end
