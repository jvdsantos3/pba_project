# Legendary birds verification

**Verdict**: FAIL
**Proofs**: `proofs.md` at 6cf61fe
**Verifier**: independent sub-agent (author != verifier)

## Checks

| Check | Test | Holds |
| --- | --- | --- |
| C1 | `legendary_harness.gd` `zapdos_hidden_without_flag` (loads route_10 with no flags, node gone) | yes |
| C2 | `legendary_harness.gd` `articuno_hidden_without_flag` | yes - my probes (`silph_finale_won=false`, `league_champion` only, `static_sf_articuno` set without silph) all leave it unplaced, as the test claims |
| C3 | `legendary_harness.gd` `articuno_spawns_with_flag` | yes - species, level 65, terrain "ice", exactly 2 Dewgong and `adds.size()==2` |
| C4 | `legendary_harness.gd` `articuno_gone_after_static_flag` | yes - silph set plus `static_sf_articuno` leaves it unplaced; also true under my probes |
| C5 | `legendary_harness.gd` `articuno_capturable` | no - asserts scene properties (`uid`, `battle`, `not hidden`), not capture. `capture_blocked` is a runtime meta (progression.gd:55) the harness never reads; no capture or dex mark is exercised (AC 4) |
| C6 | walk: flee from Articuno, re-enter, full HP | no - `legendary_walk_harness.gd` only teleports in and screenshots; it never starts a fight, flees or re-enters. Code supports it (battle.gd:3320-3323 heals and syncs on `fled`/`lost`, no `static_` flag set, static_mon.gd:209 `_repark`), but no evidence in proofs.md shows it was walked |
| C7 | `legendary_harness.gd` `moltres_hidden_without_flag` | yes |
| C8 | `legendary_harness.gd` `moltres_spawns_with_flag` | yes - species, Lv 65, "fire", exactly 2 Magmar |
| C9 | `legendary_harness.gd` `moltres_gone_after_static_flag` | yes |
| C10 | `legendary_harness.gd` `moltres_capturable` | no - same as C5: properties only, no capture exercised |
| C11 | walk: flee from Moltres, re-enter, full HP | no - same as C6 (same walk harness, screenshots only); code in battle.gd:3317-3323 supports the rule |
| C12 | `legendary_harness.gd` `old_save_flags_enough` | yes for `silph_finale_won` alone; it does not cover the spec edge case wording "`league_champion` or `silph_finale_won`" (see finding) |

## Findings

| Finding | Evidence | Fix | Closed |
| --- | --- | --- | --- |
| C5 and C10 do not prove capture (AC 4) | tests read `uid`, `battle`, `hidden` only; `capture_blocked` is set at runtime and never inspected; nothing adds the mon to party/PC or marks the dex | in the harness, spawn the creature, start/simulate the capture path and assert `capture_blocked` is not set and the `caught` result sets `static_<uid>`; or demote C5/C10 to a walk with a captured proof | |
| C6 and C11 (flee or lose, full HP, AC 5) have no walk evidence | `legendary_walk_harness.gd` has no flee/lose step or re-entry, only `_shot`; proofs.md marks "pass (Walked)" with no output shown | actually walk the flee and the loss in both rooms (damage the boss first so full HP is observable) and record it, or add a harness case that sets `_static_uid`, ends a battle with `fled`/`lost` and asserts `mon.hp == max_hp` and no `static_` flag | |
| Edge case "`league_champion` already set" is not honored or tested | probe: `{league_champion: true}` alone leaves both birds unplaced (spec edge case says league_champion OR silph_finale_won is enough); `requires_flag` is only `silph_finale_won` | either restate the edge case to `silph_finale_won` only, or add a check; no test names it | |
| Edge case "Pokédex already says caught, no respawn" has no test and no code path | nothing in static_mon.gd reads the dex; only the `static_<uid>` flag gates respawn (a legendary caught outside the fight, e.g. traded, respawns) | add a check for it (with a dex-caught setup) or drop the edge case from the spec | |
| Edge case "party full, capture goes to the PC" has no check | not in `## Checks`, not in harness | add a check or note it as engine behaviour shared with every capture | |
| Hidden state flag `false` and the unplaced-but-flag-set cases are covered only by accident | harness never sets a flag to `false`; my probes (`silph_finale_won=false`, `static_sf_articuno=false` with silph) behave correctly, so this is a note, not a bug | optional: add those two cases | |
