# Project State

## Decisions

- AD-001 (2026-11-30): the `legendary-events` feature is split into four micro features: `legendary-birds`, `cerulean-cave-mewtwo`, `mew-quest`, `legendary-docs` (user: "divida em micro feature para facilitar a implementação"). The spec of the parent was approved by the user ("Aprovo").
- AD-002 (2026-11-30): the GitHub repo `jvdsantos3/pba_project` is PRIVATE; history was scrubbed of third-party art, `.pyc` files and the local user name, and force-pushed (user: "pode fazer 1 e 2"). Do not make it public again: it holds code recovered from a third-party game.
- AD-003: tests of this project are Godot harnesses (`tools/checks/*_harness.gd`) called by `tools/checks/check_*.sh`. The legendary ones are `check_legendary.sh` (headless, `LEG ok <case>` lines) and `legendary_walk_harness.tscn` (windowed, run by hand).

## Handoff

- **Feature**: all micro features of `legendary-events` are Done; `seafoam-floors` is Done (Verifier closed, `validate_verification.py` exits 0)
- **Phase / Task**: none open
- **Completed**: `legendary-birds`, `cerulean-cave-mewtwo`, `mew-quest`, `legendary-docs`, `seafoam-floors`
- **In-progress**: none
- **Next step**: the user plays the Seafoam (B1F ride, B2F puzzle, B3F bridge, B4F Articuno) and the other encounters by hand; the new floors are plain and can be dressed like the old Seafoam rooms; sliding ice is a future feature
- **Blockers**: `git push` of the commit that versions `assets/` (33e544c) was refused by the permission classifier; every commit after f0d6aef is local only. The user must push by hand (`git push origin main`) or add a permission rule. Keep the repo PRIVATE
- **Uncommitted files**: none
- **Branch**: main

- seafoam-b2f-visuals: Done (walls, ice wall/pillars from kit, floor band fix, ProtonScatter decor, atmosphere). B3F and B4F visual passes are the next micro features. Push still with the user.

- seafoam-b2f-rework: Done (36 x 24 room, three solvable chambers with gates, grounded crystals, varied walls, 80+ decor). B3F and B4F visual passes remain. Push still with the user.
