# Seafoam B2F Visuals Tasks

## Execution Protocol (MANDATORY -- do not skip)

Implement these tasks with the `tlc-spec-driven` skill: **activate it by name and follow its Execute flow and Critical Rules.** Do not search for skill files by filesystem path. The skill is the source of truth for the full flow (per-task cycle, sub-agent delegation, the walk, check_proofs, the Verifier and the screens sub-agent).

**If the skill cannot be activated, STOP and tell the user - do not proceed without it.**

---

**Design**: `.specs/features/seafoam-b2f-visuals/design.md`
**Status**: Approved
**Approved**: 2026-11-30 - user: "Aprovo"
**Build**: `bash tools/checks/check_scripts.sh; bash tools/checks/check_boot.sh; bash tools/checks/check_import.sh`
**Run seafoam**: `bash tools/checks/check_seafoam.sh`

---

## Test Coverage Matrix

> Generated from the codebase, `AGENTS.md` and the spec. Guidelines found: `AGENTS.md` (every changed script goes in `tools/corrected_scripts.txt`; run the checks with Godot windows closed). Tests are Godot harnesses called by `check_*.sh` scripts; the visual part is measured by captures in the windowed walk harness.

| Code Layer | Required Test Type | Coverage Expectation | Location Pattern | Run Command |
| ---------- | ------------------ | -------------------- | ---------------- | ----------- |
| Scene of the B2F (`.tscn`) | integration (harness instantiates the scene) | Ring completeness, kit pieces on the divider and the pillars, no visible flat boxes, decor removable, nothing scattered on puzzle cells, atmosphere nodes | `tools/checks/seafoam_harness.gd` | `bash tools/checks/check_seafoam.sh` |
| Puzzle and reach checks of `seafoam-floors` | integration | Keep passing unchanged | `tools/checks/seafoam_harness.gd` | `bash tools/checks/check_seafoam.sh` |
| Add-on install | integration | Files, license and plugin entry present | `tools/checks/seafoam_harness.gd` | `bash tools/checks/check_seafoam.sh` |
| Generator / docs / wiring | none | build gate only | - | build gate only |
| How the room looks | walk | 5 captures measured for black pixels, plus a look by the user | - | walk |

## Gate Check Commands

| Gate Level | When to Use | Command |
| ---------- | ----------- | ------- |
| Quick | After a task with harness cases | `bash tools/checks/check_seafoam.sh` |
| Full | After a task that adds a scene or a script | `bash tools/checks/check_seafoam.sh; bash tools/checks/check_scripts.sh` |
| Build | After each phase and for tasks with no tests | `bash tools/checks/check_scripts.sh; bash tools/checks/check_boot.sh; bash tools/checks/check_import.sh` |

---

## Execution Plan

### Phase 1: Diagnose, install, walls

```
T1 → T2 → T3 → T4
```

### Phase 2: Decoration, atmosphere, look

```
T5 → T6 → T7
```

---

## Task Breakdown

### T1: Find and fix the black cutout in the floor (done)

**What**: Capture the B2F from the five test positions, compare with the SeafoamEast using the Beckett `unshaded` and `wireframe` views, find what draws the black shape, write the cause in the task notes and fix it in the scene or script that causes it. Add the measuring step to the walk harness (fraction of pure black pixels in a circle around the player).
**Where**: `scenes/interiors/seafoam/SeafoamB2F.tscn`
**Depends on**: None
**Reuses**: `tools/checks/legendary_walk_harness.gd` (captures), `addons/beckett` (debug draw modes)
**Requirement**: B2V-02

**Done when**:

