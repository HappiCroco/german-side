-- germanSide: the German campaign in the REAL game, headless (the vcBot's headless game from
-- mnb-tools: no window, no sound, the vanilla Lua from game-versions/current), with every script of this
-- mod loaded as qm.toml's last patch loads them (the Modular Soldiers engine left out: nothing is drawn).
--   lovec tests/campaignGame          (SEED=n for another run)
-- Two campaigns in one save, the American one always the save itself; the campaign played by the
-- game's own rules; the ways in and out of it (Classic, Mazocore, resets, a broken save).
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/campaignGame$", "")
local HEADLESS = os.getenv("MNB_HEADLESS") or (WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua")
if not io.open(HEADLESS, "rb") then HEADLESS = HERE .. "/../../../../workspace/mnb-tools/tools/vcBot/headless.lua" end
local SLOT = "saveMNB3.lua"

function love.load()
    local fails, passes = 0, 0
    local H = assert(loadfile(HEADLESS), "no headless game at " .. HEADLESS)()
    local say = H.print
    local function check(c, m) if c then passes = passes + 1 else fails = fails + 1; say("FAIL " .. m) end return c end
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    local seed = tonumber(os.getenv("SEED")) or 5
    love.math.setRandomSeed(seed)
    math.randomseed(seed)
    H.install()

    -- main.lua, then this mod at its end, then the game starts itself (as in the game)
    assert(loadstring(H.readFile(H.VANILLA .. "/main.lua"), "@main.lua"))()
    for k, v in pairs(_G) do
        if type(k) == "string" and k:match("^steam") and type(v) == "function" then _G[k] = function() end end
    end
    local toml = H.readFile(BASE .. "qm.toml")
    for name in toml:gmatch('require%("includes/mods/germanSide/(%w+)"%)') do
        assert(loadfile(BASE .. "script_" .. name .. ".lua"), "script_" .. name)()
    end
    love.load()
    local G = germanSide
    -- (the main menu has one switch: it turns the campaign and Classic, script_warPages.lua P.side)
    local campaignOnly = G.chooseCampaign
    local function choose(side)
        if not campaignOnly(side) then return false end
        G.choose(side, true)
        return true
    end
    G.makeGunPictures = function() return true end -- (no pictures here; without them no gun is swapped)
    local function frames(n, dt) for _ = 1, n do love.update(dt or 1 / 30) end end
    -- to the main menu, past the logo
    menuPage, player.gameState = 1, 1
    frames(2)

    local function onDisk() return assert(loadstring(H.saves[SLOT]))() end
    local function squadNames()
        local list = {}
        for i = 1, 6 do list[i] = player.deployedTroops[i].name end
        return table.concat(list, ",")
    end

    -- ---------------------------------------------------------------- choosing
    check(G.campaignSide() == "us" and not G.active(), "the game opens as the American campaign, the mod idle")
    local usNames, usGarand = squadNames(), player.deployedTroops[1].weapon.tag
    player.experience, player.kills = 1234, 77
    player.ribs = { 28 }
    player.option_volume, player.maxWave = 3, 42
    local recruitText = specTxt_
    check(choose("german"), "the German campaign is chosen")
    frames(2)
    check(G.campaignSide() == "german" and G.active(), "and it is the one played")
    check(player.gainz == 2 and player.dayz == 2 and player.landed == 1, "it starts after Omaha: " .. player.gainz)
    -- (a battle condition can give a new profile 100 XP: bcModXpGift)
    check(player.experience <= 100 and #player.ribs == 0, "a career of its own: " .. tostring(player.experience)
        .. " xp, ribbons " .. table.concat(player.ribs, ","))
    check(player.option_volume == 3 and player.maxWave == 0 and player.gsMirror.maxWave == 42, "the options are shared, the American Classic numbers kept aside")
    check(squadNames() ~= usNames, "other men: " .. squadNames())
    check(specTxt_ ~= recruitText and officer_skillText_3:match("Panzer IV"), "German texts")
    local disk = onDisk()
    check(disk.gsCampaign == nil and disk.gsCampaignSide == "german" and disk.experience == 1234 and disk.gainz == 1,
        "on disk the American campaign is the save itself")
    check(type(disk.gsOtherCampaign) == "table" and disk.gsOtherCampaign.gsCampaign == "german"
        and disk.gsOtherCampaign.gsOtherCampaign == nil, "and carries the German one, once")

    -- ---------------------------------------------------------------- a battle
    menu_campaignButton()
    check(menuPage == 6, "the briefing opens: page " .. tostring(menuPage))
    local bc = {}
    for i = 1, 3 do bc[i] = player.bc[i].id end
    menu_goButton()
    check(player.gameState == 0 and player.gameType == 0 and player.ui_gameStarted == 1, "the battle starts")
    for i = 1, 3 do check(player.bc[i].id == bc[i], "with the conditions of the briefing") end
    frames(60)
    local G98, okGuns, usGuns, enemies = 0, true, true, 0
    for i, d in ipairs(player.deployedTroops) do
        if i <= 6 then
            if G.OWN_GUNS[d.weapon.tag] then okGuns = false end
            if d.weapon.tag == "g98" then G98 = G98 + 1 end
            check(d.maxHealth >= 70 and not d.gsReversed, "a German has the game's full health: " .. d.maxHealth)
        elseif d.faction == "axis" and d.dead == 0 then
            enemies = enemies + 1
            if d.gsReversed then usGuns = false end
            if G.ENEMY_GUNS[d.weapon.tag] then usGuns = false end
        end
    end
    check(okGuns, "your men carry German guns (" .. G98 .. " Gewehr 98)")
    check(usGuns and enemies >= 15, "the Americans theirs, by the game's own numbers: " .. enemies)
    check(player.deployedTroops[1].x < 1500, "at the start line")

    -- the rifleman's gun, the officer's tank, a call: the game's own ways
    local man = player.deployedTroops[2]
    man.spec = ""
    man.promo = 1
    specID = man.id
    specClick("rifle")
    frames(1)
    check(man.spec == "rifle" and man.weapon.tag == "k98", "a rifleman starts with a Kar98k: " .. tostring(man.weapon.tag))
    local prompt, ranger = mousePrompt, man.ranger
    man.ranger, mousePrompt, playerSkillNbr = 0, 27, 1
    local skill = player.skill[1]
    player.skill[1] = { id = 19, name = "x", rarity = 1, timer = 0, use = 0 }
    buttoned = 0
    troopClick(man.id)
    frames(1)
    buttoned = 0
    check(man.ranger == 1 and man.weapon.tag == "g43", "Sturmausbildung gives him the G43 it promises: " .. tostring(man.weapon.tag))
    man.ranger, mousePrompt, player.skill[1] = ranger, prompt, skill
    weaponCreator(man.weapon, "k98")
    for i, tag in ipairs({ "svt40", "g43", "fg42" }) do
        man.promo, specID = 1, man.id
        check(weaponTextSelector() == "weaponText_" .. tag, "upgrade " .. i .. " is offered as " .. tag .. ": " .. weaponTextSelector())
        weaponSelectButton()
        frames(1)
        check(man.weapon.tag == tag and man.weaponUpgrade == i, "upgrade " .. i .. " gives it: " .. tostring(man.weapon.tag))
    end
    local officer = player.deployedTroops[3]
    officer.spec, officer.weaponUpgrade, officer.promo, specID = "officer", 2, 1, officer.id
    weaponSelectButton()
    frames(1)
    check(officer.weapon.tag == "stg44", "an officer's last gun is the StG 44 (script_warGuns.lua): " .. tostring(officer.weapon.tag))
    do -- your own Volkssturm is announced as what it is, a line of the game's about the attackers still as Americans
        local plain = G.americanAnnouncement
        local asked = 0
        G.americanAnnouncement = function(text) asked = asked + 1 return plain(text) end
        anounceStuff(clownTxt)
        anounceStuff(firstTxt)
        anounceStuff("The SS are attacking!")
        check(asked == 0 and clownTxt:find("Volkssturm"), "ours stay as written: " .. asked)
        anounceStuff(missTxt)
        anounceStuff("Too close to German HQ \n Defense force mobilized!!")
        check(asked == 2, "the game's are translated: " .. asked .. ", " .. tostring(missTxt))
        G.americanAnnouncement = plain
    end
    local before = #player.deployedVehicles
    spawnStuart()
    local tank = player.deployedVehicles[#player.deployedVehicles]
    check(#player.deployedVehicles == before + 1 and tank.tag == "panzer4" and tank.faction == "allied", "the officer's tank is a Panzer IV")
    check(G.radioCall({ callID = 2, x = 100, y = 100 }) == false, "a campaign keeps the game's own calls")
    check(G.ownReinforcements() == false or not G.ownReinforcements(), "no reinforcement bar")
    local troops = #player.deployedTroops
    local ran, err = pcall(frames, 900)
    check(ran, "30 s of battle: " .. tostring(err))
    check(#player.deployedTroops - troops < 25, "no crowd or blitz of Classic's: +" .. (#player.deployedTroops - troops))

    -- ---------------------------------------------------------------- saved half way, loaded again
    local names, health = squadNames(), player.deployedTroops[1].health
    check(ProfileStore.save(SLOT, player), "saved in the middle of a battle")
    check(player.gsCampaign == "german" and type(player.gsOtherCampaign) == "table", "the live campaign keeps its fields")
    local loaded = ProfileStore.load(SLOT)
    check(loaded.gsCampaign == "german" and loaded.ui_gameStarted == 1 and loaded.gainz == 2, "it loads as the German campaign, battle and all")
    check(loaded.deployedTroops[1].name == names:match("^[^,]+") and loaded.deployedTroops[1].health == health, "with the same men")
    check(#loaded.deco == #player.deco and #loaded.particles > 0 == (#player.particles > 0), "and the same field")
    check(loaded.gsOtherCampaign.experience == 1234, "the American one rides along")
    player = loaded
    frames(30)

    -- ---------------------------------------------------------------- won
    local function win()
        for _ = 1, 150 do
            if player.gameState ~= 0 then break end
            for i = 1, 6 do
                local d = player.deployedTroops[i]
                if d.dead == 0 then d.health, d.x, d.targetx = d.maxHealth, player.endLine + 60, player.endLine + 60 end
            end
            frames(1)
        end
    end
    for i = 1, 6 do
        local d = player.deployedTroops[i]
        if d.dead == 0 then d.health, d.onFire, d.retreating = d.maxHealth, 0, 0 end
    end
    win()
    local standing = 0
    for i = 1, 6 do if player.deployedTroops[i].dead == 0 then standing = standing + 1 end end
    -- (a mission won at the first try is worth two days: urb_engine.lua ~38729)
    check(player.gameState == 1 and menuPage == 4 and player.gainz == 4, string.format(
        "a won mission moves the war on: day %d, state %s, page %s, %d standing (squadSize %d), first at %d of %d", player.gainz,
        tostring(player.gameState), tostring(menuPage), standing, squadSize(), player.deployedTroops[1].x, player.endLine))
    check(onDisk().gsOtherCampaign.gainz == 4 and onDisk().gainz == 1, "saved, the American war where it was")
    menu_backButton()
    frames(2)
    check(menuPage == 6, "back on the war's pages, page " .. tostring(menuPage))
    menuPage = 1
    frames(2)

    -- ---------------------------------------------------------------- the other side and back
    check(choose("us") and player.maxWave == 42, "back to the American campaign")
    frames(2)
    check(not G.active() and player.gainz == 1 and player.experience == 1234 and player.kills == 77, "it is as it was left")
    check(squadNames() == usNames and player.deployedTroops[1].weapon.tag == usGarand, "the same men, the same guns")
    check(specTxt_ == recruitText, "the game's own texts")
    check(#player.ribs == 1 and player.ribs[1] == 28, "its own ribbons")
    check(onDisk().gsCampaignSide == nil and onDisk().gsCampaign == nil and onDisk().gsOtherCampaign.gainz == 4, "and on disk")
    check(ProfileStore.load(SLOT).gsCampaign == nil, "it loads as the American one")
    check(choose("german"), "and to the German one again")
    frames(2)
    check(G.campaignSide() == "german" and player.gainz == 4, "as it was left")

    -- ---------------------------------------------------------------- Classic and Mazocore from it
    menu_classicButton()
    check(player.gameType == 1 and player.gsCampaign == nil and G.active(), "Classic opens as itself, on the same side")
    player.maxWave = 60
    menuPage = 13
    menu_backButton()
    frames(2)
    check(menuPage == 1 and G.campaignSide() == "german" and player.gainz == 4, "and leads back to the German campaign")
    menu_mazocoreButton()
    local opened = player.mazocore ~= nil or menuPage == 28 or menuPage ~= 1
    check(opened, "Mazocore opens: page " .. tostring(menuPage))
    if Mazocore.start then pcall(Mazocore.start, false) end
    check(not (player.mazocore and G.active()), "never as the Germans")
    if player.mazocore then Mazocore.leave() else menuPage = 1 end
    frames(2)
    check(G.campaignSide() == "german" and player.gainz == 4, "and leads back too")

    -- ---------------------------------------------------------------- the options
    menuPage = 8
    op_resetCampaingButton()
    check(player.gsCampaign == "german" and player.gainz == 2 and player.landed == 1, "a reset starts the German war again, past Omaha")
    check(player.gsOtherCampaign.experience == 1234 and onDisk().experience == 1234, "and leaves the American one alone")
    op_resetBothButton()
    local classic = assert(loadstring(H.saves["saveMNB2.lua"]))()
    check(classic.gsCampaign == nil and classic.gsOtherCampaign == nil, "the Classic save never carries a campaign")
    menuPage = 1
    frames(2)

    -- ---------------------------------------------------------------- what the save survives
    -- written as it is in memory (co-op 1.9.0 and before, closing the game)
    player.experience, player.saveRevision = 555, onDisk().saveRevision + 1
    H.saves[SLOT] = require("includes/ser")(player)
    local p = ProfileStore.load(SLOT)
    check(p.gsCampaign == "german" and p.experience == 555 and p.gsOtherCampaign.experience == 1234, "a save written raw loads whole: "
        .. tostring(p.gsCampaign) .. " " .. tostring(p.experience) .. " " .. type(p.gsOtherCampaign))
    player = p
    player.gameState = 1
    check(ProfileStore.save(SLOT, player) and onDisk().gsCampaign == nil and onDisk().experience == 1234, "and is put right by the next save")
    -- the German campaign broken: the American one opens, the broken one is kept
    local broken = onDisk()
    broken.gsOtherCampaign.deployedTroops = nil
    H.saves[SLOT] = require("includes/ser")(broken)
    p = ProfileStore.load(SLOT)
    check(type(p) == "table" and p.gsCampaign == nil and p.experience == 1234 and type(p.gsOtherCampaign) == "table",
        "a broken German campaign: the American one opens")
    -- a save that can't be written: nothing lost in memory
    local write = love.filesystem.write
    love.filesystem.write = function() return false, "disk full" end
    check(not ProfileStore.save(SLOT, player) and player.gsCampaign == "german" and player.gsOtherCampaign.experience == 1234,
        "a failed save leaves both campaigns in memory")
    check(not G.chooseCampaign("us") and G.campaignSide() == "german", "and no switch on one")
    love.filesystem.write = write

    -- the end of the war: it starts again past the landing
    player.gainz, player.dayz, player.landed, menuPage = 1, 1, 0, 1
    player.ui_gameStarted = 0
    frames(1)
    check(player.gainz == 2 and player.landed == 1, "a war begun again skips the landing too")

    -- ---------------------------------------------------------------- the rest of the war
    for _, day in ipairs({ 6, 30, 64, 75, 95, 120, 150, 175, 200, 225, 245, 280, 310, 325 }) do
        menuPage, player.gameState = 1, 1
        player.gainz, player.dayz, player.ui_mapReset, player.ui_gameStarted = day, day, 1, 0
        local okDay, why = pcall(function()
            clearNPCs(); bcReset(); setNewBc()
            for i = 1, 6 do
                player.deployedTroops[i] = {}
                createAlliedSoldier(player.deployedTroops[i])
            end
            menu_campaignButton()
            menu_goButton()
            assert(player.gameState == 0, "no battle")
            frames(150)
        end)
        check(okDay, "day " .. day .. ": " .. tostring(why))
        local d = player.deployedTroops[1]
        check(d.weapon.tag == "g98" or not G.OWN_GUNS[d.weapon.tag], "day " .. day .. ": German guns, " .. tostring(d.weapon.tag))
    end
    player.gameState = 1

    say(string.format("campaignGame: %d passed, %d failed", passes, fails))
    love.event.quit(fails == 0 and 0 or 1)
end
