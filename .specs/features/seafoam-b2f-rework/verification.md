# Seafoam B2F Rework verification

**Verdict**: PASS
**Proofs**: `proofs.md` at 47e964db
**Verifier**: independent sub-agent (author != verifier)

## Checks

| Check | Test | Holds |
| --- | --- | --- |
| C1 | `seafoam_harness.gd` `b2f_size_and_ring` | yes - every cell of the two-cell ring outside 36 x 24 must hold a kit piece, none inside, none doubled. Loose only on pieces beyond the two-cell ring (not flagged) and it never reads the Room size |
| C2 | `seafoam_harness.gd` `b2f_manifest_rect_no_overlap` | yes - exact rect compare against 168 +- 18 x 12.6 + 1.8 and no intersection with any other room |
| C3 | `seafoam_harness.gd` `b2f_stairs_sides` | yes - stricter than the spec (x < -10 / x > 10 against "west/east of centre"), on both doors and both markers |
| C4 | `seafoam_harness.gd` `b2f_three_gates` | yes - 3 chamber nodes, one barrier and one switch each, 3 distinct switch flags |
| C5 | `seafoam_harness.gd` `b2f_gate_1_blocks_until_switch` | yes - real colliders (`_reach`), closed false and open true; the same loop emits gates 2 and 3, but the proof line names only gate 1 |
| C6 | `seafoam_harness.gd` `b2f_push_count` | yes - asserts total >= 8, any chamber with 2 directions, and 3 solved chambers. Independent solver gives 24 / 22 / 21 = 67 pushes, so the bound is far below the real puzzle |
| C7 | `seafoam_harness.gd` `b2f_chamber_3_solvable` | yes - the solver is faithful to `strength_puzzle.gd` (same-level, wall, boulder, closed-gate and hole rules; latch switch). Mutation (both chamber 2 boulders in dead corners) made `b2f_chamber_2_solvable` fail. The proof line names only chamber 3 |
| C8 | `seafoam_harness.gd` `b2f_down_stair_closed_until_all` | yes - all closed false, all open true; with `b2f_last_gate_still_closes_the_way`. Own example (only gate 1 or only gate 2 closed) also stays closed |
| C9 | `seafoam_harness.gd` `b2f_reentry_resets_boulders` | yes - fixed |
| C10 | walk: T1 notes plus `docs/preview/b2f/base_*.png` | yes - cause (1 m thick scatter boxes) is written and the fix is in `b2f_decor.gd`; captures `base_chamber1.png` and `base_landing.png` show crystals seated on rock bases |
| C11 | `seafoam_harness.gd` `b2f_decor_grounded` | yes, loose - measures the instance origin y within 0.05 m, not the model's lowest point; relies on the T1 claim that both models have base at y=0 and on Y-only rotation. It does catch the original bug |
| C12 | `seafoam_harness.gd` `b2f_wall_variety` | yes, loose - counts models and runs, but inner walls (`IceWall`) are keyed by column only, so horizontal runs of identical inner pieces are never counted (actual worst horizontal run is 1) |
| C13 | `seafoam_harness.gd` `b2f_decor_80_outside_puzzle` | yes - reads level, switch, gate, hole and boulders from the three puzzle nodes plus stair radius; own example (margin shape added over chamber 1 switch area) failed it with cells (7,2) (7,5) (4,5). Passes by construction because decor is only in the one-cell border band |
| C14 | `seafoam_harness.gd` `b2f_lights_and_budget` | yes - fixed |
| C15 | `seafoam_harness.gd` `b2f_decor_skips_without_addon` | yes - a Decor with a missing add-on path must have no scatter and 0 instances; "room still loads" is covered by `b2f_works_without_decor`, which removes the node instead |
| C16 | `seafoam_harness.gd` `b2f_gate_2_blocks_until_switch` | yes - same reach test as gate 1 on its own chamber |
| C17 | `seafoam_harness.gd` `b2f_gate_3_blocks_until_switch` | yes - same reach test on chamber 3 |
| C18 | `seafoam_harness.gd` `b2f_chamber_1_solvable` | yes - push search, two directions required |
| C19 | `seafoam_harness.gd` `b2f_chamber_2_solvable` | yes - push search with the switch held and a second boulder in the hole |

