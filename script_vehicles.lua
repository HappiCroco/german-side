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
local US_OF = {} -- German tag -> the US tag it was called as
for us, c in pairs(G.CONVERT) do US_OF[c.tag] = us end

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
    local ok = pcall(spawn)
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

-- Turns the US vehicle v into the German machine of G.CONVERT[v.tag]; false if the game's
-- German spawn didn't give one (the vehicle then stays as the game made it).
function G.convert(v)
    local c = type(v) == "table" and G.CONVERT[v.tag]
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

-- The game's US spawns; when they add a tank in Classic, it becomes the German one.
local function convertNew(list, before)
    if not active() or type(list) ~= "table" then return end
    for i = before + 1, #list do
        if type(list[i]) == "table" and list[i].faction == "allied" then G.convert(list[i]) end
    end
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
    local results = { pcall(vanillaCreateReplacementVehicle, vehicle, ...) }
    vehicle.tag = german
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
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
    player.tp = player.tp - extra
    player.sessionTPSpent = (player.sessionTPSpent or 0) + extra
    player.tpSpentTotal = (player.tpSpentTotal or 0) + extra
    return unpack(results)
end

-- ---------------------------------------------------------------- names on the hover card
-- displayVehicle prints "<call sign>, <tag>|<hp>"; your vehicles show their German name
G.VEHICLE_NAMES = {
    panzer4 = "Panzer IV", stug = "StuG III", panther = "Panther", tiger = "Tiger",
    jeep = "Kubelwagen", m20 = "Sd.Kfz. 222", greyHound = "Puma", halfTrack = "Sd.Kfz. 251",
    ambulance = "Opel Blitz", m5 = "Pak 38", howitzer = "leFH 18", landMattress = "Nebelwerfer",
    bofor = "Flak 38", m2hb = "ZB 60",
}
local vanillaDisplayVehicle = displayVehicle
function displayVehicle(idz, ...)
    local i = active() and convertedId2 and convertedId2(idz)
    local v = i and vehicles() and vehicles()[i]
    local name = type(v) == "table" and v.faction == "allied" and G.VEHICLE_NAMES[v.tag]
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
    mnb2CallGrey = "Call a Puma armoured car [10tp]",
    greyTxt = "Puma requested!!",
    mnb2CallM20 = "Call a Sd.Kfz. 222 scout car. Armored recce with a heavy MG, right click for smoke screen \n 3% of revealing all enemies, when nearby friendlies kill a soldier.[7tp]",
    mnb2CallM5 = "Call a Pak 38 AT gun [8tp]",
    mnb2CallHowitzer = "Mobile artillery. A leFH 18 field howitzer that fires every 30 seconds. Can change oridance. \n Target must be 2000 pixels away and spotted.[8tp]",
    mnb2CallMattress = "Mobile artillery. A Nebelwerfer that will fire 16 rockets arty every 2 min. \n Target must be 2000 pixels away and spotted.[12tp]",
    mnb2CallHalfTrack = "Call a Sd.Kfz. 251 halftrack that acts as a spawn point, can be upgraded.[6tp]",
    mnb2CallAmbulance = "Opel Blitz ambulance. Fast heals soldiers under 50 hp, will flee if attacked [3tp]",
    mnb2CallFifty = "Place a ZB 60 heavy machine gun [3tp]",
    mnb2CallBofor = "Place a Flak 38 autocannon [8tp]",
    -- the halftrack's upgrades (mnb2MenuDisplay 8), as the 251 wears them (script_halftrack.lua)
    mnb2Upgrade2 = "HQ Sd.Kfz. 251/3\n cargo drop +3%, 10% to give extra tp per wave, \n soldiers nearby hq can make calls[4tp]",
    mnb2Upgrade3 = "GrW 34 hvy Mortar\n Fires 3 rounds per waves of heavy mortar [5tp]",
    mnb2Upgrade4 = "PaK 40 (251/22)\nfires heavy shells as arty, target must be 2000 pixels away\n and spotted [6tp]",
    mnb2Upgrade5 = "Drilling\nequip your halftrack with a devastating triple MG 151 [8tp]",
    -- step 11: your air support flies German planes (script_planes.lua)
    mnb2Lightning = "Call an Me 262 to do an horizontal rocket strike [2tp]",
    mnb2GroundAttack = "Call a Stuka ground attack on location [2tp]",
    skillText_23 = "Me 262",
    playerSkillText_23 = "Me 262: Call in a jet fighter to do a rocket run on a target. The plane will fire 5 rockets + 1 per rarity tier.",
    skillText_24 = "Stuka",
    playerSkillText_24 = "Stuka: Call in a Stuka to saturate an area with its guns. + 3 rounds per rarity tier.",
    fiftyPlaceMNB2 = "Where do you want to place your ZB 60?",
    boforPlaceMNB2 = "Where do you want to place your Flak 38?",
}

local saved = nil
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
end

local vanillaLoveUpdate = love.update
function love.update(...)
    G.updateVehicleButtons()
    if vanillaLoveUpdate then return vanillaLoveUpdate(...) end
end

-- Their pictures: the vehicle menu (displayMNB2, mnb2MenuDisplay 7, mnb2.lua ~1463) draws
-- the tank buttons with these globals; ours stand in only while that menu draws (some of
-- them are skill icons used elsewhere too).
G.MENU_ICONS = { churchillIcon = "tiger", playerSkillIcon4 = "panther", officer_skill_3 = "panzer4", m10Icon = "stug" }
local vanillaDisplayMNB2 = displayMNB2
function displayMNB2(...)
    if not (active() and mnb2MenuDisplay == 7) then return vanillaDisplayMNB2(...) end
    local before = {}
    for name, icon in pairs(G.MENU_ICONS) do
        local ok, picture = pcall(G.icon, icon)
        if ok and picture then
            before[name] = rawget(_G, name)
            _G[name] = picture
        end
    end
    local results = { pcall(vanillaDisplayMNB2, ...) }
    for name, picture in pairs(before) do _G[name] = picture end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

return G
