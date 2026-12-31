#!/usr/bin/env bash
# Puts the newest versions of the embedded libraries into the addons next to the template, fetches
# them, and runs every changed addon's checks. In Git Bash, from anywhere:
#
#   bash tools/libraries/update.sh                 all of it; prints a line per addon
#   bash tools/libraries/update.sh check <addon>... only fetches and checks these
#   bash tools/libraries/update.sh game <addon>...  copies Libs/ into the game folders of these
#
# Commits are not its work: read the diffs and the libraries' own changes first.
set -u
cd "$(dirname "$0")/../.." || exit 1
template=$PWD
lua=${LUA:-$template/../.lua/bin/lua.exe}

# One addon: Libs/ from .pkgmeta, then lint, tests and coverage, at a low priority.
if [ "${1:-}" = one ]; then
  cd "$template/../$2" || exit 1
  if out=$("$lua" tests/check.lua libs 2>&1 && "$lua" tests/check.lua 2>&1); then
    echo "ok      $2"
  else
    echo "NOT OK  $2"
    echo "$out" | grep -A6 -i "^failure\|^error\|not ok\|warning" | head -40
  fi
  exit
fi

# Every game folder that is a worktree of the addon gets the Libs/ the checks ran with.
if [ "${1:-}" = game ]; then
  shift
  for addon; do
    git -C "$template/../$addon" worktree list --porcelain | sed -n 's/^worktree //p' | grep '/Interface/AddOns/' |
      while read -r folder; do
        [ -d "$folder" ] || continue
        rm -rf "${folder:?}/Libs" && cp -r "$template/../$addon/Libs" "$folder/Libs" && echo "$addon -> $folder"
      done
  done
  exit
fi

if [ "${1:-}" = check ]; then
  shift
  addons=$(printf '%s\n' "$@")
else
  addons=$("$lua" tools/libraries/outdated.lua --update | tr -d '\r') || exit 1
fi
[ -n "$addons" ] || { echo "all up to date"; exit; }
echo "$addons" | nice -n 15 xargs -P 3 -I{} bash tools/libraries/update.sh one {}
