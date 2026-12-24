# Swimlane gallery

``` r

library(dplyr)
library(ggplot2)
library(ggswimlane)
```

Most examples use the bundled `patient_disposition` data, a simulated
disposition table with one row for each of 20 trial participants.

``` r

patient_disposition
#> # A tibble: 20 × 7
#>    subject weeks_on_study cohort   reason_off_study  prior_drug partial_response
#>    <chr>            <dbl> <chr>    <chr>             <chr>                 <dbl>
#>  1 339057          70.3   Cohort A Physician decisi… Yes                   35.7 
#>  2 751377          31.2   Cohort B Withdrawal by su… No                    NA   
#>  3 297647          42.6   Cohort B Disease progress… Yes                   NA   
#>  4 992253          22.8   Cohort A Adverse event     Yes                   NA   
#>  5 542555          64.9   Cohort A Disease progress… Yes                   NA   
#>  6 980129          15.0   Cohort B Withdrawal by su… Yes                   10.8 
#>  7 321235          64.7   Cohort B Adverse event     No                    NA   
#>  8 223561          27.5   Cohort B Physician decisi… Yes                   26.1 
#>  9 494306          87.6   Cohort A NA                Yes                    8.26
#> 10 460588          79.6   Cohort B NA                Yes                   NA   
#> 11 482665          94.2   Cohort A Completed         No                    NA   
#> 12 361221          78.7   Cohort B Completed         Yes                   60.2 
#> 13 690585          72.2   Cohort A Adverse event     Yes                   52.2 
#> 14 337310          86.5   Cohort A Completed         No                    NA   
#> 15 986548          26.9   Cohort B Withdrawal by su… No                    NA   
#> 16 158396           0.186 Cohort A Adverse event     Yes                   NA   
#> 17 828351          40.9   Cohort A Disease progress… Yes                    8.82
#> 18 226603          74.4   Cohort B Disease progress… No                    NA   
#> 19 467205          52.5   Cohort A Disease progress… Yes                   44.6 
#> 20 465452          86.4   Cohort A NA                No                    67.3 
#> # ℹ 1 more variable: weeks_on_treatment <dbl>
```

## A basic swimlane

