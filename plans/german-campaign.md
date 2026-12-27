# German Campaign: a plan to read (third version, 2026-12-21)

**Status (2026-12-21): step 1 is built, not tried in the real game yet** (`script_campaign.lua`, test
`lovec tests/campaignGame`). See "Step 1, as built" near the end. The rest is still a plan.

Written for the owner to agree or disagree with, point by point. Facts about the game are from
1.0a's code (file:line in brackets). Everything else is a proposal, and every number is a first guess to be tuned in
play. New in this version: roles are a whitelist (five basic roles for everyone, extras per formation), and what it
means that most formations have no signaller.

## The idea in one paragraph

Before a German campaign you pick your squad's **formation**, from the same nine buttons as Classic's groups. Your six
men belong to it for the whole war. The formation decides how good the men are, which roles they can learn, how they
get support, and which missions they are sent on. That makes it the difficulty setting too, but not as one line from
easy to hard: the Volkssturm is hard because the men are weak, the SS and Brandenburgers are hard because strong men
are sent against bunkers with no radio.

## The nine at a glance

| Formation | Hard because | What they do that nobody else does |
|---|---|---|
| **Wehrmacht** | it isn't: the normal game | nothing, on purpose: no weakness, no strength, every role |
| **Volkssturm** | half health, poor shots, no radio | a Panzerfaust each, and the dead are replaced during the battle |
| **Volksgrenadier** | green men, big attacks | assault rifles early, new men arrive better |
| **Jäger** | no radio, long way from help | see twice as far, find ambushes, move fast |
| **Feldgendarmerie** | poor shots, no radio | very tough, take prisoners, wave in vehicles |
| **Fallschirmjäger** | no radio, sent where the line is breaking | commandos and intelligence men; hold when surrounded |
| **Luftwaffe** | poor shots, radio reaches aircraft only | hold fast, best at calling aircraft |
| **Brandenburger** | no radio, behind enemy lines | the whole squad sneaks, and false orders from a captured US HQ |
| **SS** | no radio, bunker lines | take a US HQ and hold it to get support |

Suggested order to learn them: Wehrmacht, Luftwaffe, Jäger, Fallschirmjäger, Volksgrenadier, Feldgendarmerie, SS,
Brandenburger, Volkssturm.

## Roles: a whitelist

Every formation starts with the same **five basic roles: rifleman, light rifleman, gunner, medic, officer**. The
Wehrmacht has all twelve. Everyone else gets the five, plus only what makes sense for who they are. A role that isn't
on a formation's list doesn't appear in the promotion menu. If Urb adds a thirteenth role one day, it stays off for
everyone but the Wehrmacht until we decide.

| Formation | The five | Signaller | Scout | Sniper | Engineer | Sapper | Intelligence | Commando |
|---|---|---|---|---|---|---|---|---|
| **Wehrmacht** | yes | yes | yes | yes | yes | yes | yes | yes |
| **Volksgrenadier** | yes | yes | yes | yes | yes | yes | - | - |
| **Fallschirmjäger** | yes | - | - | - | - | - | **yes** | **yes** |
| **Jäger** | yes | - | **yes** | **yes** | - | - | - | - |
| **Feldgendarmerie** | yes | - | - | - | - | - | **yes** | - |
| **Luftwaffe** | yes | **aircraft only** | - | - | - | - | - | - |
| **Volkssturm** | yes | - | - | - | - | **yes** | - | - |
| **Brandenburger** | yes | - | - | - | - | - | - | - |
| **SS** | yes | - | - | - | - | - | - | - |

You named the Wehrmacht, Fallschirmjäger and Volksgrenadier rows; the other extras are my picks. One difference from
Classic: there the Volkssturm, Jäger, Feldgendarmerie and Brandenburgers can't take a machine gun. Here the gunner is
basic, because one squad has to do everything by itself.

## What it means that most have no signaller

This is the biggest effect of the whitelist, so it needs its own answer. In the game, strikes, artillery, smoke,
bombers and the rest go through a signaller *or* a man standing in an HQ. Take the signaller away and the HQ is the
only way left. Six of the nine formations are in that position, so **where the HQ is becomes the campaign's main
question**, and it's what makes them play differently:

| How they get support | Who | What it means in play |
|---|---|---|
| **Radio** | Wehrmacht, Volksgrenadier | anywhere, any time, as today. That's now a real advantage |
| **Aircraft radio** | Luftwaffe | strafes, bombs and air cover from anywhere; artillery only from an HQ |
| **Own command post** | Volkssturm, Feldgendarmerie | a German HQ tent stands near your start line. A man has to stay there to call, so you fight with five, or you call first and then advance without help |
| **Whatever they find** | Jäger, Fallschirmjäger | any HQ tent on the map works if they reach it, but maps often have none. Otherwise they are on their own |
| **A captured US HQ** | SS, Brandenburger | there is always one on the map, guarded. Take it (see below) |

