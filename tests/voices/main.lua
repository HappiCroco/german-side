-- germanSide voices swap test with fake sound banks:  lovec germanSide/tests/voices
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    local function bank(name, n) for i = 1, n do _G[name .. i] = { id = name .. i } end end
    bank("idle", 3); bank("germIdle", 2); bank("germ", 4); bank("firing", 5); bank("germFiring", 2)
    bank("sargeFun", 2); bank("germReload", 1); bank("contact", 3); bank("lineRetreat", 2); bank("germBack", 1)
    bank("bazookaSound", 2)
    reloadingz = { id = "reloadingz" }; bestOfUs = { id = "bestOfUs" }; shrekShot = { id = "shrekShot" }
    bank("airStrike", 2); bank("alliedPlane", 2)
    for _, n in ipairs({ "p47IncomingSound", "stukaSound", "axisPlane", "p38Flyby", "me262FlyBySound",
        "alliedCargoSound", "junkerSound", "germanAirCalled", "vetSave", "ironCrossSave" }) do _G[n] = { id = n } end
    for i = 1, 3 do _G["rally" .. i] = { id = "rally" .. i, clone = function(self) return self.id end } end
    ironCrossCall = { id = "ironCrossCall" }
    player = { gameType = 1, gsSide = "german" }
    assert(loadfile(BASE .. "script_costume.lua"))()
    assert(loadfile(BASE .. "script_voices.lua"))()
    germanSide.updateVoices()
    check(idle1.id == "germIdle1" and idle2.id == "germIdle2" and idle3.id == "germIdle1", "US idle -> German idle, wrapping")
    check(firing5.id == "germFiring1", "US firing -> German firing")
    check(contact2.id == "germ2", "call-outs -> German shouts")
    check(germ1.id == "firing1" and germ4.id == "firing4", "enemy chatter -> US firing lines (originals)")
    check(germIdle2.id == "idle2", "enemy idle -> US idle (originals)")
    check(germFiring2.id == "firing2", "enemy firing -> US firing")
    check(germBack1.id == "lineRetreat1", "enemy fall back -> US retreat")
    check(reloadingz.id == "germReload1", "single line mapped")
    check(type(sargeFun1) == "userdata" and type(bestOfUs) == "userdata", "talk with no German line is silent")
    check(sargeFun1:clone() ~= nil, "silent line clones")
    check(bazookaSound1.id == "shrekShot" and bazookaSound2.id == "shrekShot", "your launcher sounds like a Panzerschreck")
    check(shrekShot.id == "bazookaSound1", "the enemy's Panzerschreck sounds like a bazooka")
    check(p47IncomingSound.id == "stukaSound" and stukaSound.id == "p47IncomingSound", "P-47 <-> Stuka sounds")
    check(alliedPlane1.id == "axisPlane" and alliedPlane2.id == "axisPlane" and axisPlane.id == "alliedPlane1",
        "fighter sounds")
    check(p38Flyby.id == "me262FlyBySound" and me262FlyBySound.id == "p38Flyby", "P-38 <-> Me 262")
    check(alliedCargoSound.id == "junkerSound" and junkerSound.id == "alliedCargoSound", "C-47 <-> Ju 52")
    check(germanAirCalled.id == "airStrike1", "the German air call is a US radio line (the original, not the swapped one)")
    check(vetSave.id == "ironCrossSave" and ironCrossSave.id == "vetSave", "the saves' sounds swap sides")
    local seen = {}
    for _ = 1, 60 do seen[ironCrossCall:clone()] = true end
    check(seen.rally1 and seen.rally2 and seen.rally3 and not seen.germ1,
        "an enemy bearer's rally is one of the US officer's rally lines (the originals), varied")
    player.gameType = 0
    germanSide.updateVoices()
    check(p47IncomingSound.id == "p47IncomingSound" and germanAirCalled.id == "germanAirCalled", "plane sounds back")
    check(idle1.id == "idle1" and germ1.id == "germ1" and reloadingz.id == "reloadingz" and bestOfUs.id == "bestOfUs"
        and sargeFun1.id == "sargeFun1" and shrekShot.id == "shrekShot" and bazookaSound1.id == "bazookaSound1"
        and ironCrossCall.id == "ironCrossCall" and vetSave.id == "vetSave",
        "everything back outside Classic")
    player.gameType = 1
    love.update(0) -- the wrapper swaps on its own
    check(idle1.id == "germIdle1", "love.update swaps in")
    print(ok and "voices: all checks pass" or "voices: FAILED")
    love.event.quit(ok and 0 or 1)
end
