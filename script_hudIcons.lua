-- =========================================================
-- germanSide: German equipment on the rest of the battle's buttons (players' wish, 2026-12-24)
--   the TP star -> an Iron Cross; the gun menu's Thompson -> an MP 40
--   a man's upgrades: his next gun is shown and described as the German one he gets (script_weapons.lua
--   G.ownGun), and the skills that showed American gear show ours
-- Pens and round button: script_icons.lua, script_menuIcons.lua. Loaded after script_vehicles.lua (its
-- MENU_ICONS and MATCH_PICTURES do the swapping) and script_weapons.lua.
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local K = G.ICON_KIT
local hex, shape, INK = K.hex, K.shape, K.INK
local lg = love.graphics

local function active() return G.active and G.active() end

local function at(x, y, turn, draw)
    lg.push()
    lg.translate(x, y)
    lg.rotate(math.rad(turn))
    draw()
    lg.pop()
end

-- a picture of the game's with its olive cloth and paint turned field grey (as the Lagebericht's sleeve is)
local function fieldGrey(global)
    return function()
        local pic = rawget(_G, global)
        if not (type(pic) == "userdata" and pic.typeOf and pic:typeOf("Drawable")) then return end
        local w, h = pic:getDimensions()
        local copy = lg.newCanvas(w, h)
        lg.push("all")
        lg.origin()
        lg.setCanvas(copy)
        lg.clear(0, 0, 0, 0)
        lg.setColor(1, 1, 1, 1)
        lg.setBlendMode("replace", "premultiplied")
        lg.draw(pic, 0, 0)
        lg.pop()
        local data = copy:newImageData()
        data:mapPixel(function(_, _, r, g, b, a)
            if a > 0.3 and r < 0.4 and g >= r * 0.85 and b < g * 0.85 then -- (the button's own shade is lighter)
                local v = math.min(1, math.max(r, g) * 1.2)
                return v * 0.9, v, v * 0.93, a
            end
            return r, g, b, a
        end)
        lg.setColor(1, 1, 1, 1)
        lg.draw(lg.newImage(data), 23, 23, 0, 1, 1, w / 2, h / 2)
    end
end

-- a stick grenade, head up; band: the smoke one's white stripe
local function stick(head, band)
    shape("fill", { -1.9, -4, 1.9, -4, 1.9, 18, -1.9, 18 }, "a9793f")
    lg.setColor(hex("c99a5c"))
    lg.rectangle("fill", -1, -3, 0.9, 20)
    shape("fill", { -2.6, 15.5, 2.6, 15.5, 2.6, 19, -2.6, 19 }, "5b605c")
    shape("fill", { -5.2, -17, 5.2, -17, 5.2, -4, -5.2, -4 }, head)
    lg.setColor(1, 1, 1, 0.22)
    lg.rectangle("fill", -3.9, -16, 2, 11)
    if band then
        lg.setColor(hex("f1efe2"))
        lg.rectangle("fill", -4.4, -11.5, 8.8, 3)
    end
end

local DRAWN = {
    -- the gun menu's button: the game's own MP 40 (owner), muzzle up where its Thompson's is. The gun
    -- fills 33-87 by 39-63 of its picture
    gsMp40 = function()
        local pic = rawget(_G, "side_mp40")
        if not (type(pic) == "userdata" and pic.typeOf and pic:typeOf("Drawable")) then return end
        local min, mag = pic:getFilter()
        pic:setFilter("nearest", "nearest") -- (drawn at 4x and shrunk: sharper so)
        lg.setColor(1, 1, 1, 1)
        lg.draw(pic, 23, 23, math.rad(-45), -0.85, 0.85, 60, 51)
        pic:setFilter(min, mag)
    end,
    gsFunk = fieldGrey("radioProceeduresIcon"),
    gsSturm = fieldGrey("light_skill_3"),
    gsVerband = fieldGrey("medic_skill_1"),
    gsStiel = function() at(23, 23, 35, function() stick("59605c") end) end,
    gsNebelstiel = function()
        lg.setColor(hex(INK))
        for _, p in ipairs({ { 11, 12, 6.2 }, { 18, 8.5, 5.2 }, { 9, 20, 5 } }) do lg.circle("fill", p[1], p[2], p[3], 24) end
        lg.setColor(hex("f1efe8"))
        for _, p in ipairs({ { 11, 12, 5 }, { 18, 8.5, 4 }, { 9, 20, 3.8 } }) do lg.circle("fill", p[1], p[2], p[3], 24) end
        at(24, 24, 35, function() stick("7a827d", true) end)
    end,
    -- the engineer's rocket: a Panzerschreck with its shield
    gsSchreck = function()
        at(23, 23, -42, function()
            shape("fill", { -9, 3, -6, 3, -7.5, 11, -10.5, 10.4 }, "4b4e51")            -- grips
            shape("fill", { 2, 3, 5, 3, 4, 10, 1, 9.5 }, "4b4e51")
            shape("fill", { -22, -3.2, 22, -3.2, 22, 3.2, -22, 3.2 }, "b39a58")         -- the tube
            lg.setColor(hex("d3bd7e"))
            lg.rectangle("fill", -21, -2.2, 42, 1.4)
            lg.setColor(hex("6b7a45"))
            lg.rectangle("fill", -16, -0.6, 6, 3)
            lg.rectangle("fill", 14, -0.6, 5, 3)
            shape("fill", { 5, -10, 11, -10, 11, 8, 5, 8 }, "a48b4c")                   -- the shield
            shape("fill", { 7, -8, 10, -8, 10, -5, 7, -5 }, "2c2f30")                   -- its window
        end)
    end,
    -- a trench card's TP, the star on red
    gsTpCard = function()
        lg.setColor(hex("7c2218"))
        lg.circle("fill", 23, 23, 20.4, 48)
        K.ironCross()
    end,
}
for name, draw in pairs(DRAWN) do G.addIconDrawing(name, draw) end
-- behind the TP number: no button round it, plain and see-through as the game's star is (owner, 2026-12-24)
G.addIconDrawing("gsTpCross", K.plainCross, 0.5)

-- while the battle's main bar draws (the reinforcements' button is the cross alone, no man: owner)
G.MENU_ICONS[0] = { gearIcon = "gsMp40", playerSkillIcon1 = "eisernesKreuz", radioProceeduresIcon = "gsFunk" }
-- all through a German battle: the skills on a man's own menu (officer_skill_3 and commando_skill_3 are the
-- vehicles he calls, comms_skill_1 to 3 the planes and guns)
for name, icon in pairs({
    tpStar = "gsTpCross", consumableTPIcon = "gsTpCard", spec_officer = "eisernesKreuz", officer_skill_1 = "eisernesKreuz",
    officer_skill_3 = "panzer4", commando_skill_3 = "kubel", comms_skill_1 = "fw190", comms_skill_2 = "stuka",
    comms_skill_3 = "leFHStrike", engy_skill_1 = "gsSchreck", light_skill_1 = "gsNebelstiel", light_skill_2 = "gsStiel",
    light_skill_3 = "gsSturm", medic_skill_1 = "gsVerband",
}) do G.MATCH_PICTURES[name] = icon end

