test_that("geom_swimlane adds a layer and no scale or coord", {
  bare <- geom_swimlane(id, weeks)
  filled <- geom_swimlane(id, weeks, arm)
  is_layer <- function(x) inherits(x, "LayerInstance")
  is_scale_or_coord <- function(x) inherits(x, c("Scale", "Coord"))
  expect_length(Filter(is_layer, bare), 1)
  expect_length(Filter(is_layer, filled), 1)
  expect_length(Filter(is_scale_or_coord, filled), 0)
})

test_that("user scales and coords are added without a message", {
  expect_no_message(
    swim_test_plot() +
      geom_swimlane(id, weeks, arm) +
      ggplot2::scale_fill_brewer() +
      ggplot2::coord_cartesian(xlim = c(0, 20))
  )
})

test_that("a legend title set before the layers is kept", {
  p <- swim_test_plot() +
    ggplot2::labs(fill = "Arm", shape = "Status") +
    geom_swimlane(id, weeks, arm) +
    geom_swimlane_status(id, weeks, status)
  titles <- vapply(
    ggplot2::ggplot_build(p)$plot$guides$params,
    function(x) x$title, character(1)
  )
  expect_equal(unname(titles), c("Arm", "Status"))
  untitled <- swim_test_plot() +
    geom_swimlane(id, weeks, arm) +
    geom_swimlane_status(id, weeks, status)
  expect_null(ggplot2::ggplot_build(untitled)$plot$guides$params[[1]]$title)
  expect_null(ggplot2::ggplot_build(untitled)$plot$guides$params[[2]]$title)
})

test_that("the lane legend comes first, whatever the legends are titled", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks, arm) +
    geom_swimlane_status(id, weeks, status)
  expect_equal(built_legends(p), list("fill", "shape"))
  expect_equal(
    built_legends(p + ggplot2::labs(fill = "Zebra", shape = "Aardvark")),
    list("fill", "shape")
  )
})

test_that("a guide set on a scale or on the plot is respected", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks, arm) +
    geom_swimlane_status(id, weeks, status)
  expect_equal(
    built_legends(p + scale_shape_swimlane(guide = "none")), list("fill")
  )
  expect_equal(
    built_legends(p + scale_fill_swimlane(guide = "none")), list("shape")
  )
  expect_equal(built_legends(p + ggplot2::guides(shape = "none")), list("fill"))
  two_rows <- p + scale_shape_swimlane(guide = ggplot2::guide_legend(nrow = 2))
  shape_guide <- ggplot2::ggplot_build(two_rows)$plot$guides$params[[2]]
  expect_equal(shape_guide$nrow, 2)
})

test_that("geom_swimlane errors informatively on missing columns", {
  p <- swim_test_plot() + geom_swimlane(id, not_a_column)
  expect_snapshot(error = TRUE, ggplot2::ggplot_build(p))
})

test_that("geom_swimlane needs a duration or an interval, not both", {
  expect_snapshot(error = TRUE, geom_swimlane(id, weeks, start = a, end = b))
  expect_snapshot(error = TRUE, geom_swimlane(id, start = a))
  expect_snapshot(error = TRUE, geom_swimlane(id))
})

test_that("durations start at zero and stack in factor-level order", {
  df_long <- data.frame(
    id = rep(c("s1", "s2"), each = 2),
    phase = rep(c("Follow-up", "Treatment"), 2),
    weeks = c(5, 10, 8, 20)
  )
  df_long$phase <- factor(df_long$phase, levels = c("Treatment", "Follow-up"))
  d <- built_layer(ggplot2::ggplot(df_long) + geom_swimlane(id, weeks, phase), 1)
  d <- d[order(d$y, d$xmin), ]
  expect_equal(d$xmin, c(0, 10, 0, 20))
  expect_equal(d$xmax, c(10, 15, 20, 28))
})

