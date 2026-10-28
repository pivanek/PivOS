#!/usr/bin/env bash
# Sestaveni PivOS ISO. Spustit na Archu/CachyOS jako root: sudo ./build.sh
set -euo pipefail
cd "$(dirname "$0")"
[[ $EUID -eq 0 ]] || { echo "Spust jako root: sudo ./build.sh"; exit 1; }
command -v mkarchiso >/dev/null || pacman -S --needed --noconfirm archiso

SRC=$PWD
PROFILE=$SRC/profile
WORK=/var/tmp/pivos-work
OUT=$SRC/out
rm -rf "$PROFILE" "$WORK"; mkdir -p "$OUT"

# 1) zaklad = oficialni profil releng
cp -r /usr/share/archiso/configs/releng "$PROFILE"
AIR=$PROFILE/airootfs

# 2) balicky v ISO: desktop + live extra
{ cat "$SRC"/packages/desktop.txt "$SRC"/packages/live.txt; } \
  | grep -vE '^\s*(#|$)' >> "$PROFILE/packages.x86_64"
sort -u -o "$PROFILE/packages.x86_64" "$PROFILE/packages.x86_64"
sed -i '/^modemmanager$/d' "$PROFILE/packages.x86_64"

# 3) soubory pro instalator (seznamy balicku + skel)
mkdir -p "$AIR/usr/share/pivos" "$AIR/usr/local/bin"
cp -a "$SRC/packages" "$AIR/usr/share/pivos/packages"
cp -a "$SRC/skel" "$AIR/usr/share/pivos/skel"
cp -a "$SRC/bin" "$AIR/usr/share/pivos/bin"
cp -a "$SRC/plymouth" "$AIR/usr/share/pivos/plymouth"
install -m755 "$SRC/bin/pivos-power" "$AIR/usr/local/bin/pivos-power"
install -m755 "$SRC/installer/pivos-install" "$AIR/usr/local/bin/pivos-install"

# 4) live uzivatel "live" s autologinem na tty1
mkdir -p "$AIR/home/live"
cp -a "$SRC/skel/." "$AIR/home/live/"
echo "foot -e sh -c 'echo \"Instalace: sudo pivos-install\"; exec bash' >/dev/null 2>&1 &" \
  >> "$AIR/home/live/.config/labwc/autostart"
echo 'live:x:1000:1000::/home/live:/bin/bash' >> "$AIR/etc/passwd"
echo 'live:x:1000:'                           >> "$AIR/etc/group"
echo 'live::14871::::::'                      >> "$AIR/etc/shadow"
echo 'live:!::'                               >> "$AIR/etc/gshadow"
mkdir -p "$AIR/etc/sudoers.d" "$AIR/etc/systemd/system/getty@tty1.service.d"
echo 'live ALL=(ALL) NOPASSWD: ALL' > "$AIR/etc/sudoers.d/live"
cat > "$AIR/etc/systemd/system/getty@tty1.service.d/autologin.conf" <<'EOT'
[Service]
ExecStart=
ExecStart=-/sbin/agetty -o '-p -f -- \\u' --noclear --autologin live - $TERM
EOT

# 5) profiledef: nazev + prava
sed -i 's|^iso_name=.*|iso_name="pivos"|;
        s|^iso_label=.*|iso_label="PIVOS"|;
        s|^iso_publisher=.*|iso_publisher="PivOS"|;
        s|^iso_application=.*|iso_application="PivOS Live/Install"|' "$PROFILE/profiledef.sh"
sed -i '/^file_permissions=(/a\
  ["/usr/local/bin/pivos-install"]="0:0:755"\
  ["/usr/local/bin/pivos-power"]="0:0:755"\
  ["/etc/sudoers.d/live"]="0:0:440"\
  ["/etc/gshadow"]="0:0:400"\
  ["/home/live"]="1000:1000:750"\
  ["/home/live/.config"]="1000:1000:755"' "$PROFILE/profiledef.sh"

# 6) build
mkarchiso -v -w "$WORK" -o "$OUT" "$PROFILE"
echo "Hotovo: $(ls "$OUT"/*.iso)"
