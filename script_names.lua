-- =========================================================
-- GERMAN SIDE: NAMES AND RANKS (step 6 of plans/steps.md)
-- In Classic (germanSide.active()):
--   * new soldiers of your side get German surnames: the game names them with
--     batiseur() (riflemen and the rest, createAlliedSoldier), firstNamer()
--     (grunts) and batiseurAirborne() (paras), each wrapped here;
--   * the hover card of an enemy shows an American unit name instead of the
--     game's fixed German label ("Wehrmacht soldier" -> "US Army rifleman"),
--     only while the card is drawn (nonoSquare): the soldier's own .name is
--     left alone, since game code and other mods read it;
--   * rank texts are German: the promotion buttons' tooltips (rankText_1-3)
--     and soldierRankTell (memorial, mission-end quotes);
--   * the enemy officers' ranks are American (germRankTell);
--   * the announcements of the attackers' waves and blitzes name American units.
-- The rank chevrons on the card are pictures (rank_0-7) and stay the game's
-- for now. Soldiers named before the mod was on keep their names.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

local function active()
    return G.active and G.active()
end

-- Common German surnames (no famous generals: the game's germNamer has those,
-- for the enemy commander).
local SURNAMES = { "Müller", "Schmidt", "Schneider", "Fischer", "Weber", "Meyer", "Wagner", "Becker", "Schulz",
    "Hoffmann", "Schäfer", "Koch", "Bauer", "Richter", "Klein", "Wolf", "Schröder", "Neumann", "Schwarz",
    "Zimmermann", "Braun", "Krüger", "Hofmann", "Hartmann", "Lange", "Schmitt", "Werner", "Schmitz", "Krause",
    "Meier", "Lehmann", "Schmid", "Schulze", "Maier", "Köhler", "Herrmann", "König", "Walter", "Mayer", "Huber",
    "Kaiser", "Fuchs", "Peters", "Lang", "Scholz", "Möller", "Weiß", "Jung", "Hahn", "Schubert", "Vogel",
    "Friedrich", "Keller", "Günther", "Frank", "Berger", "Winkler", "Roth", "Beck", "Lorenz", "Baumann", "Franke",
    "Albrecht", "Schuster", "Simon", "Ludwig", "Böhm", "Winter", "Kraus", "Martin", "Schumacher", "Krämer", "Vogt",
    "Stein", "Jäger", "Otto", "Sommer", "Groß", "Seidel", "Heinrich", "Brandt", "Haas", "Schreiber", "Graf",
    "Schulte", "Dietrich", "Ziegler", "Kuhn", "Kühn", "Pohl", "Engel", "Horn", "Busch", "Bergmann", "Thomas",
    "Voigt", "Sauer", "Arnold", "Wolff", "Pfeiffer", "Ernst", "Lindner", "Hübner", "Kramer", "Franz", "Jansen",
    "Brinkmann", "Seifert", "Hesse", "Lenz", "Ebert", "Dietz", "Kröger", "Thiel", "Wendt", "Hauser", "Rieger",
    "Kessler", "Brenner", "Eckert", "Lutz", "Mohr", "Unger", "Ritter", "Gerber", "Holz", "Stolz", "Wirth" }

local INITIALS = "ABCDEFGHIJKLMNOPRSTUVWZ"

