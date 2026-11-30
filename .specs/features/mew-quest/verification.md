# Mew quest verification

**Verdict**: FAIL
**Proofs**: round 2 after the fixes in 678e004; round 1 `proofs.md` at 33e544c9
**Verifier**: independent sub-agent (author != verifier)

## Checks

| Check | Test | Holds |
| --- | --- | --- |
| C1 | `legendary_harness.gd` `clue1_hidden_without_quest` | yes - loads the Cerulean zone with no flags and asserts `NPC_MewClue1` is gone; it never loads it with `league_champion` set and no quest, so the NPC's own `requires_flag` is what is held, which is the intended gate |
| C2 | `legendary_harness.gd` `mew_start_needs_champion` | yes - fails if the event sets `mew_quest_started` without the champion flag |
| C3 | `legendary_harness.gd` `mew_clue_reports_once` | yes after fix: `mew_clue(2)` returns true the first time and false the second |
| C4 | `legendary_harness.gd` `mew_present_at_night_with_clues`, `mew_night_boundary` | yes after fix: boundaries 18:59, 19:00, 05:59, 06:00 (C20); the glow is a sprite modulate the harness does not assert, seen in the walk screenshot |
| C5 | `legendary_harness.gd` `mew_first_approach_flees` | yes - far point 40 m away leaves it in `decoy`, then 1.5 m flees; asserts spot 1, `mew_fled_once` and the landing position. The `APPROACH` radius of 4.0 is not probed at its edge |
| C6 | `legendary_harness.gd` `mew_second_approach_fights` | yes - asserts uid, species, level, `battle` and `touch`. It does not cover the approach while Mew is still mid-leap (`_moving`) |
| C7 | `legendary_harness.gd` `mew_gone_after_static_flag`, `mew_caught_clears_hunt` | yes after fix: the hunt also clears itself on caught or won (C21) |
| C8 | `legendary_harness.gd` `mew_capturable`, `mew_capture_goes_to_party_or_box` | yes after fix: Master Ball catches, and the capture placement (party, full party to the box, Pokedex mark) is tested through `Progression.add_caught_mon` (C22). The ball-throw animation itself is not run |
| C9 | walk `mew_walk_same_mew_healed_after_fled` | yes after fix: reads the same wounded Mew (kept by reference) after the fled end; new spot is also asserted by C17 |
| C10 | `legendary_harness.gd` `professor_hidden_without_champion` | yes - neither lab NPC is placed with no flags |
| C11 | `legendary_harness.gd` `professor_starts_quest`, `professor_reminds_after_start` | partly: the harness fires the NPC's `story_event` through `Story.trigger` and does not run the NPC conversation (npc.gd firing story_event is engine code shared with the other story NPCs); the reminder case is now named by C19 |
| C12 | `legendary_harness.gd` `mew_absent_by_day` | yes at 12:00. Boundary hours 18:59 and 06:00 not covered (they hold at HEAD, see own examples) |
| C13 | `legendary_harness.gd` `mew_absent_with_two_clues`, `mew_absent_when_a_clue_is_false` | yes after fix: clue flag false as well as unset (C29) |
| C14 | `legendary_harness.gd` `clue3_gives_clue` (and clue1, clue2) | partly: same limit as C11, the NPC conversation is not driven |
| C15 | `legendary_harness.gd` `woods_has_mew_hunt` | yes - script path, at least 3 spots, all inside the zone rectangle (-82..-22, -19.5..20.5) |
| C16 | walk `mew_walk_caught_ends_the_hunt` | yes after fix: asserts the hunt is `none`, fighter and decoy gone, with no refresh call in between |
| C17 | `legendary_harness.gd` `mew_fled_and_lost_move_to_new_spot` | yes after fix: fled and lost, and the old Mew is freed (C28) |
| C18 | `legendary_harness.gd` `mew_start_needs_champion_flag_false` | yes - sets `league_champion` false and asserts no start |
| C19 | `legendary_harness.gd` `professor_reminds_after_start` | yes (added in round 2, judged by the author) |
| C20 | `legendary_harness.gd` `mew_night_boundary` (four times of day) | yes (added in round 2, judged by the author) |
| C21 | `legendary_harness.gd` `mew_caught_clears_hunt` (caught and won; a mutation that stops freeing the Mew fails it, checked) | yes (added in round 2, judged by the author) |
| C22 | `legendary_harness.gd` `mew_capture_goes_to_party_or_box` | yes (added in round 2, judged by the author) |
| C23 | `legendary_harness.gd` `mew_absent_when_dex_caught` | yes (added in round 2, judged by the author) |
| C24 | `legendary_harness.gd` `mew_needs_quest_started` | yes (added in round 2, judged by the author) |
| C25 | `legendary_harness.gd` `mew_after_first_flee_waits_fightable` | yes (added in round 2, judged by the author) |
| C26 | `legendary_harness.gd` `mew_dawn_clears_hunt` | yes (added in round 2, judged by the author) |
| C27 | `legendary_harness.gd` `mew_half_done_quest_survives_save` (to_dict, JSON, from_dict) | yes (added in round 2, judged by the author) |
| C28 | `legendary_harness.gd` `mew_fled_leaves_no_second_mew` (mutation checked) | yes (added in round 2, judged by the author) |
| C29 | `legendary_harness.gd` `mew_absent_when_a_clue_is_false` | yes (added in round 2, judged by the author) |

