# Seafoam B2F Rework Tasks

## Execution Protocol (MANDATORY -- do not skip)

Implement these tasks with the `tlc-spec-driven` skill: **activate it by name and follow its Execute flow and Critical Rules.** Do not search for skill files by filesystem path. The skill is the source of truth for the full flow (per-task cycle, sub-agent delegation, the walk, check_proofs, the Verifier and the screens sub-agent).

**If the skill cannot be activated, STOP and tell the user - do not proceed without it.**

---

**Design**: `.specs/features/seafoam-b2f-rework/design.md`
**Status**: Approved
**Approved**: 2026-11-30 - user: "Aprovo"
**Build**: `bash tools/checks/check_scripts.sh; bash tools/checks/check_boot.sh; bash tools/checks/check_import.sh`
**Run seafoam**: `bash tools/checks/check_seafoam.sh`

---

## Test Coverage Matrix

> Generated from the codebase, `AGENTS.md` and the spec. Guidelines found: `AGENTS.md` (every changed script goes in `tools/corrected_scripts.txt`; run the checks with Godot windows closed). Tests are Godot harnesses called by `check_*.sh`; the look is judged by captures and by the user playing.

| Code Layer | Required Test Type | Coverage Expectation | Location Pattern | Run Command |
| ---------- | ------------------ | -------------------- | ---------------- | ----------- |
| Scene of the B2F and generator | integration (harness instantiates the scene) | Size, ring, manifest, stairs, wall variety | `tools/checks/seafoam_harness.gd` | `bash tools/checks/check_seafoam.sh` |
| Puzzle chambers | integration with a push search over the real nodes | Gates, reach, pushes, solvable, reset | `tools/checks/seafoam_harness.gd` | `bash tools/checks/check_seafoam.sh` |
| Decor script and generated scenes | integration | Heights, counts, outside puzzle cells, lights, no add-on | `tools/checks/seafoam_harness.gd` | `bash tools/checks/check_seafoam.sh` |
| Docs / registration | none | build gate only | - | build gate only |
| How the room looks | walk | captures and a look by the user | - | walk |

## Gate Check Commands

| Gate Level | When to Use | Command |
| ---------- | ----------- | ------- |
| Quick | After a task with harness cases | `bash tools/checks/check_seafoam.sh` |
| Full | After a task that adds a scene or a script | `bash tools/checks/check_seafoam.sh; bash tools/checks/check_scripts.sh` |
| Build | After each phase and for tasks with no tests | `bash tools/checks/check_scripts.sh; bash tools/checks/check_boot.sh; bash tools/checks/check_import.sh` |

---

## Execution Plan

### Phase 1: Crystals and the bigger room

```
T1 → T2
```

### Phase 2: The three chambers

```
T3 → T4 → T5
```

### Phase 3: Variety, decoration, look

```
T6 → T7 → T8
```

---

## Task Breakdown

### T1: Find the crystal bug and ground the decor models (done) (done)

**What**: Measure the crystal and rock models (lowest point against their origin), write the cause in the notes, generate scenes whose models stand on y=0 and use them as the ProtonScatter sources.
**Where**: `scripts/interiors/b2f_decor.gd`
**Depends on**: None
**Reuses**: `scripts/interiors/b2f_decor.gd`, `assets/models/cave_kit/`
**Requirement**: B2R-03

**Done when**:

