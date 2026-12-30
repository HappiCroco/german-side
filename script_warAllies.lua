-- =========================================================
-- germanSide: three more regiments and four more vehicles of theirs (owner, 2026-12-29: "I feel like we need to make more unit types. We need to make more
-- regiments on the US side. Maybe even bring on the British and the fucking Canadians ... I just want more units to add more spiciness, maybe more
-- vehicles ... Instead of trying to squeeze with what we have"). Each is a mission's main force like the others (script_warForces.lua W.MAIN: on the card,
-- in the briefing, never locked), and each does one thing nobody else does, said out loud when it happens:
--   british    the set-piece attack (owner, 2026-12-29: "awesome go ahead"): one shell to find the range, smoke, a barrage that walks to where you stood, then
--              the men behind it. Their officer runs all of it, and while he stands they are hard to pin: kill him and it is over (W.ALLY.guns). A Firefly
--              comes with them (a light Stuart in the first days)
--   canadian   the nearest of them charge, all at once, every minute; and Urb's idea (the game's author, 2026-12-30: "Canadian have higher morale than normal troops
--              but it also take longer for their morale to build up ... if they are outnumbered [a bonus] ... roll two pin dices, if you succeed one of the two then no pin
--              ... casualties affect them more ... since Canadians are tight"): W.ALLY.heart
--   armored    few men, but a half-track full of them and Shermans
-- (A Highland regiment with a piper was there for a day; the owner had it taken out again, 2026-12-29.)
-- How they look: script_allyLooks.lua. Vehicles by name: W.BRINGS.kinds; one that wears a look of its own has v.gsLook (script_vehicleLooks.lua).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war

local NOT_IN_LORRIES = { hunt = true, ambush = true }
W.SPECIAL.british = { skill = 6, health = 10 }
W.SPECIAL.canadian = { skill = 8, health = 15 }
W.SPECIAL.armored = { skill = 4, health = 10 }
-- kit: they wear a look of ours over the game's plain man. one, many, land: who they are in what is said in battle. pin: % harder to pin
-- first, later: what drives in with them for certain, until day 19 and from day 20 on
W.MAIN.british = { card = "BRITISH", enemy = "British infantry", kind = "british", worth = 0.2, least = 0.4, kit = true, name = "British rifleman", pin = 45, one = "Tommy", many = "British", land = "British",
    guns = { "springfield", "springfield", "springfield", "springfield", "sten", "sten", "stenMKVI", "bren" }, first = { "stuart" }, later = { "firefly" }, not_ = NOT_IN_LORRIES,
    talk = "The enemy is British today: their officer calls down smoke and shells, and the men come in behind them. Get him, and it stops." }
W.MAIN.canadian = { card = "CANADIANS", enemy = "Canadian infantry", kind = "canadian", worth = 0.25, least = 0.4, kit = true, name = "Canadian rifleman", pin = 0, one = "Canadian", many = "Canadians", land = "Canadian",
    guns = { "springfield", "springfield", "springfield", "sten", "sten", "stenMKVI", "bren", "bren" }, not_ = NOT_IN_LORRIES,
    talk = "The enemy is Canadian today: they charge, and fire hardly keeps them down. But they are close, and every man they lose shakes the others." }
W.MAIN.armored = { card = "2ND ARMORED", enemy = "2nd Armored Division", kind = "armored", worth = 0.6, least = 0.7, kit = true, name = "Armored infantryman", pin = 0,
    guns = { "m3", "m3", "tommy", "m1Carbine", "m1", "m1" }, first = { "halftrack" }, later = { "halftrack", "sherman" }, not_ = NOT_IN_LORRIES,
    talk = "This is the 2nd Armored: few men, but they don't come on foot." }

