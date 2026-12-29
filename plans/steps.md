# Steps (2026-11-26)

One step at a time: the owner says "do step N". Each step ends with something to test in the game.
Background: [german-side.md](german-side.md) (analysis) and the owner's rule that no mod requires Modular Soldiers
(each carries the engine, the newest copy wins). Weapon art is dropped (the owner gave up on it): it stays out of the
engine.

## Part A: the Modular Soldiers engine travels with the mods

1. **Bundle the engine into one file.** A tool in modular-soldiers writes `dist/msEngine.lua` from rig, hands, props,
   dead, kits, poseEdits, poses, variants and paint (each kept as its own module inside the file; not weaponArt,
   not the F2 all-soldiers swap). The file registers a version; if a newer engine is already loaded it steps aside.
   The standalone Modular Soldiers loads the same engine plus its own extras (F2, viewer, weapon art only if present).
   Owner's framing: install Modular Soldiers to be sure of the newest engine; without it, a unit mod's own copy
   runs, maybe a bit older, and that's fine.
   Test: Modular Soldiers alone plays exactly as before.
   DONE (2026-11-26, Modular Soldiers 0.6.0): script_engine.lua, script_frame.lua, tools/bundle.py,
   engine/msEngine.lua, tests/engineTest (6 election cases pass). In game the same day: the engine line in the
   log, F2 baked 791 frames and swapped 713.
