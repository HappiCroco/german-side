-- =========================================================
-- germanSide: how the computer's soldiers beside you behave in a mission (owner, 2026-12-28: "They keep on getting on top of my soldiers. They don't
-- push forward when they're meant to. I kind of like the mechanic of them following the player, but at the same time, it becomes a punishment")
-- Until then each was sent to anywhere between 160 px behind and 100 px in front of your first man, whoever stood there; the game takes 5% off a
-- man's aim for everybody within 20 px of him, and one grenade got them all.
--   room   nobody stands where a man of yours stands or walks to; if you come to him, he makes room
--   lane   not right in front of your men either, and in cover where there is some
--   push   every second one goes ahead, from cover to cover, towards the nearest Americans; the others stay level with you
--   hold   in a trench or a farm they spread out along it, and nobody goes ahead
-- In place of W.friendsFollow (script_war.lua), and after its W.pushOn in a Blitz. Host only in co-op, as everything that hangs on W.second.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war

W.FRIEND_AI = {
    room = 46, apart = 38,             -- px kept from your men, and from each other
    ahead = { 90, 360 }, level = { -170, 40 }, leash = 500, run = 1.4, -- px from your first man: who goes ahead, who stays level, how far anybody may be
    stop = 230, know = 1150,           -- px before an American where one stops; how far ahead they know of them
    lane = 42, far = 430,              -- half the width and the length of the strip before a man of yours that is his to shoot through
    tries = 18, rest = 6,              -- places looked at for one step; s between two of them
}

