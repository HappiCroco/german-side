-- Draws the attackers' elite looks (script_look.lua: Ranger, 29th, Big Red One) and the
-- crowd's commando side by side in a few poses and dead, as the engine draws them, scaled up.
--   lovec tools/elitePreview [out folder]
-- Writes elite_looks.png (where: tools/pictures.lua). SET=pioneers: your units' pioneers, pioneer_looks.png. SET=jobs: the medic and
-- the mortarman beside a plain rifleman, american_jobs.png. SET=jobs-all: both kits in every pose.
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
    { "usOfficer", "officer", "Officer" }, { "usIntel", "axis", "Intelligence" },
}
-- pose, scale (the engine's frames are twice the game's size: 1 here is the game x2), cell width
local POSES = { { "idle", 5, 260 }, { "idle", 1.5, 110 }, { "aim", 1.5, 130 }, { "proneAim", 1.2, 190 } }
local FILE = "elite_looks.png"
if os.getenv("SET") == "jobs" then
    FILE, KITS = "american_jobs.png", { { "usPlain", "axis", "29th rifleman" }, { "usMedic", "axis", "Medic" }, { "usMortarman", "axis", "Mortarman" },
        { "usOfficer", "officer", "Officer" }, { "usReplacement", "vg", "Replacement" } }
    POSES = { { "idle", 2.4, 250 }, { "idle", 0.5, 70 }, { "aim", 2.4, 250 }, { "reload3", 2.4, 250 }, { "mortar1", 2.4, 250 }, { "proneAim", 1.7, 220 }, { "pinCover", 2, 220 } }
