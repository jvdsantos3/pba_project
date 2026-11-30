# Mew Quest Tasks

## Execution Protocol (MANDATORY -- do not skip)

Implement these tasks with the `tlc-spec-driven` skill: **activate it by name and follow its Execute flow and Critical Rules.** Do not search for skill files by filesystem path. The skill is the source of truth for the full flow (per-task cycle, sub-agent delegation, the walk, check_proofs, the Verifier and the screens sub-agent).

**If the skill cannot be activated, STOP and tell the user - do not proceed without it.**

---

**Design**: `.specs/features/mew-quest/design.md`
**Status**: In Progress (all 7 tasks done; verification pending)
**Approved**: 2026-11-30 - user: "Pode fazer o push e continuar para o proximo passo"
**Build**: `bash tools/checks/check_scripts.sh; bash tools/checks/check_boot.sh; bash tools/checks/check_import.sh`
**Run legend**: `bash tools/checks/check_legendary.sh`

---

## Test Coverage Matrix

> Generated from the codebase, `AGENTS.md` and the spec. Guidelines found: `AGENTS.md` (every changed script goes in `tools/corrected_scripts.txt`; run the checks in `tools/checks/` with Godot windows closed). The project has no unit-test runner: its tests are Godot harnesses called by `check_*.sh` scripts (samples: `delete_harness.gd`, `pallet_harness.gd`, `menus_text_harness.gd`).

| Code Layer | Required Test Type | Coverage Expectation | Location Pattern | Run Command |
| ---------- | ------------------ | -------------------- | ---------------- | ----------- |
| Scene / data of an encounter (`.tscn`, `.json`) | integration (harness instantiates the scene with chosen flags) | Every spec criterion that the scene decides: hidden without flag, spawns with flag, species/level/terrain/adds, gone after the `static_*` flag | `tools/checks/legendary_harness.gd` | `bash tools/checks/check_legendary.sh` |
| GDScript logic (`story.gd`, `mew_hunt.gd`, `finale_terrain.gd`) | integration (harness calls the function and reads the flags) | All branches of the criterion; idempotency; gate flag missing | `tools/checks/legendary_harness.gd` | `bash tools/checks/check_legendary.sh` |
| Generator / docs / check wiring | none | build gate only | - | build gate only |
| Engine behaviour reused from Zapdos (fight end, capture, flee) | walk | Played once per encounter | - | walk |

## Gate Check Commands

| Gate Level | When to Use | Command |
| ---------- | ----------- | ------- |
| Quick | After a task with harness cases | `bash tools/checks/check_legendary.sh` |
| Full | After a task that adds a scene or a script | `bash tools/checks/check_legendary.sh; bash tools/checks/check_scripts.sh` |
| Build | After each phase and for tasks with no tests | `bash tools/checks/check_scripts.sh; bash tools/checks/check_boot.sh; bash tools/checks/check_import.sh` |

---

## Execution Plan

### Phase 1: Mew Quest

```
T1 → T2 → T3 → T4 → T5 → T6 → T7
```

---

## Task Breakdown

### T1: Mew quest events (done)

**What**: `mew_quest_start` (needs `league_champion`, sets `mew_quest_started`) and `mew_clue_1..3` (need `mew_quest_started`, set the clue once) in `story.gd`.
**Where**: `scripts/story/story.gd`
**Depends on**: None
**Reuses**: `story.gd` `trigger` events
**Requirement**: LEG-04

**Done when**:

- [x] Cases `mew_start_needs_champion`, `mew_start_sets_flag`, `mew_clue_needs_quest`, `mew_clue_idempotent` pass.
- [x] Gate passes: `bash tools/checks/check_legendary.sh; bash tools/checks/check_scripts.sh`

**Tests**: integration
**Gate**: full

---

### T2: Professor Carvalho tells about the Mew (done)

**What**: An NPC in the Pallet lab, shown once `league_champion` is set and `mew_quest_started` is not, with `story_event = mew_quest_start`; a second NPC with reminder lines once the quest started.
**Where**: `scenes/interiors/pallet/PalletLab.tscn`
**Depends on**: T1
**Reuses**: the other lab NPCs
**Requirement**: LEG-04

