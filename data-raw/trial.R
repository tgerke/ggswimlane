library(dplyr)

# A simulated dose-escalation trial in three linked tables: one row per
# subject, one row per treatment interval, and one row per event. Times are
# months since first dose.
set.seed(20261223)

n <- 27
dose_levels <- c("100 mg", "200 mg", "400 mg")
response_levels <- c(
  "Complete response", "Partial response", "Stable disease",
  "Progressive disease"
)
# response gets more likely with dose
response_prob <- list(
  "100 mg" = c(0.00, 0.17, 0.33, 0.50),
  "200 mg" = c(0.10, 0.30, 0.35, 0.25),
  "400 mg" = c(0.20, 0.40, 0.25, 0.15)
)
# assessments every 8 weeks
assessment_months <- c(1.8, 3.7, 5.5)

trial_subjects <- tibble(
  subject = sprintf("%02d-%03d", rep(1:3, c(6, 9, 12)), sample(100:999, n)),
  dose = factor(rep(dose_levels, c(6, 9, 12)), levels = dose_levels),
  # months from first dose to the data cutoff
  cutoff = runif(n, min = 6, max = 24)
) |>
  rowwise() |>
  mutate(
    best_response = sample(
      response_levels, 1,
      prob = response_prob[[as.character(dose)]]
    ),
    planned = switch(best_response,
      "Complete response" = runif(1, 12, 30),
      "Partial response" = runif(1, 7, 24),
      "Stable disease" = runif(1, 3.5, 10),
      "Progressive disease" = runif(1, 1.4, 3.8)
    ),
    treatment_end = min(planned, cutoff),
    on_treatment = planned >= cutoff,
    first_response = if (best_response %in% response_levels[1:2]) {
      sample(assessment_months[assessment_months < treatment_end - 0.5], 1)
    } else {
      NA_real_
    },
    end_reason = case_when(
      on_treatment ~ NA_character_,
      best_response == "Progressive disease" ~ "Progression",
      TRUE ~ sample(
        c("Progression", "Adverse event", "Patient decision"), 1,
        prob = c(0.7, 0.2, 0.1)
      )
    ),
    # at least 0.8 months after treatment, so a death marker never lands on
    # top of the progression marker at the end of the lane
    followup_end = if (on_treatment) {
      treatment_end
    } else {
      min(cutoff, treatment_end + 0.8 + rexp(1, rate = 1 / 6))
    },
    died = !on_treatment && followup_end < cutoff && runif(1) < 0.7
  ) |>
  ungroup() |>
  mutate(
    best_response = factor(best_response, levels = response_levels),
    across(c(treatment_end, first_response, followup_end), \(x) round(x, 1))
  )

# Five subjects with longer courses hold treatment for about a month
held <- trial_subjects |>
  filter(treatment_end > 7) |>
  slice_sample(n = 5) |>
  mutate(
    hold_start = round(treatment_end * runif(n(), 0.35, 0.65), 1),
    hold_end = round(hold_start + runif(n(), 0.7, 1.3), 1)
  ) |>
  select(subject, hold_start, hold_end)

trial_treatment <- trial_subjects |>
  left_join(held, by = "subject") |>
  reframe(
    start = if (is.na(hold_start)) 0 else c(0, hold_end),
    end = if (is.na(hold_start)) treatment_end else c(hold_start, treatment_end),
    .by = c(subject, dose)
  )

trial_events <- bind_rows(
  trial_subjects |>
    filter(!is.na(first_response)) |>
    transmute(subject, month = first_response, event = "First response"),
  trial_subjects |>
    filter(end_reason == "Progression") |>
    transmute(subject, month = treatment_end, event = "Progression"),
  trial_subjects |>
    filter(died) |>
    transmute(subject, month = followup_end, event = "Death")
) |>
  mutate(
    event = factor(event, levels = c("First response", "Progression", "Death"))
  ) |>
  arrange(subject, month)

trial_subjects <- trial_subjects |>
  select(
    subject, dose, best_response, treatment_end, end_reason, followup_end
  )

usethis::use_data(
  trial_subjects, trial_treatment, trial_events,
  overwrite = TRUE
)
