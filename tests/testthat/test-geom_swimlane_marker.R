test_that("marker skips subjects without the event", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_marker(id, response)
  expect_equal(nrow(built_layer(p, 2)), 2)
})

test_that("an event with no type is skipped", {
  events <- swim_test_events()
  events$event[2] <- NA
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_marker(id, week, marker_var = event, data = events)
  expect_equal(nrow(built_layer(p, 2)), 3)
  with_null_device(expect_no_error(ggplot2::ggplotGrob(p)))
})

test_that("a marker at time zero is drawn whole", {
  events <- data.frame(id = "s1", week = 0)
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_marker(id, week, data = events) +
    scale_x_swimlane()
  marker <- ggplot2::layer_grob(p, 2)[[1]]
  # grid stores clip = "off" as NA
  expect_true(is.na(marker$vp$clip))
  expect_length(marker$shape, 1)
})

test_that("a named colour colors each event in the one legend", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, status) +
    geom_swimlane_marker(
      id, week,
      marker_var = event, data = swim_test_events(),
      colour = c("Response" = "blue")
    )
  expect_equal(built_legends(p), list("shape"))
  # layers 4 and 5: the colored level, then the rest in the default color
  expect_equal(unique(built_layer(p, 4)$colour), "blue")
  expect_equal(nrow(built_layer(p, 4)), 3)
  expect_equal(unique(built_layer(p, 5)$colour), "#191919")
  expect_equal(nrow(built_layer(p, 5)), 1)
  expect_snapshot(
    error = TRUE,
    geom_swimlane_marker(id, week, colour = c("Response" = "blue"))
  )
})

test_that("color_var is the same as colour_var", {
  layer <- function(...) {
    built_layer(
      swim_test_plot() +
        geom_swimlane(id, weeks) +
        geom_swimlane_marker(id, week, marker_var = event, data = swim_test_events(), ...),
      2
    )
  }
  expect_equal(layer(color_var = event), layer(colour_var = event))
})

test_that("marker_var and marker_label are mutually exclusive", {
  expect_snapshot(
    error = TRUE,
    geom_swimlane_marker(id, response, marker_var = arm, marker_label = "PR")
  )
})

test_that("markers can come from a table of their own", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_marker(id, week, marker_var = event, data = swim_test_events())
  d <- built_layer(p, 2)
  expect_equal(nrow(d), 4)
  expect_setequal(d$shape, c("circle", "square"))
})

test_that("shape fixes the symbol and the scale steers around it", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, status, arrow = FALSE) +
    geom_swimlane_marker(
      id, response,
      marker_label = "Response", shape = "circle"
    )
  scale <- ggplot2::ggplot_build(p)$plot$scales$get_scales("shape")
  expect_equal(scale$map("Response"), "circle")
  expect_false("circle" %in% built_layer(p, 2)$shape)
})

test_that("an unknown symbol is rejected by name", {
  expect_snapshot(
    error = TRUE,
    geom_swimlane_marker(id, response, shape = "blob")
  )
})

test_that("shape and color mapped to one column share a legend", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_marker(
      id, week,
      marker_var = event, colour_var = event, data = swim_test_events()
    )
  expect_equal(built_legends(p), list(c("colour", "shape")))
  recoloured <- p + ggplot2::scale_colour_manual(
    values = c("Response" = "blue", "Progression" = "red")
  )
  expect_equal(built_legends(recoloured), list(c("colour", "shape")))
})

test_that("colour_var maps marker color", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_marker(
      id, week,
      marker_var = event, colour_var = event, data = swim_test_events()
    ) +
    theme_swimlane()
  expect_equal(length(unique(built_layer(p, 2)$colour)), 2)
})

test_that("markers render with a legend entry", {
  expect_swim_doppelganger(
    "swimlane-marker-label",
    swim_test_plot() +
      geom_swimlane(id, weeks, arm) +
      geom_swimlane_marker(id, response, marker_label = "Partial response") +
      theme_swimlane()
  )
})

test_that("markers render without a legend entry", {
  expect_swim_doppelganger(
    "swimlane-marker-plain",
    swim_test_plot() +
      geom_swimlane(id, weeks, arm) +
      geom_swimlane_marker(id, response) +
      theme_swimlane()
  )
})
