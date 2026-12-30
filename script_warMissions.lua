-- =========================================================
-- germanSide: four units' own missions (owner, 2026-12-23: "special missions for every thing" and "go ahead")
--   hunt   TANK HUNT, Volkssturm: Shermans drive through a village that looks empty; Panzerfausts, and more in the cellar
--   ambush AMBUSH, Jäger: a convoy crosses the field; nobody may get through, one lorry at most
--   road   ROADBLOCK, Feldgendarmerie: beaten men come back past you, some stay; hold until enough are through
--   pilot  DOWNED PILOT, Luftwaffe: reach him before the Americans do, and bring him back
-- W.OWN[type] = { field(m, foes) after the ground is ready, second(m, level) once a second, us(m) the card's words }.
-- script_war.lua holds the rest of a mission (offers, start, win, front). None of these has an end line.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war
W.OWN = {}

local TYPES = {
    hunt = { name = "TANK HUNT", levels = { 2, 3 }, us = 8, friends = 4, friend = "volks", len = 8000, front = -8, at = 2000, waves = true,
        win = "Push them back", what = "A convoy of Shermans will drive through your village and doesn't know you are there. Stay in the houses, let them all in, then burn them. Nobody gets away." },
    ambush = { name = "AMBUSH", levels = { 2, 3 }, us = 16, friends = 0, len = 8000, front = -8, at = 1800, waves = true,
        win = "Push them back", what = "A convoy is on its way to the front. Pick your spot before it comes. If two lorries get through, you have failed." },
    road = { name = "ROADBLOCK", levels = { 2, 3 }, us = 18, friends = 2, len = 8000, front = -5, at = 2400, waves = true,
        win = "The men are saved", what = "Our beaten men are coming back. Hold the road until 15 of them are through. Some will stay and fight." },
    pilot = { name = "DOWNED PILOT", levels = { 2, 3 }, us = 18, friends = 2, friend = "luft", len = 9000, front = -5,
        win = "He flies again", what = "One of our pilots came down out there. Get to him before the Americans do, and bring him back to the start." },
}
for kind, t in pairs(TYPES) do
    t.noLine = true
    W.TYPES[kind] = t
end
W.UNIT.volks.spec, W.UNIT.jager.spec = { "hunt" }, { "ambush" }
W.UNIT.feld.spec, W.UNIT.luft.spec = { "road" }, { "pilot" }

local function knows(name) return W.knows ~= nil and W.knows(name) end -- (the doctrine: script_doctrine.lua, loaded later)
local function living(d) return d.dead ~= 1 and (d.health or 0) > 10 end
local function mine(d) return d.faction == "allied" and d.playerControlled == 1 end
local function byId(list, id) for _, d in ipairs(list) do if d.id == id then return d end end end

local function american(m, x, y, spec)
    spawnAxisTroops(x, math.max(40, math.min(680, y)), spec or "frontal")
    local d = player.deployedTroops[#player.deployedTroops]
    W.harden(d, W.LEVELS[m.level])
    -- (condition 56: the last six are the Red Berets)
    m.made = (m.made or 0) + 1
    if checkBc(56) and m.made > W.count(m) - 6 and m.made <= W.count(m) then
        d.tag = "axis"
        G.makeCommando(d, m.made == W.count(m))
    end
    W.dress(m, d) -- (script_warForces.lua)
    return d
end

local function vehicle(spawn, x, y)
    local gainz = player.gainz
    player.gainz = math.max(tonumber(gainz) or 0, 100) -- (as in script_warLong.lua: early in a campaign the game sends a motorbike instead)
    spawn()
    player.gainz = gainz
    local v = player.deployedVehicles[#player.deployedVehicles]
    v.x, v.y, v.targetx, v.targety = x, y, x, y
    v.operationalTimer = 2000 -- (it doesn't drive home)
    return v
end
-- burnt out, or nobody left in it
local function finished(v)
    return not v or v.dead == 1 or (v.health or 0) <= 0 or v.abandonned == 1 or (v.driver or 0) + (v.gunner or 0) <= 0
end
W.american, W.vehicle, W.finished = american, vehicle, finished -- (script_warFields.lua)
-- you look through the roof of a house with a man of yours in it
function W.seeInside(men)
    for _, d in ipairs(men) do
        for _, b in ipairs(player.buildings) do
            if math.abs(b.x - d.x) < 130 and math.abs(b.y - d.y) < 130 then b.fading = math.max(tonumber(b.fading) or 0, 3) end
        end
    end
end

local function house(id, x, y)
    for _, b in ipairs(G.HOUSES or {}) do
        if b.id == id then
            local ok, err = pcall(G.makeGameBuilding, b, x, y)
            if not ok then print("[germanSide] no " .. id .. " in the village: " .. tostring(err)) end
        end
    end
end

-- everyone still standing goes for `near`, now and then
local function chase(near, chance)
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and living(d) and d.pinned == 0 and W.idle(d) and randNbr(100) <= chance
            and math.abs(d.x - near.x) > 200 then
            d.targetx = near.x + randNbr(200) - 100
            d.targety = math.max(40, math.min(680, near.y + randNbr(200) - 100))
        end
    end
end

W.chase = chase

-- ---------------------------------------------------------------- Volkssturm: the tank hunt
-- An ambush since 2026-12-28. The owner: "make it shorter ... focused onto the town ... take the road and rotate it so that it's along the map", hedges
-- "so that the units and the tanks are forced to move into the middle of the village and get close enough for the Panzerfausts", and "the whole
-- point is that they don't expect us". Until then the tanks came from 3300 px off with the card's infantry, at any height, and shot on sight.
-- They drive down the street and look for nobody (m.unaware) until W.strike: a Panzerfaust is fired, one of them is hurt, one walks into a man
-- of yours, or the first tank has reached the far end. Your men and the neighbours are hidden and hold their fire that long.
-- All together since later that day (one at a time before, each after the last one's fight: "the space between them is way too large ... an actual
-- convoy": "you might kill at least 1 or 2 of the Shermans ... and the other 2 are going to start engaging along with the infantry near it").
-- Then those stood so close that four died in a row: "the first thing needs to be all the way to the left so that the second one is in the middle and
-- the last one is in the beginning". So three, spread over the village; the rest are a second convoy, when that fight is over, and it knows: "it's
-- already going to become hostile because it can literally see the wreck".
W.HUNT = { first = 18, rest = 16, burnt = 30, gap = 150, -- s: the first; the second, once the field is quiet; or so long after the last tank burnt, or came
    from = 2950, len = 3600, out = 1660, hedge = 2620, -- px: where they come from, the field, where a tank has seen it all, the hedges
    most = 3, apart = 380, close = 260, -- tanks in the first convoy, px from one to the next; the same in the second, which may be four
    push = 2050, fast = 70, slow = 40, blind = 350, -- (push: how far the second one's first tank comes in one go)
        -- px/s on the road and between the houses (the game's: 50); px that one who knows sees while he is still
        -- outside the hedges, so that he drives in and doesn't shoot from out there
    park = 1560, guards = 2, beside = 75, touch = 70, cellar = 30, fausts = 2,
    blow = 15, dent = 40, -- health lost in a second that wakes them, a man's and a tank's (not a burning bush, an old wound or a hedge driven through)
    search = { 20, 30, 45, 60, 75, 90 }, stop = { 1950, 400 }, look = 5, longest = 16, -- % by the level that a convoy stops to look into a house; where
        -- its first tank is then (px, up to so many more), s before the two men go, s until it drives on whatever comes of it
    eyes = 260, open = 3 } -- px from which an American notices a man of yours out in the open, after so many seconds
-- (co-op: one more for each player past the first)
local function more(m) return (m.players or 1) - 1 end
local function tanksOf(m) return math.min(7, m.level + 1 + more(m)) end
-- (two men walk beside each tank, however many the card's dice gave: "masses of bodyguards")
local function guardsOf() return W.HUNT.guards end
-- the village, all of it in the first picture (x 1400-2680; your tent is at 1600, 520). Three men a house, in this order
local HOUSES = { { "bigHouse", 2130, 128 }, { "tinyHouse", 2110, 565 }, { "bigHouse", 2390, 592 }, { "tinyHouse", 1840, 150 }, { "tinyHouse", 2420, 150 },
    { "tinyHouse", 1860, 565 } }
local PLACES = { { -45, 0 }, { -20, 25 }, { -55, -25 } }

local function hunting()
    if type(player) ~= "table" or player.gameState ~= 0 then return nil end
    local m = not W.on() and player.gsSpecial or W.mission() -- (co-op, script_coopWar.lua: the mission itself, not one player's view of it)
    return type(m) == "table" and m.type == "hunt" and m.clock and not m.done and m or nil
end

-- the next free place in a house for one of your men or the neighbours; walk: he goes there on foot
function W.shelter(m, d, walk)
    m = hunting() or m
    local n = tonumber(m.housed) or 0
    m.housed = n + 1
    local h, p = HOUSES[math.floor(n / 3) % #HOUSES + 1], PLACES[n % 3 + 1]
    local round = math.floor(n / (3 * #HOUSES)) * 15 -- (more than 18 of them)
    local x, y = h[2] + p[1] + round, h[3] + p[2]
    if not mine(d) then d.gsSpot = { x = x, y = y } end
    if walk then d.targetx, d.targety = x, y else W.stand(d, x, y) end
end

-- the ground is made ready: nothing of the map's own on the street or in the village; your tent stays, and the trees further out
local function emptyVillage()
    local H, tent = W.HUNT, nil
    for _, b in ipairs(player.buildings) do if b.name == "tent" and math.abs(b.x - 1600) < 150 then tent = b.cheeseID end end
    W.clear(0, 1340)
    if not tent then W.clear(1339, 1861) end
    W.clear(1860, H.len + 1500)
    local function drop(name, gone)
        local kept = {}
        for _, o in ipairs(player[name] or {}) do if not gone(o) then kept[#kept + 1] = o end end
        player[name] = kept
    end
    local function inTheWay(o)
        return type(o.x) ~= "number" or o.x > 1350 and o.x < H.hedge + 120 or o.x < H.len + 1500 and math.abs((tonumber(o.y) or 360) - 360) < 220
    end
    local roads = {}
    for _, r in ipairs(player.road or {}) do if r.cheeseID then roads[r.cheeseID] = true end end
    player.road = {}
    drop("forest", inTheWay)
    drop("rocks", inTheWay)
    drop("mineField", inTheWay)
    drop("losBlockers", function(o) return o.cheeseID == nil or o.cheeseID ~= tent end)
    drop("deco", function(o) return tostring(o.name):find("^roadPebble") ~= nil end)
    drop("deployedVehicles", function(o) return o.faction == "axis" end) -- (some maps have one standing about)
    drop("groundType", function(o) return o.cheeseID ~= nil and roads[o.cheeseID] or o.name == "water" or o.water == "yes" end)
    G.tidyBushes()
end

-- they know: everybody shoots from here on. words: what is said, if anything
function W.strike(m, words)
    m = hunting() or m
    if not m.unaware then return end
    m.unaware = false
    m.search = nil
    for _, list in ipairs({ player.deployedVehicles, player.deployedTroops }) do for _, o in ipairs(list) do o.gsWas, o.gsSearch, o.gsBlind, o.gsOpen = nil, nil, nil, nil end end
    for _, v in ipairs(player.deployedVehicles) do
        if v.gsSight then
            v.detectRange, v.gsSight = v.gsSight, nil
            v.speed, v.gsSpeed = v.gsSpeed or v.speed, nil
            v.actionTimer = math.max(tonumber(v.actionTimer) or 0, 1 + randNbr(10) / 10) -- (a moment to find out from where)
        end
    end
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and living(d) and d.pinned == 0 then
            d.targetx, d.targety = d.x, d.y
            d.actionTimer = 0.5 + randNbr(10) / 10
        end
    end
    if words then anounceStuff(words) end
end

-- every frame while they don't know: nobody on either side thinks of shooting (nothing is thought of while the actionTimer runs; they still
-- walk, and a man of yours still fires the Panzerfaust you tell him to)
local GUNS = { howitzer = true, m5 = true, m2hb = true, bofor = true } -- (they stand where they are)
local plainInfantry = infantryUpdate
function infantryUpdate(...)
    local m = hunting()
    if m and m.unaware then
        for _, d in ipairs(player.deployedTroops) do
            if living(d) and d.pinned == 0 then
                if d.state == "aim" or d.state == "proneAim" or d.state == "fire" or d.state == "proneFire" then d.state, d.aim, d.currentROF = "idle", 0, 0 end
                d.targetPointer, d.actionTimer = 0, math.max(tonumber(d.actionTimer) or 0, 0.4)
            end
        end
        local parked = 0
        for _, v in ipairs(player.deployedVehicles) do
            if v.faction == "axis" then
                if not v.gsSight then v.gsSight, v.detectRange = v.detectRange, 0 end
                -- (in line: an idle tank picks a place of its own, and the one behind it drives round it over the grass)
                v.idleness, v.targetx, v.targety = 0, W.HUNT.out - 200, 360
            else
                v.actionTimer = math.max(tonumber(v.actionTimer) or 0, 0.5)
                -- (tanks of yours wait beside the street at your end: they drove down it and stood in the Shermans' way. One that is told to go home goes)
                if not GUNS[v.tag] and v.dead ~= 1 and (v.health or 0) > 0 then
                    local x = W.HUNT.park - parked * 220
                    parked = parked + 1
                    if (v.targetx or v.x) > x then v.targetx, v.targety = x, 160 end
                end
            end
        end
    end
    return plainInfantry(...)
end

-- the game adds a man's stealth up anew each second
local plainBuffs = buffUpdate
function buffUpdate(...)
    local results = { plainBuffs(...) }
    local m = hunting()
    if m and m.unaware then for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" then d.stealth = 100 end end end
    return unpack(results)
end

-- the planes a battle condition gives you come by themselves: not before it starts, they woke the convoy (one you call yourself still does)
local plainAir = freeAir
function freeAir(...)
    local m = hunting()
    if m and m.unaware then return end
    return plainAir(...)
end

local plainZook = zooking2
function zooking2(d, ...)
    local m = type(d) == "table" and d.faction == "allied" and hunting()
    if m then W.strike(m, not m.wait and "Fire!" or nil) end -- (WAIT FOR IT says it itself: script_doctrineVolks.lua)
    return plainZook(d, ...)
end

-- The game stuns everybody in a house a rocket is fired from (up to 5 s) and hurts whoever stands behind the man. Here the houses are where you are
-- told to wait, three men to a room: the windows are open, and neither happens
local plainStun = buildingStun
function buildingStun(d, ...)
    if type(d) == "table" and d.faction == "allied" and hunting() then return end
    return plainStun(d, ...)
end
local plainBackBlast = backBlasting
function backBlasting(d, ...)
    if type(d) == "table" and d.faction == "allied" and hunting() and insideBuilding(d) then return end
    return plainBackBlast(d, ...)
end

-- They may find you first (owner, 2026-12-28: "if the convoy has a chance of actually like detecting the ambush more sooner in some ways").
-- Never by dice alone, always something you see coming (they have had enough of the other kind):
-- 1. now and then the convoy stops and two men walk over to look into a house near the first tank. An empty one, and it drives on; fire before
--    they are there, or hope. True while it stands
local function searching(m, H, tanks, foes, men)
    local s = m.search
    if type(s) ~= "table" then return false end
    local lead
    for _, v in pairs(tanks) do if not lead or v.x < lead.x then lead = v end end
    if not s.from then
        if not lead or lead.x > s.at then return false end
        local near, two = {}, {}
        for i, h in ipairs(HOUSES) do if math.abs(h[2] - lead.x) < 420 then near[#near + 1] = i end end
        for _, d in ipairs(foes) do if d.pinned == 0 and math.abs(d.x - lead.x) < 400 then two[#two + 1] = d end end
        if #near == 0 or #two == 0 then m.search = nil return false end
        table.sort(two, function(a, b) return a.x < b.x end)
        s.from, s.house = m.clock, near[randNbr(#near)]
        s.blind = W.knows ~= nil and W.knows("BACK DOOR") and randNbr(2) == 1 -- (the Volkssturm's step: half the time they miss a man in a house)
        for i = 1, math.min(2, #two) do two[i].gsSearch, two[i].gsBlind = true, s.blind or nil end
        floatyText(two[1], "Wait. Check that house!")
        anounceStuff("They have stopped! Two of them want to look into a house at the " .. (HOUSES[s.house][3] < 360 and "top" or "bottom"))
        return true
    end
    local h, there, going = HOUSES[s.house], false, false
    for _, d in ipairs(foes) do
        if d.gsSearch then
            going = true
            if math.abs(d.x - (h[2] - 40)) < 45 and math.abs(d.y - h[3]) < 45 then there = true end
        end
    end
    if there and not s.blind then
        for _, o in ipairs(men) do
            if math.abs(o.x - h[2]) < 130 and math.abs(o.y - h[3]) < 130 then W.strike(m, "They have found us!") return false end
        end
    end
    if there or not going or m.clock >= s.from + H.longest then
        for _, d in ipairs(foes) do d.gsSearch = nil end
        m.search = nil
        anounceStuff(there and "Nothing there, they think. They drive on" or "They drive on")
        return false
    end
    return true
end
-- 2. a man of yours out in the open near one of them is noticed after a few seconds; not in a house, behind cover, in a bush, where they can't see
--    him, or when a step of the doctrine hides him (WAIT FOR IT)
local function noticed(H, foes)
    local V = G.VOLKS_STEPS
    for _, o in ipairs(W.squad()) do
        local open = false
        if living(o) and o.inTree ~= 1 and not (V and V.insideHouse(o)) and not underCover(o) then
            local hidden = false
            for _, b in ipairs(type(o.buff) == "table" and o.buff or {}) do if b.buffType == "gsDoctrine" and (b.stealth or 0) >= 100 then hidden = true end end
            for _, d in ipairs(hidden and {} or foes) do
                -- (los3: with los2 his own tank would be in the way)
                if not open and d.x < H.hedge + 40 and (o.x - d.x) ^ 2 + (o.y - d.y) ^ 2 < H.eyes ^ 2 and los3(d, o) then open = true end
            end
        end
        o.gsOpen = open and (tonumber(o.gsOpen) or 0) + 1 or nil
        if o.gsOpen == 1 then floatyText(o, "Get out of sight!") end
        if (o.gsOpen or 0) >= H.open then return true end
    end
    return false
end

W.OWN.hunt = {
    us =function(m) return guardsOf(m) * tanksOf(m) .. ", " .. tanksOf(m) .. " Shermans" end,
    field = function(m)
        local H, all = W.HUNT, tanksOf(m)
        emptyVillage()
        player.endLine = H.len -- (the rest of the map is out of it; script_war.lua keeps it for the minimap)
        G.buildStreet(2040, 2, 2)
        for _, h in ipairs(HOUSES) do house(h[1], h[2], h[3]) end
        for _, y in ipairs({ 70, 172, 548, 650 }) do G.plantBushes(H.hedge, y) end -- (the street is the only way in)
        m.housed = 0
        for _, d in ipairs(W.squad()) do
            if living(d) then
                W.shelter(m, d)
                W.arm(d, H.fausts, m)
            end
        end
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "allied" and d.gsWarMan and not mine(d) and living(d) then W.shelter(m, d) end
        end
        m.tanks, m.at, m.sent, m.next, m.unaware = {}, {}, 0, H.first, true
        m.made = math.max(0, W.count(m) - guardsOf(m) * all) -- (american(): the last six of the card's number may be commandos)
        anounceStuff("Burn " .. all .. " Shermans! They don't know you are here")
    end,
    second = function(m)
        local H, all, V = W.HUNT, tanksOf(m), G.VOLKS_STEPS
        player.immobility = -240 -- (waiting is the order: no counterattack of the game's for it)
        for _, d in ipairs(W.squad()) do -- (a new man comes from next door, not from the edge of the map)
            if living(d) and d.x < 1200 then W.stand(d, 1330, d.y) end
            for _, b in ipairs(player.buildings) do -- (you look through the roof of a house with a man of yours in it)
                if living(d) and b.x > H.out and b.x < H.hedge and math.abs(b.x - d.x) < 130 and math.abs(b.y - d.y) < 130 then b.fading = math.max(tonumber(b.fading) or 0, 3) end
            end
        end
        local left, tanks, blown = all - m.sent, {}, false -- (tanks: by their number; blown: one burnt in the village since the last second)
        for i = 1, m.sent do
            local v = m.tanks[i] ~= 0 and byId(player.deployedVehicles, m.tanks[i])
            if v and not finished(v) then
                left, tanks[i], m.at[i] = left + 1, v, v.x
            else
                if m.tanks[i] ~= 0 then m.burnt, blown = m.clock, blown or (m.at[i] or 0) < H.hedge + 40 end
                m.tanks[i] = 0
            end
        end
        local rolling = next(tanks) ~= nil
        local foes, men = {}, {}
        for _, d in ipairs(player.deployedTroops) do
            if living(d) then
                if d.faction == "axis" then foes[#foes + 1] = d elseif d.faction == "allied" then men[#men + 1] = d end
            end
        end

        -- the convoy, or the second one
        if m.sent < all then
            if not m.next then
                local quiet = not rolling and (#foes <= 1 or m.clock >= (m.burnt or 0) + H.burnt)
                if quiet or m.clock >= (m.came or 0) + H.gap then m.next = m.clock + H.rest end
            end
            if m.next and V and m.clock == m.next - V.warn and W.knows("SOMEBODY SAW THEM") then -- (script_doctrineVolks.lua)
                anounceStuff("The " .. (m.sent == 0 and "convoy" or "second convoy") .. " comes in " .. V.warn .. " seconds!")
            end
            if m.next and m.clock >= m.next then
                local second = m.sent > 0
                local n = second and all - m.sent or math.min(H.most, all)
                if second then W.strike(m) end -- (it sees the wrecks: if the first one never knew, this one does)
                m.next, m.came, rolling = nil, m.clock, true
                m.search = m.unaware and randNbr(100) <= (H.search[m.level] or 0) and { at = H.stop[1] + randNbr(H.stop[2]) } or nil
                for place = 1, n do
                    local x, i = H.from + (place - 1) * (second and H.close or H.apart), m.sent + 1
                    local v = vehicle(spawnPanzer, x, 360)
                    m.sent, m.tanks[i], tanks[i], m.at[i] = i, v.id, v, x
                    for k = 1, guardsOf(m) do
                        local d = american(m, x + k * 40 - 60, 360 + (k % 2 == 1 and 1 or -1) * H.beside)
                        d.gsBeside, d.gsTank, foes[#foes + 1] = k, i, d
                        if second then d.targetx = H.hedge - 150 - randNbr(250) end
                    end
                end
                local words = n .. (n == 1 and " Sherman" or " Shermans")
                anounceStuff(second and words .. " more! They have seen the wrecks, they know you are here" or "A convoy, " .. words .. "! Let them drive in")
            end
        end

        local halt = m.unaware and searching(m, H, tanks, foes, men)
        if m.unaware then
            -- (hurt between the hedges only: a plane of the day's conditions bombs them out on the road, and that tells them nothing about the village)
            local seen, inside = nil, H.hedge + 40
            for _, d in ipairs(player.deployedTroops) do -- (one of them dropped dead)
                if d.faction == "axis" and not living(d) and d.x < inside and (d.gsWas or 0) > 10 + H.blow then seen = "They are awake!" end
            end
            for _, d in ipairs(foes) do
                if d.pinned == 0 then -- (they walk beside their tank, at its pace; without it they go on)
                    local k, own = d.gsBeside or 1, tanks[d.gsTank or 0]
                    d.targetx, d.targety = math.min(d.x, (own and own.x or H.out) + k * 40 - 60), 360 + (k % 2 == 1 and 1 or -1) * H.beside
                    if d.gsSearch and halt then
                        local h = HOUSES[m.search.house]
                        if m.clock >= m.search.from + H.look then d.targetx, d.targety = h[2] - 40, h[3] else d.targetx, d.targety = d.x, d.y end
                    end
                end
                if d.x < inside then
                    d.flagged = math.max(tonumber(d.flagged) or 0, 3) -- (your men see them, though they don't aim)
                    if d.gsWas and d.gsWas - d.health >= H.blow then seen = "They are awake!" end
                    if d.x <= H.out then seen = seen or "They have seen us!" end
                end
                d.gsWas = d.health
                for _, o in ipairs(men) do
                    if not d.gsBlind and math.sqrt((o.x - d.x) ^ 2 + (o.y - d.y) ^ 2) < H.touch then seen = seen or d.gsSearch and "They have found us!" end
                    if not d.gsBlind and math.sqrt((o.x - d.x) ^ 2 + (o.y - d.y) ^ 2) < H.touch then seen = seen or "They have seen us!" end
                end
            end
            local before -- (the tank ahead: they keep their distance to it, or the last would close up while the first is slow between the houses)
            for i = 1, m.sent do
                local v = tanks[i]
                if v then
                    v.gsSpeed = v.gsSpeed or v.speed
                    if not before then v.speed = v.x > inside and H.fast or H.slow
                    else
                        local gap = v.x - before.x - H.apart
                        v.speed = gap > 15 and math.min(H.fast, before.speed * 1.5) or gap < -15 and before.speed * 0.6 or before.speed
                    end
                    before = v
                end
            end
            for _, v in pairs(tanks) do
                v.targetx, v.targety = H.out - 200, 360
                if halt then v.temporaryStop, v.currentSpeed = 2, (tonumber(v.currentSpeed) or 0) / 4 end -- (the game lets them roll on for long)
                if v.x < inside and v.gsWas and v.gsWas - v.health >= H.dent then seen = "They are awake!" end
                v.gsWas = v.health
                if v.x <= H.out then seen = seen or "They have seen us!" end
            end
            if blown then seen = "They are awake!" end -- (on a mine of yours)
            if not seen and noticed(H, foes) then seen = "They have seen one of us!" end
            if seen then W.strike(m, seen) end
        else
            -- (they stay on the street and in the village, one behind the other; who is still outside drives in first and then looks about)
            local place = 0
            for i = 1, m.sent do
                local v = tanks[i]
                if v then
                    local stop = H.out + place * (left > H.most and H.close or H.apart)
                    place, v.targety = place + 1, 360
                    v.free360 = math.max(tonumber(v.free360) or 0, 3) -- (they look all round: the first one has your houses behind it)
                    -- (the second convoy goes on into the middle, shooting on the way at who is near: it stopped at the hedges and was no danger)
                    if v.x > (i > H.most and H.push + (place - 1) * H.close or H.hedge + 40) then
                        v.gsSight, v.gsSpeed = v.gsSight or v.detectRange, v.gsSpeed or v.speed
                        v.detectRange, v.speed, v.temporaryStop = math.min(v.gsSight, H.blind), H.fast, 0
                    elseif v.gsSight then
                        v.detectRange, v.speed, v.gsSight, v.gsSpeed = v.gsSight, v.gsSpeed or v.speed, nil, nil
                    end
                    -- (110: the game drives nobody who has less than 100 px to go, and one stood outside for good)
                    if v.targetx > v.x - 110 or v.targetx < stop - 200 then v.targetx = v.x > stop + 100 and math.max(stop, v.x - 450) or stop + 400 end
                end
            end
            if m.clock % 10 == 0 and #men > 0 then chase(men[randNbr(#men)], 50) end
        end
        if m.clock % 4 == 0 and (m.unaware or #foes == 0) then -- (the neighbours go back to their houses)
            for _, d in ipairs(men) do
                if d.gsSpot and d.pinned == 0 and W.idle(d) and math.abs(d.x - d.gsSpot.x) + math.abs(d.y - d.gsSpot.y) > 40 then d.targetx, d.targety = d.gsSpot.x, d.gsSpot.y end
            end
        end

        if left ~= m.left and m.left and left > 0 then anounceStuff(left .. (left == 1 and " Sherman left" or " Shermans left")) end
        m.left = left
        if m.clock % H.cellar == 0 then
            local given = false
            for _, d in ipairs(W.squad()) do
                if living(d) and d.lootFaust == 0 and W.handsFree(d) and d.x > 1400 and d.x < H.hedge then d.lootFaust, given = W.knows and W.knows("FULL CELLARS") and 2 or 1, true end
            end
            if given then anounceStuff("There were more Panzerfausts in the cellar!") end
        end
        -- (the game's own ambush of the men you left alive elsewhere has no room here; they are kept for another mission)
        for i = #player.delayedAction, 1, -1 do if player.delayedAction[i].action == "spawnJagers" then table.remove(player.delayedAction, i) end end
        if left == 0 then
            -- (over when everybody is dead; until 2026-12-28 with the last tank, and the others ran. Owner: "the mission only ends when everyone is dead")
            local standing = W.markLast(true)
            if standing == 0 then
                anounceStuff("Nobody is left. The village is ours!")
                for i = #player.deployedTroops, 1, -1 do -- (who lies there wounded doesn't come back in another mission's ambush either)
                    local d = player.deployedTroops[i]
                    if d.faction == "axis" and d.dead ~= 1 then table.remove(player.deployedTroops, i) end
                end
                return W.win(m)
            end
            if standing ~= m.standing and (not m.standing or standing <= 3) then
                anounceStuff((m.standing and "" or "That was the last tank! ") .. standing .. (standing == 1 and " American left" or " Americans left"))
            end
            m.standing = standing
            if m.clock % 6 == 0 and #men > 0 then chase(men[randNbr(#men)], 100) end -- (and none of them sits out there)
        end
    end,
}

-- ---------------------------------------------------------------- Jäger: the ambush
W.AMBUSH = { first = 40, gap = 9, from = 8200, through = 2 }
local function lorriesOf(m) return m.level + 3 + more(m) end

W.OWN.ambush = {
    us = function(m) return m.us .. " in " .. lorriesOf(m) .. " lorries" end,
    field = function(m)
        m.lorries, m.sent, m.through, m.stopped = {}, 0, 0, 0
        local without = 0
        for _, d in ipairs(W.squad()) do if living(d) and (tonumber(d.lootFaust) or 0) == 0 then without = without + 1 end end
        W.layOut(W.copies("panzerFaust", without), nil, m)
        anounceStuff("The convoy is " .. W.AMBUSH.first .. " seconds away. Pick your spot!")
    end,
    second = function(m)
        local A, all = W.AMBUSH, lorriesOf(m)
        if m.sent < all and m.clock >= A.first + m.sent * A.gap then
            m.sent = m.sent + 1
            local v = vehicle(spawnOpel, A.from, 300 + randNbr(120))
            v.passengers = {}
            local men = math.floor(W.count(m) * m.sent / all) - math.floor(W.count(m) * (m.sent - 1) / all)
            for k = 1, men do v.passengers[k] = 1 end
            m.lorries[m.sent] = v.id
            if m.sent == 1 then anounceStuff("Here they come!") end
        end
        for i = 1, m.sent do
            local id = m.lorries[i]
            if id ~= 0 then
                local v = byId(player.deployedVehicles, id)
                if finished(v) or #v.passengers == 0 then
                    m.lorries[i], m.stopped = 0, m.stopped + 1
                elseif v.x < 150 then
                    m.lorries[i], m.through = 0, m.through + 1
                    for k = #player.deployedVehicles, 1, -1 do
                        if player.deployedVehicles[k].id == id then table.remove(player.deployedVehicles, k) end
                    end
                    anounceStuff("One got through!")
                elseif (v.temporaryStop or 0) <= 0 then
                    v.targetx = -600
                end
            end
        end
        if m.through >= A.through then return W.fail(m, "The convoy got through") end
        if m.stopped + m.through >= all then
            if not m.told then
                m.told = true
                anounceStuff("That was the last lorry. Finish them!")
                if checkBc(56) then -- (the Red Berets don't ride in lorries)
                    m.made = W.count(m) - 6
                    for k = 1, 6 do american(m, 5600 + randNbr(150), 120 + k * 75) end
                end
            end
            W.markLast(true)
            if W.closeIn(m) == 0 then
                anounceStuff("Nobody is left of the convoy!")
                W.win(m)
            end
        end
    end,
}

-- ---------------------------------------------------------------- Feldgendarmerie: the roadblock
-- (every 14 and wave 32 until 2026-12-27: the men running home shot the Americans down for you, "it was a super easy mission")
W.ROAD = { need = 15, from = 5200, every = 20, stay = 25, wave = 20 }

-- A beaten man doesn't shoot, he runs: nothing is thought of while his actionTimer runs, and he still walks (as in
-- script_doctrineVolks.lua). Not while he is pinned: that timer is also when he thinks of getting up.
local function beaten(d)
    if d.pinned ~= 0 then return end
    if d.state == "aim" or d.state == "proneAim" or d.state == "fire" or d.state == "proneFire" then d.state, d.aim, d.currentROF = "idle", 0, 0 end
    d.targetPointer, d.actionTimer = 0, math.max(tonumber(d.actionTimer) or 0, 1.5)
end

W.OWN.road = {
    us = function(m) return tostring(m.us) end,
    field = function(m)
        W.clear(2150, 2900)
        G.buildRoad(2560)
        for _, y in ipairs({ 110, 250, 470, 610 }) do createSandBagWall(2480, y) end
        m.saved, m.waves, m.runners, m.overtime, m.extra = 0, 0, {}, nil, 0
        anounceStuff("Let " .. W.ROAD.need .. " of our men through!")
    end,
    second = function(m)
        local R, line = W.ROAD, W.TYPES.road.at
        -- three at a time, half dead and out of breath
        if m.clock % R.every == 3 and #m.runners < 9 then
            local y = 120 + randNbr(420)
            for k = 1, 3 do
                W.friend(W.FRIENDS[randNbr(#W.FRIENDS)], R.from + randNbr(150), y + k * 50)
                local d = player.deployedTroops[#player.deployedTroops]
                d.gsWarMan, d.health = false, 45 + randNbr(35) -- (not one of the men beside you: W.friendsFollow)
                if knows("WARM COATS") then d.maxHealth, d.health = 200, d.health * 2 end -- (script_doctrineFeld.lua, as the other two below)
                m.runners[#m.runners + 1] = d.id
                beaten(d)
            end
        end
        for i = #m.runners, 1, -1 do
            local d = byId(player.deployedTroops, m.runners[i])
            if not d or not living(d) then
                table.remove(m.runners, i)
            elseif d.x < line - 150 then
                table.remove(m.runners, i)
                m.saved = m.saved + 1
                if m.overtime then m.extra = (m.extra or 0) + 1 end
                if randNbr(100) <= R.stay * (knows("YOU, STAY HERE") and 2 or 1) then
                    d.gsWarMan, d.health = true, d.maxHealth
                    floatyText(d, "I'm staying!")
                else
                    d.gsLeaving = true
                end
                if m.saved == R.need - 5 then anounceStuff("5 more!") end
            else
                d.targetx = line - 400
                beaten(d)
            end
        end
        for i = #player.deployedTroops, 1, -1 do -- (home, out of the picture)
            local d = player.deployedTroops[i]
            if d.gsLeaving then
                if d.x < 60 then table.remove(player.deployedTroops, i) else d.targetx = -100 beaten(d) end
            end
        end
        -- the Americans are on their heels
        local all, n = W.count(m), 3 + more(m)
        if m.waves * n < all and m.clock >= 20 + m.waves * R.wave then
            local before = m.waves * n
            m.waves = m.waves + 1
            local y = 120 + randNbr(380)
            for k = 1, math.min(n, all - before) do american(m, R.from + 700 + randNbr(150), y + k * 55) end
        end
        if m.clock % 10 == 0 then chase({ x = line + 150, y = 360 }, 50) end
        player.immobility = -240 -- (standing still is the order)
        -- EVERY LAST MAN: a minute more, unless hardly anybody of yours is left to hold it
        if m.saved >= R.need and not m.overtime and knows("EVERY LAST MAN") then
            m.overtime = m.clock + G.FELD_STEPS.minute
            anounceStuff("15 are through! One minute more, every man counts")
        end
        local up = 0
        for _, d in ipairs(W.squad()) do if living(d) then up = up + 1 end end
        if m.saved >= R.need and (not m.overtime or m.clock >= m.overtime or up < 3) then
            anounceStuff((m.extra or 0) > 0 and m.extra .. " more are through! Well done" or "They are through! Well done")
            W.win(m)
        end
    end,
}

-- ---------------------------------------------------------------- Luftwaffe: the pilot
-- Nobody shoots at him while he lies there: the Americans want him alive. Once one of yours has reached him he is
-- a soldier like the others and goes where your nearest man goes.
-- (a man walks there in 50 seconds; the first Americans are with him after about 75 and have him 15 later)
W.PILOT = { x = 5200, reach = 130, taken = 15, home = 700, first = 72, hunt = 35, look = 4,
    close = 350, later = 0.4, cuts ={ 4900, 3000 }, ahead = 850 } -- (they cut the way home twice, when he is that far: W.F.party, script_warFields.lua)

W.OWN.pilot = {
    us = function(m) return tostring(m.us) end,
    field = function(m, foes)
        local P = W.PILOT
        W.clear(P.x - 200, P.x + 200)
        W.friend("luft", P.x, 200 + randNbr(320))
        local d = player.deployedTroops[#player.deployedTroops]
        d.name, d.gsWarMan, m.pilot = "Oberleutnant Falk", false, d.id
        player.deco[#player.deco + 1] = { name = "groundParachute", x = d.x + 40, y = d.y + 30, size = 10, rotation = math.rad(randNbr(360)) }
        m.near, m.cut = 0, 0
        m.later = W.F.keepBack(foes, P.later)
        for i, f in ipairs(foes) do -- (groups of four, from near to far)
            local g = math.floor((i - 1) / 4)
            W.stand(f, P.x + 1300 + g * 500 + randNbr(160), 130 + (g * 210) % 400 + ((i - 1) % 4) * 45)
            f.gsDropGroup = g + 1
        end
        player.masterScreenx, player.screenx = P.x - 640, P.x - 640 -- (a look at where he is, then back to your men)
        anounceStuff("There he is! Get to him before they do")
    end,
    second = function(m)
        local P = W.PILOT
        local d = byId(player.deployedTroops, m.pilot)
        if d and not m.found then -- (no stray burst kills him before anybody is there: death() in script_warFields.lua, and the game's other ways)
            d.gsSafe = true
            if d.dead == 1 then d.dead, d.health, d.state, d.pinned, d.onFire = 0, d.maxHealth, "idle", 0, 0 end
        end
        if not d or not living(d) then return W.fail(m, "The pilot is dead") end
        local near, away, foe = nil, 1e9, 1e9
        for _, s in ipairs(player.deployedTroops) do
            if living(s) and s ~= d then
                local dist = math.sqrt((s.x - d.x) ^ 2 + (s.y - d.y) ^ 2)
                if mine(s) and dist < away then near, away = s, dist end
                if s.faction == "axis" then foe = math.min(foe, dist) end
            end
        end
        if not m.found then
            d.health, d.targetx, d.targety = d.maxHealth, d.x, d.y
            d.stealth = 100
            -- a group goes for him, the nearest first
            if m.clock == P.look and math.abs(player.screenx - (P.x - 640)) < 5 then
                player.masterScreenx, player.screenx = 0, 0
            end
            if m.clock >= P.first and (m.clock - P.first) % P.hunt == 0 then
                m.group = (m.group or 0) + 1
                for _, f in ipairs(player.deployedTroops) do
                    if f.faction == "axis" and (f.gsDropGroup == m.group or m.group > 3) and living(f) then -- (after the third group everybody)
                        f.targetx, f.targety = d.x + randNbr(80) - 40, math.max(40, math.min(680, d.y + randNbr(80) - 40))
                    end
                end
            end
            m.near = foe < P.reach and m.near + 1 or 0
            if m.near == 1 then anounceStuff("They have found the pilot!") end
            if m.near >= P.taken * (W.knows and W.knows("HE HOLDS OUT") and 2 or 1) then return W.fail(m, "They have taken the pilot") end
            if away < P.reach then
                m.found, d.stealth, d.gsSafe = true, 0, nil
                d.maxHealth, d.health = 300, 300 -- (120 until the way home was cut, 2026-12-29)
                anounceStuff("You have him! Bring him back to the start")
            end
        else
            if away < P.close then d.stealth = 100 end -- (they still want him alive: with a man of yours close by they shoot at that one. Alone he is a target)
            -- (behind the man nearest to him, on the side away from who cuts the way: he walked into them ahead of your men. Close to home he runs for it)
            local danger = false
            for _, s in ipairs(player.deployedTroops) do if s.faction == "axis" and living(s) and s.x < d.x and d.x - s.x < 1000 then danger = true end end
            if danger and near then
                if math.abs(near.x + 130 - d.x) > 60 then d.targetx, d.targety = near.x + 130, near.y end
            elseif near and math.abs(near.x - d.x) > 70 then d.targetx, d.targety = near.x - 30, near.y end
            if m.clock % 10 == 0 then chase(d, 45) end
            local n = (m.cut or 0) + 1
            if P.cuts[n] and d.x <= P.cuts[n] and (m.later or 0) > 0 then
                m.cut = n
                W.F.party(m, n == 1 and math.ceil(m.later / 2) or m.later, d.x - P.ahead, { x = d.x - P.ahead + 100, y = 360 }, "They are cutting the way home:")
            end
            player.immobility = -240
            if d.x < P.home then
                anounceStuff("He's home!")
                W.win(m)
            end
        end
    end,
}

return W
