-- =========================================================
-- germanSide: the doctrine's words and numbers, all nine units (plans/doctrine.md); script_doctrine.lua plays it,
-- script_doctrinePage.lua draws it, tools/campaignTreePreview is the mock-up of it. M.BUILT says what works so far.
-- A step's name is its key in the saves: one that is renamed is forgotten, and its points are free again.
--
-- A step: { name, kind, what it does, icon }. kind: "on" always on, "act" an action (a button in battle).
-- M.TEAM, at the end: the steps that help the whole team in co-op, with the two men on the map. Words: "your men" is this player's, "everybody" is everybody.
-- An action has no clock (owner, 2026-12-26): uses = how often in one mission, all of them back for the next; none given: an order, any time.
-- What it costs goes by where it stands: M.COST (cost: a dearer one). icon: ours (G.icon), a picture of the game's by its global name (":1.4": how
-- much bigger), or @ and a file in sprites/.
-- A unit: line, trait (what it is today, except the Wehrmacht's: G.war.UNITS), and its own roads: four branches (left, up, right, down) of eight steps or
-- more, the seventh and eighth of them one or the other, and four steps between two branches (left/up, up/right, right/down, down/left).
-- =========================================================
germanSide = germanSide or {}
local M = {}
germanSide.DOCTRINE = M

M.BUILT = { generic = true, volks = true, ss = true, fj = true, brand = true, wehr = true, vg = true, luft = true, jager = true, feld = true } -- the 32 everybody has; a unit's own: its id (script_doctrine<Unit>.lua)

-- Points in one war, at most: CAP, BY_DAY more for every day held and BY_RANK for every rank of the commander above the first (13 in all), up to all that
-- can be had on the map (208 points of steps, 188 of them: the last two of a branch are one or the other). Owner, 2026-12-28, on day 107 with 50
-- points: "using the career rank, but also using the days passed ... in a year at most of days, I would have like almost the entire" map. Day 365 as a
-- general: 185. Until then 40, and 1 more for every 10 days, up to 60.
M.CAP, M.BY_DAY, M.BY_RANK = 40, 0.3, 3
M.START = 3       -- of them before the first mission
M.PAY = { 1, 2, 3, 4, 5, 6 } -- a mission won: EASY, NORMAL, HARD, UNFAIR, BRUTAL, MASTERS
M.AGAIN = 5       -- a new war of the same unit starts with 1 more for every 10 days the last one held, at most so many
M.ANSWER, M.LATER = 10, 25 -- one American more in a mission for so many points spent; for so many past the 60th (all 184 would have brought 18 more)
M.COST = { group = { 1, 2, 2, 2 }, branch = { 2, 2, 3, 3, 3, 4, 5, 5 }, bridge = 3 }

-- ---------------------------------------------------------------- the command abilities (script_warSkills.lua): a number, not a clock
-- One that was used waits until the missions have taken its number down to 0: a win takes off M.PAY, a lost mission M.LOST.
M.LOST = 1
M.WAIT = {
    [2] = 3, [7] = 3, [8] = 3, [9] = 3, [10] = 3, [13] = 3, [14] = 3, [16] = 3, [20] = 3, [29] = 3, [34] = 3,          -- 3: help for a moment
    [1] = 6, [4] = 6, [5] = 6, [6] = 6, [11] = 6, [12] = 6, [15] = 6, [17] = 6, [18] = 6, [19] = 6, [21] = 6, [22] = 6, [23] = 6,
    [24] = 6, [25] = 6, [26] = 6, [27] = 6, [28] = 6, [31] = 6,                                                        -- 6: a tank, a gun, a barrage, a few men
    [3] = 9, [30] = 9, [32] = 9, [33] = 9, [35] = 9,                                                                   -- 9: what can decide a mission
}
-- the steps that make a number lower (never under 1); ids: only these
M.LOWER = {
    ["QUICK ORDERS"] = { by = 1 },
    ["OWN PAK"] = { by = 2, ids = { [17] = true } },
    ["MOTOR POOL"] = { by = 2, ids = { [25] = true, [26] = true } },
    ["FULL TANKS"] = { by = 2, ids = { [8] = true, [23] = true, [24] = true } },
}

-- ---------------------------------------------------------------- everybody's: eight groups of four round the middle (at: which way, in degrees)
-- Sixteen until the owner, the same evening: "you could make more generic types of benefits. So you could have like a inner green circle, which is for
-- all the units, and then you also have a red outer circle for the main unit upgrades". The four new ones stand where a unit's branches begin.
M.GENERIC = {
    { at = 0, name = "THE WAR",
        { "LESSONS LEARNED", "on", "A mission you lose brings 1 point too.", "perk_17" },
        { "SQUAD LEADER", "on", "Everybody near your officer hits a third more often.", "spec_officer" },
        { "VOLUNTEERS", "on", "A mission you win on HARD or harder brings 1 point more.", "sitRepIcon" },
        { "ONE MORE TIME", "on", "Each action from the green circle can be used one more time per mission.", "playerSkillIcon11", cost = 3 },
        { "BATTLE HARDENED", "on", "Your men get a quarter more XP.", "gsAkademie", cost = 3 },
        { "HARD LESSON", "on", "After a mission you lose, your men start the next one dug in.", "defensivePostureIcon", cost = 2,
            from = { "LESSONS LEARNED" }, to = { "DIG IN" } } }, -- (the first that joins two topics)
    { at = 90, name = "COVER",
        { "FRESH CLIP", "on", "Your men reload twice as fast.", "spec_gunner" },
        { "BARBED WIRE", "act", "A line of barbed wire where you click. It catches your own men too.", "entanglementIcon", uses = 2 },
        { "STEEL CORES", "on", "-20% chance that cover saves an American from your bullets.", "perk_13" },
        { "KEEP LOW", "on", "+15% chance that cover saves a man of yours.", "perk_11" },
        { "CAMOUFLAGE", "on", "3 times in 10, an American doesn't notice your man standing still in cover.", "tree6:0.9", cost = 3 } },
    { at = 180, name = "SUPPLY",
        { "FIELD POST", "on", "A parcel lies at your start in every mission. What is in it stays with the man who takes it.", "loot_loveLetter:1.2" },
        { "STICK GRENADES", "on", "3 grenades lie in front of your men in every mission, to throw where you want them.", "loot_frag:1.3" },
        { "FIRST AID KIT", "on", "A first aid kit lies in front of your men in every mission. It gets a fallen man back up.", "loot_medKit:1.2" }, -- (changed places with
        -- FULL POCKETS on 2026-12-29, the owner's idea: the parcel leads to the kit. was: the way in it had until then, for who learned it that way)
        { "FULL POCKETS", "on", "One dead American in five leaves something: bandages, rations, grenades.", "perk_7",
            was = { "FIELD POST", "STICK GRENADES" }, cut = { "STICK GRENADES" } }, -- (cut: no road from there any more, that side goes on to ANTI-TANK GRENADE)
        { "FULL CANTEENS", "on", "A man nobody has hit for 5 seconds gets back 2 health a second.", "loot_ration:1.2", cost = 3,
            was = { "FIRST AID KIT" } }, -- (that stood where FULL POCKETS stands now)
        -- (the owner's, 2026-12-29: what FULL POCKETS is on the one side, on the other: a second way to FULL CANTEENS)
        { "ANTI-TANK GRENADE", "on", "2 anti-tank grenades lie in front of your men in every mission. For cars, halftracks and tanks up close.", "loot_atGrenade:1.2", cost = 2,
            from = { "STICK GRENADES" }, to = { "FULL CANTEENS" } } },
    { at = 270, name = "FIRST AID",
        { "TOURNIQUETS", "on", "A man who goes down doesn't bleed for the first minute.", "perk_9" },
        { "GOOD MEDIC", "on", "Your medic heals twice as fast.", "spec_medic" },
        { "SCHNAPPS", "act", "Your men's morale is full again.", "loot_beer:1.2", uses = 2 },
        { "LUCKY CHARM", "on", "Every man has one veterancy save more in every mission.", "perk_3", cost = 4 }, -- (as good as 2 more friends: plans/doctrine.md)
        { "DROP AND ROLL", "on", "A man on fire rolls: every second, a 33% chance that he is out.", "smoke", cost = 3 } },
    { at = 45, name = "GROUND",
        { "GOOD BOOTS", "on", "Your men run 15% faster.", "loot_sock:1.2" },
        { "DIG IN", "act", "The squad digs foxholes where it stands.", "tobrukBuild", uses = 1 },
        { "SMOKE", "act", "A smoke screen in front of the squad.", "smoke", uses = 2 },
        -- (until the evening of 2026-12-26 NIGHT EYES, "see as far at night as by day": 1 of the game's 74 conditions is a night, so 1 mission in 25)
        { "SPREAD OUT", "on", "Splinters from shells and grenades hurt your men half as much.", "gsTransfer" },
        { "NIGHT EYES", "on", "Night and rain no longer shorten how far your men see.", "loot_binos:1.3", cost = 3 } },
    { at = 135, name = "WEAPONS",
        { "SPARE MAGAZINES", "on", "Your men wait half as long between two shots.", "loot_ammo:1.2" },
        -- (the second one: a Volkssturm squad has six already, and the step did nothing for it)
        { "PANZERFAUST", "on", "A Panzerfaust lies in front of your men in every mission.", "loot_panzerFaust:1.4" },
        { "RAPID FIRE", "act", "For 20 seconds your men shoot twice as fast.", "@side_mp40:1.6", uses = 2 },
        -- (CLEAN GUNS, "never jam", until the owner saw it: "makes the SVT just a straight up upgrade to the G43": 18 jams in 1000 shots against
        -- 8. So a gun jams as often as ever; but a new man clears it with 10% a try, and stands there with it for a long time)
        { "GUN DRILL", "on", "+30% chance to clear a jammed gun, with every try.", "@side_stg44:1.9" },
        { "STEADY HANDS", "on", "Panzerfausts and Panzerschrecks land much closer to what they were aimed at.", "loot_panzerFaust:1.4", cost = 3 } },
    { at = 225, name = "MEN",
        { "DRILL", "on", "New men start with some experience.", "gsAkademie" },
        { "GET UP!", "act", "Every pinned man of yours is back on his feet at once.", "gsCommand", uses = 3 },
        { "BANDAGES", "act", "Every man of yours gets 50 health back.", "loot_medPack:1.2", uses = 1 },
        { "GOOD FOOD", "on", "+20 health for every man.", "loot_luftwaffle:1.2" },
        { "IRON NERVES", "on", "Your men are pinned 40% less often.", "gsCommand", cost = 3 } },
    { at = 315, name = "ORDERS",
        { "QUICK ORDERS", "on", "A command ability you used is ready sooner: its number starts 1 lower.", "radarIcon" },
        { "SCOUT REPORT", "on", "The first group of Americans is marked from the start.", "loot_binos:1.3" },
        { "RUNNER", "act", "A runner brings your guns an order: one artillery barrage where you click. No radio needed.", "gsVorwaerts", uses = 1 },
        { "BIG PLANS", "on", "Every mission gets a 4th battle condition, a good one: pick 1 of 2 on the briefing.", "loot_journal:1.2", cost = 3 },
        { "LISTENING POST", "on", "Hidden Americans within 500 px of your men are found and marked.", "radarIcon", cost = 3 } },
}

-- Every topic goes outwards. (For a day, 2026-12-29, six bare crossroads joined two topics each, FIRST AID KIT and GOOD FOOD for one; the owner saw them on the
-- map: "linear, outwards ... without these somewhat strange crossroads".) What may join two topics is a step of its own that belongs to both: HARD LESSON, out of
-- LESSONS LEARNED and on to DIG IN, which was their example.
-- HOW TO ADD A STEP: write it at the end of its topic or branch, and that is all: it hangs on the step before it, or on the ones it names itself:
--   { "TOW ROPE", "act", "What it does.", "icon", cost = 3, uses = 1, from = { "TANK, HERE!", "FIELD WORKSHOP" } }
-- and to = { "DIG IN" } makes it a way to steps that are there already: DIG IN can then be learned from it too, and it stands between the two.
-- Where it stands is found by itself, on a free spot beside those, and nothing else moves. `lovec tools/doctrineMap` then writes its place down
-- (script_doctrinePlaces.lua). A topic can have as many as it likes.

M.UNITS = {}
local function unit(id, u) u.id = id M.UNITS[#M.UNITS + 1] = u end

-- ---------------------------------------------------------------- Wehrmacht
unit("wehr", { line = "A bit of everything, and every role.",
    trait = { "TWO OF A KIND", "Build your squad as you like: two men with the same role don't make the enemy stronger.", "gsTransfer" },
    { "BLITZ",
        { "MORE OF US", "on", "6 more men come along in a Blitz.", "gsGrenadiers" },
        { "KEEP UP", "on", "In a Blitz, the whole company runs a quarter faster.", "gsVorwaerts" },
        { "SMOKE SHELLS", "act", "A wall of smoke where you click, as wide as the field.", "smoke", uses = 1 },
        { "FOLLOW ME!", "act", "For 20 seconds your squad runs a third faster and can't be pinned.", "offensivePostureIcon", uses = 2 },
        { "SECOND WAVE", "on", "In a Blitz, the men who come up behind you come twice as soon.", "gsGrenadiers" },
        { "MOMENTUM", "on", "+2 combat skill for every 5 Americans down, until the mission ends. +10 at most.", "gsVorwaerts" },
        { "BREAKTHROUGH", "on", "A Blitz you win pushes the Americans back twice as far.", "gsVorwaerts" },
        { "EVERY ATTACK", "on", "The company comes along in a Counterattack too: 8 more men.", "gsGrenadiers" } },
    { "THE SQUAD",
        { "OLD SOLDIERS", "on", "Your men learn half as fast again.", "loot_medal:1.2" },
        { "BIG BROTHER", "on", "A new man near a veteran gets +10 combat skill.", "jaeger" },
        { "SECOND TRADE", "on", "If your gunner, medic, officer, scout or signaller falls, the man nearest to him takes his place for this mission.", "gsAkademie" },
        { "MEDIC!", "act", "Your medic gets every fallen man back up, your teammates' too.", "loot_medKit:1.2", uses = 1 }, -- (one man: FIRST AID KIT)
        { "FIELD HOSPITAL", "on", "The first wound of a mission that would kill a man only puts him down. Get him up, or win.", "opel" },
        { "ALL SIX", "on", "As long as all six are standing: +10 combat skill.", "loot_medal:1.2" },
        { "ALL TWELVE", "act", "The man you click forgets his role and can learn another one.", "feldwebel", uses = 2 },
        { "NOBODY LEFT BEHIND", "on", "A wound that would kill only puts a man down. Every man, once in a mission. Get him up, or win.", "gsErsatz" } },
    { "THE RADIO",
        { "CLEAR LINE", "on", "Every try to get a call through works 50% more often.", "antenaIcon" },
        { "FLARE", "act", "Shows everybody the Americans near it for 30 seconds.", "loot_leuchtPistole:1.2", uses = 2 },
        { "KNOWN GROUND", "on", "The shells of your barrages land much closer to where you wanted them.", "leFHStrike" },
        { "SPARE BATTERY", "on", "You can call again a quarter sooner.", "radarIcon" },
        { "EVERYBODY CALLS", "act", "An Fw 190 strafes where you click. No radio needed.", "antenaIcon", uses = 2 },
        { "WALKING FIRE", "act", "A barrage that moves forward in front of your men.", "mortar", uses = 1 },
        { "WHOLE REGIMENT", "on", "The first barrage of each mission is twice as big.", "leFH18" },
        { "TWO AT ONCE", "on", "Every call works twice before you have to wait for it.", "radarIcon" } },
    { "WITH THE TANKS",
        { "GOOD ENGINES", "on", "Your tanks take a third less damage.", "panzer4" },
        { "SIDE BY SIDE", "on", "Everybody beside a tank of yours takes a fifth less damage.", "stug" },
        { "TANK, HERE!", "act", "Your nearest tank drives to the spot you click and stays there for a minute.", "panther" },
        { "TANK RIDERS", "on", "Where you have a tank from the start, 4 men ride in with it.", "sdkfz251" },
        { "FIELD WORKSHOP", "on", "Your tank slowly repairs itself while it stands still.", "loot_toolBox:1.3" },
        { "GOOD LOADERS", "on", "Your tanks fire half as often again.", "panzer4" }, -- (was SAME TARGET, "they fire at what your squad fires at")
        { "TWO TANKS", "on", "Where you have a tank from the start, a StuG more comes with it.", "stug" },
        { "COMMAND TANK", "on", "Your men beside a tank get +10 combat skill.", "panther" } },
    { "BAPTISM OF FIRE", "on", "Whoever lives through a Blitz you win gets a promotion.", "loot_medal:1.2" },
    { "SCOUT AND GUNS", "on", "With your scout standing, your barrages are twice as big.", "loot_binos:1.3" },
    { "TANK RADIO", "on", "Beside a tank, your calls get through at the first try.", "antenaIcon" },
    { "IRON FIST", "on", "The first hit on each of your tanks does nothing.", "panther" },
})

-- ---------------------------------------------------------------- Volkssturm
unit("volks", { line = "The town is all they have.",
    trait = { "THE NEIGHBOURS", "4 of your dead are replaced in every battle, and everybody brings a Panzerfaust. Half the health of a soldier.", "gsVolkssturm" },
    { "TANK HUNT",
        { "FULL CELLARS", "on", "In a Tank Hunt, twice as many Panzerfausts wait in the houses.", "faustDrop" },
        { "SOMEBODY SAW THEM", "on", "Everybody sees every tank from far away. In a Tank Hunt you are told 15 seconds before they come.", "loot_binos:1.3" },
        { "BACK DOOR", "on", "Half the time, an American doesn't notice your man in a house.", "build_bigHouse" },
        { "WAIT FOR IT", "act", "An ambush: nobody fires and nobody notices them, until an American is right beside them, you press it again or fire a Panzerfaust. That Panzerfaust hits.", "gsCommand", uses = 3 },
        { "NAILS", "act", "Nails where you click: the next vehicle there stops for 20 seconds.", "tankTrapIcon", uses = 1 },
        { "FROM THE CELLAR", "on", "From close by, a Panzerfaust does twice the damage to a tank.", "loot_panzerFaust:1.4" },
        { "BLOCKED STREET", "on", "A burnt tank is good cover for your men, and the next one stops behind it.", "loot_molotov:1.2" },
        { "TANK PANIC", "on", "When a tank burns, the Americans around it are pinned for 15 seconds.", "mockFlag" } },
    { "THE VILLAGE",
        { "MORE NEIGHBOURS", "on", "6 of your dead are replaced, not 4.", "gsErsatz" },
        { "SHORT WAY", "on", "They come in beside your squad, not at the start.", "gsVorwaerts" },
        { "OLD SOLDIERS", "on", "Every third new man fought in 1918: +15 combat skill.", "loot_medal:1.2" },
        { "CHURCH BELLS", "act", "4 more Volkssturm come and fight beside you all.", "gsVolkssturm", uses = 1 },
        { "HUNTING RIFLES", "on", "New men bring a good gun twice as often.", "@side_scopedG43:1.4" },
        { "FOR HIM", "on", "When one of them falls, the men near him get +10 combat skill for 30 seconds.", "gsErsatz" },
        { "THE WHOLE TOWN", "on", "4 more Volkssturm fight beside you in every mission.", "gsVolkssturm" },
        { "NO END OF THEM", "on", "10 of your dead are replaced, not 6.", "gsErsatz" } },
    { "THE TENT",
        { "GOOD LINE", "on", "Calls from your tent get through at the first try.", "antenaIcon" },
        { "SOUP", "on", "Everybody close to your tent gets back 1 health a second.", "loot_medKit:1.2" },
        { "MOVING HOUSE", "act", "The tent moves to where you click.", "tentIcon", uses = 1 }, -- (was the last step; CLOSER, "the tent stands nearer", went for it)
        { "STRETCHER", "act", "Every fallen man of yours is carried to the tent and gets up there.", "loot_medPack:1.2", uses = 1 }, -- (one man: FIRST AID KIT)
        { "OLD TELEPHONE", "on", "You can call again a quarter sooner.", "radarIcon" },
        { "MR. SCHMIDT", "on", "A neighbour makes the calls. You fight with six men, not five.", "gsCommand" },
        { "GUNS OF 1918", "on", "An old field gun and its crew stand beside your tent in every mission.", "leFH18" }, -- (one barrage a mission is RUNNER, for 2 points)
        { "SECOND TELEPHONE", "on", "Every call works twice before you have to wait for it.", "tentIcon" } },
    { "BARRICADES",
        { "KITCHEN TABLES", "act", "A barricade where you click.", "barricadeIcon", uses = 2 },
        { "HOME GROUND", "on", "+10 combat skill in a house or behind a barricade.", "build_tinyHouse" },
        { "CELLARS", "on", "In a house, no shell or grenade from outside hurts your men.", "build_workshop" },
        { "MINES", "act", "3 mines where you click.", "atMineIcon", uses = 1 },
        { "THICK WALLS", "on", "+20% chance that a house saves a man of yours.", "build_bigHouse" },
        { "EVERY WINDOW", "on", "In a house they wait half as long between two shots.", "build_cityBlock" },
        { "FORTRESS TOWN", "on", "Where you hold a place, a bunker and 4 barricades already stand.", "woodBunkerIcon" },
        { "MOLOTOVS", "on", "One for each man lies in front of them in every mission.", "loot_molotov:1.2" } },
    { "TWO EACH", "on", "Every man of yours brings one Panzerfaust more: 2, and 3 for a Tank Hunt.", "loot_panzerFaust:1.4" },
    { "SOMEBODY'S AUNT", "on", "Men who come in new have 75 health, not 50.", "loot_medPack:1.2" },
    { "GARDEN WALLS", "on", "Sandbags stand in front of your tent and behind it.", "defensivePositionIcon" },
    { "TRAP", "on", "A tank at one of your barricades stops for 20 seconds.", "tankTrapIcon" },
})

-- ---------------------------------------------------------------- Volksgrenadier
unit("vg", { line = "Green men with new rifles.",
    trait = { "NEW RIFLES", "4 in 10 bring a better gun, often an StG 44. They are poorer shots.", "@side_stg44:1.9" },
    { "BLITZ",
        { "SECOND COMPANY", "on", "In a Blitz, twice as many men come up behind you.", "gsGrenadiers" },
        { "RIFLES FOR ALL", "on", "In a Blitz, the whole company has assault rifles and shoots better.", "@side_stg44:1.9" },
        { "RUN AND FIRE", "act", "For 15 seconds they run half as fast again, can't be pinned, and shoot at once where they stop.", "gsVorwaerts", uses = 2 }, -- (nobody in the game shoots while he runs)
        { "ANOTHER STUG", "on", "In a Blitz, a second StuG drives with you.", "stug" },
        { "HURRAH!", "act", "Every German on the field runs forward for 15 seconds, and nobody is pinned.", "gsCommand", uses = 1 },
        { "TOO MANY OF THEM", "on", "Where 10 of you are together, your men take a quarter less damage.", "gsGrenadiers" },
        { "STAY TOGETHER", "on", "Win a Blitz, and 6 of those men come along to the next mission.", "gsVorwaerts" },
        { "MORE ARE COMING", "on", "For every 10 Americans down in a Blitz, 2 more men come up.", "gsGrenadiers" } },
    { "NEW GUNS",
        { "FRESH CRATES", "on", "7 in 10 new men bring a better gun, not 4.", "supplyIcon" },
        { "LONG BURSTS", "on", "They fire half as many shots again in a burst.", "loot_tracer:1.2" },
        { "UP CLOSE", "on", "+10 combat skill against anybody nearer than 300 px.", "@side_mp40:1.6" },
        { "HEADS DOWN!", "act", "For 10 seconds, every American in front of them is pinned.", "defensivePostureIcon", uses = 2 },
        { "GUNS FOR EVERYONE", "on", "3 good guns lie at your start in every mission. Anybody can take one.", "gsSupply" },
        { "STORM GROUP", "on", "Men with an assault rifle or a submachine gun take a third less damage while they run.", "@side_stg44:1.9" },
        { "ONE FOR EACH", "on", "All your men but the gunner and the sniper have an StG 44, and +10 combat skill with it.", "@side_stg44:1.9" },
        { "NIGHT SIGHTS", "on", "2 men have an StG 44 with a night sight: nobody can hide from them, and they see half as far again.", "@side_irstg44:1.6" } }, -- (only in the dark: 1 mission in 25)
    { "NEW MEN",
        { "OLD HANDS", "on", "A new man starts with a quarter of the squad's experience.", "gsAkademie" },
        { "PICK ONE", "on", "You get the best of three: every new man has +10 combat skill.", "gsTransfer" },
        { "QUICK LEARNERS", "on", "Their first promotions come twice as fast.", "loot_medal:1.2" },
        { "FILL THE GAP", "act", "A new man takes a dead man's place at once, beside the squad.", "gsErsatz", uses = 1 },
        { "NOT ALONE", "on", "+10 combat skill for a man with 2 others near him.", "gsTransfer" },
        { "NUMBERS", "on", "3 more Volksgrenadiers fight beside you all in every mission but a Blitz.", "gsGrenadiers" },
        { "THE NEXT ONE", "on", "The first 2 men you lose in a mission are replaced at once, beside the squad.", "gsErsatz" },
        { "FRONT SCHOOL", "on", "A new man starts with half of the squad's experience.", "gsAkademie" } },
    { "DIVISION GUNS",
        { "OWN PAK", "on", "The number of your Pak 38 is 2 lower.", "pak38" },
        { "GUN CREWS", "on", "Your guns take half the damage.", "defensivePositionIcon" },
        { "SANDBAGS", "act", "A sandbag wall where you click.", "defensivePositionIcon", uses = 2 },
        { "GUN, THERE!", "act", "Every gun and tank of yours and your teammates' fires 3 shells at the spot you click.", "leFH18", uses = 3 },
        { "LONG WAR", "on", "Guns and vehicles you call stay 1 minute longer.", "loot_toolBox:1.3" },
        { "UP FRONT", "on", "A gun you call comes to your squad, not to the start.", "pak38" },
        { "PAK FRONT", "on", "A Pak 38 and its crew stand at your start in every mission.", "pak38" },
        { "MORE ROCKETS", "on", "Your Nebelwerfers fire half as many rockets again.", "nebelwerfer" } },
    { "FIRE AND MOVE", "on", "4 more men ride into a Blitz on your StuGs.", "stug" },
    { "HAND ME THAT", "on", "A new man picks up the gun of the man before him.", "@side_mp40:1.6" },
    { "GUN CLASS", "on", "A gun whose crew is dead has a new one after 30 seconds.", "pak38" },
    { "SMOKE LINE", "on", "In a Blitz, your guns lay smoke in front of the company again and again.", "smoke" },
})

-- ---------------------------------------------------------------- Jäger
unit("jager", { line = "See first, shoot first, be gone.",
    trait = { "SHARP EYES", "They see twice as far as anybody and run faster. No radio of their own.", "loot_binos:1.3" },
    { "AMBUSH",
        { "GOOD SPOT", "on", "Nobody sees your men until their first shot of a mission.", "tree6:0.9" },
        { "MINED ROAD", "on", "In an Ambush, a mine lies on the road. The first lorry burns on it.", "atMineIcon" },
        { "NOT YET", "act", "Nobody fires until you press it again. For 5 seconds they then hit twice as often.", "gsCommand", uses = 2 },
        { "TRAFFIC JAM", "on", "When the first lorry of an Ambush burns, the others stop for 15 seconds.", "opel" },
        { "FELLED TREE", "act", "A tree across the road where you click. Vehicles stop at it for 15 seconds, and it is cover.", "tree6:0.9", uses = 1 },
        { "CROSSFIRE", "on", "An American shot at from two sides takes a quarter more damage.", "gsTransfer" },
        { "RICH PICKINGS", "on", "Every American vehicle you stop leaves a gun, bandages or a Panzerfaust.", "gsSupply" },
        { "NOT ONE THROUGH", "on", "Stop every lorry of an Ambush, and the front moves back twice as far.", "gsVorwaerts" } },
    { "SHARPSHOOTERS",
        { "FIELD GLASSES", "on", "Whoever they see stays marked 10 seconds longer, for everybody.", "loot_binos:1.3" },
        { "GOOD NOSE", "on", "They find every mine within 400 px, and nobody can hide from them there.", "playerSkillIcon13" },
        { "FIRST SHOT", "on", "+15 combat skill for a man as long as nobody has seen him.", "jaeger" },
        { "THAT ONE", "act", "For 15 seconds all your men shoot at the American you click.", "playerSkillIcon13", uses = 3 },
        { "BADGES FIRST", "on", "They pick out officers, medics, gunners and snipers by themselves.", "loot_medal:1.2" },
        { "LONG SHOT", "on", "Your sniper hits just as well from twice as far.", "@side_scopedG43:1.4" },
        { "ONE BULLET", "on", "Your sniper's first 3 bullets in a mission can't miss.", "@side_scopedG43:1.4" },
        { "HEADLESS", "on", "When an officer, medic, gunner or sniper of theirs falls, the men near him are pinned for 15 seconds.", "mockFlag" } },
    { "ON THE MOVE",
        { "LIGHT PACKS", "on", "They run another 15% faster.", "gsVorwaerts" },
        { "SHOOT AND RUN", "on", "Americans hit a running Jäger a third less often.", "gsTransfer" },
        { "SPRINT", "act", "For 10 seconds they run twice as fast.", "gsVorwaerts", uses = 3 },
        { "DISAPPEAR", "act", "For 20 seconds they hold their fire and nobody sees them at all. Press again, and they shoot.", "smoke", uses = 1 },
        { "PATHFINDERS", "on", "Every German near a Jäger runs a quarter faster.", "loot_sock:1.2" },
        { "OWN PATHS", "act", "In the first 30 seconds: they go round the first group of Americans and come out behind it.", "playerSkillIcon11", uses = 1 },
        { "BEHIND THEM", "on", "In every mission, 3 more Jäger come in behind the Americans.", "playerSkillIcon11" },
        { "NO HURRY", "on", "Asking for other missions costs nothing, as often as you like.", "loot_journal:1.2" } },
    { "FOREST",
        { "BRANCHES", "on", "Trees and hedges are as good as sandbags for them.", "loot_camo:1.3" },
        { "THROUGH THE LEAVES", "on", "From a tree or a hedge they see through all the leaves.", "loot_binos:1.3" },
        { "HEDGE", "act", "A hedge to hide in, where you click.", "tree6:0.9", uses = 2 },
        { "TRIP WIRE", "act", "3 trip wires with a grenade each, in a line where you click.", "loot_bangalore:1.4", uses = 1 },
        { "FOXHOLES", "on", "Whoever stands still for 10 seconds without cover digs himself in. 10 times in a mission.", "tobrukBuild" }, -- (all at once: DIG IN)
        { "NOTHING THERE", "on", "In a tree or a hedge nobody sees them, even when they fire.", "loot_camo:1.3" },
        { "TREE POST", "on", "The first man who waits under a tree climbs it: he sees half as far again and hits from twice as far.", "tree6:0.9" },
        { "THE WOODS SHOOT", "on", "Whoever is hit from a tree or a hedge is pinned for 5 seconds.", "defensivePostureIcon" } },
    { "WAITING GAME", "on", "The first shot of a man who hasn't fired for 20 seconds always hits.", "jaeger" },
    { "NEVER THERE AGAIN", "on", "A sniper who moves after his shot isn't seen until the next one.", "@side_scopedG43:1.4" },
    { "DEER PATHS", "on", "Water, mud and slopes don't slow them down.", "loot_sock:1.2" },
    { "SNARES", "on", "Whoever comes near a mine, a trip wire or a hedge of yours is stuck there for 8 seconds, once.", "atMineIcon" }, -- (the Americans never look out for mines anyway)
})

-- ---------------------------------------------------------------- Feldgendarmerie
unit("feld", { line = "Nobody gets past them.",
    trait = { "THICK COATS", "50 more health than a normal man, a submachine gun, and an HQ tent of their own. Poorer shots.", "@side_mp40:1.6" },
    { "ROADBLOCK",
        { "SANDBAGS", "on", "Twice as many sandbags in a Roadblock, and 3 walls in front of the trench in a Rearguard.", "defensivePositionIcon" },
        { "YOU, STAY HERE", "on", "In a Roadblock, twice as many of the beaten men stay and fight.", "gsCommand" },
        { "THIS WAY!", "act", "For 20 seconds every German on the field runs a third faster.", "gsVorwaerts", uses = 2 },
        { "PARKED ACROSS", "on", "In a Roadblock, a halftrack with a machine gun stands on the road.", "sdkfz251" },
        { "WARM COATS", "on", "In a Roadblock, the men who come back can take twice as much.", "loot_medKit:1.2" },
        { "CHECKPOINT", "on", "Americans near sandbags, barricades or wire are a third slower.", "barricadeIcon" },
        { "EVERY LAST MAN", "on", "A Roadblock goes on for a minute after the 15th man. Each one saved then wins back more ground.", "gsVorwaerts" },
        { "NEW COMPANY", "on", "3 of the men you save in a Roadblock come along to the next mission.", "gsGrenadiers" } },
    { "PRISONERS",
        { "HANDS UP!", "on", "An American who is wounded or pinned gives himself up when one of them is close.", "mockFlag" },
        { "QUESTIONS", "on", "A prisoner shows everybody all Americans for 20 seconds.", "radarIcon" },
        { "SURRENDER!", "act", "Every wounded or pinned American within 400 px of them gives himself up.", "mockFlag", uses = 1 },
        { "WHITE FLAG", "on", "When one gives himself up, the Americans near him are pinned for 5 seconds.", "loot_medal:1.2" }, -- (was HIS OFFICER: their officers are one in a hundred)
        { "HE TALKED", "on", "For each prisoner, 1 American fewer in the next mission. 3 at most.", "playerSkillIcon13" },
        { "GOOD WORK", "on", "A prisoner is worth as much experience as two dead men.", "gsAkademie" },
        { "EXCHANGE", "on", "Every 5 prisoners bring back one man you lost, as he was.", "gsTransfer" },
        { "NEW FRIENDS", "on", "Take 5 prisoners in a mission, and 3 of them fight on your side in the next.", "gsVolkssturm" } },
    { "THE ROAD",
        { "OWN CAR", "on", "A Kübelwagen with a machine gun drives beside you in every mission.", "kubel" },
        { "FULL TANK", "on", "Vehicles you call stay 1 minute longer.", "loot_toolBox:1.3" },
        { "HALT!", "act", "The American vehicle you click stops for 20 seconds.", "tankTrapIcon", uses = 1 },
        { "MOTOR POOL", "on", "The numbers of your halftracks are 2 lower.", "gsDrilling" },
        { "STRAGGLERS", "on", "2 more men fight beside you in every mission.", "gsGrenadiers" },
        { "BIGGER CAR", "on", "It is an armoured car with a 20 mm gun now.", "sdkfz222" }, -- (was GUN ON TOP: the Kübelwagen has its machine gun from the start)
        { "HELD", "on", "A lost mission costs only half the ground.", "barricadeIcon" },
        { "THE HALFTRACK", "on", "A halftrack with a machine gun and 4 men come along in every mission.", "sdkfz251" } },
    { "BIG MEN",
        { "BIGGER MEN", "on", "+20 health for every man.", "loot_medKit:1.2" },
        { "ROOM TO ROOM", "on", "+10 combat skill against anybody nearer than 300 px.", "@side_mp40:1.6" },
        { "BEHIND ME!", "act", "For 15 seconds they take half the damage, and the Americans see nobody else near them.", "defensivePostureIcon", uses = 2 },
        { "BREASTPLATE", "on", "The first 3 bullets that hit a man in a mission do nothing.", "defensivePositionIcon" }, -- (one bullet: LUCKY CHARM)
        { "ON YOUR FEET", "on", "Whoever is pinned near them is up again after 2 seconds.", "gsVorwaerts" },
        { "SHOULDER TO SHOULDER", "act", "For 20 seconds they stand still and take a third of the damage.", "gsTransfer", uses = 1 },
        { "STILL STANDING", "on", "The first 3 men who go down in a mission are up again after 10 seconds.", "gsErsatz" }, -- (one man: LUCKY CHARM)
        { "FROM THE FRONT", "on", "While they run they can't be pinned, and every American they come close to is.", "offensivePostureIcon" } }, -- (the first half alone: plans/doctrine.md)
    { "WARNING SHOT", "act", "The 5 Americans nearest to them lie down for 10 seconds.", "mockFlag", uses = 1 },
    { "PRISONER TRUCK", "on", "With your car or halftrack near, a prisoner counts as 2.", "opel" },
    { "RUNNING BOARDS", "on", "Near your car or halftrack they run half as fast again.", "kubel" },
    { "WALL OF COATS", "on", "Whoever stands behind one of them takes a quarter less damage.", "defensivePostureIcon" },
})

-- ---------------------------------------------------------------- Fallschirmjäger
unit("fj", { line = "Being cut off is normal.",
    trait = { "GOOD GUNS", "Every man comes with an MP 40, a G43, an StG 44 or an FG 42. No radio of their own.", "@side_fg42:1.3" },
    { "BUNKER LINE",
        { "AIR PHOTOS", "on", "In a Bunker Line, everybody sees the gap in the mines and the men in the bunkers from the start.", "storch" },
        { "OVER THE WIRE", "on", "Barbed wire doesn't slow them down or hold them.", "wireIcon" },
        { "CHARGES", "act", "The man beside a bunker or a tank blows it up, 3 seconds later.", "loot_bangalore:1.4", uses = 1 },
        { "TWO GROUPS", "act", "For 15 seconds the three in front can't be pinned and run a third faster, and the others shoot twice as fast.", "gsTransfer", uses = 3 },
        { "GRENADE RAIN", "act", "Every man of yours who is near enough throws a grenade at the spot you click.", "loot_contactFrag:1.2", uses = 1 },
        { "TRENCH SWEEP", "on", "+15 combat skill in a trench, a foxhole or a bunker.", "loot_shovel:1.3" },
        { "JUMP BEHIND IT", "act", "In the first 30 seconds of a Bunker Line: the squad jumps and lands behind the bunkers.", "gsChute", uses = 1 },
        { "LIKE EBEN-EMAEL", "on", "In a Bunker Line, one of the two bunkers is blown up before it begins.", "pillBoxIcon" } },
    { "PARADROP",
        { "CLOSE TOGETHER", "on", "In a Paradrop, the other paratroopers land near you.", "dropZoneIcon" },
        { "HIDDEN ZONE", "on", "In a Paradrop, smoke covers the landing zone while you land.", "smoke" },
        { "WEAPONS CRATE", "on", "Three good guns come down beside you at the start of every mission. Anybody can take one.", "gsSupply" },
        { "SECOND PLANE", "act", "3 more paratroopers land on the spot you click.", "gsChute", uses = 1 }, -- (4 friends are the strongest thing there is: plans/doctrine.md)
        { "WHISTLE", "act", "Every other German on the field runs to you.", "gsCommand" },
        { "NIGHT JUMP", "on", "In a Paradrop, the Americans need a minute to wake up.", "stuka" },
        { "JUMP ANYWHERE", "act", "In the first 30 seconds of any mission: the squad jumps and lands where you click.", "dropZoneIcon", uses = 1 },
        { "WHOLE BATTALION", "on", "8 more paratroopers in a Paradrop, 2 more in every other mission.", "gsChute" } },
    { "CUT OFF",
        { "FEW AND ANGRY", "on", "+5 combat skill for every man of yours who is down.", "build_fortRuined" },
        { "LUCKY FIND", "on", "There is an HQ tent on every field, to call support from.", "tentIcon" },
        { "PLAY DEAD", "on", "A man of yours who is down can't be hurt any more. He only bleeds.", "loot_medPack:1.2" }, -- (the game never aims at one, but blasts killed him)
        { "LAST MAGAZINE", "on", "With 4 men or fewer standing, they shoot twice as fast and hit a third more often.", "loot_ammo:1.2" }, -- (an action for 20 s: RAPID FIRE, for less)
        { "ALL AROUND", "act", "For 30 seconds everybody near the squad takes a third less damage.", "defensivePositionIcon", uses = 1 },
        { "IRON RATIONS", "on", "After every 30 seconds without a fight, every man gets 10 health back.", "loot_ration:1.2" },
        { "GREEN DEVILS", "on", "A wound that would kill a man only puts him down, and 20 seconds later he is up again. Every man, once in a mission.", "loot_medal:1.2" }, -- (one save: LUCKY CHARM)
        { "WAY OUT", "on", "With 4 men or fewer standing, they can't be pinned and take half the damage.", "gsVorwaerts" } },
    { "MACHINE GUNS",
        { "TRIPOD", "on", "The longer your gunner stays in one place, the better he hits: up to +15 combat skill.", "@side_mg42:1.2" },
        { "BELT CARRIER", "on", "With a man beside him, your gunner waits a third as long between two bursts.", "loot_ammo:1.2" },
        { "COVERING FIRE", "act", "For 15 seconds your gunner pins every American in front of him.", "@side_mg42:1.2", uses = 2 },
        { "QUICK SET-UP", "on", "He sets his gun up by himself, wherever he stops.", "@side_mg42:1.2" },
        { "HIGH GROUND", "on", "In a house, a ruin or a bunker, your gunner sees half as far again.", "build_ruins1" },
        { "LONG BELTS", "on", "He fires twice as many shots in a burst.", "loot_tracer:1.2" },
        { "GUN NEST", "on", "A gunner who stays in one place can't be pinned, takes half the damage and shoots twice as fast.", "defensivePositionIcon" },
        { "FG 42 FOR ALL", "on", "Every man but the gunner has an FG 42, and +10 combat skill with it.", "@side_fg42:1.3" } },
    { "GLIDER", "act", "Bandages, grenades and a first aid kit come down beside you.", "gsSupply", uses = 1 },
    { "OLD PARACHUTES", "on", "Bandages of white silk: a man who is hurt slowly gets back to half of his health.", "gsChute" }, -- (healed faster: GOOD MEDIC)
    { "NOBODY GETS IN", "on", "With your gunner in an HQ tent, every American who comes near is pinned for 10 seconds, once.", "tentIcon" },
    { "GUN IN THE TRENCH", "on", "In a trench, a foxhole or a bunker, your gunner shoots twice as fast and can't be pinned.", "woodBunkerIcon" },
})

-- ---------------------------------------------------------------- Luftwaffe
unit("luft", { line = "Airmen on foot, with friends above.",
    trait = { "HOLD FAST", "15 more health than a normal man, and they stand their ground. Poorer shots.", "defensivePostureIcon" },
    { "DOWNED PILOT",
        { "RED FLARE", "on", "You always see the Americans who are near the pilot.", "loot_leuchtPistole:1.2" },
        { "HE HOLDS OUT", "on", "The Americans need twice as long to take him.", "build_ruins1" },
        { "HE CAN SHOOT", "on", "The pilot has an FG 42 and hits what he aims at.", "@side_fg42:1.3" },
        { "TOP COVER", "act", "An Fw 190 attacks the Americans nearest to your team.", "fw190", uses = 1 },
        { "CARRY HIM", "act", "For 30 seconds the pilot runs much faster, and nobody sees or hurts him.", "gsVorwaerts", uses = 1 },
        { "SEARCH PARTY", "on", "4 more airmen come along to look for a pilot, 1 more in every other mission.", "gsGrenadiers" },
        { "HE OWES YOU", "on", "Bring him home, and in each of the next 3 missions he strafes the first Americans you meet.", "stuka" },
        { "OUR PILOT", "on", "Bring him home, and your radio man's Fw 190 is ready twice as soon for the rest of the war.", "fw190" } },
    { "FRIENDS UP THERE",
        { "OLD COMRADES", "on", "Your radio man's calls for a plane get through at the first try.", "storch" },
        { "MARKER", "act", "Smoke where you click: a Stuka bombs it, and for 2 minutes everybody's bombs fall there.", "smoke", uses = 1 },
        { "SECOND PASS", "on", "Every Fw 190 of your team's comes round twice.", "fw190" },
        { "FULL TANKS", "on", "The numbers of your Stuka, Storch and Me 262 are 2 lower.", "stuka" },
        { "CLEAR SKY", "on", "No American planes in your team's missions.", "me262" },
        { "SIRENS", "on", "A Stuka pins every American under it for 10 seconds.", "stuka" },
        { "JET PILOTS", "on", "Every third plane your radio man calls brings an Me 262 along.", "me262" },
        { "ALWAYS ABOVE", "on", "A plane stays over you: every 45 seconds you see every American for a moment.", "storch" } },
    { "FLAK",
        { "OWN FLAK", "on", "A Flak 38 and its crew stand at your start in every mission.", "flak38" },
        { "SANDBAG RING", "on", "Your Flak guns take half the damage.", "defensivePositionIcon" },
        { "BARRELS DOWN", "act", "For 15 seconds your Flak pins and hits everybody it can reach.", "zb60", uses = 2 },
        { "FLAK UMBRELLA", "on", "Your Flak shoots at every American plane and drives most of them off.", "flakPanzer" },
        { "SPARE BARRELS", "on", "Your Flak fires half as often again.", "loot_toolBox:1.3" },
        { "GUN CREW", "on", "A gun whose crew is dead has a new one after 30 seconds.", "flak38" },
        { "THE 88", "on", "An 88 stands at your start, not a Flak 38.", "@pak88:1.2" },
        { "TWO GUNS", "on", "2 Flak guns stand at your start, not 1.", "zb60" } },
    { "STAND FAST",
        { "STEADY MEN", "on", "+10 combat skill for everybody near an airman who stands still.", "defensivePostureIcon" },
        { "HELMETS ON", "on", "Shells and grenades neither pin nor daze them.", "loot_shovel:1.3" }, -- (half the damage: SPREAD OUT)
        { "LIE LOW", "act", "For 15 seconds they don't shoot, take half the damage and are hard to see. Press again, and they shoot.", "tobrukBuild", uses = 3 },
        { "PATCHED UP", "on", "The first wound of a mission that would kill a man only puts him down, and 10 seconds later he is up again.", "loot_medPack:1.2" },
        { "GROUND CREW", "act", "A gun or vehicle next to them is as good as new, with a new crew.", "loot_toolBox:1.3", uses = 1 },
        { "TRENCH LIFE", "on", "+10 combat skill in any cover: a trench, sandbags, a house.", "trenchIcon" },
        { "RELIEVED EARLY", "on", "A Rearguard has a quarter fewer Americans.", "gsVorwaerts" },
        { "NOT AN INCH", "on", "A man who hasn't moved for 20 seconds takes a third less damage.", "defensivePositionIcon" } },
    { "FLIGHT SCHOOL", "on", "Bring a pilot home, and your radio man can call a quarter sooner for the rest of the war.", "gsAkademie" },
    { "EARLY WARNING", "on", "Americans who come later are marked for 30 seconds, and you hear where they are.", "radarIcon" },
    { "GUN PIT", "on", "Two sandbag walls stand in front of each Flak gun at your start.", "trenchIcon" },
    { "WAITING FOR HIM", "on", "Your men beside the pilot take a fifth less damage.", "defensivePostureIcon" },
})

-- ---------------------------------------------------------------- Brandenburger
unit("brand", { line = "They were never there.",
    trait = { "ENDLESS GRENADES", "Their grenades never run out, and they are the best shots of all. But no radio.", "loot_contactFrag:1.2" },
    { "BUNKER LINE",
        { "STOLEN MAP", "on", "White tape shows the gap in the mines of a Bunker Line.", "loot_journal:1.2" },
        { "WIRE CUTTERS", "on", "They cut the wire they come to. The hole is there for everybody.", "wireIcon" },
        { "NIGHT WORK", "on", "In a Bunker Line, the three men of the outpost are gone before you come.", "gsCommand" },
        { "ONE GUARD LESS", "act", "The American you click is gone, and nobody hears it.", "loot_dagger:1.3", uses = 1 },
        { "CHARGES", "act", "The man beside a bunker or a tank blows it up, 3 seconds later.", "loot_bangalore:1.4", uses = 1 },
        { "THROUGH THE SLIT", "on", "Their grenades go into bunkers, houses and tents, not against them.", "loot_contactFrag:1.2" },
        { "INSIDE JOB", "on", "In a Bunker Line, one of the two bunkers is already yours: 2 men and an MG 42.", "pillBoxIcon" },
        { "THEIR UNIFORMS", "act", "In a Bunker Line: they hold their fire, and nobody knows them until they are 100 px away. Press again, and they shoot.", "loot_camo:1.3", uses = 1 } },
    { "COMMAND POST",
        { "CHANGE OF GUARD", "on", "In a Command Post, 3 fewer men guard the tent.", "tentIcon" },
        { "QUICK HANDS", "on", "In a Command Post, 5 seconds in the tent are enough, and only Americans close to it can stop you.", "gsVorwaerts" },
        { "FALSE ORDERS", "act", "With a man in an American HQ: a B-17 empties its bombs where you click.", "leFHStrike", uses = 1 }, -- (their guns and fighters: script_hqCalls.lua)
        { "CUT CABLE", "on", "As long as one of you is in an American HQ, no more Americans come.", "wireIcon" },
        { "THEIR PLANS", "on", "Take an American HQ, and the next mission has 3 Americans fewer.", "loot_actionableIntel:1.2" },
        { "GOOD ENGLISH", "on", "Calls from an American HQ get through at the first try.", "antenaIcon" },
        { "WRONG ROAD", "on", "Take an American HQ, and you lose no ground in this mission and the next, even if you lose them.", "gsTransfer" },
        { "ALL CLEAR", "on", "Take an American HQ, and the Americans who come later don't shoot first.", "mockFlag" } },
    { "UNSEEN", -- (yours shoot at whoever they see, so everything about hiding begins with holding their fire)
        { "SOFT BOOTS", "act", "They hold their fire, and nobody sees them from further than 400 px. Press again, and they shoot.", "loot_sock:1.2" },
        { "SILENT SHOT", "on", "When they open fire from hiding, nobody sees them for the first 5 seconds.", "@side_mp40:1.6" },
        { "WHAT WAS THAT?", "act", "Up to 5 Americans near the spot you click go there and look.", "gsCommand", uses = 3 },
        { "KNIVES", "on", "They win every fight hand to hand. Whoever comes close while they hide is dead, and nobody hears it.", "loot_dagger:1.3" },
        { "IN THE BACK", "on", "Half as much damage again to a man who looks the other way.", "loot_dagger:1.3" },
        { "DISAPPEAR", "act", "For 20 seconds they hold their fire and nobody sees them at all. Press again, and they shoot.", "smoke", uses = 2 },
        { "GONE AGAIN", "on", "10 seconds after his last shot, nobody sees a man of yours from further than 400 px.", "loot_camo:1.3" },
        { "NOBODY SAW US", "on", "Win without losing a man, and it counts for twice the ground.", "loot_medal:1.2" } }, -- (a point: worth less than the 5 it costs)
    { "GRENADES",
        { "LONG ARM", "on", "They throw a third further.", "loot_contactFrag:1.2" },
        { "SHORT FUSE", "on", "They throw their grenades twice as often.", "loot_contactFrag:1.2" }, -- (nobody in the game runs from one)
        { "SMOKE TOO", "act", "Smoke where you click, for everybody.", "smoke", uses = 3 },
        { "ALL AT ONCE", "act", "Every man of yours who is near enough throws at the spot you click.", "airburst", uses = 2 },
        { "BUNDLES", "on", "They throw a bundle of grenades at every car and halftrack that comes near. It is a wreck.", "loot_atGrenade:1.2" },
        { "BOOBY TRAPS", "on", "A grenade lies under every dead American, for the next one who comes by.", "loot_bangalore:1.4" },
        { "THUNDER", "on", "Whoever is near a grenade of theirs stays pinned for 10 seconds.", "airburst" },
        { "TANK KILLERS", "on", "They throw a bundle of grenades at every tank that comes near. It is a wreck.", "loot_atGrenade:1.2" } },
    { "BACK DOOR", "on", "Nobody guards the American HQ, except in a Command Post.", "tentIcon" },
    { "THEIR PASSWORD", "on", "After your first shot of a mission, no American shoots back for 15 seconds.", "loot_actionableIntel:1.2" },
    { "QUIET THROW", "on", "They go on throwing grenades while they hide, and nobody sees where from.", "loot_contactFrag:1.2" },
    { "DOOR OPENER", "on", "The first grenade into a bunker kills everybody inside.", "woodBunkerIcon" },
})

-- ---------------------------------------------------------------- SS
unit("ss", { line = "Sent where it is worst.",
    trait = { "HARD TO KILL", "45 more health than a normal man, and good shots. But no radio.", "defensivePositionIcon" },
    { "BUNKER LINE",
        { "PATROL REPORT", "on", "White tape shows the gap in the mines of a Bunker Line.", "atMineIcon" },
        { "COVER ME", "act", "The Americans in the bunker or house you click keep their heads down for 10 seconds.", "@side_mg42:1.2", uses = 3 },
        { "FLAMETHROWER", "act", "The man in front has a flamethrower for 60 seconds. He has to get close.", "flamerIcon", uses = 1 },
        { "THROUGH THE GAP", "act", "For 20 seconds they run a third faster, and no mine goes off under them.", "gsVorwaerts", uses = 1 },
        { "BUNKER CRACKERS", "act", "The man beside a bunker or a tank blows it up, 3 seconds later.", "loot_bangalore:1.4", uses = 1 },
        { "TRENCH FIGHTERS", "on", "+15 combat skill in a trench, a foxhole or a bunker.", "loot_shovel:1.3" },
        { "FIRST ONE IN", "on", "With the first man in their trench or their HQ, your men shoot twice as fast for 30 seconds and can't be pinned.", "trenchIcon" },
        { "TURNED ROUND", "on", "A bunker you take is yours: 2 men and an MG 42 stay in it.", "pillBoxIcon" } },
    { "COMMAND POST",
        { "MARKED TENT", "on", "The guards of the American HQ are marked from the start, in every mission.", "playerSkillIcon13" },
        { "FULL CRATES", "on", "In every HQ you take lie 2 good guns and bandages, for everybody.", "supplyIcon" },
        { "STORM THE TENT", "act", "For 15 seconds the guards of the American HQ are pinned, wherever you are.", "defensivePostureIcon", uses = 1 },
        { "QUICK HANDS", "on", "In a Command Post, 5 seconds in the tent are enough, and only Americans close to it can stop you.", "gsVorwaerts" },
        { "THEIR TELEPHONE", "on", "Calls from an American HQ get through at the first try.", "antenaIcon" },
        { "ON OUR HEADS", "act", "With a man in the HQ: artillery all round it. The men inside are safe.", "leFHStrike", uses = 1 },
        { "NEW OWNERS", "on", "Take an American HQ, and 4 more men come to hold it.", "tentIcon" },
        { "OPEN LINE", "on", "From an American HQ you can call twice as often.", "radarIcon" } },
    { "HARD MEN",
        { "TOUGH", "on", "+20 health for every man.", "loot_medKit:1.2" },
        { "UP AGAIN", "on", "A pinned man is back on his feet after 3 seconds.", "gsVorwaerts" },
        { "STAY DOWN!", "act", "For 15 seconds, whoever they shoot at is pinned. That helps everybody.", "defensivePostureIcon", uses = 2 },
        { "COUNTERATTACK", "act", "For 20 seconds they can't be pinned and take half the damage.", "offensivePostureIcon", uses = 1 },
        { "GRENADES FIRST", "act", "Every man of yours who is near enough throws a grenade at the spot you click.", "loot_contactFrag:1.2", uses = 1 },
        { "HARD TO STOP", "on", "They take a fifth less damage.", "gsErsatz" },
        { "LAST MAN", "on", "For every man of yours who is down, the others take a fifth less damage.", "loot_medal:1.2" }, -- (only the very last one: too late to help)
        { "SIX AGAIN", "on", "After a mission you win, one dead man is replaced by a veteran.", "gsTransfer" } },
    { "HEAVY WEAPONS",
        { "MG 42", "on", "Your gunner has one, and +10 combat skill with it.", "@side_mg42:1.2" },
        { "PANZERSCHRECK", "on", "One man brings one, with 2 rockets.", "loot_shrek:1.3" },
        { "TANK HUNTERS", "act", "For 30 seconds everybody sees every American vehicle, and no rocket of yours misses.", "playerSkillIcon13", uses = 1 },
        { "STEEL WALL", "on", "Beside a tank of yours, your men take a third less damage.", "panther" },
        { "NEW BELT", "on", "Your gunner fires twice as many shots in a burst.", "loot_ammo:1.2" }, -- (half the wait: SPARE MAGAZINES, for everybody)
        { "HAMMER", "on", "Whoever your gunner shoots at is pinned twice as often.", "@side_mg42:1.2" },
        { "TWO ROCKETS MORE", "on", "The Panzerschreck comes with 4 rockets, and one is enough for any tank.", "loot_shrekAmmo:1.3" },
        { "MG NEST", "on", "Where your gunner stays for 10 seconds, sandbags stand in front of him. Twice in a mission.", "woodBunkerIcon" } },
    { "WIRE TAP", "on", "With a man in an American HQ, everybody sees where all the Americans are.", "radarIcon" },
    { "NOBODY LEAVES", "on", "Men of yours in an American HQ take half the damage.", "gsCommand" }, -- (for 30 s: COUNTERATTACK did the same everywhere)
    { "NUMBER TWO", "on", "With a man beside him, your gunner takes a third less damage.", "loot_ammo:1.2" },
    { "KNOCK KNOCK", "on", "A rocket of yours goes through the wall of a bunker or a house. Whoever is inside is badly hurt.", "loot_shrek:1.3" },
})

-- ---------------------------------------------------------------- co-op: what helps the whole team (the two men on the map)
-- Every step was held against its code for this (owner, 2026-12-29: "We need to check every perk to make sure they get the proper co-op icon"). One is here if
--   it works on teammates' men too, or on guns, tanks and planes, which are everybody's (SQUAD LEADER, SOUP, GOOD ENGINES, SIRENS),
--   everybody sees what it finds (SCOUT REPORT), or can use what it brings: smoke, cover, guns to pick up, more men beside you (NUMBERS),
--   or it holds the Americans up, or takes some away, for everybody (HALT!, HEADS DOWN!, NIGHT WORK).
-- One is not if it is for this player's own men, his calls, his war, or cover dug under his own men; nor if all it does is kill: a barrage, a mine, a grenade.
M.TEAM = {
    everybody = { "SQUAD LEADER", "BARBED WIRE", "FIELD POST", "FULL POCKETS", "FIRST AID KIT", "GOOD MEDIC", "SMOKE", "SCOUT REPORT", "LISTENING POST" }, -- (a medic heals whoever is near)
    wehr = { "TWO OF A KIND", "MORE OF US", "KEEP UP", "SMOKE SHELLS", "SECOND WAVE", "EVERY ATTACK", "MEDIC!", "FLARE",
        "GOOD ENGINES", "SIDE BY SIDE", "TANK RIDERS", "FIELD WORKSHOP", "GOOD LOADERS", "TWO TANKS", "IRON FIST" },
    volks = { "FULL CELLARS", "SOMEBODY SAW THEM", "NAILS", "BLOCKED STREET", "TANK PANIC", "CHURCH BELLS", "THE WHOLE TOWN", "SOUP", "GUNS OF 1918",
        "KITCHEN TABLES", "FORTRESS TOWN", "GARDEN WALLS", "TRAP" },
    vg = { "SECOND COMPANY", "RIFLES FOR ALL", "ANOTHER STUG", "HURRAH!", "STAY TOGETHER", "MORE ARE COMING", "HEADS DOWN!", "GUNS FOR EVERYONE", "NUMBERS",
        "GUN CREWS", "SANDBAGS", "GUN, THERE!", "LONG WAR", "PAK FRONT", "MORE ROCKETS", "FIRE AND MOVE", "GUN CLASS", "SMOKE LINE" },
    jager = { "TRAFFIC JAM", "FELLED TREE", "RICH PICKINGS", "FIELD GLASSES", "GOOD NOSE", "HEADLESS", "PATHFINDERS", "BEHIND THEM", "HEDGE", "SNARES" },
    feld = { "SANDBAGS", "YOU, STAY HERE", "THIS WAY!", "PARKED ACROSS", "WARM COATS", "CHECKPOINT", "NEW COMPANY", "QUESTIONS", "WHITE FLAG", "HE TALKED", "NEW FRIENDS",
        "OWN CAR", "FULL TANK", "HALT!", "STRAGGLERS", "BIGGER CAR", "THE HALFTRACK", "BEHIND ME!", "ON YOUR FEET", "FROM THE FRONT", "WARNING SHOT", "WALL OF COATS" },
    fj = { "AIR PHOTOS", "LIKE EBEN-EMAEL", "CLOSE TOGETHER", "HIDDEN ZONE", "WEAPONS CRATE", "SECOND PLANE", "NIGHT JUMP", "WHOLE BATTALION", "LUCKY FIND", "ALL AROUND",
        "COVERING FIRE", "GLIDER", "NOBODY GETS IN" },
    luft = { "RED FLARE", "HE HOLDS OUT", "HE CAN SHOOT", "CARRY HIM", "SEARCH PARTY", "MARKER", "SECOND PASS", "CLEAR SKY", "SIRENS", "ALWAYS ABOVE",
        "OWN FLAK", "SANDBAG RING", "BARRELS DOWN", "FLAK UMBRELLA", "SPARE BARRELS", "GUN CREW", "THE 88", "TWO GUNS", "STEADY MEN", "GROUND CREW", "RELIEVED EARLY",
        "EARLY WARNING", "GUN PIT" },
    brand = { "STOLEN MAP", "WIRE CUTTERS", "NIGHT WORK", "INSIDE JOB", "CHANGE OF GUARD", "QUICK HANDS", "CUT CABLE", "THEIR PLANS", "ALL CLEAR", "WHAT WAS THAT?",
        "SMOKE TOO", "BACK DOOR", "THEIR PASSWORD" },
    ss = { "PATROL REPORT", "COVER ME", "TURNED ROUND", "MARKED TENT", "FULL CRATES", "STORM THE TENT", "QUICK HANDS", "NEW OWNERS", "STAY DOWN!", "TANK HUNTERS", "WIRE TAP" },
}
-- M.helps(id, name, own): own: a step of the unit's, not one of everybody's (two units may have one of the same name)
function M.helps(id, name, own)
    for _, n in ipairs(M.TEAM[own and id or "everybody"] or {}) do if n == name then return true end end
    return false
end

return M
