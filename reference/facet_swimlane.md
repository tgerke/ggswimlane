# Group lanes under headers

Splits a swimlane plot into one panel per group (e.g. cohort or dose
level), stacked in a single column. Each panel shows only its own
subjects and is as tall as its number of lanes, so lanes keep the same
thickness throughout, and the group name heads each panel.

## Usage

``` r
facet_swimlane(group_var, ...)
```

## Arguments

- group_var:

  Column to group lanes by. It has to be a column name; to group on a
  computed value, add it to the data first.

- ...:

  Other arguments passed to
  [`ggplot2::facet_wrap()`](https://ggplot2.tidyverse.org/reference/facet_wrap.html),
  such as `labeller`.

## Value

A ggplot2 facet specification.

## Details

Only the table that defines the lanes needs the grouping column. A
swimlane layer drawn from another table, such as events passed to
[`geom_swimlane_marker()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_marker.md),
follows each subject into that subject's panel. With
[`ggplot2::facet_wrap()`](https://ggplot2.tidyverse.org/reference/facet_wrap.html)
the same layer would be repeated in every panel. If a subject appears in
more than one group, that layer's rows for the subject are drawn in each
of the subject's panels. Rows for subjects that appear in no group are
dropped with a warning.

## Examples

``` r
library(ggplot2)

patient_disposition |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  facet_swimlane(cohort) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane()
```
