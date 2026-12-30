-- germanSide: the British, the Canadians and the 2nd Armored (script_warAllies.lua, script_allyLooks.lua) in the REAL game, headless:
-- what each of them does, their vehicles, the words. How they look: tests/allyLooks. Every one of them in every mission: tests/forcesGame (MAINS="british canadian").
--   lovec tests/alliesGame       (SEED=n for another run)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))

function love.load()
    local t = assert(loadfile(HERE .. "/../stepsKit.lua"))().open(HERE, "wehr")
    local G, W, P = t.G, t.W, t.G.warPages
    local check, press, frames, T, say = t.check, t.press, t.frames, t.T, t.say
    W.HARDER = 0
    local said, plainSay = {}, anounceStuff
    anounceStuff = function(s, ...) said[#said + 1] = tostring(s) return plainSay(s, ...) end
    local function heard(words) return table.concat(said, "|"):find(words, 1, true) ~= nil end

    local function begin(kind, main, day)
        if player.gameState == 0 then player.gameState = 1 end
        clearNPCs()
        for i = 1, 6 do local d = T()[i] d.lootFaust, d.dead, d.health, d.retreating, d.pinned = 0, 0, d.maxHealth, 0, 0 end
        player.delayedAction, player.topParticles = {}, {}
        menuPage = 6
        P.show("units")
        press("gsWarUnit_wehr")
        press("gsWarStart")
        local war = player.gsWar
        war.front, war.mission, war.over, war.stand, player.ui_gameStarted, player.jagers = 60, nil, nil, nil, 0, 0
        war.offers = { W.offer(kind, { front = 60, day = 1 }), W.offer("breakout", war), W.offer("counter", war) }
        local m = war.offers[1]
        m.level, m.day, m.forced, m.map = 3, day or 1, { main = main, brings = true }, 60
        press("gsWarTake_1")
        bcReset()
        for i, id in ipairs({ 10, 21, 22 }) do player.bc[i] = { id = id } end
        said = {}
        press("menu_go")
        assert(player.gameState == 0, "no battle: " .. kind)
        for i = #player.deployedVehicles, 1, -1 do if player.deployedVehicles[i].faction == "axis" then table.remove(player.deployedVehicles, i) end end -- (the map's own)
        return m
    end
    local function up(d) return d.dead ~= 1 and d.health > 10 end
    local function foes() local l = {} for _, d in ipairs(T()) do if d.faction == "axis" and up(d) then l[#l + 1] = d end end return l end
    local function yours(x) for i = 1, 6 do local d = T()[i] d.dead, d.health, d.pinned, d.onFire, d.x, d.y = 0, 5000, 0, 0, x, 100 + i * 80 d.targetx, d.targety = d.x, d.y end end
    local function quiet() for _, d in ipairs(T()) do d.actionTimer, d.targetPointer = 5, 0 end end

    -- ---------------------------------------------------------------- the odds, and the card
    for i = 2, 6 do
        local sum = 0
        for _, f in ipairs(W.FORCE.main) do sum = sum + f[i] end
        check(sum >= 60 and sum <= 90, "column " .. i - 1 .. ": the 29th has the rest, " .. 100 - sum .. "%")
        local v = 0
        for _, share in ipairs(W.BRINGS.which[i - 1]) do v = v + share end
        check(v == (i == 2 and 0 or 100) and #W.BRINGS.which[i - 1] == #W.BRINGS.kinds, "the vehicles of column " .. i - 1 .. ": " .. v)
    end
    local came = {}
    for k = 1, 6000 do
        local f = W.force({ type = "counter", map = 20 + k % 300, level = 1 + k % 6, friend = ({ "wehr", "vg", "luft" })[k % 3 + 1], day = 1 + k % 80 })
        came[f.main] = (came[f.main] or 0) + 1
        for _, kind in ipairs(f.vehicles) do came[kind] = (came[kind] or 0) + 1 end
    end
    for _, k in ipairs({ "british", "canadian", "armored", "stuart", "firefly", "halftrack", "m16" }) do check((came[k] or 0) > 60, k .. " comes: " .. tostring(came[k])) end
    local card = { type = "counter", map = 60, level = 3, friend = "wehr", us = 18, day = 30, forced = { main = "armored", brings = true } }
    check(P.rows(card)[2][1] == "2ND ARMORED" and P.rows(card)[2][2]:find("2 Shermans, 1 half%-track", 1), "the card: " .. P.rows(card)[2][1] .. ", " .. P.rows(card)[2][2])
    card.forced = { main = "british", brings = true }
    check(P.rows(card)[2][2]:find("1 Sherman, 1 Sherman Firefly") and W.rumour(card):find("behind smoke"), "the British: " .. P.rows(card)[2][2])

    card.forced = { main = "canadian", unit = "ranger" }
    check(W.rumour(card):find("talk about commandos", 1, true) and not W.rumour(card):find("Ranger"), "the elite among them are commandos: " .. W.rumour(card))
    card.forced = { main = "armored", unit = "ranger" }
    check(W.rumour(card):find("talk about Rangers", 1, true), "and Rangers beside Americans: " .. W.rumour(card))

    -- ---------------------------------------------------------------- the British
    local smokes, plainSmoke = 0, artySmokeBlast
    artySmokeBlast = function(...) smokes = smokes + 1 return plainSmoke(...) end
    local m = begin("counter", "british")
    for s = 1, 42 do
        yours(2000)
        for i, d in ipairs(foes()) do d.x, d.targetx, d.health = 2900 + i * 20, 2900 + i * 20, 300 end
        quiet()
        frames(30)
    end
    check(smokes == 3 and heard("The British are laying smoke!"), "smoke in front of them: " .. smokes)
    local man = foes()[3]
    check(man.gsRegiment == "british" and man.tag == "axis" and man.gsArmy == "british", "a British man: " .. tostring(man.gsRegiment))
    local captain = { tag = "officer", faction = "axis", weapon = man.weapon, health = 100, maxHealth = 100, skill = 20 }
    W.dress(m, captain)
    check(captain.gsArmy == "british" and not captain.gsRegiment, "his officer is of the same army, and does nothing a plain man does")
    local guard = { tag = "axis", faction = "axis", weapon = { tag = "k98" }, health = 100, maxHealth = 100, skill = 20, spec = "", name = "x" }
    W.dress(m, guard)
    W.makePolice(m, guard)
    check(guard.tag == "feld" and guard.gsArmy == "british" and not guard.gsRegiment, "and so are the guards of his tent: " .. tostring(guard.tag) .. ", " .. tostring(guard.gsArmy))
    local rose = 0
    for _, d in ipairs(foes()) do d.pinned, d.state = 1, "pinned" end
    for _ = 1, 8 do W.second(m) end
    for _, d in ipairs(foes()) do if d.pinned == 0 then rose = rose + 1 end end
    check(rose >= #foes() / 2, "hard to pin: " .. rose .. " of " .. #foes() .. " up again in 8 s")
    -- the words the game puts on the screen
    local function shown(words) plainSay(words) return player.textCue[#player.textCue].name end
    for _, c in ipairs({ { "3 Americans left", "3 British left" }, { "One American is still near the tent!", "One Tommy is still near the tent!" }, { "Clear the American HQ!", "Clear the British HQ!" }, { "Vorwärts!", "Vorwärts!" } }) do
        check(shown(c[1]) == c[2], "\"" .. c[1] .. "\": " .. tostring(shown(c[1])))
    end

    -- ---------------------------------------------------------------- the Canadians
    m = begin("counter", "canadian")
    local fast, before = 0, {}
    for s = 1, 41 do
        yours(2000)
        for i, d in ipairs(foes()) do if not d.gsRush then d.x, d.targetx = 2700 + i * 15, 2700 + i * 15 before[d.id] = d.speed end d.health, d.pinned = 300, 0 end
        quiet()
        frames(30)
    end
    for _, d in ipairs(foes()) do if d.gsRush then fast = fast + 1 check(d.speed > before[d.id] and math.abs(d.targetx - 2000) < 60, "he runs at you: " .. d.speed .. ", " .. d.targetx) end end
    check(fast >= 3 and fast <= 5 and heard("The Canadians are charging!"), "a charge: " .. fast)
    for _ = 1, 14 do W.second(m) end
    for _, d in ipairs(foes()) do check(not d.gsRush and (not before[d.id] or d.speed == before[d.id]), "and gets his breath back: " .. tostring(d.speed)) end

    -- their morale, as Urb would have it: higher, two dice against being pinned, a loss shakes them, it climbs back slowly, and outnumbered they fight harder
    do
        local H = W.ALLY.heart
        m = begin("counter", "canadian")
        yours(500)
        for _, d in ipairs(T()) do if d.faction == "allied" then d.x, d.targetx = 500, 500 end end
        local men = {}
        for _, d in ipairs(foes()) do if d.gsArmy == "canadian" then men[#men + 1] = d end end
        for i, d in ipairs(men) do d.x, d.y, d.targetx, d.targety, d.pinned = 4000 + i * 5, 300, 4000 + i * 5, 300, 0 end
        m.clock = 1
        W.second(m)
        check(men[1].morale == H.start and men[#men].morale == H.start, "their morale: " .. men[1].morale)
        -- so many near misses: how many pin him, with one die (another army's man) and with two
        local function pinned(d, army, morale)
            local n, was = 0, d.gsArmy
            d.gsArmy = army
            for _ = 1, 1500 do
                d.pinned, d.state, d.morale, d.health, d.onFire, d.retreating, d.pinResist = 0, "idle", morale, 100, 0, 0, 0
                soldierMissed(T()[1].id, d.id, 0)
                if d.pinned ~= 0 then n = n + 1 end
                player.particles, player.deco = {}, {}
            end
            d.gsArmy, d.pinned, d.state = was, 0, "idle"
            return n / 15
        end
        local one, two = pinned(men[1], "british", 50), pinned(men[1], "canadian", 50)
        check(math.abs(one - 50) < 6 and math.abs(two - 25) < 5, ("a near miss pins: %.0f%% with one die, %.0f%% with two"):format(one, two))
        men[1].gsArmy, men[1].morale = "canadian", H.start
        say(("  Canadians: a near miss pins %.0f%% of them, %.0f%% of the others"):format(pinned(men[1], "canadian", H.start), one))
        men[1].morale, men[1].pinned, men[1].state = H.start, 0, "idle"
        men[1].gsDown, men[1].pinned = player.missionTime + 10, 1
        soldierMissed(T()[1].id, men[1].id, 0)
        check(men[1].pinned == 1, "who is held down stays down")
        men[1].gsDown, men[1].pinned = nil, 0
        -- one dies
        men[2].health, men[2].dead = -20, 1
        m.clock = 2
        W.second(m)
        check(men[1].morale == H.start - H.loss, "one dead beside him: " .. men[1].morale)
        W.second(m)
        check(men[1].morale == H.start - H.loss, "once")
        local low = men[1].morale
        for c = 3, 11 do m.clock = c W.second(m) end
        check(men[1].morale == low, "nothing back for " .. H.quiet .. " seconds: " .. men[1].morale)
        for c = 12, 41 do m.clock = c W.second(m) end
        check(men[1].morale > low + 7 and men[1].morale < low + 12, "then 1 every " .. H.slow .. " s: " .. men[1].morale)
        for i = 3, #men - 1 do men[i].health, men[i].dead = -20, 1 end
        W.second(m)
        check(men[1].morale == H.least and heard("they are shaken!"), "nearly all dead: " .. men[1].morale)
        -- alone among yours
        local skill = men[1].skill
        check(not men[1].gsGrit, "nobody of yours near")
        men[1].x, men[1].targetx = 600, 600
        W.second(m)
        check(men[1].skill == skill + H.skill and heard("outnumbered"), "outnumbered: " .. skill .. " to " .. men[1].skill)
        W.second(m)
        check(men[1].skill == skill + H.skill, "not twice")
        men[1].x, men[1].targetx = 6000, 6000
        W.second(m)
        check(men[1].skill == skill, "and back: " .. men[1].skill)
    end

    -- ---------------------------------------------------------------- the 2nd Armored, and every vehicle
    m = begin("counter", "armored", 25)
    local n, ride = #foes(), m.long.ride
    check(ride >= 3 and ride <= 4 and n + ride == W.count(m), "some of them ride: " .. n .. " and " .. tostring(m.long.ride) .. " of " .. W.count(m))
    for s = 1, 3 do m.clock = 1000 yours(2000) W.longSecond(m) end
    local tags = {}
    local all = {}
    for _, v in ipairs(player.deployedVehicles) do all[#all + 1] = v.faction .. " " .. v.tag .. (v.passengers and " " .. #v.passengers or "") if v.faction == "axis" then tags[v.tag] = v end end
    say("  2nd Armored: " .. table.concat(all, ", "))
    check(tags.sdkfz and #tags.sdkfz.passengers == ride and tags.panzer4 and tags.sdkfz.gsRide, "a half-track full of them, and a Sherman")
    for _, c in ipairs({ { "stuart", "puma", "Stuart" }, { "firefly", "panther", "Sherman Firefly" }, { "m16", "flakPanzer" } }) do
        m = begin("counter", "29th", 25)
        m.forced.vehicles = { c[1] }
        m.clock = 1000
        yours(2000)
        W.longSecond(m)
        local v
        for _, o in ipairs(player.deployedVehicles) do if o.faction == "axis" and o.tag == c[2] then v = o end end
        check(v and v.gsName == c[3] and (not c[3] or v.health == v.maxHealth and v.health > 100), c[1] .. ": " .. (v and v.tag .. ", " .. tostring(v.health) .. " health" or "none"))
        for _ = 1, 5 do yours(2000) frames(30) end
        check(ProfileStore.save("saveMNB3.lua", player), c[1] .. ": saved")
    end

    check(shown("3 Americans left") == "3 Americans left", "and Americans stay Americans in their own missions")
    t.done("alliesGame")
end
