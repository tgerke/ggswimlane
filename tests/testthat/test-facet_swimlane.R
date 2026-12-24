df_grouped_lanes <- function() {
  order_swimlane(swim_test_data(), id, weeks, arm)
}

test_that("facet_swimlane gives each group its own lanes", {
  p <- ggplot2::ggplot(df_grouped_lanes()) +
    geom_swimlane(id, weeks) +
    facet_swimlane(arm)
  b <- ggplot2::ggplot_build(p)
  expect_equal(nrow(b$layout$layout), 2)
  expect_equal(b$layout$panel_scales_y[[1]]$get_limits(), c("s2", "s1"))
  expect_equal(b$layout$panel_scales_y[[2]]$get_limits(), c("s4", "s3"))
})

test_that("rows from a table without the group follow their subject", {
  p <- ggplot2::ggplot() +
    geom_swimlane(id, weeks, data = df_grouped_lanes()) +
    geom_swimlane_marker(id, week, data = swim_test_events()) +
    facet_swimlane(arm)
  d <- built_layer(p, 2)
  # s1 is in arm A (panel 1); s3 and s4 are in arm B (panel 2)
  expect_equal(nrow(d), nrow(swim_test_events()))
  expect_equal(as.integer(d$PANEL), c(1, 2, 2, 2))
})

test_that("facet_wrap would repeat those rows in every panel", {
  p <- ggplot2::ggplot() +
    geom_swimlane(id, weeks, data = df_grouped_lanes()) +
    geom_swimlane_marker(id, week, data = swim_test_events()) +
    ggplot2::facet_wrap(ggplot2::vars(arm), ncol = 1)
  expect_equal(nrow(built_layer(p, 2)), 2 * nrow(swim_test_events()))
})

test_that("subjects with no group are dropped with a warning", {
  events <- rbind(
    swim_test_events(),
    data.frame(id = "s9", week = 3, event = "Response")
  )
  p <- ggplot2::ggplot() +
    geom_swimlane(id, weeks, data = df_grouped_lanes()) +
    geom_swimlane_marker(id, week, data = events) +
    facet_swimlane(arm)
  expect_snapshot(d <- built_layer(p, 2))
  expect_equal(nrow(d), nrow(swim_test_events()))
})

test_that("a subject in two groups has their events drawn in both", {
  lanes <- data.frame(
    id = c("s1", "s2", "s1"), weeks = c(30, 10, 15), arm = c("A", "B", "B")
  )
  p <- ggplot2::ggplot() +
    geom_swimlane(id, weeks, data = lanes) +
    geom_swimlane_marker(id, week, data = data.frame(id = "s1", week = 12)) +
    facet_swimlane(arm)
  expect_equal(as.integer(built_layer(p, 2)$PANEL), c(1, 2))
})

test_that("the grouping has to be a column", {
  expect_snapshot(error = TRUE, facet_swimlane(toupper(arm)))
  expect_s3_class(facet_swimlane("arm"), "FacetWrap")
})

test_that("grouped lanes render under headers", {
  expect_swim_doppelganger(
    "swimlane-facets",
    ggplot2::ggplot() +
      geom_swimlane(id, weeks, arm, data = df_grouped_lanes()) +
      geom_swimlane_marker(
        id, week,
        marker_var = event, data = swim_test_events()
      ) +
      facet_swimlane(arm) +
      scale_x_swimlane(every = 10) +
      theme_swimlane()
  )
})
