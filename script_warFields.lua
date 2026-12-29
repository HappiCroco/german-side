-- =========================================================
-- germanSide: three more ordinary missions, for every unit (owner, 2026-12-28, on day 135 of a Volkssturm war: "it keeps repeating like the same
-- missions for every unit. So we need more generic mission types", and to these three: "Go Ahead")
--   houses  HOUSE TO HOUSE     a village full of Americans; a house you take stays yours, and two of our men move in. Then the last of them
--   relief  SURROUNDED         our men in a farm, one falls every so many seconds; get through, then hold it together against the rest
--   guns    SILENCE THE GUNS   their field guns shell you from the first minute; every one that is silent is a shell less
-- Each asks for something else: slow and close, a race, never standing still. W.OWN as in script_warMissions.lua; script_war.lua deals them (W.GENERIC).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war

local TYPES = {
    houses = { name = "HOUSE TO HOUSE", levels = { 2, 3 }, us = 14, friends = 4, len = 8000, front = -8, win = "Push them back",
        what = "The Americans sit in a village. Take it house by house: each one you take stays yours, and two of our men move in." },
    relief = { name = "SURROUNDED", levels = { 2, 3 }, us = 18, friends = 3, len = 9000, front = -8, win = "Push them back",
        what = "Some of our men are trapped in a farm and won't last long. Get through to them, then finish the rest together." },
    guns = { name = "SILENCE THE GUNS", levels = { 2, 3 }, us = 13, friends = 4, len = 8000, front = -10, win = "Push them back",
        what = "Their guns shell you all the way. Never stand still, get close to them, and silence every one." },
}
for kind, t in pairs(TYPES) do
    t.noLine = true
    W.TYPES[kind] = t
    W.GENERIC[#W.GENERIC + 1] = kind
end
table.sort(W.GENERIC) -- (pairs has no order of its own, and the dice should fall the same on every PC)

local function living(d) return d.dead ~= 1 and (d.health or 0) > 10 end
local function mine(d) return d.faction == "allied" and d.playerControlled == 1 end
local function far(a, x, y) return math.sqrt((a.x - x) ^ 2 + (a.y - y) ^ 2) end
local function byId(list, id) for _, d in ipairs(list) do if d.id == id then return d end end end
local function sides() -- who stands: yours, all of ours, theirs
    local men, ours, foes = {}, {}, {}
    for _, d in ipairs(player.deployedTroops) do
        if living(d) then
            if d.faction == "axis" then foes[#foes + 1] = d
            elseif d.faction == "allied" then
                ours[#ours + 1] = d
                if mine(d) then men[#men + 1] = d end
            end
        end
    end
    return men, ours, foes
end
local function house(id, x, y)
    for _, b in ipairs(G.HOUSES or {}) do
        if b.id == id then
            local ok, err = pcall(G.makeGameBuilding, b, x, y)
            if not ok then print("[germanSide] no " .. id .. ": " .. tostring(err)) end
        end
    end
end
-- a stretch of the field with nothing of the map's own on it
local function bare(from, to)
    W.clear(from, to)
    for _, name in ipairs({ "forest", "rocks", "mineField" }) do
        local kept = {}
        for _, o in ipairs(player[name] or {}) do if not (type(o.x) == "number" and o.x > from and o.x < to) then kept[#kept + 1] = o end end
        player[name] = kept
    end
    local gone = {} -- (a road across it, with its ground)
    for i = #(player.road or {}), 1, -1 do
        local r = player.road[i]
        if not r.gsAlong and type(r.x) == "number" and r.x > from - 90 and r.x < to + 90 then
            if r.cheeseID then gone[r.cheeseID] = true end
            table.remove(player.road, i)
        end
    end
    for i = #player.groundType, 1, -1 do if gone[player.groundType[i].cheeseID or 0] then table.remove(player.groundType, i) end end
    G.tidyBushes()
end
-- what the map had standing about, with men in it who are on no card; the guns stay when a battle condition brought them (HEAVY FLAK, ANTI-TANK
-- GUNS, LIGHT GUNS)
local function noTraffic()
    for i = #player.placeables, 1, -1 do -- (the game's trapdoors: up to five climb out, 600 px from your start line in one test)
        if tostring(player.placeables[i].name):find("^trapDoor") then table.remove(player.placeables, i) end
    end
    local guns = checkBc(31) or checkBc(34) or checkBc(64)
    for i = #player.deployedVehicles, 1, -1 do
        local v = player.deployedVehicles[i]
        if v.faction == "axis" and not guns then table.remove(player.deployedVehicles, i)
        elseif v.faction == "axis" and not tostring(v.tag):find("^pak") and not tostring(v.tag):find("^flak%d") and v.tag ~= "zb60" then table.remove(player.deployedVehicles, i) end
    end
end
-- he stays there, and comes back to it
local function post(d, x, y)
    W.stand(d, x, y)
    d.gsGuardX, d.gsGuardY = d.x, d.y
end
local function free(d) d.gsGuardX, d.gsGuardY = nil, nil end
local function backToPosts(list, now) -- (now: also one who has gone off by himself; the game sends its own men forward)
    for _, d in ipairs(list) do
        if d.gsGuardX and d.pinned == 0 and (now or W.idle(d)) and far(d, d.gsGuardX, d.gsGuardY) > 50 then d.targetx, d.targety = d.gsGuardX, d.gsGuardY end
    end
end
-- groups of four from x to x
local function groups(list, from, to)
    local n = math.ceil(#list / 4)
    for i, d in ipairs(list) do
        local g = math.floor((i - 1) / 4)
        W.stand(d, from + (to - from) * (g + 0.5) / n + randNbr(160) - 80, 150 + (g * 210) % 330 + ((i - 1) % 4) * 45)
    end
end
local function goFor(list, near, chance)
    for _, d in ipairs(list) do
        if d.pinned == 0 and W.idle(d) and not d.gsGuardX and randNbr(100) <= chance and math.abs(d.x - near.x) > 200 then
            d.targetx, d.targety = near.x + randNbr(200) - 100, math.max(40, math.min(680, near.y + randNbr(200) - 100))
        end
    end
end
local function finish(m, foes, men, words) -- everybody left is marked and comes; true when nobody is
    local standing = W.markLast(true)
    if standing == 0 then
        anounceStuff(words)
        W.win(m)
        return true
    end
    if standing ~= m.standing and (not m.standing or standing <= 3) then anounceStuff(standing .. (standing == 1 and " American left" or " Americans left")) end
    m.standing = standing
    if m.clock % 6 == 0 and #men > 0 then goFor(foes, men[randNbr(#men)], 100) end
    return false
end

-- for script_warFields2.lua
W.F = { living = living, mine = mine, far = far, byId = byId, sides = sides, house = house, bare = bare, noTraffic = noTraffic, post = post, free = free,
    backToPosts = backToPosts, groups = groups, goFor = goFor, finish = finish }

-- ---------------------------------------------------------------- HOUSE TO HOUSE
-- Both sides of a street, one after the other, so that the next one always covers the way to it. A house is taken when no American is left in it and
-- a man of yours has been there for `hold` seconds. After the third they want one back.
W.HOUSES = { inside = 135, hold = 3, move = 2, back = 3, party = 4,
    { "tinyHouse", 1900, 550 }, { "bigHouse", 2320, 140 }, { "bigHouse", 2760, 585 }, { "tinyHouse", 3160, 150 }, { "tinyHouse", 3540, 555 }, { "bigHouse", 3960, 140 } }
local ROOM = { { -45, 0 }, { -20, 30 }, { -60, -30 }, { -75, 20 }, { -30, -45 } }

W.OWN.houses = {
    us = function(m) return m.us .. ", in 6 houses" end,
    field = function(m, foes)
        local H = W.HOUSES
        noTraffic()
        bare(1600, 4300)
        player.road = player.road or {}
        G.buildStreet(2940, 1, 1)
        m.houses = {}
        for i, h in ipairs(H) do
            house(h[1], h[2], h[3])
            m.houses[i] = { taken = false, t = 0 }
        end
        for i, d in ipairs(foes) do -- (one a house in turn, the last houses first with what is over)
            local h, p = H[#H - (i - 1) % #H], ROOM[math.floor((i - 1) / #H) % #ROOM + 1]
            post(d, h[2] + p[1], h[3] + p[2])
        end
        m.taken = 0
        anounceStuff("Six houses. Take them one by one!")
    end,
    second = function(m)
        local H = W.HOUSES
        local men, ours, foes = sides()
        player.immobility = -240 -- (a house is a place to stay in: no counterattack of the game's for it)
        W.seeInside(men)
        for i, h in ipairs(H) do
            local state = m.houses[i]
            if not state.taken then
                local in_, theirs = false, false
                for _, d in ipairs(men) do if far(d, h[2], h[3]) < H.inside then in_ = true end end
                for _, d in ipairs(foes) do if far(d, h[2], h[3]) < H.inside then theirs = true end end
                state.t = in_ and not theirs and state.t + 1 or 0
                if state.t >= H.hold then
                    state.taken, m.taken = true, m.taken + 1
                    anounceStuff(m.taken == #H and "The last house is ours!" or "House " .. m.taken .. " of " .. #H .. " is ours!")
                    for k = 1, m.taken < #H and H.move or 0 do -- (they come up from behind and stay in it)
                        W.friend(m.friend, math.max(60, h[2] - 330 - k * 40), 360 + (h[3] < 360 and -60 or 60))
                        local d = player.deployedTroops[#player.deployedTroops]
                        d.gsWarMan, d.gsGuardX, d.gsGuardY = false, h[2] + ROOM[k][1], h[3] + ROOM[k][2]
                        d.targetx, d.targety = d.gsGuardX, d.gsGuardY
                    end
                    if m.taken == H.back then -- (those furthest back, up to four, come for it)
                        table.sort(foes, function(a, b) return a.x > b.x end)
                        for k = 1, math.min(H.party, #foes) do
                            free(foes[k])
                            foes[k].targetx, foes[k].targety = h[2] + randNbr(120), h[3] + randNbr(80) - 40
                        end
                        m.want = i
                        if #foes > 0 then anounceStuff("They want it back! Hold that house") end
                    end
                end
            end
        end
        if m.clock % 3 == 0 then
            backToPosts(foes)
            backToPosts(ours, true)
        end
        if m.want and m.clock % 6 == 0 then goFor(foes, { x = H[m.want][2], y = H[m.want][3] }, 70) end
        if m.taken == #H then
            for _, d in ipairs(foes) do free(d) end
            finish(m, foes, men, "The village is ours!")
        end
    end,
}

-- ---------------------------------------------------------------- SURROUNDED
-- The trapped men and those round them shoot at each other all the time, but until you are near it is only for show: one of ours falls by the clock (gap,
-- by the difficulty), nobody else does. So it is always the same race, and never over by the luck of a grenade.
W.RELIEF = { x = 4700, men = 8, first = 70, gap = { 40, 34, 28, 25, 22, 20 }, near = 1100, reach = 330, round = 600, ring = 0.35, later = 0.3,
    pause = 12, from = 1500, look = 4 }

-- (gsSafe: one of those who only fight for show. Once a second isn't enough to keep a man alive, one bullet does it)
local plainDeath = death
function death(d, ...)
    if type(d) == "table" and d.gsSafe and (tonumber(d.health) or 0) <= 0 then
        d.health, d.onFire = d.maxHealth, 0
        return
    end
    return plainDeath(d, ...)
end

W.OWN.relief = {
    us = function(m) return tostring(m.us) end,
    field = function(m, foes)
        local R = W.RELIEF
        noTraffic()
        bare(R.x - 700, R.x + 700)
        house("bigHouse", R.x, 200)
        house("tinyHouse", R.x + 20, 560)
        for _, b in ipairs(player.buildings) do if math.abs(b.x - R.x) < 60 then b.fading, b.roofAlpha = R.look + 3, 25 end end -- (you see who is in there)
        for _, dx in ipairs({ -260, 260 }) do for _, y in ipairs({ 130, 330, 560 }) do createSandBagWall(R.x + dx, y) end end
        m.trapped = {}
        for i = 1, R.men do
            local low = i % 3 == 0
            W.friend(m.friend, R.x + ROOM[(i - 1) % #ROOM + 1][1] + (i > 5 and 45 or 0), (low and 560 or 200) + ROOM[(i - 1) % #ROOM + 1][2])
            local d = player.deployedTroops[#player.deployedTroops]
            d.gsWarMan, d.gsGuardX, d.gsGuardY, d.gsSafe = false, d.x, d.y, true
            m.trapped[i] = d.id
        end
        -- a third round the farm, a third on the way, the rest comes when you are there
        local n = #foes
        local ring, later = math.floor(n * R.ring + 0.5), math.floor(n * R.later + 0.5)
        local way = {}
        for i, d in ipairs(foes) do
            if i <= ring then
                local row, rows = math.floor((i - 1) / 2), math.ceil(ring / 2) -- (on both sides of it, outside the sandbags)
                post(d, R.x + (i % 2 == 1 and -1 or 1) * (390 + (row % 2) * 90), 90 + (rows > 1 and row * 540 / (rows - 1) or 270))
                d.gsSafe = true
            elseif i <= n - later then way[#way + 1] = d end
        end
        for i = #player.deployedTroops, 1, -1 do
            local d = player.deployedTroops[i]
            for k = n - later + 1, n do if d == foes[k] then table.remove(player.deployedTroops, i) break end end
        end
        groups(way, 1900, R.x - 900)
        m.later, m.left, m.loss = later, R.men, R.first
        player.masterScreenx, player.screenx = R.x - 640, R.x - 640 -- (a look at them, then back to your men)
        anounceStuff("There they are! " .. R.men .. " men, and they can't hold for long")
    end,
    second = function(m)
        local R = W.RELIEF
        local men, ours, foes = sides()
        W.seeInside(men)
        if m.relieved then backToPosts(ours, true) end
        if m.clock == R.look and math.abs(player.screenx - (R.x - 640)) < 5 then player.masterScreenx, player.screenx = 0, 0 end
        if m.relieved then
            player.immobility = -240
            if m.later > 0 and m.clock >= m.relieved + R.pause then
                for k = 1, m.later do
                    local d = W.american(m, R.x + R.from + randNbr(200), 110 + (k * 83) % 500)
                    d.targetx, d.targety = R.x + 200 + randNbr(150), d.y
                end
                anounceStuff("Here they come, " .. m.later .. " of them. Hold the farm!")
                m.later = 0
                return
            end
            if m.later == 0 then finish(m, foes, men, "They are saved, " .. m.saved .. " of " .. R.men .. "!") end
            return
        end
        for _, d in ipairs(player.deployedTroops) do -- (the game has other ways to kill a man than death(): with a knife, for one)
            if d.gsSafe and d.dead == 1 then d.dead, d.health, d.state, d.pinned, d.onFire = 0, d.maxHealth, "idle", 0, 0 end
            -- (it puts one a blast has torn apart at 10000, 10000)
            if d.gsSafe and d.gsGuardX and far(d, d.gsGuardX, d.gsGuardY) > 2000 then W.stand(d, d.gsGuardX, d.gsGuardY) end
        end
        local trapped = {}
        for _, id in ipairs(m.trapped) do
            local d = byId(player.deployedTroops, id)
            if d and d.dead ~= 1 then
                trapped[#trapped + 1] = d
                d.health, d.onFire, d.pinned = d.maxHealth, 0, 0
            end
        end
        local close, round = false, 0
        for _, d in ipairs(men) do if far(d, R.x, 360) < R.reach then close = true end end
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "axis" and d.dead ~= 1 then
                if d.gsSafe then
                    d.health, d.onFire = d.maxHealth, 0
                    for _, o in ipairs(men) do if far(o, d.x, d.y) < R.near then d.gsSafe = nil end end
                end
                if living(d) and far(d, R.x, 360) < R.round then round = round + 1 end
            end
        end
        if m.clock % 3 == 0 then
            backToPosts(foes)
        end
        backToPosts(trapped, true) -- (every second: the game sends them out at the Americans, and they died in front of the sandbags; owner, 2026-12-28)
        if m.clock >= m.loss and #trapped > 0 and round > 0 then
            m.loss = m.clock + (R.gap[m.level] or 28)
            local d = table.remove(trapped, randNbr(#trapped))
            d.gsSafe, d.health = nil, -20
            death(d)
            if #trapped > 0 then anounceStuff(#trapped .. (#trapped == 1 and " man is left in the farm!" or " men are left in the farm")) end
        end
        if #trapped == 0 then return W.fail(m, "Nobody in the farm is left") end
        if close and round <= 1 then
            m.relieved, m.saved = m.clock, #trapped
            for _, d in ipairs(trapped) do
                d.gsSafe = nil -- (from here on they can fall like everybody; they go on holding the farm)
            end
            for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" then free(d) d.gsSafe = nil end end
            anounceStuff("We are through! " .. #trapped .. (#trapped == 1 and " man" or " men") .. " saved. The Americans are coming back")
        end
    end,
}

-- ---------------------------------------------------------------- SILENCE THE GUNS
-- Every `gap` seconds each gun that still has its crew sends one shell to where one of your men stands then, the others a little beside him; it takes five
-- seconds to arrive (the game's far shot, the whistle, the blast). Whoever keeps moving is gone by then, and a gun can't reach anybody nearer than `blind`.
W.GUNS = { number = { 2, 2, 3, 3, 4, 4 }, at = { { 3400, 220 }, { 4400, 500 }, { 5400, 230 }, { 6300, 490 } }, guards = 3, first = 15, ranging = 280, -- (the first round falls that far beside you: a man was dead before anybody had read the orders)
    gap = { 15, 13, 11, 10, 9, 8 }, blind = 800, beside = 170 }
local function gunsOf(m) return W.GUNS.number[m.level] or 3 end

-- (the game's own fire of a howitzer goes at whoever is flagged, with no pause to run)
local plainGood = howitzerGoodToGo
function howitzerGoodToGo(v, ...)
    if type(v) == "table" and v.gsBattery then return false end
    return plainGood(v, ...)
end

W.OWN.guns = {
    us = function(m) return m.us .. ", " .. gunsOf(m) .. " guns" end,
    field = function(m, foes)
        local Q, n = W.GUNS, gunsOf(m)
        m.guns, m.silent = {}, 0
        noTraffic()
        for i = 1, n do
            local x, y = Q.at[i][1], Q.at[i][2]
            bare(x - 260, x + 260)
            for _, dy in ipairs({ -75, 75 }) do createSandBagWall(x - 170, y + dy) end
            local v = W.vehicle(spawnGermHowitzer, x, y)
            v.gsBattery, v.detectRange = true, 0
            v.rotation, v.intendedRotation = math.rad(90), math.rad(90) -- (toward you: the American gun's picture looks the other way from the German one's)
            m.guns[i] = v.id
        end
        local rest, k = {}, 0
        for i, d in ipairs(foes) do
            if i <= n * Q.guards and i <= #foes - 3 then -- (three stand by each gun)
                local g = Q.at[(i - 1) % n + 1]
                post(d, g[1] - 120 - (k % 2) * 60, g[2] + (math.floor((i - 1) / n) - 1) * 80)
                k = k + 1
            else rest[#rest + 1] = d end
        end
        groups(rest, 1800, Q.at[n][1] - 500)
        anounceStuff(n .. " guns, and they have seen you. Keep moving!")
    end,
    second = function(m)
        local Q, n = W.GUNS, gunsOf(m)
        local men, _, foes = sides()
        local firing = {}
        for i = 1, n do
            if m.guns[i] ~= 0 then
                local v = byId(player.deployedVehicles, m.guns[i])
                if W.finished(v) then
                    m.guns[i], m.silent = 0, m.silent + 1
                    anounceStuff(m.silent == n and "The last gun is silent!" or (n - m.silent) .. (n - m.silent == 1 and " gun left" or " guns left"))
                else firing[#firing + 1] = v end
            end
        end
        if m.silent == n then return W.win(m) end
        if m.clock % 3 == 0 then backToPosts(foes) end
        local gap = Q.gap[m.level] or 11
        if m.clock >= Q.first and (m.clock - Q.first) % gap == 0 and #men > 0 and (tonumber(player.counterIntelTimer) or 0) <= 0 then
            local d, shots = men[randNbr(#men)], 0
            local first = m.warned and 0 or Q.ranging
            for _, v in ipairs(firing) do
                if far(v, d.x, d.y) > Q.blind then
                    local b = shots > 0 and first == 0 and Q.beside or 0
                    germanArtyFire(d.x + first + (first > 0 and shots * 60 or 0) + randNbr(b * 2 + 1) - b - 1,math.max(20, math.min(700, d.y + randNbr(b * 2 + 1) - b - 1)), 1)
                    shots = shots + 1
                end
            end
            if shots > 0 and not m.warned then
                m.warned = true
                floatyText(d, "Incoming! Move!")
            end
        end
    end,
}

-- the minimap: the houses still theirs, the farm, the guns that still fire (script_war.lua draws them)
W.mapMarks[#W.mapMarks + 1] = function(m, mark)
    if m.type == "houses" and m.houses then
        for i, h in ipairs(W.HOUSES) do mark(h[2], m.houses[i] and m.houses[i].taken and "ours" or "theirs") end
    elseif m.type == "relief" and not m.relieved then mark(W.RELIEF.x, "ours")
    elseif m.type == "guns" and m.guns then
        for i, id in ipairs(m.guns) do if id ~= 0 then mark(W.GUNS.at[i][1], "theirs") end end
    end
end

return W
