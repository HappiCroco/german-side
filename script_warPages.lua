-- =========================================================
-- germanSide: the German war's pages (script_war.lua), agreed with the owner from pictures
-- (tools/campaignPreview, 2026-12-23): CHOOSE YOUR UNIT, the three missions, and the game's own
-- briefing after them. All three are the game's Campaign page (menuPage 6): includes/campaignBriefing
-- is one table the main menu asks for buttons, drawing and clicks, so these stand in front of it.
-- The U.S. ARMY / GERMANS switch is on the main menu; the pages share a bar of tabs.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war
local P = { view = "units", pick = nil, since = 0 }
G.warPages = P

local UI = require("includes/trenchUI")
local Chrome = require("includes/menuChrome")
local Campaign = require("includes/campaignBriefing")
local g = love.graphics
local font, text, inside = UI.font, UI.text, UI.inside
local steel, white, rule = { 26, 28, 27, 246 }, { 247, 245, 238 }, { 65, 67, 60 }
local black, wine, dim = { 8, 9, 9 }, { 99, 23, 20 }, { 92, 94, 85 }
local LEVEL_COLOURS = { { 150, 190, 120 }, UI.brass, UI.rust, { 235, 84, 62 }, { 214, 60, 140 }, { 170, 100, 235 } }

local function register(x, y, w, h, id)
    buttons[#buttons + 1] = Button.new(x, y, w, h, id, "active", true, "")
end

local function ours() return menuPage == 6 and W.on() end

local function show(view)
    P.view, P.since = view, love.timer.getTime()
    buttons = {}
end
P.show = show

-- ---------------------------------------------------------------- the switch
-- At the bottom right of the main menu, under QUIT: the side you play, Campaign and Classic both.
local SIDES = { { "us", "U.S. ARMY" }, { "german", "GERMANS" } }
local function switchBox(i) return 962 + (i - 1) * 140, 674, 140, 34 end
local function switch(draw)
    local german = G.campaignSide() == "german"
    for i, side in ipairs(SIDES) do
        local x, y, w, h = switchBox(i)
        local on = (side[1] == "german") == german
        if draw then
            local hot = not on and inside(x, y, w, h)
            UI.rect(x, y, w, h, on and wine or { 32, 34, 32 })
            UI.frame(x, y, w, h, (on or hot) and UI.brass or UI.edge)
            local f = font(19)
            text(side[2], x, y + (h - f:getHeight()) / 2, w, f, (on or hot) and white or UI.muted, "center")
        else
            register(x, y, w, h, "gsWarSide_" .. side[1])
        end
    end
end

function P.side(which)
    if not G.canChooseCampaign() or G.campaignSide() == which and G.chosenSide() == which then return false end
    if not G.chooseCampaign(which) then return false end
    G.choose(which, true) -- (Classic: script_side.lua)
    G.menuSide = which -- (the co-op's switch follows)
    player.gsOneSide = 1
    P.pick = player.gsUnit or "wehr"
end

-- ---------------------------------------------------------------- the tabs
-- While a German war is on, its pages are one place: the game's own Squad, Career and Options under the
-- same bar as the missions, as the co-op's Multiplayer pages are (owner, 2026-12-24).
-- (DOCTRINE is a view of the campaign page: script_doctrinePage.lua)
local TABS = { { "campaign", "CAMPAIGN", { [6] = true } }, { "doctrine", "DOCTRINE", {} }, { "squad", "SQUAD", { [3] = true } },
    { "career", "CAREER", { [2] = true, [7] = true } }, { "options", "OPTIONS", { [8] = true } } }

local function tabbed()
    return type(player) == "table" and player.gameState ~= 0 and (menuPage == 6 or menuPage == 3 or menuPage == 2 or menuPage == 7 or menuPage == 8)
        and W.on() and W.started(player)
end

local function tabRects()
    local x, out = 296, {}
    for i, t in ipairs(TABS) do
        local w = font(20):getWidth(t[2]) + 40
        out[i] = { id = t[1], label = t[2], on = t[3][menuPage], x = x, w = w }
        if menuPage == 6 and P.view == "doctrine" then out[i].on = t[1] == "doctrine" end
        x = x + w
    end
    return out
end

-- a command ability waiting to be chosen (on the Career page)
local function abilityWaits() return (tonumber(player.skillCredit) or 0) > 0 and availableSkillSlot() ~= nil end

function P.tab(id)
    changeName = 0 -- (a soldier's name being typed stays as it was)
    if id == "campaign" then
        if menuPage ~= 6 then menu_campaignButton() elseif P.view == "doctrine" or P.view == "stars" then P.open() end
    elseif id == "doctrine" then
        if menuPage ~= 6 then menu_campaignButton() end
        P.doctrine.open()
        show("doctrine")
    else
        _G["menu_" .. id .. "Button"]()
    end
    P.since = love.timer.getTime()
    buttons = {}
end

-- ---------------------------------------------------------------- the units
local pictures = {}
-- the hover cards' portraits (script_cards.lua, script_ssCard.lua), a face each
local function portrait(i, unit)
    if pictures[unit.id] ~= nil then return pictures[unit.id] end
    local ok, img = pcall(function()
        local w, h = faceBase2:getDimensions()
        local canvas, big, half = g.newCanvas(w, h), g.newCanvas(w * 4, h * 4), g.newCanvas(w * 2, h * 2)
        g.push("all")
        g.origin() g.setScissor() g.setColor(1, 1, 1, 1) g.setBlendMode("alpha")
        g.setCanvas(big) g.clear(0, 0, 0, 0) g.scale(4, 4)
        if unit.id == "ss" then G.SS_CARD.draw(1) else G.CARDS.draw(unit.id) end
        g.origin() g.setColor(1, 1, 1, 1) g.setBlendMode("alpha", "premultiplied")
        g.setCanvas(half) g.clear(0, 0, 0, 0) g.draw(big, 0, 0, 0, 0.5, 0.5)
        g.setCanvas(canvas) g.clear(0, 0, 0, 0) g.setBlendMode("alpha") g.draw(faceBase2, 0, 0)
        if unit.id ~= "ss" then
            for _, part in ipairs({ "eyes", "nose", "mouth" }) do g.draw(_G["face_" .. part .. i], 0, 0) end
        end
        g.setBlendMode("alpha", "premultiplied") g.draw(half, 0, 0, 0, 0.5, 0.5)
        g.pop()
        return g.newImage(canvas:newImageData())
    end)
    if not ok then print("[germanSide] portrait: " .. tostring(img)) end
    pictures[unit.id] = ok and img or false
    return pictures[unit.id]
end
function P.portrait(id) for i, u in ipairs(W.UNITS) do if u.id == id then return portrait(i, u) end end end

-- that unit's war, open or packed away; nil if it has none
local function warOf(id)
    if (player.gsUnit or "wehr") == id then return W.started(player) and player or nil end
    return player.gsWars and player.gsWars[id] or nil
end

local function tile(i) return 38 + (i - 1) % 3 * 246, 138 + math.floor((i - 1) / 3) * 174, 234, 162 end

function P.tiles(fn) -- fn(unit id, x, y, w, h)
    for i, u in ipairs(W.UNITS) do fn(u.id, tile(i)) end
end

-- The nine tiles and the picked one's sheet. tag(id): the gold words beside a portrait, or nil; coop: on the
-- co-op's page (script_coopWar.lua).
function P.drawUnits(pick, tag, coop)
    for i, u in ipairs(W.UNITS) do
        local x, y, w, h = tile(i)
        local on, war = u.id == pick, tag(u.id)
        UI.panel(x, y, w, h, steel, (on or inside(x, y, w, h)) and UI.brass or UI.edge)
        if on then UI.fade(x + 2, y + h - 2, w - 4, -120, wine, 200) end
        g.setColor(1, 1, 1, 1)
        local img = portrait(i, u)
        if img then Chrome.sprite(img, x + (war and 14 or 42), y + 5, 2) end
        text(u.name, x, y + 134, w, font(19), on and white or UI.cream, "center")
        if war then text(war, x + 164, y + 58, 68, font(18), UI.brass, "center") end
    end
    local u = W.UNIT[pick]
    UI.panel(790, 138, 452, 510, steel)
    text(u.name, 812, 152, 410, font(36), white)
    text(coop and u.coopLine or u.line, 812, 201, 408, font(17, true), UI.cream)
    local spec = {}
    for _, kind in ipairs(u.spec or {}) do spec[#spec + 1] = W.TYPES[kind].name:sub(1, 1) .. W.TYPES[kind].name:sub(2):lower() end
    local y = 262
    local rows = { { "MEN", u.men }, { "SUPPORT", u.support }, { "SPECIAL", #spec > 0 and table.concat(spec, ", ") or "None" } }
    for _, r in ipairs(rows) do
        UI.line(812, y - 7, 1220, y - 7, rule)
        text(r[1], 812, y, 120, font(18), UI.muted)
        text(r[2], 920, y, 300, font(18), white, "right")
        y = y + 38
    end
    UI.line(812, y - 7, 1220, y - 7, rule)
    text("ROLES", 812, y + 4, 200, font(18), UI.muted)
    for i, r in ipairs(W.ROLES) do
        local rx, ry = 812 + (i - 1) % 2 * 206, y + 38 + math.floor((i - 1) / 2) * 34
        local has = u.roles[r[1]]
        text(r[2], rx, ry, 200, font(20), has and white or dim)
        if not has then UI.line(rx, ry + 13, rx + font(20):getWidth(r[2]), ry + 13, dim) end
    end
    if coop then text("Each unit has its own men, doctrine and points. The day and the front are the same for all of yours.", 130, 686, 820, font(16, true), UI.muted, "right") end -- (beside JOIN THIS UNIT)
end

local function unitsPage()
    Chrome.header("CAMPAIGN")
    text("CHOOSE YOUR UNIT", 38, 92, 600, font(30), white)
    P.drawUnits(P.pick, function(id)
        local war = warOf(id)
        return war and "DAY " .. W.day(war) or nil
    end)
    Chrome.back()
    UI.button(968, 668, 274, 46, warOf(P.pick) and "CONTINUE THE WAR" or "START THE WAR", "red")
end

-- ---------------------------------------------------------------- the front and the three missions
-- how far the Americans are, 0 Omaha to 1 Berlin
function P.front(p)
    local at = p.gsWar and p.gsWar.front or p.gainz or 2
    return math.max(0, math.min(1, (at - 1) / 332)), at
end

-- the bar's right end: whose war, which day, how far they are
local function warHeader()
    text(W.unitOf().name, 868, 7, 250, font(19), white)
    P.frontBar(player, 868, 56, 374)
end

-- the bar: the logo is the game's, the rest ours
local function drawTabs()
    UI.rect(290, 0, 990, 76, { 14, 15, 13 })
    UI.line(290, 76, 1280, 76, UI.edge)
    UI.rect(290, 77, 990, 3, { 71, 21, 18 })
    UI.line(295, 17, 295, 57, rule)
    for _, t in ipairs(tabRects()) do
        if t.on then
            UI.fade(t.x, 76, t.w, -76, UI.red, 151)
            UI.rect(t.x, 73, t.w, 4, UI.brass)
        end
        text(t.label, t.x, 25, t.w, font(20), (t.on or inside(t.x, 0, t.w, 77)) and white or UI.muted, "center")
        if t.id == "career" and abilityWaits() or t.id == "doctrine" and P.doctrine.waits() then UI.star(t.x + t.w - 11, 22, 8, UI.brass) end
    end
    if menuPage ~= 8 then warHeader() end -- (Options has two buttons of its own there)
end

-- your men on the Squad page: the hover card of their unit, not the game's green American shirt
local plainPortrait = Chrome.portrait
function Chrome.portrait(s, x, y, scale)
    local german = G.inGermanCampaign() and type(s) == "table" and G.faceCard
    -- (the Career page draws the commander from the profile itself: an officer of his unit)
    if german and s == player then
        s = { tag = "allied", faction = "allied", spec = "officer", gsGroup = player.gsUnit or "wehr",
            eyes = s.eyes, nose = s.nose, mouth = s.mouth, hair = s.hair }
    end
    local card = german and s.dead ~= 1 and G.faceCard(s)
    if not card then return plainPortrait(s, x, y, scale) end
    g.push("all")
    g.setColor(1, 1, 1, 1)
    g.setBlendMode("alpha", "premultiplied")
    Chrome.sprite(card, x, y, scale)
    g.pop()
    UI.frame(x, y, math.floor(card:getWidth() * scale), math.floor(card:getHeight() * scale), UI.edge)
end

-- The same cards for the squad in the battle's bar and the mission report (owner, 2026-12-24). The game draws
-- those faces part by part, the mouth last, each by the name face_mouth<n>: for the draw a man's mouth is his
-- whole card, which covers the rest (his badges and the KIA mark come after it).
local function withCards(plain)
    return function(...)
        if not (G.inGermanCampaign() and G.faceCard and type(player.deployedTroops) == "table") then return plain(...) end
        local mouths = {}
        for _, d in ipairs(player.deployedTroops) do
            if d.playerControlled == 1 and d.faction == "allied" then
                local card = G.faceCard(d)
                if card then
                    local name = "Gs" .. tostring(d.gsGroup or "wehr") .. "_" .. tostring(d.spec) .. "_" .. tostring(d.eyes) .. "_"
                        .. tostring(d.nose) .. "_" .. tostring(d.mouth) .. "_" .. math.floor(tonumber(d.id) or 0) % 2
                    _G["face_mouth" .. name] = card
                    mouths[d], d.mouth = d.mouth, name
                end
            end
        end
        local results = { pcall(plain, ...) }
        for d, mouth in pairs(mouths) do d.mouth = mouth end -- (always back: it is saved and sent)
        if not results[1] then error(results[2], 0) end
        return unpack(results, 2)
    end
end
drawState0, drawState1 = withCards(drawState0), withCards(drawState1)

-- ---------------------------------------------------------------- the other war, from where you are
-- Beside the button back, on the missions, the doctrine, the Squad and the Career: whose war this is, and an arrow either
-- side to the next of the wars under way (owner, 2026-12-27). The name leads to CHOOSE YOUR UNIT, where one is started.
local SWITCH = { prev = { 254, 673, 34, 39 }, name = { 290, 673, 200, 39 }, next = { 492, 673, 34, 39 } }
P.SWITCH = SWITCH

-- not in a co-op room: its pages have their own way back, and another war there would change the save under the room
local function alone()
    local coop = rawget(_G, "mnbCoop")
    return not (type(coop) == "table" and type(coop.net) == "table" and coop.net.role ~= "offline")
end

local function switcherShown()
    if not (tabbed() and alone()) then return false end
    if menuPage == 6 then return P.view == "war" or P.view == "doctrine" end
    return menuPage == 3 or menuPage == 2
end

local function wars()
    local list = {}
    for _, u in ipairs(W.UNITS) do if warOf(u.id) then list[#list + 1] = u.id end end
    return list
end

local function drawSwitcher()
    local id, alone = player.gsUnit or "wehr", #wars() < 2
    UI.button(SWITCH.prev[1], SWITCH.prev[2], SWITCH.prev[3], SWITCH.prev[4], "<", nil, alone)
    UI.button(SWITCH.next[1], SWITCH.next[2], SWITCH.next[3], SWITCH.next[4], ">", nil, alone)
    local x, y, w, h = unpack(SWITCH.name)
    UI.button(x, y, w, h, "")
    local img, left = P.portrait(id), 6
    if img then
        local s = (h - 6) / img:getHeight()
        g.setColor(1, 1, 1, 1)
        g.draw(img, x + 4, y + 3, 0, s, s)
        left = 10 + math.ceil(img:getWidth() * s)
    end
    local name, size = W.unitOf().name, 19
    while size > 12 and font(size):getWidth(name) > w - left - 6 do size = size - 1 end
    local f = font(size)
    text(name, x + left, y + (h - f:getHeight()) / 2, w - left - 4, f, inside(x, y, w, h) and white or UI.cream, "center")
end

-- the war `step` places on: the same page, that unit's
function P.turn(step)
    local list, at = wars(), 1
    for i, id in ipairs(list) do if id == (player.gsUnit or "wehr") then at = i end end
    local id = list[(at - 1 + step) % #list + 1]
    local page, view = menuPage, P.view
    if #list < 2 or not W.choose(id) then return false end
    P.pick = id
    if player.ui_gameStarted ~= 1 then
        W.begin()
        W.leave()
        ProfileStore.save("saveMNB3.lua", player)
    end
    if page == 3 then
        menu_squadButton()
    elseif page == 2 then
        menu_careerButton()
    elseif view == "doctrine" then
        P.doctrine.open()
        show("doctrine")
    else
        P.open()
    end
    P.since = love.timer.getTime()
    buttons = {}
    return true
end

local plainBack = Chrome.back
function Chrome.back(label, ...)
    -- (the game's own pages of a war lead back to its units, not out of it: menu_backButton below)
    if not label and tabbed() and alone() and menuPage ~= 6 then label = "BACK TO UNITS" end
    local results = { plainBack(label, ...) }
    if switcherShown() then drawSwitcher() end
    return unpack(results)
end

-- (the Options page draws its button back from its own list, not through Chrome.back)
local plainButton = UI.button
function UI.button(x, y, w, h, words, ...)
    if words == "RETURN TO MNB" and menuPage == 8 and tabbed() and alone() then words = "BACK TO UNITS" end
    return plainButton(x, y, w, h, words, ...)
end

local plainHeader = Chrome.header
function Chrome.header(...)
    local results = { plainHeader(...) }
    if tabbed() then drawTabs() end
    return unpack(results)
end

local PHOTOS = {
    breakout = { { "squadLostPic", 0.4 }, { "briefing_7", 0.5 } },
    rearguard = { { "briefing_4", 0.75 }, { "specialEvent_Aachen", 0.75 }, { "briefing_18", 0.2 } },
    counter = { { "briefing_8", 0.6 }, { "briefing_5", 0.7 }, { "specialEvent_Brest", 0.6 } },
    bunker = { { "briefing_13", 0.12 } },
    command = { { "briefing_11", 0.8 } },
    drop = { { "briefing_7", 0.5 } },
    blitz = { { "briefing_19", 0.65 } },
    hunt = { { "briefing_6", 0.6 } }, ambush = { { "briefing_12", 0.5 } }, road = { { "briefing_15", 0.4 } }, pilot = { { "briefing_3", 0.4 } },
    houses = { { "briefing_2", 0.3 } }, relief = { { "specialEvent_Cologne", 0.6 } }, guns = { { "briefing_14", 0.3 } },
    raid = { { "briefing_16", 0.6 } }, points = { { "briefing_9", 0.7 } }, demo = { { "demoPic", 0.5 } }, escort = { { "briefing_3", 0.4 } },
    fallback = { { "squadLostPic", 0.4 } }, hold = { { "briefing_18", 0.2 } },
    berlin = { { "briefing_10", 0.4 } }, alliance = { { "briefing_9", 0.7 } }, turncoat = { { "briefing_16", 0.6 } },
}
local function americans(m, short)
    local t = W.TYPES[m.type]
    local machines = W.machines(m) -- (their own and what a long war adds: script_warLong.lua)
    if W.OWN[m.type] then return W.OWN[m.type].us(m) .. (machines ~= "" and ", " .. machines or "") end
    return (t.hold and W.relieved(m.us) or m.us) .. (machines ~= "" and ", " .. machines or m.type == "bunker" and not short and ", dug in" or "")
end
local function photo(m)
    local list = PHOTOS[m.type]
    local pick = list[m.map % #list + 1]
    if pictures[pick[1]] == nil then
        local ok, img = pcall(g.newImage, "ui/" .. pick[1] .. ".png")
        pictures[pick[1]] = ok and img or false
    end
    return pictures[pick[1]], pick[2]
end
-- a picture of it, filling a small box (script_warStars.lua; map 1: the second of its pictures, better so narrow)
function P.thumb(kind, x, y, w, h)
    local img, fy = photo({ type = kind, map = 1 })
    if not img then return end
    local iw, ih = img:getDimensions()
    local s = math.max(w / iw, h / ih)
    g.setScissor(x, y, w, h)
    Chrome.photo(img, x - (iw * s - w) * 0.5, y - (ih * s - h) * fy, s, 0.96)
    g.setScissor()
end

-- a mission in four lines: { label, words, colour }
function P.rows(m)
    local t, own = W.TYPES[m.type], W.OWN[m.type]
    local with = t.with or t.friends > 0 and W.friendsFor(m) .. " " .. W.FRIEND_NAMES[m.friend] or "Nobody"
    return {
        { "DIFFICULTY", W.LEVELS[m.level].name, LEVEL_COLOURS[m.level] },
        { own and own.who and own.who(m) or W.division(m), americans(m) },
        { "WITH YOU", with .. ((t.guns or t.tanks and W.teamTanks(m) > 0) and ", " .. (t.guns and 2 or 1) + W.teamTanks(m) .. " tanks" -- (co-op: script_warLong.lua)
            or (t.tanks or W.teamTanks(m) == 1) and ", 1 Panzer IV" or W.teamTanks(m) > 1 and ", " .. W.teamTanks(m) .. " tanks" or "") },
        { "IF YOU WIN", W.winWords(m) },
    }
end

-- The three missions side by side, from `top`, `height` tall. For the co-op's page (script_coopWar.lua): xp(level),
-- words after the difficulty; words(m), its own; off, the button's words when it isn't yours to press.
function P.cardButton(i, top, height) return 38 + (i - 1) * 407 + 22, top + height - 63, 346, 47 end
function P.cards(offers, top, height, xp, words, off)
    local low = top + height - 270 -- where the picture ends
    local tall = low - top - 2
    if #offers == 1 then P.lastStand(445, top, 797, height) end -- (Berlin: script_warBerlin.lua)
    for i, m in ipairs(offers) do
        local t = W.TYPES[m.type]
        local x = 38 + (i - 1) * 407
        local hot = inside(x, top, 390, height)
        UI.panel(x, top, 390, height, steel, hot and UI.brass or UI.edge)
        local img, fy = photo(m)
        if img then
            local iw, ih = img:getDimensions()
            local s = math.max(150 / iw, tall / ih)
            g.setScissor(x + 2, top + 2, 150, tall)
            Chrome.photo(img, x + 2 - (iw * s - 150) * 0.5, top + 2 - (ih * s - tall) * fy, s, 0.96)
            g.setScissor()
        end
        UI.rect(x + 152, top + 2, 3, tall, hot and UI.brass or wine)
        text(W.isBerlin(m) and "BERLIN" or W.place(m.map), x + 170, top + 16, 214, font(18), UI.brass)
        text(t.name, x + 169, top + 38, 215, font(30), white)
        text((words or W.words)(m), x + 170, top + 88, 206, font(16, true), UI.cream)
        if t.spec then
            UI.rect(x + 170, low - 42, 104, 30, wine, 244)
            UI.frame(x + 170, low - 42, 104, 30, UI.brass)
            text("SPEC OPS", x + 170, low - 37, 104, font(17), white, "center")
        end
        UI.rect(x + 2, low, 386, 3, hot and UI.brass or wine)
        local y = low + 28
        for k, r in ipairs(P.rows(m)) do
            UI.line(x + 21, y - 6, x + 369, y - 6, rule)
            text(r[1], x + 21, y + 1, 130, font(17), UI.muted)
            text(r[2] .. (k == 1 and xp and xp(m.level) or ""), x + 120, y, 249, font(18), r[3] or white, "right")
            y = y + 40
        end
        local bx, by, bw, bh = P.cardButton(i, top, height)
        UI.button(bx, by, bw, bh, off or "TAKE THIS MISSION", hot and not off and "red" or nil)
    end
end

-- the front: whose war, which day, how far they are. x, y: the left end of its bar, w: how long
function P.frontBar(p, x, y, w)
    local fraction, at = P.front(p)
    text("DAY " .. W.day(p) .. ", " .. W.dateText(p), x + w - 240, y - 49, 240, font(19), UI.brass, "right")
    local wins = type(p.gsWar) == "table" and tonumber(p.gsWar.wins) or 0
    text(wins > W.STREAK.free and wins .. " WINS IN A ROW" or "THE FRONT", x, y - 24, 150, font(15), wins > W.STREAK.free and UI.rust or UI.muted) -- (they send better men: W.STREAK)
    text("AT " .. (type(p.gsWar) == "table" and (p.gsWar.stand or p.gsWar.over) and "BERLIN" or W.place(at)), x + w - 242, y - 24, 242, font(15), white, "right")
    local to = x + math.floor(w * fraction)
    UI.rect(x, y, w, 9, UI.brass)
    UI.rect(x, y, to - x, 9, UI.red)
    UI.rect(to - 2, y - 4, 4, 17, white)
end

local ASK = { 1068, 673, 174, 39 }
local function warPage()
    Chrome.header("CAMPAIGN")
    Chrome.back("BACK TO UNITS")
    local war = player.gsWar
    if war.over then
        UI.panel(340, 180, 600, 290, steel)
        text("THE WAR IS LOST", 340, 200, 600, font(42), white, "center")
        text("Berlin has fallen.\nYou held them for " .. (war.day - 1) .. (war.day == 2 and " day" or " days") .. ", until " .. W.dateText() .. ".", 340, 264, 600, font(20, true), UI.cream, "center")
        text("A new war has a new commander and new men: rank, command abilities and doctrine start again. Your ribbons stay.", 380, 328, 520, font(16, true), UI.muted, "center")
        UI.button(503, 400, 274, 46, "START A NEW WAR", "red")
        return
    end
    local list = {}
    for i, m in ipairs(war.offers) do list[i] = W.answered(m) end -- (as they will be fought)
    P.cards(list, 102, 548, function(level) -- (what a win pays: script_doctrine.lua)
        local n = G.doctrine.pays(player, level, true)
        return ", " .. n .. (n == 1 and " POINT" or " POINTS")
    end)
    local news = war.news -- (a ribbon, a front that held: W.tell)
    local asked = P.asked and love.timer.getTime() - P.asked.at < 6 and P.asked.days
    if asked then news = asked .. (asked == 1 and " day has" or " days have") .. " passed. Your men drilled: +" .. asked * P.DRILL_XP .. " XP each." end
    local words, f = news or war.stand and "" or W.askWords(war), font(16, true)
    local _, lines = f:getWrap(words, 329)
    if #lines > 2 then f = font(12, true) _, lines = f:getWrap(words, 329) end
    text(words, 545, 693 - #lines * f:getHeight() / 2, 329, f, news and UI.brass or UI.cream, "right")
    if not war.stand then
        P.stars.drawButton(war)
        UI.button(ASK[1], ASK[2], ASK[3], ASK[4], "ASK FOR OTHERS")
    end
end

-- ---------------------------------------------------------------- the briefing after it
-- The game's own page with the mission's orders for its own (they are the 29th's), and our header.
local plainButtons, plainDraw, plainActivate = Campaign.buttons, Campaign.draw, Campaign.activate

-- BIG PLANS (script_doctrine.lua): the two conditions offered, at the foot of the orders
local function planBox(i) return 668 + (i - 1) * 78, 414, 70, 66 end
local function plans() return G.doctrine and G.doctrine.plans and G.doctrine.plans(W.mission()) or nil end
local function drawPlans()
    local two, m = plans(), W.mission()
    if not two then return end
    text("BIG PLANS: PICK ONE", 460, 438, 196, font(17), UI.brass, "right")
    local over
    for i, id in ipairs(two) do
        local x, y, w, h = planBox(i)
        local on, hot = m.plan == id, inside(x, y, w, h)
        UI.rect(x, y, w, h, black)
        local img = rawget(_G, "cond" .. id)
        if img then
            g.setColor(1, 1, 1, on and 1 or 0.55)
            g.draw(img, x + 3, y + 3, 0, (w - 6) / img:getWidth(), (h - 6) / img:getHeight())
            g.setColor(1, 1, 1, 1)
        end
        UI.frame(x, y, w, h, (on or hot) and UI.brass or UI.edge)
        if on then UI.frame(x + 1, y + 1, w - 2, h - 2, UI.brass) UI.rect(x, y + h, w, 4, UI.brass) end
        if hot then over = id end
    end
    if over then
        UI.panel(300, 236, 528, 166, steel, UI.brass)
        text(tostring(rawget(_G, "conditionTitle_" .. over) or ""), 318, 248, 492, font(22), white)
        text(tostring(rawget(_G, "conditionText_" .. over) or ""), 318, 282, 492, font(16, true), UI.cream)
    end
end

local function briefing()
    local m = W.mission()
    local zone, saved = zoneNbrTell(), {}
    local function put(name, value) saved[name] = _G[name] or false _G[name] = value end
    if m then
        local t = W.TYPES[m.type]
        put("brief_" .. zone, t.name .. "\n\n" .. W.words(m) .. "\n\n" .. (t.withLong and "With you: " .. t.withLong .. "." or t.friends > 0
            and "With you: " .. t.friends .. " " .. W.FRIEND_NAMES[m.friend] .. ". They fight on their own" .. (m.type == "drop"
                and " and come down all over the field. Your squad lands together on the marked zone."
                or m.type == "blitz" and " and go forward by themselves, but not without you." or " and stay near your squad.")
            or "You are alone out there.") .. W.rumour(m) .. (G.hqCalls and G.hqCalls.brief(W.unitOf()) and " " .. G.hqCalls.brief(W.unitOf()) or "") .. "\n\n" .. (W.isBerlin(m) and "This is the last battle. Lose it and the war is over."
            or "If you turn back or lose the squad, the front moves " .. W.groundWords(W.LOST, player.gsWar) .. " of the way toward Berlin."))
        put("ui_brief_size_desc" .. zone, americans(m, true))
        put("ui_brief_quality_desc" .. zone, W.LEVELS[m.level].name)
    end
    local own = m and W.OWN[m.type]
    put("ui_brief_enemy_desc" .. zone, own and own.foe and own.foe(m) or m and W.enemyWords(m) or "U.S. infantry")
    if W.guardsBoss() then put("conditionText_63", G.PHEASANT_DUTY) end
    local ok, err = pcall(plainDraw)
    for name, value in pairs(saved) do _G[name] = value or nil end
    if not ok then error(err, 0) end
    drawTabs() -- (again: the page wrote its own date and progress over the bar)
    if player.ui_gameStarted ~= 1 then UI.button(968, 668, 274, 46, "MOVE OUT!", "red") end
    drawPlans()
    local back = player.ui_gameStarted == 1 and "BACK TO UNITS" or "BACK TO MISSIONS"
    Chrome.back(back)
end

function Campaign.buttons(...)
    if not ours() then return plainButtons(...) end
    if P.view == "brief" then
        if player.ui_gameStarted ~= 1 and plans() then
            for i = 1, 2 do local x, y, w, h = planBox(i) register(x, y, w, h, "gsWarPlan_" .. i) end
        end
        return plainButtons(...)
    end
    if P.view == "doctrine" then return P.doctrine.buttons(register) end
    if P.view == "stars" then return P.stars.buttons(register) end
    register(38, 673, 208, 39, "menu_back")
    if P.view == "units" then
        for i, u in ipairs(W.UNITS) do
            local x, y, w, h = tile(i)
            register(x, y, w, h, "gsWarUnit_" .. u.id)
        end
        register(968, 668, 274, 46, "gsWarStart")
    elseif player.gsWar.over then
        register(503, 400, 274, 46, "gsWarAgain")
    else
        for i = 1, #player.gsWar.offers do
            local x, y, w, h = P.cardButton(i, 102, 548)
            register(x, y, w, h, "gsWarTake_" .. i)
        end
        if not player.gsWar.stand then
            local x, y, w, h = unpack(P.stars.BUTTON)
            register(x, y, w, h, "gsWarStars")
            register(ASK[1], ASK[2], ASK[3], ASK[4], "gsWarWait")
        end
    end
end

function Campaign.draw(...)
    if not ours() then return plainDraw(...) end
    if P.view == "units" then unitsPage() elseif P.view == "war" then warPage() elseif P.view == "doctrine" then P.doctrine.draw()
    elseif P.view == "stars" then P.stars.draw() else briefing() end
end

function Campaign.activate(id, ...)
    if not ours() then return plainActivate(id, ...) end
    -- (a double click must not press what the next page has in the same place)
    if love.timer.getTime() - P.since < 0.35 then return false end
    if id == "gsDoctrine_map" then return P.doctrine.click(love.mouse.getPosition()) end
    if id == "menu_back" and (P.view == "doctrine" or P.view == "stars") then return P.open() end
    if id == "gsWarStars" then return show("stars") end
    if P.view == "stars" and id:match("^gsWarStar_") then return P.stars.click(id:match("^gsWarStar_(.*)$")) end
    local unit, plan = id:match("^gsWarUnit_(%a+)$"), tonumber(id:match("^gsWarPlan_(%d)$"))
    if plan then
        local two = plans()
        if not two or player.ui_gameStarted == 1 then return false end
        W.mission().plan = two[plan]
    elseif unit then
        P.pick = unit
    elseif id == "gsWarStart" then
        if not W.choose(P.pick) then return false end
        if player.ui_gameStarted == 1 then
            show("brief") -- (a battle left half way)
        else
            W.begin()
            W.leave()
            show("war")
            ProfileStore.save("saveMNB3.lua", player)
        end
    elseif id == "gsWarAgain" then
        if not W.again() then return false end
        show("war")
    elseif id == "gsWarWait" then
        local day = player.gsWar.day
        if not W.wait() then return false end
        local days = player.gsWar.day - day -- (NO HURRY: none at all, and so no drill: it was free XP for every press)
        P.asked = days > 0 and { days = days, at = love.timer.getTime() } or nil
        if days > 0 then P.drill(days) end
        P.since = love.timer.getTime()
    elseif id:match("^gsWarTake_") then
        if not W.take(tonumber(id:match("%d$"))) then return false end
        show("brief")
    elseif id == "menu_back" and P.view ~= "units" then
        if P.view == "brief" and player.ui_gameStarted ~= 1 then
            W.leave()
            show("war")
        else
            show("units")
        end
    else
        return plainActivate(id, ...)
    end
end

-- ASK FOR OTHERS: the day isn't lost on your men, they train through it (owner, 2026-12-27: "ask for others should
-- give you some other benefits, such as giving more XP to your guys"). 10 makes a promotion.
P.DRILL_XP = 3
function P.drillMen(days) -- (the co-op's too: script_coopWar.lua C.wait)
    for i = 1, 6 do
        local d = player.deployedTroops[i]
        if d and d.dead ~= 1 and d.faction == "allied" then pcall(giveXp, d, P.DRILL_XP * (days or 1)) end
    end
end
function P.drill(days)
    P.drillMen(days)
    ProfileStore.save("saveMNB3.lua", player)
end

-- where the Campaign tile leads: the three missions of a war going on, else the units
function P.open()
    if not W.on() then return end
    P.pick = player.gsUnit or "wehr"
    if player.gsWar and player.ui_gameStarted ~= 1 then
        W.leave()
        if not player.gsWar.offers and not player.gsWar.over then W.makeOffers() end
        show("war")
    else
        show("units")
    end
end

local vanillaCampaignButton = menu_campaignButton
function menu_campaignButton(...)
    local results = { vanillaCampaignButton(...) }
    if menuPage == 6 then P.open() end
    return unpack(results)
end

-- The game's button back leads to the main menu. From the war's Squad, Career and Options it leads to its units, and
-- from a mission's report (4) or a lost squad (5) to the next three missions (owner, 2026-12-27).
local vanillaBack = menu_backButton
function menu_backButton(...)
    local from = menuPage
    local inWar = (from == 2 or from == 3 or from == 7 or from == 8) and tabbed()
    local results = { vanillaBack(...) }
    if menuPage ~= 1 or not alone() then return unpack(results) end
    if inWar then
        menu_campaignButton()
        if menuPage == 6 then show("units") end
    elseif (from == 4 or from == 5) and player.gameState ~= 0 and player.gameType == 0 and W.on() and W.started(player) then
        menu_campaignButton()
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- the main menu
-- its strip is the front, in a German campaign
local PLACES = { { 1, "OMAHA" }, { 85, "BREST" }, { 163, "RHINE" }, { 232, "COLOGNE" }, { 333, "BERLIN" } }
local function strip()
    local fraction, at = P.front(player)
    UI.star(48, 118, 10, UI.brass)
    text(W.unitOf().name, 66, 107, 340, font(18), UI.brass)
    text(W.place(at), 38, 129, 430, font(42), white)
    text("DAY " .. W.day(player) .. ", " .. W.dateText(), 39, 188, 400, font(20), white)
    local left, y, width = 478, 166, 723
    local pos = math.floor(left + fraction * width + 0.5)
    UI.rect(left - 3, y - 6, width + 6, 13, black, 215)
    UI.rect(left, y - 2, width, 5, UI.brass)
    UI.rect(left, y - 2, pos - left, 5, UI.red)
    for _, p in ipairs(PLACES) do
        local x = math.floor(left + (p[1] - 1) / 332 * width + 0.5)
        local lost = x < pos
        UI.color(black) g.circle("fill", x, y, 8)
        UI.color(lost and UI.rust or UI.brass) g.circle("fill", x, y, 4)
        text(p[2], x - 55, y + 17, 110, font(18), lost and UI.rust or UI.brass, "center")
    end
    UI.rect(pos - 2, y - 14, 4, 29, white)
    local tag = math.min(pos, 1176)
    UI.rect(tag - 63, y - 54, 126, 32, wine)
    UI.frame(tag - 63, y - 54, 126, 32, { 184, 77, 55 })
    text("THE FRONT", tag - 63, y - 49, 126, font(18), white, "center")
    UI.color(UI.brass)
    g.polygon("fill", pos - 6, y - 22, pos + 6, y - 22, pos, y - 15)
end

-- The strip and the tile's line are locals of the game's menu file: found once through its draw.
local function held(fn, name, seen)
    seen = seen or {}
    if type(fn) ~= "function" or seen[fn] then return nil end
    seen[fn] = true
    local inner = {}
    for i = 1, 60 do
        local n, v = debug.getupvalue(fn, i)
        if not n then break end
        if n == name and debug.getinfo(fn, "S").source:find("mainMenu", 1, true) then return v, fn, i end
        if type(v) == "function" then inner[#inner + 1] = v end
    end
    for _, f in ipairs(inner) do
        local v, at, i = held(f, name, seen)
        if v then return v, at, i end
    end
end

local menu = rawget(_G, "MainMenu")
local plainStrip, stripAt, stripI = held(menu and menu.draw, "campaign")
if plainStrip then
    debug.setupvalue(stripAt, stripI, function(...)
        if W.on() then return strip() end
        return plainStrip(...)
    end)
end
local modes = held(menu and menu.draw, "modes")
local campaignTile = type(modes) == "table" and modes[1]
local plainSub = campaignTile and campaignTile.sub
if menu and menu.draw and campaignTile then
    local plainMenuDraw = menu.draw
    function menu.draw(...)
        campaignTile.sub = W.on() and "Hold them as long as you can." or plainSub
        local results = { plainMenuDraw(...) }
        if G.canChooseCampaign() then
            g.push("all")
            switch(true)
            g.pop()
        end
        return unpack(results)
    end
end

-- One side for the whole menu. Saves from when Classic and Campaign each had their own: the Germans, if
-- either was theirs (nothing is lost either way, the switch is right there).
local function oneSide()
    if not G.canChooseCampaign() or player.gsOneSide and G.chosenSide() == G.campaignSide() then return end
    if player.gsOneSide then -- (the co-op's switch was turned: it turns Classic's, script_side.lua G.menuSide)
        G.chooseCampaign(G.chosenSide())
    elseif G.chosenSide() ~= G.campaignSide() then
        if G.campaignSide() ~= "german" and not G.chooseCampaign("german") then return end
        G.choose("german", true)
    end
    player.gsOneSide = 1
end

if menu and menu.buttons and menu.activate then
    local plainMenuButtons, plainMenuActivate = menu.buttons, menu.activate
    function menu.buttons(...)
        oneSide()
        local results = { plainMenuButtons(...) }
        if G.canChooseCampaign() then
            switch(false)
        elseif tabbed() then
            for _, t in ipairs(tabRects()) do register(t.x, 0, t.w, 73, "gsTab_" .. t.id) end
        end
        if switcherShown() then
            P.portrait(player.gsUnit or "wehr") -- (made here: inside a page's frame it would come out empty)
            for _, id in ipairs({ "prev", "name", "next" }) do
                local x, y, w, h = unpack(SWITCH[id])
                register(x, y, w, h, "gsWarTurn_" .. id)
            end
        end
        return unpack(results)
    end
    function menu.activate(id, ...)
        local which, tab = tostring(id):match("^gsWarSide_(%a+)$"), tostring(id):match("^gsTab_(%a+)$")
        local turn = tostring(id):match("^gsWarTurn_(%a+)$")
        if turn then
            if love.timer.getTime() - P.since < 0.25 then return end
            if turn == "name" then
                changeName = 0
                if menuPage ~= 6 then menu_campaignButton() end
                show("units")
                P.pick = player.gsUnit or "wehr"
            elseif not P.turn(turn == "next" and 1 or -1) then
                return
            end
            return menu.selectSound()
        elseif which then
            if P.side(which) == false then return end
            return menu.selectSound()
        elseif tab then
            if love.timer.getTime() - P.since < 0.25 then return end
            P.tab(tab)
            return menu.selectSound()
        end
        return plainMenuActivate(id, ...)
    end
end

return P
