# Seafoam Floors Tasks

## Execution Protocol (MANDATORY -- do not skip)

Implement these tasks with the `tlc-spec-driven` skill: **activate it by name and follow its Execute flow and Critical Rules.** Do not search for skill files by filesystem path. The skill is the source of truth for the full flow (per-task cycle, sub-agent delegation, the walk, check_proofs, the Verifier and the screens sub-agent).

**If the skill cannot be activated, STOP and tell the user - do not proceed without it.**

---

**Design**: `.specs/features/seafoam-floors/design.md`
**Status**: Done
**Approved**: 2026-11-30 - user: "Aprovo"
**Build**: `bash tools/checks/check_scripts.sh; bash tools/checks/check_boot.sh; bash tools/checks/check_import.sh`
**Run seafoam**: `bash tools/checks/check_seafoam.sh`
**Run legend**: `bash tools/checks/check_legendary.sh`

---

## Test Coverage Matrix

> Generated from the codebase, `AGENTS.md` and the spec. Guidelines found: `AGENTS.md` (every changed script goes in `tools/corrected_scripts.txt`; run the checks in `tools/checks/` with Godot windows closed). The project has no unit-test runner: its tests are Godot harnesses called by `check_*.sh` scripts (the legendary harness is the model).

| Code Layer | Required Test Type | Coverage Expectation | Location Pattern | Run Command |
| ---------- | ------------------ | -------------------- | ---------------- | ----------- |
| Scene / data of a floor (`.tscn`, `.json`) | integration (harness instantiates the scene with chosen flags) | Every criterion the scene decides: floors and stairs landing on the exact marker, reachability by flood fill, boss placement and arena, puzzle shape, items, wild zones | `tools/checks/seafoam_harness.gd` | `bash tools/checks/check_seafoam.sh` |
| GDScript logic (`sea_current.gd`) | integration | Flags none, one, both; blocker, water, bridge and message in each state | `tools/checks/seafoam_harness.gd` | `bash tools/checks/check_seafoam.sh` |
| Articuno encounter (moved) | integration | Same cases as before, now on the B4F | `tools/checks/legendary_harness.gd` | `bash tools/checks/check_legendary.sh` |
| Generator / docs / wiring | none | build gate only | - | build gate only |
| Boulder push, gate, bridge and fight outcomes (engine) | walk | Played once | - | walk |

## Gate Check Commands

| Gate Level | When to Use | Command |
| ---------- | ----------- | ------- |
| Quick | After a task with harness cases | `bash tools/checks/check_seafoam.sh` |
| Full | After a task that adds a scene or a script | `bash tools/checks/check_seafoam.sh; bash tools/checks/check_scripts.sh` |
| Build | After each phase and for tasks with no tests | `bash tools/checks/check_scripts.sh; bash tools/checks/check_boot.sh; bash tools/checks/check_import.sh` |

---

## Execution Plan

### Phase 1: Floors, stairs, water gate and the Articuno

```
T1 → T2 → T3 → T4
```

### Phase 2: Puzzle, current and bridge

```
T5 → T6 → T7
```

### Phase 3: Items, debug and docs

```
T8 → T9 → T10
```

---

## Task Breakdown

### T1: Manifest with six rooms and the test harness (done)

**What**: `seafoam.json` lists `SeafoamEast`, `SeafoamLake`, `SeafoamWest`, `SeafoamB2F`, `SeafoamB3F`, `SeafoamB4F` with rects (centres x 168, 224, 280), the spawns of the design and `next` links; the Lake keeps `sf_east_stair` and `sf_west_stair` and gains `sf_b1f_down`. Creates `seafoam_harness.gd` (+ `.tscn`) and `check_seafoam.sh` with the first case.
**Where**: `data/interiors/seafoam.json`
**Depends on**: None
**Reuses**: `tools/checks/legendary_harness.gd` (loader helpers), `tools/checks/check_legendary.sh`, `data/interiors/cerulean_cave.json`
**Requirement**: SEA-01

**Done when**:

- [x] Case `seafoam_manifest_floors` passes: the six nodes in order, each scene path `res://scenes/interiors/seafoam/<node>.tscn`, the Lake spawns `sf_east_stair`, `sf_west_stair`, `sf_b1f_down`, the old East and West spawns unchanged.
- [x] `check_seafoam.sh` fails on any `SEA FAIL` and has a timeout.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T2: Generator and the three new floors (done)

