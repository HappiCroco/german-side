-- The second mock-up's content (bigpages.lua draws it): one real tree for a unit (owner, 2026-12-26: "a separated screen so that you have
-- like an actual tech tree that expands from the center or starts at the bottom and goes up ... generic things that every unit has,
-- and then you have unit special traits", "way more actions"). Ideas and first numbers, none of it is in the mod.
-- A step: id = { name, kind, cost, what it does, icon }. kind: "on" (always on), "act" (a button in battle), "end" (a branch's last step).
-- Where they stand: ROWS, from the ground up; LINKS: what each grows out of (one of them is enough).
local B = {}

-- ---------------------------------------------------------------- the same for every unit: 4 roots, 8 more
B.GENERIC = {
    drill = { "DRILL", "on", 1, "New men start with some experience.", "gsAkademie" },
    ammo = { "SPARE MAGAZINES", "on", 1, "Your men reload faster.", "loot_ammo:1.2" },
    boots = { "GOOD BOOTS", "on", 1, "Everybody runs a little faster.", "loot_sock:1.2" },
    orders = { "QUICK ORDERS", "on", 1, "Command abilities are ready a tenth sooner.", "radarIcon" },
    bandage = { "BANDAGES", "act", 1, "Once a mission: every man gets 25 health back.", "loot_medPack:1.2" },
    getup = { "GET UP!", "act", 2, "Every pinned man is back on his feet at once. Ready again after 3 minutes.", "gsCommand" },
    faust = { "PANZERFAUST", "on", 1, "One man in the squad always brings one.", "loot_panzerFaust:1.4" },
    rapid = { "RAPID FIRE", "act", 2, "For 10 seconds everybody shoots twice as fast.", "@side_mp40:1.6" },
    digin = { "DIG IN", "act", 2, "Once a mission: the squad digs foxholes where it stands.", "tobrukBuild" },
    smoke = { "SMOKE", "act", 1, "Once a mission: a smoke screen in front of the squad.", "smoke" },
    scout = { "SCOUT REPORT", "on", 1, "The first group of Americans is marked from the start.", "loot_binos:1.3" },
    runner = { "RUNNER", "act", 2, "Once a mission: call support without a radio and without a tent.", "gsVorwaerts" },
}

-- x: 0 to 100 across the board. Rows 1 and 2 are everybody's, 3 to 6 the unit's own (a1..a6, b1..b6, c1..c6 its three branches, x1, x2
-- the steps between two of them)
B.ROWS = {
    { trait = 50 },
    { drill = 14, ammo = 38, boots = 62, orders = 86 },
    { bandage = 6.5, getup = 19, faust = 31.5, rapid = 44, digin = 56, smoke = 68.5, scout = 81, runner = 93.5 },
    { a1 = 9, a2 = 25, b1 = 42, b2 = 58, c1 = 75, c2 = 91 },
    { a3 = 9, a4 = 25, b3 = 42, b4 = 58, c3 = 75, c4 = 91 },
    { a5 = 17, x1 = 33.5, b5 = 50, x2 = 66.5, c5 = 83 },
    { a6 = 17, b6 = 50, c6 = 83 },
}
B.LINKS = {
    drill = { "trait" }, ammo = { "trait" }, boots = { "trait" }, orders = { "trait" },
    bandage = { "drill" }, getup = { "drill" }, faust = { "ammo" }, rapid = { "ammo" },
    digin = { "boots" }, smoke = { "boots" }, scout = { "orders" }, runner = { "orders" },
    a1 = { "bandage", "getup" }, a2 = { "getup", "faust" }, b1 = { "faust", "rapid" }, b2 = { "digin", "smoke" }, c1 = { "smoke", "scout" }, c2 = { "scout", "runner" },
    a3 = { "a1" }, a4 = { "a2" }, b3 = { "b1" }, b4 = { "b2" }, c3 = { "c1" }, c4 = { "c2" },
    a5 = { "a3", "a4" }, b5 = { "b3", "b4" }, c5 = { "c3", "c4" }, x1 = { "a4", "b3" }, x2 = { "b4", "c3" },
    a6 = { "a5" }, b6 = { "b5" }, c6 = { "c5" },
}

-- ---------------------------------------------------------------- the units: what they are from day one (trait), and their own 20 steps
-- have: learned in the picture; pick: the step it shows; more: that step's longer words
B.UNITS = {
    { id = "wehr", only = "ONLY THE WEHRMACHT", line = "A bit of everything, and every role.", day = 24, points = 4,
        paths = { "BLITZ", "THE SQUAD", "THE RADIO" },
        trait = { "TWO OF A KIND", "trait", 0, "Build your squad as you like: two men with the same role don't make the enemy stronger.", "gsTransfer" },
        have = "drill ammo orders bandage getup faust scout a1 a2 a3 a4 c1", pick = "a5",
        more = "Click it, and the whole company goes with you: both tanks, your friends and your six. Best with the smoke already on the ground.",
        steps = {
            a1 = { "MORE OF US", "on", 2, "6 more men come along in a Blitz.", "gsGrenadiers" },
            a2 = { "GOOD ENGINES", "on", 2, "Your tanks take a third less damage.", "panzer4" },
            a3 = { "KEEP MOVING", "on", 2, "Men beside a tank are pinned half as often.", "stug" },
            a4 = { "TANK, HERE!", "act", 3, "Your tank drives to the spot you click and fires there.", "panther" },
            a5 = { "FOLLOW ME!", "act", 4, "For 20 seconds everyone runs forward with you, and nobody can be pinned.", "offensivePostureIcon" },
            a6 = { "BREAKTHROUGH", "end", 5, "A Blitz you win pushes the Americans back twice as far.", "gsVorwaerts" },
            b1 = { "OLD SOLDIERS", "on", 2, "Everybody learns half as fast again.", "loot_medal:1.2" },
            b2 = { "SECOND TRADE", "on", 3, "A veteran can learn a second role.", "gsAkademie" },
            b3 = { "BIG BROTHER", "on", 2, "A new man beside a veteran shoots like him.", "jaeger" },
            b4 = { "MEDIC!", "act", 3, "Once a mission: your medic gets a fallen man back up.", "loot_medKit:1.2" },
            b5 = { "FIELD HOSPITAL", "on", 4, "One man who dies in a mission is only wounded. He is back in 3 days.", "opel" },
            b6 = { "ALL TWELVE", "end", 5, "Once a day, any man can change his role for free.", "feldwebel" },
            c1 = { "CLEAR LINE", "on", 2, "Your calls for support fail less often.", "antenaIcon" },
            c2 = { "FLARE", "act", 2, "Shows every American near it for 30 seconds.", "loot_leuchtPistole:1.2" },
            c3 = { "KNOWN GROUND", "on", 2, "Your artillery lands closer together.", "leFHStrike" },
            c4 = { "SPARE BATTERY", "on", 2, "You can call again a quarter sooner.", "radarIcon" },
            c5 = { "WALKING FIRE", "act", 4, "A barrage that moves forward in front of your men.", "mortar" },
            c6 = { "WHOLE REGIMENT", "end", 5, "The first barrage of each mission is twice as big.", "leFH18" },
            x1 = { "TANK RIDERS", "act", 3, "The squad climbs on a tank and rides to the front.", "sdkfz251" },
            x2 = { "EVERYBODY CALLS", "on", 3, "Any man can use the radio, not only the signaller.", "antenaIcon" },
        } },

    { id = "fj", only = "ONLY THE FALLSCHIRMJÄGER", line = "Being cut off is normal.", day = 31, points = 4,
        paths = { "BUNKER LINE", "PARADROP", "CUT OFF" },
        trait = { "GOOD GUNS", "trait", 0, "Every man comes with an MP 40, a G43, a StG 44 or an FG 42.", "@side_fg42:1.3" },
        have = "drill ammo boots bandage getup faust rapid smoke a1 a2 a3 a4 a5 b1", pick = "b3",
        more = "The Ju 52 is already in the air. Six men land where you click, so you can close a gap or come down behind a machine gun.",
        steps = {
            a1 = { "AIR PHOTOS", "on", 2, "The gap in the mines is marked from the start.", "storch" },
            a2 = { "OVER THE WIRE", "on", 2, "Barbed wire doesn't slow them down.", "wireIcon" },
            a3 = { "CHARGES", "act", 3, "Every man has one: it blows up a bunker or a tank.", "loot_bangalore:1.4" },
            a4 = { "TWO GROUPS", "act", 3, "Half the squad fires, the other half can't be pinned for 15 seconds.", "gsTransfer" },
            a5 = { "GRENADE RAIN", "act", 4, "Everybody throws a grenade at the spot you click.", "loot_contactFrag:1.2" },
            a6 = { "JUMP BEHIND IT", "end", 5, "The squad can land behind a bunker line, not in front of it.", "gsChute" },
            b1 = { "CLOSE TOGETHER", "on", 2, "The other paratroopers land nearer to you.", "dropZoneIcon" },
            b2 = { "WEAPONS CRATE", "on", 2, "A crate with good guns comes down with you.", "gsSupply" },
            b3 = { "SECOND PLANE", "act", 4, "Once a mission: 6 more men land on the spot you click.", "gsChute" },
            b4 = { "WHISTLE", "act", 2, "Every paratrooper on the field comes to you.", "gsCommand" },
            b5 = { "HIDDEN ZONE", "on", 3, "Smoke covers the landing zone while you land.", "smoke" },
            b6 = { "JUMP ANYWHERE", "end", 5, "You can start every kind of mission with a jump.", "dropZoneIcon" },
            c1 = { "FEW AND ANGRY", "on", 2, "The fewer of them are left, the harder they are to pin.", "build_fortRuined" },
            c2 = { "LUCKY FIND", "on", 3, "There is always an HQ tent somewhere on the map.", "tentIcon" },
            c3 = { "PLAY DEAD", "act", 2, "Nobody shoots at a wounded man who lies still.", "loot_medPack:1.2" },
            c4 = { "LAST MAGAZINE", "act", 3, "With 3 men or fewer: +20 combat skill for 20 seconds.", "loot_ammo:1.2" },
            c5 = { "ALL AROUND", "act", 4, "The squad makes a circle. For 30 seconds nobody gets behind it.", "defensivePositionIcon" },
            c6 = { "GREEN DEVILS", "end", 5, "The first man who would die in a mission doesn't.", "loot_medal:1.2" },
            x1 = { "SUPPLY DROP", "act", 3, "Once a mission: ammunition and bandages from the air.", "gsSupply" },
            x2 = { "NIGHT JUMP", "on", 3, "In a Paradrop, half the Americans are asleep.", "stuka" },
        } },

    { id = "ss", only = "ONLY THE SS", line = "Sent where it is worst.", day = 28, points = 5,
        paths = { "BUNKER LINE", "COMMAND POST", "HARD MEN" },
        trait = { "HARD TO KILL", "trait", 0, "45 more health than a normal man, and harder to pin. But no radio.", "defensivePositionIcon" },
        have = "drill ammo boots bandage getup faust rapid digin a1 a2 a3 a4 a5 b1", pick = "a6",
        more = "Until then it's wire, mines and two machine guns. This is the moment it was all for: one man in, and the other five get up and go.",
        steps = {
            a1 = { "PATROL REPORT", "on", 2, "The gap in the mines is marked from the start.", "atMineIcon" },
            a2 = { "COVER ME", "act", 2, "Your gunner keeps one bunker quiet for 10 seconds.", "@side_mg42:1.2" },
            a3 = { "BUNKER CRACKERS", "act", 3, "Every man has a charge that blows up a bunker.", "loot_bangalore:1.4" },
            a4 = { "FLAMETHROWER", "act", 3, "Once a mission: one man has a flamethrower for 60 seconds.", "flamerIcon" },
            a5 = { "THROUGH THE GAP", "act", 4, "The squad runs in one line behind the first man. Mines don't go off.", "gsVorwaerts" },
            a6 = { "FIRST ONE IN", "end", 5, "With one man in their trench, nobody can be pinned for 30 seconds.", "trenchIcon" },
            b1 = { "MARKED TENT", "on", 2, "The American HQ is marked from the start.", "playerSkillIcon13" },
            b2 = { "QUICK HANDS", "on", 2, "You hold the tent after 5 seconds, not 10.", "gsVorwaerts" },
            b3 = { "FULL CRATES", "on", 2, "Every HQ you take has guns and bandages in it.", "supplyIcon" },
            b4 = { "THEIR TELEPHONE", "on", 3, "Calls from a captured HQ never fail.", "antenaIcon" },
            b5 = { "ON OUR HEADS", "act", 4, "Artillery all round your tent. The men inside live.", "leFHStrike" },
            b6 = { "NEW OWNERS", "end", 5, "Take the tent and 4 more men come to hold it.", "tentIcon" },
            c1 = { "TOUGH", "on", 2, "+10 health for every man.", "loot_medPack:1.2" },
            c2 = { "HEAVY WEAPONS", "on", 2, "Every new gunner brings an MG 42.", "@side_mg42:1.2" },
            c3 = { "STAY DOWN!", "act", 3, "For 15 seconds the Americans you shoot at are pinned at once.", "defensivePostureIcon" },
            c4 = { "UP AGAIN", "on", 2, "A pinned man gets up twice as fast.", "gsVorwaerts" },
            c5 = { "COUNTERATTACK", "act", 4, "For 20 seconds they run forward and take half the damage.", "offensivePostureIcon" },
            c6 = { "OWN TIGER", "end", 5, "You get the Tiger ability without spending a credit.", "tiger" },
            x1 = { "ESCORT", "on", 3, "A StuG drives with you in HARD missions.", "stug" },
            x2 = { "QUIET APPROACH", "on", 3, "The guards of an HQ don't hear you until the first shot.", "smoke" },
        } },
}

return B
