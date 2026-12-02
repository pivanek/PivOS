# Product

<!-- impeccable:product-schema 1 -->

## Platform

linux-desktop

Not one of Impeccable's standard values. PivOS is a Linux distribution; most design
surfaces are native: the settings app (Rust + GTK 4), the labwc desktop (waybar panel,
fuzzel launcher, window theme), the ReGreet login screen and the Plymouth boot animation.
The project website (ISO download, documentation) is a planned `web` surface.

## Users

The public from the start: people who want a light, fast Linux for gaming and
development, including people coming from Windows who expect floating windows that
behave the way they are used to. The author (a developer and gamer, Czech speaker) is
the first user and runs it daily on an NVIDIA GTX 1070 desktop with two monitors.

Their jobs: install once and have a working, fully configured system; play games
(Steam, X11 games through Xwayland); develop software; change everyday settings
(displays, keyboard, language, network, sound) without editing config files; find out
why something misbehaves (displays especially) without being a Linux expert.

## Product Purpose

A minimal Arch/CachyOS-based distribution that can be reinstalled at any time and come
up fully configured with no manual setup, while the home directory is kept. Success:
low memory use after login, a desktop that feels familiar and stable, and settings and
diagnostics that make the system manageable without a terminal.

## Positioning

- **Memory first.** Every component has to justify its RAM; measured in a 2 GB VM after
  login (about 430 to 480 MB used, see README "Memory use"). Heavier desktops (Plasma)
  were rejected for this reason.
- **Reinstall-anytime.** Separate btrfs subvolumes; a reinstall replaces the system and
  keeps home and settings.
- **Classic floating desktop on Wayland** (labwc), X11 (Openbox) as a fallback; no tiling.
- **Own lightweight settings app** instead of a full desktop environment's control panel.

## Operating Context

- Desktop: labwc (Wayland), waybar, fuzzel, foot, swaybg, PipeWire, NetworkManager;
  no display manager beyond greetd + ReGreet.
- Hardware range: from VMs and old laptops to gaming desktops; multiple monitors,
  rotated monitors, NVIDIA (including older Pascal cards on the 580xx driver).
- The settings app is opened briefly, used, and closed; it must start fast and stay
  small (it uses GTK's software renderer, about 30 MB PSS).
- Built and tested by scripts: `build.sh` (ISO), `installer/pivos-install`,
  `tests/pivos-test` (headless QEMU VM with screenshots).

## Capabilities and Constraints

- Settings app pages today: About, Displays, Keyboard, Language, Network (WiFi, wired,
  VPN), Sound, Diagnostics, plus search (English and Czech keywords, diacritics ignored).
  Pages are pluggable (`src/pages/` in the pivos-settings repository).
- Interface text in English; code comments and script messages in English.
- Low RAM outranks storage; no always-running helper processes unless they earn it.
- Settings write their own files (labwc `environment.d`, `~/.config/pivos/`) and never
  rewrite the user's own configuration files.
- Changes that can break the screen (display layout) are applied with a confirmation that
  reverts on its own.
- Undecided: the visual world of the desktop and the settings app (currently stock GTK
  look with a few custom styles), the website's content and stack.

## Brand Commitments

- Name: PivOS. A small nod to beer ("pivo") is welcome as a subtle, occasional touch,
  not a theme: e.g. the app icon at the top left of the settings app, the Plymouth
  boot/shutdown animation (beer mug, `plymouth/pivos/`). The beer motif must not be
  everywhere.
- Do not use the CachyOS brand.

## Evidence on Hand

- Plymouth theme frames and wordmark: `plymouth/pivos/` (`pivos-text.png`,
  `boot-*.png`, `shutdown-*.png`).
- RAM measurements and test results: README "Memory use", `out/test/` (local).
- No logo files beyond the Plymouth assets, no testimonials, no user counts, no download
  statistics. The project is in early development and untested on real hardware other
  than the author's; do not claim otherwise.

## Product Principles

1. Every component justifies its memory and its running time.
2. Familiar beats clever: Windows-like floating windows and plain, predictable settings.
3. Never leave the user stuck: risky changes revert themselves, problems are explained
   in plain words with the cause.
4. Configured from the first boot; a reinstall changes nothing the user set up.
5. Personality in small touches, not in noise.
