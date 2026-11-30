# Seafoam Floors verification

**Verdict**: FAIL
**Proofs**: `proofs.md` at 3fb9b7d1
**Verifier**: independent sub-agent (author != verifier)

## Checks

| Check | Test | Holds |
| --- | --- | --- |
| C1 | `seafoam_harness.gd` `seafoam_manifest_floors`, `seafoam_stairs_connect` | yes after fix (a432bb9): spawns, rects, sizes and links of the manifest are compared with the scenes in the stairs case |
| C2 | `seafoam_harness.gd` `seafoam_new_floors_load` | yes |
| C3 | `seafoam_harness.gd` `seafoam_stairs_connect` | yes after fix (a432bb9): the landing must belong to the right floor and be within 3.2 m of the stair back; mutation B4F landing moved 19 m now fails |
| C4 | `seafoam_harness.gd` `seafoam_old_spawns_kept` | yes |
| C5 | `seafoam_harness.gd` `b1f_south_stair_needs_water` | yes after fix (a432bb9): the goal is the stair door and the marker, a blocked goal cell or one outside the grid now fails |
| C6 | `seafoam_harness.gd` `seafoam_floors_have_wild_zones` | yes after fix (a432bb9): four floors, the Lake included; trainers are checked by C2 |
| C7 | `legendary_harness.gd` `articuno_hidden_without_flag` | yes |
| C8 | `legendary_harness.gd` `articuno_spawns_with_flag` | yes |
| C9 | `seafoam_harness.gd` `articuno_not_in_lake` | yes (by node name `Static_sf_articuno` only) |
| C10 | `legendary_harness.gd` `articuno_gone_after_static_flag` | yes |
| C11 | walk `_fight_outcomes` (articuno fled and lost) | yes after fix (a432bb9): the lost result is exercised too (with no whiteout), on the B4F |
| C12 | `seafoam_harness.gd` `b4f_arena_large_and_inside` | yes after fix (a432bb9): the Ultra Ball must exist, every metre of the arena is walkable ground and the arena centre is reachable on foot from the stair |
| C13 | `seafoam_harness.gd` `b2f_puzzle_shape` | yes (grid wall only; the physical wall is C14) |
| C14 | `seafoam_harness.gd` `b2f_gate_blocks_until_switch` | yes (M2: 1 m gap in the north wall makes it fail) |
| C15 | `seafoam_harness.gd` `b2f_boulders_solvable` | yes, with limits: fixed author routes, only `level()=="#"` for the pusher tile, `can_move` of puzzle A and puzzle B do not see each other's boulders (own example E4), and it does not prove the push spots are reachable (E5: they are) |
| C16 | `legendary_walk_harness.gd` `_seafoam_walk` (`seafoam_walk_switch_opens_the_gate`, `seafoam_walk_gate_stays_open_after_reload`) | yes for the logic (`push()` x5, flag, barrier `open`, reload via `Transitions.go_to`); it bypasses `can_move`, the Strength pilot and `_physics_process`, and reads `.open`, not the collider |
| C17 | walk `_seafoam_walk` | yes after fix (a432bb9): the boulders B and C leave the puzzle (boulder_tiles) and stay gone after the room is loaded again; rules hidden_by were added to the scene |
| C18 | `seafoam_harness.gd` `current_follows_flags` | yes |
| C19 | `seafoam_harness.gd` `current_blocker_and_bridge` | yes (reads shape sizes and `disabled`; physical effect is C20) |
| C20 | `seafoam_harness.gd` `b3f_river_blocked_then_bridge` | yes (M1: blockers removed, fails) |
| C21 | `seafoam_harness.gd` `current_warns_once_in_a_while`, `current_warning_area_triggers` | yes after fix (a432bb9): a player-group body walks into the real area; the mask-0 mutation now fails |
| C22 | `seafoam_harness.gd` `b4f_current_water_follows_flags` | yes after fix (a432bb9): none, one and both flags |
| C23 | `seafoam_harness.gd` `puzzle_flags_survive_save` | yes (`to_dict`/`from_dict` round trip, not the file on disk) |
| C24 | `seafoam_harness.gd` `b4f_hidden_ultra_ball`, `lake_has_water_stone`, `lake_water_stone_reachable_on_foot` | yes after fix (a432bb9): the Water Stone is reachable on foot from the west landing |
| C25 | `seafoam_harness.gd` `stair_up_keeps_flags` | yes, weak - checks the door has no `pass_flag`/`requires_*` and that flags do not change while standing 40 frames; the stair is never taken |
| C26 | walk `_seafoam_walk` | partly after fix (a432bb9): the stairs of the B2F and B3F are triggered for real and the walk ends on the B4F with Articuno; the bridge is not walked by input (C20 floods the physics for it) and the B1F ride is covered by C5 only |
| C27 | `seafoam_harness.gd` `b1f_south_stair_needs_water`, `seafoam_old_spawns_kept` | yes after fix (a432bb9) for the water gate; the 1F doors still lead out by C4 |
| C28 | `seafoam_harness.gd` `b2f_start_area_reachable` | yes (added in round 2, judged by the author) |
| C29 | `seafoam_harness.gd` `b2f_routes_do_not_cross` | yes (added in round 2, judged by the author) |
| C30 | `seafoam_harness.gd` `b2f_filled_holes_stay_gone` | yes (added in round 2, judged by the author) |
| C31 | `seafoam_harness.gd` `current_warning_area_triggers` | yes (added in round 2, judged by the author) |
| C32 | `seafoam_harness.gd` `lake_water_stone_reachable_on_foot` | yes (added in round 2, judged by the author) |
| C33 | `seafoam_harness.gd` `b4f_arena_large_and_inside` | yes (added in round 2, judged by the author) |
| C34 | walk `_fight_outcomes` (articuno lost) | yes (added in round 2: the fight ends as lost with no whiteout and the Articuno heals, no flag) |
| C35 | walk `_seafoam_walk` (stair door triggers) | yes (added in round 2: the doors are triggered with the player as the body) |

