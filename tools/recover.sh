#!/usr/bin/env bash
# RECON-01: recover the Godot project from the original package.
# usage: recover.sh [original.pck] [output dir]
# Refuses when the output dir holds anything besides .git, .gitignore, .specs and tools.
source "$(dirname "$0")/checks/env.sh"
PCK="${1:-$ORIGINAL_PCK}"
OUT="${2:-$PROJECT_DIR}"
[ -d "$OUT" ] || { echo "recover: output dir does not exist: $OUT" >&2; exit 1; }
extra="$(ls -A "$OUT" | grep -vxE '\.git|\.gitignore|\.specs|tools' || true)"
if [ -n "$extra" ]; then
  echo "recover: refusing, $OUT already holds: $(echo $extra | tr '\n' ' ')" >&2
  exit 1
fi
[ -f "$PCK" ] || { echo "recover: package not found: $PCK" >&2; exit 1; }
[ -x "$GDRE" ] || { echo "recover: gdre_tools not found: $GDRE" >&2; exit 1; }
"$GDRE" --headless --recover="$PCK" --output="$OUT" 2>&1 | tee "$OUT/tools/recover.log"
exit "${PIPESTATUS[0]}"