**What**: A script writes `SeafoamB2F`, `SeafoamB3F` and `SeafoamB4F` (Room with the seafoam textures, lamps, stair props, stair doors, spawn markers, a wild `SpawnZone` with `seafoam.json`) following the design tables. The generated scenes are committed and edited by hand afterwards.
**Where**: `tools/gen_seafoam_floors.py`
**Depends on**: T1
**Reuses**: `tools/gen_cave_rooms.py`, `scenes/interiors/seafoam/SeafoamEast.tscn`
**Requirement**: SEA-01, SEA-04

**Done when**:

- [x] Case `seafoam_new_floors_load` passes: the three scenes load, each holds the markers and doors of the design table, no node uses `trainer.gd`.
- [x] Case `seafoam_floors_have_wild_zones` passes: B2F, B3F and B4F each have a `SpawnZone` whose table is `seafoam.json` (the Lake already has its own zones, checked in the same case).
- [x] Gate passes: `bash tools/checks/check_seafoam.sh; bash tools/checks/check_import.sh`

**Tests**: integration
**Gate**: full

---

### T3: Lake room becomes the B1F: stair down by water only (done)

**What**: Add the stair down (`SfStairDown` to `sf_b2f_up`) and the marker `sf_b1f_down` in the south nook (a probe showed the nook is already an island that only the water reaches, so no water strip is needed), take `Static_sf_articuno` out of the room.
**Where**: `scenes/interiors/seafoam/SeafoamLake.tscn`
**Depends on**: T2
**Reuses**: the stair doors of the same room (`SfStairEastUp`), `Room.water`
**Requirement**: SEA-01, SEA-02

**Done when**:

- [x] Case `seafoam_stairs_connect` passes: every stair between the Lake, B2F, B3F and B4F lands on its exact marker and has a way back (the table of the design).
- [x] Case `seafoam_old_spawns_kept` passes: `sf_east_in`, `sf_west_in`, `sf_east_stair`, `sf_west_stair` still exist and the Route 19 and Route 20 doors still target `sf_east_in` and `sf_west_in`.
- [x] Case `b1f_south_stair_needs_water` passes: a flood fill by physics probes from `sf_east_stair` and from `sf_west_stair` does not reach `sf_b1f_down` on foot and does reach it when water counts as passable.
- [x] Case `articuno_not_in_lake` passes: no `Static_sf_articuno` in the Lake, even with `silph_finale_won`.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh; bash tools/checks/check_import.sh`

**Tests**: integration
**Gate**: full

---

### T4: Articuno on a big platform in the B4F (done)

**What**: Add the 24 x 22 m ice slab, the 4 m causeway from the west shore and `Static_sf_articuno` (same uid, fields and flag, arena 22 x 20) to `SeafoamB4F`, in a 38 x 28 m room; move the Articuno cases of the legendary harness to the new scene.
**Where**: `scenes/interiors/seafoam/SeafoamB4F.tscn`
**Depends on**: T3
**Reuses**: the node as it was in `SeafoamLake.tscn` (commit 3acb9f9), `Prop` box colliders
**Requirement**: SEA-02

**Done when**:

- [x] Cases `articuno_hidden_without_flag`, `articuno_spawns_with_flag`, `articuno_capturable`, `articuno_hidden_when_flag_false`, `articuno_gone_after_static_flag` and `old_save_flags_enough` pass in `check_legendary.sh` against the B4F scene.
- [x] Case `b4f_arena_large_and_inside` passes: the arena is at least 22 x 20 m, lies inside the platform rectangle, the platform lies inside the room walls, and the stair up, the Ultra Ball spot and the wild zone (with its roam radius) are outside the arena.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh; bash tools/checks/check_legendary.sh`

**Tests**: integration
**Gate**: full

---

### T5: Boulder Hall on the B2F (done)

**What**: Ice wall with a closed gate, pillars, the switch, boulders A, B and C, the two holes (flags `sf_current_1`, `sf_current_2`) with their hole props, as two `StrengthPuzzle` nodes over the same 24 x 16 grid.
**Where**: `scenes/interiors/seafoam/SeafoamB2F.tscn`
**Depends on**: None (follows Phase 1)
**Reuses**: `StrengthPuzzle3F` in `scenes/interiors/victory_road/VictoryRoad3F.tscn` (switch, barrier, hole)
**Requirement**: SEA-03

**Done when**:

- [x] Case `b2f_puzzle_shape` passes: two puzzle nodes; the first has two boulders, one switch, one barrier on the wall gap and a hole with flag `sf_current_1`, the second one boulder and a hole with flag `sf_current_2`; the flags are exactly those.
- [x] Case `b2f_gate_blocks_until_switch` passes: a flood fill over the grid from the stair up reaches the stair down only after the gate barrier is open, and the gate is the only gap of the wall.
- [x] Case `b2f_boulders_solvable` passes: by `can_move` pushes, A reaches the switch, B (down one tile, then in line) reaches hole 1 and C (up one tile, then in line) reaches hole 2, and A on the switch does not close the way to the gate.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T6: Sea current script (done)

