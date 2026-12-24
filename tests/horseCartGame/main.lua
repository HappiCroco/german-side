-- germanSide: your Pferdewagen in the REAL game, headless (the vcBot's headless game from
-- mnb-tools: no window, no sound, the vanilla Lua from game-versions/current).   lovec tests/horseCartGame
-- Calls the cart from the radio menu, lets the battle run, and checks it drove to your front
-- line, unloaded your men there (not Americans) and drove away.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/horseCartGame$", "")
local HEADLESS = os.getenv("MNB_HEADLESS") or (WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua")
if not io.open(HEADLESS, "rb") then HEADLESS = HERE .. "/../../../../workspace/mnb-tools/tools/vcBot/headless.lua" end

function love.load()
    local ok = true
    local H = assert(loadfile(HEADLESS), "no headless game at " .. HEADLESS)()
    local print = H.print
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    love.math.setRandomSeed(11)
    math.randomseed(11)
    H.install()
    H.loadGame()
    menu_classicButton()
    mnb2SubDeploy1Button()
    assert(player.gameState == 0 and player.gameType == 1, "Classic did not start")

    germanSide = { active = function() return player.gameType == 1 end,
        spendTP = function(n) player.tp = player.tp - n end } -- (1.0: script_costume.lua's, books the spend too)
    for _, f in ipairs({ "script_reinforcements.lua", "script_horseCart.lua" }) do assert(loadfile(BASE .. f))() end
    local G = germanSide

    local function ours()
        local n = 0
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "allied" and d.playerControlled == 1 and d.dead == 0 then n = n + 1 end
        end
        return n
    end
    local function axis()
        local n = 0
        for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" then n = n + 1 end end
        return n
    end

    -- the radio button: no radio man, then one
    player.tp = 20
    local realSiggy = hasSiggy
    hasSiggy = function() return false end
    _G[G.HORSE_CART.label .. "Button"]()
    check(player.tp == 20 and G.horseCartsPending() == 0, "no radio man: no cart, nothing paid")
    hasSiggy = function() return true end
    local vc = player.mnb2vcDeploy
    _G[G.HORSE_CART.label .. "Button"]()
    hasSiggy = realSiggy
    check(player.tp == 15 and G.horseCartsPending() == 1 and player.mnb2vcDeploy == vc + 1,
        "a radio man: 5 TP, one deploy, the cart on its way")

    local men0, axis0 = ours(), axis()
    local cart
    local unloadedAt, unloadedX
    local okRun, err = pcall(function()
        for step = 1, 3000 do -- up to 5 minutes of battle
            love.update(0.1)
            if not cart then
                for _, v in ipairs(player.deployedVehicles) do if v.gsSupply then cart = v end end
                if cart then print(string.format("the cart came at x %d, y %d, for x %d", cart.x, cart.y, cart.gsDest)) end
            elseif not unloadedAt and cart.gunner == 0 then
                unloadedAt, unloadedX = step, cart.x
            end
            if unloadedAt and step > unloadedAt + 600 then break end
        end
    end)
    check(okRun, "the battle ran with the cart: " .. tostring(err))
    check(cart ~= nil and cart.faction == "allied", "your cart came, on your side")
    check(unloadedAt ~= nil, "it unloaded")
    if unloadedAt then
        print(string.format("unloaded at x %d after %.1f s; %d of your men now (were %d)", unloadedX, unloadedAt / 10, ours(), men0))
        check(ours() >= men0 + 5, "your men got off (some may have fallen since): " .. (ours() - men0))
        check(axis() <= axis0 + 40, "no German riders for the enemy (the game's own unload makes 7 Americans)")
    end
    local gone = true
    for _, v in ipairs(player.deployedVehicles) do if v == cart then gone = false end end
    check(cart and (gone or cart.targetx == -700), "then it leaves the field (gone: " .. tostring(gone) .. ")")

    print(ok and "horseCartGame: all checks pass" or "horseCartGame: FAILED")
    love.event.quit(ok and 0 or 1)
end
