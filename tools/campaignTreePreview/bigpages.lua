-- The second mock-up's pages (steps.lua's "bigtree" loads this): a tree on a board of its own in the middle of the page, growing up from
-- the ground, and once the same tree growing out from the centre, to compare. Drawn with the game's own menu kit.
return function(T, dir)
    local g = love.graphics
    local G, W = germanSide, germanSide.war
    local UI = require("includes/trenchUI")
    local Chrome = require("includes/menuChrome")
    local Campaign = require("includes/campaignBriefing")
    local B = assert(loadfile(dir .. "bigtree.lua"))()
    local PAY = assert(loadfile(dir .. "doctrine.lua"))().PAY
    local font, text = UI.font, UI.text
    local steel, white, rule = { 26, 28, 27, 246 }, { 247, 245, 238 }, { 65, 67, 60 }
    local wine, dim, green, ink = { 99, 23, 20 }, { 128, 129, 117 }, { 150, 190, 120 }, { 9, 10, 9 }
    local HARD = { EASY = green, NORMAL = UI.brass, HARD = UI.rust, ["VERY HARD"] = { 235, 84, 62 } }

    -- ------------------------------------------------------------ pictures
    local pictures = {}
    local function portrait(id)
        if pictures[id] then return pictures[id] end
        local face = 1
        for i, u in ipairs(W.UNITS) do if u.id == id then face = i end end
        local w, h = faceBase2:getDimensions()
        local canvas, big, half = g.newCanvas(w, h), g.newCanvas(w * 4, h * 4), g.newCanvas(w * 2, h * 2)
        g.push("all")
        g.origin() g.setScissor() g.setColor(1, 1, 1, 1) g.setBlendMode("alpha")
        g.setCanvas(big) g.clear(0, 0, 0, 0) g.scale(4, 4)
        if id == "ss" then G.SS_CARD.draw(1) else G.CARDS.draw(id) end
        g.origin() g.setColor(1, 1, 1, 1) g.setBlendMode("alpha", "premultiplied")
        g.setCanvas(half) g.clear(0, 0, 0, 0) g.draw(big, 0, 0, 0, 0.5, 0.5)
        g.setCanvas(canvas) g.clear(0, 0, 0, 0) g.setBlendMode("alpha") g.draw(faceBase2, 0, 0)
        if id ~= "ss" then
            for _, part in ipairs({ "eyes", "nose", "mouth" }) do g.draw(_G["face_" .. part .. face], 0, 0) end
        end
        g.setBlendMode("alpha", "premultiplied") g.draw(half, 0, 0, 0, 0.5, 0.5)
        g.pop()
        pictures[id] = g.newImage(canvas:newImageData())
        return pictures[id]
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
        local img = picture(spec)
        if not img then return UI.frame(cx - size / 2, cy - size / 2, size, size, UI.rust) end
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
        for k = 1, 9 do
            g.setColor(c[1] / 255, c[2] / 255, c[3] / 255, a / 9)
            g.circle("fill", x, y, r * k / 9, 40)
        end
        g.pop()
    end

    -- ------------------------------------------------------------ the war's bar, with the new tab
    local function bar(unit, day)
        Chrome.header("CAMPAIGN")
        UI.rect(290, 0, 990, 76, { 14, 15, 13 })
        UI.line(290, 76, 1280, 76, UI.edge)
        UI.rect(290, 77, 990, 3, { 71, 21, 18 })
        UI.line(295, 17, 295, 57, rule)
        local x = 296
        for _, t in ipairs({ "CAMPAIGN", "DOCTRINE", "SQUAD", "CAREER", "OPTIONS" }) do
            local w = font(20):getWidth(t) + 34
            local on = t == "DOCTRINE"
            if on then
                UI.fade(x, 76, w, -76, UI.red, 151)
                UI.rect(x, 73, w, 4, UI.brass)
                UI.star(x + w - 9, 22, 8, UI.brass)
            end
            text(t, x, 25, w, font(20), on and white or UI.muted, "center")
            x = x + w
        end
        text(W.UNIT[unit].name, 868, 7, 250, font(19), white)
        G.warPages.frontBar({ gsWar = { day = day, front = 70 }, gainz = 70, dayz = 70 }, 868, 56, 374)
    end

    -- ------------------------------------------------------------ the board
    local X, Y, WIDE, HIGH = 226, 100, 742, 552
    local CX, CY = X + WIDE / 2, Y + HIGH / 2
    local ROW_Y = { 612, 540, 467, 383, 313, 243, 171 }

    local function step(u, id) return id == "trait" and u.trait or B.GENERIC[id] or u.steps[id] end
    -- (all of them now: an icon first made while the board clips the drawing comes out empty, and stays so)
    for _, u in ipairs(B.UNITS) do
        picture(u.trait[5])
        for id in pairs(B.LINKS) do picture(step(u, id)[5]) end
    end

    -- where every step stands: id -> { x, y, row }
    local function places(radial)
        local at = {}
        for row, list in ipairs(B.ROWS) do
            for id, x in pairs(list) do
                if radial then
                    -- (the ground becomes the centre, the board's width goes once round it, its two sides meeting at the bottom)
                    local angle = math.rad(90 + x * 3.6)
                    at[id] = { CX + math.cos(angle) * (row - 1) * 55, CY + math.sin(angle) * (row - 1) * 39, row }
                else
                    at[id] = { X + 8 + (WIDE - 16) * x / 100, ROW_Y[row], row }
                end
            end
        end
        return at
    end

    local function board(u, radial)
        UI.panel(X, Y, WIDE, HIGH, ink, UI.brass)
        g.setScissor(X + 3, Y + 3, WIDE - 6, HIGH - 6)
        g.setColor(0.62, 0.6, 0.5, 0.34) -- (a staff map under it)
        g.draw(trench_bg, X - 220, Y - 150)
        g.setColor(1, 1, 1, 0.035)
        for x = X, X + WIDE, 53 do g.line(x + 0.5, Y, x + 0.5, Y + HIGH) end
        for y = Y, Y + HIGH, 53 do g.line(X, y + 0.5, X + WIDE, y + 0.5) end
        UI.fade(X, Y, WIDE, 150, ink, 200)
        UI.fade(X, Y + HIGH, WIDE, -130, ink, 200)
        UI.fade(X, Y, 120, HIGH, ink, 190, true)
        UI.fade(X + WIDE, Y, -120, HIGH, ink, 190, true)
        if radial then
            UI.color({ 74, 80, 66 }, 46)
            g.ellipse("fill", CX, CY, 137, 97, 80)
            UI.color(UI.edge, 150)
            g.ellipse("line", CX, CY, 137, 97, 80)
        else
            local edge = 430 -- (between everybody's steps and the unit's own)
            UI.rect(X + 2, edge, WIDE - 4, Y + HIGH - edge - 2, { 74, 80, 66 }, 44)
            UI.rect(X + 2, Y + 2, WIDE - 4, edge - Y - 2, wine, 40)
            for x = X + 8, X + WIDE - 14, 12 do UI.rect(x, edge, 7, 1, UI.edge) end
            -- (up the left side: the rows are full)
            for _, l in ipairs({ { "EVERY UNIT", (edge + Y + HIGH) / 2, UI.muted }, { u.only, (edge + Y) / 2, UI.rust } }) do
                g.push()
                g.translate(X + 7, math.floor(l[2] + 150))
                g.rotate(-math.pi / 2)
                text(l[1], 0, 0, 300, font(14), l[3], "center")
                g.pop()
            end
        end
        g.setScissor()
        for _, c in ipairs({ { X + 9, Y + 9 }, { X + WIDE - 9, Y + 9 }, { X + 9, Y + HIGH - 9 }, { X + WIDE - 9, Y + HIGH - 9 } }) do UI.rivet(c[1], c[2]) end
    end

    local function link(a, b, state, radial)
        local curve
        if radial then
            curve = { a[1], a[2], b[1], b[2] }
        else
            local mid = (a[2] + b[2]) / 2
            curve = love.math.newBezierCurve(a[1], a[2] - 18, a[1], mid - 6, b[1], mid + 10, b[1], b[2] + 20):render(4)
        end
        g.setLineJoin("bevel")
        if state == "on" then
            g.setLineWidth(9) UI.color(UI.brass, 34) g.line(curve)
            g.setLineWidth(4) UI.color({ 150, 104, 40 }) g.line(curve)
            g.setLineWidth(2) UI.color({ 255, 222, 140 }) g.line(curve)
        elseif state == "open" then
            g.setLineWidth(3) UI.color({ 150, 118, 62 }) g.line(curve)
        else
            g.setLineWidth(2) UI.color({ 84, 86, 77 }) g.line(curve)
        end
        g.setLineWidth(1)
    end

    -- a step. on the board: round = always on, square = an action, the big ones end a branch, the trait is the root
    local function node(p, s, state, picked, small)
        local x, y, kind = p[1], p[2], s[2]
        local r = (kind == "trait" and 30 or kind == "end" and 26 or 21) * (small and 0.84 or 1)
        local lit = state == "on"
        if kind == "trait" then glow(x, y, r * 2.1, UI.brass, 0.42) elseif lit then glow(x, y, r * 1.7, { 226, 92, 48 }, 0.4) end
        if picked then glow(x, y, r * 2.4, { 255, 240, 190 }, 0.55) end
        local edge = picked and white or (lit or kind == "trait") and UI.brass or state == "open" and { 196, 160, 92 } or { 92, 94, 84 }
        local fill = lit and wine or kind == "trait" and { 92, 66, 24 } or state == "open" and { 44, 46, 40 } or { 26, 28, 26 }
        g.setLineWidth(picked and 3 or 2)
        if kind == "act" then
            UI.color(ink) g.rectangle("fill", x - r - 3, y - r - 2, r * 2 + 6, r * 2 + 7, 7)
            UI.color(fill) g.rectangle("fill", x - r - 1, y - r - 1, r * 2 + 2, r * 2 + 2, 6)
            UI.color(edge) g.rectangle("line", x - r - 1, y - r - 1, r * 2 + 2, r * 2 + 2, 6)
        else
            UI.color(ink) g.circle("fill", x, y + 1, r + 4, 48)
            UI.color(fill) g.circle("fill", x, y, r + 2, 48)
            UI.color(edge) g.circle("line", x, y, r + 2, 48)
            if kind ~= "on" then
                g.setLineWidth(1)
                g.circle("line", x, y, r + 6, 48)
                for k = 0, 7 do -- (a cog of short strokes: the big ones)
                    local a = k * math.pi / 4 + math.pi / 8
                    g.line(x + math.cos(a) * (r + 6), y + math.sin(a) * (r + 6), x + math.cos(a) * (r + 10), y + math.sin(a) * (r + 10))
                end
            end
        end
        g.setLineWidth(1)
        icon(s[5], x, y, r * 2 - 3, (lit or kind == "trait" or picked) and 1 or state == "open" and 0.9 or 0.38)
    end
    local function label(p, s, state, picked, small)
        local x, y, kind = p[1], p[2], s[2]
        local r = (kind == "trait" and 30 or kind == "end" and 26 or 21) * (small and 0.84 or 1)
        local lit = state == "on"
        if small and not picked then return end
        if kind == "trait" then -- (beside it: the board ends below)
            text(s[1], x + 46, y - 6, 200, font(17), UI.brass)
            text("TRAIT, FROM THE FIRST DAY", x + 46, y + 14, 200, font(12), UI.muted)
            return
        end
        local f = font(kind == "trait" and 15 or kind == "end" and 14 or 12)
        local colour = picked and white or (lit or kind == "trait") and UI.brass or state == "open" and UI.cream or dim
        local ty = y + r + (kind == "on" and 5 or kind == "act" and 4 or 11)
        for _, o in ipairs({ { -1, 0 }, { 1, 0 }, { 0, 1 }, { 0, -1 }, { 0, 2 } }) do text(s[1], x - 70 + o[1], ty + o[2], 140, f, ink, "center") end
        text(s[1], x - 70, ty, 140, f, colour, "center")
    end

    local KIND = { on = "ALWAYS ON", act = "ACTION", ["end"] = "LAST STEP OF ITS BRANCH", trait = "TRAIT" }

    local function page(u, radial)
        local has = { trait = true }
        for id in u.have:gmatch("%S+") do has[id] = true end
        local spent, whole, steps, acts = 0, 0, 0, 0
        for id in pairs(B.LINKS) do
            local s = step(u, id)
            whole, steps = whole + s[3], steps + 1
            if s[2] == "act" then acts = acts + 1 end
            if has[id] then spent = spent + s[3] end
        end
        local function stateOf(id)
            if has[id] then return "on" end
            for _, from in ipairs(B.LINKS[id] or {}) do if has[from] then return "open" end end
            return "far"
        end
        bar(u.id, u.day)

        -- left: whose, and what pays
        UI.panel(38, 100, 176, 552, steel)
        UI.fade(40, 102, 172, 170, wine, 150)
        g.setColor(1, 1, 1, 1)
        local face = portrait(u.id)
        Chrome.sprite(face, 38 + (176 - face:getWidth() * 2) / 2, 106, 2)
        text(W.UNIT[u.id].name, 38, 236, 176, font(font(23):getWidth(W.UNIT[u.id].name) > 166 and 19 or 23), white, "center")
        text(u.line, 46, 266, 160, font(13, true), UI.cream, "center")
        UI.line(54, 314, 198, 314, rule)
        text(u.points, 38, 320, 176, font(46), UI.brass, "center")
        text("POINTS TO SPEND", 38, 374, 176, font(17), UI.brass, "center")
        text(spent .. " of " .. whole .. " learned", 38, 396, 176, font(13, true), UI.muted, "center")
        UI.line(54, 422, 198, 422, rule)
        text("A MISSION WON PAYS", 38, 431, 176, font(15), UI.muted, "center")
        for i, pay in ipairs(PAY) do
            local y = 456 + (i - 1) * 25
            text(pay[1], 52, y, 110, font(16), HARD[pay[1]])
            for k = 1, pay[2] do UI.star(196 - (pay[2] - k) * 18, y + 10, 7, UI.brass) end
        end
        UI.line(54, 562, 198, 562, rule)
        UI.color(UI.brass) g.circle("line", 62, 582, 8, 24)
        text("ALWAYS ON", 80, 573, 130, font(14), UI.cream)
        UI.color(UI.brass) g.rectangle("line", 54, 598, 16, 16, 3)
        text("ACTION TO PRESS", 80, 597, 130, font(14), UI.cream)
        UI.color(UI.brass) g.circle("line", 62, 630, 5, 24) g.circle("line", 62, 630, 9, 24)
        text("LAST STEP", 80, 621, 130, font(14), UI.cream)

        -- the middle: the tree
        board(u, radial)
        local at = places(radial)
        g.setScissor(X + 3, Y + 3, WIDE - 6, HIGH - 6)
        for _, pass in ipairs({ "far", "open", "on" }) do
            for id, from in pairs(B.LINKS) do
                for _, f in ipairs(from) do
                    local state = has[id] and has[f] and "on" or not has[id] and has[f] and "open" or "far"
                    if state == pass then link(at[f], at[id], state, radial) end
                end
            end
        end
        for _, list in ipairs(B.ROWS) do
            for id in pairs(list) do if id ~= u.pick then node(at[id], step(u, id), stateOf(id), false, radial) end end
        end
        node(at[u.pick], step(u, u.pick), stateOf(u.pick), true, radial)
        for id, p in pairs(at) do label(p, step(u, id), stateOf(id), id == u.pick, radial) end
        if not radial then
            for i, name in ipairs(u.paths) do
                local x = X + 8 + (WIDE - 16) * ({ 17, 50, 83 })[i] / 100
                text(name, x - 110, 107, 220, font(18), i == 1 and UI.brass or UI.cream, "center")
            end
        else
            for i, p in ipairs({ { X + 26, CY + 196, "left" }, { CX + 42, Y + 32, "left" }, { X + WIDE - 246, CY + 196, "right" } }) do
                text(u.paths[i], p[1], p[2], 220, font(18), i == 1 and UI.brass or UI.cream, p[3])
            end
        end
        g.setScissor()

        -- right: the picked step
        local s = step(u, u.pick)
        local x, w = 980, 262
        UI.panel(x, 100, w, 552, steel)
        UI.fade(x + 2, 102, w - 4, 150, wine, 150)
        icon(s[5], x + w / 2, 156, 78, 1)
        text(s[1], x, 204, w, font(font(28):getWidth(s[1]) > w - 16 and 23 or 28), white, "center")
        text(KIND[s[2]], x, 242, w, font(15), UI.brass, "center")
        UI.line(x + 18, 268, x + w - 18, 268, rule)
        text(s[4], x + 18, 280, w - 36, font(16, true), white)
        text(u.more, x + 18, 368, w - 36, font(14, true), UI.muted)
        UI.line(x + 18, 498, x + w - 18, 498, rule)
        text("COSTS", x + 20, 507, 120, font(17), UI.muted)
        text(s[3] .. " POINTS", x + 100, 507, w - 120, font(17), white, "right")
        UI.line(x + 18, 534, x + w - 18, 534, rule)
        text("YOU HAVE", x + 20, 543, 120, font(17), UI.muted)
        text(u.points .. " POINTS", x + 100, 543, w - 120, font(17), UI.brass, "right")
        UI.button(x + 18, 588, w - 36, 47, "LEARN IT", "red")
        text("Yours for the whole war. A new war starts without them.", 262, 682, 706, font(15, true), UI.muted)
        Chrome.back("BACK TO MISSIONS")
        return steps, acts
    end

    -- ------------------------------------------------------------ the pictures
    local real, realButtons = Campaign.draw, Campaign.buttons
    Campaign.buttons = function() end
    menuPage = 6
    T.frames(20)
    T.move(640, 700)
    for _, u in ipairs(B.UNITS) do
        local steps, acts
        Campaign.draw = function() steps, acts = page(u, false) end
        T.shot("big-tree-" .. u.id)
        io.write(("%s: %d steps, %d of them actions\n"):format(u.id, steps, acts))
        local cost = step(u, u.pick)[3]
        T.check(cost <= u.points, u.id .. ": it can pay for the picked step")
        for id in u.have:gmatch("%S+") do -- (nothing learned out of the air)
            local ok = false
            for _, f in ipairs(B.LINKS[id]) do ok = ok or f == "trait" or u.have:find("%f[%w]" .. f .. "%f[%W]") ~= nil end
            T.check(ok, u.id .. ": " .. id .. " grows out of something learned")
        end
    end
    Campaign.draw = function() page(B.UNITS[3], true) end
    T.shot("big-tree-ss-from-the-centre")
    Campaign.draw, Campaign.buttons = real, realButtons
    menuPage = 1
    T.check(#missing == 0, "a picture for every step: " .. table.concat(missing, ", "))
end
