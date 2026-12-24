# From trial tables to a swimlane

``` r

library(dplyr)
library(ggplot2)
library(ggswimlane)
```

A swimlane usually combines data that lives in different tables. This
article builds one from three, without first merging them into a single
wide table.

## The tables

The package includes a simulated dose-escalation trial of 27
participants. All times are months since first dose.

`trial_subjects` has one row per subject:

``` r

trial_subjects
#> # A tibble: 27 × 6
#>    subject dose   best_response       treatment_end end_reason  followup_end
#>    <chr>   <fct>  <fct>                       <dbl> <chr>              <dbl>
#>  1 01-225  100 mg Stable disease                6.6 NA                   6.6
#>  2 01-370  100 mg Progressive disease           2.1 Progression          5.9
#>  3 01-190  100 mg Stable disease                8.9 Progression         14.9
#>  4 01-554  100 mg Partial response             12.3 NA                  12.3
#>  5 01-565  100 mg Progressive disease           1.5 Progression          2.5
#>  6 01-104  100 mg Stable disease                6.8 NA                   6.8
#>  7 02-802  200 mg Partial response              7.6 Progression         10.6
#>  8 02-944  200 mg Progressive disease           2.2 Progression          5.3
#>  9 02-552  200 mg Stable disease                4.6 Progression         14.3
#> 10 02-755  200 mg Complete response            23.9 NA                  23.9
#> # ℹ 17 more rows
```

`trial_treatment` has one row per treatment interval. Five subjects had
dosing held and restarted, so they have two rows:

``` r

trial_treatment |>
  filter(n() > 1, .by = subject)
#> # A tibble: 10 × 4
#>    subject dose   start   end
#>    <chr>   <fct>  <dbl> <dbl>
#>  1 01-190  100 mg   0     3.7
#>  2 01-190  100 mg   4.6   8.9
#>  3 02-802  200 mg   0     4.7
#>  4 02-802  200 mg   5.6   7.6
#>  5 03-771  400 mg   0     4.7
#>  6 03-771  400 mg   5.9  13.2
#>  7 03-785  400 mg   0     5.3
#>  8 03-785  400 mg   6.2   8.8
#>  9 03-234  400 mg   0     4.4
#> 10 03-234  400 mg   5.6   7.4
```

`trial_events` has one row per event:

``` r

trial_events
#> # A tibble: 38 × 3
#>    subject month event         
#>    <chr>   <dbl> <fct>         
#>  1 01-190    8.9 Progression   
#>  2 01-370    2.1 Progression   
#>  3 01-554    1.8 First response
#>  4 01-565    1.5 Progression   
#>  5 01-565    2.5 Death         
#>  6 02-113    1.6 Progression   
#>  7 02-351    3.1 Progression   
#>  8 02-351    4.4 Death         
#>  9 02-552    4.6 Progression   
#> 10 02-633    3.3 Progression   
#> # ℹ 28 more rows
```

