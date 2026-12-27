-- germanSide: the Americans' actionable intel in the REAL game, headless (the vcBot's headless
-- game from mnb-tools: no window, no sound, the vanilla Lua from game-versions/current).
--   lovec tests/turncoatsGame
-- The carrier spends it on a bunch of your men any American sees (not under a cam net), from
-- any range; past his patience on what he has (your most experienced man); the men in the
-- circle (not officers) go over as partisans; the battle runs on with them fighting for the
-- other side; a man of yours who gets the item turns it in for 20 XP.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/turncoatsGame$", "")
local HEADLESS = os.getenv("MNB_HEADLESS") or (WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua")
if not io.open(HEADLESS, "rb") then HEADLESS = HERE .. "/../../../../workspace/mnb-tools/tools/vcBot/headless.lua" end

function love.load()
    local ok = true
    local H = assert(loadfile(HEADLESS), "no headless game at " .. HEADLESS)()
    local print = H.print
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    love.math.setRandomSeed(3)
    math.randomseed(3)
    H.install()
    H.loadGame()
    menu_classicButton()
    mnb2SubDeploy1Button()
    assert(player.gameState == 0 and player.gameType == 1, "Classic did not start")

    germanSide = { active = function() return player.gameType == 1 end }
    assert(loadfile(BASE .. "script_turncoats.lua"))()
    local G = germanSide

    -- a clean field: no Americans yet
    for i = #player.deployedTroops, 1, -1 do
        if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end
    end
    local function grunts(n)
        for _ = 1, n do
            createGrunt(300, 300, "grunt")
            player.deployedTroops[#player.deployedTroops].playerControlled = 1
        end
    end
    grunts(4)
    local function mine()
        local list = {}
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "allied" and d.dead == 0 then list[#list + 1] = d end
        end
        return list
    end
    local men = mine()
    local officer = men[1]
    officer.spec = "officer"
    check(#men >= 6, "a squad to test with: " .. #men)
    local function place(list, spread)
        for i, d in ipairs(list) do
            d.x, d.y = 600 + ((i - 1) % 3) * spread, 300 + math.floor((i - 1) / 3) * spread
            d.targetx, d.targety = d.x, d.y
        end
    end
    local function american(x, y)
        spawnAxisTroops(x, y, "")
        local d = player.deployedTroops[#player.deployedTroops]
        d.targetx, d.targety, d.speed = d.x, d.y, 0
        return d
    end

    -- the carrier far off (beyond his own sight), your men bunched: nobody sees them
    place(men, 25)
    local carrier = american(5000, 330)
    carrier.actionableIntel = 1
    G.updateIntelCarriers(1)
    check(carrier.actionableIntel == 1, "bunched but unseen: he keeps it")

    -- a spotter 400 px off, but your men under a cam net
    local spotter = american(1000, 330)
    player.buildings[#player.buildings + 1] = { name = "camNet", x = 625, y = 325 }
    G.updateIntelCarriers(1)
    check(carrier.actionableIntel == 1, "under a cam net: he keeps it")
    -- half of them under it, a man they see right beside it: he goes over, the ones under the net don't
    local net = player.buildings[#player.buildings]
    net.x = 560 -- (hides those up to x 660, not the bait)
    local bait = men[#men]
    bait.x, bait.y, carrier.gsIntelHeld = 670, 325, G.TURNCOAT.patience
    check(G.updateIntelCarriers(1) == 1 and bait.gsTurned, "a man beside the net: the intel goes on him")
    local hidden = 0
    for _, d in ipairs(men) do if d.gsTurned and d ~= bait then hidden = hidden + 1 end end
    check(hidden == 0, "nobody under the net goes over with him: " .. hidden)
    bait.faction, bait.tag, bait.gsTurned, bait.playerControlled = "allied", "grunt", nil, 1
    place(men, 25)
    carrier.actionableIntel = 1
    table.remove(player.buildings)

    -- seen by the spotter: the carrier uses it from 4400 px away
    local used = G.updateIntelCarriers(1)
    check(used == 1 and carrier.actionableIntel == 0, "seen by another American: the carrier uses it from afar")
    local turned = {}
    for _, d in ipairs(men) do if d.gsTurned then turned[#turned + 1] = d end end
    print(string.format("%d of %d went over", #turned, #men))
    check(#turned == #men - 1, "everyone in the circle but the officer went over: " .. #turned)
    check(officer.faction == "allied" and not officer.gsTurned, "the officer stays yours")
    for _, d in ipairs(turned) do
        check(d.faction == "axis" and d.playerControlled == 0 and d.tag == "volks" and d.selected == false,
            "a turned man is an enemy partisan")
    end
    check(type(turned[1].name) == "string" and turned[1].name:match("^%u%. "), "with an Osttruppen name: " .. tostring(turned[1].name))

    -- patience: spread out, a second carrier waits, then spends it on your most experienced man
    for _, d in ipairs(turned) do d.x, d.y, d.targetx, d.targety = 3000, 700, 3000, 700 end
    grunts(4)
    local fresh = {}
    for _, d in ipairs(mine()) do if d ~= officer then fresh[#fresh + 1] = d end end
    place(fresh, 150)
    officer.x, officer.y = 300, 100
    fresh[3].xp = 500
    local carrier2 = american(5000, 500)
    carrier2.actionableIntel = 1
    G.updateIntelCarriers(30)
    check(carrier2.actionableIntel == 1, "spread out: he waits (30 s held)")
    G.updateIntelCarriers(61)
    check(carrier2.actionableIntel == 0, "past 90 s he spends it anyway")
    check(fresh[3].gsTurned and fresh[3].faction == "axis", "on your most experienced man")
    local others = 0
    for _, d in ipairs(fresh) do if d.gsTurned and d ~= fresh[3] then others = others + 1 end end
    check(others == 0, "and only him (the others are 150 px off): " .. others)

    -- the item in your hands: 20 XP
    local keeper = fresh[1]
    local xp0 = keeper.xp
    keeper.actionableIntel = 1
    love.update(0.05)
    check(keeper.actionableIntel == 0 and keeper.xp == xp0 + 20, "your man turns it in for 20 XP: " .. tostring(keeper.xp - xp0))

    -- the battle runs on, the turned men on the Americans' side
    spotter.speed, carrier.speed = 95, 95
    local okRun, err = pcall(function()
        for step = 1, 600 do -- 60 s
            love.update(0.1)
            if step % 100 == 0 then spawnMNB2Wave() end
        end
    end)
    check(okRun, "the battle ran with them: " .. tostring(err))
    local stillAxis = 0
    for _, d in ipairs(turned) do if d.faction == "axis" then stillAxis = stillAxis + 1 end end
    check(stillAxis == #turned, "they stay on the Americans' side")

    -- a man with endless grenades (a Brandenburger, or bought) goes over and dies: the game drops all
    -- 9999 for an American; with script_crowd.lua's dropLoot none, and a normal man's still drop
    local function dropped(frags)
        grunts(1)
        local d = player.deployedTroops[#player.deployedTroops]
        d.frags = frags
        G.turnCoat(d)
        player.lootables = {}
        d.health = 0
        dropLoot(d)
        local n = 0
        for _, l in ipairs(player.lootables) do if l.name == "loot_frag" then n = n + 1 end end
        return n
    end
    check(dropped(9999) == 9999, "the game's own drop (the bug)")
    assert(loadfile(BASE .. "script_crowd.lua"))()
    check(dropped(9999) == 0 and dropped(9990) == 0, "no endless grenades on the ground, some thrown or not")
    check(dropped(2) == 2, "two real grenades still drop")

    print(ok and "turncoatsGame: all checks pass" or "turncoatsGame: FAILED")
    love.event.quit(ok and 0 or 1)
end
