# seafoam-b2f-visuals proofs

**HEAD**: 3136bc29
**Tree**: clean
**Shell**: C:/Program Files/Git\bin\bash.exe
**Result**: 16 pass, 0 fail

| Check | Proof | Result |
| --- | --- | --- |
| C1 | `run seafoam / SEA ok b2f_wall_ring_complete` | pass |
| C2 | `run seafoam / SEA ok b2f_divider_and_pillars_from_kit` | pass |
| C3 | `run seafoam / SEA ok b2f_no_flat_boxes` | pass |
| C4 | `run seafoam / SEA ok b2f_collisions_unchanged` | pass |
| C5 | `walk - run the look harness: five captures in the B2F, black pixels in a circle around the player, LOOK ok b2f` | pass (Walked) |
| C6 | `walk - read the cause in the T1 notes and see the cutout gone in the captures` | pass (Walked) |
| C7 | `run seafoam / SEA ok proton_scatter_installed` | pass |
| C8 | `run seafoam / SEA ok b2f_scatter_count` | pass |
| C9 | `run seafoam / SEA ok b2f_scatter_outside_puzzle_cells` | pass |
| C10 | `run seafoam / SEA ok b2f_works_without_decor` | pass |
| C11 | `run seafoam / SEA ok b2f_atmosphere_nodes` | pass |
| C12 | `run seafoam / SEA ok b2f_frame_budget` | pass |
| C13 | `run seafoam / SEA ok b2f_gate_blocks_until_switch` | pass |
| Build | `bash tools/checks/check_scripts.sh` | pass |
| Build | `bash tools/checks/check_boot.sh` | pass |
| Build | `bash tools/checks/check_import.sh` | pass |

## Output

`Run seafoam` - exit 0

```
SEA ok b2f_floor_has_no_band
SEA ok proton_scatter_installed
SEA ok b2f_wall_ring_complete
SEA ok b2f_ring_not_walkable
SEA ok b2f_divider_and_pillars_from_kit
SEA ok b2f_no_flat_boxes
SEA ok b2f_collisions_unchanged
SEA ok b2f_scatter_count
SEA ok b2f_scatter_outside_puzzle_cells
SEA ok b2f_decor_skips_without_addon
SEA ok b2f_works_without_decor
SEA ok b2f_atmosphere_nodes
SEA ok b2f_frame_budget
SEA done failed=0
PASS seafoam: 39 cases
```
