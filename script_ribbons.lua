-- =========================================================
-- germanSide: German ribbons for the German side's Classic career
-- The game keeps each ribbon in three globals: ribName_<n> (its name), ribDesc_<n>
-- (the tooltip text) and rib<n> (the 75 x 28 picture, sprites/rib<n>.png; main.lua
-- ~882). The Career page, the award announcement and the award icon all read them
-- (urb_engine ~8170, ~44288; drawFiles ~2940). The Classic ribbons are 61-87, 106 and
-- 107 (isMNB2Rib). While the Wehrmacht side is chosen (main menu: player.gsWantSide;
-- in Classic: player.gsSide, script_side.lua) those globals hold German decorations;
-- on the U.S. Army side the game's own come back. The campaign's are in script_warRibbons.lua.
--
-- What each ribbon is for and what it does stays the game's; only the words that name
-- a side's units change in the texts. The pictures are drawn here, in the game's
-- style (horizontal stripes, lit in the middle, darker to the ends), with the real
-- ribbons' colours and plain devices only. The ones with a picture of their own
-- (BBQ, brass knuckles, crossed rifles, skull, Christmas) keep the game's.
-- tools/ribbonPreview draws the game's next to ours.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

-- ---------------------------------------------------------------- colours
local BLACK = { 0.09, 0.09, 0.09 }
local WHITE = { 0.93, 0.93, 0.90 }
local RED = { 0.80, 0.13, 0.12 }
local FIELD_GREY = { 0.38, 0.42, 0.35 }
local CORNFLOWER = { 0.33, 0.50, 0.82 }
local OCHRE = { 0.72, 0.55, 0.25 }
local LEMON = { 0.93, 0.84, 0.22 }
local DARK_GREEN = { 0.12, 0.25, 0.15 }
local LUFT_BLUE = { 0.36, 0.43, 0.53 }
local GOLD_YELLOW = { 0.96, 0.72, 0.15 }
local GOLD = { 0.88, 0.71, 0.25 }
local SILVER = { 0.85, 0.86, 0.85 }
local BRONZE = { 0.72, 0.48, 0.24 }

local function darker(c, f) return { c[1] * f, c[2] * f, c[3] * f } end
local function lighter(c, f) return { c[1] + (1 - c[1]) * f, c[2] + (1 - c[2]) * f, c[3] + (1 - c[3]) * f } end

-- ---------------------------------------------------------------- ribbon cloths
-- stripes from top to bottom: { colour, weight }
local IRON_CROSS = { { BLACK, 3 }, { WHITE, 3 }, { RED, 16 }, { WHITE, 3 }, { BLACK, 3 } }
local WAR_MERIT = { { RED, 10 }, { WHITE, 2 }, { BLACK, 4 }, { WHITE, 2 }, { RED, 10 } }
local RED_CROSS = { { WHITE, 3 }, { RED, 22 }, { WHITE, 3 } }
local FIELD = { { BLACK, 2 }, { FIELD_GREY, 24 }, { BLACK, 2 } }
local DARK_FIELD = { { BLACK, 3 }, { darker(FIELD_GREY, 0.6), 22 }, { BLACK, 3 } }
local SERVICE = { { darker(CORNFLOWER, 0.55), 2 }, { CORNFLOWER, 24 }, { darker(CORNFLOWER, 0.55), 2 } }
local WESTWALL = { { WHITE, 3 }, { OCHRE, 22 }, { WHITE, 3 } }
local SIGNALS = { { FIELD_GREY, 8 }, { LEMON, 3 }, { FIELD_GREY, 6 }, { LEMON, 3 }, { FIELD_GREY, 8 } }
local FLYERS = { { LUFT_BLUE, 8 }, { GOLD_YELLOW, 3 }, { LUFT_BLUE, 6 }, { GOLD_YELLOW, 3 }, { LUFT_BLUE, 8 } }
local CUFF_TITLE = { { SILVER, 2 }, { DARK_GREEN, 24 }, { SILVER, 2 } }
local TANK_BADGE = { { SILVER, 5 }, { BLACK, 2 }, { SILVER, 14 }, { BLACK, 2 }, { SILVER, 5 } }

-- ---------------------------------------------------------------- drawing
-- Everything is drawn at S times the size and halved, so the edges are smooth.
local S = 2
local W, H = 75 * S, 28 * S
local CX, CY = W / 2, H / 2
local lg

local function color(c, a) lg.setColor(c[1], c[2], c[3], a or 1) end

-- the cloth: stripes lit like the game's (the middle column full, the ends at 68 %)
local function cloth(stripes)
    local total = 0
    for _, s in ipairs(stripes) do total = total + s[2] end
    for x = 0, W - 1 do
        local f = 0.68 + 0.32 * (1 - math.abs(x + 0.5 - CX) / CX)
        local y = 0
        for _, s in ipairs(stripes) do
            local h = s[2] / total * H
            lg.setColor(s[1][1] * f, s[1][2] * f, s[1][3] * f, 1)
            lg.rectangle("fill", x, y, 1, h + 0.5)
            y = y + h
        end
    end
end

-- a filled shape that may be concave
local function shape(points)
    local ok, tris = pcall(love.math.triangulate, points)
    if not ok then lg.polygon("fill", points); return end
    for _, t in ipairs(tris) do lg.polygon("fill", t) end
end

local function scaled(points, cx, cy, k)
    local out = {}
    for i = 1, #points, 2 do
        out[i] = cx + points[i] * k
        out[i + 1] = cy + points[i + 1] * k
    end
    return out
end

-- a shape in a metal: a dark rim, the metal, a light top edge
local function metalShape(points, cx, cy, k, metal)
    color(darker(metal, 0.35))
    shape(scaled(points, cx, cy, k + 1.4 * S / 10))
    color(metal)
    shape(scaled(points, cx, cy, k))
end

