-- What a doctrine's bonus is worth (plans/doctrine.md): the same fight in the real campaign code, headless, once plain and once with each
-- bonus on your six men. Not a test: it measures. Open ground, nobody gives orders, so compare the rows; it is no real mission. The game sends
-- its own reinforcements after the 14 (20 to 30 men on the field more at the end), in every row alike.
--   lovec tools/doctrineFights     WHAT=health (part of a name; default: all)  PART=1/5  FROM=11 (the list from there on)  N=30 fights each (2.5 s
--   a fight with five of these running)  SEED=5  FOES=14 FRIENDS=2
--   LEVEL=3 (W.LEVELS). PINS=1: only looks whether "harder to pin" lasts (it doesn't)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tools/doctrineFights$", "")
local function env(n, d) return tonumber(os.getenv(n)) or d end

-- buff: fields of the game's buffs (buffer, urb_engine.lua ~26794), for as long as it says; once: at a second of the fight
local BONUS = {
    { "plain", {} },
    { "health +10", { health = 10 } }, { "health +20", { health = 20 } }, { "health +45 (the SS)", { health = 45 } },
    { "skill +5", { skill = 5 } }, { "skill +10", { skill = 10 } }, { "skill +15", { skill = 15 } },
    { "pin resist 25", { buff = { pinResist = 25 } } }, { "pin resist 50", { buff = { pinResist = 50 } } }, { "never pinned", { buff = { pinResist = 100 } } },
    { "damage -10%", { buff = { damageResist = 10 } } }, { "damage -20%", { buff = { damageResist = 20 } } },
    { "aims faster (bulk 25)", { buff = { bulkBonus = 25 } } }, { "aims faster (bulk 50)", { buff = { bulkBonus = 50 } } },
    { "longer bursts 50%", { buff = { burstBonus = 50 } } },
    { "damage dealt +20%", { buff = { damageBonus = 20 } } },
    { "sees 25% further", { sight = 1.25 } },
    { "act: rapid fire 10 s", { at = 12, seconds = 10, act = { bulkBonus = 60, burstBonus = 100 } } },
    { "act: no pins 20 s", { at = 12, seconds = 20, act = { pinResist = 100 } } },
    { "act: no pins, half dmg 20 s", { at = 12, seconds = 20, act = { pinResist = 100, damageResist = 50 } } },
    { "act: +25 health at 20 s", { at = 20, heal = 25 } },
    { "act: up again at 15 s", { at = 15, rise = true } },
    { "foxholes, cover 40", { cover = 40 } }, { "sandbags, cover 55", { cover = 55 } },
    { "2 more friends", { friends = 2 } }, { "4 more friends", { friends = 4 } },
    { "all StG 44", { gun = "stg44" } }, { "one MG 42", { mg = true } },
    { "3 fewer Americans", { foes = -3 } },
    -- of the newer 16 everybody has (WHAT=new)
    { "new: LUCKY CHARM", { save = 1 } }, { "new: SQUAD LEADER, all near him", { buff = { skillBonus = 33 } } }, { "new: FRESH CLIP", { knows = "FRESH CLIP" } },
    { "new: KEEP LOW, dug in", { cover = 51, knows = "KEEP LOW" } }, { "new: dug in without it", { cover = 51 } },
    -- the first 16 steps everybody has, as script_doctrine.lua plays them, with the Americans' answer to 28 points
    { "general: what is always on", { health = 20, buff = { bulkBonus = 50, moveBonus = 15 }, foes = 2 } },
    { "general: the same, dug in", { health = 20, buff = { bulkBonus = 50, moveBonus = 15 }, foes = 2, cover = 51 } },
    { "general: only their answer", { foes = 2 } },
}
-- WHAT="call": the command abilities (script_warSkills.lua) that bring something which stays, at tier 1. Called `lead` seconds before the
-- Americans are there, as you would before an attack; Flanking needs somebody to come in behind
for _, c in ipairs({ { 4, "Panther" }, { 6, "Puma" }, { 11, "Flanking", 0 }, { 17, "Pak 38" }, { 22, "StuG" }, { 25, "Drilling" }, { 26, "251/22" }, { 27, "Volkssturm" },
    { 28, "Fallschirmjaeger" }, { 30, "Nebelwerfer" }, { 31, "leFH 18" }, { 32, "Volksgrenadiers" }, { 33, "Tiger" }, { 35, "Wespe" } }) do
    BONUS[#BONUS + 1] = { "call: " .. c[2], { call = c[1], lead = c[3] or 30 } }
end
BONUS[#BONUS + 1] = { "call: nothing", { lead = 30 } } -- (the row to compare those with)
-- WHAT="own": a unit's own steps as script_doctrine<Unit>.lua plays them, in a Breakout that is really going on (your men are the same recruits in
-- every row, so compare with "own: nothing")
BONUS[#BONUS + 1] = { "own: nothing", { unit = "ss" } }
for _, o in ipairs({ { "ss", "LAST MAN", "STAY DOWN!", "COUNTERATTACK", "HAMMER", "NUMBER TWO", "MG NEST" }, { "fj", "FEW AND ANGRY", "LAST MAGAZINE", "GREEN DEVILS", "WAY OUT", "GUN NEST", "COVERING FIRE", "TWO GROUPS" },
    { "brand", "THEIR PASSWORD", "GONE AGAIN", "IN THE BACK", "THUNDER" } }) do
    for i = 2, #o do BONUS[#BONUS + 1] = { "own: " .. o[i], { unit = o[1], knows = o[i] } } end
end

-- WHAT="who": who the Americans are (script_warForces.lua), as many of them as a Counterattack's card of that level says. LV=1: only that level
for level = 1, 6 do
    for _, f in ipairs({ { "29th" }, { "bro" }, { "vg" }, { "airborne" }, { "ranger" }, { "scout" }, { "french" }, { "29th", "ranger" }, { "29th", "gunner" }, { "bro", "ranger" } }) do
        if not os.getenv("LV") or env("LV") == level then
            BONUS[#BONUS + 1] = { ("who: %d %s %s"):format(level, f[1], f[2] or ""), { who = { level = level, main = f[1], unit = f[2] } } }
        end
    end
end

function love.load()
    local H = assert(loadfile(WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua"))()
    local say = H.print
    H.VANILLA = WORKSPACE .. "/game-versions/current"
    local seed = env("SEED", 5)
    love.math.setRandomSeed(seed) math.randomseed(seed)
    H.install()
    assert(loadfile(BASE .. "tests/panicPatch.lua"))()(H, BASE)
    assert(loadstring(H.readFile(H.VANILLA .. "/main.lua"), "@main.lua"))()
    for k, v in pairs(_G) do
        if type(k) == "string" and k:match("^steam") and type(v) == "function" then _G[k] = function() end end
    end
    for name in H.readFile(BASE .. "qm.toml"):gmatch('require%("includes/mods/germanSide/(%w+)"%)') do
        assert(loadfile(BASE .. "script_" .. name .. ".lua"), name)()
    end
    love.load()
    local G = germanSide
    G.makeGunPictures = function() return true end
    menuPage, player.gameState = 1, 1
    for _ = 1, 2 do love.update(1 / 30) end
    G.chooseCampaign("german")
    for _ = 1, 2 do love.update(1 / 30) end
    menu_campaignButton()
    menu_goButton()
    for _ = 1, 30 do love.update(1 / 30) end

    local N, FOES, FRIENDS = env("N", 30), env("FOES", 14), env("FRIENDS", 2)
    local level = G.war.LEVELS[env("LEVEL", 3)]
    local function copy(t, d)
        if type(t) ~= "table" or d > 4 then return t end
        local c = {}
        for k, v in pairs(t) do c[k] = copy(v, d + 1) end
        return c
    end
    local base = copy(player.deployedTroops[1], 1)
    local JOBS = { "rifle", "light", "gunner", "officer", "scout", "engy" }

    local function give(d, fields, seconds)
        buffer(d, "")
        local b = d.buff[#d.buff]
        b.buffType, b.buffTimer = "gsDoctrine", seconds or 999
        for k, v in pairs(fields) do b[k] = v end
    end
    local function man(id, x, y, own, skill)
        local t = copy(base, 1)
        t.id, t.x, t.y, t.targetx, t.targety, t.buff = id, x, y, x, y, {}
        t.health, t.maxHealth, t.dead, t.morale, t.xp, t.level, t.skill = 100, 100, 0, 100, 0, 1, skill
        t.playerControlled, t.npc = own and 1 or 0, own and 0 or 1
        weaponCreator(t.weapon, "k98")
        player.deployedTroops[#player.deployedTroops + 1] = t
        return t
    end

    local function fight(b)
        for _, l in ipairs({ "deployedTroops", "deployedVehicles", "forest", "rocks", "placeables", "groundType", "mineField", "buildings",
            "losBlockers", "lootables", "particles", "topParticles", "explosions", "fire", "delayedAction", "neutrals", "road" }) do
            if type(player[l]) == "table" then player[l] = {} end
        end
        player.gameState, player.landed, pause, player.winStreak, player.tension = 0, 1, 0, 0, 30
        for _, k in ipairs({ "bcModAssault", "bcModMinimumXp", "diff" }) do player[k] = 0 end
        local mine, foes = {}, {}
        G.war.knows = function(name) return name == b.knows end
        for i = 1, 6 do
            local t = man(1000 + i, 1000, 360 + (i - 3.5) * 60, true, 30 + (b.skill or 0))
            t.spec = JOBS[i]
            if i > 3 or b.gun then weaponCreator(t.weapon, b.gun or "g43") end
            if i == 3 then weaponCreator(t.weapon, b.mg and "mg42" or b.gun or "mg34") end
            t.health, t.maxHealth = 100 + (b.health or 0), 100 + (b.health or 0)
            if b.sight then t.detectRange = t.detectRange * b.sight end
            if b.buff then give(t, b.buff) end
            t.save, t.maxSave = b.save or 0, b.save or 0
            if b.cover then
                player.groundType[#player.groundType + 1] = { name = "sand", x = t.x - 25, y = t.y - 25, width = 50, length = 50, cover = b.cover,
                    radius = 0, cheeseID = i, rotation = 0, parts = "no", smoke = "no", water = "no", offSet = 0, midpoint = 0, noiseRange = 0 }
            end
            mine[i] = t
        end
        for i = 1, FRIENDS + (b.friends or 0) do man(2000 + i, 1060, 300 + (i - 1) * 50, false, 22).spec = "" end
        local function look(when) -- LOOK=1: where everybody is
            if not os.getenv("LOOK") then return end
            local line = { when }
            for _, v in ipairs(player.deployedVehicles) do line[#line + 1] = ("%s x%d y%d health %s"):format(tostring(v.tag), v.x, v.y, tostring(v.health)) end
            for i, t in ipairs(mine) do line[#line + 1] = ("%d: x%d y%d %d"):format(i, t.x, t.y, t.health) end
            line[#line + 1] = #player.deployedTroops .. " men on the field"
            say(table.concat(line, " | "))
        end
        if (b.lead or 0) > 0 then
            if b.call then
                player.skill[1] = { id = b.call, name = "x", rarity = 1, timer = 0, use = 0 }
                _G["performPlayerSkill" .. b.call](1)
            end
            for _ = 1, b.lead * 20 do love.update(1 / 20) end
            look("the Americans come")
        end
        local n, card = FOES + (b.foes or 0), nil
        if b.who then
            card = { type = "counter", map = 60, level = b.who.level, us = 12 + 2 * b.who.level, forced = b.who }
            card.us = card.us - G.war.fewer(card)
            n = card.us
        end
        for i = 1, n do
            spawnAxisTroops(1750 + randNbr(100), 360 + (i - (n + 1) / 2) * 640 / n, "")
            local d = player.deployedTroops[#player.deployedTroops]
            G.war.harden(d, card and G.war.LEVELS[card.level] or level)
            if card then G.war.dress(card, d) end
            d.targetx = 1350
            foes[i] = d
        end
        local mission
        player.gsUnit, player.gsCampaign = b.unit, b.unit and "german" or nil -- (the other rows are fought in the game's own campaign: until 2026-12-26 nobody had noticed)
        if type(player.gsWar) == "table" then player.gsWar.mission = nil end
        if b.unit then
            for _, t in ipairs(player.deployedTroops) do t.gsWarMan = true end -- (nobody is made one of the unit's: they stay what they are)
            mission = { type = "breakout", level = env("LEVEL", 3), us = FOES, map = 60, clock = 0, waves = 0, inside = 0, shermans = 9, done = false }
            player.gsWar = { day = 1, front = 60, offers = {}, mission = mission, doctrine = { earned = 40, has = {} } }
            player.missionTime = 0
            G.doctrine.start(mission)
            if os.getenv("LOOK") then say(("the war: %s, unit %s, mission %s, knows %s, gameType %s, side %s"):format(tostring(G.war.on()), G.war.unitOf().id, tostring(G.war.mission() ~= nil), tostring(b.knows), tostring(player.gameType), tostring(player.gsCampaign))) end
        end
        if b.call and b.lead == 0 then
            player.skill[1] = { id = b.call, name = "x", rarity = 1, timer = 0, use = 0 }
            _G["performPlayerSkill" .. b.call](1)
        end
        for tick = 1, 60 * 20 do
            love.update(1 / 20)
            if mission and G.doctrine.ACTS[b.knows or ""] and tick == 12 * 20 then G.doctrine.ACTS[b.knows](G.doctrine.standing(), mission) end
            if b.at and tick == b.at * 20 then
                for _, t in ipairs(mine) do
                    if t.dead == 0 and t.health > 10 then
                        if b.act then give(t, b.act, b.seconds) end
                        if b.heal then t.health = math.min(t.maxHealth, t.health + b.heal) end
                        if b.rise then t.pinned, t.stateTimer = 0, 0 end
                    end
                end
            end
            if player.gameState ~= 0 then break end
        end
        look("the end")
        local down, killed, lost = 0, 0, 0
        for _, t in ipairs(mine) do
            if t.health <= 10 or t.dead ~= 0 then down = down + 1 end
            lost = lost + (t.maxHealth - math.max(0, t.health)) / t.maxHealth
        end
        for _, t in ipairs(foes) do if t.health <= 10 or t.dead ~= 0 then killed = killed + 1 end end
        return down, killed, lost
    end

    if os.getenv("PINS") then -- is a man of the SS still hard to pin a second after he was made? (buffUpdate sets pinResist anew from the buffs)
        for _, id in ipairs({ "ss", "brand" }) do
            local d = man(1, 1000, 300, true, 30)
            G.applyGroup(d, G.war.UNIT[id].change)
            local first = d.pinResist
            buffUpdate()
            say(("%s: pin resist %s when he is made, %s a second later"):format(id, tostring(first), tostring(d.pinResist)))
        end
        os.exit(0)
    end

    fight({ "warm up", friends = 0 }) -- (the first fight of a run stands still: until 2026-12-26 it counted, one in 60 to 80)
    -- PART=2/5: the second fifth of the list (to run them side by side)
    local want, part, parts = os.getenv("WHAT"), (os.getenv("PART") or "1/1"):match("(%d+)/(%d+)")
    for i, b in ipairs(BONUS) do
        if (not want or b[1]:find(want, 1, true)) and i >= env("FROM", 1) and i % tonumber(parts) == tonumber(part) % tonumber(parts) then
            love.math.setRandomSeed(seed) math.randomseed(seed)
            local down, killed, lost, wiped, square = 0, 0, 0, 0, 0
            for _ = 1, N do
                local d, k, l = fight(b[2])
                down, killed, lost, square = down + d, killed + k, lost + l, square + d * d
                if d == 6 then wiped = wiped + 1 end
            end
            local mean = down / N
            local err = math.sqrt(math.max(0, square / N - mean * mean) / N)
            say(("%-30s you lose %.2f of 6 (+-%.2f) | %3d%% of their health | squad wiped out %3d%% | they lose %4.1f"):format(b[1], mean, err,
                lost / N / 6 * 100, wiped / N * 100, killed / N))
            io.stdout:flush()
        end
    end
    os.exit(0)
end