test_that("intervals are drawn where they fall", {
  df_trt <- data.frame(
    id = c("s1", "s1", "s2"), start = c(0, 6, 2), end = c(4, 9, 7)
  )
  d <- built_layer(
    ggplot2::ggplot(df_trt) + geom_swimlane(id, start = start, end = end), 1
  )
  expect_equal(d$xmin, df_trt$start)
  expect_equal(d$xmax, df_trt$end)
})

test_that("an empty interval draws nothing; a zero duration draws a hairline", {
  lanes_drawn <- function(interval) {
    data <- data.frame(
      xmin = c(0.1, 0.5), xmax = c(0.4, 0.5), y = c(0.3, 0.7),
      ymin = c(0.25, 0.65), ymax = c(0.35, 0.75),
      fill = "grey50", alpha = NA, interval = interval
    )
    grob <- GeomSwimlane$draw_panel(
      data,
      panel_params = NULL,
      coord = list(transform = function(data, panel_params) data)
    )
    with_null_device(length(grid::makeContent(grob)$children[[1]]$id.lengths))
  }
  expect_equal(lanes_drawn(interval = TRUE), 1)
  expect_equal(lanes_drawn(interval = FALSE), 2)
})

test_that("a zero-length row does not square off the segment beside it", {
  df <- data.frame(id = "s1", start = c(0, 4), end = c(4, 4))
  p <- ggplot2::ggplot(df) + geom_swimlane(id, start = start, end = end)
  lanes <- ggplot2::layer_grob(p, 1)[[1]]$data
  expect_equal(nrow(lanes), 1)
  expect_true(lanes$round_end)
})

test_that("date intervals get a date axis", {
  df <- data.frame(
    id = c("s1", "s2"),
    from = as.Date(c("2024-01-01", "2024-03-01")),
    to = as.Date(c("2024-09-01", "2024-06-15")),
    flag = "Prior therapy"
  )
  p <- ggplot2::ggplot(df) +
    geom_swimlane(id, start = from, end = to) +
    geom_swimlane_status(id, to, flag) +
    geom_swimlane_rug(id, flag)
  b <- ggplot2::ggplot_build(p)
  expect_s3_class(b$layout$panel_scales_x[[1]], "ScaleContinuousDate")
  with_null_device(expect_no_warning(ggplot2::ggplotGrob(p)))
})

test_that("a reversed axis mirrors the lanes", {
  p <- swim_test_plot() + geom_swimlane(id, weeks) + ggplot2::scale_x_reverse()
  lanes <- with_null_device({
    grob <- grid::makeContent(ggplot2::layer_grob(p, 1)[[1]])$children[[1]]
    x <- as.numeric(grid::convertX(grob$x, "pt"))
    lane <- rep(seq_along(grob$id.lengths), grob$id.lengths)
    as.vector(tapply(x, lane, function(v) diff(range(v))))
  })
  # lane lengths keep the proportions of the durations: 20, 40, 10, 30 weeks
  expect_equal(lanes / max(lanes), c(0.5, 1, 0.25, 0.75), tolerance = 0.01)
})

test_that("transparency carried in a fill color is kept", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks, arm) +
    ggplot2::scale_fill_manual(values = ggplot2::alpha(c("blue", "red"), 0.3))
  fills <- with_null_device(
    grid::makeContent(ggplot2::layer_grob(p, 1)[[1]])$children[[1]]$gp$fill
  )
  expect_setequal(fills, ggplot2::alpha(c("blue", "red"), 0.3))
})

test_that("a string names a column", {
  by_string <- built_layer(swim_test_plot() + geom_swimlane("id", "weeks", "arm"), 1)
  by_name <- built_layer(swim_test_plot() + geom_swimlane(id, weeks, arm), 1)
  expect_equal(by_string, by_name)
})

