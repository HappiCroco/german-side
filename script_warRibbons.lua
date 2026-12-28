-- =========================================================
-- germanSide: the campaign's ribbons, added to script_ribbons.lua's G.RIBBONS (the same swap)
-- A sector's three ribbons are cuff titles, the Wehrmacht's own mark for a campaign fought (Kreta, Afrika,
-- Kurland): the place's name in grey, in silver, in gold; how they are earned: script_warHonours.lua. The rest
-- are clasps in the same style. What a ribbon does is the game's. Those with a joke for a picture keep it.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local K = G.RIBBON_KIT
local R = G.RIBBONS
local S = K.S

-- ---------------------------------------------------------------- the sectors' cuff titles
local GREY = { 0.62, 0.64, 0.60 }
local GRADES = {
    { "", GREY, "Win a mission there." },
    { " in Silber", K.SILVER, "Win a HARD mission there,\n or lose nobody." },
    { " in Gold", K.GOLD, "Win a HARD mission there\n and lose nobody." },
}
local GREEN, BLACK, BROWN, BLUE = { 0.12, 0.25, 0.15 }, { 0.10, 0.10, 0.11 }, { 0.30, 0.19, 0.11 }, { 0.14, 0.20, 0.32 }

local font
local function cuffTitle(text, cloth, thread)
    return function()
        local lg = love.graphics
        K.cloth({ { thread, 2 }, { cloth, 24 }, { thread, 2 } })
        font = font or lg.newFont(10 * S)
        lg.setFont(font)
        local w, h = font:getWidth(text), font:getHeight()
        local k = math.min(1, 67 * S / w)
        local x, y = K.CX - w * k / 2, K.CY - h * k / 2
        K.color(K.darker(cloth, 0.4))
        lg.print(text, x + 0.6 * S, y + 0.6 * S, 0, k, k)
        K.color(thread)
        lg.print(text, x, y, 0, k, k)
    end
end

-- first ribbon, name, cloth, what it does (%s: the three grades' numbers)
for _, s in ipairs({
    { 28, "Normandie", BLUE, "Soldiers start with %s xp.", 1, 3, 5 },
    { 31, "Aure", GREEN, "%s%% of new soldiers start with a Gewehr 43.", 1, 3, 5 },
    { 34, "Bocage", GREEN, "Vehicles stay %s sec longer.", 30, 60, 90 },
    { 37, "Saint-Lô", BLACK, "%s%% to have a replacement on casualty.", 1, 5, 10 },
    { 40, "Vire", BROWN, "Soldiers bleed %s%% slower.", 5, 10, 25 },
    { 43, "Lüttich", BLACK, "%s%% for enemies to drop loot.", 1, 3, 5 },
    { 46, "Vor Brest", BLUE, "All mortars drop %s more rounds.", 1, 2, 3 },
    { 49, "Festung Brest", BLUE, "Explosions do %s%% more damage to enemies.", 10, 20, 30 },
    { 52, "Westwall", BROWN, "An extra %s xp at the end of a mission.", 250, 500, 750 },
    { 55, "Aachen", BLACK, "%s%% that the front holds after a lost mission.", 5, 10, 20 },
    { 58, "Hürtgenwald", GREEN, "Soldiers walk faster by %s.", 1, 3, 5 },
    { 88, "Rhein", BLUE, "%s%% to have a free supply drop at the\n mid point of a map.", 1, 3, 5 },
    { 91, "Ardennen", GREEN, "%s%% to have a Panther with you\n after a lost mission.", 10, 20, 30 },
    { 94, "Rur", BLUE, "Soldiers have %s%% to regain full morale\n when killing an enemy.", 1, 3, 5 },
    { 97, "Köln", BLACK, "Loot items have %s%% to not be consumed.", 1, 3, 5 },
    { 100, "Mönchengladbach", BROWN, "%s%% of American weapons will be lootable.", 1, 2, 3 },
    { 103, "Heimat", BLACK, "When shot, soldiers have %s%% to take no damage.", 1, 2, 3 },
    -- (ours: script_warBerlin.lua plays them)
    { 311, "Magdeburg", GREEN, "Germans who fight beside you\n have %s more health.", 10, 20, 30 },
    { 314, "Elbe", BLUE, "%s more Germans come along\n on every mission.", 1, 2, 3 },
    { 317, "Berlin", { 0.34, 0.07, 0.07 }, "Better command abilities at a promotion:\n +%s on the die for a higher tier.", 1, 2, 3,
        { "Win the last stand.", "Win the last stand\n and lose two men at most.", "Win the last stand\n and lose nobody." } },
}) do
    for grade, g in ipairs(GRADES) do
        R[s[1] + grade - 1] = { name = "Ärmelband " .. s[2] .. g[1], madeUp = true,
            desc = "\n " .. (s[8] and s[8][grade] or g[3]) .. "\n " .. s[4]:format(s[4 + grade]),
            draw = cuffTitle(s[2], s[3], g[2]) }
    end
end

-- ---------------------------------------------------------------- the others
local function assaultBadge(metal)
    return function()
        K.cloth(K.FIELD)
        K.wreath(K.CX, K.CY, 8 * S, 9.5 * S, metal)
        K.crossedSwords(K.CX, K.CY, 5 * S, metal)
    end
end
local function comrades(metal, n)
    return function()
        K.cloth(K.SERVICE)
        for i = 1, n do K.disc(K.CX + (i - (n + 1) / 2) * 15 * S, K.CY, 4.5 * S, metal) end
    end
end

R[1] = { name = "Allgemeines Sturmabzeichen", draw = assaultBadge(K.SILVER) }
R[2] = { name = "Allgemeines Sturmabzeichen in Gold", draw = assaultBadge(K.GOLD) }
R[3] = { name = "Waldspange", madeUp = true }
R[4] = { name = "Anatomiespange nach Urb", madeUp = true }
R[5] = { name = "Kameradschaftsspange in Bronze", madeUp = true, draw = comrades(K.BRONZE, 1) }
R[6] = { name = "Kameradschaftsspange in Silber", madeUp = true, draw = comrades(K.SILVER, 2) }
R[7] = { name = "Kameradschaftsspange in Gold", madeUp = true, draw = comrades(K.GOLD, 3) }
R[8] = { name = "Fliegerleitspange", madeUp = true, draw = function()
    K.cloth(K.FLYERS)
    K.lightning(K.CX, K.CY, 11 * S, K.SILVER)
end }
R[18] = { name = "Siegesspange", madeUp = true, draw = function()
    K.cloth(K.IRON_CROSS)
    K.wreath(K.CX, K.CY, 8 * S, 9.5 * S, K.GOLD)
end }
R[19] = { name = "Schanzspange", madeUp = true }
R[108] = { name = "Ausbildungsspange", madeUp = true }
R[109] = { name = "Disziplinspange", madeUp = true }
R[110] = { name = "Mondscheinspange", madeUp = true,
    desc = "Have a 75 waves game while playing the Moongrave event. \n Grants a free spirit of the division.. Or maybe it is just after life." }
R[111] = { name = "Gedenkspange", madeUp = true }

return G
