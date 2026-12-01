# PivOS

**A minimal, reinstall-anytime Arch-based Linux for gaming and development, with a
classic floating-window Wayland desktop.**

> 🚧 **Early development (v0.1).** The ISO and the installer work in a virtual machine:
> the live ISO boots into labwc, the installer wipes a whole disk and installs PivOS,
> and the installed system boots into the desktop. There is no ISO to download yet,
> and nothing here has been tested on real hardware.

## Why PivOS

- **Low memory use comes first.** Every component has to justify its RAM.
  See [Memory use](#memory-use) for measurements.
- **Reinstall at any time.** A fresh install should come up fully configured, with
  no manual setup afterwards. A reinstall replaces the system and keeps your home.
- **Familiar desktop.** Floating windows that behave like Windows, not a tiling window
  manager. Wayland first, with X11 as a fallback.
- **Built for gaming and development.** Optional layers for Steam, development tools
  and virtualization.

## What's inside


| Part       | Choice                                                                    |
| ---------- | ------------------------------------------------------------------------- |
| Base       | Arch Linux, built with the official`archiso` (`releng` profile)           |
| Desktop    | [labwc](https://labwc.github.io/) (Wayland), waybar, fuzzel, foot, swaybg |
| Audio      | PipeWire + WirePlumber                                                    |
| Filesystem | btrfs with subvolumes:`@`, `@home`, `@log`, `@pkg`, `@snapshots`          |
| Bootloader | GRUB (UEFI; BIOS planned)                                                 |
| Installer  | interactive shell script now, Calamares later                             |
| Settings   | PivOS Settings (`pivos-settings`, Rust + GTK 4): displays, diagnostics     |

The separate `@home` subvolume is what makes a quick reinstall possible: the system
subvolume `@` is recreated while your files and settings stay untouched. The package
cache has its own subvolume `@pkg`; a normal install empties it to save space, a dev
build keeps it so test installs do not download everything again.

## Memory use

Measured with `free -m` ("used") in a QEMU/KVM virtual machine with 2 GB RAM,
after login with the labwc desktop and waybar running:


| Version | Live ISO | Installed system |
| ------- | -------- | :--------------- |
| v0.1    | 416 MB   | 408 MB           |
| v0.2    | 439 MB   | 479 MB           |

## Roadmap

- [X]  **v0.1:** live ISO boots into labwc. The installer wipes a whole disk and installs
  PivOS (btrfs + GRUB). After a reboot you log in to labwc.
- [X]  v0.2: Boot animation, graphical login (greetd + ReGreet), reinstall that keeps @home.
- [X]  v0.2-dev: Reinstall keeps also package cache, linked clipboard between VM and host.
- [ ]  v0.3: CachyOS repositories and kernel, NVIDIA drivers including older (Pascal) GPUs.
- [ ]  Planned to full release: BIOS support, keyboard/locale/timezone selection, own package
  repository, Own installer (optional layers (development, gaming, virtualization), Openbox X11 session), branding.

## Repository layout

```
build.sh       builds the live ISO (copies the archiso releng profile and adapts it)
bin/
  pivos-clipboard-bridge  dev builds: clipboard between Wayland and X11 (VM host clipboard)
installer/
  pivos-install  the installer, run from the live ISO
settings/      PivOS Settings (Rust + GTK 4), built by build.sh
  src/pages/     one module per settings page, registered in pages/mod.rs
skel/          desktop configuration (labwc) for the live user and new users
plymouth/pivos/  boot and shutdown animation (Plymouth theme)
tools/
  check_packages.sh  checks that every listed package exists in the Arch repositories
tests/
  pivos-test     automated tests in a headless VM (no root needed)
packages/      package lists, one package per line (# starts a comment)
  base.txt       always installed: kernel, firmware, networking, browser, file manager
  desktop.txt    always installed: labwc desktop, PipeWire, fonts
  x11.txt        X11 fallback session (Openbox)
  login.txt      graphical login screen
  dev.txt        optional: development tools
  gaming.txt     optional: Steam, GameMode, MangoHud
  vm.txt         optional: QEMU/KVM + virt-manager
  nvidia.txt     prerequisites for the NVIDIA driver
  plymouth.txt   optional: boot animation
  live.txt       extra tools for the live ISO only
  vm-guest.txt   dev builds only: shared clipboard with the VM host
```

## Building and testing

You need an Arch-based host with `archiso` and Rust (`sudo pacman -S rustup && rustup
default stable`; build.sh compiles PivOS Settings as the user who ran sudo), and a UEFI
virtual machine for testing (QEMU/KVM with OVMF, 2 GB RAM and a 20 GB disk are enough).

```
sudo ./build.sh            # final ISO in out/ (xz compression, smaller, slower)
sudo ./build.sh --fast     # test build (zstd compression, bigger, much faster)
sudo ./build.sh --fast --dev  # VM test build: shared clipboard, the installer keeps the package cache
```

Boot the ISO in the VM. A terminal opens with the hint to run the installer:

```
sudo pivos-install
```

The installer downloads packages, so it needs internet. A cable works on its own; for WiFi
connect first. The live ISO uses iwd (the WiFi entry in the launcher opens `iwctl` too):

```
iwctl device list                                    # name of the WiFi device, usually wlan0
sudo iwctl station wlan0 scan
sudo iwctl station wlan0 get-networks                # networks in range
sudo iwctl station wlan0 connect "Network name"      # asks for the password
ping -c 3 archlinux.org                              # check the connection
```

In the installed system NetworkManager takes over: the WiFi entry in the launcher (fuzzel)
opens `nmtui-connect`, or run `nmtui` in a terminal.

It asks for the disk, hostname, user name and password and whether to add the optional
development, gaming, virtualization and X11 layers, shows a plan and asks for confirmation
before anything is changed. Then remove the ISO and reboot.

**Next to Windows:** give a partition instead of a disk (e.g. `nvme0n1p5`). Only that
partition is formatted; GRUB is added to the existing EFI system partition and its boot
menu also offers Windows. Prepare it in Windows: shrink C: in Disk Management, create a
partition in the free space (any format, it is erased), turn off Fast Startup, and turn
off Secure Boot in the firmware settings.

If the disk already holds PivOS, the installer offers a reinstall: the system is
replaced and `/home` is kept. A dev ISO also keeps the package cache and offers a
fresh install that keeps only the cache.

> ⚠️ The installer erases the selected disk or partition. Always test it in a virtual machine first.

### Automated tests

`tests/pivos-test` runs the dev ISO in a headless QEMU/KVM VM, without root and without
touching any real disk (the VM only has qcow2 files from `out/test/`). It needs a dev ISO
in `out/`; the current `installer/`, `packages/`, `skel/`, `bin/` and `plymouth/` are copied
into the running live system, so changing those needs no new ISO. Changes to `build.sh` or
to the live package lists do.

```
sudo ./build.sh --fast --dev
tests/pivos-test static      # syntax, shellcheck, package lists (no VM)
tests/pivos-test live        # the live ISO boots into labwc
tests/pivos-test refuse      # the installer stops on bad input, the disk stays untouched
tests/pivos-test install     # fresh install, boot, graphical login, system checks
tests/pivos-test check       # only the checks of install, on its disk (no download)
tests/pivos-test reinstall   # reinstall of that disk: /home and the cache are kept
tests/pivos-test layers      # reinstall of that disk with all optional layers
tests/pivos-test dualboot    # install to a partition next to a fake Windows, which stays untouched
tests/pivos-test all         # all of the above
tests/pivos-test vm --help   # one VM under manual control: exec, screenshot, keys
```

Results are in `out/test/`: `results.txt`, `shots/*.png` and `logs/*.log`.

## Disclaimer

PivOS is an independent hobby project. It is not affiliated with Arch Linux or CachyOS.

## PivOS Settings

One settings application; each part is a page in `settings/src/pages/` (a new page is a
module with a `PAGE` constant plus one line in `pages/mod.rs`). The search above the
sidebar (or just start typing, Ctrl+F) finds pages by the settings on them, in English and
Czech, ignoring diacritics ("rozliseni" finds Displays); each page lists its keywords.

- **About:** device model, motherboard and firmware, boot mode, OS, kernel, labwc,
  CPU (cores, frequency, x86-64 level for the optimized CachyOS repos), memory and swap,
  GPUs with driver version, displays, disks, network, battery. Copy as text.
- **Appearance:** one palette (PivOS Dark, PivOS Light or your own: eight colours,
  with a contrast check) recolours the whole PivOS desktop: labwc windows and menus,
  waybar, fuzzel, foot, the background colour and the settings app. Other GTK and
  libadwaita apps and browsers follow light/dark and the nearest named accent
  (`color-scheme`, `accent-color`, `gtk-application-prefer-dark-theme`). Generated files
  are in `~/.config/pivos/theme/` and `~/.local/share/themes/PivOS/`; your own `foot.ini`
  and `fuzzel.ini` only get one `include=` line, and a waybar `style.css` you wrote is
  left alone. A palette can colour the active window's title bar (background, accent or
  its own colour). Palettes are JSON files in `~/.config/pivos/palettes/`; Export/Import
  share them (`pivos-settings theme list|apply NAME|export NAME FILE|import FILE`).
- **Displays:** arrange displays by dragging (snaps to edges), resolution, refresh rate,
  rotation, scale, adaptive sync and the primary display for X11 games (Xwayland, which
  labwc does not set). Apply asks for confirmation and reverts after 15 seconds. Kept
  settings go to `~/.config/pivos/displays.json` and labwc's autostart applies them at login
  (`pivos-settings displays apply`); the monitor is found by make/model/serial, so a
  different port still works. A refused layout is explained (which display, VRR/scale/
  rotation or bandwidth).
- **Keyboard:** up to four layouts (searchable list) and the key to switch them, Caps Lock
  as Ctrl or Escape, Compose key, NumLock, key repeat; applied at once (labwc reconfigure).
  Written to `~/.config/labwc/environment.d/50-pivos-keyboard.env` and the `<keyboard>`
  part of `rc.xml`; your own `environment` file is never rewritten.
- **Language:** display language and formats (date, numbers, currency) separately, with a
  preview; more languages are installed with sudo in a terminal. Used after logging in
  again (`environment.d/50-pivos-locale.env` and `~/.config/locale.conf`).
- **Network:** devices and their connections, WiFi (on/off, networks, password, hidden
  networks, forget), VPN (import WireGuard `.conf` or OpenVPN `.ovpn`, on/off) and nmtui
  for the rest. WiFi passwords go to NetworkManager over D-Bus, never on a command line.
- **Sound:** output and input device, connector, volume and mute, volume per application,
  sound card profiles (HDMI or analog). Follows changes made elsewhere.
- **Diagnostics:** one report from the kernel (DRM connectors, EDID), the compositor,
  Xwayland, the saved layout, labwc autostart and the kernel log, with likely problems at
  the top; copy or save it. "Live event log" shows kernel messages, DRM hotplug events and
  compositor output changes while you reproduce a problem.

To try PivOS Settings on another Arch/labwc system without building an ISO:
`tools/install-settings.sh` builds it and installs it for your user (`~/.local/bin` and a
launcher entry); `tools/install-settings.sh --uninstall` removes it.

Command line: `pivos-settings about`, `pivos-settings displays list`, `pivos-settings displays apply`,
`pivos-settings diag`, `pivos-settings --page diagnostics`. The GUI uses GTK's software
renderer (about 25 MB, against 75 to 130 MB with Vulkan/GL) so it also works when the GPU
driver is the problem; override with `GSK_RENDERER`.