local function surname()
    return SURNAMES[randNbr(#SURNAMES)]
end

local function initialAndSurname()
    local i = randNbr(#INITIALS)
    return INITIALS:sub(i, i) .. ". " .. surname()
end

-- the game's own formats: batiseur gives a surname, the other two "X. Surname"
local vanillaBatiseur = batiseur
function batiseur(...)
    if active() then return surname() end
    return vanillaBatiseur(...)
end

local vanillaFirstNamer = firstNamer
function firstNamer(...)
    if active() then return initialAndSurname() end
    return vanillaFirstNamer(...)
end

local vanillaBatiseurAirborne = batiseurAirborne
function batiseurAirborne(...)
    if active() then return initialAndSurname() end
    return vanillaBatiseurAirborne(...)
end

-- the Frenchies (drawn as Volkssturm here) get German names too
local vanillaFrenchNamer = frenchNamer
function frenchNamer(...)
    if active() then return initialAndSurname() end
    return vanillaFrenchNamer(...)
end

-- ---------------------------------------------------------------- the enemy's names
-- the game's fixed German labels (ai.lua, mnb2.lua, bcChecks.lua) -> the American unit
-- shown in their place; any other name (a unit mod's) shows as it is for now
G.ENEMY_NAMES = {
    ["Wehrmacht soldier"] = "US Army rifleman",
    ["German Officer"] = "US Army officer",
    ["SS soldier"] = "Ranger",
    ["Fallschirmjager soldier"] = "Paratrooper",
    ["Luftwaffe Soldier"] = "Air Corps soldier",
    ["Feldgendarmerie soldier"] = "Military Policeman",
    ["Feldgendarmerie Soldier"] = "Military Policeman",
    ["VolksSturm soldier"] = "French partisan", -- they wear the Frenchies' look (script_costume.lua)
    ["Volks Grenadier soldier"] = "Replacement rifleman",
    ["VolksGrenadier soldier"] = "Replacement rifleman",
    ["Brandenburg Soldier"] = "OSS agent",
}

-- your side's fixed names: Sarge, the legend, as a German NCO (drawn in the Jäger smock, step 8)
G.OWN_NAMES = {
    Sarge = "Feldwebel",
}

-- The card also draws a face on faceBase (a green US shirt); your Germans get
-- faceBase2, the game's grey-shirt base (its German commander portrait, drawFiles.lua ~5097).
-- Your SS (owner, 2026-12-18: "completely dehumanize the SS soldiers, because the player won't be
-- able to see their faces or names. They had call signs"): GPT's faceless card (script_ssCard.lua:
-- the camouflage smock and helmet, or the officer's black uniform and cap, the face in shadow)
-- made once onto faceBase2 and drawn as the card's base with no face layers; and a call sign for
-- a name, from the man's id (the same on every co-op window).
G.SS_CALL_WORDS = { "Wolf", "Falke", "Adler", "Luchs", "Keiler", "Dachs", "Habicht", "Marder", "Uhu", "Rabe" }
G.SS_CARD_VARIANTS = { [1] = true, [2] = true } -- the SS man and the SS officer (3, a Wehrmacht officer: not used)

function G.ssCallSign(d)
    local id = math.floor(math.abs(tonumber(d.id) or 0))
    local words = G.SS_CALL_WORDS
    return words[id % #words + 1] .. " " .. (math.floor(id / 10) % 3 + 1) .. "-" .. (math.floor(id / 30) % 9 + 1)
end

local blank, ssCards = nil, {}
local FACE_PARTS = { "eyes", "nose", "hair", "mouth" }

-- the finished card for a variant: faceBase2 with the overlay drawn at 4x and halved twice
local function ssCard(variant)
    if ssCards[variant] ~= nil then return ssCards[variant] or nil end
    local ok, made = pcall(function()
        local lg, base = love.graphics, rawget(_G, "faceBase2")
        if not (G.SS_CARD and type(base) == "userdata") then return false end
        local w, h = base:getDimensions()
        local big, half, top = lg.newCanvas(w * 4, h * 4), lg.newCanvas(w * 2, h * 2), lg.newCanvas(w, h)
        big:setFilter("linear", "linear"); half:setFilter("linear", "linear")
        local card = lg.newCanvas(w, h)
        lg.push("all")
        lg.origin()
        lg.setCanvas(big); lg.clear(0, 0, 0, 0); lg.setBlendMode("alpha"); lg.setColor(1, 1, 1, 1)
        lg.scale(4, 4)
        G.SS_CARD.draw(variant)
        lg.origin(); lg.setColor(1, 1, 1, 1); lg.setBlendMode("alpha", "premultiplied")
        lg.setCanvas(half); lg.clear(0, 0, 0, 0); lg.draw(big, 0, 0, 0, 0.5, 0.5)
        lg.setCanvas(top); lg.clear(0, 0, 0, 0); lg.draw(half, 0, 0, 0, 0.5, 0.5)
        lg.setCanvas(card); lg.clear(0, 0, 0, 0)
        lg.setBlendMode("alpha"); lg.draw(base, 0, 0)
        lg.setBlendMode("alpha", "premultiplied"); lg.draw(top, 0, 0)
        lg.pop()
        if not blank then
            blank = lg.newCanvas(1, 1)
            for _, part in ipairs(FACE_PARTS) do _G["face_" .. part .. "GsNone"] = blank end
        end
        return card
    end)
    ssCards[variant] = ok and made or false
    if not ok then print("[germanSide] SS card failed: " .. tostring(made)) end
    return ssCards[variant] or nil
end

local function ssVariant(d)
    local v = G.SS_CARD and G.SS_CARD.variantFor and G.SS_CARD.variantFor(d)
    return v and G.SS_CARD_VARIANTS[v] and v or nil
end
G.ssCardVariant = ssVariant

local vanillaNonoSquare = nonoSquare
function nonoSquare(idz, ...)
    if not active() then return vanillaNonoSquare(idz, ...) end
    local id = convertedId and convertedId(idz)
    local dude = id and id ~= -1 and player.deployedTroops[id]
    if not dude then return vanillaNonoSquare(idz, ...) end
    local shown = dude.faction == "axis" and G.ENEMY_NAMES[dude.name] or G.OWN_NAMES[dude.name]
    local greyShirt = dude.faction ~= "axis" and rawget(_G, "faceBase2")
    local variant = ssVariant(dude)
    local faceless = variant and ssCard(variant)
    if faceless then
        greyShirt = faceless
        shown = G.ssCallSign(dude)
    end
    local real, realBase = dude.name, rawget(_G, "faceBase")
    local realParts = {}
    if shown then dude.name = shown end
    if greyShirt then faceBase = greyShirt end
    if faceless then
        for _, part in ipairs(FACE_PARTS) do realParts[part] = dude[part]; dude[part] = "GsNone" end
    end
    local results = { pcall(vanillaNonoSquare, idz, ...) }
    dude.name, faceBase = real, realBase -- always back, even if the card failed
    if faceless then for _, part in ipairs(FACE_PARTS) do dude[part] = realParts[part] end end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- ---------------------------------------------------------------- ranks
-- soldierRankTell's numbers (0-3), German Heer equivalents
local RANKS = { [0] = "Schütze", [1] = "Gefreiter", [2] = "Unteroffizier", [3] = "Feldwebel" }
local OFFICER_RANKS = { [0] = "Leutnant", [1] = "Oberleutnant", [2] = "Hauptmann", [3] = "Major" }

local vanillaSoldierRankTell = soldierRankTell
function soldierRankTell(soldier, ...)
    if not (active() and type(soldier) == "table") then return vanillaSoldierRankTell(soldier, ...) end
    if soldier.spec == "officer" then
        if soldier.rank == nil then return "Fahnenjunker" end
        return OFFICER_RANKS[soldier.rank] or vanillaSoldierRankTell(soldier, ...)
    end
    if soldier.rank == nil then return "Rekrut" end
    return RANKS[soldier.rank] or vanillaSoldierRankTell(soldier, ...)
end

-- The enemy officers' ranks (germRank 1-12, germRankTell urb_engine.lua ~49546: the
-- "<rank> killed +XP" text, classicSpecialists' intel report) as US Army ranks; the
-- game's joke rank 12 ("Hitler") is the American supreme commander.
G.ENEMY_OFFICER_RANKS = { "Second Lieutenant", "First Lieutenant", "Captain", "Major", "Lieutenant Colonel",
    "Colonel", "Brigadier General", "Major General", "Lieutenant General", "General", "General of the Army",
    "Eisenhower" }

local vanillaGermRankTell = germRankTell
function germRankTell(rank, ...)
    local n = tonumber(rank)
    if not (active() and n) then return vanillaGermRankTell(rank, ...) end
    return G.ENEMY_OFFICER_RANKS[math.max(1, math.min(12, math.floor(n)))]
end

-- ---------------------------------------------------------------- announcements
-- The top-line announcements name the attackers' German units: the game's waves and
-- blitzes (mnb2FJ, mnb2SS, mnb2Wer, mnb2v1...: localisation.lua ~283-419, 1207),
-- happiTweaks' revenge blitz and Blitz Challenge (texts built from unit names). The
-- attackers are the Americans here, so anounceStuff swaps the names as the text goes
-- in, after the TP rewrite (payBlitz). Whole words only, longest first. The unit mods'
-- own announcements (Stosstruppen, Sturmgrenadiers) stay German, like their looks.
G.ANNOUNCE_WORDS = {
    { "German revenge strike", "American revenge strike" },
    { "the Allied line has collapsed", "the German line has collapsed" },
    { "every German formation", "every American formation" },
    { "Fallschirmjäger", "Paratroopers" }, { "Fallschirmjager", "Paratroopers" },
    { "Panzergrenadiers", "Armored infantry" }, { "Panzergrenadier", "Armored infantry" },
    { "Volksgrenadiers", "Replacements" }, { "VolksGrenadiers", "Replacements" },
    { "VolksSturm", "French Resistance" }, { "Volkssturm", "French Resistance" },
    { "Luftwaffe", "Air Corps" }, { "Feldgendarmerie", "Military Police" },
    { "Wehrmacht", "GI" }, { "Jägers", "Scouts" }, { "Jagers", "Scouts" }, { "Jäger", "Scouts" },
    { "SS", "Rangers" }, { "V1s", "JB-2 Loons" }, { "V1", "JB-2" },
}

local function escape(s)
    return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

function G.americanAnnouncement(text)
    if type(text) ~= "string" then return text end
    for _, pair in ipairs(G.ANNOUNCE_WORDS) do
        text = text:gsub("%f[%w]" .. escape(pair[1]) .. "%f[%W]", (pair[2]:gsub("%%", "%%%%")))
    end
    return text
end

local ownText = false
local vanillaAnounceStuff = anounceStuff
function anounceStuff(text, ...)
    if active() and not ownText then text = G.americanAnnouncement(text) end
    return vanillaAnounceStuff(text, ...)
end

-- An announcement about your own men, kept as written: "Feldgendarmerie: a vehicle waved
-- in", "SS counter-battery" are yours, not the Americans' Military Police or Rangers.
function G.announceOwn(text, ...)
    ownText = true
    local results = { pcall(anounceStuff, text, ...) }
    ownText = false
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- The attackers' Volkssturm wear the Frenchies' look here, so their blitz is the
-- French Resistance's: a few of them shout as they come (owner's idea, 2026-11-27),
-- with one of the game's own Frenchy lines (deploy_frenchy1-6, main.lua ~3617).
G.FRENCH_CRIES = { "Vive la Résistance!", "Vive la France!", "Pour la liberté!", "À l'attaque!", "Allez, allez!" }
G.FRENCH_CRY_COUNT = 3

function G.frenchCry(before)
    local troops = type(player) == "table" and player.deployedTroops
    if not (active() and type(troops) == "table") then return end
    local fresh = {}
    for i = before + 1, #troops do
        if type(troops[i]) == "table" and troops[i].faction == "axis" then fresh[#fresh + 1] = troops[i] end
    end
    for _ = 1, math.min(G.FRENCH_CRY_COUNT, #fresh) do
        local dude = table.remove(fresh, randNbr(#fresh))
        if floatyText then pcall(floatyText, dude, G.FRENCH_CRIES[randNbr(#G.FRENCH_CRIES)]) end
    end
    local line = rawget(_G, "deploy_frenchy" .. randNbr(6))
    if line and line.clone then pcall(function() line:clone():play() end) end
end

local function count()
    local troops = type(player) == "table" and player.deployedTroops
    return type(troops) == "table" and #troops or 0
end

local vanillaVolksBossWave = mnb2CreateVolksBossWave
function mnb2CreateVolksBossWave(...)
    local before = count()
    local results = { vanillaVolksBossWave(...) }
    G.frenchCry(before)
    return unpack(results)
end

-- happiTweaks' revenge blitz of them (and the Blitz Challenge's), if that mod is on
if mnb2CreateVolksRevengeWave then
    local vanillaVolksRevengeWave = mnb2CreateVolksRevengeWave
    function mnb2CreateVolksRevengeWave(...)
        local before = count()
        local results = { vanillaVolksRevengeWave(...) }
        G.frenchCry(before)
        return unpack(results)
    end
end

-- ---------------------------------------------------------------- the saves
-- A shot that would hit a man with a save left shows a floating text (urb_engine.lua
-- ~15079 and ~22254): "veterancy save" for your veterans, "Iron Cross save" for the
-- enemy's Iron Cross bearers. Here the sides are swapped, so are the texts (owner,
-- 2026-11-27); their sounds swap in script_voices.lua.
G.SAVE_TEXTS = {
    allied = { ["veterancy save"] = "Iron Cross save" },
    axis = { ["Iron Cross save"] = "veterancy save" },
}

local vanillaFloatyText = floatyText
function floatyText(dude, text, ...)
    if active() and type(dude) == "table" and type(text) == "string" then
        local side = G.SAVE_TEXTS[dude.faction]
        text = side and side[text] or text
    end
    return vanillaFloatyText(dude, text, ...)
end

-- the promotion buttons' tooltips (rankTextSelector names a global: rankText_1-3). The game
-- adds flat points (promoSelectButton: +5, +10, +15), not the "%" its own text says.
germanSide_rankText_1 = "Promote to Gefreiter, soldier gains +5 combat skill"
germanSide_rankText_2 = "Promote to Unteroffizier, soldier gains +10 combat skill"
germanSide_rankText_3 = "Promote to Feldwebel, soldier gains +15 combat skill"

local vanillaRankTextSelector = rankTextSelector
function rankTextSelector(...)
    local name = vanillaRankTextSelector(...)
    if active() and type(name) == "string" and rawget(_G, "germanSide_" .. name) then
        return "germanSide_" .. name
    end
    return name
end

return G
