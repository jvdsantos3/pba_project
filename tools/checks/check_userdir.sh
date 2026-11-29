#!/usr/bin/env bash
# RECON-04 AC3: the project uses its own user dir and a run leaves the real save folder untouched.
source "$(dirname "$0")/env.sh"
REAL="$APPDATA/Godot/app_userdata/Pokémon Battle Advanced"
snap() { [ -d "$REAL" ] && (cd "$REAL" && find . -type f -printf '%p %T@ %s\n' | sort) || echo "(absent)"; }
grep -qE '^config/use_custom_user_dir=true' "$PROJECT_DIR/project.godot" && \
grep -qE '^config/custom_user_dir_name="PBA_dev"' "$PROJECT_DIR/project.godot" \
  && echo "PASS userdir-config: project.godot sets custom user dir PBA_dev" || { echo "FAIL userdir-config: missing in project.godot"; exit 1; }
before="$(snap)"
"$GODOT" --headless --path "$(cygpath -w "$PROJECT_DIR")" --quit-after 120 >/dev/null 2>&1
after="$(snap)"
[ "$before" = "$after" ] && echo "PASS userdir-untouched: real save folder unchanged after a run" || { echo "FAIL userdir-untouched: real save folder changed"; exit 1; }
