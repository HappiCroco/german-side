-- =========================================================
-- germanSide: Beute and Gefangene, more TP for the German side (owner, 2026-12-13:
-- "units consume way too much")
-- The game's Classic TP (+1 a wave, men idling in the HQ, the HQ halftrack, the sit rep,
-- a refund for a man walked off the left edge) was tuned for the US side. Two ways to
-- earn more, both for doing the dangerous things this side is about:
-- 1. Beute: a dead American may drop a crate of captured US supplies (SPOILS.beuteChance
--    %), a loot crate like the game's (player.lootables "loot_Beute", drawn by script_beute.lua,
--    beuteLife s on the ground). A man who picks it up (walk over it, or select him and
--    click it, as any loot) gets +1 TP, through the game's giveTp.
-- 2. Gefangene: an American who broke (script_morale.lua: routing, or still shaken and
--    keeping to cover after it) gives himself up when one of your men reaches him
--    (SPOILS.captureRange px; a Feldgendarm twice that): "Hände hoch!", he leaves the field (the way the game takes a
--    man off at the left edge) and you get +2 TP. A wounded American (1-10 health) is taken the
--    same way ("Gefangen!"). The Volkssturm take nobody (SPOILS.noPrisoners). (Vehicles take none: the 251 did for a day,
--    owner 2026-12-18: it pulls your spawn forward into the enemy, "the truck should not have
--    the ability to capture soldiers".)
-- Not in trench mode, which has its own rules.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

-- beuteLife: seconds it sparkles (the game's loot check: a metalFlash over loot while its life
-- lasts; then it goes once none of your men is near). 120, the game's own for loot (was 60: owner,
-- 2026-12-18, it "tends to not shine on the floor")
-- captureTp: the same for every prisoner (owner, 2026-12-26: "I kind of wish that the 2TP was more consistent"; it was 1, and 2 for a
-- medic, mortarman or radio operator, who look like anybody in a crowd). Only the intelligence officer is worth more (G.INTEL.tp).
G.SPOILS = { beuteChance = 10, beuteTp = 1, beuteLife = 120, captureRange = 50, captureTp = 2,
    feldCaptureX = 2, -- the Feldgendarmerie are military police: twice the reach (owner, 2026-12-17)
    mates = 0.5, -- co-op: each teammate's share of a prisoner (2 TP for the captor's player, 1 for the others; owner, 2026-12-30). A crate is the finder's alone
    -- who takes none (owner, 2026-12-29: "they're not military"). Any other man beside them still takes him
    noPrisoners = { volks = true } }
G.BEUTE = "Beute"

local function on()
    return G.active and G.active() and type(player) == "table" and player.gameType == 1 and player.mnb2SubGame ~= 8
end

local function ours(d)
    return type(d) == "table" and d.faction == "allied" and d.playerControlled == 1
end

local function tp(n)
    if type(giveTp) == "function" then giveTp(n) elseif type(player.tp) == "number" then player.tp = player.tp + n end
end

-- What one man earns (a prisoner, a crate): in co-op n TP for the player he belongs to and `others` for each teammate (the game's giveTp pays every player
-- in full). mnb_coop's wallet.giveOne, from Co-op 1.21.2 on; an older one, or alone: as ever
local function earn(d, n, others)
    local coop = rawget(_G, "mnbCoop")
    local w = type(coop) == "table" and coop.wallet
    if type(w) == "table" and type(w.giveOne) == "function" and w.active() then return w.giveOne(G.seatOf(d) or 1, n, others) end
    return tp(n)
end

-- the player a man belongs to in co-op Classic (his seat), nil if nobody's or alone
function G.seatOf(d)
    local coop = rawget(_G, "mnbCoop")
    local squad = type(coop) == "table" and coop.squad
    if type(squad) ~= "table" or type(squad.ownerOf) ~= "function" then return nil end
    local ok, seat = pcall(squad.ownerOf, d)
    return ok and tonumber(seat) or nil
end

local function sound(name)
    local s = rawget(_G, name)
    if s and s.clone then s:clone():play() end
end

-- ---------------------------------------------------------------- 1. Beute
-- the crate's picture and its hover line, made when first needed (the game loads its
-- pictures in love.load, after this file)
local function ready()
    if rawget(_G, "loot_" .. G.BEUTE) == nil then
        local ration = rawget(_G, "loot_ration")
        if not ration then return false end
        _G["loot_" .. G.BEUTE] = G.beutePicture and G.beutePicture() or ration -- (script_beute.lua)
    end
    if rawget(_G, "lootText_" .. G.BEUTE) == nil then
        _G["lootText_" .. G.BEUTE] = "Beute: captured American supplies, +" .. G.SPOILS.beuteTp .. " TP"
    end
    return true
end

-- the crate's picture and hover line on a co-op teammate's window (script_coop.lua): the host
-- makes them when it drops the first crate, and their game would draw a crate it has no picture for
G.spoilsLooks = ready

