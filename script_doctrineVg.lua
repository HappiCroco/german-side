-- =========================================================
-- germanSide: what the Volksgrenadiers' own 36 steps do (their words and prices: script_doctrineData.lua). script_doctrine.lua holds the rules and
-- calls in here (Doc.hooks), script_doctrineKit.lua what several units share. OWN PAK is a number in script_doctrineData.lua (M.LOWER); THE NEXT ONE
-- and FILL THE GAP bring their man in beside the squad with the Volkssturm's SHORT WAY (script_doctrineVolks.lua).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, Doc, K = G.war, G.doctrine, G.doctrineKit
local H, ACTS, ON_SPOT = Doc.hooks, Doc.ACTS, Doc.ON_SPOT
local mine, squad, standing = Doc.mine, Doc.squad, Doc.standing
local now, apart, up, low = K.now, K.apart, K.up, K.low
local function knows(name) return W.knows(name) end
local function ours() return W.on() and W.unitOf().id == "vg" end

local B = {
    wave = 10, riders = 4, stay = 6, numbers = 3, -- SECOND COMPANY, FIRE AND MOVE, STAY TOGETHER, NUMBERS: men
    better = 8, run = 15, hurrah = 15,     -- RIFLES FOR ALL: skill; RUN AND FIRE, HURRAH!: s
    crowd = 10, round = 350, hidden = 25,  -- TOO MANY OF THEM: men, px, % less damage
    every = 10, come = 2,                  -- MORE ARE COMING
    chance = 70, close = 300, up = 10, heads = 10, far = 900, -- FRESH CRATES: %; UP CLOSE: px, skill; HEADS DOWN!: s, px
    storm = 33, gun = 10, sight = 50,      -- STORM GROUP: %; ONE FOR EACH: skill; NIGHT SIGHTS: % further
    quarter = 0.25, half = 0.5, best = 10, quick = 30, -- OLD HANDS, FRONT SCHOOL; PICK ONE: skill; QUICK LEARNERS: up to this experience
    near = 200, together = 10, next = 2,   -- NOT ALONE: px, skill; THE NEXT ONE: men
    crew = 0.5, longer = 60, back = 30, rockets = 1.5, shells = 3, smoke = 40, -- GUN CREWS; LONG WAR, GUN CLASS: s; MORE ROCKETS; GUN, THERE!; SMOKE LINE: every so many s
}
G.VG_STEPS = B
local RIFLES = { stg44 = true, irstg44 = true, mp40 = true, m38 = true, fg42 = true }

K.extra.vg = function(m, t)
    if m.type ~= "blitz" then return end
    if knows("SECOND COMPANY") then t.more = { [60] = B.wave, [150] = B.wave } end
end

