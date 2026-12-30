# PivOS: notes for Claude

Minimal Arch/CachyOS-based distro for gaming and development: labwc (Wayland, floating
windows), reinstall-anytime (btrfs, @home kept), low RAM first.

- Goal, users, positioning: `PRODUCT.md`. Visual design: `DESIGN.md`.
- Layout, building, installing, tests, memory measurements: `README.md`.
- Plans and open work: GitHub Issues, one wayfinder map per subproject (see Agent skills).
- Apps (pivos-settings, -shot, -player, -chat, -overview) live in `../PivOS-Apps`,
  one repository each, shipped as packages through the [pivos] repository (`repo/sources.txt`).

## The user

- Writes in Czech; developer and gamer. Daily machine: NVIDIA GTX 1070 (Pascal), two monitors.
- Wants Windows-like floating windows, no tiling (no Hyprland, no sway), US keyboard.

## Rules

- Answer in Czech, short and practical. Code comments, script messages, package lists,
  configs and issues in English.
- Never claim untested things work; say clearly what was verified and how.
- Code that wipes disks: always with confirmation, and test it in a VM first.
- With errors, work from the logs and screenshots the user sends.
- After every pivos-settings change, run its RAM check
  (`../PivOS-Apps/pivos-settings/tools/measure-ram.sh`).

## What Claude can and cannot run

- `tests/pivos-test` (headless QEMU/KVM, no root): yes, run it yourself. `install` downloads
  over 1 GB and takes long: run it in the background. Results: `out/test/`.
- Building the ISO needs `sudo`, so the user runs it: `sudo ./build.sh --fast --dev`.
  Needed only after changing `build.sh` or the live package lists; the tests copy the
  working tree (installer, packages, skel, bin, plymouth) into the running VM.
- Build host must be CachyOS (build.sh needs the [cachyos] repo).

## Known gotchas

- Mirror failures during build (HTTP/2 PROTOCOL_ERROR, slow mirrors): rerun, or
  `sudo cachyos-rate-mirrors`.
- "Possibly missing firmware for module" during mkinitcpio is normal.
- GTX 1070 is Pascal: nvidia-open does not support it; chwd should pick nvidia-580xx
  (not yet verified on real hardware).

## Agent skills

### Issue tracker

GitHub Issues in pivanek/PivOS (also for the apps in ../PivOS-Apps, by label). See `docs/agents/issue-tracker.md`.

### Domain docs

Single-context: `GLOSSARY.md` and `docs/adr/` at the repo root, created when needed. See `docs/agents/domain.md`.