What everyone keeps without a radio:
- **The officer's tank.** His third ability calls a light tank for three minutes and needs no signaller
  (urb_engine.lua 1827). With only five roles, the officer becomes the most important man in the squad.
- **Medics, grenades, Panzerfausts and loot.** The squad's own weapons matter more when nobody else will help.

What they lose, and must have an answer for:
- **Tanks.** With no engineer and no radio, those six formations rely on Panzerfausts and the officer's tank. I'd make
  sure each man carries or can find a Panzerfaust once enemy armour starts to appear.
- **Mines.** Only engineers and sappers find them easily. The minefields we build ourselves get a visible safe gap.

**The case against:** calling support is a big part of the fun, and most formations now do little of it. If Jäger and
Fallschirmjäger feel empty in play, the first fix is a better chance of an HQ tent on their maps, not a signaller.

## Each formation

A new campaign recruit has 100 health and 30 skill (urb_engine.lua ~39675, ~39824). The numbers below are changes to
that. They follow Classic's differences, but health is cut to about half of Classic's: a campaign soldier lives for
dozens of missions and grows, so Classic's +90 for the SS would never stop paying.

"The five" below means rifleman, light rifleman, gunner, medic and officer.

### 1. Wehrmacht
- **Men:** no change.
- **Roles:** all twelve.
- **Their edge:** none, and no weakness either. The basic, straightforward squad.
- **Support:** normal, through signallers and HQs.
- **Missions:** mostly Breakout, with Rearguard and some Counterattack.
- **How it plays:** the campaign as Urb made it, from the other side. This is the one everything else is measured
  against, so it has to be right first.

### 2. Volkssturm
- **Men:** health -50, skill -10, half morale. Mixed old rifles.
- **Roles:** the five + **sapper**. Nobody trained them for anything special, but they can dig.
- **Their edge:** every man starts each mission with a Panzerfaust. When one of the six dies, a replacement walks in
  from the back edge, up to four times per mission. The game has this rule already as a battle condition, once per
  mission (bcReplacement, bcChecks.lua 1449).
- **Support:** from their own command post near the start line.
- **Missions:** Last stand and Rearguard, in towns. Hardly ever an attack.
- **How it plays:** you don't keep men alive, you keep the *position* alive. Veterans are rare, so the one old
  corporal who survives twenty missions matters more than a whole SS squad.
- **Start:** they were only raised in autumn 1944, so I'd start them at Aachen (mission 108). That also makes it
  properly hardcore: by then the enemy has all his equipment, and your men begin at zero.

