#!/usr/bin/env bash
# RECON-01/02: write RECOVERY_REPORT.md from the recovery log.
# Everything after the "<!-- manual sections -->" line is kept as written by hand.
source "$(dirname "$0")/checks/env.sh"
LOG="$PROJECT_DIR/gdre_export.log"
REPORT="$PROJECT_DIR/RECOVERY_REPORT.md"
[ -f "$LOG" ] || { echo "report: $LOG not found (run tools/recover.sh first)" >&2; exit 1; }
manual=""
[ -f "$REPORT" ] && manual="$(sed -n '/<!-- manual sections -->/,$p' "$REPORT")"
corrected="$(awk -F ' [|] ' 'NF>=2 {printf "- `%s`: %s\n", $1, $2}' "$PROJECT_DIR/tools/corrected_scripts.txt" 2>/dev/null)"
[ -n "$corrected" ] || corrected="none"
howto=""
[ -n "$manual" ] && howto="$(sed -n '/^## How to run/,$p' "$REPORT")"
failed="$(grep -E '^\* res://' "$LOG" | sed -E 's/^\* /- `/; s/$/`/')"
[ -n "$failed" ] || failed="none"
{
  echo "# Recovery report"
  echo
  echo "Recovered from \`PokemonBattleAdvanced.pck.original-0.6.2a\` with GDRE Tools $("$GDRE" --headless --version 2>/dev/null | grep -oE 'v?[0-9]+\.[0-9]+\.[0-9]+' | head -1)."
  echo
  echo "## Versions"
  echo
  echo "- The project was exported with Godot 4.7.1 (GDRE: \"Use Godot editor version 4.7.1\")."
  echo "- It is opened with Godot 4.7.2, the closest stable release on winget. The minor-version mismatch is accepted."
  echo
  echo "## Export totals (from GDRE)"
  echo
  echo '```'
  sed -n '/^Totals:/,/^Failed conversions:  /p' "$LOG" | grep -E ':\s+[0-9]+' 
  echo '```'
  echo
  echo "## Unconverted files"
  echo
  echo "$failed"
  echo
  echo "## Corrected scripts"
  echo
  echo "$corrected"
  echo
  echo "<!-- manual sections -->"
  echo
  [ -n "$howto" ] && echo "$howto"
} > "$REPORT"
echo "report: wrote $REPORT"
