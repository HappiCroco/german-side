-- =========================================================
-- GERMAN SIDE: BLITZES (owner, 2026-12-17: "the US was the one attacking, and they would be
-- attacking with force": more blitzes, more panic; the Scouts were the weakest of them)
--
-- 1. The Americans' own blitzes, and more of them (owner: "the American still has the V1s,
--    Goliaths, maybe even special weapons ... clean all of them and make our own list").
--    spawnMNB2Wave (mnb2.lua ~738-793) rolls its 14 blitzes on their own every wave:
--    randNbr(15000) < currentWave or randNbr(15000) < logicalWaveCounter, about 1.3% each at
--    wave 100 (1 wave in 5 brings one). On the German side the game still decides WHEN (each
--    of its blitzes it rolls is held back inside the wave and counted), but WHAT comes is
--    picked from G.AMERICAN_BLITZES by weight; then BLITZ.extraRolls more of the same rolls
--    pick again, so about twice as many come. No V1s, Goliaths or motorbikes. Armour
--    (tanks = true) keeps the "no enemy tanks" directive: another blitz is picked instead.
--    They run inside the wave, so the co-op mod sends them to a side as its own.
-- 2. The Scouts (the game's Jäger: spawnJagers puts them at x 50, behind your line) throw a
--    smoke wall as they arrive: each throws a smoke grenade SCOUT.ahead px in front of him
--    with the game's own throw (fragThrow1 -> throwSmoke, as smokeOut does), so they have
--    cover to work up to the trees. Each keeps SCOUT.spare more for the fight (the game's
--    German AI throws smoke at men 200-800 px away when it has some).
-- 3. A Scout who breaks behind your line routs west, out of the map's back edge, instead of
--    east through your men, where a man of yours would take him prisoner (script_morale.lua
--    asks G.routsBack).
-- 4. The French Resistance (the game's Volkssturm wave) fight: 75 health, skill 25-30, morale
--    not halved.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

-- quiet: no blitz at all up to this wave (owner, 2026-12-25: they can come from wave 12, "you're going
-- to have enough soldiers to actually hold back"; it was 30 since 2026-12-22, too easy)
G.BLITZ = { extraRolls = 14, tp = 10, quiet = 11, fewer = 0.4, least = 7 } -- (fewer: 0.15 until 2026-12-30; those who come are stronger)
G.SCOUT = { ahead = 220, aheadRandom = 140, spread = 50, windUp = 0.3, windUpRandom = 1.5, spare = 1 }

local function on()
    return G.active and G.active() and type(player) == "table" and player.gameType == 1 and player.mnb2SubGame ~= 8
        and type(player.deployedTroops) == "table"
end

local function frontLine()
    return type(alliedFrontLine) == "function" and alliedFrontLine() or 500
end

-- ---------------------------------------------------------------- 1. the Americans' blitzes
-- where an infantry blitz is sent, as spawnMNB2Wave sends the game's
local function far() return frontLine() + 1500 + randNbr(math.max(1, (tonumber(player.currentWave) or 1) * 100)) end
local function call(name, ...)
    local fn = rawget(_G, name)
    if type(fn) == "function" then fn(...) end
end

-- the alarm and the TP every blitz of the game gives (+10, the game's germanAlarm)
local function announce(text)
    player.mnb2TotalSpecial = (tonumber(player.mnb2TotalSpecial) or 0) + 1
    if type(giveTp) == "function" then giveTp(G.BLITZ.tp) end
    if type(anounceStuff) == "function" then anounceStuff(text .. " (+" .. G.BLITZ.tp .. "tp)") end
    local alarm = rawget(_G, "germanAlarm")
    if alarm and alarm.clone then alarm:clone():play() end
end

-- a blitz of vehicles: { { spawn function, how many }, ... }, spread down the field, marked as
-- the game marks its blitz vehicles (maxMorale 97)
local function vehicles(list, text)
    return function()
        local n, total = 0, 0
        for _, v in ipairs(list) do total = total + v[2] end
        for _, v in ipairs(list) do
            for _ = 1, v[2] do
                local before = #player.deployedVehicles
                call(v[1])
                local veh = player.deployedVehicles[#player.deployedVehicles]
                if #player.deployedVehicles > before and type(veh) == "table" then
                    n = n + 1
                    veh.y = math.floor(60 + (600 / (total + 1)) * n)
                    veh.targety = veh.y
                    veh.maxMorale = 97
                end
            end
        end
        announce(text)
    end
end

-- The Maverick blitz (2026-12-25, the owner's idea and name): MAVERICK.runs of the game's own long strafe, the enemy's twin of
-- the one a US player calls ("instead of it being like targeted, it's the classic ... it does like a long strafe that is totally
-- random"): 51 small hits over some 1900 px and the whole height of the field. No target: each run starts anywhere from
-- `back` px behind the front of your line to `ahead` px before it and rakes west from there, so one goes through your whole
-- line, the next through half of it or through the Americans. Your Flak meets each run (script_flak.lua).
G.MAVERICK = { runs = 5, first = 8, gap = 6, warn = 3, back = 300, ahead = 1800, from = 20 }

function gsMaverickRun() -- (a name the game's queue can call, also from a save)
    local M = G.MAVERICK
    if on() and type(axisStrafe) == "function" then axisStrafe(frontLine() - M.back + randNbr(M.back + M.ahead)) end
end

local function maverick()
    local M, list = G.MAVERICK, player.delayedAction
    for k = 1, M.runs do
        local at = M.first + (k - 1) * M.gap
        for _, a in ipairs({ { "playAxisStrafeSound", at - M.warn }, { "gsMaverickRun", at } }) do
            list[#list + 1] = { action = a[1], timer = a[2], arg1 = 0, arg2 = 0, arg3 = 0, arg4 = 0, arg5 = 0 }
        end
    end
    announce("MAVERICK BLITZ!! Fighters are strafing everything in sight!!")
end

-- The list (names as the game calls them; how they look and are called on this side is
-- script_costume.lua / script_names.lua / script_vehicleLooks.lua). weight: how often it is
-- picked, against the others' sum.
G.AMERICAN_BLITZES = {
    -- the game's, each already American here
    { id = "gi", weight = 10, run = function() call("mnb2CreateWerBossWave", far()) end },             -- 15 GIs
    { id = "rangers", weight = 8, run = function() call("mnb2CreateSS", far()) end },                  -- 7-12 Rangers
    { id = "paratroopers", weight = 7, run = function() call("mnb2CreateFJ", far()) end },             -- 7-12 paras
    { id = "airborne", weight = 6, run = function() call("mnb2CreateAirDropBossWave") end },           -- a para drop at your line
    { id = "scouts", weight = 8, run = function() call("mnb2CreateJagers") end },                      -- 10 Scouts, smoke wall
    { id = "resistance", weight = 7, run = function() call("mnb2CreateVolksBossWave", far()) end },    -- 20 French Resistance
    { id = "airCorps", weight = 4, run = function() call("mnb2CreateLuftBossWave", 11000) end },       -- 20 Air Corps
    { id = "mp", weight = 4, run = function() call("mnb2CreateFeldBossWave", frontLine()) end },       -- 10 MPs
    { id = "replacements", weight = 8, run = function() call("mnb2CreateGrenadierBossWave", far()) end }, -- 14 + officer
    { id = "snipers", weight = 6, run = function() call("mnb2CreateSniperBossWave") end },             -- 10 snipers
    { id = "halftracks", weight = 5, tanks = true, run = function() call("mnb2CreatePanzerBossWave") end }, -- 2 halftracks
    -- the Americans' own
    { id = "shermans", weight = 4, tanks = true,
      run = vehicles({ { "spawnPanzer", 2 } }, "A Sherman platoon is rolling in!!") },
    { id = "tankDestroyers", weight = 3, tanks = true,
      run = vehicles({ { "spawnStug", 2 } }, "M10 tank destroyers are hunting your armour!!") },
    { id = "recon", weight = 5, tanks = true,
      run = vehicles({ { "spawnPuma", 1 }, { "spawnSdkfz222", 2 }, { "spawnKubel", 3 } },
          "Cavalry recon troop: Greyhounds, M20s and Jeeps!!") },
    { id = "trucks", weight = 5, tanks = true,
      run = vehicles({ { "spawnOpel", 3 } }, "Deuce-and-a-halfs full of GIs are coming up the road!!") },
    { id = "maverick", weight = 6, air = true, from = G.MAVERICK.from, run = maverick },
    -- combat engineers who dig in where it counts, with riflemen to hold it (script_engineers.lua)
    { id = "engineers", weight = 6, run = function()
        local x = far()
        if G.sendEngineers then G.sendEngineers(4, x) end
        for _ = 1, 8 do call("spawnAxisTroops", x, 100 + randNbr(520), "") end
        announce("Combat engineers are digging in!!")
    end },
}

-- the game's own blitzes, held back inside its wave on this side (each counted as one due)
G.GAME_BLITZES = { "mnb2CreateFJ", "mnb2CreateJagers", "mnb2CreateSS", "mnb2CreateWerBossWave",
    "mnb2CreateSpecialWeaponBossWave", "mnb2CreateGoliathBossWave", "mnb2CreatePanzerBossWave",
    "mnb2CreateSniperBossWave", "mnb2CreateAirDropBossWave", "mnb2CreateVolksBossWave",
    "mnb2CreateGrenadierBossWave", "mnb2CreateLuftBossWave", "mnb2CreateV1BossWave", "mnb2CreateFeldBossWave" }

-- the game's roll for one blitz
function G.blitzRoll()
    local wave = tonumber(player.currentWave) or 0
    local logical = tonumber(player.logicalWaveCounter) or 0
    return randNbr(15000) < wave or randNbr(15000) < logical
end

-- can this one come now? No armour under the no-tanks directive, no planes while you have the sky, nothing before its wave
local function possible(b)
    if b.tanks and (tonumber(player.noEnemyTanks) or 0) > 0 then return false end
    if b.air and (tonumber(player.airSuperiority) or 0) > 0 then return false end
    return (tonumber(player.currentWave) or 0) >= (b.from or 0)
end

-- one blitz from the list by weight, none of those in `came`
function G.pickBlitz(came)
    local total = 0
    local function can(b) return not (came and came[b]) and possible(b) end
    for _, b in ipairs(G.AMERICAN_BLITZES) do
        if can(b) then total = total + b.weight end
    end
    if total <= 0 then return nil end
    local roll = randNbr(total)
    for _, b in ipairs(G.AMERICAN_BLITZES) do
        if can(b) then
            roll = roll - b.weight
            if roll <= 0 then return b end
        end
    end
end

-- The men a blitz just brought (all after the first `before`): BLITZ.fewer of them stay home (owner, 2026-12-25: "on
-- a blitz, there's just so many US soldiers"), and an officer comes with them if they have none.
local LEADERLESS = { scouts = true, resistance = true, snipers = true, engineers = true }
function G.leadBlitz(b, before)
    local troops = player.deployedTroops
    local came = #troops - before
    if came < G.BLITZ.least or b.id == "engineers" then return end
    local x, officer = 0, false
    local side, special = troops[#troops].coopSide, troops[#troops].coopSpecial -- (co-op: a blitz comes from one side, coop_defense.lua)
    for i = before + 1, #troops do
        x = x + (tonumber(troops[i].x) or 0) / came
        officer = officer or troops[i].tag == "officer"
    end
    local home = math.floor(came * G.BLITZ.fewer + 0.5)
    for k = home, 1, -1 do
        local i = before + math.ceil((k - 0.5) * came / home) -- (from all over it, the last first)
        if troops[i] and troops[i].tag ~= "officer" then table.remove(troops, i) end
    end
    if not officer and not LEADERLESS[b.id] and G.spawnOfficer then
        local o = G.spawnOfficer(x, 200 + randNbr(320))
        if o then o.coopSide, o.coopSpecial = side, special end -- (without them he'd be copied to the other side)
    end
end

-- run(), and what it brings comes from one side in the co-op's "Defend the middle", with its vehicles: a normal wave gets a twin on the other side there, a
-- blitz doesn't. The co-op knows the game's blitzes by name (its wrapSpecial); the ones made here it took for part of the wave, and the recon troop was twelve
-- vehicles, six from each side (owner, 2026-12-30: "it was supposed to only hit one side, especially vehicles")
function G.oneSide(run, ...)
    local coop = rawget(_G, "mnbCoop")
    local D = type(coop) == "table" and coop.defense
    if type(D) == "table" and type(D.wrapSpecial) == "function" then return D.wrapSpecial(run)(...) end
    return run(...)
end

-- came: the kinds this wave has brought already; none comes twice in one
function G.sendBlitz(came)
    local b = G.pickBlitz(came)
    if b then
        local before = #player.deployedTroops
        G.oneSide(b.run)
        G.leadBlitz(b, before)
        if came then came[b] = true end
    end
    return b
end

-- after the wave: one blitz per game blitz held back, then the extra rolls; returns how many
function G.americanBlitzes(due)
    if (tonumber(player.currentWave) or 0) <= G.BLITZ.quiet then return 0 end
    local sent, came = 0, {}
    for _ = 1, due or 0 do
        if G.sendBlitz(came) then sent = sent + 1 end
    end
    for _ = 1, G.BLITZ.extraRolls do
        if G.blitzRoll() and G.sendBlitz(came) then sent = sent + 1 end
    end
    -- (none is certain: until 2026-12-27 the first of a match came between waves 12 and 15 whatever the dice said, and the
    -- owner: "get rid of the guaranteed blitz because that is killing some of the newer players")
    return sent
end

local inGameWave, due = false, 0
for _, name in ipairs(G.GAME_BLITZES) do
    local fn = rawget(_G, name)
    if type(fn) == "function" then
        _G[name] = function(...)
            if inGameWave and on() then
                due = due + 1
                return
            end
            return fn(...)
        end
    end
end

local vanillaSpawnWave = spawnMNB2Wave
function spawnMNB2Wave(...)
    local ours = on() and player.gameType == 1
    inGameWave, due = ours, 0
    local ok, results = pcall(function(...) return { vanillaSpawnWave(...) } end, ...)
    inGameWave = false
    if not ok then error(results, 0) end
    if ours then G.americanBlitzes(due) end
    return unpack(results)
end

-- ---------------------------------------------------------------- 2. the Scouts' smoke wall
-- soldier d (index i) throws a smoke grenade in front of him, the way the game's men do
function G.scoutSmoke(d)
    local S = G.SCOUT
    d.smoke = math.max(0, tonumber(d.smoke) or 0) + 1 + S.spare
    d.lootSmoke = tonumber(d.lootSmoke) or 0
    d.state = "fragThrow1"
    d.fragx = d.x + S.ahead + randNbr(S.aheadRandom)
    d.fragy = d.y + randNbr(S.spread * 2) - S.spread
    d.grenadeType = 2
    d.stateTimer = S.windUp + randNbr(math.max(1, math.floor(S.windUpRandom * 10))) / 10
    d.actionTimer = 3
    d.temporaryStop = 2
    d.gsScout = true
end

local vanillaSpawnJagers = spawnJagers
function spawnJagers(...)
    local before = type(player) == "table" and type(player.deployedTroops) == "table" and #player.deployedTroops or 0
    local results = { vanillaSpawnJagers(...) }
    if on() then
        for i = before + 1, #player.deployedTroops do
            local d = player.deployedTroops[i]
            if type(d) == "table" and d.tag == "jager" and d.faction == "axis" and type(d.x) == "number" then
                G.scoutSmoke(d)
            end
        end
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- 4. the French Resistance
-- The game's Volkssturm wave (volksify) halves health and morale: on this side, 20 Frenchmen
-- who broke at the first shot were "genuinely free 10 TP" (owner, 2026-12-18; they "should have
-- ... 25 to 30 combat ... only 75 health, but that's still 75 health. Like, it's still nasty").
-- Fighters who chose to be there: at least RESISTANCE.health health, skill RESISTANCE.skill,
-- their morale not halved.
G.RESISTANCE = { health = 75, skill = { 25, 30 } }

function G.toughenResistance(d)
    local R = G.RESISTANCE
    d.maxHealth = math.max(tonumber(d.maxHealth) or 0, R.health)
    d.health = math.max(tonumber(d.health) or 0, R.health)
    local lo, hi = R.skill[1], R.skill[2]
    d.skill = math.max(tonumber(d.skill) or 0, lo + randNbr(hi - lo + 1) - 1)
    if type(d.morale) == "number" then d.morale = math.min(tonumber(d.maxMorale) or 100, d.morale * 2) end
    d.gsResistance = true
end

local vanillaVolksify = volksify
if type(vanillaVolksify) == "function" then
    function volksify(dude, ...)
        local was = type(dude) == "table" and dude.faction == "axis" and dude.tag == "axis"
        local results = { vanillaVolksify(dude, ...) }
        if was and on() and dude.tag == "volks" then G.toughenResistance(dude) end
        return unpack(results)
    end
end

-- ---------------------------------------------------------------- 3. Scouts rout west
-- true: this broken American runs west, back the way he came (a Scout behind your line)
function G.routsBack(soldier)
    return soldier.tag == "jager" and type(soldier.x) == "number" and soldier.x < frontLine()
end

return G
