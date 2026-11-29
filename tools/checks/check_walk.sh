#!/usr/bin/env bash
# RECON-04 AC2 (windowed, needs a GPU): F5 flow - title, NEW GAME, intro skipped, first overworld map with the player placed.
# usage: check_walk.sh [screenshot dir]
source "$(dirname "$0")/env.sh"
shots="${1:-$(cygpath -m "$TEMP")/pba_walk}"
out="$("$GODOT" --path "$(cygpath -w "$PROJECT_DIR")" res://tools/checks/walk_harness.tscn -- --shots "$shots" 2>&1)"; rc=$?
echo "$out" | grep -E '^walk'
echo "$out" | grep -q '^walk ok: first overworld map loaded' && [ "$rc" -eq 0 ] && echo "PASS walk: screenshots in $shots" || { echo "FAIL walk rc=$rc"; exit 1; }
