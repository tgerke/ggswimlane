# Discrete scales for swimlane plots

Color, fill and shape scales for swimlane plots.
[`theme_swimlane()`](https://tgerke.github.io/ggswimlane/reference/theme_swimlane.md)
already applies these palettes as the plot's defaults, so call the
scales directly only to change an option, to style a plot that uses
another theme, or to pin symbols to statuses.

## Usage

``` r
scale_fill_swimlane(..., palette = "swimlane")

scale_colour_swimlane(..., palette = "swimlane")

scale_color_swimlane(..., palette = "swimlane")

scale_shape_swimlane(..., values = NULL)
```

## Arguments

- ...:

  Arguments passed to
  [`ggplot2::discrete_scale()`](https://ggplot2.tidyverse.org/reference/discrete_scale.html).

- palette:

  Name of the color palette, `"swimlane"` or `"okabe_ito"`.

- values:

  Optional vector of symbols for `scale_shape_swimlane()`, named by
  level to pin statuses to symbols. Defaults to the built-in order.

## Value

A ggplot2 scale object.

## Details

Two color palettes are available, each with 8 colors ordered so that
neighbors stay distinguishable to readers with color vision deficiency:
`"swimlane"`, the default, and `"okabe_ito"`, a reordering of the
[Okabe-Ito palette](https://jfly.uni-koeln.de/color/) for work that
needs to cite a published standard.

Symbols are drawn as equal-area polygons, so they carry the same visual
weight and render identically on every graphics device. The available
names are `"circle"`, `"square"`, `"triangle"`, `"diamond"`,
`"triangle_down"` and their outlined forms with the suffix `"_open"`,
plus `"cross"`, `"plus"`, `"star"`, `"bar"`, `"dot"` and `"arrow"`.
Plotting-character numbers (e.g. `21`) are accepted and translated to
the nearest symbol.

By default symbols are assigned in legend order, so two plots with
different statuses give the same status different symbols. Pass a named
`values` vector to `scale_shape_swimlane()` to pin each status to a
symbol across plots. Prefer it to
[`ggplot2::scale_shape_manual()`](https://ggplot2.tidyverse.org/reference/scale_manual.html)
for swimlane layers: a manual scale leaves every level it does not list
out of the legend, including the arrow for ongoing subjects.

## Examples

``` r
library(ggplot2)

p <- patient_disposition |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  geom_swimlane_status(subject, weeks_on_study, reason_off_study) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane()

p + scale_fill_swimlane(palette = "okabe_ito")


p + scale_shape_swimlane(
  values = c("Completed" = "star", "Adverse event" = "cross")
)
```
