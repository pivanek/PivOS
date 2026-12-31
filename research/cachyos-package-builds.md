# Research: building packages for a CachyOS-only system

Ticket: [#13](https://github.com/pivanek/PivOS/issues/13) (parent #10, blocks #12).
Date: 2026-12-31. Status: findings and options only, no decision.

**Question.** PivOS runs only on CachyOS. The app packages (Rust, PKGBUILDs in
`../PivOS-Apps/*/packaging/PKGBUILD`) are built by each app's
`.github/workflows/release.yml` in `archlinux:base-devel`. The [pivos] database is made by
`.github/workflows/pivos-repo.yml` in `archlinux:base`. Does that cause problems on CachyOS
(glibc and library skew, CachyOS-only dependencies, x86-64-v3/v4 repositories,
`makepkg.conf` differences)? Is there a usable CachyOS container image, and what does it cost?

Labels used below: **[verified]** means checked directly (command output on this CachyOS
machine, or a primary source quoted). **[inferred]** means reasoned from verified facts and
not tested.

## Short answer

- With today's PKGBUILDs, building in Arch is **mostly safe and arguably safer** than building
  in CachyOS. The reason is `makepkg.conf`: CachyOS's own `makepkg.conf` and `rust.conf`
  build with `-march=native` and `RUSTFLAGS="-C opt-level=3 -C target-cpu=native"`. In a
  CachyOS container that ties the binary to the CPU of whichever GitHub runner built it.
  Arch builds for baseline x86-64.
- The real risk of the Arch build is **version skew at release time**. CachyOS ships its own
  glibc, gcc-libs, glib2, gtk4 and others, and these are not always the same build as Arch's.
  An Arch-built binary that needs a newer glibc symbol version than CachyOS has at that moment
  would fail to start. pacman cannot catch this, because the runtime `depends` have no
  versions. Today both are on the same release series (glibc 2.44, gcc 16.2.1), so there is
  no problem right now.
- There is **no CachyOS-only dependency today**. All runtime and build dependencies are in
  Arch `[extra]`, and CI builds with `--nodeps` anyway.
- **A maintained CachyOS image exists**: `cachyos/cachyos` (plus `-v3`, `-v4`, `distrobox`) on
  Docker Hub, built daily by CachyOS's own GitHub Actions. It has only a `latest` tag, and it
  is not a different base: it is `archlinux:base-devel` with the CachyOS repositories and
  CachyOS's pacman (and so CachyOS's `makepkg.conf`) added on top.

## 1. What the builds do today [verified, local files]

| Piece | Container | What it does |
|---|---|---|
| `pivos-settings`, `pivos-shot`, `pivos-player` `release.yml` | `archlinux:base-devel` | `pacman -Syu git rust gtk4 ...`, then `tools/build-repo.sh --nodeps` as user `builder` (that is `makepkg --cleanbuild`), uploads `*.pkg.tar.zst` to the tag's release |
| `pivos-chat`, `pivos-overview` | none | no release workflow yet |
| PivOS `pivos-repo.yml` | `archlinux:base` | `tools/pivos-repo.sh --published`: downloads the release packages, runs `repo-add`, uploads to release `repo` |

- All PKGBUILDs set `options=('!lto' '!debug')`. None sets `!buildflags`, and none sets its
  own `RUSTFLAGS` or `target-cpu`.
- `makepkg` exports `RUSTFLAGS` from `makepkg.conf.d/rust.conf` into `build()`
  (`/usr/share/makepkg/buildenv/rust.sh`: `buildenv_vars+=('RUSTFLAGS' ...)`). `!buildflags`
  unsets all of those variables (`buildenv/buildflags.sh`). So `makepkg.conf` does affect
  `cargo build` here.
- The [pivos] database step only runs `repo-add`. It does not compile anything. The pacman in
  Arch and in CachyOS is the same upstream version (core `7.1.0.r9.g54d9411-4`, cachyos
  `...-6`), so the database format is the same. **The `archlinux:base` image is harmless for
  `pivos-repo.yml`.**
