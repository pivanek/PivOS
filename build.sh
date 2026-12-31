#!/usr/bin/env bash
set -euo pipefail # exit on error, unset variable or failed pipe

die() { echo "ERROR: $*" >&2; exit 1; }
# print packages from lists, without comments and empty lines
read_list() { grep -hvE '^\s*(#|$)' "$@" || true; }

FAST=0 # --fast: quicker test build (zstd instead of xz, bigger ISO)
DEV=0  # --dev: ISO for testing in a VM (shared clipboard, installer keeps the package cache)
for arg in "$@"; do
  case $arg in
    --fast) FAST=1 ;;
    --dev)  DEV=1 ;;
    *) die "unknown option: $arg (usage: sudo ./build.sh [--fast] [--dev])" ;;
  esac
done

[[ $EUID -eq 0 ]] || die "run as root: sudo ./build.sh"
# the ISO is built from the CachyOS repo too: the host needs its mirrorlist and signing key
[[ -f /etc/pacman.d/cachyos-mirrorlist ]] \
  || die "the host has no CachyOS repo (/etc/pacman.d/cachyos-mirrorlist), build on CachyOS"
command -v mkarchiso >/dev/null || die "archiso is missing: sudo pacman -S archiso"

SRC=$(cd "$(dirname "$0")" && pwd)       # PivOS repo
RELENG=/usr/share/archiso/configs/releng # template, never modified
BUILD=/var/tmp/pivos-build               # temporary copy of the profile, modified here
WORK=/var/tmp/pivos-work                 # mkarchiso work dir (several GB)
OUT=$SRC/out
AIR=$BUILD/airootfs                      # = root of the live system

# 0) check package lists; prints bad packages and stops the build
"$SRC/tools/check_packages.sh" || die "build stopped, fix the package lists"

# 0b) PivOS's own packages ([pivos] repository, see packages/pivos.txt and repo/sources.txt):
# a local one made by tools/pivos-repo.sh wins (offline, unreleased changes), else the
# published one
PIVOS_URL=https://github.com/pivanek/PivOS/releases/download/repo
LOCAL_REPO=${PIVOS_REPO:-$SRC/out/pivos-repo}
if [[ -f $LOCAL_REPO/pivos.db ]]; then
  LOCAL_REPO=$(realpath "$LOCAL_REPO")
  echo ">> [pivos]: local packages from $LOCAL_REPO"
else
  LOCAL_REPO=
  echo ">> [pivos]: packages from $PIVOS_URL (no local one; make it as a normal user: tools/pivos-repo.sh --build)"
fi
# [pivos] block for a pacman.conf; $1 = a Server line tried first (or empty)
pivos_block() {
  printf '\n[pivos]\n# PivOS packages (repo/sources.txt). Not signed yet.\nSigLevel = Optional TrustAll\n'
  [[ -z $1 ]] || printf '%s\n' "$1"
  printf 'Server = %s\n' "$PIVOS_URL"
}

# 1) clean copy of releng
rm -rf "$BUILD" "$WORK"
cp -a "$RELENG" "$BUILD"

# 2) branding (iso_label must be uppercase, max 32 characters)
sed -i -e 's|^iso_name=.*|iso_name="pivos"|' \
       -e "s|^iso_label=.*|iso_label=\"PIVOS_$(date +%Y%m)\"|" \
       -e 's|^iso_publisher=.*|iso_publisher="pivanek"|' \
       -e 's|^iso_application=.*|iso_application="PivOS Live/Install"|' \
       "$BUILD/profiledef.sh"

# test builds: compressing the live system with xz is the slowest part of the build
# (squashfs of the live system + initramfs, releng uses xz -9e for it)
if (( FAST )); then
  echo ">> Mode: --fast (zstd, bigger ISO)"
  sed -i "s|^airootfs_image_tool_options=.*|airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '3' '-b' '1M')|" \
    "$BUILD/profiledef.sh"
  sed -i -e 's|^COMPRESSION=.*|COMPRESSION="zstd"|' -e 's|^COMPRESSION_OPTIONS=.*|COMPRESSION_OPTIONS=(-3)|' \
    "$AIR/etc/mkinitcpio.conf.d/archiso.conf"