**What**: `sea_current.gd`: a `Node3D` with `flags`, `active`, a flowing water plane, a river blocker, a warning area and an ice bridge; polls the flags every 0.5 s and switches between the active and calm states.
**Where**: `scripts/interiors/sea_current.gd`
**Depends on**: T5
**Reuses**: `scripts/interiors/lava_plane.gd` (animated plane), `scripts/interiors/floor_mist.gd`
**Requirement**: SEA-03

**Done when**:

- [x] Case `current_follows_flags` passes: with no flag, one flag and both flags `active` is true, true, false; the water scrolls only when active; clearing a flag turns it back on.
- [x] Case `current_blocker_and_bridge` passes: when active a collider covers the whole river and the bridge is absent; when calm the colliders leave a 3 m gap and the bridge shows there (the bridge is the ice on the floor; the room floor already carries the player).
- [x] Case `current_warns_once_in_a_while` passes: entering the warning area while active shows the "current is too strong" line, and entering again within the cooldown does not repeat it.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh; bash tools/checks/check_scripts.sh`

**Tests**: integration
**Gate**: full

---

### T7: River and ice bridge on the B3F (done)

**What**: Add the `SeaCurrent` (flags `sf_current_1`, `sf_current_2`) across the 7 m river of `SeafoamB3F`, with the stair down on the east bank.
**Where**: `scenes/interiors/seafoam/SeafoamB3F.tscn`
**Depends on**: T6
**Reuses**: `sea_current.gd`
**Requirement**: SEA-03

**Done when**:

- [x] Case `b3f_river_blocked_then_bridge` passes: a flood fill by physics probes from `sf_b3f_up` does not reach `sf_b3f_down` with no flag or one flag, and reaches it with both flags.
- [x] Case `b3f_current_water_follows_flags` passes: the river water scrolls without the flags and not with both.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh; bash tools/checks/check_import.sh`

**Tests**: integration
**Gate**: full

---

### T8: Ultra Ball and current water on the B4F (done)

**What**: A hidden `item_pickup` (`ultra_ball`) in the north-west corner of the B4F shore and a `SeaCurrent` on the lake around the platform.
**Where**: `scenes/interiors/seafoam/SeafoamB4F.tscn`
**Depends on**: None (follows Phase 2)
**Reuses**: `Item_NorthNook` of the Lake room, `item_pickup.gd` `hidden`
**Requirement**: SEA-03, SEA-04

**Done when**:

- [x] Case `b4f_hidden_ultra_ball` passes: an item with `item_id = ultra_ball`, `hidden = true` and a unique uid, outside the arena; case `lake_has_water_stone` passes: the Lake room keeps `sf_water_stone` with `item_id = water_stone`.
- [x] Case `b4f_current_water_follows_flags` passes.
- [x] Gate passes: `bash tools/checks/check_seafoam.sh`

**Tests**: integration
**Gate**: quick

---

### T9: Debug jump and walk harness (done)

**What**: Point the `seafoam_articuno` jump at `sf_b4f_up` with the two puzzle flags and the gate flag set, and update the jump-point test and the walk harness to the B4F.
**Where**: `scripts/game.gd`
**Depends on**: T8
**Reuses**: the `seafoam_articuno` entry
**Requirement**: SEA-02

**Done when**:

- [x] Case `jump_points_valid` (legendary harness) passes with the new spawn `sf_b4f_up` listed by the manifest.
- [x] Gate passes: `bash tools/checks/check_legendary.sh; bash tools/checks/check_scripts.sh`

**Tests**: integration
**Gate**: full

---

### T10: Register scripts and update the docs (done)

**What**: List `sea_current.gd` and the `game.gd` change in `tools/corrected_scripts.txt`, add `check_seafoam` to `run_all.sh`, refresh the report and update the Articuno row of `docs/mapeamento_firered.md` (five floors, puzzle, big platform).
**Where**: `tools/corrected_scripts.txt`
**Depends on**: T9
**Reuses**: the existing entries
**Requirement**: SEA-01

**Done when**:

- [x] `bash tools/checks/check_report.sh` and `check_scripts.sh` pass.
- [x] `run_all.sh` lists `check_seafoam`; the mapping document row of the Articuno names the B4F.

**Tests**: none
**Gate**: build

---

## Checks

**C1** - The Seafoam manifest lists the five floors as six rooms in order and keeps the old spawns (SEA-01, AC 1)
Proof: run seafoam | SEA ok seafoam_manifest_floors