2. **Make the game patches safe to carry twice.** Rewrite Modular Soldiers' patches on the game's code so a second
   copy finds the line already done and does nothing; drop the engine's need for happiTweaks (modLibrary). Test:
   `qm.py check` with two mods carrying the patches; a battle with both on.
   DONE in code (2026-11-26, Modular Soldiers 0.7.0): the engine needs only 3 game patches, now in qm/engine.toml
   (the Infiltrators' 5 stay in qm.toml, this mod only); bundle.py also writes msEngine.toml and `--into <mod>`
   puts both files in a mod's qm/ folder with its id and priority; QuarterMaster itself refuses to rewrite a line
   another patch changed, so a second copy of the regexes is skipped (log note), the `after` line just repeats;
   script_paint.lua reads mod files itself (no happiTweaks). qm.py check reads qm/*.toml and skips git
   worktrees (modular-soldiers-limb-experiment has the same id and was shadowing the real repo). The real
   two-copies test comes with step 3 (look at the patched drawFiles.lua in the profile's Mods/qm/dump/).
3. **Stosstruppen carries the engine.** No more "requires modularSoldiers". Test: Modular Soldiers off, Stosstruppen
   on: the Stoss look shows, every other soldier has the game's sprites.
   DONE in code (2026-11-26, Stosstruppen 0.3.0): qm/msEngine.lua + qm/msEngine.toml (bundle.py --into, the
   manifest version is the carrying mod's), require("msEngine/stossTrupp") first in its append, no "requires"
   in mod.json. engineTest stossAlone / stossWithHome pass. First in-game run (both mods on): "2 copies found",
   Modular Soldiers' engine ran, but the patched drawFiles.lua had the body lookup wrapped twice (QuarterMaster
   applied both copies; my D42 reading was wrong). Fixed in engine 0.7.1: each regex also matches its own
   finished result and writes it back unchanged (simulated 3 copies: wrapped once). Waiting for a rerun and the
   Modular-Soldiers-off run.
   In game: with Modular Soldiers off, "engine 0.7.1 from stossTrupp (1 copy found)", body lookup wrapped once.
4. **Sturmgrenadiers and the Blackshirts too**, then new versions of all of them.
   DONE in code (2026-11-26): sturmGrenadiers 0.4.0, italianBlackshirts 0.3.0, sargeSidearm 0.2.0 (its animation
   needed the engine too) carry the engine; no mod.json requires Modular Soldiers any more. engineTest: 12 cases
   pass, including all four unit mods without Modular Soldiers (4 copies) and with it (5 copies). Same day: the
   launcher's 23 conflicts cleared (wrappers as `local orig = fn`, console keys).

## Part B: playing the Germans (Classic first)

5. **New mod, the look swap.** Your squad drawn with the game's German frames, the attackers with its US frames
   (analyze/brief borrow the nearest German frame). Test: a Classic match where everything looks swapped.
   DONE in code (2026-11-26): new mod germanSide 0.1.0 ("German Side", priority 25, linked), script_costume.lua
   wraps drawState0 and trades the allied_*/axis_* pictures only for the battle draw (read fresh each frame,
   put back even on error). Only tags "allied"/"axis" (riflemen, commandos); other units in step 8.
   In game the same day: the owner saw his Germans and "just killed a US soldier. Awesome."
6. **Names and ranks.** German names and ranks for your men, US ones on the enemy tooltips.
   DONE in code (2026-11-26, germanSide 0.2.0, script_names.lua): batiseur / firstNamer / batiseurAirborne give
   German surnames in Classic; the hover card (nonoSquare) shows the enemy's US unit name while it is drawn
   (.name itself untouched); soldierRankTell and the promotion tooltips (rankText_1-3 via rankTextSelector) in
   German (Schütze, Gefreiter, Unteroffizier, Feldwebel; Leutnant... Major). Left: the rank chevrons are
   pictures (rank_0-7, US) and need art; unit-mod names (Stosstruppen, Sturmgrenadier, Camicia Nera) unchanged.
7. **Voices.** Your men bark in German, the enemy chatters in English; missing German lines stay silent.
   DONE in code (2026-11-26, germanSide 0.3.0, script_voices.lua): while a Classic match is on (checked in a
   love.update wrapper) every US voice bank your side uses is refilled with the German bank of the same kind
   (idle, firing, reload, pinned, jam, hurt, bleed, casualty, melee, fall back; call-outs/orders/ability talk
   -> the 92 German battle shouts "germ"), speeches/jokes/debriefs silent; the German AI's banks get the US
   ones (germ -> firing, germIdle -> idle...). Put back outside Classic. German has far fewer lines (repeats).
   In game: "não tá tão ruim"; the Americans yelling "Man down!" is the fun part.
8. **Special units.** Sarge = German officer, US paras = Fallschirmjäger, Frenchies = Volkssturm; enemy SS = US
   commandos/Rangers, FJ = US paras, Feld = MPs...; your AT man fires a Panzerschreck (its frames and sounds).
   DONE in code (2026-11-26, germanSide 0.4.0): script_costume.lua is a table (DRAW_AS, unit tag -> the tag
   whose pictures it wears, built once from the loaded globals): allied<->axis, sarge<->officer, para<->fj,
   french<->volks, vg<->grunt (owner: the enemy VG as the sergeant-model "First"), crew->axis, ss/luft/feld ->
   allied, jager -> para. Sarge shows as "Feldwebel" on the card; Frenchies get German names; your men's card
   face uses faceBase2 (the game's grey shirt, owner's ask); bazookaSound <-> shrekShot (your AT man fires a
   Panzerschreck). Tests in germanSide/tests (costume, names, voices). Left: own pictures for SS/Luftwaffe/
   Feldgendarmerie/Jäger (Modular Soldiers later, owner: "when needed"); the unit mods' Germans keep their look.
   Revised with the owner the same day: Sarge is one of a kind (a legend), so he wears the Jäger smock (no
   Jäger can be hired on your side; enemy Jäger show as US paras); your bought Officer wears the German officer
   and Commandos the Brandenburgers (frie, the game's infiltrators) - by specialty (SPEC_DRAW: a gs* tag of
   their own during the draw only). Later: a look of his own for Sarge (Feldmütze, MP40, Knight's Cross).
   In game the same day: the three show as different models, as intended.
   Owner's further asks (2026-11-26), to place in later steps: the gun menu showing German weapons (step 12);
   your veterans get the Iron Cross save instead of the veteran save (sound/text/icon; new step after 12).
9. **Your Tiger.** A Tiger in the buy menu on your side: Tiger health, armour and glancing blows, takes your
   orders like a Sherman. Test: buy it, drive it, fight, see it leave at the end of its time.
   DONE in code (2026-11-26, germanSide 0.5.0, script_vehicles.lua): owner's call: the Tiger replaces the
   Churchill (both heavies, same glancing rule), same 20 TP; the game's spawnChurchill runs (allied, placed
   and ordered like your tanks; Classic vehicles stay until destroyed: operationalTimer 999), then tag/stats
   become the Tiger's (600 HP, speed 45, slow turret) with its sounds made by id; call sign "Tiger 131"-style.
   Button: our own code-drawn icon (script_icons.lua, Dunkelgelb Tiger with a Balkenkreuz on the game's round
   badge; tools/iconPreview renders it next to the Churchill's) and texts. The Sherman's German counterpart
   is for step 10 (owner first said Panther, then doubted it; Panzer IV is the closer match).
   Icon reworked with the owner the same day: drawn from his Tiger I side-view reference (lower, compact, long
   88, wheels half hidden under the hull side, Balkenkreuz on the turret), on the game's own button background
   (whiteCircle, as its weapon buttons do). Owner: "Agora sim, perfeito." Previews always in
   `D:/URB Game Systems/Pictures/german-side` since 2026-12-28 (the `iconPreview/out` paths below are from before; the tools make the pictures again).
10. **The other vehicles.** Your vehicles in German pictures, the enemy's in US ones; decide what replaces the StuG
    (no turret) on the US side.
    Checked first (2026-11-27, owner's worry about hitboxes): the game has no vehicle size at all. Every hit is
    measured from the vehicle's centre point with a distance set by the weapon (AT explosions atRadius 25-150,
    urb_engine.lua ~11522; small arms a dice roll by distance; click box 75x75 for every vehicle; "too close"
    100 px). What makes a vehicle is its tag and numbers: health, armour 1/2, speed, turret or hull-aimed gun
    (bodyGun, ai.lua ~3484/~3608), shell type (vehicleMainGunExplo by tag), Tiger/Churchill glancing rule, sounds.
    DONE in code (2026-11-27, germanSide 0.6.0; owner: "deixa você cozinhar"):
    - Your four tanks are real German machines (script_vehicles.lua CONVERT): Stuart -> Panzer IV (15 TP, was 12;
      owner: 25 would be unbuyable, the TP cap is 20), M10 -> StuG III (no turret, turns its hull to aim, no MG),
      Sherman -> Panther (20), Churchill -> Tiger (20). The US spawn runs, then the machine numbers (G.MACHINE
      list) come from the game's own German spawn run on a scratch list (gainz raised past its campaign gates),
      its id-keyed sounds move to our id, standarize() redoes atDam. The Tiger now goes the same way.
      createReplacementVehicle (engineer repairs a wreck) only knew US tags: the wreck answers to its US tag for
      that call, so a repaired Panther comes back a Panther (this also fixes the step-9 Tiger).
    - Your other vehicles keep their US machine (each has a job tied to its US tag: ambulance heals, halftrack
      spawn point + upgrades, M20 smoke, guns/artillery take orders; Puma/Kubel/222 run axis-only AIs) and wear
      German pictures; the enemy's wear US ones of the same weight (script_vehicleLooks.lua): Jeep/Kubel,
      M20/222, Greyhound/Puma, halftrack/251, ambulance->Opel, M5->Pak 38, howitzer/leFH 18, Mattress/Nebelwerfer,
      Bofors/Flak 38, .50/ZB 60; enemy Panzer IV->Sherman, StuG->M10 (turret drawn fixed), Panther and
      Tiger->Churchill, Opel->Deuce, Kettenkrad->Weasel, Paks->M5. During drawState0 each dressed vehicle wears a
      gsv<look> tag; a look missing a needed part keeps the own look (upgraded halftrack), a missing crewman is
      a blank. Bike, Benz, Flakpanzer, Wespe, Goliath, horse cart, bunker guns stay German.
    - Buttons: German texts; our Panzer IV/StuG/Panther/Tiger icons on the vehicle menu only (displayMNB2 with
      menu 7; officer_skill_3/playerSkillIcon4 are skill icons elsewhere too); hover card names your vehicles.
      Icons are a first draft: tools/iconPreview/out/compare_x6.png. The costume vehicles keep US button icons.
      Owner's icon notes the same day: outlines pure black like the game's (all four, Tiger too); Panther and StuG
      bigger (scale 1.16, the game's M10/Sherman icons reach the rim, 52 px wide); Panzer IV with the game's
      short 75 (its sprite has the early gun); StuG in the three-tone camo of the game's stug.png. Crosses only
      on the Tiger (no room on the others).
    - Owner's ask the same day: the halftrack's upgrades on the 251 too (script_halftrack.lua, "made looks"):
      the game's own overlay pictures (module crates 1-3, ring mounts 1-2) moved from the US bed onto the 251's
      (same scale, 84/86 px wide; the 251 bed point G.HT.sdkfzBed set by eye), mounts and radio crate painted
      grey, the radio's US star under a grey plate with a cross, the mount gunner = the 251's German gunner;
      the body is moved for mounts (the game's 50 px shift only applies to its own halfTrack tag).
      Preview: tools/halftrackPreview -> iconPreview/out/halftrack_compare.png.
      Owner's notes on it (liked it): the quad .50 looked cramped on the smaller 251 bed -> the quad becomes the
      251/21 "Drilling" (three MG 151 behind a shield), our own top-down drawing from his War Thunder reference;
      the mortar's US crewman -> the 251's German gunner (owner's pick over the rifleman); the T19 howitzer ->
      the 251/22's PaK 40 (owner's model-kit reference; our top-down drawing, barrel past the nose; it still
      fires as the T19's artillery underneath); upgrade-menu texts German (251/3 HQ, GrW 34, PaK 40, Drilling).
      The PaK 40 only traverses +-25 deg over the front (owner's ask; the game has no traverse limits at all):
      the mount is clamped to the hull's heading each frame, a target outside the arc skips the game's
      aim-and-fire (secondTurretMainGunActions*) and the parked halftrack turns its body toward it (pivot
      speed, 10 s timeout), then fires. The Drilling still turns all the way round.
    - Owner's in-game test (2026-11-27): Panzer IV fine, the Puma look shows the Jager riders painted on the
      game's Puma (he likes it); but the Kubelwagen fired the Jeep's .50 (sound and rate): weapons follow the
      tag. Fixed in script_vehicleWeapons.lua: your costume vehicles fire as their German counterpart (Jeep ->
      kubel, M20 -> sdkfz222, Greyhound -> puma, plain halftrack -> sdkfz) during the coax burst (two ai.lua
      pattern patches around the burst: fireAs / fireBack), where it lands (soldierHit2, soldierMissed2,
      vehicleMissed2 by shooter index) and aim-and-fire (vehicleVsInfantry / vehicleVsVehicle; the M20 aims as
      itself because the game's 222 reports camouflaged soldiers there); German coax rates at spawn; the
      Drilling's burst sounds 20 mm (AASound for fifty). Enemy costume vehicles sound and flash like their US
      look on the coax burst only; their damage stays German (vehicleHitBySmallArms gets the real tag).
      Test: tests/weapons.
    - Owner's second test (2026-11-27): your tanks stopped half way when they saw the enemy. The game halts a
      panzer4/stug/tiger 3 s per sighted infantryman (ai.lua ~4362, by tag, both sides; braking renews it,
      ~3472); the Panther and the US tanks never had it. Pattern patch germanSide-tankNoInfantryStop skips it
      for your converted tanks (G.keepsMoving); the enemy's still halt. Test in tests/vehicles.
    Test in game: buy each tank (StuG turning its hull to shoot), Panzer IV refused under 15 TP, Kubel/Puma looks
    on your side, Shermans/M10s/Churchills attacking.
11. **Planes and support.** Stuka / P-47 / P-38 / Me 262 pictures and announcements swapped for both sides.
    DONE in code (2026-11-27, germanSide 0.7.0; owner approved the table): your fighter (strafe, scout) <-> the
    German fighter, P-47 ground attack <-> Stuka, P-38 rocket strike <-> Me 262, C-47 (supplies, paras) <-> Ju 52.
    Planes are top-down pictures with the shadow painted in (pure black, 27-42% alpha), drawn in drawState0 from
    _G[plane.sprite]; yours fly right, theirs left. script_planes.lua builds each stand-in once: the plane split
    from its shadow, turned half round about its own middle, the shadow re-cast from the turned plane at the
    source's offset/size/alpha (light from the same side), placed where the other plane sat, with a 220 px
    margin (the C-47 is wider than the Ju 52's picture; plane.xoffset/yoffset move by it during the draw).
    Sounds (script_voices.lua PLANE_SOUNDS): P-47 incoming <-> Stuka siren, fighter strafes, P-38 <-> Me 262,
    C-47 <-> Ju 52; the German "air strike called" radio line -> a US airStrike line. Button texts: Me 262 rocket
    strike, Stuka ground attack, the officer skills 23/24. Tests: tests/planes, tests/voices; preview
    tools/planePreview -> iconPreview/out/planes_compare.png. Left: the support buttons' icons (P-38/P-47).
12. **Weapons.** German guns for your squad (K98, MP40, MG42: sounds and stats), US guns for the enemy.
    DONE in code (2026-11-27, germanSide 0.8.0; in-game test pending), script_weapons.lua: guns swap for real
    by tag (numbers, sound, pictures in hand, hover text all follow it). Every frame after the game's update,
    a soldier whose gun is on his side's list is re-armed with a fresh one: yours US -> German (OWN_GUNS),
    the attackers German -> US (ENEMY_GUNS: owner "armas americanas de verdade", so US guns only: Kar98k ->
    Garand, G43 -> Johnson, FG 42 -> T20, G98 -> Springfield, G33 and SVT -> M1 Carbine, VG -> M2, StG ->
    M2A1, MP 40 and PPSh -> M3, Beretta and MP 41 -> Thompson, ZB -> BAR, MG 15 -> Johnson LMG, MG 34 and
    MG 42 -> M1919, scoped K98 -> scoped Springfield, scoped G43 -> scoped Garand, PzB 39 -> Boys (British:
    the US had no AT rifle)). After the update means the spawn calls have already handed out the specials'
    gear by `weapon.tag == "k98"`. Kept both ways: shotgun (its bonus and slamin go by the tag, so not the
    slam-fire swap agreed below), silenced Sten (stealth by tag), MAS 36, Chauchat, the Vampir (IR by tag).
    Also swapped on your side: Match Garand -> G43, T22 -> StG 44, M1917 -> G98, Johnson LMG -> ZB 26.
    Supply-drop guns (lootables side_<tag>) turn German. Scoped G33/40 = scopedK98 + G.SCOPED_G33 (weaponCreator
    wrapper). script_weaponPictures.lua makes side_/top_ scopedG43 and scopedG33 (the game has none and draws
    _G["side_"..tag] for every soldier) and the gun menu's button pictures (German gun centred where the US one
    sat, origin fixed at 60,45); menu texts German, prices the same. Test: tests/guns (runs the game's own
    weaponCreator); previews: tools/weaponPreview -> weapons_compare, enemy_guns, gun_menu, scoped_rifles_x6.
    Design notes (2026-11-27, with the owner). Guns are made by weaponCreator(weapon, tag)
    (urb_engine.lua ~12876; an unknown tag becomes "k98"); every German gun has numbers, a sound and a side
    picture (side_<tag>, main.lua ~2669) except the scoped G43 (numbers only, never spawned).
    tools/weaponPreview -> iconPreview/out/weapons_compare.png shows the table with the game's pictures/numbers.
    Agreed so far (US -> German, by gun-menu slot): M1 Garand -> Kar98k (also your riflemen's default gun);
    Johnson -> G43; T20 -> FG 42; Springfield -> Gewehr 98; M1 Carbine -> SVT-40 (captured; Germans do
    spawn with it in vanilla Classic, ~1%); M2 Carbine -> VG 1-5 (owner's order: SVT, VG, StG); M2A1 -> StG 44; Sten -> MP 40;
    M3 -> Beretta 38; Thompson -> MP 41 (owner's order: range/ammo); BAR -> ZB vz. 26 (near-identical numbers);
    Bren -> MG 15; M1919 -> MG 34; Vickers -> MG 42; Scoped Garand -> G43 with a scope (we make its picture:
    the scope from side_scopedK98 put on side_g43); Scoped Springfield -> scoped Kar98k; shotgun -> slam-fire
    shotgun; your paras' carbine -> FG 42; Boys -> PzB 39.
    Owner's rules: never sell the StG 44 "Vampir" (irstg44: far stronger than its numbers); the PPSh is too
    strong for a cheap slot (65 rounds); the G33/40 (bolt, 5 rounds) is a massive nerf.
    Sniper tier 3 (Scoped Enfield) -> a new gun of ours, the G33/40 with a scope (owner's idea; picture made
    like the scoped G43's, script_weaponPictures.lua). Numbers: bolt 5, range 600, damage 120, bulk 8,
    jam 2 (owner: "pode ser").
    German guns the game has and the table doesn't use: PPSh-41 and StG 44 Vampir (too strong), plain G33/40,
    MAS 36 and Chauchat (captured French). Anything more would be guns of our own.
    Test in game: buy each gun-menu slot (pictures, names, what the soldier then holds and how it sounds), the
    attackers firing Garands/BARs/M1919s, a sniper with the scoped G33/40 (hover card, pinned pose).
    Follow-ups the same day (owner's second test): the enemy's V1s fly as the JB-2 Loon, the US copy (yellow,
    blue nose with stars, star-and-bar on the wings, painted like his museum photo; script_planes.lua
    G.loonPicture on the game's v1.png; preview iconPreview/out/loon_compare.png); enemy officers' ranks are US
    (germRankTell; rank 12 "Hitler" -> "Eisenhower"); the attackers' wave/blitz announcements name US units
    (anounceStuff whole-word swaps, script_names.lua: vanilla texts, happiTweaks' revenge blitz and Blitz
    Challenge); the enemy Volkssturm, already wearing the Frenchies' look, are the French Resistance, and a few
    shout ("Vive la Résistance!", floaty text + a deploy_frenchy line) when their blitz arrives. Left: the
    unit mods' blitzes (Stosstruppen, Sturmgrenadiers) still look and read German; classicSpecialists' intel
    labels; the dropped officer insignia pictures (germRank1-12) are German.
    Attacker uniforms (germanSide 0.9.0): `script_look.lua` draws Rangers (SS), Military Police (Feldgendarmerie),
    replacements (Volksgrenadiers), scouts (Jäger), Air Corps soldiers (Luftwaffe) and US officers in Lua.
    Their kits share the US rifleman's poses and have their own equipment and front-view bodies. The engine
    ships with germanSide. The Classic update dresses enemy soldiers after spawning and skips existing variants.
    Regression test: `tests/variants`.
    Reworked with the owner the same day: Replacement on the standard M1; Ranger with the 2nd Bn's blue
    diamond patch (lying across the left sleeve) and the orange helmet diamond cut by the back rim; Scout
    without frog-skin (plain HBT, burlap scrim, field glasses); Officer rebuilt on the 29th rifleman's own kit
    (game palette and helmet, white back stripe, no pack, belt/holster/glasses' case under the jacket, shoulder
    straps, no torso side-light; dead bare-headed). Owner's rule: the specialists look like the game's own US
    army (29th / First palettes) with their gear, not a third army. Not yet done for Ranger, MP, Scout, Air
    Corps, Replacement.
    Saves (same day): your veterans' save reads "Iron Cross save" with the Iron Cross sound, the enemy bearers'
    "veterancy save" with the veteran sound; a bearer's rally call is a US sergeant's line (floatyText wrapper
    in script_names.lua, sound pairs in script_voices.lua). Left: the Iron Cross icons over enemy bearers
    (iconCue "ironCross", the buff) and the HUD's iron crosses (mnb2.lua ~1212).
    The owner's own German voice lines (same day): sounds/<bank>_de_<n>.wav replaces the game's bank for your
    side (script_voices.lua, any bank, picked up by name, one pitch per slot). Recorded so far: rally (3
    lines), vetSaveVoice ("Das war knapp!", "Glück gehabt!"), rog ("Jawohl, Kommandant!", "Verstanden!"),
    tankKill ("Ha, ha, ha! Volltreffer!"). Cut from his OBS videos (mic = 2nd audio track) with ffmpeg,
    words checked with faster-whisper, levelled to the game's shouts (mean about -13 dB). Next: neg ("Nein!
    Das ist nicht möglich!", "Nein, Herr Kommandant!").
    Same evening: the first rog takes were spoken calmly (median pitch ~108 Hz; the game's German actor
    shouts at ~310-360 Hz, the owner's own shouts ~150-210 Hz), so he re-recorded them shouted (Voices.mp4):
    rog_de_1 "Jawohl, Kommandant!" (second retake, Voices2.mp4, ~150 Hz) and rog_de_2 "Jawohl!" (~185 Hz),
    plus letsGo_de_1 "Los, los, los!"
    (letsGo = "press on with the offensive", urb_engine ~29384). Found then: about 20 German lines by the
    game's actor sit unused in sounds/vo/axis (named files, never loaded): Jawohl x3, Verstanden x3, Na schön!
    Auf geht's!, Ausrücken!/Vorwärts!, Wir rücken aus!, Deckt mich! Ich rücke vor!, Feuer bereit!, Achtung!
    Rauchsignal!, Die sind nur zu sechst, das kriegen wir hin!, Wir müssen ihren Vormarsch stoppen!, Na los
    Jungs, lasst uns ausrücken!, Los, Jungs! Entweder sie oder wir!... Could fill rog, lineMove, letsGo,
    rally, smokeTalk from the game at runtime (nothing shipped); offered to the owner.
    Then the owner decided he doesn't want to hear his own voice, except rally_de_1 ("Steht auf, Männer! Das
    ist kein Kinderspiel!", which he likes): his other takes and the raw videos were moved out of the mod to
    <workspace>/bin/archive/voice-takes/germanSide-2026-11-27 (not deleted). script_voices.lua G.ACTOR_LINES now fills
    rog (73 slots: Jawohl x3, Verstanden x3, Wir rücken aus!, Ausrücken!, Deckt mich! Ich rücke vor!), rdy,
    groupRdy, letsGo, rally (3 actor lines + rally_de_1) and smokeTalk from those unused game files, loaded
    at runtime; the "_3_versions" files are cut at their pauses (G.splitTakes). vetSaveVoice is silent again,
    tankKill the German battle shouts.
    Owner's list of what's left (2026-11-27): the other vehicles' buy-menu icons (Kubelwagen, Puma, 222, 251,
    Opel, Pak 38, leFH 18, Nebelwerfer, Flak 38, ZB 60), the radio/support buttons (P-38/P-47 icons, calls), the
    Ranger upgrade for your men (a German equivalent), the gear items (grenades, rifle grenades, molotov,
    knife...: German pictures and names).
13. **Hard mode.** An option: your men weaker, theirs stronger.
    Owner's idea (2026-11-27, told by voice): hard mode means really reversing the stats, not only the looks. Your
    men get the game's German numbers: the starting six are plain Wehrmacht, "muito brega" (weak). In exchange
    you get what the game's Germans have:
    - The officer ranks. Your Officer does not stop at level 4 in Classic: he climbs the German officer's
      ranks (11+), and a higher rank gives better abilities. (Owner first said the Sarge is the officer, then
      changed it the same day: the Sarge stays the Jäger, "a super Jäger" (Urb says a Jäger sarge is good).
      Brandenburgers take the commando's place but are not 1-for-1: "like super commandos". They are still a
      group (any job): what they carry from the commando is the endless grenades and no panicking.)
    - Reinforcement buttons by group instead of by job (rifleman, medic, engineer...): a button for SS (a bit
      stronger), one for Brandenburgers (the commandos: the "key" so the player isn't wrecked), and the unit
      mods' troops when installed (Stosstruppen...).
    Game facts (Classic, 2026-11-27): your button soldier = HP 100, skill 20 + roll, levels to 5 (xp 25/50/75/100,
    +d10 skill each); the German = HP 50 + 4*skillCreep, skill 6, morale 50 + 3*skillCreep, speed 50, k98
    (skillCreep = wave/20, used only for them). Groups over a plain German: SS +45 HP/+10 skill/+45 morale,
    FJ +25/+5/+25, Feld +100 HP, Luft +25 HP skill x0.85, Volkssturm half HP/morale, Jäger fast + g33. Rank
    already drives the German officer's orders (range 335 + 50*rank; focus, all-around, peel back, reinforce =
    randNbr(2+rank) free men, mass unpin) and your officer's Tactical radius (200 + 50*germRank; yours are 0).
    Reinforcement buttons: mnb2.lua ~4812 (mnb2CallReinfButton(type, cost)).
    Owner's decisions (2026-11-27): full reversal (the Americans get your soldiers' numbers: HP 100, skill 20+,
    plus the wave bonus); the 6-man rule off in hard mode; the officer keeps earning XP past level 5 and each 25 XP
    is a rank (Leutnant ... General, 1-12), each rank widening his orders. Reinforcements: pick a group, then a
    job; the price = the group's base + the job's extra (owner liked this one best; table to agree). Groups
    include Stosstruppen and Sturmgrenadiers when those mods are on.
    Later the same day the owner widened it: a Germans / US toggle at the top of the main menu. Germans = all of
    the above (hard mode IS the German side, not an extra) plus the looks, names, buttons; US = the game as it is
    (G.active() becomes "Classic and the German side chosen"). The German side has its own save (stats, ribbons,
    career XP, VC from zero). QuarterMaster's slots carry only a fixed list of files (qm-manager profiles.rs
    SAVE_FILES: saveMNB2/3.lua, saveMNBclassic.lua, backUp.lua, their .prev, saveModSettings.lua, mod_settings.lua,
    save_meta.json), so a file of our own would be shared by every slot: the German career has to live inside
    the game's own Classic save (to check how it is written).
    classicSpecialists' Intel, Sapper and Light: not on the German menu at first; later German jobs that call
    its code when it is on (Sapper = Sturmpionier, Intel = Abwehr; Light is the Jäger group).
    (QuarterMaster 2 has faction mods, faction.toml, but the faction is picked in the launcher per side, not in
    the game, and it covers looks/weapons/classes, not a two-sided toggle; we keep our own switch.)
    Build order agreed: 13a switch + careers, 13b reversed numbers + 6-man rule off, 13c group -> job menu
    and prices, 13d officer ranks, 13e Stoss/Sturm groups, then Sturmpionier/Abwehr.
    13a DONE (germanSide 0.10.0, 2026-11-27; in-game test pending): script_side.lua. Two buttons top left of
    the main menu (U.S. Army with a star, Wehrmacht with a Balkenkreuz; preview iconPreview/out/side_switch.png
    from tools/sidePreview). G.active() = Classic and player.gsSide == "german". saveMNB2.lua holds the side last
    played with the other inside (player.gsOther; a two-career copy of the owner's 4.3 MB save serialized to 8.6
    MB and loaded back in 0.1 s). A line patched before menu_classicButton's "done loading profiles" print puts
    the chosen side on top (a side never played starts from newProfile). The menu profile's copy of the Classic
    numbers (G.MIRROR: best wave, Classic rank/XP, VC, para, trench; plus Classic ribbons, isMNB2Rib) is traded
    on each switch (player.gsMirror), so the Career page and what the game hands to Classic follow the side.
    Options > reset Classic resets only the chosen side. Test: tests/side. Not handled: vcRun's attempt stamp
    is per save, not per side; the game's own wipes (op_resetBoth, the old-profile reset in updateProfile)
    still wipe both careers.
    13b DONE (same version, 2026-11-27; in-game test pending): script_hardMode.lua, German side only, not in
    trench mode. Your men (allied, playerControlled) are turned once each (dude.gsReversed, saved): health x0.5,
    skill x0.3 (a 31 rifleman = 9, medic 15 = 5, commando 40 = 12), morale +20 (30 -> 50); relative bonuses
    of the buttons stay. Attackers, in a spawnAxisTroops wrapper (before the SS/FJ/... converters): +50
    health, skill 6 swapped for the US roll (20 + exploding d10, ~31), morale -20; the wave bonus stays on top.
    sizeControl is skipped (6-man rule off) and happiTweaks' squad eye hides. Numbers in G.REVERSE. Speed is
    not swapped (Classic Germans walk at 50, your men 85): to ask the owner. Test: tests/hardMode.
    13c DONE (same version, 2026-11-27; in-game test pending; owner: "vai ser muito bruto"): script_reinforcements.lua.
    On the German side the reinforcements button opens our bar (mnb2MenuDisplay 44, so the game's recruit
    bar and classicSpecialists' Intel/Sapper/Light buttons stay away): 8 groups (medallions with the game's
    top-down picture of the unit and the group's price), the paradrop, the Sarge, back; a group opens its jobs
    (the game's spec icons, total price on each). Buying = the game's mnb2CallReinfButton(job type, price),
    then German numbers (G.reverseOwn) and the group's changes (taken from the game's createSS / createFJs /
    createFelds / luftefy / volksify / jagerify): Volkssturm 1 TP half health and morale; Wehrmacht 2; Luftwaffe
    2 +25 health, skill x0.85, hold fast; Jäger 3 fast, eyes x2, G33/40; Fallschirmjäger 3 +25/+5/+25, FG 42...;
    Feldgendarmerie 3 +100 health, MP 41; SS 4 +45/+10/+45, StG/MP 40...; Brandenburger 5 +35/+12/+30, endless
    grenades, no panic (gsNoPanic, two patched spec checks). Jobs add 0-2 TP (Schütze, Sanitäter, Besatzung +0;
    Pionier, Funker, Panzerschreck, Offizier +1; MG, sniper, mortar +2): 1 to 7 TP. A group's gun list only
    for riflemen. Looks: soldier.gsGroup -> the game's ss/fj/luft/feld/volks/jager/frie pictures (costume
    GROUP_DRAW; an officer keeps the officer's). The Sarge = super Jäger: German numbers, the Jäger's changes,
    +40 health, +15 skill (103 health, skill ~26). Test: tests/reinforcements; preview iconPreview/out/
    reinf_bar.png (tools/reinfPreview).
    Owner's first test (same evening): prices far too high for men this weak. Now groups Volkssturm,
    Wehrmacht, Luftwaffe 1; Jäger, FJ, Feld 2; SS 3; Brandenburger 4; jobs +0, except Panzerschreck, MG,
    sniper, mortar and officer +1: 1 to 5 TP. (His Brandenburger medic at skill 17 is as designed: the
    game halves a medic's skill, x0.3 for German numbers, +12 Brandenburger.)
    Morale flipped (same evening, owner: like a reversed Darkest Dungeon, the humans carry the sanity meter,
    "compensating that your soldiers miss a lot by draining the morale of the enemy"): script_morale.lua.
    The game gives morale loss and panic to the allied side only; its Germans run on "momentum" (always
    forward) and use morale only for pins. On the German side: attackers lose morale from every shot of
    yours that misses them (MG 2), wounds (up to damage/3), a buddy dying within 350 px (10 + XP/2), and at 0
    break (patched panic rule, ai.lua ~5715): fall back 600-1200 px, momentum -40 (keep to cover), a US panic
    line; your men never lose morale to fire or deaths and never panic. Their US officers' rally (massUnpin)
    sets them back to 25. Trench mode untouched. Test: tests/morale.
    Owner's second test: attackers never retreated ("way stronger, all the way to the back"); the single
    targetx nudge was lost because the German AI re-picks its target all the time. Now a broken attacker
    ROUTS: 15 s (G.MORALE.routTime) of being sent every frame (love.update, after the game) to a point
    1500-2500 px back at 1.6x speed, never pinned or stopped on the way, then momentum -60 (keeps to cover)
    and comes again; a break costs the men within 250 px 10 morale (it spreads). Drain raised: miss 2, MG
    miss 4, wounds up to half the damage, a buddy's death 15 + XP/2. He also said the squads make it
    "doable" (crowd control), and wants the rank / level-up pictures (the game's US chevrons, rank_0-7) to be
    German ranks: to do.
    Guns (owner: "I'm paying a super high price and I'm still gambling for better guns"): every group above
    the Wehrmacht now always carries its own gun, and every job does except those whose gun is the job (MG,
    sniper, pioneer's shotgun, crew's SMG, the Sarge: G.KEEPS_OWN_GUN). Then (owner: "the weapons should
    match what the game could give them") the lists are the game's own per unit, weighted like its rolls
    (ai.lua createFJs/createFelds/createLuft/createSS/createVolksSturm; MGs come with the MG job): Luftwaffe
    MP 40 / Beretta 38 / G 43 / StG 44; FJ FG 42 most, MP 40, G 43, StG 44, Beretta; Feld MP 41 most, MP 40, G
    43, StG 44, G33/40; SS StG 44 most, MP 40, G 43, Beretta; Volkssturm (40%) G98, VG 1-5, a rare SMG / G 43 /
    StG; Jäger: the game gives only the G33/40, the owner added MP 40 and a rarer FG 42 (3:2:1);
    Brandenburger MP 40 / StG 44 / Beretta (the game's commando carries an SMG). Wehrmacht keeps the Kar98k.
    13d DONE (same evening, owner: "let you cook"; in-game test pending): script_ranks.lua. Pictures: on the
    German side the battle draw swaps the game's US rank_0-8 for shoulder straps: our own for the men
    (Schütze plain, Gefreiter a down chevron, Unteroffizier silver braid, Feldwebel braid + pip, matching
    script_names' rank words), the game's own German boards germRank1-5 for the officer levels (Leutnant ...
    Oberstleutnant). Preview iconPreview/out/ranks_compare.png (tools/rankPreview). Your officer: germRank =
    1 + XP/25 up to 11 (Leutnant ... Generalfeldmarschall; the game's germRank12 "Hitler" never used),
    "Befördert: <rank>" on promotion, his name/rank text and hover-card board follow it (patched line ~7975);
    the game's massTactical already reaches 200 + 50 x germRank; Rally/Tactical waits x(1 - 0.05 per rank
    above 1). Orders like the game's German officers: when one of your men dies within 335 + 50 x rank in his
    sight, d10 < rank + 5, then a wait of max(5, d100 - 10 x rank) s: reinforcements (1 to 1 + rank/2 free
    Wehrmacht men, G.enlistFree: no TP, no VC count, the open bar kept), "Keine Angst" (massUnpin) or
    all-round defence (performAllAround, free). Test: tests/ranks.
    Iron Cross call (owner: the officer should do the Iron Cross trigger too): the game's bearers (1 German in
    100, ai.lua ~7590) shout "Folgt mir, Kameraden!" (ironCrossCall, the game's German line) and give every
    friend within 200 px the "iron cross" buff (60 s: damage taken -15, damage +10, aim +5) with a cross
    icon. Your officer now does it: checked every 2 s while an attacker is within 1000 px, odds (friends in
    his circle x 10)%, then a 180 s wait (x his rank factor); circle 200 + 20 px a rank (G.IRON_CROSS).
    Owner's third test (2026-11-29): mass hysteria, and a panic could fire twice in a row (the hits kept
    coming while the man ran, and the game's panic block runs again at 0). Now each man breaks on his own
    (MORALE.spread 0; the game's own side has no chain panic either) and a routing man neither panics again
    nor loses morale. The attackers' plain Kar98k was an M1 Garand (semi, 8 rounds) and out-shot his men: now
    a Springfield (bolt, 5, like the Kar98k); G98 -> M1917. A scout's reveal showed a crowd behind the trees
    far back (routed men holding cover there): open question, desertion?
    Owner's idea, same day: on the German side, fight an AI that DEFENDS (the VC-Bot, tools/vcBot, trained in
    another session, plays the game's own side through its buttons). Discussed, not decided: see the chat. The Brandenburgers' "never panic" became
    moot, so (owner agreed) it is pinResist 50 instead (rolled twice: pinned a quarter as often); the two
    gsNoPanic patches were removed.
    Squads (owner agreed the numbers, same evening; built): a purchase = the man you chose + the group's
    other men for free: Volkssturm 3 men 1 TP, Wehrmacht 2/1, Luftwaffe 2/1, Jäger 3/2, FJ 2/2, Feld 2/2, SS
    2/3, Brandenburger 2/4 (+ the job's extra). The others' jobs: 75% rifle, 10% MG, 10% medic, 5%
    Panzerschreck (G.EXTRA_JOBS), each through the game's recruit at 0 TP, standing 30 px apart. Balance check
    behind it: a man's worth ~ sqrt(aim x health) (fights go by the square of numbers), Wehrmacht man = 1, an
    attacker ~2.6; vanilla gives ~2.4 such men per TP against its attackers, the squads give ~1.3-2.2. A
    squad counts as one deploy toward the VC's 2,500 (I chose it; the owner didn't say). The bar shows "x3"
    on each group. Still to watch: the portrait bar overflows past ~20 men (60 px icons).
14. **Blitzes of our own** (owner, 2026-11-27: "criar os nossos próprios blitzes"): American ones for the
    attackers, registered through happiTweaks' MF.addRevengeBlitz like the unit mods'. To design together.

15. **Ribbons** (owner, 2026-12-13: rename the ribbons, redraw some, keep the very specific ones like BBQ).
    Built (0.11.0, in-game test pending; owner to give his final list after seeing it): script_ribbons.lua. On
    the German side (menu gsWantSide, Classic gsSide) the 29 Classic ribbons' globals (ribName_/ribDesc_/rib<n>)
    hold German decorations; the US side gets the game's back. Names: Iron Cross family on 63/64/68/69/107, War
    Merit on 61/71-73, badges and shields on the rest (made-up names flagged madeUp: 74, 76, 86, 106). Texts
    changed only where they name a side's units (68, 81, 85, 87, 107). 23 pictures drawn in code (real ribbon
    colours, plain devices, no symbols); 74, 77, 86, 106 keep the game's. 82's crossed rifles were the US
    infantry's: owner asked for German ones, now two of the game's own Kar98ks (side_k98, recoloured
    at runtime to the pale metal, owner's idea; drawn ones only if that picture is missing). 87's tank redrawn as a proper
    silhouette (owner liked it; gold braid = the 5-tank badge, offered). Owner: "ribbons are done".
    107 (the VC's slot, Ritterkreuz mit Eichenlaub) got its own rule on the German side (owner, same day: the
    VC turned a bravery medal into patience, and suffering it twice is a pain): hold the Ritterkreuz (69),
    then reach wave 150 in ONE game with at most one man deployed per 4 waves (starting men free; counted
    like the VC's mnb2vcDeploy, a squad = 1). A game over the pace says so once and can't earn it; the next
    can. Picture redrawn after the owner's photo of the real one: 69's cross hanging under the oak-leaf
    clasp, the middle leaf in front. Reward unchanged (the free paradrop; our bar's paradrop is the game's
    button, so it honours it).
    Then the owner made it a ladder (same day), so nothing gets locked by an early mistake and each step only
    starts once the one before is held: 69 Ritterkreuz (the game's Medal of Honor rule) -> 83 Ritterkreuz mit
    Eichenlaub (replaces the Infantry Specialist / Allgemeines Sturmabzeichen: from the moment you hold 69,
    50 games that reach wave 50 (owner's pick against start-and-quit spam) with fewer than 1000 men in all;
    1000 men first = out of reach for good, said once) -> 107 Ritterkreuz mit Eichenlaub und Schwertern (hold
    83, then the one-game feat above; the owner's photo was this grade). Men counted like the VC (squad = 1,
    officer's free men 0, a game's starting men free). Rewards stay the game's (83 taunt -5 s, 107 free drop).
    Pictures: 69 the cross; 83 cross under the oak-leaf clasp; 107 the same with swords, hilts out the sides.
    G.LADDER holds the numbers.
    Revised the same day with the owner: Swords at wave 300 ("150 is way too easy"); the Eichenlaub's
    games count from wave 75 (owner: 50 is the para challenge's, 75 this one, 300 the Swords); its reward
    = a 20% chance of one more man in each squad bought (free, not a deploy; announced like the game's
    ribbon procs) + the game's taunt bonus, one reward only (a x2 skill and a +0..3 skill roll were tried
    and dropped). Counts are in deploys (a squad is one).
    No hints or progress at all, on purpose (owner: like the game's VC, "you have to do a lot of mental
    work"); the rules are only in the ribbons' own texts, seen once earned.
    Preview
    iconPreview/out/ribbons_compare.png (tools/ribbonPreview); test tests/ribbons.

16. **Infantry design** (owner, 2026-12-13). Squads stay, controlling them is part of the challenge (no
    follow-the-leader, no auto groups). Group icons: kept the game's infantry pictures (my drawn symbols were
    not good enough; the owner may draw 46x46 ones later). AT: the owner first wanted the AT job gone and
    Panzerfaust / improved Panzerfaust / Panzerschreck as bought items (the game already has them as loot
    your men can carry and fire), then decided a 1 TP Panzerfaust would be too strong: the AT job stays, but
    he carries a Panzerschreck the way the game's German gunners do (script_costume.lua armPanzerschreck:
    for the draw only, pack_zook = pack_shrek on his back, and aiming / just fired = the German frames
    bazooka1/2 with pack_shrek2 held up). Not done: the attackers' AT men still carry the German
    Panzerschreck / Panzerfaust pictures (the US should have bazookas).
    Fixed (2026-12-13): the free men (a squad's extras, an officer's reinforcements) went through the
    game's recruit at 0 TP and could roll ribbon 61's "Cost cancelled by War Effort ribbon" (1 in 100),
    sound and message for nothing; now that roll sees no ribbon for a free man (its own
    checkRibCondition still does). Still open: a ribbon-85 commando's M3 is replaced by the group's gun.

17. **More TP: Beute and Gefangene** (2026-12-13, owner: "units consume way too much"; script_spoils.lua,
    tests/spoils). The game's Classic TP (+1 a wave, HQ idlers, HQ halftrack, sit rep, left-edge refund) was
    tuned for the US side. Owner picked two of five ideas (the others: Funker supply chance per wave, fair
    squad refunds at the left edge, Hauptmann+ free sit rep):
    - Beute: a dead American drops a crate of captured US supplies 10% of the time (a loot crate,
      `loot_Beute`, the game's K-ration picture, 60 s); picking it up gives +1 TP (giveTp).
    - Gefangene: an American who broke (routing, or still keeping to cover after it, momentum < 0) gives
      himself up when one of your men (above 10 health) gets within 50 px: "Hände hoch!", +1 TP, he leaves
      the field like the game's left-edge tacDraw (no body, no kill, no Beute).
    Numbers in G.SPOILS. In-game test pending: how often a rout is catchable at our men's speed.

18. **Against Volkssturm spam** (2026-12-14, owner's first play: 50 Volkssturm overwhelm the Americans).
    The math: per TP the Volkssturm were the best buy (3 rifles, strength ~45) and the SS the worst (0.67
    rifles, ~28), and every miss drains American morale, so volume of fire won; the game's 6-man rule was
    off on our side. Built with the owner's ideas:
    - What the Americans see (script_crowd.lua, G.CROWD): your men in the open (squadSizer) above 12 bring
      +1 American per 3 per wave (max +12); fire missions (the game's arty / WP / airburst, sized by the
      crowd but capped at 60 men; strafe 20%) at (men-6)/3000 a second, x10 above 24, one a minute at most;
      from 30 men a vehicle, from 35 a commando team (3, 4 from 50 men).
      2026-12-16 (owner, after a co-op game overwhelmed by vehicles: "the more units the US soldiers see,
      the stronger it becomes. That's all"): no more random fire missions. Each wave, by the men seen then
      above 12: +1 American per 3 (max 20), 1 artillery shell per 4 (max 8), from 35 a commando team
      every 2nd wave, from 45 a vehicle every 3rd wave. The game's own crowd control after wave 100
      (mnb2.lua:639: (all your men - 12)% a wave of a Combined Force, 3 vehicles + as many men; the
      "20-man rule" the owner hit) is off on our side. Later the same day the owner hit the crowd's artillery
      in game ("I literally asked for you to not do that"): the shells are gone, a crowd brings no artillery.
      Then the owner picked the Americans' calls for a crowd (G.CROWD_CALLS): artillery, heavy mortars,
      airburst, a strafing run (the enemy fighter), a ground attack (the enemy Stuka run, the P-47 on this
      side); no white phosphorus ("kind of mid"); no bomb drop or rocket strike (only your side has them in
      the game). One call per 8 men above 12, at most 3 a wave, each at one of your men not under a cam net.
    - script_horseCart.lua: the Americans' horse cart wears US riders (its Gunner picture recoloured from
      field grey-green to olive drab, tools/cartPreview); your Pferdewagen on the radio menu (5 TP, a radio
      man or HQ): the game's cart with German riders comes from behind your line and unloads 7 Wehrmacht men
      at your front line, then leaves. tests/horseCartGame runs it in the real game headless. Open: the owner is thinking about how buying
      units should change against Volkssturm spam.
    - script_blitz.lua (owner, 2026-12-17: "the US was the one attacking ... with force", more panic;
      the Scouts were the weakest blitz). Same day, "clean all of them and make our own list": the game's
      14 blitz rolls only decide when (held back inside its wave, counted); what comes is picked by weight
      from G.AMERICAN_BLITZES (the game's 11 American-looking ones + Sherman platoon, M10 tank destroyers,
      cavalry recon of Greyhound/M20s/Jeeps, Deuce trucks with GIs; no V1, Goliath or motorbikes), plus 14
      extra rolls (about twice as many; ~1 a wave at wave 300). Armour keeps the no-tanks directive.
      happiTweaks' revenge blitzes and Blitz Challenge are not touched yet. The Scouts (Jäger, spawn at x 50 behind your line) each throw a smoke
      grenade 220-360 px ahead as they arrive (the game's fragThrow1 -> throwSmoke, as smokeOut does) and
      keep one more; a Scout who breaks behind your line routs west to the map edge, not east through
      your men (where he was taken prisoner). tests/blitzGame runs it in the real game headless.
    - script_engineers.lua (owner, 2026-12-17, after 0.15.0: US engineers dig in "using data such as where
      death happens, lines of sight"): teams of 2 from wave 10 (25% a wave) and a "Combat engineers" blitz.
      Site = best of a grid 350-1200 px ahead of your line: deaths near it (fading map, half life 180 s) x3,
      your men it sees (G.sees: los2's rules from a spot, blockers gathered once, 20 px steps; ~2 ms a search)
      x2, distance from your men x2; never within 320 px of them, in a building/water/cover. The first engineer
      there throws smoke toward your nearest man (the game's throwSmoke), then they dig the game's foxhole
      (createImprovisedTrench, 8 s) and trench (createMNB2Trench, 25 s more). Up to 5 Americans hold a work
      (places along its cover, momentum -30) while it sees your men. Routing speed capped (routTop 80: Scouts
      ran at 150). tests/engineersGame.
    - Radio menu, German (owner picked my list, 2026-12-17): ten calls renamed (texts in script_vehicles.lua
      TEXTS); four new ones in the US-only calls' buttons, at the game's prices, through its radio procedure
      (script_radio.lua, a patched line before soldierAI's callID chain): bomb drop -> 2 Goliaths (drive to
      the spot, blow on an enemy in sight or after 15 s there), WP -> Nebelwerfer salvo (12 rockets),
      B-17 -> your own V-1 (keeps its picture: sprite gsOwnV1), air superiority -> Ju 52 Panzerfaust drop
      (2, by the radio man). tests/radioGame. Enemy StuGs drawn as M10s get the game's M10 turret
      (script_vehicles.lua G.ENEMY_M10). New icons for all 14 vehicle and 14 radio buttons
      (script_menuIcons.lua; tools/menuIconPreview).
    - script_turncoats.lua (owner, 2026-12-17: the Americans use "the player's" actionable intel; "a nasty
      tool"): the game's carriers (1 in 300 past randNbr(200) < wave) spend it at any range once any
      American sees (los2, detectRange, no cam net) 4+ of your men within 100 px of one man; after 90 s
      held, on the best seen spot even if one man (ties: most XP). Everyone in the circle but officers and
      the Sarge goes over: faction axis, tag "volks" (Resistance look, the game's Volkssturm ways), an
      Osttruppen name. Your men can't use the item: it turns in for 20 XP (the medal gives 3). Host only
      in co-op. tests/turncoatsGame. Open: the owner was unsure about "your strongest guy" as the target
      when there is no bunch (it is only the tie-break now).
    - Commandos (owner's idea): the engine's red-beret commando kit (G.COMMANDO, worn by mark gsUsCommando
      on a Wehrmacht body), +60 health, +12 skill, Thompson / M3, endless grenades (none drop), pin resist
      75, never break.
    - Rangers (the game's SS): never break, permanent hold fast, mostly M1 Garand (+ BAR, Thompson).
    - Fear by shooter (G.FEAR, owner: "screamer rounds"): a miss costs morale x0.5 Volkssturm ... x1.5 SS
      and Brandenburger.
    - The American officer's charge (owner's idea, G.CHARGE): 2+ broken men within 400 px -> everyone
      within 400 px gets +50 morale, stops running, momentum 60 (pushes); "On your feet! Follow me!" and
      the game's US rally voice; each officer every 60 s.
    - SS: 3 men per squad (was 2), pin resist 25.
    - Combat skill per group (owner's "combat level": "buying a more expensive unit makes more sense"):
      the plain German is now ~15 (REVERSE.ownSkill 0.3 -> 0.48: the game's 31 -> 15), each group scaled
      to its skillAt for a typical man: Volkssturm 10, Wehrmacht 15, Luftwaffe 13, Jäger 18 (ours),
      Fallschirmjäger 22, Feldgendarmerie 10, SS 25 (ours), Brandenburger 30 ("carbon copies of the US
      soldiers"). The roll and the job still show (a Brandenburger medic 14). Sarge 35.
      Per man (sqrt(skill x health)): Volks 16, Wehr 27, Jäger 30, Luft 31, Feld 39, FJ 41, SS 49, Brand 50;
      per TP the Luftwaffe (1 TP, 62) is now the best buy: watch for Luftwaffe spam.
    - Ranks stay +5/+10/+15 (owner: "good for me"); the promotion text says "skill", not the game's "%".
    - Elite looks (owner: "an elite version of the unit, but it's not like an actual Ranger", appearing
      "like an officer"): the game's SS wave stays Rangers (diamond patch, orange helmet diamond: the 2nd
      Battalion's, the black bar stands for its "2"). A plain rifleman rolls once, 1 in 200 (G.ELITE;
      officers are 1 in 100; ~1-2 by wave 100, ~7 by wave 300): a 29th Division assault man (blue-and-gray
      patch) or a Big Red One veteran (red 1 on a dark olive shield), in the Ranger's assault kit without
      the helmet diamond (G.ELITE_LOOKS, worn by mark gsEliteKit), SS numbers on top, fighting as a
      Ranger. History: the 29th's own 29th Ranger Battalion (1942-43). Preview: lovec
      tools/elitePreview -> tools/iconPreview/out/elite_looks.png. History told to the owner: at Omaha the
      29th (National Guard) were the green ones, the 1st the veterans; the Ranger patch was Rangers-only
      (the "Sunoco patch"); replacements often had bare sleeves. Not done: division patches on the plain
      riflemen (they wear the game's own pictures, so it would mean drawing them in a kit of ours).
    - The officers' ribbons (owner: "reaching rank 11 on an officer, especially a Volksturm, should be its
      own ribbon"; script_ribbons.lua G.OFFICER_RIBS). An officer reaches Generalfeldmarschall at 250 XP
      (~10,000 damage dealt himself: XP = damage / 10 / his game level, level 5 from 100 XP on).
      201 Marschallstab (any officer): officers start as Oberleutnant. 202 Marschallstab des
      Volkssturms (a Volkssturm officer): Volkssturm morale not halved, 70% better guns, and a free
      Volkssturm officer + 2 men every game (not deploys). Pictures: a red velvet baton with gold caps
      on the generals' red / gold / field grey; 202 on dark field grey with the game's Kar98k behind it.
      Kept out of player.ribs (the game draws and names every number there; with the mod off an unknown
      one would crash it): player.gsOfficerRibs, traded like the Classic numbers (G.MIRROR), handed to
      the menu profile with storeRibs / saveRibs, and added to player.ribs only while the Career page
      (menuPage 2: drawState1, buttonUpdateMenu) is drawn.

19. **Co-op** (2026-12-14, owner: "Real support, now"; script_coop.lua, tests/coop; co-op side: mnb-coop 1.3.0's
    extension table, its DESIGN.md "Other mods"). Found: the co-op mirrors the host's whole `player` to teammates,
    so player.gsSide reaches them and every look of ours draws there by itself; its update returns before ours on
    a teammate's window (it loads later), so our gameplay stays on the host by itself. What needed work:
    - The bar: the open group was our own variable (G.openGroup), which the host can't know per teammate; now it
      is the menu number (44 groups, 45-52 a group's jobs; the co-op sends a teammate's menu number with each
      click). The co-op learned other mods' HUD labels (mnbCoopExtensions.hudLabels): group / Back local, job
      buttons run on the host with that teammate's wallet, the squad theirs.
    - Looks built in our update (rank and ribbon pictures) run on teammates through mnbCoopExtensions.watchFrame.
    - Sounds: the co-op names a sound by the global it was loaded into, so teammates must not swap voices (they'd
      play a swapped line under the host's name); our own sounds (recorded line, silence) get names of their own
      (gsVoice_<bank>_<i>, gsSilence: mnbCoopExtensions.sourceNames), made on teammates too.
    - Crowd: co-op Classic allows the team twice the game's 6 (coopSizeLimit 12), so G.crowd() = seen /
      (limit / 6). Defense: west-side Americans (coopSide "L") rout west, never past the defense's west edge.
    - Officer ribbons moved to 301/302: the co-op's own ribbons are 201-203 (0.13.0 saves renumbered when read).
    - mod.json "coop": "both". Not tried in game (two copies: mnb-coop's "Launch Two Games.bat").

20. **The infantry tree** (2026-12-16, owner). The problem: Volkssturm at 1 TP for 3 men with any job, so
    Volkssturm mortar squads were the best buy. BUILT the same day (uncommitted, in-game test pending):
    Volkssturm 2 TP, Wehrmacht 1 (owner: "Volkssturm becomes 2 and Wehrmacht becomes 1"), other groups as
    they were; jobs per group (G.GROUPS noJobs) and job price = max(group + extra, min) (G.JOBS: AT +1/2,
    MG +1/3, sniper +2/4, mortar +3/5 = the game's own mortar man, officer +1/3); bought officers fight
    (G.OFFICER_FIGHTER: skill at least the group's + 10, +25 health); script_groups.lua: the Volkssturm
    refill (G.VOLKS_REFILL), the Luftwaffe's spreading hold fast (G.LUFT_STEADY: 5% per airman every 10 s,
    max 50%, 250 px), SS counter-intelligence (G.SS_INTEL: 10% per SS that a US barrage lands on the US line,
    max 50%) and counter-battery (G.SS_BATTERY: 5% x SS x barrages landed, max 60%: your guns answer with
    alliedArtyPrefire on the US line). SS health 140 (+90; the game's SS get +45 twice, a bug, but Germans
    aren't healed, so the owner counts it as a feature: max health 140 too). Tests: tests/groups, tests/reinforcements. Not built yet: gun menu
    prices, the hare icon, FJ "best combat", placeables. The owner's notes as they came:
    - The Wehrmacht is the main unit, every job (mortars, snipers, MGs are fine there).
    - Volkssturm lose the mortar, sniper, MG and pioneer jobs (or get unique, nerfed
      ones: a "gunner" with an MP 40 instead of an MG; a meat grinder). Their edge: the game's own Volkssturm
      rule, mirrored ("follow the German rules"): when a German Volkssturm dies, randNbr(100) < 5 (4%) brings 4
      new Volkssturm from the top or bottom edge behind their line, "Volkssturm element has been reinforced!!"
      and the volksReinf sound (urb_engine.lua:42639, volksify). On our side: 4 free Volkssturm riflemen from
      the left edge, top or bottom.
    - Luftwaffe lose the sniper and the mortar (keep MG, medic, pioneer...). New: the more Luftwaffe alive, the
      bigger the chance their hold fast spreads to your men nearby.
    - Price = the group's + the job's bonus, but each job has a minimum (owner's example: a mortar's minimum 8,
      so a cheap group's mortar still costs 8; an SS mortar is group + bonus, above it).
    - Gun menu: guns are too dear for how long the men live (the game's prices: 1-7 TP).
    - Officers: enough combat skill to be worth buying to fight.
    - SS: counter-intel AND counter-battery. (The game's counter-battery: player.artyRoundsFired grows with
      the player's artillery, counterArtyCheck randNbr(500) < it spawns a Wespe / Nebelwerfer / howitzer at the
      map's end, counterBatteryTxt.)
    - Fallschirmjäger: "the best combat" (skillAt 22 today; Brandenburger 30).
    - The Sarge's icon: a hare (German veterans were "alte Hasen", old hares; the owner first said a fox).
    - New German placeables: a dearer trench; roads for the Feldgendarmerie ("farm a vehicle for free");
      more to think about.
    - Done: the Americans' Flak 30 (gun in the body, so the Bofors look showed only its base) is a Flak 38 on
      this side (script_vehicles.lua, tests/vehicles).
    - Built later the same day (uncommitted, in-game test pending):
      Volksgrenadier group (G.GROUPS vg: 2 TP, 4 men, skill 13, morale +10, the game's VG guns at 30%; menu
      pages now 44-53); Volkssturm mimic (G.VOLKS_MIMIC: within 250 px of a better man of yours, half way to
      his skill; when he advances, an idle Volkssturm man 50% joins; the game's text "will mimic the fighting
      style of nearby friendly troops", the wiki's "may join their assault"); script_build.lua: Straße (3 TP,
      the game's dirt road, full height) and Großer Graben (8 TP, the game's createSuperTrench2) on a row above
      the build bar, code-drawn icons (script_icons.lua road / bigTrench; tools/iconPreview build_icons_x6.png),
      Feldgendarmerie on any road: 1% a second per Feldgendarm (max 3%) to wave in a free light vehicle
      (Kübelwagen, 222, Opel, 251, Puma looks) along the road, then the road rests 120 s. Tests: tests/build.
    - Buildings and ruins to build (owner, same day: "go crazy", "I'll change anything that feels weird"),
      script_build.lua G.HOUSES / G.RUINS, built by the game's own map builders run on empty lists (so their
      random spot and its tidy-up never touch the map), then moved to the click; their loot (manor crates),
      soldiers and vehicles left out; rotation 0 (some only get cover unrotated); not on top of another
      building; trees under them cleared. Houses need a shovel man (kept) and a toolbox man (toolbox used
      up), both within 100 px: Häuschen 6, Großes Haus 9, Werkstatt 10, Stadthaus 12, Häuserblock 16,
      Herrenhaus 20 TP. Ruins need a pioneer: Trümmer 4, Trümmerhaufen 4, Stadtruine 5, Mauerreste 5,
      Große Ruine 6, Turmruine 7, Alte Mauer 8 TP. Herrenhaus and Alte Mauer are full height (the click's x
      only). Cover stays the game's (insideBuilding recognises buildings by their cover numbers).
      The Herrenhaus (owner: "a place of officers"): your men in it are in an HQ (inHQ, radio as in the
      tent); an officer in it counts 2 ranks higher (germRank + gsManorBonus, script_ranks.lua G.ownRank
      gives his own for names, boards, promotions). Buttons on the second row through happiTweaks'
      modLibrary (AddClassicButton, AllocateMousePrompt; shared with classicSpecialists), our own row in the
      same place without it; icons: the game's own pictures on the round button (G.pictureIcon,
      tools/iconPreview build_row_x3.png). tests/buildGame runs the REAL builders headless (the vcBot's
      headless game) and a minute of battle with all 13 on the field. Sheet of every building:
      tools/buildingPreview.

21. **Skill as a plain number** (2026-12-17, owner: "replace the whole skill dice ... a straightforward
    number"; some groups had rare sharpshooters, the game's exploding roll scaled down has no top).
    G.rollSkill (script_hardMode.lua): a uniform roll in the group's range (G.GROUPS skill = { lo, hi },
    the old levels +-3: Volkssturm 7-13, Wehrmacht 12-18 (also the starting men, paradrops: G.PLAIN_SKILL),
    Volksgrenadier and Luftwaffe 10-16, Jäger 15-21, FJ 19-25, Feld 7-13, SS 22-28, Brandenburger 27-33),
    then the job (G.JOB_SKILL: medic and crew half, the game's rule; sniper, commando, officer +5).
    Officers: +5 (was: at least group + 10, and +25 health). Checked first (owner's rule: "if it's 6 for
    the majority, keep the differences"): the game's Germans are skill 6 (spawnAxisTroops), Volkssturm,
    VG, Jäger, Feld and officers unchanged (officify/createOfficer: tag, rank, gun; createOfficer morale
    100; no health), Luftwaffe x0.85 (5), FJ +5 (11), SS +10 (16). So the differences stay ours.
    Level-ups (the game's +d10 per level, 4 levels) are still unscaled: next lever if veterans run hot.
    Same day, the bar: Wehrmacht first, then by price, jobs by price; sniper and mortar the Wehrmacht's
    alone, MG where the game's unit has MGs (Luft, VG, FJ, SS), Panzerschreck Wehrmacht/Volks/VG; squads of
    3 (VG 4, Feld and Brandenburger 2); a free man rolls 1 in 100 before the job table. Prices from the
    Wehrmacht at 3 (owner: "doable" with prisoners, supplies, a capture cam net behind the lines):
    Wehrmacht 3, Volkssturm 2, Luft/Feld/VG/Jäger 4, FJ 5, Brandenburger 6, SS 7; jobs + the game's own
    gap over its rifleman (medic/crew/officer 0, pioneer/radio/AT +1, MG/sniper/mortar +2), so a
    Wehrmacht squad costs the game's price for one man. If it plays too tight: cut all by a third.

22. **Wehrmacht alone, squads for the price of one** (2026-12-18, owner, after a wave-10 wipe: "if a
    Wehrmacht is the worth of a Frenchie, which is 1 TP, then 3 TP does not make any sense"; "the extra
    units should not go into the price. What should go to the price is their potential"). The bar's first
    page: Wehrmacht (one man, any job: 1 / 2 / 3 TP by job) and Squads (the other groups, each a whole
    squad for one man's worth: Volkssturm 1, Luft/Feld/VG/Jäger 2, FJ 3, Brandenburger and SS 4; leader
    rifleman/medic/officer +0, pioneer/radio man +1; the heavy jobs the Wehrmacht's alone: G.SQUAD_JOBS).
    Squad size shown by its men in the medallion (G.FORMATIONS: a pair, an arrow of 3, a 2x2), no numbers.
    Menu pages 44 (first), 45-53 (jobs), 54 (squads; co-op's hudMenus 44-54). Same day: the V-1 call aims at
    a clicked spot and sends 5; the 251 lost its one-day prisoner-taking (it is your spawn point).

23. **Back to squads by group** (2026-12-18, owner, after playing 0.17.x: "the way it was before was
    better, but instead of 3 TP for 3 Wehrmacht, it was 2 TP for 3 Wehrmacht"; "Volkssturm costing only
    1 TP, you're asking for Volkssturm spam": three men, 75 effective health, three rifles). Step 22 undone:
    one page of groups again, each a squad, its jobs closed per group as in step 21 (noJobs). Wehrmacht
    3 men for 2 TP; the other groups at their step-21 prices (owner picked "old prices": Volkssturm 2,
    Luft/Feld/VG/Jäger 4, FJ 5, Brandenburger 6, SS 7). Kept from 22: the formations in the medallions
    (now with the price on them again). Menu pages 44 (groups), 45-53 (jobs); co-op's hudMenus 44-53.

24. **The Americans answer a big army** (2026-12-18, owner's balance talk: "make it so that the player can
    still keep this whole system where they're going to have huge numbers, but the US side is going to be
    more and more dangerous"). Built the same day:
    - Crowd (script_crowd.lua): every man counts, cam net or not ("that's what I've been asking for some
      time"), vehicles not (the Feld's are for pushing forward). The extra men are the Big Red One: the
      game's own sergeant-model grunt pictures (G.CROWD_DRAW; a drawn kit of mine was thrown out, owner:
      "check the same model that Sarge uses"), at 100 morale: owner wanted to see which Americans the big army
      brought, and the same rules for all (no "no TP" exceptions); their morale is what closes the TP loop
      (few surrender). The calls aim where the men in the open stand thickest (150 px); nets hide from them.
    - The rare elite: the 29th 3 times as often as the Big Red One's (owner: "more rarer than the 29").
    - Prices: Volksgrenadier 3, Luftwaffe 3. Volkssturm: the man you buy has a Panzerfaust, each free man
      25%; refill 10% a death (the game's is randNbr(100) < 5, 4%; owner had believed 25%).
    - Paradrop 8 TP (was 12: "how weak the soldiers are"), its men Fallschirmjäger. Owner offered 6; 8 so
      the drop isn't cheaper than the FJ squad.
    - Feldgendarmerie: one vehicle each, 10% a wave on a road while his is gone. The game's 1000 px rule
      never fired on our side (the 251 and every gun you call are crewed vehicles near your line).
    - The French Resistance (the game's Volkssturm blitz): 75 health, skill 25-30, morale not halved
      ("genuinely free 10 TP" before).
    - American Panzerschreck men carry the US bazooka (look) and reload every 10 s; your men carry and throw
      stick grenades, the Americans round ones (script_costume.lua).
    - Beute: sparkles 120 s like the game's loot (was 60); its hover line shows next to houses too.
    After 0.18.0 (same day): Gebüsch on the build bar (5 TP, a man near: the game's own bushes, one /
    a clump / one big; hidden and blind, the game's rule; hidden from the crowd's calls). Engineers:
    sites near the Americans' leading men (were often behind them), and holding with memory (only men
    at or behind the work, let go after 6 s blind, not taken again for 20 s): they went in and out.
    Then (owner: trenches are "indestructible and it stays there permanently"; "wooden bunkers and
    barricades"): the works are the game's barricade (createBarricade, cover 45), then its wooden
    bunker (createMNB2WoodBunker, cover 65); any blast takes them and the work is forgotten. Holders'
    places sit inside the cover zones (the game's AI holds under cover; outside it walks to other cover).
    Ideas not built (owner liked): an American command post (engineers pitch the game's HQ tent: its inHQ
    radio rule), a forward observer, blitzes that read your army (vehicles -> anti-tank), flankers,
    demolition engineers; the wave-50 ramp of the crowd's free men (20 -> 12 by wave 100).
21. **0.19.0 (2026-12-20): cards, bodies, wrecks, words.** Released; headless tests only.
    - Hover cards for every group (GPT's script_cards.lua, brief plans/card-brief.md, tools/cardPreview):
      the face shows under the unit's uniform and headgear, made once per look and face (script_names.lua);
      the Volkssturm have two hats; Sarge his own; the SS keep their faceless cards.
    - Bodies keep the unit their man was drawn as (G.markBody, qm.toml germanSide-bodyLook; renamed for the
      draw only, so saves keep the game's names); wrecks are the look's husk (wrapped <tag>Explo).
    - Looks that never fit: the Pak 36/38 as the M5 (a clear turret), the 88 as the Bofors, a Kettenkrad
      with a crate (sdkfz2Boxed) as the Weasel, the Wespe as an M10.
    - Texts: the 29th's buttons are Kampfgeist / Vorwärts!, the 352. Infanterie-Division (rifleman call, D-Day
      title, the skill screen's start button), "An American soldier has crossed your lines", the American
      counter battery and HQ, taunt and yield, the Brandenburgers, the end letter; the misses are the
      Avenger star; Kampfgeist's icon the Iron Cross.
    - Wounded Americans (1-10 health) can be taken prisoner ("Gefangen!", G.SPOILS.captureWounded).
35. **0.24.0: the officer's Iron Cross call by rank** (2026-12-26; owner: "actually grant a Iron Cross save along with the other
    benefits", then "the strength and duration ... determined by rank"). script_ranks.lua G.IRON_CROSS, G.ironCrossFor. A Leutnant's is the
    game's buff and one bullet that does nothing; each rank adds 3 s, 2.5% less damage, 2% more dealt, 1 aim, and every fourth rank a
    saved bullet: a Generalfeldmarschall's 90 s, -40%, +30%, +15, three. One at a time on a man (the game adds buffs up). With his
    wait (180 s, 5% less a rank) a Leutnant's holds a third of the time, a Marschall's about all of it. tests/orders.
34. **0.24.0: men take their places in cover, and two orders on the command menu** (2026-12-26; all three the owner's ideas).
    - A group clicked into a trench or hedge lines up along it, 45 px apart (script_positions.lua; 8 of 8 men in the trench, the
      game's way 3 or 4). It began in Happi Fixes (owner: it's not a fix) and stands back with Squad Tactics.
    - "Stellung beziehen!", 1 TP: every man without a place in cover gets one within 400 px of where he is or is going. Nobody
      to move: free. A Feld on a road stays there.
    - "Waffenausgabe", 10 TP (script_orders.lua G.ARMORY): only the plain rifle (Kar98k, Gewehr 98) is changed, never a sniper's. The best
      officer's rank decides (tests/orders, worth at the gun menu's prices):

      | Officer | Men who get a gun | TP worth a man | 10 TP pay from |
      |---|---|---|---|
      | none | 51% | 0.7 | 14 men |
      | Leutnant | 57% | 0.9 | 11 |
      | Major | 69% | 1.3 | 8 |
      | Generalmajor | 85% | 1.8 | 6 |
      | Generalfeldmarschall | 100%, half of them StG 44 or FG 42 | 2.5 | 4 |
    - Co-op: each player's own men and TP (mnb-coop 1.17.0's wallet.seat and startAtOnce; two windows: its screentest/pairOrders.lua).
    - Seen with STEPS=orders and STEPS=trench of tests/screens.lua.
33. **0.23.1: German equipment on the battle's buttons** (2026-12-24; two players' wishes and the owner's).
    - The specialization column closes up over the roles a unit can't learn; clicks and hover words move with it
      (script_war.lua hideRoles, buttonEngine).
    - A man's next gun is shown and described as the German one he gets; skills and the main bar show ours
      (script_hudIcons.lua). TP star: a plain see-through Iron Cross; the reinforcements' button: the Iron Cross alone;
      the gun menu's: the game's own MP 40 (owner: use what the game has before drawing, no extras).
    - Seen with STEPS=pick,classic,campaign,upgrades of tests/screens.lua. Picture: tools/iconPreview/out/hud_and_upgrades.png.
    - The campaign rifleman's guns: Kar98k, then SVT-40, G43, FG 42 (owner). It was a G43 three times over. Nobody's gun is
      changed in a career going on: his next upgrade follows the new list.
    - A co-op teammate's window has its own click boxes for the column: W.fitTeammatePanel moves them too (seen with two
      real games, mnb-coop tests/screentest/pairGerman.lua).
32. **Released in 0.23.0: the Gebüsch is a hedge, and no more rockets at bushes** (2026-12-22; owner: random and 5 TP while
    the Americans "mag dump their Panzerfausts on the bushes").
    - Always 3 bushes in a row up the field, no gap to see through, about 150 px; weak cover (35%), each bush takes 2 blasts
      (script_build.lua G.HEDGE). Still 5 TP. Bushes planted before keep the old rules.
    - The game's attackers fire a launcher or throw a grenade at a man in a bush nearly every time (forestFighting,
      certain from tension 50; Molotovs always). On your men they get the odds of the open now: Panzerfaust 100% -> about 10%
      a decision (tests/buildGame). Holds for the map's own bushes too.
31. **0.22.4: an American through your line has trench mode's icon** (2026-12-22; owner): the gold star (rarity3) in place of the
    Avenger perk's (script_names.lua G.MISS_ICON). In trench mode the two sides' icons trade places.
30. **0.22.3: the Americans blew up their own bunkers** (2026-12-22): the game's palisadeDemolish has any attacker with a shovel
    put TNT on any building or cover near, whoever built it. Their own works (gsAmerican) are left alone now, unless one of
    your men is within 100 px (script_engineers.lua).
29. **0.22.3: no blitz in the first 30 waves** (2026-12-22; owner: "a saving grace"): G.BLITZ.quiet (script_blitz.lua), the
    game's rolls and our extra ones. About 1.7 used to come by wave 30, so about 17 TP go with them.
28. **0.22.2: endless grenades on the ground** (2026-12-22): a man of yours with 9999 grenades (Brandenburger, or
    bought) turned by American intel is an American, whose grenades drop one by one: 9999. dropLoot (script_crowd.lua) drops
    none for any American with 100 or more.
27. **0.22.1: Flakpanzer without a gunner** (2026-12-22; owner: "just let the player move it"): the game sends a
    German vehicle with a dead gunner to x 14000, its rear, so yours drove into the Americans. Two patches in qm.toml
    (germanSide-gunnerlessStays...) skip that for your machines (G.keepsMoving); a crewman near it takes the gun again.
26. **0.22.0: the Americans answer your army, British commandos** (2026-12-22; script_crowd.lua). The owner's aim: "to kill
    Volkssturm spam", but as "more of a show and a spook than actually harm".
    - Calls: each chance comes 50% of the time (was always), never the same kind twice in a wave. Two thirds and more are
      planes ("mavericks more often"). Mortars 6 shells (were 9). Shells start beside your men:
      the artillery's 450 px off, the mortars' 350.
    - Strafing run: our own, along the thickest group, 10 small hits: it wounds ("treat the meat before it gets cut"),
      so the next blast kills. Always lands ahead of the wave's other calls.
    - Rocket run: the enemy's Me 262 (the P-38 here), 6 rockets, timed to its pass. Both warn 5 s ahead.
    - The ground attack's siren is back (it was never played). No airburst: it hits everyone within 300 px, both sides.
    - Simulated on 21 bunched Volkssturm, no cover, killed: artillery 3 (was 12), mortars 3 (was 10), rockets 4 (9 after a strafe), strafe 2,
      ground attack 1; the old airburst 18.
    - The commandos are British: one Bren a team, Stens, some silenced.
    - Same day, the owner's vision: "change the tactics of the US depending on what your crowd is", and nothing announced
      ("boring as hell"): you hear the planes. G.ANSWER / G.army: of a wave's extra men, machine gunners by your share of
      Volkssturm (40%, max 3, each a 50% roll; the riflemen who happen to carry an M1919 stay, the owner likes them), Rangers by your share of SS / FJ / Brandenburgers (50%, max 5); a commando per 4 elite men,
      max 4, every 2nd wave (no longer by size); bazookas at any army size, with no delay ("less but present when a vehicle is
      in play"): each wave fills them up to 1 if you have a crewed vehicle, or 1 per 2 tanks (max 3).
    - Sanity check (owner: "I don't want to punish a player for trying out a certain tactic", but 20 SS must change the
      difficulty): the crowd's size is the army's strength in Wehrmacht men (G.WORTH: SS 2.2, Volkssturm 0.6), not heads.
      By heads 20 SS brought 3 more Americans and 60 Volkssturm 16; now 11 and 8. They answer the average of your last 3
      waves (G.knownArmy), gunners and Rangers are at most half of the extra men, and bazookas reload in 20 s (was 10).
      If 20 SS feel like a bad deal, lower their G.WORTH, not their price.
    - Two strafes: wide (24 hits over the area, wounds) and aimed (30 on a narrow line; about 4 of 21 bunched Wehrmacht
      die, 15 Volkssturm; rare: only at 8 men within 150 px, never at an army half Volkssturm). Smoke shells between the lines, then the
      Americans near push through (G.SMOKE).
    - G.watchSpecialists: the game's AI kept gunners walking and bazookas unfired. A gunner who sees your men lies down 12 s;
      a bazooka man fires at any crewed vehicle within 750 px (the game's los is blocked by the vehicle's own hull).
      In the game window: Volkssturm pinned 47% of the time by 4 gunners, 3% by 4 riflemen; 4 bazookas, two Tigers in 30 s.
    - Your men lose morale under fire (script_morale.lua; the flip of 2026-11-27 had switched it off), and none comes back
      until 4 s after the last near miss. Still no panic. Every man recovers to 50 out of fire, Volkssturm too (owner: "50 is fine").
25. **0.21.2 (2026-12-22): engineers slowed, players' reports.**
    - Engineers (script_engineers.lua): a barricade is 24 s of one man's work, the bunker 56 s more and only with two men
      at it (40 s in all for two); never within 500 px of your men, looked at while they dig too; a burning man drops his
      work or his place. No trenches for the enemy (Pionier.tryTrench); the shell scrape stays (owner).
    - G.paused (script_side.lua): what keeps time or speaks of ours asks it, since love.update runs on while the game is
      paused (the officer's Iron Cross call through the pause screen).
    - G.gunnersFollow (script_vehicles.lua): a gun without a turret keeps its gunner on his own side (the Pak 38).
    - The Beute crate has its own picture (script_beute.lua, `lovec tools/beutePreview`), 15 px.
    - Not built, owner's idea: one American HQ far behind their line, to hunt down.
24. **0.21.1 (2026-12-22): the settings can be reached on game 1.0.** QuarterMaster 2.5.0 neither draws
    its settings page there nor puts a way to it on the main menu, so without the co-op mod nobody could pick a side.
    script_qmMenu.lua does both (the same file as the co-op's coop_qmmenu.lua: keep them identical; it stands back when
    QuarterMaster does it). Seen in the real game window with tests/screens.lua (run by the co-op's tests/screentest):
    Classic, the campaign and a co-op battle as the Germans.
23. **0.21.0 (2026-12-21): the German campaign, step 1** (plans/german-campaign.md "Step 1, as built";
    script_campaign.lua, `lovec tests/campaignGame` on the real game code). Not played in the real game before
    release. G.active is true in a German campaign too; the scripts that change Classic's rules also ask for
    player.gameType == 1.
22. **0.20.0 (2026-12-21, not released on its own): Mud and Blood 1.0.** Gamiseus helped with some of the code (game_version >=1.0);
    LuaJIT stand-in tests only (tests/side10), not run in the game yet.
    - The side switch is "Play Classic as" on QuarterMaster's Settings page (config.toml, registered in
      script_side.lua with no default, so an old save keeps its side); a pick applies on the main menu.
      1.0's main menu draws itself, so the old buttons (G.BOX, G.drawMenu) are unwired: their place in
      the game's menu is Croco's call. Their two patches went (the button one left invisible click zones).
    - Classic loads through the game's ProfileStore now: the chosen career goes on top as the Classic
      button loads the save (ProfileStore.load / loadOrNew wrapped while menu_classicButton runs), a
      career that rode inside goes through the game's save upgrades first, and every write (the switch,
      the Classic reset) goes through ProfileStore. germanSide-classicCareer went.
    - The game's Pioniers (pionier.lua: some of the attackers' riflemen from wave 5, who dig hasty
      trenches) stay, drawn as US riflemen (PionierVisual.frames for the draw) and named "Combat
      engineer"; our engineers don't take them as holders, and they aren't rolled as elites.
    - 1.0's M7 Priest is your Wespe (look, name, button text, and the game's Wespe as its menu icon).
    - Re-anchored: germanSide-coaxFireAs, msEngine-deadFrame (the Modular Soldiers source needs the same).
      Gone: the two title patches (1.0 shows both texts in the Campaign only).
    - The mod's own TP prices go through BattleRecords (G.spendTP; gun menu and paradrop booked at
      what was paid, G.atRecordedPrice).
    - Left for Croco: Trench mode (as it is), ribbons 9-13 (1.0's new Classic ribbons, US names), the
      side switch's place in the game's menu, the scoped G43's 1.0 sniper bonus (accepted for now).
- 2026-12-24, crews in open turrets (owner: the M10 and others with exposed gunners "do not render and cant get killed"):
  script_openCrews.lua. The enemy's M10 is a StuG and their Greyhound a Puma, closed machines of armour 2, so no crew was
  drawn and bullets never reached one. Now two men in each, shot as in the game's own (20 rifle hits empty an M10, 16 the
  game's), also by splinters, fire, gas, flamethrowers and airbursts. The hull keeps armour 2 and its health (the StuG's 300;
  the game's M10 has 450: a lever if they die too fast). The 88 in the Bofors look shows its second man. Tests:
  tests/openCrewsGame, tests/screens.lua STEPS=crews.
- 2026-12-24, the Feldgendarmerie's road (owner: "too many free vehicles", price kept at 4 TP): one roll a wave for all who
  wait on a road, 5% + 2% per further man, 15% at most (G.feldChance; 10 / 3 / 25 was offered first, the owner took the lower
  one), for one vehicle; it was 10% for each man. A vehicle is worth 9-10 TP on average. In 50 waves, each vehicle lasting 10:
  2 men 5.5 -> 2.9, 4 men 11 -> 4.7, 10 men 28 -> 7.5. Next levers: these three numbers, fewer tanks, or tanks only later in
  the game. The campaign's Feld have no road rolls. **Taken back 2026-12-26** (in 0.24.0; owner, with 5 of them on a road: "completely
  useless ... bring back the feld"), then the owner's own formula the same night: one die a wave, 10% + 5% for every further man on a
  road, no cap; if it brings a vehicle, a second die, two a wave at most; and as many of theirs alive as half your Feld, at least one
  (G.FELD_ROAD; G.feldChance, G.feldMost). A wave with room for them: 1 man 0.10 vehicles, 2 0.15, 5 0.39, 9 0.75, 19 two.
- 2026-12-24 (owner: tree see-through belongs with this side's tree tactics, and should notice if it is already there):
  script_trees.lua, Happi Fixes' treeGhosts for the German side only. With Happi Fixes loaded it does nothing, also when
  that option is off (the player's choice). Its two patches sit inside the forest loop, Happi's around it: QuarterMaster's
  own check shows no conflict. Test: tests/screens.lua STEPS=trees, with and without happi-fixes in MODS.
- 2026-12-25 (owner: harder campaign missions worth more patrols, "like maybe 3"): W.PATROLS, a HARD one won counts 2, a
  VERY HARD one 3, for the men still alive; lost ones count 1 as before (script_warHonours.lua, co-op too).
- 2026-12-25 (owner: a no-build zone by the roads, "Feld should be fully exposed while trying to pull a vehicle in"):
  G.ROAD_CLEAR, 150 px each side for the game's builds and ours, more for wide ones; mines and guns still go there. A
  Feldgendarm in cover, in a tree or under a cam net doesn't count (G.inTheOpen: ruins of the map, other mods' sandbags). A
  road you build pushes its trees out of his reach (the game's 100 px left them just inside it).
- 2026-12-25 (in 0.24.0; the plan for the Americans: plans/us-side.md): blitzes can come from wave 12 (was 31). Flak against
  planes (owner: "honestly awesome", no sprite of its own): script_flak.lua, a crewed Flak 38, Flakpanzer, ZB 60 or Drilling (251) in reach, shell
  by shell by its rate of fire, turn rate, facing and distance (owner: a flat 35% at first, "the positioning should matter"), no
  tracers ("awkward"), the plane at its own speed but from further out; strafes, rocket runs, the Stuka run and the Me 262 of the game too. Tests: tests/flakGame, tests/screens.lua
  STEPS=flak (FILM=1: frames for a GIF). tests/warGame lost the pilot on one seed in six, shot on the way home: the mission is fine, the
  test now keeps him alive.
- 2026-12-25 (in 0.24.0): the enemy's M16 (a Flakpanzer) has its quad .50 and gunner on the bed, and sounds like it (owner: "it should
  have the meat grinder"); it was the plain halftrack with one MG (G.MADE_LOOKS.gsM16, G.ENEMY_MOUNT_AS).
- 2026-12-25 (in 0.24.0): the letters home are drawn as German death cards (Sterbebilder; the owner sent a photo of a real
  one, "kind of like this style"): script_deathCard.lua, tools/deathCardPreview. His hover card as a grey photo, the Iron Cross,
  name, unit, dates, and the game's letter under them. The day he fell is the war's own (soldier.gsFell; the game's "D-Day +n" is
  the map's number here). Fonts of our own in fonts/ (OFL). The war's last letter is on German paper: G.letterPaper
  (script_warHonours.lua) paints the American eagle, seal and stamp off the game's sheet at run time and prints the cross there.
  The SS get a full but dry notice instead (owner: no "warm things", "more straightforward with how he worked, because of his
  lineage"): call sign, service record, how he fell, conduct, proof of ancestry returned (G.ssNotice). The Brandenburgers' letters
  have the censor's black bars over the place, the fight and the others' names (G.censoredLetter).
  Tests: tests/warGame, mnb-coop's screentest/pairLetters.lua with SIDE=german (UNITS=1: SS and Brandenburgers).
- 2026-12-25 (in 0.24.0): the Americans smarter and a little fewer, step 1 of plans/us-side.md (owner: officers "genuinely incompetent";
  "toning down ... maybe 15%", but no less than that: "you need multiple targets"). script_usOfficers.lua: an officer's three
  orders in place of the game's five random ones ("Follow me!", "Hold the line!", "Concentrate your fire!"), nobody breaks beside a Ranger, the paratroopers' save, the
  Air Corps hold fast, the intelligence officer (his own look; from wave 30; only he turns your support on you now, no Ranger; +5 TP
  taken). script_crowd.lua: 85% of the men, one in four Big Red One (their own guns and +10 skill: their bursts pin), now and then an officer. script_blitz.lua: 15% fewer men, an officer with
  them, the first blitz of a match between waves 12 and 15. Tests: tests/usOfficersGame, tests/officerFights (measures), tests/screens.lua
  STEPS=officers, mnb-coop's screentest/pairOfficers.lua. tests/gamiseusModsGame fails since game 1.0, on 0.23.5 too: Gamiseus's
  Wayfinder of 2026-12-14 has three patches that match nothing in 1.0's ai.lua.
- 2026-12-25 (in 0.24.0): the Maverick blitz (the owner's idea and name: five strafing runs to "tender the meat", not targeted but
  "the classic" long strafe, "totally random"): script_blitz.lua G.MAVERICK, five of the game's own axisStrafe 6 s apart, each from
  a random start round your front; weight 6 (about 6% of the blitzes), from wave 20, never while you have air superiority. On 20
  men standing in the open (the average of 16 raids or more): Wehrmacht 6 dead and 14 wounded, Volkssturm 15 dead, SS nobody but all
  wounded; Wehrmacht with one or two Flak 2 dead. The owner had seen strafes in "a perfect 2-line": that is the crowd's aimed run
  (G.AIMED_STRAFE, a strip 120 px high on your thickest group), not this one. Tests: tests/blitzGame, tests/screens.lua STEPS=maverick.
- 2026-12-25 (in 0.24.0): the aimed run has two strips, one under each wing of its plane (owner: "the plane has 2 sets of guns"),
  hits scattered along them, the pass a little askew and beside the group; the plane flies over them (gsStrafePlane). 40 hits,
  not 30: about as deadly as before (5 of 21 bunched Wehrmacht, was 6), more wounded. Tests: tests/crowd, tests/screens.lua STEPS=strips.
- 2026-12-25 (in 0.24.0): the hedge takes about twice the blasts (owner: "destroyed way too easily by the Panzerfausts and
  Shreks and artillery", too dear at 5 TP). A blast's reach is wider than the hedge, so each counted against all three bushes.
  Now 3 hits a bush, not 2, and a blast that only brushes it counts half (G.HEDGE). To clear one, aimed at it (tests/buildGame):
  about 6 Panzerschrecks (was 3), 8 or 9 artillery shells (4), 16 Panzerfausts (7). Cover still 35%.
- 2026-12-25 (in 0.24.0): your pioneers look like pioneers (owner: the game's Pionier style, but our own, "very janky" as it is;
  "the officer idea": "hey, this guy's an engineer"): black helmet, sleeves rolled up, a pioneer pack with a long spade, no US
  engineer pack. One kit for each of the eight units that has pioneers, in that unit's own uniform (script_look.lua pioneerKit), so an SS
  pioneer is still SS. Worn for the draw only (script_costume.lua dressPioneers); the body by deco.gsBody, since the Modular
  Soldiers mod's own line sets deco.modularVariant again after ours. A toolbox he picks up is drawn over the pack, the game's way.
  The campaign's sappers wear it too (owner: "easy to distinguish"), so the Volkssturm have a kit as well. Not changed: his hover card.
  Tests: tests/costume, tests/screens.lua STEPS=pioneers; pictures: SET=pioneers lovec tools/elitePreview.
- 2026-12-25 (in 0.24.0): the Brandenburgers' "Grenades never run out" was not true in the campaign: the game lets your men throw their
  own grenades in Classic only (ai.lua combatDecision, gameType 1), and empties them when a man goes down. Now they throw there too,
  at soldiers, with Classic's odds and wait, but never at a man nearer than 300 px or within 200 px of one of your side (script_war.lua
  G.campaignGrenade): 3 grenades in 25 s from six men with Americans 550 px off. The stick grenade on the belt is no longer drawn on
  Brandenburgers (owner: "should not be rendered at all"); it stays on the men you bought grenades for in Classic, and on
  anyone who picked one up. Tests: tests/warGame, tests/costume, tests/screens.lua STEPS=pick,campaign,grenades UNIT=brand.
- 2026-12-26 (in 0.24.0): steps 2 to 5 of plans/us-side.md (owner: "go ahead and build it all then"): the Americans' medic, mortarman and
  radio operator (script_usMen.lua: men of the wave, not more men; their calls come through the radio operator now), teams of 4 or
  5 that pick the side you can't see into and go forward by halves (script_usTeams.lua), a hidden headquarters tent to blow up or
  take, and American air superiority out of it, which the Me 262 ignores (script_usHq.lua; the jet is the owner's idea). What came out
  different, and how much harder it is: plans/us-side.md. Tests: tests/usSideGame, tests/usSideFights (measures; SOAK plays real waves),
  tests/screens.lua STEPS=usside, mnb-coop's screentest/pairUsSide.lua; pictures: SET=jobs lovec tools/elitePreview.
- 2026-12-26 (after 0.24.0, not released): cam nets are worth their 5 TP (owner: "camnets are really useless", "Imagine if I didn't lose
  a guy because I didn't use camnets, but I used it and a guy died because of the randomness"). The 6-man count they are for is off
  here, and they only kept a man from being the one a call is aimed at: 60 barrages on a man standing beside a net put down 41 of
  the men under it and tore it down 21 times. While a net stands now (script_camNets.lua): no strike of the radio operator lands on it
  or hurts the men under it, nor your own fire when the intelligence officer turns it on you; no mortarman aims or hits there
  (script_build.lua); nobody under it is given away or turned by intel (script_usOfficers.lua, script_turncoats.lua). Left as they are:
  what an American calls with a flare or smoke he throws (owner: "Flare and smokes are fine. Actually, it makes sense"), the Maverick
  blitz, and that men under a net count for the size of the waves (owner, 2026-12-18). A man in the open beside a net is hit less
  often than before too, since what would land on the net goes elsewhere. Tests: tests/camNetGame (each strike with and
  without), tests/turncoatsGame, tests/usSideGame. Not tried in a real match or in co-op.
- 2026-12-26 (after 0.24.0, not released): the campaign's doctrine, first part, and command abilities with a number instead of a clock
  (plans/doctrine.md, "Building it", step 1; owner: "Go ahead then do the steps 1 and 2"). A DOCTRINE tab with the map of the unit, points for
  missions won, the 16 steps every unit has, a DOCTRINE button in battle (script_doctrineData.lua words and prices, script_doctrine.lua rules,
  script_doctrinePage.lua pictures); the units' own steps are on the map as NOT BUILT YET. A used ability waits until missions won and
  lost have taken its number down (script_warWaits.lua), in co-op too. RUNNER is a barrage of its own: in a campaign only a radio man had
  call buttons. Tests: tests/doctrineGame, tests/warGame, tests/screens.lua STEPS=doctrine UNIT=ss.
- 2026-12-26 (after 0.24.0, not released): calling support from an HQ tent works in the campaign (script_hqCalls.lua). The owner asked how it
  does "if the only way to call in like airstreams ... is from the siggy's ability": it didn't, so six units had no support at all. Their design:
  right click the tent for a list, left click a call, then the spot. Strafe, bomb and artillery wait as long as the radio man's, smoke 3
  minutes, the Storch 5. A man of yours has to be inside and no American within 450 px; a try gets through at least half the time (the game takes
  his experience in percent). A man under the mouse keeps his own right click. Not in co-op yet. Tests: tests/hqCallsGame, tests/screens.lua
  STEPS=hqcalls UNIT=volks.
- 2026-12-26 (after 0.24.0, not released): the SS and the Brandenburgers call the Americans' own support from an American tent (`G.HQ_CALLS.american`;
  owner: "you also have the US tents, which should allow you to call in US support onto the [enemy] position. That's a Brandenburger thing. And
  maybe a SS thing, for sure"): strafe, P-47 bombs, P-38 rockets, artillery, mortars, and a report that shows every American for a minute. The strikes
  are the ones our Classic Americans use, aimed. Measured on ten Americans at the spot: 6 to 10 of them wounded or dead, 2 to 3 without a call; no
  blast of theirs near your men 900 px away (`ONLY=<call>` and `ONLY=none` in tests/hqCallsGame). Other units call German support from any tent. No
  price yet: the plan had the Americans notice after three (plans/german-campaign.md). Screen: STEPS=hqcalls UNIT=ss.
- 2026-12-26 (after 0.24.0, not released): the Shermans of the Blitz and the Counterattack come (a player: "the americans didn't receive their 2
  shermans", twice). They never had, since 0.23.0 and in co-op too: the game makes a tank at x 12750 and takes away what stands 500 px past the end
  line, and these fields end at 10000. Now they drive in from the end of the field, at 90 and 210 seconds or once your squad has a quarter and half
  of it (`W.shermans`, script_war.lua). Both missions are harder than anybody has played them. The same rule still eats part of the vehicles in the
  game's own counterattacks on the short fields. Tests: tests/warTanksGame, tests/screens.lua STEPS=shermans.
- 2026-12-26 (after 0.24.0, not released): the doctrine's evening (plans/doctrine.md has all of it): three shared steps changed for sense (GUN DRILL, SPREAD OUT,
  PANZERFAUST), the map as a green circle for every unit with a red ring round it for the unit's own, 16 more shared steps (32 now), and in battle no
  panel any more: crossed swords turn the row of command abilities to a second page with the actions, dots for how often each still works.
  Tests: tests/doctrineGame, tests/screens.lua STEPS=doctrine.
- 2026-12-26 (after 0.24.0, not released): the Volkssturm's own 36 steps (script_doctrineVolks.lua; plans/doctrine.md says what came out different). Fixed on
  the way: after a lost mission the next one had its battle conditions, and the Volkssturm's replacements, on top of the last one's (`bcReset` in
  menu_goButton, script_war.lua; solo only, since 0.23.0). Tests: tests/volksStepsGame, tests/screens.lua STEPS=volks UNIT=volks.
- 2026-12-26 (after 0.24.0, not released): the own steps of the SS, the Fallschirmjäger and the Brandenburgers, 108 (script_doctrineSS.lua, -Fj, -Brand,
  script_doctrineKit.lua; plans/doctrine.md says which got other words and why). Fixed on the way: for the Volkssturm's steps a Jeep was a tank. Tests:
  tests/ssStepsGame, fjStepsGame, brandStepsGame (all on tests/stepsKit.lua), tests/screens.lua STEPS=steps UNIT=ss|fj|brand.
- 2026-12-26 (after 0.24.0, not released): the own steps of the Wehrmacht, the Volksgrenadiers and the Luftwaffe, 108 (script_doctrineWehr.lua, -Vg, -Luft), and the
  Wehrmacht's trait made real. Fixed on the way: running faster did nothing in a campaign (GOOD BOOTS, THROUGH THE GAP, TWO GROUPS), and a turret tank
  of yours never fired at a vehicle east of it, a bug of the game, put right in a German war only (plans/doctrine.md, "Found on the way"). Tests:
  tests/wehrStepsGame, vgStepsGame, luftStepsGame, tests/screens.lua STEPS=steps UNIT=wehr|vg|luft.
- 2026-12-26 (after 0.24.0, not released): the launcher's conflict with the co-op's Radio Drill (ours replaced its line in ai.lua, now adds one of its own), and
  its five notices about the same keys (in the co-op mod: key tables). qm.exe validate with the four mods: 78 of 78 patches, no conflict.

## Later
- US-style enemy waves and support (the "brains" where the feel needs them).
- Blitz Challenge in the middle of the map: happiTweaks/DESIGN.md. Then Round 2.
