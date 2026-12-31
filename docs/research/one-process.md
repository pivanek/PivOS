# Research: one process for several PivOS apps

Issue: [#25](https://github.com/pivanek/PivOS/issues/25) (parent #15, blocks #26).
Question: could pivos-settings, pivos-shot, pivos-overview and pivos-player run as one
process to save RAM, and what would that really save? A shared Rust crate is the smaller
alternative. Measured and written on 2026-12-31. No app code was changed.

## Short answer

- A second GTK 4 process costs about **12 MB PSS more** than a second window in a process
  that is already running. A second window costs about **2 MB**. So merging two apps that
  are **open at the same time** saves about **10 MB** per merged app (see
  [Measurements](#measurements)).
- It saves that **only while the apps are open together**. pivos-shot and pivos-overview
  exit after use, and pivos-settings is opened briefly. Today they use **0 MB** between uses.
  A resident host process with no window open measured about **26 MB PSS**. That is almost
  the whole cost of one GTK process, paid all the time.
- Most of each app's memory belongs to the app itself: frozen screen images in shot,
  window thumbnails in overview, pages in settings. Merging does not remove that.
- A shared Rust crate saves **no RAM** (Rust links statically, so each binary carries its
  own copy). The duplicated code is small: 0.4 to 2.3 MB of resident binary per app. What
  a shared crate buys is consistency and less code to maintain.

## What the apps duplicate today

Taken from each repository's `Cargo.toml`, `README.md`, `CLAUDE.md` and source in
`PivOS-Apps/` (December 2026).

| | settings | shot | overview | player |
|---|---|---|---|---|
| Lines of Rust (src/) | ~11 900 | ~1 100 | ~1 400 | ~2 600 |
| Dependencies besides gtk4 0.11 | serde, libc, gio-unix, x11rb, wayland-client (displayd) | none | wayland-client/-protocols, libc, glib-unix | symphonia, cpal (PipeWire), rtrb |
| App ID / instance model | `org.pivos.Settings`, unique in release (second start raises the window), `NON_UNIQUE` in debug builds | `org.pivos.Shot`, default flags | `org.pivos.Overview`, `NON_UNIQUE` plus its own pid file and SIGTERM toggle | `org.pivos.Player`, `HANDLES_OPEN` (second start passes its files to the first) |
| Lifetime | while the window is open | exits after the shot | exits after use | while the window is open |
| Renderer | sets `GSK_RENDERER=cairo` | same | cairo; `PIVOS_OVERVIEW_GPU=1` switches to GL | same as settings |
| Theme / CSS | full `pv_*` palette from `style.css` and theme.rs | its own small CSS | its own CSS, reads only `~/.config/pivos/theme/background` | its own CSS |
| Memory tuning | `mallopt(M_ARENA_MAX, 1)` | none | `malloc_trim(0)` after thumbnails | none |

Duplicated code: the cairo default (4 copies), loading CSS and the palette (4 different
implementations), single-instance handling (3 different mechanisms), and in settings the
file helpers (`files.rs`: `config_home`, `write_atomic`) that the other apps would also
need if they stored settings. All four link the same GTK 4, GLib, cairo, pango and
fontconfig shared libraries. These are mapped once per process, and the kernel shares
their clean pages between processes (see the next section).

## How the memory is counted (Linux)

- Kernel `proc` documentation
  ([docs.kernel.org/filesystems/proc.html](https://docs.kernel.org/filesystems/proc.html)):
  - RSS is the part of a mapping that is resident.
  - PSS counts each page divided by the number of processes that share it.
  - A page mapped exactly once is "private".
  - `smaps_rollup` sums the `smaps` fields over all of a process's mappings.
- Consequence 1: the read-only code of `libgtk-4.so` is in RAM once, however many GTK
  processes run. Starting a second process does not load GTK a second time. What a second
  process does duplicate:
  - pages of the shared libraries that the dynamic loader writes to. In the probe these were
    1.8 MB of `r--p` (relocated read-only data) plus 0.7 MB of `rw-p` (`.data`) per process.
  - GTK's and GLib's start-up heap: the CSS theme, the icon theme, fontconfig, type
    registration.
  - its own Wayland connection and buffers.
- Consequence 2: the PSS of one app depends on what else is running. With no other GTK 4
  process, all of GTK's pages count as that app's own. On the user's desktop at the time
  of measurement, the only process that mapped `libgtk-4` was the user's pivos-player.
  So on PivOS there is usually no other GTK 4 process to share the pages with.

## Measurements

Setup:

- Headless labwc (`WLR_RENDERER=pixman`, 1920x1080 outputs), one private D-Bus session,
  `GDK_DEBUG=no-portals GIO_USE_VFS=local`, empty `XDG_CONFIG_HOME` and `HOME`. This is the
  same method as `pivos-settings/tools/measure-ram.sh`.
- Values read from `/proc/PID/smaps_rollup` 5 s after start.
- Host: CachyOS, gtk4 4.24.2, glib2 2.90.2. The release binaries already built in each
  app's `target/release/` were used.
- Scripts and the probe are in the [Appendix](#appendix-how-to-reproduce).

### Probe: second window vs. second process

The probe is a minimal gtk4-rs 0.11 app, built like the apps (`lto`, `strip`), with
cairo. Each window holds 25 rows (label, button, switch), an entry and a scrolled window.
3 runs each; the runs differed by less than 0.4 MB.

| Case | RSS | PSS (sum) | USS |
|---|---|---|---|
| 1 process, 1 window | 45.8 | 28.5 | 22.7 |
| 1 process, 2 windows | 48.8 | 30.4 | 23.6 |
| 1 process, 4 windows | 54.7 | 34.4 | 25.8 |
| 2 processes, 1 window each | 47.7 + 45.6 | **40.9** | 8.8 + 8.5 |
| 1 process, 1 window opened then closed, kept running (`hold`) | 44.5 | **26.3** | 20 |
| same after 4 windows were opened and closed | 47.3 | **29.2** | 23 |

All values in MB.

- A second window: **+1.9 MB PSS**. A second process: **+12.4 MB PSS**. Merging the two
  processes into one saves 40.9 - 30.4 = **10.5 MB**.
- Where the 10.5 MB comes from (per-mapping breakdown, `DETAIL=1`):
  - private anonymous memory (heap): +4.8 MB
  - written pages of shared libraries: +4.6 MB (2.8 MB private in each process)
  - Wayland buffers and small mapped files: +1 MB
- Closing every window does not give the memory back. A host with no window open still
  used 26 to 29 MB PSS. A resident host would cost that all the time.
- USS is misleading here. With only one GTK process, the GTK library pages count as its
  "private" memory (22.7 MB). With two processes the same pages are shared and drop out of
  USS (8.8 MB each).

### The real apps

Each app alone, then all four at the same time in one labwc. One 1080p output; overview
with 4 foot windows. Player idle with an empty queue, not playing. Shot in `region` mode,
with its overlay on screen.

| App | Alone: RSS | Alone: PSS | Together: PSS | Of which own heap (anon) | Of which buffers (shm) |
|---|---|---|---|---|---|
| pivos-settings `--page about` | 56.7 | 35.7 | 22.3 | 7.7 | 3.7 |
| pivos-player (idle) | 50.7 | 33.5 | 19.2 | 5.8 | 1.1 |
| pivos-overview (4 windows) | 61.5 | 44.2 | 30.7 | 10.1 | 11.9 |
| pivos-shot region | 62.7 | 46.8 | 34.0 | 17.8 | 7.9 |
| **Sum** | | 160.2 | **106.2** | | |

All values in MB.

- Run at the same time as separate processes, the four already share the libraries:
  106 MB, not 160 MB.
- As one process, an **estimate** (not measured) is 106 - 3 × ~10.5 ≈ **75 MB**. That
  saves about 30 MB, but only at a moment when all four are open together, which almost
  never happens.
- Realistic overlaps:
  - player plus settings: about 10 MB saved while settings is open
  - player plus shot or overview: about 10 MB saved for the seconds the tool is open
  - shot, overview or settings alone, which is most of the time: nothing saved, and a
    resident host costs about 26 MB more than today's 0 MB
- shot's and overview's memory is mostly their own content (frozen screen images,
  thumbnails: anon plus shm, 20 to 26 MB). A shared process keeps that content.
- These numbers differ from the ones in the READMEs because the setup differs. Examples:
  - shot README: 57 MB RSS, measured with two 720p outputs (here: one 1080p output)
  - overview README: about 30 MB PSS, measured with 8 windows and a gles2 labwc on the
    host (here: 4 windows, pixman)

## How others do it (primary sources)

- **GApplication single instance**
  ([docs.gtk.org/gio/class.Application.html](https://docs.gtk.org/gio/class.Application.html)):
  - Only one application with a given ID runs per session. That instance is the "primary
    instance".
  - A later start passes its arguments to the primary instance. On Linux this goes over
    the D-Bus session bus, and the later process then exits.
  - The use count is changed with `g_application_hold()` / `g_application_release()`.
    When it drops to zero, the application exits. `inactivity-timeout` keeps it alive for
    a while after it becomes idle.
  - GtkApplication: "GTK will keep the application running as long as it has any windows"
    ([add_window](https://docs.gtk.org/gtk4/method.Application.add_window.html)).
  - pivos-settings and pivos-player already use this model, one process per app.
- **Flags**
  ([ApplicationFlags](https://docs.gtk.org/gio/flags.ApplicationFlags.html)):
  - `G_APPLICATION_IS_SERVICE`: "run as a service". It waits up to 10 seconds for an
    activation message.
  - `G_APPLICATION_IS_LAUNCHER`: does not try to become the primary instance.
  - `G_APPLICATION_NON_UNIQUE`: no single-instance negotiation; everything happens in the
    local process. pivos-overview and debug builds of settings use it.
- **D-Bus activation**:
  - Desktop Entry Specification, section 8, "D-Bus Activation"
    ([specifications.freedesktop.org/desktop-entry/latest/dbus.html](https://specifications.freedesktop.org/desktop-entry/latest/dbus.html)):
    - the app provides a D-Bus service named after its desktop file ID (for example
      `org.pivos.Shot`)
    - it implements `org.freedesktop.Application` (`Activate`, `Open`, `ActivateAction`)
  - D-Bus specification
    ([dbus-specification.html](https://dbus.freedesktop.org/doc/dbus-specification.html)):
    unless `NO_AUTO_START` is set, the bus starts a program to own the destination name
    before it delivers the message.
  - So the bus can start a host on demand and let it exit when it is idle. That avoids a
    host that stays resident all the time, but it does not change the numbers above while
    the host is up.
  - None of the PivOS desktop files set `DBusActivatable` today.
- **Resident host with windows on demand**: one GApplication process that is held
  (`hold`, or `IS_SERVICE` plus `inactivity-timeout`). It opens a window per tool and is
  triggered by actions or D-Bus calls. The key binding runs a small launcher, which is
  what a GApplication remote instance already is: it starts, forwards, exits.

## Costs and limits of one process

- **A crash takes all of them down.** A panic in the player's decoder thread or in
  overview's Wayland capture code would also close an open Settings window. Today each
  app fails alone.
- **One renderer per process.** GTK reads `GSK_RENDERER` once per process and caches it in
  a static variable (`get_renderer_for_env_var` in
  [gsk/gskrenderer.c](https://github.com/GNOME/gtk/blob/main/gsk/gskrenderer.c)). The only
  other override is a per-`GdkDisplay` value. Overview's opt-in GPU mode
  (`PIVOS_OVERVIEW_GPU=1`) and the cairo default of the other apps therefore cannot be
  mixed by setting the environment variable.
  - If the host used GL once, the GPU driver's memory would be in the shared process. On
    NVIDIA the overview README puts that at ~100 MB.
  - Whether that memory is freed after unrealize was **not verified**.
- **Process-wide settings collide.** `mallopt(M_ARENA_MAX, 1)` in settings, `malloc_trim`
  in overview, `prctl(PR_SET_PDEATHSIG)` children in settings, the environment
  (`GSK_RENDERER`), signal handling (overview's SIGTERM toggle) and the GApplication ID all
  belong to the whole process.
- **Idle resident cost.** About 26 MB PSS with no window, against 0 MB today for shot,
  overview and settings between uses.
- **Heap is not returned.** After windows close, the heap stays (26 → 29 MB after 4
  windows). A long-lived host keeps its worst moment.
- **Coupled releases.**
  - Today each app is its own repository, package and version.
  - pivos-settings has its own tag/release workflow and the split package `pivos-displayd`.
  - pivos-player has an optional `spotify` feature for personal builds only.
  - One process means one binary, so one release for all four, one `Cargo.lock`, and every
    app's dependencies (symphonia, cpal/PipeWire, x11rb, wayland-protocols) in one build.
- **Start-up path.** A key binding such as `Print` → `pivos-shot full` would go through a
  launcher plus a D-Bus call to the host. If the host is not running, it starts first.
  Today it is one direct exec. Latency was **not measured**.

## A shared Rust crate (the smaller option)

- Rust links Rust dependencies statically: a binary "will link in all Rust and native
  dependencies", and rlibs are preferred
  ([Rust Reference, Linkage](https://doc.rust-lang.org/reference/linkage.html)).
- A Rust `dylib` exists, but the default representation guarantees no data layout beyond
  soundness, and "Type layout can be changed with each compilation"
  ([Type layout](https://doc.rust-lang.org/reference/type-layout.html)). Sharing one
  `.so` between separately built apps is therefore not a practical way to save RAM.
- Consequence:
  - A crate such as `pivos-gtk-common` (cairo default, palette CSS, single-instance helper,
    file helpers) is compiled into each binary.
  - Code pages of a binary are shared only between processes of the same binary.
  - Measured resident binary per app: 0.4 MB (shot) to 2.3 MB (player).
  - So the RAM effect is about zero either way.
- What a crate changes:
  - one implementation of the palette, so every app follows the theme the same way
  - one single-instance model
  - one place to change the renderer default
  - costs: a dependency shared by four repositories (git or path dependency, packaged with
    `--locked`), and a change to it needs a release of each app that uses it

## Options at a glance (trade-offs, no recommendation)

| Option | RAM effect | Main cost |
|---|---|---|
| As today (one process per app, exits when done) | 0 MB between uses; ~10 MB extra per app while two are open at once | duplicated helper code |
| Shared crate | ~0 MB | a dependency shared by 4 repos |
| One host started on demand by D-Bus, exits when idle | saves ~10 MB per extra app open at the same time | crash coupling, one renderer, one release, launcher + D-Bus |
| One resident host | as above, plus ~26 MB all the time while idle | as above, plus the idle cost |

## Not verified

- One-process numbers for the real apps (~75 MB for all four) are an estimate from the
  probe, not a measurement. No merged build exists.
- Player measured idle, not while playing (its README says about 54 MB RSS while playing).
- Not checked: whether GL driver memory is released in a GTK process after the GL renderer
  is unrealized, and the start-up latency of D-Bus activation versus a direct exec.
- Headless labwc with pixman, not the user's NVIDIA desktop. PSS of libraries depends on
  which other processes run at the same time.

## Appendix: how to reproduce

Probe (`src/main.rs`, gtk4 0.11, `[profile.release] lto = true, codegen-units = 1,
strip = true`). `probe N` opens N windows. `PROBE_HOLD=1` destroys them after 2 s and keeps
the app held.

```rust
use gtk::prelude::*;
fn window(app: &gtk::Application, i: usize) {
    let b = gtk::Box::new(gtk::Orientation::Vertical, 6);
    for r in 0..25 {
        let row = gtk::Box::new(gtk::Orientation::Horizontal, 6);
        row.append(&gtk::Label::new(Some(&format!("Window {i} row {r}: some text"))));
        row.append(&gtk::Button::with_label("Apply"));
        row.append(&gtk::Switch::new());
        b.append(&row);
    }
    b.append(&gtk::Entry::new());
    let sw = gtk::ScrolledWindow::builder().child(&b).build();
    gtk::ApplicationWindow::builder().application(app).title(format!("probe {i}"))
        .default_width(800).default_height(600).child(&sw).build().present();
}
fn main() {
    if std::env::var_os("GSK_RENDERER").is_none() { std::env::set_var("GSK_RENDERER", "cairo"); }
    let n: usize = std::env::args().nth(1).and_then(|s| s.parse().ok()).unwrap_or(1);
    let app = gtk::Application::builder().application_id("org.pivos.Probe")
        .flags(gtk::gio::ApplicationFlags::NON_UNIQUE).build();
    app.connect_activate(move |app| {
        let css = gtk::CssProvider::new();
        css.load_from_string("window { background: #222; } label { color: #ddd; }");
        gtk::style_context_add_provider_for_display(&gtk::gdk::Display::default().unwrap(), &css, 800);
        for i in 0..n { window(app, i); }
        if std::env::var_os("PROBE_HOLD").is_some() {
            std::mem::forget(app.hold());
            let app = app.clone();
            gtk::glib::timeout_add_seconds_local_once(2, move || {
                for w in app.windows() { w.destroy(); }
            });
        }
    });
    app.run_with_args(&[""; 0]);
}
```

Measurement:

- Start a headless labwc as in `pivos-settings/tools/measure-ram.sh`, with
  `WLR_HEADLESS_OUTPUTS=1` and `wlr-randr --custom-mode 1920x1080`.
- Start one D-Bus session (`dbus-launch`) shared by all the apps.
- Start each app 1 s apart, wait 5 s, then read `Rss`, `Pss` and `Private_*` from
  `/proc/PID/smaps_rollup`.
- For the per-category split, sum `smaps` by mapping name:
  - `*.so*`: libraries
  - `[heap]` and anonymous mappings: anon
  - `memfd`/`shm`/`wayland`: buffers
  - the binary itself
  - other files
