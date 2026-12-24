-- =========================================================
-- germanSide: the German campaign (plans/german-campaign.md, step 1: the Wehrmacht)
-- The game's Campaign from the other side: your squad is German, the men on the map are Americans.
-- What follows the side everywhere (G.active): uniforms, names, ranks, voices, guns, vehicles,
-- planes. What stays Classic's own (its script checks player.gameType == 1): the halved numbers,
-- the reinforcement bar, the crowd, the blitzes, morale, spoils, engineers, turncoats, the radio's
-- own calls, the officer's ladder. The Wehrmacht's campaign is the game's own rules.
--
-- Two campaigns, one save. Each side has a campaign of its own (squad, day, rank, ribbons), both in
-- the game's saveMNB3.lua, the only kind of file QuarterMaster's slots and backups carry:
--   in memory  `player` is the campaign you play; the other rides in player.gsOtherCampaign.
--              The German one has player.gsCampaign = "german".
--   on disk    the American campaign is ALWAYS the save itself, the German one inside it;
--              gsCampaignSide says which was played last. So with this mod off the game opens
--              the American campaign, untouched, and carries the German one along.
-- What isn't a campaign's own goes to both (G.shareProfile): the options, and the main menu's copy
-- of the Classic numbers and ribbons (script_side.lua G.MIRROR).
-- The co-op has profiles of its own, with none of these fields: they pass through untouched.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

local SLOT = "saveMNB3.lua"
local store = rawget(_G, "ProfileStore")
local Particles = require("includes/particlePersistence")
local Settings = require("includes/gameSettings")

