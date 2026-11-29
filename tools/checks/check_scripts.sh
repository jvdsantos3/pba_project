#!/usr/bin/env bash
# RECON-02 AC2/AC3. usage: check_scripts.sh [parse|listed|all]
source "$(dirname "$0")/env.sh"
parse() {
  local out errs fails rc; out="$(mktemp)"
  "$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" res://tools/checks/scripts_loader.tscn --quit-after 3000 > "$out" 2>&1; rc=$?
  errs="$(grep -cE 'SCRIPT ERROR|Parse Error' "$out")"; fails="$(grep -c '^SCRIPT_FAIL' "$out")"
  if [ "$rc" -eq 0 ] && [ "$errs" -eq 0 ] && [ "$fails" -eq 0 ] && grep -q '^SCRIPTS_CHECKED' "$out"; then
    echo "PASS parse: $(grep '^SCRIPTS_CHECKED' "$out") with 0 parse errors"; rm -f "$out"; return 0
  fi
  echo "FAIL parse: rc=$rc, $errs error lines, $fails failed scripts (log: $out)"; grep -E 'SCRIPT_FAIL|Parse Error' "$out" | sort -u | head -30; return 1
}
listed() {
  local f missing=0 R="$PROJECT_DIR/RECOVERY_REPORT.md"
  [ -f "$R" ] || { echo "FAIL listed: report missing"; return 1; }
  [ -f "$PROJECT_DIR/tools/corrected_scripts.txt" ] || { echo "FAIL listed: tools/corrected_scripts.txt missing"; return 1; }
  while IFS= read -r line; do f="${line%% | *}"; [ -z "$f" ] && continue; grep -qF "$f" "$R" || { echo "FAIL listed: $f not in report"; missing=1; }; done < "$PROJECT_DIR/tools/corrected_scripts.txt"
  # completeness: every .gd/addon change since the recovery commit that is not a privacy edit must be on the list
  local base changed; base="$(git -C "$PROJECT_DIR" log --format=%H --grep='recover the Godot project' | tail -1)"
  [ -n "$base" ] || { echo "FAIL listed: recovery commit not found"; return 1; }
  while IFS= read -r path; do
    case "$path" in tools/*|.specs/*) continue;; esac
    [ -f "$PROJECT_DIR/$path" ] && grep -q 'PBA_PRIVACY' "$PROJECT_DIR/$path" && continue
    case "$path" in scripts/analytics.gd|scripts/ui/options_screen.gd|scripts/net/net.gd|scripts/ui/cable_club/cable_club_panel.gd) continue;; esac
    local hit=0 entry; while IFS= read -r line; do entry="${line%% | *}"; [[ "res://$path" == "$entry"* ]] && hit=1; done < "$PROJECT_DIR/tools/corrected_scripts.txt"
    [ $hit -eq 1 ] || { echo "FAIL listed: $path changed since recovery but is not in corrected_scripts.txt"; missing=1; }
  done < <(git -C "$PROJECT_DIR" diff --name-only "$base" -- scripts addons/duckpanel addons/discord-rpc-gd)
  [ $missing -eq 0 ] && echo "PASS listed: every corrected script ($(grep -c . "$PROJECT_DIR/tools/corrected_scripts.txt")) is in the report"; return $missing
}
case "${1:-all}" in
  parse|listed) "$1" ;;
  all) f=0; parse || f=1; listed || f=1; exit $f ;;
  *) echo "usage: check_scripts.sh [parse|listed]"; exit 2 ;;
esac
