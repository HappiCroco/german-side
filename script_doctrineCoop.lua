-- =========================================================
-- germanSide: the doctrine and the HQ calls in co-op (owner, 2026-12-26: "Go ahead and do the 2 and also do the co-op fixes as well")
-- The battle runs on the host, and so does everybody's doctrine. The steps were written for one player, and they stay as they are: each player has a
-- turn, and while it lasts there is only him. W.ctx = { seat, unit, m } says whose it is; then
--   W.on() is true, W.unitOf() is his unit, player.gsWar is his war, W.knows(step) asks his map,
--   W.mission() is the mission with his own notes on it (used actions, held fire, charges...): what he writes is his, what he doesn't have is everybody's,
--   Doc.mine, .squad, .standing are his men, and anounceStuff speaks to him alone.
-- Outside of anybody's turn W.on() is false, as it always was in co-op, and W.knows(step) asks whether one of them knows it: the missions' own rules
-- (script_war.lua, script_warMissions.lua) go by that.
-- A turn begins: for every player each frame and each second (love.update below), when a function of the game is about one of his men (WRAPS), when he
-- presses a button (Doc.ui), and at the end (Co.outcomes).
--   player.gsSeats["2"] = { who, unit, war = { doctrine, day, front, what he carries from mission to mission }, m = his notes }
--     made when the battle begins, from what every player's game has sent the host (the co-op's roster); it goes to the teammates with the rest of
--     `player`, so their windows show their own row of actions from it
--   the mission over: what it means for his war is worked out here, with all that happened in it (Co.outcomes), and carried out on his own save
--     (script_coopWar.lua C.result)
-- Not as in a war alone: nobody's place is filled in co-op, so steps about replacements bring one of the computer's men (Doc.reserve), and the
-- Feldgendarmerie's EXCHANGE gives a new man 50 experience.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, Doc, K, C = G.war, G.doctrine, G.doctrineKit, G.coopWar
local Co = {}
Doc.co = Co
local SEATS = 8

local function mod() local c = rawget(_G, "mnbCoop") return type(c) == "table" and c or {} end
function Doc.coop()
    return type(player) == "table" and player.gameState == 0 and type(player.gsSeats) == "table" and G.inGermanCampaign() and G.coopProfileOpen() == "campaign"
end
function Co.save() if mod().campaign then mod().campaign.save() end end