### 3. Volksgrenadier
- **Men:** skill -5, morale +10. A 30% chance of a better gun, often the StG 44.
- **Roles:** like the Wehrmacht, without commando and intelligence. Ten roles: a weaker Wehrmacht with better guns.
- **Their edge:** when you lose a man, the recruit who takes his slot after the mission arrives with some experience
  (about a quarter of the squad's average), so the squad recovers faster than any other.
- **Support:** normal, with signallers.
- **Missions:** Counterattack and Rearguard, with large attacks on both sides.
- **How it plays:** aggressive and wasteful. Close the distance, where poor aim and assault rifles are fine.
- **Start:** also Aachen. A Volksgrenadier division really did defend that city.

### 4. Jäger
- **Men:** skill +5, speed +10, twice the sight range.
- **Roles:** the five + **scout** and **sniper**.
- **Their edge:** every man spots ambushes the way only a scout does in the normal game (ambushSiteDetect,
  urb_engine.lua 41236), and a found ambush catches the enemy flat-footed.
- **Support:** none of their own; any HQ tent they find works.
- **Missions:** Recon, Hunt and Raid. More forest and night battles.
- **How it plays:** see first, shoot first, move. If you're standing in a trench trading fire, it has gone wrong.
- **One break from Classic:** there the sniper belongs to the Wehrmacht alone. In a campaign your whole squad is one
  formation, and a Jäger squad without a sniper feels wrong to me. Your call (question 1).

### 5. Feldgendarmerie
- **Men:** health +50, morale +15, skill -5. Submachine guns.
- **Roles:** the five + **intelligence**, who questions the prisoners the others bring in.
- **Their edge:** prisoners from twice the distance, as in Classic, and here they are worth something: each prisoner
  brought back can reveal part of the next mission's map. On a road they can wave in a vehicle.
- **Support:** from their own command post near the start line, plus the vehicles they wave in.
- **Missions:** Convoy, Bridge and Rearguard: keep a road open until everyone is through.
- **How it plays:** slow and close. They walk into fire that would kill others, to grab a man instead of shooting him.

### 6. Fallschirmjäger
- **Men:** skill +7, health +15, morale +25. FG 42s and StG 44s.
- **Roles:** the five + **commando** and **intelligence**. The elite soldiers with the most choice.
- **Their edge:** no penalty for being cut off. When half the squad is down, the rest get *harder* to pin.
- **Support:** none of their own; any HQ tent they find works, and a commando can sneak ahead to look for one.
- **Missions:** Last stand and Bridge, then Raid and Breakout from an encirclement.
- **How it plays:** a small squad doing two jobs: holding a place it should have lost, or sending one man in quietly
  before the others attack. Brest is their battle.

### 7. Luftwaffe
- **Men:** health +15, skill -3. They hold fast, and it spreads to men near them, as in Classic.
- **Roles:** the five + a **signaller who can only call aircraft**. They're airmen: talking to pilots is the one thing
  they do better than the army.
- **Their edge:** +20% to get an aircraft call accepted. On defence missions they start with an 88 or a Flak gun.
- **Support:** best in the air; artillery and mortars only from an HQ tent.
- **Missions:** Rearguard and Last stand around a gun, then Convoy.
- **How it plays:** build around the gun and don't move. Strong until you have to attack.

### 8. Brandenburger
- **Men:** skill +15, health +15, much harder to pin, grenades refill. Skill +15 is what the game gives a sniper, and
  here all six have it.
- **Roles:** the five, nothing more.
- **Their edge:** every man can go into stealth. That is the game's commando ability (urb_engine.lua 1873): I'd make
  it a trait of the formation, so a Brandenburger gunner or medic can sneak too. That also keeps them apart from the
  Fallschirmjäger, where a man has to give up his other role to become a commando.
- **Support:** none of their own. False orders from a captured US HQ (next section).
- **Missions:** Spy, Raid and Command post, usually at night. Operation Greif in the Ardennes.
- **How it plays:** nobody fires for the first five minutes. Then everything happens in thirty seconds.

### 9. SS
- **Men:** skill +10, health +45, morale +25, harder to pin. StG 44s.
- **Roles:** the five, nothing more.
- **Their edge:** the enemy's morale drops faster under their fire (Classic's fear rule), and they have
  **counter-battery**: when American guns fire on you, a marker shows roughly where they are, and reaching or hitting
  that spot silences them.
- **Support:** only from an HQ they have taken and still hold (next section).
- **Missions:** Bunker line, Command post and Counterattack.
- **How it plays:** the strongest squad in the hardest place. You can't call help from where the trouble is, so you
  have to win one position first and then use it.

## The American HQ: how SS and Brandenburgers get support