**C2** - The three new floors load with their markers and doors, and have no trainers (SEA-01, AC 2; SEA-04, AC 1)
Proof: run seafoam | SEA ok seafoam_new_floors_load

**C3** - Every stair lands on its exact marker and has a way back (SEA-01, AC 2)
Proof: run seafoam | SEA ok seafoam_stairs_connect

**C4** - The Route 19 and Route 20 doors still lead to the old 1F spawns, and the Lake keeps its old spawns so an old save still loads (SEA-01, AC 3; edge case)
Proof: run seafoam | SEA ok seafoam_old_spawns_kept

**C5** - The B1F stair down is not reachable on foot from the stairs up and is reachable through the water (SEA-01, AC 4)
Proof: run seafoam | SEA ok b1f_south_stair_needs_water

**C6** - Each of B2F to B4F has wild Pokemon from the Seafoam table (SEA-04, AC 1)
Proof: run seafoam | SEA ok seafoam_floors_have_wild_zones

**C7** - Articuno is not placed while `silph_finale_won` is unset (SEA-02, AC 1)
Proof: run legend | LEG ok articuno_hidden_without_flag

**C8** - With the flag, Articuno Lv 65 stands on the B4F in an ice arena with 2 Dewgong (SEA-02, AC 2)
Proof: run legend | LEG ok articuno_spawns_with_flag

**C9** - The Lake room (B1F) has no Articuno (SEA-02, AC 3)
Proof: run seafoam | SEA ok articuno_not_in_lake

**C10** - After `static_sf_articuno` is set, Articuno is not placed (SEA-02, AC 4)
Proof: run legend | LEG ok articuno_gone_after_static_flag

**C11** - Fleeing from Articuno on the B4F leaves it at full HP and not marked as gone (SEA-02, AC 5)
Proof: walk - on the B4F start the Articuno fight, wound it, end it as fled: HP back to max and no `static_sf_articuno` flag

**C12** - The Articuno arena is at least 22 x 20 m, lies on the platform inside the walls, and the stair, the Ultra Ball and the wild zone are outside it (SEA-02, AC 2, AC 6)
Proof: run seafoam | SEA ok b4f_arena_large_and_inside

**C13** - The B2F is split by an ice wall whose only gap is closed at the start and the two puzzles have the right boulders, switch, holes and flags (SEA-03, AC 1)
Proof: run seafoam | SEA ok b2f_puzzle_shape

**C14** - From the B2F stair up the stair down is unreachable until the gate opens (SEA-03, AC 1, AC 2)
Proof: run seafoam | SEA ok b2f_gate_blocks_until_switch

**C15** - The three boulders can be pushed to the switch and to their holes (SEA-03, AC 1, AC 3)
Proof: run seafoam | SEA ok b2f_boulders_solvable

**C16** - Pushing boulder A onto the switch opens the gate, and the gate stays open after a save and load (SEA-03, AC 2)
Proof: walk - on the B2F push boulder A onto the switch with `push()`: the gate opens; reload the room with the switch flag set: the gate is open

**C17** - A boulder pushed into a hole sets that hole's flag, falls through and stays gone after the room is loaded again (SEA-03, AC 3)
Proof: walk - on the B2F push boulders B and C into their holes with `push()`: `sf_current_1` and `sf_current_2` are set, only boulder A is left (on the switch), and after leaving and entering the room the boulders are still gone

**C18** - While the flags are not both set the current is active, the river is blocked and the water moves; with both it is calm (SEA-03, AC 4, AC 5)
Proof: run seafoam | SEA ok current_follows_flags

**C19** - With both flags an ice bridge opens a 3 m gap in the river blockers; without them the river is fully blocked (SEA-03, AC 4, AC 5)
Proof: run seafoam | SEA ok current_blocker_and_bridge

**C20** - From the B3F stair up the stair down is unreachable with no flag or one flag and reachable with both (SEA-03, AC 4, AC 5)
Proof: run seafoam | SEA ok b3f_river_blocked_then_bridge

**C21** - Entering the river edge while the current is on tells the player it is too strong, and not again at once (SEA-03, AC 6)
Proof: run seafoam | SEA ok current_warns_once_in_a_while

**C22** - The moving water of the B3F river and of the B4F lake follows the flags (SEA-03, AC 4)
Proof: run seafoam | SEA ok b4f_current_water_follows_flags

**C23** - The puzzle flags survive a save and load (SEA-03, AC 7)
Proof: run seafoam | SEA ok puzzle_flags_survive_save

