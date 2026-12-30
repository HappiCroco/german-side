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
-- ONE number says how big your army is, and everything that scales asks it (owner, 2026-12-30: "so that we only depend on one kind
-- of value for scaling"): G.armyPower(), every man of yours by his worth, less CROWD.free for every player. The "men" and "strength"
-- below are that number.
-- Every man counts, by his worth (G.WORTH), and under a cam net by half of it (owner, 2026-12-27: "Camnet should make the head
-- count be cut in half. So SS inside of Camnet ... counts as if it was a Wehrmacht in the open"; until then a net changed
-- nothing here), but not vehicles (owner: the Feldgendarmerie's are for pushing to the
-- front). A cam net also hides a man from the calls below, and keeps them off him (script_camNets.lua).
-- What the count brings grows in over the waves (G.RAMP; owner, same day: "for earlier waves, the spam is way too hard ... it
-- scales way too fast with how many units the player spawns"): the extra men, the commandos and the calls came in full from
-- wave 1, on a wave of one man. Each wave, by your army's power at that moment:
-- 1. Bigger waves: one more American per CROWD.perExtra men (at most CROWD.maxExtra; CROWD.share of
--    that since 2026-12-25). One rifleman in four is Big Red One (owner, 2026-12-18: so you see which Americans
--    your big army brought): the game's own Big Red One riflemen, the sergeant model (script_costume.lua
--    G.CROWD_DRAW), guns of their own and the combat skill for them (G.BRO_GUNS), full morale, so they rarely break
--    (and rarely give themselves up for TP: script_spoils.lua).
--    The others are 29th, like the wave's own (all were Big Red One until 2026-12-25), and an officer may lead
--    them (script_usOfficers.lua).
-- 2. Support with the wave: a commando per CROWD.commandoPer elite men of yours, at most every
--    CROWD.commandoEvery waves; from CROWD.vehicleFrom men one vehicle, at most every
--    CROWD.vehicleEvery waves (never under the no-tanks directive); and the calls of their headquarters
--    (G.CROWD_CALLS; how many: G.SUPPORT), never the
--    same kind twice in one wave, each aimed where your men in the open stand thickest (CROWD.cluster
--    px round one of them: a big army bunched up is what a spotter calls fire on). Until 2026-12-30 their radio operator
--    made these; now he makes his own, besides (script_usMen.lua). The owner picked the kinds
--    (2026-12-16, after a crowd's plain shelling: "artillery strike, heavy mortars, airburst
--    is fine... strafe run is cool... ground attack on location is all right, or at least the
--    translation of it"; white phosphorus "kind of mid"; the airburst went on 2026-12-22): the game's enemy-side planes and shells, so
--    the planes are the American ones on this side (its fighter, its Stuka run as
--    the P-47), and a rocket run by its Me 262 (the P-38 here).
--    Since 2026-12-22 what comes answers what you field, not only how many (owner: "change the
--    tactics of the US depending on what your crowd is"; G.ANSWER, G.army): machine gunners against
--    Volkssturm, Rangers and commandos against the SS, bazookas against tanks, the aimed strafe
--    against the rest. Nothing is announced unless one of your Jäger or scouts notices it (G.notice).
-- 3. British commandos (owner, 2026-12-22; American until then): the engine's red-beret commando
--    kit (script_costume.lua G.COMMANDO), more health and skill, British guns (one Bren a team,
--    the others a Sten, some the silenced one), grenades that don't run out, hard to pin, and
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

-- What a man of each group is worth (a man of no group, those you start with: a Wehrmacht man). The better ones by the root of skill x
-- health of their group next to the Wehrmacht's (script_reinforcements.lua G.GROUPS; owner, 2026-12-22: 20 SS must matter); the
-- Wehrmacht 0.8 and the Volkssturm 1.2 are the owner's (2026-12-30: it is their number that counts).
G.WORTH = { wehr = 0.8, vg = 0.8, luft = 1.1, jager = 1.1, volks = 1.2, feld = 1.4, fj = 1.5, brand = 1.8, ss = 2.2 }

G.CROWD = {
    free = 12,                                              -- for every player: these bring nothing
    perExtra = 3, maxExtra = 20,                            -- bigger waves
    share = 0.6,                                            -- ... that many of them: fewer since 2026-12-30 (it was 0.85), and each one stronger (script_usHard.lua)
    bigRedOne = 0.25,                                       -- of the riflemen: the rest are 29th (same day: "they're extras, but still less than the 29")
    officerFrom = 5, officerTwo = 10, officerChance = 50,   -- an officer with this many extra men, a second one with that many: never more alive
    commandoPer = 4, commandoMax = 4, commandoEvery = 2,    -- commandos: one per 4 elite men of yours (G.ANSWER)
    vehicleFrom = 33, vehicleEvery = 3,                     -- a vehicle
    cluster = 150,                                          -- px: who stands together
}
-- The calls of their headquarters. From a wave on: `most` a wave at most, one chance for every `per` of your army's power, each coming `chance` % of the
-- time (the last row's is reached evenly from the row before it). The same army that has 3 chances before wave 50 has 4, 5 and 6 of them later
-- (owner, 2026-12-30: "slowly scale between 50, 75, and then 100. So the player can get used to along the way"). They come one after the other, the first
-- after `first` s, `gap` s apart. lead: s added to each before it lands, so that who is warned (G.notice) has some 8 s to move.
G.SUPPORT = {
    { from = 0, most = 3, per = 8, chance = 50 }, { from = 50, most = 4, per = 6, chance = 50 }, { from = 75, most = 5, per = 4.8, chance = 50 },
    { from = 100, most = 6, per = 4, chance = 50 }, { from = 125, most = 6, per = 4, chance = 75 },
    first = 4, gap = 8, lead = 2.5,
}
-- Who notices what is coming (owner, 2026-12-30: "the odds of calling it out should increase with the number of Jaegers you have"): each of your Jäger, and
-- each scout of any group, on his feet and within `near` px of the front of your line, has `chance` % for each thing
G.LOOKOUT = { chance = 30, near = 600 }
-- the crowd's men: the least morale they come with. The Big Red One's is the game's most, the 29th's a little less
G.CROWD_MAN = { morale = 100, morale29 = 80, skill = 10 }
-- The Big Red One's guns (owner, 2026-12-25: they were only "a reskin of the 29"; "Garands and Sten guns and ... the grease
-- gun"), and combat skill above the 29th's to use them. What the bursts do is pin: "it keeps the guys pinned down, especially
-- when out in the open, they have good combat skill to make it matter". 6 of them against 14 of yours in the open
-- (tests/officerFights MEN=bro): your men are pinned 24% of the time, by the 29th 8%; without the skill 20%. Sent in close
-- with the short guns they fired half as much and pinned less: left out. The 29th keep the Springfield: Garands
-- for everybody out-shot your Kar98ks (script_weapons.lua G.ENEMY_GUNS).
G.BRO_GUNS = { "m1", "m1", "m1", "m1", "m3", "m3", "sten", "sten", "tommy", "m1Carbine" }
local PLAIN_RIFLE = { k98 = true, springfield = true } -- (a man the game gave something better keeps it)
-- the Americans' calls: name (for the message), weight, what it does at (x, y)
-- Weights (owner, 2026-12-22: "mavericks more often, doing strafes on the location.. maybe even the
-- rocket ones"; the game's Maverick directive is a fighter group hunting over the field): the
-- planes come about four times out of five. The shells land beside your men, not on them (owner, same
-- day: "more of a show and a spook than actually harm"): on 21 bunched Volkssturm in the open the
-- artillery kills about 3 (12 when aimed at them), the mortars 3.
G.MISS = { artillery = 450, mortars = 350 } -- how far to the left or right the shells start (up to 100 px more)
G.ROCKETS = { shots = 6, warn = 5 } -- the rocket run: rockets (the game's Me 262 fires 10), seconds of warning

-- The strafing run (owner, same day: "treat the meat before it gets cut"): it wounds the men it
-- passes over so the next blast kills them. Few hits, all along your thickest group (the game's
-- axisStrafe spreads 50 over the map's whole height); 10 leave about 18 of 21 bunched Volkssturm
-- wounded and 2 dead, and the rockets after it kill twice as many. No airburst in the calls: it hits
-- everyone within 300 px, the Americans too.
-- Two kinds (owner): the wide one wounds over a big area; the aimed one, a narrow line on your
-- thickest group, kills Wehrmacht too (about 5 of 21 bunched), so it is rare (owner: "very specific"):
-- only at ANSWER.bunched men standing together, never at an army half Volkssturm.
G.STRAFE = { hits = 24, length = 1200, spread = 200, warn = 5 }
-- Two strips since 2026-12-25, one from the guns of each wing, `gap` apart (owner: "more random and had 2 strips instead of 1,
-- because the plane has 2 sets of guns"; it was one even row, "a perfect 2-line strafe"): every hit anywhere along its strip and
-- up to `loose` px beside it, the whole pass up to `off` px beside the group and a little askew (`slant` px from end to end).
G.AIMED_STRAFE = { hits = 40, length = 900, gap = 160, loose = 35, off = 50, slant = 60, warn = 5 }
-- Smoke shells between the lines, then the Americans push through it: up close their shots hit far
-- more often. (push: seconds until they go; momentum: their % chance to advance, 0-100)
G.SMOKE = { ahead = 300, push = 20, range = 1800, momentum = 90 }

local function later(action, timer, arg1, arg2, arg3)
    local list = player.delayedAction
    if type(list) ~= "table" then return end
    list[#list + 1] = { action = action, timer = timer, arg1 = arg1 or 0, arg2 = arg2 or 0, arg3 = arg3 or 0, arg4 = 0, arg5 = 0 }
end

-- the strafing plane with its body over y (its picture's is 218 px down; the game flies it down the middle of the field)
function gsStrafePlane(x, y)
    local before = #player.planes
    spawnAxisPlane(x)
    if #player.planes > before and (tonumber(y) or 0) > 0 then player.planes[#player.planes].y = y - 218 end
end

local function give(most) return randNbr(2 * most + 1) - most - 1 end -- (-most to most)

-- the guns of both wings: G.AIMED_STRAFE
local function twinStrips(x, y, S, hit)
    y = math.max(100, math.min(620, y + give(S.off)))
    local slant = give(S.slant)
    later("gsStrafePlane", hit, x + 1200, y)
    for i = 1, S.hits do
        local along = randNbr(1000) / 1000
        local wing = i % 2 == 0 and S.gap / 2 or -S.gap / 2
        later("createExplosion", hit + 0.2 + along * 0.4, "flakExplosion", x + S.length * (0.5 - along),
            math.max(0, math.min(720, y + wing + slant * (along - 0.5) + give(S.loose))))
    end
end

-- It comes in ahead of the wave's other calls (none lands before about 7 s).
function G.strafeRun(x, y, kind)
    if (tonumber(player.airSuperiority) or 0) > 0 then return later("airSupTell", 2) end
    if (tonumber(player.counterIntelTimer) or 0) > 0 then x = x + 2050 end -- (as the game's axisStrafe)
    local S = kind or G.STRAFE
    local hit = 1 + S.warn
    later("playAxisStrafeSound", 1)
    if S.gap then return twinStrips(x, y, S, hit) end
    later("spawnAxisPlane", hit, x + 1200)
    for i = 1, S.hits do
        later("createExplosion", hit + 0.2 + i * 0.4 / S.hits, "flakExplosion",
            x + S.length / 2 - S.length * (i - 0.5) / S.hits + randNbr(30) - 15,
            math.max(0, math.min(720, y + randNbr(2 * S.spread) - S.spread)))
    end
end

local function beside(x, miss) return x + (randNbr(2) == 1 and -1 or 1) * (miss + randNbr(100)) end

-- The enemy's rocket plane (the game's Me 262, the P-38 on this side) flies over your men as its
-- rockets walk through them from the right. Not the game's me262Strike: there the plane passes
-- 8 seconds after the rockets have landed.
function G.rocketRun(x, y)
    local R = G.ROCKETS
    local t = randNbr(8) + 2
    local hit = t + R.warn
    later("playAxisStrafeSound", t)      -- a plane, and one of your men shouts
    later("playME262Sound", hit - 3)     -- its fly-by, about 3 s ahead of it
    later("spawnME262Plane", hit, x + 1200)
    local rx, ry = x + 200, y
    for i = 1, R.shots do
        later("spawnRocket", hit - 0.7 + i * 0.2, rx, ry) -- (each lands 1 s after it is fired)
        rx = rx - 40 - randNbr(60)
        ry = math.max(0, math.min(720, ry + randNbr(160) - 80))
    end
end

local pushIn = nil -- seconds until the Americans go through the smoke
function G.smokeCall()
    if not germanSmokePrefire then return end
    germanSmokePrefire(G.ownFrontLine() + G.SMOKE.ahead, 360)
    pushIn = G.SMOKE.push
end

function G.updatePush(dt)
    if not pushIn then return end
    pushIn = pushIn - (dt or 0)
    if pushIn > 0 then return end
    pushIn = nil
    local front = G.ownFrontLine()
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and d.dead == 0 and not d.gsRout and not d.gsCaptured and type(d.x) == "number"
            and d.x > front and d.x - front < G.SMOKE.range then
            d.momentum = math.max(tonumber(d.momentum) or 0, G.SMOKE.momentum)
        end
    end
end

-- (a weight may be a function of your army, G.army)
G.CROWD_CALLS = {
    { "artillery", 1, function(x, y) if germanArtyPrefire then germanArtyPrefire(beside(x, G.MISS.artillery), y) end end },
    { "heavy mortars", 1, function(x, y) if heavyMortars then heavyMortars(beside(x, G.MISS.mortars), y, 5) end end },
    { "a strafing run", 3, function(x, y) G.strafeRun(x, y) end },
    { "an aimed strafing run", function(a) return a.volks < 0.5 and (a.bunched or 0) >= G.ANSWER.bunched and 1 or 0 end,
        function(x, y) G.strafeRun(x, y, G.AIMED_STRAFE) end },
    { "smoke", 2, function() G.smokeCall() end },
    { "a rocket run", 3, function(x, y) G.rocketRun(x, y) end },
    -- (its siren 9 s ahead of the bombs' plane, as the game's own; until 0.21.2 it came unannounced)
    { "a ground attack", 1, function(x)
        local t = randNbr(8)
        later("playStukaSound", t)
        later("stukaStrafe", t + 9, x - 250)
    end },
}
G.COMMANDO_MAN = { health = 60, skill = 12, pinResist = 75, leaderGun = "bren", guns = { "sten", "sten", "stenMKVI" } }
G.RANGER_GUNS = { "m1", "m1", "m1", "m1", "m1", "m1", "bar", "bar", "tommy", "tommy" }

-- What the Americans send against what you field (owner, 2026-12-22). Of the wave's extra men
-- (CROWD.perExtra), a share is picked for your army; the rest are Big Red One riflemen.
G.ANSWER = {
    -- x your share of Volkssturm; each of them comes gunnerChance% of the time, else as a rifleman (owner:
    -- "4 is way too much, make it 3, and also have it be a chance")
    gunners = 0.4, gunnersMax = 3, gunnerChance = 50, guns = { "m1919", "m1919", "bar" },
    bunched = 8, -- the aimed strafe comes only at this many of your men within CROWD.cluster px
    rangers = 0.5, rangersMax = 5,                                     -- x your share of elite men
    elite = { ss = true, brand = true, fj = true },
    tanks = { panzer4 = true, panther = true, tiger = true, stug = true, flakPanzer = true },
    share = 0.5,  -- gunners and Rangers together: at most this much of the extra men
    waves = 3,    -- they answer your army's average over this many waves: a new tactic gets its moment
    -- bazookas (owner: "should be less but should be present when a vehicle is in play"): at any army
    -- size, each wave fills them up to 1 with a crewed vehicle of yours on the field, or 1 per tanksPer
    -- tanks, at most atMax; those still alive count. A gun on the ground is no vehicle.
    tanksPer = 2, atMax = 3,
    emplaced = { m5 = true, howitzer = true, mattress = true, bofor = true, m2hb = true, zb60 = true, fifty = true,
        pak36 = true, pak38 = true, pak40 = true, pak88 = true, flak30 = true, flak38 = true },
}

local function on()
    return G.active and G.active() and type(player) == "table" and player.gameType == 1 and player.mnb2SubGame ~= 8
        and type(player.deployedTroops) == "table"
end

local function frontLine()
    return type(alliedFrontLine) == "function" and alliedFrontLine() or 500
end
G.ownFrontLine = frontLine

local function nets()
    local list = {}
    for _, b in ipairs(player.buildings or {}) do
        if b.name == "camNet" and type(b.x) == "number" then list[#list + 1] = b end
    end
    return list
end

-- within 100 px of a cam net, as the game's squadSizer counts
local function netted(d, list)
    if type(d.x) ~= "number" or type(d.y) ~= "number" then return false end
    for _, n in ipairs(list) do
        if (n.x - d.x) ^ 2 + ((tonumber(n.y) or 0) - d.y) ^ 2 < 100 ^ 2 then return true end
    end
    return false
end

G.NET_COUNT = 0.5 -- what a man under a cam net counts for, next to one in the open

-- your army: men, the share (0-1) of Volkssturm and of elite men in it, elite men, crewed
-- vehicles, and the tanks among them
function G.army()
    local A = G.ANSWER
    local men, volks, elite, tanks, vehicles = 0, 0, 0, 0, 0
    local seenElite, list = 0, nets() -- (the commandos come for the elite they count: half under a net)
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled == 1 and (tonumber(d.health) or 0) > 0 then
            men = men + 1
            if d.gsGroup == "volks" then volks = volks + 1 elseif A.elite[d.gsGroup] then
                elite = elite + 1
                seenElite = seenElite + (netted(d, list) and G.NET_COUNT or 1)
            end
        end
    end
    for _, v in ipairs(player.deployedVehicles or {}) do
        if v.faction == "allied" and not A.emplaced[v.tag] and (v.dead or 0) == 0 and (tonumber(v.health) or 0) > 0
            and ((tonumber(v.driver) or 0) > 0 or (tonumber(v.gunner) or 0) > 0) then
            vehicles = vehicles + 1
            if A.tanks[v.tag] then tanks = tanks + 1 end
        end
    end
    local all = math.max(1, men)
    return { men = men, volks = volks / all, elite = elite / all, eliteMen = seenElite, tanks = tanks,
        vehicles = vehicles }
end

-- each wave: this army goes in the book (player.gsArmySeen, in the save), and what comes back is the
-- average over the last ANSWER.waves (waves before the first count as nothing)
function G.knownArmy(army)
    local book = type(player.gsArmySeen) == "table" and player.gsArmySeen or {}
    local wave = tonumber(player.currentWave) or 0
    if book[1] and (tonumber(book[#book].wave) or 0) > wave then book = {} end -- (a new match)
    player.gsArmySeen = book
    book[#book + 1] = { wave = wave, volks = army.volks, elite = army.elite, eliteMen = army.eliteMen }
    while #book > G.ANSWER.waves do table.remove(book, 1) end
    local known = { volks = 0, elite = 0, eliteMen = 0 }
    for _, seen in ipairs(book) do
        for k, v in pairs(known) do known[k] = v + (tonumber(seen[k]) or 0) / G.ANSWER.waves end
    end
    return known
end

-- all your men alive by their worth (G.WORTH), half under a cam net
function G.strength()
    local n, list = 0, nets()
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled == 1 and (tonumber(d.health) or 0) > 0 then
            n = n + (G.WORTH[d.gsGroup] or G.WORTH.wehr) * (netted(d, list) and G.NET_COUNT or 1)
        end
    end
    return n
end

-- How much of what your army brings has arrived by this wave: `least` up to wave `from`, then evenly up to all of it at `full`.
G.RAMP = { least = 0.2, from = 5, full = 60 }
function G.ramp()
    local R, wave = G.RAMP, tonumber(player.currentWave)
    if not wave then return 1 end
    return math.max(R.least, math.min(1, R.least + (1 - R.least) * (wave - R.from) / (R.full - R.from)))
end

-- How many players' army this is: co-op Classic's (the mnb_coop mod) size rule starts
-- at coopSizeLimit() (6 a player, at least 12) instead of the game's 6. So limit / 6; 1 outside co-op.
function G.crowdScale()
    local coop = rawget(_G, "mnbCoop")
    if type(coop) ~= "table" or type(coop.coopClassicRules) ~= "function" then return 1 end
    local ok, rules = pcall(coop.coopClassicRules)
    if not (ok and rules) then return 1 end
    local okL, limit = pcall(function() return type(coopSizeLimit) == "function" and tonumber(coopSizeLimit()) end)
    return math.max(1, (okL and limit or 12) / 6)
end

-- The one number everything here goes by: what your army is worth, less what is free for each player. 0: nothing special comes. (Until 2026-12-30 the
-- whole army was divided by the players.)
function G.armyPower()
    return math.max(0, math.floor(G.strength() - G.CROWD.free * G.crowdScale() + 0.5))
end

-- ---------------------------------------------------------------- 1. bigger waves
function G.extraForCrowd(power)
    local C = G.CROWD
    if power <= 0 then return 0 end
    local all = math.max(1, math.floor(math.min(C.maxExtra, math.ceil(power / C.perExtra)) * C.share + 0.5))
    return math.floor(all * G.ramp() + 0.5)
end

-- full morale, and not a 1-in-200 elite on top
local function steady(d)
    d.gsEliteRolled = true
    d.morale = math.max(tonumber(d.morale) or 0, G.CROWD_MAN.morale)
    d.maxMorale = math.max(tonumber(d.maxMorale) or 0, G.CROWD_MAN.morale)
end

-- one of the crowd's men: the Big Red One, with a gun of their own in place of the plain rifle
function G.makeCrowdMan(d)
    steady(d)
    d.gsCrowd = true
    d.skill = (tonumber(d.skill) or 6) + G.CROWD_MAN.skill
    local w = d.weapon
    if type(w) == "table" and PLAIN_RIFLE[w.tag] and type(weaponCreator) == "function" then
        weaponCreator(w, G.BRO_GUNS[randNbr(#G.BRO_GUNS)])
    end
end

-- ... or, three times as often, a plain GI of the 29th: he looks like the wave's own, and may turn out one of the elite
function G.makeCrowd29(d)
    d.maxMorale = math.max(tonumber(d.maxMorale) or 0, G.CROWD_MAN.morale)
    d.morale = math.max(tonumber(d.morale) or 0, G.CROWD_MAN.morale29)
end

-- a machine gunner of the 29th (G.watchGunners sets up his bipod)
function G.makeGunner(d)
    steady(d)
    d.spec, d.gsGunner = "gunner", true
    if type(weaponCreator) == "function" and type(d.weapon) == "table" then
        weaponCreator(d.weapon, G.ANSWER.guns[randNbr(#G.ANSWER.guns)])
    end
end

-- a Ranger: the game's SS underneath, with its numbers (as makeElite); G.watchRangers does the rest
function G.makeRangerMan(d)
    local E = G.ELITE
    d.tag, d.name, d.gsEliteRolled = "ss", "SS soldier", true
    d.maxHealth = (tonumber(d.maxHealth) or tonumber(d.health) or 100) + E.health
    d.health = (tonumber(d.health) or 100) + E.health
    d.skill = (tonumber(d.skill) or 30) + E.skill
    if type(d.morale) == "number" then d.morale = math.min(tonumber(d.maxMorale) or 100, d.morale + E.morale) end
end

-- a bazooka man, loaded (reloads: G.reloadBazookas)
function G.makeBazookaMan(d)
    steady(d)
    d.shrek, d.shrekShot, d.gsTankHunter = 1, 1, true
end

-- The game's AI hardly ever stops a gunner (on his bipod 6% of the time in a test) and rarely fires a
-- loaded bazooka (4 men, 2 rockets in 30 s), so these two do it themselves, looked at twice a second.
G.SPECIALISTS = { check = 0.5, gunRange = 700, hold = 12, rest = 5, rocketRange = 750, hull = 160 }

local function nearest(d, list, range, ok)
    local best, bestAt = nil, range * range
    for _, t in ipairs(list or {}) do
        if ok(t) and type(t.x) == "number" then
            local at = (t.x - d.x) ^ 2 + (t.y - d.y) ^ 2
            if at < bestAt then best, bestAt = t, at end
        end
    end
    return best, math.sqrt(bestAt)
end

local function yourMan(t) return t.faction == "allied" and t.playerControlled == 1 and t.dead == 0 and t.health > 10 end
local function yourVehicle(t)
    return t.faction == "allied" and (t.dead or 0) == 0 and (tonumber(t.health) or 0) > 0
        and ((tonumber(t.driver) or 0) > 0 or (tonumber(t.gunner) or 0) > 0)
end

-- a gunner who sees one of your men stops for SPECIALISTS.hold seconds, bipod down, then moves up again
function G.setUpGun(d)
    local S = G.SPECIALISTS
    if d.gsAway then return false end
    local reach, hold = S.gunRange, S.hold
    if G.gunReach then local r, h = G.gunReach() reach, hold = r or reach, h or hold end -- (late in a match from further back, and longer: script_usHard.lua)
    local man = nearest(d, player.deployedTroops, reach, yourMan)
    if not man or (los2 and not los2(d, man)) then return false end
    d.gsHold, d.gsHoldX, d.gsHoldY = hold, d.x, d.y
    d.targetx, d.targety, d.moving = d.x, d.y, 0
    if d.bipod ~= 1 then
        if type(buffer) == "function" and type(d.buff) == "table" then buffer(d, "bipod") end
        d.bipod = 1
    end
    return true
end

-- a loaded bazooka man who sees a crewed vehicle of yours fires (the game's own firing state)
function G.fireRocket(d)
    local v, far = nearest(d, player.deployedVehicles, G.SPECIALISTS.rocketRange, yourVehicle)
    if not v then return false end
    -- (the game's los counts the vehicle's own hull as in the way: look as far as its edge)
    local part = math.max(0, far - G.SPECIALISTS.hull) / math.max(far, 1)
    if los and part > 0 and not los(d.x, d.x + (v.x - d.x) * part, d.y, d.y + (v.y - d.y) * part) then return false end
    local spread = math.max(1, math.floor(far / 10))
    d.state, d.stateTimer, d.actionTimer, d.temporaryStop = "bazooka1", 1 + randNbr(100) / 100, 3, 3
    d.fragx = v.x - (spread - randNbr(spread * 2))
    d.fragy = v.y - (spread - randNbr(spread * 2))
    d.rotation = math.atan2(d.y - v.y, d.x - v.x) + 1.5
    return true
end

function G.watchSpecialists(dt)
    local S = G.SPECIALISTS
    for _, d in ipairs(player.deployedTroops) do
        if (d.gsGunner or d.gsTankHunter) and d.dead == 0 and d.health > 10 and not d.gsRout and not d.gsCaptured then
            local free = d.pinned ~= 1 and (tonumber(d.onFire) or 0) == 0
            if d.gsHold then
                d.gsHold = d.gsHold - (dt or 0)
                d.targetx, d.targety = d.gsHoldX, d.gsHoldY
                d.patrolTimer = math.max(tonumber(d.patrolTimer) or 0, 1)
                if d.gsHold <= 0 or not free then
                    d.gsHold, d.gsHoldX, d.gsHoldY, d.gsLook = nil, nil, nil, S.rest
                    d.patrolTimer = 0
                end
            else
                d.gsLook = (d.gsLook or randNbr(10) / 20) - (dt or 0)
                if d.gsLook <= 0 then
                    d.gsLook = S.check
                    if free and d.gsGunner then
                        G.setUpGun(d)
                    elseif free and (tonumber(d.shrekShot) or 0) > 0 and (d.state == "idle" or d.state == "aim") then
                        G.fireRocket(d)
                    end
                end
            end
        end
    end
end

-- how many of `extra` men come as gunners (at most) and as Rangers against this army
function G.answerFor(extra, army)
    local A = G.ANSWER
    local gunners = math.min(A.gunnersMax, math.floor(extra * A.gunners * army.volks + 0.5))
    local rangers = math.min(A.rangersMax, math.floor(extra * A.rangers * army.elite + 0.5))
    local most = math.ceil(extra * A.share)
    gunners = math.min(gunners, most)
    return gunners, math.min(rangers, most - gunners)
end

function G.reinforceWave(power, army)
    local extra = G.extraForCrowd(power or G.armyPower())
    if extra <= 0 or type(spawnAxisTroops) ~= "function" then return 0 end
    local most, rangers = G.answerFor(extra, army or G.army())
    local gunners = 0
    for _ = 1, most do
        if randNbr(100) <= G.ANSWER.gunnerChance then gunners = gunners + 1 end
    end
    local wave = tonumber(player.currentWave) or 99
    local x = math.min(14000, frontLine() + (wave <= 10 and 750 or 1500))
    -- the last of them may be an officer (script_usOfficers.lua); of the riflemen, the Big Red One comes last
    local C, here = G.CROWD, G.officersHere and G.officersHere() or 99
    local led = extra >= C.officerFrom and here < (extra >= C.officerTwo and 2 or 1) and randNbr(100) <= C.officerChance and 1 or 0
    local plain = extra - gunners - rangers - led
    local bros = plain >= 2 and math.max(1, math.floor(plain * C.bigRedOne + 0.5)) or 0
    for n = 1, extra do
        local make = n <= gunners and G.makeGunner or n <= gunners + rangers and G.makeRangerMan or n > extra - led and G.makeOfficer
            or n > extra - led - bros and G.makeCrowdMan or G.makeCrowd29
        local before = #player.deployedTroops
        spawnAxisTroops(x, randNbr(720), "")
        for i = before + 1, #player.deployedTroops do
            local d = player.deployedTroops[i]
            if d.faction == "axis" and d.tag == "axis" then make(d) end
        end
    end
    return extra
end

function G.bazookasWanted(army)
    local A = G.ANSWER
    if (army.vehicles or 0) <= 0 then return 0 end
    return math.max(1, math.min(A.atMax, math.ceil((army.tanks or 0) / A.tanksPer)))
end

function G.bazookasHere()
    local n = 0
    for _, d in ipairs(player.deployedTroops) do
        if d.gsTankHunter and d.faction == "axis" and d.dead == 0 and d.health > 10 and not d.gsCaptured then n = n + 1 end
    end
    return n
end

function G.spawnBazookas(n)
    if n <= 0 or type(spawnAxisTroops) ~= "function" then return 0 end
    local x = math.min(14000, frontLine() + 1500)
    for _ = 1, n do
        local before = #player.deployedTroops
        spawnAxisTroops(x + randNbr(150), randNbr(720), "")
        for i = before + 1, #player.deployedTroops do
            local d = player.deployedTroops[i]
            if d.faction == "axis" and d.tag == "axis" then G.makeBazookaMan(d) end
        end
    end
    return n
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
function G.makeCommando(d, first)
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
        weaponCreator(d.weapon, first and C.leaderGun or C.guns[randNbr(#C.guns)])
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
        if d.faction == "axis" then G.makeCommando(d, n >= 3 and i == before + 1) end -- (a Bren from 3 men)
    end
    return #player.deployedTroops - before
end

-- an American's grenades drop as loot when he dies (dropLoot, one per grenade): endless ones (9999)
-- must not. A commando's, and those of a man of yours who went over to them with his (a Brandenburger,
-- or anyone you bought grenades for: script_turncoats.lua)
local ENDLESS = 100
local vanillaDropLoot = dropLoot
function dropLoot(dude, ...)
    if type(dude) == "table" and dude.faction == "axis" and (tonumber(dude.frags) or 0) >= ENDLESS then dude.frags = 0 end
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
-- Gebüsch you plant: script_build.lua). away: { x, y, px }, nobody within so many px of there.
function G.crowdTarget(away)
    local nets = {}
    for _, b in ipairs(player.buildings or {}) do
        if b.name == "camNet" and type(b.x) == "number" then nets[#nets + 1] = b end
    end
    local list = {}
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled == 1 and (d.dead or 0) == 0 and (tonumber(d.health) or 0) > 0
            and type(d.x) == "number" and type(d.y) == "number" then
            local hidden = away and (d.x - away.x) ^ 2 + (d.y - away.y) ^ 2 < away.px ^ 2 or false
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
            if not hidden or (G.givenAway and G.givenAway(d)) then list[#list + 1] = d end -- (script_usOfficers.lua G.askWounded)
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
    return best[randNbr(#best)], most -- (the man, and how many stand round him, himself too)
end

-- a call by weight against this army, none of the kinds in `used` (call name -> true)
function G.pickCall(used, army)
    local left, weights, total = {}, {}, 0
    for _, c in ipairs(G.CROWD_CALLS) do
        local w = c[2]
        if type(w) == "function" then w = w(army or G.army()) end
        if w > 0 and not (used and used[c[1]]) then
            left[#left + 1], weights[#left + 1], total = c, w, total + w
        end
    end
    if total <= 0 then return nil end
    local roll = randNbr(total)
    for i, c in ipairs(left) do
        roll = roll - weights[i]
        if roll <= 0 then return c end
    end
    return left[1]
end

-- what your lookout says about each (G.notice)
local NOTICED = {
    ["artillery"] = "Artillery coming in!", ["heavy mortars"] = "Mortars coming in!", ["smoke"] = "Smoke! They'll come through it!",
    ["a strafing run"] = "Fighters! A strafing run!", ["an aimed strafing run"] = "Fighters! They're coming right at us!",
    ["a rocket run"] = "A P-38 with rockets!", ["a ground attack"] = "Bombers coming in!",
}

-- one call, none of the kinds in `used`, on your men in the open; its name, or nil with nobody there. It lands G.SUPPORT.lead s later than it would on
-- its own, where they stood when it was made
function G.oneCall(used, army)
    local target, bunched = G.crowdTarget()
    if not target then return nil end
    army = army or G.army()
    army.bunched = bunched
    local call = G.pickCall(used, army)
    if not call then return nil end
    local queue = type(player.delayedAction) == "table" and player.delayedAction or {}
    local before = #queue
    call[3](target.x, target.y)
    for i = before + 1, #queue do queue[i].timer = (tonumber(queue[i].timer) or 0) + G.SUPPORT.lead end
    G.notice(NOTICED[call[1]] or "They're calling something in!")
    return call[1]
end

-- ---------------------------------------------------------------- who notices what is coming
-- your Jäger, and the scouts of any group, who can: on their feet, near the front of your line (in the co-op's "Defend the middle" either end of it: its
-- west end is where the others of yours stand)
function G.lookouts()
    local list, west = {}, nil
    local coop = rawget(_G, "mnbCoop")
    local D = type(coop) == "table" and coop.defense
    local both = type(D) == "table" and type(D.active) == "function" and D.active()
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled == 1 and (d.dead or 0) == 0 and (tonumber(d.health) or 0) > 10 and type(d.x) == "number" then
            if d.spec == "scout" or d.gsGroup == "jager" then
                if (tonumber(d.pinned) or 0) == 0 then list[#list + 1] = d end
            elseif both then west = math.min(west or d.x, d.x) end
        end
    end
    local front, near = frontLine(), {}
    for _, d in ipairs(list) do
        if d.x >= front - G.LOOKOUT.near or west and d.x <= west + G.LOOKOUT.near then near[#near + 1] = d end
    end
    return near
end
-- one of them notices it, or nobody does. He says it himself, and it is announced (in co-op to everybody). Returns him
function G.notice(words)
    for _, d in ipairs(G.lookouts()) do
        if randNbr(100) <= G.LOOKOUT.chance then
            if floatyText then floatyText(d, words) end
            local announce = G.announceOwn or anounceStuff
            if announce then announce(words) end
            return d
        end
    end
end

-- their vehicles, once for all that turned up together (a blitz's are announced as it is: maxMorale 97)
local known, knownList = setmetatable({}, { __mode = "k" }), nil
function G.noticeVehicles()
    local list = player.deployedVehicles
    if type(list) ~= "table" then return end
    local new = 0
    for _, v in ipairs(list) do
        if v.faction == "axis" and not known[v] then
            known[v] = true
            if v.maxMorale ~= 97 and (tonumber(v.dead) or 0) == 0 and (tonumber(v.health) or 0) > 0 then new = new + 1 end
        end
    end
    if list ~= knownList then knownList = list return end -- (a battle begun or loaded: they were there already)
    if new > 0 then G.notice(new == 1 and "A vehicle is coming!" or "Vehicles are coming!") end
end

-- ---------------------------------------------------------------- the calls of their headquarters
-- at this wave: how many at most, the power for each, and the chance (%) of each
function G.supportPlan(wave)
    local S, k = G.SUPPORT, 1
    wave = wave or tonumber(player.currentWave) or 0
    while S[k + 1] and wave >= S[k + 1].from do k = k + 1 end
    local row, last = S[k], S[#S]
    local chance = row.chance
    if row == S[#S - 1] then chance = chance + (last.chance - chance) * (wave - row.from) / (last.from - row.from) end
    return row.most, row.per, chance
end
local madeThisWave = {} -- (the kinds that came: none twice in one wave)
function gsArmyCall() -- (a name the game's queue can call, also from a save)
    if not on() then return end
    local name = G.oneCall(madeThisWave)
    if name then madeThisWave[name] = true end
end

-- what this wave's support brings for an army of this power (returned for the tests)
-- (army: what they know of yours, G.knownArmy; now: yours at this moment)
function G.waveSupport(power, army, now)
    local C, S = G.CROWD, G.SUPPORT
    army = army or G.army()
    now = now or army
    local done = { vehicle = 0, commandos = 0, bazookas = 0, calls = 0 }
    -- by what you field, at any army size
    done.bazookas = G.spawnBazookas(G.bazookasWanted(now) - G.bazookasHere())
    local team = math.min(C.commandoMax, math.floor(army.eliteMen / G.crowdScale() / C.commandoPer * G.ramp() + 0.01))
    if team > 0 and due("gsCrowdCommandos", C.commandoEvery) then done.commandos = G.spawnCommandos(team) end
    madeThisWave = {}
    if power <= 0 then return done end
    local most, per, chance = G.supportPlan()
    for _ = 1, math.min(most, math.floor(power / per + 0.001)) do
        if randNbr(100) <= chance * G.ramp() then
            later("gsArmyCall", S.first + done.calls * S.gap)
            done.calls = done.calls + 1
        end
    end
    if power >= C.vehicleFrom and (tonumber(player.noEnemyTanks) or 0) <= 0 and due("gsCrowdVehicle", C.vehicleEvery) then
        local spawn = randNbr(2) == 1 and rawget(_G, "spawnOpel") or rawget(_G, "spawnPanzer")
        if type(spawn) == "function" then spawn(); done.vehicle = 1 end
    end
    return done
end

-- each wave: your army right now decides both
function G.answerCrowd()
    local power, now = G.armyPower(), G.army()
    local known = G.knownArmy(now)
    local extra = G.reinforceWave(power, known)
    local done = G.waveSupport(power, known, now)
    done.bursts = G.pileBursts and G.pileBursts() or 0 -- (script_usHard.lua)
    if G.sendIntel then done.intel = G.sendIntel() and 1 or 0 end -- (the intelligence officer: script_usOfficers.lua)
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
G.US_BAZOOKA = { reload = 20 } -- (10 until 2026-12-22: they really fire now, G.fireRocket)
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
    if not (G.paused and G.paused()) then
        G.reloadBazookas(dt)
        if on() then
            G.updatePush(dt)
            G.noticeVehicles()
            G.watchSpecialists(dt)
        end
    end
    return unpack(results)
end
