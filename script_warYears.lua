-- =========================================================
-- germanSide: the war that never ends (owner, 2026-12-23: "the whole point is that the war goes on and on ... it's gonna
-- reach like year 2000 and it's still like World War II" and "the longer it takes, the harder it gets")
-- One mission is one day (owner: "let's make a mission to have a day, obviously"): gsWar.day counts both, and the date
-- shown is that many days from 7 June 1944.
-- Harder: the Americans get better shots, tougher and more, a little every day until LONG.full; and the easy missions
-- stop being offered (LONG.steps: from that day on, everything is a step harder).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war

-- (a third of what it was until 2026-12-28, 14, 40 and 10: better guns, units and vehicles have taken its place, plans/long-war.md)
W.LONG = { full = 300, skill = 5, health = 13, men = 3, steps = { 100, 250 } }
local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
    "November", "December" }
W.MONTHS = MONTHS
local LENGTH = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
local function daysIn(month, year)
    local leap = year % 4 == 0 and (year % 100 ~= 0 or year % 400 == 0)
    return month == 2 and leap and 29 or LENGTH[month]
end

-- the date of the war's day n: day, month, year (by hand: os.date knows nothing before 1970 on Windows)
function W.date(n)
    local day, month, year = 6 + math.max(1, n), 6, 1944
    while day > daysIn(month, year) do
        day, month = day - daysIn(month, year), month + 1
        if month > 12 then month, year = 1, year + 1 end
    end
    return day, month, year
end
function W.dateText(p)
    local day, month, year = W.date(W.day(p or player))
    return day .. " " .. MONTHS[month]:upper() .. " " .. year
end

-- how far along the hardening is, 0 to 1
function W.hard(day) return math.min(1, (math.max(1, day or 1) - 1) / W.LONG.full) end
local function now() return type(player) == "table" and type(player.gsWar) == "table" and player.gsWar.day or 1 end

local plainOffer = W.offer
function W.offer(kind, war, ...)
    local m = plainOffer(kind, war, ...)
    local level = m.level
    for _, from in ipairs(W.LONG.steps) do if (war.day or 1) >= from then level = math.min(#W.LEVELS, level + 1) end end
    m.us = m.us + (level - m.level) * 2 + math.floor(W.LONG.men * W.hard(war.day) + 0.5)
    m.level, m.day = level, war.day -- (the day: who comes and what they bring, W.stage)
    return m
end

-- the three made yesterday for today
local plainOffers = W.makeOffers
function W.makeOffers(...)
    local results = { plainOffers(...) }
    local war = player.gsWar
    for _, m in ipairs(war.offers or {}) do m.day, m.wins = war.day, tonumber(war.wins) end
    return unpack(results)
end

-- on top of a mission's level: skill and health for each of them (script_war.lua's harden), for the days and for your wins in a row (W.STREAK)
function W.years()
    local h = W.hard(now())
    local m = W.mission() or type(player) == "table" and player.gsSpecial
    local n = W.steps(m)
    local skill, health = W.teamMen(m) -- (co-op: script_warLong.lua)
    return math.floor(W.LONG.skill * h + 0.5) + n * W.STREAK.skill + skill, math.floor(W.LONG.health * h + 0.5) + n * W.STREAK.health + health
end

return W
