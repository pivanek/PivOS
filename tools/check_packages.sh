#!/usr/bin/env bash
# Checks that every package in the lists exists in the Arch or CachyOS repositories.
# Usage: tools/check_packages.sh [list.txt...]  (no arguments: all packages/*.txt)
# If a package doesn't exist, prints it (file:line) and exits with code 1.
#
# Checks the generic CachyOS repo + core, extra and multilib: the ISO uses exactly these,
# and the optimized CachyOS repos (-v3, -v4, -znver4) only rebuild packages from core/extra.
# The host must have the [cachyos] repo enabled (a CachyOS host has it).
# Uses the host's package databases; for a brand-new package update them first: sudo pacman -Syu
set -euo pipefail

die() { echo "ERROR: $*" >&2; exit 1; }

SRC=$(cd "$(dirname "$0")/.." && pwd)
REPOS=(cachyos core extra multilib)
# pivos.txt lists PivOS's own packages from the [pivos] repository, not checked here
if (( $# > 0 )); then
  LISTS=("$@")
else
  LISTS=()
  for f in "$SRC"/packages/*.txt; do [[ $(basename "$f") == pivos.txt ]] || LISTS+=("$f"); done
fi

# names of all packages in REPOS -> associative array for fast lookup
names=$(pacman -Slq "${REPOS[@]}") \
  || die "cannot read package databases ${REPOS[*]} (is multilib enabled in /etc/pacman.conf?)"
declare -A known
while IFS= read -r name; do known[$name]=1; done <<<"$names"

skip_re='^[[:space:]]*(#|$)'   # comment or empty line
bad=0 total=0
for list in "${LISTS[@]}"; do
  [[ -f $list ]] || die "list does not exist: $list"
  n=0
  while IFS= read -r line || [[ -n $line ]]; do
    n=$((n + 1))
    [[ $line =~ $skip_re ]] && continue
    read -ra words <<<"$line"
    where=${list#"$SRC"/}:$n
    total=$((total + 1))
    if (( ${#words[@]} > 1 )); then
      echo "ERROR: $where: only one package per line allowed: '$line'" >&2
      bad=$((bad + 1))
    elif [[ -z ${known[${words[0]}]:-} ]]; then
      echo "ERROR: $where: package '${words[0]}' does not exist" >&2
      bad=$((bad + 1))
    fi
  done <"$list"
done

(( bad == 0 )) || die "$bad of $total packages are invalid, fix the lists (new package? sudo pacman -Syu)"
echo "Packages OK: $total in ${#LISTS[@]} lists"
