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
#' panel. If a subject appears in more than one group, that layer's rows for
#' the subject are drawn in each of the subject's panels. Rows for subjects
#' that appear in no group are dropped with a warning.
#'
#' @param group_var Column to group lanes by. It has to be a column name; to
#'   group on a computed value, add it to the data first.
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
  group_quo <- swim_as_column(rlang::enquo(group_var))
  if (length(quo_col_name(group_quo)) == 0) {
    cli::cli_abort(
      c(
        "{.arg group_var} must be a column name.",
        i = "To group on a computed value, add it to the data as a column."
      )
    )
  }
  facet <- ggplot2::facet_wrap(
    ggplot2::vars(!!group_quo),
    ncol = 1, scales = "free_y", space = "free_y", ...
  )
  ggplot2::ggproto(NULL, facet, setup_data = swim_facet_setup_data)
}

# Give swimlane layers that lack the grouping column the group (or groups) of
# each row's subject, looked up from the layers that have it.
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
  lookup <- unique(lookup)

  lapply(data, function(d) {
    if (!has_id(d) || has_vars(d)) {
      return(d)
    }
    # a subject in several groups matches several lookup rows
    matches <- lapply(d$.swim_id, function(id) which(lookup$.swim_id == id))
    lost <- unique(d$.swim_id[lengths(matches) == 0])
    if (length(lost) > 0) {
      cli::cli_warn(
        "Dropped rows for {length(lost)} subject{?s} with no group in
         {.fn facet_swimlane}: {.val {lost}}."
      )
    }
    out <- d[rep(seq_len(nrow(d)), lengths(matches)), , drop = FALSE]
    out[vars] <- lookup[unlist(matches), vars, drop = FALSE]
    out
  })
}
