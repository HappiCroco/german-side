-- =========================================================
-- germanSide: what a long war brings into a mission (plans/long-war.md; owner, 2026-12-28: "the longer it goes, the more
-- vehicles, the more units, the better gun")
-- Who the men are and what they carry: script_warForces.lua. Here is what goes with them, all of it worked out from the card
-- (W.force's dice), so every PC and the card itself say the same:
--   vehicles   one or two more in an ordinary mission, on the card (W.machines); your squad gets Panzerfausts for them
--   drop       some of the card's Americans jump in front of you instead of waiting on the field
--   scouts     some of them come out behind you
--   officer    one of them is one
--   police     MPs guard an HQ and a Bunker Line (the owner's idea: "its somewhat like a Base")
-- Nobody comes on top of the card's number, except what an HQ asks for (script_warPost.lua).
-- m.long = { drop = men, dropAt, scouts = men, scoutsAt, sent = vehicles, ids, police }
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war

W.BRINGS = {
    first = { 0, 20, 30, 45, 60 }, second = { 0, 0, 0, 10, 25 },  -- % a vehicle more, and another after it (by W.STAGES)
    kinds = { "m20", "greyhound", "m10", "sherman", "heavy" },
    which = { { 0, 0, 0, 0, 0 }, { 50, 40, 10, 0, 0 }, { 25, 25, 30, 20, 0 }, { 15, 20, 30, 35, 0 }, { 10, 15, 25, 40, 10 } },
    at = { 130, 240 }, ground = { 0.35, 0.6 },                    -- the second it comes, or your squad's share of the field
    fausts = { 0, 1, 2, 2, 3 },                                   -- for your squad, when there is one
    drop = { 3, 6, 10, 15, 20 }, scouts = { 3, 5, 8, 12, 15 },    -- % of the missions they fit in
    after = { 60, 90 },                                           -- the drop and the Scouts: after so many seconds, up to so many more
    police = { 2, 2, 2, 3, 3 }, bunker = { 2, 2, 3, 4, 4 },       -- MPs
}
-- (the nine missions of 2026-12-28 were on none of these three lists for a day: no vehicles, paratroopers or Scouts in three missions out of four)
local VEHICLES = { breakout = true, rearguard = true, counter = true, blitz = true, relief = true, points = true, demo = true, hold = true }
local DROPS = { breakout = true, counter = true, blitz = true, pilot = true, relief = true, raid = true, demo = true, guns = true }
-- They always say so first (FLANK.warn seconds). Where you go forward they come out behind you, well ahead of your start line. In a Rearguard they
-- come round one end of the trench, from the top or the bottom edge, never at the back line: your replacements walk in there (the owner's own,
-- 2026-12-28: "they literally got spawn camped to death"; then "I'm fine with enemy showing up on the back" and "I can't get my revenge because
-- you got rid of the fucking mechanic")
local SCOUTS = { rearguard = true, counter = true, pilot = true, breakout = true, raid = true, demo = true, guns = true }
W.SCOUTS_FROM = 2600 -- px: your squad has to be that far out
W.FLANK = { warn = 12, x = 130 } -- x: px before the trench (and out of the HQ tent's 450)
-- Co-op (owner, 2026-12-29: "add content to co-op, such as extra units, extra vehicles, extra things ... balance co-op around an extra number of players").
-- Until then a mission for four was the one for one man with more riflemen. By how many players there are, on top of what the days bring:
--   vehicles   more of theirs, for certain, already on day 1 (of the second column's kinds at least), in more missions than alone
--   tanks      our own that come along, where you go forward
--   units      % more for Rangers or gunners among them, for a drop and for Scouts behind you (script_warForces.lua asks too)
-- All of it on the card. The groups that attack a place you hold get bigger as well (W.groupSize).
W.TEAM = {
    vehicles = { 0, 1, 2 }, tanks = { 0, 1, 2 }, units = 15, skill = 5, health = 8, cut = 25, friends = 0.35, -- (three players at most: the co-op's net.MAX_SEATS)
    where = { raid = true, guns = true, houses = true, fallback = true }, -- (and VEHICLES. Not on an Escort's road, nor in the four units' own missions: they have their own rule)
    ours = { breakout = true, counter = true, relief = true, demo = true, guns = true, hold = true, points = true },
    gap = 60,                                                             -- s between two of theirs, from the third on
}
local function team(m) return math.max(1, math.min(#W.TEAM.vehicles, math.floor(tonumber(type(m) == "table" and m.players) or 1))) end
function W.teamTanks(m) return W.TEAM.ours[m.type] and W.TEAM.tanks[team(m)] or 0 end
function W.teamOdds(m) return (team(m) - 1) * W.TEAM.units end
-- skill and health more for each American: for every player past the first, and for those a full field had no room for (m.tough: script_coopWar.lua)
function W.teamMen(m)
    local n = team(m) - 1
    return n * W.TEAM.skill, n * W.TEAM.health + math.floor(W.TEAM.cut * (tonumber(type(m) == "table" and m.tough) or 0) + 0.5)
end
-- the computer's men beside you: fewer of them with every player who brings his own
function W.friendsFor(m, n)
    n = n or W.TYPES[m.type].friends
    return n == 0 and 0 or math.max(1, math.floor(n / (1 + W.TEAM.friends * (team(m) - 1)) + 0.5))
end
local SPAWN = { m20 = "spawnSdkfz222", greyhound = "spawnPuma", m10 = "spawnStug", sherman = "spawnPanzer", heavy = "spawnTiger" }
local NAME = { m20 = "M20", greyhound = "Greyhound", m10 = "M10", sherman = "Sherman", heavy = "heavy tank" }

local ORDER = { "sherman", "firefly", "heavy", "m10", "stuart", "greyhound", "m20", "m16", "halftrack" }
function W.vehicleName(kind, name, spawn) NAME[kind], SPAWN[kind] = name, spawn end -- (script_warAllies.lua: more kinds)

local function living(d) return d.dead ~= 1 and (tonumber(d.health) or 0) > 10 end
local function yours(d) return d.faction == "allied" and d.playerControlled == 1 and living(d) end
local function plain(d)
    return d.faction == "axis" and living(d) and (d.tag == "axis" or d.gsMain) and (d.spec == nil or d.spec == "") and d.masterSniper ~= 1 and not d.gsUsCommando
        and not d.gsRole and not d.gsRogue and d.pionier ~= 1
end
local function front()
    local x = 0
    for _, d in ipairs(player.deployedTroops) do if yours(d) then x = math.max(x, d.x) end end
    return x
end
local function length() return player.endLine == 99999 and tonumber(player.miniLine) or player.endLine end

-- W.force and the rest of the card's dice: { vehicles = { kinds }, drop, scouts } on top
local plainForce = W.force
function W.force(m)
    local force = plainForce(m)
    if not force then return nil end
    local B, stage, roll = W.BRINGS, W.stage(m), force.dice
    if not roll then -- (forced: W.try and the tests say it themselves)
        force.vehicles = force.vehicles or force.brings and VEHICLES[m.type] and W.brought(force, stage) or {} -- (brings: W.try)
        return force
    end
    local first, second, one, two, drop, scouts = roll(), roll(), roll(), roll(), roll(), roll()
    local function kind(dice, column)
        for i, share in ipairs(B.which[column or stage]) do
            if dice <= share then return B.kinds[i] end
            dice = dice - share
        end
    end
    force.vehicles = {}
    if VEHICLES[m.type] and first <= B.first[stage] then
        force.vehicles[1] = kind(one)
        if second <= B.second[stage] then force.vehicles[2] = kind(two) end
    end
    if (VEHICLES[m.type] or W.TEAM.where[m.type]) and m.type ~= "berlin" then
        for i, brought in ipairs(W.brought and W.brought(force, stage) or {}) do table.insert(force.vehicles, i, brought) end -- (the regiment's own: script_warAllies.lua)
        for _ = 1, W.TEAM.vehicles[team(m)] do force.vehicles[#force.vehicles + 1] = kind(roll(), math.max(2, stage)) end
    end
    local more = W.teamOdds(m)
    -- (the Airborne always jump, the Scouts always come round, where there is room for it)
    force.drop = DROPS[m.type] and (force.main == "airborne" or force.main ~= "scout" and drop <= B.drop[stage] + more) or false
    force.scouts = SCOUTS[m.type] and (force.main == "scout" or force.main ~= "airborne" and scouts <= B.scouts[stage] + more) or false
    -- (co-op: never neither, where one of them fits. They are among the card's men, not on top)
    if team(m) > 1 and not force.drop and not force.scouts then
        if DROPS[m.type] and (drop <= 50 or not SCOUTS[m.type]) then force.drop = true elseif SCOUTS[m.type] then force.scouts = true end
    end
    return force
end

-- ---------------------------------------------------------------- the words
-- "2 Shermans, 1 M10": the mission's own and what comes with the days. Three kinds don't fit on the card: "4 vehicles", and the
-- briefing names them (all: every kind)
function W.machines(m, all)
    local t, n, list, sum = W.TYPES[m.type], {}, {}, 0
    n.sherman = t.shermans or t.guns and 2 or t.tanks and 1 or 0
    local force = W.force(m)
    for _, kind in ipairs(force and force.vehicles or {}) do n[kind] = (n[kind] or 0) + 1 end
    for _, kind in ipairs(ORDER) do
        local name = NAME[kind] or kind
        if (n[kind] or 0) > 1 then name = kind == "firefly" and "Fireflies" or name .. "s" end
        if (n[kind] or 0) > 0 then list[#list + 1], sum = n[kind] .. " " .. name, sum + n[kind] end
    end
    if #list > 2 and not all then return sum .. " vehicles", true end
    return table.concat(list, ", ")
end

function W.faustsFor(m)
    local force = W.force(m)
    return force and #force.vehicles > 0 and math.max(1, W.BRINGS.fausts[W.stage(m)]) or 0 -- (for each player)
end

local plainRumour = W.rumour
function W.rumour(m, ...)
    local n, _, short = W.faustsFor(m), W.machines(m)
    return plainRumour(m, ...) .. (short and " They bring " .. W.machines(m, true) .. "." or "")
        .. (n > 0 and " You get " .. (n == 1 and "a Panzerfaust" or n .. " Panzerfausts") .. " against their armour." or "")
end

-- ---------------------------------------------------------------- the field
-- n of the plain riflemen furthest off are not on the field: they come later. How many it took
local function hold(n)
    local list = {}
    for _, d in ipairs(player.deployedTroops) do if plain(d) and not d.gsGuardX then list[#list + 1] = d end end -- (nobody who guards a place)
    n = math.min(n, math.max(3, math.floor(#list / 3)), #list)
    table.sort(list, function(a, b) return a.x > b.x end)
    local gone = {}
    for i = 1, n do gone[list[i]] = true end
    for i = #player.deployedTroops, 1, -1 do if gone[player.deployedTroops[i]] then table.remove(player.deployedTroops, i) end end
    return n
end

-- a plain man of theirs becomes their officer, with the health and the skill he had; false if he can't
function W.makeOfficer(d)
    if not plain(d) then return false end
    local health, skill = d.maxHealth, d.skill
    d.gsCrowd, d.gsMain, d.gsRanger, d.gsScout, d.tag = nil, nil, nil, nil, "axis"
    d.gsRegiment, d.modularVariant = nil, nil
    officify(d)
    d.maxHealth, d.health, d.skill = health, health, skill
    return true
end

local function guard(m, d)
    W.makePolice(m, d)
    d.gsGuardX, d.gsGuardY = d.x, d.y
end

-- a Bunker Line: a man in each bunker, then men in the trench. Those who stand there already: the doctrine may have emptied a bunker,
-- taken it or blown it up (script_doctrineKit.lua)
local function policeLine(m, n)
    local K = G.doctrineKit
    for _, b in ipairs(K.bunkers()) do
        for _, d in ipairs(K.americansIn(b)) do
            if n > 0 and plain(d) then guard(m, d) n = n - 1 break end
        end
    end
    for _, d in ipairs(player.deployedTroops) do
        if n > 0 and plain(d) and math.abs(d.x - m.line) < 60 then guard(m, d) n = n - 1 end
    end
end

-- an HQ: n of the plain men round the tent stand before it
local function policePost(m, n)
    local p, list = m.usHq, {}
    local spots = { { p.x - 110, p.y - 75 }, { p.x - 110, p.y + 75 }, { p.x + 100, p.y } }
    for _, d in ipairs(player.deployedTroops) do if plain(d) and math.abs(d.x - p.x) < W.POST.reach then list[#list + 1] = d end end
    table.sort(list, function(a, b) return math.abs(a.x - p.x) < math.abs(b.x - p.x) end)
    for i = 1, math.min(n, #list) do
        W.stand(list[i], spots[i][1], spots[i][2])
        guard(m, list[i])
    end
end

local plainField = W.setField
function W.setField(m, ...)
    local results = { plainField(m, ...) }
    local force = W.force(m)
    if not force or m.type == "berlin" then return unpack(results) end
    local B, stage, t = W.BRINGS, W.stage(m), W.TYPES[m.type]
    m.long = { sent = 0, ids = {} }
    if m.type == "bunker" then policeLine(m, B.bunker[stage]) end
    if not (t.hold or t.waves) then
        if force.officer then
            for _, d in ipairs(player.deployedTroops) do
                if W.makeOfficer(d) then break end
            end
        end
        if force.drop then
            m.long.drop, m.long.dropAt = hold(W.groupSize(m, 3 + randNbr(5))), B.after[1] + randNbr(B.after[2])
        end
        if force.scouts then
            m.long.scouts, m.long.scoutsAt = hold(W.groupSize(m, 3 + randNbr(5))), B.after[1] + randNbr(B.after[2])
        end
    end
    for _, kind in ipairs(force.vehicles) do -- (who rides in a half-track is one of the card's men)
        if kind == "halftrack" and not (t.hold or t.waves) then m.long.ride = (m.long.ride or 0) + hold(B.riders) end
    end
    for k = 1, W.teamTanks(m) do -- (co-op: a Panzer IV, a StuG; they stay for the whole mission)
        W.vehicle(k == 2 and spawnM10 or spawnStuart, 330 - (k % 2) * 160, k == 1 and 250 or 470)
        if k == 1 and not t.tanks then anounceStuff("Our tanks are coming with you!") end
    end
    -- (in front of them, no more than there are men without one; in co-op as many for every player)
    local left, without = W.faustsFor(m) * (m.players or 1), 0
    for _, d in ipairs(W.squad()) do if living(d) and (tonumber(d.lootFaust) or 0) == 0 then without = without + 1 end end
    W.layOut(W.copies("panzerFaust", math.min(left, without)), nil, m)
    return unpack(results)
end

-- ---------------------------------------------------------------- while it is fought
local function B_RIDERS() return W.BRINGS.riders or 4 end
local function vehicle(m, kind)
    local before, gainz = #player.deployedVehicles, player.gainz
    player.gainz = math.max(tonumber(gainz) or 0, 100) -- (the game holds some back early in a campaign and sends a motorbike)
    _G[SPAWN[kind]]()
    player.gainz = gainz
    if #player.deployedVehicles == before then return end
    local v = player.deployedVehicles[#player.deployedVehicles]
    v.x = length() + 300 -- (as W.shermans)
    v.targetx, v.operationalTimer = v.x, 1200
    if W.dressMachine then
        local riders = kind == "halftrack" and math.min(B_RIDERS(), tonumber(m.long.ride) or B_RIDERS()) or 0
        if m.long.ride then m.long.ride = m.long.ride - riders end
        W.dressMachine(v, kind, riders, m)
    end
    m.long.ids[#m.long.ids + 1] = v.id
end

local function later(action, timer, a1, a2)
    local list = player.delayedAction
    list[#list + 1] = { action = action, timer = timer, arg1 = a1 or 0, arg2 = a2 or 0, arg3 = 0, arg4 = 0, arg5 = 0 }
end

-- they come down 300 to 1300 px in front of you; with no planes about they walk in from the far end
local function drop(n, x)
    if randNbr(100) <= (tonumber(player.bcModAxisNoAir) or 0) then
        for _ = 1, n do createParaFJ(length() - 200 + randNbr(150), 60 + randNbr(600)) end
        return
    end
    later("playJunkerSound", 0.1)
    for k = 1, n do later("createFJParachute", 6 + k * 0.5, math.min(length() - 600, x + 800), 0) end
end

local function scouts(n, x)
    local y = randNbr(2) == 1 and 60 or 60 + 660 - n * 70
    for k = 1, n do
        spawnAxisTroops(x - 1200 + randNbr(80), y + k * 60, "")
        local d = player.deployedTroops[#player.deployedTroops]
        d.tag, d.name, d.spec, d.momentum, d.speed, d.gsScout = "jager", "Scout", "", 10, 95, true -- (gsScout: Classic's too, script_blitz.lua)
        weaponCreator(d.weapon, randNbr(100) <= 75 and "g33" or "k98")
    end
    anounceStuff("Scouts behind us!")
end

-- The Scouts of a Rearguard are one of its groups of four, the middle one: they wait far below the field (as the men in the air do, W.jump) and
-- come out at one end of the trench. L.flank = { at, top, ids }
local function flankSecond(m, L)
    local F = L.flank
    local men = {}
    for _, d in ipairs(player.deployedTroops) do for _, id in ipairs(F.ids) do if d.id == id and d.dead ~= 1 then men[#men + 1] = d end end end
    for i, d in ipairs(men) do
        if m.clock >= F.at then
            W.stand(d, W.TYPES[m.type].at + W.FLANK.x + (i % 2) * 60, F.top and 30 + i * 22 or 690 - i * 22)
            d.flagged = 20
        else
            d.x, d.y, d.targetx, d.targety = 3200, 10000, 3200, 10000
        end
    end
    if m.clock >= F.at then
        L.flank = nil
        if #men > 0 then anounceStuff("Here they are, at the " .. (F.top and "top!" or "bottom!")) end
    end
end

function W.longSecond(m)
    local L, B = m.long, W.BRINGS
    if type(L) ~= "table" or m.done or m.failed or m.air then return end
    local force, stage, x = W.force(m), W.stage(m), front()
    if x == 0 then return end
    local n = L.sent + 1
    -- (from the third on, co-op: one after the other, by the clock alone)
    if force.vehicles[n] and (B.at[n] and (m.clock >= B.at[n] or m.type ~= "fallback" and x >= length() * B.ground[n]) or not B.at[n] and m.clock >= (L.lastAt or 0) + W.TEAM.gap) then
        L.sent, L.lastAt = n, m.clock
        vehicle(m, force.vehicles[n])
    end
    if W.TYPES[m.type].hold and m.clock % 3 == 0 then -- (up to the trench, not at a front line it can't see: as in Berlin)
        for _, v in ipairs(player.deployedVehicles) do
            for _, id in ipairs(L.ids) do
                if v.id == id and v.dead ~= 1 and math.abs((v.targetx or v.x) - v.x) < 15 then v.targetx = math.max(W.TYPES[m.type].at + 600, v.x - 450) end
            end
        end
    end
    if (L.drop or 0) > 0 and m.clock >= L.dropAt then
        drop(L.drop, x)
        L.drop = nil
    end
    if (L.scouts or 0) > 0 and m.clock >= L.scoutsAt and x > W.SCOUTS_FROM then
        if not L.warned then
            L.warned, L.scoutsAt = true, m.clock + W.FLANK.warn
            anounceStuff("Scouts are working round behind us! " .. W.FLANK.warn .. " seconds!")
        else
            scouts(L.scouts, x)
            L.scouts = nil
        end
    end
    if L.flank then flankSecond(m, L) end
    -- MPs of an HQ, once it is found (W.findPost)
    if type(m.usHq) == "table" and not L.police then
        L.police = true
        policePost(m, B.police[stage])
    end
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and living(d) and d.pinned == 0 then
            if d.gsGuardX then
                if math.abs(d.x - d.gsGuardX) > 60 or math.abs((d.targetx or d.x) - d.gsGuardX) > 60 then d.targetx, d.targety = d.gsGuardX, d.gsGuardY end
            elseif d.gsScout and m.clock % 4 == 0 and W.idle(d) then
                local best
                local function gap(o) return math.sqrt((o.x - d.x) ^ 2 + (o.y - d.y) ^ 2) end
                for _, o in ipairs(player.deployedTroops) do if yours(o) and (not best or gap(o) < gap(best)) then best = o end end
                -- (a whole mission of Scouts: those far out wait until you are nearer)
                if best and d.y < 5000 and math.abs(best.x - d.x) > 350 and (not d.gsMain or gap(best) < 1600) then d.targetx, d.targety = d.x + (best.x > d.x and 1 or -1) * 220, math.max(40, math.min(680, d.y + (best.y - d.y) / 3)) end
            end
        end
    end
end

local plainSecond = W.second
function W.second(m, ...)
    W.longSecond(m)
    local waves, before, force = m.waves, #player.deployedTroops, m.type == "rearguard" and W.force(m)
    local results = { plainSecond(m, ...) }
    if force and force.scouts and type(m.long) == "table" and m.waves == waves + 1 then
        local all = math.ceil(W.holding(m) / W.groupSize(m, W.TYPES[m.type].group or W.GROUP))
        if m.waves == math.max(2, math.floor(all / 2) + 1) then
            local F = { at = m.clock + W.FLANK.warn, top = randNbr(2) == 1, ids = {} }
            for i = before + 1, #player.deployedTroops do
                local d = player.deployedTroops[i]
                if plain(d) then
                    d.tag, d.name, d.speed, d.gsScout, d.gsCrowd = "jager", "Scout", 95, true, nil
                    weaponCreator(d.weapon, "g33")
                    F.ids[#F.ids + 1] = d.id
                end
            end
            if #F.ids > 0 then
                m.long.flank = F
                flankSecond(m, m.long)
                anounceStuff("Scouts are coming round the " .. (F.top and "top" or "bottom") .. "! " .. W.FLANK.warn .. " seconds!")
            end
        end
    end
    return unpack(results)
end

-- For a rematch, from the console on the missions page: today's first card becomes the owner's Rearguard of 2026-12-28, the same men on it.
--   germanSide.war.revenge()
function W.revenge()
    local war = type(player) == "table" and player.gsWar
    if not (W.on() and war and war.offers and war.offers[1]) or war.stand or player.ui_gameStarted == 1 then return "Open a German war's missions first" end
    war.offers[1] = { type = "rearguard", map = 132, level = 4, friend = "vg", us = 23, day = 44, ambush = 20, forced = { main = "29th", unit = "ranger" } }
    return "The first card is that Rearguard. Get them."
end

-- The game's own ambush stays as it is (spawnJagers): the Americans you left alive in earlier missions (player.jagers) come out 1200 px behind the
-- foremost of your men, all at once, with no warning. Owner, 2026-12-28, after about twenty of them: "keep it 20. I'm gonna kill them all" - and
-- "I have to push the 29 so I have more time against the scouts". The rematch has them for certain, when the game would send them (3 to 6 minutes).
local fieldBefore = W.setField
function W.setField(m, ...)
    local results = { fieldBefore(m, ...) }
    if tonumber(m.ambush) then
        player.jagers = math.max(tonumber(player.jagers) or 0, m.ambush)
        later("spawnJagers", 180 + randNbr(180), m.ambush)
    end
    return unpack(results)
end

return W