-- how often: by the days, like the others. The 29th's is the rest: 36, 30, 26, 24, 20
W.FORCE.main = {
    { "bro", 12, 12, 12, 12, 12 }, { "vg", 12, 12, 12, 12, 12 }, { "airborne", 8, 9, 10, 10, 10 }, { "ranger", 4, 6, 7, 8, 9 },
    { "scout", 4, 5, 6, 6, 7 }, { "french", 8, 6, 3, 0, 0 },
    { "british", 8, 9, 10, 10, 11 }, { "canadian", 6, 7, 8, 9, 10 }, { "armored", 2, 4, 6, 9, 9 },
}

-- ---------------------------------------------------------------- the vehicles
local B = W.BRINGS
B.kinds = { "m20", "greyhound", "m10", "sherman", "heavy", "stuart", "halftrack", "m16", "firefly" }
B.which = { { 0, 0, 0, 0, 0, 0, 0, 0, 0 }, { 25, 25, 10, 0, 0, 25, 15, 0, 0 }, { 10, 15, 20, 15, 0, 15, 15, 10, 0 }, { 5, 10, 20, 25, 0, 10, 10, 15, 5 }, { 5, 5, 15, 25, 8, 5, 12, 15, 10 } }
B.riders = 4 -- men in a half-track: out of the card's number
-- one that is another machine underneath: how much of its health, and what it is called
W.MACHINES = {
    -- (armor is the game's class of machine, 2 = a tank, not how thick it is: with 3, as it had until 0.32.0, turretManned says no and it never fired a shot.
    -- closed: no crew to shoot in an open turret, no Scouts riding on its hull, as on the armoured car underneath)
    stuart = { spawn = "spawnPuma", look = "stuart", name = "Stuart", health = 1.5, armor = 0, closed = true },
    firefly = { spawn = "spawnPanther", look = "gsFirefly", name = "Sherman Firefly", health = 0.65, armor = 0 }, -- (its gun is the Panther's equal, its armour is not)
    halftrack = { spawn = "spawnSdkfz", name = "half-track" },
    m16 = { spawn = "spawnFlakPanzer", name = "M16" },
}
for kind, M in pairs(W.MACHINES) do W.vehicleName(kind, kind == "firefly" and "Firefly" or M.name, M.spawn) end -- (the whole name ran into the briefing's next line)
function W.dressMachine(v, kind, riders, m)
    local M = W.MACHINES[kind]
    if not M then return end
    if M.look then
        v.gsLook, v.gsName = M.look, M.name
        v.maxHealth = math.floor((tonumber(v.maxHealth) or tonumber(v.health) or 300) * M.health)
        v.health, v.armor = v.maxHealth, (tonumber(v.armor) or 0) + M.armor
    end
    if M.closed then v.gsClosed, v.driver = true, 0 end -- (the game's Puma drives without one: that seat is the four on its hull, pumaDrop)
    if kind == "halftrack" then
        v.passengers = {}
        for k = 1, riders or 0 do v.passengers[k] = 1 end
    end
    if kind == "halftrack" or kind == "m16" then -- (who sits in it: script_vehicleLooks.lua rideLook, quadLook)
        local force = m and W.force(m)
        local main = force and W.MAIN[force.main]
        local look = main and (main.kit and G.REGIMENT_LOOKS and G.REGIMENT_LOOKS[force.main] or main.tag and G.UNIFORMS[main.tag])
        v.gsRide = look and look.kit or "gi"
    end
end
-- (the Firefly's picture: script_allyLooks.lua G.MADE_LOOKS.gsFirefly)

-- what a force brings for certain, before what the dice bring (script_warLong.lua W.force asks)
function W.brought(force, stage)
    local main = W.MAIN[force.main]
    return stage >= 3 and main.later or main.first or main.later or {}
end

-- ---------------------------------------------------------------- the words
-- "3 Americans left" in a fight with Canadians. Only what is said in battle, and only when the whole mission is theirs
local plainSay = anounceStuff
function anounceStuff(words, ...)
    if type(words) == "string" and words:find("American") and type(player) == "table" and player.gameState == 0 then
        local m = W.mission() or type(player.gsSpecial) == "table" and player.gsSpecial
        local force = type(m) == "table" and m.type ~= "berlin" and W.force(m)
        local main = force and W.MAIN[force.main]
        if main and main.many then
            words = words:gsub("Americans", main.many):gsub("American HQ", main.land .. " HQ"):gsub("An American", (main.one:find("^[AEIOU]") and "An " or "A ") .. main.one)
                :gsub("an American", "a " .. main.one):gsub("American", main.one)
        end
    end
    return plainSay(words, ...)
end

-- ---------------------------------------------------------------- what they do
W.ALLY = {
    smoke = { first = 35, every = 55, near = 1300, ahead = 260 },
    -- The British officer's barrage, in place of every second smoke. times, shells: by the level, none on EASY. The first round falls ranging px in front of you, the
    -- others warn seconds later, one every beat seconds from walk[1] px before the place you stood at to walk[2] behind it, up to wide px beside. least: not when
    -- they are this near themselves. till: he lies pinned that long, and it is called off. men: so many follow. behind, close: how far he keeps behind his
    -- foremost man, and from you. held: no more than that where you must stay in a trench (a squad that never moved lost 2.4 men a fight to it there, 0.4 elsewhere)
    guns = { times = { 0, 1, 2, 2, 3, 3 }, held = 1, shells = { 0, 4, 4, 5, 5, 6 }, least = 480, ranging = 260, warn = 11, beat = 2, walk = { 240, -80 }, wide = 90, till = 35, men = 6,
        behind = 150, close = 500, wait = 15 }, -- (wait: pinned or out of reach when he is due, he may still do it for so many seconds)
    charge = { first = 40, every = 60, men = 5, near = 1000, last = 11, faster = 1.35 },
    -- The Canadians' morale. In a campaign mission an American's never moves (50 all the time, and a near miss pins him if a d100 comes above it). Theirs starts
    -- higher, falls by loss for each of them who dies within reach px, never under least, and climbs back by 1 every slow seconds, quiet seconds after the last loss.
    -- skill: while more of yours than of them are within round px of him (Urb said XP, but XP does nothing for an enemy)
    heart = { start = 75, loss = 12, reach = 450, least = 15, slow = 3, quiet = 10, round = 600, skill = 8, low = 40, dice = 2 },
}
local function living(d) return d.dead ~= 1 and (tonumber(d.health) or 0) > 10 end
local function yours(d) return d.faction == "allied" and d.playerControlled == 1 and living(d) end
local function gap(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function sides()
    local men, foes = {}, {}
    for _, d in ipairs(player.deployedTroops) do
        if yours(d) then men[#men + 1] = d elseif d.faction == "axis" and living(d) and (tonumber(d.y) or 0) < 2000 then foes[#foes + 1] = d end
    end
    return men, foes
end
-- the pair nearest to each other: one of yours, one of theirs
local function closest(men, foes, which)
    local a, b, best
    for _, f in ipairs(foes) do
        if not which or which(f) then
            for _, d in ipairs(men) do
                local g = gap(f, d)
                if not best or g < best then a, b, best = d, f, g end
            end
        end
    end
    return a, b, best
end

-- back on his feet, unless a step of the doctrine or a warning shot holds him down (gsDown)
local function up(f)
    if (tonumber(f.pinned) or 0) == 0 or (tonumber(f.gsDown) or 0) > (tonumber(player.missionTime) or 0) then return end
    f.pinned, f.state, f.stateTimer, f.actionTimer = 0, "idle", 0, 0.2
end

local DO = {}
local function onField(y) return math.max(40, math.min(680, y)) end
local function byId(id) for _, d in ipairs(player.deployedTroops) do if d.id == id then return d end end end
local function guided(d) return d.gsGuardX or d.gsSafe end -- (he guards a place)

-- The one who runs it: an officer who is there already, or one of the men nearest to you; one with a post only if there is nobody else. One in a mission
local function leader(men, foes)
    local list = {}
    for _, f in ipairs(foes) do
        if f.gsArmy == "british" and not f.gsSafe and (tonumber(f.retreating) or 0) ~= 1 then
            if f.tag == "officer" and not guided(f) then return f end
            local _, _, far = closest(men, { f })
            list[#list + 1] = { f, (far or 0) + (guided(f) and 100000 or 0) }
        end
    end
    if #list == 0 then return end -- (none of them has come yet)
    table.sort(list, function(a, b) return a[2] < b[2] end)
    for i = math.min(3, #list), #list do if W.makeOfficer(list[i][1]) then return list[i][1] end end -- (not the very first of them)
    for i = 1, math.min(2, #list) do if W.makeOfficer(list[i][1]) then return list[i][1] end end
end

local function layShells(m, B, S, o, men, foes)
    local g = B.fire
    o.flagged = math.max(tonumber(o.flagged) or 0, 4) -- (he has to stand up and look: you see him)
    o.targetx, o.targety = o.x, o.y
    if m.clock > g.at + S.till and g.sent < g.n then B.fire = nil return end
    if m.clock == g.at + 5 then
        for _, dy in ipairs({ -110, 0, 110 }) do G.doctrineKit.smoke(g.x + g.way * (S.walk[1] + 160), onField(g.y + dy)) end
    end
    if g.sent < g.n then
        if m.clock < (g.last and g.last + S.beat or g.at + S.warn) or (tonumber(o.pinned) or 0) ~= 0 then return end -- (pinned, he can't call them: they wait)
        if g.sent == 0 then floatyText(o, "Fire for effect!") end
        germanArtyFire(g.x + g.way * (S.walk[1] + (S.walk[2] - S.walk[1]) * g.sent / math.max(1, g.n - 1)), onField(g.y + randNbr(2 * S.wide) - S.wide), 1)
        g.sent, g.last = g.sent + 1, m.clock
    elseif m.clock >= g.last + 5 then -- (the last one is down)
        local list = {}
        for _, f in ipairs(foes) do
            if f.gsRegiment == "british" and not guided(f) and (tonumber(f.pinned) or 0) == 0 then
                local far = gap(f, g)
                if far < 1300 then list[#list + 1] = { f, far } end
            end
        end
        table.sort(list, function(a, b) return a[2] < b[2] end)
        for i = 1, math.min(S.men, #list) do
            local f = list[i][1]
            f.targetx, f.targety = g.x + g.way * (60 + randNbr(100)), onField(g.y + randNbr(240) - 120)
        end
        if #list > 1 then
            floatyText(o, "Forward!")
            anounceStuff("The British are coming in behind their shells!")
        end
        B.fire = nil
    end
end

function DO.british(m, A)
    if type(m.brit) ~= "table" or m.clock < m.brit.clock then m.brit = { events = 0, used = 0, free = 0 } end -- (or the same card, fought again)
    local B, S, R = m.brit, A.smoke, A.guns
    B.clock = m.clock
    if B.lost then return end
    local men, foes = sides()
    if #men == 0 then return end
    local o = B.lead and byId(B.lead)
    if B.lead and not (o and living(o) and o.faction == "axis" and not o.gsCaptured) then
        B.lost = true
        anounceStuff(B.fire and "Their officer is down, and their guns stop!" or "Their officer is down!")
        B.fire = nil
        return
    end
    if not o then
        o = leader(men, foes)
        if not o then return end
        B.lead = o.id
    end
    o.skillCoolDown = 999 -- (the game's own orders of an officer, a retreat among them: he has his hands full)
    if B.fire then
        layShells(m, B, R, o, men, foes)
        if not B.fire then o.gsLast = nil end
        return
    end

    -- a little behind the foremost of his men, so that he can see, and you can get at him
    local d, f, far = closest(men, foes, function(f) return f ~= o end)
    if far and #foes > 3 and not guided(o) and (tonumber(o.pinned) or 0) == 0 and (tonumber(o.retreating) or 0) ~= 1 then -- (the last few come for you, he too)
        local you, _, off = closest(men, { o })
        local want = math.max(R.close, far + R.behind)
        if off > want + 150 or off < want - 200 then
            local part = want / math.max(1, off)
            o.targetx, o.targety = you.x + (o.x - you.x) * part, onField(you.y + (o.y - you.y) * part)
        end
    end

    if m.clock >= S.first and (m.clock - S.first) % S.every == 0 then B.due = m.clock end
    if not B.due then return end
    if m.clock > B.due + R.wait then B.due = nil return end
    if not far or far > S.near or far < 350 or (tonumber(o.pinned) or 0) ~= 0 then return end -- (he waits for his chance, not for the next minute)
    B.due = nil
    B.events = B.events + 1
    local way = d.x < f.x and 1 or -1 -- (from you to them)
    -- (SILENCE THE GUNS has guns enough. Your intelligence, your spotter plane: as with every barrage of theirs)
    local times = math.min(R.times[m.level] or 0, W.TYPES[m.type].hold and R.held or 9)
    if B.used < times and B.events >= B.free and far >= R.least and m.type ~= "guns" and (tonumber(player.counterIntelTimer) or 0) <= 0
        and (tonumber(player.scoutPlaneCover) or 0) <= 0 then
        local x, y, n = 0, 0, 0
        for _, o2 in ipairs(men) do if gap(o2, d) < 250 then x, y, n = x + o2.x, y + o2.y, n + 1 end end
        B.used, B.free = B.used + 1, B.events + 2
        B.fire = { at = m.clock, x = x / n, y = y / n, way = way, n = R.shells[m.level], sent = 0 }
        germanArtyFire(B.fire.x + way * R.ranging, onField(B.fire.y), 1)
        floatyText(o, "One round, for range!")
        if hasBuffByTag("stealth", o) or hasBuffByTag("camo", o) then unstealth(o) end
        o.gsLast, o.flagged = true, math.max(tonumber(o.flagged) or 0, 6) -- (a red circle round him, a tick on the minimap, until it is over: script_war.lua eachMarked)
        anounceStuff("The British are finding the range! Move, or get their officer!")
        return
    end
    for _, dy in ipairs({ -110, 0, 110 }) do
        G.doctrineKit.smoke(f.x - way * math.min(S.ahead, far / 2), math.max(60, math.min(660, f.y + dy)))
    end
    anounceStuff("The British are laying smoke!")
end
-- one of them, his officer and his engineers too
local function canuck(d) return d.gsArmy == "canadian" and d.faction == "axis" and not d.gsCaptured end
local function hearts(m, H)
    local men, dead = {}, {}
    for _, d in ipairs(player.deployedTroops) do
        if canuck(d) then
            if living(d) then
                men[#men + 1] = d
                if not d.gsHeart then d.gsHeart, d.morale = true, math.max(tonumber(d.morale) or 0, H.start) end
            elseif d.gsHeart then -- (once for each)
                d.gsHeart = nil
                dead[#dead + 1] = d
            end
        end
    end
    local sum = 0
    for _, d in ipairs(men) do
        for _, o in ipairs(dead) do
            if gap(d, o) < H.reach then d.morale, d.gsGrief = math.max(H.least, d.morale - H.loss), m.clock end
        end
        if d.morale < H.start and m.clock - (tonumber(d.gsGrief) or -99) >= H.quiet and m.clock % H.slow == 0 then d.morale = d.morale + 1 end
        sum = sum + d.morale
        local us, them = 0, 0
        for _, o in ipairs(player.deployedTroops) do
            if living(o) and gap(d, o) < H.round then
                if o.faction == "allied" then us = us + 1 elseif canuck(o) then them = them + 1 end
            end
        end
        if us > them and not d.gsGrit then
            d.gsGrit, d.skill = H.skill, (tonumber(d.skill) or 0) + H.skill
            if not m.grit then m.grit = true anounceStuff("The Canadians are outnumbered, and fight all the harder!") end
        elseif us <= them and d.gsGrit then
            d.skill, d.gsGrit = d.skill - d.gsGrit, nil
        end
    end
    if #men > 1 and #dead > 0 and sum / #men < H.low and not m.shaken then
        m.shaken = true
        anounceStuff("The Canadians have lost too many: they are shaken!")
    end
end
-- The second die against being pinned: a near miss has pinned him, and he rolls again. Only that: what one of your steps or orders holds down (gsDown) stays down
local function secondDie(missed)
    return function(shooter, target, ...)
        local d = player.deployedTroops[convertedId(target)]
        if not (d and W.ALLY.heart.dice > 1 and canuck(d) and (tonumber(d.pinned) or 0) == 0) then return missed(shooter, target, ...) end
        local state, aim = d.state, d.aim
        local results = { missed(shooter, target, ...) }
        if (tonumber(d.pinned) or 0) ~= 0 and (tonumber(d.gsDown) or 0) <= (tonumber(player.missionTime) or 0) and randNbr(100) <= (tonumber(d.morale) or 0) then
            d.pinned, d.state, d.aim = 0, state, aim
        end
        return unpack(results)
    end
end
local plainMissed, plainMissed2 = soldierMissed, soldierMissed2 -- (a man's shot, a vehicle's)
if type(plainMissed) == "function" then soldierMissed = secondDie(plainMissed) end
if type(plainMissed2) == "function" then soldierMissed2 = secondDie(plainMissed2) end

function DO.canadian(m, A)
    if m.clock <= 1 then m.grit, m.shaken = nil, nil end -- (the same card, fought again)
    hearts(m, A.heart)
    local C = A.charge
    for _, d in ipairs(player.deployedTroops) do -- (out of breath)
        if d.gsRush and m.clock >= d.gsRush then d.speed, d.gsRush, d.gsRushed = d.gsRushed or d.speed, nil, nil end
    end
    if m.clock < C.first or (m.clock - C.first) % C.every ~= 0 then return end
    local men, foes = sides()
    local list = {}
    for _, f in ipairs(foes) do
        if not f.gsGuardX and not f.gsSafe and not f.gsRush and (tonumber(f.pinned) or 0) == 0 then
            local d, _, far = closest(men, { f })
            if d and far < C.near and far > 180 then list[#list + 1] = { f, d, far } end
        end
    end
    if #list < 2 then return end
    table.sort(list, function(a, b) return a[3] < b[3] end)
    for i = 1, math.min(C.men, #list) do
        local f, d = list[i][1], list[i][2]
        f.gsRushed, f.gsRush = f.speed, m.clock + C.last
        f.speed = (tonumber(f.speed) or 60) * C.faster
        f.state, f.aim = "idle", 0
        f.targetx, f.targety = d.x + randNbr(80) - 40, math.max(40, math.min(680, d.y + randNbr(80) - 40))
    end
    anounceStuff("The Canadians are charging!")
end

local plainSecond = W.second
function W.second(m, ...)
    local results = { plainSecond(m, ...) }
    if type(m) == "table" and m.clock and not m.done and not m.failed and not m.air and not m.unaware and m.type ~= "berlin" then
        local force = W.force(m)
        local act = force and DO[force.main]
        local pin = force and W.MAIN[force.main].pin or 0 -- (hard to pin: every second so many % of those who are get up. The game's own pinResist is made anew from a man's buffs)
        if pin > 0 and not (type(m.brit) == "table" and m.brit.lost) then -- (the British: as long as their officer stands)
            for _, d in ipairs(player.deployedTroops) do if d.gsRegiment and living(d) and (tonumber(d.pinned) or 0) > 0 and randNbr(100) <= pin / 2 then up(d) end end
        end
        if act then
            local ok, err = pcall(act, m, W.ALLY)
            if not ok then print("[germanSide] " .. force.main .. ": " .. tostring(err)) end
        end
    end
    return unpack(results)
end

return W
