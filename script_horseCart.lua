-- =========================================================
-- germanSide: the horse cart (owner, 2026-12-16: "I also just got attacked by 2 horse carriages";
-- "add a radio procedure that brings in a horse cart that shows up on the front line. And we
-- need to reskin the horse cart to have US soldiers and not Germans")
-- 1. The Americans' horse cart: the game's German supply cart (horseCart: it drives up and
--    unloads 7 men, ai.lua unloadHorseCart) carried the game's German soldiers on this side
--    too. Now its riders (its Gunner picture) wear US olive drab: the field grey-green of
--    their uniforms turned to the US olive (a recolour of the game's own picture, made once),
--    through script_vehicleLooks.lua's made looks, like the other vehicles' US looks.
-- 2. Your Pferdewagen, on the radio menu: a radio man (or an HQ: the game's hasSiggy) calls
--    it; HORSE_CART.delay s later the game's own cart, with its German riders, comes in from
--    behind your line, drives to your front line and unloads HORSE_CART.men men (Wehrmacht,
--    their jobs as a bought squad's extras), then drives back off the field. If the riders see
--    the enemy on the way, they get off there, as the game's own riders do. One call counts
--    as one deploy toward the Victoria Cross.
-- Classic on the German side, not the paradrop or trench modes.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

G.HORSE_CART = { cost = 5, men = 7, delay = 10, speed = 30, label = "gsRadio_horseCart",
    tip = "Pferdewagen: a horse cart brings 7 men to your front line [5tp]" }

local function on()
    return G.ownReinforcements and G.ownReinforcements() and type(player.deployedTroops) == "table"
end

local function sound(name)
    local s = rawget(_G, name)
    if s and s.clone then s:clone():play() end
end

local function isPicture(v)
    return type(v) == "userdata" and type(v.typeOf) == "function" and v:typeOf("Drawable")
end

-- ---------------------------------------------------------------- 1. US riders
-- the German uniform's field grey-green (green a little above red and blue, neither dark
-- nor light) -> the olive of the game's own American soldiers' jackets (allied_idle: 989868,
-- a8a880, red and green equal, blue lower). (It was a brown first, from the US pack's 887048:
-- owner, 2026-12-16: "why is the clothing brown?")
function G.usOlive(r, g, b, a)
    if a > 0 then
        local lo, hi = math.min(r, g, b), math.max(r, g, b)
        if g >= r and g >= b and g - lo >= 0.015 and g - lo <= 0.12 and hi > 0.1 and hi < 0.62 then
            local l = (r + g + b) / 3
            return math.min(1, l * 1.72), math.min(1, l * 1.72), math.min(1, l * 1.2), a
        end
    end
    return r, g, b, a
end

-- a picture's pixels (the game keeps none of its own), recoloured, as a new picture
function G.recolouredPicture(picture, fn)
    local lg = love.graphics
    local w, h = picture:getDimensions()
    local canvas = lg.newCanvas(w, h)
    lg.push("all")
    lg.origin()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 0)
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("replace", "premultiplied") -- every pixel copied exactly, its alpha too
    lg.draw(picture, 0, 0)
    lg.pop()
    local data = canvas:newImageData()
    data:mapPixel(function(_, _, r, g, b, a) return fn(r, g, b, a) end)
    return lg.newImage(data)
end

G.MADE_LOOKS = G.MADE_LOOKS or {}
G.MADE_LOOKS.gsUsHorseCart = function()
    local body, riders = rawget(_G, "horseCartBody"), rawget(_G, "horseCartGunner")
    if not isPicture(body) then return nil end
    return { Body = body, Gunner = isPicture(riders) and G.recolouredPicture(riders, G.usOlive) or nil }
end
if G.ENEMY_VEHICLE_LOOK then G.ENEMY_VEHICLE_LOOK.horseCart = "gsUsHorseCart" end

-- ---------------------------------------------------------------- 2. your Pferdewagen
local pending = {} -- calls on their way: { timer }

local function radioOpen()
    return on() and mnb2MenuDisplay == 3 and player.gameState == 0
end

_G[G.HORSE_CART.label .. "Button"] = function()
    local H = G.HORSE_CART
    if not on() then return end
    if type(hasSiggy) == "function" and not hasSiggy() then
        if anounceStuff then anounceStuff(rawget(_G, "noSiggyTxt") or "No radio man") end
        sound("poop")
    elseif (tonumber(player.tp) or 0) < H.cost then
        if noTp then noTp() end
    else
        player.tp = player.tp - H.cost
        player.sessionTPSpent = (tonumber(player.sessionTPSpent) or 0) + H.cost
        player.tpSpentTotal = (tonumber(player.tpSpentTotal) or 0) + H.cost
        if type(player.mnb2vcDeploy) == "number" then player.mnb2vcDeploy = player.mnb2vcDeploy + 1 end
        pending[#pending + 1] = { timer = H.delay }
        sound("callAccepted")
        if anounceStuff then anounceStuff("Pferdewagen on its way to the front!") end
    end
    buttoned = 1
    mnb2MenuDisplay = 0
    justClicked = 1
end

-- the cart, from behind your line to your front line; the vehicle, or nil
function G.sendHorseCart()
    if type(spawnHorseCart) ~= "function" or type(player.deployedVehicles) ~= "table" then return nil end
    local list = player.deployedVehicles
    local before = #list
    spawnHorseCart()
    if #list <= before then return nil end
    local cart = list[#list]
    local front = type(alliedFrontLine) == "function" and alliedFrontLine() or 600
    cart.faction = "allied"
    cart.gsSupply = true
    cart.x = math.max(-200, front - 600)
    cart.speed = G.HORSE_CART.speed -- (the game's cart walks at 14: a minute and more to your line)
    cart.y = 100 + randNbr(520)
    cart.gsDest = front + 40
    cart.targetx, cart.targety = cart.gsDest, cart.y
    cart.rotation, cart.intendedRotation = math.rad(270), math.rad(270)
    cart.flagged = 30
    return cart
end

-- its riders get off: your men, beside the cart
function G.unloadOwnCart(cart)
    if (tonumber(cart.gunner) or 0) <= 0 then return 0 end
    cart.gunner = 0
    local made = 0
    for _ = 1, G.HORSE_CART.men do
        local job = G.extraJob and G.extraJob("wehr") or "rifle"
        local d = G.enlistFree and G.enlistFree("wehr", job)
        if d then
            d.x = cart.x + randNbr(120) - 60
            d.y = math.max(20, math.min(700, cart.y + randNbr(120) - 60))
            d.targetx, d.targety = d.x, d.y
            made = made + 1
        end
    end
    sound("horseCartDeploySound")
    if anounceStuff then anounceStuff("Pferdewagen: " .. made .. " men at the front!") end
    cart.targetx = -700 -- back off the field (the game's cleanup takes it away there)
    return made
end

-- the game's cart AI sends a cart to the German front, so yours drives on its own: to your
-- front line, then away once empty
local vanillaCartAI = horseCartAI
function horseCartAI(tank, ...)
    if type(tank) == "table" and tank.gsSupply then
        if (tonumber(tank.gunner) or 0) > 0 then
            tank.targetx = tank.gsDest or tank.targetx
            if math.abs((tonumber(tank.x) or 0) - (tank.gsDest or 0)) < 60 then G.unloadOwnCart(tank) end
        else
            tank.targetx = -700
        end
        return
    end
    return vanillaCartAI(tank, ...)
end

-- the game unloads a cart whose riders see the enemy (ai.lua ~4291): German attackers. Yours
-- unload your men instead.
local vanillaUnload = unloadHorseCart
function unloadHorseCart(cart, ...)
    if type(cart) == "table" and cart.gsSupply then return G.unloadOwnCart(cart) end
    return vanillaUnload(cart, ...)
end

-- the button: on modLibrary's shared second row (happiTweaks), else on our own in the same
-- place (script_build.lua has the same two ways for the build bar)
local lib = rawget(_G, "modLibrary")
local useLibrary = type(lib) == "table" and type(lib.AddClassicButton) == "function"
    and type(lib.DefineVisualPreset) == "function"
local function icon()
    return G.pictureIcon and G.pictureIcon("horseCartBody")
end
if useLibrary then
    local slot = { rot = 0, size = 41.4 }
    setmetatable(slot, { __index = function(t, k)
        if k ~= "img" then return nil end
        local ok, pic = pcall(icon)
        if ok and pic then rawset(t, "img", pic) end
        return ok and pic or nil
    end })
    lib.DefineVisualPreset("germanSide_horseCart", { icons = { slot } })
    lib.AddClassicButton { label = G.HORSE_CART.label, tooltip = G.HORSE_CART.tip, menu = 3,
        visual = "germanSide_horseCart", enabled = radioOpen }
end

function G.radioButtons()
    if useLibrary or not radioOpen() or type(buttons) ~= "table" then return end
    buttons[#buttons + 1] = Button.new(1160 + player.screenx - 23, 610 + player.screeny - 23, 40, 40,
        G.HORSE_CART.label, "active", true, G.HORSE_CART.tip)
end

G.MORE_TIPS = G.MORE_TIPS or {}
G.MORE_TIPS[G.HORSE_CART.tip] = true

local vanillaUpdate = love.update
function love.update(dt, ...)
    local results = { vanillaUpdate(dt, ...) }
    if on() then
        for i = #pending, 1, -1 do
            pending[i].timer = pending[i].timer - (dt or 0)
            if pending[i].timer <= 0 then
                table.remove(pending, i)
                G.sendHorseCart()
            end
        end
    else
        pending = {}
    end
    return unpack(results)
end
G.horseCartsPending = function() return #pending end

local vanillaDisplayMNB2 = displayMNB2
function displayMNB2(...)
    local results = { vanillaDisplayMNB2(...) }
    if not useLibrary and radioOpen() then
        local pic = icon()
        if pic then
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.draw(pic, 1160 + player.screenx, 610, 0, 0.9, 0.9, 23, 23)
        end
    end
    return unpack(results)
end
