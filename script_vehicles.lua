-- =========================================================
-- GERMAN SIDE: YOUR VEHICLES (steps 9 and 10 of plans/steps.md)
-- Your four tanks become the real German machines: the Stuart button calls a
-- Panzer IV, the M10 a StuG III, the Sherman a Panther, the Churchill a Tiger.
-- The game's own US spawn runs first, so the tank is on your side, placed and
-- ordered like any of your vehicles; then it takes the German one's tag and
-- machine numbers (health, armour, speed, turret or not, gun, MG, optics),
-- read from the game's own German spawn function run on a scratch list, so a
-- game update's numbers come along by themselves. Everything the game decides
-- by tag follows the tag: the shell and its damage, the Tiger's glancing rule,
-- the AI (all four run tankAI), the sounds. The StuG has no turret: like the
-- enemy's, it turns its whole hull to aim (ai.lua ~3484, ~3608).
-- Hits ignore pictures: the game measures every hit from a vehicle's centre
-- point with distances set by the weapon (urb_engine.lua ~11522), so a German
-- machine on your side is hit exactly like the enemy's.
-- Your other vehicles keep their US machine (each has a job the game ties to
-- its US tag: the ambulance heals, the halftrack is a spawn point with
-- upgrades, the M20 lays smoke, the guns and artillery take your orders) and
-- only wear the German look (script_vehicleLooks.lua).
-- Buttons: our own tank icons (script_icons.lua) on the buy menu, German texts,
-- the Panzer IV costs 15 TP (the Stuart's 12 was for a 175 HP light tank).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

local function active()
    return G.active and G.active()
end

-- US tag -> the German machine it becomes
G.CONVERT = {
    churchill = { spawn = "spawnTiger", tag = "tiger", callSign = "Tiger" },
    sherman = { spawn = "spawnPanther", tag = "panther", callSign = "Panther" },
    stuart = { spawn = "spawnPanzer", tag = "panzer4", callSign = "Panzer" },
    m10 = { spawn = "spawnStug", tag = "stug", callSign = "StuG" },
}
-- German machines with no US button of their own (owner, 2026-12-17: "make our own vehicle that
-- copies the flak panzer"): made from the US Stuart spawn like the Panzer IV, then given this
-- machine's numbers (G.spawnOwnMachine)
G.OWN_MACHINES = {
    flakPanzer = { spawn = "spawnFlakPanzer", tag = "flakPanzer", callSign = "Flakpanzer", base = "stuart" },
}
local US_OF = {} -- German tag -> the US tag it was called as
for us, c in pairs(G.CONVERT) do US_OF[c.tag] = us end
for _, c in pairs(G.OWN_MACHINES) do US_OF[c.tag] = c.base end

-- the machine's own numbers, copied from the German spawn; the rest (side, place,
-- orders, id, crew, timers, call sign) stays the US spawn's
G.MACHINE = {
    "tag", "armor", "health", "maxHealth", "speed", "pivotSpeed", "turret", "bodyGun", "turretSpeed",
    "cannonAmmo", "mainGun", "reloadTime", "vehicleFOV", "turretFOV", "detectRange", "free360",
    "coax", "coaxCurrentAmmo", "coaxMaxAmmo", "coaxAmmo", "coaxDamage", "coaxMaxBurst", "coaxMaxBurstTimer",
    "secondTurret", "secondTurretGunner", "secondTurretxOffset", "secondTurretyOffset", "secondTurretMaxBurst",
    "secondTurretMaxBurstTimer", "secondTurretSpeed", "secondTurretDamage", "secondTurretType",
    "maxPassengers", "paxMax", "arty", "rockets", "maxRockets", "rocketsReloadTimerMax", "rocketsROF",
    "showGunner", "showDriver", "showSecondaryGunner",
}

-- The game's German spawn run on an empty scratch list, never seen by the battle:
-- returns the vehicle it made, or nil. Some spawns hold their tank back early in
-- a campaign (player.gainz gates, else a motorbike), so gainz is raised for the call.
local function germanTemplate(spawnName, wantTag)
    local spawn = rawget(_G, spawnName)
    if type(spawn) ~= "function" then return nil end
    local real, gainz = player.deployedVehicles, player.gainz
    player.deployedVehicles = {}
    player.gainz = math.max(tonumber(gainz) or 0, 100)
    -- Nobody is told of it: QuarterMaster announces each new vehicle (vehicle_spawned), and a difficulty mod
    -- took this one for an enemy (a player, 2026-12-23: "300 for the Tiger", TURBO's enemy vehicle health at
    -- 50%), scaled it before we read it, or sent copies of it into the battle.
    local events = type(rawget(_G, "QM")) == "table" and type(QM.Events) == "table" and QM.Events or nil
    local emit = events and events.emit
    if emit then events.emit = function() end end
    local ok = pcall(spawn)
    if emit then events.emit = emit end
    local made = player.deployedVehicles
    player.deployedVehicles, player.gainz = real, gainz
    if not ok then return nil end
    for _, v in ipairs(made) do
        if type(v) == "table" and v.tag == wantTag then return v end
    end
    return nil
end

-- The spawn made the machine's sounds under its own id (_G["tigerTrackSound" .. id]...):
-- hand them to our vehicle's id, where the game looks them up by tag.
local function moveSounds(fromId, toId)
    if fromId == nil or toId == nil then return end
    local suffix = tostring(fromId)
    local found = {}
    for key, value in pairs(_G) do
        if type(key) == "string" and #key > #suffix and key:sub(-#suffix) == suffix then
            local name = key:sub(1, #key - #suffix)
            if name:match("^%a+$") then found[name] = value end
        end
    end
    for name, value in pairs(found) do
        _G[name .. suffix] = nil
        _G[name .. tostring(toId)] = value
    end
end

-- Turns the US vehicle v into the German machine c (default: G.CONVERT[v.tag]); false if the
-- game's German spawn didn't give one (the vehicle then stays as the game made it).
function G.convert(v, c)
    c = type(v) == "table" and (c or G.CONVERT[v.tag])
    if not c then return false end
    local t = germanTemplate(c.spawn, c.tag)
    if not t then return false end
    for _, field in ipairs(G.MACHINE) do
        if t[field] ~= nil then v[field] = t[field] end
    end
    if v.bodyGun == 1 and v.turret == 0 then -- the gun points where the hull does
        v.turretCurrentAngle, v.turretTargetAngle = v.rotation, v.rotation
    end
    -- a turret number, like the ones painted on German tanks ("Tiger 131")
    v.callSign = c.callSign .. " " .. randNbr(3) .. randNbr(4) .. randNbr(9)
    moveSounds(t.id, v.id)
    if standarize then standarize(v) end -- the game's per-tag extras (anti-tank damage)
    return true
end

-- The game's US spawns; when they add a tank in Classic, it becomes the German one (or, while
-- spawnOwnMachine runs, the machine it asked for).
local asMachine = nil -- an OWN_MACHINES entry: the next allied vehicle of its base tag becomes it
local function convertNew(list, before)
    if not active() or type(list) ~= "table" or G.realVehicles then return end
    for i = before + 1, #list do
        local v = list[i]
        if type(v) == "table" and v.faction == "allied" then
            G.convert(v, asMachine and v.tag == asMachine.base and asMachine or nil)
        end
    end
end

-- One of G.OWN_MACHINES on your side, through its base's US spawn: the vehicle, or nil.
function G.spawnOwnMachine(tag)
    local c = G.OWN_MACHINES[tag]
    local spawn = c and rawget(_G, "spawn" .. c.base:sub(1, 1):upper() .. c.base:sub(2))
    local list = type(player) == "table" and player.deployedVehicles
    if not (c and type(spawn) == "function" and type(list) == "table") then return nil end
    local before = #list
    asMachine = c
    local ok, err = pcall(spawn)
    asMachine = nil
    if not ok then error(err, 0) end
    local v = #list > before and list[#list] or nil
    return v and v.tag == c.tag and v or nil
end

local function vehicles()
    return type(player) == "table" and player.deployedVehicles or nil
end

local vanillaSpawnChurchill = spawnChurchill
function spawnChurchill(...)
    local list = vehicles()
    local before = list and #list or 0
    local results = { vanillaSpawnChurchill(...) }
    convertNew(list, before)
    return unpack(results)
end

local vanillaSpawnSherman = spawnSherman
function spawnSherman(...)
    local list = vehicles()
    local before = list and #list or 0
    local results = { vanillaSpawnSherman(...) }
    convertNew(list, before)
    return unpack(results)
end

local vanillaSpawnStuart = spawnStuart
function spawnStuart(...)
    local list = vehicles()
    local before = list and #list or 0
    local results = { vanillaSpawnStuart(...) }
    convertNew(list, before)
    return unpack(results)
end

local vanillaSpawnM10 = spawnM10
function spawnM10(...)
    local list = vehicles()
    local before = list and #list or 0
    local results = { vanillaSpawnM10(...) }
    convertNew(list, before)
    return unpack(results)
end

-- An engineer who repairs a wreck to full health gets a new vehicle of the same
-- kind, but the game only knows the US kinds (createReplacementVehicle,
-- urb_engine.lua ~49708): the wreck answers to its US tag for that call, and the
-- US spawn it calls is converted again above.
local vanillaCreateReplacementVehicle = createReplacementVehicle
function createReplacementVehicle(vehicle, ...)
    local us = active() and type(vehicle) == "table" and vehicle.faction == "allied" and US_OF[vehicle.tag]
    if not us then return vanillaCreateReplacementVehicle(vehicle, ...) end
    local german = vehicle.tag
    vehicle.tag = us
    asMachine = G.OWN_MACHINES[german] -- (a Flakpanzer comes back as one, not as a Panzer IV)
    local results = { pcall(vanillaCreateReplacementVehicle, vehicle, ...) }
    asMachine = nil
    vehicle.tag = german
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- ---------------------------------------------------------------- no Flak 30 for the Americans
-- The game's Flak 30 is one picture with its gun in the body (turret 0, bodyGun), so in the
-- Bofors look (script_vehicleLooks.lua) only the Bofors' base showed (owner, 2026-12-16:
-- "get rid of" it). On this side every Flak 30 the game places (waves, maps) is a Flak 38
-- instead, which has a turret and wears the Bofors whole. Same gate as the game's own
-- (spawnFlak30 makes nothing below gainz 2 unless hardcore D-Day), and still exactly one
-- new vehicle: the callers move the list's last one right after.
local vanillaSpawnFlak30 = spawnFlak30
function spawnFlak30(...)
    local p = type(player) == "table" and player or nil
    if active() and p and type(spawnFlak38) == "function"
        and ((tonumber(p.gainz) or 0) > 1 or p.hardcoreDDay == 1) then
        return spawnFlak38()
    end
    return vanillaSpawnFlak30(...)
