-- =========================================================
-- germanSide: what the Luftwaffe's own 36 steps do (their words and prices: script_doctrineData.lua). script_doctrine.lua holds the rules and calls in
-- here (Doc.hooks), script_doctrineKit.lua what several units share. A line elsewhere: HE HOLDS OUT in script_warMissions.lua, RELIEVED EARLY in
-- script_war.lua (W.minutes), FULL TANKS in script_doctrineData.lua (M.LOWER), FLAK UMBRELLA in script_flak.lua; new gun crews: K.crews (script_doctrineVg.lua).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, Doc, K = G.war, G.doctrine, G.doctrineKit
local H, ACTS, ON_SPOT = Doc.hooks, Doc.ACTS, Doc.ON_SPOT
local mine, squad, standing = Doc.mine, Doc.squad, Doc.standing
local now, apart, up, low = K.now, K.apart, K.up, K.low
local function knows(name) return W.knows(name) end
local function ours() return W.on() and W.unitOf().id == "luft" end

local B = {
    after = 950, skill = 45, carry = 30, party = 4, owes = 3, -- RED FLARE: px round the pilot; HE CAN SHOOT; CARRY HIM: s; SEARCH PARTY: men; HE OWES YOU: missions
    marker = 120, second = 9, sirens = 550, down = 10, third = 3, storch = 45, shows = 8, -- MARKER, SECOND PASS: s; SIRENS: px, s; JET PILOTS; ALWAYS ABOVE: every s, for s
    crew = 0.5, barrels = 15, reach = 1300, sooner = 0.5, back = 30, -- SANDBAG RING; BARRELS DOWN: s, px; SPARE BARRELS: s a second; GUN CREW: s
    steady = 220, still = 3, up = 10, lie = 15, half = 50, first = 10, -- STEADY MEN: px, s, skill; LIE LOW: s, %; PATCHED UP: s
    trench = 10, inch = 20, stand = 33, beside = 300, by = 20, -- TRENCH LIFE; NOT AN INCH: s, %; WAITING FOR HIM: px, %
    school = 0.75, own = 0.5, marked = 30,  -- FLIGHT SCHOOL, OUR PILOT: of a call's wait; EARLY WARNING: s
}
G.LUFT_STEPS = B

