-- =========================================================
-- germanSide: men take their places in cover (owner, 2026-12-26)
-- 1. A group sent into a trench lines up along it ("when you're moving in group, instead of it dropping the units like this, it should
--    drop the units along the trench"). The game sends the first man to the click and every other to a random spot within 100 px of it
--    (main.lua ~6951), so in a trench 65 px wide half of them end up outside. When the click itself is in cover (a trench, a hedge, a
--    ruin, a bunker), the group takes places in that cover: from the click outward, COVER.spacing px apart, round its corners too
--    (every zone that touches the one clicked counts). Each man goes to the place that is his in line, so their ways don't cross. A
--    click in the open, one man alone, vehicles and Alt waypoints stay as the game has them, and so does whoever finds no place left.
-- 2. "Stellung beziehen!", 1 TP on the command menu ("if I spawn like 12 units and they're heading towards a big trench, I press one
--    button, I spend 1 TP, and they set themselves up onto the defenses themselves"): every man of yours takes a place in the cover
--    within POSITIONS.reach px of where he is, or is going. Who stands in cover with room round him stays; who has none near stays
--    put, and so does a Feldgendarm on a road ("they shouldn't get away from the road": vehicles come to him there), a man who burns,
--    runs, fights hand to hand or is on the radio. Nobody to move: it costs nothing.
-- Walls that only cover one side (zones with a midpoint) don't count: which side is right depends on the enemy.
-- Squad Tactics (Gamiseus) places groups its own way: with it installed the first part stands back.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.COVER = {
    spacing = 45, tight = 30, -- px between two men (within 20 they spoil each other's aim, a grenade kills to 37); if there is no room, this near
    step = 15, edge = 14,     -- how finely places are looked for, and how far from the edge of the cover they stay
    narrow = 95,              -- cover narrower than this has one row, down its middle
    join = 12, slack = 8,     -- two zones this near are one piece of cover; a click this far beside it still counts
    taken = 25,               -- a place this near one of your other men is taken
}
G.POSITIONS = { cost = 1, reach = 400, least = 25, better = 1.5 } -- least: % of cover worth going to; better: px he goes further for 1% more

local function covers(g)
    return type(g) == "table" and type(g.x) == "number" and (tonumber(g.cover) or 0) > 0 and (tonumber(g.radius) or 0) == 0
        and (tonumber(g.width) or 0) > 0 and (tonumber(g.length) or 0) > 0 and (tonumber(g.midpoint) or 0) == 0
end

local function inside(g, x, y, more)
    return x > g.x - more and x < g.x + g.width + more and y > g.y - more and y < g.y + g.length + more
end

-- the zones out of `all` that hang together with those in `piece` (moved over there)
local function grow(piece, all)
    local join, k = G.COVER.join, 1
    while piece[k] do
        local a = piece[k]
        for i = #all, 1, -1 do
            local b = all[i]
            if a.x < b.x + b.width + join and b.x < a.x + a.width + join and a.y < b.y + b.length + join and b.y < a.y + a.length + join then
                piece[#piece + 1] = table.remove(all, i)
            end
        end
        k = k + 1
    end
    return piece
end

local function zones(ok)
    local all = {}
    for _, g in ipairs(player.groundType or {}) do if covers(g) and (not ok or ok(g)) then all[#all + 1] = g end end
    return all
end

-- the zones of the cover at (x, y), all that hang together; nil in the open
function G.coverAt(x, y)
    local all, piece = zones(), {}
    for i = #all, 1, -1 do if inside(all[i], x, y, G.COVER.slack) then piece[#piece + 1] = table.remove(all, i) end end
    return piece[1] and grow(piece, all) or nil
end

-- the places looked at along one side of a zone
local function along(from, size)
    local C, list = G.COVER, {}
    for at = from + C.edge, from + size - C.edge, C.step do list[#list + 1] = at end
    return list[1] and list or { from + size / 2 }
end

-- a zone's places: x values, y values. A narrow one has a single row down its middle, along its long side (a nearly square one, a
-- bush of a hedge: the way the whole piece of cover runs)
local function rows(g, tall)
    local narrow = G.COVER.narrow
    local upright = g.length > g.width or (tall and g.length > g.width * 0.7)
    if upright and g.width < narrow then return { g.x + g.width / 2 }, along(g.y, g.length) end
    if not upright and g.length < narrow then return along(g.x, g.width), { g.y + g.length / 2 } end
    return along(g.x, g.width), along(g.y, g.length)
end

-- every place in a piece of cover: { x, y, cover }
local function placesIn(piece, list)
    list = list or {}
    local bottom = rawget(_G, "QM_ReconYMax") and QM_ReconYMax(700) or 700
    local lowX, highX, lowY, highY = 1e9, -1e9, 1e9, -1e9
    for _, g in ipairs(piece) do
        lowX, highX, lowY, highY = math.min(lowX, g.x), math.max(highX, g.x + g.width), math.min(lowY, g.y), math.max(highY, g.y + g.length)
    end
    for _, g in ipairs(piece) do
        local xs, ys = rows(g, highY - lowY >= highX - lowX)
        for _, sx in ipairs(xs) do
            for _, sy in ipairs(ys) do
                if sy > 15 and sy < bottom then list[#list + 1] = { x = sx, y = sy, cover = tonumber(g.cover) } end
            end
        end
    end
    return list
end

local function near(a, x, y, px) return (a.x - x) ^ 2 + (a.y - y) ^ 2 < px ^ 2 end
local function clear(list, x, y, px)
    for _, o in ipairs(list) do if near(o, x, y, px) then return false end end
    return true
end

-- ---------------------------------------------------------------- 1. a group's move
-- up to n places in the cover at (x, y), nearest to the click first; `others`: men who stand or go there already. Nil in the open
function G.coverPlaces(x, y, n, others)
    local piece = G.coverAt(x, y)
    if not piece then return nil end
    local C, spots = G.COVER, placesIn(piece)
    for _, s in ipairs(spots) do s.far = (s.x - x) ^ 2 + (s.y - y) ^ 2 end
    table.sort(spots, function(a, b) if a.far ~= b.far then return a.far < b.far end return a.y < b.y end)
    local picked
    for _, gap in ipairs({ C.spacing, C.tight }) do
        picked = {}
        for _, s in ipairs(spots) do
            if #picked >= n then break end
            if clear(picked, s.x, s.y, gap) and clear(others or {}, s.x, s.y, C.taken) then picked[#picked + 1] = s end
        end
        if #picked >= n then break end
    end
    return picked
end

-- who gets which: men and places in the same order along the cover. Returns man -> place
function G.lineUp(men, places)
    local lowX, highX, lowY, highY = 1e9, -1e9, 1e9, -1e9
    for _, p in ipairs(places) do
        lowX, highX, lowY, highY = math.min(lowX, p.x), math.max(highX, p.x), math.min(lowY, p.y), math.max(highY, p.y)
    end
    local axis, other = "y", "x"
    if highX - lowX > highY - lowY then axis, other = "x", "y" end
    local function order(a, b) if a[axis] ~= b[axis] then return a[axis] < b[axis] end return a[other] < b[other] end
    -- (more men than places: the nearest ones get them)
    local list, cx, cy = {}, (lowX + highX) / 2, (lowY + highY) / 2
    for i, m in ipairs(men) do list[i] = m end
    if #list > #places then
        table.sort(list, function(a, b) return (a.x - cx) ^ 2 + (a.y - cy) ^ 2 < (b.x - cx) ^ 2 + (b.y - cy) ^ 2 end)
        while #list > #places do table.remove(list) end
    end
    local spots, to = {}, {}
    for i, p in ipairs(places) do spots[i] = p end
    while #spots > #list do table.remove(spots) end -- (the furthest from the click)
    table.sort(list, order)
    table.sort(spots, order)
    for i, m in ipairs(list) do to[m] = spots[i] end
    return to
end

local function moving()
    return G.active and G.active() and player.landed == 1 and rawget(_G, "SquadTactics") == nil
end

-- the men a move order is about to send, before the game lets go of them (qm.toml germanSide-groupBefore)
function G.groupSelected()
    if not moving() then return nil end
    local men = {}
    for _, d in ipairs(player.deployedTroops) do
        if (d.selected == true or d.selected == 1) and (tonumber(d.onFire) or 0) <= 0 and type(d.x) == "number" then men[#men + 1] = d end
    end
    return #men > 1 and men or nil
end

local function going(d) return tonumber(d.targetx) or d.x, tonumber(d.targety) or d.y end

-- where your other men stand or go
local function others(mine)
    local list = {}
    for _, d in ipairs(player.deployedTroops) do
        if not mine[d] and d.faction == "allied" and (d.dead or 0) == 0 and (tonumber(d.health) or 0) > 0 and type(d.x) == "number" then
            local x, y = going(d)
            list[#list + 1] = { x = x, y = y }
        end
    end
    return list
end

-- where each of these men goes when the group is sent to (x, y): man -> place; nil: as the game has it. (The co-op asks this too, for
-- a teammate's group: script_coop.lua ext.groupPlaces.)
function G.groupPlaces(men, x, y)
    if not moving() or #men < 2 then return nil end
    local mine = {}
    for _, d in ipairs(men) do mine[d] = true end
    local places = G.coverPlaces(x, y, #men, others(mine))
    return places and #places > 0 and G.lineUp(men, places) or nil
end

local function sendTo(d, p)
    d.targetx, d.targety = p.x, p.y
    d._pfGoalX, d._pfGoalY, d.pathQueue = nil, nil, nil -- (Wayfinder: a new goal)
end

-- the game has sent them: now to their places in the cover, and the green dots with them (germanSide-groupAfter)
function G.groupToCover(men, x, y, waypoint)
    if waypoint or not men then return end
    for d, p in pairs(G.groupPlaces(men, x, y) or {}) do
        sendTo(d, p)
        for _, dot in ipairs(player.particles or {}) do
            if dot.faction == d.id and dot.typez == "moveDot" then dot.x, dot.y = p.x, p.y end
        end
    end
end

-- ---------------------------------------------------------------- 2. "Stellung beziehen!"
local function onRoad(d)
    for _, road in ipairs(player.road or {}) do
        if type(road) == "table" and type(road.x) == "number" and math.abs(d.x - road.x) <= (G.FELD_ROAD and G.FELD_ROAD.range or 100) then return true end
    end
    return false
end

-- can the order move him?
function G.takesPosition(d)
    return G.mine(d) and (tonumber(d.onFire) or 0) <= 0 and (tonumber(d.retreating) or 0) <= 0 and (tonumber(d.callID) or 0) <= 0
        and not (d.gsGroup == "feld" and onRoad(d)) and not (type(enemyCqc) == "function" and enemyCqc(d) > 0)
end

-- what the order would do now: man -> place, and how many
function G.positionPlan()
    local C, P = G.COVER, G.POSITIONS
    local men, mine = {}, {}
    for _, d in ipairs(player.deployedTroops) do
        if G.takesPosition(d) then men[#men + 1], mine[d] = d, true end
    end
    -- (not the Americans' own barricades, bunkers and tent)
    local theirs = {}
    for _, w in ipairs(G.works or {}) do if w.cheese then theirs[w.cheese] = true end end
    for _, b in ipairs(player.buildings or {}) do if b.gsAmerican and b.cheeseID then theirs[b.cheeseID] = true end end
    local all = zones(function(g) return tonumber(g.cover) >= P.least and not theirs[g.cheeseID or false] end)
    -- who is in cover already, with room round him, stays
    local claimed, todo = others(mine), {}
    for _, d in ipairs(men) do
        local x, y = going(d)
        local covered = false
        for _, g in ipairs(all) do if inside(g, x, y, 0) then covered = true break end end
        if covered and clear(claimed, x, y, C.tight) then claimed[#claimed + 1] = { x = x, y = y } else todo[#todo + 1] = d end
    end
    if #todo == 0 then return {}, 0 end
    -- the places near anybody who needs one
    local places = {}
    while all[1] do
        local list = placesIn(grow({ table.remove(all) }, all))
        for _, p in ipairs(list) do
            for _, d in ipairs(todo) do
                local x, y = going(d)
                if near(p, x, y, P.reach) then places[#places + 1] = p break end
            end
        end
    end
    -- the man and the place that are nearest to each other first, and so on; then once more, closer together, for those left over
    local to, n = {}, 0
    for _, gap in ipairs({ C.spacing, C.tight }) do
        local pairsOf = {}
        for i, d in ipairs(todo) do
            local x, y = going(d)
            for _, p in ipairs(places) do
                if not to[d] and near(p, x, y, P.reach) then
                    pairsOf[#pairsOf + 1] = { d = d, p = p, i = i, cost = math.sqrt((p.x - x) ^ 2 + (p.y - y) ^ 2) + (100 - p.cover) * P.better }
                end
            end
        end
        table.sort(pairsOf, function(a, b)
            if a.cost ~= b.cost then return a.cost < b.cost end
            if a.i ~= b.i then return a.i < b.i end
            return a.p.y < b.p.y
        end)
        for _, c in ipairs(pairsOf) do
            if not to[c.d] and clear(claimed, c.p.x, c.p.y, gap) then
                to[c.d], n = c.p, n + 1
                claimed[#claimed + 1] = { x = c.p.x, y = c.p.y }
            end
        end
    end
    return to, n
end

function G.takePositions()
    local to, n = G.positionPlan()
    for d, p in pairs(to) do
        sendTo(d, p)
        -- (what the game's own move order does with a man: main.lua ~6958)
        if (tonumber(d.pinned) or 0) == 0 then d.state = "idle" end
        d.stateTimer, d.targetPointer, d.temporaryStop = 0.3, 0, 0
        for i = #(player.particles or {}), 1, -1 do if player.particles[i].faction == d.id then table.remove(player.particles, i) end end
        if type(addParticle) == "function" then
            local dot = {}
            addParticle(dot, "moveDot", p.x, p.y, tonumber(d.rotation) or 0)
            player.particles[#player.particles + 1] = dot
            dot.faction = d.id
        end
    end
    return n
end

return G
