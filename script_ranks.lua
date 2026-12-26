-- =========================================================
-- germanSide: German ranks (step 13d, owner 2026-11-27: "let you cook")
-- 1. Pictures. The game draws your men's rank with nine US pictures, rank_0-8 (the
--    hover card, the portrait bar, the promotion cue: urb_engine ~7975, ~27768,
--    ~14827): chevrons for the men, bars and oak leaves for an officer (rank + 4). On
--    the German side, for the battle draw, they become shoulder straps: the men's we
--    draw (Schütze plain, Gefreiter a chevron, Unteroffizier the silver braid,
--    Feldwebel braid and a pip: the names script_names.lua already gives them), the
--    officers' are the game's own German boards, germRank1-12 (the insignia its
--    officers drop: Leutnant ... Generalfeldmarschall).
-- 2. Your officer climbs the German officer's ladder: his rank (germRank, the field the
--    game already reads: his Tactical order reaches 200 + 50 x rank, massTactical)
--    is 1 + XP/25, Leutnant up to Generalfeldmarschall (11); a promotion is announced.
--    (XP past the game's cap of 100 is kept for him, G.officerXp.)
--    Reaching Generalfeldmarschall earns the officers' ribbons (script_ribbons.lua 301, 302);
--    with the 301 your officers start as Oberleutnant.
--    Higher rank, shorter waits for his Rally and Tactical (cooldown x OFFICER.cooldown).
-- 3. He gives orders like the game's German officers do (urb_engine ~42395): when one of
--    your men dies within 335 + 50 x rank of him, in his sight, he may (d10 < rank + 5,
--    then a wait of d100 - 10 x rank seconds, at least 5): call reinforcements (1 to
--    1 + rank/2 Wehrmacht men, free), steady the men (massUnpin) or order all-round
--    defence (performAllAround, the game's 1 TP order).
-- 4. And the Iron Cross call of the game's German bearers (below, G.IRON_CROSS).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.OWN_OFFICER_RANKS = { "Leutnant", "Oberleutnant", "Hauptmann", "Major", "Oberstleutnant", "Oberst",
    "Generalmajor", "Generalleutnant", "General der Infanterie", "Generaloberst", "Generalfeldmarschall" }
G.OFFICER = { xpPerRank = 25, maxRank = 11, cooldownPerRank = 0.05 }

local function on() return G.active and G.active() and type(player) == "table" end
-- the officer's ladder, orders and Iron Cross call (2-4) are Classic's; a campaign has 1 only
local function ladder() return on() and player.gameType == 1 end

local function ours(d)
    return type(d) == "table" and d.faction == "allied" and d.playerControlled == 1
end

-- ---------------------------------------------------------------- 1. pictures
-- a shoulder strap the size of the game's boards (13 x 35), drawn twice as big and
-- halved so its edges are smooth
local FIELD_GREY = { 0.30, 0.33, 0.27 } -- a shade off the game's Leutnant board (germRank1)
local DARK = { 0.11, 0.12, 0.10 }
local SILVER = { 0.82, 0.83, 0.80 }

local function strap(marks)
    local S = 2
    local w, h = 13 * S, 35 * S
    local canvas = love.graphics.newCanvas(w, h)
    love.graphics.push("all")
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.origin()
    local function rounded(inset, color)
        love.graphics.setColor(color)
        local x, y, ww, hh = inset, inset, w - 2 * inset, h - 2 * inset
        love.graphics.rectangle("fill", x, y + ww / 2, ww, hh - ww / 2)
        love.graphics.circle("fill", x + ww / 2, y + ww / 2, ww / 2)
    end
    rounded(0, DARK)
    if marks.braid then rounded(2 * S, SILVER) end
    rounded(marks.braid and 4 * S or 2 * S, FIELD_GREY)
    -- a lighter middle, like the game's boards
    love.graphics.setColor(FIELD_GREY[1] + 0.08, FIELD_GREY[2] + 0.08, FIELD_GREY[3] + 0.07)
    love.graphics.rectangle("fill", w * 0.38, 8 * S, w * 0.24, h - 12 * S)
    -- the button
    love.graphics.setColor(DARK)
    love.graphics.circle("fill", w / 2, 6.5 * S, 3 * S)
    love.graphics.setColor(0.55, 0.57, 0.52)
    love.graphics.circle("fill", w / 2, 6.5 * S, 2 * S)
    if marks.chevron then -- pointing down, as the Gefreiter's sleeve chevron
        love.graphics.setColor(DARK)
        love.graphics.setLineWidth(5 * S)
        love.graphics.line(2 * S, 17 * S, w / 2, 25 * S, w - 2 * S, 17 * S)
        love.graphics.setColor(SILVER)
        love.graphics.setLineWidth(3 * S)
        love.graphics.line(2.5 * S, 17.5 * S, w / 2, 25 * S, w - 2.5 * S, 17.5 * S)
    end
    if marks.pip then
        love.graphics.setColor(DARK)
        love.graphics.circle("fill", w / 2, 22 * S, 3.4 * S)
        love.graphics.setColor(SILVER)
        love.graphics.circle("fill", w / 2, 22 * S, 2.4 * S)
    end
    love.graphics.pop()
    -- halve it
    local small = love.graphics.newCanvas(13, 35)
    love.graphics.push("all")
    love.graphics.setCanvas(small)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.origin()
    love.graphics.setColor(1, 1, 1, 1)
    canvas:setFilter("linear", "linear")
    love.graphics.draw(canvas, 0, 0, 0, 1 / S, 1 / S)
    love.graphics.pop()
    return love.graphics.newImage(small:newImageData())
end

local pictures -- rank_N -> our picture, made once
function G.rankPictures()
    if pictures == nil then
        local ok, made = pcall(function()
            local p = {
                rank_0 = strap({}),                          -- Schütze
                rank_1 = strap({ chevron = true }),          -- Gefreiter
                rank_2 = strap({ braid = true }),            -- Unteroffizier
                rank_3 = strap({ braid = true, pip = true }), -- Feldwebel
            }
            for i = 4, 8 do p["rank_" .. i] = rawget(_G, "germRank" .. (i - 3)) end -- Leutnant ... Oberstleutnant
            return p
        end)
        pictures = ok and made or false
        if not ok then print("[germanSide] rank pictures failed: " .. tostring(made)) end
    end
    return pictures or nil
end

-- his own rank: germRank without what the Herrenhaus adds while he is in it (script_build.lua:
-- there he counts two ranks higher, for everything the game and we read germRank for)
function G.ownRank(d)
    return (tonumber(d.germRank) or 0) - (tonumber(d.gsManorBonus) or 0)
end

-- the board of your officer's own rank, for the hover card (a line patched into it)
function G.officerBoard(d)
    if not (on() and ours(d) and d.spec == "officer") then return nil end
    local r = G.ownRank(d)
    if r < 1 then return nil end
    return rawget(_G, "germRank" .. math.min(r, G.OFFICER.maxRank))
end

local vanillaDrawState0 = drawState0
function drawState0(...)
    local pics = on() and pictures -- made in love.update, not in the middle of a draw
    if not pics then return vanillaDrawState0(...) end
    local saved = {}
    for name, pic in pairs(pics) do
        saved[name] = rawget(_G, name)
        _G[name] = pic
    end
    local results = { pcall(vanillaDrawState0, ...) }
    for name, pic in pairs(saved) do _G[name] = pic end -- always back, even if the draw failed
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- ---------------------------------------------------------------- 2. officer ranks
-- the rank an officer starts at: Leutnant, or Oberleutnant with the Marschallstab
-- (script_ribbons.lua, ribbon 301), and one rank up per OFFICER.xpPerRank XP from there
function G.officerStartRank()
    local R = G.OFFICER_RIBS
    return (R and G.hasOfficerRib and G.hasOfficerRib(R.marschall)) and 2 or 1
end

function G.officerRankFor(xp)
    local O = G.OFFICER
    return math.max(1, math.min(O.maxRank, G.officerStartRank() + math.floor((tonumber(xp) or 0) / O.xpPerRank)))
end

-- The game holds XP at 100 (sanityCheck, urb_engine ~21331), so the ladder (250 XP to the
-- top) would stop at Oberstleutnant. Our officers keep what giveXp hands out past 100
-- in gsXpOver; their ladder reads the two together.
function G.officerXp(d)
    return math.min(100, tonumber(d.xp) or 0) + (tonumber(d.gsXpOver) or 0)
end

local vanillaGiveXp = giveXp
function giveXp(dude, xp, ...)
    local before = type(dude) == "table" and tonumber(dude.xp)
    if not vanillaGiveXp then return end
    local results = { vanillaGiveXp(dude, xp, ...) }
    if before and tonumber(xp) and ladder() and ours(dude) and dude.spec == "officer" then
        local over = math.max(0, before + xp - 100) - math.max(0, before - 100)
        if over > 0 then dude.gsXpOver = (tonumber(dude.gsXpOver) or 0) + over end
    end
    return unpack(results)
end

local function promote(d)
    local want = G.officerRankFor(G.officerXp(d))
    local had = G.ownRank(d)
    if want <= had then return end -- (never down: a rank, once had, stays)
    d.germRank = want + (tonumber(d.gsManorBonus) or 0)
    if had >= 1 then
        if floatyText then floatyText(d, "Befördert: " .. G.OWN_OFFICER_RANKS[want]) end
        local s = rawget(_G, "playerPromo")
        if s and s.clone then s:clone():play() end
    end
    -- the top: the officers' ribbons (script_ribbons.lua)
    if want >= G.OFFICER.maxRank and G.officerMaxed then G.officerMaxed(d) end
end

-- a fresh Rally / Tactical wait, shortened by his rank (seen as the timer jumping up)
local function hurry(d, field, seen)
    local t = tonumber(d[field])
    if not t then return end
    local last = d[seen]
    if last and t > last + 1 then
        d[field] = t * math.max(0.3, 1 - G.OFFICER.cooldownPerRank * ((tonumber(d.germRank) or 1) - 1))
    end
    d[seen] = d[field]
end

-- your officers' rank names (script_names.lua gives the others)
local vanillaRankTell = soldierRankTell
function soldierRankTell(soldier, ...)
    if on() and ours(soldier) and soldier.spec == "officer" and G.ownRank(soldier) >= 1 then
        return G.OWN_OFFICER_RANKS[math.min(G.ownRank(soldier), G.OFFICER.maxRank)]
    end
    return vanillaRankTell(soldier, ...)
end

-- ---------------------------------------------------------------- 3. orders
-- (OWN_ORDERS, not ORDERS: that is the Americans' officers', script_usOfficers.lua, and for a day it had replaced this list, unreleased:
-- your officers gave no order at all)
G.OWN_ORDERS = { "reinforce", "steady", "allAround" }

function G.officerOrder(officer, kind)
    if kind == "reinforce" then
        if floatyText then floatyText(officer, "Verstärkung nach vorn!") end
        local n = randNbr(1 + math.floor(officer.germRank / 2))
        if G.enlistFree then for _ = 1, n do G.enlistFree("wehr", "rifle") end end
    elseif kind == "steady" then
        if floatyText then floatyText(officer, "Keine Angst, Männer!") end
        if massUnpin then massUnpin(officer) end
    elseif kind == "allAround" then
        if floatyText then floatyText(officer, "Rundumverteidigung!") end
        if performAllAround then performAllAround() end
    end
end

-- one of your men fell: an officer who sees it may give an order
function G.onOwnDeath(dude)
    for _, o in ipairs(player.deployedTroops) do
        local r = tonumber(o.germRank) or 0
        if o ~= dude and ours(o) and o.spec == "officer" and o.dead == 0 and (tonumber(o.health) or 0) >= 10 and r >= 1
            and (o.gsOrderWait or 0) <= 0 and distanceCheck2(o, dude) < 335 + 50 * r
            and (not los2 or los2(o, dude)) and randNbr(10) < r + 5 then
            o.gsOrderWait = math.max(5, randNbr(100) - r * 10)
            G.officerOrder(o, G.OWN_ORDERS[randNbr(#G.OWN_ORDERS)])
            return
        end
    end
end

-- ---------------------------------------------------------------- 4. the Iron Cross call
-- The game's Iron Cross bearers (1 German in 100, ai.lua ~7590): seen by the enemy, every
-- 180 s at most, with (friends around x 10)% odds, shout "Folgt mir, Kameraden!" and give
-- every friend within 200 px the "iron cross" buff (60 s: damage taken -15, damage +10,
-- aim +5) with an Iron Cross over his head. Owner: your officer can do it too. He checks
-- every IRON_CROSS.check seconds while an attacker is within IRON_CROSS.enemyRange; his
-- rank widens the circle (+20 px a rank) and shortens the wait like his other orders.
-- Since 2026-12-26 (owner: "actually grant a Iron Cross save", and its "strength and duration ... determined by rank") a Leutnant's is
-- the game's and one saved bullet, and every rank adds to all of it (G.ironCrossFor):
--                          lasts   damage taken   dealt   aim   bullets that do nothing
--   Leutnant               60 s    -15%           +10%    +5    1
--   Major                  69 s    -23%           +16%    +8    1
--   Oberstleutnant         72 s    -25%           +18%    +9    2
--   Generalfeldmarschall   90 s    -40%           +30%    +15   3
-- The saves are for bullets, a man's or a vehicle's, that got past his cover; not for blasts or fire. They end with the buff. A man
-- has one Iron Cross at a time, the better of two: the game would add them up, and a Marschall calls again before his last one is over.
G.IRON_CROSS = { check = 2, wait = 180, radius = 200, radiusPerRank = 20, enemyRange = 1000,
    time = 60, timePerRank = 3, resist = 15, resistPerRank = 2.5, damage = 10, damagePerRank = 2, aim = 5, aimPerRank = 1,
    saves = 1, ranksPerSave = 4 }

function G.ironCrossFor(rank)
    local C = G.IRON_CROSS
    local more = math.max(1, math.min(G.OFFICER.maxRank, tonumber(rank) or 1)) - 1
    return { buffTimer = C.time + C.timePerRank * more, damageResist = math.floor(C.resist + C.resistPerRank * more + 0.5),
        damageBonus = C.damage + C.damagePerRank * more, skillBonus = C.aim + C.aimPerRank * more }, C.saves + math.floor(more / C.ranksPerSave)
end

local function crossOf(d)
    for _, b in ipairs(type(d.buff) == "table" and d.buff or {}) do if b.buffType == "iron cross" then return b end end
end

-- gsCross: the bullets it still stops
local function award(d, worth, saves)
    if not (buffer and type(d.buff) == "table") then return end
    local cross = crossOf(d)
    if not cross then
        buffer(d, "iron cross")
        cross, d.gsCross = crossOf(d), 0
    end
    for k, v in pairs(cross and worth or {}) do cross[k] = math.max(tonumber(cross[k]) or 0, v) end
    d.gsCross = math.max(tonumber(d.gsCross) or 0, saves)
end

-- a bullet on its way to d. One the Iron Cross stops: one of the game's veteran saves, lent to him for this bullet (their words and
-- sound are the Iron Cross's on this side: script_names.lua, script_voices.lua)
local function underCross(d, hit, ...)
    if not (type(d) == "table" and (tonumber(d.gsCross) or 0) > 0) then return hit(...) end
    if not crossOf(d) then
        d.gsCross = 0
        return hit(...)
    end
    local own = tonumber(d.save) or 0
    d.save = own + 1
    local results = { hit(...) }
    if d.save <= own then d.gsCross = d.gsCross - 1 end
    d.save = own
    return unpack(results)
end

local vanillaSoldierHit = soldierHit -- (by the men's ids)
function soldierHit(shooter, target, ...)
    local i = type(convertedId) == "function" and type(player) == "table" and type(player.deployedTroops) == "table" and convertedId(target)
    return underCross(i and player.deployedTroops[i], vanillaSoldierHit, shooter, target, ...)
end

local vanillaSoldierHit2 = soldierHit2 -- (a vehicle's gun: by their places in the lists)
function soldierHit2(vehicle, target, ...)
    local d = type(player) == "table" and type(player.deployedTroops) == "table" and player.deployedTroops[target]
    return underCross(d, vanillaSoldierHit2, vehicle, target, ...)
end

local function rankFactor(d)
    return math.max(0.3, 1 - G.OFFICER.cooldownPerRank * ((tonumber(d.germRank) or 1) - 1))
end

function G.ironCrossCall(o)
    local C = G.IRON_CROSS
    local radius = C.radius + C.radiusPerRank * ((tonumber(o.germRank) or 1) - 1)
    o.gsCrossWait = C.wait * rankFactor(o)
    local call = G.originalSound and G.originalSound("ironCrossCall") or rawget(_G, "ironCrossCall")
    if call and call.clone then
        local s = call:clone()
        if s.setVolume and stepScale then s:setVolume(stepScale(o)) end
        if s.setPitch then s:setPitch((80 + randNbr(40)) / 100) end
        s:play()
    end
    if checkCue then checkCue(o.x, o.y, 50) end
    local worth, saves = G.ironCrossFor(o.germRank)
    for _, d in ipairs(player.deployedTroops) do
        if ours(d) and d.dead == 0 and (tonumber(d.health) or 0) > 10 and distanceCheck2(o, d) < radius then
            award(d, worth, saves)
            if type(player.iconCue) == "table" then
                player.iconCue[#player.iconCue + 1] = { name = "ironCross", x = d.x, y = d.y, alpha = 255 }
            end
        end
    end
end

-- every few seconds, in a fight: the game's odds, (friends within his circle x 10)%
local function maybeIronCross(o, dt)
    local C = G.IRON_CROSS
    o.gsCrossWait = (o.gsCrossWait or 0) - dt
    o.gsCrossCheck = (o.gsCrossCheck or C.check) - dt
    if o.gsCrossWait > 0 or o.gsCrossCheck > 0 then return end
    o.gsCrossCheck = C.check
    if (tonumber(o.health) or 0) <= 10 then return end
    local radius = C.radius + C.radiusPerRank * ((tonumber(o.germRank) or 1) - 1)
    local friends, foe = 0, false
    for _, d in ipairs(player.deployedTroops) do
        if d ~= o and d.dead == 0 then
            if ours(d) and distanceCheck2(o, d) < radius then friends = friends + 1 end
            if d.faction == "axis" and distanceCheck2(o, d) < C.enemyRange then foe = true end
        end
    end
    if foe and friends > 0 and randNbr(100) < friends * 10 then G.ironCrossCall(o) end
end

local vanillaDeath = death
function death(dude, ...)
    local alive = type(dude) == "table" and dude.dead == 0
    local results = { vanillaDeath(dude, ...) }
    if alive and ladder() and ours(dude) and dude.dead == 1 and type(player.deployedTroops) == "table" then
        G.onOwnDeath(dude)
    end
    return unpack(results)
end

local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    if on() and type(player.deployedTroops) == "table" then
        if pictures == nil and love.graphics and love.graphics.newCanvas then G.rankPictures() end
        for _, d in ipairs(ladder() and player.deployedTroops or {}) do
            if ours(d) and d.spec == "officer" and d.dead == 0 then
                promote(d)
                hurry(d, "skill1Timer", "gsSeen1")
                hurry(d, "skill2Timer", "gsSeen2")
                if not (G.paused and G.paused()) then
                    if d.gsOrderWait then d.gsOrderWait = d.gsOrderWait - (dt or 0) end
                    maybeIronCross(d, dt or 0)
                end
            end
        end
    end
    return unpack(results)
end
