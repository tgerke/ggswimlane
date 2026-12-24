# Flag baseline characteristics beside each lane

Draws a small symbol in the gutter between the subject labels and the
lanes, typically flagging a baseline characteristic such as prior
therapy. The legend entry is generated automatically. Subjects with `NA`
in `rug_var` are skipped, so recode indicator columns to a legend label
or `NA`, e.g.
`dplyr::if_else(prior_drug == "Yes", "Prior therapy", NA)`.

## Usage

``` r
geom_swimlane_rug(
  id_var,
  rug_var,
  size = 2.6,
  colour = "#8a8a8a",
  ...,
  shape = "dot",
  offset = 1,
  data = NULL
)
```

## Arguments

- id_var:

  Column with the subject identifier, mapped to the y-axis.

- rug_var:

  Column with the legend label for flagged subjects and `NA` otherwise.

- size:

  Symbol size.

- colour:

  Symbol color.

- ...:

  Other arguments passed to the layer, such as `alpha` or `show.legend`.

- shape:

  Symbol name (see
  [`scale_shape_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md))
  drawn for every flag. Use `NULL` to take symbols from the shape scale
  instead, which distinguishes the values of a `rug_var` with several
  levels.

- offset:

  Which gutter column to draw in, counting outward from the lanes.

- data:

  Data for this layer. The default, `NULL`, uses the data supplied to
  [`ggplot2::ggplot()`](https://ggplot2.tidyverse.org/reference/ggplot.html);
  pass a data frame to draw the layer from a table of its own.

## Value

A list containing a ggplot2 layer.

## Details

[`theme_swimlane()`](https://tgerke.github.io/ggswimlane/reference/theme_swimlane.md)
leaves room for one column of flags. For a second flag, add another
`geom_swimlane_rug()` with `offset = 2` and a different `colour`, and
widen the gutter with `theme_swimlane(gutter = 26)`.

Under another theme the flags will run into the subject labels unless
you make that room yourself, e.g. with
`theme(axis.text.y.left = element_text(margin = margin(r = 16)))`.

## Examples

``` r
library(ggplot2)

patient_disposition |>
  dplyr::mutate(
    prior_drug = dplyr::if_else(prior_drug == "Yes", "Prior therapy", NA)
  ) |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  geom_swimlane_rug(subject, prior_drug) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane()
```
