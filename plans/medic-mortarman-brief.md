# Brief: the American medic and mortarman

For: GPT (who drew the hover cards in `script_cards.lua` and the soldier kits of the owner's other mods). The preview picks up your
file as it is; Claude puts it into the game.

## What this is

German Side is a mod for Mud and Blood, a top-down WW2 game in LÖVE 2D. You play the Germans, the attackers are Americans. Two of
them have a job and need a look of their own: a **medic** and a **mortarman**. Only these two.

A soldier is seen **from straight above** and is tiny: about 35 pixels across on the screen. He is drawn by code, from parts
(helmet, torso, arms, gear on his back), and the same parts are used in about 45 poses: standing, aiming, reloading, lying,
throwing. You change the parts of the plain rifleman; the poses, arms, hands and legs come by themselves.

## What the owner wants

Claude drew both first, and the owner's words were "why the hell does the medic look like that?" and "what am I looking at?".
What was wrong with them:

- **Too much.** The medic had a red cross on the helmet, on the arm and on two bags. One clear sign per man.
- **Boxes stuck on.** The gear looked like stickers on his back. It has to sit on him: under straps, following his shoulders.
- **It didn't read.** At game size you should know what he is without being told. Judge every version at x1, not zoomed in.

Both are ordinary men of the 29th Infantry Division: **the same uniform, colours and helmet as the plain rifleman** (top row of
`american_jobs.png`). Standing in a crowd of them, he belongs to it and still stands out.

**Medic.** The red cross armband on the left arm is his sign, and it is there already (second row of the picture): keep it as it is,
or do it better. The owner asked "why not just give him the armband, honestly?", so anything more has to earn its place. What
fits, if you add something: the canvas aid bags at his hips on their yoke, with no cross on them, in place of the rifleman's pack.

**Mortarman.** The crew of a 60 mm M2 mortar. What he carries: the tube slung or on his back, or the canvas ammunition vest with the
rounds in it. Pick the one that reads best from above, not all of it. In the four firing poses (`mortar1` to `mortar4`) the game
draws the mortar in front of him, so then it must not be on his back as well: `kit.firingBody`, below.

## What to deliver

One file, `script_jobLooks.lua`, in the root of the repository:

```lua
-- The American medic's and mortarman's looks, on the 29th's rifleman (script_look.lua G.jobLook).
germanSide = germanSide or {}
local lg = love.graphics

local function color(hex) lg.setColor(soldierRig.hex(hex)) end

local function medic(kit)
    kit.colors.armband, kit.colors.armbandShade = "f5f1de", "a9a48f"
    kit.arm.bandSide, kit.arm.bandHalfWidth = "right", 3.8 -- the rig's own band, round the sleeve in every pose
    kit.badgeBack = 1.3                                    -- the badge sits in the middle of the band
    kit.parts.leftBadge = { draw = function()
        color("c8261f")
        lg.rectangle("fill", -2.4, -0.85, 4.8, 1.7)
        lg.rectangle("fill", -0.85, -2.4, 1.7, 4.8)
    end }
    kit.dead.bandSide = "right"
end

local function mortarman(kit)
    kit.gearFlip = false -- some poses mirror what is on his back: not this
    kit.room = 40        -- more frame round him, if something sticks out
    kit.parts.tube = { draw = function(k)
        -- your drawing, round (0, 0)
    end }
    local straps = { { "strap", -12.4, -6.8, 90 }, { "strap", 11, -6.7, 90 } }
    kit.body = { straps[1], straps[2], { "tube", 0, -22, 0 } }
    kit.proneBody = { straps[1], straps[2], { "tube", 0, -30, 0 } }
    kit.crouchBody = { straps[1], straps[2], { "tube", 0, -28, 0 } }
    kit.crouchGear = {}
    kit.firingBody = straps
end

germanSide.JOB_LOOKS = { medic = medic, mortar = mortarman }
```

`kit` is a fresh copy of the rifleman's; change what you like in it. The names `medic` and `mortar` in `JOB_LOOKS` have to stay.

## How the drawing works

- **Space.** Units are the game's sprite pixels; on the screen everything is half that. The middle of the helmet is (0, 0), he **faces
  down** (+y), his back is up (-y). The helmet reaches about 10 each way, the shoulders are at x -18 and 18, y -7, the back
  ends at y -20, the rifleman's pack lies at y -18 to -27. His own left is on the right of the picture.
- **Lists.** `kit.body` is what lies on his back standing, `kit.proneBody` lying down, `kit.crouchBody` and `kit.crouchGear` ducking.
  Each entry is `{ part name, x, y, angle in degrees }`, drawn in that order, over the arms and under the helmet.
- **A part** is `kit.parts.<name> = { draw = function(kit) ... end }`, drawn round (0, 0). Lying down, the poses add the rifleman's
  own haversack at his belt: `kit.parts.haversack.hidden = true` takes it off.
- **Shapes.** `soldierRig.meshShape(points, { fill = "82734d", light = "97815b", edge = "333333", edgeW = 1.4, cx = -2, cy = -2 })`
  fills an outline with soft light in the middle and a dark edge. Everything else is plain `love.graphics`.
- **Same hand as the rest:** a dark outline of 1.3 to 2 units on every piece, a few flat tones, light from the upper left. The rifleman's
  own colours are in `kit.colors` (uniform `a4a280`, gear `877049`, strap `7b6646`, outline `333333`).
- **Dead,** he is seen from the front (last column). `kit.deadDraw = function(colors)` draws over that body: head at x 34-52, y 0-26,
  chest x 30-61, y 27-57, his flung-out left arm x 60-78, y 34-42. A small sign is enough, or nothing.
- No pictures, no fonts, no globals but `germanSide`.
- Good examples in `script_look.lua`: the officer (belt, holster, field glasses that sit under his jacket) and the replacement (the pack).
  The rifleman is `soldierKits.allied` in the engine, `qm/msEngine.lua`.

## Seeing your work

With the repository, from its root: `SET=jobs lovec tools/elitePreview`. It writes `tools/iconPreview/out/american_jobs.png`: the plain
rifleman, your medic, your mortarman, and two of the other Americans, in seven poses, the second column at the size they have in
the game. Look at that column first. Fix what doesn't read and run it again.

Without it: the owner attaches `american_jobs.png` and `script_look.lua`, and runs the preview for you after each version.

With the file, say in a line or two per man what you drew and what you guessed.
