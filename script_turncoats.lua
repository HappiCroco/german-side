-- =========================================================
-- GERMAN SIDE: THE AMERICANS' ACTIONABLE INTEL (owner, 2026-12-17: "the enemy can use that
-- actionable intel to make your soldiers into partisans ... if the player has a lot of
-- soldiers come together ... It's really evil." / "a nasty tool")
--
-- The game's item, mirrored: some attackers carry actionable intel (ai.lua ~3000: past
-- randNbr(200) < wave, 1 in 300; the intel pack shows on his back once he is spotted), and
-- the player uses theirs with a right click at any range: every enemy but an officer within
-- 100 px of the spot defects (actionableIntelligence, urb_engine.lua ~49880, an Osttruppen
-- name).
-- On the German side the Americans use it on you, at any range: the carrier needs no sight of
-- his own, any American who sees your men is enough (los2 within his detectRange, not under a
-- cam net), so he can sit behind a tree while the others spot. He waits for TURNCOAT.cluster
-- of your men bunched within TURNCOAT.radius of a seen man; after TURNCOAT.patience s holding
-- it he spends it on the best spot he has, even a single man (ties: your most experienced).
-- Every man of yours in the circle but the officers, the Sarge and who is under a cam net goes over: he keeps his gun,
-- gets an Osttruppen name and fights for the Americans as a partisan (tag "volks": the
-- Resistance militia's look, "French Resistance" on his card, and the game's Volkssturm ways on
-- that side: he scavenges loot, and 1 in 20 who dies brings four more).
-- The item is no use to you here: a man of yours who gets it (the carrier's drop, a perk)
-- turns it in for TURNCOAT.xp XP (the game's medal gives 3).
-- Host only in co-op (the change of side is not sent to teammates yet).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.TURNCOAT = { cluster = 4, radius = 100, patience = 90, check = 1, xp = 20, sight = 1000, netRadius = 100 }

local function on()
    if not (G.active and G.active() and type(player) == "table" and player.gameType == 1 and player.mnb2SubGame ~= 8
        and type(player.deployedTroops) == "table") then return false end
    -- a teammate's game only shows the host's battle (mnb_coop: battle.viewing)
    local coop = rawget(_G, "mnbCoop")
    if type(coop) == "table" and type(coop.battle) == "table" and coop.battle.viewing then return false end
    return true
end

local function alive(d)
    return type(d) == "table" and d.dead == 0 and (tonumber(d.health) or 0) > 10 and type(d.x) == "number"
        and type(d.y) == "number"
end

local function near(a, x, y, r)
    local dx, dy = a.x - x, a.y - y
    return dx * dx + dy * dy < r * r
end

local function underNet(d)
    for _, b in ipairs(player.buildings or {}) do
        if b.name == "camNet" and type(b.x) == "number" and near(d, b.x, b.y, G.TURNCOAT.netRadius) then return true end
    end
    return false
end

-- a man of yours the intel can turn: not an officer, not the Sarge (the game spares officers), nor one under a cam net
-- (owner, 2026-12-26: the net "should also be a counter to the actionable intel"; until then one beside a man they saw went too)
function G.turnable(d)
    return alive(d) and d.faction == "allied" and d.spec ~= "officer" and d.tag ~= "officer" and d.tag ~= "sarge" and not underNet(d)
end

-- does any American see man d?
function G.seenByEnemy(d)
    for _, e in ipairs(player.deployedTroops) do
        if e.faction == "axis" and alive(e) and near(e, d.x, d.y, tonumber(e.detectRange) or G.TURNCOAT.sight)
            and (type(los2) ~= "function" or los2(e, d)) then
            return true
        end
    end
    return false
end

-- the best spot for the intel: a seen man of yours with the most turnable men within radius
-- of him (ties: the most experienced). Returns x, y, how many it turns.
function G.bunchedSpot()
    local T = G.TURNCOAT
    local men = {}
    for _, d in ipairs(player.deployedTroops) do
        if G.turnable(d) then men[#men + 1] = d end
    end
    local spots = {}
    for _, a in ipairs(men) do
        local n = 0
        for _, b in ipairs(men) do
            if near(b, a.x, a.y, T.radius) then n = n + 1 end
        end
        spots[#spots + 1] = { man = a, n = n, xp = tonumber(a.xp) or 0 }
    end
    table.sort(spots, function(p, q) if p.n ~= q.n then return p.n > q.n end return p.xp > q.xp end)
    for _, s in ipairs(spots) do -- best first; the first one the Americans see
        if G.seenByEnemy(s.man) then return s.man.x, s.man.y, s.n end
    end
    return nil, nil, 0
end

-- one man of yours goes over
function G.turnCoat(d)
    d.faction = "axis"
    d.playerControlled = 0
    d.selected = false
    d.tag = "volks"
    d.gsGroup = nil
    d.coopOwner, d.coopSquad = nil, nil
    d.retreating = 0
    d.targetx, d.targety = d.x, d.y
    d.momentum = 50
    d.gsTurned = true
    if type(getRandomOstruppenName) == "function" then d.name = getRandomOstruppenName() end
    if floatyText then floatyText(d, "Osttruppen soldier has defected to the Americans!!") end
end

-- the carrier uses his intel at x, y: the game's papers and sound, then the men go over
function G.useIntel(carrier, x, y)
    local T = G.TURNCOAT
    carrier.actionableIntel = 0
    carrier.gsIntelHeld = nil
    if type(addParticle) == "function" and type(player.particles) == "table" then
        for _ = 1, 8 do
            local part = {}
            addParticle(part, "actionablePaper", carrier.x, carrier.y, math.rad(randNbr(360)))
            table.insert(player.particles, part)
        end
    end
    local sound = rawget(_G, "actioned")
    if sound and sound.clone then sound:clone():play() end
    local turned = 0
    for _, d in ipairs(player.deployedTroops) do
        if G.turnable(d) and near(d, x, y, T.radius) then
            G.turnCoat(d)
            turned = turned + 1
        end
    end
    if turned > 0 and type(anounceStuff) == "function" then
        anounceStuff(turned == 1 and "One of your Osttruppen has gone over to the Americans!"
            or (turned .. " of your Osttruppen have gone over to the Americans!"))
    end
    return turned
end

-- every TURNCOAT.check s (dt: the time since the last): each carrier waits for a bunch, or
-- past his patience spends it on what he has
function G.updateIntelCarriers(dt)
    local T = G.TURNCOAT
    local carriers = {}
    for _, c in ipairs(player.deployedTroops) do
        if c.faction == "axis" and (tonumber(c.actionableIntel) or 0) > 0 and alive(c)
            and not c.gsRout and not c.gsCaptured then
            c.gsIntelHeld = (c.gsIntelHeld or 0) + (dt or T.check)
            carriers[#carriers + 1] = c
        end
    end
    if #carriers == 0 then return 0 end
    local used = 0
    for _, c in ipairs(carriers) do
        local x, y, n = G.bunchedSpot()
        if x and (n >= T.cluster or (c.gsIntelHeld >= T.patience and n >= 1)) then
            used = used + 1
            G.useIntel(c, x, y)
        end
    end
    return used
end

-- the item in your hands: turned in for XP
function G.turnInIntel()
    local T = G.TURNCOAT
    local n = 0
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and (tonumber(d.actionableIntel) or 0) > 0 then
            local count = tonumber(d.actionableIntel)
            d.actionableIntel = 0
            if type(giveXp) == "function" then giveXp(d, T.xp * count) end
            if floatyText then floatyText(d, "Actionable intel turned in! +" .. (T.xp * count) .. "xp") end
            n = n + count
        end
    end
    return n
end

local timer = 0
local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    if on() then
        G.turnInIntel()
        if not (G.paused and G.paused()) then timer = timer + (dt or 0) end
        if timer >= G.TURNCOAT.check then
            G.updateIntelCarriers(timer)
            timer = 0
        end
    end
    return unpack(results)
end

return G
