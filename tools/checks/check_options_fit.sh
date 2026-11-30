#!/usr/bin/env bash
# The options window must fit on screen (a new row once pushed it past the top and bottom).
source "$(dirname "$0")/env.sh"
out="$("$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" res://tools/checks/options_harness.tscn 2>&1 | grep '^OPTIONS')"
top="$(echo "$out" | sed -n 's/.* top=\([-0-9.]*\) .*/\1/p')"
bottom="$(echo "$out" | sed -n 's/.* bottom=\([-0-9.]*\) .*/\1/p')"
# the game draws on a 720 px high canvas; leave room for the title tab above the window
if [ -n "$top" ] && awk "BEGIN{exit !($bottom - $top <= 690)}"; then
  echo "PASS options-fit: window is $(awk "BEGIN{print $bottom - $top}") px high (limit 690 of 720)"
else
  echo "FAIL options-fit: $out"; exit 1
fi
