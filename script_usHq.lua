-- =========================================================
-- germanSide: the Americans' headquarters, and the sky over it (plans/us-side.md, steps 4 and 5; with the owner, 2026-12-25)
-- 1. From wave HQ.from a pair of engineers may put up the game's own HQ tent (createMNB2Tent) far in front of your line, a
--    camouflage net over it, one at a time. An officer, a radio operator and two MPs stay in it. It is never announced, and not
--    drawn until you have found it: a man of yours who comes near enough to see it, or your Storch (spotAllEnemies).
--      While it stands, every third wave its radio operator has one more call (script_usMen.lua).
--      Any blast takes it, as any tent of the game: +HQ.tp TP. Or kill its men and stand in it for HQ.hold seconds: +HQ.takeTp
--      TP, you see every American for a minute, and the tent is yours. None again for HQ.again waves.
--    inHQ() is false for an American: the game lets one in a tent call tanks, V-1s and Goliaths (ai.lua:7702). A mortar pit was in
--    the plan too: the game's can't be blown up, and that is what the owner threw their trenches out for. Left out.
-- 2. American air superiority: from wave SKY.from the officer in that tent may call it, only if you have called planes yourself
--    lately. Two fighters cross the field. For SKY.seconds (half as long with a crewed Flak of yours on the field) your Fw 190,
--    Stuka, Storch and Ju 52 are turned back and you get the TP back; the Me 262 is too fast for them (the owner's idea). Their own
--    radio operators call planes only, and twice as often. Take or destroy the tent and it is over at once.
-- Host only in co-op; a teammate's window reads player.gsHq and player.gsSky (what is drawn, the buttons' words).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.HQ = {
    from = 25, chance = 35, again = 10,                      -- which waves; % a wave; waves without one after it is gone
    ahead = { 1800, 2500 }, rows = { 180, 540 }, trees = 130, -- where: px before your line, down the field, clear of trees
    build = 80, near = 70,                                   -- seconds of one man's work (two of them: half)
    every = 3, tp = 5, takeTp = 10, hold = 5, inside = 65, guard = 260, see = 900, spot = 7,
}
G.SKY = {
    from = 50, every = 12, chance = 40, seconds = 70, flak = 0.5,
    planes = 2, within = 8,                                  -- you have called so many planes in so many waves
    calls = { [1] = 2, [4] = 1, [11] = 1, [14] = 2, [13] = 0 }, -- your plane calls (soldier.callID) and their TP; 13: the Me 262
}

local function active()
    return G.active and G.active() and type(player) == "table" and player.gameType == 1 and player.mnb2SubGame ~= 8
        and type(player.deployedTroops) == "table"
end
local function on()
    if not active() then return false end
    local coop = rawget(_G, "mnbCoop")
    return not (type(coop) == "table" and type(coop.battle) == "table" and coop.battle.viewing)
end