-- their words (script_weapons.lua puts these in for a German battle)
G.GUN_MENU_TEXTS.engy_skillText_1 = "Panzerschreck, fire an anti tank rocket."
G.GUN_MENU_TEXTS.commando_skillText_3 = "Kübelwagen, your commando knows some Brandenburgers who drive one full of guns and are looking for trouble. Duration 3 min."

-- ---------------------------------------------------------------- his next gun
-- The game shows side_<the US gun> and weaponText_<it> (displaySkillMenu, urb_engine.lua ~26632); he gets
-- the German one a frame after he takes it.
local function nextGun(id)
    local i = active() and type(convertedId) == "function" and convertedId(id)
    local d = type(i) == "number" and player.deployedTroops[i]
    local list = d and type(player.unlock) == "table" and player.unlock[d.spec]
    local us = list and list[(tonumber(d.weaponUpgrade) or 0) + 1]
    return us, us and G.ownGun(us)
end

local pictures = {}
local function gunPicture(us, german)
    local key = us .. ">" .. german
    if pictures[key] == nil then
        local ok, picture = pcall(G.menuPicture, rawget(_G, "side_" .. german), rawget(_G, "side_" .. us))
        pictures[key] = ok and picture or false
    end
    return pictures[key]
end

local vanillaSkillMenu = displaySkillMenu
function displaySkillMenu(id, ...)
    local us, german = nextGun(id)
    local picture = german and G.makeGunPictures() and gunPicture(us, german)
    if not picture then return vanillaSkillMenu(id, ...) end
    local name = "side_" .. us
    local real = _G[name]
    _G[name] = picture
    local results = { pcall(vanillaSkillMenu, id, ...) }
    _G[name] = real
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

local vanillaWeaponText = weaponTextSelector
function weaponTextSelector(...)
    local _, german = nextGun(specID)
    local name = german and "weaponText_" .. german
    if name and type(rawget(_G, name)) == "string" then return name end
    return vanillaWeaponText(...)
end

return G
