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
--   your men lose morale under fire too (owner, 2026-12-22; until then they lost none): the game's
--   1 a miss, MORALE.ownMg more for a machine gun's, up to a third of a wound. The lower it is, the
--   easier they are pinned (the game's roll), and it comes back out of the fire. Still no panic,
--   and friends dying don't shake them.
-- 2026-12-14: a miss scares them by who fired it (G.FEAR: Volkssturm half, SS 1.5x);
-- commandos and Rangers never break (G.unbreakable); an American officer who sees his men
-- broken charges: +50 morale, back into the line, a US rally shout (G.CHARGE).
-- Not in trench mode, which has its own rules for both sides.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.MORALE = {
    miss = 2, mgMiss = 4, woundShare = 2, buddyDeath = 15, -- what wears them down
    shaken = 4, -- seconds after a near miss before your man's morale comes back
    ownMg = 1, -- an American machine gun's miss: this much more from your man (2 with the game's 1)
    -- a man breaking shook those near him (10 within 250 px) until the owner's third test
    -- (2026-11-29): mass hysteria; each man breaks on his own now, as your men do in the game
    spread = 0, spreadRange = 250,
    routMin = 1500, routMax = 2500, routTime = 15, routSpeed = 1.6, holdBack = 60, mapEnd = 14000,
    -- the fastest a rout pushes a man (a GI walks 50 in Classic: 80 running); one already faster
    -- keeps his own pace (owner, 2026-12-17: the Scouts, 95, ran off at 150 "super fast")
    routTop = 80,
}

local function on()
    return G.active and G.active() and type(player) == "table" and player.gameType == 1 and player.mnb2SubGame ~= 8
end
G.moraleFlipped = on

