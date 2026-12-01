#!/usr/bin/env bash
# Installs PivOS Settings for the current user on an existing system (e.g. a development
# host), so the launcher (fuzzel) finds it. No root needed. PivOS itself installs it
# system-wide through build.sh and the installer; this is only for trying it elsewhere.
# Usage: tools/install-settings.sh [--uninstall]
set -euo pipefail

die() { echo "ERROR: $*" >&2; exit 1; }

SRC=$(cd "$(dirname "$0")/.." && pwd)
BIN=$HOME/.local/bin/pivos-settings
DESKTOP=$HOME/.local/share/applications/pivos-settings.desktop
ICON=$HOME/.local/share/icons/hicolor/scalable/apps/org.pivos.Settings.svg

if [[ ${1:-} == --uninstall ]]; then
  rm -f "$BIN" "$DESKTOP" "$ICON"
  echo "Removed $BIN, $DESKTOP and the icon (your settings in ~/.config/pivos stay)."
  exit 0
fi
[[ $# -eq 0 ]] || die "usage: $0 [--uninstall]"
(( EUID != 0 )) || die "run it as your user, not with sudo"
command -v cargo >/dev/null || die "cargo is missing (Rust: sudo pacman -S rustup && rustup default stable)"

echo ">> Building pivos-settings (release)"
cargo build --release --locked --manifest-path "$SRC/settings/Cargo.toml"

install -Dm755 "$SRC/settings/target/release/pivos-settings" "$BIN"
install -Dm644 "$SRC/settings/data/org.pivos.Settings.svg" "$ICON"
# refresh the icon cache when the user's hicolor directory has one
if [[ -f $HOME/.local/share/icons/hicolor/index.theme ]] && command -v gtk-update-icon-cache >/dev/null; then
  gtk-update-icon-cache -q "$HOME/.local/share/icons/hicolor" || true
fi
# the launcher's environment may not have ~/.local/bin in PATH: use the full path
mkdir -p "$(dirname "$DESKTOP")"
sed "s|^Exec=pivos-settings|Exec=$BIN|" \
  "$SRC/skel/.local/share/applications/pivos-settings.desktop" > "$DESKTOP"

echo "Installed $BIN"
echo "Launcher entry: $DESKTOP (search \"PivOS Settings\" or \"settings\" in fuzzel)"
echo "Remove with: $0 --uninstall"
