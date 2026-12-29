-- =========================================================
-- germanSide: what the Fallschirmjäger's own 36 steps do (their words and prices: script_doctrineData.lua). script_doctrine.lua holds the rules and
-- calls in here (Doc.hooks), script_doctrineKit.lua what several units share: the tape, charges, grenades, pins, parachutes.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, Doc, K = G.war, G.doctrine, G.doctrineKit
local H, ACTS, ON_SPOT = Doc.hooks, Doc.ACTS, Doc.ON_SPOT
local mine, squad, standing = Doc.mine, Doc.squad, Doc.standing
local now, apart, up, low = K.now, K.apart, K.up, K.low
local function knows(name) return W.knows(name) end
local function ours() return W.on() and W.unitOf().id == "fj" end

local F = {
    skill = 15, angry = 5, gun = 10, tripod = 15, -- TRENCH SWEEP, FEW AND ANGRY (each man), FG 42 FOR ALL, TRIPOD (at most, 1 for every 2 s)
    groups = 15, fire = 15, around = 30, near = 500, -- TWO GROUPS, COVERING FIRE, ALL AROUND: s; px round the squad
    behind = 480,                    -- JUMP BEHIND IT: px behind the trench
    drop = { near = 180, wide = 480 }, more = 8, two = 2, -- CLOSE TOGETHER (W.DROP's own: 380 and 1000); WHOLE BATTALION
    sleep = 60,                      -- NIGHT JUMP: s
    rations = 30, health = 10, up = 20, stands = 40, -- IRON RATIONS: s, health; GREEN DEVILS: s, and with how much
    few = 4, half = 50,              -- LAST MAGAZINE and WAY OUT: men standing (with 3 it came too late to change anything: plans/doctrine.md); %
    beside = 75, far = 900, nest = 3, tent = 350, tentPin = 10, -- a man beside the gunner; COVERING FIRE: px; GUN NEST: s; NOBODY GETS IN: px, s
}
G.FJ_STEPS = F

-- ---------------------------------------------------------------- the men
H.bonus[#H.bonus + 1] = function(d, want, m)
    if not m or not ours() then return end
    local trench, alive = nil, #standing()
    if knows("TRENCH SWEEP") or d.spec == "gunner" and knows("GUN IN THE TRENCH") then trench = K.inTrench(d) end
    if trench and knows("TRENCH SWEEP") then want.skillBonus = want.skillBonus + Doc.asPercent(d, F.skill) end
    if knows("FEW AND ANGRY") and alive < 6 then want.skillBonus = want.skillBonus + Doc.asPercent(d, F.angry * (6 - alive)) end
    if alive <= F.few then
        if knows("LAST MAGAZINE") then want.bulkBonus, want.burstBonus, want.skillBonus = want.bulkBonus + 50, want.burstBonus + 50, want.skillBonus + 33 end
        if knows("WAY OUT") then want.pinResist, want.damageResist = 100, want.damageResist + F.half end
    end
    if m.groups and now() < m.groups.till then
        if m.groups.front[tostring(d.id)] then want.pinResist, want.moveBonus = 100, want.moveBonus + 33
        else want.bulkBonus, want.burstBonus = want.bulkBonus + 50, want.burstBonus + 50 end
    end
    if knows("FG 42 FOR ALL") and d.weapon.tag == "fg42" then want.skillBonus = want.skillBonus + Doc.asPercent(d, F.gun) end
    if d.spec ~= "gunner" then return end
    local still_ = tonumber(d.gsStill) or 0
    if knows("TRIPOD") then want.skillBonus = want.skillBonus + Doc.asPercent(d, math.min(F.tripod, math.floor(still_ / 2))) end
    if knows("BELT CARRIER") and K.nearest(standing(), d, F.beside) then want.bulkBonus = want.bulkBonus + 66 end
    if knows("LONG BELTS") then want.burstBonus = want.burstBonus + 100 end
    if knows("HIGH GROUND") and K.buildingAt(d.x, d.y) then want.detectBonus = want.detectBonus + 50 end
    if trench and knows("GUN IN THE TRENCH") then want.bulkBonus, want.pinResist = want.bulkBonus + 50, 100 end
    if knows("GUN NEST") and still_ >= F.nest then want.pinResist, want.damageResist, want.bulkBonus = 100, want.damageResist + F.half, want.bulkBonus + 50 end
    if m.coverFire and now() < m.coverFire then want.bulkBonus, want.burstBonus, want.pinResist = want.bulkBonus + 85, want.burstBonus + 50, 100 end
end

-- PLAY DEAD: nothing more happens to a man who is down
local function down(d) return ours() and d.dead ~= 1 and (tonumber(d.health) or 0) > 0 and d.health <= 10 and knows("PLAY DEAD") end
K.unhurt[#K.unhurt + 1] = down
local vanillaHit = soldierHit
function soldierHit(shooter, target, ...)
    if ours() then
        local d = player.deployedTroops[convertedId(target)]
        if mine(d) and down(d) then return end
    end
    return vanillaHit(shooter, target, ...)
end

-- GREEN DEVILS: nine in ten who fall are dead at once, not down, so a wound that would kill puts him down instead, once (a shell right on him, health
-- -999, still kills). H.second gets him up again
local vanillaDeath = death
function death(d, ...)
    if mine(d) and ours() and W.mission() and d.dead == 0 and not d.gsDevil and (tonumber(d.health) or 0) <= 0 and d.health > -900 and knows("GREEN DEVILS") then
        d.health, d.state, d.aim, d.targetPointer, d.onFire, d.noBleed = 6, "dead", 0, 0, 0, 1
        d.targetx, d.targety = d.x, d.y
        return
    end
    return vanillaDeath(d, ...)
end

-- OVER THE WIRE: it slows nobody down and stays where it is (a man who carries a wire cutter isn't caught, but the game takes the wire away)
local vanillaSlowed = slowedDown
function slowedDown(d, ...)
    if mine(d) and ours() and knows("OVER THE WIRE") then
        local wire = {}
        for _, f in ipairs(player.groundType) do if f.name == "entanglement" and f.slowy == "yes" then wire[#wire + 1], f.slowy = f, "no" end end
        local slowed = vanillaSlowed(d, ...)
        for _, f in ipairs(wire) do f.slowy = "yes" end
        return slowed
    end
    return vanillaSlowed(d, ...)
end
local vanillaCut = destroyClosestEntanglement
function destroyClosestEntanglement(d, ...)
    if mine(d) and ours() and d.gsWire and d.spec ~= "engy" and d.spec ~= "sapper" then return end
    return vanillaCut(d, ...)
end

-- ---------------------------------------------------------------- a mission begins
-- what has to be there before the paratroopers are in the air (W.setField makes them): WHOLE BATTALION, CLOSE TOGETHER
local plainField = W.setField
function W.setField(m, ...)
    if not (ours() and m == W.mission() and m.type == "drop") then return plainField(m, ...) end
    local t, D = W.TYPES.drop, W.DROP
    local friends, near, wide = t.friends, D.near, D.wide
    if knows("WHOLE BATTALION") then t.friends = friends + F.more end
    if knows("CLOSE TOGETHER") then D.near, D.wide = F.drop.near, F.drop.wide end
    local results = { pcall(plainField, m, ...) }
    t.friends, D.near, D.wide = friends, near, wide
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

H.start[#H.start + 1] = function(m)
    if not ours() then return end
    m.groups, m.coverFire, m.rationsAt, m.mg = nil, nil, 0, {}
    for _, d in ipairs(squad()) do d.gsFellAt, d.gsDevil = nil, nil end
    for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" then d.gsCaught = nil end end
    local men = standing()
    if #men == 0 then return end
    local x, y = K.middle(men)
    if m.type == "drop" then x, y = m.zone, m.zoneY end -- (they are still in the air)
    if knows("AIR PHOTOS") and m.type == "bunker" then
        K.tape(m)
        for _, b in ipairs(K.bunkers()) do for _, d in ipairs(K.americansIn(b)) do d.flagged = 900 end end
    end
    if knows("LIKE EBEN-EMAEL") and m.type == "bunker" then
        local list = K.bunkers()
        local b = list[randNbr(math.max(1, #list))]
        if b then
            K.gone(function(d) return K.inside(b, d) end)
            K.collapse(b)
        end
    end
    if knows("LUCKY FIND") and #K.tents() == 0 then
        local at = W.TYPES[m.type].at
        W.tent(at and at - 400 or m.type == "drop" and m.zone - 750 or math.floor((W.TYPES[m.type].len or 9000) * 0.35), 200 + randNbr(320))
    end
    if m.type == "drop" then
        if knows("HIDDEN ZONE") then for k = 0, 7 do K.smoke(x + math.cos(k * math.pi / 4) * 240, y + math.sin(k * math.pi / 4) * 220) end end
        if knows("NIGHT JUMP") then for _, d in ipairs(K.foes()) do K.calm(m, d, { near = 350, till = now() + F.sleep }) end end
    elseif knows("WHOLE BATTALION") then
        for k = 1, F.two do W.friend("fj", math.max(60, x - 70), low(y + (k - 1.5) * 160)) end
    end
    if knows("WEAPONS CRATE") then
        -- three different guns out of these, new every mission
        local pool, loot = { "fg42", "stg44", "g43", "mg42", "mp40", "scopedK98", "scopedG43" }, {}
        for i = 1, 3 do loot[i] = "side_" .. table.remove(pool, randNbr(#pool)) end
        K.drop(m, { x = x + 170, y = y + 40, loot = loot })
    end
end

-- NIGHT JUMP: nobody is sent after you in the first minute
local plainClose = W.closeIn
function W.closeIn(m, ...)
    if not ((ours() or Doc.coop()) and m.type == "drop" and m.clock < F.sleep and knows("NIGHT JUMP")) then return plainClose(m, ...) end
    local clock = m.clock
    m.clock = 1 -- (no second on which it sends them)
    local results = { pcall(plainClose, m, ...) }
    m.clock = clock
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- ---------------------------------------------------------------- once a second
H.second[#H.second + 1] = function(m)
    if not ours() or type(m.mg) ~= "table" then return end
    local over = knows("OVER THE WIRE")
    for _, d in ipairs(squad()) do
        if over and (tonumber(d.wireCutter) or 0) == 0 then d.wireCutter, d.gsWire = 1, true
        elseif not over and d.gsWire then d.wireCutter, d.gsWire = 0, nil end
        -- GREEN DEVILS
        if knows("GREEN DEVILS") and d.dead ~= 1 and d.health > 0 and d.health <= 10 and not d.gsDevil then
            d.gsFellAt, d.noBleed = d.gsFellAt or now(), 1
            if now() - d.gsFellAt >= F.up then
                d.gsFellAt, d.gsDevil, d.noBleed, d.called = nil, true, 0, 0
                d.health, d.state, d.pinned, d.stateTimer, d.actionTimer = math.min(d.maxHealth, F.stands), "idle", 0, 0, 0.5
                floatyText(d, "Not yet!")
            end
        elseif up(d) then d.gsFellAt = nil end
        if knows("OLD PARACHUTES") and up(d) and d.health < d.maxHealth / 2 and m.clock % 2 == 0 then d.health = d.health + 1 end
        if knows("FG 42 FOR ALL") and up(d) and d.spec ~= "gunner" and d.weapon.tag ~= "fg42" and (d.primarySwap or "") == "" and d.state ~= "fire" and d.state ~= "proneFire" then
            weaponCreator(d.weapon, "fg42")
        end
        -- QUICK SET-UP
        if knows("QUICK SET-UP") and up(d) and d.spec == "gunner" and d.weapon.class == "lmg" and d.bipod ~= 1 and d.pinned == 0 and (tonumber(d.gsStill) or 0) >= 1 then
            buffer(d, "bipod")
            d.bipod = 1
            Doc.sound("bipodDeploy")
        end
        -- COVERING FIRE and NOBODY GETS IN
        if up(d) and d.spec == "gunner" then
            if m.coverFire and now() < m.coverFire then
                for _, e in ipairs(K.foes()) do
                    if e.x > d.x and math.abs(e.y - d.y) < (e.x - d.x) * 1.4 and apart(e, d) < F.far and los2(d, e) then K.pin(e, 2) e.flagged = math.max(tonumber(e.flagged) or 0, 5) end
                end
            end
            if knows("NOBODY GETS IN") and inHQTent(d) then
                for _, e in ipairs(K.foes()) do
                    if not e.gsCaught and apart(e, d) < F.tent then
                        e.gsCaught = true
                        K.pin(e, F.tentPin)
                    end
                end
            end
        end
    end
    -- IRON RATIONS
    if knows("IRON RATIONS") then
        if m.fight and m.fight > (m.rationsAt or 0) then m.rationsAt = m.fight end
        if now() - (m.rationsAt or 0) >= F.rations then
            m.rationsAt = now()
            for _, d in ipairs(standing()) do d.health = math.min(d.maxHealth, d.health + F.health) end
        end
    end
end

-- ---------------------------------------------------------------- the actions
ACTS["TWO GROUPS"] = function(men, m)
    table.sort(men, function(a, b) return a.x > b.x end)
    m.groups = { till = now() + F.groups, front = {} }
    for i = 1, math.ceil(#men / 2) do
        local d = men[i]
        m.groups.front[tostring(d.id)] = true
        if d.pinned ~= 0 then d.pinned, d.state, d.stateTimer, d.actionTimer = 0, "idle", 0, 0.2 end
        floatyText(d, "Go, go!")
    end
    Doc.second(m)
    return true
end
K.volley("GRENADE RAIN")
ACTS["JUMP BEHIND IT"] = function(_, m)
    if m.type ~= "bunker" then return false, "Only in a Bunker Line" end
    local why = K.tooLate(m)
    if why then return false, why end
    K.jump(m, m.line + F.behind, 360)
    return true
end
ACTS["JUMP ANYWHERE"] = function(men, m)
    local why = K.tooLate(m)
    if why then return false, why end
    return Doc.aim("JUMP ANYWHERE", men, "Click where you want to land")
end
ON_SPOT["JUMP ANYWHERE"] = function(x, y, m)
    local men = standing()
    local why = K.tooLate(m)
    if not why and #men > 0 and x > select(1, K.middle(men)) + K.JUMP.far then why = "Too far for the plane" end
    if not why and x < 400 then why = "Not that far back" end
    if why then
        Doc.sound("poop")
        anounceStuff(why)
        return false
    end
    K.jump(m, x, math.max(170, math.min(550, y)))
end
ACTS["SECOND PLANE"] = function(men) return Doc.aim("SECOND PLANE", men, "Click where they should land") end
ON_SPOT["SECOND PLANE"] = function(x, y, m)
    K.drop(m, { x = math.max(100, x), y = y, men = 3, unit = "fj" })
    spawnAlliedCargo(x - 1500)
    anounceStuff("SECOND PLANE")
end
ACTS["WHISTLE"] = function(men)
    local x, y = K.middle(men)
    local n = 0
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled ~= 1 and up(d) then
            n = n + 1
            local a = n * 2.4
            d.targetx, d.targety = math.max(60, x + math.cos(a) * 130), low(y + math.sin(a) * 130)
        end
    end
    if n == 0 then return false, "There is nobody else" end
    return true
end
ACTS["ALL AROUND"] = function(men)
    local x, y = K.middle(men)
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and up(d) and apart(d, { x = x, y = y }) < F.near then
            buffer(d, "")
            local b = d.buff[#d.buff]
            b.buffType, b.buffTimer, b.damageResist, b.gsLift = "all around", F.around, 33, true
        end
    end
    return true
end
ACTS["COVERING FIRE"] = function(men, m)
    local gunner = false
    for _, d in ipairs(men) do if d.spec == "gunner" then gunner = true end end
    if not gunner then return false, "No gunner is standing" end
    m.coverFire = now() + F.fire
    Doc.second(m)
    return true
end
ACTS["GLIDER"] = function(men, m)
    local x, y = K.middle(men)
    K.drop(m, { x = x + 60, y = y, loot = { "loot_medPack", "loot_medPack", "loot_frag", "loot_frag", "loot_medKit" } })
    return true
end

return F
