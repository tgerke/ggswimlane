swim_ink <- "#191919"

# Each palette is ordered so that neighbouring slots stay distinguishable under
# simulated protanopia and deuteranopia, which is why the order matters and
# colors are assigned in sequence rather than picked at will.
swim_palettes <- list(
  swimlane = c(
    "#257de0", "#f47230", "#00b894", "#f2a600",
    "#ee7fac", "#008a17", "#6a4ce2", "#ec4647"
  ),
  # Okabe-Ito, reordered so the first two groups read as blue and orange
  okabe_ito = c(
    "#0072B2", "#E69F00", "#009E73", "#CC79A7",
    "#D55E00", "#56B4E9", "#F0E442", "#999999"
  )
)
swim_colors <- swim_palettes$swimlane

# Solid symbols first, then open outlines. The line symbols ("plus", "cross",
# "bar") and "star" are left out of the automatic order: they suit specific
# events such as death or progression, and are chosen by name.
swim_shapes <- c(
  "circle", "square", "triangle", "diamond", "triangle_down",
  "circle_open", "square_open", "triangle_open", "diamond_open",
  "triangle_down_open"
)

swim_pal <- function(colors = swim_colors) {
  force(colors)
  function(n) {
    if (n > length(colors)) {
      cli::cli_warn(
        "The swimlane palette has {length(colors)} colors but {n} are
         needed; colors will be recycled."
      )
      return(rep_len(colors, n))
    }
    colors[seq_len(n)]
  }
}

swim_shape_pal <- function() {
  function(n) {
    if (n > length(swim_shapes)) {
      cli::cli_warn(
        "The swimlane shape palette has {length(swim_shapes)} symbols but {n}
         are needed; symbols will be recycled."
      )
      return(rep_len(swim_shapes, n))
    }
    swim_shapes[seq_len(n)]
  }
}

swim_palette_colors <- function(palette, call = rlang::caller_env()) {
  palette <- rlang::arg_match0(
    palette, names(swim_palettes),
    arg_nm = "palette", error_call = call
  )
  swim_palettes[[palette]]
}

#' Discrete scales for swimlane plots
#'
#' Color, fill and shape scales for swimlane plots. [theme_swimlane()] already
#' applies these palettes as the plot's defaults, so call the scales directly
#' only to change an option, to style a plot that uses another theme, or to
#' pin symbols to statuses.
#'
#' @details
#' Two color palettes are available, each with 8 colors ordered so that
#' neighbors stay distinguishable to readers with color vision deficiency:
#' `"swimlane"`, the default, and `"okabe_ito"`, a reordering of the
#' [Okabe-Ito palette](https://jfly.uni-koeln.de/color/) for work that needs
#' to cite a published standard.
#'
#' Symbols are drawn as equal-area polygons, so they carry the same visual
#' weight and render identically on every graphics device. The available names
#' are `"circle"`, `"square"`, `"triangle"`, `"diamond"`, `"triangle_down"`
#' and their outlined forms with the suffix `"_open"`, plus `"cross"`,
#' `"plus"`, `"star"`, `"bar"`, `"dot"` and `"arrow"`. Plotting-character
#' numbers (e.g. `21`) are accepted and translated to the nearest symbol.
#'
#' By default symbols are assigned in legend order, so two plots with
#' different statuses give the same status different symbols. Pass a named
#' `values` vector to `scale_shape_swimlane()` to pin each status to a symbol
#' across plots. Prefer it to [ggplot2::scale_shape_manual()] for swimlane
#' layers: a manual scale leaves every level it does not list out of the
#' legend, including the arrow for ongoing subjects.
#'
#' @param ... Arguments passed to [ggplot2::discrete_scale()].
#' @param palette Name of the color palette, `"swimlane"` or `"okabe_ito"`.
#' @param values Optional vector of symbols for `scale_shape_swimlane()`,
#'   named by level to pin statuses to symbols. Defaults to the built-in
#'   order.
#'
#' @return A ggplot2 scale object.
#' @export
#'
#' @examples
#' library(ggplot2)
#'
#' p <- patient_disposition |>
#'   order_swimlane(subject, weeks_on_study, cohort) |>
#'   ggplot() +
#'   geom_swimlane(subject, weeks_on_study, cohort) +
#'   geom_swimlane_status(subject, weeks_on_study, reason_off_study) +
#'   scale_x_swimlane(every = 12) +
#'   labs(x = "Weeks on study") +
#'   theme_swimlane()
#'
#' p + scale_fill_swimlane(palette = "okabe_ito")
#'
#' p + scale_shape_swimlane(
#'   values = c("Completed" = "star", "Adverse event" = "cross")
#' )
scale_fill_swimlane <- function(..., palette = "swimlane") {
  ggplot2::discrete_scale(
    "fill", palette = swim_pal(swim_palette_colors(palette)), ...
  )
}