end
-- SET=units: the new American units (plans/us-units-brief.md; GPT's script_usUnits.lua, once it is there) under a plain rifleman
if os.getenv("SET") == "units" then
    FILE, KITS = "american_units.png", { { "usPlain", "axis", "29th rifleman" }, { "usRanger", "ss", "Ranger" } }
    for _, u in ipairs({ { "engineer", "Assault engineer" }, { "grenadier", "Grenadier" }, { "heavy", "Heavy MG crew" }, { "armored", "Armored inf." },
        { "observer", "Observer" }, { "winter", "Winter GI" } }) do KITS[#KITS + 1] = { "usNew_" .. u[1], "axis", u[2], u[1] } end
    POSES = { { "idle", 2.4, 250 }, { "idle", 0.5, 70 }, { "aim", 2.4, 250 }, { "reload3", 2.4, 250 }, { "fragThrow2", 2.4, 250 }, { "proneAim", 1.7, 220 }, { "pinCover", 2, 220 } }
end
if os.getenv("SET") == "regiments" then -- the British, the Canadians and the rest of script_allyLooks.lua: new_regiments.png
    FILE, KITS = "new_regiments.png", { { "usPlain", "axis", "29th rifleman" }, { "usCommando", "axis", "Commando (is there)" }, { "ukTommy", "axis", "British" }, { "caRifle", "axis", "Canadian" },
        { "usArmored", "axis", "2nd Armored" } }
    if os.getenv("WHO") == "staff" then -- their officers and their police: regiment_staff.png
        FILE, KITS = "regiment_staff.png", { { "usOfficer", "officer", "US officer (is there)" }, { "ukOfficer", "officer", "British officer" }, { "caOfficer", "officer", "Canadian officer" },
            { "usMP", "feld", "US MP (is there)" }, { "ukPolice", "feld", "British MP" }, { "caPolice", "feld", "Canadian MP" } }
    end
    POSES = { { "idle", 2.4, 250 }, { "idle", 0.5, 70 }, { "aim", 2.4, 250 }, { "reload3", 2.4, 250 }, { "fragThrow2", 2.4, 250 }, { "proneAim", 1.7, 220 }, { "pinCover", 2, 220 } }
    if os.getenv("WHO") == "staff-close" then
        FILE, KITS = "commonwealth_staff.png", {
            { "ukOfficer", "officer", "British officer" }, { "caOfficer", "officer", "Canadian officer" },
            { "ukPolice", "feld", "British MP" }, { "caPolice", "feld", "Canadian MP" } }
        POSES = { { "idle", 3, 220 }, { "idle", 0.5, 70 }, { "aim", 2.8, 220 },
            { "pinCover", 2.7, 220 }, { "proneAim", 1.9, 170 } }
    end
    if os.getenv("WHO") == "packs" then
        FILE, KITS = "commonwealth_packs.png", { { "ukTommy", "axis", "British" }, { "caRifle", "axis", "Canadian" } }
        POSES = { { "idle", 3.1, 230 }, { "idle", 0.5, 70 }, { "aim", 3, 240 }, { "pinCover", 2.8, 225 }, { "proneAim", 1.9, 180 } }
    end
    if os.getenv("WHO") == "close" then -- big, beside the best packs there are: regiments_close.png
        FILE, KITS = "regiments_close.png", { { "usReplacement", "vg", "Replacement" }, { "usRanger", "ss", "Ranger" }, { "ukTommy", "axis", "British" }, { "caRifle", "axis", "Canadian" } }
        POSES = { { "idle", 2.6, 230 }, { "idle", 0.5, 50 }, { "aim", 2.6, 230 }, { "reload3", 2.6, 250 }, { "fragThrow1", 2.6, 230 }, { "fragThrow3", 2.6, 250 }, { "pinCover", 2.6, 250 },
            { "proneAim", 2.1, 220 }, { "pinned", 2.1, 220 } }
    end
end
if os.getenv("SET") == "jobs-close" then
    FILE, KITS = "american_jobs_close.png", { { "usMedic", "axis", "Medic" }, { "usMortarman", "axis", "Mortarman" } }
    POSES = { { "idle", 3, 230 }, { "idle", 0.5, 80 }, { "aim", 2.5, 230 }, { "proneAim", 1.8, 210 }, { "mortar1", 2.6, 240 } }
end
if os.getenv("SET") == "pioneers" then
    FILE, KITS = "pioneer_looks.png", {}
    for _, u in ipairs({ { "axis", "Wehrmacht" }, { "volks", "Volkssturm" }, { "vg", "Volksgrenadier" }, { "luft", "Luftwaffe" }, { "feld", "Feldgendarm" },
        { "jager", "Jäger" }, { "fj", "Fallschirmjäger" }, { "frie", "Brandenburger" }, { "ss", "SS" } }) do
        KITS[#KITS + 1] = { "gsPioneer_" .. u[1], "allied", u[2] }
    end
    POSES = { { "idle", 2.4, 270 }, { "aim", 2.4, 270 }, { "reload3", 2.4, 270 }, { "fragThrow2", 2.4, 270 }, { "proneAim", 1.7, 230 }, { "pinCover", 2, 230 } }
end

function love.load(args)
    local out = (args[1] or dofile(HERE .. "/../pictures.lua")):gsub("[/\\]+$", "")
    os.execute('mkdir "' .. out:gsub("/", "\\") .. '" 2>nul')
    player = { gameType = 1, gsSide = "german", deployedTroops = {} }
    function love.update() end
    function drawState0() end
    package.preload["msEngine/german-side"] = assert(loadfile(BASE .. "qm/msEngine.lua"))
    require("msEngine/german-side")
    assert(loadfile(BASE .. "script_jobLooks.lua"))()
    for _, file in ipairs({ "script_costume.lua", "script_look.lua" }) do assert(loadfile(BASE .. file))() end
    if os.getenv("SET") == "jobs" or os.getenv("SET") == "regiments" then
        if os.getenv("SET") == "regiments" then assert(loadfile(BASE .. "script_allyLooks.lua"))() end
        germanSide.jobLook({ kit = "usPlain", tag = "axis", name = "29th" }, function() end)
    end
    if os.getenv("SET") == "units" then
        germanSide.jobLook({ kit = "usPlain", tag = "axis", name = "29th" }, function() end)
        local new, there = loadfile(BASE .. "script_usUnits.lua"), {}
        if new then new() else print("no script_usUnits.lua yet, or it doesn't load: " .. tostring(select(2, loadfile(BASE .. "script_usUnits.lua")))) end
        for _, k in ipairs(KITS) do
            local draw = k[4] and (germanSide.US_UNITS or {})[k[4]]
            if draw then germanSide.jobLook({ kit = k[1], tag = k[2], name = k[3] }, draw) end
            if draw or not k[4] then there[#there + 1] = k end -- (one that isn't drawn yet is left out)
        end
        KITS = there
    end
    local ms = modularSoldiers

    local lg = love.graphics
    local LEFT, ROW, TOP, DEAD = 110, 260, 30, 200
    local deadScale = FILE:match("^commonwealth_") and 1.85 or 0.8
    local width = LEFT + DEAD
    for _, p in ipairs(POSES) do width = width + p[3] end
    local canvas = lg.newCanvas(width, TOP + ROW * #KITS + 10)
    lg.setCanvas(canvas)
    lg.clear(0.36, 0.38, 0.3, 1)
    local staff = os.getenv("WHO") == "officers" or os.getenv("WHO") == "police"
    if os.getenv("SET") == "jobs-all" or os.getenv("WHO") == "all" or staff then
        local two = os.getenv("WHO") == "all" and { "ukTommy", "caRifle" } or { "usMedic", "usMortarman" }
        FILE = os.getenv("WHO") == "all" and "regiments_all_poses.png" or "american_jobs_all.png"
        local tag = "axis"
        if staff then
            local officers = os.getenv("WHO") == "officers"
            tag = officers and "officer" or "feld"
            two = officers and { "ukOfficer", "caOfficer" } or { "ukPolice", "caPolice" }
            FILE = "commonwealth_" .. os.getenv("WHO") .. "_poses.png"
        end
        canvas = lg.newCanvas(1200, 150 * math.ceil(#soldierPoses.ORDER / 6))
        lg.setCanvas(canvas)
        lg.clear(0.36, 0.38, 0.3, 1)
        for i, state in ipairs(soldierPoses.ORDER) do
            local x, y = (i-1)%6 * 200, math.floor((i-1)/6) * 150
            lg.setColor(1, 1, 1)
            lg.print(state, x + 8, y + 3)
            for j, name in ipairs(two) do
                local man = { tag = tag, faction = "axis", state = state, modularVariant = name, health = 100 }
                local img
                if state == "dead" then img = ms.decoFrame({ name = tag .. "_dead", modularVariant = name })
                else img = ms.frame(man) end
                assert(img, name .. " " .. state)
                lg.setColor(1, 1, 1)
                lg.draw(img, x + j * 100 - 50, y + 82, 0, 0.55, 0.55, img:getWidth()/2, img:getHeight()/2)
            end
        end
        POSES, KITS = {}, {}
    end
    local x = LEFT
    for _, p in ipairs(POSES) do
        lg.setColor(1, 1, 1, 1)
        lg.print(p[1] .. " x" .. p[2] * 2, x + 10, 8)
        x = x + p[3]
    end
    if #KITS > 0 then lg.print("dead x" .. deadScale * 2, x + 10, 8) end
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
            lg.draw(body, x + DEAD / 2, cy, 0, deadScale, deadScale, body:getWidth() / 2, body:getHeight() / 2)
        end
    end
    lg.setCanvas()
    canvas:newImageData():encode("png", FILE)
    local saved = love.filesystem.getSaveDirectory() .. "/" .. FILE
    local r = assert(io.open(saved, "rb")); local data = r:read("*a"); r:close()
    local o = assert(io.open(out .. "/" .. FILE, "wb")); o:write(data); o:close()
    print("wrote " .. out .. "/" .. FILE)
    love.event.quit(0)
end