end

-- ---------------------------------------------------------------- no motorbike or Benz either
-- The game's German motorbike (bike) and Benz staff car had no American look (owner,
-- 2026-12-18: their Military Police waved them in, German). Here they come as a Kubelwagen,
-- which wears the Jeep (script_vehicleLooks.lua) and drives by the same AI as the bike
-- (bikeAI). Still exactly one new vehicle; if the Kubelwagen spawn makes none, the game's own.
local function kubelInstead()
    local p = type(player) == "table" and player or nil
    if not (active() and p and type(p.deployedVehicles) == "table" and type(spawnKubel) == "function") then
        return false
    end
    local before = #p.deployedVehicles
    spawnKubel()
    return #p.deployedVehicles > before
end

local vanillaSpawnBike = spawnBike
function spawnBike(...)
    if kubelInstead() then return end
    return vanillaSpawnBike(...)
end

local vanillaSpawnBenz = spawnBenz
function spawnBenz(...)
    if kubelInstead() then return end
    return vanillaSpawnBenz(...)
end

-- ---------------------------------------------------------------- driving on under fire
-- The game halts a Panzer IV, StuG or Tiger for 3 s whenever it spots an infantryman
-- (ai.lua ~4362, by tag, either side; braking keeps renewing the stop, ai.lua ~3472), so
-- ours stopped half way to the spot you sent them to (owner, 2026-11-27). Your US tanks
-- never had that rule: a source patch in qm.toml (germanSide-tankNoInfantryStop) skips
-- it for your converted tanks, which then drive like the Shermans they replace.
function G.keepsMoving(v)
    return active() and type(v) == "table" and v.faction == "allied" and US_OF[v.tag] ~= nil
