-- =========================================================
-- GERMAN SIDE: VOICES (step 7 of plans/steps.md)
-- In Classic your men speak German and the attackers English. The game plays a
-- voice line as _G[bank .. randNbr(n)] (bank = "idle", "firing", "germ"...,
-- loaded in main.lua ~2845-3899), so while germanSide.active() each bank your
-- side uses is filled with the German lines of the same kind, and each bank the
-- German AI uses with the American ones. A bank is refilled index by index,
-- wrapping around when the other side has fewer lines (US idle has 20, German
-- idle 21; US firing 71, German 34...). Lines with no German counterpart
-- (speeches, jokes, debriefs) are silent. Everything is put back when you leave
-- Classic. The game has far fewer German lines than American ones, so your
-- squad repeats itself more: that is the game's recordings, not a bug.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

-- your side: the US bank -> the German bank that replaces it (false = silent)
local GENERIC = "germ" -- German battle shouts, for call-outs with no closer match
local OWN = {
    idle = "germIdle", lone = "germIdle", sargeIdle = "germIdle",
    firing = "germFiring",
    reloading = "germReload", tacReloadOrder = "germReload",
    pinned = "germPinned",
    jam = "germJam",
    alliedHurt = "axisHurt", alliedBurning = "axisHurt",
    bleeding = "germBleed",
    manDown = "germCasualty",
    swing = "axisSwing",
    panic = "germBack", lineRetreat = "germBack",
    -- call-outs, orders and confirmations: German shouts
    contact = GENERIC, mgWarn = GENERIC, hmgWarn = GENERIC, tankWarn = GENERIC, tigerWarn = GENERIC,
    flakPanzerWarn = GENERIC, htWarn = GENERIC, bikeWarn = GENERIC, warnTruck = GENERIC, kubelWarn = GENERIC,
    planeWarn = GENERIC, faustWarn = GENERIC, flameWarn = GENERIC, jagerWarn = GENERIC, sniper = GENERIC,
    inc = GENERIC, ambush = GENERIC, ambushDetected = GENERIC, enemyFJ = GENERIC, enemySS = GENERIC,
    enemyJager = GENERIC, enemyHedge = GENERIC, enemyDitch = GENERIC, enemyHouse = GENERIC, enemyTrench = GENERIC,
    enemySandBag = GENERIC, brandSpot = GENERIC, kill = GENERIC, hthKill = GENERIC, headShotTalk = GENERIC,
    tankKill = GENERIC, enemyBurn = GENERIC, letThemBurn = GENERIC, rally = GENERIC, taunt = GENERIC,
    letsGo = GENERIC, dontStop = GENERIC, rdy = GENERIC, groupRdy = GENERIC, rog = GENERIC, dismissed = GENERIC,
    lineMove = GENERIC, lineStop = GENERIC, neg = GENERIC, fragReady = GENERIC, smokeTalk = GENERIC, spam = GENERIC,
    mineDetected = GENERIC, mineTalk = GENERIC, wire_ = GENERIC, targetMarked = GENERIC, barrage = GENERIC,
    artyCall = GENERIC, airStrike = GENERIC, counterBatteryCall = GENERIC, comeBack = GENERIC, tankMoving = GENERIC,
    sargeUnpin = GENERIC, sargeHth = GENERIC, armorNotification = GENERIC,
    deploy_commando = GENERIC, deploy_engy = GENERIC, deploy_medic = GENERIC, deploy_mg = GENERIC,
    deploy_officer = GENERIC, deploy_rifleman = GENERIC, deploy_scout = GENERIC, deploy_siggy = GENERIC,
    deploy_sniper = GENERIC,
    bipodTalk = GENERIC, overWatchTalk = GENERIC, fortifyTalk = GENERIC, firstAidTalk = GENERIC,
    intensiveTalk = GENERIC, morphineTalk = GENERIC, tntTalk = GENERIC, bazookaTalk = GENERIC,
    incendiaryTalk = GENERIC, mortarTalk = GENERIC, apTalk = GENERIC, flamerTalk = GENERIC, hawkEyeTalk = GENERIC,
    medicHeal = GENERIC, placingBangalore = GENERIC, sapperBuild = GENERIC, trenchBuild = GENERIC,
    trenchBuildTension = GENERIC, barrBuild = GENERIC, barrBuildTension = GENERIC, mineDisarmed = GENERIC,
    rangerUp = GENERIC, grab = GENERIC, loot = GENERIC,
    -- the Frenchies' own lines: here they are your Volkssturm (the owner heard them out of the ability's car, 2026-12-28)
    frenchDismount = GENERIC, frenchNoDismount = GENERIC, frenchRdy = GENERIC, frenchFiring = "germFiring",
    -- talk with no German counterpart: silent
    sargeFun = false, sargeBabysit = false, sargeSmoking = false, sargeSmoke = false, promotion = false,
    vetSaveVoice = false, badKarma = false, crateJoke = false, crateSpawn = false, supply = false, supplyGuy = false,
    jeepLeaving = false, tankLeaving = false, tankLeave = false, halfway = false,
    debriefGood = false, debriefAvg = false, debriefBad = false,
    introSpeech_kRats = false, introSpeech_brand = false, introSpeech_cold = false,
}
-- single lines (no number): the US name -> { German bank, index } or false
local OWN_SINGLE = {
    reloadingz = { "germReload", 1 }, alliedHurt1 = { "axisHurt", 1 }, breaking = { "germBack", 1 },
    fragWarn = { GENERIC, 1 }, headShotKill = { GENERIC, 2 }, backBlastHit = { GENERIC, 3 },
    warnMortar = { GENERIC, 4 }, enemyTree = { GENERIC, 5 },
    introSpeech_upHill = false, introSpeech_default = false, introSpeech_mines = false, bestOfUs = false,
    bestOfUsTension = false, newGuy = false, newGuyTension = false, ddaySpeech = false, lastChance = false,
    jeepNotification = false, halfWay1Cas = false, halfWay2Cas = false, halfWay3Cas = false,
}
-- the enemy: the German bank -> the US bank that replaces it
local ENEMY = {
    germ = "firing", germIdle = "idle", germFiring = "firing", germCasualty = "manDown", germPinned = "pinned",
    germReload = "reloading", germJam = "jam", axisHurt = "alliedHurt", germBleed = "bleeding",
    germBack = "lineRetreat", germTrapDoor = "ambush", axisSwing = "swing",
}

