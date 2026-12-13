-- =========================================================
-- GERMAN SIDE: GUN PICTURES (step 12)
-- A soldier's gun is drawn from its tag: top_<tag> in hand, side_<tag> when pinned or
-- reloading and on the hover card (main.lua ~2613-2719 loads them). Two of our German
-- sniper rifles have none, so they are put together from the game's own pictures: the
-- scope is lifted off the scoped Kar98k (the pixels where scopedK98 differs from k98)
-- and set on the rifle, as high as that rifle's receiver sits (owner's idea, 2026-11-27):
--   the G43 with a scope (sniper tier 1) and the G33/40 with a scope (sniper tier 3,
--   a new gun of ours).
-- Also the gun menu's button pictures (G.menuPicture). tools/weaponPreview shows them.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

local function isPicture(v)
    return type(v) == "userdata" and type(v.typeOf) == "function" and v:typeOf("Drawable")
end

local function pixels(picture)
    local w, h = picture:getDimensions()
    local lg = love.graphics
    local canvas = lg.newCanvas(w, h)
    lg.push("all")
    lg.origin()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 0)
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("alpha", "premultiplied") -- copy as is
    lg.draw(picture, 0, 0)
    lg.pop()
    return canvas:newImageData()
end

-- the topmost solid pixel of each column from x0 to x1, averaged (where the receiver's top is)
local function topLine(data, x0, x1, skip)
    local sum, n = 0, 0
    local _, h = data:getDimensions()
    for x = x0, x1 do
        for y = 0, h - 1 do
            local _, _, _, a = data:getPixel(x, y)
            if a > 0.5 and not (skip and skip[y * 4096 + x]) then
                sum, n = sum + y, n + 1
                break
            end
        end
    end
    return n > 0 and sum / n or nil
end

-- base's picture with the Kar98k's scope on it; nil if a picture is missing. Side views
-- move the scope to the height of the base's receiver; top views (keepHeight) keep it
-- where it is (there every rifle's stock starts at the shoulder, y 39, so the receivers
-- line up).
function G.scopedPicture(base, plainK98, scopedK98, keepHeight)
    if not (isPicture(base) and isPicture(plainK98) and isPicture(scopedK98)) then return nil end
    local plain, scoped, out = pixels(plainK98), pixels(scopedK98), pixels(base)
    local w, h = scoped:getDimensions()
    if plain:getWidth() ~= w or plain:getHeight() ~= h then return nil end
    -- the scope: where the two Kar98k pictures differ
    local scope, x0, x1 = {}, w, -1
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local r1, g1, b1, a1 = scoped:getPixel(x, y)
            local r2, g2, b2, a2 = plain:getPixel(x, y)
            if math.abs(a1 - a2) + math.abs(r1 - r2) + math.abs(g1 - g2) + math.abs(b1 - b2) > 0.1 then
                scope[#scope + 1] = { x, y, r1, g1, b1, a1 }
                if x < x0 then x0 = x end
                if x > x1 then x1 = x end
            end
        end
    end
    if #scope == 0 then return nil end
    -- as high on the base's receiver as it sits on the Kar98k's
    local dy = 0
    if not keepHeight then
        local k98Top, baseTop = topLine(plain, x0, x1), topLine(out, x0, x1)
        dy = (k98Top and baseTop) and math.floor(baseTop - k98Top + 0.5) or 0
    end
    local bw, bh = out:getDimensions()
    for _, p in ipairs(scope) do
        local x, y = p[1], p[2] + dy
        if x >= 0 and x < bw and y >= 0 and y < bh then
            local r, g, b, a = p[3], p[4], p[5], p[6]
            if a >= 0.99 then
                out:setPixel(x, y, r, g, b, a)
            elseif a > 0 then -- a soft edge: laid over what is there
                local r0, g0, b0, a0 = out:getPixel(x, y)
                local outA = a + a0 * (1 - a)
                out:setPixel(x, y, (r * a + r0 * a0 * (1 - a)) / outA, (g * a + g0 * a0 * (1 - a)) / outA,
                    (b * a + b0 * a0 * (1 - a)) / outA, outA)
            end
        end
    end
    return love.graphics.newImage(out)
end

-- the opaque box of a picture's pixels: x0, x1, y0, y1 (nil if empty)
local function box(data)
    local w, h = data:getDimensions()
    local x0, y0, x1, y1 = w, h, -1, -1
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local _, _, _, a = data:getPixel(x, y)
            if a > 0.1 then
                if x < x0 then x0 = x end
                if x > x1 then x1 = x end
                if y < y0 then y0 = y end
                if y > y1 then y1 = y end
            end
        end
    end
    if x1 < 0 then return nil end
    return x0, x1, y0, y1
end

-- The gun menu (displayMNB2, mnb2.lua ~1400) draws each button's gun with a fixed origin
-- (60, 45) that suits the US picture. The German gun in a picture whose middle sits where
-- the US gun's middle sat, shrunk only if longer than MENU_LONGEST (the MG 34's picture
-- is half again as wide as the others).
G.MENU_LONGEST = 94
function G.menuPicture(german, us)
    if not (isPicture(german) and isPicture(us)) then return nil end
    local gData, uData = pixels(german), pixels(us)
    local gx0, gx1, gy0, gy1 = box(gData)
    local ux0, ux1, uy0, uy1 = box(uData)
    if not (gx0 and ux0) then return nil end
    local s = math.min(1, G.MENU_LONGEST / (gx1 - gx0 + 1))
    local tx = (ux0 + ux1 + 1) / 2 - s * (gx0 + gx1 + 1) / 2
    local ty = (uy0 + uy1 + 1) / 2 - s * (gy0 + gy1 + 1) / 2
    tx, ty = math.floor(math.max(tx, -s * gx0) + 0.5), math.floor(math.max(ty, -s * gy0) + 0.5)
    local uw, uh = us:getDimensions()
    local w = math.max(uw, math.ceil(tx + s * (gx1 + 1)))
    local h = math.max(uh, math.ceil(ty + s * (gy1 + 1)))
    local lg = love.graphics
    local canvas = lg.newCanvas(w, h)
    lg.push("all")
    lg.origin()
    lg.setCanvas(canvas)
    lg.clear(0, 0, 0, 0)
    lg.setColor(1, 1, 1, 1)
    lg.setBlendMode("alpha", "premultiplied") -- the picture's own colours, nothing under them
    lg.draw(german, tx, ty, 0, s, s)
    lg.pop()
    return lg.newImage(canvas:newImageData())
end

-- The pictures the game lacks for our sniper rifles: side_ (hover card, pinned and
-- reloading poses, the gun menu) and top_ (in hand). The game draws _G["side_"..tag] and
-- _G["top_"..tag] for every soldier, so they must never be nil: if one can't be made the
-- plain rifle's picture stands in. Made once, after the game has loaded its own
-- (true once they are there).
local made = false
function G.makeGunPictures()
    if made then return true end
    if not (isPicture(rawget(_G, "side_k98")) and isPicture(rawget(_G, "top_k98"))) then return false end
    made = true
    local function make(name, base, plain, scoped, keepHeight)
        if isPicture(rawget(_G, name)) then return end -- the game has its own one day
        local ok, picture = pcall(G.scopedPicture, rawget(_G, base), rawget(_G, plain), rawget(_G, scoped), keepHeight)
        _G[name] = (ok and picture) or rawget(_G, base)
    end
    make("side_scopedG43", "side_g43", "side_k98", "side_scopedK98")
    make("side_scopedG33", "side_g33", "side_k98", "side_scopedK98")
    make("top_scopedG43", "top_g43", "top_k98", "top_scopedK98", true)
    make("top_scopedG33", "top_g33", "top_k98", "top_scopedK98", true)
    return true
end

return G
