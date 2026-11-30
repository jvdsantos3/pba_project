# AGENTS.md

Guide for people and AI agents working on **Pokémon Sky Guardians**, the editable Godot project recovered from
Pokémon Battle Advanced v0.6.2a. Language of the project: Portuguese (pt-BR) for conversation, commits and docs;
code identifiers in English, as in the game. Read this before changing anything.

## What this is

A real-time 3D (HD-2D) Pokémon game made with **Godot 4.7** (recovered with GDRE Tools from the exported
package; edited with Godot 4.7.2). It is a private, non-commercial fan project.

- Project folder: `C:\dev\pba_project` (outside OneDrive on purpose; assets are large).
- The original game and its mod repository live in `C:\Users\<user>\OneDrive\Documentos\sky-guardians` and are
  **read-only** here: never edit the original `.pck`, never touch the player's real saves.
- Git: local repository, no remote. Assets (`assets/`, `*.png`, `.godot/`, DLLs) are not versioned.

## How to start the game (game preview in Godot)

Godot 4.7.2 is installed with winget. The `godot` command may **not** be on the PATH (winget only creates the
alias with administrator rights), so use one of these:

1. **From the editor (the usual way)**
   - Open the editor: double-click `tools\open_editor.cmd`, or in a terminal:
     `& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64.exe" --path C:\dev\pba_project -e`
   - The first open imports the assets (a few minutes). Close other Godot windows on the same project first.
   - Press **F5** to run the game (preview). **F6** runs only the open scene. **F8** stops.
2. **Straight into the game, without the editor** (same exe, no `-e`):
   `& "<path to Godot_v4.7.2-stable_win64.exe>" --path C:\dev\pba_project`
3. **Headless / scripted** use the console exe (`Godot_v4.7.2-stable_win64_console.exe`) with `--headless`; the
   checks in `tools/checks/` resolve it for you through `tools/checks/env.sh`.

What you see: engine splash (`splash.png`) → "Ares Games presents" → title screen (animated sunset) → save
menu. Choose **NEW GAME** in a slot; the intro can be skipped with the back key; the player appears in Pallet Town.

The run uses its **own save folder**, `%APPDATA%\Godot\app_userdata\PBA_dev` (set in `project.godot`), so the real
game's saves are never read or written. To start clean, delete `%APPDATA%\PBA_dev\save.json`.
The debug text at the top-left of the window only exists when running from the editor.

## Layout

| Path | What |
|---|---|
| `scripts/` | GDScript (decompiled by GDRE; our changes are listed in `RECOVERY_REPORT.md`) |
| `scenes/` | Scenes; zones in `scenes/world/zones/`, interiors in `scenes/interiors/` |
| `data/` | JSON data: `species.json`, `moves.json`, `world.json`, maps in `data/maps/`, texts in `data/i18n/` |
| `assets/` | Sprites, models, audio (not in git). `assets/pokemon/<species>/pmd/` are the PMD animation sheets; `assets/title/` the title art |
| `art/` | Python scripts that generate our art (icon, splash, title background and logo). Run with `python art/<script>.py` |
| `tools/` | `recover.sh`, `report.sh`, `apply_privacy.sh`, `open_editor.cmd` and `tools/checks/` |
| `docs/maps.md` | How the maps work |
| `.specs/` | Specs and tasks of the spec-driven features |

## Languages

`Settings.language` (Options → LANGUAGE) selects English or Português (BR). The English text written in the
scripts is the translation key; translations live in `data/i18n/pt_BR.json`. Add lines there to translate more.

## Checks (run before committing)

Git Bash, from the project folder. Close the editor first (it can lock the import).

```
bash tools/checks/run_all.sh          # every headless check
bash tools/checks/check_walk.sh       # windowed: menu → new game → first map (needs a GPU)
```

Individual checks: `check_import.sh`, `check_scripts.sh`, `check_boot.sh`, `check_title_sky.sh`,
`check_options_fit.sh`, `check_privacy.sh`, `check_assets.sh`, `check_git.sh`.

## Rules that must not be broken

1. **Privacy: no analytics, no new network.** Analytics, Discord, Battle/Daily Tower, gifts and the online league
   are switched off; the **only** allowed connection is the Cable Club trade. `check_privacy.sh` enforces it.
2. **Never touch the real saves** (`%APPDATA%\Godot\app_userdata\Pokémon Battle Advanced\`). The project uses
   `PBA_dev`.
3. **Never commit secrets, personal data or third-party assets.** `data/analytics.json` is `{}` on purpose.
4. **Never reintroduce Patreon, Discord or Daigan references** (the studio is "Ares Games").
5. **Every script you change goes into `tools/corrected_scripts.txt`** (`path | reason`), then run
   `bash tools/report.sh`; `check_scripts.sh` fails otherwise.
6. **Do not weaken a check to make it pass.** Fix the code, or ask.

## Working notes

- Python 3.12 (winget) is available for `art/` scripts and the skill's gates; Pillow is installed.
- Tools installed for editing: Godot 4.7.2, GDRE Tools (`gdre_tools`), `gdtoolkit` (`gdlint`, `gdformat`),
  Pixelorama, Beckett Lite (MCP plugin inside the editor, listens on 127.0.0.1 only).
- Shell: use Git Bash for the scripts; PowerShell for starting Godot.
