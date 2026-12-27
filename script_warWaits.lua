-- =========================================================
-- germanSide: a command ability of the German campaign has a number, not a clock (owner, 2026-12-26: "a number that gets
-- reduced every time you finish a mission"; plans/doctrine.md, "No clocks"). Until then each took the game's 30 minutes of
-- battle: a Storch as long as a Tiger, and longer than most wars fight.
-- Used, it waits until the missions have taken its number (script_doctrineData.lua WAIT) down to 0: a mission won takes
-- off PAY (1 to 4 by its difficulty), a lost one LOST. The American campaign keeps the game's clocks.
--
-- How: the game only asks if skill.timer is over 0 and takes 1 off it a second (urb_engine.lua ~6355). The number is kept on
-- the ability (skill.gsWait), and its timer is held at number x STEP until it is 0. That is also how it goes over the
-- network: the co-op sends the timers (coop_campaign.lua sheet), and one that is a whole number of STEPs is a number.
--   N.number(s, p)               what it costs now       N.settle(p)      timers and numbers put right (every frame)
--   N.over(p, level, won)        a mission is over       N.words(s)       "BACK IN 4", nil when it is ready
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W, D = G.war, G.DOCTRINE
local N = { STEP = 400 }
G.waits = N

local CLOCK = 1800          -- the game's 30 minutes
local LONG = { [12] = 3600 } -- (the Kriegsakademie's hour)
local BY_TIER = { [2] = true, [11] = true } -- (their tier took a minute off the clock: 1 off the number for every two)

function N.number(s, p)
    local n = D.WAIT[s.id] or 6
    if BY_TIER[s.id] then n = n - math.floor(((tonumber(s.rarity) or 1) - 1) / 2) end
    for step, less in pairs(D.LOWER) do
        if (not less.ids or less.ids[s.id]) and W.knows and W.knows(step, p) then n = n - less.by end
    end
    return math.max(1, n)
end

local function settle(s, p)
    if type(s) ~= "table" then return end
    if (tonumber(s.id) or 0) == 0 then
        s.gsWait, s.gsReady = nil, nil
        return
    end
    local t = tonumber(s.timer) or 0
    if s.gsWait then
        if s.gsWait <= 0 then s.gsWait, s.gsReady, s.timer = nil, true, 0
        else s.timer = s.gsWait * N.STEP end
        return
    end
    if t <= 0 then
        s.gsReady = true
        return
    end
    local n = N.number(s, p)
    if not s.gsReady then
        if t % N.STEP == 0 then n = math.min(n, t / N.STEP) -- (a number that came over the network)
        else n = math.min(n, math.ceil(n * t / (LONG[s.id] or CLOCK))) end -- (a clock from before: the same share of the way left)
    end
    s.gsWait, s.gsReady, s.timer = n, nil, n * N.STEP
end

function N.settle(p)
    p = p or player
    if type(p) ~= "table" or not G.inGermanCampaign(p) or type(p.skill) ~= "table" then return end
    for _, s in ipairs(p.skill) do settle(s, p) end
end

function N.over(p, level, won)
    N.settle(p)
    local off = won and (D.PAY[level] or D.PAY[2]) or D.LOST
    for _, s in ipairs(type(p.skill) == "table" and p.skill or {}) do
        if type(s) == "table" and s.gsWait then s.gsWait = math.max(0, s.gsWait - off) end
    end
    N.settle(p)
end

function N.words(s)
    return G.inGermanCampaign() and type(s) == "table" and s.gsWait and s.gsWait > 0 and "BACK IN " .. s.gsWait or nil
end
-- (asked by the game's briefing, qm.toml germanSide-waitWords and -waitHint)
G.waitWords = N.words
function G.waitHint(name)
    return G.inGermanCampaign() and name .. " isn't back yet. Every mission takes some off its number." or nil
end

local vanillaUpdate = love.update
function love.update(...)
    local results = { vanillaUpdate(...) }
    N.settle()
    return unpack(results)
end

-- ---------------------------------------------------------------- what it costs, at the end of its words
local T = G.CAMPAIGN_TEXTS
for id, n in pairs(D.WAIT) do
    local key = "playerSkillText_" .. id
    if T[key] then T[key] = T[key] .. " Costs " .. n .. "." end
end

-- ---------------------------------------------------------------- where its clock was shown
local UI = require("includes/trenchUI")
local Campaign = require("includes/campaignBriefing")

-- the briefing's abilities and the reroll buttons: UI.clock there is only ever an ability's
local plainDraw = Campaign.draw
function Campaign.draw(...)
    if not G.inGermanCampaign() then return plainDraw(...) end
    local clock = UI.clock
    UI.clock = function(seconds) return tostring(math.ceil((tonumber(seconds) or 0) / N.STEP)) end
    local results = { pcall(plainDraw, ...) }
    UI.clock = clock
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

local function outlined(words, x, y, w, font, colour)
    for _, o in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { 1, 1 } }) do UI.text(words, x + o[1], y + o[2], w, font, { 8, 9, 9 }, "center") end
    UI.text(words, x, y, w, font, colour or { 247, 245, 238 }, "center")
end

-- the Career page: the number over an ability that isn't back
local okCareer, Career = pcall(require, "includes/careerMenu")
if okCareer and type(Career) == "table" and type(Career.draw) == "function" then
    local plainCareer = Career.draw
    function Career.draw(...)
        local results = { plainCareer(...) }
        if G.inGermanCampaign() and (tonumber(rawget(_G, "assessDetail")) or 0) == 0 then
            love.graphics.push("all")
            for i, s in ipairs(player.skill) do
                if s.gsWait then
                    local x, y = 909 + (i - 1) % 4 * 80, 163 + math.floor((i - 1) / 4) * 68
                    UI.rect(x + 1, y + 1, 70, 58, { 8, 9, 9 }, 170)
                    outlined(s.gsWait, x, y + 12, 72, UI.font(27))
                end
            end
            love.graphics.pop()
        end
        return unpack(results)
    end
end

-- In battle: the number over its icon at the bottom right (drawFiles.lua ~1360), and in the words under the mouse.
function N.icons(fn) -- fn(ability, its number in the list, x of its middle)
    local n = 1 + (G.abilityRow and G.abilityRow() or 0) -- (the crossed swords beside them: script_doctrinePage.lua)
    for i, s in ipairs(player.skill) do
        if s.name ~= "" then
            n = n + 1
            fn(s, i, 1260 - n * 50)
        end
    end
end

local vanillaButtonEngine = buttonEngine
function buttonEngine(...)
    local results = { vanillaButtonEngine(...) }
    if type(player) == "table" and player.gameState == 0 and G.inGermanCampaign() then
        for _, b in ipairs(buttons) do
            local i = tostring(b.label):match("^playerSkill_(%d+)$")
            local s = i and player.skill[tonumber(i)]
            if s and s.gsWait and not b.gsWords then
                local before = b.mouseOverText
                b.gsWords, b.mouseOverText = true, tostring(_G["skillText_" .. s.id]) .. "\nBack in " .. s.gsWait .. ". Every mission takes some off."
                if mouseOverText == before then mouseOverText = b.mouseOverText end -- (the game has just put it under the mouse)
            end
        end
    end
    return unpack(results)
end

local vanillaDrawState0 = drawState0
function drawState0(...)
    local results = { vanillaDrawState0(...) }
    if type(player) == "table" and G.inGermanCampaign() and rawget(_G, "showFaces") == 1 and player.gameState == 0 then
        love.graphics.push("all") -- (the game has left the picture moved by the camera)
        love.graphics.translate(player.screenx, player.screeny)
        N.icons(function(s, _, x) if s.gsWait then outlined(s.gsWait, x - 25, 674, 50, UI.font(26)) end end)
        love.graphics.pop()
    end
    return unpack(results)
end

return N
