-- germanSide infantry weapons test (step 12): your men's US guns turn German, the
-- attackers' German guns turn American, the scoped G33/40, the gun menu's pictures and
-- texts. Runs the game's own weaponCreator (cut out of urb_engine.lua) and pictures, so
-- it needs <workspace>/vanilla-src.
--   lovec tests/guns
local HERE = (love.filesystem.getSource():gsub("[/\\]+$", ""))
local BASE = HERE .. "/../../"
local SRC = HERE .. "/../../../../vanilla-src/"

function love.errorhandler(msg)
    print("ERROR: " .. tostring(msg) .. "\n" .. debug.traceback())
end

local function read(path)
    local f = assert(io.open(path, "rb"), path)
    local text = f:read("*a")
    f:close()
    return text
end

-- one top-level function of a game file, as the game has it
local function gameFunction(file, name)
    local text = read(SRC .. file)
    local s = assert(text:find("\nfunction " .. name .. "%("), name)
    local e = assert(text:find("\nend\r?\n", s + 1), name .. " end")
    assert(loadstring(text:sub(s, e + 4), name))()
end

local function picture(name)
    local f = io.open(SRC .. "sprites/" .. name .. ".png", "rb")
    if not f then return nil end
    local img = love.graphics.newImage(love.image.newImageData(love.filesystem.newFileData(f:read("*a"), "x.png")))
    f:close()
    return img
end

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end

    function randNbr(n) return math.random(n) end -- the game's (urb_engine.lua ~78)
    gameFunction("includes/urb_engine.lua", "weaponCreator")
    gameFunction("includes/urb_engine.lua", "getRandomGermGun")
    gameFunction("includes/urb_engine.lua", "getRandomAlliedGun")
    -- the game's gun pictures (main.lua ~2613-2719 loads every side_/top_ one there is)
    local function load(name) _G[name] = picture(name) end
    for _, tag in ipairs({ "k98", "scopedK98", "g43", "g33", "m1", "scopedEnfield", "scopedGarand" }) do
        load("side_" .. tag); load("top_" .. tag)
    end
    player = { gameType = 1, deployedTroops = {}, lootables = {} }
    mnb2MenuDisplay = 0
    local drawnM1, drawnEnfield
    function displayMNB2() drawnM1, drawnEnfield = side_m1, side_scopedEnfield end
    germanSide = { active = function() return player.gameType == 1 end }
    assert(loadfile(BASE .. "script_weaponPictures.lua"))()
    assert(loadfile(BASE .. "script_weapons.lua"))()
    local G = germanSide

    -- every stand-in is a gun the game knows (an unknown tag would come out a Kar98k)
    for from, to in pairs(G.OWN_GUNS) do
        local w = {}
        weaponCreator(w, to)
        check(w.tag == to, "your " .. from .. " -> " .. to .. " is a gun the game makes")
        local file = io.open(SRC .. "sprites/side_" .. to .. ".png", "rb")
        if file then file:close() end
        check(file or to == "scopedG43" or to == "scopedG33", to .. " has a side picture")
    end
    for from, to in pairs(G.ENEMY_GUNS) do
        local w = {}
        weaponCreator(w, to)
        check(w.tag == to, "their " .. from .. " -> " .. to .. " is a gun the game makes")
        check(not G.OWN_GUNS[from], from .. " is not on both lists")
    end
    -- every gun the game hands out is either swapped or kept on purpose
    local KEPT = { shotgun = true, slamShotgun = true, stenMKVI = true, mas36 = true, chauchat = true, irstg44 = true }
    local seen = {}
    local function sweep(fn, list, side)
        for _ = 1, 2000 do
            local tag = fn()
            if not seen[tag] then
                seen[tag] = true
                check(list[tag] or KEPT[tag], side .. " gun " .. tag .. " is swapped or kept on purpose")
            end
        end
    end
    sweep(getRandomAlliedGun, G.OWN_GUNS, "US")
    sweep(getRandomGermGun, G.ENEMY_GUNS, "German")

    -- a match: one of yours, one of theirs, each with the game's default gun
    local mine = { faction = "allied", weapon = {} }
    local theirs = { faction = "axis", weapon = {} }
    weaponCreator(mine.weapon, "m1")
    weaponCreator(theirs.weapon, "k98")
    theirs.weapon.ammo = 1
    player.deployedTroops = { mine, theirs }
    love.update(0.016)
    check(mine.weapon.tag == "k98" and mine.weapon.action == "bolt" and mine.weapon.maxAmmo == 5,
        "your rifleman's Garand is a Kar98k")
    check(theirs.weapon.tag == "springfield" and theirs.weapon.action == "bolt" and theirs.weapon.ammo == 5,
        "their Kar98k is a Springfield (a bolt rifle like yours), fresh")
    -- once swapped, left alone
    local calls, realCreator = 0, weaponCreator
    weaponCreator = function(...) calls = calls + 1; return realCreator(...) end
    mine.weapon.ammo = 2
    love.update(0.016)
    check(calls == 0 and mine.weapon.ammo == 2, "a swapped gun is not swapped again")
    weaponCreator = realCreator

    -- kept guns
    local shotgunner = { faction = "allied", weapon = {} }
    local vampir = { faction = "axis", weapon = {} }
    weaponCreator(shotgunner.weapon, "shotgun")
    weaponCreator(vampir.weapon, "irstg44")
    player.deployedTroops = { shotgunner, vampir }
    love.update(0.016)
    check(shotgunner.weapon.tag == "shotgun", "the shotgun stays (its bonus goes by the tag)")
    check(vampir.weapon.tag == "irstg44", "the Vampir stays (its IR sight goes by the tag)")

    -- the gun menu: your sniper buys a Scoped Enfield, gets the scoped G33/40
    local sniper = { faction = "allied", weapon = {} }
    player.deployedTroops = { sniper }
    weaponCreator(sniper.weapon, "scopedEnfield")
    love.update(0.016)
    local w = sniper.weapon
    check(w.tag == "scopedG33" and w.range == 600 and w.damage == 120 and w.bulk == 8 and w.jam == 2
        and w.maxAmmo == 5 and w.action == "bolt" and w.sound == "germanSniper", "Scoped Enfield -> scoped G33/40, our numbers")
    -- the pictures the game lacks, made before anyone holds the gun
    for _, name in ipairs({ "side_scopedG43", "side_scopedG33", "top_scopedG43", "top_scopedG33" }) do
        local p = rawget(_G, name)
        check(type(p) == "userdata" and p:typeOf("Drawable"), name .. " exists")
    end
    check(side_scopedG43 ~= side_g43 and side_scopedG33 ~= side_g33, "the scoped rifles have their own side pictures")
    check(top_scopedG43 ~= top_g43, "and top views")
    check(side_scopedG43:getWidth() == side_g43:getWidth(), "made on the G43's own frame")
    check(type(weaponText_scopedG33) == "string" and type(weaponText_scopedG43) == "string", "hover-card texts for them")

    -- the menu draws German pictures on its buttons, then the game's come back
    local gameM1 = side_m1
    mnb2MenuDisplay = 5
    displayMNB2()
    check(drawnM1 and drawnM1 ~= gameM1, "the menu's Garand button shows the Kar98k")
    check(drawnEnfield and drawnEnfield ~= side_scopedEnfield, "its Scoped Enfield button the scoped G33/40")
    check(side_m1 == gameM1, "the Garand picture is back after the menu (the attackers carry it)")
    mnb2MenuDisplay = 7
    displayMNB2()
    check(drawnM1 == gameM1, "other menus untouched")
    -- texts
    check(mnb2Gearm1 == G.GUN_MENU_TEXTS.mnb2Gearm1, "the menu's texts are German in a Classic match")

    -- your supply drop's guns
    player.lootables = { { name = "side_tommy" }, { name = "side_shotgun" }, { name = "supplyCrate" } }
    love.update(0.016)
    check(player.lootables[1].name == "side_mp41", "a Thompson in your supply drop is an MP 41")
    check(player.lootables[2].name == "side_shotgun" and player.lootables[3].name == "supplyCrate", "the rest lies as it was")

    -- out of Classic nothing changes
    player.gameType = 0
    local campaign = { faction = "allied", weapon = {} }
    weaponCreator(campaign.weapon, "m1")
    player.deployedTroops = { campaign }
    love.update(0.016)
    check(campaign.weapon.tag == "m1", "Campaign: guns stay the game's")
    check(mnb2Gearm1 ~= G.GUN_MENU_TEXTS.mnb2Gearm1, "Campaign: the game's menu texts back")

    print(ok and "guns: all checks pass" or "guns: FAILED")
    love.event.quit(ok and 0 or 1)
end
