# project-reconstruction verification

**Verdict**: PASS (after the findings below were closed in 74e3df5)
**Proofs**: `proofs.md` at da4de7a (tree HEAD when verified: e0d8beb)
**Verifier**: independent sub-agent (author != verifier)

## Checks

| Check | Test | Holds |
| --- | --- | --- |
| C1 | `check_recovery.sh` `project_godot` (`[ -f project.godot ]`) | yes |
| C2 | `check_recovery.sh` `untouched` (sha256 vs `original.sha256`, `git status --porcelain` of `_mods` empty) | yes |
| C3 | `check_recovery.sh` `species` (exact 153 / 152 / `egg` only) | yes - probed: dropping one more `anims.json` fails it |
| C4 | `check_report.sh` `unconverted` (every `* res://` in `gdre_export.log` is in the report, or `none`) | yes - the log is the source of truth, substring match |
| C5 | `check_recovery.sh` `nonempty` (stray file: rc != 0 and nothing written) | yes - names one stray file only; the allowed set (`.git`, `.gitignore`, `.specs`, `tools`) is not exercised |
| C6 | `check_import.sh` (rc 0 and zero `ERROR` lines) | yes |
| C7 | `check_scripts.sh` `parse` + `scripts_loader.gd` (loads each .gd, `can_instantiate`, no `SCRIPT ERROR`/`Parse Error`) | yes |
| C8 | `check_scripts.sh` `listed` (each line of `tools/corrected_scripts.txt` is in the report) | no - checks the author's own list, not the set of scripts actually corrected |
| C9 | `check_report.sh` `version` (`grep 'Godot 4.7.2'` and `4.7.1` anywhere in the report) | yes - loose (no pairing of the two versions) but fixes the value |
| C10 | `check_assets.sh` `species` + `png_headers.pl` (PNG signature of all `*-Anim.png`, every `pmd/` has one, pikachu Idle) | yes - signature only, and it does not assert 152 `pmd/` dirs (C3 does) |
| C11 | `check_assets.sh` `vfx` (exactly 180 PNGs in `vfx/pmd`, valid; each moves `.json` has a PNG) | yes |
| C12 | `check_viewer.sh` + `viewer_harness.gd` `check()` (pikachu Idle and Attack each show every frame) | yes - drives the script, not the scene; the scene is only covered by the walk line |
| C13 | `check_boot.sh` (600 frames, rc 0, zero `SCRIPT ERROR`/`Parse Error`) | yes - does not assert the menu state was reached |
| C14 | walk: `check_walk.sh` + `walk_harness.gd` (title, NEW GAME, intro skipped, Overworld scene, player not at origin); `**Walked:**` line present | yes |
| C15 | `check_userdir.sh` (custom user dir set in `project.godot`; file list with mtime and size of the real folder before and after a 120-frame run) | yes - headless boot only, not a new game run |
| C16 | `check_privacy.sh` `analytics` (grep for `http(s)://...mixpanel/ts.net`, `jetson-xavier`, `dpk_`; `analytics.json` is `{}`; lock markers) | no - the criterion says no `mixpanel` string, the test only matches scheme-prefixed URLs |
| C17 | `check_privacy.sh` `discord` (addon absent, marker `set_process(false) # PBA_PRIVACY` in the script) | no - text marker only, no behaviour is run (C18 has a harness, C17 has none) |
| C18 | `check_privacy.sh` `network` + `network_harness.gd` (4 non-trade kinds refused with `http`, tower, daily, gift, league answer offline, whitelist of HTTP users) | yes |
| C19 | `check_git.sh` `remote` (`git remote -v` empty) | yes |
| C20 | `check_git.sh` `ignore` (`grep -qx` for `assets/` and `.godot/`) | yes |

## Findings

| Finding | Evidence | Fix | Closed |
| --- | --- | --- | --- |
| C16 passes with a `mixpanel` host written without `http(s)://` or built by concatenation | Probe on a copy: `"api-eu.mixpanel.com/track"` in `scripts/x.gd` and `"https://" + "api.mixpanel.com"` both gave `PASS analytics`; the scheme-prefixed form fails. The regex needs `https?://` before `mixpanel`. The tree itself has `MIXPANEL_ONLY` in `scripts/analytics.gd:30`, so the C16 wording "no `mixpanel` string" is not literally true either | grep case-insensitively for `mixpanel` host forms (`[a-z.-]*mixpanel\.com`) in `scripts/` and `data/`, excluding the `MIXPANEL_ONLY` identifier; or reword C16 to "no analytics URL" | 74e3df5 - C16 now matches mixpanel.com hosts without a scheme; probe with a scheme-less URL fails |
| C8 only proves the list is in the report, not that the list is complete | `check_scripts.sh` `listed` iterates `tools/corrected_scripts.txt`; a script corrected but left off that list is not caught | compare against the real diff of recovered vs corrected scripts (e.g. each script touched in git history since recovery), or compare the list with `_mods/decompiled/` | 74e3df5 - C8 compares the list with scripts changed since recovery; an unlisted change fails |
| C17 is a marker grep, not behaviour | `check_privacy.sh` `discord` greps `set_process(false) # PBA_PRIVACY`; leaving the marker while calling the addon would pass | extend the harness to load `discord_presence.gd` and assert it opens nothing and no `.gdextension` loads | 74e3df5 - C17 runs DiscordPresence headless and asserts it is not processing |

Probed: C3 `species` on a copy tree (153 folders; one extra folder without `anims.json` fails with `without_pmd=[egg sp5]`) and C16 `analytics` on a copy (scheme-prefixed mixpanel URL in `scripts/` and in `data/` fails, scheme-less and concatenated forms pass). Nothing was written to the project tree or the save folder.
