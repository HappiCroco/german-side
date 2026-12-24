-- germanSide: Sturmausbildung (the game's Ranger training) in the REAL game, headless (the
-- vcBot's headless game from mnb-tools: no window, no sound, the vanilla Lua from game-versions/current).
--   lovec tests/trainingGame
-- The game's own button and soldier click; ours: the gun only replaces the plain rifle, the
-- picture is GPT's drawing, the text is German.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/trainingGame$", "")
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
    player.gsSide = "german"
    local gameText, gamePicture = mnb2Ranger, rangerTraining
    germanSide = { active = function() return player.gameType == 1 end }
    for _, f in ipairs({ "script_icons.lua", "script_menuIcons.lua", "script_weaponPictures.lua",
        "script_weapons.lua", "script_vehicles.lua" }) do
        assert(loadfile(BASE .. f), f)()
    end
    local G = germanSide

    for i = #player.deployedTroops, 1, -1 do
        if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end
    end
    local men = {}
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.dead == 0 then men[#men + 1] = d end
    end
    assert(#men >= 2, "two men to train")
    love.update(0.1)
    -- (the headless game draws nothing: its pictures are stand-ins, so this checks the swap only)
    check(rangerTraining ~= nil and rangerTraining ~= gamePicture, "the button's picture is ours")
    check(mnb2Ranger ~= gameText and mnb2Ranger:find("Sturmausbildung"), "its text is German: " .. tostring(mnb2Ranger))

    local function train(d)
        player.tp = 10
        buttoned = 0
        mnb2RangerButton()
        check(mousePrompt == 27, "the button asks for a soldier")
        buttoned = 0
        local okT, err = pcall(troopClick, d.id)
        check(okT, "the game's training ran: " .. tostring(err))
        -- the gun swap (the game's Garand -> the Kar98k): every frame in the game, once its
        -- pictures exist; the headless game has none, so asked here
        G.rearm(d)
    end

    -- a plain rifleman: the G98 becomes a Kar98k, +5 skill and max health, 4 TP
    local plain = men[1]
    plain.spec, plain.ranger = "", 0
    weaponCreator(plain.weapon, "g98")
    local skill, maxHealth = plain.skill, plain.maxHealth
    train(plain)
    check(plain.ranger == 1 and plain.skill == skill + 5 and plain.maxHealth == maxHealth + 5 and player.tp == 6,
        "trained: +5 skill, +5 max health, 4 TP")
    check(plain.weapon.tag == "k98", "the plain rifle became a Kar98k: " .. tostring(plain.weapon.tag))
    local icon
    for _, c in ipairs(player.iconCue or {}) do if c.name == "rangerTraining" then icon = c end end
    check(icon and rangerTraining ~= gamePicture, "the icon over him is ours")

    -- an SS man with an StG 44: keeps it
    local ss = men[2]
    ss.spec, ss.ranger = "", 0
    weaponCreator(ss.weapon, "stg44")
    ss.weapon.ammo = 7
    train(ss)
    check(ss.ranger == 1 and ss.weapon.tag == "stg44" and ss.weapon.ammo == 7, "an StG 44 stays, as it was: " .. tostring(ss.weapon.tag))

    -- out of a German match: the game's picture and text back
    player.gameType = 0
    love.update(0.1)
    check(rangerTraining == gamePicture and mnb2Ranger == gameText, "Campaign: the game's picture and text")

    print(ok and "trainingGame: all checks pass" or "trainingGame: FAILED")
    love.event.quit(ok and 0 or 1)
end
