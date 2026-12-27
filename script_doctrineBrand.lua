-- =========================================================
-- germanSide: what the Brandenburgers' own 36 steps do (their words and prices: script_doctrineData.lua). script_doctrine.lua holds the rules and
-- calls in here (Doc.hooks), script_doctrineKit.lua what several units share: holding fire and not being seen (K.hush), charges, grenades, pins,
-- who takes an HQ. A line elsewhere: QUICK HANDS in script_war.lua, GOOD ENGLISH in script_hqCalls.lua, LONG ARM's px in qm.toml
-- (germanSide-campaignGrenade: their own throws).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, Doc, K = G.war, G.doctrine, G.doctrineKit
local H, ACTS, ON_SPOT = Doc.hooks, Doc.ACTS, Doc.ON_SPOT
local mine, squad, standing = Doc.mine, Doc.squad, Doc.standing
local now, apart, up, low = K.now, K.apart, K.up, K.low
local function knows(name) return W.knows(name) end
local function ours() return W.on() and W.unitOf().id == "brand" end

local B = {
    see = 400, close = 100, gone = 20, again = 10, -- SOFT BOOTS, THEIR UNIFORMS: px; DISAPPEAR, GONE AGAIN: s
    password = 15, first = 250,                -- THEIR PASSWORD: s; ALL CLEAR: px
    guards = 3, plans = 3, days = 2,           -- CHANGE OF GUARD, THEIR PLANS: men; WRONG ROAD: missions
    bombs = 16, wide = 450, high = 270,        -- FALSE ORDERS
    look = 700, lookers = 5, back = 50,        -- WHAT WAS THAT?: px, men; IN THE BACK: %
    bundle = 350, wait = 12, down = 10, ring = 200, -- BUNDLES and TANK KILLERS: px, s for one man; THUNDER: s, px
    trap = 45, traps = 20, fuse = 10,          -- BOOBY TRAPS: px, at most; SHORT FUSE: the game's wait after a throw, not 30
}
G.BRAND_STEPS = B

-- the reach of the throws they make by themselves (ai.lua ~7434, qm.toml germanSide-campaignGrenade)
function G.grenadeReach(d) return mine(d) and ours() and K.reach() or 800 end

