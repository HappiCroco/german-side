-- =========================================================
-- germanSide: the German war (plans/german-campaign.md, step 2 and "The war")
-- Nine units, each with a war of its own, and three missions to choose from before every battle.
-- The pages are script_warPages.lua; the save under it is script_campaign.lua's.
--
-- On a German campaign's profile (player):
--   gsUnit   the unit it belongs to, nil = the Wehrmacht (every campaign from before this)
--   gsWars   the other units' wars, packed as the save packs them: gsWars[unit] = profile
--   gsWar    { day, front, offers = three missions, mission = the one taken, over }
-- `front` is the game's own map number (player.gainz: 2 the beach's edge, 333 Berlin): how far the
-- Americans have come. A mission is fought on the map of its place, then the front moves.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = {}
G.war = W

local SLOT = "saveMNB3.lua"
local store = rawget(_G, "ProfileStore")
local Particles = require("includes/particlePersistence")

-- ---------------------------------------------------------------- the units
-- (a scout for everyone since 2026-12-28, the owner. The other limits stay: players like that the SS's few roles keep their game simple)
local BASIC = { "rifle", "light", "gunner", "medic", "officer", "scout" }
W.ROLES = {
    { "rifle", "Rifleman" }, { "light", "Light rifleman" }, { "gunner", "Gunner" }, { "medic", "Medic" },
    { "officer", "Officer" }, { "comms", "Signaller" }, { "scout", "Scout" }, { "sniper", "Sniper" },
    { "engy", "Engineer" }, { "sapper", "Sapper" }, { "intel", "Intelligence" }, { "commando", "Commando" },
}
local function roles(...)
    local has = {}
    for _, r in ipairs(BASIC) do has[r] = true end
    for _, r in ipairs({ ... }) do has[r] = true end
    return has
end

-- `change`: what a new man of the unit gets on top of the game's recruit (100 health, 30 skill);
-- the fields are script_reinforcements.lua's (G.applyGroup), about half of Classic's health since a
-- campaign's man lives for many missions. `spec`: the unit's special missions. `hq`: "own" a
-- command post at the start line, "us" an American one to take on the way.
W.UNITS = {
    { id = "wehr", name = "WEHRMACHT", line = "The normal game. No weakness, no strength.",
        men = "Normal", support = "Radio", spec = { "blitz" }, roles = roles("comms", "sniper", "engy", "sapper", "intel", "commando") },
    { id = "volks", name = "VOLKSSTURM", line = "Old men and boys. Four of your dead are replaced in every battle.",
        coopLine = "Old men and boys. Every one of them brings a Panzerfaust.",
        men = "Half health, poor shots", support = "Your own HQ tent", hq = "own", replace = 4, roles = roles("sapper"),
        skill = -10, change = { healthX = 0.5, moraleX = 0.5,
            guns = { chance = 40, "vg15", "vg15", "mp40", "m38", "g43", "stg44" } }, faust = true },
    { id = "vg", name = "VOLKSGRENADIER", line = "Green men, but many of them carry a better gun.",
        men = "Poorer shots, eager", support = "Radio", spec = { "blitz" }, roles = roles("comms", "sniper", "engy", "sapper"),
        skill = -5, change = { morale = 10, guns = { chance = 40, "mp40", "m38", "g43", "stg44", "stg44" } } },
    { id = "jager", name = "JÄGER", line = "Quick, and they see twice as far.",
        men = "Fast, sharp eyes", support = "Any HQ tent you find", roles = roles("sniper", "sapper"), -- (mines for an ambush)
        skill = 5, change = { speed = 10, detectX = 2, guns = { chance = 100, "g33", "g33", "g33", "mp40", "fg42" } } },
    { id = "feld", name = "FELDGENDARMERIE", line = "Military police. They can take a lot of hits.",
        men = "Very tough, poorer shots", support = "Your own HQ tent", hq = "own", roles = roles("sapper", "intel"), -- (sandbags for a roadblock)
        skill = -5, change = { health = 50, morale = 15, guns = { chance = 100, "mp41", "mp41", "mp40", "m38" } } },
    { id = "fj", name = "FALLSCHIRMJÄGER", line = "Paratroopers. Sent where the line is breaking.",
        men = "Good shots, good guns", support = "Any HQ tent you find", spec = { "drop", "bunker" }, roles = roles("intel", "commando"),
        skill = 7, change = { health = 15, morale = 25, guns = { chance = 100, "mp40", "g43", "stg44", "fg42", "fg42" } } },
    { id = "luft", name = "LUFTWAFFE", line = "Airmen on foot. They hold fast.",
        men = "Tougher, poorer shots", support = "Radio", roles = roles("comms"),
        skill = -3, change = { health = 15, holdFast = true, guns = { chance = 100, "mp40", "m38", "g43", "stg44" } } },
    { id = "brand", name = "BRANDENBURGER", line = "Commandos. Grenades never run out.",
        men = "The best shots", support = "US guns, from a US HQ", hq = "us", spec = { "command", "bunker" }, roles = roles("engy", "intel", "commando"), -- (script_hqCalls.lua)
        skill = 15, change = { health = 15, morale = 25, pinResist = 50, endlessFrags = true,
            guns = { chance = 100, "mp40", "mp40", "m38", "stg44" } } },
    { id = "ss", name = "SS", line = "Strong men, sent where it is worst.",
        men = "Very tough, good shots", support = "US guns, from a US HQ", hq = "us", spec = { "bunker", "command" }, roles = roles("engy"), -- (for the bunkers)
        skill = 10, change = { health = 45, morale = 25, pinResist = 25,
            guns = { chance = 100, "mp40", "g43", "stg44", "stg44" } } },
}
W.UNIT = {}
for _, u in ipairs(W.UNITS) do
    W.UNIT[u.id] = u
    if u.change then u.change.id = u.id end
end

-- W.ctx: in a co-op battle, whose turn it is right now: { seat, unit, m } (script_doctrineCoop.lua). His unit, his mission, and player.gsWar is his
function W.unitOf(p)
    if W.ctx and (p == nil or p == player) then return W.ctx.unit end
    return W.UNIT[(p or player).gsUnit or "wehr"] or W.UNIT.wehr
end

local function on(p)
    if W.ctx and (p == nil or p == player) then return true end
    return G.inGermanCampaign(p) and not (G.coopProfileOpen and G.coopProfileOpen())
end
W.on = on

-- A new man of yours becomes the unit's. The game makes every recruit with createAlliedSoldier,
-- sometimes in a dead man's table: the mark goes there and the sweep below puts the unit on.
local vanillaCreate = createAlliedSoldier
function createAlliedSoldier(d, ...)
    local results = { vanillaCreate(d, ...) }
    if type(d) == "table" and G.inGermanCampaign() then d.gsGroup, d.gsWarMan, d.gsRecruit = nil, nil, true end
    return unpack(results)
end

-- Your side grows too: the chance (%) that a new man brings a better gun, by the days (W.STAGES, plans/long-war.md). The other
-- units' men all have one. The Wehrmacht's: only a new man (gsRecruit; gsNew is the doctrine's), never one who is with you already.
W.NEW_GUNS = { wehr = { 0, 15, 30, 45, 60 }, volks = { 40, 45, 55, 65, 75 }, vg = { 40, 45, 55, 65, 75 } }
W.WEHR_GUNS = { "mp40", "g43", "stg44" }

local function enlist(d, unit)
    local chance = W.NEW_GUNS[unit.id] and W.NEW_GUNS[unit.id][W.stage(W.mission() or player.gsSpecial)]
    if unit.id == "wehr" and d.gsRecruit and not d.gsWarMan and not G.KEEPS_OWN_GUN[d.spec or ""] and randNbr(100) <= chance then
        weaponCreator(d.weapon, W.WEHR_GUNS[randNbr(#W.WEHR_GUNS)])
    end
    d.gsRecruit = nil
    if not unit.change or d.gsGroup or d.gsWarMan then return end
    local guns = unit.change.guns
    local usual = guns and guns.chance
    if guns and chance then guns.chance = chance end
    G.applyGroup(d, unit.change)
    if guns then guns.chance = usual end
    d.skill = math.max(5, (d.skill or 30) + (unit.skill or 0))
end

-- "Grenades never run out" (owner, 2026-12-25: "on campaign mode, they lose the grenade ability"): the game lets your men
-- throw their own grenades (soldier.frags) in Classic only, and in a campaign it empties them when a man goes down
-- (dropLoot). Asked in the game's own choice of what to do against a man he fights (combatDecision, qm.toml
-- germanSide-campaignGrenade), the odds, the 800 px and the wait after a throw are Classic's; but six men have a whole
-- war to last: none thrown at a man too near him or near one of your side.
W.GRENADE = { near = 300, clear = 200 }
function G.campaignGrenade(d, target)
    if d.playerControlled ~= 1 or d.faction ~= "allied" or (tonumber(d.fragTimer) or 0) > 0 or not G.inGermanCampaign() then return false end
    local unit = W.UNIT[d.gsGroup or "wehr"]
    if not (unit and unit.change and unit.change.endlessFrags) then return false end
    local function apart(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
    if apart(d, target) < W.GRENADE.near then return false end
    for _, other in ipairs(player.deployedTroops) do
        if other.faction == "allied" and other.dead ~= 1 and apart(other, target) < W.GRENADE.clear then return false end
    end
    d.frags = 9999
    return true
end

function W.enlistSquad()
    local unit = W.unitOf()
    for i = 1, 6 do
        local d = player.deployedTroops[i]
        if d and d.playerControlled == 1 and d.dead ~= 1 then enlist(d, unit) end
    end
end

-- A ring under each of your six (owner, 2026-12-24: with other Germans of the same unit on the field "it
-- gets confusing very quickly"), as the co-op's; called from the game's troop loop (qm.toml).
function G.squadRing(d)
    if d.playerControlled ~= 1 or d.faction ~= "allied" or not on() then return end
    love.graphics.push("all")
    love.graphics.setLineStyle("smooth")
    love.graphics.setLineWidth(0.8)
    love.graphics.setColor(0.42, 0.66, 0.95, 0.95) -- (thin and blue, the owner's pick after gold and field grey)
    love.graphics.circle("line", d.x, d.y, 17, 32)
    love.graphics.pop()
end

-- ---------------------------------------------------------------- the roles a unit can learn
-- (in co-op every man has the roles of his own unit: the one the menu is open for)
local function roleUnit()
    if on() then return W.unitOf() end
    if not G.inGermanCampaign() then return nil end
    local k = type(specID) == "number" and convertedId(specID) or -1
    local d = k ~= -1 and player.deployedTroops[k]
    return d and W.UNIT[d.gsGroup or "wehr"] or nil
end
function W.roleAllowed(spec)
    local unit = roleUnit()
    return not unit or unit.roles[spec] == true
end

local vanillaSpecClick = specClick
function specClick(spec, ...)
    if not W.roleAllowed(spec) then return end
    -- (a player asked for a medic and got an officer, 2026-12-27; never reproduced: the log says what was pressed, and where)
    if love.mouse and player.gameState == 0 then
        local mx, my = love.mouse.getPosition()
        local unit = roleUnit()
        print(("[germanSide] role %s for a man of %s: mouse %d,%d camera %d,%d"):format(tostring(spec), unit and unit.id or "?", mx, my,
            tonumber(player.screenx) or 0, tonumber(player.screeny) or 0))
    end
    return vanillaSpecClick(spec, ...)
end

-- The game's column (displaySpecMenu, urb_engine.lua ~26606; its buttons ~42989), from the bottom up, 50 px
-- each. The unit's own close up: no holes where the others were (owner, 2026-12-24).
local SPEC_COLUMN = { "light", "rifle", "gunner", "medic", "comms", "officer", "engy", "scout", "sniper", "commando",
    "sapper", "intel" }
local function column()
    local own, slot = {}, {}
    for _, spec in ipairs(SPEC_COLUMN) do
        if W.roleAllowed(spec) then own[#own + 1] = spec slot[spec] = #own end
    end
    return own, slot
end

local blank
local vanillaSpecMenu = displaySpecMenu
function displaySpecMenu(...)
    local unit = roleUnit()
    if not unit or unit.id == "wehr" then return vanillaSpecMenu(...) end
    blank = blank or love.graphics.newCanvas(1, 1)
    local real, own = {}, column()
    for _, spec in ipairs(SPEC_COLUMN) do real[spec] = _G["spec_" .. spec] end
    for i, spec in ipairs(SPEC_COLUMN) do _G["spec_" .. spec] = own[i] and real[own[i]] or blank end
    local ok, err = pcall(vanillaSpecMenu, ...)
    for spec, picture in pairs(real) do _G["spec_" .. spec] = picture end
    if not ok then error(err, 0) end
end

local function hideRoles()
    if not roleUnit() then return end
    local _, slot = column()
    for i = #buttons, 1, -1 do
        local spec = tostring(buttons[i].label):match("^specking_(%a+)$")
        if spec and not slot[spec] then
            table.remove(buttons, i)
        elseif spec then
            buttons[i].Y = 632 - (slot[spec] - 1) * 50 + player.screeny - 15
        end
    end
end

-- A mission without an end line has it at 99999, and the minimap is drawn and clicked by that line: 3300 px of
-- it, the camera's mark off the screen (the owner's run, 2026-12-27). The minimap gets the field's own length
-- instead (player.miniLine). The co-op does the same for its own.
-- realLine() before, farLine(what it gave) after. (Each wrapper calls the game's function itself: QuarterMaster's conflict check
-- doesn't see a call through a helper.)
local function realLine()
    local p = player
    if type(p) ~= "table" or p.endLine ~= 99999 then return nil end
    p.endLine = tonumber(p.miniLine) or 12600
    return p
end
local function farLine(p) if p then p.endLine = 99999 end end
-- The last Americans of a mission that ends when all of them are dead (owner, 2026-12-28: "the soldiers get targeted forever so that the player knows
-- who to go find. Or at least maybe a very thin red circle"): seen from anywhere, a thin red circle round each, a red tick on the minimap (the game
-- shows only your own men there). all: every one of them, else only once W.LAST or fewer are left. How many are standing.
-- d.gsLast goes to a teammate's window with the rest of the soldier
W.LAST = 5
W.mapMarks = {} -- fn(m, mark(x, "ours" or "theirs"))
W.rings = {}    -- fn(m, ring(x, y, radius)): on the ground, what you are to go to
function W.markLast(all)
    local list = {}
    for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" and d.dead ~= 1 and (d.health or 0) > 10 then list[#list + 1] = d end end
    if all or #list <= W.LAST then
        for _, d in ipairs(list) do
            if hasBuffByTag("stealth", d) or hasBuffByTag("camo", d) then unstealth(d) end
            d.gsLast, d.flagged = true, math.max(tonumber(d.flagged) or 0, 6)
        end
    end
    return #list
end
local function eachMarked(fn)
    if type(player) ~= "table" or player.gameState ~= 0 or not G.inGermanCampaign() then return end
    love.graphics.push("all") -- (the game has left the picture moved by the camera)
    for _, d in ipairs(player.deployedTroops) do
        if d.gsLast and d.faction == "axis" and d.dead ~= 1 and (tonumber(d.health) or 0) > 10 then fn(d) end
    end
    love.graphics.pop()
end
local vanillaDrawState0 = drawState0
function drawState0(...)
    local results = { vanillaDrawState0(...) }
    eachMarked(function(d)
        love.graphics.setLineWidth(1.5)
        love.graphics.setColor(0.85, 0.1, 0.1, 0.85)
        love.graphics.circle("line", d.x, d.y, 48)
    end)
    local m = type(player) == "table" and player.gameState == 0 and G.inGermanCampaign() and (W.mission() or player.gsSpecial)
    if type(m) == "table" then
        love.graphics.push("all")
        love.graphics.setLineWidth(1.5)
        love.graphics.setColor(0.86, 0.7, 0.36, 0.85)
        for _, fn in ipairs(W.rings) do fn(m, function(x, y, r) love.graphics.circle("line", x, y, r) end) end
        love.graphics.pop()
    end
    return unpack(results)
end
if type(displayMiniMap) == "function" then
    local drawMiniMap = displayMiniMap
    function displayMiniMap(...)
        local p = realLine()
        local results = { drawMiniMap(...) }
        if player.landed == 1 then
            local from = 640 - player.endLine / 60 + player.screenx -- (as the game counts it: 30 px of the field for one of the map)
            local m = player.gameState == 0 and G.inGermanCampaign() and (W.mission() or player.gsSpecial)
            for _, fn in ipairs(type(m) == "table" and W.mapMarks or {}) do -- (places a mission is about: script_warFields.lua)
                love.graphics.push("all")
                love.graphics.setLineWidth(3)
                fn(m, function(x, whose)
                    if whose == "ours" then love.graphics.setColor(0.35, 0.75, 0.3, 1) else love.graphics.setColor(0.75, 0.1, 0.1, 1) end
                    love.graphics.line(from + x / 30, 12, from + x / 30, 18)
                end)
                love.graphics.pop()
            end
            eachMarked(function(d)
                local x = from + math.max(0, math.min(player.endLine, d.x)) / 30
                love.graphics.setLineWidth(2)
                love.graphics.setColor(1, 0.15, 0.1, 1)
                love.graphics.line(x, 10, x, 20)
            end)
        end
        farLine(p)
        return unpack(results)
    end
end
if type(miniMapButton) == "function" then
    local clickMiniMap = miniMapButton
    function miniMapButton(...)
        local p = realLine()
        local results = { clickMiniMap(...) }
        farLine(p)
        return unpack(results)
    end
end
if type(buttonEngine) == "function" then
    local makeButtons = buttonEngine
    function buttonEngine(...)
        local p = realLine()
        local results = { makeButtons(...) }
        farLine(p)
        return unpack(results)
    end
end
-- The game's alarm kit (loot) calls an American for each of their dead around it, 400 px behind the end line: at 99999 they were never seen again, and a
-- mission that ends with the last of them didn't end (the owner's Take and Hold, 2026-12-29)
if type(alarmSounding) == "function" then
    local soundAlarm = alarmSounding
    function alarmSounding(...)
        local p = realLine()
        local results = { soundAlarm(...) }
        farLine(p)
        return unpack(results)
    end
end
-- A shot at a vehicle that misses lands a moment after it was fired, and the game asks the man who fired it what he has loaded: gone by then (out of the
-- mission, off the field), that was a crash (urb_engine.lua:13992; soldierHit and soldierMissed look first). Found 2026-12-29 by mnb-coop's doctrinetest
if type(vehicleMissed) == "function" then
    local shotMissed = vehicleMissed
    function vehicleMissed(shooter, ...)
        if player.deployedTroops[convertedId(shooter)] == nil then return end
        return shotMissed(shooter, ...)
    end
end
-- ... and whoever or whatever else turns up out there: brought to the end of the field, once a second (W.second)
W.OUT = 2000
local function bringBack()
    if player.endLine ~= 99999 or not tonumber(player.miniLine) then return end
    for _, list in ipairs({ player.deployedTroops, player.deployedVehicles }) do
        for _, d in ipairs(list) do
            if d.faction == "axis" and d.dead ~= 1 and (tonumber(d.health) or 0) > 0 and (tonumber(d.y) or 0) <= 720 and (tonumber(d.x) or 0) > player.miniLine + W.OUT then
                d.x = player.miniLine + 300 + randNbr(150)
                if (tonumber(d.targetx) or 0) > player.miniLine then d.targetx = player.miniLine - 300 end
            end
        end
    end
end

-- the game picks the hovered button while it makes them, where they stood before the move
local vanillaButtonEngine = buttonEngine
function buttonEngine(...)
    local results = { vanillaButtonEngine(...) }
    if specDisplay ~= 1 or type(player) ~= "table" or player.gameState ~= 0 or not roleUnit() then return unpack(results) end
    local mx, my = love.mouse.getX() + player.screenx, love.mouse.getY() + player.screeny
    local function hovered()
        for _, b in ipairs(buttons) do
            if tostring(b.label):find("^specking_") and mx > b.X and mx < b.X + b.width and my > b.Y and my < b.Y + b.height then return b end
        end
    end
    local before = hovered()
    hideRoles()
    local now = hovered()
    if now then
        mouseOverText, activeButton = now.mouseOverText, 1
    elseif before then
        mouseOverText, activeButton = "", 0
    end
    return unpack(results)
end

-- a co-op teammate's window makes these buttons itself, at the game's own heights (coop_squad.lua panelButtons)
function W.fitTeammatePanel()
    local squad = type(mnbCoop) == "table" and mnbCoop.squad
    if type(squad) ~= "table" or W.fittedPanel == squad or type(squad.panelButtons) ~= "function" then return end
    W.fittedPanel = squad
    local plain = squad.panelButtons
    function squad.panelButtons(...)
        local list = plain(...)
        if type(list) == "table" and skillDisplay == 1 and W.gunSteps and G.inGermanCampaign() then -- (no gun better than his: no button for one, as on the host's)
            local i = convertedId(specID)
            local d = type(i) == "number" and i > 0 and player.deployedTroops[i]
            if d and W.gunSteps(d) >= 3 then
                for k = #list, 1, -1 do if list[k][1] == "weaponSelect" then table.remove(list, k) end end
            end
        end
        if type(list) ~= "table" or specDisplay ~= 1 or not roleUnit() then return list end
        local _, slot = column()
        local out = {}
        for _, b in ipairs(list) do
            local spec = tostring(b[1]):match("^specking_(%a+)$")
            if spec and slot[spec] then b[3] = 632 - (slot[spec] - 1) * 50 - 15 end
            if not spec or slot[spec] then out[#out + 1] = b end
        end
        return out
    end
end

W.hideRoles, W.enlist = hideRoles, enlist -- (script_coopWar.lua)

-- ---------------------------------------------------------------- the missions
-- us: Americans, friends: Germans of the computer's beside you, len: the field, win / the front's
-- move: + is toward Berlin.
W.LOST = 14 -- the front after a mission lost
-- The longer the war, the more ground a lost mission or a skipped day costs (owner, 2026-12-28: "a factor that increases every time 10 days
-- passes ... it gets capped ... double the ground taken"): a fifth more every 10 days, twice as much from day 50 on. What a mission won moves
-- stays the same.
W.RAMP = { days = 10, more = 0.2, most = 2 }
function W.ground(n, war)
    local R = W.RAMP
    return math.floor(n * math.min(R.most, 1 + R.more * math.floor((tonumber(war and war.day) or 1) / R.days)) + 0.5)
end
-- that much ground in words: how much of the way to Berlin
local function percent(n) return math.max(1, math.floor(100 * math.abs(n) / (W.END - W.START) + 0.5)) .. "%" end
function W.groundWords(n, war) return percent(W.ground(n, war)) end
-- A harder mission won pushes them further back (owner, 2026-12-28: "higher difficulty should give more rewards for sure"), and after a
-- Breakout, where they come on anyway, they gain that much less. By difficulty, EASY to MASTERS.
W.PUSH = { 1, 1, 1.5, 2, 2.5, 3 }
function W.push(kind, level)
    local n, times = W.TYPES[kind].front, W.PUSH[level] or 1
    return n < 0 and -math.floor(-n * times + 0.5) or math.floor(n / times + 0.5)
end
-- the card's IF YOU WIN
function W.winWords(m)
    local n = W.push(m.type, m.level)
    return W.TYPES[m.type].win .. (n ~= 0 and m.type ~= "berlin" and ", " .. percent(n) or "")
end
-- Win again and again and they send better men (owner, 2026-12-29: "a factorial when you start winning very often, like kind of like how staying days ahead
-- gives the US soldiers extra combat"). From the third win in a row on, each one is a step; a mission lost starts it again. war.wins: how many in a
-- row; it goes on the cards as m.wins (script_warYears.lua, the co-op's: script_coopWar.lua), so everybody in a co-op battle fights the same men.
W.STREAK = { free = 2, most = 6, skill = 1, health = 2, men = 0.5 }
function W.streak(war, won) war.wins = won and math.min(99, (tonumber(war.wins) or 0) + 1) or 0 end
function W.steps(m) return math.max(0, math.min(W.STREAK.most, (tonumber(type(m) == "table" and m.wins) or 0) - W.STREAK.free)) end
function W.streakMen(m) return math.floor(W.steps(m) * W.STREAK.men) end
W.START, W.END = 10, 333
W.TYPES = {
    breakout = { name = "BREAKOUT", levels = { 1, 2 }, us = 14, friends = 4, len = 9000, front = 5, win = "They gain less ground",
        what = "You are cut off. Reach the far side with every man you can." },
    rearguard = { name = "REARGUARD", levels = { 1, 2, 3 }, us = 16, friends = 6, len = 7000, front = 0, win = "The front holds",
        hold = true, at = 1500, what = "Hold the trench until every American is down or has run." },
    counter = { name = "COUNTERATTACK", levels = { 2, 3 }, us = 14, friends = 6, len = 10000, front = -8, win = "Push them back",
        tanks = true, what = "Go forward beside your own tank and break through." },
    bunker = { name = "BUNKER LINE", spec = true, levels = { 3, 4 }, us = 14, friends = 0, len = 8000, front = -15,
        win = "Push them far back", what = "Break through wire, mines, a trench and two bunkers. There is one gap in the mines." },
    -- (no end line: the owner's run, 2026-12-23, "I just went to the end of the mission because the ending line stayed")
    -- (us 11 until 2026-12-27: six men alone, "way too many fucking US soldiers"; alone they stay, "it's spec ops")
    command = { name = "COMMAND POST", spec = true, noLine = true, levels = { 3 }, us = 12, friends = 0, len = 8000, front = -10,
        win = "Push them back", what = "Clear the American HQ, then keep a man in the tent for 10 seconds." },
    -- (owner, 2026-12-23: "you join a big group of soldiers and you push forward just like a normal game, but you
    -- have like a lot of allies") own: they are of your own unit; more: as many again walk up behind, by the second
    blitz = { name = "BLITZ", levels = { 2, 3 }, us = 24, friends = 18, own = true, len = 10000, front = -12, win = "Push them back",
        tanks = true, guns = true, more = { [60] = 5, [150] = 5 }, what = "The whole company attacks, behind two tanks. Go forward with them to the far side." },
    -- (owner, 2026-12-23: "paradrop in a hot zone", clear the place, no other side to reach)
    drop = { name = "PARADROP", spec = true, noLine = true, levels = { 2, 3, 4 }, us = 20, friends = 10, friend = "fj", len = 10000, front = -12,
        win = "Push them back", what = "Jump into the middle of them. There is no way out: clear the drop zone." },
}
W.LEVELS = {
    { name = "EASY", skill = 16, health = 80 }, { name = "NORMAL", skill = 21, health = 90 },
    { name = "HARD", skill = 26, health = 100 }, { name = "UNFAIR", skill = 30, health = 100 },
    { name = "BRUTAL", skill = 34, health = 115 }, { name = "MASTERS", skill = 38, health = 130 },
}
-- (owner, 2026-12-27: "I just want more difficulty options that may appear") now and then a card is a step or two harder
-- than its mission's own levels
W.HARDER = 20                                -- % of the cards
W.XP = { 1, 1.25, 1.5, 2, 2.5, 3 }           -- the commander's XP for a mission won, times the game's own
W.FRIENDS = { "wehr", "wehr", "vg", "luft" }
W.FRIEND_NAMES = { fj = "Fallschirmjäger", wehr = "Wehrmacht", vg = "Volksgrenadiers", luft = "Luftwaffe", volks = "Volkssturm",
    ss = "SS", brand = "Brandenburgers" }

-- the game's name and sector of a map number
function W.at(map, fn)
    local gainz = player.gainz
    player.gainz = map
    local ok, value = pcall(fn)
    player.gainz = gainz
    return ok and value or nil
end
function W.place(map) return W.at(map, sectorTell2) or "" end

-- (the Roer, 216-231, is a river across the field: no trench, no HQ there)
local function pickMap(front)
    local map
    for _ = 1, 40 do
        map = math.max(2, math.min(W.END - 1, front + randNbr(17) - 9))
        if map < 214 or map > 232 then return map end
    end
    return front < 223 and 212 or 234
end

function W.offer(kind, war)
    local t = W.TYPES[kind]
    local level = t.levels[randNbr(#t.levels)]
    if randNbr(100) <= W.HARDER then level = math.min(#W.LEVELS, level + randNbr(2)) end
    return { type = kind, map = pickMap(war.front), level = level, friend = t.friend or t.own and W.unitOf().id or W.FRIENDS[randNbr(#W.FRIENDS)],
        us = t.us + (level - 1) * 2 + math.floor(war.front / 80) }
end

-- the three battle conditions, without the ones a German war has no use for (W.BANNED, script_conditions.lua)
local function rollConditions()
    for _ = 1, 80 do
        local bad = false
        for i = 1, 3 do if type(player.bc[i]) ~= "table" or W.BANNED[player.bc[i].id] then bad = true end end
        if not bad then return end
        bcReset()
        setNewBc()
    end
end

local vanillaReroll = reRollBcButton
if type(vanillaReroll) == "function" then
    function reRollBcButton(...)
        local results = { vanillaReroll(...) }
        if results[1] ~= false and on() then rollConditions() end
        return unpack(results)
    end
end

-- three missions for the player's unit (the co-op's wars too: script_coopWar.lua). The ordinary ones: three more in script_warFields.lua
W.GENERIC = { "breakout", "rearguard", "counter" }
function W.three(war)
    local kinds, dealt = {}, type(war.dealt) == "table" and war.dealt or {}
    for i, spec in ipairs(W.unitOf().spec or {}) do if i <= 2 then kinds[i] = spec end end -- (one ordinary mission always stays)
    local new, stars, left = {}, W.starred(war) -- (script_warStars.lua)
    while #kinds < 3 and #left > 0 do -- (those with stars first, also if they were there yesterday)
        local kind = table.remove(left, randNbr(#left))
        if randNbr(100) <= W.STARS[stars[kind]] then kinds[#kinds + 1], new[kind] = kind, 2 end
    end
    while #kinds < 3 do -- (none twice, and none that was on a card in the last two days: there are twelve)
        local can = {}
        for _, kind in ipairs(W.GENERIC) do if not dealt[kind] and not new[kind] and not stars[kind] then can[#can + 1] = kind end end
        local kind = can[randNbr(#can)]
        kinds[#kinds + 1], new[kind] = kind, 2
    end
    for kind, days in pairs(dealt) do if not new[kind] and days ~= 1 then new[kind] = 1 end end -- (2: today's, 1: yesterday's)
    war.dealt, war.dealtBefore = new, dealt -- (before: tomorrow's three are made again when a star moves)
    for i = 3, 2, -1 do
        local j = randNbr(i)
        kinds[i], kinds[j] = kinds[j], kinds[i]
    end
    local offers = {}
    for i = 1, 3 do offers[i] = W.offer(kinds[i], war) end
    return offers
end

-- A new day, new conditions. Until 2026-12-27 they were rolled once and then kept for the whole war (the owner: every
-- Brandenburger mission at night, with the same two others).
local function newConditions()
    if type(player.bc) ~= "table" then return end
    bcReset()
    setNewBc()
    rollConditions()
end

-- Tomorrow's three are made today (war.next: BIG PLANS shows them, script_doctrine.lua); where they are fought goes by the
-- front of their own day.
function W.makeOffers()
    local war = player.gsWar
    local offers = type(war.next) == "table" and #war.next == 3 and war.next or W.three(war)
    for _, m in ipairs(offers) do m.map = pickMap(war.front) end
    war.offers, war.next = offers, W.three(war)
    newConditions()
end

-- a war begun: by the button, or a campaign from before there were wars
function W.started(p) return type(p.gsWar) == "table" or p.ui_gameStarted == 1 or (tonumber(p.gainz) or 1) > 2 end
function W.day(p) return p.gsWar and p.gsWar.day or math.max(1, (tonumber(p.dayz) or 2) - 1) end

function W.begin()
    if type(player.gsWar) ~= "table" then
        local old = (tonumber(player.gainz) or 1) > 2
        player.gsWar = { day = W.day(player), front = old and math.min(player.gainz, W.END - 1) or W.START }
    end
    W.enlistSquad()
    if not player.gsWar.offers and not player.gsWar.over then W.makeOffers() end
end

function W.mission()
    if W.ctx then return W.ctx.m end
    return on() and type(player.gsWar) == "table" and player.gsWar.mission or nil end

-- a mission as it will be fought, for its card: with the Americans' answer to your doctrine (script_doctrine.lua; base: without)
function W.answered(offer)
    local m = {}
    for k, v in pairs(offer) do m[k] = v end
    m.us = m.base or m.us
    m.us = m.us - W.fewer(m) + W.streakMen(m) + (G.doctrine and G.doctrine.answer(player) or 0) -- (better men, fewer of them: script_warForces.lua)
    return m
end

function W.take(i)
    local war = player.gsWar
    if player.ui_gameStarted == 1 or not (war and war.offers and war.offers[i]) then return false end
    war.mission, war.news = war.offers[i], nil
    war.mission.us, war.mission.base = W.answered(war.mission).us, war.mission.base or war.mission.us
    war.mission.casualty = tonumber(player.casualty) or 0
    player.gainz, player.dayz = war.mission.map, war.mission.map -- (never "ahead" or "behind")
    player.ui_mapReset, player.ui_tries = 1, 0
    return true
end

-- Days without you at the front (owner, 2026-12-29: "I want to make sure that actions has consequence"). Three others: 1 to 3 of them, by dice ("asking for
-- another could be a little bit randomized"). A step of the doctrine given back is one day, a command ability five (script_warBerlin.lua).
W.WAIT = 5              -- the ground of one day
W.ASK = { 50, 35, 15 }  -- %: 1, 2 or 3 days
function W.askDays()
    local dice = randNbr(100)
    for days, share in ipairs(W.ASK) do
        if dice <= share then return days end
        dice = dice - share
    end
    return 1
end
function W.pass(war, days) -- (no further than Berlin)
    for _ = 1, days do
        if war.front >= W.END - 1 and W.WAIT > 0 then break end
        war.front, war.day = math.min(W.END - 1, war.front + W.ground(W.WAIT, war)), war.day + 1
    end
end
-- how much ground so many days are, in words, for the pages
function W.daysWords(days, war)
    local w = { day = tonumber(war and war.day) or 1, front = 0 }
    W.pass(w, days)
    return percent(w.front)
end
function W.askWords(war, p) -- what ASK FOR OTHERS costs
    if W.knows and W.knows("NO HURRY", p) then return "It costs you no day and no ground." end
    local least, most = W.daysWords(1, war), W.daysWords(#W.ASK, war)
    return "1 to " .. #W.ASK .. " days pass: your men drill, and the front moves " .. (least == most and least or least:gsub("%%", "") .. " to " .. most) .. "."
end
function W.wait(days) -- (days: how many, or the dice)
    local war = player.gsWar
    if player.ui_gameStarted == 1 or not (war and war.offers) or war.mission or war.over then return false end
    W.pass(war, days or W.askDays())
    player.gainz, player.dayz = war.front, war.front
    W.makeOffers()
    store.save(SLOT, player)
    return true
end

function W.leave() -- back to the three, before the battle
    if player.ui_gameStarted == 1 or not player.gsWar then return end
    player.gsWar.mission = nil
    player.gainz, player.dayz = player.gsWar.front, player.gsWar.front
end

-- a day of a war over: a mission of that kind won or lost, and the front moves (co-op: everyone's)
-- level: its difficulty (left out: the mission's that is just over)
function W.endDay(war, kind, won, level)
    local m = war.mission or W.mission()
    level = tonumber(level) or type(m) == "table" and m.level or 2
    war.last = { won = won, front = war.front }
    war.front = math.max(5, war.front + (won and W.push(kind, level) or W.ground(W.LOST, war)))
    war.day = war.day + 1
    W.streak(war, won)
    war.mission, war.offers = nil, nil
    if war.front >= W.END then
        war.front, war.over = W.END - 1, true
    end
end

-- what a mission of that difficulty pays whoever was there: his doctrine's points, his command abilities' numbers
function W.pay(p, level, won)
    if G.doctrine then G.doctrine.paid(p, level, won) end
    if G.waits then G.waits.over(p, level, won) end
end

local function resolve(won)
    local war = player.gsWar
    W.pay(player, war.mission.level, won)
    W.endDay(war, war.mission.type, won)
    player.gainz, player.dayz = war.front, war.front
    player.ui_mapReset, player.ui_gameStarted, player.ui_tries, player.flanking = 1, 0, 0, 0
    clearNPCs()
    if not war.over then W.makeOffers() end
end

-- The commander's XP by the mission's difficulty. The game adds it up and pays it inside postMissionAdmin, and
-- asks for ribbon 54 just before it pays (urb_engine.lua ~38353): the sum is raised there, once.
local worth
local plainHasRib = hasRib
function hasRib(nbr, ...)
    if nbr == 54 and worth and type(player.ui_xpTotal) == "number" then
        player.ui_xpTotal, worth = math.floor(player.ui_xpTotal * worth), nil
    end
    return plainHasRib(nbr, ...)
end

local vanillaPost = postMissionAdmin
function postMissionAdmin(...)
    local mission = W.mission()
    local won = player.ui_mapReset == 1 -- (the game's own word for it, set just before)
    if mission then W.reportBoss(mission) end
    if mission and won then W.countPatrols(mission) end -- (script_warHonours.lua)
    local ribbons = #player.ribs
    worth = mission and won and W.XP[mission.level] or nil
    local results = { vanillaPost(...) }
    worth = nil
    if mission then
        player.bcModEscort = 0
        if won then W.giveRibbon(mission, ribbons) end -- (script_warHonours.lua)
        resolve(won)
        store.save(SLOT, player)
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- one war a unit
local FIELD = { "particles", "topParticles", "forest", "deco", "bgPatch", "buildings", "groundType", "placeables", "lootables",
    "leaves", "rocks", "losBlockers", "mineField", "deployedVehicles", "delayedAction", "road", "explosions" }

function W.choose(id)
    if not W.UNIT[id] or not on() or player.gameState == 0 then return false end
    local from, mine = player, player.gsUnit or "wehr"
    if mine == id then return true end
    local wars, us = from.gsWars or {}, from.gsOtherCampaign
    local to, err
    if wars[id] then to, err = G.unpackedCampaign(wars[id]) else to, err = G.newGerman(id) end
    if not to then
        print("[germanSide] the war of " .. id .. " could not be opened: " .. tostring(err))
        return false
    end
    G.shareProfile(from, to)
    from.gsWars, from.gsOtherCampaign = nil, nil
    local ok, packed = pcall(Particles.snapshot, from)
    if ok then
        if from.ui_gameStarted ~= 1 then -- (between battles the field is made anew: not kept nine times over)
            for _, k in ipairs(FIELD) do if type(packed[k]) == "table" then packed[k] = {} end end
            packed.particleSaveCodec = { version = 1, masks = { particles = {}, topParticles = {} } }
        end
        packed.saveSlot, packed.saveSchemaVersion = SLOT, store.schema
        local kept = wars[id]
        wars[id] = nil
        if W.started(from) then wars[mine] = packed end
        to.gsUnit, to.gsWars, to.gsOtherCampaign, to.gsCampaign = id, wars, us, "german"
        to.gameType, to.gameState = 0, 1
        player = to
        if store.save(SLOT, player) then
            buttons = {}
            return true
        end
        wars[mine], wars[id] = nil, kept
    end
    player = from
    from.gsWars, from.gsOtherCampaign = wars, us
    return false
end

-- the war is lost: this unit begins another, with new men
function W.again()
    local from, id = player, player.gsUnit
    local to = G.newGerman(id)
    if not to then return false end
    G.shareProfile(from, to)
    -- (the ribbons stay, the rank and with it the command abilities start again: owner, 2026-12-28)
    to.ribs, to.gsWarRibs, to.lastRib = from.ribs, from.gsWarRibs, from.lastRib
    W.welcome(to) -- (script_warBerlin.lua)
    to.gsUnit, to.gsWars, to.gsOtherCampaign, to.gsCampaign = id, from.gsWars, from.gsOtherCampaign, "german"
    player = to
    W.begin()
    if store.save(SLOT, player) then return true end
    player = from
    return false
end

-- ---------------------------------------------------------------- the field
local function living(d) return d.dead ~= 1 and (d.health or 0) > 0 end
local function mine(d) return d.faction == "allied" and d.playerControlled == 1 end
-- standing, with nowhere to go: the game often stops a man some px short of where he was sent
local function idle(d) return math.abs((d.targetx or d.x) - d.x) < 15 end
W.idle = idle

-- the men of the player, in co-op of all the players: a player's together
function W.squad()
    local list = {}
    for i, d in ipairs(player.deployedTroops) do
        if mine(d) then list[#list + 1] = { d, (d.coopSeat or 1) * 1000 + i } end
    end
    table.sort(list, function(a, b) return a[2] < b[2] end)
    for i, e in ipairs(list) do list[i] = e[1] end
    return list
end

local function harden(d, level)
    if d.gsWarMan then return end
    d.gsWarMan = true
    -- (blue smoke is seven airbursts, 300 px round each, and one American in twenty had some: owner, 2026-12-28; out of Classic for long)
    d.blueSmoke = 0
    if W.stray(d) then W.plainMan(d) end -- (script_warForces.lua)
    local skill, health = W.years() -- (script_warYears.lua: the longer the war, the better they are)
    d.maxHealth = math.min(140, math.max(d.maxHealth or 0, level.health)) + health
    d.health = d.maxHealth
    d.skill = (d.masterSniper == 1 and math.max(d.skill or 0, level.skill + 10) or math.min(level.skill + 10, math.max(d.skill or 0, level.skill)))
        + (checkBc(19) and 5 or 0) + skill
end

-- Room for what we build: the houses, pits and wire the game's map put there, with their ground and
-- walls (they share a cheeseID). Trees and rocks stay.
function W.clear(from, to)
    local gone = {}
    for _, list in ipairs({ "buildings", "deco", "placeables" }) do
        local kept = {}
        for _, o in ipairs(player[list]) do
            if o.cheeseID and o.x > from and o.x < to then gone[o.cheeseID] = true else kept[#kept + 1] = o end
        end
        player[list] = kept
    end
    for _, list in ipairs({ "groundType", "losBlockers" }) do
        local kept = {}
        for _, o in ipairs(player[list]) do
            if not (o.cheeseID and gone[o.cheeseID]) then kept[#kept + 1] = o end
        end
        player[list] = kept
    end
end

-- the game's tent, where we want it (it asks for its place by dice)
function W.tent(x, y)
    W.clear(x - 260, x + 260)
    local real, place = randNbr, { x, y - 200 }
    _G.randNbr = function(...)
        if #place > 0 then return table.remove(place, 1) end
        return real(...)
    end
    local ok, err = pcall(createTent)
    _G.randNbr = real
    if not ok then print("[germanSide] no tent: " .. tostring(err)) return nil end
    return player.buildings[#player.buildings]
end

local function stand(d, x, y)
    d.x, d.y = x, math.max(30, math.min(690, y))
    d.targetx, d.targety = d.x, d.y
end

local function friend(unit, x, y)
    createGrunt(x, y, "")
    local d = player.deployedTroops[#player.deployedTroops]
    d.tag, d.npc, d.gsWarMan = "allied", 1, true
    weaponCreator(d.weapon, "g98")
    if W.UNIT[unit].change then G.applyGroup(d, W.UNIT[unit].change) end
    local health = 100 + W.friendHealth() -- (the cuff title of Magdeburg: script_warBerlin.lua)
    d.maxHealth, d.health, d.skill = health, health, 22
    stand(d, x, y)
end

W.friend = friend

-- groups of three to five along the field, never strewn one by one
local function groups(list, from, to)
    local sizes, left = {}, #list
    while left > 0 do
        local n = left <= 5 and left or 2 + randNbr(3)
        if left - n == 1 or left - n == 2 then n = left - 3 end
        sizes[#sizes + 1] = n
        left = left - n
    end
    local k = 1
    for i, n in ipairs(sizes) do
        local x = from + (to - from) * (i - 0.5) / #sizes + randNbr(200) - 100
        local y = 140 + randNbr(440)
        for j = 1, n do
            stand(list[k], x + randNbr(160) - 80, y + (j - (n + 1) / 2) * 60)
            k = k + 1
        end
    end
end

-- ---------------------------------------------------------------- the paradrop
-- Your six come down together on the landing zone, a circle on the ground (the game's dropZone picture);
-- the other paratroopers are strewn over the field on both sides of it, and the Americans are further
-- out still (owner, 2026-12-24: "more paratroopers, more spread out", "the US soldiers are way too close").
-- A man in the air waits far below the field, where nobody sees or hits him; his parachute is the
-- game's own picture and falls for 5 seconds (particlesSystem.lua).
W.DROP = { far = 10000, fall = 5, zone = 105, near = 380, wide = 1000, foes = 1650, step = 520 }

local function clearSpot(place)
    local x, y
    for _ = 1, 30 do -- (not onto a house or into a rock)
        x, y = place()
        if mapSanity({ x = x, y = y, radius = 40, cheeseID = 0 }) ~= false then break end
    end
    return x, y
end

-- the landing zone's place: the one with the fewest trees and rocks in it, up to 700 px either way
function W.openGround(middle)
    local best, least = middle, nil
    for k = 0, 28 do
        local x = middle + (k % 2 == 0 and 1 or -1) * math.ceil(k / 2) * 50
        local n = 0
        for _, list in ipairs({ player.forest, player.rocks }) do
            for _, o in ipairs(list) do
                if math.abs(o.x - x) < 190 and math.abs(o.y - 360) < 190 then n = n + 1 end
            end
        end
        if not least or n < least then best, least = x, n end
        if n == 0 then break end
    end
    return best, least
end

-- the zone in the middle of a field `length` long, and the Americans round it
function W.dropZone(m, foes, length)
    m.zone, m.zoneY = W.openGround(math.floor(length / 2)), 360
    W.clear(m.zone - 200, m.zone + 200)
    player.deco[#player.deco + 1] = { name = "dropZone", x = m.zone, y = m.zoneY, size = 10, imunity = 1, rotation = 0 }
    -- groups of four on both sides, left and right in turn
    for i, d in ipairs(foes) do
        local g = math.floor((i - 1) / 4)
        local side = g % 2 == 0 and 1 or -1
        local away = W.DROP.foes + math.floor(g / 2) * W.DROP.step
        stand(d, m.zone + side * away + randNbr(160) - 80, 130 + (g * 210) % 440 + ((i - 1) % 4) * 45)
        d.gsDropGroup = g + 1
    end
end

-- once a second, everyone down: true when no American is left
function W.dropSecond(m)
    if m.air then return false end
    local left = W.closeIn(m)
    if left ~= m.left and (left == 10 or left == 5 or left <= 3 and left > 0) then
        anounceStuff(left .. (left == 1 and " American left" or " Americans left"))
    end
    m.left = left
    W.markLast()
    if m.clock % 10 == 0 then W.sticks() end
    if left == 0 then anounceStuff("The drop zone is clear!") end
    return left == 0
end

-- walkers (co-op, script_coopWar.lua): by id, the men who come on foot instead: { walk = the edge's y, x, y, out }
function W.jump(m, walkers)
    local center, D = m.zone, W.DROP
    m.air = {}
    local jumpers, n = {}, 0
    for _, d in ipairs(player.deployedTroops) do
        local on = walkers and walkers[d.id]
        if on then
            on.id = d.id
            m.air[#m.air + 1] = on
        elseif d.faction == "allied" and living(d) then
            jumpers[#jumpers + 1] = d
        end
    end
    for i, d in ipairs(jumpers) do
        local x, y
        if mine(d) then
            -- (a place each round the circle; in co-op, with more than six, round a second and a third)
            local ring = math.floor((i - 1) / 6)
            local a, r = (i - 1) * math.pi / 3 + ring * math.pi / 6, D.zone + ring * 65
            x, y = center + math.cos(a) * r, m.zoneY + math.sin(a) * r
        else
            n = n + 1
            local side = n % 2 == 0 and 1 or -1
            x, y = clearSpot(function() return center + side * (D.near + randNbr(D.wide - D.near)), 60 + randNbr(600) end)
        end
        -- (yours first; two leave the plane a second)
        m.air[#m.air + 1] = { id = d.id, x = x, y = y, out = 2 + math.floor((i - 1) / 2) }
    end
    W.inTheAir(m)
    playAlliedCargoSound()
    spawnAlliedCargo(center - 1500) -- (the Ju 52, script_planes.lua)
    player.masterScreenx, player.screenx = center - 640, center - 640
end

local function openChute(a)
    local chute = {}
    addParticle(chute, "parachuteAllied", a.x, a.y, 0)
    chute.typez, chute.velocity, chute.lifeSpan = "gsJump", 0, W.DROP.fall -- (the game's own kind lands a new man)
    table.insert(player.topParticles, chute)
    local s = paraDrop:clone()
    s:setVolume(ambiantScale(a.x, 360))
    s:play()
end

local function land(d, a)
    stand(d, a.x, a.y)
    local deco = { name = "groundParachute", x = a.x + randNbr(50) - 25, y = a.y + randNbr(50) - 25, size = 10, rotation = math.rad(randNbr(360)) }
    player.deco[#player.deco + 1] = deco
    local s = _G["paraLand" .. randNbr(6)]:clone()
    s:setVolume(ambiantScale(a.x, 360))
    s:play()
end

-- every frame while someone is up there (an order given to him would walk him off)
function W.inTheAir(m)
    local byId = {}
    for _, d in ipairs(player.deployedTroops) do byId[d.id] = d end
    for i = #m.air, 1, -1 do
        local a = m.air[i]
        local d = byId[a.id]
        if not d then
            table.remove(m.air, i)
        elseif a.walk and m.clock >= a.out then
            d.x, d.y, d.targetx, d.targety = a.x, a.walk, a.x, a.y
            table.remove(m.air, i)
        elseif not a.walk and m.clock >= a.out + W.DROP.fall then
            land(d, a)
            table.remove(m.air, i)
        else
            d.x, d.y, d.targetx, d.targety = a.x, W.DROP.far, a.x, W.DROP.far
            if not a.walk and m.clock >= a.out and not a.open then
                a.open = true
                openChute(a)
            end
        end
    end
    if #m.air == 0 then m.air = nil end
end

-- the Americans close in, a group at a time; the last of them don't hide at the far end
function W.closeIn(m)
    local left, near, other = {}, nil, nil
    for _, d in ipairs(player.deployedTroops) do
        if mine(d) and living(d) then -- (in co-op it is the paratroopers they want, while there are any)
            if d.gsGroup == "fj" then near = d else other = d end
        end
        if d.faction == "axis" and d.dead ~= 1 and d.health > 10 then left[#left + 1] = d end
    end
    near = near or other
    if near and (m.clock % 25 == 0 or #left <= 4 and m.clock % 8 == 0) then
        local group = #left > 4 and left[randNbr(#left)].gsDropGroup or nil
        for _, d in ipairs(left) do
            if (not group or d.gsDropGroup == group) and idle(d) and d.pinned == 0 and math.abs(d.x - near.x) > 250 then
                d.targetx = near.x + randNbr(300) - 150
                d.targety = math.max(40, math.min(680, near.y + randNbr(300) - 150))
            end
        end
    end
    return #left
end

-- The other paratroopers fight where they came down: they don't gather round your squad, but one with
-- nobody in reach works his way toward the nearest American.
function W.sticks()
    local foes = {}
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and d.dead ~= 1 and d.health > 10 then foes[#foes + 1] = d end
    end
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and not mine(d) and living(d) and d.pinned == 0 and idle(d) and randNbr(100) <= 40 then
            local best, away
            for _, f in ipairs(foes) do
                local dist = math.abs(f.x - d.x)
                if not away or dist < away then best, away = f, dist end
            end
            if best and away > 800 then
                d.targetx = d.x + (best.x > d.x and 1 or -1) * (120 + randNbr(160))
                d.targety = math.max(40, math.min(680, d.y + randNbr(120) - 60))
            end
        end
    end
end

function W.setField(m)
    local t, unit, level = W.TYPES[m.type], W.unitOf(), W.LEVELS[m.level]
    local L = player.endLine
    m.clock, m.waves, m.inside, m.shermans, m.done = 0, 0, 0, 0, false

    -- the Americans: as many as the card says
    local own = W.OWN[m.type] -- (script_warMissions.lua)
    local foes, want = {}, (t.hold or t.waves) and 0 or W.count(m)
    for pass = 1, 2 do -- (the master sniper first: he mustn't be one of those left out)
        for i = #player.deployedTroops, 1, -1 do
            local d = player.deployedTroops[i]
            if d.faction == "axis" and not d.gsWarPicked and (pass == 2 or (d.ace or 0) > 0 or d.masterSniper == 1) then
                if #foes < want then
                    foes[#foes + 1], d.gsWarPicked = d, true
                else
                    table.remove(player.deployedTroops, i)
                end
            end
        end
    end
    while #foes < want do
        spawnAxisTroops(L * 0.6, 100 + randNbr(500), "")
        foes[#foes + 1] = player.deployedTroops[#player.deployedTroops]
    end
    W.strays(foes)
    for _, d in ipairs(foes) do harden(d, level) end
    W.commandos(foes)
    for _, d in ipairs(foes) do W.dress(m, d) end -- (Big Red One, Rangers, gunners: script_warForces.lua)

    -- the start: the squad a little forward when it has a line to hold
    local at = t.at or 0
    if at > 0 then
        W.clear(at - 300, at + 300)
        if t.hold then createSuperTrench2(at) end
        local squad = W.squad() -- (six in a line; co-op's others in lines behind, or closer together in a trench)
        local row = t.hold and math.max(6, #squad) or 6
        for i, d in ipairs(squad) do
            if living(d) then stand(d, at + 10 - math.floor((i - 1) / row) * 70, 170 + (i - 1) % row * (row > 6 and 480 / (row - 1) or 90)) end
        end
        player.masterScreenx, player.screenx = at - 600, at - 600
    end
    for i = 1, W.friendsFor(m) do
        if m.type == "blitz" then -- (three lines, the first a little ahead of your squad)
            friend(m.friend, 120 + ((i - 1) % 3) * 150 + randNbr(60), 50 + math.floor((i - 1) / 3) * 115 + randNbr(50))
        else
            friend(m.friend, at > 0 and at - 20 + randNbr(40) or 60 + randNbr(80), 60 + i * 90)
        end
    end

    if m.type == "bunker" then
        local line = 5000
        W.clear(line - 1000, line + 520)
        createSuperTrench2(line)
        createNewBunker2(line + 260, 180, "a")
        createNewBunker2(line + 260, 540, "a")
        local gap = 120 + randNbr(480) -- the weak point
        m.line, m.gap = line, gap -- (the doctrine's tape through it: script_doctrineKit.lua)
        for y = 60, 660, 100 do
            if math.abs(y - gap) > 90 then
                createEntanglement(1, line - 500, y)
                for k = 0, 2 do placeMine2(line - 900 + k * 90 + randNbr(50), y + randNbr(60) - 30, k == 1 and "betty" or "APMine") end
            end
        end
        for i, d in ipairs(foes) do
            if i <= 3 then stand(d, 3000 + randNbr(150), 200 + i * 80)
            elseif i <= 5 then stand(d, line + 260, 180 + i * 5)
            elseif i <= 7 then stand(d, line + 260, 520 + i * 5)
            elseif i <= #foes - 3 then stand(d, line, 60 + ((i - 7) * 97) % 620)
            else stand(d, 6700 + randNbr(150), 200 + (i % 4) * 90) end
        end
    elseif m.type == "command" then
        m.tent = 6000
        W.tent(m.tent, 360)
        for i, d in ipairs(foes) do
            if i <= 3 then stand(d, 3200 + randNbr(150), 200 + i * 80)
            else stand(d, m.tent - 260 + randNbr(420), 150 + ((i * 83) % 420)) end
        end
        createEntanglement(1, m.tent - 520, 180)
        createEntanglement(1, m.tent - 520, 540)
    elseif m.type == "drop" then
        W.dropZone(m, foes, L)
    elseif #foes > 0 then
        groups(foes, 2600, L - 500)
    end
    -- (m.hq: co-op, what the units in it bring; where you wait for them there is no American tent to go to)
    local tents = m.hq or { [unit.hq or "none"] = true }
    if tents.own or tents.us and m.coop and at > 0 then
        W.tent(at > 0 and at - 400 or 500, 520)
    end
    if tents.us and m.type ~= "command" and not (m.coop and at > 0) then
        local x = t.hold and at + 1500 or m.type == "bunker" and 6700 or L * 0.45
        W.tent(x, 330)
        for i = 1, math.min(4, #foes) do
            if m.type ~= "bunker" then stand(foes[i], x + randNbr(300) - 150, 200 + i * 70) end
        end
    end
    if t.tanks then spawnStuart() end -- (the Panzer IV, script_vehicles.lua)
    if t.guns then -- (and a StuG; both stay for the whole push)
        player.deployedVehicles[#player.deployedVehicles].operationalTimer = 1200
        spawnM10()
        player.deployedVehicles[#player.deployedVehicles].operationalTimer = 1200
        anounceStuff("Vorwärts! The whole company attacks!")
    end

    W.gifts(m, friend, at)
    if not m.coop then player.bcModReplacement = (player.bcModReplacement or 0) + (unit.replace or 0) end
    if unit.faust and not m.coop then
        for i = 1, 6 do if living(player.deployedTroops[i]) then W.arm(player.deployedTroops[i], 1, m) end end
    end
    if own then own.field(m, foes) end
    -- (nobody wins these by walking past them)
    if t.noLine then player.miniLine, player.endLine = player.endLine, 99999 end -- (the minimap keeps the field's length)
    if m.type == "drop" then
        W.jump(m)
        anounceStuff("Clear the drop zone!")
    end
    if t.hold then anounceStuff("Hold the trench against " .. W.holding(m) .. " Americans!")
    elseif m.type == "command" then anounceStuff("Take the American HQ!") end
end

local vanillaGo = menu_goButton
function menu_goButton(...)
    local m = W.mission()
    local fresh = m and player.ui_gameStarted ~= 1
    if fresh then
        -- (the three conditions stay, their effects start from nothing: the game takes those off after a mission won only, so after a lost one the
        -- next had them twice, and the Volkssturm 8 replacements; found 2026-12-26)
        bcReset()
        player.ui_mapReset, player.flanking = 1, 0
        player.endLine = W.TYPES[m.type].len
    end
    local results = { vanillaGo(...) }
    if on() then W.enlistSquad() end
    if fresh and player.gameState == 0 then W.setField(m) end
    return unpack(results)
end

-- ---------------------------------------------------------------- things to use lie on the ground
-- Perks, conditions and missions gave a Panzerfaust, a grenade and a first aid kit to whoever, and a right click uses up a man's things in the game's
-- own order. Now they lie in front of your men and each picks up one (owner, 2026-12-29: "it instead drops it on the floor in front of the character,
-- so that the player chooses ... at least 50 or 120 pixels away from the front line"). The game itself has a man put down what he carries when he
-- picks up something else. Only what the unit always has (the Volkssturm's Panzerfaust) and a Tank Hunt's go into his hands, if they are free.
W.LAY = { from = 80, apart = 62, life = 999 }
local HELD = { "molotov", "lootFaust", "lootFrag", "medicBag", "lootSmoke", "contactFrag", "improvedFaust", "fliegerfaust", "blendkorper", "HEMine", "lootNet", "shrek", "shrekAmmo",
    "boysRifle", "pz39", "leuchtPistole", "alarmKit", "detector", "toolBox", "supplyBox", "observationKit", "camo", "shovel", "bangalore", "actionableIntel", "atGrenade" }
function W.handsFree(d) -- (a second Panzerfaust is no second kind of thing)
    for _, k in ipairs(HELD) do if k ~= "lootFaust" and (tonumber(d[k]) or 0) > 0 then return false end end
    return true
end
local told
-- names of the game's loot ("panzerFaust", "frag", "medKit", "molotov"), one in front of each man in turn; m: a Paradrop's lie where they come down
function W.layOut(names, men, m)
    men = men or W.squad()
    local up, front, clear = {}, 0, {}
    for _, d in ipairs(men) do if living(d) then up[#up + 1] = d front = math.max(front, tonumber(d.x) or 0) end end
    if #up == 0 then return end
    local air = m and m.type == "drop" and tonumber(m.zone) and (tonumber(m.clock) or 0) < 5
    for k, name in ipairs(names) do
        local d, row = up[(k - 1) % #up + 1], math.floor((k - 1) / #up)
        local x = (air and m.zone or front) + W.LAY.from + row * W.LAY.apart
        local y = air and (tonumber(m.zoneY) or 360) + ((k - 1) % 6 - 2.5) * W.LAY.apart or tonumber(d.y) or 360
        y = math.max(60, math.min(660, y))
        for _ = 1, 30 do -- (a click takes the nearest: none lies on another)
            local taken = false
            for _, l in ipairs(player.lootables) do if (l.x - x) ^ 2 + (l.y - y) ^ 2 < (W.LAY.apart - 4) ^ 2 then taken = true break end end
            for _, t in ipairs(player.forest or {}) do -- (nor under a tree)
                if not taken and (t.x - x) ^ 2 + (t.y - y) ^ 2 < math.max(60, math.min(110, (tonumber(t.radius) or 0) + 10)) ^ 2 then taken = true end
            end
            if not taken then break end
            y = y + W.LAY.apart / 2
            if y > 660 then y, x = 60 + randNbr(30), x + W.LAY.apart end
        end
        -- (gsYours: the computer's men leave it, script_doctrineKit.lua)
        player.lootables[#player.lootables + 1] = { name = "loot_" .. name, x = x, y = y, size = 10, life = W.LAY.life, flagged = 1, faction = "allied", argument = "",
            rotation = math.rad(randNbr(360)), gsYours = true }
        if told ~= player.missionTime then -- (once for all that lies there now)
            told = player.missionTime
            floatyText(player.lootables[#player.lootables], "Take one each")
        end
    end
end
-- so many Panzerfausts of the unit's own or of a Tank Hunt: in his hands, or before him if he carries something else
function W.arm(d, n, m)
    if W.handsFree(d) then d.lootFaust = n return end -- (n, whatever is left of the last mission's: they don't pile up)
    local names = {}
    for i = 1, n do names[i] = "panzerFaust" end
    W.layOut(names, { d }, m)
end
function W.copies(name, n) local out = {} for i = 1, n do out[i] = name end return out end
-- What one of yours puts down for something else: a grenade too (the game forgets it), and it stays there, not only for a minute
local plainPutDown = dropExtraLoot
if type(plainPutDown) == "function" then
    function dropExtraLoot(name, d, ...)
        if not (G.inGermanCampaign() and type(d) == "table" and mine(d) and player.gameState == 0) then return plainPutDown(name, d, ...) end
        local before = #player.lootables
        local results = { plainPutDown(name, d, ...) }
        for i = before + 1, #player.lootables do player.lootables[i].life, player.lootables[i].gsYours = W.LAY.life, true end
        if (tonumber(d.lootFrag) or 0) > 0 then
            for _ = 1, d.lootFrag do
                player.lootables[#player.lootables + 1] = { name = "loot_frag", x = d.x + randNbr(100) - 50, y = math.max(40, math.min(680, d.y + randNbr(100) - 50)), size = 10,
                    life = W.LAY.life, flagged = 1, faction = "allied", argument = "", rotation = math.rad(randNbr(360)), gsYours = true }
            end
            d.lootFrag = 0
        end
        return unpack(results)
    end
end

-- ---------------------------------------------------------------- while it is fought
-- Won by the game's own rule (every man past the end line), with the line brought to them.
local function win(m)
    m.done = true
    if m.coop then m.won = true return end -- (mnb_coop ends the battle)
    local first
    for i = 1, 6 do
        local d = player.deployedTroops[i]
        if d and mine(d) and d.dead ~= 1 then
            d.x = math.max(d.x, 600) -- (short of 300 the game sees a retreat)
            d.targetx, d.targety = d.x, d.y
            first = math.min(first or d.x, d.x)
        end
    end
    if first then player.endLine = first - 150 end
end
W.win, W.harden, W.stand = win, harden, stand

-- A mission brings what its card shows. The game sends vehicles of its own on top of it: an American radio man or HQ
-- calls them (radioProceedures), an MP on a road redirects one, and a road may bring one by itself (owner, 2026-12-27:
-- "it says Americans 15, so suddenly 2 Jeeps and a freaking half track showed up"). The first two happen inside the
-- infantry's update, so whatever American vehicle appears in there is taken away again.
local function inMission() return W.mission() ~= nil or type(player) == "table" and type(player.gsSpecial) == "table" end
local vanillaInfantryUpdate = infantryUpdate
function infantryUpdate(...)
    if not inMission() then return vanillaInfantryUpdate(...) end
    local had = {}
    for _, v in ipairs(player.deployedVehicles) do had[v] = true end
    local results = { vanillaInfantryUpdate(...) }
    local list = player.deployedVehicles
    for i = #list, 1, -1 do
        if list[i].faction == "axis" and not had[list[i]] then table.remove(list, i) end
    end
    return unpack(results)
end
local vanillaRoadCheck = roadCheck
function roadCheck(...)
    if inMission() then return end
    return vanillaRoadCheck(...)
end

-- Lost although men are standing: said first, then the game's own end of a lost mission (its retreat, urb_engine.lua ~6740).
function W.fail(m, why)
    if m.failed then return end
    m.failed = m.clock + 4
    anounceStuff(why)
end
local function lose(m)
    if m.coop then m.lost = true return end -- (the same)
    player.ui_mapReset, player.ui_sack = 0, 1
    postMissionAdmin()
    pcall(love.audio.stop)
    if player.option_music == 1 then pcall(function() squadLost:clone():play() end) end
    menuPage = 5
end

function W.friendsFollow() -- (until 2026-12-28; script_warFriends.lua puts its own in this one's place)
    local front = 0
    for _, d in ipairs(player.deployedTroops) do
        if mine(d) and living(d) then front = math.max(front, d.x) end
    end
    if front == 0 then return end
    for _, d in ipairs(player.deployedTroops) do
        if d.gsBehind and living(d) then -- (the man the SS guard: a good way back)
            if idle(d) and (d.x < front - 700 or d.x > front - 250) then d.targetx = math.max(60, front - 450) end
        elseif d.faction == "allied" and d.gsWarMan and not mine(d) and living(d) and d.pinned == 0
            and (idle(d) and d.x < front - 260 or (d.targetx or 0) > front + 200) then -- (the game sends them ahead by itself)
            d.targetx = math.max(60, front - 160 + randNbr(260))
            d.targety = math.max(40, math.min(680, d.y + randNbr(120) - 60))
        end
    end
end

-- The company in a Blitz goes forward by itself, in short rushes, up to AHEAD px in front of your squad: it doesn't
-- win or die at the far end without you. Whoever has an American in reach mostly stays and fires.
W.AHEAD = 450
function W.pushOn(clock)
    local front, foes = 0, {}
    for _, d in ipairs(player.deployedTroops) do
        if mine(d) and living(d) then front = math.max(front, d.x)
        elseif d.faction == "axis" and living(d) and d.health > 10 then foes[#foes + 1] = d end
    end
    if front == 0 then return end
    local limit = front + W.AHEAD
    for _, d in ipairs(player.deployedTroops) do
        local friendly = d.faction == "allied" and d.gsWarMan and not mine(d) and living(d)
        -- (the game sends its own soldiers forward too, without looking back)
        if friendly and (d.targetx or 0) > limit then d.targetx = limit - randNbr(120) end
        if d.gsBehind and living(d) then
            if idle(d) and (d.x < front - 700 or d.x > front - 250) then d.targetx = math.max(60, front - 450) end
        elseif friendly and clock % 2 == 0 and d.pinned == 0 and idle(d) then
            local near = false
            for _, f in ipairs(foes) do
                if math.abs(f.x - d.x) < 420 and math.abs(f.y - d.y) < 420 then near = true break end
            end
            if randNbr(100) <= (near and 12 or 55) then
                local to = d.x < front - 400 and front - 200 + randNbr(300) or math.min(d.x + 90 + randNbr(170), limit)
                if to > d.x + 40 then
                    d.targetx = to
                    d.targety = math.max(40, math.min(680, d.y + randNbr(120) - 60))
                end
            end
        end
    end
end

-- The Americans' own tanks where the card promises them: the first in a Counterattack, both in a Blitz. Each comes at its second,
-- or as soon as your squad has that share of the field behind it (a quick squad is through a Blitz in 3 and a half minutes).
-- They drive in from the end of this field. The game makes them at x 12750 for its own field of 12600 and takes away
-- whatever stands 500 px past the end line (vehicleCleanup), so on our 10000 they were gone at once (a player's report, 2026-12-26).
W.SHERMANS = { { at = 90, ground = 0.25 }, { at = 210, ground = 0.5 } }
function W.shermans(m, count)
    local n = (m.shermans or 0) + 1
    local due, front = n <= count and W.SHERMANS[n], 0
    if not due then return end
    for _, d in ipairs(player.deployedTroops) do
        if mine(d) and living(d) then front = math.max(front, d.x) end
    end
    if m.clock < due.at and front < player.endLine * due.ground then return end
    m.shermans = n
    local before = #player.deployedVehicles
    spawnPanzer() -- (theirs: a Sherman)
    if #player.deployedVehicles == before then return end
    local v = player.deployedVehicles[#player.deployedVehicles]
    v.x = player.endLine + 300
    v.targetx, v.operationalTimer = v.x, 1200 -- (it stays for the whole push, as yours do)
end

-- A held trench (owner, 2026-12-27: a number of Americans, not 8 minutes of waiting): they come in groups, the next as
-- soon as the last is nearly gone, or after GAP seconds, so clearing them fast ends it sooner and they never let up.
W.GROUP, W.GAP = 4, 40
function W.groupSize(m, n) return n + math.max(0, (tonumber(m.players) or 1) - 1) end -- (co-op: a man more in each group for every player past the first, not only more groups)
function W.relieved(n) -- (the Luftwaffe's doctrine: RELIEVED EARLY, a quarter fewer)
    if W.knows and W.knows("RELIEVED EARLY") then return math.ceil(n * 3 / 4) end
    return n
end
function W.holding(m) return W.relieved(W.count(m)) end

function W.second(m)
    local t, level = W.TYPES[m.type], W.LEVELS[m.level]
    m.clock = m.clock + 1
    bringBack()
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and not d.gsWarMan then -- (the game's own counterattacks, the men out of a lorry)
            harden(d, level)
            W.dress(m, d)
        end
    end
    if m.done then return win(m) end -- (again: a replacement may have walked in behind the line since)
    if m.failed then
        if m.clock >= m.failed then lose(m) end
        return
    end
    W.conditionSecond(m)
    if W.OWN[m.type] then
        W.OWN[m.type].second(m)
        if not m.done and m.type ~= "hunt" and m.clock % 3 == 0 then W.friendsFollow() end -- (there they stay in their houses)
        return
    end
    if t.hold then
        player.immobility = -240 -- (standing still is the order: no counterattack for it on top)
        local all = W.holding(m)
        local size = W.groupSize(m, t.group or W.GROUP)
        local waves = math.ceil(all / size)
        if t.blitzes then waves = m.lastWave or math.huge end -- (Berlin: script_warBerlin.lua says who comes when)
        local fighting = 0
        local since = m.clock - (m.sent or 0)
        -- (a minute after the last group they come right into the trench: three of them stood 350 px off for good, 2026-12-28)
        local off, to = 500, 250
        if m.waves >= waves and since >= 60 then off, to = 60, 0 end
        for _, d in ipairs(player.deployedTroops) do
            if d.faction == "axis" and living(d) and d.health > 10 and d.retreating ~= 1 then
                fighting = fighting + 1
                -- (none of them sits out there: every few seconds a man standing off comes closer)
                if m.clock % 8 == 0 and d.pinned == 0 and d.x > t.at + off then
                    if (tonumber(d.observing) or 0) > 0 then -- (the game's spotter stands back with his binoculars for good)
                        removeBuffByTag("observe", d)
                        d.observing = 0
                    end
                    if d.state == "observe" then d.state = "idle" end
                    if idle(d) or d.state == "idle" then d.targetx = math.max(t.at + to, d.x - 250) end
                end
            end
        end
        if m.waves >= waves and m.sent ~= m.clock then W.markLast() end
        local due = m.waves == 0 and m.clock >= 20 or m.waves > 0 and (fighting <= 1 and since >= 5 or since >= W.GAP)
        local before = m.waves * size
        local n = math.min(size, all - before)
        if t.blitzes then
            before = m.came or 0
            n = m.lastWave and 0 or W.blitz(m, all, fighting)
            due = n > 0
        end
        if m.waves < waves and due then
            m.waves, m.sent = m.waves + 1, m.clock
            if m.waves == waves and waves > 1 then anounceStuff("The last of them!") end
            local y = t.blitzes and 40 + randNbr(math.max(1, 640 - n * 55)) or 120 + randNbr(300)
            for k = 1, n do
                spawnAxisTroops(3200 + randNbr(150), y + k * (t.blitzes and 55 or 45), "frontal")
                local d = player.deployedTroops[#player.deployedTroops]
                harden(d, level)
                -- (the last to come are the commandos)
                if checkBc(56) and before + k > all - W.SQUAD then
                    d.tag = "axis"
                    G.makeCommando(d, before + k == all)
                end
                W.dress(m, d)
            end
        end
        -- (counted before this second's group came; a straggler or two who never come on don't keep you in the trench)
        -- (nor four who lie pinned out there for good, 3 minutes after the last group: 2026-12-28)
        local over = fighting == 0 or fighting <= 2 and since >= 90 or fighting <= 4 and since >= 180
        if m.waves >= waves and over and m.sent ~= m.clock then
            anounceStuff("You held them!")
            win(m)
        end
    elseif m.type == "command" then
        local guards, inside, stands = 0, false, false
        for _, f in ipairs(player.groundType) do -- (the tent's floor, what inHQTent looks for)
            if f.name == "wood" and f.cover == 15 and math.abs(f.x + (f.width or 0) / 2 - m.tent) < 100 then stands = true end
        end
        -- Blown up (a stray shell, the owner's run 2026-12-23): it counts as taken by whoever holds its place
        if not stands and not m.gone then
            m.gone = true
            anounceStuff("Their HQ is blown up! Clear the place and hold it")
        end
        local quick = W.knows and W.knows("QUICK HANDS") -- (the SS's and the Brandenburgers' doctrine)
        local near = {}
        for _, d in ipairs(player.deployedTroops) do
            if living(d) and d.health > 10 then
                if d.faction == "axis" and math.abs(d.x - m.tent) < (quick and 250 or 500) then guards = guards + 1 near[#near + 1] = d
                elseif mine(d) and math.abs(d.x - m.tent) < 200 and (m.gone or inHQTent(d)) then inside = true end
            end
        end
        m.inside = inside and guards == 0 and m.inside + 1 or 0
        -- (owner, 2026-12-27: "I put my guy on the tent, but nothing was showing up": one American still near stopped the
        -- count, and nothing said so, nor did the count show)
        local need = quick and 5 or 10
        if inside and guards > 0 and m.clock - (m.told or -9) >= 4 then
            m.told = m.clock
            anounceStuff(guards == 1 and "One American is still near the tent!" or guards .. " Americans are still near the tent!")
            for _, d in ipairs(near) do d.gsLast, d.flagged = true, math.max(tonumber(d.flagged) or 0, 6) end -- (marked, to be found)
        end
        if m.inside >= 1 and m.inside < need then anounceStuff((m.gone and "Hold this place! " or "Hold the tent! ") .. need - m.inside + 1) end
        if m.inside >= need then
            anounceStuff(m.gone and "The HQ is no more!" or "The HQ is ours!")
            win(m)
        end
    elseif m.type == "drop" then
        player.immobility = -240 -- (the fight is here: no counterattack from the game's far end)
        if W.dropSecond(m) then win(m) end
    elseif t.tanks then
        W.shermans(m, t.guns and 2 or 1)
    end
    if t.more and t.more[m.clock] then
        for i = 1, W.friendsFor(m, t.more[m.clock]) do friend(m.friend, 40 + randNbr(80), 60 + i * 110) end
        anounceStuff("More of our men are coming up!")
    end
    if m.type == "blitz" then
        W.pushOn(m.clock)
    elseif m.type ~= "drop" and m.clock % 3 == 0 then
        W.friendsFollow()
    end
end

local lastTime
local vanillaUpdate = love.update
function love.update(...)
    local results = { vanillaUpdate(...) }
    if type(player) == "table" and not on() and player.gameState == 0 and G.inGermanCampaign() then hideRoles() end -- (co-op)
    if type(player) == "table" and on() then
        if player.gameState == 0 then
            hideRoles()
            local m = W.mission()
            if m and m.clock and m.air then W.inTheAir(m) end
            -- a replacement walks in from x 50, and short of 300 the game takes a man for a runaway: with
            -- nobody else standing that was a mission lost
            for i = 1, m and 6 or 0 do
                local d = player.deployedTroops[i]
                if d and d.dead ~= 1 and d.x < 310 and (d.targetx or 0) > 310 then d.x = 310 end
            end
            if m and m.clock and player.missionTime ~= lastTime then
                lastTime = player.missionTime
                W.second(m)
                W.enlistSquad() -- (a replacement who walked in)
            end
        end
    end
    return unpack(results)
end

return W
