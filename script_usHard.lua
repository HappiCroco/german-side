-- =========================================================
-- germanSide: the Americans of a long match (Classic)
-- Fewer of them, and each one worth more (with the owner, 2026-12-30: "my focus is that it's going to be harder, but to a degree"):
-- 1. Every American who arrives has more health, combat skill and morale, and is harder to pin (HARD): 10% more health from wave 50, 20% from 75, 30% from
--    100, then 0.25% on top of it all with every wave, without end. (The game's own waves stop growing at wave 90, what a crowd brought at wave 60.) Up to
--    twice as much of it against a big army (G.armyPower, script_crowd.lua).
-- 2. Many men on one spot bring an airburst (BURST): one shell bursting above them, over a trench too; only a roof helps. Smaller than the game's, which
--    reaches 300 px and pins whoever stands there: it hits the pile and nobody beside it. A man under a cam net takes nothing from it, nor do the Americans.
-- 3. From wave AWAY.guns on a machine gunner sets up far back and stays there, further still while a scout or a sniper of theirs sees
--    you; and riflemen about to be overrun by a big army go back and shoot from there, not one by one into the arms of yours.
-- What a strafe is called, here and in notes: the RAKE goes anywhere along the whole field (G.MAVERICK, the game's own strafe), the SWEEP scatters small hits
-- over your thickest group (G.STRAFE), the ZIPPER sews two straight lines through it (G.AIMED_STRAFE).
-- Host only in co-op: a teammate's window is told the results. Not in trench mode.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.HARD = {
    -- % more health from a wave on; after the last of them x grow every wave, his own health with it
    steps = { { 50, 10 }, { 75, 20 }, { 100, 30 } }, grow = 1.0025,
    army = 60, -- against an army of this power twice as much, evenly up to there
    -- for each % of health: skill, morale, % of the pins he shakes off; and the most of each. Morale: nobody is brought above mostMorale. A man at 100 can't
    -- be pinned by a miss at all, and is a long way from breaking: from wave 200 on that was every one of them, and prisoners are what your side lives on
    skill = 0.3, morale = 0.3, nerve = 1, mostHealth = 500, mostSkill = 60, mostNerve = 75, mostMorale = 80,
}
-- from: so many of your men within CROWD.cluster px of one of them, in the open; second: so many bring another one, `gap` s later, on whoever stands
-- thickest `apart` px or more from the first, if that is at least `least` men. lead: s from the moment it is aimed (and noticed, G.notice) to the burst
G.BURST = { from = 35, second = 60, least = 20, first = 10, gap = 18, lead = 8, apart = 300, radius = 150, off = 40 }
G.AWAY = {
    guns = 50, power = 30,                                         -- the gunners from this wave, the riflemen from this power of your army
    gun = 1000, spotted = 250, hold = 20, tooNear = 350,           -- the gunner: px, px more when somebody sees for him, s; nearer than that he goes back
    near = 450, yours = 6, odds = 2.5, mates = 350,                -- a rifleman: so many of yours within near px, and so many times his mates within mates px
    back = 420, speed = 1.3, time = 9, stand = 8, times = 2,       -- goes back so far, at most so long; then stands and shoots; so often in his life
}

local function on()
    if not (G.active and G.active() and type(player) == "table" and player.gameType == 1 and player.mnb2SubGame ~= 8
        and type(player.deployedTroops) == "table") then return false end
    local coop = rawget(_G, "mnbCoop")
    return not (type(coop) == "table" and type(coop.battle) == "table" and coop.battle.viewing)
end
local function american(d) return d.faction == "axis" and d.dead == 0 and (tonumber(d.health) or 0) > 10 and not d.gsCaptured end
local function yours(d) return d.faction == "allied" and d.playerControlled == 1 and d.dead == 0 and (tonumber(d.health) or 0) > 10 end
local function far(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end

-- ---------------------------------------------------------------- how strong
-- how many % more health one who arrives now has
function G.hardness(wave, power)
    local H, more = G.HARD, 0
    wave = wave or tonumber(player.currentWave) or 0
    for _, s in ipairs(H.steps) do if wave >= s[1] then more = s[2] end end
    local last = H.steps[#H.steps][1]
    if wave > last then more = (100 + more) * H.grow ^ (wave - last) - 100 end
    if more <= 0 then return 0 end
    return more * (1 + math.min(1, (power or G.armyPower()) / H.army))
end

-- s: G.hardness
function G.harden(d, s)
    local H = G.HARD
    d.gsHard = s
    if s <= 0 then return end
    local x = 1 + math.min(H.mostHealth, s) / 100
    if type(d.maxHealth) == "number" then d.maxHealth = math.floor(d.maxHealth * x + 0.5) end
    d.health = math.floor(d.health * x + 0.5)
    if type(d.skill) == "number" then d.skill = d.skill + math.floor(math.min(H.mostSkill, H.skill * s) + 0.5) end
    if type(d.morale) == "number" then d.morale = math.max(d.morale, math.min(H.mostMorale, math.floor(d.morale + H.morale * s))) end
end

function G.hardenNew()
    local s
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and not d.gsHard and american(d) and not d.gsGroup and not d.gsRogue then -- (not one of yours who went over)
            s = s or G.hardness()
            G.harden(d, s)
        end
    end
end

-- a near miss has pinned him: he may shake it off
local function nerved(missed)
    return function(shooter, target, ...)
        local d = on() and player.deployedTroops[convertedId(target)]
        local s = d and d.faction == "axis" and tonumber(d.gsHard) or 0
        if s <= 0 or (tonumber(d.pinned) or 0) ~= 0 then return missed(shooter, target, ...) end
        local state, aim = d.state, d.aim
        local results = { missed(shooter, target, ...) }
        if (tonumber(d.pinned) or 0) ~= 0 and (tonumber(d.onFire) or 0) == 0 and randNbr(100) <= math.min(G.HARD.mostNerve, G.HARD.nerve * s) then
            d.pinned, d.state, d.aim = 0, state, aim
        end
        return unpack(results)
    end
end
local plainMissed, plainMissed2 = soldierMissed, soldierMissed2
if type(plainMissed) == "function" then soldierMissed = nerved(plainMissed) end
if type(plainMissed2) == "function" then soldierMissed2 = nerved(plainMissed2) end

-- ---------------------------------------------------------------- the airburst
local function later(action, timer, a1, a2, a3)
    local list = player.delayedAction
    list[#list + 1] = { action = action, timer = timer, arg1 = a1 or 0, arg2 = a2 or 0, arg3 = a3 or 0, arg4 = 0, arg5 = 0 }
end
-- with a wave: how many are on their way (0, 1 or 2)
function G.pileBursts()
    local B = G.BURST
    local target, bunched = G.crowdTarget()
    if not target or (bunched or 0) < B.from or randNbr(100) > 100 * G.ramp() then return 0 end
    later("gsPileBurst", B.first, bunched >= B.second and 1 or 0)
    return bunched >= B.second and 2 or 1
end
-- aimed now, at whoever still stands thick; second: 1 one more is to come, 2 this is it, (x, y) where the first one went
function gsPileBurst(second, x, y)
    if not on() then return end
    local B = G.BURST
    local target, bunched = G.crowdTarget(second == 2 and { x = x, y = y, px = B.apart } or nil)
    if not target or (bunched or 0) < (second == 2 and B.least or B.from) then return end
    x, y = target.x + randNbr(2 * B.off) - B.off, math.max(60, math.min(660, target.y + randNbr(2 * B.off) - B.off))
    G.notice("An airburst! Get apart!")
    later("gsPileBurstShot", B.lead - 3)
    later("gsPileBurstNow", B.lead, x, y)
    if second == 1 then later("gsPileBurst", B.gap, 2, x, y) end
end
function gsPileBurstShot() -- (3 s from the shot to the burst: the game's airBurstFire)
    local shot = rawget(_G, "farShot" .. randNbr(3))
    if shot and shot.clone then shot:clone():play() end
end
function gsPileBurstNow(x, y)
    if type(airBurst) ~= "function" then return end
    local aside, R = {}, G.BURST.radius -- (whom it spares is out of its reach for the call)
    for _, d in ipairs(player.deployedTroops) do
        if type(d.x) == "number" and (d.faction == "axis" or (d.x - x) ^ 2 + (d.y - y) ^ 2 > R * R or G.netHides and G.netHides(d)) then aside[#aside + 1] = { d, d.x } end
    end
    for _, a in ipairs(aside) do a[1].x = a[2] + 1e6 end
    local ok, err = pcall(airBurst, x, y)
    for _, a in ipairs(aside) do a[1].x = a[2] end
    if not ok then error(err, 0) end
end

-- ---------------------------------------------------------------- from further off
-- somebody of theirs who sees for the guns: a scout or a sniper, standing, not under fire
local function spotter()
    for _, d in ipairs(player.deployedTroops) do
        if american(d) and (d.tag == "jager" or d.spec == "sniper" or d.masterSniper == 1) and (tonumber(d.pinned) or 0) == 0 and not d.gsRout then return true end
    end
    return false
end
-- how far a gunner looks for a target and how long he stays: script_crowd.lua G.setUpGun asks
local away = false -- (the gunners; looked at once a second)
function G.gunReach()
    if not away then return nil end
    return G.AWAY.gun + (away == "seen" and G.AWAY.spotted or 0), G.AWAY.hold
end

local function busy(d)
    return d.gsRout or d.gsRun or d.gsStand or d.gsHold or d.gsHolding or d.gsWork or d.gsRole or d.gsIntel or d.gsEngineer or d.gsUsCommando or d.gsPostX or d.gsTankHunter
        or (tonumber(d.onFire) or 0) > 0 or (tonumber(d.pinned) or 0) ~= 0
end
local function goBack(d, time)
    local A = G.AWAY
    local way = d.coopSide == "L" and -1 or 1
    d.gsAway, d.gsAwayX, d.gsAwayY = time, math.max(50, math.min(13900, d.x + way * A.back)), d.y
    d.gsAwayTimes = (tonumber(d.gsAwayTimes) or 0) + 1
    if type(d.speed) == "number" and not d.gsAwaySpeed then d.gsAwaySpeed, d.speed = d.speed, d.speed * A.speed end
end
local function there(d)
    if d.gsAwaySpeed and d.gsRout then d.gsRoutSpeed, d.gsAwaySpeed = d.gsAwaySpeed, nil end -- (he broke on the way: his own pace is for after the rout, script_morale.lua)
    if d.gsAwaySpeed then d.speed, d.gsAwaySpeed = d.gsAwaySpeed, nil end
    d.gsAway, d.gsAwayX, d.gsAwayY = nil, nil, nil
    if american(d) and not d.gsRout and not d.gsGunner and G.standAndFire then G.standAndFire(d, G.AWAY.stand) end
end

function G.lookAway()
    local A = G.AWAY
    away = (tonumber(player.currentWave) or 0) >= A.guns and (spotter() and "seen" or "yes") or false
    local big = G.armyPower() >= A.power
    if not (away or big) then return end
    local men, mates = {}, {}
    for _, d in ipairs(player.deployedTroops) do if yours(d) then men[#men + 1] = d elseif american(d) and not d.gsRout then mates[#mates + 1] = d end end
    for _, d in ipairs(mates) do
        if not d.gsAway and (tonumber(d.gsAwayTimes) or 0) < A.times and (not busy(d) or d.gsGunner and d.gsHold and (tonumber(d.pinned) or 0) == 0) then
            local n, close, with = 0, 1e9, 0
            for _, m in ipairs(men) do local f = far(d, m) if f < A.near then n = n + 1 end if f < close then close = f end end
            if d.gsGunner and away and close < A.tooNear then
                d.gsHold, d.gsHoldX, d.gsHoldY = nil, nil, nil
                goBack(d, A.time)
            elseif big and not d.gsGunner and n >= A.yours then
                for _, o in ipairs(mates) do if o ~= d and far(d, o) < A.mates then with = with + 1 end end
                if n >= A.odds * (with + 1) then goBack(d, A.time) end
            end
        end
    end
end

function G.keepAway(dt)
    for _, d in ipairs(player.deployedTroops) do
        if d.gsAway then
            d.gsAway = d.gsAway - dt
            if d.gsAway <= 0 or not american(d) or d.gsRout or math.abs(d.x - d.gsAwayX) < 40 then there(d)
            else
                d.targetx, d.targety = d.gsAwayX, d.gsAwayY
                d.patrolTimer = math.max(tonumber(d.patrolTimer) or 0, 3)
                if G.hurry then G.hurry(d) end
            end
        end
    end
end

-- co-op: what only the host's game reads (as script_usMen.lua)
local told = false
local function tellCoop()
    if told then return end
    told = true
    local coop = rawget(_G, "mnbCoop")
    local battle = type(coop) == "table" and coop.battle
    if type(battle) == "table" and type(battle.hostOnly) == "function" then battle.hostOnly({ "gsHard", "gsAway", "gsAwayX", "gsAwayY", "gsAwayTimes", "gsAwaySpeed" }) end
end

local wait = 0
local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    if on() and player.gameState == 0 and not (G.paused and G.paused()) then
        tellCoop()
        G.hardenNew()
        wait = wait + (dt or 0)
        if wait >= 1 then wait = 0 G.lookAway() end
        G.keepAway(dt or 0)
    end
    return unpack(results)
end

return G
