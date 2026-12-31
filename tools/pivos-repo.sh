#!/usr/bin/env bash
# Makes the [pivos] pacman repository from the packages listed in repo/sources.txt.
# Each package comes from a local build in ../PivOS-Apps/<repository>/out/repo (or next to
# PivOS, ../<repository>/out/repo), made by that repository's tools/build-repo.sh (one
# repository may build several packages) or, when there is none, from the latest GitHub
# release of its repository. A package with neither is left out with a warning, the others
# are still published. Output: out/pivos-repo/ with the packages, pivos.db and pivos.files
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

skipped=()
# skip NAME MESSAGE: a package without a release is left out; the others are still published
skip() {
  echo "WARNING: $2 (left out of [pivos])" >&2
  [[ -z ${GITHUB_ACTIONS:-} ]] || echo "::warning title=$1 left out of [pivos]::$2"
  skipped+=("$1")
}

# latest_package NAME OWNER/REPO DIR: downloads the newest release's package into DIR.
# No release or no such package in it: skipped. Network or API errors stop everything, so
# a hiccup never publishes a database with apps missing.
latest_package() {
  local name=$1 gh=$2 dir=$3 auth=() json code url
  [[ -z ${GH_TOKEN:-} ]] || auth=(-H "Authorization: Bearer $GH_TOKEN")
  json=$(curl -sSL "${auth[@]}" -w '\n%{http_code}' "https://api.github.com/repos/$gh/releases/latest") \
    || die "$name: cannot reach the GitHub API"
  code=${json##*$'\n'}
  json=${json%$'\n'*}
  case $code in
    200) ;;
    404) skip "$name" "$name: $gh has no release yet (and no local build of it)"; return 0 ;;
    *) die "$name: the GitHub API answered $code for $gh" ;;
  esac
  url=$(printf '%s\n' "$json" \
        | grep -o '"browser_download_url": *"[^"]*\.pkg\.tar\.zst"' \
        | grep -o 'https://[^"]*' \
        | grep -E "/$name-[^/]+-x86_64\.pkg\.tar\.zst$" | grep -v -- '-debug-' | tail -1 || true)
  if [[ -z $url ]]; then
    skip "$name" "$name: the latest release of $gh has no $name package"
    return 0
  fi
  echo ">> $name: ${url##*/} (release of $gh)"
  curl -fsSL --retry 3 -o "$dir/${url##*/}" "$url" || die "$name: download failed: $url"
}

rm -rf "$OUT"
mkdir -p "$OUT"
declare -A built=()
while read -r name gh _; do
  [[ -z $name || $name == \#* ]] && continue
  [[ -n $gh ]] || die "repo/sources.txt: $name has no GitHub repository"
  # app checkouts live in ../PivOS-Apps/; next to PivOS is the older layout
  checkout=$SRC/../PivOS-Apps/${gh#*/}
  [[ -d $checkout ]] || checkout=$SRC/../${gh#*/}
  # once per checkout: it builds all of its packages
  if [[ $MODE == --build && -x $checkout/tools/build-repo.sh && -z ${built[$checkout]:-} ]]; then
    echo ">> $name: building $(realpath "$checkout")"
    "$checkout/tools/build-repo.sh" --nodeps >/dev/null || die "$name: build failed"
    built[$checkout]=1
  fi
  local_pkg=
  if [[ $MODE != --published ]]; then
    # the last match in glob order (as ls sorts); not NAME-debug-* or another package's files
    re="/$name-[^/-]+-[^/-]+-x86_64\.pkg\.tar\.zst$"
    for f in "$checkout"/out/repo/"$name"-*.pkg.tar.zst; do
      if [[ $f =~ $re ]]; then local_pkg=$f; fi
    done
  fi
  if [[ -n $local_pkg ]]; then
    echo ">> $name: ${local_pkg##*/} (local build)"
    cp "$local_pkg" "$OUT/"
  else
    latest_package "$name" "$gh" "$OUT"
  fi
done < "$SRC/repo/sources.txt"

cd "$OUT"
compgen -G './*.pkg.tar.zst' >/dev/null || die "no package at all: nothing to publish"
repo-add -q pivos.db.tar.gz ./*.pkg.tar.zst
# replace repo-add's symlinks with copies
for f in pivos.db pivos.files; do
  rm -f "$f"
  cp "$f.tar.gz" "$f"
done
echo "Repository [pivos] ready in $OUT:"
ls -1 "$OUT"
(( ${#skipped[@]} == 0 )) || echo "Left out (no release yet): ${skipped[*]}"
