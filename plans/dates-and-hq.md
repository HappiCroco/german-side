# The war's dates, and the American HQ (2026-12-28)

**The owner's answer on the dates:** not what they meant. No weather and no faster calendar: the longer the war, the more vehicles, units and better guns.
That is `long-war.md` now, and part 2 here is dropped.

**Status:** the HQ is built (`script_warPost.lua`), not played, not committed. The dates are only studied: nothing about them is built.
Measured in the real game's code without a window, unless it says guess.

## Part 1: what the date does today

**Almost nothing.** One mission is one day from 7 June 1944, and this is all it adds to every American:

| Mission | Date | Aim | Health | Men |
|---|---|---|---|---|
| 15 | 21 June 1944 | +1 | +2 | 0 |
| 37 | 13 July 1944 | +2 | +5 | +1 |
| 100 | 14 September 1944 | +5 | +13 | +3 |
| 300 | 2 April 1945 | +14 | +40 | +10 |

From missions 100 and 250 on, every card is also a level harder.

**Your own wars** (the save): the longest is at day 37, 13 July. The others are at 32, 23, 15, 13 and 3. So nobody has seen August yet.

**There is a hidden creep that is much bigger.** The game makes every American a better shot for your men's experience, and for
having two of the same role:

| Your six men | Every American's aim |
|---|---|
| New, two riflemen among them | +4 |
| 30 XP each | +8.5 |
| 60 XP each | +13 |
| 100 XP each | +19 |

A squad that lives long already meets much better Americans, and nothing tells you. More aim by date would come on top of that.

**The seasons don't follow the date.** The game picks mud, snow and ruins by the map number, so by how far you have been pushed back:

| Wehrmacht, missions won | Snow (the Ardennes) on | The end on |
|---|---|---|
| 40% | 4 July 1944 | 28 July 1944 |
| 50% | 12 July 1944 | 11 August 1944 |
| 60% | 1 August 1944 | 23 September 1944 |
| 70% | 27 September 1944 | 17 December 1944 |
| 85% | never | never |

(The middle war of 400, a random card each day.) So you either get snow in July, or you win a lot and it stays June in Normandy for ever.

## Part 2: what I would do

**1. Let a mission take five days on the calendar.** Without this, nothing tied to a date will ever be seen. Mission 15 is then 16 August, 37
is 4 December, and mission 40 is in the Ardennes winter. "Day 37" stays as the count of missions; only the date runs faster. You wanted a
mission to be a day, so this is yours to decide.

**2. Mud and snow by the date, the place by the front.** Mud in October and November, snow from December to February, wherever you are. St-Lô in the
snow is odd, but it is your war that never ended there.

**3. The date decides what they bring, not how well they shoot.** The aim is taken care of (above). Vehicles, planes and supplies are things you
see, and can plan for on the missions page.

| When | What happened | In the game |
|---|---|---|
| June 1944 | They are just ashore | Few vehicles; their HQ has one call fewer |
| 19-22 June | The great storm wrecks the harbour at Omaha | No planes for anybody, no lorry from their HQ |
| 25-31 July | Operation Cobra | More planes, and a second Sherman where a card has one |
| Late August, September | They outrun their supplies | Fewer vehicles, more riflemen |
| October, November | Mud | Lorries and tanks slower, yours too |
| 16-22 December | Fog over the Ardennes | No planes for anybody |
| From 23 December | The sky clears | Their planes are back, more than before |
| 1945 | They have everything, you have nothing | Their HQ has one call more; your new recruits are worse |
| After 8 May 1945 | The war should be over | Today's long creep takes over |

Every line says itself on the missions page in a few words ("The storm: nobody flies today"), and any vehicle stays on the card.

**4. Show the hidden creep, or soften it.** One line on the Squad page would do: "The Americans know your squad: +9 aim". I would not remove it, or a veteran squad gets easy.

**What speaks against it**
- Five days a mission makes the war end in the history books at mission 68. Everything after is the what-if you like, but there would be more of it.
- The game asks for snow and mud by the map number in several places, not only for the ground. Step 2 is the risky one.
- Storm and fog also take your Stuka away. The Luftwaffe would hate those weeks, so no more than one or two missions each.

