-- germanSide: what each group does on the field (Volkssturm refills, Luftwaffe steadies, SS
-- counter-intelligence and counter-battery):  lovec tests/groups
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    -- queued results for the d100 rolls; empty: 100. Other rolls: their top.
    local rolls = {}
    function randNbr(n)
        if n == 100 then return table.remove(rolls, 1) or 100 end
        return n
    end
    local said = {}
    function anounceStuff(t) said[#said + 1] = t end
    local floaty = {}
    function floatyText(d, t) floaty[#floaty + 1] = t end
    function buffer(d, kind) d.buff[#d.buff + 1] = { buffType = kind, buffTimer = 30 } end
    function death(dude) dude.dead, dude.health = 1, 0 end
    function axisFrontLine() return 5000 end
    local arty, ours = {}, {}
    function germanArtyPrefire(x, y) arty[#arty + 1] = x end
    function alliedArtyPrefire(x, y) ours[#ours + 1] = x end
    function love.update() return "updated" end
    local played = {}
    volksReinf = { clone = function() return { play = function() played[#played + 1] = "volksReinf" end } end }
    volksTxt = "Volkssturm element has been reinforced!!"

    player = { gameType = 1, gsSide = "german", mnb2SubGame = 0, deployedTroops = {} }
    local free = {}
    germanSide = {
        active = function() return player.gameType == 1 and player.gsSide == "german" end,
        enlistFree = function(group, job)
            local d = { faction = "allied", playerControlled = 1, gsGroup = group, spec = job, x = 100, y = 500, targety = 500,
                dead = 0, health = 25, buff = {} }
            table.insert(player.deployedTroops, d)
            free[#free + 1] = group .. " " .. job
            return d
        end,
    }
    germanSide.ownReinforcements = function() return germanSide.active() and player.mnb2SubGame ~= 7 and player.mnb2SubGame ~= 8 end
    assert(loadfile(BASE .. "script_groups.lua"))()
    local G = germanSide

    local function man(group, x, y)
        local d = { faction = "allied", playerControlled = 1, gsGroup = group, x = x or 300, y = y or 300, dead = 0, health = 50, buff = {} }
        table.insert(player.deployedTroops, d)
        return d
    end

    -- 1. Volkssturm: 10% a death (the game's own is 4%), 4 free riflemen from the top or bottom edge
    local v = man("volks")
    rolls = { 11 }
    death(v)
    check(love.update(0.1) == "updated" and #free == 0, "a roll of 11: no one (10%)")
    local v2 = man("volks")
    rolls = { 10, 1 } -- the refill roll, then the edge (1 < 50: the top)
    death(v2)
    check(#free == 0, "not made in the middle of the game's death")
    love.update(0.1)
    local last = player.deployedTroops[#player.deployedTroops]
    check(#free == 4 and free[1] == "volks rifle" and last.y == 5, "a roll of 10: 4 free Volkssturm riflemen, from the top")
    check(said[#said] == volksTxt and played[1] == "volksReinf", "the game's message and sound")
    local w = man("wehr")
    rolls = { 1 }
    death(w)
    love.update(0.1)
    check(#free == 4, "a Wehrmacht man's death brings no one")
    local enemy = { faction = "axis", gsGroup = "volks", dead = 0, health = 50 }
    rolls = { 1 }
    death(enemy)
    love.update(0.1)
    check(#free == 4, "nor an American's")

    -- only while fewer than 18 of them stand, counted as each one falls: 60 killed in one blast roll 18 times, not 60
    player.deployedTroops = {}
    free = {}
    local horde = {}
    for i = 1, 60 do horde[i] = man("volks") end
    for i = 1, 60 do rolls[i] = 1 end
    for i = 1, 60 do death(horde[i]) end
    check(60 - #rolls == 18, "60 fall at once: the last 18 of them roll, " .. 60 - #rolls)
    rolls = {}
    love.update(0.1)
    check(#free == 18 * 4, "and their four come: " .. #free)
    -- co-op: each player's own men count, and the four are the player's whose man fell
    G.seatOf = function(d) return d.coopOwner or 1 end
    player.deployedTroops, free = {}, {}
    local ann = {}
    for i = 1, 40 do man("volks").coopOwner = 1 end
    for i = 1, 5 do ann[i] = man("volks") ann[i].coopOwner = 2 end
    rolls = { 1 }
    death(player.deployedTroops[1])
    love.update(0.1)
    check(#free == 0, "the player with 40 gets none")
    rolls = { 1 }
    death(ann[1])
    love.update(0.1)
    local hers = 0
    for _, d in ipairs(player.deployedTroops) do if d.coopOwner == 2 and d.dead == 0 then hers = hers + 1 end end
    check(#free == 4 and hers == 8, "his teammate with 5 does, and they are hers: " .. hers)
    G.seatOf = nil
    player.deployedTroops, free = {}, { 1, 2, 3, 4 }

    -- 1b. Volkssturm mimic: half way to a better man's skill within 250 px; join his advance (50%)
    player.deployedTroops = {}
    local ss1 = man("ss", 300, 300); ss1.skill = 26; ss1.targetx, ss1.targety = 900, 320
    local vs = man("volks", 400, 300); vs.skill = 10; vs.targetx, vs.targety = 400, 300
    local lone = man("volks", 1500, 300); lone.skill = 10; lone.targetx, lone.targety = 1500, 300
    rolls = { 50 }
    check(G.volksMimic() == 1 and vs.skill == 18 and vs.gsMimic == 8, "near an SS man (26): skill 10 -> 18, and he joins the assault")
    check(vs.targetx >= 840 and vs.targetx <= 960 and vs.targety >= 260 and vs.targety <= 380, "to near the SS man's spot")
    check(lone.skill == 10 and lone.targetx == 1500, "a Volkssturm man on his own: as he was")
    vs.x, vs.y, vs.targetx, vs.targety = 2000, 300, 2000, 300
    rolls = { 1 }
    G.volksMimic()
    check(vs.skill == 10 and vs.gsMimic == nil, "away from the SS man: his own skill back")
    vs.x, vs.targetx, vs.targety = 400, 400, 300
    ss1.targetx = 300
    rolls = { 1 }
    check(G.volksMimic() == 0 and vs.skill == 18 and vs.targetx == 400, "the SS man holding: the bonus, no advance")
    vs.selected, ss1.targetx = true, 900
    rolls = { 1 }
    check(G.volksMimic() == 0, "a Volkssturm man you selected follows your orders, not the SS man")
    vs.selected = nil
    rolls = { 51 }
    check(G.volksMimic() == 0, "a roll of 51: he stays")

    -- 2. Luftwaffe: (5 x airmen)% every 10 s, hold fast for your men within 250 px of one
    player.deployedTroops, said, floaty = {}, {}, {}
    local a1, a2 = man("luft", 300, 300), man("luft", 2000, 300)
    local near, far, steady = man("wehr", 400, 350), man("wehr", 1200, 300), man("ss", 2100, 400)
    buffer(steady, "hold fast")
    rolls = { 11 }
    check(G.luftSteady() == 0 and #near.buff == 0, "2 airmen: 10%, a roll of 11 fails")
    rolls = { 10 }
    check(G.luftSteady() == 1 and near.buff[1].buffType == "hold fast" and #far.buff == 0 and #steady.buff == 1,
        "a roll of 10: the man near an airman holds fast; the far one doesn't, the steady one isn't doubled")
    check(#a1.buff == 0 and floaty[1] == "Haltet die Stellung!", "airmen don't steady themselves; one calls it")
    for _ = 1, 10 do man("luft", 5000, 300) end
    rolls = { 50 }
    near.buff = {}
    check(G.luftSteady() == 1, "12 airmen: 60%, capped at 50: a roll of 50 holds")
    rolls = { 51 }
    near.buff = {}
    check(G.luftSteady() == 0, "a roll of 51 doesn't")
    -- on a timer: every 10 s
    near.buff = {}
    rolls = { 1, 1 }
    love.update(5)
    check(#near.buff == 0, "not before 10 s")
    love.update(5)
    check(#near.buff == 1, "at 10 s")

    -- 3. SS
    player.deployedTroops, said, arty, ours = {}, {}, {}, {}
    rolls = { 1 }
    germanArtyPrefire(800, 300)
    check(arty[1] == 800 and #said == 0, "no SS: the American barrage falls where it was aimed")
    man("ss"); man("ss")
    arty = {}
    rolls = { 20 }
    germanArtyPrefire(800, 300)
    check(arty[1] == 5000 and said[1]:find("counter%-intelligence"), "2 SS: 20%, a roll of 20 sends it onto the American line")
    check(G.ssBarrages() == 0, "a barrage that didn't land on you doesn't count for counter-battery")
    arty, said = {}, {}
    rolls = { 21, 11 } -- counter-intel fails; counter-battery: 5 x 2 SS x 1 barrage = 10% fails at 11
    germanArtyPrefire(800, 300)
    check(arty[1] == 800 and #ours == 0 and G.ssBarrages() == 1, "a roll of 21: it lands; the first barrage counts")
    rolls = { 21, 20 } -- second barrage: 5 x 2 x 2 = 20%
    germanArtyPrefire(800, 300)
    check(#ours == 1 and ours[1] == 5000 and said[#said]:find("counter%-battery") and G.ssBarrages() == 0,
        "the second: 20%, a roll of 20: your guns answer on the American line, the count starts again")

    -- not on the US side, not in the paradrop or trench modes
    player.gsSide = "us"
    arty, said = {}, {}
    rolls = { 1, 1 }
    germanArtyPrefire(800, 300)
    check(arty[1] == 800 and #said == 0, "US side: the game's own")
    player.gsSide, player.mnb2SubGame = "german", 8
    local vv = man("volks")
    rolls = { 1 }
    death(vv)
    love.update(0.1)
    check(#free == 4, "trench mode: no Volkssturm refills")

    print(ok and "groups: all checks pass" or "groups: FAILED")
    love.event.quit(ok and 0 or 1)
end
