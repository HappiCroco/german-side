-- germanSide: your Flakpanzer in the REAL game, headless (the vcBot's headless game from
-- mnb-tools: no window, no sound, the vanilla Lua from game-versions/current).   lovec tests/flakPanzerGame
-- Calls it from its vehicle-menu button, checks it is the game's Flakpanzer on your side, lets
-- the battle run with it, and has an engineer's repair bring a Flakpanzer back (not a Panzer IV).
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/flakPanzerGame$", "")
local HEADLESS = os.getenv("MNB_HEADLESS") or (WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua")
if not io.open(HEADLESS, "rb") then HEADLESS = HERE .. "/../../../../workspace/mnb-tools/tools/vcBot/headless.lua" end

function love.load()
    local ok = true
    local H = assert(loadfile(HEADLESS), "no headless game at " .. HEADLESS)()
    local print = H.print
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    love.math.setRandomSeed(9)
    math.randomseed(9)
    H.install()
    H.loadGame()
    menu_classicButton()
    mnb2SubDeploy1Button()
    assert(player.gameState == 0 and player.gameType == 1, "Classic did not start")

    germanSide = { active = function() return player.gameType == 1 end,
        spendTP = function(n) player.tp = player.tp - n end } -- (1.0: script_costume.lua's, books the spend too)
    for _, f in ipairs({ "script_vehicles.lua", "script_flakPanzer.lua" }) do assert(loadfile(BASE .. f))() end
    local G = germanSide
    local press = _G[G.FLAKPANZER.label .. "Button"]

    -- the button: 12 TP
    player.tp = 11
    local nv = #player.deployedVehicles
    press()
    check(player.tp == 11 and #player.deployedVehicles == nv, "11 TP: nothing")
    player.tp = 20
    press()
    local fp = player.deployedVehicles[#player.deployedVehicles]
    check(#player.deployedVehicles == nv + 1 and fp.tag == "flakPanzer" and fp.faction == "allied",
        "a Flakpanzer on your side: " .. tostring(fp.tag) .. ", " .. tostring(fp.faction))
    check(player.tp == 8 and fp.operationalTimer == 999, "for 12 TP, kept on the field")
    check(fp.maxHealth == 200 and fp.armor == 1 and fp.coaxDamage == 100 and fp.coaxMaxBurst == 20 and fp.turret == 1,
        "the game's Flakpanzer numbers: " .. tostring(fp.maxHealth) .. " hp, armour " .. tostring(fp.armor))
    check(fp.callSign:find("^Flakpanzer"), "its call sign: " .. tostring(fp.callSign))
    check(G.keepsMoving(fp), "drives on under fire like your other tanks")

    -- the menu button, on the vehicle menu only
    buttons = {}
    mnb2MenuDisplay = 0
    G.vehicleMenuButtons()
    local onClosed = #buttons
    mnb2MenuDisplay = 7
    G.vehicleMenuButtons()
    check(onClosed == 0 and #buttons == 1 and buttons[1].label == G.FLAKPANZER.label, "its button on the vehicle menu")
    mnb2MenuDisplay = 0

    local okRun, err = pcall(function() for _ = 1, 600 do love.update(0.1) end end)
    check(okRun, "a minute of battle with it: " .. tostring(err))
    print(string.format("after a minute: x %d, y %d, health %s", fp.x, fp.y, tostring(fp.health)))

    -- it fights: an enemy squad in the open in front of it
    local foes = {}
    for k = 1, 4 do
        spawnAxisTroops(fp.x + 500, fp.y - 60 + k * 30, "")
        foes[#foes + 1] = player.deployedTroops[#player.deployedTroops]
    end
    local ammo0 = fp.coaxCurrentAmmo
    okRun, err = pcall(function() for _ = 1, 200 do love.update(0.1) end end)
    local hurt = 0
    for _, f in ipairs(foes) do if f.dead ~= 0 or f.health < 100 then hurt = hurt + 1 end end
    print(string.format("20 s against 4 men 500 px off: coax ammo %s -> %s, %d of them hit", tostring(ammo0),
        tostring(fp.coaxCurrentAmmo), hurt))
    check(okRun and hurt > 0, "its flak cuts into infantry: " .. tostring(err))

    -- an engineer's repair of its wreck brings a Flakpanzer back
    local before = #player.deployedVehicles
    createReplacementVehicle(fp)
    local back = player.deployedVehicles[#player.deployedVehicles]
    check(#player.deployedVehicles == before + 1 and back.tag == "flakPanzer" and back.faction == "allied",
        "the repair: a Flakpanzer again (" .. tostring(back.tag) .. ")")
    -- and a Panzer IV's repair still a Panzer IV
    spawnStuart()
    local p4 = player.deployedVehicles[#player.deployedVehicles]
    check(p4.tag == "panzer4", "the Stuart call still your Panzer IV")

    okRun, err = pcall(function() for _ = 1, 300 do love.update(0.1) end end)
    check(okRun, "the battle ran on: " .. tostring(err))

    print(ok and "flakPanzerGame: all checks pass" or "flakPanzerGame: FAILED")
    love.event.quit(ok and 0 or 1)
end
