# Army Logistics: perks for the men beside you

**Status (2026-12-31): an idea, nothing built, nothing measured.** Every number is a first proposal. Written away from the game's code, from this mod's own
scripts only; what needs a look at the game first is marked C.

**The owner's idea:** perks that "would not affect the player, it would actually affect the surroundings": friendly Wehrmacht who come with a Kar98k instead of the
Gewehr 98, a chance of an StG or MP 40, more health, more morale against pinning, "basically make the NPC teammates stronger and not just your party". A page of
its own, "Army Logistics", with room for about 50.

## Why it is worth a page

- **Every friend is nearly the same man today.** `friend()` in script_war.lua gives each one 100 health and skill 22, whoever he is: it runs after his unit's own bonus and
  overwrites its health and skill. His unit's gun, speed, sight and morale stay; a Wehrmacht man always has the Gewehr 98.
- **They never get better, the Americans do.** Skill and health of an American: 26 / 100 on HARD, 38 / 130 on MASTERS; from day 60, 85% of their Springfields
  are something better. So the longer the war, the less your friends are worth. This page is the answer to that.
- **Friends are the strongest thing there is** (plans/doctrine.md): you lose 3.6 of 6 without anything, 2.1 with 2 more friends, 1.6 with 4 more. So numbers of men are
  the dearest steps here, and better men have to be measured too.

## Where it stands beside the others

| Layer | Whose | What it does |
|---|---|---|
| Command abilities | the commander | calls something in |
| Roles and promotions | one man | what he can do |
| Doctrine | your unit | how your six fight |
| **Army Logistics** | **the army** | **who fights beside you, and with what** |

- **The rule:** a step here never touches your six. If it would, it belongs in the doctrine.
- **No new tanks to call.** Vehicles here are ones a mission has already, or carry men.
- Three missions have no friends (Bunker Line, Command Post, Ambush; Uneasy Alliance has its own rules). The first two are meant to be fought alone ("it's spec ops"), so no men come there; DEAD DROP is
  for those. The SS and Brandenburgers have both, so this page is worth least to them.

## Points: supplies, not doctrine points

A purse of its own. Out of one purse everybody would have to choose between his six and the others, and one of the two pages would stay empty.

| | |
|---|---|
| A mission won | 1 supply |
| At least half of your friends alive at the end | 1 more |
| A Supply Raid won | 2 more |
| The war is lost | all gone, as with the doctrine |

The second line is the point of it: for the first time it matters whether they live.

**Prices** along a branch: 1, 1, 2, 2, 3, 3, then 4 or 4. That is 16 a branch, 96 for all six (120 with both of every last pair). At 1 to 2 a win, a 40-day war buys
about two or three branches, not the whole page.

**The Americans answer** here too: 1 more for every 12 supplies spent, as a start. To be measured, or the page makes every mission easy.

**Limits for one friend,** all steps together: 160 health, skill 45. He should be good, never better than your own men.

## The 48 steps

Six branches of eight. The last two of a branch are one or the other.
**A**: the mod does this already somewhere, for others. **B**: close to something we have, needs trying out. **C**: needs a look at the game's code.

### 1. THE ARMOURY: what they shoot with

| # | Step | What it does | |
|---|---|---|---|
| 1 | NEW RIFLES FOR OLD | Friendly riflemen come with a Kar98k, not the old Gewehr 98: lighter, so they run and aim a little faster. | A |
| 2 | SUBMACHINE GUNS | 1 friend in 5 brings an MP 40. | A |
| 3 | SELF-LOADERS | 1 in 5 brings a G43. | A |
| 4 | FAUST FOR EACH GROUP | 2 friends bring a Panzerfaust and use it on the first vehicle near them. | C |
| 5 | ASSAULT RIFLES | 1 in 5 brings an StG 44, and +10 combat skill with it. | A |
| 6 | SQUAD MACHINE GUN | Where 4 or more friends come along, one has an MG 42. | B |
| 7 | STORM PLATOON | Whoever still has a rifle gets a submachine gun or an StG 44. They go ahead of you. | B |
| 8 | MARKSMEN *(or)* | 2 of them have a scoped Kar98k, see half as far again and stay behind you. | B |

### 2. THE QUARTERMASTER: what keeps them alive

