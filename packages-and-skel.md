# PivOS v0.3 – seznamy balíčků a skel

Malé soubory spojené do jednoho dokumentu. Cesty odpovídají struktuře projektu.

## packages/base.txt
```
# Zaklad cilove instalace (kernel a ucode resi instalacni skript)
base
linux
linux-firmware
networkmanager
sudo
nano
git
btop
firefox
# Spravce souboru (lehky, GTK3) + automount USB
pcmanfm
gvfs
udisks2
```

## packages/desktop.txt
```
# Minimalni Wayland desktop: labwc (nastupce Openboxu)
labwc
waybar
fuzzel
foot
swaybg
xorg-xwayland
pipewire
pipewire-pulse
wireplumber
ttf-dejavu
```

## packages/dev.txt
```
# Vyvojarska vrstva (jazyky radeji pres mise/rustup, ne pacman)
base-devel
neovim
docker
distrobox
code
```

## packages/gaming.txt
```
# Herni vrstva (instalator zapne multilib)
# NVIDIA ovladac pro GTX 1070 (Pascal) zatim NENI - doplnit az po overeni nazvu balicku
steam
gamemode
mangohud
```

## packages/live.txt
```
# Navic jen pro zivy system (ISO)
sudo
gptfdisk
parted
dosfstools
e2fsprogs
arch-install-scripts
```

## packages/login.txt
```
# Graficky login screen: greetd + ReGreet v kompositoru cage
greetd
greetd-regreet
cage
```

## packages/nvidia.txt
```
# Predpoklady pro NVIDIA 580xx z AUR (Pascal/Maxwell/Volta); samotny ovladac instaluje yay
base-devel
dkms
linux-headers
git
```

## packages/plymouth.txt
```
# Boot screen (volitelne)
plymouth
```

## packages/vm.txt
```
# Virtualizace (QEMU/KVM + virt-manager); instalator zapne libvirtd
qemu-desktop
libvirt
virt-manager
dnsmasq
edk2-ovmf
swtpm
```

## packages/x11.txt
```
# X11 zaloha (session Openboxu, vybira se na login screenu)
xorg-server
xorg-xinit
openbox
xterm
xorg-xsetroot
xorg-setxkbmap
```

## skel/.bash_profile
```
[[ -f ~/.bashrc ]] && . ~/.bashrc
# Na tty1 spust labwc
if [ -z "${WAYLAND_DISPLAY:-}" ] && [ "$(tty)" = "/dev/tty1" ]; then
  exec labwc
fi
```

## skel/.config/labwc/autostart
```
swaybg -c '#202428' >/dev/null 2>&1 &
waybar >/dev/null 2>&1 &
```

## skel/.config/labwc/environment
```
XKB_DEFAULT_LAYOUT=us
```

## skel/.config/labwc/rc.xml
```
<?xml version="1.0"?>
<labwc_config>
  <keyboard>
    <default />
    <keybind key="W-d">
      <action name="Execute" command="fuzzel" />
    </keybind>
    <keybind key="W-Escape">
      <action name="Execute" command="pivos-power" />
    </keybind>
  </keyboard>
</labwc_config>
```

## skel/.config/openbox/autostart
```
setxkbmap us &
xsetroot -solid '#202428' &
```
