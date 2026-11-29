#!/usr/bin/env bash
# RECON-01 checks. usage: check_recovery.sh [project_godot|untouched|species|nonempty|all]
source "$(dirname "$0")/env.sh"
project_godot() { [ -f "$PROJECT_DIR/project.godot" ] && echo "PASS project_godot: project.godot exists" || { echo "FAIL project_godot: missing"; return 1; }; }
untouched() {
  local want got
  want="$(tr -d '\r\n' < "$PROJECT_DIR/tools/checks/original.sha256")"
  got="$(sha256sum "$ORIGINAL_PCK" | awk '{print $1}')"
  [ "$want" = "$got" ] || { echo "FAIL untouched: original package hash changed"; return 1; }
  [ -z "$(git -C "$MODS_DIR" status --porcelain)" ] || { echo "FAIL untouched: _mods has changes"; return 1; }
  echo "PASS untouched: original package hash and _mods unchanged"
}
species() {
  local ow=0 pmd=0 nopmd="" d name
  for d in "$PROJECT_DIR"/assets/pokemon/*/; do
    name="$(basename "$d")"
    [ -f "$d/overworld.png" ] && ow=$((ow+1))
    if [ -f "$d/pmd/anims.json" ]; then pmd=$((pmd+1)); else nopmd="$nopmd $name"; fi
  done
  nopmd="$(echo $nopmd)"
  if [ "$ow" -eq 153 ] && [ "$pmd" -eq 152 ] && [ "$nopmd" = "egg" ]; then
    echo "PASS species: 153 overworld.png, 152 pmd/anims.json, only egg without pmd"
  else
    echo "FAIL species: overworld=$ow pmd=$pmd without_pmd=[$nopmd]"; return 1
  fi
}
nonempty() {
  local t; t="$(mktemp -d)"; echo stray > "$t/stray.txt"
  if bash "$PROJECT_DIR/tools/recover.sh" "$ORIGINAL_PCK" "$t" >/dev/null 2>&1; then rc=0; else rc=$?; fi
  local left; left="$(ls -A "$t")"; rm -rf "$t"
  [ "$rc" -ne 0 ] && [ "$left" = "stray.txt" ] && echo "PASS nonempty: refused and wrote nothing" || { echo "FAIL nonempty: rc=$rc left=$left"; return 1; }
}
fail=0
case "${1:-all}" in
  project_godot|untouched|species|nonempty) "$1" ;;
  all) for f in project_godot untouched species nonempty; do $f || fail=1; done; exit $fail ;;
  *) echo "usage: check_recovery.sh [project_godot|untouched|species|nonempty]"; exit 2 ;;
esac
