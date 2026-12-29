-- =========================================================
-- germanSide: what the Wehrmacht's own 36 steps do (their words and prices: script_doctrineData.lua), and its trait: TWO OF A KIND, promised to the
-- owner on 2026-12-23. script_doctrine.lua holds the rules and calls in here (Doc.hooks), script_doctrineKit.lua what several units share: more
-- men in a mission (K.extra), your tanks (K.spared), the radio (K.called, K.sure, K.waits), wounds that would kill (K.lives).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, Doc, K = G.war, G.doctrine, G.doctrineKit
local H, ACTS, ON_SPOT = Doc.hooks, Doc.ACTS, Doc.ON_SPOT
local mine, squad, standing = Doc.mine, Doc.squad, Doc.standing
local now, apart, up, low = K.now, K.apart, K.up, K.low
local function knows(name) return W.knows(name) end
local function ours() return W.on() and W.unitOf().id == "wehr" end

local B = {
    more = 6, company = 8, riders = 4,     -- MORE OF US, EVERY ATTACK, TANK RIDERS: men
    keep = 25, follow = 20,                -- KEEP UP: %; FOLLOW ME!: s
    kills = 5, each = 2, most = 10,        -- MOMENTUM
    xp = 1.5, brother = 10, green = 20, veteran = 40, near = 300, six = 10, -- OLD SOLDIERS, BIG BROTHER (experience, px), ALL SIX
    line = 50, tight = 0.4, sooner = 0.75, -- CLEAR LINE: %; KNOWN GROUND: how far a shell still strays; SPARE BATTERY
    flare = 450, burns = 30, walk = 12, scout = 1100, -- FLARE: px, s; WALKING FIRE: shells; SCOUT AND GUNS: px
    spared = 1 / 3, beside = 160, command = 260, lead = 10, side = 20, tank = 250, -- GOOD ENGINES; SIDE BY SIDE: px, %; COMMAND TANK: px, skill; TANK RADIO: px
    repair = 3, loaders = 0.5, drive = 60, -- FIELD WORKSHOP: health a second; GOOD LOADERS: s a second; TANK, HERE!: s
    baptism = 10,                          -- BAPTISM OF FIRE: experience
}
G.WEHR_STEPS = B

