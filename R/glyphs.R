# Symbol outlines, in units of the radius of a circle with the same area, so
# every symbol carries the same visual weight. Drawn as polygons rather than
# plotting characters: output is then identical on every graphics device and
# needs no font.
swim_glyphs <- local({
  circle <- {
    a <- seq(0, 2 * pi, length.out = 49)[-1]
    cbind(cos(a), sin(a))
  }
  s <- sqrt(pi) / 2
  square <- rbind(c(-s, -s), c(s, -s), c(s, s), c(-s, s))
  d <- sqrt(pi / 2)
  diamond <- rbind(c(0, -d), c(d, 0), c(0, d), c(-d, 0))
  r <- sqrt(4 * pi / (3 * sqrt(3)))
  triangle <- rbind(
    c(0, r), c(-r * sqrt(3) / 2, -r / 2), c(r * sqrt(3) / 2, -r / 2)
  )
  # centre the bounding box, not the centroid, on the lane
  triangle[, 2] <- triangle[, 2] - r / 4
  triangle_down <- cbind(triangle[, 1], -triangle[, 2])
  t <- 0.58
  l <- (pi + t^2) / (4 * t)
  plus <- rbind(
    c(-t / 2, -l), c(t / 2, -l), c(t / 2, -t / 2), c(l, -t / 2),
    c(l, t / 2), c(t / 2, t / 2), c(t / 2, l), c(-t / 2, l),
    c(-t / 2, t / 2), c(-l, t / 2), c(-l, -t / 2), c(-t / 2, -t / 2)
  )
  a <- pi / 4
  cross <- plus %*% rbind(c(cos(a), sin(a)), c(-sin(a), cos(a)))
  star <- {
    inner <- 0.42
    outer <- sqrt(pi / (5 * inner * sin(pi / 5)))
    a <- pi / 2 + (0:9) * pi / 5
    rad <- rep(c(outer, outer * inner), 5)
    m <- cbind(rad * cos(a), rad * sin(a))
    m[, 2] <- m[, 2] - (max(m[, 2]) + min(m[, 2])) / 2
    m
  }
  bar <- rbind(c(-0.34, -1.5), c(0.34, -1.5), c(0.34, 1.5), c(-0.34, 1.5))
  arrow <- rbind(
    c(-1.95, -0.27), c(0.5, -0.27), c(0.5, -1), c(1.95, 0),
    c(0.5, 1), c(0.5, 0.27), c(-1.95, 0.27)
  )
  list(
    circle = circle, square = square, triangle = triangle, diamond = diamond,
    triangle_down = triangle_down, cross = cross, plus = plus, star = star,
    bar = bar, arrow = arrow, dot = circle * 0.62
  )
})

# Distance from the centre to the nearest edge, which fixes how far an open
# symbol's inner outline is inset to give a constant line width.
swim_inradius <- c(
  circle = 1, square = sqrt(pi) / 2, diamond = sqrt(pi) / 2,
  triangle = sqrt(4 * pi / (3 * sqrt(3))) / 2,
  triangle_down = sqrt(4 * pi / (3 * sqrt(3))) / 2
)

swim_glyph_names <- function() {
  c(names(swim_glyphs), paste0(names(swim_inradius), "_open"))
}

# Plotting-character numbers mapped to the nearest symbol, so ggplot2's default
# shape palette and shape values written for earlier versions keep working.
swim_pch <- c(
  "0" = "square_open", "1" = "circle_open", "2" = "triangle_open",
  "3" = "plus", "4" = "cross", "5" = "diamond_open",
  "6" = "triangle_down_open", "7" = "square_open", "8" = "star",
  "9" = "diamond_open", "10" = "circle_open", "11" = "star",
  "12" = "square_open", "13" = "circle_open", "14" = "square_open",
  "15" = "square", "16" = "circle", "17" = "triangle", "18" = "diamond",
  "19" = "circle", "20" = "dot", "21" = "circle", "22" = "square",
  "23" = "diamond", "24" = "triangle", "25" = "triangle_down"
)

