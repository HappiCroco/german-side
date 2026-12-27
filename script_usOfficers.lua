-- =========================================================
-- germanSide: the Americans' officers, and the men who hold their line together (owner, 2026-12-25: "the officer is doing
-- way little for what they're supposed to be ... I never seen a moment where the officer did something that changed the
-- tide"; the plan: plans/us-side.md, step 1)
-- 1. An officer's orders. The game gives one of five at random when one of his men falls: a retreat, free riflemen, a
--    "focus" that never finds its target (a bug). Off here; he gives one of ours every ORDERS.wait seconds instead:
--      "Follow me!"   he and the men round him run at your line together: the game's "charge" buff (10 s not pinned, 20% less
--                     damage) and hold fast. Led for ORDERS.run seconds, then the game's own brain has them back.
--      "Hold the line!"  when his men break or lie pinned: they stop running, get morale back (script_morale.lua
--                     G.officerCharge), and hold fast.
--      "Concentrate your fire!"  they all shoot at your best man (marked = 999, ai.lua:6990).
--    Only so many men take an order, by his rank: G.menOf.
--    Hold fast, for ORDERS.hold seconds: hard to pin, so they shoot back (G.HOLD); they break and run like anyone. (The game's own
--    buff of that name only gives an attacker some aim.) It ends the moment the officer who gave it falls.
-- 2. The paratroopers' airborne save: one bullet in five does nothing. The idea and the words are the game's (US side, campaign
--    only), the odds ours: there it is 10%, and 10 more for each war won (player.diff).
-- 3. The intelligence officer: rare, one at a time, stays behind his men. Near your line he may turn your own artillery and
--    planes on you (the game gives that to its SS, the Rangers here: off). He gives himself up to any man who reaches him.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.ORDERS = {
    check = 0.5, wait = 26, waitPerRank = 2, waitLeast = 14, -- seconds between his orders
    range = 400, rangePerRank = 40, rangeMost = 700,          -- how far his voice reaches
    -- how many men take his orders, the nearest: 6 a Second Lieutenant's, 8 a First Lieutenant's, 12 a Major's. Until 2026-12-26 it was
    -- everybody in reach, and in a crowd one shout stopped, calmed and stood up 28 of them (owner: "how does a first lieutenant do this?")
    men = 4, menPerRank = 2,
    holdWait = 60,                                            -- seconds between two "Hold the line!", as before 2026-12-25 (G.CHARGE.wait)
    hold = 20,                                                -- hold fast, seconds
    chargeMen = 4, chargeNear = 300, chargeFar = 1200,        -- men he needs, and how far your nearest man may be
    run = 7, step = 480, stop = 130, behind = 330, speedUp = 1.35, speedMost = 85, -- behind: where he stops himself
    morale = 0, -- (a charge gives no nerve back, "Hold the line!" does: it was 40, for everyone in reach every 20 s or so)
    focusMen = 3, focusRange = 900, focusTime = 15,
    stand = 14, cover = 9, arrive = 8, see = 950,             -- stop and shoot: on "fire", while others charge, once there; at a man this near
    broken = 2, pinned = 4,                                   -- so many broken or pinned men: hold the line
}
G.PARA_SAVE = 20 -- %
G.INTEL = { from = 30, every = 8, chance = 30, catch = 60, reach = 1280, place = 950, slack = 250, morale = 40, tp = 5 }

local function on()
    return G.active and G.active() and type(player) == "table" and player.gameType == 1 and player.mnb2SubGame ~= 8
        and type(player.deployedTroops) == "table"
end

