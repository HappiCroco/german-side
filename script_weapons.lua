-- =========================================================
-- GERMAN SIDE: INFANTRY WEAPONS (step 12, table agreed with the owner 2026-11-27)
-- A gun is whatever its tag says (weaponCreator, urb_engine.lua ~12876): its numbers,
-- its sound, its pictures in hand (top_/side_<tag>) and its hover-card text. So the
-- guns swap for real, by tag:
--   your men's US guns become German ones (OWN_GUNS: matched by the game's numbers
--   with the owner, tools/weaponPreview);
--   the attackers' German guns become real American ones (ENEMY_GUNS; owner: "armas
--   americanas de verdade", so no British Sten, Bren or Vickers for them; since 2026-12-25 some of the
--   Big Red One carry a Sten, at the owner's wish: script_crowd.lua G.BRO_GUNS).
-- When: every frame, after the game's own update, any soldier holding a gun on his
-- side's list gets the other one (a fresh gun, full magazine, as when bought). By then
-- the spawn functions are done with the fresh gun (they hand the specials their gear
-- by `weapon.tag == "k98"` inside the spawn call: ai.lua ~1952, mnb2.lua ~5829), and
-- it catches every way a gun arrives: spawns, the gun menu, crates, other mods.
-- The guns in your supply drops (lootables named side_<tag>) turn German the same way.
-- Kept as they are, both sides:
--   the shotgun (its close-range bonus and the commando's slam-fire switch go by the
--   tag "shotgun": urb_engine ~9928, slamin ~49943); the silenced Sten (stenMKVI: its
--   stealth goes by the tag; a captured gun, fit for Brandenburgers); the French MAS 36
--   and Chauchat (captured guns); the StG 44 "Vampir" (irstg44: its IR sight goes by
--   the tag and no US gun has one).
-- The gun menu (mnb2MenuDisplay 5) shows the German guns on the same buttons, same prices.
-- A new gun of ours: the scoped G33/40 (sniper tier 3), the scoped Kar98k's gun with
-- its own numbers (G.SCOPED_G33); pictures in script_weaponPictures.lua.
-- In Classic and the German campaign. (The campaign's "standard issue" battle condition re-arms
-- your men holding German guns with the Garand or the BAR, bcChecks ~757: here that comes out as
-- the Gewehr 43 and the ZB 26.)
-- =========================================================
germanSide = germanSide or {}
local G = germanSide

local function active()
    return G.active and G.active()
end

-- your side: the US gun -> the German one
G.OWN_GUNS = {
    -- rifles
    m1 = "k98", matchGarand = "g43", m1941 = "g43", t20 = "fg42", t22 = "stg44",
    springfield = "g98", ["1917"] = "g98",
    -- carbines
    m1Carbine = "svt40", m2Carbine = "vg15", m2CarbineA1 = "stg44", m1CarbinePara = "fg42",
    -- SMGs
    sten = "mp40", m3 = "m38", tommy = "mp41",
    -- automatic rifles and machine guns
    bar = "zb26", johnson = "zb26", bren = "mg15", m1919 = "mg34", vicker = "mg42",
    -- snipers
    scopedGarand = "scopedG43", scopedSpringfield = "scopedK98", scopedEnfield = "scopedG33",
    -- AT rifle
    boysRifle = "pz39",
}

-- In a campaign the Garand is a Gewehr 43, not a Kar98k (the last upgrade of an officer, a medic, an
-- engineer). The rifleman's own four, a new gun each time (owner, 2026-12-24; they were G43, G43, G43,
-- FG 42): the Kar98k he starts with (G.gunFor), then SVT-40, G43, FG 42.
G.CAMPAIGN_GUNS = { m1 = "g43", matchGarand = "svt40" }
G.CAMPAIGN_RIFLEMAN = "k98"

