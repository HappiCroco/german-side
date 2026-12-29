-- =========================================================
-- germanSide: an American HQ in a mission does its job (plans/dates-and-hq.md; owner, 2026-12-28: "bring the ability for the US
-- soldiers to be able to use their HQs, but make them more organized, because they were basically spamming jeeps and half-tracks")
-- What the game does: anybody in a tent picks from a table of 13 (radioProceedures), and while the line is busy (hqCoolDown) every
-- call is a motorbike, our jeep. In a mission that table is off, for men with a radio of their own too.
-- Instead one man in the tent has the radio. Each call answers something he knows about, each comes once, POST.calls says how
-- many by the mission's difficulty:
--   mortars  three or more of you stand close together where an American can see you: shells on that place
--   lorry    half of his men are down: a lorry with a few more
--   m10      you have a tank: a tank destroyer
-- You are told what he asks for, and it takes him POST.call seconds: kill him, pin him or blow up the tent and nothing comes. Another man
-- takes the radio after POST.relief seconds, if one is near. Host only in co-op: it hangs on W.second.
-- m.usHq = { tent = its cheeseID, x, y, man = id, most, used = { kind = true }, n, next, calling = { kind, t, x, y }, silent }
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war

W.POST = {
    chance = 35,                                  -- % of the ordinary missions with an HQ
    calls = { 1, 1, 2, 2, 3, 3 },                 -- by difficulty, EASY to MASTERS
    first = 45, gap = 60, call = 7, relief = 30,  -- seconds
    reach = 900, tent = 60, own = 1500,           -- px: who may take the radio, how near the tent he keeps, tents this near your start are yours
    crowd = 3, close = 250, see = 1300, shells = 3, -- (the game fires one more: 4)
    men = 3,                                      -- in the lorry, and one more for every second level
}
local WORDS = {
    mortars = { "Fire mission, over!", "Their HQ is calling mortars on you. Move!" },
    lorry = { "We need more men up here!", "Their HQ is asking for more men" },
    m10 = { "Get me a tank destroyer!", "Their HQ is calling a tank destroyer" },
}

local function living(d) return d.dead ~= 1 and (tonumber(d.health) or 0) > 10 end
local function american(d) return d.faction == "axis" and living(d) and not d.gsRogue and not d.gsCaptured end
local function yours(d) return d.faction == "allied" and d.playerControlled == 1 and living(d) end
local function far(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
local function byId(id) for _, d in ipairs(player.deployedTroops) do if d.id == id then return d end end end
local function inMission() return W.mission() ~= nil or type(player) == "table" and type(player.gsSpecial) == "table" end

-- the game's table is off in a mission
local vanillaInHQ = inHQ
function inHQ(dude, ...)
    if type(dude) == "table" and dude.faction == "axis" and inMission() then return false end
    return vanillaInHQ(dude, ...)
end

-- a tent that still stands has its floor (what the game's inHQTent looks for)
local function stands(cheese)
    for _, f in ipairs(player.groundType) do
        if f.cheeseID == cheese and f.name == "wood" and f.cover == 15 then return f end
    end
end

-- who can take the radio: a plain rifleman, nearest first
local function operator(post)
    local best, gap = nil, W.POST.reach
    for _, d in ipairs(player.deployedTroops) do
        if american(d) and (d.tag == "axis" or d.gsMain) and (d.spec == nil or d.spec == "") and d.masterSniper ~= 1 and not d.gsUsCommando and far(d, post) < gap then
            best, gap = d, far(d, post)
        end
    end
    return best
end

-- the American tent of the field with men round it (not yours at the start line)
function W.findPost(m)
    local from = (W.TYPES[m.type].at or 0) + W.POST.own
    for _, b in ipairs(player.buildings) do
        local floor = b.name == "tent" and b.x > from and stands(b.cheeseID)
        if floor then
            local post = { tent = b.cheeseID, x = floor.x + floor.width / 2, y = floor.y + floor.length / 2, most = 0, used = {}, n = 0, next = m.clock + W.POST.first }
            if operator(post) then return post end
        end
    end
end

local function man(m, post)
    local d = post.man and byId(post.man)
    if d and american(d) then return d end
    if post.man then
        post.man, post.calling, post.relief = nil, nil, m.clock + W.POST.relief
        return nil
    end
    if post.relief and m.clock < post.relief then return nil end
    d = operator(post)
    if not d then return nil end
    G.makeRadioman(d, 0) -- (his pack and his name: script_usMen.lua; what he does there is Classic's)
    post.man, post.relief = d.id, nil
    return d
end

-- ---------------------------------------------------------------- where there is one
-- The game's maps hardly ever have a tent (4 in 120), so only the SS and the Brandenburgers met one, and "any HQ tent you find"
-- was as good as nothing to the Jäger. One ordinary mission in three has one now. Worked out from the card, as W.force: the
-- same on every PC, and cards already on offer have theirs.
local ORDINARY = { breakout = true, counter = true, blitz = true }
function W.hasPost(m)
    if type(m) ~= "table" or not ORDINARY[m.type] or W.unitOf().hq == "us" or type(m.hq) == "table" and m.hq.us then return false end
    if m.forced and m.forced.post ~= nil then return m.forced.post end
    local h = 11
    local words = table.concat({ "post", m.type, m.map, m.level, tostring(m.friend) }, " ")
    for i = 1, #words do h = (h * 31 + words:byte(i)) % 1000003 end
    for _ = 1, 3 do h = (h * 48271 + 11) % 2147483647 end
    return h % 100 < W.POST.chance
end

local plainField = W.setField
function W.setField(m, ...)
    local results = { plainField(m, ...) }
    if W.hasPost(m) then
        local x = math.floor(player.endLine * 0.6)
        if W.tent(x, 330) then
            local near = {}
            for _, d in ipairs(player.deployedTroops) do if american(d) then near[#near + 1] = d end end
            table.sort(near, function(a, b) return math.abs(a.x - x) < math.abs(b.x - x) end)
            for i = 1, math.min(4, #near) do W.stand(near[i], x + randNbr(300) - 150, 200 + i * 70) end
        end
    end
    return unpack(results)
end

-- the briefing's word on it (beside the prisoners' talk: script_warForces.lua)
local plainRumour = W.rumour
function W.rumour(m, ...)
    return plainRumour(m, ...) .. (W.hasPost(m) and " There is an American HQ out there." or "")
end

-- ---------------------------------------------------------------- what he knows about
-- the thickest crowd of yours that an American can see, where it stands
function W.crowdSeen()
    local P, best, most = W.POST, nil, W.POST.crowd - 1
    for _, d in ipairs(player.deployedTroops) do
        if yours(d) and not (underCamNet and underCamNet(d)) then
            local n, seen = 0, false
            for _, o in ipairs(player.deployedTroops) do
                if yours(o) and far(o, d) < P.close then n = n + 1 end
                if american(o) and far(o, d) < P.see then seen = true end
            end
            if seen and n > most then best, most = d, n end
        end
    end
    return best
end

local function yourTank()
    for _, v in ipairs(player.deployedVehicles) do
        if v.faction == "allied" and (v.armor or 0) >= 2 and (v.health or 0) > 0 and v.abandonned ~= 1 and (v.driver or 0) + (v.gunner or 0) > 0 then return v end
    end
end

-- { kind, x, y } of the call the field asks for now, or nil
function W.postWants(m, post)
    local t, now = W.TYPES[m.type], 0
    for _, d in ipairs(player.deployedTroops) do if american(d) then now = now + 1 end end
    post.most = math.max(post.most, now)
    if not post.used.lorry and not (t.hold or t.waves) and post.most >= 6 and now <= post.most / 2 then return "lorry" end
    local crowd = not post.used.mortars and W.crowdSeen()
    if crowd then return "mortars", crowd.x, crowd.y end
    -- (last: where you have a tank a Sherman of theirs comes anyway, and as the first call it cost two men of six, 2026-12-28)
    if not post.used.m10 and post.n > 0 and yourTank() then return "m10" end
end

-- ---------------------------------------------------------------- what comes
local function drive(spawn)
    local before = #player.deployedVehicles
    spawn()
    if #player.deployedVehicles == before then return nil end
    local v = player.deployedVehicles[#player.deployedVehicles]
    v.x = (player.endLine == 99999 and tonumber(player.miniLine) or player.endLine) + 300 -- (as W.shermans: the game's own place is off this field)
    v.targetx, v.operationalTimer = v.x, 1200
    return v
end

function W.postSend(m, call)
    if (tonumber(player.counterIntelTimer) or 0) > 0 then -- (your intelligence man is on their line)
        anounceStuff("Their HQ gets no answer")
        return
    end
    if call.kind == "mortars" then
        heavyMortars(call.x, call.y, W.POST.shells)
    elseif call.kind == "lorry" then
        local v = drive(spawnOpel)
        if v then
            v.passengers = {}
            for k = 1, W.POST.men + math.floor(m.level / 2) + (m.players or 1) - 1 do v.passengers[k] = 1 end
            m.usHq.lorry = v.id
        end
    else
        drive(spawnStug)
    end
end

-- ---------------------------------------------------------------- once a second, and every frame while he talks
-- by the difficulty; from day 35 on (W.STAGES) one more, there are three to be had
function W.postCalls(m)
    local n = W.POST.calls[m.level]
    return n > 0 and W.stage(m) >= 4 and math.min(3, n + 1) or n
end

local live -- the mission whose operator is on the line
function W.postSecond(m)
    live = nil
    for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" and (tonumber(d.radio) or 0) > 0 then d.radio = 0 end end
    if m.done or m.failed or m.air or m.type == "berlin" or not W.force(m) then return end -- (no Americans of its own: the Uneasy Alliance)
    if m.usHq == nil then m.usHq = W.findPost(m) or false end
    local post, P = m.usHq, W.POST
    if not post then return end
    if post.lorry then -- (empty, it would drive on for ever on a field without an end line)
        for i = #player.deployedVehicles, 1, -1 do
            local v = player.deployedVehicles[i]
            if v.id == post.lorry and #(v.passengers or {}) == 0 and v.x > (tonumber(player.miniLine) or player.endLine) + 350 then
                table.remove(player.deployedVehicles, i)
                post.lorry = nil
            end
        end
    end
    if post.silent then return end
    if not stands(post.tent) then
        post.silent, post.calling = true, nil
        if post.n < W.postCalls(m) then anounceStuff("Their HQ has gone silent") end
        return
    end
    local d = man(m, post)
    if not d then return end
    if far(d, post) > P.tent then
        post.calling = nil
        d.targetx, d.targety = post.x, post.y
        return
    end
    d.targetx, d.targety = d.x, d.y
    if post.calling then
        if (tonumber(d.pinned) or 0) ~= 0 then -- (he starts again when he is up)
            post.calling, post.next = nil, m.clock + 10
            return
        end
        post.calling.t = post.calling.t - 1
        if post.calling.t > 0 then live = m return end
        local call = post.calling
        post.calling, post.used[call.kind], post.n, post.next = nil, true, post.n + 1, m.clock + P.gap
        d.state, d.stateTimer = "idle", 0
        return W.postSend(m, call)
    end
    if post.n >= W.postCalls(m) or m.clock < post.next or (tonumber(d.pinned) or 0) ~= 0 then W.postWants(m, post) return end
    local kind, x, y = W.postWants(m, post)
    if not kind then return end
    post.calling = { kind = kind, t = P.call, x = x, y = y }
    live = m
    floatyText(d, WORDS[kind][1])
    anounceStuff(WORDS[kind][2])
    local s = radioSound:clone()
    s:setVolume(stepScale(d))
    s:play()
end

local plainSecond = W.second
function W.second(m, ...)
    W.postSecond(m)
    return plainSecond(m, ...)
end

-- (held at the handset: when the game's own call runs out it reads its table)
local vanillaUpdate = love.update
function love.update(...)
    local results = { vanillaUpdate(...) }
    if live and type(player) == "table" and player.gameState == 0 and inMission() and live.usHq and live.usHq.calling then
        local d = byId(live.usHq.man)
        if d and american(d) and (tonumber(d.pinned) or 0) == 0 then d.state, d.stateTimer, d.actionTimer = "call", 1, 1 end
    end
    return unpack(results)
end

return W
