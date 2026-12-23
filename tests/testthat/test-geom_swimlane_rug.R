test_that("rug skips subjects without the flag", {
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_rug(id, baseline)
  expect_equal(nrow(built_layer(p, 2)), 2)
})

test_that("rug draws a dot by default and scale symbols on request", {
  dot <- geom_swimlane_rug(id, baseline)[[1]]
  expect_equal(dot$geom_params$glyph, "dot")
  scaled <- geom_swimlane_rug(id, baseline, shape = NULL)[[1]]
  expect_null(scaled$geom_params$glyph)
})

test_that("a second rug column sits further from the lanes", {
  first <- geom_swimlane_rug(id, baseline)[[1]]
  second <- geom_swimlane_rug(id, baseline, offset = 2)[[1]]
  expect_lt(second$geom_params$nudge, first$geom_params$nudge)
})

test_that("rug renders in the gutter with a legend entry", {
  expect_swim_doppelganger(
    "swimlane-rug",
    swim_test_plot() +
      geom_swimlane(id, weeks, arm) +
      geom_swimlane_rug(id, baseline) +
      theme_swimlane()
  )
})