-- the trait: the game makes every American a better shot for two men of one role (skillCreep, urb_engine.lua ~40182), except against them
local vanillaCreep = skillCreep
function skillCreep(...)
    if ours() or Doc.coop() and Doc.co.anyone("wehr") then return 0 end -- (in co-op one Wehrmacht player is enough: it is counted over everybody's men)
    return vanillaCreep(...)
end

-- ---------------------------------------------------------------- what a mission has more of
K.extra.wehr = function(m, t)
    if m.type == "blitz" then
        if knows("MORE OF US") then t.friends = t.friends + B.more end
        if knows("SECOND WAVE") then t.more = { [30] = 5, [75] = 5 } end
    elseif m.type == "counter" and knows("EVERY ATTACK") then t.friends = t.friends + B.company end
end

-- ---------------------------------------------------------------- the men
H.bonus[#H.bonus + 1] = function(d, want, m)
    if not m or not ours() then return end
    if m.follow and now() < m.follow then want.pinResist, want.moveBonus = 100, want.moveBonus + 33 end
    if knows("MOMENTUM") then want.skillBonus = want.skillBonus + Doc.asPercent(d, math.min(B.most, math.floor((m.killed or 0) / B.kills) * B.each)) end
    if knows("ALL SIX") and #standing() >= 6 then want.skillBonus = want.skillBonus + Doc.asPercent(d, B.six) end
    if knows("BIG BROTHER") and (tonumber(d.xp) or 0) < B.green then
        for _, o in ipairs(standing()) do
            if o ~= d and (tonumber(o.xp) or 0) >= B.veteran and apart(o, d) < B.near then want.skillBonus = want.skillBonus + Doc.asPercent(d, B.brother) break end
        end
    end
    if knows("SIDE BY SIDE") and K.nearTank(d, B.beside) then want.damageResist = want.damageResist + B.side end
    if knows("COMMAND TANK") and K.nearTank(d, B.command) then want.skillBonus = want.skillBonus + Doc.asPercent(d, B.lead) end
end
local vanillaXp = giveXp
function giveXp(d, xp, ...)
    if mine(d) and ours() and knows("OLD SOLDIERS") and type(xp) == "number" then xp = xp * B.xp end
    return vanillaXp(d, xp, ...)
end

-- FIELD HOSPITAL: the first one of a mission; NOBODY LEFT BEHIND: every man once. He lies there until a medic comes, or you win
K.lives[#K.lives + 1] = function(d, m)
    if not ours() then return end
    if knows("NOBODY LEFT BEHIND") and not d.gsSpared then
        d.gsSpared = true
        return math.huge
    end
    if knows("FIELD HOSPITAL") and not m.hospital then
        m.hospital = true
        return math.huge
    end
end

-- SECOND TRADE: the man nearest to a fallen gunner, medic, officer, scout or signaller takes his place until the mission is over
local TRADES = { gunner = true, medic = true, officer = true, scout = true, comms = true }
local function trade(m, fallen)
    local free = {}
    for _, d in ipairs(standing()) do if not TRADES[d.spec] and not d.gsTrade then free[#free + 1] = d end end
    local d = K.nearest(free, fallen)
    if not d then return end
    d.gsTrade, d.spec = d.spec == "" and "none" or d.spec, fallen.spec
    if fallen.spec == "gunner" then
        d.gsTradeGun = d.weapon.tag
        weaponCreator(d.weapon, fallen.weapon and fallen.weapon.class == "lmg" and fallen.weapon.tag or "mg42")
        d.targetOpportunities = {}
    end
    anounceStuff((d.name or "Somebody") .. " takes over for " .. (fallen.name or "him"))
end
local function back(d) -- his own again
    if not d.gsTrade then return end
    d.spec = d.gsTrade ~= "none" and d.gsTrade or ""
    if d.gsTradeGun then weaponCreator(d.weapon, d.gsTradeGun) end
    d.gsTrade, d.gsTradeGun = nil, nil
end

-- ALL TWELVE: what a role gave him goes with it (specClick, urb_engine.lua ~2499)
local GAVE = {
    light = function(d) d.speed = d.speed - 10 end, gunner = function(d) d.speed, d.detectRange = d.speed + 10, d.detectRange - 200 end,
    medic = function(d) d.skill = d.skill + 15 end, comms = function(d) d.speed = d.speed + 10 end, engy = function(d) d.mineDetectRange = d.mineDetectRange / 3 end,
    sapper = function(d) d.mineDetectRange = d.mineDetectRange / 3 end, scout = function(d) d.detectRange = d.detectRange / 2 end, sniper = function(d) d.skill = d.skill - 15 end,
    commando = function(d) d.hthDamage, d.maxHealth = d.hthDamage - 25, d.maxHealth - 20 d.health = math.min(d.health, d.maxHealth) end,
}
function B.forget(d)
    back(d)
    if GAVE[d.spec] then GAVE[d.spec](d) end
    d.spec, d.promo = "", (tonumber(d.promo) or 0) + 1 -- (the game asks for one when it opens the list of roles)
end

-- ---------------------------------------------------------------- the radio
K.sure[#K.sure + 1] = function(d)
    if not ours() then return 0 end
    if knows("TANK RADIO") and K.nearTank(d, B.tank) then return 101 end
    return knows("CLEAR LINE") and B.line or 0
end
K.called[#K.called + 1] = function(m) if ours() then m.calls = (m.calls or 0) + 1 end end
-- your guns' barrage (a signaller's, RUNNER's): the game lets every shell stray up to 250 px from the last one
local vanillaBarrage = alliedArtyPrefire
function alliedArtyPrefire(x, y, ...)
    if not (ours() and W.mission()) then return vanillaBarrage(x, y, ...) end
    local m, list = W.mission(), player.delayedAction
    local first = #list
    local results = { vanillaBarrage(x, y, ...) }
    if knows("WHOLE REGIMENT") and not m.regiment then
        m.regiment = true
        vanillaBarrage(x, y, ...)
        anounceStuff("The whole regiment fires!")
    end
    if knows("SCOUT AND GUNS") then
        for _, d in ipairs(standing()) do if d.spec == "scout" then vanillaBarrage(x, y, ...) break end end
    end
    if knows("KNOWN GROUND") then
        for i = first + 1, #list do
            local a = list[i]
            if a.action == "alliedArtyFire" then a.arg1, a.arg2 = x + (a.arg1 - x) * B.tight, y + (a.arg2 - y) * B.tight end
        end
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- with the tanks
K.spared[#K.spared + 1] = function(v)
    if not ours() or not K.isTank(v) then return 0 end
    if knows("IRON FIST") and not v.gsFist then
        v.gsFist = true
        return true
    end
    return knows("GOOD ENGINES") and B.spared or 0
end

-- ---------------------------------------------------------------- a mission begins, and ends
H.start[#H.start + 1] = function(m)
    if not ours() then return end
    m.follow, m.killed, m.hospital, m.calls, m.regiment, m.drive, m.flares = nil, 0, nil, 0, nil, nil, {}
    for _, d in ipairs(squad()) do d.gsSpared = nil back(d) end
    for _, d in ipairs(player.deployedTroops) do d[Doc.mark("gsCounted")] = nil end
    local t = W.TYPES[m.type]
    if t.tanks and knows("TWO TANKS") then
        spawnM10()
        player.deployedVehicles[#player.deployedVehicles].operationalTimer = 1200
    end
    if t.tanks and knows("TANK RIDERS") then K.come(B.riders, "wehr", 160) end
end
local plainEnd = W.endDay
function W.endDay(war, kind, won, ...)
    if war ~= player.gsWar or not ours() then return plainEnd(war, kind, won, ...) end
    for _, d in ipairs(squad()) do back(d) end
    if won and kind == "blitz" and knows("BAPTISM OF FIRE") then for _, d in ipairs(standing()) do vanillaXp(d, B.baptism) end end
    local before = war.front
    local results = { plainEnd(war, kind, won, ...) }
    if won and kind == "blitz" and knows("BREAKTHROUGH") then war.front = math.max(5, war.front - (before - war.front)) end
    return unpack(results)
end

-- ---------------------------------------------------------------- once a second
H.second[#H.second + 1] = function(m)
    if not ours() or type(m.flares) ~= "table" then return end
    local mark = Doc.mark("gsCounted")
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and d.dead == 1 and not d[mark] then d[mark], m.killed = true, (m.killed or 0) + 1 end
        if mine(d) and TRADES[d.spec] and not up(d) and not d.gsLeft then
            d.gsLeft = true
            if knows("SECOND TRADE") then trade(m, d) end
        elseif mine(d) and up(d) then d.gsLeft = nil end
    end
    if m.type == "blitz" and knows("KEEP UP") then for _, d in ipairs(K.others()) do K.lift(d, "keeps up", { moveBonus = B.keep }) end end
    if knows("SIDE BY SIDE") then for _, d in ipairs(K.rest("SIDE BY SIDE")) do if K.nearTank(d, B.beside) then K.lift(d, "beside the tank", { damageResist = B.side }) end end end
    if knows("SPARE BATTERY") or knows("TWO AT ONCE") then K.waits(m, function() return knows("SPARE BATTERY") and B.sooner or 1 end, knows("TWO AT ONCE")) end
    for i = #m.flares, 1, -1 do
        local f = m.flares[i]
        if now() >= f.till then table.remove(m.flares, i)
        else
            for _, d in ipairs(K.foes()) do
                if apart(d, f) < B.flare then
                    d.flagged = math.max(tonumber(d.flagged) or 0, 3)
                    if hasBuffByTag("stealth", d) or hasBuffByTag("camo", d) then unstealth(d) end
                end
            end
        end
    end
    for _, v in ipairs(K.tanks()) do
        if knows("FIELD WORKSHOP") and (tonumber(v.moving) or 0) == 0 and v.health < (tonumber(v.maxHealth) or 0) then v.health = math.min(v.maxHealth, v.health + B.repair) end
        if knows("GOOD LOADERS") then v.reloadTimer, v.coaxCoolDown = (tonumber(v.reloadTimer) or 0) - B.loaders, (tonumber(v.coaxCoolDown) or 0) - B.loaders end
    end
    if m.drive then -- TANK, HERE!: the game sends it where it likes otherwise
        for _, v in ipairs(K.tanks()) do if v.id == m.drive.id then v.targetx, v.targety, v.temporaryStop = m.drive.x, m.drive.y, math.min(tonumber(v.temporaryStop) or 0, 1) end end
        if now() >= m.drive.till then m.drive = nil end
    end
end

-- ---------------------------------------------------------------- the actions
ACTS["SMOKE SHELLS"] = function(men) return Doc.aim("SMOKE SHELLS", men, "Click where the wall of smoke should be") end
ON_SPOT["SMOKE SHELLS"] = function(x)
    for k = 0, 7 do K.smoke(x, 25 + k * 95) end
    Doc.sound("callAccepted")
end
ACTS["FOLLOW ME!"] = function(men, m)
    m.follow = now() + B.follow
    for _, d in ipairs(men) do if d.pinned ~= 0 then d.pinned, d.state, d.stateTimer, d.actionTimer = 0, "idle", 0, 0.2 end end
    Doc.second(m)
    return true
end
ACTS["MEDIC!"] = function(men)
    local medic, any = false, false
    for _, d in ipairs(men) do if d.spec == "medic" then medic = true end end
    if not medic then return false, "No medic is standing" end
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.dead ~= 1 and (tonumber(d.health) or 0) > 0 and d.health <= 10 then
            K.rise(d)
            any = true
        end
    end
    if not any then return false, "Nobody is down" end
    return true
end
ACTS["ALL TWELVE"] = function(men) return Doc.aim("ALL TWELVE", men, "Click the man who should learn another role") end
ON_SPOT["ALL TWELVE"] = function(x, y)
    local d = K.nearest(standing(), { x = x, y = y }, 60)
    if not d or d.spec == "" then
        Doc.sound("poop")
        anounceStuff(d and "He has no role yet" or "Nobody of yours stands there")
        return false
    end
    B.forget(d)
    Doc.sound("buffSound")
    anounceStuff((d.name or "He") .. " can learn a new role now")
end
ACTS["FLARE"] = function(men) return Doc.aim("FLARE", men, "Click where the flare should burn") end
ON_SPOT["FLARE"] = function(x, y, m)
    m.flares[#m.flares + 1] = { x = x, y = y, till = now() + B.burns }
    Doc.sound("flareDrop")
    Doc.second(m)
end
ACTS["EVERYBODY CALLS"] = function(men) return Doc.aim("EVERYBODY CALLS", men, "Click where the Fw 190 should strafe") end
ON_SPOT["EVERYBODY CALLS"] = function(x)
    K.strafe(x)
    Doc.sound("callAccepted")
    anounceStuff("An Fw 190 is coming in!")
end
ACTS["WALKING FIRE"] = function(men)
    local front = 0
    for _, d in ipairs(men) do front = math.max(front, d.x) end
    for i = 1, B.walk do K.later("createExplosion", 5 + i * 1.6, "artyExplosion", front + 330 + i * 85) player.delayedAction[#player.delayedAction].arg3 = 60 + randNbr(600) end
    Doc.sound("callAccepted")
    return true
end
ACTS["TANK, HERE!"] = function(men)
    if #K.tanks() == 0 then return false, "You have no tank here" end
    return Doc.aim("TANK, HERE!", men, "Click where the tank should drive")
end
ON_SPOT["TANK, HERE!"] = function(x, y, m)
    local v = K.nearest(K.tanks(), { x = x, y = y })
    if not v then return false end
    m.drive = { id = v.id, x = x, y = low(y), till = now() + B.drive }
    v.targetx, v.targety, v.temporaryStop, v.targetPointer = x, low(y), 0, 0
    floatyText(v, "Panzer, vorwärts!")
end

return B
