-- =========================================================
-- germanSide: what the Jäger's own 36 steps do (their words and prices: script_doctrineData.lua). script_doctrine.lua holds the rules and calls in here
-- (Doc.hooks), script_doctrineKit.lua what several units share: NOT YET holds fire with K.hush, DISAPPEAR is the Brandenburgers'
-- (script_doctrineBrand.lua), HEDGE plants Classic's (script_build.lua G.plantBushes).
-- In a tree or a hedge: the game's own mark (soldier.inTree), set by his steps.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, Doc, K = G.war, G.doctrine, G.doctrineKit
local H, ACTS, ON_SPOT = Doc.hooks, Doc.ACTS, Doc.ON_SPOT
local mine, squad, standing = Doc.mine, Doc.squad, Doc.standing
local now, apart, up, low = K.now, K.apart, K.up, K.low
local function knows(name) return W.knows(name) end
local function ours() return W.on() and W.unitOf().id == "jager" end

local J = {
    volley = 5, twice = 100, jam = 15,     -- NOT YET: s, %; TRAFFIC JAM: s
    log = 15, trunk = 150,                 -- FELLED TREE: s, px
    cross = 25, angle = 50, moment = 4,    -- CROSSFIRE: %, degrees between two shooters, s
    marked = 10, nose = 400, unseen = 15,  -- FIELD GLASSES: s; GOOD NOSE: px; FIRST SHOT: skill
    that = 15, sure = 3, far = 2,          -- THAT ONE: s; ONE BULLET; LONG SHOT, TREE POST: times the range
    headless = 15, round = 250,            -- HEADLESS: s, px
    packs = 15, dodge = 33, sprint = 10, path = 25, beside = 220, -- LIGHT PACKS: %; SHOOT AND RUN: %; SPRINT: s; PATHFINDERS: %, px
    within = 30, past = 350, quiet = 10,   -- OWN PATHS: s, px behind them, s nobody sees them
    behind = 3,                            -- BEHIND THEM: men
    leaves = 50, dig = 10, holes = 10,     -- BRANCHES: % of cover; FOXHOLES: s, in a mission
    climb = 5, sight = 50, woods = 5,      -- TREE POST: s, %; THE WOODS SHOOT: s
    wait = 20, moved = 60,                 -- WAITING GAME: s; NEVER THERE AGAIN: px
    snare = 110, stuck = 8,                -- SNARES: px, s
    wire = 70, trip = 14,                  -- TRIP WIRE: half its length, how close is on it
}
G.JAGER_STEPS = J
local BADGES = { officer = true, medic = true, gunner = true, sniper = true }

