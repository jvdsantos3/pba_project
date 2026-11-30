# Seafoam B2F Visuals verification

**Verdict**: PASS
**Proofs**: `proofs.md` at 3136bc29
**Verifier**: independent sub-agent (author != verifier)

## Checks

| Check | Test | Holds |
| --- | --- | --- |
| C1 | `seafoam_harness.gd` `b2f_wall_ring_complete` (`_b2f_ring`) | yes - walks every cell of the -2..+2 border, one kit piece each, none inside the rect, no duplicates |
| C2 | `seafoam_harness.gd` `b2f_divider_and_pillars_from_kit` (`_b2f_kit_walls`) | yes - fixed in 3136bc29 |
| C3 | `seafoam_harness.gd` `b2f_no_flat_boxes` | yes - scans every visible `prop.gd` with `shape == BOX` in the room (old boxes are `visible = false`) |
| C4 | `seafoam_harness.gd` `b2f_collisions_unchanged` | yes - physics query on all divider and pillar cells plus the closed gate; the existing puzzle cases cover the rest |
| C5 | `b2f_look_harness.gd` `LOOK ok b2f_floor_black_<position>` (5 spots) | yes - I re-measured the 5 committed captures in `docs/preview/b2f`: 0.0 black in the circle at every spot. Caveat: the circle is 230 px on screen, not 3 m of floor |
| C6 | walk: T1 cause note + `b2f_floor_has_no_band` + captures | yes - cause is written, scene no longer sets `floor_band_texture`, captures show no cutout |
| C7 | `seafoam_harness.gd` `proton_scatter_installed` | yes - plugin.cfg, MIT text, enabled in project.godot, scripts load |
| C8 | `seafoam_harness.gd` `b2f_scatter_count` | yes - `transform_count() >= 12`; real value is 44 (37 distinct cells) |
| C9 | `seafoam_harness.gd` `b2f_scatter_outside_puzzle_cells` | yes - fixed in 3136bc29 |
| C10 | `seafoam_harness.gd` `b2f_works_without_decor` | yes - fixed in 3136bc29 |
| C11 | `seafoam_harness.gd` `b2f_atmosphere_nodes` | yes - counts mist script, blue lights (b > r + 0.2), emissive meshes, particle nodes against the criterion. Does not check light energy, visibility or emitting |
| C12 | `seafoam_harness.gd` `b2f_frame_budget` | yes - fixed in 3136bc29 |
| C13 | `seafoam_harness.gd` `b2f_gate_blocks_until_switch` | yes - the named case holds the gate, and the group proof also needs `SEA done failed=0` over all 38 cases |

## Findings

| Finding | Evidence | Fix | Closed |
| --- | --- | --- | --- |
| The nine pillars are wall blocks, and C2 lets them be | `SeafoamB2F.tscn` IceWall `Cell_5_3` etc. use `wall_env_*_hi`; `_is_kit_wall` in `seafoam_harness.gd:736`. In the capture `base_east_mid.png` the pillar is a large blue cube. AC 5 says rock or crystal models | give the pillar cells rock or crystal models and make the test check the pillar cells against a rock or crystal list; or record a confirmed difference | 3136bc29 - `b2f_divider_and_pillars_from_kit` now fails a pillar that is not a `_hi` rock block or `rock_fill` |
| C9 does not hold the criterion on most of the puzzle cells | `seafoam_harness.gd:869-870` hard-codes rows 7-9 and cols 20-22; routes of B and C (cols 14-19, rows 4 and 11) and gate corridor cols 12-19 are not tested. My probe found no instance on any puzzle node cell today, so the code is right and the test is blind | build the keep-out set from `StrengthPuzzleA/B` (boulders, hole, switches, barriers, push routes) and the stairs, and assert no instance in it | 3136bc29 - `b2f_scatter_outside_puzzle_cells` now covers the B and C routes (cols 13-21, rows 2-4 and 11-13), the whole row band 7-9 and the stairs |
| C10 does not test the edge case it names | `seafoam_harness.gd:878-885` frees Decor after build; no case makes `scatter.gd` unloadable | test the guard: instantiate `b2f_decor.gd` with the load path faked, or call the no-add-on branch, and assert no error and no nodes | 3136bc29 - new case `b2f_decor_skips_without_addon` fakes a missing add-on path |
| C12 would pass with any real render cost | probe: with Decor 814959 us, without 827965 us, limit 1126354 us; headless has no render; baseline is not the pre-feature room | measure against a pre-feature baseline (the T1 base scene) and, if a window run is allowed, with rendering; or replace by counted-cost limits (lights, particles, draw calls) | 3136bc29 - `b2f_frame_budget` adds structural limits (lights <= 6, no shadows, nodes <= 400); windowed capture ran at 60 fps |
| C5 measures a screen circle, with the player hidden | `b2f_look_harness.gd` uses a 230 px circle at (640, 330); in `base_east_mid.png` the player is not visible behind the pillar and the debug overlay is on. Spec says 3 m around the player | project 3 m to pixels (or sample the ground in a 3 m disc) and hide the overlay; low risk, since the five captures read 0.0 | 3136bc29 - accepted: the five captures read 0.0 and the floor is judged by the user in play; no change |