end

-- ---------------------------------------------------------------- prices
-- The Panzer IV on the Stuart button: 300 HP and armour 2 for 15 TP. The game's
-- button checks and takes 12, so the wrapper checks 15 first and takes the rest after.
G.STUART_PRICE, G.STUART_VANILLA_PRICE = 15, 12
local vanillaStuartButton = mnb2CallStuartButton
function mnb2CallStuartButton(...)
    local extra = G.STUART_PRICE - G.STUART_VANILLA_PRICE
    if not active() or extra == 0 then return vanillaStuartButton(...) end
    if (player.tp or 0) < G.STUART_PRICE then
        if noTp then noTp() end
        justClicked, buttoned, mnb2MenuDisplay = 1, 1, 0
        return
    end
    local results = { vanillaStuartButton(...) }
    G.spendTP(extra)
    return unpack(results)
end

-- ---------------------------------------------------------------- names on the hover card
-- displayVehicle prints "<call sign>, <tag>|<hp>"; your vehicles show their German name, the
-- enemy's the American one they look like. The card is drawn while a vehicle wears its look
-- (tag "gsv<look>", script_vehicleLooks.lua), so names go by G.realTag.
G.VEHICLE_NAMES = {
    panzer4 = "Panzer IV", stug = "StuG III", panther = "Panther", tiger = "Tiger",
    jeep = "Kubelwagen", m20 = "Sd.Kfz. 222", greyHound = "Puma", halfTrack = "Sd.Kfz. 251",
    ambulance = "Opel Blitz ambulance", m5 = "Pak 38", howitzer = "leFH 18", landMattress = "Nebelwerfer",
    bofor = "Flak 38", m2hb = "ZB 60", horseCart = "Pferdewagen", flakPanzer = "Flakpanzer IV",
    weasel = "Kettenkrad", weaselBoxed = "Kettenkrad", priest = "Wespe", deuce = "Opel Blitz", clownCar = "Mercedes",
}
G.ENEMY_VEHICLE_NAMES = {
    panzer4 = "Sherman", stug = "M10", panther = "Churchill", tiger = "Churchill",
    puma = "Greyhound", sdkfz222 = "M20", kubel = "Jeep", sdkfz = "Halftrack", opel = "Deuce",
    sdkfz2 = "Weasel", sdkfz2Boxed = "Weasel", wespe = "M7 Priest", pak36 = "M5 gun", pak38 = "M5 gun", pak88 = "Bofors", germHowitzer = "Howitzer",
    nebel = "Land Mattress", flak38 = "Bofors", flak30 = "Bofors", zb60 = ".50 cal", horseCart = "Horse cart",
    flakPanzer = "M16 AA halftrack",
}
local vanillaDisplayVehicle = displayVehicle
function displayVehicle(idz, ...)
    local i = active() and convertedId2 and convertedId2(idz)
    local v = i and vehicles() and vehicles()[i]
    local name
    if type(v) == "table" then
        local tag = G.realTag and G.realTag(v) or v.tag
        local names = (v.faction == "allied") ~= (v.gsReal == true) and G.VEHICLE_NAMES or v.gsReal and { sherman = "Sherman" }
            or G.ENEMY_VEHICLE_NAMES
        -- a dressed vehicle with no name here still shows its own tag, never the look's
        name = v.gsName or names[tag] or (tag ~= v.tag and tag) or nil
    end
    if not name then return vanillaDisplayVehicle(idz, ...) end
    local tag = v.tag
    v.tag = name
    local results = { pcall(vanillaDisplayVehicle, idz, ...) }
    v.tag = tag
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- ---------------------------------------------------------------- the buttons
-- Their texts (read when the buttons are made each frame), swapped while a Classic match is on
local TEXTS = {
    mnb2CallChurchill = "Call the Tiger heavy tank. Its armour shrugs off half the anti-tank hits, and its 88 kills at long range. \n[20tp]",
    churchillTxt = "Tiger requested!!",
    mnb2CallSherman = "Call a Panther, 600 hp and a long 75 [20tp]",
    shermanTxt = "Panther requested!!",
    mnb2CallStuart = "Call a Panzer IV [15tp]",
    mnb2CallM10 = "Call a StuG III assault gun. No turret: it turns its hull to aim [13tp]",
    m10Txt = "StuG requested!!",
    mnb2CallJeep = "Call a Kubelwagen [5tp]",
    mnb2CallGrey = "Call a Puma with 4 Jäger aboard, right click it to drop them off [14tp]",
    greyTxt = "Puma requested!!",
    mnb2CallM20 = "Call a Sd.Kfz. 222 scout car. Armored recce with a heavy MG, right click for smoke screen \n 3% of revealing all enemies, when nearby friendlies kill a soldier.[7tp]",
    mnb2CallM5 = "Call a Pak 38 AT gun [8tp]",
    mnb2CallHowitzer = "Mobile artillery. A leFH 18 field howitzer that fires every 30 seconds. Can change oridance. \n Target must be 2000 pixels away and spotted.[8tp]",
    -- game 1.0's M7 Priest, yours the Wespe (script_vehicleLooks.lua)
    mnb2CallPriest = "Wespe, a leFH 18 on a Panzer II hull. Right click to switch between direct and indirect fire.\nIndirect fire needs a spotted target over 2000 pixels away. [15tp]",
    priestTxt = "Wespe requested!!",
    mnb2CallMattress = "Mobile artillery. A Nebelwerfer that will fire 16 rockets arty every 2 min. \n Target must be 2000 pixels away and spotted.[12tp]",
    mnb2CallHalfTrack = "Call a Sd.Kfz. 251 halftrack that acts as a spawn point, can be upgraded.[6tp]",
    mnb2CallAmbulance = "Opel Blitz ambulance. Fast heals soldiers under 50 hp, will flee if attacked [3tp]",
    mnb2CallFifty = "Place a ZB 60 heavy machine gun, helps against planes [3tp]",
    mnb2CallBofor = "Place a Flak 38 autocannon, can drive off planes [8tp]",
    -- the halftrack's upgrades (mnb2MenuDisplay 8), as the 251 wears them (script_halftrack.lua)
    mnb2Upgrade2 = "HQ Sd.Kfz. 251/3\n cargo drop +3%, 10% to give extra tp per wave, \n soldiers nearby hq can make calls[4tp]",
    mnb2Upgrade3 = "GrW 34 hvy Mortar\n Fires 3 rounds per waves of heavy mortar [5tp]",
    mnb2Upgrade4 = "PaK 40 (251/22)\nfires heavy shells as arty, target must be 2000 pixels away\n and spotted [6tp]",
    mnb2Upgrade5 = "Drilling\nequip your halftrack with a devastating triple MG 151,\n can drive off planes [8tp]",
    -- step 11: your air support flies German planes (script_planes.lua)
    mnb2Lightning = "Call an Me 262 to do an horizontal rocket strike [2tp]",
    mnb2GroundAttack = "Call a Stuka ground attack on location [2tp]",
    -- the radio menu, German (2026-12-17; the four new calls: script_radio.lua)
    mnb2Scout = "Call a Fieseler Storch recon plane [1tp]",
    mnb2Smoke = "Call a smoke screen [1tp]",
    mnb2AirBurst = "Call airburst artillery [4tp]",
    mnb2Mortar = "Call 12 cm heavy mortars [3tp]",
    mnb2Precision = "Call precision fire from an sFH 18 battery [3tp]",
    mnb2Arty = "Call a leFH 18 artillery strike [5tp]",
    mnb2Strafe = "Call an Fw 190 strafe run [2tp]",
    mnb2SitRep = "Lagebericht to your commander. Needs a radio man. 10% chance of 5 TP. [1 tp]",
    mnb2WP = "Call a Nebelwerfer salvo: 12 screaming rockets over a wide area [6tp]",
    mnb2B17 = "Launch 5 V-1s at a spot you click. About a minute in flight; they scatter round it [6tp]",
    mnb2Bomb = "Send two Goliaths to the spot. They blow up on the enemy [3tp]",
    mnb2AirSuperiority = "A Ju 52 drops 2 Panzerfausts by your radio man [1tp]",
    skillText_23 = "Me 262",
    -- (command abilities are the campaign's alone; what they cost: script_doctrineData.lua WAIT)
    playerSkillText_23 = "Me 262: Call in a jet fighter to do a rocket run on a target. The plane will fire 5 rockets + 1 per rarity tier. Costs 6.",
    skillText_24 = "Stuka",
    playerSkillText_24 = "Stuka: Call in a Stuka to saturate an area with its guns. + 3 rounds per rarity tier. Costs 6.",
    -- the command menu's Ranger training (owner, 2026-12-17): Sturmausbildung; the gun only
    -- replaces the plain rifle (script_weapons.lua G.TRAINING_SWAPS)
    mnb2Ranger = "Sturmausbildung: +5 cbt, +5 max hp, a Kar98k for the plain rifle [4tp]",
    -- the reinforcement bar's own two (script_reinforcements.lua: the paradrop 8 TP since
    -- 2026-12-18, its men Fallschirmjäger; the Sarge is your Feldwebel)
    mnb2CallPara = "Call 4 Fallschirmjäger to drop close to your lines or on a landing zone [8tp]",
    mnb2CallSarge = "Call the Feldwebel, hard hitting experienced hero unit (a super Jäger) \nthat buffs and unpins other soldiers. [12tp]",
    oneSargeTxt = "there's only one Feldwebel...",
    perkText6 = "Mentor: Each kill has 5% to call a Feldwebel the section can only have one Feldwebel",
    -- the airdrop's crate is a German one on this side (script_costume.lua G.CRATE_DRAW_AS)
    cargoCrateTxt = "This is a German supply drop crate!!",
    fiftyPlaceMNB2 = "Where do you want to place your ZB 60?",
    boforPlaceMNB2 = "Where do you want to place your Flak 38?",
    frontFarMNB2 = "Too far away: place it near one of your men.", -- (script_flak.lua G.gunNearMan)
    -- the 29th's buttons and texts, your division's (owner, 2026-12-20: "rename the 29th button"):
    -- the 352. Infanterie-Division, Grenadier-Regiment 916 held Omaha against the 116th
    mnb2CallRiflez = "Call a Schütze, Grenadier-Regiment 916, 352. Infanterie-Division [3tp]",
    mnb2Spirit = "Kampfgeist, put a soldier back to max health and max morale [3tp]",
    mnb2LetsGo = "Vorwärts!, all equipment timers are reset (frags, Panzerschreck) [1tp]",
    spiritTxt = "Click a soldier to fill him with Kampfgeist!",
    skillText_2 = "Kampfgeist",
    playerSkillText_2 = "Kampfgeist: Fill a soldier with fighting spirit, restoring him to maximum health and morale instantly. 1 less to wait for every 2 tiers above bronze. Costs 3.",
    skillText_16 = "Vorwärts!!",
    playerSkillText_16 = "Vorwärts!!: The 352nd has held this coast since the spring and nobody works harder. This ability will reset the skill timers of all soldiers to 0. Costs 3.",
    specTxt_commando = "Brandenburgers, the Abwehr's commandos. With 20 extra HP, they exhibit enhanced durability. Fearless in the face of danger, they never panic. Their training in hand-to-hand combat and infiltration allows them to operate stealthily behind enemy lines. They are best suited to raid enemy positions, making them a formidable asset to any mission.",
    -- the Americans, not the Germans
    mnb2Taunt = "Taunt the Americans, you've been warned.",
    mnb2Retreat = "Yield to the Americans.",
    -- the end: the war is over (winPara1Txt "On D-Day +" .. days .. winPara2Txt)
    winLetterTxt = "The war is over. Word came down the line today: the Americans and the Russians have met on the Elbe, and the Wehrmacht has laid down its arms. Your section held its ground longer than anyone had a right to expect, and most of the men who served under you will see home again because of it. \n \n Hand in your weapons, see to your wounded, and take your men home.",
    winPara2Txt = ", the war in Europe was over. Your section held to the end.",
    winPara4Txt = "The Americans lost ",
}

