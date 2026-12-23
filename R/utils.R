# Extract a column name from a quosure when it is a simple symbol or string.
# Complex expressions return character(0) and are left for ggplot2's own tidy
# evaluation to resolve.
quo_col_name <- function(quo) {
  if (rlang::quo_is_symbol(quo)) {
    return(rlang::as_name(quo))
  }
  expr <- rlang::quo_get_expr(quo)
  if (rlang::is_string(expr)) {
    return(expr)
  }
  character(0)
}

# A string given for a column argument names that column. Left as a string it
# would pass the column check and then be mapped as a constant.
swim_as_column <- function(quo) {
  expr <- rlang::quo_get_expr(quo)
  if (rlang::is_string(expr)) {
    quo <- rlang::quo_set_expr(quo, rlang::sym(expr))
  }
  quo
}

check_swimlane_cols <- function(data, cols, fn) {
  missing_cols <- setdiff(cols, names(data))
  if (length(missing_cols) > 0) {
    cli::cli_abort(
      "{cli::qty(missing_cols)}Column{?s} {.field {missing_cols}} not found
       in the data supplied to {.fn {fn}}.",
      call = NULL
    )
  }
  invisible(data)
}

# Arguments reaching a layer through `...`. ggplot2's own layers accept either
# spelling of colour and take `show.legend`, so these do too.
swim_dots <- function(..., colour = NULL) {
  dots <- rlang::list2(...)
  names(dots)[names(dots) == "color"] <- "colour"
  list(
    colour = dots$colour %||% colour,
    show.legend = dots$show.legend %||% NA,
    params = dots[setdiff(names(dots), c("colour", "show.legend"))]
  )
}

# Build the `data` argument of a layer: validate the required columns, then
# apply a transformation. With `data = NULL` this is a function of the plot
# data, run when the plot is built; a data frame is transformed straight away.
swim_layer_data <- function(quos, fn, transform = identity, data = NULL) {
  cols <- unlist(lapply(quos, quo_col_name))
  prepare <- function(data) {
    # grouping would make row subsetting and column assignment misbehave
    data <- dplyr::ungroup(data)
    check_swimlane_cols(data, cols, fn)
    transform(data)
  }
  if (is.null(data)) {
    return(prepare)
  }
  if (is.function(data) || rlang::is_formula(data)) {
    user_fn <- rlang::as_function(data)
    return(function(data) prepare(user_fn(data)))
  }
  prepare(ggplot2::fortify(data))
}

swim_compose <- function(...) {
  fns <- list(...)
  function(data) {
    for (fn in fns) {
      data <- fn(data)
    }
    data
  }
}

# Transform that drops rows where the quosure evaluates to NA, so annotation
# layers skip subjects without the event instead of warning.
swim_drop_na <- function(quo) {
  function(data) {
    data[!is.na(rlang::eval_tidy(quo, data)), , drop = FALSE]
  }
}

# A numeric identifier would otherwise get a continuous y-axis, with lanes
# placed at their ID values. The `.swim_id` copy lets facet_swimlane() place
# rows from a table that lacks the grouping column.
swim_discrete_id <- function(id_quo) {
  id <- quo_col_name(id_quo)
  function(data) {
    if (length(id) == 1 && is.numeric(data[[id]])) {
      data[[id]] <- factor(data[[id]])
    }
    data$.swim_id <- as.character(rlang::eval_tidy(id_quo, data))
    data
  }
}

# Marker layers draw one symbol per distinct observation, so plot data with
# several rows per subject (stacked segments) does not overdraw them.
swim_distinct <- function(quos) {
  function(data) {
    keys <- lapply(quos, rlang::eval_tidy, data = data)
    data[!duplicated(as.data.frame(keys, col.names = seq_along(keys))), , drop = FALSE]
  }
}

# End-of-lane layers draw once per subject, at the subject's largest position:
# the total when the data repeats it on every row, the last `end` when the
# rows are intervals.
swim_lane_end <- function(id_quo, position_quo) {
  function(data) {
    id <- as.character(rlang::eval_tidy(id_quo, data))
    position <- rlang::eval_tidy(position_quo, data)
    by_position <- order(id, -xtfrm(position))
    last <- by_position[!duplicated(id[by_position])]
    data[sort(last), , drop = FALSE]
  }
}

# Factor whose level order sets the legend order: the column's own levels (or
# sorted values), then any levels in `last`.
swim_legend_factor <- function(x, last = NULL) {
  levels <- if (is.factor(x)) levels(x) else sort(unique(as.character(x)))
  levels <- c(setdiff(levels, last), intersect(last, as.character(x)))
  factor(as.character(x), levels = levels)
}

# A layer with a hook that runs each time the plot is built, once the layer's
# data is known and before any scale is trained. ggplot2 calls setup_layer()
# on every layer at that point, which is the one place a layer can see the
# plot it belongs to. The plot's scales are a per-build copy, so nothing a
# hook changes persists.
swim_layer <- function(..., hook = NULL, constructor = NULL) {
  layer <- ggplot2::layer(...)
  # ggplot2 names the constructor in build-time errors; without this it would
  # name this internal helper instead of the function the user called
  layer$constructor <- constructor %||% layer$constructor
  if (is.null(hook)) {
    return(layer)
  }
  ggplot2::ggproto(
    NULL, layer,
    setup_layer = function(self, data, plot) {
      data <- ggplot2::ggproto_parent(layer, self)$setup_layer(data, plot)
      hook(plot)
      data
    }
  )
}