| # | Step | What it does | |
|---|---|---|---|
| 1 | HOT MEALS | +20 health for every friend. | A |
| 2 | BREAD BAGS | A friend nobody has hit for 10 seconds gets back 2 health a second. | A |
| 3 | FULL POUCHES | They reload twice as fast. | A |
| 4 | GRENADE CRATES | Every friend has 2 more grenades. | B |
| 5 | SHOVELS | Where you hold a place, they stand in foxholes from the start. | A |
| 6 | NEW HELMETS | Shells and grenades hurt them half as much. | A |
| 7 | WINTER ISSUE | Another +25 health for every friend. | A |
| 8 | MEDIC IN EVERY GROUP *(or)* | One friend is a medic. He looks after his own men, and yours if they are nearer. | C |

### 3. THE TRAINING GROUND: how well they fight

| # | Step | What it does | |
|---|---|---|---|
| 1 | RIFLE RANGE | +10 combat skill for every friend. | A |
| 2 | THICK SKIN | Friends are pinned half as often. | A |
| 3 | ROAD MARCHES | They run a quarter faster, and keep up with you. | A |
| 4 | EYES OPEN | They see a third further, and whoever they see is marked for you. | B |
| 5 | USE THE GROUND | They look harder for cover, and it saves them 15% more often. | B |
| 6 | SERGEANTS | One friend is a Feldwebel: +10 combat skill for the friends near him, and pinned ones are up twice as soon. | B |
| 7 | OLD HARES | 1 friend in 3 is a veteran: +45 health, +15 combat skill. | A |
| 8 | ON COMMAND *(or)* | An action, twice a mission: all friends attack the spot you click. | B |

### 4. THE REPLACEMENT OFFICE: how many, and who

| # | Step | What it does | |
|---|---|---|---|
| 1 | FULL ROSTER | 1 more friend in every mission that has any. | A |
| 2 | FAMILIAR FACES | A friend who lives through a mission you win comes along to the next, by name, with +5 combat skill for each one. 2 at most. | B |
| 3 | WHO'S FREE? | You pick on the briefing who comes: Wehrmacht, Volksgrenadiers or Luftwaffe. | B |
| 4 | PROPER UNITS | Friends have what their unit is known for: tougher Luftwaffe, better guns for the Volksgrenadiers. | A |
| 5 | MARCH COMPANY | When half of your friends are down, 2 more walk up. Once a mission. | A |
| 6 | WALKING WOUNDED | The first 2 friends who would die only go down, and are up again after 20 seconds. | B |
| 7 | WHOLE PLATOON | 2 more friends on top. | A |
| 8 | BORROWED ELITE *(or)* | In 1 mission of 4, your friends are Fallschirmjäger or SS, and as good as they should be. | A |

### 5. THE MOTOR POOL: wheels and heavy weapons

| # | Step | What it does | |
|---|---|---|---|
| 1 | LORRIES | Friends who come later in a mission come twice as soon. | A |
| 2 | DROPPED TAILGATE | They come in beside you, not at the start. | A |
| 3 | SPARE TRACKS | Tanks and halftracks a mission gives you take a quarter less damage. | A |
| 4 | BAIL OUT! | The crew of a tank you lose fights on, 3 men with submachine guns. | B |
| 5 | MORTAR TEAM | Every minute, friends drop 3 mortar shells on the nearest Americans your men can see. | B |
| 6 | SPARE CREW | A gun of yours whose crew is dead has a new one after 45 seconds. | A |
| 7 | ARMOURED INFANTRY | In a Counterattack or a Blitz, 4 friends arrive in a halftrack with a machine gun that stays. | A |
| 8 | HEAVY COMPANY *(or)* | Where you hold a place, friends bring a Pak 38 and an MG 42 behind sandbags. | A |

### 6. THE REAR: the war behind the war

| # | Step | What it does | |
|---|---|---|---|
| 1 | CLEAN BOOKS | Every fifth supply you earn brings one more. | A |
| 2 | DEAD DROP | In a mission you fight alone, a crate waits halfway: bandages, grenades, a good gun. | A |
| 3 | SECOND LINE | A mission you lose costs a quarter less ground. | A |
| 4 | CAPTURED STORES | Win a Supply Raid, and friends in the next 3 missions carry the best of what you took. | B |
| 5 | SHORT SUPPLY LINES | The nearer the front is to Berlin, the more friends: 1, and 2 at the very end. | A |
| 6 | FIELD TELEPHONES | Once a mission, friends call in smoke by themselves when half of your men are pinned. | B |
| 7 | HOLD THE LINE | In every mission where you hold a place: 3 more friends, and 4 sandbag walls. | A |
| 8 | KEEP THEM RUNNING *(or)* | In every mission where you go forward: 2 more friends, and ground won counts a quarter more. | A |

