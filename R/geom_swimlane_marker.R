#' Mark on-lane events with symbols
#'
#' Draws a symbol on each lane at the time of an event (e.g. a response
#' assessment). Rows with `NA` in `time_var` or `marker_var` are skipped.
#' Supply `marker_label` to name a single event in the legend, or `marker_var`
#' to map several event types to different symbols.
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
#' one call whatever else is on the plot, name it with `shape`.
#'
#' To color events by type, give `colour` a vector named by the values of
#' `marker_var`, e.g. `colour = c("Response" = "#1757ac", "Death" = "black")`.
#' Each event keeps a single legend entry, drawn in its color, alongside any
#' status symbols. `colour_var` maps a column to color through a color scale
#' instead, which gives a separate color legend unless the shape legend holds
#' exactly the same levels.
#'
#' @param id_var Column with the subject identifier, mapped to the y-axis.
#' @param time_var Numeric or date column with the event time, mapped to the
#'   x-axis.
#'   `NA` means no event for that row.
#' @param marker_var Optional column mapped to shape, for data with several
#'   event types. Cannot be combined with `marker_label`.
#' @param marker_label Optional string naming this event in the legend
#'   (e.g. `"Partial response"`). Cannot be combined with `marker_var`.
#' @param size Symbol size.
#' @param colour Symbol color: one color, or a vector named by the values of
#'   `marker_var` to color each event type. A single color is ignored when
#'   `colour_var` is supplied, and a named vector cannot be combined with it.
#' @param halo Color of the ring drawn around each symbol, separating it from
#'   the lane. Use `NA` to disable (e.g. on dark backgrounds).
#' @param ... Other arguments passed to the layer, such as `alpha` or
#'   `show.legend`.
#' @param colour_var,color_var Optional column mapped to symbol color through
#'   a color scale.
#' @param shape Optional symbol name (see [scale_shape_swimlane()]) drawn for
#'   every marker in this layer, in place of the shape scale's choice.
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
#'   geom_swimlane_marker(
#'     subject, partial_response,
#'     marker_label = "Partial response"
#'   ) +
#'   scale_x_swimlane(every = 12) +
#'   labs(x = "Weeks on study") +
#'   theme_swimlane()
#'
#' # Several event types from a table of their own, colored by type
#' ggplot() +
#'   geom_swimlane(
#'     subject,
#'     start = start, end = end,
#'     data = order_swimlane(trial_treatment, subject, end, .fun = max),
#'     fill = "#c9cdd4"
#'   ) +
#'   geom_swimlane(
#'     subject,
#'     start = treatment_end, end = followup_end,
#'     data = trial_subjects, width = 0.12, fill = "#dcdfe4"
#'   ) +
#'   geom_swimlane_marker(
#'     subject, month,
#'     marker_var = event, data = trial_events,
#'     colour = c("First response" = "#1757ac", "Progression" = "#d9541a")
#'   ) +
#'   scale_x_swimlane(every = 3) +
#'   labs(x = "Months since first dose") +
#'   theme_swimlane()
geom_swimlane_marker <- function(id_var, time_var, marker_var = NULL,
                                 marker_label = NULL, size = 2.8,
                                 colour = "#191919", halo = "white", ...,
                                 colour_var = NULL, color_var = NULL,
                                 shape = NULL, data = NULL) {
  call <- rlang::current_call()
  id_quo <- swim_as_column(rlang::enquo(id_var))
  time_quo <- swim_as_column(rlang::enquo(time_var))
  marker_quo <- swim_as_column(rlang::enquo(marker_var))
  colour_quo <- swim_as_column(rlang::enquo(colour_var))
  if (rlang::quo_is_null(colour_quo)) {
    colour_quo <- swim_as_column(rlang::enquo(color_var))
  }
  has_marker_var <- !rlang::quo_is_null(marker_quo)
  has_colour_var <- !rlang::quo_is_null(colour_quo)
  has_legend <- has_marker_var || !is.null(marker_label)
  dots <- swim_dots(..., colour = colour)
  colour <- dots$colour
  colour_by_level <- !is.null(names(colour))

  if (has_marker_var && !is.null(marker_label)) {
    cli::cli_abort(
      "Supply only one of {.arg marker_var} or {.arg marker_label}."
    )
  }
  if (colour_by_level && (!has_marker_var || has_colour_var)) {
    cli::cli_abort(
      "A named {.arg colour} colors the values of {.arg marker_var}, so it
       needs {.arg marker_var} and cannot be combined with
       {.arg colour_var}."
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
  prepare <- swim_compose(
    swim_discrete_id(id_quo), swim_drop_na(time_quo),
    if (has_marker_var) swim_drop_na(marker_quo) else identity,
    swim_distinct(quos), label_marker
  )

  aesthetics <- c(
    list(y = id_quo, x = time_quo),
    if (has_legend) list(shape = rlang::quo(.data$.swim_marker)),
    if (has_colour_var) list(colour = colour_quo)
  )
  markers <- function(colour, subset = identity) {
    rlang::inject(swim_glyph_layer(
      ggplot2::aes(!!!aesthetics),
      swim_layer_data(
        quos, "geom_swimlane_marker",
        transform = swim_compose(prepare, subset), data = data
      ),
      glyph = shape, halo = halo,
      hook = if (has_legend) swim_shape_hook(state),
      constructor = call, show.legend = dots$show.legend, size = size,
      !!!c(if (!has_colour_var) list(colour = colour), dots$params)
    ))
  }

  if (!colour_by_level) {
    return(list(markers(colour)))
  }
  # One layer per colored level. Each draws its own legend key in its own
  # color, so the events stay in the shape legend with no color scale.
  only <- function(levels, negate = FALSE) {
    function(data) {
      data[(as.character(data$.swim_marker) %in% levels) != negate, , drop = FALSE]
    }
  }
  c(
    lapply(names(colour), function(level) {
      markers(colour[[level]], only(level))
    }),
    list(markers("#191919", only(names(colour), negate = TRUE)))
  )
}
