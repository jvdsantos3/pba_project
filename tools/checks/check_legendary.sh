#!/usr/bin/env bash
# Legendary encounters (Articuno, Moltres, Mewtwo, Mew): prints every harness line, fails on any "LEG FAIL".
source "$(dirname "$0")/env.sh"
out="$(timeout 600 "$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" res://tools/checks/legendary_harness.tscn 2>&1 | grep '^LEG ')"
echo "$out"
if echo "$out" | grep -q '^LEG FAIL' || ! echo "$out" | grep -q '^LEG done failed=0'; then echo "FAIL legendary"; exit 1; fi
echo "PASS legendary: $(echo "$out" | grep -c '^LEG ok') cases"
