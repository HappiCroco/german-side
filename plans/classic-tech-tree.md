# A tech tree for Classic (saved idea, 2026-12-26)

**Status: only a mock-up. Nothing of it is in the mod.** It was drawn by mistake: the owner had asked for a tree for the Campaign. They want this
one kept all the same: "save it. For the love of God, save it. This might be interesting for classic mode."

- **Every text and number:** `tools/techTreePreview/trees.lua` (nine units, three paths of four steps each).
- **The pictures:** `D:/URB Game Systems/Pictures/german-side/kept/classic-tree/` (not in git: the game's art is in them). `tools/techTreePreview/steps.lua`
  says how to draw them again. Don't draw anything else into that folder.

## How it works in the mock-up

- One point every 5 waves held. A path costs 1, 1, 2 and 3 points, so the first is finished about wave 35, a whole unit about wave 105.
- It starts empty every match, so each run can go differently and a veteran's career doesn't make him stronger.
- The first path of each unit is how that unit holds a line: concrete (Wehrmacht), houses (Volkssturm), two trenches (Volksgrenadier), hedges
  (Jäger), roadblocks (Feldgendarmerie), ruins (Fallschirmjäger), a Flak position (Luftwaffe), a strongpoint (SS). The Brandenburgers take
  the American line apart instead.

## Doubts to settle before building it

- 108 steps can't be balanced at once. Start with three units: Wehrmacht, Volkssturm, Volksgrenadier.
- The steps that only make something cheaper are dull. The good ones change how you play (Jäger who stay hidden when they fire).
- It makes the player stronger, so it has to be weighed against the Americans of `us-side.md`.

The Campaign's own tree: `tools/campaignTreePreview`.
