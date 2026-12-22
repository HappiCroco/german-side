-- Run with: lovec germanSide/tests/variants
local BASE = love.filesystem.getSource():gsub("[/\\]+$", "") .. "/../../"

local CASES = {
    { "ss", "usRanger", "Ranger" },
    { "feld", "usMP", "Military Police" },
    { "vg", "usReplacement", "Replacement rifleman", "jagerMove" },
    { "jager", "usScout", "Scout", "jagerMove" },
    { "luft", "usAirCorps", "Air Corps soldier" },
    { "officer", "usOfficer", "US Army officer", "jagerMove pistol point rally1 rally2 rally3 handtohand1 handtohand2 handtohand3 handtohand4 faust1 faust2 faust3" },
    -- the crowd's commandos (script_crowd.lua): Wehrmacht underneath, found by their mark
    { "axis", "usCommando", "British commando", "", "gsUsCommando" },
    -- a rifleman's rare elite (script_crowd.lua G.ELITE): his division's look, worn by mark
    { "axis", "us29th", "29th assault infantry", "", "gsEliteKit", "us29th" },
    { "axis", "usBigRedOne", "Big Red One veteran", "", "gsEliteKit", "usBigRedOne" },
}

local function run()
    local troops = {}
    local spawned = false
    player = { gameType = 1, gsSide = "german", deployedTroops = troops }
    function love.update()
        if spawned then return end
        spawned = true
        for _, case in ipairs(CASES) do
            local soldier = { tag = "axis", faction = "axis", name = "vanilla", state = "idle", health = 51 }
            troops[#troops + 1] = soldier
            assert(not soldier.modularVariant, "spawning must finish before assigning the kit")
            soldier.tag = case[1]
            if case[5] then soldier[case[5]] = case[6] or true end
        end
        return "updated"
    end
    function drawState0() return "drawn" end -- the battle draw: script_costume.lua dresses here

    package.preload["msEngine/german-side"] = assert(loadfile(BASE .. "qm/msEngine.lua"))
    assert(require("msEngine/german-side").from == "german-side", "the mod starts its bundled engine")
    local ms = modularSoldiers
    for _, file in ipairs({ "script_costume.lua", "script_look.lua", "script_weapons.lua" }) do
        assert(loadfile(BASE .. file))()
    end
    assert(love.update() == "updated", "the update returns the game's result")
    assert(drawState0() == "drawn", "the battle draw returns the game's result")
    assert(drawState0() == "drawn", "a second draw changes nothing")

    local common = "idle aim fire reload1 reload2 reload3 reload4 reload5 reload6 reload7 reload8 reload9 reload10"
        .. " unjam1 unjam2 parry attack1 attack2 attack3 attack4 pinned pinCover call proneAim proneFire observe"
        .. " faustToss fragThrow1 fragThrow2 fragThrow3 flare1 flare2 flare3 flare4 flare5 flare6 flare7"
        .. " mortar1 mortar2 mortar3 mortar4 bazooka1 bazooka2 bazooka3 dead"
    for i, case in ipairs(CASES) do
        local tag, kit, name, extras = unpack(case)
        local soldier = troops[i]
        assert(soldier.modularVariant == kit and soldier.name == name, "assigned " .. kit)
        assert(soldier.tag == tag and soldier.faction == "axis" and soldier.health == 51, "preserved gameplay for " .. kit)
        for state in (common .. " " .. (extras or "")):gmatch("%S+") do
            assert(soldierPoses.get(state, kit), kit .. " has no pose for " .. state)
            soldier.state = state
            local ok, frame = pcall(ms.frame, soldier)
            assert(ok and frame, kit .. " failed to draw " .. state .. ": " .. tostring(frame))
        end
        soldier.state = "dead"
        assert(ms.decoFrame({ name = tag .. "_dead", modularVariant = kit }) == ms.frame(soldier), kit .. " leaves its own body behind")
        soldier.state = "buringMan1"
        assert(not ms.frame(soldier), "preserved the game's shared fire effect")
        soldier.state = "deadBBQ"
        assert(not ms.frame(soldier), "preserved the game's shared charred body")
    end

    player.deployedTroops = {
        { faction = "allied", tag = "officer", name = "Own officer" },
        { faction = "axis", tag = "axis", name = "Rifleman" },
        { faction = "axis", tag = "ss", name = "Foreign variant", modularVariant = "customSS" },
        { faction = "axis", tag = "vg", name = "Sturmgrenadier", modularVariant = "sturm" },
        { faction = "axis", tag = "axis", name = "Stosstruppen", modularVariant = "stoss" },
        { faction = "axis", tag = "axis", name = "Camicia Nera", modularVariant = "ita" },
    }
    local before = soldierKits.copy(player.deployedTroops)
    drawState0()
    for i, original in ipairs(before) do
        local soldier = player.deployedTroops[i]
        assert(soldier.tag == original.tag and soldier.name == original.name and soldier.modularVariant == original.modularVariant,
            "preserved " .. original.name)
    end
    player.gameType = 0
    local campaign = { faction = "axis", tag = "feld", name = "Feldgendarmerie soldier" }
    player.deployedTroops = { campaign }
    drawState0()
    assert(not campaign.modularVariant and campaign.name == "Feldgendarmerie soldier", "campaign is untouched")
end

function love.load()
    local ok, err = xpcall(run, debug.traceback)
    love.graphics.setCanvas()
    print(ok and "variants: all checks pass" or err)
    love.event.quit(ok and 0 or 1)
end
