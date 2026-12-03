#!/usr/bin/env bash
# Makes the [pivos] pacman repository from the packages listed in repo/sources.txt.
# Each package comes from a local build next to PivOS (../<name>/out/repo, made by that
# repository's tools/build-repo.sh) or, when there is none, from the latest GitHub release
# of its repository. Output: out/pivos-repo/ with the packages, pivos.db and pivos.files
# (real files, not symlinks: they are uploaded as release assets).
# Usage: tools/pivos-repo.sh [--build | --published]
#   --build      run tools/build-repo.sh of every local checkout first
#   --published  ignore local builds, only published releases (the GitHub workflow)
# Env: GH_TOKEN (optional) for the GitHub API, avoids its limit of 60 requests an hour.
set -euo pipefail

die() { echo "ERROR: $*" >&2; exit 1; }

SRC=$(cd "$(dirname "$0")/.." && pwd)
OUT=$SRC/out/pivos-repo
MODE=${1:-}
case $MODE in ""|--build|--published) ;; *) die "usage: $0 [--build | --published]" ;; esac
command -v repo-add >/dev/null || die "repo-add is missing (pacman)"
command -v curl >/dev/null || die "curl is missing"

# latest_package NAME OWNER/REPO DIR: downloads the newest release's package into DIR
latest_package() {
  local name=$1 gh=$2 dir=$3 auth=() url
  [[ -z ${GH_TOKEN:-} ]] || auth=(-H "Authorization: Bearer $GH_TOKEN")
  url=$(curl -fsSL "${auth[@]}" "https://api.github.com/repos/$gh/releases/latest" \
        | grep -o '"browser_download_url": *"[^"]*\.pkg\.tar\.zst"' \
        | grep -o 'https://[^"]*' \
        | grep -E "/$name-[^/]+-x86_64\.pkg\.tar\.zst$" | grep -v -- '-debug-' | tail -1) \
    || die "$name: no package in the latest release of $gh (and no local build in ../$name/out/repo)"
  echo ">> $name: ${url##*/} (release of $gh)"
  curl -fsSL --retry 3 -o "$dir/${url##*/}" "$url" || die "$name: download failed: $url"
}

rm -rf "$OUT"
mkdir -p "$OUT"
while read -r name gh _; do
  [[ -z $name || $name == \#* ]] && continue
  [[ -n $gh ]] || die "repo/sources.txt: $name has no GitHub repository"
  checkout=$SRC/../$name
  if [[ $MODE == --build && -x $checkout/tools/build-repo.sh ]]; then
    echo ">> $name: building $(realpath "$checkout")"
    "$checkout/tools/build-repo.sh" --nodeps >/dev/null || die "$name: build failed"
  fi
  local_pkg=
  if [[ $MODE != --published ]]; then
    local_pkg=$(ls -1 "$checkout"/out/repo/"$name"-*.pkg.tar.zst 2>/dev/null \
                | grep -E "/$name-[^/-]+-[^/-]+-x86_64\.pkg\.tar\.zst$" | tail -1 || true)
  fi
  if [[ -n $local_pkg ]]; then
    echo ">> $name: ${local_pkg##*/} (local build)"
    cp "$local_pkg" "$OUT/"
  else
    latest_package "$name" "$gh" "$OUT"
  fi
done < "$SRC/repo/sources.txt"

cd "$OUT"
repo-add -q pivos.db.tar.gz ./*.pkg.tar.zst
# replace repo-add's symlinks with copies
for f in pivos.db pivos.files; do
  rm -f "$f"
  cp "$f.tar.gz" "$f"
done
echo "Repository [pivos] ready in $OUT:"
ls -1 "$OUT"
