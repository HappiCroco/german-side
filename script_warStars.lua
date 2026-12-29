-- =========================================================
-- germanSide: three stars for the ordinary missions you want to see more often (owner, 2026-12-28: "prioritize a specific mission or a
-- group of missions by giving them stars ... you get like 3 ... the more you put on one, the more likely it is to show up. But that does mean
-- the others doesn't show up").
-- A mission with stars has its own chance to be on a card each day, also two days running; the others share what is left of the three cards.
-- The unit's own missions always come and take no stars. gsWar.stars = { rearguard = 2, ... }, a war each; script_war.lua W.three deals by it.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, P = G.war, G.warPages

W.STARS = { 40, 65, 90, all = 3 } -- % a day for one, two and three stars; how many there are

-- { kind = stars } and the kinds in a list; only what the game knows, and no more than there are
function W.starred(war)
    local stars, list, left = {}, {}, W.STARS.all
    local given = type(war.stars) == "table" and war.stars or {}
    for _, kind in ipairs(W.GENERIC) do
        local n = math.min(left, math.floor(tonumber(given[kind]) or 0))
        if n > 0 then stars[kind], list[#list + 1], left = n, kind, left - n end
    end
    return stars, list, left
end

-- how likely each ordinary mission is on a card, in % a day: { kind = % }
function W.starChances(war)
    local stars, list = W.starred(war)
    local slots, out, sum = 3 - math.min(2, #(W.unitOf().spec or {})), {}, 0
    for _, kind in ipairs(list) do out[kind] = 0 end
    local function walk(left, free, share) -- (as W.three does it: in any order, until the cards are full)
        if free == 0 then return end
        for i, kind in ipairs(left) do
            local rest, p, each = {}, W.STARS[stars[kind]] / 100, share / #left
            for j, other in ipairs(left) do if j ~= i then rest[#rest + 1] = other end end
            out[kind], sum = out[kind] + each * p, sum + each * p
            walk(rest, free - 1, each * p)
            walk(rest, free, each * (1 - p))
        end
    end
    walk(list, slots, 1)
    for _, kind in ipairs(W.GENERIC) do
        out[kind] = 100 * (out[kind] or (slots - sum) / (#W.GENERIC - #list))
    end
    return out
end

-- tomorrow's three are made already: again, by the stars as they are now
local function deal(war)
    if type(war.next) ~= "table" then return end
    war.dealt = war.dealtBefore or war.dealt
    war.next = W.three(war)
end

-- one star more for that mission; with three, or none left to give, it gives its own back
function W.star(war, kind)
    local stars, _, left = W.starred(war)
    local n = stars[kind] or 0
    if n == 0 and left == 0 then return false end
    stars[kind] = n < W.STARS.all and left > 0 and n + 1 or nil
    war.stars = stars
    deal(war)
    return true
end
function W.noStars(war)
    war.stars = nil
    deal(war)
end

-- a new war of the unit keeps them
local plainAgain = W.again
function W.again(...)
    local stars = type(player.gsWar) == "table" and player.gsWar.stars
    local results = { plainAgain(...) }
    if results[1] and stars and type(player.gsWar) == "table" then
        player.gsWar.stars = stars
        deal(player.gsWar)
        ProfileStore.save("saveMNB3.lua", player)
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- the page
local UI = require("includes/trenchUI")
local Chrome = require("includes/menuChrome")
local font, text, inside = UI.font, UI.text, UI.inside
local steel, white, empty, wine = { 26, 28, 27, 246 }, { 247, 245, 238 }, { 62, 64, 58 }, { 99, 23, 20 }
local S = {}
P.stars = S

-- the button on the missions' page
S.BUTTON = { 886, 673, 174, 39 }
function S.drawButton(war)
    local x, y, w, h = unpack(S.BUTTON)
    UI.button(x, y, w, h, "MISSION STARS")
    local _, _, left = W.starred(war)
    if left > 0 then UI.star(x + w - 12, y + 11, 7, UI.brass) end -- (some still to give)
end

local CLEAR = { 968, 673, 274, 39 }
local function tile(i) return 38 + (i - 1) % 4 * 304, 138 + math.floor((i - 1) / 4) * 174, 292, 162 end

function S.draw()
    local war = player.gsWar
    local stars, _, left = W.starred(war)
    local chances, over = W.starChances(war), nil
    Chrome.header("CAMPAIGN")
    text("MISSION STARS", 38, 92, 400, font(30), white)
    for i = 1, W.STARS.all do UI.star(262 + i * 30, 110, 12, i <= left and UI.brass or empty) end
    text("The more stars, the more often it comes, and the others less. From tomorrow on.", 542, 101, 700, font(17, true), UI.cream, "right")
    for i, kind in ipairs(W.GENERIC) do
        local x, y, w, h = tile(i)
        local t, n, hot = W.TYPES[kind], stars[kind] or 0, inside(x, y, w, h)
        if hot then over = t end
        UI.panel(x, y, w, h, steel, (hot or n > 0) and UI.brass or UI.edge)
        if n > 0 then UI.fade(x + 2, y + h - 2, w - 4, -90, wine, 190) end
        P.thumb(kind, x + 2, y + 2, 78, h - 4)
        text(t.name, x + 92, y + 12, w - 98, font(22), white)
        text(W.winWords({ type = kind, level = 2 }), x + 92, y + 44, w - 98, font(15, true), UI.muted)
        for k = 1, W.STARS.all do UI.star(x + 76 + k * 28, y + h - 29, 11, k <= n and UI.brass or empty) end
        text(math.floor(chances[kind] + 0.5) .. "%", x + w - 90, y + h - 44, 78, font(24), n > 0 and UI.brass or UI.cream, "right")
    end
    Chrome.back("BACK TO MISSIONS")
    text(over and over.what or #(W.unitOf().spec or {}) > 0 and "Your unit's own missions always come: they need no stars." or "%: how likely it is on one of the day's three cards.",
        262, over and 673 or 683, 690, font(16, true), UI.cream)
    UI.button(CLEAR[1], CLEAR[2], CLEAR[3], CLEAR[4], "TAKE ALL STARS BACK", nil, left == W.STARS.all)
end

function S.buttons(register)
    register(38, 673, 208, 39, "menu_back")
    for i, kind in ipairs(W.GENERIC) do
        local x, y, w, h = tile(i)
        register(x, y, w, h, "gsWarStar_" .. kind)
    end
    register(CLEAR[1], CLEAR[2], CLEAR[3], CLEAR[4], "gsWarStar_")
end

-- a click on a mission, or on TAKE ALL STARS BACK (""). false: nothing happened
function S.click(kind)
    local war = player.gsWar
    if player.ui_gameStarted == 1 or type(war) ~= "table" or war.stand or war.over then return false end
    if kind == "" then
        if not next((W.starred(war))) then return false end
        W.noStars(war)
    elseif not W.TYPES[kind] or not W.star(war, kind) then
        return false
    end
    ProfileStore.save("saveMNB3.lua", player)
end

return S
