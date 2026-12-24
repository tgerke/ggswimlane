#' Swimlane lanes
#'
#' The core layer of a swimlane plot: one horizontal lane per subject, with
#' subjects on the y-axis and time on the x-axis. Lanes are drawn thin, square
#' at their origin and rounded at the data end.
#'
#' @details
#' There are two ways to say where a lane runs:
#'
#' * Pass `duration_var` to give a duration, and each lane starts at zero.
#'   With several rows per subject the segments stack in the factor-level
#'   order of `fill_var` (e.g. treatment phases), separated by a hairline gap.
#' * Pass `start` and `end` to give an interval, and each row is drawn where
#'   it falls. Several rows per subject can then leave gaps between them
#'   (e.g. dose interruptions) or begin after time zero (e.g. follow-up after
#'   treatment ends). A row whose `start` equals its `end` draws nothing.
#'   Dates work as well as numbers, and give a date axis.
#'
#' Fill colors come from [theme_swimlane()], which carries the package palette
#' as the plot's default, so adding your own fill scale replaces it without a
#' message. Lane thickness follows the row height up to a ceiling, which keeps
#' lanes slim when a plot has only a few subjects.
#'
#' Lanes ordered with [order_swimlane()] keep that order even when another
#' layer, drawn from a table with unordered IDs, is added first.
#'
#' @param id_var Column with the subject identifier, mapped to the y-axis.
#'   Use [order_swimlane()] first to control lane order. A numeric column is
#'   treated as discrete.
#' @param duration_var Numeric column with the lane length, mapped to the
#'   x-axis. Omit when supplying `start` and `end`.
#' @param fill_var Optional column mapped to lane fill. With one row per
#'   subject this colors whole lanes (e.g. by cohort); with multiple rows per
#'   subject it colors each segment.
#' @param ... Other arguments passed to the layer, such as `alpha` or
#'   `show.legend`.
#' @param start,end Columns with the start and end of each segment, as an
#'   alternative to `duration_var`.
#' @param data Data for this layer. The default, `NULL`, uses the data
#'   supplied to [ggplot2::ggplot()]; pass a data frame to draw the layer
#'   from a table of its own.
#' @param fill A single color for every lane, as an alternative to mapping
#'   `fill_var`.
#' @param width Lane thickness as a fraction of the row height. Use a small
#'   value (e.g. `0.12`) to draw a thin line, such as follow-up after
#'   treatment.
#' @param radius Corner radius of the rounded lane ends, in points. Use `0`
#'   for square ends.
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
#'   scale_x_swimlane(every = 12) +
#'   labs(x = "Weeks on study") +
#'   theme_swimlane()
#'
#' # Intervals: treatment periods with gaps for dose interruptions
#' trial_treatment |>
#'   order_swimlane(subject, end, .fun = max) |>
#'   ggplot() +
#'   geom_swimlane(subject, start = start, end = end) +
#'   scale_x_swimlane(every = 3) +
#'   labs(x = "Months since first dose") +
#'   theme_swimlane()
geom_swimlane <- function(id_var, duration_var = NULL, fill_var = NULL, ...,
                          start = NULL, end = NULL, data = NULL,
                          fill = NULL, width = 0.58, radius = 5) {
  id_quo <- swim_as_column(rlang::enquo(id_var))
  duration_quo <- swim_as_column(rlang::enquo(duration_var))
  fill_quo <- swim_as_column(rlang::enquo(fill_var))
  start_quo <- swim_as_column(rlang::enquo(start))
  end_quo <- swim_as_column(rlang::enquo(end))
  has_duration <- !rlang::quo_is_null(duration_quo)
  has_start <- !rlang::quo_is_null(start_quo)
  has_end <- !rlang::quo_is_null(end_quo)
  has_fill <- !rlang::quo_is_null(fill_quo)
  dots <- swim_dots(...)

  if (has_duration == (has_start || has_end) || has_start != has_end) {
    cli::cli_abort(
      "Supply either {.arg duration_var}, or both {.arg start} and {.arg end}."
    )
  }

  aesthetics <- c(
    list(y = id_quo),
    if (has_duration) {
      list(x = duration_quo)
    } else {
      # `x` as well as the interval: ggplot2 decides between a number and a
      # date axis from `x` alone
      list(x = start_quo, xmin = start_quo, xmax = end_quo)
    },
    if (has_fill) list(fill = fill_quo)
  )
  quos <- c(
    list(id_quo),
    if (has_duration) list(duration_quo) else list(start_quo, end_quo),
    if (has_fill) list(fill_quo)
  )

  state <- swim_state()
  note_order <- function(data) {
    id <- rlang::eval_tidy(id_quo, data)
    state$lanes <- if (is.factor(id)) levels(droplevels(id))
    if (has_fill) {
      state$fill_discrete <- swim_is_discrete(rlang::eval_tidy(fill_quo, data))
    }
    data
  }

  list(
    swim_layer(
      geom = GeomSwimlane, stat = StatSwimlane, position = "identity",
      mapping = ggplot2::aes(!!!aesthetics),
      data = swim_layer_data(
        quos, "geom_swimlane",
        transform = swim_compose(note_order, swim_discrete_id(id_quo)),
        data = data
      ),
      inherit.aes = FALSE, show.legend = dots$show.legend,
      hook = swim_lane_hook(state), constructor = rlang::current_call(),
      params = c(
        list(width = width, radius = radius),
        # `fill` is its own argument because R would otherwise partially
        # match a constant `fill = ` to `fill_var`
        if (!is.null(fill)) list(fill = fill),
        dots$params
      )
    )
  )
}

