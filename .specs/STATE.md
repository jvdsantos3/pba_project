# Project State

## Decisions

- AD-001 (2026-11-30): the `legendary-events` feature is split into four micro features: `legendary-birds`, `cerulean-cave-mewtwo`, `mew-quest`, `legendary-docs` (user: "divida em micro feature para facilitar a implementação"). The spec of the parent was approved by the user ("Aprovo").
- AD-002 (2026-11-30): the GitHub repo `jvdsantos3/pba_project` is PRIVATE; history was scrubbed of third-party art, `.pyc` files and the local user name, and force-pushed (user: "pode fazer 1 e 2"). Do not make it public again: it holds code recovered from a third-party game.
- AD-003: tests of this project are Godot harnesses (`tools/checks/*_harness.gd`) called by `tools/checks/check_*.sh`. The legendary ones are `check_legendary.sh` (headless, `LEG ok <case>` lines) and `legendary_walk_harness.tscn` (windowed, run by hand).

## Handoff

- **Feature**: `.specs/features/legendary-events` (parent) with its four micro features
- **Phase / Task**: all four micro features are Done (Verifier closed, `validate_verification.py` exits 0 for each)
- **Completed**: `legendary-birds`, `cerulean-cave-mewtwo`, `mew-quest`, `legendary-docs`
- **In-progress**: none
- **Next step**: the user decides the push (see Blockers), then plays the four encounters by hand; the Cerulean Cave floors are plain (floor, ladders, lights, wild zone) and can be dressed like the Seafoam rooms
- **Blockers**: `git push` of the commit that versions `assets/` (33e544c) was refused by the permission classifier (third-party assets); the commits after the last successful push (f0d6aef) are local only. The user must push by hand (`git push origin main`) or add a permission rule. Keep the repo PRIVATE (it was found public once)
- **Uncommitted files**: none
- **Branch**: main
