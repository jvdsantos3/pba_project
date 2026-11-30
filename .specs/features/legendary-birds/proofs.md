# legendary-birds proofs

**HEAD**: 564e1a1
**Tree**: clean
**Shell**: C:/Program Files/Git\bin\bash.exe
**Result**: 16 pass, 0 fail

| Check | Proof | Result |
| --- | --- | --- |
| C1 | `run legend / LEG ok zapdos_hidden_without_flag` | pass |
| C2 | `run legend / LEG ok articuno_hidden_without_flag` | pass |
| C3 | `run legend / LEG ok articuno_spawns_with_flag` | pass |
| C4 | `run legend / LEG ok articuno_gone_after_static_flag` | pass |
| C5 | `run legend / LEG ok articuno_capturable` | pass |
| C6 | `walk - start the Articuno fight, wound it, end it as fled: HP back to max and no static_sf_articuno flag` | pass (Walked) |
| C7 | `run legend / LEG ok moltres_hidden_without_flag` | pass |
| C8 | `run legend / LEG ok moltres_spawns_with_flag` | pass |
| C9 | `run legend / LEG ok moltres_gone_after_static_flag` | pass |
| C10 | `run legend / LEG ok moltres_capturable` | pass |
| C11 | `walk - start the Moltres fight, wound it, end it as fled: HP back to max and no static_vc_moltres flag` | pass (Walked) |
| C12 | `run legend / LEG ok old_save_flags_enough` | pass |
| C13 | `walk - start the fight, end it as caught: static_sf_articuno / static_vc_moltres is set` | pass (Walked) |
| Build | `bash tools/checks/check_scripts.sh` | pass |
| Build | `bash tools/checks/check_boot.sh` | pass |
| Build | `bash tools/checks/check_import.sh` | pass |

## Output

`Run legend` - exit 0

```
LEG ok zapdos_spawns_with_flag
LEG ok articuno_hidden_without_flag
LEG ok articuno_spawns_with_flag
LEG ok articuno_capturable
LEG ok articuno_hidden_when_flag_false
LEG ok articuno_gone_after_static_flag
LEG ok moltres_hidden_without_flag
LEG ok moltres_spawns_with_flag
LEG ok moltres_capturable
LEG ok moltres_arena_clear_of_magmar
LEG ok moltres_hidden_when_flag_false
LEG ok moltres_gone_after_static_flag
LEG ok old_save_flags_enough
LEG done failed=0
PASS legendary: 14 cases
```
