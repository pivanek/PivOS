#!/usr/bin/env bash
# Checks that every package in the lists exists in the Arch repositories.
# Usage: tools/check_packages.sh [list.txt...]  (no arguments: all packages/*.txt)
# If a package doesn't exist, prints it (file:line) and exits with code 1.
#
# Checks only core, extra and multilib: the host (CachyOS) has its own repos too,
# but the ISO and the installed system use only Arch for now.
# Uses the host's package databases; for a brand-new package update them first: sudo pacman -Syu
set -euo pipefail

die() { echo "CHYBA: $*" >&2; exit 1; }

SRC=$(cd "$(dirname "$0")/.." && pwd)
REPOS=(core extra multilib)
if (( $# > 0 )); then LISTS=("$@"); else LISTS=("$SRC"/packages/*.txt); fi

# names of all packages in REPOS -> associative array for fast lookup
names=$(pacman -Slq "${REPOS[@]}") \
  || die "nelze precist databaze ${REPOS[*]} (je multilib zapnuty v /etc/pacman.conf?)"
declare -A known
while IFS= read -r name; do known[$name]=1; done <<<"$names"

skip_re='^[[:space:]]*(#|$)'   # comment or empty line
bad=0 total=0
for list in "${LISTS[@]}"; do
  [[ -f $list ]] || die "seznam neexistuje: $list"
  n=0
  while IFS= read -r line || [[ -n $line ]]; do
    n=$((n + 1))
    [[ $line =~ $skip_re ]] && continue
    read -ra words <<<"$line"
    where=${list#"$SRC"/}:$n
    total=$((total + 1))
    if (( ${#words[@]} > 1 )); then
      echo "CHYBA: $where: na radku smi byt jen jeden balicek: '$line'" >&2
      bad=$((bad + 1))
    elif [[ -z ${known[${words[0]}]:-} ]]; then
      echo "CHYBA: $where: balicek '${words[0]}' neexistuje" >&2
      bad=$((bad + 1))
    fi
  done <"$list"
done

(( bad == 0 )) || die "$bad z $total balicku je vadnych, oprav seznamy (novy balicek? sudo pacman -Syu)"
echo "Balicky OK: $total v ${#LISTS[@]} seznamech"
