# mew-quest proofs

**HEAD**: 33e544c9
**Tree**: clean
**Shell**: C:/Program Files/Git\bin\bash.exe
**Result**: 21 pass, 0 fail

| Check | Proof | Result |
| --- | --- | --- |
| C1 | `run legend / LEG ok clue1_hidden_without_quest` | pass |
| C2 | `run legend / LEG ok mew_start_needs_champion` | pass |
| C3 | `run legend / LEG ok mew_clue_idempotent` | pass |
| C4 | `run legend / LEG ok mew_present_at_night_with_clues` | pass |
| C5 | `run legend / LEG ok mew_first_approach_flees` | pass |
| C6 | `run legend / LEG ok mew_second_approach_fights` | pass |
| C7 | `run legend / LEG ok mew_gone_after_static_flag` | pass |
| C8 | `run legend / LEG ok mew_capturable` | pass |
| C9 | `walk - in the real woods at night with three clues: fight Mew, wound it, end the fight as fled; Mew waits at a` | pass (Walked) |
| C10 | `run legend / LEG ok professor_hidden_without_champion` | pass |
| C11 | `run legend / LEG ok professor_starts_quest` | pass |
| C12 | `run legend / LEG ok mew_absent_by_day` | pass |
| C13 | `run legend / LEG ok mew_absent_with_two_clues` | pass |
| C14 | `run legend / LEG ok clue3_gives_clue` | pass |
| C15 | `run legend / LEG ok woods_has_mew_hunt` | pass |
| C16 | `walk - end the real fight as caught: static_pw_mew is set and the hunt clears` | pass (Walked) |
| C17 | `run legend / LEG ok mew_flees_again_after_fled` | pass |
| C18 | `run legend / LEG ok mew_start_needs_champion_flag_false` | pass |
| Build | `bash tools/checks/check_scripts.sh` | pass |
| Build | `bash tools/checks/check_boot.sh` | pass |
| Build | `bash tools/checks/check_import.sh` | pass |

## Output

`Run legend` - exit 0

```
LEG ok clue2_hidden_without_quest
LEG ok clue2_gives_clue
LEG ok clue3_hidden_without_quest
LEG ok clue3_gives_clue
LEG ok mew_absent_by_day
LEG ok mew_absent_with_two_clues
LEG ok mew_present_at_night_with_clues
LEG ok mew_first_approach_flees
LEG ok mew_second_approach_fights
LEG ok mew_capturable
LEG ok mew_flees_again_after_fled
LEG ok mew_gone_after_static_flag
LEG ok woods_has_mew_hunt
LEG done failed=0
PASS legendary: 56 cases
```
