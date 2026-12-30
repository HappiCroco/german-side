-- germanSide: the last stand in Berlin, the war's cuff titles and an ability given back (script_warBerlin.lua) in the REAL game, headless.
--   lovec tests/berlinGame          (SEED=n for another run)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))

function love.load()
    local t = assert(loadfile(HERE .. "/../stepsKit.lua"))().open(HERE, "vg")
    local G, W, P, C = t.G, t.W, t.G.warPages, t.G.coopWar
    local check, press, frames, T, say = t.check, t.press, t.frames, t.T, t.say
    local function war() return player.gsWar end
    local function has(list, r) for _, x in ipairs(list or {}) do if x == r then return true end end return false end
    local function keep(n) -- the first n of the squad can't fall
        for i = 1, n do local d = T()[i] d.health, d.dead, d.onFire, d.retreating, d.panic, d.pinned = d.maxHealth, 0, 0, 0, 0, 0 end
    end

    -- ---------------------------------------------------------------- days go by until they are there
    menuPage = 6
    P.show("war")
    war().front, war().over = 322, nil
    W.makeOffers()
    check(W.wait(1) and war().front == 327 and not war().stand and #war().offers == 3, "a day before Berlin: three cards")
    check(W.wait(3) and war().stand and war().front == 332 and #war().offers == 1 and war().offers[1].type == "berlin", "Berlin: one card")
    check(not W.wait(), "and no day to wait")
    local card = war().offers[1]
    check(card.level >= 5 and card.map == 331 and card.us >= 30, ("BRUTAL or MASTERS: level %d, %d Americans"):format(card.level, card.us))
    check(P.rows(card)[2][2]:find("3 Shermans") and P.rows(card)[2][1] == "AMERICANS" and card.us >= 55, "the card: " .. P.rows(card)[2][2])

    -- ---------------------------------------------------------------- fought and won, two men lost
    local function stand(lose)
        menuPage = 6
        P.show("war")
        press("gsWarTake_1")
        for i = 1, 3 do player.bc[i] = { id = ({ 10, 21, 22 })[i] } end
        W.UNIT.vg.hq = "own" -- (as the Volkssturm's: their tent has to stand behind the trench)
        press("menu_go")
        W.UNIT.vg.hq = nil
        if not check(player.gameState == 0 and sectorTell2() == "BERLIN", "the last stand: " .. tostring(sectorTell2())) then return end
        check(G.hqCalls.at(1100, 520), "the unit's own HQ tent stands")
        local m, tanks, most, seen = war().mission, {}, 0, 0
        local acts, made = {}, {}
        check(#player.buildings >= 4, "a street of ruins: " .. #player.buildings)
        for i = 1, 600 * 30 do
            keep(6 - lose)
            if i > 30 * 6 then player.casualty = m.casualty + lose end -- (one hard hit between two frames counts as a man lost)
            if i == 30 * 5 then for k = 7 - lose, 6 do T()[k].health, T()[k].dead = 0, 1 player.casualty = player.casualty + 1 end end
            -- (somebody shoots them down after a while)
            if i % (30 * 20) == 0 then for _, d in ipairs(T()) do if d.faction == "axis" then d.health, d.dead = 0, 1 end end end
            for _, d in ipairs(T()) do
                if d.faction == "axis" and d.gsForce and not made[d.id] then
                    made[d.id] = true
                    local kind = d.tag == "axis" and (d.gsCrowd and "bro" or "29th") or d.tag
                    acts[m.act] = acts[m.act] or {}
                    acts[m.act][kind] = (acts[m.act][kind] or 0) + 1
                    acts.all = (acts.all or 0) + 1
                end
            end
            for _, v in ipairs(player.deployedVehicles) do
                if has(m.tanks, v.id) then tanks[v.id] = math.min(tanks[v.id] or 1e9, v.x) end
            end
            local n = 0
            for _, d in ipairs(T()) do if d.faction == "axis" and d.dead ~= 1 then n = n + 1 end end
            most = math.max(most, n)
            frames(1)
            if player.gameState ~= 0 then break end
        end
        for _, x in pairs(tanks) do seen = seen + (x < 4800 and 1 or 0) end
        say(("  the last stand: page %d after %d s, at most %d Americans at once, %d Shermans came on"):format(menuPage, m.clock, most, seen))
        local sent = 0
        for _, id in ipairs(m.tanks) do if id ~= 0 then sent = sent + 1 end end
        check(sent == 3 and seen >= 1, "three tanks sent, and they come down the street (the last two have little time here): " .. sent .. ", " .. seen)
        for k = 1, 4 do
            local line = {}
            for kind, n in pairs(acts[k] or {}) do line[#line + 1] = n .. " " .. kind end
            say("    blitz " .. k .. ": " .. table.concat(line, ", "))
        end
        check(acts[1]["29th"] >= 10 and acts[2].bro >= 10 and acts[3].ss >= 6 and acts[4].fj >= 6 and not acts[1].bro and not acts[3].bro, "the 29th, the Big Red One, the Rangers, and the rest")
        check(math.abs(acts.all - W.holding(m)) <= 1, "as many as the card says: " .. acts.all .. " of " .. W.holding(m))
        return menuPage
    end
    -- FIGHTS=6 XP=60 LEVEL=5: how hard it is for six men with that experience whom nobody gives an order (it measures, and stops there)
    if os.getenv("FIGHTS") then
        local won, down, time = 0, 0, 0
        for _ = 1, tonumber(os.getenv("FIGHTS")) do
            player.gsWar.mission, player.gameState, player.ui_gameStarted = nil, 1, 0
            clearNPCs()
            war().front, war().stand, war().over, player.casualty = 332, true, nil, 0
            W.makeOffers()
            war().offers[1].level, war().offers[1].forced = tonumber(os.getenv("LEVEL")) or 5, {}
            for i = 1, 6 do
                local d = {}
                createAlliedSoldier(d)
                T()[i] = d
                W.enlistSquad()
                local xp = tonumber(os.getenv("XP")) or 0
                d.spec, d.xp = t.roles[i], xp
                d.skill = d.skill + math.floor(xp / 4)
                if i == 2 then weaponCreator(d.weapon, "mg42") end
            end
            menuPage = 6
            P.show("war")
            press("gsWarTake_1")
            for i = 1, 3 do player.bc[i] = { id = ({ 10, 21, 22 })[i] } end
            press("menu_go")
            local m = war().mission
            for _ = 1, 700 * 30 do frames(1) if player.gameState ~= 0 then break end end
            say(("    %s after %d s, in blitz %s, %d Americans had come"):format(menuPage == 4 and "won" or "lost", m.clock, tostring(m.act), tonumber(m.came) or -1))
            won, down, time = won + (menuPage == 4 and 1 or 0), down + player.casualty, time + m.clock
        end
        local n = tonumber(os.getenv("FIGHTS"))
        say(("  XP %s, level %s: %d of %d won, %.1f men lost, %d s"):format(os.getenv("XP") or 0, os.getenv("LEVEL") or 5, won, n, down / n, time / n))
        return t.done("berlinGame")
    end
    check(stand(2) == 4, "won")
    check(war().front == 170 and not war().stand and not war().over and #war().offers == 3, "back to the Rhine, three cards: " .. war().front)
    check(has(player.gsWarRibs, 318) and not has(player.ribs, 318), "Berlin in silver, not among the game's own ribbons")
    check(tostring(war().news):find("Berlin in Silber"), "said: " .. tostring(war().news))
    -- once more, nobody lost: gold in its place
    war().front, war().stand = 332, true
    W.makeOffers()
    check(stand(0) == 4 and has(player.gsWarRibs, 319) and not has(player.gsWarRibs, 318), "and in gold")
    ProfileStore.save("saveMNB3.lua", player)
    player = ProfileStore.load("saveMNB3.lua")
    menuPage, player.gameState = 1, 1
    frames(2)
    check(G.warRib(317) == 3, "saved")

    -- ---------------------------------------------------------------- who gets which
    local function given(map, level, lost)
        player.ribs, player.gsWarRibs, player.casualty = {}, {}, 5
        W.giveRibbon({ type = "breakout", map = map, level = level, casualty = 5 - lost }, 0)
        local out = {}
        for _, l in ipairs({ player.ribs, player.gsWarRibs }) do for _, r in ipairs(l) do out[#out + 1] = r end end
        return table.concat(out, " ")
    end
    check(given(3, 3, 0) == "33 30", "Aure gives Normandie too: " .. given(3, 3, 0))
    check(given(210, 1, 1) == "91 94" and given(235, 3, 1) == "98 95" and given(195, 1, 1) == "91", "both banks give the Rur")
    check(given(290, 4, 0) == "105" and given(310, 4, 0) == "313" and given(325, 1, 1) == "314", "Heimat, Magdeburg, Elbe")

    -- ---------------------------------------------------------------- the tiers
    local function tiers(rib)
        player.gsWarRibs = rib and { rib } or {}
        local up, five, n = 0, 0, 0
        for _ = 1, 4000 do
            shuffleAbilities()
            for _, p in ipairs(player.skillPick) do n, up, five = n + 1, up + (p.rarity > 1 and 1 or 0), five + (p.rarity == 5 and 1 or 0) end
        end
        return up / n, five / n
    end
    for i, want in ipairs({ 0.2, 0.3, 0.4, 0.5 }) do
        local up, five = tiers(i > 1 and 315 + i or nil)
        check(math.abs(up - want) < 0.02 and math.abs(five - want ^ 4) < 0.01, ("tier 2 or better %.3f of %.1f, tier 5 %.4f"):format(up, want, five))
    end

    -- ---------------------------------------------------------------- what the others do
    player.ribs, player.gsWarRibs = { 48 }, {}
    local plain = brestRibDamage({ faction = "axis" }, 100)
    player.ribs = { 51 }
    check(plain == 100 and math.abs(brestRibDamage({ faction = "axis" }, 100) - 130) < 0.01 and brestRibDamage({ faction = "allied" }, 100) == 100, "Festung Brest: explosions, Vor Brest: not")
    player.ribs = { 57 }
    local held = 0
    for _ = 1, 1000 do
        war().front, war().day = 60, 5
        W.endDay(war(), "breakout", false)
        if war().front == 60 then held = held + 1 end
    end
    check(held > 150 and held < 250, "Aachen in gold: the front holds after " .. held .. " of 1000 lost missions")
    player.ribs, player.gsWarRibs = { 93 }, { 313, 316 }
    local panthers, friends, health = 0, 0, 0
    for i = 1, 24 do
        war().last = { won = i > 20 }
        t.start("breakout", 2)
        local n, cars = 0, 0
        for _, d in ipairs(T()) do if d.faction == "allied" and d.playerControlled ~= 1 then n, health = n + 1, d.maxHealth end end
        for _, v in ipairs(player.deployedVehicles) do if v.faction == "allied" and v.tag == "panther" then cars = 1 end end
        friends = n
        if i > 20 then check(cars == 0, "no Panther after a mission won") else panthers = panthers + cars end
    end
    check(friends == W.TYPES.breakout.friends + 3 and health == 130, "Elbe and Magdeburg: " .. friends .. " friends with " .. health .. " health")
    check(panthers >= 1 and panthers <= 13, "Ardennen: a Panther after " .. panthers .. " of 20 lost missions")
    player.gsWar.mission, player.gameState, player.ui_gameStarted = nil, 1, 0
    clearNPCs()
    player.ribs, player.gsWarRibs = {}, {}

    -- ---------------------------------------------------------------- an ability given back
    P.show("war")
    war().front, war().stand, war().over = 60, nil, nil
    W.makeOffers()
    player.skillCredit = 0
    player.skill[1] = { id = 5, name = "x", rarity = 1, timer = 0, use = 0, gsWait = 4 }
    local day, five = war().day, { day = war().day, front = 60 }
    W.pass(five, 5)
    check(G.abilityBack.give(1) and player.skill[1].id == 0 and player.skill[1].name == "" and not player.skill[1].gsWait and player.skillCredit == 1
        and war().day == day + 5 and war().front == five.front and five.front >= 60 + 5 * W.WAIT, "given back: five days, their ground (" .. war().front - 60 .. "), and a choice")
    check(availableSkillSlot() == 1 and abilityClick(1) and player.skill[1].id > 0 and player.skillCredit == 0, "and another taken")
    check(not G.abilityBack.give(2), "an empty slot gives nothing")
    war().stand = true
    check(not G.abilityBack.give(1) and G.abilityBack.why(), "not at Berlin: " .. tostring(G.abilityBack.why()))
    war().stand = nil
    -- through the Career page's own buttons: two clicks
    menuPage = 2
    frames(2)
    buttons = {}
    require("includes/careerMenu").buttons()
    local clicked
    for _, b in ipairs(buttons) do if b.label == "menu_skill1" then clicked = b end end
    t.mx, t.my = 300, 300 -- (somewhere else: the game calls every button on every click)
    clicked.click(clicked.label)
    clicked.click(clicked.label)
    check(player.skill[1].id > 0, "clicks beside it give nothing away")
    t.mx, t.my = clicked.X + 20, clicked.Y + 20
    clicked.click(clicked.label)
    check(player.skill[1].id > 0, "one click only asks")
    clicked.click(clicked.label)
    check(player.skill[1].id == 0 and player.skillCredit == 1, "the second gives it back")

    -- ---------------------------------------------------------------- co-op: everyone's own war
    local function result(front, stood, kind, won, lost, ribs)
        local p = { gameType = 0, gsCampaign = "german", gsUnit = "vg", ribs = ribs or {}, skill = {}, deployedTroops = {}, gsWar = { day = 9, front = front, stand = stood } }
        local words = C.result(p, kind, won, 5, { move = won and -20 or 14, flags = {}, lost = lost })
        return p, words
    end
    local p, words = result(332, true, "berlin", true, 0)
    check(p.gsWar.front == 170 and not p.gsWar.stand and has(p.gsWarRibs, 319), "co-op, won: " .. tostring(words))
    p, words = result(332, true, "berlin", false, 6)
    check(p.gsWar.over, "co-op, lost: " .. tostring(words))
    p, words = result(100, nil, "berlin", false, 6)
    check(not p.gsWar.over and p.gsWar.front == 114, "a teammate who only came along loses ground, not his war: " .. tostring(words))
    p, words = result(325, nil, "breakout", false, 0)
    check(p.gsWar.stand and not p.gsWar.over and #p.gsWar.offers == 1, "co-op, the front reaches Berlin: " .. tostring(words))
    check(C.wait(p) == false, "nor a day to wait there")
    local clean = C.cleanOffer(p.gsWar.offers[1])
    check(clean and clean.type == "berlin" and clean.map == 331 and C.brief(clean, 2).place == "BERLIN", "its card over the network")
    t.done("berlinGame")
end
