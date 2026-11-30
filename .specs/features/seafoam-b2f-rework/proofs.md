# seafoam-b2f-rework proofs

**HEAD**: 0e5c925c
**Tree**: clean
**Shell**: C:/Program Files/Git\bin\bash.exe
**Result**: 18 pass, 0 fail

| Check | Proof | Result |
| --- | --- | --- |
| C1 | `run seafoam / SEA ok b2f_size_and_ring` | pass |
| C2 | `run seafoam / SEA ok b2f_manifest_rect_no_overlap` | pass |
| C3 | `run seafoam / SEA ok b2f_stairs_sides` | pass |
| C4 | `run seafoam / SEA ok b2f_three_gates` | pass |
| C5 | `run seafoam / SEA ok b2f_gate_1_blocks_until_switch` | pass |
| C6 | `run seafoam / SEA ok b2f_push_count` | pass |
| C7 | `run seafoam / SEA ok b2f_chamber_3_solvable` | pass |
| C8 | `run seafoam / SEA ok b2f_down_stair_closed_until_all` | pass |
| C9 | `run seafoam / SEA ok b2f_reentry_resets_boulders` | pass |
| C10 | `walk - read the cause in the T1 notes and see the crystals standing on the floor in the captures` | pass (Walked) |
| C11 | `run seafoam / SEA ok b2f_decor_grounded` | pass |
| C12 | `run seafoam / SEA ok b2f_wall_variety` | pass |
| C13 | `run seafoam / SEA ok b2f_decor_80_outside_puzzle` | pass |
| C14 | `run seafoam / SEA ok b2f_lights_and_budget` | pass |
| C15 | `run seafoam / SEA ok b2f_decor_skips_without_addon` | pass |
| Build | `bash tools/checks/check_scripts.sh` | pass |
| Build | `bash tools/checks/check_boot.sh` | pass |
| Build | `bash tools/checks/check_import.sh` | pass |

## Output

`Run seafoam` - exit 0

```
SEA ok b2f_three_gates
SEA ok b2f_push_count
SEA ok b2f_down_stair_closed_until_all
SEA ok b2f_last_gate_still_closes_the_way
SEA ok b2f_reentry_resets_boulders
SEA ok b2f_wall_variety
SEA ok b2f_scatter_count
SEA ok b2f_decor_grounded
SEA ok b2f_decor_80_outside_puzzle
SEA ok b2f_decor_skips_without_addon
SEA ok b2f_works_without_decor
SEA ok b2f_atmosphere_nodes
SEA ok b2f_lights_and_budget
SEA done failed=0
PASS seafoam: 46 cases
```
