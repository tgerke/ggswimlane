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

# Build the `data` argument of a layer: validate the required columns, then
# apply a transformation. With `data = NULL` this is a function of the plot
# data, run when the plot is built; a data frame is transformed straight away.
swim_layer_data <- function(quos, fn, transform = identity, data = NULL) {
  cols <- unlist(lapply(quos, quo_col_name))
  prepare <- function(data) {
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

# Annotation layers draw one symbol per distinct observation, so plot data with
# several rows per subject (stacked segments) does not overdraw them.
swim_distinct <- function(quos) {
  function(data) {
    keys <- lapply(quos, rlang::eval_tidy, data = data)
    data[!duplicated(as.data.frame(keys, col.names = seq_along(keys))), , drop = FALSE]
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
# plot it belongs to. The plot is a per-build copy, so nothing persists.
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
      hook(plot$scales)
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
  function(scales) {
    if (isTRUE(state$fill_discrete)) {
      swim_guide_order(scales, "fill", 1)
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

# Without an explicit order ggplot2 sorts legends by a hash of their contents,
# so the order would change with the labels: lanes go first, then symbols.
# The order is set on the scale's own guide, and only while that is still the
# default, because a guide set at plot level would override what the user
# asks of the scale (`guide = "none"`, a guide with `nrow`). Symbol color gets
# the same order as shape, which ggplot2 requires before it merges the two.
swim_guide_order <- function(scales, aesthetic, order) {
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
}

swim_is_discrete <- function(x) {
  is.character(x) || is.factor(x) || is.logical(x)
}

# Makes scale_shape_swimlane() the default shape scale for symbol layers, and
# tells it which levels a layer draws with a symbol of its own, so the scale
# neither spends a symbol on them nor hands the same symbol to another level.
swim_shape_hook <- function(state) {
  function(scales) {
    if (!scales$has_scale("shape")) {
      scales$add(scale_shape_swimlane())
    }
    scale <- scales$get_scales("shape")
    if (inherits(scale, "ScaleShapeSwimlane")) {
      scale$fixed <- c(scale$fixed, state$fixed)
    }
    swim_guide_order(scales, "shape", 2)
    if (isTRUE(state$colour_discrete)) {
      swim_guide_order(scales, "colour", 2)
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
