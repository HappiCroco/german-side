-- =========================================================
-- germanSide: what the Americans see (owner, 2026-12-14: Volkssturm spam "could overwhelm
-- the enemy"; "how many soldiers does the US see? If they see a lot of them, we're going
-- to call in artillery, a vehicle, commandos")
-- In place of the game's 6-man rule (sizeControl, off on this side: script_hardMode.lua),
-- the Americans count your men in the open, the way the game does (squadSizer: men and
-- crewed vehicles not under a cam net), and answer a crowd above CROWD.from:
-- 1. Bigger waves: every wave brings one more American per CROWD.perExtra of your men
--    above CROWD.from (at most CROWD.maxExtra), plain riflemen at the wave's line.
-- 2. Fire missions: each second a (men - 6)/3000 chance, ten times that above
--    CROWD.burstFrom men, at most one every CROWD.missionWait s. The game's own pieces
--    (artillery, white phosphorus, airbursts: more of each the bigger the crowd, as the
--    game does, but capped at CROWD.cap men so they can't run away), a strafing run
--    20% of the time; from CROWD.vehicleFrom men a chance of a vehicle; from
--    CROWD.commandoFrom men a chance of a commando team.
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
    from = 12, perExtra = 3, maxExtra = 12,                 -- bigger waves
    burstFrom = 24, missionWait = 60, cap = 60, airburstMax = 24, -- fire missions
    strafe = 20, vehicleFrom = 30, vehicleMax = 60,         -- strafing run %, a vehicle: (men)% from 30 men
    commandoFrom = 35, commandoMax = 80, team = 3, bigTeamFrom = 50, -- commandos: (men)% from 35 men
}
G.COMMANDO_MAN = { health = 60, skill = 12, pinResist = 75, guns = { "tommy", "tommy", "tommy", "m3", "m3" } }
G.RANGER_GUNS = { "m1", "m1", "m1", "m1", "m1", "m1", "bar", "bar", "tommy", "tommy" }

local function on()
    return G.active and G.active() and type(player) == "table" and player.mnb2SubGame ~= 8
        and type(player.deployedTroops) == "table"
end

local function sound(name, pitch)
    local s = rawget(_G, name)
    if s and s.clone then
        s = s:clone()
        if pitch and s.setPitch then s:setPitch(pitch) end
        s:play()
    end
end

local function frontLine()
    return type(alliedFrontLine) == "function" and alliedFrontLine() or 500
end

-- your men (and crewed vehicles) the Americans can see
function G.seenMen()
    if type(squadSizer) == "function" then return squadSizer() end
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

function G.reinforceWave()
    local extra = G.extraForCrowd(G.crowd())
    if extra <= 0 or type(spawnAxisTroops) ~= "function" then return 0 end
    local wave = tonumber(player.currentWave) or 99
    local x = math.min(14000, frontLine() + (wave <= 10 and 750 or 1500))
    for _ = 1, extra do spawnAxisTroops(x, randNbr(720), "") end
    return extra
end

local vanillaSpawnWave = spawnMNB2Wave
function spawnMNB2Wave(...)
    local results = { vanillaSpawnWave(...) }
    if on() then G.reinforceWave() end
    return unpack(results)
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

-- ---------------------------------------------------------------- 2. fire missions
local function strafe()
    if type(player.delayedAction) ~= "table" then return end
    local t = randNbr(30) + 5
    local list = player.delayedAction
    list[#list + 1] = { action = "playAxisStrafeSound", timer = t, arg1 = 0, arg2 = 0, arg3 = 0, arg4 = 0, arg5 = 0 }
    list[#list + 1] = { action = "axisStrafe", timer = t + 3, arg1 = frontLine() + 500, arg2 = 0, arg3 = 0, arg4 = 0, arg5 = 0 }
end

-- what a fire mission brings for this many men (rolled; returned for the tests)
function G.fireMission(seen)
    local C = G.CROWD
    local size = math.min(seen, C.cap)
    local front = frontLine()
    local done = { arty = 0, wp = 0, airburst = 0, strafe = 0, vehicle = 0, commandos = 0 }
    if anounceStuff then anounceStuff("The Americans have spotted your crowd: fire mission! Use cam nets") end
    sound("specialWaveSound")
    while randNbr(100) < size and type(germanArtyPrefire) == "function" do
        germanArtyPrefire(front, randNbr(500) + 120); done.arty = done.arty + 1
    end
    while randNbr(100) < size and type(alliedWPPrefire) == "function" do
        alliedWPPrefire(front, randNbr(500) + 120, 1); done.wp = done.wp + 1
    end
    while randNbr(100) < size and type(preAirBurst) == "function" do
        preAirBurst(front, randNbr(500) + 120, 6 + math.min(size, C.airburstMax)); done.airburst = done.airburst + 1
    end
    if randNbr(100) <= C.strafe then strafe(); done.strafe = 1 end
    if seen >= C.vehicleFrom and (tonumber(player.noEnemyTanks) or 0) <= 0
        and randNbr(100) <= math.min(seen, C.vehicleMax) then
        local spawn = randNbr(2) == 1 and rawget(_G, "spawnOpel") or rawget(_G, "spawnPanzer")
        if type(spawn) == "function" then spawn(); done.vehicle = 1 end
    end
    if seen >= C.commandoFrom and randNbr(100) <= math.min(seen, C.commandoMax) then
        done.commandos = G.spawnCommandos(C.team + (seen >= C.bigTeamFrom and 1 or 0))
    end
    return done
end

local missionWait, checkTimer = 0, 0
function G.watchCrowd(dt)
    if not on() then missionWait, checkTimer = 0, 0; return end
    missionWait = missionWait - (dt or 0)
    checkTimer = checkTimer - (dt or 0)
    if checkTimer > 0 or missionWait > 0 then return end
    checkTimer = 1
    local seen = G.crowd()
    if seen <= G.CROWD.from then return end
    local odds = seen - 6
    if seen > G.CROWD.burstFrom then odds = odds * 10 end
    if randNbr(3000) < odds then
        missionWait = G.CROWD.missionWait
        G.fireMission(seen)
    end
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
G.ELITE = { oneIn = 200, looks = { "us29th", "usBigRedOne" }, health = 45, skill = 10, morale = 45 }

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
            elseif d.tag == "axis" and not d.gsEliteRolled and not d.gsUsCommando and not d.modularVariant then
                d.gsEliteRolled = true
                if randNbr(G.ELITE.oneIn) == 1 then G.makeElite(d) end
            end
        end
    end
end

local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    G.watchRangers()
    G.watchCrowd(dt)
    return unpack(results)
end
