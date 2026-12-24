#' A simulated patient disposition table
#'
#' A dataset describing assigned cohort, time on study, and key
#' patient characteristics for 20 simulated trial participants.
#'
#' @format A data frame with 20 rows and 7 variables:
#' \describe{
#'   \item{subject}{subject identifier}
#'   \item{weeks_on_study}{weeks on study, as a dbl}
#'   \item{cohort}{study cohort}
#'   \item{reason_off_study}{a string describing reason for study exit;
#'     `NA` for subjects still on study}
#'   \item{prior_drug}{an indicator for receipt of therapy prior to trial}
#'   \item{partial_response}{timing of response with units as weeks_on_study;
#'     `NA` for subjects without a response}
#'   \item{weeks_on_treatment}{weeks in the active treatment phase; the
#'     remainder of weeks_on_study is follow-up}
#' }
"patient_disposition"

#' A simulated dose-escalation trial in three tables
#'
#' Three linked tables for 27 simulated participants in a dose-escalation
#' trial, shaped the way trial data usually arrives: one row per subject, one
#' row per treatment interval, and one row per event. They share the
#' `subject` identifier, and all times are months since first dose.
#'
#' @format
#' `trial_subjects` has 27 rows and 6 variables:
#' \describe{
#'   \item{subject}{subject identifier}
#'   \item{dose}{dose level, a factor: 100 mg, 200 mg or 400 mg}
#'   \item{best_response}{best overall response, a factor with levels running
#'     from complete response to progressive disease}
#'   \item{treatment_end}{month of the last dose, or of the data cutoff for
#'     subjects still on treatment}
#'   \item{end_reason}{why treatment ended; `NA` for subjects still on
#'     treatment}
#'   \item{followup_end}{month of last contact, which equals `treatment_end`
#'     for subjects still on treatment}
#' }
#'
#' `trial_treatment` has 32 rows and 4 variables, with two rows for each of
#' the five subjects whose treatment was held and restarted:
#' \describe{
#'   \item{subject}{subject identifier}
#'   \item{dose}{dose level}
#'   \item{start, end}{first and last month of the treatment interval}
#' }
#'
#' `trial_events` has 38 rows and 3 variables:
#' \describe{
#'   \item{subject}{subject identifier}
#'   \item{month}{month of the event}
#'   \item{event}{event type, a factor: First response, Progression or Death}
#' }
#'
#' @examples
#' library(ggplot2)
#'
#' ggplot() +
#'   geom_swimlane(
#'     subject, start = start, end = end,
#'     data = order_swimlane(trial_treatment, subject, end, dose, .fun = max)
#'   ) +
#'   geom_swimlane_marker(subject, month, marker_var = event, data = trial_events) +
#'   facet_swimlane(dose) +
#'   scale_x_swimlane(every = 3) +
#'   labs(x = "Months since first dose") +
#'   theme_swimlane()
"trial_subjects"

#' @rdname trial_subjects
#' @format NULL
"trial_treatment"

#' @rdname trial_subjects
#' @format NULL
"trial_events"