local function american(d) return d.faction == "axis" and d.dead == 0 and (tonumber(d.health) or 0) > 10 and not d.gsCaptured end
local function yours(d) return d.faction == "allied" and d.playerControlled == 1 and d.dead == 0 and (tonumber(d.health) or 0) > 10 end
local function far(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function say(d, text) if floatyText then floatyText(d, text) end end
local function shout(d)
    local n = randNbr(10)
    local voice = G.originalSound and G.originalSound("rally" .. n) or rawget(_G, "rally" .. n)
    if voice and voice.clone then
        local s = voice:clone()
        if s.setVolume and stepScale then s:setVolume(stepScale(d)) end
        s:play()
    end
end

-- ---------------------------------------------------------------- hold fast
-- He gets up under fire and shoots back (hard to pin). That is all of it: his nerve goes as fast as anybody's, and he breaks. Until
-- 2026-12-26 nobody who held fast could, nor anybody beside a Ranger, nor the Air Corps, and that was wrong (owner): Americans who
-- break and run are prisoners and Beute, what a player lives on; the 1 TP a wave "is literally not enough". Only an order may
-- stop men who run, "Hold the line!", and nothing here may take morale loss away from anybody. Half of it was too much as well: an
-- order comes every 22 s and lasts 20, so it holds nearly all the time (1.0 men ran in a fight, 1.9 without it; tests/officerFights
-- TOUGH=1); and for men beside a Ranger and the Air Corps, with a Ranger or more in every wave against SS, 98 men ran in the owner's
-- match where 141 did in 0.23.5 and 180 without it (the owner saw it: "way too tanky with morale").
G.HOLD = { pinResist = 50 } -- % (rolled twice by the game: about a quarter of the misses that would pin him)

local function dropHoldBuff(d)
    for i = #(type(d.buff) == "table" and d.buff or {}), 1, -1 do if d.buff[i].gsOrder then table.remove(d.buff, i) end end
end

function G.holdFast(d, officer)
    d.gsHoldFast, d.gsHoldBy = G.ORDERS.hold, officer and officer.id or nil
    dropHoldBuff(d)
    if type(buffer) == "function" and type(d.buff) == "table" then
        buffer(d, "hold fast")
        local b = d.buff[#d.buff] -- (999: we take it off, without the game's "elapsed" over every one of them)
        if b then b.gsOrder, b.buffTimer, b.pinResist = true, 999, G.HOLD.pinResist end
    end
    if floatyIcon and rawget(_G, "perk_15") then floatyIcon(d, "perk_15") end -- (the game's hold fast)
end

local function endHold(d)
    d.gsHoldFast, d.gsHoldBy = nil, nil
    dropHoldBuff(d)
end

function G.updateHolds(dt)
    local alive
    for _, d in ipairs(player.deployedTroops) do
        if d.gsHoldFast then
            if d.gsHoldBy and not alive then
                alive = {}
                for _, o in ipairs(player.deployedTroops) do if o.tag == "officer" and american(o) then alive[o.id] = true end end
            end
            d.gsHoldFast = d.gsHoldFast - dt
            if d.gsHoldBy and not alive[d.gsHoldBy] then
                endHold(d) -- (his officer fell)
                if d.gsStand then d.gsStand = 0 end
                if d.gsRun then d.gsRun = 0 end
            elseif d.gsHoldFast <= 0 then
                endHold(d)
            end
        end
    end
end

-- who takes his orders: not a man at his gun, an engineer at his work, or one with a job behind the line
local STAYS = { sniper = true, mortarMan = true, gunner = true }
local function follows(d) return not (d.gsHold or d.gsPlaceX or d.gsPostX or d.gsIntel or d.gsRole or STAYS[d.spec] or (tonumber(d.onFire) or 0) > 0) end

-- ---------------------------------------------------------------- stop and shoot
-- The game's attackers only fire standing still, and they hardly ever stand still: of a fight they walk 45% of the time, lie
-- pinned 15 to 20% and shoot 19%; 16 of them fire 60 shots in 90 s, your 14 over 500 (tests/usOfficersGame, FIGHTS). So
-- every order of his ends with men who stop where they are and shoot, for as long as they see somebody. Meanwhile they have the
-- game's "tactical" (+20 aim, quicker shots), what its own officers give the player's men (massTactical).
function G.standAndFire(d, seconds)
    for _, m in ipairs(player.deployedTroops) do
        if yours(m) and far(d, m) < G.ORDERS.see and (not los2 or los2(d, m)) then
            d.gsStand, d.gsStandX, d.gsStandY = seconds, d.x, d.y
            d.targetx, d.targety = d.x, d.y
            if type(buffer) == "function" and type(d.buff) == "table" then
                buffer(d, "tactical")
                if d.buff[#d.buff] then d.buff[#d.buff].buffTimer = seconds end
            end
            return true
        end
    end
    return false
end

-- (its "elapsed" text over every one of them would be noise)
local function takeBuff(d, kind)
    for i = #(type(d.buff) == "table" and d.buff or {}), 1, -1 do if d.buff[i].buffType == kind then table.remove(d.buff, i) end end
end

local function endStand(d)
    d.gsStand, d.gsStandX, d.gsStandY, d.patrolTimer = nil, nil, nil, 0
    takeBuff(d, "tactical")
end

function G.updateStands(dt)
    for _, d in ipairs(player.deployedTroops) do
        if d.gsStand then
            d.gsStand = d.gsStand - dt
            if d.gsStand <= 0 or not american(d) or d.gsRout or d.gsRun or (tonumber(d.onFire) or 0) > 0 then
                endStand(d)
            else
                d.targetx, d.targety = d.gsStandX, d.gsStandY
                d.patrolTimer = math.max(tonumber(d.patrolTimer) or 0, 3)
            end
        end
    end
end

-- ---------------------------------------------------------------- "Follow me!"
local function endRun(d)
    if d.gsRunSpeed then d.speed = d.gsRunSpeed end
    d.gsRun, d.gsRunX, d.gsRunY, d.gsRunSpeed = nil, nil, nil, nil
    d.patrolTimer, d.momentum = 0, math.max(tonumber(d.momentum) or 0, 60)
    if american(d) and not d.gsRout then G.standAndFire(d, G.ORDERS.arrive) end
end

function G.chargeOrder(officer, men, enemy)
    local O = G.ORDERS
    say(officer, "Follow me!!")
    shout(officer)
    -- every second man, from the top of the field to the bottom, covers the others where he is; the officer runs
    local line = {}
    for _, d in ipairs(men) do if follows(d) then line[#line + 1] = d end end
    table.sort(line, function(a, b) return a.y < b.y end)
    local covering = false
    for _, d in ipairs(line) do
        if d ~= officer then covering = not covering end
        G.holdFast(d, officer)
        if O.morale > 0 and type(d.morale) == "number" then
            d.morale = math.min(tonumber(d.maxMorale) or 100, math.max(0, d.morale) + O.morale)
        end
        if (tonumber(d.pinned) or 0) > 0 then d.pinned = 0 end
        if d == officer or not (covering and G.standAndFire(d, O.cover)) then
            local gone = far(d, enemy)
            local step = math.max(0, math.min(O.step, gone - (d == officer and O.behind or O.stop))) / math.max(1, gone)
            d.gsRun = O.run
            d.gsRunX = d.x + (enemy.x - d.x) * step
            d.gsRunY = math.max(20, math.min(700, d.y + (enemy.y - d.y) * step * 0.5)) -- (abreast, not into one spot)
            if not d.gsRunSpeed and type(d.speed) == "number" then
                d.gsRunSpeed = d.speed
                d.speed = math.max(d.speed, math.min(d.speed * O.speedUp, O.speedMost))
            end
            if type(buffer) == "function" and type(d.buff) == "table" then buffer(d, "charge") end
        end
    end
end

function G.updateRuns(dt)
    for _, d in ipairs(player.deployedTroops) do
        if d.gsRun then
            d.gsRun = d.gsRun - dt
            if d.gsRun <= 0 or not american(d) or d.gsRout or (tonumber(d.onFire) or 0) > 0                or math.abs(d.x - d.gsRunX) + math.abs(d.y - d.gsRunY) < 40 then
                endRun(d)
            else
                d.targetx, d.targety = d.gsRunX, d.gsRunY
                d.pinned, d.temporaryStop = 0, 0
                d.patrolTimer = math.max(tonumber(d.patrolTimer) or 0, 3) -- (the game's brain leaves him his orders meanwhile)
            end
        end
    end
end

-- ---------------------------------------------------------------- "Concentrate your fire!"
-- what a man of yours is worth to them, beside his experience
local PRIZE = { sniper = 40, gunner = 30, officer = 30, mortarMan = 25, AT = 20, medic = 15 }
local CALLED = { sniper = "Get that sniper!!", gunner = "Take out that machine gun!!", officer = "Get their officer!!", mortarMan = "Get that mortar!!",
    AT = "Get the one with the rocket!!", medic = "Get the medic!!" }

function G.focusTarget(officer)
    local best, worth = nil, -1
    for _, d in ipairs(player.deployedTroops) do
        if yours(d) and far(d, officer) < G.ORDERS.focusRange and (not los2 or los2(officer, d)) then
            local w = (PRIZE[d.spec] or 0) + (tonumber(d.xp) or 0)
            if w > worth then best, worth = d, w end
        end
    end
    return best
end

-- The game's mark for everyone (999) only counts for a target nearer than the one a man has; the mark with his own id
-- counts always (ai.lua:6976). So while the order lasts, every man of that officer's finds his own id on him when he looks for a target.
local focus -- the marked man
local shooters = {} -- the men who were told
local vanillaSoldierAI = soldierAI
function soldierAI(soldier, ...)
    if not (focus and shooters[soldier] and focus.marked == 999) then return vanillaSoldierAI(soldier, ...) end
    local man = focus
    man.marked = soldier.id
    local results = { pcall(vanillaSoldierAI, soldier, ...) }
    if man.marked == soldier.id then man.marked = 999 end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

function G.focusOrder(officer, target, men)
    shooters = {}
    for _, d in ipairs(men) do
        shooters[d] = true
        if follows(d) then
            G.standAndFire(d, G.ORDERS.stand)
            G.holdFast(d, officer)
        end
    end
    for _, d in ipairs(player.deployedTroops) do if d.marked == 999 then d.marked, d.markedTimer = 0, 0 end end
    target.marked, target.markedTimer = 999, G.ORDERS.focusTime
    focus = target
    say(officer, CALLED[target.spec] or "Concentrate your fire!!")
    shout(officer)
end

-- ---------------------------------------------------------------- which one, and when
local function broken(d) return d.gsRout ~= nil or (d.gsBroken == true and (tonumber(d.momentum) or 0) < 0) end

-- the men who take his orders: the nearest ORDERS.men + menPerRank a rank within his voice, and himself
function G.menOf(officer)
    local O = G.ORDERS
    local rank = tonumber(officer.germRank) or 1
    local reach = math.min(O.rangeMost, O.range + O.rangePerRank * rank)
    local list, gap = {}, {}
    for _, d in ipairs(player.deployedTroops) do
        if d ~= officer and american(d) then
            gap[d] = far(d, officer)
            if gap[d] < reach then list[#list + 1] = d end
        end
    end
    table.sort(list, function(a, b) return gap[a] < gap[b] end)
    for i = #list, O.men + O.menPerRank * rank + 1, -1 do list[i] = nil end
    list[#list + 1] = officer
    return list
end

-- one order, or nil if there is nothing worth saying; returns its name
function G.giveOrder(officer)
    local O = G.ORDERS
    local his = G.menOf(officer)
    local men, shaken, pinned = {}, 0, 0
    for _, d in ipairs(his) do
        if d ~= officer and broken(d) then shaken = shaken + 1
        else
            men[#men + 1] = d
            if (tonumber(d.pinned) or 0) > 0 then pinned = pinned + 1 end
        end
    end
    if (shaken >= O.broken or pinned >= O.pinned) and G.officerCharge and (tonumber(officer.gsChargeWait) or 0) <= 0 then
        G.officerCharge(officer, his)
        officer.gsChargeWait = O.holdWait
        for _, d in ipairs(his) do
            if (tonumber(d.onFire) or 0) == 0 then d.pinned = 0 end
            G.holdFast(d, officer)
            if follows(d) then G.standAndFire(d, O.stand) end
        end
        return "hold"
    end
    local enemy, gap = nil, O.chargeFar
    for _, d in ipairs(player.deployedTroops) do
        if yours(d) and far(d, officer) < gap then enemy, gap = d, far(d, officer) end
    end
    local target = #men >= O.focusMen and G.focusTarget(officer) or nil
    local charge = enemy and gap > O.chargeNear and #men >= O.chargeMen
    if charge and (not target or randNbr(100) <= 60) then
        G.chargeOrder(officer, men, enemy)
        return "charge"
    elseif target then
        G.focusOrder(officer, target, men)
        return "focus"
    end
end

-- Co-op: the host's game alone reads these, and most of them count down every frame, so they would go out with every update
-- (battle.hostOnly: co-op 1.15 and newer). What a teammate sees of an order is sent anyway: the men moving, the words, the voice.
G.ORDER_FIELDS = { "gsHoldFast", "gsHoldBy", "gsStand", "gsStandX", "gsStandY", "gsRun", "gsRunX", "gsRunY", "gsRunSpeed",
    "gsOrderWait", "gsOrderCheck", "gsChargeWait", "gsIntelX", "gsIntelY" }
local coopTold = false
local function tellCoop()
    if coopTold then return end
    coopTold = true -- (here and not on loading: the co-op loads after this mod)
    local coop = rawget(_G, "mnbCoop")
    local battle = type(coop) == "table" and coop.battle
    if type(battle) == "table" and type(battle.hostOnly) == "function" then battle.hostOnly(G.ORDER_FIELDS) end
end

function G.updateOrders(dt)
    if not on() then return end
    tellCoop()
    dt = dt or 0
    if focus and focus.marked ~= 999 then focus, shooters = nil, {} end
    G.updateHolds(dt)
    G.updateRuns(dt)
    G.updateStands(dt)
    local O = G.ORDERS
    for _, o in ipairs(player.deployedTroops) do
        if o.faction == "axis" and o.tag == "officer" then
            o.skillCoolDown = 999 -- (the game's five random orders: never)
            if american(o) and not o.gsRout and (tonumber(o.onFire) or 0) == 0 then
                o.gsOrderWait = (o.gsOrderWait or 2 + randNbr(4)) - dt
                o.gsOrderCheck = (o.gsOrderCheck or 0) - dt
                if (tonumber(o.gsChargeWait) or 0) > 0 then o.gsChargeWait = o.gsChargeWait - dt end
                if o.gsOrderWait <= 0 and o.gsOrderCheck <= 0 then
                    o.gsOrderCheck = O.check
                    local given = G.giveOrder(o)
                    if given then
                        o.gsOrderWait = math.max(O.waitLeast, O.wait - O.waitPerRank * (tonumber(o.germRank) or 1))
                        if type(unstealth) == "function" then unstealth(o) end -- (as the game: he shows himself)
                    end
                end
            end
        end
    end
end

-- ---------------------------------------------------------------- more of them
function G.officersHere()
    local n = 0
    for _, d in ipairs(player.deployedTroops) do if d.tag == "officer" and american(d) and not d.gsPostX then n = n + 1 end end -- (not the headquarters')
    return n
end

-- a plain American (the game's Wehrmacht underneath) made an officer; false if he can't be
function G.makeOfficer(d)
    if d.tag == "officer" then return true end -- (the game makes 1 man in 100 one by itself)
    if type(officify) ~= "function" or d.tag ~= "axis" then return false end
    d.gsEliteRolled = true
    officify(d)
    if type(d.morale) == "number" then d.morale = tonumber(d.maxMorale) or 100 end
    return d.tag == "officer"
end

function G.spawnOfficer(x, y)
    if type(spawnAxisTroops) ~= "function" then return nil end
    local before = #player.deployedTroops
    spawnAxisTroops(x, y or randNbr(720), "")
    local d = player.deployedTroops[#player.deployedTroops]
    if #player.deployedTroops > before and G.makeOfficer(d) then return d end
end

-- ---------------------------------------------------------------- 2. the paratroopers' save
local vanillaSoldierHit = soldierHit
function soldierHit(arg1, arg2, ...)
    if on() then
        local i = type(convertedId) == "function" and convertedId(arg2)
        local d = i and player.deployedTroops[i]
        if d and d.faction == "axis" and d.tag == "fj" and american(d) and randNbr(100) <= G.PARA_SAVE then
            say(d, "All The Way!! \n(airborne trooper save)") -- (the game's words: QuarterMaster's translations know them)
            local proc = rawget(_G, "ribProc")
            if proc and proc.clone then proc:clone():play() end
            return
        end
    end
    return vanillaSoldierHit(arg1, arg2, ...)
end

-- ---------------------------------------------------------------- 3. the intelligence officer
function G.makeIntelMan(d)
    d.gsIntel, d.gsEliteRolled = true, true
    d.frags, d.momentum = 0, 0
    if type(d.morale) == "number" then d.morale = G.INTEL.morale end
    if type(weaponCreator) == "function" and type(d.weapon) == "table" then weaponCreator(d.weapon, "m1Carbine") end
end

function G.intelMan()
    for _, d in ipairs(player.deployedTroops) do if d.gsIntel and american(d) then return d end end
end

-- with a wave, from INTEL.from on: one at a time, at least INTEL.every waves apart
function G.sendIntel()
    local I, wave = G.INTEL, tonumber(player.currentWave) or 0
    if wave < I.from then player.gsIntelWave = nil end -- (a new match)
    local last = tonumber(player.gsIntelWave)
    if wave < I.from or (last and wave - last < I.every) or G.intelMan() or randNbr(100) > I.chance then return nil end
    local before = #player.deployedTroops
    if type(spawnAxisTroops) ~= "function" then return nil end
    spawnAxisTroops(math.min(14000, G.ownFrontLine() + 1700), 100 + randNbr(520), "")
    local d = player.deployedTroops[#player.deployedTroops]
    if #player.deployedTroops <= before or d.tag ~= "axis" then return nil end
    G.makeIntelMan(d)
    -- (co-op copies the men of a wave: a twin on the west side of "Defend the middle", more men for more players. Only those
    -- without a side yet, coop_defense.lua, so with his there is one of him)
    if rawget(_G, "mnbCoop") then d.coopSide = "R" end
    player.gsIntelWave = wave
    return d
end

-- a man on his way somewhere: the game would have him stop and shoot at every step
function G.hurry(d)
    if (tonumber(d.pinned) or 0) > 0 then return end -- (the same look is when he gets up again)
    d.temporaryStop = 0
    d.actionTimer = math.max(tonumber(d.actionTimer) or 0, 0.5) -- (his next look round for a target)
end

-- A wounded man of yours left lying near him (plans/us-side.md, step 4): he goes to him and asks where the others are, and for
-- ASK.seconds the Americans know of every man of yours round there, in a hedge too (G.crowdTarget asks G.givenAway), but not
-- under a cam net (script_camNets.lua).
G.ASK = { see = 650, guard = 300, reach = 40, time = 6, range = 500, seconds = 30 }
local asking = setmetatable({}, { __mode = "k" }) -- intelligence officer -> { man, t }
local given = nil -- { x, y, t }
function G.givenAway(d) return given ~= nil and far(d, given) < G.ASK.range and not (G.netHides and G.netHides(d)) end

local function leftBehind(d, spy)
    if not (d.faction == "allied" and d.playerControlled == 1 and d.dead == 0 and (tonumber(d.health) or 0) > 0
        and d.health <= 10 and (tonumber(d.onFire) or 0) == 0 and not d.gsAsked and far(d, spy) < G.ASK.see) then return false end
    for _, o in ipairs(player.deployedTroops) do if yours(o) and far(o, d) < G.ASK.guard then return false end end
    return true
end

function G.askWounded(spy, dt)
    local A, a = G.ASK, asking[spy]
    if a and not leftBehind(a.man, spy) then asking[spy], a = nil, nil end
    if not a then
        for _, d in ipairs(player.deployedTroops) do if leftBehind(d, spy) then a = { man = d, t = A.time } asking[spy] = a break end end
    end
    if not a then return false end
    spy.targetx, spy.targety = a.man.x + 15, a.man.y
    G.hurry(spy)
    if far(spy, a.man) < A.reach then
        if a.t == A.time then say(spy, "Where are the others?!") end
        a.t = a.t - dt
        if a.t <= 0 then
            a.man.gsAsked, asking[spy] = true, nil
            given = { x = a.man.x, y = a.man.y, t = A.seconds }
            say(spy, "They're right there!!")
            for _, d in ipairs(player.deployedTroops) do
                if yours(d) and G.givenAway(d) then d.flagged = math.max(tonumber(d.flagged) or 0, A.seconds) end
            end
        end
    end
    return true
end

-- he keeps INTEL.place px from your line, whatever the game's brain thinks
function G.keepIntelBack(dt)
    if given then
        given.t = given.t - (dt or 0)
        if given.t <= 0 then given = nil end
    end
    for _, d in ipairs(player.deployedTroops) do
        if d.gsIntel and american(d) and not d.gsRout and d.coopSide ~= "L" and G.askWounded(d, dt or 0) then
            d.patrolTimer = math.max(tonumber(d.patrolTimer) or 0, 3)
        elseif d.gsIntel and american(d) and not d.gsRout and d.coopSide ~= "L" then
            local front = G.ownFrontLine()
            local place = front + G.INTEL.place
            if not d.gsIntelX or math.abs(d.gsIntelX - place) > G.INTEL.slack then
                d.gsIntelX, d.gsIntelY = place, math.max(60, math.min(660, d.y + randNbr(200) - 100))
            end
            d.targetx, d.targety = d.gsIntelX, d.gsIntelY
            d.patrolTimer = math.max(tonumber(d.patrolTimer) or 0, 3)
            if (tonumber(d.momentum) or 0) > 0 then d.momentum = 0 end
        end
    end
end

-- your artillery and planes ask this (ai.lua:6172 and on): true, and they come down on your own men
local vanillaCounterIntel = axisCounterIntel
function axisCounterIntel(...)
    if not on() then
        if vanillaCounterIntel then return vanillaCounterIntel(...) end
        return false
    end
    local d = G.intelMan()
    if not d or (tonumber(d.pinned) or 0) > 0 or d.gsRout or math.abs(d.x - G.ownFrontLine()) >= G.INTEL.reach
        or randNbr(100) > G.INTEL.catch then return false end
    say(d, "I have their fire orders!")
    if type(counterTell) == "function" then
        local plain = rawget(_G, "cautionTxt") -- (the game's words blame the SS, the Rangers here)
        cautionTxt = "CAUTION!! INTEL COUNTER INTELLIGENCE DIVERTED THIS CALL ON YOU!!" -- (owner's words, 2026-12-25)
        local ok, err = pcall(counterTell)
        cautionTxt = plain
        if not ok then error(err, 0) end
    end
    return true
end

local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    if not (G.paused and G.paused()) then
        G.updateOrders(dt)
        if on() then G.keepIntelBack(dt) end
    end
    return unpack(results)
end

return G
