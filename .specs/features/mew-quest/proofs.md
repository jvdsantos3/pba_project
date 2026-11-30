# mew-quest proofs

**HEAD**: d9c4869d
**Tree**: clean
**Shell**: C:/Program Files/Git\bin\bash.exe
**Result**: 32 pass, 0 fail

| Check | Proof | Result |
| --- | --- | --- |
| C1 | `run legend / LEG ok clue1_hidden_without_quest` | pass |
| C2 | `run legend / LEG ok mew_start_needs_champion` | pass |
| C3 | `run legend / LEG ok mew_clue_reports_once` | pass |
| C4 | `run legend / LEG ok mew_present_at_night_with_clues` | pass |
| C5 | `run legend / LEG ok mew_first_approach_flees` | pass |
| C6 | `run legend / LEG ok mew_second_approach_fights` | pass |
| C7 | `run legend / LEG ok mew_gone_after_static_flag` | pass |
| C8 | `run legend / LEG ok mew_capturable` | pass |
| C9 | `walk - in the real woods at night with three clues: fight Mew, wound it to 3 HP, end the fight as fled; that s` | pass (Walked) |
| C10 | `run legend / LEG ok professor_hidden_without_champion` | pass |
| C11 | `run legend / LEG ok professor_starts_quest` | pass |
| C12 | `run legend / LEG ok mew_absent_by_day` | pass |
| C13 | `run legend / LEG ok mew_absent_with_two_clues` | pass |
| C14 | `run legend / LEG ok clue3_gives_clue` | pass |
| C15 | `run legend / LEG ok woods_has_mew_hunt` | pass |
| C16 | `walk - end the real fight as caught: static_pw_mew is set, the hunt is none, fighter and decoy are gone` | pass (Walked) |
| C17 | `run legend / LEG ok mew_fled_and_lost_move_to_new_spot` | pass |
| C18 | `run legend / LEG ok mew_start_needs_champion_flag_false` | pass |
| C19 | `run legend / LEG ok professor_reminds_after_start` | pass |
| C20 | `run legend / LEG ok mew_night_boundary` | pass |
| C21 | `run legend / LEG ok mew_caught_clears_hunt` | pass |
| C22 | `run legend / LEG ok mew_capture_goes_to_party_or_box` | pass |
| C23 | `run legend / LEG ok mew_absent_when_dex_caught` | pass |
| C24 | `run legend / LEG ok mew_needs_quest_started` | pass |
| C25 | `run legend / LEG ok mew_after_first_flee_waits_fightable` | pass |
| C26 | `run legend / LEG ok mew_dawn_clears_hunt` | pass |
| C27 | `run legend / LEG ok mew_half_done_quest_survives_save` | pass |
| C28 | `run legend / LEG ok mew_fled_leaves_no_second_mew` | pass |
| C29 | `run legend / LEG ok mew_absent_when_a_clue_is_false` | pass |
| Build | `bash tools/checks/check_scripts.sh` | pass |
| Build | `bash tools/checks/check_boot.sh` | pass |
| Build | `bash tools/checks/check_import.sh` | pass |

## Output

`Run legend` - exit 0

```
LEG ok mew_gone_after_static_flag
LEG ok woods_has_mew_hunt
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
LEG done failed=0
PASS legendary: 68 cases
```
