# legendary-docs proofs

**HEAD**: 05c4e245
**Tree**: clean
**Shell**: C:/Program Files/Git\bin\bash.exe
**Result**: 5 pass, 0 fail

| Check | Proof | Result |
| --- | --- | --- |
| C1 | `run legend / LEG ok doc_lists_legendaries` | pass |
| C2 | `run legend / LEG ok doc_missing_count_matches_tables` | pass |
| Build | `bash tools/checks/check_scripts.sh` | pass |
| Build | `bash tools/checks/check_boot.sh` | pass |
| Build | `bash tools/checks/check_import.sh` | pass |

## Output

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
