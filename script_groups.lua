-- =========================================================
-- germanSide: what each group does on the field (the infantry tree, plans/steps.md step 20;
-- the groups themselves, their prices and jobs: script_reinforcements.lua)
-- 1. Volkssturm: the game's own Volkssturm rule, mirrored (owner, 2026-12-16: "follow the
--    German rules"): when a German Volkssturm dies, randNbr(100) < 5 brings 4 more from the
--    top or bottom edge, "Volkssturm element has been reinforced!!" and the volksReinf sound
--    (urb_engine.lua:42639). When one of yours dies: 4 free Volkssturm riflemen, the same way.
--    And their trait (the game's unit text: "will mimic the fighting style of nearby friendly
--    troops"; the wiki: "if SS troops are advancing against a squad, Volkssturm may join their
--    assault"): every VOLKS_MIMIC.every s, a Volkssturm man within range of a better man of
--    yours (more skill, not Volkssturm) fights at share of the way to that man's skill, and if
--    that man is advancing (his target well to the right) and the Volkssturm man is idle (at his
--    own target, not selected), a join% chance that he joins the assault, to near the same spot.
-- 2. Luftwaffe: the more airmen alive, the likelier their hold fast spreads. Every
--    LUFT_STEADY.every s: a (perMan x airmen)% chance (at most max) that your men within
--    range of an airman take hold fast.
-- 3. SS: the game's two answers to enemy artillery, for your side.
--    Counter-intelligence (the game's counterIntelTimer in germanArtyPrefire: the barrage
--    falls on its own line): each American barrage has a (perMan x SS)% chance (at most max)
--    to land on the Americans' own line.
--    Counter-battery (the game's counterArtyCheck: shells fired build up a chance of guns
--    answering): every barrage that does fall on you adds up; (perMan x SS x barrages)% (at most
--    max) that your own artillery answers on the American line, then the count starts again.
-- Classic on the German side, not the paradrop or trench modes (as the bar).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

-- chance % per dead man (the game's own is randNbr(100) < 5, really 4%; owner, 2026-12-18: 10,
-- about 0.4 men back per death, so the gamble matters without the squad never running out).
-- below: only while his player has fewer of them than this, counted as he falls (owner, 2026-12-30)
G.VOLKS_REFILL = { chance = 10, men = 4, below = 18 }
G.VOLKS_MIMIC = { every = 2, range = 250, share = 0.5, advance = 150, join = 50, spread = 60 }
G.LUFT_STEADY = { every = 10, perMan = 5, max = 50, range = 250 }
G.SS_INTEL = { perMan = 10, max = 50 }
G.SS_BATTERY = { perMan = 5, max = 60 }

local function on()
    return G.ownReinforcements and G.ownReinforcements() and type(player.deployedTroops) == "table"
end

local function ours(d)
    return type(d) == "table" and d.faction == "allied" and d.playerControlled == 1
end

local function alive(d)
    return (d.dead or 0) == 0 and (tonumber(d.health) or 0) > 0
end

local function sound(name)
    local s = rawget(_G, name)
    if s and s.clone then s:clone():play() end
end

local function count(groupId)
    local n = 0
    for _, d in ipairs(player.deployedTroops) do
        if ours(d) and d.gsGroup == groupId and alive(d) then n = n + 1 end
    end
    return n
end
G.countGroup = count

-- ---------------------------------------------------------------- 1. Volkssturm
local pendingVolks = {} -- (one entry for each four on their way: the co-op player they belong to, or false)
local function playerOf(d) return G.seatOf and G.seatOf(d) or false end -- (script_spoils.lua)

-- four of them for this player (co-op: his seat)
function G.volksReinforce(seat)
    local R = G.VOLKS_REFILL
    local y = randNbr(100) < 50 and 5 or 715
    local made, came = 0, {}
    for _ = 1, R.men do
        local d = G.enlistFree and G.enlistFree("volks", "rifle")
        if d then
            d.y, d.targety = y, randNbr(720)
            if seat then d.coopOwner = seat end
            made = made + 1
            came[made] = d
        end
    end
    if G.maybeFaust then G.maybeFaust("volks", came) end
    if made > 0 then
        sound("volksReinf")
        local announce = G.announceOwn or anounceStuff -- (yours: not the Americans' French Resistance)
        if announce then announce(rawget(_G, "volksTxt") or "Volkssturm element has been reinforced!!") end
    end
    return made
end

local vanillaDeath = death
function death(dude, ...)
    local was = type(dude) == "table" and dude.dead == 0
    local results = { vanillaDeath(dude, ...) }
    if was and dude.dead == 1 and ours(dude) and dude.gsGroup == "volks" and on() then
        local seat, left = playerOf(dude), 0
        for _, d in ipairs(player.deployedTroops) do
            if d ~= dude and ours(d) and d.gsGroup == "volks" and alive(d) and playerOf(d) == seat then left = left + 1 end
        end
        if left < G.VOLKS_REFILL.below and randNbr(100) <= G.VOLKS_REFILL.chance then
            pendingVolks[#pendingVolks + 1] = seat -- made in the update, not in the middle of the game's loop
        end
    end
    return unpack(results)
end

local function dist(a, b)
    return math.sqrt(((tonumber(a.x) or 0) - (tonumber(b.x) or 0)) ^ 2 + ((tonumber(a.y) or 0) - (tonumber(b.y) or 0)) ^ 2)
end

local function idle(d)
    return not d.selected and math.abs((tonumber(d.targetx) or d.x) - d.x) < 20 and math.abs((tonumber(d.targety) or d.y) - d.y) < 20
end

-- one mimic pass; returns how many Volkssturm joined an assault
function G.volksMimic()
    local M = G.VOLKS_MIMIC
    local others, volks = {}, {}
    for _, d in ipairs(player.deployedTroops) do
        if ours(d) and alive(d) and type(d.x) == "number" then
            if d.gsGroup == "volks" and d.spec ~= "officer" then volks[#volks + 1] = d
            elseif d.gsGroup ~= "volks" then others[#others + 1] = d end
        end
    end
    local joined = 0
    for _, v in ipairs(volks) do
        local own = (tonumber(v.skill) or 0) - (v.gsMimic or 0) -- his skill without the last bonus
        local best
        for _, o in ipairs(others) do
            if dist(o, v) <= M.range and (tonumber(o.skill) or 0) > own
                and (not best or (tonumber(o.skill) or 0) > (tonumber(best.skill) or 0)) then best = o end
        end
        local bonus = best and math.floor(((tonumber(best.skill) or 0) - own) * M.share + 0.5) or 0
        v.skill = own + bonus
        v.gsMimic = bonus > 0 and bonus or nil
        if best and idle(v) and (tonumber(best.targetx) or best.x) - best.x >= M.advance and randNbr(100) <= M.join then
            v.targetx = best.targetx + randNbr(M.spread * 2) - M.spread
            v.targety = math.max(20, math.min(700, (tonumber(best.targety) or best.y) + randNbr(M.spread * 2) - M.spread))
            joined = joined + 1
        end
    end
    return joined
end

-- ---------------------------------------------------------------- 2. Luftwaffe
local function holdsFast(d)
    for _, b in ipairs(type(d.buff) == "table" and d.buff or {}) do
        if b.buffType == "hold fast" then return true end
    end
    return false
end

-- one steadying roll; returns how many men took hold fast
function G.luftSteady()
    local S = G.LUFT_STEADY
    local airmen = {}
    for _, d in ipairs(player.deployedTroops) do
        if ours(d) and d.gsGroup == "luft" and alive(d) then airmen[#airmen + 1] = d end
    end
    if #airmen == 0 or type(buffer) ~= "function" then return 0 end
    if randNbr(100) > math.min(S.max, S.perMan * #airmen) then return 0 end
    local steadied, by = 0, nil
    for _, d in ipairs(player.deployedTroops) do
        if ours(d) and d.gsGroup ~= "luft" and alive(d) and type(d.buff) == "table" and not holdsFast(d) then
            for _, a in ipairs(airmen) do
                if math.sqrt((a.x - d.x) ^ 2 + (a.y - d.y) ^ 2) <= S.range then
                    buffer(d, "hold fast")
                    steadied, by = steadied + 1, by or a
                    break
                end
            end
        end
    end
    if by and floatyText then floatyText(by, "Haltet die Stellung!") end
    return steadied
end

-- ---------------------------------------------------------------- 3. SS
local barrages = 0 -- American barrages that fell on you since your guns last answered

local vanillaArty = germanArtyPrefire
function germanArtyPrefire(artyx, artyy, ...)
    local ss = on() and count("ss") or 0
    if ss == 0 then return vanillaArty(artyx, artyy, ...) end
    if randNbr(100) <= math.min(G.SS_INTEL.max, G.SS_INTEL.perMan * ss) and type(axisFrontLine) == "function" then
        sound("callCancelled")
        local announce = G.announceOwn or anounceStuff -- (your SS: not the Americans' Rangers)
        if announce then announce("SS counter-intelligence: the American barrage falls on their own line!") end
        return vanillaArty(axisFrontLine(), artyy, ...)
    end
    local results = { vanillaArty(artyx, artyy, ...) }
    barrages = barrages + 1
    if randNbr(100) <= math.min(G.SS_BATTERY.max, G.SS_BATTERY.perMan * ss * barrages)
        and type(alliedArtyPrefire) == "function" and type(axisFrontLine) == "function" then
        barrages = 0
        alliedArtyPrefire(axisFrontLine(), randNbr(500) + 120)
        local announce = G.announceOwn or anounceStuff
        if announce then announce("SS counter-battery: our guns answer the American artillery!") end
    end
    return unpack(results)
end

function G.ssBarrages() return barrages end

-- ---------------------------------------------------------------- the update
local steadyTimer, mimicTimer = 0, 0
local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    if G.paused and G.paused() then return unpack(results) end
    if on() then
        while #pendingVolks > 0 do G.volksReinforce(table.remove(pendingVolks)) end
        steadyTimer = steadyTimer + (dt or 0)
        if steadyTimer >= G.LUFT_STEADY.every then
            steadyTimer = 0
            G.luftSteady()
        end
        mimicTimer = mimicTimer + (dt or 0)
        if mimicTimer >= G.VOLKS_MIMIC.every then
            mimicTimer = 0
            G.volksMimic()
        end
    else
        pendingVolks, steadyTimer, mimicTimer, barrages = {}, 0, 0, 0
    end
    return unpack(results)
end
