-- =========================================================
-- germanSide: what the Feldgendarmerie's own 36 steps do (their words and prices: script_doctrineData.lua). script_doctrine.lua holds the rules and
-- calls in here (Doc.hooks), script_doctrineKit.lua what several units share. A line elsewhere: YOU, STAY HERE, WARM COATS and EVERY LAST MAN in
-- script_warMissions.lua (W.OWN.road), MOTOR POOL in script_doctrineData.lua (M.LOWER).
-- Prisoners were Classic's until now (script_spoils.lua: TP). Here they are the unit's own: an American wounded or pinned beside one of them is off
-- the field, and what he is worth is up to the steps.
--   F.take(captor, american, m)     F.cars()   the car and the halftracks that go with the squad
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, Doc, K = G.war, G.doctrine, G.doctrineKit
local H, ACTS, ON_SPOT = Doc.hooks, Doc.ACTS, Doc.ON_SPOT
local mine, squad, standing = Doc.mine, Doc.squad, Doc.standing
local now, apart, up, low = K.now, K.apart, K.up, K.low
local function knows(name) return W.knows(name) end
local function ours() return W.on() and W.unitOf().id == "feld" end

local F = {
    way = 20, slow = 33, line = 170,       -- THIS WAY!: s; CHECKPOINT: % slower, px
    minute = 60, company = 3,              -- EVERY LAST MAN: s; NEW COMPANY: men
    close = 120, hurt = 0.5, shout = 400,  -- HANDS UP!: px, his health; SURRENDER!: px
    show = 20, flag = 200, flagged = 5,    -- QUESTIONS: s; WHITE FLAG: px, s
    talk = 3, five = 5, friends = 3,       -- HE TALKED: men; EXCHANGE, NEW FRIENDS: prisoners, men
    longer = 60, halt = 20, stragglers = 2, riders = 4, -- FULL TANK, HALT!: s; men
    food = 20, room = 300, up = 10,        -- BIGGER MEN; ROOM TO ROOM: px, skill
    behind = 15, half = 50, hide = 350,    -- BEHIND ME!: s, %, px
    plate = 3, feet = 2, help = 300,       -- BREASTPLATE: bullets; ON YOUR FEET: s, px
    shoulder = 20, third = 67,             -- SHOULDER TO SHOULDER: s, %
    still = 3, rise = 10,                  -- STILL STANDING: men, s
    front = 220, down = 3, again = 12,     -- FROM THE FRONT: px, s; the same man again after so many s
    warned = 5, warning = 10,              -- WARNING SHOT: men, s
    truck = 400, boards = 250, ride = 50,  -- PRISONER TRUCK, RUNNING BOARDS: px, %
    coat = 25, coats = 160,                -- WALL OF COATS: %, px
}
G.FELD_STEPS = F
local BARS = { sandBags = true, barricade = true, entanglement = true }

