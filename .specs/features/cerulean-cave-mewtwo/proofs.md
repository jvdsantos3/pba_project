# cerulean-cave-mewtwo proofs

**HEAD**: 02b6911
**Tree**: clean
**Shell**: C:/Program Files/Git\bin\bash.exe
**Result**: 18 pass, 0 fail

| Check | Proof | Result |
| --- | --- | --- |
| C1 | `run legend / LEG ok guard_blocks_without_champion` | pass |
| C2 | `run legend / LEG ok door_opens_with_champion` | pass |
| C3 | `run legend / LEG ok cave_stairs_connect` | pass |
| C4 | `run legend / LEG ok mewtwo_spawns_with_champion` | pass |
| C5 | `run legend / LEG ok mewtwo_gone_after_static_flag` | pass |
| C6 | `run legend / LEG ok mewtwo_capturable` | pass |
| C7 | `walk - start the Mewtwo fight, wound it, end it as fled: HP back to max and no static_cc_mewtwo flag` | pass (Walked) |
| C8 | `run legend / LEG ok cave_has_no_trainers` | pass |
| C9 | `run legend / LEG ok cave_exit_returns_to_cerulean` | pass |
| C10 | `run legend / LEG ok terrain_psychic_boosts_psychic` | pass |
| C11 | `run legend / LEG ok mewtwo_has_no_adds` | pass |
| C12 | `run legend / LEG ok cave_floors_have_encounters` | pass |
| C13 | `walk - start the fight, end it as caught: static_cc_mewtwo is set` | pass (Walked) |
| C14 | `run legend / LEG ok mewtwo_arena_clear_of_wild_zone` | pass |
| C15 | `run legend / LEG ok mewtwo_terrain_kind_is_supported` | pass |
| Build | `bash tools/checks/check_scripts.sh` | pass |
| Build | `bash tools/checks/check_boot.sh` | pass |
| Build | `bash tools/checks/check_import.sh` | pass |

## Output

`Run legend` - exit 0

```
LEG ok cave_has_no_trainers
LEG ok cave_floors_have_encounters
LEG ok mewtwo_hidden_without_champion
LEG ok mewtwo_spawns_with_champion
LEG ok mewtwo_arena_clear_of_wild_zone
LEG ok mewtwo_terrain_kind_is_supported
LEG ok mewtwo_has_no_adds
LEG ok mewtwo_capturable
LEG ok mewtwo_gone_after_static_flag
LEG ok guard_blocks_without_champion
LEG ok door_opens_with_champion
LEG ok cave_exit_returns_to_cerulean
LEG ok jump_points_valid
LEG done failed=0
PASS legendary: 32 cases
```
