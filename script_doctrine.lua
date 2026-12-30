-- =========================================================
-- germanSide: the doctrine of a German war (owner, 2026-12-26: "something to, you know, build towards"; plans/doctrine.md).
-- Missions won bring points; they are spent on a map of steps, the unit's trait in the middle (script_doctrineData.lua holds
-- the words and prices, script_doctrinePage.lua the page and the button in battle). What works so far: DOCTRINE.BUILT.
-- It lives in the war (player.gsWar.doctrine = { earned, has = { [step's name] = true } }), so a war lost takes it along.
-- In co-op the points are counted, but the steps do nothing yet (plans/doctrine.md, step 4).
--   Doc.map(unit)              its steps: nodes { name, kind, does, icon, team, uses, cost, x, y, from, other, last, built, own }
--   Doc.points(p)              left, spent, earned, the most a war gives by now
--   Doc.state(node, p)         "on", "open", "far" or "shut" (the other of a pair was taken)
--   Doc.learn(name), .giveBack(name)      true, or false and why not
--   Doc.pays(p, level, won)    what a mission brings          Doc.paid(p, level, won)   it is over (before its day is)
--   Doc.actions(), .uses(node), .left(node), .act(name)   the ones for battle
--   W.knows(name, p)           this war has that step, and it works here
-- A bonus on a man is one lasting buff, made anew every second: the game works out skill, speed and the like from a man's
-- buffs each second (buffUpdate, urb_engine.lua ~26953) and forgets what is written on him directly.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, M = G.war, G.DOCTRINE
local Doc = {}
G.doctrine = Doc
local SLOT = "saveMNB3.lua"

-- ---------------------------------------------------------------- the map: px from the middle at zoom 1
-- Everybody's circle in the middle, eight groups of four, and round it the unit's own ring, four branches of eight and a step between each two (owner,
-- 2026-12-26: "a inner green circle, which is for all the units, and then ... a red outer circle for the main unit upgrades"). A place: how far out,
-- and how many degrees beside the way its group or branch goes. (Wider since 2026-12-27, with a fifth step in every group: "open up
-- the space so that there's more space between the perks for the player to read". The fifth is the group's tip, straight on, and what
-- goes on from the group goes on from it: set to the side it left the lines crossing, "that looks a bit ugly".)
-- Until 2026-12-29 that is where they stood, two perfect rings. Owner: "since it's symmetrical, whenever I want to add one perk, I need to add 300 more";
-- of three mock-ups they took the roads: "basically the old version, but not structured in a way that I have to worry about symmetry". So a step's place is
-- a pair of numbers in script_doctrinePlaces.lua, written by tools/doctrineMap; one that has none yet gets the nearest free spot. Every road there was
-- is still there (nobody's save loses a step), and goes outwards. What stands here is only where the tool begins, and the shape of a topic.
-- (Since the evening of that day it is more than a beginning: the tool leaves a step there unless something is in its way. Moved about freely they were "really
-- confusing ... some of the positioning is fine, the others are really odd".)
local GROUP = { { 235, 0 }, { 470, -11.25 }, { 470, 11.25 }, { 690, 0 }, { 890, 0 } }
local BRANCH = { { 1120, -10 }, { 1120, 10 }, { 1245, -20 }, { 1245, 0 }, { 1245, 20 }, { 1370, 0 }, { 1490, -9 }, { 1490, 9 } }
local BRIDGE = 1190
local function spot(degrees, d) return math.cos(math.rad(degrees)) * d, math.sin(math.rad(degrees)) * d end
-- the room a step takes with its name, from its middle: half as wide, up, down
function Doc.room(n) return math.max(58, #n.name * 5.4 + 8), 46, 74 end
local function meets(ax, ay, aw, au, ad, bx, by, bw, bu, bd) return math.abs(ax - bx) < aw + bw and ay - au < by + bd and by - bu < ay + ad end
-- how near a point is to a road
local function beside(x, y, a, b)
    local dx, dy = b.x - a.x, b.y - a.y
    local t = math.max(0, math.min(1, ((x - a.x) * dx + (y - a.y) * dy) / math.max(1, dx * dx + dy * dy)))
    return math.sqrt((a.x + dx * t - x) ^ 2 + (a.y + dy * t - y) ^ 2)
end
Doc.beside = beside
-- the way of a road, x, y, x, y...: straight, and between two steps of a unit's own round the middle, along its ring (until 2026-12-29 every road had some
-- bend of its own; the owner: "some of the paths and curves is pretty odd")
function Doc.road(a, b)
    local ra, rb = math.sqrt(a.x ^ 2 + a.y ^ 2), math.sqrt(b.x ^ 2 + b.y ^ 2)
    if not (a.own and b.own) or ra < 1 or rb < 1 then return { a.x, a.y, b.x, b.y } end
    local from = math.atan2(a.y, a.x)
    local turn = (math.atan2(b.y, b.x) - from + math.pi) % (2 * math.pi) - math.pi
    local points = {}
    for k = 0, 10 do
        local t = k / 10
        local r, w = ra + (rb - ra) * t, from + turn * t
        points[#points + 1], points[#points + 2] = math.cos(w) * r, math.sin(w) * r
    end
    return points
end
-- Everybody's steps stand in a green circle, a unit's own in the red ring round it (owner, 2026-12-29, about the first roads, which had neither: "it misses out
-- on the green and red circle benefits"). The two touch: the gap they like is the room between the steps on either side of the edge, not a strip of bare map
-- ("the green and red circles would still touch each other. So the green circle would be bigger"). The ring is as wide as it has to be (map.outer).
Doc.CIRCLE = 1000
-- how many px something so big sticks out of the ground it belongs on
function Doc.astray(own, x, y, w, up, down)
    if own then
        local nx, ny = math.max(0, math.abs(x) - w), y > up and y - up or y < -down and -(y + down) or 0
        return math.max(0, Doc.CIRCLE + 14 - math.sqrt(nx * nx + ny * ny))
    end
    return math.max(0, math.sqrt((math.abs(x) + w) ^ 2 + math.max(math.abs(y - up), math.abs(y + down)) ^ 2) - Doc.CIRCLE + 8)
end
-- the free spot nearest to x, y for something so big: on no step, no name, and rather beside a road than on it. own: on whose ground; outer: not past it
local function freeSpot(map, x, y, w, up, down, taken, reach, own, outer)
    local bx, by, best = x, y, nil
    for ring = 0, reach or 14 do
        for k = 0, math.max(0, ring * 8 - 1) do
            local a = 2 * math.pi * k / math.max(1, ring * 8) + 0.4
            local px, py = x + math.cos(a) * ring * 32, y + math.sin(a) * ring * 32
            local bad = ring * 32
            if own ~= nil then
                local off = Doc.astray(own, px, py, w, up, down)
                if outer then off = off + math.max(0, math.sqrt((math.abs(px) + w) ^ 2 + math.max(math.abs(py - up), math.abs(py + down)) ^ 2) - outer) end
                if off > 0 then bad = bad + 3000 + off * 30 end
            end
            for _, n in ipairs(map.nodes) do
                if n.x then
                    local nw, nu, nd = Doc.room(n)
                    if meets(px, py, w, up, down, n.x, n.y, nw, nu, nd) then bad = bad + 5000 end
                end
            end
            for _, t in ipairs(taken or {}) do if meets(px, py, w, up, down, t[1], t[2], t[3], t[4], t[5]) then bad = bad + 5000 end end
            for _, n in ipairs(map.nodes) do for _, f in ipairs(n.from) do
                if n.x and f.x then for _, off in ipairs({ -0.9, -0.45, 0, 0.45, 0.9 }) do if beside(px + w * off, py + (down - up) / 2, n, f) < (up + down) / 2 + 6 then bad = bad + 260 end end end
            end end
            if not best or bad < best then bx, by, best = px, py, bad end
        end
        if best < ring * 32 then break end
    end
    return bx, by
end
Doc.freeSpot = freeSpot

local maps = {}
Doc.maps = maps -- (the tests, tools/doctrineMap)
function Doc.map(id)
    if maps[id] then return maps[id] end
    local unit
    for _, u in ipairs(M.UNITS) do if u.id == id then unit = u end end
    if not unit then return id ~= "wehr" and Doc.map("wehr") or nil end
    local map = { unit = unit, nodes = {}, byName = {}, regions = {}, groups = {}, branch = {}, group = {}, pairs = {}, total = 0 }
    local names, homeless = {}, {} -- (steps that say themselves what they grow out of, lead to or once grew out of; those with no place yet)
    local places = Doc.noPlaces and {} or M.PLACES or {}
    local function put(step, cost, at, d, own, built)
        local n = { name = step[1], kind = step[2], does = step[3], icon = step[4], team = M.helps(id, step[1], own), uses = step.uses, cost = step.cost or cost,
            from = {}, own = own, built = built } -- (own: only this unit's, the page shows which are which)
        local place = (places[own and id or "everybody"] or {})[n.name]
        if place then n.x, n.y = place[1], place[2]
        elseif d and (Doc.noPlaces or step == nil or n.kind == "trait") then n.x, n.y = spot(at, d)
        else homeless[#homeless + 1] = n end
        if step.from or step.to or step.was or step.cut then names[#names + 1] = { n, step } end
        n.joins = step.to ~= nil or step.from ~= nil
        map.nodes[#map.nodes + 1], map.byName[n.name] = n, n
        map.total = map.total + n.cost
        return n
    end
    local function grow(n, ...) for _, f in ipairs({ ... }) do n.from[#n.from + 1] = f end end
    map.root = put({ unit.trait[1], "trait", unit.trait[2], unit.trait[3] }, 0, 0, 0, true, true)
    local group, built = map.group, M.BUILT[id] == true
    for _, gr in ipairs(M.GENERIC) do
        local n = {}
        for i, p in ipairs(GROUP) do n[i] = put(gr[i], M.COST.group[i], gr.at + p[2], p[1], false, M.BUILT.generic) end
        grow(n[1], map.root) grow(n[2], n[1]) grow(n[3], n[1]) grow(n[4], n[2], n[3]) grow(n[5], n[4])
        for i = 6, #gr do -- (as many as there are)
            n[i] = put(gr[i], 3, gr.at, nil, false, M.BUILT.generic)
            if not gr[i].from then grow(n[i], n[i - 1]) end
        end
        group[gr.at] = n
        map.groups[#map.groups + 1] = { gr.name, steps = n }
    end
    for b, at in ipairs({ 180, 270, 0, 90 }) do
        local br, n = unit[b], {}
        for i, p in ipairs(BRANCH) do n[i] = put(br[i + 1], M.COST.branch[i], at + p[2], p[1], true, built) end
        grow(n[1], group[at][2], group[at][5]) grow(n[2], group[at][3], group[at][5])
        grow(n[3], n[1]) grow(n[4], n[1], n[2]) grow(n[5], n[2]) grow(n[6], n[3], n[4], n[5]) grow(n[7], n[6]) grow(n[8], n[6])
        n[7].other, n[8].other, n[7].last, n[8].last = n[8], n[7], true, true
        map.pairs[#map.pairs + 1] = { n[7], n[8] }
        for i = 9, #br - 1 do
            n[i] = put(br[i + 1], 4, at, nil, true, built)
            if not br[i + 1].from then grow(n[i], n[i == 9 and 6 or i - 1]) end
        end
        map.branch[at] = n
        map.regions[#map.regions + 1] = { br[1], steps = n }
    end
    for i, at in ipairs({ 225, 315, 45, 135 }) do
        local n = put(unit[4 + i], M.COST.bridge, at, BRIDGE, true, built)
        grow(n, group[at][5], map.branch[(at - 45) % 360][5], map.branch[(at + 45) % 360][3])
    end
    local two = map.branch[180][2]
    two.was = { map.byName["FULL POCKETS"] } -- (it grew out of that until FIRST AID KIT took its place)
    for _, e in ipairs(names) do
        local n, step = e[1], e[2]
        local function named(list, fn)
            for _, name in ipairs(list or {}) do
                local o = map.byName[name]
                if o then fn(o) else print("[germanSide] doctrine: " .. n.name .. " is joined to " .. name .. ", which " .. id .. " doesn't have") end
            end
        end
        named(step.from, function(o) grow(n, o) end)
        named(step.to, function(o) grow(o, n) n.to = n.to or {} n.to[#n.to + 1] = o end)
        named(step.cut, function(o) for i = #n.from, 1, -1 do if n.from[i] == o then table.remove(n.from, i) end end end)
        named(step.was, function(o) n.was = n.was or {} n.was[#n.was + 1] = o end)
    end
    -- a step without a place: beside what it grows out of, further out; or between that and what it leads to
    for _, n in ipairs(homeless) do
        local x, y, k = 0, 0, 0
        for _, list in ipairs({ n.from, n.to or {} }) do for _, f in ipairs(list) do if f.x then x, y, k = x + f.x, y + f.y, k + 1 end end end
        x, y = x / math.max(1, k), y / math.max(1, k)
        local far = math.max(1, math.sqrt(x * x + y * y))
        local w, up, down = Doc.room(n)
        local out = far + (n.to and 0 or 140)
        if n.own then out = math.max(out, Doc.CIRCLE + 110) end
        n.x, n.y = freeSpot(map, x / far * out, y / far * out, w, up, down, nil, 24, n.own == true)
    end
    map.outer = Doc.CIRCLE + 200
    for _, n in ipairs(map.nodes) do
        local w, up, down = Doc.room(n)
        map.outer = math.max(map.outer, 30 + math.sqrt((math.abs(n.x) + w * 0.8) ^ 2 + math.max(math.abs(n.y - up), math.abs(n.y + down)) ^ 2))
    end
    -- how far it goes, and where the names of its topics stand: near their middle, on nothing else
    map.box = { -map.outer, -map.outer, map.outer, map.outer }
    local taken = {}
    for i, p in ipairs(map.pairs) do taken[i] = { (p[1].x + p[2].x) / 2, (p[1].y + p[2].y) / 2, 32, 32, 32 } end -- (the word OR)
    local function title(t, w, up, down, own)
        local x, y = 0, 0
        for _, n in ipairs(t.steps) do x, y = x + n.x / #t.steps, y + n.y / #t.steps end
        t[2], t[3] = freeSpot(map, x, y, w, up, down, taken, 24, own, own and map.outer or nil)
        taken[#taken + 1] = { t[2], t[3], w, up, down }
    end
    for _, t in ipairs(map.regions) do -- (and, for all of the map on one screen, where the words are twice as big beside it: outside of everything)
        title(t, math.max(#t[1] * 13 + 10, 140), 62, 26, true)
        local x, y = 0, 0
        for _, n in ipairs(t.steps) do x, y = x + n.x, y + n.y end
        local a = math.atan2(y, x)
        if math.abs(math.sin(a)) > 0.7 then a = t[3] < 0 and math.rad(-138) or math.rad(138) end -- (one at the top or the bottom: at its left, there is no room over or under it on the screen)
        t[4], t[5] = math.cos(a) * (map.outer + 90) + (math.cos(a) < 0 and -1 or 1) * #t[1] * 25, math.sin(a) * (map.outer + 90)
    end
    for _, t in ipairs(map.groups) do title(t, #t[1] * 5.5 + 6, 14, 14, false) end
    maps[id] = map
    return map
end
function Doc.mapOf(p) return Doc.map(W.unitOf(p).id) end
-- whether a learned step hangs on what is reached: by its roads, or by one it had when it was learned (was: nobody loses a step because the map changed)
function Doc.holds(n, reached)
    for _, f in ipairs(n.from) do if reached[f] then return true end end
    for _, f in ipairs(n.was or {}) do if reached[f] then return true end end
    return false
end

-- ---------------------------------------------------------------- the points
-- all that can be learned on a map: of the last two of a branch, one
function Doc.whole(map)
    local n = map.total
    for _, k in ipairs(map.nodes) do if k.other then n = n - k.cost / 2 end end
    return n
end
function Doc.most(war, rank)
    local held = math.max(0, (tonumber(war.day) or 1) - 1)
    return math.min(Doc.whole(Doc.map("wehr")), M.CAP + math.floor(held * M.BY_DAY) + M.BY_RANK * (math.max(1, math.min(13, tonumber(rank) or 1)) - 1))
end

-- a war's own book. One from before there was a doctrine gets what its days would have brought, 2 points each
function Doc.book(p)
    local war = type(p) == "table" and p.gsWar
    if type(war) ~= "table" then return nil end
    if type(war.doctrine) ~= "table" or type(war.doctrine.has) ~= "table" then
        war.doctrine = { earned = math.min(Doc.most(war, p.rank), M.START + 2 * math.max(0, (tonumber(war.day) or 1) - 1)), has = {}, raised = true }
    end
    -- once: a war that stood at the old limit (until 2026-12-28) had thrown away what it won since. It gets a point for every day it has held
    if not war.doctrine.raised then
        local held = math.max(0, (tonumber(war.day) or 1) - 1)
        local earned = tonumber(war.doctrine.earned) or 0
        if earned >= math.min(60, 40 + math.floor(held / 10)) - 1 then war.doctrine.earned = math.max(earned, math.min(Doc.most(war, p.rank), M.START + held)) end
        war.doctrine.raised = true
    end
    -- In co-op one war is fought with whatever unit he joins. Each unit has its own steps and its own points, as when he plays alone: what a
    -- unit's missions brought (owner, 2026-12-29: "it should follow the rules of singleplayer"; until then every unit had all of them to spend)
    local book, id = war.doctrine, W.unitOf(p).id
    if not book.apart then Doc.apart(book) end
    if book.unit ~= id then
        if book.unit then
            book.kept = type(book.kept) == "table" and book.kept or {}
            book.kept[book.unit], book.has = book.has, type(book.kept[id]) == "table" and book.kept[id] or {}
            book.kept[id] = nil
            book.points[book.unit], book.earned = book.earned, tonumber(book.points[id]) or M.START
            book.points[id] = nil
        end
        book.unit = id
    end
    return book
end
-- once, a book from before: the unit he has spent the most on goes on with all of the points, any other keeps the steps it has learned
function Doc.apart(book)
    book.apart, book.points = true, type(book.points) == "table" and book.points or {}
    if not book.unit or type(book.kept) ~= "table" or not next(book.kept) then return end
    local function cost(id, has)
        local n, map = 0, W.UNIT[id] and Doc.map(id)
        for name in pairs(map and type(has) == "table" and has or {}) do n = n + (map.byName[name] and map.byName[name].cost or 0) end
        return n
    end
    local all, spent = tonumber(book.earned) or 0, { [book.unit] = cost(book.unit, book.has) }
    for id, has in pairs(book.kept) do spent[id] = cost(id, has) end
    local first = book.unit
    for id, n in pairs(spent) do if n > spent[first] then first = id end end
    for id, n in pairs(spent) do
        local earned = id == first and all or math.max(M.START, n)
        if id == book.unit then book.earned = earned else book.points[id] = earned end
    end
end

function Doc.points(p)
    p = p or player
    local book, spent = Doc.book(p), 0
    if not book then return 0, 0, 0, M.CAP end
    for _, n in ipairs(Doc.mapOf(p).nodes) do if book.has[n.name] and n.built then spent = spent + n.cost end end
    return math.max(0, book.earned - spent), spent, book.earned, Doc.most(p.gsWar, p.rank) -- (never under 0: a step can cost more than when he learned it)
end

-- what a mission brings: LESSONS LEARNED and VOLUNTEERS among it
function Doc.pays(p, level, won)
    if not won then return W.knows("LESSONS LEARNED", p) and 1 or 0 end
    return (M.PAY[level] or M.PAY[2]) + ((tonumber(level) or 2) >= 3 and W.knows("VOLUNTEERS", p) and 1 or 0)
end

function Doc.paid(p, level, won)
    local book = Doc.book(p)
    if not book then return 0 end
    local before = book.earned
    book.earned = math.max(before, math.min(Doc.most(p.gsWar, p.rank), before + Doc.pays(p, level, won)))
    return book.earned - before
end

-- the Americans' answer: how many more of them a mission has for what is spent
function Doc.answer(p)
    local _, spent = Doc.points(p)
    return math.floor(math.min(60, spent) / M.ANSWER) + math.floor(math.max(0, spent - 60) / M.LATER)
end

-- ---------------------------------------------------------------- learning
local function has(p, n) local book = Doc.book(p) return n.kind == "trait" or book ~= nil and book.has[n.name] == true and n.built == true end

function Doc.state(n, p)
    p = p or player
    if has(p, n) then return "on" end
    if n.other and has(p, n.other) then return "shut" end
    for _, f in ipairs(n.from) do if has(p, f) then return "open" end end
    return "far"
end

-- (co-op, script_doctrineCoop.lua: in a player's turn it is his war that is asked; outside of anybody's, whether one of them knows it)
function W.knows(name, p)
    -- (a co-op battle that started without anybody's doctrine has none: never this machine's own book instead)
    if not p and not W.ctx and type(player) == "table" and player.gameState == 0 and G.coopProfileOpen() == "campaign" then
        return Doc.coop() and Doc.co.anybody(name) or false
    end
    p = p or player
    if not G.inGermanCampaign(p) or type(p.gsWar) ~= "table" then return false end
    local n = Doc.mapOf(p).byName[name]
    return n ~= nil and n.kind ~= "trait" and has(p, n)
end
function Doc.coop() return false end -- a co-op battle with everybody's doctrine in it: script_doctrineCoop.lua

-- a war whose doctrine this player spends: alone, or his co-op career's, between battles
local function mayLearn() return type(player) == "table" and player.gameState ~= 0 and (W.on() or G.inGermanCampaign() and G.coopProfileOpen() == "campaign") end
function Doc.save() if G.coopProfileOpen() == "campaign" then Doc.co.save() else ProfileStore.save(SLOT, player) end end

function Doc.learn(name)
    local n = mayLearn() and Doc.book(player) and Doc.mapOf(player).byName[name]
    if not n then return false, "No such step" end
    local state = Doc.state(n)
    if state == "on" then return false, "Learned already" end
    if state == "shut" then return false, "You took the other" end
    if state == "far" then return false, "Not reached yet" end
    if not n.built then return false, "Not built yet" end
    if n.cost > Doc.points() then return false, "Not enough points" end
    if player.ui_gameStarted == 1 and not W.on() then return false, "Not during a mission" end -- (co-op: the host has the war as it was at the start)
    player.gsWar.doctrine.has[name] = true
    Doc.fit()
    G.waits.settle()
    Doc.save()
    return true
end

-- one that nothing grows out of can be given back, for a day (as ASK FOR OTHERS). Why not, or nil
function Doc.kept(n)
    if n.kind == "trait" or not has(player, n) then return "Not learned" end
    if player.ui_gameStarted == 1 or player.gsWar.mission or player.gsWar.over then return "Not now" end
    local map, reached = Doc.mapOf(player), {}
    reached[map.root] = true
    for _ = 1, #map.nodes do -- (what is still held together without it)
        for _, m in ipairs(map.nodes) do
            if m ~= n and has(player, m) and Doc.holds(m, reached) then reached[m] = true end
        end
    end
    for _, m in ipairs(map.nodes) do if m ~= n and has(player, m) and not reached[m] then return m.name .. " grows out of it" end end
    return nil
end

function Doc.giveBack(name)
    local n = mayLearn() and Doc.book(player) and Doc.mapOf(player).byName[name]
    if not n then return false, "No such step" end
    local why = Doc.kept(n)
    if why then return false, why end
    player.gsWar.doctrine.has[name] = nil
    if W.on() and not W.wait(1) or not W.on() and not G.coopWar.wait(player, true) then -- (the day)
        player.gsWar.doctrine.has[name] = true
        return false, "Not now"
    end
    Doc.fit()
    Doc.save()
    return true
end

-- everything at once, for the one day (owner, 2026-12-27: "instead of having to go one by one")
function Doc.learnedAny()
    local book = Doc.book(player)
    return book ~= nil and next(book.has) ~= nil
end
function Doc.stays() -- why not, or nil
    if not Doc.learnedAny() then return "Nothing learned" end
    if player.ui_gameStarted == 1 or player.gsWar.mission or player.gsWar.over then return "Not now" end
    return nil
end
function Doc.reset()
    local book = mayLearn() and Doc.book(player)
    if not book then return false, "No war" end
    local why = Doc.stays()
    if why then return false, why end
    local was = book.has
    book.has = {}
    if W.on() and not W.wait(1) or not W.on() and not G.coopWar.wait(player, true) then -- (the day)
        player.gsWar.doctrine.has = was
        return false, "Not now"
    end
    Doc.fit()
    Doc.save()
    return true
end

-- a new war of the unit: a little of what the last one taught
local plainAgain = W.again
function W.again(...)
    local days = type(player.gsWar) == "table" and math.max(0, (tonumber(player.gsWar.day) or 1) - 1) or 0
    local results = { plainAgain(...) }
    if results[1] and type(player.gsWar) == "table" then
        player.gsWar.doctrine = { earned = M.START + math.min(M.AGAIN, math.floor(days / 10)), has = {} }
        ProfileStore.save(SLOT, player)
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- the men
local FOOD, SCHOOL = 20, 20 -- (GOOD FOOD: health; DRILL: a new man's experience, two promotions)

local vanillaCreate = createAlliedSoldier
function createAlliedSoldier(d, ...)
    local results = { vanillaCreate(d, ...) }
    if type(d) == "table" and G.inGermanCampaign() then d.gsNew, d.gsFood, d.gsCharm, d.gsTied = true, nil, nil, nil end -- (a new man, sometimes in a dead one's table)
    return unpack(results)
end

-- Where a unit's own steps come in (script_doctrineVolks.lua): start(m) a mission begins, second(m) once a second in it, frame(m) before every
-- frame, bonus(d, want, m) more in a man's lasting buff (want.hidden = true: nobody sees him at all), cover(d) more % for the cover he is in, health()
-- more health for every man, newman(d) a recruit the first time he is seen; by a step's name: again(m) true if the press only ends it, tip(m) other words under the mouse while it lasts.
-- script_doctrineKit.lua: what several units' steps have in common
Doc.hooks = { start = {}, second = {}, frame = {}, bonus = {}, cover = {}, health = {}, newman = {}, again = {}, tip = {} }
local hooks = Doc.hooks

-- (in a co-op player's turn: his own men only)
local function mine(d) return type(d) == "table" and d.faction == "allied" and d.playerControlled == 1 and (not W.ctx or W.ctx.seat == "own" or Doc.co.seatOf(d) == W.ctx.seat) end
function Doc.six() -- the roster: his six, the dead among them too
    local men = {}
    for i, d in ipairs(player.deployedTroops) do if mine(d) and (W.ctx or i <= 6) then men[#men + 1] = d end end
    return men
end
-- a mark on an American, one for each player who counts him (co-op)
function Doc.mark(name) return W.ctx and name .. W.ctx.seat or name end
-- so many of his dead are replaced in this mission. The game's own way in a war alone; in co-op nobody's place is filled, so one of the computer's comes
function Doc.reserve(m, n)
    if W.ctx then m.reserve = (tonumber(m.reserve) or 0) + n else player.bcModReplacement = (tonumber(player.bcModReplacement) or 0) + n end
end
local function squad()
    local men = {}
    for _, d in ipairs(player.deployedTroops) do if mine(d) and d.dead ~= 1 then men[#men + 1] = d end end
    return men
end
local function standing()
    local men = {}
    for _, d in ipairs(squad()) do if (tonumber(d.health) or 0) > 10 then men[#men + 1] = d end end
    return men
end

-- a gun that could not jam (CLEAN GUNS, a step of the first day): as it was
local function plainGun(d)
    local w = d.weapon
    if type(w) == "table" and w.gsJam then w.jam, w.gsJam = w.gsJam, nil end
end

-- GUN DRILL: a try to clear a jammed gun works with 10% + his experience in the game (ai.lua ~436), here with JAM more (owner, 2026-12-26: "make
-- it so that the chances of clearing the jam is higher than just always clearing it in 3 seconds"). Asked there: qm.toml germanSide-gunDrill
local JAM = 30
function G.gunDrill(d) return mine(d) and W.knows("GUN DRILL") and JAM or 0 end

-- SPREAD OUT: a blast's splinters (the game's exploDamageCheck takes his damageResist off them; a hit right on him kills as ever)
local SPREAD = 50
local vanillaBlast = exploDamageCheck
function exploDamageCheck(d, ...)
    if not mine(d) or not W.knows("SPREAD OUT") then return vanillaBlast(d, ...) end
    local resist = tonumber(d.damageResist) or 0
    d.damageResist = 100 - (100 - resist) * (100 - SPREAD) / 100
    local results = { vanillaBlast(d, ...) }
    d.damageResist = resist
    return unpack(results)
end

-- KEEP LOW and STEEL CORES: the game's roll whether cover takes a bullet is its cover - the shooter's penetration, in percent
local LOW, CORES = 15, 20
local vanillaCover = savedByCover
function savedByCover(d, shooter, ...)
    local by = (mine(d) and W.knows("KEEP LOW") and -LOW or 0) + (mine(shooter) and W.knows("STEEL CORES") and CORES or 0)
    if mine(d) then for _, fn in ipairs(hooks.cover) do by = by - fn(d) end end
    if by == 0 or type(shooter) ~= "table" then return vanillaCover(d, shooter, ...) end
    local was = shooter.penetration
    shooter.penetration = (tonumber(was) or 0) + by
    local results = { vanillaCover(d, shooter, ...) }
    shooter.penetration = was
    return unpack(results)
end

-- FRESH CLIP: the game's ten steps of a reload go by twice as fast (about 6 seconds).
-- And every step that lets somebody run faster: the game asks for a man's moveBonus in its trench mode only (ai.lua ~1167), so until the night of
-- 2026-12-26 GOOD BOOTS did nothing at all. His speed (the game's: speed less the gun's weight) is that much higher while the game moves him.
local vanillaInfantry = infantryUpdate
function infantryUpdate(dt, ...)
    if player.gameState ~= 0 or not (W.on() or Doc.coop()) then return vanillaInfantry(dt, ...) end
    local quick = {}
    for _, d in ipairs(player.deployedTroops) do
        local bonus = d.faction == "allied" and tonumber(d.moveBonus) or d.gsSlow and -d.gsSlow or 0 -- (gsSlow: the Feldgendarmerie's CHECKPOINT)
        if bonus ~= 0 then
            local more = ((tonumber(d.speed) or 0) - (type(d.weapon) == "table" and tonumber(d.weapon.bulk) or 0)) * bonus / 100
            d.speed = d.speed + more
            quick[d] = more
        end
    end
    if W.knows("FRESH CLIP") then
        for _, d in ipairs(player.deployedTroops) do
            if mine(d) and type(d.state) == "string" and d.state:find("^reload") and (W.on() or Doc.co.of(d, W.knows, "FRESH CLIP")) then d.stateTimer = (tonumber(d.stateTimer) or 0) - (tonumber(dt) or 0) end
        end
    end
    local results = { pcall(vanillaInfantry, dt, ...) }
    for d, more in pairs(quick) do d.speed = d.speed - more end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- ---------------------------------------------------------------- the fifth step of every group (owner, 2026-12-27)
-- NIGHT EYES: what night and rain take off how far a man sees (bcDetectBonus, asked at every look for a target)
local vanillaSight = bcDetectBonus
function bcDetectBonus(d, ...)
    local bonus = vanillaSight(d, ...)
    if (tonumber(bonus) or 0) < 0 and mine(d) and W.knows("NIGHT EYES") then return 0 end
    return bonus
end
-- BATTLE HARDENED (the Volksgrenadiers have an OLD HANDS of their own)
local OLD = 1.25
local vanillaGiveXp = giveXp
function giveXp(d, xp, ...)
    if mine(d) and type(xp) == "number" and W.knows("BATTLE HARDENED") then xp = xp * OLD end
    return vanillaGiveXp(d, xp, ...)
end
-- DROP AND ROLL (every second alight, ROLL % that he is out; "out after 2 seconds" was "way too strong", the owner the same day), FULL CANTEENS (CALM seconds without a hit, then SIP health a second) and LISTENING POST
local ROLL, CALM, SIP, EARS = 33, 5, 2, 500
local function care(d, roll, drink)
    if roll and (tonumber(d.onFire) or 0) > 0 and (tonumber(d.health) or 0) > 0 and randNbr(100) <= ROLL then
        d.onFire, d.state, d.pinned, d.stateTimer, d.targetx, d.targety = 0, "idle", 0, 0, d.x, d.y
    end
    local health = tonumber(d.health) or 0
    d.gsCalm = health >= (tonumber(d.gsHealth) or health) and (tonumber(d.gsCalm) or 0) + 1 or 0
    if drink and health > 10 and d.gsCalm >= CALM and health < (tonumber(d.maxHealth) or 100) then
        health = math.min(d.maxHealth, health + SIP)
        d.health = health
    end
    d.gsHealth = health
end
local function listen(men)
    for _, a in ipairs(player.deployedTroops) do
        if a.faction == "axis" and a.dead ~= 1 and (tonumber(a.health) or 0) > 10 then
            for _, d in ipairs(men) do
                if (a.x - d.x) ^ 2 + (a.y - d.y) ^ 2 < EARS ^ 2 then
                    if hasBuffByTag("stealth", a) or hasBuffByTag("camo", a) then unstealth(a) end
                    a.flagged = math.max(tonumber(a.flagged) or 0, 3)
                    break
                end
            end
        end
    end
end
-- STEADY HANDS: the game picks where the rocket goes when he takes aim and it flies there a moment later (state "bazooka1",
-- fragx/fragy): pulled STEADY of the way to the nearest vehicle or man of theirs within reach of that spot
local STEADY, REACH = 0.7, 220
local function steady()
    for _, d in ipairs(player.deployedTroops) do
        if mine(d) then
            if d.state ~= "bazooka1" then d.gsSteady = nil
            elseif not d.gsSteady and d.fragx then
                d.gsSteady = true
                local best, near = nil, REACH ^ 2
                for _, list in ipairs({ player.deployedVehicles, player.deployedTroops }) do
                    for _, o in ipairs(list) do
                        local far = (o.x - d.fragx) ^ 2 + (o.y - d.fragy) ^ 2
                        if o.faction == "axis" and (tonumber(o.health) or 0) > 10 and far < near then best, near = o, far end
                    end
                    if best then break end -- (a vehicle before a man)
                end
                if best then d.fragx, d.fragy = d.fragx + (best.x - d.fragx) * STEADY, d.fragy + (best.y - d.fragy) * STEADY end
            end
        end
    end
end
Doc.steady = steady
-- BIG PLANS: a 4th battle condition that helps, one of two offered on the briefing. The game's own (its pictures, words and
-- effects): its questions "is this condition on?" answer yes for the chosen one too.
Doc.PLANS = { 3, 10, 14, 16, 21, 22, 29, 33, 36, 40, 41, 46 }
function Doc.plans(m) -- the two offered, made once a mission; nil without the step
    if not (m and W.knows("BIG PLANS")) then return nil end
    if type(m.plans) ~= "table" then
        local taken, pool = {}, {}
        for i = 1, 3 do if type(player.bc[i]) == "table" then taken[player.bc[i].id] = true end end
        for _, id in ipairs(Doc.PLANS) do if not taken[id] then pool[#pool + 1] = id end end
        local first = table.remove(pool, randNbr(#pool))
        m.plans = { first, table.remove(pool, randNbr(#pool)) }
        m.plan = first
    end
    return m.plans
end
local vanillaCheckBc = checkBc
function checkBc(id, ...)
    if vanillaCheckBc(id, ...) then return true end
    local m = type(player) == "table" and player.gameType == 0 and W.on() and W.mission()
    return m and m.plan == id and W.knows("BIG PLANS") or false
end

-- TOURNIQUETS: who goes down doesn't bleed (the game's noBleed, which every new hit on him ends) until TIED seconds are over
local TIED = 60
local function tie(d, knows)
    local health = tonumber(d.health) or 0
    if health > 10 or health <= 0 then
        if d.gsTied then d.gsTied, d.noBleed = nil, 0 end
    elseif not d.gsTied then
        if knows and d.noBleed ~= 1 then d.gsTied, d.noBleed = player.missionTime + TIED, 1 end
    elseif d.gsTied > 0 then
        if player.missionTime < d.gsTied then d.noBleed = 1 else d.gsTied, d.noBleed = 0, 0 end
    end
end

-- a man with so much experience (giveXp's steps, without its fanfare)
function Doc.school(d, xp)
    if (tonumber(d.xp) or 0) >= xp then return end
    local level = math.max(tonumber(d.level) or 1, 1 + math.floor(xp / 10))
    d.promo = (tonumber(d.promo) or 0) + level - (tonumber(d.level) or 1)
    d.xp, d.level = xp, level
    pcall(assignNextPerk, d)
end

-- what stays on a man, put on or taken off: between missions and once a second in one
function Doc.fit()
    if not W.on() or type(player.gsWar) ~= "table" then return end
    local food, drill, charm = W.knows("GOOD FOOD") and FOOD or 0, W.knows("DRILL"), W.knows("LUCKY CHARM") and 1 or 0
    for _, fn in ipairs(hooks.health) do food = food + fn() end
    for _, d in ipairs(squad()) do
        local lucky = tonumber(d.gsCharm) or 0
        if lucky ~= charm then -- (the game fills his saves up to maxSave when a mission begins)
            d.maxSave, d.save = math.max(0, (tonumber(d.maxSave) or 0) + charm - lucky), math.max(0, (tonumber(d.save) or 0) + charm - lucky)
            d.gsCharm = charm > 0 and charm or nil
        end
        local ate = tonumber(d.gsFood) or 0
        if ate ~= food then
            d.maxHealth = math.max(20, (tonumber(d.maxHealth) or 100) + food - ate)
            if (tonumber(d.health) or 0) > 10 then d.health = math.max(11, math.min(d.maxHealth, d.health + food - ate)) end
            d.gsFood = food > 0 and food or nil
        end
        if d.gsNew then
            d.gsNew = nil
            if drill then Doc.school(d, SCHOOL) end
            for _, fn in ipairs(hooks.newman) do fn(d) end
        end
        plainGun(d)
    end
end

-- the lasting buff; rapid: RAPID FIRE is on; led: an officer of his is near (SQUAD LEADER: LEAD % more hits, the game's skillBonus)
local LEAD, NEAR = 33, 300
local MOST = { skill = 20, bulk = 85, stealth = 90, resist = 70 } -- (all steps together, for one man: plans/doctrine.md; resist with the actions)
-- so many points of combat skill, as the game's skillBonus: a percent of what he has
function Doc.asPercent(d, n) return math.floor(n * 100 / math.max(10, tonumber(d.skill) or 30) + 0.5) end
local function buff(d, rapid, led, m)
    local want = { moveBonus = W.knows("GOOD BOOTS") and 15 or 0, skillBonus = led and LEAD or 0, healBonus = d.spec == "medic" and W.knows("GOOD MEDIC") and 100 or 0,
        bulkBonus = W.knows("SPARE MAGAZINES") and (rapid and 75 or 50) or rapid and 50 or 0, burstBonus = rapid and 50 or 0, stealth = 0,
        pinResist = 0, damageResist = 0, detectBonus = 0, hawkEye = 0 } -- (hawkEye 1: he sees through leaves)
    if W.knows("IRON NERVES") then want.pinResist = want.pinResist + 40 end
    if W.knows("CAMOUFLAGE") and math.abs((d.targetx or d.x) - d.x) < 5 and math.abs((d.targety or d.y) - d.y) < 5 and underCover(d) then
        want.stealth = want.stealth + 30
    end
    for _, fn in ipairs(hooks.bonus) do fn(d, want, m) end
    want.skillBonus, want.bulkBonus = math.min(want.skillBonus, Doc.asPercent(d, MOST.skill)), math.min(want.bulkBonus, MOST.bulk)
    want.stealth, want.hidden = want.hidden and 100 or math.min(want.stealth, MOST.stealth), nil
    want.pinResist, want.damageResist = math.min(want.pinResist, 100), math.min(want.damageResist, MOST.resist)
    local any, own = false, nil
    for _, v in pairs(want) do if v ~= 0 then any = true end end
    d.buff = type(d.buff) == "table" and d.buff or {}
    for i = #d.buff, 1, -1 do
        if d.buff[i].buffType == "gsDoctrine" then
            if any and not own then own = d.buff[i] else table.remove(d.buff, i) end
        end
    end
    if not any then return end
    if not own then
        buffer(d, "")
        own = d.buff[#d.buff]
        own.buffType = "gsDoctrine"
    end
    own.buffTimer = 999
    for k, v in pairs(want) do own[k] = v end
end
local function buffAll(rapid)
    local men, officers, m = squad(), {}, W.mission()
    if Doc.leaders and Doc.coop() then officers = Doc.leaders() -- (co-op: any player's, for everybody's men: script_doctrineCoop.lua)
    elseif W.knows("SQUAD LEADER") then
        for _, d in ipairs(men) do if d.spec == "officer" and (tonumber(d.health) or 0) > 10 then officers[#officers + 1] = d end end
    end
    for _, d in ipairs(men) do
        local led = false
        for _, o in ipairs(officers) do if o ~= d and (o.x - d.x) ^ 2 + (o.y - d.y) ^ 2 < NEAR ^ 2 then led = true end end
        buff(d, rapid, led, m)
    end
end

-- ---------------------------------------------------------------- a mission
-- the first of them you will meet, marked as by the Storch (the game counts `flagged` down)
local function scout(m)
    local front, first = 0, nil
    for _, d in ipairs(standing()) do front = math.max(front, d.x) end
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and d.dead ~= 1 and d.health > 10 and (not first or math.abs(d.x - front) < math.abs(first.x - front)) then first = d end
    end
    if not first then return end
    m.scouted = true
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and d.dead ~= 1 and math.abs(d.x - first.x) < 350 then
            d.flagged = 900
            if hasBuffByTag("stealth", d) or hasBuffByTag("camo", d) then unstealth(d) end
        end
    end
end

-- something to pick up (the game's: a click with a man beside it); life: seconds until it is gone
local function drop(name, x, y, life)
    local l = { name = "loot_" .. name, x = x, y = y, size = 10, life = life, flagged = 1, faction = "allied", argument = "", rotation = math.rad(randNbr(360)) }
    screenSanity(l)
    player.lootables[#player.lootables + 1] = l
    return l
end
-- FIELD POST: only what stays with a man (+5 health, +5 morale, +100 px sight, 3 XP, a little faster)
local PARCEL = { "ration", "loveLetter", "binos", "medal", "panzerChocolate" }
local function parcel(m)
    local x, y, men = 0, 0, standing()
    if m.type == "drop" and m.zone then x, y = m.zone, m.zoneY -- (they are still in the air)
    elseif #men == 0 then return
    else for _, d in ipairs(men) do x, y = x + d.x / #men, y + d.y / #men end end
    drop(PARCEL[randNbr(#PARCEL)], x + 60, math.max(80, math.min(640, y + 30)), 999)
end
-- FULL POCKETS: one in POCKETS of the Americans who died since the last second
local POCKETS, INSIDE = 5, { "medPack", "medPack", "ration", "frag", "frag", "beer" }
local function pockets(m, knows)
    local mark = Doc.mark("gsPockets")
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and d.dead == 1 and not d[mark] and not d.gsPockets then
            d[mark] = true
            if knows and randNbr(POCKETS) == 1 then drop(INSIDE[randNbr(#INSIDE)], d.x + randNbr(40) - 20, d.y + randNbr(40) - 20, 180) end
        end
    end
end

-- HARD LESSON: a hole for each of them where he stands, once; who comes by parachute digs when all are down (m.air; in co-op the drop is the mission's)
local function lesson(m)
    local mission = player.gsSpecial
    if m.air or type(mission) == "table" and mission.air then return end
    m.digs = nil
    for _, d in ipairs(standing()) do createShellScrape(d.x, d.y) end
end

function Doc.second(m)
    m.used = type(m.used) == "table" and m.used or {}
    if m.digs then lesson(m) end
    local rapid = m.rapid and player.missionTime < m.rapid
    if not rapid then m.rapid = nil end
    for _, fn in ipairs(hooks.second) do fn(m) end
    buffAll(rapid)
    Doc.fit()
    if not m.scouted and W.knows("SCOUT REPORT") then scout(m) end
    pockets(m, W.knows("FULL POCKETS"))
    if W.knows("LISTENING POST") then listen(standing()) end
    local tourniquets, roll, drink = W.knows("TOURNIQUETS"), W.knows("DROP AND ROLL"), W.knows("FULL CANTEENS")
    for _, d in ipairs(squad()) do
        care(d, roll, drink)
        tie(d, tourniquets)
        -- (the game's first aid kit gives a fallen man his health, but only its medics get him up again: ai.lua ~6587)
        if d.state == "dead" and (tonumber(d.health) or 0) > 10 then d.state, d.pinned = "idle", 0 end
    end
end

-- (what they bring to use lies in front of them, W.layOut in script_war.lua; as many as nobody carries already)
function Doc.start(m)
    m.used, m.rapid, m.scouted = {}, nil, nil
    local men = standing()
    local function carry(field)
        local n = 0
        for _, d in ipairs(men) do if (tonumber(d[field]) or 0) > 0 then n = n + 1 end end
        return n
    end
    if W.knows("PANZERFAUST") then
        local have = carry("lootFaust")
        -- (everybody has one: one more only for the units that are given them for each mission)
        if #men > 0 and (have == 0 or have == #men and W.unitOf().faust) then W.layOut({ "panzerFaust" }, men, m) end
    end
    for _, fn in ipairs(hooks.start) do fn(m) end
    if W.knows("STICK GRENADES") then W.layOut(W.copies("frag", 3 - carry("lootFrag")), men, m) end
    if W.knows("ANTI-TANK GRENADE") then W.layOut(W.copies("atGrenade", 2 - carry("atGrenade")), men, m) end
    if W.knows("FIRST AID KIT") then W.layOut(W.copies("medKit", 1 - carry("medicBag")), men, m) end
    if W.knows("FIELD POST") then parcel(m) end
    local last = player.gsWar.last
    m.digs = W.knows("HARD LESSON") and type(last) == "table" and last.won == false or nil
    Doc.second(m)
end

local plainField = W.setField
function W.setField(m, ...)
    local results = { plainField(m, ...) }
    if W.on() and m == W.mission() then Doc.start(m) end
    return unpack(results)
end

-- ---------------------------------------------------------------- the actions
local function sound(name)
    local s = rawget(_G, name)
    if s and s.clone then pcall(function() s:clone():play() end) end
end

-- each: does it, true if it did ("later": it counts once its spot is clicked)
local ACTS = {}
ACTS["DIG IN"] = function(men)
    for _, d in ipairs(men) do createShellScrape(d.x, d.y) end
    sound("buildSound")
    return true
end
ACTS["SMOKE"] = function(men)
    local front, y = 0, 0
    for _, d in ipairs(men) do front, y = math.max(front, d.x), y + d.y / #men end
    y = math.max(250, math.min(470, y))
    if #player.deco == 0 then player.deco[1] = { name = "dirt1", x = front, y = y, size = 1, rotation = 0 } end -- (the game's sound asks for the last one)
    for k = -2, 2 do artySmokeBlast(front + 280, y + k * 95) end
    return true
end
ACTS["RAPID FIRE"] = function(men, m)
    m.rapid = player.missionTime + 20
    buffAll(true)
    return true
end
ACTS["SCHNAPPS"] = function(men)
    local any = false
    for _, d in ipairs(men) do
        local most = tonumber(d.maxMorale) or 100
        if (tonumber(d.morale) or 0) < most then any, d.morale = true, most end
    end
    if not any then return false, "Everybody is in good spirits" end
    return true
end
ACTS["GET UP!"] = function(men)
    local any = false
    for _, d in ipairs(men) do
        if (tonumber(d.pinned) or 0) ~= 0 or d.state == "pinned" or d.state == "pinCover" then
            any, d.pinned, d.state, d.stateTimer, d.actionTimer = true, 0, "idle", 0, 0.2
        end
    end
    if not any then return false, "Nobody is pinned" end
    return true
end
ACTS["BANDAGES"] = function(men)
    local any = false
    for _, d in ipairs(men) do
        if d.health < d.maxHealth then any, d.health = true, math.min(d.maxHealth, d.health + 50) end
    end
    if not any then return false, "Nobody is hurt" end
    return true
end
-- An action that needs a spot: the click of the game's own artillery call (a signaller's third, mousePrompt 9), caught in Doc.aimed before the
-- game would ask for a radio (ai.lua ~6124). ON_SPOT[name](x, y): what then happens there.
-- m.aim = { name, man = whose order it is }
local ON_SPOT = {}
local function aim(name, men, words)
    if (tonumber(mousePrompt) or 0) ~= 0 then return false, "Finish the other order first" end
    W.mission().aim = { name = name, man = men[1].id }
    mousePrompt, mousePrompter, mousePromptLock = 9, men[1].id, 1
    anounceStuff(words)
    return "later"
end
function Doc.prompt() return mousePrompt end -- (in co-op a teammate's own: script_doctrineCoop.lua)
function Doc.aimed(m)
    local aimed = m.aim
    if type(aimed) ~= "table" then return end
    local man
    for _, d in ipairs(player.deployedTroops) do if d.id == aimed.man then man = d end end
    if man and man.callID == 3 and ON_SPOT[aimed.name] then
        local name = aimed.name
        man.callID, m.aim = 0, nil
        if ON_SPOT[name](man.callx, man.cally, m) ~= false then m.used[name] = (m.used[name] or 0) + 1 end -- (false: not there)
    elseif Doc.prompt() ~= 9 then
        m.aim = nil -- (another order: it isn't used)
    end
end
function Doc.aiming()
    local m = W.mission()
    return m and type(m.aim) == "table" and m.aim.name or nil
end

ACTS["RUNNER"] = function(men) return aim("RUNNER", men, "Click where the barrage should fall") end
ON_SPOT["RUNNER"] = function(x, y)
    alliedArtyPrefire(x, y)
    sound("callAccepted")
    anounceStuff("The runner is through. The guns fire!")
end
Doc.WIRE = { -120, 0, 120 } -- three of the game's low entanglements in a line across the field (140 px each)
ACTS["BARBED WIRE"] = function(men) return aim("BARBED WIRE", men, "Click where the wire should go") end
-- builds something of the game's just where it should be: the game puts it anywhere on the map when a tree is in the way
function Doc.placed(fn, ...)
    local sane = mapSanity
    mapSanity = function() return true end
    local ok, err = pcall(fn, ...)
    mapSanity = sane
    if not ok then print("[germanSide] the doctrine builds: " .. tostring(err)) end
    return ok
end
ON_SPOT["BARBED WIRE"] = function(x, y)
    Doc.placed(function() for _, dy in ipairs(Doc.WIRE) do createEntanglement(1, x, math.max(180, math.min(540, y)) + dy) end end)
    sound("buildSound")
    anounceStuff("BARBED WIRE")
end
Doc.ACTS, Doc.ON_SPOT, Doc.aim, Doc.sound, Doc.mine, Doc.squad, Doc.standing = ACTS, ON_SPOT, aim, sound, mine, squad, standing

-- fn(m) for every mission whose things (tape, nails, wires) are to be drawn on this window: in co-op everybody's (script_doctrineCoop.lua)
function Doc.each(fn) if W.on() and W.mission() then fn(W.mission()) end end
-- fn(...) for whoever sits at this window, or gives the order that is being carried out (co-op)
function Doc.ui(fn, ...) return fn(...) end

function Doc.actions() -- the learned ones, in the map's order
    local list = {}
    if not W.on() or type(player.gsWar) ~= "table" then return list end
    for _, n in ipairs(Doc.mapOf(player).nodes) do if n.kind == "act" and ACTS[n.name] and W.knows(n.name) then list[#list + 1] = n end end
    return list
end

-- how often in one mission (nil: any time)
function Doc.uses(n) return n.uses and n.uses + (not n.own and W.knows("ONE MORE TIME") and 1 or 0) end
function Doc.left(n)
    local m, uses = W.mission(), Doc.uses(n)
    if not m or not uses then return uses or 1 end
    return math.max(0, uses - (type(m.used) == "table" and m.used[n.name] or 0))
end

function Doc.act(name)
    local m = W.mission()
    local n = m and m.clock and Doc.mapOf(player).byName[name]
    if not n or not ACTS[name] or not W.knows(name) or player.gameState ~= 0 or G.paused() then return false end
    if hooks.again[name] and hooks.again[name](m) then return true end
    local men, done, why = standing(), false, "Nobody is standing"
    if Doc.left(n) <= 0 then why = "Used up for this mission"
    elseif #men > 0 then done, why = ACTS[name](men, m) end
    if not done then
        sound("poop")
        if why then anounceStuff(why) end
        return false
    end
    if done == true then
        m.used = m.used or {}
        m.used[name] = (m.used[name] or 0) + 1
        sound("buffSound")
        anounceStuff(name)
    end
    return true
end

-- ---------------------------------------------------------------- the clock
local lastTime, wait = nil, 0
local vanillaUpdate = love.update
function love.update(dt, ...)
    local m = type(player) == "table" and player.gameState == 0 and W.on() and W.mission()
    if m and m.used then
        Doc.aimed(m)
        if W.knows("STEADY HANDS") then steady() end
        for _, fn in ipairs(hooks.frame) do fn(m) end
    end
    local results = { vanillaUpdate(dt, ...) }
    if type(player) ~= "table" or not W.on() or type(player.gsWar) ~= "table" then return unpack(results) end
    if player.gameState == 0 then
        m = W.mission()
        if m and m.clock and player.missionTime ~= lastTime then
            lastTime = player.missionTime
            Doc.second(m)
        end
    else
        wait = wait - (tonumber(dt) or 0)
        if wait <= 0 then
            wait = 0.5
            Doc.book(player)
            Doc.fit()
        end
    end
    return unpack(results)
end

return Doc
