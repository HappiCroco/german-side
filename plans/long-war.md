# The longer the war, the more they bring

**Status (2026-12-28): built, not played, not committed.** `script_warForces.lua` (who, how many, guns), `script_warLong.lua` (vehicles, drop, Scouts,
MPs, Panzerfausts), `script_war.lua` `W.NEW_GUNS` (your new men). Tests: `tests/warLongGame`. **Now** = the version before it, counted in the real code
(14,000 Americans per row for the guns). One mission is one day. The longest war so far was at day 37.

**To try a late day:** on the missions page, in the console, `germanSide.war.tryDay(40)`. Today's three cards become those of day 40; the war's own day stays.

**Where it differs from the tables:**
- Paratroopers come only in Breakout, Counterattack, Blitz and Downed Pilot, Scouts only in Counterattack and Downed Pilot, once your squad is 2600 px out.
  The odds are for those missions. **Never behind a place you hold:** they came out behind the trench in a Rearguard for a day, right where your replacements walk
  in, and the owner's Volkssturm was "spawn camped to death" between two sides.
- **The Americans' blue smoke is gone from the war** (seven airbursts, 300 px round each; one man in twenty had some).
- **The game's own flank attack:** every American left alive when a mission is won is counted (`player.jagers`, cut to 15 when a save is loaded). Each mission has that
  many percent of a chance that up to so many come out 1200 px behind your foremost man, on no card and without a word. **It stays as it is** (the owner, after
  about twenty of them wiped out the Volkssturm: "keep it 20. I'm gonna kill them all"). From a trench at 1500 that is 300, where your replacements
  walk in; further forward they come out further forward too. A rematch, from the console on the missions page: `germanSide.war.revenge()`.
