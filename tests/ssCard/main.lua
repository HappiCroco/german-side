-- germanSide: your SS men's faceless hover card (script_ssCard.lua by GPT, wired in script_names.lua)
--   lovec tests/ssCard
-- The game's card (nonoSquare) cut down: it draws faceBase and the face_<part><n> layers and prints the
-- name. Saves the two SS cards as the game gets them (ss_cards_game.png, LÖVE's save folder for this
-- test) for a look.
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"
local SRC = BASE .. "../../vanilla-src/sprites/"

local function image(path)
    local f = assert(io.open(path, "rb"), path)
    local img = love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png")))
    f:close()
    return img
end

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    function randNbr(n) return math.random(n) end
    function batiseur() return "Smith" end
    function firstNamer() return "J. Smith" end
    function batiseurAirborne() return "K. Jones" end
    function frenchNamer() return "Pierre" end
    function soldierRankTell() return "US rank" end
    function germRankTell() return "Oberst" end
    function anounceStuff() end
    function convertedId(i) return i end
    faceBase, faceBase2 = image(SRC .. "faceBase.png"), image(SRC .. "faceBase2.png")
    for _, part in ipairs({ "eyes", "nose", "hair", "mouth" }) do _G["face_" .. part .. "1"] = image(SRC .. "face_" .. part .. "1.png") end
    -- the card, cut down: what it draws, by name
    local drawn
    function nonoSquare(i)
        local d = player.deployedTroops[i]
        drawn = { name = d.name, base = faceBase }
        for _, part in ipairs({ "eyes", "nose", "hair", "mouth" }) do drawn[part] = _G["face_" .. part .. d[part]] end
    end
    local function man(group, spec, id)
        return { name = "Hans Weber", faction = "allied", playerControlled = 1, gsGroup = group, spec = spec, id = id,
            eyes = 1, nose = 1, hair = 1, mouth = 1 }
    end
    player = { gameType = 1, gsSide = "german", deployedTroops = {
        man("ss", "rifle", 4471), man("ss", "officer", 9032), man("wehr", "officer", 1234), man("wehr", "rifle", 77) } }
    germanSide = { active = function() return player.gameType == 1 and player.gsSide == "german" end }
    assert(loadfile(BASE .. "script_names.lua"))()
    assert(loadfile(BASE .. "script_ssCard.lua"))()
    local G = germanSide

    -- an SS man: the faceless card, no face layers, a call sign
    nonoSquare(1)
    local ss = drawn
    check(type(ss.base) == "userdata" and ss.base ~= faceBase2 and ss.base ~= faceBase, "the SS man's card: GPT's faceless picture")
    check(ss.eyes ~= face_eyes1 and ss.nose ~= face_nose1 and ss.hair ~= face_hair1 and ss.mouth ~= face_mouth1,
        "no eyes, nose, hair or mouth drawn on it")
    check(ss.name == G.ssCallSign(player.deployedTroops[1]) and ss.name:match("^%a+ %d%-%d$"), "a call sign for a name: " .. ss.name)
    local d1 = player.deployedTroops[1]
    check(d1.name == "Hans Weber" and d1.eyes == 1 and d1.hair == 1 and faceBase ~= ss.base, "his own name and face back after the card")
    check(G.ssCallSign(d1) == G.ssCallSign(d1), "the same call sign every time (from his id: the same on every co-op window)")
    -- the SS officer: his own card
    nonoSquare(2)
    check(type(drawn.base) == "userdata" and drawn.base ~= ss.base and drawn.eyes ~= face_eyes1, "the SS officer: the black-uniform card, faceless")
    -- the Wehrmacht: the game's grey shirt and his own face and name (GPT's variant 3 is not used)
    nonoSquare(3)
    check(drawn.base == faceBase2 and drawn.eyes == face_eyes1 and drawn.name == "Hans Weber", "a Wehrmacht officer: his own face")
    nonoSquare(4)
    check(drawn.base == faceBase2 and drawn.hair == face_hair1, "a Wehrmacht rifleman: his own face")
    -- the US side: the game's card
    player.gsSide = "us"
    nonoSquare(1)
    check(drawn.base == faceBase and drawn.eyes == face_eyes1 and drawn.name == "Hans Weber", "US side: the game's card")

    -- the two SS cards, 6x, into the save folder for a look
    local Z = 6
    local sheet = love.graphics.newCanvas(2 * 79 * Z, 63 * Z)
    love.graphics.setCanvas(sheet)
    love.graphics.clear(0.2, 0.22, 0.18, 1)
    player.gsSide = "german"
    for i = 1, 2 do
        nonoSquare(i)
        drawn.base:setFilter("nearest", "nearest")
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(drawn.base, (i - 1) * 79 * Z, 0, 0, Z, Z)
    end
    love.graphics.setCanvas()
    sheet:newImageData():encode("png", "ss_cards_game.png")
    print("SS cards as the game gets them: " .. love.filesystem.getSaveDirectory() .. "/ss_cards_game.png")

    print(ok and "ssCard: all checks pass" or "ssCard: FAILED")
    love.event.quit(ok and 0 or 1)
end
