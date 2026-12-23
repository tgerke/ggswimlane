#' Order a tibble for swimlane plotting
#'
#' Relevels an identifying column (often subject ID) as a factor ordered by a
#' second variable (often study duration), with the option to perform this
#' sorting within groups. Run before [ggplot2::ggplot()] +
#' [geom_swimlane()] so lanes appear shortest-to-longest from the bottom up.
#'
#' @details
#' Data with several rows per subject (stacked segments or intervals) is
#' ordered on one value per subject, found by applying `.fun` to that
#' subject's rows. The default, `sum`, gives the total of stacked durations;
#' use `max` when `order_by` holds interval end times.
#'
#' @param .data A tibble or data.frame.
#' @param id_var Row (often subject) ID; releveled in place.
#' @param order_by Numeric or date variable to sort by, often time on study.
#' @param order_within Optional variable to sort within, often cohort.
#' @param .fun Function that reduces a subject's `order_by` values to one
#'   value.
#' @param .desc If `TRUE`, lanes run longest-to-shortest from the bottom up.
#'
#' @return `.data` with `id_var` converted to a factor whose levels are in
#'   lane order, bottom lane first.
#' @export
#'
#' @examples
#' patient_disposition |>
#'   order_swimlane(subject, weeks_on_study, cohort)
#'
#' # several rows per subject: order by each subject's last treatment day
#' trial_treatment |>
#'   order_swimlane(subject, end, .fun = max)
order_swimlane <- function(.data, id_var, order_by, order_within = NULL,
                           .fun = sum, .desc = FALSE) {
  id_sym <- rlang::ensym(id_var)
  by_quo <- rlang::enquo(order_by)
  within_quo <- rlang::enquo(order_within)
  has_within <- !rlang::quo_is_null(within_quo)

  cols <- c(
    rlang::as_name(id_sym),
    quo_col_name(by_quo),
    if (has_within) quo_col_name(within_quo)
  )
  check_swimlane_cols(.data, cols, "order_swimlane")

  by <- dplyr::pull(.data, {{ order_by }})
  if (!is.numeric(by) && !inherits(by, c("Date", "POSIXt", "difftime"))) {
    cli::cli_abort(
      "{.arg order_by} must be a numeric or date column.",
      call = NULL
    )
  }

  lanes <- dplyr::summarise(
    .data,
    .swim_by = .fun({{ order_by }}),
    .by = c(!!id_sym, {{ order_within }})
  )
  lanes <- dplyr::arrange(
    lanes,
    if (has_within) dplyr::desc({{ order_within }}),
    if (.desc) dplyr::desc(.data$.swim_by) else .data$.swim_by
  )
  levels <- unique(as.character(dplyr::pull(lanes, !!id_sym)))

  dplyr::mutate(
    .data,
    !!id_sym := factor(as.character(!!id_sym), levels = levels)
  )
}
