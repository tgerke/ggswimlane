
<!-- README.md is generated from README.Rmd. Please edit that file -->

# ggswimlane

<!-- badges: start -->

[![R-CMD-check](https://github.com/tgerke/ggswimlane/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/tgerke/ggswimlane/actions/workflows/R-CMD-check.yaml)
[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

ggswimlane is a ggplot2 extension for swimlane (swimmer) plots, a common
way to show patient trajectories through a clinical trial: one lane per
subject, with events, status and baseline characteristics marked along
it. Each layer takes bare column names and adds its own legend entries,
and the theme and palettes are set up for figures that go straight into
a report.

## Installation

You can install the development version of ggswimlane from
[GitHub](https://github.com/tgerke/ggswimlane) with:

``` r
# install.packages("pak")
pak::pak("tgerke/ggswimlane")
```

## One table

The bundled `patient_disposition` data has one row per subject. Order
the lanes, then add a layer for each thing you want to show.
`geom_swimlane_rug()` flags each subject whose value is not `NA` and
uses that value as the legend label, so `prior_drug` is recoded first:

``` r
library(dplyr)
library(ggplot2)
library(ggswimlane)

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
  labs(
    title = "Time on study by subject",
    subtitle = "20 participants in two cohorts, ordered by time on study",
    x = "Weeks on study",
    caption = "Simulated data"
  ) +
  theme_swimlane()
```

<img src="man/figures/README-example-1.png" alt="Swimlane plot of 20 subjects in two panels headed Cohort A and Cohort B. Each subject has a thin rounded lane, blue or orange by cohort, running from zero to their weeks on study. A symbol just past each lane end gives the reason off study, with an arrow for subjects still on study. Diamonds on the lanes mark partial responses, and small grey dots beside the subject labels flag prior therapy." width="100%" />

## Several tables

Trial data usually arrives as several tables: one row per subject, one
per treatment interval, one per event. Every layer accepts its own
`data`, so each table can be drawn as it is. Here the lanes come from
`trial_treatment`, with gaps where dosing was held, and the events come
from `trial_events`. Progression is one of those events, so the status
layer is given only the subjects whose treatment did not end that way:

``` r
response_colors <- c(
  "Complete response" = "#1757ac",
  "Partial response" = "#6aabf1",
  "Stable disease" = "#a7aebb",
  "Progressive disease" = "#f18a59"
)

lanes <- trial_treatment |>
  left_join(
    select(trial_subjects, subject, best_response),
    by = "subject"
  ) |>
  order_swimlane(subject, end, dose, .fun = max)

ggplot() +
  geom_swimlane(
    subject,
    start = start, end = end, fill_var = best_response,
    data = lanes
  ) +
  geom_swimlane(
    subject,
    start = treatment_end, end = followup_end,
    data = trial_subjects, width = 0.12, fill = "#ccd0d7"
  ) +
  geom_swimlane_marker(
    subject, month,
    marker_var = event, data = trial_events
  ) +
  geom_swimlane_status(
    subject, treatment_end, end_reason,
    ongoing = "Treatment ongoing",
    data = filter(trial_subjects, !end_reason %in% "Progression")
  ) +
  facet_swimlane(dose) +
  scale_fill_manual(values = response_colors) +
  scale_shape_swimlane(
    values = c(
      "First response" = "diamond", "Progression" = "bar", "Death" = "cross"
    )
  ) +
  scale_x_swimlane(every = 3) +
  labs(
    title = "Treatment duration and response by dose level",
    subtitle = paste(
      "Lanes show time on treatment, with gaps for dose interruptions;",
      "thin lines show follow-up"
    ),
    x = "Months since first dose",
    fill = "Best overall response",
    shape = "Events",
    caption = "Simulated data"
  ) +
  theme_swimlane()
```

<img src="man/figures/README-trial-1.png" alt="Swimlane plot of 27 subjects in three panels by dose level: 100, 200 and 400 mg. Lanes show time on treatment in months, colored by best overall response, with gaps for dose interruptions. Thin grey lines continue the lanes of subjects who have stopped treatment through follow-up. Diamonds mark first response, vertical bars mark progression, crosses mark death, a circle marks the one treatment stopped for an adverse event, and arrows mark treatment that is still ongoing." width="100%" />

## Learn more

- The
  [gallery](https://tgerke.github.io/ggswimlane/articles/gallery.html)
  covers each layer, calendar dates, symbols and colors, legends, themes
  and fonts.
- [From trial tables to a
  swimlane](https://tgerke.github.io/ggswimlane/articles/trial-tables.html)
  builds the second figure step by step and explains how the layers line
  up across tables.
