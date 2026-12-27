-- =========================================================
-- GERMAN SIDE: WHAT A CAM NET IS FOR (owner, 2026-12-26: "camnets are really useless"; "Imagine if I didn't lose a guy
-- because I didn't use camnets, but I used it and a guy died because of the randomness"; they should "be a little bit
-- more stronger with how fragile they are", "a counter to the actionable intel, maybe even the light mortars or the infantry
-- mortars ... until the Camnets get destroyed")
--
-- The game's net (5 TP, 100 px round its middle) keeps men out of the 6-man count, a rule that is off on this side, and
-- hides nobody from anything else. Until now ours kept a man from being the one a call is aimed at; the call still fell on
-- him if it was aimed at his neighbour. While a net stands:
-- 1. The radio operator's strikes never land on it (G.oneCall): a shell, rocket or bomb that would comes down beside it, a
--    strafe's hits are left out. Their splinters don't hurt the men under it.
-- 2. Nor do your own artillery, planes and rockets when the intelligence officer turns them on you.
-- 3. A mortarman never picks a man under it (script_build.lua, combatDecision), and no shell of his lands on it.
-- 4. The men under it can't be given away or turned: the intelligence officer's questions (script_usOfficers.lua
--    G.givenAway) and the actionable intel (script_turncoats.lua G.turnable).
-- What still gets at them: every man with a gun, grenades, bazookas, tanks, what an American calls with a flare or coloured
-- smoke he throws (owner, the same day: "Flare and smokes are fine. Actually, it makes sense"), and the strafes that aim at
-- nobody (the Maverick blitz, the game's directives). A blast near enough tears the net down (the game's destruction), and
-- all this ends.
-- It counts from the moment a strike is called: a net hung after that doesn't stop it, one torn down after that still did.
-- They count for the size of the waves all the same (script_crowd.lua; owner, 2026-12-18).
-- Host only in co-op. Classic only, not in trench mode. Loaded after the scripts whose functions it wraps.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

-- px from the net's middle. A man at its rim is 100 off, an artillery shell kills to 100 and tears a net down from 200
-- (twice its demoRadius); a strafe's hit and a mortar shell reach 50. A V-1's splinters 300: it comes down a little past where
-- it was sent, so exploDamageCheck below doesn't know it
G.NET = { radius = 100, shell = 210, v1 = 410, mortar = 160, strafe = 150, scatter = 150 }

local function on()
    if not (G.active and G.active() and type(player) == "table" and player.gameType == 1 and player.mnb2SubGame ~= 8
        and type(player.deployedTroops) == "table") then return false end
    -- a teammate's game only shows the host's battle (mnb_coop: battle.viewing)
    local coop = rawget(_G, "mnbCoop")
    return not (type(coop) == "table" and type(coop.battle) == "table" and coop.battle.viewing)
end

function G.nets()
    local list = {}
    for _, b in ipairs(player.buildings or {}) do
        if b.name == "camNet" and type(b.x) == "number" and type(b.y) == "number" then list[#list + 1] = b end
    end
    return list
end

-- the first of `nets` within reach px of (x, y)
local function netAt(x, y, reach, nets)
    for _, n in ipairs(nets) do
        if (n.x - x) ^ 2 + (n.y - y) ^ 2 < reach ^ 2 then return n end
    end
end

-- is this man (or gun) under a net that hides him?
function G.netHides(d)
    return on() and type(d.x) == "number" and type(d.y) == "number" and netAt(d.x, d.y, G.NET.radius, G.nets()) ~= nil
end

-- where a blast meant for (x, y) lands: there, or beside the net it would hit, `clear` px or more from every net.
-- Nil: no such place near by (nets side by side over the whole field)
function G.offNets(x, y, clear, nets)
    local net = netAt(x, y, clear, nets)
    if not net then return x, y end
    for _ = 1, 24 do
        local way, far = math.rad(randNbr(360)), clear + randNbr(G.NET.scatter)
        local nx, ny = net.x + math.cos(way) * far, net.y + math.sin(way) * far
        if ny >= 0 and ny <= 720 and not netAt(nx, ny, clear, nets) then return nx, ny end
    end
end

-- ---------------------------------------------------------------- the strikes
-- They are entries in the game's queue (player.delayedAction), so they are moved there. Which arguments say where:
local PLACE = {
    germanArtyFire = { "arg1", "arg2" }, heavyMortarFire = { "arg1", "arg2" }, spawnRocket = { "arg1", "arg2" },
    alliedArtyFire = { "arg1", "arg2" }, createExplosion = { "arg2", "arg3" }, gsOwnV1Arrives = { "arg1", "arg2" },
}
-- these make their blasts only when their turn comes: marked in an argument the game leaves empty, and wrapped below
-- (gsFlakStrike: a Stuka run your Flak has a go at first, script_flak.lua)
local MARK = "gsOffNets"
local RUNS = { stukaStrafe = true, gsFlakStrike = true, alliedStrafe = true, alliedBomb = true }

-- what a net kept away (an entry is changed, never taken out: the game may be walking through the queue)
function gsNetSpared() end

-- Splinters fly twice as far as a blast's fragRadius (exploDamageCheck: an artillery shell's to 200 px, up to 33 health), so a
-- shell beside the net still killed 2 men under it in 150 barrages. Landing them that much further off (310 px) saved the men in the
-- open round it as well (13 down, then 1; tests/camNetGame NET="shell=310"). So they land as near as they do, and the men
-- under the net take nothing from them. Which blasts: by where these strikes land, for as long as any is under way
local struck = {}
local function spot(x, y) return x .. ":" .. y end

local vanillaDamageCheck = exploDamageCheck
function exploDamageCheck(dude, explo, ...)
    if next(struck) and type(explo) == "table" and explo.x and explo.y and struck[spot(explo.x, explo.y)] and dude.faction == "allied"
        and G.netHides(dude) then return end
    return vanillaDamageCheck(dude, explo, ...)
end

local function spare(e, nets)
    if RUNS[e.action] then e.arg4 = MARK return end
    local place = PLACE[e.action]
    if not place then return end
    local x, y = tonumber(e[place[1]]), tonumber(e[place[2]])
    if not (x and y) then return end
    local N = G.NET
    if e.arg1 == "flakExplosion" then
        if netAt(x, y, N.strafe, nets) then e.action = "gsNetSpared" else struck[spot(x, y)] = true end
        return
    end
    local clear = e.action == "gsOwnV1Arrives" and N.v1 or e.arg1 == "mortarExplosion" and N.mortar or N.shell
    x, y = G.offNets(x, y, clear, nets)
    if not x then e.action = "gsNetSpared" return end
    e[place[1]], e[place[2]], struck[spot(x, y)] = x, y, true
end

local function noted(queue)
    local old = {}
    for _, e in ipairs(queue) do old[e] = true end
    return old
end

-- run(...), and whatever it queues stays off the nets
function G.keepOffNets(run, ...)
    local queue = on() and player.delayedAction
    local nets = type(queue) == "table" and G.nets() or {}
    if #nets == 0 then return run(...) end
    local old = noted(queue)
    local results = { run(...) }
    for _, e in ipairs(queue) do if not old[e] then spare(e, nets) end end
    return unpack(results)
end

local plainCall = G.oneCall
if plainCall then
    function G.oneCall(...) return G.keepOffNets(plainCall, ...) end
end

for name in pairs(RUNS) do
    local fn = rawget(_G, name)
    if type(fn) == "function" then
        _G[name] = function(a, b, c, mark, ...)
            if mark ~= MARK then return fn(a, b, c, mark, ...) end
            return G.keepOffNets(fn, a, b, c)
        end
    end
end

-- ---------------------------------------------------------------- your own fire, turned on you
-- The game asks axisCounterIntel in the middle of a call and queues it right after (ai.lua ~6172), as our own calls do
-- (script_radio.lua), so what is new in the queue at the end of that frame is the call. Its plane is queued just before.
local before = nil
local vanillaCounterIntel = axisCounterIntel
function axisCounterIntel(...)
    local turned = vanillaCounterIntel(...)
    local queue = turned and not before and on() and player.delayedAction
    if type(queue) == "table" then
        before = noted(queue)
        local last = queue[#queue]
        if last and (last.action == "alliedStrafe" or last.action == "alliedBomb") then before[last] = nil end
    end
    return turned
end

local function spareTurned()
    if not before then return end
    local nets = on() and G.nets() or {}
    if #nets > 0 then
        for _, e in ipairs(player.delayedAction) do if not before[e] then spare(e, nets) end end
    end
    before = nil
end

-- ---------------------------------------------------------------- the mortarmen
-- The game scatters a shell up to 150 px once more as it is fired (ai.lua ~858), so it is looked at then: the frame its man
-- goes from "mortar3" to "mortar4", his shell is the one in the queue within that scatter of what he aimed at
local loaded = setmetatable({}, { __mode = "k" })
function G.watchMortars()
    local nets
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" then
            if loaded[d] and d.state == "mortar4" and type(d.fragx) == "number" and type(d.fragy) == "number" then
                nets = nets or G.nets()
                for _, e in ipairs(#nets > 0 and player.delayedAction or {}) do
                    if e.action == "createExplosion" and e.arg1 == "mortarExplosion"
                        and math.abs(e.arg2 - d.fragx) <= 151 and math.abs(e.arg3 - d.fragy) <= 151 then spare(e, nets) end
                end
            end
            loaded[d] = d.state == "mortar3" or nil
        end
    end
end

local vanillaUpdate = love.update
function love.update(...)
    local results = { vanillaUpdate(...) }
    spareTurned()
    if on() then G.watchMortars() end
    if next(struck) and #(player.delayedAction or {}) == 0 and #(player.planes or {}) == 0 then struck = {} end
    return unpack(results)
end

return G
