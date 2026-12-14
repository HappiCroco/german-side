-- germanSide costume swap test: real 1x1 pictures, a fake battle draw that records what it sees.
--   lovec germanSide/tests/costume
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local id = {} -- picture -> the global it was loaded as
    local function pic(n)
        local img = love.graphics.newImage(love.image.newImageData(1, 1))
        _G[n] = img; id[img] = n
    end
    for _, s in ipairs({ "idle", "aim", "dead", "analyze", "brief", "bazooka", "observe", "bazooka1", "bazooka2" }) do pic("allied_" .. s) end
    for _, s in ipairs({ "idle", "aim", "dead", "observe", "bazooka1", "bazooka2" }) do pic("axis_" .. s) end
    for _, s in ipairs({ "idle", "aim", "point" }) do pic("sarge_" .. s); pic("officer_" .. s); pic("jager_" .. s) end
    pic("sarge_smoke") -- sarge-only state: keeps its own picture
    pic("frie_idle") -- Brandenburgers: idle only (aim falls back to the German rifleman's)
    for _, s in ipairs({ "idle", "dead" }) do pic("para_" .. s); pic("fj_" .. s); pic("ss_" .. s); pic("vg_" .. s); pic("grunt_" .. s) end
    pic("rank_0") -- not a unit: untouched
    pic("pack_zook"); pic("pack_shrek") -- the US bazooka and the Panzerschreck on a man's back
    local seen
    local lt = { tag = "allied", spec = "officer", faction = "allied", state = "aim" }
    local cdo = { tag = "allied", spec = "commando", faction = "allied", state = "idle" }
    local enemyOfficer = { tag = "officer", spec = "officer", faction = "axis", state = "aim" }
    -- your AT men: one aiming, one just fired, one walking (launcher on his back)
    local aiming = { tag = "allied", spec = "AT", faction = "allied", playerControlled = 1, state = "bazooka", bazooka = 3, shrek = 0 }
    local fired = { tag = "allied", spec = "AT", faction = "allied", playerControlled = 1, state = "bazookaFired", bazooka = 2, shrek = 0 }
    local walking = { tag = "allied", spec = "AT", faction = "allied", playerControlled = 1, state = "idle", bazooka = 2, shrek = 0 }
    function drawState0()
        local function n(g) return id[_G[g]] end
        local function body(s) return id[_G[s.tag .. "_" .. s.state]] end
        seen = { us = n("allied_idle"), de = n("axis_idle"), brief = n("allied_brief"), analyze = n("allied_analyze"),
            zook = n("allied_bazooka"), deadDe = n("axis_dead"), sarge = n("sarge_aim"), officer = n("officer_point"),
            smoke = n("sarge_smoke"), para = n("para_dead"), fj = n("fj_idle"), ss = n("ss_idle"), vg = n("vg_dead"),
            grunt = n("grunt_idle"), rank = n("rank_0"), lt = body(lt), cdo = body(cdo), cdoAim = n("gsCommando_aim"),
            enemyOfficer = body(enemyOfficer), back = n("pack_zook"),
            aiming = { body(aiming), aiming.shrek, aiming.bazooka }, fired = { body(fired), fired.shrek, fired.bazooka },
            walking = { body(walking), walking.shrek, walking.bazooka } }
        return "drawn"
    end
    player = { gameType = 1, gsSide = "german", deployedTroops = { lt, cdo, enemyOfficer, aiming, fired, walking } }
    assert(loadfile(BASE .. "script_costume.lua"))()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    check(drawState0() == "drawn", "return value passes through")
    check(seen.us == "axis_idle" and seen.de == "allied_idle", "riflemen swapped")
    check(seen.brief == "axis_idle" and seen.analyze == "axis_observe" and seen.zook == "axis_bazooka1", "US-only states borrow German frames")
    check(seen.deadDe == "allied_dead", "bodies swapped")
    check(seen.sarge == "jager_aim", "Sarge wears the Jäger smock")
    check(seen.officer == "sarge_point", "enemy officers wear the US sergeant")
    check(seen.lt == "officer_aim", "your officer is the German officer")
    check(seen.cdo == "frie_idle", "commandos are Brandenburgers")
    check(seen.cdoAim == "axis_aim", "a Brandenburger state with no picture shows the German rifleman")
    check(seen.enemyOfficer == "sarge_aim", "an enemy officer is not relabelled")
    check(lt.tag == "allied" and cdo.tag == "allied" and rawget(_G, "gsOfficer_aim") == nil, "tags and gs pictures put back")
    check(seen.smoke == "sarge_smoke", "a state the other has no picture for keeps its own")
    check(seen.para == "fj_dead" and seen.fj == "para_idle", "para <-> fj")
    check(seen.ss == "allied_idle", "SS drawn as US riflemen")
    check(seen.vg == "grunt_dead" and seen.grunt == "vg_idle", "vg <-> grunt")
    check(seen.rank == "rank_0", "other pictures untouched")
    check(id[allied_idle] == "allied_idle" and id[sarge_aim] == "sarge_aim" and id[vg_dead] == "vg_dead", "put back after the draw")
    -- your AT men carry a Panzerschreck like the game's German gunners
    check(seen.back == "pack_shrek", "the launcher on your men's backs is the Panzerschreck")
    check(seen.aiming[1] == "axis_bazooka1" and seen.aiming[2] == 1 and seen.aiming[3] == 0,
        "aiming: the German gunner's frame, the Panzerschreck held up (shrek), not the bazooka")
    check(seen.fired[1] == "axis_bazooka2" and seen.fired[2] == 1, "just fired: the German gunner's second frame")
    check(seen.walking[1] == "axis_idle" and seen.walking[2] == 0 and seen.walking[3] == 2, "walking: as he is, launcher on his back")
    check(aiming.state == "bazooka" and aiming.shrek == 0 and aiming.bazooka == 3 and fired.state == "bazookaFired"
        and id[pack_zook] == "pack_zook", "states, launchers and the back picture all put back after the draw")
    player.gameType = 0
    drawState0()
    check(seen.us == "allied_idle", "campaign untouched")
    print(ok and "costume: all checks pass" or "costume: FAILED")
    love.event.quit(ok and 0 or 1)
end
