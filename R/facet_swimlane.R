#' Group lanes under headers
#'
#' Splits a swimlane plot into one panel per group (e.g. cohort or dose
#' level), stacked in a single column. Each panel shows only its own subjects
#' and is as tall as its number of lanes, so lanes keep the same thickness
#' throughout, and the group name heads each panel.
#'
#' @details
#' Only the table that defines the lanes needs the grouping column. A
#' swimlane layer drawn from another table, such as events passed to
#' [geom_swimlane_marker()], follows each subject into that subject's panel.
#' With [ggplot2::facet_wrap()] the same layer would be repeated in every
#' panel. Rows for subjects that appear in no group are dropped with a
#' warning.
#'
#' @param group_var Column to group lanes by.
#' @param ... Other arguments passed to [ggplot2::facet_wrap()], such as
#'   `labeller`.
#'
#' @return A ggplot2 facet specification.
#' @export
#'
#' @examples
#' library(ggplot2)
#'
#' patient_disposition |>
#'   order_swimlane(subject, weeks_on_study, cohort) |>
#'   ggplot() +
#'   geom_swimlane(subject, weeks_on_study, cohort) +
#'   facet_swimlane(cohort) +
#'   scale_x_swimlane(every = 12) +
#'   labs(x = "Weeks on study") +
#'   theme_swimlane()
facet_swimlane <- function(group_var, ...) {
  facet <- ggplot2::facet_wrap(
    ggplot2::vars({{ group_var }}),
    ncol = 1, scales = "free_y", space = "free_y", ...
  )
  ggplot2::ggproto(NULL, facet, setup_data = swim_facet_setup_data)
}

# Give swimlane layers that lack the grouping column the group of each row's
# subject, looked up from the layers that have it.
swim_facet_setup_data <- function(data, params) {
  vars <- names(params$facets)
  has_id <- function(d) ".swim_id" %in% names(d)
  has_vars <- function(d) all(vars %in% names(d))
  sources <- Filter(function(d) has_id(d) && has_vars(d), data)
  if (length(sources) == 0) {
    return(data)
  }
  lookup <- do.call(rbind, lapply(sources, function(d) {
    as.data.frame(d)[c(".swim_id", vars)]
  }))
  lookup <- lookup[!duplicated(lookup$.swim_id), , drop = FALSE]

  lapply(data, function(d) {
    if (!has_id(d) || has_vars(d)) {
      return(d)
    }
    idx <- match(d$.swim_id, lookup$.swim_id)
    if (anyNA(idx)) {
      lost <- unique(d$.swim_id[is.na(idx)])
      cli::cli_warn(
        "Dropped rows for {length(lost)} subject{?s} with no group in
         {.fn facet_swimlane}: {.val {lost}}."
      )
    }
    d[vars] <- lookup[idx, vars, drop = FALSE]
    d[!is.na(idx), , drop = FALSE]
  })
}
