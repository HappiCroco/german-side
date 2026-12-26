-- The headless game runs the game's files without qm.toml's patches, so in it no American ever panicked and ran: tests that
-- measure a fight measured one without retreats, and nobody noticed (2026-12-26: hold fast had made whole crowds unbreakable).
-- This puts the two patches of soldierAI in, as qm.toml has them. After H.install(), before the game is loaded:
--   assert(loadfile(BASE .. "tests/panicPatch.lua"))()(H, BASE)
return function(H, BASE)
    local toml = assert(H.readFile(BASE .. "qm.toml"), "no qm.toml"):gsub("\r\n", "\n")
    local whom = assert(toml:match('id = "germanSide%-whoPanics".-payload = \'(.-)\'\n'), "the whoPanics patch is gone from qm.toml")
    local after = assert(toml:match('id = "germanSide%-enemyBreaks".-payload = "(.-)"\n'), "the enemyBreaks patch is gone from qm.toml")
    local ai = assert(H.readFile(H.VANILLA .. "/includes/ai.lua"), "no ai.lua")
    local from, to = ai:find("if(soldier.morale <= 0 and (soldier.playerControlled == 1 or player.mnb2SubGame == 8)) then", 1, true)
    assert(from, "the game's panic line has changed")
    ai = ai:sub(1, from - 1) .. whom .. ai:sub(to + 1)
    local at = assert(ai:find("--check if shrek ammo guy is close to a shrek dude", from, true), "the end of the game's panic block has changed")
    ai = ai:sub(1, at - 1) .. after .. "\n    " .. ai:sub(at)
    table.insert(package.loaders, 2, function(name)
        if (name:gsub("%.", "/"):gsub("/lua$", "")) ~= "includes/ai" then return nil end
        return assert(loadstring(ai, "@includes/ai.lua"))
    end)
end
