# german-side: German Side, a Mud and Blood mod for QuarterMaster

Play as the Germans. `mod.json` id `germanSide` (Lua global `germanSide`), mod files at the repo root. Moved out of
`../mnb-qm-mods` on 2026-12-13 into its own private repository, HappiCroco/german-side. The conventions of
`../mnb-qm-mods/CLAUDE.md` (qm.toml, wrappers, options, versions, releases) and its `.claude/rules/game-mechanics.md`
apply here too; read them first.

- How it works: a costume flip, not a side swap. The player stays "allied" on the left; looks, names, voices,
  weapons, vehicles and planes swap. Analysis in `plans/german-side.md`, the step list in `plans/steps.md`
  (the owner says "do step N"; Part A, the Modular Soldiers engine bundling, is done history).
- `qm/msEngine.lua` + `qm/msEngine.toml` are the bundled Modular Soldiers engine
  (`python ../modular-soldiers/tools/bundle.py --into ../german-side`); never edit them.
- Tests: `lovec tests/<name>` from this folder (`D:/Programming/LOVE/lovec.exe`); some need
  `<workspace>/vanilla-src`. Previews: `lovec tools/<name>Preview`, pictures in `tools/iconPreview/out/` (git-ignored).
- Patch check and junction: `python ../mnb-qm-mods/tools/qm.py check germanSide` / `link germanSide`
  (`<workspace>/qm-workspace/germanSide` points here).
- Other mods that know about it: happiTweaks' script_squadEye.lua (`germanSide.noSizeControl`).
- The id is camelCase; QuarterMaster's registry only lists lowercase ids with dashes, so publishing it means
  renaming the id first (as happi-fixes did).
- Commit only when asked; push only when asked.
