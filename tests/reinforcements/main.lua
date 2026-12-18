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
    -- buy: the Wehrmacht man from the first page, a squad through the squads' page; its first man
    -- (the one you chose) and how many came
    local function buy(group, job)
        local before = #player.deployedTroops
        mnb2ReinfButton()
        if group ~= "wehr" then press("gsReinfGroup_squads") end
        press("gsReinfGroup_" .. group); press("gsReinfJob_" .. job)
        return player.deployedTroops[before + 1], #player.deployedTroops - before
    end

    mnb2ReinfButton()
    check(mnb2MenuDisplay == G.GS_MENU, "the reinforcements button opens our bar on the German side")
    local labels = bar()
    check(#labels == 5 and labels[1] == "gsReinfGroup_wehr" and labels[2] == "gsReinfGroup_squads",
        "the first page: Wehrmacht, Squads, paradrop, Sarge and back")
    for _, l in ipairs(labels) do check(type(_G[l .. "Button"]) == "function", "a function for " .. l) end
    press("gsReinfGroup_squads")
    labels = bar()
    check(mnb2MenuDisplay == G.SQUADS_MENU and #labels == #G.GROUPS - 1 + 1 and labels[1] == "gsReinfGroup_volks",
        "the squads' page: every group but the Wehrmacht, and back")
    check(buttons[2].tip:find("Luftwaffe, 3 men for the price of one") and buttons[2].tip:find("2 TP %+ the job"),
        "a squad's tooltip: its men, its price: " .. buttons[2].tip)

    press("gsReinfGroup_ss")
    labels = bar()
    check(G.openGroupId() == "ss" and mnb2MenuDisplay == G.GS_MENU + 9 and #labels == 5 + 2,
        "SS opens the job bar (menu 44 + its place, 9): rifleman, medic, officer, pioneer, radio man")
    check(buttons[4].tip:find("SS Pionier") and buttons[4].tip:find("2 more") and buttons[4].tip:find("5 TP"),
        "the job's tooltip names the squad and the price: " .. buttons[4].tip)
    -- the tooltip goes where the game puts its own bar's (mnb2MouseOver), not next to the mouse
    mouseOverText, mnb2MouseOver = buttons[4].tip, ""
    G.fixTooltip()
    check(mouseOverText == "" and mnb2MouseOver == G.TOOLTIP_GLOBAL and _G[G.TOOLTIP_GLOBAL] == buttons[4].tip,
        "the job's tooltip moved to the game's fixed tooltip place")
    mouseOverText, mnb2MouseOver = "Some soldier's text", ""
    G.fixTooltip()
    check(mouseOverText == "Some soldier's text" and mnb2MouseOver == "", "other tooltips left alone")
    press("gsReinfJob_engy")
    local d = player.deployedTroops[1]
    check(#player.deployedTroops == 3 and d.spec == "engy" and d.gsGroup == "ss" and player.tp == 15, "an SS pioneer and two more SS for 5 TP (4 + 1)")
    check(d.pinResist == 25, "SS are harder to pin (25)")
    check(d.maxHealth == 140 and d.health == 140 and d.skill >= 22 and d.skill <= 28 and d.morale == 95,
        "SS numbers on the German ones: 140 health (the game's SS +45 twice), skill 22-28, morale 95")
    check(d.gsReversed and G.openGroupId() == nil and mnb2MenuDisplay == 0, "turned once, bar closed")
    local extra = player.deployedTroops[2]
    check(extra.gsGroup == "ss" and extra.gsReversed and extra.maxHealth == 140 and extra.y ~= d.y, "the other man: SS too, beside him")
    check(extra.spec ~= "officer" and extra.spec ~= "sniper" and extra.spec ~= "mortarMan", "the other man is never an officer, sniper or mortar")
    check(player.mnb2vcDeploy == 1, "the squad is one deploy toward the VC")

    local n
    d, n = buy("volks", "rifle")
    check(n == 3 and player.tp == 14 and d.maxHealth == 25 and d.morale == 25 and d.gsGroup == "volks", "3 Volkssturm for 1 TP: 25 health")

    d, n = buy("brand", "medic")
    check(n == 2 and player.tp == 10 and d.frags == 9999 and d.pinResist == 50 and d.spec == "medic",
        "a Brandenburger medic and one more for 4 TP: endless grenades, pin resistance 50")

    local brandGun = d.weapon.tag
    check(brandGun == "mp40" or brandGun == "stg44" or brandGun == "m38", "the Brandenburger medic carries the group's gun, not the plain rifle: " .. brandGun)

    player.tp = 20
    d, n = buy("luft", "comms")
    check(n == 3 and player.tp == 17 and d.buff[1] and d.buff[1].buffType == "hold fast" and d.buff[1].buffTimer == 999,
        "Luftwaffe radio man and two more for 3 TP (2 + 1), hold fast")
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
    local feldGuns = { mp41 = true, mp40 = true, m38 = true, g43 = true, stg44 = true, g33 = true }
    check(n == 2 and player.tp == 9 and feldGuns[d.weapon.tag] and d.maxHealth == 150,
        "two Feldgendarmen for 2 TP: a gun from their list, 150 health: " .. tostring(d.weapon.tag))

    d, n = buy("wehr", "sniper")
    check(n == 1 and player.tp == 6 and d.spec == "sniper", "one Wehrmacht sniper, alone, for 3 TP")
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
    check(player.mnb2vcDeploy == 56, "56 purchases, 56 deploys")

    -- each group's skill: a plain roll in its range, whatever the game rolled before
    local want = { volks = { 7, 13 }, wehr = { 12, 18 }, vg = { 10, 16 }, luft = { 10, 16 }, jager = { 15, 21 },
        fj = { 19, 25 }, feld = { 7, 13 }, ss = { 22, 28 }, brand = { 27, 33 } }
    for id, range in pairs(want) do
        local lo, hi = 99, 0
        for _ = 1, 500 do
            local s = { weapon = { tag = "m1" }, maxHealth = 50, health = 50, skill = 60, morale = 50, maxMorale = 100,
                speed = 85, detectRange = 1000, buff = {} }
            G.applyGroup(s, G.GROUP[id], "rifle")
            lo, hi = math.min(lo, s.skill), math.max(hi, s.skill)
        end
        check(lo == range[1] and hi == range[2], id .. " rifleman: skill " .. range[1] .. "-" .. range[2] .. ", got " .. lo .. "-" .. hi)
    end
    local medic = { weapon = { tag = "m1" }, maxHealth = 50, health = 50, skill = 7, morale = 50, maxMorale = 100, buff = {} }
    G.applyGroup(medic, G.GROUP.brand, "medic")
    check(medic.skill >= 14 and medic.skill <= 17, "a Brandenburger medic: half his group's 27-33, below his riflemen")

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

    -- the extras' jobs: a 1-in-100 die first, then the job table (75% riflemen)
    local counts = {}
    for _ = 1, 20000 do local j = G.extraJob(); counts[j] = (counts[j] or 0) + 1 end
    local others = 20000 - counts.rifle
    check(others > 20 and others < 90, "extras: about 1 in 400 rolls a job (1% x 25%): " .. others .. " of 20000")
    counts = {}
    G.EXTRA_JOB_DIE = 1 -- the die always 1: the table alone
    for _ = 1, 2000 do local j = G.extraJob(); counts[j] = (counts[j] or 0) + 1 end
    G.EXTRA_JOB_DIE = 100
    check(counts.rifle > 1350 and counts.rifle < 1650 and counts.gunner and counts.medic and counts.at, "the table after the die: about 75% riflemen")

    local count = #player.deployedTroops
    player.tp = 2
    buy("wehr", "mortar")
    check(#player.deployedTroops == count and player.tp == 2, "not enough TP: nobody comes, nothing taken")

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

    -- back steps out a page at a time
    mnb2ReinfButton(); press("gsReinfGroup_squads"); press("gsReinfGroup_jager"); press("gsReinfBack")
    check(G.openGroupId() == nil and mnb2MenuDisplay == G.SQUADS_MENU, "back from a squad's jobs to the squads")
    press("gsReinfBack")
    check(mnb2MenuDisplay == G.GS_MENU, "back from the squads to the first page")
    press("gsReinfGroup_wehr"); press("gsReinfBack")
    check(mnb2MenuDisplay == G.GS_MENU, "back from the Wehrmacht's jobs to the first page")
    press("gsReinfBack")
    check(mnb2MenuDisplay == 0, "back from the first page closes the bar")

    -- every price: the group's + the job's
    for _, g in ipairs(G.GROUPS) do for _, j in ipairs(G.JOBS) do
        check(G.price(g.id, j.id) == g.cost + j.extra, "price " .. g.id .. " " .. j.id .. " = " .. G.price(g.id, j.id))
    end end
    -- one Wehrmacht man: 1, 2 or 3 by his job (owner: "a rifleman is like 1, a medic is 1, an
    -- engineer is 2, a signaler is 2, and so on")
    local game = { rifle = 1, medic = 1, crew = 1, officer = 1, engy = 2, comms = 2, at = 2, gunner = 3, sniper = 3, mortar = 3 }
    for job, tp in pairs(game) do
        check(G.price("wehr", job) == tp, "a Wehrmacht " .. job .. ": " .. tp .. " TP, got " .. G.price("wehr", job))
    end
    -- a squad: the price of one of its men
    local groupTP = { wehr = 1, volks = 1, luft = 2, feld = 2, vg = 2, jager = 2, fj = 3, brand = 4, ss = 4 }
    for id, tp in pairs(groupTP) do check(G.GROUP[id].cost == tp, id .. ": " .. tp .. " TP") end
    check(G.GROUP.wehr.men == 1, "the Wehrmacht man comes alone")
    -- the bars in purchase order: the Wehrmacht first, then by price; each group's jobs by price
    check(G.GROUPS[1].id == "wehr", "the Wehrmacht first on the bar")
    for i = 3, #G.GROUPS do
        check(G.GROUPS[i].cost >= G.GROUPS[i - 1].cost, "groups by price: " .. G.GROUPS[i - 1].id .. " then " .. G.GROUPS[i].id)
    end
    for _, g in ipairs(G.GROUPS) do
        for i = 2, #G.JOBS do
            check(G.price(g.id, G.JOBS[i].id) >= G.price(g.id, G.JOBS[i - 1].id),
                "jobs by price for " .. g.id .. ": " .. G.JOBS[i - 1].id .. " then " .. G.JOBS[i].id)
        end
    end

    -- jobs: the Wehrmacht man any; a squad's leader rifleman, medic, pioneer, radio man or officer
    local plain = { rifle = true, medic = true, engy = true, comms = true, officer = true }
    for _, g in ipairs(G.GROUPS) do
        for _, j in ipairs(G.JOBS) do
            local want = g.id == "wehr" or plain[j.id] == true
            check(G.jobAllowed(g.id, j.id) == want, g.id .. " " .. j.id .. ": " .. tostring(want))
        end
    end
    G.EXTRA_JOB_DIE = 1
    for _ = 1, 300 do
        local j = G.extraJob("feld")
        check(j ~= "gunner" and j ~= "at", "a Feldgendarmerie extra is never an MG gunner or Panzerschreck")
    end
    G.EXTRA_JOB_DIE = 100
    mnb2ReinfButton(); press("gsReinfGroup_squads"); press("gsReinfGroup_volks")
    labels = bar()
    local shown = {}
    for _, l in ipairs(labels) do shown[l] = true end
    check(not shown.gsReinfJob_mortar and not shown.gsReinfJob_gunner and shown.gsReinfJob_rifle and #labels == 5 + 2,
        "the Volkssturm's bar shows only the squad jobs")
    player.tp = 20
    count = #player.deployedTroops
    press("gsReinfJob_mortar") -- a click the bar doesn't show (an old menu, a co-op replay)
    check(#player.deployedTroops == count and player.tp == 20, "a Volkssturm mortar can't be bought")
    G.EXTRA_JOB_DIE = 1
    for _ = 1, 300 do check(G.extraJob("volks") ~= "gunner", "a Volkssturm extra is never an MG gunner") end
    G.EXTRA_JOB_DIE = 100
    -- an officer worth buying to fight
    mnb2ReinfButton(); press("gsReinfGroup_wehr")
    d = select(1, (function() local b = #player.deployedTroops; press("gsReinfJob_officer"); return player.deployedTroops[b + 1] end)())
    check(d.spec == "officer" and d.skill >= 17 and d.skill <= 23 and d.maxHealth == 50 and player.tp == 19,
        "a Wehrmacht officer for 1 TP: skill 17-23 (12-18 + 5), no extra health: " .. d.skill .. ", " .. d.maxHealth)
    -- a squad led by an officer: the officer and his men
    player.tp = 20
    d, n = buy("fj", "officer")
    check(n == 3 and d.spec == "officer" and player.tp == 17, "a Fallschirmjäger officer and two more for 3 TP")
    player.tp = 20
    player.tp = 20

    -- the Sarge: the super Jäger
    table.insert(player.deployedTroops, { faction = "allied", playerControlled = 1, tag = "sarge", spec = "sarge",
        maxHealth = 125, health = 125, skill = 35, morale = 30, maxMorale = 100, speed = 85, detectRange = 1000, buff = {}, weapon = { tag = "tommy" } })
    love.update(0.1); love.update(0.1)
    d = last()
    check(d.maxHealth == 103 and d.skill >= 30 and d.skill <= 36 and d.speed == 95 and d.detectRange == 2000 and d.weapon.tag == "tommy",
        "the Sarge: German numbers, then the Jäger's 15-21 +15, once: " .. d.skill)

    -- the US side keeps the game's bar
    player.gsSide = "us"
    mnb2ReinfButton()
    check(mnb2MenuDisplay == 1, "US side: the game's own bar")

    print(ok and "reinforcements: all checks pass" or "reinforcements: FAILED")
    love.event.quit(ok and 0 or 1)
end
