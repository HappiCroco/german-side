-- =========================================================
-- GERMAN SIDE: THE RADIO MENU (owner, 2026-12-17: "totally change the radio calls"; the list
-- picked from my proposal). Ten calls keep the game's effect under a German name (their texts:
-- script_vehicles.lua TEXTS; their planes: script_planes.lua). Four of the game's US-only calls
-- give way to German ones, in the same buttons, at the same price, through the game's whole
-- radio procedure (a radio man, his roll, a failed call retried, the TP taken by the button):
--   bomb drop (callID 2)        -> two Goliaths drive to the spot and blow up on the enemy
--   WP barrage (callID 9)       -> a Nebelwerfer salvo of RADIO.salvo screaming rockets
--   B-17 (callID 10)            -> a V-1: the game's own, at the middle of your screen as the
--                                  B-17 was; about a minute, then it lands anywhere along that
--                                  line (the game's V1 picks its height at random)
--   air superiority (callID 11) -> a Ju 52 drops RADIO.fausts Panzerfausts by the radio man
-- A line patched in front of the game's callID chain (soldierAI, ai.lua ~6026; qm.toml) asks
-- G.radioCall first. The enemy's counter-intelligence sends the fire calls to your own line, as
-- it does the game's (axisCounterIntel).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.RADIO = {
    salvo = 12, salvoSpread = 260, salvoFirst = 6, salvoGap = 0.35, -- Nebelwerfer: rockets, px, s, s
    goliaths = 2, goliathWait = 15, goliathLife = 120,            -- Goliaths: how many, s at the spot, s at most
    fausts = 2, faustLife = 180,                                     -- Panzerfaust drop
}

local function on()
    return G.active and G.active() and type(player) == "table"
end

local function delayed(action, timer, a1, a2, a3, a4, a5)
    local list = player.delayedAction
    list[#list + 1] = { action = action, timer = timer, arg1 = a1 or 0, arg2 = a2 or 0, arg3 = a3 or 0,
        arg4 = a4 or 0, arg5 = a5 or 0 }
end

local function counterIntel()
    return type(axisCounterIntel) == "function" and axisCounterIntel() == true
end

local function frontLine()
    return type(alliedFrontLine) == "function" and alliedFrontLine() or 500
end

local function voice(soldier, name, count)
    if spamTimer and spamTimer > 0 then return end
    spamTimer, idleTimer = 1, 0
    local s = rawget(_G, name .. randNbr(count))
    if s and s.clone then
        local c = s:clone()
        if c.setVolume and stepScale then c:setVolume(stepScale(soldier) / 2.3) end
        c:play()
    end
end

-- ---------------------------------------------------------------- the Nebelwerfer salvo
-- the game's Nebelwerfer rocket (rocketing, urb_engine.lua ~48534): the launch, the scream
-- coming in, then a rocketExplosion each, scattered over the spot
function G.nebelSalvo(x, y, shooter)
    local R = G.RADIO
    local launch = rawget(_G, "nebelFire")
    if launch and launch.clone then launch:clone():play() end
    for i = 0, R.salvo - 1 do
        local t = R.salvoFirst + i * R.salvoGap + randNbr(10) / 20
        if i % 4 == 0 then delayed("playIcomingNebelSound", math.max(0.1, t - 3)) end
        delayed("createExplosion", t, "rocketExplosion",
            x + randNbr(R.salvoSpread * 2) - R.salvoSpread, y + randNbr(R.salvoSpread * 2) - R.salvoSpread, shooter, 0)
    end
end

-- ---------------------------------------------------------------- the V-1
-- the game's callV1 (urb_engine.lua ~45319), but it is ours: it flies whatever your air
-- superiority, and keeps the V-1's picture (script_planes.lua dresses the enemy's as a Loon)
function G.ownV1(x)
    local timer = randNbr(30)
    delayed("playV1Sound", timer)
    delayed("gsOwnV1Arrives", timer + 57, x)
