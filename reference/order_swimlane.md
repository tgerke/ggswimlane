# Order a tibble for swimlane plotting

Relevels an identifying column (often subject ID) as a factor ordered by
a second variable (often study duration), with the option to perform
this sorting within groups. Run before
[`ggplot2::ggplot()`](https://ggplot2.tidyverse.org/reference/ggplot.html) +
[`geom_swimlane()`](https://tgerke.github.io/ggswimlane/reference/geom_swimlane.md)
so lanes appear shortest-to-longest from the bottom up.

## Usage

``` r
order_swimlane(
  .data,
  id_var,
  order_by,
  order_within = NULL,
  .fun = NULL,
  .desc = FALSE
)
```

## Arguments

- .data:

  A tibble or data.frame. Grouping is ignored for the ordering and kept
  in the result.

- id_var:

  Row (often subject) ID; releveled in place.

- order_by:

  Numeric or date variable to sort by, often time on study. An
  expression such as `end - start` also works.

- order_within:

  Optional variable to sort within, often cohort.

- .fun:

  Function that reduces a subject's `order_by` values to one value. The
  default is `sum` for numbers and `max` for dates.

- .desc:

  If `TRUE`, lanes run longest-to-shortest from the bottom up.

## Value

`.data` with `id_var` converted to a factor whose levels are in lane
order, bottom lane first.

## Details

Data with several rows per subject (stacked segments or intervals) is
ordered on one value per subject, found by applying `.fun` to that
subject's rows. By default a numeric `order_by` is summed, which gives
the total of stacked durations, and a date is reduced to its latest
value. Use `.fun = max` when a numeric `order_by` holds interval end
times.

## Examples

``` r
patient_disposition |>
  order_swimlane(subject, weeks_on_study, cohort)
#> # A tibble: 20 × 7
#>    subject weeks_on_study cohort   reason_off_study  prior_drug partial_response
#>    <fct>            <dbl> <chr>    <chr>             <chr>                 <dbl>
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

# several rows per subject: order by each subject's last treatment month
trial_treatment |>
  order_swimlane(subject, end, .fun = max)
#> # A tibble: 32 × 4
#>    subject dose   start   end
#>    <fct>   <fct>  <dbl> <dbl>
#>  1 01-225  100 mg   0     6.6
#>  2 01-370  100 mg   0     2.1
#>  3 01-190  100 mg   0     3.7
#>  4 01-190  100 mg   4.6   8.9
#>  5 01-554  100 mg   0    12.3
#>  6 01-565  100 mg   0     1.5
#>  7 01-104  100 mg   0     6.8
#>  8 02-802  200 mg   0     4.7
#>  9 02-802  200 mg   5.6   7.6
#> 10 02-944  200 mg   0     2.2
#> # ℹ 22 more rows

# .desc = TRUE reverses the order, so the longest lane is at the bottom
library(ggplot2)

patient_disposition |>
  order_swimlane(subject, weeks_on_study, .desc = TRUE) |>
  ggplot() +
  geom_swimlane(subject, weeks_on_study) +
  scale_x_swimlane(every = 12) +
  labs(x = "Weeks on study") +
  theme_swimlane()
```
