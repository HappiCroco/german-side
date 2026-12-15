-- germanSide ribbons: German names, texts and pictures for the Classic ribbons on the
-- German side, the game's own back on the U.S. Army side.   lovec tests/ribbons
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end

    -- the game's globals (includes/localisation.lua, main.lua ~882)
    local classic = {}
    for n = 61, 87 do classic[#classic + 1] = n end
    classic[#classic + 1] = 106
    classic[#classic + 1] = 107
    local gamePic = {}
    for _, n in ipairs(classic) do
        _G["ribName_" .. n] = "game name " .. n
        _G["ribDesc_" .. n] = "game text " .. n
        gamePic[n] = { "game picture " .. n }
        _G["rib" .. n] = gamePic[n]
    end
    ribName_1, rib1 = "Combat", { "campaign picture" }
    function love.update() end
    -- the game's own: a game's start lays down its starting men (they count toward the VC),
    -- its 107 rule, hasRib, the award announcement
    local gameChecked = {}
    function preMNB2Admin()
        if player.ui_gameStarted == 0 then
            player.currentWave = 0
            player.mnb2vcDeploy = player.mnb2vcDeploy + 4
        end
    end
    function checkRibCondition(n) gameChecked[#gameChecked + 1] = n end
    function hasRib(n)
        for _, r in ipairs(player.ribs) do if r == n then return true end end
        return false
    end
    local announced, said = {}, {}
    function announceRibbon(n) announced[#announced + 1] = n end
    function anounceStuff(t) said[#said + 1] = t end
    local roll = 1
    function randNbr(n) return math.min(n, roll) end
    -- the main menu's Career page (drawState1, buttonUpdateMenu: what ribbons they see) and the
    -- game's ribbon hand-over from Classic to the menu profile (storeRibs, saveRibs)
    local seenRibs
    function drawState1() seenRibs = { unpack(player.ribs) } end
    function buttonUpdateMenu() seenRibs = { unpack(player.ribs) } end
    function storeRibs() end
    function saveRibs() end
    germanSide = {
        active = function() return player.gameType == 1 and player.gsSide == "german" end,
        -- script_hardMode.lua's: a man of yours to German numbers, once
        reverseOwn = function(d) if not d.gsReversed then d.gsReversed = true; d.skill = 9 end end,
    }
    assert(loadfile(BASE .. "script_ribbons.lua"))()
    local G = germanSide

    for _, n in ipairs(classic) do
        check(G.RIBBONS[n] and type(G.RIBBONS[n].name) == "string", "a German name for ribbon " .. n)
    end

    -- main menu, U.S. Army chosen: the game's
    player = { gameType = 0, gsWantSide = "us" }
    love.update(0.1)
    check(ribName_63 == "game name 63" and rib63 == gamePic[63], "U.S. Army: the game's ribbons")

    -- main menu, Wehrmacht chosen
    player.gsWantSide = "german"
    love.update(0.1)
    check(ribName_63 == "Eisernes Kreuz 2. Klasse", "Wehrmacht: German names")
    check(ribDesc_63 == "game text 63", "a text without side words stays the game's")
    check(ribDesc_81:find("Americans") ~= nil, "the artillery ribbon counts Americans")
    check(type(rib63) == "userdata" and rib63:getWidth() == 75 and rib63:getHeight() == 28, "our pictures are 75 x 28")
    check(type(rib82) == "userdata", "the crossed rifles are ours (Kar98ks)")
    for _, n in ipairs({ 74, 77, 86, 106 }) do
        check(_G["rib" .. n] == gamePic[n], "ribbon " .. n .. " keeps the game's picture")
    end
    check(ribName_1 == "Combat" and rib1[1] == "campaign picture", "Campaign ribbons untouched")

    -- back to the U.S. Army
    player.gsWantSide = "us"
    love.update(0.1)
    local back = true
    for _, n in ipairs(classic) do
        back = back and _G["ribName_" .. n] == "game name " .. n and _G["ribDesc_" .. n] == "game text " .. n
            and _G["rib" .. n] == gamePic[n]
    end
    check(back, "switching back gives every ribbon its game name, text and picture")

    -- in Classic the loaded career decides (gsSide), not the menu's choice
    player = { gameType = 1, gsSide = "german", gsWantSide = "us" }
    love.update(0.1)
    check(ribName_107 == "Ritterkreuz mit Eichenlaub und Schwertern" and ribDesc_107:find("Fallschirm") ~= nil, "a German Classic career")
    player.gsSide = "us"
    love.update(0.1)
    check(ribName_107 == "game name 107", "a US Classic career: " .. tostring(ribName_107))

    -- something else renamed a ribbon while ours was in: keep theirs on the way back
    player.gsSide = "german"
    love.update(0.1)
    ribName_64 = "another mod's name"
    love.update(0.1)
    check(ribName_64 == "Eisernes Kreuz 1. Klasse", "ours goes back in")
    player.gsSide = "us"
    love.update(0.1)
    check(ribName_64 == "another mod's name", "and the newer value comes back, not a stale one")

    -- ---------------------------------------------------------------- the Oak Leaves
    -- the Knight's Cross ladder. A career is one player table across its games.
    local function career(ribs)
        player = { gameType = 1, gsSide = "german", mnb2vcDeploy = 300, ribs = ribs }
    end
    local function newGame()
        player.ui_gameStarted = 0
        preMNB2Admin() -- lays down 4 starting men
        player.ui_gameStarted = 1
        love.update(0.1) -- the game's first frames, before anyone is deployed
    end
    local function wave(n, deployed)
        player.currentWave = n
        if deployed then player.mnb2vcDeploy = player.mnb2vcDeploy + deployed end
        love.update(0.1)
        checkRibCondition(83)
        checkRibCondition(107)
    end
    local function count(list, n)
        local c = 0
        for _, v in ipairs(list) do if v == n then c = c + 1 end end
        return c
    end

    -- Swords (107): hold the Eichenlaub, then wave 300 in one game at 1 deploy per 4 waves
    check(G.LADDER.swords.wave == 300, "the Swords ask for wave 300")
    career({ 69, 83 })
    newGame()
    check(player.gsPaceStart == 304, "the game's count starts after its starting men")
    wave(4, 1)
    wave(40, 9)
    check(not player.gsPaceBroken, "10 deploys by wave 40 is on the pace")
    wave(299)
    check(count(announced, 107) == 0, "not before wave 300")
    wave(300, 65)
    check(count(announced, 107) == 1 and hasRib(107), "wave 300 with 75 deploys: the Swords")
    wave(301)
    check(count(announced, 107) == 1, "given once")

    career({ 69, 83 })
    newGame()
    wave(8, 3)
    check(player.gsPaceBroken, "3 deploys by wave 8: this game is out")
    wave(300)
    check(not hasRib(107), "a game over the pace can't earn it, even at wave 300")
    newGame()
    check(not player.gsPaceBroken, "the next game can")

    career({ 69 })
    newGame()
    wave(300)
    check(not hasRib(107), "no Swords without the Eichenlaub")

    -- Eichenlaub (83): from the Ritterkreuz on, 50 games reaching wave 75 under 1000 deploys
    check(G.LADDER.oak.gameWave == 75, "a game counts from wave 75")
    career({})
    newGame()
    wave(30, 2000)
    player.ribs[#player.ribs + 1] = 69 -- the Ritterkreuz comes now: the 2000 before don't count
    for g = 1, 50 do
        newGame()
        wave(10, 5)
        wave(74)
        if g == 1 then check(player.gsOakGames == 0, "wave 74 is not enough") end
        wave(80, 5)
        if g == 1 then check(player.gsOakMen == 10 and player.gsOakGames == 1, "a game: its 10 deploys (not the starting 4), counted once it reaches wave 75") end
        if g == 49 then check(not hasRib(83), "49 games: not yet") end
    end
    check(hasRib(83) and count(announced, 83) == 1, "50 real games with 500 deploys: the Eichenlaub")

    career({ 69 })
    for _ = 1, 60 do
        newGame()
        wave(60)
    end
    check(not hasRib(83) and player.gsOakGames == 0, "60 games ended before wave 75 count for nothing")

    career({ 69 })
    newGame()
    wave(80, 1000)
    check(player.gsOakLost, "1000 deploys spent: out of reach")
    for _ = 1, 55 do
        newGame()
        wave(80)
    end
    check(not hasRib(83), "and it stays out of reach")
    check(#said == 0, "no hints or progress are ever announced")

    -- the Eichenlaub's reward (German side): 20% for one more man, and nothing else
    career({ 69, 83 })
    newGame()
    local man = { faction = "allied", playerControlled = 1, skill = 31 }
    G.reverseOwn(man)
    check(man.skill == 9, "no skill bonus: one reward only")
    roll = 20
    check(G.extraMan() == 1, "a roll of 20 or less: one more man")
    roll = 21
    check(G.extraMan() == 0, "above 20: none")
    check(#said == 1, "the extra man is announced like the game's ribbon procs")
    career({ 69 })
    newGame()
    roll = 1
    check(G.extraMan() == 0, "no extra man without the Eichenlaub")

    -- a saved game going on from before this rule: no Swords from it; the US side keeps the game's rules
    player = { gameType = 1, gsSide = "german", ui_gameStarted = 1, mnb2vcDeploy = 50, currentWave = 60, ribs = { 69, 83 } }
    wave(300)
    check(player.gsPaceBroken and not hasRib(107), "a game already going without a count can't earn the Swords")
    local before = #gameChecked
    player = { gameType = 1, gsSide = "us", ribs = {} }
    checkRibCondition(83)
    checkRibCondition(107)
    check(#gameChecked == before + 2 and gameChecked[#gameChecked - 1] == 83 and gameChecked[#gameChecked] == 107,
        "the U.S. Army side keeps the game's 83 and VC rules")

    -- the officers' ribbons: 301 any officer at Generalfeldmarschall, 302 a Volkssturm one
    check(G.RIBBONS[301].name == "Marschallstab" and G.RIBBONS[302].name:find("Volkssturm"), "the officers' ribbons' names")
    player = { gameType = 1, gsSide = "german", ribs = { 63 }, mnb2vcDeploy = 0, ui_gameStarted = 1, currentWave = 5 }
    local heard = #announced
    G.officerMaxed({ gsGroup = "wehr" })
    check(G.hasOfficerRib(301) and not G.hasOfficerRib(302) and announced[#announced] == 301,
        "a Wehrmacht officer at the top: the Marschallstab, announced")
    check(#player.ribs == 1 and player.ribs[1] == 63, "never in the game's own ribbon list")
    G.officerMaxed({ gsGroup = "wehr" })
    check(#announced == heard + 1, "earned once")
    G.officerMaxed({ gsGroup = "volks" })
    check(G.hasOfficerRib(302) and #announced == heard + 2 and announced[#announced] == 302,
        "a Volkssturm officer at the top: the Volkssturm one (the Marschallstab not again)")
    player = { gameType = 1, gsSide = "us", ribs = {} }
    G.officerMaxed({ gsGroup = "volks" })
    check(not G.hasOfficerRib(301), "not on the U.S. Army side")

    -- the Career page shows them, only while it is drawn
    player = { gameType = 0, gsWantSide = "german", ribs = { 63 }, gsOfficerRibs = { 301, 302 } }
    menuPage = 2
    drawState1()
    check(#seenRibs == 3 and seenRibs[2] == 301 and seenRibs[3] == 302, "the Career page draws them with the others")
    check(#player.ribs == 1, "and they are out again after the draw")
    buttonUpdateMenu()
    check(#seenRibs == 3 and #player.ribs == 1, "their tooltips too")
    menuPage = 1
    drawState1()
    check(#seenRibs == 1, "not on other menu pages")
    menuPage, player.gsWantSide = 2, "us"
    drawState1()
    check(#seenRibs == 1, "not on the U.S. Army career")

    -- leaving Classic, they go to the menu profile
    player = { gameType = 1, gsSide = "german", ribs = {}, gsOfficerRibs = { 301 } }
    storeRibs()
    player = { gameType = 0, gsWantSide = "german", ribs = {}, gsOfficerRibs = { 302 } }
    saveRibs()
    check(#player.gsOfficerRibs == 2 and G.hasOfficerRib(301) and G.hasOfficerRib(302), "carried to the menu profile, no doubles")

    -- 0.13.0 numbered them 201 and 202 (the co-op mod's own numbers): renumbered when read
    player = { gameType = 1, gsSide = "german", ribs = {}, gsOfficerRibs = { 201, 202 } }
    check(G.hasOfficerRib(301) and G.hasOfficerRib(302) and player.gsOfficerRibs[1] == 301
        and player.gsOfficerRibs[2] == 302, "a 0.13.0 save's 201 and 202 become 301 and 302")

    -- the Volkssturm marshal's free start: an officer and two men, once, at a fresh game
    local enlisted = {}
    G.enlistFree = function(group, job) enlisted[#enlisted + 1] = group .. " " .. job; return {} end
    player = { gameType = 1, gsSide = "german", ui_gameStarted = 0, mnb2vcDeploy = 0, ribs = {}, gsOfficerRibs = { 302 } }
    preMNB2Admin()
    love.update(0.1)
    check(#enlisted == 3 and enlisted[1] == "volks officer" and enlisted[3] == "volks rifle", "a Volkssturm officer and 2 men")
    love.update(0.1)
    check(#enlisted == 3, "once a game")
    player = { gameType = 1, gsSide = "german", ui_gameStarted = 0, mnb2vcDeploy = 0, ribs = {}, gsOfficerRibs = { 301 } }
    preMNB2Admin()
    love.update(0.1)
    check(#enlisted == 3, "not without the Volkssturm ribbon")

    print(ok and "ribbons: all checks pass" or "ribbons: FAILED")
    love.event.quit(ok and 0 or 1)
end
