# PivOS

**A minimal, reinstall-anytime Arch-based Linux for gaming and development, with a
classic floating-window Wayland desktop.**

> 🚧 **Early development (v0.3 in progress).** The ISO and the installer work in a virtual
> machine and on the author's PC (NVIDIA GTX 1070, two monitors), where PivOS is the daily
> system. There is no ISO to download yet, and no other hardware has been tested.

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
| Base       | Arch Linux + CachyOS repositories and kernel, built with the official `archiso` (`releng` profile) |
| Desktop    | [labwc](https://labwc.github.io/) (Wayland), waybar, fuzzel, foot, swaybg |
| Audio      | PipeWire + WirePlumber                                                    |
| Filesystem | btrfs with subvolumes:`@`, `@home`, `@log`, `@pkg`, `@snapshots`          |
| Bootloader | GRUB (UEFI; BIOS planned)                                                 |
| Installer  | interactive shell script now, Calamares later                             |
| Settings   | PivOS Settings ([own repository](https://github.com/pivanek/pivos-settings), Rust + GTK 4) |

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

Milestones and their criteria are on GitHub:
[milestones](https://github.com/pivanek/PivOS/milestones).

- [X]  **v0.1:** live ISO boots into labwc; the installer wipes a whole disk and installs
  PivOS (btrfs + GRUB); after a reboot you log in to labwc.
- [X]  **v0.2:** boot animation, graphical login (greetd + ReGreet), reinstall that keeps
  `@home`; dev builds keep the package cache and share the clipboard with the VM host.
- [X]  CachyOS repositories and kernel, drivers through `chwd` (NVIDIA 580xx for Pascal).
- [ ]  **v0.3 Daily driver:** PivOS is the author's daily system: memory measured on real
  hardware, apps from the published `[pivos]` repository, all VM tests green, reinstall on
  real hardware keeps `/home`, and every existing part reviewed (keep, improve or rework).
- [ ]  **v0.4 Friends beta:** an ISO as a pre-release, tested on a few friends' PCs with
  other hardware; keyboard, language and time zone chosen in the installer; Secure Boot
  instructions; easy bug reports.
- [ ]  **v1.0:** public release.

## Repository layout

```
build.sh       builds the live ISO (copies the archiso releng profile and adapts it)
bin/
  pivos-clipboard-bridge  dev builds: clipboard between Wayland and X11 (VM host clipboard)
installer/
  pivos-install  the installer, run from the live ISO
skel/          desktop configuration (labwc) for the live user and new users
plymouth/pivos/  boot and shutdown animation (Plymouth theme)
tools/
  check_packages.sh  checks that every listed package exists in the Arch repositories
tests/
  pivos-test     automated tests in a headless VM (no root needed)
packages/      package lists, one package per line (# starts a comment)
  base.txt       always installed: kernel, firmware, networking, browser, file manager
  desktop.txt    always installed: labwc desktop, PipeWire, fonts
  pivos.txt      always installed: PivOS's own packages from the [pivos] repository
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

You need a CachyOS host with `archiso` (the build needs the [cachyos] repository) and
`shellcheck` (`tests/pivos-test static` fails without it), and a UEFI virtual machine for
testing (QEMU/KVM with OVMF, 2 GB RAM and a 20 GB disk are enough). Until the `[pivos]` repository
is published, also a local build of it: clone the apps of `repo/sources.txt` into
`../PivOS-Apps/` and run `tools/pivos-repo.sh --build` (needs Rust: `sudo pacman -S rustup
&& rustup default stable`). The tests run it themselves.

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
tests/pivos-test keep-cache  # dev option 3 on that disk: a fresh install keeping only the cache
tests/pivos-test layers      # reinstall of that disk with all optional layers
tests/pivos-test dualboot    # install to a partition next to a fake Windows, which stays untouched
tests/pivos-test all         # all of the above
tests/pivos-test full        # all + the checks of the optional extensions (before each milestone)
tests/pivos-test published   # install from the published [pivos] only, apps, pacman -Syu, reboot, login
tests/pivos-test vm --help   # one VM under manual control: exec, screenshot, keys
```

Results are in `out/test/`: `results.txt` (readable summary of the last run), `shots/*.png`,
`logs/*.log`, and `runs/`, the record of every run for later analysis:

- `runs/<date-time>-<suite>.jsonl`: a header (git commit, ISO name and date, QEMU version,
  host, start, duration, totals), then one record per check (suite, name, pass / fail /
  skip, duration, detail on failure), per suite, and metrics as numbers (RAM after login,
  RSS per process, boot times, login time, install phases, download size, package count,
  disk use).
- `runs/<run>.notes.md`: a stub the run writes with what changed since the previous run of
  the same suite (commits, ISO, newly failing and fixed checks). The session or person who
  ran the tests completes its "Why" section; the header links it.

The regular suites check only the core app, pivos-settings (installed as a package, it
starts, its autostart commands run). The other apps are optional extensions: they are
tested in their own repositories in `../PivOS-Apps/`, and here by `full` (`all` plus the
extension checks, run by hand before each milestone release) or by any suite with
`--extensions`. An extension adds its checks to `EXTENSIONS` in `tests/pivos-test`.

`published` is not part of `all`: it installs on its own disk (`out/test/published.qcow2`)
with the published `[pivos]` alone (the ISO's copy is removed, nothing is built locally),
checks that every app of `repo/sources.txt` is published and installs, runs `pacman -Syu`,
reboots and logs in. It checks v0.3 criterion 6 in the VM instead of on a real PC. `passwords` installs the
pivos-settings package from the local `[pivos]` build (`out/pivos-repo`).

**VM tests green** means one `tests/pivos-test all` run on a fresh dev ISO built from the
current `dev` branch, with 0 FAIL. `ram` and `passwords` are not part of it. A check that
cannot run because a tool is missing (e.g. shellcheck) counts as a FAIL, not as skipped,
and in `all` an ISO older than `build.sh` or the package lists is a FAIL too.

The VM suites load the host: `static` can run any time, the short `live` and `refuse` when
the host is idle, the long ones (`install`, `reinstall`, `keep-cache`, `layers`, `dualboot`,
`all`, `full`, `published`) only when nothing else needs the machine.

## Disclaimer

PivOS is an independent hobby project. It is not affiliated with Arch Linux or CachyOS.

## PivOS Settings

PivOS's own applications live in their own repositories and are installed as packages
from PivOS's pacman repository `[pivos]`, so they update with `pacman -Syu`:

- [pivanek/pivos-settings](https://github.com/pivanek/pivos-settings) (`pivos-settings`):
  displays, appearance (themes for the whole desktop), keyboard, language, network, sound,
  default apps, packages, system information and diagnostics.
- [pivanek/pivos-shot](https://github.com/pivanek/pivos-shot) (`pivos-shot`): screenshots.
  `Print` saves all monitors to `~/Pictures/Screenshots` and copies them at once;
  `Super+Shift+S` freezes the screen for selecting an area, then Copy, Save or Save as.

Media keys and headset buttons (play/pause, next, previous, stop) go to the player that
was active last, over MPRIS (`playerctl` and `playerctld`): browsers, Spotify, VLC and
other players that support MPRIS. Volume keys change the default output (`wpctl`).

`[pivos]` is published and is meant for PivOS only (CachyOS with its repositories and kernel);
the installer adds it to `pacman.conf`:

```
[pivos]
SigLevel = Optional TrustAll
Server = https://github.com/pivanek/PivOS/releases/download/repo
```

`repo/sources.txt` lists the packages and the repositories that release them. Each app
publishes its package in its own GitHub release (on a version tag); the workflow
`pivos-repo` here takes the latest of each and publishes them with one database in this
repository's release `repo` (by hand from Actions, daily, and when the list changes).
How to release an app: [docs/releasing-an-app.md](docs/releasing-an-app.md).

Locally, `tools/pivos-repo.sh --build` builds every app cloned next to PivOS and makes
`out/pivos-repo` (an app without a local clone comes from its latest release). `build.sh`
copies that into the ISO (or `$PIVOS_REPO`), so installing needs no published repository;
the tests run it themselves. The installed system keeps `[pivos]` only when the published
repository is reachable. Packages are not signed yet.
