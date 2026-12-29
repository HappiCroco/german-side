# Brief: six new American units

For: GPT, who drew the medic and the mortarman (`script_jobLooks.lua`). You draw how they look. Claude puts them into the game and gives
them their weapons and behaviour.

## What this is

German Side is a mod for Mud and Blood, a top-down WW2 game in LÖVE 2D. You play the Germans, the attackers are Americans. In a long war the
player has met everybody by now, so we want new men on the field, first of all for the last battle in Berlin.

A soldier is seen **from straight above** and is tiny: about 35 pixels across on the screen. He is drawn by code, from parts (helmet, torso,
arms, gear on his back), in about 45 poses. You change the parts of the plain rifleman; the poses, arms, hands and legs come by themselves.

## Who is there already

Look at `all_units.png` first: every kind of soldier in the game, side by side. `american_jobs.png` and `elite_looks.png` show some of them in more
poses. All three are in `D:/URB Game Systems/Pictures/german-side/`. **A new man must not be mistaken for one of these:**

| Man | His sign from above |
|---|---|
| 29th rifleman | grey-brown steel helmet, brown pack |
| 29th assault, Big Red One | assault vest full of pockets, a patch on the sleeve |
| Ranger | the same vest, orange diamond on the back of the helmet |
| Medic | red cross on a white disc on the helmet |
| Mortarman | mortar tube across his shoulders |
| Officer | white stripe on the back of the helmet, no pack |
| Intelligence officer | service cap, tan trench coat |
| Scout | burlap strips in the helmet net |
| Replacement | big new pack with blanket roll and spade |
| Military police | white helmet |
| Air Corps | leather jacket, garrison cap |
| Commando | red beret, rucksack |

## The six

One clear sign each. "In the game" is what he will do, so you know what the player has to recognise.

| Key | Who | His sign | In the game |
|---|---|---|---|
| `engineer` | **Assault engineer** | Satchel charges: two or three square canvas blocks on his back, a loop of fuse or carrying strap | Runs at your bunkers and barricades and blows them up. Kill him first |
| `grenadier` | **Grenadier** | A fat bandolier or open bag of grenades, round shapes, no pack | Throws grenades into houses and trenches |
| `heavy` | **Heavy machine-gun crew** | The folded tripod of the M1919 across his back, or two ammunition boxes: whichever reads better | Sets up and pins your squad while the others come |
| `armored` | **Armored infantryman** | Goggles pushed up on the helmet, a short light tan tanker jacket, no pack | Jumps out of half-tracks with a submachine gun |
| `observer` | **Forward observer** | A map board or an open map, and a field telephone or cable reel. Not the officer's stripe, not the coat | Finds your men, and shells follow |
| `winter` | **Winter GI** | A white bedsheet cape over his shoulders and a whitewashed helmet, worn and dirty, not clean white | An ordinary rifleman of the Ardennes |

If a sign doesn't read, use a better one and say so. **If you know a type we forgot that would read well from above, suggest one or two in
words. Don't draw them yet.**

## What the owner cares about

These come from earlier rounds:

- **Judge it at game size.** The second column of the preview is what the player sees. If it doesn't read there, it doesn't work.
- **One sign per man.** An early medic had a red cross in four places.
- **No boxes stuck on.** Gear sits on him: under straps, following his shoulders.
- **They belong to one army.** Same outline, same light, same olive family as the rifleman, except where the table says otherwise. The first
  officer "looked like a third army".
- **Not German.** An American in camouflage reads as an enemy of the Americans here. No splinter patterns, no field-grey.

## The game draws some gear itself

Leave this out, or it appears twice: weapons in his hands, and the flamethrower tanks, bazooka and radio on his back. An `engineer` may be given
the flamethrower, so his own charges should sit low enough to leave the middle of his back free, or be easy to hide.

## What to deliver

One file, `script_usUnits.lua`, in the root of the repository:

