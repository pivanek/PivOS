---
name: PivOS Settings
description: A dark-first developer's working surface for changing and diagnosing a light Linux desktop.
colors:
  graphite-ground: "#0D1117"
  graphite-panel: "#151A22"
  graphite-elevated: "#1B212B"
  seam: "#262C36"
  seam-hi: "#30363D"
  muted-ink: "#8B949E"
  text-ink: "#E6EDF3"
  keyword-blue: "#79C0FF"
  primary-blue: "#1F6FEB"
  primary-blue-edge: "#388BFD"
  primary-blue-hover: "#2F81F7"
  string-green: "#56D364"
  number-violet: "#C678DD"
  warning-amber: "#E3B341"
  danger-red: "#F85149"
  button-hover: "#222A35"
  button-pressed: "#28313D"
  control-edge-hover: "#3B434F"
typography:
  headline:
    fontFamily: "Adwaita Mono, DejaVu Sans Mono, monospace"
    fontSize: "1.55em"
    fontWeight: 600
    letterSpacing: "-0.02em"
  body:
    fontFamily: "Adwaita Sans, DejaVu Sans, sans-serif"
    fontSize: "10.5pt"
    fontWeight: 400
  value:
    fontFamily: "Adwaita Mono, DejaVu Sans Mono, monospace"
    fontSize: "1em"
    fontWeight: 400
    fontFeature: "\"tnum\""
  label:
    fontFamily: "Adwaita Mono, DejaVu Sans Mono, monospace"
    fontSize: "0.78em"
    fontWeight: 600
    letterSpacing: "0.12em"
  caption:
    fontFamily: "Adwaita Sans, DejaVu Sans, sans-serif"
    fontSize: "0.85em"
    fontWeight: 400
rounded:
  check: "3px"
  base: "4px"
  pill: "12px"
spacing:
  hairline: "2px"
  xs: "6px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "20px"
  page: "24px"
components:
  button:
    backgroundColor: "{colors.graphite-elevated}"
    textColor: "{colors.text-ink}"
    rounded: "{rounded.base}"
    padding: "5px 14px"
    height: "24px"
  button-hover:
    backgroundColor: "{colors.button-hover}"
  button-pressed:
    backgroundColor: "{colors.button-pressed}"
  button-suggested:
    backgroundColor: "{colors.primary-blue}"
    textColor: "#FFFFFF"
    rounded: "{rounded.base}"
    padding: "5px 14px"
  button-suggested-hover:
    backgroundColor: "{colors.primary-blue-hover}"
  button-destructive:
    backgroundColor: "transparent"
    textColor: "{colors.danger-red}"
    rounded: "{rounded.base}"
    padding: "5px 14px"
  entry:
    backgroundColor: "{colors.graphite-ground}"
    textColor: "{colors.text-ink}"
    rounded: "{rounded.base}"
  group-frame:
    backgroundColor: "{colors.graphite-panel}"
    rounded: "{rounded.base}"
    padding: "10px 12px"
  rail-row-selected:
    backgroundColor: "{colors.graphite-elevated}"
    textColor: "{colors.keyword-blue}"
    rounded: "{rounded.base}"
  status-dot:
    backgroundColor: "{colors.muted-ink}"
    rounded: "{rounded.base}"
    size: "8px"
  switch-on:
    backgroundColor: "{colors.primary-blue}"
    rounded: "{rounded.pill}"
---

# Design System: PivOS Settings

## Overview

**Creative North Star: "The Working Surface"**

PivOS Settings reads like a developer's console rather than a control panel: graphite panels split by one-pixel seams, current values set in a monospaced face like a status sheet, and colour that only ever reports state. It is a native GTK 4 app (Rust, cairo renderer; repository https://github.com/pivanek/pivos-settings, paths below are in it), so the system is written in GTK CSS (`src/style.css`, loaded at application priority over the dark base theme) and in the shell helpers in `src/ui.rs`; stock GTK widgets are restyled, never replaced with custom controls.

The window is three columns: a 200 px rail (search above the page list), the page in the centre, and a 260 px Activity column logging this session's events with a time and a coloured dot. Density is calm desktop density: 24 px page margins, 20 px between groups, 8 px between rows. Depth comes from tonal steps of graphite and from seams, not from shadows. The category default it refuses is the light, rounded, boxed list with a blue accent (GNOME Settings).

**Key Characteristics:**
- Dark-first graphite ground with three tonal steps (ground, panel, elevated) and two seam weights.
- Syntax-derived accents (keyword blue, string green, number violet, amber, red) used for state only.
- Monospace for page titles, section labels, times and measured values; plain sans for labels and prose.
- Square-ish 4 px corners everywhere; no gradients; flat at rest.
- Risky actions stand alone: dashed red outline, set apart by space.

## Colors

A graphite neutral ramp carries every surface; five syntax colours carry meaning and nothing else.

