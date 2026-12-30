-- germanSide: whose mission it is (script_warForces.lua W.MAIN) in the REAL game, headless: every force in every mission it comes to.
--   lovec tests/forcesGame       (SEED=n for another run)
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))

function love.load()
    local t = assert(loadfile(HERE .. "/../stepsKit.lua"))().open(HERE, "wehr")
    local G, W, P = t.G, t.W, t.G.warPages
    local check, press, frames, T, say = t.check, t.press, t.frames, t.T, t.say
    W.HARDER = 0
    local UNIT_OF = { blitz = "wehr", hunt = "volks", ambush = "jager", road = "feld", pilot = "luft", bunker = "ss", command = "ss", drop = "fj" }
    local TAG = { vg = "vg", airborne = "fj", ranger = "ss", scout = "jager", french = "volks" }

    local function begin(kind, level, forced)
        if player.gameState == 0 then player.gameState = 1 end
        clearNPCs()
        for i = 1, 6 do local d = T()[i] d.lootFaust, d.dead, d.health, d.retreating, d.pinned = 0, 0, d.maxHealth, 0, 0 end
        player.delayedAction, player.topParticles = {}, {}
        menuPage = 6
        P.show("units")
        press("gsWarUnit_" .. (UNIT_OF[kind] or "wehr"))
        press("gsWarStart")
        local war = player.gsWar
        war.front, war.mission, war.over, war.stand, player.ui_gameStarted, player.jagers = 60, nil, nil, nil, 0, 0
        war.offers = { W.offer(kind, { front = 60, day = 1 }), W.offer("breakout", war), W.offer("counter", war) }
        local m = war.offers[1]
        m.level, m.day, m.forced, m.map, m.friend = level, 1, forced, 60, m.friend or "wehr"
        local before, card = m.us, P.rows(W.answered(m))[2]
        press("gsWarTake_1")
        bcReset()
        for i, id in ipairs({ 10, 21, 22 }) do player.bc[i] = { id = id } end
        press("menu_go")
        assert(player.gameState == 0, "no battle: " .. kind)
        return m, card, before
    end

    local tried, names = 0, {}
    local only = os.getenv("MAINS") -- (MAINS="british ranger": only these, so that it can run in parts side by side)
    for main, M in pairs(W.MAIN) do if not only or (" " .. only .. " "):find(" " .. main .. " ", 1, true) then names[#names + 1] = main end end
    table.sort(names)
    for _, main in ipairs(names) do
        local M, line = W.MAIN[main], {}
        for _, kind in ipairs({ "breakout", "rearguard", "counter", "houses", "relief", "guns", "raid", "points", "demo", "escort", "fallback", "hold", "blitz", "hunt", "ambush", "road",
            "pilot", "bunker", "command", "drop" }) do
            if not (M.not_ and M.not_[kind]) then
                tried = tried + 1
                local m, card, before = begin(kind, 4, { main = main, drop = main == "airborne", scouts = main == "scout", officer = true })
                check(card[1] == M.card, main .. ", " .. kind .. ": on the card: " .. tostring(card[1]))
                -- (into the fight, so that those who come in groups are there)
                local seen, right, wrong = {}, 0, {}
                for s = 1, 140 do
                    if s > 50 and right >= 3 then break end -- (the lorries of an Ambush take their time)
                    for i = 1, 6 do local d = T()[i] d.health, d.dead, d.onFire, d.retreating, d.pinned = d.maxHealth, 0, 0, 0, 0 end
                    frames(30)
                    for _, d in ipairs(T()) do
                        if d.faction == "axis" and d.gsForce and not seen[d.id] then
                            seen[d.id] = true
                            local special = d.masterSniper == 1 or d.tag == "officer" or d.tag == "feld" or d.pionier == 1
                            local ok = TAG[main] and d.tag == TAG[main] or not TAG[main] and d.tag == "axis" and (d.gsCrowd == true) == (main == "bro") and d.gsRegiment == (M.kit and main or nil)
                            if ok then right = right + 1 elseif not special then wrong[#wrong + 1] = tostring(d.tag) end
                        end
                    end
                    if player.gameState ~= 0 then break end
                end
                -- (nobody here springs the Ambush: one man ahead of the lorries is often all there is)
                check(right >= (kind == "ambush" and 1 or 3) and #wrong == 0, ("%s, %s: %d of them, %d others: %s"):format(main, kind, right, #wrong, table.concat(wrong, " ")))
                line[#line + 1] = kind .. " " .. before .. ">" .. m.us
            end
        end
        say("  " .. main .. " on UNFAIR (riflemen it would be > men on the card): " .. table.concat(line, ", "))
    end
    check(tried >= #names * 13, tried .. " missions tried")

    -- what they are worth on every level: fewer Rangers, more replacements, and never too few
    for _, main in ipairs(names) do
        local list = {}
        for level = 1, 6 do
            local card = { type = "counter", map = 60, level = level, friend = "wehr", us = 14 + (level - 1) * 2, forced = { main = main } }
            local n = card.us - W.fewer(card)
            list[level] = card.us .. ">" .. n
            check(n >= 6 and (main ~= "ranger" or n < card.us) and (main ~= "vg" or n > card.us), main .. " on level " .. level .. ": " .. n)
        end
        say("  " .. main .. ", EASY to MASTERS: " .. table.concat(list, "  "))
    end
    player.gameState, menuPage = 1, 6 -- (back to the unit this began with: t.done looks at its doctrine)
    P.show("units")
    press("gsWarUnit_wehr")
    press("gsWarStart")
    t.done("forcesGame")
end
