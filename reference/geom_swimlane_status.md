# Mark end-of-lane status with symbols

Draws a symbol just past the end of each lane showing the subject's
status (e.g. reason off study), with a legend generated automatically
from the shape mapping. Subjects still on study (`NA` in `status_var`,
or the value of `ongoing`) get a rightward arrow, listed in the same
legend.

## Usage

``` r
geom_swimlane_status(
  id_var,
  duration_var,
  status_var,
  ongoing = "On study",
  arrow = TRUE,
  size = 2.8,
  colour = "#191919",
  halo = "white",
  gap = 4,
  ...,
  data = NULL
)
```

## Arguments

- id_var:

  Column with the subject identifier, mapped to the y-axis.

- duration_var:

  Numeric or date column with the position of the lane end: the lane's
  duration, or its `end` for lanes drawn from intervals.

- status_var:

  Column with the status label. `NA` values are treated as ongoing.

- ongoing:

  Legend label for ongoing subjects; also recognized as a value of
  `status_var`.

- arrow:

  If `TRUE` (default), ongoing subjects get a rightward arrow. If
  `FALSE`, the `ongoing` label is treated as a regular status level and
  takes its symbol from the shape scale.

- size:

  Symbol size.

- colour:

  Symbol color.

- halo:

  Color of the ring drawn around each symbol, which separates it from
  anything behind it. Use `NA` to disable (e.g. on dark backgrounds).

- gap:

  Distance between the lane end and the symbol, in points.

- ...:

  Other arguments passed to the layers, such as `alpha` or
  `show.legend`.

- data:

  Data for this layer. The default, `NULL`, uses the data supplied to
  [`ggplot2::ggplot()`](https://ggplot2.tidyverse.org/reference/ggplot.html);
  pass a data frame to draw the layer from a table of its own.

## Value

A list of ggplot2 layers.

## Details

The symbol sits a fixed gap past the lane end rather than on it, so the
lane end marks the time and the symbol labels it. Each subject gets one
symbol. When the data has several rows for a subject (stacked segments
or intervals), it goes at the largest `duration_var` among them, so pass
the total duration or the interval `end`.

## Examples

``` r
library(ggplot2)

patient_disposition |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  geom_swimlane_status(subject, weeks_on_study, reason_off_study) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane()
```