else
  echo ">> Mode: final (xz, smaller ISO, slower; for testing: --fast)"
fi
# dev builds get their own name so they are not mistaken for a release
if (( DEV )); then
  echo ">> Mode: --dev (VM guest tools, installer keeps the package cache)"
  sed -i -e 's|^iso_name=.*|iso_name="pivos-dev"|' \
         -e 's|^iso_application=.*|iso_application="PivOS Live/Install (dev)"|' \
         "$BUILD/profiledef.sh"
fi

# 3) packages: releng + our lists, without ModemManager (PivOS doesn't handle modems)
LIVE_LISTS=("$SRC/packages/desktop.txt" "$SRC/packages/pivos.txt" "$SRC/packages/live.txt")
if (( DEV )); then LIVE_LISTS+=("$SRC/packages/vm-guest.txt"); fi
{ cat "$RELENG/packages.x86_64"; read_list "${LIVE_LISTS[@]}"; } \
  | grep -vx modemmanager | sort -u > "$BUILD/packages.x86_64"
# generic CachyOS repo above core/extra: its pacman (needed for the optimized -v3/-v4 repos
# of the installed system), keyring, mirrorlists and chwd. It is built for any x86-64 CPU,
# so the ISO still boots everywhere; the installer picks the optimized repos per CPU.
sed -i '/^\[core\]/i [cachyos]\nInclude = /etc/pacman.d/cachyos-mirrorlist\n' "$BUILD/pacman.conf"
grep -q '^\[cachyos\]' "$BUILD/pacman.conf" || die "failed to add [cachyos] to pacman.conf"
# the profile pacman.conf is only used for building; the live system gets the same one
cp "$BUILD/pacman.conf" "$AIR/etc/pacman.conf"
# [pivos]: the build reads the local repository directly, the live system its copy in the
# ISO (the installer's pacstrap uses it, so installing needs no published [pivos])
if [[ -n $LOCAL_REPO ]]; then
  mkdir -p "$AIR/usr/share/pivos/repo"
  cp "$LOCAL_REPO"/pivos.db "$LOCAL_REPO"/pivos.files "$LOCAL_REPO"/*.pkg.tar.zst "$AIR/usr/share/pivos/repo/"
  pivos_block "Server = file://$LOCAL_REPO" >> "$BUILD/pacman.conf"
  pivos_block "Server = file:///usr/share/pivos/repo" >> "$AIR/etc/pacman.conf"
else
  pivos_block "" >> "$BUILD/pacman.conf"
  pivos_block "" >> "$AIR/etc/pacman.conf"
fi
# releng also enables ModemManager; without the package these links would point nowhere
rm -f "$AIR/etc/systemd/system/multi-user.target.wants/ModemManager.service" \
      "$AIR/etc/systemd/system/dbus-org.freedesktop.ModemManager1.service"

# 4) live user "live" (as described in ArchWiki: archiso -> Users and passwords)
# releng has passwd and shadow (root only) but no group and gshadow -> they must include root too.
# The remaining system groups are added by systemd-sysusers.
echo 'live:x:1000:1000:PivOS live:/home/live:/bin/bash' >> "$AIR/etc/passwd"
echo 'live::14871::::::'                                >> "$AIR/etc/shadow"   # empty password
printf '%s\n' 'root:x:0:root' 'live:x:1000:'   > "$AIR/etc/group"
printf '%s\n' 'root:!*::root' 'live:!*::'      > "$AIR/etc/gshadow"
mkdir -p "$AIR/etc/sudoers.d"
echo 'live ALL=(ALL:ALL) NOPASSWD: ALL' > "$AIR/etc/sudoers.d/live"

# systemd 262 tries to loop-attach the boot CD to find GPT partitions ("No suitable
# partitions found"); archiso mounts the medium itself, so mask the unit in the live ISO
ln -sf /dev/null "$AIR/etc/systemd/system/systemd-loop@.service"

# autologin on tty1: root -> live
AUTOLOGIN=$AIR/etc/systemd/system/getty@tty1.service.d/autologin.conf
sed -i 's/--autologin root/--autologin live/' "$AUTOLOGIN"
grep -q -- '--autologin live' "$AUTOLOGIN" || die "failed to change autologin (did releng change?)"

# home of the live user = our skel
mkdir -p "$AIR/home/live"
cp -a "$SRC/skel/." "$AIR/home/live/"
# live ISO only (not in skel): open a terminal with a hint how to start the installer
cat >> "$AIR/home/live/.config/labwc/autostart" <<'EOF'
foot -e sh -c 'echo "Welcome to PivOS live. To install PivOS, run: sudo pivos-install"; echo; echo "The installer needs internet. WiFi: sudo iwctl station wlan0 connect \"Network name\""; echo "(device name: iwctl device list, networks: sudo iwctl station wlan0 get-networks)"; echo; exec bash' >/dev/null 2>&1 &
EOF
if (( DEV )); then
  # shared clipboard with the host; the system daemon spice-vdagentd is started by udev
  # when the SPICE channel exists, this is the per-session agent (works through Xwayland)
  # spice-vdagent talks only to X11, pivos-clipboard-bridge copies between X11 and Wayland
  # spice-vdagent itself starts from /etc/xdg/autostart (pivos-settings autostart run)
  printf '%s\n' 'pivos-clipboard-bridge >/dev/null 2>&1 &' \
    >> "$AIR/home/live/.config/labwc/autostart"
fi

# 5) installer + the data it installs from (package lists, skel for the new user)
mkdir -p "$AIR/usr/local/bin" "$AIR/usr/share/pivos"
cp "$SRC/installer/pivos-install" "$AIR/usr/local/bin/pivos-install"
cp -a "$SRC/packages" "$SRC/skel" "$SRC/bin" "$SRC/plymouth" "$AIR/usr/share/pivos/"
# marker for the installer: dev features (keep the package cache, VM guest tools)
if (( DEV )); then
  echo "PivOS dev build" > "$AIR/usr/share/pivos/dev"
  cp "$SRC/bin/pivos-clipboard-bridge" "$AIR/usr/local/bin/"
  sed -i '/^file_permissions=(/a\
  ["/usr/local/bin/pivos-clipboard-bridge"]="0:0:755"' "$BUILD/profiledef.sh"
fi

# 6) owner and permissions (mkarchiso drops them when copying airootfs)
# "/home/live/" with a trailing slash = recursive; X = executable only for directories, not files
sed -i '/^file_permissions=(/a\
  ["/etc/gshadow"]="0:0:400"\
  ["/etc/sudoers.d/live"]="0:0:440"\
  ["/home/live/"]="1000:1000:u=rwX,go=rX"\
  ["/usr/local/bin/pivos-install"]="0:0:755"' "$BUILD/profiledef.sh"

# 7) build
# only the previous ISO of the same kind: a release build keeps the dev ISO (tests) and back
if (( DEV )); then
  rm -f "$OUT"/pivos-dev-*.iso
else
  rm -f "$OUT"/pivos-[0-9]*.iso
fi
mkarchiso -v -w "$WORK" -o "$OUT" "$BUILD"
# give out/ to whoever ran sudo (otherwise it could only be deleted with sudo)
chown -R "${SUDO_UID:-0}:${SUDO_GID:-0}" "$OUT"
newest=
for iso in "$OUT"/pivos-*.iso; do
  if [[ -z $newest || $iso -nt $newest ]]; then newest=$iso; fi
done
echo "Done: $newest"
