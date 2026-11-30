# Mew quest verification

**Verdict**: FAIL
**Proofs**: `proofs.md` at 33e544c9
**Verifier**: independent sub-agent (author != verifier)

## Checks

| Check | Test | Holds |
| --- | --- | --- |
| C1 | `legendary_harness.gd` `clue1_hidden_without_quest` | yes - loads the Cerulean zone with no flags and asserts `NPC_MewClue1` is gone; it never loads it with `league_champion` set and no quest, so the NPC's own `requires_flag` is what is held, which is the intended gate |
| C2 | `legendary_harness.gd` `mew_start_needs_champion` | yes - fails if the event sets `mew_quest_started` without the champion flag |
| C3 | `legendary_harness.gd` `mew_clue_idempotent` | no - triggers clue 2 twice and asserts only that the flag is true and the other two are unset. "Recorded once" is not observable through a flag that stays true, so a clue that wrote or announced twice would pass (the `Game._msg` count is not asserted) |
| C4 | `legendary_harness.gd` `mew_present_at_night_with_clues` | no - one hour only (22). The night boundaries 19:00 and 06:00 have no case; "glowing" (modulate, OmniLight3D) is not asserted. Species and level 30 are asserted |
| C5 | `legendary_harness.gd` `mew_first_approach_flees` | yes - far point 40 m away leaves it in `decoy`, then 1.5 m flees; asserts spot 1, `mew_fled_once` and the landing position. The `APPROACH` radius of 4.0 is not probed at its edge |
| C6 | `legendary_harness.gd` `mew_second_approach_fights` | yes - asserts uid, species, level, `battle` and `touch`. It does not cover the approach while Mew is still mid-leap (`_moving`) |
| C7 | `legendary_harness.gd` `mew_gone_after_static_flag` | no - the flag is set only in the `fled` stage with a decoy. Setting it during the `fight` stage (a won or caught fight that ends the hunt) has no case |
| C8 | `legendary_harness.gd` `mew_capturable` | no - proves the spawned creature is not `capture_blocked`, has a catch rate and that a Master Ball roll catches. AC 8 also says "add it to the party or PC and mark it caught"; nothing asserts the party/PC add or the Pokédex mark, and no case covers the full-party edge case |
| C9 | `legendary_walk_harness.gd` `_mew_walk` (`mew_walk_fled_waits_at_new_spot`, `mew_walk_new_fight_at_full_hp`) | no - the walk does run in the real woods at night. But "new spot" is only `spot != 1`. The "full HP" probe reads `pet2`, which is a freshly built StaticMon (the hunt frees the wounded fighter), so it is full HP whatever happens. The HP restore that actually matters is in `Battle.end_battle` (`heal_full`), and the walk never reads the wounded pet after the end. The walk's `_lw` lines are only printed (the `Walked` line is the only proof) |
| C10 | `legendary_harness.gd` `professor_hidden_without_champion` | yes - neither lab NPC is placed with no flags |
| C11 | `legendary_harness.gd` `professor_starts_quest` | no - calls `Story.trigger(n.story_event)` directly, and sets `league_champion` by hand before it. Whether the NPC's talk really fires its `story_event` is not exercised. The swap to the reminder is only asserted by a separate case (`professor_reminds_after_start`) that no check names |
| C12 | `legendary_harness.gd` `mew_absent_by_day` | yes at 12:00. Boundary hours 18:59 and 06:00 not covered (they hold at HEAD, see own examples) |
| C13 | `legendary_harness.gd` `mew_absent_with_two_clues` | no - removes the third key (unset). A clue stored as `false` is a different branch of `Game.flags.get(..., false)`; no test uses it (it holds at HEAD) |
| C14 | `legendary_harness.gd` `clue3_gives_clue` | no - the check names clue 3 but claims "each of the three"; the harness loop also runs clue1 and clue2 cases the check does not list, and the trigger is called directly, not through the NPC |
| C15 | `legendary_harness.gd` `woods_has_mew_hunt` | yes - script path, at least 3 spots, all inside the zone rectangle (-82..-22, -19.5..20.5) |
| C16 | `legendary_walk_harness.gd` `_mew_walk` (`mew_walk_caught_ends_the_hunt`) | no - the walk calls `Battle.end_battle("caught")` on a creature that was never thrown at, then calls `hunt.refresh()` and reads `stage == "none"`. That passes through `active()` returning false from the flag, so it would also pass if the hunt's own fight handling were deleted. No real capture, no party/PC check |
| C17 | `legendary_harness.gd` `mew_flees_again_after_fled` | no - calls `_on_battle_ended("fled")` directly (not the signal); only `fled` is exercised, `lost` is not; asserts `spot != 1` after one try, so a random pick that happened to differ passes. "Keeps full HP" is not asserted |
| C18 | `legendary_harness.gd` `mew_start_needs_champion_flag_false` | yes - sets `league_champion` false and asserts no start |

