#' Flag baseline characteristics beside each lane
#'
#' Draws a small symbol in the gutter between the subject labels and the
#' lanes, typically flagging a baseline characteristic such as prior therapy.
#' The legend entry is generated automatically. Subjects with `NA` in
#' `rug_var` are skipped, so recode indicator columns to a legend label or
#' `NA`, e.g. `dplyr::if_else(prior_drug == "Yes", "Prior therapy", NA)`.
#'
#' @details
#' [theme_swimlane()] leaves room for one column of flags. For a second flag,
#' add another `geom_swimlane_rug()` with `offset = 2` and a different
#' `colour`, and widen the gutter with `theme_swimlane(gutter = 26)`.
#'
#' Under another theme the flags will run into the subject labels unless you
#' make that room yourself, e.g. with
#' `theme(axis.text.y.left = element_text(margin = margin(r = 16)))`.
#'
#' @param id_var Column with the subject identifier, mapped to the y-axis.
#' @param rug_var Column with the legend label for flagged subjects and `NA`
#'   otherwise.
#' @param size Symbol size.
#' @param colour Symbol color.
#' @param ... Other arguments passed to the layer, such as `alpha` or
#'   `show.legend`.
#' @param shape Symbol name (see [scale_shape_swimlane()]) drawn for every
#'   flag. Use `NULL` to take symbols from the shape scale instead, which
#'   distinguishes the values of a `rug_var` with several levels.
#' @param offset Which gutter column to draw in, counting outward from the
#'   lanes.
#' @inheritParams geom_swimlane
#'
#' @return A list containing a ggplot2 layer.
#' @export
#'
#' @examples
#' library(ggplot2)
#'
#' patient_disposition |>
#'   dplyr::mutate(
#'     prior_drug = dplyr::if_else(prior_drug == "Yes", "Prior therapy", NA)
#'   ) |>
#'   order_swimlane(subject, weeks_on_study, cohort) |>
#'   ggplot() +
#'   geom_swimlane(subject, weeks_on_study, cohort) +
#'   geom_swimlane_rug(subject, prior_drug) +
#'   scale_x_swimlane(every = 12) +
#'   labs(x = "Weeks on study") +
#'   theme_swimlane()
geom_swimlane_rug <- function(id_var, rug_var, size = 2.6, colour = "#8a8a8a",
                              ..., shape = "dot", offset = 1, data = NULL) {
  id_quo <- swim_as_column(rlang::enquo(id_var))
  rug_quo <- swim_as_column(rlang::enquo(rug_var))
  quos <- list(id_quo, rug_quo)
  dots <- swim_dots(..., colour = colour)
  if (!is.null(shape)) {
    shape <- swim_as_glyph(shape)
  }

  state <- swim_state()
  label_rug <- function(data) {
    data$.swim_rug <- swim_legend_factor(rlang::eval_tidy(rug_quo, data))
    if (!is.null(shape)) {
      state$fixed <- swim_fixed_levels(data$.swim_rug, shape)
    }
    data
  }

  list(
    rlang::inject(swim_glyph_layer(
      ggplot2::aes(y = !!id_quo, shape = .data$.swim_rug),
      swim_layer_data(
        quos, "geom_swimlane_rug",
        transform = swim_compose(
          swim_discrete_id(id_quo), swim_drop_na(rug_quo),
          swim_distinct(quos), label_rug
        ),
        data = data
      ),
      geom = GeomSwimlaneRug, glyph = shape,
      nudge = -(8 + 10 * (offset - 1)), halo = NA,
      hook = swim_shape_hook(state), constructor = rlang::current_call(),
      show.legend = dots$show.legend, size = size, colour = dots$colour,
      !!!dots$params
    ))
  )
}