- Measured run times from GitHub Actions: pivos-settings release ~2 min 45 s in total
  (container init 17 s, `pacman -Syu` and tools 16 s, makepkg 2 min 2 s). pivos-shot ~2 min
  20 s. pivos-repo job ~18 s (it waited 23 min in the queue on 2026-12-30, which is GitHub
  scheduling, not the image).
- The `pivos-settings` installed on this machine was built by CI (build date matches the CI
  run, 2026-12-03 11:12 UTC). Its highest glibc symbol version is `GLIBC_2.39`
  (`objdump -T`).

## 2. makepkg.conf: Arch vs CachyOS [verified]

Arch (`core/pacman 7.1.0.r9.g54d9411-4`, files extracted from the package):

```
CFLAGS="-march=x86-64 -mtune=generic -O2 -pipe -fno-plt -fexceptions ... -fno-omit-frame-pointer -mno-omit-leaf-frame-pointer"
LTOFLAGS="-flto=auto"
OPTIONS=(strip docs !libtool !staticlibs emptydirs zipman purge debug lto)
RUSTFLAGS="-C force-frame-pointers=yes"          # makepkg.conf.d/rust.conf
```

CachyOS (`cachyos/pacman`, `/etc/makepkg.conf` here is marked `[unmodified]` by
`pacman -Qii`; the same values are in
[CachyOS-PKGBUILDS/pacman/makepkg.conf](https://github.com/CachyOS/CachyOS-PKGBUILDS/blob/master/pacman/makepkg.conf)
and [rust.conf](https://github.com/CachyOS/CachyOS-PKGBUILDS/blob/master/pacman/rust.conf)):

```
CFLAGS="-march=native -O3 -pipe -fno-plt -fexceptions ..."
LTOFLAGS="-flto=auto"
OPTIONS=(strip docs !libtool !staticlibs emptydirs zipman purge !debug lto !autodeps)
RUSTFLAGS="-C opt-level=3 -C target-cpu=native"
```

Consequences:

- **Arch build**: the Rust code is built for baseline x86-64 (Rust's default target, no
  `target-cpu`). It runs on any x86-64 CPU that CachyOS supports, including the generic
  `[cachyos]`-only installs. [verified flags; portability inferred from Rust defaults]
- **CachyOS container build**: the image ships CachyOS's pacman (see section 4), so
  `target-cpu=native` would apply, and native means the GitHub runner's CPU. GitHub does not
  promise a CPU model for hosted runners. If a runner has AVX-512, the binary may use AVX-512
  and crash with SIGILL on desktops without it (including many Intel desktop CPUs). Results
  could even differ from one release to the next. [inferred; that the image ends up with
  CachyOS's `makepkg.conf` is also inferred: pacman replaces an unmodified backup file on
  upgrade, and the Dockerfile does not touch `makepkg.conf`. Not checked by pulling the
  image.]
- **Local build on this machine** (`tools/build-repo.sh`, or `tools/pivos-repo.sh --build`):
  same `target-cpu=native`, so the binaries are tuned to this CPU. That is fine for this
  machine, but such packages should not be given to friends (v0.4 Friends beta). The
  published [pivos] uses `--published` (CI builds only), so it is not affected today.
  [verified flags; consequence inferred]
- LTO makes no difference: every PKGBUILD has `!lto`, and Cargo's own profile decides. Debug
  packages: Arch enables `debug` by default, but the PKGBUILDs set `!debug`.
  `pivos-repo.sh` already filters out `-debug-` packages.

## 3. Library and glibc skew between Arch and CachyOS repositories

[verified] CachyOS repositories go **above** Arch's, and Arch `[core]`, `[extra]` and
`[multilib]` stay enabled ([CachyOS wiki: Optimized Repositories](https://wiki.cachyos.org/features/optimized_repos/):
CachyOS "recompiles Arch Linux packages specifically for the x86-64-v3, x86-64-v4, and Zen4+
architectures"). On this machine, from sync databases dated 2026-12-28 to 2026-12-30:

| Package | CachyOS (repo) | Arch |
|---|---|---|
| glibc | 2.44+r98+gdbfe61f146a2-2 (cachyos-v3) | 2.44+r95+ga19add984c22-1 (core) |
| gcc-libs | 16.2.1+r501+g4c5507b1d4e9-2 (cachyos-v3) | 16.2.1+r23+gd564253eb6c8-1 (core) |
| gtk4 | 1:4.24.2-1.1 (cachyos-extra-v3) | 1:4.24.2-1 (extra) |
| glib2 | 2.90.3-1.1 (cachyos-core-v3) | (extra) |
| clang / llvm-libs | 23.1.7-3 (cachyos-v3) | 23.1.7-4 (extra) |
| mesa | 3:26.3.3-1 (cachyos-v3) | 1:26.3.3-1 (extra) |
| rust | not in CachyOS repos, Arch's is used | 1:1.101.0-1 (extra) |

Reading:

- Most packages in `cachyos-*-v3` are Arch PKGBUILDs rebuilt with a `.1` pkgrel suffix: same
  upstream version, same sonames. Linking against Arch's gtk4 or glib2 gives a binary that
  works with CachyOS's. [verified versions; ABI identity inferred]
- glibc and gcc are CachyOS's **own** builds, from different git snapshots of the same
  release (glibc 2.44, gcc 16.2.1). glibc is backwards compatible, and symbol versions only
  change between releases (2.44 to 2.45), so skew inside one release does no harm.
  [inferred, standard glibc symbol versioning]
- **The failure case**: Arch moves to a new glibc release (they come about twice a year)
  before CachyOS does, and a release is built in that window. The binary may then need a
  `GLIBC_2.45` symbol that CachyOS users do not have yet ("version GLIBC_2.45 not found").
  The other direction (CachyOS ahead of Arch) is harmless for an Arch-built binary. The same
  holds for any library that gains new symbol versions. The window is short (CachyOS follows
  Arch closely), but it is real, and pacman does not see it because `depends=('glibc')` has
  no version. [inferred; not observed]
- A Rust binary only needs the glibc symbols it actually uses. pivos-settings needs at most
  `GLIBC_2.39` today, well below the current 2.44, so a new glibc release would only matter
  if the code (or Rust std) starts using new functions. [verified current value; risk
  inferred]

## 4. CachyOS-only dependencies and v3/v4 repositories

- [verified] Every runtime `depends` and `makedepends` of the four PKGBUILDs (gtk4, glib2,
  gcc-libs, glibc, wlr-randr, libpulse, networkmanager, gsettings-desktop-schemas, grim,
  wl-clipboard, pipewire, cargo, clang) is in Arch `[core]` or `[extra]`.
- [verified] CI runs `makepkg --nodeps`, so a **runtime** dependency on a CachyOS-only package
  (for example `chwd`, `cachyos-settings`, `linux-cachyos`) would not break the Arch build.
  Only a **build-time** need (headers or libraries that exist only in CachyOS repositories)
  would. No app has one today.
- v3/v4: building in Arch links against generic Arch libraries. On a v3 or v4 CachyOS system
  the binary loads the v3/v4 builds of the same libraries (same sonames), which is how
  CachyOS itself mixes `[cachyos]`, `[cachyos-v3]` and Arch `[extra]`. There is no reason to
  build the apps against the v3 libraries. Whether the **apps' own code** should be built for
  x86-64-v3 is a separate choice (see option D). [inferred]
- The dynamic loader on this machine reports `x86-64-v3 (supported, searched)` and no v4
  [verified, `ld-linux-x86-64.so.2 --help`]. PivOS cannot assume every user is on v3: CachyOS
  supports generic x86-64 machines with only `[cachyos]`.

## 5. The CachyOS container images [verified]

Source: [github.com/CachyOS/docker](https://github.com/CachyOS/docker) (not archived, last push
2026-10-18). Docker Hub, `hub.docker.com/v2/repositories/cachyos/`, read on 2026-12-31:

| Image | Pulls | Last updated | Size (compressed) |
|---|---|---|---|
| `cachyos/cachyos` | 115k | 2026-12-30 | 330 MB |
| `cachyos/cachyos-v3` | 210k | 2026-12-30 | 431 MB |
| `cachyos/cachyos-v4` | 14k | 2026-12-30 | n/a |
| `cachyos/distrobox` | 2.7k | 2026-12-30 | n/a |
| `cachyos/docker-makepkg(-v3,-v4,-znver4)` | ~0.6k to 1.5k | 2024-11-02 | stale, do not use |
| for comparison `archlinux:base-devel` / `:base` | official image | 2026-12-29 | 312 MB / 131 MB |

How it is made (Dockerfile and workflow in that repository):

- `FROM archlinux:base-devel`, then `pacman -Syu`, `pacman-contrib git openssh sudo curl`,
  CachyOS key `F3B607488DB35A47` fetched from keyserver.ubuntu.com and locally signed, then
  `cachyos-keyring cachyos-mirrorlist cachyos-v3-mirrorlist cachyos-v4-mirrorlist cachyos-hooks`,
  another `-Syu`, and the layers are squashed with `FROM scratch`. No `makepkg.conf` changes
  of its own.
- `pacman.conf` of the base image: `[cachyos]`, `[core]`, `[extra]`, `[multilib]`. The `-v3`
  image is built `FROM cachyos/cachyos:latest` with a v3 `pacman.conf` and another `-Syu`.
- Rebuilt by GitHub Actions on a schedule (daily, 13:41 UTC), on push, and by hand, and pushed
  to Docker Hub as **`latest` only**: there are no dated or versioned tags (the tag list has
  1 entry). An exact image can only be pinned by digest.

Cost and reliability:

- Pull size is about the same as `archlinux:base-devel` (330 vs 312 MB), so container init
  should be roughly the 12 to 17 s seen today. [inferred]
- `pacman -Syu` in the job would hit CachyOS mirrors as well as Arch mirrors. This project
  has already seen CachyOS mirror trouble (CLAUDE.md, "Known gotchas": HTTP/2
  PROTOCOL_ERROR, slow mirrors). That is one more set of servers that can fail a release.
  [verified that the problem exists locally; its frequency in CI is unknown]
- Single maintainer organisation, `latest` only, no published support promise: a broken
  nightly image would break releases until it is fixed. The official Arch image has more
  eyes on it and dated tags. [inferred]
- No build was run in the CachyOS image for this research.

## 6. Options (trade-offs, no decision)

**A. Keep `archlinux:base-devel` as it is.**
+ Works today, fastest and simplest, official image, generic x86-64 binaries.
- The glibc/library skew window (section 3) is unguarded. A CachyOS-only build dependency
  would be impossible later.

**B. A + a CachyOS smoke test after the build.**
A second job in `cachyos/cachyos-v3:latest` installs the freshly built package with
`pacman -U` (that resolves its runtime deps from CachyOS repositories) and checks the
binary with `ldd` / starts it with `--version` or under a headless GTK check.
+ Catches "GLIBC_x not found" and missing libraries before the release is published,
  without changing how the package is built.
- Roughly +1 min and a dependency on CachyOS mirrors and the `latest` image (a failing
  mirror blocks a release, which is arguably the right failure mode).

**C. Build in `cachyos/cachyos` (generic image) instead.**
+ Links against exactly what CachyOS ships, so no skew. CachyOS-only build deps become
  possible.
- **Must neutralise `target-cpu=native` / `-march=native`**, otherwise the binary depends
  on the runner's CPU: `options=(... !buildflags)` in the PKGBUILDs, or an explicit
  `RUSTFLAGS` / `MAKEPKG_CONF`, or overwrite `makepkg.conf.d/rust.conf` in the job.
  `latest`-only image, extra mirrors, slightly more to maintain.

**D. Decide the CPU level explicitly, wherever the build runs.**
Set it in the PKGBUILD (`export RUSTFLAGS="-C target-cpu=x86-64"` or `x86-64-v3`), or use
`!buildflags`, so the result no longer depends on whichever `makepkg.conf` the build host
has. It also makes local builds (`tools/pivos-repo.sh --build`) portable.
+ Removes the biggest hidden difference between the two hosts. Cheap.
- `x86-64-v3` would exclude generic-only CachyOS machines. The gain for small GTK apps is
  likely negligible (the Phoronix and CachyOS benchmarks are about heavy workloads).
  Separate v3 packages would mean two [pivos] repositories.

**E. Arch container + CachyOS repositories added by hand** (what the CachyOS Dockerfile
does, done in the job): key, keyring, mirrorlist, `[cachyos-v3]`.
+ Same result as C with a pinned, dated Arch base.
- More workflow code to maintain, the same mirror dependency, and installing CachyOS's
  pacman brings the same `makepkg.conf` issue unless pacman is kept from `[core]`.

**F. Build on the developer's CachyOS machine** (local `--build`, upload by hand).
+ Exactly the target system.
- Native CPU flags (section 2), not reproducible, manual work. The release flow moves away
  from CI.

These can be combined. For example, D is independent of A, B and C, and A + B + D keeps the
current setup and adds the two missing safeguards.

## Open points (not verified)

- The real `makepkg.conf` inside `cachyos/cachyos:latest` (pull the image and
  `cat /etc/makepkg.conf.d/rust.conf`). Expected: CachyOS's, with `target-cpu=native`.
- Build time and failure rate of a real build in the CachyOS image on GitHub Actions.
- Which CPU models GitHub's `ubuntu-latest` runners currently have (AVX-512 or not).
- How long CachyOS lags Arch on a glibc release in practice (watch the next 2.45 bump).

## Sources

- Local: `.github/workflows/pivos-repo.yml`, `tools/pivos-repo.sh`, `repo/sources.txt`;
  `/home/pivanek/Projects/PivOS-Apps/{pivos-settings,pivos-shot,pivos-player}/.github/workflows/release.yml`,
  `*/packaging/PKGBUILD`, `pivos-settings/tools/build-repo.sh`.
- Local commands on CachyOS (2026-12-31): `pacman -Si/-Sl/-Qii`, `/etc/makepkg.conf`,
  `/etc/makepkg.conf.d/rust.conf`, `/usr/share/makepkg/buildenv/{rust,buildflags}.sh`,
  `objdump -T /usr/bin/pivos-settings`, `ld-linux-x86-64.so.2 --help`.
- Arch `core/pacman-7.1.0.r9.g54d9411-4` package (from fastly.mirror.pkgbuild.com),
  `etc/makepkg.conf` and `etc/makepkg.conf.d/rust.conf`. gitlab.archlinux.org and
  wiki.archlinux.org blocked automated reads, so the package itself was used.
- [CachyOS-PKGBUILDS: pacman/makepkg.conf, pacman/rust.conf](https://github.com/CachyOS/CachyOS-PKGBUILDS/tree/master/pacman)
- [CachyOS/docker](https://github.com/CachyOS/docker): README, Dockerfile, Dockerfile-v3,
  pacman.conf, .github/workflows/docker-cachyos.yml
- Docker Hub API: `hub.docker.com/v2/repositories/cachyos/`,
  `.../cachyos/cachyos/tags`, `.../library/archlinux/tags`
- [CachyOS wiki: Optimized Repositories](https://wiki.cachyos.org/features/optimized_repos/)
- GitHub Actions run timings: `gh run view` for pivos-settings 47093511561, pivos-shot
  48116858164, PivOS 52861948715.