### Primary
- **Keyword Blue** (`pv_keyword`): selection and focus. Selected rail row text, focus outlines on buttons and entries, the scale highlight, the selected display in the layout canvas, the "info" activity dot.
- **Commit Blue** (`pv_primary`): the filled primary action (`suggested-action`), switch and checkbox "on", text selection (55% alpha), selected popover rows (35% alpha). Its lighter edge and hover steps exist only on those controls.

### Secondary
- **String Green** (`pv_string`): ok, connected, applied. `ok-text`, the "ok" activity dot, a connection's state text, the "primary for games" line in the display canvas.
- **Number Violet** (`pv_number`): figures read as data (sizes, counts, frequencies on About; scale slider values).

### Tertiary
- **Warning Amber** (`pv_warning`): `warning-text`, the "warn" dot, a not-connected state, and checked toggle buttons (a latched mode such as mute or live log is a caution state: 16% amber fill, amber edge and text).
- **Danger Red** (`pv_danger`): destructive actions, `error-text`, the "error" dot, refused changes.

### Neutral
- **Graphite Ground** (`pv_ground`): window, headerbar, rail, Activity column, entry fields, and the layout canvas background.
- **Graphite Panel** (`pv_panel`): group frames, text views, boxed lists, dialogs, disabled buttons.
- **Graphite Elevated** (`pv_elevated`): buttons at rest, popovers, tooltips, the selected rail row.
- **Seam** (`pv_seam`): one-pixel separators between columns and above the footer, group-frame borders, the canvas dot grid.
- **Seam High** (`pv_seam_hi`): control edges (buttons, entries, popovers, check boxes), switch and scale troughs, scrollbar sliders.
- **Muted Ink** (`pv_muted`): secondary text (`dim-label`), section labels, activity times, unselected rail rows, placeholders.
- **Text Ink** (`pv_text`): primary text; also the switch and scale knobs on dark palettes (`pv_knob`).

### Named Rules
**The State-Only Colour Rule.** A syntax colour appears only when it reports something: selection, success, a value, a caution, a danger. Nothing is tinted for decoration.

**The One Palette, Two Renderers Rule.** The cairo-drawn display canvas (`pages/displays.rs`) and the palette previews on Appearance read the same tokens as `style.css`, from `theme::tokens()`; no colour is hard-coded outside the palette.

### Palettes (Appearance)
The values above are **PivOS Dark**, the default. **PivOS Light** maps the same roles to ground `#FFFFFF`, panel `#F6F8FA`, text `#1F2328`, accent `#0969DA`, success `#1A7F37`, warning `#9A6700`, danger `#CF222E`, values `#8250DF`. A person can make their own palette from eight chosen colours (background, panels, text, accent, success, warning, danger, values) plus dark or light; everything else is derived in `src/theme.rs`: elevated, seams, muted and the hover and pressed steps are mixes of ground/panel and text, muted is pushed until it reaches 4.5:1 on the ground, the accent used as text (keyword) is lightened or darkened until it reaches 4.5:1, text on the accent is white or black, whichever contrasts more, and the switch and slider knobs are text on dark and white on light. At runtime the app replaces the `@define-color pv_*` block of `style.css` with the applied palette, so `style.css` names roles, never values.

The same palette colours the PivOS desktop: the labwc theme (title bars, menus, OSD), waybar, fuzzel, foot (16 ANSI colours mapped from the roles), and the swaybg background. Other apps get only light/dark and the nearest named accent.

## Typography

**Body Font:** Adwaita Sans (with DejaVu Sans, sans-serif)
**Mono Font:** Adwaita Mono (with DejaVu Sans Mono, monospace)

**Character:** Both ship with GTK 4 (adwaita-fonts), so nothing extra is loaded. Mono is the voice of the machine (titles, labels, values); sans is the voice of the person reading (row labels, explanations).

### Hierarchy
- **Headline** (Mono 600, 1.55em, -0.02em): the page title (`page-title`), one per page, followed by a muted sans subtitle.
- **Label** (Mono 600, 0.78em, 0.12em tracking, uppercase in code, muted): group and column section labels (`section-title`). GTK CSS has no text-transform, so `ui::group` uppercases the string.
- **Body** (Sans 400, 10.5pt): row labels, explanations, rail entries, buttons.
- **Value** (Mono, tabular figures): measured or chosen values (`value`, `mono`): resolutions, refresh rates, spin buttons, connection states, activity times, diagnostic logs (0.92em in text views).
- **Caption** (Sans, 0.85em): search-match hints under rail rows, activity times.

### Named Rules
**The Values Read Like Code Rule.** Anything the machine measured or the user set as a number is monospaced with tabular figures; anything a person reads as a sentence is sans.

## Layout

Three fixed columns divided by 1 px seams: rail 200 px, page (expands), Activity 260 px; default window 1240 x 760. Each page is a scrolled column with margins 20 top, 24 sides, 24 bottom and 20 px between blocks (`ui::page`). Groups are a section label, 8 px gap, then a framed panel with 10/12 px inner padding and 8 px row spacing (`ui::group`). Rows put the label left (expanding, wrapping) and the control right, 12 px apart (`ui::row`).

