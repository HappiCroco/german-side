-- =========================================================
-- germanSide: the German campaign's ranks, start line, medals, letters home and campaign ribbons
-- 1. Your own rank: the game's 13 (rankTell; playerRank1-13) become the German officer's ladder, with
--    the game's own German boards (germRank1-11), and its germanLine is drawn where the blue stripe with
--    the white stars was. Both go in with the campaign's texts (script_campaign.lua G.CAMPAIGN_TEXTS).
-- 2. A soldier's medals: the game keeps their names in the save and asks for them by name (hasAward), so
--    a German name is stored and both names are answered to.
-- 3. The letter home (includes/condolence) is written by the game, then put on the German side; its paper too.
-- 4. A sector's ribbon: the game gives it for being ahead of its calendar, which a German war has not. Here:
--    a mission won there; the silver one for a HARD one or no man lost, the gold one for both.
-- 5. Patrols: a HARD mission won counts as two of them, a VERY HARD one as three.
-- The ribbons themselves are in script_warRibbons.lua.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war

-- ---------------------------------------------------------------- 1. your rank
G.COMMANDER_RANKS = { "Fähnrich", "Leutnant", "Oberleutnant", "Hauptmann", "Major", "Oberstleutnant", "Oberst",
    "Generalmajor", "Generalleutnant", "General der Infanterie", "Generaloberst", "Generalfeldmarschall" }

local vanillaRankTell = rankTell
function rankTell(level, ...)
    return G.inGermanCampaign() and G.COMMANDER_RANKS[level] or vanillaRankTell(level, ...)
end

-- asked once, when the campaign's texts go in for the first time
function G.campaignPictures()
    local texts, straps = G.CAMPAIGN_TEXTS, G.rankPictures and G.rankPictures()
    texts.missionLine = rawget(_G, "germanLine")
    texts.playerRank1 = straps and straps.rank_3 -- (braid and a pip)
    for level = 2, #G.COMMANDER_RANKS do texts["playerRank" .. level] = rawget(_G, "germRank" .. (level - 1)) end
    texts.letterBg = G.letterPaper()
end

-- ---------------------------------------------------------------- 2. medals
G.MEDALS = {
    ["Baptism by Fire"] = "Feuertaufe",
    ["Point Man"] = "Spähtruppabzeichen",
    ["Purple Heart"] = "Verwundetenabzeichen",
    ["Combat Veteran"] = "Infanterie-Sturmabzeichen",
    ["Combat Expert"] = "Nahkampfspange in Silber",
    ["Combat Mastery"] = "Nahkampfspange in Gold",
    ["Medal of Bravery"] = "Eisernes Kreuz 2. Klasse",
    ["Medal of Courage"] = "Eisernes Kreuz 1. Klasse",
    ["Medal of Valor"] = "Deutsches Kreuz in Gold",
    ["Lone Wolf"] = "Einzelkämpferabzeichen",
    ["Original Six"] = "Die ersten Sechs",
    ["Bacon Strips"] = "Brandbinde",
    ["St Luke"] = "Sankt Lukas",
    ["St John"] = "Sankt Johannes",
    ["Shock Trooper"] = "Stoßtruppabzeichen",
    ["Raider Medal"] = "Nachtkämpferabzeichen",
    ["EOD Medal"] = "Minensucherabzeichen",
}
local STAR, CLASP = "Campaign Star for participating in ", "Schlachtspange, "

