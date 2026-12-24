# A ggplot theme for swimlane plots

A quiet theme built for horizontal lanes: hairline vertical gridlines,
no lane gridlines, muted subject labels, left-aligned group headers, and
a legend placed where it cannot run off the figure. The theme also
carries the package's color palette as the plot's default, which is how
lanes get their colors without a fill scale being added.

## Usage

``` r
theme_swimlane(
  base_size = 11,
  base_family = "",
  extra_margin_r = 10,
  ...,
  legend = c("right", "top", "bottom", "none"),
  gutter = 16
)
```

## Arguments

- base_size:

  Base font size in pts, passed to
  [`ggplot2::theme_minimal()`](https://ggplot2.tidyverse.org/reference/ggtheme.html).

- base_family:

  Base font family, passed to
  [`ggplot2::theme_minimal()`](https://ggplot2.tidyverse.org/reference/ggtheme.html).
  The default `""` uses the graphics device's default font, which works
  on every system; pass an installed font's name to use a house font.

- extra_margin_r:

  Extra room to the right of the panel in pts, for annotations that
  extend past the last lane (e.g.
  [`geom_swimlane_label()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_label.md)).
  With the legend on the right, the room goes between the panel and the
  legend, or at the right edge of the plot when no legend is drawn.

- ...:

  Further arguments passed to
  [`ggplot2::theme()`](https://ggplot2.tidyverse.org/reference/theme.html),
  overriding the defaults set here.

- legend:

  Where to put the legend. `"right"`, the default, stacks the keys in a
  sidebar that holds at any figure width. `"top"` and `"bottom"` lay
  them out in rows aligned with the title, which suits wide figures. Use
  `"none"` to drop the legend.

- gutter:

  Space between the subject labels and the lanes, in pts, where
  [`geom_swimlane_rug()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_rug.md)
  draws its flags. The default fits one column of flags; add about 10
  for each further column.

## Value

A ggplot2 theme object.

## Details

Legends have no title unless you give them one: the swimlane layers
leave the titles empty, since cohort fills and event symbols usually
explain themselves. Add a title with
[`ggplot2::labs()`](https://ggplot2.tidyverse.org/reference/labs.html),
e.g. `labs(fill = "Cohort", shape = "Events")`.

## Examples

``` r
library(ggplot2)

p <- patient_disposition |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study")

p + theme_swimlane()

p + theme_swimlane(legend = "top")
```
