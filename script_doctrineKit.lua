-- =========================================================
-- germanSide: what the own steps of several units have in common (script_doctrineSS.lua, -Fj.lua, -Brand.lua; the Volkssturm's, older, has its own
-- small helpers). script_doctrine.lua holds the rules; nothing here does anything until a unit's step asks for it.
--   ground    K.buildingAt(x, y, more, tents)  K.inside(building, d)  K.americansIn(building)  K.inTrench(d)  K.tents()  K.manInTent()
--   pins      K.pin(d, seconds)                 an American who stays down that long
--   quiet     K.hush(m, by, see, seconds)       yours hold their fire, and nobody sees them from further than `see` px; K.speak(m, words) ends it
--             K.calm(m, d, { near, till, hard })   an American who doesn't shoot first
--             m.loud                            when yours made a noise first in this mission; d.gsLoud: this man, last
--   throwing  K.toss(d, x, y, kind)  K.volley(name)   everybody near enough throws where you clicked
--   blasts    K.blast(x, y, tag)     yours are not hurt     K.collapse(building)     ACTS CHARGES, BUNKER CRACKERS
--   from above  K.drop(m, { x, y, men, unit, loot })     K.jump(m, x, y)    yours into the air again
--   K.onTent(m, man), K.onLoud(m), K.newcomer(d, m)     lists of functions: an HQ taken, the first shot, an American who came since the last second
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, Doc = G.war, G.doctrine
local H, ACTS, ON_SPOT = Doc.hooks, Doc.ACTS, Doc.ON_SPOT
local mine, squad, standing = Doc.mine, Doc.squad, Doc.standing
local K = { onTent = {}, onLoud = {}, newcomer = {} }
G.doctrineKit = K

K.REACH, K.JUMP = 800, { within = 30, far = 2500, fall = 5 } -- px of a throw; a jump: s into the mission, px from the start, s in the air
K.KNIFE = 90                                                 -- px: an American this close, and nobody is quiet any more

