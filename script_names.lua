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

-- What the crews call their machines: the game's are American, and French for the car that brings the Volkssturm ("La Moskova"; the
-- owner, 2026-12-28). In the form script_vehicles.lua gives the converted tanks ("Panzer 213"). A real American's Sherman keeps his.
G.CREW_NAMES = { clownNamer = "Mercedes", truckNamer = "Opel", ambulanceNamer = "Opel", jeepNamer = "Kübelwagen", htNamer = "Sd.Kfz.", greyNamer = "Puma",
    weaselNamer = "Kettenkrad", mattressNamer = "Nebelwerfer", artyNamer = "leFH 18", priestNamer = "Wespe", boforNamer = "Flak", vehicleNamer = "Wagen" }
for namer, name in pairs(G.CREW_NAMES) do
    local plain = rawget(_G, namer)
    if type(plain) == "function" then
        _G[namer] = function(...)
            if not active() or G.realVehicles then return plain(...) end
            return name .. " " .. randNbr(3) .. randNbr(4) .. randNbr(9)
        end
    end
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
    ["Pionier"] = "Combat engineer", -- the game's Pioniers (1.0, pionier.lua), drawn as US riflemen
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
-- Every other man of yours (owner, 2026-12-19: "make the no-no squares of the rest of the units"):
-- GPT's cards with the face showing (script_cards.lua, brief plans/card-brief.md): his unit's
-- uniform and headgear over faceBase2 and his own eyes, nose and mouth (the hair under the headgear
-- is the card's own), made once per look and face.
G.SS_CALL_WORDS = { "Wolf", "Falke", "Adler", "Luchs", "Keiler", "Dachs", "Habicht", "Marder", "Uhu", "Rabe" }
G.SS_CARD_VARIANTS = { [1] = true, [2] = true } -- the SS man and the SS officer (3: the "officer" look below)
-- your groups (script_reinforcements.lua G.GROUPS, soldier.gsGroup) -> their look in script_cards.lua
G.CARD_GROUPS = { wehr = "wehr", volks = "volks", vg = "vg", luft = "luft", feld = "feld", jager = "jager",
    fj = "fj", brand = "brand" }
-- men of no group, by the game's tag: the unit they are drawn as in battle (script_costume.lua DRAW_AS)
G.CARD_TAGS = { allied = "wehr", crew = "wehr", sarge = "sarge", para = "fj", french = "volks", grunt = "vg" }
-- by specialty, whatever the group (script_costume.lua SPEC_DRAW): the officer's cap, the commando's helmet
G.CARD_SPECS = { officer = "officer", commando = "brand" }
-- the Volkssturm's two hats, one per man (from his id: the same on every co-op window)
G.CARD_VOLKS_HATS = { "volks", "volksCap" }

-- the card's look for one of your men (nil: the game's grey-shirt card)
function G.cardLook(d)
    if type(d) ~= "table" or d.faction == "axis" or d.gsYank then return nil end
    local look = d.tag == "sarge" and "sarge" or G.CARD_SPECS[d.spec]
        or (d.gsGroup and G.CARD_GROUPS[d.gsGroup]) or G.CARD_TAGS[d.tag]
    if look == "volks" then
        local hats = G.CARD_VOLKS_HATS
        look = hats[math.floor(math.abs(tonumber(d.id) or 0)) % #hats + 1]
    end
    return look
end

function G.ssCallSign(d)
    local id = math.floor(math.abs(tonumber(d.id) or 0))
    local words = G.SS_CALL_WORDS
    return words[id % #words + 1] .. " " .. (math.floor(id / 10) % 3 + 1) .. "-" .. (math.floor(id / 30) % 9 + 1)
end

local blank, cards, overlays = nil, {}, {}
local FACE_PARTS = { "eyes", "nose", "hair", "mouth" }
local SHOWN_PARTS = { "eyes", "nose", "mouth" } -- on the faced cards (the hair is the card's own)

-- an overlay (artist.draw(arg)) drawn at 4x and halved twice: a premultiplied canvas the card's size,
-- made once per look
local function overlay(key, artist, arg, w, h)
    if overlays[key] then return overlays[key] end
    local lg = love.graphics
    local big, half, top = lg.newCanvas(w * 4, h * 4), lg.newCanvas(w * 2, h * 2), lg.newCanvas(w, h)
    big:setFilter("linear", "linear"); half:setFilter("linear", "linear")
    lg.push("all")
    lg.origin(); lg.setScissor()
    lg.setCanvas(big); lg.clear(0, 0, 0, 0); lg.setBlendMode("alpha"); lg.setColor(1, 1, 1, 1)
    lg.scale(4, 4)
    artist.draw(arg)
    lg.origin(); lg.setColor(1, 1, 1, 1); lg.setBlendMode("alpha", "premultiplied")
    lg.setCanvas(half); lg.clear(0, 0, 0, 0); lg.draw(big, 0, 0, 0, 0.5, 0.5)
    lg.setCanvas(top); lg.clear(0, 0, 0, 0); lg.draw(half, 0, 0, 0, 0.5, 0.5)
    lg.pop()
    overlays[key] = top
    return top
end

-- the finished card: faceBase2, the face layers (pictures), the overlay on top; nil if it can't be made
local function card(key, artist, arg, layers)
    local name = key .. (layers and ":" .. table.concat(layers.ids, ":") or "")
    if cards[name] ~= nil then return cards[name] or nil end
    local ok, made = pcall(function()
        local lg, base = love.graphics, rawget(_G, "faceBase2")
        if not (artist and type(base) == "userdata") then return false end
        local w, h = base:getDimensions()
        local top = overlay(key, artist, arg, w, h)
        local finished = lg.newCanvas(w, h)
        lg.push("all")
        lg.origin(); lg.setScissor(); lg.setColor(1, 1, 1, 1)
        lg.setCanvas(finished); lg.clear(0, 0, 0, 0)
        lg.setBlendMode("alpha"); lg.draw(base, 0, 0)
        for _, picture in ipairs(layers or {}) do lg.draw(picture, 0, 0) end
        lg.setBlendMode("alpha", "premultiplied"); lg.draw(top, 0, 0)
        lg.pop()
        if not blank then
            blank = lg.newCanvas(1, 1)
            for _, part in ipairs(FACE_PARTS) do _G["face_" .. part .. "GsNone"] = blank end
        end
        return finished
    end)
    cards[name] = ok and made or false
    if not ok then print("[germanSide] card " .. name .. " failed: " .. tostring(made)) end
    return cards[name] or nil
end

-- the man's own eyes, nose and mouth (the game's face_<part><n>), nil if one is missing
local function faceLayers(d)
    local layers = { ids = {} }
    for i, part in ipairs(SHOWN_PARTS) do
        local picture = rawget(_G, "face_" .. part .. tostring(d[part]))
        if type(picture) ~= "userdata" then return nil end
        layers[i], layers.ids[i] = picture, tostring(d[part])
    end
    return layers
end

local function ssVariant(d)
    local v = G.SS_CARD and G.SS_CARD.variantFor and G.SS_CARD.variantFor(d)
    return v and G.SS_CARD_VARIANTS[v] and v or nil
end
G.ssCardVariant = ssVariant

-- the whole card of one of your men, or nil (script_warPages.lua: the campaign's Squad page)
function G.faceCard(d)
    local variant = ssVariant(d)
    if variant then return card("ss" .. variant, G.SS_CARD, variant) end
    local look = G.CARDS and G.cardLook(d)
    local layers = look and faceLayers(d)
    return layers and card(look, G.CARDS, look, layers) or nil
end

local vanillaNonoSquare = nonoSquare
function nonoSquare(idz, ...)
    if not active() then return vanillaNonoSquare(idz, ...) end
    local id = convertedId and convertedId(idz)
    local dude = id and id ~= -1 and player.deployedTroops[id]
    if not dude then return vanillaNonoSquare(idz, ...) end
    local shown = dude.faction == "axis" and G.ENEMY_NAMES[dude.name] or G.OWN_NAMES[dude.name]
    local greyShirt = (dude.gsRogue or dude.faction ~= "axis" and not dude.gsYank) and rawget(_G, "faceBase2")
    local variant = ssVariant(dude)
    local made -- the whole card, face and all: the game draws it with no face layers
    if variant then
        made = card("ss" .. variant, G.SS_CARD, variant)
        if made then shown = G.ssCallSign(dude) end
    else
        local look = G.CARDS and G.cardLook(dude)
        local layers = look and faceLayers(dude)
        made = layers and card(look, G.CARDS, look, layers)
    end
    if made then greyShirt = made end
    local real, realBase = dude.name, rawget(_G, "faceBase")
    local realParts = {}
    if shown then dude.name = shown end
    if greyShirt then faceBase = greyShirt end
    if made then
        for _, part in ipairs(FACE_PARTS) do realParts[part] = dude[part]; dude[part] = "GsNone" end
    end
    local results = { pcall(vanillaNonoSquare, idz, ...) }
    dude.name, faceBase = real, realBase -- always back, even if the card failed
    if made then for _, part in ipairs(FACE_PARTS) do dude[part] = realParts[part] end end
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
    -- (owner, 2026-12-20: the strings "that mention Germans crossing the line and so on")
    { "A German soldier has crossed your lines", "An American soldier has crossed your lines" }, -- missTxt
    { "German counter battery deployed", "American counter battery deployed" }, -- counterBatteryTxt
    { "Too close to German HQ", "Too close to the American HQ" }, { "German combined force", "American combined force" },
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

-- In a German campaign only the game's own lines: what our missions and command abilities say already means who it says ("The Volkssturm is
-- driving to your location!" came out as the French Resistance, "The SS are attacking!" as Rangers; the owner, 2026-12-28).
local gameLines = { ["Too close to German HQ \n Defense force mobilized!!"] = true, ["German combined force!!"] = true } -- (written in urb_engine.lua)
-- (the others are read here, before the campaign's texts go in: script_campaign.lua)
for name, text in pairs(_G) do
    if type(name) == "string" and type(text) == "string" and G.americanAnnouncement(text) ~= text then gameLines[text] = true end
end

local ownText = false
local vanillaAnounceStuff = anounceStuff
function anounceStuff(text, ...)
    if active() and not ownText and (player.gameType ~= 0 or gameLines[text]) then text = G.americanAnnouncement(text) end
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

-- The misses: each attacker who crosses your lines (player.mnb2Miss, ten and the battle is lost)
-- is drawn on the left of the HUD as an Iron Cross (displayMNB2, mnb2.lua:1211-1222). Here the
-- attackers are the Americans, so it is trench mode's icon for an American who got through (rarity3,
-- mnb2.lua:1418; owner, 2026-12-22; the Avenger perk's star until then), for that draw only; the Iron
-- Cross stays everywhere else (your veterans' save, script_ranks.lua). In trench mode, which draws
-- both, your men who get through have the Iron Cross in return.
G.MISS_ICON = "rarity3"

local vanillaDisplayMissesMNB2 = displayMNB2
if type(vanillaDisplayMissesMNB2) == "function" then
    function displayMNB2(...)
        local cross, star = rawget(_G, "ironCross"), rawget(_G, G.MISS_ICON)
        if not (active() and cross and star) then return vanillaDisplayMissesMNB2(...) end
        ironCross = star
        if player.mnb2SubGame == 8 then _G[G.MISS_ICON] = cross end
        local results = { pcall(vanillaDisplayMissesMNB2, ...) }
        ironCross, _G[G.MISS_ICON] = cross, star -- always back, even if the draw failed
        if not results[1] then error(results[2], 0) end
        return unpack(results, 2)
    end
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

-- And the game writes the man's own name in some ("loot picked up by Wehrmacht soldier"): an American's fixed German
-- label is shown as his unit there too, not only on his card (a player's report, 2026-12-27).
local vanillaFloatyText = floatyText
function floatyText(dude, text, ...)
    if (active() or G.inGermanCampaign and G.inGermanCampaign()) and type(dude) == "table" and type(text) == "string" then
        local side = G.SAVE_TEXTS[dude.faction]
        text = side and side[text] or text
        local label = dude.faction == "axis" and G.ENEMY_NAMES[dude.name]
        if label then
            local from, to = text:find(dude.name, 1, true)
            if from then text = text:sub(1, from - 1) .. label .. text:sub(to + 1) end
        end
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