**In what order:** the calendar and the storm first (one evening, easy to judge), then vehicles by date, then the seasons.

## Part 3: the American HQ

### What it did before

An American in a tent (or with a radio of his own) sometimes picks up the handset, and the game rolls one of 13:

| Calls | What comes |
|---|---|
| Motorbike, staff car, Kübelwagen, half of the tank rolls (as three motorbikes) | **All of them are our Jeep** |
| Half-track, lorry, M20, Greyhound, Weasel, the quad .50 half-track | One each, three Weasels at times |
| The other half of the tank rolls | A Sherman, an M10, a heavy tank |
| Goliath | One, or four |
| V-1, mortars | Shells and a flying bomb, which the Americans never had |

**And here is the spam:** after each call the game waits up to 30 seconds. During that wait a call isn't refused, it turns into a motorbike. With
somebody calling every ten seconds, **100% of what came were Jeeps** (3000 calls). It was a German table played by Americans.

In our missions the vehicles have been taken away again since 0.27.0, so the HQ called and nothing came. In Classic this table is off, and their HQ has its own officer and radio.

### What it does now, in the war's missions

- **One man has the radio.** He stays in the tent with a radio on his back. Nobody else calls anything.
- **Each call answers something:**

| Call | When | What comes |
|---|---|---|
| Mortars | Three of you stand close together and an American sees you | 4 shells where you stood |
| More men | Half of them are down (not where they come in waves) | A lorry with 3 to 6 riflemen, more on the harder levels |
| Tank destroyer | You have a tank, and it isn't their first call | One M10 |

- **Each comes once,** a minute apart, the first after 45 seconds. EASY and NORMAL get 1 call, HARD and UNFAIR 2, BRUTAL and MASTERS all 3.
- **You are told, and you can stop it.** "Their HQ is calling mortars on you. Move!" He needs 7 seconds. Kill him, pin him or blow up the tent and nothing
  comes. After his death it is 30 seconds until somebody else takes over.
- No Jeeps and no half-tracks.

**One ordinary mission in three has an HQ now** (Breakout, Counterattack, Blitz), and the briefing says so. The game's maps nearly never had one (4 in 120), so
only the SS and the Brandenburgers would have met it. It also helps the Jäger and Fallschirmjäger, whose support is "any HQ tent you find".

### How much harder

8 missions a row, 2 minutes each, the squad standing still with nobody giving orders:

| Mission | Men lost without | With |
|---|---|---|
| Command Post, UNFAIR | 0.3 and 0.6 of 6 | 0.8 and 0.5 |
| Counterattack, NORMAL | 0.8 | 0.5 |
| Counterattack, UNFAIR | 0.8 and 1.1 | 1.9 and 1.1 |

So up to one man more, and the dice matter more than the HQ does. My first version cost two men in a Counterattack, because the M10 came first.

### To try it

On the missions page, in the console, then take a card:

    germanSide.war.POST.chance = 100      every ordinary mission has an HQ
    germanSide.war.POST.first = 10        its first call after 10 seconds

`chance` changes the cards already there, and both are back to normal after a restart. The numbers are all in `W.POST` at the top of `script_warPost.lua`.

**Not tried:** a whole mission played by a person, and co-op with two windows (the co-op's own tests pass).

## Questions

1. **Five days a mission?** Everything in part 2 hangs on it.
2. **Storm and fog take your planes too?** I say yes, for one or two missions.
3. **An HQ in one of three missions: enough?**

## Sources for the dates

- Storm and the Omaha harbour, Cobra: [American logistics in the Normandy campaign](https://en.wikipedia.org/wiki/American_logistics_in_the_Normandy_campaign), [Operation Cobra](https://en.wikipedia.org/wiki/Operation_Cobra)
- Supplies in the autumn: [American logistics in the Northern France campaign](https://en.wikipedia.org/wiki/American_logistics_in_the_Northern_France_campaign) (the exact weeks still need checking)
- Fog and clear skies in the Ardennes: [National Museum of the US Air Force](https://www.nationalmuseum.af.mil/Visit/Museum-Exhibits/Fact-Sheets/Display/Article/196697/battle-of-the-bulge/), [Battle of the Bulge](https://en.wikipedia.org/wiki/Battle_of_the_Bulge)
