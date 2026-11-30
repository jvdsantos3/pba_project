# Seafoam Floors Tasks

## Execution Protocol (MANDATORY -- do not skip)

Implement these tasks with the `tlc-spec-driven` skill: **activate it by name and follow its Execute flow and Critical Rules.** Do not search for skill files by filesystem path. The skill is the source of truth for the full flow (per-task cycle, sub-agent delegation, the walk, check_proofs, the Verifier and the screens sub-agent).

**If the skill cannot be activated, STOP and tell the user - do not proceed without it.**

---

**Design**: `.specs/features/seafoam-floors/design.md`
**Status**: Draft
**Approved**:
**Build**: `bash tools/checks/check_scripts.sh; bash tools/checks/check_boot.sh; bash tools/checks/check_import.sh`
**Run seafoam**: `bash tools/checks/check_seafoam.sh`
**Run legend**: `bash tools/checks/check_legendary.sh`

---

## Test Coverage Matrix

> Generated from the codebase, `AGENTS.md` and the spec. Guidelines found: `AGENTS.md` (every changed script goes in `tools/corrected_scripts.txt`; run the checks in `tools/checks/` with Godot windows closed). The project has no unit-test runner: its tests are Godot harnesses called by `check_*.sh` scripts (the legendary harness is the model).

| Code Layer | Required Test Type | Coverage Expectation | Location Pattern | Run Command |
| ---------- | ------------------ | -------------------- | ---------------- | ----------- |
| Scene / data of a floor (`.tscn`, `.json`) | integration (harness instantiates the scene with chosen flags) | Every criterion the scene decides: floors and stairs landing on the exact marker, boss placement, puzzle shape, door gating, items, wild zones | `tools/checks/seafoam_harness.gd` | `bash tools/checks/check_seafoam.sh` |
| GDScript logic (`sea_current.gd`) | integration | Both states of the flags, one flag only, none | `tools/checks/seafoam_harness.gd` | `bash tools/checks/check_seafoam.sh` |
| Articuno encounter (moved) | integration | Same cases as before, now on the B4F | `tools/checks/legendary_harness.gd` | `bash tools/checks/check_legendary.sh` |
| Generator / docs / wiring | none | build gate only | - | build gate only |
| Boulder push and fight outcomes (engine) | walk | Played once | - | walk |

## Gate Check Commands

| Gate Level | When to Use | Command |
| ---------- | ----------- | ------- |
| Quick | After a task with harness cases | `bash tools/checks/check_seafoam.sh` |
| Full | After a task that adds a scene or a script | `bash tools/checks/check_seafoam.sh; bash tools/checks/check_scripts.sh` |
| Build | After each phase and for tasks with no tests | `bash tools/checks/check_scripts.sh; bash tools/checks/check_boot.sh; bash tools/checks/check_import.sh` |

---

## Execution Plan

### Phase 1: Floors, stairs and the Articuno

```
T1 → T2 → T3 → T4
```

### Phase 2: Puzzle and current

```
T5 → T6 → T7
```

### Phase 3: Items, debug and docs

```
T8 → T9 → T10
```

---

## Task Breakdown

### T1: Manifest with six rooms and the test harness

**What**: `seafoam.json` lists `SeafoamEast`, `SeafoamLake`, `SeafoamWest`, `SeafoamB2F`, `SeafoamB3F`, `SeafoamB4F` with rects (centres x 168, 224, 280), the spawns of the design and `next` links; the Lake keeps `sf_east_stair` and `sf_west_stair` and gains `sf_b1f_down`. Creates `seafoam_harness.gd` (+ `.tscn`) and `check_seafoam.sh` with the first case.
**Where**: `data/interiors/seafoam.json`
**Depends on**: None
**Reuses**: `tools/checks/legendary_harness.gd` (loader helpers), `tools/checks/check_legendary.sh`, `data/interiors/cerulean_cave.json`
**Requirement**: SEA-01

**Done when**:

- [ ] Case `seafoam_manifest_floors` passes: the six nodes in order, each scene path `res://scenes/interiors/seafoam/<node>.tscn`, the Lake spawns `sf_east_stair`, `sf_west_stair`, `sf_b1f_down`, the old East and West spawns unchanged.
- [ ] `check_seafoam.sh` fails on any `SEA FAIL` and has a timeout.
- [ ] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T2: Generator and the three new floors

