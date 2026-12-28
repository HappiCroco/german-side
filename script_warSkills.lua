-- =========================================================
-- germanSide: the German campaign's command abilities (owner, 2026-12-23: "allow for stuff that makes
-- sense in german campaign")
-- The game's 35 (skillText_, playerSkillText_, playerSkillIcon<n>; performPlayerSkill<n>, urb_engine.lua ~244)
-- keep their numbers and tiers, so a career's choices stay (how long they wait: script_warWaits.lua). Most already do a German thing here once
-- the vehicles, planes and men are dressed (script_vehicles.lua and on): those only needed their words and
-- pictures. Five do something else:
--   11 Flanking          -> men of your unit come in behind the nearest Americans (owner: "why not make Flanking
--                           have other utility"; the game's, another map after a retreat, was a lost mission here)
--    3 Strategic Bombing -> V-1s at a spot you click (G.ownV1)
--   15 WP Barrage        -> a Nebelwerfer salvo (G.nebelSalvo)
--   27 French Resistance -> a requisitioned car full of Volkssturm (the same car and men, other clothes)
--   32 Big Red One       -> an Opel Blitz of Volksgrenadiers (likewise)
-- 2, 16, 23 and 24 are in script_vehicles.lua, for Classic too. All of it goes in with the campaign's texts
-- (script_campaign.lua G.CAMPAIGN_TEXTS), in co-op as well.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

-- number, name, text (nil: the game's own fits), picture (script_icons.lua's drawings, or one drawn below)
G.WAR_SKILLS = {
    { 1, "Replacement","Replace a fallen man with a recruit from the replacement battalion. 5xp bonus to the soldier per rarity above bronze.", "gsErsatz" },
    { 3, "V-1", "Click a spot and 5 V-1s come down around it, +1 per rarity tier. They need more than a minute to get there. Everyone out of cover is likely to be blasted.", "v1" },
    { 4, "Panther", "Call a Panther to back your squad for 3 min + 1 min per tier. It deploys from the starting line.", "panther" },
    { 5, "12 cm Mortars", "Call in heavy mortar support. Relatively fast delivery and hard punching: 8 rounds + 2 per rarity tier.", "mortar" },
    { 6, "Puma", "Deploy a Puma armored car to your position. It appears from the start line and sticks around for 3 minutes +1 for each tier.", "puma" },
    { 7, "Supply Drop", "A Ju 52 drops supplies onto your positions. The crate will contain 1 item +1 per rarity tier.", "gsSupply" },
    { 8, "Storch", "A Fieseler Storch flies over and reveals all enemies. They remain revealed for 20 sec +5 per rarity tier.", "storch" },
    { 9, "sFH 18", "A heavy field howitzer fires a single round. After 15 seconds (-3 per tier) of triangulation, it lands exactly where designated.", "precision" },
    { 10, "Tactical Advantage", "Reroll all three battle conditions before your first attempt on a map. Each tier gives you one roll. After the last one it has to come back." },
    { 11, "Flanking", "4 men of your unit, +1 per rarity above bronze, come in from the edge of the field behind the nearest Americans and fight their way to you. 1 less to wait for every 2 tiers above bronze." },
    { 12, "Kriegsakademie", "Not for battle. At a promotion, it rerolls the three command abilities you are offered (button at the top right there). Each tier gives you one reroll. After the last one it has to come back.", "gsAkademie" },
    { 13, "Abwehr", "A man of the Abwehr supplies details on the enemy's hidden men, mines and caches. For every tier he will reveal 1 additional item." },
    { 14, "Smoke Screen", "Call in a smoke barrage from your artillery: 8 smoke shells on your marker, +2 per rarity tier." },
    { 15, "Nebelwerfer Salvo", "12 screaming rockets over a wide area around your marker, +2 per rarity tier.", "nebelSalvo" },
    { 17, "Pak 38", "A Pak 38 and its crew are waiting for your signal. They come to your line and stay on position 5 min (+1 per rarity tier).", "pak38" },
    { 18, "Air Burst", "6 shells, +2 per rarity tier, burst in the air and wound every enemy in sight of them who has no roof over his head." },
    { 19, "Sturmausbildung", "Gives a Gewehr 43 and +5 combat skill and max health points (+1 per rarity tier). He keeps a better gun if he has one. He will also be impervious to morale loss in front of the squad.", "jaeger" },
    { 20, "Swap a Soldier","Remove a soldier from your squad, to be replaced by a new one with half his experience. Can be respecialized. (Gain +5% experience per rarity tier.)", "gsTransfer" },
    { 21, "Opel Blitz", "An ambulance that heals any soldiers under 50 hp very fast. Will leave the battlefield if under attack. Will stick around for 3 min + 1 min per tier.", "opel" },
    { 22, "StuG III", "Call an assault gun to back your squad for 3 min + 1 min per tier. No turret: it turns its hull to aim. It deploys from the starting line.", "stug" },
    { 25, "Drilling", "Call a Sd.Kfz. 251/21: a halftrack with a triple MG 151, devastating against infantry. Will stay 3 minutes +1 for each tier.", "gsDrilling" },
    { 26, "Sd.Kfz. 251/22", "Call a halftrack with a PaK 40 that will shoot any spotted targets 2000px away from its position. Will stay 3 minutes +1 for each tier.", "gsPak40" },
    { 27, "Volkssturm", "A requisitioned car rushes to your front line with 4 +1 per rarity men of the Volkssturm. They will not get out if there are no enemies in sight.", "gsVolkssturm" },
    { 28, "Fallschirmjäger", "A team (4 + rarity) of Fallschirmjäger will be dropped on a random location, where they will either hunker down or try to reach your squad, engaging the enemy at will.", "gsChute" },
    { 29, "Take Command","Assume command of all German infantry on the field, even those not normally under your command, for 1 minute. Plus 10 sec per rank and an additional minute per rarity tier.", "gsCommand" },
    { 30, "Nebelwerfer", "A rocket launcher that fires 16 rockets and saturates an area every 2 min, for 4 min + 2 min per tier above bronze. Leaves on retreat. Reduced chances of counter battery.", "nebelwerfer" },
    { 31, "leFH 18", "Get a leFH 18 field howitzer. It fires every 30 seconds. Right click to change ammo. Will stick around for 4 min + 1 min per tier above bronze. Leaves on retreat.", "leFH18" },
    { 32, "Volksgrenadiers", "An Opel Blitz drops 1 (+1 per rarity) to 10 Volksgrenadiers. Bit of a gamble, but can result in a substantial number of friendly troops.", "gsGrenadiers" },
    { 33, "Tiger", "Call a Tiger. Its heavy armor can deflect incoming AT fire. Excellent to punch through tough defenses. Sluggish pace: mind how far you are when calling it.", "tiger" },
    { 34, "Scrounger", "Allow one of your soldiers to pick up one weapon (German or American) that you point out. He will carry it for a number of missions equal to the card's rarity level." },
    { 35, "Wespe", "Call a Wespe for 4 minutes, plus 1 per tier above bronze. It fires on the nearest spotted enemy, indirectly beyond 2000 pixels. Lay low and it catches up.", "gsWespe" },
}
-- (their words are script_vehicles.lua's)
local PICTURES = { [16] = "gsVorwaerts", [23] = "me262", [24] = "stuka" }
for _, s in ipairs(G.WAR_SKILLS) do PICTURES[s[1]] = s[4] end

local T = G.CAMPAIGN_TEXTS
for _, s in ipairs(G.WAR_SKILLS) do
    T["skillText_" .. s[1]], T["playerSkillText_" .. s[1]] = s[2], s[2] .. ": " .. s[3]
end
-- what is said when one is used (the game has a few of these twice: Classic's radio menu says them too)
T.landMatressTxt = "Setting up a Nebelwerfer at the starting line"
T.howitzerTxt = "Setting up a leFH 18 at the starting line"
T.churchTxt = "A Tiger is on its way!!"
T.clownTxt = "The Volkssturm is driving to your location!"
T.firstTxt = "Volksgrenadiers on the way!!"
T.meatGrinderTxt = "Drilling requested!!"
T.artyHtTxt = "Sd.Kfz. 251/22 requested!!"
T.informantTxt = "The Abwehr confirms there are no CACHES, MINES or HIDDEN ENEMIES in this area."
T.informTxt1 = "The Abwehr has revealed "

-- ---------------------------------------------------------------- pictures of our own
local lg = love.graphics
local function hex(s, a)
    return tonumber(s:sub(1, 2), 16) / 255, tonumber(s:sub(3, 4), 16) / 255, tonumber(s:sub(5, 6), 16) / 255, a or 1
end
local INK = "000000"
local function shape(points, fill, width)
    lg.setColor(hex(fill))
    local ok, parts = pcall(love.math.triangulate, points)
    if ok then for _, t in ipairs(parts) do lg.polygon("fill", t) end else lg.polygon("fill", points) end
    if width == 0 then return end
    lg.setColor(hex(INK))
    lg.setLineWidth(width or 1.6)
    lg.setLineJoin("miter")
    lg.polygon("line", points)
end
local function balken(x, y, s) -- a Balkenkreuz
    lg.setColor(1, 1, 1, 1)
    lg.rectangle("fill", x - 3 * s, y - 1.3 * s, 6 * s, 2.6 * s)
    lg.rectangle("fill", x - 1.3 * s, y - 3 * s, 2.6 * s, 6 * s)
    lg.setColor(hex(INK))
    lg.rectangle("fill", x - 3 * s, y - 0.6 * s, 6 * s, 1.2 * s)
    lg.rectangle("fill", x - 0.6 * s, y - 3 * s, 1.2 * s, 6 * s)
end

local function die(x, y, turn, pips)
    lg.push()
    lg.translate(x, y)
    lg.rotate(turn)
    shape({ -5.5, -5.5, 5.5, -5.5, 5.5, 5.5, -5.5, 5.5 }, "ffffff")
    lg.setColor(hex(INK))
    for _, p in ipairs(pips) do lg.circle("fill", p[1] * 2.8, p[2] * 2.8, 1.1, 12) end
    lg.pop()
end

-- our 251 (script_menuIcons.lua) with something on its bed
local function on251(draw)
    return function()
        local truck = G.icon("sdkfz251")
        lg.setColor(1, 1, 1, 1)
        lg.setBlendMode("alpha", "premultiplied")
        lg.draw(truck, 0, 3)
        lg.setBlendMode("alpha")
        draw()
    end
end
local function barrel(x1, y1, x2, y2, w)
    lg.setLineWidth(w + 1.6)
    lg.setColor(hex(INK))
    lg.line(x1, y1, x2, y2)
    lg.setLineWidth(w)
    lg.setColor(hex("8d958f"))
    lg.line(x1, y1, x2, y2)
end

local DRAWN = {
    -- (owner, 2026-12-23: "all the ones that has like a little soldier on them, I have no clue what they're
    -- meant to be": each of these shows what happens, not who)
    gsErsatz = function() -- a grave with his helmet on it, and a new man
        shape({ 13, 42, 13, 23, 6, 23, 6, 19, 13, 19, 13, 12, 17, 12, 17, 19, 24, 19, 24, 23, 17, 23, 17, 42 }, "8a6a44")
        shape({ 7, 15, 8, 11, 10, 7, 15, 5, 20, 7, 22, 11, 23, 15 }, "59605c")
        shape({ 5, 42, 9, 37, 21, 37, 25, 42 }, "5d4a30", 1.2)
        shape({ 31, 15, 36, 15, 36, 21, 42, 21, 42, 26, 36, 26, 36, 32, 31, 32, 31, 26, 25, 26, 25, 21, 31, 21 }, "4f9a3c")
    end,
    gsTransfer = function() -- one out, one in
        shape({ 8, 15, 27, 15, 27, 9.5, 39, 18, 27, 26.5, 27, 21, 8, 21 }, "a81c1c")
        shape({ 38, 27, 19, 27, 19, 21.5, 7, 30, 19, 38.5, 19, 33, 38, 33 }, "4f9a3c")
    end,
    gsCommand = function() -- an order shouted through a megaphone
        shape({ 5, 20, 11, 19, 26, 10, 26, 34, 11, 26, 5, 25 }, "c9cbc4")
        shape({ 24, 9, 28, 9, 28, 35, 24, 35 }, "a81c1c")
        shape({ 10, 26.5, 15, 28.5, 16.5, 36, 11.5, 36 }, "59605c", 1.3)
        lg.setColor(hex(INK))
        lg.setLineWidth(2.2)
        for _, r in ipairs({ 6, 11, 16 }) do lg.arc("line", "open", 27, 22, r, -0.7, 0.7, 16) end
    end,
    gsGrenadiers = function() -- a lorry load of men
        for i = 0, 3 do
            lg.setColor(hex("ffcc99"))
            lg.rectangle("fill", 6.4 + i * 5, 14, 3.4, 4)
            shape({ 5.2 + i * 5, 15, 5.6 + i * 5, 12, 8.1 + i * 5, 10, 10.6 + i * 5, 12, 11 + i * 5, 15 }, "59605c", 1.1)
        end
        shape({ 4, 17, 27, 17, 27, 30, 4, 30 }, "7a827d")
        lg.setColor(hex(INK))
        lg.setLineWidth(0.9)
        for _, y in ipairs({ 21.3, 25.6 }) do lg.line(4, y, 27, y) end
        shape({ 27, 15, 33, 15, 35.5, 20.5, 41, 21.5, 42, 26, 42, 30, 27, 30 }, "7a827d")
        shape({ 28.6, 16.8, 32.2, 16.8, 34, 20.6, 28.6, 20.6 }, "9fb4bf", 1)
        for _, x in ipairs({ 11, 35 }) do
            lg.setColor(hex(INK))
            lg.circle("fill", x, 31.5, 4.8, 24)
            lg.setColor(hex("8d958f"))
            lg.circle("fill", x, 31.5, 2, 24)
        end
    end,
    gsSupply = function()
        shape({ 8, 20, 9, 12, 14, 6, 23, 4, 32, 6, 37, 12, 38, 20, 31, 17.5, 23, 20, 15, 17.5 }, "c9cbc4")
        lg.setColor(hex(INK))
        lg.setLineWidth(1)
        lg.line(8, 20, 17, 30)
        lg.line(38, 20, 29, 30)
        lg.line(23, 20, 23, 30)
        shape({ 15, 29, 31, 29, 31, 41, 15, 41 }, "68746b")
        balken(23, 35, 1.3)
    end,
    gsChute = function() -- a Fallschirmjäger under his canopy
        shape({ 7, 19, 8, 11, 14, 5, 23, 3, 32, 5, 38, 11, 39, 19, 31, 16.5, 23, 19, 15, 16.5 }, "d9d6bf")
        lg.setColor(hex("8d9270"))
        lg.polygon("fill", 19, 4.6, 27, 4.6, 26, 17, 23, 18, 20, 17)
        lg.setColor(hex(INK))
        lg.setLineWidth(0.9)
        lg.line(7, 19, 22, 28)
        lg.line(39, 19, 24, 28)
        shape({ 19, 29, 27, 29, 28.5, 37, 26.5, 43, 23.5, 38, 20.5, 43, 17.5, 37 }, "69704f")
        lg.setColor(hex("ffcc99"))
        lg.circle("fill", 23, 27.5, 3, 24)
        lg.setColor(hex("59605c"))
        lg.arc("fill", 23, 27, 4, math.pi, 2 * math.pi, 24)
        lg.setColor(hex(INK))
        lg.setLineWidth(1.1)
        lg.arc("line", "closed", 23, 27, 4, math.pi, 2 * math.pi, 24)
    end,
    gsAkademie = function()
        lg.setColor(1, 1, 1, 1)
        lg.setBlendMode("alpha", "premultiplied")
        lg.draw(G.icon("eisernesKreuz"), 0, 0)
        lg.setBlendMode("alpha")
        die(17, 27, -0.3, { { -1, -1 }, { 0, 0 }, { 1, 1 } })
        die(30, 23, 0.35, { { -1, -1 }, { 1, -1 }, { 0, 0 }, { -1, 1 }, { 1, 1 } })
    end,
    gsVorwaerts = function() -- the arrow of a map of an attack
        shape({ 5, 18, 9, 18, 9, 28, 5, 28 }, "f0c43a")
        shape({ 11.5, 18, 15.5, 18, 15.5, 28, 11.5, 28 }, "f0c43a")
        shape({ 18, 17, 28, 17, 28, 10, 41, 23, 28, 36, 28, 29, 18, 29 }, "f0c43a")
    end,
    gsWespe = function() -- a leFH 18 on a small tank: open box at the back, the gun over the front
        barrel(25, 18, 40, 11.5, 2.6)
        shape({ 5, 26, 7, 21, 27, 21, 34, 24, 39, 27, 38, 30, 6, 30 }, "8a8456")            -- hull
        shape({ 9, 13, 21, 11, 27, 15, 28, 22, 8, 22 }, "9a9464")                          -- the box
        lg.setColor(hex("6b6642"))
        lg.polygon("fill", 21, 12.4, 26, 15.6, 26.8, 21, 21, 21)
        lg.setColor(hex(INK))
        lg.rectangle("fill", 4, 29, 36, 8.4, 4.2, 4.2)
        lg.setColor(hex("3a3b36"))
        lg.rectangle("fill", 5.2, 30.2, 33.6, 6, 3, 3)
        for i = 0, 4 do
            lg.setColor(hex(INK))
            lg.circle("fill", 9 + i * 6.5, 33.4, 3.1, 24)
            lg.setColor(hex("9a9464"))
            lg.circle("fill", 9 + i * 6.5, 33.4, 2, 24)
        end
        balken(14, 17, 0.8)
    end,
    gsDrilling = on251(function() -- three barrels
        for i = -1, 1 do barrel(14 + i * 1.6, 17 + i * 2.6, 34 + i * 1.6, 7 + i * 2.6, 1.3) end
        shape({ 9, 13, 14, 11, 18, 19, 12, 22 }, "59605c")
    end),
    gsPak40 = on251(function() -- the long gun with its brake, over the cab
        barrel(13, 17, 38, 12, 2)
        shape({ 36, 10, 41, 9, 41.6, 13, 36.7, 14 }, "59605c", 1.2)
        shape({ 11, 11, 16, 10, 18, 21, 12, 22 }, "59605c")
    end),
}

-- the Volkssturm's armband, across the disc
local bandFont
function DRAWN.gsVolkssturm()
    lg.setColor(hex("1a1a1a"))
    lg.rectangle("fill", 1.6, 8, 42.8, 30)
    for _, b in ipairs({ { 9, 3, "a81c1c" }, { 34, 3, "a81c1c" }, { 12, 1.4, "eeeeea" }, { 32.6, 1.4, "eeeeea" } }) do
        lg.setColor(hex(b[3]))
        lg.rectangle("fill", 2, b[1], 42, b[2])
    end
    bandFont = bandFont or lg.newFont(28)
    lg.setColor(hex("eeeeea"))
    lg.setFont(bandFont)
    for i, word in ipairs({ "VOLKS", "STURM" }) do
        local k = 33 / bandFont:getWidth(word)
        for d = 0, 1 do -- (twice, a little apart: bold)
            lg.print(word, 6.3 + d * 0.5, 17.6 + (i - 1) * 9.6 - bandFont:getHeight() * k / 2 + 0.7, 0, k, k)
        end
    end
end
if G.addIconDrawing then for name, draw in pairs(DRAWN) do G.addIconDrawing(name, draw) end end

-- asked once, before the texts go in for the first time (script_warHonours.lua G.campaignPictures does its own)
local ownPictures = G.campaignPictures
function G.campaignPictures(...)
    if ownPictures then ownPictures(...) end
    if not (G.icon and lg and lg.newCanvas) then return end
    for _, base in ipairs({ "sdkfz251", "eisernesKreuz" }) do pcall(G.icon, base) end -- (used by the pictures above)
    for id, name in pairs(PICTURES) do
        local ok, icon = pcall(G.icon, name)
        if ok and icon then T["playerSkillIcon" .. id] = icon
        else print("[germanSide] no picture for ability " .. id .. ": " .. tostring(icon)) end
    end
end

-- ---------------------------------------------------------------- which unit is offered what
-- (owner, 2026-12-23: "made the whitelists proper as well, things that makes sense basically") Everyone gets the ones
-- about his own men; the rest go by who they are. The Wehrmacht gets all of them. What was chosen before stays.
G.SKILLS_FOR_ALL = { 1, 2, 7, 10, 11, 12, 14, 16, 20, 29, 34 }
G.UNIT_SKILLS = {
    volks = { 3, 5, 17, 21, 27, 31, 32 },                  -- what is left at home: old guns, V-1s, more old men
    vg = { 5, 8, 9, 15, 17, 18, 21, 22, 30, 31, 32, 35 },  -- a whole division's guns, and its StuGs
    jager = { 5, 6, 8, 9, 13, 17, 18, 19, 21 },            -- scouting, and light things that keep up
    feld = { 5, 8, 13, 17, 21, 25, 26, 27, 32 },           -- the road: halftracks, and whoever they can round up
    fj = { 5, 8, 13, 19, 21, 23, 24, 28, 30 },             -- from the air
    luft = { 3, 8, 9, 18, 21, 23, 24, 25, 28 },            -- everything that flies, and flak
    brand = { 6, 8, 9, 13, 19, 23, 24, 28 },               -- the Abwehr, and quick strikes
    ss = { 4, 5, 15, 19, 21, 22, 24, 25, 26, 30, 31, 33, 35 }, -- the heavy tanks
}
local function allowedSkills()
    local own = G.UNIT_SKILLS[player.gsUnit or "wehr"]
    local list = {}
    if own then
        for _, id in ipairs(G.SKILLS_FOR_ALL) do list[#list + 1] = id end
        for _, id in ipairs(own) do list[#list + 1] = id end
    else
        for id = 1, 35 do list[#list + 1] = id end
    end
    return list
end

-- the three on offer: each one of the unit's, no two the same, and none he already has while there are others
-- all: every one drawn again (the game has just shuffled them), else only those that don't belong
function G.fitOffers(all)
    local picks = player.skillPick
    if type(picks) ~= "table" or #picks ~= 3 then return end
    local list, ok, has = allowedSkills(), {}, {}
    for _, id in ipairs(list) do ok[id] = true end
    for _, s in ipairs(type(player.skill) == "table" and player.skill or {}) do has[s.id or 0] = true end
    local out = {}
    for _, p in ipairs(picks) do
        if all or not ok[p.id] or out[p.id] then
            local fresh = {}
            for pass = 1, 2 do
                for _, id in ipairs(list) do
                    local taken = out[id]
                    for _, q in ipairs(picks) do if q ~= p and not all and q.id == id then taken = true end end
                    if not taken and (pass == 2 or not has[id]) then fresh[#fresh + 1] = id end
                end
                if #fresh > 0 then break end
            end
            p.id = fresh[randNbr(#fresh)]
        end
        out[p.id] = true
    end
end

local vanillaShuffle = shuffleAbilities
function shuffleAbilities(...)
    local results = { vanillaShuffle(...) }
    if G.inGermanCampaign() then G.fitOffers(true) end
    return unpack(results)
end

-- (a war from before there were lists, or another unit's co-op career opened)
local vanillaUpdate = love.update
function love.update(...)
    local results = { vanillaUpdate(...) }
    if type(player) == "table" and player.gameState ~= 0 and G.inGermanCampaign() then G.fitOffers() end
    return unpack(results)
end

-- ---------------------------------------------------------------- the ones that do something else
-- 11: they are the computer's, like every friend; a war's own rule for those (W.friendsFollow, W.pushOn) calls them to
-- your squad, through the Americans between. behind: px past the nearest American ahead of you; alone: with none there
G.FLANK = { men = 3, behind = 450, alone = 900 }
local vanillaFlanking = performPlayerSkill11
function performPlayerSkill11(nbr, ...)
    local s, W = player.skill[nbr], G.war
    if not (G.inGermanCampaign() and W and W.friend) or s.timer > 0 then return vanillaFlanking(nbr, ...) end
    local front, near = 0, nil
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled == 1 and d.dead ~= 1 and d.health > 10 and d.y < 2000 then front = math.max(front, d.x) end
    end
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" and d.dead ~= 1 and d.health > 10 and d.x > front + 150 and (not near or d.x < near) then near = d.x end
    end
    local x = near and near + G.FLANK.behind or front + G.FLANK.alone
    local top, men = randNbr(2) == 1, G.FLANK.men + s.rarity
    for k = 1, men do
        W.friend(player.gsUnit or "wehr", x + (k - (men + 1) / 2) * 55, 360)
        local d = player.deployedTroops[#player.deployedTroops]
        d.y, d.targety = top and -40 or 760, top and 150 or 570
    end
    s.timer = 1800 - (s.rarity - 1) * 60
    buffSound:clone():play()
    anounceStuff("Our men are behind them!")
end

local function mine() -- the ability whose spot was just clicked (main.lua ~4951: cleared right after)
    local s = G.inGermanCampaign() and type(player.skill) == "table" and player.skill[playerSkillNbr]
    return type(s) == "table" and s or nil
end

-- 3: the game bombs the whole field at once; here a spot is picked first, with the precision strike's prompt
local vanillaBomber = performPlayerSkill3
function performPlayerSkill3(nbr, ...)
    if not G.inGermanCampaign() or player.skill[nbr].timer > 0 then return vanillaBomber(nbr, ...) end
    buffSound:clone():play()
    anounceStuff("Click where the V-1s should fall")
    playerSkillNbr, mousePromptLock, mousePrompt = nbr, 1, 19
end

local vanillaPrecision = precisionStrike
function precisionStrike(x, y, ...)
    local s = mine()
    if s and s.id == 3 then return G.ownV1(x, y, 4 + s.rarity) end
    return vanillaPrecision(x, y, ...)
end

local vanillaWP = alliedWPPrefire
function alliedWPPrefire(x, y, ...)
    local s = mine()
    if s and s.id == 15 then return G.nebelSalvo(x, y, 0, 10 + 2 * s.rarity) end
    return vanillaWP(x, y, ...)
end

return G
