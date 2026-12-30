-- =========================================================
-- germanSide: who the Americans of a mission are (plans/difficulty.md, step 1; owner, 2026-12-27: "the whole point is
-- that it adds new content to campaign" and "I don't think it makes any sense to lock unit types behind difficulty")
-- Every mission has a main force, named on its card (W.MAIN; owner, 2026-12-28: "it still feels like we're just engaging mostly 29th and
-- Big Red 1 ... it should be reorganized. So we have the units, we just need to improve it"): each of yours has its twin over there. Some bring
-- a few Rangers or machine gunners of others besides. Until then it was the 29th or the Big Red One, everybody else a handful of men. Any of
-- them comes on any difficulty: the level says how good they are (W.share of a unit's own bonus, nothing on EASY, all of it on MASTERS) and
-- how many specialists there are. A better man takes the place of a rifleman or more, so fewer come (W.fewer, on the card).
-- Who comes is worked out from the card itself (W.force), never stored: the co-op hands on a fixed list of fields, and
-- cards already on offer in a save get theirs too.
-- The British commandos stay battle condition 56 (script_conditions.lua).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war

-- The longer the war, the more they bring (plans/long-war.md; owner, 2026-12-28: "the longer it goes, the more vehicles, the more
-- units, the better gun type of shit"). A day is a mission; the numbers in five columns go by the steps.
W.STAGES = { 1, 10, 20, 35, 60 }
W.FORCE = {
    main = {                                        -- whose mission it is, in %; the 29th's is the rest (40, 36, 30, 24, 20)
        { "bro", 15, 16, 18, 20, 20 }, { "vg", 15, 16, 18, 20, 20 }, { "airborne", 10, 11, 13, 15, 15 }, { "ranger", 5, 7, 10, 12, 15 },
        { "scout", 5, 6, 8, 9, 10 }, { "french", 10, 8, 3, 0, 0 },
    },
    ranger = { 10, 20, 30, 35, 40 }, gunner = { 15, 25, 30, 40, 50 }, -- % that bring a few of them besides
    french = { 25, 20, 10, 0, 0 }, france = 105,    -- % of the 29th's missions with a third Frenchmen; the last map in France
    officer = { 0, 11, 25, 38, 52 },                -- % who get one for certain: with the game's own 1 in 60 a man 27, 35, 45, 55, 65
    share = 0.10, perLevel = 0.02, least = 2,       -- how many of the men are Rangers, and how many gunners
    more = { 0, 0, 0, 1, 2 },
    better = { 0, 15, 35, 60, 85 },                 -- % of the Springfields that are something better
}
-- what a rifleman gets for his Springfield: 45% Garand, 20% carbine, 20% submachine gun, 15% BAR
W.BETTER_GUNS = { "m1", "m1", "m1", "m1", "m1", "m1", "m1", "m1", "m1", "m1Carbine", "m1Carbine", "m1Carbine", "m1Carbine", "m3", "m3", "tommy", "tommy",
    "bar", "bar", "bar" }
-- skill, health: all of a unit's bonus, on top of the mission's level. worth: riflemen more than one that he counts for
-- (measured, plans/difficulty.md); always: a machine gun is one on EASY too
W.SPECIAL = {
    bro = { skill = 10, health = 0, worth = 0 }, -- (at 0.3 their missions were the easy ones: tools/doctrineFights WHAT=who)
    ranger = { skill = 10, health = 45, worth = 0.5, talk = "Rangers" },
    gunner = { skill = 0, health = 0, worth = 0.3, always = true, talk = "machine guns" },
    para = { skill = 5, health = 25 }, -- (battle condition 53 brings them too)
    vg = { skill = -8, health = 0, always = true }, -- (fresh men: poor shots on every level)
}
-- A main force. card, enemy: its name on the card and in the briefing; kind: its bonus (W.SPECIAL); worth: riflemen more than one that a man of it
-- counts for, so that many fewer come (below 0: more); least: the share of that on EASY; guns: instead of his Springfield; tag, name: the
-- game's unit underneath, whose uniform he wears (script_costume.lua); not_: the missions it doesn't come to
W.MAIN = {
    ["29th"] = { card = "29TH DIVISION", enemy = "29th Infantry" },
    bro = { card = "BIG RED ONE", enemy = "Big Red One", kind = "bro" },
    vg = { card = "REPLACEMENTS", enemy = "Fresh replacements", kind = "vg", worth = -0.25, tag = "vg", name = "VolksGrenadier soldier", old = true,
        talk = "The Americans are fresh replacements: many of them, but poor shots." },
    airborne = { card = "AIRBORNE", enemy = "Airborne", kind = "para", worth = 0.3, least = 0.4, tag = "fj", name = "Fallschirmjager soldier",
        guns = { "m1Carbine", "m1Carbine", "m1", "m1", "m1", "tommy", "m3", "bar" }, not_ = { hunt = true, ambush = true }, talk = "The Americans are paratroopers: tough, and some may jump in on you." },
    ranger = { card = "RANGERS", enemy = "Rangers", kind = "ranger", worth = 0.4, least = 0.4, tag = "ss", name = "SS soldier",
        talk = "The Americans are Rangers: not many, but every one of them is dangerous." },
    scout = { card = "SCOUTS", enemy = "Scouts", worth = 0, tag = "jager", name = "Scout", speed = 95, guns = { "m1Carbine", "m1Carbine", "m1Carbine", "m1" },
        not_ = { hunt = true, ambush = true, bunker = true, blitz = true, berlin = true }, talk = "The Americans are Scouts: fast, and they like to come from behind." },
    french = { card = "FRENCHIES", enemy = "French Resistance", worth = -1 / 3, not_ = { hunt = true, ambush = true, bunker = true, command = true, road = true, drop = true, guns = true },
        talk = "French partisans fight here for the Americans: many of them, but weak." },
}
-- The Big Red One's guns here: Classic's mix (G.BRO_GUNS) is half short guns, and on a mission's long ground that made them the easier
-- division. More Garands, and still enough bursts to pin you.
W.BRO_GUNS = { "m1", "m1", "m1", "m1", "m1", "m1", "bar", "tommy", "m3", "sten" }
local NOT_THEIRS = { alliance = true, turncoat = true } -- (against Germans, or half of them are)
local NO_GUNNERS = { hunt = true }                      -- (they walk in beside the tanks)

function W.share(level) return math.max(0, math.min(1, ((tonumber(level) or 1) - 1) / (#W.LEVELS - 1))) end

-- which of the five columns. The card knows its day (W.offer in script_warYears.lua; the co-op passes it on). Berlin is what it was measured as.
function W.stage(m)
    if type(m) == "table" and m.type == "berlin" then return 3 end
    local war = type(player) == "table" and type(player.gsWar) == "table" and player.gsWar
    local day, stage = type(m) == "table" and tonumber(m.day) or war and tonumber(war.day) or 1, 1
    for i, from in ipairs(W.STAGES) do if day >= from then stage = i end end
    return stage
end

-- { main = whose mission it is (W.MAIN), bro = is that the Big Red One, units = { "ranger", "gunner" }, either or none besides (unit: the first),
-- french = a third of them are, officer, dice() = the card's next d100 (script_warLong.lua goes on with it) }; nil for a mission without Americans
-- of its own. The same card gives the same answer every time and on every PC. Berlin has four, one after the other: script_warBerlin.lua.
local function normal(f) -- (W.try, the tests)
    f.units = f.units or { f.unit }
    f.unit = f.units[1]
    f.main = f.main or f.bro and "bro" or "29th"
    f.bro = f.main == "bro"
    return f
end
local function mainOf(m, dice, stage)
    for _, f in ipairs(W.FORCE.main) do
        if dice <= f[stage + 1] then
            local kind = f[1]
            if kind == "french" and (m.map > W.FORCE.france or W.MAIN.french.not_[m.type]) then kind = "vg" end -- (out of France: fresh men)
            return W.MAIN[kind].not_ and W.MAIN[kind].not_[m.type] and "29th" or kind
        end
        dice = dice - f[stage + 1]
    end
    return "29th"
end
function W.force(m)
    if type(m) ~= "table" or not m.type or not m.map or not m.level or NOT_THEIRS[m.type] then return nil end
    if m.type == "berlin" then return normal(W.berlinForce(m)) end
    if type(m.forced) == "table" then return normal(m.forced) end
    local h = 7
    local words = table.concat({ m.type, m.map, m.level, tostring(m.friend) }, " ")
    for i = 1, #words do h = (h * 31 + words:byte(i)) % 1000003 end
    local function roll()
        for _ = 1, 3 do h = (h * 48271 + 11) % 2147483647 end
        return h % 100 + 1
    end
    local F, stage = W.FORCE, W.stage(m)
    local main, ranger, gunner, french, officer = roll(), roll(), roll(), roll(), roll()
    local force = { main = mainOf(m, main, stage), units = {}, dice = roll }
    force.bro = force.main == "bro"
    local more = W.teamOdds(m) -- (co-op: script_warLong.lua W.TEAM)
    if ranger <= F.ranger[stage] + more and force.main ~= "ranger" then force.units[1] = "ranger" end
    if gunner <= F.gunner[stage] + more and not NO_GUNNERS[m.type] then force.units[#force.units + 1] = "gunner" end
    if more > 0 and #force.units == 0 and force.main ~= "ranger" then force.units[1] = "ranger" end -- (co-op: always a few of somebody better, in place of others)
    force.unit = force.units[1]
    force.french = force.main == "29th" and not W.MAIN.french.not_[m.type] and m.map <= F.france and french <= F.french[stage] or false
    force.officer = officer <= F.officer[stage] + more
    return force
end

-- how many of n men are Rangers, or gunners
function W.specialists(m, n)
    local F = W.FORCE
    return math.min(math.floor(n / (#W.force(m).units > 1 and 4 or 2)),
        math.max(F.least, math.floor(n * (F.share + F.perLevel * m.level) + 0.5)) + F.more[W.stage(m)])
end

-- how many of n men are French: a third of those there would be, and for every two of them one more came (W.fewer)
function W.frenchmen(n) return math.floor(n * 2 / 7 + 0.5) end

-- how many fewer come because of who they are, out of m.us (below 0: more, with Frenchmen)
function W.fewer(m)
    local force, us = W.force(m), tonumber(m.us) or 0
    if not force then return 0 end
    local share, less = W.share(m.level), 0
    for _, unit in ipairs(force.units) do
        local S = W.SPECIAL[unit]
        less = less + W.specialists(m, us) * S.worth * (S.always and 1 or share)
    end
    local main = W.MAIN[force.main]
    local each = main.worth or 0
    if each > 0 then each = each * (main.least + (1 - main.least) * share) end
    less = less + us * each / (1 + each) -- (below 0: that many more)
    local more = force.french and math.floor(math.floor(us / 3) / 2) or 0
    return math.min(math.floor(less + 0.5), us - 6) - more
end

-- the words: on the card in place of AMERICANS, the briefing's enemy, and what is said about them there
function W.division(m)
    local force = W.force(m)
    return force and m.type ~= "berlin" and W.MAIN[force.main].card or "AMERICANS"
end
function W.enemyWords(m)
    local force = W.force(m)
    return force and m.type ~= "berlin" and W.MAIN[force.main].enemy or "U.S. infantry"
end
function W.rumour(m)
    local force = W.force(m)
    if not force or m.type == "berlin" then return "" end
    local talk, main = {}, W.MAIN[force.main].talk
    if not checkBc(56) then for i, unit in ipairs(force.units) do talk[i] = unit == "ranger" and W.MAIN[force.main].land and "commandos" or W.SPECIAL[unit].talk end end -- (land: not Americans; script_allyLooks.lua)
    return (W.steps(m) > 0 and " You have won " .. m.wins .. " in a row: they send better men." or "") .. (main and " " .. main or "") .. (#talk > 0 and " Prisoners talk about " .. table.concat(talk, " and ") .. "." or "") .. (force.french and " French partisans fight for the Americans." or "")
end

-- ---------------------------------------------------------------- the men
-- A field of the game's own has others strewn in by dice (bcChecks.lua ~628): Air Corps, partisans, replacements, its own
-- Rangers. In a mission they are riflemen like the others (script_war.lua harden). The master sniper keeps his rifle and his eye.
local STRAY = { luft = true, volks = true, vg = true, feld = true, ss = true }
function W.plainMan(d)
    d.tag, d.name, d.modularVariant = "axis", "Wehrmacht soldier", nil
    if d.masterSniper == 1 then return end
    d.spec, d.maxHealth, d.skill = "", 0, 0
    weaponCreator(d.weapon, "k98")
end
function W.stray(d) return STRAY[d.tag] == true end
function W.strays(list) -- a new field: nobody has jumped yet either (conditions 53 and 54 bring theirs later)
    for _, d in ipairs(list) do if STRAY[d.tag] or d.tag == "fj" or d.tag == "jager" then W.plainMan(d) end end
end

local function better(d, kind, share)
    local S = W.SPECIAL[kind]
    local health = math.floor(S.health * share + 0.5)
    d.maxHealth, d.health = d.maxHealth + health, d.health + health
    d.skill = d.skill + math.floor(S.skill * share + 0.5)
end

local PLAIN_RIFLE = { k98 = true, springfield = true }
local MAKE = {
    ranger = function(d)
        d.tag, d.name, d.gsCrowd, d.gsRanger = "ss", "SS soldier", nil, true -- (the game's SS underneath: script_costume.lua G.UNIFORMS)
        weaponCreator(d.weapon, G.RANGER_GUNS[randNbr(#G.RANGER_GUNS)])
    end,
    gunner = function(d)
        d.spec, d.gsGunner = "gunner", true
        weaponCreator(d.weapon, G.ANSWER.guns[randNbr(#G.ANSWER.guns)])
    end,
}
-- a partisan: the game's Volkssturm underneath (half health, half morale, a few odd guns)
local function makeFrench(d)
    if PLAIN_RIFLE[d.weapon.tag] then weaponCreator(d.weapon, "k98") end
    volksify(d)
end

-- One American of the mission, after harden: he becomes what he is. The specialists are spread evenly over the men as they come.
function W.dress(m, d)
    if d.gsForce or d.faction ~= "axis" or d.gsRogue or d.gsUsCommando then return end
    local force = W.force(m)
    if not force then return end
    d.gsForce = true
    if W.MAIN[force.main].kit then d.gsArmy = force.main end -- (his officer and his guards are of the same army: script_allyLooks.lua G.regimentLook)
    local share = W.share(m.level)
    if d.tag == "fj" then return better(d, "para", share) end
    if d.tag ~= "axis" then return end -- (an officer, a Scout)
    m.dressed = (m.dressed or 0) + 1
    if d.masterSniper == 1 then return end
    if force.bro then
        d.gsCrowd, d.gsEliteRolled, d.name = true, true, "Big Red One soldier"
        better(d, "bro", share)
        if PLAIN_RIFLE[d.weapon.tag] then weaponCreator(d.weapon, W.BRO_GUNS[randNbr(#W.BRO_GUNS)]) end
    end
    local n = tonumber(m.actMen) or W.count(m) -- (actMen: of this blitz, in Berlin)
    if type(m.special) ~= "table" then m.special = {} end
    local function due(kind, all)
        if (m.special[kind] or 0) >= math.min(all, math.floor(m.dressed * all / n + 0.5)) then return false end
        m.special[kind] = (m.special[kind] or 0) + 1
        return true
    end
    if d.pionier ~= 1 then
        if not checkBc(56) then -- (the Red Berets are enough)
            for _, unit in ipairs(force.units) do
                if due(unit, W.specialists(m, n)) then
                    if unit == "ranger" and force.bro then d.skill = d.skill - math.floor(W.SPECIAL.bro.skill * share + 0.5) end -- (one or the other)
                    better(d, unit, share)
                    return MAKE[unit](d)
                end
            end
        end
        if force.french and d.spec == "" and due("french", W.frenchmen(n)) then return makeFrench(d) end
        if force.main == "french" and not d.gsUsCommando then return makeFrench(d) end
        local main = W.MAIN[force.main]
        if main.kit then d.gsRegiment = force.main end -- (script_warAllies.lua)
        if main.tag or main.kit then
            -- (gsMain: still a plain man of theirs, whoever's uniform it is: he may take a radio, guard a tent, jump)
            d.tag, d.name, d.gsCrowd, d.gsMain, d.gsRanger = main.tag or "axis", main.name, nil, true, main.tag == "ss" or nil
            d.speed = main.speed or d.speed
            if main.tag == "jager" then d.gsScout = true end
            if main.kind then better(d, main.kind, W.SPECIAL[main.kind].always and 1 or share) end
            local guns = main.guns or main.tag == "ss" and G.RANGER_GUNS
            if guns and PLAIN_RIFLE[d.weapon.tag] then weaponCreator(d.weapon, guns[randNbr(#guns)]) end
            if main.old then return end -- (they have what was left in the depot)
        end
    end
    if PLAIN_RIFLE[d.weapon.tag] and m.type ~= "berlin" and randNbr(100) <= W.FORCE.better[W.stage(m)] then
        weaponCreator(d.weapon, W.BETTER_GUNS[randNbr(#W.BETTER_GUNS)])
    end
end

-- An MP: he guards a place (script_warLong.lua). The game's +100 health on top of a mission's own would be 200 and more; +50 on MASTERS here
function W.makePolice(m, d)
    local health = d.maxHealth
    if PLAIN_RIFLE[d.weapon.tag] or d.gsCrowd or d.gsMain then weaponCreator(d.weapon, "k98") end -- (his Thompson)
    d.tag, d.gsCrowd, d.gsMain, d.gsRanger, d.gsScout, d.modularVariant = "axis", nil, nil, nil, nil, nil
    d.gsRegiment = nil
    feldefy(d)
    d.maxHealth = health + math.floor(50 * W.share(m.level) + 0.5)
    d.health = d.maxHealth
end

-- The game lets its SS turn your artillery on you, nearly always (axisCounterIntel). Not the Rangers of a mission.
local plainCounterIntel = axisCounterIntel
function axisCounterIntel(...)
    if W.mission() or G.inGermanCampaign() and type(player.gsSpecial) == "table" then return false end
    return plainCounterIntel(...)
end

-- For trying one out, from the console on the missions page: today's three cards become that.
--   germanSide.war.try(6, "bro", "ranger")     level 1-6; "29th", "bro", "vg", "airborne", "ranger", "scout", "french", "british", "canadian" or "armored"; "ranger", "gunner" or nothing
function W.try(level, division, unit)
    division = division or "29th"
    if not W.MAIN[division] then return "No such division: " .. tostring(division) end
    local war = type(player) == "table" and player.gsWar
    if not (W.on() and war and war.offers) or player.ui_gameStarted == 1 then return "Open a German war's missions first" end
    if unit and not MAKE[unit] then return "No such unit: " .. tostring(unit) end
    for _, m in ipairs(war.offers) do
        local to = math.max(1, math.min(#W.LEVELS, math.floor(tonumber(level) or m.level)))
        m.us, m.base = (m.base or m.us) + (to - m.level) * 2, nil
        m.level, m.forced = to, { main = division, unit = unit, drop = division == "airborne", scouts = division == "scout", brings = true }
    end
    return "The three missions are changed"
end

--   germanSide.war.tryDay(40)     today's three cards as they would be on day 40 (the war's own day stays)
function W.tryDay(day)
    local war = type(player) == "table" and player.gsWar
    day = tonumber(day)
    if not (W.on() and war and war.offers and day) or player.ui_gameStarted == 1 then return "Open a German war's missions first" end
    for _, m in ipairs(war.offers) do m.day, m.forced = math.max(1, math.floor(day)), nil end
    return "The three missions are as on day " .. day
end

return W