-- Pictures swapped for the whole match, not only while a menu draws: the game draws
-- rangerTraining on the command menu's button (mnb2.lua:1334) and over a man just trained
-- (iconCue, urb_engine.lua:3008), nowhere else. GPT's Sturmausbildung drawing
-- (script_menuIcons.lua "jaeger": a Kar98k and bayonet across an oak wreath).
-- The 29th's Spirit, Kampfgeist here (owner, 2026-12-20: "into the iron cross"): playerSkillIcon2,
-- the command menu's button (mnb2.lua:1331) and the same ability's icon in the ability bar and on
-- the skill screen (drawFiles.lua:1292, 2880, 3825, 3850): the Iron Cross
-- (script_menuIcons.lua eisernesKreuz).
G.MATCH_PICTURES = { rangerTraining = "jaeger", playerSkillIcon2 = "eisernesKreuz" }

local saved, savedPictures = nil, nil
function G.updateVehicleButtons()
    local want = active()
    if want and not saved then
        saved = {}
        for name, text in pairs(TEXTS) do
            saved[name] = rawget(_G, name)
            _G[name] = text
        end
    elseif not want and saved then
        for name in pairs(TEXTS) do _G[name] = saved[name] end
        saved = nil
    end
    if want and not savedPictures and G.icon and love.graphics and love.graphics.newCanvas then
        savedPictures = {}
        for name, icon in pairs(G.MATCH_PICTURES) do
            local ok, picture = pcall(G.icon, icon)
            if ok and picture then
                savedPictures[#savedPictures + 1] = { name, rawget(_G, name) }
                _G[name] = picture
            end
        end
    elseif not want and savedPictures then
        for _, s in ipairs(savedPictures) do _G[s[1]] = s[2] end
        savedPictures = nil
    end
end

-- ---------------------------------------------------------------- the enemy's M10s
-- The enemy's StuG is drawn as an M10 (script_vehicleLooks.lua); owner, 2026-12-17: it
-- should work "with hull and turret". So it gets the game's own M10 turret (spawnM10,
-- urb_engine.lua ~36123): a turret instead of the hull gun, no coax, turned slowly by
-- hand (turretSpeed 0.039, all the way round) with the hand-crank sound. Done once for
-- each enemy StuG on the field (not in spawnStug: your StuG is made from one, script above).
G.ENEMY_M10 = { turret = 1, bodyGun = 0, coax = 0, turretSpeed = 0.039, turretFOV = 360 }