# ggplot2 orders a discrete axis by the first layer it trains on, so lanes
# ordered with order_swimlane() would lose that order whenever a layer drawn
# from another table came first. Lanes whose ID is a factor are put first, in
# level order, whichever layer they arrive in.
swim_lane_limits <- function(lanes) {
  force(lanes)
  structure(
    function(x) c(intersect(lanes, x), sort(setdiff(x, lanes))),
    class = c("swim_lane_limits", "function")
  )
}

swim_lane_hook <- function(state) {
  function(plot) {
    scales <- plot$scales
    if (isTRUE(state$fill_discrete)) {
      swim_legend_defaults(plot, "fill", order = 1)
    }
    if (is.null(state$lanes)) {
      return()
    }
    if (!scales$has_scale("y")) {
      scales$add(ggplot2::scale_y_discrete())
    }
    scale <- scales$get_scales("y")
    if (inherits(scale$limits, "swim_lane_limits")) {
      known <- environment(scale$limits)$lanes
      scale$limits <- swim_lane_limits(union(known, state$lanes))
    } else if (is.null(scale$limits)) {
      scale$limits <- swim_lane_limits(state$lanes)
    }
  }
}

# Two legend defaults, both set on the scale and both only where the user has
# not said otherwise.
#
# Order: without one ggplot2 sorts legends by a hash of their contents, so the
# order would change with the labels. Lanes go first, then symbols. It is set
# on the scale's own guide, and only while that is still the default, because
# a guide set at plot level would override what the user asks of the scale
# (`guide = "none"`, a guide with `nrow`). Symbol color takes the same order
# as shape, which ggplot2 requires before it merges the two.
#
# Title: none, unless one was given through labs() or the scale's name.
# Otherwise the title would be a raw or internal column name.
swim_legend_defaults <- function(plot, aesthetic, order) {
  scales <- plot$scales
  if (!scales$has_scale(aesthetic)) {
    default <- switch(aesthetic,
      fill = ggplot2::scale_fill_discrete(),
      colour = ggplot2::scale_colour_discrete()
    )
    scales$add(default)
  }
  scale <- scales$get_scales(aesthetic)
  if (identical(scale$guide, "legend")) {
    scale$guide <- ggplot2::guide_legend(order = order)
  }
  if (ggplot2::is_waiver(scale$name) && !aesthetic %in% names(plot$labels)) {
    scale$name <- NULL
  }
}

swim_is_discrete <- function(x) {
  is.character(x) || is.factor(x) || is.logical(x)
}

# Makes scale_shape_swimlane() the default shape scale for symbol layers, and
# tells it which levels a layer draws with a symbol of its own, so the scale
# neither spends a symbol on them nor hands the same symbol to another level.
swim_shape_hook <- function(state) {
  function(plot) {
    scales <- plot$scales
    if (!scales$has_scale("shape")) {
      scales$add(scale_shape_swimlane())
    }
    scale <- scales$get_scales("shape")
    if (inherits(scale, "ScaleShapeSwimlane")) {
      scale$fixed <- c(scale$fixed, state$fixed)
    }
    swim_legend_defaults(plot, "shape", order = 2)
    if (isTRUE(state$colour_discrete)) {
      swim_legend_defaults(plot, "colour", order = 2)
    }
  }
}

swim_state <- function() {
  new.env(parent = emptyenv())
}

# The levels a layer draws with one symbol of its own, named for the scale
swim_fixed_levels <- function(x, glyph) {
  present <- levels(droplevels(x))
  stats::setNames(rep(glyph, length(present)), present)
}

# Swimlane layers are horizontal and convert positions to points themselves,
# which only makes sense in an unflipped Cartesian panel.
swim_check_coord <- function(coord, call = rlang::caller_env()) {
  if (inherits(coord, c("CoordFlip", "CoordPolar", "CoordRadial"))) {
    # CoordFlip -> coord_flip
    name <- tolower(gsub("([a-z])([A-Z])", "\\1_\\2", class(coord)[1]))
    cli::cli_abort(
      c(
        "Swimlane layers need a Cartesian coordinate system with time on the
         x-axis.",
        i = "Remove {.fn {name}}."
      ),
      call = call
    )
  }
}

# Whether a lane's end lies to the left of its start in this panel. Either
# the scale reverses the values (scale_x_reverse()) or the coord reverses the
# axis (coord_cartesian(reverse = "x")); both at once cancel out.
swim_x_reversed <- function(data, coord, panel_params) {
  by_scale <- tryCatch(
    {
      transformation <- panel_params$x$scale$get_transformation()
      isTRUE(transformation$transform(1) < transformation$transform(0))
    },
    error = function(e) FALSE
  )
  x <- data$x[is.finite(data$x)]
  by_coord <- FALSE
  if (length(x) > 0) {
    probe <- data[c(1, 1), , drop = FALSE]
    probe$x <- x[1] + c(0, 1)
    by_coord <- isTRUE(diff(coord$transform(probe, panel_params)$x) < 0)
  }
  xor(by_scale, by_coord)
}

# Symbols and labels are drawn unclipped so they can sit just outside the
# panel, which means the panel no longer hides the ones that a zoom (e.g.
# coord_cartesian(xlim = )) has moved out of range. Keep only those anchored
# inside it.
swim_in_panel <- function(data) {
  tol <- 1e-8
  inside <- function(v) is.na(v) | (v >= -tol & v <= 1 + tol)
  data[inside(data$x) & inside(data$y), , drop = FALSE]
}
