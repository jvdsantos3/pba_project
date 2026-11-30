#!/usr/bin/env bash
# Runs every check of the project-reconstruction feature (headless ones; check_walk.sh needs a window).
cd "$(dirname "$0")" || exit 2
fail=0
for c in check_git check_recovery check_report check_userdir check_import check_scripts check_assets check_viewer check_viewer_scene check_privacy check_boot check_title_sky check_options_fit check_oak_text check_delete_save check_pallet_text check_menus_text check_legendary check_seafoam; do
  echo "== $c"; bash "$c.sh" || fail=1
done
exit $fail
