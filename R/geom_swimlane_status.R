#' Mark end-of-lane status with symbols
#'
#' Draws a symbol just past the end of each lane showing the subject's status
#' (e.g. reason off study), with a legend generated automatically from the
#' shape mapping. Subjects still on study (`NA` in `status_var`, or the value
#' of `ongoing`) get a rightward arrow, listed in the same legend.
#'
#' @details
#' The symbol sits a fixed gap past the lane end rather than on it, so the
#' lane end marks the time and the symbol labels it. Each subject gets one
#' symbol. When the data has several rows for a subject (stacked segments or
#' intervals), it goes at the largest `duration_var` among them, so pass the
#' total duration or the interval `end`.
#'
#' @param id_var Column with the subject identifier, mapped to the y-axis.
#' @param duration_var Numeric or date column with the position of the lane
#'   end: the
#'   lane's duration, or its `end` for lanes drawn from intervals.
#' @param status_var Column with the status label. `NA` values are treated as
#'   ongoing.
#' @param ongoing Legend label for ongoing subjects; also recognized as a
#'   value of `status_var`.
#' @param arrow If `TRUE` (default), ongoing subjects get a rightward arrow.
#'   If `FALSE`, the `ongoing` label is treated as a regular status level and
#'   takes its symbol from the shape scale.
#' @param size Symbol size.
#' @param colour Symbol color.
#' @param halo Color of the ring drawn around each symbol, which separates it
#'   from anything behind it. Use `NA` to disable (e.g. on dark backgrounds).
#' @param gap Distance between the lane end and the symbol, in points.
#' @param ... Other arguments passed to the layers, such as `alpha` or
#'   `show.legend`.
#' @inheritParams geom_swimlane
#'
#' @return A list of ggplot2 layers.
#' @export
#'
#' @examples
#' library(ggplot2)
#'
#' patient_disposition |>
#'   order_swimlane(subject, weeks_on_study, cohort) |>
#'   ggplot() +
#'   geom_swimlane(subject, weeks_on_study, cohort) +
#'   geom_swimlane_status(subject, weeks_on_study, reason_off_study) +
#'   scale_x_swimlane(every = 12) +
#'   labs(x = "Weeks on study") +
#'   theme_swimlane()
geom_swimlane_status <- function(id_var, duration_var, status_var,
                                 ongoing = "On study", arrow = TRUE,
                                 size = 2.8, colour = "#191919",
                                 halo = "white", gap = 4, ..., data = NULL) {
  call <- rlang::current_call()
  id_quo <- swim_as_column(rlang::enquo(id_var))
  duration_quo <- swim_as_column(rlang::enquo(duration_var))
  status_quo <- swim_as_column(rlang::enquo(status_var))
  quos <- list(id_quo, duration_quo, status_quo)
  dots <- swim_dots(..., colour = colour)

  recode_status <- function(data) {
    status <- rlang::eval_tidy(status_quo, data)
    filled <- dplyr::coalesce(as.character(status), ongoing)
    data$.swim_status <- swim_legend_factor(
      if (is.factor(status)) factor(filled, levels = union(levels(status), ongoing)) else filled,
      last = if (arrow) ongoing
    )
    data
  }
  keep <- function(is_ongoing) {
    function(data) {
      data[(data$.swim_status == ongoing) == is_ongoing, , drop = FALSE]
    }
  }
  layer_data <- function(...) {
    swim_layer_data(
      quos, "geom_swimlane_status",
      transform = swim_compose(
        swim_discrete_id(id_quo), swim_lane_end(id_quo, duration_quo),
        recode_status, ...
      ),
      data = data
    )
  }
  mapping <- ggplot2::aes(
    y = !!id_quo, x = !!duration_quo, shape = .data$.swim_status
  )
  state <- swim_state()
  if (arrow) {
    state$fixed <- stats::setNames("arrow", ongoing)
  }
  glyphs <- function(data, glyph = NULL) {
    rlang::inject(swim_glyph_layer(
      mapping, data,
      glyph = glyph, nudge = gap, anchor = "left", halo = halo,
      hook = swim_shape_hook(state), constructor = call,
      show.legend = dots$show.legend, size = size, colour = dots$colour,
      !!!dots$params
    ))
  }

  if (!arrow) {
    return(list(glyphs(layer_data())))
  }
  # Both layers map shape to the status, so they share one legend, and ggplot2
  # draws a key only from the layer whose data holds that status. The arrow
  # layer therefore supplies the `ongoing` key even under a shape scale that
  # knows nothing about arrows.
  list(
    glyphs(layer_data(keep(FALSE))),
    glyphs(layer_data(keep(TRUE)), glyph = "arrow")
  )
}
