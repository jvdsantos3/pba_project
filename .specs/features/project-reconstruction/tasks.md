# Project Reconstruction Tasks

## Execution Protocol (MANDATORY -- do not skip)

Implement these tasks with the `tlc-spec-driven` skill: **activate it by name and follow its Execute flow and Critical Rules.** Do not search for skill files by filesystem path. The skill is the source of truth for the full flow (per-task cycle, sub-agent delegation, the walk, check_proofs, the Verifier and the screens sub-agent).

**If the skill cannot be activated, STOP and tell the user - do not proceed without it.**

---

**Design**: inline (no architectural decisions: one recovery run plus small scripts and fixes)
**Status**: Done
**Approved**: 2026-11-29 - user: "Aprovo tudo, pode seguir com o recomendado"
**Build**: none - a recovered Godot project has no compiler or linter; each task's check script is its gate

---

## Test Coverage Matrix

> Guidelines found: `AGENTS.md` (privacy, saves, assets out of git); no test runner in the repo - strong defaults applied. Checks are bash scripts in `tools/checks/` that call the Godot 4.7.2 CLI, run with Git Bash.

| Code Layer | Required Test Type | Coverage Expectation | Location Pattern | Run Command |
| ---------- | ------------------ | -------------------- | ---------------- | ----------- |
| Shell scripts (`tools/*.sh`) | integration | Happy path + every listed edge case, 1:1 to spec ACs | `tools/checks/check_*.sh` | `bash tools/checks/<name>.sh` |
| Godot scripts and scenes (`tools/*.gd`, `*.tscn`) | integration | Loaded and run headless by Godot, output asserted | `tools/checks/check_*.sh` | `bash tools/checks/<name>.sh` |
| Config (`.gitignore`, `project.godot`) | integration | Asserted by a check script | `tools/checks/check_*.sh` | `bash tools/checks/<name>.sh` |
| Report (`RECOVERY_REPORT.md`) | integration | Content asserted by a check script | `tools/checks/check_*.sh` | `bash tools/checks/<name>.sh` |

## Gate Check Commands

| Gate Level | When to Use | Command |
| ---------- | ----------- | ------- |
| Quick | After each task | `bash tools/checks/<the task's check>.sh` |
| Full | After a phase | `bash tools/checks/run_all.sh` |
| Build | After the last task | `bash tools/checks/run_all.sh` |

---

## Execution Plan

### Phase 1: Repository and recovery

```
T1 → T2 → T3
```

### Phase 2: Opens without errors

```
T3 → T4 → T5 → T6
```

### Phase 3: Sprites, animations and VFX visible

```
T6 → T7 → T8 → T9
```

### Phase 4: Privacy and running

```
T9 → T10 → T11 → T12
```

---

## Task Breakdown

### T1: Create the local git repository with `.gitignore`

**What**: `git init` in `C:\dev\pba_project`, a `.gitignore` excluding `assets/` and `.godot/`, no remote, and `tools/checks/check_git.sh`.
**Where**: `.gitignore`
**Depends on**: None
**Reuses**: `_mods/.gitignore` as reference
**Requirement**: RECON-05

**Done when**:

- [x] `git remote -v` prints nothing
- [x] `.gitignore` contains `assets/` and `.godot/`
- [x] `bash tools/checks/check_git.sh` passes
- [x] Test count: 2 checks pass

**Tests**: integration
**Gate**: quick

**Commit**: `chore(repo): init local repository with gitignore`

---

### T2: Recover the project from the original package

**What**: `tools/recover.sh` runs `gdre_tools --headless --recover` on `PokemonBattleAdvanced.pck.original-0.6.2a` into `C:\dev\pba_project`, refusing when the target has content beyond `.git`, `.gitignore`, `.specs` and `tools`.
**Where**: `tools/recover.sh`
**Depends on**: T1
**Reuses**: GDRE Tools 2.7.4
**Requirement**: RECON-01

**Done when**:

- [x] `project.godot` exists in `C:\dev\pba_project`
- [x] The original package's SHA-256 equals the value saved before the run
- [x] `git -C _mods status --porcelain` prints nothing after the run
- [x] 153 folders have overworld.png and 152 have `pmd/anims.json` (only `egg` lacks it)
- [x] Running the script on a non-empty temporary folder exits non-zero and writes nothing
- [x] `bash tools/checks/check_recovery.sh` passes
- [x] Test count: 4 checks pass