**The game already does half of this.** A man can call support if he is a signaller *or stands in an HQ tent*
(ai.lua 6124, inHQ urb_engine.lua 43788), and the game never asks whose tent it is. The tents on campaign maps are
that same kind of tent (createTent, mapBuild.lua 5248). What's missing is that most maps have no tent (often a 20%
chance), nobody guards it, and nothing tells you. (Corrected 2026-12-26: this said that walking into one works today. It
never did: the game accepts his call, but in a campaign only a radio man has buttons to start one. The owner noticed.
Since then: right click the tent, script_hqCalls.lua. The SS and the Brandenburgers both get the Americans' own support there, on the
Americans, by the owner's word, so the table below is only the old plan: the SS call no German support from it, and nobody notices yet.)

What German Side would add:
1. **Always one US HQ** on the map for these two formations, deep in the enemy half, marked once a man sees it.
2. **A guard:** 8 to 12 men, two machine guns, wire, sometimes a bunker.
3. **Capture:** no enemy alive near the tent and one of yours inside for ten seconds.
4. **A fair chance of getting through.** The game uses the caller's experience as the percentage, so a recruit nearly
   always fails. In a captured HQ I'd make it at least 50%, and more for an officer.

After that the two formations differ, and that's what makes them two formations and not one:

| | **SS: hold it** | **Brandenburger: use it** |
|---|---|---|
| What they call | their own German support, the normal list | false orders on the American radio |
| How long | as long as a man stands in it | three orders, then the Americans notice |
| The price | counterattacks come for the tent, bigger each time | after the third order their guns shell the tent: get out |
| It feels like | a siege you chose | a robbery |

**False orders** (pick three per captured HQ):
- *Fire mission:* American artillery lands on an American position you choose.
- *All clear:* the alarm is cancelled and the next counterattack never comes.
- *Wrong road:* part of the garrison marches off the map.
- *Supply request:* a truck with ammunition and medical kits drives up to you.
- *Situation report:* every enemy on the map is shown for a minute.

Dropped from the first version: "a cheaper half-track HQ for the SS". Prices are a Classic thing, and this is better.

## Missions

The game has one mission: get every living man past the end line (urb_engine.lua 6627). It does have battle
conditions that are nearly missions already (a last stand, a full assault, an escort, a supply run, a bridge), and I'd
build on those.

| Mission | What you do | Already in the game | We build |
|---|---|---|---|
| **Breakout** | reach the end line | everything | nothing |
| **Rearguard** | hold a line for 8 to 12 minutes, then get out | counterattacks that grow each time, with a frontal attack and both flanks (mobilityCheck, 28243) | the timer, the line |
| **Last stand** | hold one strongpoint until relieved | same, plus the replacements rule | the strongpoint, bigger waves |
| **Counterattack** | advance with tanks beside you | the full assault: 45 enemies in place of 30, armour on both sides | your armour's share of it |
| **Convoy** | bring a truck and its men through | the escort and supply conditions | the truck following you |
| **Bridge** | take it before it is blown, or hold it | the bridge condition, with its own win and loss | the holding version |
| **Recon** | see the marked positions and come back | sight, scouts, ambush sites | the marks |
| **Hunt** | find and kill one target: a sniper, an officer, a gun crew | elite snipers | the target, the search area |
| **Raid** | blow up a gun, depot or radar, then leave | all three exist as map objects | the target, the way out |
| **Command post** | take the US HQ | the tent rule above | guards, capture |
| **Bunker line** | break through a defended line | bunkers, trenches, wire, mines, guns | the layout, the garrison |
| **Spy** | get in and out unseen | stealth, night battles | the alarm |

### Bunker line (SS, sometimes Volksgrenadier and Fallschirmjäger)

Today bunkers and trenches are scattered at random. Here they become a real position with depth. The normal field is
12,600 long:

- **Outposts, about 4,500:** two foxholes, a machine gun, an ambush site. They exist to wake the others up.
- **Main line, about 7,000:** wire, then a minefield with one safe gap, then a trench across the middle with a
  concrete bunker on each flank. Machine guns cover the wire. 12 to 15 men.
- **Second line, about 9,000:** a shorter trench, small bunkers, one anti-tank gun, mortars behind it.
- **HQ, about 10,500:** the tent and its guard. Take it and the last stretch is easier.

About 45 enemies, most of them *in* the line. The game can place almost all of this exactly where we want: trench
(createSuperTrench2), bunkers (createNewBunker2, buildTobruk), wire, mines and HQ tent all take a position.

It mustn't be a wall you bleed against, so every line gets **one weak point**, different each time: a gap in the wire,
an empty bunker, a sunken road, a drain (the game has trap doors). Scouting it is the puzzle. SS have no scouts, so
they find it the hard way or go through the front with smoke and grenades.

### Spy mission (Brandenburger, sometimes Jäger)

The same defended ground, but you aren't supposed to fight it. Always at night, when the enemy sees half as far.

- **Goal:** one of: copy the papers in the HQ, mark a gun for shelling, take an officer alive, cut the radio mast.
- **The alarm has three steps.** *Quiet:* guards stay put. *Suspicious:* a body is found or a man half seen, and a
  patrol comes to look. *Alarm:* an unsilenced shot or a man spotted, and counterattacks begin.
- **Being found isn't losing.** The mission turns into an ordinary raid, with the goal still open and a smaller
  reward. Stealth missions that end at the first mistake are miserable, and with real-time AI there will be mistakes.
- **Getting out:** back edge or end line, whichever you prefer.

**Operation Greif** is the special one, Ardennes only: your men wear American uniforms and nobody fires at you until
you fire, or until you come close to an officer or military policeman. The disguise is gone for good after the first
shot.

### Who gets what

One mission is one step of the map, and a full campaign is **over 330 of them**. If every one were special, special
would stop meaning anything. So:

| | Ordinary Breakout | Own missions, most common first |
|---|---|---|
| Wehrmacht | 70% | Rearguard, Counterattack |
| Volkssturm | 50% | Last stand, Rearguard |
| Volksgrenadier | 60% | Counterattack, Rearguard, Bunker line |
| Jäger | 60% | Recon, Hunt, Raid |
| Feldgendarmerie | 60% | Convoy, Bridge, Rearguard |
| Fallschirmjäger | 60% | Last stand, Bridge, Raid, Bunker line |
| Luftwaffe | 65% | Rearguard, Last stand, Convoy |
| Brandenburger | 45% | Spy, Raid, Command post |
| SS | 50% | Bunker line, Command post, Counterattack |

Never the same special mission twice in a row. Special missions pay more experience; a failed one gives nothing
extra, and the map moves the way it does in the normal game.

### One battle each

Each formation gets one hand-made battle at its place on the map, with its own briefing:

| Formation | Where (mission numbers) | The battle |
|---|---|---|
| Wehrmacht | Hedgerows (5-24) | hold a lane while the regiment pulls back |
| SS | Mortain (62-67) | the counterattack toward Avranches |
| Fallschirmjäger | Brest (68-104) | last stand in the fortress |
| Volksgrenadier | Aachen (108-136) | street by street |
| Jäger | Hürtgen Forest (137-162) | hunt in the trees |
| Feldgendarmerie | the Rhine (163-184) | the last bridge |
| Brandenburger | the Ardennes (185-215) | Operation Greif |
| Luftwaffe | Cologne (232-261) | the Flak position |
| Volkssturm | Magdeburg (300-319) | their own town |

## The story

The game scrolls east through the enemy. For a German squad that's a **breakout**: cut off in Normandy and fighting
home ahead of the American advance. The sector names stay, and the war ends at the Elbe, surrendering to the Americans.
The Volkssturm and Volksgrenadiers start at Aachen with a shorter story: they are already home.

The first mission needs an answer: it's the Omaha landing, boats and all. A German campaign should start at mission 2.

To write: 19 sector briefings, nine formation introductions, nine special briefings, the victory letter, and German
versions of the condolence letters, citations and memorial. The last three have their English inside the code
(condolence.lua, serviceCitation.lua, campaignMemorial.lua), so we replace functions there. I'd keep the tone tired
and plain for everyone, the SS included: men in a lost war, no glory speeches.

## Co-op

Everything here has to work in co-op, so it's designed in from step 1. German Side already works in co-op *Classic*;
co-op *Campaign* as the Germans is new. The good news is that co-op's shape suits this plan.

### How it plays
- **The host picks the side, each player picks a formation.** Every player already has their own save and roster and
  brings four soldiers, so mixed teams come naturally: an SS squad next to a Jäger squad next to a Wehrmacht one.
- **Formations fill each other's gaps.** The Wehrmacht player brings the radio, the Jäger find the weak point in the
  bunker line, the SS go through it. This is where having no signaller stops being a pain and becomes a reason to play
  together.
- **A German roster next to the American one.** Co-op Campaign keeps one roster per player today. It needs a second
  for the Germans, with its own map progress, the way co-op Classic already keeps two careers.
- **Which missions?** The missions come from the formation of whoever picks on the map (the game host). Co-op's war is
  won sector by sector, one to three missions each, so special missions show up sooner than in the 330-mission solo
  war. The nine special battles fit well as the last mission of their sector.

### Rules that change with more players
| Thing | In co-op |
|---|---|
| Enemies in our own positions | grow with the players, as co-op does already: about a quarter more for each extra one |
| US HQ | anyone can help clear it. The formation of the man *inside* decides what it gives: SS hold it, Brandenburgers send false orders, others call as the game allows |
| False orders | three per HQ for the team, not three each |
| Own command post | one per team, if anyone's formation has it. Anyone may use it |
| Alarm on a spy mission | shared: one man seen wakes everybody. Teammates who can't sneak wait at a start position until the goal is done or the alarm goes |
| Volkssturm replacements | four per mission for each Volkssturm player, into his own squad |
| Operation Greif | the disguise is only for Brandenburgers; each man loses his own when he fires |
| Hold missions | co-op has one already ("the Hold": camp, HQ tent, three waves). Rearguard and Last stand should share its approach, not compete with it |

### Rules for the code
1. **The formation is written on each soldier,** not only on the player's profile. In a mixed team the host has
   soldiers of several formations in one battle, and every bonus and limit has to look at the man.
2. **The role whitelist is checked where the role is given** (specClick), not only hidden in the menu. A teammate's
   click is run on the host by calling that function directly, so a hidden button alone wouldn't stop a wrong role.
3. **Only the host decides:** map layout, garrison, alarm, timers, captures. Teammates see the result.
4. **Our new buttons and markers are announced to co-op** through its extension table, as the Classic bar is.
5. **Missions end through the game's own win and retreat,** because co-op hangs its results and rewards on those.
6. **Shells from false orders count as the caller's,** so co-op's protection against hurting teammates covers them.

Co-op itself needs changes too: accept the formation on a teammate's soldiers (it only takes fields it knows), the
second roster, the formation on the lobby cards, and a side and formation pick before the map. Every player needs
German Side, same version, as now.

**The case against:** spy missions may simply not work with three players and four men each. If tuning can't save
them, co-op gets the raid version from the start. I'd accept that before making the solo one worse.

## What the first version missed

**German Side only works in Classic today.** The side switch refuses anything else (script_side.lua 106). Uniforms,
voices, names, vehicles and American enemies all have to be switched on in Campaign and checked there before any
formation exists. That's the real first step.

## Build order

1. **The German side in Campaign.** Wehrmacht only, normal missions, starting at mission 2. Playable by itself.
2. **The formation screen:** nine buttons, men, guns, the role whitelist, and the German command post by the start line.
   All nine can exist here with ordinary missions, since Classic already has their looks and guns.
3. **The US HQ:** SS and Brandenburger rules, guards, false orders. Until then those two only have the tents they
   happen to find.
4. **Bunker line and Command post.** The first real missions, because the HQ and the layout serve both.
5. **Rearguard and Last stand.** The timer and waves.
6. **Spy and Raid.** The alarm. The hardest step: stealth lives or dies by tuning.
7. **The rest:** Counterattack, Convoy, Bridge, Recon, Hunt.
8. **The nine special battles, Operation Greif and the texts.**

**Co-op goes along with every step,** not at the end: the co-op rules for the code hold from step 1, the second roster
and the lobby's formation pick come right after step 2, and each mission is tested with two players before the next.

Each step can be released alone. Steps 1 and 2 give you nine different campaigns before any new mission exists.

## Step 1, as built

- **Choosing it:** "Play Campaign as" on QuarterMaster's Settings page (German Side), applied on the main menu. The
  formation screen of step 2 takes its place.
- **Two campaigns, one save file.** On disk the American campaign is always the save itself and the German one rides
  inside it, so with German Side off the game opens the American campaign as it was. Options and Classic numbers are
  shared; squad, day, rank and campaign ribbons are each side's own.
- **Starts at mission 2.** A reset, a won war and a lost war start there again.
- **The Wehrmacht plays by the game's own numbers.** Uniforms, names, rank insignia, voices, guns, vehicles and planes
  follow the side. Classic's rules (halved health, the shop, crowd, blitzes, morale, prisoners, officer's ladder, our
  own radio calls) stay in Classic.