-- step 11: the planes' sounds follow the planes (script_planes.lua): sound global ->
-- the global whose sound it plays. Your P-47 is a Stuka (its siren as it comes in),
-- your strafing fighter a German one, your P-38 an Me 262, your C-47 a Ju 52, and the
-- other way round; the German radio call for an air strike is one of your US radio
-- operator's air-strike lines.
local PLANE_SOUNDS = {
    p47IncomingSound = "stukaSound", stukaSound = "p47IncomingSound",
    alliedPlane1 = "axisPlane", alliedPlane2 = "axisPlane", axisPlane = "alliedPlane1",
    p38Flyby = "me262FlyBySound", me262FlyBySound = "p38Flyby",
    alliedCargoSound = "junkerSound", junkerSound = "alliedCargoSound",
    germanAirCalled = "airStrike1",
    -- the saves (script_names.lua swaps their texts): your veterans' save is the Iron
    -- Cross's, the enemy bearers' the veterans'
    vetSave = "ironCrossSave", ironCrossSave = "vetSave",
}

-- Co-op (the mnb_coop mod) tells a teammate which sound the host played by the name of the
-- global the game loaded it into. A sound made here has no such name, so it gets one of its
-- own, the same on every machine with this mod (script_coop.lua). Teammates never swap voices:
-- the game's own sounds then play under their own names on their window, as the host heard.
local function coopName(src, name)
    if src then
        _G[name] = src
        if G.nameSourceForCoop then G.nameSourceForCoop(src, name) end
    end
    return src
end

local silent -- one empty sound, cloned and played like any line
local function silence()
    if not silent then
        local ok, src = pcall(function()
            return love.audio.newSource(love.sound.newSoundData(1, 22050, 16, 1), "static")
        end)
        silent = ok and coopName(src, "gsSilence") or nil
    end
    return silent
end

