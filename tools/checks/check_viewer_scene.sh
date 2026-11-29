#!/usr/bin/env bash
# RECON-03 AC4: the viewer scene loads and the selector/buttons drive Idle and Attack for pikachu.
source "$(dirname "$0")/env.sh"
out="$("$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" --script res://tools/checks/scene_harness.gd 2>&1)"; rc=$?
exp=$'scene species pikachu playing Idle\nscene playing Attack\nscene playing Idle'
got="$(echo "$out" | grep '^scene ')"
if [ "$rc" -eq 0 ] && [ "$got" = "$exp" ] && ! echo "$out" | grep -qE 'SCRIPT ERROR|^ERROR'; then echo "PASS viewer-scene: pikachu Idle -> Attack -> Idle via the scene's controls"; else echo "FAIL viewer-scene rc=$rc"; echo "$out" | tail -8; exit 1; fi
