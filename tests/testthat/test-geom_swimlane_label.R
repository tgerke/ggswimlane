test_that("label skips NA annotations and passes ... to the layer", {
  layers <- geom_swimlane_label(id, weeks, status, fontface = "italic")
  expect_equal(layers[[1]]$aes_params$fontface, "italic")
  p <- swim_test_plot() +
    geom_swimlane(id, weeks) +
    geom_swimlane_label(id, weeks, status)
  expect_equal(nrow(built_layer(p, 2)), 3)
})

test_that("labels sit a fixed gap from the lane end, whatever their length", {
  grob <- GeomSwimlaneLabel$draw_panel(
    data.frame(
      x = c(0.2, 0.6), y = c(0.3, 0.7), label = c("a", "a much longer label"),
      colour = "black", size = 3, alpha = NA, fontface = 1, family = "",
      lineheight = 1
    ),
    panel_params = NULL,
    coord = list(transform = function(data, panel_params) data),
    gap = 7
  )
  offsets <- with_null_device(
    vapply(seq_along(grob$x), function(i) {
      lane_end <- grid::unit(c(0.2, 0.6)[i], "npc")
      as.numeric(grid::convertX(grob$x[i] - lane_end, "pt"))
    }, numeric(1))
  )
  expect_equal(offsets, c(7, 7))
  expect_equal(grob$hjust, 0)
})

test_that("labels render past the lane ends", {
  expect_swim_doppelganger(
    "swimlane-labels",
    swim_test_plot() +
      geom_swimlane(id, weeks, arm) +
      geom_swimlane_label(id, weeks, status) +
      theme_swimlane(extra_margin_r = 40)
  )
})
