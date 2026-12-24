-- germanSide with Gamiseus's Wayfinder (pathfinding) and TrueSight (line of sight) in the REAL
-- game, headless (the vcBot's headless game from mnb-tools; their mods from the read-only clone
-- GitHub/external/MnB-Mods, patched in as QuarterMaster does it: their qm.toml patches on the vanilla Lua).
--   lovec tests/gamiseusModsGame
-- The engineers' scenario of tests/engineersGame with both mods on: Wayfinder counts a barricade
-- solid and moves destinations off it, which once left the engineers out of reach of their work.
-- Also: a planted bush blocks TrueSight's rays and is in Wayfinder's grid; G.sees answers as los.
local HERE = (love.filesystem.getSource():gsub("\\", "/"):gsub("/+$", ""))
local BASE = HERE .. "/../../"
local WORKSPACE = HERE:gsub("/GitHub/published/german%-side/tests/gamiseusModsGame$", "")
local HEADLESS = os.getenv("MNB_HEADLESS") or (WORKSPACE .. "/GitHub/workspace/mnb-tools/tools/vcBot/headless.lua")
if not io.open(HEADLESS, "rb") then HEADLESS = HERE .. "/../../../../workspace/mnb-tools/tools/vcBot/headless.lua" end
local MNB_MODS = os.getenv("MNB_MODS_DIR") or (WORKSPACE .. "/GitHub/external/MnB-Mods")
if not io.open(MNB_MODS .. "/Wayfinder/qm.toml", "rb") then MNB_MODS = HERE .. "/../../../../external/MnB-Mods" end
local MODS = { "Wayfinder", "TrueSight" }

local function readFile(path)
    local f = io.open(path, "rb")
    if not f then return nil end
    local s = f:read("*a")
    f:close()
    return s
end

