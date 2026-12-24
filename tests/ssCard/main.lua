-- germanSide: your men's hover cards (by GPT: script_ssCard.lua, the SS men's faceless cards;
-- script_cards.lua, every other unit's with the face showing; wired in script_names.lua)
--   lovec tests/ssCard
-- The game's card (nonoSquare) cut down: it draws faceBase and the face_<part><n> layers and prints the
-- name. Saves the two SS cards as the game gets them (ss_cards_game.png, LÖVE's save folder for this
-- test) for a look.
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"
local SRC = BASE .. "../../../game-versions/current/sprites/"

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
    for _, part in ipairs({ "eyes", "nose", "hair", "mouth" }) do
        for n = 1, 10 do _G["face_" .. part .. n] = image(SRC .. "face_" .. part .. n .. ".png") end
    end
    -- the card, cut down: what it draws, by name
    local drawn
    function nonoSquare(i)
        local d = player.deployedTroops[i]
        drawn = { name = d.name, base = faceBase }
        for _, part in ipairs({ "eyes", "nose", "hair", "mouth" }) do drawn[part] = _G["face_" .. part .. d[part]] end
    end
    local function man(group, spec, id, tag)
        return { name = "Hans Weber", faction = "allied", playerControlled = 1, gsGroup = group, spec = spec, id = id,
            tag = tag or "allied", eyes = 1, nose = 1, hair = 1, mouth = 1 }
    end
    player = { gameType = 1, gsSide = "german", deployedTroops = {
        man("ss", "rifle", 4471), man("ss", "officer", 9032), man("wehr", "officer", 1234), man("wehr", "rifle", 77) } }
    germanSide = { active = function() return player.gameType == 1 and player.gsSide == "german" end }
    assert(loadfile(BASE .. "script_names.lua"))()
    assert(loadfile(BASE .. "script_ssCard.lua"))()
    assert(loadfile(BASE .. "script_cards.lua"))()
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
    -- everyone else: his unit's card with his own face baked in, his own name
    local function faced(what)
        check(type(drawn.base) == "userdata" and drawn.base ~= faceBase2 and drawn.base ~= faceBase, what .. ": his unit's card")
        check(drawn.eyes ~= face_eyes1 and drawn.hair ~= face_hair1, what .. ": the face is in the card, no layers over it")
        check(drawn.name == "Hans Weber", what .. ": his own name")
        return drawn.base
    end
    nonoSquare(3)
    local officerCard = faced("a Wehrmacht officer")
    nonoSquare(4)
    local wehrCard = faced("a Wehrmacht rifleman")
    check(wehrCard ~= officerCard, "the officer's card is not the rifleman's")
    nonoSquare(4)
    check(drawn.base == wehrCard, "made once: the same card next time")
    player.deployedTroops[4].eyes = 7
    nonoSquare(4)
    check(faced("another face") ~= wehrCard, "another face, another card")
    check(player.deployedTroops[4].eyes == 7 and player.deployedTroops[4].hair == 1, "his face numbers back after the card")
    -- which look: by specialty, group, then the game's tag; nothing for the attackers or other mods' units
    local looks = {
        { man("wehr", "rifle", 1), "wehr" }, { man("luft", "officer", 1), "officer" }, { man("vg", "medic", 1), "vg" },
        { man("luft", "rifle", 1), "luft" }, { man("feld", "rifle", 1), "feld" }, { man("jager", "rifle", 1), "jager" },
        { man("fj", "gunner", 1), "fj" }, { man("brand", "rifle", 1), "brand" },
        { man(nil, "commando", 1), "brand" }, { man(nil, nil, 1, "sarge"), "sarge" }, { man(nil, nil, 1, "para"), "fj" },
        { man(nil, nil, 1, "grunt"), "vg" }, { man(nil, nil, 1, "crew"), "wehr" }, { man(nil, "rifle", 1), "wehr" },
        { man("volks", "rifle", 2), "volks" }, { man("volks", "rifle", 3), "volksCap" }, { man(nil, nil, 4, "french"), "volks" },
        { man(nil, nil, 1, "stoss"), nil },
    }
    for _, case in ipairs(looks) do
        local d, want = case[1], case[2]
        check(G.cardLook(d) == want, ("%s/%s/%s: %s, wanted %s"):format(tostring(d.gsGroup), tostring(d.spec), d.tag,
            tostring(G.cardLook(d)), tostring(want)))
    end
    local enemy = man(nil, "rifle", 1, "axis"); enemy.faction = "axis"
    check(G.cardLook(enemy) == nil, "the attackers: no German card")
    for _, look in ipairs(G.CARDS.looks) do
        local d = man(nil, nil, 1); G.cardLook = function() return look end
        player.deployedTroops[5] = d
        nonoSquare(5)
        faced("look " .. look)
    end
    -- the US side: the game's card
    player.gsSide = "us"
    nonoSquare(1)
    check(drawn.base == faceBase and drawn.eyes == face_eyes1 and drawn.name == "Hans Weber", "US side: the game's card")

    -- the two SS cards and two faced ones, 6x, into the save folder for a look
    local Z = 6
    local sheet = love.graphics.newCanvas(4 * 79 * Z, 63 * Z)
    love.graphics.setCanvas(sheet)
    love.graphics.clear(0.2, 0.22, 0.18, 1)
    player.gsSide = "german"
    for i, picture in ipairs({ false, false, officerCard, wehrCard }) do
        if not picture then nonoSquare(i); picture = drawn.base end
        picture:setFilter("nearest", "nearest")
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(picture, (i - 1) * 79 * Z, 0, 0, Z, Z)
    end
    love.graphics.setCanvas()
    sheet:newImageData():encode("png", "ss_cards_game.png")
    print("cards as the game gets them: " .. love.filesystem.getSaveDirectory() .. "/ss_cards_game.png")

    print(ok and "ssCard: all checks pass" or "ssCard: FAILED")
    love.event.quit(ok and 0 or 1)
end
