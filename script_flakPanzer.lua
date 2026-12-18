-- =========================================================
-- germanSide: your Flakpanzer (owner, 2026-12-17: "bring the flak panzer as an option for the
-- player ... I think it would overwhelm the enemy"; "make our own vehicle that copies the flak
-- panzer")
-- The game's German Flakpanzer IV (spawnFlakPanzer, urb_engine.lua ~33466: 200 hp, armour 1,
-- a 360° turret with 2 cm flak firing bursts of 20) on your side. Like your Panzer IV it is made
-- from the US Stuart spawn and given the German machine's numbers (script_vehicles.lua
-- G.spawnOwnMachine), so it is placed, ordered and driven like your other tanks, and the game
-- runs its own Flakpanzer rules on it by tag (tankAI, its guns, its sounds, its wreck).
-- Called from a button on the vehicle menu's second row (the radio menu's Pferdewagen sits in
-- the same place on its menu): modLibrary's shared row when happiTweaks is loaded, else ours.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.FLAKPANZER = { price = 12, label = "gsVehicle_flakPanzer",
    tip = "Call a Flakpanzer IV: 2 cm flak on a Panzer IV hull, shreds infantry [12tp]" }

local function on()
    return G.active and G.active() and type(player) == "table" and player.gameType == 1
        and type(player.deployedVehicles) == "table"
end

local function sound(name)
    local s = rawget(_G, name)
    if s and s.clone then s:clone():play() end
end

local function menuOpen()
    return on() and mnb2MenuDisplay == 7 and player.gameState == 0
end

_G[G.FLAKPANZER.label .. "Button"] = function()
    local F = G.FLAKPANZER
    if not on() then return end
    if (tonumber(player.tp) or 0) < F.price then
        if noTp then noTp() end
    else
        local v = G.spawnOwnMachine and G.spawnOwnMachine("flakPanzer")
        if v then
            player.tp = player.tp - F.price
            player.sessionTPSpent = (tonumber(player.sessionTPSpent) or 0) + F.price
            player.tpSpentTotal = (tonumber(player.tpSpentTotal) or 0) + F.price
            player.mnb2VehDeployed = (tonumber(player.mnb2VehDeployed) or 0) + 1
            v.operationalTimer = 999
            sound("buffSound")
            if anounceStuff then anounceStuff("Flakpanzer requested!!") end
        end
    end
    justClicked, buttoned, mnb2MenuDisplay = 1, 1, 0
end

-- the button: on modLibrary's shared second row (happiTweaks), else on our own in the same place
local lib = rawget(_G, "modLibrary")
local useLibrary = type(lib) == "table" and type(lib.AddClassicButton) == "function"
    and type(lib.DefineVisualPreset) == "function"
local function icon()
    return G.icon and G.icon("flakPanzer")
end
if useLibrary then
    local slot = { rot = 0, size = 41.4 }
    setmetatable(slot, { __index = function(t, k)
        if k ~= "img" then return nil end
        local ok, pic = pcall(icon)
        if ok and pic then rawset(t, "img", pic) end
        return ok and pic or nil
    end })
    lib.DefineVisualPreset("germanSide_flakPanzer", { icons = { slot } })
    lib.AddClassicButton { label = G.FLAKPANZER.label, tooltip = G.FLAKPANZER.tip, menu = 7,
        visual = "germanSide_flakPanzer", enabled = menuOpen }
end

function G.vehicleMenuButtons()
    if useLibrary or not menuOpen() or type(buttons) ~= "table" then return end
    buttons[#buttons + 1] = Button.new(1160 + player.screenx - 23, 610 + player.screeny - 23, 40, 40,
        G.FLAKPANZER.label, "active", true, G.FLAKPANZER.tip)
end

G.MORE_TIPS = G.MORE_TIPS or {}
G.MORE_TIPS[G.FLAKPANZER.tip] = true

local vanillaDisplayMNB2 = displayMNB2
function displayMNB2(...)
    local results = { vanillaDisplayMNB2(...) }
    if not useLibrary and menuOpen() then
        local ok, pic = pcall(icon)
        if ok and pic then
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.draw(pic, 1160 + player.screenx, 610, 0, 0.9, 0.9, 23, 23)
        end
    end
    return unpack(results)
end

return G
