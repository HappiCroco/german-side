-- germanSide: the Beute crate in the REAL game, headless (the vcBot's headless game from
-- mnb-tools: no window, no sound, the vanilla Lua from game-versions/current).   lovec tests/spoilsGame
-- Drops a crate, points the mouse at it and checks the game picks its hover line, and that it
-- sparkles like the game's own loot for as long as the game's loot does.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/spoilsGame$", "")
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

    germanSide = { active = function() return player.gameType == 1 end }
    assert(loadfile(BASE .. "script_spoils.lua"))()
    local G = germanSide

    -- a crate where a dead American lay, in view
    local american = { x = player.screenx + 600, y = 360 }
    local crate = G.dropBeute(american)
    check(crate and crate.name == "loot_Beute", "a crate dropped")
    crate.x, crate.y = american.x, american.y

    -- the mouse on it: the game's own hover pass picks its line
    H.mouse.x, H.mouse.y = crate.x - player.screenx, crate.y - player.screeny
    mouseOverText = ""
    buttonEngine(0.1) -- (it makes its buttons every 0.05 s)
    buttonEngine(0.1)
    print("hover over the crate: '" .. tostring(mouseOverText) .. "' (mnb2MouseOver '" .. tostring(mnb2MouseOver) .. "')")
    check(mouseOverText == lootText_Beute, "the game shows the crate's line on hover")

    -- next to a house: the house's own (empty) hover zone comes first in the game's list
    table.insert(player.buildings, 1, { name = "tinyHouse", x = crate.x + 100, y = crate.y, radius = 150, cheeseID = 1 })
    mouseOverText = ""
    buttonEngine(0.1)
    buttonEngine(0.1)
    check(mouseOverText == lootText_Beute, "next to a house the crate's line still shows: '" .. tostring(mouseOverText) .. "'")
    table.remove(player.buildings, 1)
    -- a soldier's hover wins over the crate
    H.mouse.x = H.mouse.x + 300
    mouseOverText = ""
    buttonEngine(0.1)
    buttonEngine(0.1)
    check(mouseOverText ~= lootText_Beute, "away from the crate: not its line")

    -- the sparkle: the game's loot check puts a metalFlash over loot while its life lasts
    local flashes, seconds = 0, 0
    local realAdd = addParticle
    addParticle = function(p, kind, x, y, ...)
        if kind == "metalFlash" and x == crate.x + 10 then flashes = flashes + 1 end
        return realAdd(p, kind, x, y, ...)
    end
    for _ = 1, 200 do
        for _ = 1, 62 do runTime0(0.0167) end
        seconds = seconds + 1
        if not crate.life or crate.life <= 0 then break end
    end
    addParticle = realAdd
    print(string.format("crate life now %s after ~%d s, %d sparkles", tostring(crate.life), seconds, flashes))
    check(seconds >= 100 and flashes >= 30, "it sparkles as long as the game's own loot (120 s), not a minute: " .. seconds)

    print(ok and "spoilsGame: all checks pass" or "spoilsGame: FAILED")
    love.event.quit(ok and 0 or 1)
end