**Tests**: integration
**Gate**: quick

**Commit**: `feat(recovery): recover the Godot project from the original package`

---

### T3: Generate `RECOVERY_REPORT.md`

**What**: `tools/report.sh` writes the files GDRE could not convert, the editor version used and the 4.7.1 versus 4.7.2 note.
**Where**: `tools/report.sh`
**Depends on**: T2
**Reuses**: GDRE's recovery log
**Requirement**: RECON-01, RECON-02

**Done when**:

- [x] `RECOVERY_REPORT.md` exists in the project root
- [x] It lists each unconverted file, or states `none`
- [x] It records `Godot 4.7.2` against the project's `4.7.1`
- [x] `bash tools/checks/check_report.sh` passes
- [x] Test count: 3 checks pass

**Tests**: integration
**Gate**: quick

**Commit**: `feat(recovery): write the recovery report`

---

### T4: Isolate the user data folder

**What**: Set `config/use_custom_user_dir` and `config/custom_user_dir_name` in `project.godot` so the editor never reads or writes the real save folder.
**Where**: `project.godot`
**Depends on**: T3
**Reuses**: AGENTS.md rule 5
**Requirement**: RECON-04

**Done when**:

- [x] `project.godot` sets a custom user dir named `PBA_dev`
- [x] A headless run leaves `%APPDATA%\Godot\app_userdata\Pokémon Battle Advanced\` unchanged (file list and modified times)
- [x] `bash tools/checks/check_userdir.sh` passes
- [x] Test count: 2 checks pass

**Tests**: integration
**Gate**: quick

**Commit**: `fix(project): isolate the editor user data folder`

---

### T5: Import with zero errors

**What**: `tools/checks/check_import.sh` runs `godot --headless --path . --import` and fails on a non-zero exit or any `ERROR` line; fix what it reports.
**Where**: `tools/checks/check_import.sh`
**Depends on**: T4
**Reuses**: Godot 4.7.2 CLI
**Requirement**: RECON-02

**Done when**:

- [x] Import exits 0 and prints zero `ERROR` lines
- [x] `bash tools/checks/check_import.sh` passes
- [x] Test count: 1 check passes

**Tests**: integration
**Gate**: quick

**Commit**: `fix(project): import cleanly in Godot 4.7.2`

---

### T6: Parse every script with zero errors

**What**: `tools/checks/check_scripts.sh` parses every `.gd` with `godot --headless --check-only`; each script replaced by a corrected version is listed in `RECOVERY_REPORT.md`.
**Where**: `tools/checks/check_scripts.sh`
**Depends on**: T5
**Reuses**: `_mods/decompiled/scripts/` as the reference for corrections
**Requirement**: RECON-02

**Done when**:

- [x] Zero parse errors across all scripts
- [x] Every corrected script appears in `RECOVERY_REPORT.md`
- [x] `bash tools/checks/check_scripts.sh` passes
- [x] Test count: 2 checks pass

**Tests**: integration
**Gate**: quick

**Commit**: `fix(scripts): correct scripts that fail to parse`

---

### T7: Verify sprites, animations and VFX as readable images

**What**: `tools/checks/check_assets.sh` asserts valid PNG headers for each species' pmd/*-Anim.png, 180 files in `assets/vfx/pmd/` and a `.png` plus `.json` pair for each flipbook in `assets/vfx/moves/`.
**Where**: `tools/checks/check_assets.sh`
**Depends on**: T6
**Reuses**: `_mods/decompiled/data/pmd_anims.json`
**Requirement**: RECON-03

**Done when**:

- [x] Every species has readable pmd/*-Anim.png files
- [x] `assets/vfx/pmd/` holds 180 PNGs
- [x] Every `.json` flipbook in `assets/vfx/moves/` has its PNG
- [x] assets/pokemon/pikachu/pmd/Idle-Anim.png (path, not a screen capture) has a valid PNG header
- [x] `bash tools/checks/check_assets.sh` passes
- [x] Test count: 4 checks pass

**Tests**: integration
**Gate**: quick

**Commit**: `test(assets): check sprites, animations and VFX are readable`

---

### T8: Write the sprite viewer script

**What**: A script that, for a chosen species, reads `pmd/anims.json` and plays `Idle` then `Attack` by frame durations; prints `viewer ok <species> Idle Attack` in headless mode.
**Where**: `tools/sprite_viewer.gd`
**Depends on**: T7
**Reuses**: `pokemon_sprites.gd` `_pack_pmd` for the `anims.json` format
**Requirement**: RECON-03

**Done when**:

- [x] Headless run with `pikachu` prints `viewer ok pikachu Idle Attack`
- [x] A species without `Attack` falls back to the first animation of the `attack` chain in `pmd_anims.json` or prints a clear message
- [x] `bash tools/checks/check_viewer.sh` passes
- [x] Test count: 2 checks pass

**Tests**: integration
**Gate**: quick

**Commit**: `feat(tools): add the sprite viewer script`

---

### T9: Add the sprite viewer scene

**What**: A scene with a species selector, a sprite node using `tools/sprite_viewer.gd`, and `Idle`/`Attack` buttons.
**Where**: `tools/sprite_viewer.tscn`
**Depends on**: T8
**Reuses**: `tools/sprite_viewer.gd`
**Requirement**: RECON-03

**Done when**:

- [x] The scene loads headless with no errors
- [x] Running it in the editor with `pikachu` shows `Idle` and `Attack` animating (frames captured in the walk)
- [x] `bash tools/checks/check_viewer_scene.sh` passes
- [x] Test count: 1 check passes

**Tests**: integration
**Gate**: quick

**Commit**: `feat(tools): add the sprite viewer scene`

---

### T10: Reapply the privacy patch

**What**: `tools/apply_privacy.sh` copies the privacy files from `_mods/patch/` (analytics, Discord, tower, gift, league, net, trade-only Cable Club) into the project and edits no other file.
**Where**: `tools/apply_privacy.sh`
**Depends on**: T9
**Reuses**: `_mods/patch/scripts/` and `_mods/docs/mods.md` section 2
**Requirement**: RECON-05

**Done when**:

- [x] No `mixpanel` string or personal endpoint URL remains in `scripts/` or `data/`
- [x] `discord_presence.gd` is the offline version
- [x] `net.gd` accepts only `kind == "trade"`
- [x] Tower, gift and league scripts return `offline` without opening a connection
- [x] `bash tools/checks/check_privacy.sh` passes
- [x] Test count: 4 checks pass

**Tests**: integration
**Gate**: quick

**Commit**: `feat(privacy): reapply analytics, Discord and network lockdown`

---

### T11: Boot to the main menu with no script errors

**What**: `tools/checks/check_boot.sh` runs the main scene headless for a few seconds and fails on any `SCRIPT ERROR` or `ERROR` line.
**Where**: `tools/checks/check_boot.sh`
**Depends on**: T10
**Reuses**: `tools/check.tscn` from `_mods` for the headless scene pattern
**Requirement**: RECON-04

**Done when**:

- [x] Headless boot prints zero `SCRIPT ERROR` lines
- [x] `bash tools/checks/check_boot.sh` passes
- [x] Test count: 1 check passes

**Tests**: integration
**Gate**: quick

**Commit**: `test(boot): check the main menu boots without script errors`

---

### T12: Document how to reach the first map

**What**: Add the steps to start a new game from F5 to the first overworld map in `RECOVERY_REPORT.md`, and confirm them in the walk.
**Where**: `RECOVERY_REPORT.md`
**Depends on**: T11
**Reuses**: none
**Requirement**: RECON-04

**Done when**:

- [x] `RECOVERY_REPORT.md` has a `How to run` section with the steps
- [x] The walk confirms F5, new game and the first map
- [x] `bash tools/checks/run_all.sh` passes
- [x] Test count: all checks pass

**Tests**: integration
**Gate**: full

**Commit**: `docs(report): how to run the game from the editor`

---

## Checks

**C1** - `project.godot` exists in `C:\dev\pba_project` after recovery (RECON-01, AC 1)
Proof: `bash tools/checks/check_recovery.sh project_godot`

**C2** - The original package's SHA-256 and `_mods` git status are unchanged after recovery (RECON-01, AC 2)
Proof: `bash tools/checks/check_recovery.sh untouched`

**C3** - 153 folders have overworld.png and 152 have `pmd/anims.json` (only `egg` lacks it) (RECON-01, AC 3)
Proof: `bash tools/checks/check_recovery.sh species`

**C4** - `RECOVERY_REPORT.md` lists unconverted files or `none` (RECON-01, AC 4)
Proof: `bash tools/checks/check_report.sh unconverted`

**C5** - Recovery into a non-empty folder exits non-zero and writes nothing (Edge case)
Proof: `bash tools/checks/check_recovery.sh nonempty`

**C6** - Headless import exits 0 with zero `ERROR` lines (RECON-02, AC 1)
Proof: `bash tools/checks/check_import.sh`

**C7** - Every script parses with zero errors (RECON-02, AC 2)
Proof: `bash tools/checks/check_scripts.sh parse`

**C8** - Every corrected script is listed in `RECOVERY_REPORT.md` (RECON-02, AC 3)
Proof: `bash tools/checks/check_scripts.sh listed`

**C9** - `RECOVERY_REPORT.md` records `Godot 4.7.2` against the project's `4.7.1` (Edge case)
Proof: `bash tools/checks/check_report.sh version`

**C10** - Each of the 152 species with `pmd/` has readable pmd/*-Anim.png; pikachu Idle-Anim.png has a PNG header (RECON-03, AC 1 and 3)
Proof: `bash tools/checks/check_assets.sh species`

**C11** - `assets/vfx/pmd/` holds 180 PNGs; each `.json` flipbook in `assets/vfx/moves/` has its PNG (the 2 `poison_powder_*` PNGs are standalone, as in the original) (RECON-03, AC 2)
Proof: `bash tools/checks/check_assets.sh vfx`

**C12** - The sprite viewer scene plays `Idle` and `Attack` for pikachu (RECON-03, AC 4)
Proof: `bash tools/checks/check_viewer.sh`

**C13** - Headless boot to the main menu prints zero `SCRIPT ERROR` lines (RECON-04, AC 1)
Proof: `bash tools/checks/check_boot.sh`

**C14** - F5, new game and the first overworld map (RECON-04, AC 2)
Proof: walk - from F5 in the editor, the menu shows, a new game starts and the first overworld map loads

**C15** - The real save folder is unchanged after a run (RECON-04, AC 3)
Proof: `bash tools/checks/check_userdir.sh`

**C16** - No analytics URL or `mixpanel` string in `scripts/` or `data/` (RECON-05, AC 1)
Proof: `bash tools/checks/check_privacy.sh analytics`

**C17** - `discord_presence.gd` is the offline version (RECON-05, AC 2)
Proof: `bash tools/checks/check_privacy.sh discord`

**C18** - Only `kind == "trade"` is accepted by `net.gd`; tower, gift and league return `offline` (RECON-05, AC 3)
Proof: `bash tools/checks/check_privacy.sh network`

**C19** - `git remote -v` prints nothing in `C:\dev\pba_project` (RECON-05, AC 4)
Proof: `bash tools/checks/check_git.sh remote`

**C20** - `.gitignore` excludes `assets/` and `.godot/` (RECON-05, AC 5)
Proof: `bash tools/checks/check_git.sh ignore`

---

## Handoff

**Settled mid-build:** none
**Dispatched:** Verifier (independent sub-agent) at HEAD ef0da89, 2026-11-29 - sent; screens sub-agent not needed (no criterion cites a design capture).
**Walked:** RECON-04 AC 2 - `check_walk.sh` on 2026-11-29: title in 5.0 s, NEW GAME in slot 0, intro skipped, first overworld map (Pallet Town, player in front of the house at x -8.3, z -4.2), screenshot 2_overworld.png shows the town. RECON-03 AC 4 - the viewer scene in a window drew pikachu from Idle-Anim.png.

---

## Phase Execution Map

```
Phase 1 → Phase 2 → Phase 3 → Phase 4

Phase 1:  T1 → T2 → T3
Phase 2:  T3 → T4 → T5 → T6
Phase 3:  T6 → T7 → T8 → T9
Phase 4:  T9 → T10 → T11 → T12
```
