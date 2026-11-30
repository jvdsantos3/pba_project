# Project State

## Decisions

- AD-001 (2026-11-30): the `legendary-events` feature is split into four micro features: `legendary-birds`, `cerulean-cave-mewtwo`, `mew-quest`, `legendary-docs` (user: "divida em micro feature para facilitar a implementação"). The spec of the parent was approved by the user ("Aprovo").
- AD-002 (2026-11-30): the GitHub repo `jvdsantos3/pba_project` is PRIVATE; history was scrubbed of third-party art, `.pyc` files and the local user name, and force-pushed (user: "pode fazer 1 e 2"). Do not make it public again: it holds code recovered from a third-party game.
- AD-003: tests of this project are Godot harnesses (`tools/checks/*_harness.gd`) called by `tools/checks/check_*.sh`. The legendary ones are `check_legendary.sh` (headless, `LEG ok <case>` lines) and `legendary_walk_harness.tscn` (windowed, run by hand).

## Handoff

- **Feature**: `.specs/features/legendary-events` (parent) with its four micro features
- **Phase / Task**: `mew-quest` verification; then `legendary-docs`
- **Completed**: `legendary-birds` (Done), `cerulean-cave-mewtwo` (Done), `mew-quest` T1-T7 (implemented, 21 proofs green at 1b82235)
- **In-progress**: `mew-quest` Verifier was interrupted by a usage limit; no `verification.md` yet
- **Next step**: on the other machine, run `python <skill-dir>/scripts/check_proofs.py mew-quest`, dispatch a fresh Verifier ([validate.md](references/validate.md)), close its findings, run `validate_verification.py mew-quest`; then get the user's approval of `legendary-docs` tasks and run T1 (register scripts) and T2 (update `docs/mapeamento_firered.md` with the four legendaries as "Ja feito")
- **Blockers**: none. The walk harness needs a window and GPU; Godot windows must be closed before running checks
- **Uncommitted files**: none
- **Branch**: main
