#!/usr/bin/env bash
# Pallet Town is translated: every text has an entry (coverage) and the dialog fills names after translating (runtime).
source "$(dirname "$0")/env.sh"
PY="${PBA_PYTHON:-$HOME/AppData/Local/Programs/Python/Python312/python.exe}"
cov="$(PYTHONIOENCODING=utf-8 "$PY" "$(dirname "$0")/pallet_text_check.py" 2>&1)" || { echo "FAIL pallet-text coverage"; echo "$cov"; exit 1; }
out="$("$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" res://tools/checks/pallet_harness.tscn 2>&1 | grep '^PAL ')"
if echo "$out" | grep -q '^PAL done failed=0' && ! echo "$out" | grep -q '^PAL FAIL'; then
  echo "PASS pallet-text: $(echo "$cov" | head -1); runtime: $(echo "$out" | grep -c '^PAL ok') checks"
else
  echo "FAIL pallet-text runtime"; echo "$out"; exit 1
fi
