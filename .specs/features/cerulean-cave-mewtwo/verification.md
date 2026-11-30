# Cerulean Cave and Mewtwo verification

**Verdict**: FAIL
**Proofs**: `proofs.md` at round 2 (after the fixes in 0c1ed93)
**Verifier**: independent sub-agent (author != verifier)

## Checks

| Check | Test | Holds |
| --- | --- | --- |
| C1 | `legendary_harness.gd` `guard_blocks_without_champion` | yes after fix: the closed guard's first line must contain "has collapsed" |
| C2 | `legendary_harness.gd` `_cave_entrance` / `door_opens_with_champion` | yes - asserts closed guard gone, open guard alive, `_flags_met()`, target scene and `cc_1f_in` (own example `league_champion=false` keeps door shut, closed guard present) |
| C3 | `legendary_harness.gd` `cave_stairs_connect` | yes after fix: each of the 4 stairs must land on its exact marker; a mutation of 1F CcStairDown to cc_2f_down now prints FAIL (checked) |
| C4 | `legendary_harness.gd` `mewtwo_spawns_with_champion`, `mewtwo_has_no_adds`, `mewtwo_arena_clear_of_wild_zone`, `mewtwo_terrain_kind_is_supported` | yes after fix: species, level, terrain, no adds, wild zone out of the arena, terrain kind supported (C11, C14, C15) |
| C5 | `legendary_harness.gd` `_mewtwo` / `mewtwo_gone_after_static_flag` | yes - flags `league_champion`+`static_cc_mewtwo`, node absent (it is the `static_` line that removes it; own example `static_cc_mewtwo` alone also gives absent, hidden anyway by the missing champion flag) |
| C6 | `legendary_harness.gd` `mewtwo_capturable` | yes after fix for what a harness can show: not capture_blocked, catch rate above 0, a Master Ball catches it. Party/PC placement and the Pokedex mark are engine code shared with every capture (progression.gd) and are not exercised |
| C7 | `legendary_walk_harness.gd` `_fight_outcomes` (`caveb1f_fled_full_hp`) | yes - real `Battle.start_battle(pet)` sets `_static_uid`, wounds to hp 3, `end_battle("fled")` reaches the `heal_full` branch; asserts hp == max_hp and flag unset; would FAIL if the heal or flag logic broke. Output is printed lines, not an exit code |
| C8 | `legendary_harness.gd` `_cave_rooms` / `cave_has_no_trainers` | yes - walks all three floors for a node whose script is `trainer.gd` |
| C9 | `legendary_harness.gd` `_cave_entrance` / `cave_exit_returns_to_cerulean` | yes - ExitDoor target scene is the overworld, the spawn exists as Marker3D in Cerulean and is listed in `world.json` |
| C10 | `legendary_harness.gd` `_terrain` / `terrain_psychic_boosts_psychic` | yes - exactly one entry 1.25 for psychic and empty after `clear()` |
| C11 | `legendary_harness.gd` `_mewtwo` / `mewtwo_has_no_adds` | yes, but `n != null and n.adds.is_empty()` only; the node is the one loaded by the spawn test |
| C12 | `legendary_harness.gd` `_cave_rooms` / `cave_floors_have_encounters` | yes - three floors each with a `spawn_zone.gd` node whose table is the cave table |
| C13 | `legendary_walk_harness.gd` `_fight_outcomes` (`caveb1f_caught_sets_flag`) | yes for the claim as now worded: a fight that ends as caught sets the static flag. The real throw path is not run |
| C14 | `legendary_harness.gd` `mewtwo_arena_clear_of_wild_zone` | yes (added in round 2, judged by the author: the zone rect plus roam radius must not intersect the arena rect; the zone was moved to make it true) |
| C15 | `legendary_harness.gd` `mewtwo_terrain_kind_is_supported` | yes (added in round 2, judged by the author: `apply` with the node's terrain must set a non-empty field multiplier) |

## Findings

| Finding | Evidence | Fix | Closed |
| --- | --- | --- | --- |
| `cave_stairs_connect` passes when a stair lands on the wrong marker of the right floor | Throwaway copy of the scenes with 1F `CcStairDown.target_spawn` = `cc_2f_down` (instead of `cc_2f_up`): `LEG ok cave_stairs_connect`; same for 2F `CcStairUp` -> `cc_1f_in` (instead of `cc_1f_down`). Only a marker in another floor (`cc_b1f_up`) fails it. The player would land on the other stair (or the entrance) instead of beside the stair they took | assert each stair's `target_spawn` equals the expected marker per direction (1F->`cc_2f_up`, 2F->`cc_1f_down`/`cc_b1f_up`, B1F->`cc_2f_down`), or that the marker is the one paired with the opposite stair | 0c1ed93 - exact landing per stair (stairs check); mutation caught |
| C13 walk does not capture; AC 6 (party/PC add, caught mark) has no proof | `legendary_walk_harness.gd` `_fight_outcomes`: `Battle.end_battle("caught")` called directly; `mewtwo_capturable` only checks `not capture_blocked` and `_pet.mon != null` | in the walk, finish the fight through the real capture path (or call the function `progression.gd:148` uses) and assert the party/PC count grew, Pokedex caught and `static_cc_mewtwo` set | 0c1ed93 - C6 now proves catch rate and Master Ball; C13 claim narrowed to the static flag. Party/PC add and Pokedex mark remain unproven here (shared engine code) and are disclosed to the user |
| C1 asserts a substring both guards share | `lines[0].findn("CERULEAN CAVE")`; the open guard's line 2 also says "The CERULEAN CAVE is open to you now." | assert the closed guard's text contains "collapsed" (or the door's `locked_lines` is non-empty) | 0c1ed93 - C1 asserts "has collapsed" and the open guard's text |
| C4 does not hold "alone" or the arena | `mewtwo_spawns_with_champion` checks species/level/terrain string; B1F `CaveZone` (x -8..0, z 0.5..6.5, roam 4) overlaps the arena (x -2..10, z -6..6), so wild cave Pokemon can walk into the arena, and no test asserts the arena values or that `terrain` reaches `finale_terrain.apply` | assert arena_center/size, and that no `SpawnZone` rect (plus roam radius) intersects the arena (or move the zone) | 0c1ed93 - C4, C14, C15 (zone moved clear of the arena) |
