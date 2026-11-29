#!/usr/bin/env bash
# RECON-02 AC1: headless import exits 0 and prints no ERROR lines.
source "$(dirname "$0")/env.sh"
out="$(mktemp)"
"$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" --import > "$out" 2>&1
rc=$?
errs="$(grep -cE '(^|[^A-Z_])ERROR' "$out")"
if [ "$rc" -eq 0 ] && [ "$errs" -eq 0 ]; then echo "PASS import: exit 0, 0 ERROR lines"; rm -f "$out"; exit 0; fi
echo "FAIL import: exit=$rc errors=$errs (log: $out)"; grep -E 'ERROR' "$out" | sort | uniq -c | sort -rn | head -20; exit 1
