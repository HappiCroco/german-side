-- germanSide group -> job reinforcements:  lovec germanSide/tests/reinforcements
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    function randNbr(n) return math.random(n) end
    function weaponCreator(w, tag) w.tag = tag end
    function buffer(d, kind) d.buff[#d.buff + 1] = { buffType = kind } end
    function mnb2ReinfButton() mnb2MenuDisplay = 1 end
    function mnb2CallParaButton() end
    function mnb2CallSargeButton() end
    function displayMNB2() end
    function love.update() end
    Button = { new = function(x, y, w, h, label, status, over, tip) return { X = x, label = label, tip = tip } end }
    -- ribbon 61 (War Effort / Kriegsverdienstmedaille): the game's own check and its
    -- 1-in-100 "cost cancelled" roll; warEffortRoll forces the roll's outcome
    local said, warEffortRoll = {}, false
    function hasRib(n) for _, r in ipairs(player.ribs) do if r == n then return true end end return false end
    function checkRibCondition(n)
        if not hasRib(n) and n == 61 and player.mnb2DeployedTotal >= 100 then player.ribs[#player.ribs + 1] = 61 end
    end
    function anounceStuff(text) said[#said + 1] = text end
    -- the game's recruit, cut down (mnb2.lua mnb2CallReinfButton): US numbers, the TP, menu closed
    function mnb2CallReinfButton(kind, cost)
        if player.tp >= cost then
            player.mnb2DeployedTotal = player.mnb2DeployedTotal + 1
            checkRibCondition(61)
            table.insert(player.deployedTroops, { faction = "allied", playerControlled = 1, tag = "allied", spec = kind,
                maxHealth = 100, health = 100, skill = 31, morale = 30, maxMorale = 100, speed = 85,
                detectRange = 1000, frags = 0, buff = {}, weapon = { tag = "m1" }, y = 500, targety = 500 })
            if hasRib(61) and warEffortRoll then
                anounceStuff("Cost cancelled by War Effort ribbon")
            else
                player.tp = player.tp - cost
            end
            player.mnb2vcDeploy = player.mnb2vcDeploy + 1
        end
        mnb2MenuDisplay = 0
    end
    germanSide = { active = function() return player.gameType == 1 and player.gsSide == "german" end }
    assert(loadfile(BASE .. "script_hardMode.lua"))()
    assert(loadfile(BASE .. "script_reinforcements.lua"))()
    local G = germanSide

    player = { gameType = 1, gsSide = "german", mnb2SubGame = 0, tp = 20, deployedTroops = {}, screenx = 0, screeny = 0,
        mnb2vcDeploy = 0, mnb2DeployedTotal = 0, ribs = {} }
    local function bar()
        buttons = {}
        G.reinfButtons()
        local labels = {}
        for _, b in ipairs(buttons) do labels[#labels + 1] = b.label end
        return labels
    end
    local function press(label) _G[label .. "Button"]() end
    local function last() return player.deployedTroops[#player.deployedTroops] end
    -- buy a squad: its first man (the one you chose) and how many came
    local function buy(group, job)
        local before = #player.deployedTroops
        mnb2ReinfButton(); press("gsReinfGroup_" .. group); press("gsReinfJob_" .. job)
        return player.deployedTroops[before + 1], #player.deployedTroops - before
    end

    mnb2ReinfButton()
    check(mnb2MenuDisplay == G.GS_MENU, "the reinforcements button opens our bar on the German side")
    local labels = bar()
    check(#labels == #G.GROUPS + 3, "groups, paradrop, Sarge and back on the first bar")
    for _, l in ipairs(labels) do check(type(_G[l .. "Button"]) == "function", "a function for " .. l) end

    press("gsReinfGroup_ss")
    labels = bar()
    check(G.openGroupId() == "ss" and mnb2MenuDisplay == G.GS_MENU + 7 and #labels == #G.JOBS + 2,
        "SS opens the job bar (menu 44 + its place, 7)")
    check(buttons[3].tip:find("SS Pionier") and buttons[3].tip:find("2 more") and buttons[3].tip:find("3 TP"),
        "the job's tooltip names the squad and the price: " .. buttons[3].tip)
    press("gsReinfJob_engy")
    local d = player.deployedTroops[1]
    check(#player.deployedTroops == 3 and d.spec == "engy" and d.gsGroup == "ss" and player.tp == 17, "an SS pioneer and two more SS for 3 TP")
    check(d.pinResist == 25, "SS are harder to pin (25)")
    check(d.maxHealth == 95 and d.skill == 25 and d.morale == 95, "SS numbers on the German ones: 95 health, skill 25, morale 95")
    check(d.gsReversed and G.openGroupId() == nil and mnb2MenuDisplay == 0, "turned once, bar closed")
    local extra = player.deployedTroops[2]
    check(extra.gsGroup == "ss" and extra.gsReversed and extra.maxHealth == 95 and extra.y ~= d.y, "the other man: SS too, beside him")
    check(extra.spec ~= "officer" and extra.spec ~= "sniper" and extra.spec ~= "mortarMan", "the other man is never an officer, sniper or mortar")
    check(player.mnb2vcDeploy == 1, "the squad is one deploy toward the VC")

    local n
    d, n = buy("volks", "rifle")
    check(n == 3 and player.tp == 16 and d.maxHealth == 25 and d.morale == 25 and d.gsGroup == "volks", "3 Volkssturm for 1 TP: 25 health")

    d, n = buy("brand", "medic")
    check(n == 2 and player.tp == 12 and d.frags == 9999 and d.pinResist == 50 and d.spec == "medic",
        "a Brandenburger medic and one more for 4 TP: endless grenades, pin resistance 50")

    local brandGun = d.weapon.tag
    check(brandGun == "mp40" or brandGun == "stg44" or brandGun == "m38", "the Brandenburger medic carries the group's gun, not the plain rifle: " .. brandGun)

    d, n = buy("luft", "comms")
    check(n == 2 and player.tp == 11 and d.buff[1] and d.buff[1].buffType == "hold fast" and d.buff[1].buffTimer == 999,
        "Luftwaffe radio man and one more for 1 TP, hold fast")
    local paid = { g43 = true, m38 = true, mp40 = true, stg44 = true } -- the game's Luftwaffe guns
    for _ = 1, 50 do -- over many squads: everyone but an MG gunner has the group's gun
        local before = #player.deployedTroops
        player.tp = 20
        buy("luft", "comms")
        for i = before + 1, #player.deployedTroops do
            local s = player.deployedTroops[i]
            check(paid[s.weapon.tag] or s.spec == "gunner", "a Luftwaffe " .. s.spec .. " with " .. s.weapon.tag)
        end
    end
    player.tp = 11

    d, n = buy("feld", "rifle")
    check(n == 2 and player.tp == 9 and d.weapon.tag == "mp41" and d.maxHealth == 150, "two Feldgendarmen for 2 TP: MP 41, 150 health")

    d, n = buy("jager", "sniper")
    check(n == 3 and player.tp == 6 and d.spec == "sniper", "a Jäger sniper and two more for 3 TP")
    check(d.weapon.tag == "m1", "a sniper keeps the job's own gun (the game's sniper rifle)")
    local jagerGuns = {}
    for _ = 1, 300 do
        local s = { weapon = { tag = "m1" }, maxHealth = 50, health = 50, skill = 9, morale = 50, maxMorale = 100,
            speed = 85, detectRange = 1000, buff = {} }
        G.applyGroup(s, G.GROUP.jager, "rifle")
        jagerGuns[s.weapon.tag] = (jagerGuns[s.weapon.tag] or 0) + 1
    end
    check(jagerGuns.g33 and jagerGuns.mp40 and jagerGuns.fg42 and not jagerGuns.m1 and jagerGuns.g33 > jagerGuns.fg42,
        "Jäger: mostly G33/40, some MP 40, a few FG 42, never the plain rifle")
    check(player.mnb2vcDeploy == 56, "56 squads, 56 deploys")

    -- each group's skill level for the game's typical rifleman (31 -> the plain German 15)
    local want = { volks = 10, wehr = 15, luft = 13, jager = 18, fj = 22, feld = 10, ss = 25, brand = 30 }
    for id, level in pairs(want) do
        local s = { weapon = { tag = "m1" }, maxHealth = 50, health = 50, skill = 15, morale = 50, maxMorale = 100,
            speed = 85, detectRange = 1000, buff = {} }
        G.applyGroup(s, G.GROUP[id], "rifle")
        check(s.skill == level, id .. " rifleman: skill " .. level .. ", got " .. s.skill)
    end
    local medic = { weapon = { tag = "m1" }, maxHealth = 50, health = 50, skill = 7, morale = 50, maxMorale = 100, buff = {} }
    G.applyGroup(medic, G.GROUP.brand, "medic")
    check(medic.skill == 14, "a Brandenburger medic: twice the plain medic's 7, still below his riflemen")

    -- the Marschallstab des Volkssturms (ribbon 302): morale no longer halved, 70% for a better gun
    local function volksGuns()
        local better, morale = 0, nil
        for _ = 1, 2000 do
            local v = { weapon = { tag = "m1" }, maxHealth = 50, health = 50, skill = 15, morale = 50, maxMorale = 100, buff = {} }
            G.applyGroup(v, G.GROUP.volks, "rifle")
            if v.weapon.tag ~= "m1" then better = better + 1 end
            morale = v.morale
        end
        return better / 2000, morale
    end
    local share, morale = volksGuns()
    check(share > 0.35 and share < 0.45 and morale == 25, "Volkssturm: 40% better guns, morale halved: " .. share)
    G.OFFICER_RIBS = { volks = 302 }
    G.hasOfficerRib = function(n) return n == 302 end
    share, morale = volksGuns()
    check(share > 0.65 and share < 0.75 and morale == 50, "with the Volkssturm marshal's ribbon: 70%, morale whole: " .. share)
    G.OFFICER_RIBS, G.hasOfficerRib = nil, nil

    -- the extras' jobs, over many rolls: mostly riflemen
    local counts = {}
    for _ = 1, 2000 do local j = G.extraJob(); counts[j] = (counts[j] or 0) + 1 end
    check(counts.rifle > 1350 and counts.rifle < 1650 and counts.gunner and counts.medic and counts.at, "extras: about 75% riflemen")

    local count = #player.deployedTroops
    player.tp = 3
    buy("ss", "sniper")
    check(#player.deployedTroops == count and player.tp == 3, "not enough TP: nobody comes, nothing taken")

    -- ribbon 61's "cost cancelled": only for the man you pay for, never for the free ones
    local realHasRib, realCheck = hasRib, checkRibCondition
    player.ribs, player.tp, warEffortRoll = { 61 }, 5, true
    d, n = buy("volks", "rifle")
    check(n == 3 and player.tp == 5 and #said == 1, "War Effort: the Volkssturm squad free, said once (not for its two free men): " .. #said)
    said = {}
    G.enlistFree("wehr", "rifle")
    check(#said == 0, "an officer's free man: no War Effort message")
    check(hasRib == realHasRib and checkRibCondition == realCheck, "the game's hasRib and checkRibCondition back after a free man")
    player.ribs, player.mnb2DeployedTotal, warEffortRoll = {}, 200, false
    G.enlistFree("wehr", "rifle")
    check(#player.ribs == 1 and player.ribs[1] == 61, "a free man still earns ribbon 61 once, not twice")
    G.enlistFree("wehr", "rifle")
    check(#player.ribs == 1, "and never hands it out again")
    said = {}

    -- back steps out a level at a time
    mnb2ReinfButton(); press("gsReinfGroup_jager"); press("gsReinfBack")
    check(G.openGroupId() == nil and mnb2MenuDisplay == G.GS_MENU, "back from the jobs to the groups")
    press("gsReinfBack")
    check(mnb2MenuDisplay == 0, "back from the groups closes the bar")

    -- every price
    for _, g in ipairs(G.GROUPS) do for _, j in ipairs(G.JOBS) do
        local p = G.price(g.id, j.id)
        check(p >= 1 and p <= 5, "price " .. g.id .. " " .. j.id .. " = " .. p)
    end end

    -- the Sarge: the super Jäger
    table.insert(player.deployedTroops, { faction = "allied", playerControlled = 1, tag = "sarge", spec = "sarge",
        maxHealth = 125, health = 125, skill = 35, morale = 30, maxMorale = 100, speed = 85, detectRange = 1000, buff = {}, weapon = { tag = "tommy" } })
    love.update(0.1); love.update(0.1)
    d = last()
    check(d.maxHealth == 103 and d.skill == 35 and d.speed == 95 and d.detectRange == 2000 and d.weapon.tag == "tommy",
        "the Sarge: German numbers, then the Jäger's and more, once")

    -- the US side keeps the game's bar
    player.gsSide = "us"
    mnb2ReinfButton()
    check(mnb2MenuDisplay == 1, "US side: the game's own bar")

    print(ok and "reinforcements: all checks pass" or "reinforcements: FAILED")
    love.event.quit(ok and 0 or 1)
end
