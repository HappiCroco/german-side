-- =========================================================
-- germanSide: the numbers reversed (step 13b)
-- On the German side the two armies swap the game's numbers, not only their looks:
--   your men get the German soldier's (vanilla Classic: 50 health, skill 6, morale 50):
--     health x0.5 of what the game gives them; skill a plain roll, 12-18 for the plain German
--     (G.rollSkill below; since 2026-12-17), each group its own range; morale +20 (30 becomes 50);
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
    ownHealth = 0.5, ownMorale = 20,
    enemyHealth = 50, enemySkillBase = 20, enemyMorale = -20,
}

local function on()
    return G.active and G.active() and player.gameType == 1 and player.mnb2SubGame ~= 8
end

-- Your men's skill (owner, 2026-12-17: "a straightforward number"): not the game's exploding
-- dice scaled down (no top, so now and then a sharpshooter), but a plain roll between two
-- numbers. The plain German (the Wehrmacht) 12-18; each group has its own range
-- (script_reinforcements.lua G.GROUPS skill). The game's own Germans are skill 6 nearly all
-- (spawnAxisTroops ai.lua:2746; only the FJ +5, the SS +10, the Luftwaffe x0.85), so the
-- groups' differences are ours, kept so each group has a reason (owner, same day).
-- Jobs on top: the game's medic and crew shoot at half (mnb2.lua:4981, 4991), kept; its sniper
-- and commando roll an extra d10 (+5 here); the officer +5 (owner; the game's officer recruit
-- is -10 and its German officers get nothing).
G.PLAIN_SKILL = { 12, 18 }
G.JOB_SKILL = {
    medic = { x = 0.5 }, crew = { x = 0.5 },
    sniper = { add = 5 }, commando = { add = 5 }, officer = { add = 5 },
}

function G.rollSkill(range, job)
    range = range or G.PLAIN_SKILL
    local s = range[1] + randNbr(range[2] - range[1] + 1) - 1
    local j = G.JOB_SKILL[job]
    if j and j.x then s = math.floor(s * j.x + 0.5) end
    if j and j.add then s = s + j.add end
    return math.max(1, s)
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
    if type(d.skill) == "number" then d.skill = G.rollSkill(nil, d.spec) end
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
