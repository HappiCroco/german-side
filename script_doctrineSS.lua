-- =========================================================
-- germanSide: what the SS's own 36 steps do (their words and prices: script_doctrineData.lua). script_doctrine.lua holds the rules and calls in here
-- (Doc.hooks), script_doctrineKit.lua what several units share: the tape, charges, grenades, pins, who takes an HQ.
-- A line elsewhere: QUICK HANDS in script_war.lua, THEIR TELEPHONE and OPEN LINE in script_hqCalls.lua.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, Doc, K = G.war, G.doctrine, G.doctrineKit
local H, ACTS, ON_SPOT = Doc.hooks, Doc.ACTS, Doc.ON_SPOT
local mine, squad, standing = Doc.mine, Doc.squad, Doc.standing
local now, apart, up, low = K.now, K.apart, K.up, K.low
local function knows(name) return W.knows(name) end
local function ours() return W.on() and W.unitOf().id == "ss" end

local S = {
    cover = 10, storm = 15, gap = 20, first = 30, -- COVER ME, STORM THE TENT, THROUGH THE GAP, FIRST ONE IN: s
    skill = 15, gun = 10,           -- TRENCH FIGHTERS; MG 42: combat skill
    tough = 20, stop = 20, man = 20, -- TOUGH: health; HARD TO STOP, LAST MAN (each one down; 10 changed nothing: plans/doctrine.md): % less damage
    beside = 140, wall = 33, tent = 50, two = 33, -- STEEL WALL: px, %; NOBODY LEAVES and NUMBER TWO: %
    counter = 20, up = 3, stay = 15, down = 4, -- COUNTERATTACK, UP AGAIN, STAY DOWN! (and how long each lies): s
    shells = 14, ring = { 235, 430 }, -- ON OUR HEADS: how many, px from the tent (a shell knocks a tent down from under 200)
    veteran = 50, rockets = { 2, 4 }, slit = { 40, 100 }, -- SIX AGAIN: experience; PANZERSCHRECK; KNOCK KNOCK: damage, from .. to
    nest = 10, nests = 2, hunt = 30, bandolier = 75,  -- MG NEST: s in one place, walls in a mission; TANK HUNTERS: s; NUMBER TWO: px
}
G.SS_STEPS = S

