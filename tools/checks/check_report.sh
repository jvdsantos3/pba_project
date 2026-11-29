#!/usr/bin/env bash
# RECON-01 AC4 / RECON-02 edge case. usage: check_report.sh [unconverted|version|all]
source "$(dirname "$0")/env.sh"
R="$PROJECT_DIR/RECOVERY_REPORT.md"; LOG="$PROJECT_DIR/gdre_export.log"
exists() { [ -f "$R" ] || { echo "FAIL report: RECOVERY_REPORT.md missing"; return 1; }; }
unconverted() {
  exists || return 1
  local f ok=0
  for f in $(grep -E '^\* res://' "$LOG" | sed 's/^\* //'); do grep -qF "$f" "$R" || { echo "FAIL unconverted: $f not in report"; ok=1; }; done
  if ! grep -qE '^\* res://' "$LOG"; then grep -qx 'none' <(sed -n '/## Unconverted files/,/^## /p' "$R") || { echo "FAIL unconverted: no 'none'"; ok=1; }; fi
  [ $ok -eq 0 ] && echo "PASS unconverted: report lists every unconverted file ($(grep -cE '^\* res://' "$LOG"))"; return $ok
}
version() {
  exists || return 1
  grep -q 'Godot 4.7.2' "$R" && grep -q '4.7.1' "$R" && echo "PASS version: report records Godot 4.7.2 against 4.7.1" || { echo "FAIL version: missing"; return 1; }
}
fail=0
case "${1:-all}" in
  unconverted|version) "$1" ;;
  all) unconverted || fail=1; version || fail=1; [ -f "$R" ] && grep -q '^## Unconverted files' "$R" && echo "PASS sections: report has Unconverted files section" || { echo "FAIL sections"; fail=1; }; exit $fail ;;
  *) echo "usage: check_report.sh [unconverted|version]"; exit 2 ;;
esac
