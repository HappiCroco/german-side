-- =========================================================
-- germanSide: morale, flipped (step 13b, owner 2026-11-27: "the roles have been flipped",
-- like a Darkest Dungeon where the humans carry the stress meter and the monsters don't)
-- The game gives morale to one side only. Its "allied" soldiers lose morale when shot at
-- (moraleHit: 1-3 a near miss, up to damage/3 a wound), when a friend dies near them
-- (demoralizeTroops: 350 px) and to blasts, and at 0 they panic and run back (soldierAI,
-- ai.lua ~5715, player-controlled only). Its Germans don't: "Germans use the momentum
-- values instead" (urb_engine ~14423), always pushing forward; their morale only sets
-- how easily they are pinned.
-- On the German side that is swapped:
--   the attackers lose morale the allied way: every shot of yours that misses them (MORALE
--   .miss, more for a machine gun), wounds (up to half the damage), a buddy dying within
--   350 px; at 0 they break and ROUT (owner's second test: "way stronger, all the way to
--   the back"): a US panic line, then for routTime seconds they run back 1500-2500 px,
--   faster than they came, every frame told where to go (the German AI re-decides its
--   target all the time, so a single nudge was lost), never pinned on the way; the panic
--   shakes the men around them; afterwards they keep to cover for a while (momentum
--   below 0) and come again. Their officers' rally order (massUnpin) sets morale to 25;
--   your men keep their morale, the German way: no loss from fire or from friends dying,
--   no panic (blasts still shake them, as they do the game's Germans).
-- Not in trench mode, which has its own rules for both sides.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.MORALE = {
    miss = 2, mgMiss = 4, woundShare = 2, buddyDeath = 15, -- what wears them down
    -- a man breaking shook those near him (10 within 250 px) until the owner's third test
    -- (2026-11-29): mass hysteria; each man breaks on his own now, as your men do in the game
    spread = 0, spreadRange = 250,
    routMin = 1500, routMax = 2500, routTime = 15, routSpeed = 1.6, holdBack = 60, mapEnd = 14000,
}

local function on()
    return G.active and G.active() and type(player) == "table" and player.mnb2SubGame ~= 8
end
G.moraleFlipped = on

-- who panics at morale 0 (a line patched into soldierAI); a man already routing doesn't
-- panic again (it fired twice in a row: the hits kept coming while he ran)
function G.panics(soldier)
    if on() then return soldier.faction == "axis" and not soldier.gsRout end
    return soldier.playerControlled == 1 or player.mnb2SubGame == 8
end

-- An attacker who just panicked (patched in right after the game's panic block): the
-- game only sends allied soldiers back, so he routs here.
function G.enemyBreaks(soldier)
    if not (on() and soldier.faction == "axis" and (soldier.retreating or 0) > 0) or soldier.gsRout then return end
    local M = G.MORALE
    soldier.gsRout = M.routTime
    soldier.gsRoutX = math.min(M.mapEnd, soldier.x + M.routMin + randNbr(M.routMax - M.routMin))
    soldier.gsRoutY = soldier.y
    if type(soldier.speed) == "number" then
        soldier.gsRoutSpeed = soldier.speed
        soldier.speed = soldier.speed * M.routSpeed
    end
    local cry = G.originalSound and G.originalSound("panic" .. randNbr(13)) or rawget(_G, "panic" .. randNbr(13))
    if cry and cry.clone then
        local s = cry:clone()
        if s.setVolume and stepScale then s:setVolume(stepScale(soldier) / 2.3) end
        if s.setPitch then s:setPitch((90 + randNbr(10)) / 100) end
        s:play()
    end
    -- the panic may spread to the men around him (MORALE.spread, 0: it doesn't)
    if M.spread > 0 then
        for _, d in ipairs(player.deployedTroops) do
            if d ~= soldier and d.faction == "axis" and d.dead == 0 and not d.gsRout and type(d.morale) == "number"
                and distanceCheck2(soldier, d) < M.spreadRange then
                d.morale = d.morale - M.spread
            end
        end
    end
end

local function endRout(d)
    if d.gsRoutSpeed then d.speed = d.gsRoutSpeed end
    d.gsRout, d.gsRoutX, d.gsRoutY, d.gsRoutSpeed = nil, nil, nil, nil
    d.momentum = -G.MORALE.holdBack -- below 0 the German AI keeps to cover; it climbs back by 1 a tick
end

-- Every frame, after the game's own update: a routing man keeps running back.
function G.updateRouts(dt)
    if not on() or type(player.deployedTroops) ~= "table" then return end
    for _, d in ipairs(player.deployedTroops) do
        if d.gsRout then
            if d.dead ~= 0 or (tonumber(d.health) or 0) <= 0 then
                endRout(d)
            else
                d.gsRout = d.gsRout - (dt or 0)
                d.targetx, d.targety = d.gsRoutX, d.gsRoutY
                d.pinned, d.temporaryStop, d.momentum = 0, 0, -100
                if d.gsRout <= 0 or d.x >= d.gsRoutX - 30 then endRout(d) end
            end
        end
    end
end

local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    G.updateRouts(dt)
    return unpack(results)
end

-- Fire: the attackers take the morale hit, your men shrug it off.
local vanillaMoraleHit = moraleHit
function moraleHit(dude, hit, ...)
    if on() and type(dude) == "table" then
        if dude.faction == "axis" and not dude.gsRout and type(hit) == "number" and type(dude.morale) == "number" then
            dude.morale = dude.morale - hit
        end
        return
    end
    return vanillaMoraleHit(dude, hit, ...)
end

-- Your men miss a lot, so their misses wear the attackers down (owner: "compensating by
-- draining the morale of the enemy"). The game only takes morale for a miss when the
-- shooter is German (soldierMissed); here your shots take it from the Americans, a
-- machine gun's double. A wound costs them up to half the damage (the game's allied
-- soldiers lose up to a third, soldierHit).
local function soldierById(id)
    local i = type(convertedId) == "function" and convertedId(id)
    return i and type(player.deployedTroops) == "table" and player.deployedTroops[i] or nil
end

local vanillaSoldierMissed = soldierMissed
function soldierMissed(arg1, arg2, ...)
    local results = { vanillaSoldierMissed(arg1, arg2, ...) }
    if on() then
        local shooter, target = soldierById(arg1), soldierById(arg2)
        if shooter and target and shooter.faction == "allied" and target.faction == "axis" and target.dead == 0 then
            local mg = type(shooter.weapon) == "table" and shooter.weapon.class == "lmg"
            moraleHit(target, mg and G.MORALE.mgMiss or G.MORALE.miss)
        end
    end
    return unpack(results)
end

local vanillaSoldierHit = soldierHit
function soldierHit(arg1, arg2, ...)
    local target = on() and soldierById(arg2)
    local before = target and target.faction == "axis" and target.health
    local results = { vanillaSoldierHit(arg1, arg2, ...) }
    if before and target.dead == 0 and type(target.health) == "number" then
        local share = math.floor((before - target.health) / G.MORALE.woundShare)
        if share >= 1 then moraleHit(target, randNbr(share)) end
    end
    return unpack(results)
end

-- A friend dying: the game only calls this for your side's dead, who don't shake the Germans.
local vanillaDemoralize = demoralizeTroops
function demoralizeTroops(...)
    if on() then return end
    return vanillaDemoralize(...)
end

-- An attacker dying shakes the ones around him.
local vanillaDeath = death
function death(dude, ...)
    local alive = type(dude) == "table" and dude.dead == 0
    local results = { vanillaDeath(dude, ...) }
    if alive and on() and dude.dead == 1 and dude.faction == "axis" and type(player.deployedTroops) == "table" then
        local hit = G.MORALE.buddyDeath + math.floor((tonumber(dude.xp) or 0) / 2)
        for _, d in ipairs(player.deployedTroops) do
            if d ~= dude and d.faction == "axis" and d.dead == 0 and not d.gsRout and type(d.morale) == "number"
                and distanceCheck2(dude, d) < 350 then
                d.morale = d.morale - hit
            end
        end
    end
    return unpack(results)
end
