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
  no manual setup afterwards. A reinstall should keep your home and your downloaded
  packages.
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
| Filesystem | btrfs with subvolumes: `@`, `@home`, `@log`, `@pkg`, `@snapshots`          |
| Bootloader | GRUB (UEFI; BIOS planned)                                                 |
| Installer  | interactive shell script now, Calamares later                             |

The separate `@home` and `@pkg` subvolumes are what make a quick reinstall possible.
The system subvolume can be recreated while your files and the package cache stay
untouched. On a slow connection, that means almost nothing has to be downloaded again.

## Memory use

Measured with `free -m` ("used") in a QEMU/KVM virtual machine with 2 GB RAM,
after login with the labwc desktop and waybar running:

| Version | Live ISO | Installed system |
| ------- | -------- | ---------------- |
| v0.1    | 416 MB   | 408 MB           |

## Roadmap

- [x]  **v0.1:** live ISO boots into labwc. The installer wipes a whole disk and installs
  PivOS (btrfs + GRUB). After a reboot you log in to labwc.
- [ ]  **v2:** optional layers (development, gaming, virtualization), graphical login
  (greetd + ReGreet), Openbox X11 session, a boot animation.
- [ ]  v3: Reinstall that keeps @home, plus btrfs snapshots with
  rollback from the boot menu.
- [ ]  v3-dev: The package cache.
- [ ]  v4: CachyOS repositories and kernel, NVIDIA drivers including older (Pascal) GPUs.
- [ ]  Public release: BIOS support, keyboard/locale/timezone selection, own package
  repository, branding, Calamares installer.

## Repository layout

```
build.sh       builds the live ISO (copies the archiso releng profile and adapts it)
installer/
  pivos-install  the installer, run from the live ISO
skel/          desktop configuration (labwc) for the live user and new users
tools/
  check_packages.sh  checks that every listed package exists in the Arch repositories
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
```

## Building and testing

You need an Arch-based host with `archiso`, and a UEFI virtual machine for testing
(QEMU/KVM with OVMF, 2 GB RAM and a 20 GB disk are enough).

```
sudo ./build.sh            # final ISO in out/ (xz compression, smaller, slower)
sudo ./build.sh --fast     # test build (zstd compression, bigger, much faster)
sudo ./build.sh --fast --dev  # VM test build: shared clipboard, the installer keeps the package cache
```

Boot the ISO in the VM. A terminal opens with the hint to run the installer:

```
sudo pivos-install
```

It asks for the disk, hostname, user name and password, shows a plan and asks for
confirmation before anything is changed. Then remove the ISO and reboot.

> ⚠️ The installer erases the selected disk. Always test it in a virtual machine first.

## Disclaimer

PivOS is an independent hobby project. It is not affiliated with Arch Linux or CachyOS.
