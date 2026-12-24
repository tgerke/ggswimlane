# Changelog

## ggswimlane 0.3.0

This release replaces how swimlanes are drawn and adds what was missing
for building one from several tables. Code written for 0.2.0 runs
unchanged in most cases; the figures it produces look different.

### New look

- Lanes are thin and rounded at the data end, drawn by a dedicated geom
  instead of
  [`geom_col()`](https://ggplot2.tidyverse.org/reference/geom_bar.html).
  Thickness follows the row height up to a ceiling, so a plot with few
  subjects keeps slim lanes and a plot with many still fits on a page.
- Symbols are drawn as equal-area polygons, so they carry the same
  visual weight and look the same on every graphics device. The set adds
  `"arrow"`, `"cross"`, `"plus"`, `"bar"`, `"star"` and `"dot"`, and
  symbols are now named (`"diamond"`) instead of numbered.
  Plotting-character numbers are still accepted and translated.
- [`geom_swimlane_status()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_status.md)
  places its symbol a fixed gap past the lane end instead of centered on
  it. The lane end marks the time and the symbol labels it.
- [`geom_swimlane_rug()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_rug.md)
  draws a small dot in a gutter between the subject labels and the
  lanes, where it no longer runs into the labels.
- [`theme_swimlane()`](https://tgerke.github.io/ggswimlane/reference/theme_swimlane.md)
  is redesigned: a clearer type hierarchy, left-aligned group headers,
  and a legend in a sidebar by default. The new `legend` argument moves
  it to the top or bottom, and `gutter` sets the space for rug flags.
  With the legend in the sidebar, `extra_margin_r` adds its room between
  the panel and the legend.
- The default palette is new. The Okabe-Ito palette that was the default
  in 0.2.0 is available with
  `scale_fill_swimlane(palette = "okabe_ito")`.

### New features

- Every layer accepts `data`, so events, follow-up and status can each
  come from their own table.
- [`geom_swimlane()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane.md)
  accepts `start` and `end` as an alternative to a duration, for
  treatment gaps, follow-up after treatment, and anything else that does
  not begin at zero. Dates work as well as numbers and give a date axis.
  It also gains `fill` for a single color and `radius` for the lane
  ends.
- [`facet_swimlane()`](https://tgerke.github.io/ggswimlane/reference/facet_swimlane.md)
  groups lanes under headers. A layer drawn from a table without the
  grouping column follows each subject into that subject’s panel.
- [`scale_x_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_x_swimlane.md)
  starts lanes at the axis and puts breaks at a regular interval,
  e.g. `scale_x_swimlane(every = 12)`.
- [`geom_swimlane_marker()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_marker.md)
  gains `shape`, to fix the symbol for one layer, and two ways to color
  events. A `colour` vector named by event type colors each type and
  keeps a single legend; `colour_var` maps a column through a color
  scale.
  [`geom_swimlane_rug()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_rug.md)
  gains `shape` and `offset`.
- Layers accept `color` as well as `colour`, and `show.legend`.
- `scale_shape_swimlane(values = )` accepts a partial named vector;
  levels left out take the next symbol not already in use.
- [`order_swimlane()`](https://tgerke.github.io/ggswimlane/reference/order_swimlane.md)
  gains `.fun`, to order data with several rows per subject on one value
  per subject, and `.desc`. `order_by` can be a date or an expression
  such as `end - start`.
- [`geom_swimlane_status()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_status.md)
  and
  [`geom_swimlane_label()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_label.md)
  gain `gap`, the distance from the lane end in points.
- New example data: `trial_subjects`, `trial_treatment` and
  `trial_events`, a simulated dose-escalation trial in three linked
  tables. The new vignette “From trial tables to a swimlane” builds a
  figure from them.

### Fixes

- Status symbols and text labels are drawn once per subject, at the
  largest `duration_var` among that subject’s rows. Stacked-segment
  plots previously drew each status symbol once per segment.
- [`order_swimlane()`](https://tgerke.github.io/ggswimlane/reference/order_swimlane.md)
  on data with several rows per subject ordered on the mean of each
  subject’s rows. It now orders on their sum, or on `.fun`.
- A plot in which no subject is ongoing no longer warns about alpha
  values.
- A numeric subject ID is treated as discrete. It previously produced a
  continuous axis with lanes placed at their ID values.
- Text labels sit the same distance from every lane end. The gap
  previously grew with the length of the label.
- Lanes ordered with
  [`order_swimlane()`](https://tgerke.github.io/ggswimlane/reference/order_swimlane.md)
  keep that order when a layer from another table is added first.

### Breaking changes

- ggplot2 \>= 4.0.0 is now required.
- Layers no longer add scales or a coordinate system to the plot. Adding
  your own fill scale, shape scale or coord therefore prints no message,
  and lane colors now come from
  [`theme_swimlane()`](https://tgerke.github.io/ggswimlane/reference/theme_swimlane.md).
  A plot that uses another theme needs
  [`scale_fill_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md)
  to get the package palette.
- [`theme_swimlane()`](https://tgerke.github.io/ggswimlane/reference/theme_swimlane.md)
  shows legend titles when they are set with
  [`labs()`](https://ggplot2.tidyverse.org/reference/labs.html), and
  places the legend on the right. Use `legend = "bottom"` for the
  previous position.
- [`geom_swimlane()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane.md)
  loses `position`; segments from a duration always stack in the
  factor-level order of `fill_var`.
- [`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html)
  is refused with an error. Lanes are always horizontal.
- The `fill` and `stroke` arguments of
  [`geom_swimlane_status()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_status.md),
  [`geom_swimlane_marker()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_marker.md)
  and
  [`geom_swimlane_rug()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_rug.md)
  are removed, along with the `halo` argument of
  [`geom_swimlane_rug()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_rug.md)
  and the `hjust` argument of
  [`geom_swimlane_label()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_label.md),
  which `gap` replaces.
- [`scale_shape_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md)
  returns symbol names, which only swimlane layers can draw.
- [`scale_fill_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md)
  no longer tints its colors; fill and color scales share one palette.

## ggswimlane 0.2.0

- Default aesthetics modernized further: haloed markers, tinted
  (partially transparent) bar fills, and a geometric arrowhead for
  ongoing subjects replacing the text-based arrow.
- Figure legibility improvements: closed-status shapes and pinned shape
  values so mappings stay stable across plots, plus legend and axis
  fixes.
- [`theme_swimlane()`](https://tgerke.github.io/ggswimlane/reference/theme_swimlane.md)
  gains a `base_family` argument; font handling is now documented in the
  gallery vignette.

## ggswimlane 0.1.0

This release modernizes the package throughout. It is a breaking
release: plots built against 0.0.0.9000 will need updates.

### New features

- [`geom_swimlane_status()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_status.md)
  marks end-of-lane status (e.g. reason off study) with shaped points
  and an automatic legend, replacing text annotations as the recommended
  default; subjects still on study are drawn as a rightward arrow with
  its own legend entry
  ([\#2](https://github.com/tgerke/ggswimlane/issues/2),
  [\#3](https://github.com/tgerke/ggswimlane/issues/3)).
- [`geom_swimlane_marker()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_marker.md)
  marks on-lane events such as responses, with an optional entry in the
  shared shape legend.
- [`geom_swimlane_rug()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_rug.md)
  now draws shape-mapped points with a legend entry, and is documented
  honestly as a start-of-lane marker in the left margin
  ([\#1](https://github.com/tgerke/ggswimlane/issues/1),
  [\#2](https://github.com/tgerke/ggswimlane/issues/2)).
- [`geom_swimlane()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane.md)
  gains stacked-segment support: pass long data with a `fill_var` such
  as treatment phase and segments stack in factor-level order
  ([\#4](https://github.com/tgerke/ggswimlane/issues/4)). The new
  `weeks_on_treatment` column in `patient_disposition` and the gallery
  vignette demonstrate this.
- Plots now look polished without additional scales:
  [`geom_swimlane()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane.md)
  applies built-in colorblind-safe fill and shape scales (Okabe-Ito
  colors;
  [`scale_fill_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md),
  [`scale_colour_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md),
  [`scale_shape_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md)
  are also exported), and
  [`theme_swimlane()`](https://tgerke.github.io/ggswimlane/reference/theme_swimlane.md)
  was redesigned with a bottom legend default.
- The default shape palette uses closed symbols only (solid first, then
  open outlines). The line-only glyphs (`+`, `x`, `*`) are gone: drawn
  at the end of a bar, their strokes read as arrow shafts or error bars.
- [`geom_swimlane_status()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_status.md),
  [`geom_swimlane_marker()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_marker.md),
  and
  [`geom_swimlane_rug()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_rug.md)
  draw a white halo ring beneath each glyph so that markers separate
  cleanly from the bars; a new `halo` argument controls the ring color
  (`NA` disables it), and new `fill` and `stroke` arguments style the
  glyphs themselves. The solid glyphs are now the fillable shapes 21-25,
  and the ongoing arrow in
  [`geom_swimlane_status()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_status.md)
  is a solid arrowhead instead of a thin line arrow.
- [`scale_fill_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md)
  fills bars with a slight tint of the Okabe-Ito palette so the
  near-black markers stay dominant;
  [`scale_colour_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md)
  keeps the full-strength hues.
- [`theme_swimlane()`](https://tgerke.github.io/ggswimlane/reference/theme_swimlane.md)
  gains a `base_family` argument for setting a font family; the gallery
  vignette documents font handling across graphics devices.
- [`scale_shape_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md)
  gains a `values` argument. Shapes otherwise assign in factor-level
  order, so pass a named vector to pin each status to the same shape
  across plots.
- All user-facing functions validate their column arguments and error
  informatively.

### Breaking changes

- ggplot2 \>= 3.5.0 and R \>= 4.1 are now required.
- [`geom_swimlane()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane.md)
  maps subjects to the y-axis natively instead of using
  [`coord_flip()`](https://ggplot2.tidyverse.org/reference/coord_flip.html);
  `cohort_var` is renamed `fill_var`.
- [`order_swimlane()`](https://tgerke.github.io/ggswimlane/reference/order_swimlane.md)
  now relevels the column passed as `id_var` rather than always writing
  the result to a column named `subject`.
- `geom_swimlane_text()` is removed; use
  [`geom_swimlane_status()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_status.md)
  or its text alternative
  [`geom_swimlane_label()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_label.md),
  which passes `...` to the layer rather than treating them as
  aesthetics.
- The magrittr pipe re-export is removed; use the native pipe `|>`.
- The ggtext and lubridate dependencies are dropped.
