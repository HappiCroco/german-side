-- =========================================================
-- germanSide: the German campaign in co-op (the mnb_coop mod, 1.14.0; owner, 2026-12-24: "the US and
-- German toggle, selecting the unit group ... it opens up like a tab")
-- The co-op keeps a second co-op career for the Germans, with its own squad, map and rank, and asks here
-- for what only this mod knows: the nine units, their men, their portraits, and a player's war: the front and the three
-- missions to choose from, as in a war alone (script_war.lua). The co-op's map and its Hold are the Americans'.
--   G.coopWar.isUnit(id), .name(id)     .enlist(soldier, id)   a recruit becomes that unit's
--   .register(addButton, prefix)        .draw(pick, mine, kept) the UNIT tab
--   .drawFace(card, x, y, size)         a soldier's card in the ready room
--   .war(p)                             his war: day, front, offers, over     .wait(p) three others
--   .result(p, kind, won, level)        a mission over: his front moves       .mission(kind) its name, nil for no such
--   .cleanOffer(o)                      one from the network                  .brief(o, players) for the ready room
--   .drawFront(p), .drawWar(p, opts), .cardButton(i)                          the page
--   .doctrineSheet(p), .cleanDoctrine(t), .outcomes(kind, won), .homeward(soldier), .drawDoctrine(p) ...   script_doctrineCoop.lua
--   .NOT_HERE                         battle conditions the co-op doesn't roll in a German war
-- Every man carries his unit (gsGroup): his looks, guns and roles go by it, whoever commands him.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, P = G.war, G.warPages
local C = {}
G.coopWar = C

-- (told for script_war.lua's own missions, or never used there either)
C.NOT_HERE = { [51] = true, [57] = true, [61] = true, [63] = true, [66] = true, [68] = true, [73] = true, [74] = true }

function C.isUnit(id) return type(id) == "string" and W.UNIT[id] ~= nil end

local NAMES = { wehr = "Wehrmacht", volks = "Volkssturm", vg = "Volksgrenadiers", jager = "Jäger", feld = "Feldgendarmerie",
    fj = "Fallschirmjäger", luft = "Luftwaffe", brand = "Brandenburgers", ss = "SS" }
function C.name(id) return NAMES[id] or NAMES.wehr end

function C.enlist(d, id) W.enlist(d, W.UNIT[id] or W.UNIT.wehr) end

function C.register(add, prefix)
    P.tiles(function(id, x, y, w, h) add(x, y, w, h, prefix .. id, "") end)
end

function C.draw(pick, mine, kept)
    love.graphics.push("all")
    P.drawUnits(pick, function(id)
        return id == mine and "YOURS" or type(kept) == "table" and kept[id] and "WAITING" or nil
    end, true)
    love.graphics.pop()
end

-- card: the co-op's { face = { eyes, nose, mouth, hair }, spec, unit }
function C.drawFace(card, x, y, size)
    local f = card.face
    local img = G.faceCard and G.faceCard({ gsGroup = card.unit, spec = card.spec, tag = "allied", faction = "allied",
        eyes = f[1], nose = f[2], mouth = f[3], hair = f[4] })
    if not img then return false end
    local g = love.graphics
    local _, _, _, a = g.getColor()
    g.push("all")
    g.setBlendMode("alpha", "premultiplied")
    g.setColor(a, a, a, a)
    g.draw(img, x, y, 0, size / img:getWidth())
    g.pop()
    return true
end

-- a player himself, in the lobby: an officer. face: { eyes =, nose =, mouth =, hair = }
function C.drawCommander(face, x, y, size)
    face = type(face) == "table" and face or {}
    return C.drawFace({ unit = "wehr", spec = "officer",
        face = { face.eyes or 1, face.nose or 1, face.mouth or 1, face.hair or 1 } }, x, y, size)
end

-- ---------------------------------------------------------------- the battle, on the host
local function coopBattle() return G.inGermanCampaign() and G.coopProfileOpen and G.coopProfileOpen() == "campaign" end

-- a new field: what the units in it bring. special: a special mission sets up its own tents (W.setField), by
-- the answer: { own =, us = }
local function field(special)
    local here = {}
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled == 1 and d.dead ~= 1 then
            local unit = W.UNIT[d.gsGroup or "wehr"]
            here[unit.hq or "none"] = true
            if unit.faust then W.arm(d, 1, special) end
        end
    end
    local river = player.gainz > 215 and player.gainz < 232 -- (the Roer)
    if special and special.type ~= "drop" then return here end
    if here.own and not river and not special then W.tent(620, 520) end -- (a Paradrop: nobody starts at the near end)
    if here.us and not river then W.tent(math.floor(player.endLine * 0.45), 330) end
end

-- ---------------------------------------------------------------- a player's war (owner, 2026-12-24: "the campaign
-- screen will kinda need to be different": it was the Americans' map until then)
-- p.gsWar on his co-op career, as in a war alone: day, front, three offers. Whoever picks takes one of his; its end
-- moves the front of everyone who was there by the same.
-- Runs fn with p as the global player.
local function as(p, fn, ...)
    local real = player
    player = p
    local r = { pcall(fn, ...) }
    player = real
    if not r[1] then print("[germanSide] co-op war: " .. tostring(r[2])) return nil end
    return unpack(r, 2)
end

-- not in co-op: those with the Americans on your side, or both on the other
local function playable(kind)
    return type(kind) == "string" and W.TYPES[kind] ~= nil and kind ~= "alliance" and kind ~= "turncoat"
end

C.WORDS = { drop = "The Fallschirmjäger jump into the middle of them. Everyone else comes on foot, from behind them." }
function C.words(m) return C.WORDS[m.type] or W.TYPES[m.type].what end
function C.mission(kind)
    if playable(kind) then return W.TYPES[kind].name, C.words({ type = kind }) end
end

-- his war, with today's three for the unit he is with (one a unit: changing it doesn't roll new ones)
function C.war(p)
    local war = p.gsWar
    if type(war) ~= "table" or not tonumber(war.day) or not tonumber(war.front) then
        war = { day = 1, front = W.START }
        p.gsWar = war
    end
    local unit = W.unitOf(p).id
    if not war.over and (war.unit ~= unit or type(war.offers) ~= "table") then
        war.kept = type(war.kept) == "table" and war.kept or {}
        if war.unit and war.offers then war.kept[war.unit] = war.offers end
        war.unit, war.offers = unit, war.kept[unit] or as(p, W.three, war)
        war.kept[unit] = nil
    end
    for _, o in ipairs(type(war.offers) == "table" and war.offers or {}) do o.day, o.wins = war.day, tonumber(war.wins) end -- (who comes goes by the day: W.stage; W.STREAK)
    return war
end

local function newDay(war) war.offers, war.unit, war.kept, war.bc = nil, nil, nil, nil end

-- Three others, as in a war alone: 1 to 3 days, some ground, and his men drill through them. giving: something given back costs the days, 1 (true, a
-- step: script_doctrine.lua Doc.giveBack) or so many (a command ability: script_warBerlin.lua). Returns true and how many days it were
function C.wait(p, giving)
    local war = C.war(p)
    if war.over or war.stand then return false end
    local day = war.day
    if giving then W.pass(war, tonumber(giving) or 1)
    elseif not W.knows("NO HURRY", p) then W.pass(war, W.askDays()) end -- (the Jäger's doctrine)
    if not giving and war.day > day then
        local c = type(rawget(_G, "mnbCoop")) == "table" and mnbCoop.campaign or {}
        local was = c.plainXp
        c.plainXp = true -- (not earned in a battle: at no battle's rate)
        as(p, P.drillMen, war.day - day)
        c.plainXp = was
    end
    war.stand = war.front >= W.END - 1 or nil -- (Berlin: script_warBerlin.lua)
    newDay(war)
    C.war(p)
    return true, war.day - day
end
function C.askWords(p) return W.askWords(C.war(p), p) end

-- a mission over, on the war of one who was there. level: its difficulty (older co-op versions don't say). Returns what
-- to tell him. outcome: what the host worked out for him, with his doctrine and all that happened (script_doctrineCoop.lua Co.outcomes)
function C.result(p, kind, won, level, outcome)
    if not playable(kind) then return nil end
    local war = C.war(p)
    if war.over then return nil end
    local before = war.front
    W.pay(p, tonumber(level) or 2, won)
    local stood = war.stand
    if type(outcome) == "table" then
        G.doctrine.co.apply(war, won, outcome)
        W.afterDay(war, kind, won, before, stood, p) -- (script_warBerlin.lua)
    else
        W.endDay(war, kind, won, level)
    end
    if kind == "berlin" and won then -- (his own men count for his cuff title)
        as(p, function() W.cuffTitle(W.ribbonFor({ type = "berlin" }, type(outcome) == "table" and tonumber(outcome.lost) or 3)) end)
    end
    local news = war.news and ". " .. war.news or "" -- (W.tell: a front that held, a cuff title)
    war.news = nil
    newDay(war)
    C.war(p)
    if war.over then return "Berlin has fallen. The war is lost" end
    if kind == "berlin" and won then return "Berlin holds! The front is at " .. tostring(as(p, W.place, war.front) or "") .. news end
    if war.stand then return "The Americans are in Berlin. One last stand is left" end
    return (war.front < before and "They are pushed back. The front is at " or war.front > before and "They gained ground. The front is at "
        or "The front holds at ") .. tostring(as(p, W.place, war.front) or "") .. news
end

-- an offer that came over the network
function C.cleanOffer(o)
    if type(o) ~= "table" or not playable(o.type) then return nil end
    local function whole(v, lo, hi)
        v = tonumber(v)
        return v and v >= lo and math.floor(math.min(v, hi)) or lo
    end
    local map = whole(o.map, 2, W.END - 1)
    if map > 213 and map < 233 then map = 212 end -- (the Roer)
    return { type = o.type, map = map, level = whole(o.level, 1, #W.LEVELS), us = whole(o.us, 6, 60), day = whole(o.day, 1, 99999), wins = whole(o.wins, 0, 99),
        friend = W.FRIEND_NAMES[o.friend] and W.UNIT[o.friend] and o.friend or "wehr" }
end

-- An offer for so many players: a few more Americans for each past the first (a tank or a lorry more: script_warMissions.lua), and never more than `MOST`.
-- Until 2026-12-29 30% more and no end: a Blitz had 80 men on the field with two players and 100 with three (owner: "a mission that spawns like 60 soldiers,
-- which starts lagging ... I just want to avoid massive infantry spam ... co-op should be harder, but not too hard ... more exciting"). A frame's thinking
-- costs 0.6 ms with 20 soldiers and 3.1 with 80 (BENCH=1 lovec tests/fieldsGame). So: better men instead (W.TEAM.skill, health; who was cut makes the
-- others tougher, m.tough), always somebody special among them and always something that comes from behind or above (script_warLong.lua W.force).
-- (The owner's numbers, the same day: "+5 per player ... 15 to 20% instead of 30 ... instead of 60, we're doing 40 with 3 players". More players are also more
-- bullets and more of them pinned, so skill counts for more than heads.)
C.MORE = 0.15
C.MOST = { 1e9, 34, 40 }
function C.most(m) return m.type == "berlin" and 1e9 or C.MOST[math.max(1, math.min(#C.MOST, m.players or 1))] end -- (Berlin's come in surges)
function C.scaled(o, players)
    local m = {}
    for _, k in ipairs({ "type", "map", "level", "friend", "day", "wins" }) do m[k] = o[k] end
    m.players = math.max(1, tonumber(players) or 1)
    m.us = math.floor((o.us + W.streakMen(m)) * (1 + C.MORE * (m.players - 1)) + 0.5)
    m.us = m.us - W.fewer(m) -- (better men, fewer of them: script_warForces.lua)
    if m.us > C.most(m) then m.tough, m.us = math.min(1, m.us / C.most(m) - 1), C.most(m) end
    return m
end

-- the ready room: name, words, place, date, and the card's four lines
function C.brief(o, players)
    local m = C.scaled(o, players)
    local day, month, year = W.date(m.day or 1)
    return { name = W.TYPES[m.type].name, words = C.words(m), place = W.isBerlin(m) and "BERLIN" or W.place(m.map), rows = P.rows(m),
        date = ("Day %d, %d %s %d"):format(m.day or 1, day, W.MONTHS[month], year) }
end

function C.tile(p) -- the lobby's Campaign tile
    local war = type(p) == "table" and type(p.gsWar) == "table" and p.gsWar
    if not war then return nil end
    return war.over and "The war is lost" or "Day " .. war.day .. ": the front is at " .. W.place(war.front),
        "With the " .. C.name(p.gsUnit) .. ", for as long as you can hold"
end

-- the page: the front at the top right, the three cards from y 146. opts: players, xp(level) the words after the
-- difficulty, off: the button's words when it isn't yours to press.
C.TOP, C.TALL = 146, 520
function C.drawFront(p) love.graphics.push("all") P.frontBar(p, 866, 129, 376) love.graphics.pop() end
function C.drawWar(p, opts)
    local war, list = C.war(p), {}
    if war.over then return end
    for i, o in ipairs(war.offers) do list[i] = C.scaled(o, opts.players) end
    love.graphics.push("all")
    P.cards(list, C.TOP, C.TALL, opts.xp, C.words, opts.off)
    love.graphics.pop()
end
function C.cardButton(i) return P.cardButton(i, C.TOP, C.TALL) end

-- ---------------------------------------------------------------- the missions
-- script_war.lua's own, for everyone's men. The co-op says which one it is (player.coopOp.war: the offer taken, its
-- three conditions, how many players); it lives in the save as player.gsSpecial, and the co-op ends the battle once
-- that says won or lost (a Blitz, a Breakout... are won at the end line, by the game itself).
function C.setMission(op, hq)
    local t, m = W.TYPES[op.type], C.scaled(op, op.players)
    for i = #player.deployedVehicles, 1, -1 do
        if player.deployedVehicles[i].faction == "axis" then table.remove(player.deployedVehicles, i) end
    end
    m.coop, m.hq = true, hq
    player.gsSpecial = m
    local co = G.doctrine.co
    co.begin(m) -- (everybody's doctrine)
    W.setField(m)
    co.start()
    -- (each window at its own men: the host's may be looking at the pilot)
    m.look = {}
    for _, d in ipairs(W.squad()) do
        m.look[d.coopSeat or 1] = m.look[d.coopSeat or 1] or math.max(0, (t.at or 0) - 600)
    end
end

-- ---------------------------------------------------------------- the Paradrop
-- Only the Fallschirmjäger jump (owner, 2026-12-23: "kind of like a link up"). The other players' squads come on foot,
-- all from one side, behind the last of the Americans there: the first from the top edge, the second from the bottom.
C.DROP = { friends = 8, length = 12600, behind = 400, walk = 6 }

-- who comes on foot: script_war.lua's walkers by soldier id, and where each of those players looks at the start
local function onFoot(m, foes)
    local D, jumps, squads, order = C.DROP, {}, {}, {}
    for _, d in ipairs(player.deployedTroops) do -- (a squad's grunts go with it)
        if d.playerControlled == 1 and d.gsGroup == "fj" then jumps[d.coopSeat or 1] = true end
    end
    for _, d in ipairs(player.deployedTroops) do
        local seat = d.coopSeat or 1
        if d.faction == "allied" and d.playerControlled == 1 and d.dead ~= 1 and not jumps[seat] then
            if not squads[seat] then squads[seat] = {} order[#order + 1] = seat end
            table.insert(squads[seat], d)
        end
    end
    if #order == 0 or next(jumps) == nil then return end
    local rows = math.ceil(foes / 8) -- (groups of four, left and right in turn: W.dropZone)
    local x = m.zone + (randNbr(2) == 1 and 1 or -1) * (W.DROP.foes + (rows - 1) * W.DROP.step + D.behind)
    x = math.max(700, math.min(D.length - 300, x))
    local walkers, look = {}, {}
    for k, seat in ipairs(order) do
        local top = k % 2 == 1
        look[seat] = x - 640
        for i, d in ipairs(squads[seat]) do
            walkers[d.id] = { x = x + (i - (#squads[seat] + 1) / 2) * 55 + (k > 2 and 260 or 0), walk = top and -40 or 760,
                y = top and 130 or 590, out = D.walk }
        end
    end
    return walkers, look
end

function C.setDrop(op)
    local D, m, co = C.DROP, C.scaled(op, op.players), G.doctrine.co
    m.coop, m.clock = true, 0
    player.gsSpecial = m
    co.begin(m) -- (everybody's doctrine)
    for i = #player.deployedVehicles, 1, -1 do
        if player.deployedVehicles[i].faction == "axis" then table.remove(player.deployedVehicles, i) end
    end
    local want, foes = W.count(m), {}
    for i = #player.deployedTroops, 1, -1 do
        local d = player.deployedTroops[i]
        if d.faction == "axis" then
            if #foes < want then foes[#foes + 1] = d else table.remove(player.deployedTroops, i) end
        end
    end
    while #foes < want do
        spawnAxisTroops(D.length * 0.6, 100 + randNbr(500), "")
        foes[#foes + 1] = player.deployedTroops[#player.deployedTroops]
    end
    W.strays(foes)
    for _, d in ipairs(foes) do
        W.harden(d, W.LEVELS[m.level])
        W.dress(m, d)
    end
    local more, near, wide = W.knows("WHOLE BATTALION") and G.FJ_STEPS.more or 0, W.DROP.near, W.DROP.wide -- (as script_doctrineFj.lua does it in a war alone)
    for _ = 1, W.friendsFor(m) + more do W.friend("fj", 100, 300) end
    W.dropZone(m, foes, D.length)
    player.miniLine, player.endLine = D.length, 99999 -- (nobody wins this one at the far end; miniLine: script_war.lua)
    local walkers
    walkers, m.look = onFoot(m, #foes)
    if W.knows("CLOSE TOGETHER") then W.DROP.near, W.DROP.wide = G.FJ_STEPS.drop.near, G.FJ_STEPS.drop.wide end
    local ok, err = pcall(W.jump, m, walkers)
    W.DROP.near, W.DROP.wide = near, wide
    if not ok then error(err, 0) end
    co.start()
    if m.look and m.look[1] then player.masterScreenx, player.screenx = m.look[1], m.look[1] end -- (mnb_coop does it for the others)
    anounceStuff(walkers and "Fallschirmjäger, hold the zone! The others, break through to them!" or "Clear the drop zone!")
end

local lastTime
local vanillaUpdate = love.update
function love.update(...)
    local results = { vanillaUpdate(...) }
    local m = type(player) == "table" and player.gameState == 0 and type(player.gsSpecial) == "table" and player.gsSpecial
    if m and not m.won and not m.lost and coopBattle() then
        if m.air then W.inTheAir(m) end
        if player.missionTime ~= lastTime then
            lastTime = player.missionTime
            if m.type ~= "drop" then
                W.second(m)
                return unpack(results)
            end
            m.clock = m.clock + 1
            player.immobility = -240
            if W.dropSecond(m) then m.won = true end
        end
    end
    return unpack(results)
end

local vanillaGo = menu_goButton
function menu_goButton(...)
    local fresh = type(player) == "table" and player.ui_gameStarted ~= 1
    local op = fresh and coopBattle() and type(player.coopOp) == "table" and player.coopOp.war
    op = type(op) == "table" and playable(op.type) and op or nil
    if op and op.type ~= "drop" then player.endLine = W.TYPES[op.type].len end
    local results = { vanillaGo(...) }
    if fresh and type(player) == "table" and player.gameState == 0 and coopBattle() then
        player.gsSpecial, player.gsSeats = nil, nil
        local ok, here = pcall(field, op)
        if not ok then print("[germanSide] the units' field: " .. tostring(here)) end
        if op then
            local err
            if op.type == "drop" then ok, err = pcall(C.setDrop, op)
            else ok, err = pcall(C.setMission, op, ok and here or {}) end
            if not ok then print("[germanSide] the co-op mission: " .. tostring(err)) end
            if player.gsSpecial then player.gsSpecial.casualty = tonumber(player.casualty) or 0 end
        end
    end
    return unpack(results)
end

-- won: the patrols and the sector's ribbon by the card's difficulty, as in a war alone (script_warHonours.lua), not
-- the calendar's
local vanillaPost = postMissionAdmin
function postMissionAdmin(...)
    local m = coopBattle() and type(player.gsSpecial) == "table" and player.gsSpecial
    local won, ribbons = player.ui_mapReset == 1, #player.ribs
    if m and won then W.countPatrols(m) end
    local results = { vanillaPost(...) }
    if m and won and m.map and m.type ~= "berlin" then W.giveRibbon(m, ribbons) end -- (Berlin's: C.result, for everyone who was there)
    return unpack(results)
end

-- the hit squad (condition 56): the game makes its Brandenburgers, here they are British
local vanillaBrandies = makeBrandies
function makeBrandies(...)
    local results = { vanillaBrandies(...) }
    if coopBattle() then
        local n = 0
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "axis" and d.tag == "frie" then
                n = n + 1
                d.tag = "axis"
                G.makeCommando(d, n == 1)
            end
        end
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- a teammate's window
-- His own update doesn't run while he watches: the roles his man can't learn are taken off here.
mnbCoopExtensions = mnbCoopExtensions or {}
local ext = mnbCoopExtensions
ext.watchFrame = ext.watchFrame or {}
ext.watchFrame[#ext.watchFrame + 1] = function()
    if G.inGermanCampaign() then
        G.updateCampaignTexts()
        W.fitTeammatePanel()
        W.hideRoles()
    end
end

return C
