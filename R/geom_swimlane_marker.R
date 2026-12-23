#' Mark on-lane events with symbols
#'
#' Draws a symbol on each lane at the time of an event (e.g. a response
#' assessment). Rows with `NA` in `time_var` are skipped. Supply
#' `marker_label` to name a single event in the legend, or `marker_var` to map
#' several event types to different symbols.
#'
#' @details
#' Events often live in a table of their own, one row per event. Pass it as
#' `data` and the lanes can stay one row per subject:
#'
#' ```r
#' geom_swimlane_marker(subject, month, marker_var = event, data = trial_events)
#' ```
#'
#' Symbols come from the shape scale, in legend order. To fix a symbol for
#' one call whatever else is on the plot, name it with `shape`. To color
#' events, supply `colour_var`: when it is the same column as `marker_var` the
#' two legends merge, and [ggplot2::scale_colour_manual()] sets the colors.
#'
#' @param id_var Column with the subject identifier, mapped to the y-axis.
#' @param time_var Numeric column with the event time, mapped to the x-axis.
#'   `NA` means no event for that row.
#' @param marker_var Optional column mapped to shape, for data with several
#'   event types. Cannot be combined with `marker_label`.
#' @param marker_label Optional string naming this event in the legend
#'   (e.g. `"Partial response"`). Cannot be combined with `marker_var`.
#' @param size Symbol size.
#' @param colour Symbol color. Ignored when `colour_var` is supplied.
#' @param halo Color of the ring drawn around each symbol, separating it from
#'   the lane. Use `NA` to disable (e.g. on dark backgrounds).
#' @param ... Other arguments passed to the layer, such as `alpha`.
#' @param colour_var Optional column mapped to symbol color.
#' @param shape Optional symbol name (see [scale_shape_swimlane()]) drawn for
#'   every marker in this layer, in place of the shape scale's choice.
#' @inheritParams geom_swimlane
#'
#' @return A list containing a ggplot2 layer.
#' @export
#'
#' @examples
#' library(ggplot2)
#'
#' patient_disposition |>
#'   order_swimlane(subject, weeks_on_study, cohort) |>
#'   ggplot() +
#'   geom_swimlane(subject, weeks_on_study, cohort) +
#'   geom_swimlane_marker(
#'     subject, partial_response,
#'     marker_label = "Partial response"
#'   ) +
#'   scale_x_swimlane(every = 12) +
#'   labs(x = "Weeks on study") +
#'   theme_swimlane()
geom_swimlane_marker <- function(id_var, time_var, marker_var = NULL,
                                 marker_label = NULL, size = 2.8,
                                 colour = "#191919", halo = "white", ...,
                                 colour_var = NULL, shape = NULL,
                                 data = NULL) {
  id_quo <- rlang::enquo(id_var)
  time_quo <- rlang::enquo(time_var)
  marker_quo <- rlang::enquo(marker_var)
  colour_quo <- rlang::enquo(colour_var)
  has_marker_var <- !rlang::quo_is_null(marker_quo)
  has_colour_var <- !rlang::quo_is_null(colour_quo)
  has_legend <- has_marker_var || !is.null(marker_label)

  if (has_marker_var && !is.null(marker_label)) {
    cli::cli_abort(
      "Supply only one of {.arg marker_var} or {.arg marker_label}."
    )
  }
  if (!is.null(shape)) {
    shape <- swim_as_glyph(shape)
  }

  quos <- c(
    list(id_quo, time_quo),
    if (has_marker_var) list(marker_quo),
    if (has_colour_var) list(colour_quo)
  )
  state <- swim_state()
  label_marker <- function(data) {
    if (has_marker_var) {
      data$.swim_marker <- swim_legend_factor(rlang::eval_tidy(marker_quo, data))
    } else if (!is.null(marker_label)) {
      data$.swim_marker <- factor(rep(marker_label, nrow(data)))
    }
    if (has_legend && !is.null(shape)) {
      state$fixed <- swim_fixed_levels(data$.swim_marker, shape)
    }
    if (has_colour_var) {
      state$colour_discrete <- swim_is_discrete(
        rlang::eval_tidy(colour_quo, data)
      )
    }
    data
  }

  aesthetics <- c(
    list(y = id_quo, x = time_quo),
    if (has_legend) list(shape = rlang::quo(.data$.swim_marker)),
    if (has_colour_var) list(colour = colour_quo)
  )
  args <- c(
    list(
      ggplot2::aes(!!!aesthetics),
      swim_layer_data(
        quos, "geom_swimlane_marker",
        transform = swim_compose(
          swim_discrete_id(id_quo), swim_drop_na(time_quo),
          swim_distinct(quos), label_marker
        ),
        data = data
      ),
      glyph = shape, halo = halo, size = size,
      hook = if (has_legend) swim_shape_hook(state),
      constructor = rlang::current_call()
    ),
    if (!has_colour_var) list(colour = colour),
    list(...)
  )

  c(
    # quote = TRUE: `constructor` is a call, which do.call() would evaluate
    list(do.call(swim_glyph_layer, args, quote = TRUE)),
    if (has_legend) list(ggplot2::labs(shape = NULL)),
    if (has_colour_var) list(ggplot2::labs(colour = NULL))
  )
}
