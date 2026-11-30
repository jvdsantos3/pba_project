# Cerulean Cave and Mewtwo Tasks

## Execution Protocol (MANDATORY -- do not skip)

Implement these tasks with the `tlc-spec-driven` skill: **activate it by name and follow its Execute flow and Critical Rules.** Do not search for skill files by filesystem path. The skill is the source of truth for the full flow (per-task cycle, sub-agent delegation, the walk, check_proofs, the Verifier and the screens sub-agent).

**If the skill cannot be activated, STOP and tell the user - do not proceed without it.**

---

**Design**: `.specs/features/cerulean-cave-mewtwo/design.md`
**Status**: Done
**Approved**: 2026-11-30 - user: "Pode commitar, fazer o push, e continuar"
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

### Phase 1: Cerulean Cave and Mewtwo

```
T1 → T2 → T3 → T4 → T5 → T6 → T7 → T8
```

---

## Task Breakdown

### T1: Psychic arena terrain (done)

**What**: `finale_terrain.gd` accepts kind `psychic`: `Battle.field_type_mult = {"psychic": 1.25}`, shader index 0.
**Where**: `scripts/story/finale_terrain.gd`
**Depends on**: None
**Reuses**: the `thunder` and `fire` branches of `apply`
**Requirement**: LEG-03

**Done when**:

- [x] Case `terrain_psychic_boosts_psychic` passes: after `apply("psychic")` the multiplier is 1.25 for `psychic`, and `clear()` empties it.
- [x] Gate passes: `bash tools/checks/check_legendary.sh` (12 cases)

**Tests**: integration
**Gate**: full

---

### T2: Cerulean Cave encounter table (done)

**What**: Wild encounter table for the cave floors: Golbat, Machoke, Parasect, Arbok, Kadabra, Dodrio, Raichu, Ditto, Electrode, Wigglytuff (FRLG list, levels 46-58).
**Where**: `data/encounters/cerulean_cave.json`
**Depends on**: T1
**Reuses**: `data/encounters/mt_moon_b2f.json` (format)
**Requirement**: LEG-03

**Done when**:

- [x] The table parses through `Encounters.load_table` and every species exists in `data/species.json` (case `cave_table_valid`).
- [x] Gate passes: `bash tools/checks/check_legendary.sh` (13 cases)

**Tests**: integration
**Gate**: quick

---

### T3: Cerulean Cave manifest (done)

**What**: Interior manifest with the three rooms, their rects, spawns and `next` links.
**Where**: `data/interiors/cerulean_cave.json`
**Depends on**: T2
**Reuses**: `data/interiors/seafoam.json`
**Requirement**: LEG-03

**Done when**:

- [x] The manifest lists `CeruleanCave1F`, `CeruleanCave2F`, `CeruleanCaveB1F` and the spawns of the design (case `cave_manifest_rooms`).
- [x] Gate passes: `bash tools/checks/check_legendary.sh` (14 cases)

**Tests**: integration
**Gate**: quick

---

### T4: Cerulean Cave interior set scene (done)

**What**: Interior set scene for the cave (player, camera, HUD, environment) pointing at the new manifest.
**Where**: `scenes/interiors/cerulean_cave_interiors.tscn`
**Depends on**: T3
**Reuses**: `scenes/interiors/seafoam_interiors.tscn`
**Requirement**: LEG-03

**Done when**:

- [x] The scene loads and its `manifest` is `res://data/interiors/cerulean_cave.json` (case `cave_set_scene_loads`).
- [x] Gate passes: `bash tools/checks/check_legendary.sh; bash tools/checks/check_import.sh`

**Tests**: integration
**Gate**: full

---

### T5: Room generator and the three floors (done)

**What**: A script that writes `CeruleanCave1F/2F/B1F.tscn` from the Seafoam room pattern: `Room`, rock props, lamps, a `SpawnZone` using the cave table, stair `Door`s between floors and the spawn markers. The generated scenes are committed; the generator is scaffolding that is not run again.
**Where**: `tools/gen_cave_rooms.py`
**Depends on**: T4
**Reuses**: `scenes/interiors/seafoam/SeafoamEast.tscn`
**Requirement**: LEG-03

**Done when**:

- [x] Three room scenes exist under `scenes/interiors/cerulean_cave/` and load.
- [x] Every stair `Door` points at a spawn marker that exists in the other room, in both directions (case `cave_stairs_connect`); no node of class `Trainer` in any floor (case `cave_has_no_trainers`); each floor has a `SpawnZone` using the cave table (case `cave_floors_have_encounters`).
- [x] Gate passes: `bash tools/checks/check_legendary.sh; bash tools/checks/check_import.sh`

**Tests**: integration
**Gate**: full

---

### T6: Mewtwo in the B1F room (done)

**What**: Add `Static_cc_mewtwo` (uid `cc_mewtwo`, Lv 80, `league_champion`, `terrain = psychic`, no adds, its moves) with a psychic arena.
**Where**: `scenes/interiors/cerulean_cave/CeruleanCaveB1F.tscn`
**Depends on**: T5
**Reuses**: `Static_r10_zapdos`
**Requirement**: LEG-03

**Done when**:

- [x] Cases `mewtwo_hidden_without_champion`, `mewtwo_spawns_with_champion`, `mewtwo_has_no_adds`, `mewtwo_gone_after_static_flag`, `mewtwo_capturable` pass.
- [x] Gate passes: `bash tools/checks/check_legendary.sh`

**Tests**: integration
**Gate**: quick

---