local function pilotOf(m) if m.type == "pilot" then for _, d in ipairs(player.deployedTroops) do if d.id == m.pilot and up(d) then return d end end end end
local function flak() local list = {} for _, v in ipairs(K.guns()) do if v.tag == "bofor" or v.tag == "m2hb" or v.tag == "pak88" then list[#list + 1] = v end end return list end

K.extra.luft = function(m, t)
    if knows("SEARCH PARTY") then t.friends = t.friends + (m.type == "pilot" and B.party or 1) end
end

-- ---------------------------------------------------------------- the men
H.bonus[#H.bonus + 1] = function(d, want, m)
    if not m or not ours() then return end
    local still_ = tonumber(d.gsStill) or 0
    if knows("STEADY MEN") then
        for _, o in ipairs(standing()) do
            if (tonumber(o.gsStill) or 0) >= B.still and apart(o, d) < B.steady then want.skillBonus = want.skillBonus + Doc.asPercent(d, B.up) break end
        end
    end
    if knows("TRENCH LIFE") and underCover(d) then want.skillBonus = want.skillBonus + Doc.asPercent(d, B.trench) end
    if knows("NOT AN INCH") and still_ >= B.inch then want.damageResist = want.damageResist + B.stand end
    if m.hush and m.hush.by == "LIE LOW" then want.damageResist = want.damageResist + B.half end
    local p = knows("WAITING FOR HIM") and pilotOf(m)
    if p and apart(p, d) < B.beside then want.damageResist = want.damageResist + B.by end
end
-- HELMETS ON: a blast hurts, but it neither pins nor dazes (exploDamageCheck, confuseTroops)
local vanillaBlast = exploDamageCheck
function exploDamageCheck(d, ...)
    if not (mine(d) and ours() and knows("HELMETS ON")) then return vanillaBlast(d, ...) end
    local resist = d.pinResist
    d.pinResist = 100
    local results = { pcall(vanillaBlast, d, ...) }
    d.pinResist = resist
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end
K.lives[#K.lives + 1] = function(_, m)
    if ours() and knows("PATCHED UP") and not m.patched then
        m.patched = true
        return B.first
    end
end

-- ---------------------------------------------------------------- the planes
K.sure[#K.sure + 1] = function(d) return ours() and knows("OLD COMRADES") and K.PLANES[tonumber(d.callID) or 0] and 101 or 0 end
K.called[#K.called + 1] = function(m, d, kind)
    if not ours() or not K.PLANES[kind] then return end
    m.planes = (tonumber(m.planes) or 0) + 1
    if knows("JET PILOTS") and m.planes % B.third == 0 then
        p38Strike(d.callx or d.x + 900, d.cally or 360, 6) -- (your Me 262, as the command ability's)
        anounceStuff("An Me 262 comes along!")
    end
end
local vanillaStrafe, again = alliedStrafe, false
function alliedStrafe(x, ...)
    local results = { vanillaStrafe(x, ...) }
    if ours() and not again and knows("SECOND PASS") then K.later("gsSecondPass", B.second, x) end
    return unpack(results)
end
function gsSecondPass(x)
    again = true
    local ok, err = pcall(alliedStrafe, x)
    again = false
    if not ok then print("[germanSide] the second pass: " .. tostring(err)) end
end
local vanillaBomb = alliedBomb
function alliedBomb(x, ...)
    if ours() and type(x) == "number" and knows("SIRENS") then
        for _, d in ipairs(K.foes()) do if math.abs(d.x - x) < B.sirens then K.pin(d, B.down) end end
        Doc.sound("stukaSound")
    end
    return vanillaBomb(x, ...)
end
-- the Fw 190 that helps by itself, or when called: just in front of the nearest Americans
local function cover(wait)
    local men, near = standing(), nil
    if #men == 0 then return false end
    local front = 0
    for _, d in ipairs(men) do front = math.max(front, d.y < 2000 and d.x or 0) end
    for _, e in ipairs(K.foes()) do if e.x > front + 120 and (not near or e.x < near) then near = e.x end end
    if not near then return false end
    K.strafe(math.max(front + 150, near - 620), wait) -- (its first shell falls up to 500 px further on, the others east of it)
    return true
end
K.onLoud[#K.onLoud + 1] = function(m)
    if ours() and m.owed and cover() then
        m.owed = nil
        anounceStuff("Oberleutnant Falk is above you!")
    end
end

-- ---------------------------------------------------------------- Flak
K.spared[#K.spared + 1] = function(v) return ours() and K.GUNS[v.tag] and knows("SANDBAG RING") and B.crew or 0 end
local function gun(x, y)
    if not knows("THE 88") then return K.gun(nil, x, y) end
    local v = K.gun(spawnPak88, x, y) -- (the game knows it as the enemy's only: yours, and drawn as what it is)
    v.faction, v.gsReal, v.hidden, v.abandonned = "allied", true, 0, 0
    return v
end

-- ---------------------------------------------------------------- a mission begins, and ends
H.start[#H.start + 1] = function(m)
    if not ours() then return end
    m.patched, m.planes, m.barrels, m.carry, m.marker, m.owed = nil, 0, nil, nil, nil, nil
    local war, at, men = player.gsWar, W.TYPES[m.type].at, standing()
    if #men == 0 then return end
    local x = select(1, K.middle(men))
    if (tonumber(war.owes) or 0) > 0 then war.owes, m.owed = war.owes > 1 and war.owes - 1 or nil, true end
    if knows("CLEAR SKY") then player.bcModAxisNoAir = 100 end
    if knows("OWN FLAK") or knows("THE 88") or knows("TWO GUNS") then
        local gx = at and at - 40 or math.max(420, x + 120)
        local places = knows("TWO GUNS") and { 190, 530 } or { 360 }
        for _, y in ipairs(places) do
            gun(gx, y)
            if knows("GUN PIT") then Doc.placed(function() createSandBagWall(gx + 95, y - 45) createSandBagWall(gx + 95, y + 65) end) end
        end
    end
    local p = pilotOf(m)
    if p and knows("HE CAN SHOOT") then
        weaponCreator(p.weapon, "fg42")
        p.skill = (tonumber(p.skill) or 22) + B.skill
    end
end
local plainEnd = W.endDay
function W.endDay(war, kind, won, ...)
    if war == player.gsWar and won and kind == "pilot" and ours() then
        if knows("HE OWES YOU") then war.owes = B.owes end
        if knows("OUR PILOT") then war.ourPilot = true end
        if knows("FLIGHT SCHOOL") then war.flightSchool = true end
    end
    return plainEnd(war, kind, won, ...)
end
K.newcomer[#K.newcomer + 1] = function(d, m)
    if not ours() or not knows("EARLY WARNING") then return end
    d.flagged = B.marked
    if (tonumber(m.warned) or -99) < now() - 5 then
        m.warned = now()
        anounceStuff("More Americans, " .. G.VOLKS_STEPS.where(d.y) .. "!")
    end
end

-- ---------------------------------------------------------------- once a second
H.second[#H.second + 1] = function(m)
    if not ours() or type(m.planes) ~= "number" then return end
    local war, p = player.gsWar, pilotOf(m)
    if p and knows("RED FLARE") then for _, d in ipairs(K.foes()) do if apart(d, p) < B.after then d.flagged = math.max(tonumber(d.flagged) or 0, 3) end end end
    if p and m.carry and now() < m.carry then K.lift(p, "carried", { damageResist = 95, moveBonus = 60, stealth = 100 }) end
    if knows("STEADY MEN") then -- (everybody near him: the computer's men and teammates' too)
        local steady = {}
        for _, o in ipairs(standing()) do if (tonumber(o.gsStill) or 0) >= B.still then steady[#steady + 1] = o end end
        for _, d in ipairs(K.rest("STEADY MEN")) do if K.nearest(steady, d, B.steady) then K.lift(d, "steady men", { skillBonus = Doc.asPercent(d, B.up) }) end end
    end
    if knows("HELMETS ON") then for _, d in ipairs(squad()) do if (tonumber(d.confused) or 0) > 0 then d.confused = 0 end end end
    if m.marker and now() >= m.marker then m.marker, player.alliedFlarex, player.alliedFlarey = nil, -99, -99 end
    if knows("ALWAYS ABOVE") and (m.clock or 0) % B.storch == 5 then
        for _, d in ipairs(K.foes()) do d.flagged = math.max(tonumber(d.flagged) or 0, B.shows) end
        spawnAlliedPlane(player.screenx - 600)
        Doc.sound("alliedCargoSound")
    end
    if war.ourPilot or war.flightSchool then
        K.waits(m, function(k) return (k == 1 and war.ourPilot and B.own or 1) * (war.flightSchool and B.school or 1) end)
    end
    for _, v in ipairs(flak()) do
        if knows("SPARE BARRELS") then v.reloadTimer, v.coaxCoolDown = (tonumber(v.reloadTimer) or 0) - B.sooner, (tonumber(v.coaxCoolDown) or 0) - B.sooner end
        if m.barrels and now() < m.barrels and (tonumber(v.gunner) or 0) > 0 then
            v.coaxCoolDown = 0
            for _, e in ipairs(K.foes()) do
                if apart(e, v) < B.reach then
                    K.pin(e, 2)
                    e.flagged = math.max(tonumber(e.flagged) or 0, 3)
                    if randNbr(100) <= 25 then K.later("createExplosion", randNbr(9) / 10, "flakExplosion", e.x + randNbr(40) - 20) player.delayedAction[#player.delayedAction].arg3 = e.y + randNbr(40) - 20 end
                end
            end
        end
    end
    if knows("GUN CREW") then K.crews(m, B.back) end
end

-- ---------------------------------------------------------------- the actions
ACTS["TOP COVER"] = function()
    if not cover() then return false, "No American is in front of you" end
    anounceStuff("An Fw 190 is coming in!")
    return true
end
ACTS["CARRY HIM"] = function(_, m)
    if m.type ~= "pilot" then return false, "Only with a pilot" end
    if not m.found then return false, "Get to him first" end
    m.carry = now() + B.carry
    Doc.second(m)
    return true
end
ACTS["MARKER"] = function(men) return Doc.aim("MARKER", men, "Click where the bombs should fall") end
ON_SPOT["MARKER"] = function(x, y, m)
    m.marker, player.alliedFlarex, player.alliedFlarey = now() + B.marker, x, y
    K.smoke(x, y)
    K.later("playAlliedStrafeSound", 2)
    K.later("alliedBomb", 7, x)
    anounceStuff("A Stuka has seen your smoke!")
end
ACTS["BARRELS DOWN"] = function(_, m)
    local any = false
    for _, v in ipairs(flak()) do if (tonumber(v.gunner) or 0) > 0 then any = true end end
    if not any then return false, "You have no Flak here" end
    m.barrels = now() + B.barrels
    Doc.second(m)
    return true
end
ACTS["LIE LOW"] = function(_, m)
    K.hush(m, "LIE LOW", 250, B.lie)
    Doc.second(m)
    return true
end
H.again["LIE LOW"] = function(m)
    if not (m.hush and m.hush.by == "LIE LOW") then return false end
    K.speak(m)
    return true
end
H.tip["LIE LOW"] = function(m) return m and m.hush and m.hush.by == "LIE LOW" and "they lie low. Press again, and they shoot." or nil end
ACTS["GROUND CREW"] = function(men)
    local best
    for _, v in ipairs(K.vehicles("allied")) do
        local near = K.nearest(men, v, 220)
        if near and (not best or v.health / math.max(1, v.maxHealth) < best.health / math.max(1, best.maxHealth)) then best = v end
    end
    if not best then return false, "Stand beside a gun or a vehicle first" end
    best.health, best.immobilized, best.stunned = best.maxHealth, 0, 0
    if K.GUNS[best.tag] then best.driver, best.gunner = math.max(1, tonumber(best.driver) or 0), math.max(1, tonumber(best.gunner) or 0) end
    floatyText(best, "As good as new!")
    Doc.sound("buildSound")
    return true
end

return B
