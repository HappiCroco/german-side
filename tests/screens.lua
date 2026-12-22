-- German Side in the real game window: steps for the co-op mod's screen test
-- (../mnb-coop/tests/screentest, its header and build.py say how to run it), with and without co-op.
--   STEPS_FILE=<this file> MODS=german-side QM_DUMP=<build.py's folder> lovec <stage>
return function(T)
    local STEPS, check, rested, clickOn = T.STEPS, T.check, T.rested, T.clickOn
    for _, name in ipairs({ "pick", "classic", "campaign", "battle", "globals" }) do T.ORDER[#T.ORDER + 1] = name end
    if T.coop then T.ORDER[#T.ORDER + 1] = "together" end

    local function toMenu()
        if player.gameState == 0 then
            pause = 0
            pause_optionButton()
        end
        menuPage = 1
        rested()
    end

    -- MOD SETTINGS > German Side > the option's right half, then back to the main menu
    local function pick(label)
        toMenu()
        clickOn("menu_modOptions")
        rested()
        local menu = QM.Menu
        for i, id in ipairs(menu.modList) do
            if id == "german-side" and #menu.modList > 1 then clickOn("qm_tab_" .. i) rested() end
        end
        check(menu.modList[menu.activeModIndex] == "german-side", "the German Side page is up")
        for i, opt in ipairs((menu.getPagedOptions("german-side"))) do
            if opt.label == label then clickOn("qm_opt_" .. i) end
        end
        T.move(640, 660)
        T.shot("options")
        rested()
        clickOn("qm_opt_back")
        rested()
        if menuPage ~= 1 then clickOn("menu_back") rested() end
        check(menuPage == 1, "back on the main menu")
    end

    function STEPS.pick()
        toMenu()
        T.shot("main-menu")
        pick("Play Classic as")
        check(germanSide.chosenSide() == "german", "Play Classic as: the Wehrmacht is chosen")
    end

    function STEPS.classic()
        toMenu()
        if germanSide.chosenSide() ~= "german" then pick("Play Classic as") end
        clickOn("menu_classic")
        rested()
        check(menuPage == 13, "Classic's mode select")
        T.shot("classic-modes")
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the battle", 20, function() return player.gameState == 0 end)
        check(germanSide.active(), "it is a German battle")
        T.seconds(4)
        T.shot("classic-battle")
        for _, b in ipairs(buttons) do
            if b.label == "mnb2Reinf" or b.label:match("^gsReinf") then clickOn(b.label) break end
        end
        T.seconds(1)
        T.shot("classic-reinforcements")
        love.keypressed("space", "space", false)
        T.frames(5)
        clickOn("pause_option")
        rested()
        check(player.gameState ~= 0 and menuPage == 1, "saved, and back on the main menu")
        clickOn("menu_career")
        rested()
        T.shot("career")
        clickOn("menu_back")
        rested()
    end

    function STEPS.campaign()
        toMenu()
        pick("Play Campaign as")
        check(germanSide.campaignSide() == "german", "Play Campaign as: the German campaign is in")
        T.shot("main-menu-german")
        clickOn("menu_squad")
        rested()
        T.shot("squad")
        clickOn("menu_back")
        rested()
        clickOn("menu_campaign")
        rested()
        T.shot("briefing")
    end

    function STEPS.battle()
        toMenu()
        if germanSide.campaignSide() ~= "german" then pick("Play Campaign as") end
        clickOn("menu_campaign")
        rested()
        clickOn("menu_go")
        T.untilTrue("the mission", 20, function() return player.gameState == 0 end)
        T.seconds(5)
        T.shot("campaign-battle")
        toMenu()
        pick("Play Campaign as")
        check(germanSide.campaignSide() == "us", "and back to the American campaign")
    end

    -- the co-op lobby with German Side: the side switch on the Classic tile, a German co-op battle
    function STEPS.together()
        local lobby = T.coop.lobby
        T.toLobby()
        T.shot("lobby")
        clickOn("coopSide_german")
        rested()
        check(lobby.side() == "german", "the lobby's switch picks the Germans")
        T.move(640, 690)
        T.shot("lobby-german")
        clickOn("coopTab_classic")
        rested()
        T.shot("coop-modes")
        clickOn("mnb2SubDeploy1")
        T.untilTrue("the co-op battle", 20, function() return player.gameState == 0 end)
        check(germanSide.active(), "a German co-op battle")
        T.seconds(4)
        T.shot("coop-battle")
        T.toLobby()
        clickOn("coopTab_options")
        rested()
        T.shot("coop-options")
        clickOn("qm_opt_back")
        rested()
        check(menuPage == lobby.getPage(), "Back from the options returns to the lobby")
    end
end