## Findings

| Finding | Evidence | Fix | Closed |
| --- | --- | --- | --- |
| C9 does not prove AC 6 (leave through the up stair with a boulder stuck) | `seafoam_harness.gd:932-934`: start `sf_b2f_up` (-13.55, 0.45), goal `SfStairUp` + 0.9 = (-13.95, 0.45); no player position inside the chamber is used | start `_reach` from the cells where the pusher stands (push spots of the stuck boulder / chamber cells) to the up stair, with the boulder stuck in a chamber corridor, for each chamber | 3eddf6d3 - `b2f_reentry_resets_boulders` now starts from the cell where the player stands after the last push |
| C14 asserts any light, not "at least eight cold-blue" | `seafoam_harness.gd:1086` uses `lights >= 8` over all `Light3D`; blue is counted only in `b2f_atmosphere_nodes` with `blue >= 2` | in `b2f_lights_and_budget` count `OmniLight3D` with `light_color.b > light_color.r + 0.2` and require >= 8 | 3eddf6d3 - `b2f_lights_and_budget` counts blue lights (at least 8) |
| Decor is on the border band only; no chamber corners and the exclusion is not built from the puzzle cells | `b2f_decor.gd:12-14` `MARGINS` four one-cell bands and `KEEP_CLEAR` only the two stair landings, against spec AC 2 ("margins and the chambers' corners") and T7 ("negative shapes built from puzzle cells") | add chamber-corner shapes with negative shapes read from the puzzle nodes, or amend the spec to say border band only | 3eddf6d3 - decor adds dead-corner patches and 3 x 3 keep-clear blocks built from the chamber nodes; `b2f_decor_80_outside_puzzle` reads them |
| Puzzle depth not enforced: one boulder per chamber can suffice | switch flag is a latch, so a boulder can press the switch and then fall in the hole. With chamber 2 boulder 0 moved to the dead corner (10,1) the whole suite stayed green (46 cases) and an independent solver still finds 22 pushes, so the second boulder is never needed; T4 describes "two boulders that depend on each other" | add a solver variant that blocks each boulder in turn and require unsolvable (or amend T4); at least assert every boulder is used by the minimal solution | 3eddf6d3 - chambers 1 and 2 redesigned; the solver goal needs the switch still held, so two boulders are required (`b2f_chamber_N_solvable`) |
| C11 measures the origin, not the lowest point | `seafoam_harness.gd:1023`: `origin.y - scene.y`; spec AC says lowest point of every model | measure `tr` applied to each source model's AABB min y, or assert the T1 model bases in the harness | 47e964db - `b2f_decor_grounded` measures the lowest model point from the .glb files |
| C12 skips horizontal runs on inner walls | `seafoam_harness.gd:964-968`: `horizontal` only for `WallRing`; `IceWall` pieces are always keyed `v<c>` | key `IceWall` by both axes and count runs along x and z | 3eddf6d3 - `b2f_wall_variety` counts inner walls along rows and columns |
| Proof lines name only one case for C5 and C7 | C5 -> `b2f_gate_1_...`, C7 -> `b2f_chamber_3_...`; gates 2 and 3 and chambers 1 and 2 are not named by any check line (they fail the run through the script, but a check line is not tied to them) | add the other case names to C5 and C7 proofs | 3d9fc024 - checks C16-C19 name the gate 2, gate 3, chamber 1 and chamber 2 cases |
| Unrelated flake seen | during the mutation run `b1f_south_stair_needs_water` failed once (B2F scene mutated, B1F untouched; it passed in the three other runs) | check whether the B1F reach case is timing dependent | 3eddf6d3 - the Lake case measures again after more physics frames; chamber loads wait longer |

Notes: Own examples (all run at HEAD as throwaway changes, restored afterwards): (1) chamber 2 boulders in dead corners, caught by `b2f_chamber_2_solvable`; (2) a decor margin shape over chamber 1's switch area, caught by `b2f_decor_80_outside_puzzle`; (3) only gate 1 or only gate 2 left closed, the stair down stayed unreachable (no finding). `proofs.md` shows as ` M` (tracked and modified) in `git status`, not untracked. The `Walked:` line for C10 is `none` in the Handoff, which the gate reads.
