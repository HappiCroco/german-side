-- The third mock-up's content (mappage.lua draws it): the SS's doctrine as a map you drag (owner, 2026-12-26: from the centre, "it should be
-- more spaced out and actually make it into a map, so you're able to like drag ... and see other perks and skills"; "limit the amount
-- of points you can spend, so you cannot just learn it all"). Ideas and first numbers, none of it is in the mod.
-- A step: { name, kind, cost, what it does, icon }; kind: "on" always on, "act" an action, "end" a branch's last step (one of its two).
local M = {}

M.UNIT = "ss"
M.CAP = 45      -- points a war gives at most
M.EARNED = 30   -- so far, in the example
M.DAY = 28
M.LINE = "Sent where it is worst."
M.TRAIT = { "HARD TO KILL", "trait", 0, "45 more health than a normal man, and harder to pin. But no radio.", "defensivePositionIcon" }

-- everybody's: four small groups round the middle, at 45, 135, 225 and 315 degrees (clockwise from the right)
M.GENERIC = {
    { at = 45, name = "GROUND",
        { "GOOD BOOTS", "on", 1, "Everybody runs a little faster.", "loot_sock:1.2" },
        { "DIG IN", "act", 2, "Once a mission: the squad digs foxholes where it stands.", "tobrukBuild" },
        { "SMOKE", "act", 1, "Once a mission: a smoke screen in front of the squad.", "smoke" },
        { "NIGHT EYES", "on", 2, "Your men see as far at night as by day.", "loot_binos:1.3" } },
    { at = 135, name = "WEAPONS",
        { "SPARE MAGAZINES", "on", 1, "Your men reload faster.", "loot_ammo:1.2" },
        { "PANZERFAUST", "on", 1, "One man in the squad always brings one.", "loot_panzerFaust:1.4" },
        { "RAPID FIRE", "act", 2, "For 10 seconds everybody shoots twice as fast.", "@side_mp40:1.6" },
        { "CLEAN GUNS", "on", 2, "Your guns never jam.", "@side_stg44:1.9" } },
    { at = 225, name = "MEN",
        { "DRILL", "on", 1, "New men start with some experience.", "gsAkademie" },
        { "GET UP!", "act", 2, "Every pinned man is back on his feet at once. Ready again after 3 minutes.", "gsCommand" },
        { "BANDAGES", "act", 1, "Once a mission: every man gets 25 health back.", "loot_medPack:1.2" },
        { "GOOD FOOD", "on", 2, "+5 health for every man.", "loot_medKit:1.2" } },
    { at = 315, name = "ORDERS",
        { "QUICK ORDERS", "on", 1, "Command abilities are ready a tenth sooner.", "radarIcon" },
        { "SCOUT REPORT", "on", 1, "The first group of Americans is marked from the start.", "loot_binos:1.3" },
        { "RUNNER", "act", 2, "Once a mission: call support without a radio and without a tent.", "gsVorwaerts" },
        { "BIG PLANS", "on", 2, "You see the next day's missions before you choose today's.", "loot_journal:1.2" } },
}

-- the unit's own: four branches, at 0, 90, 180 and 270 degrees. The last two of each: one or the other
M.BRANCHES = {
    { at = 180, name = "BUNKER LINE",
        { "PATROL REPORT", "on", 2, "The gap in the mines is marked from the start.", "atMineIcon" },
        { "COVER ME", "act", 2, "Your gunner keeps one bunker quiet for 10 seconds.", "@side_mg42:1.2" },
        { "FLAMETHROWER", "act", 3, "Once a mission: one man has a flamethrower for 60 seconds.", "flamerIcon" },
        { "THROUGH THE GAP", "act", 3, "The squad runs in one line behind the first man. Mines don't go off.", "gsVorwaerts" },
        { "BUNKER CRACKERS", "act", 3, "Every man has a charge that blows up a bunker.", "loot_bangalore:1.4" },
        { "TRENCH FIGHTERS", "on", 4, "+20 combat skill inside a trench or a bunker.", "loot_shovel:1.3" },
        { "FIRST ONE IN", "end", 5, "With one man in their trench, nobody can be pinned for 30 seconds.", "trenchIcon" },
        { "TURNED ROUND", "end", 5, "A bunker you take is yours: 2 men and an MG 42 stay in it.", "pillBoxIcon" } },
    { at = 270, name = "COMMAND POST",
        { "MARKED TENT", "on", 2, "The American HQ is marked from the start.", "playerSkillIcon13" },
        { "QUICK HANDS", "on", 2, "You hold the tent after 5 seconds, not 10.", "gsVorwaerts" },
        { "QUIET APPROACH", "on", 3, "The guards of an HQ don't hear you until the first shot.", "smoke" },
        { "FULL CRATES", "on", 2, "Every HQ you take has guns and bandages in it.", "supplyIcon" },
        { "THEIR TELEPHONE", "on", 3, "Calls from a captured HQ never fail.", "antenaIcon" },
        { "ON OUR HEADS", "act", 4, "Artillery all round your tent. The men inside live.", "leFHStrike" },
        { "NEW OWNERS", "end", 5, "Take the tent and 4 more men come to hold it.", "tentIcon" },
        { "WRONG NUMBER", "end", 5, "Once a mission: the Americans' own artillery comes down on the Americans.", "leFH18" } },
    { at = 0, name = "HARD MEN",
        { "TOUGH", "on", 2, "+10 health for every man.", "loot_medPack:1.2" },
        { "UP AGAIN", "on", 2, "A pinned man gets up twice as fast.", "gsVorwaerts" },
        { "STAY DOWN!", "act", 3, "For 15 seconds the Americans you shoot at are pinned at once.", "defensivePostureIcon" },
        { "COUNTERATTACK", "act", 3, "For 20 seconds they run forward and take half the damage.", "offensivePostureIcon" },
        { "GRENADES FIRST", "act", 3, "Everybody throws a grenade at the spot you click.", "loot_contactFrag:1.2" },
        { "STILL STANDING", "on", 4, "The first man who goes down in a mission gets up again.", "gsErsatz" },
        { "LAST MAN", "end", 5, "The last man standing can't be pinned and shoots twice as fast.", "loot_medal:1.2" },
        { "SIX AGAIN", "end", 5, "After a mission you win, one dead man is replaced by a veteran.", "gsTransfer" } },
    { at = 90, name = "HEAVY WEAPONS",
        { "MG 42", "on", 2, "Every new gunner brings one.", "@side_mg42:1.2" },
        { "PANZERSCHRECK", "on", 2, "One man brings one, with 2 rockets.", "loot_shrek:1.3" },
        { "TANK, HERE!", "act", 3, "Your tank drives to the spot you click and fires there.", "panther" },
        { "ESCORT", "on", 3, "A StuG drives with you in HARD missions.", "stug" },
        { "AMMO TRUCK", "act", 3, "Once a mission: a halftrack brings ammunition and stays 3 minutes.", "sdkfz251" },
        { "SPARE TRACKS", "on", 4, "The first rocket that would wreck your tank only stops it.", "loot_toolBox:1.3" },
        { "OWN TIGER", "end", 5, "You get the Tiger ability without spending a credit.", "tiger" },
        { "ROCKET BATTERY", "end", 5, "You get the Nebelwerfer ability without spending a credit.", "nebelwerfer" } },
}

-- between two branches, far out: by the degrees between them
M.BRIDGES = {
    [45] = { "BELT FEEDERS", "on", 3, "A man beside a gunner lets him fire twice as long.", "loot_ammo:1.2" },
    [135] = { "KNOCK KNOCK", "act", 3, "Your tank fires at the bunker you click, however far.", "panzer4" },
    [225] = { "WIRE TAP", "on", 3, "You hear about the next Americans 10 seconds before they come.", "radarIcon" },
    [315] = { "NOBODY LEAVES", "act", 3, "For 30 seconds nobody in a captured HQ can be pinned.", "gsCommand" },
}

M.MORE = {
    ["FIRST ONE IN"] = "Until then it's wire, mines and two machine guns. This is the moment it was all for: one man in, and the other five get up and go.",
    ["TURNED ROUND"] = "It covers you on the way to the second line, and it is still there if you have to come back.",
}

-- learned in the example (in this order), and what the page opens on
M.LEARNED = { "DRILL", "SPARE MAGAZINES", "GET UP!", "BANDAGES", "PANZERFAUST", "RAPID FIRE", "PATROL REPORT", "COVER ME", "BUNKER CRACKERS", "THROUGH THE GAP", "TRENCH FIGHTERS" }
M.OPEN_ON = "FIRST ONE IN"

return M
