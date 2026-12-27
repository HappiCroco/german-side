-- germanSide names/ranks test with stubs of the game's functions:  lovec germanSide/tests/names
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    function randNbr(n) return math.random(n) end
    function batiseur() return "Smith" end
    function firstNamer() return "J. Smith" end
    function batiseurAirborne() return "K. Jones" end
    function frenchNamer() return "Pierre" end
    local cardName, cardBase
    player = { gameType = 1, gsSide = "german", deployedTroops = {
        { name = "Wehrmacht soldier", faction = "axis" },
        { name = "Hans", faction = "allied", spec = "rifle", rank = 2 },
        { name = "Stosstruppen MG", faction = "axis" },
        { name = "Sarge", faction = "allied" } } }
    function convertedId(i) return i end
    faceBase, faceBase2 = "green", "grey"
    function nonoSquare(i) cardName = player.deployedTroops[i].name; cardBase = faceBase end
    function soldierRankTell() return "US rank" end
    function germRankTell(rank) return rank >= 12 and "Hitler" or "Oberst" end
    local announced
    function anounceStuff(text) announced = text end
    local cries, played = {}, 0
    function floatyText(dude, text) cries[#cries + 1] = text end
    for z = 1, 6 do _G["deploy_frenchy" .. z] = { clone = function() return { play = function() played = played + 1 end } end } end
    function mnb2CreateVolksBossWave()
        for _ = 1, 20 do table.insert(player.deployedTroops, { name = "VolksSturm soldier", faction = "axis" }) end
        anounceStuff("A full platoon of VolksSturm has entered your AO!! (+10tp)")
    end
    specID = 2
    function rankTextSelector() return "rankText_" .. (player.deployedTroops[specID].rank + 1) end
    rankText_3 = "Promote to Sergeant"
    local missIcon
    local ownIcon
    ironCross, rarity3 = "iron cross", "american star"
    function displayMNB2() missIcon, ownIcon = ironCross, rarity3 end -- the HUD's misses, drawn with ironCross
    assert(loadfile(BASE .. "script_costume.lua"))()
    assert(loadfile(BASE .. "script_names.lua"))()
    displayMNB2()
    check(missIcon == "american star" and ironCross == "iron cross", "the misses: trench mode's American icon, the Iron Cross back after")
    local subGame = player.mnb2SubGame
    player.mnb2SubGame = 8
    displayMNB2()
    check(missIcon == "american star" and ownIcon == "iron cross" and rarity3 == "american star" and ironCross == "iron cross",
        "trench mode: the two icons trade sides, both back after")
    player.mnb2SubGame = subGame
    player.gsSide = "us"
    displayMNB2()
    check(missIcon == "iron cross", "the US side: the Iron Cross")
    player.gsSide = "german"

    check(batiseur() ~= "Smith" and not batiseur():find("%."), "batiseur gives a German surname")
    check(firstNamer():match("^%u%. ") and firstNamer() ~= "J. Smith", "firstNamer gives X. Surname")
    check(batiseurAirborne() ~= "K. Jones", "airborne German")
    check(frenchNamer() ~= "Pierre", "Frenchies get German names")
    nonoSquare(1)
    check(cardName == "US Army rifleman", "enemy card name: " .. tostring(cardName))
    check(player.deployedTroops[1].name == "Wehrmacht soldier", "real name kept")
    check(cardBase == "green", "enemy card keeps the green US shirt")
    nonoSquare(2)
    check(cardName == "Hans" and cardBase == "grey", "own soldier: own name, grey shirt")
    check(faceBase == "green", "face base put back")
    nonoSquare(4)
    check(cardName == "Feldwebel", "Sarge shows as Feldwebel")
    check(player.deployedTroops[4].name == "Sarge", "Sarge keeps his real name")
    nonoSquare(3)
    check(cardName == "Stosstruppen MG", "unknown enemy name shows as is")
    check(soldierRankTell(player.deployedTroops[2]) == "Unteroffizier", "rank 2 = Unteroffizier")
    check(soldierRankTell({ spec = "officer", rank = 3 }) == "Major", "officer rank 3")
    check(soldierRankTell({ spec = "rifle" }) == "Rekrut", "no rank = Rekrut")
    check(_G[rankTextSelector()]:find("Feldwebel"), "promotion tooltip German")
    check(germRankTell(6) == "Colonel" and germRankTell(1) == "Second Lieutenant", "enemy officers wear US ranks")
    check(germRankTell(12) == "Eisenhower" and germRankTell(15) == "Eisenhower" and germRankTell(0) == "Second Lieutenant",
        "the joke rank and out-of-range ranks")
    -- the game's and happiTweaks' blitz announcements name American units
    local function says(text) anounceStuff(text); return announced end
    check(says("A complement of SS has deployed in your AO!! (+5tp)") == "A complement of Rangers has deployed in your AO!! (+5tp)", "SS wave")
    check(says("A complement of Fallschirmjäger has deployed in your AO!! (+10tp)"):find("Paratroopers", 1, true), "FJ wave")
    check(says("Good ol' Wehrmacht Blitz wave!! (+10tp)") == "Good ol' GI Blitz wave!! (+10tp)", "Wehrmacht blitz")
    check(says("Incoming V1s!!! Seek shelter immediatly!") == "Incoming JB-2 Loons!!! Seek shelter immediatly!", "V1s are JB-2 Loons")
    check(says("Air superiority intercepted an enemy V1!!") == "Air superiority intercepted an enemy JB-2!!", "one V1")
    check(says("Blitz 3/15: Jäger! (+5tp)") == "Blitz 3/15: Scouts! (+5tp)", "Blitz Challenge names")
    check(says("REVENGE BLITZ! German revenge strike incoming!") == "REVENGE BLITZ! American revenge strike incoming!", "revenge blitz")
    check(says("MISSION SUCCESS") == "MISSION SUCCESS", "only whole words")
    check(says("A German soldier has crossed your lines!!") == "An American soldier has crossed your lines!!", "an American crossed")
    check(says("German counter battery deployed!! \n Check the end of the map!!"):find("^American counter battery"), "their counter battery")
    check(says("Too close to German HQ \n Defense force mobilized!!") == "Too close to the American HQ \n Defense force mobilized!!", "their HQ")
    check(says("Stosstruppen assault! +10tp") == "Stosstruppen assault! +10tp", "the unit mods' own texts as they are")
    check(says("A full contingent of Feldgendarmerie has entered your AO. (+10tp)")
        == "A full contingent of Military Police has entered your AO. (+10tp)", "the MP blitz")
    germanSide.announceOwn("Feldgendarmerie: a vehicle waved in from the road!")
    check(announced == "Feldgendarmerie: a vehicle waved in from the road!", "your own Feldgendarmerie keep their name")
    check(says("SS counter-battery") == "Rangers counter-battery", "(the swap still on after)")
    -- the Volkssturm (in the Frenchies' look) come as the French Resistance, shouting
    local troops = #player.deployedTroops
    mnb2CreateVolksBossWave(1000)
    check(announced == "A full platoon of French Resistance has entered your AO!! (+10tp)", "the Volkssturm blitz: " .. announced)
    check(#cries == 3 and played == 1, "three of them shout, one Frenchy line plays")
    nonoSquare(troops + 1)
    check(cardName == "French partisan", "their card: " .. tostring(cardName))
    -- the saves: your veterans' is the Iron Cross's, the enemy bearers' the veterans'
    cries = {}
    floatyText({ faction = "allied" }, "veterancy save")
    floatyText({ faction = "axis" }, "Iron Cross save")
    floatyText({ faction = "axis" }, "Hans picked up")
    check(cries[1] == "Iron Cross save" and cries[2] == "veterancy save" and cries[3] == "Hans picked up",
        "save texts swap sides: " .. table.concat(cries, " / "))
    -- an American's name in the text over his head
    cries = {}
    floatyText({ faction = "axis", name = "Wehrmacht soldier" }, "Medkit picked up by Wehrmacht soldier")
    floatyText({ faction = "axis", name = "Fallschirmjager soldier" }, "Fallschirmjager soldier grabbed a g43 from the supply depot.")
    floatyText({ faction = "allied", name = "Vogel" }, "Medkit picked up by Vogel")
    check(cries[1] == "Medkit picked up by US Army rifleman" and cries[2] == "Paratrooper grabbed a g43 from the supply depot."
        and cries[3] == "Medkit picked up by Vogel", "an American's name over his head: " .. table.concat(cries, " / "))
    player.gameType = 0
    check(says("A complement of SS has deployed") == "A complement of SS has deployed", "campaign announcements untouched")
    check(germRankTell(6) == "Oberst", "campaign officer ranks untouched")
    check(batiseur() == "Smith", "campaign names untouched")
    nonoSquare(1)
    check(cardName == "Wehrmacht soldier" and cardBase == "green", "campaign card untouched")
    check(soldierRankTell(player.deployedTroops[2]) == "US rank", "campaign rank untouched")
    check(rankTextSelector() == "rankText_3", "campaign tooltip untouched")
    print(ok and "names: all checks pass" or "names: FAILED")
    love.event.quit(ok and 0 or 1)
end
