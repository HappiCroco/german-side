-- =========================================================
-- germanSide: six more ordinary missions, twelve in all (owner, 2026-12-28: "what matters more for sure is like the aspect of variety. So more
-- missions, like maybe 12"). Each asks for something the others don't:
--   raid      SUPPLY RAID        every crate you take brings more of them; when is it enough?
--   points    STRONGPOINTS       three places, hold two of them: the squad has to split up
--   demo      DEMOLITION         a man needs ten seconds at each target, the others cover him; then run
--   escort    ESCORT             our lorry drives while a man of yours is beside it
--   fallback  FALLING BACK       you start far out and go home, with them behind you
--   hold      TAKE AND HOLD      take the trench, then defend it
-- The first three and what these share: script_warFields.lua (W.F). Whatever comes from the side or in number is said some seconds before.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war
local F = W.F
local far, sides, living = F.far, F.sides, F.living

local TYPES = {
    raid = { name = "SUPPLY RAID", levels = { 2, 3 }, us = 8, friends = 3, len = 8000, front = -6, win = "Push them back",
        what = "Take four crates out of their depot and bring everybody home. More is better, but every crate brings more of them." },
    points = { name = "STRONGPOINTS", levels = { 2, 3 }, us = 18, friends = 6, len = 8000, front = -8, win = "Push them back", waves = true,
        what = "Three positions. Hold two of them longer than the Americans do, or leave nobody to take them." },
    demo = { name = "DEMOLITION", levels = { 2, 3 }, us = 13, friends = 4, len = 8000, front = -9, win = "Push them back",
        what = "Blow up three of their dumps. A man needs ten seconds at each one. Cover him, and then run." },
    escort = { name = "ESCORT", levels = { 2, 3 }, us = 14, friends = 3, len = 8000, front = -7, win = "Push them back",
        what = "A lorry has to get through to our men. It drives while one of yours is beside it. Don't let them burn it." },
    fallback = { name = "FALLING BACK", levels = { 1, 2, 3 }, us = 18, friends = 4, len = 8000, front = 4, win = "They gain less ground", waves = true, at = 6000,
        what = "You are the last ones out here, and they are coming. Bring everybody who can still walk back home." },
    hold = { name = "TAKE AND HOLD", levels = { 2, 3 }, us = 18, friends = 6, len = 8000, front = -9, win = "Push them back",
        what = "Take their trench. They will want it back, so stay in it until nobody comes any more." },
}
for kind, t in pairs(TYPES) do
    t.noLine = true
    W.TYPES[kind] = t
    W.GENERIC[#W.GENERIC + 1] = kind
end
table.sort(W.GENERIC)

local function deco(name, x, y, size)
    local o = { name = name, x = x, y = y, size = size or 10, rotation = math.rad(randNbr(360)), imunity = 1 }
    player.deco[#player.deco + 1] = o
    return o
end
-- n of them, all at once: from x on, spread over the height; near: where they go
local function send(m, n, x, near)
    for k = 1, n do
        local d = W.american(m, x + randNbr(180), 90 + ((k * 137) % 540))
        if near then d.targetx, d.targety = near.x + randNbr(160) - 80, math.max(40, math.min(680, near.y + randNbr(160) - 80)) end
    end
end
local function middle(men)
    local x, y = 0, 0
    for _, d in ipairs(men) do x, y = x + d.x / #men, y + d.y / #men end
    return { x = x, y = y }
end
local function plural(n, one, many) return n .. " " .. (n == 1 and one or many) end

-- ---------------------------------------------------------------- SUPPLY RAID
W.RAID = { x = 4300, crates = 8, need = 4, reach = 75, take = 2, each = 2, from = 1300, home = 800, xp = 3,
    { -170, -190 }, { 0, -210 }, { 170, -180 }, { -190, 0 }, { 190, 10 }, { -160, 190 }, { 10, 210 }, { 180, 200 } }

W.OWN.raid = {
    us = function(m) return m.us .. ", more with every crate" end,
    field = function(m, foes)
        local R = W.RAID
        F.noTraffic()
        F.bare(R.x - 450, R.x + 450)
        for _, dy in ipairs({ -240, 0, 240 }) do createSandBagWall(R.x - 330, 360 + dy) end
        m.crates, m.got = {}, 0
        for i, c in ipairs(R) do
            m.crates[i] = { x = R.x + c[1], y = 360 + c[2], t = 0 }
            deco(i % 2 == 1 and "ammoCrateLargeClosed" or "ammoCrateMedClosed", R.x + c[1], 360 + c[2]).gsCrate = i -- (not the plain ones: every map is full of those)
        end
        local guards = math.floor(#foes * 0.6)
        local rest = {}
        for i, d in ipairs(foes) do
            if i <= guards then F.post(d, R.x - 230 + ((i - 1) % 3) * 210, 130 + ((i * 97) % 460)) else rest[#rest + 1] = d end
        end
        F.groups(rest, 1900, R.x - 800)
        anounceStuff("Four crates at least, then home. Take more if you dare!")
    end,
    second = function(m)
        local R = W.RAID
        local men, _, foes = sides()
        player.immobility = -240 -- (the game sends a counterattack at who stands about; here, at a dump and beside the lorry it is part of the job)
        if m.clock % 3 == 0 then F.backToPosts(foes) end
        for i, c in ipairs(m.crates) do
            if not c.taken then
                local by = nil
                for _, d in ipairs(men) do if far(d, c.x, c.y) < R.reach then by = d end end
                c.t = by and c.t + 1 or 0
                if c.t >= R.take then
                    c.taken, m.got = true, m.got + 1
                    for k = #player.deco, 1, -1 do if player.deco[k].gsCrate == i then table.remove(player.deco, k) end end
                    floatyText(by, "Got it!")
                    send(m, R.each, R.x + R.from, { x = R.x, y = 360 })
                    anounceStuff(m.got < R.need and plural(R.need - m.got, "crate", "crates") .. " to go, and more of them are coming"
                        or m.got == R.need and "That's enough! Get home, or take more"
                        or m.got == #R and "That was the last one. Home!" or m.got .. " crates! More of them are coming")
                end
            end
        end
        if m.got >= R.need then
            for _, d in ipairs(foes) do F.free(d) end
            if m.clock % 6 == 0 and #men > 0 then F.goFor(foes, men[randNbr(#men)], 80) end
            local out = 0
            for _, d in ipairs(men) do if d.x > R.home then out = out + 1 end end
            if #men > 0 and out == 0 then
                local more = m.got - R.need
                for _, d in ipairs(men) do if more > 0 then giveXp(d, more * R.xp) end end -- (what is in the others is theirs)
                anounceStuff(m.got .. " crates brought home!" .. (more > 0 and " +" .. more * R.xp .. " XP for everybody" or ""))
                W.win(m)
            end
        end
    end,
}

-- ---------------------------------------------------------------- STRONGPOINTS
W.POINTS = { reach = 230, need = 90, gap = 22, group = 4, start = 3, names = { "left", "middle", "right" }, { 2300, 360 }, { 3500, 360 }, { 4700, 360 } }

W.OWN.points = {
    us = function(m) return tostring(m.us) end,
    field = function(m)
        local P = W.POINTS
        F.noTraffic()
        for _, p in ipairs(P) do
            F.bare(p[1] - 260, p[1] + 260)
            for _, dx in ipairs({ -110, 110 }) do for _, dy in ipairs({ -130, 130 }) do createSandBagWall(p[1] + dx, p[2] + dy) end end
        end
        m.points, m.ours, m.theirs, m.came = { "ours", "nobody", "theirs" }, 0, 0, 0
        local i = 0
        for _, d in ipairs(player.deployedTroops) do -- (two of the men beside you for each)
            if d.faction == "allied" and d.gsWarMan and not F.mine(d) and living(d) then
                local p = P[i % 3 + 1]
                i = i + 1
                d.gsWarMan, d.gsGuardX, d.gsGuardY = false, p[1] - 60, p[2] + (i <= 3 and -110 or 110)
                d.targetx, d.targety = d.gsGuardX, d.gsGuardY
            end
        end
        for k = 1, P.start do
            F.post(W.american(m, P[3][1] + 70, 360), P[3][1] + 60, 200 + k * 80)
            m.came = m.came + 1
        end
        m.next = 15
        anounceStuff("Hold two of the three positions!")
    end,
    second = function(m)
        local P, all = W.POINTS, W.count(m)
        local _, ours, foes = sides()
        player.immobility = -240
        local held, lost = 0, 0
        for i, p in ipairs(P) do
            local us, them = 0, 0
            for _, d in ipairs(ours) do if far(d, p[1], p[2]) < P.reach then us = us + 1 end end
            for _, d in ipairs(foes) do if far(d, p[1], p[2]) < P.reach then them = them + 1 end end
            local now = us > 0 and them == 0 and "ours" or them > 0 and us == 0 and "theirs" or m.points[i]
            if now ~= m.points[i] then
                m.points[i] = now
                anounceStuff("The " .. P.names[i] .. " position is " .. (now == "ours" and "ours!" or "lost!"))
            end
            if now == "ours" then held = held + 1 elseif now == "theirs" then lost = lost + 1 end
        end
        if held >= 2 then m.ours = m.ours + 1 elseif lost >= 2 then m.theirs = m.theirs + 1 end
        if held >= 2 and m.ours % 30 == 0 and m.ours < P.need then anounceStuff(P.need - m.ours .. " seconds more!") end
        if lost >= 2 and m.theirs % 20 == 0 and m.theirs < P.need then anounceStuff("They hold two! " .. P.need - m.theirs .. " seconds and it's lost") end
        if m.came < all and m.clock >= m.next then
            local n, worst = math.min(P.group, all - m.came), 2
            for i = 1, 3 do if m.points[i] ~= "theirs" then worst = i end end -- (the furthest one that isn't theirs)
            if randNbr(100) <= 35 then worst = randNbr(3) end
            send(m, n, P[3][1] + 1300, { x = P[worst][1], y = P[worst][2] })
            m.came, m.next = m.came + n, m.clock + P.gap
        end
        if m.clock % 3 == 0 then F.backToPosts(ours, true) end
        if m.clock % 8 == 0 then
            local p = P[randNbr(3)]
            F.goFor(foes, { x = p[1], y = p[2] }, 50)
        end
        if m.theirs >= P.need then return W.fail(m, "They have the ground") end
        if m.ours >= P.need or m.came >= all and #foes == 0 then
            anounceStuff("The ground is ours!")
            W.win(m)
        end
    end,
}

-- ---------------------------------------------------------------- DEMOLITION
W.DEMO = { set = 10, reach = 80, fuse = 10, guards = 3, { 2700, 190 }, { 3900, 530 }, { 5100, 200 } }

W.OWN.demo = {
    us = function(m) return m.us .. ", 3 dumps" end,
    field = function(m, foes)
        local D = W.DEMO
        F.noTraffic()
        m.dumps, m.blown = {}, 0
        for i, p in ipairs(D) do
            F.bare(p[1] - 280, p[1] + 280)
            for k = 1, 9 do
                deco(({ "barrel1", "ammoCrateLargeClosed", "barrel2", "crate1", "ammoCrateMedClosed" })[k % 5 + 1], p[1] - 50 + ((k - 1) % 3) * 50, p[2] - 45 + math.floor((k - 1) / 3) * 45).gsDump = i
            end
            createSandBagWall(p[1] - 180, p[2])
            m.dumps[i] = { t = 0 }
        end
        local rest = {}
        for i, d in ipairs(foes) do
            if i <= #D * D.guards then
                local p = D[(i - 1) % #D + 1]
                F.post(d, p[1] - 110, p[2] + (math.floor((i - 1) / #D) - 1) * 80)
            else rest[#rest + 1] = d end
        end
        F.groups(rest, 1800, D[3][1] - 500)
        anounceStuff("Three dumps. Ten seconds at each, then run!")
    end,
    second = function(m)
        local D = W.DEMO
        local men, _, foes = sides()
        player.immobility = -240
        if m.clock % 3 == 0 then F.backToPosts(foes) end
        for i, p in ipairs(D) do
            local s = m.dumps[i]
            if s.fuse then
                if m.clock >= s.fuse and not s.gone then
                    s.gone, m.blown = true, m.blown + 1
                    for k = #player.deco, 1, -1 do if player.deco[k].gsDump == i then table.remove(player.deco, k) end end
                    for k = 1, 3 do createExplosion("artyExplosion", p[1] + randNbr(120) - 60, p[2] + randNbr(120) - 60, 0) end
                    anounceStuff(m.blown == #D and "That was the last one!" or plural(#D - m.blown, "dump", "dumps") .. " left")
                    for _, d in ipairs(foes) do if far(d, p[1], p[2]) < 700 then F.free(d) end end
                elseif not s.gone and s.fuse - m.clock == 5 then anounceStuff("Five seconds!") end
            else
                local by = nil
                for _, d in ipairs(men) do if d.pinned == 0 and far(d, p[1], p[2]) < D.reach then by = d end end
                if by then
                    s.t = s.t + 1
                    if s.t == 1 then floatyText(by, "Cover me!") elseif s.t % 3 == 0 and s.t < D.set then floatyText(by, D.set - s.t .. "...") end
                    if s.t >= D.set then
                        s.fuse = m.clock + D.fuse
                        anounceStuff("It's burning! " .. D.fuse .. " seconds, run!")
                    end
                end
            end
        end
        if m.blown == #D then W.win(m) end
    end,
}

-- ---------------------------------------------------------------- ESCORT
W.ESCORT = { near = 400, to = 6300, speed = 40, health = 900, ambush = { 2700, 4300 }, warn = 7, party = 0.2, at = { 2100, 3500, 5000 } }

-- (it drives by our orders alone: the game's lorry goes home when nobody sits in it)
local plainInfantry = infantryUpdate
function infantryUpdate(...)
    local m = type(player) == "table" and player.gameState == 0 and (not W.on() and player.gsSpecial or W.mission())
    if type(m) == "table" and m.type == "escort" and m.lorry then
        local v = F.byId(player.deployedVehicles, m.lorry)
        if v and (v.health or 0) > 0 then v.actionTimer, v.idleness = math.max(tonumber(v.actionTimer) or 0, 0.5), 0 end
    end
    return plainInfantry(...)
end

W.OWN.escort = {
    us = function(m) return tostring(m.us) end,
    field = function(m, foes)
        local E = W.ESCORT
        F.noTraffic()
        W.clear(0, E.to + 400)
        for _, name in ipairs({ "forest", "rocks", "mineField" }) do
            local kept = {}
            for _, o in ipairs(player[name] or {}) do if not (type(o.x) == "number" and o.x < E.to + 400 and math.abs(o.y - 360) < 190) then kept[#kept + 1] = o end end
            player[name] = kept
        end
        G.buildStreet(700, 0, 5)
        local v = W.vehicle(spawnDeuce, 200, 360)
        v.health, v.maxHealth, v.speed, v.passengers = E.health, E.health, E.speed, {}
        m.lorry, m.party, m.stands = v.id, 0, 0
        -- three groups at the road; two parties come from the sides later
        local side = math.max(2, math.floor(#foes * E.party + 0.5))
        m.side = side
        for i = #player.deployedTroops, 1, -1 do
            local d = player.deployedTroops[i]
            for k = #foes - side * 2 + 1, #foes do if d == foes[k] then table.remove(player.deployedTroops, i) break end end
        end
        for i = 1, #foes - side * 2 do
            local x = E.at[(i - 1) % 3 + 1]
            F.post(foes[i], x + randNbr(120), (i % 2 == 0 and 130 or 560) + math.floor((i - 1) / 3) % 3 * 40)
        end
        anounceStuff("Stay beside the lorry, or it stops!")
    end,
    second = function(m)
        local E = W.ESCORT
        local men, _, foes = sides()
        player.immobility = -240
        local v = F.byId(player.deployedVehicles, m.lorry)
        if not v or v.dead == 1 or (v.health or 0) <= 0 then return W.fail(m, "The lorry is burning") end
        v.driver, v.abandonned, v.stunned, v.targety, v.operationalTimer, v.speed = 1, 0, 0, 360, 2000, E.speed
        if m.clock % 3 == 0 then F.backToPosts(foes) end
        local beside = false
        for _, d in ipairs(men) do if far(d, v.x, v.y) < E.near then beside = true end end
        if beside then
            v.targetx, v.temporaryStop = E.to + 300, 0
            m.stands = 0
        else
            v.temporaryStop, v.currentSpeed = 2, (tonumber(v.currentSpeed) or 0) / 4
            m.stands = m.stands + 1
            if m.stands % 15 == 1 and m.clock > 5 then floatyText(v, "I'm not driving alone!") end
        end
        local half = v.health < E.health / 2
        if half and not m.half then m.half = true anounceStuff("The lorry is badly hit!") end
        -- the parties: said first, then there
        local n = m.party + 1
        if m.coming and m.clock >= m.coming.at then
            for k = 1, m.side do
                local d = W.american(m, m.coming.x + 120 + k * 60, m.coming.top and 45 or 675)
                d.targetx, d.targety = m.coming.x + 60 + k * 40, m.coming.top and 200 or 520
            end
            m.coming = nil
        elseif not m.coming and E.ambush[n] and v.x >= E.ambush[n] then
            m.party, m.coming = n, { at = m.clock + E.warn, x = v.x + 250, top = randNbr(2) == 1 }
            anounceStuff("They are coming from the " .. (m.coming.top and "top!" or "bottom!") .. " " .. E.warn .. " seconds!")
        end
        if m.clock % 8 == 0 then F.goFor(foes, v, 60) end
        if v.x >= E.to then
            anounceStuff("It is through! Well done")
            W.win(m)
        end
    end,
}

-- ---------------------------------------------------------------- FALLING BACK
-- (as first made, a third as many in the way and 1150 px behind you, a squad that only walked won 6 of 6 with nobody lost)
W.FALLBACK = { first = 4, gap = 17, group = 4, behind = 800, home = 900, block = 0.45, at = { 4100, 2300 } }

W.OWN.fallback = {
    us = function(m) return tostring(m.us) end,
    field = function(m)
        local B = W.FALLBACK
        F.noTraffic()
        m.came = math.floor(W.count(m) * B.block + 0.5)
        for k = 1, m.came do -- (two groups, one after the other)
            local x = B.at[k % 2 + 1] + randNbr(140)
            F.post(W.american(m, x, 360), x, 110 + ((k * 151) % 500))
        end
        m.next = B.first
        anounceStuff("Everybody back! They are right behind you, and some are in the way")
    end,
    second = function(m)
        local B, all = W.FALLBACK, W.count(m)
        local men, _, foes = sides()
        player.immobility = -240
        if #men == 0 then return end
        local last, out = 0, 0
        for _, d in ipairs(men) do
            last = math.max(last, d.x)
            if d.x > B.home then out = out + 1 end
        end
        if m.came < all and m.clock >= m.next then
            local n = math.min(B.group, all - m.came)
            send(m, n, last + B.behind, { x = last, y = 360 })
            m.came, m.next = m.came + n, m.clock + B.gap
            if m.came == all then anounceStuff("That's all of them") end
        end
        if m.clock % 3 == 0 then F.backToPosts(foes) end
        if m.clock % 5 == 0 then F.goFor(foes, men[randNbr(#men)], 80) end
        if out ~= m.out and out > 0 and out <= 3 and #men > out then anounceStuff(plural(out, "man is", "men are") .. " still out there!") end
        m.out = out
        if out == 0 then
            anounceStuff("Everybody is home!")
            W.win(m)
        end
    end,
}

-- ---------------------------------------------------------------- TAKE AND HOLD
W.TAKEHOLD = { x = 3600, wide = 180, inside = 0.5, gap = 30, group = 4, rest = 12, from = 1500 }

W.OWN.hold = {
    us = function(m) return tostring(m.us) end,
    field = function(m, foes)
        local T = W.TAKEHOLD
        F.noTraffic()
        F.bare(T.x - 350, T.x + 350)
        createSuperTrench2(T.x)
        local n = math.floor(#foes * T.inside + 0.5)
        for i = 1, n do F.post(foes[i], T.x + (i % 2 == 0 and 55 or -55), 80 + (i - 1) * 560 / math.max(1, n - 1)) end
        for i = #player.deployedTroops, 1, -1 do
            local d = player.deployedTroops[i]
            for k = n + 1, #foes do if d == foes[k] then table.remove(player.deployedTroops, i) break end end
        end
        m.later = #foes - n
        anounceStuff("Take that trench!")
    end,
    second = function(m)
        local T = W.TAKEHOLD
        local men, _, foes = sides()
        player.immobility = -240
        if not m.taken then
            if m.clock % 3 == 0 then F.backToPosts(foes) end
            local us, them = 0, 0
            for _, d in ipairs(men) do if math.abs(d.x - T.x) < T.wide then us = us + 1 end end
            for _, d in ipairs(foes) do if math.abs(d.x - T.x) < T.wide then them = them + 1 end end
            if us > 0 and them == 0 then
                m.taken, m.next = m.clock, m.clock + T.rest
                for _, d in ipairs(foes) do F.free(d) end
                anounceStuff("The trench is ours! " .. m.later .. " more are coming to take it back")
            end
            return
        end
        if m.later > 0 then
            if m.clock >= m.next or #foes <= 1 and m.clock >= m.next - T.gap + 8 then
                local n = math.min(T.group, m.later)
                send(m, n, T.x + T.from, { x = T.x + 250, y = 360 })
                m.later, m.next = m.later - n, m.clock + T.gap
                if m.later == 0 then anounceStuff("The last of them!") end
            end
            if m.clock % 6 == 0 and #men > 0 then F.goFor(foes, men[randNbr(#men)], 80) end
        else F.finish(m, foes, men, "The trench stays ours!") end
    end,
}

-- on the ground: a thin ring round each crate still there, and each dump (script_war.lua draws them)
W.rings[#W.rings + 1] = function(m, ring)
    if m.type == "raid" and m.crates then
        for _, c in ipairs(m.crates) do if not c.taken then ring(c.x, c.y, 50) end end
    elseif m.type == "demo" and m.dumps then
        for i, p in ipairs(W.DEMO) do if not m.dumps[i].fuse then ring(p[1], p[2], W.DEMO.reach) end end
    end
end

W.mapMarks[#W.mapMarks + 1] = function(m, mark)
    if m.type == "raid" and m.crates then mark(m.got >= W.RAID.need and W.RAID.home or W.RAID.x, m.got >= W.RAID.need and "ours" or "theirs")
    elseif m.type == "points" and m.points then
        for i, p in ipairs(W.POINTS) do mark(p[1], m.points[i] == "ours" and "ours" or "theirs") end
    elseif m.type == "demo" and m.dumps then
        for i, p in ipairs(W.DEMO) do if not m.dumps[i].gone then mark(p[1], "theirs") end end
    elseif m.type == "escort" and m.lorry then
        local v = F.byId(player.deployedVehicles, m.lorry)
        if v then mark(v.x, "ours") end
        mark(W.ESCORT.to, "ours")
    elseif m.type == "fallback" then mark(W.FALLBACK.home, "ours")
    elseif m.type == "hold" and m.clock then mark(W.TAKEHOLD.x, m.taken and "ours" or "theirs") end
end

return W