-- the cross pattée of the Iron Cross: black, a silver frame, a dark rim
local ARM = { -0.2, 0, 0.2, 0, 0.5, -1.0, -0.5, -1.0 }
local function crossPattee(cx, cy, r, fill, frame)
    local function arms(rr, c)
        color(c)
        for k = 0, 3 do
            lg.push()
            lg.translate(cx, cy)
            lg.rotate(k * math.pi / 2)
            shape(scaled(ARM, 0, 0, rr))
            lg.pop()
        end
    end
    arms(r + 1.6 * S, darker(frame, 0.3))
    arms(r + 0.9 * S, frame)
    arms(r, fill)
end

local function disc(cx, cy, r, metal)
    color(darker(metal, 0.35))
    lg.circle("fill", cx, cy, r + 0.8 * S)
    color(darker(metal, 0.8))
    lg.circle("fill", cx, cy, r)
    color(metal)
    lg.circle("fill", cx - r * 0.12, cy - r * 0.12, r * 0.82)
    color(lighter(metal, 0.5))
    lg.circle("fill", cx - r * 0.35, cy - r * 0.35, r * 0.25)
end

-- the game's device on its armory ribbons: a lit diamond
local function diamond(cx, cy, r, metal)
    color(darker(metal, 0.3))
    lg.polygon("fill", cx, cy - r - S, cx + r + S, cy, cx, cy + r + S, cx - r - S, cy)
    for i = 0, 5 do
        local k = 1 - i / 6
        color(lighter(darker(metal, 0.55), i / 5))
        lg.polygon("fill", cx, cy - r * k, cx + r * k, cy, cx, cy + r * k, cx - r * k, cy)
    end
end


local function bar(x1, y1, x2, y2, width, c)
    lg.setLineWidth(width + 1.2 * S)
    color(darker(c, 0.3))
    lg.line(x1, y1, x2, y2)
    lg.setLineWidth(width)
    color(c)
    lg.line(x1, y1, x2, y2)
    lg.setLineWidth(1)
end

local function crossedSwords(cx, cy, r, metal)
    for _, sgn in ipairs({ -1, 1 }) do
        bar(cx - sgn * r, cy + r * 0.8, cx + sgn * r, cy - r * 0.8, 1.2 * S, metal)
    end
    for _, sgn in ipairs({ -1, 1 }) do -- the hilts' guards, across each blade near its low end
        local gx, gy = cx - sgn * r * 0.4, cy + r * 0.32
        local px, py = 0.62 * r * 0.3, sgn * 0.78 * r * 0.3
        bar(gx - px, gy - py, gx + px, gy + py, 1.0 * S, metal)
    end
end

