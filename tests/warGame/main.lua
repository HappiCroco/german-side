-- germanSide: the German war (script_war.lua, script_warPages.lua) in the REAL game, headless, clicked
-- through the pages' own ids. See tests/campaignGame for how the game is started.
--   lovec tests/warGame          (SEED=n for another run)
-- Nine units with a war each, the role list, the five missions fought by nobody but the clock, the
-- front, the save, an older campaign taken over.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/warGame$", "")
local SLOT = "saveMNB3.lua"

function love.load()
    local fails, passes = 0, 0
    local H = assert(loadfile(WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua"))()
    local say = H.print
    local function check(c, m) if c then passes = passes + 1 else fails = fails + 1; say("FAIL " .. m) end return c end
    H.VANILLA = WORKSPACE .. "/game-versions/current"
    local seed = tonumber(os.getenv("SEED")) or 5
    love.math.setRandomSeed(seed)
    math.randomseed(seed)
    H.install()
    assert(loadstring(H.readFile(H.VANILLA .. "/main.lua"), "@main.lua"))()
    for k, v in pairs(_G) do
        if type(k) == "string" and k:match("^steam") and type(v) == "function" then _G[k] = function() end end
    end
    for name in H.readFile(BASE .. "qm.toml"):gmatch('require%("includes/mods/germanSide/(%w+)"%)') do
        assert(loadfile(BASE .. "script_" .. name .. ".lua"), "script_" .. name)()
    end
    love.load()
    local G = germanSide
    local W, P = G.war, G.warPages
    local C = require("includes/campaignBriefing")
    G.makeGunPictures = function() return true end
    local harder = W.HARDER
    W.HARDER = 0 -- (a card a step harder by chance is checked on its own, further down)
    W.PUSH = { 1, 1, 1, 1, 1, 1 } -- (what a harder win pushes them back: tests/warLongGame)
    local function frames(n) for _ = 1, n do love.update(1 / 30) end end
    local function press(id) P.since = -10 return C.activate(id) end
    menuPage, player.gameState = 1, 1
    frames(2)

    -- ---------------------------------------------------------------- in by the switch
    menu_campaignButton()
    check(menuPage == 6 and not W.on(), "the American briefing")
    menuPage = 1
    frames(1)
    MainMenu.activate("gsWarSide_german")
    check(W.on() and menuPage == 1 and G.chosenSide() == "german", "GERMANS on the main menu: Campaign and Classic")
    menu_campaignButton()
    check(menuPage == 6 and P.view == "units" and P.pick == "wehr", "the Campaign tile opens the units")
    check(not W.started(player), "no war yet")
    press("gsWarStart")
    check(P.view == "war" and player.gsWar.day == 1 and player.gsWar.front == W.START, "START: the three missions")
    local offers, ordinary, seen = player.gsWar.offers, true, {}
    for i = 1, 3 do
        if W.TYPES[offers[i].type].spec or seen[offers[i].type] then ordinary = false end
        seen[offers[i].type] = true
    end
    check(#offers == 3 and ordinary and seen.blitz, "three different ones for the Wehrmacht: a Blitz and two ordinary ones")
    local hadXp = player.deployedTroops[1].xp
    press("gsWarWait")
    local passed = player.gsWar.day - 1
    check(player.gsWar.offers ~= offers and #player.gsWar.offers == 3 and passed >= 1 and passed <= 3
        and player.gsWar.front == W.START + passed * W.WAIT and P.view == "war", "three others for 1 to 3 days and their ground: " .. passed)
    check(player.deployedTroops[1].xp == hadXp + passed * P.DRILL_XP, "and a drill for each day")
    do
        local n = { 0, 0, 0 }
        for _ = 1, 3000 do local d = W.askDays() n[d] = n[d] + 1 end
        check(math.abs(n[1] / 3000 - 0.5) < 0.05 and math.abs(n[2] / 3000 - 0.35) < 0.05 and math.abs(n[3] / 3000 - 0.15) < 0.05, "half the time one day: " .. table.concat(n, " "))
        check(W.askWords({ day = 1 }) == "1 to 3 days pass: your men drill, and the front moves 2 to 5%.", "said before: " .. W.askWords({ day = 1 }))
        -- wins in a row: more men, better ones; one lost and it starts again
        local w = { day = 1, front = 60 }
        for _ = 1, 5 do W.endDay(w, "rearguard", true, 2) end
        check(w.wins == 5 and W.steps(w) == 3 and W.streakMen(w) == 1 and W.steps({ wins = 2 }) == 0 and W.steps({ wins = 50 }) == 6, "five in a row: three steps")
        local card, plain = { type = "counter", map = 60, level = 2, us = 16, day = 1, wins = 8 }, { type = "counter", map = 60, level = 2, us = 16, day = 1 }
        check(W.answered(card).us == W.answered(plain).us + 3 and W.rumour(card):find("You have won 8 in a row") and not W.rumour(plain):find("in a row"), "eight: three men more, and the briefing says why")
        W.endDay(w, "rearguard", false, 2)
        check(w.wins == 0, "one lost: none")
    end
    player.gsWar.day, player.gsWar.front, offers = 1, W.START, player.gsWar.offers

    -- ---------------------------------------------------------------- nine units, nine wars
    for _, u in ipairs(W.UNITS) do
        press("menu_back")
        if P.view ~= "units" then P.show("units") end
        press("gsWarUnit_" .. u.id)
        check(P.pick == u.id, u.id .. " picked")
        press("gsWarStart")
        check((player.gsUnit or "wehr") == u.id and P.view == "war", u.id .. ": its own war")
        player.experience = 1000 + #u.id
        local spec = 0
        for i = 1, 3 do for _, kind in ipairs(u.spec or {}) do if player.gsWar.offers[i].type == kind then spec = spec + 1 end end end
        check(spec == #(u.spec or {}), u.id .. ": " .. spec .. " special missions")
        local d = player.deployedTroops[1]
        if u.id == "ss" then check(d.maxHealth >= 140 and d.gsGroup == "ss", "an SS man: " .. d.maxHealth) end
        if u.id == "volks" then check(d.maxHealth <= 60, "a Volkssturm man: " .. d.maxHealth) end
        -- the Brandenburgers alone throw their own grenades, also after the game has emptied them (dropLoot)
        local yank = { x = d.x + 500, y = d.y, faction = "axis" }
        for i = 2, 6 do player.deployedTroops[i].x, player.deployedTroops[i].y = d.x, d.y end
        d.fragTimer = 0
        dropLoot(d)
        check(d.frags == 0 and G.campaignGrenade(d, yank) == (u.id == "brand"), u.id .. ": throws his own grenades?")
        if u.id == "brand" then
            check(d.frags > 0, "they never run out: " .. d.frags)
            d.fragTimer = 5
            check(not G.campaignGrenade(d, yank), "not right after a throw")
            d.fragTimer, yank.x = 0, d.x + 200
            check(not G.campaignGrenade(d, yank), "not at a man too near him")
            yank.x, player.deployedTroops[2].x = d.x + 500, d.x + 400
            check(not G.campaignGrenade(d, yank), "not beside one of your own")
            player.deployedTroops[2].dead = 1
            check(G.campaignGrenade(d, yank), "a dead one doesn't matter")
            player.deployedTroops[2].dead, player.deployedTroops[2].x = 0, d.x
        end
        d.promo, d.spec, specID = 1, "", d.id
        specClick("sniper")
        check((d.spec == "sniper") == (u.roles.sniper == true), u.id .. ": sniper " .. tostring(d.spec))
        d.spec = ""
    end
    local n = 0
    for _ in pairs(player.gsWars) do n = n + 1 end
    check(n == 8 and player.gsWars.ss == nil, "eight packed away: " .. n)
    check(ProfileStore.save(SLOT, player), "saved")
    local size = #H.saves[SLOT]
    check(size < 6e6, "the save's size: " .. size)
    say("  save with nine wars: " .. math.floor(size / 1024) .. " KB")
    player = ProfileStore.load(SLOT)
    menuPage, player.gameState = 1, 1
    frames(2)
    check(player.gsUnit == "ss" and W.on(), "loaded: the SS")
    menu_campaignButton()
    check(P.view == "war", "a war going on opens on its missions")
    P.show("units")
    press("gsWarUnit_wehr")
    press("gsWarStart")
    check((player.gsUnit or "wehr") == "wehr" and player.experience == 1004 and player.gsWar.offers[1].type == offers[1].type,
        "the Wehrmacht's war as it was left")

    -- ---------------------------------------------------------------- the missions
    local function alive(faction, own)
        local k = 0
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == faction and d.dead ~= 1 and d.health > 0 and (own == nil or (d.playerControlled == 1) == own) then k = k + 1 end
        end
        return k
    end
    local function keepAlive()
        for i = 1, 6 do
            local d = player.deployedTroops[i]
            if d.dead ~= 1 then d.health, d.onFire, d.retreating, d.panic = d.maxHealth, 0, 0, 0 end
        end
    end
    local forced -- { level, bro, unit }: who the next fight is against (script_warForces.lua)
    local conditions = { 10, 21, 22 } -- (ones that change nothing counted here)
    local function fight(unit, kind, during, limit)
        if player.gameState == 0 then player.gameState = 1 end
        menuPage, player.jagers = 6, 0 -- (the game's ambush of those left alive in earlier fights would be counted with this one's Americans)
        P.show("units")
        press("gsWarUnit_" .. unit)
        press("gsWarStart")
        local war = player.gsWar
        war.front, war.offers = 60, { W.offer(kind, { front = 60 }), W.offer("breakout", war), W.offer("counter", war) }
        local offer = war.offers[1]
        if forced then offer.level, offer.forced = forced.level, forced end
        press("gsWarTake_1")
        check(P.view == "brief" and player.gainz == offer.map, kind .. ": the briefing")
        bcReset()
        for i = 1, 3 do player.bc[i] = { id = conditions[i] } end
        press("menu_go")
        if not check(player.gameState == 0, kind .. ": the battle starts") then return end
        local t = W.TYPES[kind]
        local want = (t.hold or t.waves) and 0 or offer.us
        local later = (type(offer.long) == "table" and (offer.long.drop or 0) + (offer.long.scouts or 0) + (offer.long.ride or 0) or 0) + (offer.later or 0) -- (script_warLong.lua; W.F.keepBack)
        check(alive("axis") + later == want, kind .. ": " .. alive("axis") .. " Americans of " .. want)
        check(alive("allied", false) >= t.friends, kind .. ": friends " .. alive("allied", false))
        local day = war.day
        for i = 1, limit * 30 do
            keepAlive()
            if i % 30 == 1 then during(offer, math.floor(i / 30)) end
            day = war.day -- (a test may set it)
            frames(1)
            if player.gameState ~= 0 then break end
        end
        check(player.gameState == 1 and (menuPage == 4 or menuPage == 5), kind .. ": it ends, page " .. menuPage)
        check(player.gsWar.day == day + 1 and #player.gsWar.offers == 3 and not player.gsWar.mission, kind .. ": the next day, three new missions")
        local result, left = menuPage, 0
        for i = 1, 6 do if player.deployedTroops[i].dead ~= 1 then left = left + 1 end end
        say(string.format("  %s: page %d, %d of the squad left, clock %d", kind, result, left, offer.clock))
        if player.gameState == 0 then
            say("  end line " .. player.endLine .. ", squadSize " .. squadSize())
            for i, d in ipairs(player.deployedTroops) do
                if d.faction == "axis" and d.dead ~= 1 then
                    say(("    American %s spec %s gun %s x %d target %d state %s pinned %s health %d hidden %s"):format(d.tag, tostring(d.spec), tostring(d.weapon.tag), d.x, d.targetx, tostring(d.state),
                        tostring(d.pinned), d.health, tostring(d.stealth)))
                end
                if i <= 6 or d.playerControlled == 1 then
                    say(("    %d x %s health %s dead %s controlled %s retreating %s"):format(i, d.x, d.health, d.dead, d.playerControlled, d.retreating))
                end
            end
        end
        menu_backButton()
        frames(2)
        check(menuPage == 6 and germanSide.warPages.view == "war", kind .. ": back on the next three missions, page " .. menuPage)
        menuPage = 1
        return result, player.gsWar.front
    end
    local function walk(x) for i = 1, 6 do local d = player.deployedTroops[i] d.x, d.targetx = x, x end end

    local page, front = fight("wehr", "breakout", function(_, s) if s > 20 then walk(player.endLine + 50) end end, 60)
    check(page == 4 and front == 65, "breakout won: the front at " .. tostring(front))
    -- patrols by the difficulty: 1, 1, 2, 3 for a mission won, 1 for one lost; the medal the moment they reach 10
    for level = 1, 7 do
        local levels, lost = W.TYPES.breakout.levels, level == 7
        W.TYPES.breakout.levels = { math.min(level, 6) }
        local men, medals = {}, 0
        fight("wehr", "breakout", function(_, s)
            if s == 1 then
                for i = 1, 6 do
                    local d = player.deployedTroops[i]
                    d.patrols, d.awards, d.maxSave = 8, {}, 0
                    men[i] = d
                end
            elseif s > 3 then walk(lost and 100 or player.endLine + 50) end
        end, 30)
        W.TYPES.breakout.levels = levels
        local want, ok = lost and 8 or 7 + W.PATROLS[level], true
        for i = 1, 6 do
            if men[i].dead ~= 1 then
                ok = ok and men[i].patrols == want
                if hasAward(men[i], "Combat Veteran") then medals = medals + 1 end
                ok = ok and (hasAward(men[i], "Combat Veteran") == (want >= 10))
            end
        end
        check(ok, "patrols at level " .. level .. ": " .. men[1].patrols .. " of " .. want .. ", " .. medals .. " medals")
    end
    page, front = fight("wehr", "breakout", function(_, s) if s > 5 then walk(100) end end, 60)
    check(page == 5 and front == 60 + W.LOST, "turned back: lost, the front at " .. tostring(front))
    local most = 0
    do -- ASK FOR OTHERS: a day of drill
        local d = player.deployedTroops[1]
        local had = d.xp
        P.drill()
        check(d.xp == had + P.DRILL_XP, "a day of drill: " .. had .. " to " .. d.xp .. " XP")
    end
    do -- new conditions with every new day (not one roll for the whole war)
        local seen, kinds = {}, 0
        for _ = 1, 5 do
            check(germanSide.war.wait(), "a day passes")
            for i = 1, 3 do
                local id = player.bc[i].id
                if not seen[id] then seen[id], kinds = true, kinds + 1 end
                check(not germanSide.war.BANNED[id], "condition " .. id .. " is one a German war has")
            end
        end
        check(kinds > 6, "five days, " .. kinds .. " different conditions")
    end
    local came, at = {}, 0
    local calls, radio, before = 0, radioProceedures, 0
    page, front = fight("volks", "rearguard", function(m, s)
        -- an American on the radio calls a jeep, and a road would bring one: neither is on the card
        local function theirs()
            local n = 0
            for _, v in ipairs(player.deployedVehicles) do if v.faction == "axis" then n = n + 1 end end
            return n
        end
        if s == 30 then
            before = theirs() -- (a battle condition's own, if there is one: those are on the card)
            radioProceedures = function() calls = calls + 1 spawnKubel() end
        end
        if s == 30 or s == 32 then
            for _, d in ipairs(player.deployedTroops) do
                if d.faction == "axis" and d.health > 10 then d.state, d.stateTimer, d.actionTimer, d.pinned = "call", 0, 0, 0 break end
            end
        end
        if s == 40 then
            radioProceedures = radio
            local vehicles = theirs()
            check(calls > 0 and vehicles <= before, "a radio call brought no vehicle: " .. calls .. " calls, " .. before .. " vehicles before, " .. vehicles .. " after")
        end
        most, at = math.max(most, alive("axis")), s
        came[m.waves or 0] = came[m.waves or 0] or s
    end, 560)
    check(page == 4 and front == 60, "rearguard held: the front at " .. tostring(front) .. ", at most " .. most .. " Americans at once")
    say(("  rearguard: over after %d s, the groups at %s"):format(at, table.concat(came, ", ")))
    check(#came >= 3 and at < 420, "every group came and it took no 8 minutes: " .. #came .. " groups, " .. at .. " s")
    check(most > 0, "Americans came")
    -- the four units' own missions (script_warMissions.lua), each won the way it is meant to be; two lost on purpose
    local seen = {}
    page, front = fight("volks", "hunt", function(m, s)
        if m.standing then -- (the tanks are gone: it isn't over before the men are)
            for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" and d.dead ~= 1 then d.health, d.dead = -20, 1 end end
        end
        for i = 1, 6 do local d = player.deployedTroops[i] d.health, d.dead = d.maxHealth, 0 end -- (they only stand there while the second convoy shoots)
        m.search = nil -- (nobody here fires a Panzerfaust, so being found is the end of them; the search: tests/volksStepsGame)
        if s == 1 then
            check(player.endLine > 90000 and player.deployedTroops[1].lootFaust == 2 and #player.buildings >= 4, "a village and two Panzerfausts each")
            player.deployedTroops[1].lootFaust = 0
        elseif s == 42 then
            check(player.deployedTroops[1].lootFaust == 1, "more in the cellar")
        end
        for _, v in ipairs(player.deployedVehicles) do
            if v.faction == "axis" and v.tag == "panzer4" then
                seen[v.id] = math.min(seen[v.id] or 1e9, v.x)
                if v.x < 2400 then v.health, v.dead = 0, 1 end -- (burnt by somebody)
            end
        end
    end, 600)
    local tanks4 = 0
    for _, x in pairs(seen) do tanks4 = tanks4 + (x < 2450 and 1 or 0) end
    check(page == 4 and front == 52 and tanks4 >= 2, "tank hunt won, " .. tanks4 .. " Shermans drove in: the front at " .. tostring(front))
    local lorries, dismounted = {}, 0
    page, front = fight("jager", "ambush", function(m, s)
        for _, v in ipairs(player.deployedVehicles) do if v.faction == "axis" then lorries[v.id] = math.min(lorries[v.id] or 1e9, v.x) end end
        dismounted = math.max(dismounted, alive("axis"))
        if m.told then
            for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        end
    end, 300)
    local n = 0
    for _ in pairs(lorries) do n = n + 1 end
    check(page == 4 and front == 52 and n >= 5 and dismounted > 3, ("ambush won: %d lorries, %d men got out: the front at %s"):format(n, dismounted, tostring(front)))
    page, front = fight("jager", "ambush", function() -- nobody there to stop them
        for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" then d.stealth, d.y, d.targety = 100, 5000, 5000 end end
    end, 300)
    check(page == 5 and front == 74, "ambush lost, two got through: the front at " .. tostring(front))
    local most4, stayed = 0, 0
    page, front = fight("feld", "road", function(m)
        most4 = math.max(most4, m.saved)
        stayed = math.max(stayed, alive("allied", false))
        for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.dead ~= 1 then d.health = math.max(d.health, 60) end end
    end, 400)
    check(page == 4 and front == 55 and most4 >= 12, "roadblock won, " .. most4 .. " came through, " .. stayed .. " friends at once: the front at " .. tostring(front))
    page, front = fight("luft", "pilot", function(m)
        local pilot
        for _, d in ipairs(player.deployedTroops) do if d.id == m.pilot then pilot = d end end
        if pilot then pilot.health = m.found and 5000 or pilot.health walk(m.found and 640 or pilot.x) end -- (some seeds shot him on the way)
        if pilot and not m.found then for i = 1, 6 do player.deployedTroops[i].y, player.deployedTroops[i].targety = pilot.y, pilot.y end end
        if m.found then seen.found = true end
        if m.found and pilot then pilot.pinned = 0 end -- (nobody shoots back for him here: with 5000 health he stayed down for good)
    end, 300)
    check(page == 4 and front == 55 and seen.found, "the pilot brought home: the front at " .. tostring(front))
    page, front = fight("luft", "pilot", function() end, 300)
    check(page == 5 and front == 74, "nobody came for the pilot: the front at " .. tostring(front))
    -- Uneasy Alliance (script_warAlliance.lua)
    local first, marks = nil, { rogue = 0, other = 0, yank = 0 }
    -- a tank's crew leaves it (the game's dice, till they fall); the men who came out are looked at and taken away, the tank is as it was
    local function crewOf(v)
        local T, driver, gunner, health, before = player.deployedTroops, v.driver, v.gunner, v.health, #player.deployedTroops
        v.driver, v.gunner, v.health = 1, 1, v.maxHealth
        for _ = 1, 500 do if v.abandonned == 1 then break end abandonDecision(v) end
        local men = {}
        while #T > before do men[#men + 1] = table.remove(T) end
        v.driver, v.gunner, v.health, v.abandonned = driver, gunner, health, 0
        return men
    end
    local crews = {}
    page, front = fight("luft", "alliance", function(m, s)
        for _, v in ipairs(player.deployedVehicles) do
            if v.gsReal and v.health > 0 and v.abandonned == 0 and s > 3 and not crews[v.tag] then
                local right, men = 0, crewOf(v)
                for _, d in ipairs(men) do
                    local yank, german = d.gsYank and d.faction == "allied", d.gsRogue == "ss" and d.faction == "axis"
                    if (v.tag == "sherman" and yank or v.tag == "panther" and german) and G.gunFor(d) == nil then right = right + 1 end
                end
                crews[v.tag] = right .. " of " .. #men
            end
        end
        local left = 0
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "axis" and d.dead ~= 1 then
                left = left + 1
                if d.gsRogue == "ss" and G.gunFor(d) == nil then marks.rogue = marks.rogue + 1 else marks.other = marks.other + 1 end
            elseif d.gsYank and d.dead ~= 1 then
                marks.yank = math.max(marks.yank, 1)
                if not m.trust and d.x > 2150 then marks.near = d.x end
                if d.weapon.tag == "g43" then marks.gun = true end
            end
        end
        if s == 3 then
            local tank
            for _, v in ipairs(player.deployedVehicles) do if v.id == m.sherman then tank = v.tag end end
            check(tank == "sherman" and #m.yanks == 5 and G.germanEnemies, "five Americans, a real Sherman and enemies who speak German")
        end
        if m.trust and not first then first = s end
        -- (every attack beaten after a while)
        if m.last and m.clock > m.last + 15 then
            for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        end
    end, 400)
    check(page == 4 and front == 50 and first and first > 25, "the alliance holds, trusted at " .. tostring(first) .. " s: the front at " .. tostring(front))
    check(marks.rogue > 20 and marks.other == 0 and not marks.near and not marks.gun, ("only SS, with their own guns: %d, %d others, near %s"):format(marks.rogue, marks.other, tostring(marks.near)))
    check(crews.sherman == "3 of 3" and crews.panther == "3 of 3", ("the Sherman's crew are Americans, the Panther's SS, with their own guns: %s, %s"):format(
        tostring(crews.sherman), tostring(crews.panther)))
    frames(3)
    check(not G.germanEnemies, "and afterwards the enemy speaks English again")
    -- the years (script_warYears.lua): the calendar, and what they do to the Americans
    local function on(n) local d, m, y = W.date(n) return d .. "." .. m .. "." .. y end
    check(on(1) == "7.6.1944" and on(2) == "8.6.1944" and on(25) == "1.7.1944" and on(209) == "1.1.1945" and on(574) == "1.1.1946"
        and on(1363) == "29.2.1948" and on(20297) == "1.1.2000", "a mission is a day, through leap years to 2000: " .. on(209) .. ", " .. on(1363) .. ", " .. on(20297))
    local lastHard, rising = 0, true
    for n = 1, 600, 10 do rising = rising and W.hard(n) >= lastHard lastHard = W.hard(n) end
    check(W.hard(1) == 0 and rising and lastHard == 1, "harder every year, up to an end")
    local soon, later = W.offer("breakout", { front = 60, day = 1 }), W.offer("breakout", { front = 60, day = 500 })
    check(later.level >= 3 and later.us >= soon.us + 5, ("a breakout of day 1: %d men, level %d; of day 500: %d, level %d"):format(soon.us, soon.level, later.us, later.level))
    do -- now and then a card is a step or two harder than its mission's own levels, up to MASTERS
        W.HARDER = harder
        local most, above = 0, 0
        for _ = 1, 600 do
            local level = W.offer("drop", { front = 60, day = 1 }).level
            most = math.max(most, level)
            if level > 4 then above = above + 1 end
        end
        W.HARDER = 0
        check(most == 6 and above > 0 and above < 200, ("paradrops on day 1: %d of 600 above UNFAIR, the hardest %d"):format(above, most))
    end
    do -- who they are (script_warForces.lua): any unit on any level, the same for the same card
        local seen, same, bros, special, all = {}, true, 0, 0, 0
        for level = 1, 6 do
            for map = 2, 210 do
                for _, kind in ipairs({ "breakout", "counter", "rearguard" }) do
                    local card = { type = kind, map = map, level = level, friend = "wehr", us = 20 }
                    local a, b = W.force(card), W.force({ type = kind, map = map, level = level, friend = "wehr", us = 9 })
                    same = same and a.bro == b.bro and a.unit == b.unit
                    all, bros, special = all + 1, bros + (a.bro and 1 or 0), special + (a.unit and 1 or 0) -- (on day 1; the later days: tests/warLongGame)
                    seen[level .. (a.bro and "bro" or "29th")] = true
                    seen[level .. (a.unit or "nobody")] = true
                end
            end
        end
        local missing = {}
        for level = 1, 6 do for _, who in ipairs({ "bro", "29th", "ranger", "gunner", "nobody" }) do
            if not seen[level .. who] then missing[#missing + 1] = level .. who end
        end end
        check(same and #missing == 0, "every unit on every level, the same card the same men; missing: " .. table.concat(missing, " "))
        check(math.abs(bros / all - W.FORCE.main[1][2] / 100) < 0.04 and math.abs(special / all - 0.235) < 0.05, ("%.2f Big Red One, %.2f with specialists"):format(bros / all, special / all))
        check(W.force({ type = "alliance", map = 60, level = 3 }) == nil and W.fewer({ us = 1000 }) == 0, "nobody of theirs in an alliance")
        local easy = { type = "breakout", map = 60, level = 1, us = 18, forced = { bro = true, unit = "ranger" } }
        local hard = { type = "breakout", map = 60, level = 6, us = 24, friend = "wehr", forced = { bro = true, unit = "ranger" } }
        check(W.fewer(easy) == 0 and W.fewer(hard) >= 2 and W.fewer(hard) <= 9, "as many on EASY, fewer on MASTERS: " .. W.fewer(hard))
        for i = 1, 3 do player.bc[i] = { id = ({ 10, 21, 22 })[i] } end
        check(P.rows(hard)[2][1] == "BIG RED ONE" and W.rumour(hard):find("Rangers"), "on the card and in the briefing")
        check(G.coopWar.scaled({ type = "breakout", map = 60, level = 1, friend = "wehr", us = 10, forced = nil }, 2).us <= 15, "the co-op's card")
    end
    for _, f in ipairs({ { "breakout", 1, true, "ranger" }, { "counter", 6, false, "ranger" }, { "rearguard", 6, true, "gunner" }, { "ambush", 4, true, "gunner" }, { "road", 1, false, "ranger" } }) do
        forced = { level = f[2], bro = f[3], unit = f[4] }
        local L, S, who, met = W.LEVELS[f[2]], W.SPECIAL[f[4]], {}, {}
        local share = W.share(f[2])
        fight(f[1] == "ambush" and "jager" or f[1] == "road" and "feld" or "wehr", f[1], function(m, s)
            for _, d in ipairs(player.deployedTroops) do
                if d.faction == "axis" and not met[d.id] and d.gsForce and d.tag ~= "officer" then
                    met[d.id] = true
                    local kind = d.tag == "ss" and "ranger" or d.gsGunner and "gunner" or d.gsCrowd and "bro" or "29th"
                    who[kind], who.all = (who[kind] or 0) + 1, (who.all or 0) + 1
                    local yearSkill, yearHealth = W.years()
                    local health = L.health + yearHealth + (kind == "ranger" and math.floor(S.health * share + 0.5) or 0)
                    if d.maxHealth ~= health then check(false, ("%s on %s: %s health, not %d"):format(kind, L.name, tostring(d.maxHealth), health)) end
                    local skill = kind ~= "29th" and (f[3] or kind == "ranger") and math.floor(10 * share + 0.5) or 0
                    if d.skill ~= L.skill + yearSkill + skill then check(false, ("%s on %s: %s aim"):format(kind, L.name, tostring(d.skill))) end
                    if f[3] and kind == "29th" then check(false, "a 29th man among the Big Red One: " .. tostring(d.tag) .. " " .. tostring(d.name) .. ", at " .. s .. " s") end
                end
                if d.faction == "axis" and ({ luft = 1, volks = 1, vg = 1, feld = 1 })[d.tag] and d.gsWarMan and not d.gsGuardX then check(false, "a stray " .. d.tag) end
            end
            if s == 1 then check(not axisCounterIntel(), "no Ranger turns your guns on you") end
            if f[1] == "rearguard" or f[1] == "road" then for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" then d.health = math.max(d.health, 90) end end
            elseif f[1] == "ambush" then
                if m.told then for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end end
            elseif s > 3 then walk(player.endLine + 50) end
        end, 560)
        local names = {}
        for k, n in pairs(who) do names[#names + 1] = k .. " " .. n end
        say("  " .. f[1] .. " on " .. L.name .. ": " .. table.concat(names, ", "))
        check((who[f[4]] or 0) >= (f[1] == "ambush" and 1 or 2) and (who[f[4]] or 0) <= 7, f[1] .. ": " .. f[4] .. "s came: " .. tostring(who[f[4]]))
    end
    forced = nil
    do -- a field in Magdeburg is full of partisans, and the master sniper stands among them
        local a = { tag = "volks", faction = "axis", spec = "gunner", maxHealth = 30, health = 30, skill = 6, weapon = {} }
        local b = { tag = "volks", faction = "axis", spec = "sniper", masterSniper = 1, maxHealth = 30, health = 30, skill = 44, weapon = { tag = "his" } }
        W.strays({ a, b })
        W.harden(a, W.LEVELS[1]) W.harden(b, W.LEVELS[1])
        check(a.tag == "axis" and a.maxHealth >= 80 and a.spec == "" and b.tag == "axis" and b.skill >= 44 and b.weapon.tag == "his",
            "a partisan becomes a rifleman, the master sniper keeps his eye: " .. b.skill)
    end
    local tough
    fight("wehr", "breakout", function(_, s)
        if s == 1 then
            player.gsWar.day = 500
            spawnAxisTroops(3000, 300, "")
            local d = player.deployedTroops[#player.deployedTroops]
            W.harden(d, W.LEVELS[2])
            tough = d.health >= 90 + W.LONG.health and d.skill >= 21 + W.LONG.skill
            player.gsWar.day = 2
        elseif s > 3 then walk(player.endLine + 50) end
    end, 40)
    check(tough, "and each of them tougher")
    -- an alliance late in the war: the Americans turn on you
    local real, turned, sawEnglish = W.ALLIANCE.betray, 0, false
    W.ALLIANCE.betray = 100
    page, front = fight("wehr", "alliance", function(m, s)
        if s == 1 then player.gsWar.day = 110 end
        if m.betrayed then
            sawEnglish = sawEnglish or not G.germanEnemies
            local n = 0
            for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" and d.dead ~= 1 and not d.gsRogue then n = n + 1 end end
            turned = math.max(turned, n)
        end
        if m.last and m.clock > m.last + 15 and (not m.betrayed or turned > 0 and s % 10 == 0) then
            for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        end
        for _, d in ipairs(player.deployedTroops) do if d.gsYank then d.health = d.maxHealth end end
        if player.gameState == 0 and m.waves == 4 then player.gsWar.day = 110 end
    end, 400)
    W.ALLIANCE.betray = real
    check(turned >= 9 and sawEnglish and page == 4, "betrayed: " .. turned .. " Americans against you, and beaten")
    local mixed = 0
    page, front = fight("ss", "turncoat", function(m, s)
        if s == 2 then for _, d in ipairs(player.deployedTroops) do if d.gsRogue == "wehr" then mixed = mixed + 1 end end end
        if s > 10 then
            for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
            walk(m.house)
        end
    end, 80)
    check(page == 4 and front == 50 and mixed >= 7, "the turncoats' manor taken, " .. mixed .. " Germans in it: the front at " .. tostring(front))
    local war, offered, early = player.gsWar, 0, 0
    for day = 1, 29 do
        war.day = day
        W.makeOffers()
        for i = 1, 3 do if war.offers[i].type == "turncoat" then offered = offered + 1 if day < 12 then early = early + 1 end end end
    end
    check(offered <= 2 and early == 0, "the first 29 days: offered " .. offered .. " times, never in the first eleven missions")
    local stories, lateOffers = {}, 0
    war.alliance = nil
    player.gsUnit = "wehr"
    for day = 30, 150 do
        war.day = day
        W.makeOffers()
        for i = 1, 3 do
            local o = war.offers[i]
            if o.type == "alliance" then lateOffers = lateOffers + 1 stories[W.words(o)] = true end
        end
    end
    player.gsUnit = "ss"
    local told = 0
    for _ in pairs(stories) do told = told + 1 end
    check(lateOffers >= 6 and told >= 3, "days 30 to 150: offered " .. lateOffers .. " times, " .. told .. " different stories")
    -- the Blitz: the company goes ahead of a squad that stands still, but not far; then with it to the end
    local ahead, most, tanks, count = 0, 0, 0, 0
    page, front = fight("vg", "blitz", function(_, s)
        local n, own = 0, 0
        for i = 1, 6 do own = math.max(own, player.deployedTroops[i].x) end
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "allied" and d.playerControlled ~= 1 and d.dead ~= 1 then
                n, ahead = n + 1, math.max(ahead, d.x - own)
            end
        end
        count = math.max(count, n)
        if s == 2 then
            for _, v in ipairs(player.deployedVehicles) do if v.faction == "allied" then tanks = tanks + 1 end end
        elseif s == 58 then
            most = ahead
        elseif s >= 62 then
            walk(player.endLine + 50)
        end
    end, 100)
    check(tanks == 2 and count >= 18, "two tanks and a company of " .. count)
    check(most > 150 and most <= W.AHEAD + 150,"they go ahead of a squad that waits: " .. math.floor(most))
    check(page == 4 and front == 48, "Blitz won: the front at " .. tostring(front))
    page, front = fight("fj", "counter", function(_, s) if s > 100 then walk(player.endLine + 50) end end, 130)
    check(page == 4 and front == 52, "counterattack won: the front at " .. tostring(front))
    page, front = fight("ss", "bunker", function(_, s) if s > 20 then walk(player.endLine + 50) end end, 60)
    check(page == 4 and front == 45, "bunker line won: the front at " .. tostring(front))
    local landed, spread
    page, front = fight("fj", "drop", function(m, s)
        if s == 1 then
            check(m.air and #m.air == 16, "sixteen in the air: " .. (m.air and #m.air or 0))
            local nearest = 1e9
            for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" then nearest = math.min(nearest, math.abs(d.x - m.zone)) end end
            check(nearest > 1400, "no American near the landing zone: " .. math.floor(nearest))
            for i = 1, 6 do spread = math.max(spread or 0, math.abs(m.air[i].x - m.zone)) end
            check(spread < 150, "your six land together: " .. math.floor(spread))
            local before, trees = 0, select(2, W.openGround(m.zone))
            for _, o in ipairs(player.forest) do if math.abs(o.x - 5000) < 190 and math.abs(o.y - 360) < 190 then before = before + 1 end end
            check(trees <= before, "on open ground")
            say("  trees and rocks on the landing zone: " .. trees .. ", in the middle of the field " .. before)
            check(player.deployedTroops[1].y > 5000, "out of everyone's reach")
        elseif s == 20 then
            landed, spread = not m.air, 0
            for i = 1, 6 do
                local d = player.deployedTroops[i]
                if d.dead ~= 1 then
                    spread = math.max(spread, math.abs(d.x - m.zone))
                else
                    say(("  one died: x %d y %d"):format(d.x, d.y))
                end
            end
        elseif s >= 40 and s % 5 == 0 then -- (the first of them, and the two lots that come after)
            for i = #player.deployedTroops, 1, -1 do
                if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end
            end
        end
    end, 140)
    check(landed and spread < 1200, "all down round the zone: " .. tostring(spread))
    check(page == 4 and front == 48, "drop zone cleared: the front at " .. tostring(front))
    page, front = fight("brand", "command", function(m, s)
        if s > 10 then
            for i = #player.deployedTroops, 1, -1 do
                if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end
            end
            player.mineField = {}
            walk(m.tent)
            for i = 1, 6 do player.deployedTroops[i].y = 360 player.deployedTroops[i].targety = 360 end
        end
    end, 60)
    check(page == 4 and front == 50, "command post taken: the front at " .. tostring(front))
    local gone
    page, front = fight("brand", "command", function(m, s) -- the same with the tent blown up
        if s == 5 then W.clear(m.tent - 260, m.tent + 260) end
        if s > 10 then
            for i = #player.deployedTroops, 1, -1 do
                if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end
            end
            player.mineField = {}
            walk(m.tent)
            gone = m.gone and not inHQTent(player.deployedTroops[1])
        end
    end, 60)
    check(gone and page == 4 and front == 50, "a blown up command post counts once its place is held: " .. tostring(front))

    -- ---------------------------------------------------------------- the co-op's Paradrop: who jumps, who walks
    fight("wehr", "breakout", function(_, s)
        if s ~= 1 then return end
        local length = player.endLine
        for i = 1, 6 do -- (three players, two men each; the first with the Fallschirmjäger)
            local d = player.deployedTroops[i]
            d.coopSeat, d.gsGroup = math.ceil(i / 2), i <= 2 and "fj" or nil
        end
        G.coopWar.setDrop({ type = "drop", map = 60, level = 2, us = 18, friend = "fj", players = 3 })
        local d = player.gsSpecial
        d.clock = 12
        W.inTheAir(d)
        local ok, back = true, 0
        for _, t in ipairs(player.deployedTroops) do
            if t.faction == "axis" and (t.x - d.zone) * (d.look[2] + 640 - d.zone) > 0 then back = math.max(back, math.abs(t.x - d.zone)) end
        end
        for i = 1, 6 do
            local t = player.deployedTroops[i]
            local away = math.abs(t.x - d.zone)
            if i <= 2 then ok = ok and away < 200
            else ok = ok and away > back and t.y == (i <= 4 and -40 or 760) end
        end
        check(ok, "the Fallschirmjäger on the zone, one squad from the top and one from the bottom behind the Americans")
        check(not d.look[1] and d.look[2] == d.look[3], "both from the same side, and their windows start there")
        for i = 1, 6 do
            local t = player.deployedTroops[i]
            t.coopSeat, t.gsGroup, t.y, t.targety = nil, nil, 360, 360
        end
        player.gsSpecial, player.endLine = nil, length
        walk(length + 50)
    end, 40)

    -- ---------------------------------------------------------------- ranks, medals, letters, ribbons
    check(rankTell(1) == "Fähnrich" and rankTell(12) == "Generalfeldmarschall" and rankTell(13) == "Mud and Blood Grand Master",
        "German ranks")
    check(missionLine == germanLine, "the German line at the start")
    local man = { awards = { { name = "Medal of Valor", icon = 9 } } }
    giveAward(man, "Combat Veteran", 4)
    check(man.awards[2].name == "Infanterie-Sturmabzeichen" and hasAward(man, "Combat Veteran") and not hasAward(man, "Lone Wolf"),
        "a German medal, known by the game's name")
    check(hasAward(man, "Medal of Valor") and man.awards[1].name == "Deutsches Kreuz in Gold", "one given before is renamed")
    local text = G.germanLetter("A German sniper fired from about 40 yards away. A German Panzer IV followed. America owes him a debt. "
        .. "He walked 2.00 miles with us.")
    check(text == "An American sniper fired from about 40 metres away. An American Sherman followed. We owe him a debt. "
        .. "He walked 3.22 kilometres with us.", "a letter: " .. text)
    -- his death card: the day he fell is the war's, he is as old as he was, and the dates are always the same
    local function dates(s) return table.concat({ G.deathCardDates(s) }, " ") end
    for _, age in ipairs({ 17, 24, 61 }) do
        for id = 1, 400 do
            local bd, bm, by, d, m, y = G.deathCardDates({ name = "Graf", id = id, age = age, gsFell = 205 })
            local old = y - by - ((bm > m or bm == m and bd > d) and 1 or 0)
            if old ~= age or bd > 28 or bm > 12 then check(false, ("man %d, %d: born %d.%d.%d, %d at his death"):format(id, age, bd, bm, by, old)) break end
        end
    end
    local _, _, _, d, m, y = G.deathCardDates({ name = "Graf", id = 7, age = 20, gsFell = 11 })
    check(d == 17 and m == 6 and y == 1944, "the war's day 11 is 17 June 1944: " .. table.concat({ d, m, y }, "."))
    check(dates({ name = "Graf", id = 7, age = 20, gsFell = 11 }) == dates({ name = "Graf", id = 7, age = 20, gsFell = 11 }), "the same card twice")
    check(select(6, G.deathCardDates({ name = "Graf", age = 20, yearOfDeath = 1945 })) == 1945 and select(3, G.deathCardDates({ name = "Graf", age = 20, yearOfDeath = 1945 })) == 1925,
        "one lost before the days were kept: the years only")
    local letterOf = { name = "Graf", id = 7, awards = {}, patrols = 1, dateOfDeath = 3 }
    require("includes/condolence").write(letterOf, nil, { witnesses = {}, comrades = {}, firing = {}, nearby = 0 }, "bleed", 10, 1, nil, player)
    check(letterOf.gsFell == W.day(player), "the letter notes the war's day: " .. tostring(letterOf.gsFell))
    -- the SS man's notice and the Brandenburger's censored letter, over every kind of death the game writes about
    local Letter, warm, shown, read = require("includes/condolence"), {}, {}, 0
    local KINDS = { { "shot", weapon = "m1" }, { "shot", weapon = "bar" }, { "vehicle", vehicle = "sherman" }, { "blast", explosive = "arty" }, { "fragment", explosive = "mortar" },
        { "blast", explosive = "mine", attacker = "your son", friendly = true }, { "melee" }, { "flamer" }, { "molotov" }, { "wire" }, { "gas" }, { "crew", vehicle = "halfTrack" }, {} }
    for _, unit in ipairs({ "ss", "brand" }) do
        for n = 1, 260 do
            local k = KINDS[n % #KINDS + 1]
            local scene = { place = ({ "in a trench", "in the open", "in a room of a farmhouse" })[n % 3 + 1], comrades = n % 2 == 0 and { "C. Meier", "Schubert" } or {},
                witnesses = {}, firing = {}, nearby = n % 2 * -2 + 2, underFire = n % 5 == 0 }
            local wound = k[1] and { kind = k[1], weapon = k.weapon, vehicle = k.vehicle, explosive = k.explosive, attacker = k.attacker or (not k.vehicle and "a Wehrmacht soldier" or nil),
                friendly = k.friendly, range = 40 + n, burst = 3, scene = scene, time = 1 } or nil
            local s = { name = "Graf", id = n, gsGroup = unit, awards = {}, patrols = n % 20, kills = n % 7, hthKills = n % 3, shots = 40, hits = 12, longShot = 400, totalGround = 9000,
                level = n % 11 + 1, spec = n % 9 == 0 and "officer" or "rifle", dateOfDeath = 3, serviceRecord = { timesDowned = n % 4, panics = n % 2 } }
            local text = Letter.write(s, wound, scene, ({ "instant", "bleed", "burn", "?" })[n % 4 + 1], 30, n, nil, player)
            text = Letter.finish(text, 3, { id = 5, name = "Lorenz", ago = 0 })
            local body = text:gsub("^[^\n]*\n\n", "")
            read = read + 1
            if unit == "ss" then
                for _, w in ipairs({ "sorry", "sympathy", "grieve", " I ", "proud", "affection", "family", "C. Meier", "Schubert", "Lorenz", "Graf", "your son threw", "nil" }) do
                    if body:find(w, 1, true) then warm[#warm + 1] = w .. ": " .. body end
                end
                if not (body:find("three men we lost", 1, true) and body:find("proof of ancestry", 1, true) and body:find("went out on", 1, true)) then warm[#warm + 1] = "not whole: " .. body end
                if G.ssNotice(s, text) ~= text then warm[#warm + 1] = "made twice" end
            else
                local open = G.censoredLetter(text):gsub("\1.-\2", "#")
                for _, w in ipairs({ "He was in a trench", "He was in the open", "metres away", "C. Meier", "Schubert were", "fired his", "\1", "\2" }) do
                    if open:find(w, 1, true) then shown[#shown + 1] = w .. ": " .. open end
                end
                if not open:find("#", 1, true) or not open:find("commanding officer", 1, true) then shown[#shown + 1] = "nothing censored: " .. open end
            end
        end
    end
    check(#warm == 0, read / 2 .. " SS notices, nothing warm in them: " .. #warm .. " " .. tostring(warm[1]))
    check(#shown == 0, "Brandenburgers: where and how is under the bars: " .. #shown .. " " .. tostring(shown[1]))
    local ribs, casualty = player.ribs, player.casualty
    player.ribs, player.casualty = { 63, 34 }, 7
    local function won(map, level, lost)
        player.ribs[#player.ribs + 1] = 28 -- (the calendar's)
        W.giveRibbon({ map = map, level = level, casualty = 7 - lost }, #player.ribs - 1)
        return table.concat(player.ribs, " ")
    end
    check(won(50, 1, 2) == "63 34 40" and won(50, 3, 0) == "63 34 42" and won(50, 3, 1) == "63 34 42", "Vire: plain, gold, never back")
    check(won(24, 2, 0) == "63 42 35", "Bocage in silver: nobody lost")
    player.ribs, player.casualty = ribs, casualty

    -- ---------------------------------------------------------------- the command abilities
    local american = { "Sherman", "M10", "Greyhound", "GreyHound", "Churchill", "Priest", "Howitzer", "Garand", "29th", "Ranger",
        "French", "Free ", "B%-17", "P%-?38", "P%-?47", "Brits", "GI", "Big Red", "Deuce", "Airborne", "airborne", "Allied", "Westpointer" }
    for id = 1, 35 do
        local words = _G["skillText_" .. id] .. " " .. _G["playerSkillText_" .. id]
        for _, w in ipairs(american) do if words:find(w) then check(false, "ability " .. id .. " says " .. w .. ": " .. words) end end
    end
    -- each unit's own: never one that doesn't fit, never the same twice, enough for twelve slots
    local unit, skill = player.gsUnit, player.skill
    for _, u in ipairs(W.UNITS) do
        player.gsUnit, player.skill = u.id, {}
        for i = 1, 12 do player.skill[i] = { id = 0, name = "", rarity = 0, timer = 0, use = 0 } end
        player.skillCredit = 12
        local got, same = {}, false
        for i = 1, 12 do
            local p = player.skillPick
            G.fitOffers()
            if p[1].id == p[2].id or p[2].id == p[3].id or p[1].id == p[3].id then same = true end
            local id = p[i % 3 + 1].id
            same = same or got[id]
            got[id] = true
            abilityClick(i % 3 + 1)
        end
        local n = 0
        for _ in pairs(got) do n = n + 1 end
        check(n == 12 and not same, u.id .. ": twelve different abilities, " .. n)
        if u.id == "volks" then check(not (got[4] or got[33] or got[24]), "no Tiger, Panther or Stuka for the Volkssturm") end
    end
    player.skillPick[1].id, player.gsUnit = 33, "volks" -- (offered before there were lists)
    frames(1)
    check(player.skillPick[1].id ~= 33, "a Tiger on offer to the Volkssturm is taken back")
    player.gsUnit, player.skill, player.skillCredit = unit, skill, 0
    check(W.UNIT.brand.roles.commando and W.UNIT.jager.roles.sapper and W.UNIT.feld.roles.sapper and W.UNIT.ss.roles.engy
        and not W.UNIT.ss.roles.commando and not W.UNIT.fj.roles.engy, "the roles that make sense")
    check(skillText_30 == "Nebelwerfer" and skillText_24 == "Stuka", "the abilities in German words")
    -- Flanking: behind the nearest Americans, then toward the squad
    local came, home = 0, 0
    page = fight("jager", "breakout", function(_, s)
        if s == 2 then
            local before, near = #player.deployedTroops, 1e9
            for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" and d.x > 500 then near = math.min(near, d.x) end end
            player.skill[1] = { id = 11, name = "x", rarity = 2, timer = 0, use = 0 }
            playerSkillClick(1)
            for i = before + 1, #player.deployedTroops do
                local d = player.deployedTroops[i]
                if d.faction == "allied" and d.gsGroup == "jager" and d.x > near + 200 and (d.y < 0 or d.y > 720) then d.flank, came = d.x, came + 1 end
            end
            check(came == 5 and player.skill[1].timer == 1740 and player.flanking == 0, "Flanking: five Jäger behind them, " .. came)
        end
        -- (nobody in their way, not the ones the game sends later either: they would stop and fight)
        for i = #player.deployedTroops, 1, -1 do if s >= 2 and player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        if s == 50 then
            for _, d in ipairs(player.deployedTroops) do
                -- (there already, or well on his way)
                if d.flank and d.dead ~= 1 and d.y > 0 and d.y < 720 and (d.x < 700 or d.x < d.flank - 2000 and d.targetx < 700) then home = home + 1 end
            end
            player.skill[1] = { id = 0, name = "", rarity = 0, timer = 0, use = 0 }
            walk(player.endLine + 50)
        end
    end, 80)
    check(page == 4 and home >= 4, "and they come to the squad: " .. home)
    fight("wehr", "breakout", function(_, s)
        if s == 2 then
            local tags = {}
            for id = 1, 35 do -- each of them used once, as a click on it would
                player.skill[1] = { id = id, name = "x", rarity = 3, timer = 0, use = 0 }
                local list, cars = #player.delayedAction, #player.deployedVehicles
                local ok, err = pcall(playerSkillClick, 1)
                if not ok then check(false, "ability " .. id .. ": " .. tostring(err)) end
                if #player.deployedVehicles > cars then tags[id] = player.deployedVehicles[#player.deployedVehicles].tag end
                if id == 3 or id == 15 then
                    check(mousePrompt == (id == 3 and 19 or 21), "ability " .. id .. " asks for a spot")
                    if id == 3 then precisionStrike(2000, 300, 9) else alliedWPPrefire(2000, 300, 3) end
                    local n = 0
                    for k = list + 1, #player.delayedAction do
                        local a = player.delayedAction[k].action
                        if a == "gsOwnV1Arrives" or a == "createExplosion" then n = n + 1 end
                        if a == "b17Run" or a == "wpFire" then n = -99 end
                    end
                    check(n == (id == 3 and 7 or 16), "ability " .. id .. ": " .. n .. " on their way")
                end
                mousePrompt, mousePromptLock, playerSkillNbr = 0, 0, 0
            end
            check(tags[4] == "panther" and tags[22] == "stug" and tags[33] == "tiger" and tags[27] == "clownCar" and tags[32] == "deuce",
                ("vehicles: %s %s %s %s %s"):format(tostring(tags[4]), tostring(tags[22]), tostring(tags[33]), tostring(tags[27]), tostring(tags[32])))
            player.skill[1] = { id = 0, name = "", rarity = 0, timer = 0, use = 0 }
        elseif s == 12 then
            walk(player.endLine + 50)
        end
    end, 40)

    -- ---------------------------------------------------------------- the battle conditions
    check(#G.CONDITIONS == 74 and conditionTitle_56 == "THE RED BERETS", "74 conditions in German words")
    for id, c in ipairs(G.CONDITIONS) do
        if not (c[1] and c[2]) or (c[1] .. c[2]):find("Kraut") then check(false, "condition " .. id) end
    end
    local function commandos()
        local k = 0
        for _, d in ipairs(player.deployedTroops) do if d.gsUsCommando then k = k + 1 end end
        return k
    end
    local seenC, closest = 0, 1e9
    conditions = { 56, 57, 63 }
    fight("wehr", "breakout", function(m, s)
        if s == 1 then
            seenC = commandos()
            check(alive("allied", false) == 4 + 6 + 1, "six Volksgrenadiers and the Kreisleiter came along: " .. alive("allied", false))
        elseif s == 30 then
            local xp = player.experience
            for _, d in ipairs(player.deployedTroops) do if d.id == m.boss then d.health, d.dead = 0, 1 end end
            m.xpWas = xp
        elseif s == 33 then
            check(not m.boss and player.experience == m.xpWas + 50, "his end is worth 50 XP")
        elseif s == 100 then
            walk(player.endLine + 50)
        end
        if s > 60 then for _, d in ipairs(player.deployedTroops) do if d.gsUsCommando then closest = math.min(closest, d.x) end end end
    end, 130)
    check(seenC == 6 and closest < 7000, "six commandos hunt you: " .. seenC .. ", closest " .. math.floor(closest))
    conditions = { 61, 66, 68 }
    fight("ss", "bunker", function(_, s)
        if s == 1 then
            local fausts, tiger = 0, false
            for _, l in ipairs(player.lootables) do if l.name == "loot_panzerFaust" and l.gsYours then fausts = fausts + 1 end end
            for _, v in ipairs(player.deployedVehicles) do if v.faction == "allied" and v.tag == "tiger" then tiger = true end end
            check(fausts == 6 and tiger and alive("allied", false) == 4, "a Panzerfaust each, a Tiger, four stragglers: " .. fausts .. " " .. tostring(tiger))
        elseif s == 10 then
            walk(player.endLine + 50)
        end
    end, 40)
    -- the Golden Pheasant with the SS: he has to live
    conditions = { 63, 21, 22 }
    local won = {}
    for try = 1, 2 do
        local before, foundBoss
        fight("ss", "breakout", function(m, s)
            local boss
            for _, d in ipairs(player.deployedTroops) do if d.id == m.boss then boss = d end end
            if s == 1 then
                before, foundBoss = player.experience, boss ~= nil and m.duty
            elseif s == 5 and try == 2 then
                boss.health, boss.dead = 0, 1
            elseif s > 10 then
                walk(player.endLine + 50)
            end
            if try == 1 and boss then boss.health, boss.dead = 100, 0 end
        end, 40)
        check(foundBoss, "the SS guard him")
        won[try] = player.experience - before
    end
    check(won[1] > 0 and won[2] == 0, "alive " .. won[1] .. " XP, dead " .. won[2])
    seenC = 0
    conditions = { 56, 26, 55 }
    fight("fj", "rearguard", function() seenC = math.max(seenC, commandos()) end, 560)
    check(seenC > 0, "commandos in the last waves: " .. seenC)
    conditions = { 10, 21, 22 }

    -- ---------------------------------------------------------------- half way, saved, loaded
    menu_campaignButton()
    press("gsWarTake_1")
    press("menu_go")
    frames(90)
    check(ProfileStore.save(SLOT, player), "saved in a battle")
    player = ProfileStore.load(SLOT)
    menuPage, player.gameState = 1, 1
    frames(2)
    check(player.ui_gameStarted == 1 and player.gsWar.mission, "loaded with its mission")
    menu_campaignButton()
    check(P.view == "units", "a battle left half way: the units")
    press("gsWarStart")
    check(P.view == "brief", "CONTINUE leads to its briefing")
    press("menu_go")
    check(player.gameState == 0, "and into it")
    player.gameState, menuPage = 1, 1
    frames(2)

    -- ---------------------------------------------------------------- the war lost
    menu_campaignButton()
    press("gsWarUnit_wehr")
    press("gsWarStart")
    player.gsWar.front = 330
    W.makeOffers()
    press("gsWarTake_1")
    press("menu_go")
    for _ = 1, 300 do keepAlive() walk(100) frames(1) if player.gameState ~= 0 then break end end
    check(not player.gsWar.over and player.gsWar.stand and #player.gsWar.offers == 1 and player.gsWar.offers[1].type == "berlin", "Berlin: one last stand is left")
    menu_backButton()
    frames(2)
    menu_campaignButton()
    player.ribs[#player.ribs + 1] = 42
    press("gsWarTake_1")
    press("menu_go")
    check(player.gameState == 0, "the last stand begins")
    for _ = 1, 300 do keepAlive() walk(100) frames(1) if player.gameState ~= 0 then break end end
    check(player.gsWar.over and not player.gsWar.stand, "lost as well: the war is over")
    menu_backButton()
    frames(2)
    menu_campaignButton()
    check(menuPage == 6 and P.view == "war", "told on the Campaign page")
    press("gsWarAgain")
    check(player.gsWar.day == 1 and player.gsWar.front == W.START and player.experience < 1000 and player.gsWars.ss, "a new war, the others kept")
    check(hasRib(42) and player.rank == 1 and player.skill[1].id == 0, "the ribbons stay, rank and abilities start again")

    -- ---------------------------------------------------------------- a campaign from before this
    player.gsWar, player.gsUnit, player.gainz, player.dayz = nil, nil, 64, 60
    menuPage = 1
    frames(2)
    menu_campaignButton()
    check(P.view == "units" and W.started(player), "an older campaign counts as the Wehrmacht's war")
    press("gsWarStart")
    check(player.gsWar.front == 64 and player.gsWar.day == 59, "with its place and day: " .. player.gsWar.front .. ", " .. player.gsWar.day)

    -- and out by the switch
    local function tab(id) P.since = -10 MainMenu.activate("gsTab_" .. id) end
    tab("squad")
    check(menuPage == 3, "the SQUAD tab")
    tab("career")
    check(menuPage == 2, "the CAREER tab")
    tab("options")
    check(menuPage == 8, "the OPTIONS tab")
    tab("campaign")
    check(menuPage == 6 and P.view == "war", "and CAMPAIGN, back at the missions")
    press("menu_back")
    press("menu_back")
    check(menuPage == 1, "out")
    MainMenu.activate("gsWarSide_us")
    check(G.campaignSide() == "us" and G.chosenSide() == "us" and not W.on(), "U.S. ARMY: both American again")
    frames(2)
    say(string.format("warGame: %d passed, %d failed", passes, fails))
    love.event.quit(fails == 0 and 0 or 1)
end
