# New steps for the doctrine

**Status (2026-12-31): designed, not built, not measured.** The owner: "I would like to actually build some perks, extra perks for every unit, and unit specific perks as
well." 10 for everybody, 4 for each unit (one a branch): 46. Written away from the game's code; numbers are first proposals.

Each one hangs on a step that is there (`from`), so nothing on the map moves and no save loses anything. Kind: on = always, act = an action with its uses in a mission.
**A**: the mod does something like it already. **B**: close to it, needs trying out. **C**: needs a look at the game's code first.

## Everybody's (green circle)

| Step | From | Kind | Cost | What it does | |
|---|---|---|---|---|---|
| KNOW YOUR ENEMY | HARD LESSON | on | 3 | Beat a division 3 times in this war, and your men have +10 combat skill against it. | A |
| ROOM FOR MORE | DIG IN | on | 3 | With 3 or more of your men close together, DIG IN digs one trench for them, not foxholes. Friends near you get in too. | B |
| FOUND GUNS | FULL POCKETS | on | 3 | One dead American in ten leaves his gun: a Garand, a Thompson or a BAR. Anybody can take it. | B |
| BACK IN THE FIGHT | GOOD MEDIC | on | 3 | A man who is got back up has all of his health. | A |
| FALL BACK! | GOOD BOOTS | act 1 | 2 | For 10 seconds your men run twice as fast and can't be pinned, but only backwards. | B |
| MAKE IT COUNT | RAPID FIRE | act 1 | 3 | The next shot of each of your men hits. | A |
| SMOKED OUT | PANZERFAUST | on | 2 | Whoever gets out of a vehicle you knocked out is pinned for 10 seconds. | A |
| IN HIS MEMORY | DRILL | on | 3 | When a man of yours dies for good, the others share half of his experience. | A |
| WHO'S IN CHARGE? | SCOUT REPORT | on | 2 | An American officer is marked as soon as he is on the field. | A |
| ONCE AGAIN | RUNNER | act 1 | 4 | The last action you used in this mission has one use more. Not itself. | A |

ROOM FOR MORE (the trench is the owner's, 2026-12-31: "make a trench if there's like at least 3 soldiers of the player nearby ... instead of making 3 shell scrapes"):
- Your biggest group of 3 or more within about 200 px gets the trench, through the middle of them; they step into it and line up (script_positions.lua does that already).
  Anybody further off digs his foxhole as before. Fewer than 3 together: foxholes, for the friends beside you too.
- The game has the trench: `createMNB2Trench`, the one from the build bar, 200 px long, room for 4 or 5 men 45 px apart. (`createSuperTrench2` spans the whole field: too much.)
  To look up at home: what it needs to be called with, and whether it can lie on a slope, a road or beside a house. Where it can't: foxholes.
- One trench each time DIG IN is used. ONE MORE TIME makes it two in a mission.
- Better cover than a foxhole (40; the mod counts 65 and up as a trench), and foxholes alone took 3.6 men lost to 2.5, sandbags (55) to 1.9. So it costs 3, not 2, and has to be measured.
- It counts as a trench for TRENCH FIGHTERS (SS), TRENCH SWEEP and GUN IN THE TRENCH (Fallschirmjäger) and TRENCH LIFE (Luftwaffe).
- HARD LESSON's men still start in foxholes.

WHO'S IN CHARGE? is the answer to the British: their shells stop with their officer. SMOKED OUT is the one to the 2nd Armored's half-tracks.

## Wehrmacht

| Step | Branch, from | Kind | Cost | What it does | |
|---|---|---|---|---|---|
| NEXT HEDGE | BLITZ, FOLLOW ME! | on | 3 | In a Blitz, every quarter of the way brings back one use of FOLLOW ME! | A |
| PAIRS | THE SQUAD, BIG BROTHER | on | 3 | Two men with the same role near each other: +10 combat skill for both. | A |
| DANGER CLOSE | THE RADIO, KNOWN GROUND | on | 3 | Your barrages hurt your own men half as much, and pin every American they miss. | A |
| HULL DOWN | WITH THE TANKS, FIELD WORKSHOP | on | 3 | A tank of yours that has stood still for 10 seconds takes half the damage. | A |

PAIRS is made for their trait, TWO OF A KIND.

## Volkssturm

| Step | Branch, from | Kind | Cost | What it does | |
|---|---|---|---|---|---|
| BOTH AT ONCE | TANK HUNT, FROM THE CELLAR | on | 3 | A tank hit by two Panzerfausts within 10 seconds is a wreck, whichever it is. | A |
| CELLAR TO CELLAR | THE VILLAGE, SHORT WAY | act 1 | 4 | Your men in a house come out of another house you click, at most 800 px away. | B |
| ONE FOR THE ROAD | THE TENT, SOUP | on | 2 | Whoever waits by your tent for 15 seconds has +10 combat skill for the next minute. | A |
| BURNING STREET | BARRICADES, KITCHEN TABLES | act 1 | 3 | A line of fire where you click, for 20 seconds. Nobody walks through it. | C |

## Volksgrenadiers

| Step | Branch, from | Kind | Cost | What it does | |
|---|---|---|---|---|---|
| ROLLING START | BLITZ, RIFLES FOR ALL | on | 3 | In a Blitz, the first group of Americans you meet is pinned for 10 seconds. | A |
| TRADE-IN | NEW GUNS, FRESH CRATES | on | 3 | After every mission you win, one of your men gets the next better gun of his role. | A |
| FIRST BLOOD | NEW MEN, QUICK LEARNERS | on | 3 | A new man's first American down is worth a promotion. | A |
| SPLINTERS | DIVISION GUNS, GUN CREWS | on | 3 | Every shell of your guns and tanks pins the Americans near it for 5 seconds. | A |

## Jäger

| Step | Branch, from | Kind | Cost | What it does | |
|---|---|---|---|---|---|
| BOTH ENDS | AMBUSH, TRAFFIC JAM | on | 3 | When the last lorry of an Ambush burns too, everybody between is pinned for 15 seconds. | A |
| SPOTTER | SHARPSHOOTERS, LONG SHOT | on | 3 | With a man beside him, your sniper shoots twice as often. | A |
| HIT AND RUN | ON THE MOVE, SHOOT AND RUN | on | 3 | After he gets an American, a Jäger runs half as fast again for 5 seconds. | A |
| LONE WOLVES | FOREST, HEDGE | on | 3 | A Jäger with nobody within 200 px takes a quarter less damage and has +10 combat skill. | A |

LONE WOLVES is the opposite of NOT ALONE (Volksgrenadiers): the two units should be led differently.

## Feldgendarmerie

| Step | Branch, from | Kind | Cost | What it does | |
|---|---|---|---|---|---|
| WHERE'S YOUR RIFLE? | ROADBLOCK, YOU, STAY HERE | on | 3 | In a Roadblock, 1 in 3 of the men who stay gets an MP 40 or an MG 42. | A |
| WORD GETS AROUND | PRISONERS, WHITE FLAG | on | 3 | For every prisoner in a mission, the next gives himself up from 15% further away. | A |
| IMPOUNDED | THE ROAD, HALT! | on | 4 | The first American car or half-track you stop with HALT! is yours when its crew is dead. | C |
| KNOCKED FLAT | BIG MEN, ROOM TO ROOM | on | 3 | Whoever they hit from nearer than 300 px is pinned for 5 seconds. | A |

## Fallschirmjäger

| Step | Branch, from | Kind | Cost | What it does | |
|---|---|---|---|---|---|
| BLIND THE SLIT | BUNKER LINE, CHARGES | act 2 | 3 | Smoke on the bunker or house you click: nobody in it sees anything for 15 seconds. | B |
| FEET ON THE GROUND | PARADROP, SECOND PLANE | on | 3 | For a minute after they land: +15 combat skill and a third less damage. | A |
| BREAK THE RING | CUT OFF, LAST MAGAZINE | act 1 | 4 | Only with more Americans than men of yours within 600 px: all of those are pinned for 8 seconds. | A |
| TRACERS | MACHINE GUNS, COVERING FIRE | on | 3 | Whoever your gunner shoots at, the others hit a quarter more often. | A |

FEET ON THE GROUND counts for JUMP BEHIND IT and JUMP ANYWHERE too.

## Luftwaffe

| Step | Branch, from | Kind | Cost | What it does | |
|---|---|---|---|---|---|
| HIS WINGMAN | DOWNED PILOT, HE CAN SHOOT | on | 3 | A second pilot waits in a Downed Pilot. Bring both home for 2 points more. | B |
| LOW PASS | FRIENDS UP THERE, SECOND PASS | act 1 | 3 | A plane roars over at treetop height: every American near the spot you click is pinned for 8 seconds. | A |
| PUSH! | FLAK, SANDBAG RING | act 2 | 3 | The crew moves a Flak gun to the spot you click, 500 px at most. | B |
| ROOTED | STAND FAST, STEADY MEN | on | 3 | For every 10 seconds a man stands still, +5 combat skill, +15 at most. | A |

## Brandenburgers

| Step | Branch, from | Kind | Cost | What it does | |
|---|---|---|---|---|---|
| WRONG ENEMY | BUNKER LINE, ONE GUARD LESS | act 1 | 4 | For 10 seconds the Americans in the bunker or house you click shoot at their own. | C |
| PLANTED PAPERS | COMMAND POST, THEIR PLANS | on | 3 | Take an American HQ, and in the next mission those who come later come 30 seconds later. | A |
| HELMET ON A STICK | UNSEEN, WHAT WAS THAT? | act 2 | 3 | For 10 seconds the Americans near the spot you click shoot at it, not at you. | C |
| PARTING GIFT | GRENADES, BOOBY TRAPS | on | 2 | A man of yours who goes down leaves a grenade for the first American who comes close. | A |

## SS

| Step | Branch, from | Kind | Cost | What it does | |
|---|---|---|---|---|---|
| MORE FUEL | BUNKER LINE, FLAMETHROWER | on | 3 | FLAMETHROWER works twice in a mission, and Americans near the flames are pinned. | A |
| NOBODY IN CHARGE | COMMAND POST, FULL CRATES | on | 3 | As long as you hold an American HQ, every American has 10 combat skill less. | A |
| BLOOD UP | HARD MEN, HARD TO STOP | on | 3 | After he gets an American, a man takes a third less damage for 5 seconds. | A |
| SECOND MG 42 | HEAVY WEAPONS, MG 42 | on | 4 | A second man brings an MG 42 too, and +10 combat skill with it. | A |

## What to watch

- **More to choose, not more to have.** The points of a war (`M.CAP` and what the days and ranks add) stay as they are: 10 steps more in the green circle and 4 in the ring make
  a harder choice, not a stronger unit. All that can be learned goes from 188 points to about 230.
- **The limits for one man hold** (+40 health, +20 skill, a third less damage): PAIRS, ROOTED, LONE WOLVES, BLOOD UP and KNOW YOUR ENEMY all go through the same buffs.
- **Worth almost nothing alone, by the old measurements:** more shots (SPOTTER, SECOND MG 42). Measure these two before building.
- **Perhaps too strong:** MAKE IT COUNT (6 Americans at once?), ONCE AGAIN on a unit's best action, BREAK THE RING. Measure.
- **Fix this first: cover has no ceiling** (found with the owner, 2026-12-31, by reading the code, not tried). KEEP LOW (+15) and THICK WALLS (+20) are simply added
  (`savedByCover`, script_doctrine.lua). A house has cover 50: 85%. A manor or a bunker has 62 to 65: 97 to 100% against a gun without penetration, so bullets do nothing any
  more. Proposed: with all steps together never more than 85%. Cover that is better by itself stays as it is. The trench of ROOM FOR MORE falls under it too.
- **Co-op team sign** (`M.TEAM`): ROOM FOR MORE, FOUND GUNS, SMOKED OUT, WHO'S IN CHARGE?; ROLLING START, SPLINTERS; BOTH ENDS; WHERE'S YOUR RIFLE?, IMPOUNDED, KNOCKED FLAT; BLIND THE SLIT, BREAK
  THE RING, TRACERS; HIS WINGMAN, LOW PASS, PUSH!; WRONG ENEMY, PLANTED PAPERS, HELMET ON A STICK; NOBODY IN CHARGE; HULL DOWN; BURNING STREET.
- **The green circle** has 42 steps. If `lovec tools/doctrineMap` finds no room for 10 more, make `Doc.CIRCLE` bigger and lay the units out anew (`ALL=1 ONLY=units`).

## The order to build them in

1. Everybody's ten, the A steps first: every unit has something new at once.
2. The A steps of each unit, one unit after the other, each with its test (tests/<unit>StepsGame).
3. The B steps. Then the C steps, once the game's code has said whether they can be done.
