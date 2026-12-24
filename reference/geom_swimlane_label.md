# Add text to the end of each lane

A text alternative to
[`geom_swimlane_status()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_status.md),
annotating each lane a fixed gap past its end. Subjects with `NA` in
`label_var` are skipped, and each subject gets one label, at the largest
`duration_var` among their rows. Long labels on the longest lanes can
run past the panel, so make room with
`theme_swimlane(extra_margin_r = )`.

## Usage

``` r
geom_swimlane_label(
  id_var,
  duration_var,
  label_var,
  size = 3,
  colour = "#666666",
  gap = 5,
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

- label_var:

  Column with the annotation text.

- size:

  Text size.

- colour:

  Text color.

- gap:

  Distance between the lane end and the text, in points.

- ...:

  Other arguments passed to the layer, such as `fontface` or `alpha`.

- data:

  Data for this layer. The default, `NULL`, uses the data supplied to
  [`ggplot2::ggplot()`](https://ggplot2.tidyverse.org/reference/ggplot.html);
  pass a data frame to draw the layer from a table of its own.

## Value

A list containing a ggplot2 layer.

## Examples

``` r
library(ggplot2)

# Subjects still on study have NA here, so give them a label of their own
patient_disposition |>
  dplyr::mutate(
    reason_off_study = dplyr::coalesce(reason_off_study, "On study")
  ) |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  geom_swimlane_label(subject, weeks_on_study, reason_off_study) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane(extra_margin_r = 40)
```