- [x] The cause is written in this task's notes below.
- [x] The walk harness prints `LW ok b2f_floor_black_<n> ratio=<r>` for 5 positions, each below 3%.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh`

**Notes (cause found)**: the dark stepped outline in the floor is the Room's `floor_band_texture` (`cave_band_sf_east`), a ring band that the original Seafoam rooms hide under their wall pieces; with no pieces it shows as a black cutout. Confirmed by removing the texture in a test run (`no_band` variant: the outline is gone) while removing shadows or the blue boxes changed nothing. The black wedge at the room edge is the Room wall tinted black with no wall pieces in front (fixed by the walls of T3). Fix: the B2F scene no longer sets `floor_band_texture`.

**Tests**: integration
**Gate**: quick

---

### T2: Install ProtonScatter (done)

**What**: Download ProtonScatter from its official repository into `addons/proton_scatter` with its LICENSE, enable it in `project.godot`, and check it loads in Godot 4.7 with no errors.
**Where**: `addons/proton_scatter/plugin.cfg`
**Depends on**: T1
**Reuses**: the other add-ons of the project (`addons/beckett`, `addons/duckpanel`)
**Requirement**: B2V-03

**Done when**:

- [x] Case `proton_scatter_installed` passes: `plugin.cfg`, a license file and the plugin entry in `project.godot` exist, and the `ProtonScatter` script loads.
- [x] `check_import.sh` and `check_boot.sh` pass with the add-on present.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh; bash tools/checks/check_import.sh`

**Tests**: integration
**Gate**: full

---

### T3: Wall generator and the ring (done)

**What**: A script writes the two-layer ring of kit wall pieces just outside the room rectangle into a `WallRing` node of the B2F, choosing each piece from the exposed sides of its cell. The ring has no gap and no collision.
**Where**: `tools/gen_b2f_walls.py`
**Depends on**: T2
**Reuses**: the piece pattern of `scenes/interiors/seafoam/SeafoamEast.tscn`, `scripts/interiors/prop_model.gd`
**Requirement**: B2V-01

**Done when**:

