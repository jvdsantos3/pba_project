#!/usr/bin/env bash
# RECON-03 AC4. Runs the sprite viewer self-test headless.
source "$(dirname "$0")/env.sh"
P="$(cygpath -w "$PROJECT_DIR")"
out="$("$GODOT" --headless --path "$P" --script res://tools/checks/viewer_harness.gd -- pikachu 2>&1)"; rc=$?
echo "$out" | grep -q '^viewer ok pikachu Idle Attack$' && [ "$rc" -eq 0 ] && echo "viewer ok pikachu Idle Attack" || { echo "FAIL viewer pikachu: rc=$rc"; echo "$out" | tail -5; exit 1; }
# a species without Attack must print a clear message, not crash
sp="$(for d in "$PROJECT_DIR"/assets/pokemon/*/pmd; do [ -f "$d/Attack-Anim.png" ] || echo "$(basename "$(dirname "$d")")"; done | head -1)"
if [ -n "$sp" ]; then
  out="$("$GODOT" --headless --path "$P" --script res://tools/checks/viewer_harness.gd -- "$sp" 2>&1)"
  echo "$out" | grep -qE "^viewer (ok|: )$sp" && echo "PASS fallback: $sp handled" || { echo "FAIL fallback for $sp"; echo "$out" | tail -3; exit 1; }
else echo "PASS fallback: every species with pmd has Attack"; fi
