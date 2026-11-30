#!/usr/bin/env bash
# Menu translations: every entry of pt_BR.json keeps its placeholders, and a sample resolves at runtime.
source "$(dirname "$0")/env.sh"
PY="${PBA_PYTHON:-$HOME/AppData/Local/Programs/Python/Python312/python.exe}"
a="$(PYTHONIOENCODING=utf-8 "$PY" "$(dirname "$0")/i18n_check.py" 2>&1)" || { echo "FAIL menus-text"; echo "$a"; exit 1; }
b="$("$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" res://tools/checks/menus_text_harness.tscn 2>&1 | grep '^MTX')"
if echo "$b" | grep -q '^MTX done failed=0'; then echo "PASS menus-text: $a; $(echo "$b" | grep done)"; else echo "FAIL menus-text"; echo "$b"; exit 1; fi
