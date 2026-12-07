#!/bin/bash
# check-licences.sh [RECIPES_DIR]: every recipe that installs open-source
# software it fetches itself puts the licence texts beside it.
#
# A recipe is checked when it has no NAME.pins file (a group's packages bring
# their own texts) and its ABOUT.license does not start with "proprietary".
# Such a recipe needs a FILES row whose target is under share/licenses/NAME/
# (usr/share/licenses/NAME/ for a system output). A recipe that keeps its texts
# elsewhere is named in generators/licence-exempt.txt, one per line:
# "NAME: reason". Files without `const RECIPE_API` (shared modules such as
# look.rhai) are not recipes and are skipped. Reads files only; no network.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
dir=${1:-$(dirname "$here")}
exempt_file=$here/licence-exempt.txt

declare -A exempt=()
if [ -f "$exempt_file" ]; then
  while IFS= read -r line; do
    case $line in '' | '#'*) continue ;; esac
    name=${line%%:*}
    reason=${line#*:}
    if [ "$name" = "$line" ] || [ -z "${reason// /}" ]; then
      echo "licence-exempt.txt: \"$line\" has no reason; write \"NAME: why its licence texts need no share/licenses/NAME/ row\"" >&2
      exit 1
    fi
    exempt[$name]=1
  done <"$exempt_file"
fi

checked=0
bad=0
for recipe in "$dir"/*.rhai; do
  name=$(basename "$recipe" .rhai)
  head -n 1 "$recipe" | grep -q '^const RECIPE_API' || continue
  [ -e "$dir/$name.pins" ] && continue
  licence=$(sed -n 's/^[[:space:]]*license:[[:space:]]*"\([^"]*\)".*/\1/p' "$recipe" | head -n 1)
  if [ -z "$licence" ]; then
    echo "FAIL $name: ABOUT.license is missing; write the SPDX expression, or a text starting with \"proprietary\"."
    bad=$((bad + 1))
    continue
  fi
  case $licence in proprietary*) continue ;; esac
  if [ -n "${exempt[$name]:-}" ]; then
    unset "exempt[$name]"
    continue
  fi
  checked=$((checked + 1))
  if grep -Eq "^[[:space:]]*\[[[:space:]]*\"[^\"]*\"[[:space:]]*,[[:space:]]*\"(usr/)?share/licenses/$name/" "$recipe"; then
    continue
  fi
  bad=$((bad + 1))
  cat <<EOF
FAIL $name: ABOUT.license is "$licence", but no FILES row puts a licence text under share/licenses/$name/.
  Fix: install the upstream licence files, as eza.rhai does. If the release archive lacks them, add a
  source pinned to the same tag, then a FILES row for each:
      licence: #{
          url: "https://raw.githubusercontent.com/OWNER/REPO/TAG/LICENSE",
          sha256: "<sha256sum of that file>",
      },
      ["licence", "share/licenses/$name/LICENSE"],
  add "raw.githubusercontent.com:443" to NEEDS.network, and bump PACKAGE.version.
  If the texts are already installed in another documented place, name the recipe in
  generators/licence-exempt.txt as "$name: where they are".
EOF
done

for name in "${!exempt[@]}"; do
  if [ -e "$dir/$name.rhai" ]; then
    echo "FAIL licence-exempt.txt names $name, which is not checked (it has a pins file or a proprietary licence); remove the line."
  else
    echo "FAIL licence-exempt.txt names $name, which has no recipe; remove the line."
  fi
  bad=$((bad + 1))
done

echo "$checked recipes checked, $bad problems"
[ "$bad" -eq 0 ]
