-- =========================================================
-- germanSide: your men seen under trees and bushes
-- On this side cover is something you use: the Gebüsch you plant (script_build.lua), woods to wait
-- in. But the game draws its trees over the soldiers (drawState0, drawFiles.lua: the forest loop,
-- after the building roofs), so a man in a bush is gone from the screen. While the trees are drawn a
-- shader fades each one in a soft circle around every man of your side; the rest of the tree stays as
-- it was, and Americans stay hidden.
-- Happi Fixes has the same thing for both armies, with an option to turn it off ("See men under
-- trees"). With that mod loaded it is Happi Fixes' business and this file does nothing.
-- Called from two patches in qm.toml, inside the forest loop: at its first tree and after its last.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

-- inner: radius (world px) where the tree is most see-through; outer: where it is solid again;
-- alpha: how much of the tree is left over the man (0 = none, 1 = all); max: men a frame.
G.TREES = { inner = 20, outer = 40, alpha = 0.2, max = 64 }

local SHADER = [[
uniform vec2 gsMen[64];
uniform int gsCount;
uniform float gsInner;
uniform float gsOuter;
uniform float gsAlpha;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc)
{
    vec4 c = Texel(tex, tc) * color;
    float a = 1.0;
    for (int i = 0; i < 64; i++) {
        if (i >= gsCount) break;
        a = min(a, mix(gsAlpha, 1.0, smoothstep(gsInner, gsOuter, distance(sc, gsMen[i]))));
    }
    c.a *= a;
    return c;
}
]]

-- Another mod already fades the trees (its option decides, on or off).
function G.treesTaken()
    local hf = rawget(_G, "happiFixes")
    return type(hf) == "table" and hf.treeGhostsBegin ~= nil
end

local shader -- nil: not built yet; false: could not be built (the trees are then the game's)
local active, before = false, nil

local function begin()
    if shader == nil then shader = love.graphics.newShader(SHADER) end
    if not shader or type(player.deployedTroops) ~= "table" then return end
    local g, C = love.graphics, G.TREES
    -- the shader's screen coordinates are pixels of what is drawn to
    local canvas = g.getCanvas()
    local dpi = canvas and canvas:getDPIScale() or g.getDPIScale()
    local w, h = g.getPixelDimensions()
    if canvas then w, h = canvas:getPixelDimensions() end
    local x0, y0 = g.transformPoint(0, 0)
    local x1, y1 = g.transformPoint(1, 0)
    local scale = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2) * dpi
    if scale <= 0 then scale = dpi end
    local reach = C.outer * scale
    local men, n = {}, 0
    for _, d in ipairs(player.deployedTroops) do
        if d.faction == "allied" and d.dead == 0 and type(d.x) == "number" and type(d.y) == "number" then
            local sx, sy = g.transformPoint(d.x, d.y)
            sx, sy = sx * dpi, sy * dpi
            if sx > -reach and sx < w + reach and sy > -reach and sy < h + reach then
                n = n + 1
                men[n] = { sx, sy }
                if n >= C.max then break end
            end
        end
    end
    if n == 0 then return end
    shader:send("gsMen", unpack(men))
    shader:send("gsCount", n)
    shader:send("gsInner", C.inner * scale)
    shader:send("gsOuter", C.outer * scale)
    shader:send("gsAlpha", C.alpha)
    before = g.getShader()
    g.setShader(shader)
    active = true
end

-- before the first tree is drawn
function G.treesBegin()
    active = false
    if shader == false or G.treesTaken() or not (G.active and G.active()) then return end
    local ok, err = pcall(begin)
    if not ok then
        shader = false -- (one error and it stays off, so it can't repeat every frame)
        print("[germanSide] trees: " .. tostring(err))
    end
end

-- after the last one
function G.treesEnd()
    if active then
        love.graphics.setShader(before)
        active, before = false, nil
    end
end