**Done when**:

- [x] Cases `professor_hidden_without_champion`, `professor_starts_quest` pass.
- [x] Gate passes: `bash tools/checks/check_legendary.sh; bash tools/checks/check_import.sh`

**Tests**: integration
**Gate**: full

---

### T3: Clue NPC in Cerulean City (done)

**What**: NPC with `requires_flag = mew_quest_started`, `story_event = mew_clue_1` and her clue lines.
**Where**: `scenes/world/zones/cerulean_city.tscn`
**Depends on**: T2
**Reuses**: `NPC_*` nodes of the zone
**Requirement**: LEG-04

**Done when**:

- [x] Cases `clue1_hidden_without_quest`, `clue1_gives_clue` pass.
- [x] Gate passes: `bash tools/checks/check_legendary.sh`

**Tests**: integration
**Gate**: quick

---

### T4: Clue NPC in Lavender Town (done)

**What**: Same pattern with `mew_clue_2`.
**Where**: `scenes/world/zones/lavender_town.tscn`
**Depends on**: T3
**Reuses**: T3
**Requirement**: LEG-04

**Done when**:

- [x] Cases `clue2_hidden_without_quest`, `clue2_gives_clue` pass.
- [x] Gate passes: `bash tools/checks/check_legendary.sh`

**Tests**: integration
**Gate**: quick

---

### T5: Clue NPC in Pallet Town (done)

**What**: Same pattern with `mew_clue_3`.
**Where**: `scenes/world/zones/pallet_town.tscn`
**Depends on**: T4
**Reuses**: T3
**Requirement**: LEG-04

**Done when**:

- [x] Cases `clue3_hidden_without_quest`, `clue3_gives_clue` pass.
- [x] Gate passes: `bash tools/checks/check_legendary.sh`

**Tests**: integration
**Gate**: quick

---

### T6: Mew hunt script (done)

**What**: `MewHunt` node script: acts only at night, with the 3 clues and without `static_pw_mew`; spawns a glowing Mew at `SPOTS[0]`; first approach flees to `SPOTS[1]` and sets `mew_fled_once`; second approach becomes a fightable `StaticMon` (uid `pw_mew`, Lv 30, capturable).
**Where**: `scripts/world/mew_hunt.gd`
**Depends on**: T5
**Reuses**: `static_mon.gd`, the Mew spawn in `story.gd` `mew_night`
**Requirement**: LEG-04

**Done when**:

- [x] Cases `mew_absent_by_day`, `mew_absent_with_two_clues`, `mew_present_at_night_with_clues`, `mew_first_approach_flees`, `mew_second_approach_fights`, `mew_gone_after_static_flag`, `mew_capturable` pass.
- [x] Gate passes: `bash tools/checks/check_legendary.sh; bash tools/checks/check_scripts.sh`

**Tests**: integration
**Gate**: full

---

### T7: Place the Mew hunt in Pallet Woods (done)

**What**: A `MewHunt` node in the woods scene with its spots.
**Where**: `scenes/world/zones/pallet_woods.tscn`
**Depends on**: T6
**Reuses**: the statics already in `pallet_woods.tscn`
**Requirement**: LEG-04

**Done when**:

- [x] Case `woods_has_mew_hunt` passes.
- [x] Gate passes: `bash tools/checks/check_legendary.sh; bash tools/checks/check_boot.sh`

**Tests**: integration
**Gate**: full

---

## Checks

**C1** - Clue NPCs are not placed while the quest has not started (LEG-04, AC 1)
Proof: run legend | LEG ok clue1_hidden_without_quest

**C2** - The quest start event needs `league_champion` (LEG-04, AC 2)
Proof: run legend | LEG ok mew_start_needs_champion

**C3** - A clue is recorded once, however many times the NPC is talked to (LEG-04, AC 3)
Proof: run legend | LEG ok mew_clue_idempotent

