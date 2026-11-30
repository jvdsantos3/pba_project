#!/usr/bin/env bash
# Seafoam floors (feature seafoam-floors): prints every harness line, fails on any "SEA FAIL".
source "$(dirname "$0")/env.sh"
out="$(timeout 900 "$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" res://tools/checks/seafoam_harness.tscn 2>&1 | grep '^SEA ')"
echo "$out"
if echo "$out" | grep -q '^SEA FAIL' || ! echo "$out" | grep -q '^SEA done failed=0'; then echo "FAIL seafoam"; exit 1; fi
echo "PASS seafoam: $(echo "$out" | grep -c '^SEA ok') cases"
