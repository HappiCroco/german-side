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
    check(yours.morale == 0 and vanillaHits == 0, "fire doesn't take your men's morale")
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

    -- the US side and trench mode keep the game's rules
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
