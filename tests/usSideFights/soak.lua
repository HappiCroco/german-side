-- tests/usSideFights SOAK=60: that many of the game's own waves in a row, from wave START (12), against 30 of yours who can't die
-- and call planes; what comes, how much of it there is at once, and what the Americans' new brains cost a frame.
return function(G, say)
    local waves, first = tonumber(os.getenv("SOAK")), tonumber(os.getenv("START")) or 12
    player.deployedTroops, player.deployedVehicles, player.delayedAction = {}, {}, {}
    player.tp = 20
    local mine = {}
    for i = 1, 30 do
        local d = assert(G.enlistFree(({ "wehr", "wehr", "ss", "fj" })[i % 4 + 1], i % 10 == 0 and "gunner" or i == 15 and "comms" or "rifle"))
        d.x, d.y = 440 + i % 3 * 50, 20 + i * 22
        d.targetx, d.targety, d.xp = d.x, d.y, 20
        mine[i] = d
    end
    local seen, most, raised, hurt, wasHurt, wasRole, hits = {}, {}, 0, 0, {}, {}, 0
    local function note(what, n) seen[what] = (seen[what] or 0) + (n or 1) end
    local function top(what, n) most[what] = math.max(most[what] or 0, n) end
    local calls, sky, hqBlown = {}, G.startSky, nil
    local one = G.oneCall
    G.oneCall = function(...) local name = one(...) note("call: " .. tostring(name)) return name end
    G.startSky = function(...) note("air superiority") return sky(...) end
    local raise, site, team = G.raiseHq, G.sendHqTeam, G.makeTeam
    G.raiseHq = function(...) note("headquarters up") return raise(...) end
    G.sendHqTeam = function(...) local r = site(...) if r then note("headquarters begun") end return r end
    G.makeTeam = function(...) note("teams") return team(...) end
    local realRaise = G.raise
    G.raise = function(d) raised = raised + 1 return realRaise(d) end
    -- what our part of a frame costs
    local cost, frames, worst, slow = 0, 0, 0, {}
    for _, name in ipairs({ "pickLane", "sightWorld", "pickHqSite", "oneCall", "crowdTarget", "raiseHq", "updateMedics", "updateMortarmen", "updateRadiomen", "updateTeams", "formTeams", "keepOrders", "updateHq", "updateSky" }) do
        local fn = G[name]
        G[name] = function(...)
            local t = os.clock()
            local r = { fn(...) }
            t = os.clock() - t
            cost, worst = cost + t, math.max(worst, t)
            slow[name] = math.max(slow[name] or 0, math.floor(t * 1000 + 0.5))
            return unpack(r)
        end
    end
    for w = first, first + waves - 1 do
        player.currentWave = w
        spawnMNB2Wave()
        if w % 3 == 0 then -- (you call a plane now and then)
            local d = mine[15]
            d.callID, d.callx, d.cally = w % 2 == 0 and 1 or 14, 1500, 360
        end
        for tick = 1, 40 * 10 do
            player.deployTimer, player.mnb2Miss, player.gameState = 0, 0, 0
            love.update(0.1)
            assert(player.gameType == 1, "the match ended")
            frames = frames + 1
            for _, d in ipairs(mine) do
                hits = hits + math.max(0, d.maxHealth - d.health)
                d.health, d.dead = d.maxHealth, 0
            end
            if tick % 10 == 0 then
                local n = { axis = 0, medic = 0, mortar = 0, radio = 0, posts = 0, tents = 0 }
                for _, d in ipairs(player.deployedTroops) do
                    if d.faction == "axis" and d.dead == 0 then
                        n.axis = n.axis + 1
                        if d.gsRole then
                            if not d.gsPostX then n[d.gsRole] = n[d.gsRole] + 1 end
                            if not wasRole[d] then wasRole[d] = true note(d.gsRole) end
                        end
                        if d.gsPostX then n.posts = n.posts + 1 end
                        if d.health <= 10 and d.health > 0 and not wasHurt[d] then wasHurt[d] = true hurt = hurt + 1 end
                    end
                end
                for _, b in ipairs(player.buildings) do if b.name == "tent" and b.gsAmerican then n.tents = n.tents + 1 end end
                for k, v in pairs(n) do top(k, v) end
                top("teams", #G.teams)
            end
        end
    end
    local function list(t) local names = {} for k in pairs(t) do names[#names + 1] = k end table.sort(names) for i, k in ipairs(names) do names[i] = k .. " " .. t[k] end return table.concat(names, ", ") end
    local kills, left = 0, 0
    for _, d in ipairs(mine) do kills = kills + (tonumber(d.kills) or 0) end
    for _, d in ipairs(player.deployedTroops) do if d.faction == "axis" and d.dead == 0 and d.health > 10 then left = left + 1 end end
    say(("waves %d to %d: your 30 took down %d, %d Americans still there, damage to yours %.0f"):format(first, first + waves - 1, kills, left, hits))
    say("came: " .. list(seen))
    say("at most at once: " .. list(most))
    say(("wounded Americans %d, raised by their medics %d"):format(hurt, raised))
    say(("a frame: %.3f ms on average, %.1f ms at worst (%s)"):format(cost / frames * 1000, worst * 1000, list(slow)))
end
