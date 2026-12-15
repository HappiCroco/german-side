-- germanSide: what the Americans see (bigger waves, fire missions, commandos, Rangers):  lovec tests/crowd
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
    germanSide = { active = function() return player.gameType == 1 and player.gsSide == "german" end }
    assert(loadfile(BASE .. "script_crowd.lua"))()
    local G = germanSide

    player = { gameType = 1, gsSide = "german", mnb2SubGame = 0, currentWave = 30, deployedTroops = {}, delayedAction = {},
        noEnemyTanks = 0 }

    -- 1. bigger waves
    check(G.extraForCrowd(12) == 0 and G.extraForCrowd(13) == 1 and G.extraForCrowd(20) == 3
        and G.extraForCrowd(35) == 8 and G.extraForCrowd(50) == 12 and G.extraForCrowd(200) == 12,
        "one more American per 3 of your men above 12, at most 12")
    seen = 20
    spawnMNB2Wave()
    check(waves == 1 and #player.deployedTroops == 3 and player.deployedTroops[1].x == 2500, "a wave with 20 of yours seen: +3, at the wave's line")
    seen, player.deployedTroops = 10, {}
    spawnMNB2Wave()
    check(#player.deployedTroops == 0, "10 seen: no one extra")

    -- 2. fire missions: no rolls below 13 seen; the odds; at most one a minute
    seen = 12
    rolls = { 1 }
    check(love.update(1) == "updated", "the update returns the game's result")
    check(calls.arty == nil and #said == 0, "12 seen: never a fire mission")
    seen = 20
    rolls = { 14 } -- randNbr(3000) < 20 - 6 fails at 14
    love.update(1)
    check(#said == 0, "20 seen: the roll must be under 14 of 3000")
    rolls = { 13, 100, 100, 100, 100, 100 } -- the mission: no shell loops (100 never < 20), no strafe (100 > 20)
    love.update(1)
    check(#said == 1 and said[1]:find("fire mission"), "20 seen, a roll of 13: a fire mission")
    rolls = { 1 }
    love.update(1)
    check(#said == 1, "then none for a minute")
    -- what a mission brings, by crowd
    player.deployedTroops = {}
    -- 2 barrages, 1 WP, 1 airburst, no strafe, a vehicle (d100 1, d2 1: the halftrack), commandos
    rolls = { 1, 1, 100, 1, 100, 1, 100, 100, 1, 1, 1 }
    local done = G.fireMission(50)
    check(done.arty == 2 and done.wp == 1 and done.airburst == 1 and done.strafe == 0, "50 seen: two barrages, one WP, one airburst")
    check(done.vehicle == 1 and calls.opel == 1, "a vehicle from 30 seen")
    check(done.commandos == 4, "a team of 4 commandos from 50 seen")
    rolls = { 100, 100, 100, 100, 1, 1 }
    done = G.fireMission(25)
    check(done.vehicle == 0 and done.commandos == 0, "25 seen: no vehicle or commandos")
    rolls = { 61, 100, 100, 100 } -- the shell loops stop at the cap: 60 men
    done = G.fireMission(500)
    check(done.arty == 0, "500 seen counts as 60 for the shells (a roll of 61 stops the barrages)")

    -- 3. commandos
    local c = player.deployedTroops[1]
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
