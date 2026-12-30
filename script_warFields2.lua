-- =========================================================
-- germanSide: six more ordinary missions, twelve in all (owner, 2026-12-28: "what matters more for sure is like the aspect of variety. So more
-- missions, like maybe 12"). Each asks for something the others don't:
--   raid      SUPPLY RAID        every crate puts more of them on your way home; when is it enough?
--   points    STRONGPOINTS       three trenches to take, then to keep: they come back at one or two of them at a time
--   demo      DEMOLITION         a man needs ten seconds at each target, the others cover him; then run
--   escort    ESCORT             our lorry drives while a man of yours is beside it
--   fallback  FALLING BACK       you start far out and go home, with them behind you; halfway you have to stand for a minute
--   hold      TAKE AND HOLD      take the trench, then defend it
-- The first three and what these share: script_warFields.lua (W.F). Whatever comes from the side or in number is said some seconds before.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war
local F = W.F
local far, sides, living = F.far, F.sides, F.living

local TYPES = {
    raid = { name = "SUPPLY RAID", levels = { 2, 3 }, us = 8, friends = 4, len = 8000, front = -6, win = "Push them back",
        what = "Take four crates or more, use what is in them, and break through home. Every crate puts one more of them in your way." },
    points = { name = "STRONGPOINTS", levels = { 2, 3 }, us = 22, friends = 7, len = 8000, front = -8, win = "Push them back", waves = true,
        what = "Take all three trenches. Then they come back for them, attack after attack. Never lose two at once." },
    demo = { name = "DEMOLITION", levels = { 2, 3 }, us = 19, friends = 4, len = 8000, front = -9, win = "Push them back",
        what = "Blow up three of their dumps, ten seconds at each. Every blast brings more of them. Finish whoever is left." },
    escort = { name = "ESCORT", levels = { 2, 3 }, us = 16, friends = 3, len = 8000, front = -7, win = "Push them back",
        what = "A lorry has to get through. It drives while one of yours is beside it. Clear their two roadblocks, and don't let it burn." },
    fallback = { name = "FALLING BACK", levels = { 1, 2, 3 }, us = 17, friends = 6, len = 8000, front = 4, win = "They gain less ground", waves = true, at = 6000,
        what = "You are the last ones out here. Hold halfway until the wounded are away, then bring everybody home." },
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
-- Until 2026-12-29 each crate brought two men behind the depot, and nobody met them (owner: "I captured the 9 supplies and I just run back through the dead
-- enemies and I just leave easily. I mean, what the fuck?"). Now one comes at the depot, and one goes to cut the road home: they stand behind sandbags
-- at `block` once you leave with enough, `block men` and one for every crate. What is in a crate lies there to be used: `inside`, in this order.
W.RAID = { x = 4300, crates = 8, need = 4, reach = 75, take = 2, each = 1, from = 1300, home = 800, xp = 3, leave = 650, block = 2050, men = 2,
    inside = { "frag", "medKit", "panzerFaust", "frag", "molotov", "medKit", "panzerFaust", "frag" },
    { -170, -190 }, { 0, -210 }, { 170, -180 }, { -190, 0 }, { 190, 10 }, { -160, 190 }, { 10, 210 }, { 180, 200 } }
-- how many stand there
function W.blockers(m) return math.floor((W.RAID.men + (m.got or 0)) * (1 + 0.15 * ((tonumber(m.players) or 1) - 1)) + 0.5) end

W.OWN.raid = {
    us = function(m) return m.us .. ", more with every crate" end,
    field = function(m, foes)
        local R = W.RAID
        F.noTraffic()
        F.bare(R.x - 450, R.x + 450)
        for _, dy in ipairs({ -240, 0, 240 }) do createSandBagWall(R.x - 330, 360 + dy) end
        F.bare(R.block - 260, R.block + 260)
        for _, dy in ipairs({ -230, -80, 80, 230 }) do createSandBagWall(R.block + 70, 360 + dy) end -- (empty on your way out; you come back to it from the other side)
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
        F.groups(rest, 2500, R.x - 800)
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
                    if R.inside[m.got] then W.layOut({ R.inside[m.got] }, { by }, m) end
                    send(m, R.each * W.groupSize(m, 1), R.x + R.from, { x = R.x, y = 360 })
                    anounceStuff(m.got < R.need and plural(R.need - m.got, "crate", "crates") .. " to go, and more of them are coming"
                        or m.got == R.need and "That's enough! Get home, or take more"
                        or m.got == #R and "That was the last one. Home!" or m.got .. " crates! More of them on your way home")
                end
            end
        end
        if m.got >= R.need then
            for _, d in ipairs(foes) do if not d.gsBlock then F.free(d) end end
            if m.clock % 6 == 0 and #men > 0 then F.goFor(foes, men[randNbr(#men)], 80) end
            local out, first = 0, 1e9
            for _, d in ipairs(men) do
                first = math.min(first, d.x)
                if d.x > R.home then out = out + 1 end
            end
            -- (not while somebody who never went along stands there: they would come up on top of him)
            if not m.blocked and #men > 0 and first > R.block + 700 then
                local leaving = 0
                for _, d in ipairs(men) do if d.x < R.x - R.leave then leaving = leaving + 1 end end
                if leaving > 0 then
                    m.blocked = W.blockers(m)
                    for k = 1, m.blocked do
                        local d = W.american(m, R.block + ((k - 1) % 2) * -70, 360)
                        F.post(d, R.block - ((k - 1) % 2) * 70, 90 + (k - 0.5) * 540 / m.blocked)
                        d.gsBlock = true
                    end
                    anounceStuff("They have cut the road home, " .. m.blocked .. " of them! Break through!")
                end
            end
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
-- Rebuilt 2026-12-29 (owner: "the strong points, which is like the 3 trenches, is way too short and simple"). Until then: two of three held for 90 s,
-- and every one that was won was over after 136 s, whoever played it. Now 1. take the middle and the right one, both with men in them; whoever is with
-- you moves into each. 2. `attacks` attacks, each said `warn` s before with where it goes: the first at one trench, the others at two, from the
-- top, the bottom or the front. A trench lost can be taken back; two lost for `lost` s, and it is over. 3. The last of them dead: won.
W.POINTS = { wide = 170, garrison = { 0, 0.16, 0.2 }, attacks = { 2, 3, 3, 4, 4, 4 }, warn = 12, rest = 16, most = 75, lost = 60, move = 2,
    names = { "left", "middle", "right" }, { 2300, 360 }, { 3500, 360 }, { 4700, 360 } }

local function wanted(m) -- which trenches this attack goes for, and from where
    local first, two = randNbr(3), m.attack > 1
    if not two then return { first > 1 and first or 2 } end
    local other = first % 3 + 1
    return { math.min(first, other), math.max(first, other) }
end

W.OWN.points = {
    us = function(m) return tostring(m.us) end,
    field = function(m)
        local P = W.POINTS
        F.noTraffic()
        for _, p in ipairs(P) do
            F.bare(p[1] - 300, p[1] + 300)
            createSuperTrench2(p[1])
        end
        m.points, m.taken, m.theirs, m.came, m.attack = { "ours", "theirs", "theirs" }, { true, false, false }, 0, 0, 0
        local i = 0
        for _, d in ipairs(player.deployedTroops) do -- (two of the men beside you stay in the left one, the others come along)
            if d.faction == "allied" and d.gsWarMan and not F.mine(d) and living(d) and i < P.move then
                i = i + 1
                d.gsWarMan, d.gsGuardX, d.gsGuardY = false, P[1][1] - 55, i == 1 and 200 or 520
                d.targetx, d.targety = d.gsGuardX, d.gsGuardY
            end
        end
        for t = 2, 3 do
            local n = math.max(3, math.floor(W.count(m) * P.garrison[t] + 0.5))
            for k = 1, n do
                F.post(W.american(m, P[t][1], 360), P[t][1] + (k % 2 == 0 and 55 or -55), 90 + (k - 0.5) * 540 / n)
                m.came = m.came + 1
            end
        end
        anounceStuff("The left trench is ours. Take the other two!")
    end,
    second = function(m)
        local P, all = W.POINTS, W.count(m)
        local men, ours, foes = sides()
        player.immobility = -240
        if not m.attack then m.attack, m.taken, m.theirs, m.next = 0, { true, true, true }, 0, nil end -- (a battle saved before 2026-12-29)
        local lost = 0
        for i, p in ipairs(P) do
            local us, them = 0, 0
            for _, d in ipairs(ours) do if math.abs(d.x - p[1]) < P.wide then us = us + 1 end end
            for _, d in ipairs(foes) do if math.abs(d.x - p[1]) < P.wide then them = them + 1 end end
            local now = us > 0 and them == 0 and "ours" or them > 0 and us == 0 and "theirs" or m.points[i]
            if now ~= m.points[i] then
                m.points[i] = now
                anounceStuff("The " .. P.names[i] .. " trench is " .. (now == "ours" and "ours!" or "lost!"))
                if now == "ours" and not m.taken[i] then -- (the first time: two of our men stay in it)
                    m.taken[i] = true
                    for k = 1, P.move do
                        W.friend(m.friend, math.max(60, p[1] - 420 - k * 40), 360 + (k == 1 and -120 or 120))
                        local d = player.deployedTroops[#player.deployedTroops]
                        d.gsWarMan, d.gsGuardX, d.gsGuardY = false, p[1] - 55, k == 1 and 200 or 520
                        d.targetx, d.targety = d.gsGuardX, d.gsGuardY
                    end
                end
            end
            if now == "theirs" then lost = lost + 1 end
        end
        if m.clock % 3 == 0 then
            F.backToPosts(ours, true)
            F.backToPosts(foes)
        end
        if m.attack == 0 and not m.next then -- 1. all three
            if lost == 0 then
                m.next = m.clock + P.rest
                for _, d in ipairs(foes) do F.free(d) end
                anounceStuff("All three are ours! They will want them back")
            end
            return
        end

        -- 2. the attacks. m.coming: said, not there yet; m.began: there
        local attacks = P.attacks[m.level] or 3
        m.theirs = lost >= 2 and m.theirs + 1 or math.max(0, m.theirs - 1)
        if lost >= 2 and (m.theirs == 1 or m.theirs % 20 == 0) and m.theirs < P.lost then anounceStuff("They hold " .. lost .. " trenches! " .. P.lost - m.theirs .. " seconds and it's lost") end
        if m.theirs >= P.lost then return W.fail(m, "They have the ground") end
        if m.next and m.clock >= m.next then
            m.next, m.attack = nil, m.attack + 1
            local at = wanted(m)
            m.coming = { at = m.clock + P.warn, to = at, top = randNbr(2) == 1 }
            anounceStuff((m.attack == attacks and "The last attack! " or "") .. "They want the " .. P.names[at[1]] .. (at[2] and " and the " .. P.names[at[2]] or "") .. " trench, from the "
                .. (m.coming.top and "top" or "bottom") .. "! " .. P.warn .. " seconds")
        elseif m.coming and m.clock >= m.coming.at then
            local c = m.coming
            local n = m.attack == attacks and all - m.came or math.floor((all - m.came) / (attacks - m.attack + 1) + 0.5)
            for k = 1, n do
                local i = c.to[(k - 1) % #c.to + 1]
                local x = P[i][1] + 330 + randNbr(260)
                local d = W.american(m, x, c.top and 40 or 680)
                d.gsWant, d.targetx, d.targety = i, x - 60, c.top and 100 + randNbr(140) or 480 + randNbr(140)
            end
            m.came, m.coming, m.began = m.came + n, nil, m.clock
        elseif m.began then
            for _, d in ipairs(foes) do -- (each goes on to his trench, a stretch at a time, and spreads out in it)
                local p = d.gsWant and P[d.gsWant]
                if p and d.pinned == 0 and W.idle(d) and math.abs(d.x - p[1]) > 90 and randNbr(100) <= 35 then
                    d.targetx = math.max(p[1] + randNbr(110) - 55, d.x - 260)
                    if d.x < p[1] then d.targetx = p[1] end
                    d.targety = math.max(50, math.min(670, d.y + randNbr(260) - 130))
                end
            end
            if m.attack < attacks and (#foes <= 1 or m.clock >= m.began + P.most) then
                m.began, m.next = nil, m.clock + P.rest
                anounceStuff(#foes <= 1 and "Beaten back! " .. plural(attacks - m.attack, "attack", "attacks") .. " to come" or "The next ones are on their way!")
            elseif m.attack >= attacks and (#foes <= 5 or m.clock >= m.began + P.most) then -- 3. the last of them are marked, and come to you
                F.finish(m, foes, men, "The ground is ours!")
            end
        end
    end,
}

-- ---------------------------------------------------------------- DEMOLITION
W.DEMO = { set = 10, reach = 80, fuse = 10, guards = 3, later = 0.35, { 2700, 190 }, { 3900, 530 }, { 5100, 200 } }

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
        m.later = F.keepBack(foes, D.later)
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
                    -- (a third of those held back for each blast, to where you go next)
                    local to = p
                    for k, q in ipairs(D) do if not m.dumps[k].fuse and to == p then to = q end end
                    F.party(m, math.ceil((m.later or 0) / (#D - m.blown + 1)), to[1] - 350, { x = to[1] - 150, y = to[2] }, "They heard that!")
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
        if m.blown > 0 and m.clock % 7 == 0 and #men > 0 then F.goFor(foes, men[randNbr(#men)], 60) end
        if m.blown == #D and not W.toCome(m) then
            for _, d in ipairs(foes) do F.free(d) end
            F.finish(m, foes, men, "Nothing is left of their dumps!")
        end
    end,
}

-- ---------------------------------------------------------------- ESCORT
W.ESCORT = { near = 400, to = 6300, speed = 40, health = 900, ambush = { 2700, 4300 }, warn = 7, party = 0.2, at = { 2300, 3700, 5200 },
    -- Two barricades across the road (its 165 s were the lorry's own speed): a man of yours clears one in `clear` s, with no American within `quiet` px
    blocks = { 3400, 4900 }, clear = 10, hands = 110, quiet = 420 }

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
        m.lorry, m.party, m.stands, m.barriers = v.id, 0, 0, {} -- (m.blocks is the Volkssturm's: script_doctrineVolks.lua)
        for i, x in ipairs(E.blocks) do
            m.barriers[i] = { t = 0 }
            for k = 0, 4 do deco(k % 2 == 0 and "ammoCrateLargeClosed" or "barrel1", x + (k % 2) * 25, 270 + k * 45).gsBlockade = i end
        end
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
        local stop -- the barricade it stands before
        for i, b in ipairs(type(m.barriers) == "table" and m.barriers or {}) do
            local x = E.blocks[i]
            if not b.gone then
                local by, watched = nil, false
                for _, d in ipairs(men) do if d.pinned == 0 and far(d, x, 360) < E.hands then by = d end end
                for _, d in ipairs(foes) do
                    if far(d, x, 360) < E.quiet then
                        watched = true
                        if by then d.gsLast, d.flagged = true, math.max(tonumber(d.flagged) or 0, 6) end -- (marked, to be found)
                    end
                end
                if by and watched and m.clock % 5 == 0 then floatyText(by, "Not while they are here!") end
                if by and not watched then
                    b.t = b.t + 1
                    if b.t == 1 then floatyText(by, "Clearing it!") elseif b.t % 3 == 0 and b.t < E.clear then floatyText(by, E.clear - b.t .. "...") end
                    if b.t >= E.clear then
                        b.gone = true
                        for k = #player.deco, 1, -1 do if player.deco[k].gsBlockade == i then table.remove(player.deco, k) end end
                        anounceStuff("The road is clear!")
                    end
                end
            end
            if not b.gone and not stop and v.x >= x - 260 and v.x < x + 100 then stop = i end
        end
        if stop and m.toldBlock ~= stop then
            m.toldBlock = stop
            anounceStuff("A roadblock! Drive them off, then a man clears it in " .. E.clear .. " seconds")
        end
        if stop then
            v.temporaryStop, v.currentSpeed, m.stands = 2, (tonumber(v.currentSpeed) or 0) / 4, 0
        elseif beside then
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
-- Since 2026-12-29 with a stand halfway (91 s until then, the shortest of the twelve; owner: "some of them are way too fucking short"): at `stop` a man
-- of yours has to be there for `stay` s in all, until the wounded are away.
W.FALLBACK = { first = 4, gap = 24, group = 4, behind = 800, home = 900, block = 0.36, at = { 4700, 2200 }, stop = 3300, near = 330, stay = 60 }

W.OWN.fallback = {
    us = function(m) return tostring(m.us) end,
    field = function(m)
        local B = W.FALLBACK
        F.noTraffic()
        F.bare(B.stop - 300, B.stop + 300)
        for _, dy in ipairs({ -250, -90, 90, 250 }) do createSandBagWall(B.stop + 90, 360 + dy) end
        m.stay = 0
        m.came = math.floor(W.count(m) * B.block + 0.5)
        for k = 1, m.came do -- (two groups, one after the other)
            local x = B.at[k % 2 + 1] + randNbr(140)
            F.post(W.american(m, x, 360), x, 110 + ((k * 151) % 500))
        end
        m.next = B.first
        anounceStuff("Back to the sandbags halfway! Our wounded are still there")
    end,
    second = function(m)
        local B, all = W.FALLBACK, W.count(m)
        local men, _, foes = sides()
        player.immobility = -240
        if #men == 0 then return end
        local last, out, there = 0, 0, false
        for _, d in ipairs(men) do
            last = math.max(last, d.x)
            if d.x > B.home then out = out + 1 end
            if math.abs(d.x - B.stop) < B.near then there = true end
        end
        m.stay = m.stay or B.stay -- (a battle saved before 2026-12-29)
        if there and m.stay < B.stay then
            m.stay = m.stay + 1
            if m.stay == 1 then anounceStuff("Hold here for " .. B.stay .. " seconds, until the wounded are away!")
            elseif m.stay == B.stay then anounceStuff("They are away! Everybody home")
            elseif m.stay % 20 == 0 then anounceStuff(B.stay - m.stay .. " seconds more!") end
        end
        if m.came < all and m.clock >= m.next then
            local n = math.min(W.groupSize(m, B.group), all - m.came)
            send(m, n, last + B.behind, { x = last, y = 360 })
            m.came, m.next = m.came + n, m.clock + B.gap
            if m.came == all then anounceStuff("That's all of them") end
        end
        if m.clock % 3 == 0 then F.backToPosts(foes) end
        if m.clock % 5 == 0 then F.goFor(foes, men[randNbr(#men)], 80) end
        if m.stay < B.stay then
            if out == 0 and m.clock % 12 == 0 then anounceStuff("The wounded are still out there! Back to the sandbags") end
            return
        end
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
                local n = math.min(W.groupSize(m, T.group), m.later)
                send(m, n, T.x + T.from, { x = T.x + 250, y = 360 })
                m.later, m.next = m.later - n, m.clock + T.gap
                if m.later == 0 then anounceStuff("The last of them!") end
            end
            if m.clock % 6 == 0 and #men > 0 then F.goFor(foes, men[randNbr(#men)], 80) end
        else F.finish(m, foes, men, "The trench stays ours!") end
    end,
}

-- ---------------------------------------------------------------- the older missions that were too short
-- Breakout: they close the gap in front of you, twice. Command Post: they want it back before it is yours. Paradrop: a second lot comes once the first is
-- dead. Downed Pilot (script_warMissions.lua): they cut the way home. As many as `later` says, out of the card's number.
W.ANSWERS = { breakout = 0.35, command = 0.35, drop = 0.5, gap = { 0.35, 0.65 }, few = 3 }
local fieldBefore = W.setField
function W.setField(m, ...)
    local results = { fieldBefore(m, ...) }
    if m.type == "breakout" or m.type == "command" then
        local foes = {}
        local function atHq(d) -- (a Breakout: whoever stands round an HQ stays there, somebody has to work its radio)
            for _, b in ipairs(m.type == "breakout" and player.buildings or {}) do if b.name == "tent" and b.x > 1500 and math.abs(b.x - d.x) < 600 then return true end end
        end
        local all = 0
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "axis" and living(d) then all = all + 1 if not atHq(d) then foes[#foes + 1] = d end end
        end
        m.later = #foes == 0 and 0 or F.keepBack(foes, math.min(0.7, W.ANSWERS[m.type] * all / #foes))
        m.answers = 0
    end
    return unpack(results)
end
local zoneBefore = W.dropZone -- (a war alone and the co-op both go through it)
function W.dropZone(m, foes, ...)
    m.later = F.keepBack(foes, W.ANSWERS.drop)
    return zoneBefore(m, foes, ...)
end
local dropBefore = W.dropSecond
function W.dropSecond(m, ...)
    if m.coop then W.partySecond(m) end -- (there it is called without W.second)
    if m.air then return dropBefore(m, ...) end
    if W.toCome(m) then
        local left = W.closeIn(m)
        if left <= W.ANSWERS.few and (m.later or 0) > 0 then
            if #(m.parties or {}) == 0 then -- (one lot, and the other once that is nearly dead too)
                m.lots = (m.lots or 0) + 1
                F.party(m, m.lots == 1 and math.ceil(m.later / 2) or m.later, m.zone + (m.lots == 1 and 900 or -900), { x = m.zone, y = 360 },
                    m.lots == 1 and "They are sending more, on the right:" or "And more on the left:")
            end
        end
        if m.clock % 10 == 0 then W.sticks() end
        return false
    end
    return dropBefore(m, ...)
end
local answerBefore = W.second
function W.second(m, ...)
    if m.type == "command" and not m.done and W.toCome(m) and (m.inside or 0) >= 1 then
        m.inside = 0
        if (m.later or 0) > 0 then F.party(m, m.later, m.tent + 420, { x = m.tent, y = 360 }, "The tent is ours, and they want it back:") end
    end
    local results = { answerBefore(m, ...) }
    if m.type == "breakout" and not m.done and (m.later or 0) > 0 then
        local front = 0
        for _, d in ipairs((sides())) do front = math.max(front, d.x) end
        local n = (m.answers or 0) + 1
        if W.ANSWERS.gap[n] and front >= player.endLine * W.ANSWERS.gap[n] then
            m.answers = n
            F.party(m, n == 1 and math.ceil(m.later / 2) or m.later, math.min(player.endLine - 300, front + 800), { x = front + 250, y = 360 }, "They are closing the gap:")
        end
    end
    -- (who came goes on: nobody stands about at the edge)
    if (m.type == "breakout" or m.type == "command") and not m.done and m.clock % 7 == 0 then
        local men, _, foes = sides()
        local came = {} -- (only they: an HQ's men stay at it)
        for _, d in ipairs(foes) do if d.gsAnswer then came[#came + 1] = d end end
        if #men > 0 then F.goFor(came, men[randNbr(#men)], 70) end
    end
    return unpack(results)
end

-- on the ground: a thin ring round each crate still there, and each dump (script_war.lua draws them)
W.rings[#W.rings + 1] = function(m, ring)
    if m.type == "raid" and m.crates then
        for _, c in ipairs(m.crates) do if not c.taken then ring(c.x, c.y, 50) end end
    elseif m.type == "demo" and m.dumps then
        for i, p in ipairs(W.DEMO) do if not m.dumps[i].fuse then ring(p[1], p[2], W.DEMO.reach) end end
    elseif m.type == "escort" and type(m.barriers) == "table" then
        for i, b in ipairs(m.barriers) do if not b.gone then ring(W.ESCORT.blocks[i], 360, W.ESCORT.hands) end end
    end
end

W.mapMarks[#W.mapMarks + 1] = function(m, mark)
    if m.type == "raid" and m.crates then mark(m.got >= W.RAID.need and W.RAID.home or W.RAID.x, m.got >= W.RAID.need and "ours" or "theirs")
    elseif m.type == "points" and type(m.points) == "table" then
        for i, p in ipairs(W.POINTS) do mark(p[1], m.points[i] == "ours" and "ours" or "theirs") end
    elseif m.type == "demo" and m.dumps then
        for i, p in ipairs(W.DEMO) do if not m.dumps[i].gone then mark(p[1], "theirs") end end
    elseif m.type == "escort" and m.lorry then
        local v = F.byId(player.deployedVehicles, m.lorry)
        if v then mark(v.x, "ours") end
        mark(W.ESCORT.to, "ours")
    elseif m.type == "fallback" then mark((tonumber(m.stay) or 0) < W.FALLBACK.stay and W.FALLBACK.stop or W.FALLBACK.home, "ours")
    elseif m.type == "hold" and m.clock then mark(W.TAKEHOLD.x, m.taken and "ours" or "theirs") end
end

return W