local function inLeaves(d) return (tonumber(d.inTree) or 0) == 1 end
-- how a wrapped function of the game is run with something of a man's changed
local function restored(fn, back, ...)
    local results = { pcall(fn, ...) }
    back()
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- ---------------------------------------------------------------- the men
H.bonus[#H.bonus + 1] = function(d, want, m)
    if not m or not ours() then return end
    local t = now()
    if knows("LIGHT PACKS") then want.moveBonus = want.moveBonus + J.packs end
    if m.sprint and t < m.sprint then want.moveBonus = want.moveBonus + 100 end
    if knows("PATHFINDERS") then want.moveBonus = want.moveBonus + J.path end
    if knows("GOOD SPOT") and not m.loud then want.hidden = true end
    if knows("FIRST SHOT") and (tonumber(d.flagged) or 0) <= 0 then want.skillBonus = want.skillBonus + Doc.asPercent(d, J.unseen) end
    if inLeaves(d) then
        if knows("THROUGH THE LEAVES") then want.hawkEye = 1 end
        if knows("NOTHING THERE") then want.hidden = true end
    end
    if m.post == d.id then
        want.hawkEye, want.detectBonus = 1, want.detectBonus + J.sight
        if knows("NOTHING THERE") then want.hidden = true end
    end
    if knows("NEVER THERE AGAIN") and d.spec == "sniper" and d.gsShotX and math.abs(d.x - d.gsShotX) + math.abs(d.y - d.gsShotY) > J.moved then want.hidden = true end
end

-- a shot: WAITING GAME and ONE BULLET always hit (the game rolls against his skill), LONG SHOT and TREE POST count the way half
local vanillaFiring = weaponFiring
function weaponFiring(i, ...)
    local d = ours() and player.deployedTroops[i]
    local m = d and mine(d) and W.mission()
    if not m then return vanillaFiring(i, ...) end
    local skill, range, shots, t = d.skill, d.weapon.range, tonumber(d.shots) or 0, now()
    local sniper = d.spec == "sniper"
    local bullet = sniper and knows("ONE BULLET") and (m.bullets or 0) < J.sure
    if bullet or knows("WAITING GAME") and t - (tonumber(d.gsFiredAt) or -99) >= J.wait then d.skill = 2000 end
    if sniper and knows("LONG SHOT") or m.post == d.id then d.weapon.range = range * J.far end
    local gun = d.weapon
    local results = { pcall(vanillaFiring, i, ...) }
    d.skill, gun.range = skill, range
    if not results[1] then error(results[2], 0) end
    if (tonumber(d.shots) or 0) > shots then
        d.gsFiredAt, d.gsShotX, d.gsShotY = t, d.x, d.y
        if bullet then m.bullets = (m.bullets or 0) + 1 end
    end
    return unpack(results, 2)
end

-- a hit: CROSSFIRE, THE WOODS SHOOT; at one of yours who runs: SHOOT AND RUN
local vanillaHit = soldierHit
function soldierHit(shooter, target, ...)
    if not (ours() and W.mission()) then return vanillaHit(shooter, target, ...) end
    local d, e = player.deployedTroops[convertedId(shooter)], player.deployedTroops[convertedId(target)]
    if mine(e) and knows("SHOOT AND RUN") and (tonumber(e.moving) or 0) == 1 and randNbr(100) <= J.dodge then return soldierMissed(shooter, target, ...) end
    if not (mine(d) and type(e) == "table" and e.faction == "axis") then return vanillaHit(shooter, target, ...) end
    local bonus, t = tonumber(d.damageBonus) or 0, now()
    if knows("CROSSFIRE") then
        local from = math.deg(math.atan2(d.y - e.y, d.x - e.x))
        local last = e.gsShotFrom
        if last and last.id ~= d.id and t - last.at <= J.moment then
            local off = math.abs((from - last.angle + 180) % 360 - 180)
            if off >= J.angle then d.damageBonus = bonus + J.cross end
        end
        e.gsShotFrom = { id = d.id, angle = from, at = t }
    end
    if knows("THE WOODS SHOOT") and (inLeaves(d) or W.mission().post == d.id) then K.pin(e, J.woods) end
    return restored(vanillaHit, function() d.damageBonus = bonus end, shooter, target, ...)
end

-- BRANCHES: the game's leaves hide, but stop nothing. He stands on ground with cover while the game rolls
local vanillaCover = savedByCover
function savedByCover(d, shooter, ...)
    if not (mine(d) and ours() and inLeaves(d) and knows("BRANCHES")) then return vanillaCover(d, shooter, ...) end
    table.insert(player.groundType, 1, { name = "wood", x = d.x, y = d.y, radius = 30, width = 0, length = 0, cover = J.leaves, incline = 0 })
    return restored(vanillaCover, function() table.remove(player.groundType, 1) end, d, shooter, ...)
end
local vanillaSlow = slowedDown
function slowedDown(d, ...)
    if mine(d) and ours() and knows("DEER PATHS") and not hasBuffByTag("tactical", d) then return false end
    return vanillaSlow(d, ...)
end

-- THAT ONE and BADGES FIRST: the game's mark for one shooter (target.marked = his id, ai.lua ~6976) while he looks for a target
function J.troop(id) if id then for _, d in ipairs(player.deployedTroops) do if d.id == id then return d end end end end
local vanillaSoldierAI = soldierAI
function soldierAI(d, ...)
    local m = mine(d) and ours() and W.mission()
    if not m then return vanillaSoldierAI(d, ...) end
    local e = J.troop(m.thatOne or d.gsBadge)
    if not e or not up(e) then return vanillaSoldierAI(d, ...) end
    local was = e.marked
    e.marked = d.id
    return restored(vanillaSoldierAI, function() if e.marked == d.id then e.marked = was end end, d, ...)
end

-- ---------------------------------------------------------------- a mission begins, and ends
local function woodPicture() -- the felled tree, on the ground like the game's own things (player.deco draws a global picture by its name)
    if rawget(_G, "gsFelledTree") then return true end
    local crown = rawget(_G, "tree6")
    if type(crown) ~= "userdata" or not love.graphics or not love.graphics.newCanvas then return false end
    local g, wide, tall = love.graphics, 130, 330
    local canvas = g.newCanvas(wide, tall)
    g.push("all")
    g.reset()
    g.setCanvas(canvas)
    g.clear(0, 0, 0, 0)
    g.setColor(0, 0, 0, 0.35) g.rectangle("fill", wide / 2 - 5, 104, 24, 222, 6)
    g.setColor(0.05, 0.04, 0.03, 1) g.rectangle("fill", wide / 2 - 11, 96, 22, 226, 6)
    g.setColor(0.36, 0.26, 0.17, 1) g.rectangle("fill", wide / 2 - 8.5, 98, 17, 221, 5)
    g.setColor(0.27, 0.19, 0.12, 1)
    for k = 0, 8 do g.rectangle("fill", wide / 2 - 6 + (k * 5) % 11, 118 + k * 22, 2, 15) end
    g.setColor(0.05, 0.04, 0.03, 1) g.circle("fill", wide / 2, 316, 11)
    g.setColor(0.72, 0.58, 0.4, 1) g.circle("fill", wide / 2, 316, 8.5)
    g.setColor(0.5, 0.38, 0.25, 1) g.circle("line", wide / 2, 316, 5)
    g.setColor(1, 1, 1, 1)
    local w, h = crown:getDimensions()
    local s = 125 / math.max(w, h)
    g.draw(crown, wide / 2, 64, 0.4, s, s, w / 2, h / 2)
    g.pop()
    gsFelledTree = canvas
    return true
end
J.pictures = woodPicture

H.start[#H.start + 1] = function(m)
    if not ours() then return end
    m.volley, m.jam, m.logs, m.thatOne, m.sprint, m.bullets, m.post, m.dug, m.wires, m.wrecks = nil, nil, {}, nil, nil, 0, nil, 0, {}, {}
    for _, d in ipairs(squad()) do d.gsFiredAt, d.gsShotX, d.gsShotY, d.gsBadge = nil, nil, nil, nil end
    for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" then d.gsShotFrom, d.gsMark, d.gsSnared, d[Doc.mark("gsHead")] = nil, nil, nil, nil end end
    m.mined = m.type == "ambush" and knows("MINED ROAD") or nil
    if m.mined then
        for k = 0, 2 do -- (all across the road, and once one has gone off the others are gone; the game's ordinary mine hardly hurts a lorry)
            placeMine(3300, 310 + k * 50, "ATMine2")
            player.mineField[#player.mineField].gsRoad = true
        end
    end
    if knows("BEHIND THEM") then
        local last = 0
        for _, e in ipairs(K.foes()) do last = math.max(last, e.x) end
        local x = last > 0 and math.min(last + 450, 9600) or (W.TYPES[m.type].at or 1500) + 3000 -- (where they come in waves: past the way they come)
        for k = 1, J.behind do
            W.friend("jager", x + randNbr(60), 180 + k * 90)
            local d = player.deployedTroops[#player.deployedTroops]
            d.gsWarMan, d.gsHunter = false, true -- (W.friendsFollow would call him back to the squad)
        end
    end
end
local plainEnd = W.endDay
function W.endDay(war, kind, won, ...)
    if war ~= player.gsWar or not ours() then return plainEnd(war, kind, won, ...) end
    local m, before = W.mission(), war.front
    local results = { plainEnd(war, kind, won, ...) }
    if won and kind == "ambush" and knows("NOT ONE THROUGH") and type(m) == "table" and (tonumber(m.through) or 0) == 0 then war.front = math.max(5, war.front - (before - war.front)) end
    return unpack(results)
end

-- NO HURRY: no day, no ground (but giving a step back still takes its day: Doc.giveBack asks for one too)
local plainWait, plainGive, giving = W.wait, Doc.giveBack, false
function Doc.giveBack(...)
    giving = true
    local results = { pcall(plainGive, ...) }
    giving = false
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end
function W.wait(...)
    if giving or not ours() or not knows("NO HURRY") then return plainWait(...) end
    local war, ground = player.gsWar, W.WAIT
    local day = war.day
    W.WAIT, war.day = 0, day - 1
    local results = { pcall(plainWait, ...) }
    W.WAIT = ground
    if war.day ~= day then war.day = day end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- ---------------------------------------------------------------- once a second
local function stop(v, seconds) v.immobilized = math.max(tonumber(v.immobilized) or 0, seconds) end
local FINDS = { "side_stg44", "side_g43", "side_fg42", "loot_medPack", "loot_medPack", "loot_panzerFaust" }

-- the men who came in behind them: toward the nearest American, a stretch at a time, until one is in reach
local function hunt()
    local foes = K.foes()
    for _, d in ipairs(player.deployedTroops) do
        if d.gsHunter and up(d) and (tonumber(d.pinned) or 0) == 0 and W.idle(d) then
            local e, far = K.nearest(foes, d)
            if e and far > 550 then d.targetx, d.targety = d.x + (e.x > d.x and 1 or -1) * math.min(250, far - 450), low(d.y + (e.y - d.y) * 0.4 + randNbr(80) - 40)
            elseif e then d.targetx, d.targety = d.x, d.y end
        end
    end
end

H.second[#H.second + 1] = function(m)
    if not ours() or type(m.logs) ~= "table" then return end
    local men, foes, t = standing(), K.foes(), now()
    if m.volley and t < m.volley then for _, d in ipairs(men) do K.lift(d, "not yet", { skillBonus = J.twice }) end end
    if knows("PATHFINDERS") then for _, o in ipairs(K.rest("PATHFINDERS")) do if K.nearest(men, o, J.beside) then K.lift(o, "pathfinders", { moveBonus = J.path }) end end end
    if knows("FIELD GLASSES") then
        for _, e in ipairs(foes) do -- (whoever sees him marks him for 15 s)
            local f = tonumber(e.flagged) or 0
            if f > 13 then e.gsMark = t + 15 + J.marked
            elseif e.gsMark and t < e.gsMark and f < 2 then e.flagged = 2 end
        end
    end
    if knows("GOOD NOSE") then
        for _, d in ipairs(men) do
            for _, mine_ in ipairs(player.mineField) do if mine_.faction ~= "allied" and mine_.flagged == 0 and apart(mine_, d) < J.nose then mine_.flagged = 1 end end
            for _, e in ipairs(foes) do
                if apart(e, d) < J.nose then
                    e.flagged = math.max(tonumber(e.flagged) or 0, 3)
                    if hasBuffByTag("stealth", e) or hasBuffByTag("camo", e) then unstealth(e) end
                end
            end
        end
    end
    if m.thatOne then
        local e = J.troop(m.thatOne)
        if not e or t >= m.thatTill or not up(e) then m.thatOne = nil else e.flagged = math.max(tonumber(e.flagged) or 0, 3) end
    end
    local badges = {}
    if knows("BADGES FIRST") then for _, e in ipairs(foes) do if BADGES[e.spec] then badges[#badges + 1] = e end end end
    for _, d in ipairs(men) do
        d.gsBadge = nil
        local best, far = nil, math.max(600, tonumber(d.detectRange) or 0)
        for _, e in ipairs(badges) do if apart(e, d) < far and los2(d, e) then best, far = e, apart(e, d) end end
        if best then
            d.gsBadge = best.id
            if d.targetPointer ~= best.id and d.state ~= "fire" and d.state ~= "proneFire" then d.targetPointer, d.aim = 0, 0 end -- (he looks again)
        end
    end
    if knows("HEADLESS") then
        local mark = Doc.mark("gsHead")
        for _, e in ipairs(player.deployedTroops) do
            if e.faction == "axis" and e.dead == 1 and not e[mark] then
                e[mark] = true
                if BADGES[e.spec] and e.y < 2000 then for _, o in ipairs(foes) do if apart(o, e) < J.round then K.pin(o, J.headless) end end end
            end
        end
    end
    -- vehicles: the convoy, the felled trees, what is left of those you stopped
    if m.mined then
        local n = 0
        for _, o in ipairs(player.mineField) do if o.gsRoad then n = n + 1 end end
        if n < 3 then
            m.mined = nil
            local v = K.nearest(K.vehicles(), { x = 3300, y = 360 }, 260)
            if v then K.wreck(v) end -- (the game rolls a mine's damage: 1 to all of it)
            for i = #player.mineField, 1, -1 do if player.mineField[i].gsRoad then table.remove(player.mineField, i) end end
        end
    end
    local field = K.vehicles()
    if m.type == "ambush" and knows("TRAFFIC JAM") and not m.jam and (m.stopped or 0) > 0 then
        m.jam = true
        for _, v in ipairs(field) do stop(v, J.jam) end
        if #field > 0 then anounceStuff("The road is blocked!") end
    end
    for _, log in ipairs(m.logs) do
        for _, v in ipairs(field) do
            if not log.held[v.id] and math.abs(v.x - log.x) < J.trunk and math.abs(v.y - log.y) < 260 then
                log.held[v.id] = true
                stop(v, J.log)
                floatyText(v, "!")
            end
        end
    end
    if knows("RICH PICKINGS") then
        local there = {}
        for _, v in ipairs(field) do
            local out = v.abandonned == 1 or (tonumber(v.driver) or 0) + (tonumber(v.gunner) or 0) <= 0
            if not out then there[v.id] = { x = v.x, y = v.y } end
        end
        for id, at in pairs(m.wrecks) do
            if not there[id] and at.x > 200 and at.x < 12000 then K.loot(FINDS[randNbr(#FINDS)], at.x + randNbr(60) - 30, low(at.y + (randNbr(2) == 1 and 70 or -70)), 240) end
        end
        m.wrecks = there
    end
    -- the forest
    if knows("FOXHOLES") and m.dug < J.holes then
        for _, d in ipairs(men) do
            if m.dug < J.holes and (tonumber(d.gsStill) or 0) >= J.dig and not underCover(d) and not inLeaves(d) then
                Doc.placed(createShellScrape, d.x, d.y)
                m.dug, d.gsStill = m.dug + 1, 0
                Doc.sound("buildSound")
            end
        end
    end
    if knows("TREE POST") then
        local d
        for _, o in ipairs(men) do if o.id == m.post then d = o end end
        if not d or (tonumber(d.gsStill) or 0) < 1 or not inLeaves(d) then
            m.post = nil
            for _, o in ipairs(men) do
                if not m.post and inLeaves(o) and (tonumber(o.gsStill) or 0) >= J.climb then
                    m.post = o.id
                    floatyText(o, "I'm up!")
                end
            end
        end
    end
    if knows("SNARES") then
        for _, e in ipairs(foes) do
            if not e.gsSnared then
                local near = false
                for _, o in ipairs(player.mineField) do if o.faction == "allied" and apart(o, e) < J.snare then near = true end end
                for _, o in ipairs(m.wires) do if apart(o, e) < J.snare then near = true end end
                for _, o in ipairs(player.forest) do if o.gsPlanted and apart(o, e) < J.snare then near = true end end
                if near then
                    e.gsSnared = true
                    K.pin(e, J.stuck)
                    floatyText(e, "I'm stuck!")
                end
            end
        end
    end
    hunt()
end

-- the trip wires, every frame: a man is over one in a moment
H.frame[#H.frame + 1] = function(m)
    if type(m.wires) ~= "table" or #m.wires == 0 then return end
    for i = #m.wires, 1, -1 do
        local w = m.wires[i]
        for _, e in ipairs(player.deployedTroops) do
            if e.faction == "axis" and up(e) and math.abs(e.x - w.x) < J.trip and math.abs(e.y - w.y) < J.wire then
                table.remove(m.wires, i)
                K.blast(e.x, e.y, "mineExplosion")
                break
            end
        end
    end
end
local vanillaDrawState0 = drawState0
function drawState0(...)
    woodPicture()
    local results = { vanillaDrawState0(...) }
    if type(player) == "table" and player.gameState == 0 then Doc.each(function(m)
        if type(m.wires) ~= "table" or #m.wires == 0 then return end
        local g = love.graphics
        g.push("all") -- (the game has left the picture moved by the camera)
        for _, w in ipairs(m.wires) do
            g.setLineWidth(1.6) g.setColor(0, 0, 0, 0.5) g.line(w.x + 1, w.y - J.wire, w.x + 1, w.y + J.wire)
            g.setLineWidth(1) g.setColor(0.86, 0.86, 0.8, 0.95) g.line(w.x, w.y - J.wire, w.x, w.y + J.wire)
            for _, s in ipairs({ -J.wire, J.wire }) do
                g.setColor(0.08, 0.06, 0.04, 1) g.circle("fill", w.x, w.y + s, 3.6)
                g.setColor(0.5, 0.37, 0.24, 1) g.circle("fill", w.x, w.y + s, 2.4)
            end
        end
        g.pop()
    end) end
    return unpack(results)
end

-- ---------------------------------------------------------------- the actions
ACTS["NOT YET"] = function(_, m)
    K.hush(m, "NOT YET", 400)
    Doc.second(m)
    return true
end
H.again["NOT YET"] = function(m)
    if not (m.hush and m.hush.by == "NOT YET") then return false end
    K.speak(m, "Fire!")
    return true
end
H.tip["NOT YET"] = function(m) return m and m.hush and m.hush.by == "NOT YET" and "nobody fires. Press again, and they do." or nil end
local plainSpeak = K.speak
function K.speak(m, ...) -- (they are on top of them, a rocket, or the press)
    local volley = m.hush and m.hush.by == "NOT YET"
    if volley then
        m.volley = now() + J.volley
        for _, d in ipairs(standing()) do K.lift(d, "not yet", { skillBonus = J.twice }) end -- (from this moment on: buffs count once a second)
    end
    return plainSpeak(m, ...)
end

ACTS["FELLED TREE"] = function(men) return Doc.aim("FELLED TREE", men, "Click where the tree should lie") end
ON_SPOT["FELLED TREE"] = function(x, y, m)
    y = math.max(170, math.min(550, y))
    m.logs[#m.logs + 1] = { x = x, y = y, held = {} }
    player.deco[#player.deco + 1] = { name = "gsFelledTree", x = x, y = y, size = 10, imunity = 1, rotation = 0 }
    for k = -2, 2 do -- (cover on both sides of it, all along)
        player.groundType[#player.groundType + 1] = { name = "wood", x = x, y = y + k * 60, radius = 42, width = 0, length = 0, cover = 45, incline = 0, offSet = 0, noisy = "no", noiseRange = 0,
            slowy = "no", parts = "no", smoke = "no", water = "no", midpoint = 0, cheeseID = randNbr(9999999999) }
    end
    Doc.sound("bushMove1")
end
ACTS["THAT ONE"] = function(men) return Doc.aim("THAT ONE", men, "Click the American") end
ON_SPOT["THAT ONE"] = function(x, y, m)
    local seen = {}
    for _, e in ipairs(K.foes()) do if (tonumber(e.flagged) or 0) > 0 then seen[#seen + 1] = e end end
    local e = K.nearest(seen, { x = x, y = y }, 80)
    if not e then
        Doc.sound("poop")
        anounceStuff("Nobody stands there")
        return false
    end
    m.thatOne, m.thatTill = e.id, now() + J.that
    for _, d in ipairs(standing()) do if d.targetPointer ~= e.id then d.targetPointer, d.aim = 0, 0 end end
    floatyText(e, "!")
    Doc.sound("callAccepted")
end
ACTS["SPRINT"] = function(men, m)
    m.sprint = now() + J.sprint
    for _, d in ipairs(men) do if d.pinned ~= 0 then d.pinned, d.state, d.stateTimer, d.actionTimer = 0, "idle", 0, 0.2 end end
    Doc.second(m)
    return true
end
ACTS["OWN PATHS"] = function(men, m)
    if m.clock > J.within then return false, "Too late, they are in it" end
    local x, y = K.middle(men)
    local first
    for _, e in ipairs(K.foes()) do if e.x > x + 200 and (not first or e.x < first) then first = e.x end end
    if not first or W.TYPES[m.type].at then return false, "Nobody stands in your way" end
    local past, nextOne = first, nil
    for _, e in ipairs(K.foes()) do if e.x < first + 500 then past = math.max(past, e.x) end end
    for _, e in ipairs(K.foes()) do if e.x > first + 500 and (not nextOne or e.x < nextOne) then nextOne = e.x end end
    local to = past + J.past
    if nextOne then to = math.min(to, math.max(past + 150, nextOne - 450)) end
    for i, d in ipairs(men) do W.stand(d, to + (i % 2) * 40, low(y > 360 and 640 - i * 45 or 80 + i * 45)) end
    m.unseen = now() + J.quiet
    player.masterScreenx, player.screenx = math.max(0, to - 640), math.max(0, to - 640)
    Doc.second(m)
    return true
end
ACTS["HEDGE"] = function(men) return Doc.aim("HEDGE", men, "Click where the hedge should grow") end
ON_SPOT["HEDGE"] = function(x, y) G.plantBushes(x, y) end
ACTS["TRIP WIRE"] = function(men) return Doc.aim("TRIP WIRE", men, "Click where the wires should be") end
ON_SPOT["TRIP WIRE"] = function(x, y, m)
    y = math.max(220, math.min(500, y))
    for k = -1, 1 do m.wires[#m.wires + 1] = { x = x + k * 14, y = y + k * (J.wire * 2 + 6) } end
    Doc.sound("mineDrop")
end

return J
