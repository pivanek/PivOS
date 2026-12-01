---
version: 1
slug: "settings-src-ui-rs"
primary_target: "settings/src/ui.rs"
related_targets: ["settings/src/pages"]
---

# PivOS Settings (desktop app, GTK 4)

Mode: Operate. Users open it briefly to change displays, keyboard, language, network or
sound, or to find out why something misbehaves; then close it.

Constraints: native GTK 4 widgets only (no custom controls), GTK cairo renderer, window
from 1000x720; English UI; low RAM. Dark-first chosen for an evening gaming/dev desk lit
by its monitors.

Cited adaptations: read-only pages (About, Diagnostics) keep their tools (Refresh, Copy, Save, Live log)
in the page header, since they change nothing; pages that change settings put their actions in
the pinned footer bar. Page actions stay in each page, the Activity column only logs events.

Unresolved: light variant (not planned for v1); app icon (subtle beer nod, see PRODUCT.md).

## Direction contract

THESIS: A settings app as a developer's working surface: graphite panels split by
one-pixel seams, values read like code, risky actions stand alone. It refuses the
category default of light rounded boxed lists with a blue accent (GNOME Settings).

OWN-WORLD: Graphite ground #0D1117, panel #151A22, elevated #1B212B, seam #262C36,
muted #8B949E, text #E6EDF3. Syntax accents for state only: keyword blue #79C0FF
(primary, selection), string green #56D364 (ok, connected), number violet #C678DD
(values), warning amber #E3B341, destructive red #F85149. Square-ish 4 px corners,
no shadows, no gradients. Small tracked uppercase mono section headers; values in a
monospaced face, right-aligned; labels in a plain sans.

STORY: The user sees every page at once in the rail, reads current values like a
status sheet, changes them with standard controls, and sees what happened (applied,
refused, reverted) in the activity column without hunting for messages.

FIRST VIEWPORT: Three columns divided by 1 px seams: left rail (search, pages) 200 px;
centre the page (tracked header, groups as seam-bordered panels, rows label left / value
right, page actions in a footer bar); right an Activity column 260 px listing this
session's events with time and a coloured status dot. Primary action blue filled;
destructive action dashed red outline, set apart by space.

FORM: Dev Console (catalog challenger, bolder re-roll round 1, wins); seed:ca4e308e9b1a6460

FINISH: unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance
