-- germanSide side switch and the two Classic careers:  lovec tests/side
-- Runs script_side.lua against small copies of the game's save flow (1.0: ProfileStore, and
-- menu_classicButton as trenchMenu.lua's enter loads the Classic save through it, the end of a
-- match in postMNB2Mission, Options > reset Classic) with the game's own serializer, in a
-- test save folder (LÖVE identity germanSideSideTest), never the game's.
-- (tests/side10 has the same flow in plain LuaJIT; this one adds the real serializer and files.)
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"
local VANILLA = (os.getenv("MNB_VANILLA_DIR") or (BASE .. "../../vanilla-src")) .. "/"
local fs = love.filesystem

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    package.preload["includes/ser"] = assert(loadfile(VANILLA .. "includes/ser.lua"))
    local ser = require("includes/ser")
    for _, f in ipairs({ "saveMNB2.lua", "saveMNB3.lua" }) do fs.remove(f) end

    function randNbr(n) return math.random(n) end
    function isMNB2Rib(r) return (r > 60 and r < 88) or r == 106 or r == 107 end
    local fresh = 0
    function newProfile()
        fresh = fresh + 1
        player.maxWave, player.mnb2Experience, player.mnb2Rank, player.ribs = 0, 0, 1, {}
        player.trenchSkill, player.abilityPreShop, player.ui_gameStarted = { "deck" }, {}, 0
        player.name = "fresh" .. fresh
    end
    -- the game's ProfileStore, cut down (includes/profileStore.lua): files, and the save upgrades
    -- run on whatever load hands out (counted in `upgraded`)
    ProfileStore = {}
    function ProfileStore.load(slot)
        if not fs.getInfo(slot) then return nil, "missing" end
        local p = fs.load(slot)()
        p.bloop = 0
        ProfileStore.upgrade(p)
        return p
    end
    function ProfileStore.loadOrNew(slot)
        local p = ProfileStore.load(slot)
        if p then return p end
        local previous = player
        player = {}
        newProfile()
        player.bloop = 0
        ProfileStore.upgrade(player)
        p = player
        player = previous
        p.gameType = slot == "saveMNB2.lua" and 1 or 0
        p.gameState = 1
        return p
    end
    function ProfileStore.save(slot, p)
        fs.write(slot, ser(p))
        return true
    end
    function ProfileStore.upgrade(p) p.upgraded = (p.upgraded or 0) + 1 end
    -- menu_classicButton, cut down (trenchMenu.lua's enter): load the Classic save, save the
    -- menu profile, make the Classic save when there is none, then the best-wave hand-over.
    -- (script_side.lua wraps ProfileStore.load: the side is picked as the save loads.)
    function menu_classicButton()
        local classic = ProfileStore.load("saveMNB2.lua")
        ProfileStore.save("saveMNB3.lua", player)
        local fresh = not classic
        if fresh then classic = ProfileStore.loadOrNew("saveMNB2.lua") end
        classic.gameType = 1
        if fresh then ProfileStore.save("saveMNB2.lua", classic) end
        player = classic
        if mnb3Tomnb2_maxWave ~= nil then player.maxWave = mnb3Tomnb2_maxWave end
    end
    -- the end of a Classic match (postMNB2Mission): write the Classic save, back to the
    -- menu profile, copy the Classic numbers and ribbons into it.
    local function endMatch()
        fs.write("saveMNB2.lua", ser(player))
        local wave, xp, ribs = player.maxWave, player.mnb2Experience, player.ribs
        player = fs.load("saveMNB3.lua")()
        for _, r in ipairs(ribs) do
            local has = false
            for _, x in ipairs(player.ribs) do has = has or x == r end
            if not has then player.ribs[#player.ribs + 1] = r end
        end
        if wave > player.maxWave then player.maxWave = wave end
        player.mnb2Experience = xp
        mnb3Tomnb2_maxWave = player.maxWave
        player.gameType = 0
        fs.write("saveMNB3.lua", ser(player))
    end
    function op_resetClassicButton()
        fs.remove("saveMNB2.lua")
        player.maxWave, player.mnb2Experience = 0, 0
        return true
    end
    -- QuarterMaster's Settings page (1.0): the side is picked there, the main menu applies it
    local option
    QM = { Menu = { registerOption = function(mod, name, def) option = { mod = mod, def = def } end } }
    love.update = function() end
    local function active() return player.gameType == 1 and player.gsSide == "german" end
    local function noNesting()
        local t = fs.load("saveMNB2.lua")()
        return not (t.gsOther and t.gsOther.gsOther)
    end
    local function has(list, r) for _, x in ipairs(list or {}) do if x == r then return true end end return false end

    assert(loadfile(BASE .. "script_side.lua"))()
    local G = germanSide

    -- a veteran US Classic save and the menu profile's copy of it
    fs.write("saveMNB2.lua", ser({ name = "usCareer", gameType = 1, maxWave = 288, mnb2Experience = 5000,
        ribs = { 67, 107 }, trenchSkill = { "usDeck" }, abilityPreShop = {} }))
    player = { name = "menu", gameType = 0, maxWave = 288, mnb2Experience = 5000, mnb2Rank = 9,
        ribs = { 1, 67, 20, 107 }, trenchSkill = { "usDeck" }, abilityPreShop = {} }
    mnb3Tomnb2_maxWave = player.maxWave

    -- the option on QuarterMaster's page
    check(option and option.mod == "german-side" and option.def.id == "playClassicAs" and option.def.default == nil,
        "the side option is registered under the mod id, with no default")
    check(option.def.get() == "us", "it shows the save's side")

    -- the menu buttons (kept for the co-op's page; nothing draws them on 1.0)
    menuPage, buttons = 1, {}
    Button = { new = function(x, y, w, h, label) return { X = x, Y = y, label = label } end }
    G.registerMenuButtons()
    check(#buttons == 2 and _G[buttons[1].label .. "Button"] and _G[buttons[2].label .. "Button"],
        "two side buttons whose functions exist")
    menuPage, buttons = 13, {}
    G.registerMenuButtons()
    check(#buttons == 0, "side buttons only on the main menu")

    check(G.chosenSide() == "us", "a save never switched plays the US side")
    menu_classicButton()
    check(player.name == "usCareer" and player.gsSide == "us" and not active(), "US: the veteran career, mod idle")
    endMatch()

    -- switch to the Germans
    germanSideGermanButton()
    check(player.gsWantSide == "german" and G.chosenSide() == "german", "the switch remembers the Germans")
    check(player.maxWave == 0 and player.mnb2Experience == 0 and player.mnb2Rank == 1, "menu shows a new German career")
    check(has(player.ribs, 1) and has(player.ribs, 20) and not has(player.ribs, 67) and not has(player.ribs, 107),
        "campaign ribbons stay, the US Classic ribbons are put away")
    check(player.gsMirror.maxWave == 288 and has(player.gsMirror.ribs, 107), "the US numbers are kept aside")
    check(fs.load("saveMNB3.lua")().gsWantSide == "german", "the choice is saved in the menu profile")

    menu_classicButton()
    check(active() and player.name == "fresh1" and player.maxWave == 0, "Germans: a new career, mod on")
    check(player.gsOther and player.gsOther.name == "usCareer" and player.gsOther.maxWave == 288, "the US career rides inside")
    player.maxWave, player.mnb2Experience, player.ribs = 15, 300, { 61 }
    endMatch()
    check(noNesting(), "no career inside a career inside a career")
    check(player.maxWave == 15 and has(player.ribs, 61) and not has(player.ribs, 107), "menu shows the German numbers")

    -- back to the US side
    germanSideUsButton()
    check(player.maxWave == 288 and player.mnb2Experience == 5000 and has(player.ribs, 107) and not has(player.ribs, 61),
        "menu shows the US numbers again")
    local ridden = fs.load("saveMNB2.lua")().gsOther.upgraded or 0
    menu_classicButton()
    check(player.upgraded > ridden, "the career that rode inside went through the save upgrades as it came on top")
    check(not active() and player.name == "usCareer" and player.maxWave == 288, "US career back on top, untouched")
    check(player.gsOther and player.gsOther.name == "fresh1" and player.gsOther.maxWave == 15, "German career rides inside")
    endMatch()

    -- the Germans again, picked on QuarterMaster's page (applied on the main menu's next frame):
    -- the same German career, not a new one
    option.def.set("german")
    check(player.gsWantSide ~= "german", "the pick waits for the main menu's frame")
    love.update(0.016)
    check(player.gsWantSide == "german" and option.def.get() == "german", "applied on the main menu")
    menu_classicButton()
    check(active() and player.name == "fresh1" and player.maxWave == 15, "German career kept between switches")
    endMatch()

    -- reset Classic while on the German side: only the German career goes
    op_resetClassicButton()
    local disk = fs.load("saveMNB2.lua")()
    check(disk.name == "usCareer" and disk.gsSide == "us" and disk.gsOther == nil, "reset keeps the US career")
    menu_classicButton()
    check(active() and player.name == "fresh2" and player.gsOther and player.gsOther.name == "usCareer",
        "after the reset the Germans start over, the US career rides inside")
    endMatch()
    germanSideUsButton()
    op_resetClassicButton()
    disk = fs.load("saveMNB2.lua")()
    check(disk.name == "fresh2" and disk.gsSide == "german", "reset on the US side keeps the German career")

    -- pressing the chosen side again changes nothing
    local before = ser(player)
    germanSideUsButton()
    check(ser(player) == before, "pressing the chosen side again changes nothing")

    -- CO-OP CLASSIC: the co-op mod puts its own profile in, showing the US side, and hands on that
    -- side's best wave; the host picked the Germans on the main menu
    for _, f in ipairs({ "saveMNB2.lua", "saveMNB3.lua" }) do fs.remove(f) end
    fs.write("saveMNB2.lua", ser({ name = "coopUs", gsSide = "us", gameType = 1, maxWave = 141, mnb2Experience = 900, ribs = {},
        gsOther = { name = "coopGerman", gsSide = "german", gameType = 1, maxWave = 17, mnb2Experience = 100, ribs = {} } }))
    local function coopProfile()
        return { name = "coop", gameType = 0, maxWave = 141, mnb2Experience = 900, mnb2Rank = 2, ribs = {}, trenchSkill = {},
            abilityPreShop = {}, gsMirror = { maxWave = 17, mnb2Experience = 100, mnb2Rank = 1, ribs = {} } }
    end
    G.menuSide = "german"
    mnbCoop = { campaign = { active = true, classic = { active = false } } }
    player, menuPage, uiFade = coopProfile(), 1, 255
    pcall(G.drawMenu) -- (no window here: it notes the pick, then fails to draw)
    check(G.menuSide == "german", "a frame of the main menu with the co-op's profile doesn't change your pick")
    mnbCoop.campaign = { active = false, classic = { active = true } }
    mnb3Tomnb2_maxWave = player.maxWave
    menu_classicButton()
    check(active() and player.name == "coopGerman" and player.maxWave == 17 and player.gsOther.maxWave == 141,
        "co-op Classic as the Germans: their co-op career, with its own best wave (" .. tostring(player.maxWave) .. ")")
    mnbCoop = nil

    for _, f in ipairs({ "saveMNB2.lua", "saveMNB3.lua" }) do fs.remove(f) end
    print(ok and "side: all checks passed" or "side: FAILED")
    love.event.quit(ok and 0 or 1)
end
