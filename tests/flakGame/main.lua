-- germanSide: your Flak against American planes in the REAL game, headless (the vcBot's headless game
-- from mnb-tools: no window, no sound, the vanilla Lua from game-versions/current).   lovec tests/flakGame
-- Every kind of plane attack, with no Flak, with one, two and three guns, with a gun that can't fire:
-- what still hits the ground, whether the plane still comes over, how often it is driven off.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/flakGame$", "")
local HEADLESS = os.getenv("MNB_HEADLESS") or (WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua")
if not io.open(HEADLESS, "rb") then HEADLESS = HERE .. "/../../../../workspace/mnb-tools/tools/vcBot/headless.lua" end

function love.load()
    local ok = true
    local H = assert(loadfile(HEADLESS), "no headless game at " .. HEADLESS)()
    local print = H.print
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    love.math.setRandomSeed(5)
    math.randomseed(5)
    H.install()
    H.loadGame()
    menu_classicButton()
    mnb2SubDeploy1Button()
    assert(player.gameState == 0 and player.gameType == 1, "Classic did not start")

    local active = true
    germanSide = { active = function() return active end, spendTP = function(n) player.tp = player.tp - n end }
    for _, f in ipairs({ "script_vehicles.lua", "script_crowd.lua", "script_flak.lua" }) do assert(loadfile(BASE .. f))() end
    local G = germanSide
    -- (to try numbers: FLAK="swing=5 pause=0.4", and a gun's own: GUNS="bofor.reach=4000 bofor.worth=1.5")
    for k, v in (os.getenv("FLAK") or ""):gmatch("(%w+)=([%d.]+)") do G.FLAK[k] = tonumber(v) end
    for gun, k, v in (os.getenv("GUNS") or ""):gmatch("(%w+)%.(%w+)=([%d.]+)") do G.FLAK.guns[gun][k] = tonumber(v) end

    -- what lands, what flies, what is shouted (the blasts themselves are not under test)
    local blasts, planes, shouts = 0, 0, 0
    local realExplosion = createExplosion
    function createExplosion(tag, ...) blasts = blasts + 1 end
    for _, name in ipairs({ "spawnAxisPlane", "spawnStukaPlane", "spawnME262Plane" }) do
        local real = _G[name]
        _G[name] = function(...) planes = planes + 1 return real(...) end
    end
    local realFloaty = floatyText
    function floatyText(d, text, ...) if text == "Sie drehen ab!" then shouts = shouts + 1 end return realFloaty(d, text, ...) end

    local function clear()
        player.delayedAction, player.planes, player.topParticles, player.particles = {}, {}, {}, {}
        for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
        player.deployTimer, player.counterIntelTimer, player.airSuperiority = 0, 0, 0
        blasts, planes, shouts = 0, 0, 0
    end
    local function guns(n, at)
        player.deployedVehicles = {}
        for i = 1, n do createMNB2Bofor((at or 600) + i * 40, 200 + i * 80) end
        return player.deployedVehicles
    end
    local function run(seconds, step)
        for _ = 1, math.floor(seconds / (step or 0.05)) do
            delayUpdate(step or 0.05)
            planeUpdate(step or 0.05)
            G.updateFlak(step or 0.05)
        end
    end

    local ATTACKS = {
        { "strafing run", function() G.strafeRun(700, 300) end, 10 },
        { "rocket run", function() G.rocketRun(700, 300) end, 24 },
        { "me262Strike", function() me262Strike(700, 300) end, 45 },
        { "axisStrafe", function() axisStrafe(700) end, 9 },
        { "stukaStrafe", function() stukaStrafe(700) end, 9 },
    }

    -- 1. no Flak: as the game has it
    for _, a in ipairs(ATTACKS) do
        clear() guns(0)
        a[2]() run(a[3])
        print(string.format("%-13s no Flak: %2d blasts, %d plane", a[1], blasts, planes))
        check(blasts >= 4 and planes == 1 and shouts == 0, a[1] .. " hits as ever")
        a.blasts = blasts
    end

    -- 2. driven off for sure: the plane comes, nothing lands; and a miss: everything lands
    local real = G.FLAK.perDamage
    for _, a in ipairs(ATTACKS) do
        G.FLAK.perDamage = 100
        clear() guns(1)
        a[2]() run(a[3])
        check(blasts == 0, a[1] .. " driven off: " .. blasts .. " blasts")
        check(planes == 1, a[1] .. ": the plane still flies over: " .. planes)
        check(shouts == 1, a[1] .. ": the crew says so once: " .. shouts)
        check(#player.delayedAction == 0, a[1] .. ": nothing left in the queue: " .. #player.delayedAction)
        G.FLAK.perDamage = 0
        clear() guns(1)
        a[2]() run(a[3])
        check(blasts >= 4 and planes == 1 and shouts == 0, a[1] .. " gets through: " .. blasts .. " blasts")
    end
    G.FLAK.perDamage = 100

    -- 3. who can't fire
    local function through(what, set)
        clear()
        local v = guns(1)[1]
        set(v)
        G.strafeRun(700, 300) run(10)
        check(blasts > 0, what .. " doesn't drive it off")
    end
    through("a Flak without its gunner", function(v) v.gunner = 0 end)
    through("a wreck", function(v) v.dead, v.health = 1, 0 end)
    through("a Flak out of reach", function(v) v.x = 700 - 6500 end)
    through("an American gun", function(v) v.faction = "axis" end)
    through("a Pak", function(v) v.tag = "m5" end)
    through("a Flak that turns too slowly, facing the wrong way", function(v) v.turretCurrentAngle, v.turretSpeed = math.rad(90), 0.02 end)
    -- (a plane comes before the men on the ground: the game's pause after each burst at them, up to 20 s, doesn't count)
    for what, set in pairs({ ["pausing after a burst at infantry"] = function(v) v.coaxCoolDown = 15 end,
        ["in the middle of one"] = function(v) v.coaxBurst, v.turretCurrentAngle = 3, math.rad(180) end,
        ["with its belt empty"] = function(v) v.coaxCurrentAmmo = 0 end }) do
        clear()
        set(guns(1)[1])
        G.strafeRun(700, 300) run(10)
        check(blasts == 0, "a Flak " .. what .. " fires at the plane all the same")
    end
    clear() guns(1)
    G.strafeRun(700, 300) run(2.4)
    player.deployedVehicles = {}
    run(7.6)
    check(blasts > 0, "a Flak lost before the plane is there is no help")
    clear() guns(0)
    G.strafeRun(700, 300) run(2.4)
    guns(1) run(7.6)
    check(blasts == 0, "one placed before it is there is")
    clear()
    guns(1)[1].tag = "flakPanzer"
    G.strafeRun(700, 300) run(10)
    check(blasts == 0, "the Flakpanzer does it too")

    -- 4. two attacks at once are two attacks; other things in the queue are left alone
    clear() guns(1)
    G.strafeRun(700, 300)
    player.delayedAction[#player.delayedAction + 1] = { action = "createExplosion", timer = 6, arg1 = "x", arg2 = 1, arg3 = 1, arg4 = 0, arg5 = 0 }
    run(10)
    check(blasts == 1, "only the plane's own shots are held: " .. blasts)

    -- 5. the gun turns after the plane and fires, at its own speed and its own rate
    local function battery(flaks, panzers)
        guns(flaks)
        for _ = 1, panzers do
            local p = G.spawnOwnMachine("flakPanzer")
            p.x, p.y = 600, 500
        end
        for _, v in ipairs(player.deployedVehicles) do v.turretCurrentAngle = math.rad(270) end -- (east, as they stand in a battle)
        return player.deployedVehicles
    end
    local function volley(vehicles) -- one attack, frame by frame: the shells each gun fired before the plane
        clear()
        local fired = {}
        for i, v in ipairs(vehicles) do fired[i], v.turretCurrentAngle = 0, math.rad(270) end
        local real = addParticle
        function addParticle(p, kind, x, y, ...) -- (each shell throws one case out, at its gun)
            if kind == "bigShell" then for i, v in ipairs(vehicles) do if v.x == x and v.y == y then fired[i] = fired[i] + 1 end end end
            return real(p, kind, x, y, ...)
        end
        axisStrafe(700)
        local function step(n) for _ = 1, n do planeUpdate(1 / 60) G.updateFlak(1 / 60) end end
        step(math.floor((G.FLAK.lead - G.FLAK.open) * 60) - 6)
        check(fired[1] == 0, "they hold their fire till FLAK.open")
        step(math.floor(G.FLAK.open * 60) + 6)
        local before = { fired[1], fired[2] }
        step(75)
        check(fired[2] - (before[2] or 0) < 12, "and stop when it is past: " .. fired[2] - (before[2] or 0))
        addParticle = real
        return shouts > 0, before
    end
    G.FLAK.perDamage = 0
    local both = battery(1, 1)
    local _, shells = volley(both)
    print(string.format("before the plane fires: Flak 38 %d shells, Flakpanzer %d", shells[1], shells[2]))
    check(shells[1] >= 4 and shells[1] <= 7 and shells[2] >= 35 and shells[2] <= 55, "each at its own rate of fire")
    check(math.abs(both[1].turretCurrentAngle - math.rad(270)) > 0.2, "its barrel follows the plane")
    check(#player.topParticles > 25 and #player.planes > 20, "muzzle flashes " .. #player.topParticles .. ", bursts " .. #player.planes)
    local tracers = 0
    for _, p in ipairs(player.topParticles) do if p.typez == "tracerAA" then tracers = tracers + 1 end end
    check(tracers == 0, "no tracers from the muzzle")
    -- where they burst: with the plane over the field, on it or close behind
    clear()
    for _, v in ipairs(both) do v.turretCurrentAngle, v.coaxCurrentAmmo = math.rad(270), 200 end
    axisStrafe(700)
    local near, far, seen = 0, 0, {}
    for _ = 1, math.floor((G.FLAK.lead + 1) * 60) do
        planeUpdate(1 / 60) G.updateFlak(1 / 60)
        local plane = player.planes[1]
        local px = plane and plane.x + G.FLAK.centre[1]
        for _, p in ipairs(player.planes) do
            if p.typez == "blackSmoke" and not seen[p] then
                seen[p] = true
                if px and px < 1300 and px > 0 then
                    if p.x - px > -110 and p.x - px < 500 then near = near + 1 else far = far + 1 end
                end
            end
        end
    end
    print(string.format("over the field: %d bursts on the plane or close behind, %d elsewhere", near, far))
    check(near >= 3 and far <= near / 2, "the bursts follow the plane") -- (it is over the field for 0.4 s)
    for _ = 1, 150 do planeUpdate(1 / 60) end
    check(#player.planes == 0, "and all of it is gone 2 s later: " .. #player.planes)

    -- 6. where it stands and where it looks, by the real numbers: a strafing run at men at (2000, 360).
    -- "stopped": not a shot fired; "spared": the share of its 24 hits that never land
    G.FLAK.perDamage = real
    local EAST, SOUTH, WEST = 270, 0, 90
    local PLACES = {
        { "ahead of the men, looking east", 800, 0, EAST },
        { "ahead, but looking west", 800, 0, WEST },
        { "ahead, a little to the side", 800, 250, EAST },
        { "with the men, looking east", 0, 0, EAST },
        { "with the men, at the map's edge", 0, 300, EAST },
        { "with the men, looking west", 0, 0, WEST },
        { "behind the men, looking east", -600, 0, EAST },
        { "far behind", -1200, 0, EAST },
    }
    local MAKE = {
        bofor = function() createMNB2Bofor(0, 0) end, m2hb = function() createMNB2Fifty(0, 0) end,
        flakPanzer = function() G.spawnOwnMachine("flakPanzer") end,
        drilling = function() -- (the game's upgrade to the quad mount, urb_engine.lua ~954)
            spawnHalfTrack()
            local v = player.deployedVehicles[#player.deployedVehicles]
            secondaryFlush(v)
            v.turret, v.module, v.secondTurret, v.secondTurretGunner, v.secondTurretMaxBurst = 0, 0, 1, 1, 20
            v.secondTurretMaxBurstTimer, v.secondTurretSpeed, v.secondTurretTgt = 0.06, 0.1, 0
        end,
    }
    local function measure(tags, place, tries, rocket)
        local stopped, spared = 0, 0
        local all = rocket and G.ROCKETS.shots or 24
        for _ = 1, tries do
            clear()
            player.deployedVehicles = {}
            for i, tag in ipairs(tags) do
                MAKE[tag]()
                local v = player.deployedVehicles[i]
                v.x, v.y, v.coaxCurrentAmmo = 2000 + place[2], 360 + place[3] + (i - 1) * 60, 200
                v[tag == "drilling" and "secondTurretCurrentRotation" or "turretCurrentAngle"] = math.rad(place[4])
            end
            local early = 2.5 -- (nothing to see before the guns hear it)
            if rocket then
                G.rocketRun(2000, 360)
                early = 1e9
                for _, a in ipairs(player.delayedAction) do if a.action == "gsFlakMeets" then early = a.timer - 0.1 end end
            else G.strafeRun(2000, 360) end
            for _, a in ipairs(player.delayedAction) do a.timer = a.timer - early end
            for _ = 1, rocket and 460 or 330 do delayUpdate(1 / 60) planeUpdate(1 / 60) G.updateFlak(1 / 60) end
            if blasts == 0 then stopped = stopped + 1 end
            spared = spared + 1 - math.min(all, blasts) / all
        end
        return 100 * stopped / tries, 100 * spared / tries
    end
    -- the rocket plane is faster and fires from further off, so the guns have less of it: TABLE=1 measures only this, both kinds of
    -- attack, share stopped before the first shot, by where the gun stands
    if os.getenv("TABLE") then
        for _, tags in ipairs({ { "bofor" }, { "bofor", "bofor" }, { "flakPanzer" }, { "drilling" }, { "m2hb" } }) do
            local line = {}
            for _, rocket in ipairs({ false, true }) do
                for _, at in ipairs({ { "far behind", -1200 }, { "behind", -600 }, { "beside", 0 }, { "ahead", 800 } }) do
                    local stopped = measure(tags, { at[1], at[2], 0, EAST }, tonumber(os.getenv("TRIES")) or 150, rocket)
                    line[#line + 1] = ("%s %.0f%%"):format(at[1], stopped)
                end
                line[#line + 1] = rocket and "" or "| rockets:"
            end
            print(("%-14s strafes: %s"):format(table.concat(tags, " + "), table.concat(line, ", ")))
        end
        love.event.quit(0)
        return
    end
    local got = {}
    for _, tags in ipairs({ { "bofor" }, { "flakPanzer" }, { "m2hb" }, { "drilling" }, { "m2hb", "m2hb", "m2hb" } }) do
        local name = table.concat(tags, " + ")
        got[name] = {}
        for i, place in ipairs(PLACES) do
            local stopped, spared = measure(tags, place, tonumber(os.getenv("TRIES")) or 120)
            got[name][i] = spared
            if i >= 7 then got[name].stopped = (got[name].stopped or 0) + stopped / 2 end -- (behind and far behind)
            print(string.format("%-18s %-34s stopped %3.0f%%, spared %3.0f%% of the hits", name, place[1], stopped, spared))
        end
        -- (behind and far behind the men against with and ahead of them)
        got[name].back, got[name].front = (got[name][7] + got[name][8]) / 2, (got[name][1] + got[name][4]) / 2
        got[name].mean = (got[name].back + got[name].front) / 2
        check(got[name].front - got[name].back < 18, name .. ": behind the men is about as good a place as ahead of them")
    end
    check(got.bofor.stopped > 43 and got.bofor.stopped < 70, "a Flak 38 behind the men stops more than half: " .. math.floor(got.bofor.stopped))
    check(got.m2hb.mean > 8 and got.m2hb.mean < 30, "a ZB 60 helps, no more")
    check(got["m2hb + m2hb + m2hb"].mean < got.bofor.mean + 12, "three of them (9 TP) are no better than a Flak 38")
    check(got.drilling.mean > 40 and got.drilling[2] < 8, "a Drilling is good looking east, and no use looking west")
    check(got.flakPanzer[2] < got.flakPanzer[1] - 12 and got.flakPanzer.mean > 55, "a Flakpanzer looking away comes round late")
    check(got.bofor[1] - got.bofor[2] < 20 and got.bofor[2] > 30, "the Flak 38 comes round in time")
    check(got.flakPanzer.mean > got.bofor.mean + 3, "the Flakpanzer is the better one, pointed right")

    -- after a plane the turret comes back to where the hull points, in the game's own update; west if parked so
    for _, hull in ipairs({ EAST, WEST }) do
        clear()
        player.deployedVehicles = {}
        local p = G.spawnOwnMachine("flakPanzer")
        p.x, p.y, p.targetx, p.targety, p.speed = 600, 360, 600, 360, 0
        p.rotation, p.intendedRotation, p.turretCurrentAngle, p.turretTargetAngle = math.rad(hull), math.rad(hull), math.rad(180), math.rad(180)
        for _ = 1, 160 do
            player.deployTimer = 0
            for i = #player.deployedTroops, 1, -1 do if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end end
            love.update(0.05)
        end
        local off = math.abs((p.turretCurrentAngle - math.rad(hull) + math.pi) % (2 * math.pi) - math.pi)
        check(off < 0.1, "8 s later its turret looks along the hull (" .. hull .. "): off by " .. math.floor(math.deg(off)))
    end

    -- the plain halftrack (its MG) and the one with the PaK are no Flak
    clear()
    player.deployedVehicles = {}
    MAKE.drilling()
    local track = player.deployedVehicles[1]
    track.x, track.y = 700, 360
    check(#G.flakGuns(700) == 1, "the 251 with the Drilling is one")
    for _, mount in ipairs({ 0, 2 }) do
        track.secondTurret = mount
        check(#G.flakGuns(700) == 0, "not with mount " .. mount)
    end

    -- 7. off on the U.S. side
    active = false
    clear() guns(3)
    axisStrafe(700) run(6)
    check(blasts > 4, "the U.S. side's Bofors don't")
    active = true

    -- 8. a real battle with it
    createExplosion = realExplosion
    clear() guns(2)
    local okRun, err = pcall(function()
        for i = 1, 900 do
            if i % 150 == 1 then G.strafeRun(700, 300) end
            if i % 200 == 50 then G.rocketRun(700, 300) end
            love.update(0.1)
        end
    end)
    check(okRun, "90 s of battle under attack: " .. tostring(err))

    print(ok and "flakGame: all checks pass" or "flakGame: FAILED")
    love.event.quit(ok and 0 or 1)
end