**C4** - Mew is present at night with 3 clues (LEG-04, AC 4)
Proof: run legend | LEG ok mew_present_at_night_with_clues

**C5** - The first approach makes Mew flee to another spot (LEG-04, AC 5)
Proof: run legend | LEG ok mew_first_approach_flees

**C6** - The second approach starts a capturable fight (LEG-04, AC 6)
Proof: run legend | LEG ok mew_second_approach_fights

**C7** - After `static_pw_mew` is set, Mew is not placed (LEG-04, AC 7)
Proof: run legend | LEG ok mew_gone_after_static_flag

**C8** - Mew is capturable (LEG-04, AC 8)
Proof: run legend | LEG ok mew_capturable

**C9** - A Mew fight that ends as fled sends Mew to a new spot, and the next fight starts at full HP (LEG-04, AC 9)
Proof: walk - in the real woods at night with three clues: fight Mew, wound it, end the fight as fled; Mew waits at another spot, and fighting it again shows full HP

**C10** - The professor NPC is not placed before `league_champion` (LEG-04, AC 2)
Proof: run legend | LEG ok professor_hidden_without_champion

**C11** - Talking to the professor (his `story_event`) starts the quest, and he is replaced by a reminder NPC (LEG-04, AC 2)
Proof: run legend | LEG ok professor_starts_quest

**C12** - Mew is absent by day even with three clues (LEG-04, AC 4)
Proof: run legend | LEG ok mew_absent_by_day

**C13** - Mew is absent at night with only two clues (LEG-04, AC 4)
Proof: run legend | LEG ok mew_absent_with_two_clues

**C14** - Each of the three clue NPCs records its own clue when talked to (LEG-04, AC 3)
Proof: run legend | LEG ok clue3_gives_clue

**C15** - The Pallet Woods scene carries the hunt with three spots inside the zone (LEG-04, AC 4)
Proof: run legend | LEG ok woods_has_mew_hunt

**C16** - A Mew fight that ends as caught sets `static_pw_mew` and ends the hunt (LEG-04, AC 8)
Proof: walk - end the real fight as caught: `static_pw_mew` is set and the hunt clears

**C17** - After a fled fight Mew waits at a different spot than before (LEG-04, AC 9)
Proof: run legend | LEG ok mew_flees_again_after_fled

**C18** - The start event does nothing when `league_champion` is false (not just unset) (LEG-04, AC 2)
Proof: run legend | LEG ok mew_start_needs_champion_flag_false

---

## Handoff

**Settled mid-build:** none
**Dispatched:** Verifier (fresh sub-agent) at HEAD 1b82235: INTERRUPTED by a usage limit before it wrote `verification.md`; nothing returned. To do: run `check_proofs.py mew-quest` again, dispatch a new Verifier, fix its findings, run `validate_verification.py mew-quest`. Screens sub-agent: not needed (no criterion cites a capture).
**Walked:** 2026-11-30, `tools/checks/legendary_walk_harness.tscn` (windowed, new game, Lv20 Charmander, all quest flags set, clock 22:00). Arrive in the real Pallet Woods at `woods_east`; the glowing Mew stands on the path at spot 0 (screenshot `mew_decoy.png`, label MEW Nv. 30). Walking up to it makes it flee to spot 1 and sets `mew_fled_once` (`LW ok mew_walk_first_approach_flees`); walking up again turns it into a fightable Mew with a name label (`mew_fight.png`, `LW ok mew_walk_second_approach_fights`). A real fight (`Battle.start_battle`), wounded to 3 HP and ended as `fled`, leaves Mew waiting at a new spot (`LW ok mew_walk_fled_waits_at_new_spot`); the next fight starts at full HP (`LW ok mew_walk_new_fight_at_full_hp`); ending it as `caught` sets `static_pw_mew` and the hunt clears (`LW ok mew_walk_caught_ends_the_hunt`). The three clue NPCs and the professor were checked by the harness, not walked in person. Not played: losing the fight (same `end_battle` branch as fled).