- **Guns:** the rifleman starts with a Kar98k, then SVT-40, Gewehr 43, FG 42 (until 2026-12-24 a Gewehr 43 three times
  over). For everyone else the Garand is a Gewehr 43 here. The officer's light tank is a Panzer IV, which is stronger than the Stuart: to be judged in play.
- **Still American:** the briefings, the squad screen's pictures, the GO button, letters, citations and memorial.
- **Co-op:** co-op Campaign stays American for now; its second roster comes after step 2.

## The case against

- **Nine formations times twelve missions is far too much to test.** The answer is that missions are shared and
  formations are mostly numbers and lists. If a formation needs its own code beyond its one edge, it's too clever.
- **Similar pairs.** With so many formations on the same five roles, the roles no longer separate them. Their men,
  their edge and their way of getting support have to. The closest pair is Wehrmacht and Volksgrenadier. If two still
  feel the same after step 2, their missions have to do it, or one should go.
- **SS may simply be too strong** in the half of their missions that are ordinary. Then the fix is more enemies for
  them, not weaker men.
- **Saves.** Urb may still change 1.0's campaign. The formation and mission should be stored so that a campaign still
  loads if German Side is switched off.

## The war: three missions to choose from (2026-12-23, the owner's idea)

Not the American side's march of 330 missions but an endless war, "you know you're going to lose at one point, or you
might keep winning", with a choice before every mission, as in Gates of Hell: Ostfront. It takes the place of the
percentages in "Who gets what".