```lua
-- Six American units, on the 29th's rifleman (script_look.lua G.jobLook).
germanSide = germanSide or {}
local lg = love.graphics

local function color(hex) lg.setColor(soldierRig.hex(hex)) end

local function engineer(kit)
    kit.gearFlip, kit.crouchGear = false, {} -- some poses mirror what is on his back: not this
    kit.parts.haversack.hidden = true
    kit.parts.charges = { draw = function(k)
        -- your drawing, round (0, 0)
    end }
    kit.body = { { "charges", 0, -21, 0 } }
    kit.proneBody = { { "charges", 0, -29, 0 } }
    kit.crouchBody = { { "charges", 0, -25, 0 } }
end

-- ... grenadier, heavy, armored, observer, winter

germanSide.US_UNITS = { engineer = engineer, grenadier = grenadier, heavy = heavy,
    armored = armored, observer = observer, winter = winter }
```

`kit` is a fresh copy of the rifleman's. Keep the six keys. A key that is missing is left out of the preview, so you can deliver them one by one.

## How the drawing works

- **Space.** Units are the game's sprite pixels; on the screen everything is half that. The middle of the helmet is (0, 0), he **faces down**
  (+y), his back is up (-y). The helmet reaches about 10 each way, the shoulders are at x -18 and 18, y -7, the back ends at y -20, the
  rifleman's pack lies at y -18 to -27. His own left is on the right of the picture.
- **Lists.** `kit.body` is what lies on his back standing, `kit.proneBody` lying down, `kit.crouchBody` and `kit.crouchGear` ducking. Each entry
  is `{ part name, x, y, angle in degrees }`, drawn in that order, over the arms and under the helmet.
- **Under the jacket.** An entry put at the start of `kit.torso` is drawn before the torso, so only its lower end shows behind him. That is how
  the officer's holster hangs. Copying that is the best way against the "sticker" look.
- **A part** is `kit.parts.<name> = { draw = function(kit) ... end }`, drawn round (0, 0). `kit.room = 24` gives more frame if something sticks out.
- **The helmet:** `kit.parts.helmet.draw = function(kit, rx, ry) ... end`. `medicHelmet` in `script_jobLooks.lua` shows how to draw the plain
  steel first and the sign over it: that is the start for the goggles and the whitewash.
- **Clothes:** `kit.colors.uniform`, `uniformLight`, `uniformMid`, `uniformShade`, `trousers`, `gaiter`. The intelligence officer in
  `script_look.lua` changes them into a coat.
- **No pack?** Then set `kit.parts.torso.sideLight = nil`, or both shoulders glow white where the pack used to be.
- **Shapes.** `soldierRig.meshShape(points, { fill = "82734d", light = "97815b", edge = "333333", edgeW = 1.4, cx = -2, cy = -2 })` fills an
  outline with soft light in the middle and a dark edge. Everything else is plain `love.graphics`.
- **Same hand as the rest:** a dark outline of 1.3 to 2 units on every piece, a few flat tones, light from the upper left.
- **Dead,** he is seen from the front (last column). `kit.deadDraw = function(colors)` draws over that body: head at x 34-52, y 0-26, chest
  x 30-61, y 27-57, his flung-out left arm x 60-78, y 34-42. A small sign is enough, but the winter GI has to keep some white.
- No pictures, no fonts, no globals but `germanSide`. Our own drawing, nothing copied from another game.

Good examples: all of `script_jobLooks.lua`; in `script_look.lua` the officer, the intelligence officer and the scout.

## Seeing your work

With the repository, from its root: `SET=units lovec tools/elitePreview`. It writes `american_units.png` into that same Pictures folder: the plain
rifleman, the Ranger, and each of yours that is there, in seven poses and dead. Look at the second column first. Fix what doesn't read and run it again.

`lovec tools/unitGrid` puts yours into `all_units.png` as well.

Without it: the owner attaches `all_units.png`, `american_jobs.png`, `elite_looks.png`, `script_look.lua` and `script_jobLooks.lua`, and runs the preview for you.

With the file, say in a line or two per man what you drew and what you guessed.
