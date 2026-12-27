-- The mock-up's pages (steps.lua loads this), drawn with the game's own menu kit and the war's bar of tabs (script_warPages.lua).
return function(T, dir)
    local g = love.graphics
    local G, W = germanSide, germanSide.war
    local UI = require("includes/trenchUI")
    local Chrome = require("includes/menuChrome")
    local Campaign = require("includes/campaignBriefing")
    local D = assert(loadfile(dir .. "doctrine.lua"))()
    local font, text = UI.font, UI.text
    local steel, white, rule = { 26, 28, 27, 246 }, { 247, 245, 238 }, { 65, 67, 60 }
    local wine, dim, off = { 99, 23, 20 }, { 120, 121, 110 }, { 20, 22, 21, 240 }
    local green = { 150, 190, 120 }
    local HARD = { EASY = green, NORMAL = UI.brass, HARD = UI.rust, ["VERY HARD"] = { 235, 84, 62 } }

    local FACE = {}
    for i, u in ipairs(W.UNITS) do FACE[u.id] = i end

    -- the hover cards' portraits, a face each (as script_warPages.lua makes them)
    local pictures = {}
    local function portrait(id)
        if pictures[id] then return pictures[id] end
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
            for _, part in ipairs({ "eyes", "nose", "mouth" }) do g.draw(_G["face_" .. part .. FACE[id]], 0, 0) end
        end
        g.setBlendMode("alpha", "premultiplied") g.draw(half, 0, 0, 0, 0.5, 0.5)
        g.pop()
        pictures[id] = g.newImage(canvas:newImageData())
        return pictures[id]
    end

    G.addIconDrawing("mockFlag", function() -- a white flag
        g.setColor(0, 0, 0, 1) g.setLineWidth(4) g.line(13, 32, 13, 7)
        g.setColor(0.55, 0.4, 0.22, 1) g.setLineWidth(2) g.line(13, 31, 13, 8)
        local cloth = { 14, 9, 22, 11, 31, 9, 29, 15, 31, 22, 22, 24, 14, 21 }
        g.setColor(1, 1, 1, 1)
        for _, t in ipairs(love.math.triangulate(cloth)) do g.polygon("fill", t) end
        g.setColor(0, 0, 0, 1) g.setLineWidth(1.5) g.polygon("line", cloth)
    end)

    -- a step's picture: ours, the game's own round button, or a thing of the game's on our button (@: by its file's name in sprites/)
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
        if rawget(_G, name) and name:find("Icon") then img = _G[name]
        else img = G.icon(name) or G.pictureIcon(name, tonumber(zoom)) end
        if not img then missing[#missing + 1] = spec end
        icons[spec] = img or false
        return icons[spec]
    end
    local function icon(spec, x, y, size, faded)
        local img = picture(spec)
        if not img then return UI.frame(x, y, size, size, UI.rust) end
        local w, h = img:getDimensions()
        local s = size / math.max(w, h)
        local a = faded and 0.42 or 1
        g.push("all")
        if img:typeOf("Canvas") then g.setBlendMode("alpha", "premultiplied") g.setColor(a, a, a, a) else g.setColor(1, 1, 1, a) end
        g.draw(img, math.floor(x + (size - w * s) / 2), math.floor(y + (size - h * s) / 2), 0, s, s)
        g.pop()
    end

    local function tick(x, y, c)
        UI.color(c)
        g.setLineWidth(3)
        g.line(x, y + 6, x + 5, y + 11, x + 14, y)
        g.setLineWidth(1)
    end

    -- ------------------------------------------------------------ the war's bar, with one more tab
    local TABS = { "CAMPAIGN", "DOCTRINE", "SQUAD", "CAREER", "OPTIONS" }
    local function bar(on, unit, day, front, points)
        Chrome.header("CAMPAIGN")
        UI.rect(290, 0, 990, 76, { 14, 15, 13 })
        UI.line(290, 76, 1280, 76, UI.edge)
        UI.rect(290, 77, 990, 3, { 71, 21, 18 })
        UI.line(295, 17, 295, 57, rule)
        local x = 296
        for _, t in ipairs(TABS) do
            local w = font(20):getWidth(t) + 34
            if t == on then
                UI.fade(x, 76, w, -76, UI.red, 151)
                UI.rect(x, 73, w, 4, UI.brass)
            end
            text(t, x, 25, w, font(20), t == on and white or UI.muted, "center")
            if t == "DOCTRINE" and points > 0 then UI.star(x + w - 9, 22, 8, UI.brass) end
            x = x + w
        end
        text(W.UNIT[unit].name, 868, 7, 250, font(19), white)
        G.warPages.frontBar({ gsWar = { day = day, front = front }, gainz = front, dayz = front }, 868, 56, 374)
    end

    -- ------------------------------------------------------------ a unit's doctrine
    local TOP, NODE_W, NODE_H, GAP = 162, 226, 115, 10
    local function treePage(u)
        local spent, whole = 0, 0
        for p = 1, 3 do for s = 1, 4 do
            whole = whole + D.COST[s]
            if s <= u.have[p] then spent = spent + D.COST[s] end
        end end
        local left = 4
        bar("DOCTRINE", u.id, u.day, 60, left)

        -- whose, how far, and what pays
        UI.panel(38, 100, 192, 552, steel)
        UI.fade(40, 102, 188, 170, wine, 150)
        g.setColor(1, 1, 1, 1)
        local face = portrait(u.id)
        Chrome.sprite(face, 38 + (192 - face:getWidth() * 2) / 2, 106, 2)
        text(W.UNIT[u.id].name, 38, 236, 192, font(font(23):getWidth(W.UNIT[u.id].name) > 180 and 20 or 23), white, "center")
        text(u.line, 50, 268, 168, font(13, true), UI.cream, "center")
        UI.line(54, 318, 214, 318, rule)
        text(left, 38, 326, 192, font(46), UI.brass, "center")
        text("POINTS TO SPEND", 38, 380, 192, font(17), UI.brass, "center")
        text(spent .. " of " .. whole .. " learned", 38, 402, 192, font(13, true), UI.muted, "center")
        UI.line(54, 432, 214, 432, rule)
        text("A MISSION WON PAYS", 38, 442, 192, font(16), UI.muted, "center")
        for i, pay in ipairs(D.PAY) do
            local y = 472 + (i - 1) * 27
            text(pay[1], 54, y, 110, font(17), HARD[pay[1]])
            for k = 1, pay[2] do UI.star(212 - (pay[2] - k) * 19, y + 11, 8, UI.brass) end
        end
        text("Yours for the whole war. A new war starts without them.", 50, 594, 168, font(12, true), UI.muted, "center")

        -- three paths of four steps
        for p = 1, 3 do
            local path = u[p]
            local x = 244 + (p - 1) * (NODE_W + 11)
            UI.rect(x, 100, NODE_W, 54, p == 1 and wine or { 34, 36, 33 }, 235)
            UI.frame(x, 100, NODE_W, 54, p == 1 and UI.brass or UI.edge)
            text(path[1], x, 105, NODE_W, font(22), white, "center")
            text(path[2], x + 4, 133, NODE_W - 8, font(12, true), UI.cream, "center")
            for s = 1, 4 do
                local step = path[s + 2]
                local y = TOP + (s - 1) * (NODE_H + GAP)
                local learned, open = s <= u.have[p], s == u.have[p] + 1
                local picked = u.pick[1] == p and u.pick[2] == s
                if s > 1 then UI.rect(x + NODE_W / 2 - 2, y - GAP, 4, GAP, (learned or open) and UI.brass or rule) end
                UI.panel(x, y, NODE_W, NODE_H, (learned or open) and steel or off, picked and white or learned and UI.brass or open and UI.edge or rule)
                if learned then UI.fade(x + 2, y + NODE_H - 2, NODE_W - 4, -80, wine, 190) end
                if picked then UI.frame(x - 2, y - 2, NODE_W + 4, NODE_H + 4, UI.brass) end
                local faded = not learned and not open
                icon(step[3], x + 8, y + 8, 40, faded)
                local f = font(font(19):getWidth(step[1]) > 162 and 16 or 19)
                text(step[1], x + 56, y + (f == font(19) and 9 or 11), 168, f, faded and dim or white)
                if learned then
                    tick(x + 57, y + 33, green)
                    text("LEARNED", x + 76, y + 31, 100, font(13), green)
                else
                    text(D.COST[s] .. (D.COST[s] == 1 and " POINT" or " POINTS"), x + 57, y + 31, 100, font(13), open and UI.brass or dim)
                end
                text(step[2], x + 10, y + 56, NODE_W - 18, font(13, true), faded and dim or UI.cream)
            end
        end

        -- the picked step
        local path, step = u[u.pick[1]], u[u.pick[1]][u.pick[2] + 2]
        local x, w = 958, 284
        UI.panel(x, 100, w, 552, steel)
        UI.fade(x + 2, 102, w - 4, 150, wine, 150)
        icon(step[3], x + w / 2 - 40, 118, 80)
        text(step[1], x, 208, w, font(30), white, "center")
        text(path[1] .. ", STEP " .. u.pick[2] .. " OF 4", x, 246, w, font(15), UI.brass, "center")
        UI.line(x + 18, 274, x + w - 18, 274, rule)
        text(step[2], x + 20, 286, w - 40, font(16, true), white)
        text(u.more, x + 20, 366, w - 40, font(14, true), UI.muted)
        UI.line(x + 18, 498, x + w - 18, 498, rule)
        text("COSTS", x + 20, 507, 120, font(17), UI.muted)
        text(D.COST[u.pick[2]] .. " POINTS", x + 120, 507, w - 140, font(17), white, "right")
        UI.line(x + 18, 534, x + w - 18, 534, rule)
        text("YOU HAVE", x + 20, 543, 120, font(17), UI.muted)
        text(left .. " POINTS", x + 120, 543, w - 140, font(17), UI.brass, "right")
        UI.button(x + 20, 588, w - 40, 47, "LEARN IT", "red")
        Chrome.back("BACK TO MISSIONS")
    end

    -- ------------------------------------------------------------ the three missions, with what they pay
    local function missionPage()
        bar("CAMPAIGN", "ss", 15, 60, 0)
        for i, m in ipairs(D.OFFERS) do
            local t, level = W.TYPES[m[1]], W.LEVELS[m.level].name
            local x, top, tall = 38 + (i - 1) * 407, 102, 276
            local hot = i == 2
            UI.panel(x, top, 390, 548, steel, hot and UI.brass or UI.edge)
            local img = pictures[m.photo[1]] or g.newImage("ui/" .. m.photo[1] .. ".png")
            pictures[m.photo[1]] = img
            local iw, ih = img:getDimensions()
            local s = math.max(150 / iw, tall / ih)
            g.setScissor(x + 2, top + 2, 150, tall)
            Chrome.photo(img, x + 2 - (iw * s - 150) * 0.5, top + 2 - (ih * s - tall) * m.photo[2], s, 0.96)
            g.setScissor()
            UI.rect(x + 152, top + 2, 3, tall, hot and UI.brass or wine)
            text(m[2], x + 170, top + 16, 214, font(18), UI.brass)
            text(t.name, x + 169, top + 38, 215, font(30), white)
            text(t.what, x + 170, top + 88, 206, font(16, true), UI.cream)
            if t.spec then
                UI.rect(x + 170, top + 236, 104, 30, wine, 244)
                UI.frame(x + 170, top + 236, 104, 30, UI.brass)
                text("SPEC OPS", x + 170, top + 241, 104, font(17), white, "center")
            end
            UI.rect(x + 2, top + tall + 2, 386, 3, hot and UI.brass or wine)
            local y = top + 296
            for _, r in ipairs({ { "DIFFICULTY", level, HARD[level] }, { "AMERICANS", m.us }, { "WITH YOU", m.with }, { "IF YOU WIN", t.win }, { "DOCTRINE" } }) do
                UI.line(x + 21, y - 5, x + 369, y - 5, rule)
                text(r[1], x + 21, y + 1, 130, font(17), UI.muted)
                if r[2] then
                    text(r[2], x + 120, y, 249, font(18), r[3] or white, "right")
                else
                    local pay = D.PAY[m.level][2]
                    local words = pay .. (pay == 1 and " POINT" or " POINTS")
                    text(words, x + 120, y, 249, font(18), UI.brass, "right")
                    for k = 1, pay do UI.star(x + 369 - font(18):getWidth(words) - 14 - (k - 1) * 20, y + 11, 8, UI.brass) end
                end
                y = y + 35
            end
            UI.button(x + 22, 587, 346, 47, "TAKE THIS MISSION", hot and "red" or nil)
        end
        text("A day passes and they gain some ground.", 560, 683, 392, font(16, true), UI.cream, "right")
        UI.button(968, 673, 274, 39, "ASK FOR OTHERS")
        Chrome.back("BACK TO UNITS")
    end

    -- ------------------------------------------------------------ the pictures
    local real, realButtons = Campaign.draw, Campaign.buttons
    Campaign.buttons = function() end
    menuPage = 6
    T.frames(20)
    T.move(640, 700)
    Campaign.draw = missionPage
    T.shot("missions-with-points")
    for i, u in ipairs(D.UNITS) do
        Campaign.draw = function() treePage(u) end
        T.shot(("doctrine-%d-%s"):format(i, u.id))
    end
    Campaign.draw, Campaign.buttons = real, realButtons
    menuPage = 1
    T.check(#missing == 0, "a picture for every step: " .. table.concat(missing, ", "))
end