H.health[#H.health + 1] = function() return knows("TOUGH") and S.tough or 0 end

-- ---------------------------------------------------------------- the men
H.bonus[#H.bonus + 1] = function(d, want, m)
    if not m or not ours() then return end
    if knows("TRENCH FIGHTERS") and K.inTrench(d) then want.skillBonus = want.skillBonus + Doc.asPercent(d, S.skill) end
    if m.firstIn and now() < m.firstIn then
        want.pinResist, want.bulkBonus, want.burstBonus = 100, want.bulkBonus + 50, want.burstBonus + 50
    end
    if m.gapRun and now() < m.gapRun then want.moveBonus = want.moveBonus + 33 end
    if m.counter and now() < m.counter then want.pinResist, want.damageResist = 100, want.damageResist + 50 end
    if knows("HARD TO STOP") then want.damageResist = want.damageResist + S.stop end
    if knows("LAST MAN") then want.damageResist = want.damageResist + S.man * math.max(0, 6 - #standing()) end
    if knows("NOBODY LEAVES") and inHQTent(d) then want.damageResist = want.damageResist + S.tent end
    if knows("STEEL WALL") then
        for _, v in ipairs(K.vehicles("allied")) do
            if K.isTank(v) and apart(v, d) < S.beside then want.damageResist = want.damageResist + S.wall break end
        end
    end
    if d.spec ~= "gunner" then return end
    if knows("MG 42") and d.weapon.tag == "mg42" then want.skillBonus = want.skillBonus + Doc.asPercent(d, S.gun) end
    if knows("NEW BELT") then want.burstBonus = want.burstBonus + 100 end
    if knows("NUMBER TWO") and K.nearest(standing(), d, S.bandolier) then want.damageResist = want.damageResist + S.two end
end

-- the one who shoots: STAY DOWN! and HAMMER (the game rolls his target's morale after a miss; a gunner's is rolled a second time)
local vanillaMissed = soldierMissed
function soldierMissed(shooter, target, ...)
    local results = { vanillaMissed(shooter, target, ...) }
    local m = ours() and W.mission()
    if not m then return unpack(results) end
    local d, foe = player.deployedTroops[convertedId(shooter)], player.deployedTroops[convertedId(target)]
    if mine(d) and foe and foe.faction == "axis" and up(foe) then
        if m.stayDown and now() < m.stayDown then K.pin(foe, S.down)
        elseif d.spec == "gunner" and knows("HAMMER") and foe.pinned == 0 and randNbr(100) > (tonumber(foe.pinResist) or 0) and randNbr(100) > (tonumber(foe.morale) or 100) then
            K.pin(foe, 1)
        end
    end
    return unpack(results)
end
local vanillaHit = soldierHit
function soldierHit(shooter, target, ...)
    local results = { vanillaHit(shooter, target, ...) }
    local m = ours() and W.mission()
    if m and m.stayDown and now() < m.stayDown then
        local d, foe = player.deployedTroops[convertedId(shooter)], player.deployedTroops[convertedId(target)]
        if mine(d) and foe and foe.faction == "axis" and up(foe) then K.pin(foe, S.down) end
    end
    return unpack(results)
end

-- THROUGH THE GAP: the game asks for health above 0 under every mine (mineCheck), so for that question yours have none
local vanillaMines = mineCheck
function mineCheck(...)
    local m = ours() and W.mission()
    if not (m and m.gapRun and now() < m.gapRun) then return vanillaMines(...) end
    local men, health = squad(), {}
    for i, d in ipairs(men) do health[i], d.health = d.health, 0 end
    local results = { pcall(vanillaMines, ...) }
    for i, d in ipairs(men) do d.health = health[i] end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- rockets: KNOCK KNOCK (through the wall of a house or a bunker), TWO ROCKETS MORE (one of the Panzerschreck's wrecks a tank)
local function byMine(who) -- the game passes on who fired: the man, or his number
    for _, d in ipairs(squad()) do if type(who) == "table" and (who == d or who.id == d.id) then return true end end
    return false
end
local function knock(x, y)
    local b = K.buildingAt(x, y, 45)
    if not b then return end
    for _, d in ipairs(K.americansIn(b)) do
        d.health = d.health - S.slit[1] - randNbr(S.slit[2] - S.slit[1])
        K.pin(d, 5)
        if d.health <= 0 then K.kill(d) end
    end
end
local vanillaShrek = shrekHit
function shrekHit(x, y, turn, who, ...)
    if not ours() or not byMine(who) then return vanillaShrek(x, y, turn, who, ...) end
    if knows("KNOCK KNOCK") then knock(x, y) end
    if knows("TWO ROCKETS MORE") then return K.wrecking(vanillaShrek, x, y, turn, who, ...) end
    return vanillaShrek(x, y, turn, who, ...)
end
local vanillaFaust = bazookaHit
function bazookaHit(x, y, turn, who, ...)
    if ours() and knows("KNOCK KNOCK") and byMine(who) then knock(x, y) end
    return vanillaFaust(x, y, turn, who, ...)
end

-- ---------------------------------------------------------------- a mission begins
local function guards(list) -- the Americans round their HQ
    local near = {}
    for _, d in ipairs(K.foes()) do for _, t in ipairs(list) do if math.abs(d.x - t.x) < 600 then near[#near + 1] = d break end end end
    return near
end
H.start[#H.start + 1] = function(m)
    if not ours() then return end
    m.firstIn, m.gapRun, m.counter, m.nests, m.mine = nil, nil, nil, 0, {}
    for _, d in ipairs(squad()) do d.gsPinned = nil end
    if player.gsWar.veteran then -- SIX AGAIN (put down when the last mission was won)
        player.gsWar.veteran = nil
        for _, d in ipairs(squad()) do
            if d.gsNew then
                Doc.school(d, S.veteran)
                anounceStuff((d.name or "A veteran") .. " joins you. He has been through all of it")
                break
            end
        end
    end
    if knows("PATROL REPORT") then K.tape(m) end
    if knows("MARKED TENT") then for _, d in ipairs(guards(K.tents())) do d.flagged = 900 end end
    local more = knows("TWO ROCKETS MORE")
    if knows("PANZERSCHRECK") or more then
        local takes
        for _, d in ipairs(standing()) do if (tonumber(d.shrek) or 0) > 0 then takes = d end end
        takes = takes or K.hand(standing())
        if takes then takes.shrek, takes.shrekShot, takes.shrekAmmo = 1, 1, S.rockets[more and 2 or 1] - 1 end
    end
end

-- an HQ taken
K.onTent[#K.onTent + 1] = function(m, man)
    if not ours() then return end
    local t = K.nearest(K.tents(), man) or man
    if knows("FULL CRATES") then
        local guns = { "stg44", "g43", "fg42", "mp40" }
        local first = randNbr(#guns)
        for k, name in ipairs({ "loot_medPack", "loot_medPack", "side_" .. guns[first], "side_" .. guns[first % #guns + 1] }) do
            K.loot(name, t.x - 60 + k * 26, t.y + (k % 2 == 0 and 22 or -22))
        end
        anounceStuff("Their crates are full!")
    end
    if knows("NEW OWNERS") then
        for k = 1, 4 do
            W.friend("ss", t.x + (k % 2 == 0 and 110 or -60), low(t.y + (k - 2.5) * 55))
            player.deployedTroops[#player.deployedTroops].gsWarMan = false -- (they stay: W.friendsFollow leaves them alone)
        end
        anounceStuff("Four more of us hold the HQ")
    end
end

-- a mission is over: one of the dead comes back as a veteran, if it was won (the game makes his place's new man when the next one begins)
local plainEnd = W.endDay
function W.endDay(war, kind, won, ...)
    if won and war == player.gsWar and knows("SIX AGAIN") then
        for _, d in ipairs(Doc.six()) do if (tonumber(d.health) or 0) <= 0 then war.veteran = true end end
    end
    return plainEnd(war, kind, won, ...)
end

-- ---------------------------------------------------------------- once a second
H.second[#H.second + 1] = function(m)
    if not ours() or type(m.mine) ~= "table" then return end
    for _, d in ipairs(squad()) do
        if knows("UP AGAIN") then
            if (tonumber(d.pinned) or 0) == 0 or not up(d) then d.gsPinned = nil
            elseif not d.gsPinned then d.gsPinned = now()
            elseif now() - d.gsPinned >= S.up then d.gsPinned, d.pinned, d.state, d.stateTimer, d.actionTimer = nil, 0, "idle", 0, 0.2 end
        end
        if d.spec == "gunner" and up(d) then
            if knows("MG 42") and d.weapon.tag ~= "mg42" and (d.primarySwap or "") == "" and d.state ~= "fire" and d.state ~= "proneFire" then weaponCreator(d.weapon, "mg42") end
            if knows("MG NEST") and m.nests < S.nests and (tonumber(d.gsStill) or 0) >= S.nest and not underCover(d) then
                m.nests = m.nests + 1
                Doc.placed(createSandBagWall, d.x + 25, low(d.y)) -- (its cover lies 10 to 40 px in front of it and behind it)
                Doc.sound("buildSound")
                floatyText(d, "Sandbags!")
            end
        end
    end
    if knows("FIRST ONE IN") and not m.firstIn then
        for _, d in ipairs(standing()) do
            if not m.firstIn and (inHQTent(d) or m.type == "bunker" and d.x > (m.line or 5000) - 150 and K.inTrench(d)) then
                m.firstIn = now() + S.first
                anounceStuff((d.name or "One of us") .. " is in! Follow him!")
            end
        end
    end
    if knows("TURNED ROUND") then
        for _, b in ipairs(K.bunkers()) do
            local in_ = false
            for _, d in ipairs(standing()) do if K.inside(b, d) then in_ = true end end
            if in_ and not m.mine[tostring(b.cheeseID)] and #K.americansIn(b) == 0 then
                m.mine[tostring(b.cheeseID)] = true
                K.crew("ss", b)
                anounceStuff("The bunker is ours!")
            end
        end
    end
    if knows("WIRE TAP") and K.manInTent() then
        for _, d in ipairs(K.foes()) do
            d.flagged = math.max(tonumber(d.flagged) or 0, 5)
            if hasBuffByTag("stealth", d) or hasBuffByTag("camo", d) then unstealth(d) end
        end
    end
    if m.tankHunt and now() < m.tankHunt then for _, v in ipairs(K.vehicles()) do v.flagged = math.max(tonumber(v.flagged) or 0, 5) end end
end

-- ---------------------------------------------------------------- the actions
ACTS["COVER ME"] = function(men) return Doc.aim("COVER ME", men, "Click the bunker or house") end
ON_SPOT["COVER ME"] = function(x, y)
    local b = K.buildingAt(x, y, 45)
    local list = b and K.americansIn(b) or {}
    if #list == 0 then
        Doc.sound("poop")
        anounceStuff(b and "Nobody is in there" or "No bunker or house there")
        return false
    end
    for _, d in ipairs(list) do K.pin(d, S.cover) end
    Doc.sound("buffSound")
    anounceStuff("COVER ME!")
end
ACTS["FLAMETHROWER"] = function(men)
    local man = K.hand(men)
    buffer(man, "flamer")
    floatyText(man, "Flamethrower!")
    return true
end
ACTS["THROUGH THE GAP"] = function(_, m)
    m.gapRun = now() + S.gap
    return true
end
ACTS["STORM THE TENT"] = function()
    local tents = K.tents()
    if #tents == 0 then return false, "There is no HQ here" end
    local list = guards(tents)
    if #list == 0 then return false, "Nobody guards it" end
    for _, d in ipairs(list) do K.pin(d, S.storm) end
    return true
end
ACTS["ON OUR HEADS"] = function(_, m)
    local man = K.manInTent()
    local t = man and K.nearest(K.tents(), man)
    if not t then return false, "Put a man in an HQ first" end
    for i = 1, S.shells do
        local a, r = i * 2 * math.pi / S.shells + randNbr(30) / 100, S.ring[1] + randNbr(S.ring[2] - S.ring[1])
        local x, y = t.x + math.cos(a) * r, t.y + math.sin(a) * r
        if y < 15 or y > 705 then x, y = t.x + (math.cos(a) < 0 and -1 or 1) * r, y < 15 and 40 + randNbr(60) or 620 + randNbr(60) end
        player.delayedAction[#player.delayedAction + 1] = { action = "createExplosion", timer = 4 + randNbr(60) / 10, arg1 = "artyExplosion", arg2 = x, arg3 = y, arg4 = 0, arg5 = 0 }
    end
    Doc.sound("callAccepted")
    return true
end
ACTS["STAY DOWN!"] = function(_, m)
    m.stayDown = now() + S.stay
    return true
end
ACTS["COUNTERATTACK"] = function(men, m)
    m.counter = now() + S.counter
    for _, d in ipairs(men) do if d.pinned ~= 0 then d.pinned, d.state, d.stateTimer, d.actionTimer = 0, "idle", 0, 0.2 end end
    Doc.second(m)
    return true
end
K.volley("GRENADES FIRST")
ACTS["TANK HUNTERS"] = function(_, m)
    if #K.vehicles() == 0 then return false, "No American vehicle is here" end
    m.tankHunt = now() + S.hunt
    Doc.second(m)
    return true
end

return S