-- an eight-rayed star (the German Cross), its middle a black disc ringed in metal
local function rayStar(cx, cy, r, metal)
    local pts = {}
    for i = 0, 31 do
        local a = -math.pi / 2 + i * math.pi / 16
        local d = (i % 4 == 0) and 1 or ((i % 2 == 0) and 0.78 or 0.62)
        pts[#pts + 1] = math.cos(a) * d
        pts[#pts + 1] = math.sin(a) * d
    end
    metalShape(pts, cx, cy, r, metal)
    color(darker(metal, 0.35))
    lg.circle("fill", cx, cy, r * 0.5)
    color(metal)
    lg.circle("fill", cx, cy, r * 0.44)
    color(BLACK)
    lg.circle("fill", cx, cy, r * 0.34)
end

local SHIELD = { -0.5, -0.5, 0.5, -0.5, 0.5, 0.12, 0.36, 0.34, 0, 0.52, -0.36, 0.34, -0.5, 0.12 }

-- a steel helmet seen from the side, facing left
local HELMET = { -0.55, 0.28, -0.5, 0.12, -0.4, -0.12, -0.22, -0.3, 0.02, -0.36, 0.24, -0.3, 0.4, -0.14,
    0.46, 0.06, 0.5, 0.16, 0.62, 0.3, 0.56, 0.34, 0.36, 0.26, 0.2, 0.22, -0.3, 0.22, -0.48, 0.34 }

-- the blackened tank of the tank-destruction badge, from the side, facing left:
-- k is its length without the gun. Wheels and edges in a dark grey give it relief.
local function tank(cx, cy, k, c)
    local function rect(x, y, w, h)
        lg.rectangle("fill", cx + x * k, cy + y * k, w * k, h * k)
    end
    local function poly(points) shape(scaled(points, cx, cy, k)) end
    local relief = lighter(c, 0.28)
    color(c)
    lg.rectangle("fill", cx - 0.42 * k, cy + 0.06 * k, 0.84 * k, 0.22 * k, 0.11 * k, 0.11 * k) -- tracks
    poly({ -0.48, 0.08, -0.38, -0.07, 0.42, -0.07, 0.47, 0.08 })                            -- hull, sloped front
    poly({ -0.22, -0.07, -0.15, -0.25, 0.18, -0.25, 0.25, -0.07 })                         -- turret
    rect(0.06, -0.3, 0.09, 0.06)                                                           -- cupola
    rect(-0.27, -0.2, 0.07, 0.1)                                                           -- mantlet
    rect(-0.66, -0.17, 0.42, 0.04)                                                         -- gun
    rect(-0.7, -0.185, 0.06, 0.07)                                                         -- muzzle brake
    color(relief)
    for i = 0, 4 do lg.circle("fill", cx + (-0.28 + i * 0.14) * k, cy + 0.17 * k, 0.045 * k) end -- road wheels
    rect(-0.36, -0.07, 0.78, 0.015)                                                        -- hull edge
end

local function oakLeaf(cx, cy, angle, rx, ry, metal)
    lg.push()
    lg.translate(cx, cy)
    lg.rotate(angle)
    color(darker(metal, 0.35))
    lg.ellipse("fill", 0, 0, rx + 0.8 * S, ry + 0.8 * S)
    color(metal)
    lg.ellipse("fill", 0, 0, rx, ry)
    color(darker(metal, 0.7))
    lg.rectangle("fill", -0.25 * S, -ry * 0.8, 0.5 * S, ry * 1.6) -- the vein
    lg.pop()
end

-- an oak leaf with its lobes, standing up from its stem at (cx, cy + len/2), turned by
-- angle: a body, three round lobes a side, a stem and a vein; a dark rim, then the metal
local function lobedLeaf(cx, cy, angle, len, wid, metal)
    local rx, ry = wid / 2, len / 2
    local function body(grow)
        lg.ellipse("fill", 0, 0, rx * 0.72 + grow, ry + grow)
        for _, t in ipairs({ -0.55, -0.05, 0.45 }) do
            local lobe = rx * (0.5 - t * 0.12) + grow
            lg.circle("fill", -rx * 0.62, t * ry, lobe)
            lg.circle("fill", rx * 0.62, t * ry, lobe)
        end
        lg.rectangle("fill", -0.6 * S - grow, ry * 0.8, 1.2 * S + 2 * grow, ry * 0.45 + grow) -- stem
    end
    lg.push()
    lg.translate(cx, cy)
    lg.rotate(angle)
    color(darker(metal, 0.35))
    body(0.8 * S)
    color(metal)
    body(0)
    color(darker(metal, 0.7))
    lg.rectangle("fill", -0.3 * S, -ry * 0.75, 0.6 * S, ry * 1.6) -- the vein
    lg.pop()
end

-- 69's Knight's Cross hanging under the oak-leaf clasp: three leaves above the cross,
-- the middle one in front; with swords, two crossed in front of the leaves, hilts low
-- and out (after the owner's photo of the real one)
local function knightsCross(swords)
    cloth(IRON_CROSS)
    crossPattee(CX, CY + 5.2 * S, 7 * S, BLACK, SILVER)
    lobedLeaf(CX - 3.6 * S, CY - 7.6 * S, -0.6, 7.2 * S, 3.8 * S, darker(SILVER, 0.78))
    lobedLeaf(CX + 3.6 * S, CY - 7.6 * S, 0.6, 7.2 * S, 3.8 * S, darker(SILVER, 0.78))
    lobedLeaf(CX, CY - 8.6 * S, 0, 8.6 * S, 4.4 * S, SILVER)
    if swords then -- crossed in front of the leaves (owner)
        for _, sgn in ipairs({ -1, 1 }) do
            local hx, hy = CX + sgn * 9.5 * S, CY - 1.1 * S -- the hilt's end, out to the side
            local tx, ty = CX - sgn * 5.5 * S, CY - 6.9 * S -- the tip; they cross just under the leaves
            bar(hx, hy, tx, ty, 1.2 * S, SILVER)
            -- the guard across the blade, a fifth of the way up, and the pommel
            local gx, gy = hx + (tx - hx) * 0.2, hy + (ty - hy) * 0.2
            local len = math.sqrt((tx - hx) ^ 2 + (ty - hy) ^ 2)
            local px, py = -(ty - hy) / len * 2.2 * S, (tx - hx) / len * 2.2 * S
            bar(gx - px, gy - py, gx + px, gy + py, 1.0 * S, SILVER)
            color(darker(SILVER, 0.35))
            lg.circle("fill", hx, hy, 1.4 * S)
            color(SILVER)
            lg.circle("fill", hx, hy, 0.9 * S)
        end
    end
end

-- an oak wreath: leaves around an oval, open at the top like the badges'
local function wreath(cx, cy, rx, ry, metal)
    local n = 16
    for i = 0, n - 1 do
        local a = (i + 0.5) / n * 2 * math.pi
        if math.sin(a) > -0.9 then
            local t = math.atan2(math.cos(a) * ry, -math.sin(a) * rx)
            oakLeaf(cx + math.cos(a) * rx, cy + math.sin(a) * ry, t - math.pi / 2, 1.1 * S, 2.3 * S, metal)
        end
    end
end

-- drawn along +x, length k, then turned by angle
local function turned(cx, cy, angle, fn)
    lg.push()
    lg.translate(cx, cy)
    lg.rotate(angle)
    fn()
    lg.pop()
end

-- a rifle with its bayonet (the Infantry Assault Badge's)
local function rifle(cx, cy, k, angle, metal)
    turned(cx, cy, angle, function()
        local stock = { -0.12 * k, -0.04 * k, -0.5 * k, 0.0, -0.5 * k, 0.11 * k, -0.12 * k, 0.05 * k }
        color(darker(metal, 0.3))
        shape(scaled(stock, 0, 0, 1.25))
        lg.rectangle("fill", -0.14 * k, -0.06 * k, 0.66 * k, 0.12 * k)
        color(metal)
        shape(stock)
        lg.rectangle("fill", -0.12 * k, -0.03 * k, 0.62 * k, 0.06 * k)
        lg.rectangle("fill", 0.5 * k, -0.015 * k, 0.16 * k, 0.03 * k) -- the bayonet
    end)
end

-- a Kar98k along +x, centred, its belly toward +y, length L: the stock with the grip's
-- step, a short forend with a band and the nose cap, the barrel, and the bolt handle
-- turned down (what sets it apart from the game's US rifles)
local RIFLE_LIGHT = { 0.91, 0.96, 0.83 }  -- the game's crossed rifles' pale metal
local RIFLE_SHADE = { 0.70, 0.76, 0.62 }
local RIFLE_OUTLINE = { 0.20, 0.20, 0.20 }
local RIFLE_DETAIL = { 0.46, 0.51, 0.40 } -- the game's Kar98k's black parts and lines, recoloured
local function kar98k(L, light, shade)
    local function p(points) shape(scaled(points, 0, 0, L)) end
    local function r(x, y, w, h) lg.rectangle("fill", x * L, y * L, w * L, h * L) end
    color(light)
    p({ -0.5, -0.04, -0.2, -0.02, -0.2, 0.026, -0.26, 0.045, -0.5, 0.1 }) -- stock
    p({ -0.2, -0.02, 0.33, -0.014, 0.33, 0.022, -0.2, 0.026 })            -- forend
    r(-0.2, -0.034, 0.16, 0.02)                                            -- receiver
    r(0.33, -0.009, 0.17, 0.018)                                           -- barrel
    r(-0.135, 0.0, 0.012, 0.035)                                           -- bolt handle...
    lg.circle("fill", -0.129 * L, 0.04 * L, 0.016 * L)                     -- ...turned down
    color(shade)
    p({ -0.5, 0.06, -0.26, 0.03, -0.26, 0.045, -0.5, 0.1 })                -- the stock's lower edge
    r(-0.2, 0.012, 0.53, 0.012)                                            -- the forend's lower edge
    r(0.16, -0.016, 0.02, 0.04)                                            -- band
    r(0.31, -0.017, 0.035, 0.041)                                          -- nose cap
end

-- the game's side-view Kar98k (side_k98, main.lua ~2694) in that pale metal, cut to the
-- gun's own box: wood near the light tint, the black metal at the shade, lit from the
-- top; and its silhouette in the outline colour. nil if the picture is missing.
local function isPicture(v)
    return type(v) == "userdata" and type(v.typeOf) == "function" and v:typeOf("Drawable")
end

local function pixels(picture)
    local w, h = picture:getDimensions()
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

local paleGun -- { fill, shape } once made; false if it could not be
local function paleK98()
    if paleGun ~= nil then return paleGun or nil end
    paleGun = false
    local pic = rawget(_G, "side_k98")
    if not isPicture(pic) then return nil end
    local data = pixels(pic)
    local w, h = data:getDimensions()
    local x0, y0, x1, y1 = w, h, -1, -1
    for y = 0, h - 1 do
        for x = 0, w - 1 do
            local _, _, _, a = data:getPixel(x, y)
            if a > 0.5 then
                x0, y0, x1, y1 = math.min(x0, x), math.min(y0, y), math.max(x1, x), math.max(y1, y)
            end
        end
    end
    if x1 < 0 then return nil end
    local fill = love.image.newImageData(x1 - x0 + 1, y1 - y0 + 1)
    local shape = love.image.newImageData(x1 - x0 + 1, y1 - y0 + 1)
    for y = y0, y1 do
        for x = x0, x1 do
            local r, g, b, a = data:getPixel(x, y)
            if a > 0 then
                local k = math.min(1, (0.299 * r + 0.587 * g + 0.114 * b) / 0.45) -- wood ~1, black 0
                local lit = 1 - 0.12 * (y - y0) / math.max(1, y1 - y0)
                local c = {}
                for i = 1, 3 do c[i] = (RIFLE_DETAIL[i] + (RIFLE_LIGHT[i] - RIFLE_DETAIL[i]) * k) * lit end
                fill:setPixel(x - x0, y - y0, c[1], c[2], c[3], a)
                shape:setPixel(x - x0, y - y0, RIFLE_OUTLINE[1], RIFLE_OUTLINE[2], RIFLE_OUTLINE[3], a)
            end
        end
    end
    paleGun = { fill = lg.newImage(fill), shape = lg.newImage(shape) }
    paleGun.fill:setFilter("linear", "linear")
    paleGun.shape:setFilter("linear", "linear")
    return paleGun
end

local function lightning(cx, cy, r, c)
    local pts = { cx - r * 0.9, cy - r * 0.35, cx - r * 0.1, cy - r * 0.35, cx - r * 0.35, cy + r * 0.1,
        cx + r * 0.9, cy - r * 0.05, cx + r * 0.25, cy + r * 0.45 }
    lg.setLineJoin("miter")
    lg.setLineWidth(3 * S)
    color(darker(c, 0.3))
    lg.line(pts)
    lg.setLineWidth(1.7 * S)
    color(c)
    lg.line(pts)
    lg.setLineWidth(1)
end

local textFont
local function cuffText(text, c)
    textFont = textFont or lg.newFont(9 * S)
    local old = lg.getFont()
    lg.setFont(textFont)
    local w, h = textFont:getWidth(text), textFont:getHeight()
    color(darker(c, 0.25))
    lg.print(text, CX - w / 2 + 0.5 * S, CY - h / 2 + 0.5 * S)
    color(c)
    lg.print(text, CX - w / 2, CY - h / 2)
    lg.setFont(old)
end

-- ---------------------------------------------------------------- the ribbons
-- name: the German decoration (madeUp: no such award, a name in its style); desc: only where the game's
-- text names a side's units; draw: our picture (nil keeps the game's own).
local function warMeritCross(n)
    return function()
        cloth(WAR_MERIT)
        local gap = 15 * S
        for i = 1, n do diamond(CX + (i - (n + 1) / 2) * gap, CY, 5.5 * S, SILVER) end
    end
end

-- The field marshal's baton (Marschallstab): a short staff of red velvet strewn with gold
-- (the Heer's: small Iron Crosses and eagles, here gold dots), gold caps at both ends.
local VELVET = { 0.60, 0.07, 0.09 }
local function marshalBaton(cx, cy, len, angle)
    turned(cx, cy, angle, function()
        local h = len / 2
        bar(-h, 0, h, 0, 4.6 * S, VELVET)
        lg.setLineWidth(1.1 * S)
        color(lighter(VELVET, 0.3))
        lg.line(-h + 2 * S, -1.2 * S, h - 2 * S, -1.2 * S)
        lg.setLineWidth(1)
        for i = -2, 2 do
            color(GOLD)
            lg.circle("fill", i * len / 6.2, 0.3 * S, 0.8 * S)
        end
        for _, x in ipairs({ -h, h }) do
            color(darker(GOLD, 0.35))
            lg.rectangle("fill", x - 2.7 * S, -3.5 * S, 5.4 * S, 7 * S, 1.2 * S)
            color(GOLD)
            lg.rectangle("fill", x - 2.1 * S, -2.9 * S, 4.2 * S, 5.8 * S, 1 * S)
            color(lighter(GOLD, 0.5))
            lg.rectangle("fill", x - 1.7 * S, -2.6 * S, 3.4 * S, 1.2 * S, 0.5 * S)
        end
    end)
end
-- the generals' colours: their red collar patches with the gold embroidery, on field grey
local GENERALS = { { RED, 4 }, { GOLD, 2 }, { FIELD_GREY, 16 }, { GOLD, 2 }, { RED, 4 } }

-- one of the game's Kar98ks, pale with a dark outline (ribbon 82's), centred, turned by angle
local function paleRifle(cx, cy, k, angle)
    local gun = paleK98()
    if not gun then
        turned(cx, cy, angle, function() kar98k(60 * S, RIFLE_LIGHT, RIFLE_SHADE) end)
        return
    end
    local w, h = gun.fill:getDimensions()
    local function put(img, dx, dy)
        lg.push()
        lg.translate(cx + dx, cy + dy)
        lg.rotate(angle)
        lg.scale(k, k)
        lg.draw(img, 0, 0, 0, 1, 1, w / 2, h / 2)
        lg.pop()
    end
    lg.setColor(1, 1, 1, 1)
    for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { -1, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 } }) do
        put(gun.shape, d[1] * 0.8 * S, d[2] * 0.8 * S)
    end
    put(gun.fill, 0, 0)
end

G.RIBBONS = {
    -- The officers' two ribbons (owner, 2026-12-14): not the game's, kept out of player.ribs
    -- (see "the officers' ribbons" below), numbered past the game's own and the co-op mod's
    -- (mnb_coop's are 201-203).
    [301] = { name = "Marschallstab", madeUp = true,
        desc = "\n Raise an officer to Generalfeldmarschall\n in one game. Your officers start as Oberleutnant.",
        draw = function()
            cloth(GENERALS)
            marshalBaton(CX, CY, 46 * S, -0.32)
        end },
    [302] = { name = "Marschallstab des Volkssturms", madeUp = true,
        desc = "\n Raise a Volkssturm officer to Generalfeldmarschall.\n Volkssturm morale no longer halved, 70% for a better\n gun, and every game starts with a Volkssturm\n officer and 2 men.",
        draw = function()
            cloth(DARK_FIELD)
            paleRifle(CX, CY, 0.62 * S, 0.3) -- the old men's old rifle
            marshalBaton(CX, CY, 42 * S, -0.32)
        end },
    [61] = { name = "Kriegsverdienstmedaille", draw = function()
        cloth(WAR_MERIT)
        disc(CX, CY, 5 * S, BRONZE)
    end },
    [62] = { name = "Rotkreuz-Ehrenzeichen", draw = function() cloth(RED_CROSS) end },
    [63] = { name = "Eisernes Kreuz 2. Klasse", draw = function() cloth(IRON_CROSS) end },
    [64] = { name = "Eisernes Kreuz 1. Klasse", draw = function()
        cloth(IRON_CROSS)
        crossPattee(CX, CY, 7 * S, BLACK, SILVER)
    end },
    [65] = { name = "Deutsches Kreuz in Gold", draw = function()
        cloth(DARK_FIELD)
        rayStar(CX, CY, 11 * S, GOLD)
    end },
    [66] = { name = "Infanterie-Sturmabzeichen in Bronze", draw = function()
        cloth(FIELD)
        wreath(CX, CY, 7 * S, 9.5 * S, BRONZE)
        rifle(CX, CY, 20 * S, -0.75, BRONZE)
    end },
    [67] = { name = "Cholmschild", draw = function()
        cloth(FIELD)
        metalShape(SHIELD, CX, CY, 18 * S, SILVER)
        color(darker(SILVER, 0.45))
        lg.rectangle("fill", CX - 8 * S, CY - 8 * S, 16 * S, 3 * S)
    end },
    [68] = { name = "Ehrenblattspange", draw = function()
        cloth(IRON_CROSS)
        lg.setLineWidth(3 * S)
        color(darker(GOLD, 0.35))
        lg.circle("line", CX, CY, 6 * S)
        lg.setLineWidth(1.8 * S)
        color(GOLD)
        lg.circle("line", CX, CY, 6 * S)
        lg.setLineWidth(1)
    end },
    [69] = { name = "Ritterkreuz des Eisernen Kreuzes", draw = function()
        cloth(IRON_CROSS)
        crossPattee(CX, CY, 10.5 * S, BLACK, SILVER)
    end },
    [70] = { name = "Verwundetenabzeichen", draw = function()
        cloth(FIELD)
        wreath(CX, CY, 9 * S, 9.5 * S, SILVER)
        color(SILVER)
        shape(scaled(HELMET, CX, CY + 1 * S, 15.5 * S))
        color(BLACK)
        shape(scaled(HELMET, CX, CY + 1 * S, 14 * S))
    end },
    [71] = { name = "Kriegsverdienstkreuz 2. Klasse", draw = warMeritCross(1) },
    [72] = { name = "Kriegsverdienstkreuz 1. Klasse", draw = warMeritCross(2) },
    [73] = { name = "Ritterkreuz des Kriegsverdienstkreuzes", draw = warMeritCross(3) },
    [74] = { name = "Grillspange", madeUp = true },
    [75] = { name = "Infanterie-Sturmabzeichen in Silber", draw = function()
        cloth(FIELD)
        wreath(CX, CY, 7 * S, 9.5 * S, SILVER)
        rifle(CX, CY, 20 * S, -0.75, SILVER)
    end },
    [76] = { name = "Nachrichtenspange", madeUp = true, draw = function()
        cloth(SIGNALS)
        lightning(CX, CY, 11 * S, LEMON)
    end },
    [77] = { name = "Nahkampfspange" },
    [78] = { name = "Demjanskschild", draw = function()
        cloth(FIELD)
        metalShape(SHIELD, CX, CY, 20 * S, SILVER)
        crossedSwords(CX, CY + 1 * S, 5 * S, darker(SILVER, 0.5))
    end },
    [79] = { name = "Dienstauszeichnung", draw = function()
        cloth(SERVICE)
        disc(CX, CY, 4.5 * S, SILVER)
    end },
    [80] = { name = "Deutsches Kreuz in Silber", draw = function()
        cloth(DARK_FIELD)
        rayStar(CX, CY, 11 * S, SILVER)
    end },
    [81] = { name = "Frontflugspange für Schlachtflieger", desc = "\n Kill 100 Americans with artillery. Future arty \n calls will have 3 more rounds in it.",
        draw = function()
            cloth(FLYERS)
            crossedSwords(CX, CY, 8 * S, SILVER)
        end },
    -- the game's picture is the US infantry's crossed rifles: ours cross two of the game's
    -- own Kar98ks (its side_k98 picture) recoloured to the same pale metal, with a dark
    -- outline, on no cloth (owner's idea). Without that picture, drawn ones.
    [82] = { name = "Jägerabzeichen", transparent = true, draw = function()
        local gun = paleK98()
        if gun then
            local w, h = gun.fill:getDimensions()
            local k, angle = 0.7 * S, 0.22 -- the butts inside the bottom edge, the muzzles below the top
            local function put(img, side, dx, dy)
                lg.push()
                lg.translate(CX + dx, CY + dy)
                lg.rotate(side * angle)
                lg.scale(side * k, k)
                lg.draw(img, 0, 0, 0, 1, 1, w / 2, h / 2)
                lg.pop()
            end
            for _, side in ipairs({ 1, -1 }) do -- the game's way round first (muzzle up left), the mirrored one over it
                lg.setColor(1, 1, 1, 1)
                for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { -1, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 } }) do
                    put(gun.shape, side, d[1] * 0.8 * S, d[2] * 0.8 * S)
                end
                put(gun.fill, side, 0, 0)
            end
            return
        end
        local angle, L = 0.24, 66 * S
        for _, side in ipairs({ -1, 1 }) do -- the right-hand rifle first, the other over it
            local function at(dx, dy, fn)
                lg.push()
                lg.translate(CX + dx, CY - 2.5 * S + dy)
                lg.scale(side, 1)
                lg.rotate(-angle)
                fn()
                lg.pop()
            end
            for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { -1, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 } }) do
                at(d[1] * 1.2 * S, d[2] * 1.2 * S, function() kar98k(L, RIFLE_OUTLINE, RIFLE_OUTLINE) end)
            end
            at(0, 0, function() kar98k(L, RIFLE_LIGHT, RIFLE_SHADE) end)
        end
    end },
    -- the Knight's Cross ladder (owner, 2026-12-13): 69 the cross, 83 with the Oak Leaves,
    -- 107 with Oak Leaves and Swords; each needs the one before (rules below)
    [83] = { name = "Ritterkreuz mit Eichenlaub",
        desc = "\n Hold the Ritterkreuz. From then on: 50 games\n that each reach wave 75, under 1000 deploys in all\n (deploys in shorter games count too, a squad is one).\n 20% for one more man in each squad you buy,\n taunt timer 5 sec less.",
        draw = function() knightsCross(false) end },
    [84] = { name = "Westwall-Ehrenzeichen", draw = function() cloth(WESTWALL) end },
    [85] = { name = "Ärmelband Brandenburg", desc = "\n Deploy 100 Brandenburgers. Riflemen or Volkssturm \n deployed will have 1% to be Brandenburgers.",
        draw = function()
            cloth(CUFF_TITLE)
            cuffText("Brandenburg", SILVER)
        end },
    [86] = { name = "Tapferkeitsspange", madeUp = true },
    [87] = { name = "Panzervernichtungsabzeichen", desc = "\n Destroy 25 tanks. 1% to have a Panzerschreck \n man at the start of every games.",
        draw = function()
            cloth(TANK_BADGE)
            tank(CX + 4 * S, CY + 1 * S, 24 * S, BLACK)
        end },
    [106] = { name = "Weihnachtsspange", madeUp = true },
    [107] = { name = "Ritterkreuz mit Eichenlaub und Schwertern",
        desc = "\n Hold the Eichenlaub, then reach wave 300 in one game\n with at most 1 deploy per 4 waves (a squad is one).\n Free Fallschirmjäger drop!!",
        draw = function() knightsCross(true) end },
}
-- for the campaign's ribbons (script_warRibbons.lua)
G.RIBBON_KIT = { S = S, W = W, H = H, CX = CX, CY = CY, color = color, darker = darker, cloth = cloth, disc = disc,
    wreath = wreath, crossedSwords = crossedSwords, lightning = lightning, diamond = diamond,
    BRONZE = BRONZE, SILVER = SILVER, GOLD = GOLD, FIELD = FIELD, FLYERS = FLYERS, IRON_CROSS = IRON_CROSS,
    SERVICE = SERVICE, SIGNALS = SIGNALS, LEMON = LEMON }