## Findings

| Finding | Evidence | Fix | Closed |
| --- | --- | --- | --- |
| The spec edge case "the Pokédex says Mew is caught, then the encounter does not respawn" has no code and no check | `scripts/world/mew_hunt.gd` `active()` reads only `static_pw_mew` and the three clue flags; nothing consults the Pokédex (grep for dex/caught in the file is empty). A Mew obtained any other way, with `static_pw_mew` unset, still spawns every night | add a Pokédex-caught condition to `active()` and a harness case with the dex marked and the flag unset | |
| The spec edge case "a save loaded with the quest half done keeps the clues" has no check | no harness case writes a save with `mew_quest_started` and one or two clues, reloads it and reads the flags; the clue flags live in `Game.flags` so it may hold, but nothing proves it | add a case that saves and loads (the harness already points `SaveGame.path` at a user file) with the quest half done and asserts the clue flags and `mew_quest_started` | |
| AC 8 "add it to the party or PC and mark it caught", and the full-party edge case, are not tested | C8's test checks catch rate and a Master Ball roll only; C16's walk ends the fight with `Battle.end_battle("caught")` without a throw | add a case that completes a capture with a full party and a free party and asserts the party/PC count and the Pokédex mark | |
| C16's walk does not exercise the hunt's capture handling | `legendary_walk_harness.gd:170-174` - the flag `static_pw_mew` is set by `Battle.end_battle`, and `stage == "none"` follows from `refresh()` seeing the flag, which would also be true with `_on_battle_ended` removed | assert the fighter node is freed and the decoy is gone, and drive a real catch | |
| C9's "full HP" proof is trivially true | `legendary_walk_harness.gd:166-167` - `pet2` comes from a new `StaticMon` built by `_start_fight`; the wounded `pet` is never read after `end_battle("fled")`. The HP restore is `Battle.end_battle` `heal_full`, a path the walk does not check | read `pet.mon.hp` after the fled end (before the hunt frees it), or assert on the HP of the same pet | |
| C3 does not prove "once" | `legendary_harness.gd:401` asserts the flag values; the second trigger is a silent early return in `story.gd:386`, so a double write passes | count `Game._msg` calls or assert the clue counter stays at 1 after two triggers | |
| C4 and C12 cover only 22:00 and 12:00; the night boundary 19:00/06:00 has no case | the cases use hours 12 and 22 only. Own examples at HEAD: 18:59 none, 19:00 decoy, 05:59 decoy, 06:00 none, so the code holds | add 18:59, 19:00, 05:59, 06:00 cases | |
| C11 and the clue cases bypass the NPC | `legendary_harness.gd:423` and `:448` call `Story.trigger(n.story_event, n)`, so `npc.gd` firing `story_event` after a conversation is never run; in addition `professor_reminds_after_start` is not named by any check | drive the NPC's real interaction, or add its case to C11's proof | |
| Not covered: the fight ended by `lost` and a dawn that breaks during a fight | no case calls `_on_battle_ended("lost")` or moves the clock during stage `fight`. Own examples at HEAD: `lost` and `fled` alternated 40 times never repeated the same spot; dawn during a fight with result `fled` first spawns a decoy then `refresh()` clears it, so it holds | add cases for `lost` and for the dawn-during-fight path | |
| Behaviour not named by the spec: the clue flags alone start the hunt | own example at HEAD: with only `mew_clue_1..3` set (no `league_champion`, no `mew_quest_started`) at 22:00, `stage == "decoy"`. A save or debug flag set could spawn Mew without the quest; also on each new night after a first flee the decoy returns to spot 0 and flees again although `mew_fled_once` is true | decide the intended rule; if the quest is required, add `mew_quest_started` to `active()` and a case | |