function G.dropBeute(dude)
    if type(player.lootables) ~= "table" or not ready() then return nil end
    local crate = {
        name = "loot_" .. G.BEUTE,
        x = dude.x + (randNbr(100) - 50), y = dude.y + (randNbr(100) - 50),
        flagged = 1, faction = "allied", argument = "", size = 10,
        life = G.SPOILS.beuteLife, rotation = math.rad(randNbr(360)),
    }
    player.lootables[#player.lootables + 1] = crate
    if type(screenSanity) == "function" then screenSanity(crate) end
    return crate
end

local vanillaApplyLoot = applyLoot
function applyLoot(dude, loot, ...)
    if loot == G.BEUTE then
        earn(dude, G.SPOILS.beuteTp)
        if floatyText then floatyText(dude, "+" .. G.SPOILS.beuteTp .. " TP") end
        sound("buffSoundTPCashed")
        return
    end
    return vanillaApplyLoot(dude, loot, ...)
end

local vanillaDeath = death
function death(dude, ...)
    local alive = type(dude) == "table" and dude.dead == 0
    local results = { vanillaDeath(dude, ...) }
    if alive and on() and dude.dead == 1 and dude.faction == "axis" and not dude.gsCaptured
        and type(dude.x) == "number" and randNbr(100) <= G.SPOILS.beuteChance then
        G.dropBeute(dude)
    end
    return unpack(results)
end

-- ---------------------------------------------------------------- 2. Gefangene
-- Wounded Americans too (owner, 2026-12-20: "make wounded enemy be able to be taken as prisoner
-- as well"): a man the game leaves alive at 1-10 health lies wounded (death() does nothing to him,
-- urb_engine.lua:42765; the medics' rule, ai.lua:5783). Taken, he is off the field like any prisoner,
-- so the Americans' medics can't put him back in the fight.
G.SPOILS.captureWounded = true

function G.wounded(d)
    local hp = tonumber(d.health) or 0
    return G.SPOILS.captureWounded and hp > 0 and hp <= 10
end

-- broken: routing (gsRout), or after it still keeping to cover (momentum below 0)
function G.broken(d)
    if d.gsRout or d.gsIntel then return true end -- (the intelligence officer is no fighter: script_usOfficers.lua)
    if d.gsBroken and (tonumber(d.momentum) or 0) < 0 then return true end
    d.gsBroken = nil
    return false
end

function G.capture(captor, american)
    local wounded = G.wounded(american)
    american.gsCaptured = true
    american.gsRout, american.gsBroken = nil, nil
    local worth = american.gsIntel and G.INTEL and G.INTEL.tp or G.SPOILS.captureTp
    if floatyText then
        floatyText(captor, wounded and "Gefangen!" or "Hände hoch!")
        floatyText(american, "+" .. worth .. " TP")
    end
    earn(captor, worth, math.floor(worth * G.SPOILS.mates))
    sound("buffSoundTPCashed")
    -- off the field, the way the game takes a man off at the left edge (tacDraw)
    american.x, american.y = 10000, 10000
    american.targetx, american.targety = 10000, 10000
    american.dead, american.health = 1, 0
end

function G.checkCaptures()
    if not on() or type(player.deployedTroops) ~= "table" then return end
    local troops = player.deployedTroops
    for _, a in ipairs(troops) do
        if a.faction == "axis" and a.dead == 0 and (tonumber(a.health) or 0) > 0 and not a.gsCaptured then
            if a.gsRout then a.gsBroken = true end
            if G.broken(a) or G.wounded(a) then
                local captor, civilian
                for _, d in ipairs(troops) do
                    if ours(d) and d.dead == 0 and (tonumber(d.health) or 0) > 10 and distanceCheck2(d, a)
                        < G.SPOILS.captureRange * (d.gsGroup == "feld" and G.SPOILS.feldCaptureX or 1) then
                        if not G.SPOILS.noPrisoners[d.gsGroup or ""] then
                            captor = d
                            break
                        end
                        civilian = d
                    end
                end
                if captor then G.capture(captor, a)
                elseif civilian and not a.gsRefused then -- (said once for each American)
                    a.gsRefused = true
                    if floatyText then floatyText(civilian, "I'm no soldier, I can't take prisoners!") end
                end
            end
        end
    end
end

local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    G.checkCaptures()
    return unpack(results)
end

-- The crate's hover line. The game makes a hover button for each loot (buttonEngine,
-- urb_engine.lua ~44743), but after the buildings' 300 x 300 ones, whose line is empty, and the
-- first button under the mouse wins: a crate within 150 px of a house showed nothing (owner,
-- 2026-12-18: it "does not show the tooltip"). Where the game found no line, the crate's is put.
function G.beuteHover()
    if not on() or type(player.lootables) ~= "table" or not love.mouse then return end
    if (rawget(_G, "mouseOverText") or "") ~= "" or (rawget(_G, "mnb2MouseOver") or "") ~= "" then return end
    if (tonumber(rawget(_G, "mouseOverId")) or -99) > 0 or (tonumber(rawget(_G, "mouseOverId2")) or -99) > 0 then return end
    local mx, my = love.mouse.getX() + (player.screenx or 0), love.mouse.getY() + (player.screeny or 0)
    for _, l in ipairs(player.lootables) do
        if l.name == "loot_" .. G.BEUTE and (tonumber(l.flagged) or 0) >= 1 and type(l.x) == "number"
            and math.abs(mx - l.x) < 25 and math.abs(my - l.y) < 25 then
            mouseOverText = rawget(_G, "lootText_" .. G.BEUTE) or ""
            return
        end
    end
end

local vanillaButtonEngine = buttonEngine
if type(vanillaButtonEngine) == "function" then
    function buttonEngine(...)
        local results = { vanillaButtonEngine(...) }
        G.beuteHover()
        return unpack(results)
    end
end

-- A crate can be on the ground before one drops this session: a battle loaded from a save
-- (crash 2026-12-17: drawFiles.lua:210 drawing loot_Beute, whose picture is made at the first
-- drop). So the picture is made before every battle draw, on either side.
local vanillaDrawState0 = drawState0
function drawState0(...)
    if rawget(_G, "loot_" .. G.BEUTE) == nil then ready() end
    return vanillaDrawState0(...)
end
