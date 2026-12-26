-- The death cards (script_deathCard.lua) of one man of every unit, with letters the game wrote.
--   lovec tools/deathCardPreview
-- Writes into tools/deathCardPreview/out/ (git-ignored: the game's sprites are in them):
--   card_<unit>.png  each at its real size;  all.png  all of them, smaller
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local GAME = HERE .. "/../../../../../game-versions/current/"
local lg = love.graphics

local function bytes(path)
    local f = assert(io.open(path, "rb"), path)
    local d = f:read("*a")
    f:close()
    return d
end
local function image(path) return lg.newImage(love.filesystem.newFileData(bytes(path), "x.png")) end
local function save(canvas, name)
    local f = assert(io.open(HERE .. "/out/" .. name, "wb"))
    f:write(canvas:newImageData():encode("png"):getString())
    f:close()
end

-- longer and shorter than most, as the game's soldiers have them
local SHORT = "To the family of %s,\n\nI am sorry to write that we lost your son in the fighting here. He was the only man we lost on that patrol.\n\n"
    .. "He was in the open. An American soldier fired his Springfield rifle from about 98 metres away. A round caught him through his heart.\n\n"
    .. "He died on the spot. Martin and Graf were close by.\n\nWe will speak of him often, and with pride.\n\nWith deepest sympathy,\nHis commanding officer"
local USUAL = "To the family of %s,\n\nThe men of this outfit join me in sending you our sympathy on the death of your son. He was one of three men we lost on that patrol.\n\n"
    .. "He was in a trench. An American soldier fired his M2A1 carbine from about 98 metres away. One shot hit him through his left leg. Blood soaked through the cloth of his trousers.\n\n"
    .. "He died from loss of blood. The firing near him had died away. I am sorry that none of us was near enough to be with him.\n\n"
    .. "He could come in dead tired and still find time to help another fellow get a difficult letter started. I could have used his help with this one.\n\n"
    .. "We owe him a debt. Those of us who served beside him feel it most keenly.\n\nWith sympathy and respect,\nHis commanding officer"
local LONG = "To the family of %s,\n\nBy the time this reaches you, you may already have word of your son's death. I want you to hear from someone who knew him. He was one of four men we lost on that patrol.\n\n"
    .. "Two patrols ago, when Bergmann died in a trench, your son was beside him, still firing. On that same patrol he was there when Neumann died in the open. I wrote your son's name in both letters home.\n\n"
    .. "He was in a room of a farmhouse, firing at the enemy. An American Sherman fired from about 120 metres away. The round exploded about 3 metres from him. A piece of shrapnel caught him under the ribs, tearing his liver. His blood ran between the floorboards.\n\n"
    .. "He bled out less than a minute later, while we were still under fire. Seifert and Jansen were beside him, returning fire.\n\n"
    .. "He earned two battle clasps, one for Operation Cobra in the hedgerows and the other for the fighting at Brest Fortress. He walked 14.32 kilometres with us, more than any other man on our rolls.\n\n"
    .. "He kept the score of every argument in the cookhouse on a scrap of cardboard. He gave the cook a point for every man who came back for seconds. I can still see that grin when the cook pulled ahead.\n\n"
    .. "Earlier on that patrol, your son saved the life of Lorenz in the open. Lorenz is still with us today thanks to him. He was beside your son at the end.\n\n"
    .. "When our flag goes up back home, I hope you will know how proudly he served under it.\n\nWith gratitude and affection,\nHis commanding officer"

local MEN = {
    { "wehr", "Bergmann", USUAL, rank = 0, fell = 11 }, { "volks", "Königsdorffer", SHORT, rank = 1, fell = 40, age = 61 },
    { "vg", "Neumann", USUAL, rank = 0, fell = 160, age = 17 }, { "jager", "Graf", LONG, rank = 2, fell = 88, patrols = 14,
        service = "14 patrols, 31 kills, longest shot 212 yd  /  194 m, 14.32 kilometres on foot" },
    { "feld", "Schröder", USUAL, rank = 1, fell = 25 }, { "fj", "Pfeiffer", LONG, rank = 3, fell = 9, patrols = 25 },
    { "luft", "Hübner", SHORT, rank = 0, fell = 51 }, { "brand", "Lorenz", USUAL, rank = 3, fell = 300 },
    { "ss", "Seifert", USUAL, rank = 2, fell = 74, patrols = 14, record = { kills = 31, hthKills = 4, shots = 320, hits = 88, longShot = 846, totalGround = 687000,
        level = 7, spec = "gunner", serviceRecord = { timesDowned = 3 } } }, { "wehr", "Weiß", USUAL, rank = 1, fell = 205, spec = "officer" },
    { "wehr", "Müller", USUAL, rank = nil }, -- lost before the days were kept
}

function love.load()
    os.execute('mkdir "' .. (HERE .. "/out"):gsub("/", "\\") .. '" 2>nul')
    faceBase2, faceBaseMemorial = image(GAME .. "sprites/faceBase2.png"), image(GAME .. "sprites/faceBaseMemorial.png")
    for _, part in ipairs({ "eyes", "nose", "mouth", "hair" }) do
        for n = 1, 10 do _G["face_" .. part .. n] = image(GAME .. "sprites/face_" .. part .. n .. ".png") end
    end
    player = { gameType = 0, gsCampaign = "german", cimetery = {}, deployedTroops = {} }
    germanSide = { active = function() return true end, inGermanCampaign = function() return true end, ICON_KIT = {}, war = {},
        readModFile = function(rel) return love.filesystem.newFileData(bytes(BASE .. rel), rel:match("[^/]+$")) end }
    local G = germanSide
    -- (what the card needs of the big files: the cards, the face on them, the cross, the date)
    for _, f in ipairs({ "script_ssCard", "script_cards" }) do assert(loadfile(BASE .. f .. ".lua"))() end
    soldierRankTell = function(s)
        local names = s.spec == "officer" and { [0] = "Leutnant", "Oberleutnant" } or { [0] = "Schütze", "Gefreiter", "Unteroffizier", "Feldwebel" }
        return names[s.rank] or "Rekrut"
    end
    local function part(file, from, to, before)
        local src = bytes(BASE .. file)
        local a = assert(src:find(from, 1, true), from)
        local b = to and assert(src:find(to, a, true), to) - 1 or #src
        return assert(loadstring((before or "") .. src:sub(a, b), "=" .. file))()
    end
    part("script_names.lua", "G.SS_CALL_WORDS", "local vanillaNonoSquare", "local G = germanSide ")
    local head = 'local G = germanSide local LINE, INK = 1.5, "101010" local function hex(s) return tonumber(s:sub(1, 2), 16) / 255, '
        .. 'tonumber(s:sub(3, 4), 16) / 255, tonumber(s:sub(5, 6), 16) / 255 end '
    local src = bytes(BASE .. "script_menuIcons.lua")
    local a, b = src:find("local function crossPattee", 1, true), src:find("function G.ICON_KIT.plainCross", 1, true)
    assert(loadstring(head .. src:sub(a, src:find("\nend", b, true) + 4)))()
    part("script_warYears.lua", "local MONTHS", "function W.dateText", "local W = germanSide.war ")
    assert(loadfile(BASE .. "script_deathCard.lua"))()

    local CARD = G.DEATH_CARD
    local all = lg.newCanvas(4 * 650, 3 * 435)
    lg.setCanvas(all) lg.clear(0.1, 0.1, 0.09) lg.setCanvas()
    for i, m in ipairs(MEN) do
        local s = { name = m[2], id = 1000 * i + 7, gsGroup = m[1] ~= "wehr" and m[1] or nil, rank = m.rank, age = m.age or 19 + i, spec = m.spec or "",
            eyes = i % 10 + 1, nose = (i * 3) % 10 + 1, mouth = (i * 7) % 10 + 1, hair = 1, tag = "allied", faction = "allied", patrols = m.patrols or 1, awards = {},
            gsFell = m.fell, yearOfDeath = 1944, locationOfDeath = "Hedgerows", letterHome = m[3]:format(m[2]), letterService = m.service }
        for k, v in pairs(m.record or {}) do s[k] = v end
        local one = lg.newCanvas(1280, 720)
        lg.setCanvas(one) lg.clear(0.04, 0.04, 0.035)
        local t = love.timer.getTime()
        CARD.draw(s, 160, 23)
        t = love.timer.getTime() - t
        lg.setCanvas(all) lg.setColor(1, 1, 1)
        lg.draw(one, lg.newQuad(155, 18, 975, 650, 1280, 720), ((i - 1) % 4) * 650, math.floor((i - 1) / 4) * 435, 0, 0.66, 0.66)
        lg.setCanvas()
        save(one, ("card_%02d_%s.png"):format(i, m[1]))
        print(("%s %s: %.0f ms, letter %d bytes"):format(m[1], m[2], t * 1000, #s.letterHome))
    end
    save(all, "all.png")
    love.event.quit(0)
end
