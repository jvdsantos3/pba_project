#!/usr/bin/env bash
# Title sky: rare flyers (legendary birds, Dragonite) never two at once, not at the start, never the
# same one twice in a row; Dragonair is not in the flock.
source "$(dirname "$0")/env.sh"
out="$("$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" --script res://tools/checks/title_sky_harness.gd 2>&1)"
echo "$out" | grep -q 'SCRIPT ERROR' && { echo "FAIL title-sky: script error"; exit 1; }
max="$(echo "$out" | sed -n 's/.*max_rare_on_screen=\([0-9]*\).*/\1/p')"
first="$(echo "$out" | sed -n 's/.*first_rare=\([0-9.]*\) .*/\1/p')"
spawns="$(echo "$out" | sed -n 's/^SKY rare_spawns=\[\(.*\)\]/\1/p' | tr -d '" ' | tr ',' '\n' | sed 's/@.*//')"
repeat="$(echo "$spawns" | uniq -d | head -1)"
order_ok=false; echo "$out" | grep -q 'hero_above_flyers=true hero_below_near_clouds=true' && order_ok=true
if [ "$order_ok" = true ] && [ "$max" = "1" ] && awk "BEGIN{exit !($first >= 12)}" && [ -z "$repeat" ] && ! echo "$out" | grep -q dragonair; then
  echo "PASS title-sky: at most 1 rare on screen, first after ${first}s, no rare twice in a row, no Dragonair; Dragonite above every flyer, behind the near clouds"
else
  echo "FAIL title-sky: max=$max first=$first repeat=$repeat"; echo "$out" | grep '^SKY'; exit 1
fi