local function living(d) return d.dead ~= 1 and (d.health or 0) > 10 end
local function mine(d) return d.faction == "allied" and d.playerControlled == 1 end
local function far(a, x, y) return math.sqrt((a.x - x) ^ 2 + (a.y - y) ^ 2) end
local function mission() return not W.on() and type(player.gsSpecial) == "table" and player.gsSpecial or W.mission() end
local function charges(d) return (tonumber(d.gsAttack) or 0) > (tonumber(player.missionTime) or 0) end -- (the Volksgrenadiers' HURRAH!: he runs on)
local SHOOTS = { aim = true, fire = true, proneAim = true, proneFire = true }

local function field()
    local men, friends, foes = {}, {}, {}
    for _, d in ipairs(player.deployedTroops) do
        if living(d) and d.y < 2000 then
            if mine(d) then men[#men + 1] = d
            elseif d.faction == "axis" then foes[#foes + 1] = d
            elseif d.faction == "allied" and (d.gsWarMan or d.gsGuardX) and not d.gsBehind and not d.gsSchmidt and not d.gsSafe then friends[#friends + 1] = d end
        end
    end
    return men, friends, foes
end

-- the ground at a place: its cover in percent, or nil where nobody can stand
local function ground(x, y)
    for _, r in ipairs(player.rocks or {}) do if (r.x - x) ^ 2 + (r.y - y) ^ 2 < (55 * (tonumber(r.size) or 10) / 10) ^ 2 then return nil end end
    local best = 0
    for _, f in ipairs(player.groundType) do
        local cover = tonumber(f.cover) or 0
        if cover > best then
            local wide = tonumber(f.width) or 0
            if wide > 0 and x > f.x and x < f.x + wide and y > f.y and y < f.y + (tonumber(f.length) or 0)
                or (tonumber(f.radius) or 0) > 0 and (f.x - x) ^ 2 + (f.y - y) ^ 2 < f.radius ^ 2 then best = cover end
        end
    end
    return best
end

-- how bad a place is for d, the lower the better
local function cost(d, x, y, men, friends)
    local A = W.FRIEND_AI
    local cover = ground(x, y)
    if not cover then return 1e9 end
    local n = far(d, x, y) * 0.35 - math.min(cover, 75) * 2
    for _, o in ipairs(men) do
        local tx, ty = o.targetx or o.x, o.targety or o.y
        local near = math.min(far(o, x, y), math.sqrt((tx - x) ^ 2 + (ty - y) ^ 2))
        if near < A.room then n = n + 900 - near * 5 end
        if x > o.x and x - o.x < A.far and math.abs(y - o.y) < A.lane then n = n + 110 end
    end
    for _, o in ipairs(friends) do
        if o ~= d then
            local near = math.min(far(o, x, y), math.sqrt(((o.targetx or o.x) - x) ^ 2 + ((o.targety or o.y) - y) ^ 2))
            if near < A.apart then n = n + 600 - near * 5 end
        end
    end
    return n
end

local function pick(d, x1, x2, y1, y2, men, friends)
    local bx, by, best
    for _ = 1, W.FRIEND_AI.tries do
        local x, y = x1 + randNbr(math.max(1, math.floor(x2 - x1))), y1 + randNbr(math.max(1, math.floor(y2 - y1)))
        local n = cost(d, x, y, men, friends)
        if not best or n < best then bx, by, best = x, y, n end
    end
    return bx, by, best
end
local function send(d, x, y, clock)
    d.targetx, d.targety, d.gsStep = math.max(60, x), math.max(40, math.min(680, y)), clock
end

-- Who has fallen behind runs, without a pause, and faster than he walks beside you. (They took small steps and waited for the next order after each, the
-- old rule's and this file's first one: on average the FIRST of them was 500 px behind a squad that kept going.) lo, hi: where he should be
local function run(d, on)
    if on and not d.gsWalk then d.gsWalk, d.speed = d.speed, d.speed * W.FRIEND_AI.run
    elseif not on and d.gsWalk then d.speed, d.gsWalk = d.gsWalk, nil end
end
local function catchUp(d, lo, hi, men, friends, clock)
    local behind = lo - d.x
    run(d, behind > 200)
    if behind <= 120 or d.pinned ~= 0 then return false end
    -- (in a fight on the way he stays in it for a while)
    if SHOOTS[d.state] and behind < 700 then return true end
    if (d.targetx or d.x) < lo - 60 or W.idle(d) then
        local x, y = pick(d, lo, hi, math.max(45, d.y - 170), math.min(675, d.y + 170), men, friends)
        send(d, x, y, clock)
    end
    return true
end

-- a trench, a farm: where nobody goes ahead. The middle of it
local function holding(m)
    local t = W.TYPES[m.type]
    if t and t.hold then return t.at end
    if m.type == "hold" and m.taken then return W.TAKEHOLD.x end
    if m.type == "relief" and m.relieved then return W.RELIEF.x end
    if m.type == "road" then return t.at end
end
local BEHIND = { fallback = true, pilot = true } -- (going home, or beside one who is: nobody ahead)

W.oldFollow = W.friendsFollow -- (tests/fieldsGame measures the one against the other)
function W.friendsFollow()
    local A, m = W.FRIEND_AI, mission()
    if type(m) ~= "table" then return end
    local men, friends, foes = field()
    if #men == 0 then return end
    m.followed = m.clock
    local front, clock = 0, m.clock or 0
    for _, d in ipairs(men) do front = math.max(front, d.x) end
    for _, d in ipairs(player.deployedTroops) do -- (the man the SS guard: a good way back)
        if d.gsBehind and living(d) and W.idle(d) and (d.x < front - 700 or d.x > front - 250) then d.targetx = math.max(60, front - 450) end
    end
    local line = holding(m)
    if line and math.abs(line - front) > 600 then line = nil end
    local foe
    for _, f in ipairs(foes) do if f.x > front - 80 and f.x < front + A.know and (not foe or f.x < foe) then foe = f.x end end
    local n = 0
    for _, d in ipairs(friends) do
        if d.gsWarMan and not charges(d) then
            n = n + 1
            local pushes = n % 2 == 1 and not line and not BEHIND[m.type]
            local lo, hi = front + (pushes and A.ahead[1] or A.level[1]), front + (pushes and A.ahead[2] or A.level[2])
            if line then lo, hi = line - 95, line + 95
            elseif foe then
                hi = math.min(hi, foe - A.stop)
                lo = math.min(lo, hi - 170)
            end
            -- (out of the trench, or on his way out: back at once, not when he has a moment)
            if line and d.pinned == 0 and (math.abs(d.x - line) > 110 and math.abs((d.targetx or d.x) - line) > 95 or math.abs((d.targetx or d.x) - line) > 140) then
                local x, y = pick(d, lo, hi, math.max(60, d.y - 200), math.min(660, d.y + 200), men, friends)
                send(d, x, y, clock)
            end
            local late = not line and catchUp(d, lo, math.max(lo + 60, hi), men, friends, clock)
            local ran = (d.targetx or d.x) > front + A.leash -- (the game sends them ahead by itself, to the far end)
            local out = d.x < lo - 50 or d.x > hi + 90
            local ready = W.idle(d) and clock - (tonumber(d.gsStep) or -99) >= A.rest and (not SHOOTS[d.state] or d.x < lo - 250)
            if d.pinned == 0 and not late and (ran or out and ready) then
                local x, y = pick(d, lo, math.max(lo + 20, hi), line and 60 or math.max(45, d.y - 190), line and 660 or math.min(675, d.y + 190), men, friends)
                send(d, x, y, clock)
            end
        end
    end
end

-- once a second: whoever is on top of a man of yours, or of another, takes a few steps
function W.makeRoom(m)
    local A = W.FRIEND_AI
    local men, friends = field()
    local clock = m.clock or 0
    for _, d in ipairs(friends) do
        if d.pinned == 0 and d.id ~= m.pilot and not charges(d) and W.idle(d) and clock - (tonumber(d.gsRoom) or -99) >= 2 then
            local tight = false
            for _, o in ipairs(men) do
                if far(o, d.x, d.y) < A.room * 0.8 or far(d, o.targetx or o.x, o.targety or o.y) < A.room * 0.8 then tight = true end
            end
            for _, o in ipairs(friends) do if o ~= d and o.id > d.id and far(o, d.x, d.y) < A.apart * 0.7 then tight = true end end
            if tight then
                d.gsRoom = clock
                local x, y, bad = pick(d, d.x - 110, d.x + 110, math.max(45, d.y - 110), math.min(675, d.y + 110), men, friends)
                if bad < 500 then
                    if d.gsGuardX then
                        if math.sqrt((x - d.gsGuardX) ^ 2 + (y - d.gsGuardY) ^ 2) < 130 and (ground(x, y) or 0) >= (ground(d.gsGuardX, d.gsGuardY) or 0) then
                            d.gsGuardX, d.gsGuardY, d.targetx, d.targety = x, y, x, y -- (his post is there now)
                        end
                    else d.targetx, d.targety = math.max(60, x), y end
                end
            end
        end
    end
end

local plainSecond = W.second
function W.second(m, ...)
    local results = { plainSecond(m, ...) }
    if type(m) == "table" and m.clock and not m.done and not m.failed and not m.air then
        -- (script_war.lua asks every three seconds, where they follow at all; in between for those who are late)
        if m.followed and m.clock > m.followed and m.clock - m.followed < 3 then
            local since = m.followed
            W.friendsFollow()
            m.followed = since
        end
        W.makeRoom(m)
    end
    return unpack(results)
end

return W
