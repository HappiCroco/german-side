-- =========================================================
-- germanSide: the last stand in Berlin, what the war's cuff titles do, and a command ability given back
-- (owner, 2026-12-28: "do the last stand", "a ribbon that increases the odds", "the rank should reset so that the command
-- abilities reset", the ribbons stay)
-- 1. The front at Berlin is no longer the end: one battle of four blitzes is left, no other cards and no day to wait (gsWar.stand). Won,
--    the Americans are thrown back to the Rhine and the war goes on. Lost, the war is over: the same unit starts again with a
--    new commander and new men, and keeps its ribbons (script_war.lua W.again).
-- 2. Ärmelband Berlin: the tier of an ability on offer is rolled with a ten-sided die, 9 and 10 raise it; +1, +2, +3.
-- 3. The cuff titles the war had left without an effect: Festung Brest, Aachen, Ardennen. New ones: Magdeburg, Elbe.
-- 4. The Career page: a click on an ability gives it back for five days (G.abilityBack.DAYS), and three others are offered.
-- The ribbons themselves: script_warRibbons.lua; who gets them: script_warHonours.lua. Loaded last: it wraps what the units'
-- doctrines did to a day's end.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, C, P = G.war, G.coopWar, G.warPages

-- map: the Elbe's last (at 333 the game itself ends a war); back: where the front stands after a win
-- Four blitzes since 2026-12-28 (owner: "Berlin needs to be more challenging ... think of 4 blitzes worth of units in classic mode. The first one could
-- be 29th, the second could be the big red one, and the third could be Rangers"); until then 35 or so in groups of five. The fourth is everything
-- they have left. A blitz comes in surges, `every` seconds apart; the next one `rest` seconds after it is beaten, or `most` seconds after its last men.
W.BERLIN = { map = 331, back = 170, from = 5200, first = 15, surge = 5, every = 11, rest = 20, most = 80, comrades = 5,
    blitzes = {
        { main = "29th", share = 0.30, words = "First blitz: the 29th Division!" },
        { main = "bro", share = 0.26, shermans = 1, words = "Second blitz: the Big Red One, and a Sherman!" },
        { main = "ranger", share = 0.19, words = "Third blitz: Rangers!" },
        { main = "airborne", units = { "ranger", "gunner" }, share = 0.25, shermans = 2, words = "Last blitz: everything they have left!" },
    } }
W.TYPES.berlin = { name = "LAST STAND", levels = { 5, 6 }, us = 50, friends = 10, friend = "volks", len = 9000, front = -20, hold = true, at = 1500,
    blitzes = true, shermans = 3, win = "Back to the Rhine",
    what = "The Americans are in Berlin. Four blitzes, one after the other. Hold the last street until every one of them is down or has run." }

-- whose blitz it is (script_warForces.lua W.force): m.act
function W.berlinForce(m)
    local b = W.BERLIN.blitzes[m.act or 1]
    return { main = b.main, units = b.units or {} }
end

local LAST = W.END - 1
local function coop() return G.coopProfileOpen and G.coopProfileOpen() == "campaign" end

-- ---------------------------------------------------------------- 1. the front at Berlin
local plainThree = W.three
function W.three(war, ...)
    if not war.stand then return plainThree(war, ...) end
    local m = W.offer("berlin", war)
    m.map = W.BERLIN.map
    return { m }
end

local plainOffers = W.makeOffers
function W.makeOffers(...)
    local war = player.gsWar
    if war.stand then war.next = nil end
    local results = { plainOffers(...) }
    if war.stand then war.offers, war.next = W.three(war), nil end -- (no alliance either, and nothing to plan for)
    return unpack(results)
end

-- a day is over: before, stood: the front and whether this was the last stand, from before it
function W.afterDay(war, kind, won, before, stood, p) -- (p: whose war, co-op)
    if kind == "berlin" and stood then
        war.stand, war.over = nil, nil
        if won then war.front = W.BERLIN.back else war.front, war.over = LAST, true end
        return
    end
    war.over = nil
    if not won and war.front > before then
        local grade = G.warRib(55, p) -- (Aachen)
        if grade > 0 and randNbr(100) <= ({ 5, 10, 20 })[grade] then
            war.front = before
            W.tell(war, "Ärmelband Aachen: the front held anyway.")
        end
    end
    war.stand = war.front >= LAST or nil
end

local plainEnd = W.endDay
function W.endDay(war, kind, won, ...)
    local before, stood = war.front, war.stand
    local results = { plainEnd(war, kind, won, ...) }
    if W.ctx then war.over = nil return unpack(results) end -- (co-op: worked out on the host, kept by everyone's own: C.result)
    W.afterDay(war, kind, won, before, stood)
    return unpack(results)
end

local plainWait = W.wait
function W.wait(...)
    local war = player.gsWar
    if not war or war.stand then return false end
    local ok = plainWait(...)
    if ok then war.news = nil end
    if ok and war.front >= LAST then
        war.stand = true
        W.makeOffers()
        ProfileStore.save("saveMNB3.lua", player)
    end
    return ok
end

-- what the missions page says at its foot, until the next day
function W.tell(war, words) war.news = war.news and war.news .. "\n" .. words or words end

function W.isBerlin(m) return type(m) == "table" and m.type == "berlin" end
local function inBerlin()
    return type(player) == "table" and G.inGermanCampaign() and (W.isBerlin(W.mission()) or W.isBerlin(player.gsSpecial))
end
for _, name in ipairs({ "sectorTell", "sectorTell2", "sectorTell3" }) do
    local plain = rawget(_G, name)
    if plain then
        _G[name] = function(...)
            if inBerlin() then return name == "sectorTell" and "Berlin" or "BERLIN" end
            return plain(...)
        end
    end
end

-- the street: ruins on both sides of a lane, between your trench and them
local STREET = { { "achRuins1", 2150, 120 }, { "bigRuin", 2300, 600 }, { "cityBlock", 2850, 170 }, { "achRuins2", 2800, 620 }, { "ruins2", 900, 130 }, { "ruins1", 850, 610 } }
local function build(id, x, y)
    for _, list in ipairs({ G.HOUSES or {}, G.RUINS or {} }) do
        for _, b in ipairs(list) do
            if b.id == id then
                local ok, err = pcall(G.makeGameBuilding, b, x, y)
                if not ok then print("[germanSide] no " .. id .. " in Berlin: " .. tostring(err)) end
            end
        end
    end
end
local plainField = W.setField
function W.setField(m, ...)
    local results = { plainField(m, ...) }
    if m.type == "berlin" then
        -- (what is there by now: the Volkssturm's and the Feldgendarmerie's own HQ tent at 1100, with its walls at 950 and 1250, and FORTRESS
        -- TOWN's bunker and barricades at 1760 and 1870. All gone until 2026-12-28)
        W.clear(600, 920)
        W.clear(1950, 3200)
        for _, h in ipairs(STREET) do build(h[1], h[2], h[3]) end
        anounceStuff("This is Berlin. There is nowhere left to go!")
    end
    return unpack(results)
end

local function sherman(m, k)
    local before = #player.deployedVehicles
    spawnPanzer()
    local v = #player.deployedVehicles > before and player.deployedVehicles[#player.deployedVehicles]
    if v then
        v.x, v.y, v.operationalTimer = W.BERLIN.from + (k - 1) * 350, k % 2 == 1 and 300 or 440, 1200
        v.targetx, v.targety = v.x, v.y
    end
    m.tanks[#m.tanks + 1] = v and v.id or 0
end

-- between two blitzes: a few more of ours, and before the last one a Panzerfaust for whoever has none
local function breathe(m)
    local B, squad = W.BERLIN, W.squad()
    for i = 1, B.comrades do W.friend(m.friend, 900 + randNbr(120), 60 + i * 100) end -- (close behind the trench: from the edge of the field they needed half a minute)
    local fausts = m.act == #B.blitzes - 1
    if fausts then
        local n = 0
        for _, d in ipairs(squad) do if d.dead ~= 1 and (tonumber(d.health) or 0) > 10 and (tonumber(d.lootFaust) or 0) == 0 then n = n + 1 end end
        W.layOut(W.copies("panzerFaust", n), squad, m)
    end
    anounceStuff(B.rest .. " seconds! " .. B.comrades .. " more men are coming up" .. (fausts and ", with Panzerfausts" or ""))
end

-- how many of them come now (script_war.lua W.second, once a second). all: the card's number; m.came: so many are out, m.actMen, m.actCame: of this
-- blitz; m.lastWave: which surge was the last
function W.blitz(m, all, fighting)
    local B = W.BERLIN
    local function begin(act)
        local before, share = 0, 0
        for i = 1, act - 1 do share = share + B.blitzes[i].share end
        before = math.floor(all * share + 0.5)
        m.act, m.actCame, m.dressed, m.special, m.restUntil, m.nextSurge = act, 0, 0, {}, nil, m.clock
        m.actMen = act == #B.blitzes and all - before or math.floor(all * (share + B.blitzes[act].share) + 0.5) - before
        for k = 1, B.blitzes[act].shermans or 0 do sherman(m, k) end
        anounceStuff(B.blitzes[act].words)
    end
    m.tanks = type(m.tanks) == "table" and m.tanks or {}
    if not m.act then
        if m.clock < B.first then return 0 end
        begin(1)
    elseif m.actCame >= m.actMen then
        if m.restUntil then
            if m.clock < m.restUntil then return 0 end
            begin(m.act + 1)
        else
            if fighting <= 2 or m.clock - (m.sent or 0) >= B.most then
                m.restUntil = m.clock + B.rest
                breathe(m)
            end
            return 0
        end
    end
    if m.clock < m.nextSurge then return 0 end
    local n = math.min(W.groupSize(m, B.surge), m.actMen - m.actCame)
    m.actCame, m.came, m.nextSurge = m.actCame + n, (m.came or 0) + n, m.clock + B.every
    if m.act == #B.blitzes and m.actCame >= m.actMen then m.lastWave = m.waves + 1 end
    return n
end

-- their tanks come down the street
local plainSecond = W.second
function W.second(m, ...)
    local results = { plainSecond(m, ...) }
    if m.type ~= "berlin" or m.done or m.failed or type(m.tanks) ~= "table" then return unpack(results) end
    for _, v in ipairs(player.deployedVehicles) do
        for _, id in ipairs(m.tanks) do
            if v.id == id and v.dead ~= 1 and math.abs((v.targetx or v.x) - v.x) < 15 then v.targetx = math.max(W.TYPES.berlin.at + 700, v.x - 450) end
        end
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- 2. and 3. what the cuff titles do
-- the grade (1 plain, 2 silver, 3 gold) of the cuff title whose first ribbon that is; 0 without it
function G.warRib(first, p)
    p = p or player
    local best = 0
    for _, list in ipairs({ type(p.ribs) == "table" and p.ribs or {}, type(p.gsWarRibs) == "table" and p.gsWarRibs or {} }) do
        for _, r in ipairs(list) do if r >= first and r <= first + 2 then best = math.max(best, r - first + 1) end end
    end
    return best
end

-- The tier of each ability on offer. The game rolls a 6 on a six-sided die for each step up (17%); here 9 and 10 on a
-- ten-sided one (20%), and Berlin counts 1 to 3 more numbers.
W.TIER = { die = 10, up = 2, most = 5 }
local plainShuffle = shuffleAbilities
function shuffleAbilities(...)
    local results = { plainShuffle(...) }
    if G.inGermanCampaign() then
        local T = W.TIER
        local up = T.up + G.warRib(317)
        for _, p in ipairs(player.skillPick) do
            p.rarity = 1
            while p.rarity < T.most and randNbr(T.die) > T.die - up do p.rarity = p.rarity + 1 end
        end
    end
    return unpack(results)
end

-- (the game gives the explosions of Festung Brest to Vor Brest, which has its mortars already)
local plainBrest = brestRibDamage
function brestRibDamage(dude, damage, ...)
    if not G.inGermanCampaign() then return plainBrest(dude, damage, ...) end
    return dude.faction == "axis" and damage * (1 + G.warRib(49) / 10) or damage
end

function W.friendHealth() return G.warRib(311) * 10 end -- (Magdeburg)

local plainGifts = W.gifts
function W.gifts(m, friend, at, ...)
    local results = { plainGifts(m, friend, at, ...) }
    local unit = W.UNIT[m.friend] and m.friend or "wehr"
    for i = 1, G.warRib(314) do friend(unit, (at > 0 and at - 60 or 40) + randNbr(60), 180 + i * 90) end -- (Elbe)
    -- Ardennen: after a lost mission a Panther may come along
    local war, grade = player.gsWar, G.warRib(91)
    local lost = type(war) == "table" and type(war.last) == "table" and war.last.won == false
    if grade > 0 and lost and m.type ~= "drop" and randNbr(100) <= grade * 10 then
        spawnSherman() -- (yours: a Panther, script_vehicles.lua)
        anounceStuff("A Panther has joined us!")
    end
    return unpack(results)
end

-- a new war: the ribbons are there from its first day, so its first men get what they give a new man
function W.welcome(p)
    local xp, speed = ({ [0] = 0, 1, 3, 5 })[G.warRib(28, p)], ({ [0] = 0, 1, 3, 5 })[G.warRib(58, p)]
    for i = 1, 6 do
        local d = p.deployedTroops[i]
        if type(d) == "table" then d.xp, d.speed = (tonumber(d.xp) or 0) + xp, (tonumber(d.speed) or 0) + speed end
    end
end

-- ---------------------------------------------------------------- 4. an ability given back
local B = { DAYS = 5 } -- (one day until 2026-12-29. Owner: "getting rid of the command ability should cost like a week and not a day, or 5 days and not one")
G.abilityBack = B

function B.why() -- why not, or nil
    local war = player.gsWar
    if type(war) ~= "table" or not (W.on() or coop()) then return "No war" end
    if war.stand then return "Not at Berlin" end
    if player.ui_gameStarted == 1 or war.mission or war.over or player.gameState == 0 or type(player.coopMission) == "table" then return "Not now" end
end

function B.give(i)
    local s = player.skill[i]
    if not s or (tonumber(s.id) or 0) == 0 or B.why() then return false end
    local war = player.gsWar
    local day = war.day
    if W.on() then
        if not W.wait(B.DAYS) then return false end
        if war.day == day then -- (NO HURRY, the Jäger's: asking for others is free, this isn't)
            W.pass(war, B.DAYS)
            war.stand = war.front >= LAST or nil
            W.makeOffers()
            player.gainz, player.dayz = war.front, war.front
        end
    elseif not C.wait(player, B.DAYS) then
        return false
    end
    for k in pairs(s) do s[k] = nil end
    s.id, s.name, s.rarity, s.use, s.timer = 0, "", 0, 0, 0
    player.skillCredit = (tonumber(player.skillCredit) or 0) + 1
    shuffleAbilities()
    skillCreditCheck()
    G.doctrine.save()
    return true
end

local ok, Career = pcall(require, "includes/careerMenu")
if ok and type(Career) == "table" and Career.buttons and Career.draw then
    local UI = require("includes/trenchUI")
    local sure -- { slot, when }: a first click on it
    local function owned(i) local s = player.skill[i] return s and (tonumber(s.id) or 0) > 0 end
    local function press(i)
        local now = love.timer.getTime()
        if B.why() then return end
        if not (sure and sure[1] == i and now - sure[2] < 4) then sure = { i, now } return end
        sure = nil
        if B.give(i) then
            local s = rawget(_G, "buffSound")
            if s and s.clone then s:clone():play() end
            buttons = {}
        end
    end
    B.press = press
    local plainButtons, plainDraw = Career.buttons, Career.draw
    function Career.buttons(...)
        local results = { plainButtons(...) }
        if G.inGermanCampaign() then
            for _, b in ipairs(buttons) do
                local i = tonumber(tostring(b.label):match("^menu_skill(%d+)$"))
                -- (the game calls every button of the page on every click: each looks for itself whether the mouse is on it)
                if i and owned(i) then b.click = function() if UI.inside(b.X, b.Y, b.width, b.height) then press(i) end end end
            end
        end
        return unpack(results)
    end
    function Career.draw(...)
        local results = { plainDraw(...) }
        if G.inGermanCampaign() and (tonumber(rawget(_G, "assessDetail")) or 0) == 0 then
            love.graphics.push("all")
            for i = 1, 12 do
                local x, y = 909 + (i - 1) % 4 * 80, 163 + math.floor((i - 1) / 4) * 68
                if owned(i) and UI.inside(x, y, 72, 60) then
                    local why = B.why()
                    local asked = sure and sure[1] == i and love.timer.getTime() - sure[2] < 4
                    UI.text(why and "Give it back: " .. why:lower() or asked and "Click again: " .. B.DAYS .. " days pass, the front moves " .. W.daysWords(B.DAYS, player.gsWar)
                        or "Click to give it back: it costs " .. B.DAYS .. " days",
                        908, 438, 314, UI.font(15, true), asked and UI.brass or UI.muted)
                end
            end
            love.graphics.pop()
        end
        return unpack(results)
    end
end

-- ---------------------------------------------------------------- the page at Berlin: what stands beside the one card
function P.lastStand(x, y, w, h)
    local UI = require("includes/trenchUI")
    local grade = G.warRib(317)
    UI.panel(x, y, w, h, { 26, 28, 27, 246 })
    UI.fade(x + 2, y + 2, w - 4, 130, { 99, 23, 20 }, 150)
    UI.text("THE FRONT IS IN BERLIN", x + 30, y + 26, w - 60, UI.font(36), { 247, 245, 238 })
    UI.text("One battle is left: four blitzes, one after the other. There are no other missions and no time to wait.", x + 30, y + 78, w - 60, UI.font(18, true), UI.cream)
    local row = y + 150
    for _, r in ipairs({
        { "WIN", "They are thrown back to the Rhine. Your war goes on, with everything you have." },
        { "LOSE", "The war is over. You start again with a new commander and new men. Your ribbons stay." },
        { "THE CUFF TITLE", "Berlin. Better command abilities at every promotion, in your next wars too. Silver if you lose two men at most, gold if you lose nobody."
            .. (grade > 0 and " You have " .. ({ "the plain one", "silver", "gold" })[grade] .. "." or "") },
    }) do
        UI.line(x + 30, row - 10, x + w - 30, row - 10, { 65, 67, 60 })
        UI.text(r[1], x + 30, row, 170, UI.font(19), UI.brass)
        UI.text(r[2], x + 210, row, w - 240, UI.font(18, true), UI.cream)
        row = row + 92
    end
end

return W
