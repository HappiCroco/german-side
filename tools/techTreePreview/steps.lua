-- KEPT ON THE OWNER'S WORD ("save it. For the love of God, save it. This might be interesting for classic mode"): the tree for
-- CLASSIC, plans/classic-tech-tree.md. Draw nothing else into its folder. The Campaign's tree is tools/campaignTreePreview.
-- Mock-up (owner, 2026-12-26: "maybe, just maybe, a tech tree for the German side ... different tech trees for the different units",
-- players "who want to do a bunker line", and more mission types; "a mock-up and not actually be part of the code yet"): a tree
-- for each unit and a new campaign mission for each, drawn in the real game window. Only pictures: nothing here is in the mod.
-- Run with the co-op mod's screen test (../../mnb-coop/tests/screentest): MODS=german-side, STEPS=trees, STEPS_FILE=<this file>,
-- QM_DUMP=<build.py's folder>, SHOTS_TO=D:/URB Game Systems/Pictures/german-side/kept/classic-tree (not in git: the game's art is in them).
return function(T)
    T.ORDER[#T.ORDER + 1] = "trees"
    function T.STEPS.trees()
        local dir = os.getenv("STEPS_FILE"):gsub("[^/\\]+$", "")
        assert(loadfile(dir .. "pages.lua"))()(T, dir)
    end
end
