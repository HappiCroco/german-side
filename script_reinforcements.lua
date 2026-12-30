-- =========================================================
-- germanSide: reinforcements by group, then job (step 13c)
-- On the German side the reinforcements button opens a bar of our own (mnb2MenuDisplay
-- GS_MENU, a value the game doesn't use, so its own recruit bar and the recruit buttons
-- other mods add to it stay away). First you pick a group (who he is: Volkssturm,
-- Wehrmacht, Luftwaffe, Jäger, Fallschirmjäger, Feldgendarmerie, SS, Brandenburger),
-- then a job (what he does: rifleman, medic, pioneer, radio man, Panzerschreck, MG
-- gunner, sniper, mortar, crew, officer). Price = the group's + the job's.
-- The job is the game's own recruit (mnb2CallReinfButton with that type: its gear and
-- skills, the TP it takes); then he gets the German numbers (script_hardMode.lua) and
-- the group's changes, taken from what the game does to its own German specials
-- (ai.lua createSS, createFJs, createFelds, luftefy, volksify, jagerify). His look
-- follows the group (script_costume.lua, soldier.gsGroup).
-- A purchase is a squad (owner, 2026-11-27: "we are gaining them through numbers"): the man
-- you chose plus the group's extras (men - 1), random jobs from EXTRA_JOBS, for no more TP.
-- A squad counts as one deploy toward the Victoria Cross's 2,500 (player.mnb2vcDeploy).
-- (0.17.0 tried a lone 1 TP Wehrmacht man plus a "Squads" page with squads priced as one man;
-- owner, 2026-12-18, back to this: "the way it was before was better, but instead of 3 TP for
-- 3 Wehrmacht, it was 2 TP for 3 Wehrmacht"; the Volkssturm at 1 TP was "asking for Volkssturm
-- spam": 3 men, 75 effective health and 3 rifles against one Wehrmacht man.)
-- The paradrop and the Sarge (the "super Jäger", only one) keep their own buttons.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

-- mnb2MenuDisplay values of our bar (classicSpecialists uses 41 and 42): GS_MENU the groups,
-- GS_MENU + i the jobs of group i (45-53). The open group lives in the menu number, not in
-- a variable of ours, so co-op's host knows which page each teammate has open (it replays
-- their click with their menu number: script_coop.lua).
G.GS_MENU = 44

-- the group whose jobs are open, or nil
function G.openGroupId()
    local i = (tonumber(mnb2MenuDisplay) or 0) - G.GS_MENU
    local g = G.GROUPS and G.GROUPS[i]
    return i >= 1 and g and g.id or nil
end

