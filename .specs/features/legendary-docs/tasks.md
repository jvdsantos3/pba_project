# Legendary Docs Tasks

## Execution Protocol (MANDATORY -- do not skip)

Implement these tasks with the `tlc-spec-driven` skill: **activate it by name and follow its Execute flow and Critical Rules.** Do not search for skill files by filesystem path. The skill is the source of truth for the full flow (per-task cycle, sub-agent delegation, the walk, check_proofs, the Verifier and the screens sub-agent).

**If the skill cannot be activated, STOP and tell the user - do not proceed without it.**

---

**Design**: `.specs/features/legendary-docs/design.md`
**Status**: Done
**Approved**: 2026-11-30 - user: "Vamos continuar"
**Build**: `bash tools/checks/check_scripts.sh; bash tools/checks/check_boot.sh; bash tools/checks/check_import.sh`
**Run legend**: `bash tools/checks/check_legendary.sh`

---

## Test Coverage Matrix

> Generated from the codebase, `AGENTS.md` and the spec. Guidelines found: `AGENTS.md` (every changed script goes in `tools/corrected_scripts.txt`; run the checks in `tools/checks/` with Godot windows closed). The project has no unit-test runner: its tests are Godot harnesses called by `check_*.sh` scripts (samples: `delete_harness.gd`, `pallet_harness.gd`, `menus_text_harness.gd`).

| Code Layer | Required Test Type | Coverage Expectation | Location Pattern | Run Command |
| ---------- | ------------------ | -------------------- | ---------------- | ----------- |
| Scene / data of an encounter (`.tscn`, `.json`) | integration (harness instantiates the scene with chosen flags) | Every spec criterion that the scene decides: hidden without flag, spawns with flag, species/level/terrain/adds, gone after the `static_*` flag | `tools/checks/legendary_harness.gd` | `bash tools/checks/check_legendary.sh` |
| GDScript logic (`story.gd`, `mew_hunt.gd`, `finale_terrain.gd`) | integration (harness calls the function and reads the flags) | All branches of the criterion; idempotency; gate flag missing | `tools/checks/legendary_harness.gd` | `bash tools/checks/check_legendary.sh` |
| Generator / docs / check wiring | none | build gate only | - | build gate only |
| Engine behaviour reused from Zapdos (fight end, capture, flee) | walk | Played once per encounter | - | walk |

## Gate Check Commands

| Gate Level | When to Use | Command |
| ---------- | ----------- | ------- |
| Quick | After a task with harness cases | `bash tools/checks/check_legendary.sh` |
| Full | After a task that adds a scene or a script | `bash tools/checks/check_legendary.sh; bash tools/checks/check_scripts.sh` |
| Build | After each phase and for tasks with no tests | `bash tools/checks/check_scripts.sh; bash tools/checks/check_boot.sh; bash tools/checks/check_import.sh` |

---

## Execution Plan

### Phase 1: Legendary Docs

```
T1 → T2
```

---

## Task Breakdown

### T1: Register scripts and wire the check (done)

**What**: List the changed scripts in `tools/corrected_scripts.txt` (`story.gd`, `game.gd`, `finale_terrain.gd`, `mew_hunt.gd`), add `check_legendary` to `run_all.sh`, and refresh `RECOVERY_REPORT.md`.
**Where**: `tools/corrected_scripts.txt`
**Depends on**: None
**Reuses**: the existing entries
**Requirement**: LEG-05

**Done when**:

- [x] `bash tools/checks/check_report.sh` and `check_scripts.sh` pass.
- [x] `run_all.sh` lists `check_legendary`.

**Tests**: none
**Gate**: build

---

### T2: Update the FireRed mapping document (done)

**What**: Mark Articuno, Moltres, Mewtwo and Mew as "Já feito" in the table, with where and when each one appears.
**Where**: `docs/mapeamento_firered.md`
**Depends on**: T1
**Reuses**: the table already in the file
**Requirement**: LEG-05

**Done when**:

- [x] The document lists the five legendaries and shows each shipped one as "Já feito" (case `doc_lists_legendaries`).
- [x] Gate passes: `bash tools/checks/check_legendary.sh`

**Tests**: integration
**Gate**: quick

---

## Checks

**C1** - The mapping document lists the five legendaries and shows the shipped ones as done (LEG-05, AC 1 and 2)
Proof: run legend | LEG ok doc_lists_legendaries

**C2** - The document's count of Kanto Pokemon still not delivered matches the encounter tables (LEG-05, AC 1)
Proof: run legend | LEG ok doc_missing_count_matches_tables

---

## Handoff

**Settled mid-build:** none
**Dispatched:** Verifier (fresh sub-agent) at HEAD 1590c6c, returned: FAIL with 3 findings, all closed in 9b14795. Screens sub-agent: not needed (no screen).
**Walked:** none

---

## Phase Execution Map

```
Phase 1

Phase 1:  T1 → T2
```