- **Three offers each time,** each showing its mission type, place and difficulty.
- **A formation is a clearance, not a cage.** SS and Brandenburgers are offered spec ops on top of the ordinary missions; the
  others aren't.
- **Friends come with the mission, not the formation:** ordinary missions have other Germans on the field, for the SS too. Spec
  ops are alone, unless the mission says otherwise.
- **Co-op:** the host's clearance counts for the team, so a Wehrmacht teammate can come along on an SS mission as support.
- **Spec ops on a shorter map** (about 5,000-6,000, not 12,600), so the Americans stand closer together. The length is one number
  in the game (player.endLine), and a battle condition changes it already (bcChecks.lua 354).
- *Proposed, not agreed:* a front line gives the choice weight. Easy missions only slow the Americans, hard ones push them
  back; the war is lost when they are through. The score is how long you held.

**Built 2026-12-23 (0.23.0, not released), as the pictures shown to the owner** (`tools/campaignPreview`): `script_war.lua` (units,
missions, front, one war a unit) and `script_warPages.lua` (the pages). Tests: `lovec tests/warGame`, and `tests/screens.lua` steps
`campaign,battle` with `UNIT=` and `KIND=`. Different from the plan above:
- Every unit has a war of its own, so changing unit loses nothing. The side switch is at the bottom right of the main menu, one for
  Campaign and Classic, and only the save remembers it (QuarterMaster's setting hid a player's German squad).
- After the owner's first run (2026-12-24): rings under your six, the squad lands together on a marked zone with ten more
  paratroopers strewn about and the Americans 1650 px off, tabs (Campaign, Squad, Career, Options), German cards on the Squad page.