H.health[#H.health + 1] = function() return ours() and knows("BIGGER MEN") and F.food or 0 end

-- ---------------------------------------------------------------- your car
function F.cars() local list = {} for _, v in ipairs(K.vehicles("allied")) do if v.gsCar or v.tag == "halfTrack" then list[#list + 1] = v end end return list end
local function nearCar(d, px) return K.nearest(F.cars(), d, px) end
-- the game sends its own vehicles ahead of the front line (tankAI); one of these stays beside the squad, or where it was put (gsPost)
local function drive(v, men)
    local x, y
    if v.gsPost then x, y = v.gsPost.x, v.gsPost.y
    elseif #men > 0 then
        x, y = K.middle(men)
        x, y = x + 20, low(y > 360 and y - 150 or y + 150)
    end
    if not x then return end
    if math.abs(v.x - x) > 160 or math.abs(v.y - y) > 200 then v.targetx, v.targety = x, y else v.targetx, v.targety = v.x, v.y end
    v.temporaryStop = math.min(tonumber(v.temporaryStop) or 0, 1)
end
local function car(spawn, x, y, post)
    spawn()
    local v = player.deployedVehicles[#player.deployedVehicles]
    v.x, v.y, v.targetx, v.targety, v.operationalTimer = x, y, x, y, 999 -- (999: for good)
    v.gsCar, v.gsPost = true, post and { x = x, y = y } or nil
    return v
end

-- ---------------------------------------------------------------- prisoners
function F.ready(e, all) -- wounded or pinned (the machine gunner of a bunker too)
    return up(e) and not e.gsCaptured and (e.health <= (tonumber(e.maxHealth) or 100) * F.hurt or (tonumber(e.pinned) or 0) ~= 0)
end
function F.take(captor, e, m)
    local worth = knows("PRISONER TRUCK") and nearCar(captor, F.truck) and 2 or 1
    local before = m.prisoners or 0
    local x, y, level = e.x, e.y, math.max(1, tonumber(captor.level) or 1)
    e.gsCaptured, e.gsPockets, e.gsCalm, e.gsDown = true, true, nil, nil
    floatyText(captor, worth == 2 and "Hände hoch! (2)" or "Hände hoch!")
    Doc.sound("buffSoundTPCashed")
    -- off the field, the way the game takes a man off at its left edge (script_spoils.lua)
    e.x, e.y, e.targetx, e.targety, e.dead, e.health = 10000, 10000, 10000, 10000, 1, 0
    m.prisoners = before + worth
    giveXp(captor, (tonumber(e.maxHealth) or 100) / 10 * (knows("GOOD WORK") and 2 or 1) / level) -- (a man shot from full health: this much)
    if knows("QUESTIONS") then
        m.questions = now() + F.show
        Doc.second(m)
    end
    if knows("WHITE FLAG") then for _, o in ipairs(K.foes()) do if apart(o, { x = x, y = y }) < F.flag then K.pin(o, F.flagged) end end end
    if before < F.five and m.prisoners >= F.five and (knows("EXCHANGE") or knows("NEW FRIENDS")) then anounceStuff("5 prisoners!") end
end

-- ---------------------------------------------------------------- the men
H.bonus[#H.bonus + 1] = function(d, want, m)
    if not m or not ours() then return end
    local t = now()
    if m.way and t < m.way then want.moveBonus = want.moveBonus + 33 end
    if knows("ROOM TO ROOM") and K.nearest(K.foes(), d, F.room) then want.skillBonus = want.skillBonus + Doc.asPercent(d, F.up) end
    if m.behindMe and t < m.behindMe then want.damageResist = want.damageResist + F.half end
    if m.shoulder and t < m.shoulder then want.damageResist = want.damageResist + F.third end
    if knows("FROM THE FRONT") and (tonumber(d.moving) or 0) == 1 then want.pinResist = 100 end
    if knows("RUNNING BOARDS") and nearCar(d, F.boards) then want.moveBonus = want.moveBonus + F.ride end
    if knows("WALL OF COATS") and F.covered(d) then want.damageResist = want.damageResist + F.coat end
end
function F.covered(d) -- one of yours stands between him and them
    for _, o in ipairs(standing()) do if o ~= d and o.x > d.x + 15 and o.x - d.x < F.coats and math.abs(o.y - d.y) < 80 then return true end end
    return false
end

-- BREASTPLATE: bullets of men and of vehicles
local function plated(d)
    if not (mine(d) and ours() and knows("BREASTPLATE") and W.mission()) or (tonumber(d.gsPlate) or 0) >= F.plate then return false end
    d.gsPlate = (tonumber(d.gsPlate) or 0) + 1
    floatyText(d, "*clang*")
    return true
end
local vanillaHit = soldierHit
function soldierHit(shooter, target, ...)
    if plated(player.deployedTroops[convertedId(target)]) then return end
    return vanillaHit(shooter, target, ...)
end
local vanillaHit2 = soldierHit2
function soldierHit2(shooter, target, ...)
    if plated(player.deployedTroops[target]) then return end
    return vanillaHit2(shooter, target, ...)
end

K.lives[#K.lives + 1] = function(_, m)
    if ours() and knows("STILL STANDING") and (m.stood or 0) < F.still then
        m.stood = (m.stood or 0) + 1
        return F.rise
    end
end

-- ---------------------------------------------------------------- a mission begins, and ends
K.extra.feld = function(_, t) if knows("STRAGGLERS") then t.friends = t.friends + F.stragglers end end

H.start[#H.start + 1] = function(m)
    if not ours() then return end
    local war, at, men = player.gsWar, W.TYPES[m.type].at, standing()
    m.prisoners, m.questions, m.way, m.behindMe, m.shoulder, m.stood = 0, nil, nil, nil, nil, 0
    for _, d in ipairs(squad()) do d.gsPlate = nil end
    for _, v in ipairs(player.deployedVehicles) do v[Doc.mark("gsHere")] = true end
    local x, y = 100, 360
    if #men > 0 then x, y = K.middle(men) end
    if knows("SANDBAGS") and (m.type == "road" or m.type == "rearguard") then
        local wall = m.type == "road" and 2335 or at + 170 -- (a second row behind the first; no trees on top of it)
        for i = #player.forest, 1, -1 do if math.abs(player.forest[i].x - wall) < 40 + (tonumber(player.forest[i].radius) or 0) then table.remove(player.forest, i) end end
        Doc.placed(function() for _, wy in ipairs(m.type == "road" and { 100, 240, 480, 620 } or { 150, 360, 570 }) do createSandBagWall(wall, wy) end end)
    end
    if m.type == "road" and knows("PARKED ACROSS") then car(spawnHalfTrack, 2600, 360, true) end
    if knows("OWN CAR") then car(knows("BIGGER CAR") and spawnM20 or spawnJeep, math.max(120, x - 130), low(y > 360 and y - 150 or y + 150)) end
    if knows("THE HALFTRACK") then
        car(spawnHalfTrack, math.max(140, x - 260), 360)
        K.come(F.riders, "wehr", math.max(60, x - 220))
    end
    if war.saved then -- (NEW COMPANY)
        war.saved = nil
        K.come(F.company, "wehr", at and at - 90 or 60)
        anounceStuff("Three of the men you saved are with you")
    end
    if war.friends then -- (NEW FRIENDS)
        war.friends = nil
        for k = 1, F.friends do
            K.come(1, "wehr", at and at - 60 or 60)
            player.deployedTroops[#player.deployedTroops].name = ({ "Miller", "Kowalski", "Schmidt" })[k]
        end
        anounceStuff("Three of your prisoners fight on your side now")
    end
end

local plainAnswered = W.answered
function W.answered(offer, ...)
    local m = plainAnswered(offer, ...)
    if ours() and type(player.gsWar) == "table" and player.gsWar.talked and knows("HE TALKED") then m.us = math.max(4, m.us - math.min(F.talk, tonumber(player.gsWar.talked) or 0)) end
    return m
end

-- a man who was buried comes home: his grave and his letter go
local function home(d)
    d.dead, d.health, d.state, d.pinned, d.called, d.onFire, d.noBleed, d.gsUpAt = 0, d.maxHealth, "idle", 0, 0, 0, 0, nil
    for i = #player.cimetery, 1, -1 do if player.cimetery[i] == d or d.id and player.cimetery[i].id == d.id then table.remove(player.cimetery, i) end end
    for _, k in ipairs({ "letterHome", "letterMemory", "letterMission", "letterScene", "letterIncident", "letterService", "dateOfDeath", "locationOfDeath", "yearOfDeath" }) do d[k] = nil end
end
local plainEnd = W.endDay
function W.endDay(war, kind, won, ...)
    if war ~= player.gsWar or not ours() then return plainEnd(war, kind, won, ...) end
    local m, before = W.mission(), war.front
    local taken, extra = type(m) == "table" and tonumber(m.prisoners) or 0, type(m) == "table" and tonumber(m.extra) or 0
    local results = { plainEnd(war, kind, won, ...) }
    war.talked = taken > 0 and knows("HE TALKED") and math.min(F.talk, taken) or nil
    war.friends = taken >= F.five and knows("NEW FRIENDS") or nil
    if won and kind == "road" then
        if knows("NEW COMPANY") then war.saved = true end
        if extra > 0 then war.front = math.max(5, war.front - extra) end
    end
    if not won and knows("HELD") and war.front > before then war.front, war.over = before + math.floor((war.front - before) / 2), nil end
    if knows("EXCHANGE") then
        war.prisoners = (tonumber(war.prisoners) or 0) + taken
        while war.prisoners >= F.five do
            local best
            for _, d in ipairs(Doc.six()) do
                if (tonumber(d.health) or 0) <= 0 and (not best or (tonumber(d.xp) or 0) > (tonumber(best.xp) or 0)) then best = d end
            end
            if W.ctx and best then -- (co-op: his own game has buried him already; a man with much experience comes instead, as the SS's SIX AGAIN)
                war.prisoners, war.veteran = war.prisoners - F.five, true
                break
            end
            if not best then
                war.prisoners = math.min(war.prisoners, F.five * 2 - 1) -- (nobody to bring back: they wait, but not for ever)
                break
            end
            war.prisoners = war.prisoners - F.five
            home(best)
            war.exchanged = best.name
        end
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- once a second
local function call(m, px, most) -- whoever can be taken by one of yours within px
    local n = 0
    for _, d in ipairs(standing()) do
        if (tonumber(d.pinned) or 0) == 0 then
            for _, e in ipairs(K.foes()) do
                if (not most or n < most) and F.ready(e) and apart(e, d) < px then
                    F.take(d, e, m)
                    n = n + 1
                end
            end
        end
    end
    return n
end

H.second[#H.second + 1] = function(m)
    if not ours() or type(m.prisoners) ~= "number" then return end
    local men, t = standing(), now()
    if player.gsWar.exchanged then
        anounceStuff(player.gsWar.exchanged .. " is back. He was exchanged for your prisoners")
        player.gsWar.exchanged = nil
    end
    if knows("FROM THE FRONT") then
        for _, d in ipairs(men) do
            if (tonumber(d.moving) or 0) == 1 then
                for _, e in ipairs(K.foes()) do
                    if apart(e, d) < F.front and t >= (tonumber(e.gsFaced) or 0) then
                        e.gsFaced = t + F.again
                        K.pin(e, F.down)
                    end
                end
            end
        end
    end
    if knows("HANDS UP!") then call(m, F.close, 2) end
    if m.questions then
        if t >= m.questions then m.questions = nil
        else
            for _, e in ipairs(K.foes()) do
                e.flagged = math.max(tonumber(e.flagged) or 0, 3)
                if hasBuffByTag("stealth", e) or hasBuffByTag("camo", e) then unstealth(e) end
            end
        end
    end
    local bars = {}
    if knows("CHECKPOINT") then for _, p in ipairs(player.placeables) do if BARS[p.name] then bars[#bars + 1] = p end end end
    for _, e in ipairs(player.deployedTroops) do if e.faction == "axis" then e.gsSlow = #bars > 0 and up(e) and K.nearest(bars, e, F.line) and F.slow or nil end end
    -- the others on your side, teammates' men among them
    local way, behind, coats, feet = m.way and t < m.way, m.behindMe and t < m.behindMe, knows("WALL OF COATS"), knows("ON YOUR FEET")
    if way or behind then
        for _, o in ipairs(K.rest()) do
            if way then K.lift(o, "this way", { moveBonus = 33 }) end
            if behind and K.nearest(men, o, F.hide) then K.lift(o, "behind them", { stealth = 100 }) end
        end
    end
    if coats then for _, o in ipairs(K.rest("WALL OF COATS")) do if F.covered(o) then K.lift(o, "wall of coats", { damageResist = F.coat }) end end end
    if feet then
        for _, o in ipairs(player.deployedTroops) do
            if o.faction == "allied" and up(o) then
                if (tonumber(o.pinned) or 0) == 0 then o.gsPinned = nil
                elseif not o.gsPinned then o.gsPinned = t
                elseif t - o.gsPinned >= F.feet and (mine(o) or K.nearest(men, o, F.help)) then
                    o.gsPinned, o.pinned, o.state, o.stateTimer, o.actionTimer = nil, 0, "idle", 0, 0.2
                end
            end
        end
    end
    -- STILL STANDING: one who is down, not dead (K.lives has the others)
    if knows("STILL STANDING") then
        for _, d in ipairs(squad()) do
            if d.health > 0 and d.health <= 10 and not d.gsUpAt and (m.stood or 0) < F.still then d.gsUpAt, m.stood = t + F.rise, (m.stood or 0) + 1 end
        end
    end
    for _, v in ipairs(player.deployedVehicles) do
        if v.faction == "allied" and v.dead ~= 1 then
            if v.gsCar then drive(v, men)
            elseif not v[Doc.mark("gsHere")] then
                v[Doc.mark("gsHere")] = true
                if knows("FULL TANK") and (tonumber(v.operationalTimer) or 999) < 999 and not v.gsLonger then v.operationalTimer, v.gsLonger = v.operationalTimer + F.longer, true end
            end
        end
    end
end
H.frame[#H.frame + 1] = function(m)
    if ours() and m.shoulder and now() < m.shoulder then for _, d in ipairs(standing()) do d.targetx, d.targety = d.x, d.y end end
end

-- ---------------------------------------------------------------- the actions
ACTS["THIS WAY!"] = function(men, m)
    m.way = now() + F.way
    for _, d in ipairs(men) do if d.pinned ~= 0 then d.pinned, d.state, d.stateTimer, d.actionTimer = 0, "idle", 0, 0.2 end end
    Doc.second(m)
    return true
end
ACTS["SURRENDER!"] = function(_, m)
    if call(m, F.shout) == 0 then return false, "Nobody near them is wounded or pinned" end
    return true
end
ACTS["HALT!"] = function(men)
    if #K.vehicles() == 0 then return false, "They have no vehicle here" end
    return Doc.aim("HALT!", men, "Click the American vehicle")
end
ON_SPOT["HALT!"] = function(x, y)
    local v = K.nearest(K.vehicles(), { x = x, y = y }, 140)
    if not v then
        Doc.sound("poop")
        anounceStuff("No vehicle of theirs is there")
        return false
    end
    v.immobilized = math.max(tonumber(v.immobilized) or 0, F.halt)
    floatyText(v, "Halt!")
end
ACTS["BEHIND ME!"] = function(_, m)
    m.behindMe = now() + F.behind
    Doc.second(m)
    return true
end
ACTS["SHOULDER TO SHOULDER"] = function(_, m)
    m.shoulder = now() + F.shoulder
    Doc.second(m)
    return true
end
ACTS["WARNING SHOT"] = function(men)
    local x, y = K.middle(men)
    local list = K.foes()
    for i = #list, 1, -1 do if apart(list[i], { x = x, y = y }) > 1280 then table.remove(list, i) end end
    if #list == 0 then return false, "Nobody is near enough" end
    table.sort(list, function(a, b) return apart(a, { x = x, y = y }) < apart(b, { x = x, y = y }) end)
    for i = 1, math.min(F.warned, #list) do K.pin(list[i], F.warning) end
    Doc.sound("coltSound")
    return true
end

return F