#' @rdname scale_fill_swimlane
#' @export
scale_colour_swimlane <- function(..., palette = "swimlane") {
  ggplot2::discrete_scale(
    "colour", palette = swim_pal(swim_palette_colors(palette)), ...
  )
}

#' @rdname scale_fill_swimlane
#' @export
scale_color_swimlane <- scale_colour_swimlane

#' @rdname scale_fill_swimlane
#' @export
scale_shape_swimlane <- function(..., values = NULL) {
  scale <- ggplot2::discrete_scale(
    "shape", palette = swim_shape_pal(), ..., super = ScaleShapeSwimlane
  )
  if (is.null(values)) {
    return(scale)
  }
  values <- swim_as_glyph(values, arg = "values")
  if (is.null(names(values))) {
    scale$order <- values
    scale$strict <- TRUE
  } else {
    scale$pinned <- values
  }
  scale
}

# A discrete scale that assigns symbols by level rather than by position:
# levels pinned through `values`, and levels a layer draws with a symbol of
# its own (`fixed`, see swim_shape_hook()), keep theirs, and every other level
# takes the next symbol not already in use.
ScaleShapeSwimlane <- ggplot2::ggproto(
  "ScaleShapeSwimlane", ggplot2::ScaleDiscrete,
  pinned = NULL,
  fixed = NULL,
  order = NULL,
  strict = FALSE,
  map = function(self, x, limits = self$get_limits()) {
    limits <- limits[!is.na(limits)]
    set <- c(self$pinned, self$fixed) %||% character()
    set <- set[!duplicated(names(set))]
    symbols <- unname(set[limits])
    free <- is.na(symbols)
    spare <- setdiff(self$order %||% swim_shapes, set)
    if (sum(free) > length(spare)) {
      if (self$strict) {
        cli::cli_abort(
          "{.arg values} has {length(self$order)} symbol{?s} but
           {sum(free)} {?is/are} needed; name the values or supply enough
           symbols.",
          call = self$call
        )
      }
      # the scale maps once for the data and again for the legend
      if (!isTRUE(self$warned)) {
        cli::cli_warn(
          "{sum(free)} levels need a symbol but only {length(spare)}
           {cli::qty(length(spare))}{?is/are} left; symbols will be recycled."
        )
        self$warned <- TRUE
      }
      spare <- rep_len(if (length(spare) > 0) spare else swim_shapes, sum(free))
    }
    symbols[free] <- spare[seq_len(sum(free))]
    symbols[match(as.character(x), limits)]
  }
)

#' Time axis for swimlane plots
#'
#' A continuous x scale with no padding on the left, so lanes start at the
#' axis, and breaks at a regular interval chosen to match the visit schedule
#' (e.g. every 12 weeks).
#'
#' @param every Spacing of the axis breaks, in the units of the time
#'   variable. The default, `NULL`, leaves break placement to ggplot2.
#' @param ... Other arguments passed to [ggplot2::scale_x_continuous()].
#' @param expand Padding around the data; see [ggplot2::expansion()]. The
#'   default pads only the right, leaving room for end-of-lane symbols.
#'
#' @return A ggplot2 scale object.
#' @export
#'
#' @examples
#' library(ggplot2)
#'
#' patient_disposition |>
#'   order_swimlane(subject, weeks_on_study) |>
#'   ggplot() +
#'   geom_swimlane(subject, weeks_on_study) +
#'   scale_x_swimlane(every = 12) +
#'   labs(x = "Weeks on study") +
#'   theme_swimlane()
scale_x_swimlane <- function(every = NULL, ...,
                             expand = ggplot2::expansion(mult = c(0, 0.05))) {
  if (is.null(every)) {
    return(ggplot2::scale_x_continuous(..., expand = expand))
  }
  if (!rlang::is_scalar_double(every) && !rlang::is_scalar_integer(every) ||
    is.na(every) || every <= 0) {
    cli::cli_abort("{.arg every} must be a single positive number.")
  }
  breaks <- function(limits) {
    first <- ceiling(limits[1] / every) * every
    last <- floor(limits[2] / every) * every
    if (last < first) numeric() else seq(first, last, by = every)
  }
  ggplot2::scale_x_continuous(..., breaks = breaks, expand = expand)
}
