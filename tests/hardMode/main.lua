-- germanSide reversed numbers and the 6-man rule:  lovec germanSide/tests/hardMode
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    function randNbr(n) return math.random(n) end
    -- spawnAxisTroops, cut down to the numbers it sets in Classic (ai.lua ~2600)
    function spawnAxisTroops(x, y, spec)
        local d = { faction = "axis", playerControlled = 0, maxHealth = 54, health = 54, skill = 6, morale = 53, maxMorale = 100 }
        if spec == "dead" then d.health = 0 end
        table.insert(player.deployedTroops, d)
    end
    local punished = 0
    function sizeControl() punished = punished + 1 end
    function love.update() end
    germanSide = { active = function() return player.gameType == 1 and player.gsSide == "german" end }
    assert(loadfile(BASE .. "script_hardMode.lua"))()
    local G = germanSide

    local function squad()
        return {
            { faction = "allied", playerControlled = 1, spec = "rifle", maxHealth = 100, health = 100, skill = 31, morale = 30, maxMorale = 100 },
            { faction = "allied", playerControlled = 1, spec = "medic", maxHealth = 100, health = 100, skill = 15, morale = 30, maxMorale = 100 },
            { faction = "allied", playerControlled = 1, spec = "commando", maxHealth = 120, health = 120, skill = 40, morale = 60, maxMorale = 100 },
            { faction = "allied", playerControlled = 0, spec = "", maxHealth = 75, health = 75, skill = 15, morale = 35 },
        }
    end

    -- the German side
    player = { gameType = 1, gsSide = "german", mnb2SubGame = 0, deployedTroops = squad() }
    love.update(0.1)
    local rifle, medic, cdo, npc = unpack(player.deployedTroops)
    check(rifle.maxHealth == 50 and rifle.health == 50 and rifle.skill >= 12 and rifle.skill <= 18 and rifle.morale == 50,
        "your rifleman: 50 health, skill 12-18 (the Wehrmacht's), morale 50: " .. rifle.skill)
    check(medic.skill >= 6 and medic.skill <= 9, "your medic shoots at half: " .. medic.skill)
    check(cdo.maxHealth == 60 and cdo.skill >= 17 and cdo.skill <= 23 and cdo.morale == 80, "your commando: +5")
    check(npc.maxHealth == 75 and npc.skill == 15, "soldiers you don't control keep their numbers")
    local skillNow = rifle.skill
    love.update(0.1)
    check(rifle.maxHealth == 50 and rifle.skill == skillNow, "turned once, not every frame")
    -- a plain number: every value of the range comes, nothing outside it
    local seen, outside = {}, 0
    for _ = 1, 3000 do
        local s = G.rollSkill(nil, "rifle")
        seen[s] = true
        if s < 12 or s > 18 then outside = outside + 1 end
    end
    local all = true
    for s = 12, 18 do all = all and seen[s] == true end
    check(outside == 0 and all, "the plain German's skill: 12 to 18, every one of them, nothing else")
    local officerMin, officerMax = 99, 0
    for _ = 1, 3000 do
        local s = G.rollSkill({ 22, 28 }, "officer")
        officerMin, officerMax = math.min(officerMin, s), math.max(officerMax, s)
    end
    check(officerMin == 27 and officerMax == 33, "an SS officer: the SS's 22-28, +5")

    spawnAxisTroops(1000, 300, "")
    local gi = player.deployedTroops[#player.deployedTroops]
    check(gi.maxHealth == 104 and gi.health == 104 and gi.skill >= 21 and gi.morale == 33,
        "an attacker: +50 health, the US skill roll, morale -20")
    spawnAxisTroops(1000, 300, "dead")
    check(player.deployedTroops[#player.deployedTroops].skill == 6, "a corpse spawned as scenery is left alone")
    local total, n = 0, 2000
    for _ = 1, n do total = total + G.alliedSkillRoll() end
    check(total / n > 28 and total / n < 34, "the US skill roll averages about 31: " .. total / n)

    sizeControl()
    check(punished == 0, "no 6-man rule on the German side")

    -- trench mode keeps its own numbers
    player = { gameType = 1, gsSide = "german", mnb2SubGame = 8, deployedTroops = squad() }
    love.update(0.1)
    spawnAxisTroops(1000, 300, "")
    check(player.deployedTroops[1].skill == 31 and player.deployedTroops[5].skill == 6, "trench mode untouched")

    -- the US side is the game as it is
    player = { gameType = 1, gsSide = "us", mnb2SubGame = 0, deployedTroops = squad() }
    love.update(0.1)
    spawnAxisTroops(1000, 300, "")
    check(player.deployedTroops[1].skill == 31 and player.deployedTroops[5].maxHealth == 54, "US side untouched")
    sizeControl()
    check(punished == 1, "the 6-man rule on the US side")

    print(ok and "hardMode: all checks pass" or "hardMode: FAILED")
    love.event.quit(ok and 0 or 1)
end
