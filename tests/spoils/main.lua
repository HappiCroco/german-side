-- germanSide Beute and Gefangene (more TP):  lovec tests/spoils
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    local roll = 1
    function randNbr(n) return math.min(n, roll) end
    function distanceCheck2(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
    function giveTp(n) player.tp = player.tp + n end
    local floaty = {}
    function floatyText(who, text) floaty[#floaty + 1] = text end
    function screenSanity() end
    loot_ration = { picture = "K-ration" }
    -- the game's, cut down
    function applyLoot(dude, loot) dude.got = loot end
    function death(dude) dude.dead = 1 end
    function love.update() return "updated" end
    local drawnCrate
    function drawState0() drawnCrate = rawget(_G, "loot_Beute") end -- the game's battle draw, reading the crate
    germanSide = { active = function() return player.gameType == 1 and player.gsSide == "german" end }
    assert(loadfile(BASE .. "script_spoils.lua"))()
    local G = germanSide

    -- a battle loaded from a save, a crate already on the ground, none dropped this session; on
    -- the U.S. side too (the crash of 2026-12-17)
    player = { gameType = 1, gsSide = "us", lootables = { { name = "loot_Beute", flagged = 1 } } }
    drawState0()
    check(drawnCrate == loot_ration, "the crate has its picture before the first drop, whatever the side")

    player = { gameType = 1, gsSide = "german", mnb2SubGame = 0, tp = 5, lootables = {}, deployedTroops = {} }
    local function american(x, y) return { faction = "axis", dead = 0, health = 100, x = x, y = y, momentum = 0 } end
    local function mine(x, y) return { faction = "allied", playerControlled = 1, dead = 0, health = 50, x = x, y = y } end

    -- 1. Beute
    roll = 10 -- the drop roll: 10 <= beuteChance
    local a = american(800, 300)
    death(a)
    check(#player.lootables == 1 and player.lootables[1].name == "loot_Beute" and player.lootables[1].life == 120,
        "a dead American drops a Beute crate on a roll of 10")
    check(loot_Beute == loot_ration and lootText_Beute:find("%+1 TP"), "the crate wears the K-ration picture, its hover says +1 TP")
    roll = 11
    death(american(900, 300))
    check(#player.lootables == 1, "no crate on a roll of 11")
    local m = mine(100, 300)
    check(love.update(0.1) == "updated", "the update returns the game's result")
    applyLoot(m, "Beute")
    check(player.tp == 6 and m.got == nil and floaty[#floaty] == "+1 TP", "picking up the crate: +1 TP, nothing else")
    applyLoot(m, "ration")
    check(m.got == "ration" and player.tp == 6, "other loot is the game's")
    roll = 1
    local us = mine(100, 300); us.faction = "allied"
    death(us)
    check(#player.lootables == 1, "your own dead drop no Beute")

    -- 2. Gefangene
    local runner = american(500, 300); runner.gsRout = 10
    local far = american(900, 300); far.gsRout = 10
    local steady = american(530, 300)
    local shaken = american(1200, 300); shaken.gsRout = 5
    local catcher = mine(520, 300)
    local other = mine(1190, 300)
    player.deployedTroops = { runner, far, steady, shaken, catcher, other }
    player.tp = 0
    love.update(0.1)
    check(runner.dead == 1 and runner.gsCaptured and runner.x == 10000, "a routing American next to your man gives up and leaves the field")
    check(far.dead == 0 and steady.dead == 0, "one too far away and one who never broke stay")
    check(shaken.dead == 1, "another routing one next to another of your men too")
    check(player.tp == 4 and floaty[#floaty - 1] == "Hände hoch!" and floaty[#floaty] == "+2 TP", "+2 TP each, Hände hoch!")
    -- the same for every prisoner, a medic or radio operator too
    for _, role in ipairs({ "medic", "mortar", "radio" }) do
        local d = american(500, 300)
        d.gsRout, d.gsRole = 10, role
        player.deployedTroops, player.tp = { d, mine(520, 300) }, 0
        love.update(0.1)
        check(d.gsCaptured and player.tp == 2, "a " .. role .. ": +" .. player.tp .. " TP")
    end
    -- after the rout he keeps to cover (momentum below 0): still broken; once it climbs back, not
    local after = american(300, 300); after.gsRout = 1
    player.deployedTroops = { after }
    love.update(0.1)
    after.gsRout, after.momentum = nil, -60
    player.deployedTroops = { after, mine(310, 300) }
    love.update(0.1)
    check(after.gsCaptured, "still shaken after the rout: he gives up")
    local rallied = american(300, 300); rallied.gsRout = 1
    player.deployedTroops = { rallied }
    love.update(0.1)
    rallied.gsRout, rallied.momentum = nil, 0
    player.deployedTroops = { rallied, mine(310, 300) }
    love.update(0.1)
    check(not rallied.gsCaptured and rallied.dead == 0, "came round (momentum back to 0): he fights on")
    local captive = american(300, 300); captive.gsRout = 1
    player.deployedTroops = { captive, mine(310, 300) }
    player.lootables = {}
    love.update(0.1)
    death(captive)
    check(#player.lootables == 0, "a prisoner drops no Beute")
    local hurt = american(300, 300); hurt.gsRout = 1
    local downed = mine(310, 300); downed.health = 8
    player.deployedTroops = { hurt, downed }
    love.update(0.1)
    check(not hurt.gsCaptured, "a man of yours who is down takes no prisoner")
    -- a wounded American (1-10 health, still alive) is taken too, broken or not
    local lying = american(300, 300); lying.health = 6
    local fine = american(900, 300)
    player.deployedTroops = { lying, fine, mine(320, 300), mine(980, 300) }
    player.tp, floaty = 0, {}
    love.update(0.1)
    check(lying.gsCaptured and lying.dead == 1 and lying.x == 10000 and player.tp == 2, "a wounded American next to your man is taken: +2 TP")
    check(floaty[1] == "Gefangen!" and not fine.gsCaptured and fine.dead == 0, "Gefangen!; an unhurt, steady one fights on")
    G.SPOILS.captureWounded = false
    local lying2 = american(300, 300); lying2.health = 6
    player.deployedTroops = { lying2, mine(320, 300) }
    love.update(0.1)
    check(not lying2.gsCaptured, "(the rule can be turned off: G.SPOILS.captureWounded)")
    G.SPOILS.captureWounded = true
    -- a Feldgendarm reaches twice as far (100 px): 80 px off is his, not a rifleman's
    local fled, fled2 = american(300, 300), american(900, 300)
    fled.gsRout, fled2.gsRout = 1, 1
    local mp = mine(380, 300); mp.gsGroup = "feld"
    player.deployedTroops = { fled, fled2, mp, mine(980, 300) }
    love.update(0.1)
    check(fled.gsCaptured and not fled2.gsCaptured, "a Feldgendarm takes him at 80 px; a rifleman doesn't")

    -- the Volkssturm take nobody, broken, wounded or the intelligence officer; a soldier beside them does
    local broke, bled, spy = american(300, 300), american(600, 300), american(900, 300)
    broke.gsRout, bled.health, spy.gsIntel = 5, 6, true
    local men = { broke, bled, spy }
    for _, x in ipairs({ 300, 600, 900 }) do for k = 1, 3 do local v = mine(x + k * 5, 300) v.gsGroup = "volks" men[#men + 1] = v end end
    player.deployedTroops, player.tp, floaty = men, 0, {}
    love.update(0.1)
    love.update(0.1)
    check(not broke.gsCaptured and not bled.gsCaptured and not spy.gsCaptured and player.tp == 0, "nine Volkssturm take no prisoner, no TP")
    check(#floaty == 3 and floaty[1]:find("no soldier"), "they say why, once for each: " .. #floaty)
    men[#men + 1] = mine(320, 300)
    love.update(0.1)
    check(broke.gsCaptured and not bled.gsCaptured and player.tp == 2, "a Wehrmacht man among them does")

    -- co-op: 2 for the player whose man took him, 1 for each teammate; the intelligence officer 5 and 2; a crate is the finder's
    local paid = {}
    mnbCoop = { squad = { ownerOf = function(d) return d.coopOwner end },
        wallet = { active = function() return true end, giveOne = function(...) paid[#paid + 1] = { ... } return true end } }
    G.INTEL = { tp = 5 }
    for _, spyToo in ipairs({ false, true }) do
        local a, his = american(300, 300), mine(320, 300)
        a.gsRout, a.gsIntel, his.coopOwner = 5, spyToo or nil, 2
        player.deployedTroops, player.tp = { a, his }, 0
        love.update(0.1)
    end
    applyLoot({ coopOwner = 3, x = 0, y = 0 }, "Beute")
    check(#paid == 3 and table.concat(paid[1], " ") == "2 2 1" and table.concat(paid[2], " ") == "2 5 2", "the captor's player gets 2, the others 1; the spy 5 and 2")
    check(paid[3][1] == 3 and paid[3][2] == 1 and paid[3][3] == nil and player.tp == 0, "a crate: 1, for the finder alone")
    mnbCoop, G.INTEL = nil, nil

    -- vehicles take no prisoners (the 251 did for a day: it pulled the spawn into the enemy)
    local r1 = american(1000, 300); r1.gsRout = 5
    player.deployedTroops = { r1 }
    player.deployedVehicles = { { tag = "halfTrack", faction = "allied", dead = 0, health = 300, driver = 1, x = 1000, y = 290 } }
    love.update(0.1)
    check(not r1.gsCaptured, "a routing American by your 251: no prisoner")
    player.deployedVehicles = {}

    -- not on the US side, not in trench mode
    for _, case in ipairs({ { "us", 0 }, { "german", 8 } }) do
        player.gsSide, player.mnb2SubGame, player.lootables = case[1], case[2], {}
        local r = american(300, 300); r.gsRout = 1
        player.deployedTroops = { r, mine(310, 300) }
        love.update(0.1)
        roll = 1
        death(american(500, 300))
        check(not r.gsCaptured and #player.lootables == 0, "nothing on side " .. case[1] .. ", sub game " .. case[2])
    end

    print(ok and "spoils: all checks pass" or "spoils: FAILED")
    love.event.quit(ok and 0 or 1)
end
