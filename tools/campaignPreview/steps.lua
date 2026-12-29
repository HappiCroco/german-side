-- Mock-up of the German campaign's pages (plans/german-campaign.md, step 2 and "The war"), drawn in
-- the real game window over the real menu. Only pictures: nothing here is in the mod.
-- Run with the co-op mod's screen test (../../mnb-coop/tests/screentest): MODS=german-side,
-- STEPS_FILE=<this file>, SHOTS_TO=D:/URB Game Systems/Pictures/german-side (not in git: the game's art is in them).
return function(T)
    local STEPS = T.STEPS
    T.ORDER[#T.ORDER + 1] = "sheet"
    T.ORDER[#T.ORDER + 1] = "mock"

    -- the game's pictures to pick from
    function STEPS.sheet()
        local names = {}
        for i = 1, 19 do if i ~= 17 then names[#names + 1] = "briefing_" .. i .. ".png" end end
        for _, n in ipairs({ "menuCampaign.jpg", "menuClassic.jpg", "menuTrench.jpg", "menuMazocore.jpg", "mainPic.png",
            "squadLostPic.png", "retreatPic.png", "victoryScreen.png", "mazocoreBriefing.png", "trenchAxisWin.png",
            "iconDiff0.png", "iconDiff1.png", "iconDiff2.png", "iconDiff3.png", "iconDiff4.png", "classFrame_medic.png",
            "classFrame_siggy.png", "classFrame.png", "specialEvent_Aachen.png", "specialEvent_Brest.png",
            "mnb2Sub1.png", "oss.png" }) do names[#names + 1] = n end
        local g, real, pics = love.graphics, love.draw, {}
        for i, n in ipairs(names) do pics[i] = g.newImage("ui/" .. n) end
        love.draw = function()
            g.origin() g.clear(0.15, 0.17, 0.14)
            g.setFont(require("includes/trenchUI").font(12, true))
            for i, p in ipairs(pics) do
                local x, y = (i - 1) % 9 * 142, math.floor((i - 1) / 9) * 143
                local s = math.min(136 / p:getWidth(), 122 / p:getHeight(), 2)
                g.setColor(1, 1, 1) g.draw(p, x, y + 16, 0, s, s) g.print(names[i], x, y)
            end
        end
        T.shot("sheet")
        love.draw = real
    end

    function STEPS.mock()
        local dir = os.getenv("STEPS_FILE"):gsub("[^/\\]+$", "")
        assert(loadfile(dir .. "pages.lua"))()(T)
    end
end
