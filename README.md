# PivOS

**A minimal, reinstall-anytime Arch-based Linux for gaming and development, with a
classic floating-window Wayland desktop.**

> 🚧 **Early development.** PivOS is being rebuilt from scratch, step by step. Right
> now the repository contains only the package lists. There is no ISO to download
> yet, and nothing here is ready for real hardware.

## Why PivOS

- **Low memory use comes first.** Every component has to justify its RAM. The
  previous prototype (v0.3) used about 465 MB after login in a VM, with the desktop
  running.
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
| Filesystem | btrfs with subvolumes:`@`, `@home`, `@log`, `@pkg`, `@snapshots`          |
| Bootloader | GRUB (UEFI; BIOS planned)                                                 |
| Installer  | interactive shell script now, Calamares later                             |

The separate `@home` and `@pkg` subvolumes are what make a quick reinstall possible.
The system subvolume can be recreated while your files and the package cache stay
untouched. On a slow connection, that means almost nothing has to be downloaded again.

## Roadmap

- [ ]  **v1:** live ISO boots into labwc. The installer wipes a whole disk and installs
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

The ISO build script, the installer and the desktop configuration will be added
as v1 takes shape.

## Building and testing

Build instructions will appear here with v1. Expect to need:

- an Arch-based host with `archiso`
- a UEFI virtual machine for testing (QEMU/KVM with OVMF, 2 GB RAM is enough)

> ⚠️ The installer erases the selected disk. Always test it in a virtual machine first.

## Disclaimer

PivOS is an independent hobby project. It is not affiliated with Arch Linux or CachyOS.
