-- The mock-up's pages (steps.lua loads this), drawn with the game's own menu kit so they look as they would in the game.
return function(T, dir)
    local g = love.graphics
    local G = germanSide
    local UI = require("includes/trenchUI")
    local Chrome = require("includes/menuChrome")
    local Campaign = require("includes/campaignBriefing")
    local D = assert(loadfile(dir .. "trees.lua"))()
    local font, text = UI.font, UI.text
    local steel, white, rule = { 26, 28, 27, 246 }, { 247, 245, 238 }, { 65, 67, 60 }
    local wine, dim, off = { 99, 23, 20 }, { 120, 121, 110 }, { 20, 22, 21, 240 }
    local green = { 150, 190, 120 }

    local NAME, FACE = {}, {}
    for i, u in ipairs(G.war.UNITS) do NAME[u.id], FACE[u.id] = u.name, i end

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

    -- a white flag: the Americans lose their nerve
    G.addIconDrawing("mockFlag", function()
        g.setColor(0, 0, 0, 1)
        g.setLineWidth(4)
        g.line(13, 32, 13, 7)
        g.setColor(0.55, 0.4, 0.22, 1)
        g.setLineWidth(2)
        g.line(13, 31, 13, 8)
        local cloth = { 14, 9, 22, 11, 31, 9, 29, 15, 31, 22, 22, 24, 14, 21 }
        g.setColor(1, 1, 1, 1)
        for _, t in ipairs(love.math.triangulate(cloth)) do g.polygon("fill", t) end
        g.setColor(0, 0, 0, 1)
        g.setLineWidth(1.5)
        g.polygon("line", cloth)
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
        if rawget(_G, name) and (name:find("Icon") or name == "tobrukBuild") then img = _G[name]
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

    -- ------------------------------------------------------------ a unit's tree
    local TOP, NODE_W, NODE_H, GAP = 162, 226, 115, 10
    local function treePage(u)
        local spent = 0
        for p = 1, 3 do for s = 1, u.have[p] do spent = spent + D.COST[s] end end
        local left = 3
        local wave = (spent + left) * D.EVERY + 2
        Chrome.header("DOCTRINE")
        text("WAVE " .. wave, 900, 12, 342, font(20), UI.muted, "right")
        UI.star(1050, 47, 10, UI.brass)
        text(left .. " POINTS TO SPEND", 1068, 35, 174, font(21), UI.brass, "right")

        -- the nine
        for i, other in ipairs(D.UNITS) do
            local x, y, w, h = 38, 100 + (i - 1) * 62, 188, 56
            local on = other == u
            UI.panel(x, y, w, h, steel, on and UI.brass or UI.edge)
            if on then UI.fade(x + 2, y + h - 2, w - 4, -h + 4, wine, 210) end
            g.setScissor(x + 3, y + 3, 50, h - 6)
            g.setColor(1, 1, 1, on and 1 or 0.75)
            Chrome.sprite(portrait(other.id), x + 1, y + 1, 0.82)
            g.setScissor()
            text(NAME[other.id], x + 58, y + 8, w - 60, font(16), on and white or UI.cream)
            text(on and spent .. " of 21" or "0 of 21", x + 58, y + 30, w - 64, font(13, true), on and UI.brass or dim)
        end

        -- three paths of four steps
        for p = 1, 3 do
            local path = u[p]
            local x = 242 + (p - 1) * (NODE_W + 12)
            UI.rect(x, 100, NODE_W, 54, p == 1 and wine or { 34, 36, 33 }, 235)
            UI.frame(x, 100, NODE_W, 54, p == 1 and UI.brass or UI.edge)
            text(path[1], x, 105, NODE_W, font(22), white, "center")
            text(path[2], x + 4, 133, NODE_W - 8, font(12, true), UI.cream, "center")
            for s = 1, 4 do
                local step = path[s + 2]
                local y = TOP + (s - 1) * (NODE_H + GAP)
                local learned, open = s <= u.have[p], s == u.have[p] + 1
                local picked = u.pick[1] == p and u.pick[2] == s
                if s > 1 then
                    UI.rect(x + NODE_W / 2 - 2, y - GAP, 4, GAP, (learned or open) and UI.brass or rule)
                end
                UI.panel(x, y, NODE_W, NODE_H, (learned or open) and steel or off, picked and white or learned and UI.brass or open and UI.edge or rule)
                if learned then UI.fade(x + 2, y + NODE_H - 2, NODE_W - 4, -80, wine, 190) end
                if picked then UI.frame(x - 2, y - 2, NODE_W + 4, NODE_H + 4, UI.brass) end
                local faded = not learned and not open
                icon(step[3], x + 8, y + 8, 40, faded)
                local f = font(font(19):getWidth(step[1]) > 138 and 16 or 19)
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
        text(u.more, x + 20, 356, w - 40, font(14, true), UI.muted)
        UI.line(x + 18, 498, x + w - 18, 498, rule)
        text("COSTS", x + 20, 507, 120, font(17), UI.muted)
        text(D.COST[u.pick[2]] .. " POINTS", x + 120, 507, w - 140, font(17), white, "right")
        UI.line(x + 18, 534, x + w - 18, 534, rule)
        text("YOU HAVE", x + 20, 543, 120, font(17), UI.muted)
        text(left .. " POINTS", x + 120, 543, w - 140, font(17), UI.brass, "right")
        UI.button(x + 20, 588, w - 40, 47, "LEARN IT", "red")

        text(NAME[u.id] .. ": " .. u.line, 262, 681, 670, font(16, true), UI.cream)
        text("One point every " .. D.EVERY .. " waves", 958, 681, 284, font(16, true), UI.muted, "right")
        Chrome.back("BACK TO THE BATTLE")
    end

    -- ------------------------------------------------------------ the new missions, as script_warPages.lua's cards
    local HARD = { EASY = green, NORMAL = UI.brass, HARD = UI.rust, ["VERY HARD"] = { 235, 84, 62 } }
    local function missionPage(first)
        Chrome.header("CAMPAIGN")
        text("NEW MISSIONS, " .. (first + 2) / 3 .. " OF 3", 900, 26, 342, font(20), UI.muted, "right")
        for i = 0, 2 do
            local m = D.MISSIONS[first + i]
            local x, top, tall = 38 + i * 407, 102, 276
            UI.panel(x, top, 390, 548, steel, UI.edge)
            local img = pictures[m.photo[1]] or g.newImage("ui/" .. m.photo[1] .. ".png")
            pictures[m.photo[1]] = img
            local iw, ih = img:getDimensions()
            local s = math.max(150 / iw, tall / ih)
            g.setScissor(x + 2, top + 2, 150, tall)
            Chrome.photo(img, x + 2 - (iw * s - 150) * 0.5, top + 2 - (ih * s - tall) * m.photo[2], s, 0.96)
            g.setScissor()
            UI.rect(x + 152, top + 2, 3, tall, wine)
            text(NAME[m[1]], x + 170, top + 16, 214, font(18), UI.brass)
            text(m[2], x + 169, top + 38, 215, font(font(30):getWidth(m[2]) > 212 and 25 or 30), white)
            text(m[3], x + 170, top + 88, 206, font(16, true), UI.cream)
            if m.spec then
                UI.rect(x + 170, top + 236, 104, 30, wine, 244)
                UI.frame(x + 170, top + 236, 104, 30, UI.brass)
                text("SPEC OPS", x + 170, top + 241, 104, font(17), white, "center")
            end
            UI.rect(x + 2, top + tall + 2, 386, 3, wine)
            local y = top + 306
            for _, r in ipairs({ { "DIFFICULTY", m.hard, HARD[m.hard] }, { "AMERICANS", m.us }, { "WITH YOU", m.with }, { "IF YOU WIN", m.win } }) do
                UI.line(x + 21, y - 6, x + 369, y - 6, rule)
                text(r[1], x + 21, y + 1, 130, font(17), UI.muted)
                text(r[2], x + 120, y, 249, font(18), r[3] or white, "right")
                y = y + 40
            end
            UI.button(x + 22, 587, 346, 47, "TAKE THIS MISSION")
        end
        Chrome.back("BACK TO UNITS")
    end

    -- ------------------------------------------------------------ the pictures
    local real, realButtons = Campaign.draw, Campaign.buttons
    Campaign.buttons = function() end
    menuPage = 6
    T.frames(20)
    T.move(640, 700)
    for i, u in ipairs(D.UNITS) do
        Campaign.draw = function() treePage(u) end
        T.shot(("tree-%d-%s"):format(i, u.id))
    end
    for i = 1, 3 do
        Campaign.draw = function() missionPage(i * 3 - 2) end
        T.shot("missions-" .. i)
    end
    Campaign.draw, Campaign.buttons = real, realButtons
    menuPage = 1
    T.check(#missing == 0, "a picture for every step: " .. table.concat(missing, ", "))
end
