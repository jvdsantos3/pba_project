# Legendary Birds Tasks

## Execution Protocol (MANDATORY -- do not skip)

Implement these tasks with the `tlc-spec-driven` skill: **activate it by name and follow its Execute flow and Critical Rules.** Do not search for skill files by filesystem path. The skill is the source of truth for the full flow (per-task cycle, sub-agent delegation, the walk, check_proofs, the Verifier and the screens sub-agent).

**If the skill cannot be activated, STOP and tell the user - do not proceed without it.**

---

**Design**: `.specs/features/legendary-birds/design.md`
**Status**: Done
**Approved**: 2026-11-30 - user: "Pode continuar"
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

### Phase 1: Legendary Birds

```
T1 → T2 → T3
```

---

## Task Breakdown

### T1: Harness that instantiates a scene with chosen flags (done)

**What**: `check_legendary.sh` runs the harness; the harness instantiates a scene, reads which `Static_*` nodes survive `_ready`, and prints `LEG ok <case>` or `LEG FAIL <case>: <why>`. First cases cover the existing Zapdos.
**Where**: `tools/checks/legendary_harness.gd`
**Depends on**: None
**Reuses**: `tools/checks/delete_harness.gd` (boot and isolated save folder), `scenes/world/zones/route_10.tscn`
**Requirement**: LEG-01

**Done when**:

- [x] `check_legendary.sh` exits 1 on any `LEG FAIL` and 0 otherwise; the harness has its own `.tscn`.
- [x] Case `zapdos_hidden_without_flag` passes: no `Static_r10_zapdos` when `silph_finale_won` is unset.
- [x] Case `zapdos_spawns_with_flag` passes: the node survives with species Zapdos, level 65.
- [x] Gate passes: `bash tools/checks/check_legendary.sh` (2 cases)

**Tests**: integration
**Gate**: quick

---

### T2: Articuno in the Seafoam lake room (done)

**What**: Add `Static_sf_articuno` (uid `sf_articuno`, Lv 65, `requires_flag = silph_finale_won`, `terrain = ice`, 2 Dewgong adds, Articuno's moves) to the lake room, with its arena.
**Where**: `scenes/interiors/seafoam/SeafoamLake.tscn`
**Depends on**: T1
**Reuses**: `Static_r10_zapdos` in `scenes/world/zones/route_10.tscn`
**Requirement**: LEG-01

**Done when**:

- [x] Cases `articuno_hidden_without_flag`, `articuno_spawns_with_flag`, `articuno_gone_after_static_flag`, `articuno_capturable` pass.
- [x] The two Dewgong adds are in the node's `adds`; `terrain` is `ice`.
- [x] Gate passes: `bash tools/checks/check_legendary.sh` (6 cases)

**Tests**: integration
**Gate**: full

---

### T3: Moltres in the volcano lava room (done)

**What**: Add `Static_vc_moltres` (uid `vc_moltres`, Lv 65, `silph_finale_won`, `terrain = fire`, 2 Magmar adds, 6x6 arena near the entrance so it does not overlap the Magmar's arena).
**Where**: `scenes/interiors/volcano/VolcanoLava.tscn`
**Depends on**: T2
**Reuses**: `Static_Magmar` in the same scene
**Requirement**: LEG-02

**Done when**:

- [x] Cases `moltres_hidden_without_flag`, `moltres_spawns_with_flag`, `moltres_gone_after_static_flag`, `moltres_capturable` pass.
- [x] The two arenas do not overlap (case `moltres_arena_clear_of_magmar`).
- [x] A save with only `silph_finale_won` gets both birds (case `old_save_flags_enough`).
- [x] Gate passes: `bash tools/checks/check_legendary.sh` (14 cases)

**Tests**: integration
**Gate**: full

---

## Checks

**C1** - The harness reads the existing Zapdos correctly: hidden without `silph_finale_won` (LEG-01, AC 1)
Proof: run legend | LEG ok zapdos_hidden_without_flag

**C2** - Articuno is not placed while `silph_finale_won` is unset (LEG-01, AC 1)
Proof: run legend | LEG ok articuno_hidden_without_flag

**C3** - With the flag, Articuno Lv 65 stands in an ice arena with 2 Dewgong (LEG-01, AC 2)
Proof: run legend | LEG ok articuno_spawns_with_flag

**C4** - After `static_sf_articuno` is set, Articuno is not placed (LEG-01, AC 3)
Proof: run legend | LEG ok articuno_gone_after_static_flag

**C5** - Articuno is a fightable, capturable encounter (not `capture_blocked`) (LEG-01, AC 4)
Proof: run legend | LEG ok articuno_capturable

**C6** - Fleeing from Articuno leaves it at full HP and not marked as gone (LEG-01, AC 5)
Proof: walk - start the Articuno fight, wound it, end it as fled: HP back to max and no `static_sf_articuno` flag

**C7** - Moltres is not placed while `silph_finale_won` is unset (LEG-02, AC 1)
Proof: run legend | LEG ok moltres_hidden_without_flag

**C8** - With the flag, Moltres Lv 65 stands in a fire arena with 2 Magmar (LEG-02, AC 2)
Proof: run legend | LEG ok moltres_spawns_with_flag

**C9** - After `static_vc_moltres` is set, Moltres is not placed (LEG-02, AC 3)
Proof: run legend | LEG ok moltres_gone_after_static_flag

**C10** - Moltres is capturable (LEG-02, AC 4)
Proof: run legend | LEG ok moltres_capturable

**C11** - Fleeing from Moltres leaves it at full HP and not marked as gone (LEG-02, AC 5)
Proof: walk - start the Moltres fight, wound it, end it as fled: HP back to max and no `static_vc_moltres` flag

**C12** - A save with `silph_finale_won` already set gets Articuno and Moltres without extra steps (edge case)
Proof: run legend | LEG ok old_save_flags_enough

**C13** - Capturing Articuno or Moltres sets its static flag so it does not respawn (edge case)
Proof: walk - start the fight, end it as caught: `static_sf_articuno` / `static_vc_moltres` is set

---

## Handoff

**Dispatched:** Verifier (fresh sub-agent) at HEAD 6873004, returned: FAIL with 6 findings, all closed in 564e1a1. Screens sub-agent: not needed (no criterion cites a capture).
**Settled mid-build:** the birds spec edge cases were restated after finding 3-5 (`silph_finale_won` only; capture sets the static flag; party-full removed as shared engine behaviour). The user had approved the spec as a whole.
**Walked:** 2026-11-30, `tools/checks/legendary_walk_harness.tscn` (windowed, new game, `silph_finale_won` set, a Lv20 Charmander in the party). Each room shows its bird (Articuno hovering over the lake centre, pale on the blue water, 3 m from the player; Moltres at the top of the lava walkway, 3 m ahead). Then the real fight is started (`Battle.start_battle`, `in_battle=true`), the boss is wounded to 3 HP and the fight ends as `fled`: output `LW ok articuno_fled_full_hp hp=209/209 flag=false` and `LW ok moltres_fled_full_hp hp=205/205 flag=false`. A second fight ended as `caught` prints `LW ok articuno_caught_sets_flag` and `LW ok moltres_caught_sets_flag`. Reach: new game, then `Transitions.go_to` the Seafoam or volcano interior (`sf_east_stair`, `vc_lava_in`). Losing a fight (whiteout) was not played: it goes through the same `end_battle` branch as `fled`.