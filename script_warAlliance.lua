-- =========================================================
-- germanSide: UNEASY ALLIANCE (owner, 2026-12-23: the campaign "is a massive what if", a war that can go on into 1946,
-- so "there could be some moments where you have to make an easy alliance to maintain your interests of that faction ...
-- you kind of ally with the US soldiers to engage against the SS. SS and Brandenburg is going to be the main enemies")
--   alliance  every unit but those two: hold a manor with a few Americans and their Sherman against the SS or the
--             Brandenburgers. The Americans keep to their side until the first attack is beaten off, then come over.
--   turncoat  the SS and the Brandenburgers: the same house from the other side, held by Wehrmacht and Americans.
-- Only in a war that has gone on: from day ALLIANCE.day, by chance, and not again for ALLIANCE.rest days.
-- The game's sides stay two: enemies are "axis", friends "allied". Who looks, shoots and sounds like what goes by marks:
-- soldier.gsRogue / gsYank, vehicle.gsReal (script_costume.lua, script_weapons.lua, script_vehicleLooks.lua), G.germanEnemies
-- (script_voices.lua).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war

W.ALLIANCE = { day = 12, chance = 25, rest = 10, house = 2500, first = 25, gap = 60, waves = 4, from = 5400, patience = 130,
    lateChance = 40, lateRest = 6, betray = 35, friends = 6 } -- (from LATE on: more often, and they may turn on you)
local FOE = { ss = "SS", brand = "Brandenburgers" }
-- whom a unit falls out with, and why it would rather stand beside the Americans (owner, 2026-12-24: "i liked how each group
-- had a reason", and "written more humanly": as one of the men would tell it)
local WHY = {
    -- (things that happened, or could have: Castle Itter and Operation Cowboy, where both armies fought the SS together, and
    -- Brettheim; many Brandenburgers went over to Skorzeny's SS commandos in 1944, who wore American uniforms that winter)
    wehr = { "ss", "The SS are hanging our men as deserters. Some of them had only lost their unit. We've had enough, and the Americans will help. Hold the manor." },
    volks = { "ss", "Our farmers took the guns off some Hitler Youth boys. The SS hanged the mayor for it, and they're coming back. Hold the manor with the Americans." },
    vg = { "ss", "We wanted to give up the town before it got shelled flat. The SS shot our officer for asking. The Americans are with us now. Hold the manor." },
    jager = { "brand", "Skorzeny's Brandenburgers are in these woods in American coats, shooting at both sides. The Americans want them as much as we do. Hold the manor." },
    feld = { "ss", "The SS shot the prisoners we were guarding. Some of them were Americans. We won't cover for that. Hold the manor with the Americans." },
    fj = { "brand", "Skorzeny's Brandenburgers want to blow the bridge while our wounded are still on the other side. The Americans need that bridge too. Hold the manor." },
    luft = { "ss", "This manor is a field hospital, full of German and American wounded. The SS want to throw them out and use it as a bunker. Don't let them in." },
}
-- and once the war has outlived its reasons (from LATE on), it is about lining one's pockets: any unit, any of these
local LATE = 50 -- the war's day
local POCKETS = {
    { "ss", "The SS robbed the bank in town, and we have their truck. They want it back. The Americans will let us keep a share. Hold the manor." },
    { "ss", "There's a stud farm behind this manor. The SS would rather shoot the horses than leave them. The Americans promised to look after them. Hold the manor." },
    { "brand", "Skorzeny's Brandenburgers are out of fuel, and they kill drivers on both sides to get it. There's fuel here. Hold the manor with the Americans." },
    { "ss", "The village keeps its winter food here. The SS want to burn it so the Americans can't have it. If they do, the village will starve. Hold the manor." },
    { "brand", "Skorzeny's Brandenburgers robbed our pay truck in American uniforms. The Americans got the blame, and they didn't like it. Hold the manor." },
    { "ss", "The SS shoot anyone who tries to surrender. We're tired of this war, and so are the Americans. Hold the manor until the SS give up." },
}
local YANKS = { "Sgt. Kowalski", "Cpl. Harris", "Pfc. Rossi", "Pvt. Walker", "Pvt. O'Brien", "Pvt. Baker" }

W.TYPES.alliance = { name = "UNEASY ALLIANCE", levels = { 3 }, us = 20, friends = 0, len = 9000, front = -10, at = W.ALLIANCE.house, waves = true,
    noLine = true, win = "The Americans hold back", with = "5 Americans, 1 Sherman", withLong = "5 Americans and their Sherman. They don't trust you yet",
    what = WHY.wehr[2] }
W.TYPES.turncoat = { name = "TURNCOATS", levels = { 3 }, us = 16, friends = 4, own = true, len = 9000, front = -10, noLine = true, win = "The Americans hold back",
    what = "Some of the Wehrmacht have had enough of the war, and now they share a manor with the Americans. Traitors, all of them. Take the house." }

local function reason(m) return POCKETS[m.why or 0] or WHY[player.gsUnit or "wehr"] or WHY.wehr end
local function foeKind(m) return reason(m)[1] end
function W.words(m) -- the card's and the briefing's text
    if m.type == "alliance" then return reason(m)[2] end
    return W.TYPES[m.type].what
end

local function living(d) return d.dead ~= 1 and (d.health or 0) > 10 end

-- an enemy becomes the German he is
function W.rogue(d, kind)
    local unit, level = W.UNIT[kind], W.LEVELS[3]
    local skill, health = W.years()
    d.tag, d.gsRogue, d.gsWarMan, d.gsEliteKit, d.modularVariant = "axis", kind, true, nil, nil
    d.name = kind == "ss" and "Waffen-SS" or kind == "brand" and "Brandenburger" or "Wehrmacht deserter"
    d.maxHealth = level.health + (kind == "ss" and 25 or 0) + health
    d.health, d.skill = d.maxHealth, level.skill + (kind == "brand" and 6 or 0) + skill
    local guns = unit.change and unit.change.guns or { "k98", "k98", "g43", "mp40" }
    weaponCreator(d.weapon, guns[randNbr(#guns)])
    return d
end

local function attacker(kind, x, y)
    spawnAxisTroops(x, math.max(40, math.min(680, y)), "frontal")
    return W.rogue(player.deployedTroops[#player.deployedTroops], kind)
end

local function yank(i, x, y)
    W.friend("wehr", x, y)
    local d = player.deployedTroops[#player.deployedTroops]
    d.gsYank, d.gsGroup, d.gsWarMan, d.name = true, nil, false, YANKS[i]
    weaponCreator(d.weapon, i == 1 and "tommy" or i == 2 and "bar" or "m1")
    return d
end

-- a machine that is what it is: spawned past our own conversion, drawn as itself
local function real(spawn, x, y)
    G.realVehicles = true
    local ok, err = pcall(spawn)
    G.realVehicles = nil
    if not ok then print("[germanSide] alliance: " .. tostring(err)) return nil end
    local v = player.deployedVehicles[#player.deployedVehicles]
    v.gsReal, v.x, v.y, v.targetx, v.targety, v.operationalTimer = true, x, y, x, y, 2000
    return v
end

-- The crew that leaves such a machine is what it is too (a player's report, 2026-12-28): the friendly Sherman's men are the
-- game's grunts, which are dressed and armed as your Volksgrenadiers; the Panther's its crewmen, dressed as Americans.
local vanillaAbandonDecision = abandonDecision
function abandonDecision(target, ...)
    local troops = type(player) == "table" and player.deployedTroops
    local before = type(troops) == "table" and #troops or 0
    local results = { vanillaAbandonDecision(target, ...) }
    local m = type(target) == "table" and target.gsReal and W.mission()
    if m and m.type == "alliance" then
        for i = before + 1, #troops do
            local d = troops[i]
            if d.faction == "allied" then d.gsYank, d.gsWarMan = true, m.trust or false
            else W.rogue(d, foeKind(m)) end
        end
    end
    return unpack(results)
end

local function manor(x)
    W.clear(x - 600, x + 600)
    for _, b in ipairs(G.HOUSES or {}) do
        if b.id == "manor" then
            local ok, err = pcall(G.makeGameBuilding, b, x, 335)
            if not ok then print("[germanSide] no manor: " .. tostring(err)) end
        end
    end
    player.gsManors = nil -- (Classic's staff HQ: not here)
end

-- ---------------------------------------------------------------- beside the Americans
W.OWN.alliance = {
    who = function(m) return FOE[foeKind(m)]:upper() end,
    foe = function(m) return FOE[foeKind(m)] end,
    us = function(m) return m.us .. (foeKind(m) == "ss" and ", 1 Panther" or ", 1 Puma") end,
    field = function(m)
        local A = W.ALLIANCE
        manor(A.house)
        for i = 1, 6 do
            local d = player.deployedTroops[i]
            if living(d) then W.stand(d, A.house + 40, 90 + i * 75) end
        end
        m.yanks, m.waves, m.out = {}, 0, 0
        for i = 1, 5 do m.yanks[i] = yank(i, A.house - 750 + (i % 2) * 60, 100 + i * 90).id end
        local tank = real(spawnSherman, A.house - 900, 360)
        m.sherman = tank and tank.id
        anounceStuff("The Americans keep to their side. They are watching you")
    end,
    second = function(m)
        local A, kind = W.ALLIANCE, foeKind(m)
        local left = 0
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "axis" and living(d) then
                if not d.gsRogue and not m.betrayed then W.rogue(d, kind) end -- (whoever the game sends by itself)
                left = left + 1
            end
        end
        -- the attacks: the next one comes on its hour, or sooner when the last is beaten
        local due = m.waves == 0 and m.clock >= A.first or m.waves > 0 and (m.clock >= m.last + A.gap or left == 0 and m.clock >= m.last + 25)
        if m.waves < A.waves and due then
            m.waves, m.last = m.waves + 1, m.clock
            local all = W.count(m)
            local men = math.floor(all * m.waves / A.waves) - math.floor(all * (m.waves - 1) / A.waves)
            for k = 1, men do attacker(kind, A.from + randNbr(180), 90 + (k * 137) % 540) end
            if m.waves == A.waves then
                real(kind == "ss" and spawnPanther or spawnPuma, A.from + 300, 200 + randNbr(300))
                anounceStuff(kind == "ss" and "The last attack, and they have a Panther!" or "The last attack, and they have a Puma!")
            else
                anounceStuff("The " .. FOE[kind] .. " are attacking!")
            end
        end
        -- the Americans make up their minds
        if not m.trust and (m.waves >= 1 and left == 0 and m.clock > m.last + 5 or m.clock >= A.patience) then
            m.trust = true
            anounceStuff("The Americans are coming over to you!")
            for _, d in ipairs(player.deployedTroops) do if d.gsYank then d.gsWarMan = true end end
        end
        if not m.trust then
            for _, d in ipairs(player.deployedTroops) do
                if d.gsYank and (d.targetx or 0) > A.house - 600 then d.targetx = A.house - 720 end
            end
            for _, v in ipairs(player.deployedVehicles) do
                if v.id == m.sherman and (v.targetx or 0) > A.house - 700 then v.targetx = math.min(v.x, A.house - 750) end
            end
        end
        player.immobility = -240 -- (standing still is the order)
        if m.clock % 8 == 0 then W.chase({ x = A.house, y = 360 }, 55) end
        if m.waves >= A.waves and left == 0 then
            if m.betray == nil then
                m.betray = player.gsWar.day >= LATE and randNbr(100) <= A.betray
                if m.betray then return W.betray(m) end
            end
            anounceStuff(m.betrayed and "So much for that alliance" or "It's over. The Americans salute, and go their way")
            W.win(m)
        end
    end,
}

-- (owner, 2026-12-23: "all of this backstabbing") The common enemy is beaten and the Americans want it all: their tank
-- drives off, the men beside you open fire, and more of theirs come.
function W.betray(m)
    m.betrayed = true
    for _, d in ipairs(player.deployedTroops) do
        if d.gsYank and living(d) then
            d.faction, d.tag, d.gsYank, d.gsWarMan, d.playerControlled = "axis", "axis", nil, false, 0
            d.targetx, d.targety = d.x, d.y
            W.harden(d, W.LEVELS[m.level])
        end
    end
    for _, v in ipairs(player.deployedVehicles) do if v.id == m.sherman then v.operationalTimer, v.outMsg = 0, 1 end end -- (outMsg: no word from the game over ours)
    for k = 1, W.ALLIANCE.friends do
        spawnAxisTroops(W.ALLIANCE.from - 900 + randNbr(150), 80 + k * 80, "frontal")
        W.harden(player.deployedTroops[#player.deployedTroops], W.LEVELS[m.level])
    end
    anounceStuff("The Americans want it all for themselves. They're turning on you!")
end

-- ---------------------------------------------------------------- against both
W.OWN.turncoat = {
    who = function() return "ENEMIES" end,
    foe = function() return "Wehrmacht and U.S. infantry" end,
    us = function(m) return m.us .. ", half German, 1 Sherman" end,
    field = function(m, foes)
        m.house, m.inside = 5200, 0
        manor(m.house)
        for i, d in ipairs(foes) do
            if i % 2 == 0 then W.rogue(d, "wehr") end
            if i <= 3 then W.stand(d, 3300 + randNbr(150), 160 + i * 110)
            else W.stand(d, m.house - 180 + randNbr(300), 80 + (i * 97) % 540) end
        end
        local v = real(spawnPanzer, m.house + 500, 360)
        if v then v.gsReal = nil end -- (theirs: drawn as a Sherman like all of them)
        anounceStuff("Take the manor!")
    end,
    second = function(m)
        local guards, inside = 0, false
        for _, d in ipairs(player.deployedTroops) do
            if living(d) then
                if d.faction == "axis" and math.abs(d.x - m.house) < 550 then guards = guards + 1
                elseif d.faction == "allied" and d.playerControlled == 1 and math.abs(d.x - m.house) < 260 then inside = true end
            end
        end
        m.inside = inside and guards == 0 and m.inside + 1 or 0
        if m.inside == 1 then anounceStuff("Hold the house!") end
        if m.inside >= 10 then
            anounceStuff("The manor is ours, and so are the traitors!")
            W.win(m)
        end
    end,
}

-- ---------------------------------------------------------------- when
local vanillaOffers = W.makeOffers
function W.makeOffers(...)
    local results = { vanillaOffers(...) }
    local war, A = player.gsWar, W.ALLIANCE
    if not (war and war.offers) then return unpack(results) end
    local late = war.day >= LATE
    if war.day >= A.day and war.day >= (war.alliance or -99) + (late and A.lateRest or A.rest)
        and randNbr(100) <= (late and A.lateChance or A.chance) then
        local unit = player.gsUnit or "wehr"
        war.alliance = war.day
        -- (in the place of an ordinary mission: the unit's own stays)
        local spot = 3
        for i, m in ipairs(war.offers) do
            if m.type == "breakout" or m.type == "rearguard" or m.type == "counter" then spot = i end
        end
        war.offers[spot] = W.offer(WHY[unit] and "alliance" or "turncoat", war)
        if late then -- (not the same story twice running)
            repeat war.offers[spot].why = randNbr(#POCKETS) until war.offers[spot].why ~= war.lastWhy
            war.lastWhy = war.offers[spot].why
        end
    end
    return unpack(results)
end

local vanillaUpdate = love.update
function love.update(...)
    local m = type(player) == "table" and player.gameState == 0 and W.mission()
    G.germanEnemies = m and m.type == "alliance" and not m.betrayed or false
    return vanillaUpdate(...)
end

return W
