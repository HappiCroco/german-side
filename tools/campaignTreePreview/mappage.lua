-- The doctrine as a map you drag, zoom and spend points on, for all nine units (the mod's script_doctrineData.lua holds its words, plans/doctrine.md the reasons),
-- and behind the CAREER tab the command abilities with a number instead of a clock.
-- steps.lua's "map" takes pictures of it; with PLAY=1 ("Open the doctrine map.bat") it stays open for the mouse. Nothing of it is in the mod.
return function(T, dir)
    local g = love.graphics
    local G, W = germanSide, germanSide.war
    local UI = require("includes/trenchUI")
    local Chrome = require("includes/menuChrome")
    local Campaign = require("includes/campaignBriefing")
    local M = assert(loadfile(dir .. "../../script_doctrineData.lua"))()
    -- four whose German words are only in while a German campaign is on (script_vehicles.lua), and Kampfgeist's picture
    M.WORDS = {
        skillText_2 = "Kampfgeist", playerSkillText_2 = "Kampfgeist: Fill a soldier with fighting spirit, restoring him to maximum health and morale instantly. Its number is 1 lower for every 2 tiers above bronze.",
        skillText_16 = "Vorwärts!!", playerSkillText_16 = "Vorwärts!!: This ability will reset the skill timers of all soldiers to 0.",
        skillText_23 = "Me 262", playerSkillText_23 = "Me 262: Call in a jet fighter to do a rocket run on a target. The plane will fire 5 rockets + 1 per rarity tier.",
        skillText_24 = "Stuka", playerSkillText_24 = "Stuka: Call in a Stuka to saturate an area with its guns. + 3 rounds per rarity tier.",
        playerSkillIcon2 = "eisernesKreuz",
    }
    M.CLOCKS = { { " Costs %d+%.$", "" } } -- (the mod's own texts end with it; the box says it below)
    local font, text = UI.font, UI.text
    local steel, white, rule = { 26, 28, 27, 238 }, { 247, 245, 238 }, { 65, 67, 60 }
    local wine, dim, green, ink = { 99, 23, 20 }, { 128, 129, 117 }, { 150, 190, 120 }, { 9, 10, 9 }
    local blue = { 126, 178, 226 }
    local PLAY = os.getenv("PLAY")
    local LEVELS = { "EASY", "NORMAL", "HARD", "VERY HARD" }

    -- ------------------------------------------------------------ pictures
    G.addIconDrawing("mockFlag", function() -- a white flag
        g.setColor(0, 0, 0, 1) g.setLineWidth(4) g.line(13, 32, 13, 7)
        g.setColor(0.55, 0.4, 0.22, 1) g.setLineWidth(2) g.line(13, 31, 13, 8)
        local cloth = { 14, 9, 22, 11, 31, 9, 29, 15, 31, 22, 22, 24, 14, 21 }
        g.setColor(1, 1, 1, 1)
        for _, t in ipairs(love.math.triangulate(cloth)) do g.polygon("fill", t) end
        g.setColor(0, 0, 0, 1) g.setLineWidth(1.5) g.polygon("line", cloth)
    end)
    local faces = {}
    local function portrait(id)
        if faces[id] then return faces[id] end
        local n = 1
        for i, u in ipairs(W.UNITS) do if u.id == id then n = i end end
        local w, h = faceBase2:getDimensions()
        local canvas, big, half = g.newCanvas(w, h), g.newCanvas(w * 4, h * 4), g.newCanvas(w * 2, h * 2)
        g.push("all")
        g.origin() g.setScissor() g.setColor(1, 1, 1, 1) g.setBlendMode("alpha")
        g.setCanvas(big) g.clear(0, 0, 0, 0) g.scale(4, 4)
        if id == "ss" then G.SS_CARD.draw(1) else G.CARDS.draw(id) end
        g.origin() g.setColor(1, 1, 1, 1) g.setBlendMode("alpha", "premultiplied")
        g.setCanvas(half) g.clear(0, 0, 0, 0) g.draw(big, 0, 0, 0, 0.5, 0.5)
        g.setCanvas(canvas) g.clear(0, 0, 0, 0) g.setBlendMode("alpha") g.draw(faceBase2, 0, 0)
        if id ~= "ss" then for _, part in ipairs({ "eyes", "nose", "mouth" }) do g.draw(_G["face_" .. part .. n], 0, 0) end end
        g.setBlendMode("alpha", "premultiplied") g.draw(half, 0, 0, 0, 0.5, 0.5)
        g.pop()
        faces[id] = g.newImage(canvas:newImageData())
        return faces[id]
    end
    local icons, missing = {}, {}
    local function picture(spec)
        if icons[spec] ~= nil then return icons[spec] end
        local name, zoom = spec:match("^([^:]+):?([%d.]*)$")
        local img
        if name:sub(1, 1) == "@" then
            local file = name:sub(2)
            name = "gsMock_" .. file
            _G[name] = g.newImage("sprites/" .. file .. ".png")
        end
        if rawget(_G, name) and (name:find("Icon") or name == "tobrukBuild") then img = _G[name]
        else img = G.icon(name) or G.pictureIcon(name, tonumber(zoom)) end
        if not img then missing[#missing + 1] = spec end
        icons[spec] = img or false
        return icons[spec]
    end
    local function icon(spec, cx, cy, size, a)
        local img = type(spec) == "string" and picture(spec) or spec
        if not img or type(img) == "string" then return end
        local w, h = img:getDimensions()
        local s = size / math.max(w, h)
        g.push("all")
        if img:typeOf("Canvas") then g.setBlendMode("alpha", "premultiplied") g.setColor(a, a, a, a) else g.setColor(1, 1, 1, a) end
        g.draw(img, cx, cy, 0, s, s, w / 2, h / 2)
        g.pop()
    end
    local function glow(x, y, r, c, a)
        g.push("all")
        g.setBlendMode("add")
        for k = 1, 9 do g.setColor(c[1] / 255, c[2] / 255, c[3] / 255, a / 9) g.circle("fill", x, y, r * k / 9, 40) end
        g.pop()
    end
    local function two(x, y, s, c) -- (two men side by side: it helps the team)
        for _, o in ipairs({ { 3.2, -0.6, 0.8 }, { -2.6, 0, 1 } }) do
            UI.color(ink) g.circle("fill", x + o[1] * s, y + (o[2] - 3.4) * s, 3.4 * s * o[3], 16) g.arc("fill", x + o[1] * s, y + (o[2] + 5.4) * s, 5.7 * s * o[3], math.pi, 2 * math.pi, 16)
            UI.color(c, 255 * (o[3] == 1 and 1 or 0.7)) g.circle("fill", x + o[1] * s, y + (o[2] - 3.4) * s, 2.5 * s * o[3], 16) g.arc("fill", x + o[1] * s, y + (o[2] + 5) * s, 4.6 * s * o[3], math.pi, 2 * math.pi, 16)
        end
    end
    local function dots(x, y, uses, left) -- (how often an action still goes in this mission)
        for i = 1, uses do
            UI.color(ink) g.circle("fill", x + (i - 1) * 16, y, 6.5, 24)
            UI.color(i <= left and UI.brass or { 70, 72, 65 }) g.circle(i <= left and "fill" or "line", x + (i - 1) * 16, y, 5, 24)
        end
    end
    local function often(n) return not n.uses and "ANY TIME" or n.uses == 1 and "ONCE A MISSION" or n.uses == 2 and "TWICE A MISSION" or n.uses .. " TIMES A MISSION" end

    -- ------------------------------------------------------------ a unit's map: px from the middle at zoom 1
    local function build(u)
        local map = { unit = u, nodes = {}, byName = {}, regions = {}, branch = {}, total = 0, acts = 0, team = 0 }
        local function put(step, cost, degrees, d, s)
            local a = math.rad(degrees)
            local n = { name = step[1], kind = step[2], does = step[3], icon = step[4], team = step[5] == "T", uses = step.uses, cost = cost,
                x = math.cos(a) * d - math.sin(a) * s, y = math.sin(a) * d + math.cos(a) * s, from = {} }
            map.nodes[#map.nodes + 1] = n
            T.check(not map.byName[n.name], u.id .. ": two steps called " .. n.name)
            map.byName[n.name] = n
            map.total, map.acts, map.team = map.total + cost, map.acts + (n.kind == "act" and 1 or 0), map.team + (n.team and 1 or 0)
            picture(n.icon)
            return n
        end
        local function grow(n, ...) for _, f in ipairs({ ... }) do n.from[#n.from + 1] = f end end
        map.root = put({ u.trait[1], "trait", u.trait[2], u.trait[3] }, 0, 0, 0, 0)
        local group = {}
        for _, gr in ipairs(M.GENERIC) do if gr.at % 90 ~= 0 then -- (the four groups of this mock-up; the mod has eight since)
            local n = {}
            for i, p in ipairs({ { 165, 0 }, { 290, -84 }, { 290, 84 }, { 415, 0 } }) do n[i] = put(gr[i], M.COST.group[i], gr.at, p[1], p[2]) end
            grow(n[1], map.root) grow(n[2], n[1]) grow(n[3], n[1]) grow(n[4], n[2], n[3])
            group[gr.at] = n
        end end
        for b, at in ipairs({ 180, 270, 0, 90 }) do
            local br, n, helps = u[b], {}, 0
            for i, p in ipairs({ { 440, -88 }, { 440, 88 }, { 610, -165 }, { 610, 0 }, { 610, 165 }, { 785, 0 }, { 960, -105 }, { 960, 105 } }) do
                n[i] = put(br[i + 1], M.COST.branch[i], at, p[1], p[2])
                if n[i].team then helps = helps + 1 end
            end
            T.check(helps == 1, u.id .. ", " .. br[1] .. ": one step for the team, not " .. helps)
            grow(n[1], group[(at - 45) % 360][3]) grow(n[2], group[(at + 45) % 360][2])
            grow(n[3], n[1]) grow(n[4], n[1], n[2]) grow(n[5], n[2]) grow(n[6], n[3], n[4], n[5]) grow(n[7], n[6]) grow(n[8], n[6])
            n[7].other, n[8].other, n[7].last, n[8].last = n[8], n[7], true, true
            map.branch[at] = n
            local a = math.rad(at)
            map.regions[#map.regions + 1] = { br[1], math.cos(a) * 700, math.sin(a) * 700, at % 180 == 0 }
        end
        for i, at in ipairs({ 225, 315, 45, 135 }) do
            local n = put(u[4 + i], M.COST.bridge, at, 640, 0)
            grow(n, group[at][4], map.branch[(at - 45) % 360][5], map.branch[(at + 45) % 360][3])
        end
        return map
    end
    local maps = {}
    for i, u in ipairs(M.UNITS) do maps[i] = build(u) portrait(u.id) end

    -- ------------------------------------------------------------ the state
    local S = { i = 1, x = 0, y = 0, zoom = 0.9, wars = {} }
    local map, war -- the unit shown, and its war: { has, spent, earned, day }
    local function show(i)
        S.i = (i - 1) % #maps + 1
        map = maps[S.i]
        if not S.wars[S.i] then S.wars[S.i] = { has = { [map.root] = true }, spent = 0, earned = M.START, day = 1, wait = {} } end
        war, S.pick, S.x, S.y, S.zoom = S.wars[S.i], nil, 0, 0, 0.9
    end
    local function left() return war.earned - war.spent end
    local function stateOf(n)
        if war.has[n] then return "on" end
        if n.other and war.has[n.other] then return "shut" end
        for _, f in ipairs(n.from) do if war.has[f] then return "open" end end
        return "far"
    end
    local function learn(n)
        if stateOf(n) ~= "open" or n.cost > left() then return false end
        war.has[n], war.spent = true, war.spent + n.cost
        return true
    end
    -- the command abilities: used, one waits until the missions have taken its number down to 0
    G.campaignPictures()
    local function word(id, key) return M.WORDS[key .. id] or G.CAMPAIGN_TEXTS[key .. id] or _G[key .. id] end
    local function number(id)
        local n = M.WAIT[id]
        for step, less in pairs(M.LOWER) do
            if map.byName[step] and war.has[map.byName[step]] and (not less.ids or less.ids[id]) then n = n - less.by end
        end
        return math.max(1, n)
    end
    local function call(id)
        if (war.wait[id] or 0) > 0 then return false end
        war.wait[id] = number(id)
        return true
    end
    local function over(takes) for id, n in pairs(war.wait) do war.wait[id] = math.max(0, n - takes) end war.day = war.day + 1 end
    local function win(level) war.earned = math.min(M.CAP, war.earned + M.PAY[level]) over(M.PAY[level]) end
    local function lose() over(M.LOST) end
    local function abilities() -- the ones this unit can have (script_warSkills.lua), the quick ones first
        local list = {}
        if G.UNIT_SKILLS[map.unit.id] then
            for _, from in ipairs({ G.SKILLS_FOR_ALL, G.UNIT_SKILLS[map.unit.id] }) do for _, id in ipairs(from) do list[#list + 1] = id end end
        else for id = 1, 35 do list[id] = id end end
        table.sort(list, function(a, b) if M.WAIT[a] ~= M.WAIT[b] then return M.WAIT[a] < M.WAIT[b] end return a < b end)
        return list
    end
    local function cell(i) return 210 + (i - 1) % 5 * 212, 128 + math.floor((i - 1) / 5) * 76, 206, 70 end

    local VX, VY = 640, 400 -- the view's middle
    local function screen(n) return VX + (n.x - S.x) * S.zoom, VY + (n.y - S.y) * S.zoom end
    local function radius(n) return (n.kind == "trait" and 36 or n.last and 31 or 25) * math.max(0.55, S.zoom) end
    local function clampView()
        S.zoom = math.max(0.29, math.min(1.5, S.zoom))
        S.x, S.y = math.max(-1000, math.min(1000, S.x)), math.max(-1000, math.min(1000, S.y))
    end
    local function nodeAt(mx, my)
        for _, n in ipairs(map.nodes) do
            local x, y = screen(n)
            if (x - mx) ^ 2 + (y - my) ^ 2 < (radius(n) + 5) ^ 2 then return n end
        end
    end
    local CARD, LEARN = { 1004, 96, 260, 420 }, { 1020, 458, 228, 44 }
    local SIDE, MINI = { 16, 96, 178, 452 }, { 16, 556, 178, 110 }
    local BEFORE, AFTER = { 20, 146, 26, 44 }, { 164, 146, 26, 44 } -- the unit before and after
    local PRETEND = {} -- (only while playing with it: a mission won)
    for i = 1, 4 do PRETEND[i] = { 646 + (i - 1) * 124, 676, 118, 34 } end
    PRETEND[5] = { 1150, 676, 114, 34 } -- (and one lost)
    local TABS = {} -- where the header's tabs are
    local function on(b, mx, my) return mx >= b[1] and mx < b[1] + b[3] and my >= b[2] and my < b[2] + b[4] end
    local function overPanel(mx, my)
        return my < 82 or on(SIDE, mx, my) or on(MINI, mx, my) or S.pick and on(CARD, mx, my) or PLAY and on({ 560, 668, 720, 52 }, mx, my) or on({ 38, 673, 208, 39 }, mx, my)
    end

    -- ------------------------------------------------------------ drawing it
    local paper = g.newImage("ui/menuMap.png")
    paper:setWrap("mirroredrepeat", "mirroredrepeat")
    local pw, ph = paper:getDimensions()
    local sheet = g.newQuad(0, 0, pw * 5, ph * 5, pw, ph)

    local function link(a, b, state)
        local x1, y1 = screen(a)
        local x2, y2 = screen(b)
        local z = math.max(0.6, S.zoom)
        if state == "on" then
            g.setLineWidth(12 * z) UI.color(UI.brass, 30) g.line(x1, y1, x2, y2)
            g.setLineWidth(5 * z) UI.color({ 150, 104, 40 }) g.line(x1, y1, x2, y2)
            g.setLineWidth(2 * z) UI.color({ 255, 222, 140 }) g.line(x1, y1, x2, y2)
        else
            g.setLineWidth((state == "open" and 3 or 2) * z)
            UI.color(state == "open" and { 160, 126, 66 } or { 96, 98, 88 }, state == "open" and 255 or 190)
            g.line(x1, y1, x2, y2)
        end
        g.setLineWidth(1)
    end

    local function drawNode(n, hover)
        local x, y = screen(n)
        if x < -90 or x > 1370 or y < 0 or y > 810 then return end
        local r, state, picked = radius(n), stateOf(n), n == S.pick
        local lit = state == "on"
        if n == map.root then glow(x, y, r * 2.4, UI.brass, 0.45) elseif lit then glow(x, y, r * 1.8, { 226, 92, 48 }, 0.42) end
        if picked then glow(x, y, r * 2.3, { 255, 240, 190 }, 0.5) end
        local edge = (picked or hover) and white or lit and UI.brass or state == "open" and { 204, 166, 96 } or { 98, 100, 90 }
        local fill = n == map.root and { 92, 66, 24 } or lit and wine or state == "open" and { 46, 48, 42 } or { 25, 27, 25 }
        g.setLineWidth((picked or hover) and 3 or 2)
        if n.kind == "act" then
            UI.color(ink, 220) g.rectangle("fill", x - r - 3, y - r - 2, r * 2 + 6, r * 2 + 8, 8)
            UI.color(fill) g.rectangle("fill", x - r - 1, y - r - 1, r * 2 + 2, r * 2 + 2, 7)
            UI.color(edge) g.rectangle("line", x - r - 1, y - r - 1, r * 2 + 2, r * 2 + 2, 7)
        else
            UI.color(ink, 220) g.circle("fill", x, y + 1, r + 5, 48)
            UI.color(fill) g.circle("fill", x, y, r + 2, 48)
            UI.color(edge) g.circle("line", x, y, r + 2, 48)
        end
        if n.last or n == map.root then
            g.setLineWidth(1)
            g.circle("line", x, y, r + 7, 48)
            for k = 0, 7 do
                local a = k * math.pi / 4 + math.pi / 8
                g.line(x + math.cos(a) * (r + 7), y + math.sin(a) * (r + 7), x + math.cos(a) * (r + 12), y + math.sin(a) * (r + 12))
            end
        end
        g.setLineWidth(1)
        icon(n.icon, x, y, r * 2 - 4, (lit or picked) and 1 or state == "open" and 0.92 or 0.36)
        if n.team then two(x - r * 0.95, y - r * 0.86, math.max(0.75, S.zoom) * 1.15, lit and { 170, 212, 250 } or state == "far" and { 88, 118, 146 } or blue) end
        if S.zoom < 0.62 and not (picked or hover) then return end
        local big = n.last or n == map.root
        local f = font(big and 18 or 15)
        local colour = (picked or hover) and white or lit and UI.brass or state == "open" and UI.cream or dim
        local ty = y + r + (n.kind == "act" and 5 or big and 14 or 7)
        for _, o in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 2 }, { 1, 1 }, { -1, 1 } }) do text(n.name, x - 100 + o[1], ty + o[2], 200, f, ink, "center") end
        text(n.name, x - 100, ty, 200, f, colour, "center")
        if n.cost > 0 and not lit then -- (its price, on its shoulder)
            local cx, cy = x + r * 0.86, y - r * 0.86
            local can = state == "open" and n.cost <= left()
            UI.color(ink) g.circle("fill", cx, cy, 11, 24)
            UI.color(can and UI.brass or dim) g.circle("line", cx, cy, 10, 24)
            text(n.cost, cx - 12, cy - 9, 25, font(14), can and UI.brass or dim, "center")
        end
    end

    -- the CAREER tab: every command ability of the unit, and its number
    local function drawAbilities()
        local mx, my = love.mouse.getPosition()
        UI.rect(0, 80, 1280, 640, { 16, 18, 15 })
        g.setColor(0.42, 0.41, 0.36, 1)
        g.draw(paper, sheet, 640, 400, 0, 1.4, 1.4, pw * 2.5, ph * 2.5)
        text("COMMAND ABILITIES", 210, 92, 300, font(24), UI.brass)
        text("The number is what a call costs. Every mission takes some of it off. At 0 you have it again.", 424, 98, 840, font(15, true), UI.cream, "right")
        local hot, hx, hy
        for i, id in ipairs(abilities()) do
            local x, y, w, h = cell(i)
            local wait, over = war.wait[id] or 0, mx >= x and mx < x + w and my >= y and my < y + h
            if over then hot, hx, hy = id, x, y end
            UI.panel(x, y, w, h, wait > 0 and { 24, 25, 23, 245 } or steel, over and white or wait > 0 and rule or UI.edge)
            icon(word(id, "playerSkillIcon"), x + 34, y + 35, 50, wait > 0 and 0.28 or 1)
            local name = word(id, "skillText_"):upper():gsub("ä", "Ä")
            local f = font(17):getWidth(name) > 100 and (font(14):getWidth(name) > 100 and 12 or 14) or 17
            text(name, x + 64, y + (f == 17 and 11 or 13), 108, font(f), wait > 0 and dim or white)
            text(wait > 0 and "BACK IN " .. wait or "READY", x + 64, y + 38, 108, font(15), wait > 0 and UI.rust or green)
            if wait > 0 then text(wait, x + 9, y + 17, 50, font(29), white, "center") end
            text(number(id), x + w - 44, y + 18, 36, font(25), wait > 0 and dim or number(id) < M.WAIT[id] and green or UI.brass, "right")
        end
        if hot then -- (what it does, and what its number means in missions)
            local n, does = number(hot), word(hot, "playerSkillText_"):gsub("^[^:]-: ", "")
            for _, clock in ipairs(M.CLOCKS) do does = does:gsub(clock[1], clock[2]) end
            local _, lines = font(14, true):getWrap(does, 356)
            local h = #lines * 17 + 62
            local x, y = math.min(hx, 1264 - 380), hy + 76 + h > 664 and hy - h - 6 or hy + 76
            UI.panel(x, y, 380, h, { 14, 15, 13, 250 }, UI.brass)
            text(does, x + 12, y + 10, 356, font(14, true), white)
            local wins = {}
            for l = 1, 4 do wins[l] = math.ceil(n / M.PAY[l]) end
            text(("Costs %d. Back after %d EASY, %d NORMAL, %d HARD or %d VERY HARD %s."):format(n, wins[1], wins[2], wins[3], wins[4], wins[4] == 1 and "win" or "wins"),
                x + 12, y + h - 42, 356, font(13, true), UI.brass)
        end
    end

    local function drawMap()
        local mx, my = love.mouse.getPosition()
        local over = not overPanel(mx, my) and nodeAt(mx, my) or nil
        g.push("all")
        g.setLineStyle("smooth")
        g.setScissor(0, 80, 1280, 640)
        UI.rect(0, 80, 1280, 640, { 16, 18, 15 })
        g.setColor(0.86, 0.84, 0.72, 1)
        local z = S.zoom * 2.4 -- (so big that it hardly repeats)
        g.draw(paper, sheet, VX - S.x * S.zoom, VY - S.y * S.zoom, 0, z, z, pw * 2.5, ph * 2.5)
        -- everybody's ground, and the names of the unit's own, big and faint
        local cx, cy = VX - S.x * S.zoom, VY - S.y * S.zoom
        UI.color({ 96, 104, 84 }, 52) g.circle("fill", cx, cy, 372 * S.zoom, 96)
        UI.color(UI.edge, 150) g.circle("line", cx, cy, 372 * S.zoom, 96)
        for _, b in ipairs(map.regions) do
            UI.color({ 128, 32, 26 }, 34)
            g.push() g.translate(cx + b[2] * S.zoom, cy + b[3] * S.zoom) g.rotate(math.atan2(b[3], b[2])) g.ellipse("fill", 0, 0, 395 * S.zoom, 245 * S.zoom, 72) g.pop()
            g.push()
            local side = b[4] and { cx + b[2] * S.zoom, cy + (b[3] - 262) * S.zoom } or { cx + (b[2] + 420) * S.zoom, cy + b[3] * S.zoom }
            g.translate(side[1], side[2])
            g.scale(S.zoom)
            text(b[1], -320, -34, 640, font(54), { 226, 176, 108, 105 }, "center")
            g.pop()
        end
        for _, pass in ipairs({ "far", "open", "on" }) do
            for _, n in ipairs(map.nodes) do
                for _, f in ipairs(n.from) do
                    local state = war.has[n] and war.has[f] and "on" or not war.has[n] and war.has[f] and stateOf(n) ~= "shut" and "open" or "far"
                    if state == pass then link(f, n, state) end
                end
            end
        end
        for _, n in pairs(map.branch) do -- (one or the other)
            local x1, y1 = screen(n[7])
            local x2, y2 = screen(n[8])
            local x, y = (x1 + x2) / 2, (y1 + y2) / 2
            if S.zoom >= 0.5 then
                UI.color(ink, 220) g.circle("fill", x, y, 17 * S.zoom + 2, 32)
                UI.color(UI.rust) g.circle("line", x, y, 17 * S.zoom + 2, 32)
                text("OR", x - 30, y - 9, 60, font(15), UI.rust, "center")
            end
        end
        for _, n in ipairs(map.nodes) do if n ~= S.pick and n ~= over then drawNode(n) end end
        if S.pick and S.pick ~= over then drawNode(S.pick) end
        if over then drawNode(over, true) end
        UI.fade(0, 80, 1280, 70, ink, 170)
        UI.fade(0, 720, 1280, -90, ink, 210)
        g.setScissor()
        g.pop()
    end

    local function draw()
        local career = S.page == "career"
        if career then drawAbilities() else drawMap() end

        -- the war's bar
        Chrome.header("CAMPAIGN")
        UI.rect(290, 0, 990, 76, { 14, 15, 13 })
        UI.line(290, 76, 1280, 76, UI.edge)
        UI.rect(290, 77, 990, 3, { 71, 21, 18 })
        UI.line(295, 17, 295, 57, rule)
        local tx = 296
        for _, t in ipairs({ "CAMPAIGN", "DOCTRINE", "SQUAD", "CAREER", "OPTIONS" }) do
            local w = font(20):getWidth(t) + 34
            local here = t == (career and "CAREER" or "DOCTRINE")
            if here then
                UI.fade(tx, 76, w, -76, UI.red, 151)
                UI.rect(tx, 73, w, 4, UI.brass)
            end
            if t == "DOCTRINE" and left() > 0 then UI.star(tx + w - 9, 22, 8, UI.brass) end
            TABS[t] = { tx, 0, w, 76 }
            text(t, tx, 25, w, font(20), here and white or UI.muted, "center")
            tx = tx + w
        end
        local name = W.UNIT[map.unit.id].name
        text(name, 868, 7, 250, font(19), white)
        G.warPages.frontBar({ gsWar = { day = war.day, front = 40 }, gainz = 40, dayz = 40 }, 868, 56, 374)

        -- whose, and the points
        local x, y, w, h = unpack(SIDE)
        UI.panel(x, y, w, h, steel)
        UI.fade(x + 2, y + 2, w - 4, 160, wine, 150)
        g.setColor(1, 1, 1, 1)
        local p = portrait(map.unit.id)
        g.setScissor(x + 30, y + 7, w - 60, 126)
        Chrome.sprite(p, x + (w - p:getWidth() * 2) / 2, y + 7, 2)
        g.setScissor()
        if PLAY then UI.button(BEFORE[1], BEFORE[2], BEFORE[3], BEFORE[4], "<") UI.button(AFTER[1], AFTER[2], AFTER[3], AFTER[4], ">") end
        text(name, x, y + 134, w, font(font(23):getWidth(name) > w - 12 and 20 or 23), white, "center")
        text(map.unit.line, x + 6, y + 162, w - 12, font(12, true), UI.cream, "center")
        UI.line(x + 16, y + 194, x + w - 16, y + 194, rule)
        text(left(), x, y + 196, w, font(44), left() > 0 and UI.brass or dim, "center")
        text(left() == 1 and "POINT TO SPEND" or "POINTS TO SPEND", x, y + 248, w, font(17), UI.brass, "center")
        UI.rect(x + 16, y + 278, w - 32, 9, ink)
        UI.rect(x + 16, y + 278, (w - 32) * war.earned / M.CAP, 9, { 120, 92, 46 })
        UI.rect(x + 16, y + 278, (w - 32) * war.spent / M.CAP, 9, UI.brass)
        text(war.spent .. " spent. A war gives you " .. M.CAP .. " at most, the map costs " .. map.total .. ".", x + 12, y + 291, w - 24, font(12, true), UI.muted, "center")
        UI.line(x + 16, y + 340, x + w - 16, y + 340, rule)
        if career then -- (what a mission takes off the numbers)
            text("TAKEN OFF BY", x, y + 343, w, font(15), UI.brass, "center")
            for i, l in ipairs({ "EASY", "NORMAL", "HARD", "VERY HARD", "A LOST MISSION" }) do
                text(l, x + 18, y + 345 + i * 17, 120, font(14), i == 5 and UI.muted or UI.cream)
                text(M.PAY[i] or M.LOST, x + w - 48, y + 345 + i * 17, 30, font(14), i == 5 and UI.muted or white, "right")
            end
        else
            UI.color(UI.brass) g.circle("line", x + 26, y + 356, 8, 24)
            text("ALWAYS ON", x + 44, y + 347, 130, font(14), UI.cream)
            UI.color(UI.brass) g.rectangle("line", x + 18, y + 371, 16, 16, 3)
            text("ACTION TO PRESS", x + 44, y + 370, 130, font(14), UI.cream)
            UI.color(UI.brass) g.circle("line", x + 26, y + 402, 5, 24) g.circle("line", x + 26, y + 402, 9, 24)
            text("LAST STEP, 1 OF 2", x + 44, y + 393, 130, font(14), UI.cream)
            two(x + 26, y + 425, 1.3, blue)
            text("HELPS THE TEAM", x + 44, y + 416, 130, font(14), blue)

            -- where you are looking
            x, y, w, h = unpack(MINI)
            UI.panel(x, y, w, h, steel)
            local k = (h - 14) / 2100
            local ox, oy = x + w / 2, y + h / 2
            g.setScissor(x + 2, y + 2, w - 4, h - 4)
            for _, n in ipairs(map.nodes) do
                UI.color(war.has[n] and UI.brass or stateOf(n) == "open" and UI.cream or { 104, 106, 96 })
                g.circle("fill", ox + n.x * k, oy + n.y * k, war.has[n] and 2.6 or 1.8, 12)
            end
            UI.color(white)
            g.rectangle("line", ox + (S.x - VX / S.zoom) * k, oy + (S.y - 320 / S.zoom) * k, 1280 / S.zoom * k, 640 / S.zoom * k)
            g.setScissor()
        end

        -- the picked step
        local n = not career and S.pick
        if n then
            local state = stateOf(n)
            x, y, w, h = unpack(CARD)
            UI.panel(x, y, w, h, steel)
            UI.fade(x + 2, y + 2, w - 4, 130, wine, 150)
            icon(n.icon, x + w / 2, y + 48, 68, 1)
            local f = font(27):getWidth(n.name) > w - 16 and (font(22):getWidth(n.name) > w - 16 and 18 or 22) or 27
            text(n.name, x, y + 88 + (27 - f) / 2, w, font(f), white, "center")
            text(n == map.root and "TRAIT, FROM THE FIRST DAY" or (n.kind == "act" and "ACTION, " .. often(n) or "ALWAYS ON") .. (n.last and ", LAST STEP" or ""), x, y + 124, w, font(15), UI.brass, "center")
            UI.line(x + 16, y + 148, x + w - 16, y + 148, rule)
            text(n.does, x + 16, y + 158, w - 32, font(16, true), white)
            local fy = y + 264
            if n.team then
                two(x + 28, fy + 9, 1.4, blue)
                text("Helps your teammates' men too.", x + 46, fy, w - 60, font(13, true), blue)
                fy = fy + 22
            end
            if n.other then text("Learn it, and " .. n.other.name .. " is closed for this war.", x + 16, fy, w - 32, font(13, true), UI.muted) end
            UI.line(x + 16, y + 326, x + w - 16, y + 326, rule)
            if n ~= map.root then
                text("COSTS", x + 18, y + 333, 100, font(17), UI.muted)
                text(n.cost .. (n.cost == 1 and " POINT" or " POINTS"), x + 90, y + 333, w - 108, font(17), n.cost > left() and state ~= "on" and UI.rust or white, "right")
                local words = state == "on" and "LEARNED" or state == "shut" and "YOU TOOK THE OTHER" or state == "far" and "NOT REACHED YET" or n.cost > left() and "NOT ENOUGH POINTS" or "LEARN IT"
                local can = words == "LEARN IT"
                UI.button(LEARN[1], LEARN[2], LEARN[3], LEARN[4], words, can and "red" or nil, not can)
            end
        end
        if PLAY then
            UI.rect(560, 668, 720, 52, ink, 200)
            text("YOU WON:", 564, 684, 80, font(16), UI.muted, "center")
            for i, b in ipairs(PRETEND) do UI.button(b[1], b[2], b[3], b[4], i == 5 and "YOU LOST" or LEVELS[i] .. "  +" .. M.PAY[i], i == 5 and "red" or nil) end
        end
        if not PLAY or career then
            local words = career and "Click an ability to use it." or "Drag the map, turn the wheel to come closer. Click a step."
            UI.rect(254, 677, font(15, true):getWidth(words) + 20, 31, ink, 190)
            text(words, 264, 683, 700, font(15, true), UI.cream)
        end
        Chrome.back("BACK TO MISSIONS")
    end

    -- ------------------------------------------------------------ the mouse
    local hold
    local function press(mx, my)
        hold = nil
        if PLAY and on(BEFORE, mx, my) then show(S.i - 1)
        elseif PLAY and on(AFTER, mx, my) then show(S.i + 1)
        elseif TABS.CAREER and on(TABS.CAREER, mx, my) then S.page = "career"
        elseif TABS.DOCTRINE and on(TABS.DOCTRINE, mx, my) then S.page = nil
        elseif S.page == "career" then
            for i, id in ipairs(abilities()) do if on({ cell(i) }, mx, my) then call(id) end end
            if PLAY then for i, b in ipairs(PRETEND) do if on(b, mx, my) then if i == 5 then lose() else win(i) end end end end
        elseif S.pick and on(LEARN, mx, my) then learn(S.pick)
        elseif on(MINI, mx, my) then
            local k = (MINI[4] - 14) / 2100
            S.x, S.y = (mx - MINI[1] - MINI[3] / 2) / k, (my - MINI[2] - MINI[4] / 2) / k
            clampView()
        elseif not overPanel(mx, my) then
            hold = { mx, my, S.x, S.y }
        elseif PLAY then
            for i, b in ipairs(PRETEND) do if on(b, mx, my) then if i == 5 then lose() else win(i) end end end
        end
    end
    local function drag(mx, my)
        if not hold then return end
        if math.abs(mx - hold[1]) + math.abs(my - hold[2]) > 5 then hold.moved = true end
        if hold.moved then
            S.x, S.y = hold[3] - (mx - hold[1]) / S.zoom, hold[4] - (my - hold[2]) / S.zoom
            clampView()
        end
    end
    local function release(mx, my)
        if hold and not hold.moved then S.pick = nodeAt(mx, my) end
        hold = nil
    end
    local function wheel(turn, mx, my) -- (what is under the mouse stays there)
        if S.page == "career" then return end
        local wx, wy = S.x + (mx - VX) / S.zoom, S.y + (my - VY) / S.zoom
        S.zoom = S.zoom * (turn > 0 and 1.12 or 1 / 1.12)
        clampView()
        S.x, S.y = wx - (mx - VX) / S.zoom, wy - (my - VY) / S.zoom
        clampView()
    end

    Campaign.buttons = function() end
    Campaign.draw = draw
    show(9)
    menuPage = 6
    T.frames(10)

    if PLAY and os.getenv("PLAY_PICTURE") then -- (how it looks with its own buttons)
        call(33) lose()
        T.shot("play-map")
        S.page = "career"
        T.shot("play-career")
        os.exit(0)
    end
    if PLAY then
        for k, f in pairs(GS_REAL_MOUSE) do love.mouse[k] = f end
        love.window.setTitle("Mock-up: the doctrine map (Esc closes it, R starts this war again)")
        love.mousepressed = function(x, y, b) if b == 1 then press(x, y) end end
        love.mousereleased = function(x, y, b) if b == 1 then release(x, y) end end
        love.mousemoved = function(x, y) drag(x, y) end
        love.wheelmoved = function(_, y) if y ~= 0 then wheel(y, love.mouse.getPosition()) end end
        love.keypressed = function(key)
            if key == "escape" then os.exit(0)
            elseif key == "r" then S.wars[S.i] = nil show(S.i)
            elseif key == "left" then show(S.i - 1)
            elseif key == "right" then show(S.i + 1) end
        end
        love.keyreleased = function() end
        while true do menuPage = 6 T.frames(1) end
    end

    -- ------------------------------------------------------------ the pictures, and the rules tried out
    -- in every picture the same way through the first branch, with 6 points left
    local function example()
        S.wars[S.i] = nil
        show(S.i)
        war.earned, war.day = 26, 15
        local first = map.branch[180]
        for _, n in ipairs({ map.byName["DRILL"], map.byName["GET UP!"], map.byName["SPARE MAGAZINES"], map.byName["RAPID FIRE"], first[1], first[2], first[4], first[3], first[6] }) do
            T.check(learn(n), map.unit.id .. ": the example learns " .. n.name)
        end
        return first
    end
    local names = {}
    for i, u in ipairs(M.UNITS) do
        show(i)
        io.write(("%s: %d steps, %d actions, %d points\n"):format(u.id, #map.nodes - 1, map.acts, map.total))
        T.check(map.acts >= 12 and map.acts <= 20, u.id .. ": " .. map.acts .. " actions")
        for _, n in ipairs(map.nodes) do
            T.check(font(16, true):getWidth(n.does) < 228 * 5.4, u.id .. ", " .. n.name .. ": its words fit the card")
            T.check(font(n.last and 18 or 15):getWidth(n.name) < 190, u.id .. ", " .. n.name .. ": its name fits")
            if n.kind == "act" then
                T.check(not n.uses or n.uses >= 1 and n.uses <= 3, u.id .. ", " .. n.name .. ": " .. tostring(n.uses) .. " times a mission")
                T.check(font(15):getWidth("ACTION, " .. often(n) .. (n.last and ", LAST STEP" or "")) < 250, u.id .. ", " .. n.name .. ": its first line fits")
                T.check(not n.does:find("Ready again") and not n.does:find("a mission"), u.id .. ", " .. n.name .. ": no clock left in its words")
            else T.check(not n.uses, u.id .. ", " .. n.name .. ": always on, so it has no uses") end
            if n.team then
                T.check(not names[n.does], u.id .. ": " .. n.name .. " helps the team like " .. tostring(names[n.does]))
                names[n.does] = u.id .. "'s " .. n.name
            end
            for _, m in ipairs(map.nodes) do T.check(m == n or (m.x - n.x) ^ 2 + (m.y - n.y) ^ 2 > 110 ^ 2, n.name .. " and " .. m.name .. " keep apart") end
        end
        local first = example()
        T.check(left() == 6, u.id .. ": 6 points left in the picture, not " .. left())
        S.pick, S.x, S.y, S.zoom = first[7], -620, 0, 1
        T.move(640, 700)
        T.shot(("map-unit-%d-%s"):format(i, u.id))
    end
    show(9)
    example()
    T.shot("map-1-opens-here")
    local before = S.x -- (a drag to the right by 270 px: the map goes with it)
    press(500, 640) drag(650, 640) drag(770, 640) release(770, 640)
    T.check(math.abs(before - S.x - 270 / S.zoom) < 0.01 and S.pick == nil, "dragging moves the map and picks nothing")
    example()
    S.x = -330
    local n = map.branch[180][5]
    local x, y = screen(n)
    press(x, y) release(x, y)
    T.check(S.pick == n, "a click picks the step under it")
    press(LEARN[1] + 20, LEARN[2] + 10) release(LEARN[1] + 20, LEARN[2] + 10)
    T.check(war.has[n] and left() == 3, "the button learns it and takes its 3 points")
    example()
    local ends = map.branch[180]
    T.check(learn(ends[7]) and stateOf(ends[8]) == "shut" and not learn(ends[8]), "one last step closes the other")
    war.earned = 39
    win(4)
    T.check(war.earned == M.CAP, "a war gives no more than " .. M.CAP)
    example()
    S.zoom = 0.5
    wheel(1, 300, 200) wheel(-1, 300, 200)
    T.check(math.abs(S.zoom - 0.5) < 0.01 and math.abs(S.x) < 0.01 and math.abs(S.y) < 0.01, "the wheel comes closer and goes back to the same place")
    S.x, S.y, S.zoom = 0, 0, 0.29
    T.shot("map-3-all-of-it")
    for _, m in ipairs(map.nodes) do
        local nx, ny = screen(m)
        T.check(nx > 200 and nx < 1270 and ny > 84 and ny < 716, "all the way out you see " .. m.name)
    end

    -- the command abilities: their numbers, tried out and in a picture
    for id = 1, 35 do T.check(M.WAIT[id] and word(id, "skillText_") and word(id, "playerSkillText_") and word(id, "playerSkillIcon"), "ability " .. id .. " has a number, words and a picture") end
    for step, less in pairs(M.LOWER) do
        local found
        for _, m in ipairs(maps) do found = found or m.byName[step] end
        T.check(found and found.does:find(less.by .. " lower"), step .. " says how much lower")
    end
    show(9)
    T.frames(2)
    press(TABS.CAREER[1] + 20, 40) release(TABS.CAREER[1] + 20, 40)
    T.check(S.page == "career", "the CAREER tab opens the command abilities")
    for i, id in ipairs(abilities()) do if id == 5 then local x, y = cell(i) press(x + 20, y + 20) release(x + 20, y + 20) end end
    T.check(war.wait[5] == M.WAIT[5], "a click uses the mortars")
    press(TABS.DOCTRINE[1] + 20, 40) release(TABS.DOCTRINE[1] + 20, 40)
    T.check(S.page == nil, "and DOCTRINE goes back to the map")
    S.page = "career"
    T.check(call(33) and not call(33) and war.wait[33] == M.WAIT[33], "a Tiger used is gone")
    win(3) lose()
    T.check(war.wait[33] == M.WAIT[33] - 4, "a HARD win takes 3 off, a lost mission 1")
    for _ = 1, 4 do win(4) end
    T.check(war.wait[33] == 0 and call(33), "at 0 you have it again")
    war.has[map.byName["QUICK ORDERS"]] = true
    T.check(number(33) == M.WAIT[33] - 1 and number(8) == M.WAIT[8] - 1, "QUICK ORDERS makes every number 1 lower")
    S.page, S.wars[9] = nil, nil
    show(7)
    war.has[map.byName["QUICK ORDERS"]], war.has[map.byName["FULL TANKS"]] = true, true
    T.check(number(8) >= 1 and number(24) == M.WAIT[24] - 3 and number(18) == M.WAIT[18] - 1, "the Luftwaffe's planes 2 lower still, and never under 1")
    S.wars[7] = nil
    for _, p in ipairs({ { 1, "wehr", { 5, 7, 22, 33 }, 28 }, { 9, "ss", { 5, 22 }, 33 } }) do
        S.wars[p[1]] = nil
        show(p[1])
        if p[1] == 9 then example() end
        war.day, war.earned = 15, 26
        for _, id in ipairs(p[3]) do T.check(call(id), "used: " .. id) end
        win(2)
        war.earned = 26
        S.page = "career"
        for i, id in ipairs(abilities()) do
            local cx, cy = cell(i)
            T.check(cy + 70 < 668, p[2] .. ": ability " .. id .. " is on the page")
            if id == p[4] then T.move(cx + 150, cy + 50) end
        end
        T.shot("map-5-command-abilities-" .. p[2])
        T.move(640, 700)
        S.page = nil
    end
    show(9)
    example()

    -- in battle: the button over the command abilities, and what it opens
    local file = os.getenv("BATTLE_PICTURE") and io.open(os.getenv("BATTLE_PICTURE"), "rb")
    if file then
        local shot = g.newImage(love.filesystem.newFileData(file:read("*a"), "battle.png"))
        file:close()
        local command = { "panther", "mortar", "nebelSalvo", "jaeger", "stug" }
        for _, c in ipairs(command) do picture(c) end
        Campaign.draw = function()
            g.push("all")
            g.setColor(1, 1, 1, 1)
            g.draw(shot, 0, 0)
            for i, c in ipairs(command) do -- (as the game draws them: drawFiles.lua ~1373)
                icon(c, 1210 - i * 50, 690, 41, i == 2 and 0.35 or 1)
                UI.star(1210 - i * 50, 711, 8, ({ { 205, 127, 50 }, { 200, 200, 205 }, UI.brass, { 200, 200, 205 }, { 205, 127, 50 } })[i])
                if i == 2 then -- (used: what the missions still have to take off)
                    for _, o in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { 1, 1 } }) do text(4, 1085 + o[1], 672 + o[2], 50, font(27), ink, "center") end
                    text(4, 1085, 672, 50, font(27), white, "center")
                end
            end
            UI.rect(1104, 626, 160, 34, wine, 240)
            UI.frame(1104, 626, 160, 34, UI.brass)
            UI.star(1122, 643, 8, UI.brass)
            text("DOCTRINE", 1134, 632, 126, font(19), white, "center")
            local list = { { "GET UP!", 2 }, { "RAPID FIRE", 1 }, { "COVER ME", 3 }, { "THROUGH THE GAP", 0 }, { "BUNKER CRACKERS", 1 }, { "FLAMETHROWER", 1 } } -- (how often still)
            UI.panel(864, 386, 400, 232, steel)
            for i, a in ipairs(list) do
                local px, py = 876 + (i - 1) % 2 * 192, 398 + math.floor((i - 1) / 2) * 72
                local s, ready, hot = map.byName[a[1]], a[2] > 0, i == 5
                T.check(s.uses and a[2] <= s.uses, "the battle picture: " .. a[1] .. " has " .. a[2] .. " of " .. tostring(s.uses))
                UI.panel(px, py, 184, 64, hot and { 60, 24, 20, 250 } or { 34, 36, 33, 250 }, hot and white or ready and UI.brass or rule)
                icon(s.icon, px + 32, py + 32, 46, ready and 1 or 0.35)
                text(s.name, px + 62, py + 9, 120, font(font(17):getWidth(s.name) > 116 and 14 or 17), ready and white or dim)
                dots(px + 69, py + 44, s.uses, a[2])
            end
            UI.rect(700, 350, 564, 28, ink, 170)
            text(map.byName["BUNKER CRACKERS"].does, 640, 354, 612, font(15, true), white, "right")
            g.pop()
        end
        T.shot("map-4-in-battle")
    end
    menuPage = 1
    T.check(#missing == 0, "a picture for every step: " .. table.concat(missing, ", "))
end
