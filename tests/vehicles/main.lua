-- germanSide vehicles test (steps 9-10): your tanks become German machines, the
-- other vehicles wear the other side's pictures.   lovec germanSide/tests/vehicles
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    function randNbr(n) return math.random(n) end
    local function sound(n) return { n = n, clone = function(self) return { n = self.n .. " clone" } end } end
    tigerTrackSound, hvyTankIdle, tankTurretMove = sound("tigerTrack"), sound("hvyIdle"), sound("turret")
    pantherTrackSound, pantherIdle, stugTrackSound = sound("pantherTrack"), sound("pantherIdle"), sound("stugTrack")
    panzerTrackSound, medTankIdle = sound("panzerTrack"), sound("medIdle")

    -- the game's spawns, cut down to what the mod reads
    local nextId = 1000
    local function add(v)
        nextId = nextId + 1
        v.id = nextId
        local list = player.deployedVehicles
        list[#list + 1] = v
        return v
    end
    local function us(tag, extra)
        return function()
            local v = add({ tag = tag, faction = "allied", x = 300, y = 200, rotation = math.rad(270),
                turretCurrentAngle = math.rad(270), callSign = "US " .. tag, operationalTimer = 240, xp = 10 })
            for k, val in pairs(extra or {}) do v[k] = val end
            _G["panzerTrackSound" .. v.id] = panzerTrackSound:clone()
        end
    end
    spawnChurchill = us("churchill", { health = 550, maxHealth = 550, speed = 20, turret = 1, bodyGun = 0 })
    spawnSherman = us("sherman", { health = 300, maxHealth = 300, speed = 48, turret = 1, bodyGun = 0, coax = 1 })
    spawnStuart = us("stuart", { health = 175, maxHealth = 175, speed = 68, turret = 1, bodyGun = 0 })
    spawnM10 = us("m10", { health = 450, maxHealth = 450, armor = 1, turret = 1, bodyGun = 0, coax = 1 })
    local function german(tag, gate, fields, sounds)
        return function()
            if gate and not (player.gainz > 5) then return add({ tag = "bike", faction = "axis" }) end
            local v = add({ tag = tag, faction = "axis", x = 12750, y = 300, rotation = math.rad(90), callSign = "",
                operationalTimer = 240, xp = 15 })
            for k, val in pairs(fields) do v[k] = val end
            for name, s in pairs(sounds) do _G[name .. v.id] = s:clone() end
        end
    end
    spawnTiger = german("tiger", true, { health = 600, maxHealth = 600, speed = 45, armor = 2, turret = 1, bodyGun = 0 },
        { tigerTrackSound = tigerTrackSound, hvyTankIdle = hvyTankIdle, tankTurretMove = tankTurretMove })
    spawnPanther = german("panther", false, { health = 600, maxHealth = 600, speed = 55, armor = 2, turret = 1, bodyGun = 0 },
        { pantherTrackSound = pantherTrackSound, pantherIdle = pantherIdle, tankTurretMove = tankTurretMove })
    spawnPanzer = german("panzer4", true, { health = 300, maxHealth = 300, speed = 50, armor = 2, turret = 1, bodyGun = 0 },
        { panzerTrackSound = panzerTrackSound, medTankIdle = medTankIdle, tankTurretMove = tankTurretMove })
    spawnStug = german("stug", true, { health = 300, maxHealth = 300, speed = 40, armor = 2, turret = 0, bodyGun = 1, coax = 0 },
        { stugTrackSound = stugTrackSound, medTankIdle = medTankIdle, tankTurretMove = tankTurretMove })
    function spawnFlak30() -- the game's: nothing below gainz 2 unless hardcore D-Day
        if player.gainz > 1 or player.hardcoreDDay == 1 then add({ tag = "flak30", faction = "axis", turret = 0, bodyGun = 1 }) end
    end
    function spawnFlak38() add({ tag = "flak38", faction = "axis", turret = 1 }) end
    function spawnBike() add({ tag = "bike", faction = "axis" }) end
    function spawnBenz() add({ tag = "benz", faction = "axis" }) end
    function spawnKubel() -- the game's: nothing below gainz 2 (unless hardcore D-Day or trench mode)
        if player.gainz > 1 then add({ tag = "kubel", faction = "axis" }) end
    end
    function standarize(v) v.atDam = (v.tag == "tiger" or v.tag == "panther") and 150 or 75 end
    function createReplacementVehicle(vehicle) -- the game's: knows only the US kinds
        if vehicle.tag == "sherman" then spawnSherman() elseif vehicle.tag == "m10" then spawnM10() else return end
        local new = player.deployedVehicles[#player.deployedVehicles]
        new.callSign, new.x = vehicle.callSign, vehicle.x
        vehicle.dead, vehicle.health = 1, 0
    end
    function noTp() noTpCalls = (noTpCalls or 0) + 1 end
    function mnb2CallStuartButton() -- the game's: checks and takes 12
        if player.tp >= 12 then player.tp = player.tp - 12; spawnStuart() else noTp() end
        mnb2MenuDisplay = 0
    end
    function convertedId2(id)
        for i, v in ipairs(player.deployedVehicles) do if v.id == id then return i end end
        return -1
    end
    function displayVehicle(idz)
        local v = player.deployedVehicles[convertedId2(idz)]
        shownText = v.callSign .. ", \n" .. v.tag .. "|" .. tostring(v.health) .. " hp"
    end
    local mountShots = 0
    function secondTurretMainGunActionsVsInfantry() mountShots = mountShots + 1 end -- the game's aim-and-fire
    function secondTurretMainGunActionsVsVehicles() mountShots = mountShots + 1 end
    churchillIcon, playerSkillIcon4, officer_skill_3, m10Icon = "game churchill", "game sherman", "game stuart", "game m10"
    function displayMNB2()
        menuIcons = { churchillIcon, playerSkillIcon4, officer_skill_3, m10Icon }
        shownIcons = {} -- what each of the menu's icon globals holds while the game draws it
        for name in pairs((germanSide.MENU_ICONS or {})[mnb2MenuDisplay] or {}) do shownIcons[name] = rawget(_G, name) end
    end
    mnb2CallChurchill, churchillTxt, mnb2CallStuart = "Call the Churchill heavy tank...", "Churchill requested!!", "Call a Stuart [12tp]"
    player = { gameType = 1, gsSide = "german", gainz = 1, tp = 20, deployedVehicles = {} }
    -- wrecks: the game's <tag>Explo leaves a husk named after the tag (or a fixed name)
    for _, h in ipairs({ "panzer4", "sherman", "jeep", "kubel", "halfTrack", "sdkfz", "stug", "m10" }) do
        _G[h .. "_husk"] = love.graphics.newImage(love.image.newImageData(1, 1))
    end
    local function explo(fixed)
        return function(veh) veh.dead = 1; table.insert(player.deco, { name = fixed or veh.tag .. "_husk" }) end
    end
    panzer4Explo, jeepExplo, halfTrackExplo, stugExplo, benzExplo = explo(), explo(), explo("halfTrack_husk"), explo(), explo()
    for _, f in ipairs({ "script_costume.lua", "script_icons.lua", "script_menuIcons.lua", "script_vehicles.lua", "script_halftrack.lua",
        "script_vehicleLooks.lua" }) do
        assert(loadfile(BASE .. f))()
    end
    local list = player.deployedVehicles

    -- the four tanks
    spawnChurchill()
    local v = list[1]
    check(#list == 1, "only your tank is in the battle (the German spawn ran on a scratch list)")
    check(v.tag == "tiger" and v.health == 600 and v.speed == 45, "the Churchill call gives a Tiger")
    check(v.faction == "allied" and v.x == 300 and v.rotation == math.rad(270), "on your side, placed like your tanks")
    check(v.callSign:match("^Tiger %d%d%d$"), "a turret-number call sign: " .. tostring(v.callSign))
    check(type(_G["tigerTrackSound" .. v.id]) == "table" and type(_G["hvyTankIdle" .. v.id]) == "table", "Tiger sounds under its id")
    check(v.atDam == 150, "the game's per-tag extras redone for the Tiger")
    check(player.gainz == 1, "the campaign gate is put back after the scratch spawn")
    spawnSherman()
    check(list[2].tag == "panther" and list[2].health == 600 and list[2].speed == 55, "the Sherman call gives a Panther")
    check(type(_G["pantherIdle" .. list[2].id]) == "table", "Panther sounds")
    spawnM10()
    local stug = list[3]
    check(stug.tag == "stug" and stug.turret == 0 and stug.bodyGun == 1 and stug.armor == 2, "the M10 call gives a turretless StuG")
    check(stug.coax == 0 and stug.health == 300, "with the StuG's numbers")
    check(stug.turretCurrentAngle == stug.rotation, "its gun points where the hull does")
    check(stug.xp == 10 and stug.operationalTimer == 240, "the crew and timers stay the US spawn's")

    -- the Stuart button: a Panzer IV for 15 TP
    player.tp = 14
    mnb2CallStuartButton()
    check(#list == 3 and player.tp == 14 and noTpCalls == 1, "14 TP can't buy the Panzer IV")
    player.tp = 20
    mnb2CallStuartButton()
    check(#list == 4 and list[4].tag == "panzer4" and player.tp == 5, "15 TP buys a Panzer IV (left 5): " .. player.tp)

    -- repairing a wreck gives the German machine again
    list[2].health, list[2].dead = 0, 1
    createReplacementVehicle(list[2])
    check(#list == 5 and list[5].tag == "panther" and list[5].callSign == list[2].callSign, "a repaired Panther wreck is a Panther")
    check(list[2].tag == "panther", "the wreck keeps its tag")

    -- hover card and buy-menu pictures
    displayVehicle(list[4].id)
    check(shownText:find("Panzer IV|300 hp", 1, true), "hover card names the Panzer IV: " .. tostring(shownText))
    check(list[4].tag == "panzer4", "tag back after the hover card")
    love.update(0)
    check(mnb2CallStuart:find("Panzer IV") and mnb2CallStuart:find("15tp") and churchillTxt:find("Tiger"), "button texts")
    mnb2MenuDisplay = 7
    displayMNB2()
    for i = 1, 4 do check(type(menuIcons[i]) == "userdata", "buy menu shows our icon " .. i) end
    check(churchillIcon == "game churchill" and officer_skill_3 == "game stuart", "the game's icons back after the menu")
    -- every button of both menus: ours while the menu draws, the game's after
    -- (1.0's Priest button wears the game's Wespe picture in the round badge: a stand-in for it)
    _G.wespeBody = love.graphics.newCanvas(8, 8)
    for menu, list in pairs(germanSide.MENU_ICONS) do
        for name in pairs(list) do if rawget(_G, name) == nil then _G[name] = "game " .. name end end
        mnb2MenuDisplay = menu
        displayMNB2()
        local ours = 0
        for name in pairs(list) do
            if type(shownIcons[name]) == "userdata" then ours = ours + 1 end
        end
        local n = 0
        for _ in pairs(list) do n = n + 1 end
        check(ours == n, "menu " .. menu .. ": all " .. n .. " buttons wear our icons (" .. ours .. ")")
        local stuck = {}
        for name in pairs(list) do
            if rawget(_G, name) == shownIcons[name] and type(shownIcons[name]) == "userdata" then stuck[#stuck + 1] = name end
        end
        check(#stuck == 0, "menu " .. menu .. ": the game's icons back after (still ours: " .. table.concat(stuck, ", ") .. ")")
    end

    -- vehicle looks
    local function pic() return love.graphics.newCanvas(2, 2) end
    for _, name in ipairs({ "shermanBody", "shermanTurret", "kubelBody", "kubelTurret", "kubelGunner", "m10Body", "m10Turret",
        "sdkfzBody", "sdkfzTurret", "halfTrackBody", "halfTrackSecondTurret1", "panzer4Body", "panzer4Turret" }) do
        _G[name] = pic()
    end
    local enemyPanzer = { tag = "panzer4", faction = "axis", turret = 1, secondTurret = 0, module = 0 }
    local enemyStug = { tag = "stug", faction = "axis", turret = 0, secondTurret = 0, module = 0 }
    local jeep = { tag = "jeep", faction = "allied", turret = 1, secondTurret = 0, module = 0 }
    local quad = { tag = "halfTrack", faction = "allied", turret = 0, secondTurret = 1, module = 0 }
    local ownPanzer = list[4]
    player.deployedVehicles = { enemyPanzer, enemyStug, jeep, quad, ownPanzer }
    germanSide.dressVehicles()
    check(enemyPanzer.tag == "gsvsherman" and gsvshermanBody == shermanBody, "enemy Panzer IV drawn as a Sherman")
    check(enemyStug.tag == "gsvm10" and enemyStug.turret == 1, "enemy StuG drawn as an M10, turret fixed on")
    check(jeep.tag == "gsvkubel" and gsvkubelGunner == kubelGunner, "your Jeep drawn as a Kubelwagen")
    check(type(gsvkubelDriver) == "userdata" and gsvkubelDriver:getWidth() == 1, "a crewman with no picture is a blank")
    check(quad.tag == "gsvsdkfzMount" and type(gsvsdkfzMountSecondTurret1) == "userdata", "your quad halftrack as a 251 with the mount")
    check(gsvsdkfzMountBody ~= sdkfzBody and gsvsdkfzMountBody:getHeight() > sdkfzBody:getHeight(),
        "the 251 body moved so the mount's pivot is its centre")
    check(ownPanzer.tag == "panzer4", "your real Panzer IV keeps its German look")
    germanSide.undressVehicles()
    -- the AT guns (2026-12-20: an American Flak 88 stayed German): the Pak 38's turret is invisible and
    -- the M5 has none, so a clear one stands in; the 88's real turret: the Bofors
    for _, name in ipairs({ "m5Body", "m5Gunner", "m5Driver", "boforBody", "boforTurret", "boforGunner", "boforDriver" }) do
        _G[name] = pic()
    end
    local pak38 = { tag = "pak38", faction = "axis", turret = 1, secondTurret = 0, module = 0 }
    local pak88 = { tag = "pak88", faction = "axis", turret = 1, secondTurret = 0, module = 0 }
    -- a Kettenkrad with an ammo crate (its tag changes to sdkfz2Boxed) and the Wespe
    _G.weaselBoxedBody, _G.weaselBoxedDriver = pic(), pic()
    local krad = { tag = "sdkfz2Boxed", faction = "axis", turret = 0, secondTurret = 0, module = 0 }
    local wespe = { tag = "wespe", faction = "axis", turret = 0, secondTurret = 0, module = 0 }
    _G.priestBody, _G.priestDriver, _G.priestGunner, _G.priest_husk = pic(), pic(), pic(), pic()
    check(germanSide.huskFor(wespe) == "priest_husk", "its wreck is the Priest's: " .. tostring(germanSide.huskFor(wespe)))
    player.deployedVehicles = { pak38, pak88, krad, wespe }
    germanSide.dressVehicles()
    check(krad.tag == "gsvweaselBoxed" and wespe.tag == "gsvgsPriest" and wespe.turret == 0 and gsvgsPriestBody == priestBody
        and type(gsvgsPriestDriver) == "userdata",
        "an American Kettenkrad with a crate as the Weasel, the Wespe as a Priest: " .. krad.tag .. ", " .. wespe.tag)
    check(pak38.tag == "gsvm5Clear" and gsvm5ClearBody == m5Body and gsvm5ClearTurret:getWidth() == 1,
        "an American Pak 38 drawn as the M5, a clear turret: " .. tostring(pak38.tag))
    check(pak88.tag == "gsvbofor" and gsvboforTurret == boforTurret, "an American 88 drawn as the Bofors: " .. tostring(pak88.tag))
    germanSide.undressVehicles()
    check(pak38.tag == "pak38" and pak88.tag == "pak88" and rawget(_G, "gsvm5ClearBody") == nil, "the guns' tags and pictures back after")
    player.deployedVehicles = { enemyPanzer, enemyStug, jeep, quad, ownPanzer }
    germanSide.dressVehicles()
    -- the hover card is drawn mid-draw, while they wear their looks
    jeep.id, jeep.callSign, jeep.health = 901, "Always Dotty", 125
    enemyPanzer.id, enemyPanzer.callSign, enemyPanzer.health = 902, "Easy 4", 300
    local opel = { tag = "ambulance", faction = "allied", turret = 0, secondTurret = 0, module = 0, id = 903,
        callSign = "Medic", health = 125 }
    player.deployedVehicles[#player.deployedVehicles + 1] = opel
    displayVehicle(901)
    check(shownText:find("Kubelwagen|125 hp", 1, true), "dressed Jeep's card says Kubelwagen: " .. tostring(shownText))
    displayVehicle(902)
    check(shownText:find("Sherman|300 hp", 1, true), "dressed enemy Panzer IV's card says Sherman: " .. tostring(shownText))
    displayVehicle(903)
    check(shownText:find("Opel Blitz ambulance|125 hp", 1, true), "the ambulance's card says so: " .. tostring(shownText))
    check(jeep.tag == "gsvkubel" and enemyPanzer.tag == "gsvsherman", "the card leaves the looks on for the rest of the draw")
    player.deployedVehicles[#player.deployedVehicles] = nil
    germanSide.undressVehicles()
    check(enemyPanzer.tag == "panzer4" and enemyStug.tag == "stug" and enemyStug.turret == 0 and jeep.tag == "jeep",
        "tags and turret back after the draw")
    check(gsvshermanBody == nil and gsvkubelDriver == nil, "the draw's pictures removed")

    -- the PaK 40's arc on your halftrack with the T19 upgrade (facing +x, rotation 270 deg)
    local function deg(a) return math.deg(a) % 360 end
    local pak = { tag = "halfTrack", faction = "allied", secondTurret = 2, x = 0, y = 0, rotation = math.rad(270),
        secondTurretCurrentRotation = 0, secondTurretIntendedRotation = 0, moving = 0, currentSpeed = 0, pivotSpeed = 0.5 }
    player.deployedVehicles = { pak }
    player.deployedTroops = { { x = 2000, y = 50 }, { x = -2000, y = 0 } }
    germanSide.updatePakArc(0.01)
    check(math.abs(deg(pak.secondTurretCurrentRotation) - 295) < 0.5, "an idle mount is brought inside the arc: "
        .. deg(pak.secondTurretCurrentRotation))
    secondTurretMainGunActionsVsInfantry(pak, 1)
    check(mountShots == 1 and pak.gsFace == nil, "a target ahead: the game aims and fires")
    secondTurretMainGunActionsVsInfantry(pak, 2)
    check(mountShots == 1, "a target behind: no shot")
    check(pak.gsFace and math.abs(deg(pak.gsFace) - deg(1.5)) < 0.5, "the halftrack is asked to turn toward it")
    local edge = deg(pak.secondTurretIntendedRotation)
    check(math.abs(edge - 245) < 0.5 or math.abs(edge - 295) < 0.5, "the mount waits at the arc's edge: " .. edge)
    germanSide.updatePakArc(1)
    check(math.abs(math.abs(deg(pak.rotation) - 270) - math.deg(0.5)) < 0.5, "parked, the hull turns at its pivot speed: "
        .. deg(pak.rotation))
    pak.moving = 1
    local before = pak.rotation
    germanSide.updatePakArc(1)
    check(pak.rotation == before, "a moving halftrack is steered by the game, not turned")
    pak.moving = 0
    for _ = 1, 20 do germanSide.updatePakArc(0.5) end
    check(pak.gsFace == nil and math.abs(deg(pak.rotation) - deg(1.5)) < 2, "it ends facing the target: " .. deg(pak.rotation))
    secondTurretMainGunActionsVsInfantry(pak, 2)
    check(mountShots == 2, "then the gun fires")
    local drillingHt = { tag = "halfTrack", faction = "allied", secondTurret = 1, x = 0, y = 0, rotation = math.rad(270) }
    secondTurretMainGunActionsVsInfantry(drillingHt, 2)
    check(mountShots == 3, "the Drilling (quad) still turns all the way round")

    -- driving on under fire: the game's stop-for-infantry line as qm.toml rewrites it
    local toml = io.open(BASE .. "qm.toml", "rb")
    local tomlText = toml:read("*a")
    toml:close()
    local line = tomlText:match("germanSide%-tankNoInfantryStop.-payload = '(.-)'")
    check(line, "the stop-for-infantry patch is in qm.toml")
    local stopsFor = line and assert(loadstring("local player, i = ...\n" .. line .. " return true end return false"))
    local function stops(v)
        return stopsFor(setmetatable({ deployedVehicles = { v } }, { __index = player }), 1)
    end
    player.gameType = 1
    check(not stops(list[1]), "your Tiger drives on when it sees infantry")
    check(not stops(stug) and not stops(list[4]), "so do your StuG and Panzer IV")
    check(stops({ tag = "tiger", faction = "axis" }) and stops({ tag = "stug", faction = "axis" }),
        "the enemy's still halt for infantry")
    check(stops({ tag = "kubel", faction = "axis", gunner = 1 }) and not stops({ tag = "kubel", faction = "axis", gunner = 0 }),
        "the rest of the game's rule unchanged")

    -- no Flak 30 for the Americans (the Bofors look showed only its base): a Flak 38 instead
    player.deployedVehicles, player.gainz = {}, 3
    spawnFlak30()
    check(#player.deployedVehicles == 1 and player.deployedVehicles[1].tag == "flak38", "a Flak 30 spawn gives a Flak 38")
    player.gainz = 1
    spawnFlak30()
    check(#player.deployedVehicles == 1, "below gainz 2 nothing, as the game")
    player.gsSide, player.gainz = "us", 3
    spawnFlak30()
    check(player.deployedVehicles[2].tag == "flak30", "the US side keeps the Flak 30")
    player.gsSide, player.gainz = "german", 1

    -- no German motorbike or Benz for the Americans: a Kubelwagen (the Jeep look) instead
    player.deployedVehicles, player.gainz = {}, 3
    spawnBike()
    spawnBenz()
    check(#player.deployedVehicles == 2 and player.deployedVehicles[1].tag == "kubel"
        and player.deployedVehicles[2].tag == "kubel", "a motorbike or Benz spawn gives a Kubelwagen")
    player.gainz = 1
    spawnBike()
    check(#player.deployedVehicles == 3 and player.deployedVehicles[3].tag == "bike",
        "no Kubelwagen to be had: the game's own bike, still one vehicle")
    player.gsSide, player.gainz = "us", 3
    spawnBenz()
    check(player.deployedVehicles[4].tag == "benz", "the US side keeps the Benz")
    player.gsSide, player.gainz = "german", 1
    check(germanSide.ENEMY_VEHICLE_NAMES.flakPanzer == "M16 AA halftrack", "their Flakpanzer is called the M16")

    -- wrecks: the husk of the look the vehicle wore
    player.deco = {}
    local wrecks = {
        { { tag = "panzer4", faction = "axis" }, "sherman_husk" }, { { tag = "stug", faction = "axis" }, "m10_husk" },
        { { tag = "jeep", faction = "allied" }, "kubel_husk" }, { { tag = "halfTrack", faction = "allied" }, "sdkfz_husk" },
        { { tag = "halfTrack", faction = "allied", module = 1 }, "sdkfz_husk" }, { { tag = "benz", faction = "axis" }, "benz_husk" },
    }
    for i, w in ipairs(wrecks) do
        _G[w[1].tag .. "Explo"](w[1])
        check(player.deco[i] and player.deco[i].name == w[2], w[1].tag .. "'s husk: " .. tostring(player.deco[i] and player.deco[i].name)
            .. ", wanted " .. w[2])
    end
    player.gsSide = "us"
    panzer4Explo({ tag = "panzer4", faction = "axis" })
    check(player.deco[#player.deco].name == "panzer4_husk", "the US side: the Panzer IV's own husk")
    player.gsSide = "german"

    -- a difficulty mod (TURBO) halves every new enemy vehicle QuarterMaster announces: never yours
    do
        local told, gameTiger, oldQM = 0, spawnTiger, rawget(_G, "QM")
        local function halve(_, d)
            told = told + 1
            if d.faction == "axis" then d.health, d.maxHealth = d.health / 2, d.maxHealth / 2 end
        end
        QM = { Events = { emit = halve } }
        spawnTiger = function()
            gameTiger()
            QM.Events.emit("vehicle_spawned", player.deployedVehicles[#player.deployedVehicles])
        end
        player.deployedVehicles = {}
        spawnChurchill()
        local mine = player.deployedVehicles[1]
        check(mine.tag == "tiger" and mine.health == 600 and mine.maxHealth == 600,
            "your Tiger keeps 600 with enemy vehicles at half health: " .. tostring(mine.health))
        check(told == 0, "nobody is told of the hidden enemy Tiger")
        check(QM.Events.emit == halve, "QuarterMaster's event is back after")
        local gainz = player.gainz
        player.gainz = 100
        spawnTiger()
        player.gainz = gainz
        check(told == 1 and player.deployedVehicles[2].health == 300, "a real enemy Tiger is still announced and halved")
        spawnTiger, QM = gameTiger, oldQM
    end

    -- outside Classic nothing changes
    player.deployedVehicles = list
    player.gameType = 0
    love.update(0)
    check(churchillTxt == "Churchill requested!!" and mnb2CallStuart == "Call a Stuart [12tp]", "texts back outside Classic")
    spawnSherman()
    check(list[#list].tag == "sherman", "campaign keeps the Sherman")
    player.tp = 12
    mnb2CallStuartButton()
    check(list[#list].tag == "stuart" and player.tp == 0, "campaign Stuart costs 12")
    print(ok and "vehicles: all checks pass" or "vehicles: FAILED")
    love.event.quit(ok and 0 or 1)
end
