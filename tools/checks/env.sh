# Shared paths for tools/ and tools/checks/. Source this file.
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GAME_DIR="${PBA_GAME_DIR:-$HOME/OneDrive/Documentos/sky-guardians}"
ORIGINAL_PCK="${PBA_ORIGINAL_PCK:-$GAME_DIR/PokemonBattleAdvanced.pck.original-0.6.2a}"
MODS_DIR="${PBA_MODS_DIR:-$GAME_DIR/_mods}"
_pkg() { ls -d "$LOCALAPPDATA"/Microsoft/WinGet/Packages/"$1"* 2>/dev/null | head -1; }
GDRE="${PBA_GDRE:-$(_pkg GDRETools)/gdre_tools.exe}"
GODOT="${PBA_GODOT:-$(ls "$(_pkg GodotEngine.GodotEngine)"/Godot_v*_win64_console.exe 2>/dev/null | head -1)}"