## Findings

| Finding | Evidence | Fix | Closed |
| --- | --- | --- | --- |
| F1: stair landing test holds only names (C3) | M4: `sf_b4f_up` moved to (-14.7, 0, -9.6), 19 m from `SfStairUp` at (-16, 0, 9.6): all 21 cases pass. The check `markers[expected] == door's room` only rejects the same floor, not a wrong floor, so a marker moved to another floor passes too | assert each landing marker lies in the room of the destination floor and within ~2 m of that floor's matching stair door, and outside the door's trigger | a432bb9 - C3 |
| F2: manifest of the new floors is not asserted (C1) | M5: `sf_b3f_down` removed from the B3F `spawns` list: all cases pass. `spawns`, `rect` and `next` of B2F-B4F are never compared with the scenes, yet `interior_rooms.gd` picks the room to own by `spawns` and by `rect` | in `seafoam_manifest_floors`, compare each room's `spawns` with the scene's markers, `rect` with the scene transform and `Room.size`, and `next` with the stair doors | a432bb9 - C1 and C3 |
| F3: B1F stair down test targets the marker, not the stair (C5, C27) | M3b: `SfStairDown` moved onto the east shore with the marker unmoved: all cases pass (probe E7 shows the real door is on the island: on foot false, swimming true, so today it holds). `_reach` also returns true for a goal cell that is blocked but has a reachable neighbour, and clamps a goal outside the rect to the border | flood fill to `SfStairDown`'s position as well; fail when the goal cell itself is blocked or outside the rect | a432bb9 - C5 |
| F4: B1F wild zone and no-trainer rule are not asserted (C6) | `seafoam_floors_have_wild_zones` counts `zones == 3` over B2F, B3F, B4F; the Lake is not opened (tasks.md T2 says "checked in the same case") | add the Lake to the case (a `SpawnZone` and no `trainer.gd`) | a432bb9 - C6 |
| F5: Ultra Ball outside the arena is not held (C12, C24) | M9b: `Item_UltraBall` renamed and moved to (3, 0, 0), the arena centre: all cases pass, because `b4f_arena_large_and_inside` does `if ball != null and ...` and C24 never reads its position | find the ball by uid (as C24 does) and fail when missing or inside the arena; the platform is a `collide = false` prop - state in the test (or make the real floor match) that the arena lies in the platform prop's rectangle | a432bb9 - C12 |
| F6: boulders do not stay in the hole (C17, SEA-03 AC3) | `strength_puzzle.gd` `_ready` re-adds every boulder without a rule at its start tile and keeps no state for a boulder that fell; after leaving and re-entering the B2F, boulders B and C are back at (14,3) and (14,12) and the holes are open, while `sf_current_*` stay set. The walk asserts `has_boulder(hole)`, which is always false, and never reloads after the holes. AC3 says "the boulder SHALL fill the hole" | add a rule such as `hidden_by:sf_current_1` to the boulders (the script supports it) and a walk or harness case that reloads the B2F after both flags and expects no boulder B/C and the flags set; assert that the boulder tile list shrank before the fall rather than `has_boulder(hole)` | a432bb9 - C17, C30 and hidden_by rules in the B2F scene (the spec said fill, the engine drops the boulder: AC 3 now says fall and stay gone) |
| F7: warning area not exercised (C21) | M7: `_warn_area.collision_mask = 0` leaves all cases green; `try_warn()` is called directly. The area sits only on the west bank (x = -size.x/2 - 0.9) | in a harness case instantiate the B3F, place a body in group `player` (layer 1) at the west edge and wait a physics frame; expect the message, and none when calm | a432bb9 - C21, C31 |
| F8: B4F moving water only tested for none and both flags (C22) | M13b: all five B4F `SeaCurrent` nodes set to `sf_current_1` only: green (AC4 says moving "while the flags are not both set"). The selected proof is the B4F case; the B3F water case is not selected for C22 | add the one-flag state to the B4F case (and to B3F's, which has it) and select both cases for C22 | a432bb9 - C22 |
| F9: "loses to Articuno" not covered (C11) | `_fight_outcomes` only ends the fight as `fled`; AC5 says "flees from or loses to"; `battle.gd` handles `"lost"` in the same `elif` but it is never run | add `Battle.end_battle("lost")` with HP 3 and expect full HP and no `static_sf_articuno` | a432bb9 - C11, C34 (lost, with no whiteout) |
| F10: the end-to-end walk does not walk (C26) | `_seafoam_walk` jumps with `Transitions.go_to(spawn)`, uses `push()` (no `can_move`, no pilot), never triggers a stair door and never reads Articuno on the B4F after solving; the Success Criterion "go from the 1F to the B4F and reach Articuno only after the puzzle" has no check. The claim that Articuno cannot be reached on foot without the B3F bridge is only implied (B4F has one entrance, the stair, and no collider besides the walls: probe E6 shows the stair landing reaches the whole platform) | assert in the walk: B3F bridge present, the B3F stair-down door reachable from the landing, then arrival on `sf_b4f_up` and `Static_sf_articuno` present; add a harness case that the only doors into the B4F come from the B3F stair down | a432bb9 - C35 triggers the stair doors; walking the bridge by input is not done, C20 floods the physics for it (disclosed) |
| F11: criterion "B2F stair up reachable on foot" has no check (SEA-01 AC5) | No test floods from the B1F landing to the B2F stair; probe E3 shows `sf_b2f_up` reaches the `SfStairUp` door (true) and not the `SfStairDown` door (false) with the gate closed, but nothing asserts it. Same for B3F landing to `SfStairUp` and the B3F/B4F doors with the bridge (probe E2: true) | add flood fills landing -> own stair-up door on B2F, B3F and B4F, and landing -> stair-down door on B3F with both flags | a432bb9 - C28 and C33 |
| F12: the two B2F puzzle nodes ignore each other's boulders (C15) | probe E4: `StrengthPuzzleA.can_move((14,11),(0,1))` is true while `StrengthPuzzleB` holds a boulder at (14,12); a boulder of one node can be pushed through one of the other (visual overlap, no collision between `AnimatableBody3D` tweens) and the solver does not see it | either merge the two puzzles' boulder checks or add a case that the routes of A, B, C never share a tile (the planned routes use rows 4 and 11, so today it does not occur) | a432bb9 - C29 |
| F13: Water Stone pick-up not asserted (SEA-04 AC2) | `lake_has_water_stone` checks only node, uid and `item_id`; the stone is at (-19.35, 0, 4.05) of the Lake and its reachability on foot was not probed or tested | flood fill from `sf_east_stair` and `sf_west_stair` to the stone on foot | a432bb9 - C32 |

## Own examples

- E1: `sea_current` with only `sf_current_2` set, and with `sf_current_1 = false`: both active (blocker `full`); B3F with only `sf_current_2`: stair down unreachable. Holds.
- E2/E3/E5/E6/E7: reach probes in the real scenes (B3F both flags: stair-down door reachable; B2F closed: stair up door reachable, stair down door not; B2F open: the four push spots and the stair-down door reachable; B4F: platform points reachable from the landing; Lake: stair-down door false on foot, true by water). All as the spec wants.
- E4: puzzle A and B do not see each other's boulders (F12).

## Method notes

Mutations ran on the working tree with the files restored afterwards (`git status` clean); the throwaway probe harness `tools/checks/zz_probe.*` was deleted; the two Godot processes it left were stopped. The Read tool returned tasks.md whole, so the `## Handoff` was displayed; the judgements above come from the code and the mutations, not from it.
