test_that("NA statuses are recoded to the ongoing label", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks, arm) +
    geom_swimlane_status(id, weeks, status)
  # layer 2: off-study symbols; layer 3: ongoing arrows
  expect_equal(nrow(built_layer(p, 2)), 3)
  expect_equal(nrow(built_layer(p, 3)), 1)
})

test_that("the ongoing level takes the arrow and uses up no other symbol", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, status)
  scale <- ggplot2::ggplot_build(p)$plot$scales$get_scales("shape")
  expect_equal(
    scale$map(c("Adverse event", "Completed", "Progression", "On study")),
    c("circle", "square", "triangle", "arrow")
  )
})

test_that("arrow = FALSE folds ongoing into the shape legend", {
  layers <- geom_swimlane_status(id, weeks, status, arrow = FALSE)
  expect_length(Filter(function(x) inherits(x, "LayerInstance"), layers), 1)
  p <- swim_test_plot() +
    geom_swimlane(id, weeks, arm) +
    geom_swimlane_status(id, weeks, status, arrow = FALSE)
  expect_equal(nrow(built_layer(p, 2)), 4)
  expect_setequal(
    built_layer(p, 2)$shape, c("circle", "square", "triangle", "diamond")
  )
})

test_that("each subject gets one symbol when the data has several rows", {
  df_long <- rbind(swim_test_data(), swim_test_data())
  p <- ggplot2::ggplot(df_long) +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, status)
  expect_equal(nrow(built_layer(p, 2)) + nrow(built_layer(p, 3)), 4)
})

test_that("intervals get one symbol per subject, at the last end", {
  df <- data.frame(
    id = c("s1", "s1", "s2"), start = c(0, 6, 0), end = c(4, 9, 7),
    status = c("Progression", "Progression", NA)
  )
  p <- ggplot2::ggplot(df) +
    geom_swimlane(id, start = start, end = end) +
    geom_swimlane_status(id, end, status)
  expect_equal(built_layer(p, 2)$x, 9)
  expect_equal(built_layer(p, 3)$x, 7)
})

test_that("symbols past a zoomed panel are not drawn", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, status, arrow = FALSE) +
    ggplot2::coord_cartesian(xlim = c(0, 25))
  drawn <- ggplot2::layer_grob(p, 2)[[1]]
  # lanes of 10 and 20 weeks end inside the zoom; 30 and 40 do not
  expect_length(drawn$shape, 2)
})

test_that("status symbols sit left of the lane on a reversed axis", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, status) +
    ggplot2::scale_x_reverse()
  arrows <- ggplot2::layer_grob(p, 3)[[1]]
  expect_equal(arrows$anchor, "right")
  expect_lt(arrows$nudge, 0)
  expect_true(arrows$flip)
})

test_that("either spelling of colour sets the symbol color", {
  british <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, status, colour = "red")
  american <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, status, color = "red")
  expect_no_warning(d <- built_layer(american, 2))
  expect_equal(unique(d$colour), "red")
  expect_equal(d, built_layer(british, 2))
})

test_that("a plot with nobody ongoing builds and draws quietly", {
  df <- swim_test_data()
  df$status[is.na(df$status)] <- "Completed"
  p <- ggplot2::ggplot(df) +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, status)
  with_null_device(expect_no_warning(ggplot2::ggplotGrob(p)))
})

test_that("status errors informatively on missing columns", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_status(id, weeks, not_a_column)
  expect_snapshot(error = TRUE, ggplot2::ggplot_build(p))
})

test_that("status symbols render with the ongoing arrow", {
  expect_swim_doppelganger(
    "swimlane-status-arrow",
    swim_test_plot() +
      geom_swimlane(id, weeks, arm) +
      geom_swimlane_status(id, weeks, status) +
      theme_swimlane()
  )
})

test_that("status symbols render without the arrow", {
  expect_swim_doppelganger(
    "swimlane-status-no-arrow",
    swim_test_plot() +
      geom_swimlane(id, weeks, arm) +
      geom_swimlane_status(id, weeks, status, arrow = FALSE) +
      theme_swimlane()
  )
})