- [x] Case `b2f_wall_ring_complete` passes: every cell of the two-cell ring outside the 24 x 16 rectangle has exactly one kit piece (model path starts with `hgss/seafoam/wall_env` or is `rock_fill`), and no piece lies inside the rectangle.
- [x] The puzzle and reach cases of `seafoam-floors` still pass.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh; bash tools/checks/check_import.sh`

**Tests**: integration
**Gate**: full

---

### T4: Ice wall and pillars from the kit (done)

**What**: Rebuild the inner wall (column 11, gate excluded) and the nine pillars from kit pieces, and make the blue boxes invisible collision helpers.
**Where**: `scenes/interiors/seafoam/SeafoamB2F.tscn`
**Depends on**: T3
**Reuses**: the generator of T3 (`wall_env_ew`, `wall_env_nsew`)
**Requirement**: B2V-01

**Done when**:

- [x] Case `b2f_divider_and_pillars_from_kit` passes: every divider cell but the gate and each of the nine pillar cells has a kit model, and the model nodes sit on those cells.
- [x] Case `b2f_no_flat_boxes` passes: no visible `prop.gd` box in the room.
- [x] Case `b2f_collisions_unchanged` passes: the reach cases still hold with the new nodes (gate blocked, push spots reachable, routes free).
- [x] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T5: Scattered crystals and stalagmites (done)

**What**: A `Decor` node with ProtonScatter: crystal and stalagmite items in box shapes along the margins, with negative shapes over the boulder routes, the push spots, the stairs and the gate corridor.
**Where**: `scenes/interiors/seafoam/SeafoamB2F.tscn`
**Depends on**: None (follows Phase 1)
**Reuses**: ProtonScatter (T2), `cave_kit/cave-crystals.glb`
**Requirement**: B2V-03

**Done when**:

- [x] Case `b2f_scatter_count` passes: at least 12 instances are built under `Decor`.
- [x] Case `b2f_scatter_outside_puzzle_cells` passes: no instance lies on a route, push spot, stair or gate-corridor cell.
- [x] Case `b2f_works_without_decor` passes: with `Decor` freed, the puzzle nodes, the stairs and the gate are still there and the reach cases still hold.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T6: Atmosphere (done)

**What**: Under `Decor`: a low floor mist, two blue lights, emissive crystals with a small light, and four drip particle emitters near the walls.
**Where**: `scenes/interiors/seafoam/SeafoamB2F.tscn`
**Depends on**: T5
**Reuses**: `scripts/interiors/floor_mist.gd`, the `OmniLight3D` of the other Seafoam rooms
**Requirement**: B2V-03

**Done when**:

- [x] Case `b2f_atmosphere_nodes` passes: one `floor_mist.gd` node, at least two blue `OmniLight3D`, at least three crystals with an emissive material, at least four `CPUParticles3D`.
- [x] Case `b2f_frame_budget` passes: the time the harness spends on 120 process frames of the room is at most 130% of the same measure taken before this feature (stored in the case as a constant).
- [x] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T7: Walk, look and register (done)

**What**: Take the five captures again with everything in, run the whole check set, register the new script and the add-on, and update the docs.
**Where**: `tools/corrected_scripts.txt`
**Depends on**: T6
**Reuses**: `tools/report.sh`
**Requirement**: B2V-01, B2V-02, B2V-03

**Done when**:

- [x] `bash tools/checks/check_report.sh` and `check_scripts.sh` pass.
- [x] The walk prints the five `LW ok b2f_floor_black_<n>` lines and the captures are saved for the user.

**Tests**: none
**Gate**: build

---

## Checks

**C1** - The ring of kit wall pieces is complete on every cell just outside the room rectangle (B2V-01, AC 1)
Proof: run seafoam | SEA ok b2f_wall_ring_complete

**C2** - The inner wall (gate excluded) and the nine pillars are kit models on their cells (B2V-01, AC 2, AC 5)
Proof: run seafoam | SEA ok b2f_divider_and_pillars_from_kit

**C3** - The room has no visible flat colored box (B2V-01, AC 2, AC 3)
Proof: run seafoam | SEA ok b2f_no_flat_boxes

**C4** - The collisions of the room are unchanged: the gate blocks, the push spots and the routes are reachable (B2V-01, AC 4)
Proof: run seafoam | SEA ok b2f_collisions_unchanged

**C5** - In five positions fewer than 3% of the floor pixels around the player are pure black (B2V-02, AC 1)
Proof: walk - run the look harness: five captures in the B2F, black pixels in a circle around the player, `LOOK ok b2f_floor_black_<position>` for each

**C6** - The cause of the black cutout is written and fixed in the scene or script that caused it (B2V-02, AC 2)
Proof: walk - read the cause in the T1 notes and see the cutout gone in the captures

**C7** - ProtonScatter is installed with its license and enabled, and its script loads (B2V-03, AC 1)
Proof: run seafoam | SEA ok proton_scatter_installed

**C8** - At least 12 crystals or stalagmites are scattered in the B2F (B2V-03, AC 2)
Proof: run seafoam | SEA ok b2f_scatter_count

**C9** - No scattered instance lies on a route, push spot, stair or gate-corridor cell (B2V-03, AC 3)
Proof: run seafoam | SEA ok b2f_scatter_outside_puzzle_cells

**C10** - The room still works with the decoration removed (edge case)
Proof: run seafoam | SEA ok b2f_works_without_decor

**C11** - The B2F has a floor mist, two blue lights, glowing crystals and drip emitters (B2V-03, AC 4)
Proof: run seafoam | SEA ok b2f_atmosphere_nodes

**C12** - The room stays within 130% of the frame time it had before the feature (B2V-03, AC 5)
Proof: run seafoam | SEA ok b2f_frame_budget

**C13** - The existing puzzle and reach cases of `seafoam-floors` still pass (B2V-01, AC 4)
Proof: run seafoam | SEA ok b2f_gate_blocks_until_switch

---

## Handoff

**Settled mid-build:** none
**Dispatched:** none
**Walked:** none

---

## Phase Execution Map

```
Phase 1 → Phase 2

Phase 1:  T1 → T2 → T3 → T4
Phase 2:  T5 → T6 → T7
```
