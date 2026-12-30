# The Americans in Classic: smarter, a little fewer (plan, 2026-12-25)

**Status: all five steps are built and released in 0.24.0 (2026-12-26), after a night of the owner's own matches (below).**
Every number is a first guess, to be tuned after playing.

## Where steps 2 to 5 stand (2026-12-26)

| Step | Where | Numbers |
|---|---|---|
| 2, medic, mortarman, radio operator | script_usMen.lua, looks in script_jobLooks.lua | G.MEDIC, G.MORTARMAN, G.RADIO_OP |
| 3, teams | script_usTeams.lua | G.TEAMS |
| 4, headquarters | script_usHq.lua; the intelligence officer's questions: script_usOfficers.lua G.ASK | G.HQ |
| 5, air superiority | script_usHq.lua | G.SKY |

**Not as planned:**
- **The medic and the mortarman are drawn by GPT** (script_jobLooks.lua, from plans/medic-mortarman-brief.md; in since 2026-12-26).
  I had drawn all three men; the owner had never asked for it, and mine are out. The radio operator is a plain GI with the
  game's own radio pack. The job stands on the hover card. Without script_jobLooks.lua the medic falls back to a red cross armband.
- **No mortar pit.** The game's can't be blown up, and that is why the owner threw their trenches out.
- **The medic saves men too.** In 56 real waves he had about one wounded man to help in every ten: a bullet mostly kills outright. So with
  him near, one man in three who would be dead is wounded, each man once (G.MEDIC.saves). You still get the kill.
- **Teams start bounding 650 px out,** not on the whole way in, and near misses don't stop the half that sprints. The first version made
  the Americans weaker: gathering 950 px out and bounding from there, they were shot one by one.
- **American air superiority says so** when it begins and ends, one line each: it stops your buttons, so you have to know.

**How much harder** (tests/usSideFights; 20 Wehrmacht in the open, MODE=old without steps 2 and 3, MODE=all with them):

| Battle | You lose without | With |
|---|---|---|
| 3 waves of 5 Americans (teams only) | 11.4 of 20 | 12.4 |
| 2 waves of 8 | 13.7 of 20 | 16.3 |
| 24 of the game's own waves against 30 men who can't die (SOAK) | 100% damage taken | 112% |

One battle differs a lot from the next (6 to 15 lost in the same one), so these are rough. If it is too hard: G.TEAMS.nerve = 0 first (a
near miss stops a sprint: about 10 of 20 instead of 12), then G.TEAMS.from (wave 15).

