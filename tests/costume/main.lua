-- germanSide costume swap test: real 1x1 pictures, a fake battle draw that records what it sees.
--   lovec germanSide/tests/costume
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local id = {} -- picture -> the global it was loaded as
    local function pic(n)
        local img = love.graphics.newImage(love.image.newImageData(1, 1))
        _G[n] = img; id[img] = n
    end
    for _, s in ipairs({ "idle", "aim", "dead", "analyze", "brief", "bazooka", "bazookaFired", "observe", "bazooka1", "bazooka2" }) do
        pic("allied_" .. s)
    end
    for _, s in ipairs({ "idle", "aim", "dead", "observe", "bazooka1", "bazooka2" }) do pic("axis_" .. s) end
    for _, s in ipairs({ "idle", "aim", "point" }) do pic("sarge_" .. s); pic("officer_" .. s); pic("jager_" .. s) end
    pic("sarge_smoke") -- sarge-only state: keeps its own picture
    pic("frie_idle") -- Brandenburgers: idle only (aim falls back to the German rifleman's)
    for _, s in ipairs({ "idle", "dead" }) do pic("para_" .. s); pic("fj_" .. s); pic("ss_" .. s); pic("vg_" .. s); pic("grunt_" .. s) end
    for _, u in ipairs({ "volks", "french", "officer", "sarge", "jager", "frie" }) do pic(u .. "_dead") end
    for _, s in ipairs({ "idle", "aim", "dead" }) do pic("crew_" .. s) end -- the men out of an enemy tank
    pic("rank_0") -- not a unit: untouched
    pic("pack_zook"); pic("pack_shrek") -- the US bazooka and the Panzerschreck on a man's back
    pic("cargoCrate"); pic("supplyCrate"); pic("parachute") -- the crates, the drop's chute
    pic("gsSupplyChute"); pic("gsGermanCargoCrate") -- ours (script_radio.lua)
    local seen
    local lt = { tag = "allied", spec = "officer", faction = "allied", state = "aim" }
    local cdo = { tag = "allied", spec = "commando", faction = "allied", state = "idle" }
    local enemyOfficer = { tag = "officer", spec = "officer", faction = "axis", state = "aim" }
    -- your AT men: one aiming, one just fired, one walking (launcher on his back)
    local aiming = { tag = "allied", spec = "AT", faction = "allied", playerControlled = 1, state = "bazooka", bazooka = 3, shrek = 0 }
    local fired = { tag = "allied", spec = "AT", faction = "allied", playerControlled = 1, state = "bazookaFired", bazooka = 2, shrek = 0 }
    local walking = { tag = "allied", spec = "AT", faction = "allied", playerControlled = 1, state = "idle", bazooka = 2, shrek = 0 }
    -- the Americans' Panzerschreck men (the game's shrek): one aiming, one just fired, one walking
    local usAiming = { tag = "axis", faction = "axis", state = "bazooka1", shrek = 1, bazooka = 0 }
    local usFired = { tag = "axis", faction = "axis", state = "bazooka2", shrek = 1, bazooka = 0 }
    local usWalking = { tag = "axis", faction = "axis", state = "idle", shrek = 1, bazooka = 0 }
    -- a grenadier of yours (2 grenades), a man with none, an American with some
    local grenadier = { tag = "allied", faction = "allied", playerControlled = 1, state = "idle", frags = 2, lootFrag = 0 }
    local noFrags = { tag = "allied", faction = "allied", playerControlled = 1, state = "idle", frags = 0, lootFrag = 0 }
    local yankFrags = { tag = "axis", faction = "axis", playerControlled = 0, state = "idle", frags = 2, lootFrag = 0 }
    -- a Big Red One man the crowd brought, and a plain GI
    local bro = { tag = "axis", faction = "axis", state = "idle", gsCrowd = true }
    local broZook = { tag = "axis", faction = "axis", state = "bazooka1", shrek = 1, bazooka = 0, gsCrowd = true }
    local gi = { tag = "axis", faction = "axis", state = "idle" }
    local sapper = { tag = "axis", faction = "axis", state = "idle", spec = "", gsEngineer = true } -- an American engineer
    -- the game's throwFrag, cut down: the round US grenade for the allied side, the stick for the other
    function throwFrag(i)
        local dude = player.deployedTroops[i]
        local allied = dude.faction == "allied"
        table.insert(player.particles, { sprite = allied and "frag" or "fragVc", xoffset = allied and 20 or 6, yoffset = allied and 20 or 18 })
    end
    function drawState0()
        local function n(g) return id[_G[g]] end
        local function body(s) return id[_G[s.tag .. "_" .. s.state]] end
        seen = { us = n("allied_idle"), de = n("axis_idle"), brief = n("allied_brief"), analyze = n("allied_analyze"),
            zook = n("allied_bazooka"), deadDe = n("axis_dead"), sarge = n("sarge_aim"), officer = n("officer_point"),
            smoke = n("sarge_smoke"), para = n("para_dead"), fj = n("fj_idle"), ss = n("ss_idle"), vg = n("vg_dead"),
            crew = { n("crew_idle"), n("crew_aim"), n("crew_dead") },
            grunt = n("grunt_idle"), rank = n("rank_0"), lt = body(lt), cdo = body(cdo), cdoAim = n("gsCommando_aim"),
            enemyOfficer = body(enemyOfficer), back = n("pack_zook"),
            aiming = { body(aiming), aiming.shrek, aiming.bazooka }, fired = { body(fired), fired.shrek, fired.bazooka },
            walking = { body(walking), walking.shrek, walking.bazooka },
            usBack = n("pack_shrek"), usAiming = { body(usAiming), usAiming.shrek }, usFired = { body(usFired), usFired.shrek },
            usWalking = { body(usWalking), usWalking.shrek },
            belts = { grenadier.lootFrag, noFrags.lootFrag, yankFrags.lootFrag },
            bro = body(bro), broZook = body(broZook), gi = body(gi),
            crates = { n("cargoCrate"), n("supplyCrate"), n("parachute") }, sapperSpec = sapper.spec, giSpec = gi.spec,
            bodies = {} }
        for i, d in ipairs(player.deco or {}) do seen.bodies[i] = id[_G[d.name]] or ("no picture: " .. tostring(d.name)) end
        return "drawn"
    end
    player = { gameType = 1, gsSide = "german", particles = {},
        deployedTroops = { lt, cdo, enemyOfficer, aiming, fired, walking, usAiming, usFired, usWalking, grenadier, noFrags, yankFrags, bro, broZook, gi, sapper } }
    local G = assert(loadfile(BASE .. "script_costume.lua"))()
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
    check(table.concat(seen.crew, " ") == "allied_idle allied_aim allied_dead", "the crew of an enemy tank are Americans: " .. table.concat(seen.crew, " "))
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
    -- the Americans' Panzerschreck men carry the US bazooka
    check(seen.usBack == "pack_zook", "the launcher on an American's back is the bazooka")
    check(seen.usAiming[1] == "allied_bazooka" and seen.usAiming[2] == 0,
        "an American aiming: the US bazooka man's frame, no Panzerschreck held up: " .. tostring(seen.usAiming[1]))
    check(seen.usFired[1] == "allied_bazookaFired" and seen.usFired[2] == 0, "just fired: the US bazooka man's second frame")
    check(seen.usWalking[1] == "allied_idle" and seen.usWalking[2] == 1, "walking: the GI, the bazooka on his back")
    check(usAiming.state == "bazooka1" and usAiming.shrek == 1 and usFired.state == "bazooka2" and id[pack_shrek] == "pack_shrek"
        and rawget(_G, "axis_bazookaFired") == nil and rawget(_G, "axis_bazooka") == nil, "the Americans' states, launchers and pictures put back after the draw")
    -- the crowd's Big Red One: the game's grunt (the Sarge model); a plain GI stays the US rifleman
    check(seen.bro == "sarge_idle" and seen.gi == "allied_idle", "a crowd man wears the Sarge's pictures, a GI his own: "
        .. tostring(seen.bro) .. ", " .. tostring(seen.gi))
    check(seen.broZook == "allied_bazooka", "a crowd bazooka man aiming: the US bazooka frame (the grunt has none here)")
    check(bro.tag == "axis" and broZook.tag == "axis" and broZook.state == "bazooka1" and rawget(_G, "gsBro_idle") == nil,
        "tags, states and pictures put back after the draw")
    -- the Americans' engineers wear the engineer's pack (spec engy) for the draw only
    check(seen.sapperSpec == "engy" and seen.giSpec == nil and sapper.spec == "", "an American engineer drawn with the pack, put back after")
    -- crates: your airdrop German, the Americans' supplies US
    check(seen.crates[1] == "gsGermanCargoCrate" and seen.crates[2] == "cargoCrate" and seen.crates[3] == "gsSupplyChute",
        "the airdrop's crate and chute German, the Americans' supply crate US: " .. table.concat(seen.crates, ", "))
    check(id[cargoCrate] == "cargoCrate" and id[supplyCrate] == "supplyCrate" and id[parachute] == "parachute",
        "the crates and the chute put back after the draw")
    -- grenades: on the belt of your men who have some (the game's pack_frag), for the draw only
    check(seen.belts[1] == 1 and seen.belts[2] == 0 and seen.belts[3] == 0,
        "a stick grenade on your grenadier's belt; not on a man with none, nor on an American")
    check(grenadier.lootFrag == 0, "his belt put back after the draw")
    -- thrown: your men stick grenades, the Americans round ones
    local troops = player.deployedTroops
    local mine, theirs
    for i, d in ipairs(troops) do
        if d == grenadier then mine = i elseif d == yankFrags then theirs = i end
    end
    throwFrag(mine); throwFrag(theirs)
    local p1, p2 = player.particles[1], player.particles[2]
    check(p1.sprite == "fragVc" and p1.xoffset == 6 and p1.yoffset == 18, "your man throws a stick grenade")
    check(p2.sprite == "frag" and p2.xoffset == 20, "an American a round one")
    -- bodies (the game names them "<tag>_dead" when the man dies; qm.toml calls markBody right after)
    local function die(dude)
        player.deco[#player.deco + 1] = { name = dude.tag .. "_dead" }
        G.markBody(player.deco[#player.deco], dude)
    end
    player.deco = {}
    die({ tag = "allied", faction = "allied", gsGroup = "volks", spec = "rifle" })
    die({ tag = "allied", faction = "allied", gsGroup = "luft", spec = "officer" })
    die({ tag = "allied", faction = "allied", spec = "commando" })
    die({ tag = "allied", faction = "allied", spec = "rifle" })
    die({ tag = "axis", faction = "axis", gsCrowd = true })
    die({ tag = "axis", faction = "axis" })
    drawState0()
    local want = { "volks_dead", "officer_dead", "frie_dead", "axis_dead", "sarge_dead", "allied_dead" }
    for i, w in ipairs(want) do
        check(seen.bodies[i] == w, "body " .. i .. ": " .. tostring(seen.bodies[i]) .. ", wanted " .. w)
    end
    check(player.deco[1].name == "allied_dead" and player.deco[5].name == "axis_dead" and rawget(_G, "gsBodyvolks_dead") == nil,
        "the bodies keep the game's names outside the draw")
    -- a Brandenburger's own grenades don't show, one he picked up does
    grenadier.gsGroup = "brand"
    drawState0()
    check(seen.belts[1] == 0, "no stick grenade on a Brandenburger's belt")
    grenadier.lootFrag = 1
    drawState0()
    check(seen.belts[1] == 1 and grenadier.lootFrag == 1, "but one he picked up, to throw with a right click")
    grenadier.gsGroup, grenadier.lootFrag = nil, 0
    -- your pioneers: a kit of their own in their unit's uniform, for the draw only, and no US pack
    local wehr = { tag = "allied", faction = "allied", spec = "engy", state = "idle" }
    local ssMan = { tag = "allied", faction = "allied", spec = "engy", state = "idle", gsGroup = "ss" }
    local commander = { tag = "allied", faction = "allied", spec = "officer", state = "idle", gsGroup = "ss" }
    local yank = { tag = "allied", faction = "allied", spec = "engy", state = "idle", gsYank = true }
    local other = { tag = "allied", faction = "allied", spec = "engy", state = "idle", modularVariant = "someMod" }
    local men, before, troopsThen = { wehr, ssMan, commander, yank, other, sapper }, drawState0, player.deployedTroops
    local kits, packs = {}, {}
    local vanilla = G.dressVehicles -- (called inside the draw: a look at the men while they are dressed)
    G.dressVehicles = function()
        for i, d in ipairs(men) do kits[i], packs[i] = d.modularVariant or "none", G.ownPack(d) end
    end
    player.deployedTroops = men
    drawState0()
    check(kits[1] == "none", "no engine: his unit's pictures, as before")
    soldierKits = { gsPioneer_axis = {}, gsPioneer_ss = {} }
    drawState0()
    check(table.concat(kits, " ") == "gsPioneer_axis gsPioneer_ss none none someMod none", "the pioneers' kits: " .. table.concat(kits, " "))
    check(packs[1] and packs[2] and not packs[4] and not packs[5] and not packs[6], "the game's pack stays off yours, and on the others")
    wehr.spec = "sapper"
    drawState0()
    check(kits[1] == "gsPioneer_axis", "a sapper wears it too: " .. kits[1])
    check(wehr.modularVariant == nil and ssMan.modularVariant == nil and other.modularVariant == "someMod" and ssMan.tag == "allied"
        and not G.ownPack(wehr), "put back after the draw")
    player.deco = {}
    die(ssMan); die(commander); die(other)
    pic("ssPioneerBody")
    modularSoldiers = { decoFrame = function(deco) return deco.modularVariant == "gsPioneer_ss" and ssPioneerBody or nil end }
    drawState0()
    check(seen.bodies[1] == "ssPioneerBody" and player.deco[1].name == "allied_dead", "a dead SS pioneer lies there as one: " .. tostring(seen.bodies[1]))
    check(seen.bodies[2] == "officer_dead" and player.deco[3].gsBody == nil, "the others as they were")
    soldierKits, modularSoldiers = nil, nil -- (a save opened where the kits can't be drawn)
    drawState0()
    check(seen.bodies[1] == "axis_dead", "no engine: the German rifleman's body: " .. tostring(seen.bodies[1]))
    G.dressVehicles, player.deployedTroops = vanilla, troopsThen
    check(before == drawState0, "the same draw")
    player.deco = { { name = "allied_dead", gsBody = "volks" } } -- a loaded map: found by its mark
    drawState0()
    check(seen.bodies[1] == "volks_dead", "a loaded map's marked body: " .. tostring(seen.bodies[1]))
    player.gameType = 0
    drawState0()
    check(seen.us == "allied_idle", "campaign untouched")
    print(ok and "costume: all checks pass" or "costume: FAILED")
    love.event.quit(ok and 0 or 1)
end