[`geom_swimlane()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane.md)
draws one lane per subject.
[`order_swimlane()`](https://tgerke.github.io/ggswimlane/reference/order_swimlane.md)
relevels the subject column first so lanes run shortest to longest from
the bottom,
[`scale_x_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_x_swimlane.md)
starts the lanes at the axis and puts breaks at an interval that matches
the visit schedule, and
[`theme_swimlane()`](https://tgerke.github.io/ggswimlane/reference/theme_swimlane.md)
supplies the rest of the look.

``` r

patient_disposition |>
  order_swimlane(subject, weeks_on_study) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane()
```

![Swimlane plot of 20 subjects with thin blue lanes, rounded at the
right end, ordered shortest to longest from the
bottom](gallery_files/figure-html/basic-1.png)

## Cohorts

Add a fill variable to color lanes by cohort, and pass the same variable
to
[`order_swimlane()`](https://tgerke.github.io/ggswimlane/reference/order_swimlane.md)
to keep each cohort’s lanes together.
[`facet_swimlane()`](https://tgerke.github.io/ggswimlane/reference/facet_swimlane.md)
then puts each cohort under its own header, with panels sized to the
number of lanes they hold.

``` r

patient_disposition |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  facet_swimlane(cohort) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane()
```

![Swimlane plot in two panels headed Cohort A and Cohort B, with blue
lanes in the first and orange lanes in the
second](gallery_files/figure-html/cohorts-1.png)

## Annotating lanes

Three layers mark what happened along each lane, and each adds its own
legend entry:

- [`geom_swimlane_status()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_status.md)
  puts a symbol just past the end of each lane for the subject’s status.
  Subjects still on study (`NA` status) get an arrow.
- [`geom_swimlane_marker()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_marker.md)
  marks events on the lane, such as a response.
- [`geom_swimlane_rug()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_rug.md)
  flags a baseline characteristic with a small dot beside the subject
  label. Every subject whose value is not `NA` gets a dot, and the value
  is the legend label, so the example recodes `prior_drug` first.

``` r

patient_disposition |>
  mutate(
    prior_drug = if_else(prior_drug == "Yes", "Prior therapy", NA)
  ) |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  geom_swimlane_status(subject, weeks_on_study, reason_off_study) +
  geom_swimlane_marker(
    subject, partial_response,
    marker_label = "Partial response", shape = "diamond"
  ) +
  geom_swimlane_rug(subject, prior_drug) +
  facet_swimlane(cohort) +
  scale_x_swimlane(every = 12) +
  labs(title = "Time on study by subject", x = "Weeks on study") +
  theme_swimlane()
```

![Swimlane plot in two cohort panels. A symbol past each lane end gives
the reason off study, with arrows for subjects still on study. Diamonds
on the lanes mark partial responses and grey dots beside the subject
labels flag prior therapy.](gallery_files/figure-html/annotated-1.png)

A second flag, here for subjects who responded, goes in its own column
of the gutter. Give the second
[`geom_swimlane_rug()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_rug.md)
call `offset = 2` and a `shape` or `colour` that sets it apart from the
first, and widen the gutter to fit both columns.

``` r

patient_disposition |>
  mutate(
    prior_drug = if_else(prior_drug == "Yes", "Prior therapy", NA),
    responder = if_else(!is.na(partial_response), "Responder", NA)
  ) |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  geom_swimlane_rug(subject, prior_drug) +
  geom_swimlane_rug(
    subject, responder,
    offset = 2, shape = "diamond", colour = "#1757ac"
  ) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane(gutter = 26)
```

![Swimlane plot with two columns of flags between the subject labels and
the lanes: a grey dot for prior therapy and, further left, a blue
diamond for subjects who
responded](gallery_files/figure-html/flags-1.png)

## Segments within a lane

### Stacked durations

With one row per subject and phase, the segments stack in the
factor-level order of the fill variable. Annotation layers still draw
one symbol per subject, so the same long data can feed them.

``` r

phases <- patient_disposition |>
  mutate(
    Treatment = weeks_on_treatment,
    `Follow-up` = weeks_on_study - weeks_on_treatment
  ) |>
  tidyr::pivot_longer(
    c(Treatment, `Follow-up`),
    names_to = "phase", values_to = "weeks"
  ) |>
  mutate(phase = factor(phase, levels = c("Treatment", "Follow-up"))) |>
  order_swimlane(subject, weeks)

ggplot(phases) +
  geom_swimlane(subject, weeks, phase) +
  geom_swimlane_status(subject, weeks_on_study, reason_off_study) +
  scale_x_swimlane(every = 12) +
  labs(title = "Treatment and follow-up phases", x = "Weeks on study") +
  theme_swimlane()
```

![Swimlane plot where each lane is a blue treatment segment followed by
an orange follow-up segment, separated by a hairline gap, with a status
symbol past each lane end](gallery_files/figure-html/stacked-1.png)

[`order_swimlane()`](https://tgerke.github.io/ggswimlane/reference/order_swimlane.md)
sorts on each subject’s total here, because it sums the rows for a
subject before ordering.

### Intervals

Pass `start` and `end` instead of a duration and each row is drawn where
it falls. That is how to show a gap, such as a held dose, or a second
kind of time, such as follow-up after treatment. A small `width` turns a
lane into a thin line.

This example uses the bundled trial tables, which record months since
first dose: `trial_treatment` has one row per treatment interval and
`trial_subjects` one row per subject. Some subjects have two intervals,
so `.fun = max` orders the lanes on each subject’s last treatment month.

``` r

lanes <- order_swimlane(trial_treatment, subject, end, .fun = max)

ggplot() +
  geom_swimlane(subject, start = start, end = end, data = lanes) +
  geom_swimlane(
    subject,
    start = treatment_end, end = followup_end,
    data = trial_subjects, width = 0.12, fill = "#ccd0d7"
  ) +
  scale_x_swimlane(every = 3) +
  labs(x = "Months since first dose") +
  theme_swimlane()
```

![Swimlane plot of 27 subjects with blue lanes for time on treatment,
some broken by a gap where dosing was held, and thin grey lines
continuing through follow-up](gallery_files/figure-html/intervals-1.png)

The lanes and the follow-up lines come from two different tables. See
[`vignette("trial-tables")`](https://tgerke.github.io/ggswimlane/articles/trial-tables.md)
for the full version of this figure, with events and dose-level panels.

## Calendar time

`start` and `end` can also be dates, which puts the lanes on a calendar
axis and shows when each subject enrolled. The bundled data records
weeks on study, so this example first gives every subject an enrollment
date, with the three subjects still on study running up to a data
cutoff.

``` r

cutoff <- as.Date("2025-06-30")

set.seed(7)
by_date <- patient_disposition |>
  mutate(
    # still on study: seen at the cutoff; otherwise up to 200 days before it
    last_seen = cutoff -
      if_else(is.na(reason_off_study), 0L, sample(0:200, n(), replace = TRUE)),
    enrolled = last_seen - round(weeks_on_study * 7)
  ) |>
  order_swimlane(subject, enrolled, .desc = TRUE)

ggplot(by_date) +
  geom_vline(xintercept = cutoff, linetype = "dashed", colour = "grey60") +
  geom_swimlane(subject, start = enrolled, end = last_seen) +
  geom_swimlane_status(subject, last_seen, reason_off_study) +
  scale_x_date(
    date_breaks = "3 months", date_labels = "%b %Y",
    expand = expansion(mult = c(0.02, 0.06))
  ) +
  labs(x = NULL, caption = "Dashed line: data cutoff, 30 June 2025") +
  theme_swimlane()
```

![Swimlane plot on a calendar axis running from 2023 to mid-2025. Lanes
start at staggered enrollment dates, earliest at the top, and each ends
in a status symbol. A dashed vertical line marks the data cutoff, where
the three subjects still on study end with an
arrow.](gallery_files/figure-html/calendar-1.png)

[`order_swimlane()`](https://tgerke.github.io/ggswimlane/reference/order_swimlane.md)
takes a date as well, and `.desc = TRUE` puts the earliest enrollment at
the top.
[`scale_x_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_x_swimlane.md)
is for numeric time, so a date axis uses
[`scale_x_date()`](https://ggplot2.tidyverse.org/reference/scale_date.html).
Ordinary ggplot2 layers, such as the cutoff line, can be mixed in with
the swimlane layers.

## Choosing symbols

Symbols are assigned in legend order. To choose them yourself, either
fix the symbol for a marker or rug layer with its `shape` argument, or
pin statuses and events to symbols with a named vector in
[`scale_shape_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md).
Any level you leave out takes the next symbol not already in use, so a
partial list is enough. Pinning is also how to keep a status on the same
symbol across the figures of a report.

``` r

patient_disposition |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  geom_swimlane_status(subject, weeks_on_study, reason_off_study) +
  scale_shape_swimlane(
    values = c("Completed" = "star", "Adverse event" = "cross")
  ) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane()
```

![Swimlane plot in which completed subjects are marked with a star and
adverse events with a cross, while the other statuses take the first
automatic symbols: circle, square and
triangle](gallery_files/figure-html/symbols-1.png)

These are the symbol names. The first ten are handed out automatically,
in this order; the rest are used only when you ask for them.

![Reference sheet of the sixteen symbol names, each drawn beside its
name: circle, square, triangle, diamond, triangle_down, their five open
forms, then star, cross, plus, bar, dot and
arrow](gallery_files/figure-html/symbol-sheet-1.png)

## Coloring events

To color events by type, give `colour` a vector named by the event
types. Each event keeps a single legend entry, drawn in its color,
alongside any status symbols. Types you leave out stay in the default
color. The events here come from `trial_events`, which has one row per
event.

``` r

lanes <- order_swimlane(trial_treatment, subject, end, .fun = max)

ggplot() +
  geom_swimlane(
    subject,
    start = start, end = end,
    data = lanes, fill = "#c9cdd4"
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
  geom_swimlane_status(
    subject, treatment_end, end_reason,
    ongoing = "Treatment ongoing",
    data = filter(trial_subjects, !end_reason %in% "Progression")
  ) +
  scale_shape_swimlane(
    values = c(
      "First response" = "diamond", "Progression" = "bar", "Death" = "cross"
    )
  ) +
  scale_x_swimlane(every = 3) +
  labs(x = "Months since first dose") +
  theme_swimlane()
```

![Swimlane plot with grey lanes and follow-up lines, blue diamonds for
first response, orange bars for progression, dark crosses for death, a
dark circle for the one treatment stopped for an adverse event and
arrows for ongoing treatment, all in one
legend](gallery_files/figure-html/colours-1.png)

`colour_var` maps a column to color through a color scale instead, for
when color should follow something other than the event type. That color
gets a legend of its own. Here each first response takes the color of
the best response that subject went on to reach.

``` r

responses <- trial_events |>
  filter(event == "First response") |>
  left_join(
    select(trial_subjects, subject, best_response),
    by = "subject"
  )

ggplot() +
  geom_swimlane(
    subject,
    start = start, end = end,
    data = lanes, fill = "#c9cdd4"
  ) +
  geom_swimlane_marker(
    subject, month,
    marker_label = "First response", shape = "diamond",
    colour_var = best_response, data = responses
  ) +
  scale_colour_manual(
    values = c("Complete response" = "#1757ac", "Partial response" = "#6aabf1")
  ) +
  scale_x_swimlane(every = 3) +
  labs(x = "Months since first dose", colour = "Best overall response") +
  theme_swimlane()
```

![Swimlane plot with grey lanes and a diamond at each first response,
dark blue where the subject's best response was a complete response and
light blue where it was a partial response. A separate color legend is
titled Best overall
response.](gallery_files/figure-html/colour-var-1.png)

Leave out the manual scale and the colors come from the theme’s palette,
as lane fills do.

## Text labels

[`geom_swimlane_label()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_label.md)
writes text a fixed gap past the end of each lane, as an alternative to
status symbols. Subjects with `NA` are skipped, which would leave
ongoing subjects looking the same as missing data, so recode them to a
label first. `extra_margin_r` makes room for the longest label.

``` r

patient_disposition |>
  mutate(reason_off_study = coalesce(reason_off_study, "On study")) |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  geom_swimlane_label(subject, weeks_on_study, reason_off_study) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane(extra_margin_r = 70)
```

![Swimlane plot with each subject's status, including On study, written
as grey text just past the end of its
lane](gallery_files/figure-html/labels-1.png)

## Legends

The legend sits in a sidebar by default, which holds at any figure
width. For a wide figure, `legend = "top"` lays the keys out in rows
aligned with the title. Legends have no title until you give them one
with [`labs()`](https://ggplot2.tidyverse.org/reference/labs.html).

``` r

patient_disposition |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  geom_swimlane_status(subject, weeks_on_study, reason_off_study) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study", fill = "Cohort", shape = "End of study") +
  theme_swimlane(legend = "top")
```

![Swimlane plot with the legend in rows across the top, a row for cohort
titled Cohort and two rows of status symbols titled End of
study](gallery_files/figure-html/legend-top-1.png)

## Colors and other theme settings

[`theme_swimlane()`](https://tgerke.github.io/ggswimlane/reference/theme_swimlane.md)
carries the color palette, so adding a fill scale of your own replaces
it without a message.
[`scale_fill_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md)
also offers the Okabe-Ito palette by name, for work that needs to cite a
published colorblind-safe standard. Other theme settings pass through
[`theme_swimlane()`](https://tgerke.github.io/ggswimlane/reference/theme_swimlane.md).

``` r

patient_disposition |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort, radius = 0) +
  scale_fill_swimlane(palette = "okabe_ito") +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane(base_size = 12)
```

![Swimlane plot with Okabe-Ito blue and orange lanes, square lane ends
and a larger base font](gallery_files/figure-html/custom-1.png)

### Another theme

The layers work under any theme.
[`theme_swimlane()`](https://tgerke.github.io/ggswimlane/reference/theme_swimlane.md)
is what supplies the palette, so under another theme add
[`scale_fill_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md)
to keep the package colors, and
[`scale_colour_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md)
if you use `colour_var`.
[`geom_swimlane_rug()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_rug.md)
also needs room made for its flags, as its help page describes.

``` r

patient_disposition |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  geom_swimlane_status(subject, weeks_on_study, reason_off_study) +
  scale_fill_swimlane() +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study", y = NULL) +
  theme_bw()
```

![Swimlane plot drawn under ggplot2's black-and-white theme, with a
boxed panel and gridlines, lanes in the package's blue and orange, and
the usual status symbols](gallery_files/figure-html/other-theme-1.png)

## Many subjects

Lanes thin out as rows get shorter, so a large cohort still fits on a
page. Symbols keep their size until the rows are about as short as the
symbols, and only then shrink. What needs attention is the figure
height, the symbol size and the subject labels: allow roughly a tenth of
an inch per lane, pick a smaller `size` so that symbols on neighboring
lanes stay apart, and shrink or drop the labels.

``` r

set.seed(1)
cohort_of_80 <- tibble(
  subject = sprintf("%03d", sample(100:999, 80)),
  arm = sample(c("Arm A", "Arm B"), 80, replace = TRUE),
  weeks = round(rweibull(80, shape = 1.3, scale = 42), 1),
  status = sample(
    c("Completed", "Adverse event", "Disease progression", NA), 80,
    replace = TRUE, prob = c(0.2, 0.15, 0.45, 0.2)
  )
)

cohort_of_80 |>
  order_swimlane(subject, weeks, arm) |>
  ggplot() +
  geom_swimlane(subject, weeks, arm) +
  geom_swimlane_status(subject, weeks, status, size = 2) +
  facet_swimlane(arm) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study", caption = "Simulated data") +
  theme_swimlane(axis.text.y = element_text(size = 5.5), gutter = 6)
```

![Swimlane plot of 80 subjects in two arms on one page, with thin lanes,
small status symbols and small subject
labels](gallery_files/figure-html/dense-1.png)

## Fonts

[`theme_swimlane()`](https://tgerke.github.io/ggswimlane/reference/theme_swimlane.md)
sets no font family, so plots use your graphics device’s default font
and need no font to be installed. To use a house font, pass any
installed font’s name as `base_family`:

``` r

patient_disposition |>
  order_swimlane(subject, weeks_on_study, cohort) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study, cohort) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane(base_family = "Atkinson Hyperlegible")
```

Font lookup depends on the graphics device. The
[ragg](https://ragg.r-lib.org) devices resolve any font installed on
your system by name; in R Markdown or Quarto, set the chunk option
`dev = "ragg_png"`. The base
[`pdf()`](https://rdrr.io/r/grDevices/pdf.html) device only knows a
handful of built-in typefaces, so for PDF output with a house font use
`dev = "cairo_pdf"` where it is available. Lanes and symbols are drawn
as shapes and do not depend on a font, so they look the same on every
device.
