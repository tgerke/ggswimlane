# A simulated dose-escalation trial in three tables

Three linked tables for 27 simulated participants in a dose-escalation
trial, shaped the way trial data usually arrives: one row per subject,
one row per treatment interval, and one row per event. They share the
`subject` identifier, and all times are months since first dose.

## Usage

``` r
trial_subjects

trial_treatment

trial_events
```

## Format

`trial_subjects` has 27 rows and 6 variables:

- subject:

  subject identifier

- dose:

  dose level, a factor: 100 mg, 200 mg or 400 mg

- best_response:

  best overall response, a factor with levels running from complete
  response to progressive disease

- treatment_end:

  month of the last dose, or of the data cutoff for subjects still on
  treatment

- end_reason:

  why treatment ended; `NA` for subjects still on treatment

- followup_end:

  month of last contact, which equals `treatment_end` for subjects still
  on treatment

`trial_treatment` has 32 rows and 4 variables, with two rows for each of
the five subjects whose treatment was held and restarted:

- subject:

  subject identifier

- dose:

  dose level

- start, end:

  first and last month of the treatment interval

`trial_events` has 38 rows and 3 variables:

- subject:

  subject identifier

- month:

  month of the event

- event:

  event type, a factor: First response, Progression or Death

## Examples

``` r
library(ggplot2)

ggplot() +
  geom_swimlane(
    subject, start = start, end = end,
    data = order_swimlane(trial_treatment, subject, end, dose, .fun = max)
  ) +
  geom_swimlane_marker(subject, month, marker_var = event, data = trial_events) +
  facet_swimlane(dose) +
  scale_x_swimlane(every = 3) +
  labs(x = "Months since first dose") +
  theme_swimlane()
```
