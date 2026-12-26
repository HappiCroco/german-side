-- =========================================================
-- GERMAN SIDE: THE AMERICANS' COMBAT ENGINEERS (owner, 2026-12-17: "their engineers should
-- spawn and build things like trenches in a way that allows them to hold position, and it uses
-- data such as where death happens, lines of sight, etc.")
--
-- The game's Germans never build, so this is ours, but every work is the game's own, and wooden:
-- it can be blown apart (owner, 2026-12-18: trenches are "indestructible and it stays there
-- permanently ... I'm fine with them making things like wooden bunkers and barricades"):
--   a barricade first (createBarricade, mapBuild.lua ~10984: crates and planks, two strips of
--   cover 45; the one you build for 3 TP), then, if they live, a wooden bunker on the same spot
--   (createMNB2WoodBunker, mnb2.lua ~3706: planks and sandbags, 70 x 180 of cover 65). Any blast
--   on it (shells, grenades, a tank) takes it, as yours (the game's destruction()); its men are let
--   go and the work is forgotten, so the engineers may pick a new site. (Until 2026-12-18 a foxhole
--   and a fire trench: cover that never went away.) Cover is cover to anyone in it, either side's.
-- Who: from wave ENGINEERS.fromWave each wave has ENGINEERS.waveChance % to bring a team of
--   ENGINEERS.team; the "Combat engineers" blitz (script_blitz.lua) brings more.
-- Since game 1.0 the game also makes some of the attackers' riflemen Pioniers (pionier.lua), who
--   are drawn and named as American combat engineers (script_costume.lua, script_names.lua) and never
--   taken as holders here. They dig no trenches in your battles (owner, 2026-12-22; below).
-- Where (G.pickWorkSite), scored over a grid in front of your line:
--   + where Americans have been dying (a death map that fades, half life deathHalfLife s):
--     they dig in on the approaches you have been killing them on;
--   + line of sight (the game's los2 rules, G.sees; TrueSight's rays when that mod is on) to your
--     men within `sight`: a work is a firing position,
--     one that sees none of your men is no use;
--   - never within tooClose of your men, inside a building, in water, on cover already there,
--     or within `apart` of another of their works.
-- Digging: an engineer walks to the site; the first there screens it with a smoke grenade
--   toward your nearest man (the game's throw); then they dig (pinned, a man doesn't); two dig
--   twice as fast. Sites further from your men score a little higher (safeWeight).
-- Holding: up to ENGINEERS.holders Americans near a work take places in it and stay there,
--   shooting (the game's German AI is kept from moving them: stayPut) for as long as the work
--   sees your men; when it doesn't, they are let go to push on.
-- Host only in co-op.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.ENGINEERS = {
    fromWave = 10, waveChance = 25, team = 2,     -- the teams the waves bring
    band = { 550, 1300 }, step = 100, rows = { 80, 640, 80 }, -- where they look, ahead of your front line
    behind = 200,        -- ... and no further back than this behind their own leading men
    sight = 800, seeMax = 3, tooClose = 500, apart = 400,
    foxhole = 24, trench = 56,                      -- seconds of one man's work: the barricade, then the bunker
    diggers = 2,         -- a bunker takes this many at once (40 s in all); more don't make it go faster
    holders = 5, holdReach = 300,
    holdBehind = 40,     -- a holder is only taken from men at the work or behind it (never pulled back)
    blindRelease = 6,    -- seconds a work must see none of your men before its holders are let go
    holdAgain = 20,      -- seconds before a man let go may be taken to hold a work again
    deathRadius = 300, deathHalfLife = 180, deathWeight = 3, sightWeight = 2,
    frontWeight = 2,     -- a site at their leading men's line scores up to this much more
    smokeShare = 0.35,   -- the first to reach a site screens it: smoke this far toward your nearest man
    maxWorks = 6, check = 1, siteReach = 40,
}
-- Owner, 2026-12-18: "the engineers are placing the trenches way too far behind. And the AI is
-- fighting itself ... they keep moving back and forward". The sites used to prefer ground far
-- from your men (up to 750 px), often behind where the Americans were already fighting, and a
-- work called back every American within 450 px, those who had pushed past it too, then let them
-- all go the moment it saw none of your men (a man stepping into a bush, smoke): in, out, in.
-- Now a site is near their leading men (frontWeight, behind), and holding has a memory
-- (holdBehind, blindRelease, holdAgain).
-- Owner, 2026-12-22: "building way too fast. They're building way too close. And apparently they can
-- build while being set in flames": three times the work and further from your men, checked while
-- they dig too (your men may have come nearer since); a burning man drops his work and his place.

local function on()
    if not (G.active and G.active() and type(player) == "table" and player.gameType == 1 and player.mnb2SubGame ~= 8
        and type(player.deployedTroops) == "table") then return false end
    local coop = rawget(_G, "mnbCoop")
    if type(coop) == "table" and type(coop.battle) == "table" and coop.battle.viewing then return false end
    return true
end

local function alive(d)
    return type(d) == "table" and d.dead == 0 and (tonumber(d.health) or 0) > 10 and type(d.x) == "number"
        and type(d.y) == "number"
end

local function burning(d) return (tonumber(d.onFire) or 0) > 0 end

local function dist2(ax, ay, bx, by)
    return (ax - bx) ^ 2 + (ay - by) ^ 2
end

local function frontLine()
    return type(alliedFrontLine) == "function" and alliedFrontLine() or 500
end

-- Keeps a man where he is sent. The game's German AI picks a new move for a man only once his
-- patrolTimer has run out (ai.lua ~6345: axisAI2), so it is kept above 0. Until 0.18.4 the men
-- were given momentum -30, read as "keeps to cover"; but in Classic a German AI man below 0
-- momentum falls back (axisRetreat, urb_engine.lua ~17853) nine times in ten. Ours pulled him to
-- his place again every second: back and forth, never still long enough to shoot (owner,
-- 2026-12-18: "they keep moving back and forward, they DON'T SHOOT").
-- Other Americans' AI moves him too: a man's axisAdvance sends the men behind him forward
-- (urb_engine.lua ~19174: unless in cover and randNbr(100) >= momentum * 2), so his momentum is
-- kept from rising above 0; and a place he is given is held to every frame (G.keepPlaces).
G.HOLD_TIMER = 3
local function stayPut(d)
    if (tonumber(d.patrolTimer) or 0) < G.HOLD_TIMER then d.patrolTimer = G.HOLD_TIMER end
    if (tonumber(d.momentum) or 0) > 0 then d.momentum = 0 end
end

-- every frame: a holder whose orders were changed (a buddy's advance, a lateral step) goes back
-- to his place at once, not a second later from further away
function G.keepPlaces()
    for _, w in ipairs(G.works) do
        for _, h in ipairs(w.holders) do
            if h.gsPlaceX and not burning(h) and (h.targetx ~= h.gsPlaceX or h.targety ~= h.gsPlaceY) then
                h.targetx, h.targety = h.gsPlaceX, h.gsPlaceY
            end
        end
    end
end

-- ---------------------------------------------------------------- other mods
-- Wayfinder (Gamiseus's pathfinding mod) moves a man's destination off ground it counts solid (a
-- barricade's planks) to the nearest free spot, up to 96 px away. An engineer told to stand on
-- his barricade was moved off it, out of reach of his work, and sent back every check: the bunker
-- never got built. With it, the works' spots are picked free here, so it has nothing to move.
local function wayfinder()
    local pf = rawget(_G, "pathfinding")
    if type(pf) == "table" and type(pf.findSafeDestination) == "function"
        and type(pf.isWalkableWorld) == "function" then return pf end
    return nil
end

-- free ground to Wayfinder: walkable and cheap (its findSafeDestination's test, cost under 5)
local function freeGround(pf, x, y, unit)
    local ok, walkable, cost = pcall(pf.isWalkableWorld, x, y, unit)
    return ok and walkable and (tonumber(cost) or 0) < 5
end

-- Wayfinder's nearest free spot to (x, y), or (x, y) itself without it
local function nearestFree(x, y, unit)
    local pf = wayfinder()
    if not pf then return x, y end
    local ok, fx, fy = pcall(pf.findSafeDestination, x, y, unit)
    if ok and type(fx) == "number" and type(fy) == "number" then return fx, fy end
    return x, y
end

-- the ground changed under Wayfinder (a work went up or came down): its grid is built again now,
-- not at its next look (it compares counts of things every 0.75 s; a barricade giving way to a
-- bunker can leave them the same)
local function groundChanged()
    local pf = wayfinder()
    if pf and type(pf.markDirty) == "function" then pcall(pf.markDirty) end
end

-- TrueSight (Gamiseus's line of sight mod) answers the game's los/los2 by rays against the real
-- shapes of things; the works see with it too, when it is on
local function trueSight()
    local ls = rawget(_G, "los_physics")
    if type(ls) == "table" and type(ls.checkLOS) == "function" then return ls end
    return nil
end

-- ---------------------------------------------------------------- where they die
G.deathMap = {} -- { x, y, w }: where Americans fell, fading

function G.noteDeath(x, y)
    local map = G.deathMap
    map[#map + 1] = { x = x, y = y, w = 1 }
    if #map > 300 then table.remove(map, 1) end
end

function G.fadeDeaths(dt)
    local k = 0.5 ^ ((dt or 0) / G.ENGINEERS.deathHalfLife)
    for i = #G.deathMap, 1, -1 do
        local d = G.deathMap[i]
        d.w = d.w * k
        if d.w < 0.05 then table.remove(G.deathMap, i) end
    end
end

function G.deathsNear(x, y)
    local r2, sum = G.ENGINEERS.deathRadius ^ 2, 0
    for _, d in ipairs(G.deathMap) do
        if dist2(d.x, d.y, x, y) < r2 then sum = sum + d.w end
    end
    return sum
end

local vanillaDeath = death
function death(dude, ...)
    local was = type(dude) == "table" and dude.dead == 0
    local results = { vanillaDeath(dude, ...) }
    if was and dude.dead == 1 and dude.faction == "axis" and not dude.gsCaptured and on()
        and type(dude.x) == "number" and type(dude.y) == "number" then
        G.noteDeath(dude.x, dude.y)
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- where to dig
G.works = {} -- { x, y, stage (0 marked, 1 barricade, 2 wooden bunker), dug, cheese (its piece's cheeseID), holders = {} }

local function yourMen()
    local list = {}
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and alive(d) then list[#list + 1] = d end
    end
    return list
end

-- Line of sight from a spot of ground. The game's los2 (urb_engine.lua ~3950) wants a whole
-- soldier as the shooter and scans the whole map at every 10 px; this is its rules from a
-- spot: blocked by tree trunks (type 8 trees: a quarter of their radius), rocks, smoke and
-- placed sight blockers, and by going through a building (into one and out again; seeing
-- into one, or out of it, is fine). The blockers are gathered once (G.sightWorld), the line
-- sampled every SIGHT_STEP px.
local SIGHT_STEP = 20
function G.sightWorld()
    local w = { rounds = {}, boxes = {} }
    for _, t in ipairs(player.forest or {}) do
        if t.x and t.radius then w.rounds[#w.rounds + 1] = { t.x, t.y, t.type == 8 and t.radius / 4 or t.radius } end
    end
    for _, r in ipairs(player.rocks or {}) do
        if r.x and r.size then w.rounds[#w.rounds + 1] = { r.x, r.y, 50 * r.size / 10 } end
    end
    for _, b in ipairs(player.losBlockers or {}) do
        if b.x and b.radius then w.rounds[#w.rounds + 1] = { b.x, b.y, b.radius } end
    end
    for _, p in ipairs(player.placeables or {}) do
        if p.losBlocker == 1 and p.x and p.radius then w.rounds[#w.rounds + 1] = { p.x, p.y, p.radius } end
    end
    for _, g in ipairs(player.groundType or {}) do -- the game's buildings (insideBuilding2's test)
        if (g.radius or 0) == 0 and g.name == "wood" and (g.width or 0) ~= 0 and g.width ~= 89 and g.x and g.y then
            w.boxes[#w.boxes + 1] = { g.x, g.y, g.x + g.width, g.y + (g.length or 0) }
        end
    end
    return w
end

local function inBox(w, x, y)
    for _, b in ipairs(w.boxes) do
        if x > b[1] and x < b[3] and y > b[2] and y < b[4] then return true end
    end
    return false
end

function G.sees(x1, y1, x2, y2, w)
    local ts = trueSight()
    if ts and type(ts.checkLOS2) == "function" then
        -- its los2 (a man's sight: seeing out of the building he is in is fine), from a stand-in
        -- at the spot; armour keeps vehicles out of it, as here
        local ok, clear = pcall(ts.checkLOS2, { x = x1, y = y1, armor = 1 }, { x = x2, y = y2 })
        if ok then return clear == true end
    end
    local d = math.sqrt(dist2(x1, y1, x2, y2))
    if d < 50 then return true end
    local n = math.floor(d / SIGHT_STEP)
    local inside = inBox(w, x1, y1)
    local switches = inside and -1 or 0
    for i = 1, n - 1 do
        local x, y = x1 + (x2 - x1) * i / n, y1 + (y2 - y1) * i / n
        local now = inBox(w, x, y)
        if now ~= inside then
            switches, inside = switches + 1, now
            if switches >= 2 then return false end
        end
        for _, r in ipairs(w.rounds) do
            if (x - r[1]) ^ 2 + (y - r[2]) ^ 2 < r[3] ^ 2 then return false end
        end
    end
    return true
end

-- how many of your men a spot sees (up to seeMax), and whether one is too close
function G.spotSees(x, y, men, world)
    local E = G.ENGINEERS
    world = world or G.sightWorld()
    local seen, close = 0, false
    local sight2, close2 = E.sight ^ 2, E.tooClose ^ 2
    for _, m in ipairs(men) do
        local d2 = dist2(m.x, m.y, x, y)
        if d2 < close2 then close = true end
        if d2 < sight2 and seen < E.seeMax and G.sees(x, y, m.x, m.y, world) then
            seen = seen + 1
        end
    end
    return seen, close
end

local function coveredAlready(x, y)
    for _, g in ipairs(player.groundType or {}) do
        if (tonumber(g.cover) or 0) > 0 and (g.width or 0) > 0 and g.x and g.y
            and x > g.x - 20 and x < g.x + g.width + 20 and y > g.y - 20 and y < g.y + (g.length or 0) + 20 then
            return true
        end
    end
    return false
end

local function badGround(x, y)
    if type(insideBuilding2) == "function" and insideBuilding2(x, y) ~= -1 then return true end
    if type(inWater) == "function" and inWater({ x = x, y = y }) then return true end
    if type(fireNearby) == "function" and fireNearby(x, y) then return true end
    return coveredAlready(x, y)
end
G.badGround = badGround

-- one of your men within `reach` of a spot
local function yoursNear(x, y, reach, men)
    for _, m in ipairs(men or yourMen()) do
        if dist2(m.x, m.y, x, y) < reach ^ 2 then return true end
    end
    return false
end

-- the best place for a new work, or nil
function G.pickWorkSite()
    local E = G.ENGINEERS
    local men = yourMen()
    if #men == 0 then return nil end
    local front = frontLine()
    local world = G.sightWorld()
    -- their leading men's line (the game's axisFrontLine: the American furthest west)
    local theirs = type(axisFrontLine) == "function" and axisFrontLine() or (front + E.band[2])
    local last = math.max(front + E.band[1], math.min(front + E.band[2], theirs + E.behind))
    local best, bestScore
    for x = front + E.band[1], last, E.step do
        for y = E.rows[1], E.rows[2], E.rows[3] do
            local farEnough = true
            for _, w in ipairs(G.works) do
                if dist2(w.x, w.y, x, y) < E.apart ^ 2 then farEnough = false break end
            end
            if farEnough and not badGround(x, y) then
                local seen, close = G.spotSees(x, y, men, world)
                if seen > 0 and not close then
                    local atFront = math.max(0, 1 - math.abs(x - theirs) / 400)
                    local score = E.deathWeight * G.deathsNear(x, y) + E.sightWeight * seen + E.frontWeight * atFront
                    if not bestScore or score > bestScore then best, bestScore = { x = x, y = y }, score end
                end
            end
        end
    end
    return best, bestScore
end

-- ---------------------------------------------------------------- the engineers
local function engineers()
    local list = {}
    for _, d in ipairs(player.deployedTroops) do
        if d.gsEngineer and d.faction == "axis" and alive(d) and not d.gsRout and not d.gsHqJob then list[#list + 1] = d end -- (script_usHq.lua)
    end
    return list
end

-- n of your enemy's soldiers become engineers: a fresh spawn at x
function G.sendEngineers(n, x)
    if type(spawnAxisTroops) ~= "function" then return 0 end
    local made = 0
    for _ = 1, n do
        spawnAxisTroops(x, 100 + randNbr(520), "")
        local d = player.deployedTroops[#player.deployedTroops]
        if type(d) == "table" then
            d.gsEngineer = true
            -- the engineer's gun, the game's own for its engineer recruit (mnb2.lua ~4982: the
            -- shotgun; owner, 2026-12-18). His pack: script_costume.lua (G.engineerPacks).
            if type(weaponCreator) == "function" and type(d.weapon) == "table" then weaponCreator(d.weapon, "shotgun") end
            made = made + 1
        end
    end
    return made
end

-- the first engineer at a site screens it: a smoke grenade a part of the way toward your
-- nearest man
function G.screenWork(e, w)
    local nearest, nd
    for _, m in ipairs(yourMen()) do
        local d2 = dist2(m.x, m.y, w.x, w.y)
        if not nd or d2 < nd then nearest, nd = m, d2 end
    end
    if not nearest then return false end
    local k = G.ENGINEERS.smokeShare
    e.smoke = math.max(1, tonumber(e.smoke) or 0)
    e.lootSmoke = tonumber(e.lootSmoke) or 0
    -- the game's own throw at once (throwSmoke, urb_engine.lua ~13837: the grenade lobbed, the
    -- throw pose): an engineer at his site is mostly in a fight, and the fight's AI would cut
    -- the wind-up short (fragThrow1, as the Scouts use on arrival)
    local index
    for i, d in ipairs(player.deployedTroops) do if d == e then index = i break end end
    if not index or type(throwSmoke) ~= "function" then return false end
    throwSmoke(index, nil, w.x + (nearest.x - w.x) * k, w.y + (nearest.y - w.y) * k)
    if floatyText then floatyText(e, "Smoke! Dig in!") end
    return true
end

-- the work's own piece: the barricade (a placeable) or the bunker (a building), by its cheeseID
local function piece(w)
    local list = w.stage >= 2 and player.buildings or player.placeables
    for _, p in ipairs(list or {}) do
        if type(p) == "table" and p.cheeseID == w.cheese then return p end
    end
    return nil
end

-- still standing? (a blast takes it with its cover: the game's destruction, deleteRelatedCover)
function G.workStands(w)
    if w.stage < 1 then return true end
    return w.cheese ~= nil and piece(w) ~= nil
end

local function dig(w, amount)
    local E = G.ENGINEERS
    w.dug = w.dug + amount
    if w.stage == 0 and w.dug >= E.foxhole then
        if type(createBarricade) ~= "function" then return end
        createBarricade(w.x, w.y)
        local p = player.placeables[#player.placeables]
        w.cheese = p and p.cheeseID
        if p then p.gsAmerican = true end
        w.stage = 1
        groundChanged()
    elseif w.stage == 1 and w.dug >= E.foxhole + E.trench then
        if type(createMNB2WoodBunker) ~= "function" then return end
        -- the barricade gives way to the bunker
        local old = piece(w)
        for i = #player.placeables, 1, -1 do
            if player.placeables[i] == old then table.remove(player.placeables, i) end
        end
        if w.cheese and type(deleteRelatedCover) == "function" then deleteRelatedCover(w.cheese) end
        createMNB2WoodBunker(w.x, w.y)
        local b = player.buildings[#player.buildings]
        w.cheese = b and b.cheeseID
        if b then b.gsAmerican = true end
        w.stage = 2
        groundChanged()
    end
end

-- every check: engineers go to a site and dig; a work's holders keep their places
function G.updateEngineers(dt)
    local E = G.ENGINEERS
    G.fadeDeaths(dt)
    G.pickWait = (G.pickWait or 0) - (dt or E.check)
    -- your men came near an unfinished work: a marked site is given up, a barricade stays one
    local men = yourMen()
    for i = #G.works, 1, -1 do
        local w = G.works[i]
        w.near, w.digging = w.stage < 2 and yoursNear(w.x, w.y, E.tooClose, men), 0
        if w.near then
            for _, d in ipairs(player.deployedTroops) do if d.gsWork == w then d.gsWork = nil end end
            if w.stage == 0 then table.remove(G.works, i) end
        end
    end
    for _, e in ipairs(engineers()) do
        local w = e.gsWork
        if w and (w.stage >= 2 or burning(e)) then e.gsWork, w = nil, nil end -- done: he holds it like the rest
        if not w and not burning(e) then
            -- help with the nearest unfinished work first; a new site only when there is none
            local best, bd
            for _, other in ipairs(G.works) do
                local d2 = dist2(other.x, other.y, e.x, e.y)
                if other.stage < 2 and not other.near and (not bd or d2 < bd) then best, bd = other, d2 end
            end
            if best then
                e.gsWork = best
            elseif #G.works < E.maxWorks and (G.pickWait or 0) <= 0 then
                local site = G.pickWorkSite()
                if not site then G.pickWait = 5 end -- (a costly search: not again for a while)
                if site then
                    w = { x = site.x, y = site.y, stage = 0, dug = 0, holders = {} }
                    G.works[#G.works + 1] = w
                    e.gsWork = w
                    if floatyText then floatyText(e, "Dig in here!") end
                end
            end
        end
        w = e.gsWork
        if w then
            local sx, sy = nearestFree(w.x, w.y, e) -- (the site itself without Wayfinder)
            if dist2(e.x, e.y, sx, sy) > E.siteReach ^ 2 then
                e.targetx, e.targety = sx, sy
            else
                if wayfinder() then e.targetx, e.targety = sx, sy else e.targetx, e.targety = e.x, e.y end
                stayPut(e)
                if not w.smoked then
                    w.smoked = true
                    G.screenWork(e, w)
                elseif e.pinned ~= 1 then
                    w.digging = (w.digging or 0) + 1
                end
            end
        end
    end
    for _, w in ipairs(G.works) do
        local n = math.min(w.digging or 0, E.diggers)
        if n > 0 and (w.stage == 0 or n >= E.diggers) then dig(w, n * (dt or E.check)) end -- (one man alone: the barricade only)
    end
    G.holdWorks(dt)
end

-- A holder's place at (x, y). With Wayfinder and its barricades solid, the barricade's planks
-- fill most of its east strip of cover (x+10..x+40): the free ground in that strip nearest its
-- far edge, else Wayfinder's nearest free spot. (Without Wayfinder, or on a bunker's floor,
-- which it walks: the place itself.)
function G.holdPlace(w, x, y, h)
    local pf = wayfinder()
    if not pf or freeGround(pf, x, y, h) then return x, y end
    if w.stage < 2 then
        for px = w.x + 38, w.x + 12, -4 do
            if freeGround(pf, px, y, h) then return px, y end
        end
    end
    return nearestFree(x, y, h)
end

-- the men in each work: up to `holders`, kept there while it sees your men. A work that sees
-- none of your men for blindRelease s lets them go to push on; a man let go isn't taken again
-- for holdAgain s; a man is only taken from the work's own spot or behind it (east of it).
G.holdClock = 0
function G.holdWorks(dt)
    local E = G.ENGINEERS
    G.holdClock = G.holdClock + (dt or E.check)
    local now = G.holdClock
    -- a work blown apart: its men go, it is forgotten (the engineers may dig in elsewhere)
    for i = #G.works, 1, -1 do
        local w = G.works[i]
        if not G.workStands(w) then
            for _, h in ipairs(w.holders) do h.gsHolding, h.gsPlaceX, h.gsPlaceY = nil, nil, nil end
            for _, d in ipairs(player.deployedTroops) do
                if d.gsWork == w then d.gsWork = nil end
            end
            table.remove(G.works, i)
        end
    end
    local men = yourMen()
    local world = #G.works > 0 and G.sightWorld() or nil
    for _, w in ipairs(G.works) do
        if w.stage >= 1 then
            local seen = G.spotSees(w.x, w.y, men, world)
            w.blind = seen > 0 and 0 or (w.blind or 0) + (dt or E.check)
            local letGo = w.blind >= E.blindRelease
            for i = #w.holders, 1, -1 do
                local h = w.holders[i]
                if not alive(h) or h.faction ~= "axis" or h.gsRout or letGo or burning(h) then
                    if alive(h) and letGo then -- nothing to hold for: push on
                        h.momentum = 50
                        h.patrolTimer = 0 -- (the game's AI moves him again at once)
                        h.gsHoldAgain = now + E.holdAgain
                    end
                    h.gsHolding, h.gsPlaceX, h.gsPlaceY = nil, nil, nil
                    table.remove(w.holders, i)
                end
            end
            if seen > 0 then
                local reach2 = E.holdReach ^ 2
                for _, d in ipairs(player.deployedTroops) do
                    if #w.holders >= E.holders then break end
                    -- (not the game's Pioniers, 1.0: they have works of their own to dig)
                    if d.faction == "axis" and alive(d) and not d.gsRout and not d.gsHolding and not d.gsWork
                        and not d.gsRole and not d.gsPostX and not d.gsIntel and not d.gsHqJob
                        and d.pionier ~= 1 and not burning(d)
                        and d.x >= w.x - E.holdBehind and (tonumber(d.gsHoldAgain) or 0) <= now
                        and dist2(d.x, d.y, w.x, w.y) < reach2 then
                        d.gsHolding = w
                        w.holders[#w.holders + 1] = d
                    end
                end
                -- places along the cover: the bunker's is x-35..x+35, y-92..y+88; the
                -- barricade's two strips x-40..x-10 and x+10..x+40, y-60..y+60: the east one, the
                -- side away from your men
                local slotX = w.stage >= 2 and w.x or w.x + 25
                local top, long = w.stage >= 2 and w.y - 85 or w.y - 55, w.stage >= 2 and 170 or 110
                for i, h in ipairs(w.holders) do
                    local slotY = top + (i - 0.5) * long / E.holders
                    local px, py = G.holdPlace(w, slotX, slotY, h)
                    px, py = nearestFree(px, py, h) -- (with Wayfinder: out of a fire, as it would move it)
                    h.gsPlaceX, h.gsPlaceY = px, py
                    h.targetx, h.targety = px, py
                end
            end
            -- (still held while it is briefly blind too: they wait in it for blindRelease s)
            for _, h in ipairs(w.holders) do stayPut(h) end
        end
    end
end

-- a wave may bring a team
function G.waveEngineers()
    local E = G.ENGINEERS
    local wave = tonumber(player.currentWave) or 0
    if wave < E.fromWave or randNbr(100) > E.waveChance then return 0 end
    return G.sendEngineers(E.team, frontLine() + 1500)
end

local vanillaSpawnWave = spawnMNB2Wave
function spawnMNB2Wave(...)
    local results = { vanillaSpawnWave(...) }
    if on() and player.gameType == 1 then G.waveEngineers() end
    return unpack(results)
end

-- The enemy digs no trenches in your battles: the game's can't be blown up (their `imunity`) and
-- never go away (owner, 2026-12-22: "why are we adding trenches with indestructible cover for the
-- enemy"). The game's own Pioniers (pionier.lua) keep their other jobs (Panzerfausts, repairs,
-- depots). The shell scrape of a man with a shovel stays (owner: "the shell scrape is fine").
local okPionier, Pionier = pcall(require, "includes/pionier")
if okPionier and type(Pionier) == "table" and type(Pionier.tryTrench) == "function" and type(Pionier.update) == "function" then
    local vanillaTrench, vanillaPionier = Pionier.tryTrench, Pionier.update
    function Pionier.tryTrench(s, ...)
        if on() then return false end
        return vanillaTrench(s, ...)
    end
    function Pionier.update(s, ...)
        local job = s.pionierJob
        if job and (job.phase == "approach" or job.phase == "dig") and on() then s.pionierJob = nil end -- (from a save)
        return vanillaPionier(s, ...)
    end
end

-- The game's rule (palisadeDemolish, urb_engine.lua ~44057): an attacker with a shovel puts TNT on any
-- building within 100 px and any cover within 75, whoever built it, so the Americans blew up their own
-- works (owner, 2026-12-22: "does the engineer blow up his own bunkers?"). Theirs (gsAmerican, in the
-- save) are out of his sight for that call, unless one of your men is in or by it.
G.TAKEN = 100 -- px: a man of yours this near an American work has taken it
local vanillaDemolish = palisadeDemolish
if type(vanillaDemolish) == "function" then
    function palisadeDemolish(soldier, ...)
        if not (on() and type(soldier) == "table" and soldier.faction == "axis" and (tonumber(soldier.shovel) or 0) > 0) then
            return vanillaDemolish(soldier, ...)
        end
        local theirs, men = nil, nil
        for _, list in ipairs({ player.buildings or {}, player.placeables or {} }) do
            for _, p in ipairs(list) do
                if p.gsAmerican and dist2(p.x, p.y, soldier.x, soldier.y) < 300 ^ 2 then
                    men = men or yourMen()
                    if not yoursNear(p.x, p.y, G.TAKEN, men) then
                        theirs = theirs or {}
                        theirs[p.cheeseID] = true
                    end
                end
            end
        end
        if not theirs then return vanillaDemolish(soldier, ...) end
        local buildings, ground = player.buildings, player.groundType
        local function without(list)
            local kept = {}
            for _, p in ipairs(list) do if not theirs[p.cheeseID or false] then kept[#kept + 1] = p end end
            return kept
        end
        player.buildings, player.groundType = without(buildings), without(ground)
        local results = { pcall(vanillaDemolish, soldier, ...) }
        player.buildings, player.groundType = buildings, ground
        if not results[1] then error(results[2], 0) end
        return unpack(results, 2)
    end
end

-- a new battle: no works, no deaths remembered
local lastMap
local timer = 0
local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    if type(player) == "table" and player.deco ~= lastMap then
        lastMap = player.deco
        G.works, G.deathMap = {}, {}
    end
    if G.paused and G.paused() then return unpack(results) end
    timer = timer + (dt or 0)
    if #G.works > 0 and on() then G.keepPlaces() end
    if timer >= G.ENGINEERS.check then
        if on() then G.updateEngineers(timer) end
        timer = 0
    end
    return unpack(results)
end

return G