-- the attackers: the German gun -> a US one. The plain Kar98k (most of them) becomes the
-- Springfield, another 5-round bolt rifle: the M1 Garand it was until 2026-11-29 (semi-auto,
-- 8 rounds) out-shot your Kar98ks, the owner found ("tá de sacanagem"). The G98 -> M1917.
G.ENEMY_GUNS = {
    k98 = "springfield", g43 = "m1941", fg42 = "t20", g98 = "1917", g33 = "m1Carbine",
    svt40 = "m1Carbine", vg15 = "m2Carbine", stg44 = "m2CarbineA1",
    mp40 = "m3", ppsh41 = "m3", m38 = "tommy", mp41 = "tommy",
    zb26 = "bar", mg15 = "johnson", mg34 = "m1919", mg42 = "m1919",
    scopedK98 = "scopedSpringfield", scopedG43 = "scopedGarand", scopedG33 = "scopedSpringfield",
    pz39 = "boysRifle", -- (British: the US had no AT rifle; the Allies' one in the game)
}

-- the scoped G33/40: the scoped Kar98k (sound, recoil, rifle grenades) with these numbers
-- (owner: "pode ser", 2026-11-27)
G.SCOPED_G33 = { action = "bolt", ammo = 5, maxAmmo = 5, range = 600, damage = 120, bulk = 8, jam = 2 }

local vanillaWeaponCreator = weaponCreator
function weaponCreator(weapon, tag, ...)
    if tag ~= "scopedG33" or type(weapon) ~= "table" then return vanillaWeaponCreator(weapon, tag, ...) end
    local a, b = vanillaWeaponCreator(weapon, "scopedK98", ...)
    weapon.tag = "scopedG33"
    for k, v in pairs(G.SCOPED_G33) do weapon[k] = v end
    return a, b
end

-- the hover card and the crates read weaponText_<tag>; the game has none for these
G.GUN_TEXTS = {
    weaponText_scopedG43 = "Scoped G43, the semi automatic G43 fitted with a telescopic sight. Very good range and damage.",
    weaponText_scopedG33 = "Scoped G33/40, the short mountain troops' K98 fitted with a telescopic sight. Light, with extreme range and damage.",
    weaponText_mp41 = "MP41, the MP40's insides in a wooden stock. Steadier, a little more range.",
    weaponText_mg15 = "MG15, aircraft machine gun refitted for the ground. Big drum, decent range.",
    weaponText_pz39 = "PzB 39, German anti-tank rifle. Very long range.",
    weaponText_boysRifle = "Boys.55 anti material rifle that can punch through cover at a very good range. Extremely heavy.",
}
local function fillGunTexts()
    for name, text in pairs(G.GUN_TEXTS) do
        if rawget(_G, name) == nil then _G[name] = text end
    end
end

-- ---------------------------------------------------------------- re-arming
-- the German gun for one of your US guns, or nil
function G.ownGun(tag)
    return player.gameType == 0 and G.CAMPAIGN_GUNS[tag] or G.OWN_GUNS[tag]
end

-- the tag this soldier's gun should become, or nil
function G.gunFor(soldier)
    local weapon = type(soldier) == "table" and soldier.weapon
    if type(weapon) ~= "table" or type(weapon.tag) ~= "string" or soldier.gsRogue or soldier.gsYank then return nil end
    if soldier.faction == "allied" then
        if weapon.tag == "m1" and player.gameType == 0 and soldier.spec == "rifle" and (tonumber(soldier.weaponUpgrade) or 0) == 0 then
            return G.CAMPAIGN_RIFLEMAN
        end
        return G.ownGun(weapon.tag)
    end
    if soldier.faction == "axis" then return G.ENEMY_GUNS[weapon.tag] end
    return nil
end

function G.rearm(soldier)
    local tag = G.gunFor(soldier)
    if tag then weaponCreator(soldier.weapon, tag) end
    return tag
end

function G.rearmAll()
    local troops = type(player) == "table" and player.deployedTroops
    if type(troops) == "table" then
        for i = 1, #troops do G.rearm(troops[i]) end
    end
    -- your supply drops: a gun lying there is named side_<tag> (ai.lua ~5298)
    local loot = type(player) == "table" and player.lootables
    if type(loot) == "table" then
        for i = 1, #loot do
            local item = loot[i]
            local name = type(item) == "table" and item.name
            if type(name) == "string" and name:sub(1, 5) == "side_" then
                local tag = G.ownGun(name:sub(6))
                if tag then item.name = "side_" .. tag end
            end
        end
    end
end

-- ---------------------------------------------------------------- the gun menu
-- Its buttons' texts (read when the buttons are made each frame, urb_engine ~44664), swapped
-- while a Classic match is on; the clicks still buy the US gun, re-armed right after.
-- Prices (owner, 2026-12-17: "the weapons need to be toned down", 7 for an MG 42 "is not worth"
-- with how long these men live; "not 3, but not 7"): about half the game's, rounded up.
-- The game asks its price twice, in the button (mnb2.lua ~1493-1928: player.tp >= N) and when
-- the soldier is clicked (troopClick, urb_engine.lua:3069-3394: the check and player.tp - N, or
-- free on ribbon 69's 1-in-10), keyed by mousePrompt. Both calls get the difference lent to
-- player.tp for their length and taken back after, so you pay ours, the ribbon still works,
-- and nothing of the game's is copied.
G.GUN_SHOP = {
    { button = "mnb2Gearsten", prompt = 44, game = 1, tp = 1, text = "MP 40 sub machine gun (tier 1 SMG)" },
    { button = "mnb2Gearm3", prompt = 45, game = 3, tp = 2, text = "Beretta 38 (tier 2 SMG)" },
    { button = "mnb2Geartommy", prompt = 46, game = 4, tp = 2, text = "MP 41 (tier 3 SMG)" },
    { button = "mnb2Gearm1Carbine", prompt = 47, game = 3, tp = 2, text = "SVT-40, captured (tier 1 carbine)" },
    { button = "mnb2Gearm2Carbine", prompt = 48, game = 4, tp = 2, text = "VG 1-5 (tier 2 carbine)" },
    { button = "mnb2Gearm2CarbineA1", prompt = 49, game = 5, tp = 3, text = "StG 44 (tier 3 auto carbine)" },
    { button = "mnb2Gearm1", prompt = 50, game = 3, tp = 2, text = "Kar98k (tier 1 rifle)" },
    { button = "mnb2Gearm1941", prompt = 51, game = 4, tp = 2, text = "Gewehr 43 (tier 2 semi rifle)" },
    { button = "mnb2Geart20", prompt = 52, game = 5, tp = 3, text = "FG 42 (tier 3 semi rifle)" },
    { button = "mnb2Gearbren", prompt = 53, game = 3, tp = 2, text = "MG 15 machine gun (tier 1 machine gun)" },
    { button = "mnb2Gearm1919", prompt = 54, game = 5, tp = 3, text = "MG 34 machine gun (tier 2 machine gun)" },
    { button = "mnb2Gearvicker", prompt = 56, game = 7, tp = 4, text = "MG 42 machine gun (tier 3 machine gun)" },
    { button = "mnb2GearscopedGarand", prompt = 57, game = 3, tp = 2, text = "Scoped G43 (Tier 1 Sniper rifle)" },
    { button = "mnb2GearscopedSpringfield", prompt = 58, game = 4, tp = 2, text = "Scoped Kar98k (Tier 2 Sniper rifle)" },
    { button = "mnb2GearscopedEnfield", prompt = 59, game = 5, tp = 3, text = "Scoped G33/40 (Tier 3 Sniper rifle)" },
    { button = "mnb2Gearbar", prompt = 106, game = 3, tp = 2, text = "ZB vz. 26 light machine gun (tier 1 LMG)" },
    { button = "mnb2Gearspringfield", prompt = 99, game = 2, tp = 1, text = "Gewehr 98 (long range little marvel)" },
    { button = "mnb2Gearshotgun", prompt = 76, game = 2, tp = 1, text = "Shotgun (close range little marvel)" },
}
local TEXTS = {}
local SHOP_BY_PROMPT, SHOP_BY_BUTTON = {}, {}
for _, s in ipairs(G.GUN_SHOP) do
    if s.text then TEXTS[s.button] = s.text .. " [" .. s.tp .. "tp]" end
    SHOP_BY_PROMPT[s.prompt], SHOP_BY_BUTTON[s.button] = s, s
end
G.GUN_MENU_TEXTS = TEXTS

-- run fn with the difference lent: player.tp + (game - ours) during the call. If the game
-- charged its price, the lent part was in it (you paid ours); if it charged nothing (only the
-- button, no TP, ribbon 69's free gun), the loan comes back.
local function atOurPrice(s, fn, ...)
    local lend = (active() and s and type(player) == "table" and type(player.tp) == "number") and (s.game - s.tp) or 0
    if lend <= 0 then return fn(...) end
    local lent = player.tp + lend
    player.tp = lent
    local results = { pcall(G.atRecordedPrice, lend, fn, ...) }
    if type(player.tp) == "number" and lent - player.tp <= 0 then player.tp = player.tp - lend end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

for _, s in ipairs(G.GUN_SHOP) do
    local name = s.button .. "Button"
    local vanillaGear = rawget(_G, name)
    if type(vanillaGear) == "function" then
        _G[name] = function(...) return atOurPrice(s, vanillaGear, ...) end
    end
end

-- Sturmausbildung, the game's Ranger training (mousePrompt 27, troopClick urb_engine.lua:2982):
-- once a man, +5 skill and max health, and the Garand (here a Kar98k) for anyone but MG gunners,
-- snipers and commandos. Most groups here carry better guns than the rifle, so (owner,
-- 2026-12-17) the training only replaces these; anyone else keeps the gun he had.
G.TRAINING_SWAPS = { g98 = true, springfield = true, vg15 = true, m2Carbine = true }

local vanillaTroopClick = troopClick
function troopClick(idz, ...)
    local trainee, gun
    if active() and tonumber(mousePrompt) == 27 and type(convertedId) == "function" and type(player) == "table" then
        local i = convertedId(idz)
        local d = type(i) == "number" and player.deployedTroops[i]
        if type(d) == "table" and d.ranger ~= 1 and type(d.weapon) == "table" then
            trainee, gun = d, {}
            for k, v in pairs(d.weapon) do gun[k] = v end
        end
    end
    local results = { atOurPrice(SHOP_BY_PROMPT[tonumber(mousePrompt)], vanillaTroopClick, idz, ...) }
    if trainee and trainee.ranger == 1 and player.gameType == 0 and gun.tag == "k98" then
        weaponCreator(trainee.weapon, "g43") -- (a campaign's rifleman: the ability's words promise it)
    elseif trainee and trainee.ranger == 1 and not G.TRAINING_SWAPS[gun.tag] and trainee.weapon.tag ~= gun.tag then
        local w = trainee.weapon
        for k in pairs(w) do w[k] = nil end
        for k, v in pairs(gun) do w[k] = v end
    end
    return unpack(results)
end

local saved = nil
function G.updateGunTexts()
    local want = active()
    if want and not saved then
        saved = {}
        for name, text in pairs(TEXTS) do
            saved[name] = rawget(_G, name)
            _G[name] = text
        end
    elseif not want and saved then
        for name in pairs(TEXTS) do _G[name] = saved[name] end
        saved = nil
    end
end

-- What the update below makes for the looks, on a co-op teammate's window (script_coop.lua;
-- their update doesn't run): the gun menu's German names, and the scoped G43 and G33/40
-- pictures with their texts (their game would crash drawing a sniper who carries one).
function G.gunLooks()
    G.updateGunTexts()
    if G.makeGunPictures and G.makeGunPictures() then fillGunTexts() end
end

-- Its pictures: displayMNB2 draws each button with side_<US tag> (mnb2.lua ~1400-1446);
-- the German gun stands in while that menu draws (those globals are the attackers' guns
-- everywhere else now).
G.MENU_GUNS = { "bar", "sten", "m3", "tommy", "m1Carbine", "m2Carbine", "m2CarbineA1", "m1", "m1941", "t20",
    "bren", "m1919", "vicker", "scopedGarand", "scopedSpringfield", "scopedEnfield", "springfield" }
local menuPictures = {}
function G.menuPictureFor(usTag)
    local cached = menuPictures[usTag]
    if cached ~= nil then return cached or nil end
    local german = G.OWN_GUNS[usTag]
    local ok, picture = false, nil
    if german and G.menuPicture then
        ok, picture = pcall(G.menuPicture, rawget(_G, "side_" .. german), rawget(_G, "side_" .. usTag))
    end
    menuPictures[usTag] = (ok and picture) or false
    return menuPictures[usTag] or nil
end

local vanillaDisplayMNB2 = displayMNB2
function displayMNB2(...)
    if not (active() and mnb2MenuDisplay == 5 and G.makeGunPictures and G.makeGunPictures()) then
        return vanillaDisplayMNB2(...)
    end
    local before = {}
    for _, usTag in ipairs(G.MENU_GUNS) do
        local picture = G.menuPictureFor(usTag)
        if picture then
            local name = "side_" .. usTag
            before[name] = rawget(_G, name)
            _G[name] = picture
        end
    end
    local results = { pcall(vanillaDisplayMNB2, ...) }
    for name, picture in pairs(before) do _G[name] = picture end
    if not results[1] then error(results[2], 0) end
    return unpack(results, 2)
end

-- ---------------------------------------------------------------- every frame
local vanillaLoveUpdate = love.update
function love.update(...)
    G.updateGunTexts()
    local results = { vanillaLoveUpdate and vanillaLoveUpdate(...) }
    -- our sniper rifles' pictures first: no soldier may hold a gun the game can't draw
    if active() and G.makeGunPictures and G.makeGunPictures() then
        fillGunTexts()
        G.rearmAll()
    end
    return unpack(results)
end

return G
