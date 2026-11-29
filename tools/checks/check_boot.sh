#!/usr/bin/env bash
# RECON-04 AC1: the main scene boots headless with no SCRIPT ERROR.
source "$(dirname "$0")/env.sh"
out="$(mktemp)"
"$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" --quit-after 600 > "$out" 2>&1; rc=$?
n="$(grep -cE 'SCRIPT ERROR|Parse Error' "$out")"
if [ "$rc" -eq 0 ] && [ "$n" -eq 0 ] && grep -q 'Godot Engine' "$out"; then echo "PASS boot: main scene ran 600 frames with 0 SCRIPT ERROR lines"; rm -f "$out"; exit 0; fi
echo "FAIL boot: rc=$rc, $n SCRIPT ERROR lines (log: $out)"; grep -E 'SCRIPT ERROR|Parse Error' -A2 "$out" | head -20; exit 1
