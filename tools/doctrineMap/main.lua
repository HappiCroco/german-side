-- Where every step of the doctrine stands: writes script_doctrinePlaces.lua (plans/doctrine.md, "The map as roads").
--   lovec tools/doctrineMap              only steps that have no place yet get one; nothing else moves. After adding a step to script_doctrineData.lua
--   ALL=1 lovec tools/doctrineMap        everything anew (ONLY=wehr: that unit's own; ONLY=units: of all nine; ONLY=everybody: the shared ones, and then every unit has to follow)
--   CHECK=1 lovec tools/doctrineMap      only says how good it is: names that touch, roads that cross, roads under a step
-- Laying it out: every step begins where it belongs (its topic's lane, outwards), single steps are moved a little and what is better is kept (simulated annealing),
-- a few times over; the best one stays.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"

local rnd = love.math.newRandomGenerator(tonumber(os.getenv("SEED")) or 11)
local function between(a, b) return a + (b - a) * rnd:random() end

local APART, FAR = 200, 1540 -- px: two steps from each other if there is room, how far out a unit's own go if they can
local NARROW = 32 -- degrees: two roads into one step that come closer than this look like one thick one
local function between2(n, a, b) -- the angle at n between its roads to a and to b
    local d = math.abs(math.atan2(a.y - n.y, a.x - n.x) - math.atan2(b.y - n.y, b.x - n.x)) % (2 * math.pi)
    return math.deg(math.min(d, 2 * math.pi - d))
end
local function crosses(a, b, c, d)
    if a == c or a == d or b == c or b == d then return false end
    local function side(p, q, r) return (q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x) end
    return side(a, b, c) * side(a, b, d) < 0 and side(c, d, a) * side(c, d, b) < 0
end

function love.load()
    local t = assert(loadfile(BASE .. "tests/stepsKit.lua"))().open(BASE:gsub("/tools/doctrineMap/%.%./%.%./$", "") .. "/tests/doctrineGame", "wehr")
    local Doc, M, say = t.Doc, t.G.DOCTRINE, t.say
    local function fresh(id) for k in pairs(Doc.maps) do Doc.maps[k] = nil end return Doc.map(id) end

    local function edges(map)
        local list, seen = {}, {}
        for _, n in ipairs(map.nodes) do for _, f in ipairs(n.from) do
            local key = n.name < f.name and n.name .. "|" .. f.name or f.name .. "|" .. n.name
            if not seen[key] then seen[key] = true list[#list + 1] = { n, f } end
        end end
        list.at = {} -- (whom a step's roads go to)
        for _, n in ipairs(map.nodes) do list.at[n] = {} end
        for _, e in ipairs(list) do
            if list.at[e[1]] and list.at[e[2]] then table.insert(list.at[e[1]], e[2]) table.insert(list.at[e[2]], e[1]) end
        end
        return list
    end
    local function narrow(n, others) -- roads into n that lie nearly on each other
        local bad = 0
        for i, a in ipairs(others) do for j = 1, i - 1 do
            local d = between2(n, a, others[j])
            if d < NARROW then bad = bad + 120 + (NARROW - d) * 22 end
        end end
        return bad
    end
    -- what is wrong with n where it is
    local bridge = {} -- (the steps between two branches: they grow out of both, sideways)
    local function badness(map, roads, n)
        if not bridge[map] then
            bridge[map] = true
            local inside = {}
            for _, b in pairs(map.branch) do for _, k in ipairs(b) do inside[k] = true end end
            for _, k in ipairs(map.nodes) do if k.own and k ~= map.root and not inside[k] then bridge[k] = true end end
        end
        local bad, w, u, d = 0, Doc.room(n)
        local off = n == map.root and 0 or Doc.astray(n.own == true, n.x, n.y, w, u, d) -- (the green circle, the red ring)
        if off > 0 then bad = bad + 1500 + off * 30 end
        if n.own then bad = bad + math.max(0, math.sqrt(n.x ^ 2 + n.y ^ 2) - FAR + 60) * 6 end
        for _, p in ipairs(n.own and map.pairs or {}) do -- (between the last two stands the word OR, with nothing on it)
            local x, y = (p[1].x + p[2].x) / 2, (p[1].y + p[2].y) / 2
            for _, o in ipairs((n == p[1] or n == p[2]) and map.nodes or { n }) do
                if o ~= p[1] and o ~= p[2] then
                    local gap = math.min(math.sqrt((o.x - x) ^ 2 + (o.y - y) ^ 2), math.sqrt((o.x - x) ^ 2 + (o.y + 50 - y) ^ 2) + 15)
                    if gap < 100 then bad = bad + 250 + (100 - gap) * 20 end
                end
            end
        end
        bad = bad + narrow(n, roads.at[n])
        for _, o in ipairs(roads.at[n]) do bad = bad + narrow(o, roads.at[o]) end
        for _, o in ipairs(map.nodes) do
            if o ~= n then
                local gap = math.sqrt((n.x - o.x) ^ 2 + (n.y - o.y) ^ 2)
                if gap < APART then bad = bad + (APART - gap) * 8 end
                local ow, ou, od = Doc.room(o)
                local dx = w + ow + 10 - math.abs(n.x - o.x)
                local dy = math.min(n.y + d + 8 - (o.y - ou), o.y + od + 8 - (n.y - u))
                if dx > 0 and dy > 0 then bad = bad + 900 + math.min(dx, dy) * 40 end
            end
        end
        for _, e in ipairs(roads) do
            local a, b = e[1], e[2]
            if a == n or b == n then
                if b ~= map.root and not (bridge[a] and b.own) then -- (outwards: a grows out of b)
                    local step = a.own and b.own and 60 or 115
                    local more = math.sqrt(a.x ^ 2 + a.y ^ 2) - math.sqrt(b.x ^ 2 + b.y ^ 2)
                    if more < step then bad = bad + 60 + (step - more) * 9 end
                    if not a.own then
                        local d = math.abs(math.atan2(a.y - b.y, a.x - b.x) - math.atan2(b.y, b.x)) % (2 * math.pi)
                        d = math.deg(math.min(d, 2 * math.pi - d))
                        if d > 45 then bad = bad + (d - 45) * 14 end
                    end
                end
                if a.own and b.own and a ~= map.root and b ~= map.root then -- (a unit's own road doesn't cut through the green)
                    bad = bad + math.max(0, Doc.CIRCLE + 45 - Doc.beside(0, 0, a, b)) * 9
                end
                for _, o in ipairs(roads) do if o ~= e and crosses(a, b, o[1], o[2]) then bad = bad + 1100 end end
                for _, o in ipairs(map.nodes) do
                    if o ~= a and o ~= b then
                        local near = Doc.beside(o.x, o.y, a, b)
                        if near < 52 then bad = bad + 500 + (52 - near) * 18 end
                        if Doc.beside(o.x, o.y + 54, a, b) < 16 then bad = bad + 160 end
                    end
                end
            elseif Doc.beside(n.x, n.y, a, b) < 52 then bad = bad + 500 + (52 - Doc.beside(n.x, n.y, a, b)) * 18
            elseif Doc.beside(n.x, n.y + 54, a, b) < 16 then bad = bad + 160 end
        end
        local off = math.sqrt((n.x - n.hx) ^ 2 + (n.y - n.hy) ^ 2)
        return bad + off * 1.5 + off * off * 0.02 -- (it stays where it belongs, unless something is in its way)
    end
    local function judge(map)
        local roads, touch, cross, under = edges(map), 0, 0, 0
        for i, a in ipairs(map.nodes) do
            local w, u, d = Doc.room(a)
            for j = 1, i - 1 do
                local b = map.nodes[j]
                local ow, ou, od = Doc.room(b)
                if math.abs(a.x - b.x) < w + ow and a.y - u < b.y + od and b.y - ou < a.y + d then touch = touch + 1 end
            end
        end
        for i, e in ipairs(roads) do
            for j = 1, i - 1 do if crosses(e[1], e[2], roads[j][1], roads[j][2]) then cross = cross + 1 end end
            local way = Doc.road(e[1], e[2])
            for _, o in ipairs(map.nodes) do
                if o ~= e[1] and o ~= e[2] then
                    local near = 1e9
                    for k = 1, #way - 3, 2 do near = math.min(near, Doc.beside(o.x, o.y, { x = way[k], y = way[k + 1] }, { x = way[k + 2], y = way[k + 3] })) end
                    if near < 38 then under = under + 1 end
                end
            end
        end
        for _, n in ipairs(map.nodes) do if n ~= map.root and Doc.astray(n.own == true, n.x, n.y, Doc.room(n)) > 2 then touch = touch + 1 end end -- (off its ground)
        return touch, cross, under
    end
    local function settle(map, free, rounds)
        local roads, temper = edges(map), 90
        for r = 1, rounds do
            for _, n in ipairs(free) do
                local x, y, was = n.x, n.y, badness(map, roads, n)
                local step = 12 + temper * 0.9
                n.x, n.y = x + between(-step, step), y + between(-step, step)
                local now = badness(map, roads, n)
                if now > was and rnd:random() > math.exp((was - now) / math.max(1, temper)) then n.x, n.y = x, y end
            end
            temper = 90 * (1 - r / rounds) ^ 2
        end
        local sum = 0
        for _, n in ipairs(map.nodes) do if n.hx then sum = sum + badness(map, roads, n) end end
        return sum
    end
    -- where a step belongs: its place in the pattern (script_doctrine.lua's GROUP and BRANCH, topic by topic outwards), or, for the few that don't follow it, here
    -- (degrees, px from the middle): a topic with two ways to its last step has them side by side, and what joins two topics stands between them
    local WISH = {
        ["FIRST AID KIT"] = { 196, 470 }, ["STICK GRENADES"] = { 164, 470 }, ["FULL POCKETS"] = { 187, 690 }, ["ANTI-TANK GRENADE"] = { 173, 690 },
        ["HARD LESSON"] = { 19, 385 },
    }
    local function home(list)
        for _, n in ipairs(list) do
            local at = not n.own and WISH[n.name]
            n.hx, n.hy = n.ox, n.oy
            if at then n.hx, n.hy = math.cos(math.rad(at[1])) * at[2], math.sin(math.rad(at[1])) * at[2] end
            n.x, n.y = n.hx, n.hy
        end
    end

    local places = {}
    for who, list in pairs(M.PLACES or {}) do places[who] = {} for name, at in pairs(list) do places[who][name] = { at[1], at[2] } end end
    local function keep(who, list) places[who] = places[who] or {} for _, n in ipairs(list) do places[who][n.name] = { math.floor(n.x + 0.5), math.floor(n.y + 0.5) } end end

    local all, only = os.getenv("ALL"), os.getenv("ONLY")
    if all then
        Doc.noPlaces = true
        if not only or only == "everybody" then
            local best
            for try = 1, tonumber(os.getenv("TRIES")) or 5 do
                local map = fresh("wehr")
                for _, n in ipairs(map.nodes) do n.ox, n.oy = n.x, n.y end
                map.root.hx, map.root.hy = 0, 0
                for _, u in ipairs(M.UNITS) do if #u.trait[1] > #map.root.name then map.root.name = u.trait[1] end end -- (room for the widest name any unit has in the middle)
                local free, ring = {}, {}
                for _, g in pairs(map.group) do home(g) for _, n in ipairs(g) do free[#free + 1] = n end end
                table.sort(free, function(a, b) return a.name < b.name end)
                for i, n in ipairs(free) do ring[i] = n end -- (with one unit's ring round them: they have to know where the roads out of the circle go)
                for _, n in ipairs(map.nodes) do if n.own and n ~= map.root then home({ n }) ring[#ring + 1] = n end end
                local bad = settle(map, ring, 420)
                local touch, cross, under = judge(map)
                bad = bad + (touch + under) * 9000 + cross * 2500
                say(("  everybody, try %d: %.0f; touch %d, cross %d, under %d"):format(try, bad, touch, cross, under))
                if not best or bad < best[1] then best = { bad } for i, n in ipairs(free) do best[i + 1] = { name = n.name, x = n.x, y = n.y } end end
            end
            table.remove(best, 1)
            places.everybody = nil
            keep("everybody", best)
        end
        for _, u in ipairs(M.UNITS) do
            if only ~= "everybody" and (not only or only == u.id or only == "units") then
                local best
                for try = 1, tonumber(os.getenv("TRIES")) or 5 do
                    local map = fresh(u.id)
                    local free = {}
                    for _, n in ipairs(map.nodes) do
                        n.ox, n.oy = n.x, n.y
                        local at = places.everybody[n.name]
                        if n == map.root then n.x, n.y = 0, 0
                        elseif not n.own then n.x, n.y = at[1], at[2]
                        else free[#free + 1] = n end
                    end
                    home(free)
                    local bad = settle(map, free, 420)
                    local touch, cross, under = judge(map)
                    bad = bad + (touch + under) * 9000 + cross * 2500 -- (between two tries, what the eye sees first)
                    if not best or bad < best[1] then best = { bad, judge = { touch, cross, under } } for i, n in ipairs(free) do best[i + 1] = { name = n.name, x = n.x, y = n.y } end end
                end
                say(("  %s: %.0f; touch %d, cross %d, under %d"):format(u.id, table.remove(best, 1), unpack(best.judge)))
                best.judge = nil
                places[u.id] = nil
                keep(u.id, best)
            end
        end
        Doc.noPlaces = nil
        M.PLACES = places
    end

    -- the nine units side by side: PART=<file> writes only what this run laid out, and PARTS=<file,file...> puts them all in the list
    local part = os.getenv("PART")
    if part then
        local f = assert(io.open(part, "wb"))
        f:write("return {\n")
        for who, list in pairs(places) do
            if who == only then for name, at in pairs(list) do f:write(("    { %q, %q, %d, %d },\n"):format(who, name, at[1], at[2])) end end
        end
        f:write("}\n")
        f:close()
        return love.event.quit(0)
    end
    for file in (os.getenv("PARTS") or ""):gmatch("[^,]+") do
        for i, p in ipairs(assert(loadfile(file))()) do
            if i == 1 then places[p[1]] = {} end
            places[p[1]][p[2]] = { p[3], p[4] }
        end
        all, M.PLACES = true, places
    end

    -- steps without a place: Doc.map has found them one
    local new = 0
    for _, u in ipairs(M.UNITS) do
        local map = fresh(u.id)
        for _, n in ipairs(map.nodes) do
            local who = n.own and u.id or "everybody"
            places[who] = places[who] or {}
            if n ~= map.root and not places[who][n.name] then
                new = new + 1
                keep(who, { n })
                M.PLACES = places
                say(("  %s: %s now stands at %d, %d"):format(who, n.name, places[who][n.name][1], places[who][n.name][2]))
            end
        end
        say(("%s: names that touch %d, roads that cross %d, roads under a step %d; %d by %d px"):format(u.id, select(1, judge(map)), select(2, judge(map)), select(3, judge(map)),
            map.box[3] - map.box[1], map.box[4] - map.box[2]))
    end
    if not os.getenv("CHECK") and (all or new > 0) then
        local f = assert(io.open(BASE .. "script_doctrinePlaces.lua", "wb"))
        f:write("-- Where every step of the doctrine stands, px from the middle at zoom 1. Written by `lovec tools/doctrineMap`: a step that isn't here gets a free spot by\n",
            "-- itself, run the tool once to keep it. You may change a number by hand; CHECK=1 says whether names touch or roads cross.\n",
            "germanSide = germanSide or {}\ngermanSide.DOCTRINE.PLACES = {\n")
        local order = { "everybody" }
        for _, u in ipairs(M.UNITS) do order[#order + 1] = u.id end
        for _, who in ipairs(order) do
            f:write("    ", who, " = {\n")
            local names, line = {}, "       "
            for name in pairs(places[who] or {}) do names[#names + 1] = name end
            table.sort(names)
            for _, name in ipairs(names) do
                local s = (" [%q] = { %d, %d },"):format(name, places[who][name][1], places[who][name][2])
                if #line + #s > 150 then f:write(line, "\n") line = "       " end
                line = line .. s
            end
            f:write(line, "\n    },\n")
        end
        f:write("}\nreturn germanSide\n")
        f:close()
        say("written: script_doctrinePlaces.lua")
    end
    love.event.quit(0)
end
