# Time axis for swimlane plots

A continuous x scale with no padding on the left, so lanes start at the
axis, and breaks at a regular interval chosen to match the visit
schedule (e.g. every 12 weeks).

## Usage

``` r
scale_x_swimlane(
  every = NULL,
  ...,
  expand = ggplot2::expansion(mult = c(0, 0.05))
)
```

## Arguments

- every:

  Spacing of the axis breaks, in the units of the time variable. The
  default, `NULL`, leaves break placement to ggplot2.

- ...:

  Other arguments passed to
  [`ggplot2::scale_x_continuous()`](https://ggplot2.tidyverse.org/reference/scale_continuous.html).

- expand:

  Padding around the data; see
  [`ggplot2::expansion()`](https://ggplot2.tidyverse.org/reference/expansion.html).
  The default pads only the right, leaving room for end-of-lane symbols.

## Value

A ggplot2 scale object.

## Examples

``` r
library(ggplot2)

patient_disposition |>
  order_swimlane(subject, weeks_on_study) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane()
```