**Co-op** (mnb-coop's tests/screentest/pairUsSide.lua, two real windows): a teammate sees all of it, the men with a job get no twin in "Defend
the middle", and the TP of a plane turned back go to the player who paid (that needs co-op 1.17.0: wallet.seat).

**Not tried:** a long match played by a person, more than two players, the headquarters with Wayfinder or TrueSight.

## After the owner's first match (2026-12-26, a save from before the steps, waves 138 to 157)

**The rule behind it all: never take the retreats away.** A player lives on prisoners and Beute; the 1 TP a wave "is literally not
enough to upkeep the strength of the US" (owner). Anything that keeps Americans from breaking takes TP from the player.
- **Hold fast made whole crowds unbreakable,** and so did a Ranger near by. Now it only makes them hard to pin; they break like
  anyone (G.HOLD), and "Follow me!" gives no morale. Men who ran in a fight with an officer: 0.6 before, 1.9 now, 2.2 without one.
  No test had shown it: the headless game ran without the two patches that let Americans panic (tests/panicPatch.lua has them now).
  In the owner's own save (wave 138, 31 men against 55 Americans, 39 of them piled up out of reach; 3 minutes, three runs each) 61
  broke and ran instead of 47, +26 TP instead of +22: more men run, but it wasn't the whole reason they ran dry.
- **Half of it was still too much** (the owner's next match, the same night: "way too tanky with morale ... they don't retreat as often
  as it was before"). The men beside a Ranger and the Air Corps still took half the morale loss, and against SS a Ranger comes with
  nearly every wave. In the same save, three runs of 2.5 minutes, 141 men ran in the released 0.23.5, 98 with it, 180 and 186 without it (without
  the teams 136, without "Hold the line!" 90). Gone altogether; what it does was only ever compared with the day before, never with
  the released version: do that first.
- **One shout held a whole crowd** (owner, with a picture of some 28 men holding fast: "how does a first lieutenant do this?"). An order
  took everybody within 480 px of him. Now it is the nearest men, by rank: 6 for a Second Lieutenant, 8 for a First, 2 more a rank
  (G.ORDERS men, menPerRank; G.menOf), for all three orders, and "Hold the line!" comes once a minute at most, as in 0.23.5 (it was every
  20 s or so).
- **Every prisoner pays 2 TP** (owner: "some give 1 TP and others give 2"): it was 1, and 2 for the medic, mortarman and radio operator.
  The intelligence officer still pays 5, a Beute crate 1.
- **Flamethrowers stay as the game has them.** Taken from the Americans for an hour, then given back (owner: "I'm
  actually in peace with the flamethrower because I can do the same thing"). Their blitz is still not on our list; an ordinary man has
  one now and then, at wave 140 118 of 20,000.
- **Americans get stuck at fire,** in the released version as well: every time burning ground hurts one the game sends him 500 px back
  (urb_engine.lua ~27190). 0 of 48 got past a wide fire in 45 s, 47 without one; your own men walk through. Not changed: asked the owner.
- **The Feld are back** (owner, the message before), with the owner's own formula (steps.md, 2026-12-24's entry: one die of 10% + 5% for every
  further man, a second if it brings one, half as many vehicles as men). Before it, one roll for
  all of them (5% + 2% a further man) was a vehicle in 14 waves for two men waiting; three of the five in the owner's save still had theirs.
- **Everybody rushed at once.** Two teams at a time now, 6 s apart, the others stand off and shoot, and a near miss stops a sprint
  again (G.TEAMS rushing, rushGap, nerve).
- **Rockets into the hedge.** The game's bazooka has no nearest distance, and a man at a hedge's edge is seen from afar. No launcher at a
  man in or by a bush, none and no Molotov within 300 px (script_build.lua G.NO_ROCKET; tests/hedgeFight: 14 rockets a minute before, 0 now).
- **The mortarman shelled men in a hedge** from 700 px off without seeing them, and most likely killed the owner's Kraus so. Now he picks
  somebody they do see, or waits (script_build.lua G.mortarTarget, tests/hedgeFight). What can still kill a man in a hedge: a strafe, or a
  tank shell or rocket meant for somebody standing close behind it.
- **The Flak couldn't be put where it helps:** the game wants it within 1000 px of the foremost man the enemy sees. Near any man of
  yours will do now (script_flak.lua G.gunNearMan, 300 px).
- **The Flak only worked in front of the men,** which is backwards ("have you ever seen flak in the front lines to take down planes?"): 1
  strafe in 10 stopped from behind them, and 1 rocket run in 10 from beside them. Now every gun within 6000 px of the
  place under attack opens up 2 s before the plane's first shot, wherever it stands.
- **The Flak hardly ever fired in a real battle at all.** After every burst at infantry the game has a gun pause, up to 20 s; the Flak took that
  for reloading and let the plane go. In the owner's save a Flakpanzer fired at none of 11 planes, a Flak 38 at 6. A plane comes first now, and
  both fire at every one. No test had infantry in front of the guns. From behind the line a Flak 38 stops 57%, two of them 82%, a
  Flakpanzer 65% (TABLE=1 lovec tests/flakGame).
- **Your own officers gave no orders at all since step 1.** Their list (reinforcements, steadying, all-round defence: script_ranks.lua)
  was called G.ORDERS, and script_usOfficers.lua put the American one over it. It is G.OWN_ORDERS now, and tests/orders lets
  60 men fall beside an officer in the full game and counts all three. The match was played without them.
- **Cam nets are the answer to the men behind the line** (the same day, after 0.24.0, not released yet; owner: "camnets are really useless"):
  the radio operator, the mortarman, the intelligence officer and the actionable intel can't get at men under a net while it
  stands (script_camNets.lua, steps.md's last entry). This changes step 4: the officer's questions no longer give netted men away.
- **Help for the player, the owner's own ideas:** groups line up in a trench, "Stellung beziehen!" and "Waffenausgabe" (steps.md 34).
- **Not done, on purpose:** the owner found it "a lot of changes" and the mod "really harder". No cap on whom an officer leads (30 men
  in that match) and none on the crowd, which grows with every SS man (2.2 each) however many Americans are still alive. Offered.

## Where step 1 stands (2026-12-25, night; nothing committed or released)

Done: script_usOfficers.lua (orders, hold fast, Rangers lead the way, airborne save, Air Corps, intelligence officer), the crowd at
85% with one Big Red One in four, 15% smaller blitzes led by an officer, the certain first blitz, the intelligence officer's look
(`usIntel` in script_look.lua; `lovec tools/elitePreview`).

**An officer changes a fight.** Attackers only fire standing still (`moving == 0`, ai.lua:7120) and hardly ever do, so at first his
orders changed nothing. Now every order ends with men who stop and shoot, and in a charge half of them cover the others
(G.standAndFire). Measured with `lovec tests/officerFights` (90 s, 8 fights of each a seed; 14 of yours in the open):

| Against | Seeds | You lose without his orders | With them |
|---|---|---|---|
| 4 GIs and the officer | 3 | 4.0 | 6.9 |
| 6 GIs and the officer | 3 | 8.7 | 11.6 |
| 8 GIs and the officer | 6 | 11.6 | 13.4 |

If that turns out too hard: G.ORDERS.stand, cover and arrive (how long they stand and shoot), then the game's "tactical" they get with it.

**The Big Red One** (owner, the same night: only "a reskin of the 29") have guns of their own (G.BRO_GUNS: 4 in 10 a Garand, 2 a
grease gun, 2 a Sten, 1 a Thompson, 1 a carbine) and +10 combat skill. What their bursts do is pin ("it keeps the guys pinned
down", above all in the open): 6 of them pin your 14 men 24% of the time, 6 of the 29th 8%, and kill 6.8 instead of 5.4
(MEN=bro, MEN=29; 32 fights each). Tried and left out: submachine gunners who rush in; half the bursts, less pinning.

**Co-op,** in two real windows (mnb-coop's tests/screentest/pairOfficers.lua): a teammate sees and hears all of it. Found there: the
co-op copies every man of a wave who has no side yet, so "Defend the middle" had two intelligence officers, one of them walking into
your line; he has his side from the start now, and a blitz's officer has the blitz's. The orders' countdowns stay with the host
(G.ORDER_FIELDS; about 2 KB/s less while orders run).

**Not tried:** a long match, and more than two players.

## The idea

Every new danger has a man or a place behind it that you can go after. Without that, harder only means more things you can't
do anything about.

**What the owner changed:** the first draft cut the crowd in half. He said no: "you need multiple targets so that at least one
of the soldiers has a chance to fire back", or the few that are left draw all the fire and their morale tanks. So about 15%
fewer, and smarter. More 29th than Big Red One ("they're extras, but they're still less than the 29"). Officers who do something:
"I never seen a moment where the officer did something that changed the tide". No airborne save for your Fallschirmjäger: a
gamble on a man you can't be sure of isn't what you buy a unit for.

## What was wrong

- **Every extra man was Big Red One.** Our crowd rule adds one American per 3 men you have above 12, every wave, and all of them
  were Big Red One. The game's own wave is 1 man until wave 10 and 5 or 6 from wave 90, so they outnumbered the 29th.
- **Officers waste their orders.** When one of his men falls, an officer gives one of five orders at random. One is "retreat", one
  brings free riflemen (more spam), and "focus fire" never works, because of a bug in the game. "Hold fast", on an attacker,
  only gives a little aim when his friends are in cover.
- **They walk in alone.** In Classic the attackers' brain is very simple: if a buddy is ahead, walk forward 100 to 600 px,
  otherwise take cover.
- **Their support comes from nowhere.** Planes and shells arrive with the wave. There is no radio man to shoot.
- **Rangers do the intelligence man's job.** A Ranger near your line has about an 80% chance to turn your artillery onto your own
  men, and nothing tells you it was him.

## Step 1: officers who matter

| Who | What changes |
|---|---|
| **The crowd** | 15% fewer (17 extra men at most, not 20). Three out of four are 29th, one is Big Red One, with Garands, grease guns, Stens and better aim. |
| **Blitzes** | 15% fewer men, but every infantry blitz comes with an officer. None is certain (until 2026-12-27 the first came between waves 12 and 15). |
| **Officers** | More of them: one often comes with a big army's extra men, two at a time at most (more in a blitz). Three orders of our own in place of the game's five random ones, below. |
| **Rangers** | They no longer turn your artillery. ("Rangers lead the way", steadier men round a Ranger, is gone since 2026-12-26: above.) |
| **Paratroopers** | The campaign's airborne save: one bullet in five that should hit does nothing, "All The Way!!" (our odds; the campaign's are 10%, and 10 more for each war won). Not shells, not tanks. Not your Fallschirmjäger. |
| **Intelligence officer** | New, with his own look. From wave 30, one at a time, rare. He stays behind his men, and while he is within 1280 px of your line your artillery and planes may land on you (60%); you see him do it. He gives himself up to any man of yours who reaches him: +5 TP. |

The officer's orders, one every 20 to 40 seconds (a higher rank gives them more often):

1. **"Follow me!"** He and everyone near him get up and run at you together. For 10 seconds they can't be pinned and take 20% less
   damage, for 20 they are hard to pin.
2. **"Hold the line!"** When his men are breaking: they stop running, get their nerve back and are hard to pin for 20 seconds. The only
   thing that stops a retreat.
3. **"Concentrate your fire!"** Everyone who can see your best man shoots at him.

Kill the officer and what he gave them is gone at once.

## Step 2: men with a job

Agreed: medic, mortarman, radio operator. (The flamethrower man of the first draft: not mentioned, left out for now.)

| New man | What he does | From wave | How you beat him |
|---|---|---|---|
| **Medic** | Goes to wounded Americans and puts them back on their feet | 10 | Shoot him first, or take the wounded man prisoner before he gets there |
| **Mortarman** | Shells men he can't see, from 400 to 1000 px. A hit kills, but most shells miss. One at a time, two at most | 15 | He stays back and can't fire from under cover, so go and get him, or shell him |
| **Radio operator** | Calls planes and shells of his own, besides those a big army brings (through him until 2026-12-30). He carries a radio on his back | from wave 20, one call a wave, two from wave 100 | Kill him and his calls stop until another one comes |

They are part of the crowd, not on top of it. A captured specialist is worth 2 TP, like every prisoner since 2026-12-26.

## Step 3: teams that think

1. **They move as a team:** 4 or 5 men, one route, and nobody runs ahead.
2. **One fires, the others move.** The machine gunner lies down and pins you; the riflemen go forward while he shoots.
3. **They pick a side.** A team takes the way where the fewest of your men can see them.
4. **They stop feeding you.** A team that lost half its men falls back to a barricade or bunker and joins the next team.

The riskiest step: twice before, our orders fought with the game's own brain, and the men ran back and forth without shooting.
The officer's charge of step 1 is a small first try at it.

## Step 4: the headquarters

From wave 25 the engineers may put up the game's own HQ tent, 1800 to 2500 px in front of your line, one at a time. An officer, a
radio operator and two MPs stay in it.

- While it stands, every third wave gets one extra call: a second strafe, a rocket run or artillery.
- It is never announced. Your Storch shows it, and so does any man who gets close enough to see it.
- **Any blast destroys it:** artillery, V-1, Stuka, Goliath, mortar. +5 TP.
- **Or take it.** Kill the staff and stand in it: +10 TP, and you see every American for 60 seconds. The tent is then yours.
- No new one for 10 waves after that.
- The engineers also build a mortar pit for the mortarman and a cam net for the headquarters.
- The intelligence officer questions wounded men of yours left near him: then the Americans see all your men around there for
  30 seconds, but not those under a cam net (they did until after 0.24.0).

## Step 5: the sky

**American air superiority.** It has to be earned and it has to have an answer.

- Only an officer in a standing headquarters can call it, from wave 50, and only if you have been calling planes yourself.
- It lasts 70 seconds. Two fighters cross the field so you see it begin.
- Your Fw 190, Stuka, Storch and Ju 52 are turned back **and you get the TP back**.
- **The Me 262 always gets through** (the owner's idea, 2026-12-25: "because of how fast it is"): the one plane you can still call.
  Its button must say so while it lasts. The campaign condition BLESSED CLOUDS (13) still keeps it down with every other plane: that is
  the weather, not fighters.
- Their own plane attacks come twice as often while it lasts. With Flak on the field, it lasts half as long.

**Your answer is Flak** (**done** for strafes, rocket runs, Stuka runs and the Me 262: script_flak.lua). A crewed gun in reach
fires by itself; every shell has its own chance, by its damage and the distance, and what the gun is and where it stands decides how
many it gets off. The Flak 38 (8 TP) turns fast and stops about 4 planes in 10 from anywhere near your men. The Flakpanzer
(12 TP) stops 6 or 7 in 10, but only parked facing east. The ZB 60 (3 TP) about 1 in 7 from any side; the Drilling on the 251
(8 TP) about half, parked facing east. A plane driven off still passes, but doesn't fire.

## Blitz ideas (2026-12-25, with the owner)

- **Maverick:** built (script_blitz.lua G.MAVERICK, plans/steps.md).
- **Big Red One:** 10 men and an officer from about wave 30, out of the plain GI blitz's odds. The owner's idea; not agreed in detail.
- **British commandos:** the owner's idea. Proposed: two teams of four, along the top and the bottom edge at once, a Bren each, smoke.
- **B-17:** the owner's idea ("massive friendly fire on both sides"). The game's raid is 27 bombs over the whole map (b17Run), about 3 a screen;
  proposed: about 15 on your line and on into the Americans, 20 s of engines before it, Flak takes bombers out, from wave 60, rare.
- **Stuarts:** a blitz of two or three (175 health, a Sherman 300), not one per tank of yours: the owner fears "an impossible enemy". With
  tanks of yours on the field M10s and Stuarts more often in place of infantry, without any no M10s.

## What stays out

- **More health.** They get dangerous by what they do, not by soaking up bullets.
- **Pop-up warnings.** You hear it or you see it.
- **Trenches and airbursts,** both thrown out before.

## Notes for building (game 1.0a)

- **Hold fast** on an attacker: only `friendliesInCover` as aim (urb_engine.lua:9416). The game's "charge" buff (:26822) is 10 s of
  pinResist 100 and damageResist 20.
- **Airborne save:** `airBorneSave` (urb_engine.lua:38909) is asked in `soldierHit` (:20711), which skips it for `faction ==
  "axis"` and in Classic. `luftSave` (:20712) already works for the attackers' Air Corps.
- **Officer orders:** `death` (:40626-40706), only when an attacker falls and his `skillCoolDown` is 0 or less. "Focus" looks a soldier's id up
  as a list index (:40654), so it never finds one; `marked = 999` on the target makes every attacker in Classic pick him (ai.lua:6990).
- **Medic:** `spec == "medic"` heals his own faction, whichever it is (ai.lua:6539). Walking to the wounded is only in the
  campaign's brain (urb_engine.lua:16559), so that part is ours.
- **Mortar:** an attacker with `spec = "mortarMan"` fires without seeing the target inside `detectRange` (1000) and beyond
  400 (ai.lua:6979, 85-111). Blast 100 within 25 px, 25 within 50. The game gives every mortarman 3 shells a wave, theirs too
  (mnb2.lua:675).
- **Classic's brain:** `axisAI2` returns early in Classic (urb_engine.lua:16584-16653). To hold or lead a man: `patrolTimer`
  above 0, momentum at 0 or below, the target set again every frame (G.keepPlaces).
- **HQ tent:** `createMNB2Tent` (mnb2.lua:3994). Destroyed by any blast (particlesSystem.lua:8907). `inHQ` has no owner, and
  an attacker inside one rolls 10% a decision for the game's own radio table: tanks, V-1s, Goliaths (ai.lua:7702,
  urb_engine.lua:19915). That must be off for ours or the tent becomes a tank factory.
- **Counter-intelligence:** `axisCounterIntel` (urb_engine.lua:42059), tag "ss", skill x 2 %, 1280 px from your line.
- **Planes:** `player.planes` have no health and nothing aims at them (`planeUpdate`, :9763). Your plane calls ask
  `player.bcModAlliesNoAir`; the TP are taken by the button before that, so the refund is ours.
- **Co-op:** all of it runs on the host. New men, the tent and the Flak bursts must also show on a teammate's screen.
- **Looks:** kits of ours for the medic and the intelligence officer only (script_look.lua). A new skin is the owner's call: ask first.
