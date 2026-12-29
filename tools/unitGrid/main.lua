-- Every kind of soldier in one picture, standing, with his name: the Americans you fight and your own Germans.
--   lovec tools/unitGrid      writes all_units.png (tools/pictures.lua says where)
-- The game's own pictures come from game-versions/current; ours are drawn by the engine, as in a battle (script_look.lua).
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE, SRC = HERE .. "/../../", HERE .. "/../../../../../game-versions/current/"
local lg = love.graphics

function love.errorhandler(msg)
    io.write("ERROR " .. tostring(msg) .. "\n" .. debug.traceback("", 2) .. "\n")
    os.exit(1)
end

local function data(path)
    local f = assert(io.open(path, "rb"), path)
    local d = love.filesystem.newFileData(f:read("*a"), path:match("[^/]+$"))
    f:close()
    return d
end

-- { name, kit = a kit of ours and tag = the unit it is worn by, or sprite = the game's picture; pack = the game's gear on his back }
local AMERICANS = {
    { "29th rifleman", sprite = "allied_idle" }, { "Big Red One", sprite = "sarge_idle" }, { "29th assault", kit = "us29th" },
    { "Big Red One veteran", kit = "usBigRedOne" }, { "Ranger", kit = "usRanger", tag = "ss" }, { "Paratrooper", sprite = "para_idle" },
    { "Scout", kit = "usScout", tag = "jager" }, { "Replacement", kit = "usReplacement", tag = "vg" }, { "Military Police", kit = "usMP", tag = "feld" },
    { "Air Corps", kit = "usAirCorps", tag = "luft" }, { "Officer", kit = "usOfficer", tag = "officer" }, { "Intelligence officer", kit = "usIntel" },
    { "Medic", kit = "usMedic" }, { "Mortarman", kit = "usMortarman" }, { "Radio operator", sprite = "allied_idle", pack = "pack_radio" },
    { "Bazooka man", sprite = "allied_idle", pack = "pack_zook" }, { "Flamethrower", sprite = "allied_idle", pack = "pack_flamer" },
    { "French Resistance", sprite = "french_idle" }, { "British commando", kit = "usCommando" },
}
local GERMANS = {
    { "Wehrmacht", sprite = "axis_idle" }, { "Volkssturm", sprite = "volks_idle" }, { "Volksgrenadier", sprite = "vg_idle" },
    { "Jäger", sprite = "jager_idle" }, { "Feldgendarmerie", sprite = "feld_idle" }, { "Fallschirmjäger", sprite = "fj_idle" },
    { "Luftwaffe", sprite = "luft_idle" }, { "Brandenburger", sprite = "frie_idle" }, { "SS", sprite = "ss_idle" },
    { "Officer", sprite = "officer_idle" }, { "Pioneer", kit = "gsPioneer_axis", tag = "allied" },
}
local COLS, W, H, SCALE = 7, 210, 220, 1.7

function love.load()
    player = { gameType = 1, gsSide = "german", deployedTroops = {} }
    function love.update() end
    function drawState0() end
    package.preload["msEngine/german-side"] = assert(loadfile(BASE .. "qm/msEngine.lua"))
    require("msEngine/german-side")
    for _, file in ipairs({ "script_jobLooks.lua", "script_costume.lua", "script_look.lua" }) do assert(loadfile(BASE .. file))() end
    -- GPT's new ones, once they are there (plans/us-units-brief.md)
    local new = loadfile(BASE .. "script_usUnits.lua")
    if new then
        new()
        for _, u in ipairs({ { "engineer", "Assault engineer" }, { "grenadier", "Grenadier" }, { "heavy", "Heavy MG crew" },
            { "armored", "Armored infantry" }, { "observer", "Forward observer" }, { "winter", "Winter GI" } }) do
            local draw = (germanSide.US_UNITS or {})[u[1]]
            if draw then
                germanSide.jobLook({ kit = "usNew_" .. u[1], tag = "axis", name = u[2] }, draw)
                AMERICANS[#AMERICANS + 1] = { u[2], kit = "usNew_" .. u[1] }
            end
        end
    end

    local small, big = lg.newFont(data(SRC .. "fonts/impact.ttf"), 19), lg.newFont(data(SRC .. "fonts/impact.ttf"), 34)
    local rows = math.ceil(#AMERICANS / COLS) + math.ceil(#GERMANS / COLS)
    local canvas = lg.newCanvas(COLS * W + 40, rows * H + 2 * 60 + 20)
    lg.setCanvas(canvas)
    lg.clear(0.36, 0.38, 0.3, 1)
    local y = 10
    local function part(title, list)
        lg.setFont(big) lg.setColor(1, 0.97, 0.88, 1) lg.print(title, 26, y + 6)
        y = y + 60
        lg.setFont(small)
        for i, u in ipairs(list) do
            local x, top = 20 + (i - 1) % COLS * W, y + math.floor((i - 1) / COLS) * H
            lg.setColor(0, 0, 0, 0.16) lg.rectangle("fill", x + 4, top, W - 8, H - 10, 6)
            local img = u.sprite and lg.newImage(data(SRC .. "sprites/" .. u.sprite .. ".png"))
                or modularSoldiers.frame({ tag = u.tag or "axis", faction = "axis", state = "idle", modularVariant = u.kit, health = 100 })
            assert(img, "no picture of " .. u[1])
            local cx, cy = x + W / 2, top + 92
            local function put(p, dx, dy) lg.draw(p, cx + dx, cy + dy, 0, SCALE, SCALE, p:getWidth() / 2, p:getHeight() / 2) end
            lg.setColor(0, 0, 0, 0.35) put(img, 5, 5)
            lg.setColor(1, 1, 1, 1) put(img, 0, 0)
            if u.pack then put(lg.newImage(data(SRC .. "sprites/" .. u.pack .. ".png")), 0, 0) end
            lg.setColor(1, 0.97, 0.88, 1)
            lg.printf(u[1], x + 4, top + H - 44, W - 8, "center")
        end
        y = y + math.ceil(#list / COLS) * H
    end
    part("THE AMERICANS", AMERICANS)
    part("YOUR GERMANS", GERMANS)
    lg.setCanvas()
    local path = dofile(HERE .. "/../pictures.lua") .. "/all_units.png"
    local f = assert(io.open(path, "wb"))
    f:write(canvas:newImageData():encode("png"):getString())
    f:close()
    print("wrote " .. path)
    love.event.quit(0)
end
