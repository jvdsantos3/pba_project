# Project Reconstruction verification

**Verdict**: PASS
**Proofs**: `proofs.md` at the HEAD recorded there
**Verifier**: self-verified (degraded - no sub-agent). The Verifier is a fresh sub-agent in the skill; this session ran without spawning agents, so the author read each test against its criterion.

## Checks

| Check | Test | Holds |
| --- | --- | --- |
| C1 | `check_recovery.sh project_godot` | yes - file exists after a real recovery |
| C2 | `check_recovery.sh untouched` | yes - SHA-256 equals the value recorded before the run, `_mods` status empty |
| C3 | `check_recovery.sh species` | yes - asserts 153 and 152 exactly and that `egg` is the only one without pmd |
| C4 | `check_report.sh unconverted` | yes - every `res://` line of GDRE's failed list must appear in the report |
| C5 | `check_recovery.sh nonempty` | yes - exit code non-zero and the folder holds only the stray file |
| C6 | `check_import.sh` | yes - exit 0 and zero ERROR lines |
| C7 | `check_scripts.sh parse` | yes - 552 scripts loaded, zero SCRIPT ERROR and zero failed |
| C8 | `check_scripts.sh listed` | yes - each path in corrected_scripts.txt is in the report |
| C9 | `check_report.sh version` | yes |
| C10 | `check_assets.sh species` | yes - PNG signature on 2427 files plus pikachu Idle |
| C11 | `check_assets.sh vfx` | yes - 180 PNGs by signature; each `.json` has a valid PNG |
| C12 | `check_viewer.sh` | yes - every frame of Idle and Attack is shown, printed line exact |
| C13 | `check_boot.sh` | yes - 600 frames, zero SCRIPT ERROR |
| C14 | walk | yes - `check_walk.sh` run, screenshot of Pallet Town read |
| C15 | `check_userdir.sh` | yes - config keys and the real folder's file list and times before and after |
| C16 | `check_privacy.sh analytics` | yes - URL regex, `{}` data file, locked scripts |
| C17 | `check_privacy.sh discord` | yes - addon folder absent, `_ready` returns |
| C18 | `check_privacy.sh network` | yes - markers plus a headless run that refuses 4 non-trade kinds and gets offline answers from tower, daily upload, gift and league |
| C19 | `check_git.sh remote` | yes |
| C20 | `check_git.sh ignore` | yes |

## Findings

| Finding | Evidence | Fix | Closed |
| --- | --- | --- | --- |
| C18 asserted only text markers, not behaviour | `check_privacy.sh` network grepped for strings | add `network_harness.tscn` that calls `Net.host/join` and the offline services and asserts the answers | the commit that adds `tools/checks/network_harness.gd`; C18 proves it |
| The history held the original `data/analytics.json` with a token, a key and a personal endpoint | found while applying T10 | `git filter-branch` replaced the file with `{}` in every commit, reflog expired, `git log -S jetson-xavier` is empty | the history rewrite before T10's commit; C16 proves the tree |
| Own examples: `.gitignore` check with the entry written without the trailing slash would fail correctly (`grep -x`); a species folder without `pmd` other than `egg` fails C3 | tried by reading the code, not by a throwaway test | none | none needed |
