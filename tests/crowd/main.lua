-- germanSide: what the Americans see (bigger waves and their support, commandos, Rangers):  lovec tests/crowd
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    -- queued results for the rolls that decide things (d100, d3000, d2, d10); empty: the top
    -- of the roll. Positions (d500, d720...) always roll their top.
    local rolls = {}
    local DECIDES = { [100] = true, [3000] = true, [2] = true, [10] = true }
    function randNbr(n)
        local r = DECIDES[n] and table.remove(rolls, 1)
        return r and math.min(n, r) or n
    end
    local seen = 0
    function squadSizer() return seen end
    function alliedFrontLine() return 1000 end
    function weaponCreator(w, tag) w.tag = tag; w.class = (tag == "bar") and "lmg" or "rifle" end
    function buffer(d, kind) d.buff[#d.buff + 1] = { buffType = kind, buffTimer = 30 } end
    local said = {}
    function anounceStuff(text) said[#said + 1] = text end
    local calls = {}
    local function counter(name) return function() calls[name] = (calls[name] or 0) + 1 end end
    germanArtyPrefire, alliedWPPrefire, preAirBurst = counter("arty"), counter("wp"), counter("airburst")
    spawnOpel, spawnPanzer = counter("opel"), counter("panzer")
    function spawnAxisTroops(x, y)
        table.insert(player.deployedTroops, { faction = "axis", tag = "axis", dead = 0, health = 150, maxHealth = 150,
            skill = 31, morale = 10, maxMorale = 100, x = x, y = y, frags = 0, buff = {}, weapon = { tag = "springfield", class = "rifle" } })
    end
    local waves = 0
    function spawnMNB2Wave() waves = waves + 1 end
    local dropped
    function dropLoot(dude) dropped = dude.frags end
    function love.update() return "updated" end
    local combined = 0
    function spawnCombinedForce() combined = combined + 1 end
    germanSide = { active = function() return player.gameType == 1 and player.gsSide == "german" end }
    assert(loadfile(BASE .. "script_crowd.lua"))()
    local G = germanSide

    player = { gameType = 1, gsSide = "german", mnb2SubGame = 0, currentWave = 30, deployedTroops = {}, delayedAction = {},
        noEnemyTanks = 0 }

    -- the count: every man of yours alive, under a cam net or not; no vehicles, no Americans
    player.deployedTroops = {
        { faction = "allied", playerControlled = 1, health = 50, x = 100, y = 100 },
        { faction = "allied", playerControlled = 1, health = 50, x = 400, y = 400 }, -- under the net
        { faction = "allied", playerControlled = 1, health = 0, x = 500, y = 500 },  -- dead
        { faction = "axis", playerControlled = 0, health = 150, x = 900, y = 100 },
    }
    player.deployedVehicles = { { faction = "allied", health = 200, driver = 1, gunner = 1, x = 300, y = 300 } }
    player.buildings = { { name = "camNet", x = 410, y = 400 } }
    check(G.seenMen() == 2, "your men count under a cam net too, vehicles don't: " .. G.seenMen())
    player.buildings, player.deployedVehicles, player.deployedTroops = nil, nil, {}
    G.seenMen = function() return seen end -- (the rest of the test sets the count by hand)

    -- 1. bigger waves
    check(G.extraForCrowd(12) == 0 and G.extraForCrowd(13) == 1 and G.extraForCrowd(20) == 3
        and G.extraForCrowd(35) == 8 and G.extraForCrowd(50) == 13 and G.extraForCrowd(72) == 20 and G.extraForCrowd(200) == 20,
        "one more American per 3 of your men above 12, at most 20")
    heavyMortars, stukaStrafe = counter("mortars"), counter("ground")
    local ours = { faction = "allied", playerControlled = 1, dead = 0, health = 50, x = 900, y = 300 }
    player.deployedTroops = { ours }
    seen = 20
    spawnMNB2Wave()
    check(waves == 1 and #player.deployedTroops == 4 and player.deployedTroops[2].x == 2500, "a wave with 20 of yours seen: +3, at the wave's line")
    local bro = player.deployedTroops[2]
    check(bro.gsCrowd and bro.morale == 100 and bro.gsEliteRolled,
        "the crowd's men: the Big Red One, full morale, no elite roll on top")
    -- the calls: one per 8 above 12; the weighted pick (its roll at the top: the last, the ground attack)
    check(calls.ground == 1 and #said == 1 and said[1]:find("ground attack"), "20 seen: one American call, named: " .. tostring(said[1]))
    check(calls.wp == nil, "never white phosphorus")
    seen, player.deployedTroops, said, calls = 10, { ours }, {}, {}
    spawnMNB2Wave()
    check(#player.deployedTroops == 1 and #said == 0 and next(calls) == nil, "10 seen: no one extra, no call")

    -- 2. support with the wave: no rolls between waves, nothing at all from the update
    seen = 200
    rolls = { 1 }
    check(love.update(1) == "updated", "the update returns the game's result")
    check(next(calls) == nil and #said == 0 and #player.deployedTroops == 1, "a huge crowd: nothing between waves")
    local done = G.waveSupport(30)
    check(done.vehicle == 0 and done.commandos == 0 and #done.calls == 2, "30 seen: two calls, no commandos, no vehicle")
    calls = {}
    done = G.waveSupport(500)
    check(#done.calls == 3 and calls.ground == 3 and calls.wp == nil, "500 seen: at most 3 calls a wave")
    -- every kind can come (the pick's roll set by hand), each aimed at your man
    local kinds = {}
    local realRoll = randNbr
    for roll = 1, 12 do
        function randNbr(n) if n == 12 then return roll end return n end
        kinds[G.pickCall()[1]] = true
    end
    randNbr = realRoll
    check(kinds["artillery"] and kinds["heavy mortars"] and kinds["an airburst"] and kinds["a strafing run"] and kinds["a ground attack"],
        "artillery, heavy mortars, an airburst, a strafing run, a ground attack")
    player.delayedAction = {}
    G.CROWD_CALLS[4][3](900, 300)
    check(player.delayedAction[2].action == "axisStrafe" and player.delayedAction[2].arg1 == 1200, "the strafing run: the enemy's plane, over him")
    -- a man under a cam net isn't seen: nothing to aim at
    player.buildings = { { name = "camNet", x = 920, y = 310 } }
    calls, said = {}, {}
    done = G.waveSupport(100)
    check(#done.calls == 0 and #said == 0, "your only man under a cam net: no call")
    player.buildings = nil
    -- the calls aim where your men in the open stand thickest; a net hides the thickest bunch
    local lone = { faction = "allied", playerControlled = 1, dead = 0, health = 50, x = 2000, y = 600 }
    local bunch = {}
    for k = 1, 4 do bunch[k] = { faction = "allied", playerControlled = 1, dead = 0, health = 50, x = 900 + k * 20, y = 200 } end
    player.deployedTroops = { lone, bunch[1], bunch[2], bunch[3], bunch[4] }
    local picks = {}
    for _ = 1, 20 do local t = G.crowdTarget(); picks[t] = true end
    check(not picks[lone] and next(picks) ~= nil, "the calls go to the bunch of 4, never the lone man")
    player.buildings = { { name = "camNet", x = 950, y = 200 } }
    check(G.crowdTarget() == lone, "the bunch under a cam net: the lone man in the open")
    player.buildings = nil
    player.forest = { { type = 6, x = 2000, y = 600, radius = 28 } }
    check(G.crowdTarget() ~= lone, "the lone man inside a bush is hidden too: the bunch again")
    player.buildings = { { name = "camNet", x = 950, y = 200 } }
    check(G.crowdTarget() == nil, "the bunch under the net, the lone man in the bush: no call")
    player.buildings, player.forest, player.deployedTroops = nil, nil, { ours }
    -- commandos every 2nd wave from 35 men; a vehicle every 3rd wave from 45
    player.gsCrowdCommandos, player.gsCrowdVehicle, player.deployedTroops, calls = nil, nil, {}, {}
    player.currentWave = 40
    rolls = { 1 }
    done = G.waveSupport(50)
    check(done.commandos == 4 and done.vehicle == 1 and calls.opel == 1, "50 seen: a team of 4 commandos, a vehicle")
    local c = player.deployedTroops[1]
    player.currentWave = 41
    done = G.waveSupport(50)
    check(done.commandos == 0 and done.vehicle == 0, "the next wave: no commandos or vehicle")
    player.currentWave = 42
    done = G.waveSupport(50)
    check(done.commandos == 3 + 1 and done.vehicle == 0, "2 waves on: commandos again, still no vehicle")
    player.currentWave = 43
    done = G.waveSupport(50)
    check(done.vehicle == 1, "3 waves on: a vehicle")
    player.currentWave, player.noEnemyTanks = 46, 1
    done = G.waveSupport(50)
    check(done.vehicle == 0, "no vehicle under the no-tanks directive")
    player.noEnemyTanks = 0
    player.currentWave = 60
    done = G.waveSupport(40)
    check(done.commandos == 3 and done.vehicle == 0, "40 seen: a team of 3, no vehicle below 45")
    -- the game's crowd control (Combined Force) is off on this side
    spawnCombinedForce()
    check(combined == 0, "no Combined Force on the German side")
    player.gsSide = "us"
    spawnCombinedForce()
    check(combined == 1, "the US side keeps it")
    player.gsSide = "german"

    -- 3. commandos
    check(c.gsUsCommando and c.gsNoBreak and c.health == 210 and c.skill == 43 and c.morale == 100 and c.frags == 9999
        and c.pinResist == 75, "a commando: +60 health, +12 skill, full morale, endless grenades, hard to pin, never breaks")
    check(c.weapon.tag == "tommy" or c.weapon.tag == "m3", "with a Thompson or an M3: " .. c.weapon.tag)
    dropLoot(c)
    check(dropped == 0, "his grenades don't drop as 9999 loot when he dies")

    -- 4. Rangers
    local r = { faction = "axis", tag = "ss", dead = 0, buff = {}, weapon = { tag = "m2CarbineA1", class = "rifle" } }
    local mgRanger = { faction = "axis", tag = "ss", dead = 0, buff = {}, weapon = { tag = "m1919", class = "lmg" } }
    local yank = { faction = "axis", tag = "axis", dead = 0, buff = {}, weapon = { tag = "springfield", class = "rifle" } }
    player.deployedTroops, seen = { r, mgRanger, yank }, 0
    rolls = { 1 }
    love.update(0.1)
    check(r.gsRanger and r.buff[1].buffType == "hold fast" and r.buff[1].buffTimer == 999, "a Ranger: hold fast for good")
    check(r.weapon.tag == "m1", "mostly the Garand (a roll of 1)")
    check(mgRanger.weapon.tag == "m1919", "a Ranger machine gunner keeps his MG")
    check(not yank.gsRanger and #yank.buff == 0, "a plain rifleman is no Ranger")
    r.weapon.tag = "tommy"
    love.update(0.1)
    check(r.weapon.tag == "tommy" and #r.buff == 1, "made once")

    -- 5. a rifleman's elite: one roll each, 1 in 200
    local rolled = {}
    local realRoll = randNbr
    function randNbr(n) rolled[#rolled + 1] = n; return n == 200 and 1 or 1 end
    local lucky = { faction = "axis", tag = "axis", dead = 0, health = 150, maxHealth = 150, skill = 31, morale = 10,
        maxMorale = 100, buff = {}, weapon = { tag = "springfield", class = "rifle" } }
    local officer = { faction = "axis", tag = "officer", dead = 0, buff = {}, weapon = { tag = "m3", class = "smg" } }
    local stoss = { faction = "axis", tag = "axis", dead = 0, buff = {}, modularVariant = "stoss", weapon = { tag = "m3" } }
    player.deployedTroops = { lucky, officer, stoss }
    love.update(0.1)
    check(rolled[1] == 200, "the roll is 1 in 200")
    check(lucky.gsEliteKit == "us29th" and lucky.gsNoBreak and lucky.health == 195 and lucky.skill == 41
        and lucky.morale == 55, "a 1: the 29th's elite, the SS numbers on top, never breaks")
    check(lucky.gsRanger and lucky.buff[1].buffType == "hold fast" and lucky.weapon.tag == "m1", "and fights as a Ranger")
    check(not officer.gsEliteRolled and not stoss.gsEliteRolled, "officers and other mods' units don't roll")
    local count = #rolled
    love.update(0.1)
    check(#rolled == count, "each man rolls once")
    function randNbr(n) return n end
    local unlucky = { faction = "axis", tag = "axis", dead = 0, buff = {}, weapon = { tag = "springfield", class = "rifle" } }
    player.deployedTroops = { unlucky }
    love.update(0.1)
    check(unlucky.gsEliteRolled and not unlucky.gsEliteKit, "anything but a 1: a plain rifleman")
    randNbr = realRoll

    -- 6. the bazooka men: reloaded 10 s after a shot, not while firing
    local zook = { faction = "axis", tag = "axis", dead = 0, state = "idle", shrek = 1, shrekShot = 0, buff = {},
        gsEliteRolled = true, weapon = { tag = "springfield" } }
    player.deployedTroops = { zook }
    for _ = 1, 9 do love.update(1) end
    check(zook.shrekShot == 0, "9 s after his shot: still empty")
    love.update(1)
    check(zook.shrekShot == 1, "10 s: a rocket in again")
    zook.shrekShot, zook.state, zook.gsZookReload = 0, "bazooka2", 0
    for _ = 1, 20 do love.update(1) end
    check(zook.shrekShot == 0, "not reloaded while still firing")

    -- co-op Classic (mnb_coop): the team may field twice the crowd, so it counts as one share
    seen = 30
    check(G.crowdScale() == 1 and G.crowd() == 30, "no co-op: 30 seen count as 30")
    mnbCoop = { coopClassicRules = function() return true end }
    function coopSizeLimit() return 12 end
    check(G.crowdScale() == 2 and G.crowd() == 15, "co-op Classic (size limit 12): 30 seen count as 15")
    check(G.extraForCrowd(G.crowd()) == 1, "so the team's 30 men bring 1 more American a wave, not 6")
    mnbCoop.coopClassicRules = function() return false end
    check(G.crowdScale() == 1, "co-op mod on, but not a co-op Classic battle: no scaling")
    mnbCoop, coopSizeLimit = nil, nil

    -- not on the US side, not in trench mode
    for _, case in ipairs({ { "us", 0 }, { "german", 8 } }) do
        player.gsSide, player.mnb2SubGame, player.deployedTroops = case[1], case[2], {}
        seen = 50
        spawnMNB2Wave()
        check(#player.deployedTroops == 0, "no extra men on side " .. case[1] .. ", sub game " .. case[2])
    end

    print(ok and "crowd: all checks pass" or "crowd: FAILED")
    love.event.quit(ok and 0 or 1)
end