-- Fear by who is shooting (owner, 2026-12-14: "as if they have screamer rounds and the
-- Volkssturm doesn't"): a miss costs the Americans MORALE.miss (mgMiss) times the
-- shooter's group's number; men bought without a group (the starting riflemen, the Sarge) 1.
G.FEAR = { volks = 0.5, wehr = 1, luft = 1, jager = 1, fj = 1.25, feld = 1.25, ss = 1.5, brand = 1.5 }

function G.fearOf(shooter, hit)
    local scaled = hit * (G.FEAR[shooter and shooter.gsGroup] or 1)
    return math.max(1, math.floor(scaled + 0.5))
end

-- Americans who never break (owner: commandos "don't retreat", Rangers "could also have
-- that ability"): the commandos the crowd brings (script_crowd.lua, gsNoBreak) and the
-- Rangers (the game's SS underneath, tag "ss"). They still lose morale, which makes
-- them easier to pin, but never rout.
function G.unbreakable(soldier)
    return soldier.gsNoBreak == true or soldier.tag == "ss"
end

-- who panics at morale 0 (a line patched into soldierAI); a man already routing doesn't
-- panic again (it fired twice in a row: the hits kept coming while he ran)
function G.panics(soldier)
    if on() then return soldier.faction == "axis" and not soldier.gsRout and not G.unbreakable(soldier) end
    return soldier.playerControlled == 1 or player.mnb2SubGame == 8
end

-- An attacker who just panicked (patched in right after the game's panic block): the
-- game only sends allied soldiers back, so he routs here.
-- which way is "back" for him: east, the attackers' side; west for the Americans the co-op
-- mod's defense sends round to the west of your line (coopSide "L", mnb_coop coop_defense.lua)
-- and for a Scout behind your line (G.routsBack, script_blitz.lua: he came in from the west)
local function routsWest(soldier)
    return soldier.coopSide == "L" or (G.routsBack ~= nil and G.routsBack(soldier))
end

function G.enemyBreaks(soldier)
    if not (on() and soldier.faction == "axis" and (soldier.retreating or 0) > 0) or soldier.gsRout then return end
    local M = G.MORALE
    soldier.gsRout = M.routTime
    local run = M.routMin + randNbr(M.routMax - M.routMin)
    if routsWest(soldier) then
        local coop = rawget(_G, "mnbCoop")
        local edge = type(coop) == "table" and type(coop.defense) == "table" and tonumber(coop.defense.LEFT_EDGE) or 0
        soldier.gsRoutX = math.max(edge, soldier.x - run)
    else
        soldier.gsRoutX = math.min(M.mapEnd, soldier.x + run)
    end
    soldier.gsRoutY = soldier.y
    if type(soldier.speed) == "number" then
        soldier.gsRoutSpeed = soldier.speed
        soldier.speed = math.max(soldier.speed, math.min(soldier.speed * M.routSpeed, M.routTop))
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
                local there = routsWest(d) and d.x <= d.gsRoutX + 30 or (not routsWest(d) and d.x >= d.gsRoutX - 30)
                if d.gsRout <= 0 or there then endRout(d) end
            end
        end
    end
end

-- ---------------------------------------------------------------- the officer's charge
-- (owner, 2026-12-14): an American officer who sees CHARGE.broken of his men broken near
-- him (routing, or still keeping to cover after it) rallies them: "On your feet! Follow
-- me!" and the game's own US rally voice, so you hear it coming. Every American within
-- CHARGE.range gets CHARGE.morale back, stops running and pushes back into the line
-- (momentum: the % chance a German-AI soldier advances, 0-100). Each officer every CHARGE.wait s.
G.CHARGE = { range = 400, morale = 50, broken = 2, wait = 60, momentum = 60, check = 1 }

local function isBroken(d)
    return d.gsRout ~= nil or (d.gsBroken == true and (tonumber(d.momentum) or 0) < 0)
end

-- (since 2026-12-25 one of his three orders, "hold the line": script_usOfficers.lua G.giveOrder says when, and to which men)
function G.officerCharge(officer, men)
    local C = G.CHARGE
    officer.gsChargeWait = C.wait
    if floatyText then floatyText(officer, "Hold the line!!") end
    local n = randNbr(10)
    local voice = G.originalSound and G.originalSound("rally" .. n) or rawget(_G, "rally" .. n)
    if voice and voice.clone then
        local s = voice:clone()
        if s.setVolume and stepScale then s:setVolume(stepScale(officer)) end
        s:play()
    end
    for _, d in ipairs(men or player.deployedTroops) do
        if d.faction == "axis" and d.dead == 0 and (tonumber(d.health) or 0) > 10 and not d.gsCaptured
            and (men or distanceCheck2(officer, d) < C.range) then
            if d.gsRout then endRout(d) end
            d.gsBroken = nil
            if type(d.morale) == "number" then
                d.morale = math.min(tonumber(d.maxMorale) or 100, math.max(d.morale, 0) + C.morale)
            end
            d.momentum = C.momentum
        end
    end
end

function G.updateCharges(dt)
    if not on() or type(player.deployedTroops) ~= "table" then return end
    local C = G.CHARGE
    for _, o in ipairs(player.deployedTroops) do
        if o.faction == "axis" and o.tag == "officer" and o.dead == 0 and (tonumber(o.health) or 0) > 10 and not o.gsRout then
            o.gsChargeWait = (o.gsChargeWait or 0) - (dt or 0)
            o.gsChargeCheck = (o.gsChargeCheck or 0) - (dt or 0)
            if o.gsChargeWait <= 0 and o.gsChargeCheck <= 0 then
                o.gsChargeCheck = C.check
                local broken = 0
                for _, d in ipairs(player.deployedTroops) do
                    if d ~= o and d.faction == "axis" and d.dead == 0 and isBroken(d) and distanceCheck2(o, d) < C.range then
                        broken = broken + 1
                    end
                end
                if broken >= C.broken then G.officerCharge(o) end
            end
        end
    end
end

local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    if not (G.paused and G.paused()) then
        G.updateRouts(dt)
        if not G.giveOrder then G.updateCharges(dt) end
        G.holdShaken(dt)
    end
    return unpack(results)
end

-- The game gives a man below 50 his morale back faster than near misses take it, so nothing
-- suppressed him: he gets none back until MORALE.shaken seconds after the last one.
function G.holdShaken(dt)
    if not on() or type(player.deployedTroops) ~= "table" then return end
    for _, d in ipairs(player.deployedTroops) do
        if d.gsShaken then
            d.gsShaken = d.gsShaken - (dt or 0)
            if type(d.morale) == "number" then
                if d.morale > d.gsShakenAt + 1 then d.gsShaken = 0 -- (an officer or a medic lifted it)
                else d.morale = math.min(d.morale, d.gsShakenAt) end
            end
            if d.gsShaken <= 0 then d.gsShaken, d.gsShakenAt = nil, nil end
        end
    end
end

-- Fire: both sides take the morale hit (yours the game's way, never below 0).
local vanillaMoraleHit = moraleHit
function moraleHit(dude, hit, ...)
    if on() and type(dude) == "table" then
        if type(hit) ~= "number" or type(dude.morale) ~= "number" then return end
        if dude.faction == "axis" then
            if not dude.gsRout then dude.morale = dude.morale - hit end
        elseif dude.playerControlled == 1 then
            dude.morale = math.max(0, dude.morale - hit)
            dude.gsShaken, dude.gsShakenAt = G.MORALE.shaken, dude.morale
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
            moraleHit(target, G.fearOf(shooter, mg and G.MORALE.mgMiss or G.MORALE.miss))
        elseif shooter and target and shooter.faction == "axis" and target.faction == "allied" and target.dead == 0
            and type(shooter.weapon) == "table" and shooter.weapon.class == "lmg" then
            moraleHit(target, G.MORALE.ownMg)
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
