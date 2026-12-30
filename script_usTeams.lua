-- =========================================================
-- germanSide: American teams that think (plans/us-side.md, step 3; owner, 2026-12-25)
-- In Classic an attacker walks forward when somebody is ahead of him and looks for cover when nobody is: they come in one by one.
-- From wave TEAMS.from, 4 or 5 plain riflemen who are near each other become a team (a machine gunner may be one of them):
-- 1. They pick a side: of five lanes across the field the one that the fewest of your men can see into.
-- 2. "form": they come together on that lane as they walk, and nobody runs ahead of the others.
-- 3. "bound": from TEAMS.fight px off your nearest man, one half stops and shoots (G.standAndFire, as an officer's men do) while the
--    other half sprints forward, then the other way round. A machine gunner always covers. (Attackers only fire standing still:
--    script_usOfficers.lua.) Close to your men the game's own brain has them back. TEAMS.rushing teams do so at a time; the others
--    stand off and shoot. A near miss stops a sprint (TEAMS.nerve), so your machine guns can hold them.
--    How far off and how fast was measured (tests/usSideFights): bounding all the way from 950 px got them shot one by one, your 20
--    men lost 10 where a crowd without teams killed 14.
-- 4. A team that has lost half its men goes back, to a barricade or bunker of theirs if one is near, and waits a while there
--    for others to make a new team with.
-- What stands above it, man by man: an officer's order, a bipod, a work he holds, a rout. While he has one of those his
-- team leaves him be.
-- Teams live here and not on the men, so nothing of them goes into a save or over the wire: after loading they form anew.
-- Host only in co-op, and not for the men its defense sends round your back (coopSide "L").
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.TEAMS = {
    from = 15, size = 5, least = 4, gather = 450, far = 650,   -- who: this near each other (along the field), this far from your line
    lanes = { 90, 220, 350, 480, 610 }, laneSee = 800, laneKeep = 10,
    start = 950, spread = 45, together = 200,                  -- the lanes are looked at from here; px between two men; how far one may be ahead
    fight = 650, step = 170, bound = 2, boundMax = 5, close = 300, -- bounding from here on: px a bound, s at least and at most; this near they are let go
    sprint = 1.4, sprintMost = 80, nerve = 0,                  -- x his own speed on a bound and on the way back, px a second at most; 0: a near miss stops him
    rushing = 2, rushGap = 6, rushTime = 30,                   -- this many teams go in at once, s between two of them; after rushTime one no longer counts
    lost = 0.5, back = 450, backTime = 12, wait = 25, rest = 30, -- s: on the way back, waiting for others, before a man let go joins another
    check = 0.25,
}

local function on()
    if not (G.active and G.active() and type(player) == "table" and player.gameType == 1 and player.mnb2SubGame ~= 8
        and type(player.deployedTroops) == "table") then return false end
    local coop = rawget(_G, "mnbCoop")
    return not (type(coop) == "table" and type(coop.battle) == "table" and coop.battle.viewing)
end

local function american(d) return d.faction == "axis" and d.dead == 0 and (tonumber(d.health) or 0) > 10 and not d.gsCaptured end
local function yours(d) return d.faction == "allied" and d.dead == 0 and (tonumber(d.health) or 0) > 10 end
local function far(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end

local weak = { __mode = "k" }
G.teams = {}
local teamOf = setmetatable({}, weak)  -- man -> his team
local orders = setmetatable({}, weak)  -- man -> { x, y }, held to every frame
local rests = setmetatable({}, weak)   -- man -> the clock's time from which he may join a team
local clock = 0

-- somebody else has him right now
local function busy(d)
    return d.gsRout or d.gsRun or d.gsStand or d.gsHold or d.gsHolding or d.gsWork or d.gsAway or (tonumber(d.onFire) or 0) > 0
end

local function plain(d)
    return american(d) and d.tag == "axis" and (d.spec == nil or d.spec == "" or d.gsGunner) and d.coopSide ~= "L" and d.pionier ~= 1
        and not (d.gsRole or d.gsIntel or d.gsEngineer or d.gsTankHunter or d.gsUsCommando or d.gsEliteKit or d.gsPostX or d.gsRogue or d.modularVariant)
end

-- ---------------------------------------------------------------- 1. which side
-- how many of your men look into each lane, between your line and where the team gathers
function G.laneSeen(y, front, men, world)
    local T, seen = G.TEAMS, 0
    for x = front + 200, front + T.start, 250 do
        for _, m in ipairs(men) do
            if (m.x - x) ^ 2 + (m.y - y) ^ 2 < T.laneSee ^ 2 and G.sees(x, y, m.x, m.y, world) then seen = seen + 1 end
        end
    end
    return seen
end

-- (looking down the lanes costs some milliseconds: 8 of your men stand for all, and the answer is good for T.laneKeep seconds,
-- since the teams of a wave form together)
local lanes = nil -- { at, seen = { [y] = n } }
local function lookDownLanes()
    local T, front, all, men = G.TEAMS, G.ownFrontLine(), {}, {}
    for _, d in ipairs(player.deployedTroops) do if yours(d) then all[#all + 1] = d end end
    table.sort(all, function(a, b) return a.y < b.y end)
    for i = 1, math.min(8, #all) do men[i] = all[math.floor((i - 0.5) * #all / math.min(8, #all)) + 1] end
    local world = G.sightWorld()
    lanes = { at = clock, seen = {} }
    for _, y in ipairs(T.lanes) do lanes.seen[y] = G.laneSeen(y, front, men, world) / math.max(1, #men) end
end

function G.pickLane()
    local T = G.TEAMS
    if not lanes or clock - lanes.at > T.laneKeep or clock < lanes.at then lookDownLanes() end
    local best, least
    for _, y in ipairs(T.lanes) do
        local n = lanes.seen[y] + randNbr(100) / 100
        for _, t in ipairs(G.teams) do if t.lane == y then n = n + 1.5 end end -- (not two teams down one lane if there is another)
        if not least or n < least then best, least = y, n end
    end
    return best
end

-- ---------------------------------------------------------------- making and ending a team
local function living(team)
    local list = {}
    for _, d in ipairs(team.men) do if teamOf[d] == team and american(d) and not d.gsRout then list[#list + 1] = d end end
    return list
end

-- on a bound he sprints; his own speed is kept on him (gsDash), so a save made meanwhile has it
local function dash(d, on_)
    local T = G.TEAMS
    if on_ and not d.gsDash and type(d.speed) == "number" then
        d.gsDash = d.speed
        d.speed = math.max(d.speed, math.min(d.speed * T.sprint, T.sprintMost))
    elseif not on_ and d.gsDash then
        d.speed, d.gsDash = d.gsDash, nil
    end
end

local function letGo(team, rest)
    team.over = true
    for _, d in ipairs(team.men) do
        if teamOf[d] == team then
            teamOf[d], orders[d] = nil, nil
            dash(d, false)
            if rest then rests[d] = clock + rest end
            if american(d) and not busy(d) then d.patrolTimer = 0 end
        end
    end
end

local function order(d, x, y)
    local o = orders[d] or {}
    o.x, o.y = x, math.max(20, math.min(700, y))
    orders[d] = o
end

function G.makeTeam(men)
    local T = G.TEAMS
    local team = { men = men, start = #men, lane = G.pickLane(), phase = "form", t = 0, slots = {} }
    table.sort(men, function(a, b) return a.y < b.y end)
    for i, d in ipairs(men) do
        if teamOf[d] then -- (one who was waiting for others)
            local old = teamOf[d]
            for k = #old.men, 1, -1 do if old.men[k] == d then table.remove(old.men, k) end end
            if #old.men == 0 then old.over = true end
        end
        teamOf[d], rests[d] = team, nil
        team.slots[d] = { y = math.max(30, math.min(690, team.lane + (i - (#men + 1) / 2) * T.spread)) }
    end
    G.teams[#G.teams + 1] = team
    return team
end

-- the plain men without a team, 4 or 5 of them who are about as far off as each other
function G.formTeams()
    local T, front = G.TEAMS, G.ownFrontLine()
    if (tonumber(player.currentWave) or 0) < T.from then return end
    local pool = {}
    for _, d in ipairs(player.deployedTroops) do
        local team = teamOf[d]
        if plain(d) and not busy(d) and (not team or team.phase == "wait") and (rests[d] or 0) <= clock and d.x - front > T.far then
            pool[#pool + 1] = d
        end
    end
    table.sort(pool, function(a, b) return a.x < b.x end)
    while #pool >= T.least do
        local lead = table.remove(pool, 1)
        local near = {}
        for _, d in ipairs(pool) do if d.x - lead.x < T.gather then near[#near + 1] = d end end
        if #near + 1 >= T.least then
            table.sort(near, function(a, b) return math.abs(a.y - lead.y) < math.abs(b.y - lead.y) end)
            local men, taken, gunner = { lead }, { [lead] = true }, lead.gsGunner
            for _, d in ipairs(near) do
                if #men < T.size and not (gunner and d.gsGunner) then
                    men[#men + 1], taken[d], gunner = d, true, gunner or d.gsGunner
                end
            end
            if #men >= T.least then
                G.makeTeam(men)
                for i = #pool, 1, -1 do if taken[pool[i]] then table.remove(pool, i) end end
            end
        end
    end
end

-- ---------------------------------------------------------------- what a team does
local function nearestOfYours(men)
    local best, gap = nil, 1e9
    for _, y in ipairs(player.deployedTroops) do
        if yours(y) then
            for _, d in ipairs(men) do
                local f = far(d, y)
                if f < gap then best, gap = y, f end
            end
        end
    end
    return best, gap
end

-- the half that goes gets its spots, the other half stays where it is
local function startBound(team, men, enemy, gap)
    local T = G.TEAMS
    team.half, team.t = 1 - (team.half or 0), 0
    team.going = {}
    for i, d in ipairs(men) do
        local goes = i % 2 == team.half and not d.gsGunner or gap > T.fight + 100 -- (your men have gone back: all of them go)
        if goes then
            team.going[#team.going + 1] = d
            if d.gsStand then d.gsStand = 0 end
            local turn = enemy and math.max(-60, math.min(60, (enemy.y - d.y) * 0.25)) or 0
            order(d, d.x - T.step, d.y + turn)
        else
            order(d, d.x, d.y)
            if G.standAndFire and not busy(d) then G.standAndFire(d, T.boundMax) end -- (he aims, as an officer's men do: script_usOfficers.lua)
        end
    end
end

local function goBack(team, men)
    local T = G.TEAMS
    team.phase, team.t = "back", 0
    for _, d in ipairs(men) do
        local work, gap = nil, 900
        for _, w in ipairs(G.works or {}) do
            if w.stage >= 1 and w.x > d.x and far(w, d) < gap then work, gap = w, far(w, d) end
        end
        if work then order(d, work.x + 60 + randNbr(40), work.y + randNbr(120) - 60)
        else order(d, d.x + T.back, d.y + randNbr(80) - 40) end
    end
    if men[1] and floatyText then floatyText(men[1], "Fall back!!") end
end

local PHASES = {}

-- Not everybody at once (owner, 2026-12-26: a save from before the teams had some 35 Americans piled up, and all of them came in
-- together; "they are staying way too aggressive"): TEAMS.rushing teams go in, the others stand off and shoot until it is their turn.
local lastRush = -1e9 -- the clock's time the last one started
local function mayRush()
    local T, n = G.TEAMS, 0
    if clock < lastRush then lastRush = -1e9 end
    for _, t in ipairs(G.teams) do if t.phase == "bound" and not t.over and (t.rushed or 0) < T.rushTime then n = n + 1 end end
    return n < T.rushing and clock - lastRush >= T.rushGap
end

function PHASES.form(team, men, enemy, gap)
    local T, last = G.TEAMS, 0
    if gap < T.fight then
        if mayRush() then lastRush, team.rushed = clock, 0 return "bound" end
        for _, d in ipairs(men) do
            order(d, d.x, d.y)
            if not busy(d) and G.standAndFire then G.standAndFire(d, T.boundMax) end
        end
        return
    end
    for _, d in ipairs(men) do last = math.max(last, d.x) end
    for _, d in ipairs(men) do
        local y = team.slots[d].y
        -- toward the lane at about 45 degrees, on down it; one who is too far ahead waits for the last
        if d.x < last - T.together then order(d, d.x, y) else order(d, d.x - math.max(120, 300 - math.abs(y - d.y)), y) end
    end
end

function PHASES.bound(team, men, enemy, gap)
    local T = G.TEAMS
    if gap < T.close then
        for _, d in ipairs(men) do d.momentum = math.max(tonumber(d.momentum) or 0, 80) end
        letGo(team, T.rest)
        return
    end
    local there = true
    for _, d in ipairs(team.going or {}) do
        if american(d) and orders[d] and far(d, orders[d]) > 30 and not busy(d) and (tonumber(d.pinned) or 0) == 0 then there = false end
    end
    if not team.going or team.t > T.boundMax or (there and team.t > T.bound) then startBound(team, men, enemy, gap) end
end

function PHASES.back(team, men)
    local T, there = G.TEAMS, true
    for _, d in ipairs(men) do if orders[d] and far(d, orders[d]) > 40 then there = false end end
    if there or team.t > T.backTime then
        for _, d in ipairs(men) do order(d, d.x, d.y) end
        return "wait"
    end
end

function PHASES.wait(team)
    if team.t > G.TEAMS.wait then letGo(team) end
end

function G.updateTeams(dt)
    local T = G.TEAMS
    for i = #G.teams, 1, -1 do
        local team = G.teams[i]
        local men = living(team)
        if #men == 0 then letGo(team) end
        if not team.over then
            team.t = team.t + dt
            if team.phase == "bound" then team.rushed = (team.rushed or 0) + dt end
            if #men <= team.start * T.lost and team.phase ~= "back" and team.phase ~= "wait" then
                goBack(team, men)
            else
                local enemy, gap = nearestOfYours(men)
                local next_ = PHASES[team.phase](team, men, enemy, gap)
                if next_ and not team.over then team.phase, team.t, team.going = next_, 0, nil end
            end
        end
        if team.over then table.remove(G.teams, i) end
    end
end

-- every frame: a man of a team keeps to his order, whatever the game's brain or a buddy's advance has told him
function G.keepOrders()
    for d, o in pairs(orders) do
        if american(d) and not busy(d) then
            local phase = teamOf[d] and teamOf[d].phase
            d.targetx, d.targety = o.x, o.y
            local goes = far(d, o) > 30
            if phase == "back" or phase == "bound" and goes and G.TEAMS.nerve > 0 then d.pinned = 0 end -- (near misses don't stop a sprint)
            if goes then G.hurry(d) end -- (the others shoot meanwhile)
            dash(d, goes and (phase == "back" or phase == "bound"))
            d.patrolTimer = math.max(tonumber(d.patrolTimer) or 0, 3)
            if (tonumber(d.momentum) or 0) > 0 then d.momentum = 0 end
        end
    end
end

function G.teamOf(d) return teamOf[d] end

function G.clearTeams()
    G.teams, lanes = {}, nil
    teamOf, orders, rests = setmetatable({}, weak), setmetatable({}, weak), setmetatable({}, weak)
end

local lastMap, wait, look = nil, 0, 0
local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    if type(player) == "table" and player.deco ~= lastMap then -- another battle
        lastMap = player.deco
        G.clearTeams()
    end
    if on() and player.gameState == 0 and not (G.paused and G.paused()) then
        dt = dt or 0
        clock, wait, look = clock + dt, wait + dt, look + dt
        if look >= 1 then look = 0 G.formTeams() end
        if wait >= G.TEAMS.check then G.updateTeams(wait) wait = 0 end
        G.keepOrders()
    end
    return unpack(results)
end

return G
