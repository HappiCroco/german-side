-- =========================================================
-- germanSide: what the Volkssturm's own 36 steps do (their words and prices: script_doctrineData.lua; the owner, 2026-12-26: "Wait for it. That
-- is so good for like stealth missions for sure ... damn, dude, this is so sick"). script_doctrine.lua holds the rules and calls in here (Doc.hooks).
-- Three are a line elsewhere: FULL CELLARS and half of SOMEBODY SAW THEM in script_warMissions.lua, the telephone's in script_hqCalls.lua.
-- In co-op they rest with all the others (W.knows is false there).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, Doc = G.war, G.doctrine
local H, ACTS, ON_SPOT = Doc.hooks, Doc.ACTS, Doc.ON_SPOT
local mine, squad, standing = Doc.mine, Doc.squad, Doc.standing
local function knows(name) return W.knows(name) end

local V = {
    door = 50,                     -- BACK DOOR: % of the times an American looks for a target that he misses him
    near = 300, twice = 2,         -- FROM THE CELLAR: px, times the damage
    stop = 20, nails = 90, trap = 130, -- s a vehicle stands still; px around the nails, a barricade
    panic = 15, panicked = 500,    -- TANK PANIC: s, px
    wreck = 50, block = 200,       -- BLOCKED STREET: % of cover, px in front of it where the next one stops
    skill = 10, grief = 30, mourn = 400, -- HOME GROUND and FOR HIM: combat skill; s, px
    old = 15, third = 3,           -- OLD SOLDIERS
    aunt = 25, soup = 320, walls = 20,
    warn = 15,                     -- SOMEBODY SAW THEM: s before a Tank Hunt's next one
}
G.VOLKS_STEPS = V