### Last resorts: steps with a price (the owner's idea, 2026-12-31; a proposal)

The owner: "Desperate measures, Volkssturm joins your missions", and "I wonder if there should be perks that gives a debuff". A seventh, small group. Proposed rules:

- Strong and cheap (1 or 2 supplies), because the price is the drawback. It stands in red on the card, before you buy.
- The drawback falls on your friends or on the war, never on your six (the page's own rule), and you have to be able to feel it: no small numbers there either.
- They open once the front is in Germany (past map 105): measures for a war that goes badly. Two at a time at most.
- None may be good with no drawback for some unit, or everybody of that unit takes it.

| Step | You get | It costs you |
|---|---|---|
| DESPERATE MEASURES | 4 Volkssturm with a Panzerfaust each join every mission that has friends. | 2 of your regular friends stay away. The Volkssturm have half the health and shoot badly. |
| NOT ONE STEP BACK | Friends can't be pinned and always go forward. | They don't look for cover, and take a quarter more damage. |
| EMPTY THE DEPOTS | Every friend has an StG 44 or an MP 40. | Nobody comes up later in a mission: no second wave, no replacements for friends. |
| SCORCHED EARTH | A lost mission costs half the ground. | A won one wins a quarter less. |
| LIVING OFF THE LAND | 1 supply more for every win. | Friends have 25 health less. |
| BOYS OF SIXTEEN | 3 more friends in every mission that has any. | All your friends have 10 combat skill less. |
| ALL ON ONE CARD | Missions on UNFAIR and harder pay double supplies. | Lost, they cost double the ground. |

DESPERATE MEASURES: `friend()` gives a Volkssturm man 100 health like everybody, so theirs has to be kept at half. Dead Volkssturm count for "half of your friends alive",
so they put that supply at risk by themselves. In a Volkssturm war it needs other words. Measure it: 4 more friends was the strongest row there is.

## Held against what is there already

| Ours | Close to | Difference |
|---|---|---|
| FULL ROSTER, WHOLE PLATOON | NUMBERS (Volksgrenadiers), STRAGGLERS (Feldgendarmerie), WHOLE BATTALION | Theirs come on top. Needs a ceiling: 6 more from everything together, 10 in a Blitz |
| SPARE TRACKS | GOOD ENGINES (Wehrmacht, a third) | Both together: half at most |
| SPARE CREW | GUN CLASS, GUN CREW (30 s) | The unit's own is quicker and wins |
| HEAVY COMPANY | PAK FRONT, OWN FLAK | Only where you hold a place |
| DROPPED TAILGATE | SHORT WAY (Volkssturm) | Theirs is for the replacements of your own dead |
| SECOND LINE | HELD (Feldgendarmerie, half) | The better one counts, not both |

## Open questions, for the owner

1. **Own purse or doctrine points?** Proposed: its own, supplies.
2. **Kar98k as an upgrade:** the owner, from memory: the same gun as the Gewehr 98 "but with less bulk", handles better. Bulk counts twice: a man's speed is his own less the gun's
   bulk, and it is the wait before a shot. So it is a real upgrade, though `W.GUN_RANK` has the two level. How big is not known (the wikis couldn't be opened from
   the cloud): print both guns' `bulk` from weaponCreator at home. A quarter less wait was nothing you would notice for your own six, so if the gap is small
   the step gets +5 combat skill besides.
3. **THICK SKIN alone may do nothing:** for your own men "pinned less often" saved nobody (a pinned man lies low and is hit less). For friends who should push it may be
   different, or needs health with it. Measure before building.
4. **One page for the whole campaign or one for each unit?** Proposed: the page is the same for all nine, what you bought belongs to that unit's war.
5. **Co-op:** friends belong to everybody. Proposed: a step works if one player has it, and never twice.
6. **An American mirror for the U.S. campaign,** one day?

## The order to build it in

1. Measure: extend tools/doctrineFights with rows for friends (+20 health, +10 skill, Kar98k, 1 in 5 StG, pinned half as often).
2. `friend()` in script_war.lua asks one function what a friend gets. Every other way they come in (a Blitz's second wave, `K.come`, `W.friend` everywhere) goes through it already.
3. The A steps of branches 1 to 3: guns, health, skill. That is the owner's first idea, playable.
4. The page itself (a tab beside DOCTRINE; the map code can be used again), supplies and saving.
5. Branches 4 to 6, then the B steps, then C.
