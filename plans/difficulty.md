# Difficulty that changes who you fight (plan, 2026-12-27)

**Status: step 1 is built (see "What we build").** The rest below is the first study, kept for its measurements. It is about the German war's missions, not Classic.
"Checked" means read in the code or measured. "Guess" means what it says. Line numbers are from today's working tree and game 1.0a.

## The owner's answers (2026-12-27, after reading this plan; they win over anything below)

- The plan "looks really, really interesting". But it makes some odd conclusions and plans more than this needs: **keep it simple.**
- **British commandos stay as they are,** through battle condition 56 only (the twin of the Brandenburgers, who also only come by
  condition). They are not part of the difficulty ladder.
- **The officer may call reinforcements.** Free riflemen past the card's number are fine. The complaint about jeeps and half-tracks
  was that nothing said where they came from; an HQ or an officer calling them in explains itself.
- **The paratroopers keep their save** (1 bullet in 5 does nothing). The Fallschirmjäger are not meant to have it.
- **"Okay with the numbers on the levels of difficulty. Masters is meant to be annoying."** Ask whether this means today's numbers
  (38 aim, 130 health on MASTERS) or the gentler ones proposed in part 4, before changing any.
- The six questions at the bottom were not answered one by one.

**Later the same day, before the building began:**

- **Nothing is locked behind difficulty.** "I don't think it makes any sense to lock unit types behind difficulty": the Big Red One, the
  29th and every special unit can come on EASY too. "If you find a Ranger on easy, it should still be doable because the Ranger
  doesn't have any of the benefit."
- **The point is new content for the campaign,** not a finer difficulty curve.

## What we build (this replaces the ladder in parts 4 and 6)

- **Who comes** goes by chance, on any level. **The level says** how good they are and how many: a unit's own bonus counts nothing on EASY,
  a fifth more with each level, and all of it on MASTERS.
- Today's six levels keep their numbers (aim, health, men). Where a unit is really better, fewer men come, and the card says the true number.
- The division stands on the card, the special unit is only a rumour in the briefing.

| Step | What | State |
|---|---|---|
| 1 | The Big Red One, Rangers, machine gunners (`script_warForces.lua`); no stray Air Corps or partisans; the Master Sniper kept | Built 2026-12-27, not played |
| 1b | The last stand in Berlin, its cuff title (better tiers, `W.TIER`), the cuff titles that did nothing, ribbons that survive a lost war, an ability given back for a day (`script_warBerlin.lua`) | Built 2026-12-28, not played |
| 2 | The officer with our three orders | Next |
| 3 | Scouts behind you, paratroopers from the sky | |
| 4 | Another division, if the Big Red One is noticed in play | |

To try one out, on the missions page in the console: `germanSide.war.try(6, "bro", "ranger")` (level 1 to 6; `"bro"` or `"29th"`; `"ranger"`,
`"gunner"` or nothing). It changes today's three cards.

## The short version

1. **The ladder is right, but don't stack it.** With every level keeping all the ones below, each MASTERS mission has the same
   crowd of everything. Better: a level opens new units, and every card draws a few of them.
2. **The number of men is what makes today's hard levels a wall,** more than aim or health. New units have to take the place of
   riflemen, not come on top of them.
3. **Commandos are far stronger than the rest.** Swapping four riflemen for them is worse than facing six more riflemen. Two is enough for MASTERS.
4. **Divisions are worth it if they fight differently.** Nobody can read a shoulder patch at this size. The Big Red One needs no new
   art. Nor does a green battalion.
5. **The 106th is the wrong green division for most of your war.** It fits only in the Ardennes, and most wars never get there.
6. **MASTERS hardly ever comes up** before day 100: 5% of Bunker Line cards, 3% of Paradrops, and never on any other mission.
7. **First clean the field.** The game still slips Air Corps men and French partisans into our missions, and special units lose their
   bonus on the hard levels.

## What I measured