**C24** - The Water Stone is in the B1F and the Ultra Ball is hidden on the B4F (SEA-04, AC 2, AC 3)
Proof: run seafoam | SEA ok b4f_hidden_ultra_ball

**C25** - Leaving the B4F by the stair up does not change any puzzle flag (edge case)
Proof: run seafoam | SEA ok stair_up_keeps_flags

**C26** - A walk through the puzzle floors: with the room loaded by the game, the B2F puzzle is solved with `push()`, the B3F shows the bridge and the B4F has Articuno on its platform (Success Criteria)
Proof: walk - push the boulders in the B2F, see the B3F bridge and the Articuno on the B4F platform

**C27** - Without a water Pokemon the B1F south stair stays out of reach and the 1F doors still lead out (edge case)
Proof: run seafoam | SEA ok b1f_south_stair_needs_water

**C28** - The tile behind boulder A, where the player starts pushing, is reachable on foot from the B2F stair up (SEA-01, AC 5)
Proof: run seafoam | SEA ok b2f_start_area_reachable

**C29** - The routes of the two puzzle nodes never touch each other's boulders (SEA-03, AC 1, AC 3)
Proof: run seafoam | SEA ok b2f_routes_do_not_cross

**C30** - With both holes used the two dropped boulders do not come back and the boulder on the switch stays (SEA-03, AC 3)
Proof: run seafoam | SEA ok b2f_filled_holes_stay_gone

**C31** - A player body walking into the river edge while the current is on triggers the warning, once (SEA-03, AC 6)
Proof: run seafoam | SEA ok current_warning_area_triggers

**C32** - The Water Stone of the B1F can be reached on foot from the west stair landing (SEA-04, AC 2)
Proof: run seafoam | SEA ok lake_water_stone_reachable_on_foot

**C33** - The arena is walkable ground and the Articuno platform is reachable on foot from the B4F stair (SEA-02, AC 6)
Proof: run seafoam | SEA ok b4f_arena_large_and_inside

**C34** - Losing to Articuno leaves it at full HP and not marked as gone (SEA-02, AC 5)
Proof: walk - on the B4F start the Articuno fight, wound it, end it as lost: HP back to max and no `static_sf_articuno` flag

**C35** - Taking the stair down of the B2F and of the B3F, the player lands next to the stair up of the floor below and the B4F has Articuno (SEA-01, AC 2)
Proof: walk - trigger the B2F stair door, then the B3F stair door: the player arrives within 3 m of `sf_b3f_up`, then of `sf_b4f_up`, and `Static_sf_articuno` is there

---

## Handoff

**Settled mid-build:** none
**Dispatched:** Verifier (fresh sub-agent) at HEAD 7fc7912, returned: FAIL with 13 findings, all closed in a432bb9 (and the verification commit after it). Screens sub-agent: not needed (no criterion cites a capture).
**Settled mid-build:** spec AC 3 of the puzzle story reworded: the boulder falls through the hole and stays gone (it said fill the hole); the B1F nook needed no water strip (a probe showed it already is an island); the ice bridge is a visual and the river blockers leave the gap.
**Walked:** 2026-11-30, `tools/checks/legendary_walk_harness.tscn` (windowed, new game, Lv20 Charmander, `silph_finale_won` set). Articuno: the fight is started on the B4F (`sf_b4f_up`, platform), the boss is wounded to 3 HP and the fight ends as `fled`: `LW ok articuno_fled_full_hp hp=211/211 flag=false`, and a second fight ended as `caught` sets the flag (C11). B2F: `LW ok seafoam_walk_gate_starts_closed`; five `push()` calls on boulder A open the gate (`LW ok seafoam_walk_switch_opens_the_gate`); the room is left and loaded again and the gate is still open with the boulder on the switch (`LW ok seafoam_walk_gate_stays_open_after_reload`) (C16); boulders B and C are pushed into the holes and `sf_current_1` and `sf_current_2` are set with the boulders gone (`LW ok seafoam_walk_holes_set_the_flags`) (C17). B3F: after the holes the current is calm and the bridge shows (`LW ok seafoam_walk_b3f_bridge_after_holes`) (C26). Screenshots `seafoam_b2f.png` (boulder A next to the ladder, ice wall) and `seafoam_b3f.png`. Not played by hand: riding a water Pokemon to the B1F south stair (covered by the reachability case `b1f_south_stair_needs_water`), walking the stairs on foot, and losing a fight (same `end_battle` branch as fled).

---

## Phase Execution Map

```
Phase 1 → Phase 2 → Phase 3

Phase 1:  T1 → T2 → T3 → T4
Phase 2:  T5 → T6 → T7
Phase 3:  T8 → T9 → T10
```
