#!/usr/bin/env bash
# RECON-05 AC4/AC5: local repo, no remote; .gitignore excludes assets/ and .godot/
cd "$(dirname "$0")/../.." || exit 2
fail=0
remote() {
  [ -d .git ] || { echo "FAIL remote: no .git"; return 1; }
  if [ -z "$(git remote -v)" ]; then echo "PASS remote: no remote configured"; else echo "FAIL remote: $(git remote -v)"; return 1; fi
}
ignore() {
  grep -qx 'assets/' .gitignore 2>/dev/null && grep -qx '.godot/' .gitignore 2>/dev/null \
    && echo "PASS ignore: .gitignore excludes assets/ and .godot/" || { echo "FAIL ignore: missing entries"; return 1; }
}
case "${1:-all}" in
  remote) remote ;;
  ignore) ignore ;;
  all) remote || fail=1; ignore || fail=1; exit $fail ;;
  *) echo "usage: check_git.sh [remote|ignore]"; exit 2 ;;
esac