local function now() return tonumber(player.missionTime) or 0 end
local function apart(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function up(d) return d.dead ~= 1 and (tonumber(d.health) or 0) > 10 end
local function low(y) return math.max(50, math.min(670, y)) end
K.now, K.apart, K.up, K.low = now, apart, up, low
function K.middle(men)
    local x, y = 0, 0
    for _, d in ipairs(men) do x, y = x + d.x / #men, y + d.y / #men end
    return x, y
end
function K.foes()
    local list = {}
    for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" and up(d) then list[#list + 1] = d end end
    return list
end
function K.vehicles(side) -- "axis": theirs (default), "allied": yours
    local list = {}
    for _, v in ipairs(player.deployedVehicles) do
        if v.faction == (side or "axis") and v.dead ~= 1 and (tonumber(v.health) or 0) > 0 and v.hidden ~= 1 then list[#list + 1] = v end
    end
    return list
end
function K.isTank(v) return (tonumber(v.armor) or 0) >= 2 or v.tag == "m10" and v.faction == "allied" end -- (cars, halftracks and guns: 1; and your StuG)
function K.nearest(list, d, most)
    local best, far = nil, most or 1e9
    for _, o in ipairs(list) do if o ~= d and apart(o, d) < far then best, far = o, apart(o, d) end end
    return best, far
end
-- takes Americans off the field before anybody has seen them (which(d) true: him)
function K.gone(which, most)
    local n = 0
    for i = #player.deployedTroops, 1, -1 do
        local d = player.deployedTroops[i]
        if d.faction == "axis" and n < (most or 1e9) and which(d) then table.remove(player.deployedTroops, i) n = n + 1 end
    end
    return n
end
function K.kill(d)
    d.health, d.called = -999, 1
    pcall(death, d)
end

-- ---------------------------------------------------------------- the ground
local function within(f, d, more)
    more = more or 0
    if (tonumber(f.radius) or 0) > 0 then return apart(d, f) < f.radius + more end
    local w, l = tonumber(f.width) or 0, tonumber(f.length) or 0
    return w > 0 and d.x > f.x - more and d.x < f.x + w + more and d.y > f.y - more and d.y < f.y + l + more
end
-- the house or bunker at that spot (its floor gives cover; tents: one of those too)
function K.buildingAt(x, y, more, tents)
    for _, b in ipairs(player.buildings) do
        if b.cheeseID and b.name ~= "camNet" and math.abs(b.x - x) < 500 then
            for _, f in ipairs(player.groundType) do
                if f.cheeseID == b.cheeseID and ((tonumber(f.cover) or 0) >= 40 or tents and f.cover == 15) and within(f, { x = x, y = y }, more) then return b end
            end
        end
    end
end
function K.inside(b, d)
    for _, f in ipairs(player.groundType) do if f.cheeseID == b.cheeseID and (tonumber(f.cover) or 0) > 0 and within(f, d) then return true end end
    return false
end
function K.americansIn(b)
    local list = {}
    for _, d in ipairs(K.foes()) do if K.inside(b, d) then list[#list + 1] = d end end
    return list
end
function K.isBunker(b) return type(b.name) == "string" and (b.name:find("bunker") ~= nil or b.name == "pillBox") end
function K.bunkers()
    local list = {}
    for _, b in ipairs(player.buildings) do if K.isBunker(b) then list[#list + 1] = b end end
    return list
end
-- a trench, a foxhole (createShellScrape: 47 x 34, cover 40) or a bunker
function K.inTrench(d)
    for _, f in ipairs(player.groundType) do
        local cover = tonumber(f.cover) or 0
        if (f.name == "dirt" and (cover >= 65 or cover == 40 and f.width == 47) or f.name == "concrete" and cover >= 62) and within(f, d) then return true end
    end
    return false
end
function K.tents()
    local list = {}
    for _, b in ipairs(player.buildings) do if b.name == "tent" then list[#list + 1] = b end end
    return list
end
function K.manInTent() for _, d in ipairs(standing()) do if inHQTent(d) then return d end end end

-- the man for a special job: the one in front, not the gunner, the medic or the officer if there is somebody else
function K.hand(men)
    local best, better
    for _, d in ipairs(men) do
        local free = d.spec ~= "gunner" and d.spec ~= "medic" and d.spec ~= "officer"
        if not best or free and not better or free == better and d.x > best.x then best, better = d, free end
    end
    return best
end
-- two men and an MG 42 who stay in a bunker (gsWarMan false: W.friendsFollow leaves them alone)
function K.crew(unit, b)
    for k = 1, 2 do
        W.friend(unit, b.x + 8, b.y - 60 + k * 40)
        local d = player.deployedTroops[#player.deployedTroops]
        d.gsWarMan = false
        if k == 1 then
            weaponCreator(d.weapon, "mg42")
            d.spec, d.targetOpportunities = "gunner", {}
        end
    end
end

-- ---------------------------------------------------------------- pinned, and staying there
function K.pin(d, seconds)
    d.gsDown = math.max(tonumber(d.gsDown) or 0, now() + seconds)
    d.pinned, d.state, d.aim, d.targetx, d.targety = 1, "pinned", 0, d.x, d.y
    d.actionTimer = math.max(tonumber(d.actionTimer) or 0, 1.3) -- (he thinks of getting up whenever this runs out: ai.lua ~7273)
end

-- ---------------------------------------------------------------- quiet
local function still(d) -- nothing is thought of for this frame, so he doesn't shoot; he still walks
    if d.state == "aim" or d.state == "proneAim" or d.state == "fire" or d.state == "proneFire" then d.state, d.aim, d.currentROF = "idle", 0, 0 end
    d.targetPointer, d.actionTimer = 0, math.max(tonumber(d.actionTimer) or 0, 0.4)
end
function K.hush(m, by, see, seconds)
    m.hush = { by = by, see = see, till = seconds and now() + seconds or nil }
end
function K.speak(m, words)
    if not m.hush then return end
    m.hush = nil
    if W.knows("SILENT SHOT") then m.unseen = now() + 5 end
    Doc.sound("buffSound")
    anounceStuff(words or "Fire at will!")
end
function K.noise(m, d, rocket)
    if d then d.gsLoud = now() end
    if rocket then K.speak(m, "Fire!") end
    if not m.loud then
        m.loud = now()
        for _, fn in ipairs(K.onLoud) do fn(m) end
    end
end
-- near: he shoots once one of yours is that close; till: or then; hard: nothing else wakes him (else a shot of yours does, or one at him)
function K.calm(m, d, how)
    d.gsCalm = { near = how.near, till = how.till, hard = how.hard, since = now(), health = d.health }
    m.calm = true
end

H.frame[#H.frame + 1] = function(m)
    if m.hush then
        for _, d in ipairs(standing()) do
            if (tonumber(d.callID) or 0) == 0 then still(d) end -- (who is on the telephone goes on)
            if m.hush then
                for _, e in ipairs(player.deployedTroops) do
                    if m.hush and e.faction == "axis" and up(e) and apart(e, d) < K.KNIFE then
                        if W.knows("KNIVES") then
                            floatyText(e, "...")
                            K.kill(e)
                        else K.speak(m, "They are on top of us. Fire!") end
                    end
                end
            end
        end
    end
    if m.calm then
        local any, men = false, standing()
        for _, d in ipairs(player.deployedTroops) do
            local c = d.gsCalm
            if type(c) == "table" then
                local over = not up(d) or c.till and now() >= c.till
                if not over and not c.hard then
                    over = d.health < (c.health or 0) or (tonumber(d.pinned) or 0) ~= 0 or (tonumber(m.shot) or -1) > c.since
                    if c.near and not over then for _, o in ipairs(men) do if apart(o, d) < c.near then over = true end end end
                end
                if over then d.gsCalm = nil else any = true still(d) end
            end
        end
        m.calm = any or nil
    end
end

-- ---------------------------------------------------------------- once a second
local ownFields = { "hush", "unseen", "calm", "loud", "shot", "fight", "gotTent", "tape", "stayDown", "tankHunt" }
local ownMan = { "gsLoud", "gsShots", "gsHits", "gsStill", "gsAtX", "gsAtY" }
H.start[#H.start + 1] = function(m)
    for _, k in ipairs(ownFields) do m[k] = nil end
    m.drops, m.charges = {}, {}
    for _, d in ipairs(player.deployedTroops) do
        if mine(d) then for _, k in ipairs(ownMan) do d[k] = nil end end
        if d.faction == "axis" then d[Doc.mark("gsCame")], d.gsCalm, d.gsDown = true, nil, nil end
    end
end

local function landing(m)
    for i = #m.drops, 1, -1 do
        local a = m.drops[i]
        if m.clock >= a.at then
            table.remove(m.drops, i)
            for k = 1, a.men or 0 do
                W.friend(a.unit, a.x + (k - ((a.men or 0) + 1) / 2) * 60, low(a.y + (k % 2) * 60 - 30))
                player.deco[#player.deco + 1] = { name = "groundParachute", x = a.x + (k - 2) * 60 + randNbr(40), y = low(a.y) + randNbr(80) - 40, size = 10, rotation = math.rad(randNbr(360)) }
            end
            for k, name in ipairs(a.loot or {}) do K.loot(name, a.x + (k - (#a.loot + 1) / 2) * 64, a.y + (k % 2) * 56, 240) end -- (a gun is 90 px long)
            Doc.sound("paraLand" .. randNbr(6))
        end
    end
end

H.second[#H.second + 1] = function(m)
    if type(m.drops) ~= "table" then return end -- (a mission from before)
    if m.hush and m.hush.till and now() >= m.hush.till then K.speak(m) end
    landing(m)
    for _, d in ipairs(squad()) do
        local shots, hits = tonumber(d.shots) or 0, tonumber(d.shotsRecieved) or 0
        if d.gsShots and shots > d.gsShots then
            K.noise(m, d)
            m.shot, m.fight = now(), now()
        end
        if d.gsHits and hits > d.gsHits then m.fight = now() end
        d.gsShots, d.gsHits = shots, hits
        if d.gsAtX and math.abs(d.x - d.gsAtX) + math.abs(d.y - d.gsAtY) < 6 then d.gsStill = (tonumber(d.gsStill) or 0) + 1 else d.gsStill = 0 end
        d.gsAtX, d.gsAtY = d.x, d.y
    end
    local came = Doc.mark("gsCame")
    for i = #player.deployedTroops, 1, -1 do
        local d = player.deployedTroops[i]
        if d.faction == "axis" and up(d) then
            if d.gsDown then if now() < d.gsDown then K.pin(d, 0) else d.gsDown = nil end end
            if not d[came] then
                d[came] = true
                for _, fn in ipairs(K.newcomer) do if fn(d, m) then table.remove(player.deployedTroops, i) break end end
            end
        end
    end
    local man = #K.onTent > 0 and not m.gotTent and K.manInTent()
    if man then
        local near = false
        for _, d in ipairs(K.foes()) do if apart(d, man) < 450 then near = true end end
        if not near then
            m.gotTent = true
            for _, fn in ipairs(K.onTent) do fn(m, man) end
        end
    end
    -- charges that burn
    for i = #m.charges, 1, -1 do
        local c = m.charges[i]
        if now() >= c.at then
            table.remove(m.charges, i)
            for _, b in ipairs(player.buildings) do if c.cheese and b.cheeseID == c.cheese then K.blowUp(b) break end end
            for _, v in ipairs(player.deployedVehicles) do if c.vehicle and v.id == c.vehicle and v.dead ~= 1 then K.wreck(v) break end end
        end
    end
end

H.bonus[#H.bonus + 1] = function(d, want, m)
    if not m then return end
    if m.unseen and now() < m.unseen then want.hidden = true end
    if m.hush then
        local near = false
        for _, e in ipairs(player.deployedTroops) do if not near and e.faction == "axis" and up(e) and apart(e, d) < m.hush.see then near = true end end
        if not near then want.hidden = true end
    end
end

-- ---------------------------------------------------------------- blasts of yours that spare your own, and a man who can't be hurt (hurt: false)
K.unhurt = {} -- functions(d): true, and neither bullets nor blasts do anything to him
local safe, wreckIt = false, false
local vanillaBlast = exploDamageCheck
function exploDamageCheck(d, ...)
    if safe and type(d) == "table" and d.faction == "allied" then return end
    if mine(d) then for _, fn in ipairs(K.unhurt) do if fn(d) then return end end end
    return vanillaBlast(d, ...)
end
local vanillaDirect = ATdirectHit
function ATdirectHit(what, target, damage, ...)
    if wreckIt and type(target) == "table" then
        if target.faction == "allied" then return end
        damage, target.health = 99999, math.min(tonumber(target.health) or 1, 1) -- (the game rolls the damage: 1 to all of it)
    end
    return vanillaDirect(what, target, damage, ...)
end
function K.blast(x, y, tag, wreck)
    local dazed = {} -- (a blast near by, and a man walks about for a while: confuseTroops. Not yours after your own charge)
    for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" then dazed[d] = tonumber(d.confused) or 0 end end
    safe, wreckIt = true, wreck == true
    local ok, err = pcall(createExplosion, tag or "tntExplosion", x, y)
    safe, wreckIt = false, false
    for d, before in pairs(dazed) do d.confused = before end
    if not ok then print("[germanSide] a charge: " .. tostring(err)) end
end
-- runs fn so that whatever it blows up is wrecked if it is one of their vehicles
function K.wrecking(fn, ...)
    wreckIt = true
    local results = { pcall(fn, ...) }
    wreckIt = false
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end
function K.collapse(b) -- the game knocks a bunker down in three steps
    for _ = 1, 6 do
        local there = false
        for _, o in ipairs(player.buildings) do if math.abs(o.x - b.x) < 2 and math.abs(o.y - b.y) < 2 then there = true end end
        if not there then return end
        destruction(b.x, b.y, 20)
    end
end
function K.blowUp(b)
    for _, d in ipairs(K.americansIn(b)) do K.kill(d) end
    K.blast(b.x, b.y)
    K.collapse(b)
end
function K.wreck(v) K.blast(v.x, v.y, "tntExplosion", true) end

-- CHARGES and BUNKER CRACKERS: the man who stands nearest to one
local function charge(men, m)
    local man, what, far = nil, nil, 1e9
    for _, d in ipairs(men) do
        local b = K.buildingAt(d.x, d.y, 60)
        if b and K.isBunker(b) and apart(d, b) < far and #K.americansIn(b) > 0 then man, what, far = d, { cheese = b.cheeseID }, apart(d, b) end
        for _, v in ipairs(K.vehicles()) do
            if K.isTank(v) and apart(d, v) < 130 and apart(d, v) < far then man, what, far = d, { vehicle = v.id }, apart(d, v) end
        end
    end
    if not man then return false, "Nobody stands beside a bunker or a tank" end
    what.at = now() + 3
    m.charges[#m.charges + 1] = what
    floatyText(man, "Fire in the hole!")
    K.noise(m, man, true)
    return true
end
ACTS["CHARGES"], ACTS["BUNKER CRACKERS"] = charge, charge

-- ---------------------------------------------------------------- throwing
function K.reach() return K.REACH * (W.knows("LONG ARM") and 4 / 3 or 1) end
function K.toss(d, x, y, kind)
    local off = math.min(50, math.sqrt((d.x - x) ^ 2 + (d.y - y) ^ 2) / 12)
    d.fragx, d.fragy = x + (randNbr(200) / 100 - 1) * off, y + (randNbr(200) / 100 - 1) * off
    d.state, d.grenadeType, d.aim, d.targetPointer, d.targetx, d.targety = "fragThrow1", kind or 1, 0, 0, d.x, d.y
    d.stateTimer, d.actionTimer = 0.1 + randNbr(6) / 10, 5
    if kind == 13 then d.atGrenade = (tonumber(d.atGrenade) or 0) + 1 else d.frags = (tonumber(d.frags) or 0) + 1 end -- (the throw takes one)
end
function K.volley(name)
    ACTS[name] = function(men) return Doc.aim(name, men, "Click where the grenades should land") end
    ON_SPOT[name] = function(x, y, m)
        local n = 0
        for _, d in ipairs(standing()) do
            if d.pinned == 0 and apart(d, { x = x, y = y }) < K.reach() then
                K.toss(d, x, y)
                n = n + 1
            end
        end
        if n == 0 then
            Doc.sound("poop")
            anounceStuff("Too far for all of them")
            return false
        end
        if not W.knows("QUIET THROW") then for _, d in ipairs(standing()) do K.noise(m, d, true) end end
    end
end

function K.smoke(x, y)
    if #player.deco == 0 then player.deco[1] = { name = "dirt1", x = x, y = y, size = 1, rotation = 0 } end -- (the game's sound asks for the last one)
    artySmokeBlast(x, y)
end

-- ---------------------------------------------------------------- a Panzerfaust or Panzerschreck of yours
local function rocket(d, x, y) -- it has just left the tube
    local m = mine(d) and W.mission()
    if not m then return end
    K.noise(m, d, true)
    local shot = player.delayedAction[#player.delayedAction]
    if type(shot) == "table" and (shot.action == "bazookaHit" or shot.action == "shrekHit") and m.tankHunt and now() < m.tankHunt then
        local v = K.nearest(K.vehicles(), { x = x, y = y }, 300) -- (TANK HUNTERS: to the vehicle nearest to the click)
        if v then shot.arg1, shot.arg2 = v.x, v.y end
    end
end
local plainFaust = zooking2
function zooking2(d, x, y, ...)
    local results = { plainFaust(d, x, y, ...) }
    rocket(d, x, y)
    return unpack(results)
end
local plainShrek = zooking3
function zooking3(d, x, y, ...)
    local results = { plainShrek(d, x, y, ...) }
    rocket(d, x, y)
    return unpack(results)
end

-- ---------------------------------------------------------------- from above
function K.loot(name, x, y, life)
    local l = { name = name, x = x, y = low(y), size = 10, life = life or 999, flagged = 1, faction = "allied", argument = "", rotation = math.rad(randNbr(360)), gsYours = true }
    player.lootables[#player.lootables + 1] = l
    return l
end
-- What you called for is yours: a computer's soldier takes whatever lies within 50 px of him, and since 2026-12-28 they stand near your men
local plainPick = aiLootage
if type(plainPick) == "function" then
    function aiLootage(d, l, ...)
        if type(l) == "table" and l.gsYours then return 0 end
        return plainPick(d, l, ...)
    end
end
local function openChute(x, y, picture)
    local chute = {}
    addParticle(chute, "parachuteAllied", x, y, 0)
    chute.typez, chute.velocity, chute.lifeSpan = "gsJump", 0, K.JUMP.fall -- (as W.jump's: the game's own kind lands a new man)
    if picture then chute.sprite = picture end
    table.insert(player.topParticles, chute)
    Doc.sound("paraDrop")
end
-- a: { x, y, men = how many, unit, loot = names of the game's lootables }
function K.drop(m, a)
    a.y = low(a.y)
    a.at = m.clock + K.JUMP.fall
    m.drops[#m.drops + 1] = a
    for k = 1, a.men or 0 do openChute(a.x + (k - ((a.men or 0) + 1) / 2) * 60, low(a.y + (k % 2) * 60 - 30)) end
    if a.loot then openChute(a.x, a.y, G.supplyChute and G.supplyChute() and "gsSupplyChute" or nil) end
    playAlliedCargoSound()
end
-- your six leave the plane again and come down round (x, y): W.inTheAir (script_war.lua) does the rest
function K.jump(m, x, y)
    m.air = {}
    for i, d in ipairs(standing()) do
        local a = (i - 1) * math.pi / 3
        m.air[i] = { id = d.id, x = x + math.cos(a) * 100, y = low(y + math.sin(a) * 100), out = m.clock + 1 + math.floor((i - 1) / 2) }
    end
    playAlliedCargoSound()
    spawnAlliedCargo(x - 1500)
    player.masterScreenx, player.screenx = math.max(0, x - 640), math.max(0, x - 640)
end
function K.tooLate(m)
    if m.air then return "They are still in the air" end
    if m.type == "drop" then return "You have only just landed" end
    if m.clock > K.JUMP.within then return "The plane is gone" end
end

-- ---------------------------------------------------------------- friends, and more of them
-- a bonus on one of the computer's men: put on again every second for as long as it should last
function K.lift(d, key, fields)
    local own
    for _, b in ipairs(d.buff) do if b.buffType == key then own = b end end
    if not own then
        buffer(d, "")
        own = d.buff[#d.buff]
        own.buffType, own.gsLift = key, true -- (gsLift: it doesn't go home with a teammate's man, script_doctrineCoop.lua)
    end
    own.buffTimer = 2
    for k, v in pairs(fields) do own[k] = v end
end
function K.others() -- the Germans of the computer's
    local list = {}
    for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.playerControlled ~= 1 and up(d) then list[#list + 1] = d end end
    return list
end
-- everybody but your own men: the computer's, and in co-op the teammates' too. step: not those whose own player has it (it works once)
function K.rest(step)
    local list = K.others()
    if not W.ctx then return list end
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled == 1 and up(d) and not mine(d) and not (step and Doc.co.has(d, step)) then list[#list + 1] = d end
    end
    return list
end
-- so many men come up from behind
function K.come(n, unit, x)
    for i = 1, n do W.friend(unit, (x or 40) + randNbr(80), low(60 + (i % 6) * 100 + randNbr(40))) end
end
-- what a mission has more of than its card says. extra[id](m, t) changes the mission's type t (W.TYPES) for as long as it is laid out or runs
K.extra = {}
local function with(m, fn, ...)
    local coop = not W.on() and Doc.coop() and m == player.gsSpecial -- (co-op: what each player's unit brings)
    if not coop and not (W.on() and m == W.mission() and K.extra[W.unitOf().id]) then return fn(m, ...) end
    local t, was = W.TYPES[m.type], {}
    for k, v in pairs(t) do was[k] = v end
    local function extra(own) if K.extra[W.unitOf().id] then K.extra[W.unitOf().id](own, t) end end
    if coop then Doc.co.turns(extra) else extra(m) end
    local results = { pcall(fn, m, ...) }
    for k in pairs(t) do t[k] = was[k] end
    for k, v in pairs(was) do t[k] = v end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end
local plainField = W.setField
function W.setField(m, ...) return with(m, plainField, ...) end
local plainSecond = W.second
function W.second(m, ...) return with(m, plainSecond, ...) end

-- ---------------------------------------------------------------- your vehicles and guns
-- K.spared: functions(v), the share of the damage it is spared (0 to 1); one that returns true: this hit does nothing
K.spared = {}
K.GUNS = { m5 = true, howitzer = true, landMattress = true, bofor = true, m2hb = true, pak88 = true }
function K.guns() local list = {} for _, v in ipairs(K.vehicles("allied")) do if K.GUNS[v.tag] then list[#list + 1] = v end end return list end
function K.tanks() local list = {} for _, v in ipairs(K.vehicles("allied")) do if K.isTank(v) then list[#list + 1] = v end end return list end
function K.nearTank(d, px) for _, v in ipairs(K.tanks()) do if apart(v, d) < px then return v end end end
local function spared(v)
    local share = 0
    local function ask()
        for _, fn in ipairs(K.spared) do
            local s = share ~= true and fn(v)
            if s == true then share = true elseif s then share = math.max(share, s) end
        end
    end
    if W.on() then ask() else Doc.co.turns(ask) end -- (co-op: a vehicle is everybody's)
    return share
end
local plainDirect = ATdirectHit
function ATdirectHit(what, target, damage, ...)
    if (W.on() or Doc.coop()) and type(target) == "table" and target.faction == "allied" and target.tag and type(damage) == "number" then
        local share = spared(target)
        if share == true then return floatyText(target, "glancing blow") end
        damage = math.max(1, math.floor(damage * (1 - share)))
    end
    return plainDirect(what, target, damage, ...)
end
-- A bug of the game's (1.0a, found 2026-12-26, tests/warTanksGame): a turret that points east is at -90 degrees (vehicleUpdate, ai.lua ~3741), its target
-- there at 270, and only the shot at infantry sees that this is the same (vehicleVsInfantry). So no turret tank of yours ever fired at a vehicle in
-- front of it. Fixed here for a German war; everywhere else by Happi Fixes (1.7.0, script_tankDuel.lua)
local vanillaDuel = vehicleVsVehicle
function vehicleVsVehicle(v, target, ...)
    if (W.on() or Doc.coop()) and type(v) == "table" and v.turret == 1 and (tonumber(v.turretCurrentAngle) or 0) < 0 then v.turretCurrentAngle = v.turretCurrentAngle + 2 * math.pi end
    return vanillaDuel(v, target, ...)
end
-- a gun of yours that stays for the whole mission: spawn is one of the game's (spawnM5: your Pak 38) or nil for the Flak 38
function K.gun(spawn, x, y)
    if spawn then spawn() else createMNB2Bofor(x, y) end
    local v = player.deployedVehicles[#player.deployedVehicles]
    v.x, v.y, v.targetx, v.targety, v.operationalTimer = x, y, x, y, 999
    return v
end

-- ---------------------------------------------------------------- the radio
-- K.sure: functions(soldier), how many % his try is better (G.callBonus, script_hqCalls.lua). K.called: functions(m, soldier, kind) when he is through
K.sure, K.called = {}, {}
K.PLANES = { [1] = true, [2] = true, [4] = true } -- (soldier.callID: strafe, bomb, Storch; 3 artillery, 5 smoke)
local plainCall = G.radioCall
function G.radioCall(soldier, ...)
    local m = mine(soldier) and W.mission()
    if m then for _, fn in ipairs(K.called) do fn(m, soldier, tonumber(soldier.callID) or 0) end end
    return plainCall(soldier, ...)
end
local function later(action, timer, a1, a2) player.delayedAction[#player.delayedAction + 1] = { action = action, timer = timer, arg1 = a1 or 0, arg2 = a2 or 0, arg3 = 0, arg4 = 0, arg5 = 0 } end
K.later = later
function K.strafe(x, wait) -- your own Fw 190: its shells run from x to the east, over the whole field's height
    later("playAlliedStrafeSound", (wait or 0) + 1)
    later("alliedStrafe", (wait or 0) + 4, x)
end
-- the waits of his calls: share of them from now on (a clock that has just jumped up); twice: only every second call of a kind waits
function K.waits(m, share, twice)
    m.radio = type(m.radio) == "table" and m.radio or {}
    for i, d in ipairs(squad()) do
        if d.spec == "comms" then
            for k = 1, 3 do
                local field, key = "skill" .. k .. "Timer", i .. ":" .. k
                local r = m.radio[key] or { at = tonumber(d[field]) or 0, n = 0 }
                local at = tonumber(d[field]) or 0
                if at > r.at + 5 then
                    r.n = r.n + 1
                    at = twice and r.n % 2 == 1 and 0 or math.floor(at * share(k))
                    d[field] = at
                    if player["timerCall" .. k] then player["timerCall" .. k] = math.min(tonumber(player["timerCall" .. k]) or 0, at) end
                end
                r.at = at
                m.radio[key] = r
            end
        end
    end
end

-- ---------------------------------------------------------------- a wound that would kill
-- K.lives: functions(d, m), nil: he dies; or how long he lies there until he is up again by himself (math.huge: a medic has to come, or the mission
-- is won). A shell right on him (health -999) always kills. The Fallschirmjäger's GREEN DEVILS, older, has its own
K.lives = {}
local plainDeath = death
function death(d, ...)
    local m = mine(d) and W.on() and W.mission()
    if m and d.dead == 0 and (tonumber(d.health) or 0) <= 0 and d.health > -900 then
        for _, fn in ipairs(K.lives) do
            local seconds = fn(d, m)
            if seconds then
                d.health, d.state, d.aim, d.targetPointer, d.onFire, d.noBleed, d.targetx, d.targety = 6, "dead", 0, 0, 0, 1, d.x, d.y
                d.gsUpAt = seconds < 1e6 and now() + seconds or nil
                return
            end
        end
    end
    return plainDeath(d, ...)
end
function K.rise(d, health)
    d.gsUpAt, d.noBleed, d.called = nil, 0, 0
    d.health, d.state, d.pinned, d.stateTimer, d.actionTimer = math.min(d.maxHealth, health or 40), "idle", 0, 0, 0.5
end
H.start[#H.start + 1] = function(m)
    m.radio = {}
    for _, d in ipairs(squad()) do d.gsUpAt = nil end
end
H.second[#H.second + 1] = function(m)
    if not m.drops then return end
    for _, d in ipairs(squad()) do
        if d.gsUpAt and d.dead ~= 1 and d.health <= 10 then
            d.noBleed = 1
            if now() >= d.gsUpAt then
                K.rise(d)
                floatyText(d, "Not yet!")
            end
        end
    end
end

-- ---------------------------------------------------------------- the tape through the mines (m.line, m.gap: script_war.lua)
function K.tape(m) if m.type == "bunker" and m.gap then m.tape = true end end
local vanillaDrawState0 = drawState0
function drawState0(...)
    local results = { vanillaDrawState0(...) }
    local m
    if type(player) == "table" and player.gameState == 0 then Doc.each(function(own) if own.tape and own.gap then m = own end end) end -- (once, whoever found it)
    if m then
        local g = love.graphics
        g.push("all") -- (the game has left the picture moved by the camera)
        for _, side in ipairs({ -72, 72 }) do
            local y, from, to = m.gap + side, m.line - 960, m.line - 420
            for x = from, to - 60, 60 do
                local sag = (x / 60) % 2 == 0 and 3 or -3
                g.setLineWidth(4) g.setColor(0, 0, 0, 0.45) g.line(x, y + 1.5, x + 30, y + sag + 1.5, x + 60, y + 1.5)
                g.setLineWidth(2.4) g.setColor(0.93, 0.92, 0.86, 1) g.line(x, y, x + 30, y + sag, x + 60, y)
            end
            for x = from, to, 60 do
                g.setColor(0.18, 0.12, 0.07, 1) g.circle("fill", x, y, 3.4)
                g.setColor(0.45, 0.33, 0.2, 1) g.circle("fill", x, y, 2.2)
            end
        end
        g.pop()
    end
    return unpack(results)
end

return K
