-- germanSide: your Puma's riders in the REAL game, headless (the vcBot's headless game from
-- mnb-tools: no window, no sound, the vanilla Lua from game-versions/current).   lovec tests/pumaGame
-- Calls the Puma from the vehicle menu, lets it drive in, right clicks it and checks four
-- Jäger got off behind it, and that it is then drawn without riders.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/pumaGame$", "")
local HEADLESS = os.getenv("MNB_HEADLESS") or (WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua")
if not io.open(HEADLESS, "rb") then HEADLESS = HERE .. "/../../../../workspace/mnb-tools/tools/vcBot/headless.lua" end

function love.load()
    local ok = true
    local H = assert(loadfile(HEADLESS), "no headless game at " .. HEADLESS)()
    local print = H.print
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    love.math.setRandomSeed(5)
    math.randomseed(5)
    H.install()
    H.loadGame()
    menu_classicButton()
    mnb2SubDeploy1Button()
    assert(player.gameState == 0 and player.gameType == 1, "Classic did not start")

    germanSide = { active = function() return player.gameType == 1 end,
        spendTP = function(n) player.tp = player.tp - n end } -- (1.0: script_costume.lua's, books the spend too)
    for _, f in ipairs({ "script_reinforcements.lua", "script_vehicleLooks.lua", "script_puma.lua" }) do
        assert(loadfile(BASE .. f))()
    end
    local G = germanSide

    local function jager()
        local n = 0
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "allied" and d.playerControlled == 1 and d.dead == 0 and d.gsGroup == "jager" then n = n + 1 end
        end
        return n
    end

    -- the button: 14 TP, not the game's 10
    player.tp = 13
    local nv = #player.deployedVehicles
    mnb2CallGreyButton()
    check(player.tp == 13 and #player.deployedVehicles == nv, "13 TP: no Puma, nothing paid")
    player.tp = 20
    mnb2CallGreyButton()
    local puma = player.deployedVehicles[#player.deployedVehicles]
    check(#player.deployedVehicles == nv + 1 and puma.tag == "greyHound" and puma.faction == "allied",
        "the Puma came (the game's Greyhound)")
    check(player.tp == 6 and puma.gsRiders == 4, "14 TP, four riders aboard: tp " .. player.tp)
    check(G.OWN_VEHICLE_LOOK.greyHound(puma) == "puma", "drawn with its riders")

    local okRun, err = pcall(function() for _ = 1, 300 do love.update(0.1) end end) -- 30 s: it drives in
    check(okRun, "the battle ran with the Puma: " .. tostring(err))
    print(string.format("the Puma at x %d, y %d, health %s", puma.x, puma.y, tostring(puma.health)))

    -- a right click away from it: the game's own
    local sx, sy = player.screenx or 0, player.screeny or 0
    love.mousereleased(puma.x - sx + 300, puma.y - sy, 2)
    check(puma.gsRiders == 4, "a right click elsewhere drops nobody")

    -- a right click on it, with a man selected who has a Molotov: the riders get off, and he
    -- throws nothing at the Puma
    local thrower
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled == 1 and d.dead == 0 then thrower = d; break end
    end
    if thrower then thrower.selected, thrower.molotov, thrower.state = true, 1, "idle" end
    local before = jager()
    love.mousereleased(puma.x - sx + 10, puma.y - sy + 5, 2)
    check(puma.gsRiders == 0 and jager() == before + 4, "four Jäger got off: " .. (jager() - before))
    check(not thrower or thrower.state ~= "fragThrow1", "the click was the Puma's: no Molotov at it")
    if thrower then thrower.selected, thrower.molotov = false, 0 end
    local behind = true
    for _, d in ipairs(player.deployedTroops) do
        if d.gsGroup == "jager" and d.x >= puma.x then behind = false end
    end
    check(behind, "they got off behind it")
    check(G.OWN_VEHICLE_LOOK.greyHound(puma) == "gsPumaBare", "then drawn without riders")
    love.mousereleased(puma.x - sx, puma.y - sy, 2)
    check(jager() == before + 4, "a second right click drops nobody more")

    -- a Puma that came another way (the Feldgendarmerie's road) has nobody aboard
    spawnGreyHound()
    local waved = player.deployedVehicles[#player.deployedVehicles]
    check(waved.gsRiders == nil and G.OWN_VEHICLE_LOOK.greyHound(waved) == "gsPumaBare", "a waved-in Puma: no riders")

    okRun, err = pcall(function() for _ = 1, 200 do love.update(0.1) end end)
    check(okRun, "the battle ran on with the Jäger: " .. tostring(err))

    print(ok and "pumaGame: all checks pass" or "pumaGame: FAILED")
    love.event.quit(ok and 0 or 1)
end