### T7: Cave door and guard in Cerulean City (done)

**What**: A `Door_cerulean_cave` with `requires_flag = league_champion` leading to `cc_1f_in`, the closed-cave guard (hidden once champion), a second guard that lets the player through, and an exit door from 1F back to a Cerulean spawn.
**Where**: `scenes/world/zones/cerulean_city.tscn`
**Depends on**: T6
**Reuses**: `NPC_CaveGuard` already in the scene, other `Door_*` nodes
**Requirement**: LEG-03

**Done when**:

- [x] Cases `guard_blocks_without_champion`, `door_opens_with_champion`, `cave_exit_returns_to_cerulean` pass.
- [x] Gate passes: `bash tools/checks/check_legendary.sh; bash tools/checks/check_import.sh`

**Tests**: integration
**Gate**: full

---

### T8: Debug jump points for the walk (done)

**What**: Entries in the debug jump list that put the player next to each legendary with the right flags (`silph_finale_won`, `league_champion`).
**Where**: `scripts/game.gd`
**Depends on**: T7
**Reuses**: the `power_plant_zapdos` entry
**Requirement**: LEG-03

**Done when**:

- [x] Entries `seafoam_articuno`, `volcano_moltres`, `cerulean_cave_mewtwo` exist and the spawn each names exists (case `jump_points_valid`).
- [x] Gate passes: `bash tools/checks/check_legendary.sh; bash tools/checks/check_scripts.sh`

**Tests**: integration
**Gate**: full

---

## Checks

**C1** - The cave guard blocks the entrance while `league_champion` is unset (LEG-03, AC 1)
Proof: run legend | LEG ok guard_blocks_without_champion

**C2** - With `league_champion`, the guard lets the player through and the door leads to 1F (LEG-03, AC 2)
Proof: run legend | LEG ok door_opens_with_champion

**C3** - Three floors exist and their stairs connect in both directions (LEG-03, AC 3)
Proof: run legend | LEG ok cave_stairs_connect

**C4** - Mewtwo Lv 80 stands alone on B1F in a psychic arena (LEG-03, AC 4)
Proof: run legend | LEG ok mewtwo_spawns_with_champion

**C5** - After `static_cc_mewtwo` is set, Mewtwo is not placed (LEG-03, AC 5)
Proof: run legend | LEG ok mewtwo_gone_after_static_flag

**C6** - Mewtwo is capturable: not `capture_blocked`, a positive catch rate, and a Master Ball catches it (LEG-03, AC 6)
Proof: run legend | LEG ok mewtwo_capturable

**C7** - Fleeing from Mewtwo leaves it at full HP and not marked as gone (LEG-03, AC 7)
Proof: walk - start the Mewtwo fight, wound it, end it as fled: HP back to max and no `static_cc_mewtwo` flag

**C8** - The cave has no trainers (LEG-03, AC 8)
Proof: run legend | LEG ok cave_has_no_trainers

**C9** - Leaving the cave returns the player to Cerulean City (LEG-03, AC 9)
Proof: run legend | LEG ok cave_exit_returns_to_cerulean

**C10** - The psychic arena boosts psychic moves by 1.25 (LEG-03, AC 4)
Proof: run legend | LEG ok terrain_psychic_boosts_psychic

**C11** - Mewtwo has no support Pokémon (LEG-03, AC 4)
Proof: run legend | LEG ok mewtwo_has_no_adds

**C12** - Every floor has wild encounters from the cave table (LEG-03, AC 8)
Proof: run legend | LEG ok cave_floors_have_encounters

**C13** - A fight with Mewtwo that ends as caught sets `static_cc_mewtwo` so it does not respawn (edge case)
Proof: walk - start the fight, end it as caught: `static_cc_mewtwo` is set

**C14** - The B1F wild zone, with its roam radius, stays out of the Mewtwo arena (LEG-03, AC 4)
Proof: run legend | LEG ok mewtwo_arena_clear_of_wild_zone

**C15** - The terrain kind the Mewtwo node asks for is one `finale_terrain` supports (LEG-03, AC 4)
Proof: run legend | LEG ok mewtwo_terrain_kind_is_supported

---

## Handoff

**Settled mid-build:** none
**Dispatched:** Verifier (fresh sub-agent) at HEAD 7f07a53, returned: FAIL with 4 findings, all closed in 0c1ed93. Screens sub-agent: not needed (no criterion cites a capture).
**Settled mid-build:** none. Deviations: `data/world.json` and `tools/corrected_scripts.txt` were also touched (the exit marker had to be listed; the repo check requires changed scripts to be registered).
**Walked:** 2026-11-30, `tools/checks/legendary_walk_harness.tscn` (windowed, new game, `silph_finale_won` and `league_champion` set, a Lv20 Charmander). The three cave floors load through `Transitions.go_to` (`cc_1f_in`, `cc_2f_up`, `cc_b1f_up`) with ladders, wild Pokemon and the cave look; B1F shows Mewtwo with its purple aura 4.5 m east of the player. Real fight: started with `Battle.start_battle`, Mewtwo wounded to 3 HP and ended as `fled` prints `LW ok caveb1f_fled_full_hp hp=281/281 flag=false`; a second fight ended as `caught` prints `LW ok caveb1f_caught_sets_flag`. Leaving the cave: `go_to` the overworld at `ce_cave_exit` puts the player at (435.0, -444.4) in front of the cave mouth, next to the open-guard NPC. Not played: walking the ladders by hand (the stairs are checked by `cave_stairs_connect`), and losing a fight (same `end_battle` branch as fled).