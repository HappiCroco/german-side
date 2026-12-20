# Brief: hover cards for the rest of your Germans

For: GPT (the one who drew the SS cards in `script_ssCard.lua`). Claude wires the result into the game.

## What this is

German Side is a mod for Mud and Blood (a LÖVE 2D game). When you hover one of your soldiers, a small
card shows his face: the picture `faceBase2` (75 x 63, a bald head on a dark background, a grey hood at
the bottom) with his eyes, nose and mouth drawn on it (one of ten face sets).

You already drew the SS cards (`script_ssCard.lua`): the camouflage smock and helmet, and the officer's
black uniform and cap, with the face in shadow. The owner likes them. Now every other unit gets a card in
the same hand: **the face stays visible**, only the uniform and the headgear change.

## The looks to draw

Each look is one unit the player buys. Read its uniform from the game's own sprites in `units_x4.png`
(top row: the front view, the unit lying dead; the rows below: the top view in battle, where the
headgear and its colour show best). The front views often lost their headgear, so take that from the
top view. Below is what we see in them; check it against the pictures and trust the pictures.

| look | unit | what we see |
|---|---|---|
| `wehr` | Wehrmacht (plain rifleman; also crews) | field-grey tunic, darker collar; grey steel helmet |
| `officer` | an officer of any unit but the SS | dark officer's tunic, peaked cap. Your variant 3 in `script_ssCard.lua` is this look: start from it |
| `volks` | Volkssturm (old men and boys) | civilian: brown coat over shirt and tie, red armband, grey felt hat (fedora) |
| `vg` | Volksgrenadier | grey-green tunic, dark steel helmet |
| `luft` | Luftwaffe field troops | splinter-camouflage smock (brown/green), blue-grey sleeves; blue-grey headgear (the owner remembers a cap, the top view reads like a helmet: your call) |
| `feld` | Feldgendarmerie (military police) | green greatcoat, red armband, steel helmet; the metal gorget on its chain at the chest if it fits |
| `jager` | Jäger (light infantry) | tan smock, black mountain cap (Bergmütze) |
| `fj` | Fallschirmjäger (paratroopers) | green splinter smock, the rimless paratrooper helmet |
| `brand` | Brandenburger (commandos) | camouflage top, dark helmet with straps or netting |
| `sarge` | Sarge, the one-of-a-kind Feldwebel | the Jäger smock, a side cap (Feldmütze), a Knight's Cross at the throat |

The SS (`ss`, both cards) are done: don't change `script_ssCard.lua`.

## The rules of the card

- **Size and units.** Draw in card units: 75 x 63, origin at the top left. The caller has already
  scaled by 4 (it draws at 4x and halves twice, exactly as for the SS cards).
- **Under your drawing** are `faceBase2` and the man's eyes, nose and mouth (`faces_x4.png` shows all
  ten sets). No hair is drawn: the headgear replaces it.
- **Keep the eyes clear.** Measured on the ten sets: eyebrows and eyes y 16-33 (the eyes themselves
  from about y 21), nose y 28-46, mouth y 43-56, all between x 21 and x 52. Headgear may cover the eyebrows, but its lower edge over
  the face (x 24-51) stays above y 22 (your officer cap's raised peak is right). A helmet's sides may
  come down beside the face (x < 22 and x > 53).
- **Cover the grey hood.** `faceBase2`'s grey hood fills the bottom (from about y 44 at the sides,
  y 50 under the chin). Every uniform covers it completely, as the SS smock does (a full fill from
  x 2 to x 74, y 54 to 62, collars rising to y 44). Leave the card's black frame (its outermost one
  or two pixels) showing.
- **Same hand as the SS cards:** flat panels, black outlines about 1.2 to 1.5 units wide, a few lighter
  and darker strokes for folds and light from the upper left. Reuse your helpers (`panel`, `edge`,
  `line`, `oak`) freely: copy them into the new file.
- Colours from the sprites, shaded the way the SS cards are. Insignia only if readable at 75 x 63
  (collar tabs, an eagle as a few strokes, the Volkssturm and Feldgendarmerie armbands). No swastikas.
- `love.graphics` only: no images, no fonts, no globals but `germanSide`. End each draw with the colour
  set back to white and the line width to 1.

## What to deliver

One file, `script_cards.lua`, in this shape:

```lua
-- Hover card overlays for faceBase2, face visible (eyes, nose, mouth under it; no hair).
-- Drawn at 4x, halved twice, composited at 75 x 63.
germanSide = germanSide or {}
local g = love.graphics

-- (your helpers and one function per look)

local DRAW = {
    wehr = wehr, officer = officer, volks = volks, vg = vg, luft = luft,
    feld = feld, jager = jager, fj = fj, brand = brand, sarge = sarge,
}

local function draw(look)
    DRAW[look]()
    g.setColor(1, 1, 1, 1)
    g.setLineWidth(1)
end

germanSide.CARDS = {
    looks = { "wehr", "officer", "volks", "vg", "luft", "feld", "jager", "fj", "brand", "sarge" },
    draw = draw,
}
```

Which soldier gets which look is decided elsewhere (Claude does it): don't add a `variantFor`.

With the file, one line per look on what you drew and anything you guessed.

## Seeing your work

If you have the repository: put the file at the repository root and run `lovec tools/cardPreview`. It
writes `tools/cardPreview/out/cards_x4.png`: every look on four different faces, and the two SS cards
under them for comparison. Look at it, fix what reads badly at that size, run again.

If you don't: the owner attaches `units_x4.png`, `faces_x4.png` and `ss_cards_x6.png` (made by the same
tools) with `script_ssCard.lua`, and runs the preview for you after each version.