local function now() return tonumber(player.missionTime) or 0 end
local function apart(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function up(d) return d.dead ~= 1 and (tonumber(d.health) or 0) > 10 end
local function low(y) return math.max(50, math.min(670, y)) end
local function middle(men) -- where the squad is
    local x, y = 0, 0
    for _, d in ipairs(men) do x, y = x + d.x / #men, y + d.y / #men end
    return x, y
end
local function vehicles() -- the Americans' on the field
    local list = {}
    for _, v in ipairs(player.deployedVehicles) do
        if v.faction == "axis" and v.dead ~= 1 and (tonumber(v.health) or 0) > 0 and v.hidden ~= 1 then list[#list + 1] = v end
    end
    return list
end
local function tent(m) -- your own, wherever it stands by now; nil once it is blown up
    for _, b in ipairs(player.buildings) do if b.name == "tent" and m.ownTent and b.cheeseID == m.ownTent then return b end end
end
local function friends(n, x, y) -- n more Volkssturm of the computer's
    local m = W.mission()
    for i = 1, n do
        W.friend("volks", math.max(60, x + randNbr(80) - 40), low(y + (i - (n + 1) / 2) * 90))
        if m and m.type == "hunt" then W.shelter(m, player.deployedTroops[#player.deployedTroops], (m.clock or 0) > 0) end -- (into the houses, off the street)
    end
end
local function where(y) return y < 250 and "at the top" or y > 470 and "at the bottom" or "in the middle" end
V.where = where

-- in a house, a ruin or a bunker: on the ground of a building that gives cover (the game's insideBuilding leaves out the workshop, one of the
-- village's four). A tent has 15, a cam net none
local function insideHouse(d)
    for _, f in ipairs(player.groundType) do
        if (tonumber(f.cover) or 0) >= 40 and f.cheeseID then
            local wide = tonumber(f.width) or 0
            if wide > 0 and d.x > f.x and d.x < f.x + wide and d.y > f.y and d.y < f.y + (tonumber(f.length) or 0) or (tonumber(f.radius) or 0) > 0 and apart(d, f) < f.radius then
                for _, b in ipairs(player.buildings) do if b.cheeseID == f.cheeseID then return true end end
            end
        end
    end
    return false
end
V.insideHouse = insideHouse

-- behind one of the game's barricades: its two strips of ground carry its number
local function behindBarricade(d)
    for _, f in ipairs(player.groundType) do
        if f.cover == 45 and f.name == "dirt" and (f.width or 0) > 0 and d.x > f.x and d.x < f.x + f.width and d.y > f.y and d.y < f.y + f.length then return true end
    end
    return false
end

-- ---------------------------------------------------------------- the men
H.bonus[#H.bonus + 1] = function(d, want, m)
    local house = insideHouse(d)
    if house and knows("BACK DOOR") then want.stealth = want.stealth + V.door end
    if m and m.wait then want.hidden = true end -- (a real ambush since 2026-12-28; 50% until then, and they look again every moment)
    if knows("HOME GROUND") and (house or behindBarricade(d)) then want.skillBonus = want.skillBonus + Doc.asPercent(d, V.skill) end
    if d.gsGrief and now() < d.gsGrief and knows("FOR HIM") then want.skillBonus = want.skillBonus + Doc.asPercent(d, V.skill) end
    if house and knows("EVERY WINDOW") then want.bulkBonus = want.bulkBonus + 50 end
end
H.cover[#H.cover + 1] = function(d) return knows("THICK WALLS") and insideHouse(d) and V.walls or 0 end

-- CELLARS: the game rolls the cover's % to save a man from a blast outside his house (one inside does nothing already)
local vanillaBlastSave = blastSave
function blastSave(d, ...)
    if mine(d) and knows("CELLARS") and insideHouse(d) then return true end
    return vanillaBlastSave(d, ...)
end

-- a new man: HUNTING RIFLES, SOMEBODY'S AUNT, OLD SOLDIERS
local plainGroup = G.applyGroup
function G.applyGroup(d, g, ...)
    local ours = mine(d) and W.on() and type(g) == "table" and g == W.UNIT.volks.change
    local guns = ours and knows("HUNTING RIFLES") and g.guns
    local chance = guns and guns.chance
    if guns then guns.chance = math.min(100, chance * 2) end
    local results = { pcall(plainGroup, d, g, ...) }
    if guns then guns.chance = chance end
    if not results[1] then error(results[2], 0) end
    if ours and knows("SOMEBODY'S AUNT") then d.maxHealth, d.health = d.maxHealth + V.aunt, d.health + V.aunt end
    if ours and knows("OLD SOLDIERS") then
        local book = player.gsWar.doctrine
        book.men = (tonumber(book.men) or 0) + 1
        if book.men % V.third == 0 then d.skill, d.gsOld = (tonumber(d.skill) or 30) + V.old, true end
    end
    return unpack(results, 2)
end

-- SHORT WAY: the game brings a dead man's replacement in at x 50 (bcReplacement, bcChecks.lua ~1449)
local vanillaReplacement = bcReplacement
function bcReplacement(...)
    local before = {}
    for i = 1, 6 do before[i] = player.deployedTroops[i] end
    local results = { vanillaReplacement(...) }
    if knows("SHORT WAY") or knows("THE NEXT ONE") or V.short then -- (the last two: script_doctrineVg.lua)
        local men = {}
        for i = 1, 6 do local d = player.deployedTroops[i] if d == before[i] and mine(d) and up(d) then men[#men + 1] = d end end
        for i = 1, 6 do
            local d = player.deployedTroops[i]
            if d ~= before[i] and #men > 0 then
                local by = men[randNbr(#men)]
                d.x, d.y = math.max(320, by.x - 60), low(by.y + 30)
                d.targetx, d.targety = d.x, d.y
            end
        end
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- Panzerfausts
-- FROM THE CELLAR: marked on its way (the blast's fifth argument, which the game doesn't use), twice the damage to what it hits.
-- WAIT FOR IT: the first one after it goes to the tank nearest to the click, without the game's spread.
local function release(m, words)
    m.wait, m.sure = nil, now() + 60
    if m.unaware then W.strike(m) end -- (a Tank Hunt: the whole village waits, with or without this step)
    Doc.sound("buffSound")
    anounceStuff(words)
end
local vanillaZook = zooking2
function zooking2(d, x, y, ...)
    local results = { vanillaZook(d, x, y, ...) }
    local m = mine(d) and W.mission()
    local shot = m and player.delayedAction[#player.delayedAction]
    if type(shot) ~= "table" or shot.action ~= "bazookaHit" then return unpack(results) end
    if m.wait then release(m, "Fire!") end
    if knows("FROM THE CELLAR") and math.sqrt((d.x - x) ^ 2 + (d.y - y) ^ 2) < V.near then shot.arg5 = "gsNear" end
    if m.sure and now() <= m.sure then
        local best, dist = nil, 250
        for _, v in ipairs(vehicles()) do
            local far = math.sqrt((v.x - x) ^ 2 + (v.y - y) ^ 2)
            if far < dist then best, dist = v, far end
        end
        shot.arg1, shot.arg2 = best and best.x or x, best and best.y or y
        m.sure = nil
    end
    return unpack(results)
end
local fromNear = false
local vanillaHit = bazookaHit
function bazookaHit(a, b, c, d, e, ...)
    fromNear = e == "gsNear"
    local results = { pcall(vanillaHit, a, b, c, d, e, ...) }
    fromNear = false
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end
local vanillaDirect = ATdirectHit
function ATdirectHit(what, target, damage, ...)
    if fromNear and type(damage) == "number" then damage = damage * V.twice end
    return vanillaDirect(what, target, damage, ...)
end

-- ---------------------------------------------------------------- a mission begins
H.start[#H.start + 1] = function(m)
    if W.unitOf().id ~= "volks" then return end
    m.wait, m.sure, m.ownTent, m.hqTwice, m.nextY = nil, nil, nil, nil, nil -- (not m.tent: that is the Command Post's American one)
    m.nails, m.panics, m.blocks, m.seen = {}, {}, {}, {}
    local men = standing()
    if #men == 0 then return end
    local x, y = middle(men)
    local near = 1500
    for _, b in ipairs(player.buildings) do
        if b.name == "tent" and math.abs(b.x - x) < near then m.ownTent, near = b.cheeseID, math.abs(b.x - x) end
    end
    local home = tent(m)
    for _, name in ipairs({ "MORE NEIGHBOURS", "NO END OF THEM" }) do
        if knows(name) then Doc.reserve(m, name == "NO END OF THEM" and 4 or 2) end
    end
    local bottles = 0
    for _, d in ipairs(men) do
        if knows("TWO EACH") then
            if (tonumber(d.lootFaust) or 0) > 0 then d.lootFaust = d.lootFaust + 1 else W.layOut({ "panzerFaust" }, { d }, m) end -- (his hands are full of something else)
        end
        if (tonumber(d.molotov) or 0) <= 0 then bottles = bottles + 1 end
    end
    if knows("MOLOTOVS") then W.layOut(W.copies("molotov", bottles), men, m) end
    if knows("THE WHOLE TOWN") then friends(4, x - 80, y) end
    if knows("FORTRESS TOWN") and (m.type == "rearguard" or m.type == "hunt" or m.type == "berlin") then
        local at = m.type == "hunt" and 1330 or W.TYPES[m.type].at + 260 -- (at your end of the village's street, in front of the trench)
        W.clear(at - 100, at + 180)
        Doc.placed(function()
            createMNB2WoodBunker(at, 360)
            for _, by in ipairs({ 120, 260, 460, 600 }) do createBarricade(at + 110, by) end
        end)
    end
    if home then
        if knows("GARDEN WALLS") then V.wallsRound(home) end
        if knows("GUNS OF 1918") then
            spawnHowitzer()
            local gun = player.deployedVehicles[#player.deployedVehicles]
            gun.x, gun.y = home.x + 60, low(home.y > 360 and home.y - 225 or home.y + 225)
            gun.targetx, gun.targety, gun.operationalTimer = gun.x, gun.y, 2000 -- (it stays)
        end
        if knows("MR. SCHMIDT") then
            W.friend("volks", home.x, home.y)
            local d = player.deployedTroops[#player.deployedTroops]
            d.name, d.gsSchmidt, d.gsWarMan = "Schmidt", W.ctx and W.ctx.seat or true, false -- (he stays: W.friendsFollow leaves him alone)
        end
    end
end
function V.wallsRound(home)
    Doc.placed(function()
        for _, dx in ipairs({ 150, -150 }) do for _, dy in ipairs({ -65, 65 }) do createSandBagWall(home.x + dx, low(home.y + dy)) end end
    end)
end

-- ---------------------------------------------------------------- once a second
local function stop(v) v.immobilized = math.max(tonumber(v.immobilized) or 0, V.stop) end -- (the game counts it down, and an engineer can undo it)

-- a tank burns: the game moves it far off and takes it away, so where it was is kept from the second before
local function burnt(m, at)
    if knows("BLOCKED STREET") then
        m.blocks[#m.blocks + 1] = { x = at.x, y = at.y, held = {} }
        player.groundType[#player.groundType + 1] = { name = "dirt", incline = 0, x = at.x, y = at.y, radius = 85, width = 0, length = 0, offSet = 0, noisy = "no", noiseRange = 0,
            slowy = "no", parts = "no", smoke = "no", water = "no", cover = V.wreck, midpoint = 0, cheeseID = randNbr(9999999999) }
    end
    if knows("TANK PANIC") then m.panics[#m.panics + 1] = { x = at.x, y = at.y, till = now() + V.panic } end
end

H.second[#H.second + 1] = function(m)
    if type(m.nails) ~= "table" then return end
    local field = vehicles()
    -- who burnt since the last second
    local there = {}
    for _, v in ipairs(field) do there[v.id] = { x = v.x, y = v.y, tank = (tonumber(v.armor) or 0) >= 2 } end -- (cars and halftracks: 1)
    for id, at in pairs(m.seen) do if not there[id] and at.x > -100 and at.x < 9000 and at.tank then burnt(m, at) end end
    if knows("SOMEBODY SAW THEM") then
        for _, v in ipairs(field) do
            v.flagged = math.max(tonumber(v.flagged) or 0, 5)
            if not m.seen[v.id] and there[v.id].tank and m.type ~= "hunt" then anounceStuff("A tank is coming, " .. where(v.y) .. "!") end
        end
    end
    m.seen = there
    -- what stops them
    for i = #m.nails, 1, -1 do
        for _, v in ipairs(field) do
            if m.nails[i] and apart(v, m.nails[i]) < V.nails then
                stop(v)
                floatyText(v, "Nails!")
                table.remove(m.nails, i)
            end
        end
    end
    if knows("TRAP") then
        for _, p in ipairs(player.placeables) do
            if p.name == "barricade" then
                for _, v in ipairs(field) do
                    v.gsTraps = type(v.gsTraps) == "table" and v.gsTraps or {}
                    if apart(v, p) < V.trap and not v.gsTraps[p.cheeseID] then
                        v.gsTraps[p.cheeseID] = true
                        stop(v)
                        floatyText(v, "Trapped!")
                    end
                end
            end
        end
    end
    for _, b in ipairs(m.blocks) do
        for _, v in ipairs(field) do
            if v.x > b.x and v.x - b.x < V.block and math.abs(v.y - b.y) < 150 and not b.held[v.id] then
                b.held[v.id] = true
                stop(v)
            end
        end
    end
    for i = #m.panics, 1, -1 do
        local p = m.panics[i]
        if now() >= p.till then table.remove(m.panics, i)
        else
            for _, d in ipairs(player.deployedTroops) do
                if d.faction == "axis" and up(d) and apart(d, p) < V.panicked then d.pinned, d.state, d.aim, d.targetx, d.targety = 1, "pinned", 0, d.x, d.y end
            end
        end
    end
    -- the tent
    local home = tent(m)
    for _, d in ipairs(player.deployedTroops) do
        if home and knows("SOUP") and d.faction == "allied" and up(d) and d.health < d.maxHealth and apart(d, home) < V.soup then
            d.health = math.min(d.maxHealth, d.health + 1)
        end
        if d.gsSchmidt and up(d) and (not W.ctx or d.gsSchmidt == W.ctx.seat) then
            if home then d.x, d.y, d.targetx, d.targety = home.x, home.y, home.x, home.y
            else d.gsSchmidt, d.gsWarMan = nil, true end -- (nothing left to sit in: he fights with the others)
        end
    end
    -- FOR HIM: one of yours went down
    for _, d in ipairs(player.deployedTroops) do
        if mine(d) then
            if up(d) then d.gsFell = nil
            elseif not d.gsFell then
                d.gsFell = true
                for _, o in ipairs(squad()) do if o ~= d and up(o) and apart(o, d) < V.mourn then o.gsGrief = now() + V.grief end end
            end
        end
    end
end

-- ---------------------------------------------------------------- every frame
H.frame[#H.frame + 1] = function(m)
    if m.wait then
        for _, d in ipairs(standing()) do
            if d.state == "aim" or d.state == "proneAim" or d.state == "fire" or d.state == "proneFire" then d.state, d.aim, d.currentROF = "idle", 0, 0 end
            d.targetPointer, d.actionTimer = 0, math.max(tonumber(d.actionTimer) or 0, 0.4) -- (nothing is thought of, so nobody shoots; they still walk)
            for _, e in ipairs(player.deployedTroops) do
                if m.wait and e.faction == "axis" and up(e) and apart(e, d) < 90 then release(m, "They are on top of us. Fire!") end
            end
        end
    end
    -- MOLOTOVS: a right click throws the bottle before the Panzerfaust (main.lua ~7433), so with a tank under the mouse the bottle is put away
    if knows("MOLOTOVS") then
        local mx, my = love.mouse.getPosition()
        local at, tank = { x = mx + player.screenx, y = my + player.screeny }, false
        for _, v in ipairs(vehicles()) do if apart(v, at) < 100 then tank = true end end
        for _, d in ipairs(squad()) do
            local faust = (tonumber(d.lootFaust) or 0) > 0
            if tank and faust and (tonumber(d.molotov) or 0) > 0 then d.gsBottle, d.molotov = d.molotov, 0
            elseif d.gsBottle and not (tank and faust) then d.molotov, d.gsBottle = d.gsBottle, nil end
        end
    end
end

-- ---------------------------------------------------------------- the actions
ACTS["WAIT FOR IT"] = function(_, m)
    m.wait = true
    return true
end
H.again["WAIT FOR IT"] = function(m)
    if not m.wait then return false end
    release(m, "Fire at will!")
    return true
end
H.tip["WAIT FOR IT"] = function(m) return m and m.wait and "nobody fires. Press again, and they do." or nil end

ACTS["NAILS"] = function(men) return Doc.aim("NAILS", men, "Click where the nails should lie") end
ON_SPOT["NAILS"] = function(x, y, m)
    local bits = {}
    for i = 1, 26 do bits[i] = { randNbr(110) - 55, randNbr(110) - 55, math.rad(randNbr(180)) } end
    m.nails[#m.nails + 1] = { x = x, y = y, bits = bits }
    Doc.sound("mineDrop")
end
ACTS["CHURCH BELLS"] = function(men)
    local x, y = middle(men)
    friends(4, math.max(100, x - 320), y)
    anounceStuff("The neighbours are coming!")
    return true
end
ACTS["MOVING HOUSE"] = function(men, m)
    if not tent(m) then return false, "Your tent is gone" end
    return Doc.aim("MOVING HOUSE", men, "Click where the tent should stand")
end
ON_SPOT["MOVING HOUSE"] = function(x, y, m)
    local old, at, why = tent(m), { x = x, y = math.max(110, math.min(610, y)) }, nil
    if not old then why = "Your tent is gone" end
    for _, b in ipairs(player.buildings) do if b ~= old and b.name ~= "camNet" and apart(b, at) < 200 then why = "Not enough room there" end end
    for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" and up(d) and apart(d, at) < 450 then why = "The Americans are too close" end end
    if why then
        Doc.sound("poop")
        anounceStuff(why)
        return false
    end
    for i = #player.buildings, 1, -1 do if player.buildings[i] == old then table.remove(player.buildings, i) end end
    deleteRelatedCover(old.cheeseID)
    local clear = W.clear
    W.clear = function() end -- (W.tent makes room for a mission's own: here the houses beside it stay)
    local new = W.tent(at.x, at.y)
    W.clear = clear
    if new then
        m.ownTent = new.cheeseID
        if G.hqCalls then G.hqCalls.open = nil end
        if knows("GARDEN WALLS") then V.wallsRound(new) end
    end
    Doc.sound("buildSound")
    anounceStuff("MOVING HOUSE")
end
ACTS["STRETCHER"] = function(_, m)
    local home, any = tent(m), false
    if not home then return false, "Your tent is gone" end
    for _, d in ipairs(squad()) do
        if d.health > 0 and d.health <= 10 then
            any = true
            d.x, d.y = home.x + randNbr(60) - 30, home.y + randNbr(60) - 30
            d.targetx, d.targety, d.health, d.state, d.pinned, d.noBleed = d.x, d.y, math.min(d.maxHealth, 30), "idle", 0, 0
        end
    end
    if not any then return false, "Nobody is down" end
    return true
end
ACTS["KITCHEN TABLES"] = function(men) return Doc.aim("KITCHEN TABLES", men, "Click where the barricade should stand") end
ON_SPOT["KITCHEN TABLES"] = function(x, y)
    Doc.placed(createBarricade, x, math.max(70, math.min(650, y)))
    Doc.sound("buildSound")
end
ACTS["MINES"] = function(men) return Doc.aim("MINES", men, "Click where the mines should lie") end
ON_SPOT["MINES"] = function(x, y)
    for k = -1, 1 do placeMine(x + randNbr(30) - 15, low(y) + k * 70, "ATMine") end -- (the game's own: they go off under men and vehicles, never your own)
    Doc.sound("mineDrop")
end

-- the nails, small and bright enough to find again
local vanillaDrawState0 = drawState0
function drawState0(...)
    local results = { vanillaDrawState0(...) }
    if type(player) == "table" and player.gameState == 0 then Doc.each(function(m)
        if type(m.nails) ~= "table" or #m.nails == 0 then return end
        local g = love.graphics
        g.push("all") -- (the game has left the picture moved by the camera)
        for _, n in ipairs(m.nails) do
            for _, b in ipairs(n.bits or {}) do
                local dx, dy = math.cos(b[3]) * 4, math.sin(b[3]) * 4
                g.setLineWidth(3) g.setColor(0, 0, 0, 0.7) g.line(n.x + b[1] - dx, n.y + b[2] - dy, n.x + b[1] + dx, n.y + b[2] + dy)
                g.setLineWidth(1.4) g.setColor(0.78, 0.78, 0.74, 1) g.line(n.x + b[1] - dx, n.y + b[2] - dy, n.x + b[1] + dx, n.y + b[2] + dy)
            end
        end
        g.pop()
    end) end
    return unpack(results)
end

return V
