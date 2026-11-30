#!/usr/bin/env bash
# Deleting a saved game from the title screen (hermetic: works on copies in user://harness/).
source "$(dirname "$0")/env.sh"
out="$("$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" res://tools/checks/delete_harness.tscn 2>&1 | grep '^DEL ')"
oks="$(echo "$out" | grep -c '^DEL ok')"
if [ "$oks" -eq 7 ] && ! echo "$out" | grep -q '^DEL FAIL'; then echo "PASS delete-save: $oks steps (confirm, NO keeps, YES deletes only that slot, empty slot ignored)"; else echo "FAIL delete-save"; echo "$out"; exit 1; fi