**What**: A script writes `SeafoamB2F`, `SeafoamB3F` and `SeafoamB4F` (Room with the seafoam textures, lamps, stair props, stair doors, spawn markers, a wild `SpawnZone` with `seafoam.json`) following the design table. The generated scenes are committed and edited by hand afterwards.
**Where**: `tools/gen_seafoam_floors.py`
**Depends on**: T1
**Reuses**: `tools/gen_cave_rooms.py`, `scenes/interiors/seafoam/SeafoamEast.tscn`
**Requirement**: SEA-01, SEA-04

**Done when**:

- [ ] Case `seafoam_new_floors_load` passes: the three scenes load, each holds the markers and doors of the design table, no node uses `trainer.gd`.
- [ ] Case `seafoam_floors_have_wild_zones` passes: B2F, B3F and B4F each have a `SpawnZone` whose table is `seafoam.json` (B1F already has its own zones, checked in the same case).
- [ ] Gate passes: `bash tools/checks/check_seafoam.sh; bash tools/checks/check_import.sh`

**Tests**: integration
**Gate**: full

---

### T3: Lake room becomes the B1F with a stair down

**What**: Add the stair down (`SfStairDown` to `sf_b2f_up`) and the marker `sf_b1f_down` at a walkable spot found with a physics probe, and take `Static_sf_articuno` out of the room.
**Where**: `scenes/interiors/seafoam/SeafoamLake.tscn`
**Depends on**: T2
**Reuses**: the stair doors of the same room (`SfStairEastUp`), the marker pattern
**Requirement**: SEA-01, SEA-02

**Done when**:

- [ ] Case `seafoam_stairs_connect` passes: every stair between the Lake, B2F, B3F and B4F lands on its exact marker and has a way back (the table of the design).
- [ ] Case `seafoam_old_spawns_kept` passes: `sf_east_in`, `sf_west_in`, `sf_east_stair`, `sf_west_stair` still exist and the Route 19 and Route 20 doors still target `sf_east_in` and `sf_west_in`.
- [ ] Case `articuno_not_in_lake` passes: no `Static_sf_articuno` in the Lake, even with `silph_finale_won`.
- [ ] Gate passes: `bash tools/checks/check_seafoam.sh; bash tools/checks/check_import.sh`

**Tests**: integration
**Gate**: full

---

### T4: Articuno on the B4F

**What**: Move `Static_sf_articuno` (same uid, fields and flag) to a large platform of `SeafoamB4F` (platform 24 x 22 m, arena 22 x 20 m, room 32 x 28 m, so a big flier has room to move), and move the Articuno cases of the legendary harness to the new scene.
**Where**: `scenes/interiors/seafoam/SeafoamB4F.tscn`
**Depends on**: T3
**Reuses**: the node as it was in `SeafoamLake.tscn` (commit 3acb9f9)
**Requirement**: SEA-02

**Done when**:

- [ ] Cases `articuno_hidden_without_flag`, `articuno_spawns_with_flag`, `articuno_capturable`, `articuno_hidden_when_flag_false`, `articuno_gone_after_static_flag` and `old_save_flags_enough` pass in `check_legendary.sh` against the B4F scene.
- [ ] Case `b4f_arena_large_and_inside` passes: the arena is at least 22 x 20 m, lies inside the platform rectangle, the platform lies inside the room walls, and the stair up, the Ultra Ball and the wild zone (with its roam radius) are outside the arena.
- [ ] Gate passes: `bash tools/checks/check_seafoam.sh; bash tools/checks/check_legendary.sh`

**Tests**: integration
**Gate**: full

---

### T5: Boulder puzzle on the B2F

**What**: Two `StrengthPuzzle` nodes (A: boulder (5,4), hole (18,4), flag `sf_current_1`; B: boulder (5,11), hole (18,11), flag `sf_current_2`) with the 24 x 16 grid, and the hole props.
**Where**: `scenes/interiors/seafoam/SeafoamB2F.tscn`
**Depends on**: None (follows Phase 1)
**Reuses**: `StrengthPuzzle3F` in `scenes/interiors/victory_road/VictoryRoad3F.tscn`
**Requirement**: SEA-03

**Done when**:

- [ ] Case `b2f_two_puzzles_with_flags` passes: two puzzle nodes, one boulder and one hole each, flags exactly `sf_current_1` and `sf_current_2`.
- [ ] Case `b2f_boulders_reach_holes` passes: pushing each boulder in a straight line with `can_move` reaches its hole, and the stair up is not blocked by a boulder.
- [ ] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T6: Sea current script

**What**: `sea_current.gd`: a `Node3D` with `flags`, `active` and a flowing water strip that shows only while `active`; polls the flags every 0.5 s.
**Where**: `scripts/interiors/sea_current.gd`
**Depends on**: T5
**Reuses**: `scripts/interiors/lava_plane.gd` (animated plane), `scripts/interiors/floor_mist.gd`
**Requirement**: SEA-03

**Done when**:

- [ ] Case `current_follows_flags` passes: with no flag, one flag and both flags `active` is true, true, false and the strip is visible, visible, hidden; clearing a flag turns it back on.
- [ ] Gate passes: `bash tools/checks/check_seafoam.sh; bash tools/checks/check_scripts.sh`

**Tests**: integration
**Gate**: full

---

### T7: Current and gated stair on the B3F

**What**: Add `SeaCurrent` (flags `sf_current_1`, `sf_current_2`) to `SeafoamB3F` and set `requires_flag = "sf_current_1,sf_current_2"` and the locked line on the stair down.
**Where**: `scenes/interiors/seafoam/SeafoamB3F.tscn`
**Depends on**: T6
**Reuses**: `Door.requires_flag` / `locked_lines`
**Requirement**: SEA-03

**Done when**:

- [ ] Case `b3f_stair_gated` passes: the stair down is closed with no flag and with one flag, open with both, and its locked line says the current is too strong.
- [ ] Case `b3f_current_water_follows_flags` passes: the `SeaCurrent` of the B3F is active without the flags and not with both.
- [ ] Gate passes: `bash tools/checks/check_seafoam.sh; bash tools/checks/check_import.sh`

**Tests**: integration
**Gate**: full

---

### T8: Ultra Ball on the B4F and current water there

**What**: A hidden `item_pickup` (`ultra_ball`) on the B4F and a `SeaCurrent` on the B4F water.
**Where**: `scenes/interiors/seafoam/SeafoamB4F.tscn`
**Depends on**: None (follows Phase 2)
**Reuses**: `Item_NorthNook` of the Lake room, `item_pickup.gd` `hidden`
**Requirement**: SEA-03, SEA-04

**Done when**:

- [ ] Case `b4f_hidden_ultra_ball` passes: an item with `item_id = ultra_ball`, `hidden = true` and a unique uid; case `lake_has_water_stone` passes: the Lake room keeps `sf_water_stone` with `item_id = water_stone`.
- [ ] Case `b4f_current_water_follows_flags` passes.
- [ ] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T9: Debug jump and walk harness

**What**: Point the `seafoam_articuno` jump at `sf_b4f_up` with the two puzzle flags set, and update the walk harness and the jump-point test to the B4F.
**Where**: `scripts/game.gd`
**Depends on**: T8
**Reuses**: the `seafoam_articuno` entry
**Requirement**: SEA-02

**Done when**:

- [ ] Case `jump_points_valid` (legendary harness) passes with the new spawn `sf_b4f_up` listed by the manifest.
- [ ] Gate passes: `bash tools/checks/check_legendary.sh; bash tools/checks/check_scripts.sh`

**Tests**: integration
**Gate**: full

---

### T10: Register scripts and update the docs

**What**: List `sea_current.gd` and the `game.gd` change in `tools/corrected_scripts.txt`, add `check_seafoam` to `run_all.sh`, refresh the report and update the Articuno row of `docs/mapeamento_firered.md` (five floors, puzzle).
**Where**: `tools/corrected_scripts.txt`
**Depends on**: T9
**Reuses**: the existing entries
**Requirement**: SEA-01

**Done when**:

- [ ] `bash tools/checks/check_report.sh` and `check_scripts.sh` pass.
- [ ] `run_all.sh` lists `check_seafoam`; the mapping document row of the Articuno names the B4F.

**Tests**: none
**Gate**: build

---

## Checks

**C1** - The Seafoam manifest lists the five floors as six rooms in order and keeps the old spawns (SEA-01, AC 1)
Proof: run seafoam | SEA ok seafoam_manifest_floors

