# The doctrine: a map of perks for every unit of the German campaign

**Status (2026-12-27): all nine units are built, and it works in co-op. Released in 0.25.0.** The page, the points, the 32 general steps, the actions in
battle, the command abilities' numbers and every unit's own 36. Co-op: script_doctrineCoop.lua (each player's own map, on the host; the lobby's DOCTRINE tab;
HQ tent calls), tested by mnb-coop/tests/doctrinetest (nine pairs, every action) and in the real window for one player; not by two real players.
The owner saw the map for the SS ("holy shit, that's pretty good") and asked for the rest: "spend some time thinking on the benefits, perks, the amount of
points, the balancing".

- **The map as roads (2026-12-29, released in 0.30.0).** The owner: "since it's symmetrical, whenever I want to add one perk, I need to add 300 more to
  make everything symmetrical". Of three mock-ups (tools/perkMockups: honeycomb, roads, columns) they took the roads: "basically the old version, but not structured in a
  way that I have to worry about symmetry ... it allows us to actually make even more specific, like, loadouts". Every road of before is still there, so no save loses
  a step. (Six new crossroads between topics lasted a day: the owner wants it "linear, outwards", so a topic leads outwards. What may join two topics is a step that belongs to both, `from` one and `to` the other; the owner's
  example: out of LESSONS LEARNED, on to DIG IN, "because now it isn't symmetrical any more". That one is built: HARD LESSON, 2 points, the men start dug in after a lost mission (in co-op each player's own war counts; paratroopers dig
  once all are down). The owner's next: ANTI-TANK GRENADE, 2 points, out of STICK GRENADES and on to FULL CANTEENS, the twin of FULL POCKETS on the other side: two of the game's own
  anti-tank grenades lie before the men. FIRST AID KIT and FULL POCKETS changed places the same day, their idea; `was` keeps the
  step of who had learned it the old way.) **To add a step:** one line at the end of its topic in script_doctrineData.lua, `from` if it should hang
  on something else than the last one; then `lovec tools/doctrineMap` keeps its place (script_doctrinePlaces.lua). Nothing else moves; tests/doctrineGame adds three to
  prove it. `ALL=1` lays everything out anew. The first roads lay on two soft patches of colour, and the owner missed the circles ("it misses out on the green and red
  circle benefits ... the gap could actually be pretty nice"): so everybody's steps stand inside a green circle, a unit's own in a red ring round it
  (`Doc.CIRCLE`; the ring is as wide as its steps need, `map.outer`). The two touch: by the gap they meant room between the steps, not a strip of bare map. A new step keeps to its
  ground by itself. **Every topic is a lane outwards, its steps at the same distances as the others'** (GROUP and BRANCH in script_doctrine.lua, WISH in the tool for the few that
  differ), and a step leaves its place only if something is in its way: moved about freely they were "really confusing ... the others are really odd". The owner on the first of these ("way too clustered together ... the roads look way too fucking thick ... how it's scaling ... is super wrong"): the tool now
  pushes steps apart, keeps roads into one step from lying on each other and leaves the OR free; roads are thin and straight, in the ring they follow it (`Doc.road`);
  from far away borders and roads shrink with the map and the team's sign is left out. All nine units side by side: `PART=<file>` for each, then `PARTS=<a,b,...>`. When the green circle is full, make CIRCLE bigger and lay the units out anew (`ALL=1 ONLY=units`). Next idea, not built: roads for one kind of squad (a gunner's, a scout's...), see the parked one in the notes.
- **In the code:** script_doctrineData.lua (words, prices, numbers; `M.BUILT` switches a unit's own steps on), script_doctrine.lua (rules, what the steps
  do), script_doctrinePage.lua (page, battle button), script_warWaits.lua (the numbers). To build a unit: write what its steps do in
  script_doctrine.lua (`W.knows(name)`, `ACTS[name]`), then `M.BUILT.ss = true`. Tests: tests/doctrineGame, tests/screens.lua STEPS=doctrine.
- **HQ tents can call now** (script_hqCalls.lua, `G.HQ_CALLS`): the units' steps about a tent's calls (GOOD LINE, OLD TELEPHONE, THEIR TELEPHONE, OPEN LINE, GOOD
  ENGLISH) change its chance and waits. The SS and the Brandenburgers have their own list, the Americans' support on the Americans
  (`G.HQ_CALLS.american`), so an American barrage is an ordinary call and the FALSE ORDERS step is a B-17 instead.