# Turns durations into intervals: rows for one subject stack end to end in
# group order, which is the factor-level order of the fill variable.
StatSwimlane <- ggplot2::ggproto(
  "StatSwimlane", ggplot2::Stat,
  required_aes = "y",
  optional_aes = c("x", "xmin", "xmax"),
  non_missing_aes = c("x", "xmin", "xmax"),
  dropped_aes = "x",
  compute_panel = function(data, scales) {
    is_interval <- !is.null(data$xmin) && !is.null(data$xmax)
    if (nrow(data) > 0 && !is_interval) {
      data <- data[order(data$y, data$group), , drop = FALSE]
      data$xmax <- stats::ave(data$x, data$y, FUN = cumsum)
      data$xmin <- data$xmax - data$x
    }
    data$x <- NULL
    data$interval <- rep(is_interval, nrow(data))
    data
  }
)

swim_lane_grob <- function(data, radius) {
  grid::gTree(data = data, radius = radius, cl = "swimlane_lanes")
}

#' @export
makeContent.swimlane_lanes <- function(x) {
  d <- x$data
  to_pt <- function(v, convert) convert(grid::unit(v, "npc"), "pt", valueOnly = TRUE)
  from <- to_pt(d$xmin, grid::convertX)
  to <- to_pt(d$xmax, grid::convertX)
  y0 <- to_pt(d$ymin, grid::convertY)
  y1 <- to_pt(d$ymax, grid::convertY)

  # cap the thickness so a plot with few subjects keeps slim lanes
  band <- abs(to_pt(d$band, grid::convertHeight))
  thick <- (y1 - y0) * pmin(1, swim_max_band / band)
  centre <- (y0 + y1) / 2
  y0 <- centre - thick / 2
  y1 <- centre + thick / 2

  # with a reversed axis the lane's start is its right-hand end
  reversed <- to < from
  x0 <- pmin(from, to)
  x1 <- pmax(from, to)
  join_left <- ifelse(reversed, d$join_end, d$join_start)
  join_right <- ifelse(reversed, d$join_start, d$join_end)
  round_left <- ifelse(reversed, d$round_end, d$round_start)
  round_right <- ifelse(reversed, d$round_start, d$round_end)

  # touching segments share a hairline gap in the background color
  x0 <- x0 + ifelse(join_left, swim_segment_gap / 2, 0)
  x1 <- x1 - ifelse(join_right, swim_segment_gap / 2, 0)
  # keep a lane of zero duration visible as a hairline
  hairline <- 0.75
  x1 <- ifelse(reversed, x1, pmax(x1, x0 + hairline))
  x0 <- ifelse(reversed, pmin(x0, x1 - hairline), x0)
  w <- x1 - x0
  rl <- ifelse(round_left, pmin(thick / 2, x$radius, w / 2), 0)
  rr <- ifelse(round_right, pmin(thick / 2, x$radius, w - rl), 0)

  arc <- function(cx, cy, r, from, to) {
    a <- seq(from, to, length.out = 9)
    cbind(cx + r * cos(a), cy + r * sin(a))
  }
  corner <- function(r, x, y, cx, cy, from, to) {
    if (r > 0) arc(cx, cy, r, from, to) else c(x, y)
  }
  polys <- lapply(seq_len(nrow(d)), function(i) {
    rbind(
      corner(rl[i], x0[i], y0[i], x0[i] + rl[i], y0[i] + rl[i], pi, 1.5 * pi),
      corner(rr[i], x1[i], y0[i], x1[i] - rr[i], y0[i] + rr[i], 1.5 * pi, 2 * pi),
      corner(rr[i], x1[i], y1[i], x1[i] - rr[i], y1[i] - rr[i], 0, 0.5 * pi),
      corner(rl[i], x0[i], y1[i], x0[i] + rl[i], y1[i] - rl[i], 0.5 * pi, pi)
    )
  })
  grid::setChildren(x, grid::gList(grid::polygonGrob(
    x = grid::unit(unlist(lapply(polys, function(p) p[, 1])), "pt"),
    y = grid::unit(unlist(lapply(polys, function(p) p[, 2])), "pt"),
    id.lengths = vapply(polys, nrow, integer(1)),
    gp = grid::gpar(fill = ggplot2::alpha(d$fill, d$alpha), col = NA)
  )))
}