swim_as_glyph <- function(shape, arg = "shape", call = rlang::caller_env()) {
  nms <- names(shape)
  out <- as.character(shape)
  is_pch <- out %in% names(swim_pch)
  out[is_pch] <- swim_pch[out[is_pch]]
  bad <- unique(out[!is.na(out) & !out %in% swim_glyph_names()])
  if (length(bad) > 0) {
    cli::cli_abort(
      c(
        "{cli::qty(bad)}Unknown symbol{?s} in {.arg {arg}}: {.val {bad}}.",
        i = "Use one of {.val {swim_glyph_names()}}."
      ),
      call = call
    )
  }
  stats::setNames(out, nms)
}

swim_glyph_grob <- function(x, y, shape, size, colour, halo = "white",
                            nudge = 0, anchor = "center", flip = FALSE,
                            band = NULL, unclip = FALSE) {
  grid::gTree(
    x = x, y = y, shape = shape, size = size, colour = colour, halo = halo,
    nudge = nudge, anchor = anchor, flip = flip, band = band,
    vp = if (unclip) grid::viewport(clip = "off"),
    cl = "swimlane_glyphs"
  )
}

# Outline of one symbol, mirrored when the x-axis runs right to left so that
# the arrow still points away from the lane
swim_glyph_outline <- function(shape, flip = FALSE) {
  g <- swim_glyphs[[sub("_open$", "", shape)]]
  if (flip) {
    g[, 1] <- -g[, 1]
  }
  g
}

#' @importFrom grid makeContent
#' @export
makeContent.swimlane_glyphs <- function(x) {
  n <- length(x$shape)
  if (n == 0) {
    return(grid::setChildren(x, grid::gList()))
  }
  px <- grid::convertX(x$x, "pt", valueOnly = TRUE) + x$nudge
  py <- grid::convertY(x$y, "pt", valueOnly = TRUE)
  diameter <- rep_len(x$size, n) * ggplot2::.pt * 0.8
  if (!is.null(x$band)) {
    # dense plots: keep a symbol from spilling into the neighbouring lanes
    band <- abs(grid::convertHeight(x$band, "pt", valueOnly = TRUE))
    diameter <- pmin(diameter, 0.92 * band)
  }
  colour <- rep_len(x$colour, n)
  has_halo <- !is.na(x$halo)
  paper <- if (has_halo) x$halo else "white"
  halo_lwd <- 2 * 1.4 / 0.75
  outline <- 1.15

  xs <- ys <- list()
  len <- integer()
  fills <- cols <- character()
  lwds <- numeric()
  add <- function(m, fill, col, lwd) {
    k <- length(xs) + 1
    xs[[k]] <<- m[, 1]
    ys[[k]] <<- m[, 2]
    len[k] <<- nrow(m)
    fills[k] <<- fill
    cols[k] <<- col
    lwds[k] <<- lwd
  }
  for (i in seq_len(n)) {
    name <- sub("_open$", "", x$shape[i])
    g <- swim_glyph_outline(x$shape[i], x$flip)
    sc <- diameter[i] / 2
    shift <- switch(x$anchor,
      left = -min(g[, 1]) * sc,
      right = -max(g[, 1]) * sc,
      0
    )
    place <- function(m) cbind(px[i] + shift + m[, 1] * sc, py[i] + m[, 2] * sc)
    if (has_halo) {
      add(place(g), x$halo, x$halo, halo_lwd)
    }
    add(place(g), colour[i], NA, 0)
    if (grepl("_open$", x$shape[i])) {
      centre <- colMeans(g)
      inset <- max(1 - outline / (swim_inradius[[name]] * sc), 0.2)
      add(place(sweep(sweep(g, 2, centre) * inset, 2, centre, "+")), paper, NA, 0)
    }
  }
  grid::setChildren(x, grid::gList(grid::polygonGrob(
    x = grid::unit(unlist(xs), "pt"), y = grid::unit(unlist(ys), "pt"),
    id.lengths = len,
    gp = grid::gpar(fill = fills, col = cols, lwd = lwds, linejoin = "round")
  )))
}

