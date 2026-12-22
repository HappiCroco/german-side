-- =========================================================
-- germanSide: what the Americans see (owner, 2026-12-14: Volkssturm spam "could overwhelm
-- the enemy"; "how many soldiers does the US see? If they see a lot of them, we're going
-- to call in artillery, a vehicle, commandos")
-- In place of the game's 6-man rule (sizeControl, off on this side: script_hardMode.lua)
-- and its crowd control after wave 100 (mnb2.lua:639: a (all your men - 12)% chance each
-- wave of a Combined Force, 3 vehicles and as many men as yours; off on this side too), the
-- Americans count your men and get stronger the more there are. No rolls, no events between
-- waves (owner, 2026-12-16: "the more units the US soldiers see, the stronger it becomes.
-- That's all"; random fire missions brought vehicles three times in a row).
-- Every man counts, under a cam net or not (owner, 2026-12-18: "It's scale to the amount of men,
-- no matter if they are under camnets or not"; the game's own crowd control counts the same
-- way, realSquadSizer), but not vehicles (owner: the Feldgendarmerie's are for pushing to the
-- front). A cam net still hides a man from the calls below. Each wave, by your men at that
-- moment above CROWD.from:
-- 1. Bigger waves: one more American per CROWD.perExtra men (at most CROWD.maxExtra), the Big
--    Red One (owner, same day: so you see which Americans your big army brought): the game's own
--    Big Red One riflemen, the sergeant model (script_costume.lua G.CROWD_DRAW), full morale, so they rarely
--    break (and rarely give themselves up for TP: script_spoils.lua). Otherwise the game's men.
-- 2. Support with the wave: from CROWD.commandoFrom men a commando team, at most every
--    CROWD.commandoEvery waves; from CROWD.vehicleFrom men one vehicle, at most every
--    CROWD.vehicleEvery waves (never under the no-tanks directive); and the Americans' radio
--    calls (G.CROWD_CALLS): one call per CROWD.callPer men above CROWD.from, at most
--    CROWD.callMax a wave, each aimed where your men in the open stand thickest (CROWD.cluster
--    px round one of them: a big army bunched up is what a spotter calls fire on). The owner picked the kinds
--    (2026-12-16, after a crowd's plain shelling: "artillery strike, heavy mortars, airburst
--    is fine... strafe run is cool... ground attack on location is all right, or at least the
--    translation of it"; white phosphorus "kind of mid"): the game's enemy-side versions, so
--    the planes are the American ones on this side (its axisStrafe fighter, its Stuka run as
--    the P-47). No bomb drop or rocket strike: the game has them only for your side.
-- 3. Commandos: the engine's red-beret commando kit (script_costume.lua G.COMMANDO), more
--    health and skill, a Thompson or M3, grenades that don't run out, hard to pin, and
--    they never break (script_morale.lua G.unbreakable).
-- 4. Rangers (the game's SS underneath): never break, a hold fast that lasts, and mostly
--    the M1 Garand (owner: "the higher skill, the M1 Garand, the extra health, but also
--    hold fast").
-- 5. A rifleman's elite: 1 in G.ELITE.oneIn plain riflemen is a 29th or Big Red One assault
--    man in the Ranger's kit, with SS numbers, fighting as a Ranger.
-- Not in trench mode, which has its own rules.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.CROWD = {
    from = 12, perExtra = 3, maxExtra = 20,                 -- bigger waves
    commandoFrom = 35, commandoEvery = 2, team = 3, bigTeamFrom = 50, -- commandos
    vehicleFrom = 45, vehicleEvery = 3,                     -- a vehicle
    callPer = 8, callMax = 3, cluster = 150,                -- radio calls on your men
}
-- the Big Red One men the crowd adds: their morale (the game's max), their look
G.CROWD_MAN = { morale = 100 }
-- the Americans' calls: name (for the message), weight, what it does at (x, y)
G.CROWD_CALLS = {
    { "artillery", 3, function(x, y) if germanArtyPrefire then germanArtyPrefire(x, y) end end },
    { "heavy mortars", 3, function(x, y) if heavyMortars then heavyMortars(x, y, 8) end end },
    { "an airburst", 2, function(x, y) if preAirBurst then preAirBurst(x, y, 6) end end },
    { "a strafing run", 2, function(x)
        local list = player.delayedAction
        if type(list) ~= "table" then return end
        local t = randNbr(10) + 3
        list[#list + 1] = { action = "playAxisStrafeSound", timer = t, arg1 = 0, arg2 = 0, arg3 = 0, arg4 = 0, arg5 = 0 }
        -- (the run starts up to 500 px right of its x and sweeps left across the field)
        list[#list + 1] = { action = "axisStrafe", timer = t + 3, arg1 = x + 300, arg2 = 0, arg3 = 0, arg4 = 0, arg5 = 0 }
    end },
    { "a ground attack", 2, function(x) if stukaStrafe then stukaStrafe(x - 250) end end },
}
G.COMMANDO_MAN = { health = 60, skill = 12, pinResist = 75, guns = { "tommy", "tommy", "tommy", "m3", "m3" } }
G.RANGER_GUNS = { "m1", "m1", "m1", "m1", "m1", "m1", "bar", "bar", "tommy", "tommy" }

local function on()
    return G.active and G.active() and type(player) == "table" and player.gameType == 1 and player.mnb2SubGame ~= 8
        and type(player.deployedTroops) == "table"
end

local function frontLine()
    return type(alliedFrontLine) == "function" and alliedFrontLine() or 500
end

-- your men alive, cam net or not (the game's realSquadSizer without its crewed vehicles)
function G.seenMen()
    local n = 0
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled == 1 and (tonumber(d.health) or 0) > 0 then n = n + 1 end
    end
    return n
end

-- Co-op Classic (the mnb_coop mod) allows the whole team a bigger crowd: its size rule starts
-- at coopSizeLimit() (12) instead of the game's 6. The crowd here scales the same way: the men
-- seen count as one player's share, seen / (limit / 6). 1 outside co-op.
function G.crowdScale()
    local coop = rawget(_G, "mnbCoop")
    if type(coop) ~= "table" or type(coop.coopClassicRules) ~= "function" then return 1 end
    local ok, rules = pcall(coop.coopClassicRules)
    if not (ok and rules) then return 1 end
    local okL, limit = pcall(function() return type(coopSizeLimit) == "function" and tonumber(coopSizeLimit()) end)
    return math.max(1, (okL and limit or 12) / 6)
end

-- the crowd the rules below see: your men in the open, as one player's share in co-op
function G.crowd()
    return math.floor(G.seenMen() / G.crowdScale() + 0.5)
end

-- ---------------------------------------------------------------- 1. bigger waves
function G.extraForCrowd(seen)
    local C = G.CROWD
    if seen <= C.from then return 0 end
    return math.min(C.maxExtra, math.ceil((seen - C.from) / C.perExtra))
end

-- one of the crowd's men: the Big Red One, full morale (not a 1-in-200 elite on top)
function G.makeCrowdMan(d)
    d.gsCrowd, d.gsEliteRolled = true, true
    d.morale = math.max(tonumber(d.morale) or 0, G.CROWD_MAN.morale)
    d.maxMorale = math.max(tonumber(d.maxMorale) or 0, G.CROWD_MAN.morale)
end

function G.reinforceWave(seen)
    local extra = G.extraForCrowd(seen or G.crowd())
    if extra <= 0 or type(spawnAxisTroops) ~= "function" then return 0 end
    local wave = tonumber(player.currentWave) or 99
    local x = math.min(14000, frontLine() + (wave <= 10 and 750 or 1500))
    for _ = 1, extra do
        local before = #player.deployedTroops
        spawnAxisTroops(x, randNbr(720), "")
        for i = before + 1, #player.deployedTroops do
            local d = player.deployedTroops[i]
            if d.faction == "axis" and d.tag == "axis" then G.makeCrowdMan(d) end
        end
    end
    return extra
end

local vanillaSpawnWave = spawnMNB2Wave
function spawnMNB2Wave(...)
    local results = { vanillaSpawnWave(...) }
    if on() then G.answerCrowd() end
    return unpack(results)
end

-- The game's crowd control (mnb2.lua:639, after wave 100) is its only caller: off here.
local vanillaCombinedForce = spawnCombinedForce
function spawnCombinedForce(...)
    if on() then return end
    return vanillaCombinedForce(...)
end

-- ---------------------------------------------------------------- 3. commandos
function G.makeCommando(d)
    local C = G.COMMANDO_MAN
    d.gsUsCommando, d.gsNoBreak = true, true
    d.maxHealth = (tonumber(d.maxHealth) or tonumber(d.health) or 100) + C.health
    d.health = (tonumber(d.health) or 100) + C.health
    d.skill = (tonumber(d.skill) or 30) + C.skill
    d.morale = tonumber(d.maxMorale) or 100
    d.frags = 9999 -- the game's own commandos' endless grenades (none drop: dropLoot below)
    d.pinResist = math.max(tonumber(d.pinResist) or 0, C.pinResist)
    d.momentum = 100
    if type(weaponCreator) == "function" and type(d.weapon) == "table" then
        weaponCreator(d.weapon, C.guns[randNbr(#C.guns)])
    end
end

function G.spawnCommandos(n)
    if type(spawnAxisTroops) ~= "function" then return 0 end
    local before = #player.deployedTroops
    local x = math.min(14000, frontLine() + 1500)
    local y = randNbr(720)
    for _ = 1, n do spawnAxisTroops(x + randNbr(150), math.max(20, math.min(700, y + randNbr(160) - 80)), "") end
    for i = before + 1, #player.deployedTroops do
        local d = player.deployedTroops[i]
        if d.faction == "axis" then G.makeCommando(d) end
    end
    if anounceStuff then anounceStuff("American commandos are coming for your line!") end
    return #player.deployedTroops - before
end

-- an American's grenades drop as loot when he dies (dropLoot, one per grenade): a
-- commando's 9999 must not
local vanillaDropLoot = dropLoot
function dropLoot(dude, ...)
    if type(dude) == "table" and dude.gsUsCommando then dude.frags = 0 end
    return vanillaDropLoot(dude, ...)
end

-- ---------------------------------------------------------------- 2. support with the wave
-- the last wave that brought this (in the save: player.gsCrowdCommandos / gsCrowdVehicle),
-- so a big crowd sees commandos every CROWD.commandoEvery waves, a vehicle every vehicleEvery
local function due(field, every)
    local wave = tonumber(player.currentWave) or 0
    local last = tonumber(player[field])
    if last and wave - last < every and wave >= last then return false end
    player[field] = wave
    return true
end

-- one of your men in the open, for a call to aim at: the one with the most of your men in the
-- open within CROWD.cluster px (a tie: any of them; none in the open: no call). The men under a
-- cam net (within 100 px of one, as the game's squadSizer counts) aren't seen, nor the men inside
-- a tree or bush (within its radius: no one sees into it, the game's los; owner, 2026-12-18, the
-- Gebüsch you plant: script_build.lua).
function G.crowdTarget()
    local nets = {}
    for _, b in ipairs(player.buildings or {}) do
        if b.name == "camNet" and type(b.x) == "number" then nets[#nets + 1] = b end
    end
    local list = {}
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled == 1 and (d.dead or 0) == 0 and (tonumber(d.health) or 0) > 0
            and type(d.x) == "number" and type(d.y) == "number" then
            local hidden = false
            for _, n in ipairs(nets) do
                if math.sqrt((n.x - d.x) ^ 2 + ((tonumber(n.y) or 0) - d.y) ^ 2) < 100 then hidden = true; break end
            end
            if not hidden then
                for _, t in ipairs(player.forest or {}) do
                    local r = tonumber(t.radius) or 0
                    if t.type == 8 then r = r / 4 end -- (a big tree hides only behind its trunk, as in los)
                    if type(t.x) == "number" and (t.x - d.x) ^ 2 + ((tonumber(t.y) or 0) - d.y) ^ 2 < r * r then hidden = true; break end
                end
            end
            if not hidden then list[#list + 1] = d end
        end
    end
    if #list == 0 then return nil end
    local reach2, best, most = G.CROWD.cluster ^ 2, {}, -1
    for _, d in ipairs(list) do
        local n = 0
        for _, o in ipairs(list) do
            if (o.x - d.x) ^ 2 + (o.y - d.y) ^ 2 <= reach2 then n = n + 1 end
        end
        if n > most then best, most = { d }, n elseif n == most then best[#best + 1] = d end
    end
    return best[randNbr(#best)]
end

function G.pickCall()
    local total = 0
    for _, c in ipairs(G.CROWD_CALLS) do total = total + c[2] end
    local roll = randNbr(total)
    for _, c in ipairs(G.CROWD_CALLS) do
        roll = roll - c[2]
        if roll <= 0 then return c end
    end
    return G.CROWD_CALLS[1]
end

-- what this wave's support brings for this many men (returned for the tests)
function G.waveSupport(seen)
    local C = G.CROWD
    local done = { vehicle = 0, commandos = 0, calls = {} }
    if seen <= C.from then return done end
    local calls = math.min(C.callMax, math.floor((seen - C.from) / C.callPer))
    if calls > 0 then
        local names = {}
        for _ = 1, calls do
            local target = G.crowdTarget()
            if not target then break end
            local call = G.pickCall()
            call[3](target.x, target.y)
            done.calls[#done.calls + 1] = call[1]
            names[#names + 1] = call[1]
        end
        if #names > 0 and anounceStuff then
            anounceStuff("The Americans see your crowd and call in " .. table.concat(names, ", ") .. "!")
        end
    end
    if seen >= C.commandoFrom and due("gsCrowdCommandos", C.commandoEvery) then
        done.commandos = G.spawnCommandos(C.team + (seen >= C.bigTeamFrom and 1 or 0))
    end
    if seen >= C.vehicleFrom and (tonumber(player.noEnemyTanks) or 0) <= 0 and due("gsCrowdVehicle", C.vehicleEvery) then
        local spawn = randNbr(2) == 1 and rawget(_G, "spawnOpel") or rawget(_G, "spawnPanzer")
        if type(spawn) == "function" then spawn(); done.vehicle = 1 end
    end
    return done
end

-- each wave: the men seen right now decide both
function G.answerCrowd()
    local seen = G.crowd()
    local extra = G.reinforceWave(seen)
    local done = G.waveSupport(seen)
    done.extra = extra
    return done
end

-- ---------------------------------------------------------------- 4. Rangers
function G.makeRanger(d)
    d.gsRanger = true
    if type(buffer) == "function" and type(d.buff) == "table" then
        buffer(d, "hold fast")
        if d.buff[#d.buff] then d.buff[#d.buff].buffTimer = 999 end
    end
    local w = d.weapon
    local keep = type(w) == "table" and (w.class == "lmg" or (type(w.tag) == "string" and w.tag:lower():find("scoped")))
    if type(w) == "table" and not keep and type(weaponCreator) == "function" then
        weaponCreator(w, G.RANGER_GUNS[randNbr(#G.RANGER_GUNS)])
    end
end

-- ---------------------------------------------------------------- 5. a rifleman's elite
-- (owner, 2026-12-14: the 29th's and the Big Red One's "Ranger variant", appearing "like an
-- officer", possible but not too possible). Every plain American rifleman (the game's
-- Wehrmacht, tag "axis") rolls once: 1 in ELITE.oneIn becomes his division's elite (the
-- game makes 1 in 100 an officer; 1 in 200 is about 1-2 by wave 100, 7 by wave 300). He
-- gets the game's SS numbers on top of his own (+45 health, +10 skill, +45 morale) and
-- fights as a Ranger: never breaks, hold fast, mostly the Garand. History: the 29th really
-- raised a 29th Ranger Battalion (1942-43) from its own men, trained by the British
-- Commandos, then sent them back to their companies.
-- looks: the 29th three times as often as the Big Red One's elite (owner, 2026-12-18: the Big
-- Red One's "more rarer than the 29"; its plain riflemen are the crowd's, above).
G.ELITE = { oneIn = 200, looks = { "us29th", "us29th", "us29th", "usBigRedOne" }, health = 45, skill = 10, morale = 45 }

function G.makeElite(d)
    local E = G.ELITE
    d.gsEliteKit = E.looks[randNbr(#E.looks)]
    d.gsNoBreak = true
    d.maxHealth = (tonumber(d.maxHealth) or tonumber(d.health) or 100) + E.health
    d.health = (tonumber(d.health) or 100) + E.health
    d.skill = (tonumber(d.skill) or 30) + E.skill
    if type(d.morale) == "number" then d.morale = math.min(tonumber(d.maxMorale) or 100, d.morale + E.morale) end
    G.makeRanger(d)
end

function G.watchRangers()
    if not on() then return end
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and d.dead == 0 then
            if d.tag == "ss" and not d.gsRanger then
                G.makeRanger(d)
            elseif d.tag == "axis" and not d.gsEliteRolled and not d.gsUsCommando and not d.modularVariant
                and d.pionier ~= 1 then -- (the game's Pioniers, 1.0, stay engineers)
                d.gsEliteRolled = true
                if randNbr(G.ELITE.oneIn) == 1 then G.makeElite(d) end
            end
        end
    end
end

-- ---------------------------------------------------------------- 6. the bazooka men
-- An American the game gives a Panzerschreck carries the US bazooka (its look: script_costume.lua),
-- and like your own AT men (the game's bazooka never runs out) he never runs out of rockets
-- (owner, 2026-12-18: "infinite rockets type of mentality"): the game's Panzerschreck has one
-- round loaded and only a loader or an ammo box reloads it, so his is reloaded US_BAZOOKA.reload
-- seconds after each shot.
G.US_BAZOOKA = { reload = 10 }
local FIRING = { bazooka1 = true, bazooka2 = true, bazooka3 = true }

function G.reloadBazookas(dt)
    if not on() then return end
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and d.dead == 0 and (tonumber(d.shrek) or 0) > 0 and (tonumber(d.shrekShot) or 0) <= 0
            and not FIRING[d.state] then
            d.gsZookReload = (tonumber(d.gsZookReload) or 0) + (dt or 0)
            if d.gsZookReload >= G.US_BAZOOKA.reload then
                d.shrekShot, d.gsZookReload = 1, 0
            end
        end
    end
end

local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    G.watchRangers()
    if not (G.paused and G.paused()) then G.reloadBazookas(dt) end
    return unpack(results)
end
