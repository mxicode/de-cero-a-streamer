# map-edits
Luau scripts sent to the place through Open Cloud Luau Execution.
Note: Luau Execution does not persist changes. Persistent edits go through the place file pipeline in `pipeline/` (see `pipeline/README.md`).
- 001_*: write test with an invisible marker part `ZZ_ClaudeTest` at (0, 500, 0). Run on 2026-12-03 against version 161; not saved.
- 002_cleanup*: removes exact duplicate parts (anchored, childless, unreferenced, identical in every visible/physical property), empty folders/models in `Map`, the Studio "Hello world!" `Workspace.Script`, and the stray `SurfaceAppearance` in Lighting. `002_cleanup.rules.luau` holds the selection rules, shared by the Lune edit and the in-game check. Run on live 162 -> Saved 163 (2026-12-26): 1,527 instances removed (1,487 parts, 38 empty containers, 2 others).
- 003_test_sign / 004_remove_test_sign: green "PRUEBA OK / pipeline" sign (`Workspace.ZZ_PruebaPipeline`) 12 studs east of the lobby spawn, facing it; anchored, non-colliding. Built on 164 (a Studio save identical to 163). 004 removes it.
