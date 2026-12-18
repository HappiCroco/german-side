-- =========================================================
-- germanSide: the Puma's riders (owner, 2026-12-17: the Puma is drawn with soldiers on the
-- back, "I don't see a reason for the Puma to carry that sprite" unless it "drops off these
-- 4 soldiers" when you right click on it; chose: on order)
-- Your Puma is the game's Greyhound in the Puma look (script_vehicleLooks.lua), and the
-- Puma's crew picture (pumaDriver) is four men riding on the hull. Now they are real:
-- 1. The Puma you call on the vehicle menu comes with PUMA.men Jäger aboard, for PUMA.price
--    TP (the game's button checks and takes 10; the rest is taken after, as the Panzer IV's).
-- 2. Right click your Puma (within PUMA.reach px) and they jump off behind it: Jäger, their
--    jobs as a bought squad's extras. Until then they ride along, and die with the Puma if it
--    is knocked out first.
-- 3. A Puma with nobody aboard (after the drop, or one the Feldgendarmerie wave in) is drawn
--    without the riders: the Puma's hull and turret only.
-- The right click is ours alone when it lands on a Puma with riders: the game would also make
-- your selected men throw or fire their specials at that spot (main.lua ~7194), at your Puma.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.PUMA = { price = 14, vanillaPrice = 10, men = 4, group = "jager", reach = 40 }

local function on()
    return G.ownReinforcements and G.ownReinforcements() and type(player) == "table"
        and type(player.deployedVehicles) == "table"
end

local function isPicture(v)
    return type(v) == "userdata" and type(v.typeOf) == "function" and v:typeOf("Drawable")
end

-- ---------------------------------------------------------------- 1. the call
local vanillaGreyButton = mnb2CallGreyButton
function mnb2CallGreyButton(...)
    local P = G.PUMA
    if not on() then return vanillaGreyButton(...) end
    if (tonumber(player.tp) or 0) < P.price then
        if noTp then noTp() end
        justClicked, buttoned, mnb2MenuDisplay = 1, 1, 0
        return
    end
    local list = player.deployedVehicles
    local before = #list
    local results = { vanillaGreyButton(...) }
    local puma = #list > before and list[#list]
    if type(puma) == "table" and puma.tag == "greyHound" then
        local extra = P.price - P.vanillaPrice
        player.tp = player.tp - extra
        player.sessionTPSpent = (tonumber(player.sessionTPSpent) or 0) + extra
        player.tpSpentTotal = (tonumber(player.tpSpentTotal) or 0) + extra
        puma.gsRiders = P.men
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- 2. the drop
function G.dropRiders(v)
    local n = tonumber(v.gsRiders) or 0
    if n <= 0 then return 0 end
    v.gsRiders = 0
    local made = 0
    for k = 1, n do
        local job = G.extraJob and G.extraJob(G.PUMA.group) or "rifle"
        local d = G.enlistFree and G.enlistFree(G.PUMA.group, job)
        if d then
            -- behind the Puma (the enemy comes from the east), side by side
            d.x = (tonumber(v.x) or 0) - 40 - randNbr(30)
            d.y = math.max(20, math.min(700, (tonumber(v.y) or 300) + (k - (n + 1) / 2) * 30))
            d.targetx, d.targety = d.x, d.y
            made = made + 1
        end
    end
    local s = rawget(_G, "horseCartDeploySound")
    if s and s.clone then
        s = s:clone()
        if s.setVolume and stepScale then s:setVolume(stepScale(v)) end
        s:play()
    end
    if floatyText then floatyText(v, "Absitzen!") end
    return made
end

-- your Puma with riders under the map point, or nil
function G.pumaAt(wx, wy)
    for _, v in ipairs(player.deployedVehicles) do
        if type(v) == "table" and v.faction == "allied" and v.tag == "greyHound" and (tonumber(v.gsRiders) or 0) > 0
            and (tonumber(v.health) or 0) > 0 and math.sqrt((v.x - wx) ^ 2 + (v.y - wy) ^ 2) < G.PUMA.reach then
            return v
        end
    end
    return nil
end

local function wrapRelease(nextHandler)
    return function(x, y, button, ...)
        if button == 2 and on() and player.gameState == 0 and (tonumber(mouseOverIconId) or 0) == 0 then
            local v = G.pumaAt(x + (player.screenx or 0), y + (player.screeny or 0))
            if v then
                G.dropRiders(v)
                -- what the game's release resets, as it would have
                buttoned, dragingIcon, mousePromptLock, selecting = 0, 0, 0, false
                mouseOverIconId, mouseDropIconId = 0, 0
                return
            end
        end
        return nextHandler(x, y, button, ...)
    end
end

-- behind QuarterMaster's input handler when it is in front (script_build.lua does the same)
local function wrapInput(name, make)
    local qm = rawget(_G, "QM")
    local input = type(qm) == "table" and rawget(qm, "Input")
    if type(input) == "table" and input.handleMouseReleased ~= nil and love[name] == input.handleMouseReleased then
        input.origMouseReleased = make(input.origMouseReleased)
        return
    end
    love[name] = make(love[name])
end
if type(love.mousereleased) == "function" then wrapInput("mousereleased", wrapRelease) end
G.wrapPumaRelease = wrapRelease -- for the tests

-- ---------------------------------------------------------------- 3. the look
G.MADE_LOOKS = G.MADE_LOOKS or {}
G.MADE_LOOKS.gsPumaBare = function() -- no Driver picture: script_vehicleLooks.lua draws no crew
    local body, turret = rawget(_G, "pumaBody"), rawget(_G, "pumaTurret")
    if not (isPicture(body) and isPicture(turret)) then return nil end
    return { Body = body, Turret = turret }
end
if G.OWN_VEHICLE_LOOK then
    G.OWN_VEHICLE_LOOK.greyHound = function(v)
        return (tonumber(v.gsRiders) or 0) > 0 and "puma" or "gsPumaBare"
    end
end

return G