local function american(d) return d.faction == "axis" and d.dead == 0 and (tonumber(d.health) or 0) > 10 and not d.gsCaptured end
local function yours(d) return d.faction == "allied" and d.playerControlled == 1 and d.dead == 0 and (tonumber(d.health) or 0) > 10 end
local function far(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function say(d, text) if floatyText then floatyText(d, text) end end
local function announce(text)
    local tell = G.announceOwn or rawget(_G, "anounceStuff")
    if tell then tell(text) end
end
local function sound(name)
    local s = rawget(_G, name)
    if s and s.clone then s:clone():play() end
end
local function wave() return tonumber(player.currentWave) or 0 end
local function later(action, timer, a1, a2)
    local list = player.delayedAction
    list[#list + 1] = { action = action, timer = timer, arg1 = a1 or 0, arg2 = a2 or 0, arg3 = 0, arg4 = 0, arg5 = 0 }
end

-- ---------------------------------------------------------------- 1. where, and who builds it
function G.pickHqSite()
    local H, front = G.HQ, G.ownFrontLine()
    for _ = 1, 40 do
        local x = front + H.ahead[1] + randNbr(H.ahead[2] - H.ahead[1])
        local y = H.rows[1] + randNbr(H.rows[2] - H.rows[1])
        local clear = x < 13500 and not (G.badGround and G.badGround(x, y))
        for _, t in ipairs(clear and player.forest or {}) do
            if type(t.x) == "number" and (t.x - x) ^ 2 + ((tonumber(t.y) or 0) - y) ^ 2 < H.trees ^ 2 then clear = false break end
        end
        for _, b in ipairs(clear and player.buildings or {}) do
            if type(b.x) == "number" and (b.x - x) ^ 2 + ((tonumber(b.y) or 0) - y) ^ 2 < 350 ^ 2 then clear = false break end
        end
        if clear then return x, y end
    end
end

-- the engineers come from behind the place, so they don't walk past it
function G.sendHqTeam()
    if not G.sendEngineers then return false end
    local x, y = G.pickHqSite()
    if not x then return false end
    local before = #player.deployedTroops
    if G.sendEngineers(2, math.min(14000, x + 700)) == 0 then return false end
    for i = before + 1, #player.deployedTroops do
        local d = player.deployedTroops[i]
        d.gsHqJob, d.gsEliteRolled = true, true
        if rawget(_G, "mnbCoop") then d.coopSide = d.coopSide or "R" end
    end
    player.gsHq = { x = x, y = y, stage = "site", wave = wave() }
    return true
end

local function building(id)
    for i, b in ipairs(player.buildings or {}) do if id and b.cheeseID == id then return b, i end end
end

local function staff() -- (its men still alive)
    local list = {}
    for _, d in ipairs(player.deployedTroops) do if d.gsPostX and american(d) then list[#list + 1] = d end end
    return list
end

local function post(d, x, y)
    if not d then return end
    d.gsPostX, d.gsPostY, d.gsEliteRolled = x, y, true
    if rawget(_G, "mnbCoop") then d.coopSide = d.coopSide or "R" end
end

local function newMan(x, y)
    for _ = 1, 5 do
        local before = #player.deployedTroops
        spawnAxisTroops(x, y, "")
        local d = player.deployedTroops[#player.deployedTroops]
        if #player.deployedTroops > before and d.tag == "axis" and (d.spec or "") == "" then return d end
        if #player.deployedTroops > before then table.remove(player.deployedTroops) end
    end
end

function G.raiseHq(hq)
    createMNB2Tent(hq.x, hq.y)
    local tent = player.buildings[#player.buildings]
    tent.gsAmerican, hq.cheese = true, tent.cheeseID
    if type(createMNB2CamNet) == "function" then
        createMNB2CamNet(hq.x, hq.y)
        local net = player.buildings[#player.buildings]
        net.gsAmerican, hq.net = true, net.cheeseID
    end
    hq.stage, hq.wave = "up", wave()
    local x = math.min(14000, hq.x + 500)
    post(G.spawnOfficer and G.spawnOfficer(x, hq.y), hq.x, hq.y - 25)
    local radio = newMan(x, hq.y + 40)
    if radio then
        G.makeRadioman(radio, 1)
        post(radio, hq.x + 25, hq.y + 25)
    end
    for side = -1, 1, 2 do
        local mp = newMan(x, hq.y + side * 80)
        if mp and type(feldefy) == "function" then feldefy(mp) end
        post(mp, hq.x - 95, hq.y + side * 75)
    end
    for _, d in ipairs(player.deployedTroops) do if d.gsHqJob then d.gsHqJob = nil end end -- (engineers like any others now)
end

-- it is gone: its men are soldiers like the rest, and the sky is nobody's
local function endHq()
    for _, d in ipairs(player.deployedTroops) do
        if d.gsPostX then d.gsPostX, d.gsPostY, d.patrolTimer = nil, nil, 0 end
        d.gsHqJob = nil
    end
    player.gsHq, player.gsHqGone = nil, wave()
    if player.gsSky then G.endSky() end
end

function G.findHq(by)
    local hq = player.gsHq
    if not (hq and hq.stage == "up") or hq.seen then return false end
    hq.seen = true
    if by then say(by, "Ein Gefechtsstand! Da vorn!") end
    return true
end

-- what counts up or down every frame stays out of player.gsHq, which co-op sends when it changes
local work = { dug = 0, look = 0, held = 0 }

function G.updateHq(dt)
    local H, hq = G.HQ, player.gsHq
    if type(hq) ~= "table" then return end
    if work.hq ~= hq then work = { hq = hq, dug = 0, look = 0, held = 0 } end
    if hq.stage == "site" then
        local n, there = 0, 0
        for _, d in ipairs(player.deployedTroops) do
            if d.gsHqJob and american(d) then
                n = n + 1
                if not d.gsRout and (tonumber(d.onFire) or 0) == 0 then
                    G.keepPost(d, hq.x + (n == 1 and -35 or 35), hq.y)
                    if far(d, hq) < H.near and (tonumber(d.pinned) or 0) == 0 then there = there + 1 end
                end
            end
        end
        if n == 0 then
            player.gsHq, player.gsHqGone = nil, wave() - H.again + 3 -- (killed on the way: others try in 3 waves)
            return
        end
        work.dug = work.dug + there * dt
        if work.dug >= H.build then G.raiseHq(hq) end
        return
    end
    if not building(hq.cheese) then
        endHq()
        if type(giveTp) == "function" then giveTp(H.tp) end
        announce("The American headquarters is blown up! (+" .. H.tp .. "tp)")
        return
    end
    for _, d in ipairs(staff()) do
        if not d.gsRout and not d.gsRun and (tonumber(d.onFire) or 0) == 0 then G.keepPost(d, d.gsPostX, d.gsPostY) end
    end
    work.look = work.look - dt
    if work.look > 0 then return end
    work.look = 0.5
    local inside, guarded = nil, false
    for _, d in ipairs(player.deployedTroops) do
        if yours(d) then
            local gap = far(d, hq)
            if gap < H.see and not hq.seen and (gap < 200 or not los or los(d.x, hq.x, d.y, hq.y)) then G.findHq(d) end
            if math.abs(d.x - hq.x) < H.inside and math.abs(d.y - hq.y) < H.inside then inside = d end
        elseif american(d) and not d.gsRout and far(d, hq) < H.guard then guarded = true end
    end
    work.held = inside and not guarded and work.held + 0.5 or 0
    if work.held >= H.hold then
        for _, id in ipairs({ hq.cheese, hq.net or false }) do
            local b = building(id)
            if b then b.gsAmerican = nil end
        end
        endHq()
        if type(giveTp) == "function" then giveTp(H.takeTp) end
        if type(spotAllEnemies) == "function" then spotAllEnemies(H.spot) end -- (25 s and 5 for each of these)
        say(inside, "Ihre Karten! Alles da!")
        announce("Their headquarters is yours! (+" .. H.takeTp .. "tp) Their maps show every American.")
    end
end

-- your Storch, or anything else that shows you every American
local vanillaSpotAll = spotAllEnemies
if type(vanillaSpotAll) == "function" then
    function spotAllEnemies(...)
        if on() then G.findHq() end
        return vanillaSpotAll(...)
    end
end

-- an American in a tent has no radio table (tanks, V-1s, Goliaths)
local vanillaInHQ = inHQ
if type(vanillaInHQ) == "function" then
    function inHQ(dude, ...)
        if type(dude) == "table" and dude.faction == "axis" and active() then return false end
        return vanillaInHQ(dude, ...)
    end
end

-- not found yet: the tent and its net are not drawn
local vanillaDrawState0 = drawState0
function drawState0(...)
    local hq = active() and player.gsHq
    if not (type(hq) == "table" and hq.stage == "up" and not hq.seen) then return vanillaDrawState0(...) end
    local all, shown = player.buildings, {}
    for _, b in ipairs(all) do if b.cheeseID ~= hq.cheese and b.cheeseID ~= hq.net then shown[#shown + 1] = b end end
    player.buildings = shown
    local results = { pcall(vanillaDrawState0, ...) }
    player.buildings = all
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- ---------------------------------------------------------------- 2. the sky
function G.skyIsTheirs() return active() and (tonumber(player.gsSky) or 0) > 0 end

local function flakUp()
    for _, v in ipairs(player.deployedVehicles or {}) do
        if v.faction == "allied" and G.flakGun and G.flakGun(v) and (v.dead or 0) == 0 and (tonumber(v.health) or 0) > 0
            and ((tonumber(v.gunner) or 0) > 0 or (tonumber(v.secondTurretGunner) or 0) > 0) then return true end
    end
    return false
end

-- how many planes you have called lately
function G.planesCalled()
    local n = 0
    for _, w in ipairs(type(player.gsPlaneCalls) == "table" and player.gsPlaneCalls or {}) do
        if w <= wave() and wave() - w < G.SKY.within then n = n + 1 end
    end
    return n
end

local function notePlane()
    local list = type(player.gsPlaneCalls) == "table" and player.gsPlaneCalls or {}
    list[#list + 1] = wave()
    while #list > 12 do table.remove(list, 1) end
    player.gsPlaneCalls = list
end

function G.startSky(officer)
    local S = G.SKY
    local flak = flakUp()
    player.gsSky, player.gsSkyWave = math.floor(S.seconds * (flak and S.flak or 1)), wave() -- (whole seconds: co-op sends each change)
    if officer then say(officer, "Get me the Air Corps!!") end
    later("playAxisStrafeSound", 1)
    later("gsStrafePlane", 3, G.ownFrontLine() + 1300, 200)
    later("gsStrafePlane", 3.4, G.ownFrontLine() + 1450, 510)
    local radio = G.roleMen("radio")[1]
    if radio then radio.gsCalls = (tonumber(radio.gsCalls) or 0) + 1 end
    announce("American fighters own the sky for " .. player.gsSky .. " seconds" .. (flak and ", your Flak keeps them short" or "")
        .. ". Only the Me 262 gets through.")
end

function G.endSky()
    player.gsSky = nil
    announce("The American fighters are gone.")
end

local tick = 0
function G.updateSky(dt)
    if not player.gsSky then tick = 0 return end
    tick = tick + dt
    while tick >= 1 and player.gsSky do
        tick = tick - 1
        player.gsSky = player.gsSky - 1
        if player.gsSky <= 0 then G.endSky() end
    end
end

-- The TP go back to the player who paid. In co-op that is whoever's order had the game look for a radio man (it does right before it
-- takes the TP), noted here by the man it found: a radio man in Classic belongs to nobody. (wallet.seat: co-op 1.16.1 and newer;
-- without it the host gets them.)
local payers = {} -- the radio man's id -> the player's seat
local function coopWallet()
    local coop = rawget(_G, "mnbCoop")
    local wallet = type(coop) == "table" and coop.wallet
    return type(wallet) == "table" and type(wallet.with) == "function" and type(wallet.seat) == "function" and wallet or nil
end

local vanillaFindSiggy = findValidSiggy
if type(vanillaFindSiggy) == "function" then
    function findValidSiggy(...)
        local id = vanillaFindSiggy(...)
        local wallet = coopWallet()
        if wallet and id and id ~= 0 then payers[id] = wallet.seat() end
        return id
    end
end

local function refund(soldier, n)
    if n <= 0 then return end
    local wallet = coopWallet()
    if wallet then wallet.with(payers[soldier.id] or 1, G.spendTP, -n) else G.spendTP(-n) end
end

-- your radio man's call went through (script_radio.lua): a plane they catch turns back
local plainRadioCall = G.radioCall
if plainRadioCall then
    function G.radioCall(soldier)
        local cost = type(soldier) == "table" and G.SKY.calls[soldier.callID]
        if not (cost and on()) then return plainRadioCall(soldier) end
        notePlane()
        if cost == 0 or not G.skyIsTheirs() then return plainRadioCall(soldier) end
        refund(soldier, cost)
        say(soldier, "Jabos! Sie drehen ab! (+" .. cost .. " TP)")
        sound("callCancelled")
        return true
    end
end

-- the paradrop's Ju 52: not taken at all
local plainPara = mnb2CallParaButton
if type(plainPara) == "function" then
    function mnb2CallParaButton(...)
        if not G.skyIsTheirs() then return plainPara(...) end
        announce("No paradrop: American fighters own the sky.")
        sound("poop")
        buttoned, mnb2MenuDisplay, justClicked = 1, 0, 1
    end
end

-- what the buttons say while it lasts (their words are globals: script_vehicles.lua TEXTS)
local CAUGHT, FAST = "\nAmerican fighters are up: it would turn back.", "\nAmerican fighters are up: too fast for them."
local WORDS = { mnb2Strafe = CAUGHT, mnb2GroundAttack = CAUGHT, mnb2Scout = CAUGHT, mnb2AirSuperiority = CAUGHT, mnb2CallPara = CAUGHT,
    mnb2Lightning = FAST }
local plainWords = nil
function G.skyWords()
    local want = G.skyIsTheirs()
    if want and not plainWords then
        plainWords = {}
        for name, more in pairs(WORDS) do
            local text = rawget(_G, name)
            if type(text) == "string" then plainWords[name] = text _G[name] = text .. more end
        end
    elseif not want and plainWords then
        for name, text in pairs(plainWords) do if _G[name] == text .. WORDS[name] then _G[name] = text end end
        plainWords = nil
    end
end
if type(mnbCoopExtensions) == "table" and type(mnbCoopExtensions.watchFrame) == "table" then
    table.insert(mnbCoopExtensions.watchFrame, G.skyWords)
end

-- ---------------------------------------------------------------- with the waves
function G.waveHq()
    local H, S, now = G.HQ, G.SKY, wave()
    if now < H.from then player.gsHq, player.gsHqGone, player.gsSky, player.gsSkyWave, player.gsPlaneCalls = nil, nil, nil, nil, nil return end
    local hq = player.gsHq
    if not hq then
        local gone = tonumber(player.gsHqGone)
        if (not gone or gone > now or now - gone >= H.again) and randNbr(100) <= H.chance then G.sendHqTeam() end
        return
    end
    if hq.stage ~= "up" then return end
    local officer, radio
    for _, d in ipairs(staff()) do
        if d.tag == "officer" then officer = d elseif d.gsRole == "radio" then radio = d end
    end
    if radio and now > hq.wave and (now - hq.wave) % H.every == 0 then radio.gsCalls = (tonumber(radio.gsCalls) or 0) + 1 end
    local last = tonumber(player.gsSkyWave)
    if officer and now >= S.from and not player.gsSky and (not last or last > now or now - last >= S.every)
        and G.planesCalled() >= S.planes and randNbr(100) <= S.chance then G.startSky(officer) end
end

local vanillaSpawnWave = spawnMNB2Wave
function spawnMNB2Wave(...)
    local results = { vanillaSpawnWave(...) }
    if on() then G.waveHq() end
    return unpack(results)
end

local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    if on() and player.gameState == 0 and not (G.paused and G.paused()) then
        G.updateHq(dt or 0)
        G.updateSky(dt or 0)
    end
    G.skyWords()
    return unpack(results)
end

return G
