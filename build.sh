#!/usr/bin/env bash
set -euo pipefail # exit on error, unset variable or failed pipe

die() { echo "ERROR: $*" >&2; exit 1; }
# print packages from lists, without comments and empty lines
read_list() { grep -hvE '^\s*(#|$)' "$@" || true; }

FAST=0 # --fast: quicker test build (zstd instead of xz, bigger ISO)
for arg in "$@"; do
  case $arg in
    --fast) FAST=1 ;;
    *) die "unknown option: $arg (usage: sudo ./build.sh [--fast])" ;;
  esac
done

[[ $EUID -eq 0 ]] || die "run as root: sudo ./build.sh"
command -v mkarchiso >/dev/null || die "archiso is missing: sudo pacman -S archiso"

SRC=$(cd "$(dirname "$0")" && pwd)       # PivOS repo
RELENG=/usr/share/archiso/configs/releng # template, never modified
BUILD=/var/tmp/pivos-build               # temporary copy of the profile, modified here
WORK=/var/tmp/pivos-work                 # mkarchiso work dir (several GB)
OUT=$SRC/out
AIR=$BUILD/airootfs                      # = root of the live system

# 0) check package lists; prints bad packages and stops the build
"$SRC/tools/check_packages.sh" || die "build stopped, fix the package lists"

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

# 3) packages: releng + our lists, without ModemManager (PivOS doesn't handle modems)
{ cat "$RELENG/packages.x86_64"; read_list "$SRC/packages/desktop.txt" "$SRC/packages/live.txt"; } \
  | grep -vx modemmanager | sort -u > "$BUILD/packages.x86_64"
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
foot -e sh -c 'echo "Welcome to PivOS live. To install PivOS, run: sudo pivos-install"; echo; exec bash' >/dev/null 2>&1 &
EOF

# 5) installer + the data it installs from (package lists, skel for the new user)
mkdir -p "$AIR/usr/local/bin" "$AIR/usr/share/pivos"
cp "$SRC/installer/pivos-install" "$AIR/usr/local/bin/pivos-install"
cp -a "$SRC/packages" "$SRC/skel" "$AIR/usr/share/pivos/"

# 6) owner and permissions (mkarchiso drops them when copying airootfs)
# "/home/live/" with a trailing slash = recursive; X = executable only for directories, not files
sed -i '/^file_permissions=(/a\
  ["/etc/gshadow"]="0:0:400"\
  ["/etc/sudoers.d/live"]="0:0:440"\
  ["/home/live/"]="1000:1000:u=rwX,go=rX"\
  ["/usr/local/bin/pivos-install"]="0:0:755"' "$BUILD/profiledef.sh"

# 7) build
rm -f "$OUT"/pivos-*.iso
mkarchiso -v -w "$WORK" -o "$OUT" "$BUILD"
# give out/ to whoever ran sudo (otherwise it could only be deleted with sudo)
chown -R "${SUDO_UID:-0}:${SUDO_GID:-0}" "$OUT"
echo "Done: $(ls "$OUT"/pivos-*.iso)"
