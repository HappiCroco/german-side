-- =========================================================
-- germanSide: the doctrine's page and its button in battle, as agreed with the owner from pictures
-- (tools/campaignTreePreview, 2026-12-26: "make it into a map, so you're able to drag"); in battle its actions are the second page of
-- the command abilities. script_doctrine.lua knows the rules, this draws them.
-- The page is a view of the campaign page (script_warPages.lua, view "doctrine"): one button over the whole map, and what is
-- under the mouse says what a click means. Dragging is watched while it is drawn: the game has no mouse-moved of its own.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, P, Doc, M = G.war, G.warPages, G.doctrine, G.DOCTRINE
local Page = {}
P.doctrine = Page

local UI = require("includes/trenchUI")
local Chrome = require("includes/menuChrome")
local g = love.graphics
local font, text = UI.font, UI.text
local steel, white, rule = { 26, 28, 27, 252 }, { 247, 245, 238 }, { 65, 67, 60 }
local wine, dim, ink = { 99, 23, 20 }, { 128, 129, 117 }, { 9, 10, 9 }
local blue = { 126, 178, 226 }
-- Whose a step is shows in its colours (owner, 2026-12-26: "different icons for what is tied to the unit and what is generic", "everything is
-- way too faded out"): everybody's green, the unit's own red and gold, both quiet ("tone it down a little bit", the same evening, about a first
-- version in strong colours, with ticks and glows). Learned: a white outline, that is all. fill and edge: learned, can be learned, not yet
local EVERYBODY = { on = { 62, 80, 56 }, open = { 44, 56, 42 }, far = { 32, 38, 31 }, rim = { 144, 164, 122 }, dull = { 98, 110, 88 }, words = { 170, 186, 146 } }
local OWN = { on = { 104, 38, 32 }, open = { 68, 36, 30 }, far = { 44, 30, 27 }, rim = { 206, 168, 102 }, dull = { 132, 108, 82 }, words = { 226, 188, 122 } }
Page.EVERYBODY, Page.OWN = EVERYBODY, OWN

-- ---------------------------------------------------------------- pictures
G.addIconDrawing("mockFlag", function() -- a white flag
    g.setColor(0, 0, 0, 1) g.setLineWidth(4) g.line(13, 32, 13, 7)
    g.setColor(0.55, 0.4, 0.22, 1) g.setLineWidth(2) g.line(13, 31, 13, 8)
    local cloth = { 14, 9, 22, 11, 31, 9, 29, 15, 31, 22, 22, 24, 14, 21 }
    g.setColor(1, 1, 1, 1)
    for _, t in ipairs(love.math.triangulate(cloth)) do g.polygon("fill", t) end
    g.setColor(0, 0, 0, 1) g.setLineWidth(1.5) g.polygon("line", cloth)
end)

