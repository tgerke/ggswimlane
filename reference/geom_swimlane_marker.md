# Mark on-lane events with symbols

Draws a symbol on each lane at the time of an event (e.g. a response
assessment). Rows with `NA` in `time_var` or `marker_var` are skipped.
Supply `marker_label` to name a single event in the legend, or
`marker_var` to map several event types to different symbols.

## Usage

``` r
geom_swimlane_marker(
  id_var,
  time_var,
  marker_var = NULL,
  marker_label = NULL,
  size = 2.8,
  colour = "#191919",
  halo = "white",
  ...,
  colour_var = NULL,
  color_var = NULL,
  shape = NULL,
  data = NULL
)
```

## Arguments

- id_var:

  Column with the subject identifier, mapped to the y-axis.

- time_var:

  Numeric or date column with the event time, mapped to the x-axis. `NA`
  means no event for that row.

- marker_var:

  Optional column mapped to shape, for data with several event types.
  Cannot be combined with `marker_label`.

- marker_label:

  Optional string naming this event in the legend (e.g.
  `"Partial response"`). Cannot be combined with `marker_var`.

- size:

  Symbol size.

- colour:

  Symbol color: one color, or a vector named by the values of
  `marker_var` to color each event type. A single color is ignored when
  `colour_var` is supplied, and a named vector cannot be combined with
  it.

- halo:

  Color of the ring drawn around each symbol, separating it from the
  lane. Use `NA` to disable (e.g. on dark backgrounds).

- ...:

  Other arguments passed to the layer, such as `alpha` or `show.legend`.

- colour_var, color_var:

  Optional column mapped to symbol color through a color scale.

- shape:

  Optional symbol name (see
  [`scale_shape_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md))
  drawn for every marker in this layer, in place of the shape scale's
  choice.

- data:

  Data for this layer. The default, `NULL`, uses the data supplied to
  [`ggplot2::ggplot()`](https://ggplot2.tidyverse.org/reference/ggplot.html);
  pass a data frame to draw the layer from a table of its own.

## Value

A list of ggplot2 layers.

## Details

Events often live in a table of their own, one row per event. Pass it as
`data` and the lanes can stay one row per subject:

    geom_swimlane_marker(subject, month, marker_var = event, data = trial_events)

Symbols come from the shape scale, in legend order. To fix a symbol for
one call whatever else is on the plot, name it with `shape`.

To color events by type, give `colour` a vector named by the values of
`marker_var`, e.g.
`colour = c("Response" = "#1757ac", "Death" = "black")`. Each event
keeps a single legend entry, drawn in its color, alongside any status
symbols. `colour_var` maps a column to color through a color scale
instead, which gives a separate color legend unless the shape legend
holds exactly the same levels.

## Examples

``` r
library(ggplot2)

patient_disposition |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  geom_swimlane_marker(
    subject, partial_response,
    marker_label = "Partial response"
  ) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane()


# Several event types from a table of their own, colored by type
ggplot() +
  geom_swimlane(
    subject,
    start = start, end = end,
    data = order_swimlane(trial_treatment, subject, end, .fun = max),
    fill = "#c9cdd4"
  ) +
  geom_swimlane(
    subject,
    start = treatment_end, end = followup_end,
    data = trial_subjects, width = 0.12, fill = "#dcdfe4"
  ) +
  geom_swimlane_marker(
    subject, month,
    marker_var = event, data = trial_events,
    colour = c("First response" = "#1757ac", "Progression" = "#d9541a")
  ) +
  scale_x_swimlane(every = 3) +
  labs(x = "Months since first dose") +
  theme_swimlane()
```