G.RIBBONS[68].desc = "\n Face 100 deployments of special troops\n  (Rangers or Airborne). +1 tp to maximum"

-- ---------------------------------------------------------------- pictures
local function render(draw, transparent)
    local big = lg.newCanvas(W, H)
    lg.push("all")
    lg.setCanvas(big)
    if transparent then lg.clear(0, 0, 0, 0) else lg.clear(0, 0, 0, 1) end
    lg.origin()
    draw()
    lg.pop()
    local small = lg.newCanvas(75, 28)
    lg.push("all")
    lg.setCanvas(small)
    lg.clear(0, 0, 0, 0)
    lg.origin()
    lg.setColor(1, 1, 1, 1)
    big:setFilter("linear", "linear")
    lg.draw(big, 0, 0, 0, 1 / S, 1 / S)
    lg.pop()
    return lg.newImage(small:newImageData())
end

local pictures -- id -> our picture, made once (nil: not yet; false: failed)
function G.ribbonPictures()
    if pictures == nil then
        lg = love.graphics
        local ok, made = pcall(function()
            local p = {}
            for id, r in pairs(G.RIBBONS) do
                if r.draw then p[id] = render(r.draw, r.transparent) end
            end
            return p
        end)
        pictures = ok and made or false
        if not ok then print("[germanSide] ribbon pictures failed: " .. tostring(made)) end
    end
    return pictures or nil
