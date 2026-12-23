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
#' @param ... Other arguments passed to the layer, such as `alpha`.
#' @param start,end Columns with the start and end of each segment, as an
#'   alternative to `duration_var`.
#' @param data Data for this layer. The default, `NULL`, uses the data
#'   supplied to [ggplot2::ggplot()]; pass a data frame to draw lanes from a
#'   table of their own.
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
#' ggplot(trial_treatment) +
#'   geom_swimlane(subject, start = start, end = end) +
#'   scale_x_swimlane(every = 3) +
#'   labs(x = "Months since first dose") +
#'   theme_swimlane()
geom_swimlane <- function(id_var, duration_var = NULL, fill_var = NULL, ...,
                          start = NULL, end = NULL, data = NULL,
                          fill = NULL, width = 0.58, radius = 5) {
  id_quo <- rlang::enquo(id_var)
  duration_quo <- rlang::enquo(duration_var)
  fill_quo <- rlang::enquo(fill_var)
  start_quo <- rlang::enquo(start)
  end_quo <- rlang::enquo(end)
  has_duration <- !rlang::quo_is_null(duration_quo)
  has_start <- !rlang::quo_is_null(start_quo)
  has_end <- !rlang::quo_is_null(end_quo)
  has_fill <- !rlang::quo_is_null(fill_quo)

  if (has_duration == (has_start || has_end) || has_start != has_end) {
    cli::cli_abort(
      "Supply either {.arg duration_var}, or both {.arg start} and {.arg end}."
    )
  }

  quos <- c(
    list(y = id_quo),
    if (has_duration) {
      list(x = duration_quo)
    } else {
      list(xmin = start_quo, xmax = end_quo)
    },
    if (has_fill) list(fill = fill_quo)
  )
  mapping <- ggplot2::aes(!!!quos)

  state <- swim_state()
  note_order <- function(data) {
    id <- rlang::eval_tidy(id_quo, data)
    state$lanes <- if (is.factor(id)) levels(droplevels(id))
    if (has_fill) {
      state$fill_discrete <- swim_is_discrete(rlang::eval_tidy(fill_quo, data))
    }
    data
  }

  c(
    list(
      swim_layer(
        geom = GeomSwimlane, stat = StatSwimlane, position = "identity",
        mapping = mapping,
        data = swim_layer_data(
          quos, "geom_swimlane",
          transform = swim_compose(note_order, swim_discrete_id(id_quo)),
          data = data
        ),
        inherit.aes = FALSE, hook = swim_lane_hook(state),
        constructor = rlang::current_call(),
        params = c(
          list(width = width, radius = radius),
          # `fill` is its own argument because R would otherwise partially
          # match a constant `fill = ` to `fill_var`
          if (!is.null(fill)) list(fill = fill),
          list(...)
        )
      )
    ),
    if (has_fill) list(ggplot2::labs(fill = NULL))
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
    if (!is.null(data$xmin) && !is.null(data$xmax)) {
      data$interval <- TRUE
      return(data)
    }
    data <- data[order(data$y, data$group), , drop = FALSE]
    data$xmax <- stats::ave(data$x, data$y, FUN = cumsum)
    data$xmin <- data$xmax - data$x
    data$x <- NULL
    data$interval <- FALSE
    data
  }
)

swim_lane_grob <- function(data, radius) {
  grid::gTree(data = data, radius = radius, cl = "swimlane_lanes")
}

#' @export
makeContent.swimlane_lanes <- function(x) {
  # an interval of no length (e.g. follow-up for a subject still on
  # treatment) draws nothing; a duration of zero is left as a hairline below
  d <- x$data[x$data$xmax != x$data$xmin | !x$data$interval, , drop = FALSE]
  if (nrow(d) == 0) {
    return(grid::setChildren(x, grid::gList()))
  }
  to_pt <- function(v, convert) convert(grid::unit(v, "npc"), "pt", valueOnly = TRUE)
  x0 <- to_pt(d$xmin, grid::convertX)
  x1 <- to_pt(d$xmax, grid::convertX)
  y0 <- to_pt(d$ymin, grid::convertY)
  y1 <- to_pt(d$ymax, grid::convertY)

  # cap the thickness so a plot with few subjects keeps slim lanes
  band <- abs(to_pt(d$band, grid::convertHeight))
  thick <- (y1 - y0) * pmin(1, swim_max_band / band)
  centre <- (y0 + y1) / 2
  y0 <- centre - thick / 2
  y1 <- centre + thick / 2

  # touching segments share a hairline gap in the background color
  x0 <- x0 + ifelse(d$join_left, swim_segment_gap / 2, 0)
  x1 <- x1 - ifelse(d$join_right, swim_segment_gap / 2, 0)
  # keep a zero-length lane visible as a hairline
  x1 <- pmax(x1, x0 + 0.75)
  w <- x1 - x0
  rl <- ifelse(d$round_left, pmin(thick / 2, x$radius, w / 2), 0)
  rr <- ifelse(d$round_right, pmin(thick / 2, x$radius, w - rl), 0)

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
      fill = ggplot2::alpha(data$fill %||% swim_colors[1], data$alpha %||% 1),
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
    if (nrow(data) == 0) {
      return(ggplot2::zeroGrob())
    }
    d <- coord$transform(data, panel_params)
    next_lane <- data[1, , drop = FALSE]
    next_lane$y <- next_lane$y + 1
    d$band <- abs(coord$transform(next_lane, panel_params)$y - d$y[1])
    d$alpha[is.na(d$alpha)] <- 1
    d <- d[order(d$y, d$xmin), , drop = FALSE]

    n <- nrow(d)
    same_lane <- c(FALSE, d$y[-1] == d$y[-n])
    touches <- same_lane & c(FALSE, abs(d$xmin[-1] - d$xmax[-n]) < 1e-8)
    d$join_left <- touches
    d$join_right <- c(touches[-1], FALSE)
    # the first segment of a lane starts square: it is the lane's origin
    d$round_left <- same_lane & !touches
    d$round_right <- !d$join_right
    swim_lane_grob(d, radius = radius)
  },
  draw_key = draw_key_swim_lane
)

# points: the row height above which lanes stop getting thicker
swim_max_band <- 20
swim_segment_gap <- 1.5
