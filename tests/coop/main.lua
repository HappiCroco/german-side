-- germanSide in co-op (the mnb_coop mod): what it tells the co-op.   lovec tests/coop
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end

    -- another mod's entry already there: ours is added, not put in its place
    mnbCoopExtensions = { hudLabels = { { pattern = "^otherMod_%w+$", isLocal = false } } }
    local calls = {}
    germanSide = {
        active = function() return player.gameType == 1 and player.gsSide == "german" end,
        rankPictures = function() calls[#calls + 1] = "ranks" end,
        applyRibbons = function(german) calls[#calls + 1] = "ribbons " .. tostring(german) end,
        ribbonsGerman = function() return true end,
        coopVoiceGlobals = function() calls[#calls + 1] = "voices" end,
        spoilsLooks = function() calls[#calls + 1] = "beute" end,
        gunLooks = function() calls[#calls + 1] = "guns" end,
        updateVehicleButtons = function() calls[#calls + 1] = "vehicles" end,
    }
    assert(loadfile(BASE .. "script_coop.lua"))()
    local G = germanSide
    local ext = mnbCoopExtensions

    -- the reinforcement bar's buttons
    local function kind(label)
        for _, e in ipairs(ext.hudLabels) do if label:match(e.pattern) then return e.isLocal and "local" or "host" end end
        return nil
    end
    check(kind("otherMod_x") == "host" and #ext.hudLabels == 8, "another mod's labels kept, ours added")
    check(kind("gsOrder_positions") == "host" and kind("gsOrder_armory") == "host", "the command menu's two orders: given on the host")
    check(kind("gsVehicle_flakPanzer") == "host", "the Flakpanzer: called on the host")
    check(kind("gsRadio_horseCart") == "host", "the Pferdewagen: called on the host")
    check(kind("gsBuild_road") == "host" and kind("gsBuild_trench") == "host", "the road and big trench: armed on the host")
    check(kind("gsReinfGroup_ss") == "local" and kind("gsReinfBack") == "local", "group and Back pages: the clicking player's own window")
    check(kind("gsReinfJob_rifle") == "host" and kind("gsReinfJob_officer") == "host", "job buttons: bought on the host")
    check(kind("gsReinfJobs") == nil and kind("mnb2Reinf") == nil, "nothing else of ours or the game's")
    -- the bar's pages, so the host replays a teammate's job click on the page they had open
    local pages = ext.hudMenus and ext.hudMenus[#ext.hudMenus]
    check(pages and pages[1] == 44 and pages[2] == 53,
        "pages 44-53 listed, the groups and their 9 job pages (without them the host refused every teammate's purchase)")

    -- a teammate's frame: the looks only, and only on the German side
    check(#ext.watchFrame == 1, "one teammate-frame function")
    player = { gameType = 1, gsSide = "us" }
    ext.watchFrame[1](0.1)
    check(#calls == 0, "US side: nothing to do")
    player.gsSide = "german"
    love.graphics = love.graphics or { newCanvas = function() end } -- (no graphics in this test)
    ext.watchFrame[1](0.1)
    check(calls[1] == "ranks" and calls[2] == "ribbons true" and calls[3] == "voices", "German side: rank and ribbon pictures, sound names")
    check(calls[4] == "beute" and calls[5] == "guns" and calls[6] == "vehicles",
        "and the Beute crate, the scoped rifles and the menu names (a teammate's game crashed drawing a crate)")

    -- the real spoils file on a teammate's window: its update never ran, the frame makes the picture
    loot_ration = { picture = "K-ration" }
    assert(loadfile(BASE .. "script_spoils.lua"))()
    check(rawget(_G, "loot_Beute") == nil, "(nothing made at load)")
    germanSide.spoilsLooks()
    check(loot_Beute == loot_ration and type(lootText_Beute) == "string", "the crate's picture and hover line exist")

    -- this mod's own sounds, by their own names
    local src = {}
    G.nameSourceForCoop(src, "gsVoice_rally_1")
    check(ext.sourceNames[src] == "gsVoice_rally_1", "a sound of ours under its own name")

    -- the voices file names its silent line for co-op (and keeps it as a global on every machine)
    germanSide.nameSourceForCoop = G.nameSourceForCoop
    assert(loadfile(BASE .. "script_voices.lua"))()
    germanSide.coopVoiceGlobals()
    local silent = rawget(_G, "gsSilence")
    check(silent ~= nil and ext.sourceNames[silent] == "gsSilence", "the silent line: global gsSilence, named for co-op")

    print(ok and "coop: all checks pass" or "coop: FAILED")
    love.event.quit(ok and 0 or 1)
end