- Five missions: Breakout, Rearguard (a trench, waves; 8 minutes until 2026-12-27, then a head count: the owner's word, "holding for 8 minutes is consuming the player's time"), Counterattack (a Panzer IV with you, a Sherman after 90 s), Bunker
  line and Command post (spec ops: SS and Brandenburgers both, Fallschirmjäger the bunkers).
- Paradrop (owner, same day; Fallschirmjäger only): six men and five more paratroopers land in the middle of the field, 16-20
  Americans in groups on both sides close in one group at a time; won when none is left. `W.jump`, `W.closeIn`.
- Battle conditions (owner, same day): all 74 in German words, six remade (`script_conditions.lua`: Red Berets hit squad, H-Hour,
  One Shot Each, Golden Pheasant, Stragglers, Panzer Ace); 51, 73 and 74 never come up. Their photos are still the game's. In
  the screen test `BC=56,63,68` picks them. `images/cond56.png` (commandos, 1944, public domain) and
  `images/cond63.png` (pheasant, CC BY-SA 4.0) are free photos, credited in the README.
- Honours (`script_warHonours.lua`, `script_warRibbons.lua`): your rank from Fähnrich to Generalfeldmarschall with the game's boards, the
  game's germanLine at the start, German medals and letters home. A sector's ribbon is a cuff title: a mission won there; in
  silver for a HARD one or nobody lost, in gold for both (the game's calendar rule means nothing in these wars).
- Command abilities (`script_warSkills.lua`): the game's 35 by their numbers, in German words and pictures. Four do something else:
  Strategic Bombing = V-1s at a spot, WP Barrage = Nebelwerfer salvo, French Resistance = Volkssturm car, Big Red One = an Opel of
  Volksgrenadiers. The same for all nine units. Screen test: `STEPS=campaign,skills`.
- Blitz (owner, 2026-12-23: "special missions for every thing"; Wehrmacht and Volksgrenadiers): 18 men of your own unit, then 10 more, a
  Panzer IV and a StuG against 26-28 Americans and two Shermans. The company goes forward by itself, at most `W.AHEAD` px in front of
  you (`W.pushOn`).
- The last four units' own missions (proposed and agreed the same day; `script_warMissions.lua`, its header says what each is): Tank
  Hunt, Ambush, Roadblock, Downed Pilot. No end line in these; Ambush and Pilot can be lost with the squad standing (`W.fail`).
  Solo only. The numbers (waves, seconds, distances) sit in `W.HUNT`, `W.AMBUSH`, `W.ROAD`, `W.PILOT`: first guesses.
- Whitelists (owner, same day: "things that makes sense basically"). Roles, on top of the table above: Jäger + sapper, Feldgendarmerie
  + sapper, Luftwaffe + scout, Brandenburger + engineer, intelligence, commando, SS + engineer; the owner's own three rows
  (Wehrmacht, Volksgrenadier, Fallschirmjäger) unchanged. Command abilities: `G.UNIT_SKILLS` in `script_warSkills.lua`, eleven for
  everyone and the unit's own; the Wehrmacht has all. Flanking brings men of your unit in behind the nearest Americans.
- Uneasy Alliance (owner's idea; `script_warAlliance.lua`): the campaign is a what if, a war that can last into 1946-47, and at some point
  a unit's interests put it beside the Americans against the SS or the Brandenburgers. Those two get the other side of it
  (Turncoats). From day 12, a 25% chance with every new set of missions, at most every 10 days (`W.ALLIANCE`). First real use of men who
  look, shoot and sound like what they are on either side (`gsRogue`, `gsYank`, `gsReal`). Not built: shooting an American ends it.
  From day 50: more often, for reasons of their own (a robbed bank, horses, fuel...; owner, 2026-12-24: plain and believable, nothing silly), and with a 35% chance that the Americans turn on you after.
- The war goes on for as long as you hold (owner: it may reach the year 2000 and still be World War II). A mission is a day, the date
  is shown beside it. The longer, the harder (`script_warYears.lua`, `W.LONG`): skill +14, health +40 and 10 more men by day 300; a
  step up in difficulty at day 100 and at 250.
- A blown up HQ tent counts as taken by whoever holds its place for 10 s (owner's run), and the Command Post mission
  has no end line.
- ASK FOR OTHERS on the missions page: three new ones for a day and +5 on the front (`W.wait`).
- Paradrop in co-op: only the Fallschirmjäger jump, other players' squads come on foot behind the Americans on one side and fight their
  way to them (owner's trade-off, like Link Up). Two real games: mnb-coop's `tests/screentest/pairDrop.lua`.
- The German war in co-op (owner, 2026-12-24: "the campaign screen will kinda need to be different"): the same page as solo, three
  missions and a front, in place of the co-op's map of sectors. Everyone has his own war (`C.war` in `script_coopWar.lua`, kept in
  `p.gsWar`); the host's cards are played, and the result moves everyone's front. The card's difficulty also pays: 0.5x to 2x XP
  (only there). The same code as solo (`P.cards`, `W.three`, `W.endDay`, `W.setField`, `W.second` with `m.coop`; the battle's own state
  is `player.gsSpecial`): 30% more Americans, a tank or a lorry more for each player past the first. Two real games:
  `tests/screentest/pairSpecial.lua` there. Uneasy Alliance stays solo.
- The front is a map number, 10 at the start, 333 = Berlin and lost. Breakout +5, Rearguard 0, Counterattack -8, Command post -10,
  Bunker line -15, any mission lost +14. All first guesses, like the numbers of men.
- Simpler than planned: the Luftwaffe's signaller calls everything; no sneaking squad, false orders, counter-battery, prisoners or
  better recruits; a captured US HQ gives the game's own calls.
- Co-op (2026-12-24, `script_coopWar.lua` and mnb-coop 1.14.0): the lobby's switch opens a second co-op career for the Germans
  (store part `german`, own map, rank and squad, from the day after Omaha), the UNIT tab picks a player's unit (the six of
  the unit he left wait in `p.coopUnits`), looks, guns and roles go by the man (`gsGroup`). Missions: see the German
  war in co-op, above. Tests: mnb-coop `tests/germantest`, `tests/screentest/pairGerman.lua`.

## Numbers: friends, squad size, doubled roles (2026-12-23, proposal)

The owner: friendly Germans on the field in most missions, or 30-combat Americans are impossible; or 7-8 men and no "double
dipping" penalty. Agreed the same day: a war keeps its formation, and each formation keeps its own war.

Measured in the real campaign code (`lovec tools/campaignFights`, 60-80 fights of a minute each: open ground, everyone with a
rifle, nobody gives orders; so compare the rows, don't read them as a battle):

| Fight | Yours down | Squad wiped out |
|---|---|---|
| Today: 8 enemies (skill 6, 50 health) against 6 of yours | 0.2 of 6 | 0% |
| 8 Americans (skill 30, 100 health) | 4.4 of 6 | 48% |
| 5 Americans | 1.1 of 6 | 0% |
| 3 Americans | 0.3 of 6 | 1% |
| 8 Americans, 4 friends beside you | 1.6 of 6 | 3% |
| 8 Americans, 6 friends | 0.6 of 6 | 0% |
| 8 Americans, 8 friends | 0.4 of 6 | 1% |
| 12 Americans, 8 friends | 3.5 of 6 | 28% |
| 8 Americans against 8 of yours, no friends | 3.1 of 8 | 9% |
| 8 Americans, one role doubled | 5.4 of 6 | 85% |

- **Friends, not a bigger squad.** Four friends do more than two more men of yours. Eight win the fight for you.
- **No doubling penalty.** *(Never built: found 2026-12-26, the penalty is still on in the solo German campaign. The owner now likes it as the
  Wehrmacht's own trait, `tools/campaignTreePreview`.)* The game's skillCreep (urb_engine.lua 40182): two of one role = +4 aim and +16 health for every
  enemy. SS and Brandenburgers have five roles for six men: they must double one.
- **Missions with the line** (most): 12-15 Americans in groups of 3-5, not 30 strewn about; 4-6 friends near you. They hold or
  go forward with you, and are not yours to order.
- **Spec ops** (Brandenburger, SS, some Fallschirmjäger): alone, groups of 3-4 Americans with gaps to slip through.
- The game has the friends already: assault missions bring six computer soldiers (resetAllies, urb_engine.lua 39388).

## Questions for you

1. **My extras in the role table:** scout and sniper for the Jäger (Classic keeps the sniper for the Wehrmacht),
   intelligence for the Feldgendarmerie, sapper for the Volkssturm, an aircraft-only signaller for the Luftwaffe. Which
   ones are wrong?
2. **No signaller:** is it right that Volkssturm and Feldgendarmerie get their own command post, while Jäger and
   Fallschirmjäger only have what they find?
3. **Volkssturm and Volksgrenadier:** start at Aachen (true to history, shorter, harder), or in Normandy like the rest?
4. **SS hold the HQ, Brandenburgers use it for three false orders:** is that the difference you want?
5. **How often special missions?** The table has them at about a third to a half. More, or less?
6. **Formation for the whole war?** I'd say yes, even if the squad is wiped out: new men, same formation.
7. **The "fighting your way home" story:** right, or would you rather have something else?
8. **Co-op:** each player his own formation (my pick), or one formation for the whole team?
