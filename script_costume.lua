-- =========================================================
-- GERMAN SIDE: WHO WEARS WHAT (steps 5 and 8 of plans/steps.md)
-- Every uniform decision is in this file. You play the Germans: your soldiers
-- are drawn as Germans, the attackers as Americans. The sides stay as the game
-- knows them (your men are still the "allied" side on the left): only the
-- looks change, so every system keeps working. Classic and the German campaign.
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
    grunt = "vg",         -- the game's allied NPC grunts (and your own tanks' crews on foot)
    -- the attackers (also the fallbacks for the six kits in script_look.lua)
    axis = "allied",      -- Wehrmacht -> US riflemen
    crew = "allied",      -- the men who leave an enemy tank (createAxisCrew, the only one to give this tag) -> US riflemen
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
local axisStates = nil -- and in the attackers' riflemen's

local function isPicture(v)
    return type(v) == "userdata" and type(v.typeOf) == "function" and v:typeOf("Drawable")
end

local function buildPlan()
    plan, names, alliedStates, axisStates = {}, {}, {}, {}
    local seen = {}
    local function use(name)
        if not seen[name] then seen[name] = true; names[#names + 1] = name end
    end
    for key, value in pairs(_G) do
        local tag, state
        if type(key) == "string" then tag, state = key:match("^(%a+)_(%w+)$") end
        local from = tag and G.DRAW_AS[tag]
        if tag == "allied" and isPicture(value) then alliedStates[#alliedStates + 1] = state end
        if tag == "axis" and isPicture(value) then axisStates[#axisStates + 1] = state end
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
-- British since 2026-12-22 (owner); the kit and the mark keep their old names, saves hold them.
G.COMMANDO = { kit = "usCommando", tag = "axis", name = "British commando" }
-- The Americans' intelligence officer (script_usOfficers.lua, soldier.gsIntel): likewise by his mark
G.INTEL_LOOK = { kit = "usIntel", tag = "axis", name = "Intelligence officer" }

-- The Americans' men with a job (script_usMen.lua, soldier.gsRole), by their mark too
G.ROLE_LOOKS = {
    medic = { kit = "usMedic", tag = "axis", name = "US Army medic" },
    -- The radio operator keeps the standard uniform and the game’s radio.
}
if G.JOB_LOOKS and G.JOB_LOOKS.mortar then G.ROLE_LOOKS.mortar = { kit = "usMortarman", tag = "axis", name = "Mortarman" } end

-- A rifleman's rare elite version (script_crowd.lua G.ELITE; owner, 2026-12-14: "their Ranger
-- variant appear like an officer"): the Ranger's assault kit with his division's patch,
-- worn by mark (gsEliteKit); still the game's Wehrmacht underneath.
G.ELITE_LOOKS = {
    us29th = { kit = "us29th", tag = "axis", name = "29th assault infantry" },
    usBigRedOne = { kit = "usBigRedOne", tag = "axis", name = "Big Red One veteran" },
}

-- The men the Americans add against a big army (script_crowd.lua, soldier.gsCrowd; owner,
-- 2026-12-18: "you see the big red ones, you're like, oh shit, those guys are showing up because
-- I have a pretty big army"): the Sarge's pictures, which the game itself uses for its Big Red
-- One riflemen (its "First" grunts, tag grunt, named by firstNamer, the veterans the commander's
-- Deuce brings: playerSkillText_32, "the 1st Infantry Division (Big Red One)"; all 32 grunt_*
-- pictures are loaded from sprites/sarge_*.png, main.lua ~1085, no sprites of their own). For
-- the draw they wear the tag CROWD_DRAW.tag, whose pictures are those (dressCrowd below). The rare
-- elite above is the same division in the Ranger's assault kit.
G.CROWD_DRAW = { tag = "gsBro", from = "sarge" }

-- Step 3: every attacker of those units not yet in a kit gets his. A soldier
-- in a kit of another mod's (modularVariant) is left alone. setVariant does
-- nothing if the kit was never registered (no engine, script_look.lua off).
function G.dressAttackers()
    local ms = rawget(_G, "modularSoldiers")
    local troops = type(player) == "table" and player.deployedTroops
    if not (ms and ms.setVariant and type(troops) == "table") then return end
    for _, soldier in ipairs(troops) do
        local uniform = soldier.faction == "axis" and not soldier.modularVariant and not soldier.gsRogue
            and (soldier.gsUsCommando and G.COMMANDO or soldier.gsIntel and G.INTEL_LOOK or G.ROLE_LOOKS[soldier.gsRole]
                or G.ELITE_LOOKS[soldier.gsEliteKit] or G.regimentLook and G.regimentLook(soldier) or G.UNIFORMS[soldier.tag]) -- (regimentLook: script_allyLooks.lua)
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

-- The crowd's Big Red One men (G.CROWD_DRAW): a plain American rifleman (tag "axis", no kit)
-- with the crowd's mark wears the grunt's pictures; a state the grunt has none for keeps the
-- picture this draw gives the attackers' riflemen (the US rifleman's).
local function dressCrowd()
    local troops = type(player) == "table" and player.deployedTroops
    if type(troops) ~= "table" then return end
    local look, made = G.CROWD_DRAW, false
    for _, soldier in ipairs(troops) do
        if soldier.gsCrowd and soldier.faction == "axis" and soldier.tag == "axis" and not soldier.modularVariant then
            if not made then
                made = true
                local states = { "bazooka", "bazookaFired" } -- (the bazooka man's, armPanzerschreck)
                for _, s in ipairs(axisStates) do states[#states + 1] = s end
                for _, s in ipairs(states) do
                    local name = look.tag .. "_" .. s
                    local picture = original(look.from .. "_" .. s)
                    if not isPicture(picture) and NEAREST[s] then picture = original(look.from .. "_" .. NEAREST[s]) end
                    if not isPicture(picture) then picture = rawget(_G, "axis_" .. s) end
                    _G[name] = picture
                    specGlobals[#specGlobals + 1] = name
                end
            end
            relabelled[soldier] = soldier.tag
            soldier.tag = look.tag
        end
    end
end

-- Your pioneers (soldier.spec "engy"; owner, 2026-12-25: they get "the pack of the pioneer instead of the US engineer
-- backpack, but a different skin"): a kit of their own in their unit's uniform (script_look.lua pioneerKit), like the
-- officer known at a glance. For the draw only, so nothing of it goes into a save or over the wire. The game's US pack
-- is left out for them (qm.toml germanSide-pioneerPack asks G.ownPack). No engine: as before, their unit's pictures.
-- The campaign's sappers wear it too (owner, the same day: "the whole point is that ... they are easy to distinguish").
G.PIONEER_KIT = "gsPioneer_" -- .. the unit's tag
G.PIONEER_SPECS = { engy = true, sapper = true }
local pioneers = {} -- soldier -> true while the draw lasts

local function pioneerLook(soldier, tag)
    if not G.PIONEER_SPECS[soldier.spec or ""] or soldier.faction ~= "allied" or tag ~= "allied" or soldier.gsYank then return nil end
    local group = G.GROUP_DRAW[soldier.gsGroup]
    local kit = G.PIONEER_KIT .. (group and group.from or "axis")
    local known = rawget(_G, "soldierKits")
    return known and known[kit] and kit or nil
end

local function dressPioneers()
    local troops = type(player) == "table" and player.deployedTroops
    if type(troops) ~= "table" then return end
    for _, soldier in ipairs(troops) do
        local kit = soldier.modularVariant == nil and pioneerLook(soldier, relabelled[soldier] or soldier.tag)
        if kit then
            pioneers[soldier] = true
            soldier.modularVariant = kit
        end
    end
end

local function undressPioneers()
    for soldier in pairs(pioneers) do
        soldier.modularVariant = nil
        pioneers[soldier] = nil
    end
end

-- does he carry a pack of ours, so that the game's engineer pack stays off?
function G.ownPack(soldier) return pioneers[soldier] == true end

-- Men who are what they are (script_warAlliance.lua, 2026-12-23): an enemy who really is a German (soldier.gsRogue:
-- "ss", "brand", "wehr") and a friend who really is an American (gsYank). They keep the game's tags axis and allied
-- and wear their own side's pictures for the draw.
G.ROGUE_DRAW = { ss = G.GROUP_DRAW.ss, brand = G.GROUP_DRAW.brand, wehr = { tag = "gsWehr", from = "axis" } }
G.YANK_DRAW = { tag = "gsYank", from = "allied" }

local function strangerLook(soldier)
    if type(soldier) ~= "table" then return nil end
    if soldier.faction == "axis" then return G.ROGUE_DRAW[soldier.gsRogue] end
    return soldier.gsYank and G.YANK_DRAW or nil
end

local function dressStrangers()
    local troops = type(player) == "table" and player.deployedTroops
    if type(troops) ~= "table" then return end
    local made = {}
    for _, soldier in ipairs(troops) do
        local look = strangerLook(soldier)
        if look and not relabelled[soldier] then
            local fallback = soldier.faction == "axis" and "axis_" or "allied_"
            if not made[look] then
                made[look] = true
                for _, states in ipairs({ alliedStates, axisStates }) do
                    for _, s in ipairs(states) do
                        local name = look.tag .. "_" .. s
                        if rawget(_G, name) == nil then
                            local picture = original(look.from .. "_" .. s)
                            if not isPicture(picture) and NEAREST[s] then picture = original(look.from .. "_" .. NEAREST[s]) end
                            if not isPicture(picture) then picture = original(fallback .. s) end
                            if isPicture(picture) then
                                _G[name] = picture
                                specGlobals[#specGlobals + 1] = name
                            end
                        end
                    end
                end
            end
            relabelled[soldier] = soldier.tag
            soldier.tag = look.tag
        end
    end
end

-- Bodies (owner, 2026-12-20: "the bodies of the Germans so they don't just turn back to the
-- Wehrmacht body"): a man who dies leaves a body named after his tag ("<tag>_dead",
-- urb_engine.lua ~42203 and ~42694; qm.toml calls G.markBody right after). Outside the draw your
-- group men's tag is "allied" and the crowd's "axis", so the body was the German rifleman's (the
-- American's). A body of a man who wore another unit's pictures keeps that unit's (deco.gsBody, the
-- unit whose <unit>_dead it shows, or a pioneer's kit); for the draw it wears a name of its own, put back after (the
-- deco keeps the game's name, also in a save).
local bodies = setmetatable({}, { __mode = "k" }) -- deco -> true, the marked bodies of this map
local bodyList = nil -- the player.deco they were found in
local renamed = {}   -- deco -> its real name while the draw lasts

function G.markBody(deco, dude)
    if not (G.active() and type(deco) == "table" and type(dude) == "table") then return end
    local pioneer = (dude.modularVariant == nil or pioneers[dude]) and pioneerLook(dude, relabelled[dude] or dude.tag)
    if pioneer then
        -- (not by deco.modularVariant: with the Modular Soldiers mod beside us its own line sets that again after this)
        deco.gsBody = pioneer
        bodies[deco] = true
        return
    end
    local real = relabelled[dude] and { tag = relabelled[dude], spec = dude.spec, gsGroup = dude.gsGroup,
        faction = dude.faction } or dude
    local look = lookOf(real)
    look = strangerLook(dude) or look
    local from = look and look.from
    if not from and dude.gsCrowd and dude.faction == "axis" and real.tag == "axis" and not dude.modularVariant then
        from = G.CROWD_DRAW.from
    end
    if from then
        deco.gsBody = from
        bodies[deco] = true
    end
end

local function dressBodies()
    local list = type(player) == "table" and player.deco
    if type(list) ~= "table" then return end
    if list ~= bodyList then -- a new map or a loaded one: find its marked bodies once
        bodyList = list
        for deco in pairs(bodies) do bodies[deco] = nil end
        for _, deco in ipairs(list) do
            if type(deco) == "table" and deco.gsBody then bodies[deco] = true end
        end
    end
    for deco in pairs(bodies) do
        local name = "gsBody" .. tostring(deco.gsBody) .. "_dead"
        if rawget(_G, name) == nil then
            local picture = original(deco.gsBody .. "_dead")
            local ms = rawget(_G, "modularSoldiers")
            if picture == nil and ms and ms.decoFrame then -- a pioneer's: his kit's own
                picture = ms.decoFrame({ name = "allied_dead", modularVariant = deco.gsBody })
            end
            if isPicture(picture) then
                _G[name] = picture
                specGlobals[#specGlobals + 1] = name
            end
        end
        if rawget(_G, name) ~= nil then
            renamed[deco] = deco.name
            deco.name = name
        end
    end
end

local function undressBodies()
    for deco, name in pairs(renamed) do
        deco.name = name
        renamed[deco] = nil
    end
end

-- Your AT men carry a Panzerschreck the way the game's own German gunners do (owner,
-- 2026-12-13: not the US bazooka's look). The game draws a German gunner (soldier.shrek)
-- with pack_shrek on his back, and while aiming and just after the shot (states bazooka1
-- and bazooka2) his German firing frame with pack_shrek2, the launcher held up, over it
-- and no rifle (drawFiles ~521, ~609). Yours carry the US kind (soldier.bazooka, states
-- bazooka / bazookaFired, pack_zook on the back): for the draw only, pack_zook is the
-- Panzerschreck, and a man firing is drawn as the German gunner; all is put back after.
-- And the other way round (owner, 2026-12-18: "get rid of the Panzerschreck on the soldiers'
-- backs and actually make them into the AT variant"): an American the game gives a Panzerschreck
-- (soldier.shrek: the game's German gunner) carries the US bazooka. His pack_shrek is the game's
-- bazooka pack, and aiming, firing and stowing (bazooka1-3) he is drawn as the game's US bazooka
-- man (allied_bazooka, allied_bazookaFired: the launcher is in the picture, no pack_shrek2 over
-- it). His endless rockets: script_crowd.lua G.US_BAZOOKA.
local FIRING_AS = { bazooka = "bazooka1", bazookaFired = "bazooka2" }
local US_FIRING = { bazooka1 = "bazooka", bazooka2 = "bazookaFired", bazooka3 = "bazookaFired" }
local armed = {}     -- soldier -> { state, shrek, bazooka } while the draw lasts
local zookPack = nil -- the game's pack_zook while ours is in
local shrekPack = nil -- the game's pack_shrek while the Americans' bazooka is in

local function armPanzerschreck()
    local realShrek, realZook = rawget(_G, "pack_shrek"), rawget(_G, "pack_zook")
    if isPicture(realShrek) and isPicture(realZook) then
        zookPack, shrekPack = realZook, realShrek
        _G.pack_zook, _G.pack_shrek = realShrek, realZook
    end
    -- the US bazooka man's firing pictures under the attackers' tag, for this draw (the game
    -- loads axis_bazooka1-3 only)
    for _, state in ipairs({ "bazooka", "bazookaFired" }) do
        local us = original("allied_" .. state)
        if rawget(_G, "axis_" .. state) == nil and isPicture(us) then
            _G["axis_" .. state] = us
            specGlobals[#specGlobals + 1] = "axis_" .. state
        end
    end
    local troops = type(player) == "table" and player.deployedTroops
    if type(troops) ~= "table" then return end
    for _, soldier in ipairs(troops) do
        local as = FIRING_AS[soldier.state]
        local us = US_FIRING[soldier.state]
        if as and soldier.faction == "allied" and soldier.playerControlled == 1 and (tonumber(soldier.bazooka) or 0) > 0
            and isPicture(rawget(_G, tostring(soldier.tag) .. "_" .. as)) then
            armed[soldier] = { soldier.state, soldier.shrek, soldier.bazooka }
            soldier.state, soldier.shrek, soldier.bazooka = as, 1, 0
        elseif us and soldier.faction == "axis" and not soldier.gsRogue and (tonumber(soldier.shrek) or 0) > 0 and not soldier.modularVariant
            and isPicture(rawget(_G, tostring(soldier.tag) .. "_" .. us)) then
            armed[soldier] = { soldier.state, soldier.shrek, soldier.bazooka }
            soldier.state, soldier.shrek = us, 0
        end
    end
end

-- Grenades (owner, 2026-12-18: the Brandenburgers' grenades "the stick grenades. And the
-- soldiers would be carrying the grenades on their backs"): the game draws the stick grenade it
-- gives a man who picked one up (pack_frag, soldier.lootFrag) at his belt. For the draw, each of
-- your men who has grenades (soldier.frags) wears it: it tells which men you bought them for. Not the Brandenburgers (owner,
-- 2026-12-25: "should not be rendered at all on Brandenburgers"): each of them has some, always. One picked up (lootFrag,
-- thrown with a right click) is the game's own and shows on anyone. The thrown one: G.GRENADE_LOOKS below.
local carrying = {} -- soldier -> his lootFrag while the draw lasts

local function carryGrenades()
    local troops = type(player) == "table" and player.deployedTroops
    if type(troops) ~= "table" then return end
    for _, soldier in ipairs(troops) do
        if soldier.faction == "allied" and soldier.playerControlled == 1 and (tonumber(soldier.frags) or 0) > 0
            and (tonumber(soldier.lootFrag) or 0) <= 0 and soldier.gsGroup ~= "brand" and soldier.spec ~= "commando" then
            carrying[soldier] = soldier.lootFrag
            soldier.lootFrag = 1
        end
    end
end

-- The Americans' combat engineers (script_engineers.lua, soldier.gsEngineer; owner, 2026-12-18:
-- "the engineers need to have their backpacks") wear the game's engineer pack (engy_pack, drawn
-- for spec "engy": drawFiles.lua ~567). For the draw only: spec "engy" also means things to the
-- game's rules (an engineer near your click counts as your pioneer: engineerNearbyBy).
local packed = {} -- soldier -> his spec while the draw lasts

local function engineerPacks()
    local troops = type(player) == "table" and player.deployedTroops
    if type(troops) ~= "table" then return end
    for _, soldier in ipairs(troops) do
        if soldier.gsEngineer and soldier.faction == "axis" and soldier.spec ~= "engy" then
            packed[soldier] = soldier.spec
            soldier.spec = "engy"
        end
    end
end
G.engineerPacks = engineerPacks

local function disarm()
    for soldier, was in pairs(packed) do
        soldier.spec = was
        packed[soldier] = nil
    end
    for soldier, was in pairs(carrying) do
        soldier.lootFrag = was
        carrying[soldier] = nil
    end
    for soldier, was in pairs(armed) do
        soldier.state, soldier.shrek, soldier.bazooka = was[1], was[2], was[3]
        armed[soldier] = nil
    end
    if zookPack ~= nil then
        _G.pack_zook, _G.pack_shrek = zookPack, shrekPack
        zookPack, shrekPack = nil, nil
    end
end

-- Crates (owner, 2026-12-18: the supply crate "stops being US"): each side's own. The game's
-- airdrop is yours: its parachute ("parachute", the US cargo under the canopy) is drawn as
-- script_radio.lua's German one, and the crate it lands as (cargoCrate, the US star) as the
-- game's German supply crate (supplyCrate: lootCrate.png, the Balkenkreuz) at the cargo crate's
-- size (script_radio.lua gsGermanCargoCrate); the supply crates the Americans' trucks carry and
-- the map's caches (supplyCrate) as the US cargo crate. A name -> the global whose picture it
-- wears for the draw (read before any is swapped; not there yet: the game's own is drawn).
G.CRATE_DRAW_AS = { cargoCrate = "gsGermanCargoCrate", supplyCrate = "cargoCrate", parachute = "gsSupplyChute" }

local function swapCrates()
    local want = {}
    for target, source in pairs(G.CRATE_DRAW_AS) do
        local picture = original(source)
        if isPicture(picture) and isPicture(original(target)) then want[target] = picture end
    end
    for target, picture in pairs(want) do
        if saved[target] == nil then saved[target] = rawget(_G, target) end
        _G[target] = picture
    end
end

-- The game's Pioniers (1.0, pionier.lua: riflemen of the attackers' waves made engineers, who
-- dig in) are drawn from PionierVisual.frames, pictures the game made at load from the German
-- rifleman's files, not from _G. For the draw they hold the pictures this draw gives the
-- attackers' riflemen (the US rifleman's, plan above), alive and dead. Their German gear pack is
-- looked up by the game's own frame, so it drops out; the digging pose and the shovel stay.
local pionierFrames = nil -- state -> the game's frame while the draw lasts

local function pionierVisual()
    local visual = package.loaded["includes/pionierVisual"]
    return type(visual) == "table" and type(visual.frames) == "table" and visual or nil
end

-- the uniform of the army they came with (G.regimentLook: British, Canadian, 2nd Armored), or nil: one alive, else one lying dead
local function pionierKit()
    for _, d in ipairs(type(player) == "table" and player.deployedTroops or {}) do
        if d.pionier == 1 and d.faction == "axis" and d.gsArmy and d.modularVariant then return d.modularVariant end
    end
    for _, d in ipairs(type(player) == "table" and player.deco or {}) do
        if d.pionier == 1 and d.name == "axis_dead" and d.modularVariant then return d.modularVariant end
    end
end

local function dressPioniers()
    local visual = pionierVisual()
    if not visual then return end
    pionierFrames = {}
    local ms = rawget(_G, "modularSoldiers")
    local kit = ms and ms.frame and ms.decoFrame and pionierKit()
    for state, frame in pairs(visual.frames) do
        local source = plan["axis_" .. tostring(state)]
        local picture = source and saved[source]
        if kit then
            local own = state == "dead" and ms.decoFrame({ name = "axis_dead", modularVariant = kit })
                or state ~= "dead" and ms.frame({ tag = "axis", faction = "axis", state = state, modularVariant = kit, health = 100 })
            picture = isPicture(own) and own or picture
        end
        if isPicture(picture) then
            pionierFrames[state] = frame
            visual.frames[state] = picture
        end
    end
end

local function undressPioniers()
    local visual = pionierVisual()
    if visual and pionierFrames then
        for state, frame in pairs(pionierFrames) do visual.frames[state] = frame end
    end
    pionierFrames = nil
end

local function swapIn()
    -- 1. pictures
    if not plan then buildPlan() end
    for _, name in ipairs(names) do saved[name] = rawget(_G, name) end
    for target, source in pairs(plan) do
        if saved[source] then _G[target] = saved[source] end
    end
    dressPioniers()
    swapCrates()
    -- 2. your specialists and groups, and your AT men's Panzerschreck
    dressSpecialists()
    dressPioneers()
    armPanzerschreck()
    carryGrenades()
    engineerPacks()
    dressCrowd() -- (after the bazooka men's states are set: theirs are made too)
    dressStrangers()
    dressBodies()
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
    undressPioniers()
    undressPioneers()
    disarm()
    undressBodies()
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
-- switch, script_side.lua), and in a German campaign (script_campaign.lua); a US career or
-- campaign is the game as it is. The scripts that change Classic's rules, not only what is
-- seen and heard, ask for player.gameType == 1 too.
function G.active()
    if type(player) ~= "table" then return false end
    if player.gameType == 1 then return player.gsSide == "german" end
    return player.gsCampaign == "german" and player.gameType == 0 and not player.mazocore
end

-- The mod's own TP prices, booked as the game's buttons book theirs (1.0: BattleRecords keeps
-- each battle's spending, and a Trench career's totals stay apart).
function G.spendTP(n)
    local records = rawget(_G, "BattleRecords")
    local tp = tonumber(player.tp) or 0
    player.tp = records and records.spend and records.spend(player, n) or tp - n
    player.sessionTPSpent = (tonumber(player.sessionTPSpent) or 0) + n
    local total = tonumber(player.tpSpentTotal) or 0
    player.tpSpentTotal = records and records.addCareer and records.addCareer(player, total, n) or total + n
end

-- Run fn while BattleRecords books `cheaper` TP less of any spend it sees: a button the game
-- prices higher than ours (the gun menu, the paradrop) is lent the difference, and the records
-- should hold what was paid.
function G.atRecordedPrice(cheaper, fn, ...)
    local records = rawget(_G, "BattleRecords")
    local spend = records and records.spend
    if not spend or cheaper <= 0 then return fn(...) end
    records.spend = function(p, amount)
        if amount < cheaper then return spend(p, amount) end
        spend(p, amount - cheaper)
        return p.tp - amount
    end
    local results = { pcall(fn, ...) }
    records.spend = spend
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- The thrown grenade: the game's throwFrag sends a round US grenade ("frag") for the allied side
-- and a stick grenade ("fragVc") for the other (urb_engine.lua ~13697). Here it is the other way
-- round: your men throw stick grenades, the Americans round ones. (Both blow up the same way:
-- particlesSystem.lua ~6949 knows both.) Each with the middle the game gives that picture
-- (particlesSystem.lua ~5808, ~6497).
G.GRENADE_LOOKS = { frag = { "fragVc", 6, 18 }, fragVc = { "frag", 20, 20 } }
local vanillaThrowFrag = throwFrag
if type(vanillaThrowFrag) == "function" then
    function throwFrag(...)
        local list = type(player) == "table" and player.particles
        local before = type(list) == "table" and #list or 0
        local results = { vanillaThrowFrag(...) }
        if G.active() and type(list) == "table" and list == player.particles then
            for i = before + 1, #list do
                local p = list[i]
                local swap = type(p) == "table" and G.GRENADE_LOOKS[p.sprite]
                if swap then p.sprite, p.xoffset, p.yoffset = swap[1], swap[2], swap[3] end
            end
        end
        return unpack(results)
    end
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