The mod's own fight tool (`tools/doctrineFights`): your six recruits and 6 friends in the open against Americans who all come at once,
60 seconds, 40 fights a row. No doctrine, and nobody gives orders. A real mission is easier, because the first Americans you meet are 3 to 5.
So compare the rows, and don't read them as a mission. Give or take 0.3 men, from one set of dice.

**Today's six levels**

| Level | You lose, always 14 Americans | You lose, with today's 2 men more a level | Squad wiped out (second case) |
|---|---|---|---|
| EASY | 0.3 of 6 | 0.3 (14 men) | 0% |
| NORMAL | 0.7 | 0.9 (16) | 0% |
| HARD | 1.5 | 3.8 (18) | 30% |
| UNFAIR | 1.7 | 5.1 (20) | 62% |
| BRUTAL | 3.7 | 5.5 (22) | 75% |
| MASTERS | 4.4 | 5.7 (24) | 80% |

With the added men, the jump comes at HARD. From UNFAIR on, everything is about as deadly as everything else, so in this test the top three
levels hardly differ. That is the wall.

**What a unit is worth** (UNFAIR, 14 Americans, some of the riflemen swapped for a unit; bonuses given after the level's numbers)

| Instead of riflemen | You lose | One of them is worth about |
|---|---|---|
| nobody | 1.7 of 6 | 1 rifleman |
| 1 officer, with the game's own orders | 2.2 | not sure, too close to call |
| 3 machine gunners | 3.1 | 1.6 |
| 4 Rangers | 3.2 | 1.5 |
| 5 Big Red One | 3.6 | 1.5 |
| all 14 Big Red One | 4.6 | 1.3 |
| **4 British commandos** | **5.6** | **2.5 or more** |
| (2 more riflemen, for comparison) | 3.2 | |
| (4 more riflemen) | 4.3 | |

Scouts, paratroopers and our own officer's orders were not measured.

## 1. What is there already

### Three things to fix before anything else

**The field isn't all 29th.** Every American the game puts on a campaign map has a 1% chance to turn 6 to 12 of them into special
troops: a third of those times Air Corps, half paratroopers, the rest Rangers (`bcChecks.lua:636`). Later in the war French partisans and
replacements come the same way (628), and around Magdeburg (maps 300-319) the game turns every plain one into a partisan (674-701). Our
missions pick their men out of that crowd (`script_war.lua:859`). JABO WEATHER always brings an Air Corps squad (`bcChecks.lua:475`).
So the Air Corps you want out is in there today. Missions where they come in waves are clean.

**Special units lose their bonus.** `harden` (`script_war.lua:585`) lifts everyone to at least the level's numbers. A Ranger has 95 health,
and BRUTAL gives everybody 115, so there he is a rifleman in a nicer vest. The bonus has to come after `harden`. Commandos already do it
in that order, so on MASTERS they have 190 health and 50 aim, and more as the war goes on.

**Two more, from reading the code; I haven't seen them happen:**
- **Men and vehicles the card doesn't show.** If you stand still too long, the game sends its own counterattack, sometimes with a truck or
  a Sherman (`urb_engine.lua:28293-28379`). Our guard against extra vehicles only watches another part of the game (`script_war.lua:1010`).
- **The Master Sniper can be thrown away.** We look for him by `ace` (`script_war.lua:862`), but the game marks him `masterSniper`
  (`bcChecks.lua:616`), so that condition may bring nobody. If he does survive, `harden` cuts his aim.

### "Americans don't break anyway": true

In a campaign only your own men panic (`ai.lua:5836`; `script_morale.lua:69`). Two footnotes:
- They do step back. The campaign's brain pulls a man out when he is alone and in trouble (`urb_engine.lua:16764-16777`), behind smoke.
- They can be pinned. Rangers and commandos aren't harder to pin either: that number is wiped after a second (doctrine.md found it).

So in a war, what makes a unit special is its gun, aim, health, and where it comes from.

### Unit by unit

| Unit | What sets it apart | Works in a war now? | What it needs |
|---|---|---|---|
| **29th** | Springfields; about 1 in 7 has something better | Yes | Nothing |
| **Big Red One** | +10 aim; Garands, grease guns, Stens, a Thompson (`script_crowd.lua:78, 357`); own look | Look and guns yes, but only Classic sends them | Be sent |
| **Machine gunner** | M1919 or BAR (`script_crowd.lua:374`) | Yes. The "stop and set up" part is Classic only (450, 802), but the campaign's brain has its own for gunners | A look in play |
| **Officer** | Follow me, Hold the line, Concentrate fire (`script_usOfficers.lua:283`) | **No, and the game's own five orders run instead:** one is "Retreat", one brings free riflemen past the card's number (`urb_engine.lua:40636-40702`) | Open our orders to the war (`script_usOfficers.lua:41, 332`) |
| **Rangers** | +45 health, +10 aim, Garand, BAR or Thompson (`script_crowd.lua:383, 722`) | Partly. **In a war they still turn your artillery onto you:** 2% for each point of aim, so nearly always (`urb_engine.lua:42059`) | Bonus after `harden`, their guns, that trick off |
| **Scouts** | Carbines, fast, come in behind you, run off when shot at (`urb_engine.lua:44167, 13251, 20666`) | Partly. The game only sends as many as it has saved up in `player.jagers`; our smoke wall is Classic only (`script_blitz.lua:272`) | Our own spawn, our smoke |
| **Paratroopers** | +25 health, +5 aim, often submachine guns; 1 bullet in 5 does nothing | The drop works (`urb_engine.lua:14819`), but it brings a random 4 to 8 men. The save is Classic only (`script_usOfficers.lua:388`) | An exact number, bonus after `harden` |
| **Commandos** | +60 health, +12 aim, Sten and Bren, endless grenades (`script_crowd.lua:209, 557`) | Yes, by battle condition 56 | A gentler version |
| **Bazooka man** | Fires at vehicles | Partly: one rocket, reload is Classic only (`script_crowd.lua:784`) | Only matters if you have a tank |
| **Teams that move and cover** | `script_usTeams.lua` | Classic only | **Leave it there.** The campaign's brain has its own covering and flanking, and two brains fought each other before |

**Left out, as agreed:** mortarman, radio operator, intelligence officer, Air Corps. I'd add military police and French partisans.

**The medic: I'd leave him out too.** Most missions end when every American is down. A medic who puts them back on their feet makes the
last minute longer, not harder.

## 2. Which unit fits which mission

"Yes" is a good fit, "few" means one or two, "no" is a bad idea.

| Mission | Gunners | Officer | Rangers | Scouts behind you | Drop in front | Commandos |
|---|---|---|---|---|---|---|
| **Breakout** | yes | yes | yes | **no** (yours) | yes | yes |
| **Rearguard** | few, they like to stay back | yes, "Follow me!" at a trench | yes, last group | yes | no, they come in groups already | yes, last group |
| **Counterattack** | yes | yes | yes | yes | yes | yes |
| **Bunker Line** | **best here:** in the bunkers | in the trench | in the trench | few | behind the line only | few, you are alone |
| **Command Post** | at the tent | **best here:** it is his HQ | the guard | few | no | yes |
| **Blitz** | yes | yes | yes | no, your company comes up from there | yes | yes |
| **Paradrop** | few | yes | yes | **no** (yours) | no, you are the drop | few |
| **Tank Hunt** | no | no | one with each tank | few | no | no |
| **Ambush** | in a lorry | in a lorry | a lorry full of them | no | no | after the lorries, as condition 56 does |
| **Roadblock** | few | yes | yes | no, your beaten men run home that way | no | last group |
| **Downed Pilot** | few | few | yes | **best here:** between you and home | near the pilot, once you have him | yes |
| **Uneasy Alliance** | no | no | no | no | no | no: the enemy is German |
| **Turncoats** | few | yes | few | no | no | no |

The Bunker Line, Command Post and Tank Hunt are hard by their layout. I'd give them one unit fewer than the level says.

## 3. Divisions

### What you can see at 35 pixels

I looked at the mod's own preview pictures. Helmet colour, a light or dark jacket, a big pack or vest, a beret and a white helmet all read. The
medic's cross reads because it fills his helmet. Shoulder patches don't: the 29th's and Big Red One's elite kits differ by a patch, and at game
size they are the same man.

So a division has to show itself by **how it fights, its guns, how many men come, and what drives with it,** then by a helmet or
jacket. A new patch on a rifleman isn't worth GPT's time or yours.

### The candidates

The history is from memory, not looked up. Check a date before it goes into a text.

| Division | How it would play | Where it fits | New art | Verdict |
|---|---|---|---|---|
| **29th** | The baseline | Everywhere: the game's own campaign follows them | None | Half or more of all cards |
| **1st, Big Red One** | Fewer men, better shots, bursts that pin you | Normandy, Aachen, Hürtgen, Ardennes, the Rhine | None, a hover card at most | **First** |
| **Green battalion** (106th in the Ardennes) | A third more men, poor shots, Springfields only | Anywhere as fresh replacements; the 106th only on maps 185-215 | None: the replacement uniform exists (`script_look.lua:374`) | **Second** |
| **2nd Armored, Hell on Wheels** | A third fewer riflemen, one more Sherman or a half-track, said on the card | Normandy, Aachen, the Roer, Ardennes, Magdeburg | None to start | **Third** |
| **101st Airborne** | Submachine guns, tough, some drop in | Hedgerows (5-24) and Ardennes (185-215) | None: the para look exists. Card suits on the helmet would read, if you want art | Fourth |
| **28th, Bloody Bucket** | Stubborn, BARs, doesn't step back | St-Lô, Vire, Hürtgen, Ardennes | A red keystone on the helmet | Last, or never |

**Against the 106th as such.** It reached the front in December 1944 and lost two of its three regiments within about ten days. That is 31 of
your 331 maps. A war starts at map 10 and a lost mission moves it 14, so you need a dozen losses to get there. "A green battalion" gives
the same fight everywhere, and in the Ardennes the card can call it the 106th.

**Against the 28th.** Without a behaviour of its own it is a 29th with more BARs. Bazookas only matter when you have a tank, so in
Counterattack and Blitz. Build it only if "never steps back" turns out to be fun.

**Against the 2nd Armored in every mission.** Several units have few answers to a tank. I'd keep it to Counterattack, Blitz, Tank Hunt and
Rearguard, and every vehicle has to be on the card: your own rule.

**By front, not by date.** Your war can run to the year 2000, so dates stop meaning anything. The map number always does.

### If GPT draws something

The way in exists; the medic and mortarman came through it (`plans/medic-mortarman-brief.md`).

1. We write a brief like that one: what it is, what must read at x1, and the drawing rules.
2. GPT delivers one Lua file with a function for each look, which changes a copy of the plain rifleman. `script_jobLooks.lua` is the example.
3. `G.jobLook` (`script_look.lua:583`) puts it into all 45 or so poses. `lovec tools/elitePreview` shows it at game size.
4. The man wears it by a mark, as commandos do, not by the game's unit tag. **For the green battalion this matters:** the replacement
   uniform's own tag makes the game use an older brain for him (`ai.lua:6480`).

For each division that is one look (standing, lying, crouching, dead) and at most one hover card. Nothing gets drawn until you ask for it.

## 4. Balance

### Riflemen are the money

A mission has a strength, counted in riflemen. A special man costs what he is worth. So a card with Rangers shows fewer Americans, and its
number stays honest, because everyone who will come is in it: Scouts and paratroopers too.

| Unit | Costs, in riflemen |
|---|---|
| Officer | 1 (guess) |
| Big Red One, machine gunner, Ranger | 1.5 |
| Paratrooper, Scout | 1.5 (guess) |
| Commando, the gentler one | 2 (guess; today's is 2.5 or more) |
| Green rifleman | 0.7 (guess) |

**At most half the strength goes into special units.** The rest are riflemen. That is your own rule from Classic: you need several targets, so
that somebody on your side can fire back. A whole Big Red One mission is the exception, since there they are the riflemen.

### The levels

(Not what we build: the owner wants nothing locked behind a level, and today's numbers stay.)

| Level | Aim / health today | Proposed | Strength over the mission's base (today) | Units drawn |
|---|---|---|---|---|
| EASY | 16 / 80 | 16 / 80 | +0 (0) | none |
| NORMAL | 21 / 90 | 21 / 90 | +1 (2) | none |
| HARD | 26 / 100 | 24 / 95 | +2 (4) | 1: a Big Red One squad |
| UNFAIR | 30 / 100 | 26 / 100 | +3 (6) | 2: now also gunners, an officer |
| BRUTAL | 34 / 115 | 28 / 100 | +4 (8) | 3: now also Rangers, Scouts |
| MASTERS | 38 / 130 | 30 / 100 | +5 (10) | 4: now also commandos, a drop |

**A card always has something its own level opened,** and draws the rest from below. So BRUTAL always means Rangers or Scouts, but you don't know
which, or what else.

**One surprise a mission:** Scouts behind you, or a drop, or commandos hunting you. Never two at once.

**An example,** a MASTERS Counterattack on day 1: strength 19. Two commandos (4), two gunners (3), an officer (1), a Ranger (1.5), nine or ten
riflemen. That is 15 or 16 men where today's card has 24, and they are three kinds of trouble instead of one.

**Why not leave aim and health alone?** HARD and UNFAIR came out the same with the same number of men, so aim alone does little there. From
BRUTAL on, aim and health together double your losses. That part is what the units should carry.

### What else pulls on it

- **The doctrine's answer:** one American more for every 10 points. Keep it, always as plain riflemen. The Jäger's BADGES FIRST gets
  better by itself, since it marks officers and gunners.
- **The long war** (`script_warYears.lua:13`): up to +14 aim, +40 health, 10 men. On top of units that is too much. I'd halve the aim and
  health when the units are in, and look again after a long war.
- **THE RED BERETS (condition 56):** its six commandos take the place of all the level's units. The gentler commando goes for both:
  +30 health and +8 aim instead of +60 and +12, and three grenades, not endless ones.
- **SCREAMING EAGLES and SCOUTS BEHIND US (53, 54):** the level then doesn't draw the same thing again.
- **BLESSED CLOUDS (13):** no drop. Those men come on foot from the front, so the card's number still holds.
- **Rewards stay:** points and XP go by the level, as built today.

### How often the hard levels come

Worked out from today's code, before day 100:

| Mission's own levels | HARD | UNFAIR | BRUTAL | MASTERS |
|---|---|---|---|---|
| Breakout (1-2) | 10% | 5% | 0 | 0 |
| Rearguard (1-3) | 33% | 7% | 3% | 0 |
| Counterattack, Blitz, the four units' own (2-3) | 45% | 10% | 5% | 0 |
| Command Post (3) | 80% | 10% | 10% | 0 |
| Bunker Line (3-4) | 40% | 45% | 10% | 5% |
| Paradrop (2-4) | 30% | 33% | 7% | 3% |

Only Fallschirmjäger, SS and Brandenburgers can see MASTERS at all. If it is to be the showpiece, every unit needs a way to it. My proposal: about one
day in five, one of the three cards is BRUTAL or MASTERS, whatever mission it is. The other two stay as they are, so nobody is forced.

## 5. Co-op, saves, older versions

**Don't store the division, work it out.** Mission, map, level and friends are on every card already. The same four always give the same
division and units, on every PC. So:

- Cards already on offer in a save get a division at once, with nothing to convert.
- The co-op mod needs no change. It passes on a fixed list of fields and would silently drop a new one (`coop_operations.lua:403`,
  `script_coopWar.lua:169`).
- The price: when we change the tables in an update, a card on offer may change its division. Nobody will mind.

**A battle under way** when the update comes stays as it is. Surprises only happen if the plan was written when the field was made.

**More players:** 30% more Americans each, as now. The units grow with the strength, but commandos stay at two, three from three players on.
The Scouts pick one player's back, not everyone's. The co-op Paradrop builds its Americans in a place of its own
(`script_coopWar.lua:268`), so the units have to go in there too.

**A teammate sees them:** Big Red One, officers and commandos already show in co-op Classic. Scouts, a drop and an officer in a co-op war
need a look in two real windows.

**Older versions:** 0.28.1 knows four levels. A save with a BRUTAL or MASTERS card opened there will probably stop with an error on the
missions page. That comes with today's six levels, not with this plan. I'd only say it in the release notes. In co-op, everyone needs the same version.

## 6. Building it, one evening of play at a time

(The old order; the steps we follow are in "What we build" at the top.)

Each step is playable by itself. If one isn't fun, we stop there and lose nothing. A test switch to force a level and a division comes with step 1:
nobody can wait for a 5% card.

| Step | What | What to look for when you play |
|---|---|---|
| **1. A clean field** | Only 29th; no Air Corps or partisans; bonuses after `harden`; the Master Sniper kept; no vehicles that aren't on the card | Nothing looks new. Are the numbers on the card right? |
| **2. Gentler numbers** | The table in part 4, still without units | Is BRUTAL hard but winnable now? It should feel a little too easy: the units come next |
| **3. The Big Red One** | Whole missions of them, a squad on HARD, the division on the card (a mock-up first) | Do you notice them before you read it? Do the bursts pin you? |
| **4. Gunners and the officer** | UNFAIR, with our three orders and not the game's five | Does killing the officer feel worth it? |
| **5. Rangers** | BRUTAL, without the artillery trick | Do they feel like the SS from the other side? |
| **6. Scouts** | BRUTAL, behind you, with smoke. Start with Downed Pilot and Counterattack | Surprise, or cheap shot? |
| **7. Commandos and the drop** | MASTERS, one of the two | Can a good squad with a doctrine win about one in three? |
| **8. A green battalion** | More men, poor shots | Fun, or only longer? |
| **9. 2nd Armored** | A tank more, fewer men | Which units have no answer to it? |
| **10. 101st, maybe the 28th** | Only if 8 and 9 were worth it | |

**In the code** this is one new file: it works out a card's division and units, and dresses each man right after `harden`. `harden` runs in
six places in our missions (`script_war.lua:875, 1127, 1170`, `script_warMissions.lua:40`, `script_warAlliance.lua:183, 189`) and one in the
co-op (`script_coopWar.lua:287`). All but the Alliance's two go through it.

**After every step** I'd run the fight tool again with the new numbers, and the war and co-op tests. Release after 3, after 5 and after 7.

## The case against all of it

- **You may not notice who is shooting.** If Rangers in the open die like riflemen, all this work is a change in numbers. That is why the Big Red
  One comes first: if you can't feel them, stop and rethink before building the other seven steps.
- **Fewer men can feel emptier.** 15 dangerous Americans may be less fun than 24 plain ones. If so, raise the strength, not the aim.
- **Surprises are only fun when you can answer them.** Scouts throw smoke, a drop hangs in the air for some seconds. Commandos have no
  such warning, so they get the line condition 56 already has: "The red berets are coming for you!"
- **My numbers come from open ground,** recruits and one set of dice. They say which unit is stronger, not how a mission will feel.

## Questions for you

1. **Draw units, or stack them all?** I say draw: a level opens units and a card picks some. MASTERS stays unpredictable.
2. **Fewer men on the hard levels?** I say yes: about 15 on a MASTERS Counterattack instead of 24, because each one is worth more.
3. **What does the card tell you?** I say the division and the honest number on the card, one hint in the briefing ("Prisoners talk about
   Rangers"), and never a word about Scouts or a drop.
4. **The medic?** I say leave him out: he makes the end of a mission longer, not harder.
5. **A green battalion everywhere, called the 106th only in the Ardennes?** I say yes. The 106th alone would hardly ever show up.
6. **One BRUTAL or MASTERS card about every fifth day, for every unit?** I say yes. Otherwise six of your nine units never see MASTERS
   before day 100.
