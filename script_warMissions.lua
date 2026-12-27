-- =========================================================
-- germanSide: four units' own missions (owner, 2026-12-23: "special missions for every thing" and "go ahead")
--   hunt   TANK HUNT, Volkssturm: Shermans come into a village; Panzerfausts, and more in the cellar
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
    hunt = { name = "TANK HUNT", levels = { 2, 3 }, us = 8, friends = 4, friend = "volks", len = 8000, front = -8, at = 2300, waves = true,
        win = "Push them back", what = "Shermans are coming into the village. Wait in the houses and burn them all with your Panzerfausts." },
    ambush = { name = "AMBUSH", levels = { 2, 3 }, us = 16, friends = 0, len = 8000, front = -8, at = 1800, waves = true,
        win = "Push them back", what = "A convoy is on its way to the front. Pick your spot before it comes. If two lorries get through, you have failed." },
    road = { name = "ROADBLOCK", levels = { 2, 3 }, us = 18, friends = 2, len = 8000, front = -5, at = 2400, waves = true,
        win = "The men are saved", what = "Our beaten men are coming back. Hold the road until 15 of them are through. Some will stay and fight." },
    pilot = { name = "DOWNED PILOT", levels = { 2, 3 }, us = 13, friends = 2, friend = "luft", len = 9000, front = -5,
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
    return d
end

local function vehicle(spawn, x, y)
    spawn()
    local v = player.deployedVehicles[#player.deployedVehicles]
    v.x, v.y, v.targetx, v.targety = x, y, x, y
    v.operationalTimer = 2000 -- (it doesn't drive home)
    return v
end
-- burnt out, or nobody left in it
local function finished(v)
    return not v or v.dead == 1 or (v.health or 0) <= 0 or v.abandonned == 1 or (v.driver or 0) + (v.gunner or 0) <= 0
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
W.HUNT = { first = 30, gap = 55, from = 5600, cellar = 40, fausts = 2 }
-- (co-op: one more for each player past the first)
local function more(m) return (m.players or 1) - 1 end
local function tanksOf(m) return math.min(7, m.level + 1 + more(m)) end
-- who waits in which house: three men each (co-op brings more than six)
local HOUSES = { { 2320, 135 }, { 2320, 540 }, { 2870, 160 }, { 2870, 530 } }

W.OWN.hunt = {
    us = function(m) return m.us .. ", " .. tanksOf(m) .. " Shermans" end,
    field = function(m)
        W.clear(1900, 3300)
        G.buildRoad(2620)
        house("tinyHouse", 2350, 150)
        house("bigHouse", 2360, 540)
        house("workshop", 2900, 190)
        house("tinyHouse", 2900, 560)
        for i, d in ipairs(W.squad()) do
            if living(d) then
                local h = HOUSES[math.floor((i - 1) / 3) + 1]
                if h then W.stand(d, h[1] + (i % 2) * 50, h[2] + (i - 1) % 3 * 25) end
                d.lootFaust = W.HUNT.fausts
            end
        end
        m.tanks, m.sent = {}, 0
        anounceStuff("Burn " .. tanksOf(m) .. " Shermans!")
    end,
    second = function(m)
        local H, all = W.HUNT, tanksOf(m)
        local due, V = H.first + m.sent * H.gap, G.VOLKS_STEPS
        if m.sent < all and V and m.clock == due - V.warn and W.knows("SOMEBODY SAW THEM") then -- (script_doctrineVolks.lua)
            m.nextY = 130 + randNbr(460)
            anounceStuff("The next tank comes in " .. V.warn .. " seconds, " .. V.where(m.nextY) .. "!")
        end
        if m.sent < all and m.clock >= due then
            local y = m.nextY or 130 + randNbr(460)
            m.nextY = nil
            m.sent = m.sent + 1
            m.tanks[m.sent] = vehicle(spawnPanzer, H.from, y).id
            local men = math.max(2, math.floor(W.count(m) / all + 0.5))
            for k = 1, men do american(m, H.from + 150 + randNbr(80), y + (k - (men + 1) / 2) * 70) end
            anounceStuff(m.sent == 1 and "Tanks!!" or m.sent == all and "Here comes the last one!" or "Another Sherman!")
        end
        local left = all - m.sent
        for i = 1, m.sent do
            local v = byId(player.deployedVehicles, m.tanks[i])
            if finished(v) then
                m.tanks[i] = 0
            else
                left = left + 1
                -- (it drives into the village and through it, not at a front line it can't see)
                if v.targetx == v.x or v.targetx > v.x then v.targetx = math.max(1700, v.x - 500) end
            end
        end
        if left ~= m.left and m.left and left > 0 then anounceStuff(left .. (left == 1 and " Sherman left" or " Shermans left")) end
        m.left = left
        if m.clock % H.cellar == 0 then
            local given = false
            for _, d in ipairs(W.squad()) do
                if living(d) and d.lootFaust == 0 and d.x > 2000 and d.x < 3200 then d.lootFaust, given = W.knows and W.knows("FULL CELLARS") and 2 or 1, true end
            end
            if given then anounceStuff("There were more Panzerfausts in the cellar!") end
        end
        if left == 0 then
            anounceStuff("That was the last tank!")
            W.win(m)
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
        for _, d in ipairs(W.squad()) do d.lootFaust = math.max(1, d.lootFaust or 0) end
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
            if W.closeIn(m) == 0 then
                anounceStuff("Nobody is left of the convoy!")
                W.win(m)
            end
        end
    end,
}

-- ---------------------------------------------------------------- Feldgendarmerie: the roadblock
W.ROAD = { need = 15, from = 5200, every = 14, stay = 25, wave = 32 }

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
            end
        end
        for i = #player.deployedTroops, 1, -1 do -- (home, out of the picture)
            local d = player.deployedTroops[i]
            if d.gsLeaving then
                if d.x < 60 then table.remove(player.deployedTroops, i) else d.targetx = -100 end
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
W.PILOT = { x = 4600, reach = 130, taken = 15, home = 700, first = 60, hunt = 35, look = 4 }

W.OWN.pilot = {
    us = function(m) return tostring(m.us) end,
    field = function(m, foes)
        local P = W.PILOT
        W.clear(P.x - 200, P.x + 200)
        W.friend("luft", P.x, 200 + randNbr(320))
        local d = player.deployedTroops[#player.deployedTroops]
        d.name, d.gsWarMan, m.pilot = "Oberleutnant Falk", false, d.id
        player.deco[#player.deco + 1] = { name = "groundParachute", x = d.x + 40, y = d.y + 30, size = 10, rotation = math.rad(randNbr(360)) }
        m.near = 0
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
                    if f.faction == "axis" and f.gsDropGroup == m.group and living(f) then
                        f.targetx, f.targety = d.x + randNbr(80) - 40, math.max(40, math.min(680, d.y + randNbr(80) - 40))
                    end
                end
            end
            m.near = foe < P.reach and m.near + 1 or 0
            if m.near == 1 then anounceStuff("They have found the pilot!") end
            if m.near >= P.taken * (W.knows and W.knows("HE HOLDS OUT") and 2 or 1) then return W.fail(m, "They have taken the pilot") end
            if away < P.reach then
                m.found, d.stealth = true, 0
                d.maxHealth, d.health = 120, 120
                anounceStuff("You have him! Bring him back to the start")
            end
        else
            if near and math.abs(near.x - d.x) > 70 then d.targetx, d.targety = near.x - 30, near.y end
            if m.clock % 10 == 0 then chase(d, 45) end
            player.immobility = -240
            if d.x < P.home then
                anounceStuff("He's home!")
                W.win(m)
            end
        end
    end,
}

return W
