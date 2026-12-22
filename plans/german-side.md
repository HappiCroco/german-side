# Playing the Germans: analysis (2026-11-26)

The owner wants to play Mud and Blood as the Germans ("I want to bring a Tiger tank into the fight"; weaker soldiers
are fine, "it's hard mode"). Five read-only sweeps of the vanilla source (Haiku agents) plus my own checks. Line
numbers drift with game updates: grep the function name. Haiku findings are probably right but not all checked.

## How the game splits the sides
Three separate fields: `faction` ("allied"/"axis") = the side, `playerControlled` (0/1) = in the player's squad,
`flagged` = spotted (also the fade). `tag` picks the sprite and some behaviour. About 600 literal
`faction == "allied"/"axis"` tests (urb_engine 331, ai 189, the rest scattered), often mixed with playerControlled
and tag.

## What a real faction flip (player = "axis") would hit
- Selection/orders: click select works on playerControlled alone; box select (urb_engine doUnitSelection ~21396),
  H halt (main ~8518), Alt moves (main ~8538) test faction "allied".
- Soldier AI: ai.lua soldierAI ~6344 sends every axis soldier to axisAI/axisAI2, no playerControlled gate, so the
  AI would overwrite a player German's orders when he idles. Targeting, cover, firing are faction-neutral (`~=`).
- Direction: moveForward x-, axisRetreat x+, alliedRetreat x-, panic -1280, alliedFrontLine = max allied x,
  axisFrontLine = min axis x, misses at x < 300, waves at front + 750/1500, camera starts at 0. The co-op defense
  already mirrors German AI and vehicles (mnb_coop coop_defense.lua).
- US attackers: no Classic AI makes allied soldiers attack (thirdPartyAI runs only outside Classic or in trench).
- Drawing: drawFiles ~257 draws a soldier only if faction "allied" or flagged > 0: unspotted player Germans would be
  invisible.
- Squad/game over: squadSize, mnb2SquadSize, realSquadSizer count allied + playerControlled.
- Support: findValidSiggy / hasSiggy test allied; support functions have no side argument; blasts hurt everyone.
- Vehicles: German AI rules are hard-coded (forced rotation 90 when going right, sliding sideways, crewless ->
  x 14000; ai.lua vehicleUpdate ~3360-3540, ~4524); player orders exclude axis (main ~6797); clearNPCs removes
  non-allied vehicles at level end.
- Kills, axisAlive, the axis melee boost, voices (by faction branch) all assume the player is allied.
Verdict: weeks of patches touching hundreds of places, and the most likely to break with URB's big v1 patch.

## What a "costume" flip (sides stay, looks swap) needs
The player stays the game's "allied" side, on the left; the attackers stay "axis" with the German AI.
- Soldiers: Modular Soldiers draws a look independently of the unit underneath (`setVariant` works on any soldier).
  Player men wear German kits, attackers US kits. To check: an axis soldier drawn in the US kit.
- Player Tiger: allied vehicles are the player's (no vehicle has playerControlled 1). A Tiger spawned with
  faction "allied", facing right (rotation 270), should drive and take orders like a Sherman: vehicle AI dispatch
  is by tag, Tiger/Panzer/StuG/Panther/Sherman all fall through to tankAI; drawing is free rotation; targeting is
  faction-neutral; the Tiger's 50% glancing-blow roll is by tag. To check in game.
- Enemy vehicles reskinned with the game's US sprites (Panzer IV -> Sherman, StuG -> M10, Puma -> Greyhound,
  Sdkfz -> M3 halftrack, Kübel -> Jeep, Tiger -> Churchill?); player vehicles with the German ones.
- Names: batiseur() (US surnames) -> German names (germNamer exists); ranks soldierRankTell / mnb2RankTell -> German.
- Voices: player barks use the allied banks (picked by firstGuy etc.), the axis bank (germ, germIdle, germFiring,
  germPinned, germCasualty...) is smaller: alias where it exists, silence the rest.
- Support: allied planes/arty keep their code; swap plane sprites (Stuka exists) and announcements.
- Enemy specials reread as US units: SS -> Rangers, FJ -> paratroopers, Volkssturm -> militia (the "frenchies"
  look?), Feld -> MPs, officers -> US officers. Their behaviour stays the German one.
- Hard mode: lower the player's skill / raise the enemy's (an option).
- Frames: axis_* covers every allied_* state except analyze and brief (axis_bazooka1..n exist, loaded in a loop,
  main.lua ~1541; faustToss = axis_bazooka3).
- German AT soldier (owner, 2026-11-26): the game already has a German Panzerschreck: random Germans carry `shrek`
  (loaded `shrekShot`), ammo bearers (`shrekAmmo` 3) reload it (ai.lua ~3073, ~5738), fired at vehicles within
  1100 px in state "bazooka1" with shrekEquip / shrekShot sounds (ai.lua ~4843). The player's German AT man = the US
  AT soldier's logic with these frames and sounds (owner's first idea: infinite Panzerfausts; see what plays better).
- German officer = the player's Sarge (owner: "genuinely crazy", fits how the officer works); the US sergeant look
  goes to the enemy side.
- Lore direction: Germans hold the left and the US comes from the east. A mirrored render (world drawn flipped,
  mouse mirrored, HUD not) could fix that later; optional.

## Mixed path (recommendation)
Costume first (a playable German Classic fast: German squad, buyable Tiger, US attackers), then swap brains only
where the feel needs it (US-specific enemy waves and support, German barks, maybe US AI tactics).

## German Campaign: formations (idea, 2026-12-21, not built)
The owner's design: before a German campaign you pick the formation the whole squad belongs to, and it is the
difficulty. Wehrmacht is the baseline (no bonus, no penalty) and keeps the game's whole toolbox of roles. The elite
formations are stronger men but lose the complex roles: a Brandenburger or SS squad may end up with only officer,
medic, light rifleman and maybe gunner (no engineer, sapper, signaller, intelligence, scout, sniper, commando;
Brandenburgers and SS can't take commando, they already are). The game's roles: rifle, light, gunner, medic, scout,
sniper, comms (Signaller), engy, sapper, intel, commando, officer (squadMenu.lua roles).
- Draft tiers: Wehrmacht (normal, all roles), Fallschirmjäger (better morale/pin resist, no engineer/sapper),
  Waffen-SS (more health/morale, basic roles only), Brandenburger (best aim, harder to spot, basic roles only),
  maybe Volksgrenadier (weaker, all roles: the masochist pick).
- Watch: no Signaller means no artillery or air calls (radio calls go through a comms man): that is the real price
  of an elite pick, check the game's other radio paths before relying on it. An aim bonus is strong in this game:
  start small. Maybe less XP per kill for the stronger formations.
- Looks: Classic's groups already have the costumes. The 1.0 Pionier (pionierVisual.lua: dark helmet, rolled
  sleeves, pack with Panzerfaust, shovel, toolbox; tools/pionierPreview) is the engineer's look for Wehrmacht.
- Open: the story. 1.0's campaign is the 29th Division's war (briefings, letters, citations, memorial); either a
  rewritten "fighting retreat" or light alt-history texts. Operation Greif (Brandenburgers in US uniforms, the
  Ardennes sector) as a special event.

## Vanilla bug seen on the way
urb_engine ~11527 (vehicle AT hit): `randNbr(100) < 50 and tag ~= "howitzerExplosion" or tag ~= "atMineExplosion"
or tag ~= "precisionExplosion"` is always true, so `<tag>Explo` (e.g. tigerExplo) never runs; every non-glancing
hit is ATdirectHit.