end

-- ---------------------------------------------------------------- the swap
-- The German side is shown on the main menu when it is chosen there, and in Classic
-- when the career loaded is the German one.
function G.ribbonsGerman()
    if type(player) ~= "table" then return false end
    if player.gameType == 1 then return player.gsSide == "german" end
    return player.gsWantSide == "german"
end

local original = {} -- global name -> { the game's value (may be nil) }, taken when ours went in
local shown = false

local function putIn(global, ours)
    local now = rawget(_G, global)
    if now ~= ours then
        original[global] = { now } -- (taken again if the game set it anew, a language change)
        _G[global] = ours
    end
end

local function ours(id)
    local r = G.RIBBONS[id]
    local pics = pictures or nil
    return {
        ["ribName_" .. id] = r.name,
        ["ribDesc_" .. id] = r.desc,
        ["rib" .. id] = pics and pics[id] or nil,
    }
end

function G.applyRibbons(german)
    if german then
        if pictures == nil and love.graphics and love.graphics.newCanvas then G.ribbonPictures() end
        for id in pairs(G.RIBBONS) do
            for global, value in pairs(ours(id)) do putIn(global, value) end
        end
        shown = true
    elseif shown then
        for id in pairs(G.RIBBONS) do
            for global, value in pairs(ours(id)) do
                -- back to the game's, unless something else has changed it since
                if rawget(_G, global) == value and original[global] then _G[global] = original[global][1] end
            end
        end
        shown = false
    end
end

-- ---------------------------------------------------------------- the Knight's Cross ladder
-- The game's 107 (the VC) asks for 10,000 waves in under 100 games with under 2,500 men,
-- a test of patience the German career would have to suffer twice; its 83 (Infantry
-- Specialist: 50 games under 1,000 men) can be lost for good by an early mistake. On the
-- German side they become the Knight's Cross's higher grades, each a Knight's Cross
-- earned again on top of the one before (owner, 2026-12-13):
--   69  Ritterkreuz: the game's own rule (Medal of Honor).
--   83  mit Eichenlaub: hold the Ritterkreuz; from the moment you got it, play
--       LADDER.oak.games games that reach wave LADDER.oak.gameWave (quitting early adds
--       nothing) with fewer than LADDER.oak.men deploys in all, short games' included.
--       Spend that many first and it is out of reach, for good.
--   107 mit Eichenlaub und Schwertern: hold the Eichenlaub, then one great game: reach
--       wave LADDER.swords.wave never having more deploys than one per menEvery waves
--       (owner: 300, "150 is way too easy"). A game over the pace can't earn it; the
--       next one can.
-- Deploys count the way the game counts toward its VC (player.mnb2vcDeploy: a German
-- squad is one, an officer's free men none); the men a game starts with are free.
-- Rewards (owner): 83 keeps the game's (the taunt 5 s quicker) and adds, on the German
-- side, a LADDER.oak.extraMan % chance of one more man in each squad you buy (free, and
-- not a deploy; owner: one reward only, so no skill bonus with it); 107 keeps the game's free paradrop each game. No hints or progress are ever shown
-- (owner: as with the game's VC, the player keeps count himself; a ribbon's text is
-- only seen once it is earned).
G.LADDER = {
    oak = { games = 50, gameWave = 75, men = 1000, extraMan = 20 }, -- owner: wave 75 (50 is the para challenge's)
    swords = { wave = 300, menEvery = 4 },
}

local function germanClassic()
    return G.active and G.active() and type(player) == "table" and player.gameType == 1
end

local function has(n) return type(player.ribs) == "table" and hasRib and hasRib(n) end
local function deployed() return tonumber(player.mnb2vcDeploy) or 0 end
local function wave() return tonumber(player.currentWave) or 0 end

-- the Swords: the men deployed this game since its start, and how many the pace allows by now
function G.paceCount()
    local used = deployed() - (tonumber(player.gsPaceStart) or 0)
    return used, math.floor(wave() / G.LADDER.swords.menEvery)
end

function G.swordsEarned()
    if not (type(player) == "table" and has(83) and not has(107)) then return false end
    if player.gsPaceBroken or player.gsPaceStart == nil then return false end
    local used, allowed = G.paceCount()
    return used <= allowed and wave() >= G.LADDER.swords.wave
end

function G.oakEarned()
    if not (type(player) == "table" and has(69) and not has(83) and player.gsOakTracking) then return false end
    local L = G.LADDER.oak
    return (player.gsOakGames or 0) >= L.games and (player.gsOakMen or 0) < L.men
end

-- a fresh game (not a saved one going on): its starting men are free for both counts
local vanillaPreAdmin = preMNB2Admin
function preMNB2Admin(...)
    local fresh = type(player) == "table" and player.ui_gameStarted == 0
    local results = { vanillaPreAdmin(...) }
    if fresh and type(player) == "table" and player.gameType == 1 then
        player.gsPaceStart = deployed()
        player.gsPaceBroken = nil
        player.gsOakSeen = deployed()
        player.gsOakGameCounted = nil
        -- the Volkssturm marshal's free start (G.volksStart, the first frame of the game)
        if germanClassic() and G.hasOfficerRib and G.hasOfficerRib(G.OFFICER_RIBS.volks) then player.gsVolksStart = true end
    end
    return unpack(results)
end

-- The Eichenlaub's reward, the extra man: asked by the reinforcement bar (script_reinforcements.lua G.recruit) for each
-- squad bought; 1 on a LADDER.oak.extraMan % roll, said like the game's ribbon procs.
function G.extraMan()
    if not (germanClassic() and has(83) and randNbr) then return 0 end
    if randNbr(100) > G.LADDER.oak.extraMan then return 0 end
    local s = rawget(_G, "ribProc")
    if s and s.clone then s:clone():play() end
    if anounceStuff then anounceStuff("Eichenlaub: one more man!") end
    return 1
end

-- each frame of a German game
function G.watchLadder()
    if not germanClassic() then return end
    -- The counts below are never shown or announced (owner: like the game's VC, you find out
    -- when you have it; keeping count is the player's own work).
    -- the Swords' pace in this game
    if not player.gsPaceBroken then
        if player.gsPaceStart == nil then
            -- a game saved before this rule existed: only a game just begun can still count
            if wave() <= 1 then player.gsPaceStart = deployed() else player.gsPaceBroken = true end
        else
            local used, allowed = G.paceCount()
            if used > allowed then player.gsPaceBroken = true end
        end
    end
    -- the Eichenlaub's count, from the Ritterkreuz on
    if has(69) and not has(83) then
        local L = G.LADDER.oak
        if not player.gsOakTracking then
            player.gsOakTracking, player.gsOakMen, player.gsOakGames = true, 0, 0
            player.gsOakSeen = deployed()
        end
        local d = deployed() - (tonumber(player.gsOakSeen) or deployed())
        if d > 0 then player.gsOakMen = (player.gsOakMen or 0) + d end
        player.gsOakSeen = deployed()
        if (player.gsOakMen or 0) >= L.men then player.gsOakLost = true end
        if not player.gsOakGameCounted and wave() >= L.gameWave then
            player.gsOakGameCounted = true
            player.gsOakGames = (player.gsOakGames or 0) + 1
        end
    end
end

-- the game checks 83 and 107 at every wave (spawnMNB2Wave): on the German side, the ladder
local vanillaCheckRib = checkRibCondition
function checkRibCondition(nbr, ...)
    if (nbr == 83 or nbr == 107) and germanClassic() then
        if (nbr == 83 and G.oakEarned()) or (nbr == 107 and G.swordsEarned()) then
            player.ribs[#player.ribs + 1] = nbr
            if announceRibbon then announceRibbon(nbr) end
        end
        return
    end
    return vanillaCheckRib(nbr, ...)
end

-- ---------------------------------------------------------------- the officers' ribbons
-- (owner, 2026-12-14: "reaching rank 11 on an officer, especially a Volksturm, should be its
-- own ribbon")
--   301 Marschallstab: one of your officers reaches Generalfeldmarschall (script_ranks.lua) in a
--       game. Reward: your officers start as Oberleutnant (script_ranks.lua officerRankFor).
--   302 Marschallstab des Volkssturms: a Volkssturm officer does. Rewards: Volkssturm morale no
--       longer halved and 70% for a better gun (script_reinforcements.lua), and every game starts
--       with a free Volkssturm officer and two Volkssturm (OFFICER_RIBS.startMen; not deploys).
-- They are not the game's ribbons, so they never go into player.ribs, where the game would draw
-- and name every number it finds even with this mod off (a crash for one it doesn't know).
-- They live in player.gsOfficerRibs (the career's own save, and the menu profile's copy, traded
-- between the sides like the Classic numbers: script_side.lua G.MIRROR), and join player.ribs only
-- while the main menu's Career page is drawn and its tooltips made.
-- (0.13.0 numbered them 201 and 202, which the co-op mod's own ribbons use: such a save's are
-- renumbered when read, OLD_NUMBERS.)
G.OFFICER_RIBS = { marschall = 301, volks = 302, startMen = 2 }
local OLD_NUMBERS = { [201] = 301, [202] = 302 }

local function officerRibs(p)
    p = p or player
    if type(p) ~= "table" then return nil end
    if type(p.gsOfficerRibs) ~= "table" then p.gsOfficerRibs = {} end
    local list = p.gsOfficerRibs
    for i, r in ipairs(list) do
        if OLD_NUMBERS[r] then list[i] = OLD_NUMBERS[r] end
    end
    return list
end

function G.hasOfficerRib(n)
    if type(player) ~= "table" or type(player.gsOfficerRibs) ~= "table" then return false end
    for _, r in ipairs(officerRibs()) do if r == n then return true end end
    return false
end

local function giveOfficerRib(n)
    if G.hasOfficerRib(n) then return false end
    local list = officerRibs()
    list[#list + 1] = n
    if announceRibbon then announceRibbon(n) end
    return true
end

-- an officer of yours just reached the top rank (script_ranks.lua promote)
function G.officerMaxed(officer)
    if not germanClassic() then return end
    giveOfficerRib(G.OFFICER_RIBS.marschall)
    if type(officer) == "table" and officer.gsGroup == "volks" then giveOfficerRib(G.OFFICER_RIBS.volks) end
end

-- the 302's free start: a Volkssturm officer and his men, once the fresh game is under way
function G.volksStart()
    if not (germanClassic() and player.gsVolksStart and G.enlistFree) then return 0 end
    player.gsVolksStart = nil
    local made = 0
    if G.enlistFree("volks", "officer") then made = made + 1 end
    for _ = 1, G.OFFICER_RIBS.startMen do
        if G.enlistFree("volks", "rifle") then made = made + 1 end
    end
    return made
end

-- the Career page (main menu page 2): ours join the game's for the draw and the tooltips
local function withOfficerRibs(fn, ...)
    if not (type(player) == "table" and menuPage == 2 and G.ribbonsGerman() and type(player.ribs) == "table") then return fn(...) end
    local list = {}
    for _, r in ipairs(type(player.gsWarRibs) == "table" and player.gsWarRibs or {}) do list[#list + 1] = r end -- (the war's own: script_warHonours.lua)
    for _, r in ipairs(type(player.gsOfficerRibs) == "table" and officerRibs() or {}) do list[#list + 1] = r end
    if #list == 0 then return fn(...) end
    local before = #player.ribs
    for _, r in ipairs(list) do player.ribs[#player.ribs + 1] = r end
    local results = { pcall(fn, ...) }
    for i = #player.ribs, before + 1, -1 do player.ribs[i] = nil end -- always out again, even on an error
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

local vanillaDrawState1 = drawState1
function drawState1(...) return withOfficerRibs(vanillaDrawState1, ...) end

local vanillaButtonUpdateMenu = buttonUpdateMenu
function buttonUpdateMenu(...) return withOfficerRibs(vanillaButtonUpdateMenu, ...) end

-- Leaving Classic, the game hands the Classic save's ribbons to the menu profile (storeRibs,
-- then saveRibs once the profile is loaded): ours go along.
local carried = nil
local vanillaStoreRibs = storeRibs
function storeRibs(...)
    carried = nil
    if type(player) == "table" and player.gameType == 1 and player.gsSide == "german"
        and type(player.gsOfficerRibs) == "table" then
        carried = {}
        for i, r in ipairs(officerRibs()) do carried[i] = r end
    end
    return vanillaStoreRibs(...)
end

local vanillaSaveRibs = saveRibs
function saveRibs(...)
    local results = { vanillaSaveRibs(...) }
    if carried and type(player) == "table" and player.gsWantSide == "german" then
        for _, r in ipairs(carried) do
            if not G.hasOfficerRib(r) then table.insert(officerRibs(), r) end
        end
    end
    carried = nil
    return unpack(results)
end

local vanillaUpdate = love.update
function love.update(...)
    local results = { vanillaUpdate(...) }
    G.applyRibbons(G.ribbonsGerman())
    G.watchLadder()
    G.volksStart()
    return unpack(results)
end

return G
