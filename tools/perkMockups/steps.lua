-- Mock-ups of a doctrine page that isn't symmetrical (owner, 2026-12-29: "it's beautiful, right? But ... whenever I want to add one perk, I need to add 300
-- more to make everything symmetrical", "something along the lines of Payday 2, but that is linear, and it doesn't allow like the crisscross").
-- Pictures only: nothing here is in the mod. The real page, the real steps and pictures; only where the steps stand is new.
--   A  honeycomb   a step can be learned if it touches one you have. No lines: a new one goes on any free edge, by itself (place() below)
--   B  roads       today's map with roads of any length
--   C  columns     like Payday 2: each topic a column, points in it open the next row
-- Run with the co-op mod's screen test: MODS=german-side STEPS=perks STEPS_FILE=<this file> QM_DUMP=<build.py's folder> SHOTS_TO=<Pictures/german-side>
return function(T)
    T.ORDER[#T.ORDER + 1] = "perks"
    function T.STEPS.perks()
        local G = germanSide
        local W, P, Doc, M = G.war, G.warPages, G.doctrine, G.DOCTRINE
        local UI, g = require("includes/trenchUI"), love.graphics
        local Page = P.doctrine
        local EVERY, OWN = Page.EVERYBODY, Page.OWN
        T.clickOn("gsWarSide_german")
        T.rested()
        T.clickOn("menu_campaign")
        T.rested()
        if P.view ~= "units" then T.clickOn("menu_back") T.rested() end
        T.clickOn("gsWarUnit_wehr")
        T.clickOn("gsWarStart")
        T.rested()
        local war = player.gsWar
        war.day = 24
        local HAVE = { "GOOD BOOTS", "DIG IN", "SPREAD OUT", "SPARE MAGAZINES", "RAPID FIRE", "FIELD POST", "STICK GRENADES", "FULL POCKETS", "DRILL", "SMOKE", "FRESH CLIP", "KEEP LOW", "PANZERFAUST",
            "GOOD ENGINES", "SIDE BY SIDE", "GOOD LOADERS" }
        Doc.book(player).has, Doc.book(player).earned = {}, 41
        for _, n in ipairs(HAVE) do Doc.book(player).has[n] = true end
        P.show("doctrine")
        Page.open()
        T.frames(4)

        local map = Doc.mapOf(player)
        local icons = {}
        local function icon(spec, cx, cy, size, a)
            if icons[spec] == nil then
                local name, zoom = spec:match("^([^:]+):?([%d.]*)$")
                if name:sub(1, 1) == "@" then name = "gsDoc_" .. name:sub(2) end
                local ok, img = pcall(function()
                    local own = rawget(_G, name)
                    if own and (name:find("Icon") or name:find("^perk_") or name:find("^spec_") or name:find("_skill_%d$") or name == "tobrukBuild") then return own end
                    return G.icon(name) or G.pictureIcon(name, tonumber(zoom))
                end)
                icons[spec] = ok and img or false
            end
            local img = icons[spec]
            if not img then return end
            local w, h = img:getDimensions()
            local s = size / math.max(w, h)
            g.push("all")
            if img:typeOf("Canvas") then g.setBlendMode("alpha", "premultiplied") g.setColor(a, a, a, a) else g.setColor(1, 1, 1, a) end
            g.draw(img, cx, cy, 0, s, s, w / 2, h / 2)
            g.pop()
        end

        -- ---------------------------------------------------------------- the topics: any number of steps each
        local topics = {}
        for _, gr in ipairs(M.GENERIC) do
            local t = { name = gr.name, at = gr.at, own = false }
            for _, s in ipairs(gr) do t[#t + 1] = map.byName[s[1]] end
            topics[#topics + 1] = t
        end
        local unit = map.unit
        local sides = { 180, 270, 0, 90 }
        for b = 1, 4 do
            local t = { name = unit[b][1], at = sides[b], own = true }
            for i = 2, #unit[b] do t[#t + 1] = map.byName[unit[b][i][1]] end
            t[#t + 1] = map.byName[unit[4 + b][1]] -- (a step between two branches belongs to one of them now)
            topics[#topics + 1] = t
        end
        local function new(name, does, pic, kind) return { name = name, does = does, icon = pic, kind = kind or "on", cost = 2, new = true, from = {} } end
        local ADDED = {
            { 5, new("SHOELACES", "Your men get up from the ground twice as fast.", "loot_sock:1.2") },
            { 12, new("TOW ROPE", "Your tank pulls a broken one out of the fire.", "loot_toolBox:1.3", "act") },
            { 6, new("BAYONETS", "They win a fight hand to hand twice as often.", "loot_dagger:1.3") },
        }

        -- ---------------------------------------------------------------- A: where each step goes, by itself
        local SIZE = 76
        local AROUND = { { 1, 0 }, { 0, 1 }, { -1, 1 }, { -1, 0 }, { 0, -1 }, { 1, -1 } }
        local function key(q, r) return q .. "," .. r end
        local function spot(q, r) return SIZE * math.sqrt(3) * (q + r / 2), SIZE * 1.5 * r end
        local cells, order
        local function put(n, q, r, t) n.q, n.r, n.topic = q, r, t n.x, n.y = spot(q, r) cells[key(q, r)] = n order[#order + 1] = n end
        -- the free cell that touches the topic (its first: anything there is) and lies best on the topic's way out
        local function place(n, t)
            local best, bq, br
            local dx, dy = math.cos(math.rad(t.at)), math.sin(math.rad(t.at))
            for pass = 1, 2 do if pass == 1 or not best then for _, o in ipairs(order) do
                if pass == 2 or #t.placed == 0 and (o == map.root or t.own and not o.topic.own) or o.topic == t then
                    for _, a in ipairs(AROUND) do
                        local q, r = o.q + a[1], o.r + a[2]
                        if not cells[key(q, r)] then
                            local x, y = spot(q, r)
                            local along, off = x * dx + y * dy, math.abs(-x * dy + y * dx)
                            local mates = 0 -- (a topic stays together: a cell with more of its own round it is better)
                            for _, b in ipairs(AROUND) do local c = cells[key(q + b[1], r + b[2])] if c and c.topic == t then mates = mates + 1 end end
                            local n_ = along * (t.own and 0.85 or 0.8) + off * (t.own and 0.95 or 1.5) - (along < 0 and along * 3 or 0) - mates * 62
                            if not best or n_ < best then best, bq, br = n_, q, r end
                        end
                    end
                end
            end end end
            put(n, bq, br, t)
            t.placed[#t.placed + 1] = n
        end
        local function layout(more)
            cells, order = {}, {}
            put(map.root, 0, 0, { own = true })
            for _, t in ipairs(topics) do t.placed = {} end
            for own = 0, 1 do for k = 1, 12 do for _, t in ipairs(topics) do if (t.own and 1 or 0) == own and t[k] then place(t[k], t) end end end end
            for _, a in ipairs(more or {}) do place(a[2], topics[a[1]]) end -- (one that is added later moves none of the others)
        end
        local function learned(n) return n == map.root or Doc.book(player).has[n.name] == true end
        local function state(n)
            if learned(n) then return "on" end
            for _, a in ipairs(AROUND) do local o = cells[key(n.q + a[1], n.r + a[2])] if o and learned(o) then return "open" end end
            return "far"
        end
        local function hexagon(x, y, r) local p = {} for k = 0, 5 do p[#p + 1] = x + math.cos(math.rad(60 * k - 30)) * r p[#p + 1] = y + math.sin(math.rad(60 * k - 30)) * r end return p end

        local paper = g.newImage("ui/menuMap.png")
        paper:setWrap("mirroredrepeat", "mirroredrepeat")
        local pw, ph = paper:getDimensions()
        local sheet = g.newQuad(0, 0, pw * 5, ph * 5, pw, ph)
        local view = Page.view
        local left = 6
        local function drawHoneycomb()
            local z = view.zoom
            for _, area in ipairs(view.pick and { { 196, 80, 806, 590 }, { 1000, 520, 280, 150 }, { 0, 80, 14, 590 } } or { { 196, 80, 1084, 590 }, { 0, 80, 14, 590 } }) do
                g.push("all")
                g.setScissor(unpack(area))
                UI.rect(0, 80, 1280, 640, { 16, 18, 15 })
                g.setColor(0.5, 0.49, 0.43, 1)
                g.draw(paper, sheet, 640 - view.x * z, 400 - view.y * z, 0, z * 2.4, z * 2.4, pw * 2.5, ph * 2.5)
                g.setLineStyle("smooth")
                local function screen(n) return 640 + (n.x - view.x) * z, 400 + (n.y - view.y) * z end
                for _, n in ipairs(order) do -- the ground of its topic
                    local x, y = screen(n)
                    UI.color({ 9, 10, 9 }, 230) g.polygon("fill", hexagon(x, y + 3 * z, SIZE * z * 1.03))
                end
                for _, n in ipairs(order) do
                    local x, y = screen(n)
                    local s, hue = state(n), n.topic.own and OWN or EVERY
                    if n == map.root then hue = { on = { 92, 70, 34 }, rim = UI.brass } end
                    UI.color(s == "on" and hue.on or s == "open" and hue.open or hue.far, 255)
                    g.polygon("fill", hexagon(x, y, SIZE * z * 0.955))
                    g.setLineWidth((s == "on" and 3 or s == "open" and 2 or 1) * math.max(0.7, z))
                    UI.color(n.new and UI.brass or n == view.pick and UI.brass or s == "on" and { 247, 245, 238 } or s == "open" and hue.rim or hue.dull, s == "far" and not n.new and 110 or 255)
                    g.polygon("line", hexagon(x, y, SIZE * z * (s == "on" and 0.91 or 0.93)))
                    if n.kind == "act" and z > 0.4 then UI.color(s == "on" and { 247, 245, 238 } or hue.rim or UI.brass, s == "far" and 120 or 230) g.setLineWidth(1.2) g.rectangle("line", x - 27 * z, y - 48 * z, 54 * z, 54 * z, 5) end
                    icon(n.icon, x, y - 21 * z, 46 * z, s == "far" and 0.62 or 1)
                    if z >= 0.62 then
                        local f = UI.font(math.max(10, math.floor(15.5 * z)))
                        local _, lines = f:getWrap(n.name, 112 * z)
                        UI.text(n.name, x - 58 * z, y + (#lines > 1 and 10 or 17) * z, 116 * z, f, s == "far" and { 168, 167, 148 } or s == "on" and { 247, 245, 238 } or UI.cream, "center")
                        if s ~= "on" and n.cost and n.cost > 0 then UI.text(n.cost, x - 20, y + 47 * z, 40, UI.font(math.max(9, math.floor(14 * z))), s == "open" and UI.brass or { 128, 129, 117 }, "center") end
                    end
                    if n.new then
                        local f = UI.font(math.max(11, math.floor(15 * z)))
                        UI.rect(x - 22, y - SIZE * z - 5, 44, 19, { 99, 23, 20 }) UI.text("NEW", x - 22, y - SIZE * z - 4, 44, f, { 247, 245, 238 }, "center")
                    end
                end
                -- a thick border where one topic ends and another begins
                g.setLineWidth(math.max(2, 5 * z))
                for _, n in ipairs(order) do
                    local x, y = screen(n)
                    local p = hexagon(x, y, SIZE * z)
                    for k = 1, 6 do
                        local a = AROUND[({ 1, 2, 3, 4, 5, 6 })[k]]
                        local o = cells[key(n.q + a[1], n.r + a[2])]
                        if not o or o.topic ~= n.topic then
                            local i, j = k * 2 - 1, (k % 6) * 2 + 1
                            UI.color(n.topic.own and { 170, 128, 76 } or { 104, 124, 88 }, 210)
                            g.line(p[i], p[i + 1], p[j], p[j + 1])
                        end
                    end
                end
                for _, t in ipairs(topics) do -- its name on its outer edge
                    local dx, dy = math.cos(math.rad(t.at)), math.sin(math.rad(t.at))
                    if t.own then -- (outside of everything, beside its own)
                        local cx, cy, far = 0, 0, -1e9
                        for _, n in ipairs(t.placed) do cx, cy = cx + n.x / #t.placed, cy + n.y / #t.placed end
                        for _, n in ipairs(order) do
                            local along, off = n.x * dx + n.y * dy, math.abs(-(n.x - cx) * dy + (n.y - cy) * dx)
                            if off < (math.abs(dy) > 0.5 and 190 or 60) then far = math.max(far, along) end
                        end
                        local wide = math.abs(dx) > 0.5 and 78 + 95 / z or 78 + 24 / z
                        local x, y = 640 + ((math.abs(dx) > 0.5 and dx * (far + wide) or cx) - view.x) * z, 400 + ((math.abs(dy) > 0.5 and dy * (far + wide) or cy) - view.y) * z
                        for _, o in ipairs({ { -2, 0 }, { 2, 0 }, { 0, -2 }, { 0, 2 } }) do UI.text(t.name, x - 200 + o[1], y - 14 + o[2], 400, UI.font(26), { 9, 10, 9 }, "center") end
                        UI.text(t.name, x - 200, y - 14, 400, UI.font(26), OWN.words, "center")
                    end
                end
                g.setScissor()
                g.pop()
            end
        end

        local real = Page.draw
        local draw = nil
        local keepNodes = map.nodes
        local bare = { groups = {}, regions = {}, branch = {} } -- (the page without its map, while ours is drawn over it)
        Page.draw = function(...)
            if draw ~= drawHoneycomb then real(...) if draw then draw() end return end
            local was, c, r = {}, Doc.CIRCLE, Doc.RING
            for k, v in pairs(bare) do was[k], map[k] = map[k], v end
            Doc.CIRCLE, Doc.RING = 0, 0
            local away = {} -- (the steps still count for the points; where they stand is out of the picture)
            for _, n in ipairs(map.nodes) do away[n] = { n.x, n.y } n.x, n.y = 1e6, 1e6 end
            real(...)
            for n, at in pairs(away) do n.x, n.y = at[1], at[2] end
            for k, v in pairs(was) do map[k] = v end
            Doc.CIRCLE, Doc.RING = c, r
            draw()
            UI.rect(18, 576, 174, 88, { 20, 22, 20 }) -- the small map, the same shape
            for _, n in ipairs(order) do
                local s = state(n)
                UI.color(n == map.root and UI.brass or s == "on" and { 247, 245, 238 } or n.topic.own and OWN.dull or EVERY.dull, s == "far" and 150 or 255)
                g.polygon("fill", hexagon(105 + n.x * 0.062, 620 + n.y * 0.062, 4.3))
            end
            UI.color({ 247, 245, 238 })
            g.rectangle("line", 105 + (view.x - 400 / view.zoom) * 0.062, 620 + (view.y - 295 / view.zoom) * 0.062, 800 / view.zoom * 0.062, 590 / view.zoom * 0.062)
        end
        local keepC, keepR = Doc.CIRCLE, Doc.RING
        local keepState = Doc.state
        local function look(x, y, zoom, pick) view.x, view.y, view.zoom, view.pick = x, y, zoom, pick end

        T.move(640, 690)
        layout()
        map.nodes = order
        Doc.state = function(n, p) return n.q and state(n) or keepState(n, p) end
        draw = drawHoneycomb
        look(150, 40, 0.98, map.byName["TANK, HERE!"])
        T.frames(3)
        T.shot("perks_A_honeycomb")
        look(-60, 105, 0.42, nil)
        T.frames(3)
        T.shot("perks_A_whole")
        layout(ADDED)
        map.nodes = order
        look(-60, 105, 0.42, nil)
        T.frames(3)
        T.shot("perks_A_three_added")

        -- ---------------------------------------------------------------- B: today's page, roads of any length
        draw = nil
        Doc.state = keepState
        for _, n in ipairs(keepNodes) do n.keep = n.from n.from = {} end
        local all = { map.root }
        map.root.x, map.root.y = 0, 0
        local function noise(i) return math.sin(i * 12.9898) * 43758.5453 % 1 end
        local seed = 0
        for ti, t in ipairs(topics) do
            local a0, start = t.at + (t.own and 11 or -4), t.own and 700 or 215
            local list = {}
            for _, n in ipairs(t) do list[#list + 1] = n end
            if ti == 5 then list[#list + 1] = ADDED[1][2] end
            for k, n in ipairs(list) do
                seed = seed + 1
                local d = start + (k - 1) * (t.own and 92 or 118) + noise(seed) * 40
                local a = math.rad(a0 + math.sin(k * 1.9 + ti) * (t.own and 13 or 15) * 215 / math.max(215, d * 0.62))
                n.x, n.y = math.cos(a) * d, math.sin(a) * d
                n.from = { k == 1 and (t.own and topics[1].last or map.root) or list[k - 1] }
                n.kind, n.built = n.kind, true
                if k == 1 and t.own then -- (it leaves from the nearest road)
                    local best
                    for _, o in ipairs(all) do if o ~= map.root and not o.own then local far = (o.x - n.x) ^ 2 + (o.y - n.y) ^ 2 if not best or far < best then best, n.from = far, { o } end end end
                end
                all[#all + 1] = n
            end
        end
        for i, a in ipairs(all) do -- the crisscross: a side road to a neighbour that is close enough
            if a ~= map.root and noise(i * 7) > 0.35 then
                for j = i + 1, #all do
                    local b = all[j]
                    local far = math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
                    if far > 60 and far < 172 and b.from[1] ~= a and a.from[1] ~= b and #b.from < 2 then b.from[#b.from + 1] = a break end
                end
            end
        end
        map.nodes = all
        Doc.CIRCLE, Doc.RING = 0, 0
        local keepGroups, keepRegions, keepBranch = map.groups, map.regions, map.branch
        map.groups, map.branch, map.regions = {}, {}, {}
        for _, t in ipairs(topics) do if t.own then map.regions[#map.regions + 1] = { t.name, math.cos(math.rad(t.at - 14)) * 1190, math.sin(math.rad(t.at - 14)) * 1190 } end end
        look(120, 40, 0.68, map.byName["TANK, HERE!"])
        T.frames(3)
        T.shot("perks_B_roads")

        -- ---------------------------------------------------------------- C: columns
        map.groups, map.branch, map.regions, map.nodes = keepGroups, keepBranch, keepRegions, { map.root }
        view.pick = map.byName["TANK, HERE!"]
        draw = function()
            g.push("all")
            UI.rect(196, 80, 806, 590, { 16, 18, 15 })
            UI.rect(1000, 520, 280, 150, { 16, 18, 15 })
            local list = { topics[5], topics[6], topics[3], topics[9], topics[11], topics[12] }
            local NEED = { 0, 3, 8, 14 }
            for c, t in ipairs(list) do
                local x, hue = 204 + (c - 1) * 132, t.own and OWN or EVERY
                UI.panel(x, 92, 126, 570, { 26, 28, 27, 252 })
                UI.rect(x + 2, 94, 122, 40, hue.on)
                local f = UI.font(17):getWidth(t.name) > 116 and UI.font(13) or UI.font(17)
                UI.text(t.name, x, 104, 126, f, { 247, 245, 238 }, "center")
                local spent = 0
                for _, n in ipairs(t) do if Doc.book(player).has[n.name] then spent = spent + n.cost end end
                UI.text(spent .. " points in it", x, 138, 126, UI.font(13, true), hue.words, "center")
                local rows = { {}, {}, {}, {} }
                for i, n in ipairs(t) do local r = i <= 2 and 1 or i <= 4 and 2 or i <= 7 and 3 or 4 table.insert(rows[r], n) end
                for r = 1, 4 do
                    local y = 162 + (r - 1) * 124
                    local open = spent >= NEED[r]
                    UI.line(x + 10, y, x + 116, y, { 65, 67, 60 })
                    UI.text(r == 1 and "OPEN" or open and "OPEN" or NEED[r] - spent .. " MORE POINTS", x, y + 3, 126, UI.font(12), open and hue.words or { 128, 129, 117 }, "center")
                    for i, n in ipairs(rows[r]) do
                        local many = #rows[r]
                        local cx = x + 63 + (i - (many + 1) / 2) * (many > 2 and 39 or 54)
                        local has = Doc.book(player).has[n.name]
                        local rad = many > 2 and 17 or 22
                        UI.color({ 9, 10, 9 }) g.circle("fill", cx, y + 45, rad + 4)
                        UI.color(has and hue.on or open and hue.open or hue.far) g.circle("fill", cx, y + 45, rad + 2)
                        g.setLineWidth(has and 2.5 or 1.5)
                        UI.color(has and { 247, 245, 238 } or open and hue.rim or hue.dull) g.circle("line", cx, y + 45, rad + 2)
                        icon(n.icon, cx, y + 45, rad * 1.75, (has or open) and 1 or 0.5)
                        local name = UI.font(many > 2 and 9 or 11)
                        UI.text(n.name, cx - (many > 2 and 20 or 28), y + 71 + (many > 2 and (i % 2) * 1 or 0), many > 2 and 40 or 56, name, has and { 247, 245, 238 } or open and UI.cream or { 128, 129, 117 }, "center")
                    end
                end
            end
            g.pop()
        end
        T.frames(3)
        T.shot("perks_C_columns")
        Page.draw, Doc.CIRCLE, Doc.RING, Doc.state = real, keepC, keepR, keepState
    end
end