Pages that change settings pin their actions in a footer bar under a horizontal seam (`ui::with_footer`; 12 px vertical, 24 px horizontal padding, 8 px between buttons). Read-only pages (About, Diagnostics) keep their tools in the page header instead. Page actions live in the page; the Activity column only logs.

### Named Rules
**The Seam Rule.** Columns, the footer and group frames are divided by a single 1 px seam (`pv_seam`); never by gaps of colour, gradients or shadows.

## Elevation & Depth

Flat at rest. Depth is tonal: ground (window) < panel (groups) < elevated (controls, popovers, selected row). Borders do the separating. The single shadow in the system is on popovers (`0 6px 18px` black at 45%), the one layer that floats over other content.

### Named Rules
**The Flat-By-Default Rule.** No `box-shadow` on headerbars, frames, buttons, switches, sliders or tooltips. Only a popover, which genuinely overlaps the page, casts one.

## Shapes

Square-ish corners: 4 px on buttons, entries, frames, popovers, tooltips, rail rows and boxed lists; 3 px on check boxes; 2 px on scale troughs. The only round forms are functional: the switch track (12 px) and knob, the scale knob, scrollbar sliders and the 8 px status dot. Borders are 1 px solid, except the destructive button's 1 px dashed edge and the 2 px keyword-blue outline of a selected display in the canvas.

## Components

### Buttons
Quiet graphite blocks; colour arrives only with intent.
- **Shape:** 4 px corners, 1 px `seam-hi` edge, 5 x 14 px padding, 24 px minimum height.
- **Default:** elevated fill, text ink. Hover lifts the fill one step and the edge to `#3B434F`; pressed/checked one step more. Focus: 2 px keyword-blue outline offset 1 px.
- **Primary (`suggested-action`):** commit-blue fill, `#388BFD` edge, white 600 text; one per footer, last in the row.
- **Destructive (`destructive-action`):** transparent, danger-red text, 1 px dashed red edge; hover adds a 12% red fill and turns the edge solid. Always set apart from neighbours by space (24 px margin or its own end-aligned box).
- **Flat:** transparent until hover. **Toggle (checked):** amber latch as described under Colors.

### Inputs / Fields
- **Style:** ground fill (darker than the panel they sit on, so they read as wells), 1 px `seam-hi` edge, 4 px corners. Dropdowns, entries, search, password and spin buttons share it; spin-button steppers are divided by a seam, not boxed.
- **Focus:** edge and an inset 1 px outline in keyword blue.
- **Switch / Check:** off is a `seam-hi` track; on is commit blue with a `#388BFD` edge.
- **Scale:** 4 px trough, keyword-blue highlight, light knob with a ground ring; value in mono violet.

### Cards / Containers (group frame)
- **Corner Style:** 4 px. **Background:** graphite panel. **Border:** 1 px seam. **Shadow:** none. **Padding:** 10 px vertical, 12 px horizontal.

### Navigation (rail)
- Search entry on top, then one row per page with 6 px padding, 4 px corners, 1 x 6 px margins. Unselected rows are muted; hover adds 70% elevated and full text ink; selected is elevated fill with keyword-blue text. Search matches show a muted caption under the title.

### Activity Column
A session log, newest first, capped at 80 rows: an 8 px status dot (muted, info blue, ok green, warn amber, error red), the event text, and a mono muted time with the page name. Headed by a section label.

### Display Layout Canvas (signature)
Cairo-drawn on graphite ground with a dot grid in seam colour. Each output is a panel rectangle with a 1 px `seam-hi` edge; the selected one is elevated with a 2 px keyword-blue edge. Inside: the connector name in bold mono (keyword blue when selected), resolution and refresh in muted mono, and a role line in string green.

## Do's and Don'ts

### Do:
- **Do** take every colour from the `pv_*` tokens in `style.css` and mirror changes in the canvas constants in `pages/displays.rs`.
- **Do** build pages from `ui::page`, `ui::group`, `ui::row` and `ui::with_footer`, so margins, seams and the footer stay identical across pages.
- **Do** set measured values in mono with tabular figures (`value`, `mono`); colour figures violet only where they are data on a read-only sheet.
- **Do** use exactly one commit-blue `suggested-action` per footer and keep destructive actions dashed red and spaced apart.
- **Do** report outcomes (applied, refused, reverted) to the Activity column through `ui::set_status` / `ui::log` with the matching dot.

### Don't:
- **Don't** add shadows or gradients to anything but a popover.
- **Don't** use a syntax colour decoratively, or fill a destructive button solid red.
- **Don't** round corners past 4 px except on switches and knobs.
- **Don't** put page actions in the Activity column, or settings-changing actions in a page header.
- **Don't** replace stock GTK widgets with custom-drawn controls; restyle them through GTK CSS.