- **The card's own Scouts in a Rearguard** come round the top or the bottom end of the trench, 12 seconds after a warning.
- The certain officer is not there where the Americans come in groups (Rearguard, and the four units' own missions).
- Berlin stays as it was measured, on every day.
- Paratroopers and Scouts are part of the number on the card. Only what an HQ asks for comes on top.

**How hard it is** (12 HARD missions a number, two sets of dice, nobody giving orders, the Americans closing in): see the end.

Nothing is locked: every unit can come on day 1, only the odds change. The difficulty still decides how good a special man is.

## 0. Whose mission it is (2026-12-28, evening; wins over the tables of section 1)

The owner, with all units side by side: "it still feels like we're just engaging mostly 29th and Big Red 1 ... I feel like it should be reorganized." Every mission
has one **main force** now, named on its card (`script_warForces.lua` `W.MAIN`, the odds in `W.FORCE.main`). Each of yours has its twin over there.

| Main force | Your twin | Day 1-9 | 10-19 | 20-34 | 35-59 | 60+ | What it is |
|---|---|---|---|---|---|---|---|
| 29th Division | Wehrmacht | 40% | 36% | 30% | 24% | 20% | The normal fight; in France some bring a third Frenchmen |
| Big Red One | | 15% | 16% | 18% | 20% | 20% | Better shots, bursts |
| Replacements | Volksgrenadiers | 15% | 16% | 18% | 20% | 20% | A third more men, poor shots, old rifles |
| Airborne | Fallschirmjäger | 10% | 11% | 13% | 15% | 15% | Tough, fewer, some always jump where there is room |
| Rangers | SS | 5% | 7% | 10% | 12% | 15% | A third fewer, all of them Rangers |
| Scouts | Jäger | 5% | 6% | 8% | 9% | 10% | Fast, some always come from behind |
| Frenchies | Volkssturm | 10% | 8% | 3% | 0% | 0% | Half more men, half the health; only in France (Replacements elsewhere) |

**Three more since 2026-12-29** (the owner: "make more regiments ... Maybe even bring on the British and the fucking Canadians"; `script_warAllies.lua`, looks in
`script_allyLooks.lua`; the odds of all ten are there now, `W.FORCE.main`: the 29th's went down to 36, 30, 26, 24, 20%). A Highland regiment with a piper was the fourth for a day; the owner had it
taken out:

| Main force | Day 1-9 | 10-19 | 20-34 | 35-59 | 60+ | What it does | Drives in with it |
|---|---|---|---|---|---|---|---|
| British | 8% | 9% | 10% | 10% | 11% | The set-piece attack, as long as their officer stands (below) | Stuart, from day 20 a Sherman Firefly |
| Canadians | 6% | 7% | 8% | 9% | 10% | The nearest five charge every minute; two dice against being pinned, but losses shake them (below) | |
| 2nd Armored | 2% | 4% | 6% | 9% | 9% | Few men, submachine guns | A half-track with 4 of them, from day 20 a Sherman too |

**The Canadians' morale** (Urb's idea, the game's author, after 0.30.0; numbers in `W.ALLY.heart`): 75 of 100 where an American has 50; a near miss that would pin one
is rolled a second time against his morale (pins 6% instead of 50%; what a perk or an order holds down stays down). Each of them who dies takes 12 from those within 450 px,
and it comes back slowly: 1 every 3 s, from 10 s after the last loss. While more of yours than of them are within 600 px, +8 skill (Urb said XP, which does nothing for an
enemy). Simple squad on HARD, 54 fights each (`MAIN=canadian PLAY=1 lovec tests/fieldsGame`, `HEART=0` for the old ones): 5 won, 4 before, 10 against the 29th.

**The British set-piece attack** (after 0.31.0, the owner: "awesome go ahead"; numbers in `W.ALLY.guns`). The opposite of the Canadians: slow, by the book, and one man
runs it. Every mission of theirs has an officer, who keeps a little behind his foremost man. From second 35 on: one round 260 px in front of you, smoke 5 s later, after 11 s
4 to 6 shells that walk to where you stood, then six men behind them. None on EASY, once on NORMAL, 2 on HARD, 3 on the hardest two, once where you hold a trench, never in Silence the
Guns; every second time (55 s) only smoke. Pinned, he can't call the shells and they wait; dead, there is no smoke, no shell, and nobody is hard to pin any more. He
gives away where he stands while he directs. Simple squad on HARD, 36 fights: 14 won, 13 without the shells (`MAIN=british PLAY=1 KINDS="relief counter rearguard"
lovec tests/fieldsGame`, `BARRAGE=0`).

New vehicles for anybody late in the war: Stuart, half-track, M16 (four .50s), Firefly. Test: `tests/alliesGame`; pictures: tests/screens.lua STEPS=allies, `SET=regiments
lovec tools/elitePreview`. To try one: `germanSide.war.try(3, "canadian")`. Not done: British voices.

- A few Rangers or gunners can still be mixed into any of them. MPs guard HQs and bunkers. Commandos stay battle condition 56.
- The Air Corps (the Luftwaffe's twin) has no mission yet. The owner's idea: a bomber is down, its crew holds out at the wreck, Americans come for them.
- The nine missions of 2026-12-28 had been left off the lists for extra vehicles, drops and Scouts; they are on them now where it fits.
- **Berlin** is four blitzes, one after the other: 29th, Big Red One, Rangers, then Airborne with Rangers, gunners and two Shermans (`script_warBerlin.lua`).
- To try one: `germanSide.war.try(3, "airborne")` on the missions page. Test: `tests/forcesGame`; how hard: `MAIN=ranger PLAY=1 lovec tests/fieldsGame`.

## 0b. Consequences and co-op (2026-12-29, released in 0.30.0 with Co-op 1.21.0, not played by the owner before)

The owner: "I want to make sure that actions has consequence", and for co-op "extra units, extra vehicles, extra things". Alone and in co-op alike:

| What | Before | Now | Where |
|---|---|---|---|
| A command ability given back | 1 day | 5 days and their ground | `G.abilityBack.DAYS` |
| ASK FOR OTHERS | 1 day | 1, 2 or 3 days (50, 35, 15%); a drill for each, in co-op too | `W.ASK` |
| A doctrine step given back, RESET ALL STEPS | 1 day | the same | `Doc.giveBack` |
| NO HURRY (Jäger) | free, and 3 XP a press | free, and no XP | `script_warPages.lua` |
| Wins in a row | nothing | from the 3rd on, each: +1 skill, +2 health; every second one a man more; 6 steps at most. One lost: back to 0 | `W.STREAK` |

By how many players there are in a co-op battle (`W.TEAM`, `script_warLong.lua`). **No crowds** (the owner: "avoid massive infantry spam ... harder, but not
too hard ... more exciting"): 15% more men for each player past the first, at most 34 with two and 40 with three (`C.MORE`, `C.MOST`). Each is better by 5 skill
and 8 health a player, and tougher still when the ceiling cut some. A few Rangers or gunners always, and a drop or Scouts always where they fit. Fewer of
the computer's Germans beside you.

| Players (three at most) | 1 | 2 | 3 |
|---|---|---|---|
| More American vehicles, from day 1 | 0 | 1 | 2 |
| Tanks of our own where you go forward | 0 | 1 | 2 |

- 15% more for each player past the first: Rangers, gunners, an officer, a drop, Scouts behind you.
- The groups that attack a place you hold are one man bigger for each of them (`W.groupSize`).
- Escort and the units' own missions have no extra vehicles. The Paradrop neither.

**Every mission 4 to 6 minutes** (the owner, the same day: "4 to 5 minutes. Maybe even 6"), longer by more to do, never by waiting. Part of the card's
Americans is held back and comes as the answer to what you do, always said ten seconds before with its side (`W.F.keepBack`, `W.F.party`, `m.later`):
Silence the Guns (for each gun, then finish them), Demolition (after each blast), Surrounded (a second attack, from behind), Breakout (they close the gap
twice), Command Post (they want the tent back), Paradrop (two more lots), Downed Pilot (the way home cut twice). Escort has two barricades to clear.
Left as they were: Tank Hunt and Berlin (the owner likes them), Rearguard, Blitz, Counterattack, Bunker Line, Ambush, Roadblock, Take and Hold, House to House.
To time one: `TOUGH=1 PLAY=1 LEVEL=2 N=1 KINDS=demo lovec tests/fields2Game` (or tests/fieldsGame): a squad that can't fall and never stops to think, so a
player takes longer. It stacks six men in one place: House to House can stall for it (the game takes 5 off a man's close combat for each one near).

Three missions changed shape before that: Strongpoints (take three trenches, then keep them through 2 to 4 attacks), Supply Raid (the road home is cut, one man for
each crate; what is in the crates lies there to be used), Falling Back (a minute's stand halfway).

## 1. Units: how often a mission has them

| Unit | Now | Day 1-9 | 10-19 | 20-34 | 35-59 | 60+ |
|---|---|---|---|---|---|---|
| **Big Red One** (the whole mission is theirs) | 35% | 20% | 30% | 35% | 40% | 50% |
| **Rangers** | 30% | 10% | 20% | 30% | 40% | 50% |
| **Machine gunners** | 30% | 15% | 25% | 30% | 40% | 50% |
| **Officer** | 27% | 27% | 35% | 45% | 55% | 65% |
| **Paratroopers** dropping in | under 1% | 3% | 6% | 10% | 15% | 20% |
| **Scouts** behind you | under 1% | 3% | 5% | 8% | 12% | 15% |
| **Frenchies** (only while the front is in France) | never | 35% | 25% | 10% | 0% | 0% |
| **Military Police** at an HQ | never | always | always | always | always | always |
| **Military Police** in a Bunker Line | never | always | always | always | always | always |
| **British commandos** (battle condition only) | 4% | 4% | 4% | 4% | 4% | 4% |
| **Master Sniper** (battle condition only) | 4% | 4% | 4% | 4% | 4% | 4% |
| Plain 29th, no Rangers and no machine gunners | 26% | 61% | 42% | 32% | 22% | 12% |

- Today Rangers and machine gunners never come together. From now on they could.
- **The first 9 days get easier than today,** so that there is room to grow. That is on purpose.
- Paratroopers and Scouts need battle condition 53 or 54 today, and then a 1% chance for every American you kill. That is why you never see them.
- The officer is today's chance that at least one of 18 men is one. In a mission he still uses the game's own five orders. Ours are the next step in the plan.

- **Military Police guard a place, they never attack.** An HQ (Command Post too) and a Bunker Line are bases (your idea for the bunkers), so you know where
  you will meet them. With an HQ in 35% of the ordinary missions, that is about one mission in three.
- **Frenchies** come in Breakout, Rearguard, Counterattack and Blitz. In France means up to Brest (map 105); after that the war is in Germany.
  They fade out as the Rangers come in.

**Never in the war's missions:** Air Corps, replacements, medics, mortar teams, radio operators (except the one in an HQ).

## 2. Units: how many, and how good

How many of a mission's men are special. The example is a Counterattack:

| | EASY | NORMAL | HARD | UNFAIR | BRUTAL | MASTERS |
|---|---|---|---|---|---|---|
| Americans in all, 29th | 14 | 16 | 18 | 20 | 22 | 24 |
| Rangers among them | 2 | 2 | 3 | 3 | 4 | 5 |
| Or machine gunners | 2 | 2 | 3 | 3 | 4 | 5 |
| Bonus they get | none | a fifth | two fifths | three fifths | four fifths | all of it |

Proposed: one more Ranger or machine gunner from day 35, two more from day 60, and never more than half of the men.

**Military Police and Frenchies** (the MPs grow with the days, the Frenchies with the size of the mission):

| | Day 1-9 | 10-19 | 20-34 | 35-59 | 60+ |
|---|---|---|---|---|---|
| MPs at an HQ | 2 | 2 | 2 | 3 | 3 |
| MPs in a Bunker Line | 2 | 2 | 3 | 4 | 4 |
| Frenchies in a HARD Counterattack (18 men) | 6 | 6 | 6 | - | - |
| And how many more men come because of them | 3 | 3 | 3 | - | - |

- MPs take the place of riflemen, so no more Americans come. In a Bunker Line they stand in the two bunkers first, then in the trench.
- Frenchies are a third of the men. They are weak, so for every two of them one more comes: 21 men instead of 18, and the card says 21.

| Unit | How many come | Full bonus: health | Full bonus: aim |
|---|---|---|---|
| Big Red One | everybody | 0 | +10 |
| Rangers | 2 to 5 | +45 | +10 |
| Machine gunners | 2 to 5 | 0 | 0 |
| Paratroopers | 4 to 8 | +25 | +5 |
| Scouts | 4 to 8 | 0 | 0, but quick |
| Military Police | 2 to 4 | +50 | 0 |
| Frenchies | a third of the men | half of a rifleman's, on every level | 0, and half the morale |
| British commandos | 6 | +60 | +12, always in full |

The game gives its Military Police +100 health. On top of a mission's own health that is 200 and more, so I'd halve it: your own Feldgendarmen have +50 too.

## 3. Guns: what a plain 29th rifleman carries

| Gun | Now | Day 1-9 | 10-19 | 20-34 | 35-59 | 60+ |
|---|---|---|---|---|---|---|
| **Springfield** (bolt) | 87% | 87% | 74% | 57% | 35% | 13% |
| **M1 Garand** | 0% | 0% | 6% | 14% | 24% | 33% |
| **Carbines, M1941** and other semi-automatics | 6% | 6% | 8% | 12% | 16% | 21% |
| **Grease gun, Thompson** | 4% | 4% | 7% | 10% | 14% | 19% |
| **BAR** | 0% | 0% | 2% | 4% | 8% | 11% |
| **M1919 machine gun** | 2% | 2% | 2% | 2% | 2% | 2% |
| **Scoped rifle** | 1% | 1% | 1% | 1% | 1% | 1% |

It works like this: a man with a Springfield has a 15 / 35 / 60 / 85% chance to get something better. Of those, 45% get a Garand, 20% a carbine,
20% a submachine gun and 15% a BAR.

**What that means for a HARD Counterattack** (18 plain 29th men):

| | Day 1 | Day 20 | Day 60 |
|---|---|---|---|
| Springfields | 16 | 10 | 2 |
| Garands | 0 | 2 or 3 | 6 |
| Submachine guns | 1 | 2 | 3 or 4 |
| BARs | 0 | 1 | 2 |

## 4. Guns: the special units (the same every day)

| Unit | What they carry |
|---|---|
| **Big Red One** | 51% Garand, 29% submachine gun (grease gun, Thompson, Sten), 9% BAR, 2% M1919, 9% something else |
| **Rangers** | 60% Garand, 20% BAR, 20% Thompson |
| **Machine gunners** | 67% M1919, 33% BAR |
| **Paratroopers** | 25% Springfield, 25% submachine gun, 25% automatic carbine, 12.5% M1941, 12.5% M1919 |
| **Scouts** | At least 75% M1 carbine |
| **Military Police** | About 87% Thompson, the rest whatever a rifleman may have |
| **Frenchies** | About 78% Springfield, 4% automatic carbine, 2% M1917, the rest whatever a rifleman may have |
| **British commandos** | The leader has a Bren, the others a Sten; every third Sten is silenced |

They stay as they are: most of these are good guns already, and the Frenchies are meant to be poor. What changes is how often you meet them.
(The MPs' and the Frenchies' numbers are worked out from the game's code, the others above were counted.)

## 5. What else one of them may carry (today, and it stays)

| Thing | Each man | At least one among 18 men |
|---|---|---|
| Panzerfaust (their one-shot rocket) | 6% | 67% |
| Grenades | 4% | 53% |
| The game's own machine gunner | 2% | 33% |
| Bazooka | 2% | 30% |
| Mortar | 2% | 30% |
| Sniper | 1% | 17% |
| Anti-tank rifle | 1% | 17% |

## 6. Vehicles

**Now:** a Counterattack has 1 Sherman and a Blitz 2. Tank Hunt has 3 to 7 Shermans, Ambush 5 to 9 lorries, Turncoats 1 Sherman,
Berlin 2. The other missions against Americans have none, unless their HQ calls something or a battle condition brings it.

**Proposed,** on top of that, in Breakout, Rearguard, Counterattack and Blitz:

| | Now | Day 1-9 | 10-19 | 20-34 | 35-59 | 60+ |
|---|---|---|---|---|---|---|
| **An extra vehicle** | 0% | 0% | 20% | 30% | 45% | 60% |
| **And a second one** | 0% | 0% | 0% | 0% | 10% | 25% |

**Which one, when one comes:**

| Vehicle | 10-19 | 20-34 | 35-59 | 60+ |
|---|---|---|---|---|
| M20 armoured car | 50% | 25% | 15% | 10% |
| Greyhound | 40% | 25% | 20% | 15% |
| M10 tank destroyer | 10% | 30% | 30% | 25% |
| Sherman | 0% | 20% | 35% | 40% |
| Heavy tank | 0% | 0% | 0% | 10% |
| **So the first one is a tank or an M10 in** | **2% of missions** | **15%** | **29%** | **45%** |

- It is always on the card. No Jeeps, no half-tracks.
- The heavy tank looks like a Churchill, the only heavy picture the Allies have.

## 7. Their HQ

| | Now | Day 1-9 | 10-19 | 20-34 | 35-59 | 60+ |
|---|---|---|---|---|---|---|
| Ordinary missions with an HQ | 35% | 35% | 35% | 35% | 35% | 35% |
| Calls, EASY to MASTERS | 1 to 3 | 1 to 3 | 1 to 3 | 1 to 3 | one more, 3 at most | one more, 3 at most |

## 8. Aim and health: much less than today

| | Day 1 | 15 | 37 | 60 | 100 | 300 |
|---|---|---|---|---|---|---|
| Now: aim | 0 | +1 | +2 | +3 | +5 | +14 |
| Now: health | 0 | +2 | +5 | +8 | +13 | +40 |
| Proposed: aim | 0 | 0 | +1 | +1 | +2 | +5 |
| Proposed: health | 0 | +1 | +2 | +3 | +4 | +13 |

The better guns take its place. The game also gives every American up to +19 aim for your own squad's experience, and that stays.

## 9. Your side

| | Now | Day 1-9 | 10-19 | 20-34 | 35-59 | 60+ |
|---|---|---|---|---|---|---|
| A new Wehrmacht man brings a better gun | 0% | 0% | 15% | 30% | 45% | 60% |
| A new Volkssturm or Volksgrenadier man | 40% | 40% | 45% | 55% | 65% | 75% |
| The other six units | 100% | 100% | 100% | 100% | 100% | 100% |
| Panzerfausts for the squad when an extra vehicle is on the card | 0 | - | 1 | 2 | 2 | 3 |

A better gun for a Wehrmacht man would be an MP 40, a G43 or an StG 44. The other six units already get theirs with every man, so for them only the Panzerfausts are new.

## 10. The ground they take (the owner's idea, 2026-12-28)

A lost mission and a skipped day cost a fifth more ground every 10 days, twice as much at most. A win moves the front as it always did.

| | Day 1-9 | 10-19 | 20-29 | 30-39 | 40-49 | 50+ |
|---|---|---|---|---|---|---|
| A lost mission | 14 | 17 | 20 | 22 | 25 | 28 |
| A skipped day | 5 | 6 | 7 | 8 | 9 | 10 |

Only skipping, a new war is in Berlin after 47 days (65 before). When half of all wars reach Berlin, 300 simulated wars each, a card at random every day:

| Missions won | Volkssturm before | now | SS before | now |
|---|---|---|---|---|
| 50% | mission 61 | 41 | 105 | 52 |
| 60% | 87 | 52 | hardly ever | 74 |
| 70% | 151 | 71 | never | 137 |
| 80% | hardly ever | 118 | never | hardly ever |
| 90% | never | hardly ever | never | never |

In the code: `W.RAMP` in `script_war.lua`.

**A harder win pushes them back further** (the owner: "higher difficulty should give more rewards for sure"); the card says how much of the way to Berlin
(`W.PUSH`). A Breakout costs that much less ground, a Rearguard still moves nothing.

| Won on | EASY, NORMAL | HARD | UNFAIR | BRUTAL | MASTERS |
|---|---|---|---|---|---|
| Counterattack, Tank Hunt, Ambush | 8 | 12 | 16 | 20 | 24 |
| Blitz, Paradrop | 12 | 18 | 24 | 30 | 36 |
| Bunker Line | 15 | 23 | 30 | 38 | 45 |

## 11. The guns he can be promoted to (`script_warGuns.lua`, 2026-12-28)

| Role | Starts with | 1 | 2 | 3 |
|---|---|---|---|---|
| Rifleman | Kar98k | SVT-40 | G43 | FG 42 |
| Light rifleman | VG 1-5 | SVT-40 | FG 42 | StG 44 |
| Gunner | ZB 26 | MG 15 | MG 34 | MG 42 |
| Sniper | G98 | Scoped G43 | Scoped Kar98k | Scoped G33/40 |
| Scout | Shotgun | VG 1-5 | SVT-40 | FG 42 |
| Medic, Engineer, Sapper, Intelligence | his own | MP 40 | Beretta 38 | StG 44 |
| Officer | his own | MP 40 | G43 | StG 44 |
| Signaller | his own | MP 40 | Beretta 38 | G43 |
| Commando | his own | MP 40 | Beretta 38 | Silenced Sten |

A step that is no better than the gun in his hands is left out, and with the best of his path no gun is offered. Taking a role never costs him a better gun, except
for gunners and snipers.

## What I am unsure about

**Measured** (men lost of 6, on HARD; 12 missions with each set of dice; nobody gives orders and the Americans close in on you):

| Mission | Day 1 | 20 | 37 | 60 |
|---|---|---|---|---|
| Counterattack | 2.8 and 3.2 | 3.4 and 2.6 | 2.7 and 2.6 | 3.6 and 2.8 |
| Breakout | 2.6 | - | 3.0 | - |

- **It is no wall. It may be too little:** a late mission costs about as much as an early one here. The better men come in place of riflemen, so fewer come.
  You will meet other things, not more deaths. If it should also get harder, `W.SPECIAL`'s `worth` (how many riflemen a Ranger replaces) goes down first.
- **Military Police in the bunkers:** the Bunker Line wasn't measured with them.
- **The days** are easy to move: `W.STAGES` in `script_warForces.lua`. If most wars end by day 40, the last column is hardly ever seen.
- **A Roadblock can stall:** in one test run the Americans and your beaten men shot at each other out of your reach for 9 minutes. That has nothing to do with the days and isn't fixed.
  A Rearguard could do the same with the last three men pinned out there; it is over 3 minutes after the last group now.
