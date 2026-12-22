-- germanSide officer ranks and orders:  lovec germanSide/tests/ranks
local BASE = (love.filesystem.getSource():gsub("[/\\]+$", "")) .. "/../../"

function love.load()
    local ok = true
    local function check(c, m) if not c then ok = false; print("FAIL " .. m) end end
    local roll = 1
    function randNbr(n) return math.min(n, roll) end
    function distanceCheck2(a, b) return math.abs(a.x - b.x) + math.abs(a.y - b.y) end
    function los2() return true end
    local floaties = {}
    function floatyText(_, text) floaties[#floaties + 1] = text end
    local unpinned, allAround = 0, 0
    function massUnpin() unpinned = unpinned + 1 end
    function performAllAround() allAround = allAround + 1 end
    function soldierRankTell() return "the game's rank" end
    function death(dude) if dude.health <= 0 and dude.dead == 0 then dude.dead = 1 end end
    function drawState0() end
    function love.update() end
    function giveXp(dude, xp) dude.xp = dude.xp + xp end
    local function sanity(dude) if dude.xp > 100 then dude.xp = 100 end end -- the game's cap
    germanSide ={ active = function() return player.gameType == 1 and player.gsSide == "german" end }
    local freeMen = 0
    assert(loadfile(BASE .. "script_ranks.lua"))()
    local G = germanSide
    G.enlistFree = function() freeMen = freeMen + 1 end

    check(G.officerRankFor(0) == 1 and G.officerRankFor(24) == 1 and G.officerRankFor(25) == 2
        and G.officerRankFor(100) == 5 and G.officerRankFor(9999) == 11, "a rank every 25 XP, Leutnant to Generalfeldmarschall")

    local function man(spec, x)
        return { faction = "allied", playerControlled = 1, spec = spec, x = x, y = 300, xp = 0, health = 50,
            dead = 0, skill1Timer = 0, skill2Timer = 0 }
    end
    local officer, rifle = man("officer", 1000), man("rifle", 1100)
    player = { gameType = 1, gsSide = "german", deployedTroops = { officer, rifle } }

    love.update(0.1)
    check(officer.germRank == 1 and #floaties == 0, "a new officer is a Leutnant, quietly")
    check(soldierRankTell(officer) == "Leutnant" and soldierRankTell(rifle) == "the game's rank", "rank names")
    officer.xp = 60
    love.update(0.1)
    check(officer.germRank == 3 and floaties[1] == "Befördert: Hauptmann", "promoted to Hauptmann at 60 XP, announced")
    check(G.officerBoard(officer) == nil or true, "board lookup runs")

    -- the top rank earns the officers' ribbons (script_ribbons.lua G.officerMaxed), once
    local maxed = {}
    local shoutsBefore = #floaties
    G.officerMaxed = function(o) maxed[#maxed + 1] = o end
    local marshal = man("officer", 1000)
    marshal.xp = 90
    player.deployedTroops = { marshal }
    giveXp(marshal, 30)
    sanity(marshal)
    check(marshal.xp == 100 and marshal.gsXpOver == 20 and G.officerXp(marshal) == 120,
        "XP past the game's cap of 100 is kept for him: " .. tostring(marshal.gsXpOver))
    giveXp(marshal, 50)
    giveXp(marshal, 79) -- two in one frame, before the game's cap
    sanity(marshal)
    love.update(0.1)
    check(marshal.germRank == 10 and #maxed == 0, "Generaloberst at 249 XP: no ribbon yet")
    local plain = man("rifle", 0)
    plain.xp = 95
    giveXp(plain, 30)
    check(plain.gsXpOver == nil, "only officers keep XP past 100")
    giveXp(marshal, 1)
    sanity(marshal)
    love.update(0.1)
    love.update(0.1)
    check(marshal.germRank == 11 and #maxed == 1 and maxed[1] == marshal, "Generalfeldmarschall at 250 XP: the ribbons, once")
    -- with the Marschallstab (301) officers start one rank up
    G.OFFICER_RIBS = { marschall = 301 }
    G.hasOfficerRib = function(n) return n == 301 end
    check(G.officerRankFor(0) == 2 and G.officerRankFor(25) == 3 and G.officerRankFor(225) == 11,
        "with the Marschallstab: Oberleutnant at 0 XP, the top at 225")
    local young = man("officer", 1000)
    player.deployedTroops = { young }
    local said = #floaties
    love.update(0.1)
    check(young.germRank == 2 and #floaties == said, "a new officer starts as Oberleutnant, quietly")
    G.hasOfficerRib, G.OFFICER_RIBS, G.officerMaxed = nil, nil, nil
    player.deployedTroops = { officer, rifle }
    for i = #floaties, shoutsBefore + 1, -1 do floaties[i] = nil end -- (the orders below count shouts)

    -- his Rally wait is shorter for his rank (Hauptmann: x0.9)
    officer.skill1Timer = 180
    love.update(0.1)
    check(math.abs(officer.skill1Timer - 162) < 0.01, "Hauptmann's Rally wait: 180 -> 162")
    love.update(0.1)
    check(math.abs(officer.skill1Timer - 162) < 0.01, "shortened once, not every frame")

    -- a man of his dies in sight: an order (d10 = 1 < 3 + 5), then a wait
    roll = 1
    rifle.health = 0
    death(rifle)
    check(#floaties == 2 and (freeMen > 0 or unpinned == 1 or allAround == 1), "he gives an order: " .. tostring(floaties[2]))
    check(officer.gsOrderWait == 5, "then waits (d100 - 30, at least 5 s)")
    local before = #floaties
    local second = man("rifle", 1050)
    table.insert(player.deployedTroops, second)
    second.health = 0
    death(second)
    check(#floaties == before, "no second order while he waits")
    love.update(6)
    local third = man("rifle", 5000)
    table.insert(player.deployedTroops, third)
    third.health = 0
    death(third)
    check(#floaties == before, "no order for a man out of his reach")

    -- each order does its thing
    floaties = {}
    G.officerOrder(officer, "reinforce")
    check(freeMen >= 1 and floaties[1] == "Verstärkung nach vorn!", "reinforcements: free Wehrmacht men")
    G.officerOrder(officer, "steady")
    check(unpinned >= 1, "steady: the game's mass unpin")
    G.officerOrder(officer, "allAround")
    check(allAround >= 1, "all-round defence: the game's order, free")

    -- the Iron Cross call: in a fight, with friends around him
    local buffs = {}
    function buffer(d, kind) buffs[#buffs + 1] = kind end
    local called = 0
    ironCrossCall = { clone = function() return { play = function() called = called + 1 end } end }
    player.iconCue = {}
    officer.health, officer.gsCrossWait, officer.gsCrossCheck = 50, 0, 0
    local mate = man("rifle", 1100)
    mate.buff = {}
    player.deployedTroops = { officer, mate }
    love.update(2.1)
    check(called == 0, "no call with no attacker near")
    local yank = { faction = "axis", x = 1600, y = 300, dead = 0, health = 100 }
    table.insert(player.deployedTroops, yank)
    local running = germanSide.paused
    germanSide.paused = function() return true end
    love.update(2.1)
    check(called == 0, "paused: he keeps quiet")
    germanSide.paused = running
    love.update(2.1)
    check(called == 1 and buffs[1] == "iron cross" and #player.iconCue == 2 and player.iconCue[1].name == "ironCross",
        "the officer's Iron Cross call: the game's buff and the cross over him and his man")
    check(math.abs(officer.gsCrossWait - 180 * 0.9) < 0.01, "then waits 180 s, shorter for his rank (Hauptmann x0.9)")
    love.update(2.1)
    check(called == 1, "not again while he waits")

    -- the US side: nothing
    player.gsSide = "us"
    local fresh = man("officer", 0)
    player.deployedTroops = { fresh }
    love.update(0.1)
    check(fresh.germRank == nil and soldierRankTell(fresh) == "the game's rank", "US side: the game's officer")

    print(ok and "ranks: all checks pass" or "ranks: FAILED")
    love.event.quit(ok and 0 or 1)
end