local function german(name)
    if type(name) ~= "string" then return name end
    if name:sub(1, #STAR) == STAR then return CLASP .. name:sub(#STAR + 1) end
    return G.MEDALS[name] or name
end

local vanillaGiveAward = giveAward
function giveAward(dude, award, ...)
    return vanillaGiveAward(dude, G.inGermanCampaign() and german(award) or award, ...)
end

local vanillaHasAward = hasAward
function hasAward(dude, award, ...)
    if G.inGermanCampaign() and G.MEDALS[award] then
        for _, a in ipairs(dude.awards) do
            if a.name == award then a.name = G.MEDALS[award] end -- (given before 0.23.0)
        end
        award = G.MEDALS[award]
    end
    return vanillaHasAward(dude, award, ...)
end

-- ---------------------------------------------------------------- 3. letters home
-- what the game writes -> what it says in a German's letter; plain text, in this order
local WORDS = {
    -- who fired
    { "a German sniper", "an American sniper" }, { "a German paratrooper", "an American paratrooper" },
    { "a German military policeman", "an American military policeman" }, { "a Luftwaffe soldier", "an Air Corps soldier" },
    { "an SS soldier", "a Ranger" }, { "a Volkssturm rifleman", "a French partisan" },
    { "a Volksgrenadier", "an American rifleman" }, { "a German officer", "an American officer" },
    { "a German light infantryman", "an American light infantryman" }, { "a Wehrmacht soldier", "an American soldier" },
    -- from what
    { "a German Panzer IV", "an American Sherman" }, { "a German StuG assault gun", "an American M10" },
    { "a German Panther tank", "a British Churchill" }, { "a German Tiger tank", "a British Churchill" },
    { "a German Puma armored car", "an American Greyhound" }, { "a German German armored car", "an American armored car" },
    { "a German Kubelwagen", "an American jeep" }, { "a German Pak 36", "an American anti-tank gun" },
    { "a German Pak 38", "an American anti-tank gun" }, { "a German 88 mm gun", "an American Bofors gun" },
    { "a German Flakpanzer", "an American flak halftrack" }, { "a German Flak 30", "an American Bofors gun" },
    { "a German Flak 38", "an American Bofors gun" }, { "a German ZB-60", "an American heavy machine gun" },
    { "a German Wespe", "an American M7 Priest" }, { "a German Nebelwerfer", "an American rocket battery" },
    { "a German ", "an American " },
    { "our jeep", "our Kubelwagen" }, { "our half-track", "our Sd.Kfz. 251" }, { "our Greyhound armored car", "our Puma" },
    { "our M7 Priest", "our Wespe" }, { "our Sherman", "our Panther" }, { "our Churchill tank", "our Tiger" },
    { "our Stuart tank", "our Panzer IV" }, { "our M10 tank destroyer", "our StuG" }, { "our M2 heavy machine gun", "our ZB 60" },
    { "a Tiger shell", "a tank shell" }, { "a Panther shell", "a tank shell" }, { "a StuG shell", "a tank shell" },
    { "a Panzerfaust round", "an anti-tank round" }, { "a Panzerschreck rocket", "an anti-tank rocket" },
    -- where they have been, what they talk about
    { "in a little village in Cornwall", "in a little village in Brittany" }, { "down in Devon", "down in Burgundy" },
    { "in England", "in France" }, { "near Plymouth", "near Caen" }, { "outside Exeter", "outside Rennes" },
    { "Thanksgiving dinner", "Easter dinner" }, { "first dollar", "first mark" }, { "New York", "Berlin" },
    { "a slow blues number", "a slow tango" }, { "he did Churchill in", "he did the Reichsmarschall in" },
    { " for a cigar", " for a baton" }, { "and a box score", "and the results" },
    { "call a ball game for us, pitch by pitch", "call a football match for us, kick by kick" },
    { "made a baseball out of", "made a football out of" }, { "marked the bases", "marked the goals" },
    -- the country
    { "America owes him a debt.", "We owe him a debt." }, { "the spirit of the 29th", "the spirit of this unit" },
    { "in the 29th", "in this unit" }, { "Campaign Stars", "battle clasps" }, { "Campaign Star", "battle clasp" },
    { " yards", " metres" }, { " yard", " metre" },
}

local function capital(text) return (text:gsub("^%l", string.upper)) end
local function swap(text, from, to)
    return (text:gsub(from:gsub("%p", "%%%0"), (to:gsub("%%", "%%%%"))))
end

function G.germanLetter(text)
    for _, w in ipairs(WORDS) do
        text = swap(text, w[1], w[2])
        text = swap(text, capital(w[1]), capital(w[2])) -- (at the head of a sentence)
    end
    return (text:gsub("([%d%.]+) miles", function(n)
        return tonumber(n) and ("%.2f kilometres"):format(tonumber(n) * 1.609) or nil
    end))
end

-- the game counts his battle stars by the name it gave them
local function withStars(s, fn)
    local changed = {}
    for _, a in ipairs(type(s.awards) == "table" and s.awards or {}) do
        if type(a.name) == "string" and a.name:sub(1, #CLASP) == CLASP then
            changed[a] = a.name
            a.name = STAR .. a.name:sub(#CLASP + 1)
        end
    end
    local results = { pcall(fn) }
    for a, name in pairs(changed) do a.name = name end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

local found, Letter = pcall(require, "includes/condolence")
if found and type(Letter) == "table" and type(Letter.write) == "function" then
    local vanillaWrite = Letter.write
    function Letter.write(s, ...)
        if not G.inGermanCampaign() then return vanillaWrite(s, ...) end
        s.gsFell = W.day(player) -- (the war's own day, for his death card: script_deathCard.lua)
        local args, n = { ... }, select("#", ...)
        local text, key = withStars(s, function() return vanillaWrite(s, unpack(args, 1, n)) end)
        if type(text) ~= "string" then return text, key end
        text = G.germanLetter(text)
        if s.gsGroup == "ss" and G.ssNotice then return G.ssNotice(s, text) end -- (a notice, no letter: script_deathCard.lua)
        return text, key
    end
end

-- The paper it is written on (letterBg, also the campaign's last letter): the game's own sheet with the American
-- eagle, seal and stamp painted out, and the Iron Cross printed in the eagle's place. Made here, once, from the
-- picture the game has loaded.
local PRINTED = { { 220, 1, 292, 40 }, { 150, 32, 340, 194 }, { 370, 14, 449, 102 } } -- left, top, right, bottom; the red stamp first
local CLEAN = { 80, 505, 150, 80 } -- a corner without writing, for the grain: x, y, width, height
local paper

-- one print gone: each point takes the colours of the paper round it, the nearer the more, and some grain
local function paintOut(data, box)
    local x0, y0, x1, y1 = unpack(box)
    local w, h = data:getDimensions()
    local function round(x, y) -- the paper's colour about here
        local r, g, b, n = 0, 0, 0, 0
        for dy = -4, 4, 2 do
            for dx = -4, 4, 2 do
                local cr, cg, cb = data:getPixel(math.max(0, math.min(w - 1, x + dx)), math.max(0, math.min(h - 1, y + dy)))
                r, g, b, n = r + cr, g + cg, b + cb, n + 1
            end
        end
        return { r / n, g / n, b / n }
    end
    local left, right, top, bottom = {}, {}, {}, {}
    for y = y0, y1 do left[y], right[y] = round(x0 - 5, y), round(x1 + 5, y) end
    for x = x0, x1 do bottom[x] = round(x, y1 + 5) top[x] = y0 > 8 and round(x, y0 - 5) or bottom[x] end
    for y = y0, y1 do
        for x = x0, x1 do
            local a, b, c, d = 1 / (x - x0 + 1), 1 / (x1 - x + 1), 1 / (y - y0 + 1), 1 / (y1 - y + 1)
            local all = a + b + c + d
            local gx, gy = CLEAN[1] + (x - x0) % CLEAN[3], CLEAN[2] + (y - y0) % CLEAN[4]
            local grain = data:getPixel(gx, gy) - data:getPixel(gx + 3, gy + 3)
            local out = {}
            for i = 1, 3 do
                out[i] = math.max(0, math.min(1, (left[y][i] * a + right[y][i] * b + top[x][i] * c + bottom[x][i] * d) / all + grain * 0.5))
            end
            local _, _, _, alpha = data:getPixel(x, y)
            data:setPixel(x, y, out[1], out[2], out[3], alpha)
        end
    end
end

function G.letterPaper()
    if paper ~= nil then return paper or nil end
    paper = false
    local g, sheet = love.graphics, rawget(_G, "letterBg")
    if not (g and g.newCanvas and sheet and G.ICON_KIT and G.ICON_KIT.plainCross) then return nil end
    local w, h = sheet:getDimensions()
    if w < 450 or h < 590 then return nil end -- (another picture than the one measured)
    local ok, made = pcall(function()
        local canvas, cross = g.newCanvas(w, h, { dpiscale = 1 }), g.newCanvas(138, 138)
        g.push("all")
        g.origin() g.setScissor() g.setShader() g.setColor(1, 1, 1, 1)
        g.setCanvas(canvas) g.clear(0, 0, 0, 0) g.setBlendMode("replace", "premultiplied") g.draw(sheet)
        g.setCanvas(cross) g.clear(1, 1, 1, 1) g.setBlendMode("alpha") g.scale(3, 3)
        G.ICON_KIT.plainCross()
        g.pop()
        local data = canvas:newImageData()
        if type((data:getPixel(0, 0))) ~= "number" then return nil end -- (no real pictures: the headless tests)
        for _, box in ipairs(PRINTED) do paintOut(data, box) end
        g.push("all")
        g.origin() g.setScissor() g.setShader() g.setColor(1, 1, 1, 1)
        g.setCanvas(canvas) g.clear(0, 0, 0, 0) g.setBlendMode("replace", "premultiplied") g.draw(g.newImage(data))
        g.setBlendMode("multiply", "premultiplied") g.draw(cross, 176, 43) -- (as ink: the paper shows through)
        g.pop()
        return g.newImage(canvas:newImageData())
    end)
    if ok then paper = made or false else print("[germanSide] letter paper: " .. tostring(made)) end
    return paper or nil
end

-- ---------------------------------------------------------------- 4. the sectors' ribbons
-- { the last map of the sector, its first ribbon: plain, then silver and gold, and another's that comes with it }
-- No mission is fought on Omaha or on the Roer, so the fields next to them give those two as well (2026-12-28).
-- From 311 on they are ours, not the game's: kept in player.gsWarRibs, for the same reason as script_ribbons.lua's gsOfficerRibs.
local SECTORS = { { 1, 28 }, { 4, 31, 28 }, { 24, 34 }, { 47, 37 }, { 61, 40 }, { 67, 43 }, { 84, 46 }, { 104, 49 },
    { 107, 52 }, { 136, 55 }, { 162, 58 }, { 184, 88 }, { 204, 91 }, { 215, 91, 94 }, { 231, 94 }, { 240, 97, 94 }, { 261, 97 }, { 267, 100 },
    { 299, 103 }, { 319, 311 }, { 333, 314 } }
W.BERLIN_RIB, W.OWN_RIBS = 317, 311

local function sectorRib(r) return (r >= 28 and r <= 60) or (r >= 88 and r <= 105) end

function W.ribbonFor(m, lost)
    if m.type == "berlin" then return W.BERLIN_RIB, lost == 0 and 2 or lost and lost <= 2 and 1 or 0 end
    for _, s in ipairs(SECTORS) do
        if m.map <= s[1] then
            return s[2], (m.level >= 3 and 1 or 0) + (lost == 0 and 1 or 0), s[3]
        end
    end
end

-- one cuff title, in place of a lesser one; nil if he has as good a one already
function W.cuffTitle(first, grade)
    local ours = first >= W.OWN_RIBS
    if ours and type(player.gsWarRibs) ~= "table" then player.gsWarRibs = {} end
    local ribs = ours and player.gsWarRibs or player.ribs
    for i = #ribs, 1, -1 do
        if ribs[i] >= first and ribs[i] <= first + 2 then
            if ribs[i] >= first + grade then return end
            table.remove(ribs, i)
            if not ours and (tonumber(player.lastRib) or 0) > #ribs then player.lastRib = #ribs end -- (so the menu shows the new one)
        end
    end
    ribs[#ribs + 1] = first + grade
    if type(player.gsWar) == "table" and W.tell then W.tell(player.gsWar, "You have earned the " .. tostring(G.RIBBONS[first + grade].name) .. "!") end
    return first + grade
end

-- had: how many ribbons there were before the game counted the mission
function W.giveRibbon(m, had)
    local ribs = player.ribs
    for i = #ribs, had + 1, -1 do if sectorRib(ribs[i]) then table.remove(ribs, i) end end -- the calendar's
    local lost = m.casualty and (tonumber(player.casualty) or 0) - m.casualty
    local first, grade, also = W.ribbonFor(m, lost)
    if not first then return end
    local given = W.cuffTitle(first, grade)
    if also then W.cuffTitle(also, grade) end
    return given
end

-- ---------------------------------------------------------------- 5. patrols
-- (owner, 2026-12-25: a hard mission "worth more patrols", a very hard one 3, so the medals for them come sooner)
-- What a mission won counts for, by its difficulty. The game counts one for each man at the start of every mission
-- (bcChecks.lua ~593), won or lost: the rest is added here to those still alive.
W.PATROLS = { 1, 1, 2, 3, 4, 5 }
-- the game's medals for them, given at its finish line just before this (urb_engine.lua ~6636): patrols, name, picture
local PATROL_MEDALS = { { 10, "Combat Veteran", 4 }, { 25, "Combat Expert", 5 }, { 50, "Combat Mastery", 6 } }

function W.countPatrols(m)
    local extra = (W.PATROLS[m.level] or 1) - 1
    if extra <= 0 then return end
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.playerControlled == 1 and d.dead ~= 1 and (tonumber(d.health) or 0) > 0 then
            d.patrols = (tonumber(d.patrols) or 0) + extra
            for _, medal in ipairs(PATROL_MEDALS) do
                if d.patrols >= medal[1] and type(d.awards) == "table" and not hasAward(d, medal[2]) then
                    giveAward(d, medal[2], medal[3])
                    d.maxSave = (tonumber(d.maxSave) or 0) + 1
                end
            end
        end
    end
end

return G