-- our bar is showing (the groups or a group's jobs)
function G.inOurBar()
    return mnb2MenuDisplay == G.GS_MENU or G.openGroupId() ~= nil
end

-- Groups, cheapest first. health/skill/morale: added (or "x" multiplied) to the German
-- numbers; guns: what the group carries instead of the plain rifle (chance in %; one of
-- the list, a gun listed twice comes twice as often). Owner, 2026-11-27: paying more must
-- not be a gamble on the gun, so every group above the Wehrmacht always has its own (only
-- the Volkssturm scrapes by), and the lists are the game's own for that German unit
-- (ai.lua createFJs, createFelds, createLuft, createSS, createVolksSturm, jagerify; their
-- MGs come with the MG job), the Jäger's widened by the owner with the MP 40 and FG 42.
-- Prices are whole squads' (owner, 2026-12-17, "the Wehrmacht costs 3 TP and we start from
-- there", the others priced by their worth next to it: sqrt(skill x health) x men, plus their
-- traits). Owner, 2026-12-18: the Wehrmacht's 3 men for 2 TP, the Volksgrenadiers and the
-- Luftwaffe 3, the rest kept (the Volkssturm 2 like the Wehrmacht: three half-strength men are no
-- better a buy, their Panzerfausts and refills are why you take them). They are the panic button (owner, 2026-12-30), so they stay at 2:
-- bodies and a Panzerfaust at once when a line breaks, nothing to live on (no prisoners: script_spoils.lua).
-- skill: the group's combat skill, a plain roll between the two (G.rollSkill, script_hardMode.lua;
-- since 2026-12-17, owner: "a straightforward number", no rare sharpshooter), then the job's
-- change (medic and crew half, sniper and officer +5). The levels (owner, 2026-12-14: "buying a
-- more expensive unit makes more sense"; Volkssturm ~10, Wehrmacht ~15, Luftwaffe ~13, Feld ~10,
-- Fallschirmjäger 20-25, Brandenburger ~30; the Jäger's and the SS's are ours), each +-3.
-- The game's own Germans are nearly all skill 6, so these differences are ours, kept on purpose.
-- The infantry tree (2026-12-16, owner; plans/steps.md step 20): the Volkssturm's dead may bring
-- 4 more for free, the game's own Volkssturm rule at its own 4% (script_groups.lua); the Luftwaffe's hold fast
-- spreads (script_groups.lua).
-- Jobs (owner, 2026-12-17: the Wehrmacht "the only one" with the mortar, the marksman "and so
-- on"; the others are bought for what they do themselves): the sniper and the mortar are the
-- Wehrmacht's alone; the MG stays where the game's own unit carries MGs (createLuft, createFJs,
-- createSS, createVolksGrenadier: MG 15 / MG 34 / MG 42 gunners), not the Jäger, Feldgendarmerie
-- or Brandenburgers (the game gives them none); the Panzerschreck stays with the Wehrmacht, the
-- Volkssturm (the Panzerfaust's own men) and the Volksgrenadiers. Medic, pioneer, radio man, crew
-- and officer for every group but the Volkssturm's pioneer (noJobs).
-- The bar's order (owner, 2026-12-17: "the Wehrmacht on the first", "the purchase order"): the
-- Wehrmacht first, then by price; at the same price the weaker first.
-- Squads of 3 (owner, same day: "you're always buying for a group of 3"), but the
-- Volksgrenadiers' 4, the Feldgendarmerie's 2 (150 health each: "300 effective health") and the
-- Brandenburgers' 2 (commandos, endless grenades: three would be too strong).
G.GROUPS = {
    { id = "wehr", name = "Wehrmacht", cost = 2, men = 3, skill = { 12, 18 }, tip = "the plain German soldier" },
    { id = "volks", name = "Volkssturm", cost = 2, men = 3, look = "volks", healthX = 0.5, moraleX = 0.5, skill = { 7, 13 },
      guns = { chance = 40, "g98", "g98", "g98", "vg15", "vg15", "mp40", "m38", "g43", "stg44" },
      noJobs = { gunner = true, sniper = true, mortar = true, engy = true },
      -- one Panzerfaust (the game's loot faust, right click to fire) with the man you buy (owner, 2026-12-18: "a reason to buy some of them for that
      -- single shot rocket launcher"), and secondFaust % that one of his free men has the second; never a third (2026-12-29; until then 25% for each free
      -- man). Four who come for a dead one: the same one roll
      secondFaust = 5,
      tip = "old men and boys with one Panzerfaust: half health and morale, poor shots, take no prisoners, their dead may be replaced" },
    -- Volksgrenadiers (owner, 2026-12-16: "we're missing the Volksgrenadier"): the game's own
    -- (createVolksGrenadier, ai.lua:2357) are Wehrmacht numbers in bigger groups, 30% with a
    -- better gun from its list; "eager, inexperienced" (its unit text): a little more morale,
    -- a little less skill. 3 TP (owner, 2026-12-18; at 4 they were a weaker Wehrmacht at twice
    -- its price)
    { id = "vg", name = "Volksgrenadier", cost = 3, men = 4, look = "vg", skill = { 10, 16 }, morale = 10,
      guns = { chance = 30, "mp40", "mp40", "m38", "g43", "g98", "stg44", "stg44" },
      noJobs = { sniper = true, mortar = true },
      tip = "the last field troops: bigger squads, some better guns, eager but green" },
    -- 3 TP (owner, 2026-12-18: at 4 they were a worse buy than the Wehrmacht for their hold fast)
    { id = "luft", name = "Luftwaffe", cost = 3, men = 3, look = "luft", health = 25, skill = { 10, 16 }, holdFast = true,
      guns = { chance = 100, "mp40", "mp40", "mp40", "m38", "g43", "g43", "stg44", "stg44" },
      noJobs = { at = true, sniper = true, mortar = true },
      tip = "airmen on foot: tougher, poorer shots, they hold fast and steady the men near them" },
    { id = "feld", name = "Feldgendarmerie", cost = 4, men = 2, look = "feld", health = 100, morale = 25, skill = { 7, 13 },
      guns = { chance = 100, "mp41", "mp41", "mp41", "mp40", "mp40", "m38", "g43", "stg44", "g33" },
      noJobs = { gunner = true, at = true, sniper = true, mortar = true },
      tip = "military police: very tough, poor shots, wave in vehicles from a road, take prisoners at twice the reach" },
    { id = "jager", name = "Jäger", cost = 4, men = 3, look = "jager", speed = 10, detectX = 2, skill = { 15, 21 },
      guns = { chance = 100, "g33", "g33", "g33", "mp40", "mp40", "fg42" },
      noJobs = { gunner = true, at = true, sniper = true, mortar = true }, tip = "light infantry: quick, sharp-eyed, they warn you of what is coming" },
    { id = "fj", name = "Fallschirmjäger", cost = 5, men = 3, look = "fj", health = 25, skill = { 19, 25 }, morale = 25,
      guns = { chance = 100, "mp40", "mp40", "mp40", "m38", "g43", "g43", "stg44", "stg44", "fg42", "fg42", "fg42", "fg42" },
      noJobs = { at = true, sniper = true, mortar = true },
      tip = "paratroopers: tougher, better shots and guns" },
    -- pinResist: the game rolls it twice before a miss can pin a man, so 50 pins him a
    -- quarter as often (no German panics on this side, so that is their edge instead).
    -- Guns: the game's commando carries an SMG (the M3, the Beretta 38 here)
    { id = "brand", name = "Brandenburger", cost = 6, men = 2, look = "frie", health = 35, skill = { 27, 33 }, morale = 30,
      endlessFrags = true, pinResist = 50, guns = { chance = 100, "mp40", "mp40", "m38", "stg44", "stg44" },
      noJobs = { gunner = true, at = true, sniper = true, mortar = true },
      tip = "commandos: endless grenades, hard to pin down" },
    -- SS: 3 men since 2026-12-14 (owner: "pretty weak"; at 2 they were the worst buy per TP),
    -- harder to pin, and their fire scares the Americans more (script_morale.lua G.FEAR).
    -- Health +90: the game's own SS get +45 health twice (createSS, ai.lua:2186-2190; max health
    -- only once, a bug, but German soldiers aren't healed, so they simply have 140). Owner,
    -- 2026-12-16: "it feels like a feature": ours 140, max health too (a little below the
    -- Feldgendarmerie's 150).
    { id = "ss", name = "SS", cost = 7, men = 3, look = "ss", health = 90, skill = { 22, 28 }, morale = 45, pinResist = 25,
      guns = { chance = 100, "mp40", "mp40", "mp40", "m38", "g43", "g43", "stg44", "stg44", "stg44", "stg44" },
      noJobs = { at = true, sniper = true, mortar = true },
      tip = "tough, good shots, better guns, feared; counter-intelligence and counter-battery" },
}

-- the squad's other men: riflemen, but a 1-in-EXTRA_JOB_DIE chance to roll for a job at all
-- (owner, 2026-12-17: "a 1%, and then we roll for another job"), then by chance in % (never an
-- officer, sniper or mortar)
G.EXTRA_JOB_DIE = 100
G.EXTRA_JOBS = { { "rifle", 75 }, { "gunner", 10 }, { "medic", 10 }, { "at", 5 } }

-- Jobs: the game's recruit type and the TP added to the group's price (extra): the game's own
-- price for that job less its rifleman's 3 (mnb2CallMedic 3, Engy 4, Siggy 4, AT 4, Crew 3,
-- Officer 3, Gunner 5, Sniper 5, Mortar 5; localisation.lua). By price (owner, 2026-12-17):
-- the cheaper first.
G.JOBS = {
    { id = "rifle", name = "Schütze", type = "rifle", extra = 0, icon = "spec_rifle", tip = "rifleman" },
    { id = "medic", name = "Sanitäter", type = "medic", extra = 0, icon = "spec_medic", tip = "medic" },
    { id = "crew", name = "Besatzung", type = "crew", extra = 0, icon = "spec_crew", tip = "vehicle crew" },
    { id = "officer", name = "Offizier", type = "officer", extra = 0, icon = "spec_officer", tip = "officer: leads and fights" },
    { id = "engy", name = "Pionier", type = "engy", extra = 1, icon = "spec_engy", tip = "pioneer: builds" },
    { id = "comms", name = "Funker", type = "comms", extra = 1, icon = "spec_comms", tip = "radio man" },
    { id = "at", name = "Panzerschreck", type = "AT", extra = 1, icon = "spec_AT", tip = "anti-tank" },
    { id = "gunner", name = "MG-Schütze", type = "gunner", extra = 2, icon = "spec_gunner", tip = "machine gunner" },
    { id = "sniper", name = "Scharfschütze", type = "sniper", extra = 2, icon = "spec_sniper", tip = "sniper" },
    { id = "mortar", name = "Granatwerfer", type = "mortarMan", extra = 2, icon = "spec_mortarMan", tip = "mortar man" },
}

-- An officer you buy: his group's roll +5 (G.JOB_SKILL, script_hardMode.lua; owner, 2026-12-17,
-- was +10 and +25 health: the game's officers get no health, officify/createOfficer ai.lua:2291,
-- 2536 change only the tag, the rank and the gun).

local GROUP, JOB = {}, {}
for _, g in ipairs(G.GROUPS) do GROUP[g.id] = g end
for _, j in ipairs(G.JOBS) do JOB[j.id] = j end
G.GROUP, G.JOB = GROUP, JOB

function G.price(groupId, jobId)
    local j = JOB[jobId]
    return GROUP[groupId].cost + j.extra
end

-- can this group take this job?
function G.jobAllowed(groupId, jobId)
    local g = GROUP[groupId]
    return g ~= nil and JOB[jobId] ~= nil and not (g.noJobs and g.noJobs[jobId])
end

local function on()
    return G.active and G.active() and type(player) == "table" and player.gameType == 1
        and player.mnb2SubGame ~= 7 and player.mnb2SubGame ~= 8
end
G.ownReinforcements = on

-- ---------------------------------------------------------------- the soldier
-- The group's changes on a soldier who already has German numbers.
-- the Marschallstab des Volkssturms' rewards (script_ribbons.lua, ribbon 302): their morale
-- no longer halved, and this chance (%) of a better gun
G.VOLKS_MARSCHALL = { gunChance = 70 }

local function volksMarschall(g)
    return g.id == "volks" and G.hasOfficerRib and G.OFFICER_RIBS and G.hasOfficerRib(G.OFFICER_RIBS.volks)
end

function G.applyGroup(d, g, jobId)
    d.gsGroup = g.id
    local marschall = volksMarschall(g)
    if g.healthX then
        d.maxHealth = math.max(1, math.floor(d.maxHealth * g.healthX + 0.5))
        d.health = math.max(1, math.floor(d.health * g.healthX + 0.5))
    end
    if g.health then d.maxHealth = d.maxHealth + g.health; d.health = d.health + g.health end
    if g.skill and G.rollSkill then d.skill = G.rollSkill(g.skill, jobId) end
    if g.moraleX and not marschall then d.morale = math.max(1, math.floor(d.morale * g.moraleX)) end
    if g.morale then d.morale = math.min(d.maxMorale or 100, d.morale + g.morale) end
    if g.speed and type(d.speed) == "number" then d.speed = d.speed + g.speed end
    if g.detectX and type(d.detectRange) == "number" then d.detectRange = d.detectRange * g.detectX end
    if g.endlessFrags then d.frags = 9999 end
    if g.pinResist then d.pinResist = math.max(tonumber(d.pinResist) or 0, g.pinResist) end
    if g.holdFast and type(buffer) == "function" and type(d.buff) == "table" then
        buffer(d, "hold fast")
        d.buff[#d.buff].buffTimer = 999
    end
    local guns = g.guns
    if not G.KEEPS_OWN_GUN[jobId] and guns and #guns > 0 and type(weaponCreator) == "function"
        and type(d.weapon) == "table" and randNbr(100) <= (marschall and G.VOLKS_MARSCHALL.gunChance or guns.chance) then
        weaponCreator(d.weapon, guns[randNbr(#guns)])
    end
end

-- jobs whose gun is the job (the game gives it): the MG, the sniper's rifle, the
-- pioneer's shotgun, the crew's SMG; and the Sarge's. Every other job carries the group's.
G.KEEPS_OWN_GUN = { gunner = true, sniper = true, engy = true, crew = true, sarge = true }

-- an extra man's job; a job his group can't take makes him a rifleman
function G.extraJob(groupId)
    if randNbr(G.EXTRA_JOB_DIE) ~= 1 then return "rifle" end
    local roll, sum = randNbr(100), 0
    for _, e in ipairs(G.EXTRA_JOBS) do
        sum = sum + e[2]
        if roll <= sum then
            if groupId and not G.jobAllowed(groupId, e[1]) then return "rifle" end
            return e[1]
        end
    end
    return "rifle"
end

-- A man who costs nothing (a squad's extra, an officer's free man) can't have his cost
-- cancelled: during his recruit the game's 1-in-100 "Cost cancelled by War Effort ribbon"
-- roll (ribbon 61, mnb2.lua ~5075) sees no ribbon, so no sound and message for nothing.
-- The ribbon's own check in there (checkRibCondition(61)) still sees the truth, or it
-- would hand the ribbon out a second time.
local function recruitFree(jobType)
    local realHasRib, realCheck = hasRib, checkRibCondition
    if type(realHasRib) ~= "function" then return mnb2CallReinfButton(jobType, 0) end
    local checking = 0
    _G.hasRib = function(n, ...)
        if n == 61 and checking == 0 then return false end
        return realHasRib(n, ...)
    end
    if type(realCheck) == "function" then
        _G.checkRibCondition = function(...)
            checking = checking + 1
            local results = { pcall(realCheck, ...) }
            checking = checking - 1
            if not results[1] then error(results[2], 0) end
            return unpack(results, 2)
        end
    end
    local ok, err = pcall(mnb2CallReinfButton, jobType, 0)
    _G.hasRib, _G.checkRibCondition = realHasRib, realCheck -- always back, even if the recruit failed
    if not ok then error(err, 0) end
end

-- One man through the game's recruit (it takes the TP), then German numbers and the
-- group; the new soldier, or nil if the game made none. A group with secondFaust: the man paid
-- for always gets a Panzerfaust.
local function enlist(g, jobId, cost)
    local before = #player.deployedTroops
    if cost == 0 then recruitFree(JOB[jobId].type) else mnb2CallReinfButton(JOB[jobId].type, cost) end
    if #player.deployedTroops <= before then return nil end
    local d = player.deployedTroops[#player.deployedTroops]
    if G.reverseOwn then G.reverseOwn(d) end
    G.applyGroup(d, g, jobId)
    if g.secondFaust and cost > 0 then
        d.lootFaust = 1 -- (the game's men carry one: its loot only gives one to a man with none)
    end
    return d
end

-- the one roll for a Panzerfaust among men who came for free (a squad's others, or four Volkssturm for a dead one: script_groups.lua)
function G.maybeFaust(groupId, men)
    local g = GROUP[groupId]
    if g and g.secondFaust and #men > 0 and randNbr(100) <= g.secondFaust then men[1].lootFaust = 1 end
end

-- A free man (an officer's "reinforcements" order, script_ranks.lua): the game's recruit at
-- 0 TP, without closing the bar you may have open or counting toward the VC.
function G.enlistFree(groupId, jobId)
    local g = GROUP[groupId]
    if not (g and JOB[jobId] and on()) then return nil end
    local menu, vc = mnb2MenuDisplay, player.mnb2vcDeploy
    local d = enlist(g, jobId, 0)
    mnb2MenuDisplay = menu
    if type(vc) == "number" and type(player.mnb2vcDeploy) == "number" then player.mnb2vcDeploy = vc end
    return d
end

-- Buy a squad: the man you chose for the price, the group's other men for free.
function G.recruit(groupId, jobId)
    local g, j = GROUP[groupId], JOB[jobId]
    if not (g and j and on() and G.jobAllowed(groupId, jobId)) then return end
    local leader = enlist(g, jobId, G.price(groupId, jobId))
    if leader then
        -- the Eichenlaub's chance of one more man (script_ribbons.lua G.extraMan)
        local men, others = (g.men or 1) + (G.extraMan and G.extraMan() or 0), {}
        for k = 2, men do
            local vc = player.mnb2vcDeploy
            local d = enlist(g, G.extraJob(groupId), 0)
            if d then
                others[#others + 1] = d
                -- side by side with the man you chose, not on top of him
                local dy = (k % 2 == 0 and 1 or -1) * 30 * math.floor(k / 2)
                d.y = (leader.y or 500) + dy
                d.targety = (leader.targety or d.y) + dy
                -- the squad is one deploy toward the Victoria Cross
                if type(vc) == "number" and type(player.mnb2vcDeploy) == "number" then player.mnb2vcDeploy = vc end
            end
        end
        G.maybeFaust(groupId, others)
    end
end

-- The Sarge, the one "super Jäger": the Jäger's changes and more, after his German numbers.
G.SARGE = { health = 40, skill = 15 }
function G.superJager(d)
    if d.gsGroup then return end
    G.applyGroup(d, GROUP.jager, "sarge")
    d.maxHealth = d.maxHealth + G.SARGE.health
    d.health = d.health + G.SARGE.health
    d.skill = d.skill + G.SARGE.skill
end

-- ---------------------------------------------------------------- the bar
local BAR_Y, FIRST_X, STEP = 690, 1160, 50

local function close() justClicked, buttoned = 1, 1 end

-- what the bar shows: { label, kind, tip, ... } from the right
function G.barItems()
    local items = {}
    local open = G.openGroupId()
    if open then
        local g = GROUP[open]
        local others = (g.men or 1) - 1
        local plus = others > 0 and (" + " .. others .. " more") or ""
        for _, j in ipairs(G.JOBS) do
            if G.jobAllowed(g.id, j.id) then
                items[#items + 1] = { label = "gsReinfJob_" .. j.id, kind = "job", job = j, group = g,
                    tip = g.name .. " " .. j.name .. " (" .. j.tip .. ")" .. plus .. ": " .. G.price(g.id, j.id) .. " TP" }
            end
        end
        items[#items + 1] = { label = "gsReinfBack", kind = "group", group = g, lit = true, tip = "Back to the groups" }
        items[#items + 1] = { label = "gsReinfBack", kind = "back", tip = "Back to the groups" }
    else
        for _, g in ipairs(G.GROUPS) do
            items[#items + 1] = { label = "gsReinfGroup_" .. g.id, kind = "group", group = g,
                tip = g.name .. ", " .. (g.men or 1) .. " men: " .. g.tip .. ". " .. g.cost .. " TP + the job" }
        end
        items[#items + 1] = { label = "mnb2CallPara", kind = "image", image = "playerSkillIcon28", tip = G.PARADROP.tip }
        -- the Sarge is your Feldwebel here: GPT's portrait of him (script_menuIcons.lua "feldwebel")
        items[#items + 1] = { label = "mnb2CallSarge", kind = "image", image = "sargeIcon", icon = "feldwebel",
            tip = "The Feldwebel, a super Jäger (only one): 12 TP" }
        items[#items + 1] = { label = "gsReinfBack", kind = "back", tip = "Back" }
    end
    return items
end

for i, g in ipairs(G.GROUPS) do
    _G["gsReinfGroup_" .. g.id .. "Button"] = function() mnb2MenuDisplay = G.GS_MENU + i; close() end
end
for _, j in ipairs(G.JOBS) do
    _G["gsReinfJob_" .. j.id .. "Button"] = function()
        local open = G.openGroupId()
        if open then G.recruit(open, j.id) end
        close()
    end
end
-- back a page: a group's jobs -> the groups -> closed
function gsReinfBackButton()
    if G.openGroupId() then mnb2MenuDisplay = G.GS_MENU else mnb2MenuDisplay = 0 end
    close()
end

-- added to the battle buttons right before the game's mouse-over pass (qm.toml), so
-- the game shows their tooltips
function G.reinfButtons()
    if G.buildButtons then G.buildButtons() end -- the build bar's row of ours (script_build.lua)
    if G.radioButtons then G.radioButtons() end -- the radio menu's (script_horseCart.lua)
    if G.vehicleMenuButtons then G.vehicleMenuButtons() end -- the vehicle menu's (script_flakPanzer.lua)
    if not G.inOurBar() then return end
    if not on() or type(buttons) ~= "table" then return end
    for i, item in ipairs(G.barItems()) do
        local x = FIRST_X - (i - 1) * STEP
        buttons[#buttons + 1] = Button.new(x + player.screenx - 23, BAR_Y + player.screeny - 23, 40, 40,
            item.label, "active", true, item.tip)
    end
end

-- The paradrop (owner, 2026-12-18: 12 TP for 4 men who die quickly in an ambush was too much):
-- PARADROP.cost TP, and its men land as Fallschirmjäger (the update below). The game's button
-- checks and takes 12; it is lent the difference for the call and keeps it only if it took its
-- 12 (a free drop or the War Effort ribbon took nothing: the loan goes back).
-- (Its hover line is the game's mnb2CallPara text, swapped in script_vehicles.lua TEXTS: the game
-- shows a "mnb2..." button's global, not the button's own tip.)
G.PARADROP = { cost = 8, gameCost = 12,
    tip = "Call 4 Fallschirmjäger to drop close to your lines or on a landing zone [8tp]" }
-- The Sarge button's "There's only one Sarge.." is written into the game's function (mnb2.lua
-- ~4864), not a text global: on this side he is your Feldwebel.
local vanillaSargeButton = mnb2CallSargeButton
if type(vanillaSargeButton) == "function" then
    function mnb2CallSargeButton(...)
        if on() and (tonumber(player.sargeDeployed) or 0) ~= 0 then
            local announce = G.announceOwn or anounceStuff
            if announce then announce("There's only one Feldwebel..") end
            return
        end
        return vanillaSargeButton(...)
    end
end

local vanillaParaButton = mnb2CallParaButton
if type(vanillaParaButton) == "function" then
    function mnb2CallParaButton(...)
        local P = G.PARADROP
        local before = tonumber(player.tp) or 0
        if not on() or before < P.cost then return vanillaParaButton(...) end
        local loan = P.gameCost - P.cost
        player.tp = before + loan
        local results = { G.atRecordedPrice(loan, vanillaParaButton, ...) }
        if player.tp == before + loan - P.gameCost then
            for _, k in ipairs({ "sessionTPSpent", "tpSpentTotal" }) do
                if type(player[k]) == "number" then player[k] = player[k] - loan end
            end
        else
            player.tp = player.tp - loan
        end
        return unpack(results)
    end
end

-- The reinforcements button opens our bar instead of the game's.
local vanillaReinfButton = mnb2ReinfButton
function mnb2ReinfButton(...)
    local results = { vanillaReinfButton(...) }
    if on() and mnb2MenuDisplay == 1 then mnb2MenuDisplay = G.GS_MENU end
    return unpack(results)
end

local vanillaUpdate = love.update
function love.update(...)
    local results = { vanillaUpdate(...) }
    if on() and mnb2MenuDisplay == 1 then mnb2MenuDisplay = G.GS_MENU end -- a hotkey or another mod
    if G.active and G.active() and type(player.deployedTroops) == "table" then
        for _, d in ipairs(player.deployedTroops) do
            if d.tag == "sarge" and d.faction == "allied" and d.gsReversed and not d.gsGroup then G.superJager(d) end
            -- the paradrop's men, once landed (the game's createPara, tag "para"): Fallschirmjäger
            if d.tag == "para" and d.faction == "allied" and d.playerControlled == 1 and d.gsReversed and not d.gsGroup
                and on() then
                G.applyGroup(d, GROUP.fj, "rifle")
            end
        end
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- drawing
local function outlined(text, x, y)
    love.graphics.setColor(0, 0, 0, 1)
    for _, o in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do love.graphics.print(text, x + o[1], y + o[2]) end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.print(text, x, y)
end

-- How many men a squad is, shown by the men themselves (owner, 2026-12-18: "if it's 4, it makes
-- like a 2x2 group. If it's 3, it makes like an arrow"): each man's place in the disc and the
-- picture's scale. Back to back (owner, same day: "positioned as if back-to-back"): each man
-- faces out from the middle, his back to the others, a pair left and right, three a triangle,
-- four looking out over the corners. The game's pictures face down (their hands and gun at the
-- bottom), so a man facing out along angle a is turned by a - 90 degrees.
local function backToBack(n, r, turn, scale)
    local f = { scale = scale }
    for k = 0, n - 1 do
        local a = turn + k * 2 * math.pi / n
        f[#f + 1] = { r * math.cos(a), r * math.sin(a), a - math.pi / 2 }
    end
    return f
end
G.FORMATIONS = {
    [1] = { scale = 0.5, { 0, 0, 0 } },
    [2] = backToBack(2, 9, 0, 0.3), -- (owner: "give them some space")
    [3] = backToBack(3, 10, 0, 0.27),
    [4] = backToBack(4, 10.5, math.pi / 4, 0.25),
}

local function soldierPicture(look)
    local name = (look or "axis") .. "_idle"
    local pic = G.originalPicture and G.originalPicture(name) or rawget(_G, name) -- not the battle draw's swap
    return type(pic) == "userdata" and pic or nil
end

-- a medallion like the game's bar icons (46 px, drawn at 0.9) with the group's men in their
-- formation; looks: one look per man (a mixed group), else the group's
local function medallion(x, y, g, lit, looks)
    local lg = love.graphics
    local r = 20.5
    lg.setColor(0.13, 0.13, 0.12, 1)
    lg.circle("fill", x, y, r + 1.5)
    lg.setColor(lit and 0.86 or 0.72, lit and 0.85 or 0.71, lit and 0.78 or 0.64, 1)
    lg.circle("fill", x, y, r)
    lg.setColor(0.6, 0.6, 0.53, 1)
    lg.circle("fill", x, y + 3, r - 4)
    -- the game's top-down pictures of the men, small enough to sit inside the disc
    -- (no stencil: the battle may be drawn into a canvas without one)
    local men = looks and #looks or math.max(1, math.min(4, (g and g.men) or 1))
    local f = G.FORMATIONS[men] or G.FORMATIONS[1]
    lg.setColor(1, 1, 1, 1)
    for k, at in ipairs(f) do
        local pic = soldierPicture(looks and looks[k] or (g and g.look))
        if pic then
            local up = men > 1 and 0 or 3 -- (a group a little higher than the lone man: owner, 2026-12-18)
            lg.draw(pic, x + 1 + at[1], y + up + at[2], at[3] or 0, f.scale, f.scale, pic:getWidth() / 2, pic:getHeight() / 2)
        end
    end
    lg.setColor(0.13, 0.13, 0.12, 1)
    lg.setLineWidth(2)
    lg.circle("line", x, y, r)
    lg.setLineWidth(1)
end
G.drawMedallion = medallion

local function picture(name, x, y)
    local img = rawget(_G, name)
    if type(img) ~= "userdata" then return end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, x, y, 0, 0.9, 0.9, img:getWidth() / 2, img:getHeight() / 2)
end

function G.drawBar()
    if not G.inOurBar() or not on() then return end
    local lg = love.graphics
    local font = lg.getFont()
    lg.setFont(nonoFont or font)
    for i, item in ipairs(G.barItems()) do
        local x, y = FIRST_X - (i - 1) * STEP + player.screenx, BAR_Y
        if item.kind == "group" then
            medallion(x, y, item.group, item.lit) -- (its size in its men)
            if not item.lit then outlined(tostring(item.group.cost), x + 9, y + 5) end
        elseif item.kind == "job" then
            picture(item.job.icon, x, y)
            outlined(tostring(G.price(item.group.id, item.job.id)), x + 9, y + 5)
        elseif item.kind == "image" then
            local ok, icon = false, nil
            if item.icon and G.icon then ok, icon = pcall(G.icon, item.icon) end
            if ok and icon then
                lg.setColor(1, 1, 1, 1)
                lg.draw(icon, x, y, 0, 0.9, 0.9, icon:getWidth() / 2, icon:getHeight() / 2)
            else
                picture(item.image, x, y) -- (the game's own, if ours can't be drawn)
            end
        elseif item.kind == "back" then
            picture("mnb2BackIcon", x, y)
        end
    end
    lg.setColor(1, 1, 1, 1)
    lg.setFont(font)
end

-- Tooltips where the game puts its own bar's: the game draws a button's tooltip next to the
-- mouse, except for its "mnb2..." buttons, whose text (the global of that name) sits at a fixed
-- place above the bar, right-aligned (urb_engine.lua:44870, drawFiles.lua:1843). Ours aren't
-- "mnb2..." (owner, 2026-12-16: the purchase menu's tooltip followed the mouse), so once the game
-- has picked the hovered button's text, a text of ours is moved there: kept in a global of our
-- own and handed over as the game's mnb2MouseOver. Runs in the HUD draw, before both are drawn.
G.TOOLTIP_GLOBAL = "gsTooltipText"
function G.fixTooltip()
    local text = rawget(_G, "mouseOverText")
    if type(text) ~= "string" or text == "" or not (G.active and G.active()) then return end
    local ours = false
    if G.inOurBar() then
        for _, item in ipairs(G.barItems()) do if item.tip == text then ours = true; break end end
    end
    if not ours then
        for _, b in ipairs(G.BUILD or {}) do if b.tip == text then ours = true; break end end
    end
    if not ours and G.MORE_TIPS and G.MORE_TIPS[text] then ours = true end
    if not ours then return end
    mouseOverText = ""
    if (rawget(_G, "customMouseOver") or "") == text then return end -- (modLibrary shows it there already)
    _G[G.TOOLTIP_GLOBAL] = text
    mnb2MouseOver = G.TOOLTIP_GLOBAL
end

local vanillaDisplayMNB2 = displayMNB2
function displayMNB2(...)
    local results = { vanillaDisplayMNB2(...) }
    G.drawBar()
    G.fixTooltip()
    return unpack(results)
end
