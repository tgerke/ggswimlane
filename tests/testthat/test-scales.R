test_that("swimlane palettes return the documented values", {
  expect_equal(swim_pal()(2), c("#257de0", "#f47230"))
  expect_equal(swim_pal()(8), swim_colors)
  expect_equal(
    swim_pal(swim_palettes$okabe_ito)(2), c("#0072B2", "#E69F00")
  )
  expect_equal(swim_shape_pal()(3), c("circle", "square", "triangle"))
  expect_equal(swim_shape_pal()(10), swim_shapes)
})

test_that("swimlane palettes warn and recycle past their length", {
  expect_warning(out <- swim_pal()(9), "recycled")
  expect_length(out, 9)
  expect_equal(out[9], swim_colors[1])
  expect_warning(out <- swim_shape_pal()(11), "recycled")
  expect_length(out, 11)
  expect_equal(out[11], swim_shapes[1])
})

test_that("scale constructors return ggplot2 scales for the right aesthetics", {
  expect_s3_class(scale_fill_swimlane(), "Scale")
  expect_s3_class(scale_colour_swimlane(), "Scale")
  expect_s3_class(scale_shape_swimlane(), "ScaleShapeSwimlane")
  expect_s3_class(scale_x_swimlane(), "ScaleContinuousPosition")
  expect_setequal(scale_fill_swimlane()$aesthetics, "fill")
  expect_setequal(scale_colour_swimlane()$aesthetics, "colour")
  expect_setequal(scale_shape_swimlane()$aesthetics, "shape")
})

test_that("the palette can be chosen by name", {
  scale <- scale_fill_swimlane(palette = "okabe_ito")
  expect_equal(scale$palette(2), c("#0072B2", "#E69F00"))
  expect_snapshot(error = TRUE, scale_fill_swimlane(palette = "viridis"))
})

test_that("scale_shape_swimlane pins named values and fills in the rest", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, status, arrow = FALSE) +
    scale_shape_swimlane(values = c("Progression" = "star", "Completed" = 24))
  scale <- ggplot2::ggplot_build(p)$plot$scales$get_scales("shape")
  expect_equal(
    scale$map(c("Progression", "Completed", "Adverse event", "On study")),
    c("star", "triangle", "circle", "square")
  )
})

test_that("unnamed values are used in order and must be enough", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, status, arrow = FALSE)
  d <- built_layer(p + scale_shape_swimlane(values = c(4, 3, "bar", "star")), 2)
  expect_setequal(d$shape, c("cross", "plus", "bar", "star"))
  expect_snapshot(
    error = TRUE,
    ggplot2::ggplot_build(p + scale_shape_swimlane(values = c("star", "bar")))
  )
})

test_that("more statuses than symbols warns and recycles", {
  df <- data.frame(
    id = paste0("s", 1:12), weeks = 1:12, status = paste("Reason", 1:12)
  )
  p <- ggplot2::ggplot(df) +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, status)
  expect_snapshot(d <- built_layer(p, 2))
  expect_false(anyNA(d$shape))
})

test_that("plotting-character numbers from other shape scales are drawn", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, status) +
    ggplot2::scale_shape_manual(values = c(16, 17, 15, 18))
  with_null_device(expect_no_error(ggplot2::ggplotGrob(p)))
})

test_that("a level missing from a manual shape scale is dropped, not an error", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, status) +
    ggplot2::scale_shape_manual(values = c("Completed" = 15))
  # two statuses have no symbol; the ongoing arrow does not read the scale
  expect_snapshot(grob <- with_null_device(ggplot2::ggplotGrob(p)))
  expect_s3_class(grob, "gtable")
})

test_that("scale_x_swimlane starts lanes at the axis with regular breaks", {
  p <- swim_test_plot() + geom_swimlane(id, weeks) + scale_x_swimlane(every = 12)
  x <- ggplot2::ggplot_build(p)$layout$panel_params[[1]]$x
  expect_equal(x$continuous_range[1], 0)
  expect_equal(x$get_breaks(), c(0, 12, 24, 36))
  expect_snapshot(error = TRUE, scale_x_swimlane(every = -1))
  expect_snapshot(error = TRUE, scale_x_swimlane(every = "12"))
})
