-- =========================================================
-- GERMAN SIDE: WHO WEARS WHAT (steps 5 and 8 of plans/steps.md)
-- Every uniform decision is in this file. You play the Germans: your soldiers
-- are drawn as Germans, the attackers as Americans. The sides stay as the game
-- knows them (your men are still the "allied" side on the left): only the
-- looks change, so every system keeps working. Classic only for now.
--
-- Each battle frame (the wrapper around drawState0 at the bottom), in order:
--   1. Pictures: the game draws a soldier with _G[tag .. "_" .. state]
--      (drawFiles.lua) and a body with _G["<tag>_dead"]. Each unit's pictures
--      are replaced by another unit's (DRAW_AS), e.g. the Wehrmacht's by the
--      US rifleman's and yours by the German rifleman's.
--   2. Your specialists: an officer or commando (SPEC_DRAW) and men bought as a
--      group (GROUP_DRAW) wear a tag of their own for the draw, with that
--      German unit's pictures.
--   3. The attackers' own US uniforms (UNIFORMS): SS, Feld, Volksgrenadiers,
--      Jäger, Luftwaffe and officers are drawn by the Modular Soldiers engine
--      in a US kit (Ranger, MP...). The kits' drawings are in script_look.lua;
--      which unit wears which is decided here.
--   4. Vehicles and planes (script_vehicleLooks.lua, script_planes.lua).
--   Then the game draws the battle, and everything from 1, 2 and 4 is put back,
--   so menus and the squad screen never see it. (3 stays: a soldier keeps his
--   uniform for life, the engine's way.) The pictures are read fresh every
--   frame, so another mod's swap (Modular Soldiers' F2) is traded too, not
--   undone. Units with a kit of their own (Stosstruppen, Sturmgrenadiers,
--   Blackshirts) are drawn by it and never touched here.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

-- unit tag -> the tag whose pictures it wears (both lists loaded in main.lua ~900-2200)
G.DRAW_AS = {
    -- your side
    allied = "axis",      -- riflemen (officers and commandos: SPEC_DRAW below)
    sarge = "jager",      -- Sarge, the one-of-a-kind legend: the Jäger smock nobody else on your side wears
    para = "fj",          -- paratroopers -> Fallschirmjäger
    french = "volks",     -- the cheap Frenchies -> Volkssturm
    crew = "axis",        -- vehicle crews on foot
    grunt = "vg",         -- the game's allied NPC grunts
    -- the attackers (also the fallbacks for the six kits in script_look.lua)
    axis = "allied",      -- Wehrmacht -> US riflemen
    officer = "sarge",    -- officers -> the US sergeant
    fj = "para",          -- Fallschirmjäger -> US paratroopers
    volks = "french",     -- Volkssturm -> the Frenchies' militia look
    vg = "grunt",         -- Volksgrenadiers -> the sergeant-model "First" riflemen
    ss = "allied", luft = "allied", feld = "allied",
    jager = "para",       -- Jäger -> paratroopers (scouts in the woods)
}

