-- =========================================================
-- germanSide: German things to build (owner, 2026-12-16: "the player should have the ability to
-- build roads and also the big trench for a bigger cost", "build bigger buildings and set up an
-- actual defense line", and the Feldgendarmerie, the traffic police, "has the chance of calling
-- in a vehicle into the AO" from a road)
-- Buttons for the game's build bar (mnb2MenuDisplay 4), on the second row above it (the game's
-- row is full; shared with other mods, see below):
--   Straße: one of the game's own dirt roads (createDirtRoads, mapBuild.lua:2915: the full
--     height of the field, quiet ground, no cover) where you click. Icon drawn in code.
--   Großer Graben: the game's big zigzag trench (createSuperTrench2, mapBuild.lua:8669: the full
--     height of the field, 75% cover in its bends) where you click. Icon drawn in code.
--   Buildings (G.HOUSES): the game's own map buildings, made by the game's own builders
--     (createTinyHouse, createManor...) and moved to your click. They need two men within
--     100 px of the spot: one with a shovel (found as loot; kept) and another with a toolbox
--     (the Items menu, 1 TP; used up). Owner, 2026-12-16: "they need a guy with a shovel and
--     another guy with a repair kit".
--   Ruins (G.RUINS): the game's ruins and its old wall, which "the Germans would be using",
--     built like the trench: a pioneer near the spot.
--   Their icons: the game's own top-down picture of each, on the round button.
--   The Herrenhaus (manor) is the staff's house: your men in it can radio as in the HQ tent
--     (the game's inHQ), and an officer in it counts two ranks higher (his orders, their reach,
--     his Iron Cross circle, the game's own rank uses) while he stays in.
--   A building keeps the game's cover numbers: the game also recognises buildings by them
--     (insideBuilding: air-burst shelter), so changing them would break that.
-- Built like the game's trench (mnb2TrenchButton, main.lua:5192): the button arms a map click,
-- the TP go through mnb2BuildCost (its ribbon 84 chance of a free build too) and count as builds.
-- A building or ruin can't go on top of another one; trees and rocks under it are cleared.
-- Feldgendarmerie on a road (owner, 2026-12-17: he should be able to pull in a Panther), the owner's formula of 2026-12-26: each wave
-- one die for all of them who stand on a road (the map's or yours) in the open (G.inTheOpen), not pinned or burning: 10%, and 5% for
-- every further man, no cap (5 of them 30%, 9 50%, 19 always). If it brings a vehicle, a second die is rolled, the same way: two a wave
-- at most. And only so many of theirs at a time as half your Feldgendarmen, at least one; push them to the front as you like.
-- (Before: 10% for each man and one vehicle each; from 2026-12-24, "too many free vehicles", one die of 5% + 2% a further man, 15% at
-- most: owner, with 5 of them on a road: "useless".) It drives in along
-- the road from the top or the bottom and stops on the field, yours for free. (Until 2026-12-18 the game's own
-- rule, feldAI ai.lua ~8844: any crewed vehicle of yours within 1000 px stopped him. On the
-- attackers' side that is rare; on yours the 251 at your line and every gun you call is one, so
-- he almost never called.)
-- Classic on the German side, not the paradrop or trench modes.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

local function call(name, ...)
    local fn = rawget(_G, name)
    if type(fn) == "function" then return fn(...) end
end

-- the game's createAachenBlock picks its block with its first randNbr(5): this makes it pick one
local function withFirstRoll(value, fn, ...)
    local real = randNbr
    local first = true
    _G.randNbr = function(n, ...)
        if first then first = false; return value end
        return real(n, ...)
    end
    local ok, err = pcall(fn, ...)
    _G.randNbr = real
    if not ok then error(err, 0) end
end

G.BUILD = {
    { id = "road", label = "gsBuild_road", cost = 3, prompt = 9101, icon = "build_road", kind = "road",
      tip = "Straße: a road; Feldgendarmen in the open on it may wave in a vehicle [3tp]" },
    -- 16 (owner, 2026-12-17: it and the Alte Mauer "more pricier", good cover over a lot of
    -- ground): the game's trench is 4 TP for 200 px (mnb2Trench), this one spans the field
    { id = "trench", label = "gsBuild_trench", cost = 16, prompt = 9102, icon = "build_trench", kind = "trench",
      tip = "Großer Graben: a long zigzag trench across the field, good cover [16tp]" },
    -- Gebüsch (owner, 2026-12-18: "similar to the ChemNet ... the player basically slowly develops
    -- coverage for himself"; 5 TP like the net): the game's own bushes (player.forest), placed where
    -- you click with a man of yours near (as the cam net, main.lua ~5478). What grows: G.HEDGE.
    { id = "bush", label = "gsBuild_bush", cost = 5, kind = "bush", needs = "man", picture = "tree6", scale = 0.5,
      tip = "Gebüsch: a hedge of 3 bushes to hide in, weak cover; a man of yours near the spot [5tp]" },
}

-- needs: "tools" (a shovel man and a toolbox man), "pioneer"; list/anchor: where the builder puts
-- the main piece (player.buildings or player.deco) and its name; picture/scale: what the button
-- and the ghost show; full: the full height of the field (only the click's x counts); room: the
-- footprint kept clear of other buildings (px from its middle)
G.HOUSES = {
    { id = "tinyHouse", icon = "build_tinyHouse", name = "Häuschen", cost = 6, room = 120, make = function() call("createTinyHouse") end,
      what = "a small house, cover 50" },
    { id = "bigHouse", icon = "build_bigHouse", name = "Großes Haus", cost = 9, room = 170, make = function() call("createBigHouse") end,
      what = "an L-shaped house, cover 50" },
    { id = "workshop", icon = "build_workshop", name = "Werkstatt", cost = 10, room = 200, make = function() call("createWorkshop") end,
      what = "a workshop, cover 50, stands up to blasts" },
    { id = "mediumGermanBuilding", icon = "build_mediumGermanBuilding", name = "Stadthaus", cost = 12, room = 230,
      make = function(x, y) call("createMediumGermanBuilding", x, y) end, what = "a stone town house, cover 50, stands up to blasts" },
    { id = "cityBlock", icon = "build_cityBlock", name = "Häuserblock", cost = 16, room = 340, make = function(x, y) call("createCityBlock", x, y) end,
      what = "a whole town block, cover 50" },
    { id = "manor", icon = "build_manor", name = "Herrenhaus", cost = 20, room = 280, full = true, make = function() call("createManor") end,
      what = "staff HQ, officers +2 ranks, cover 65" },
}
G.RUINS = {
    { id = "ruins1", icon = "build_ruins1", name = "Trümmer", cost = 4, room = 100, make = function() call("createRuins1") end, what = "cover 41" },
    { id = "ruins2", icon = "build_ruins2", name = "Trümmerhaufen", cost = 4, room = 100, make = function() call("createRuins2") end, what = "cover 41" },
    { id = "achRuins1", icon = "build_achRuins1", name = "Stadtruine", cost = 5, room = 130, scale = 0.7,
      make = function(x, y) withFirstRoll(1, createAachenBlock, x, y) end, what = "cover 41" },
    { id = "achRuins2", icon = "build_achRuins2", name = "Mauerreste", cost = 5, room = 130, scale = 0.7,
      make = function(x, y) withFirstRoll(3, createAachenBlock, x, y) end, what = "two walls, cover 50" },
    { id = "bigRuin", icon = "build_bigRuin", name = "Große Ruine", cost = 6, room = 160, make = function(x) call("createHogBigRuin", x) end,
      what = "cover 40" },
    { id = "fortRuined", icon = "build_fortRuined", name = "Turmruine", cost = 7, room = 170, scale = 0.65, iconZoom = 2,
      make = function() call("createRuinedTower") end,
      what = "a round ruined tower, cover 50" },
    -- 14 (owner, 2026-12-17, with the Großer Graben): full height, cover 64, over a lot of ground
    { id = "oldWall", icon = "build_oldWall", name = "Alte Mauer", cost = 14, room = 90, full = true, make = function(x) call("createOldWall2", x) end,
      what = "a stone wall across the field, cover 64" },
}
for _, h in ipairs(G.HOUSES) do
    h.kind, h.needs, h.list, h.anchor, h.picture = "house", "tools", "buildings", h.id, h.id .. "_roof"
    h.label, h.prompt = "gsBuild_" .. h.id, nil
    -- what it takes after the price (owner, 2026-12-17: "XTP plus ... shovel"; a pioneer, as for
    -- every build, goes without saying: "what matters more is shovel + toolbox")
    h.tip = h.name .. ": " .. h.what .. " [" .. h.cost .. "tp + shovel + toolbox]"
    G.BUILD[#G.BUILD + 1] = h
end
for _, r in ipairs(G.RUINS) do
    r.kind, r.needs, r.list, r.anchor, r.picture = "ruin", "pioneer", "deco", r.id, r.id
    r.label, r.prompt = "gsBuild_" .. r.id, nil
    r.tip = r.name .. ": " .. r.what .. " [" .. r.cost .. "tp]"
    G.BUILD[#G.BUILD + 1] = r
end

-- The game's list for its Feldgendarmen (each 1 in 13: motorbike, Kubelwagen, Opel, 251, StuG,
-- Panzer IV, 222, Tiger, Flakpanzer, Panther, horse cart, Benz, Puma) as your vehicles, without
-- the motorbike, Benz and horse cart (owner: no use for the first two, the cart "pretty crazy"),
-- weighted so a tank (StuG, Panzer IV, Panther, Tiger, Flakpanzer: the US calls come as your
-- German tanks, script_vehicles.lua) is about 1 call in 3, as in the game. The Puma comes empty.
-- chance: a die's % with one man on a road; each: more for every other one, no cap; dice: a wave's at most (the second only if the
-- first brings one); menPerVehicle: one vehicle alive for so many of your Feldgendarmen, at least one.
G.FELD_ROAD = { range = 100, chance = 10, each = 5, dice = 2, menPerVehicle = 2,
    vehicles = { { "spawnJeep", 3 }, { "spawnM20", 2 }, { "spawnAmbulance", 2, one = "numberOfAmbulance" },
        { "spawnHalfTrack", 2, one = "numberOfHalfTrack" }, { "spawnGreyHound", 2 },
        { "spawnM10", 1 }, { "spawnStuart", 1 }, { "spawnSherman", 1 }, { "spawnChurchill", 1 },
        { "flakPanzer", 1, own = true } } }
G.MANOR = { officerRanks = 2, check = 0.5 }
G.BUILD_REACH = 100 -- how near the builders must stand (the game's engineerNearbyBy)

-- The second row: other mods put build buttons there too (classicSpecialists' sandbags,
-- fortify, dismantle), through happiTweaks' modLibrary (AddClassicButton: one shared row,
-- each button in the next free slot; AllocateMousePrompt: map-click numbers no two mods share).
-- With modLibrary loaded, ours join that row and take their numbers from it; without it (this
-- mod needs no other) we draw the same row ourselves, at the same place and spacing.
local lib = rawget(_G, "modLibrary")
local useLibrary = type(lib) == "table" and type(lib.AddClassicButton) == "function"
    and type(lib.DefineVisualPreset) == "function"
local nextOwnPrompt = 9101
for _, b in ipairs(G.BUILD) do
    if type(lib) == "table" and type(lib.AllocateMousePrompt) == "function" then
        b.prompt = lib.AllocateMousePrompt()
    else
        b.prompt = nextOwnPrompt
        nextOwnPrompt = nextOwnPrompt + 1
    end
end

local BY_PROMPT = {}
for _, b in ipairs(G.BUILD) do BY_PROMPT[b.prompt] = b end
G.BUILD_BY_PROMPT = BY_PROMPT

-- modLibrary's row (happiTweaks script_modLibrary.lua classicAnchor, size 40, spacing 6)
local ROW_Y, FIRST_X, STEP = 610, 1160, 46

local function on()
    return G.ownReinforcements and G.ownReinforcements() and type(player.deployedTroops) == "table"
end

local function ours(d)
    return type(d) == "table" and d.faction == "allied" and d.playerControlled == 1
end

local function sound(name, pitched)
    local s = rawget(_G, name)
    if s and s.clone then
        s = s:clone()
        if pitched and s.setPitch then s:setPitch((90 + randNbr(10)) / 100) end
        s:play()
    end
end

local function say(text) -- (about your own men: kept as written, script_names.lua)
    local announce = G.announceOwn or anounceStuff
    if announce then announce(text) end
end

-- ---------------------------------------------------------------- the buttons
local function barOpen()
    return on() and mnb2MenuDisplay == 4 and player.gameState == 0
end

local function iconOf(b)
    if b.icon then return G.icon and G.icon(b.icon) end
    return G.pictureIcon and G.pictureIcon(b.picture, b.iconZoom)
end

-- added with the reinforcement bar's buttons (script_reinforcements.lua G.reinfButtons), when
-- modLibrary isn't there to place them
function G.buildButtons()
    if useLibrary or not barOpen() or type(buttons) ~= "table" then return end
    for i, b in ipairs(G.BUILD) do
        local x = FIRST_X - (i - 1) * STEP
        buttons[#buttons + 1] = Button.new(x + player.screenx - 23, ROW_Y + player.screeny - 23, 40, 40,
            b.label, "active", true, b.tip)
    end
end

for _, b in ipairs(G.BUILD) do
    -- as the game's trench button: arm the map click, or "not enough TP"
    _G[b.label .. "Button"] = function()
        if on() and (tonumber(player.tp) or 0) >= b.cost then
            sound("buffSound")
            say(rawget(_G, "buildMNB2") or "Click where to build")
            mousePromptLock = 1
            mousePrompt = b.prompt
        elseif noTp then
            noTp()
        end
        buttoned = 1
        mnb2MenuDisplay = 0
        justClicked = 1
    end
end

function G.drawBuildBar()
    if useLibrary or not barOpen() then return end
    for i, b in ipairs(G.BUILD) do
        local icon = iconOf(b)
        if icon then
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.draw(icon, FIRST_X - (i - 1) * STEP + player.screenx, ROW_Y, 0, 0.9, 0.9, 23, 23)
        end
    end
end

if useLibrary then
    for _, b in ipairs(G.BUILD) do
        -- the icon (a canvas) is made the first time it is drawn: the game's pictures may not
        -- all be loaded yet when this file runs
        local slot = { rot = 0, size = 41.4 }
        local preset = { icons = { slot } }
        setmetatable(slot, { __index = function(t, k)
            if k ~= "img" then return nil end
            local ok, icon = pcall(iconOf, b)
            if ok and icon then rawset(t, "img", icon) end
            return ok and icon or nil
        end })
        lib.DefineVisualPreset("germanSide_" .. b.id, preset)
        lib.AddClassicButton { label = b.label, tooltip = b.tip, menu = 4, visual = "germanSide_" .. b.id, enabled = barOpen }
    end
end
G.buildUsesLibrary = useLibrary

-- ---------------------------------------------------------------- the road and the big trench
local function addGround(x, y, width, length, name)
    player.groundType[#player.groundType + 1] = {
        name = name or "", incline = 0, x = x, y = y, radius = 0, width = width, length = length, offSet = 0,
        noisy = "yes", noiseRange = 300, slowy = "no", parts = "no", smoke = "no", water = "no", cover = 0,
        midpoint = 0, cheeseID = nil,
    }
    return player.groundType[#player.groundType]
end

-- Nothing is built beside a road (owner, 2026-12-25: "a little bit of a no-no zone ... Feld should be fully exposed while
-- trying to pull a vehicle in"): px to each side, more for what is wide. The game's own builds by their map-click
-- numbers (main.lua ~5206-6815): wire, barricade, trench, bunkers, cam net, tent, dragon's teeth, obstacle, antenna,
-- palisade, mortar pit, pillbox, radar, depot, entanglement, tobruk, defensive position. Mines and guns may go there.
G.ROAD_CLEAR = 150
local GAME_BUILDS = {}
for _, n in ipairs({ 33, 34, 35, 36, 37, 42, 69, 71, 72, 73, 74, 75, 79, 95, 96, 98, 101, 104 }) do GAME_BUILDS[n] = true end
local TRENCH_WIDTH = 220

function G.nearRoad(x, clear)
    for _, road in ipairs(player.road or {}) do
        if type(road) == "table" and type(road.x) == "number" and not road.gsAlong and math.abs(x - road.x) < (clear or G.ROAD_CLEAR) then return true end
    end
    return false
end

-- how far from a road one of our own builds stays: half of it past the Feldgendarmen's reach
local function roadClearFor(b)
    local width = b.kind == "trench" and TRENCH_WIDTH or tonumber(b.room) or 0
    return math.max(G.ROAD_CLEAR, G.FELD_ROAD.range + width / 2)
end

-- The game's roadClear puts the trees in the way 100 px beside the road, where a Feldgendarm still counts as on it:
-- they go on out of his reach, a hedge's cover with them.
local function treesOffRoad(road, was)
    for _, t in ipairs(player.forest or {}) do
        local before = was[t]
        if before then
            local reach = G.FELD_ROAD.range + (tonumber(t.radius) or 60)
            if math.abs(t.x - road.x) < reach then t.x = road.x + (t.x < road.x and -reach or reach) end
            if t.cheeseID and t.cheeseID ~= 0 and t.x ~= before then
                for _, g in ipairs(player.groundType) do
                    if g.cheeseID == t.cheeseID then g.x = g.x + t.x - before end
                end
            end
        end
    end
end

-- a dirt road the height of the field at x, as the game lays its map roads
function G.buildRoad(x)
    local was = {}
    for _, t in ipairs(player.forest or {}) do was[t] = t.x end
    player.road = player.road or {}
    player.groundType = player.groundType or {}
    local road = { name = "dirtRoad", x = x, y = 360, size = 10, rotation = 0, cheeseID = randNbr(9999999999), gsBuilt = true }
    player.road[#player.road + 1] = road
    addGround(x - 80, 0, 90, 720).cheeseID = road.cheeseID
    if type(roadClear) == "function" then pcall(roadClear, road) end
    treesOffRoad(road, was)
    if type(player.deco) == "table" then
        for _ = 1, 30 do
            player.deco[#player.deco + 1] = { name = "roadPebble" .. randNbr(3), x = x + randNbr(160) - 80, y = randNbr(720),
                size = 10, rotation = math.rad(randNbr(360)), imunity = 1 }
        end
    end
    return road
end

-- the same road turned a quarter: along the field, in the middle of it (a Tank Hunt's street, script_warMissions.lua). A picture at size 11 is 1338 px long,
-- wider than the screen: with one of them in the middle of what you look at, no seam shows.
-- gsAlong: what asks for a road by its x alone (building beside it) leaves it out
function G.buildStreet(middle, before, after)
    for k = -before, after do
        local x = middle + k * 1320
        local road = { name = "dirtRoad", x = x, y = 360, size = 11, rotation = math.rad(90), cheeseID = randNbr(9999999999), gsBuilt = true, gsAlong = true }
        player.road[#player.road + 1] = road
        addGround(x - 660, 315, 1320, 90).cheeseID = road.cheeseID
        for _ = 1, 30 do
            player.deco[#player.deco + 1] = { name = "roadPebble" .. randNbr(3), x = x + randNbr(1320) - 660, y = 280 + randNbr(160),
                size = 10, rotation = math.rad(randNbr(360)), imunity = 1 }
        end
    end
end

function G.buildTrench(x)
    call("createSuperTrench2", x)
end

-- ---------------------------------------------------------------- bushes
-- A Gebüsch is always the same hedge (owner, 2026-12-22: random and 5 TP was too much; "more
-- consistent and stronger so that they're able to actually make up a better wall, even if it's a
-- very weak wall"): `count` of the game's small bushes (tree6-7, mapBuild.lua ~478; size in tenths)
-- in a row up the field, `step` px apart so no sight line passes between them. They are the game's
-- own trees: a man inside one can't be seen nor see out past 50 px (los, los2: urb_engine.lua
-- ~3912, ~4002). More than the game's: weak cover (`cover` % minus the gun's penetration, as every
-- cover zone; the game's sandbags are 50 and up), and each takes `hits` blasts, not one. It was 2 until
-- 2026-12-25 (owner: "destroyed way too easily", "for 5 TP, it costs way too much"): a Panzerschreck fells what is
-- within 100 px and an artillery shell within 200, so each counted against all three bushes, and two shells anywhere
-- near were the end of it. Now a blast that is further off than `direct` of its reach costs only `brushed` of a hit.
G.HEDGE = { count = 3, step = 50, types = { 6, 7 }, size = 5, cover = 35, hits = 3, direct = 0.5, brushed = 0.5 }
-- a bush's reach (what hides a man and blocks sight) as a share of the half-width it is drawn at:
-- the game's own radius for these types (40 and 20) is about this share of theirs at size 4
G.BUSH_REACH = 0.8

-- one of the game's bushes at (x, y); its entry in player.forest
function G.plantBush(x, y, kind, size)
    local pic = rawget(_G, "tree" .. kind)
    local width = (type(pic) == "userdata" and pic:getWidth()) or (kind <= 5 and 240 or 145)
    local bush = { type = kind, x = x, y = y, size = size, rotation = math.rad(randNbr(360)),
        radius = math.floor(width * size / 10 / 2 * G.BUSH_REACH + 0.5), gsPlanted = true }
    player.forest = player.forest or {}
    player.forest[#player.forest + 1] = bush
    if type(spawnSomeLeaves) == "function" then pcall(spawnSomeLeaves, 3 + randNbr(4), x, y) end
    return bush
end

-- a Gebüsch at (x, y), the middle of the hedge; the bushes made
function G.plantBushes(x, y)
    local H, made = G.HEDGE, {}
    local half = (H.count - 1) / 2 * H.step
    y = math.max(20 + half, math.min(700 - half, y)) -- (all of it on the field)
    player.groundType = player.groundType or {}
    for k = 1, H.count do
        local by = y - half + (k - 1) * H.step
        local bush = G.plantBush(x, by, H.types[randNbr(#H.types)], H.size)
        bush.gsHits, bush.cheeseID = H.hits, randNbr(9999999999)
        local zone = addGround(x - bush.radius, by - H.step / 2, bush.radius * 2, H.step, "wood")
        zone.cover, zone.cheeseID, zone.gsBush = H.cover, bush.cheeseID, true
        made[k] = bush
    end
    sound("bushMove" .. randNbr(5), true)
    return made
end

-- a bush that is gone (blown up, cleared for a road or a house) takes its cover with it
function G.tidyBushes()
    local standing = {}
    for _, t in ipairs(player.forest or {}) do if t.gsPlanted and t.cheeseID then standing[t.cheeseID] = true end end
    for i = #(player.groundType or {}), 1, -1 do
        local g = player.groundType[i]
        if g.gsBush and not standing[g.cheeseID] then table.remove(player.groundType, i) end
    end
end

-- a blast (or a tank driving through) at a hedge: a bush with hits left loses one and stands. The
-- game's destruction only sees the others.
local vanillaDestruction = destruction
function destruction(x, y, radius, ...)
    local forest = type(player) == "table" and player.forest
    if type(forest) ~= "table" or type(radius) ~= "number" then return vanillaDestruction(x, y, radius, ...) end
    local spared, planted = {}, false
    for i = #forest, 1, -1 do
        local t = forest[i]
        if t.gsPlanted then
            planted = true
            local off, hits = math.sqrt((t.x - x) ^ 2 + (t.y - y) ^ 2), tonumber(t.gsHits)
            if hits and off < radius then
                t.gsHits = hits - (off < radius * G.HEDGE.direct and 1 or G.HEDGE.brushed)
                if t.gsHits > 0 then spared[#spared + 1] = table.remove(forest, i) end
            end
        end
    end
    local results = { vanillaDestruction(x, y, radius, ...) }
    for _, t in ipairs(spared) do
        player.forest[#player.forest + 1] = t
        if type(spawnSomeLeaves) == "function" then pcall(spawnSomeLeaves, 5, t.x, t.y) end
    end
    if planted then G.tidyBushes() end
    return unpack(results)
end

-- The game's attackers throw all they carry at a man in a bush: each decision, tension x 2 % for a
-- grenade, Panzerfaust, rocket or mortar shell (forestFighting: certain from tension 50) and a
-- Molotov always; against a man in the open those are 5-20% each. On your men in a bush they get the
-- odds of the open too (owner, 2026-12-22: "mag dump their Panzerfausts on the bushes").
-- And no rocket at all at a man in or by a bush, nor at any man nearer than NO_ROCKET.near (owner, 2026-12-26: "they keep
-- shooting rockets into the hedge, especially the AT guys", "point blank"): the game keeps 300 px for a Panzerfaust, but
-- its Panzerschreck, the Americans' bazooka here, has no nearest distance: 20% each decision at arm's length, and a man
-- deep in a bush is only seen from 50 px. One at its edge is seen from afar (the game's los2 stops looking up to 10 px
-- before him) and one beside it isn't "in" it, so those got the rockets from across the field; a rocket at him lands in
-- the hedge all the same. The launcher counts as empty while the American decides: he shoots his gun or throws something
-- instead. Rockets at vehicles are not decided here. This part holds in a German campaign too.
G.NO_ROCKET = { near = 300, hedge = 60, bush = 20 } -- px: from the American; from the edge of a hedge you planted, of the map's own bushes
local LAUNCHERS = { "shrekShot", "faust", "improvedFaust", "fliegerfaust" }
function G.noRocketAt(dude, target)
    local N = G.NO_ROCKET
    if target.inTree == 1 or (dude.x - target.x) ^ 2 + (dude.y - target.y) ^ 2 < N.near ^ 2 then return true end
    for _, t in ipairs(player.forest or {}) do
        local reach = (tonumber(t.radius) or 0) + (t.gsPlanted and N.hedge or N.bush)
        if (t.x - target.x) ^ 2 + (t.y - target.y) ^ 2 < reach ^ 2 then return true end
    end
    return false
end

-- A mortar needs no line of sight in the game: an attacker with one shells the nearest man of yours, seen or not, so a man in a hedge
-- was killed from 700 px off by a mortarman nobody could see (owner, 2026-12-26: "my Kraus just got directly hit by explosion"; the
-- same day: "if I don't see them, they shouldn't be able to see me, right?"). He looks for somebody they do see instead; nobody: he waits.
-- Never at a man under a cam net, seen or not (owner, the same day: a net should counter "the infantry mortars"; script_camNets.lua): with
-- nobody else to shell he uses his rifle on one he sees.
G.MORTAR_AT = { near = 400, far = 1280 } -- px: the game's own for him
function G.mortarTarget(dude)
    local best, gap
    for _, d in ipairs(player.deployedTroops) do
        if ours(d) and (d.dead or 0) == 0 and (tonumber(d.health) or 0) > 10 then
            local far = math.sqrt((d.x - dude.x) ^ 2 + (d.y - dude.y) ^ 2)
            if far > G.MORTAR_AT.near and far < G.MORTAR_AT.far and (not gap or far < gap) and not G.noRocketAt(dude, d)
                and not (G.netHides and G.netHides(d)) and ((tonumber(d.flagged) or 0) > 0 or los2(dude, d)) then best, gap = d, far end
        end
    end
    return best
end

local vanillaCombatDecision = combatDecision
function combatDecision(dude, target, ...)
    if not (G.active and G.active() and ours(target) and type(dude) == "table" and dude.faction == "axis") then
        return vanillaCombatDecision(dude, target, ...)
    end
    local shells = nil
    if (tonumber(dude.mortar) or 0) > 0 then
        local netted = G.netHides and (dude.x - target.x) ^ 2 + (dude.y - target.y) ^ 2 > G.MORTAR_AT.near ^ 2 and G.netHides(target)
        if netted or (G.noRocketAt(dude, target) and not los2(dude, target)) then
            local other = G.mortarTarget(dude)
            if other then
                target = other
            elseif netted and los2(dude, target) then
                shells, dude.mortar = dude.mortar, 0
            else
                dude.actionTimer = math.max(tonumber(dude.actionTimer) or 0, 1)
                return
            end
        end
    end
    local held
    for _, name in ipairs(LAUNCHERS) do
        if (tonumber(dude[name]) or 0) > 0 and (held or G.noRocketAt(dude, target)) then
            held = held or {}
            held[name], dude[name] = dude[name], 0
        end
    end
    -- (a Molotov has no nearest distance either; same day: "I was okay with them meleeing the guy ... but suddenly exploding
    -- my guy without giving me a chance to really react". Grenades the game throws from 300 px and further only.)
    if (tonumber(dude.molotov) or 0) > 0 and (dude.x - target.x) ^ 2 + (dude.y - target.y) ^ 2 < G.NO_ROCKET.near ^ 2 then
        held = held or {}
        held.molotov, dude.molotov = dude.molotov, 0
    end
    local asOpen = target.inTree == 1 and on()
    if asOpen then target.inTree = 0 end
    local results = { vanillaCombatDecision(dude, target, ...) }
    if asOpen then target.inTree = 1 end
    for name, n in pairs(held or {}) do dude[name] = n end
    if shells then dude.mortar = shells end
    return unpack(results)
end

-- a man of yours near the spot (the game's own check for the cam net, alliedNearby2)
local function manNear(x, y)
    if type(alliedNearby2) == "function" then return alliedNearby2(x, y) > 0 end
    for _, d in ipairs(player.deployedTroops) do
        if ours(d) and (d.dead or 0) == 0 and type(d.x) == "number"
            and math.sqrt((d.x - x) ^ 2 + (d.y - y) ^ 2) < G.BUILD_REACH then return true end
    end
    return false
end

-- ---------------------------------------------------------------- the game's buildings
-- The game's builders put a building at a random spot of their own and tidy around it there
-- (trees, other ruins and houses near it go). So each runs on empty lists: everything it makes
-- is caught, the map is untouched; then the pieces are moved to the click and added. Loot,
-- soldiers and vehicles a builder makes (the manor's crates) are left out: no free loot. Every
-- building faces the same way (setBuildingRotation 0): the game gives some only cover then.
local ISOLATE = { "buildings", "deco", "groundType", "placeables", "lootables", "forest", "leaves", "rocks",
    "mineField", "deployedTroops", "deployedVehicles", "road", "xmasLights" }
local KEEP = { "buildings", "deco", "groundType", "placeables" }

function G.runIsolated(fn, ...)
    local saved = {}
    for _, k in ipairs(ISOLATE) do saved[k] = player[k]; player[k] = {} end
    local realRotation = rawget(_G, "setBuildingRotation")
    _G.setBuildingRotation = function() return 0 end
    local ok, err = pcall(fn, ...)
    local made = {}
    for _, k in ipairs(ISOLATE) do made[k] = player[k]; player[k] = saved[k] end
    _G.setBuildingRotation = realRotation
    if not ok then
        print("[germanSide] building failed: " .. tostring(err))
        return nil
    end
    return made
end

local function anchorOf(made, b)
    for _, e in ipairs(made[b.list] or {}) do
        if type(e) == "table" and e.name == b.anchor and type(e.x) == "number" then return e end
    end
end

-- room for it at (x, y)? Other buildings and ruins (their own footprint, not the game's wide
-- tidy-up radius) and other full-height things (the big trench, roads, walls) by x.
local function footprint(e)
    return math.min(tonumber(e.radius) or 120, 250)
end

function G.roomFor(b, x, y)
    local function clash(e, extra)
        if type(e) ~= "table" or type(e.x) ~= "number" then return false end
        if b.full then return math.abs(e.x - x) < b.room + extra end
        local ey = tonumber(e.y) or 360
        return math.sqrt((e.x - x) ^ 2 + (ey - y) ^ 2) < b.room + extra
    end
    for _, e in ipairs(player.buildings or {}) do
        if e.name ~= "camNet" and clash(e, footprint(e)) then return false end
    end
    for _, e in ipairs(player.deco or {}) do
        if e.radius ~= nil or e.name == "superTrench" or e.name == "oldWall" then
            if clash(e, e.name == "superTrench" and 110 or e.name == "oldWall" and 60 or footprint(e)) then return false end
        end
    end
    return true
end

local function clearUnder(x, y, b)
    for _, name in ipairs({ "forest", "rocks", "leaves" }) do
        local list = player[name]
        if type(list) == "table" then
            for i = #list, 1, -1 do
                local e = list[i]
                if type(e) == "table" and type(e.x) == "number"
                    and (b.full and math.abs(e.x - x) < b.room or math.sqrt((e.x - x) ^ 2 + ((tonumber(e.y) or 0) - y) ^ 2) < b.room) then
                    table.remove(list, i)
                end
            end
        end
    end
end

-- the game's building b, made and moved so its middle is at (x, y); its main piece, or nil
function G.makeGameBuilding(b, x, y)
    local made = G.runIsolated(b.make, x, y)
    local anchor = made and anchorOf(made, b)
    if not anchor then return nil end
    local dx = x - anchor.x
    local dy = b.full and 0 or (y - (tonumber(anchor.y) or y))
    for _, k in ipairs(KEEP) do
        player[k] = player[k] or {}
        for _, e in ipairs(made[k] or {}) do
            if type(e) == "table" then
                if type(e.x) == "number" then e.x = e.x + dx end
                if type(e.y) == "number" then e.y = e.y + dy end
                if type(e.midpoint) == "number" and e.midpoint ~= 0 then e.midpoint = e.midpoint + dx end
                player[k][#player[k] + 1] = e
            end
        end
    end
    anchor.gsBuilt = true
    clearUnder(anchor.x, tonumber(anchor.y) or y, b)
    if b.id == "manor" and anchor.cheeseID then
        player.gsManors = player.gsManors or {}
        player.gsManors[#player.gsManors + 1] = anchor.cheeseID
    end
    return anchor
end

-- the men who build a house: one with a shovel, another with a toolbox, both near
function G.houseBuilders(x, y)
    local shovel, toolbox = nil, nil
    for _, d in ipairs(player.deployedTroops) do
        if ours(d) and (d.dead or 0) == 0 and (tonumber(d.health) or 0) > 10 and type(d.x) == "number"
            and math.sqrt((d.x - x) ^ 2 + (d.y - y) ^ 2) < G.BUILD_REACH then
            if not shovel and (tonumber(d.shovel) or 0) >= 1 then
                shovel = d
            elseif not toolbox and (tonumber(d.toolBox) or 0) >= 1 then
                toolbox = d
            end
        end
    end
    -- the shovel man may be the only one with a toolbox too: look again with him kept apart
    if shovel and not toolbox then
        for _, d in ipairs(player.deployedTroops) do
            if d ~= shovel and ours(d) and (d.dead or 0) == 0 and (tonumber(d.health) or 0) > 10 and type(d.x) == "number"
                and (tonumber(d.toolBox) or 0) >= 1 and math.sqrt((d.x - x) ^ 2 + (d.y - y) ^ 2) < G.BUILD_REACH then
                toolbox = d
                break
            end
        end
    end
    if shovel and toolbox then return shovel, toolbox end
    return nil
end

local TOO_NEAR_ROAD = "Too close to a road"

-- the armed build fired at world (wx, wy); true if it was built
function G.placeBuild(b, wx, wy)
    if (tonumber(player.tp) or 0) < b.cost then
        if noTp then noTp() end
        return false
    end
    if b.kind ~= "road" and G.nearRoad(wx, roadClearFor(b)) then
        say(TOO_NEAR_ROAD)
        return false
    end
    local toolMan
    if b.needs == "tools" then
        local shovelMan
        shovelMan, toolMan = G.houseBuilders(wx, wy)
        if not shovelMan then
            say("Needs a man with a shovel and another with a toolbox, both near the spot")
            return false
        end
    elseif b.needs == "man" then
        if not manNear(wx, wy) then
            say("One of your men must be near the spot")
            return false
        end
    elseif type(engineerNearbyBy) == "function" and not engineerNearbyBy(wx, wy) then
        say(rawget(_G, "tooFarMNB2") or "A pioneer must be near")
        return false
    end
    if b.kind == "road" then
        G.buildRoad(wx)
    elseif b.kind == "bush" then
        G.plantBushes(wx, math.max(20, math.min(700, wy)))
    elseif b.kind == "trench" then
        G.buildTrench(wx)
    else
        local y = math.max(90, math.min(630, wy))
        if not G.roomFor(b, wx, y) then
            say("No room here: too close to another building")
            return false
        end
        if not G.makeGameBuilding(b, wx, y) then
            say("This can't be built here")
            return false
        end
        if toolMan then toolMan.toolBox = 0 end
    end
    sound("trenchBuild" .. randNbr(7), true)
    sound("buildSound", true)
    screenShake, screenShakeTimer = 5, 0.2
    if type(mnb2BuildCost) == "function" then mnb2BuildCost(b.cost) else player.tp = player.tp - b.cost end
    player.mnb2Build = (tonumber(player.mnb2Build) or 0) + 1
    player.mnb2BuildTotal = (tonumber(player.mnb2BuildTotal) or 0) + 1
    return true
end

-- The click: the game handles an armed prompt in love.mousereleased (main.lua:4471) and then
-- moves the selected men if nothing took the click (main.lua:6671). It doesn't know our
-- prompts, so for that release it sees the prompt as locked (no prompt chain, no move); if
-- none of its buttons took the click either, we build.
local function wrapRelease(nextHandler)
    return function(x, y, button, ...)
        local prompt = tonumber(mousePrompt) or 0
        local b = BY_PROMPT[prompt]
        -- (one of the game's own builds beside a road: the click is taken the same way, and refused)
        local refused = not b and GAME_BUILDS[prompt] and on() and G.nearRoad(x + (player.screenx or 0))
        if not b and not refused then return nextHandler(x, y, button, ...) end
        local fire = button == 1 and mousePromptLock == 0 and type(selectionX) == "number"
            and math.sqrt((x - selectionX) ^ 2 + (y - (selectionY or y)) ^ 2) < 25
        mousePromptLock = 1
        local results = { nextHandler(x, y, button, ...) }
        -- (the game's own builds go through a man under the mouse, so their refusal does too)
        if fire and (refused or buttoned == 0) and mousePrompt == prompt then
            if refused then say(TOO_NEAR_ROAD)
            else G.placeBuild(b, x + (player.screenx or 0), y + (player.screeny or 0)) end
            mousePrompt = 0
            buttoned = 1
        end
        return unpack(results)
    end
end

-- behind QuarterMaster's input handler when it is in front (it calls the game's next), as the
-- co-op does (its coop_qminput.lua)
local function wrapInput(name, make)
    local qm = rawget(_G, "QM")
    local input = type(qm) == "table" and rawget(qm, "Input")
    if type(input) == "table" and input.handleMouseReleased ~= nil and love[name] == input.handleMouseReleased then
        input.origMouseReleased = make(input.origMouseReleased)
        return
    end
    love[name] = make(love[name])
end
if type(love.mousereleased) == "function" then wrapInput("mousereleased", wrapRelease) end
G.wrapBuildRelease = wrapRelease -- for the tests

-- the ghost under the mouse while a build is armed, as the game draws its own (drawFiles.lua:5508)
local GHOST = { road = { "dirtRoad", 1, 360 }, trench = { "superTrench", 0.7, 350 } }
local vanillaPromptIcons = displayMousePromptIcons
function displayMousePromptIcons(...)
    local results = { vanillaPromptIcons(...) }
    local b = BY_PROMPT[tonumber(mousePrompt) or 0]
    if b and love.mouse then
        local g = GHOST[b.kind]
        local name, scale, fixedY = b.picture, b.scale or 1, b.full and (b.id == "manor" and 335 or 360) or nil
        if g then name, scale, fixedY = g[1], g[2], g[3] end
        local pic = rawget(_G, name)
        if type(pic) == "userdata" then
            local y = fixedY or math.max(90, math.min(630, love.mouse.getY() + player.screeny))
            love.graphics.setColor(1, 1, 1, 75 / 255)
            local row = b.kind == "bush" and G.HEDGE or { count = 1, step = 0 } -- (the hedge: all its bushes)
            for k = 1, row.count do
                love.graphics.draw(pic, love.mouse.getX() + player.screenx, y + (k - (row.count + 1) / 2) * row.step, 0,
                    scale, scale, pic:getWidth() / 2, pic:getHeight() / 2)
            end
            love.graphics.setColor(1, 1, 1, 1)
        end
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- the Herrenhaus
-- its floor: the cover zones of every manor you built (by the cheeseID the game gave them)
local manorZones = {}
local function refreshManorZones()
    local list = type(player) == "table" and player.gsManors
    if type(list) ~= "table" or #list == 0 then manorZones = {}; return end
    local ids = {}
    for _, id in ipairs(list) do ids[id] = true end
    manorZones = {}
    for _, g in ipairs(player.groundType or {}) do
        if type(g) == "table" and ids[g.cheeseID] and (tonumber(g.width) or 0) > 0 then manorZones[#manorZones + 1] = g end
    end
end

function G.inOwnManor(d)
    if type(d) ~= "table" or type(d.x) ~= "number" then return false end
    for _, g in ipairs(manorZones) do
        if d.x > g.x and d.x < g.x + g.width and d.y > g.y and d.y < g.y + (tonumber(g.length) or 0) then return true end
    end
    return false
end

-- an officer of yours in the manor counts G.MANOR.officerRanks higher; back when he leaves
-- (gsManorBonus: what is added to germRank now; script_ranks.lua reads his own rank without it)
function G.manorOfficers()
    for _, d in ipairs(player.deployedTroops) do
        if ours(d) and d.spec == "officer" and (tonumber(d.germRank) or 0) >= 1 then
            local want = ((d.dead or 0) == 0 and G.inOwnManor(d)) and G.MANOR.officerRanks or 0
            local had = tonumber(d.gsManorBonus) or 0
            if want ~= had then
                d.germRank = d.germRank - had + want
                d.gsManorBonus = want > 0 and want or nil
                if want > 0 and floatyText then floatyText(d, "Stab im Herrenhaus!") end
            end
        end
    end
end

-- the manor is an HQ for your men in it (the game's tent: anyone in it can use the radio)
local vanillaInHQ = inHQ
function inHQ(dude, ...)
    if vanillaInHQ and vanillaInHQ(dude, ...) then return true end
    return #manorZones > 0 and ours(dude) and G.inOwnManor(dude)
end

-- ---------------------------------------------------------------- Feldgendarmerie on a road
local function spawnerOf(v)
    if v.own then
        return G.spawnOwnMachine and function() return G.spawnOwnMachine(v[1]) end or nil
    end
    local spawn = rawget(_G, v[1])
    return type(spawn) == "function" and spawn or nil
end

-- one of your vehicles (FELD_ROAD.vehicles), waved in along the road from its top or its bottom; the vehicle, or nil
function G.feldVehicle(road, fromTop)
    local F = G.FELD_ROAD
    local pool, total = {}, 0
    for _, v in ipairs(F.vehicles) do
        local count = v.one and rawget(_G, v.one)
        if spawnerOf(v) and not (type(count) == "function" and count() > 0) then
            pool[#pool + 1] = v
            total = total + v[2]
        end
    end
    if total == 0 then return nil end
    local roll, pick = randNbr(total), nil
    for _, v in ipairs(pool) do
        roll = roll - v[2]
        if roll <= 0 then pick = v; break end
    end
    local list = player.deployedVehicles
    local before = #list
    spawnerOf(pick)()
    if #list <= before then return nil end
    local veh = list[#list]
    veh.operationalTimer = 999
    veh.x, veh.targetx = road.x, road.x
    veh.y = fromTop and -150 or 870
    veh.targety = (fromTop and 200 or 360) + randNbr(160) -- (in its own half)
    say("Feldgendarmerie: a vehicle waved in from the road!")
    sound("buffSound")
    return veh
end


-- the road he stands on, or nil
local function roadUnder(d)
    for _, road in ipairs(player.road) do
        if type(road) == "table" and type(road.x) == "number" and math.abs(d.x - road.x) <= G.FELD_ROAD.range then
            return road
        end
    end
    return nil
end

-- in the open: no cover, no tree or bush, no cam net over him (the game's own tests)
function G.inTheOpen(d)
    return d.inTree ~= 1 and not call("underCover", d) and not call("stepInTree", d) and not call("underCamNet", d)
end

-- a die's chance (%) with this many of them on a road, and how many vehicles this many of them (on a road or not) can have
function G.feldChance(men)
    local F = G.FELD_ROAD
    return men > 0 and F.chance + F.each * (men - 1) or 0
end
function G.feldMost(men) return math.max(1, math.floor(men / G.FELD_ROAD.menPerVehicle)) end

-- each wave: one die for all of them on a road, and if it brings a vehicle another; how many came. (gsFeldOf: a vehicle they
-- waved in, in the save too; until 2026-12-26 whose it was)
function G.feldRoads()
    if not on() or type(player.road) ~= "table" or type(player.deployedVehicles) ~= "table" then return 0 end
    local men, roads, out = 0, {}, 0
    for _, d in ipairs(player.deployedTroops) do
        if ours(d) and d.gsGroup == "feld" and (d.dead or 0) == 0 and (tonumber(d.health) or 0) > 0 and type(d.x) == "number" then
            men = men + 1
            roads[#roads + 1] = d.health > 10 and (tonumber(d.onFire) or 0) <= 0 and (tonumber(d.pinned) or 0) <= 0
                and G.inTheOpen(d) and roadUnder(d) or nil
        end
    end
    if #roads == 0 then return 0 end
    for _, v in ipairs(player.deployedVehicles) do
        if type(v) == "table" and v.gsFeldOf and (tonumber(v.health) or 0) > 0 then out = out + 1 end
    end
    local n, most = 0, math.min(G.FELD_ROAD.dice, G.feldMost(men) - out)
    while n < most and randNbr(100) <= G.feldChance(#roads) do n = n + 1 end
    local made, top = 0, randNbr(2) == 1
    for i = 1, n do
        local veh = G.feldVehicle(roads[randNbr(#roads)], (i == 1) == top) -- (two of them: from both ends of the road)
        if veh then veh.gsFeldOf, made = 1, made + 1 end
    end
    return made
end

local vanillaSpawnWave = spawnMNB2Wave
if type(vanillaSpawnWave) == "function" then
    function spawnMNB2Wave(...)
        local results = { vanillaSpawnWave(...) }
        G.feldRoads()
        return unpack(results)
    end
end

local manorTimer = 0
local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    manorTimer = manorTimer + (dt or 0)
    if manorTimer >= G.MANOR.check then
        manorTimer = 0
        if on() then
            refreshManorZones()
            G.manorOfficers()
        else
            manorZones = {}
        end
    end
    return unpack(results)
end
G.refreshManorZones = refreshManorZones -- for the tests

local vanillaDisplayMNB2 = displayMNB2
function displayMNB2(...)
    local results = { vanillaDisplayMNB2(...) }
    G.drawBuildBar()
    return unpack(results)
end
