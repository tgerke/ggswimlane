# Swimlane lanes

The core layer of a swimlane plot: one horizontal lane per subject, with
subjects on the y-axis and time on the x-axis. Lanes are drawn thin,
square at their origin and rounded at the data end.

## Usage

``` r
geom_swimlane(
  id_var,
  duration_var = NULL,
  fill_var = NULL,
  ...,
  start = NULL,
  end = NULL,
  data = NULL,
  fill = NULL,
  width = 0.58,
  radius = 5
)
```

## Arguments

- id_var:

  Column with the subject identifier, mapped to the y-axis. Use
  [`order_swimlane()`](https://tgerke.github.io/ggswimlane/reference/order_swimlane.md)
  first to control lane order. A numeric column is treated as discrete.

- duration_var:

  Numeric column with the lane length, mapped to the x-axis. Omit when
  supplying `start` and `end`.

- fill_var:

  Optional column mapped to lane fill. With one row per subject this
  colors whole lanes (e.g. by cohort); with multiple rows per subject it
  colors each segment.

- ...:

  Other arguments passed to the layer, such as `alpha` or `show.legend`.

- start, end:

  Columns with the start and end of each segment, as an alternative to
  `duration_var`.

- data:

  Data for this layer. The default, `NULL`, uses the data supplied to
  [`ggplot2::ggplot()`](https://ggplot2.tidyverse.org/reference/ggplot.html);
  pass a data frame to draw the layer from a table of its own.

- fill:

  A single color for every lane, as an alternative to mapping
  `fill_var`.

- width:

  Lane thickness as a fraction of the row height. Use a small value
  (e.g. `0.12`) to draw a thin line, such as follow-up after treatment.

- radius:

  Corner radius of the rounded lane ends, in points. Use `0` for square
  ends.

## Value

A list containing a ggplot2 layer.

## Details

There are two ways to say where a lane runs:

- Pass `duration_var` to give a duration, and each lane starts at zero.
  With several rows per subject the segments stack in the factor-level
  order of `fill_var` (e.g. treatment phases), separated by a hairline
  gap.

- Pass `start` and `end` to give an interval, and each row is drawn
  where it falls. Several rows per subject can then leave gaps between
  them (e.g. dose interruptions) or begin after time zero (e.g.
  follow-up after treatment ends). A row whose `start` equals its `end`
  draws nothing. Dates work as well as numbers, and give a date axis.

Fill colors come from
[`theme_swimlane()`](https://tgerke.github.io/ggswimlane/reference/theme_swimlane.md),
which carries the package palette as the plot's default, so adding your
own fill scale replaces it without a message. Lane thickness follows the
row height up to a ceiling, which keeps lanes slim when a plot has only
a few subjects.

Lanes ordered with
[`order_swimlane()`](https://tgerke.github.io/ggswimlane/reference/order_swimlane.md)
keep that order even when another layer, drawn from a table with
unordered IDs, is added first.

## Examples

``` r
library(ggplot2)

patient_disposition |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane()


# Intervals: treatment periods with gaps for dose interruptions
trial_treatment |>
  order_swimlane(subject, end, .fun = max) |>
  ggplot() +
  geom_swimlane(subject, start = start, end = end) +
  scale_x_swimlane(every = 3) +
  labs(x = "Months since first dose") +
  theme_swimlane()
```