-- a bank's lines, as loaded: name1, name2... up to the first gap
local function lines(bank)
    local out = {}
    while rawget(_G, bank .. (#out + 1)) ~= nil do out[#out + 1] = rawget(_G, bank .. (#out + 1)) end
    return out
end

-- ---------------------------------------------------------------- lines of our own
-- Some banks get lines closer than the German battle shouts above, from two places:
-- 1. The game's German actor: takes the game ships in sounds/vo/axis but never plays
--    (found 2026-11-27), loaded from the game at runtime (nothing shipped). A file of
--    several takes ("..._3_versions") is cut at its pauses.
-- 2. The owner's own recordings, sounds/<bank>_de_<n>.wav in this mod, picked up by
--    name alone. Kept (2026-11-27): rally_de_1 "Steht auf, Männer! Das ist kein
--    Kinderspiel!"; his other takes were moved out of the mod at his wish
--    (<workspace>/bin/archive/voice-takes/germanSide-2026-11-27).
-- Each slot of a bank plays one of them at its own pitch, so a few lines sound like
-- several men.
G.ACTOR_LINES = {
    -- an order taken: Jawohl! x3, Verstanden! x3, Wir rücken aus!, Ausrücken!, Deckt mich! Ich rücke vor!
    rog = { "Roger_that_Javol_3_versions", "Roger2_verstanden", "Got_it", "understood_under_fire_",
        "we_move_out (1)", "move_out", "taking_a_bound_cover_me (1)" },
    -- a soldier picked: Feuer bereit!, Jawohl!, Verstanden!
    rdy = { "unhappy_Locked_and_Loaded", "Roger_that_Javol_3_versions", "Got_it" },
    -- a group picked: Na schön! Auf geht's!, Na los Jungs... lasst uns ausrücken!, Wir rücken aus!
    groupRdy = { "Alright_lets_go", "boys_you_herad_him_lest_move_out", "we_move_out (1)" },
    -- "press on with the offensive": Ausrücken! / Vorwärts!, Auf geht's!, ausrücken!, Ausrücken!
    letsGo = { "Mooooooving_3versions", "Alright_lets_go", "boys_you_herad_him_lest_move_out", "move_out" },
    -- the officer's Rally: Los, Jungs! Entweder sie oder wir!, Die sind nur zu sechst, das kriegen
    -- wir hin!, Wir müssen ihren Vormarsch stoppen! (with the owner's rally_de_1)
    rally = { "go_boys_its_either_them_or_us_now", "they_are_only_6_we_can_do_it", "we_need_to_stop_their_advance" },
    -- throwing smoke: Achtung! Rauchsignal!
    smokeTalk = { "attention_SMOKE_signal_" },
}

-- Cut a file of several takes at its pauses (0.3 s or more below 8% of its peak).
function G.splitTakes(sd)
    local rate, channels, count = sd:getSampleRate(), sd:getChannelCount(), sd:getSampleCount()
    local function sample(i) return channels > 1 and sd:getSample(i, 1) or sd:getSample(i) end
    local win = math.max(1, math.floor(rate * 0.01))
    local loud, peak = {}, 0
    local windows = math.floor(count / win)
    for w = 0, windows - 1 do
        local m = 0
        for i = w * win, w * win + win - 1, 4 do
            local s = math.abs(sample(i))
            if s > m then m = s end
        end
        loud[w] = m
        if m > peak then peak = m end
    end
    local spans, start, quiet = {}, nil, 0
    for w = 0, windows - 1 do
        if loud[w] >= peak * 0.08 then
            if not start then start = w end
            quiet = 0
        elseif start then
            quiet = quiet + 1
            if quiet >= 30 then spans[#spans + 1] = { start, w - quiet }; start, quiet = nil, 0 end
        end
    end
    if start then spans[#spans + 1] = { start, windows - 1 - quiet } end
    local takes = {}
    for _, s in ipairs(spans) do
        if s[2] - s[1] >= 15 then
            local from = math.max(0, (s[1] - 5) * win)
            local to = math.min(count - 1, (s[2] + 10) * win)
            local take = love.sound.newSoundData(to - from + 1, rate, sd:getBitDepth(), channels)
            for i = from, to do
                if channels > 1 then
                    for c = 1, channels do take:setSample(i - from, c, sd:getSample(i, c)) end
                else
                    take:setSample(i - from, sd:getSample(i))
                end
            end
            takes[#takes + 1] = take
        end
    end
    return #takes > 1 and takes or { sd }
end

-- one of the game's files as SoundData (G.GAME_SOURCE: a folder to read from instead,
-- for the tools that run outside the game)
local function gameSound(rel)
    if G.GAME_SOURCE then
        local f = io.open(G.GAME_SOURCE .. "/" .. rel, "rb")
        if not f then return nil end
        local bytes = f:read("*a")
        f:close()
        local ok, sd = pcall(love.sound.newSoundData, love.filesystem.newFileData(bytes, rel:match("[^/]+$")))
        return ok and sd or nil
    end
    local ok, sd = pcall(love.sound.newSoundData, rel)
    return ok and sd or nil
end

local actorTakes = {} -- file -> its takes (false: missing)
local function actorLines(bank)
    local out = {}
    for _, file in ipairs(G.ACTOR_LINES[bank] or {}) do
        if actorTakes[file] == nil then
            local sd = gameSound("sounds/vo/axis/" .. file .. ".wav")
            local ok, takes = false, nil
            -- only the files of several takes: a sentence's own pauses must not cut it
            if sd and file:find("versions") then ok, takes = pcall(G.splitTakes, sd) end
            actorTakes[file] = ok and takes or (sd and { sd }) or false
        end
        for _, take in ipairs(actorTakes[file] or {}) do out[#out + 1] = take end
    end
    return out
end

-- A file from Mods/<mod folder>/<rel>, looked for where the Modular Soldiers engine looks.
-- The mod.json id is german-side (before publishing, 2026-12-13, it was germanSide, so an
-- old copy's folder may still carry that name).
local MOD_FOLDERS = { "german-side", "germanSide" }
local function readModFile(rel)
    local fs = love.filesystem
    local places = {}
    if fs.getSourceBaseDirectory then places[#places + 1] = fs.getSourceBaseDirectory() .. "/Mods/" end
    if fs.getSaveDirectory then places[#places + 1] = fs.getSaveDirectory() .. "/Mods/" end
    places[#places + 1] = "Mods/"
    for _, base in ipairs(places) do
        for _, folder in ipairs(MOD_FOLDERS) do
            local f = io.open(base .. folder .. "/" .. rel, "rb")
            if f then
                local bytes = f:read("*a")
                f:close()
                if bytes and #bytes > 0 then return fs.newFileData(bytes, rel:match("[^/\\]+$") or rel) end
            end
        end
    end
    if modLibrary and modLibrary.readModFile then return modLibrary.readModFile("german-side", rel, true) end
end
G.readModFile = readModFile -- (script_conditions.lua: the pictures)

G.OWN_LINE_PITCHES = { 1.0, 0.94, 1.05, 0.97, 1.08, 0.91, 1.02, 0.96, 1.06, 0.99, 1.03, 0.95, 1.07, 0.93, 1.01 }
local recorded = {} -- bank -> list of SoundData (false: none)
local function recordings(bank)
    if recorded[bank] == nil then
        local datas = love.sound and actorLines(bank) or {}
        for i = 1, 20 do
            local fd = readModFile("sounds/" .. bank .. "_de_" .. i .. ".wav")
            if not fd then break end
            local ok, data = pcall(love.sound.newSoundData, fd)
            if ok and data then datas[#datas + 1] = data end
        end
        recorded[bank] = #datas > 0 and datas or false
    end
    return recorded[bank] or nil
end

-- n Sources for a bank's n slots, cycling through its recordings, each at its own pitch
function G.ownLines(bank, n)
    local datas = recordings(bank)
    if not datas then return nil end
    local out = {}
    for i = 1, n do
        local ok, src = pcall(love.audio.newSource, datas[(i - 1) % #datas + 1], "static")
        if ok and src then
            src:setPitch(G.OWN_LINE_PITCHES[(i - 1) % #G.OWN_LINE_PITCHES + 1])
            out[#out + 1] = coopName(src, "gsVoice_" .. bank .. "_" .. i)
        end
    end
    return #out > 0 and out or nil
end

-- A teammate's window in a co-op battle (script_coop.lua; its own update doesn't run): the
-- named sounds above exist there too, so the host's can be played under the same names.
-- Made once; nothing is swapped.
local coopVoicesMade = false
function G.coopVoiceGlobals()
    if coopVoicesMade then return end
    coopVoicesMade = true
    silence()
    for us in pairs(OWN) do
        local n = #lines(us)
        if n > 0 then G.ownLines(us, n) end
    end
end

local saved = nil -- global name -> the game's own sound, while swapped

-- germanEnemies: the ones shooting at you are Germans too (script_warAlliance.lua), and keep the game's voices
local function swapIn(germanEnemies)
    saved = {}
    local function keep(name)
        if saved[name] == nil then saved[name] = rawget(_G, name) or false end
    end
    -- read every bank before changing any (both directions use the game's own lines)
    local banks = {}
    local function bank(name)
        if not banks[name] then banks[name] = lines(name) end
        return banks[name]
    end
    for us, de in pairs(OWN) do bank(us); if de then bank(de) end end
    for de, us in pairs(ENEMY) do bank(de); bank(us) end
    for _, spec in pairs(OWN_SINGLE) do if spec then bank(spec[1]) end end
    local planeSounds = {} -- the game's own plane sounds, read before anything changes
    for name, from in pairs(PLANE_SOUNDS) do
        planeSounds[name] = rawget(_G, name)
        planeSounds[from] = rawget(_G, from)
    end

    local function fill(target, source)
        local list = banks[target]
        for i = 1, #list do
            local name = target .. i
            local pick = source and #source > 0 and source[(i - 1) % #source + 1] or silence()
            if pick then keep(name); _G[name] = pick end
        end
    end
    for us, de in pairs(OWN) do fill(us, de and banks[de] or nil) end
    -- the owner's recordings, over whatever the lines above put in those banks
    for us in pairs(OWN) do
        local mine = banks[us] and #banks[us] > 0 and G.ownLines(us, #banks[us])
        if mine then fill(us, mine) end
    end
    if not germanEnemies then
        for de, us in pairs(ENEMY) do fill(de, banks[us]) end
    end
    for us, spec in pairs(OWN_SINGLE) do
        if rawget(_G, us) ~= nil then
            local list = spec and banks[spec[1]]
            local pick = list and #list > 0 and list[(spec[2] - 1) % #list + 1] or silence()
            if pick then keep(us); _G[us] = pick end
        end
    end

    -- step 8: your AT man fires a Panzerschreck, the enemy's launchers sound like
    -- the US bazooka. The game plays bazookaSound1-2 for an ordinary launcher shot
    -- and shrekShot for a German who carries a Panzerschreck (ai.lua ~469).
    for name, from in pairs(PLANE_SOUNDS) do
        if planeSounds[name] ~= nil and planeSounds[from] then
            keep(name)
            _G[name] = planeSounds[from]
        end
    end

    -- An enemy Iron Cross bearer rallying his men (ai.lua ~7593, the game's German
    -- "Eisernes Kreuz!" call) shouts one of the US officer's rally lines (rally1-10, the
    -- officer's Rally skill: "This ain't some Mickey Mouse shit..."; owner, 2026-11-27),
    -- a different one each time. Read before the swap: your own officer's rally lines
    -- are German here.
    local rallies = bank("rally")
    if #rallies > 0 and rawget(_G, "ironCrossCall") ~= nil then
        keep("ironCrossCall")
        _G.ironCrossCall = { clone = function()
            local roll = rawget(_G, "randNbr") and randNbr(#rallies) or math.random(#rallies)
            return rallies[roll]:clone()
        end }
    end

    local shrek, zooks = rawget(_G, "shrekShot"), bank("bazookaSound")
    if shrek and #zooks > 0 then
        fill("bazookaSound", { shrek })
        keep("shrekShot")
        _G.shrekShot = zooks[1]
    end
end

-- the game's own sound of a global, even while the swap is on (the attackers' US voices)
function G.originalSound(name)
    if saved and saved[name] then return saved[name] end
    return rawget(_G, name)
end

local function swapOut()
    for name, sound in pairs(saved) do
        if sound then _G[name] = sound end
    end
    saved = nil
end

-- swapped while a Classic match is on, put back when it isn't
local swappedFor = nil
function G.updateVoices()
    local want = G.active and G.active()
    if want and saved and swappedFor ~= (G.germanEnemies or false) then swapOut() end
    if want and not saved then
        swappedFor = G.germanEnemies or false
        swapIn(swappedFor)
    elseif not want and saved then
        swapOut()
    end
end

local vanillaLoveUpdate = love.update
function love.update(...)
    G.updateVoices()
    if vanillaLoveUpdate then return vanillaLoveUpdate(...) end
end

return G