-- ---------------------------------------------------------------- unseen
H.bonus[#H.bonus + 1] = function(d, want, m)
    if not m or not ours() then return end
    if knows("GONE AGAIN") and not m.hush and now() - (tonumber(d.gsLoud) or -99) >= B.again then
        local near = false
        for _, e in ipairs(player.deployedTroops) do if not near and e.faction == "axis" and up(e) and apart(e, d) < B.see then near = true end end
        if not near then want.hidden = true end
    end
end
local function order(name, see, seconds, only)
    ACTS[name] = function(_, m)
        if only and m.type ~= only then return false, "Only in a Bunker Line" end
        K.hush(m, name, see, seconds)
        Doc.second(m)
        return true
    end
    H.again[name] = function(m)
        if not (m.hush and m.hush.by == name) then return false end
        K.speak(m)
        return true
    end
    H.tip[name] = function(m) return m and m.hush and m.hush.by == name and "they hold their fire. Press again, and they shoot." or nil end
end
order("SOFT BOOTS", B.see)
order("DISAPPEAR", 0, B.gone)
order("THEIR UNIFORMS", B.close, nil, "bunker")

K.onLoud[#K.onLoud + 1] = function(m)
    if not ours() or not knows("THEIR PASSWORD") then return end
    for _, d in ipairs(K.foes()) do K.calm(m, d, { till = now() + B.password, hard = true }) end
    anounceStuff("They think we are their own!")
end

-- hand to hand (cqc rolls the attacker's skill, then the defender's to parry), and IN THE BACK
local vanillaCqc = cqc
function cqc(attacker, defender, ...)
    if not ours() or not knows("KNIVES") or type(attacker) ~= "table" or type(defender) ~= "table" then return vanillaCqc(attacker, defender, ...) end
    local a, d, health = attacker.skill, defender.skill, tonumber(defender.health) or 0
    if mine(attacker) and health > 0 then attacker.skill, defender.skill, defender.health = 300, -1, 1 -- (the damage is rolled, from 1)
    elseif mine(defender) then attacker.skill = -1000 end
    local results = { pcall(vanillaCqc, attacker, defender, ...) }
    attacker.skill, defender.skill = a, d
    if not results[1] then error(results[2], 0) end
    if mine(attacker) and health > 1 then giveXp(attacker, (health - 1) / 10 / math.max(1, tonumber(attacker.level) or 1)) end -- (what he would have got)
    return unpack(results, 2)
end
-- he looks away from the man who shoots (a soldier's rotation: the way to what he faces, + 1.5: infantryVsInfantry)
function B.behind(shooter, target)
    local facing = math.atan2(target.y - shooter.y, target.x - shooter.x) + 1.5
    local off = ((tonumber(target.rotation) or 0) - facing + math.pi) % (2 * math.pi) - math.pi
    return math.abs(off) > math.rad(100)
end
local vanillaHit = soldierHit
function soldierHit(shooter, target, ...)
    local d = ours() and knows("IN THE BACK") and player.deployedTroops[convertedId(shooter)]
    local foe = d and mine(d) and player.deployedTroops[convertedId(target)]
    if not foe or foe.faction ~= "axis" or not B.behind(d, foe) then return vanillaHit(shooter, target, ...) end
    local bonus = tonumber(d.damageBonus) or 0
    d.damageBonus = bonus + B.back
    local results = { pcall(vanillaHit, shooter, target, ...) }
    d.damageBonus = bonus
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- ---------------------------------------------------------------- grenades
-- a grenade of theirs is known by what the game passes on with it (memorialSource: who threw it); gsInto: the building it was thrown into
local function mark(i, x, y)
    local d = ours() and player.deployedTroops[i]
    if not mine(d) then return end
    local part = player.particles[#player.particles]
    if type(part) ~= "table" or part.targetx ~= x then return end
    part.memorialSource = part.memorialSource or { x = d.x, y = d.y, id = d.id, faction = d.faction }
    part.memorialSource.gsBrand = true
    if knows("THROUGH THE SLIT") then
        local b = K.buildingAt(x, y, 30, true)
        if b then part.memorialSource.gsInto, part.wallImmune = b.cheeseID, 9 end
    end
end
local vanillaThrow = throwFrag
function throwFrag(i, gear, x, y, ...)
    local results = { vanillaThrow(i, gear, x, y, ...) }
    mark(i, x, y)
    return unpack(results)
end
local vanillaBundle = throwAtGrenade
function throwAtGrenade(i, gear, x, y, ...)
    local results = { vanillaBundle(i, gear, x, y, ...) }
    mark(i, x, y)
    return unpack(results)
end
local vanillaFrag = fragBlast
function fragBlast(x, y, ribbon, source, ...)
    local m = ours() and type(source) == "table" and source.gsBrand and W.mission()
    if not m then return vanillaFrag(x, y, ribbon, source, ...) end
    local into
    for _, b in ipairs(player.buildings) do if source.gsInto and b.cheeseID == source.gsInto then into = b end end
    if into then x, y = into.x + randNbr(30) - 15, into.y + (25 + randNbr(25)) * (randNbr(2) == 1 and 1 or -1) end -- (right in the middle it would bring the bunker down)
    local b = into or K.buildingAt(x, y, 25)
    if b and K.isBunker(b) and knows("DOOR OPENER") and not m.opened[tostring(b.cheeseID)] and #K.americansIn(b) > 0 then
        m.opened[tostring(b.cheeseID)] = true
        for _, d in ipairs(K.americansIn(b)) do K.kill(d) end
        anounceStuff("Nobody is left in the bunker!")
    end
    local results = { vanillaFrag(x, y, ribbon, source, ...) }
    if knows("THUNDER") then for _, d in ipairs(K.foes()) do if apart(d, { x = x, y = y }) < B.ring then K.pin(d, B.down) end end end
    return unpack(results)
end
local vanillaAt = atGrenadeBlast
function atGrenadeBlast(x, y, ribbon, source, ...)
    if ours() and type(source) == "table" and source.gsBrand then
        local v = K.nearest(K.vehicles(), { x = x, y = y }, 260) -- (a grenade rolls on where it lands, and this one was tied to something)
        if v then x, y = v.x, v.y end
        return K.wrecking(vanillaAt, x, y, ribbon, source, ...)
    end
    return vanillaAt(x, y, ribbon, source, ...)
end
K.volley("ALL AT ONCE")
ACTS["SMOKE TOO"] = function(men) return Doc.aim("SMOKE TOO", men, "Click where the smoke should be") end
ON_SPOT["SMOKE TOO"] = function(x, y)
    for k = -1, 1 do K.smoke(x, low(y) + k * 60) end
    Doc.sound("tossFrag")
end

-- ---------------------------------------------------------------- a mission begins
H.start[#H.start + 1] = function(m)
    if not ours() then return end
    m.opened, m.traps, m.quiet = {}, {}, nil
    for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" then d.gsTrapped = nil end end
    if knows("STOLEN MAP") then K.tape(m) end
    if m.type == "bunker" then
        if knows("NIGHT WORK") then K.gone(function(d) return d.x < (m.line or 5000) - 1200 end, 3) end
        if knows("INSIDE JOB") then
            local list = K.bunkers()
            local b = list[randNbr(math.max(1, #list))]
            if b then
                K.gone(function(d) return K.inside(b, d) end)
                K.crew("brand", b)
                anounceStuff("The " .. (b.y < 360 and "upper" or "lower") .. " bunker is ours")
            end
        end
    end
    local tent = K.tents()[1]
    if not tent then return end
    if m.type == "command" and knows("CHANGE OF GUARD") then K.gone(function(d) return math.abs(d.x - tent.x) < 600 end, B.guards) end
    if m.type ~= "command" and knows("BACK DOOR") then -- they stand with the others instead
        local near, others = {}, {}
        for _, d in ipairs(K.foes()) do
            local list = math.abs(d.x - tent.x) < 600 and near or others
            list[#list + 1] = d
        end
        for _, d in ipairs(near) do
            local o = others[randNbr(math.max(1, #others))]
            W.stand(d, o and o.x + randNbr(120) - 60 or tent.x + 1300, o and o.y + randNbr(120) - 60 or d.y)
        end
    end
end

-- an HQ taken: THEIR PLANS and WRONG ROAD stay in the war
K.onTent[#K.onTent + 1] = function(m)
    if not ours() then return end
    local war = player.gsWar
    if knows("THEIR PLANS") then
        war.plansFound = true
        anounceStuff("Their plans! The next mission will be easier")
    end
    if knows("WRONG ROAD") then war.wrongRoad = B.days end
    if knows("ALL CLEAR") then m.quiet = true end
end
K.newcomer[#K.newcomer + 1] = function(d, m)
    if not ours() then return end
    if knows("CUT CABLE") and K.manInTent() then return true end
    if m.quiet then K.calm(m, d, { near = B.first }) end
end

local plainAnswered = W.answered
function W.answered(offer, ...)
    local m = plainAnswered(offer, ...)
    if ours() and type(player.gsWar) == "table" and player.gsWar.plans and knows("THEIR PLANS") then m.us = math.max(4, m.us - B.plans) end
    return m
end

-- the day's end: whoever took an HQ loses no ground (WRONG ROAD, this mission and the next), and NOBODY SAW US counts twice
local plainEnd = W.endDay
function W.endDay(war, kind, won, ...)
    if war ~= player.gsWar or not ours() then return plainEnd(war, kind, won, ...) end
    local before, unseen = war.front, won and knows("NOBODY SAW US")
    for _, d in ipairs(Doc.six()) do if (tonumber(d.health) or 0) <= 0 then unseen = false end end
    local results = { plainEnd(war, kind, won, ...) }
    if unseen then war.front = math.max(5, war.front - math.max(8, before - war.front)) end
    if (tonumber(war.wrongRoad) or 0) > 0 then
        war.wrongRoad = war.wrongRoad > 1 and war.wrongRoad - 1 or nil
        if war.front > before then war.front, war.over = before, nil end
    end
    war.plans, war.plansFound = war.plansFound or nil, nil
    return unpack(results)
end

-- ---------------------------------------------------------------- once a second
H.second[#H.second + 1] = function(m)
    if not ours() or type(m.traps) ~= "table" then return end
    local cutters = knows("WIRE CUTTERS")
    for _, d in ipairs(squad()) do
        if cutters and (tonumber(d.wireCutter) or 0) == 0 then d.wireCutter, d.gsCutter = 1, true
        elseif not cutters and d.gsCutter then d.wireCutter, d.gsCutter = 0, nil end
        if type(d.state) == "string" and d.state:find("^fragThrow") and not knows("QUIET THROW") then K.noise(m, d) end
        if knows("SHORT FUSE") and (tonumber(d.fragTimer) or 0) > B.fuse then d.fragTimer = B.fuse end -- (30 after a throw, one off for whatever he does)
        d.gsBundle = math.max(0, (tonumber(d.gsBundle) or 0) - 1)
    end
    -- BUNDLES (cars, halftracks) and TANK KILLERS: the nearest man who can throws one
    local cars, tanks = knows("BUNDLES"), knows("TANK KILLERS")
    if cars or tanks then
        for _, v in ipairs(K.vehicles()) do
            local tank = K.isTank(v)
            if tank and tanks or not tank and cars then
                local free = {}
                for _, d in ipairs(standing()) do if d.gsBundle <= 0 and d.pinned == 0 and not tostring(d.state):find("^fragThrow") then free[#free + 1] = d end end
                local man = (v.gsBundled or -99) + 4 < now() and K.nearest(free, v, B.bundle)
                if man then
                    K.toss(man, v.x, v.y, 13)
                    man.fragx, man.fragy = v.x, v.y
                    man.gsBundle, v.gsBundled = B.wait, now()
                    floatyText(man, "Bundle!")
                end
            end
        end
    end
    -- QUIET THROW: while they hide, they go on throwing
    if m.hush and knows("QUIET THROW") then
        for _, d in ipairs(standing()) do
            if (tonumber(d.fragTimer) or 0) <= 0 and d.pinned == 0 and randNbr(100) <= 25 then
                local foe = K.nearest(K.foes(), d, K.reach())
                if foe and (tonumber(foe.flagged) or 0) > 0 and G.campaignGrenade(d, foe) then
                    K.toss(d, foe.x, foe.y)
                    d.fragTimer = 30
                end
            elseif m.hush then d.fragTimer = (tonumber(d.fragTimer) or 0) - 1 end -- (it stands still while he holds his fire)
        end
    end
    -- BOOBY TRAPS
    if knows("BOOBY TRAPS") then
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "axis" and d.dead == 1 and not d.gsTrapped then
                d.gsTrapped = true
                if #m.traps < B.traps and d.x > 0 and d.x < 20000 then m.traps[#m.traps + 1] = { x = d.x, y = d.y, at = now() + 3 } end
            end
        end
        for i = #m.traps, 1, -1 do
            local t = m.traps[i]
            if now() >= t.at and K.nearest(K.foes(), t, B.trap) and not K.nearest(standing(), t, 120) then
                table.remove(m.traps, i)
                K.blast(t.x, t.y, "mineExplosion")
            end
        end
    end
end

-- ---------------------------------------------------------------- the actions
ACTS["ONE GUARD LESS"] = function(men) return Doc.aim("ONE GUARD LESS", men, "Click the American") end
ON_SPOT["ONE GUARD LESS"] = function(x, y)
    local seen = {}
    for _, d in ipairs(K.foes()) do if (tonumber(d.flagged) or 0) > 0 then seen[#seen + 1] = d end end
    local d = K.nearest(seen, { x = x, y = y }, 70)
    if not d then
        Doc.sound("poop")
        anounceStuff("Nobody stands there")
        return false
    end
    floatyText(d, "...")
    K.kill(d)
end
ACTS["FALSE ORDERS"] = function(men)
    if not K.manInTent() then return false, "Put a man in an American HQ first" end
    return Doc.aim("FALSE ORDERS", men, "Click where the bombs should fall")
end
ON_SPOT["FALSE ORDERS"] = function(x, y)
    Doc.sound("b17Flyby")
    for i = 1, B.bombs do -- (its bombs fall 22 seconds after its sound starts, as the game's own: b17Run)
        player.delayedAction[#player.delayedAction + 1] = { action = "createExplosion", timer = 16 + i * 0.45 + randNbr(10) / 20, arg1 = "b17Explosion",
            arg2 = x - B.wide + 2 * B.wide * i / B.bombs + randNbr(80) - 40, arg3 = math.max(20, math.min(700, y + randNbr(2 * B.high) - B.high)), arg4 = 0, arg5 = 0 }
    end
    anounceStuff("A B-17 is on its way. To them!")
end
ACTS["WHAT WAS THAT?"] = function(men) return Doc.aim("WHAT WAS THAT?", men, "Click where they should look") end
ON_SPOT["WHAT WAS THAT?"] = function(x, y)
    local list = {}
    for _, d in ipairs(K.foes()) do if d.pinned == 0 and apart(d, { x = x, y = y }) < B.look then list[#list + 1] = d end end
    if #list == 0 then
        Doc.sound("poop")
        anounceStuff("Nobody is near enough to hear it")
        return false
    end
    table.sort(list, function(a, b) return apart(a, { x = x, y = y }) < apart(b, { x = x, y = y }) end)
    for i = 1, math.min(B.lookers, #list) do
        local d = list[i]
        d.targetx, d.targety, d.temporaryStop = x + randNbr(80) - 40, low(y + randNbr(80) - 40), 0
        if i == 1 then floatyText(d, "What was that?") end
    end
    Doc.sound("fragBounce1")
end

return B
