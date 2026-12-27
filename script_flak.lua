-- =========================================================
-- GERMAN SIDE: FLAK AGAINST PLANES (owner, 2026-12-25: "being able to counter airstrafes using the
-- flaks, that's honestly awesome"; plans/us-side.md step 5, built first)
-- In the game no gun shoots at a plane, on either side. Here your crewed Flak 38 (the game's Bofors)
-- and Flakpanzer do, by themselves, when an American plane flies within their reach. Once they drive it
-- off it holds its fire: it still flies over, but nothing it had yet to fire hits the ground.
-- There is no roll for a plane, only for each shell, so what a gun is and where it stands decides
-- (owner, same day: "take into account rate of fire and stats of the vehicle"; "the flak actually needs
-- to look towards the plane to start firing"; "the efficiency should matter on the positioning of the
-- vehicle and the turn rate"):
--   * it hears the plane FLAK.lead s before that fires, and turns to it at its own speed (turretSpeed x
--     FLAK.swing): a Flak 38 about 170 degrees a second, a Flakpanzer 65. It opens fire only once it
--     points at the plane (FLAK.aimed), and a shell fired while it lags behind can't hit;
--   * every gun within its reach of the place under attack (FLAK.guns: 6000 px, the ZB 60 5000) opens up FLAK.open s before the plane's
--     first shot. So Flak stands behind the men, where it belongs (owner, 2026-12-26: "have you ever seen flak in the front lines
--     to take down planes?"), and is heard and seen before the plane is there ("it fired way too late"). It needs no line of
--     sight. Until then a gun fired once the plane was 2400 px from itself, which was any good only well ahead of the men;
--   * a plane comes first: whatever a gun is doing to the men on the ground, it drops (ready() says what went wrong there);
--   * its own rate of fire and bursts (coaxMaxBurstTimer, coaxMaxBurst), and shells kept for planes: these cost it no ammunition;
--   * a shell's chance: FLAK.perDamage % per 100 of its damage when the attack is close by, FLAK.farShare of it at the end
--     of its reach; the Flak 38's twice that (FLAK.guns).
-- Measured (TABLE=1 lovec tests/flakGame), strafes and rocket runs stopped before their first shot, from 1200 px behind the men to 800
-- ahead: Flak 38 nearly 6 in 10, two of them 8, Flakpanzer 7, the 251's Drilling 6, the ZB 60 2. A Flakpanzer looking west comes round
-- late and does less, a Drilling not at all (65 and 25 degrees a second). With nothing to shoot at a gun looks where its hull points
-- (G.restFlak), so the player decides by how it is parked.
-- Nothing new is drawn (owner: no sprite of its own): the guns' own muzzle flash, cases and sound, and
-- the game's smoke and blast pictures, as big as the shell, bursting on and behind the plane (owner: "on
-- the plane instead of being on the edge of the screen ... the flak would try and trail the thing").
-- For that the plane is really there from the first shell on, far out in the east, and flies in at its
-- own speed over its target (owner: "keep its speed ... it spawns a little bit behind"); a strafe's
-- hits keep under it. No tracer from the muzzle (owner: "really awkward"; the
-- game draws none there either).
-- Which attacks: the crowd's strafing and rocket runs (script_crowd.lua) and the game's own
-- (axisStrafe, stukaStrafe, me262Strike: directives, blue and yellow smoke, the red flare). Not the
-- V-1s, the paratroopers' planes or the leaflets.
-- Host only in co-op (the queue runs there); teammates see the shots like any others.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.FLAK = {
    -- worth: x its shell's chance (the Flak 38's bursts 50 px wide on the ground, the Flakpanzer's 10; the ZB 60's
    -- halved, or three of them for a Flak 38's price would stop more: owner agreed; the Drilling's three barrels
    -- at once). reach: px, against planes only. muzzle: where its flash sits. still: it can't drive, and rests looking east.
    guns = {
        bofor = { worth = 2, reach = 6000, sound = "AASound", muzzle = { -100, 15 }, still = true },   -- Flak 38
        m2hb = { worth = 0.4, reach = 5000, sound = "fifty", muzzle = { -80, 15 }, still = true },     -- ZB 60
        flakPanzer = { worth = 1, reach = 6000, sound = "flakPanzerFireSound", muzzle = { -80, 10, 20 } },
        -- the 251's mount (its second turret has fields and a speed of its own; the game gives it no damage)
        drilling = { worth = 1.1, reach = 6000, sound = "AASound", muzzle = { -70, 0, 15, 30 }, mount = true, damage = 100 },
    },
    perDamage = 2.7, -- % a shell, per 100 of its damage, at a plane that attacks up to `close` px from the gun
    close = 1500, farShare = 0.6, -- and this share of it at the end of its reach
    lead = 3.5,      -- s before the plane fires: they hear it and turn
    open = 2,        -- s before it fires: they open up. You hear and see them before the plane is there (it crosses the screen in 0.4 s)
    after = 0.4,     -- s after its first shot: they stop, it is past
    trail = 1,       -- s after it: they stop looking after it and go back to the men on the ground
    pause = 0.2,     -- s between two bursts
    swing = 4,       -- x their turret's own speed on men
    aimed = 0.3,     -- radians off the plane at most, to open fire and to hit
    chase = 0.9,     -- once firing they go on after it till they lag this far behind (those shells can't hit)
    idle = 2,        -- s without a target till the turret turns back (G.restFlak)
    centre = { 210, 250 }, -- the plane's middle in its picture, all three
    behind = 60,     -- px the bursts trail its middle
}

local function on()
    -- (in a German war only with the Luftwaffe's FLAK UMBRELLA: script_doctrineLuft.lua)
    if not (G.active and G.active() and type(player) == "table" and type(player.deployedVehicles) == "table" and (player.gameType == 1 and player.mnb2SubGame ~= 8
        or player.gameType == 0 and player.gameState == 0 and G.war and G.war.knows and G.war.knows("FLAK UMBRELLA"))) then return false end
    local coop = rawget(_G, "mnbCoop")
    return not (type(coop) == "table" and type(coop.battle) == "table" and coop.battle.viewing)
end

-- which of FLAK.guns a vehicle is, or nil
function G.flakGun(v)
    if v.tag == "halfTrack" then return v.secondTurret == 1 and G.FLAK.guns.drilling or nil end
    return G.FLAK.guns[v.tag]
end

-- a field of its turret: the vehicle's own, or for the 251's mount its second turret's
local MOUNT = { gunner = "secondTurretGunner", turretCurrentAngle = "secondTurretCurrentRotation",
    turretTargetAngle = "secondTurretIntendedRotation", coaxMaxBurst = "secondTurretMaxBurst",
    coaxMaxBurstTimer = "secondTurretMaxBurstTimer" }
local function field(v, name) return G.flakGun(v).mount and MOUNT[name] or name end
local function get(v, name) return tonumber(v[field(v, name)]) end
local function set(v, name, value) v[field(v, name)] = value end

-- radians a second (a second turret's speed is in 60ths of a degree a frame: ai.lua ~3784)
function G.flakTurn(v)
    if G.flakGun(v).mount then return math.rad((tonumber(v.secondTurretSpeed) or 0.1) * 60) * G.FLAK.swing end
    return (tonumber(v.turretSpeed) or 0.5) * G.FLAK.swing
end

-- It has a gunner who can fire. Not asked: coaxCoolDown. It looks like reloading and is mostly the game's pause of up to 10 or 20 s
-- after EVERY burst at infantry (urb_engine.lua ~21691), so with Americans in front of it a Flak was never ready for a plane (until
-- 2026-12-26; the owner saw it: in his battle a Flakpanzer fired at none of 11 planes). The crew keeps shells for planes, too.
local function ready(v)
    return G.flakGun(v) and (v.dead or 0) == 0 and (tonumber(v.health) or 0) > 0 and (get(v, "gunner") or 0) > 0
        and (tonumber(v.stunned) or 0) <= 0
end

function G.flakReach(v) return G.flakGun(v).reach end

-- your Flak that covers x, where a plane attacks
function G.flakGuns(x)
    local list = {}
    for _, v in ipairs(player.deployedVehicles) do
        if v.faction == "allied" and ready(v) and type(v.x) == "number" and math.abs(v.x - x) <= G.flakReach(v) then list[#list + 1] = v end
    end
    return list
end

-- the chance (%) of one of its shells at a plane that attacks this far off
function G.flakShell(v, far)
    local F, gun = G.FLAK, G.flakGun(v)
    local damage = (gun.damage or tonumber(v.coaxDamage) or 0) * (1 + (tonumber(v.damageBonus) or 0) / 100)
    local out = math.max(0, math.min(1, ((far or 0) - F.close) / math.max(1, G.flakReach(v) - F.close)))
    return F.perDamage * gun.worth * damage / 100 * (1 - out * (1 - F.farShare))
end

-- ---------------------------------------------------------------- the shooting
local volleys = {} -- { run, x, t, plane, guns = { { v, wait, burst } }, off }

local function add(list, kind, x, y, angle)
    local p = {}
    addParticle(p, kind, x, y, angle)
    list[#list + 1] = p
    return p
end

local function play(name, pitch, volume)
    local s = rawget(_G, name)
    if not (s and s.clone) then return end
    s = s:clone()
    if s.setPitch then s:setPitch(pitch) end
    if volume and s.setVolume then s:setVolume(volume) end
    s:play()
end

-- one shell: at the gun the game's own for it (ai.lua ~3843-3967), up there its burst: where the barrel
-- points, as far off as the plane at (tx, ty), so a gun that lags behind the plane hits behind it
local function fire(v, tx, ty)
    local gun = G.flakGun(v)
    play(gun.sound, (80 + randNbr(40)) / 100, gunScale and gunScale(v))
    if type(addParticle) ~= "function" then return end
    local a = get(v, "turretCurrentAngle") or 0
    local shell = add(player.particles, "bigShell", v.x, v.y, math.rad(randNbr(360)))
    shell.velocity = (tonumber(shell.velocity) or 0) + 50
    local flash = add(player.topParticles, "muzzleFlash", v.x, v.y, a)
    flash.yoffset, flash.xoffset = gun.muzzle[1], gun.muzzle[1 + randNbr(#gun.muzzle - 1)] -- (one of its barrels)

    -- The burst goes in the planes' own list, or the plane would hide it: the game draws that last, over all
    -- the smoke. (In co-op with the other smoke, under the plane: a teammate's window glides everything in
    -- that list from place to place.) The game keeps a plane's size only while it grows and moves
    -- (planeUpdate), so it does both, a hair.
    local sky = G.crowdScale and G.crowdScale() > 1 and player.topParticles or player.planes
    local size = math.min(1.2, math.sqrt((gun.damage or tonumber(v.coaxDamage) or 100) * gun.worth / 600)) -- (Flak 38: 1)
    local far = math.sqrt((tx - v.x) ^ 2 + (ty - v.y) ^ 2)
    local bx = v.x - math.sin(a) * far + G.FLAK.behind + randNbr(260) - 130
    local by = math.max(20, math.min(700, v.y + math.cos(a) * far + randNbr(320) - 160))
    local puff = add(sky, "blackSmoke", bx, by, math.rad(randNbr(360)))
    puff.scale, puff.alpha, puff.fade, puff.expand = 0.08 + 0.3 * size, 255, 2, 0.002
    puff.velocity, puff.spin, puff.lifeSpan = 0.01, 0, 2.1
    local blast = rawget(_G, "explosion_3") -- the game's own blast picture, for a moment
    local glow = add(sky, "muzzleFlash", bx, by, math.rad(randNbr(360)))
    glow.sprite, glow.scale, glow.lifeSpan, glow.alpha = "explosion_3", 0.12 + 0.4 * size, 0.08, 255
    glow.velocity, glow.expand = 0.01, 0.0001
    if type(blast) == "userdata" then glow.xoffset, glow.yoffset = blast:getWidth() / 2, blast:getHeight() / 2 end
    play("flakFar" .. randNbr(5), (90 + randNbr(20)) / 100, size)
end

local function planeAt(volley)
    local C = G.FLAK.centre
    return volley.plane.x + C[1], volley.plane.y + C[2]
end

-- the plane was driven off: what this attack had still to fire is held back (the queue's entries are
-- changed, never taken out, for the game may be walking through it)
local SHOTS = { createExplosion = true, spawnRocket = true, gsFlakStrike = true }
local STRIKES = { axisStrafe = "spawnAxisPlane", stukaStrafe = "spawnStukaPlane" }
local PLANES = { spawnAxisPlane = true, spawnStukaPlane = true, spawnME262Plane = true, gsStrafePlane = true }
function gsHeldFire() end
local function holdFire(run) -- (returns how many shots that spared)
    local n = 0
    for _, a in ipairs(player.delayedAction or {}) do
        if a.gsPlaneRun == run and SHOTS[a.action] then a.action, n = "gsHeldFire", n + 1 end
    end
    return n
end

-- The attack's plane, at once and far out, to be over the first of its shots as that is fired; the
-- queue's own is held back. A strafe's hits are timed again to keep under it. Nil if there is none.
-- It flies over y, its target's (nil: down the middle, as the game's do).
local function sendPlane(run, x, y)
    local F = G.FLAK
    local spawn, start, rockets
    for _, a in ipairs(player.delayedAction) do
        if a.gsPlaneRun == run then
            if SHOTS[a.action] and (not start or a.timer < start) then start = a.timer end
            rockets = rockets or a.action == "spawnRocket"
            spawn = spawn or PLANES[a.action] and a.action or a.action == "gsFlakStrike" and STRIKES[a.arg1]
            if a.action == "gsStrafePlane" then y = a.arg2 end -- (over its own two strips: script_crowd.lua)
        end
    end
    if not (spawn and start and type(_G[spawn]) == "function" and type(player.planes) == "table") then return nil end
    local over = x + (rockets and 900 or 600)
    local before = #player.planes
    _G[spawn](over)
    local plane = player.planes[#player.planes]
    if #player.planes == before then return nil end
    local speed = math.max(500, tonumber(plane.velocity) or 3050) -- (its own: owner, "keep its speed", only from further out)
    plane.x, plane.lifeSpan = over + speed * start - F.centre[1], start + 4000 / speed
    if tonumber(y) and y > 0 then plane.y = math.max(150, math.min(570, y)) - F.centre[2] end
    for _, a in ipairs(player.delayedAction) do
        if a.gsPlaneRun == run then
            if PLANES[a.action] then a.action = "gsHeldFire"
            elseif a.action == "createExplosion" and type(a.arg2) == "number" then
                a.timer = start + math.max(0, over - a.arg2) / speed
            elseif not SHOTS[a.action] and a.timer > start then a.timer = math.max(0.1, start - 1) end -- (the jet's sound)
        end
    end
    return plane
end

function G.updateFlak(dt)
    local F = G.FLAK
    for n = #volleys, 1, -1 do
        local volley = volleys[n]
        volley.t = volley.t + dt
        local tx, ty = planeAt(volley)
        for _, g in ipairs(volley.guns) do
            local v = g.v
            if ready(v) and volley.t < F.lead + F.trail then
                -- (the way the game reckons a turret's angle: 0 points down the screen)
                local want = math.atan2(v.y - ty, v.x - tx) + math.pi / 2
                local now = get(v, "turretCurrentAngle") or 0
                local turn = (want - now + math.pi) % (2 * math.pi) - math.pi
                local step = G.flakTurn(v) * dt
                set(v, "turretTargetAngle", want)
                set(v, "turretCurrentAngle", now + math.max(-step, math.min(step, turn)))
                if volley.t < F.lead + F.after then -- (the plane comes first: no burst at infantry meanwhile)
                    v.coaxBurst, v.coaxCoolDown = 0, math.max(tonumber(v.coaxCoolDown) or 0, 0.3)
                end
                g.wait = g.wait - dt
                local far = math.abs(v.x - volley.x)
                local lag = math.max(0, math.abs(turn) - step)
                if lag <= F.aimed then g.open = true elseif lag > F.chase then g.open = false end
                while g.wait <= 0 do
                    if not g.open or volley.t < F.lead - F.open or volley.t > F.lead + F.after then g.wait = 0 break end
                    fire(v, tx, ty)
                    if not volley.off and lag <= F.aimed and randNbr(1000) <= G.flakShell(v, far) * 10 then
                        volley.off = true
                        if holdFire(volley.run) > 0 and floatyText then floatyText(v, "Sie drehen ab!") end
                    end
                    g.burst = g.burst - 1
                    g.wait = g.wait + math.max(0.02, get(v, "coaxMaxBurstTimer") or 0.25)
                    if g.burst <= 0 then g.burst, g.wait = math.max(1, get(v, "coaxMaxBurst") or 1), F.pause end
                end
            end
        end
        if volley.t >= F.lead + 4 then table.remove(volleys, n) end
    end
end

-- ---------------------------------------------------------------- the attacks
-- An attack is a run of entries in the game's queue (player.delayedAction) with a number (gsPlaneRun,
-- in the save with them); FLAK.lead s before its first shot the guns open fire (gsFlakMeets).
local function later(action, timer, arg1, arg2, arg3, run)
    local list = player.delayedAction
    list[#list + 1] = { action = action, timer = timer, arg1 = arg1 or 0, arg2 = arg2 or 0, arg3 = arg3 or 0, arg4 = 0, arg5 = 0,
        gsPlaneRun = run }
end

local function newRun()
    player.gsPlaneRuns = (tonumber(player.gsPlaneRuns) or 0) + 1
    return player.gsPlaneRuns
end

function gsFlakMeets(run, x, y)
    if not (on() and type(x) == "number") then return end
    local guns = {}
    for _, v in ipairs(G.flakGuns(x)) do
        guns[#guns + 1] = { v = v, wait = randNbr(20) / 100, burst = math.max(1, get(v, "coaxMaxBurst") or 1) }
    end
    local plane = #guns > 0 and sendPlane(run, x, y)
    if plane then volleys[#volleys + 1] = { run = run, x = x, t = 0, plane = plane, guns = guns } end
end

-- one that queues its shots for later: send() queues them
function G.planeAttack(x, y, send)
    local list = player.delayedAction
    local first = type(list) == "table" and #list
    send()
    if not (first and on() and type(x) == "number") then return end
    local start
    for i = first + 1, #list do
        local a = list[i]
        if SHOTS[a.action] and (not start or a.timer < start) then start = a.timer end
    end
    if not start then return end
    local run = newRun()
    for i = first + 1, #list do list[i].gsPlaneRun = run end
    later("gsFlakMeets", math.max(0.05, start - G.FLAK.lead), run, x, y)
end

local strafeRun, rocketRun = G.strafeRun, G.rocketRun
if strafeRun then
    function G.strafeRun(x, y, kind)
        -- (your counter-intelligence sends the strike 2050 px on: script_crowd.lua)
        local at = x + ((tonumber(player.counterIntelTimer) or 0) > 0 and 2050 or 0)
        G.planeAttack(at, y, function() strafeRun(x, y, kind) end)
    end
end
if rocketRun then
    function G.rocketRun(x, y)
        G.planeAttack(x, y, function() rocketRun(x, y) end)
    end
end

local vanillaMe262Strike = me262Strike
function me262Strike(x, y, ...)
    if not on() then return vanillaMe262Strike(x, y, ...) end
    local more = { ... }
    G.planeAttack(x, y, function() vanillaMe262Strike(x, y, unpack(more)) end)
end

-- the game's two that fire at once: with Flak in reach they fire FLAK.lead s later, so it has its time
local function wait(name, x)
    if not (on() and type(x) == "number" and (tonumber(player.airSuperiority) or 0) <= 0 and #G.flakGuns(x) > 0) then
        return false
    end
    local run = newRun()
    later("gsFlakStrike", G.FLAK.lead, name, x, run, run)
    gsFlakMeets(run, x)
    return true
end

local vanillaAxisStrafe = axisStrafe
function axisStrafe(x, ...)
    if wait("axisStrafe", x) then return end
    return vanillaAxisStrafe(x, ...)
end

local vanillaStukaStrafe = stukaStrafe
function stukaStrafe(x, ...)
    if wait("stukaStrafe", x) then return end
    return vanillaStukaStrafe(x, ...)
end

-- it opens fire (its plane is there already: not a second one); what it still has to fire is its run's
function gsFlakStrike(name, x, run)
    local list = player.delayedAction
    local first = #list
    if name == "axisStrafe" then vanillaAxisStrafe(x) elseif name == "stukaStrafe" then vanillaStukaStrafe(x) end
    for i = first + 1, #list do
        if list[i].action == STRIKES[name] then list[i].action = "gsHeldFire" else list[i].gsPlaneRun = run end
    end
end

-- Where a gun looks while it has nothing to shoot at. In the game a turret stays where its last target was,
-- so after one plane a Flakpanzer would look west for good and miss the next. Now it turns back to where
-- its hull points: how you park it is where it looks (the Drilling on the 251 too). The guns that can't
-- drive, the Flak 38 and the ZB 60, look east.
local idle = setmetatable({}, { __mode = "k" }) -- gun -> s without a target (not on the gun: co-op would send it)
function G.restFlak(dt)
    local busy = {}
    for _, volley in ipairs(volleys) do for _, g in ipairs(volley.guns) do busy[g.v] = true end end
    for _, v in ipairs(player.deployedVehicles) do
        local gun = v.faction == "allied" and G.flakGun(v)
        if gun then
            idle[v] = not busy[v] and (tonumber(v.targetPointer) or 0) == 0 and (idle[v] or 0) + dt or 0
            if idle[v] > G.FLAK.idle then
                set(v, "turretTargetAngle", gun.still and math.rad(270) or tonumber(v.rotation) or math.rad(270))
            end
        end
    end
end

-- ---------------------------------------------------------------- placing them
-- The game lets you put a Flak 38 or ZB 60 down only within 1000 px of the front line, which is the one man of yours furthest ahead
-- that the enemy sees: a man out in front moves it away from everybody else, and with a Flak a click too far off does nothing and
-- says nothing. Beside that rule, near any man of yours will do too, like a building (owner, 2026-12-26: "Why can't we just position
-- near the soldier instead of front line?"). Asked in the game's own click (qm.toml germanSide-placeGun).
G.PLACE_GUN = 300 -- px from a man of yours

function G.gunNearMan(x, y)
    if not (G.active and G.active() and type(player) == "table" and player.gameType == 1 and player.mnb2SubGame ~= 8) then return false end
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled == 1 and (d.dead or 0) == 0 and (tonumber(d.health) or 0) > 10
            and (d.x - x) ^ 2 + (d.y - y) ^ 2 < G.PLACE_GUN ^ 2 then return true end
    end
    if mousePrompt == 81 and math.abs(x - alliedFrontLine()) >= 1000 then -- (the ZB 60's own message comes from the game)
        anounceStuff(frontFarMNB2)
        local no = rawget(_G, "poop")
        if no and no.clone then no:clone():play() end
    end
    return false
end

local lastMap
local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    local map = type(player) == "table" and player.deco or nil
    if #volleys > 0 and (map ~= lastMap or not on()) then volleys = {} end -- (another battle)
    if on() and player.gameState == 0 and not (G.paused and G.paused()) then
        if #volleys > 0 then G.updateFlak(dt or 0) end
        G.restFlak(dt or 0)
    end
    lastMap = map
    return unpack(results)
end

return G