**C2** - The three new floors load with their markers and doors, and have no trainers (SEA-01, AC 3; SEA-04, AC 1)
Proof: run seafoam | SEA ok seafoam_new_floors_load

**C3** - Every stair lands on its exact marker and has a way back (SEA-01, AC 2)
Proof: run seafoam | SEA ok seafoam_stairs_connect

**C4** - The Route 19 and Route 20 doors still lead to the old 1F spawns (SEA-01, AC 4)
Proof: run seafoam | SEA ok seafoam_old_spawns_kept

**C5** - Each of B1F to B4F has wild Pokemon from the Seafoam table (SEA-04, AC 1)
Proof: run seafoam | SEA ok seafoam_floors_have_wild_zones

**C6** - Articuno is not placed while `silph_finale_won` is unset (SEA-02, AC 1)
Proof: run legend | LEG ok articuno_hidden_without_flag

**C7** - With the flag, Articuno Lv 65 stands on the B4F in an ice arena with 2 Dewgong (SEA-02, AC 2)
Proof: run legend | LEG ok articuno_spawns_with_flag

**C8** - The Lake room (B1F) has no Articuno (SEA-02, AC 3)
Proof: run seafoam | SEA ok articuno_not_in_lake

**C9** - After `static_sf_articuno` is set, Articuno is not placed (SEA-02, AC 4)
Proof: run legend | LEG ok articuno_gone_after_static_flag

**C10** - Fleeing from Articuno on the B4F leaves it at full HP and not marked as gone (SEA-02, AC 5)
Proof: walk - on the B4F start the Articuno fight, wound it, end it as fled: HP back to max and no `static_sf_articuno` flag

**C11** - The B2F has two boulders and two holes in two puzzles with the flags `sf_current_1` and `sf_current_2` (SEA-03, AC 1)
Proof: run seafoam | SEA ok b2f_two_puzzles_with_flags

**C12** - Each boulder can be pushed in a straight line into its hole (SEA-03, AC 1)
Proof: run seafoam | SEA ok b2f_boulders_reach_holes

**C13** - A boulder pushed into a hole sets that hole's flag (SEA-03, AC 2)
Proof: walk - on the B2F push the boulder of puzzle A into its hole with `push()`: `sf_current_1` is set and the boulder is gone

**C14** - The B3F stair to the B4F is closed with no flag or one flag and open with both (SEA-03, AC 3, AC 4)
Proof: run seafoam | SEA ok b3f_stair_gated

**C15** - Trying the closed stair tells the player the current is too strong (SEA-03, AC 5)
Proof: run seafoam | SEA ok b3f_stair_locked_line

**C16** - The moving water shows while the flags are not both set and stops when they are, on the B3F and on the B4F (SEA-03, AC 3, AC 4)
Proof: run seafoam | SEA ok current_follows_flags

**C17** - The puzzle flags survive a save and load (SEA-03, AC 6)
Proof: run seafoam | SEA ok puzzle_flags_survive_save

**C18** - The Water Stone is in the B1F and the Ultra Ball is hidden on the B4F, each once (SEA-04, AC 2, AC 3)
Proof: run seafoam | SEA ok b4f_hidden_ultra_ball

**C19** - Leaving the B4F by the stair up does not change any puzzle flag (edge case)
Proof: run seafoam | SEA ok stair_up_keeps_flags

**C20** - The Lake keeps its old spawns so a save made in the old Lake still loads (edge case)
Proof: run seafoam | SEA ok seafoam_old_spawns_kept

**C22** - The Articuno arena is at least 22 x 20 m, lies on the platform, and the stair, the Ultra Ball and the wild zone are outside it (SEA-02, AC 2, AC 6)
Proof: run seafoam | SEA ok b4f_arena_large_and_inside

**C21** - A whole walk: with the two holes filled the player goes from the B2F to the B4F by the stairs and reaches the Articuno (Success Criteria)
Proof: walk - with a Strength Pokemon in the party push both boulders, take the stairs B2F to B3F to B4F and see Articuno on its platform

---

## Handoff

**Settled mid-build:** none
**Dispatched:** none
**Walked:** none

---

## Phase Execution Map

```
Phase 1 → Phase 2 → Phase 3

Phase 1:  T1 → T2 → T3 → T4
Phase 2:  T5 → T6 → T7
Phase 3:  T8 → T9 → T10
```
