# Releasing an app

One checklist for every PivOS app in `../PivOS-Apps` (one repository per app: pivos-settings,
pivos-shot, pivos-player, pivos-overview). A release puts the app's package into its GitHub
release; the `pivos-repo` workflow of this repository then publishes it in `[pivos]`, so
installed systems get it with `pacman -Syu`.

## Checklist

1. **Version.** Bump `version` in the app's `Cargo.toml` (then `cargo build` to update
   `Cargo.lock`). Every change to the package is a new version, also a change only in
   `packaging/PKGBUILD`: pivos-settings 0.1.2 -> 0.1.3. `pkgrel` stays 1; `pkgver` comes
   from `Cargo.toml`.
2. **Tests, locally.** `cargo test --release`, `tools/test-headless.sh` where the app
   has it, and `tools/measure-ram.sh` where the app has it (pivos-settings, pivos-overview).
   They do not run in CI.
3. **Local package.** `tools/build-repo.sh` builds the package the way the release workflow
   does (and runs `cargo test` in the PKGBUILD's `check()`).
4. **Commit and tag.** Commit "<app> X.Y.Z", tag `vX.Y.Z`, push the commit and the tag:

   ```
   git tag vX.Y.Z && git push origin main vX.Y.Z
   ```

   `.github/workflows/release.yml` checks that the tag matches `Cargo.toml`, builds the
   package on `archlinux:base-devel` and creates the release `vX.Y.Z` with the package.
5. **Publish `[pivos]`.** In this repository: Actions > pivos-repo > Run workflow (it also
   runs once a day). Check its log: every package of `repo/sources.txt` is listed.

## What an app needs before it is listed in `repo/sources.txt`

- `packaging/PKGBUILD`, `tools/build-repo.sh` and `.github/workflows/release.yml`, the same
  as the other apps (copy from pivos-shot and change the names and build dependencies).
- A public GitHub repository `pivanek/<app>` with at least one release made by that
  workflow.

## Rules

- **Build for baseline x86-64.** Every PKGBUILD calls `_baseline_cpu` in `build()` and
  `check()`: CachyOS's `makepkg.conf` would otherwise tune a local build (also the one in
  the ISO) for the build machine's CPU.
- **`release.yml` is a copy in every app.** A change to it is made in all apps at once;
  only the build dependencies and the release notes differ.
- Packages are not signed yet (planned for v0.4).