-- Your soldiers whose look comes from their specialty, not their unit family:
-- the game draws them with their family's pictures (an officer or a commando is
-- tag "allied"), so for the draw they wear a tag of their own (gs*) whose
-- pictures are the unit's below; a state it has no picture for shows the
-- German rifleman's.
G.SPEC_DRAW = {
    officer = { tag = "gsOfficer", from = "officer" }, -- your officer as the German officer
    commando = { tag = "gsCommando", from = "frie" },  -- commandos as Brandenburgers (the game's own infiltrators)
}

-- a state the other unit has no picture for: its nearest one (else the unit keeps its own)
local NEAREST = {
    analyze = "observe",        -- looking something over
    brief = "idle",             -- giving a briefing
    bazooka = "bazooka1",       -- the AT man aiming his launcher
    bazookaFired = "bazooka2",
    faustFired = "bazooka1",    -- the game draws its own US bazooka1 from this picture too
}

-- target global -> source global, built once from the pictures the game loaded
local plan = nil
local names = nil -- every global the plan reads or writes
local alliedStates = nil -- the states the game has pictures for in the allied family

local function isPicture(v)
    return type(v) == "userdata" and type(v.typeOf) == "function" and v:typeOf("Drawable")
end

local function buildPlan()
    plan, names, alliedStates = {}, {}, {}
    local seen = {}
    local function use(name)
        if not seen[name] then seen[name] = true; names[#names + 1] = name end
    end
    for key, value in pairs(_G) do
        local tag, state
        if type(key) == "string" then tag, state = key:match("^(%a+)_(%w+)$") end
        local from = tag and G.DRAW_AS[tag]
        if tag == "allied" and isPicture(value) then alliedStates[#alliedStates + 1] = state end
        if from and isPicture(value) then
            local source = from .. "_" .. state
            if not isPicture(rawget(_G, source)) and NEAREST[state] then source = from .. "_" .. NEAREST[state] end
            if isPicture(rawget(_G, source)) then
                plan[key] = source
                use(key); use(source)
            end
        end
    end
end

local vehicleError = false -- said once in the log if the vehicle looks fail
local saved = {} -- reused every frame: global name -> the picture it had before the swap
local relabelled = {} -- soldier -> his real tag, while he wears a specialty tag
local specGlobals = {} -- the gs* pictures made for this draw

-- the game's own picture of a global, even if this draw has swapped it
local function original(name)
    if saved[name] ~= nil then return saved[name] end
    return rawget(_G, name)
end
G.originalPicture = original

-- Your soldiers bought by group (script_reinforcements.lua, soldier.gsGroup) wear the
-- game's pictures of that German unit; an officer keeps the officer's.
G.GROUP_DRAW = {
    volks = { tag = "gsVolks", from = "volks" }, vg = { tag = "gsVg", from = "vg" }, luft = { tag = "gsLuft", from = "luft" },
    jager = { tag = "gsJager", from = "jager" }, fj = { tag = "gsFj", from = "fj" },
    feld = { tag = "gsFeld", from = "feld" }, ss = { tag = "gsSs", from = "ss" },
    brand = { tag = "gsCommando", from = "frie" },
}

-- The attackers' units drawn in a US uniform of our own (step 3): unit tag ->
-- the Modular Soldiers kit (drawn and registered in script_look.lua) and the
-- name on his hover card. Wehrmacht, Fallschirmjäger and Volkssturm have no
-- kit: they wear the game's US pictures (DRAW_AS).
G.UNIFORMS = {
    -- the game's SS wave: Rangers. (A rifleman's own elite, the 29th's or the Big Red One's,
    -- is rolled like an officer: script_crowd.lua G.ELITE, worn by mark below.)
    ss = { kit = "usRanger", name = "Ranger" },
    feld = { kit = "usMP", name = "Military Police" },
    vg = { kit = "usReplacement", name = "Replacement rifleman" },
    jager = { kit = "usScout", name = "Scout" },
    luft = { kit = "usAirCorps", name = "Air Corps soldier" },
    officer = { kit = "usOfficer", name = "US Army officer" },
}

-- The commandos the Americans send against a crowd (script_crowd.lua): the Modular
-- Soldiers engine's own commando kit (red beret, rucksack). They are the game's Wehrmacht
-- underneath (tag "axis"), so they are found by their mark (gsUsCommando), not their tag.
G.COMMANDO = { kit = "usCommando", tag = "axis", name = "Commando" }

-- A rifleman's rare elite version (script_crowd.lua G.ELITE; owner, 2026-12-14: "their Ranger
-- variant appear like an officer"): the Ranger's assault kit with his division's patch,
-- worn by mark (gsEliteKit); still the game's Wehrmacht underneath.
G.ELITE_LOOKS = {
    us29th = { kit = "us29th", tag = "axis", name = "29th assault infantry" },
    usBigRedOne = { kit = "usBigRedOne", tag = "axis", name = "Big Red One veteran" },
}

-- Step 3: every attacker of those units not yet in a kit gets his. A soldier
-- in a kit of another mod's (modularVariant) is left alone. setVariant does
-- nothing if the kit was never registered (no engine, script_look.lua off).
function G.dressAttackers()
    local ms = rawget(_G, "modularSoldiers")
    local troops = type(player) == "table" and player.deployedTroops
    if not (ms and ms.setVariant and type(troops) == "table") then return end
    for _, soldier in ipairs(troops) do
        local uniform = soldier.faction == "axis" and not soldier.modularVariant
            and (soldier.gsUsCommando and G.COMMANDO or G.ELITE_LOOKS[soldier.gsEliteKit] or G.UNIFORMS[soldier.tag])
        if uniform then ms.setVariant(soldier, uniform.kit) end
    end
end

local function lookOf(soldier)
    if type(soldier) ~= "table" or soldier.faction ~= "allied" or soldier.tag ~= "allied" then return nil end
    if soldier.spec ~= "officer" and soldier.gsGroup and G.GROUP_DRAW[soldier.gsGroup] then
        return G.GROUP_DRAW[soldier.gsGroup]
    end
    return G.SPEC_DRAW[soldier.spec]
end

local function dressSpecialists()
    local troops = type(player) == "table" and player.deployedTroops
    if type(troops) ~= "table" then return end
    local made = {}
    for _, soldier in ipairs(troops) do
        local look = lookOf(soldier)
        if look then
            if not made[look.tag] then
                made[look.tag] = true
                for _, s in ipairs(alliedStates) do
                    local name = look.tag .. "_" .. s
                    local picture = original(look.from .. "_" .. s)
                    if not isPicture(picture) and NEAREST[s] then picture = original(look.from .. "_" .. NEAREST[s]) end
                    if not isPicture(picture) then picture = rawget(_G, "allied_" .. s) end -- the German rifleman's
                    _G[name] = picture
                    specGlobals[#specGlobals + 1] = name
                end
            end
            relabelled[soldier] = soldier.tag
            soldier.tag = look.tag
        end
    end
end

-- Your AT men carry a Panzerschreck the way the game's own German gunners do (owner,
-- 2026-12-13: not the US bazooka's look). The game draws a German gunner (soldier.shrek)
-- with pack_shrek on his back, and while aiming and just after the shot (states bazooka1
-- and bazooka2) his German firing frame with pack_shrek2, the launcher held up, over it
-- and no rifle (drawFiles ~521, ~609). Yours carry the US kind (soldier.bazooka, states
-- bazooka / bazookaFired, pack_zook on the back): for the draw only, pack_zook is the
-- Panzerschreck, and a man firing is drawn as the German gunner; all is put back after.
local FIRING_AS = { bazooka = "bazooka1", bazookaFired = "bazooka2" }
local armed = {}     -- soldier -> { state, shrek, bazooka } while the draw lasts
local zookPack = nil -- the game's pack_zook while ours is in

local function armPanzerschreck()
    local shrekPack = rawget(_G, "pack_shrek")
    if isPicture(shrekPack) then
        zookPack = rawget(_G, "pack_zook")
        _G.pack_zook = shrekPack
    end
    local troops = type(player) == "table" and player.deployedTroops
    if type(troops) ~= "table" then return end
    for _, soldier in ipairs(troops) do
        local as = FIRING_AS[soldier.state]
        if as and soldier.faction == "allied" and soldier.playerControlled == 1 and (tonumber(soldier.bazooka) or 0) > 0
            and isPicture(rawget(_G, tostring(soldier.tag) .. "_" .. as)) then
            armed[soldier] = { soldier.state, soldier.shrek, soldier.bazooka }
            soldier.state, soldier.shrek, soldier.bazooka = as, 1, 0
        end
    end
end

local function disarm()
    for soldier, was in pairs(armed) do
        soldier.state, soldier.shrek, soldier.bazooka = was[1], was[2], was[3]
        armed[soldier] = nil
    end
    if zookPack ~= nil then
        _G.pack_zook = zookPack
        zookPack = nil
    end
end

local function swapIn()
    -- 1. pictures
    if not plan then buildPlan() end
    for _, name in ipairs(names) do saved[name] = rawget(_G, name) end
    for target, source in pairs(plan) do
        if saved[source] then _G[target] = saved[source] end
    end
    -- 2. your specialists and groups, and your AT men's Panzerschreck
    dressSpecialists()
    armPanzerschreck()
    -- 3. the attackers' US uniforms
    G.dressAttackers()
    -- 4. vehicles and planes
    if G.dressVehicles then -- script_vehicleLooks.lua; a failure there must not stop the battle draw
        local ok, err = pcall(G.dressVehicles)
        if not ok and not vehicleError then
            vehicleError = true
            print("[germanSide] vehicle looks failed, drawing the game's own: " .. tostring(err))
        end
    end
    if G.dressPlanes then pcall(G.dressPlanes) end -- script_planes.lua
end

local function swapOut()
    disarm()
    if G.undressVehicles then pcall(G.undressVehicles) end
    if G.undressPlanes then pcall(G.undressPlanes) end
    for soldier, tag in pairs(relabelled) do
        soldier.tag = tag
        relabelled[soldier] = nil
    end
    for i = #specGlobals, 1, -1 do
        _G[specGlobals[i]] = nil
        specGlobals[i] = nil
    end
    for name, picture in pairs(saved) do
        _G[name] = picture
        saved[name] = nil
    end
end

-- On in Classic when the career loaded is the German side's (the main menu's side
-- switch, script_side.lua); a US career is the game as it is.
function G.active()
    return type(player) == "table" and player.gameType == 1 and player.gsSide == "german"
end

local vanillaDrawState0 = drawState0
function drawState0(...)
    if not G.active() then return vanillaDrawState0(...) end
    swapIn()
    local results = { pcall(vanillaDrawState0, ...) }
    swapOut() -- always put the pictures back, even if the draw failed
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

return G
