-- Fights in the real campaign code, headless: MEN of yours, FRIENDS computer soldiers, FOES enemies with
-- SKILL and HP, SPECS=mixed|double, XP of your men; N fights of SECS game seconds. Prints averages.
local WORKSPACE = "D:/URB Game Systems/Mud and Blood"
local BASE = WORKSPACE .. "/GitHub/published/german-side/"
local function env(n, d) return tonumber(os.getenv(n)) or d end

function love.errorhandler(m) io.write("ERROR " .. tostring(m) .. "\n" .. debug.traceback() .. "\n") io.flush() os.exit(1) end

function love.load()
    local H = assert(loadfile(WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua"))()
    local say = H.print
    H.VANILLA = WORKSPACE .. "/game-versions/current"
    local seed = env("SEED", 5)
    love.math.setRandomSeed(seed) math.randomseed(seed)
    H.install()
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

    local MEN, FRIENDS, FOES = env("MEN", 6), env("FRIENDS", 0), env("FOES", 8)
    local SKILL, HP, XP = env("SKILL", 30), env("HP", 100), env("XP", 0)
    local N, SECS = env("N", 12), env("SECS", 60)
    local mixed = { "rifle", "light", "medic", "officer", "scout", "engy", "comms", "sapper" }
    local sum = { shots = 0, hits = 0, down = 0, foes = 0, friends = 0, wipe = 0, creep = 0 }
    local ownSkill = 0
    local keep = {}
    for i = 1, 6 do keep[i] = player.deployedTroops[i] end
    local function copy(t, d)
        if type(t) ~= "table" or d > 4 then return t end
        local c = {} for k, v in pairs(t) do c[k] = copy(v, d + 1) end return c
    end
    local base = copy(keep[1], 1)
    for _ = 1, N do
        for _, l in ipairs({ "deployedTroops", "deployedVehicles", "forest", "rocks", "placeables", "groundType", "mineField", "buildings",
            "losBlockers", "lootables", "particles", "topParticles", "explosions", "fire", "delayedAction", "neutrals", "trench", "road" }) do
            if type(player[l]) == "table" then player[l] = {} end
        end
        player.gameState, player.landed, pause = 0, 1, 0
        player.winStreak, player.tension = 0, 30
        for _, k in ipairs({ "bcModAssault", "bcModMinimumXp", "diff" }) do player[k] = 0 end
        local mine, friends, foes = {}, {}, {}
        for i = 1, MEN do
            local t = copy(base, 1)
            t.id, t.x, t.y = 1000 + i, 1000, 360 + (i - (MEN + 1) / 2) * 60
            t.targetx, t.targety, t.health, t.maxHealth, t.dead, t.morale = t.x, t.y, 100, 100, 0, 100
            t.spec = os.getenv("SPECS") == "double" and (i % 2 == 0 and "rifle" or "light") or mixed[i]
            if os.getenv("SPECS") == "pair" and i == 2 then t.spec = "rifle" end
            t.xp, t.level, t.skill = XP, XP > 0 and 5 or 1, env("OWN", 20)
            weaponCreator(t.weapon, "g43")
            t.shotsRecieved = 0
            player.deployedTroops[#player.deployedTroops + 1] = t
            mine[i] = t
        end
        for i = 1, FRIENDS do
            local t = copy(base, 1)
            t.id, t.x, t.y, t.playerControlled, t.npc = 2000 + i, 1060, 330 + (i - (FRIENDS + 1) / 2) * 60, 0, 1
            t.targetx, t.targety, t.health, t.maxHealth, t.dead, t.morale = t.x, t.y, 100, 100, 0, 100
            t.spec, t.xp, t.level, t.skill = "", 0, 1, env("FSKILL", 12)
            weaponCreator(t.weapon, "k98")
            player.deployedTroops[#player.deployedTroops + 1] = t
            friends[i] = t
        end
        sum.creep = sum.creep + skillCreep() + combatCreep()
        for i = 1, FOES do
            spawnAxisTroops(1750 + randNbr(100), 360 + (i - (FOES + 1) / 2) * 640 / math.max(FOES, 6), "")
            local d = player.deployedTroops[#player.deployedTroops]
            d.skill, d.health, d.maxHealth = SKILL, HP + (d.health - 50), HP + (d.maxHealth - 50)
            d.targetx = 1350
            foes[i] = d
        end
        for _, t in ipairs(mine) do t.hp0 = t.health end
        local hits, last = 0, {}
        for _ = 1, SECS * 20 do
            love.update(1 / 20)
            for _, t in ipairs(mine) do
                if t.health < (last[t] or 100) - 1 then hits = hits + 1 end
                last[t] = t.health
            end
            if player.gameState ~= 0 then break end
        end
        local down, fd, ff = 0, 0, 0
        for _, t in ipairs(mine) do sum.shots = sum.shots + (t.shotsRecieved or 0) if t.health <= 10 or t.dead ~= 0 then down = down + 1 end end
        for _, t in ipairs(foes) do if t.health <= 10 or t.dead ~= 0 then fd = fd + 1 end end
        for _, t in ipairs(friends) do if t.health <= 10 or t.dead ~= 0 then ff = ff + 1 end end
        sum.hits, sum.down, sum.foes, sum.friends = sum.hits + hits, sum.down + down, sum.foes + fd, sum.friends + ff
        if down == MEN then sum.wipe = sum.wipe + 1 end
    end
    say(string.format("%-26s men %d friends %2d foes %2d (skill %d hp %d) | creep %4.1f | shots at you %5.1f hits %4.1f | down %3.1f of %d | friends down %3.1f | foes down %4.1f | wiped %d of %d",
        os.getenv("NAME") or "", MEN, FRIENDS, FOES, SKILL, HP, sum.creep / N, sum.shots / N, sum.hits / N, sum.down / N, MEN, sum.friends / N, sum.foes / N, sum.wipe, N))
    love.event.quit()
end