- [x] The cause is written in this task's notes.
- [x] Case `b2f_decor_grounded` passes: the lowest point of every scattered model is within 0.05 m of y=0.
- [x] The earlier decor cases still pass.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh`

**Notes (cause found)**: the models already have their base at y=0 (measured: crystals y 0..0.73, rocks y 0..0.98). The bug was the scatter shapes: boxes 1.0 m thick centred on the floor made `create_inside_random` pick heights between -0.5 and +0.5, so crystals floated or sank (the case first failed with offsets from -0.37 to +0.42 m). Fix: the shapes are 0.02 m thick, so every instance lies on y=0 (`scripts/interiors/b2f_decor.gd`). No wrapper scenes were needed.

**Tests**: integration
**Gate**: quick

---

### T2: Room at 36 x 24 cells, ring and stairs (done)

**What**: Generalise the wall generator to 36 x 24 cells, enlarge the Room, the invisible edge blocks, the wild zone and the manifest rectangle, move the stairs (up on the west side, down on the east side), and replace the old puzzle nodes with the empty chamber skeleton (outer walls only). The reach and ring cases are rewritten for the new size.
**Where**: `tools/gen_b2f_walls.py`
**Depends on**: T1
**Reuses**: the generator and cases of `seafoam-b2f-visuals`
**Requirement**: B2R-01

**Done when**:

- [x] Case `b2f_size_and_ring` passes: ring of two cells on every cell outside 36 x 24, none inside.
- [x] Case `b2f_manifest_rect_no_overlap` passes: the manifest rectangle matches the room and overlaps no other Seafoam room.
- [x] Case `b2f_stairs_sides` passes: the up stair west of the room centre, the down stair east of it.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T3: Chamber 1 and the push solver (done)

**What**: Divider walls and gate at column 11, chamber 1 with one boulder, a switch that needs two push directions and a hole with flag `sf_b2f_hole_1`; the push-search solver in the harness.
**Where**: `scenes/interiors/seafoam/SeafoamB2F.tscn`
**Depends on**: None (follows Phase 1)
**Reuses**: `scripts/world/strength_puzzle.gd`
**Requirement**: B2R-02

**Done when**:

- [x] Case `b2f_chamber_1_solvable` passes: the search reaches the switch and the hole, with a push in two directions.
- [x] Case `b2f_gate_1_blocks_until_switch` passes: the next chamber is unreachable on foot with the gate closed and reachable once `sf_b2f_switch_1` is set.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T4: Chamber 2 (done)

**What**: Divider at column 23, chamber 2 with two boulders that depend on each other, a switch, a gate and a hole with `sf_current_1`.
**Where**: `scenes/interiors/seafoam/SeafoamB2F.tscn`
**Depends on**: T3
**Reuses**: the solver of T3
**Requirement**: B2R-02

**Done when**:

- [x] Case `b2f_chamber_2_solvable` passes: the search reaches the switch and the hole.
- [x] Case `b2f_gate_2_blocks_until_switch` passes (flag `sf_b2f_switch_2`).
- [x] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T5: Chamber 3 and the whole puzzle (done)

**What**: Chamber 3 with three boulders, a switch, the last gate toward the down stair and a hole with `sf_current_2`; whole-room cases.
**Where**: `scenes/interiors/seafoam/SeafoamB2F.tscn`
**Depends on**: T4
**Reuses**: the solver of T3
**Requirement**: B2R-02

**Done when**:

- [x] Case `b2f_chamber_3_solvable` passes and `b2f_three_gates` passes: exactly three gates, each tied to its own switch flag.
- [x] Case `b2f_push_count` passes: the minimum pushes over the chambers sum to at least 8.
- [x] Case `b2f_down_stair_closed_until_all` passes: the down stair is unreachable with any gate closed, reachable with all three open.
- [x] Case `b2f_reentry_resets_boulders` passes: boulders of chambers with no switch flag are back at their starts after leaving and entering again, and opened gates stay open; the up stair is reachable with a boulder stuck.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T6: Varied walls (done)

**What**: The generator picks wall models by a fixed seed from several kit models and breaks runs of identical neighbours.
**Where**: `tools/gen_b2f_walls.py`
**Depends on**: None (follows Phase 2)
**Reuses**: `assets/models/hgss/seafoam/`, `assets/models/cave_kit/cave-rocks.glb`
**Requirement**: B2R-04

**Done when**:

- [x] Case `b2f_wall_variety` passes: at least four distinct models across the ring and inner walls, and no straight run of more than three identical neighbouring pieces.
- [x] The ring and puzzle cases still pass.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T7: More decoration and light (done)

**What**: Raise the scatter to at least 80 instances over margins and chamber corners with negative shapes built from the puzzle cells, add cold-blue lights (at least eight, no shadows).
**Where**: `scripts/interiors/b2f_decor.gd`
**Depends on**: T6
**Reuses**: the decor script and grounded scenes of T1
**Requirement**: B2R-04

**Done when**:

- [x] Case `b2f_decor_80_outside_puzzle` passes: at least 80 instances, none on a route, push spot, switch, gate, hole or stair cell read from the puzzle nodes.
- [x] Case `b2f_lights_and_budget` passes: at least 8 blue lights, none with shadows, nodes within the limit.
- [x] Case `b2f_decor_skips_without_addon` still passes.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T8: Walk, look and register (done)

**What**: Capture the room from several positions, register the new scripts, refresh the report and update the docs.
**Where**: `tools/corrected_scripts.txt`
**Depends on**: T7
**Reuses**: `tools/report.sh`, `tools/checks/b2f_look_harness.gd`
**Requirement**: B2R-01, B2R-02, B2R-03, B2R-04

**Done when**:

- [x] `bash tools/checks/check_report.sh` and `check_scripts.sh` pass.
- [x] The captures are saved for the user.

**Tests**: none
**Gate**: build

---

## Checks

**C1** - The room is 36 x 24 cells with a complete two-cell ring (B2R-01, AC 1)
Proof: run seafoam | SEA ok b2f_size_and_ring

**C2** - The manifest rectangle matches and overlaps no other room (B2R-01, AC 2)
Proof: run seafoam | SEA ok b2f_manifest_rect_no_overlap

**C3** - Up stair west, down stair east (B2R-01, AC 3)
Proof: run seafoam | SEA ok b2f_stairs_sides

**C4** - Exactly three gates, each tied to its own switch flag (B2R-02, AC 1)
Proof: run seafoam | SEA ok b2f_three_gates

**C5** - A switch flag opens its gate and makes the next chamber reachable (B2R-02, AC 2)
Proof: run seafoam | SEA ok b2f_gate_1_blocks_until_switch

**C6** - The puzzle needs at least 8 pushes, one chamber with two push directions (B2R-02, AC 3)
Proof: run seafoam | SEA ok b2f_push_count

**C7** - Every chamber is solvable by search (B2R-02, AC 4)
Proof: run seafoam | SEA ok b2f_chamber_3_solvable

**C8** - The down stair is closed on foot while any gate is closed (B2R-02, AC 5)
Proof: run seafoam | SEA ok b2f_down_stair_closed_until_all

**C9** - Boulders reset on re-entry, opened gates stay, and the up stair stays reachable (B2R-02, AC 6, edge)
Proof: run seafoam | SEA ok b2f_reentry_resets_boulders

**C10** - The cause of the crystal bug is written and fixed at its source (B2R-03, AC 1)
Proof: walk - read the cause in the T1 notes and see the crystals standing on the floor in the captures

**C11** - Every scattered model stands within 0.05 m of the floor (B2R-03, AC 2)
Proof: run seafoam | SEA ok b2f_decor_grounded

**C12** - Walls mix at least four models with no run over three (B2R-04, AC 1)
Proof: run seafoam | SEA ok b2f_wall_variety

**C13** - At least 80 decoration instances, none on a puzzle cell (B2R-04, AC 2; edge)
Proof: run seafoam | SEA ok b2f_decor_80_outside_puzzle

**C14** - At least 8 blue lights without shadows, within the frame budget (B2R-04, AC 3)
Proof: run seafoam | SEA ok b2f_lights_and_budget

**C15** - The room loads and skips the decoration when ProtonScatter is missing (B2R-04, AC 4)
Proof: run seafoam | SEA ok b2f_decor_skips_without_addon

**C16** - Gate 2 opens with its switch flag and not before (B2R-02, AC 1, AC 2)
Proof: run seafoam | SEA ok b2f_gate_2_blocks_until_switch

**C17** - Gate 3 opens with its switch flag and not before (B2R-02, AC 1, AC 2)
Proof: run seafoam | SEA ok b2f_gate_3_blocks_until_switch

**C18** - Chamber 1 is solvable by search and needs two push directions (B2R-02, AC 3, AC 4)
Proof: run seafoam | SEA ok b2f_chamber_1_solvable

**C19** - Chamber 2 is solvable by search (B2R-02, AC 4)
Proof: run seafoam | SEA ok b2f_chamber_2_solvable

---

## Handoff

**Settled mid-build:** none
**Dispatched:** Verifier for seafoam-b2f-rework at HEAD after T8
**Walked:** none

---

## Phase Execution Map

```
Phase 1 → Phase 2 → Phase 3

Phase 1:  T1 → T2
Phase 2:  T3 → T4 → T5
Phase 3:  T6 → T7 → T8
```