function G.turretEnemyStugs()
    local list = type(player) == "table" and player.deployedVehicles
    if type(list) ~= "table" then return 0 end
    local n = 0
    for _, v in ipairs(list) do
        if type(v) == "table" and v.tag == "stug" and v.faction ~= "allied" and not v.gsM10Turret then
            v.gsM10Turret = true
            for field, value in pairs(G.ENEMY_M10) do v[field] = value end
            v.turretCurrentAngle = v.turretCurrentAngle or v.rotation
            local crank = rawget(_G, "manualTurret")
            if v.id ~= nil and crank and crank.clone then
                local old = rawget(_G, "tankTurretMove" .. v.id)
                if old and old.stop then old:stop() end
                v.turretSoundStarted = 0
                _G["tankTurretMove" .. v.id] = crank:clone()
            end
            n = n + 1
        end
    end
    return n
end

-- A gun without a turret turns with its hull, but the game draws its gunner at the turret's angle and
-- keeps that in step for a few tags only (ai.lua ~3492: the Pak 36, the bike...). Your Pak 38 (the M5)
-- spawns at 0 and turns to face the enemy: its gunner stayed behind, half a turn off, on the same
-- wheel as the other man (a player, 2026-12-22: "both were huddled around the left wheel").
function G.gunnersFollow()
    local list = type(player) == "table" and player.deployedVehicles
    if type(list) ~= "table" then return end
    for _, v in ipairs(list) do
        if type(v) == "table" and v.bodyGun == 1 and v.turret == 0 and v.rotation then v.turretCurrentAngle = v.rotation end
    end
