-- germanSide: what the tests of the units' own doctrine steps share (tests/ssStepsGame, fjStepsGame, brandStepsGame; the Volkssturm's is older and
-- stands alone). The REAL game, headless: see tests/warGame for how it is started. A step is switched on by itself in the war's book, so that nothing
-- else can be what is measured.
--   local Kit = dofile(... "/../stepsKit.lua")   local t = Kit.open(HERE, "ss")   ...   t.done("ssStepsGame")
local Kit = {}

-- the game's own files with our patches of qm.toml in them (the headless game runs no patches)
local PATCHES = { "germanSide-callChance", "germanSide-radioCalls", "germanSide-campaignGrenade" }

function Kit.open(HERE, unit)
    local t = { fails = 0, passes = 0 }
    local BASE = HERE .. "/../../"
    local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/%w+$", "") -- (tools/doctrineMap opens it as tests/doctrineGame)
    local H = assert(loadfile(WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua"))()
    t.say = H.print
    function t.check(c, m) if c then t.passes = t.passes + 1 else t.fails = t.fails + 1 t.say("FAIL " .. m) end return c end
    local check = t.check
    H.VANILLA = WORKSPACE .. "/game-versions/current"
    local seed = tonumber(os.getenv("SEED")) or 5
    love.math.setRandomSeed(seed)
    math.randomseed(seed)
    H.install()
    local toml, ai = H.readFile(BASE .. "qm.toml"), H.readFile(H.VANILLA .. "/includes/ai.lua")
    for _, id in ipairs(PATCHES) do
        local from = assert(toml:find('id = "' .. id .. '"', 1, true), id)
        local pattern, payload = toml:match("pattern = ([^\n]*)\r?\n", from):gsub("\r$", ""), toml:match("payload = ([^\n]*)\r?\n", from):gsub("\r$", "")
        pattern, payload = pattern:sub(2, -2), payload:sub(2, -2)
        if toml:match('position = "(%w+)"', from) == "after" then payload = pattern .. "\n" .. payload end
        local a, b = ai:find(pattern, 1, true)
        check(a, id .. " fits the game")
        ai = ai:sub(1, a - 1) .. payload .. ai:sub(b + 1)
    end
    package.preload["includes/ai"] = function() return assert(loadstring(ai, "@includes/ai.lua"))() end
    assert(loadstring(H.readFile(H.VANILLA .. "/main.lua"), "@main.lua"))()
    for k, v in pairs(_G) do if type(k) == "string" and k:match("^steam") and type(v) == "function" then _G[k] = function() end end end
    for name in toml:gmatch('require%("includes/mods/germanSide/(%w+)"%)') do assert(loadfile(BASE .. "script_" .. name .. ".lua"), "script_" .. name)() end
    love.load()
    local G = germanSide
    local W, P, Doc, M = G.war, G.warPages, G.doctrine, G.DOCTRINE
    t.G, t.W, t.Doc, t.K = G, W, Doc, G.doctrineKit
    local C = require("includes/campaignBriefing")
    G.makeGunPictures = function() return true end
    t.mx, t.my = 300, 300
    love.mouse.getPosition = function() return t.mx, t.my end
    love.mouse.getX = function() return t.mx end
    love.mouse.getY = function() return t.my end
    love.mouse.isDown = function() return false end
    function t.frames(n) for _ = 1, n do love.update(1 / 30) end end
    function t.press(id) P.since = -10 return C.activate(id) end
    function t.T() return player.deployedTroops end
    function t.book() return player.gsWar.doctrine end
    local frames, press, T = t.frames, t.press, t.T
    t.said = {}
    local plainSay = anounceStuff
    anounceStuff = function(s, ...) t.said[#t.said + 1] = tostring(s) return plainSay(s, ...) end
    function t.heard(s) return table.concat(t.said, "|"):find(s, 1, true) ~= nil end

    menuPage, player.gameState = 1, 1
    frames(2)
    MainMenu.activate("gsWarSide_german")
    menu_campaignButton()
    press("gsWarUnit_" .. unit)
    press("gsWarStart")
    frames(20)
    check(W.on() and W.unitOf().id == unit and M.BUILT[unit], "a war of " .. unit)
    local map, own = Doc.mapOf(player), 0
    for _, n in ipairs(map.nodes) do
        if n.own and n.kind ~= "trait" then
            own = own + 1
            check(n.built, n.name .. " is built")
            check(n.kind ~= "act" or Doc.ACTS[n.name], n.name .. " can be pressed")
        end
    end
    check(own == 36, "36 of their own: " .. own)
    t.map = map

    function t.only(...) -- these steps and no others
        t.book().has = {}
        for _, name in ipairs({ ... }) do
            assert(map.byName[name], name)
            t.book().has[name] = true
        end
    end
    -- the unit's roles for its six, so that there is a gunner, a medic and an officer: the same men each time
    t.roles = { "rifle", "gunner", "medic", "officer", "rifle", "light" }
    function t.start(kind, level)
        if player.gameState == 0 then
            player.gsWar.mission, player.gameState, player.ui_gameStarted = nil, 1, 0
            clearNPCs() -- (as the end of a mission does)
        end
        menuPage = 6
        for i = 1, 6 do
            local d = T()[i]
            d.dead, d.health, d.spec = 0, d.maxHealth, t.roles[i]
            d.molotov, d.lootFrag, d.medicBag, d.lootFaust, d.shrek, d.shrekAmmo, d.shrekShot, d.buff, d.bipod = 0, 0, 0, 0, 0, 0, 0, {}, 0
        end
        P.show("war")
        local war = player.gsWar
        war.front, war.over = 60, nil
        war.offers = war.offers or {}
        local harder = W.HARDER
        W.HARDER = 0 -- (a harder card has more men: the numbers here are compared)
        war.offers[1] = W.offer(kind, war)
        W.HARDER = harder
        war.offers[1].level, war.offers[1].map, war.offers[1].forced = level or 2, 60, {} -- (forced: the plain 29th, script_warForces.lua)
        press("gsWarTake_1")
        for i = 1, 3 do player.bc[i] = { id = 1 } end
        press("menu_go")
        frames(3)
        t.m = war.mission
        mousePrompt, t.said = 0, {}
        return check(player.gameState == 0 and t.m, kind .. " starts")
    end
    -- a day over without the pages: what is written into the war (W.endDay) and the next field
    function t.over(won)
        local m = t.m
        W.endDay(player.gsWar, m.type, won)
        player.gsWar.offers = W.three(player.gsWar)
    end
    function t.foes(gone) -- no Americans, or blind ones
        for i = #T(), 1, -1 do if T()[i].faction == "axis" then if gone then table.remove(T(), i) else T()[i].detectRange = 0 end end end
    end
    function t.alone() for i = #T(), 1, -1 do if T()[i].faction == "allied" and T()[i].playerControlled ~= 1 then table.remove(T(), i) end end end -- no friends either
    function t.yank(x, y, spec)
        spawnAxisTroops(x, y, spec or "")
        local d = T()[#T()]
        d.x, d.y, d.targetx, d.targety, d.detectRange, d.gsCame, d.stealth, d.buff = x, y, x, y, 0, true, 0, {}
        d.maxHealth, d.health, d.pinned, d.state, d.flagged, d.frags, d.gsWarMan = 100, 100, 0, "idle", 0, 0, true -- (or W.second gives him his level's health)
        return d
    end
    function t.place(x, y)
        for i = 1, 6 do
            local s = T()[i]
            s.dead, s.health, s.state, s.pinned, s.x, s.y = 0, s.maxHealth, "idle", 0, x + i * 12, (y or 200) + i * 25
            s.targetx, s.targety, s.onFire, s.gsAtX, s.gsStill, s.confused, s.morale = s.x, s.y, 0, nil, 0, 0, 100
        end
    end
    function t.blind() for i = 1, 6 do T()[i].detectRange = 0 end end -- yours see nobody, so they shoot at nobody
    function t.friends() local n = 0 for _, d in ipairs(T()) do if d.faction == "allied" and d.playerControlled ~= 1 and d.dead ~= 1 then n = n + 1 end end return n end
    function t.bonus(i, k) for _, b in ipairs(T()[i].buff) do if b.buffType == "gsDoctrine" then return b[k] or 0 end end return 0 end
    function t.vehicle(spawn, x, y)
        spawn()
        local v = player.deployedVehicles[#player.deployedVehicles]
        v.x, v.y, v.targetx, v.targety, v.operationalTimer, v.detectRange = x, y, x, y, 2000, 0
        return v
    end
    function t.act(name) return Doc.act(name) end
    function t.click(x, y) -- as the game's click on the artillery prompt does (main.lua ~4678)
        if not check(mousePrompt == 9 and Doc.aiming(), "it asks for a spot") then return end
        local man = T()[convertedId(mousePrompter)]
        man.callID, man.callx, man.cally, mousePrompt = 3, x, y, 0
        frames(1)
    end
    function t.second() Doc.second(t.m) end
    function t.wait(seconds) -- the clock alone: nobody moves
        player.missionTime = player.missionTime + seconds
        t.m.clock = t.m.clock + seconds
        t.second()
    end
    function t.bare() -- an empty field: nothing to drive round, nothing to hide behind
        player.forest, player.rocks, player.placeables, player.buildings, player.groundType, player.deployedVehicles = {}, {}, {}, {}, {}, {}
        player.losBlockers, player.mineField, player.delayedAction = {}, {}, {}
    end
    function t.run(i, seconds) -- how far a man runs in so many seconds (the number on him says nothing: moveBonus did nothing until 2026-12-26)
        local d = T()[i]
        d.x, d.y, d.targetx, d.targety, d.pinned, d.state, d.temporaryStop, d.confused = 1500, 300, 4000, 300, 0, "idle", 0, 0
        t.second()
        frames(40)
        local x = d.x
        frames(math.floor(seconds * 30))
        return d.x - x
    end
    function t.loot(name) local n = 0 for _, l in ipairs(player.lootables) do if l.name:find(name, 1, true) then n = n + 1 end end return n end
    function t.explosions(tag) local n = 0 for _, a in ipairs(player.delayedAction) do if a.action == "createExplosion" and a.arg1 == tag then n = n + 1 end end return n end

    function t.done(name)
        t.start("breakout", 2)
        -- a save in the middle of it, and in co-op they rest
        check(ProfileStore.save("saveMNB3.lua", player), "saved in the middle of it")
        player = ProfileStore.load("saveMNB3.lua")
        frames(60)
        local one
        for _, n in ipairs(map.nodes) do if n.own and n.kind == "on" then one = n.name end end
        t.only(one)
        check(W.mission() and W.knows(one), "and loaded")
        local plainOpen = G.coopProfileOpen
        G.coopProfileOpen = function() return "campaign" end
        check(not W.knows(one), "in co-op they rest")
        G.coopProfileOpen = plainOpen
        t.say(string.format("%s: %d passed, %d failed", name, t.passes, t.fails))
        os.exit(t.fails == 0 and 0 or 1)
    end
    return t
end

return Kit