end

function gsOwnV1Arrives(x)
    if type(createV1) ~= "function" then return end
    local before = #player.planes
    local airSup = player.airSuperiority
    player.airSuperiority = 0
    createV1(x)
    player.airSuperiority = airSup
    local plane = player.planes[#player.planes]
    if #player.planes > before and type(plane) == "table" and plane.sprite == "v1" then
        if rawget(_G, "gsOwnV1") == nil then gsOwnV1 = rawget(_G, "v1") end
        plane.sprite = "gsOwnV1"
        plane.gsOwn = true
    end
end

-- ---------------------------------------------------------------- the Panzerfaust drop
function G.faustDrop(x, y)
    delayed("playAlliedCargoSound", 2)
    delayed("spawnAlliedCargo", 3, x - 1800)
    delayed("gsFaustDrop", 7, x, y)
end

function gsFaustDrop(x, y)
    local R = G.RADIO
    for _ = 1, R.fausts do
        local loot = { name = "loot_panzerFaust", x = x + randNbr(80) - 40, y = y + randNbr(80) - 40, flagged = 1,
            faction = "allied", argument = "", size = 10, life = R.faustLife, rotation = math.rad(randNbr(360)) }
        player.lootables[#player.lootables + 1] = loot
        if type(screenSanity) == "function" then screenSanity(loot) end
    end
    local s = rawget(_G, "buffSound")
    if s and s.clone then s:clone():play() end
end

-- ---------------------------------------------------------------- the Goliaths
-- the game's Goliath (spawnGoliath; it holds them back early in a campaign, so gainz is
-- raised for the call, as for your StuG), on your side, sent from the radio man to the spot.
-- The game only lets the enemy's blow up (ai.lua ~8576); ours: on an enemy within its sight
-- (enemyClose: 200 px with line of sight), else after RADIO.goliathWait s at the spot.
local goliaths = {}

function G.sendGoliaths(from, x, y)
    local R = G.RADIO
    if type(spawnGoliath) ~= "function" then return 0 end
    local made = 0
    for i = 1, R.goliaths do
        local before, gainz = #player.deployedVehicles, player.gainz
        player.gainz = math.max(tonumber(gainz) or 0, 100)
        local ok = pcall(spawnGoliath)
        player.gainz = gainz
        local v = player.deployedVehicles[#player.deployedVehicles]
        if ok and #player.deployedVehicles > before and type(v) == "table" and v.tag == "goliath" then
            v.faction = "allied"
            v.playerControlled = 0
            v.x, v.y = from.x - 40, from.y + (i - 1.5) * 50
            v.gsGoliath = { x = x, y = y + (i - 1.5) * 60, wait = 0, life = 0 }
            v.targetx, v.targety = v.gsGoliath.x, v.gsGoliath.y
            -- facing its spot from the start, and turning gently: the game's Goliaths (pivotSpeed 5)
            -- only ever drive straight at you; a turn that fast overshoots the 1 degree the game
            -- wants before it drives (ai.lua ~3437), so it would spin on the spot
            local facing = math.atan2(v.y - v.targety, v.x - v.targetx) + 1.5707
            v.rotation = facing % (2 * math.pi)
            v.intendedRotation = v.rotation
            v.pivotSpeed = 1
            goliaths[#goliaths + 1] = v
            made = made + 1
        end
    end
    return made
end

function G.updateGoliaths(dt)
    local R = G.RADIO
    for i = #goliaths, 1, -1 do
        local v = goliaths[i]
        local g = v.gsGoliath
        if (tonumber(v.health) or 0) <= 0 or v.dead == 1 then
            table.remove(goliaths, i)
        else
            g.life = g.life + (dt or 0)
            v.targetx, v.targety = g.x, g.y
            local there = math.abs(v.x - g.x) < 50 and math.abs(v.y - g.y) < 50
            if there then g.wait = g.wait + (dt or 0) end
            if (type(enemyClose) == "function" and enemyClose(v) > 0) or g.wait >= R.goliathWait or g.life >= R.goliathLife then
                v.health = 0
            end
        end
    end
end

-- ---------------------------------------------------------------- the radio
-- asked by the patched line before the game's callID chain: true when the call was ours
function G.radioCall(soldier)
    if not on() or type(soldier) ~= "table" then return false end
    local id = soldier.callID
    local x, y = tonumber(soldier.callx) or soldier.x, tonumber(soldier.cally) or soldier.y
    if id == 2 then
        if counterIntel() then x = frontLine() end
        G.sendGoliaths(soldier, x, y)
        voice(soldier, "airStrike", 5)
    elseif id == 9 then
        if counterIntel() then x = frontLine() end
        G.nebelSalvo(x, y, soldier)
        voice(soldier, "barrage", 5)
    elseif id == 10 then
        if counterIntel() then x = frontLine() end
        G.ownV1(x)
        voice(soldier, "barrage", 5)
    elseif id == 11 then
        G.faustDrop(soldier.x, soldier.y)
    else
        return false
    end
    return true
end

local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    if #goliaths > 0 then G.updateGoliaths(dt) end
    return unpack(results)
end

-- ---------------------------------------------------------------- the menus' order
-- (owner, 2026-12-17: "sort out the radio buttons to price, but also ... how strong it is":
-- the V-1 all the way to the left, the strafing runs and the sitrep to the right). The menu
-- runs from the right (slot 1, x 1160) to the left (slot 14, x 510; the back button after).
G.RADIO_ORDER = {
    "mnb2SitRep", "mnb2Scout", "mnb2Smoke", "mnb2AirSuperiority",  -- no harm done / 1 TP
    "mnb2Strafe", "mnb2GroundAttack", "mnb2Lightning",               -- planes, 2 TP
    "mnb2Mortar", "mnb2Bomb", "mnb2Precision",                       -- 3 TP
    "mnb2AirBurst", "mnb2Arty", "mnb2WP", "mnb2B17",                 -- 4, 5, 6, 6 TP: the V-1 last
}
-- each call's icon (script_menuIcons.lua)
G.RADIO_ICON = {
    mnb2Scout = "storch", mnb2Smoke = "smoke", mnb2AirBurst = "airburst", mnb2Mortar = "mortar",
    mnb2Precision = "precision", mnb2WP = "nebelSalvo", mnb2B17 = "v1", mnb2Strafe = "fw190", mnb2Bomb = "goliath",
    mnb2Arty = "leFHStrike", mnb2AirSuperiority = "faustDrop", mnb2SitRep = "lagebericht", mnb2Lightning = "me262",
    mnb2GroundAttack = "stuka",
}
-- the picture global the game draws in each slot (displayMNB2, mnb2.lua ~1347)
G.RADIO_SLOT_PICTURES = { "playerSkillIcon8", "playerSkillIcon14", "playerSkillIcon18", "playerSkillIcon5",
    "playerSkillIcon9", "playerSkillIcon15", "playerSkillIcon3", "comms_skill_1", "comms_skill_2", "comms_skill_3",
    "airSuperiority", "sitRepIcon", "playerSkillIcon23", "groundAttack" }

-- The vehicle menu (owner, same day: "the vehicles should be reordered as well"), by this
-- side's prices (script_vehicles.lua TEXTS), the ambulance first as it fights nothing.
G.VEHICLE_ORDER = {
    "mnb2CallAmbulance", "mnb2CallFifty", "mnb2CallJeep", "mnb2CallHalfTrack", "mnb2CallM20", -- Opel 3, ZB 60 3, Kübel 5, 251 6, 222 7
    "mnb2CallBofor", "mnb2CallM5", "mnb2CallHowitzer",                                        -- Flak 38, Pak 38, leFH 18: 8 each
    "mnb2CallGrey", "mnb2CallMattress", "mnb2CallM10",                                        -- Puma 10, Nebelwerfer 12, StuG 13
    "mnb2CallStuart", "mnb2CallSherman", "mnb2CallChurchill",                                 -- Panzer IV 15, Panther 20, Tiger 20
}
G.VEHICLE_ICON = {
    mnb2CallJeep = "kubel", mnb2CallM5 = "pak38", mnb2CallStuart = "panzer4", mnb2CallGrey = "puma",
    mnb2CallSherman = "panther", mnb2CallFifty = "zb60", mnb2CallBofor = "flak38", mnb2CallAmbulance = "opel",
    mnb2CallM10 = "stug", mnb2CallHalfTrack = "sdkfz251", mnb2CallMattress = "nebelwerfer",
    mnb2CallHowitzer = "leFH18", mnb2CallChurchill = "tiger", mnb2CallM20 = "sdkfz222",
}
G.VEHICLE_SLOT_PICTURES = { "commando_skill_3", "playerSkillIcon17", "officer_skill_3", "playerSkillIcon6",
    "playerSkillIcon4", "fiftyIcon", "boforIcon", "ambulanceIcon", "m10Icon", "halfTrackIcon", "mattressIcon",
    "howitzerIcon", "churchillIcon", "m20Icon" }

-- each menu: its order, each button's icon, the picture global the game draws in each slot
G.MENU_ORDERS = {
    [3] = { order = G.RADIO_ORDER, icon = G.RADIO_ICON, slots = G.RADIO_SLOT_PICTURES },
    [7] = { order = G.VEHICLE_ORDER, icon = G.VEHICLE_ICON, slots = G.VEHICLE_SLOT_PICTURES },
}

-- the icons follow the buttons: each slot's picture is the icon of the button now there
local slotOf = {} -- menu -> label -> slot
for menu, m in pairs(G.MENU_ORDERS) do
    slotOf[menu] = {}
    local pictures = {}
    for slot, label in ipairs(m.order) do
        slotOf[menu][label] = slot
        pictures[m.slots[slot]] = m.icon[label]
    end
    if type(G.MENU_ICONS) == "table" then G.MENU_ICONS[menu] = pictures end
end

-- the buttons follow too: buttonEngine (urb_engine.lua ~44602, ~44693) makes them where the
-- game's order puts them; each is moved to its slot here (a button clicks where its X is)
function G.orderMenuButtons(menu)
    local slots = slotOf[menu]
    if type(buttons) ~= "table" or not slots then return 0 end
    local moved = 0
    for _, b in ipairs(buttons) do
        local slot = type(b) == "table" and slots[b.label]
        if slot then
            b.X = 1160 - (slot - 1) * 50 + player.screenx - 23
            moved = moved + 1
        end
    end
    return moved
end
function G.orderRadioButtons() return G.orderMenuButtons(3) end

-- The game picks the hovered button (its description, mnb2MouseOver) inside buttonEngine
-- (urb_engine.lua ~44844), before the move above, so it named the button that used to sit
-- there. Pick it again from the moved buttons.
function G.hoverMenuButton(menu)
    local slots = slotOf[menu]
    if type(buttons) ~= "table" or not slots then return nil end
    local mx = love.mouse.getX() + player.screenx
    local my = love.mouse.getY() + player.screeny
    for _, b in ipairs(buttons) do
        if type(b) == "table" and slots[b.label] and b.status == "active" and b.mouseOver == true
            and mx > b.X and mx < b.X + b.width and my > b.Y and my < b.Y + b.height then
            mnb2MouseOver = b.label
            mouseOverText = ""
            activeButton = 1
            return b.label
        end
    end
    return nil
end

local vanillaButtonEngine = buttonEngine
function buttonEngine(...)
    local results = { vanillaButtonEngine(...) }
    if on() and slotOf[mnb2MenuDisplay] then
        G.orderMenuButtons(mnb2MenuDisplay)
        G.hoverMenuButton(mnb2MenuDisplay)
    end
    return unpack(results)
end

return G