end

local vanillaLoveUpdate = love.update
function love.update(...)
    G.updateVehicleButtons()
    if active() then
        G.turretEnemyStugs()
        G.gunnersFollow()
    end
    if vanillaLoveUpdate then return vanillaLoveUpdate(...) end
end

-- Their pictures: the vehicle menu (displayMNB2, mnb2MenuDisplay 7, mnb2.lua ~1463) draws
-- the tank buttons with these globals; ours stand in only while that menu draws (some of
-- them are skill icons used elsewhere too).
-- Since 2026-12-17 every button of the vehicle menu (7) and the radio menu (3) has ours
-- (script_menuIcons.lua; tools/menuIconPreview), keyed by the menu shown.
G.MENU_ICONS = {
    [7] = { commando_skill_3 = "kubel", playerSkillIcon17 = "pak38", officer_skill_3 = "panzer4",
        playerSkillIcon6 = "puma", playerSkillIcon4 = "panther", fiftyIcon = "zb60", boforIcon = "flak38",
        ambulanceIcon = "opel", m10Icon = "stug", halfTrackIcon = "sdkfz251", mattressIcon = "nebelwerfer",
        howitzerIcon = "leFH18", churchillIcon = "tiger", m20Icon = "sdkfz222",
        priestIcon = "wespeBody" }, -- (no drawing of ours yet: the game's Wespe, G.pictureIcon)
    [3] = { playerSkillIcon8 = "storch", playerSkillIcon14 = "smoke", playerSkillIcon18 = "airburst",
        playerSkillIcon5 = "mortar", playerSkillIcon9 = "precision", playerSkillIcon15 = "nebelSalvo",
        playerSkillIcon3 = "v1", comms_skill_1 = "fw190", comms_skill_2 = "goliath", comms_skill_3 = "leFHStrike",
        airSuperiority = "faustDrop", sitRepIcon = "lagebericht", playerSkillIcon23 = "me262", groundAttack = "stuka" },
}
local vanillaDisplayMNB2 = displayMNB2
function displayMNB2(...)
    local icons = active() and G.MENU_ICONS[mnb2MenuDisplay]
    if not icons then return vanillaDisplayMNB2(...) end
    -- every icon made before any is swapped in (the Lagebericht is the game's sitrep picture
    -- recoloured, and since the radio menu's reorder another icon stands in its slot)
    local made = {}
    for name, icon in pairs(icons) do
        local ok, picture = pcall(G.icon, icon)
        if not (ok and picture) and G.pictureIcon then ok, picture = pcall(G.pictureIcon, icon) end
        if ok and picture then made[#made + 1] = { name, picture } end
    end
    local before = {} -- { name, the game's picture } (a list, so a nil one is put back too)
    for _, m in ipairs(made) do
        before[#before + 1] = { m[1], rawget(_G, m[1]) }
        _G[m[1]] = m[2]
    end
    local results = { pcall(vanillaDisplayMNB2, ...) }
    for _, saved in ipairs(before) do _G[saved[1]] = saved[2] end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

return G
