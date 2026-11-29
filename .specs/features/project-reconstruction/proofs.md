# project-reconstruction proofs

**HEAD**: b6a101a
**Tree**: dirty - tools/checks/network_harness.gd.uid
**Shell**: C:/Program Files/Git\bin\bash.exe
**Result**: 20 pass, 0 fail

| Check | Proof | Result |
| --- | --- | --- |
| C1 | `bash tools/checks/check_recovery.sh project_godot` | pass |
| C2 | `bash tools/checks/check_recovery.sh untouched` | pass |
| C3 | `bash tools/checks/check_recovery.sh species` | pass |
| C4 | `bash tools/checks/check_report.sh unconverted` | pass |
| C5 | `bash tools/checks/check_recovery.sh nonempty` | pass |
| C6 | `bash tools/checks/check_import.sh` | pass |
| C7 | `bash tools/checks/check_scripts.sh parse` | pass |
| C8 | `bash tools/checks/check_scripts.sh listed` | pass |
| C9 | `bash tools/checks/check_report.sh version` | pass |
| C10 | `bash tools/checks/check_assets.sh species` | pass |
| C11 | `bash tools/checks/check_assets.sh vfx` | pass |
| C12 | `bash tools/checks/check_viewer.sh` | pass |
| C13 | `bash tools/checks/check_boot.sh` | pass |
| C14 | `walk - from F5 in the editor, the menu shows, a new game starts and the first overworld map loads` | pass (Walked) |
| C15 | `bash tools/checks/check_userdir.sh` | pass |
| C16 | `bash tools/checks/check_privacy.sh analytics` | pass |
| C17 | `bash tools/checks/check_privacy.sh discord` | pass |
| C18 | `bash tools/checks/check_privacy.sh network` | pass |
| C19 | `bash tools/checks/check_git.sh remote` | pass |
| C20 | `bash tools/checks/check_git.sh ignore` | pass |

## Output

`bash tools/checks/check_recovery.sh project_godot` - exit 0

```
PASS project_godot: project.godot exists
```

`bash tools/checks/check_recovery.sh untouched` - exit 0

```
PASS untouched: original package hash and _mods unchanged
```

`bash tools/checks/check_recovery.sh species` - exit 0

```
PASS species: 153 overworld.png, 152 pmd/anims.json, only egg without pmd
```

`bash tools/checks/check_report.sh unconverted` - exit 0

```
PASS unconverted: report lists every unconverted file (1)
```

`bash tools/checks/check_recovery.sh nonempty` - exit 0

```
PASS nonempty: refused and wrote nothing
```

`bash tools/checks/check_import.sh` - exit 0

```
PASS import: exit 0, 0 ERROR lines
```

`bash tools/checks/check_scripts.sh parse` - exit 0

```
PASS parse: SCRIPTS_CHECKED 552 with 0 parse errors
```

`bash tools/checks/check_scripts.sh listed` - exit 0

```
PASS listed: every corrected script (3) is in the report
```

`bash tools/checks/check_report.sh version` - exit 0

```
PASS version: report records Godot 4.7.2 against 4.7.1
```

`bash tools/checks/check_assets.sh species` - exit 0

```
PASS species: 2427 pmd/*-Anim.png files are valid PNGs; pikachu Idle-Anim.png ok
```

`bash tools/checks/check_assets.sh vfx` - exit 0

```
PASS vfx: 180 PNGs in assets/vfx/pmd; every flipbook .json in assets/vfx/moves has a valid PNG
```

`bash tools/checks/check_viewer.sh` - exit 0

```
viewer ok pikachu Idle Attack
PASS fallback: every species with pmd has Attack
```

`bash tools/checks/check_boot.sh` - exit 0

```
PASS boot: main scene ran 600 frames with 0 SCRIPT ERROR lines
```

`bash tools/checks/check_userdir.sh` - exit 0

```
PASS userdir-config: project.godot sets custom user dir PBA_dev
PASS userdir-untouched: real save folder unchanged after a run
```

`bash tools/checks/check_privacy.sh analytics` - exit 0

```
PASS analytics: no Mixpanel or personal endpoint; analytics and Duckpanel locked off
```

`bash tools/checks/check_privacy.sh discord` - exit 0

```
PASS discord: addon removed and discord_presence.gd offline
```

`bash tools/checks/check_privacy.sh network` - exit 0

```
PASS network: trade-only net.gd; tower, daily upload, gift and league offline (markers and behaviour)
```

`bash tools/checks/check_git.sh remote` - exit 0

```
PASS remote: no remote configured
```

`bash tools/checks/check_git.sh ignore` - exit 0

```
PASS ignore: .gitignore excludes assets/ and .godot/
```