-- ---------------------------------------------------------------- whose
function Co.mySeat() local s = mod().squad return s and s.mySeat() or 1 end
function Co.seatOf(d)
    if type(d.gsSchmidt) == "number" then return d.gsSchmidt end -- (the Volkssturm's neighbour in the tent)
    local s = mod().squad
    if s then return s.ownerOf(d) end
    return tonumber(d.coopSeat) or 1
end
local function entry(seat) return type(player.gsSeats) == "table" and player.gsSeats[tostring(seat)] or nil end

local contexts = setmetatable({}, { __mode = "k" })
local function context(seat, s)
    local own, shared = s.m, player.gsSpecial
    local c = contexts[s]
    if not c or c.own ~= own or c.shared ~= shared or c.seat ~= seat then
        local mine, all = type(own) == "table" and own or {}, type(shared) == "table" and shared or {}
        c = { seat = seat, own = own, shared = shared, unit = W.UNIT[s.unit] or W.UNIT.wehr }
        c.m = setmetatable({}, { __newindex = mine, __index = function(_, k)
            local v = mine[k]
            if v == nil then return all[k] end
            return v
        end })
        contexts[s] = c
    end
    return c
end

-- fn(...) in that player's turn; without him in the battle: as it is
function Co.with(seat, fn, ...)
    local s = entry(seat)
    if not s then return fn(...) end
    local p, ctx, war = player, W.ctx, player.gsWar
    W.ctx, p.gsWar = context(seat, s), s.war
    local results = { pcall(fn, ...) }
    W.ctx, p.gsWar = ctx, war
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end
function Co.of(d, fn, ...) return Co.with(Co.seatOf(d), fn, ...) end
-- fn(his mission, his seat) for everybody, one after the other. An error of one is printed, the others go on
function Co.turns(fn)
    for seat = 1, SEATS do
        if entry(seat) then
            local p = player
            local camera = { p.screenx, p.screeny, p.masterScreenx, p.masterScreeny }
            local ok, err = pcall(Co.with, seat, function() fn(W.ctx.m, seat) end)
            if not ok then print("[germanSide] player " .. seat .. "'s doctrine: " .. tostring(err)) end
            if seat ~= Co.mySeat() and p.screenx ~= camera[1] then -- (a jump, a way round: his window looks there, not this one)
                if mod().lookSeat then mod().lookSeat(seat, p.screenx) end
                p.screenx, p.screeny, p.masterScreenx, p.masterScreeny = unpack(camera)
            end
        end
    end
end
function Co.anybody(name)
    for _, s in pairs(player.gsSeats) do
        local n = Doc.map(s.unit).byName[name]
        if n and n.built and type(s.war) == "table" and type(s.war.doctrine) == "table" and s.war.doctrine.has[name] == true then return true end
    end
    return false
end
function Co.anyone(unit, step) -- the first player with that unit; step: rather one who has learned it
    local first
    for seat = 1, SEATS do
        local s = entry(seat)
        if s and s.unit == unit then
            if not step or Co.with(seat, W.knows, step) then return seat end
            first = first or seat
        end
    end
    return first
end
function Co.has(d, step) -- his player has learned it
    local seat = Co.seatOf(d)
    return entry(seat) ~= nil and Co.with(seat, W.knows, step) == true
end

-- the buttons: whoever sits at this window, or, on the host, the teammate whose click is being carried out
function Co.remote() return W.ctx ~= nil and W.ctx.seat ~= Co.mySeat() end
function Doc.ui(fn, ...)
    if W.ctx or not Doc.coop() then return fn(...) end
    local s = mod().squad
    return Co.with(s and s.acting or Co.mySeat(), fn, ...)
end
local plainPrompt = Doc.prompt
function Doc.prompt()
    local s = mod().squad
    if W.ctx and Co.remote() and s and s.promptOf then return s.promptOf(W.ctx.seat) end
    return plainPrompt()
end
local plainEach = Doc.each
function Doc.each(fn) if Doc.coop() then return Co.turns(fn) end return plainEach(fn) end

-- SQUAD LEADER: the officers of every player who has the step. "Everybody near your officer" is everybody, teammates' men too (owner, 2026-12-29);
-- a man near two of them is led once
function Doc.leaders()
    local out = {}
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled == 1 and d.spec == "officer" and d.dead ~= 1 and (tonumber(d.health) or 0) > 10 then
            local seat = Co.seatOf(d)
            if entry(seat) and Co.with(seat, W.knows, "SQUAD LEADER") then out[#out + 1] = d end
        end
    end
    return out
end

-- what is said in his turn is for him alone
local plainSay = anounceStuff
function anounceStuff(words, ...)
    if not (W.ctx and Doc.coop()) then return plainSay(words, ...) end
    if W.ctx.seat ~= Co.mySeat() then
        if mod().sayTo then mod().sayTo(W.ctx.seat, tostring(words)) end
        return
    end
    local b = mod().battle
    if b and b.keepHere then return b.keepHere(plainSay, words, ...) end
    return plainSay(words, ...)
end

-- ---------------------------------------------------------------- what a player's own war says (his game sends it with his soldiers)
-- what a mission leaves behind for the next: script_doctrine<Unit>.lua
Co.FLAGS = { "company", "owes", "ourPilot", "flightSchool", "veteran", "plans", "plansFound", "wrongRoad", "talked", "friends", "saved", "prisoners" }
local function flags(from)
    local out = {}
    for _, k in ipairs(Co.FLAGS) do
        local v = type(from) == "table" and from[k]
        if v == true then out[k] = true elseif tonumber(v) and v > 0 then out[k] = math.floor(math.min(tonumber(v), 99)) end
    end
    return out
end
function C.doctrineSheet(p)
    local war, book = p.gsWar, Doc.book(p)
    if not G.inGermanCampaign(p) or not book then return nil end
    local has = {}
    for _, n in ipairs(Doc.mapOf(p).nodes) do if n.kind ~= "trait" and book.has[n.name] then has[#has + 1] = n.name end end
    return { unit = W.unitOf(p).id, earned = book.earned, men = book.men, has = has, day = war.day, front = war.front, flags = flags(war),
        beaten = type(war.last) == "table" and war.last.won == false or nil } -- (his last mission lost: HARD LESSON)
end
-- one from the network: only steps that hold together and that his points pay for (nothing at all if they don't)
function C.cleanDoctrine(t)
    if type(t) ~= "table" or not W.UNIT[t.unit] then return nil end
    local function whole(v, lo, hi) v = tonumber(v) return v and v >= lo and math.floor(math.min(v, hi)) or lo end
    local map, named, has, spent = Doc.map(t.unit), {}, {}, 0
    local day = whole(t.day, 1, 99999)
    local earned = whole(t.earned, 0, Doc.most({ day = day }, 13)) -- (the most any rank allows)
    for i, name in ipairs(type(t.has) == "table" and t.has or {}) do if i <= 200 and type(name) == "string" then named[name] = true end end
    local reached = { [map.root] = true }
    for _ = 1, #map.nodes do
        local more = false
        for _, n in ipairs(map.nodes) do
            if not reached[n] and named[n.name] and n.built and not (n.other and reached[n.other]) then
                if Doc.holds(n, reached) then reached[n], has[n.name], spent, more = true, true, spent + n.cost, true end
            end
        end
        if not more then break end
    end
    if spent > earned then has, spent = {}, 0 end
    return { unit = t.unit, earned = earned, men = whole(t.men, 0, 1e5), has = has, spent = spent, day = day, front = whole(t.front, 5, W.END - 1), flags = flags(t.flags),
        beaten = t.beaten == true or nil }
end

-- ---------------------------------------------------------------- a battle begins
local function copy(t) local out = {} for k, v in pairs(t) do out[k] = v end return out end
local function here() -- the seats with men in this battle
    local seats = {}
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled == 1 then
            local seat = Co.seatOf(d)
            if seat then seats[seat] = true end
        end
    end
    return seats
end
local function join(seat)
    local c = mod().campaign
    local d = c and c.doctrineOf and c.doctrineOf(seat)
    if not d then return nil end
    local war = copy(d.flags)
    war.doctrine, war.day, war.front = { earned = d.earned, has = copy(d.has), men = d.men, raised = true }, d.day, d.front
    war.last = { won = not d.beaten, front = d.front }
    player.gsSeats[tostring(seat)] = { who = c.personIn and c.personIn(seat) or nil, unit = d.unit, war = war, m = {} }
    return player.gsSeats[tostring(seat)]
end
-- (m: the mission, before its ground is laid out) The Americans' answer: for the points spent, the players' average. What one player's step takes off
-- (THEIR PLANS, HE TALKED), it takes off for all
function Co.begin(m)
    player.gsSeats = {}
    local answers, less, n = 0, 0, 0
    for seat in pairs(here()) do
        if join(seat) then
            Co.with(seat, function()
                local answer = Doc.answer(player)
                answers, n = answers + answer, n + 1
                less = less + answer - (W.answered({ us = 1000 }).us - 1000)
            end)
        end
    end
    if n > 0 then m.us = math.min(C.most(m), math.max(4, m.us + math.floor(answers / n + 0.5) - less)) end
end
function Co.start() Co.turns(function(own) Doc.start(own) end) end

-- somebody who comes in later, or is back in another seat
local function arrivals()
    local c = mod().campaign
    for seat in pairs(here()) do
        local s, who = entry(seat), c and c.personIn and c.personIn(seat) or nil
        if not s or who and s.who and s.who ~= who then
            local old
            for k, o in pairs(player.gsSeats) do if who and o.who == who then old = k end end
            if old then
                player.gsSeats[tostring(seat)], player.gsSeats[old] = player.gsSeats[old], s
            elseif join(seat) then
                Co.with(seat, function() Doc.start(W.ctx.m) end)
            end
        end
    end
end

-- ---------------------------------------------------------------- while it is fought (the host)
local function battle()
    if not Doc.coop() or mod().battle and mod().battle.viewing then return nil end
    local m = player.gsSpecial
    return type(m) == "table" and m.clock and not m.won and not m.lost and m or nil
end
local function frame(own, seat)
    if type(own.used) ~= "table" then return end
    G.hqCalls.take()
    Doc.aimed(own)
    if W.knows("STEADY HANDS") then Doc.steady() end
    for _, fn in ipairs(Doc.hooks.frame) do fn(own) end
    if type(entry(seat).m.air) == "table" then W.inTheAir(own) end -- (his squad jumps: script_doctrineKit.lua K.jump)
end
local function second(own)
    Doc.second(own)
    G.hqCalls.second(own)
    if (tonumber(own.reserve) or 0) <= 0 then return end
    local men = Doc.standing()
    for _, d in ipairs(Doc.six()) do
        if d.dead == 1 and not d.gsReplaced and own.reserve > 0 and #men > 0 then
            d.gsReplaced, own.reserve = true, own.reserve - 1
            local x, y = K.middle(men)
            if W.knows("SHORT WAY") or W.knows("THE NEXT ONE") then x = math.max(320, x - 60) else x = 60 end
            W.friend(W.unitOf().id, x, K.low(y + 40))
        end
    end
end

-- between battles, on everybody's own game: a man who is new here (DRILL, OLD HANDS, PICK ONE, and the veteran of SIX AGAIN)
local wait = 0
local function own(fn, ...) -- in the turn of the one whose save it is
    local ctx = W.ctx
    W.ctx = nil
    W.ctx = { seat = "own", unit = W.unitOf(player) }
    local results = { pcall(fn, ...) }
    W.ctx = ctx
    if not results[1] then print("[germanSide] a new man: " .. tostring(results[2])) end
    return unpack(results, 2)
end
local function home(dt)
    wait = wait - (tonumber(dt) or 0)
    if wait > 0 then return end
    wait = 0.5
    if type(player) ~= "table" or player.gameState == 0 or not G.inGermanCampaign() or G.coopProfileOpen() ~= "campaign" then return end
    if mod().campaign.guest or type(player.coopMission) == "table" or type(player.gsWar) ~= "table" or type(player.deployedTroops) ~= "table" then return end
    local any = false
    for i = 1, 6 do
        local d = player.deployedTroops[i]
        if type(d) == "table" and d.gsNew and d.dead ~= 1 then
            any = true
            own(function()
                if player.gsWar.veteran then
                    player.gsWar.veteran = nil
                    Doc.school(d, 50)
                end
                if W.knows("DRILL") then Doc.school(d, 20) end
                for _, fn in ipairs(Doc.hooks.newman) do fn(d) end
            end)
            d.gsNew = nil
        end
    end
    if any then Co.save() end
end
local plainEnlist = C.enlist
function C.enlist(d, id) -- (FRESH CRATES, HUNTING RIFLES: a recruit's gun)
    if type(player.gsWar) == "table" and not W.ctx and W.unitOf(player).id == id then return own(plainEnlist, d, id) end
    return plainEnlist(d, id)
end

local lastTime
local vanillaUpdate = love.update
function love.update(dt, ...)
    if battle() then Co.turns(frame) end
    local results = { vanillaUpdate(dt, ...) }
    if battle() then
        if player.missionTime ~= lastTime then
            lastTime = player.missionTime
            arrivals()
            Co.turns(second)
        end
    else home(dt) end
    return unpack(results)
end

-- ---------------------------------------------------------------- it is over
-- for every player in it, by seat: how far his front moves and what he takes along to the next mission
function Co.outcomes(kind, won)
    local out = {}
    if type(player) ~= "table" or type(player.gsSeats) ~= "table" or not W.TYPES[kind] then return out end
    for _, s in pairs(player.gsSeats) do if type(s.war) ~= "table" then return out end end
    Co.turns(function(_, seat)
        local war = player.gsWar
        local before = war.front
        W.endDay(war, kind, won)
        local lost = 0 -- (of his men: the cuff title of Berlin)
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "allied" and d.playerControlled == 1 and Co.seatOf(d) == seat and (d.dead == 1 or (tonumber(d.health) or 0) <= 0) then lost = lost + 1 end
        end
        out[seat] = { move = war.front - before, flags = flags(war), men = war.doctrine.men, lost = lost }
    end)
    player.gsSeats = nil
    return out
end
C.outcomes = Co.outcomes
-- ... on his own war
function Co.apply(war, won, o)
    local move = tonumber(o.move) or 0
    war.last = { won = won, front = war.front }
    war.front, war.day = math.max(5, war.front + math.max(-60, math.min(60, math.floor(move)))), war.day + 1
    W.streak(war, won)
    war.mission, war.offers = nil, nil
    if war.front >= W.END then war.front, war.over = W.END - 1, true end
    local kept = flags(o.flags)
    for _, k in ipairs(Co.FLAGS) do war[k] = kept[k] end
    if type(war.doctrine) == "table" and tonumber(o.men) then war.doctrine.men = math.floor(tonumber(o.men)) end
end

-- a soldier goes home: what the doctrine put on him for the battle stays there (it is put on again for the next)
function C.homeward(d)
    if type(d) ~= "table" then return d end
    local food, charm = tonumber(d.gsFood) or 0, tonumber(d.gsCharm) or 0
    if food ~= 0 then
        d.maxHealth = math.max(20, (tonumber(d.maxHealth) or 100) - food)
        if (tonumber(d.health) or 0) > d.maxHealth then d.health = d.maxHealth end
    end
    if charm ~= 0 then d.maxSave, d.save = math.max(0, (tonumber(d.maxSave) or 0) - charm), math.max(0, (tonumber(d.save) or 0) - charm) end
    for i = #(type(d.buff) == "table" and d.buff or {}), 1, -1 do
        if type(d.buff[i]) == "table" and (d.buff[i].buffType == "gsDoctrine" or d.buff[i].gsLift) then table.remove(d.buff, i) end
    end
    if d.gsTrade then d.spec, d.gsTrade = d.gsTrade ~= "none" and d.gsTrade or "", nil end -- (SECOND TRADE)
    for _, k in ipairs({ "gsFood", "gsCharm", "gsTied", "gsUpAt", "gsSpared", "gsDevil", "gsFellAt", "gsReplaced", "gsPlate", "gsHqCall", "gsTradeGun" }) do d[k] = nil end
    return d
end

-- ---------------------------------------------------------------- the DOCTRINE tab (the co-op's lobby draws its bar round it)
local Page = G.warPages.doctrine
local function as(p, fn, ...)
    local real = player
    player = p
    local results = { pcall(fn, ...) }
    player = real
    if not results[1] then print("[germanSide] the doctrine's tab: " .. tostring(results[2])) return nil end
    return unpack(results, 2)
end
function C.registerDoctrine(add)
    add(38, 673, 208, 39, "coopDoctrineBack", "")
    add(0, 82, 1280, 586, "coopDoctrineMap", "")
    add(254, 668, 1026, 52, "coopDoctrineMap", "")
end
function C.openDoctrine(p) as(p, function() C.war(p) Doc.book(p) Page.open() end) end
function C.drawDoctrine(p) love.graphics.push("all") as(p, Page.draw, "BACK") love.graphics.pop() end
function C.doctrineClick(p, x, y) return as(p, Page.click, x, y) end
function C.doctrineWaits(p) return as(p, function() C.war(p) return Page.waits() end) == true end -- (points to spend: a star at the tab)
function C.doctrineWords(p) -- "14 points in 7 steps"
    return as(p, function()
        local _, spent = Doc.points(p)
        local n = 0
        for _, s in ipairs(Doc.mapOf(p).nodes) do if s.kind ~= "trait" and W.knows(s.name, p) then n = n + 1 end end
        return n > 0 and spent .. " points in " .. n .. (n == 1 and " step" or " steps") or "no steps yet"
    end)
end
function C.doctrineShown(fn) Page.coop = fn end

-- ---------------------------------------------------------------- the game's functions that are about one man: his player's turn
local function troop(id) return player.deployedTroops[convertedId(id)] end
local function nth(i) return player.deployedTroops[i] end
local function owner(d)
    if type(d) ~= "table" or d.faction ~= "allied" then return nil end
    if d.playerControlled ~= 1 and type(d.gsSchmidt) ~= "number" then return nil end
    return Co.seatOf(d)
end
local function either(a, b) return owner(a) or owner(b) end
local function thrower(by) -- (the game passes on the man, a note about him, or his number)
    if type(by) == "table" then by = by.id end
    return tonumber(by) and tonumber(by) > 0 and owner(troop(by)) or nil
end
local WRAPS = {
    exploDamageCheck = function(d) return owner(d) end, blastSave = function(d) return owner(d) end, death = function(d) return owner(d) end,
    giveXp = function(d) return owner(d) end, slowedDown = function(d) return owner(d) end, soldierAI = function(d) return owner(d) end,
    zooking2 = function(d) return owner(d) end, zooking3 = function(d) return owner(d) end, destroyClosestEntanglement = function(d) return owner(d) end,
    savedByCover = either, cqc = either, bcDetectBonus = function(d) return owner(d) end,
    soldierHit = function(a, b) return either(troop(a), troop(b)) end, soldierMissed = function(a, b) return either(troop(a), troop(b)) end,
    soldierHit2 = function(_, i) return owner(nth(i)) end,
    weaponFiring = function(i) return owner(nth(i)) end, throwFrag = function(i) return owner(nth(i)) end, throwAtGrenade = function(i) return owner(nth(i)) end,
    fragBlast = function(_, _, _, by) return thrower(by) end, atGrenadeBlast = function(_, _, _, by) return thrower(by) end,
    bazookaHit = function(_, _, _, by) return thrower(by) end, shrekHit = function(_, _, _, by) return thrower(by) end,
    -- (planes come seconds after the call, whoever called them: the Luftwaffe's own steps about them)
    alliedStrafe = function() return Co.anyone("luft", "SECOND PASS") end, alliedBomb = function() return Co.anyone("luft", "SIRENS") end,
}
local function wrap(name, whose)
    local plain = _G[name]
    if type(plain) ~= "function" then return end
    _G[name] = function(...)
        if type(player.gsSeats) ~= "table" or not Doc.coop() then return plain(...) end
        local seat = whose(...)
        if not seat or W.ctx and W.ctx.seat == seat then return plain(...) end
        return Co.with(seat, plain, ...)
    end
end
for name, whose in pairs(WRAPS) do wrap(name, whose) end
local plainDrill = G.gunDrill
function G.gunDrill(d) if Doc.coop() and owner(d) then return Co.of(d, plainDrill, d) end return plainDrill(d) end
-- (no mine goes off under them, SS: whoever has it running)
local plainMines = mineCheck
function mineCheck(...)
    if not Doc.coop() then return plainMines(...) end
    local own_
    Co.turns(function(m, seat) if m.gapRun and player.missionTime < m.gapRun then own_ = own_ or seat end end)
    if own_ then return Co.with(own_, plainMines, ...) end
    return plainMines(...)
end
-- the end of a mission is nobody's: the game decides on it somewhere inside its soldiers' minds
for _, name in ipairs({ "postMissionAdmin", "menu_goButton" }) do
    local plain = _G[name]
    _G[name] = function(...)
        local ctx = W.ctx
        W.ctx = nil
        local results = { pcall(plain, ...) }
        W.ctx = ctx
        if not results[1] then error(results[2], 0) end
        return unpack(results, 2)
    end
end

-- ---------------------------------------------------------------- the co-op mod is told
mnbCoopExtensions = mnbCoopExtensions or {}
local ext = mnbCoopExtensions
ext.hudLabels = ext.hudLabels or {}
local labels = ext.hudLabels
labels[#labels + 1] = { pattern = "^gsDoctrineOpen$", isLocal = true }   -- (which page of the row shows: every window's own)
labels[#labels + 1] = { pattern = "^gsDoctrineAct%d+$", isLocal = false } -- (an action: the host, in his turn)
labels[#labels + 1] = { pattern = "^gsHqList$", isLocal = true }
labels[#labels + 1] = { pattern = "^gsHqCall%d+$", isLocal = false }
ext.clientRelease = function(x, y, button) return G.hqCalls.release(x, y, button) == true end -- (a right click on a tent opens its list)

return Co