draw_key_swim_glyph <- function(data, params, size) {
  shape <- params$glyph %||% data$shape %||% "circle"
  # A layer with no rows has no computed parameters, and ggplot2 asks it for
  # every key: without this it would draw over the keys of other layers. An
  # NA key belongs to a level the shape scale has no symbol for.
  if (is.null(params$anchor) || is.na(shape)) {
    return(ggplot2::zeroGrob())
  }
  shape <- swim_as_glyph(shape)
  symbol_size <- data$size %||% 2.8
  key <- swim_glyph_grob(
    grid::unit(0.5, "npc"), grid::unit(0.5, "npc"),
    shape = shape, size = symbol_size,
    colour = ggplot2::alpha(data$colour %||% swim_ink, data$alpha),
    halo = NA
  )
  # tell the legend how much room the symbol needs, in cm; its own estimate
  # is for a round point and is too narrow for an arrow at larger sizes
  extent <- apply(swim_glyph_outline(shape), 2, function(v) diff(range(v)))
  room <- (extent * symbol_size * ggplot2::.pt * 0.8 / 2 + 3) / 72.27 * 2.54
  attr(key, "width") <- room[[1]]
  attr(key, "height") <- room[[2]]
  key
}

GeomSwimlaneGlyph <- ggplot2::ggproto(
  "GeomSwimlaneGlyph", ggplot2::Geom,
  required_aes = c("x", "y"),
  default_aes = ggplot2::aes(
    shape = "circle", colour = "#191919", size = 2.8, alpha = NA
  ),
  # A level missing from a user's shape scale arrives as NA. Those rows are
  # dropped with ggplot2's usual warning, except in a layer that draws one
  # symbol of its own and so never reads the scale's value.
  handle_na = function(self, data, params) {
    data <- ggplot2::ggproto_parent(ggplot2::Geom, self)$handle_na(data, params)
    if (is.null(params$glyph)) {
      data <- ggplot2::remove_missing(data, isTRUE(params$na.rm), "shape")
    }
    data
  },
  draw_panel = function(data, panel_params, coord, glyph = NULL, nudge = 0,
                        anchor = "center", halo = "white", edge = FALSE) {
    swim_check_coord(coord)
    if (nrow(data) == 0) {
      return(ggplot2::zeroGrob())
    }
    # an end-of-lane symbol sits past the lane end, which is to the left when
    # the axis is reversed
    reversed <- anchor == "left" && swim_x_reversed(data, coord, panel_params)
    d <- coord$transform(data, panel_params)
    next_lane <- data[1, , drop = FALSE]
    next_lane$y <- next_lane$y + 1
    band <- abs(coord$transform(next_lane, panel_params)$y - d$y[1])
    if (edge) {
      d$x <- 0
    }
    d <- swim_in_panel(d)
    if (nrow(d) == 0) {
      return(ggplot2::zeroGrob())
    }
    swim_glyph_grob(
      grid::unit(d$x, "npc"), grid::unit(d$y, "npc"),
      shape = swim_as_glyph(if (is.null(glyph)) d$shape else rep(glyph, nrow(d))),
      size = d$size, colour = ggplot2::alpha(d$colour, d$alpha), halo = halo,
      nudge = if (reversed) -nudge else nudge,
      anchor = if (reversed) "right" else anchor, flip = reversed,
      band = grid::unit(band, "npc"), unclip = TRUE
    )
  },
  draw_key = draw_key_swim_glyph
)

# Symbols in the gutter beside the subject labels. They take no x position:
# mapping one (even -Inf) would put a number on what may be a date axis.
GeomSwimlaneRug <- ggplot2::ggproto(
  "GeomSwimlaneRug", GeomSwimlaneGlyph,
  required_aes = "y",
  draw_panel = function(data, panel_params, coord, glyph = NULL, nudge = 0,
                        anchor = "center", halo = NA) {
    GeomSwimlaneGlyph$draw_panel(
      data, panel_params, coord,
      glyph = glyph, nudge = nudge, anchor = anchor, halo = halo, edge = TRUE
    )
  }
)

swim_glyph_layer <- function(mapping, data, ..., glyph = NULL, nudge = 0,
                             anchor = "center", halo = "white",
                             geom = GeomSwimlaneGlyph, hook = NULL,
                             constructor = NULL, show.legend = NA) {
  swim_layer(
    geom = geom, stat = "identity", position = "identity",
    mapping = mapping, data = data, inherit.aes = FALSE, hook = hook,
    constructor = constructor, show.legend = show.legend,
    params = list(
      glyph = glyph, nudge = nudge, anchor = anchor, halo = halo, ...
    )
  )
}
