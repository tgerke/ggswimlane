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
#' subject's rows. By default a numeric `order_by` is summed, which gives the
#' total of stacked durations, and a date is reduced to its latest value. Use
#' `.fun = max` when a numeric `order_by` holds interval end times.
#'
#' @param .data A tibble or data.frame. Grouping is ignored for the ordering
#'   and kept in the result.
#' @param id_var Row (often subject) ID; releveled in place.
#' @param order_by Numeric or date variable to sort by, often time on study.
#'   An expression such as `end - start` also works.
#' @param order_within Optional variable to sort within, often cohort.
#' @param .fun Function that reduces a subject's `order_by` values to one
#'   value. The default is `sum` for numbers and `max` for dates.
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
#' # several rows per subject: order by each subject's last treatment month
#' trial_treatment |>
#'   order_swimlane(subject, end, .fun = max)
#'
#' # .desc = TRUE reverses the order, so the longest lane is at the bottom
#' library(ggplot2)
#'
#' patient_disposition |>
#'   order_swimlane(subject, weeks_on_study, .desc = TRUE) |>
#'   ggplot() +
#'   geom_swimlane(subject, weeks_on_study) +
#'   scale_x_swimlane(every = 12) +
#'   labs(x = "Weeks on study") +
#'   theme_swimlane()
order_swimlane <- function(.data, id_var, order_by, order_within = NULL,
                           .fun = NULL, .desc = FALSE) {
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

  groups <- dplyr::groups(.data)
  ungrouped <- dplyr::ungroup(.data)
  by <- rlang::eval_tidy(by_quo, ungrouped)
  is_date <- inherits(by, c("Date", "POSIXt"))
  if (!is.numeric(by) && !is_date && !inherits(by, "difftime")) {
    cli::cli_abort(
      "{.arg order_by} must be a numeric or date column.",
      call = NULL
    )
  }
  .fun <- .fun %||% if (is_date) max else sum

  lanes <- dplyr::summarise(
    ungrouped,
    .swim_by = .fun(!!by_quo),
    .by = c(!!id_sym, !!within_quo)
  )
  lanes <- dplyr::arrange(
    lanes,
    if (has_within) dplyr::desc(!!within_quo),
    if (.desc) dplyr::desc(.data$.swim_by) else .data$.swim_by
  )
  levels <- unique(as.character(dplyr::pull(lanes, !!id_sym)))

  out <- dplyr::mutate(
    ungrouped,
    !!id_sym := factor(as.character(!!id_sym), levels = levels)
  )
  dplyr::group_by(out, !!!groups)
}