If your study follows CDISC ADaM, `trial_subjects` plays the part of the
subject-level dataset (ADSL), and the other two tables would come from
your exposure and response analysis datasets. Two things to check when
you bring those in are covered [at the end](#bringing-your-own-data).

## Step 1: order the lanes

Lane order is a property of the data, set by releveling the subject
column.
[`order_swimlane()`](https://tgerke.github.io/ggswimlane/reference/order_swimlane.md)
does that. The treatment table has several rows for some subjects, so
`.fun = max` orders each subject on their last treatment month, and
passing `dose` keeps each dose level together.

``` r

lanes <- trial_treatment |>
  left_join(
    select(trial_subjects, subject, best_response),
    by = "subject"
  ) |>
  order_swimlane(subject, end, dose, .fun = max)
```

Only this table needs ordering. Layers drawn from the other tables
follow the same lane order, whichever layer is added first.

## Step 2: draw treatment as intervals

Passing `start` and `end` draws each row where it falls, which leaves a
gap where dosing was held.

``` r

response_colors <- c(
  "Complete response" = "#1757ac",
  "Partial response" = "#6aabf1",
  "Stable disease" = "#a7aebb",
  "Progressive disease" = "#f18a59"
)

p <- ggplot() +
  geom_swimlane(
    subject,
    start = start, end = end, fill_var = best_response,
    data = lanes
  ) +
  scale_fill_manual(values = response_colors) +
  scale_x_swimlane(every = 3) +
  labs(x = "Months since first dose", fill = "Best overall response") +
  theme_swimlane()

p
```

![Swimlane plot of 27 subjects with lanes for time on treatment, colored
by best overall response, some broken by a gap where dosing was
held](trial-tables_files/figure-html/lanes-1.png)

Best overall response has an order, from complete response to
progression, so the colors run from dark blue through grey to orange.
The default palette is meant for categories with no order, such as
cohorts.

## Step 3: add follow-up

Follow-up after treatment is a second interval per subject, from
`treatment_end` to `followup_end` in the subject table. A small `width`
draws it as a thin line. Subjects still on treatment have no follow-up
yet, so their two columns are equal and nothing is drawn for them.

``` r

p <- p +
  geom_swimlane(
    subject,
    start = treatment_end, end = followup_end,
    data = trial_subjects, width = 0.12, fill = "#ccd0d7"
  )

p
```

![The same plot with thin grey lines continuing through follow-up from
the lane ends of subjects who have stopped
treatment](trial-tables_files/figure-html/followup-1.png)

## Step 4: mark events

The events table has one row per event and no response or dose columns.
It only needs the subject and the time. `marker_var` gives each event
type its own symbol, and
[`scale_shape_swimlane()`](https://tgerke.github.io/ggswimlane/reference/scale_fill_swimlane.md)
pins the symbols that suit these events: a bar where treatment stops for
progression and a cross for death.

``` r

p <- p +
  geom_swimlane_marker(
    subject, month,
    marker_var = event, data = trial_events
  ) +
  scale_shape_swimlane(
    values = c(
      "First response" = "diamond", "Progression" = "bar", "Death" = "cross"
    )
  ) +
  labs(shape = "Events")

p
```

![The same plot with diamonds for first response, vertical bars for
progression at the end of treatment and crosses for death at the end of
follow-up](trial-tables_files/figure-html/events-1.png)

## Step 5: show how treatment ended

[`geom_swimlane_status()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane_status.md)
puts a symbol just past the lane end for each subject’s status, and an
arrow where the status is `NA`. Here `end_reason` is `NA` for subjects
still on treatment. Progression is already marked as an event, so those
rows are filtered out. That leaves an arrow for each subject still on
treatment and a symbol for the one subject who stopped because of an
adverse event. The filter uses `%in%` because it keeps the `NA` rows,
which `!=` would drop.

``` r

p <- p +
  geom_swimlane_status(
    subject, treatment_end, end_reason,
    ongoing = "Treatment ongoing",
    data = filter(trial_subjects, !end_reason %in% "Progression")
  )

p
```

![The same plot with an arrow past the lane end of each subject still on
treatment, and a circle past the lane end of the one subject who stopped
for an adverse event](trial-tables_files/figure-html/ongoing-1.png)

## Step 6: group by dose

[`facet_swimlane()`](https://tgerke.github.io/ggswimlane/reference/facet_swimlane.md)
gives each dose level its own panel. The events table has no `dose`
column, and it does not need one: each event follows its subject into
that subject’s panel.

``` r

p +
  facet_swimlane(dose) +
  labs(
    title = "Treatment duration and response by dose level",
    subtitle = paste(
      "Lanes show time on treatment, with gaps for dose interruptions;",
      "thin lines show follow-up"
    ),
    caption = "Simulated data"
  )
```

![The finished plot in three panels headed 100 mg, 200 mg and 400 mg,
each with its own subjects ordered by last treatment
month](trial-tables_files/figure-html/dose-1.png)

With
[`facet_wrap()`](https://ggplot2.tidyverse.org/reference/facet_wrap.html)
in place of
[`facet_swimlane()`](https://tgerke.github.io/ggswimlane/reference/facet_swimlane.md),
ggplot2 would repeat the events in all three panels, because a layer
with no faceting column is drawn in every panel. Joining `dose` onto the
events table avoids that too.

## Bringing your own data

Two details tend to need attention when the tables come from analysis
datasets.

Time is often recorded as a study day. ADaM’s relative day variables,
such as `ASTDY` and `AENDY`, count from an anchor date and are usually
derived so that the anchor date itself is day 1, with no day 0. If the
axis should start at zero on the day of first dose, subtract 1 before
converting, and check the derivation in your own specifications. A
common convention for months is to divide days by 30.4375.

``` r

exposure |>
  mutate(
    start = (ASTDY - 1) / 30.4375,
    end = AENDY / 30.4375
  )
```

`exposure` stands for your own table of treatment intervals. Only the
start is shifted, so an interval from day 1 to day 28 starts at zero and
keeps its full length of 28 days.

Subject identifiers are the other. A swimlane shows one line per person,
and a figure that circulates beyond the study team may not need the real
identifier on the axis. Relabeling the lanes keeps the plot and drops
the identifier:

``` r

masked <- lanes |>
  filter(dose == "100 mg") |>
  mutate(
    subject = droplevels(subject),
    label = paste("Subject", nlevels(subject) - as.integer(subject) + 1)
  )

ggplot(masked) +
  geom_swimlane(
    subject,
    start = start, end = end, fill_var = best_response
  ) +
  scale_y_discrete(labels = \(id) masked$label[match(id, masked$subject)]) +
  scale_fill_manual(values = response_colors) +
  scale_x_swimlane(every = 3) +
  labs(x = "Months since first dose") +
  theme_swimlane()
```

![Swimlane plot of the six subjects at 100 mg with lanes labeled Subject
1 to Subject 6 instead of their
identifiers](trial-tables_files/figure-html/masked-1.png)
