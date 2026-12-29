-- Mock-up of the campaign's doctrine (owner, 2026-12-26: a tech tree, "different tech trees for the different units", "campaign bonuses",
-- so that players "who want to do a bunker line ... have more courage behind it"; first a mock-up, "not actually be part of the code yet"):
-- a tree for each unit, and the missions page with the points a mission pays. Only pictures: nothing here is in the mod.
-- Run with the co-op mod's screen test (../../mnb-coop/tests/screentest): MODS=german-side, STEPS=doctrine, STEPS_FILE=<this file>,
-- QM_DUMP=<build.py's folder>, SHOTS_TO=D:/URB Game Systems/Pictures/german-side (not in git: the game's art is in them).
return function(T)
    T.ORDER[#T.ORDER + 1] = "doctrine"
    function T.STEPS.doctrine()
        local dir = os.getenv("STEPS_FILE"):gsub("[^/\\]+$", "")
        assert(loadfile(dir .. "pages.lua"))()(T, dir)
    end
    -- STEPS=bigtree: the second version (the owner, after the first: "an actual tech tree that ... starts at the bottom and goes up")
    T.ORDER[#T.ORDER + 1] = "bigtree"
    function T.STEPS.bigtree()
        local dir = os.getenv("STEPS_FILE"):gsub("[^/\\]+$", "")
        assert(loadfile(dir .. "bigpages.lua"))()(T, dir)
    end
    -- STEPS=map: the third (the owner: from the centre, "more spaced out and actually make it into a map"); PLAY=1 leaves it open for the mouse
    T.ORDER[#T.ORDER + 1] = "map"
    function T.STEPS.map()
        local dir = os.getenv("STEPS_FILE"):gsub("[^/\\]+$", "")
        assert(loadfile(dir .. "mappage.lua"))()(T, dir)
    end
end