-- ---------------------------------------------------------------- their qm.toml
-- Only what these two files use: [[patches]] with [patches.pattern] / [patches.module] tables,
-- keys of strings ('...', "...", '''...'''), numbers and booleans.
local function readToml(text)
    local patches, cur = {}, nil
    local lines, i = {}, 1
    for line in (text .. "\n"):gmatch("(.-)\r?\n") do lines[#lines + 1] = line end
    while i <= #lines do
        local line = lines[i]
        local trimmed = line:match("^%s*(.-)%s*$")
        if trimmed == "[[patches]]" then
            cur = {}
            patches[#patches + 1] = cur
        elseif trimmed:match("^%[patches%.(%w+)%]$") then
            cur.kind = trimmed:match("^%[patches%.(%w+)%]$")
        elseif trimmed:match("^%[") then
            cur = nil -- another table ([manifest], [publish])
        elseif cur and trimmed:match("^[%w_]+%s*=") then
            local key, rest = trimmed:match("^([%w_]+)%s*=%s*(.*)$")
            local value
            if rest:sub(1, 3) == "'''" then
                local body = rest:sub(4)
                local parts = {}
                if body:find("'''", 1, true) then
                    value = body:sub(1, body:find("'''", 1, true) - 1)
                else
                    if body ~= "" then parts[#parts + 1] = body end -- (a newline right after ''' is dropped)
                    i = i + 1
                    while i <= #lines and not lines[i]:find("'''", 1, true) do
                        parts[#parts + 1] = lines[i]
                        i = i + 1
                    end
                    local last = lines[i] and lines[i]:sub(1, lines[i]:find("'''", 1, true) - 1) or ""
                    if last ~= "" then parts[#parts + 1] = last end
                    value = table.concat(parts, "\n") .. (last == "" and "\n" or "")
                end
            elseif rest:sub(1, 1) == "'" then
                value = rest:match("^'(.-)'")
            elseif rest:sub(1, 1) == '"' then
                value = rest:match('^"(.-)"%s*$') or rest:match('^"(.-)"')
                value = value:gsub("\\(.)", { n = "\n", t = "\t", ['"'] = '"', ["\\"] = "\\" })
            elseif rest == "true" or rest == "false" then
                value = rest == "true"
            else
                value = tonumber(rest)
            end
            cur[key] = value
        end
        i = i + 1
    end
    return patches
end

-- ---------------------------------------------------------------- QuarterMaster's pattern patch
-- Each pattern line is a trimmed-line glob (* any run, ? one char); position before / after / at;
-- match_indent takes the first matched line's indent; times caps the matches.
local function glob(line)
    local out = line:match("^%s*(.-)%s*$"):gsub("[%^%$%(%)%%%.%[%]%+%-]", "%%%0"):gsub("%*", ".*"):gsub("%?", ".")
    return "^" .. out .. "$"
end

local function applyPattern(text, p)
    local pats = {}
    for l in (p.pattern .. "\n"):gmatch("(.-)\n") do
        if l:match("%S") then pats[#pats + 1] = glob(l) end
    end
    local lines = {}
    for l in text:gmatch("[^\n]*\n?") do if l ~= "" then lines[#lines + 1] = l end end
    local hits, i = {}, 1
    while i + #pats - 1 <= #lines do
        local all = true
        for k = 1, #pats do
            if not lines[i + k - 1]:gsub("\r?\n$", ""):match("^%s*(.-)%s*$"):match(pats[k]) then all = false break end
        end
        if all then hits[#hits + 1] = i; i = i + #pats else i = i + 1 end
    end
    if p.times then while #hits > p.times do table.remove(hits) end end
    local payload = p.payload or ""
    if payload:sub(-1) ~= "\n" then payload = payload .. "\n" end
    for h = #hits, 1, -1 do
        local at = hits[h]
        local indent = p.match_indent and lines[at]:match("^[ \t]*") or ""
        local block = {}
        for l in payload:gmatch("(.-)\n") do block[#block + 1] = indent .. l .. "\r\n" end
        local pos = p.position or "after"
        local from, to = (pos == "after") and at + #pats or at, (pos == "at") and at + #pats - 1 or at - 1
        if pos == "after" then to = from - 1 end
        for _ = from, to do table.remove(lines, from) end
        for k = #block, 1, -1 do table.insert(lines, from, block[k]) end
    end
    return table.concat(lines), #hits
end

-- ---------------------------------------------------------------- the mods' patches, by file
local byTarget, modules, misses = {}, {}, {}
local function patched(target, text)
    for _, p in ipairs(byTarget[target] or {}) do
        local n
        text, n = applyPattern(text, p)
        if n == 0 then misses[#misses + 1] = (p.id or "?") .. " in " .. target end
    end
    return text
end

function love.load()
    local ok = true
    local H = assert(loadfile(HEADLESS), "no headless game at " .. HEADLESS)()
    local print = H.print
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    H.VANILLA = os.getenv("MNB_VANILLA_DIR") or (WORKSPACE .. "/game-versions/current")
    love.math.setRandomSeed(21)
    math.randomseed(21)

    for _, mod in ipairs(MODS) do
        local toml = assert(readFile(MNB_MODS .. "/" .. mod .. "/qm.toml"), "no " .. mod .. " in " .. MNB_MODS)
        for _, p in ipairs(readToml(toml)) do
            if p.kind == "module" then
                modules[p.name] = MNB_MODS .. "/" .. mod .. "/" .. p.source
            elseif p.kind == "pattern" and p.target ~= "conf.lua" then
                byTarget[p.target] = byTarget[p.target] or {}
                table.insert(byTarget[p.target], p)
            end
        end
    end

    H.install()
    -- their modules, and the game's files patched, ahead of the headless game's own loader
    table.insert(package.loaders, 2, function(name)
        if modules[name] then
            return assert(loadstring(assert(readFile(modules[name])), "@" .. modules[name]))
        end
        local file = name:gsub("%.", "/")
        if not byTarget[file .. ".lua"] then return nil end
        local text = assert(readFile(H.VANILLA .. "/" .. file .. ".lua"))
        return assert(loadstring(patched(file .. ".lua", text), "@" .. file .. ".lua"))
    end)
    -- H.loadGame, with main.lua patched
    local main = patched("main.lua", assert(readFile(H.VANILLA .. "/main.lua")))
    assert(loadstring(main, "@main.lua"))()
    for k, v in pairs(_G) do
        if type(k) == "string" and k:match("^steam") and type(v) == "function" then _G[k] = function() end end
    end
    love.load()
    -- (two of their patches rewrite the same two lines of love.update; QuarterMaster stacks them
    -- as edits, this test's plain patcher can't: TrueSight's frame counter is ticked below)
    for i = #misses, 1, -1 do
        if misses[i]:match("^true_sight:update") then table.remove(misses, i) end
    end
    check(#misses == 0, "every patch of theirs found its place: " .. table.concat(misses, ", "))
    check(type(pathfinding) == "table" and type(los_physics) == "table", "Wayfinder and TrueSight loaded")
    check(los ~= nil and vanilla_los ~= nil and vanilla_los2 ~= nil, "TrueSight answers los and los2")

    menu_classicButton()
    mnb2SubDeploy1Button()
    assert(player.gameState == 0 and player.gameType == 1, "Classic did not start")
    player.option_asyncPathsEnabled = 0 -- (paths solved at once: a headless game outruns a worker thread)
    local gameUpdate = love.update
    love.update = function(dt, ...)
        los_physics.updateFrame()
        return gameUpdate(dt, ...)
    end

    player.gsSide = "german"
    germanSide = { active = function() return player.gameType == 1 end }
    germanSide.ownReinforcements = function() return true end
    assert(loadfile(BASE .. "script_vehicles.lua"))()
    assert(loadfile(BASE .. "script_build.lua"))()
    assert(loadfile(BASE .. "script_engineers.lua"))()
    local G = germanSide
    love.update(0.1)

    for i = #player.deployedTroops, 1, -1 do
        if player.deployedTroops[i].faction == "axis" then table.remove(player.deployedTroops, i) end
    end
    local mine = {}
    for _, d in ipairs(player.deployedTroops) do if d.faction == "allied" and d.dead == 0 then mine[#mine + 1] = d end end
    for i, d in ipairs(mine) do
        d.x, d.y = 600, 120 + (i - 1) * 110
        d.targetx, d.targety = d.x, d.y
    end
    local front = alliedFrontLine()

    -- G.sees is TrueSight's answer
    local agree, pairsTried = 0, 0
    for _ = 1, 40 do
        local x1, y1, x2, y2 = front + randNbr(1500), randNbr(720), front + randNbr(1500), randNbr(720)
        pairsTried = pairsTried + 1
        local shooter, target = { x = x1, y = y1, armor = 1 }, { x = x2, y = y2 }
        if G.sees(x1, y1, x2, y2, G.sightWorld()) == (los2(shooter, target) == true) then agree = agree + 1 end
    end
    check(agree == pairsTried, string.format("G.sees answers as TrueSight's los2 (%d of %d)", agree, pairsTried))

    -- a planted bush: TrueSight's rays stop at it, Wayfinder's grid has it
    local bx, by = front + 300, 400
    local clearBefore = los(bx - 120, bx + 120, by, by)
    local bush = G.plantBush(bx, by, 6, 5)
    love.update(0.1)
    check(clearBefore and los(bx - 120, bx + 120, by, by) == false, "a planted bush blocks TrueSight's line of sight")
    pathfinding.ensureSynced(true)
    local grid = pathfinding._grid()
    check(grid.treeIds[pathfinding._cellIndexAt(bx, by)] ~= nil and grid.treeIds[pathfinding._cellIndexAt(bx, by)] > 0,
        "Wayfinder's grid has the bush")
    for i, t in ipairs(player.forest) do if t == bush then table.remove(player.forest, i) break end end

    -- the engineers dig in, Wayfinder walking them
    for i = 1, 8 do G.noteDeath(front + 650 + i * 12, 480 + (i % 3) * 20) end
    local made = G.sendEngineers(2, front + 1500)
    check(made == 2, "two engineers")
    for i = 1, 4 do spawnAxisTroops(front + 1300, 300 + i * 50, "") end
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "axis" then d.health, d.maxHealth = 5000, 5000 end
    end
    local foxAt, trenchAt, holdOnBarricade
    local okRun, err = pcall(function()
        for step = 1, 1200 do -- 120 s
            love.update(0.1)
            local w = G.works[1]
            if w and w.stage >= 1 and not foxAt then foxAt = step / 10 end
            if w and w.stage == 1 and #w.holders > 0 then
                -- every holder's place is free ground to Wayfinder (nothing for it to move)
                for _, h in ipairs(w.holders) do
                    local walk, cost = pathfinding.isWalkableWorld(h.targetx, h.targety, h)
                    if not (walk and cost < 5) then holdOnBarricade = string.format("%d,%d cost %s", h.targetx, h.targety, tostring(cost)) end
                end
            end
            if w and w.stage >= 2 and not trenchAt then
                trenchAt = step / 10
                -- (the first riflemen may be past it by now, and nobody is called back: the next ones)
                for i = 1, 3 do
                    spawnAxisTroops(w.x + 150, w.y - 80 + i * 40, "")
                    local d = player.deployedTroops[#player.deployedTroops]
                    d.x, d.y, d.targetx, d.targety, d.health, d.maxHealth = w.x + 150, w.y - 80 + i * 40, w.x + 150, w.y - 80 + i * 40, 5000, 5000
                end
            end
            if trenchAt and step / 10 > trenchAt + 15 then break end
        end
    end)
    check(okRun, "the battle ran: " .. tostring(err))
    local w = G.works[1]
    print(string.format("work: %s; barricade after %s s, bunker after %s s", w and ("x " .. w.x .. " y " .. w.y) or "none",
        tostring(foxAt), tostring(trenchAt)))
    check(w and foxAt and trenchAt, "with Wayfinder too: a barricade, then a wooden bunker")
    check(not holdOnBarricade, "the barricade's holders sent to free ground (" .. tostring(holdOnBarricade) .. ")")
    if w and trenchAt then
        local inPlace = 0
        for _, h in ipairs(w.holders) do
            if math.abs(h.x - w.x) < 40 and math.abs(h.y - w.y) < 110 then inPlace = inPlace + 1 end
        end
        print(string.format("holders: %d, %d in the bunker", #w.holders, inPlace))
        check(#w.holders >= 2 and inPlace >= 2, "men hold the bunker")
    end

    -- they stay and shoot (TrueSight deciding what they see): 30 s with your men in sight
    if w and trenchAt then
        local watch = {}
        for _, h in ipairs(w.holders) do -- (those in their places: a man may still be on his way in)
            if math.sqrt((h.x - h.gsPlaceX) ^ 2 + (h.y - h.gsPlaceY) ^ 2) < 30 then
                watch[h] = { x = h.x, y = h.y, walked = 0, shots = 0, ammo = h.weapon and h.weapon.ammo or 0 }
            end
        end
        local verbose = os.getenv("GS_VERBOSE")
        for step = 1, 300 do
            love.update(0.1)
            for h, s in pairs(watch) do
                if verbose and step % 10 == 0 then
                    print(string.format("  t %d %s at %d,%d target %d,%d patrol %s", step / 10, tostring(h.id), h.x, h.y,
                        h.targetx, h.targety, tostring(h.patrolTimer)))
                end
                s.walked = s.walked + math.sqrt((h.x - s.x) ^ 2 + (h.y - s.y) ^ 2)
                s.x, s.y = h.x, h.y
                local ammo = h.weapon and h.weapon.ammo or 0
                if ammo < s.ammo then s.shots = s.shots + (s.ammo - ammo) end
                s.ammo = ammo
            end
        end
        local walkers, shooters, n = 0, 0, 0
        for h, s in pairs(watch) do
            n = n + 1
            print(string.format("  holder %s: walked %d px, fired %d, %s", tostring(h.id), s.walked, s.shots,
                h.gsHolding == w and "holding" or "let go"))
            if s.walked > 60 then walkers = walkers + 1 end
            if s.shots > 0 then shooters = shooters + 1 end
        end
        check(n >= 2 and walkers == 0, "the holders stay in the bunker (" .. walkers .. " of " .. n .. " walked about)")
        check(shooters >= math.ceil(n / 2), "the holders shoot (" .. shooters .. " of " .. n .. ")")
    end

    print(ok and "gamiseusModsGame: all checks pass" or "gamiseusModsGame: FAILED")
    love.event.quit(ok and 0 or 1)
end
