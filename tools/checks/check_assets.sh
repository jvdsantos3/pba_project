#!/usr/bin/env bash
# RECON-03 AC1-3. usage: check_assets.sh [species|vfx|all]
source "$(dirname "$0")/env.sh"
cd "$PROJECT_DIR" || exit 2
species() {
  local files n; files="$(find assets/pokemon -path '*/pmd/*-Anim.png')"
  n="$(echo "$files" | grep -c .)"
  local res; res="$(echo "$files" | tr '\n' '\0' | xargs -0 perl tools/checks/png_headers.pl)" || { echo "FAIL species: $res" | head -5; return 1; }
  local missing=0 d
  for d in assets/pokemon/*/pmd; do ls "$d"/*-Anim.png >/dev/null 2>&1 || { echo "  no anims in $d"; missing=1; }; done
  perl tools/checks/png_headers.pl assets/pokemon/pikachu/pmd/Idle-Anim.png >/dev/null || { echo "FAIL species: pikachu Idle-Anim.png is not a PNG"; return 1; }
  [ $missing -eq 0 ] && echo "PASS species: $n pmd/*-Anim.png files are valid PNGs; pikachu Idle-Anim.png ok" || return 1
}
vfx() {
  local n; n="$(find assets/vfx/pmd -type f -name '*.png' | wc -l)"
  [ "$n" -eq 180 ] || { echo "FAIL vfx: assets/vfx/pmd has $n PNGs, want 180"; return 1; }
  find assets/vfx/pmd -type f -name '*.png' -print0 | xargs -0 perl tools/checks/png_headers.pl >/dev/null || { echo "FAIL vfx: invalid PNG in assets/vfx/pmd"; return 1; }
  local j bad=0
  for j in assets/vfx/moves/*.json; do [ -f "${j%.json}.png" ] || { echo "  $j has no PNG"; bad=1; }; done
  [ "$(ls assets/vfx/moves/*.json | wc -l)" -ge 1 ] || bad=1
  perl tools/checks/png_headers.pl assets/vfx/moves/*.png >/dev/null || bad=1
  [ $bad -eq 0 ] && echo "PASS vfx: 180 PNGs in assets/vfx/pmd; every flipbook .json in assets/vfx/moves has a valid PNG" || { echo "FAIL vfx: moves flipbooks"; return 1; }
}
case "${1:-all}" in
  species|vfx) "$1" ;;
  all) f=0; species || f=1; vfx || f=1; exit $f ;;
  *) echo "usage: check_assets.sh [species|vfx]"; exit 2 ;;
esac
