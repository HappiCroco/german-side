-- The mock-up's pages (steps.lua loads this). Numbers and texts are examples, not the mod's.
return function(T)
    local g = love.graphics
    local UI = require("includes/trenchUI")
    local Chrome = require("includes/menuChrome")
    local Menu = require("includes/mainMenu")
    local Campaign = require("includes/campaignBriefing")
    local font, text = UI.font, UI.text
    local steel, white, rule = { 26, 28, 27, 246 }, { 247, 245, 238 }, { 65, 67, 60 }
    local black, wine, dim = { 8, 9, 9 }, { 99, 23, 20 }, { 92, 94, 85 }

    -- ------------------------------------------------------------ the nine units
    local ROLES = { "Rifleman", "Light rifleman", "Gunner", "Medic", "Officer", "Signaller", "Scout", "Sniper",
        "Engineer", "Sapper", "Intelligence", "Commando" }
    local function roles(...)
        local has = { Rifleman = true, ["Light rifleman"] = true, Gunner = true, Medic = true, Officer = true }
        for _, r in ipairs({ ... }) do has[r] = true end
        return has
    end
    local UNITS = {
        { "WEHRMACHT", "axis", day = 12, line = "The normal game. No weakness, no strength.", men = "Normal",
            support = "Radio", spec = "None", roles = roles(unpack(ROLES)) },
        { "VOLKSSTURM", "volks" },
        { "VOLKSGRENADIER", "vg" },
        { "JÄGER", "jager" },
        { "FELDGENDARMERIE", "feld" },
        { "FALLSCHIRMJÄGER", "fj", day = 3 },
        { "LUFTWAFFE", "luft" },
        { "BRANDENBURGER", "frie" },
        { "SS", "ss", line = "Strong men, sent where it is worst. They get spec ops missions too.",
            men = "Tough, good shots", support = "Only from a captured US HQ", spec = "Bunker line, Command post",
            roles = roles() },
    }
    -- the hover cards' portraits (script_cards.lua, script_ssCard.lua), a face each, made as script_names.lua does
    local LOOK = { "wehr", "volks", "vg", "jager", "feld", "fj", "luft", "brand" }
    for i, u in ipairs(UNITS) do
        local w, h = faceBase2:getDimensions()
        local canvas, big, half = g.newCanvas(w, h), g.newCanvas(w * 4, h * 4), g.newCanvas(w * 2, h * 2)
        g.push("all")
        g.origin() g.setScissor() g.setColor(1, 1, 1, 1) g.setBlendMode("alpha")
        g.setCanvas(big) g.clear(0, 0, 0, 0) g.scale(4, 4)
        if LOOK[i] then germanSide.CARDS.draw(LOOK[i]) else germanSide.SS_CARD.draw(1) end
        g.origin() g.setColor(1, 1, 1, 1) g.setBlendMode("alpha", "premultiplied")
        g.setCanvas(half) g.clear(0, 0, 0, 0) g.draw(big, 0, 0, 0, 0.5, 0.5)
        g.setCanvas(canvas) g.clear(0, 0, 0, 0) g.setBlendMode("alpha") g.draw(faceBase2, 0, 0)
        for _, part in ipairs(LOOK[i] and { "eyes", "nose", "mouth" } or {}) do g.draw(_G["face_" .. part .. i], 0, 0) end
        g.setBlendMode("alpha", "premultiplied") g.draw(half, 0, 0, 0, 0.5, 0.5)
        g.pop()
        u.img = g.newImage(canvas:newImageData())
    end

    local function switch(german)
        for i, name in ipairs({ "U.S. ARMY", "GERMANS" }) do
            local on = (i == 2) == german
            local x = 962 + (i - 1) * 140
            UI.rect(x, 20, 140, 38, on and wine or { 32, 34, 32 })
            UI.frame(x, 20, 140, 38, on and UI.brass or UI.edge)
            text(name, x, 28, 140, font(19), on and white or UI.muted, "center")
        end
    end

    local function unitsPage(pick)
        Chrome.header("CAMPAIGN")
        switch(true)
        text("CHOOSE YOUR UNIT", 38, 92, 600, font(30), white)
        for i, u in ipairs(UNITS) do
            local x, y = 38 + (i - 1) % 3 * 246, 138 + math.floor((i - 1) / 3) * 174
            local on = i == pick
            UI.panel(x, y, 234, 162, steel, on and UI.brass or UI.edge)
            if on then UI.fade(x + 2, y + 160, 230, -120, wine, 200) end
            g.setColor(1, 1, 1, 1)
            local s = 2
            Chrome.sprite(u.img, x + (u.day and 14 or 42), y + 5, s)
            text(u[1], x, y + 134, 234, font(19), on and white or UI.cream, "center")
            if u.day then text("DAY " .. u.day, x + 164, y + 58, 64, font(18), UI.brass, "center") end
        end
        local u = UNITS[pick]
        UI.panel(790, 138, 452, 510, steel)
        text(u[1], 812, 152, 410, font(36), white)
        text(u.line, 812, 201, 408, font(17, true), UI.cream)
        local y = 262
        for _, r in ipairs({ { "MEN", u.men }, { "SUPPORT", u.support }, { "SPEC OPS", u.spec } }) do
            UI.line(812, y - 7, 1220, y - 7, rule)
            text(r[1], 812, y, 120, font(18), UI.muted)
            text(r[2], 920, y, 300, font(18), white, "right")
            y = y + 38
        end
        UI.line(812, y - 7, 1220, y - 7, rule)
        text("ROLES", 812, y + 4, 200, font(18), UI.muted)
        for i, r in ipairs(ROLES) do
            local rx, ry = 812 + (i - 1) % 2 * 206, y + 38 + math.floor((i - 1) / 2) * 34
            local has = u.roles[r]
            text(r, rx, ry, 200, font(20), has and white or dim)
            if not has then UI.line(rx, ry + 13, rx + font(20):getWidth(r), ry + 13, dim) end
        end
        Chrome.back()
        UI.button(968, 668, 274, 46, u.day and "CONTINUE THE WAR" or "START THE WAR", "red")
    end

    -- ------------------------------------------------------------ the front: the Americans come from the left
    local PLACES = { { 0, "OMAHA" }, { 0.253, "BREST" }, { 0.488, "RHINE" }, { 0.696, "COLOGNE" }, { 1, "BERLIN" } }
    local function smallFront(at, place)
        text("THE FRONT", 868, 14, 205, font(17), UI.muted)
        text(place, 1040, 14, 202, font(17), white, "right")
        UI.rect(868, 43, 374, 11, black)
        UI.rect(868, 43, 374, 11, UI.brass)
        UI.rect(868, 43, math.floor(374 * at), 11, UI.red)
        UI.rect(868 + math.floor(374 * at) - 2, 37, 4, 23, white)
    end

    local HARD = { EASY = { 150, 190, 120 }, NORMAL = UI.brass, HARD = UI.rust, ["VERY HARD"] = { 235, 84, 62 } }
    local function warPage(w)
        Chrome.header("CAMPAIGN")
        text(w.unit, 484, 23, 220, font(24), white)
        text("DAY " .. w.day, 700, 26, 126, font(20), UI.brass, "right")
        UI.line(847, 17, 847, 57, rule)
        smallFront(w.at, w.place)
        for i, m in ipairs(w.offers) do
            local x = 38 + (i - 1) * 407
            local hot = i == w.hot
            UI.panel(x, 102, 390, 548, steel, hot and UI.brass or UI.edge)
            local iw, ih = m.img:getDimensions()
            -- the photo in a column on the left, as on the game's own briefing (they are narrow pictures)
            local s = math.max(150 / iw, 276 / ih)
            g.setScissor(x + 2, 104, 150, 276)
            Chrome.photo(m.img, x + 2 - (iw * s - 150) * (m.fx or 0.5), 104 - (ih * s - 276) * (m.fy or 0.4), s, 0.96)
            g.setScissor()
            UI.rect(x + 152, 104, 3, 276, hot and UI.brass or wine)
            text(m.place, x + 170, 118, 210, font(18), UI.brass)
            text(m[1], x + 169, 140, 215, font(30), white)
            text(m.what, x + 170, 190, 206, font(16, true), UI.cream)
            if m.spec then
                UI.rect(x + 170, 338, 104, 30, wine, 244)
                UI.frame(x + 170, 338, 104, 30, UI.brass)
                text("SPEC OPS", x + 170, 343, 104, font(17), white, "center")
            end
            UI.rect(x + 2, 380, 386, 3, hot and UI.brass or wine)
            local y = 408
            for _, r in ipairs({ { "DIFFICULTY", m.hard, HARD[m.hard] }, { "AMERICANS", m.us }, { "WITH YOU", m.with },
                { "IF YOU WIN", m.win } }) do
                UI.line(x + 21, y - 6, x + 369, y - 6, rule)
                text(r[1], x + 21, y + 1, 130, font(17), UI.muted)
                text(r[2], x + 130, y, 239, font(18), r[3] or white, "right")
                y = y + 40
            end
            local f = hot and "red" or nil
            UI.button(x + 22, 587, 346, 47, "TAKE THIS MISSION", f)
        end
        Chrome.back("BACK TO UNITS")
    end

    local function photo(n) return g.newImage("ui/" .. n) end
    local WEHR = { unit = "WEHRMACHT", day = 12, at = 0.09, place = "AT ST-LO", hot = 1, offers = {
        { "REARGUARD", place = "HEDGEROWS", img = photo("briefing_4.png"), fy = 0.75, hard = "NORMAL",
            what = "Hold the line for ten minutes, then get out.", us = "About 14", with = "6 Wehrmacht",
            win = "The front holds" },
        { "COUNTERATTACK", place = "ST-LO", img = photo("briefing_8.png"), fy = 0.6, hard = "HARD",
            what = "Attack beside your own tank and take the road back.", us = "About 16, 1 Sherman",
            with = "4 Wehrmacht, 1 Panzer IV", win = "Push them back" },
        { "BREAKOUT", place = "VIRE", img = photo("squadLostPic.png"), fy = 0.4, hard = "EASY",
            what = "You are cut off. Reach the far side with every man you can.", us = "About 10",
            with = "4 Volksgrenadiers", win = "They gain less ground" },
    } }
    local SS = { unit = "SS", day = 27, at = 0.33, place = "AT AACHEN", hot = 2, offers = {
        { "REARGUARD", place = "AACHEN", img = photo("specialEvent_Aachen.png"), fy = 0.75, hard = "NORMAL",
            what = "Hold the line for ten minutes, then get out.", us = "About 18", with = "6 Volksgrenadiers",
            win = "The front holds" },
        { "BUNKER LINE", spec = true, place = "SIEGFRIED LINE", img = photo("briefing_13.png"), fy = 0.12,
            hard = "VERY HARD", what = "Break through wire, mines, a trench and two bunkers. Find the weak spot.",
            us = "About 20, dug in", with = "Nobody", win = "Push them far back" },
        { "COMMAND POST", spec = true, place = "HURTGEN FOREST", img = photo("briefing_11.png"), fy = 0.8,
            hard = "HARD", what = "Take the American HQ and hold the tent. Then you can call support from it.",
            us = "About 15, 2 machine guns", with = "Nobody", win = "Push them back" },
    } }

    -- ------------------------------------------------------------ the main menu's own strip
    local function menuStrip()
        UI.star(48, 118, 10, UI.brass)
        text("WEHRMACHT", 66, 107, 340, font(18), UI.brass)
        text("ST-LO", 38, 129, 430, font(42), white)
        text("DAY 12", 39, 188, 170, font(20), white)
        local left, y, width = 478, 166, 723
        local pos = math.floor(left + 0.09 * width)
        UI.rect(left - 3, y - 6, width + 6, 13, black, 215)
        UI.rect(left, y - 2, width, 5, UI.brass)
        UI.rect(left, y - 2, pos - left, 5, UI.red)
        for _, p in ipairs(PLACES) do
            local x = math.floor(left + p[1] * width + 0.5)
            local lost = x < pos
            UI.color(black) g.circle("fill", x, y, 8)
            UI.color(lost and UI.rust or UI.brass) g.circle("fill", x, y, 4)
            text(p[2], x - 55, y + 17, 110, font(18), lost and UI.rust or UI.brass, "center")
        end
        UI.rect(pos - 2, y - 14, 4, 29, white)
        UI.rect(pos - 63, y - 54, 126, 32, wine)
        UI.frame(pos - 63, y - 54, 126, 32, { 184, 77, 55 })
        text("THE FRONT", pos - 63, y - 49, 126, font(18), white, "center")
        UI.color(UI.brass)
        g.polygon("fill", pos - 6, y - 22, pos + 6, y - 22, pos, y - 15)
    end

    -- (the game's own draw may sit under a mod's wrapper: look through the functions it holds)
    local function upvalue(fn, name, value, seen)
        seen = seen or {}
        if seen[fn] then return nil end
        seen[fn] = true
        local inner = {}
        for i = 1, 60 do
            local n, v = debug.getupvalue(fn, i)
            if not n then break end
            if n == name and debug.getinfo(fn, "S").source:find("mainMenu", 1, true) then
                if value ~= nil then debug.setupvalue(fn, i, value) end
                return v
            end
            if type(v) == "function" then inner[#inner + 1] = v end
        end
        for _, f in ipairs(inner) do
            local v = upvalue(f, name, value, seen)
            if v then return v end
        end
    end

    menuPage = 1
    T.frames(30)
    local wasStrip = upvalue(Menu.draw, "campaign", menuStrip)
    assert(wasStrip, "the menu's strip")
    jit.flush() -- (compiled code keeps the old function)
    local modes = upvalue(Menu.draw, "modes")
    local sub = modes[1].sub
    modes[1].sub = "Hold them as long as you can."
    T.move(180, 420)
    T.seconds(0.6)
    T.shot("1-main-menu")
    modes[1].sub = sub
    upvalue(Menu.draw, "campaign", wasStrip)

    local real, realButtons = Campaign.draw, Campaign.buttons
    Campaign.buttons = function() end
    menuPage = 6
    T.move(640, 700)
    for _, p in ipairs({ { "2-unit-wehrmacht", unitsPage, 1 }, { "3-unit-ss", unitsPage, 9 },
        { "4-missions-wehrmacht", warPage, WEHR }, { "5-missions-ss", warPage, SS } }) do
        Campaign.draw = function() p[2](p[3]) end
        T.shot(p[1])
    end
    Campaign.draw, Campaign.buttons = real, realButtons
    menuPage = 1
end