test_that("grouped data and an all-missing duration are handled quietly", {
  grouped <- dplyr::group_by(swim_test_data(), arm)
  expect_equal(nrow(built_layer(ggplot2::ggplot(grouped) + geom_swimlane(id, weeks), 1)), 4)
  df <- swim_test_data()
  df$weeks <- NA_real_
  p <- ggplot2::ggplot(df) + geom_swimlane(id, weeks)
  expect_snapshot(d <- built_layer(p, 1))
  expect_equal(nrow(d), 0)
})

test_that("coord_flip is refused with a clear message", {
  p <- swim_test_plot() + geom_swimlane(id, weeks) + ggplot2::coord_flip()
  expect_snapshot(error = TRUE, with_null_device(ggplot2::ggplotGrob(p)))
})

test_that("show.legend is passed to the layer", {
  p <- swim_test_plot() + geom_swimlane(id, weeks, arm, show.legend = FALSE)
  expect_equal(built_legends(p), list())
})

test_that("a constant fill does not get matched to fill_var", {
  d <- built_layer(swim_test_plot() + geom_swimlane(id, weeks, fill = "grey50"), 1)
  expect_equal(unique(d$fill), "grey50")
})

test_that("a numeric id gives discrete lanes", {
  df <- swim_test_data()
  df$id <- c(101, 205, 33, 480)
  b <- ggplot2::ggplot_build(ggplot2::ggplot(df) + geom_swimlane(id, weeks))
  expect_s3_class(b$layout$panel_scales_y[[1]], "ScaleDiscretePosition")
  expect_equal(sort(b$data[[1]]$y), 1:4, ignore_attr = TRUE)
})

test_that("lanes keep their order when another table is drawn first", {
  df_lanes <- order_swimlane(swim_test_data(), id, weeks)
  p <- ggplot2::ggplot() +
    geom_swimlane_marker(id, week, data = swim_test_events()) +
    geom_swimlane(id, weeks, data = df_lanes)
  b <- ggplot2::ggplot_build(p)
  expect_equal(
    b$layout$panel_params[[1]]$y$get_limits(), levels(df_lanes$id)
  )
})

test_that("lane order leaves an explicit y scale's limits alone", {
  df_lanes <- order_swimlane(swim_test_data(), id, weeks)
  p <- ggplot2::ggplot(df_lanes) +
    geom_swimlane(id, weeks) +
    ggplot2::scale_y_discrete(limits = c("s1", "s2", "s3", "s4"))
  b <- ggplot2::ggplot_build(p)
  expect_equal(
    b$layout$panel_params[[1]]$y$get_limits(), c("s1", "s2", "s3", "s4")
  )
})

test_that("bare lanes render", {
  expect_swim_doppelganger(
    "swimlane-bare",
    swim_test_plot() + geom_swimlane(id, weeks) + theme_swimlane()
  )
})

test_that("lanes filled by cohort render", {
  expect_swim_doppelganger(
    "swimlane-cohort-fill",
    swim_test_plot() + geom_swimlane(id, weeks, arm) + theme_swimlane()
  )
})

test_that("stacked segments render", {
  df_long <- data.frame(
    id = rep(c("s1", "s2"), each = 2),
    phase = rep(c("Treatment", "Follow-up"), 2),
    weeks = c(10, 5, 20, 8)
  )
  df_long$phase <- factor(df_long$phase, levels = c("Treatment", "Follow-up"))
  expect_swim_doppelganger(
    "swimlane-stacked-phases",
    ggplot2::ggplot(df_long) +
      geom_swimlane(id, weeks, phase) +
      theme_swimlane()
  )
})

test_that("intervals render with gaps", {
  df_trt <- data.frame(
    id = c("s1", "s1", "s2"), start = c(0, 6, 0), end = c(4, 9, 7)
  )
  expect_swim_doppelganger(
    "swimlane-intervals",
    ggplot2::ggplot(df_trt) +
      geom_swimlane(id, start = start, end = end) +
      theme_swimlane()
  )
})