-- The German campaign starts here (owner's plan): mission 1 is the Americans' landing.
G.CAMPAIGN_START = 2

function G.inGermanCampaign(p)
    p = p or player
    return type(p) == "table" and p.gameType == 0 and p.gsCampaign == "german" and not p.mazocore
end

function G.campaignSide()
    return type(player) == "table" and player.gsCampaign == "german" and "german" or "us"
end

-- ---------------------------------------------------------------- what both campaigns share
local EXTRA = { "gsWantSide", "gsOneSide", "gsMirror", "lastMnb2RankTold", "brutalityWarn" }

local function copy(v, seen)
    if type(v) ~= "table" then return v end
    seen = seen or {}
    if seen[v] then return seen[v] end
    local out = {}
    seen[v] = out
    for k, x in pairs(v) do out[copy(k, seen)] = copy(x, seen) end
    return out
end

local function isClassicRibbon(r)
    return type(r) == "number" and type(isMNB2Rib) == "function" and isMNB2Rib(r)
end

function G.shareProfile(from, to)
    Settings.apply(to, from)
    for k in pairs(G.MIRROR or {}) do to[k] = copy(from[k]) end
    for _, k in ipairs(EXTRA) do to[k] = copy(from[k]) end
    local ribs = {}
    for _, r in ipairs(type(to.ribs) == "table" and to.ribs or {}) do
        if not isClassicRibbon(r) then ribs[#ribs + 1] = r end
    end
    for _, r in ipairs(type(from.ribs) == "table" and from.ribs or {}) do
        if isClassicRibbon(r) then ribs[#ribs + 1] = r end
    end
    to.ribs = ribs
end

-- ---------------------------------------------------------------- the save
local rawSave, rawLoad = store.save, store.load

-- A profile that isn't the main menu's (Classic's: the options' "reset both" writes the same table
-- to both saves) doesn't carry the campaigns' fields.
local FIELDS = { "gsCampaign", "gsOtherCampaign", "gsCampaignSide", "gsUnit", "gsWars", "gsWar" }
local function saveWithout(slot, p)
    local kept = {}
    for _, k in ipairs(FIELDS) do kept[k], p[k] = p[k], nil end
    local results = { pcall(rawSave, slot, p) }
    for _, k in ipairs(FIELDS) do p[k] = kept[k] end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- An American campaign for a German one that has lost its own: the one on disk, else a new one.
local function americanFor(p)
    if type(p.gsOtherCampaign) == "table" then return p.gsOtherCampaign end
    local us, reason = rawLoad(SLOT)
    if type(us) == "table" and us.gsCampaign ~= "german" then return us end
    if type(us) ~= "table" and reason ~= "missing" then return nil end
    local previous = player
    player = {}
    local ok, err = pcall(newProfile)
    us = player
    player = previous
    if not ok then print("[germanSide] no American campaign could be made: " .. tostring(err)) return nil end
    us.gameType, us.gameState = 0, 1
    return us
end

local function saveGerman(p)
    local valid, reason = store.validate(p, SLOT)
    if not valid then
        print("[germanSide] the German campaign was not saved: " .. tostring(reason))
        return false
    end
    local us = americanFor(p)
    if not us then return false end
    p.gsOtherCampaign = nil
    local ok, snapshot = pcall(Particles.snapshot, p) -- (what ProfileStore.save does to the save itself)
    p.gsOtherCampaign = us
    if not ok then
        print("[germanSide] the German campaign was not saved: " .. tostring(snapshot))
        return false
    end
    snapshot.saveSlot, snapshot.saveSchemaVersion = SLOT, store.schema
    G.shareProfile(p, us)
    us.gsOtherCampaign, us.gsCampaignSide = snapshot, "german"
    local results = { pcall(rawSave, SLOT, us) }
    us.gsOtherCampaign, us.gsCampaignSide = nil, nil
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- The co-op's profiles are whole saves of their own, a side each (mnb_coop: coop_campaign.lua, THE SIDE OF
-- THE WAR): nothing rides in them.
local function coopOpen() return G.coopProfileOpen and G.coopProfileOpen() end

function store.save(slot, p, ...)
    if type(p) ~= "table" or p.mazocore or coopOpen() then return rawSave(slot, p, ...) end
    if slot ~= SLOT then
        if p.gsCampaign or p.gsOtherCampaign or p.gsCampaignSide then return saveWithout(slot, p) end
        return rawSave(slot, p, ...)
    end
    if p.gsCampaign == "german" then return saveGerman(p) end
    p.gsCampaignSide = nil
    return rawSave(slot, p, ...)
end

-- A campaign that rode inside the save: its particles unpacked, upgraded and checked as the
-- game's ProfileStore does for the save itself. nil and the reason if it can't be used.
local function unpacked(p)
    local ok, err = pcall(Particles.restore, p)
    if not ok then return nil, err end
    if G.upgraded then G.upgraded(p) end
    local valid, reason = store.validate(p, SLOT)
    if not valid then return nil, reason end
    return p
end
G.unpackedCampaign = unpacked -- (script_war.lua: another unit's war)

function store.load(slot, ...)
    local results = { rawLoad(slot, ...) }
    local top = results[1]
    if slot ~= SLOT or type(top) ~= "table" or coopOpen() then return unpack(results) end
    local other = type(top.gsOtherCampaign) == "table" and top.gsOtherCampaign or nil
    -- a German campaign written as it was in memory (the co-op writes the real profile itself when
    -- the game is closed from it): it is the one played, and it carries the American one
    if top.gsCampaign == "german" or top.gsCampaignSide ~= "german" or not other then return unpack(results) end
    local german, reason = unpacked(other)
    top.gsCampaignSide = nil
    if not german then
        -- the American campaign opens; the other stays in it as it is
        print("[germanSide] the German campaign could not be opened, it is kept in the save: " .. tostring(reason))
        return unpack(results)
    end
    top.gsOtherCampaign = nil
    G.shareProfile(top, german)
    german.gsCampaign, german.gsOtherCampaign = "german", top
    results[1] = german
    return unpack(results)
end

-- ---------------------------------------------------------------- the start of the war
-- Mission 1 is the landing at Omaha, boats and all: a German campaign begins the day after. The
-- game starts every war at 1 (a new profile, a reset, a war won or lost), so it is moved on.
-- (The fields: as the game leaves them after the landing, drawFiles.lua ~2100; the field itself is
-- made fresh by the briefing's GO, bcChecks.lua menu_goButton, since ui_mapReset is 1.)
function G.skipLanding(p)
    if not G.inGermanCampaign(p) or (tonumber(p.gainz) or 1) >= G.CAMPAIGN_START then return false end
    local previous = player
    player = p
    local ok, err = pcall(function()
        clearNPCs()
        soldierBcResetAll()
        bcReset() -- (the conditions rolled stay, p.bc; GO puts their effects on)
    end)
    player = previous
    if not ok then print("[germanSide] the first field could not be cleared: " .. tostring(err)) end
    p.gainz, p.dayz = G.CAMPAIGN_START, G.CAMPAIGN_START
    p.landed, p.beaching, p.beachFade, p.boatSpeed, p.bgx = 1, 1, -12, 1, 0
    p.ui_gameStarted, p.ui_mapReset, p.ui_tries = 0, 1, 0
    p.endLine, p.flanking, p.currentCasualty, p.keyboardBypass = 12600, 0, 0, 0
    return true
end

local vanillaNewProfile = newProfile
function newProfile(...)
    local results = { vanillaNewProfile(...) }
    if type(player) == "table" and player.gsCampaign == "german" then
        player.gsWar = nil -- (script_war.lua: a reset begins this unit's war again)
        G.skipLanding(player)
    end
    return unpack(results)
end

local vanillaCampaignButton = menu_campaignButton
function menu_campaignButton(...)
    if type(player) == "table" and player.ui_gameStarted ~= 1 then G.skipLanding(player) end
    return vanillaCampaignButton(...)
end

-- A side never played: a new campaign, made as ProfileStore.loadOrNew makes one.
-- `unit`: whose war it is (script_war.lua), nil = the Wehrmacht's.
local function newGerman(unit)
    local previous = player
    player = { gsCampaign = "german", gameType = 0, gsUnit = unit }
    local ok, err = pcall(function()
        newProfile()
        player.bloop = 0
        if store.upgrade then store.upgrade(player) end
    end)
    local p = player
    player = previous
    if not ok then return nil, err end
    p.gameType, p.gameState = 0, 1
    return p
end
G.newGerman = newGerman

-- ---------------------------------------------------------------- choosing
-- Only on the main menu, with your own profile in (not the co-op's). A battle left half way stays
-- in its campaign and waits there. False if it could not be done: nothing has changed then.
function G.canChooseCampaign()
    return type(player) == "table" and player.gameType == 0 and player.gameState ~= 0 and menuPage == 1
        and not player.mazocore and not (G.coopProfileOpen and G.coopProfileOpen())
end

function G.chooseCampaign(side)
    if (side ~= "us" and side ~= "german") or not G.canChooseCampaign() then return false end
    if G.campaignSide() == side then return true end
    local from = player
    local to, err = from.gsOtherCampaign, nil
    if type(to) == "table" then
        to, err = unpacked(to)
    elseif side == "german" then
        to, err = newGerman()
    else
        to = americanFor(from)
    end
    if not to then
        print("[germanSide] the other campaign could not be opened: " .. tostring(err))
        return false
    end
    to.gameType, to.gameState = 0, 1 -- (a battle left half way waits behind the Campaign button)
    G.shareProfile(from, to)
    from.gsOtherCampaign = nil
    to.gsOtherCampaign = from
    to.gsCampaign = side == "german" and "german" or nil
    player = to
    if not store.save(SLOT, player) then
        to.gsOtherCampaign = nil
        from.gsOtherCampaign = to
        player = from
        return false
    end
    mnb3Tomnb2_maxWave = player.maxWave
    buttons = {}
    return true
end

-- The side is picked on the Campaign page (script_warPages.lua) and remembered in the save alone. Until
-- 0.23.0 it was an option of QuarterMaster's, which puts a profile's settings back at every launch: a
-- profile set to the U.S. Army hid the German squad of a save played on another one.

-- ---------------------------------------------------------------- texts
-- The campaign's own texts, German while a German campaign is the profile in
G.CAMPAIGN_TEXTS = {
    officer_skillText_3 = "Armor Support, Request a Panzer IV to support the squad for 3 min.",
    specTxt_ = "Recruit newly arrived from the replacement battalion, still armed with an old Gewehr 98. Though trained, he lacks the experience of seasoned troops which will make his actions more clumsy and less deliberate. Expose him to danger gradually, in order to set him up for success and help him gain experience.",
}

local savedTexts = nil
function G.updateCampaignTexts()
    local want = G.inGermanCampaign()
    if want and not savedTexts then
        savedTexts = {}
        -- every face the game draws itself (the battle's bar, the report) is on this picture: the grey German
        -- shirt for the green American one
        G.CAMPAIGN_TEXTS.faceBase = rawget(_G, "faceBase2")
        if G.campaignPictures then G.campaignPictures() end -- (script_warHonours.lua)
        for name, text in pairs(G.CAMPAIGN_TEXTS) do
            savedTexts[name] = rawget(_G, name) or false
            _G[name] = text
        end
    elseif not want and savedTexts then
        for name, text in pairs(savedTexts) do _G[name] = text or nil end
        savedTexts = nil
    end
end

local vanillaLoveUpdate = love.update
function love.update(...)
    if G.canChooseCampaign() then
        -- a war just won or lost starts again at 1
        if player.ui_gameStarted ~= 1 then G.skipLanding(player) end
    end
    G.updateCampaignTexts()
    return vanillaLoveUpdate(...)
end

return G
