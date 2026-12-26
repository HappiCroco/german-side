-- germanSide morale, flipped:  lovec germanSide/tests/morale
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    function randNbr(n) return n end -- the top of every roll, so the numbers are exact
    function distanceCheck2(a, b) return math.abs(a.x - b.x) + math.abs(a.y - b.y) end
    function stepScale() return 1 end
    local played = 0
    for i = 1, 13 do _G["panic" .. i] = { clone = function() return { play = function() played = played + 1 end } end } end
    local vanillaHits = 0
    function moraleHit(dude, hit) if dude.faction == "allied" then dude.morale = dude.morale - hit; vanillaHits = vanillaHits + 1 end end
    function demoralizeTroops(dude, range, hit)
        for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" then d.morale = d.morale - hit end end
    end
    function death(dude) if dude.health <= 0 and dude.dead == 0 then dude.dead = 1 end end
    function convertedId(id) for i, d in ipairs(player.deployedTroops) do if d.id == id then return i end end return -99 end
    function soldierMissed() end
    function love.update() end
    function soldierHit(_, arg2) local d = player.deployedTroops[convertedId(arg2)]; d.health = d.health - 30 end
    germanSide = { active = function() return player.gameType == 1 and player.gsSide == "german" end }
    assert(loadfile(BASE .. "script_morale.lua"))()
    local G = germanSide

    -- the panic line as qm.toml patches it into soldierAI
    local toml = assert(io.open(BASE .. "qm.toml")):read("*a")
    local cond = toml:match('id = "germanSide%-whoPanics".-payload = \'(.-)\'\n')
    check(cond, "the whoPanics patch is in qm.toml")
    local panicLine = assert(loadstring("return function(soldier) " .. cond .. " return true end return false end"))()

    local function man(id, faction, x)
        return { id = id, faction = faction, playerControlled = faction == "allied" and 1 or 0, x = x, y = 300,
            morale = 30, health = 50, dead = 0, xp = 20, retreating = 0, momentum = 50, weapon = { class = "" } }
    end
    player = { gameType = 1, gsSide = "german", mnb2SubGame = 0, deployedTroops = {} }
    local yours, mg = man(1, "allied", 1000), man(2, "allied", 1000)
    mg.weapon.class = "lmg"
    local yank, buddy, far = man(3, "axis", 2000), man(4, "axis", 2100), man(5, "axis", 5000)
    player.deployedTroops = { yours, mg, yank, buddy, far }

    yours.morale, yank.morale = 0, 0
    check(not panicLine(yours), "German side: your man at morale 0 doesn't panic")
    check(panicLine(yank), "German side: an attacker at morale 0 panics")
    yank.morale = 30

    moraleHit(yours, 5)
    check(yours.morale == 0, "your man's morale never goes below 0")
    yours.morale = 30
    moraleHit(yours, 5)
    check(yours.morale == 25 and vanillaHits == 0, "fire takes your men's morale too")
    local gun = man(30, "axis", 2000); gun.weapon.class = "lmg"
    table.insert(player.deployedTroops, gun)
    soldierMissed(30, 1)
    check(yours.morale == 24, "an American machine gun's miss costs 1 more than the game's")
    table.remove(player.deployedTroops)
    yours.morale = 25 -- (the game giving a point back)
    love.update(1)
    check(yours.morale == 24, "no morale back while he is shaken")
    love.update(4)
    yours.morale = 25
    love.update(1)
    check(yours.morale == 25 and yours.gsShaken == nil, "it comes back 4 s after the last near miss")
    yours.morale = 0
    moraleHit(yank, 5)
    check(yank.morale == 25, "fire takes the attackers' morale")
    soldierMissed(1, 3)
    check(yank.morale == 23, "a miss of yours costs him 2")
    soldierMissed(2, 3)
    check(yank.morale == 19, "a machine gun's miss costs 4")
    soldierHit(1, 3)
    check(yank.health == 20 and yank.morale == 4, "a 30-damage wound costs up to 15")
    demoralizeTroops(yours, 350, 30)
    check(mg.morale == 30, "your dead don't shake your men")
    buddy.health = 0
    death(buddy)
    check(yank.morale == 4 - 25 and far.morale == 30, "a buddy dying near him costs 15 + half his XP; not far away")

    -- he breaks: the game's panic block sets retreating, then ours makes him rout
    local near = man(6, "axis", 2150)
    table.insert(player.deployedTroops, near)
    yank.speed, yank.retreating = 50, 10
    G.enemyBreaks(yank)
    check(yank.gsRout == 15 and yank.gsRoutX == 2000 + 1500 + 1000 and yank.speed == 80 and played == 1,
        "he routs 1500-2500 px back, faster, crying out")
    check(near.morale == 30 and far.morale == 30, "each man breaks on his own: the man beside him is not shaken")
    yank.morale = 0
    check(not panicLine(yank), "a man already routing doesn't panic a second time")
    moraleHit(yank, 5)
    check(yank.morale == 0, "nor lose more morale while he runs")
    yank.targetx, yank.pinned, yank.temporaryStop = 1000, 1, 2 -- the German AI deciding something else
    love.update(1)
    check(yank.targetx == 4500 and yank.pinned == 0 and yank.temporaryStop == 0 and yank.gsRout == 14,
        "every frame he is sent back again, never pinned on the way")
    yank.x = 4480
    love.update(1)
    check(yank.gsRout == nil and yank.speed == 50 and yank.momentum == -60, "at the back: his pace again, he keeps to cover")
    near.speed, near.retreating = 50, 10
    G.enemyBreaks(near)
    love.update(16)
    check(near.gsRout == nil and near.speed == 50, "a rout ends after its time too")
    yours.retreating = 10
    local tx = yours.targetx
    G.enemyBreaks(yours)
    check(yours.targetx == tx and not yours.gsRout, "never sends your men back")

    -- co-op defense (mnb_coop): an American on the west side (coopSide "L") routs west
    mnbCoop = { defense = { LEFT_EDGE = 200 } }
    local west = man(20, "axis", 3000)
    west.coopSide, west.speed, west.retreating = "L", 50, 10
    player.deployedTroops = { west }
    G.enemyBreaks(west)
    check(west.gsRoutX == 3000 - 2500 and west.gsRout == 15, "a west-side American routs west, 1500-2500 px")
    love.update(1)
    check(west.targetx == 500, "and is sent west every frame")
    west.x = 520
    love.update(1)
    check(west.gsRout == nil, "his rout ends when he gets there")
    local edge = man(21, "axis", 900)
    edge.coopSide, edge.speed, edge.retreating = "L", 50, 10
    G.enemyBreaks(edge)
    check(edge.gsRoutX == 200, "never past the defense's west edge")
    mnbCoop = nil
    player.deployedTroops = { yours, mg, yank, buddy, far }

    -- fear by who is shooting: Volkssturm half, SS 1.5x (rounded, at least 1)
    local target = man(7, "axis", 2000)
    local volks, ss = man(8, "allied", 1000), man(9, "allied", 1000)
    volks.gsGroup, ss.gsGroup = "volks", "ss"
    player.deployedTroops = { target, volks, ss }
    soldierMissed(8, 7)
    check(target.morale == 29, "a Volkssturm miss costs 1, not 2")
    soldierMissed(9, 7)
    check(target.morale == 26, "an SS miss costs 3")
    ss.weapon.class = "lmg"
    soldierMissed(9, 7)
    check(target.morale == 20, "an SS machine gun's miss costs 6")

    -- commandos and Rangers never break
    local commando, ranger = man(10, "axis", 2000), man(11, "axis", 2000)
    commando.gsNoBreak, ranger.tag = true, "ss"
    commando.morale, ranger.morale = 0, 0
    check(not panicLine(commando) and not panicLine(ranger), "a commando or a Ranger at morale 0 doesn't break")
    moraleHit(ranger, 5)
    check(ranger.morale == -5, "but they still lose morale (easier to pin)")

    -- the officer's charge: two broken men near him -> everyone near gets 50 morale, stops running, pushes
    local shouts = {}
    function floatyText(who, text) shouts[#shouts + 1] = text end
    local rallied = 0
    for i = 1, 10 do _G["rally" .. i] = { clone = function() return { play = function() rallied = rallied + 1 end, setVolume = function() end } end } end
    local officer = man(12, "axis", 3000); officer.tag = "officer"
    local r1, r2, steady, faraway = man(13, "axis", 3100), man(14, "axis", 3200), man(15, "axis", 3050), man(16, "axis", 4000)
    r1.morale, r1.speed, r1.retreating = 0, 50, 10
    G.enemyBreaks(r1)
    r2.gsBroken, r2.momentum, r2.morale = true, -40, 5
    faraway.morale, faraway.speed, faraway.retreating = 0, 50, 10
    G.enemyBreaks(faraway)
    player.deployedTroops = { officer, r1, r2, steady, faraway }
    love.update(0.1)
    check(r1.gsRout == nil and r1.speed == 50 and r1.morale == 50 and r1.momentum == 60, "the routing man stops, 50 morale, pushes")
    check(r2.gsBroken == nil and r2.morale == 55 and r2.momentum == 60, "the man in cover too")
    check(steady.morale == 80, "a steady man near him gets it as well")
    check(faraway.gsRout ~= nil, "not one out of reach")
    check(rallied == 1 and shouts[#shouts]:find("Hold the line"), "the US rally voice and a shout, so you hear it")
    r1.morale, r1.speed, r1.retreating = 0, 50, 10
    G.enemyBreaks(r1)
    r2.gsBroken, r2.momentum = true, -40
    love.update(1)
    check(rallied == 1 and r1.gsRout ~= nil, "then he waits before charging again")
    love.update(60) -- (r1's rout runs out meanwhile)
    r1.morale, r1.speed, r1.retreating = 0, 50, 10
    G.enemyBreaks(r1)
    love.update(1)
    check(rallied == 2 and r1.gsRout == nil, "after the wait he can charge again")
    local lone = man(17, "axis", 3000); lone.tag = "officer"
    local one = man(18, "axis", 3100)
    one.morale, one.speed, one.retreating = 0, 50, 10
    G.enemyBreaks(one)
    player.deployedTroops = { lone, one }
    love.update(1)
    check(one.gsRout ~= nil and rallied == 2, "one broken man is not enough")

    -- the US side and trench mode keep the game's rules
    player.deployedTroops = { yours, mg, yank, buddy, far }
    player.gsSide = "us"
    yours.morale, yank.morale = 0, 0
    check(panicLine(yours) and not panicLine(yank), "US side: the game's rule")
    moraleHit(yours, 1)
    check(vanillaHits == 1, "US side: the game's morale hit")
    player.gsSide, player.mnb2SubGame = "german", 8
    check(panicLine(yours) and panicLine(yank), "trench mode: the game's rule (both sides panic there)")

    print(ok and "morale: all checks pass" or "morale: FAILED")
    love.event.quit(ok and 0 or 1)
end