local icons = {}
Page.missing = {} -- (for the tests)
local function picture(spec)
    if icons[spec] ~= nil then return icons[spec] end
    local ok, img = pcall(function()
        local name, zoom = spec:match("^([^:]+):?([%d.]*)$")
        if name:sub(1, 1) == "@" then
            local file = name:sub(2)
            name = "gsDoc_" .. file
            _G[name] = rawget(_G, name) or g.newImage("sprites/" .. file .. ".png")
        end
        if rawget(_G, name) and (name:find("Icon") or name:find("^perk_") or name:find("^spec_") or name:find("_skill_%d$") or name == "tobrukBuild") then return _G[name] end -- (round already)
        return G.icon(name) or G.pictureIcon(name, tonumber(zoom))
    end)
    icons[spec] = ok and img or false
    if not icons[spec] then Page.missing[#Page.missing + 1] = spec end
    return icons[spec]
end
local function icon(spec, cx, cy, size, a)
    local img = picture(spec)
    if not img then return end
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
        UI.color(ink)
        g.circle("fill", x + o[1] * s, y + (o[2] - 3.4) * s, 3.4 * s * o[3], 16)
        g.arc("fill", x + o[1] * s, y + (o[2] + 5.4) * s, 5.7 * s * o[3], math.pi, 2 * math.pi, 16)
        UI.color(c, 255 * (o[3] == 1 and 1 or 0.7))
        g.circle("fill", x + o[1] * s, y + (o[2] - 3.4) * s, 2.5 * s * o[3], 16)
        g.arc("fill", x + o[1] * s, y + (o[2] + 5) * s, 4.6 * s * o[3], math.pi, 2 * math.pi, 16)
    end
end
local function often(n)
    local uses = Doc.uses(n)
    return not uses and "ANY TIME" or uses == 1 and "ONCE A MISSION" or uses == 2 and "TWICE A MISSION" or uses .. " TIMES A MISSION"
end

-- ---------------------------------------------------------------- where you look
local HOME = { x = 0, y = 36, zoom = 0.66 } -- (the middle, with every name to be read)
local view = { x = HOME.x, y = HOME.y, zoom = HOME.zoom, pick = nil, unit = nil }
Page.view = view
local VX, VY = 640, 400 -- the map's middle on the screen
local CARD, LEARN = { 1004, 96, 260, 420 }, { 1020, 458, 228, 44 }
local SIDE, MINI = { 16, 92, 178, 476 }, { 16, 574, 178, 92 }
local RESET = { 532, 673, 220, 39 } -- (beside the war's switcher; a second click within 4 seconds does it)

function Page.open()
    local map = Doc.mapOf(player)
    if view.unit ~= map.unit.id then view.x, view.y, view.zoom, view.pick, view.unit = HOME.x, HOME.y, HOME.zoom, nil, map.unit.id end
    for _, n in ipairs(map.nodes) do picture(n.icon) end -- (made now: a picture first made inside the map's frame comes out empty)
    P.portrait(map.unit.id)
end

local function screen(n) return VX + (n.x - view.x) * view.zoom, VY + (n.y - view.y) * view.zoom end
local function radius(n) -- (from further away they shrink less than the map, until all of it is on the screen)
    local z = view.zoom
    return (n.kind == "trait" and 36 or n.last and 31 or 25) * (z >= 0.5 and math.max(0.72, z) or math.max(0.42, z * 1.44))
end
local function rim() return math.max(0.4, math.min(1, view.zoom * 1.5)) end -- (what is round a step shrinks with it: borders of one size made them lie on each other)
local function clampView()
    local box = Doc.mapOf(player).box -- (as far as its roads go: script_doctrine.lua)
    view.zoom = math.max(math.min(0.19, 264 / box[4]), math.min(1.5, view.zoom)) -- (all of it on the screen, however wide the ring)
    view.x, view.y = math.max(box[1], math.min(box[3], view.x)), math.max(box[2], math.min(box[4], view.y))
end
-- the small map: where a place of the big one is on it
local function small(map)
    local box = map.box
    local k = math.min((MINI[3] - 10) / (box[3] - box[1]), (MINI[4] - 10) / (box[4] - box[2]))
    return MINI[1] + MINI[3] / 2 - (box[1] + box[3]) / 2 * k, MINI[2] + MINI[4] / 2 - (box[2] + box[4]) / 2 * k, k
end
local function on(b, mx, my) return mx >= b[1] and mx < b[1] + b[3] and my >= b[2] and my < b[2] + b[4] end
local function overPanel(mx, my)
    return my < 82 or my > 668 and mx < (Page.coop and Page.coop() and 254 or 530) or on(SIDE, mx, my) or on(MINI, mx, my) or on(RESET, mx, my) and Doc.learnedAny() or view.pick and on(CARD, mx, my)
end
local function nodeAt(mx, my)
    for _, n in ipairs(Doc.mapOf(player).nodes) do
        local x, y = screen(n)
        if (x - mx) ^ 2 + (y - my) ^ 2 < (radius(n) + 5) ^ 2 then return n end
    end
end

-- something to spend points on
function Page.waits()
    local left = Doc.points()
    if left <= 0 then return false end
    for _, n in ipairs(Doc.mapOf(player).nodes) do if n.built and n.cost <= left and Doc.state(n) == "open" then return true end end
    return false
end

-- ---------------------------------------------------------------- the mouse
local hold = nil
local function drag() -- (every frame the page is drawn)
    local mx, my = love.mouse.getPosition()
    if not love.mouse.isDown(1) then
        if hold then hold.up = true end -- (kept until the next press: the click comes after it)
        return
    end
    if not hold or hold.up then hold = { mx, my, view.x, view.y, off = overPanel(mx, my) } end
    if hold.off then return end
    if math.abs(mx - hold[1]) + math.abs(my - hold[2]) > 8 then hold.moved = true end
    if hold.moved then
        view.x, view.y = hold[3] - (mx - hold[1]) / view.zoom, hold[4] - (my - hold[2]) / view.zoom
        clampView()
    end
end

function Page.wheel(turn, mx, my) -- (what is under the mouse stays there)
    local wx, wy = view.x + (mx - VX) / view.zoom, view.y + (my - VY) / view.zoom
    view.zoom = view.zoom * (turn > 0 and 1.12 or 1 / 1.12)
    clampView()
    view.x, view.y = wx - (mx - VX) / view.zoom, wy - (my - VY) / view.zoom
    clampView()
end
-- (Page.coop: a function of the co-op's, true while its DOCTRINE tab shows)
local function shown() return type(player) == "table" and player.gameState ~= 0 and (menuPage == 6 and P.view == "doctrine" and W.on() or Page.coop ~= nil and Page.coop() == true) end
Page.shown = shown

local vanillaWheel = love.wheelmoved
function love.wheelmoved(dx, dy, ...)
    if shown() then
        if (tonumber(dy) or 0) ~= 0 then Page.wheel(dy, love.mouse.getPosition()) end
        return
    end
    if vanillaWheel then return vanillaWheel(dx, dy, ...) end
end

function Page.buttons(register)
    register(38, 673, 208, 39, "menu_back")
    register(0, 82, 1280, 586, "gsDoctrine_map")
    local from = Page.coop and Page.coop() and 254 or 530 -- (the war's switcher stands beside the button back)
    register(from, 668, 1280 - from, 52, "gsDoctrine_map")
end

function Page.click(mx, my)
    if hold and hold.moved then hold = nil return end
    local n = view.pick
    if on(RESET, mx, my) and Doc.learnedAny() then
        if Doc.stays() then return false end
        if not (view.sure and love.timer.getTime() - view.sure < 4) then view.sure = love.timer.getTime() return true end
        view.sure, view.pick, view.why = nil, nil, nil
        return (Doc.reset())
    end
    view.sure = nil
    if n and on(LEARN, mx, my) then
        local ok, why
        if Doc.state(n) == "on" then ok, why = Doc.giveBack(n.name) else ok, why = Doc.learn(n.name) end
        view.why = not ok and why or nil
        return ok
    end
    if on(MINI, mx, my) then
        local ox, oy, k = small(Doc.mapOf(player))
        view.x, view.y = (mx - ox) / k, (my - oy) / k
        clampView()
    elseif not overPanel(mx, my) then
        view.pick, view.why = nodeAt(mx, my), nil
    end
end

-- ---------------------------------------------------------------- drawing it
local paper, sheet, pw, ph
local function ground()
    if paper == nil then
        local ok, img = pcall(g.newImage, "ui/menuMap.png")
        paper = ok and img or false
        if paper then
            paper:setWrap("mirroredrepeat", "mirroredrepeat")
            pw, ph = paper:getDimensions()
            sheet = g.newQuad(0, 0, pw * 5, ph * 5, pw, ph)
        end
    end
    if not paper then return end
    g.setColor(0.62, 0.61, 0.54, 1) -- (dark enough that the steps stand out from it)
    local z = view.zoom * 2.4 -- (so big that it hardly repeats)
    g.draw(paper, sheet, VX - view.x * view.zoom, VY - view.y * view.zoom, 0, z, z, pw * 2.5, ph * 2.5)
end

local function link(a, b, state)
    local line = Doc.road(a, b)
    for i = 1, #line, 2 do line[i], line[i + 1] = VX + (line[i] - view.x) * view.zoom, VY + (line[i + 1] - view.y) * view.zoom end
    local z = math.max(0.45, view.zoom)
    g.setLineJoin("bevel")
    if state == "on" then
        g.setLineWidth(5 * z) UI.color(ink, 170) g.line(line)
        g.setLineWidth(3 * z) UI.color({ 236, 232, 216 }) g.line(line)
    else
        g.setLineWidth(4 * z) UI.color(ink, 150) g.line(line)
        g.setLineWidth((state == "open" and 2.8 or 2.2) * z)
        UI.color(state == "open" and { 196, 158, 92 } or { 132, 132, 116 })
        g.line(line)
    end
    g.setLineWidth(1)
end

-- everybody's green circle and the unit's own red ring round it (Doc.CIRCLE, map.outer). ox, oy: the middle; z: how big
local function circles(map, ox, oy, z, ring, circle)
    local inner, outer = Doc.CIRCLE * z, map.outer * z
    UI.color(ring[1], ring[2])
    g.setLineWidth(outer - inner)
    g.circle("line", ox, oy, (outer + inner) / 2, 200)
    UI.color(circle[1], circle[2])
    g.circle("fill", ox, oy, Doc.CIRCLE * z, 160)
    g.setLineWidth(1)
end

-- part 1 its disc, 2 its name, 3 its price: all the names come after all the discs, so that no neighbour cuts one off
local function drawNode(map, n, left, hover, part)
    local x, y = screen(n)
    if x < -90 or x > 1370 or y < 0 or y > 810 then return end
    local r, state, picked = radius(n), Doc.state(n), n == view.pick
    if not n.built and state == "open" then state = "far" end
    local lit, open, hue = state == "on", state == "open", n.own and OWN or EVERYBODY
    if part ~= 1 and view.zoom < 0.52 and not (picked or hover) then return end
    if part == 2 then
        local big = n.last or n == map.root
        local less = (picked or hover or view.zoom >= 0.75) and 0 or n == map.root and 5 or view.zoom >= 0.65 and 2 or 3 -- (smaller from further away: they stand closer)
        local f = font((big and 19 or 17) - less)
        local colour = picked and UI.brass or (hover or lit) and white or open and UI.cream or { 188, 187, 168 }
        local ty = y + r + (n.kind == "act" and 9 or big and 17 or 11)
        local wide = f:getWidth(n.name) -- (on a dark strip: the map under it has lines everywhere)
        UI.color(ink, 205) g.rectangle("fill", x - wide / 2 - 6, ty - 1, wide + 12, f:getHeight() + 2, 4)
        text(n.name, x - 120, ty, 240, f, colour, "center")
        return
    elseif part == 3 then
        if n == map.root or lit then return end
        local cx, cy, can = x + r * 0.9, y - r * 0.9, open and n.cost <= left -- (on its shoulder)
        UI.color(ink) g.circle("fill", cx, cy, 12, 24)
        UI.color(can and UI.brass or { 110, 110, 98 }) g.circle("line", cx, cy, 11, 24)
        text(n.cost, cx - 12, cy - 9, 25, font(15), can and UI.brass or { 200, 198, 180 }, "center")
        return
    end
    if picked then glow(x, y, r * 2.2, UI.brass, 0.5) end
    local edge = picked and UI.brass or (lit or hover) and white or open and hue.rim or hue.dull
    local fill = n == map.root and { 92, 70, 34 } or lit and hue.on or open and hue.open or hue.far
    local e = rim()
    g.setLineWidth(math.max(1, ((picked or hover or lit) and 3 or 2) * e))
    if n.kind == "act" then
        local a, b = r + 2 * e, r + 5 * e
        UI.color(ink) g.rectangle("fill", x - b, y - b, b * 2, b * 2 + 2 * e, 9 * e)
        UI.color(fill) g.rectangle("fill", x - a, y - a, a * 2, a * 2, 7 * e)
        UI.color(edge) g.rectangle("line", x - a, y - a, a * 2, a * 2, 7 * e)
    else
        UI.color(ink) g.circle("fill", x, y + e, r + 7 * e, 48)
        UI.color(fill) g.circle("fill", x, y, r + 3 * e, 48)
        UI.color(edge) g.circle("line", x, y, r + 3 * e, 48)
    end
    if (n.last or n == map.root) and view.zoom < 0.42 then
        g.setLineWidth(1)
        g.circle("line", x, y, r + 7 * e, 48)
    elseif n.last or n == map.root then
        g.setLineWidth(1.5)
        g.circle("line", x, y, r + 9, 48)
        for k = 0, 7 do
            local a = k * math.pi / 4 + math.pi / 8
            g.line(x + math.cos(a) * (r + 9), y + math.sin(a) * (r + 9), x + math.cos(a) * (r + 15), y + math.sin(a) * (r + 15))
        end
    end
    g.setLineWidth(1)
    icon(n.icon, x, y, r * 2 - 4, (lit or picked or hover or open) and 1 or 0.86)
    if n.team and (view.zoom >= 0.42 or picked or hover) then two(x - r * 0.95, y - r * 0.86, math.max(0.75, view.zoom) * 1.25, lit and { 190, 224, 255 } or blue) end
end

local function words(s, x, y, size, c) -- (over the ground, dark round the edges)
    for _, o in ipairs({ { -2, 0 }, { 2, 0 }, { 0, -2 }, { 0, 2 }, { 2, 2 }, { -2, 2 } }) do text(s, x - 400 + o[1], y + o[2], 800, font(size), ink, "center") end
    text(s, x - 400, y, 800, font(size), c, "center")
end

local function drawGround(map, left, over)
    g.push("all")
    g.setLineStyle("smooth")
    g.setScissor(0, 80, 1280, 640)
    UI.rect(0, 80, 1280, 640, { 16, 18, 15 })
    ground()
    local cx, cy, z = VX - view.x * view.zoom, VY - view.y * view.zoom, view.zoom
    circles(map, cx, cy, z, { { 92, 32, 25 }, 112 }, { { 40, 48, 37 }, 216 })
    g.setLineWidth(2)
    UI.color(OWN.dull, 170) g.circle("line", cx, cy, map.outer * z, 200)
    UI.color(EVERYBODY.rim, 170) g.circle("line", cx, cy, Doc.CIRCLE * z, 160)
    g.setLineWidth(1)
    local function write(x, y, least, fn) g.push() g.translate(cx + x * z, cy + y * z) g.scale(math.max(least, z)) fn() g.pop() end
    if z > 0.7 then for _, gr in ipairs(map.groups) do write(gr[2], gr[3], 0, function() text(gr[1], -100, -11, 200, font(19), EVERYBODY.words, "center") end) end end
    -- (no words on the circle itself: "I would get rid of the word every unit on the green circle", the owner; the list at the left still says it)
    local built, name = M.BUILT[map.unit.id], W.unitOf().name
    local far = z < 0.42 -- (all of it on the screen: the small words would be too small)
    for _, b in ipairs(map.regions) do
        write(far and b[4] or b[2], far and b[5] or b[3], 0.44, function()
            if not far then words(name .. " ONLY", 0, -58, 24, { 236, 226, 200 }) end
            words(b[1], 0, -32, 46, OWN.words)
            if not built then words("NOT BUILT YET", 0, 24, far and 34 or 27, UI.rust) end
        end)
    end
    for _, pass in ipairs({ "far", "open", "on" }) do
        for _, n in ipairs(map.nodes) do
            local mine = Doc.state(n)
            for _, f in ipairs(n.from) do
                local has = Doc.state(f) == "on"
                local state = mine == "on" and has and "on" or n.built and mine ~= "on" and has and mine ~= "shut" and "open" or "far"
                if state == pass then link(f, n, state) end
            end
        end
    end
    for _, two_ in ipairs(map.pairs) do -- (one or the other)
        local x1, y1 = screen(two_[1])
        local x2, y2 = screen(two_[2])
        local x, y = (x1 + x2) / 2, (y1 + y2) / 2
        if z >= 0.42 then
            UI.color(ink, 220) g.circle("fill", x, y, 17 * z + 2, 32)
            UI.color(UI.rust) g.circle("line", x, y, 17 * z + 2, 32)
            text("OR", x - 30, y - 9, 60, font(15), UI.rust, "center")
        end
    end
    for part = 1, 3 do for _, n in ipairs(map.nodes) do if n ~= view.pick and n ~= over then drawNode(map, n, left, false, part) end end end
    if view.pick and view.pick ~= over then for part = 1, 3 do drawNode(map, view.pick, left, false, part) end end
    if over then for part = 1, 3 do drawNode(map, over, left, true, part) end end
    UI.fade(0, 80, 1280, 24, ink, 150)
    UI.fade(0, 720, 1280, -30, ink, 150)
    g.setScissor()
    g.pop()
end

-- whose, and the points
local function drawSide(map, left, spent, earned, most)
    local x, y, w, h = unpack(SIDE)
    local name = W.unitOf().name
    UI.panel(x, y, w, h, steel)
    UI.fade(x + 2, y + 2, w - 4, 160, wine, 150)
    g.setColor(1, 1, 1, 1)
    local p = P.portrait(map.unit.id)
    if p then
        g.setScissor(x + 30, y + 7, w - 60, 126)
        Chrome.sprite(p, x + (w - p:getWidth() * 2) / 2, y + 7, 2)
        g.setScissor()
    end
    text(name, x, y + 134, w, font(font(23):getWidth(name) > w - 12 and 20 or 23), white, "center")
    text(map.unit.line, x + 6, y + 162, w - 12, font(12, true), UI.cream, "center")
    UI.line(x + 16, y + 194, x + w - 16, y + 194, rule)
    text(left, x, y + 196, w, font(44), left > 0 and UI.brass or dim, "center")
    text(left == 1 and "POINT TO SPEND" or "POINTS TO SPEND", x, y + 248, w, font(17), UI.brass, "center")
    UI.rect(x + 16, y + 278, w - 32, 9, ink)
    UI.rect(x + 16, y + 278, (w - 32) * math.min(1, earned / most), 9, { 120, 92, 46 })
    UI.rect(x + 16, y + 278, (w - 32) * math.min(1, spent / most), 9, UI.brass)
    local more = Doc.answer(player)
    text(spent .. " spent, " .. most .. " at most", x + 8, y + 292, w - 16, font(12, true), UI.muted, "center")
    text(more > 0 and "+" .. more .. (more == 1 and " American" or " Americans") .. " a mission" or "Hard missions pay more", x + 8, y + 305, w - 16, font(12, true),
        more > 0 and UI.rust or UI.muted, "center")
    text(most < Doc.whole(map) and "Days and rank raise the most" or "That is the whole map", x + 4, y + 318, w - 8, font(11, true), UI.muted, "center")
    UI.line(x + 16, y + 334, x + w - 16, y + 334, rule)
    local function row(i, words, c) text(words, x + 44, y + 317 + i * 22, 130, font(14), c or UI.cream) return x + 26, y + 326 + i * 22 end
    local rx, ry = row(1, "ONLY YOUR UNIT", OWN.words)
    UI.color(OWN.on) g.circle("fill", rx, ry, 8, 24) UI.color(OWN.rim) g.circle("line", rx, ry, 8, 24)
    rx, ry = row(2, "EVERY UNIT", EVERYBODY.words)
    UI.color(EVERYBODY.on) g.circle("fill", rx, ry, 8, 24) UI.color(EVERYBODY.rim) g.circle("line", rx, ry, 8, 24)
    UI.color(UI.cream)
    g.circle("line", rx, ry + 22, 8, 24) g.rectangle("line", rx - 8, ry + 36, 16, 16, 3) g.circle("line", rx, ry + 66, 5, 24) g.circle("line", rx, ry + 66, 9, 24)
    row(3, "ALWAYS ON")
    row(4, "ACTION TO PRESS")
    row(5, "LAST STEP, 1 OF 2")
    rx, ry = row(6, "HELPS THE TEAM", blue)
    two(rx, ry, 1.3, blue)
end

local function drawMini(map)
    local x, y, w, h = unpack(MINI)
    UI.panel(x, y, w, h, steel)
    local ox, oy, k = small(map)
    g.setScissor(x + 2, y + 2, w - 4, h - 4)
    circles(map, ox, oy, k, { OWN.open, 255 }, { EVERYBODY.open, 255 })
    for _, n in ipairs(map.nodes) do
        local state = Doc.state(n)
        local hue = n.own and OWN or EVERYBODY
        UI.color(state == "on" and white or n.built and state == "open" and hue.words or hue.dull)
        g.circle("fill", ox + n.x * k, oy + n.y * k, state == "on" and 2 or 1.2, 12)
    end
    UI.color(white)
    g.rectangle("line", ox + (view.x - VX / view.zoom) * k, oy + (view.y - 320 / view.zoom) * k, 1280 / view.zoom * k, 640 / view.zoom * k)
    g.setScissor()
end

local function drawCard(map, left)
    local n = view.pick
    local state = Doc.state(n)
    local x, y, w, h = unpack(CARD)
    UI.panel(x, y, w, h, steel)
    UI.fade(x + 2, y + 2, w - 4, 130, n.own and wine or EVERYBODY.open, 190)
    icon(n.icon, x + w / 2, y + 48, 68, 1)
    local f = font(27):getWidth(n.name) > w - 16 and (font(22):getWidth(n.name) > w - 16 and 18 or 22) or 27
    text(n.name, x, y + 88 + (27 - f) / 2, w, font(f), white, "center")
    text(n == map.root and "TRAIT, FROM THE FIRST DAY" or (n.kind == "act" and "ACTION, " .. often(n) or "ALWAYS ON") .. (n.last and ", LAST STEP" or ""), x, y + 124, w, font(15), UI.brass, "center")
    UI.line(x + 16, y + 148, x + w - 16, y + 148, rule)
    text(n.does, x + 16, y + 158, w - 32, font(16, true), white)
    if n ~= map.root then
        text(n.own and W.unitOf().name .. " ONLY" or "EVERY UNIT HAS THIS", x + 16, y + 304, w - 32, font(14), n.own and OWN.words or EVERYBODY.words)
    end
    local fy = y + 264
    if n.team then
        two(x + 28, fy + 9, 1.4, blue)
        text("Co-op: helps the whole team.",x + 46, fy, w - 60, font(13, true), blue)
        fy = fy + 22
    end
    if n.other then text("Learn it, and " .. n.other.name .. " is closed for this war.", x + 16, fy, w - 32, font(13, true), UI.muted) end
    UI.line(x + 16, y + 326, x + w - 16, y + 326, rule)
    if n == map.root then return end
    local words, can, kind
    if state == "on" then
        local why = Doc.kept(n)
        words, can = why and "LEARNED" or "GIVE IT BACK", not why
        text(why and (why == "Not now" and "It stays through the battle." or why .. ".") or "Your points come back. It costs a day at the front.",
            x + 16, y + 330, w - 32, font(13, true), UI.muted)
    else
        text("COSTS", x + 18, y + 333, 100, font(17), UI.muted)
        text(n.cost .. (n.cost == 1 and " POINT" or " POINTS"), x + 90, y + 333, w - 108, font(17), n.cost > left and UI.rust or white, "right")
        words = not n.built and "NOT BUILT YET" or state == "shut" and "YOU TOOK THE OTHER" or state == "far" and "NOT REACHED YET" or n.cost > left and "NOT ENOUGH POINTS" or "LEARN IT"
        can = words == "LEARN IT"
        kind = can and "red"
    end
    UI.button(LEARN[1], LEARN[2], LEARN[3], LEARN[4], words, kind or nil, not can)
end

function Page.draw(bare) -- (bare: the co-op's tab, which has its own bar; the words of its button back)
    drag()
    local map = Doc.mapOf(player)
    if view.unit ~= map.unit.id then Page.open() end
    local mx, my = love.mouse.getPosition()
    local over = not overPanel(mx, my) and not (hold and hold.moved and not hold.up) and nodeAt(mx, my) or nil
    local left, spent, earned, most = Doc.points()
    drawGround(map, left, over)
    if not bare then Chrome.header("CAMPAIGN") end
    drawSide(map, left, spent, earned, most)
    drawMini(map)
    if view.pick then drawCard(map, left) end
    local words = "Drag the map, turn the wheel to come closer. Click a step."
    local wide = font(14, true):getWidth(words)
    UI.rect(1264 - wide - 20, 679, wide + 20, 28, ink, 190)
    text(words, 1254 - wide, 684, 700, font(14, true), UI.cream)
    Chrome.back(bare or "BACK TO MISSIONS")
    if Doc.learnedAny() then
        local sure = view.sure and love.timer.getTime() - view.sure < 4
        UI.button(RESET[1], RESET[2], RESET[3], RESET[4], sure and "SURE? COSTS A DAY" or "RESET ALL STEPS", sure and "red" or nil, Doc.stays() ~= nil)
    end
end

-- ---------------------------------------------------------------- in battle: the second page of the command abilities
-- The owner, 2026-12-26, about a DOCTRINE button with a panel of boxes ("that looks super AI"): "Doctrine should be the 2 swords button, and when you
-- click on it ... think of it as a second page of the command abilities", and "instead of showing the tier ... three little dots for the charges". So:
-- crossed swords (the officer's Tactical Movement; the light rifleman's crossed bayonets first, not what they meant) at the right end of the game's own row, the abilities one place to the left of them (qm.toml
-- germanSide-abilityRowIcons and -abilityRowButtons); a click, and the actions stand there instead, drawn the same way.
local Bar = { open = false, swords = { 1160, 690, "officer_skill_2" } }
Page.bar = Bar
function Bar.spot(i) return Bar.swords[1] - i * 50, Bar.swords[2] end -- (the game's places: 50 px apart, from the right)

local function actions()
    if type(player) ~= "table" or player.gameState ~= 0 or rawget(_G, "showFaces") ~= 1 or not W.on() then return {} end
    local m = W.mission()
    return m and m.clock and Doc.actions() or {}
end
Bar.actions = function() return Doc.ui(actions) end
function G.abilityRow() return #Bar.actions() == 0 and 0 or Bar.open and 1000 or 1 end
-- as an ability's, the game's own words at the mouse: the name, red once it can't be used (owner, 2026-12-27: it "matches the
-- command abilities tooltip"; until then a sentence of ours over the row). One that is switched on says how to end it
local function tip(n)
    local name = n.name:gsub("(%a)([%a']*)", function(a, b) return a .. b:lower() end)
    local other = Doc.hooks.tip[n.name] and Doc.hooks.tip[n.name](W.mission())
    if other then return name .. ": " .. other, false end
    return name, Doc.left(n) <= 0
end

function gsDoctrineOpenButton()
    Bar.open = not Bar.open
    buttoned = 1
    pcall(function() _G["weaponInspect" .. randNbr(5)]:clone():play() end)
end
for i = 1, 24 do
    _G["gsDoctrineAct" .. i .. "Button"] = function()
        buttoned = 1
        Doc.ui(function()
            local n = actions()[i]
            if n then Doc.act(n.name) end
        end)
    end
end

local function rowButtons()
    local list = actions()
    if W.ctx and Doc.co.remote() then -- (co-op: the host carries out a teammate's click, whatever page is open here)
        for i in ipairs(list) do buttons[#buttons + 1] = Button.new(-1e6, -1e6, 1, 1, "gsDoctrineAct" .. i, "active", true, "") end
        return
    end
    if #list == 0 then
        Bar.open = false
        return
    end
    if buttons.gsDoctrine then return end -- (the game makes them anew 20 times a second, not every frame)
    buttons.gsDoctrine = true
    G.tips = G.tips or {}
    local mx, my = love.mouse.getPosition()
    local function add(x, y, label, words, red) -- (a button as the abilities have: 40 px)
        x, y = x - 23, y - 23
        if on({ x, y, 40, 40 }, mx, my) then -- (nobody under it is clicked)
            for i = #buttons, 1, -1 do
                local o = buttons[i]
                local ox, oy = mx + player.screenx - o.X, my + player.screeny - o.Y
                if ox >= 0 and oy >= 0 and ox <= o.width and oy <= o.height then table.remove(buttons, i) end
            end
            mouseOverText, activeButton = words, 1 -- (the game's own, at the mouse)
        end
        G.tips[words] = red == true
        buttons[#buttons + 1] = Button.new(x + player.screenx, y + player.screeny, 40, 40, label, "active", true, words)
    end
    picture(Bar.swords[3])
    add(Bar.swords[1], Bar.swords[2], "gsDoctrineOpen", Bar.open and "Back to the command abilities" or "Doctrine")
    for i, n in ipairs(list) do
        picture(n.icon) -- (made now, not while the battle is drawn)
        if Bar.open then
            local x, y = Bar.spot(i)
            add(x, y, "gsDoctrineAct" .. i, tip(n))
        end
    end
end
local vanillaButtonEngine = buttonEngine
function buttonEngine(...)
    local results = { vanillaButtonEngine(...) }
    Doc.ui(rowButtons)
    return unpack(results)
end

local function charges(x, y, uses, left) -- (where an ability has the star of its tier)
    for i = 1, uses do
        local cx = x + (i - (uses + 1) / 2) * 11
        UI.color({ 0, 0, 0 }) g.circle("fill", cx, y, 5, 20)
        UI.color(i <= left and { 255, 214, 60 } or { 74, 74, 68 }) g.circle("fill", cx, y, 3.4, 20)
    end
end
-- called by the game where it draws its abilities: how many places those have to move
function G.drawAbilityRow()
    if G.hqCalls then G.hqCalls.draw() end -- (the tent's icons: here they are under the words at the mouse)
    return Doc.ui(Bar.draw)
end
-- the game turns its words red for its own buttons only: ours, after it (G.tips[words] = red)
local vanillaUpdate = love.update
function love.update(...)
    local results = { vanillaUpdate(...) }
    local red = G.tips and type(player) == "table" and player.gameState == 0 and G.tips[mouseOverText]
    if red ~= nil and red ~= false then redText = 1 elseif red == false then redText = 0 end
    return unpack(results)
end
function Bar.draw()
    local list = actions()
    if #list == 0 then return 0 end
    g.push("all") -- (the game has the picture moved by the camera there)
    g.translate(player.screenx, player.screeny)
    local ok, err = pcall(function()
        icon(Bar.swords[3], Bar.swords[1], Bar.swords[2], 41.4, 1) -- (the game's 0.9 of 46 px)
        for i, n in ipairs(Bar.open and list or {}) do
            local x, y = Bar.spot(i)
            local left = Doc.left(n)
            local lasts = Doc.hooks.tip[n.name] and Doc.hooks.tip[n.name](W.mission()) -- (one that is on: press again to end it)
            if lasts then UI.color({ 255, 214, 60 }) g.setLineWidth(3) g.circle("line", x, y, 22, 40) g.setLineWidth(1) end
            icon(n.icon, x, y, 41.4, (left > 0 or lasts) and 1 or 50 / 255)
            if n.uses then charges(x, y + 21, Doc.uses(n), left) end
        end
    end)
    g.pop()
    if not ok then print("[germanSide] the doctrine's actions: " .. tostring(err)) end
    return G.abilityRow()
end

local vanillaDrawState0 = drawState0
function drawState0(...)
    local results = { vanillaDrawState0(...) }
    local wire = player.gameState == 0 and Doc.ui(Doc.aiming) == "BARBED WIRE" and rawget(_G, "entanglement")
    if wire then -- (where it will lie, as the game shows it in Classic)
        local mx, my = love.mouse.getPosition()
        g.setColor(1, 1, 1, 0.7)
        for _, dy in ipairs(Doc.WIRE) do g.draw(wire, mx + player.screenx, math.max(180, math.min(540, my)) + dy + player.screeny, math.pi / 2, 1, 1, wire:getWidth() / 2, wire:getHeight() / 2) end
        g.setColor(1, 1, 1, 1)
    end
    return unpack(results)
end

return Page