draw_key_swim_lane <- function(data, params, size) {
  thick <- min(max(6.5 * (params$width %||% 0.58) / 0.58, 1.2), 9)
  grid::roundrectGrob(
    0.5, 0.5,
    width = grid::unit(1, "npc") - grid::unit(2, "pt"),
    height = grid::unit(thick, "pt"),
    r = grid::unit(min(thick / 2, 3), "pt"),
    gp = grid::gpar(
      fill = ggplot2::alpha(data$fill %||% swim_colors[1], data$alpha),
      col = NA
    )
  )
}

GeomSwimlane <- ggplot2::ggproto(
  "GeomSwimlane", ggplot2::Geom,
  required_aes = c("y", "xmin", "xmax"),
  default_aes = ggplot2::aes(fill = "#257de0", alpha = NA),
  extra_params = c("na.rm", "width"),
  setup_data = function(data, params) {
    width <- params$width %||% 0.58
    data$ymin <- data$y - width / 2
    data$ymax <- data$y + width / 2
    data
  },
  draw_panel = function(data, panel_params, coord, radius = 5) {
    swim_check_coord(coord)
    data <- data[order(data$y, data$xmin), , drop = FALSE]
    # A row of no length draws nothing when it is an interval (follow-up for
    # a subject still on treatment) or one part of a stack. Dropping it here
    # keeps it from squaring off the end of the segment beside it. A subject
    # whose whole duration is zero keeps a hairline.
    rows_in_lane <- stats::ave(data$y, data$y, FUN = length)
    is_empty <- data$xmax == data$xmin
    data <- data[!(is_empty & (data$interval | rows_in_lane > 1)), , drop = FALSE]
    n <- nrow(data)
    if (n == 0) {
      return(ggplot2::zeroGrob())
    }

    same_lane <- c(FALSE, data$y[-1] == data$y[-n])
    span <- max(diff(range(c(data$xmin, data$xmax))), 1)
    touches <- same_lane &
      c(FALSE, abs(data$xmin[-1] - data$xmax[-n]) <= 1e-9 * span)
    data$join_start <- touches
    data$join_end <- c(touches[-1], FALSE)
    # the first segment of a lane starts square: it is the lane's origin
    data$round_start <- same_lane & !touches
    data$round_end <- !data$join_end

    d <- coord$transform(data, panel_params)
    next_lane <- data[1, , drop = FALSE]
    next_lane$y <- next_lane$y + 1
    d$band <- abs(coord$transform(next_lane, panel_params)$y - d$y[1])
    swim_lane_grob(d, radius = radius)
  },
  draw_key = draw_key_swim_lane
)

# points: the row height above which lanes stop getting thicker
swim_max_band <- 20
swim_segment_gap <- 1.5