## Findings

| Finding | Evidence | Fix | Closed |
| --- | --- | --- | --- |
| The spec edge case "the Pokédex says Mew is caught, then the encounter does not respawn" has no code and no check | `scripts/world/mew_hunt.gd` `active()` reads only `static_pw_mew` and the three clue flags; nothing consults the Pokédex (grep for dex/caught in the file is empty). A Mew obtained any other way, with `static_pw_mew` unset, still spawns every night | add a Pokédex-caught condition to `active()` and a harness case with the dex marked and the flag unset | 678e004 - `active()` checks the Pokedex; C23 |
| The spec edge case "a save loaded with the quest half done keeps the clues" has no check | no harness case writes a save with `mew_quest_started` and one or two clues, reloads it and reads the flags; the clue flags live in `Game.flags` so it may hold, but nothing proves it | add a case that saves and loads (the harness already points `SaveGame.path` at a user file) with the quest half done and asserts the clue flags and `mew_quest_started` | 678e004 - C27 (save round trip of the flags) |
| AC 8 "add it to the party or PC and mark it caught", and the full-party edge case, are not tested | C8's test checks catch rate and a Master Ball roll only; C16's walk ends the fight with `Battle.end_battle("caught")` without a throw | add a case that completes a capture with a full party and a free party and asserts the party/PC count and the Pokédex mark | 678e004 - `Progression.add_caught_mon` extracted; C22 covers free and full party and the Pokedex mark. The throw animation is not run |
| C16's walk does not exercise the hunt's capture handling | `legendary_walk_harness.gd:170-174` - the flag `static_pw_mew` is set by `Battle.end_battle`, and `stage == "none"` follows from `refresh()` seeing the flag, which would also be true with `_on_battle_ended` removed | assert the fighter node is freed and the decoy is gone, and drive a real catch | 678e004 - the hunt clears on caught/won; C16 asserts it without refresh; C21 |
| C9's "full HP" proof is trivially true | `legendary_walk_harness.gd:166-167` - `pet2` comes from a new `StaticMon` built by `_start_fight`; the wounded `pet` is never read after `end_battle("fled")`. The HP restore is `Battle.end_battle` `heal_full`, a path the walk does not check | read `pet.mon.hp` after the fled end (before the hunt frees it), or assert on the HP of the same pet | 678e004 - the walk reads the same Mew after the fled end; C9 |
| C3 does not prove "once" | `legendary_harness.gd:401` asserts the flag values; the second trigger is a silent early return in `story.gd:386`, so a double write passes | count `Game._msg` calls or assert the clue counter stays at 1 after two triggers | 678e004 - `mew_clue` returns whether a clue was new; C3 |
| C4 and C12 cover only 22:00 and 12:00; the night boundary 19:00/06:00 has no case | the cases use hours 12 and 22 only. Own examples at HEAD: 18:59 none, 19:00 decoy, 05:59 decoy, 06:00 none, so the code holds | add 18:59, 19:00, 05:59, 06:00 cases | 678e004 - C20 night boundary |
| C11 and the clue cases bypass the NPC | `legendary_harness.gd:423` and `:448` call `Story.trigger(n.story_event, n)`, so `npc.gd` firing `story_event` after a conversation is never run; in addition `professor_reminds_after_start` is not named by any check | drive the NPC's real interaction, or add its case to C11's proof | not closed by a test: the NPC conversation is not driven headless; `professor_reminds_after_start` named in C19. Disclosed to the user, engine code shared with other NPCs |
| Not covered: the fight ended by `lost` and a dawn that breaks during a fight | no case calls `_on_battle_ended("lost")` or moves the clock during stage `fight`. Own examples at HEAD: `lost` and `fled` alternated 40 times never repeated the same spot; dawn during a fight with result `fled` first spawns a decoy then `refresh()` clears it, so it holds | add cases for `lost` and for the dawn-during-fight path | 678e004 - C17 covers lost, C26 dawn during a fight |
| Behaviour not named by the spec: the clue flags alone start the hunt | own example at HEAD: with only `mew_clue_1..3` set (no `league_champion`, no `mew_quest_started`) at 22:00, `stage == "decoy"`. A save or debug flag set could spawn Mew without the quest; also on each new night after a first flee the decoy returns to spot 0 and flees again although `mew_fled_once` is true | decide the intended rule; if the quest is required, add `mew_quest_started` to `active()` and a case | 678e004 - the hunt needs `mew_quest_started` (C24) and later nights start at the second spot (C25) |
