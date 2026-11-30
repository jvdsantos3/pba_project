# seafoam-floors proofs

**HEAD**: 0425acee
**Tree**: clean
**Shell**: C:/Program Files/Git\bin\bash.exe
**Result**: 38 pass, 0 fail

| Check | Proof | Result |
| --- | --- | --- |
| C1 | `run seafoam / SEA ok seafoam_manifest_floors` | pass |
| C2 | `run seafoam / SEA ok seafoam_new_floors_load` | pass |
| C3 | `run seafoam / SEA ok seafoam_stairs_connect` | pass |
| C4 | `run seafoam / SEA ok seafoam_old_spawns_kept` | pass |
| C5 | `run seafoam / SEA ok b1f_south_stair_needs_water` | pass |
| C6 | `run seafoam / SEA ok seafoam_floors_have_wild_zones` | pass |
| C7 | `run legend / LEG ok articuno_hidden_without_flag` | pass |
| C8 | `run legend / LEG ok articuno_spawns_with_flag` | pass |
| C9 | `run seafoam / SEA ok articuno_not_in_lake` | pass |
| C10 | `run legend / LEG ok articuno_gone_after_static_flag` | pass |
| C11 | `walk - on the B4F start the Articuno fight, wound it, end it as fled: HP back to max and no static_sf_articuno` | pass (Walked) |
| C12 | `run seafoam / SEA ok b4f_arena_large_and_inside` | pass |
| C13 | `run seafoam / SEA ok b2f_puzzle_shape` | pass |
| C14 | `run seafoam / SEA ok b2f_gate_blocks_until_switch` | pass |
| C15 | `run seafoam / SEA ok b2f_boulders_solvable` | pass |
| C16 | `walk - on the B2F push boulder A onto the switch with push(): the gate opens; reload the room with the switch ` | pass (Walked) |
| C17 | `walk - on the B2F push boulders B and C into their holes with push(): sf_current_1 and sf_current_2 are set, o` | pass (Walked) |
| C18 | `run seafoam / SEA ok current_follows_flags` | pass |
| C19 | `run seafoam / SEA ok current_blocker_and_bridge` | pass |
| C20 | `run seafoam / SEA ok b3f_river_blocked_then_bridge` | pass |
| C21 | `run seafoam / SEA ok current_warns_once_in_a_while` | pass |
| C22 | `run seafoam / SEA ok b4f_current_water_follows_flags` | pass |
| C23 | `run seafoam / SEA ok puzzle_flags_survive_save` | pass |
| C24 | `run seafoam / SEA ok b4f_hidden_ultra_ball` | pass |
| C25 | `run seafoam / SEA ok stair_up_keeps_flags` | pass |
| C26 | `walk - push the boulders in the B2F, see the B3F bridge and the Articuno on the B4F platform` | pass (Walked) |
| C27 | `run seafoam / SEA ok b1f_south_stair_needs_water` | pass |
| C28 | `run seafoam / SEA ok b2f_start_area_reachable` | pass |
| C29 | `run seafoam / SEA ok b2f_routes_do_not_cross` | pass |
| C30 | `run seafoam / SEA ok b2f_filled_holes_stay_gone` | pass |
| C31 | `run seafoam / SEA ok current_warning_area_triggers` | pass |
| C32 | `run seafoam / SEA ok lake_water_stone_reachable_on_foot` | pass |
| C33 | `run seafoam / SEA ok b4f_arena_large_and_inside` | pass |
| C34 | `walk - on the B4F start the Articuno fight, wound it, end it as lost: HP back to max and no static_sf_articuno` | pass (Walked) |
| C35 | `walk - trigger the B2F stair door, then the B3F stair door: the player arrives within 3 m of sf_b3f_up, then o` | pass (Walked) |
| Build | `bash tools/checks/check_scripts.sh` | pass |
| Build | `bash tools/checks/check_boot.sh` | pass |
| Build | `bash tools/checks/check_import.sh` | pass |

## Output

`Run seafoam` - exit 0

```
SEA ok b2f_gate_blocks_until_switch
SEA ok current_follows_flags
SEA ok current_blocker_and_bridge
SEA ok current_warning_area_triggers
SEA ok current_warns_once_in_a_while
SEA ok b3f_river_blocked_then_bridge
SEA ok b3f_current_water_follows_flags
SEA ok b4f_hidden_ultra_ball
SEA ok b4f_current_water_follows_flags
SEA ok lake_has_water_stone
SEA ok lake_water_stone_reachable_on_foot
SEA ok puzzle_flags_survive_save
SEA ok stair_up_keeps_flags
SEA done failed=0
PASS seafoam: 26 cases
```

`Run legend` - exit 0

```
LEG ok mew_night_boundary
LEG ok mew_absent_when_a_clue_is_false
LEG ok mew_needs_quest_started
LEG ok mew_absent_when_dex_caught
LEG ok mew_after_first_flee_waits_fightable
LEG ok mew_fled_and_lost_move_to_new_spot
LEG ok mew_fled_leaves_no_second_mew
LEG ok mew_caught_clears_hunt
LEG ok mew_dawn_clears_hunt
LEG ok mew_half_done_quest_survives_save
LEG ok mew_capture_goes_to_party_or_box
LEG ok doc_lists_legendaries
LEG ok doc_missing_count_matches_tables
LEG done failed=0
PASS legendary: 70 cases
```
