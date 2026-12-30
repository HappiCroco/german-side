-- =========================================================
-- germanSide: the Americans' men with a job (plans/us-side.md, step 2; agreed with the owner, 2026-12-25)
-- One of each at a time, two of the first two from wave 60. They are men of the wave, not more men: a plain rifleman who came
-- with it gets the job. The medic and mortarman have kits in script_jobLooks.lua. The radio operator wears the standard GI uniform.
-- 1. The medic goes to a wounded American (1 to 10 health) and has him on his feet again after MEDIC.tend seconds, each man
--    once; and with him near one man in three who would be dead is only wounded. With nobody to help he keeps behind the others. The game's own medic (spec "medic") only gives a health point
--    now and then, and does not walk to anyone in Classic.
-- 2. The mortarman stays MORTAR.place px from your line and fires as the game lets an attacker with a mortar: at men he can't
--    see too, 400 to 1000 px away, never from under a roof, a net or a tree. Never at one in or by a hedge or a bush whom nobody
--    sees (script_build.lua G.mortarTarget). 3 shells, and 3 more with every wave.
-- 3. The radio operator, whatever the size of your army (from wave RADIO_OP.from): the same planes and shells that a big army brings
--    (script_crowd.lua G.CROWD_CALLS), but his own and besides those (owner, 2026-12-30: "extra calls that should not count towards the
--    max calls"): one a wave, two from wave RADIO_OP.twice. He makes them one by one, standing still with the handset for RADIO_OP.call seconds
--    each. Pin him and he has to start again; kill or take him and there are none until the next one comes, RADIO_OP.again waves later at the soonest.
-- Host only in co-op, and never copied there (coopSide: script_usOfficers.lua G.sendIntel).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.MEN = { second = 60 }
G.MEDIC = { from = 10, chance = 40, see = 700, yours = 150, reach = 30, tend = 5, heals = 0.6, behind = 200, near = 600, saves = 35 }
-- oneIn: each rifleman who arrives (owner, 2026-12-27: "like 1 in 1,000 because he is pretty oppressive ... 3 potential
-- moments of insta-killing a soldier"; until then 30% a wave, so one was nearly always there)
G.MORTARMAN = { from = 15, oneIn = 1000, place = 750, slack = 200 }
G.RADIO_OP = { place = 900, slack = 250, reach = 1350, first = 3, gap = 12, call = 4, from = 20, twice = 100, again = 2 }

local function on()
    if not (G.active and G.active() and type(player) == "table" and player.gameType == 1 and player.mnb2SubGame ~= 8
        and type(player.deployedTroops) == "table") then return false end
    local coop = rawget(_G, "mnbCoop")
    return not (type(coop) == "table" and type(coop.battle) == "table" and coop.battle.viewing)
end

local function american(d) return d.faction == "axis" and d.dead == 0 and (tonumber(d.health) or 0) > 10 and not d.gsCaptured end
local function yours(d) return d.faction == "allied" and d.dead == 0 and (tonumber(d.health) or 0) > 10 end
local function far(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function say(d, text) if floatyText then floatyText(d, text) end end
local function free(d) return not d.gsRout and (tonumber(d.onFire) or 0) == 0 and d.coopSide ~= "L" end
local function sound(name, d)
    local s = rawget(_G, name)
    if not (s and s.clone) then return end
    s = s:clone()
    if s.setVolume and stepScale then s:setVolume(stepScale(d)) end
    s:play()
end

-- he stays at (x, y), whatever the game's brain thinks (its next move waits for patrolTimer)
function G.keepPost(d, x, y)
    d.targetx, d.targety = x, y
    d.patrolTimer = math.max(tonumber(d.patrolTimer) or 0, 3)
    if (tonumber(d.momentum) or 0) > 0 then d.momentum = 0 end
end

function G.roleMen(role)
    local list = {}
    for _, d in ipairs(player.deployedTroops) do if d.gsRole == role and american(d) then list[#list + 1] = d end end
    return list
end

-- ---------------------------------------------------------------- who gets a job
local function plain(d)
    return american(d) and d.tag == "axis" and (d.spec == nil or d.spec == "") and d.coopSide ~= "L" and not d.coopSpecial and not d.modularVariant
        and d.pionier ~= 1 and not (d.gsRole or d.gsCrowd or d.gsIntel or d.gsEngineer or d.gsTankHunter or d.gsGunner or d.gsUsCommando
            or d.gsEliteKit or d.gsRout or d.gsRogue or d.gsPostX)
        and (tonumber(d.shrek) or 0) == 0 and (tonumber(d.faust) or 0) == 0
end
G.plainAmerican = plain

local function job(d, role, spec)
    d.gsRole, d.spec, d.gsEliteRolled = role, spec, true
    if type(d.morale) == "number" then d.morale = math.max(d.morale, 60) end
    if type(weaponCreator) == "function" and type(d.weapon) == "table" then weaponCreator(d.weapon, "m1Carbine") end
    if rawget(_G, "mnbCoop") then d.coopSide = d.coopSide or "R" end
end
function G.makeMedic(d) job(d, "medic", "medic") d.skill = math.floor((tonumber(d.skill) or 10) / 2) end
function G.makeMortarman(d)
    job(d, "mortar", "mortarMan")
    d.mortar, d.name = 3, "Mortarman"
end
function G.makeRadioman(d, calls)
    job(d, "radio", "comms")
    d.name = "Radio operator"
    d.radio = 0 -- (above 0 is the game's own radio table: tanks, V-1s, Goliaths)
    d.gsCalls, d.gsCallWait = calls or 0, G.RADIO_OP.first
end

local function take(list) return #list > 0 and table.remove(list, randNbr(#list)) or nil end

-- The game hands a mortarman his next shell a while after he fired (urb_engine.lua ~28606), and crashes if he is no longer on
-- the field by then: its convertedId says -1 for that, and it checks for -99.
local vanillaMortarAmmo = giveMortarAmmo
if type(vanillaMortarAmmo) == "function" then
    function giveMortarAmmo(id, amount)
        if not player.deployedTroops[convertedId(id)] then return end
        return vanillaMortarAmmo(id, amount)
    end
end

local function spawnOne()
    if type(spawnAxisTroops) ~= "function" then return nil end
    for _ = 1, 5 do -- (the game makes 1 man in 100 an officer, now and then something else)
        local before = #player.deployedTroops
        spawnAxisTroops(math.min(14000, G.ownFrontLine() + 1500), 60 + randNbr(600), "")
        local d = player.deployedTroops[#player.deployedTroops]
        if #player.deployedTroops > before and plain(d) then return d end
    end
end

-- the one with the men (a headquarters has its own, with its own calls: script_usHq.lua)
local function radioman()
    for _, d in ipairs(G.roleMen("radio")) do if not d.gsPostX then return d end end
end

-- n calls for the radio operator: the one who is there (what he didn't get to last wave doesn't add up), or a new one out of `men`. Returns him, or nil
function G.giveCalls(n, men)
    if n <= 0 then return nil end
    local R, wave = G.RADIO_OP, tonumber(player.currentWave) or 0
    local man = radioman()
    if man then
        man.gsCalls = math.max(n, tonumber(man.gsCalls) or 0)
        return man
    end
    local down = tonumber(player.gsRadioDown)
    if down and wave >= down and wave - down < R.again then return nil end
    man = take(men or {}) or spawnOne()
    if not man then return nil end
    G.makeRadioman(man, n)
    player.gsRadioUp = true
    return man
end

-- with a wave: `men` are its plain riflemen
function G.sendSpecialists(men)
    local wave, R = tonumber(player.currentWave) or 0, G.RADIO_OP
    if player.gsRadioUp and not radioman() then player.gsRadioUp, player.gsRadioDown = nil, wave end
    if (tonumber(player.gsRadioDown) or 0) > wave then player.gsRadioDown = nil end -- (a new match)
    local sent = { radio = G.giveCalls(wave < R.from and 0 or wave < R.twice and 1 or 2, men) }
    local most = wave >= G.MEN.second and 2 or 1
    if wave >= G.MEDIC.from and #men >= 3 and #G.roleMen("medic") < most and randNbr(100) <= G.MEDIC.chance then
        sent.medic = take(men)
        G.makeMedic(sent.medic)
    end
    if wave >= G.MORTARMAN.from then
        for i = #men, 1, -1 do
            if #G.roleMen("mortar") < most and randNbr(G.MORTARMAN.oneIn) == 1 then
                sent.mortar = table.remove(men, i)
                G.makeMortarman(sent.mortar)
            end
        end
    end
    return sent
end

local vanillaSpawnWave = spawnMNB2Wave
function spawnMNB2Wave(...)
    if not on() then return vanillaSpawnWave(...) end
    local before = {}
    for _, d in ipairs(player.deployedTroops) do before[d] = true end
    local results = { vanillaSpawnWave(...) }
    local men = {}
    for _, d in ipairs(player.deployedTroops) do if not before[d] and plain(d) then men[#men + 1] = d end end
    G.sendSpecialists(men)
    return unpack(results)
end

-- ---------------------------------------------------------------- 1. the medic
local patients = setmetatable({}, { __mode = "k" }) -- medic -> { man, t }: here and not on the men, or co-op and saves would take it
local walks = setmetatable({}, { __mode = "k" })    -- medic -> { x, y, t }, where he keeps while there is nobody to help

local function wounded(d)
    local hp = tonumber(d.health) or 0
    return d.faction == "axis" and d.dead == 0 and hp > 0 and hp <= 10 and (tonumber(d.onFire) or 0) == 0 and not d.gsCaptured and not d.gsRaised
end

function G.findPatient(medic)
    local best, gap = nil, G.MEDIC.see
    for _, d in ipairs(player.deployedTroops) do
        if wounded(d) and far(d, medic) < gap then
            local taken = false
            for m, p in pairs(patients) do taken = taken or (m ~= medic and p.man == d and american(m)) end
            for _, y in ipairs(player.deployedTroops) do
                if taken then break end
                taken = yours(y) and far(y, d) < G.MEDIC.yours -- (one of your men has him as good as captured)
            end
            if not taken then best, gap = d, far(d, medic) end
        end
    end
    return best
end

-- Most men are killed outright: in 56 waves of the real game (tests/usSideFights SOAK) the medic had about one man to help in
-- every ten waves. So with him near, MEDIC.saves % of those a bullet would have killed are wounded instead, each man once
-- (gsSaved). Asked where the game notes a hit: the damage is done, nothing has been made of it yet (soldierHit). Your man has his
-- kill all the same.
local okMemorial, Memorial = pcall(require, "includes/campaignMemorial")
if okMemorial and type(Memorial) == "table" and type(Memorial.hit) == "function" then
    local vanillaHit = Memorial.hit
    function Memorial.hit(s, kind, ...)
        if kind == "shot" and type(s) == "table" and s.faction == "axis" and s.dead == 0 and (tonumber(s.health) or 1) <= 0 and not s.gsSaved and not s.gsRaised
            and on() and (tonumber(s.onFire) or 0) == 0 then
            for _, m in ipairs(G.roleMen("medic")) do
                if m ~= s and not m.gsRout and far(m, s) < G.MEDIC.near and randNbr(100) <= G.MEDIC.saves then
                    s.gsSaved, s.health = true, 3 + randNbr(6)
                    break
                end
            end
        end
        return vanillaHit(s, kind, ...)
    end
end

-- back in the fight, once
function G.raise(d)
    d.gsRaised = true
    d.health = math.max(d.health, math.floor((tonumber(d.maxHealth) or 100) * G.MEDIC.heals))
    d.state, d.stateTimer, d.actionTimer, d.patrolTimer = "idle", 0, 1, 0
    d.pinned, d.called, d.spotCalled, d.franged = 0, 0, 0, 0
    d.momentum = 40
    if type(d.morale) == "number" then d.morale = math.max(d.morale, 40) end
    d.targetx, d.targety = d.x, d.y
    say(d, "Back on my feet!")
end

function G.updateMedics(dt)
    local M = G.MEDIC
    for _, d in ipairs(G.roleMen("medic")) do
        if free(d) and (tonumber(d.pinned) or 0) == 0 then
            local p = patients[d]
            if p and not wounded(p.man) then patients[d], p = nil, nil end
            if not p then
                local man = G.findPatient(d)
                if man then
                    p = { man = man, t = M.tend }
                    patients[d], walks[d] = p, nil
                    say(d, "Medic coming!")
                end
            end
            if p and far(d, p.man) < M.reach then
                G.keepPost(d, d.x, d.y)
                p.t = p.t - dt
                if p.t <= 0 then
                    patients[d] = nil
                    G.raise(p.man)
                end
            elseif p then
                G.keepPost(d, p.man.x + 12, p.man.y)
                G.hurry(d)
            else
                -- behind the foremost of the others
                local w = walks[d] or { t = 0 }
                walks[d] = w
                w.t = w.t - dt
                if w.t <= 0 then
                    w.t, w.x, w.y = 2, d.x, d.y
                    local lead
                    for _, o in ipairs(player.deployedTroops) do
                        if o ~= d and american(o) and not o.gsRole and not o.gsIntel and not o.gsPostX and not o.gsRout and o.coopSide ~= "L"
                            and o.x > G.ownFrontLine() and (not lead or o.x < lead.x) then lead = o end
                    end
                    if lead then w.x, w.y = lead.x + M.behind, math.max(30, math.min(690, lead.y)) end
                end
                G.keepPost(d, w.x, w.y)
            end
        end
    end
end

-- ---------------------------------------------------------------- 2. the mortarman, and where a man behind the line stands
local spots = setmetatable({}, { __mode = "k" }) -- man -> { x, y }

-- `place` px before your line, moved when your line has moved more than `slack`; a spot in the open
local function behindTheLine(d, place, slack)
    local want = G.ownFrontLine() + place
    local s = spots[d]
    if not s or math.abs(s.x - want) > slack then
        for _ = 1, 12 do
            s = { x = want + randNbr(120) - 60, y = math.max(50, math.min(670, d.y + randNbr(300) - 150)) }
            if not ((underTree and underTree(s)) or (coveredBuilding and coveredBuilding(s)) or (underTent and underTent(s))) then break end
        end
        spots[d] = s
    end
    return s.x, s.y
end

function G.updateMortarmen()
    for _, d in ipairs(G.roleMen("mortar")) do
        if free(d) then G.keepPost(d, behindTheLine(d, G.MORTARMAN.place, G.MORTARMAN.slack)) end
    end
end

-- ---------------------------------------------------------------- 3. the radio operator
-- one call of his: never the kind he made last, planes only while the sky is theirs (script_usHq.lua)
local PLANES = { ["a strafing run"] = true, ["an aimed strafing run"] = true, ["a rocket run"] = true, ["a ground attack"] = true }
function G.radioCallNow(d)
    local used = {}
    if d.gsLastCall then used[d.gsLastCall] = true end
    if G.skyIsTheirs and G.skyIsTheirs() then
        for _, c in ipairs(G.CROWD_CALLS) do if not PLANES[c[1]] then used[c[1]] = true end end
    end
    local name = G.oneCall(used)
    d.gsLastCall = name or d.gsLastCall
    return name
end

function G.updateRadiomen(dt)
    local R = G.RADIO_OP
    for _, d in ipairs(G.roleMen("radio")) do
        if free(d) then
            if not d.gsCalling and not d.gsPostX then G.keepPost(d, behindTheLine(d, R.place, R.slack)) end
            local able = (tonumber(d.pinned) or 0) == 0 and (d.gsPostX or d.x - G.ownFrontLine() < R.reach)
            if d.gsCalling and not able then
                d.gsCalling, d.gsCallWait, d.state = nil, R.first, "idle"
            elseif d.gsCalling then
                G.keepPost(d, d.x, d.y)
                d.state, d.stateTimer, d.actionTimer = "call", 1, 1
                d.gsCalling = d.gsCalling - dt
                if d.gsCalling <= 0 then
                    d.gsCalling, d.state, d.stateTimer = nil, "idle", 0
                    d.gsCalls = (tonumber(d.gsCalls) or 1) - 1
                    d.gsCallWait = R.gap * (G.skyIsTheirs and G.skyIsTheirs() and 0.5 or 1)
                    G.radioCallNow(d)
                end
            elseif able and (tonumber(d.gsCalls) or 0) > 0 then
                d.gsCallWait = (tonumber(d.gsCallWait) or 0) - dt
                if d.gsCallWait <= 0 then
                    if G.crowdTarget() then
                        d.gsCalling = R.call
                        say(d, "Fire mission, over!")
                        sound("radioSound", d)
                    else
                        d.gsCallWait = R.first -- (nobody of yours in the open to call it on)
                    end
                end
            end
        elseif d.gsCalling then
            d.gsCalling = nil
        end
    end
end

-- co-op: what only the host's game reads, and counts down every frame (as script_usOfficers.lua G.ORDER_FIELDS)
G.MEN_FIELDS = { "gsCalls", "gsCallWait", "gsCalling", "gsLastCall", "gsRaised", "gsSaved", "gsDash" } -- (gsDash: script_usTeams.lua)
local told = false
local function tellCoop()
    if told then return end
    told = true
    local coop = rawget(_G, "mnbCoop")
    local battle = type(coop) == "table" and coop.battle
    if type(battle) == "table" and type(battle.hostOnly) == "function" then battle.hostOnly(G.MEN_FIELDS) end
end

local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    if on() and player.gameState == 0 and not (G.paused and G.paused()) then
        tellCoop()
        G.updateMedics(dt or 0)
        G.updateMortarmen()
        G.updateRadiomen(dt or 0)
    end
    return unpack(results)
end

return G