- **Different from the design:** a war from before there was a doctrine starts with 2 points for each day it has held. RUNNER is one artillery barrage
  where you click: in a campaign only a radio man has call buttons, so "a call without radio or tent" would have been nothing for most units.
  SPARE MAGAZINES and RAPID FIRE together make the wait a quarter, not nothing.

- **Looked through again, 2026-12-26 evening** (owner: "I just kind of wish that some of the doctrines were like revised before being made to kind of like make
  sense"). Each unit's steps get this look before they are built. What to ask of a step: does it make another choice in the game pointless, how many missions
  does it work in, does the unit have it already, does a cheaper step do the same? Shared: CLEAN GUNS ("never jam") made the SVT-40 (18 jams in 1000
  shots) better than the G43 (8) that comes after it, now GUN DRILL, +30% for each try to clear one (the owner's rule; 2.7 tries for a new man, not 10); NIGHT
  EYES worked in 1 mission in 25, now SPREAD OUT, splinters hurt half as much (25 health a blast, not 50; a hit right on him kills as ever); PANZERFAUST did
  nothing for the Volkssturm, now a second one for one man. Volkssturm, not built yet: NAILS and BLOCKED STREET work on any map, GOOD LINE gets through at
  the first try, MOVING HOUSE takes CLOSER's place and SECOND TELEPHONE its own, GUNS OF 1918 is a gun beside the tent (a barrage was RUNNER again),
  TWO EACH is for everybody, SOMEBODY'S AUNT gives 75 health and not the full 100.
- **How the page looks** (the owner, the same evening): everybody's steps on green ground, the unit's own on red, the four between the branches too; learned is a
  white outline and nothing else. Strong colours, ticks and glows were too much: "make it simplified, but not too simplified".
- **Two circles and sixteen more steps** (the owner, later that evening: "you could make more generic types of benefits. So you could have like a inner green
  circle, which is for all the units, and then you also have a red outer circle for the main unit upgrades"; seeing it: "What you made is fucking
  insane"). The four new groups stand where a unit's branches begin, so its own ground is still 3 points away. Each new step does something no unit's own
  does. Three of those overlapped and are stronger now, not built yet: MEDIC! and STRETCHER (every fallen man, not one), BREASTPLATE (3 bullets).

  | THE WAR | COVER | SUPPLY | FIRST AID |
  |---|---|---|---|
  | LESSONS LEARNED: 1 point for a lost mission | FRESH CLIP: reload in 3 seconds, not 6 | FIELD POST: a parcel at the start (health, morale, sight, XP or speed, for good) | TOURNIQUETS: no bleeding for a minute |
  | SQUAD LEADER: a third more hits near the officer | BARBED WIRE (action, 2): 3 pieces in a line | FULL POCKETS: 1 dead American in 5 leaves something | GOOD MEDIC: heals twice as fast |
  | VOLUNTEERS: 1 point more for HARD and VERY HARD | STEEL CORES: cover saves theirs 20% less | STICK GRENADES: three men, one each | SCHNAPPS (action, 2): morale full |
  | ONE MORE TIME (3 points): every shared action once more | KEEP LOW (the last of its four: 5 points to reach; 90% in a trench was too much for 1): cover saves yours 15% more | FIRST AID KIT: one man, gets a fallen man up | LUCKY CHARM (4 points): a veterancy save more |

  **A fifth step in every group** (2026-12-27, their idea: symmetry and "more space between the perks for the player to read"; 3 points each, not measured):
  BATTLE HARDENED, CAMOUFLAGE, FULL CANTEENS, DROP AND ROLL, NIGHT EYES, STEADY HANDS, IRON NERVES, LISTENING POST. BIG PLANS is now a 4th, good battle
  condition picked from two on the briefing (their idea; "you're basically preparing for the battle itself"); not in co-op yet. KEEP: nothing that lets
  ASK FOR OTHERS fish for better missions for free.

  They thought of calling the green circle BASIC TRAINING instead of EVERY UNIT ("General tactics, basic teaching"), took it back, and then had the words
  taken off the map altogether; the list at the left and the card still say it.
- **The Volkssturm's 36 are built** (2026-12-26, script_doctrineVolks.lua, tests/volksStepsGame, tests/screens.lua STEPS=volks): each one tried by itself in a
  real mission, the ones that build something looked at on the screen. What came out different from the first words, mostly because the game already did
  it or did it another way: BACK DOOR makes men in a house harder to see (50%), WAIT FOR IT hides them completely (since 2026-12-28; in a Tank Hunt everybody waits like that anyway, the step adds the Panzerfaust that can't miss); a Panzerfaust ends the wait by itself; FROM THE CELLAR
  is damage, not hits (1.5 for a Sherman instead of 2.4, from under 300 px); CELLARS keeps every blast from outside away (a house took half of them; one
  inside does nothing already); THICK WALLS 69 bullets of 100 instead of 49; TWO EACH is one more (3 in a Tank Hunt); MR. SCHMIDT is a man in the tent who can
  die. A house is any building that gives cover, the workshop too, which the game's own check leaves out. A stopped tank rolls out about 60 px, then
  stands 20 seconds. Not measured in whole fights yet, and nobody has played it.
- **The SS's, Fallschirmjäger's and Brandenburgers' 108 are built** (2026-12-26, late; script_doctrineSS.lua, -Fj, -Brand and what they share,
  script_doctrineKit.lua; tests/ssStepsGame, fjStepsGame, brandStepsGame; tests/screens.lua STEPS=steps UNIT=ss|fj|brand). Every step was held against the
  game first, and about half got other words. Why, in groups:
  - **The game did it already:** nobody aims at a man who is down (PLAY DEAD: blasts can't kill him either now), a gunner sets up at once
    (QUICK SET-UP: by himself, wherever he stops), a grenade pins everybody near it (THUNDER: for 10 seconds), nobody runs from one (SHORT FUSE: twice
    as many throws), the man with the Panzerschreck reloads it himself (TWO ROCKETS MORE: 4, and one is enough for any tank).
  - **A cheaper step did it:** NEW BELT, LAST MAGAZINE, NOBODY LEAVES, GREEN DEVILS, OLD PARACHUTES, KNOCK KNOCK, NIGHT WORK.
  - **"Can't be pinned" alone is worth nothing** (the table below): FIRST ONE IN, WAY OUT, GUN NEST, GUN IN THE TRENCH bring half damage or double fire too.
  - **Hiding didn't work at all:** your men shoot at whoever they see, further than the Americans see. So the Brandenburgers' UNSEEN branch begins with an order,
    SOFT BOOTS: they hold their fire and nobody sees them from further than 400 px; DISAPPEAR and THEIR UNIFORMS are the same with other numbers, and
    SILENT SHOT, KNIVES, QUIET THROW, GONE AGAIN build on it.
  - **"Can" became an action:** JUMP BEHIND IT and JUMP ANYWHERE, in the first 30 seconds, at most 2,500 px from the start.
  - **Too narrow:** BACK DOOR (every American HQ, not only the Bunker Line's), THEIR PASSWORD (15 seconds without an answer after your first shot),
    WHOLE BATTALION (2 more men in other missions), MG NEST (sandbags in front of the gunner), WIRE TAP (you see all of them from their HQ).
  - Renamed: BIG BELTS to NUMBER TWO (it was health for every man near him; now a third less damage beside somebody).
- **What they are worth** (`WHAT="own" lovec tools/doctrineFights`, a real Breakout with recruits in the open; with SEED=9 and 48 fights a row you lose 4.5 of 6 without
  anything, give or take 0.3): THEIR PASSWORD 2.2 to 2.8 (all 14 Americans at once, though: in a mission the first ones are 3 to 5), COVERING FIRE 2.9, GREEN
  DEVILS 3.0, LAST MAN 3.8, WAY OUT 4.0, GUN NEST 4.2. COUNTERATTACK 2.7 instead of 3.7 with SEED=5. The first versions of the last steps did nothing: with three
  men left the fight is lost, so LAST MAGAZINE and WAY OUT begin at four, LAST MAN counts a fifth for each man (a tenth: nothing), and GREEN DEVILS saves
  the dead too (nine in ten who fall are dead at once, not down). Nothing to see here from STAY DOWN!, HAMMER, NUMBER TWO, TWO GROUPS, FEW AND ANGRY: they are
  for attacking, or cheap. The hiding, the HQs, the jumps and the bunkers can't be measured this way at all. The tool's other rows were
  always fought in the game's own campaign, not in a German war; the bonuses are the game's buffs either way.
- **The Wehrmacht's, Volksgrenadiers' and Luftwaffe's 108 are built** (2026-12-26, night; script_doctrineWehr.lua, -Vg, -Luft; tests/wehrStepsGame, vgStepsGame,
  luftStepsGame; STEPS=steps UNIT=wehr|vg|luft). Together because they have a radio man. What got other words, and why:
  - **"They fire at what your squad fires at"** (SAME TARGET) would have changed nothing you see: GOOD LOADERS, tanks fire half as often again.
  - **Not in the game's own rules:** nobody shoots while he runs (RUN AND FIRE: at once where he stops), nobody rides on a tank (TANK RIDERS and FIRE AND MOVE: 4
    men come in with it), the pilot can't be carried (CARRY HIM: he runs, unseen and unhurt), darkness is 1 mission in 25 (NIGHT SIGHTS works by day too).
  - **"Can" became an action:** ALL TWELVE (a man learns another role), EVERYBODY CALLS (an Fw 190 without a radio).
  - **A cheaper step did it:** MEDIC! and FIELD HOSPITAL against FIRST AID KIT, HELMETS ON against SPREAD OUT, PATCHED UP against LUCKY CHARM.
  - **The trait TWO OF A KIND is real now:** in a German war the Wehrmacht has no penalty for two men of one role (skillCreep).
  - Your own 88 is the game's enemy gun on your side (`gsReal`: drawn as what it is). The Fw 190 of TOP COVER wounds 5 or 6 of 8 Americans in a group and
    kills hardly any, as the game's strafes do; one man alone can be lucky.
- **What an HQ does** ("take an American HQ": a man of yours in it, no American within 450 px) happens once a mission. In a Command Post that is the
  mission itself, so NEW OWNERS is for the others; the SS and the Brandenburgers have an American HQ in all of theirs.
- **Tank or car:** the game's `armor` is 2 for tanks and 1 for everything else, cars and guns too. The Volkssturm's steps asked for 1, so a Jeep counted as
  a tank for TANK PANIC and SOMEBODY SAW THEM; fixed the same night.
- **How to build the next unit:** a file script_doctrine<Unit>.lua that fills Doc.hooks (start, second, frame, bonus, cover, health, again, tip), Doc.ACTS and
  Doc.ON_SPOT, with G.doctrineKit (K) for what is there already: holding fire, calm Americans, pins, throws, charges, parachutes, HQs taken, newcomers. Its
  Since the second batch also: a buff for men who aren't yours (K.lift), men who come up (K.come), a gun with its crew (K.gun, K.crews), your guns and tanks
  (K.guns, K.tanks), a strafe (K.strafe), calls (K.sure, K.called, K.waits), more men or tanks in a mission (K.extra), who only goes down (K.lives). Its
  line in qm.toml twice, `M.BUILT.<id> = true`, a test on tests/stepsKit.lua. Names on the mission `m` are shared with script_war.lua: `m.tent` is the
  Command Post's (the first version wiped it).
- **What they are worth** (`WHAT=new lovec tools/doctrineFights`, 22 to 30 fights a row; the same seed for both, since seeds differ by more than a man): LUCKY
  CHARM 1.0 to 1.5 men fewer lost, so it costs 4; SQUAD LEADER 0.5 to 1.0; KEEP LOW dug in 0.1 to 1.3; FRESH CLIP 0.2, hardly anything: look at it again
  after they have played it.

- **To try it:** in the mod. `tools/campaignTreePreview/Open the doctrine map.bat` is the mock-up from before (all nine units, the first 16 steps, the old shape; pretend
  to win missions and spend the points; the CAREER tab has the command abilities and their numbers).
- **Every step, word for word:** `script_doctrineData.lua`. To see the map as it is, open it in the game.
  As the map will be once a unit is built: `STEPS=doctrine UNIT=volks ASBUILT=1` (tests/screens.lua).
- **What a bonus is worth:** `lovec tools/doctrineFights` (below).

## What it is for (the owner's words)

"Something to build towards. Not just along with the squad and the career, but also an actual doctrine screen, which in co-op makes every
player pretty much unique." And courage for the hard missions, the Bunker Line first.

Three layers, each with a job of its own:

| Layer | Whose | What it does |
|---|---|---|
| Command abilities (career) | the commander | calls something in from outside: tanks, guns, planes |
| Roles and promotions (squad) | one man | what he can do |
| Doctrine | the unit | how all six fight together, and how their missions go |

So no step of the doctrine calls in a tank or hands out a command ability.

## The map

From the middle outwards: the unit's trait (what it already is), the green circle with the 32 steps every unit has (eight groups of 4), then the red ring, its
own ground: four branches of 8 steps and 4 steps between two branches. 68 steps, 179 points. The first branch is the unit's own mission. The last two
steps of a branch are one or the other.

## Points

| | |
|---|---|
| At the start of a war | 3 |
| A mission won: EASY, NORMAL, HARD, VERY HARD | 1, 2, 3, 4 |
| A mission lost | none, and nothing learned is lost |
| At most in a war | 40, 0.3 more for every day you have held and 3 for every rank of the commander above the first. All that can be learned is 184 (since 2026-12-28; before: 1 for every 10 days, 60 at most) |
| The war is lost | all gone; the next war of that unit starts with 1 more point for every 10 days you held (5 at most) |
| Changed your mind | one step that nothing grows out of can be given back, for a day (as ASK FOR OTHERS) |

What a step costs goes by its place: 1 or 2 near the middle; 2, 2, 3, 3, 3, 4, 5 along a branch; 3 between two branches.

**How fast that goes** (worked out, 1,500 wars each; "careful" wins 45% of the VERY HARD ones and takes the easiest card, "good" wins 65% and takes the
hardest):

| Missions until | careful | good |
|---|---|---|
| the first step of your own | 1 to 2 | 1 to 2 |
| the first last step (17 points) | 8 to 11 | 6 to 7 |
| two last steps (34) | 18 to 23 | 13 to 14 |
| all 40 | 21 to 28 | 15 to 17 |

The first idea (1, 1, 2, 3 and 2 at the start) took 9 to 16 missions to the first last step. The owner's own wars were on day 1 to 6 when this was
written: too slow to ever be seen. With these numbers all nine units are about as fast as each other.

## No clocks: a number for a command ability, uses for an action

The owner, 2026-12-26: "does it make sense to have number timers for the doctrine and command abilities? Or ... a number that gets reduced every time
you finish a mission? And that number is higher the difficulty?" Yes for the command abilities; the doctrine gets something else.

**Command abilities.** In the game nearly all 35 take 30 minutes to come back (a few a minute less per tier, the Kriegsakademie 60), a Storch as long as a
Tiger, and the clock only runs in battle. The owner's Fallschirmjäger war stood on day 6 with 760 seconds of battle in it: once used, gone for that war. Instead:

- Each has a number (`M.WAIT` in script_doctrineData.lua). Used, it waits until the missions have taken the number down to 0.
- A won mission takes off what it pays in points: 1, 2, 3 or 4. A lost one takes off 1, so that losing with your Tiger isn't losing twice.
- The number stands on the ability's icon in battle and on its card, with what it means ("back after 3 NORMAL, 2 HARD wins").

| Number | | |
|---|---|---|
| 3 | help for a moment | Kampfgeist, Supply Drop, Storch, sFH 18, Tactical Advantage, Abwehr, Smoke Screen, Vorwärts, Swap a Soldier, Take Command, Scrounger |
| 6 | a tank, a gun, a barrage, a few men | Replacement, Panther, 12 cm Mortars, Puma, Flanking, Kriegsakademie, Nebelwerfer Salvo, Pak 38, Air Burst, Sturmausbildung, Opel Blitz, StuG III, Me 262, Stuka, Drilling, 251/22, Volkssturm, Fallschirmjäger, leFH 18 |
| 9 | what can decide a mission | V-1, Nebelwerfer, Volksgrenadiers, Tiger, Wespe |

- **Steps that make it lower:** QUICK ORDERS 1 off every number; OWN PAK, MOTOR POOL and FULL TANKS 2 off their own. Never under 1.
- **Tiers** do what they do now. Where a tier only took a minute off the clock (Kampfgeist, Flanking), it is 1 off for every 2 tiers above bronze.
- **Measured** (`WHAT=call lovec tools/doctrineFights`, tier 1, called 30 seconds before the Americans, 36 fights each, give or take 0.35): with nothing called
  you lose 4.5 of 6. Wespe 2.8, Volksgrenadiers 3.0: clearly the best, so 9. Volkssturm, Puma and Fallschirmjäger 3.8 to 3.9, StuG 4.1, Tiger 4.2,
  Pak 38 4.3, Drilling 4.3, Panther 4.5, Flanking 5.0: no difference you could be sure of. So the Panther costs what a StuG costs. The leFH 18,
  Nebelwerfer and 251/22 can't fire that close, and the clicked ones (mortars, V-1, planes) weren't tried. The Tiger's 9 is for its armour
  and its 10 minutes, which 60 seconds in the open don't show. The rest is judgement too.
- **The danger is hoarding:** the Tiger kept for the perfect mission. If that happens, the numbers go down, not up.
- **The American campaign keeps the game's clocks.** So do the soldiers' own skills and the radio in ours (SPARE BATTERY and the like are about those).

**The doctrine's actions** are all back at the start of every mission: they were paid for in points, and THROUGH THE GAP has to be there when the Bunker
Line is. In a mission each works once, twice or three times (`uses` in script_doctrineData.lua), shown as dots on its button: once for what changes the fight,
two or three times for small things. Three are only orders and work any time: TANK, HERE!, TANK RIDERS, WHISTLE.

**How it is built:** script_warWaits.lua's header. The numbers go down where a mission's result is worked out (`W.pay`), for every player who was in it.
A clock already running in a save becomes the same share of the number, rounded up. One gap in co-op: what a teammate who is the game host uses in
a battle on another player's PC starts at its full number, that battle's result not yet taken off.

## What a bonus is worth

Your six and 2 friends against 14 Americans of a HARD mission, 60 seconds in the open, 60 to 80 fights a row in the real campaign code. You lose
about 3.6 of 6 without anything (3.45 measured, and the rows that do nothing average 3.8). Give or take 0.2, so only big differences mean anything.
The game sends its own reinforcements after the 14, in every row alike.

| Bonus | You lose | |
|---|---|---|
| 4 more friends | 1.6 | the strongest of all |
| sandbags (cover 55) | 1.9 | |
| 2 more friends | 2.1 | |
| 3 fewer Americans | 2.2 | |
| +45 health | 2.2 | |
| foxholes (cover 40) | 2.5 | |
| 20 s: no pins and half the damage | 2.6 | |
| +20 health, or +15 skill | 2.7 | |
| +10 skill | 2.9 | |
| damage dealt +20% | 3.0 | |
| damage taken -20%, or bursts half as long again | 3.1 | |
| half the wait between two shots | 3.3 | |
| +10 health, +5 skill, -10% damage, a quarter less wait, 25% more sight | 3.7 to 3.9 | nothing you would notice |
| 25 health back once, or 10 s of rapid fire | 3.8 to 3.9 | nothing |
| StG 44 for everybody; an MG 42 for the gunner | 3.7; 4.3 | nothing |
| pinned less often, or never | 3.7 to 4.3 | nothing: a pinned man lies low and is hit less |

What follows from it, and is in the steps already:

1. **No small numbers.** +20 health, +10 skill, a fifth less damage, half the wait: that or nothing.
2. **Men and cover are dear.** They stand far out on a branch, or work once a mission.
3. **"Can't be pinned" is for attacking,** never sold as protection. It gets men across open ground; it doesn't keep them alive.
4. **A gun alone is no reward.** With it comes skill, or something to do with it.
5. **Limits for one man, all steps together:** +40 health, +20 skill, a third less damage. Actions can go over it while they last.

It is open ground with nobody giving orders, so moving, flanking and the missions themselves are not in these numbers. Those steps are guesses until played.

**The first 16 general steps as built** (`WHAT=general`, 60 fights each, give or take 0.2): with none of them you lose 3.9 of 6. Their answer to all 28 points alone, 2 more
Americans, makes it 5.0. What is always on brings that back to 3.8, so on their own those steps only pay for the answer. Dug in as well (DIG IN): 1.7.
The actions are where the gain is. To look at again after the owner has played.

**The Americans answer.** 40 points of fighting steps save roughly half your losses. (Since 2026-12-28 every 10 up to 60, then every 25: 10 for the whole map.) So for every 10 points you have spent, a mission has 1 more American
(4 at 40 points; 1 American costs you about half a man), and the card says so. About a third to a half of what you built stays yours.

## Co-op

- **A doctrine works on its own player's men.** Everybody has the map of his own war with his own unit.
- **The two blue men on the map: the step helps the whole team.** Until 2026-12-29 four of each unit had them, picked by hand. The owner: "We need to check
  every perk to make sure they get the proper co-op icon". Now every step was held against its code; the list and its rule are M.TEAM in script_doctrineData.lua.
  "Everybody" and "every German" in a step's words mean teammates' men too (K.rest), and who brings what
  matters: Jäger mark the Americans, Fallschirmjäger show the gap in the mines, a Volkssturm tent feeds everybody, the SS keep a bunker quiet.
- **Two players with the same unit** don't add up: the same team step works once.
- **Points:** everybody gets the mission's points for his own war. The extra Americans go by the players' average.
- **The lobby card** shows a player's unit, his points and the last steps he has learned.
- Everything runs on the host's game; a teammate's action goes there as his command abilities do.

## In battle

The second page of the command abilities. Crossed swords at the right end of their row turn it: the actions the unit has learned stand where the abilities
were, drawn the same way, with a dot for each time one still works in this mission where an ability has its star. A click turns it back. 14 to 20 actions
are on a map; with 40 points a player has about 5 to 8 of them.

It was a DOCTRINE button that opened a panel of boxes with names in them, and the owner saw it in battle: "that looks super AI. That looks really ugly ... Doctrine
should be the 2 swords button, and when you click on it ... think of it as a second page of the command abilities. It's literally the same thing, but
simplified", "instead of showing the tier ... the three little dots for the charges". For the next thing in battle: use the game's own row, icons and letters
first, no panels of ours. The abilities make room with one line in two of the game's files (qm.toml germanSide-abilityRowIcons, -abilityRowButtons).

## Found on the way

- **SS, Brandenburgers and the British commandos are not harder to pin.** `G.applyGroup` and `G.makeCommando` write `pinResist` on the man, and the
  game's `buffUpdate` (urb_engine.lua ~26953) works it out anew from his buffs every second: 25 and 50 when he is made, 0 a second later
  (`PINS=1 lovec tools/doctrineFights`). In Classic too. It has to be a buff, as G.HOLD is. Not fixed: by the table above it would make them better at
  attacking, not harder to kill. The doctrine's own bonuses go into one lasting buff for the same reason.
- **Running faster did nothing in a campaign.** The game uses `moveBonus` in trench mode only, so GOOD BOOTS, THROUGH THE GAP and TWO GROUPS were words, and
  the tests only looked at the number on the man. script_doctrine.lua's infantryUpdate does it now for yours in a German war, and the tests time
  the run (`t.run` in stepsKit). For the next unit: measure what a step does on the field, never the field on the soldier.
- **A turret tank of yours never fires at a vehicle to its east** (game 1.0a, `vehicleVsVehicle`, urb_engine.lua ~36404): the turret's angle is kept as -90°, the
  target's as 270°, and they are compared as they are. Panzer IV, Panther, Tiger, Puma: 0 shots in 20 seconds at a Sherman 800 px away, with the angle put
  right 2. The enemy's face west and are fine, and so are guns and the StuG. Put right in script_doctrineKit.lua for a German war, and for everything else in
  Happi Fixes (script_tankDuel.lua, owner 2026-12-26; not released).
- **"No doubling penalty"** (german-campaign.md): the game's skillCreep, two men of one role and every American shoots 4 better. Real for the Wehrmacht since
  2026-12-26 (script_doctrineWehr.lua).
- **Battle conditions piled up after a lost mission** (since 0.23.0, solo only): the game takes their effects off after a win, so after a loss the next mission had
  them twice, and the Volkssturm 8 replacements, then 12. Fixed in menu_goButton (script_war.lua), checked in tests/volksStepsGame.
- **Three sector ribbons do nothing in a German war:** Festung Brest (49 to 51: the game's code gives its bonus with Vor Brest, 46 to 48), Aachen (55 to 57: it
  saves a day of the game's calendar, ours counts its own) and Ardennen (91 to 93: only on a second try at a mission, which a war never has).

## Building it, in this order

1. **The page and the points:** the tab, the map, the save, points for a mission won, the 16 general steps, the button in battle, and the command
   abilities' numbers (they work without any doctrine, so they can come first).
2. **The three units with a Bunker Line:** SS, Fallschirmjäger, Brandenburger. Done, and the Volkssturm before them.
3. **Wehrmacht, Volksgrenadier, Luftwaffe** (a radio man each): done. Then **Jäger and Feldgendarmerie,** the last two.
4. **Co-op:** each player's own map, the team steps, the lobby card. The save and the actions are made for it from step 1.

After each: the measured fights again with the real steps, and a run of the owner's.

**The honest doubt:** 340 steps are a lot to test, and about a third of them (hiding, climbing on tanks, prisoners in the campaign) are new
behaviour and not numbers. If one doesn't work out, another one takes its place; the map doesn't care.