-- ---------------------------------------------------------------- the men
H.bonus[#H.bonus + 1] = function(d, want, m)
    if not m or not ours() then return end
    if m.run and now() < m.run then want.moveBonus, want.pinResist, want.bulkBonus = want.moveBonus + 50, 100, want.bulkBonus + 75 end
    if m.hurrah and now() < m.hurrah then want.moveBonus, want.pinResist = want.moveBonus + 33, 100 end
    if knows("LONG BURSTS") then want.burstBonus = want.burstBonus + 50 end
    if knows("UP CLOSE") and K.nearest(K.foes(), d, B.close) then want.skillBonus = want.skillBonus + Doc.asPercent(d, B.up) end
    if knows("STORM GROUP") and (tonumber(d.moving) or 0) == 1 and RIFLES[d.weapon.tag] then want.damageResist = want.damageResist + B.storm end
    if knows("ONE FOR EACH") and (d.weapon.tag == "stg44" or d.weapon.tag == "irstg44") then want.skillBonus = want.skillBonus + Doc.asPercent(d, B.gun) end
    if knows("NIGHT SIGHTS") and d.weapon.tag == "irstg44" then want.detectBonus = want.detectBonus + B.sight end
    if knows("NOT ALONE") then
        local n = 0
        for _, o in ipairs(standing()) do if o ~= d and apart(o, d) < B.near then n = n + 1 end end
        if n >= 2 then want.skillBonus = want.skillBonus + Doc.asPercent(d, B.together) end
    end
    if knows("TOO MANY OF THEM") then
        local n = 0
        for _, o in ipairs(player.deployedTroops) do if o.faction == "allied" and up(o) and apart(o, d) < B.round then n = n + 1 end end
        if n >= B.crowd then want.damageResist = want.damageResist + B.hidden end
    end
end
local vanillaXp = giveXp
function giveXp(d, xp, ...)
    if mine(d) and ours() and type(xp) == "number" and (tonumber(d.xp) or 0) < B.quick and knows("QUICK LEARNERS") then xp = xp * 2 end
    return vanillaXp(d, xp, ...)
end

-- a new man: FRESH CRATES as he is given his gun, the rest the first time he is seen
local plainGroup = G.applyGroup
function G.applyGroup(d, g, ...)
    local guns = mine(d) and ours() and type(g) == "table" and g == W.UNIT.vg.change and knows("FRESH CRATES") and g.guns
    if not guns then return plainGroup(d, g, ...) end
    local chance = guns.chance
    guns.chance = B.chance
    local results = { pcall(plainGroup, d, g, ...) }
    guns.chance = chance
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end
H.newman[#H.newman + 1] = function(d)
    if not ours() then return end
    local sum, n, place = 0, 0, nil
    for i, o in ipairs(Doc.six()) do
        if o == d then place = i elseif mine(o) and not o.gsNew and up(o) then sum, n = sum + (tonumber(o.xp) or 0), n + 1 end
    end
    local share = knows("FRONT SCHOOL") and B.half or knows("OLD HANDS") and B.quarter
    if share and n > 0 then Doc.school(d, math.floor(sum / n * share)) end
    if knows("PICK ONE") then d.skill = (tonumber(d.skill) or 30) + B.best end
    local guns = player.gsWar.guns
    if knows("HAND ME THAT") and place and type(guns) == "table" and guns[tostring(place)] then weaponCreator(d.weapon, guns[tostring(place)]) end
end

-- ---------------------------------------------------------------- guns
K.spared[#K.spared + 1] = function(v) return ours() and K.GUNS[v.tag] and knows("GUN CREWS") and B.crew or 0 end
local plainSalvo = G.nebelSalvo
function G.nebelSalvo(x, y, shooter, count, ...)
    if ours() and knows("MORE ROCKETS") then count = math.floor((count or G.RADIO.salvo) * B.rockets) end
    return plainSalvo(x, y, shooter, count, ...)
end
-- a gun or vehicle of yours that is new here
local function came(v, m)
    local called = (tonumber(v.operationalTimer) or 999) < 999 and (m.clock or 0) > 0 -- (999 and more: it stays)
    if called and knows("LONG WAR") and not v.gsLonger then v.operationalTimer, v.gsLonger = v.operationalTimer + B.longer, true end -- (gsLonger: once, whoever has it)
    if called and K.GUNS[v.tag] and knows("UP FRONT") then
        local men = standing()
        if #men > 0 then
            local x, y = K.middle(men)
            v.x, v.y = math.max(v.x, x - 170), low(y + 130)
            v.targetx, v.targety = v.x, v.y
        end
    end
    if v.tag == "landMattress" and knows("MORE ROCKETS") and (tonumber(v.maxRockets) or 0) > 0 and not v.gsRockets then
        v.gsRockets = true
        v.maxRockets = math.floor(v.maxRockets * B.rockets)
        v.rockets = math.min(v.maxRockets, math.floor((tonumber(v.rockets) or 0) * B.rockets))
    end
end
-- a gun whose crew is dead gets a new one (GUN CLASS; the Luftwaffe's GUN CREW)
function K.crews(m, seconds)
    for _, v in ipairs(K.guns()) do
        if (tonumber(v.driver) or 0) + (tonumber(v.gunner) or 0) > 0 then v.gsEmpty = nil
        elseif not v.gsEmpty then v.gsEmpty = now()
        elseif now() - v.gsEmpty >= seconds then
            v.gsEmpty, v.driver, v.gunner, v.abandonned, v.stunned = nil, 1, 1, 0, 0
            floatyText(v, "A new crew!")
        end
    end
end

-- ---------------------------------------------------------------- a mission begins, and ends
H.start[#H.start + 1] = function(m)
    if not ours() then return end
    m.run, m.hurrah, m.dead, m.reserve = nil, nil, 0, 0
    for _, d in ipairs(player.deployedTroops) do d[Doc.mark("gsCounted")] = nil end
    local here = Doc.mark("gsHere") -- (each player looks for himself: one without LONG WAR took it from the next, until 2026-12-29)
    for _, v in ipairs(player.deployedVehicles) do v[here] = true end
    local t, at, men = W.TYPES[m.type], W.TYPES[m.type].at, standing()
    local x = #men > 0 and select(1, K.middle(men)) or 100
    if m.type == "blitz" and knows("ANOTHER STUG") then
        spawnM10()
        player.deployedVehicles[#player.deployedVehicles].operationalTimer = 1200
        player.deployedVehicles[#player.deployedVehicles][here] = true
    end
    if m.type == "blitz" and knows("FIRE AND MOVE") then K.come(B.riders, "vg", 160) end
    if m.type ~= "blitz" and knows("NUMBERS") then K.come(B.numbers, "vg", at and at - 90 or 60) end
    if player.gsWar.company then
        player.gsWar.company = nil
        K.come(B.stay, "vg", at and at - 90 or 60)
        anounceStuff("The men from the Blitz are still with you")
    end
    if knows("THE NEXT ONE") then Doc.reserve(m, B.next) end
    if knows("GUNS FOR EVERYONE") then
        for k, name in ipairs({ "side_stg44", "side_g43", "side_mp40" }) do K.loot(name, x + 110 + k * 64, low(330 + (k % 2) * 56)) end
    end
    if knows("PAK FRONT") then K.gun(spawnM5, at and at + 60 or math.max(420, x + 120), 360)[here] = true end
end
local plainEnd = W.endDay
function W.endDay(war, kind, won, ...)
    if war == player.gsWar and won and kind == "blitz" and knows("STAY TOGETHER") then war.company = true end
    return plainEnd(war, kind, won, ...)
end

-- ---------------------------------------------------------------- once a second
H.second[#H.second + 1] = function(m)
    if not ours() or type(m.dead) ~= "number" then return end
    player.gsWar.guns = type(player.gsWar.guns) == "table" and player.gsWar.guns or {}
    for i, d in ipairs(Doc.six()) do
        if up(d) and not d.gsNew and (d.primarySwap or "") == "" then player.gsWar.guns[tostring(i)] = d.weapon.tag end
    end
    local sights = 0
    for _, d in ipairs(standing()) do if d.weapon.tag == "irstg44" then sights = sights + 1 end end
    for _, d in ipairs(standing()) do
        local calm = (d.primarySwap or "") == "" and d.state ~= "fire" and d.state ~= "proneFire" and d.spec ~= "gunner" and d.spec ~= "sniper"
        if knows("NIGHT SIGHTS") and sights < 2 and calm and d.weapon.tag ~= "irstg44" then
            weaponCreator(d.weapon, "irstg44")
            sights = sights + 1
        elseif knows("ONE FOR EACH") and calm and not RIFLES[d.weapon.tag] or knows("ONE FOR EACH") and calm and d.weapon.tag ~= "stg44" and d.weapon.tag ~= "irstg44" then weaponCreator(d.weapon, "stg44") end
    end
    if m.type == "blitz" and knows("RIFLES FOR ALL") then
        for _, d in ipairs(K.others()) do
            if d.gsWarMan and not d.gsRifle then
                d.gsRifle, d.skill = true, (tonumber(d.skill) or 22) + B.better
                weaponCreator(d.weapon, "stg44")
            end
        end
    end
    local mark = Doc.mark("gsCounted")
    for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" and d.dead == 1 and not d[mark] then d[mark], m.dead = true, m.dead + 1 end end
    if m.type == "blitz" and knows("MORE ARE COMING") and math.floor(m.dead / B.every) > m.reserve then
        m.reserve = m.reserve + 1
        K.come(B.come, "vg")
        anounceStuff("More of our men are coming up!")
    end
    if m.type == "blitz" and knows("SMOKE LINE") and (m.clock or 0) % B.smoke == 20 then
        local front = 0
        for _, d in ipairs(standing()) do front = math.max(front, d.x) end
        if front > 0 then for k = 0, 5 do K.smoke(front + 520, 70 + k * 115) end end
    end
    if m.hurrah and now() < m.hurrah then
        for _, d in ipairs(K.rest()) do K.lift(d, "hurrah", { moveBonus = 33, pinResist = 100 }) end
    end
    local here = Doc.mark("gsHere")
    for _, v in ipairs(K.vehicles("allied")) do
        if not v[here] then
            v[here] = true
            came(v, m)
        end
    end
    if knows("GUN CLASS") then K.crews(m, B.back) end
end

-- ---------------------------------------------------------------- the actions
ACTS["RUN AND FIRE"] = function(men, m)
    m.run = now() + B.run
    for _, d in ipairs(men) do if d.pinned ~= 0 then d.pinned, d.state, d.stateTimer, d.actionTimer = 0, "idle", 0, 0.2 end end
    Doc.second(m)
    return true
end
ACTS["HURRAH!"] = function(_, m)
    m.hurrah = now() + B.hurrah
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and up(d) and d.y < 2000 then
            if d.pinned ~= 0 then d.pinned, d.state, d.stateTimer, d.actionTimer = 0, "idle", 0, 0.2 end
            d.targetx = d.x + 500
            d.gsAttack = now() + B.hurrah -- (nobody calls him back to his place meanwhile: script_warFriends.lua)
        end
    end
    Doc.second(m)
    return true
end
ACTS["HEADS DOWN!"] = function(men)
    local n = 0
    for _, e in ipairs(K.foes()) do
        for _, d in ipairs(men) do
            if e.x > d.x and apart(e, d) < B.far and los2(d, e) then
                K.pin(e, B.heads)
                n = n + 1
                break
            end
        end
    end
    if n == 0 then return false, "Nobody is in front of them" end
    return true
end
ACTS["FILL THE GAP"] = function()
    local gap = false
    for _, d in ipairs(Doc.six()) do if d.dead == 1 then gap = true end end
    if not gap then return false, "Nobody is dead" end
    if W.ctx then -- (co-op fills nobody's place: one of the computer's comes)
        local x, y = K.middle(standing())
        W.friend("vg", math.max(320, x - 60), low(y + 40))
        return true
    end
    player.bcModReplacement = (tonumber(player.bcModReplacement) or 0) + 1
    G.VOLKS_STEPS.short = true
    local ok, err = pcall(bcReplacement)
    G.VOLKS_STEPS.short = nil
    if not ok then print("[germanSide] FILL THE GAP: " .. tostring(err)) return false end
    return true
end
ACTS["SANDBAGS"] = function(men) return Doc.aim("SANDBAGS", men, "Click where the sandbags should lie") end
ON_SPOT["SANDBAGS"] = function(x, y)
    Doc.placed(createSandBagWall, x, low(y))
    Doc.sound("buildSound")
end
ACTS["GUN, THERE!"] = function(men)
    if #K.guns() + #K.tanks() == 0 then return false, "You have no gun here" end
    return Doc.aim("GUN, THERE!", men, "Click where they should fire")
end
ON_SPOT["GUN, THERE!"] = function(x, y)
    local seen = {}
    for _, list in ipairs({ K.guns(), K.tanks() }) do
        for _, v in ipairs(list) do
            if not seen[v] and (tonumber(v.gunner) or 0) > 0 then
                seen[v] = true
                for i = 1, B.shells do
                    K.later("createExplosion", 0.8 + i * 0.9 + randNbr(8) / 10, v.tag == "howitzer" and "howitzerExplosion" or "pakExplosion", x + randNbr(110) - 55)
                    player.delayedAction[#player.delayedAction].arg3 = low(y + randNbr(110) - 55)
                end
                floatyText(v, "Feuer!")
            end
        end
    end
    Doc.sound("callAccepted")
end

return B
