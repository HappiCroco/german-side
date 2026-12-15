-- =========================================================
-- germanSide: the numbers reversed (step 13b)
-- On the German side the two armies swap the game's numbers, not only their looks:
--   your men get the German soldier's (vanilla Classic: 50 health, skill 6, morale 50):
--     health x0.5 and skill x0.48 of what the game gives them (the game's rifleman, about
--     31, becomes about 15: the Wehrmacht's level, owner 2026-12-14; it was x0.3, about 9,
--     until then), so a medic stays below a rifleman and a commando above; each group then
--     has its own level (script_reinforcements.lua skillAt); morale +20 (30 becomes 50);
--   the attackers get your soldiers' (100 health, skill 20 + an exploding d10, morale
--     30): +50 health, skill 6 swapped for that roll, morale -20. The game's wave bonus
--     (skillCreep: more health, morale and aim each wave) still comes on top, and their
--     specials (SS, paratroopers, Volkssturm...) still change these numbers after.
-- and the 6-man rule (sizeControl: punishment waves when more than 6 of your units
-- are seen) is off: a German squad is many weak men. (Since 2026-12-14 a crowd has its own
-- answer, scaled for this side: script_crowd.lua.)
-- Not in trench mode (mnb2SubGame 8), which has its own numbers for both sides.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.REVERSE = {
    ownHealth = 0.5, ownSkill = 0.48, ownMorale = 20,
    enemyHealth = 50, enemySkillBase = 20, enemyMorale = -20,
}

local function on()
    return G.active and G.active() and player.mnb2SubGame ~= 8
end

-- The game's roll for a new soldier's skill (mnb2CallReinfButton): 20, then d10s
-- while a second d10 shows 5 or less.
function G.alliedSkillRoll()
    local skill, dice = G.REVERSE.enemySkillBase, 5
    while dice <= 5 do
        skill = skill + randNbr(10)
        dice = randNbr(10)
    end
    return skill
end

-- One of your men to German numbers, once (dude.gsReversed rides in the save).
function G.reverseOwn(d)
    if d.gsReversed then return end
    d.gsReversed = true
    local R = G.REVERSE
    if type(d.maxHealth) == "number" then d.maxHealth = math.max(1, math.floor(d.maxHealth * R.ownHealth + 0.5)) end
    if type(d.health) == "number" and d.health > 0 then
        d.health = math.max(1, math.floor(d.health * R.ownHealth + 0.5))
    end
    if type(d.skill) == "number" then d.skill = math.max(1, math.floor(d.skill * R.ownSkill + 0.5)) end
    if type(d.morale) == "number" then d.morale = math.min(d.maxMorale or 100, d.morale + R.ownMorale) end
end

-- A new attacker to your soldiers' numbers, right as spawnAxisTroops makes him.
function G.reverseEnemy(d)
    if d.gsReversed or d.faction ~= "axis" or not (type(d.health) == "number" and d.health > 0) then return end
    d.gsReversed = true
    local R = G.REVERSE
    d.maxHealth = (d.maxHealth or d.health) + R.enemyHealth
    d.health = d.health + R.enemyHealth
    if type(d.skill) == "number" then d.skill = d.skill - 6 + G.alliedSkillRoll() end
    if type(d.morale) == "number" then d.morale = math.max(1, d.morale + R.enemyMorale) end
end

local vanillaSpawnAxisTroops = spawnAxisTroops
function spawnAxisTroops(...)
    local troops = type(player) == "table" and player.deployedTroops
    local before = type(troops) == "table" and #troops or 0
    local results = { vanillaSpawnAxisTroops(...) }
    if on() and type(player.deployedTroops) == "table" then
        for i = before + 1, #player.deployedTroops do G.reverseEnemy(player.deployedTroops[i]) end
    end
    return unpack(results)
end

-- Your men: every way the game and the mods add one (reinforcement buttons, the
-- starting squad, paradrops, the Sarge...) sets his numbers after making him, so
-- they are turned each frame, once.
function G.reverseSquad()
    if not on() or type(player.deployedTroops) ~= "table" then return end
    for _, d in ipairs(player.deployedTroops) do
        if not d.gsReversed and d.faction == "allied" and d.playerControlled == 1 then G.reverseOwn(d) end
    end
end

local vanillaUpdate = love.update
function love.update(...)
    local results = { vanillaUpdate(...) }
    G.reverseSquad()
    return unpack(results)
end

-- The 6-man rule.
function G.noSizeControl() return on() end

local vanillaSizeControl = sizeControl
function sizeControl(...)
    if G.noSizeControl() then return end
    return vanillaSizeControl(...)
end
