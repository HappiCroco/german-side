-- =========================================================
-- germanSide: the battle conditions, told and played from the German side
-- (owner, 2026-12-23: "translate battle conditions. Remake some ... British Commandos or something hit squad")
-- The game's 74 conditions work on "Allies" (your men, here Germans) and "Axis" (here the Americans), so most
-- only need their words. Some are the American side's own story and are remade in script_war.lua's battles:
--   56 the Brandenburger hit squad -> British commandos who hunt you    57 H-Hour -> Volksgrenadiers with you
--   61 the supply crate -> a Panzerfaust each     63 the butter bar -> a Party official nobody wants
--   66 link up -> four men of a broken unit       68 the Tiger hunt -> a Tiger of your own
-- Left out of a German war: 51 and 73 (missions of their own) and 74 (its manor needs the game's own field).
-- =========================================================
germanSide = germanSide or {}
local G = germanSide
local W = G.war

G.CONDITIONS = {
    { "VIOLENCE OF ACTION", "Today both sides want it over with. All weapons do 2x damage." },
    { "UPHILL BATTLE", "The Americans sit on the hill and watch us come. Your men are 5% slower and the enemy sees 5% further." },
    { "HIGH GROUND", "For once we have the hill. The Americans are 5% slower and your men see 5% further." },
    { "MUD AND RAIN", "It has rained since yesterday. Weapons jam 10% more often and everyone sees 10% less, on both sides." },
    { "MOBILE DEFENSE", "Nobody knows where the line is anymore. Expect vehicles of both sides driving across the field." },
    { "BARRAGE", "Both sides are shelling this sector. Spread out and keep your helmets on." },
    { "MARCH BATTALION", "A few replacements came up with the ration truck. The first man you lose is replaced at the start line." },
    { "DUG IN", "The Americans expected us and brought shovels. 10% more fortifications." },
    { "WEAK SPOT", "Recon found a gap in their line. 10% fewer fortifications." },
    { "HOT SOUP", "The field kitchen found us, and there is meat in it. Your men have 10% more max health." },
    { "ERSATZ BREAD", "Half of the bread is sawdust again. Your men have 10% less max health." },
    { "COLD NIGHT", "No fires were allowed last night. Your men's morale recovers 5% slower." },
    { "BLESSED CLOUDS", "Low, thick clouds. No Jabos today, but no planes of ours either." },
    { "SURPRISE ATTACK", "The Americans are still at breakfast. They react 10% slower." },
    { "STRAY PANZER", "A Panzer IV lost its company and its crew doesn't want to be alone. It comes with you." },
    { "HOMESICK", "They were told it would be over by Christmas. The Americans have 5% less morale." },
    { "LONG WAY HOME", "The regiment is further away than the map says. The field is 15% longer." },
    { "SHORT LINES", "Both lines are close here. The field is 15% shorter, and everyone on it is closer together." },
    { "OLD HANDS", "These Americans have fought since Africa. They shoot 5 points better." },
    { "WOLF PACK", "Our U-boats sank their supply convoy. 10% less chance of special equipment for the Americans." },
    { "FRESH FROM THE FACTORY", "New weapons, still in grease paper. Yours jam 20% less." },
    { "A NIGHT'S SLEEP", "A real roof and eight hours of sleep. Your men start with 10% more morale." },
    { "HOME GROUND", "We have held this place for weeks and know every ditch. Your men move 10% faster." },
    { "NO TIME", "The order came five minutes ago. Your men react 10% slower." },
    { "MORE OF THEM", "They always have more. Expect a few more Americans than reported." },
    { "THEY LOOKED ELSEWHERE", "The Americans moved men to another sector. A few fewer than reported." },
    { "LUFTWAFFE SIGHTED", "Our fighters really are up there today. American air support has a 20% chance of being called off." },
    { "JABO WEATHER", "Not a cloud in the sky. American planes have a 20% chance of coming back for a second pass." },
    { "FOUND AMERICAN CRATE", "The pioneers found an American weapon crate and left it at the start line. Help yourselves." },
    { "LETTER FROM HOME", "She waited. +100 XP for the commander." },
    { "HEAVY FLAK", "The Americans dug in heavy anti-aircraft guns, and they aren't pointing at the sky." },
    { "BORROWED KÜBELWAGEN", "The recon men lent us a Kübelwagen with a machine gun. They want it back." },
    { "AERIAL PHOTOS", "One of our planes came back with pictures. Every American is spotted for the first 30 seconds." },
    { "ANTI-TANK GUNS", "American anti-tank guns are hidden in this sector. Look at the hedges before a tank does." },
    { "COUNT YOUR ROUNDS", "The ammunition truck burned on the road. Your men's bursts are 10% shorter." },
    { "FULL BELTS", "The ammunition truck got through. Your men's bursts are 10% longer." },
    { "QUARTERMASTER'S GIFT", "Somebody signed the wrong paper. Extra equipment comes up to the front." },
    { "LATRINE DUTY", "One of your men dug latrines all night. He lost 5% morale and gained some experience." },
    { "REGULATIONS", "An inspector didn't like our collection of weapons. Men with non-standard guns get a Gewehr 43." },
    { "WIRE CUTTERS", "Everyone got wire cutters. Your men cut any wire they touch." },
    { "REAL COFFEE", "Not acorns. Real coffee. Your men have 5% more morale and move 5% faster." },
    { "NIGHT MARCH", "The trucks have no fuel, so we walked. Your men have 10% less morale and move 5% slower." },
    { "NO MAN'S LAND", "Both sides shelled this place for days. There are duds everywhere, so watch your step." },
    { "MINES!", "Nobody has a map of these mines. Go slowly, or bring an engineer." },
    { "SCHOOL ATLAS", "Our map shows the railways of 1912. Artillery and air strikes land 10% wider." },
    { "GOOD MAPS", "We took these from an American officer. Artillery and air strikes land 10% closer." },
    { "DYSENTERY", "The water was bad. Your men have 10 less health." },
    { "HALFTRACK PATROLS", "American halftracks are never far away. Every American killed has a 1% chance of bringing one." },
    { "ORDERS FROM ABOVE", "A general is on the telephone. Win within 20 minutes for 2x XP, or get nothing." },
    { "THEY TRUST YOU", "They would follow you anywhere. Come back with all six for 2x XP. Losing a man hurts morale twice as much." },
    { "DEFENSE IN DEPTH", "The Americans wait together at the far end of the field." },
    { "MASTER SNIPER", "One of the Americans never misses. Stay out of the open." },
    { "SCREAMING EAGLES", "American paratroopers are waiting at their planes. Every American killed has a 1% chance of a drop on your heads." },
    { "SCOUTS BEHIND US", "American scouts slipped through the line. Every American killed has a 1% chance of bringing them out." },
    { "NIGHT ATTACK", "We go in the dark. The Americans react 10% slower and everyone sees half as far." },
    { "THE RED BERETS", "Six British commandos were sent to find you. They are tough, they shoot well, and after a minute they come for you." },
    { "H-HOUR", "Division put everything into today's attack. Six Volksgrenadiers go with you." },
    { "ARTILLERY DUEL", "Our howitzers and theirs are fighting over your heads. Let's hope ours are better." },
    { "BAZOOKA TEAMS", "Bazooka teams are hiding here. Every shot of a tank of ours has a 2% chance of bringing one out." },
    { "KETTENKRAD", "Supply works today, nobody knows why. Every American killed has a 3% chance of bringing a Kettenkrad with supplies." },
    { "ONE SHOT EACH", "A truck full of Panzerfausts broke down behind us. One for each of your men lies in front of them." },
    { "RADIO SILENCE", "No briefing, no explanation. The other two conditions are unknown." },
    { "THE GOLDEN PHEASANT", "A Party official wants a photo at the front. He stays with you and can't shoot. If something happens to him, nobody will ask questions." },
    { "LIGHT GUNS", "Small American anti-tank guns are hidden in this sector, and they are hard to spot." },
    { "HOME GUARD", "The old men here know every path. Spotting an American has a 3% chance of bringing them in on his flank." },
    { "STRAGGLERS", "Four men of a broken regiment found us last night. They have nowhere else to go, so they fight with you." },
    { "THE JETS", "A pair of Me 262s is hunting over this sector. They're fast and not very careful, so keep your distance." },
    { "PANZER ACE", "A Tiger with a lot of kill rings on its barrel has been sent to this sector. It fights beside you for as long as its fuel lasts." },
    { "TOO FAR FORWARD", "We are ahead of everyone else, and our flanks are open. Expect more Americans than reported." },
    { "REAR AREA", "Others are doing the fighting today. Two fewer Americans than reported." },
    { "TOMMY GIFT", "The British left a Boys anti-tank rifle and 10 rounds at the start line. Very kind." },
    { "REGISTERED GROUND", "American artillery has already measured this field. Stay off the ground marked with brick dust when they can see you." },
    { "THE BRIDGE", "Our paratroopers hold a bridge. Reach them before the Americans do for 2x XP, or get nothing." },
    { "THE MANOR", "American staff officers have moved into a manor. Search the house for papers once it is clear." },
}

for id, c in ipairs(G.CONDITIONS) do
    G.CAMPAIGN_TEXTS["conditionTitle_" .. id], G.CAMPAIGN_TEXTS["conditionText_" .. id] = c[1], c[2]
end
-- pictures of our own, in the game's place while a German campaign is in (tools/conditionPictures makes them)
G.CONDITION_PICTURES = { 56, 63 } -- the commandos, the Golden Pheasant himself (the owner's idea; free photos, credited in README.md)
for _, id in ipairs(G.CONDITION_PICTURES) do
    local file = G.readModFile and G.readModFile("images/cond" .. id .. ".png")
    local ok, img = pcall(function() return file and love.graphics.newImage(file) end)
    if ok and img then G.CAMPAIGN_TEXTS["cond" .. id] = img else print("[germanSide] no picture for condition " .. id) end
end
G.CAMPAIGN_TEXTS.panzerTxt ="An American halftrack is coming!"
G.CAMPAIGN_TEXTS.weaselInboundTxt = "A Kettenkrad with supplies is on its way!"

-- (a line written in the game's code, not in its texts)
local vanillaAnounce = anounceStuff
function anounceStuff(stuff, ...)
    if stuff == "Partisans are joining the fight!!" and W.on() then stuff = "The home guard is joining the fight!" end
    return vanillaAnounce(stuff, ...)
end

-- ---------------------------------------------------------------- the remade ones
W.BANNED = { [51] = true, [73] = true, [74] = true }

-- the game's own effect of the five that are ours now: taken off again
local vanillaAffect = affectBc
function affectBc(...)
    local results = { vanillaAffect(...) }
    if W.on() then
        for _, k in ipairs({ "bcModAssault", "bcModSupply", "bcModEscort", "bcModLink", "bcModTigerFight" }) do player[k] = 0 end
    end
    return unpack(results)
end

-- the hit squad is put together in setField, out of the mission's own Americans
local vanillaBrandies = makeBrandies
function makeBrandies(...)
    if W.mission() then return end
    return vanillaBrandies(...)
end

-- how many Americans, with the conditions counted in
function W.count(m)
    local n = m.us
    if checkBc(25) then n = n + 3 end
    if checkBc(26) then n = n - 3 end
    if checkBc(69) then n = n + 2 end
    if checkBc(70) then n = n - 2 end
    return math.max(6, n)
end

W.SQUAD = 6 -- commandos
function W.commandos(list) -- the last six of them
    if not checkBc(56) then return end
    local have = 0 -- (co-op: some are made with the field, script_coopWar.lua)
    for _, d in ipairs(list) do if d.gsUsCommando then have = have + 1 end end
    for i = #list, 1, -1 do
        if have >= W.SQUAD then break end
        if not list[i].gsUsCommando then
            have = have + 1
            list[i].tag = "axis"
            G.makeCommando(list[i], i == #list)
        end
    end
end

-- the friends and gifts: `friend(unit, x, y)` makes a German beside you
function W.gifts(m, friend, at)
    local function some(n, unit)
        for i = 1, n do friend(unit, (at > 0 and at - 60 or 40) + randNbr(60), 40 + (i * 110) % 640) end
    end
    if checkBc(57) then some(6, "vg") end
    if checkBc(66) then some(4, "wehr") end
    if checkBc(68) then spawnChurchill() end -- (your Tiger, script_vehicles.lua)
    if checkBc(61) then
        W.layOut(W.copies("panzerFaust", 6), nil, m) -- (on the ground, to be taken: script_war.lua)
    end
    if checkBc(63) then
        some(1, "wehr")
        local d = player.deployedTroops[#player.deployedTroops]
        d.name, d.spec, d.skill, d.health, d.maxHealth = "Kreisleiter Bauch", "officer", 1, 60, 60
        m.boss = d.id
        if W.guardsBoss() then
            m.duty, d.gsBehind, d.health, d.maxHealth = true, true, 100, 100
            anounceStuff("Bring the Kreisleiter through alive!")
        end
    end
end

-- The SS have to bring the Golden Pheasant through (owner, 2026-12-24): the game's own rule for the new
-- lieutenant, 2x XP if he lives and none if he dies. He keeps behind the squad for them.
function W.guardsBoss() return W.unitOf().id == "ss" end
G.PHEASANT_DUTY = "A Party official wants a photo at the front, and you were chosen to guard him. He can't shoot. "
    .. "2x XP if he gets through alive, 0 XP if he doesn't."

-- just before the game counts a won mission's XP: it looks for its lieutenant by name
function W.reportBoss(m)
    if not m.duty then return end
    player.bcModEscort = 1
    for _, d in ipairs(player.deployedTroops) do
        if d.id == m.boss and d.dead ~= 1 and (d.health or 0) > 10 then d.name = "the new 2lt" end
    end
end

local function living(d) return d.dead ~= 1 and (d.health or 0) > 10 end

function W.conditionSecond(m)
    if m.boss then
        local boss
        for _, d in ipairs(player.deployedTroops) do if d.id == m.boss then boss = d end end
        if not boss or not living(boss) then
            m.boss = nil
            if m.duty then
                anounceStuff("The Kreisleiter is dead! Berlin wants names. No XP")
            else
                player.experience = player.experience + 50
                anounceStuff("The Kreisleiter is dead. What a shame. +50 XP")
            end
        end
    end
    if checkBc(56) and m.clock >= 60 and not m.air and m.clock % 10 == 0 then
        local near
        for _, d in ipairs(W.squad()) do if living(d) then near = d end end
        for _, d in ipairs(player.deployedTroops) do
            if near and d.gsUsCommando and d.faction == "axis" and living(d) and d.targetx == d.x and d.pinned == 0
                and math.abs(d.x - near.x) > 350 then
                if not m.hunted then
                    m.hunted = true
                    anounceStuff("The red berets are coming for you!")
                end
                d.targetx = near.x + randNbr(300) - 150
                d.targety = math.max(40, math.min(680, near.y + randNbr(300) - 150))
            end
        end
    end
end

return G.CONDITIONS
