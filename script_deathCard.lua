-- =========================================================
-- germanSide: the death card (Sterbebild) of a man lost in the German campaign (owner, 2026-12-25, with a photo of a
-- real one: "kind of like this style"). The game's letter home (includes/memorialView) is still what is read and
-- how; here it is drawn as the small folded card a German family had printed: his photo on the left page, the Iron
-- Cross, name, unit and dates on the right one, the letter's text under them.
-- - The photo is his hover card (script_names.lua G.faceCard: his unit's uniform, his own face), printed in grey.
-- - The day he fell is the war's own (s.gsFell, script_warHonours.lua): in a German mission the game's day is the
--   number of its map. His birthday is made from his name and id, so it is the same on every co-op window.
-- - The SS get no letter but a dry notice (G.ssNotice), written when the man dies and saved in the letter's place; the
--   Brandenburgers' letters are censored, which is only drawn (the save keeps the whole letter).
-- Looked at with tools/deathCardPreview.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war

G.DEATH_CARD = { w = 960, h = 636 }
local CARD = G.DEATH_CARD
local INK, SOFT = { 0.13, 0.12, 0.11 }, { 0.33, 0.31, 0.28 }
-- (no motto over the cross: a player looked it up, and the Latin and Bible lines were the religious families', mostly Catholic)
local CAPTION, HEADING = "Wir werden Deiner ſtets gedenken!", "Zum Andenken an unſeren braven Sohn"
local REGIMENT = { wehr = "in an infantry regiment", volks = "in the Volkssturm", vg = "in a Volksgrenadier regiment",
    jager = "in a Jäger battalion", feld = "in the Feldgendarmerie", fj = "in a Fallschirmjäger regiment",
    luft = "in a Luftwaffe field regiment", brand = "in the Brandenburg Division", ss = "in a Waffen-SS regiment" }

-- ---------------------------------------------------------------- his dates
local function number(s) -- the same for the same man
    local n = 7
    for c in (tostring(s.name) .. tostring(s.id or 0)):gmatch(".") do n = (n * 31 + c:byte()) % 1000003 end
    return n
end

-- day, month, year born; day, month, year fallen (without days for a man lost before the days were kept)
function G.deathCardDates(s)
    local age = math.max(16, math.min(70, tonumber(s.age) or 22))
    local fell = tonumber(s.gsFell)
    if not (fell and W and W.date) then
        local year = tonumber(s.yearOfDeath) or 1944
        return nil, nil, year - age, nil, nil, year
    end
    local d, m, y = W.date(math.floor(fell))
    local n = number(s)
    local bd, bm = n % 28 + 1, math.floor(n / 28) % 12 + 1
    local by = y - age
    if bm > m or bm == m and bd > d then by = by - 1 end
    return bd, bm, by, d, m, y
end

local function dateText(d, m, y) return d and d .. " " .. W.MONTHS[m] .. " " .. y or tostring(y) end

-- ---------------------------------------------------------------- fonts (fonts/, both under the Open Font License)
local files = { fraktur = "fonts/UnifrakturMaguntia.ttf", serif = "fonts/OldStandard-Regular.ttf" }
local data, fonts = {}, {}
local function font(kind, size)
    local key = kind .. size
    if fonts[key] then return fonts[key] end
    if data[kind] == nil then data[kind] = G.readModFile and G.readModFile(files[kind]) or false end
    local ok, made = pcall(function() return data[kind] and love.graphics.newFont(data[kind], size) end)
    fonts[key] = ok and made or love.graphics.newFont(math.floor(size * 0.8))
    return fonts[key]
end

-- a line in the middle of a page, smaller if it doesn't fit
local function centred(text, f, x, y, width)
    local g = love.graphics
    local w = f:getWidth(text)
    local k = math.min(1, width / math.max(1, w))
    g.setFont(f)
    g.print(text, math.floor(x + (width - w * k) / 2), y + math.floor(f:getHeight() * (1 - k) / 2), 0, k, k)
end

-- ---------------------------------------------------------------- the paper and the photo, made once
local paper
local function card()
    if paper then return paper end
    local g, w, h = love.graphics, CARD.w, CARD.h
    local grain = love.image.newImageData(256, 256)
    grain:mapPixel(function(x, y)
        local v = 0.965 + 0.035 * love.math.noise(x / 40, y / 40, 3.3) + (love.math.noise(x * 0.9, y * 0.9) - 0.5) * 0.022
        return v, v, v, 1
    end)
    local cloth = g.newImage(grain)
    cloth:setWrap("mirroredrepeat", "mirroredrepeat")
    local canvas = g.newCanvas(w, h)
    g.push("all")
    g.origin() g.setScissor() g.setShader() g.setCanvas(canvas) g.clear(0, 0, 0, 0) g.setBlendMode("alpha")
    g.setColor(0.945, 0.925, 0.868)
    g.draw(cloth, g.newQuad(0, 0, w, h, 256, 256))
    -- the fold: a dark line, the paper rising to it on both sides
    for i = 0, 26 do
        g.setColor(0.25, 0.2, 0.12, 0.13 * (1 - i / 27) ^ 2)
        g.rectangle("fill", w / 2 - i - 1, 0, 1, h)
        g.setColor(1, 1, 0.97, 0.16 * (1 - i / 27) ^ 2)
        g.rectangle("fill", w / 2 + i + 1, 0, 1, h)
    end
    g.setColor(0.3, 0.25, 0.17, 0.45) g.rectangle("fill", w / 2, 0, 1, h)
    -- handled edges
    for i = 0, 13 do
        g.setColor(0.42, 0.33, 0.18, 0.055 * (1 - i / 14))
        g.rectangle("line", i + 0.5, i + 0.5, w - 2 * i - 1, h - 2 * i - 1)
    end
    g.pop()
    paper = canvas
    return paper
end

local PHOTO = { x = 90, y = 70, w = 300, h = 354, cut = 50 } -- cut: how much of the hover card's width is on it
local photos, plain = {}, nil
local function photo(s)
    local key = table.concat({ tostring(s.name), tostring(s.id), tostring(s.eyes), tostring(s.nose), tostring(s.mouth) }, "/")
    if photos[key] ~= nil then return photos[key] or nil end
    local ok, made = pcall(function()
        local face = G.faceCard and G.faceCard(s) or rawget(_G, "faceBaseMemorial")
        local g = love.graphics
        local fw, fh = face:getDimensions()
        plain = plain or g.newCanvas(fw, fh, { dpiscale = 1 }) -- (read point by point below)
        g.push("all")
        g.origin() g.setScissor() g.setShader() g.setColor(1, 1, 1, 1)
        g.setCanvas(plain) g.clear(0, 0, 0, 1) g.setBlendMode("alpha", "premultiplied") g.draw(face)
        g.pop()
        local from, out = plain:newImageData(), love.image.newImageData(PHOTO.w, PHOTO.h)
        -- (the card's black border stays off the photo)
        local left, top, k = (fw - PHOTO.cut) / 2, 2, PHOTO.cut / PHOTO.w
        local grey = {}
        for y = 0, fh - 1 do
            for x = 0, fw - 1 do
                local r, gr, b = from:getPixel(x, y)
                grey[y * fw + x] = 0.34 * r + 0.55 * gr + 0.11 * b
            end
        end
        local function at(x, y) return grey[math.max(2, math.min(fh - 3, y)) * fw + math.max(2, math.min(fw - 3, x))] end
        out:mapPixel(function(px, py)
            -- soft between the drawing's points, as a small print blown up (a quadratic spline)
            local x, y = left + (px + 0.5) * k - 0.5, top + (py + 0.5) * k - 0.5
            local ix, iy = math.floor(x + 0.5), math.floor(y + 0.5)
            local tx, ty = x - ix, y - iy
            local ax, bx, cx = 0.5 * (0.5 - tx) ^ 2, 0.75 - tx * tx, 0.5 * (0.5 + tx) ^ 2
            local ay, by, cy = 0.5 * (0.5 - ty) ^ 2, 0.75 - ty * ty, 0.5 * (0.5 + ty) ^ 2
            local v = ay * (ax * at(ix - 1, iy - 1) + bx * at(ix, iy - 1) + cx * at(ix + 1, iy - 1))
                + by * (ax * at(ix - 1, iy) + bx * at(ix, iy) + cx * at(ix + 1, iy))
                + cy * (ax * at(ix - 1, iy + 1) + bx * at(ix, iy + 1) + cx * at(ix + 1, iy + 1))
            v = math.max(0, math.min(1, v * 1.12 + 0.03))
            -- the printer's dots, and the grain of the paper
            local dots = math.sin((px + py) * 1.35) * math.sin((px - py) * 1.35)
            v = v + dots * 0.05 * (1 - math.abs(2 * v - 1)) + (love.math.noise(px * 0.7, py * 0.7, 9.1) - 0.5) * 0.05
            v = math.max(0, math.min(1, v))
            return 0.12 + v * 0.78, 0.115 + v * 0.755, 0.105 + v * 0.695, 1
        end)
        return g.newImage(out)
    end)
    if not ok then print("[germanSide] death card photo: " .. tostring(made)) end
    photos[key] = ok and made or false
    return photos[key] or nil
end

-- ---------------------------------------------------------------- the SS man's notice
-- (owner, 2026-12-25: "it shouldn't have warm things for sure ... still full, but more straightforward with how he
-- worked, because of his lineage"). No story, no sympathy: his record, how he fell, what is sent back. Written in the
-- letter's place when he dies (script_warHonours.lua), from the letter itself and his own numbers, so it goes to a
-- teammate like any other letter. His proof of ancestry: the SS asked for one back to 1800, to 1750 for officers.
local NOTICE = "Notice to the next of kin,"
local JOBS = { medic = "a medic", sniper = "a sniper", scout = "a scout", gunner = "a machine gunner", officer = "an officer", engy = "a pioneer",
    sapper = "a sapper", comms = "a radio operator", AT = "an anti-tank man", commando = "a commando", intel = "an intelligence man",
    mortar = "a mortarman" }

local function whole(n) return math.max(0, math.floor(tonumber(n) or 0)) end
local function times(n) return n == 1 and "once" or n == 2 and "twice" or n .. " times" end

-- a paragraph's sentences ("C. Meier" is not the end of one)
local function sentences(text)
    local out, from = {}, 1
    while true do
        local _, stop = text:find("[%w%)][%w%)]%. ", from)
        out[#out + 1] = text:sub(from, stop and stop - 1)
        if not stop then return out end
        from = stop + 1
    end
end
local function has(text, words)
    for _, w in ipairs(words) do if text:find(w, 1, true) then return true end end
    return false
end

-- the game's letter, always in this order: greeting, news, how it happened, his end, then what he was like
local function parts(text)
    local out = {}
    for p in (text .. "\n\n"):gmatch("(.-)\n\n") do out[#out + 1] = p end
    return out
end

local function isNotice(text) return text:sub(1, #NOTICE) == NOTICE end
function G.ssNotice(s, text)
    if isNotice(text) then return text end
    local p = parts(text)
    local lost = (p[2] or ""):match("He was one of %S+ men we lost on that patrol%.") or (p[2] or ""):match("He was the only man we lost on that patrol%.")
    -- how he worked
    local record = type(s.serviceRecord) == "table" and s.serviceRecord or {}
    local patrols, kills, close = math.max(1, whole(s.patrols)), whole(s.kills), whole(s.hthKills)
    local shots, hits, range = whole(s.shots), whole(s.hits), math.ceil((tonumber(s.longShot) or 0) / 4)
    local km = (tonumber(s.totalGround) or 0) / 48000 * 1.609
    local work = { "He served as " .. (JOBS[s.spec] or "a rifleman") .. " and went out on " .. patrols .. (patrols == 1 and " patrol." or " patrols.") }
    work[#work + 1] = kills == 0 and "No kills are recorded." or "He killed " .. kills .. " of the enemy"
        .. (close > 0 and close < kills and ", " .. close .. " of them hand to hand." or ".")
    if shots > 0 and hits <= shots then work[#work + 1] = "Of " .. shots .. (shots == 1 and " shot" or " shots") .. " fired, " .. hits .. " hit." end
    if range > 0 then work[#work + 1] = "His longest hit was at " .. range .. " metres." end
    if km >= 0.01 then work[#work + 1] = ("He covered %.2f kilometres on foot."):format(km) end
    local saved = whole(record.rescues)
    if saved > 0 then work[#work + 1] = "He returned " .. saved .. (saved == 1 and " wounded man" or " wounded men") .. " to duty." end
    local slow = has(p[4] or "", { "bled", "loss of blood", "burns" }) -- (then the last time he went down is this one)
    local downed = whole(record.timesDowned) - (slow and 1 or 0)
    if downed > 0 then work[#work + 1] = "He was wounded " .. times(downed) .. " and went back into the line." end
    if whole(record.panics) == 0 then work[#work + 1] = "He never fell back." end
    -- how he fell: the facts of it, without the others' names
    local fell = {}
    for _, line in ipairs(sentences(p[3] or "")) do
        if not has(line, { "with him then", "Blood soaked", "His collar", "Most of the bleeding", "went red", "He sank down", "His blood" }) then
            fell[#fell + 1] = (line:gsub("Your son", "He"):gsub("your son", "him"))
        end
    end
    local ending = sentences(p[4] or "")
    if has(ending[1] or "I wish", { "I wish" }) then fell[#fell + 1] = "Nothing more is known."
    else
        for i = 1, ending[1]:sub(1, 10) == "By the end" and 2 or 1 do
            fell[#fell + 1] = ending[i] and (ending[i]:gsub("%. By then.*$", "."):gsub(", while we were", " while the position was"))
        end
    end
    local level = tonumber(s.level) or 1
    local conduct = level >= 8 and "outstanding" or level >= 5 and "very good" or level >= 3 and "good" or "satisfactory"
    return table.concat({ NOTICE, "The regiment informs you that your son is dead." .. (lost and " " .. lost or ""), table.concat(work, " "),
        table.concat(fell, " "), "His conduct was rated " .. conduct .. ". His proof of ancestry, complete to the year " .. (s.spec == "officer" and 1750 or 1800)
        .. ", is returned to you with his pay book and identity disc. His place in the line has been filled.",
        "No further inquiries will be answered.", "For the regiment,\nThe adjutant" }, "\n\n")
end

-- the medic's "your son saved the life of ..." is put in when the patrol is over: not into a notice
local found, Letter = pcall(require, "includes/condolence")
if found and type(Letter) == "table" and type(Letter.finish) == "function" then
    local vanillaFinish = Letter.finish
    function Letter.finish(text, count, patient, ...)
        return vanillaFinish(text, count, not isNotice(tostring(text)) and patient or nil, ...)
    end
end

-- ---------------------------------------------------------------- the Brandenburger's letter, censored
-- His family may not know where he was or what he was doing: a black bar over it, between \1 and \2.
local SECRET = { "fired", " away", "threw", "opened up", "swept", "exploded", "behind the", "our own line", "flamethrower", "launcher", "with him then",
    "firebomb", "grenade" }
local function bar(text) return "\1" .. text .. "\2" end
local function censored(p)
    if p[3] then
        local lines = sentences(p[3])
        for i, line in ipairs(lines) do
            local before, place = line:match("^(He was )(.+)%.$")
            if i == 1 and place then lines[i] = before .. bar(place) .. "."
            elseif has(line, SECRET) then lines[i] = bar(line) end
        end
        p[3] = table.concat(lines, " ")
    end
    if p[4] then
        local lines = sentences(p[4])
        for i, line in ipairs(lines) do
            local before, place = line:match("^(By the end he was )(.+)%.$")
            local who, rest = line:match("^(%u.-)( wa?e?[sr]e? .+)$")
            if place then lines[i] = before .. bar(place) .. "."
            elseif who and has(line, { "close by", "beside him", "firing", "returning fire" }) and not has(who .. " ", { "He ", "Our ", "None ", "We ", "The firing" }) then
                lines[i] = bar(who) .. rest
            end
        end
        p[4] = table.concat(lines, " ")
    end
    return p
end
G.censoredLetter = function(text) return table.concat(censored(parts(text)), "\n\n") end -- (tests)

-- ---------------------------------------------------------------- the letter on it
local layouts = setmetatable({}, { __mode = "k" })
-- the letter without its "To the family of ...," (whose card it is stands above), in lines
local function typeset(s, width, height)
    local l = layouts[s]
    if l and l.of == s.letterHome then return l end
    local ss = s.gsGroup == "ss"
    local text = ss and G.ssNotice(s, s.letterHome) or s.letterHome -- (one lost before there were notices)
    if s.gsGroup == "brand" then text = G.censoredLetter(text) end
    text = text:gsub("^[^\n]-,%s*\n\n", "", 1)
    -- a paragraph in lines { text, bars = { { from, to } } }, word by word (for the bars)
    local function wrap(f, paragraph, most, lines)
        for raw in (paragraph .. "\n"):gmatch("(.-)\n") do
            local line, bars, inside, barred = "", {}, false, false
            for word in raw:gmatch("%S+") do
                local hidden = inside or word:find("\1", 1, true) ~= nil
                inside = hidden and not word:find("\2", 1, true)
                word = word:gsub("[\1\2]", "")
                local longer = line == "" and word or line .. " " .. word
                if line ~= "" and f:getWidth(longer) > most then
                    lines[#lines + 1] = { line, bars = bars }
                    longer, bars, barred = word, {}, false
                end
                if hidden then
                    local to = f:getWidth(longer)
                    if barred then bars[#bars][2] = to else bars[#bars + 1] = { to - f:getWidth(word), to } end
                end
                line, barred = longer, hidden
            end
            lines[#lines + 1] = { line, bars = bars }
        end
    end
    local function set(size, k) -- k: drawn that much smaller, on longer lines
        local f = font("serif", size)
        local lines, y, step, gap = {}, 0, f:getHeight() * (size > 14 and 1.04 or 0.96), size > 14 and 8 or 6
        for paragraph in (text .. "\n\n"):gmatch("(.-)\n\n") do
            local first = #lines + 1
            wrap(f, paragraph, width / k, lines)
            for i = first, #lines do
                lines[i][2] = y
                y = y + step
            end
            y = y + gap
        end
        return { of = s.letterHome, font = f, lines = lines, k = k, high = (y - gap) * k }
    end
    for size = 18, 13, -1 do
        l = set(size, 1)
        if l.high <= height then
            layouts[s] = l
            return l
        end
    end
    for k = 0.96, 0.5, -0.04 do
        l = set(13, k)
        if l.high <= height then break end
    end
    layouts[s] = l
    return l
end

-- the censor's ink over a line of text
local function blot(x, y, w, high)
    local g = love.graphics
    g.setColor(0.07, 0.065, 0.06)
    g.rectangle("fill", math.floor(x) - 2, math.floor(y - high * 0.06), math.ceil(w) + 4, math.ceil(high * 0.9), 1)
    g.setColor(INK)
end

function CARD.draw(s, x, y)
    local g, w, h = love.graphics, CARD.w, CARD.h
    local sheet, picture = card(), photo(s) -- (made before anything is drawn)
    g.push("all")
    g.translate(x, y)
    g.setColor(0, 0, 0, 0.5) g.rectangle("fill", 6, 7, w, h)
    g.setColor(1, 1, 1) g.draw(sheet)
    -- the left page
    if picture then g.draw(picture, PHOTO.x, PHOTO.y) end
    g.setColor(INK) g.setLineWidth(1)
    g.rectangle("line", PHOTO.x - 0.5, PHOTO.y - 0.5, PHOTO.w + 1, PHOTO.h + 1)
    local ss, secret = s.gsGroup == "ss", s.gsGroup == "brand"
    centred(ss and "Gefallen" or CAPTION, font("fraktur", 25), 40, 446, 400)
    local patrols, awards = tonumber(s.patrols) or 0, type(s.awards) == "table" and #s.awards or 0
    local record = patrols .. (patrols == 1 and " patrol, " or " patrols, ") .. awards .. (awards == 1 and " decoration" or " decorations")
    g.setColor(SOFT)
    centred(record, font("serif", 17), 40, 492, 400)
    local service = tostring(s.letterService or ""):gsub("( mi)  /  %d+%.%d+ km", "%1"):gsub("( yd)  /  %d+ m", "%1")
    if service ~= "" then
        g.setFont(font("serif", 15))
        g.printf(service, 60, 518, 360, "center")
    end
    -- the right page
    local rx, rw = w / 2 + 36, w / 2 - 72
    local bd, bm, by, d, m, year = G.deathCardDates(s)
    local body = typeset(s, rw, h - 230 - 24)
    if G.ICON_KIT and G.ICON_KIT.ironCross then
        g.push("all")
        g.translate(rx + rw / 2 - 23 * 1.3, 50 - 23 * 1.3)
        g.scale(1.3, 1.3)
        G.ICON_KIT.ironCross()
        g.pop()
    end
    g.setColor(INK)
    centred(ss and "Verluſtmeldung" or HEADING, font("fraktur", 21), rx, 78, rw)
    -- (an SS man has a call sign for a name, as on his hover card)
    centred(ss and G.ssCallSign and G.ssCallSign(s) or tostring(s.name), font("fraktur", 40), rx, 100, rw)
    local rank = type(soldierRankTell) == "function" and soldierRankTell(s) or ""
    centred(rank .. " " .. (REGIMENT[s.gsGroup or "wehr"] or REGIMENT.wehr), font("serif", 16), rx, 150, rw)
    centred("born " .. (bd and "on " or "in ") .. dateText(bd, bm, by), font("serif", 16), rx, 169, rw)
    local where = type(s.locationOfDeath) == "string" and s.locationOfDeath ~= "" and ", " .. s.locationOfDeath or ""
    local fell = "fell " .. (d and "on " or "in ") .. dateText(d, m, year) .. where
    centred(fell, font("serif", 16), rx, 188, rw)
    if secret and where ~= "" then
        local f = font("serif", 16)
        local right, w1 = math.floor(rx + (rw + f:getWidth(fell)) / 2), f:getWidth(where:sub(3))
        blot(right - w1, 188, w1, f:getHeight())
    end
    g.setLineWidth(1)
    g.line(rx + rw / 2 - 50, 219.5, rx + rw / 2 + 50, 219.5)
    g.setFont(body.font)
    for _, line in ipairs(body.lines) do
        local ly = 230 + math.floor(line[2] * body.k)
        g.print(line[1], rx, ly, 0, body.k, body.k)
        for _, b in ipairs(line.bars) do blot(rx + b[1] * body.k, ly, (b[2] - b[1]) * body.k, body.font:getHeight() * body.k) end
    end
    g.pop()
end

-- ---------------------------------------------------------------- in place of the game's letter
local View = rawget(_G, "MemorialView")
if type(View) == "table" and type(View.open) == "function" then
    local shown -- whose letter is open (the game keeps it to itself)

    local vanillaOpen = View.open
    function View.open(id, ...)
        local results = { vanillaOpen(id, ...) }
        local s = type(player) == "table" and type(player.cimetery) == "table" and player.cimetery[id]
        if View.reading() and type(s) == "table" and s.letterHome then shown = s end
        return unpack(results)
    end

    local function drawn()
        if not (shown and shown.letterHome and G.inGermanCampaign() and View.reading()) then return false end
        local g = love.graphics
        local ok, err = pcall(function()
            g.push("all")
            g.setColor(0.035, 0.031, 0.02, 0.75) g.rectangle("fill", 0, 0, 1280, 720)
            CARD.draw(shown, (1280 - CARD.w) / 2, 23)
            g.setFont(cardFont) g.setColor(1, 0.96, 0.84)
            local more = menuPage == 18 or CampaignMemorial.missionCount() > 1
            g.printf((more and "Left and Right to browse        " or "") .. "Click or Esc to close", 0, 676, 1280, "center")
            g.pop()
        end)
        if not ok then -- (the game's letter, then)
            print("[germanSide] death card: " .. tostring(err))
            shown = nil
        end
        return ok
    end

    local vanillaDebrief = View.debrief
    function View.debrief(...)
        if drawn() then return end
        return vanillaDebrief(...)
    end

    local vanillaDraw = View.draw
    function View.draw(...)
        if drawn() then return end
        return vanillaDraw(...)
    end
end

return G
